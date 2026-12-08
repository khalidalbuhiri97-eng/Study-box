-- Batch workspace: shared schedule, exams and announcements with representative-only writes.
create table if not exists public.batches (
 id uuid primary key default gen_random_uuid(),
 name text not null,
 department text not null default '',
 cohort_year text not null default '',
 created_by uuid not null references auth.users(id) default auth.uid(),
 created_at timestamptz not null default now()
);
create table if not exists public.batch_members (
 batch_id uuid not null references public.batches(id) on delete cascade,
 user_id uuid not null references auth.users(id) on delete cascade,
 member_role text not null default 'student' check(member_role in ('student','representative')),
 joined_at timestamptz not null default now(),
 primary key(batch_id,user_id)
);
create table if not exists public.batch_announcements (
 id uuid primary key default gen_random_uuid(),
 batch_id uuid not null references public.batches(id) on delete cascade,
 author_id uuid not null references auth.users(id) default auth.uid(),
 title text not null,
 body text not null default '',
 is_urgent boolean not null default false,
 created_at timestamptz not null default now()
);
create table if not exists public.batch_timetable (
 id uuid primary key default gen_random_uuid(),
 batch_id uuid not null references public.batches(id) on delete cascade,
 subject text not null,
 weekday smallint not null check(weekday between 0 and 6),
 starts_at time not null,
 ends_at time not null,
 room text not null default '',
 created_by uuid not null references auth.users(id) default auth.uid(),
 created_at timestamptz not null default now(),
 check(ends_at > starts_at)
);
create table if not exists public.batch_exams (
 id uuid primary key default gen_random_uuid(),
 batch_id uuid not null references public.batches(id) on delete cascade,
 subject text not null,
 title text not null,
 starts_at timestamptz not null,
 location text not null default '',
 notes text not null default '',
 created_by uuid not null references auth.users(id) default auth.uid(),
 created_at timestamptz not null default now()
);
create index if not exists batch_members_user_idx on public.batch_members(user_id,batch_id);
create index if not exists batch_announcements_batch_date_idx on public.batch_announcements(batch_id,created_at desc);
create index if not exists batch_exams_batch_date_idx on public.batch_exams(batch_id,starts_at);
create index if not exists batch_timetable_batch_day_idx on public.batch_timetable(batch_id,weekday,starts_at);
create or replace function private.is_batch_member(p_batch_id uuid)
returns boolean language sql stable security definer set search_path=''
as $$ select exists(select 1 from public.batch_members m where m.batch_id=p_batch_id and m.user_id=auth.uid()) or private.is_studybox_admin(); $$;
create or replace function private.is_batch_representative(p_batch_id uuid)
returns boolean language sql stable security definer set search_path=''
as $$ select private.is_studybox_admin() or exists(select 1 from public.batch_members m where m.batch_id=p_batch_id and m.user_id=auth.uid() and m.member_role='representative'); $$;
revoke all on function private.is_batch_member(uuid) from public;
revoke all on function private.is_batch_representative(uuid) from public;
grant execute on function private.is_batch_member(uuid),private.is_batch_representative(uuid) to authenticated;
alter table public.batches enable row level security;
alter table public.batch_members enable row level security;
alter table public.batch_announcements enable row level security;
alter table public.batch_timetable enable row level security;
alter table public.batch_exams enable row level security;
create policy batches_member_read on public.batches for select to authenticated using(private.is_batch_member(id));
create policy batches_admin_all on public.batches for all to authenticated using(private.is_studybox_admin()) with check(private.is_studybox_admin());
create policy batch_members_member_read on public.batch_members for select to authenticated using(private.is_batch_member(batch_id));
create policy batch_members_admin_all on public.batch_members for all to authenticated using(private.is_studybox_admin()) with check(private.is_studybox_admin());
create policy batch_announcements_member_read on public.batch_announcements for select to authenticated using(private.is_batch_member(batch_id));
create policy batch_announcements_rep_write on public.batch_announcements for all to authenticated using(private.is_batch_representative(batch_id)) with check(private.is_batch_representative(batch_id) and author_id=auth.uid());
create policy batch_timetable_member_read on public.batch_timetable for select to authenticated using(private.is_batch_member(batch_id));
create policy batch_timetable_rep_write on public.batch_timetable for all to authenticated using(private.is_batch_representative(batch_id)) with check(private.is_batch_representative(batch_id) and created_by=auth.uid());
create policy batch_exams_member_read on public.batch_exams for select to authenticated using(private.is_batch_member(batch_id));
create policy batch_exams_rep_write on public.batch_exams for all to authenticated using(private.is_batch_representative(batch_id)) with check(private.is_batch_representative(batch_id) and created_by=auth.uid());
grant select on public.batches,public.batch_members,public.batch_announcements,public.batch_timetable,public.batch_exams to authenticated;
grant insert,update,delete on public.batches,public.batch_members to authenticated;
grant insert,update,delete on public.batch_announcements,public.batch_timetable,public.batch_exams to authenticated;
do $$ begin alter publication supabase_realtime add table public.batch_announcements; exception when duplicate_object then null; end $$;
do $$ begin alter publication supabase_realtime add table public.batch_timetable; exception when duplicate_object then null; end $$;
do $$ begin alter publication supabase_realtime add table public.batch_exams; exception when duplicate_object then null; end $$;
