# Feature Specification: User Authentication

**Feature Branch**: `module/authentication`

**Branch Role**: This is the module integration branch, created from `main`. Task
branches are created from this branch and merged into it by pull request; the completed
module branch is then submitted to `main` by pull request.

**Created**: 2026-12-20

**Status**: Ready for task breakdown

**Input**: User description: "Let a user create an account and log in securely. Provide
sign-up, login, logout, and who-am-I endpoints; agree request and response formats with
the screen implementer before coding; store salted password hashes; keep a limited-life
JWT in a secure HttpOnly SameSite cookie; clear it on logout; return 400 for invalid
input, 409 for duplicate accounts, and 401 for incorrect login; do not reveal whether an
email exists; cover the cases with integration tests."

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Create an Account (Priority: P1)

As a new user, I can create an account with valid credentials so I can use the platform.

**Why this priority**: Account creation is the entry point to authenticated use.

**Independent Test**: Submit valid account details and verify that the account is
created, its password is not stored in recoverable form, and the response exposes no
credential material.

**Acceptance Scenarios**:

1. **Given** valid, unused account details, **When** the user signs up, **Then** the
   account is created and a safe account representation is returned.
2. **Given** missing or malformed account details, **When** the user signs up,
   **Then** the request is rejected with HTTP 400 and no account is created.
3. **Given** an account already exists for the submitted email, **When** the user signs
   up again, **Then** the request is rejected with HTTP 409 and no duplicate account is
   created.

### User Story 2 - Log In and Identify the Current User (Priority: P1)

As a registered user, I can log in and confirm which account is authenticated so that
the application can provide a personalized experience.

**Why this priority**: Login and identity lookup are necessary for the application to
recognize an account across requests.

**Independent Test**: Log in with valid credentials, verify the authentication cookie
and current-user response, then try unknown-email and wrong-password cases and compare
their public error responses.

**Acceptance Scenarios**:

1. **Given** a registered account and correct credentials, **When** the user logs in,
   **Then** the user receives a limited-lifetime JWT in a Secure, HttpOnly, SameSite
   cookie and can retrieve their safe account identity.
2. **Given** an unknown email or an incorrect password, **When** the user logs in,
   **Then** the request is rejected with HTTP 401 and the same public error message and
   response shape are used for both cases.
3. **Given** no valid authenticated session, **When** the user requests their identity,
   **Then** the request is rejected with HTTP 401.
4. **Given** a valid authenticated session, **When** the user requests their identity,
   **Then** only safe account information is returned, never password or token material.

### User Story 3 - Log Out (Priority: P2)

As an authenticated user, I can log out so that the current browser session can no
longer access protected account information.

**Why this priority**: Users need a reliable way to end authenticated access, especially
on shared devices.

**Independent Test**: Log in, log out, verify that the cookie is cleared and the former
session can no longer retrieve the current user's identity.

**Acceptance Scenarios**:

1. **Given** a valid authenticated session, **When** the user logs out, **Then** the
   session is invalidated and the authentication cookie is cleared using matching
   cookie attributes.
2. **Given** a logged-out or expired session, **When** the user requests their identity,
   **Then** the request is rejected with HTTP 401.

### Edge Cases

- Two concurrent sign-up requests use the same email; at most one account is created.
- Email casing or surrounding whitespace must not allow duplicate accounts.
- An expired, malformed, tampered, or revoked JWT is not accepted.
- A failed login must not reveal whether the submitted email is registered.
- An account with no local password credential must receive the same generic login
  failure as an unknown email or incorrect password.
- Logout is repeated or called without a valid session; the endpoint still clears the
  browser cookie without restoring access.
- Cookie-based state-changing requests are protected against cross-site request
  forgery.
- Passwords and authentication tokens never appear in responses, logs, or test output.

## Testing and Verification Requirements *(mandatory)*

- Integration-test sign-up with valid input and verify the created account and safe
  response; verify the stored password is a salted Argon2id hash and cannot be returned
  by public account operations.
- Integration-test malformed and missing sign-up/login fields, asserting HTTP 400 and no
  unintended account or session changes.
- Integration-test duplicate sign-up, including concurrent requests and normalized
  email variants, asserting one account and HTTP 409 for duplicates.
- Integration-test successful login, cookie attributes, limited expiry, and current-user
  lookup; verify the identity response contains no credential or token.
