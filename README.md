# dropapk

Build Flutter APKs and instantly generate a scannable terminal QR code and zero-setup shareable install link.

## Installation

```bash
dart pub global activate dropapk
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
```

## Options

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
