alter table public.user_profiles
 add column if not exists can_verify_rent_payments boolean not null default false;

alter table public.tenant_complaints
 add column if not exists division_id uuid references public.company_divisions(id);

update public.tenant_complaints c
set division_id=d.id
from public.company_divisions d
where d.code='real_estate' and c.division_id is null;

create or replace function public.route_new_tenant_complaint()
returns trigger language plpgsql security definer set search_path=public
as $$
declare matched_tenant uuid;
declare matched_employee uuid;
declare real_estate_division uuid;
begin
 select id into real_estate_division from public.company_divisions where code='real_estate';
 new.division_id:=real_estate_division;
 select t.id,t.assigned_to into matched_tenant,matched_employee
 from public.tenants t
 where t.property_id=new.property_id
 and regexp_replace(t.phone,'[^0-9]','','g')=regexp_replace(new.phone,'[^0-9]','','g')
 and t.status='active'
 order by t.created_at desc limit 1;
 if matched_tenant is not null then
  new.tenant_id:=matched_tenant;
  new.assigned_to:=matched_employee;
 else
  select pa.employee_id into new.assigned_to
  from public.property_assignments pa
  join public.user_profiles up on up.user_id=pa.employee_id and up.active=true and up.division_id=real_estate_division
  where pa.property_id=new.property_id
  order by pa.created_at asc limit 1;
 end if;
 return new;
end; $$;

drop policy if exists "Complaints visible to assigned staff and division managers" on public.tenant_complaints;
create policy "Complaints visible to assigned staff and division managers"
on public.tenant_complaints for select to authenticated
using (
 public.is_super_admin()
 or assigned_to=auth.uid()
 or (public.current_company_role()='manager' and division_id=public.current_company_division())
);

drop policy if exists "Only managers verify payment evidence" on public.rent_payment_submissions;
create policy "Only designated verifier approves payment evidence"
on public.rent_payment_submissions for update to authenticated
using (
 public.is_super_admin()
 or exists (
  select 1 from public.user_profiles p
  join public.tenants t on t.id=rent_payment_submissions.tenant_id
  where p.user_id=auth.uid() and p.active=true
   and p.role='manager' and p.can_verify_rent_payments=true
   and p.division_id=t.division_id
 )
)
with check (
 verified_by=auth.uid()
 and status in ('approved','rejected')
 and (public.is_super_admin() or exists (
  select 1 from public.user_profiles p
  join public.tenants t on t.id=rent_payment_submissions.tenant_id
  where p.user_id=auth.uid() and p.active=true
   and p.role='manager' and p.can_verify_rent_payments=true
   and p.division_id=t.division_id
 ))
);

create or replace function public.guard_company_record_updates()
returns trigger language plpgsql security definer set search_path=public
as $$
begin
 if tg_table_name='tenant_complaints' then
  if not public.is_super_admin() and (
   new.tenant_id is distinct from old.tenant_id or
   new.property_id is distinct from old.property_id or
   new.division_id is distinct from old.division_id or
   new.assigned_to is distinct from old.assigned_to or
   new.reference_code is distinct from old.reference_code or
   new.tenant_name is distinct from old.tenant_name or
   new.phone is distinct from old.phone or
   new.category is distinct from old.category or
   new.description is distinct from old.description or
   new.attachment_url is distinct from old.attachment_url
  ) then raise exception 'Only central administration may reassign or edit complaint ownership and submitted details.'; end if;
 end if;
 if tg_table_name='rent_payment_submissions' then
  if not public.is_super_admin() and not exists(
   select 1 from public.user_profiles p
   join public.tenants t on t.id=old.tenant_id
   where p.user_id=auth.uid() and p.active=true and p.role='manager'
    and p.can_verify_rent_payments=true and p.division_id=t.division_id
  ) then raise exception 'You are not authorised to verify rent payments.'; end if;
  if new.tenant_id is distinct from old.tenant_id or new.amount is distinct from old.amount
   or new.proof_url is distinct from old.proof_url or new.submitted_by is distinct from old.submitted_by
  then raise exception 'Submitted payment evidence cannot be altered during verification.'; end if;
 end if;
 return new;
end; $$;

drop trigger if exists guard_complaint_updates on public.tenant_complaints;
create trigger guard_complaint_updates before update on public.tenant_complaints
for each row execute function public.guard_company_record_updates();
drop trigger if exists guard_payment_updates on public.rent_payment_submissions;
create trigger guard_payment_updates before update on public.rent_payment_submissions
for each row execute function public.guard_company_record_updates();

drop policy if exists "Admins create tenants" on public.tenants;
create policy "Only central admins create tenants" on public.tenants
for insert to authenticated with check (public.is_super_admin());

drop policy if exists "Managers update tenants in their division" on public.tenants;
create policy "Central admins update tenant records" on public.tenants
for update to authenticated using (public.is_super_admin()) with check (public.is_super_admin());

drop policy if exists "Admins manage property assignments" on public.property_assignments;
create policy "Central admins manage property assignments" on public.property_assignments
for all to authenticated using (public.is_super_admin()) with check (public.is_super_admin());

create policy "Division managers view all division complaints"
on public.tenant_complaints for select to authenticated
using (public.current_company_role()='manager' and division_id=public.current_company_division());
