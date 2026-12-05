-- Social account directory and multi-platform property draft support.
alter table public.integration_connections drop constraint if exists integration_connections_provider_check;
alter table public.integration_connections add constraint integration_connections_provider_check
  check (provider = any (array['facebook','instagram','tiktok','whatsapp','twitter','meta','google_ads','tiktok_ads','email','openai']::text[]));
alter table public.integration_connections drop constraint if exists integration_connections_status_check;
alter table public.integration_connections add constraint integration_connections_status_check
  check (status = any (array['not_connected','configured','connected','expired','error']::text[]));
alter table public.integration_connections
  add column if not exists account_handle text,
  add column if not exists profile_url text,
  add column if not exists connection_method text not null default 'manual_profile';
alter table public.ad_creatives drop constraint if exists ad_creatives_platform_check;
alter table public.ad_creatives add constraint ad_creatives_platform_check
  check (platform = any (array['facebook','instagram','google','tiktok','twitter','whatsapp','linkedin','other']::text[]));
comment on column public.integration_connections.connection_method is 'manual_profile means profile details are saved only; it is not an authenticated publishing connection.';
comment on column public.integration_connections.status is 'configured is a saved profile reference only; connected is reserved for verified OAuth/API connections.';
