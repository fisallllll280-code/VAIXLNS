# Federated Repository Execution — V1

**Lifecycle:** ROUTED_FOR_ISOLATED_VERIFICATION  
**Runtime interconnection:** SPECIFIED_NOT_CONNECTED  
**Production authority:** NOT_AUTHORIZED  
**Canonical status:** NOT_CANONICAL

## Purpose

Turn the repository inventory into an executable verification plan. VAIXLNS remains the control plane and admission authority. Each repository is checked out at an immutable commit SHA and runs its own native test commands in a separate GitHub Actions job.

## One-command verification

Open the [Federated Repository Execution workflow](https://github.com/fisallllll280-code/VAIXLNS/actions/workflows/federated-repository-execution.yml) and choose **Run workflow** after this change is merged to `main`. It also runs on a weekly schedule and when its routing/verification files change on `main`.

**Single-command trigger after the PR is reviewed and merged:**

- Windows PowerShell: `./scripts/run-federation-verification.ps1`
- macOS/Linux: `bash scripts/run-federation-verification.sh`

Both scripts use the locally authenticated GitHub CLI; they do not embed or print tokens. The GitHub account needs permission to dispatch Actions workflows. The NAXLNS read-only Actions secret is still a separate prerequisite.

The workflow currently covers eight repository surfaces:

| Repository | Responsibility | Verification |
|---|---|---|
| `VAIXLNS-unified` | Integrated runtime/API candidate | Native boot, self-discovery, integration boundaries, research/execution adapters, full tests |
| `vaixlns-core` | Core boundary candidate | External integration boundary tests only |
| `vaixlns-csd-kernel` | Specialized kernel | Compile and native pytest |
| `VX-runtime` | Governed execution and replay | Compile, tests, external boundary, deterministic demo/restart evidence |
| `NEXENT` | Discovery and engineering research | Python tests and Rust evidence-engine tests |
| `NAXLNS` | Repository analysis and conformance | Syntax, unit tests, static-analysis schema smoke; private checkout requires a read-only `VAIXLNS_FEDERATION_TOKEN` secret |
| `vx-agents-fabric` | Specialist-agent orchestration | Native unit tests |

Each job is independent. A failure in one repository does not prevent the remaining repositories from being tested. Every job emits a repository receipt containing the pinned SHA, run URL, job status, and timestamp; the summary job combines them into the `vaixlns-federated-run-evidence` artifact. The final summary fails if any required job fails or is skipped.

## Coverage of the 51-repository inventory

The source inventory snapshot records 51 repositories. This execution plan selects eight executable candidates for isolated CI, keeps VAIXLNS itself as the control plane, and records the other 42 entries explicitly as deferred/reference-only with a reason and next action in the machine-readable execution manifest. They are not silently discarded or treated as runnable modules. The deferred set includes upstream/tooling repositories awaiting license and role review, placeholder/duplicate/unclassified repositories awaiting content and lineage audit, historical artifacts, incomplete private candidates, and documentation/contract artifacts that are not runtimes. The inventory snapshot is dated 2026-10-09 and must be refreshed before further expansion.

## Task routing

The existing `registry/repository-task-routing.v1.json` remains the single task-definition source of truth (extended in PR #228). `registry/federation/federated-task-routing.v1.json` is only a supplemental crosswalk from those existing task IDs to the isolated execution lanes; it does not redefine tasks. The execution pins and test commands are in `registry/federation/federated-repository-execution.v1.json`.

Default task path (task definitions are selected from the existing repository task catalog):

1. NEXENT — research/discovery.
2. NAXLNS — repository and claim audit.
3. VAIXLNS-unified — assemble a candidate.
4. VX-runtime — run bounded, deterministic execution tests.
5. CSD kernel — specialized verification.
6. VX Agents Fabric — specialist review.
7. vaixlns-core — boundary tests.
8. VAIXLNS — reconcile evidence and decide ADMIT / REJECT / HOLD / RETURN_FOR_RESEARCH.

This is a routing and evidence sequence, not an assertion that the repositories are already connected at runtime. Handoffs currently use pinned source references, CI run links, and test artifacts; no direct imports, shared runtime, or implicit authority transfer is allowed.

## Required repository secret

NAXLNS is private. Add a fine-grained GitHub token as the repository Actions secret `VAIXLNS_FEDERATION_TOKEN`, scoped only to `fisallllll280-code/NAXLNS` with **Contents: read**. The workflow does not print or persist the checkout credential. Without this secret, the NAXLNS job fails at checkout and the federation summary remains failed/HOLD; it is not silently counted as verified.

## Identity and admission holds

- NEXENT may run its own tests, but the NEXNET ↔ NEXENT identity mapping remains unverified.
- NAXLNS may run its own tests after the read-only private-repository secret is configured, but the VLNS ↔ NAXLNS identity mapping remains unverified.
- vaixlns-core remains in conflict review; only its explicit boundary suite is run here.
- VX-runtime is verified as a repository candidate, not as a live production instance.
- VAIXLNS-unified is an integration candidate, not a production endpoint.

These holds are deliberate. They prevent a passing test suite from silently enabling a cross-system edge.

## Security and execution limits

- All repository refs are immutable commit SHAs.
- Each repository runs in a separate GitHub-hosted job.
- Checkout credentials are not persisted.
- Workflow permissions are read-only (`contents: read`).
- No secrets, API keys, production data, repository writes, deployments, or publication are used.
- CI dependency installation is the only expected network activity beyond GitHub source/artifact access.
- CI success is evidence of the exact test commands at the exact SHA; it is not proof of device readiness, live integration, or production authority.

## Next integration gate

After the first full run, classify every result by repository and exact SHA. For runtime interconnection, add one adapter at a time with a versioned schema, verified repository identity, bounded capability, negative tests, durable receipt, independent replay, and a separate VAIXLNS admission decision. Keep every edge disabled until those requirements pass.
