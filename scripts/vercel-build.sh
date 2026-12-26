#!/usr/bin/env bash
# Builds the Flutter web app on Vercel, whose build image has no Flutter.
set -euo pipefail

FLUTTER_VERSION="3.50.4"

if [ ! -x flutter/bin/flutter ]; then
  git clone https://github.com/flutter/flutter.git --depth 1 --branch "$FLUTTER_VERSION" flutter
fi

export PATH="$PWD/flutter/bin:$PATH"
flutter --disable-analytics >/dev/null 2>&1 || true
flutter config --enable-web >/dev/null
flutter pub get
flutter build web --release