- Integration-test unknown-email and wrong-password login, asserting HTTP 401 with
  indistinguishable public message and response shape; also cover an account without a
  local password credential.
- Integration-test unauthenticated, expired, malformed, tampered, and revoked-session
  identity requests, asserting HTTP 401.
- Integration-test logout, cookie clearing with matching attributes, session
  invalidation, and repeated logout behavior.
- Verify cross-site requests cannot use the authentication cookie to perform
  state-changing operations.
- Confirm request and response payload shapes, field validation, and error formats are
  reviewed and agreed with the screen implementer before implementation begins; carry
  the agreed contract into the API documentation and tests.
- Run the applicable backend integration tests and project typecheck, lint, and unit
  tests before the module is reviewed.

## Requirements *(mandatory)*

### Functional Requirements

- **FR-001**: The service MUST provide sign-up, login, logout, and current-user identity
  operations.
- **FR-002**: Sign-up MUST accept valid account details, create one account per
  normalized email address, and return a safe account representation.
- **FR-003**: The service MUST validate sign-up and login input independently of client
  validation and return HTTP 400 for missing, malformed, or invalid input.
- **FR-004**: A sign-up attempt for an existing normalized email MUST return HTTP 409
  without creating another account, including when duplicate attempts are concurrent.
- **FR-005**: Passwords MUST be stored only as salted Argon2id hashes, consistent with
  the project security constitution; plaintext passwords MUST never be stored or logged.
- **FR-006**: Successful login MUST issue a JWT with a limited lifetime in a cookie
  marked HttpOnly, Secure, and SameSite.
- **FR-007**: Unknown-email, incorrect-password, and no-local-password-credential login
  attempts MUST return HTTP 401 with indistinguishable public messages and response
  shapes.
- **FR-008**: The current-user operation MUST return safe identity information only for
  an authenticated, valid session; absent, invalid, expired, or revoked sessions MUST
  return HTTP 401.
- **FR-009**: Logout MUST clear the authentication cookie and invalidate the associated
  session so that the same token cannot be used afterward.
- **FR-010**: Cookie-based authentication MUST be protected against cross-site request
  forgery and MUST follow the project's HTTPS and session security requirements.
- **FR-011**: Request and response formats, including success and error payloads, MUST
  be agreed with the screen implementer and recorded before implementation begins.
- **FR-012**: Integration tests MUST cover all four operations, validation failures,
  duplicate accounts, all wrong-login variants, cookie/session behavior, and logout.

### Key Entities

- **Account**: A provider-neutral, stable user identity with an optional normalized
  email address. The current email/password sign-up requires a unique email.
- **Password credential**: The current local sign-in method, associated with one account
  and represented only by a salted Argon2id hash that is never exposed.
- **Authentication session**: A limited-lifetime, provider-neutral authenticated
  session associated with one account; it can expire or be revoked by logout.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-001**: All four operations—sign-up, login, logout, and current-user identity—pass
  their defined integration scenarios.
- **SC-002**: Every invalid-input scenario returns HTTP 400, every duplicate-account
  scenario returns HTTP 409, and all wrong-login variants return HTTP 401.
- **SC-003**: Unknown-email and wrong-password attempts have identical public error
  messages and response shapes in every integration test; an account without a local
  password credential receives the same response.
- **SC-004**: 100% of authentication integration tests confirm that password and token
  material is absent from public response bodies.
- **SC-005**: After logout, the previously issued session cannot access the current-user
  operation, and the browser receives a cleared authentication cookie.
- **SC-006**: The screen implementer approves the documented request/response contract
  before implementation starts.

## Assumptions

- Email and password are the sign-up and login credentials in this feature; OAuth 2.0,
  OpenID Connect, external identity linking, and account recovery are future features.
- Sign-up does not implicitly log the user in; login is a separate operation.
- Email comparison is case-insensitive and ignores surrounding whitespace.
- The internal account identifier is stable and independent of email and authentication
  method. The data model leaves room for accounts with no local password credential and,
  in a future module, optional email when a provider does not supply one.
- The authentication cookie is intended for the project's same-origin web client, and
  the application session is independent of the credential used to create it.
- The JWT lifetime and SameSite policy are documented in the accepted API contract;
  PostgreSQL-backed session revocation satisfies the constitution's session requirement.
- API field names, payload shapes, and exact validation limits remain subject to
  agreement with the screen implementer before coding.
