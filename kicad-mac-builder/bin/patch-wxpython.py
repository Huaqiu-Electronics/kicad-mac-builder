#!/usr/bin/env python3
"""Make wxPython's etg scripts tolerate items that newer doxygen drops.

Phoenix pins doxygen 1.9.1 to generate the XML that `etg` parses.  With doxygen
>= 1.10 identical typedefs declared in several headers are de-duplicated, so e.g.
wxPGSortCallback (declared both in interface/wx/propgrid/propgriddefs.h and
propgrid.h) only ends up under propgrid.h.  etg/propgriddefs.py then aborts with

    ExtractorError: Unable to find item named 'wxPGSortCallback'

The tweak only *ignores* that item, so skipping it when it is absent is a no-op.

The rewrite is idempotent: it normalises whatever wrapper is already around the
wxPGSortCallback line into one canonical try/except block.

Usage: patch-wxpython.py <wxpython-source-dir>
"""

import os
import sys

TARGET = "module.find('wxPGSortCallback').ignore()"
CANONICAL = [
    "    try:",
    "        module.find('wxPGSortCallback').ignore()",
    "    except Exception:",
    "        pass  # doxygen >= 1.10 de-duplicates this typedef into propgrid.h",
]


def is_wrapper(line: str) -> bool:
    s = line.strip()
    return (
        s == "try:"
        or s.startswith("except")
        or s.startswith("pass")
        or s.startswith("#")
        or s == TARGET
    )


def main() -> int:
    root = sys.argv[1] if len(sys.argv) > 1 else "."
    path = os.path.join(root, "etg", "propgriddefs.py")
    if not os.path.exists(path):
        print("patch-wxpython: %s not found, nothing to do" % path)
        return 0

    with open(path, encoding="utf-8") as f:
        lines = f.read().splitlines()

    hits = [i for i, l in enumerate(lines) if TARGET in l]
    if not hits:
        print("patch-wxpython: target line not found, leaving file alone")
        return 0

    first, last = hits[0], hits[-1]
    start = first
    while start > 0 and is_wrapper(lines[start - 1]):
        start -= 1
    end = last
    while end + 1 < len(lines) and is_wrapper(lines[end + 1]):
        end += 1

    new_lines = lines[:start] + CANONICAL + lines[end + 1:]
    if new_lines == lines:
        print("patch-wxpython: already patched")
        return 0

    with open(path, "w", encoding="utf-8") as f:
        f.write("\n".join(new_lines) + "\n")
    print("patch-wxpython: normalised etg/propgriddefs.py")
    return 0


if __name__ == "__main__":
    sys.exit(main())