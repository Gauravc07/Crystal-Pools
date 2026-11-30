-- ============================================================================
-- FRP quotations, third round (sales team rules):
-- * The agent decides all equipment. Form choices for equipment are ignored.
--     pools 30 ft and above: 650Ø filter; smaller pools: 650Ø unless the flow needs 700Ø
--     pump 1.5 hp always; 2 skimmers always
--     lights: perimeter (2 × (length + width)) ÷ 8, rounded up, at least 3
--     suction hose 9 m under 30 ft long, 11 m from 30 ft
--     no dispenser unless it is added as a line later
-- * Filtration is one package: ₹1,45,000 basic (under 30 ft), ₹1,65,000 advanced (30 ft and above).
--   The filter, media and pump lines are no longer priced separately.
-- * FRP shell ₹1,000 per sq ft of fiberglass surface.
-- * Heated swimming pool added as an optional upgrade (price on request until set).
-- * Discount: a rupee amount off the package price, with a reason, set by admin or commercial.
-- * Direct quotation: admin or commercial can mark a requirement as direct. Its quotation is
--   approved at once, so there is no approval or send step.
-- * The price list is confirmed by this migration, so approvals are not blocked by the
--   "confirm the price list" gate. Quotations prepared before this migration need Re-run agent.
-- ============================================================================

-- ── Columns ────────────────────────────────────────────────────────────────
alter table cac.frp_requirement
  add column discount numeric not null default 0 check (discount >= 0 and discount <= 1000000000),
  add column discount_reason text check (discount_reason is null or char_length(discount_reason) <= 300),
  add column direct_quote boolean not null default false;

-- ── Price list ─────────────────────────────────────────────────────────────
update cac.frp_price set rate = 1000,
  note = 'Sales team rule, Nov 2026: ₹1,000 per sq ft of fiberglass surface.' where code = 'shell';

update cac.frp_price set note = 'Not priced separately since Nov 2026: included in the filtration package.'
  where code in ('filter_650', 'filter_700', 'media', 'pump_1_5', 'pump_2');

insert into cac.frp_price (code, sort, grp, name, unit, rate, description, note) values
  ('filtration_basic', 19, 'package', 'Filtration package, basic (pools under 30 ft): sand filter, filter media and 1.5 hp pump', 'set', 145000, null,
   'Sales team rule, Nov 2026.'),
  ('filtration_adv', 20, 'package', 'Filtration package, advanced (pools 30 ft and above): 650Ø sand filter, filter media and 1.5 hp pump', 'set', 165000, null,
   'Sales team rule, Nov 2026.'),
  ('heated_pool', 40, 'upgrade', 'Heated swimming pool', 'no', null, 'Swim in warm water in every season.',
   'Price on request until the sales team sets a rate.');

update cac.frp_config set prices_confirmed_at = now(), updated_at = now() where id = 1;

