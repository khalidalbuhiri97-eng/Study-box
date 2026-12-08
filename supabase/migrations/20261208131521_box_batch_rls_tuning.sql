-- Split read and write policies so batch managers do not add duplicate SELECT policies.
drop policy if exists student_batches_admin_write on public.student_batches;
create policy student_batches_admin_insert on public.student_batches for insert to authenticated with check((select private.is_studybox_admin()));
create policy student_batches_admin_update on public.student_batches for update to authenticated using((select private.is_studybox_admin())) with check((select private.is_studybox_admin()));
create policy student_batches_admin_delete on public.student_batches for delete to authenticated using((select private.is_studybox_admin()));

drop policy if exists student_batch_members_admin_write on public.student_batch_members;
create policy student_batch_members_admin_insert on public.student_batch_members for insert to authenticated with check((select private.is_studybox_admin()));
create policy student_batch_members_admin_update on public.student_batch_members for update to authenticated using((select private.is_studybox_admin())) with check((select private.is_studybox_admin()));
create policy student_batch_members_admin_delete on public.student_batch_members for delete to authenticated using((select private.is_studybox_admin()));

drop policy if exists batch_schedule_manager_write on public.batch_schedule_items;
create policy batch_schedule_manager_insert on public.batch_schedule_items for insert to authenticated with check((select private.can_manage_student_batch(batch_id)));
create policy batch_schedule_manager_update on public.batch_schedule_items for update to authenticated using((select private.can_manage_student_batch(batch_id))) with check((select private.can_manage_student_batch(batch_id)));
create policy batch_schedule_manager_delete on public.batch_schedule_items for delete to authenticated using((select private.can_manage_student_batch(batch_id)));

drop policy if exists batch_exams_manager_write on public.batch_exams;
create policy batch_exams_manager_insert on public.batch_exams for insert to authenticated with check((select private.can_manage_student_batch(batch_id)));
create policy batch_exams_manager_update on public.batch_exams for update to authenticated using((select private.can_manage_student_batch(batch_id))) with check((select private.can_manage_student_batch(batch_id)));
create policy batch_exams_manager_delete on public.batch_exams for delete to authenticated using((select private.can_manage_student_batch(batch_id)));

drop policy if exists batch_announcements_manager_write on public.batch_announcements;
create policy batch_announcements_manager_insert on public.batch_announcements for insert to authenticated with check((select private.can_manage_student_batch(batch_id)));
create policy batch_announcements_manager_update on public.batch_announcements for update to authenticated using((select private.can_manage_student_batch(batch_id))) with check((select private.can_manage_student_batch(batch_id)));
create policy batch_announcements_manager_delete on public.batch_announcements for delete to authenticated using((select private.can_manage_student_batch(batch_id)));

drop policy if exists student_batches_member_read on public.student_batches;
create policy student_batches_member_read on public.student_batches for select to authenticated using(private.is_student_batch_member(id) or (select private.is_studybox_admin()));
drop policy if exists student_batch_members_read on public.student_batch_members;
create policy student_batch_members_read on public.student_batch_members for select to authenticated using(user_id=(select auth.uid()) or private.is_student_batch_member(batch_id) or (select private.is_studybox_admin()));
drop policy if exists batch_schedule_member_read on public.batch_schedule_items;
create policy batch_schedule_member_read on public.batch_schedule_items for select to authenticated using(private.is_student_batch_member(batch_id) or (select private.is_studybox_admin()));
drop policy if exists batch_exams_member_read on public.batch_exams;
create policy batch_exams_member_read on public.batch_exams for select to authenticated using(private.is_student_batch_member(batch_id) or (select private.is_studybox_admin()));
drop policy if exists batch_announcements_member_read on public.batch_announcements;
create policy batch_announcements_member_read on public.batch_announcements for select to authenticated using(private.is_student_batch_member(batch_id) or (select private.is_studybox_admin()));

create index if not exists student_batches_created_by_idx on public.student_batches(created_by);
create index if not exists batch_schedule_created_by_idx on public.batch_schedule_items(created_by);
create index if not exists batch_exams_created_by_idx on public.batch_exams(created_by);
create index if not exists batch_announcements_created_by_idx on public.batch_announcements(created_by);
