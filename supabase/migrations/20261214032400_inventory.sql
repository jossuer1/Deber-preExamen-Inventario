create table public.products (
  id uuid primary key default gen_random_uuid(),
  business_id uuid not null references public.businesses (id) on delete cascade,
  category_id uuid not null,
  name text not null check (btrim(name) <> ''),
  description text,
  product_type text not null check (product_type in ('raw_material', 'commercial', 'manufactured')),
  stock numeric(14,3) not null default 0 check (stock >= 0 and stock <> 'NaN'::numeric),
  min_stock numeric(14,3) not null default 0 check (min_stock >= 0 and min_stock <> 'NaN'::numeric),
  unit text not null check (unit in ('unit', 'm', 'kg', 'l', 'box', 'roll')),
  average_cost numeric(14,4) not null default 0 check (average_cost >= 0 and average_cost <> 'NaN'::numeric),
  sale_price numeric(14,4) check (sale_price >= 0 and sale_price <> 'NaN'::numeric),
  barcode text,
  image_path text,
  attributes jsonb not null default '{}'::jsonb check (jsonb_typeof(attributes) = 'object'),
  is_active boolean not null default true,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (business_id, id),
  constraint products_category_fk foreign key (business_id, category_id)
    references public.categories (business_id, id),
  constraint products_indivisible_units_check check (
    unit not in ('unit', 'box', 'roll')
    or (stock = trunc(stock) and min_stock = trunc(min_stock))
  )
);

create index products_business_category_idx on public.products (business_id, category_id);

create table public.inventory_movements (
  id uuid primary key default gen_random_uuid(),
  business_id uuid not null references public.businesses (id) on delete cascade,
  product_id uuid not null,
  -- La clave foránea se agrega junto con la tabla de producciones.
  production_id uuid,
  operation_id uuid not null,
  movement_type text not null,
  quantity numeric(14,3) not null check (quantity > 0 and quantity <> 'NaN'::numeric),
  unit_cost numeric(14,4) not null check (unit_cost >= 0 and unit_cost <> 'NaN'::numeric),
  unit_sale_price numeric(14,4) check (unit_sale_price >= 0 and unit_sale_price <> 'NaN'::numeric),
  stock_before numeric(14,3) not null check (stock_before >= 0 and stock_before <> 'NaN'::numeric),
  stock_after numeric(14,3) not null check (stock_after >= 0 and stock_after <> 'NaN'::numeric),
  notes text,
  created_at timestamptz not null default now(),
  constraint inventory_movements_product_fk foreign key (business_id, product_id)
    references public.products (business_id, id),
  constraint inventory_movements_stock_change_check check (
    case movement_type
      when 'initial' then stock_before = 0 and stock_after = quantity
      when 'purchase' then stock_after - stock_before = quantity
      when 'sale' then stock_before - stock_after = quantity
      when 'adjustment' then abs(stock_after - stock_before) = quantity
      when 'production_input' then stock_before - stock_after = quantity
      when 'production_output' then stock_after - stock_before = quantity
      else false
    end
  ),
  constraint inventory_movements_sale_price_check check (
    (movement_type = 'sale') = (unit_sale_price is not null)
  ),
  constraint inventory_movements_production_check check (
    (movement_type in ('production_input', 'production_output')) = (production_id is not null)
  )
);

create unique index inventory_movements_unique_operation
  on public.inventory_movements (business_id, operation_id)
  where production_id is null;
create unique index inventory_movements_unique_production_operation
  on public.inventory_movements (business_id, operation_id, product_id, movement_type)
  where production_id is not null;
create index inventory_movements_product_history_idx
  on public.inventory_movements (business_id, product_id, created_at desc);
create index inventory_movements_business_history_idx
  on public.inventory_movements (business_id, created_at desc);

alter table public.products enable row level security;
alter table public.inventory_movements enable row level security;

revoke all on public.products, public.inventory_movements from public, anon, authenticated;
grant select on public.products, public.inventory_movements to authenticated;

create policy products_select_own on public.products for select to authenticated
  using (business_id in (select id from public.businesses));
create policy inventory_movements_select_own on public.inventory_movements for select to authenticated
  using (business_id in (select id from public.businesses));
