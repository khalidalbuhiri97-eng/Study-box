-- Applied to the existing Study-box Supabase project.
create table public.box_conversations (
 id uuid primary key default gen_random_uuid(), kind text not null check(kind in('direct','group','channel')),
 title text, description text, direct_key text unique,
 created_by uuid not null references auth.users(id) on delete cascade default auth.uid(),
 is_archived boolean not null default false, created_at timestamptz not null default now(),
 updated_at timestamptz not null default now(), last_message_at timestamptz not null default now(),
 constraint box_direct_key_kind check((kind='direct' and direct_key is not null) or(kind<>'direct' and direct_key is null)),
 constraint box_conversation_title check(kind='direct' or nullif(trim(title),'') is not null)
);
create table public.box_conversation_members (
 conversation_id uuid not null references public.box_conversations(id) on delete cascade,
 user_id uuid not null references auth.users(id) on delete cascade,
 member_role text not null default 'member' check(member_role in('owner','admin','member')),
 joined_at timestamptz not null default now(),last_read_at timestamptz,is_muted boolean not null default false,
 primary key(conversation_id,user_id)
);
create index box_conversation_members_user_idx on public.box_conversation_members(user_id,joined_at desc);
create table public.box_messages (
 id uuid primary key default gen_random_uuid(),conversation_id uuid not null references public.box_conversations(id) on delete cascade,
 sender_id uuid not null references auth.users(id) on delete cascade default auth.uid(),
 body text not null default '',message_type text not null default 'text' check(message_type in('text','system','file','image')),
 reply_to_id uuid references public.box_messages(id) on delete set null,edited_at timestamptz,deleted_at timestamptz,
 created_at timestamptz not null default now(),updated_at timestamptz not null default now(),
 constraint box_message_body_or_attachment check(length(trim(body))>0 or message_type in('file','image','system'))
);
create index box_messages_conversation_created_idx on public.box_messages(conversation_id,created_at desc);
create index box_messages_sender_idx on public.box_messages(sender_id,created_at desc);
create table public.box_message_reactions (
 message_id uuid not null references public.box_messages(id) on delete cascade,
 user_id uuid not null references auth.users(id) on delete cascade default auth.uid(),
 emoji text not null check(length(emoji) between 1 and 16),created_at timestamptz not null default now(),
 primary key(message_id,user_id,emoji)
);
create table public.box_message_attachments (
 id uuid primary key default gen_random_uuid(),message_id uuid not null references public.box_messages(id) on delete cascade,
 conversation_id uuid not null references public.box_conversations(id) on delete cascade,
 uploaded_by uuid not null references auth.users(id) on delete cascade default auth.uid(),
 file_name text not null,object_path text not null unique,mime_type text,size_bytes bigint check(size_bytes is null or size_bytes>=0),
 created_at timestamptz not null default now()
);
create index box_message_attachments_message_idx on public.box_message_attachments(message_id);
alter table public.box_conversations enable row level security;
alter table public.box_conversation_members enable row level security;
alter table public.box_messages enable row level security;
alter table public.box_message_reactions enable row level security;
alter table public.box_message_attachments enable row level security;
insert into storage.buckets(id,name,public,file_size_limit,allowed_mime_types)
values('box-chat-files','box-chat-files',false,52428800,array['image/jpeg','image/png','image/webp','image/gif','application/pdf','text/plain','application/zip','audio/mpeg','video/mp4'])
on conflict(id) do update set public=false,file_size_limit=excluded.file_size_limit,allowed_mime_types=excluded.allowed_mime_types;
