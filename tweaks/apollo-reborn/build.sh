#!/usr/bin/env bash
# Builds the rootless Apollo Reborn package the way the upstream release workflow does
# (make package FINALPACKAGE=1 THEOS_PACKAGE_SCHEME=rootless), minus the IPA steps.
# Usage: build.sh <src-dir> <out-dir>   (THEOS must be set; macOS runner)
set -euo pipefail
SRC="${1:?src dir}"; OUT="${2:?out dir}"
: "${THEOS:?THEOS not set}"
mkdir -p "$OUT"

# dpkg-deb for packaging; GNU make like upstream (brew's gnubin).
brew list dpkg >/dev/null 2>&1 || brew install dpkg
brew list make >/dev/null 2>&1 || brew install make
export PATH="$(brew --prefix make)/libexec/gnubin:$PATH"

# The Makefile pins the iOS 26.0 SDK (upstream: Xcode 26.0.1). Pick an Xcode that ships it.
echo "Installed Xcodes:"; ls -d /Applications/Xcode*.app || true
xc=""
for cand in /Applications/Xcode_26.0.1.app /Applications/Xcode_26.0.app /Applications/Xcode_26*.app; do
  [ -d "$cand" ] || continue
  if [ -d "$cand/Contents/Developer/Platforms/iPhoneOS.platform/Developer/SDKs/iPhoneOS26.0.sdk" ] \
     || [ "$(readlink "$cand/Contents/Developer/Platforms/iPhoneOS.platform/Developer/SDKs/iPhoneOS.sdk" 2>/dev/null)" = "iPhoneOS26.0.sdk" ]; then
    xc="$cand"; break
  fi
done
extra=()
if [ -z "$xc" ]; then
  # Fallback: newest installed Xcode 26.x, built against its own SDK (device floor iOS 15, allowed by the Makefile).
  xc="$(ls -d /Applications/Xcode_26*.app | sort -V | tail -1)"
  sdkver="$(basename "$(readlink -f "$xc/Contents/Developer/Platforms/iPhoneOS.platform/Developer/SDKs/iPhoneOS.sdk")" .sdk | sed 's/iPhoneOS//')"
  echo "iOS 26.0 SDK not found; falling back to SDK $sdkver in $xc"
  extra=(APOLLO_DEVICE_SDK="$sdkver" APOLLO_DEVICE_DEPLOY=15.0)
fi
sudo xcode-select -s "$xc"
echo "Using $xc"; xcodebuild -version; swift --version

cd "$SRC"
make package FINALPACKAGE=1 THEOS_PACKAGE_SCHEME=rootless ${extra[@]+"${extra[@]}"}

shopt -s nullglob
debs=(packages/*-arm64.deb)
[ ${#debs[@]} -eq 1 ] || { echo "expected exactly one rootless .deb, got: ${debs[*]:-none}"; ls -la packages || true; exit 1; }
d="${debs[0]}"
cp "$d" "$OUT/$(basename "${d%-arm64.deb}")-arm64_rootless.deb"
ls -la "$OUT"