-- ── The agent ──────────────────────────────────────────────────────────────
-- Same signature as 0014, so the grants stay. Equipment comes from the rules only.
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
  v_auto text[] := array['filter','media_kg','pump_hp','lights','skimmers','jets','drains','suction_points','ladders','hose_m','dispenser'];
  v_filter text; v_cap numeric; v_media numeric; v_pump numeric; v_filtration text;
  v_lights int; v_skimmers int; v_jets int; v_drains int; v_suction int; v_ladders int; v_hose int;
  v_dispenser boolean := false;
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

  -- Equipment, by the sales team's rules. Any equipment choice on the form is not used.
  v_filter := case when v_l >= 30 or v_flow <= 16 then '650' else '700' end;
  v_cap := case v_filter when '650' then 16 else 20 end;
  v_media := case v_filter when '650' then 100 else 250 end;
  v_pump := 1.5;
  v_filtration := case when v_l >= 30 then 'filtration_adv' else 'filtration_basic' end;
  v_lights := greatest(3, ceil(v_perimeter / 8)::int);
  v_skimmers := 2;
  v_jets := case when v_litres <= 50000 then 1 else 2 end;
  v_drains := 1;
  v_suction := 0;
  v_ladders := 1;
  v_hose := case when v_l < 30 then 9 else 11 end;

  if v_flow > v_cap then
    v_issues := v_issues || jsonb_build_array(jsonb_build_object('level', 'warn', 'text',
      format('The pool needs about %s m³/h of filtration for a %s-hour turnover, more than the %sØ filter handles (%s m³/h). Ask an engineer to size the filtration.',
        trim_scale(v_flow), trim_scale((t->>'turnover_hours')::numeric), v_filter, v_cap)));
  end if;

  for v_line in select x.code, x.qty from (values
      (1, 'shell', v_area), (2, v_filtration, 1::numeric), (3, 'skimmer', v_skimmers), (4, 'jet', v_jets),
      (5, 'drain', v_drains), (6, 'suction', v_suction), (7, 'ladder', v_ladders), (8, 'light', v_lights),
      (9, 'driver', case when v_lights > 0 then 1 else 0 end), (10, 'remote', case when v_lights > 0 then 1 else 0 end),
      (11, 'plumbing', 1), (12, 'kit', 1), (13, 'dispenser', case when v_dispenser then 1 else 0 end), (14, 'install', 1)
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
      'lights', v_lights, 'skimmers', v_skimmers, 'jets', v_jets, 'drains', v_drains, 'suction_points', v_suction,
      'ladders', v_ladders, 'hose_m', v_hose, 'dispenser', v_dispenser),
    'auto', to_jsonb(v_auto), 'flow_m3h', v_flow, 'turnover_hours', (t->>'turnover_hours')::numeric,
    'upgrades', v_upgrades, 'notes', p->>'notes',
    'lines', v_lines, 'issues', v_issues, 'subtotal', v_sub, 'total', round(v_sub / v_round) * v_round,
    'terms', t);
end $$;

-- Runs the agent for a requirement (with its office prices and discount) and saves the next version.
-- A direct requirement is approved at once; its quotation has no approval or send step.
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
  v_ref := case when v_prev.id is null then cac.frp_next_ref(v_staff.name)
                else split_part(v_prev.reference, '-R', 1) || '-R' || (v_version - 1) end;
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

-- ── Staff actions ──────────────────────────────────────────────────────────

-- As in 0014, plus "Direct quotation" for admin and commercial.
create or replace function cac.submit_frp_requirement(p_values jsonb, p_id uuid default null)
returns jsonb language plpgsql security definer set search_path = cac, public as $$
declare
  v_actor cac.staff := cac.require_role(auth.uid(), array['field','sales','commercial']);
  v_old cac.frp_requirement;
  v_name text := btrim(coalesce(p_values->>'customer_name', ''));
  v_phone text := btrim(coalesce(p_values->>'phone', ''));
  v_email text := lower(btrim(coalesce(p_values->>'email', '')));
  v_location text := btrim(coalesce(p_values->>'location', ''));
  v_address text := btrim(coalesce(p_values->>'address', ''));
  v_referred text := btrim(coalesce(p_values->>'referred_by', ''));
  v_direct boolean := coalesce((p_values->>'direct')::boolean, false);
  v_visit date;
  v_details jsonb;
  v_req jsonb;
  v_quote jsonb;
