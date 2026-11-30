-- ============================================================================
-- FRP quotations, fourth round: the FRP 2026 filtration package (FILTRATION.pdf).
-- * One package priced at ₹1,45,000 (replaces the basic/advanced filtration lines, and the
--   separate filter, media, pump, skimmer, jet, drain, suction, ladder, light, driver, remote,
--   plumbing, maintenance kit, installation and dispenser lines). The quote is now:
--   the FRP shell (₹1,000 per sq ft of surface) + the filtration package + optional upgrades.
-- * Package contents by the agent: 450Ø top-mount filter with 1.5" multiport valve, 1 hp pump,
--   1 skimmer, 2 inlets, 1 drain point, 1 suction point at the centre of the pool, 1 four-step
--   ladder, lights (perimeter ÷ 8, at least 3) with driver, hose 9 m under 30 ft long and 11 m
--   from 30 ft, plumbing and electrical material up to 10 ft from the pool, maintenance kit,
--   installation in 4 visits, after-sales service.
-- * Optional upgrades added: turbo jet inlet (₹3,000 each), 2-step kids ladder (price on request).
-- * Quotations already prepared keep their prices and are not held back by a later price change:
--   the "price list changed after this quotation was prepared" check no longer blocks approval.
-- Not in the sheet, so kept as before: filter media 100 kg, and the 450Ø filter's flow capacity
-- (10 m³/h, used only for the engineer warning). Confirm both.
-- ============================================================================

-- ── Price list ─────────────────────────────────────────────────────────────
delete from cac.frp_price where code = 'filtration_adv';

update cac.frp_price set name = 'FRP 2026 filtration package: 450Ø top-mount filter with 1.5" multiport valve, 1 hp pump, skimmer, 2 inlets, drain, suction point, 4-step ladder, lights with driver, hose, plumbing and electrical to 10 ft, maintenance kit, installation in 4 visits, after-sales service',
  rate = 145000, note = 'FILTRATION.pdf, FRP 2026: ₹1,45,000 for the whole package.'
  where code = 'filtration_basic';

update cac.frp_price set note = 'Not priced separately since FRP 2026 filtration sheet: included in the filtration package.'
  where code in ('filter_650', 'filter_700', 'media', 'pump_1_5', 'pump_2', 'skimmer', 'jet', 'drain', 'suction', 'ladder',
                 'light', 'driver', 'remote', 'plumbing', 'kit', 'dispenser', 'install');

insert into cac.frp_price (code, sort, grp, name, unit, rate, description, note) values
  ('turbo_jet', 41, 'upgrade', 'Turbo jet inlet', 'no', 3000, 'A powerful jet of water for a current in the pool.',
   'FILTRATION.pdf: extra cost per turbo jet inlet.'),
  ('kids_ladder', 42, 'upgrade', '2-step ladder for kids pool', 'no', null, 'A small ladder for the children''s pool.',
   'FILTRATION.pdf: extra cost. Price on request until the sales team sets a rate.')
on conflict (code) do nothing;

-- ── The agent ──────────────────────────────────────────────────────────────
create or replace function cac.frp_build(p jsonb, p_rates jsonb default '{}')
returns jsonb language plpgsql stable as $$
declare
  t jsonb := (select terms from cac.frp_config where id = 1);
  v_rates jsonb := coalesce(p_rates, '{}');
  v_l numeric := (p->>'length_ft')::numeric;
  v_w numeric := (p->>'width_ft')::numeric;
  v_d numeric := (p->>'depth_ft')::numeric;
  v_size numeric := (p->>'tile_size_in')::numeric;
  v_water numeric; v_area numeric; v_surface numeric; v_litres numeric; v_flow numeric; v_perimeter numeric;
  v_auto text[] := array['filter','media_kg','pump_hp','inlets','lights','skimmers','drains','suction_points','ladders','hose_m'];
  v_filter text := '450'; v_cap numeric := 10; v_media numeric := 100; v_pump numeric := 1;
  v_lights int; v_skimmers int := 1; v_drains int := 1; v_suction int := 1; v_ladders int := 1; v_hose int;
  v_round numeric := coalesce((t->>'round_to')::numeric, 10);
  v_lines jsonb := '[]'; v_issues jsonb := '[]'; v_upgrades jsonb;
  v_sub numeric := 0; v_amount numeric; v_rate numeric;
  v_line record; r cac.frp_price;
