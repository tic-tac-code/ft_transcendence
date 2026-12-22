# Research: User Authentication

**Date**: 2026-12-20

Research was scoped to the project's existing NestJS/Prisma/PostgreSQL stack and the
specified cookie-based JWT API.

## Decisions

### Password storage

- Use Argon2id, as required by the project constitution, through the Node `argon2`
  package. The library provides salted password hashes and asynchronous hash/verify
  operations; select Argon2id explicitly rather than relying on an implicit algorithm
  default.
- Use at least OWASP's current baseline of 19 MiB memory, two iterations, and one lane,
  then verify the cost on the project's development/container target. Store the encoded
  Argon2id output, which contains the salt and parameters, rather than a separate
  plaintext password or manually managed salt.
- Check password length before hashing to bound work. The accepted API contract sets a
  12–128 character range without composition rules.

### JWT and revocable sessions

- Use `jose` for signing and verification. It supports the repository's ESM TypeScript
  runtime and avoids adding an application-specific token format.
- Issue a signed JWT with a fixed, explicitly allowed algorithm and validated `iss`,
  `aud`, `sub`, `jti`, `iat`, and `exp` claims. Use a high-entropy signing secret from
  the backend environment, never from frontend build variables. The session lifetime is
  one hour, as set in the accepted API contract.
- Persist a corresponding session row in PostgreSQL and check it on authenticated
  requests. The session identifier in the token maps to an active, unexpired database
  row; logout revokes that row and clears the cookie. This deliberately is not a
  stateless JWT design: immediate logout revocation and the project constitution both
  require server-side session state.
- Do not return JWTs in JSON or store them in browser local storage.

### Cookie and CSRF policy

- Use a host-only `__Host-session` cookie with `Secure`, `HttpOnly`, `SameSite=Lax`, and
  `Path=/`; omit `Domain`. Keep the JWT expiry and cookie max-age aligned. Clear it on
  logout with matching attributes and immediate expiry.
- Require the exact configured application `Origin` on state-changing authentication
  requests, reject cross-site `Sec-Fetch-Site` values when present, and retain
  `SameSite=Lax` as defense in depth. This fits the existing single HTTPS origin and
  avoids a separate token exchange for the current browser-only API.
- Validate the application's trusted origin through backend configuration; do not infer
  trust from an arbitrary incoming `Host` or `Origin` header.

### Request validation and generic authentication failures

- Use Nest's server-side validation pipeline and typed request DTOs so malformed input
  is rejected before account/session state changes. Agree exact payload and error shapes
  with the screen implementer before coding.
- Normalize email consistently (trim and lowercase) before lookup and persistence. Add
  a database uniqueness constraint and map a concurrent uniqueness conflict to HTTP 409.
- For login, use one public HTTP 401 message and response shape for unknown email,
  incorrect password, or an account without a local password credential. Verify a dummy
  Argon2id hash when no local credential exists so the code path does not immediately
  skip password verification; do not claim perfect timing equality, but avoid the
  obvious account-existence timing difference.

### Test integration with current repository

- Keep tests in the existing backend Vitest/Supertest integration suite and use the
  existing `TestDatabase` helper. Run the committed Prisma migration against that
  disposable PostgreSQL instance; never use the contributor's Compose database volume.
- Test HTTP status and JSON shape, normalized concurrent duplicates, password-hash
  verification, cookie attributes, token expiry/revocation, CSRF rejection, and absence
  of secrets in response bodies and logs.
- The repository's backend has no existing auth module, Prisma domain models, validation
  pipe, cookie parser, JWT package, or password-hashing package. Add only dependencies
  needed by this module; do not add another service or session store.

### Compatibility with planned OAuth 2.0 and OpenID Connect

- Keep `Account.id` as the stable application identity and separate the local password
  credential from the account. This allows a future external-login account to exist
  without a fabricated or shared password hash. Email is optional profile/contact data
  on the canonical account; the current local sign-up still requires a unique email.
