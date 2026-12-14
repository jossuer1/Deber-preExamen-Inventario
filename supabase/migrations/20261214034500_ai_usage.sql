create table inventory_internal.ai_usage (
  business_id uuid not null references public.businesses (id) on delete cascade,
  usage_date date not null,
  request_count integer not null check (request_count between 1 and 20),
  primary key (business_id, usage_date)
);

create function public.consume_ai_quota(p_business_id uuid) returns boolean
language plpgsql
security definer
set search_path = ''
as $$
begin
  insert into inventory_internal.ai_usage as usage
    (business_id, usage_date, request_count)
  values (p_business_id, (statement_timestamp() at time zone 'America/Guayaquil')::date, 1)
  on conflict (business_id, usage_date) do update
    set request_count = usage.request_count + 1
    where usage.request_count < 20;

  return found;
end;
$$;

revoke execute on function public.consume_ai_quota(uuid)
  from public, anon, authenticated;
grant execute on function public.consume_ai_quota(uuid) to service_role;
