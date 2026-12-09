# dropapk

[![pub package](https://img.shields.io/pub/v/dropapk.svg)](https://pub.dev/packages/dropapk)
[![CI](https://github.com/aruninf/dropapk/actions/workflows/ci.yml/badge.svg)](https://github.com/aruninf/dropapk/actions/workflows/ci.yml)
[![License: MIT](https://img.shields.io/badge/license-MIT-blue.svg)](https://github.com/aruninf/dropapk/blob/main/LICENSE)

![dropapk - Build Flutter APKs and share via QR code](https://raw.githubusercontent.com/aruninf/dropapk/main/assets/banner.png)

**Build Flutter APKs and instantly generate a scannable terminal QR code and zero-setup shareable install link.**

`dropapk` is a lightweight Dart CLI tool for Flutter developers and QA teams to build Android APKs, distribute test builds without Firebase App Distribution or TestFlight-style setup, and install APKs on Android devices in seconds by scanning a QR code in your terminal or over local Wi-Fi.

## Key Features

- **One-Command Flutter APK Build**: Runs `flutter build apk` (release, profile, or debug) directly from your project root.
- **Scannable Terminal QR Code**: Renders a crisp Unicode QR code directly inside your terminal.
- **Instant Remote Tunnel (`--tunnel`)**: Streams the APK directly from your machine over an instant public HTTPS tunnel with zero upload wait (like peer-to-peer sharing, right in any mobile browser).
- **Zero-Setup Cloud Sharing (Default)**: Uploads the APK so remote QA testers and clients can download for 24 hours even after you close your terminal. Supports APKs up to **500 MB**.
- **Local Wi-Fi Server Mode (`--local`)**: Serves the APK directly from your machine over local Wi-Fi with no external upload.
- **Versioned APK Filenames**: Tags downloads with app name, version, and build timestamp so testers always know which APK is the latest.
- **Existing Build Support (`--no-build`)**: Share an already-built APK immediately without rebuilding.

## Installation

Install `dropapk` globally using Dart pub:

```bash
dart pub global activate dropapk
```

Make sure `$HOME/.pub-cache/bin` is in your `PATH`:

```bash
export PATH="$PATH":"$HOME/.pub-cache/bin"
```

## Usage

Run from the root of any Flutter project:

```bash
# Build release APK (default) and upload for sharing
dropapk

# Build profile APK
dropapk --profile

# Build debug APK
dropapk --debug

# Skip flutter build and share the existing APK
dropapk --no-build

# Serve the APK directly over local Wi-Fi (no external upload)
dropapk --local

# Stream directly over an instant public HTTPS tunnel (no upload wait, works remotely)
dropapk --tunnel

# Serve over local Wi-Fi on a custom port
dropapk --local --port 9090
```

## How It Works

1. **Build**: Executes `flutter build apk` for the selected mode (`--release`, `--profile`, or `--debug`), unless `--no-build` is passed.
2. **Distribute** (choose the mode that fits your workflow):
   - **Default (Cloud Upload)**: Uploads the APK (`tmpfiles.org` / `x0.at` / `0x0.st`) so the link stays active for 24 hours even after you close your terminal. Files of 95 MB or more skip `tmpfiles.org` (its own 100 MB cap) and go to `x0.at` / `0x0.st`, which accept up to 500 MB. Anything larger fails fast with a hint to use `--tunnel` or `--local`.
   - **Instant Tunnel (`--tunnel`)**: Starts a local HTTP server and opens an instant public HTTPS tunnel (`cloudflared` if installed, or built-in `ssh` via `localhost.run`). Zero upload wait: the APK streams directly from your machine when the tester taps Download.
   - **Local Wi-Fi (`--local`)**: Starts a local HTTP server on your LAN IP so any Android device on the same Wi-Fi network can download and install immediately.
3. **Scan & Install**: Prints a compact install link and scannable QR code in your terminal. Downloaded APKs are named with app, version, and build timestamp (e.g. `myapp_v1.0.0_20261203-1345.apk`).

## CLI Options

| Flag | Description |
| --- | --- |
| `--release` | Build a release APK (default) |
| `--profile` | Build a profile APK |
| `--debug` | Build a debug APK |
| `--tunnel` | Stream APK over an instant public HTTPS tunnel (no upload wait) |
| `--local` | Serve APK over local Wi-Fi instead of uploading |
| `--no-build` | Skip `flutter build apk` and use existing APK |
| `--port` | Port for `--local` / `--tunnel` HTTP server (default: `8080`) |
| `--page-url` | Custom landing page base URL |
| `-h, --help` | Print usage information |

## File Size Limits

| Share mode | Max APK size |
| --- | --- |
| Cloud Upload (default) | 500 MB — `tmpfiles.org` handles up to 95 MB, larger files go to `x0.at` / `0x0.st` |
| `--tunnel` / `--local` | No limit — streamed straight from your machine |

## Requirements

- Dart SDK `^3.5.0`
- Flutter CLI (available on `PATH` when building APKs)

## Author

Developed by **Arun Kumar** ([aruninf](https://github.com/aruninf))

- GitHub: [github.com/aruninf/dropapk](https://github.com/aruninf/dropapk)
- pub.dev: [pub.dev/packages/dropapk](https://pub.dev/packages/dropapk)
- Portfolio: [aruninf.github.io](https://aruninf.github.io)
- Issues & Feature Requests: [GitHub Issues](https://github.com/aruninf/dropapk/issues)

## License

MIT License. See [LICENSE](https://github.com/aruninf/dropapk/blob/main/LICENSE) for details.

---
**Author & Keywords:** Arun Kumar (`aruninf`) · `arunandroid` · `androidarun` · `arun android` · `arundidauli` · `android arun` · `arun kumar`
