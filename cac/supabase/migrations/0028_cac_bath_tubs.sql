-- ============================================================================
-- CAC · Bath tubs (Cresta price list, December 2026) and the bath tub login
--
-- A new role, "bathtub", for the bath tub team: it sees only its own requirements and quotations
-- and can quote bath tubs only. Sales, commercial and field staff can quote bath tubs too.
-- Requirement type "bath_tub": tubs, accessories, steam generators and pressure pumps from the
-- price list, each with a quantity. Prices exclude 18% GST; transport extra.
-- Quotations: BT/<initials>/<yy>/<Mon>/<nn>-V<n>. Payment 50% with the order, 45% before
-- delivery, 5% against installation.
-- ============================================================================

alter table cac.staff drop constraint staff_role_check;
alter table cac.staff add constraint staff_role_check check (role in ('admin','sales','engineer','commercial','project','field','bathtub','viewer'));

alter table cac.frp_requirement drop constraint frp_requirement_type_check;
alter table cac.frp_requirement add constraint frp_requirement_type_check
  check (type in ('frp_pool','jacuzzi_system','styling','waterproofing','equipment','consultancy','bath_tub'));

create table cac.bath_item (
  code text primary key,
  sort int not null,
  grp text not null check (grp in ('massage','plain','accessory','steam','pump')),
  name text not null,
  size text,
  kind text,
  price numeric(12,2) not null check (price >= 0)
);
alter table cac.bath_item enable row level security;
revoke all on cac.bath_item from anon, authenticated;
grant select on cac.bath_item to authenticated;
grant all on cac.bath_item to service_role;
create policy "staff read" on cac.bath_item for select to authenticated using (cac.is_staff());

