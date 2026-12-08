#!/usr/bin/env bash
# Build du frontend Flutter web pour le static site Render.
# Utilisé par la "Build Command" du static site : bash scripts/build-frontend.sh
# Publish Directory attendu : build/web
set -euo pipefail

FLUTTER_VERSION="${FLUTTER_VERSION:-3.50.2}"
FLUTTER_HOME="${FLUTTER_HOME:-$HOME/flutter-${FLUTTER_VERSION}}"
ARCHIVE="/tmp/flutter_linux_${FLUTTER_VERSION}-stable.tar.xz"
URL="https://storage.googleapis.com/flutter_infra_release/releases/stable/linux/flutter_linux_${FLUTTER_VERSION}-stable.tar.xz"
API_BASE_URL="${API_BASE_URL:-https://smartgreenhouse-v98g.onrender.com}"

if [ ! -x "$FLUTTER_HOME/bin/flutter" ]; then
  echo "[build-frontend] Installation de Flutter ${FLUTTER_VERSION} dans ${FLUTTER_HOME}..."
  curl -fsSL --retry 3 --retry-delay 5 -o "$ARCHIVE" "$URL"
  rm -rf "$FLUTTER_HOME"
  mkdir -p "$FLUTTER_HOME"
  tar -xJf "$ARCHIVE" -C "$FLUTTER_HOME" --strip-components=1
  rm -f "$ARCHIVE"
fi

export PATH="$FLUTTER_HOME/bin:$PATH"

# Le SDK et le workspace sont des checkouts Git : évite "dubious ownership".
git config --global --add safe.directory "$FLUTTER_HOME" || true
git config --global --add safe.directory "$PWD" || true

flutter --version
flutter config --no-analytics --enable-web >/dev/null

flutter pub get
flutter build web --release --base-href / \
  --dart-define=API_BASE_URL="$API_BASE_URL"

echo "[build-frontend] Build terminé."
ls -la build/web
