---
name: supabase-backend
description: Supabase patterns - RLS write holes, SECURITY DEFINER functions, admin surfaces, pg_cron upkeep, auth hooks over triggers, native Google sign-in, OAuth debugging, storage caching. Use when writing a migration or policy, setting up auth, or debugging sign-in or a database outage.
---

# Supabase backend

Each rule below is a default with the failure that produced it. Supabase ships changes often (auth, logs API, client options); check the reason against current docs before applying a rule, and update this file when Supabase has fixed the underlying problem. *(checked 2026-10)* marks the volatile ones.

Schema, policies and catalogue content live in migrations in the repo, applied with the CLI. Content changes are database work, never an app release.

## Policies: ask what a write proves

An RLS insert policy that checks only `auth.uid() = user_id` proves who owns the row and nothing else. On a table that grants access or records money, anyone holding the public anon key can write themselves a row without opening the app.

- Writes that grant access or record money never go through a client policy. Drop those insert and update policies and route the write through a function.
- [templates/free_enrollment.sql](templates/free_enrollment.sql) is the pattern: `SECURITY DEFINER`, an empty `search_path` with every name schema-qualified, checks `auth.uid()`, checks the target is active **and priced at 0**, inserts at amount 0, `ON CONFLICT DO NOTHING` returning the existing row so it can never overwrite a real payment, `revoke` from `public` and `anon`, `grant` to `authenticated`.
- Verify after push: anon gets `42501` from the function, and no non-service role keeps an insert policy on the table.
- Paid writes come from the server with the service role, after verifying the payment provider's signature.
- A free path that ignores price is a free-everything button. Gate it on price in the function, so a free beta is prices set to 0 in data and turning payments on needs no migration.

- Flags are columns too: `is_active` and `is_published` need the same protection as `role`. Writes down a content tree (course, chapter, lesson) check role **and** ownership at every level, and creators cannot publish their own.
- `USING (true)` on a content table leaks paid video URLs and quiz answers to the anon key. Gate the select on enrolment, and serve the public outline (titles, order) through a function.
- A column with no default, a policy `auth.uid() = user_id` and a client that omits the column: every insert is refused, silently. `DEFAULT auth.uid()` fixes builds already installed, with no app update.
- A view over `auth.users` runs as its owner, so RLS does not apply: revoke ALL from `anon` and `authenticated`, since default grants include insert, update and delete. A "service role can insert" policy written `TO public WITH CHECK (true)` lets anyone write; the service role bypasses RLS and needs no policy.

Done when: for every table, I can say which roles can write and what each write proves.

## Admin surfaces

A session proves only that someone signed in; with open Google sign-in, anyone has one. An admin app writing with the service role must check the user's role on every API route, in the gate, with tests: 401 signed out, 403 wrong role. See `nextjs-web`.

**The role the gate trusts must live where the user cannot write it.** RLS policies pick rows, not columns, so the common "users can update own profile" policy lets every user set their own `profiles.role` to admin with one REST call. Either take the column away with column grants ([templates/protect_profile_role.sql](templates/protect_profile_role.sql): revoke table-wide insert and update, grant back only the editable columns, so a later column fails closed), or read the role from `app_metadata` in the JWT, which only the service role writes and which costs no query, but a revoked role holds until the token expires.

An onboarding upsert that sends `role` demotes teachers and admins, and needs INSERT and UPDATE on the column. The signup trigger creates the row, onboarding only updates it, and role writes stay revoked.

Done when: `has_column_privilege('authenticated', 'public.profiles', 'role', 'UPDATE')` is false, and a non-admin's PATCH of their own role gets `42501`.

## Push tokens, functions and invites

- Register a push token through a function that uses the session user; no anon read of the table. Set the push provider's access token on every sender, then turn on its enhanced push security. Sign-out must not be the only unlink (it fails open when the call fails), so re-register on every launch. A notification tap opens in-app routes only: the router sends `scheme:` and `//` URLs to the browser.
- A function with `verify_jwt` off claims its work atomically (an update that returns the rows it took) and checks the rows changed, not only the error.
- Service-role routes allowlist the columns they write (or use the session client), derive storage paths from the record, drop upload routes nothing calls, and escape names put into email HTML.
- Invites: handle a user who already exists, mark the invite accepted only after the account exists, and surface errors instead of swallowing them.

## pg_cron fills the disk

