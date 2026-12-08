alter table public.profiles add column if not exists username text;

alter table public.device_tokens drop constraint if exists device_tokens_token_key;
create unique index if not exists device_tokens_user_token_unique
  on public.device_tokens (user_id, token);

do $$
begin
  if not exists (
    select 1 from pg_constraint
    where conrelid = 'public.profiles'::regclass
      and conname = 'profiles_username_format_check'
  ) then
    alter table public.profiles
      add constraint profiles_username_format_check
      check (username ~ '^@[a-z][a-z0-9_]{2,29}
  end if;
end $$;

create unique index if not exists profiles_username_lower_unique
  on public.profiles (lower(username));
alter table public.profiles alter column username set not null;

create or replace function public.handle_new_studybox_user()
returns trigger language plpgsql security definer set search_path = ''
as $$
begin
  insert into public.profiles (user_id, display_name, username)
  values (
    new.id,
    coalesce(new.raw_user_meta_data ->> 'name', new.raw_user_meta_data ->> 'full_name'),
    lower(new.raw_user_meta_data ->> 'username')
  );
  insert into public.user_roles (user_id, role) values (new.id, 'user');
  insert into public.account_links (user_id) values (new.id);
  return new;
end;
$$;

alter table public.notification_deliveries
  add column if not exists next_attempt_at timestamptz not null default now(),
  add column if not exists locked_at timestamptz;

alter table public.notification_deliveries
  drop constraint if exists notification_deliveries_status_check;
alter table public.notification_deliveries
  add constraint notification_deliveries_status_check
  check (status in ('queued','processing','sent','failed'));

create extension if not exists pg_cron;
create extension if not exists pg_net;

create index if not exists alerts_due_pending_idx
  on public.alerts (trigger_at) where status = 'pending';
create index if not exists notification_deliveries_queue_idx
  on public.notification_deliveries (next_attempt_at, created_at) where status = 'queued';
create index if not exists device_tokens_active_user_idx
  on public.device_tokens (user_id, platform) where revoked_at is null;
create unique index if not exists notification_deliveries_alert_channel_unique
  on public.notification_deliveries (alert_id, channel) where alert_id is not null;

create or replace function private.enqueue_push_delivery()
returns trigger language plpgsql security definer set search_path = ''
as $$
begin
  if new.channel = 'push' and new.status = 'pending' then
    insert into public.notification_deliveries
      (alert_id, user_id, channel, status, attempt_count)
    values (new.id, new.user_id, 'push', 'queued', 0)
    on conflict (alert_id, channel) where alert_id is not null do nothing;
  end if;
  return new;
end;
$$;
revoke all on function private.enqueue_push_delivery() from public, anon, authenticated;

drop trigger if exists alerts_enqueue_push_delivery on public.alerts;
create trigger alerts_enqueue_push_delivery
after insert on public.alerts
for each row execute function private.enqueue_push_delivery();
);
  end if;
end $$;

create unique index if not exists profiles_username_lower_unique
  on public.profiles (lower(username));
alter table public.profiles alter column username set not null;

create or replace function public.handle_new_studybox_user()
returns trigger language plpgsql security definer set search_path = ''
as $$
begin
  insert into public.profiles (user_id, display_name, username)
  values (
    new.id,
    coalesce(new.raw_user_meta_data ->> 'name', new.raw_user_meta_data ->> 'full_name'),
    lower(new.raw_user_meta_data ->> 'username')
  );
  insert into public.user_roles (user_id, role) values (new.id, 'user');
  insert into public.account_links (user_id) values (new.id);
  return new;
end;
$$;

alter table public.notification_deliveries
  drop constraint if exists notification_deliveries_status_check;
alter table public.notification_deliveries
  add constraint notification_deliveries_status_check
  check (status in ('queued','processing','sent','failed'));

create extension if not exists pg_cron;
create extension if not exists pg_net;

create index if not exists alerts_due_pending_idx
  on public.alerts (trigger_at) where status = 'pending';
create index if not exists notification_deliveries_queue_idx
  on public.notification_deliveries (created_at) where status = 'queued';
create index if not exists device_tokens_active_user_idx
  on public.device_tokens (user_id, platform) where revoked_at is null;
create unique index if not exists notification_deliveries_alert_channel_unique
  on public.notification_deliveries (alert_id, channel) where alert_id is not null;

create or replace function private.enqueue_push_delivery()
returns trigger language plpgsql security definer set search_path = ''
as $$
begin
  if new.channel = 'push' and new.status = 'pending' then
    insert into public.notification_deliveries
      (alert_id, user_id, channel, status, attempt_count)
    values (new.id, new.user_id, 'push', 'queued', 0)
    on conflict (alert_id, channel) where alert_id is not null do nothing;
  end if;
  return new;
end;
$$;
revoke all on function private.enqueue_push_delivery() from public, anon, authenticated;

drop trigger if exists alerts_enqueue_push_delivery on public.alerts;
create trigger alerts_enqueue_push_delivery
after insert on public.alerts
for each row execute function private.enqueue_push_delivery();


create or replace function public.search_profiles_by_username(search_prefix text)
returns table (user_id uuid, username text, display_name text)
language plpgsql
stable
security definer
set search_path = ''
as $$
begin
  if auth.uid() is null then
    raise exception 'Authentication required' using errcode = '28000';
  end if;
  if search_prefix is null
     or length(search_prefix) < 2
     or length(search_prefix) > 31
     or search_prefix !~ '^@[a-zA-Z0-9_]+$' then
    return;
  end if;
  return query
    select p.user_id, p.username, p.display_name
    from public.profiles p
    where lower(p.username) like lower(search_prefix) || '%'
    order by p.username
    limit 10;
end;
$$;
revoke all on function public.search_profiles_by_username(text) from public, anon;
grant execute on function public.search_profiles_by_username(text) to authenticated;
