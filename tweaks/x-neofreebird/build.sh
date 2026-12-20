#!/usr/bin/env bash
# Usage: build.sh <src-dir> <out-dir>   (THEOS must be set; runs on macos-15)
set -euo pipefail
SRC="${1:?src dir}"; OUT="${2:?out dir}"
: "${THEOS:?}"
cd "$SRC"

# Tools: GNU make 4 (Theos), dpkg-deb (packaging), ldid are installed here / by tools/setup-theos.sh.
brew list make >/dev/null 2>&1 || brew install make
brew list dpkg >/dev/null 2>&1 || brew install dpkg
brew list ldid >/dev/null 2>&1 || brew install ldid
export PATH="$(brew --prefix make)/libexec/gnubin:$PATH"

# The submodules recorded by the pinned commit must be present.
for p in deps/flex/upstream/Classes deps/CallessKit/Tweak.x deps/ffmpeg-kit-next/upstream/apple/src/FFmpegKit.m; do
  test -e "$p" || { echo "submodule content missing: $p"; exit 1; }
done

# The sources use iOS 26 APIs (UIGlassEffect): pick the newest Xcode on the runner that has an iPhoneOS 26+ SDK.
echo "Xcode installs:"; ls -d /Applications/Xcode*.app || true
for x in $(ls -d /Applications/Xcode_*.app 2>/dev/null | sort -V -r); do
  sdk="$(ls -d "$x"/Contents/Developer/Platforms/iPhoneOS.platform/Developer/SDKs/iPhoneOS[0-9]*.sdk 2>/dev/null | sort -V | tail -1 || true)"
  v="${sdk##*/iPhoneOS}"; v="${v%.sdk}"
  if [ -n "$sdk" ] && [ "${v%%.*}" -ge 26 ]; then
    sudo xcode-select -s "$x/Contents/Developer"; break
  fi
done
SDKVER="$(xcrun --sdk iphoneos --show-sdk-version)"
echo "Using Xcode: $(xcode-select -p), iPhoneOS SDK $SDKVER"
for mk in Makefile deps/flex/Makefile deps/CallessKit/Makefile; do
  sed -i '' "s/^TARGET.*$/TARGET := iphone:clang:${SDKVER}:15.0/" "$mk"
done

# FFmpeg + OpenSSL + ffmpeg-kit wrapper from source (pinned by the patch), as upstream's build.sh does.
export BUILD_DIR="${RUNNER_TEMP:-$(mktemp -d)}/ffmpeg-build"
deps/ffmpeg-kit-next/build-ffmpeg.sh
test -f deps/ffmpeg-kit-next/build/lib/libffmpegkit.a

# Release rootless package (upstream's --rootless mode without the debug suffix).
rm -rf .theos
export THEOS_PACKAGE_SCHEME=rootless
make clean || true
make package FINALPACKAGE=1

ls -la packages
cp packages/*.deb "$OUT/"