insert into cac.bath_item (code, sort, grp, name, size, kind, price) values
  ('GBC-J01', 10, 'massage', 'GBC J01 massage bath tub', '1350 / 1500 / 1650 × 762 × 500 mm', 'Single, compact', 90000),
  ('GBC-J03', 20, 'massage', 'GBC J03 massage bath tub', '1500 × 900 × 500 mm', 'Single', 95000),
  ('GBC-03-M', 30, 'massage', 'GBC 03 massage bath tub', '1650 × 900 × 500 mm', 'Single', 95000),
  ('GBC-J02', 40, 'massage', 'GBC J02 massage bath tub', '1800 × 900 × 500 mm', 'Single, long', 95000),
  ('GBC-J04', 50, 'massage', 'GBC J04 massage bath tub', '1700 × 1100 × 500 mm', 'Two person', 130000),
  ('GBC-J05', 60, 'massage', 'GBC J05 massage bath tub', '1800 × 1200 × 500 mm', 'Two person', 150000),
  ('GBC-J06', 70, 'massage', 'GBC J06 massage bath tub', '1500 × 1500 × 500 mm', 'Corner', 150000),
  ('GBC-J07', 80, 'massage', 'GBC J07 massage bath tub', '2100 × 2100 × 1000 mm', 'Round, group', 210000),
  ('GBC-J08', 90, 'massage', 'GBC J08 massage bath tub', 'Customised', 'Built-in', 250000),
  ('GBC-J09', 100, 'massage', 'GBC J09 massage bath tub', 'Customised', 'Freestanding', 250000),
  ('GBC-01', 110, 'plain', 'GBC 01 bath tub', '1350 / 1500 / 1650 × 762 × 500 mm', 'Single, compact', 14500),
  ('GBC-04', 120, 'plain', 'GBC 04 bath tub', '1500 × 900 × 500 mm', 'Single', 18000),
  ('GBC-03', 130, 'plain', 'GBC 03 bath tub', '1650 × 900 × 500 mm', 'Single', 20000),
  ('GBC-02', 140, 'plain', 'GBC 02 bath tub', '1800 × 900 × 500 mm', 'Single, long', 20000),
  ('GBC-J04-P', 150, 'plain', 'GBC J04 Plain bath tub', '1700 × 1100 × 500 mm', 'Two person', 35000),
  ('GBC-J05-P', 160, 'plain', 'GBC J05 Plain bath tub', '1800 × 1200 × 500 mm', 'Two person', 40000),
  ('GBC-J06-P', 170, 'plain', 'GBC J06 Plain bath tub', '1500 × 1500 × 500 mm', 'Corner', 50000),
  ('FP-GBC01', 180, 'accessory', 'Front panel', 'Fits GBC 01', null, 10875),
  ('SP-GBC01', 190, 'accessory', 'Side panel', 'Fits GBC 01', null, 3625),
  ('FP-GBC020304', 200, 'accessory', 'Front panel', 'Fits GBC 02 / 03 / 04', null, 12000),
  ('SP-GBC020304', 210, 'accessory', 'Side panel', 'Fits GBC 02 / 03 / 04', null, 6000),
  ('FP-J0405P', 220, 'accessory', 'Front panel', 'Fits GBC J04 / J05 Plain', null, 12000),
  ('SP-J0405P', 230, 'accessory', 'Side panel', 'Fits GBC J04 / J05 Plain', null, 6000),
  ('CPL-BRASS', 240, 'accessory', 'Brass coupling', 'All bath tubs', null, 1500),
  ('CPL-POPUP', 250, 'accessory', 'Pop-up coupling', 'All bath tubs', null, 3000),
  ('PIL-IN', 260, 'accessory', 'Pillow, Indian', 'All tubs', null, 2000),
  ('PIL-IMP', 270, 'accessory', 'Pillow, imported', 'All tubs', null, 3500),
  ('SG01-4.5', 280, 'steam', 'Steam generator SG01, 4.5 kW', 'Steam room up to 125 cft', 'Digital control panel', 58000),
  ('SG01-6', 290, 'steam', 'Steam generator SG01, 6 kW', 'Steam room up to 175 cft', 'Digital control panel', 60000),
  ('SG02-9', 300, 'steam', 'Steam generator SG02, 9 kW', 'Steam room up to 250 cft', 'Digital control panel', 72000),
  ('SG02-12', 310, 'steam', 'Steam generator SG02, 12 kW', 'Steam room up to 325 cft', 'Digital control panel', 80000),
  ('PP-0.5', 320, 'pump', 'Pressure pump 0.5 HP', 'Electronic control', null, 26500),
  ('PP-1.0-24', 330, 'pump', 'Pressure pump 1.0 HP', '24 L tank', null, 38000),
  ('PP-1.5-24', 340, 'pump', 'Pressure pump 1.5 HP', '24 L tank', null, 48000),
  ('PP-1.5-60', 350, 'pump', 'Pressure pump 1.5 HP', '60 L tank', null, 58000);

-- Bath tub requirement: the items with quantities, the colour and notes
create or replace function cac.bath_details(p jsonb)
returns jsonb language plpgsql stable as $$
declare
  v_items jsonb := '[]';
  v_item jsonb;
  v_qty int;
  v_codes text[] := '{}';
  v_colour text := nullif(btrim(coalesce(p->>'colour', '')), '');
  v_notes text := nullif(btrim(coalesce(p->>'notes', '')), '');
