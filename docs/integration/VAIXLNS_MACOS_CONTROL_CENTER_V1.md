# VAIXLNS macOS Control Center — V1

**Status:** IMPLEMENTED_CANDIDATE  
**Verification:** CI_BUILD_PENDING  
**Runtime integration:** NOT_CONNECTED  
**Device verification:** NOT_VERIFIED  
**Canonical status:** NOT_CANONICAL

## Purpose

Add a native SwiftUI control-center executable alongside the existing VAIXLNS Apple pilot library. The interface provides one navigation surface for operational overview, integration inventory, authority and approval requests, evidence visibility, and configuration state.

## Included in this candidate

- Native macOS SwiftUI application target: `VAIXLNSControlCenter`.
- Overview cards that distinguish demo state from live service state.
- Integration inventory for Apple App Intents, Foundation Models, VAIXLNS Runtime, GitHub, and cloud services.
- Authority view that separates a request from authorization and execution.
- Session-only approval request capture. Requests are held in application memory and are not transmitted or persisted.
- Evidence view backed only by the deterministic `ProjectStatus.demo` fixture.
- Configuration view that explicitly reports unconfigured endpoints and providers.
- CI compiles the executable product and runs the package test suite.

## Explicit non-capabilities

This candidate does not:

- Connect to a production VAIXLNS runtime or retrieve live project state.
- Authenticate to GitHub, Vercel, Supabase, or any other external service.
- Store or request API keys, passwords, or private credentials.
- Execute shell commands, repository writes, deployments, or external mutations.
- Grant permissions or treat a recorded request as approval.
- Create canonical evidence, promote candidates, or change policy authority.
- Claim that Apple Shortcuts, App Intents, or Foundation Models have been verified on a physical Mac.

## Permission model for future adapters

Every future adapter must declare a bounded capability and scope. Read access, write access, deployment, publication, credential administration, and destructive operations must remain distinct capabilities. The runtime policy gate—not the UI or a language model—must authorize execution. Each completed operation must return a source-linked result and evidence reference.

## Verification ladder

1. **Source review:** confirm the app target and capability boundaries.
2. **CI compile:** `swift build --product VAIXLNSControlCenter` on a macOS runner.
3. **Package tests:** `swift test`.
4. **App launch:** launch the built executable on a supported Mac.
5. **System pathway:** test the App Intent through Shortcuts on a physical Mac.
6. **Model pathway:** verify Foundation Models availability and inference on an eligible device.
7. **Live integration:** connect a scoped VAIXLNS service adapter with authenticated, read-only test data.
8. **Write-path verification:** add one narrowly scoped operation behind policy authorization, explicit confirmation, audit evidence, and rollback where applicable.

Passing CI proves compilation and automated tests only. It does not prove physical-device behavior, production connectivity, or authorization to execute operations.

## Promotion rule

Keep this artifact at IMPLEMENTED_CANDIDATE until the verification ladder has evidence for each claimed capability. No automatic merge, deployment, publication, or canonical promotion is implied.
