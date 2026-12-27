#!/usr/bin/env bash
# Loom Browser — Winter Edition Standalone Linux Build & Package Script (by Edap Digital)
# Builds a completely independent "Loom Browser Winter Edition" app (separate from regular Loom).
set -euo pipefail

LINUX_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
WINTER_DIR="$(cd "$LINUX_DIR/.." && pwd)"
source "$WINTER_DIR/gecko.env"

ARTIFACT_MODE=false
DO_PACKAGE=false
for arg in "$@"; do
  [[ "$arg" == "--artifact" ]] && ARTIFACT_MODE=true
  [[ "$arg" == "--package" ]] && DO_PACKAGE=true
done

if ! command -v uv >/dev/null 2>&1; then
  echo "uv bulunamadi. Kurulum: curl -LsSf https://astral.sh/uv/install.sh | sh" >&2
  exit 1
fi

echo "[1/4] Python 3.12 (uv) hazirlaniyor..."
uv python install 3.12
PY312="$(uv python find 3.12)"

FIREFOX_DIR="$WINTER_DIR/firefox-linux"
if [[ ! -d "$FIREFOX_DIR/.git" ]]; then
  echo "[2/4] Gecko kaynak kodu indiriliyor (commit: ${GECKO_COMMIT:-HEAD})..."
  mkdir -p "$FIREFOX_DIR"
  git -C "$FIREFOX_DIR" init
  git -C "$FIREFOX_DIR" remote add origin "$GECKO_REPO"
  if git -C "$FIREFOX_DIR" fetch --depth 1 origin "$GECKO_COMMIT"; then
    git -C "$FIREFOX_DIR" checkout FETCH_HEAD
  else
    rm -rf "$FIREFOX_DIR"
    git clone --depth 1 "$GECKO_REPO" "$FIREFOX_DIR"
  fi
fi

echo "[3/4] Standalone Linux Winter Edition mozconfig & yamasi uygulanıyor..."
if [[ "$ARTIFACT_MODE" == true ]]; then
  grep -Ev -- "--enable-optimize|MOZ_APP_NAME=" "$LINUX_DIR/mozconfig-linux" > "$FIREFOX_DIR/mozconfig"
  echo "ac_add_options --enable-artifact-builds" >> "$FIREFOX_DIR/mozconfig"
else
  cp "$LINUX_DIR/mozconfig-linux" "$FIREFOX_DIR/mozconfig"
fi

if ! git -C "$FIREFOX_DIR" apply --reverse --check "$WINTER_DIR/patches/loom.patch" >/dev/null 2>&1; then
  git -C "$FIREFOX_DIR" checkout HEAD -- .
  git -C "$FIREFOX_DIR" apply --whitespace=nowarn "$WINTER_DIR/patches/loom.patch"
fi

echo "[4/4] Winter Edition overlay & Linux PNG ikonlari kopyalaniyor..."
cp -rf "$WINTER_DIR/overlay/"* "$FIREFOX_DIR/"

if [[ "$DO_PACKAGE" == true ]]; then
  cd "$FIREFOX_DIR"
  if [[ "$ARTIFACT_MODE" == true ]]; then
    "$PY312" ./mach --no-interactive bootstrap --application-choice="Firefox for Desktop Artifact Mode" --no-system-changes || true
  fi
  "$PY312" ./mach build
  "$PY312" ./mach package

  DIST_DIR="$WINTER_DIR/obj-loom-winter-linux/dist"
  OUT_DIR="$WINTER_DIR/releases"
  mkdir -p "$OUT_DIR"
  TAR_FOUND="$(find "$DIST_DIR" -maxdepth 1 \( -name '*.tar.xz' -o -name '*.tar.bz2' \) | head -n 1 || true)"
  if [[ -n "$TAR_FOUND" && -f "$TAR_FOUND" ]]; then
    EXT="${TAR_FOUND##*.tar.}"
    FINAL_TAR="$OUT_DIR/Loom-Browser-Winter-Edition-2026-linux-x86_64.tar.${EXT}"
    cp -f "$TAR_FOUND" "$FINAL_TAR"
    sha256sum "$FINAL_TAR" | awk -v name="$(basename "$FINAL_TAR")" '{print $1 "  " name}' > "${FINAL_TAR}.sha256"
    echo "Linux Winter Edition paketi olusturuldu: $FINAL_TAR"
  fi
else
  cat <<EOF

Loom Browser Winter Edition (Standalone Linux) derlemeye hazir!
Siradaki komutlar:
  cd "$FIREFOX_DIR"
  \$(uv python find 3.12) ./mach build
  \$(uv python find 3.12) ./mach package
EOF
fi
