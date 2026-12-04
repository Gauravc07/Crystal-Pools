-- ============================================================================
-- CAC · FRP lights are counted from the total pool length
--
-- Lights = total pool length ÷ 8, rounded up, at least 3. The total is the main pool length, plus
-- the kids pool length when the kids pool is integrated in the main pool. A kids pool still gets
-- one more light. (Before: main perimeter ÷ 8.)
-- Only cac.frp_build changes; the rest of the agent is as in 0018.
-- ============================================================================

create or replace function cac.frp_build(p jsonb, p_rates jsonb default '{}')
returns jsonb language plpgsql stable as $$
declare
  t jsonb := (select terms from cac.frp_config where id = 1);
  v_rates jsonb := coalesce(p_rates, '{}');
  v_fb numeric := coalesce((t->>'freeboard_ft')::numeric, 0.4);
  v_lpc numeric := coalesce((t->>'litres_per_cft')::numeric, 29);
  v_turn numeric := coalesce((t->>'turnover_hours')::numeric, 4);
  v_round numeric := coalesce((t->>'round_to')::numeric, 10);
  v_l numeric := (p->>'length_ft')::numeric;
  v_w numeric := (p->>'width_ft')::numeric;
  v_d numeric := coalesce((p->>'depth_ft')::numeric, 4.5);
  v_size numeric := coalesce((p->>'tile_size_in')::numeric, 2);
  kids jsonb := case when jsonb_typeof(p->'kids') = 'object' then p->'kids' else null end;
  sit jsonb := case when jsonb_typeof(p->'sit_out') = 'object' then p->'sit_out' else null end;
  v_steps int := coalesce((p->>'steps')::int, 0);
  v_desc int := coalesce((p->>'water_descents')::int, 0);
  v_water numeric; v_perim numeric; v_surface numeric; v_litres numeric;
  v_kl numeric; v_kw numeric; v_kh numeric; v_ksurf numeric := 0; v_klit numeric := 0;
  v_sit_ft2 numeric := 0; v_step_ft2 numeric := v_steps;
  v_area numeric; v_total_lit numeric; v_flow numeric;
  v_big boolean; v_filter text; v_cap numeric; v_media numeric; v_pump numeric; v_hose int; v_package text;
  v_lights int; v_skim int; v_drain int; v_inlet int; v_sep int := 0; v_len_total numeric;
  v_auto text[] := array['filter','media_kg','pump_hp','lights','skimmers','drains','inlets','suction_points','ladders','hose_m'];
  v_lines jsonb := '[]'; v_issues jsonb := '[]'; v_upgrades jsonb;
  v_sub numeric := 0; v_amount numeric; v_rate numeric; v_line record; r cac.frp_price;
