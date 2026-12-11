## 1.0.8

- Added `bashup.dev` cloud upload support for large APKs (95 MB–1000 MB), raising the cloud upload limit from 95 MB to 1000 MB (500+ MB supported).
- APKs of 1000 MB or more stream over the public HTTPS tunnel automatically.

## 1.0.7

- APKs of 95 MB or more now stream over the public HTTPS tunnel automatically instead of failing: `x0.at` is unreachable, `0x0.st` has disabled uploads, and `pomf.lain.la` / `temp.sh` reject real APKs.
- Uploads stay on `tmpfiles.org`, with a clear size message instead of a provider timeout.

## 1.0.6

- Raised the APK upload ceiling to 500 MB (the `x0.at` / `0x0.st` host limit) with a clear error above it pointing at `--tunnel` / `--local`.

## 1.0.5

- Added `--tunnel` mode for instant public HTTPS streaming without waiting for an upfront upload (`cloudflared` or built-in `ssh` via `localhost.run`).
- Updated `README.md` documenting Cloud Upload, Instant Tunnel (`--tunnel`), and Local Wi-Fi (`--local`) modes.

## 1.0.4

- Removed third-party URL shortener (no ads or redirect delays) and switched to compact query parameters.
- Versioned and timestamped uploaded/local APK filenames (e.g. `app_v1.0.0_20261203-1339.apk`) and displayed build time on the install page so testers always know the latest build.

## 1.0.3

- Shortened install links via `tinyurl.com` (with fallback) so terminal QR codes are compact and easy to scan.
- Truncated long commit messages in fallback URLs and added `download` attribute on the web install button.

## 1.0.2

- Added `x0.at` as primary fallback host for APKs over 95 MB or when `tmpfiles.org` fails, avoiding `0x0.st` timeouts.

## 1.0.1

- Updated documentation and SEO-friendly README with showcase banner.
- Added GitHub Pages landing page deployment and automated publishing workflow.

## 1.0.0

- Initial release of `dropapk`.
- Supports `--release`, `--profile`, `--debug`, `--local`, and `--no-build` modes.
- Multi-provider APK upload (`tmpfiles.org` primary, `0x0.st` fallback).
- Built-in LAN HTTP server for offline/local Wi-Fi transfers.
- High-contrast Unicode half-block terminal QR code renderer.
