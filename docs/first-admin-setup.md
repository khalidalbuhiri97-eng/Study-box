# Box first administrator setup

No Auth users exist yet in the Box Supabase project. The first administrator must first create their own account through the app's self-registration screen.

1. Register with the agreed username `@khalid_box`.
2. Confirm the email if Supabase email confirmation is enabled, then sign in.
3. In Supabase SQL Editor, replace the email below with the exact email used for that account and run:

```sql
insert into public.user_roles (user_id, role)
select id, 'admin'
from auth.users
where lower(email) = lower('FIRST_ADMIN_EMAIL')
on conflict (user_id, role) do nothing;
```

4. Sign out and sign back in. The app will then show the account administration action.
5. The first administrator can create further user and administrator accounts. Every new account must use a unique `@username`.

The username is enforced by a database format check and a case-insensitive unique index. The `search_profiles_by_username` RPC returns only user ID, username, and display name to authenticated callers; it does not expose email addresses.

Never share a user's password or the Supabase service-role key. The first-admin SQL is intentionally a manual bootstrap step because there are currently no trusted administrators in the project.
