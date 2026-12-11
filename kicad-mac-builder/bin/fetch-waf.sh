#!/bin/bash

# ---------------------------------------------------------------------------
# fetch-waf.sh — make sure wxPython's pinned waf is available locally.
#
# wxPython's build.py looks for bin/waf-<version> and, when it is missing, tries
# to download it from wxpython.org — which no longer serves the file:
#     ERROR: Unable to download https://wxpython.org/Phoenix/tools/waf-2.0.24.bz2
# waf.io still hosts the plain script, so fetch it from there instead.
#
# Usage: fetch-waf.sh <wxpython-source-dir>
# ---------------------------------------------------------------------------

set -euo pipefail

SRC_DIR="${1:-.}"
OUT="${SRC_DIR}/bin/waf-2.0.24"

if [ -x "${OUT}" ]; then
    echo "[fetch-waf] already present: ${OUT}"
    exit 0
fi

mkdir -p "${SRC_DIR}/bin"
echo "[fetch-waf] downloading ${OUT}"
curl -sSL --fail --max-time 300 -o "${OUT}" https://waf.io/waf-2.0.24
chmod +x "${OUT}"
echo "[fetch-waf] done"