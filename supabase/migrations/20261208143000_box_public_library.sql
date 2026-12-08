alter table public.files add column if not exists is_public boolean not null default false;
create index if not exists files_public_created_idx on public.files(created_at desc) where is_public=true;

drop policy if exists files_owner_select on public.files;
create policy files_owner_select on public.files for select to authenticated using(
  user_id=(select auth.uid())
  or (select private.is_studybox_admin())
  or is_public=true
  or (batch_id is not null and (select private.is_student_batch_member(batch_id)))
);

drop policy if exists files_owner_insert on public.files;
create policy files_owner_insert on public.files for insert to authenticated with check(
  (
    user_id=(select auth.uid())
    and (batch_id is null or (select private.can_manage_student_batch(batch_id)))
    and (is_public=false or (select private.is_studybox_admin()))
  )
  or (select private.is_studybox_admin())
);

drop policy if exists files_owner_update on public.files;
create policy files_owner_update on public.files for update to authenticated
using(user_id=(select auth.uid()) or (select private.is_studybox_admin()) or (batch_id is not null and (select private.can_manage_student_batch(batch_id))))
with check(
  (
    user_id=(select auth.uid())
    and (batch_id is null or (select private.can_manage_student_batch(batch_id)))
    and (is_public=false or (select private.is_studybox_admin()))
  )
  or (select private.is_studybox_admin())
  or (batch_id is not null and (select private.can_manage_student_batch(batch_id)))
);

drop policy if exists study_box_files_read on storage.objects;
create policy study_box_files_read on storage.objects for select to authenticated using(
  bucket_id='study-box-files' and (
    (storage.foldername(name))[1]=(select auth.uid())::text
    or exists(
      select 1 from public.files f
      where f.object_path=name
        and (f.is_public=true
          or (f.batch_id is not null and (private.is_student_batch_member(f.batch_id) or (select private.is_studybox_admin()))))
    )
  )
);