pg_cron logs every run to `cron.job_run_details` and never prunes it. A per-minute job writes 1440 rows a day. On a small instance that table can become most of the database, and its write IO can drain the disk IO budget until Postgres refuses connections.

[templates/pg_cron_upkeep.sql](templates/pg_cron_upkeep.sql): a daily purge keeping a few days, scheduled alongside the first cron job, not after an outage. Pause a job with `cron.alter_job(..., active := false)` rather than unscheduling it, so its definition survives.

## Auth

- **Restrict sign-up with a before-user-created auth hook, not a trigger on `auth.users`.** The auth server inserts users in more than one statement (unconfirmed, then confirmed), so a trigger meant to refuse public sign-ups also refuses users an admin creates.
- **Deleted accounts keep a valid JWT until it expires.** Call `getUser()` on launch, in parallel with the first fetch, and sign out locally on `user_not_found` or `session_not_found`.
- **Store review account**: an email and password user made with the admin API, confirmed, onboarding done. Keep email sign-in working in every release for it.

### Google sign-in

Native on Android ([templates/GoogleSignInButton.tsx](templates/GoogleSignInButton.tsx)): the platform Google sign-in library returns an id token, then `signInWithIdToken`. Any native error other than cancel or in-progress falls back to the browser flow. Check the library's current API before copying; the template is from Oct 2026.

- Native sign-in fails after the account is picked (`DEVELOPER_ERROR`) unless an Android OAuth client exists for the package and **each** signing SHA-1: the store's app-signing key and the upload key, plus a temporary one for any debug key. Read the store key from the store-installed APK with `apksigner verify --print-certs`.
- `webClientId` is the web client Supabase already accepts.
- OAuth clients are created in the Google Cloud Console *(checked 2026-10: gcloud cannot create them)*.
- The OAuth consent screen must be "In production", or only listed test users can sign in and refresh tokens expire within days.

Browser flow (iOS, and the fallback):
- The app needs a real route for the callback path, and `<scheme>://**` in Supabase's redirect allowlist. Without the route, the router shows its not-found screen after a successful sign-in.
- After a failed native attempt, open the browser only once the app is active again. The account picker backgrounds the app, and the auth session can read the resume as the user closing the browser.
- Supabase expires a browser OAuth attempt after a few minutes *(checked 2026-10: about five)*, then redirects to the site URL, not the app. A user adding an account on Google's pages can take that long; native sign-in has no such clock.
- Sign out of the native Google client too, so a shared phone can switch accounts.

### Debugging OAuth

- `auth.flow_state` rows mark browser OAuth starts; a null `auth_code_issued_at` means Supabase never finished that attempt. No new rows during a sign-in means the native id-token path ran.
- Query it through the Management API database query endpoint with the CLI token.
- The redirect allowlist matches exactly unless globbed, so a `?next=` makes the URL miss and fall back to the site URL. Allow `https://host/**`. Prove which redirect was accepted: GET `/auth/v1/authorize` with it, then read `auth.flow_state.referrer` for that state.
- `auth.identities.last_sign_in_at` never moves; read `auth.users`. To check a Google client secret, POST the token endpoint with a dummy code: `invalid_grant` means the secret is right, `invalid_client` wrong. A trailing newline in the stored secret is the usual cause.
- Auth logs come from the Management API's analytics endpoint. It has changed shape before *(checked 2026-10: `.../analytics/endpoints/logs` taking SQL over a `logs` table, with ISO start and end bounds; the older `logs.all` returns 410)*. Retry on a transient "Backend error".

## Moving to another region

A restore copies refresh tokens but not signing keys, so every old token names the old issuer host. The proxy and the app refresh once when a token's `iss` host differs from the project's. For the copy itself, `dblink` has no USAGE on `dblink_fdw`: keep the connection string in Vault, connect through the pooler as `role.<ref>` (the free direct host is IPv6-only), and pre-hash the role password as SCRAM *(checked 2026-11)*. Change the web functions' region in the same deploy as the database URL (see `nextjs-web`).

## Content honesty

A catalogue item with nothing in it is `is_active = false`. An active empty item lets a user enrol into nothing, and store reviewers open it. Drafts stay inactive until they have content; flipping one needs no build.

## Storage

Objects that never change get versioned paths and a year-long `cacheControl`. Never upsert over a cached path when the plan cannot purge the CDN (see `mobile-performance`, Images).
