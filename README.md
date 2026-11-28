# CalcSafe & Privacy Vault

Private, offline vaults for photos, videos, files and notes — disguised as a calculator.

**Project page:** [shippedcode.dev/portfolio/calcsafe](https://shippedcode.dev/portfolio/calcsafe/) — screenshots, how it works, and the macOS / Android downloads with SHA-256 checksums.

| App | Platforms | Path |
|---|---|---|
| **CalcSafe** | Android, iOS | repository root (`lib/`) |
| **Privacy Vault** | macOS, Windows, Linux | [`apps/privacy_vault`](apps/privacy_vault) |
| **vault_core** — shared encryption & vault format (pure Dart) | all | [`packages/vault_core`](packages/vault_core) |

Downloads are published on the [Releases](../../releases) page and on the [project page](https://shippedcode.dev/portfolio/calcsafe/#download), with install notes for the unnotarized macOS build and the preview APK.

## Features

- **Calculator disguise** — a fully working calculator; your PIN followed by `=` opens the vault.
- Alternative logins on desktop: password, Touch ID / Windows Hello.
- Encrypted photos, videos (streamed and decrypted in memory, seekable), documents and notes.
- Decoy vault opened by a different PIN / password.
- Recovery code — reset a forgotten password without losing data.
- Auto-lock (idle, sleep, screen lock), panic hotkey, screenshot/screen-recording protection, clipboard auto-clear.
- Encrypted single-file backups with integrity check; import of CalcSafe mobile vaults on desktop.
- Everything stays on the device: no account, no cloud. The desktop app has no analytics or ads.

## Security design (vault format v2, `vault_core`)

- **Key derivation:** Argon2id. Passwords use 64 MiB and 3 passes; numeric PINs use 128 MiB. There is no stored password hash: a key slot is verified by its AEAD tag.
- **Key slots:** a random 256-bit master key is wrapped separately for each way of unlocking — password, recovery code, PIN, and device (OS keychain behind biometrics).
- **File content:** ChaCha20-Poly1305 in 64 KiB chunks. Each file has its own key (HKDF). Chunk nonces carry the chunk index and a final-chunk flag, so truncation, reordering and tampering are detected. Fixed-size chunks give random access for video seeking.
- **Index:** names, folders and notes are stored encrypted, written atomically, with a `.bak` copy.
- **Media playback:** decryption runs in a loopback HTTP server (127.0.0.1, random token) inside an isolate. No plaintext is written to disk, and the player's disk cache is disabled.

See [`packages/vault_core/lib/src`](packages/vault_core/lib/src) and its tests (vectors for RFC 8439 and Argon2id, plus tamper, truncation and crash-recovery cases).

## Building

Requirements: Flutter 3.44 (stable). The Android/iOS builds need Firebase config files, which are **not** in this repository:

- `android/app/google-services.json`
- `ios/Runner/GoogleService-Info.plist`

Create your own Firebase project, or remove the Firebase/AdMob dependencies, to build the mobile app. Android release signing reads `android/key.properties`; without it, release builds fall back to the debug key.

```bash
# Mobile (Android)
flutter build apk --release

# Desktop (macOS) — CocoaPods is required for media_kit / hotkey_manager
cd apps/privacy_vault
flutter build macos --release
tool/dist/make_dmg.sh          # build/dist/PrivacyVault-<version>.dmg (+ .sha256)

# Tests
cd packages/vault_core && dart test
cd apps/privacy_vault && flutter test
```

Linux builds need `libmpv-dev`, `libsecret-1-dev` and `libkeybinder-3.0-dev`.

More documentation lives in [`apps/privacy_vault/docs`](apps/privacy_vault/docs): the Windows test plan, the publishing guide and the distribution plan.

## Status

- Desktop: tested on macOS (Apple Silicon). The Windows and Linux builds have not been verified yet.
- macOS builds on the Releases page are **not notarized yet**. On first launch, open *System Settings → Privacy & Security* and click *Open Anyway*.
- Android preview APKs on the Releases page are signed with a debug key.
