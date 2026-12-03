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
