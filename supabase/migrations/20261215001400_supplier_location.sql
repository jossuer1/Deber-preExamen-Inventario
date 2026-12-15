alter table public.suppliers
  alter column address drop not null,
  add column latitude numeric(8,6),
  add column longitude numeric(9,6),
  add constraint suppliers_location_check check (
    ((latitude is null and longitude is null) or
     (latitude is not null and longitude is not null and
      latitude between -90 and 90 and longitude between -180 and 180))
    and (address is not null or latitude is not null)
  );

create unique index suppliers_unique_coordinates_idx on public.suppliers
  (business_id, lower(btrim(name)), latitude, longitude)
  where latitude is not null and address is null;

grant insert (latitude, longitude), update (latitude, longitude)
  on public.suppliers to authenticated;