begin
  if jsonb_typeof(p) is distinct from 'object' or jsonb_typeof(p->'items') is distinct from 'array' or jsonb_array_length(p->'items') = 0 then
    perform cac.fail('Add at least one bath tub or item from the price list.');
  end if;
  if jsonb_array_length(p->'items') > 40 then perform cac.fail('Keep one quotation under 40 items.'); end if;
  for v_item in select value from jsonb_array_elements(p->'items') loop
    if not exists (select 1 from cac.bath_item where code = v_item->>'code') then perform cac.fail('Choose the items from the bath tub price list.'); end if;
    if (v_item->>'code') = any(v_codes) then perform cac.fail('Each item appears once. Change its quantity instead.'); end if;
    v_codes := v_codes || (v_item->>'code');
    begin v_qty := (v_item->>'qty')::int; exception when others then v_qty := null; end;
    if v_qty is null or v_qty < 1 or v_qty > 50 then perform cac.fail('Enter the quantity of each item (1 to 50).'); end if;
    v_items := v_items || jsonb_build_array(jsonb_build_object('code', v_item->>'code', 'qty', v_qty));
  end loop;
  if not exists (select 1 from jsonb_array_elements(v_items) i join cac.bath_item b on b.code = i->>'code' where b.grp in ('massage','plain'))
     and not exists (select 1 from jsonb_array_elements(v_items) i join cac.bath_item b on b.code = i->>'code' where b.grp in ('steam','pump')) then
    perform cac.fail('Add a bath tub, a steam generator or a pressure pump. Accessories are quoted with them.');
  end if;
  if v_colour is not null and char_length(v_colour) > 80 then perform cac.fail('Keep the colour under 80 characters.'); end if;
  if v_notes is not null and char_length(v_notes) > 2000 then perform cac.fail('Keep the notes under 2,000 characters.'); end if;
  return jsonb_build_object('items', v_items, 'colour', v_colour, 'notes', v_notes);
end $$;

create or replace function cac.bath_build(p jsonb)
returns jsonb language plpgsql stable as $$
declare
  v_item jsonb;
  v_b cac.bath_item;
  v_qty int;
  v_sub numeric := 0;
  v_lines jsonb := '[]';
begin
  for v_item in select value from jsonb_array_elements(p->'items') loop
    select * into v_b from cac.bath_item where code = v_item->>'code';
    v_qty := (v_item->>'qty')::int;
    v_sub := v_sub + v_b.price * v_qty;
    v_lines := v_lines || jsonb_build_array(jsonb_build_object('code', v_b.code, 'name', v_b.name, 'grp', v_b.grp, 'size', v_b.size,
      'kind', v_b.kind, 'unit', 'each', 'qty', v_qty, 'rate', v_b.price, 'amount', v_b.price * v_qty));
  end loop;
  return jsonb_build_object('product', 'bath_tub', 'upgrades', '[]'::jsonb,
    'bath', jsonb_build_object('items', v_lines, 'colour', p->>'colour', 'notes', p->>'notes', 'brand', 'Cresta', 'price_list', 'December 2026',
      'massage_includes', '6 massage jets and a spinal jet, 1.5 HP imported motor, pneumatic on/off, pressure control switch, multi-colour underwater light, dream pillow, pop-up coupling, front and side panels',
      'payment', jsonb_build_array(
        jsonb_build_object('percent', 50, 'stage', 'Advance with the order'),
        jsonb_build_object('percent', 45, 'stage', 'Before delivery'),
        jsonb_build_object('percent', 5, 'stage', 'Against installation')),
      'delivery', 'About 28 days from the order, subject to stock',
      'warranty', '5 years on the tub, 1 year on the motor'),
    'terms', (select terms from cac.frp_config where id = 1),
    'lines', v_lines, 'issues', '[]'::jsonb, 'subtotal', v_sub);
end $$;

create or replace function cac.bt_next_ref(p_name text)
returns text language plpgsql as $$
declare
  v_d date := (now() at time zone 'Asia/Kolkata')::date;
  v_words text[] := regexp_split_to_array(btrim(regexp_replace(coalesce(p_name, ''), '[^A-Za-z ]', '', 'g')), '\s+');
  v_initials text := upper(coalesce(left(v_words[1], 1), '') || coalesce(left(v_words[2], 1), ''));
  v_key text := to_char(v_d, 'YY') || '-' || to_char(v_d, 'Mon');
  v_n int;
begin
  if v_initials = '' then v_initials := 'CP'; end if;
  insert into cac.doc_counter (prefix, fy, n) values ('BT', v_key, 1)
    on conflict (prefix, fy) do update set n = cac.doc_counter.n + 1 returning n into v_n;
  return format('BT/%s/%s/%s/%s', v_initials, to_char(v_d, 'YY'), to_char(v_d, 'Mon'), case when v_n < 100 then lpad(v_n::text, 2, '0') else v_n::text end);
