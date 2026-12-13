#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-2.0-or-later
# M4++ macOS .app bundle launcher (invokes native binary or Wine runtime seamlessly)
set -euo pipefail

SELF_DIR="$(cd "$(dirname "$0")" && pwd)"
RES_DIR="$(cd "$SELF_DIR/../Resources" && pwd)"

if [ -x "$RES_DIR/bin/M4++" ]; then
  exec "$RES_DIR/bin/M4++" "$@"
elif [ -f "$RES_DIR/M4++.exe" ] && command -v wine >/dev/null 2>&1; then
  exec wine "$RES_DIR/M4++.exe" "$@"
else
  open "$RES_DIR/Help/userguide.htm" || true
fi
