# Health Endpoint Contract

The health endpoints are available only through the HTTPS application origin under
`/api/health`. They reveal status only; they must not return environment values,
database URLs, credentials, stack traces, or internal hostnames.

## `GET /api/health/live`

Reports whether the backend process is running. It does not depend on database health.

- `200 OK`

```json
{
  "status": "ok"
}
```

## `GET /api/health/ready`

Reports whether the backend can serve requests. Readiness requires a working database
connection and successful completion of the startup migration step.

- `200 OK` when ready
- `503 Service Unavailable` when a required dependency is unavailable

Ready response:

```json
{
  "status": "ok"
}
```

Unavailable response:

```json
{
  "status": "unavailable"
}
```

The response body is intentionally generic. Internal diagnostics belong in
server-side logs and must not include secret values.
