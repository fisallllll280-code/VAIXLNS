# VAIXLNS Repository Task Routing V1

**Status:** IMPLEMENTED_CANDIDATE  
**Canonical owner:** VAIXLNS  
**Registry:** `registry/repository-task-routing.v1.json`  
**Contract:** `.claude/contracts/VAIXLNS-REPOSITORY-TASK-ROUTER-001.json`

## Purpose

Provide one task-routing surface over existing repository identities and registered agent roles. The router selects the right repository surfaces, preserves source ownership, records the exact CI evidence observed for each pinned revision, and provides a dry-run-first command for supported CI workflows.

This is an orchestration index and CI convenience layer. It is not a new runtime, does not merge repositories, and does not establish live federation.

## Existing repository roles

| Repository | Assigned responsibility | Current disposition |
|---|---|---|
| VAIXLNS | Control plane, task routing, contracts, admission and evidence | Canonical root |
| VAIXLNS-unified | Integrated runtime, API, services and adapters | Partial; latest full verification failed |
| vaixlns-core | Core and external integration boundary | CI success on pinned revision |
| vaixlns-csd-kernel | CSD parser/kernel, signatures and replay | CI success on pinned revision |
| VX-runtime | Governed execution, event ledger, replay and verification | CI success on pinned revision |
| NEXENT | Independent discovery, research and architecture synthesis | CI success on pinned revision; remains independent |
| NAXLNS | Repository analysis and engineering verification candidate | CI success; identity remains unverified |
| vx-agents-fabric | Specialist agent coordination candidate | CI success on pinned revision; not admitted |

## Task routes

- `TASK-REPOSITORY-INTAKE-001`: AG-001 / AG-002 / AG-005. Pin source revisions, inspect contracts and dependencies, and preserve unresolved lineage.
- `TASK-CAPABILITY-DISCOVERY-001`: AG-003 / AG-004 / AG-007 / AG-008. Use NEXENT for discovery and VAIXLNS-unified for implementation comparison.
- `TASK-ENGINEERING-ASSURANCE-001`: AG-006 / AG-009 / AG-010. Verify core, kernel, VX runtime, and candidate analysis outputs.
- `TASK-GOVERNED-EXECUTION-001`: AG-010 / AG-011 / AG-012. Prepare execution through VX and reconcile receipts; no unapproved production actions.
- `TASK-AGENT-FABRIC-001`: AG-005 / AG-007 / AG-008 / AG-009 / AG-010. Evaluate specialist orchestration without admitting it automatically.
- `TASK-FEDERATED-INTEGRATION-001`: AG-002 / AG-004 / AG-009 / AG-010 / AG-011 / AG-013. Validate typed edges and identity before any activation.

The registry references the existing `registry/agent_registry.v1.json`; it does not create duplicate agent definitions.

## One-command workflow (Windows PowerShell 5.1+)

From the repository root:

~~~powershell
# List the registered task routes
.\scripts\vaixlns-task.ps1 -Action List

# Inspect the target repositories, agents, CI workflows and blockers
.\scripts\vaixlns-task.ps1 -Action Plan -TaskId TASK-FEDERATED-INTEGRATION-001

# Dispatch only explicitly supported CI workflows
gh auth status
.\scripts\vaixlns-task.ps1 -Action Dispatch -TaskId TASK-ENGINEERING-ASSURANCE-001 -ConfirmExecution
~~~

The default is list/plan only. Dispatch requires both `-Action Dispatch` and `-ConfirmExecution`. It calls only repository-owned GitHub Actions workflows that declare `workflow_dispatch`. Before dispatch, the script checks that the target branch still points to the exact SHA pinned in the registry. A mismatch produces HOLD; update the registry through review rather than silently running a different revision.

The command requires GitHub CLI authentication and Actions write permission for each target repository. It does not use or print tokens.

## Important dispatch limits

- `VAIXLNS`, `vaixlns-csd-kernel`, `VX-runtime`, and `NAXLNS` expose manual CI workflows.
- `VAIXLNS-unified`, `vaixlns-core`, `NEXENT`, and `vx-agents-fabric` currently use push/pull-request CI triggers in the inspected workflows; the script will not fabricate a manual dispatch route for them.
- NAXLNS is CI-only while the VLNS ↔ NAXLNS identity mapping remains unresolved.
- VAIXLNS-unified is held from dispatch in this catalog because its latest full verification on the pinned main revision failed at `tests/test_infrastructure_closure.py::test_server_config_is_secret_free`: expected `token_env` was missing from `config/server_endpoints.v1.json`; 398 tests passed and 1 failed.
- CI success proves only the workflow's tests on its exact commit. It does not prove a service is running or that two repositories are connected.

## Federation sequence

~~~text
USER INTENT
  -> VAIXLNS TASK ROUTER
  -> REGISTERED AGENT ROLES
  -> SOURCE-PINNED REPOSITORY TASKS
  -> REPOSITORY-OWNED CI / SANDBOX TESTS
  -> RESULT + COMMIT SHA + RUN ID
  -> VX EXECUTION GATE (only if separately authorized)
  -> VV INDEPENDENT VERIFICATION
  -> VAIXLNS ADMISSION / HOLD
  -> EVIDENCE + REPLAY + CONTINUITY
~~~

NEXENT remains an independent discovery system. The router may exchange task inputs and evidence references with it, but does not merge its identity into VAIXLNS or assume it is NEXNET. Unresolved system identities remain blocked from live activation.

## Verification

Run:

~~~powershell
python -m json.tool registry/repository-task-routing.v1.json
python -m unittest tests.test_repository_task_routing -v
.\scripts\vaixlns-task.ps1 -Action List
.\scripts\vaixlns-task.ps1 -Action Plan -TaskId TASK-ENGINEERING-ASSURANCE-001
~~~

## Current status

- Routing catalog: IMPLEMENTED_CANDIDATE.
- Existing agent registry: reused, not duplicated.
- Repository revisions and prior CI evidence: recorded as source-bound observations.
- New remote workflow dispatches: NOT_RUN by this authoring session.
- Cross-repository live runtime connectivity: NOT_VERIFIED.
- Production writes, deployment and canonical promotion: NOT_AUTHORIZED.
