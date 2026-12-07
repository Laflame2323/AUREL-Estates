-- Restrict unauthenticated visitors to the two public actions the website needs.
-- RLS remains enabled; this additionally applies least-privilege table grants.
revoke all privileges on all tables in schema public from anon;
grant select on table public.properties to anon;
grant insert on table public.leads to anon;

-- Keep future public-schema tables private by default for the anon role.
alter default privileges in schema public revoke all privileges on tables from anon;

-- Anonymous visitors do not need sequence access for UUID-based enquiry inserts.
revoke all privileges on all sequences in schema public from anon;
alter default privileges in schema public revoke all privileges on sequences from anon;
