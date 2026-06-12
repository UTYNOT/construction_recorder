-- Obli user backend foundation for Supabase.
-- Run with Supabase CLI (`supabase db push`) or paste into the SQL editor.

create extension if not exists pgcrypto;

create or replace function public.set_updated_at()
returns trigger
language plpgsql
as $$
begin
  new.updated_at = now();
  return new;
end;
$$;

create table if not exists public.obli_organizations (
  id uuid primary key default gen_random_uuid(),
  name text not null,
  slug text not null unique,
  default_procore_company_id text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.user_profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  organization_id uuid references public.obli_organizations(id) on delete set null,
  display_name text not null,
  email text not null,
  avatar_url text,
  role text not null default 'field_user'
    check (role in ('field_user', 'superintendent', 'project_admin', 'owner', 'service')),
  auth_provider text not null default 'supabase',
  procore_user_id text,
  procore_company_id text,
  procore_connection_state text not null default 'disconnected'
    check (procore_connection_state in ('disconnected', 'connecting', 'connected', 'expired', 'failed')),
  session_expires_at timestamptz,
  last_auth_error text,
  last_seen_at timestamptz,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (email)
);

create table if not exists public.organization_members (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null references public.obli_organizations(id) on delete cascade,
  user_id uuid not null references public.user_profiles(id) on delete cascade,
  role text not null default 'field_user'
    check (role in ('field_user', 'superintendent', 'project_admin', 'owner')),
  status text not null default 'active'
    check (status in ('invited', 'active', 'suspended')),
  invited_by uuid references public.user_profiles(id) on delete set null,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (organization_id, user_id)
);

create table if not exists public.procore_connections (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.user_profiles(id) on delete cascade,
  organization_id uuid references public.obli_organizations(id) on delete cascade,
  procore_user_id text,
  procore_company_id text,
  access_token_ciphertext text,
  refresh_token_ciphertext text,
  token_secret_ref text,
  token_expires_at timestamptz,
  scopes text[] not null default '{}',
  connection_state text not null default 'connected'
    check (connection_state in ('connecting', 'connected', 'expired', 'revoked', 'failed')),
  last_refresh_at timestamptz,
  last_error text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (user_id, procore_user_id)
);

create table if not exists public.procore_oauth_states (
  id uuid primary key default gen_random_uuid(),
  user_id uuid references public.user_profiles(id) on delete cascade,
  state_hash text not null unique,
  redirect_uri text not null,
  code_verifier_ciphertext text,
  expires_at timestamptz not null,
  consumed_at timestamptz,
  created_at timestamptz not null default now()
);

create table if not exists public.obli_sessions (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.user_profiles(id) on delete cascade,
  token_hash text not null unique,
  device_id text,
  device_name text,
  expires_at timestamptz not null,
  revoked_at timestamptz,
  last_seen_at timestamptz,
  created_at timestamptz not null default now()
);

create table if not exists public.procore_projects (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid references public.obli_organizations(id) on delete cascade,
  procore_company_id text not null,
  procore_project_id text not null,
  name text not null,
  code text not null default '',
  address text not null default '',
  phase text not null default '',
  active boolean not null default true,
  last_synced_at timestamptz,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (procore_company_id, procore_project_id)
);

create table if not exists public.project_members (
  id uuid primary key default gen_random_uuid(),
  project_id uuid not null references public.procore_projects(id) on delete cascade,
  user_id uuid not null references public.user_profiles(id) on delete cascade,
  role text not null default 'field_user',
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (project_id, user_id)
);

create table if not exists public.procore_directory_people (
  id uuid primary key default gen_random_uuid(),
  project_id uuid not null references public.procore_projects(id) on delete cascade,
  procore_person_id text not null,
  name text not null,
  email text,
  role text not null default '',
  company_name text,
  active boolean not null default true,
  raw_payload jsonb not null default '{}'::jsonb,
  last_synced_at timestamptz,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (project_id, procore_person_id)
);

