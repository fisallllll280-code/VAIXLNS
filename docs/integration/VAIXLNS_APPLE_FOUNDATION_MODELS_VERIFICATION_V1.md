# VAIXLNS Apple Foundation Models — Verification v1

**Task:** `VAIXLNS-APPLE-FOUNDATION-MODELS-VERIFY-001`  
**State:** `VERIFICATION_CANDIDATE / CI_PENDING / DEVICE_NOT_VERIFIED`  
**Parent:** Existing VAIXLNS Apple macOS pilot and GEDF  
**Authority:** Existing Universal External Integration Gate; default deny

## Scope

The Foundation Models adapter already exists in the macOS pilot. This change adds a repeatable CI trigger and a test that reads the framework's availability state without assuming that a hosted CI Mac is eligible for Apple Intelligence.

The adapter remains restricted to the fixed `ProjectStatus.demo` fixture. It has no tools, shell, network, repository, account, or execution access. Its text is advisory and is not proof, policy, authorization, or an instruction to execute.

## Verification layers

| Layer | What it proves | Status |
|---|---|---|
| Source | Guarded adapter and availability check exist | Present on main |
| SDK compile | Current macOS SDK can compile the Foundation Models branch | Pending this PR's CI |
| Unit tests | Fixture and adapter availability accessor behave as expected | Pending this PR's CI |
| Model readiness | Apple Intelligence model is available on a supported host | Not established by CI |
| Inference | Model produces an acceptable explanation on a supported Mac | Not run |
| System pathway | App Intent/Shortcuts integration on macOS | Not run |
| Live VAIXLNS data | Authorized, bounded read-only source | Not implemented |
| Admission | Independent review and explicit gate decision | Not authorized |

## CI behavior

The workflow runs on pull requests and on pushes to the dedicated verification branch. It runs `swift test` on a macOS runner with `contents: read` permissions. Tests only query the adapter's availability property; they do not request model generation, use Private Cloud Compute, request entitlements, or transmit data.

## Physical Mac validation checklist

A supported physical Mac and an authorized developer environment are required to establish:

1. macOS version, hardware model/chip, Xcode version, and SDK build.
2. Apple Intelligence eligibility and model readiness state.
3. Successful App Intent registration and invocation through Shortcuts.
4. A controlled inference test using only the fixed demo fixture.
5. Captured logs that exclude private prompts, account data, and credentials.
6. Independent review of output quality and the explicit DEMO/no-live-evidence labels.

No device-level result is claimed until that evidence is captured and reviewed.

## Non-claims

- No Apple partnership, certification, or endorsement.
- No live VAIXLNS repository/backend connection.
- No Private Cloud Compute path or entitlement.
- No signing, notarization, deployment, or App Store submission.
- No promotion to VERIFIED or CANONICAL.
