# Box account provisioning and administrator bootstrap

Self-registration is enabled through Supabase Auth. The auth trigger creates the profile, default `user` role, and empty Zulip account link.

## Multiple administrators

The deployed Edge Function `admin-provision-user` allows an existing administrator to create a user or another administrator. It requires a signed-in user's JWT and checks `public.user_roles` server-side before using the Auth Admin API. Email confirmation remains required for provisioned accounts.

Invoke it with a JSON body:

```json
{
  "email": "person@example.com",
  "password": "use-a-unique-password-of-at-least-12-characters",
  "display_name": "Display name",
  "role": "admin"
}
```

Use `role: "user"` for an ordinary account. Do not send service-role credentials from the app.

## First administrator

The first Box administrator must be bootstrapped once after that person has completed self-registration. The current Supabase project has no registered Auth users yet, so this step cannot be completed until the first person registers. This is intentionally not an unauthenticated public endpoint.

In the Supabase SQL Editor, run the following after replacing the email with the exact registered email:

```sql
insert into public.user_roles (user_id, role)
select id, 'admin'
from auth.users
where lower(email) = lower('FIRST_ADMIN_EMAIL')
on conflict (user_id, role) do nothing;
```

Verify the row before sharing admin access. After that, the first administrator can create additional administrators through the protected Edge Function.

## Security notes

- Never grant admin based on user-editable metadata.
- The Edge Function verifies the user's JWT and checks the database role.
- The service-role key is read only from the Edge Function environment.
- The function requires JWT verification at the platform boundary.
