#!/usr/bin/env bash
# Double-click on macOS Finder to build & package Loom Browser Winter Edition (.dmg)
set -euo pipefail
DIR="$(cd "$(dirname "$0")" && pwd)"
chmod +x "$DIR/setup-macos.sh"
"$DIR/setup-macos.sh" --artifact --package
