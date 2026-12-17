-- ============================================================================
-- Website enquiries → 365 CRM
--
-- Every new row in public.leads (Contact page, readymade pool landing page, any future form) is
-- sent to the 365 CRM Website Lead API after the enquiry is saved:
--   POST https://www.api.365crm.io/wpaddwebsiteleads   Authorization: <API key>
--   body: customerName, customerMobile (with country code, e.g. 919876543210), customerEmail,
--         customerComment, label (optional)
--
-- The API key is kept in Supabase Vault, never in the code:
--   select vault.create_secret('<365 CRM API key>', 'crm365_api_key');
--   -- optional, the lead label chosen in 365 CRM:
--   select vault.create_secret('Website', 'crm365_lead_label');
-- Until the key is in Vault nothing is sent. The enquiry is always saved, even if 365 CRM is down
-- or the key is wrong: the call is made by pg_net after the save, and any error is only noted.
-- 365 CRM needs a mobile number, so an enquiry without one stays in the website admin only.
-- ============================================================================

create extension if not exists pg_net with schema extensions;

alter table public.leads
  add column crm_status text not null default '' check (crm_status in ('', 'queued', 'skipped_no_mobile', 'no_key', 'error')),
  add column crm_request_id bigint;

-- Indian numbers: 10 digits → 91 + number; 0 + 10 digits → 91 + number; already 91 + 10 digits → as is.
-- Other lengths (foreign numbers with their own code) are sent as entered, digits only.
create or replace function public.crm_mobile(p_phone text)
returns text language sql immutable set search_path = public as $$
  select case
    when d ~ '^[6-9][0-9]{9}$' then '91' || d
    when d ~ '^0[6-9][0-9]{9}$' then '91' || substr(d, 2)
    when char_length(d) between 11 and 15 then d
    else null end
  from (select regexp_replace(coalesce(p_phone, ''), '\D', '', 'g') as d) x;
$$;

create or replace function public.send_lead_to_crm()
returns trigger language plpgsql security definer set search_path = public, extensions as $$
declare
  v_key text;
  v_label text;
  v_mobile text := public.crm_mobile(new.phone);
  v_comment text;
  v_body jsonb;
  v_id bigint;
begin
  begin
    select decrypted_secret into v_key from vault.decrypted_secrets where name = 'crm365_api_key' limit 1;
    select decrypted_secret into v_label from vault.decrypted_secrets where name = 'crm365_lead_label' limit 1;
    if coalesce(btrim(v_key), '') = '' then
      update public.leads set crm_status = 'no_key' where id = new.id;
      return null;
    end if;
    if v_mobile is null then
      update public.leads set crm_status = 'skipped_no_mobile' where id = new.id;
      return null;
    end if;
    v_comment := left(concat_ws(E'\n',
      nullif(new.message, ''),
      case when new.project_type <> '' then 'Project: ' || new.project_type end,
      case when new.source_page <> '' then 'Page: ' || new.source_page end,
      case when new.traffic_source <> '' or new.utm_source <> '' then
        'Source: ' || concat_ws(' / ', nullif(new.traffic_source, ''), nullif(new.utm_source, ''), nullif(new.utm_medium, ''), nullif(new.utm_campaign, '')) end), 4000);
    v_body := jsonb_build_object('customerName', left(new.name, 200), 'customerMobile', v_mobile,
      'customerEmail', new.email, 'customerComment', coalesce(v_comment, ''))
      || case when coalesce(btrim(v_label), '') <> '' then jsonb_build_object('label', btrim(v_label)) else '{}'::jsonb end;
    select net.http_post(
      url := 'https://www.api.365crm.io/wpaddwebsiteleads',
      body := v_body,
      headers := jsonb_build_object('Authorization', btrim(v_key), 'Content-Type', 'application/json'),
      timeout_milliseconds := 10000) into v_id;
    update public.leads set crm_status = 'queued', crm_request_id = v_id where id = new.id;
  exception when others then
    -- Never lose an enquiry over the CRM
    update public.leads set crm_status = 'error' where id = new.id;
  end;
  return null;
end $$;

create trigger leads_to_crm after insert on public.leads
  for each row execute function public.send_lead_to_crm();

revoke execute on function public.send_lead_to_crm() from public, anon, authenticated;
revoke execute on function public.crm_mobile(text) from public, anon;
grant execute on function public.crm_mobile(text) to authenticated, service_role;

-- What 365 CRM answered (pg_net keeps responses for about 6 hours), for the admin to check
create or replace function public.crm_lead_responses(p_limit int default 20)
returns table (lead_id uuid, name text, created_at timestamptz, crm_status text, http_status int, response text, error text)
language sql stable security definer set search_path = public, extensions as $$
  select l.id, l.name, l.created_at, l.crm_status, r.status_code, left(r.content, 500), r.error_msg
  from public.leads l left join net._http_response r on r.id = l.crm_request_id
  where public.is_admin()
  order by l.created_at desc limit least(greatest(coalesce(p_limit, 20), 1), 100);
$$;
revoke execute on function public.crm_lead_responses(int) from public, anon;
grant execute on function public.crm_lead_responses(int) to authenticated, service_role;
