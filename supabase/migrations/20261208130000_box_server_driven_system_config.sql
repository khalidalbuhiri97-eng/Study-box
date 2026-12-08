-- Server-managed configuration for the Box Flutter client.
-- Values are deliberately declarative (flags, labels, announcements and maintenance mode);
-- this does not download or execute Dart code on user devices.

create table if not exists public.box_system_config (
  config_key text primary key,
  config_value jsonb not null default '{}'::jsonb,
  updated_at timestamptz not null default now(),
  updated_by uuid references auth.users(id) on delete set null
);

alter table public.box_system_config enable row level security;

drop policy if exists box_system_config_read_authenticated on public.box_system_config;
create policy box_system_config_read_authenticated
  on public.box_system_config for select
  to authenticated using (true);

drop policy if exists box_system_config_admin_insert on public.box_system_config;
create policy box_system_config_admin_insert
  on public.box_system_config for insert
  to authenticated with check ((select private.is_studybox_admin()));

drop policy if exists box_system_config_admin_update on public.box_system_config;
create policy box_system_config_admin_update
  on public.box_system_config for update
  to authenticated
  using ((select private.is_studybox_admin()))
  with check ((select private.is_studybox_admin()));

grant select on public.box_system_config to authenticated;
grant insert, update on public.box_system_config to authenticated;
grant all on public.box_system_config to service_role;

insert into public.box_system_config (config_key, config_value)
values ('app', jsonb_build_object(
  'maintenance_mode', false,
  'maintenance_message', 'نعمل على تحسين Box. يرجى المحاولة بعد قليل.',
  'announcement', '',
  'enabled_modules', jsonb_build_array('chat','tasks','calendar','exams','alerts','files'),
  'module_labels', jsonb_build_object(
    'chat','المحادثات','tasks','المهام','calendar','التقويم',
    'exams','الاختبارات','alerts','التنبيهات','files','الملفات'
  )
))
on conflict (config_key) do nothing;

do $$
begin
  if not exists (
    select 1 from pg_publication_tables
    where pubname = 'supabase_realtime'
      and schemaname = 'public'
      and tablename = 'box_system_config'
  ) then
    alter publication supabase_realtime add table public.box_system_config;
  end if;
end $$;
