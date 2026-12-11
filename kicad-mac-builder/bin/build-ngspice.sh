#!/bin/bash

# ---------------------------------------------------------------------------
# build-ngspice.sh — build ngspice with bison >= 3 on macOS.
#
# ngspice 44 feeds its .y grammars through automake's ylwrap with
# AM_YFLAGS=-d.  With bison >= 3 that path leaves the generated header as
# `<name>.tab.h`, while ngspice's sources include `<name>.h`, so the build dies
# with e.g.:
#     parse.c:21:10: fatal error: 'parse-bison.h' file not found
#     inpptree.c:18:10: fatal error: 'inpptree-parser.h' file not found
#
# Running bison ourselves with an explicit `-o <name>.c` makes bison emit
# `<name>.c` + `<name>.h` (header = output basename + .h).  The generated files
# are then newer than the .y, so make leaves them alone and the rest of the
# build proceeds normally.  Existing pre-generated sources are respected: a
# grammar is only processed when its .c or .h is missing.
#
# Invoked from kicad-mac-builder/ngspice.cmake as:
#     build-ngspice.sh <make> <path-prefix>
# with cwd = ngspice source root (BUILD_IN_SOURCE 1).
# ---------------------------------------------------------------------------

set -euo pipefail

MAKE_BIN="${1:-make}"
PATH_PREFIX="${2:-}"

if [ -n "${PATH_PREFIX}" ]; then
    export PATH="${PATH_PREFIX}:${PATH}"
fi

echo "[build-ngspice] using $(command -v bison) ($(bison --version | head -n1))"

while IFS= read -r grammar; do
    base="${grammar%.y}"
    if [ -f "${base}.c" ] && [ -f "${base}.h" ]; then
        continue
    fi
    echo "[build-ngspice] pre-generating ${base}.c/.h from ${grammar}"
    bison -d -o "${base}.c" "${grammar}"
    if [ ! -f "${base}.h" ]; then
        echo "[build-ngspice] ERROR: bison did not produce ${base}.h" >&2
        exit 1
    fi
    touch "${base}.c" "${base}.h"
done < <(find src -name '*.y' | sort)

exec "${MAKE_BIN}" "${@:3}"