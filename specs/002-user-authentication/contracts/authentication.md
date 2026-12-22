# Authentication API Contract

**Status**: Accepted by the screen implementer through tacit acceptance, as reported by
the user on 2026-12-20. This is the implementation baseline.

All routes are served through the existing HTTPS origin under `/api/auth`. JSON request
bodies use `Content-Type: application/json`. The only authentication mechanism for
these routes is the session cookie; tokens are not returned in JSON or accepted from a
browser-managed local-storage token.

## User representation

```json
{
  "user": {
    "id": "account-id",
    "email": "user@example.test"
  }
}
```

Only safe identity fields are returned. Password hashes, plaintext passwords, session
identifiers, and JWTs are never included in response bodies. The response type is
`email: string | null`: accounts created by current email/password sign-up always have
an email, while a future external-login account may not.

## `POST /api/auth/signup`

Request:

```json
{
  "email": "user@example.test",
  "password": "a user-chosen password"
}
```

- `201 Created`: returns the user representation. Sign-up does not implicitly
  log the user in and does not issue an authentication cookie.
- `400 Bad Request`: missing or invalid fields, using this error shape:

  ```json
  {
    "statusCode": 400,
    "message": ["email must be a valid email address"],
    "error": "Bad Request"
  }
  ```

- `409 Conflict`: the normalized email already belongs to an account.

## `POST /api/auth/login`

Request uses the same `email` and `password` fields as sign-up.

- `200 OK`: returns the user representation and sets the authentication cookie.
- `400 Bad Request`: missing or invalid fields, using the error shape above.
- `401 Unauthorized`: unknown email, incorrect password, or an account with no local
  password credential. All cases use the same message and response shape, for example:

  ```json
  {
    "statusCode": 401,
    "message": "Invalid email or password",
    "error": "Unauthorized"
  }
  ```

The cookie is `__Host-session`, scoped to `/`, with `HttpOnly`,
`Secure`, `SameSite=Lax`, and a one-hour lifetime. The `Domain` attribute is omitted so
the cookie remains host-only. A JWT is not returned in the response body.

## `POST /api/auth/logout`

- `204 No Content`: revokes the current session if present and clears the authentication
  cookie. Repeated logout and logout without an active session also clear the cookie.
- Cookie deletion uses the same cookie name, path, and security attributes as issuance,
  with an empty value and immediate expiry.
- A request with an invalid cross-origin origin is rejected and does not mutate session
  state.

## `GET /api/auth/me`

- `200 OK`: returns the safe user representation for a valid, active session.
- `401 Unauthorized`: no cookie, invalid or expired JWT, or missing, expired, or revoked
  database session.

## Common validation and security behavior

- Invalid JSON shape, missing required values, malformed email, or an unacceptable
  password value returns `400 Bad Request` without changing account/session state.
- Validation: trim and lowercase email before uniqueness checks; accept a valid
  email up to 254 characters; accept passwords from 12 to 128 characters without
  composition rules. Confirm these limits with the screen implementer before coding.
- State-changing auth requests reject missing or mismatched browser `Origin` values and
  cross-site `Sec-Fetch-Site` values when present; `SameSite=Lax` is additional defense
  in depth, not the only check.
- Public errors and logs never include credentials, JWTs, password hashes, or signing
  secrets.
- Changes to these paths, payloads, or validation rules after this acceptance should be
  reviewed with the screen implementer and reflected in the API tests.
