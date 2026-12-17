-- ============================================================================
-- CAC · FRP: every option in the form changes the price; steps worked out; discount on the shell rate
--
-- * Extra lights: 0 to 10 on top of the standard number (total pool length ÷ 8, at least 3, plus one
--   for a kids pool, which stays in the filtration package). Each extra light adds the light rate.
-- * Steps: Yes/No. Each step is 1 ft × 1 ft, so the number is the depth in whole feet.
-- * Water descent: Yes/No, then the height (1 to 5 ft). Priced at the water descent rate per ft of
--   height, plus the extra pump it needs (the 1.5 hp pump rate).
-- * Fountain and robotic cleaner: priced in the total at their price-list rates, and not listed as
--   optional upgrades. A line without a price in the list stops the quotation with "Add it in
--   Settings", like every other line, so nothing goes out under-priced.
-- * Discount: the office chooses a percentage of the shell rate (10% of ₹1,000/sq ft → ₹900) or rupees
--   off each sq ft (₹20 → ₹980). The flat discount on older quotations keeps working.
-- * New price-list group "option" with the water descent rate per ft (to be filled in Settings).
-- ============================================================================

alter table cac.frp_price drop constraint frp_price_grp_check;
alter table cac.frp_price add constraint frp_price_grp_check
  check (grp in ('package', 'upgrade', 'jacuzzi', 'styling', 'waterproofing', 'option'));

insert into cac.frp_price (code, sort, grp, name, unit, rate, description, note) values
  ('water_descent', 50, 'option', 'Water descent (per ft of height)', 'ft', null,
   'A sheet of water falling into the pool, priced per ft of its height.', 'Fill in the rate before quoting a water descent.')
on conflict (code) do nothing;

alter table cac.frp_requirement
  add column discount_mode text not null default 'amount' check (discount_mode in ('amount', 'percent', 'per_sqft')),
  add column discount_value numeric check (discount_value is null or discount_value >= 0);

create or replace function cac.frp_details(p jsonb)
returns jsonb language plpgsql stable as $$
declare
  v_l numeric; v_w numeric; v_d numeric; v_swap numeric;
  v_colour text; v_kcolour text; v_size numeric;
  v_kids jsonb := null; v_ktype text; v_kl numeric; v_kh numeric;
  v_sit jsonb := null; v_side text; v_sl numeric; v_sw numeric; v_sh numeric;
  v_sits jsonb := '[]'; v_in jsonb; v_one jsonb; v_along numeric; v_side_ft numeric;
  v_steps int; v_desc int; v_desc_ft int; v_extra_lights int; v_special jsonb := '[]'; v_fountain text; v_robot boolean;
  v_jz int;
  v_upgrades jsonb := '[]';
  v_notes text;
