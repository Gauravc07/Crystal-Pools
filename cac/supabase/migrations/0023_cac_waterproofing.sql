-- ============================================================================
-- CAC · Waterproofing quotations (fourth quotation category)
--
-- Per sq ft (before GST):
--   Surface prep ₹30 · Chemical coat ₹120 · Plaster ₹100   (always included)
--   Brick bat for floor ₹250                                (optional)
-- The area is the length × breadth, plus 5% (the charged area is 105 sq ft for 100 sq ft).
-- Quotations are numbered WP/<initials>/<yy>/<Mon>/<nn>-V<n>, approved on creation.
-- ============================================================================

alter table cac.frp_price drop constraint frp_price_grp_check;
alter table cac.frp_price add constraint frp_price_grp_check check (grp in ('package','upgrade','jacuzzi','styling','waterproofing'));

insert into cac.frp_price (code, sort, grp, name, unit, rate, description, note) values
  ('waterproof_prep',      501, 'waterproofing', 'Surface preparation',   'sq ft', 30,  'Surface preparation, per sq ft, before GST', 'Waterproofing price list'),
  ('waterproof_chemical',  502, 'waterproofing', 'Chemical coat',         'sq ft', 120, 'Chemical coat, per sq ft, before GST', 'Waterproofing price list'),
  ('waterproof_plaster',   503, 'waterproofing', 'Plaster',               'sq ft', 100, 'Plaster, per sq ft, before GST', 'Waterproofing price list'),
  ('waterproof_brick_bat', 504, 'waterproofing', 'Brick bat for the floor (optional)', 'sq ft', 250, 'Brick bat for the floor, per sq ft, before GST', 'Waterproofing price list');

alter table cac.frp_requirement drop constraint frp_requirement_type_check;
alter table cac.frp_requirement add constraint frp_requirement_type_check check (type in ('frp_pool','jacuzzi_system','styling','waterproofing'));

-- Validates the waterproofing form
create or replace function cac.waterproof_details(p jsonb)
returns jsonb language plpgsql stable as $$
declare
  v_len numeric;
  v_br numeric;
begin
  if jsonb_typeof(p) is distinct from 'object' then perform cac.fail('Enter the length and breadth of the area to waterproof.'); end if;
  v_len := cac.frp_num(p, 'length_ft', 'Length (ft)', 1, 300);
  v_br := cac.frp_num(p, 'breadth_ft', 'Breadth (ft)', 1, 300);
  if v_len is null or v_br is null then perform cac.fail('Enter the length and breadth in feet.'); end if;
  return jsonb_build_object('length_ft', v_len, 'breadth_ft', v_br, 'brick_bat', coalesce((p->>'brick_bat')::boolean, false));
end $$;

-- The price build: surface prep, chemical coat and plaster; brick bat when chosen. Charged area is area plus 5%.
create or replace function cac.waterproof_build(p jsonb, p_rates jsonb default '{}')
returns jsonb language plpgsql stable as $$
declare
  t jsonb := (select terms from cac.frp_config where id = 1);
  v_rates jsonb := coalesce(p_rates, '{}');
  v_len numeric := (p->>'length_ft')::numeric;
  v_br numeric := (p->>'breadth_ft')::numeric;
  v_brick boolean := coalesce((p->>'brick_bat')::boolean, false);
  v_area numeric := round(v_len * v_br, 2);
  v_billable numeric := round(v_area * 1.05, 2);
  v_codes text[] := array['waterproof_prep', 'waterproof_chemical', 'waterproof_plaster'];
  v_code text;
  r cac.frp_price;
  v_rate numeric;
  v_amount numeric;
  v_sub numeric := 0;
  v_lines jsonb := '[]';
  v_issues jsonb := '[]';
begin
  if v_brick then v_codes := v_codes || array['waterproof_brick_bat']; end if;
  foreach v_code in array v_codes loop
    select * into r from cac.frp_price where code = v_code;
    v_rate := coalesce((v_rates->>v_code)::numeric, r.rate);
    if r.code is null or v_rate is null then
      v_issues := v_issues || jsonb_build_array(jsonb_build_object('level', 'block', 'text', format('The price list has no rate for %s.', coalesce(r.name, v_code))));
      v_amount := 0;
    else
      v_amount := round(v_billable * v_rate, 2);
    end if;
    v_sub := v_sub + v_amount;
    v_lines := v_lines || jsonb_build_array(jsonb_build_object('code', v_code, 'name', coalesce(r.name, v_code), 'unit', 'sq ft',
      'qty', v_billable, 'rate', v_rate, 'list_rate', r.rate, 'edited', v_rates ? v_code, 'amount', v_amount));
  end loop;
  return jsonb_build_object(
    'product', 'waterproofing', 'upgrades', '[]'::jsonb,
    'waterproofing', jsonb_build_object('lengthFt', v_len, 'breadthFt', v_br, 'areaSqft', v_area,
      'billableSqft', v_billable, 'extraPercent', 5, 'brickBat', v_brick,
      'included', case when v_brick then jsonb_build_array('Surface preparation', 'Chemical coat', 'Plaster', 'Brick bat for the floor')
                       else jsonb_build_array('Surface preparation', 'Chemical coat', 'Plaster') end),
    'terms', coalesce(t, '{}'),
    'lines', v_lines, 'issues', v_issues, 'subtotal', v_sub);
