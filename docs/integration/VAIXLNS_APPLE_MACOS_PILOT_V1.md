# VAIXLNS × Apple — macOS Read-only Pilot v1

**Task:** `VAIXLNS-APPLE-MACOS-PILOT-001`  
**State:** `IMPLEMENTED_CANDIDATE / CI_PENDING / DEVICE_NOT_VERIFIED`  
**Parent:** VAIXLNS Global Engineering Discovery and Synthesis Fabric (GEDF)  
**Control:** Existing Universal External Integration Gate; default deny  
**Target:** macOS native Swift package, App Intents, optional Foundation Models adapter  
**Scope:** One deterministic read-only demo status action and a bounded, advisory language-model adapter.

## 1. Implemented components

The package is under `apps/apple-macos-pilot/`:

- A typed `ProjectStatus` value and deterministic `DEMO_FIXTURE`.
- One parameter-free `GetVAIXLNSProjectStatusIntent` App Intent.
- An `AppleFoundationModelsAdapter` guarded by SDK/framework and macOS 26 availability.
- Unit tests for stable output, read-only semantics, and explicit non-live evidence.
- A macOS GitHub Actions workflow running `swift test`.

The model adapter only receives the fixed demo status fields. It has no tools, shell, repository, network, account, or execution access. Its generated prose is advisory and cannot become proof, policy, authorization, or executable instructions.

## 2. Runtime boundary

```text
Shortcuts / supported macOS system surface
                 |
       GetVAIXLNSProjectStatusIntent
                 |
         ProjectStatus.demo
                 |
        Optional Foundation Models
                 |
     Advisory description only (no tools)
```

No model is allowed to authorize actions. No shell, repository write, network mutation, deployment, purchase, account change, or external communication capability is exposed. VAIXLNS policy and authority remain outside Apple and are not delegated to this intent.

## 3. Foundation Models behavior

The adapter checks `SystemLanguageModel.default.isAvailable` before creating a `LanguageModelSession`. If the model is unavailable, it fails closed with a typed availability error. Builds whose SDK does not expose FoundationModels compile a fallback adapter reporting unavailable.

The adapter uses only the static demo fixture. It does not use Private Cloud Compute, request entitlements, transmit repository/user data, or register model tools. Apple documents that model availability depends on device and region eligibility and recommends checking availability before use. The framework and runtime are only available on supported OS/device combinations.

## 4. Verification ladder

| Level | Evidence | Current status |
|---|---|---|
| Source | Swift package, App Intent, gated Foundation Models adapter | Implemented in branch |
| Unit | `swift test` | Pending CI |
| Build | macOS runner compilation | Pending CI |
| Model availability | Supported Mac and Apple Intelligence readiness | Not run |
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
3. Test model availability and supported locales on the target Mac.
4. Only then consider a read-only live status source, behind explicit authorization and the existing integration gate.

## 7. Explicit non-claims

- No Apple partnership, endorsement, or certification.
- No live Apple Intelligence result has been validated on a device.
- No live VAIXLNS backend/repository connection.
- No use of Private Cloud Compute or private-cloud entitlements.
- No signing, notarization, deployment, or App Store submission.
