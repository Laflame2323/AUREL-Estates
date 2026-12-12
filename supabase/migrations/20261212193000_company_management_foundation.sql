-- Global Trust company platform foundation
create table if not exists public.company_divisions (
  id uuid primary key default gen_random_uuid(),
  code text not null unique check (code in ('real_estate','wellness')),
  name text not null,
  active boolean not null default true,
  created_at timestamptz not null default now()
);
insert into public.company_divisions(code,name) values
 ('real_estate','Global Trust Real Estate Management'),
 ('wellness','Lilong and Nuga Wellness Hub')
on conflict (code) do nothing;

create table if not exists public.user_profiles (
  user_id uuid primary key references auth.users(id) on delete cascade,
  full_name text not null,
  role text not null check (role in ('super_admin','manager','employee')),
  division_id uuid references public.company_divisions(id),
  active boolean not null default true,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  constraint user_profiles_division_role_check check (
    (role='super_admin' and division_id is null) or
    (role in ('manager','employee') and division_id is not null)
  )
);

create or replace function public.current_company_role()
returns text language sql stable security definer set search_path=public,auth
as $$
  select coalesce(
    (select p.role from public.user_profiles p where p.user_id=auth.uid() and p.active=true),
    auth.jwt()->'app_metadata'->>'role'
  );
$$;
create or replace function public.current_company_division()
returns uuid language sql stable security definer set search_path=public,auth
as $$
  select coalesce(
    (select p.division_id from public.user_profiles p where p.user_id=auth.uid() and p.active=true),
    nullif(auth.jwt()->'app_metadata'->>'division_id','')::uuid
  );
$$;
create or replace function public.is_company_admin()
returns boolean language sql stable security definer set search_path=public,auth
as $$ select coalesce(public.current_company_role() in ('super_admin','manager'), false); $$;
create or replace function public.is_super_admin()
returns boolean language sql stable security definer set search_path=public,auth
as $$ select coalesce(public.current_company_role()='super_admin', false); $$;

