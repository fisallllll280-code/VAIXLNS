# VAIXLNS ntfy Notification Gateway v1

**State:** EXPERIMENTAL / NOT_CONNECTED / NOT_CANONICAL  
**Owner:** VAIXLNS  
**Implementation branch:** `feat/ntfy-notification-gateway-001`  
**Task contract:** `.claude/contracts/VAIXLNS-NTFY-NOTIFICATION-001.json`

## 1. Purpose and boundary

This adapter provides an outbound notification transport from an already-authorized VAIXLNS event to an explicitly configured ntfy server. ntfy is a transport, not an orchestrator, policy engine, task runner, verifier, or authority.

The initial scope is deliberately narrow:
- Publish a short text notification to one allowlisted topic.
- Use the ntfy HTTP publish endpoint with HTTPS and Bearer authentication.
- Carry only event ID, event category, title, message, priority, and tags.
- Return an acknowledgement that means only **accepted by the ntfy server**.

Out of scope: subscriptions, inbound commands, file attachments, automatic retries, task execution, approval decisions, canonical writes, device-delivery guarantees, and production deployment.

## 2. Flow

```text
VAIXLNS Event
    |
    v
Existing Policy Engine
    |  ALLOW: notification.publish
    |  binds event_id + topic + policy_revision + approval_ref
    v
Notification Adapter
    |  HTTPS + Bearer token + topic allowlist
    v
ntfy HTTP Publish API
    |
    v
Phone / Desktop / Browser clients (managed by ntfy)
```

The adapter does not subscribe to events or start itself at import time. A caller must explicitly invoke the publish function after its own policy evaluation. The policy decision passed to the adapter is a binding/reference, not a substitute for the authoritative policy engine.

## 3. Configuration

Required configuration is supplied by the deployment's secret/configuration manager; never commit values to this repository.

| Variable | Purpose |
|---|---|
| `VAIXLNS_NTFY_BASE_URL` | HTTPS base URL of the chosen ntfy server; no credentials, query, or fragment |
| `VAIXLNS_NTFY_TOKEN` | Dedicated ntfy access token with only the required publish access |
| `VAIXLNS_NTFY_ALLOWED_TOPICS` | Comma-separated exact topic allowlist |

HTTP is rejected except for loopback-only tests when `VAIXLNS_NTFY_ALLOW_INSECURE_LOOPBACK=true`. Do not configure the public `ntfy.sh` instance as a destination for confidential or personal content. Public topics can be readable by anyone who knows the topic name. Prefer a private, access-controlled, self-hosted ntfy endpoint with HTTPS for real use.

No endpoint, token, or topic is configured by default. The registry therefore remains `NOT_CONFIGURED`.

## 4. Event and policy contract

The machine-readable envelope is `schemas/ntfy-notification-envelope.v1.schema.json`.

Supported event categories:
- `ci_status`
- `security_alert`
- `approval_required`
- `task_status`
- `system_health`

The policy decision must be `ALLOW`, capability `notification.publish`, and must match the event ID and topic exactly. It must include a policy revision and approval reference. Missing, denied, stale-at-caller, or mismatched policy evidence must block the send.

The topic must be in the configured exact allowlist. The adapter rejects redirects so an Authorization header cannot be forwarded to a different host. It does not log message bodies, access tokens, or response bodies.

## 5. Failure and delivery semantics

- Network calls occur only inside the explicit publish function.
- Unit tests use mocks and do not contact an ntfy server.
- The adapter does not retry. A caller may retry only under its own durable event-ledger and deduplication policy; ntfy acceptance is not proof of exactly-once delivery.
- A 2xx response yields `ACCEPTED_BY_NTFY`, not `DELIVERED_TO_DEVICE`.
- A timeout, non-2xx response, redirect, invalid event, missing secret, or policy failure returns a blocked/error result.
- No content is sent if configuration or policy validation fails.

## 6. Verification

From the repository root:

```bash
python -m unittest tests.test_ntfy_notification_adapter -v
python -m json.tool schemas/ntfy-notification-envelope.v1.schema.json
python -m json.tool registry/ntfy_notification_provider.v1.json
```

These commands are acceptance commands, not claims that tests have already run. GitHub Actions and independent review must provide actual evidence before this integration can be called tested or verified.

## 7. Status and promotion gates

| Capability | State |
|---|---|
| Provider identity and official HTTP API reference | OBSERVED |
| Contract, schema, registry, adapter, tests | PROPOSED ON FEATURE BRANCH |
| Unit tests | NOT RUN |
| Live ntfy connection | NOT CONFIGURED |
| Phone/browser delivery | NOT TESTED |
| Independent security review | NOT RUN |
| Canonical admission | NOT ADMITTED |
| Production readiness | NOT PROVEN |

Promotion requires passing tests, review of the exact diff, confirmation of a private HTTPS endpoint and least-privilege token configuration by an authorized operator, a controlled non-sensitive smoke test, and independent verification. No merge, deployment, or real notification is authorized by this document.

## 8. Upstream references

- ntfy source: https://github.com/binwiederhier/ntfy
- ntfy publishing API and authentication: https://docs.ntfy.sh/publish/
- ntfy server configuration and access control: https://docs.ntfy.sh/config/
- ntfy installation and self-hosting: https://docs.ntfy.sh/install/

This integration uses the documented HTTP API and does not copy or vendor ntfy code. The upstream repository is dual-licensed; review the applicable license before any future code reuse.
