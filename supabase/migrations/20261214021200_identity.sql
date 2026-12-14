create table public.profiles (
  id uuid primary key references auth.users (id) on delete cascade,
  full_name text not null check (btrim(full_name) <> ''),
  avatar_path text,
  created_at timestamptz not null default now()
);

create table public.business_types (
  id text primary key check (btrim(id) <> ''),
  name text not null check (btrim(name) <> ''),
  description text not null,
  default_categories jsonb not null check (jsonb_typeof(default_categories) = 'array'),
  attribute_schema jsonb not null check (jsonb_typeof(attribute_schema) = 'array'),
  production_enabled boolean not null default false
);

create table public.businesses (
  id uuid primary key default gen_random_uuid(),
  owner_id uuid not null unique references auth.users (id) on delete cascade,
  business_type_id text not null references public.business_types (id),
  name text not null check (btrim(name) <> ''),
  currency text not null default 'USD' check (currency ~ '^[A-Z]{3}$'),
  city text,
  created_at timestamptz not null default now()
);

create table public.categories (
  id uuid primary key default gen_random_uuid(),
  business_id uuid not null references public.businesses (id) on delete cascade,
  name text not null check (btrim(name) <> ''),
  created_at timestamptz not null default now(),
  unique (business_id, id)
);

create unique index categories_business_normalized_name
  on public.categories (business_id, lower(btrim(name)));

alter table public.profiles enable row level security;
alter table public.business_types enable row level security;
alter table public.businesses enable row level security;
alter table public.categories enable row level security;

revoke all on public.profiles, public.business_types, public.businesses,
  public.categories from public, anon, authenticated;

grant select on public.profiles, public.business_types, public.businesses,
  public.categories to authenticated;
grant insert (id, full_name, avatar_path), update (full_name, avatar_path)
  on public.profiles to authenticated;
grant update (name, city) on public.businesses to authenticated;
grant insert (business_id, name), update (name) on public.categories to authenticated;

create policy profiles_select_own on public.profiles for select to authenticated
  using (id = (select auth.uid()));
create policy profiles_insert_own on public.profiles for insert to authenticated
  with check (id = (select auth.uid()));
create policy profiles_update_own on public.profiles for update to authenticated
  using (id = (select auth.uid()))
  with check (id = (select auth.uid()));

create policy business_types_select on public.business_types for select to authenticated
  using (true);

create policy businesses_select_own on public.businesses for select to authenticated
  using (owner_id = (select auth.uid()));
create policy businesses_update_own on public.businesses for update to authenticated
  using (owner_id = (select auth.uid()))
  with check (owner_id = (select auth.uid()));

create policy categories_select_own on public.categories for select to authenticated
  using (business_id in (select id from public.businesses));
create policy categories_insert_own on public.categories for insert to authenticated
  with check (business_id in (select id from public.businesses));
create policy categories_update_own on public.categories for update to authenticated
  using (business_id in (select id from public.businesses))
  with check (business_id in (select id from public.businesses));

insert into public.business_types
  (id, name, description, default_categories, attribute_schema, production_enabled)
values
  (
    'textil', 'Textil', 'Inventario de materiales y prendas.',
    '["Telas", "Hilos", "Prendas", "Insumos"]',
    '[
      {"key":"color","label":"Color","type":"text","required":false},
      {"key":"composition","label":"Composición","type":"text","required":false},
      {"key":"width_m","label":"Ancho (m)","type":"number","required":false,"categories":["Telas"]},
      {"key":"size","label":"Talla","type":"text","required":false,"categories":["Prendas"]}
    ]', true
  ),
  (
    'tech', 'Tecnología', 'Inventario de equipos, accesorios y repuestos.',
    '["Celulares", "Computadoras", "Accesorios", "Repuestos"]',
    '[
      {"key":"brand","label":"Marca","type":"text","required":false},
      {"key":"model","label":"Modelo","type":"text","required":false},
      {"key":"storage_gb","label":"Almacenamiento (GB)","type":"number","required":false,"categories":["Celulares","Computadoras"]},
      {"key":"ram_gb","label":"RAM (GB)","type":"number","required":false,"categories":["Celulares","Computadoras"]},
      {"key":"color","label":"Color","type":"text","required":false}
    ]', false
  ),
  (
    'food', 'Restaurante', 'Inventario de ingredientes, bebidas y platos.',
    '["Ingredientes", "Bebidas", "Lácteos", "Platos"]',
    '[
      {"key":"expiration_date","label":"Fecha de caducidad","type":"date","required":false},
      {"key":"storage_method","label":"Método de conservación","type":"text","required":false},
      {"key":"presentation","label":"Presentación","type":"text","required":false}
    ]', true
  ),
  (
    'hardware', 'Ferretería', 'Inventario de herramientas y suministros.',
    '["Herramientas", "Tornillería", "Electricidad", "Construcción"]',
    '[
      {"key":"brand","label":"Marca","type":"text","required":false},
      {"key":"material","label":"Material","type":"text","required":false},
      {"key":"diameter_mm","label":"Diámetro (mm)","type":"number","required":false},
      {"key":"length_mm","label":"Longitud (mm)","type":"number","required":false}
    ]', false
  );

create function public.create_business(
  p_business_type_id text,
  p_name text,
  p_city text default null
) returns uuid
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_owner_id uuid := auth.uid();
  v_business_id uuid;
  v_default_categories jsonb;
begin
  if v_owner_id is null then
    raise exception 'Se requiere una sesión activa' using errcode = '42501';
  end if;

  if p_name is null or btrim(p_name) = '' then
    raise exception 'El nombre del negocio es obligatorio' using errcode = '22023';
  end if;

  select default_categories into v_default_categories
  from public.business_types
  where id = p_business_type_id;

  if not found then
    raise exception 'La modalidad de negocio no existe' using errcode = '22023';
  end if;

  insert into public.businesses (owner_id, business_type_id, name, city)
  values (v_owner_id, p_business_type_id, btrim(p_name), nullif(btrim(p_city), ''))
  returning id into v_business_id;

  insert into public.categories (business_id, name)
  select v_business_id, category_name
  from pg_catalog.jsonb_array_elements_text(v_default_categories) as categories(category_name);

  return v_business_id;
end;
$$;

revoke execute on function public.create_business(text, text, text)
  from public, anon, authenticated;
grant execute on function public.create_business(text, text, text) to authenticated;
