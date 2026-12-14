create table public.suppliers (
  id uuid primary key default gen_random_uuid(),
  business_id uuid not null references public.businesses (id) on delete cascade,
  name text not null check (char_length(btrim(name)) between 1 and 100),
  address text not null check (char_length(btrim(address)) between 1 and 180),
  city text check (char_length(btrim(city)) between 1 and 100),
  created_at timestamptz not null default now()
);

create index suppliers_business_name_idx on public.suppliers (business_id, name, id);
create unique index suppliers_unique_address_idx on public.suppliers
  (business_id, lower(btrim(name)), lower(btrim(address)), lower(coalesce(btrim(city), '')));
alter table public.suppliers enable row level security;
revoke all on public.suppliers from public, anon, authenticated;
grant select on public.suppliers to authenticated;
grant insert (business_id, name, address, city), update (name, address, city)
  on public.suppliers to authenticated;

create policy suppliers_select_own on public.suppliers for select to authenticated
  using (business_id in (select id from public.businesses));
create policy suppliers_insert_own on public.suppliers for insert to authenticated
  with check (business_id in (select id from public.businesses));
create policy suppliers_update_own on public.suppliers for update to authenticated
  using (business_id in (select id from public.businesses))
  with check (business_id in (select id from public.businesses));
