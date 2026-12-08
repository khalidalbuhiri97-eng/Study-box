revoke all on function public.handle_new_studybox_user() from public, anon, authenticated;
grant execute on function public.handle_new_studybox_user() to service_role;
