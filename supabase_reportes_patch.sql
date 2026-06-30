create or replace function public.reporte_ventas_por_fecha(
  p_fecha date
)
returns table (
  venta_detalle_id uuid,
  venta_id uuid,
  fecha timestamptz,
  fecha_dia date,
  cliente_id uuid,
  cliente text,
  telefono text,
  producto_id uuid,
  producto text,
  cantidad integer,
  bodega_id bigint,
  bodega text,
  precio numeric
)
language sql
stable
security definer
set search_path = public
as $$
  select
    vd.id as venta_detalle_id,
    v.id as venta_id,
    v.created_at as fecha,
    (v.created_at at time zone 'America/Guayaquil')::date as fecha_dia,
    v.cliente_id,
    c.nombre as cliente,
    c.telefono,
    vd.producto_id,
    p.nombre as producto,
    vd.cantidad,
    vd.bodega_id,
    b.nombre as bodega,
    vd.precio
  from public.venta_detalle vd
  join public.ventas v on v.id = vd.venta_id
  left join public.clientes c on c.id = v.cliente_id
  join public.productos p on p.id = vd.producto_id
  join public.bodegas b on b.id = vd.bodega_id
  where (v.created_at at time zone 'America/Guayaquil')::date = p_fecha
  order by v.created_at asc, p.nombre asc;
$$;

grant execute on function public.reporte_ventas_por_fecha(date) to authenticated;
