#!/usr/bin/env bash
# Builds Infinitok (rootful package, the scheme upstream injects into its IPA) and copies
# the .deb and the plain dylib to <out-dir>. Mirrors "Build tweak + resource bundle (rootful)"
# of upstream's .github/workflows/build-and-inject.yml, without its upload/IPA steps.
# Usage: build.sh <src-dir> <out-dir>   ($THEOS must be set)
set -euo pipefail
SRC="$(cd "${1:?src dir}" && pwd)"; OUT="$(cd "${2:?out dir}" && pwd)"
: "${THEOS:?THEOS not set}"
cd "$SRC"
make clean
make package FINALPACKAGE=1
deb="$(ls packages/*.deb | head -n1)"
test -n "$deb"
cp "$deb" "$OUT/"
# plain dylib (no resource bundle: use the .deb unless the bundle is installed separately)
dylib="$(find .theos/obj -name Infinitok.dylib -type f | head -n1)"
if [ -n "$dylib" ]; then cp "$dylib" "$OUT/Infinitok.dylib"; else echo "note: no Infinitok.dylib found in .theos/obj"; fi
ls -la "$OUT"
