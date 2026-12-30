#!/usr/bin/env bash
#
# Build small, obfuscated release APKs, one per processor type.
# Most phones need app-arm64-v8a-release.apk.
#
# Keep the symbols folder of every version you give out. Without it,
# crash reports from that version cannot be read:
#   flutter symbolize -i crash.txt -d symbols/<version>/app.android-arm64.symbols

set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")"

version="$(sed -n 's/^version: *//p' pubspec.yaml)"
flutter build apk --release --split-per-abi --obfuscate --split-debug-info="symbols/$version"
ls -lh build/app/outputs/flutter-apk/app-*-release.apk
