create schema if not exists private;

create table if not exists public.profiles (
  user_id uuid primary key references auth.users(id) on delete cascade,
  display_name text,
  locale text not null default 'ar',
  timezone text not null default 'Asia/Aden',
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.user_roles (
  user_id uuid not null references auth.users(id) on delete cascade,
  role text not null check (role in ('admin','user')),
  created_at timestamptz not null default now(),
  created_by uuid references auth.users(id) on delete set null,
  primary key (user_id, role)
);

create table if not exists public.account_links (
  user_id uuid primary key references auth.users(id) on delete cascade,
  zulip_realm text,
  zulip_user_id text,
  link_status text not null default 'unlinked' check (link_status in ('unlinked','pending','linked','error')),
  updated_at timestamptz not null default now()
);

create table if not exists public.tasks (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  title text not null,
  description text,
  status text not null default 'todo' check (status in ('todo','in_progress','done','cancelled')),
  priority text not null default 'normal' check (priority in ('low','normal','high','urgent')),
  due_at timestamptz,
  completed_at timestamptz,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.calendar_events (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  title text not null,
  description text,
  starts_at timestamptz not null,
  ends_at timestamptz,
  timezone text not null default 'Asia/Aden',
  recurrence_rule text,
  location text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  constraint calendar_event_valid_range check (ends_at is null or ends_at >= starts_at)
);

create table if not exists public.exams (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  title text not null,
  subject text,
  starts_at timestamptz not null,
  ends_at timestamptz,
  timezone text not null default 'Asia/Aden',
  location text,
  notes text,
  status text not null default 'scheduled' check (status in ('scheduled','completed','cancelled')),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  constraint exam_valid_range check (ends_at is null or ends_at >= starts_at)
);

create table if not exists public.alerts (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  title text not null,
  body text,
  trigger_at timestamptz not null,
  timezone text not null default 'Asia/Aden',
  channel text not null default 'push' check (channel in ('push','in_app','email')),
  status text not null default 'pending' check (status in ('pending','sent','failed','cancelled')),
  related_type text,
  related_id uuid,
  created_at timestamptz not null default now()
);

create table if not exists public.device_tokens (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  platform text not null check (platform in ('android','ios','web')),
  token text not null unique,
  last_seen_at timestamptz not null default now(),
  revoked_at timestamptz
);

create table if not exists public.files (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  file_name text not null,
  object_path text not null unique,
  mime_type text,
  size_bytes bigint check (size_bytes is null or size_bytes >= 0),
  related_type text,
  related_id uuid,
  created_at timestamptz not null default now()
);

create table if not exists public.notification_deliveries (
  id uuid primary key default gen_random_uuid(),
  alert_id uuid references public.alerts(id) on delete set null,
  user_id uuid not null references auth.users(id) on delete cascade,
  channel text not null,
  status text not null check (status in ('queued','sent','failed')),
  attempt_count integer not null default 0 check (attempt_count >= 0),
  last_error text,
  delivered_at timestamptz,
  created_at timestamptz not null default now()
);

create index if not exists tasks_user_due_idx on public.tasks(user_id, due_at);
create index if not exists calendar_events_user_start_idx on public.calendar_events(user_id, starts_at);
create index if not exists exams_user_start_idx on public.exams(user_id, starts_at);
create index if not exists alerts_due_idx on public.alerts(status, trigger_at);
create index if not exists files_user_created_idx on public.files(user_id, created_at desc);

create or replace function private.is_studybox_admin()
returns boolean language sql stable security definer set search_path = ''
as $$
  select auth.uid() is not null and exists (
    select 1 from public.user_roles ur
    where ur.user_id = (select auth.uid()) and ur.role = 'admin'
  );
$$;
revoke all on function private.is_studybox_admin() from public, anon;
grant execute on function private.is_studybox_admin() to authenticated;

create or replace function public.handle_new_studybox_user()
returns trigger language plpgsql security definer set search_path = ''
as $$
begin
  insert into public.profiles (user_id, display_name)
  values (new.id, coalesce(new.raw_user_meta_data ->> 'name', new.raw_user_meta_data ->> 'full_name'));
  insert into public.user_roles (user_id, role) values (new.id, 'user');
  insert into public.account_links (user_id) values (new.id);
  return new;
end;
$$;

drop trigger if exists on_studybox_auth_user_created on auth.users;
create trigger on_studybox_auth_user_created
after insert on auth.users for each row execute function public.handle_new_studybox_user();

alter table public.profiles enable row level security;
alter table public.user_roles enable row level security;
alter table public.account_links enable row level security;
alter table public.tasks enable row level security;
alter table public.calendar_events enable row level security;
alter table public.exams enable row level security;
alter table public.alerts enable row level security;
alter table public.device_tokens enable row level security;
alter table public.files enable row level security;
alter table public.notification_deliveries enable row level security;

create policy profiles_select_own_or_admin on public.profiles for select to authenticated
using (user_id = (select auth.uid()) or (select private.is_studybox_admin()));
create policy profiles_update_own_or_admin on public.profiles for update to authenticated
using (user_id = (select auth.uid()) or (select private.is_studybox_admin()))
with check (user_id = (select auth.uid()) or (select private.is_studybox_admin()));

create policy user_roles_select_self_or_admin on public.user_roles for select to authenticated
using (user_id = (select auth.uid()) or (select private.is_studybox_admin()));

create policy account_links_select_own_or_admin on public.account_links for select to authenticated
using (user_id = (select auth.uid()) or (select private.is_studybox_admin()));
create policy account_links_update_own on public.account_links for update to authenticated
using (user_id = (select auth.uid())) with check (user_id = (select auth.uid()));

create policy tasks_owner_all on public.tasks for all to authenticated
using (user_id = (select auth.uid()) or (select private.is_studybox_admin()))
with check (user_id = (select auth.uid()) or (select private.is_studybox_admin()));
create policy calendar_events_owner_all on public.calendar_events for all to authenticated
using (user_id = (select auth.uid()) or (select private.is_studybox_admin()))
with check (user_id = (select auth.uid()) or (select private.is_studybox_admin()));
create policy exams_owner_all on public.exams for all to authenticated
using (user_id = (select auth.uid()) or (select private.is_studybox_admin()))
with check (user_id = (select auth.uid()) or (select private.is_studybox_admin()));
create policy alerts_owner_all on public.alerts for all to authenticated
using (user_id = (select auth.uid()) or (select private.is_studybox_admin()))
with check (user_id = (select auth.uid()) or (select private.is_studybox_admin()));

create policy device_tokens_owner_all on public.device_tokens for all to authenticated
using (user_id = (select auth.uid())) with check (user_id = (select auth.uid()));

create policy files_owner_all on public.files for all to authenticated
using (user_id = (select auth.uid()) or (select private.is_studybox_admin()))
with check (user_id = (select auth.uid()) or (select private.is_studybox_admin()));

create policy notification_deliveries_select_owner_or_admin on public.notification_deliveries for select to authenticated
using (user_id = (select auth.uid()) or (select private.is_studybox_admin()));

grant usage on schema public to authenticated;
grant select, update on public.profiles to authenticated;
grant select on public.user_roles to authenticated;
grant select, update on public.account_links to authenticated;
grant select, insert, update, delete on public.tasks, public.calendar_events, public.exams, public.alerts, public.files to authenticated;
grant select, insert, update, delete on public.device_tokens to authenticated;
grant select on public.notification_deliveries to authenticated;
grant all on public.profiles, public.user_roles, public.account_links, public.tasks, public.calendar_events, public.exams, public.alerts, public.device_tokens, public.files, public.notification_deliveries to service_role;

alter default privileges for role postgres in schema public
revoke select, insert, update, delete on tables from anon, authenticated;
alter default privileges for role postgres in schema public
revoke execute on functions from public, anon, authenticated;
alter default privileges for role postgres in schema public
revoke usage, select on sequences from anon, authenticated;

insert into storage.buckets (id, name, public, file_size_limit)
values ('study-box-files', 'study-box-files', false, 52428800)
on conflict (id) do update set public = false, file_size_limit = excluded.file_size_limit;

create policy study_box_files_read on storage.objects for select to authenticated
using (bucket_id = 'study-box-files' and (storage.foldername(name))[1] = (select auth.uid())::text);
create policy study_box_files_insert on storage.objects for insert to authenticated
with check (bucket_id = 'study-box-files' and (storage.foldername(name))[1] = (select auth.uid())::text);
create policy study_box_files_update on storage.objects for update to authenticated
using (bucket_id = 'study-box-files' and (storage.foldername(name))[1] = (select auth.uid())::text)
with check (bucket_id = 'study-box-files' and (storage.foldername(name))[1] = (select auth.uid())::text);
create policy study_box_files_delete on storage.objects for delete to authenticated
using (bucket_id = 'study-box-files' and (storage.foldername(name))[1] = (select auth.uid())::text);
