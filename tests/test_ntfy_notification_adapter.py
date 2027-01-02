"""Unit tests for the ntfy adapter; all network behavior is mocked."""
from __future__ import annotations

import unittest
from urllib.error import HTTPError

from scripts.ntfy_notification_adapter import (
    NotificationError,
    _NoRedirectHandler,
    publish_notification,
    validate_notification,
)


def event():
    return {
        "schema_version": "vaixlns.ntfy.notification.v1",
        "event_id": "ci:run-001",
        "event_type": "ci_status",
        "topic": "vaixlns-ci",
        "title": "CI completed",
        "message": "The verification workflow completed.",
        "priority": 3,
        "tags": ["white_check_mark", "ci"],
    }


def policy():
    return {
        "decision": "ALLOW",
        "capability": "notification.publish",
        "event_id": "ci:run-001",
        "topic": "vaixlns-ci",
        "policy_revision": "policy-v1",
        "approval_ref": "approval-001",
    }


def env():
    return {
        "VAIXLNS_NTFY_BASE_URL": "https://notify.example.invalid",
        "VAIXLNS_NTFY_TOKEN": "test-token-value-long-enough",
        "VAIXLNS_NTFY_ALLOWED_TOPICS": "vaixlns-ci,vaixlns-security",
    }


class FakeResponse:
    def __init__(self, status=200):
        self.status = status

    def __enter__(self):
        return self

    def __exit__(self, *args):
        return False

    def getcode(self):
        return self.status

    def read(self, size=-1):
        return b"ok"


class FakeOpener:
    def __init__(self, status=200):
        self.status = status
        self.request = None
        self.timeout = None

    def open(self, request, timeout):
        self.request = request
        self.timeout = timeout
        return FakeResponse(self.status)


class NotificationValidationTests(unittest.TestCase):
    def test_valid_event_passes_validation(self):
        self.assertEqual(validate_notification(event()), [])

    def test_unknown_event_type_is_rejected(self):
        value = event()
        value["event_type"] = "execute_command"
        self.assertIn("UNSUPPORTED_EVENT_TYPE", validate_notification(value))

    def test_unhashable_event_type_is_rejected_without_crashing(self):
        value = event()
        value["event_type"] = ["ci_status"]
        self.assertIn("UNSUPPORTED_EVENT_TYPE", validate_notification(value))

    def test_unhashable_tags_are_rejected_without_crashing(self):
        value = event()
        value["tags"] = [{"tag": "ci"}]
        self.assertIn("INVALID_TAGS", validate_notification(value))

    def test_unexpected_fields_are_rejected(self):
        value = event()
        value["execute"] = True
        self.assertIn("UNEXPECTED_FIELDS", validate_notification(value))

    def test_invalid_priority_is_rejected(self):
        value = event()
        value["priority"] = True
        self.assertIn("INVALID_PRIORITY", validate_notification(value))

    def test_control_characters_in_title_are_rejected(self):
        value = event()
        value["title"] = "safe\r\nAuthorization: leaked"
        self.assertIn("INVALID_TITLE", validate_notification(value))

    def test_oversized_message_is_rejected(self):
        value = event()
        value["message"] = "x" * 4097
        self.assertIn("MESSAGE_TOO_LARGE", validate_notification(value))

    def test_duplicate_tags_are_rejected(self):
        value = event()
        value["tags"] = ["ci", "ci"]
        self.assertIn("INVALID_TAGS", validate_notification(value))


