create schema inventory_internal;
revoke all on schema inventory_internal from public, anon, authenticated;

create table inventory_internal.requests (
  business_id uuid not null references public.businesses (id) on delete cascade,
  operation_id uuid not null,
  payload jsonb not null,
  result_id uuid,
  primary key (business_id, operation_id)
);

create function inventory_internal.owned_business() returns uuid
language plpgsql
set search_path = ''
as $$
declare
  v_business_id uuid;
begin
  select id into v_business_id
  from public.businesses
  where owner_id = auth.uid();

  if not found then
    raise exception 'Se requiere un negocio propio' using errcode = '42501';
  end if;
  return v_business_id;
end;
$$;

create function inventory_internal.claim_request(
  p_business_id uuid, p_operation_id uuid, p_payload jsonb
) returns uuid
language plpgsql
set search_path = ''
as $$
declare
  v_request inventory_internal.requests%rowtype;
begin
  if p_operation_id is null then
    raise exception 'La operación requiere un identificador' using errcode = '22023';
  end if;

  insert into inventory_internal.requests (business_id, operation_id, payload)
  values (p_business_id, p_operation_id, p_payload)
  on conflict do nothing;

  if found then
    return null;
  end if;

  select * into strict v_request from inventory_internal.requests
  where business_id = p_business_id and operation_id = p_operation_id;

  if v_request.payload is distinct from p_payload then
    raise exception 'El identificador ya se usó con otros datos' using errcode = '22023';
  end if;
  return v_request.result_id;
end;
$$;

create function inventory_internal.valid_number(p_value numeric, p_decimals integer)
returns boolean
language sql immutable
set search_path = ''
as $$
  select coalesce(
    p_value >= 0 and p_value < pg_catalog.power(10::numeric, 14 - p_decimals)
    and p_value = pg_catalog.trunc(p_value, p_decimals), false
  )
$$;

create function public.create_product(
  p_operation_id uuid,
  p_category_id uuid,
  p_name text,
  p_product_type text,
  p_unit text,
  p_min_stock numeric default 0,
  p_initial_stock numeric default 0,
  p_initial_cost numeric default 0,
  p_sale_price numeric default null
) returns uuid
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_business_id uuid := inventory_internal.owned_business();
  v_product_id uuid;
  v_name text := btrim(p_name);
begin
  if v_name is null or v_name = '' or char_length(v_name) > 150
    or p_product_type is null or p_product_type not in ('raw_material', 'commercial', 'manufactured')
    or p_unit is null or p_unit not in ('unit', 'm', 'kg', 'l', 'box', 'roll')
    or not inventory_internal.valid_number(p_min_stock, 3)
    or not inventory_internal.valid_number(p_initial_stock, 3)
    or not inventory_internal.valid_number(p_initial_cost, 4)
    or (p_sale_price is not null and not inventory_internal.valid_number(p_sale_price, 4))
    or (p_initial_stock = 0 and p_initial_cost <> 0)
    or (p_unit in ('unit', 'box', 'roll')
      and (p_initial_stock <> trunc(p_initial_stock) or p_min_stock <> trunc(p_min_stock))) then
    raise exception 'Los datos del producto no son válidos' using errcode = '22023';
  end if;

  v_product_id := inventory_internal.claim_request(v_business_id, p_operation_id,
    jsonb_build_array('create_product', p_category_id, v_name, p_product_type, p_unit,
      p_min_stock, p_initial_stock, p_initial_cost, p_sale_price));
  if v_product_id is not null then
    return v_product_id;
  end if;

  if not exists (
    select 1 from public.categories where business_id = v_business_id and id = p_category_id
  ) then
    raise exception 'La categoría no pertenece al negocio' using errcode = '22023';
  end if;

  if p_product_type = 'manufactured' and not exists (
    select 1 from public.businesses b join public.business_types t on t.id = b.business_type_id
    where b.id = v_business_id and t.production_enabled
  ) then
    raise exception 'La modalidad no admite productos elaborados' using errcode = '22023';
  end if;

  insert into public.products
    (business_id, category_id, name, product_type, unit, min_stock, stock, average_cost, sale_price)
  values
    (v_business_id, p_category_id, v_name, p_product_type, p_unit, p_min_stock,
      p_initial_stock, p_initial_cost, p_sale_price)
  returning id into v_product_id;

  if p_initial_stock > 0 then
    insert into public.inventory_movements (
      business_id, product_id, operation_id, movement_type, quantity, unit_cost, stock_before, stock_after
    ) values (
      v_business_id, v_product_id, p_operation_id, 'initial', p_initial_stock,
      p_initial_cost, 0, p_initial_stock
    );
  end if;

  update inventory_internal.requests set result_id = v_product_id
  where business_id = v_business_id and operation_id = p_operation_id;
  return v_product_id;