create table if not exists public.project_defaults (
  project_id uuid primary key references public.procore_projects(id) on delete cascade,
  default_rfi_manager_person_id uuid references public.procore_directory_people(id) on delete set null,
  default_assignee_person_ids uuid[] not null default '{}',
  default_cost_code text not null default '',
  default_private boolean not null default false,
  updated_by uuid references public.user_profiles(id) on delete set null,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.rfi_submission_records (
  id uuid primary key default gen_random_uuid(),
  user_id uuid references public.user_profiles(id) on delete set null,
  project_id uuid references public.procore_projects(id) on delete set null,
  local_rfi_id uuid not null,
  idempotency_key text not null unique,
  procore_rfi_id text,
  procore_rfi_number text,
  status text not null default 'queued'
    check (status in ('queued', 'running', 'created', 'failed', 'conflict')),
  request_payload jsonb not null default '{}'::jsonb,
  response_payload jsonb not null default '{}'::jsonb,
  last_error text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.rfi_attachment_records (
  id uuid primary key default gen_random_uuid(),
  rfi_submission_id uuid references public.rfi_submission_records(id) on delete cascade,
  local_attachment_id uuid not null,
  procore_attachment_id text,
  file_name text not null default '',
  mime_type text not null default '',
  upload_state text not null default 'queued'
    check (upload_state in ('queued', 'running', 'uploaded', 'failed')),
  idempotency_key text not null unique,
  last_error text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.audit_events (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid references public.obli_organizations(id) on delete set null,
  user_id uuid references public.user_profiles(id) on delete set null,
  event_type text not null,
  entity_type text not null,
  entity_id text,
  metadata jsonb not null default '{}'::jsonb,
  created_at timestamptz not null default now()
);

create index if not exists user_profiles_organization_id_idx on public.user_profiles(organization_id);
create index if not exists organization_members_user_id_idx on public.organization_members(user_id);
create index if not exists procore_connections_user_id_idx on public.procore_connections(user_id);
create index if not exists obli_sessions_user_id_idx on public.obli_sessions(user_id);
create index if not exists obli_sessions_token_hash_idx on public.obli_sessions(token_hash);
create index if not exists procore_projects_org_idx on public.procore_projects(organization_id);
create index if not exists project_members_user_id_idx on public.project_members(user_id);
create index if not exists procore_directory_people_project_idx on public.procore_directory_people(project_id);
create index if not exists rfi_submission_records_project_idx on public.rfi_submission_records(project_id);
create index if not exists audit_events_org_created_idx on public.audit_events(organization_id, created_at desc);

drop trigger if exists set_obli_organizations_updated_at on public.obli_organizations;
create trigger set_obli_organizations_updated_at
before update on public.obli_organizations
for each row execute function public.set_updated_at();

drop trigger if exists set_user_profiles_updated_at on public.user_profiles;
create trigger set_user_profiles_updated_at
before update on public.user_profiles
for each row execute function public.set_updated_at();

drop trigger if exists set_organization_members_updated_at on public.organization_members;
create trigger set_organization_members_updated_at
before update on public.organization_members
for each row execute function public.set_updated_at();

drop trigger if exists set_procore_connections_updated_at on public.procore_connections;
create trigger set_procore_connections_updated_at
before update on public.procore_connections
for each row execute function public.set_updated_at();

drop trigger if exists set_procore_projects_updated_at on public.procore_projects;
create trigger set_procore_projects_updated_at
before update on public.procore_projects
for each row execute function public.set_updated_at();

drop trigger if exists set_project_members_updated_at on public.project_members;
create trigger set_project_members_updated_at
before update on public.project_members
for each row execute function public.set_updated_at();

drop trigger if exists set_procore_directory_people_updated_at on public.procore_directory_people;
create trigger set_procore_directory_people_updated_at
before update on public.procore_directory_people
for each row execute function public.set_updated_at();

drop trigger if exists set_project_defaults_updated_at on public.project_defaults;
create trigger set_project_defaults_updated_at
before update on public.project_defaults
for each row execute function public.set_updated_at();

drop trigger if exists set_rfi_submission_records_updated_at on public.rfi_submission_records;
create trigger set_rfi_submission_records_updated_at
before update on public.rfi_submission_records
for each row execute function public.set_updated_at();

drop trigger if exists set_rfi_attachment_records_updated_at on public.rfi_attachment_records;
create trigger set_rfi_attachment_records_updated_at
before update on public.rfi_attachment_records
for each row execute function public.set_updated_at();

create or replace function public.is_org_member(target_organization_id uuid)
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select exists (
    select 1
    from public.organization_members om
    where om.organization_id = target_organization_id
      and om.user_id = auth.uid()
      and om.status = 'active'
  );
$$;

create or replace function public.is_project_member(target_project_id uuid)
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select exists (
    select 1
    from public.project_members pm
    where pm.project_id = target_project_id
      and pm.user_id = auth.uid()
  )
  or exists (
    select 1
    from public.procore_projects p
    where p.id = target_project_id
      and public.is_org_member(p.organization_id)
  );
$$;

alter table public.obli_organizations enable row level security;
alter table public.user_profiles enable row level security;
alter table public.organization_members enable row level security;
alter table public.procore_connections enable row level security;
alter table public.procore_oauth_states enable row level security;
alter table public.obli_sessions enable row level security;
alter table public.procore_projects enable row level security;
alter table public.project_members enable row level security;
alter table public.procore_directory_people enable row level security;
alter table public.project_defaults enable row level security;
alter table public.rfi_submission_records enable row level security;
alter table public.rfi_attachment_records enable row level security;
alter table public.audit_events enable row level security;

drop policy if exists "members can read their organizations" on public.obli_organizations;
create policy "members can read their organizations"
on public.obli_organizations for select
using (public.is_org_member(id));

drop policy if exists "users can read own profile" on public.user_profiles;
create policy "users can read own profile"
on public.user_profiles for select
using (id = auth.uid() or public.is_org_member(organization_id));

drop policy if exists "users can update own profile" on public.user_profiles;
create policy "users can update own profile"
on public.user_profiles for update
using (id = auth.uid())
with check (id = auth.uid());

drop policy if exists "members can read organization members" on public.organization_members;
create policy "members can read organization members"
on public.organization_members for select
using (public.is_org_member(organization_id));

drop policy if exists "users can read own procore connection metadata" on public.procore_connections;
create policy "users can read own procore connection metadata"
on public.procore_connections for select
using (user_id = auth.uid());

drop policy if exists "users can read own sessions" on public.obli_sessions;
create policy "users can read own sessions"
on public.obli_sessions for select
using (user_id = auth.uid());

drop policy if exists "project members can read projects" on public.procore_projects;
create policy "project members can read projects"
on public.procore_projects for select
using (public.is_org_member(organization_id) or public.is_project_member(id));

drop policy if exists "users can read project memberships" on public.project_members;
create policy "users can read project memberships"
on public.project_members for select
using (user_id = auth.uid() or public.is_project_member(project_id));

drop policy if exists "project members can read directory" on public.procore_directory_people;
create policy "project members can read directory"
on public.procore_directory_people for select
using (public.is_project_member(project_id));

drop policy if exists "project members can read defaults" on public.project_defaults;
create policy "project members can read defaults"
on public.project_defaults for select
using (public.is_project_member(project_id));

drop policy if exists "users can read own rfi submissions" on public.rfi_submission_records;
create policy "users can read own rfi submissions"
on public.rfi_submission_records for select
using (user_id = auth.uid() or public.is_project_member(project_id));

drop policy if exists "project members can read rfi attachments" on public.rfi_attachment_records;
create policy "project members can read rfi attachments"
on public.rfi_attachment_records for select
using (
  exists (
    select 1
    from public.rfi_submission_records rs
    where rs.id = rfi_submission_id
      and (rs.user_id = auth.uid() or public.is_project_member(rs.project_id))
  )
);

drop policy if exists "members can read audit events" on public.audit_events;
create policy "members can read audit events"
on public.audit_events for select
using (public.is_org_member(organization_id));