begin
  v_water := round(v_d - (t->>'freeboard_ft')::numeric, 2);
  if v_water < 1 then perform cac.fail('The pool must hold at least 1 ft of water. Increase the depth.'); end if;
  v_area := round(v_l * v_w + 2 * (v_l + v_w) * v_d, 2);
  v_surface := round(v_l * v_w, 2);
  v_litres := round(v_l * v_w * v_water * (t->>'litres_per_cft')::numeric);
  v_flow := round(v_litres / 1000.0 / (t->>'turnover_hours')::numeric, 2);
  v_perimeter := 2 * (v_l + v_w);
  v_lights := greatest(3, ceil(v_perimeter / 8)::int);
  v_hose := case when v_l < 30 then 9 else 11 end;

  if v_flow > v_cap then
    v_issues := v_issues || jsonb_build_array(jsonb_build_object('level', 'warn', 'text',
      format('The pool needs about %s m³/h of filtration for a %s-hour turnover, more than the %sØ filter is rated for (%s m³/h). Ask an engineer to size the filtration.',
        trim_scale(v_flow), trim_scale((t->>'turnover_hours')::numeric), v_filter, v_cap)));
  end if;

  for v_line in select x.code, x.qty from (values
      (1, 'shell', v_area), (2, 'filtration_basic', 1::numeric)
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
      'price', case when x.rate is null then null else round(x.rate * case when f.unit = 'sq ft' then v_surface else 1 end / v_round) * v_round end)
      order by f.sort), '[]')
    into v_upgrades from cac.frp_price f cross join lateral (select coalesce((v_rates->>f.code)::numeric, f.rate) as rate) x
    where f.grp = 'upgrade' and f.code in (select jsonb_array_elements_text(coalesce(p->'upgrades', '[]')));

  return jsonb_build_object(
    'pool', jsonb_build_object('length_ft', v_l, 'width_ft', v_w, 'depth_ft', v_d, 'water_depth_ft', v_water,
      'area_sqft', v_area, 'surface_sqft', v_surface, 'volume_l', v_litres, 'perimeter_ft', v_perimeter,
      'tile_colour', p->>'tile_colour', 'tile_size_in', v_size,
      'tiles_long', floor(v_l * 12 / v_size), 'tiles_wide', floor(v_w * 12 / v_size)),
    'equipment', jsonb_build_object('filter', v_filter, 'filter_capacity_m3h', v_cap, 'media_kg', v_media, 'pump_hp', v_pump,
      'inlets', 2, 'lights', v_lights, 'skimmers', v_skimmers, 'jets', 0, 'drains', v_drains, 'suction_points', v_suction,
      'ladders', v_ladders, 'hose_m', v_hose, 'dispenser', false),
    'auto', to_jsonb(v_auto), 'flow_m3h', v_flow, 'turnover_hours', (t->>'turnover_hours')::numeric,
    'upgrades', v_upgrades, 'notes', p->>'notes',
    'lines', v_lines, 'issues', v_issues, 'subtotal', v_sub, 'total', round(v_sub / v_round) * v_round,
    'terms', t);
end $$;

-- ── Approval: quotations prepared before a price change are approved as they are ──
-- Same as 0015, without the "price list changed after this quotation was prepared" check.
create or replace function cac.review_frp_quote(p_quote uuid, p_decision text, p_note text default '')
returns jsonb language plpgsql security definer set search_path = cac, public as $$
declare
  v_actor cac.staff := cac.require_role(auth.uid(), array['commercial']);
  v_q cac.frp_quote;
  v_cfg cac.frp_config;
  v_today date := (now() at time zone 'Asia/Kolkata')::date;
  v_note text := btrim(coalesce(p_note, ''));
  v_block text;
  v_result jsonb;
begin
  select * into v_q from cac.frp_quote where id = p_quote for update;
  if not found then perform cac.fail('Quotation not found.', 'P0404'); end if;
  if v_q.status <> 'draft' then perform cac.fail('Only a quotation waiting for approval can be approved or sent back.'); end if;
  if char_length(v_note) > 1000 then perform cac.fail('Keep the remark under 1,000 characters.'); end if;
  if p_decision = 'approved' then
    select * into v_cfg from cac.frp_config where id = 1;
    if v_cfg.prices_confirmed_at is null then perform cac.fail('Confirm the FRP price list in Settings before approving quotations.'); end if;
    select i->>'text' into v_block from jsonb_array_elements(v_q.issues) i where i->>'level' = 'block' limit 1;
    if v_block is not null then perform cac.fail(v_block || ' Add it in Settings, then re-run the agent.'); end if;
    v_result := cac.put('frp_quote', jsonb_build_object('id', p_quote, 'status', 'approved', 'approved_by', v_actor.user_id, 'approved_at', now(),
      'quote_date', v_today, 'valid_till', v_today + (v_q.proposal#>>'{terms,validity_days}')::int, 'remark', nullif(v_note, '')));
    update cac.frp_requirement set status = 'approved', return_note = null where id = v_q.requirement_id;
  elsif p_decision = 'returned' then
    if char_length(v_note) < 3 then perform cac.fail('Write what needs to change.'); end if;
    v_result := cac.put('frp_quote', jsonb_build_object('id', p_quote, 'status', 'returned'));
    update cac.frp_requirement set status = 'returned', return_note = v_note where id = v_q.requirement_id;
  else
    perform cac.fail('Choose approve or send back.');
  end if;
  perform cac.log(v_actor.user_id, 'frp.quote_' || p_decision, p_quote::text, jsonb_build_object('reference', v_q.reference, 'note', nullif(v_note, '')));
  return v_result;
end $$;