- In a future module, identify an external login by the trusted provider issuer and its
  stable subject (`issuer`, `subject`), not by email. OAuth/OIDC identities link to the
  same account, and the existing application session service then issues the same
  first-party cookie. Never treat an OAuth provider's access token as the application's
  login session.
- OAuth 2.0 is an authorization framework; use OpenID Connect when a provider offers an
  identity layer. Use Authorization Code with PKCE and state for external providers. For
  OIDC, additionally validate nonce, issuer, audience, and ID-token signature. A
  non-OIDC provider such as a plain OAuth 2.0 integration needs a provider-specific,
  trusted profile lookup and stable provider user ID.
- Never auto-link accounts solely because emails match. Require an authenticated linking
  flow or a separately approved verification policy, especially because this module
  does not verify local sign-up email ownership. The future module must decide how to
  handle providers that omit email.
- Provider access/refresh tokens are separate credentials, not the application session;
  only store them if a later product need requires provider API access, and then protect
  them as secrets.
- These are compatibility constraints only: this module does not implement external
  identity rows, OAuth callbacks, provider configuration/secrets, or provider tokens.

## Alternatives considered

| Decision | Alternative | Reason not selected |
|---|---|---|
| Argon2id | bcrypt | The project constitution specifically mandates Argon2id; OWASP also recommends it for new password storage. |
| PostgreSQL-backed revocable sessions | Purely stateless JWT validation | A stateless token remains usable until expiry after logout and conflicts with the constitution's PostgreSQL-backed-session requirement. |
| JWT in an HttpOnly cookie | JWT in local storage or JSON response | Explicitly conflicts with the requested cookie-only browser session and increases token exposure to client-side script. |
| `jose` | Hand-written JWT parsing/signing | A maintained JOSE implementation handles cryptographic encoding and verification; custom token crypto is unnecessary. |
| Exact-origin and Fetch Metadata checks plus SameSite | SameSite attribute alone | Defense in depth is needed for cookie-authenticated state-changing requests; origin trust is configured rather than inferred from request host data. |
| Separate password credential and stable account identity | Required password hash as an account field | A confirmed external-login module may create accounts that have no local password. |
| Future external identity keyed by issuer and subject | Linking solely by email | Email may be absent, change, or be unverified; it is not a stable provider identifier. |
| Embedded PostgreSQL integration tests | Tests against the contributor's Compose database | Isolated test data avoids modifying or deleting local development data and exercises real database constraints. |

## References

- [Project Constitution](../../.specify/memory/constitution.md)
- [OWASP Password Storage Cheat Sheet](https://cheatsheetseries.owasp.org/cheatsheets/Password_Storage_Cheat_Sheet.html)
- [OWASP Session Management Cheat Sheet](https://cheatsheetseries.owasp.org/cheatsheets/Session_Management_Cheat_Sheet.html)
- [OWASP CSRF Prevention Cheat Sheet](https://cheatsheetseries.owasp.org/cheatsheets/Cross-Site_Request_Forgery_Prevention_Cheat_Sheet.html)
- [OWASP JWT Cheat Sheet](https://cheatsheetseries.owasp.org/cheatsheets/JSON_Web_Token_Cheat_Sheet.html)
- [RFC 7519: JSON Web Token](https://datatracker.ietf.org/doc/html/rfc7519)
- [node-argon2](https://github.com/ranisalt/node-argon2)
- [jose](https://github.com/panva/jose)
- [NestJS authentication and validation documentation](https://docs.nestjs.com/security/authentication)
- [OpenID Connect Core 1.0](https://openid.net/specs/openid-connect-core-1_0.html)
- [RFC 9700: OAuth 2.0 Security Best Current Practice](https://www.rfc-editor.org/rfc/rfc9700.html)
- [RFC 7636: Proof Key for Code Exchange (PKCE)](https://datatracker.ietf.org/doc/html/rfc7636)
