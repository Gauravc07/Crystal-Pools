-- ============================================================================
-- CAC · FRP options (sit out, kids pool, water descent, jacuzzi) and tiling 10%
--
-- * Sit out: side is North, South, East or West; length × width × height in inches (default 18 each).
-- * Kids pool: width is the main pool's width (automatic); height cannot be more than the main
--   pool's depth; the tile colour defaults to the main pool's colour (editable).
-- * Water descent: height 1 to 5 ft (drop-down). Each water descent needs one extra pump.
-- * Jacuzzi (FRP): optional 2, 4, 6 or 8 seats; the jacuzzi price is added to the FRP quotation.
-- * Tiling: the 10% extra is added to the tile supply cost only, not to the application cost.
-- ============================================================================

create or replace function cac.frp_details(p jsonb)
returns jsonb language plpgsql stable as $$
declare
  v_l numeric; v_w numeric; v_d numeric; v_swap numeric;
  v_colour text; v_kcolour text; v_size numeric;
  v_kids jsonb := null; v_ktype text; v_kl numeric; v_kh numeric;
  v_sit jsonb := null; v_side text; v_sl numeric; v_sw numeric; v_sh numeric;
  v_steps int; v_desc int; v_desc_ft int; v_special jsonb := '[]'; v_fountain text; v_robot boolean;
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

  -- Sit out: side North, South, East or West; length × width × height in inches
  if jsonb_typeof(p->'sit_out') = 'object' and coalesce((p->'sit_out'->>'enabled')::boolean, false) then
    v_side := p->'sit_out'->>'side';
    if v_side not in ('North', 'South', 'East', 'West') then perform cac.fail('Choose the side of the sit out: North, South, East or West.'); end if;
    v_sl := coalesce(cac.frp_num(p->'sit_out', 'length_in', 'Sit out length (in)', 6, 72), 18);
    v_sw := coalesce(cac.frp_num(p->'sit_out', 'width_in', 'Sit out width (in)', 6, 72), 18);
    v_sh := coalesce(cac.frp_num(p->'sit_out', 'height_in', 'Sit out height (in)', 6, 36), 18);
    v_sit := jsonb_build_object('side', v_side, 'length_in', v_sl, 'width_in', v_sw, 'height_in', v_sh);
  end if;

  v_steps := coalesce(cac.frp_num(p, 'steps', 'Number of steps', 0, 10, true), 0);
  v_desc := coalesce(cac.frp_num(p, 'water_descents', 'Water descents', 0, 4, true), 0);
  -- Water descent height 1 to 5 ft; each water descent needs one extra pump
  v_desc_ft := null;
  if v_desc > 0 then
    v_desc_ft := cac.frp_num(p, 'water_descent_ft', 'Water descent height (ft)', 1, 5, true);
    if v_desc_ft is null then perform cac.fail('Choose the water descent height, 1 to 5 ft.'); end if;
  end if;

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
  -- Fountain and robotic cleaner are optional upgrades too
  select coalesce(jsonb_agg(f.code order by f.sort), '[]') into v_upgrades from cac.frp_price f
    where f.grp = 'upgrade' and (
      f.code in (select jsonb_array_elements_text(coalesce(p->'upgrades', '[]')))
      or (v_fountain <> 'none' and f.code = v_fountain)
      or (v_robot and f.code = 'robot_cleaner'));

  v_notes := btrim(coalesce(p->>'notes', ''));
  if char_length(v_notes) > 2000 then perform cac.fail('Keep the notes under 2,000 characters.'); end if;
  return jsonb_build_object(
    'length_ft', v_l, 'width_ft', v_w, 'depth_ft', v_d, 'tile_colour', v_colour, 'tile_size_in', v_size,
    'kids', v_kids, 'sit_out', v_sit, 'steps', v_steps, 'water_descents', v_desc, 'water_descent_ft', v_desc_ft,
    'jacuzzi_seats', v_jz, 'special', v_special,
    'fountain', v_fountain, 'robot_cleaner', v_robot, 'upgrades', v_upgrades,
    'notes', nullif(v_notes, ''));
end $$;

