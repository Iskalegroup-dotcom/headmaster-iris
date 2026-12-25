# Security

Iris's security story is a boundary, not a service: one Mac, one model,
and no network use except model downloads.

## The local-only boundary

- **Inference is local.** The model runs in-process through `liblitert-lm.dylib`
  (Apple Neural Engine decode, GPU vision encoder). There is no server, no
  HTTP client and no subprocess on the hot path; the only network use is the
  download of the model files, in setup or from Settings.
- **Loopback only.** Anything that could talk to an inference endpoint is
  pinned to loopback or in-process; a non-loopback endpoint is rejected.
- **Nothing leaves the machine.** Screen frames, prompts, transcripts and
  action logs stay on the Mac. The app never appears in its own screen
  captures (both panels are `.sharingType .none`).

## Permissions

| Permission | Why | If denied |
|---|---|---|
| Accessibility | Walk the frontmost app's AX tree | `--tree-file` fixtures still work; the live tree does not |
| Screen Recording | Capture frames for vision grounding | Vision grounds nothing; the tree path still works |
| Microphone | The voice path (optional) | Typed requests still work |

## Model integrity

- Every downloaded artifact is verified against the SHA-256 pinned in
  `config/models.lock` (onboarding) or `config/runtime.lock` (release builds);
  a mismatch deletes the file and reports.
- Test builds are not yet signed with a Developer ID or notarized, so macOS
  warns before the first launch. docs/RELEASING.md has the steps for a signed
  release and how to verify one.

## Updates

Iris does not update itself. It makes no update check, has no update
window, and downloads no new version of the app: the self-updater it inherited
from Skyfall is switched off and its user interface is removed
(`swift/Sources/SkyfallApp/Updates.swift`). Nothing else delivers a new version
to an installed copy either: Headmaster's launcher only opens a copy that is
already installed. A newer build replaces the old one only when somebody
installs it by hand.

## Confirmation gate

Irreversible words in a task or an element label (`delete`, `submit`,
`empty trash`, …) set `needs_confirmation`; the cascade reports it and never
auto-acts, whatever the confidence. The app asks for a physical click before
such an action, unless the user chose "Never ask" in Settings: that turns off
every confirmation, is off by default and is explained each time it is chosen.

## Reporting

Open an issue, or email the maintainer for anything you would rather not
disclose publicly. Reports about the model boundary (an endpoint that leaves
loopback, a frame that leaves the machine, a download whose checksum is not
verified) are the most interesting ones.