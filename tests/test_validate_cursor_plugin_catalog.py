import unittest

from scripts.validate_cursor_plugin_catalog import (
    CatalogValidationError,
    build_shortlist,
    validate_marketplace,
)


def marketplace():
    names = [
        "cursor-team-kit", "thermos", "agent-compatibility", "cli-for-agent",
        "pr-review-canvas", "docs-canvas", "cursor-sdk", "orchestrate",
        "advisor", "create-plugin", "ralph-loop", "continual-learning",
        "pstack", "dyl-stack",
    ]
    return {
        "name": "cursor-plugins",
        "owner": {"name": "Cursor"},
        "plugins": [
            {"name": name, "source": name, "description": "Example plugin"}
            for name in names
        ] + [
            {"name": "unsupported", "source": "third_party/unsupported",
             "description": "Not available in Cursor",
             "minClientVersions": {"cursor": "never"}}
        ],
    }


class MarketplaceValidationTests(unittest.TestCase):
    def test_valid_marketplace_is_accepted(self):
        self.assertEqual(len(validate_marketplace(marketplace())), 15)

    def test_non_object_is_rejected(self):
        with self.assertRaisesRegex(CatalogValidationError, "MARKETPLACE_MUST_BE_OBJECT"):
            validate_marketplace([])

    def test_duplicate_names_are_rejected(self):
        value = marketplace()
        value["plugins"].append(dict(value["plugins"][0]))
        with self.assertRaisesRegex(CatalogValidationError, "DUPLICATE_PLUGIN_NAME"):
            validate_marketplace(value)

    def test_path_traversal_is_rejected(self):
        value = marketplace()
        value["plugins"][0]["source"] = "../outside"
        with self.assertRaisesRegex(CatalogValidationError, "UNSAFE_PLUGIN_SOURCE"):
            validate_marketplace(value)

    def test_absolute_path_is_rejected(self):
        value = marketplace()
        value["plugins"][0]["source"] = "/tmp/plugin"
        with self.assertRaisesRegex(CatalogValidationError, "UNSAFE_PLUGIN_SOURCE"):
            validate_marketplace(value)

    def test_dot_segment_is_rejected(self):
        value = marketplace()
        value["plugins"][0]["source"] = "third_party/./plugin"
        with self.assertRaisesRegex(CatalogValidationError, "UNSAFE_PLUGIN_SOURCE"):
            validate_marketplace(value)

    def test_windows_drive_path_is_rejected(self):
        value = marketplace()
        value["plugins"][0]["source"] = "C:/plugins/example"
        with self.assertRaisesRegex(CatalogValidationError, "UNSAFE_PLUGIN_SOURCE"):
            validate_marketplace(value)

    def test_non_string_description_is_rejected(self):
        value = marketplace()
        value["plugins"][0]["description"] = ["unexpected"]
        with self.assertRaisesRegex(CatalogValidationError, "INVALID_PLUGIN_DESCRIPTION"):
            validate_marketplace(value)


class ShortlistTests(unittest.TestCase):
    def test_shortlist_is_metadata_only(self):
        result = build_shortlist(marketplace())
        self.assertEqual(result["observed_plugin_count"], 15)
        self.assertFalse(result["installation_allowed"])
        self.assertFalse(result["account_connection_allowed"])
        self.assertTrue(all(not item["installed"] for item in result["candidates"]))
        self.assertTrue(all(not item["connected"] for item in result["candidates"]))
        self.assertTrue(all(not item["execution_allowed"] for item in result["candidates"]))

    def test_missing_candidate_is_rejected(self):
        with self.assertRaisesRegex(CatalogValidationError, "CANDIDATE_NOT_FOUND"):
            build_shortlist(marketplace(), ("missing-plugin",))

    def test_cursor_unsupported_candidate_is_rejected(self):
        value = marketplace()
        value["plugins"].append({
            "name": "cursor-never", "source": "cursor-never",
            "description": "unsupported", "minClientVersions": {"cursor": "never"}
        })
        with self.assertRaisesRegex(CatalogValidationError, "CANDIDATE_UNSUPPORTED_BY_CURSOR"):
            build_shortlist(value, ("cursor-never",))

    def test_duplicate_candidates_are_rejected(self):
        with self.assertRaisesRegex(CatalogValidationError, "DUPLICATE_CANDIDATE_NAME"):
            build_shortlist(marketplace(), ("thermos", "thermos"))


if __name__ == "__main__":
    unittest.main()