begin
  if coalesce(nullif(p_values->>'type', ''), 'frp_pool') <> 'frp_pool' then perform cac.fail('Choose the requirement type.'); end if;
  if v_direct and v_actor.role not in ('admin', 'commercial') then perform cac.fail('Only admin or commercial can make a direct quotation.', '42501'); end if;
  if char_length(v_name) not between 2 and 120 then perform cac.fail('Enter the customer name (2–120 characters).'); end if;
  if v_phone !~ '^\+?[0-9][0-9 ()-]{6,22}$' or char_length(regexp_replace(v_phone, '\D', '', 'g')) not between 10 and 13 then
    perform cac.fail('Enter the customer phone number (10 digits, or with the country code).');
  end if;
  if v_email <> '' and v_email !~ '^[^\s@]+@[^\s@]+\.[^\s@]+$' then perform cac.fail('Enter a valid email address, or leave it blank.'); end if;
  if char_length(v_location) not between 2 and 80 then perform cac.fail('Enter the site location (town or city).'); end if;
  if char_length(v_address) > 500 then perform cac.fail('Keep the site address under 500 characters.'); end if;
  if char_length(v_referred) > 120 then perform cac.fail('Keep "Referred by" under 120 characters.'); end if;
  if not cac.blank(p_values, 'visit_date') then
    if (p_values->>'visit_date') !~ '^[0-9]{4}-[0-9]{2}-[0-9]{2}$' then perform cac.fail('Enter a valid visit date.'); end if;
    begin v_visit := (p_values->>'visit_date')::date; exception when others then perform cac.fail('Enter a valid visit date.'); end;
  end if;
  v_details := cac.frp_details(p_values->'details');
  if p_id is not null then
    select * into v_old from cac.frp_requirement where id = p_id for update;
    if not found then perform cac.fail('Requirement not found.', 'P0404'); end if;
    if v_actor.role = 'field' and v_old.created_by <> v_actor.user_id then perform cac.fail('You can only change your own requirements.', '42501'); end if;
  end if;
  v_req := cac.put('frp_requirement', jsonb_build_object(
      'id', p_id, 'name', v_name || ' · ' || v_location, 'number', coalesce(v_old.number, cac.next_no('REQ')), 'type', 'frp_pool',
      'customer_name', v_name, 'phone', v_phone, 'email', nullif(v_email, ''), 'location', v_location, 'address', nullif(v_address, ''),
      'referred_by', nullif(v_referred, ''), 'visit_date', v_visit, 'details', v_details, 'direct_quote', v_direct,
      'status', 'submitted', 'return_note', null)
    || case when p_id is null then jsonb_build_object('created_by', v_actor.user_id) else '{}'::jsonb end);
  perform cac.log(v_actor.user_id, case when p_id is null then 'frp.requirement_submitted' else 'frp.requirement_changed' end, v_req->>'id',
    jsonb_build_object('number', v_req->>'number', 'direct', v_direct));
  v_quote := cac.frp_generate((v_req->>'id')::uuid, v_actor.user_id);
  return jsonb_build_object('requirement', cac.get('frp_requirement', (v_req->>'id')::uuid), 'quote', v_quote);
end $$;

-- Admin or commercial: a discount in rupees off the package price, with a reason. It is a new
-- version, like a price change. A direct quotation is approved at once.
create or replace function cac.set_frp_discount(p_quote uuid, p_amount numeric, p_reason text default '')
returns jsonb language plpgsql security definer set search_path = cac, public as $$
declare
  v_actor cac.staff := cac.require_role(auth.uid(), array['commercial']);
  v_q cac.frp_quote;
  v_req cac.frp_requirement;
  v_amount numeric := round(coalesce(p_amount, 0), 2);
  v_reason text := btrim(coalesce(p_reason, ''));
  v_new jsonb;
begin
  select * into v_q from cac.frp_quote where id = p_quote for update;
  if not found then perform cac.fail('Quotation not found.', 'P0404'); end if;
  if v_q.status not in ('draft','approved') then perform cac.fail('Open the latest version of this quotation to change the discount.'); end if;
  if v_amount < 0 or v_amount > 1000000000 then perform cac.fail('Enter a discount of zero or more, in rupees.'); end if;
  if v_amount > 0 and char_length(v_reason) < 3 then perform cac.fail('Give a reason for the discount.'); end if;
  if v_amount > v_q.subtotal then perform cac.fail('The discount cannot be more than the package price before discount.'); end if;
  if char_length(v_reason) > 300 then perform cac.fail('Keep the discount reason under 300 characters.'); end if;
  select * into v_req from cac.frp_requirement where id = v_q.requirement_id for update;
  update cac.frp_requirement set discount = v_amount, discount_reason = nullif(v_reason, '') where id = v_req.id;
  v_new := cac.frp_generate(v_req.id, v_actor.user_id);
  perform cac.log(v_actor.user_id, 'frp.discount_set', v_new->>'id', jsonb_build_object('reference', v_new->>'reference',
    'replaces', v_q.reference, 'discount', v_amount, 'reason', nullif(v_reason, ''), 'total', v_new->'total'));
  return v_new;
end $$;

-- As in 0012, but a special price is taken off the discounted total, not the list total.
create or replace function cac.set_frp_special_price(p_quote uuid, p_price numeric, p_reason text default '')
returns jsonb language plpgsql security definer set search_path = cac, public as $$
declare
  v_actor cac.staff := cac.require_role(auth.uid(), array['commercial']);
  v_q cac.frp_quote;
  v_round numeric;
  v_total numeric;
  v_result jsonb;
