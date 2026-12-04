-- ============================================================================
-- FRP quotations, sixth round (requirements from the sales team):
-- * Main pool: length capped at 40 ft, depth 4.5 ft by default (editable).
-- * Kids pool (optional): length, width, height. Separate kids pool: its own length capped at
--   40 ft and its own skimmer, drain, inlet and light. Integrated kids pool: main + kids length
--   together capped at 40 ft, and one extra light.
-- * Sit out (optional): side and size, default 18 × 18 in. Steps (optional): number of 1 × 1 ft
--   steps. Both reduce the pool area and volume, so the shell price follows the area.
-- * Water volume up to 50,000 L: 450Ø filter, 1 hp pump, 9 m hose, package ₹1,45,000.
--   Above 50,000 L: 650Ø filter, 2 hp pump, 11 m hose, package ₹1,65,000.
-- * Water descents 0–4; special requirements (jacuzzi sizes, extra lights); robotic cleaner;
--   fountain choice (Lion, Dolphin, Swan, Sea horse, or none).
-- * Quotation references end in -V1, -V2, ... (was -R1, -R2 ...). A new version is V2, V3 ...
-- Filter capacity and media come from the multiport valve sheet (M18 = 450 mm: 8 m³/h, 40 kg
-- silica sand; M25 = 650 mm: 16 m³/h, 155 kg). The robotic cleaner price (Minder list ₹45,000 × 2)
-- is still an assumption.
-- ============================================================================

-- ── Price list ─────────────────────────────────────────────────────────────
update cac.frp_price set name = 'FRP 2026 filtration package up to 50,000 litres: 450Ø top-mount filter with 1.5" multiport valve, 1 hp pump, 9 m hose, skimmer, inlets, drains, suction point, 4-step ladder, lights with driver, plumbing and electrical to 10 ft, maintenance kit, installation in 4 visits, after-sales service',
  note = 'FILTRATION.pdf and sales rule: ₹1,45,000 up to 50,000 litres.'
  where code = 'filtration_basic';

insert into cac.frp_price (code, sort, grp, name, unit, rate, description, note) values
  ('filtration_650', 21, 'package', 'FRP 2026 filtration package above 50,000 litres: 650Ø top-mount filter, 2 hp pump, 11 m hose, with the same contents', 'set', 165000, null,
   'Sales team rule: above 50,000 litres the package is ₹1,65,000.'),
  ('robot_cleaner', 43, 'upgrade', 'Robotic pool cleaner', 'no', 90000, 'An automatic robot that cleans the pool floor and walls.',
   'Minder list ACC-Robot-W ₹45,000 × 2 (add-ons at 2× Minder list). Confirm before quoting.')
on conflict (code) do nothing;

