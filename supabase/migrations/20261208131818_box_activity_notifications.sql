create or replace function private.notify_batch_announcement()
returns trigger language plpgsql security definer set search_path=''
as $$
begin
  insert into public.alerts(user_id,title,body,trigger_at,channel,status,related_type,related_id)
  select m.user_id,new.title,new.body,now(),'push','pending','batch_announcement',new.id
  from public.student_batch_members m
  join public.profiles p on p.user_id=m.user_id
  where m.batch_id=new.batch_id and m.user_id<>new.created_by
    and coalesce((p.notification_preferences->>'announcements')::boolean,true);
  return new;
end;
$$;
revoke all on function private.notify_batch_announcement() from public,anon,authenticated;
drop trigger if exists batch_announcement_notify_members on public.batch_announcements;
create trigger batch_announcement_notify_members after insert on public.batch_announcements
for each row execute function private.notify_batch_announcement();

create or replace function private.notify_batch_exam()
returns trigger language plpgsql security definer set search_path=''
as $$
begin
  insert into public.alerts(user_id,title,body,trigger_at,channel,status,related_type,related_id)
  select m.user_id,'اختبار قادم: '||new.title,coalesce(new.subject,'')||' • '||new.starts_at::text,now(),'push','pending','batch_exam',new.id
  from public.student_batch_members m
  join public.profiles p on p.user_id=m.user_id
  where m.batch_id=new.batch_id and m.user_id<>new.created_by
    and coalesce((p.notification_preferences->>'exams')::boolean,true);
  return new;
end;
$$;
revoke all on function private.notify_batch_exam() from public,anon,authenticated;
drop trigger if exists batch_exam_notify_members on public.batch_exams;
create trigger batch_exam_notify_members after insert on public.batch_exams
for each row execute function private.notify_batch_exam();

create or replace function private.notify_box_message_members()
returns trigger language plpgsql security definer set search_path=''
as $$
begin
  if new.message_type not in ('text','file','image') then return new; end if;
  insert into public.alerts(user_id,title,body,trigger_at,channel,status,related_type,related_id)
  select m.user_id,'رسالة جديدة',left(new.body,240),now(),'push','pending','box_message',new.id
  from public.box_conversation_members m
  join public.profiles p on p.user_id=m.user_id
  where m.conversation_id=new.conversation_id and m.user_id<>new.sender_id
    and coalesce((p.notification_preferences->>'messages')::boolean,true)
    and not m.is_muted;
  return new;
end;
$$;
revoke all on function private.notify_box_message_members() from public,anon,authenticated;
drop trigger if exists box_message_notify_members on public.box_messages;
create trigger box_message_notify_members after insert on public.box_messages
for each row execute function private.notify_box_message_members();
