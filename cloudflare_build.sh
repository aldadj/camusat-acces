#!/usr/bin/env bash
# Construit le site Flutter web sur Cloudflare (Flutter n'y est pas préinstallé).
set -e

if [ ! -d "flutter" ]; then
  git clone https://github.com/flutter/flutter.git -b stable --depth 1
fi

export PATH="$PWD/flutter/bin:$PATH"

flutter --version
flutter config --no-analytics || true
flutter precache --web
flutter pub get
flutter build web --release