-- The pool build: as in 0019, plus the jacuzzi price line and the extra pump for water descents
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
  v_jz_code text := case when (p->>'jacuzzi_seats') in ('2', '4', '6', '8') then 'jacuzzi_' || (p->>'jacuzzi_seats') end;
  v_water numeric; v_perim numeric; v_surface numeric; v_litres numeric;
  v_kl numeric; v_kw numeric; v_kh numeric; v_ksurf numeric := 0; v_klit numeric := 0;
  v_sit_ft2 numeric := 0; v_step_ft2 numeric := v_steps;
  v_area numeric; v_total_lit numeric; v_flow numeric;
  v_big boolean; v_filter text; v_cap numeric; v_media numeric; v_pump numeric; v_hose int; v_package text;
  v_lights int; v_skim int; v_drain int; v_inlet int; v_sep int := 0; v_len_total numeric;
  v_extra_pumps int := case when v_desc > 0 then 1 else 0 end;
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
      (1, 'shell', v_area), (2, v_package, 1::numeric), (3, coalesce(v_jz_code, 'none'), case when v_jz_code is null then 0 else 1 end::numeric)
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
      'ladders', 1, 'hose_m', v_hose, 'dispenser', false, 'water_descents', v_desc, 'water_descent_ft', p->'water_descent_ft',
      'extra_pumps', v_extra_pumps, 'steps', v_steps,
      'sit_out', sit, 'kids', kids, 'jacuzzi_seats', v_jz_code is not null, 'special', coalesce(p->'special', '[]'), 'fountain', coalesce(p->>'fountain', 'none'),
      'robot_cleaner', coalesce((p->>'robot_cleaner')::boolean, false)),
    'auto', to_jsonb(v_auto), 'flow_m3h', v_flow, 'turnover_hours', v_turn,
    'upgrades', v_upgrades, 'notes', p->>'notes',
    'lines', v_lines, 'issues', v_issues, 'subtotal', v_sub, 'total', round(v_sub / v_round) * v_round,
    'terms', t);
end $$;

-- Tiling: the 10% extra is on the tile supply cost only; the application cost is on the plain area.
create or replace function cac.styling_build(p jsonb, p_rates jsonb default '{}')
returns jsonb language plpgsql stable as $$
declare
  t jsonb := (select terms from cac.frp_config where id = 1);
  v_rates jsonb := coalesce(p_rates, '{}');
  v_app boolean := p->>'work' = 'application';
  v_len numeric := (p->>'length_ft')::numeric;
  v_br numeric := (p->>'breadth_ft')::numeric;
  v_h numeric := (p->>'height_ft')::numeric;
  v_area numeric;
  v_tile_qty numeric;
  v_series_name text;
  v_code text;
  r cac.frp_price;
  v_rate numeric;
  v_amount numeric;
  v_sub numeric := 0;
  v_lines jsonb := '[]';
  v_issues jsonb := '[]';
begin
  v_series_name := case p->>'series' when 'elantra' then 'Elantra' when 'crystal' then 'Crystal Mosaic' when 'porcelain' then 'Porcelain' else 'Mural' end;
  v_area := case when v_app then v_len * v_br + 2 * (v_len + v_br) * v_h else v_len * v_br end;
  v_area := round(v_area, 2);
  -- The tile supply carries the 10% extra; the application is charged on the area itself
  v_tile_qty := round(v_area * 1.1, 2);

  v_code := 'styling_' || case p->>'series' when 'elantra' then 'elantra' when 'crystal' then 'crystal' when 'porcelain' then 'porcelain' else 'mural' end;
  select * into r from cac.frp_price where code = v_code;
  v_rate := coalesce((v_rates->>v_code)::numeric, r.rate);
  if r.code is null or v_rate is null then
    v_issues := v_issues || jsonb_build_array(jsonb_build_object('level', 'block', 'text', format('The price list has no rate for %s.', v_series_name)));
    v_amount := 0;
  else
    v_amount := round(v_tile_qty * v_rate, 2);
  end if;
  v_sub := v_sub + v_amount;
  v_lines := v_lines || jsonb_build_array(jsonb_build_object('code', v_code, 'name', coalesce(r.name, v_code), 'unit', 'sq ft',
    'qty', v_tile_qty, 'rate', v_rate, 'list_rate', r.rate, 'edited', v_rates ? v_code, 'amount', v_amount));

  if v_app then
    select * into r from cac.frp_price where code = 'styling_application';
    v_rate := coalesce((v_rates->>'styling_application')::numeric, r.rate);
    if r.code is null or v_rate is null then
      v_issues := v_issues || jsonb_build_array(jsonb_build_object('level', 'block', 'text', 'The price list has no rate for tiling application.'));
      v_amount := 0;
    else
      v_amount := round(v_area * v_rate, 2);
    end if;
    v_sub := v_sub + v_amount;
    v_lines := v_lines || jsonb_build_array(jsonb_build_object('code', 'styling_application', 'name', coalesce(r.name, 'Tiling application'), 'unit', 'sq ft',
      'qty', v_area, 'rate', v_rate, 'list_rate', r.rate, 'edited', v_rates ? 'styling_application', 'amount', v_amount));
  end if;

  return jsonb_build_object(
    'product', 'styling', 'upgrades', '[]'::jsonb,
    'styling', jsonb_build_object('work', p->>'work', 'workName', case when v_app then 'Tiling application' else 'Tiling supply' end,
      'series', p->>'series', 'seriesName', v_series_name, 'finish', p->>'finish', 'colour', p->>'colour', 'mix', p->'mix',
      'imagePath', p->>'image_path', 'lengthFt', v_len, 'breadthFt', v_br, 'heightFt', v_h,
      'areaSqft', v_area, 'billableSqft', v_tile_qty, 'extraPercent', 10),
    'terms', coalesce(t, '{}'),
    'lines', v_lines, 'issues', v_issues, 'subtotal', v_sub);
end $$;

revoke all on function cac.styling_build(jsonb, jsonb) from public, anon, authenticated;
