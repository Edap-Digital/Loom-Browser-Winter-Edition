#!/usr/bin/env bash
# Loom Browser — Winter Edition Standalone macOS Builder & DMG Packager (by Edap Digital)
# Compatible with macOS default Bash 3.2+, Apple Silicon (arm64) and Intel (x86_64).
set -euo pipefail

MACOS_DIR="$(cd "$(dirname "$0")" && pwd)"
WINTER_DIR="$(cd "$MACOS_DIR/.." && pwd)"
# shellcheck source=../gecko.env
. "$WINTER_DIR/gecko.env"

ARCH="$(uname -m)"
ARTIFACT_MODE=false
DO_PACKAGE=false
for arg in "$@"; do
  if [ "$arg" = "--artifact" ]; then
    ARTIFACT_MODE=true
  elif [ "$arg" = "--package" ]; then
    DO_PACKAGE=true
  fi
done

if [ "$(uname -s)" != "Darwin" ]; then
  echo "Hata: Bu betik yalnizca macOS (Darwin) uzerinde calistirilmalidir." >&2
  exit 1
fi

if ! xcode-select -p >/dev/null 2>&1; then
  echo "Xcode Command Line Tools bulunamadi. Kurulum icin: xcode-select --install" >&2
  exit 1
fi

if ! command -v uv >/dev/null 2>&1; then
  echo "[0/5] uv kuruluyor..."
  curl -LsSf https://astral.sh/uv/install.sh | sh
  export PATH="$HOME/.local/bin:$HOME/.cargo/bin:$PATH"
fi

echo "[1/5] macOS ($ARCH) icin Python 3.12 (uv) hazirlaniyor..."
uv python install 3.12
PY312="$(uv python find 3.12)"

FIREFOX_DIR="$WINTER_DIR/firefox-macos"
if [ ! -d "$FIREFOX_DIR/.git" ]; then
  echo "[2/5] Gecko kaynak kodu indiriliyor (commit: ${GECKO_COMMIT:-HEAD})..."
  mkdir -p "$FIREFOX_DIR"
  git -C "$FIREFOX_DIR" init
  git -C "$FIREFOX_DIR" remote add origin "$GECKO_REPO"
  if git -C "$FIREFOX_DIR" fetch --depth 1 origin "$GECKO_COMMIT"; then
    git -C "$FIREFOX_DIR" checkout FETCH_HEAD
  else
    rm -rf "$FIREFOX_DIR"
    git clone --depth 1 "$GECKO_REPO" "$FIREFOX_DIR"
  fi
else
  echo "[2/5] Mevcut Gecko deposu bulundu: $FIREFOX_DIR"
fi

echo "[3/5] Standalone macOS mozconfig & Winter Edition yamasi uygulanıyor..."
if [ "$ARTIFACT_MODE" = true ]; then
  grep -Ev -- "--enable-optimize|MOZ_APP_NAME=" "$MACOS_DIR/mozconfig-macos" > "$FIREFOX_DIR/mozconfig"
  echo "ac_add_options --enable-artifact-builds" >> "$FIREFOX_DIR/mozconfig"
else
  cp "$MACOS_DIR/mozconfig-macos" "$FIREFOX_DIR/mozconfig"
fi

if ! git -C "$FIREFOX_DIR" apply --reverse --check "$WINTER_DIR/patches/loom.patch" >/dev/null 2>&1; then
  git -C "$FIREFOX_DIR" checkout HEAD -- .
  git -C "$FIREFOX_DIR" apply --whitespace=nowarn "$WINTER_DIR/patches/loom.patch"
fi

echo "[4/5] Winter Edition overlay, branding PNG'ler ve LoomWinter.icns kopyalaniyor..."
cp -Rf "$WINTER_DIR/overlay/"* "$FIREFOX_DIR/"
cp -f "$MACOS_DIR/LoomWinter.icns" "$FIREFOX_DIR/browser/branding/unofficial/firefox.icns"
cp -f "$MACOS_DIR/LoomWinter.icns" "$FIREFOX_DIR/browser/branding/unofficial/document.icns"

if [ "$DO_PACKAGE" = true ]; then
  echo "[5/5] Derleme ve .app / .dmg paketleme baslatiliyor..."
  cd "$FIREFOX_DIR"
  if [ "$ARTIFACT_MODE" = true ]; then
    "$PY312" ./mach --no-interactive bootstrap --application-choice="Firefox for Desktop Artifact Mode" --no-system-changes || true
  fi
  "$PY312" ./mach build
  "$PY312" ./mach package

  DIST_DIR="$WINTER_DIR/obj-loom-winter-macos/dist"
  OUT_DIR="$WINTER_DIR/releases"
  mkdir -p "$OUT_DIR"

  # Locate produced .dmg or create a clean Applications-linked .dmg from the .app bundle
  DMG_FOUND="$(find "$DIST_DIR" -maxdepth 1 -name '*.dmg' | head -n 1 || true)"
  FINAL_DMG="$OUT_DIR/Loom-Browser-Winter-Edition-2026-macos-${ARCH}.dmg"
  if [ -n "$DMG_FOUND" ] && [ -f "$DMG_FOUND" ]; then
    cp -f "$DMG_FOUND" "$FINAL_DMG"
  else
    APP_FOUND="$(find "$DIST_DIR" -maxdepth 2 -name '*.app' | head -n 1 || true)"
    if [ -n "$APP_FOUND" ] && [ -d "$APP_FOUND" ]; then
      STAGE_DMG="$DIST_DIR/_dmg_stage"
      rm -rf "$STAGE_DMG"
      mkdir -p "$STAGE_DMG"
      cp -R "$APP_FOUND" "$STAGE_DMG/Loom Browser Winter Edition.app"
      cp -f "$MACOS_DIR/LoomWinter.icns" "$STAGE_DMG/Loom Browser Winter Edition.app/Contents/Resources/firefox.icns"
      ln -s /Applications "$STAGE_DMG/Applications"
      hdiutil create -volname "Loom Winter Edition" -srcfolder "$STAGE_DMG" -ov -format UDZO "$FINAL_DMG"
      rm -rf "$STAGE_DMG"
    fi
  fi

  if [ -f "$FINAL_DMG" ]; then
    shasum -a 256 "$FINAL_DMG" | awk -v name="$(basename "$FINAL_DMG")" '{print $1 "  " name}' > "${FINAL_DMG}.sha256"
    echo ""
    echo "Basarili! macOS DMG hazir: $FINAL_DMG"
  fi
else
  cat <<EOF

Loom Browser Winter Edition (macOS $ARCH) derlemeye hazir!
Derleyip .dmg olusturmak icin:
  "$MACOS_DIR/setup-macos.sh" --artifact --package
EOF
fi
