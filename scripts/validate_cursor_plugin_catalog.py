#!/usr/bin/env python3
"""Validate a local Cursor marketplace manifest and emit a metadata-only shortlist.

No network access, plugin installation, code execution, or account connection.
"""
from __future__ import annotations

import argparse
import json
import re
import sys
from typing import Any

NAME_RE = re.compile(r"^[a-z0-9][a-z0-9-]{0,63}$")
DEFAULT_CANDIDATES = (
    "cursor-team-kit",
    "thermos",
    "agent-compatibility",
    "cli-for-agent",
    "pr-review-canvas",
    "docs-canvas",
    "cursor-sdk",
    "orchestrate",
    "advisor",
    "create-plugin",
    "ralph-loop",
    "continual-learning",
    "pstack",
    "dyl-stack",
)


class CatalogValidationError(ValueError):
    pass


def _safe_source_path(value: Any) -> bool:
    if not isinstance(value, str) or not value or "\\" in value or ":" in value:
        return False
    if value.startswith("/") or value.endswith("/") or "//" in value:
        return False
    if any(ord(char) < 32 or ord(char) == 127 for char in value):
        return False
    return all(part not in {"", ".", ".."} for part in value.split("/"))


def validate_marketplace(document: Any) -> list[dict[str, Any]]:
    if not isinstance(document, dict):
        raise CatalogValidationError("MARKETPLACE_MUST_BE_OBJECT")
    if not isinstance(document.get("name"), str) or not document["name"].strip():
        raise CatalogValidationError("MARKETPLACE_NAME_REQUIRED")
    owner = document.get("owner")
    if not isinstance(owner, dict) or not isinstance(owner.get("name"), str) or not owner["name"].strip():
        raise CatalogValidationError("MARKETPLACE_OWNER_REQUIRED")
    plugins = document.get("plugins")
    if not isinstance(plugins, list) or not plugins:
        raise CatalogValidationError("MARKETPLACE_PLUGINS_REQUIRED")

    seen: set[str] = set()
    normalized: list[dict[str, Any]] = []
    for index, entry in enumerate(plugins):
        if not isinstance(entry, dict):
            raise CatalogValidationError(f"PLUGIN_ENTRY_NOT_OBJECT:{index}")
        name = entry.get("name")
        source = entry.get("source")
        description = entry.get("description", "")
        if not isinstance(name, str) or not NAME_RE.fullmatch(name):
            raise CatalogValidationError(f"INVALID_PLUGIN_NAME:{index}")
        if name in seen:
            raise CatalogValidationError(f"DUPLICATE_PLUGIN_NAME:{name}")
        seen.add(name)
        if not _safe_source_path(source):
            raise CatalogValidationError(f"UNSAFE_PLUGIN_SOURCE:{name}")
        if not isinstance(description, str):
            raise CatalogValidationError(f"INVALID_PLUGIN_DESCRIPTION:{name}")
        versions = entry.get("minClientVersions", {})
        if not isinstance(versions, dict):
            raise CatalogValidationError(f"INVALID_CLIENT_VERSION_MAP:{name}")
        cursor_version = versions.get("cursor")
        if cursor_version is not None and not isinstance(cursor_version, str):
            raise CatalogValidationError(f"INVALID_CURSOR_MINIMUM_VERSION:{name}")
        normalized.append({
            "name": name,
            "source": source,
            "description": description,
            "cursor_minimum_version": cursor_version,
        })
    return normalized


def build_shortlist(document: Any, candidate_names: tuple[str, ...] = DEFAULT_CANDIDATES) -> dict[str, Any]:
    plugins = validate_marketplace(document)
    by_name = {item["name"]: item for item in plugins}
    if len(set(candidate_names)) != len(candidate_names):
        raise CatalogValidationError("DUPLICATE_CANDIDATE_NAME")
    missing = sorted(set(candidate_names) - set(by_name))
    if missing:
        raise CatalogValidationError("CANDIDATE_NOT_FOUND:" + ",".join(missing))

    unsupported = sum(item["cursor_minimum_version"] == "never" for item in plugins)
    candidates = []
    for name in candidate_names:
        item = by_name[name]
        if item["cursor_minimum_version"] == "never":
            raise CatalogValidationError("CANDIDATE_UNSUPPORTED_BY_CURSOR:" + name)
        candidates.append({
            "name": item["name"],
            "source": item["source"],
            "description": item["description"],
            "cursor_minimum_version": item["cursor_minimum_version"],
            "status": "DISCOVERED_REQUIRES_REVIEW",
            "installed": False,
            "connected": False,
            "execution_allowed": False,
        })
    return {
        "schema_version": "1.0.0",
        "catalog": document["name"],
        "owner": document["owner"]["name"],
        "observed_plugin_count": len(plugins),
        "cursor_explicitly_unsupported_count": unsupported,
        "integration_mode": "METADATA_ONLY",
        "installation_allowed": False,
        "account_connection_allowed": False,
        "candidates": candidates,
    }


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--input", required=True, help="Path to a locally obtained marketplace JSON file")
    args = parser.parse_args()
    try:
        with open(args.input, "r", encoding="utf-8") as handle:
            document = json.load(handle)
        result = build_shortlist(document)
    except (OSError, json.JSONDecodeError, CatalogValidationError) as exc:
        print(f"catalog validation failed: {exc}", file=sys.stderr)
        return 2
    json.dump(result, sys.stdout, ensure_ascii=False, indent=2)
    sys.stdout.write("\n")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