end $$;

-- Reference numbers for waterproofing quotations: WP/<initials>/<yy>/<Mon>/<nn>
create or replace function cac.wp_next_ref(p_name text)
returns text language plpgsql as $$
declare
  v_d date := (now() at time zone 'Asia/Kolkata')::date;
  v_words text[] := regexp_split_to_array(btrim(regexp_replace(coalesce(p_name, ''), '[^A-Za-z ]', '', 'g')), '\s+');
  v_initials text := upper(coalesce(left(v_words[1], 1), '') || coalesce(left(v_words[2], 1), ''));
  v_key text := to_char(v_d, 'YY') || '-' || to_char(v_d, 'Mon');
  v_n int;
begin
  if v_initials = '' then v_initials := 'CP'; end if;
  insert into cac.doc_counter (prefix, fy, n) values ('WP', v_key, 1)
    on conflict (prefix, fy) do update set n = cac.doc_counter.n + 1 returning n into v_n;
  return format('WP/%s/%s/%s/%s', v_initials, to_char(v_d, 'YY'), to_char(v_d, 'Mon'), case when v_n < 100 then lpad(v_n::text, 2, '0') else v_n::text end);
end $$;

-- Waterproofing quotation: same versioning, approval and payment rules as the other quotations
create or replace function cac.waterproof_generate(p_requirement uuid, p_actor uuid)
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
  v_quote jsonb;
