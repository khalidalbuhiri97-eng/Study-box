alter table public.files
  add column if not exists library_category text not null default 'lecture',
  add column if not exists course_name text;
alter table public.files drop constraint if exists files_library_category_check;
alter table public.files add constraint files_library_category_check
  check (library_category in ('lecture','summary','image','other'));
create index if not exists files_batch_library_idx
  on public.files(batch_id,library_category,course_name,created_at desc)
  where batch_id is not null;
