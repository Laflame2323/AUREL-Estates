-- Expose only approved public social profile fields to website visitors.
-- The underlying integration_connections table remains manager-controlled.
create or replace view public.public_social_profiles as
select provider, display_name, profile_url
from public.integration_connections
where status = 'configured'
  and connection_method = 'manual_profile'
  and profile_url is not null
  and length(trim(profile_url)) > 0;

grant select on public.public_social_profiles to anon, authenticated;
