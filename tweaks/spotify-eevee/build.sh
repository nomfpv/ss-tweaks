#!/usr/bin/env bash
# Builds the rootless EeveeSpotify package like upstream's builddeb.yml (rootless job):
#   1. EeveeSwiftProtobuf.framework from apple/swift-protobuf 1.29.0 (pinned to its commit)
#   2. make package FINALPACKAGE=1 THEOS_PACKAGE_SCHEME=rootless
# The upstream unit-test steps and the RootHide variant are left out.
# Usage: build.sh <src-dir> <out-dir>   (THEOS must be set; macOS runner)
set -euo pipefail
SRC="${1:?src dir}"; OUT="${2:?out dir}"
: "${THEOS:?THEOS not set}"
mkdir -p "$OUT"

brew list dpkg >/dev/null 2>&1 || brew install dpkg
brew list make >/dev/null 2>&1 || brew install make
brew list ldid >/dev/null 2>&1 || brew install ldid
export PATH="$(brew --prefix make)/libexec/gnubin:$PATH"

# Upstream builds with Xcode 26.3.0; use it, else the newest Xcode 26.x.
echo "Installed Xcodes:"; ls -d /Applications/Xcode*.app || true
xc=""
for cand in /Applications/Xcode_26.3.0.app /Applications/Xcode_26.3.app; do [ -d "$cand" ] && { xc="$cand"; break; }; done
[ -n "$xc" ] || xc="$(ls -d /Applications/Xcode_26*.app | sort -V | tail -1)"
sudo xcode-select -s "$xc"
echo "Using $xc"; xcodebuild -version; swift --version

# The karaoke shader needs Apple's Metal toolchain (a separate Xcode component on Xcode 26).
if ! xcrun -sdk iphoneos metal --version >/dev/null 2>&1; then
  echo "Metal toolchain missing, downloading the Apple component"
  xcodebuild -downloadComponent MetalToolchain
fi
xcrun -sdk iphoneos metal --version

export THEOS_PACKAGE_SCHEME=rootless
# apple/swift-protobuf 1.29.0, pinned by commit (upstream script clones the tag).
SPB="$RUNNER_TEMP/swiftprotobuf-build"
rm -rf "$SPB"; git init -q "$SPB"
git -C "$SPB" fetch -q --depth 1 https://github.com/apple/swift-protobuf.git d72aed98f8253ec1aa9ea1141e28150f408cf17f
git -C "$SPB" checkout -q FETCH_HEAD
test "$(git -C "$SPB" rev-parse HEAD)" = "d72aed98f8253ec1aa9ea1141e28150f408cf17f"

cd "$SRC"
SRC_DIR="$SPB" SWIFTPROTOBUF_VERSION=1.29.0 Tools/SwiftProtobufBuild/build-eeveeswiftprotobuf.sh

make clean || true
make package FINALPACKAGE=1 THEOS_PACKAGE_SCHEME=rootless \
  REPO_SLUG=SideloadLabs/EeveeSpotifyReincarnated BRANCH_NAME=Master

shopt -s nullglob
debs=(packages/*.deb)
[ ${#debs[@]} -eq 1 ] || { echo "expected one .deb, got: ${debs[*]:-none}"; ls -la packages || true; exit 1; }
cp "${debs[0]}" "$OUT/"
dpkg-deb --info "${debs[0]}"
dpkg-deb --contents "${debs[0]}"
ls -la "$OUT"
