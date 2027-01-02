# VAIXLNS × Cursor Official Plugin Marketplace

**State:** EXPERIMENTAL / METADATA-ONLY / NOT_INSTALLED / NOT_CONNECTED / NOT_CANONICAL  
**Branch:** `feat/cursor-plugin-catalog-001`  
**Contract:** `.claude/contracts/VAIXLNS-CURSOR-PLUGIN-CATALOG-001.json`

## 1. Verified source

The official public repository is [cursor/plugins](https://github.com/cursor/plugins). Its README identifies it as Cursor's official plugin marketplace; each plugin is a separate directory with a `.cursor-plugin/plugin.json` manifest. The marketplace manifest at `.cursor-plugin/marketplace.json` contained **648 entries** in the observed snapshot.

Observed upstream revision: `6806285baa693aa11896f68bdb9b1d12d54ff779` (2026-12-31). The marketplace README and manifest are MIT-licensed. These counts are snapshot facts, not a promise that every entry is installable, compatible, safe, or free of external account requirements.

The fetched manifest explicitly marks 9 entries with `minClientVersions.cursor = "never"`; one additional entry declares a Cursor minimum version of `3.13.0`. Never label a Cursor-unsupported entry as compatible.

## 2. Integration boundary

VAIXLNS imports marketplace metadata only. This integration does **not**:
- Install or execute Cursor plugins, skills, hooks, agents, MCP servers, shell commands, or packages.
- Connect Gmail, Salesforce, Google Drive, GitHub, or any other external account.
- Create, store, or request credentials.
- Read personal messages, contacts, files, financial data, health data, or other account content.
- Grant repository write access, approve PRs, merge, deploy, or execute autonomous tasks.

The registry is a source catalogue and candidate index, not a runtime plugin manager. Each candidate is `DISCOVERED_REQUIRES_REVIEW`. No candidate is enabled by this change.

## 3. Selected engineering candidates

The registry includes a focused shortlist of engineering-oriented plugins: Cursor Team Kit, Thermos, Agent Compatibility, CLI for Agents, PR Review Canvas, Docs Canvas, Cursor SDK, Orchestrate, Advisor, Create Plugin, Ralph Loop, Continual Learning, pstack, and dyl-stack.

This shortlist is not a security endorsement. Review every file, command, hook, skill, network endpoint, permission, and dependency before any future installation. In particular:
- Agent orchestration remains advisory and policy-gated; workers do not acquire execution authority.
- Review tools cannot merge or approve their own work.
- Memory tools cannot ingest private transcripts or write durable memory without explicit approval.
- Local commands and packages must be pinned and reviewed before execution.

## 4. External integrations observed

### GitHub

The official GitHub plugin declares an HTTP MCP endpoint at `https://api.githubcopilot.com/mcp/` and requires `GITHUB_PERSONAL_ACCESS_TOKEN`. This is a separate Cursor-side credential path. The existing ChatGPT GitHub connector is not exported, copied, or broadened by this integration. Use a dedicated fine-grained token only if a future, separately approved setup requires it.

### Gmail and Salesforce

The marketplace contains Gmail and Salesforce integrations. Their presence in the marketplace does not authorize access to personal or organizational accounts. They remain disconnected and are not included in the enabled candidate set. No mailbox, contacts, CRM records, or OAuth grants were accessed.

### Playwright

The inspected manifest uses `npx -y @playwright/mcp@latest`. A floating `latest` package reference is not reproducible; do not execute it until a version is pinned and independently reviewed.

## 5. Importer behavior

`scripts/validate_cursor_plugin_catalog.py` accepts a local marketplace JSON file supplied by an operator. It:
1. Validates the marketplace envelope, plugin names, unique names, and safe relative source paths.
2. Checks that the selected candidate allowlist exists in the marketplace.
3. Produces a small metadata-only candidate snapshot.
4. Makes no network requests and executes no plugin code.

The importer deliberately does not download the marketplace, install plugins, or read external account data. Source freshness must be established separately by a reviewed update of the pinned revision and snapshot evidence.

## 6. Acceptance commands

```bash
python -m unittest tests.test_validate_cursor_plugin_catalog -v
python -m json.tool schemas/cursor-plugin-catalog-entry.v1.schema.json
python -m json.tool registry/external_plugin_sources/cursor_plugins.v1.json
python scripts/validate_cursor_plugin_catalog.py --input /path/to/marketplace.json
```

These commands are acceptance criteria, not evidence that tests have already run.

## 7. Promotion gates

Before any plugin is enabled:
- Inspect the exact plugin directory and every referenced skill, hook, command, package, and MCP server.
- Pin all dependencies and endpoints; reject floating `latest` package references.
- Establish exact read/write scopes and data classes accessed.
- Require a separate explicit approval for each external account and each write-capable action.
- Run isolated tests without personal data and capture reproducible evidence.
- Complete independent security review and a human promotion decision.

**Current lifecycle:** source observed; metadata registry proposed; candidate plugins not installed; external accounts not connected; tests not run; independent verification pending; canonical admission not granted.

## 8. Upstream automation caution

The upstream repository documents an auto-merge workflow for a narrow class of third-party plugin submissions. That workflow checks structural constraints, validation results, and a trusted review-bot status. VAIXLNS does not inherit that workflow or its merge authority. No automation in this integration can merge or deploy changes.
