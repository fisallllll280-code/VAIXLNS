# VAIXLNS macOS Control Center — V1

**Status:** IMPLEMENTED_CANDIDATE  
**Verification:** CI_BUILD_PENDING  
**Runtime integration:** LOCAL_READ_ONLY_ADAPTER_IMPLEMENTED / SERVICE_NOT_VERIFIED  
**Device verification:** NOT_VERIFIED  
**Canonical status:** NOT_CANONICAL

## Purpose

Add a native SwiftUI control-center executable alongside the existing VAIXLNS Apple pilot library. The interface provides one navigation surface for operational overview, integration inventory, authority and approval requests, evidence visibility, and configuration state.

## Included in this candidate

- Native macOS SwiftUI application target: `VAIXLNSControlCenter`.
- Read-only HTTP client for the existing loopback innovation server at `127.0.0.1:8765`, using only `GET /health` and `GET /v1/jobs`.
- Live local queue visibility when the existing server is running; no job submission or mutation from the UI.
- Packaging script that creates an unsigned `.app` development bundle and ZIP archive; signing and notarization are not performed.
- Overview cards that distinguish demo state from live service state.
- Integration inventory for Apple App Intents, Foundation Models, VAIXLNS Runtime, GitHub, and cloud services.
- Authority view that separates a request from authorization and execution.
- Session-only approval request capture. Requests are held in application memory and are not transmitted or persisted.
- Evidence view backed only by the deterministic `ProjectStatus.demo` fixture.
- Configuration view that explicitly reports unconfigured endpoints and providers.
- Task Router view backed by the existing `registry/repository-task-routing.v1.json` catalog, showing task-to-agent and task-to-repository assignments.
- One-command Plan/Dispatch instructions for the federated verification task; the app copies the PowerShell command and opens the GitHub Actions workflow, but does not run shell commands itself.
- The task catalog is bundled as a SwiftPM resource and CI checks that the bundled copy exactly matches the canonical registry file.
- CI compiles the executable product, runs the package test suite, packages an unsigned `.app`, and uploads a short-lived development artifact.

## Explicit non-capabilities

This candidate does not:

- Connect to a production VAIXLNS runtime or retrieve live project state. The only live connection in this candidate is the local innovation server's read-only health and job-list endpoints.
- Authenticate the app to GitHub, Vercel, Supabase, or any other external service. The separate PowerShell dispatcher uses the user's existing GitHub CLI authentication only after explicit `-ConfirmExecution`.
- Store or request API keys, passwords, or private credentials.
- Execute shell commands, repository writes, deployments, or external mutations. The app's local-server client is GET-only.
- Grant permissions or treat a recorded request as approval.
- Create canonical evidence, promote candidates, or change policy authority.
- Claim that Apple Shortcuts, App Intents, or Foundation Models have been verified on a physical Mac.

## Permission model for future adapters

Every future adapter must declare a bounded capability and scope. Read access, write access, deployment, publication, credential administration, and destructive operations must remain distinct capabilities. The runtime policy gate—not the UI or a language model—must authorize execution. Each completed operation must return a source-linked result and evidence reference.

## Local development run

From the repository root on a supported Mac:

1. Start the existing local server with `python3 services/innovation_server/server.py` (default bind: `127.0.0.1:8765`).
2. Package the app with `bash scripts/package-macos-control-center.sh`.
3. Launch the unsigned development bundle with `open apps/apple-macos-pilot/.build/package/VAIXLNSControlCenter.app`.
4. Use **Integrations → Refresh** to check the loopback health endpoint and read the local job list.
5. Open **Task Router → Federated repository verification** to inspect assigned repositories and copy the Plan/Dispatch command. The Dispatch command is executed in PowerShell after explicit confirmation and requires GitHub CLI `Actions: write` permission.

The app is intentionally limited to loopback GET requests. The server's other supported actions are not exposed as app controls in this version. The separate CI dispatcher launches one central VAIXLNS verification workflow; it does not invoke production actions or cross-repository runtime calls. NAXLNS remains blocked until the `VAIXLNS_FEDERATION_TOKEN` Actions secret is configured with read-only access to that private repository.

## Verification ladder

1. **Source review:** confirm the app target and capability boundaries.
2. **Routing resource:** `python scripts/validate_task_routing_resource.py` confirms the bundled catalog matches the canonical registry.
3. **CI compile:** `swift build --product VAIXLNSControlCenter` on a macOS runner.
4. **Package tests:** `swift test`.
5. **Bundle:** run `scripts/package-macos-control-center.sh` and inspect the unsigned `.app` bundle.
6. **Local service:** run the existing innovation server on the same Mac and verify `GET /health` and `GET /v1/jobs` from the app.
7. **App launch:** launch the unsigned development bundle on a supported Mac.
8. **System pathway:** test the App Intent through Shortcuts on a physical Mac.
9. **Model pathway:** verify Foundation Models availability and inference on an eligible device.
10. **Live integration:** connect a scoped VAIXLNS service adapter with authenticated, read-only test data.
11. **Write-path verification:** add one narrowly scoped operation behind policy authorization, explicit confirmation, audit evidence, and rollback where applicable.

Passing CI proves compilation and automated tests only. It does not prove physical-device behavior, production connectivity, or authorization to execute operations.

## Promotion rule

Keep this artifact at IMPLEMENTED_CANDIDATE until the verification ladder has evidence for each claimed capability. No automatic merge, deployment, publication, or canonical promotion is implied.
