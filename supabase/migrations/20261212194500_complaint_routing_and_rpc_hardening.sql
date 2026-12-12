-- Restrict helper RPC execution and automatically route public complaints.
revoke execute on function public.current_company_role() from public, anon;
revoke execute on function public.current_company_division() from public, anon;
revoke execute on function public.is_company_admin() from public, anon;
revoke execute on function public.is_super_admin() from public, anon;
grant execute on function public.current_company_role() to authenticated;
grant execute on function public.current_company_division() to authenticated;
grant execute on function public.is_company_admin() to authenticated;
grant execute on function public.is_super_admin() to authenticated;

drop policy if exists "Complaints visible to assigned staff and managers" on public.tenant_complaints;
create policy "Complaints visible to assigned staff and division managers"
on public.tenant_complaints for select to authenticated
using (
 public.is_super_admin() or assigned_to=auth.uid() or
 (public.current_company_role()='manager' and exists(
   select 1 from public.user_profiles ep
   where ep.user_id=tenant_complaints.assigned_to
     and ep.division_id=public.current_company_division()
     and ep.active=true
 ))
);

create or replace function public.route_new_tenant_complaint()
returns trigger
language plpgsql
security definer
set search_path=public
as $$
declare matched_tenant uuid;
declare matched_employee uuid;
begin
  select t.id,t.assigned_to into matched_tenant,matched_employee
  from public.tenants t
  where t.property_id=new.property_id
    and regexp_replace(t.phone,'[^0-9]','','g')=regexp_replace(new.phone,'[^0-9]','','g')
    and t.status='active'
  order by t.created_at desc
  limit 1;
  if matched_tenant is not null then
    new.tenant_id:=matched_tenant;
    new.assigned_to:=matched_employee;
  else
    select pa.employee_id into new.assigned_to
    from public.property_assignments pa
    where pa.property_id=new.property_id
    order by pa.created_at asc
    limit 1;
  end if;
  return new;
end;
$$;
revoke all on function public.route_new_tenant_complaint() from public,anon,authenticated;
drop trigger if exists route_new_tenant_complaint on public.tenant_complaints;
create trigger route_new_tenant_complaint
before insert on public.tenant_complaints
for each row execute function public.route_new_tenant_complaint();

create policy "Public can view active wellness catalogue"
on public.wellness_catalogue for select to anon
using (active=true);
