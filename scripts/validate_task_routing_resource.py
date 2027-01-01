#!/usr/bin/env python3
"""Ensure the SwiftPM-bundled task catalog matches the single source of truth."""
from __future__ import annotations

import json
from pathlib import Path
import sys

ROOT = Path(__file__).resolve().parents[1]
SOURCE = ROOT / "registry" / "repository-task-routing.v1.json"
BUNDLED = (
    ROOT
    / "apps"
    / "apple-macos-pilot"
    / "Sources"
    / "VAIXLNSControlCenter"
    / "Resources"
    / "repository-task-routing.v1.json"
)


def main() -> int:
    if not SOURCE.is_file() or not BUNDLED.is_file():
        print("TASK_ROUTING_RESOURCE_MISSING", file=sys.stderr)
        return 1

    source_bytes = SOURCE.read_bytes()
    bundled_bytes = BUNDLED.read_bytes()

    # Validate both as JSON before comparing bytes, so parse failures are explicit.
    source = json.loads(source_bytes)
    bundled = json.loads(bundled_bytes)
    if source.get("schema") != "VAIXLNS.RepositoryTaskRouting.v1":
        print("TASK_ROUTING_SCHEMA_INVALID", file=sys.stderr)
        return 1
    if source_bytes != bundled_bytes or source != bundled:
        print("TASK_ROUTING_RESOURCE_DRIFT", file=sys.stderr)
        return 1

    print("TASK_ROUTING_RESOURCE_MATCH")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
