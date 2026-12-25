# Iris

**Headmaster just grew hands.** Iris is the native Mac app that does things on your Mac for you: say "Iris" or "Hey Iris", ask, and watch it click, type and scroll.

Iris by ISkale Labs is launched from Headmaster and carries the Headmaster mascot through setup, the floating bar, the card and its own pointer.

## Build

Needs an Apple silicon Mac, macOS 27 and Xcode 27.

```bash
bash scripts/fetch_runtime.sh
```

```bash
bash scripts/build_app.sh --release
```

The app is written to `build/Iris.app`. On first run it downloads its model, Iris Chef’s Kiss (about 3.2 GB), or uses one already in `~/Library/Application Support/Cortex/models`.

## What is different from Skyfall

- Name, bundle id (`com.gcaplabs.headmaster.cortex`), icon and mascot. The bundle id and the `Cortex` folder in Application Support keep the app’s earlier name, so that downloads and settings stay.
- Setup screens with animated mascot scenes (`swift/Sources/SkyfallOnboarding/MascotScene.swift`).
- Hands-free requests must start with the fixed word "Iris" or "Hey Iris" (`swift/Sources/SkyfallCore/WakeWord.swift`). It cannot be changed or turned off; holding a key to talk needs no word.
- The self-updater is off.
- The model and its prompts are unchanged, on purpose: the model was trained on them.

## Licenses

Iris is built on [Skyfall](https://github.com/PycKamil/skyfall) 0.3.1 by Kamil Pyć. The licenses of the code, the libraries and Iris Chef’s Kiss are in `LICENSE`, `LICENSE-APACHE-2.0.txt`, `THIRD_PARTY_NOTICES.md` and `ONNXRUNTIME-THIRD-PARTY-NOTICES.txt`, which also say where the model comes from. All four ship inside the app.

Internal module names still say Skyfall.
