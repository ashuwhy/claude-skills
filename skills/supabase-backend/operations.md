# Operations

## Push tokens, functions and invites

- Register a push token through a function that uses the session user; no anon read of the table. Set the push provider's access token on every sender, then turn on its enhanced push security. Sign-out must not be the only unlink (it fails open when the call fails), so re-register on every launch. A notification tap opens in-app routes only: the router sends `scheme:` and `//` URLs to the browser.
- A function with `verify_jwt` off claims its work atomically (an update that returns the rows it took) and checks the rows changed, not only the error.
- Service-role routes allowlist the columns they write (or use the session client), derive storage paths from the record, drop upload routes nothing calls, and escape names put into email HTML.
- Invites: handle a user who already exists, mark the invite accepted only after the account exists, and surface errors instead of swallowing them.

## Debugging OAuth

- `auth.flow_state` rows mark browser OAuth starts; a null `auth_code_issued_at` means Supabase never finished that attempt. No new rows during a sign-in means the native id-token path ran.
- Query it through the Management API database query endpoint with the CLI token.
- The redirect allowlist matches exactly unless globbed, so a `?next=` makes the URL miss and fall back to the site URL. Allow `https://host/**`. Prove which redirect was accepted: GET `/auth/v1/authorize` with it, then read `auth.flow_state.referrer` for that state.
- `auth.identities.last_sign_in_at` never moves; read `auth.users`. To check a Google client secret, POST the token endpoint with a dummy code: `invalid_grant` means the secret is right, `invalid_client` wrong. A trailing newline in the stored secret is the usual cause.
- Auth logs come from the Management API's analytics endpoint. It has changed shape before *(checked 2026-10: `.../analytics/endpoints/logs` taking SQL over a `logs` table, with ISO start and end bounds; the older `logs.all` returns 410)*. Retry on a transient "Backend error".

## Moving to another region

A restore copies refresh tokens but not signing keys, so every old token names the old issuer host. The proxy and the app refresh once when a token's `iss` host differs from the project's. For the copy itself, `dblink` has no USAGE on `dblink_fdw`: keep the connection string in Vault, connect through the pooler as `role.<ref>` (the free direct host is IPv6-only), and pre-hash the role password as SCRAM *(checked 2026-11)*. Change the web functions' region in the same deploy as the database URL (see `nextjs-web`).
