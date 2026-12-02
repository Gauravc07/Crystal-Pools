-- ============================================================================
-- FRP quotations, fifth round: every quotation is direct.
-- Anyone who can enter a requirement (field, sales, commercial, admin) gets a quotation at once.
-- It is approved on creation, dated today, and can be opened to print or save as PDF straight away.
-- No approval or send step applies to new quotations. Quotations already waiting for approval
-- (status 'draft') are not changed. Office price edits and discounts still make a new version,
-- which is approved at once too, because the requirement is direct.
-- The discount stays office-only (admin or commercial).
-- ============================================================================

-- Same as 0015, except every requirement is direct and the role check no longer applies to it.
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
  v_visit date;
  v_details jsonb;
  v_req jsonb;
  v_quote jsonb;
begin
  if coalesce(nullif(p_values->>'type', ''), 'frp_pool') <> 'frp_pool' then perform cac.fail('Choose the requirement type.'); end if;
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
      'referred_by', nullif(v_referred, ''), 'visit_date', v_visit, 'details', v_details, 'direct_quote', true,
      'status', 'submitted', 'return_note', null)
    || case when p_id is null then jsonb_build_object('created_by', v_actor.user_id) else '{}'::jsonb end);
  perform cac.log(v_actor.user_id, case when p_id is null then 'frp.requirement_submitted' else 'frp.requirement_changed' end, v_req->>'id',
    jsonb_build_object('number', v_req->>'number', 'direct', true));
  v_quote := cac.frp_generate((v_req->>'id')::uuid, v_actor.user_id);
  return jsonb_build_object('requirement', cac.get('frp_requirement', (v_req->>'id')::uuid), 'quote', v_quote);
end $$;

-- Special price: allowed on a quotation that is waiting for approval or already approved (every
-- quotation is approved when made, so the office can still agree a price with the customer).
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
  if v_q.status not in ('draft','approved') then perform cac.fail('Open the latest version of this quotation to set a special price.'); end if;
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
