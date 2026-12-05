-- Public enquiry intake and automatic manager follow-up queue.
-- Public visitors may submit only validated website enquiries. They cannot read or manage leads.
grant insert on table public.leads to anon;

drop policy if exists "Public can submit website enquiries" on public.leads;
create policy "Public can submit website enquiries"
on public.leads
for insert
to anon
with check (
  char_length(btrim(full_name)) between 2 and 100
  and char_length(btrim(phone)) between 7 and 24
  and phone ~ '^[0-9+() .-]{7,24}$'
  and (email is null or (char_length(email) <= 254 and position('@' in email) > 1))
  and (message is null or char_length(message) <= 2000)
  and source = 'website'
  and status = 'new'
  and priority = 'normal'
  and (
    property_id is null
    or property_id in (
      select id from public.properties where is_published = true and status = 'active'
    )
  )
);

-- Internal trigger helper lives outside the exposed Data API schema.
create schema if not exists private;
revoke all on schema private from public, anon, authenticated;

create or replace function private.create_lead_follow_up()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  property_title text;
  followup_text text;
begin
  if new.property_id is not null then
    select p.title into property_title
    from public.properties p
    where p.id = new.property_id;
  end if;

  followup_text := 'Hello ' || new.full_name || ', thank you for contacting Global Trust Real Estate.'
    || case when property_title is not null then ' We received your enquiry about ' || property_title || '.' else '' end
    || ' Our team will be in touch to help with your property enquiry.';

  insert into public.follow_up_tasks
    (lead_id, task_type, title, due_at, draft_message, status)
  values
    (new.id, 'whatsapp', 'Follow up with ' || new.full_name, now() + interval '1 day', followup_text, 'pending');

  insert into public.automation_jobs
    (job_type, status, payload, scheduled_for)
  values
    ('draft_follow_up', 'waiting_approval',
     jsonb_build_object('lead_id', new.id, 'property_id', new.property_id, 'channel', 'whatsapp', 'requires_manager_approval', true),
     now());

  return new;
end;
$$;

revoke all on function private.create_lead_follow_up() from public, anon, authenticated;

drop trigger if exists on_website_lead_created on public.leads;
create trigger on_website_lead_created
after insert on public.leads
for each row
when (new.source = 'website')
execute function private.create_lead_follow_up();

-- Enable realtime change events for the manager workspace.
do $
begin
  if not exists (select 1 from pg_publication_tables where pubname = 'supabase_realtime' and schemaname = 'public' and tablename = 'leads') then
    alter publication supabase_realtime add table public.leads;
  end if;
  if not exists (select 1 from pg_publication_tables where pubname = 'supabase_realtime' and schemaname = 'public' and tablename = 'properties') then
    alter publication supabase_realtime add table public.properties;
  end if;
end;
$;
