# VAIXLNS × Apple — macOS Read-only Pilot v1

**Task:** `VAIXLNS-APPLE-MACOS-PILOT-001`  
**State:** `IMPLEMENTED_CANDIDATE / CI_PENDING / DEVICE_NOT_VERIFIED`  
**Parent:** VAIXLNS Global Engineering Discovery and Synthesis Fabric (GEDF)  
**Control:** Existing Universal External Integration Gate; default deny  
**Target:** macOS native Swift package, App Intents surface  
**Scope:** One deterministic, read-only demo status action.

## 1. What is implemented

The pilot package is under `apps/apple-macos-pilot/`. It defines:

- A typed `ProjectStatus` value.
- A deterministic fixture explicitly marked `DEMO_FIXTURE`.
- One parameter-free `GetVAIXLNSProjectStatusIntent` App Intent.
- Unit tests for stable output, read-only behavior, and non-live status.
- A macOS GitHub Actions workflow that runs `swift test`.

This is a deliberately narrow first vertical slice. It does not connect to the live VAIXLNS repository, a backend, a user account, or an Apple Intelligence model.

## 2. Runtime boundary

```text
Shortcuts / supported macOS system surface
                 |
       GetVAIXLNSProjectStatusIntent
                 |
         ProjectStatus.demo
                 |
      Fixed, non-sensitive summary
```

No model is allowed to authorize actions. No shell, repository write, network mutation, deployment, purchase, account change, or external communication capability is exposed. VAIXLNS policy and authority remain outside Apple and are not delegated to this intent.

## 3. Why this first slice

A read-only App Intent is a small, testable way to establish native macOS integration without granting broad access. Once the contract and CI are stable, a separate task can assess Foundation Models behind an explicit provider adapter. That later task must validate current SDK availability, supported OS/device matrix, model availability, privacy/data flow, structured output, cancellation, and failure handling.

Apple's current developer documentation describes Foundation Models as supporting on-device and Private Cloud Compute model paths, structured generation, and tool calling. Availability is device- and OS-dependent; documentation alone is not runtime proof.

## 4. Verification ladder

| Level | Evidence | Current status |
|---|---|---|
| Source | Swift package and App Intent implementation present | Implemented in branch |
| Unit | `swift test` | Pending CI result |
| Build | macOS runner compilation | Pending CI result |
| System pathway | Shortcuts/App Intents exercised on target macOS | Not run |
| Device | Supported physical Mac and OS verified | Not run |
| Live integration | Authorized VAIXLNS source connected with bounded read-only scope | Not implemented |
| Admission | Independent review and explicit VAIXLNS gate decision | Not authorized |

A passing CI run only supports the exact package build and tests executed by that workflow. It does not prove system registration, device eligibility, signing, App Store readiness, Apple Intelligence availability, or live connectivity.

## 5. Local validation

From the repository root:

```bash
cd apps/apple-macos-pilot
swift test
```

The GitHub Actions workflow uses a macOS runner and read-only repository permissions. No deployment or signing step is included.

## 6. Next bounded stage

After CI and independent review:

1. Validate the App Intent through Shortcuts on a supported Mac.
2. Capture OS, Xcode, SDK, and device evidence.
3. Decide whether to add a Foundation Models adapter as a separate, contract-bound change.
4. Only then consider a read-only live status source, behind explicit authorization and the existing integration gate.

## 7. Explicit non-claims

- No Apple partnership, endorsement, or certification.
- No live Apple Intelligence or Foundation Models integration.
- No live VAIXLNS backend/repository connection.
- No signing, notarization, deployment, or App Store submission.
- No device-level or production verification.
