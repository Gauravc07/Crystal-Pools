-- ============================================================================
-- CAC · Jacuzzi system: nozzles grow with the seats (3 per seat)
--   2 seats 6 nozzles · 4 seats 12 · 6 seats 18 · 8 seats 24 · 10 seats 30
-- The rest of the package is as in 0020.
-- ============================================================================

update cac.frp_price set description = '6 nozzles, toddler, air controller, jacuzzi pump and jacuzzi kit' where code = 'jacuzzi_2';
update cac.frp_price set description = '12 nozzles, toddler, air controller, jacuzzi pump and jacuzzi kit' where code = 'jacuzzi_4';
update cac.frp_price set description = '18 nozzles, toddler, air controller, jacuzzi pump and jacuzzi kit' where code = 'jacuzzi_6';
update cac.frp_price set description = '24 nozzles, toddler, air controller, jacuzzi pump and jacuzzi kit' where code = 'jacuzzi_8';
update cac.frp_price set description = '30 nozzles, toddler, air controller, jacuzzi pump and jacuzzi kit' where code = 'jacuzzi_10';

create or replace function cac.jacuzzi_build(p jsonb, p_rates jsonb default '{}')
returns jsonb language plpgsql stable as $$
declare
  t jsonb := (select terms from cac.frp_config where id = 1);
  v_rates jsonb := coalesce(p_rates, '{}');
  v_seats int := (p->>'seats')::int;
  v_code text := 'jacuzzi_' || v_seats;
  v_nozzles int := 3 * v_seats;
  r cac.frp_price;
  v_rate numeric;
  v_amount numeric := 0;
  v_issues jsonb := '[]';
  v_lines jsonb;
  v_terms jsonb;
begin
  select * into r from cac.frp_price where code = v_code;
  v_rate := coalesce((v_rates->>v_code)::numeric, r.rate);
  if r.code is null or v_rate is null then
    v_issues := jsonb_build_array(jsonb_build_object('level', 'block', 'text', format('The price list has no rate for the %s-seater jacuzzi system.', v_seats)));
  else
    v_amount := v_rate;
  end if;
  v_lines := jsonb_build_array(jsonb_build_object('code', v_code, 'name', coalesce(r.name, v_code), 'unit', r.unit,
    'qty', 1, 'rate', v_rate, 'list_rate', r.rate, 'edited', v_rates ? v_code, 'amount', v_amount));
  -- Handbook terms: 50% advance, 45% before delivery, 5% against installation
  v_terms := coalesce(t, '{}') || jsonb_build_object('payment', jsonb_build_array(50, 45, 5));
  return jsonb_build_object(
    'product', 'jacuzzi', 'upgrades', '[]'::jsonb,
    'system', jsonb_build_object('seats', v_seats, 'name', format('%s-seater jacuzzi system', v_seats),
      'nozzles', v_nozzles,
      'included', jsonb_build_array(format('%s nozzles', v_nozzles), 'toddler', 'air controller', 'jacuzzi pump', 'jacuzzi kit'),
      'warranty', '5 years on the tub, 1 year on the motor',
      'lead_time_days', 28,
      'notes', nullif(p->>'notes', '')),
    'terms', v_terms,
    'lines', v_lines, 'issues', v_issues, 'subtotal', v_amount);
end $$;

revoke all on function cac.jacuzzi_build(jsonb, jsonb) from public, anon, authenticated;
