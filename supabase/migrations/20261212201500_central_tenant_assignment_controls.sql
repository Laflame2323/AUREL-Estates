-- Keep tenant creation and assignment under central administration.
drop policy if exists "Admins create tenants" on public.tenants;
create policy "Super admins create tenants" on public.tenants
for insert to authenticated with check(public.is_super_admin());
create or replace function public.protect_tenant_assignment()
returns trigger language plpgsql security definer set search_path=public
as $$
begin
 if not public.is_super_admin() and (
   new.assigned_to is distinct from old.assigned_to or
   new.division_id is distinct from old.division_id
 ) then
   raise exception 'Only central administration can assign or transfer tenant records.';
 end if;
 return new;
end;
$$;
revoke all on function public.protect_tenant_assignment() from public,anon,authenticated;
drop trigger if exists protect_tenant_assignment on public.tenants;
create trigger protect_tenant_assignment before update on public.tenants
for each row execute function public.protect_tenant_assignment();
