-- ============================================================================
-- Enquiries: email is optional (the readymade pool quote form asks for a mobile number instead)
--
-- An enquiry may have an empty email. The spam limit (3 per hour) then counts by mobile number
-- instead of email, so enquiries without an email are not all counted together.
-- ============================================================================

alter table public.leads drop constraint leads_email_check;
alter table public.leads add constraint leads_email_check
  check (email = '' or char_length(email) between 3 and 320);

create or replace function public.limit_lead_submissions()
returns trigger language plpgsql security definer set search_path = public as $$
declare
  v_phone text := regexp_replace(coalesce(new.phone, ''), '\D', '', 'g');
begin
  -- Admins (authenticated with a profile) are never limited
  if public.is_admin() then
    return new;
  end if;

  if btrim(new.email) = '' and char_length(v_phone) < 10 then
    raise exception 'Enter your email address or mobile number.' using errcode = 'P0001';
  end if;

  if btrim(new.email) <> '' then
    if (select count(*) from public.leads
          where lower(email) = lower(new.email) and created_at > now() - interval '1 hour') >= 3 then
      raise exception 'Too many enquiries from this email address. Please try again later.'
        using errcode = 'P0001';
    end if;
  else
    if (select count(*) from public.leads
          where email = '' and right(regexp_replace(phone, '\D', '', 'g'), 10) = right(v_phone, 10)
            and created_at > now() - interval '1 hour') >= 3 then
      raise exception 'Too many enquiries from this mobile number. Please try again later.'
        using errcode = 'P0001';
    end if;
  end if;

  if (select count(*) from public.leads where created_at > now() - interval '10 minutes') >= 60 then
    raise exception 'The enquiry form is temporarily busy. Please try again shortly.'
      using errcode = 'P0001';
  end if;

  return new;
end $$;

revoke execute on function public.limit_lead_submissions() from public, anon;
grant execute on function public.limit_lead_submissions() to authenticated, service_role;

-- 365 CRM: send the email only when there is one (otherwise as in 0009)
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
    v_body := jsonb_build_object('customerName', left(new.name, 200), 'customerMobile', v_mobile, 'customerComment', coalesce(v_comment, ''))
      || case when btrim(new.email) <> '' then jsonb_build_object('customerEmail', btrim(new.email)) else '{}'::jsonb end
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
