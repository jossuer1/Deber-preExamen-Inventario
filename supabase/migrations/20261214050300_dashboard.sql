create function public.get_dashboard_summary(p_business_id uuid)
returns jsonb
language sql
stable
security invoker
set search_path = ''
as $$
  with business_day as (
    select (statement_timestamp() at time zone 'America/Guayaquil')::date as day
  ), stock as (
    select count(*) as active_products,
      count(*) filter (where stock <= min_stock) as low_stock,
      coalesce(sum(stock * average_cost), 0) as inventory_value
    from public.products
    where business_id = p_business_id and is_active
  ), sales as (
    select count(*) as sales_count,
      coalesce(sum(m.quantity * m.unit_sale_price), 0) as sales_total,
      coalesce(sum(m.quantity * (m.unit_sale_price - m.unit_cost)), 0) as gross_profit
    from public.inventory_movements m
    cross join business_day d
    where m.business_id = p_business_id and m.movement_type = 'sale'
      and m.created_at >= (d.day::timestamp at time zone 'America/Guayaquil')
      and m.created_at < ((d.day + 1)::timestamp at time zone 'America/Guayaquil')
  )
  select jsonb_build_object(
    'active_products', stock.active_products,
    'low_stock', stock.low_stock,
    'inventory_value', stock.inventory_value,
    'sales_count', sales.sales_count,
    'sales_total', sales.sales_total,
    'gross_profit', sales.gross_profit
  )
  from public.businesses b
  cross join stock
  cross join sales
  where b.id = p_business_id and b.owner_id = (select auth.uid());
$$;

revoke execute on function public.get_dashboard_summary(uuid)
  from public, anon, authenticated;
grant execute on function public.get_dashboard_summary(uuid) to authenticated;