begin
  if p is null or jsonb_typeof(p) <> 'object' then perform cac.fail('Fill in the pool details.'); end if;
  v_l := cac.frp_num(p, 'length_ft', 'Pool length (ft)', 6, 40);
  v_w := cac.frp_num(p, 'width_ft', 'Pool width (ft)', 4, 30);
  v_d := coalesce(cac.frp_num(p, 'depth_ft', 'Pool depth (ft)', 2.5, 10), 4.5);
  if v_l is null or v_w is null then perform cac.fail('Enter the pool length and width in feet.'); end if;
  if v_w > v_l then v_swap := v_l; v_l := v_w; v_w := v_swap; end if;   -- length is the longer side
  v_colour := coalesce(nullif(btrim(p->>'tile_colour'), ''), 'Dark blue');
  if v_colour not in ('Dark blue','Light blue','Aqua','Mixed blue mosaic') then perform cac.fail('Choose the tile print colour.'); end if;
  v_size := coalesce(cac.frp_num(p, 'tile_size_in', 'Tile size (in)', 1, 2), 2);
  if v_size not in (1, 2) then perform cac.fail('Tile size must be 1 × 1 in or 2 × 2 in.'); end if;

  -- Kids pool: the width is the main pool's width, and the height cannot be more than the main pool's depth
  if jsonb_typeof(p->'kids') = 'object' and coalesce((p->'kids'->>'enabled')::boolean, false) then
    v_ktype := p->'kids'->>'type';
    if v_ktype not in ('integrated', 'separate') then perform cac.fail('Choose whether the kids pool is integrated in the main pool or a separate pool.'); end if;
    v_kl := cac.frp_num(p->'kids', 'length_ft', 'Kids pool length (ft)', 2, 40);
    v_kh := cac.frp_num(p->'kids', 'height_ft', 'Kids pool height (ft)', 1, 6);
    if v_kl is null or v_kh is null then perform cac.fail('Enter the kids pool length and height in feet.'); end if;
    if v_kh > v_d then perform cac.fail(format('The kids pool height cannot be more than the main pool depth (%s ft).', trim_scale(v_d))); end if;
    if v_ktype = 'integrated' and v_l + v_kl > 40 then
      perform cac.fail('An integrated kids pool and the main pool together cannot be longer than 40 ft.');
    end if;
    v_kcolour := coalesce(nullif(btrim(p->'kids'->>'colour'), ''), v_colour);
    if v_kcolour not in ('Dark blue','Light blue','Aqua','Mixed blue mosaic') then perform cac.fail('Choose the kids pool tile colour.'); end if;
    v_kids := jsonb_build_object('type', v_ktype, 'length_ft', v_kl, 'width_ft', v_w, 'height_ft', v_kh, 'colour', v_kcolour);
  end if;

  -- Sit outs: up to 4, each on North, South, East or West; length × width × height in inches
  -- (18 each by default). Takes the list (sit_outs) or the older single sit out (sit_out).
  if jsonb_typeof(p->'sit_outs') = 'array' then
    v_in := p->'sit_outs';
  elsif jsonb_typeof(p->'sit_out') = 'object'
        and coalesce((p->'sit_out'->>'enabled')::boolean, p->'sit_out' ? 'side') then
    v_in := jsonb_build_array(p->'sit_out');
  else
    v_in := '[]';
  end if;
  for v_one in select e from jsonb_array_elements(v_in) e loop
    if jsonb_typeof(v_one) <> 'object' then perform cac.fail('Each sit out needs a side and a size.'); end if;
    if v_one ? 'enabled' and not coalesce((v_one->>'enabled')::boolean, true) then continue; end if;
    v_side := v_one->>'side';
    if v_side is null or v_side not in ('North', 'South', 'East', 'West') then perform cac.fail('Choose the side of each sit out: North, South, East or West.'); end if;
    v_sl := coalesce(cac.frp_num(v_one, 'length_in', 'Sit out length (in)', 6, 72), 18);
    v_sw := coalesce(cac.frp_num(v_one, 'width_in', 'Sit out width (in)', 6, 72), 18);
    v_sh := coalesce(cac.frp_num(v_one, 'height_in', 'Sit out height (in)', 6, 36), 18);
    v_sits := v_sits || jsonb_build_array(jsonb_build_object('side', v_side, 'length_in', v_sl, 'width_in', v_sw, 'height_in', v_sh));
  end loop;
  if jsonb_array_length(v_sits) > 4 then perform cac.fail('Add at most 4 sit outs.'); end if;
  -- The sit outs on one side must fit along that side (North and South run along the length)
  for v_side in select unnest(array['North', 'South', 'East', 'West']) loop
    select coalesce(sum((s->>'length_in')::numeric), 0) / 12 into v_along
      from jsonb_array_elements(v_sits) s where s->>'side' = v_side;
    -- (worked out first: an IF condition can't contain CASE ... THEN)
    v_side_ft := case when v_side in ('North', 'South') then v_l else v_w end;
    if v_along > v_side_ft then
      perform cac.fail(format('The sit outs on the %s side are %s ft long in total, more than that side of the pool (%s ft).',
        v_side, trim_scale(round(v_along, 2)), trim_scale(v_side_ft)));
    end if;
  end loop;
  -- The first sit out is also kept under the old key, for anything that reads a single one
  v_sit := case when jsonb_array_length(v_sits) > 0 then v_sits->0 end;

  -- Steps: Yes/No. Each step is 1 ft high and 1 ft deep, so the number of steps is the pool depth in whole
  -- feet (4.5 ft deep: 4 steps). Older forms sent the number of steps itself.
  if p ? 'steps_enabled' then
    v_steps := case when coalesce((p->>'steps_enabled')::boolean, false) then least(10, greatest(1, floor(v_d)::int)) else 0 end;
  else
    v_steps := coalesce(cac.frp_num(p, 'steps', 'Number of steps', 0, 10, true), 0);
  end if;
  v_desc := coalesce(cac.frp_num(p, 'water_descents', 'Water descents', 0, 4, true), 0);
  -- Water descent height 1 to 5 ft; each water descent needs one extra pump
  v_desc_ft := null;
  if v_desc > 0 then
    v_desc_ft := cac.frp_num(p, 'water_descent_ft', 'Water descent height (ft)', 1, 5, true);
    if v_desc_ft is null then perform cac.fail('Choose the water descent height, 1 to 5 ft.'); end if;
  end if;

  -- Extra lights on top of the standard number for the pool (0 to 10), each at the light rate
  v_extra_lights := coalesce(cac.frp_num(p, 'extra_lights', 'Extra lights', 0, 10, true), 0);

  if jsonb_typeof(p->'special') = 'array' then
    if exists (select 1 from jsonb_array_elements(p->'special') e
               where jsonb_typeof(e) <> 'string' or e #>> '{}' not in ('Jacuzzi 2-seater', 'Jacuzzi 4-seater', 'Jacuzzi 6-seater', 'Jacuzzi 8-seater', 'Jacuzzi 10-seater', 'Extra lights')) then
      perform cac.fail('Choose special requirements from the list.');
    end if;
    select coalesce(jsonb_agg(e #>> '{}' order by e #>> '{}'), '[]') into v_special from jsonb_array_elements(p->'special') e;
  end if;

  -- Jacuzzi: none, or 2, 4, 6 or 8 seats (price from the jacuzzi price list)
  v_jz := null;
  if nullif(btrim(coalesce(p->>'jacuzzi_seats', '')), '') is not null and p->>'jacuzzi_seats' <> 'none' then
    if p->>'jacuzzi_seats' not in ('2', '4', '6', '8') then perform cac.fail('Choose the jacuzzi: 2, 4, 6 or 8 seats, or none.'); end if;
    v_jz := (p->>'jacuzzi_seats')::int;
  end if;

  v_fountain := coalesce(nullif(btrim(coalesce(p->>'fountain', '')), ''), 'none');
  if v_fountain not in ('none', 'lion', 'dolphin', 'swan', 'sea_horse') then perform cac.fail('Choose a fountain from the list, or none.'); end if;
  v_robot := coalesce((p->>'robot_cleaner')::boolean, false);

  if p->'upgrades' is not null and jsonb_typeof(p->'upgrades') not in ('array', 'null') then perform cac.fail('Optional upgrades must be a list.'); end if;
  if jsonb_typeof(p->'upgrades') = 'array' then
    if exists (select 1 from jsonb_array_elements(p->'upgrades') e
               where jsonb_typeof(e) <> 'string' or e #>> '{}' not in (select code from cac.frp_price where grp = 'upgrade')) then
      perform cac.fail('Choose optional upgrades from the list.');
    end if;
  end if;
  -- The fountain and the robotic cleaner chosen in the form are priced in the total, so they are not listed as
  -- optional upgrades too. Other fountains can still be suggested as upgrades.
  select coalesce(jsonb_agg(f.code order by f.sort), '[]') into v_upgrades from cac.frp_price f
    where f.grp = 'upgrade' and f.code in (select jsonb_array_elements_text(coalesce(p->'upgrades', '[]')))
      and f.code not in (v_fountain, case when v_robot then 'robot_cleaner' else '' end);

  v_notes := btrim(coalesce(p->>'notes', ''));
  if char_length(v_notes) > 2000 then perform cac.fail('Keep the notes under 2,000 characters.'); end if;
  return jsonb_build_object(
    'length_ft', v_l, 'width_ft', v_w, 'depth_ft', v_d, 'tile_colour', v_colour, 'tile_size_in', v_size,
    'kids', v_kids, 'sit_out', v_sit, 'sit_outs', v_sits, 'steps', v_steps, 'steps_enabled', v_steps > 0, 'water_descents', v_desc, 'water_descent_ft', v_desc_ft,
    'extra_lights', v_extra_lights, 'jacuzzi_seats', v_jz, 'special', v_special,
    'fountain', v_fountain, 'robot_cleaner', v_robot, 'upgrades', v_upgrades,
    'notes', nullif(v_notes, ''));
end $$;

-- The pool build: as in 0026, plus a price line for every option chosen in the form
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
  sits jsonb := case when jsonb_typeof(p->'sit_outs') = 'array' then p->'sit_outs'
                     when jsonb_typeof(p->'sit_out') = 'object' then jsonb_build_array(p->'sit_out')
                     else '[]' end;
  v_steps int := coalesce((p->>'steps')::int, 0);
  v_desc int := coalesce((p->>'water_descents')::int, 0);
  v_jz_code text := case when (p->>'jacuzzi_seats') in ('2', '4', '6', '8') then 'jacuzzi_' || (p->>'jacuzzi_seats') end;
  v_water numeric; v_perim numeric; v_surface numeric; v_litres numeric;
  v_kl numeric; v_kw numeric; v_kh numeric; v_ksurf numeric := 0; v_klit numeric := 0;
  v_sit_ft2 numeric := 0; v_step_ft2 numeric := v_steps;
  v_area numeric; v_total_lit numeric; v_flow numeric;
  v_big boolean; v_filter text; v_cap numeric; v_media numeric; v_pump numeric; v_hose int; v_package text;
  v_lights int; v_skim int; v_drain int; v_inlet int; v_sep int := 0; v_len_total numeric;
  v_extra_pumps int := case when v_desc > 0 then 1 else 0 end;
  v_desc_ft numeric := case when v_desc > 0 then nullif(p->>'water_descent_ft', '')::numeric end;
  v_extra_lights int := coalesce(nullif(p->>'extra_lights', '')::int, 0);
  v_lights_std int;
  v_fountain text := coalesce(nullif(p->>'fountain', ''), 'none');
  v_robot boolean := coalesce((p->>'robot_cleaner')::boolean, false);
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
  select coalesce(sum(((s->>'length_in')::numeric / 12) * ((s->>'width_in')::numeric / 12)), 0) into v_sit_ft2
    from jsonb_array_elements(sits) s;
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
  v_lights_std := greatest(3, ceil(v_len_total / 8)::int) + case when kids is not null then 1 else 0 end;
  v_lights := v_lights_std + v_extra_lights;
  v_skim := 1 + v_sep;
  v_drain := 1 + v_sep;
  v_inlet := 2 + v_sep;

  if v_flow > v_cap then
    v_issues := v_issues || jsonb_build_array(jsonb_build_object('level', 'warn', 'text',
      format('The pool needs about %s m³/h of filtration for a %s-hour turnover, more than the %sØ filter is rated for (%s m³/h). Ask an engineer to size the filtration.',
        trim_scale(v_flow), trim_scale(v_turn), v_filter, v_cap)));
  end if;

  -- Every option chosen in the form has its own price line (the standard lights are in the filtration package)
  for v_line in select x.code, x.qty, x.label from (values
      (1, 'shell', v_area, null::text), (2, v_package, 1::numeric, null),
      (3, coalesce(v_jz_code, 'none'), case when v_jz_code is null then 0 else 1 end::numeric, null),
      (4, 'light', v_extra_lights::numeric, format('Extra underwater lights (on top of the standard %s)', v_lights_std)),
      (5, 'water_descent', (v_desc * coalesce(v_desc_ft, 0))::numeric,
         format('Water descent%s, %s ft high', case when v_desc > 1 then format(' × %s', v_desc) else '' end, trim_scale(coalesce(v_desc_ft, 0)))),
      (6, 'pump_1_5', v_extra_pumps::numeric, 'Extra re-circulation pump for the water descent'),
      (7, case when v_fountain = 'none' then 'none' else v_fountain end, case when v_fountain = 'none' then 0 else 1 end::numeric, null),
      (8, 'robot_cleaner', case when v_robot then 1 else 0 end::numeric, null)
    ) x(n, code, qty, label) where x.qty > 0 order by x.n loop
    select * into r from cac.frp_price where code = v_line.code;
    v_rate := coalesce((v_rates->>v_line.code)::numeric, r.rate);
    if r.code is null or v_rate is null then
      v_issues := v_issues || jsonb_build_array(jsonb_build_object('level', 'block', 'text', format('The FRP price list has no rate for %s.', coalesce(r.name, v_line.code))));
      v_amount := 0;
    else
      v_amount := round(v_line.qty * v_rate, 2);
    end if;
    v_sub := v_sub + v_amount;
    v_lines := v_lines || jsonb_build_array(jsonb_build_object('code', v_line.code, 'name', coalesce(v_line.label, r.name, v_line.code), 'unit', r.unit,
      'qty', v_line.qty, 'rate', v_rate, 'list_rate', r.rate, 'edited', v_rates ? v_line.code, 'amount', v_amount));
  end loop;

  select coalesce(jsonb_agg(jsonb_build_object('code', f.code, 'title', f.name, 'text', f.description, 'unit', f.unit, 'rate', x.rate,
      'list_rate', f.rate, 'edited', v_rates ? f.code,
      'price', case when x.rate is null then null else round(x.rate * case when f.unit = 'sq ft' then v_l * v_w else 1 end / v_round) * v_round end)
      order by f.sort), '[]')
    into v_upgrades from cac.frp_price f cross join lateral (select coalesce((v_rates->>f.code)::numeric, f.rate) as rate) x
    where f.grp = 'upgrade' and f.code in (select jsonb_array_elements_text(coalesce(p->'upgrades', '[]')))
      and f.code not in (v_fountain, case when v_robot then 'robot_cleaner' else '' end);

  return jsonb_build_object(
    'pool', jsonb_build_object('length_ft', v_l, 'width_ft', v_w, 'depth_ft', v_d, 'water_depth_ft', v_water,
      'area_sqft', v_area, 'surface_sqft', v_l * v_w, 'volume_l', v_total_lit, 'perimeter_ft', v_perim,
      'tile_colour', p->>'tile_colour', 'tile_size_in', v_size,
      'tiles_long', floor(v_l * 12 / v_size), 'tiles_wide', floor(v_w * 12 / v_size),
      'kids_volume_l', round(v_klit), 'kids_colour', kids->>'colour'),
    'equipment', jsonb_build_object('filter', v_filter, 'filter_capacity_m3h', v_cap, 'media_kg', v_media, 'pump_hp', v_pump,
      'lights', v_lights, 'lights_standard', v_lights_std, 'extra_lights', v_extra_lights, 'skimmers', v_skim, 'jets', 0, 'drains', v_drain, 'inlets', v_inlet, 'suction_points', 1,
      'ladders', 1, 'hose_m', v_hose, 'dispenser', false, 'water_descents', v_desc, 'water_descent_ft', p->'water_descent_ft',
      'extra_pumps', v_extra_pumps, 'steps', v_steps,
      'sit_out', sits->0, 'sit_outs', sits, 'kids', kids, 'jacuzzi_seats', v_jz_code is not null, 'special', coalesce(p->'special', '[]'), 'fountain', coalesce(p->>'fountain', 'none'),
      'robot_cleaner', coalesce((p->>'robot_cleaner')::boolean, false)),
    'auto', to_jsonb(v_auto), 'flow_m3h', v_flow, 'turnover_hours', v_turn,
    'upgrades', v_upgrades, 'notes', p->>'notes',
    'lines', v_lines, 'issues', v_issues, 'subtotal', v_sub, 'total', round(v_sub / v_round) * v_round,
    'terms', t);
end $$;

-- FRP quotations: as in 0024, with the discount worked out on the shell rate
create or replace function cac.frp_generate(p_requirement uuid, p_actor uuid)
returns jsonb language plpgsql as $$
declare
  v_req cac.frp_requirement;
  v_staff cac.staff;
  v_prev cac.frp_quote;
  v_build jsonb;
  v_version int;
  v_ref text;
  v_today date := (now() at time zone 'Asia/Kolkata')::date;
  v_round numeric;
  v_sub numeric;
  v_discount numeric;
  v_total numeric;
  v_block text;
  v_direct boolean;
  v_quote jsonb;
  v_shell jsonb;
begin
  select * into v_req from cac.frp_requirement where id = p_requirement for update;
  if not found then perform cac.fail('Requirement not found.', 'P0404'); end if;
  if v_req.type = 'jacuzzi_system' then return cac.jacuzzi_generate(p_requirement, p_actor); end if;
  if v_req.type = 'styling' then return cac.styling_generate(p_requirement, p_actor); end if;
  if v_req.type = 'waterproofing' then return cac.waterproof_generate(p_requirement, p_actor); end if;
  if v_req.type = 'equipment' then return cac.equipment_generate(p_requirement, p_actor); end if;
  if v_req.type = 'consultancy' then return cac.consultancy_generate(p_requirement, p_actor); end if;
  select * into v_staff from cac.staff where user_id = v_req.created_by;
  v_build := cac.frp_build(v_req.details, v_req.price_overrides);
  v_direct := v_req.direct_quote;
  v_round := coalesce((v_build#>>'{terms,round_to}')::numeric, 10);
  v_sub := (v_build->>'subtotal')::numeric;
  -- Discount on the FRP shell rate: a percentage of it, or rupees off each sq ft. Older quotations keep
  -- their flat discount (mode "amount").
  select l into v_shell from jsonb_array_elements(v_build->'lines') l where l->>'code' = 'shell' limit 1;
  v_discount := case v_req.discount_mode
    when 'percent' then round(coalesce((v_shell->>'amount')::numeric, 0) * v_req.discount_value / 100, 2)
    when 'per_sqft' then round(coalesce((v_shell->>'qty')::numeric, 0) * v_req.discount_value, 2)
    else v_req.discount end;
  v_discount := least(v_discount, v_sub);
  v_total := round((v_sub - v_discount) / v_round) * v_round;
  if v_direct then
    select i->>'text' into v_block from jsonb_array_elements(v_build->'issues') i where i->>'level' = 'block' limit 1;
    if v_block is not null then perform cac.fail(v_block || ' Add it in Settings, then try again.'); end if;
  end if;
  select * into v_prev from cac.frp_quote where requirement_id = p_requirement order by version desc limit 1;
  v_version := coalesce(v_prev.version, 0) + 1;
  -- The base number is the first quotation's number; each version adds -V<n>
  v_ref := case when v_prev.id is null then cac.frp_next_ref(v_staff.name) else split_part(v_prev.reference, '-', 1) end || '-V' || v_version;
  update cac.frp_quote set status = 'superseded' where requirement_id = p_requirement and status <> 'superseded';
  v_quote := cac.put('frp_quote', jsonb_build_object(
    'name', format('%s · %s · %s × %s ft', v_req.customer_name, v_req.location, trim_scale((v_build#>>'{pool,length_ft}')::numeric), trim_scale((v_build#>>'{pool,width_ft}')::numeric)),
    'reference', v_ref, 'requirement_id', p_requirement, 'version', v_version,
    'quote_date', v_today, 'valid_till', v_today + (v_build#>>'{terms,validity_days}')::int,
    'proposal', (v_build - 'lines' - 'issues' - 'subtotal' - 'total') || jsonb_build_object(
      'customer', jsonb_build_object('name', v_req.customer_name, 'location', v_req.location, 'phone', v_req.phone, 'email', v_req.email, 'address', v_req.address),
      'requirement_number', v_req.number,
      'prepared_by', jsonb_build_object('name', v_staff.name, 'user_id', v_req.created_by),
      'discount', v_discount, 'discount_mode', v_req.discount_mode, 'discount_value', v_req.discount_value,
      'shell_rate_after_discount', case when v_req.discount_mode in ('percent', 'per_sqft') and v_shell is not null
        then round((v_shell->>'rate')::numeric - v_discount / nullif((v_shell->>'qty')::numeric, 0), 2) end),
    'lines', v_build->'lines', 'issues', v_build->'issues', 'subtotal', v_build->'subtotal', 'total', v_total,
    'payments', cac.frp_payments(v_total, v_build#>'{terms,payment}'),
    'status', case when v_direct then 'approved' else 'draft' end, 'created_by', p_actor)
    || case when v_direct then jsonb_build_object('approved_by', p_actor, 'approved_at', now()) else '{}'::jsonb end);
  update cac.frp_requirement set quote_id = (v_quote->>'id')::uuid, return_note = null,
    status = case when v_direct then 'approved' else 'submitted' end where id = p_requirement;
  perform cac.log(p_actor, 'frp.quote_prepared', v_quote->>'id', jsonb_build_object('agent', 'FRP quotation agent', 'reference', v_ref,
    'requirement', v_req.number, 'total', v_quote->'total', 'auto', v_build->'auto', 'office_prices', v_req.price_overrides,
    'discount', v_discount, 'direct', v_direct));
  return v_quote;
end $$;

-- The flat discount (as in 0015) also resets the discount mode, so the two never mix.
create or replace function cac.set_frp_discount(p_quote uuid, p_amount numeric, p_reason text default '')
returns jsonb language plpgsql security definer set search_path = cac, public as $$
begin
  update cac.frp_requirement set discount_mode = 'amount', discount_value = null
    where id = (select requirement_id from cac.frp_quote where id = p_quote);
  return cac.set_frp_shell_discount(p_quote, 'amount', p_amount, p_reason);
end $$;

-- Discount by percentage of the shell rate, rupees off each sq ft of shell, or a flat amount
create or replace function cac.set_frp_shell_discount(p_quote uuid, p_mode text, p_value numeric, p_reason text default '')
returns jsonb language plpgsql security definer set search_path = cac, public as $$
declare
  v_actor cac.staff := cac.require_role(auth.uid(), array['commercial']);
  v_q cac.frp_quote;
  v_req cac.frp_requirement;
  v_value numeric := round(coalesce(p_value, 0), 2);
  v_reason text := btrim(coalesce(p_reason, ''));
  v_shell jsonb;
  v_new jsonb;
begin
  select * into v_q from cac.frp_quote where id = p_quote for update;
  if not found then perform cac.fail('Quotation not found.', 'P0404'); end if;
  if v_q.status not in ('draft','approved') then perform cac.fail('Open the latest version of this quotation to change the discount.'); end if;
  if coalesce(v_q.proposal->>'product', 'frp') <> 'frp' and p_mode <> 'amount' then
    perform cac.fail('A percentage or per sq ft discount applies to FRP pool quotations only.');
  end if;
  if p_mode not in ('amount', 'percent', 'per_sqft') then perform cac.fail('Choose a discount by percentage or by amount.'); end if;
  select l into v_shell from jsonb_array_elements(v_q.lines) l where l->>'code' = 'shell' limit 1;
  if p_mode = 'percent' and (v_value < 0 or v_value > 100) then perform cac.fail('Enter a discount between 0% and 100%.'); end if;
  if p_mode = 'per_sqft' and (v_value < 0 or v_value > coalesce((v_shell->>'rate')::numeric, 0)) then
    perform cac.fail(format('Enter a discount between ₹0 and the shell rate (₹%s per sq ft).', trim_scale(coalesce((v_shell->>'rate')::numeric, 0))));
  end if;
  if p_mode = 'amount' then
    if v_value < 0 or v_value > 1000000000 then perform cac.fail('Enter a discount of zero or more, in rupees.'); end if;
    if v_value > v_q.subtotal then perform cac.fail('The discount cannot be more than the package price before discount.'); end if;
  end if;
  if v_value > 0 and char_length(v_reason) < 3 then perform cac.fail('Give a reason for the discount.'); end if;
  if char_length(v_reason) > 300 then perform cac.fail('Keep the discount reason under 300 characters.'); end if;
  select * into v_req from cac.frp_requirement where id = v_q.requirement_id for update;
  update cac.frp_requirement
    set discount_mode = p_mode,
        discount_value = case when p_mode = 'amount' then null else v_value end,
        discount = case when p_mode = 'amount' then v_value else 0 end,
        discount_reason = nullif(v_reason, '')
    where id = v_req.id;
  v_new := cac.frp_generate(v_req.id, v_actor.user_id);
  perform cac.log(v_actor.user_id, 'frp.discount_set', v_new->>'id', jsonb_build_object('reference', v_new->>'reference',
    'replaces', v_q.reference, 'mode', p_mode, 'value', v_value, 'discount', (v_new->'proposal'->>'discount')::numeric,
    'reason', nullif(v_reason, ''), 'total', v_new->'total'));
  return v_new;
end $$;

revoke all on function cac.set_frp_shell_discount(uuid, text, numeric, text) from public, anon, authenticated, service_role;
grant execute on function cac.set_frp_shell_discount(uuid, text, numeric, text) to authenticated;
