#!/usr/bin/env bash
set -euo pipefail

# Build the existing Flutter application as a static web app for Vercel.
flutter_tree="${HOME}/flutter"
source tools/lib/clone-flutter-sdk.sh
clone_flutter_sdk "$flutter_tree"
export PATH="$flutter_tree/bin:$PATH"

flutter config --no-analytics
flutter pub get
flutter create --platforms=web .
flutter build web --release
