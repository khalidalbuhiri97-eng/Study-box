-- Membership helpers, RPC, RLS, private chat file access, and realtime publication.
create schema if not exists private;
create or replace function private.is_box_conversation_member(p_conversation_id uuid,p_user_id uuid default auth.uid())
returns boolean language plpgsql stable security definer set search_path=''
as $$ begin return exists(select 1 from public.box_conversation_members m where m.conversation_id=p_conversation_id and m.user_id=p_user_id); end; $$;
revoke all on function private.is_box_conversation_member(uuid,uuid) from public;
grant usage on schema private to authenticated;
grant execute on function private.is_box_conversation_member(uuid,uuid) to authenticated;
create or replace function private.box_touch_conversation()
returns trigger language plpgsql security definer set search_path=''
as $$ begin update public.box_conversations set last_message_at=new.created_at,updated_at=now() where id=new.conversation_id; return new; end; $$;
revoke all on function private.box_touch_conversation() from public;
create trigger box_messages_touch_conversation after insert on public.box_messages for each row execute function private.box_touch_conversation();
create or replace function public.box_create_conversation(p_kind text,p_title text default null,p_member_ids uuid[] default '{}')
returns uuid language plpgsql security definer set search_path=''
as $$
declare v_user uuid:=auth.uid();v_id uuid;v_members uuid[];v_direct_key text;
begin
 if v_user is null then raise exception 'Authentication required';end if;
 if p_kind not in('direct','group','channel') then raise exception 'Invalid conversation type';end if;
 select array_agg(distinct x order by x) into v_members from unnest(coalesce(p_member_ids,'{}'::uuid[])||array[v_user]) as x;
 if cardinality(v_members)<2 and p_kind='direct' then raise exception 'A direct conversation needs another participant';end if;
 if cardinality(v_members)>100 then raise exception 'Too many participants';end if;
 if exists(select 1 from unnest(v_members) x where not exists(select 1 from auth.users u where u.id=x)) then raise exception 'Unknown participant';end if;
 if p_kind='direct' then v_direct_key:=array_to_string(v_members,':');select c.id into v_id from public.box_conversations c where c.direct_key=v_direct_key;if v_id is not null then return v_id;end if;
 elsif nullif(trim(p_title),'') is null then raise exception 'A title is required for groups and channels';end if;
 insert into public.box_conversations(kind,title,direct_key,created_by) values(p_kind,case when p_kind='direct' then null else trim(p_title) end,v_direct_key,v_user) returning id into v_id;
 insert into public.box_conversation_members(conversation_id,user_id,member_role) select v_id,x,case when x=v_user then 'owner' else 'member' end from unnest(v_members) x;
 return v_id;
exception when unique_violation then if p_kind='direct' then select id into v_id from public.box_conversations where direct_key=v_direct_key;if v_id is not null then return v_id;end if;end if;raise;
end; $$;
revoke all on function public.box_create_conversation(text,text,uuid[]) from public,anon;
grant execute on function public.box_create_conversation(text,text,uuid[]) to authenticated;
create policy box_conversations_member_read on public.box_conversations for select to authenticated using(private.is_box_conversation_member(id));
create policy box_members_member_read on public.box_conversation_members for select to authenticated using(private.is_box_conversation_member(conversation_id));
create policy box_members_self_update_read_state on public.box_conversation_members for update to authenticated using(user_id=(select auth.uid())) with check(user_id=(select auth.uid()));
create policy box_messages_member_read on public.box_messages for select to authenticated using(private.is_box_conversation_member(conversation_id));
create policy box_messages_member_send on public.box_messages for insert to authenticated with check(sender_id=(select auth.uid()) and private.is_box_conversation_member(conversation_id));
create policy box_messages_sender_edit on public.box_messages for update to authenticated using(sender_id=(select auth.uid()) and private.is_box_conversation_member(conversation_id)) with check(sender_id=(select auth.uid()) and private.is_box_conversation_member(conversation_id));
create policy box_messages_sender_delete on public.box_messages for delete to authenticated using(sender_id=(select auth.uid()));
create policy box_reactions_member_all on public.box_message_reactions for all to authenticated using(user_id=(select auth.uid()) and exists(select 1 from public.box_messages m where m.id=message_id and private.is_box_conversation_member(m.conversation_id))) with check(user_id=(select auth.uid()) and exists(select 1 from public.box_messages m where m.id=message_id and private.is_box_conversation_member(m.conversation_id)));
create policy box_attachments_member_read on public.box_message_attachments for select to authenticated using(private.is_box_conversation_member(conversation_id));
create policy box_attachments_member_insert on public.box_message_attachments for insert to authenticated with check(uploaded_by=(select auth.uid()) and private.is_box_conversation_member(conversation_id));
grant select on public.box_conversations,public.box_conversation_members,public.box_messages,public.box_message_reactions,public.box_message_attachments to authenticated;
grant insert,update,delete on public.box_messages to authenticated;
grant insert,select,delete on public.box_message_reactions to authenticated;
grant select,insert on public.box_message_attachments to authenticated;
grant update(last_read_at,is_muted) on public.box_conversation_members to authenticated;
create policy box_chat_files_read on storage.objects for select to authenticated using(bucket_id='box-chat-files' and private.is_box_conversation_member(((storage.foldername(name))[1])::uuid));
create policy box_chat_files_insert on storage.objects for insert to authenticated with check(bucket_id='box-chat-files' and (storage.foldername(name))[2]=(select auth.uid())::text and private.is_box_conversation_member(((storage.foldername(name))[1])::uuid));
create policy box_chat_files_delete on storage.objects for delete to authenticated using(bucket_id='box-chat-files' and (storage.foldername(name))[2]=(select auth.uid())::text and private.is_box_conversation_member(((storage.foldername(name))[1])::uuid));
do $$ begin alter publication supabase_realtime add table public.box_conversations;exception when duplicate_object then null;end $$;
do $$ begin alter publication supabase_realtime add table public.box_conversation_members;exception when duplicate_object then null;end $$;
do $$ begin alter publication supabase_realtime add table public.box_messages;exception when duplicate_object then null;end $$;
do $$ begin alter publication supabase_realtime add table public.box_message_reactions;exception when duplicate_object then null;end $$;
