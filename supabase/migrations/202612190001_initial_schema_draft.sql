-- CRedU V1 - esquema inicial propuesto para Supabase/PostgreSQL.
-- Revisar y aplicar solo después de crear y verificar el proyecto Supabase gratuito.
-- Todas las tablas tienen RLS. No se concede acceso público a tablas editoriales.
begin;

create extension if not exists pgcrypto;

create table if not exists public.admin_users (
  user_id uuid primary key references auth.users(id) on delete cascade,
  role text not null check (role in ('owner','editor','reviewer')),
  display_name text not null,
  active boolean not null default true,
  created_at timestamptz not null default now()
);

create table if not exists public.sources (
  id uuid primary key default gen_random_uuid(),
  name text not null,
  website_url text,
  source_type text not null check (source_type in ('newspaper','radio','tv','digital','social','other')),
  description text,
  active boolean not null default true,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.source_channels (
  id uuid primary key default gen_random_uuid(),
  source_id uuid not null references public.sources(id) on delete cascade,
  channel_type text not null check (channel_type in ('rss','atom','api','website','social','manual','other')),
  channel_url text,
  label text,
  active boolean not null default true,
  created_at timestamptz not null default now()
);

create table if not exists public.source_permissions (
  id uuid primary key default gen_random_uuid(),
  source_id uuid not null references public.sources(id) on delete cascade,
  channel_id uuid references public.source_channels(id) on delete set null,
  status text not null default 'pending' check (status in ('pending','authorized','restricted','expired','denied')),
  permitted_method text,
  permitted_material text,
  restrictions text,
  evidence_url text,
  notes text,
  valid_from date,
  valid_until date,
  reviewed_by uuid references public.admin_users(user_id) on delete set null,
  reviewed_at timestamptz,
  created_at timestamptz not null default now()
);

create table if not exists public.events (
  id uuid primary key default gen_random_uuid(),
  internal_label text not null,
  status text not null default 'tracking' check (status in ('tracking','closed')),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.source_items (
  id uuid primary key default gen_random_uuid(),
  source_id uuid not null references public.sources(id) on delete restrict,
  channel_id uuid references public.source_channels(id) on delete set null,
  canonical_url text not null,
  external_title text,
  published_at timestamptz,
  detected_at timestamptz not null default now(),
  review_status text not null default 'pending' check (review_status in ('detected','pending','validated','discarded')),
  editor_notes text,
  unique (source_id, canonical_url)
);

create table if not exists public.event_sources (
  event_id uuid not null references public.events(id) on delete cascade,
  source_item_id uuid not null references public.source_items(id) on delete restrict,
  attribution_note text,
  added_at timestamptz not null default now(),
  primary key (event_id, source_item_id)
);

create table if not exists public.news (
  id uuid primary key default gen_random_uuid(),
  event_id uuid not null unique references public.events(id) on delete restrict,
  slug text not null unique,
  title text not null,
  summary text not null,
  category text not null,
  status text not null default 'draft' check (status in ('draft','review','published','withdrawn')),
  featured boolean not null default false,
  published_at timestamptz,
  updated_at timestamptz not null default now(),
  created_by uuid references public.admin_users(user_id) on delete set null,
  updated_by uuid references public.admin_users(user_id) on delete set null,
  update_note text,
  check (char_length(title) between 8 and 180),
  check (char_length(summary) between 20 and 900)
);

create table if not exists public.news_versions (
  id uuid primary key default gen_random_uuid(),
  news_id uuid not null references public.news(id) on delete cascade,
  version_number integer not null check (version_number > 0),
  title text not null,
  summary text not null,
  change_note text not null,
  created_by uuid references public.admin_users(user_id) on delete set null,
  created_at timestamptz not null default now(),
  unique (news_id, version_number)
);

create table if not exists public.news_evidence (
  id uuid primary key default gen_random_uuid(),
  news_id uuid not null references public.news(id) on delete cascade,
  source_item_id uuid not null references public.source_items(id) on delete restrict,
  claim_note text not null,
  confidence text not null default 'medium' check (confidence in ('low','medium','high')),
  created_at timestamptz not null default now()
);

create table if not exists public.editorial_reviews (
  id uuid primary key default gen_random_uuid(),
  news_id uuid references public.news(id) on delete cascade,
  event_id uuid references public.events(id) on delete cascade,
  reason text not null,
  details text,
  status text not null default 'open' check (status in ('open','resolved','dismissed')),
  resolution text,
  assigned_to uuid references public.admin_users(user_id) on delete set null,
  resolved_by uuid references public.admin_users(user_id) on delete set null,
  created_at timestamptz not null default now(),
  resolved_at timestamptz,
  check (news_id is not null or event_id is not null)
);

create table if not exists public.media_assets (
  id uuid primary key default gen_random_uuid(),
  news_id uuid not null references public.news(id) on delete cascade,
  media_type text not null check (media_type in ('image','video','audio')),
  usage_mode text not null check (usage_mode in ('official_embed','authorized_link','owned_upload')),
  media_url text not null,
  caption text,
  rights_holder text,
  permission_id uuid,
  created_at timestamptz not null default now()
);

create table if not exists public.publication_logs (
  id uuid primary key default gen_random_uuid(),
  news_id uuid references public.news(id) on delete set null,
  actor_id uuid references public.admin_users(user_id) on delete set null,
  action text not null,
  details jsonb not null default '{}'::jsonb,
  created_at timestamptz not null default now()
);

create table if not exists public.processing_jobs (
  id uuid primary key default gen_random_uuid(),
  job_type text not null,
  status text not null default 'queued' check (status in ('queued','running','succeeded','failed','cancelled')),
  payload jsonb not null default '{}'::jsonb,
  error_message text,
  created_at timestamptz not null default now(),
  started_at timestamptz,
  finished_at timestamptz
);

create table if not exists public.social_posts (
  id uuid primary key default gen_random_uuid(),
  news_id uuid not null references public.news(id) on delete cascade,
  platform text not null,
  status text not null default 'draft' check (status in ('draft','scheduled','published','failed')),
  external_url text,
  published_at timestamptz,
  created_at timestamptz not null default now()
);

create index if not exists source_items_source_published_idx on public.source_items(source_id, published_at desc);
create index if not exists source_items_review_idx on public.source_items(review_status, detected_at desc);
create index if not exists news_status_published_idx on public.news(status, published_at desc);
create index if not exists news_category_published_idx on public.news(category, published_at desc);
create index if not exists news_versions_news_idx on public.news_versions(news_id, version_number desc);
create index if not exists reviews_status_idx on public.editorial_reviews(status, created_at desc);

alter table public.admin_users enable row level security;
alter table public.sources enable row level security;
alter table public.source_channels enable row level security;
alter table public.source_permissions enable row level security;
alter table public.events enable row level security;
alter table public.source_items enable row level security;
alter table public.event_sources enable row level security;
alter table public.news enable row level security;
alter table public.news_versions enable row level security;
alter table public.news_evidence enable row level security;
alter table public.editorial_reviews enable row level security;
alter table public.media_assets enable row level security;
alter table public.publication_logs enable row level security;
alter table public.processing_jobs enable row level security;
alter table public.social_posts enable row level security;

-- El público solo puede leer noticias publicadas y sus fuentes asociadas.
create policy "public reads published news" on public.news
for select to anon, authenticated using (status = 'published');
create policy "public reads sources cited by published news" on public.sources
for select to anon, authenticated using (
  exists (
    select 1 from public.source_items si
    join public.event_sources es on es.source_item_id = si.id
    join public.news n on n.event_id = es.event_id
    where si.source_id = sources.id and n.status = 'published'
  )
);
create policy "public reads channels cited by published news" on public.source_channels
for select to anon, authenticated using (
  exists (
    select 1 from public.source_items si
    join public.event_sources es on es.source_item_id = si.id
    join public.news n on n.event_id = es.event_id
    where si.channel_id = source_channels.id and n.status = 'published'
  )
);
create policy "public reads source items cited by published news" on public.source_items
for select to anon, authenticated using (
  exists (
    select 1 from public.event_sources es
    join public.news n on n.event_id = es.event_id
    where es.source_item_id = source_items.id and n.status = 'published'
  )
);
create policy "public reads event source links for published news" on public.event_sources
for select to anon, authenticated using (
  exists (select 1 from public.news n where n.event_id = event_sources.event_id and n.status = 'published')
);
create policy "public reads published news versions" on public.news_versions
for select to anon, authenticated using (
  exists (select 1 from public.news n where n.id = news_versions.news_id and n.status = 'published')
);
create policy "public reads evidence for published news" on public.news_evidence
for select to anon, authenticated using (
  exists (select 1 from public.news n where n.id = news_evidence.news_id and n.status = 'published')
);
create policy "public reads media for published news" on public.media_assets
for select to anon, authenticated using (
  exists (select 1 from public.news n where n.id = media_assets.news_id and n.status = 'published')
);

-- Acceso editorial: solo usuarios incluidos explícitamente en admin_users y activos.
-- admin_users no admite altas públicas; el propietario deberá provisionar usuarios desde un entorno confiable.
create policy "admins read own admin record" on public.admin_users
for select to authenticated using (user_id = (select auth.uid()));

create policy "admins manage sources" on public.sources
for all to authenticated
using (exists (select 1 from public.admin_users a where a.user_id = (select auth.uid()) and a.active))
with check (exists (select 1 from public.admin_users a where a.user_id = (select auth.uid()) and a.active));
create policy "admins manage channels" on public.source_channels
for all to authenticated
using (exists (select 1 from public.admin_users a where a.user_id = (select auth.uid()) and a.active))
with check (exists (select 1 from public.admin_users a where a.user_id = (select auth.uid()) and a.active));
create policy "admins manage permissions" on public.source_permissions
for all to authenticated
using (exists (select 1 from public.admin_users a where a.user_id = (select auth.uid()) and a.active))
with check (exists (select 1 from public.admin_users a where a.user_id = (select auth.uid()) and a.active));
create policy "admins manage events" on public.events
for all to authenticated
using (exists (select 1 from public.admin_users a where a.user_id = (select auth.uid()) and a.active))
with check (exists (select 1 from public.admin_users a where a.user_id = (select auth.uid()) and a.active));
create policy "admins manage source items" on public.source_items
for all to authenticated
using (exists (select 1 from public.admin_users a where a.user_id = (select auth.uid()) and a.active))
with check (exists (select 1 from public.admin_users a where a.user_id = (select auth.uid()) and a.active));
create policy "admins manage event sources" on public.event_sources
for all to authenticated
using (exists (select 1 from public.admin_users a where a.user_id = (select auth.uid()) and a.active))
with check (exists (select 1 from public.admin_users a where a.user_id = (select auth.uid()) and a.active));
create policy "admins manage news" on public.news
for all to authenticated
using (exists (select 1 from public.admin_users a where a.user_id = (select auth.uid()) and a.active))
with check (exists (select 1 from public.admin_users a where a.user_id = (select auth.uid()) and a.active));
create policy "admins manage versions" on public.news_versions
for all to authenticated
using (exists (select 1 from public.admin_users a where a.user_id = (select auth.uid()) and a.active))
with check (exists (select 1 from public.admin_users a where a.user_id = (select auth.uid()) and a.active));
create policy "admins manage evidence" on public.news_evidence
for all to authenticated
using (exists (select 1 from public.admin_users a where a.user_id = (select auth.uid()) and a.active))
with check (exists (select 1 from public.admin_users a where a.user_id = (select auth.uid()) and a.active));
create policy "admins manage reviews" on public.editorial_reviews
for all to authenticated
using (exists (select 1 from public.admin_users a where a.user_id = (select auth.uid()) and a.active))
with check (exists (select 1 from public.admin_users a where a.user_id = (select auth.uid()) and a.active));
create policy "admins manage media" on public.media_assets
for all to authenticated
using (exists (select 1 from public.admin_users a where a.user_id = (select auth.uid()) and a.active))
with check (exists (select 1 from public.admin_users a where a.user_id = (select auth.uid()) and a.active));
create policy "admins read publication logs" on public.publication_logs
for select to authenticated using (exists (select 1 from public.admin_users a where a.user_id = (select auth.uid()) and a.active));
create policy "admins manage processing jobs" on public.processing_jobs
for all to authenticated
using (exists (select 1 from public.admin_users a where a.user_id = (select auth.uid()) and a.active))
with check (exists (select 1 from public.admin_users a where a.user_id = (select auth.uid()) and a.active));
create policy "admins manage social posts" on public.social_posts
for all to authenticated
using (exists (select 1 from public.admin_users a where a.user_id = (select auth.uid()) and a.active))
with check (exists (select 1 from public.admin_users a where a.user_id = (select auth.uid()) and a.active));

-- Intencionalmente no se otorgan GRANT a anon/authenticated aquí.
-- En el despliegue se concederán solo SELECT en las tablas públicas necesarias,
-- después de confirmar la configuración de exposición de Data API del proyecto.
commit;
