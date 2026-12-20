#!/usr/bin/env bash
# Rootless TwitchAdBlock package, same make invocation as upstream's `build.sh --debs`
# (rootless half), without the IPA steps. Needs Theos (THEOS) and Python 3.
# Usage: build.sh <src-dir> <out-dir>
set -euo pipefail
SRC="${1:?src dir}"; OUT="${2:?out dir}"
: "${THEOS:?THEOS not set}"
mkdir -p "$OUT"
cd "$SRC"
# fishhook is a submodule: fetch-source.sh normally initialises it; make sure it is there.
[ -f fishhook/fishhook.c ] || git submodule update --init --recursive --depth 1
# Secrets.h (the author's private proxy keys) is intentionally absent; make sure nothing supplies it.
test ! -e Secrets.h
make clean >/dev/null 2>&1 || true
make package FINALPACKAGE=1 THEOS_PACKAGE_SCHEME=rootless
shopt -s nullglob
debs=(packages/*_iphoneos-arm64.deb)
[ ${#debs[@]} -eq 1 ] || { echo "expected one rootless .deb, got: ${debs[*]:-none}"; ls -la packages || true; exit 1; }
cp "${debs[0]}" "$OUT/"
ls -la "$OUT"
