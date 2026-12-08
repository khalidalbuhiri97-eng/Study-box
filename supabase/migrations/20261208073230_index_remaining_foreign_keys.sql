-- Index foreign-key columns used by account ownership and notification lookups.
create index if not exists alerts_user_id_idx on public.alerts(user_id);
create index if not exists device_tokens_user_id_idx on public.device_tokens(user_id);
create index if not exists notification_deliveries_alert_id_idx on public.notification_deliveries(alert_id);
create index if not exists notification_deliveries_user_id_idx on public.notification_deliveries(user_id);
create index if not exists user_roles_created_by_idx on public.user_roles(created_by);