end;
$$;

create function inventory_internal.register_movement(
  p_operation_id uuid, p_product_id uuid, p_quantity numeric,
  p_price numeric, p_movement_type text, p_notes text
) returns uuid
language plpgsql
set search_path = ''
as $$
declare
  v_business_id uuid := inventory_internal.owned_business();
  v_product public.products%rowtype;
  v_movement_id uuid;
  v_stock numeric;
  v_average_cost numeric;
  v_notes text := nullif(btrim(p_notes), '');
begin
  if not inventory_internal.valid_number(p_quantity, 3) or p_quantity = 0
    or not inventory_internal.valid_number(p_price, 4)
    or char_length(v_notes) > 500 then
    raise exception 'La cantidad, el precio o la nota no son válidos' using errcode = '22023';
  end if;

  v_movement_id := inventory_internal.claim_request(v_business_id, p_operation_id,
    jsonb_build_array(p_movement_type, p_product_id, p_quantity, p_price, v_notes));
  if v_movement_id is not null then
    return v_movement_id;
  end if;

  select * into v_product from public.products
  where business_id = v_business_id and id = p_product_id and is_active
  for update;
  if not found then
    raise exception 'El producto no está disponible en tu negocio' using errcode = '22023';
  end if;
  if v_product.unit in ('unit', 'box', 'roll') and p_quantity <> trunc(p_quantity) then
    raise exception 'Esta unidad requiere cantidades enteras' using errcode = '22023';
  end if;

  v_average_cost := v_product.average_cost;
  if p_movement_type = 'purchase' then
    v_stock := v_product.stock + p_quantity;
    if not inventory_internal.valid_number(v_stock, 3) then
      raise exception 'El stock supera la capacidad permitida' using errcode = '22023';
    end if;
    v_average_cost := round(
      (v_product.stock * v_product.average_cost + p_quantity * p_price) / v_stock, 4
    );
  else
    v_stock := v_product.stock - p_quantity;
    if v_stock < 0 then
      raise exception 'Stock insuficiente para registrar la venta' using errcode = 'P0001',
        detail = 'insufficient_stock';
    end if;
  end if;

  update public.products set stock = v_stock, average_cost = v_average_cost, updated_at = now()
  where business_id = v_business_id and id = p_product_id;

  insert into public.inventory_movements (
    business_id, product_id, operation_id, movement_type, quantity,
    unit_cost, unit_sale_price, stock_before, stock_after, notes
  ) values (
    v_business_id, p_product_id, p_operation_id, p_movement_type, p_quantity,
    case when p_movement_type = 'purchase' then p_price else v_product.average_cost end,
    case when p_movement_type = 'sale' then p_price end,
    v_product.stock, v_stock, v_notes
  ) returning id into v_movement_id;

  update inventory_internal.requests set result_id = v_movement_id
  where business_id = v_business_id and operation_id = p_operation_id;
  return v_movement_id;
end;
$$;

create function public.register_purchase(
  p_operation_id uuid, p_product_id uuid, p_quantity numeric,
  p_unit_cost numeric, p_notes text default null
) returns uuid
language sql
security definer
set search_path = ''
as $$
  select inventory_internal.register_movement(
    p_operation_id, p_product_id, p_quantity, p_unit_cost, 'purchase', p_notes
  )
$$;

create function public.register_sale(
  p_operation_id uuid, p_product_id uuid, p_quantity numeric,
  p_unit_sale_price numeric, p_notes text default null
) returns uuid
language sql
security definer
set search_path = ''
as $$
  select inventory_internal.register_movement(
    p_operation_id, p_product_id, p_quantity, p_unit_sale_price, 'sale', p_notes
  )
$$;

revoke execute on function public.create_product(uuid, uuid, text, text, text, numeric, numeric, numeric, numeric),
  public.register_purchase(uuid, uuid, numeric, numeric, text),
  public.register_sale(uuid, uuid, numeric, numeric, text)
  from public, anon, authenticated;
grant execute on function public.create_product(uuid, uuid, text, text, text, numeric, numeric, numeric, numeric),
  public.register_purchase(uuid, uuid, numeric, numeric, text),
  public.register_sale(uuid, uuid, numeric, numeric, text)
  to authenticated;