create table if not exists public.property_assignments (
  id uuid primary key default gen_random_uuid(),
  property_id uuid not null references public.properties(id) on delete cascade,
  employee_id uuid not null references auth.users(id) on delete restrict,
  assigned_by uuid not null references auth.users(id),
  created_at timestamptz not null default now(),
  unique(property_id, employee_id)
);
create table if not exists public.tenants (
  id uuid primary key default gen_random_uuid(),
  division_id uuid not null references public.company_divisions(id),
  full_name text not null check (char_length(btrim(full_name)) between 2 and 120),
  phone text not null check (char_length(btrim(phone)) between 7 and 24),
  email text,
  property_id uuid references public.properties(id) on delete set null,
  unit_label text,
  assigned_to uuid references auth.users(id) on delete set null,
  created_by uuid references auth.users(id),
  status text not null default 'active' check (status in ('active','former','pending_approval')),
  notes text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
create index if not exists tenants_assigned_to_idx on public.tenants(assigned_to);
create index if not exists tenants_division_idx on public.tenants(division_id);
create table if not exists public.rental_agreements (
  id uuid primary key default gen_random_uuid(),
  tenant_id uuid not null references public.tenants(id) on delete cascade,
  property_id uuid not null references public.properties(id),
  start_date date not null,
  end_date date not null,
  rent_amount numeric(14,2) not null check (rent_amount >= 0),
  currency text not null default 'NGN',
  payment_frequency text not null default 'annual' check (payment_frequency in ('monthly','quarterly','biannual','annual','custom')),
  status text not null default 'active' check (status in ('active','expired','terminated','draft')),
  created_by uuid references auth.users(id),
  created_at timestamptz not null default now(),
  check (end_date >= start_date)
);
create table if not exists public.rent_payment_submissions (
  id uuid primary key default gen_random_uuid(),
  tenant_id uuid not null references public.tenants(id) on delete cascade,
  agreement_id uuid references public.rental_agreements(id) on delete set null,
  submitted_by uuid not null references auth.users(id),
  amount numeric(14,2) not null check (amount > 0),
  payment_date date,
  proof_url text not null,
  reference_note text,
  status text not null default 'pending_verification' check (status in ('pending_verification','approved','rejected')),
  verified_by uuid references auth.users(id),
  verified_at timestamptz,
  rejection_reason text,
  created_at timestamptz not null default now(),
  check ((status='pending_verification' and verified_by is null and verified_at is null) or (status<>'pending_verification' and verified_by is not null and verified_at is not null))
);
create table if not exists public.tenant_complaints (
  id uuid primary key default gen_random_uuid(),
  reference_code text not null unique default ('GT-'||upper(substr(encode(gen_random_bytes(6),'hex'),1,8))),
  tenant_id uuid references public.tenants(id) on delete set null,
  property_id uuid not null references public.properties(id),
  tenant_name text not null check (char_length(btrim(tenant_name)) between 2 and 120),
  phone text not null check (char_length(btrim(phone)) between 7 and 24),
  category text not null check (category in ('maintenance','plumbing','electricity','security','neighbours','other')),
  description text not null check (char_length(btrim(description)) between 10 and 3000),
  attachment_url text,
  assigned_to uuid references auth.users(id) on delete set null,
  status text not null default 'new' check (status in ('new','under_review','in_progress','resolved','closed')),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
create index if not exists complaints_assigned_to_idx on public.tenant_complaints(assigned_to);

create table if not exists public.wellness_catalogue (
  id uuid primary key default gen_random_uuid(),
  division_id uuid not null references public.company_divisions(id),
  item_type text not null check (item_type in ('product','service')),
  name text not null,
  description text,
  price numeric(14,2),
  currency text not null default 'NGN',
  active boolean not null default true,
  created_at timestamptz not null default now()
);
create table if not exists public.wellness_customers (
  id uuid primary key default gen_random_uuid(),
  division_id uuid not null references public.company_divisions(id),
  full_name text not null,
  phone text,
  email text,
  notes text,
  created_by uuid references auth.users(id),
  created_at timestamptz not null default now()
);
create table if not exists public.wellness_sales (
  id uuid primary key default gen_random_uuid(),
  division_id uuid not null references public.company_divisions(id),
  customer_id uuid references public.wellness_customers(id) on delete set null,
  catalogue_item_id uuid references public.wellness_catalogue(id) on delete set null,
  quantity numeric(12,2) not null default 1 check (quantity > 0),
  unit_price numeric(14,2) not null check (unit_price >= 0),
  total_amount numeric(14,2) generated always as (quantity*unit_price) stored,
  sale_date date not null default current_date,
  notes text,
  created_by uuid references auth.users(id),
  created_at timestamptz not null default now()
);

alter table public.company_divisions enable row level security;
alter table public.user_profiles enable row level security;
alter table public.property_assignments enable row level security;
alter table public.tenants enable row level security;
alter table public.rental_agreements enable row level security;
alter table public.rent_payment_submissions enable row level security;
alter table public.tenant_complaints enable row level security;
alter table public.wellness_catalogue enable row level security;
alter table public.wellness_customers enable row level security;
alter table public.wellness_sales enable row level security;

create policy "Signed-in users can view active divisions" on public.company_divisions for select to authenticated using (active=true);
create policy "Super admins manage divisions" on public.company_divisions for all to authenticated using (public.is_super_admin()) with check (public.is_super_admin());
create policy "Users view permitted profiles" on public.user_profiles for select to authenticated using (user_id=auth.uid() or public.is_super_admin() or (public.current_company_role()='manager' and division_id=public.current_company_division()));
create policy "Super admins manage user profiles" on public.user_profiles for all to authenticated using (public.is_super_admin()) with check (public.is_super_admin());

create policy "Users view property assignments in scope" on public.property_assignments for select to authenticated using (
 public.is_super_admin() or employee_id=auth.uid() or
 (public.current_company_role()='manager' and exists(select 1 from public.user_profiles ep where ep.user_id=employee_id and ep.division_id=public.current_company_division() and ep.active=true))
);
create policy "Admins manage property assignments" on public.property_assignments for all to authenticated using (public.is_company_admin()) with check (public.is_company_admin());

create policy "Tenant access by assignment or division manager" on public.tenants for select to authenticated using (
 public.is_super_admin() or assigned_to=auth.uid() or
 (public.current_company_role()='manager' and division_id=public.current_company_division())
);
create policy "Admins create tenants" on public.tenants for insert to authenticated with check (
 public.is_super_admin() or (public.current_company_role()='manager' and division_id=public.current_company_division())
);
create policy "Managers update tenants in their division" on public.tenants for update to authenticated using (
 public.is_super_admin() or (public.current_company_role()='manager' and division_id=public.current_company_division())
) with check (
 public.is_super_admin() or (public.current_company_role()='manager' and division_id=public.current_company_division())
);
create policy "Super admins delete tenants" on public.tenants for delete to authenticated using (public.is_super_admin());

create policy "Rental agreement scope" on public.rental_agreements for select to authenticated using (
 public.is_super_admin() or exists(select 1 from public.tenants t where t.id=tenant_id and (t.assigned_to=auth.uid() or (public.current_company_role()='manager' and t.division_id=public.current_company_division())))
);
create policy "Managers manage rental agreements" on public.rental_agreements for all to authenticated using (
 public.is_company_admin() and (public.is_super_admin() or exists(select 1 from public.tenants t where t.id=tenant_id and t.division_id=public.current_company_division()))
) with check (
 public.is_company_admin() and (public.is_super_admin() or exists(select 1 from public.tenants t where t.id=tenant_id and t.division_id=public.current_company_division()))
);

create policy "Payment evidence visible in tenant scope" on public.rent_payment_submissions for select to authenticated using (
 public.is_super_admin() or exists(select 1 from public.tenants t where t.id=tenant_id and (t.assigned_to=auth.uid() or (public.current_company_role()='manager' and t.division_id=public.current_company_division())))
);
create policy "Assigned employees submit payment evidence" on public.rent_payment_submissions for insert to authenticated with check (
 submitted_by=auth.uid() and exists(select 1 from public.tenants t where t.id=tenant_id and t.assigned_to=auth.uid())
);
create policy "Only managers verify payment evidence" on public.rent_payment_submissions for update to authenticated using (
 public.is_company_admin() and (public.is_super_admin() or exists(select 1 from public.tenants t where t.id=tenant_id and t.division_id=public.current_company_division()))
) with check (
 public.is_company_admin() and verified_by=auth.uid() and status in ('approved','rejected') and (public.is_super_admin() or exists(select 1 from public.tenants t where t.id=tenant_id and t.division_id=public.current_company_division()))
);

create policy "Complaints visible to assigned staff and managers" on public.tenant_complaints for select to authenticated using (
 public.is_super_admin() or assigned_to=auth.uid() or (public.current_company_role()='manager' and exists(select 1 from public.properties p where p.id=property_id))
);
create policy "Public can submit complaints" on public.tenant_complaints for insert to anon,authenticated with check (
 char_length(btrim(tenant_name)) between 2 and 120 and
 char_length(btrim(phone)) between 7 and 24 and
 char_length(btrim(description)) between 10 and 3000 and status='new'
);
create policy "Assigned employees update complaints" on public.tenant_complaints for update to authenticated using (
 public.is_super_admin() or assigned_to=auth.uid() or public.is_company_admin()
) with check (
 public.is_super_admin() or assigned_to=auth.uid() or public.is_company_admin()
);

create policy "Wellness staff view catalogue" on public.wellness_catalogue for select to authenticated using (
 public.is_super_admin() or division_id=public.current_company_division()
);
create policy "Wellness managers manage catalogue" on public.wellness_catalogue for all to authenticated using (
 public.is_super_admin() or (public.current_company_role()='manager' and division_id=public.current_company_division())
) with check (
 public.is_super_admin() or (public.current_company_role()='manager' and division_id=public.current_company_division())
);
create policy "Wellness staff view customers" on public.wellness_customers for select to authenticated using (
 public.is_super_admin() or division_id=public.current_company_division()
);
create policy "Wellness staff manage customers" on public.wellness_customers for all to authenticated using (
 public.is_super_admin() or (division_id=public.current_company_division() and public.current_company_role() in ('manager','employee'))
) with check (
 public.is_super_admin() or (division_id=public.current_company_division() and public.current_company_role() in ('manager','employee'))
);
create policy "Wellness staff view sales" on public.wellness_sales for select to authenticated using (
 public.is_super_admin() or division_id=public.current_company_division()
);
create policy "Wellness staff record sales" on public.wellness_sales for insert to authenticated with check (
 created_by=auth.uid() and (public.is_super_admin() or division_id=public.current_company_division())
);
create policy "Wellness managers update sales" on public.wellness_sales for update to authenticated using (
 public.is_super_admin() or (public.current_company_role()='manager' and division_id=public.current_company_division())
) with check (
 public.is_super_admin() or (public.current_company_role()='manager' and division_id=public.current_company_division())
);

insert into public.wellness_catalogue(division_id,item_type,name,description)
select d.id,v.item_type,v.name,v.description
from public.company_divisions d
cross join (values
 ('product','E5 Hand and Leg Stimulator','Wellness Hub catalogue item.'),
 ('product','Energy Bucket','Wellness Hub catalogue item.'),
 ('product','Nuga Massage Bed N4','Massage bed model catalogue item.'),
 ('product','Nuga Massage Bed N5','Massage bed model catalogue item.'),
 ('product','Noni Berry Enzyme','Supplement catalogue item.'),
 ('product','Black Soybean Powder','Supplement catalogue item.'),
 ('service','Energy Room','Far-infrared spectrum energy products experience.'),
 ('service','Needle Therapy','Electro-heating stone needle therapy service.'),
 ('service','Moxibustion Module','Standalone bookable service.')
) as v(item_type,name,description)
where d.code='wellness'
and not exists(select 1 from public.wellness_catalogue c where c.division_id=d.id and c.name=v.name);

grant select on public.company_divisions to authenticated;
grant select,insert,update,delete on public.user_profiles, public.property_assignments, public.tenants, public.rental_agreements, public.rent_payment_submissions, public.tenant_complaints, public.wellness_catalogue, public.wellness_customers, public.wellness_sales to authenticated;
grant select on public.wellness_catalogue to anon;
grant insert on public.tenant_complaints to anon;
