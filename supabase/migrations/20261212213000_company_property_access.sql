-- Allow company-level administrators to read the existing property register.
drop policy if exists "Company administrators view properties" on public.properties;
create policy "Company administrators view properties"
on public.properties for select to authenticated
using (public.is_super_admin() or (public.current_company_role()='manager' and public.current_company_division() is not null));