end $$;

-- Bath tub quotation: approved as soon as it is prepared, like equipment. A flat discount set by
-- commercial comes off the total.
create or replace function cac.bath_generate(p_requirement uuid, p_actor uuid)
returns jsonb language plpgsql as $$
declare
  v_req cac.frp_requirement;
  v_staff cac.staff;
  v_prev cac.frp_quote;
  v_build jsonb;
  v_version int;
  v_ref text;
  v_today date := (now() at time zone 'Asia/Kolkata')::date;
  v_sub numeric;
  v_discount numeric;
  v_total numeric;
  v_quote jsonb;
  v_tubs int;
begin
  select * into v_req from cac.frp_requirement where id = p_requirement for update;
  if not found then perform cac.fail('Requirement not found.', 'P0404'); end if;
  select * into v_staff from cac.staff where user_id = v_req.created_by;
  v_build := cac.bath_build(v_req.details);
  v_sub := (v_build->>'subtotal')::numeric;
  v_discount := least(coalesce(v_req.discount, 0), v_sub);
  v_total := v_sub - v_discount;
  select coalesce(sum((l->>'qty')::int), 0) into v_tubs from jsonb_array_elements(v_build->'lines') l where l->>'grp' in ('massage','plain');
  select * into v_prev from cac.frp_quote where requirement_id = p_requirement order by version desc limit 1;
  v_version := coalesce(v_prev.version, 0) + 1;
  v_ref := case when v_prev.id is null then cac.bt_next_ref(v_staff.name) else split_part(v_prev.reference, '-', 1) end || '-V' || v_version;
  update cac.frp_quote set status = 'superseded' where requirement_id = p_requirement and status <> 'superseded';
  v_quote := cac.put('frp_quote', jsonb_build_object(
    'name', format('%s · %s · %s', v_req.customer_name, v_req.location,
      case when v_tubs = 0 then 'Bath tub items' when v_tubs = 1 then '1 bath tub' else v_tubs || ' bath tubs' end),
    'reference', v_ref, 'requirement_id', p_requirement, 'version', v_version,
    'quote_date', v_today, 'valid_till', v_today + (v_build#>>'{terms,validity_days}')::int,
    'proposal', (v_build - 'lines' - 'issues' - 'subtotal') || jsonb_build_object(
      'customer', jsonb_build_object('name', v_req.customer_name, 'location', v_req.location, 'phone', v_req.phone, 'email', v_req.email, 'address', v_req.address),
      'requirement_number', v_req.number,
      'prepared_by', jsonb_build_object('name', v_staff.name, 'user_id', v_req.created_by),
      'subtotal', v_sub, 'discount', v_discount, 'discount_mode', 'amount', 'total_before_gst', v_total),
    'lines', v_build->'lines', 'issues', '[]'::jsonb, 'subtotal', v_sub, 'total', v_total,
    'payments', jsonb_build_array(
      jsonb_build_object('percent', 50, 'amount', round(v_total * 0.50)),
      jsonb_build_object('percent', 45, 'amount', round(v_total * 0.45)),
      jsonb_build_object('percent', 5, 'amount', v_total - round(v_total * 0.50) - round(v_total * 0.45))),
    'status', 'approved', 'approved_by', p_actor, 'approved_at', now(), 'created_by', p_actor));
  update cac.frp_requirement set quote_id = (v_quote->>'id')::uuid, return_note = null, status = 'approved' where id = p_requirement;
  perform cac.log(p_actor, 'frp.quote_prepared', v_quote->>'id', jsonb_build_object('agent', 'Bath tub quotation', 'reference', v_ref,
    'requirement', v_req.number, 'total', v_total, 'discount', v_discount));
  return v_quote;
end $$;

create or replace function cac.ensure_staff(p_email text, p_name text, p_role text, p_password text)
returns jsonb language plpgsql set search_path = cac, public, extensions as $$
declare
  v_email text := lower(btrim(coalesce(p_email, '')));
  v_name text := btrim(coalesce(p_name, ''));
  v_id uuid;
  v_new boolean := false;
  v_staff cac.staff;
begin
  if v_email !~ '^[^\s@]+@[^\s@]+\.[^\s@]+$' then perform cac.fail('Enter a valid email address.'); end if;
  if v_name = '' then perform cac.fail('Name is required.'); end if;
  if p_role not in ('admin','sales','engineer','commercial','project','field','bathtub','viewer') then perform cac.fail('Invalid role.'); end if;
  if exists (select 1 from cac.staff where email = v_email) then perform cac.fail('This email is already a staff member.', 'P0409'); end if;
  select id into v_id from auth.users where lower(email) = v_email;
  if v_id is null then
    if char_length(coalesce(p_password, '')) not between 12 and 256 then perform cac.fail('Provide a 12–256 character initial password.'); end if;
    v_id := gen_random_uuid();
    v_new := true;
    insert into auth.users (instance_id, id, aud, role, email, encrypted_password, email_confirmed_at,
      raw_app_meta_data, raw_user_meta_data, created_at, updated_at, confirmation_token, recovery_token, email_change_token_new, email_change)
    values ('00000000-0000-0000-0000-000000000000', v_id, 'authenticated', 'authenticated', v_email,
      extensions.crypt(p_password, extensions.gen_salt('bf', 10)), now(),
      '{"provider": "email", "providers": ["email"]}'::jsonb, jsonb_build_object('full_name', v_name), now(), now(), '', '', '', '');
    insert into auth.identities (provider_id, user_id, identity_data, provider, last_sign_in_at, created_at, updated_at)
    values (v_id::text, v_id, jsonb_build_object('sub', v_id::text, 'email', v_email, 'email_verified', true, 'phone_verified', false), 'email', now(), now(), now());
  end if;
  insert into cac.staff (user_id, name, email, role, must_change_password) values (v_id, v_name, v_email, p_role, v_new) returning * into v_staff;
  return to_jsonb(v_staff);
end $$;

create or replace function cac.set_staff(p_user uuid, p_role text, p_active boolean)
returns jsonb language plpgsql security definer set search_path = cac, public as $$
declare
  v_actor cac.staff := cac.require_role(auth.uid(), '{}');
  v_staff cac.staff;
begin
  if p_role not in ('admin','sales','engineer','commercial','project','field','bathtub','viewer') then perform cac.fail('Invalid role.'); end if;
  select * into v_staff from cac.staff where user_id = p_user for update;
  if not found then perform cac.fail('Staff member not found.', 'P0404'); end if;
  if v_staff.role = 'admin' and v_staff.active and (p_role <> 'admin' or not p_active)
     and not exists (select 1 from cac.staff where role = 'admin' and active and user_id <> p_user) then
    perform cac.fail('At least one active admin is required.');
  end if;
  update cac.staff set role = p_role, active = p_active where user_id = p_user returning * into v_staff;
  perform cac.log(v_actor.user_id, 'user.updated', p_user::text, jsonb_build_object('role', p_role, 'active', p_active));
  return to_jsonb(v_staff);
end $$;

-- The bath tub team sees its own requirements and approved quotations, like field staff, and the
-- bath tub price list. Field staff do not see the FRP price list rates; the bath tub team does not
-- see the FRP price list at all.
create or replace function cac.workspace_state()
returns jsonb language plpgsql stable security definer set search_path = cac, public as $$
declare
  v_actor cac.staff := cac.actor(auth.uid());
begin
  if v_actor.role in ('field', 'bathtub') then
    return jsonb_build_object(
      'user', to_jsonb(v_actor),
      'users', jsonb_build_array(to_jsonb(v_actor)),
      'records', jsonb_build_object(
        'drawing', '[]'::jsonb, 'drawing_revision', '[]'::jsonb,
        'frp_requirement', (select coalesce(jsonb_agg(to_jsonb(t) - 'price_overrides' - 'discount' - 'discount_reason' - 'discount_mode' - 'discount_value' order by t.created_at desc), '[]') from cac.frp_requirement t where t.created_by = v_actor.user_id),
        'frp_quote', (select coalesce(jsonb_agg(to_jsonb(q) - 'lines' - 'subtotal' - 'issues' order by q.created_at desc), '[]')
                      from cac.frp_quote q join cac.frp_requirement t on t.id = q.requirement_id
                      where t.created_by = v_actor.user_id and q.status = 'approved')),
      'frp', jsonb_build_object('prices', (select coalesce(jsonb_agg(to_jsonb(f) - 'rate' - 'note' - 'updated_by' order by f.sort), '[]') from cac.frp_price f where v_actor.role = 'field'), 'config', null),
      'bath', (select coalesce(jsonb_agg(to_jsonb(b) order by b.sort), '[]') from cac.bath_item b));
  end if;
  return jsonb_build_object(
    'user', to_jsonb(v_actor),
    'users', (select coalesce(jsonb_agg(to_jsonb(s) order by s.name), '[]') from cac.staff s),
    'records', jsonb_build_object(
      'drawing', (select coalesce(jsonb_agg(to_jsonb(t) order by t.created_at desc), '[]') from cac.drawing t),
      'drawing_revision', (select coalesce(jsonb_agg(to_jsonb(t) order by t.created_at desc), '[]') from cac.drawing_revision t),
      'frp_requirement', (select coalesce(jsonb_agg(to_jsonb(t) order by t.created_at desc), '[]') from cac.frp_requirement t),
      'frp_quote', (select coalesce(jsonb_agg(to_jsonb(t) order by t.created_at desc), '[]') from cac.frp_quote t)),
    'frp', jsonb_build_object('prices', (select coalesce(jsonb_agg(to_jsonb(f) order by f.sort), '[]') from cac.frp_price f), 'config', (select to_jsonb(c) from cac.frp_config c)),
    'bath', (select coalesce(jsonb_agg(to_jsonb(b) order by b.sort), '[]') from cac.bath_item b));
end $$;

-- Dispatch: bath tubs to bath_generate (otherwise as in 0027)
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
  if v_req.type = 'bath_tub' then return cac.bath_generate(p_requirement, p_actor); end if;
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

-- Submit: bath tubs, and the bath tub team quotes bath tubs only (otherwise as in 0024)
create or replace function cac.submit_frp_requirement(p_values jsonb, p_id uuid default null)
returns jsonb language plpgsql security definer set search_path = cac, public as $$
declare
  v_actor cac.staff := cac.require_role(auth.uid(), array['field','sales','commercial','bathtub']);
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
  if v_type not in ('frp_pool', 'jacuzzi_system', 'styling', 'waterproofing', 'equipment', 'consultancy', 'bath_tub') then perform cac.fail('Choose the requirement type.'); end if;
  -- The bath tub team quotes bath tubs only
  if v_actor.role = 'bathtub' and v_type <> 'bath_tub' then perform cac.fail('Your login quotes bath tubs only.', '42501'); end if;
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
  elsif v_type = 'equipment' then
    v_details := cac.equipment_details(p_values->'details');
  elsif v_type = 'consultancy' then
    v_details := cac.consultancy_details(p_values->'details');
  elsif v_type = 'bath_tub' then
    v_details := cac.bath_details(p_values->'details');
  else
    v_details := cac.frp_details(p_values->'details');
  end if;
  if p_id is not null then
    select * into v_old from cac.frp_requirement where id = p_id for update;
    if not found then perform cac.fail('Requirement not found.', 'P0404'); end if;
    if v_actor.role in ('field', 'bathtub') and v_old.created_by <> v_actor.user_id then perform cac.fail('You can only change your own requirements.', '42501'); end if;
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

revoke all on function cac.bath_details(jsonb) from public, anon, authenticated;
revoke all on function cac.bath_build(jsonb) from public, anon, authenticated;
revoke all on function cac.bt_next_ref(text) from public, anon, authenticated;
revoke all on function cac.bath_generate(uuid, uuid) from public, anon, authenticated;
