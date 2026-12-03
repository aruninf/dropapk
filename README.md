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
- **Zero-Setup Cloud Sharing**: Uploads the APK and generates a mobile-friendly install landing page link for remote QA testers and clients.
- **Local Wi-Fi Server Mode (`--local`)**: Serves the APK directly from your machine over local Wi-Fi with no external upload.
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

# Serve over local Wi-Fi on a custom port
dropapk --local --port 9090
```

## How It Works

1. **Build**: Executes `flutter build apk` for the selected mode (`--release`, `--profile`, or `--debug`), unless `--no-build` is passed.
2. **Distribute**:
   - **Default (Cloud Mode)**: Uploads the APK and generates a shareable install link pointing to the mobile install page (`https://aruninf.github.io/dropapk/`).
   - **Local Mode (`--local`)**: Starts a local HTTP server on your LAN IP so any Android device on the same Wi-Fi network can download and install the APK directly.
3. **Scan & Install**: Prints the install URL and a scannable QR code in your terminal.

## CLI Options

| Flag | Description |
| --- | --- |
| `--release` | Build a release APK (default) |
| `--profile` | Build a profile APK |
| `--debug` | Build a debug APK |
| `--local` | Serve APK over local Wi-Fi instead of uploading |
| `--no-build` | Skip `flutter build apk` and use existing APK |
| `--port` | Port for `--local` HTTP server (default: `8080`) |
| `--page-url` | Custom landing page base URL |
| `-h, --help` | Print usage information |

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