begin
  v_water := round(v_d - v_fb, 2);
  if v_water < 1 then perform cac.fail('The pool must hold at least 1 ft of water. Increase the depth.'); end if;
  v_perim := 2 * (v_l + v_w);
  v_surface := v_l * v_w + 2 * (v_l + v_w) * v_d;
  v_litres := v_l * v_w * v_water * v_lpc;
  -- The sit out and the steps take up pool area and volume
  if sit is not null then v_sit_ft2 := ((sit->>'length_in')::numeric / 12) * ((sit->>'width_in')::numeric / 12); end if;
  v_surface := v_surface - v_sit_ft2 - v_step_ft2;
  v_litres := v_litres - (v_sit_ft2 + v_step_ft2) * v_water * v_lpc;
  -- Kids pool
  if kids is not null then
    v_kl := (kids->>'length_ft')::numeric;
    v_kw := (kids->>'width_ft')::numeric;
    v_kh := (kids->>'height_ft')::numeric;
    v_ksurf := v_kl * v_kw + 2 * (v_kl + v_kw) * v_kh;
    v_klit := v_kl * v_kw * (v_kh - v_fb) * v_lpc;
    if kids->>'type' = 'separate' then v_sep := 1; end if;
  end if;
  v_area := round(v_surface + v_ksurf, 2);
  v_total_lit := round(v_litres + v_klit);
  v_flow := round(v_total_lit / 1000.0 / v_turn, 2);

  -- Above 50,000 litres: 650Ø filter, 2 hp pump, 11 m hose, ₹1,65,000. Otherwise 450Ø, 1 hp, 9 m, ₹1,45,000.
  v_big := v_total_lit > 50000;
  v_filter := case when v_big then '650' else '450' end;
  v_cap := case when v_big then 16 else 8 end;           -- max flow, multiport valve sheet (M25 / M18)
  v_media := case when v_big then 155 else 40 end;       -- silica sand kg, multiport valve sheet
  v_pump := case when v_big then 2 else 1 end;
  v_hose := case when v_big then 11 else 9 end;
  v_package := case when v_big then 'filtration_650' else 'filtration_basic' end;
  -- Lights: total pool length ÷ 8 (at least 3). The total is the main length plus an integrated
  -- kids pool's length. One more light for a kids pool.
  v_len_total := v_l + case when kids is not null and kids->>'type' = 'integrated' then v_kl else 0 end;
  v_lights := greatest(3, ceil(v_len_total / 8)::int) + case when kids is not null then 1 else 0 end;
  v_skim := 1 + v_sep;
  v_drain := 1 + v_sep;
  v_inlet := 2 + v_sep;

  if v_flow > v_cap then
    v_issues := v_issues || jsonb_build_array(jsonb_build_object('level', 'warn', 'text',
      format('The pool needs about %s m³/h of filtration for a %s-hour turnover, more than the %sØ filter is rated for (%s m³/h). Ask an engineer to size the filtration.',
        trim_scale(v_flow), trim_scale(v_turn), v_filter, v_cap)));
  end if;

  for v_line in select x.code, x.qty from (values
      (1, 'shell', v_area), (2, v_package, 1::numeric)
    ) x(n, code, qty) where x.qty > 0 order by x.n loop
    select * into r from cac.frp_price where code = v_line.code;
    v_rate := coalesce((v_rates->>v_line.code)::numeric, r.rate);
    if r.code is null or v_rate is null then
      v_issues := v_issues || jsonb_build_array(jsonb_build_object('level', 'block', 'text', format('The FRP price list has no rate for %s.', coalesce(r.name, v_line.code))));
      v_amount := 0;
    else
      v_amount := round(v_line.qty * v_rate, 2);
    end if;
    v_sub := v_sub + v_amount;
    v_lines := v_lines || jsonb_build_array(jsonb_build_object('code', v_line.code, 'name', coalesce(r.name, v_line.code), 'unit', r.unit,
      'qty', v_line.qty, 'rate', v_rate, 'list_rate', r.rate, 'edited', v_rates ? v_line.code, 'amount', v_amount));
  end loop;

  select coalesce(jsonb_agg(jsonb_build_object('code', f.code, 'title', f.name, 'text', f.description, 'unit', f.unit, 'rate', x.rate,
      'list_rate', f.rate, 'edited', v_rates ? f.code,
      'price', case when x.rate is null then null else round(x.rate * case when f.unit = 'sq ft' then v_l * v_w else 1 end / v_round) * v_round end)
      order by f.sort), '[]')
    into v_upgrades from cac.frp_price f cross join lateral (select coalesce((v_rates->>f.code)::numeric, f.rate) as rate) x
    where f.grp = 'upgrade' and f.code in (select jsonb_array_elements_text(coalesce(p->'upgrades', '[]')));

  return jsonb_build_object(
    'pool', jsonb_build_object('length_ft', v_l, 'width_ft', v_w, 'depth_ft', v_d, 'water_depth_ft', v_water,
      'area_sqft', v_area, 'surface_sqft', v_l * v_w, 'volume_l', v_total_lit, 'perimeter_ft', v_perim,
      'tile_colour', p->>'tile_colour', 'tile_size_in', v_size,
      'tiles_long', floor(v_l * 12 / v_size), 'tiles_wide', floor(v_w * 12 / v_size),
      'kids_volume_l', round(v_klit), 'kids_colour', kids->>'colour'),
    'equipment', jsonb_build_object('filter', v_filter, 'filter_capacity_m3h', v_cap, 'media_kg', v_media, 'pump_hp', v_pump,
      'lights', v_lights, 'skimmers', v_skim, 'jets', 0, 'drains', v_drain, 'inlets', v_inlet, 'suction_points', 1,
      'ladders', 1, 'hose_m', v_hose, 'dispenser', false, 'water_descents', v_desc, 'steps', v_steps,
      'sit_out', sit, 'kids', kids, 'special', coalesce(p->'special', '[]'), 'fountain', coalesce(p->>'fountain', 'none'),
      'robot_cleaner', coalesce((p->>'robot_cleaner')::boolean, false)),
    'auto', to_jsonb(v_auto), 'flow_m3h', v_flow, 'turnover_hours', v_turn,
    'upgrades', v_upgrades, 'notes', p->>'notes',
    'lines', v_lines, 'issues', v_issues, 'subtotal', v_sub, 'total', round(v_sub / v_round) * v_round,
    'terms', t);
end $$;