begin
  select * into v_req from cac.frp_requirement where id = p_requirement for update;
  if not found then perform cac.fail('Requirement not found.', 'P0404'); end if;
  select * into v_staff from cac.staff where user_id = v_req.created_by;
  v_build := cac.waterproof_build(v_req.details, v_req.price_overrides);
  v_round := coalesce((v_build#>>'{terms,round_to}')::numeric, 10);
  v_sub := (v_build->>'subtotal')::numeric;
  v_discount := least(v_req.discount, v_sub);
  v_total := round((v_sub - v_discount) / v_round) * v_round;
  select i->>'text' into v_block from jsonb_array_elements(v_build->'issues') i where i->>'level' = 'block' limit 1;
  if v_block is not null then perform cac.fail(v_block || ' Add it in Settings, then try again.'); end if;
  select * into v_prev from cac.frp_quote where requirement_id = p_requirement order by version desc limit 1;
  v_version := coalesce(v_prev.version, 0) + 1;
  v_ref := case when v_prev.id is null then cac.wp_next_ref(v_staff.name) else split_part(v_prev.reference, '-', 1) end || '-V' || v_version;
  update cac.frp_quote set status = 'superseded' where requirement_id = p_requirement and status <> 'superseded';
  v_quote := cac.put('frp_quote', jsonb_build_object(
    'name', format('%s · %s · Waterproofing %s sq ft', v_req.customer_name, v_req.location, trim_scale((v_build#>>'{waterproofing,areaSqft}')::numeric)),
    'reference', v_ref, 'requirement_id', p_requirement, 'version', v_version,
    'quote_date', v_today, 'valid_till', v_today + (v_build#>>'{terms,validity_days}')::int,
    'proposal', (v_build - 'lines' - 'issues' - 'subtotal') || jsonb_build_object(
      'customer', jsonb_build_object('name', v_req.customer_name, 'location', v_req.location, 'phone', v_req.phone, 'email', v_req.email, 'address', v_req.address),
      'requirement_number', v_req.number,
      'prepared_by', jsonb_build_object('name', v_staff.name, 'user_id', v_req.created_by),
      'discount', v_discount,
      'total_before_gst', v_total),
    'lines', v_build->'lines', 'issues', v_build->'issues', 'subtotal', v_build->'subtotal', 'total', v_total,
    'payments', cac.frp_payments(v_total, v_build#>'{terms,payment}'),
    'status', 'approved', 'approved_by', p_actor, 'approved_at', now(), 'created_by', p_actor));
  update cac.frp_requirement set quote_id = (v_quote->>'id')::uuid, return_note = null, status = 'approved' where id = p_requirement;
  perform cac.log(p_actor, 'frp.quote_prepared', v_quote->>'id', jsonb_build_object('agent', 'Waterproofing quotation agent', 'reference', v_ref,
    'requirement', v_req.number, 'total', v_quote->'total', 'office_prices', v_req.price_overrides, 'discount', v_discount));
  return v_quote;
end $$;

-- FRP quotations: waterproofing requirements go to their own agent (the rest is as in 0022)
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
  if v_req.type = 'jacuzzi_system' then return cac.jacuzzi_generate(p_requirement, p_actor); end if;
  if v_req.type = 'styling' then return cac.styling_generate(p_requirement, p_actor); end if;
  if v_req.type = 'waterproofing' then return cac.waterproof_generate(p_requirement, p_actor); end if;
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

-- Submit: FRP pools, jacuzzi systems, styling or waterproofing. Every requirement is direct.
create or replace function cac.submit_frp_requirement(p_values jsonb, p_id uuid default null)
returns jsonb language plpgsql security definer set search_path = cac, public as $$
declare
  v_actor cac.staff := cac.require_role(auth.uid(), array['field','sales','commercial']);
  v_old cac.frp_requirement;
  v_type text := coalesce(nullif(p_values->>'type', ''), 'frp_pool');
  v_name text := btrim(coalesce(p_values->>'customer_name', ''));
  v_phone text := btrim(coalesce(p_values->>'phone', ''));
  v_email text := lower(btrim(coalesce(p_values->>'email', '')));
  v_location text := btrim(coalesce(p_values->>'location', ''));
  v_address text := btrim(coalesce(p_values->>'address', ''));
  v_referred text := btrim(coalesce(p_values->>'referred_by', ''));
  v_visit date;
  v_details jsonb;
  v_req jsonb;
  v_quote jsonb;
begin
  if v_type not in ('frp_pool', 'jacuzzi_system', 'styling', 'waterproofing') then perform cac.fail('Choose the requirement type.'); end if;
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
  if v_type = 'jacuzzi_system' then
    v_details := cac.jacuzzi_details(p_values->'details');
  elsif v_type = 'styling' then
    v_details := cac.styling_details(p_values->'details');
  elsif v_type = 'waterproofing' then
    v_details := cac.waterproof_details(p_values->'details');
  else
    v_details := cac.frp_details(p_values->'details');
  end if;
  if p_id is not null then
    select * into v_old from cac.frp_requirement where id = p_id for update;
    if not found then perform cac.fail('Requirement not found.', 'P0404'); end if;
    if v_actor.role = 'field' and v_old.created_by <> v_actor.user_id then perform cac.fail('You can only change your own requirements.', '42501'); end if;
    if v_old.type <> v_type then perform cac.fail('A requirement cannot change its type. Enter a new requirement instead.'); end if;
  end if;
  v_req := cac.put('frp_requirement', jsonb_build_object(
      'id', p_id, 'name', v_name || ' · ' || v_location, 'number', coalesce(v_old.number, cac.next_no('REQ')), 'type', v_type,
      'customer_name', v_name, 'phone', v_phone, 'email', nullif(v_email, ''), 'location', v_location, 'address', nullif(v_address, ''),
      'referred_by', nullif(v_referred, ''), 'visit_date', v_visit, 'details', v_details, 'direct_quote', true,
      'status', 'submitted', 'return_note', null)
    || case when p_id is null then jsonb_build_object('created_by', v_actor.user_id) else '{}'::jsonb end);
  perform cac.log(v_actor.user_id, case when p_id is null then 'frp.requirement_submitted' else 'frp.requirement_changed' end, v_req->>'id',
    jsonb_build_object('number', v_req->>'number', 'direct', true, 'type', v_type));
  v_quote := cac.frp_generate((v_req->>'id')::uuid, v_actor.user_id);
  return jsonb_build_object('requirement', cac.get('frp_requirement', (v_req->>'id')::uuid), 'quote', v_quote);
end $$;

-- Internal helpers: nobody calls them directly.
revoke all on function cac.waterproof_details(jsonb) from public, anon, authenticated;
revoke all on function cac.waterproof_build(jsonb, jsonb) from public, anon, authenticated;
revoke all on function cac.wp_next_ref(text) from public, anon, authenticated;
revoke all on function cac.waterproof_generate(uuid, uuid) from public, anon, authenticated;
