#!/usr/bin/env python3
"""Fail-closed outbound ntfy adapter for VAIXLNS.

No network activity occurs at import time. The caller must explicitly invoke
publish_notification after its authoritative policy engine has approved the
specific event and topic. This module does not grant authority or execute tasks.
"""
from __future__ import annotations

import hashlib
import ipaddress
import json
import os
import re
from datetime import datetime, timezone
from typing import Any, Mapping
from urllib.error import HTTPError, URLError
from urllib.parse import urlsplit
from urllib.request import HTTPRedirectHandler, Request, build_opener

TOPIC_RE = re.compile(r"^[A-Za-z0-9_-]{1,64}$")
EVENT_ID_RE = re.compile(r"^[A-Za-z0-9._:-]{1,128}$")
TAG_RE = re.compile(r"^[A-Za-z0-9_-]{1,32}$")
EVENT_TYPES = {"ci_status", "security_alert", "approval_required", "task_status", "system_health"}
MAX_MESSAGE_BYTES = 4096
MAX_RESPONSE_BYTES = 1024
DEFAULT_TIMEOUT_SECONDS = 5


class NotificationError(ValueError):
    """Raised when configuration, policy, or transport validation fails."""


class _NoRedirectHandler(HTTPRedirectHandler):
    """Reject redirects to prevent credential forwarding to another host."""

    def redirect_request(self, req, fp, code, msg, headers, newurl):
        return None


def _env_value(name: str, environ: Mapping[str, str]) -> str:
    return str(environ.get(name, "")).strip()


def validate_notification(notification: Any) -> list[str]:
    if not isinstance(notification, dict):
        return ["NOTIFICATION_MUST_BE_OBJECT"]
    required = {"schema_version", "event_id", "event_type", "topic", "title", "message", "priority", "tags"}
    missing = sorted(required - set(notification))
    if missing:
        return ["MISSING_FIELDS:" + ",".join(missing)]
    errors: list[str] = []
    if set(notification) - required:
        errors.append("UNEXPECTED_FIELDS")
    if notification.get("schema_version") != "vaixlns.ntfy.notification.v1":
        errors.append("UNSUPPORTED_SCHEMA_VERSION")
    event_id = notification.get("event_id")
    if not isinstance(event_id, str) or not EVENT_ID_RE.fullmatch(event_id):
        errors.append("INVALID_EVENT_ID")
    event_type = notification.get("event_type")
    if not isinstance(event_type, str) or event_type not in EVENT_TYPES:
        errors.append("UNSUPPORTED_EVENT_TYPE")
    topic = notification.get("topic")
    if not isinstance(topic, str) or not TOPIC_RE.fullmatch(topic):
        errors.append("INVALID_TOPIC")
    title = notification.get("title")
    if (
        not isinstance(title, str)
        or not title.strip()
        or len(title) > 100
        or any(ord(ch) < 32 or ord(ch) == 127 for ch in title)
    ):
        errors.append("INVALID_TITLE")
    message = notification.get("message")
    if not isinstance(message, str) or not message.strip():
        errors.append("INVALID_MESSAGE")
    elif len(message.encode("utf-8")) > MAX_MESSAGE_BYTES:
        errors.append("MESSAGE_TOO_LARGE")
    priority = notification.get("priority")
    if isinstance(priority, bool) or not isinstance(priority, int) or not 1 <= priority <= 5:
        errors.append("INVALID_PRIORITY")
    tags = notification.get("tags")
    if not isinstance(tags, list) or len(tags) > 5:
        errors.append("INVALID_TAGS")
    elif any(not isinstance(tag, str) or not TAG_RE.fullmatch(tag) for tag in tags):
        errors.append("INVALID_TAGS")
    elif len(set(tags)) != len(tags):
        errors.append("INVALID_TAGS")
    return errors


def validate_policy_decision(notification: dict[str, Any], decision: Any) -> None:
    if not isinstance(decision, dict):
        raise NotificationError("POLICY_DECISION_REQUIRED")
    if decision.get("decision") != "ALLOW":
        raise NotificationError("POLICY_DENIED")
    if decision.get("capability") != "notification.publish":
        raise NotificationError("POLICY_CAPABILITY_MISMATCH")
    if decision.get("event_id") != notification.get("event_id"):
        raise NotificationError("POLICY_EVENT_ID_MISMATCH")
    if decision.get("topic") != notification.get("topic"):
        raise NotificationError("POLICY_TOPIC_MISMATCH")
    if not isinstance(decision.get("policy_revision"), str) or not decision["policy_revision"].strip():
        raise NotificationError("POLICY_REVISION_REQUIRED")
    if not isinstance(decision.get("approval_ref"), str) or not decision["approval_ref"].strip():
        raise NotificationError("APPROVAL_REFERENCE_REQUIRED")