begin
  select * into v_q from cac.frp_quote where id = p_quote for update;
  if not found then perform cac.fail('Quotation not found.', 'P0404'); end if;
  if v_q.status <> 'draft' then perform cac.fail('Only a quotation waiting for approval can be repriced.'); end if;
  v_round := coalesce((v_q.proposal#>>'{terms,round_to}')::numeric, 10);
  if p_price is null then
    v_total := round((v_q.subtotal - coalesce((v_q.proposal->>'discount')::numeric, 0)) / v_round) * v_round;
  else
    if p_price <= 0 or p_price > 1e9 then perform cac.fail('Enter a package price greater than zero.'); end if;
    if char_length(btrim(coalesce(p_reason, ''))) < 3 then perform cac.fail('Give a reason for the special price.'); end if;
    v_total := round(p_price);
  end if;
  v_result := cac.put('frp_quote', jsonb_build_object('id', p_quote, 'total', v_total,
    'special_price', case when p_price is null then null else v_total end,
    'special_reason', case when p_price is null then null else left(btrim(p_reason), 300) end,
    'payments', cac.frp_payments(v_total, v_q.proposal#>'{terms,payment}')));
  perform cac.log(v_actor.user_id, 'frp.special_price', p_quote::text, jsonb_build_object('reference', v_q.reference, 'total', v_total, 'reason', p_reason));
  return v_result;
end $$;

-- ── Workspace snapshot ─────────────────────────────────────────────────────
-- As in 0014; field staff also do not see the discount or its reason.
create or replace function cac.workspace_state()
returns jsonb language plpgsql stable security definer set search_path = cac, public as $$
declare
  v_actor cac.staff := cac.actor(auth.uid());
begin
  if v_actor.role = 'field' then
    return jsonb_build_object(
      'user', to_jsonb(v_actor),
      'users', jsonb_build_array(to_jsonb(v_actor)),
      'records', jsonb_build_object(
        'drawing', '[]'::jsonb, 'drawing_revision', '[]'::jsonb,
        'frp_requirement', (select coalesce(jsonb_agg(to_jsonb(t) - 'price_overrides' - 'discount' - 'discount_reason' order by t.created_at desc), '[]') from cac.frp_requirement t where t.created_by = v_actor.user_id),
        'frp_quote', (select coalesce(jsonb_agg(to_jsonb(q) - 'lines' - 'subtotal' - 'issues' order by q.created_at desc), '[]')
                      from cac.frp_quote q join cac.frp_requirement t on t.id = q.requirement_id
                      where t.created_by = v_actor.user_id and q.status = 'approved')),
      'frp', jsonb_build_object('prices', (select coalesce(jsonb_agg(to_jsonb(f) - 'rate' - 'note' - 'updated_by' order by f.sort), '[]') from cac.frp_price f), 'config', null));
  end if;
  return jsonb_build_object(
    'user', to_jsonb(v_actor),
    'users', (select coalesce(jsonb_agg(to_jsonb(s) order by s.name), '[]') from cac.staff s),
    'records', jsonb_build_object(
      'drawing', (select coalesce(jsonb_agg(to_jsonb(t) order by t.created_at desc), '[]') from cac.drawing t),
      'drawing_revision', (select coalesce(jsonb_agg(to_jsonb(t) order by t.created_at desc), '[]') from cac.drawing_revision t),
      'frp_requirement', (select coalesce(jsonb_agg(to_jsonb(t) order by t.created_at desc), '[]') from cac.frp_requirement t),
      'frp_quote', (select coalesce(jsonb_agg(to_jsonb(t) order by t.created_at desc), '[]') from cac.frp_quote t)),
    'frp', jsonb_build_object('prices', (select coalesce(jsonb_agg(to_jsonb(f) order by f.sort), '[]') from cac.frp_price f), 'config', (select to_jsonb(c) from cac.frp_config c)));
end $$;

-- ── Grants ─────────────────────────────────────────────────────────────────
-- Replaced functions keep their grants; the new one starts closed, then opens to signed-in staff.
revoke all on function cac.set_frp_discount(uuid, numeric, text) from public, anon, authenticated, service_role;
grant execute on function cac.set_frp_discount(uuid, numeric, text) to authenticated;
