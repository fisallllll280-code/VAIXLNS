#!/usr/bin/env bash
set -Eeuo pipefail
REPOSITORY="fisallllll280-code/VAIXLNS"
WORKFLOW="federated-repository-execution.yml"

command -v gh >/dev/null 2>&1 || {
  echo "GitHub CLI (gh) is required: https://cli.github.com/" >&2
  exit 1
}
gh auth status --hostname github.com
gh workflow view "$WORKFLOW" --repo "$REPOSITORY" >/dev/null || {
  echo "Workflow is not available on the default branch. Review and merge the federated execution PR first." >&2
  exit 1
}
gh workflow run "$WORKFLOW" --repo "$REPOSITORY" --ref main
sleep 3
gh run list --repo "$REPOSITORY" --workflow "$WORKFLOW" --limit 5