def _configured_endpoint(environ: Mapping[str, str]) -> str:
    raw = _env_value("VAIXLNS_NTFY_BASE_URL", environ)
    if not raw:
        raise NotificationError("VAIXLNS_NTFY_BASE_URL_REQUIRED")
    try:
        parsed = urlsplit(raw)
        host = parsed.hostname
        _ = parsed.port
    except ValueError as exc:
        raise NotificationError("MALFORMED_NTFY_BASE_URL") from exc
    if parsed.scheme not in {"https", "http"} or not host:
        raise NotificationError("NTFY_ENDPOINT_MUST_BE_ABSOLUTE_HTTP_URL")
    if parsed.username or parsed.password or parsed.query or parsed.fragment:
        raise NotificationError("NTFY_ENDPOINT_MUST_NOT_CONTAIN_CREDENTIALS_QUERY_OR_FRAGMENT")
    if parsed.scheme != "https":
        loopback = host.lower() == "localhost"
        try:
            loopback = loopback or ipaddress.ip_address(host).is_loopback
        except ValueError:
            pass
        if not loopback or _env_value("VAIXLNS_NTFY_ALLOW_INSECURE_LOOPBACK", environ) != "true":
            raise NotificationError("HTTPS_REQUIRED_LOOPBACK_HTTP_TEST_ONLY")
    return raw.rstrip("/")


def _validate_allowlist(topic: str, environ: Mapping[str, str]) -> None:
    raw = _env_value("VAIXLNS_NTFY_ALLOWED_TOPICS", environ)
    allowed = {item.strip() for item in raw.split(",") if item.strip()}
    if not allowed:
        raise NotificationError("NTFY_TOPIC_ALLOWLIST_REQUIRED")
    if topic not in allowed:
        raise NotificationError("NTFY_TOPIC_NOT_ALLOWLISTED")


def publish_notification(
    notification: dict[str, Any],
    policy_decision: dict[str, Any],
    *,
    environ: Mapping[str, str] | None = None,
    timeout: float = DEFAULT_TIMEOUT_SECONDS,
    opener_factory=None,
) -> dict[str, Any]:
    """Publish one explicitly approved event; never retries or confirms device delivery."""
    env = os.environ if environ is None else environ
    errors = validate_notification(notification)
    if errors:
        raise NotificationError("NOTIFICATION_INVALID:" + ";".join(errors))
    validate_policy_decision(notification, policy_decision)
    if timeout <= 0 or timeout > 30:
        raise NotificationError("TIMEOUT_OUT_OF_RANGE")

    endpoint = _configured_endpoint(env)
    _validate_allowlist(notification["topic"], env)
    token = _env_value("VAIXLNS_NTFY_TOKEN", env)
    if len(token) < 16 or any(ord(ch) <= 32 or ord(ch) == 127 for ch in token):
        raise NotificationError("NTFY_TOKEN_REQUIRED_OR_INVALID")

    body = notification["message"].encode("utf-8")
    headers = {
        "Authorization": "Bearer " + token,
        "Content-Type": "text/plain; charset=utf-8",
        "Title": notification["title"],
        "Priority": str(notification["priority"]),
        "User-Agent": "VAIXLNS-ntfy-Adapter/1.0",
    }
    if notification["tags"]:
        headers["Tags"] = ",".join(notification["tags"])
    url = endpoint + "/" + notification["topic"]
    request = Request(url, data=body, headers=headers, method="POST")
    opener = (opener_factory or build_opener)(_NoRedirectHandler)
    try:
        with opener.open(request, timeout=timeout) as response:
            status = response.getcode()
            response_body = response.read(MAX_RESPONSE_BYTES + 1)
    except HTTPError as exc:
        raise NotificationError("NTFY_HTTP_ERROR:" + str(exc.code)) from exc
    except (URLError, TimeoutError, OSError, ValueError) as exc:
        raise NotificationError("NTFY_TRANSPORT_ERROR:" + type(exc).__name__) from exc

    if len(response_body) > MAX_RESPONSE_BYTES:
        raise NotificationError("NTFY_RESPONSE_TOO_LARGE")
    if not isinstance(status, int) or not 200 <= status < 300:
        raise NotificationError("NTFY_UNEXPECTED_HTTP_STATUS")
    return {
        "event_id": notification["event_id"],
        "topic": notification["topic"],
        "status": "ACCEPTED_BY_NTFY",
        "http_status": status,
        "message_sha256": hashlib.sha256(body).hexdigest(),
        "accepted_at": datetime.now(timezone.utc).isoformat(),
        "delivered_to_device": False,
        "authority_granted": False,
        "task_executed": False,
        "canonical_write_performed": False,
    }


__all__ = [
    "NotificationError",
    "publish_notification",
    "validate_notification",
    "validate_policy_decision",
]