-- ── Details: validation and the new requirement fields ─────────────────────
create or replace function cac.frp_details(p jsonb)
returns jsonb language plpgsql stable as $$
declare
  v_l numeric; v_w numeric; v_d numeric; v_swap numeric;
  v_colour text; v_kcolour text; v_size numeric;
  v_kids jsonb := null; v_ktype text; v_kl numeric; v_kw numeric; v_kh numeric;
  v_sit jsonb := null; v_side text; v_sl numeric; v_sw numeric;
  v_steps int; v_desc int; v_special jsonb := '[]'; v_fountain text; v_robot boolean;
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

  -- Kids pool
  if jsonb_typeof(p->'kids') = 'object' and coalesce((p->'kids'->>'enabled')::boolean, false) then
    v_ktype := p->'kids'->>'type';
    if v_ktype not in ('integrated', 'separate') then perform cac.fail('Choose whether the kids pool is integrated in the main pool or a separate pool.'); end if;
    v_kl := cac.frp_num(p->'kids', 'length_ft', 'Kids pool length (ft)', 2, 40);
    v_kw := cac.frp_num(p->'kids', 'width_ft', 'Kids pool width (ft)', 2, 30);
    v_kh := cac.frp_num(p->'kids', 'height_ft', 'Kids pool height (ft)', 1, 6);
    if v_kl is null or v_kw is null or v_kh is null then perform cac.fail('Enter the kids pool length, width and height in feet.'); end if;
    if v_ktype = 'integrated' and v_l + v_kl > 40 then
      perform cac.fail('An integrated kids pool and the main pool together cannot be longer than 40 ft.');
    end if;
    v_kcolour := coalesce(nullif(btrim(p->'kids'->>'colour'), ''), v_colour);
    if v_kcolour not in ('Dark blue','Light blue','Aqua','Mixed blue mosaic') then perform cac.fail('Choose the kids pool tile colour.'); end if;
    v_kids := jsonb_build_object('type', v_ktype, 'length_ft', v_kl, 'width_ft', v_kw, 'height_ft', v_kh, 'colour', v_kcolour);
  end if;

  -- Sit out
  if jsonb_typeof(p->'sit_out') = 'object' and coalesce((p->'sit_out'->>'enabled')::boolean, false) then
    v_side := p->'sit_out'->>'side';
    if v_side not in ('Left', 'Right', 'Front', 'Back') then perform cac.fail('Choose the side of the sit out.'); end if;
    v_sl := coalesce(cac.frp_num(p->'sit_out', 'length_in', 'Sit out length (in)', 6, 72), 18);
    v_sw := coalesce(cac.frp_num(p->'sit_out', 'width_in', 'Sit out width (in)', 6, 72), 18);
    v_sit := jsonb_build_object('side', v_side, 'length_in', v_sl, 'width_in', v_sw);
  end if;

  v_steps := coalesce(cac.frp_num(p, 'steps', 'Number of steps', 0, 10, true), 0);
  v_desc := coalesce(cac.frp_num(p, 'water_descents', 'Water descents', 0, 4, true), 0);

  if jsonb_typeof(p->'special') = 'array' then
    if exists (select 1 from jsonb_array_elements(p->'special') e
               where jsonb_typeof(e) <> 'string' or e #>> '{}' not in ('Jacuzzi 2-seater', 'Jacuzzi 4-seater', 'Jacuzzi 6-seater', 'Jacuzzi 8-seater', 'Jacuzzi 10-seater', 'Extra lights')) then
      perform cac.fail('Choose special requirements from the list.');
    end if;
    select coalesce(jsonb_agg(e #>> '{}' order by e #>> '{}'), '[]') into v_special from jsonb_array_elements(p->'special') e;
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
    'kids', v_kids, 'sit_out', v_sit, 'steps', v_steps, 'water_descents', v_desc, 'special', v_special,
    'fountain', v_fountain, 'robot_cleaner', v_robot, 'upgrades', v_upgrades,
    'notes', nullif(v_notes, ''));
end $$;

-- ── The agent ──────────────────────────────────────────────────────────────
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
  v_lights int; v_skim int; v_drain int; v_inlet int; v_sep int := 0;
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
  -- Lights: perimeter ÷ 8 (at least 3) for the main pool; one more for a kids pool, either way
  v_lights := greatest(3, ceil(v_perim / 8)::int) + case when kids is not null then 1 else 0 end;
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

-- ── Generate: versions are V1, V2, V3 ... ───────────────────────────────────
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
begin
  select * into v_req from cac.frp_requirement where id = p_requirement for update;
  if not found then perform cac.fail('Requirement not found.', 'P0404'); end if;
  select * into v_staff from cac.staff where user_id = v_req.created_by;
  v_build := cac.frp_build(v_req.details, v_req.price_overrides);
  v_direct := v_req.direct_quote;
  v_round := coalesce((v_build#>>'{terms,round_to}')::numeric, 10);
  v_sub := (v_build->>'subtotal')::numeric;
  v_discount := least(v_req.discount, v_sub);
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
      'discount', v_discount),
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