class PolicyGateTests(unittest.TestCase):
    def test_missing_policy_decision_blocks_before_network(self):
        opener = FakeOpener()
        with self.assertRaisesRegex(NotificationError, "POLICY_DECISION_REQUIRED"):
            publish_notification(event(), None, environ=env(), opener_factory=lambda *args: opener)
        self.assertIsNone(opener.request)

    def test_denied_policy_blocks_before_network(self):
        opener = FakeOpener()
        denied = dict(policy(), decision="DENY")
        with self.assertRaisesRegex(NotificationError, "POLICY_DENIED"):
            publish_notification(event(), denied, environ=env(), opener_factory=lambda *args: opener)
        self.assertIsNone(opener.request)

    def test_mismatched_event_id_blocks(self):
        with self.assertRaisesRegex(NotificationError, "POLICY_EVENT_ID_MISMATCH"):
            publish_notification(event(), dict(policy(), event_id="other"), environ=env())

    def test_mismatched_topic_blocks(self):
        with self.assertRaisesRegex(NotificationError, "POLICY_TOPIC_MISMATCH"):
            publish_notification(event(), dict(policy(), topic="other"), environ=env())

    def test_unallowlisted_topic_blocks_before_network(self):
        opener = FakeOpener()
        with self.assertRaisesRegex(NotificationError, "NTFY_TOPIC_NOT_ALLOWLISTED"):
            publish_notification(event(), policy(), environ=dict(env(), VAIXLNS_NTFY_ALLOWED_TOPICS="other"), opener_factory=lambda *args: opener)
        self.assertIsNone(opener.request)


class EndpointSafetyTests(unittest.TestCase):
    def test_missing_endpoint_blocks(self):
        with self.assertRaisesRegex(NotificationError, "VAIXLNS_NTFY_BASE_URL_REQUIRED"):
            publish_notification(event(), policy(), environ={})

    def test_public_http_endpoint_is_rejected(self):
        values = dict(env(), VAIXLNS_NTFY_BASE_URL="http://notify.example.invalid")
        with self.assertRaisesRegex(NotificationError, "HTTPS_REQUIRED"):
            publish_notification(event(), policy(), environ=values)

    def test_loopback_http_requires_explicit_test_opt_in(self):
        values = dict(env(), VAIXLNS_NTFY_BASE_URL="http://127.0.0.1:2586")
        with self.assertRaisesRegex(NotificationError, "HTTPS_REQUIRED"):
            publish_notification(event(), policy(), environ=values)
        values["VAIXLNS_NTFY_ALLOW_INSECURE_LOOPBACK"] = "true"
        opener = FakeOpener()
        result = publish_notification(event(), policy(), environ=values, opener_factory=lambda *args: opener)
        self.assertEqual(result["status"], "ACCEPTED_BY_NTFY")

    def test_redirect_handler_rejects_redirects(self):
        handler = _NoRedirectHandler()
        self.assertIsNone(handler.redirect_request(None, None, 302, "Found", {}, "https://other.invalid/"))

    def test_non_2xx_response_is_rejected(self):
        with self.assertRaisesRegex(NotificationError, "NTFY_UNEXPECTED_HTTP_STATUS"):
            publish_notification(event(), policy(), environ=env(), opener_factory=lambda *args: FakeOpener(503))


class PublishBehaviorTests(unittest.TestCase):
    def test_success_sends_expected_headers_and_returns_ack_only(self):
        opener = FakeOpener()
        result = publish_notification(event(), policy(), environ=env(), opener_factory=lambda *args: opener)
        self.assertEqual(result["status"], "ACCEPTED_BY_NTFY")
        self.assertFalse(result["delivered_to_device"])
        self.assertFalse(result["authority_granted"])
        self.assertFalse(result["task_executed"])
        self.assertFalse(result["canonical_write_performed"])
        self.assertEqual(opener.request.get_method(), "POST")
        self.assertEqual(opener.request.get_header("Authorization"), "Bearer test-token-value-long-enough")
        self.assertEqual(opener.request.get_header("Title"), "CI completed")
        self.assertEqual(opener.request.get_header("Priority"), "3")
        self.assertEqual(opener.timeout, 5)
        self.assertNotIn("test-token-value-long-enough", str(result))

    def test_http_error_does_not_expose_response_body(self):
        class ErrorOpener:
            def open(self, request, timeout):
                raise HTTPError(request.full_url, 401, "Unauthorized", {}, None)
        with self.assertRaisesRegex(NotificationError, "NTFY_HTTP_ERROR:401") as caught:
            publish_notification(event(), policy(), environ=env(), opener_factory=lambda *args: ErrorOpener())
        self.assertNotIn("test-token-value-long-enough", str(caught.exception))


if __name__ == "__main__":
    unittest.main()
