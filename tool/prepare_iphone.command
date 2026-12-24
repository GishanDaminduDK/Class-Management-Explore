#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
if ! command -v flutter >/dev/null; then
  echo "Install Flutter stable and add flutter/bin to PATH first. See README.md."
  exit 1
fi
flutter pub get
flutter gen-l10n
dart run tool/sync_name.dart
flutter build ios --debug --no-codesign
open ios/Runner.xcworkspace
echo "Select Runner, set your signing team and unique bundle ID, choose the connected iPhone, and press Run."
