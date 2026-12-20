#!/usr/bin/env bash
# Installs Theos, the iPhoneOS 16.5 SDK and (on Linux) the iOS toolchain, all pinned.
# Usage: tools/setup-theos.sh <theos-dir>
set -euo pipefail
THEOS_DIR="${1:?theos dir}"
THEOS_COMMIT="bdd2cd1d2fb7b749d43e4bd97df2e36fa2343bdd"      # theos/theos master, 2026-12-17
SDKS_COMMIT="0222fd5413cf4b9af096f37b4621afa2688572f7"       # theos/sdks master, 2024-11-23
SDK_NAME="iPhoneOS16.5.sdk"
TOOLCHAIN_URL="https://github.com/L1ghtmann/llvm-project/releases/download/test-210562a/iOSToolchain-x86_64.tar.xz"
TOOLCHAIN_SHA256="a72a7a577e2fbe2838b6b5e9c72034fa7d114af96f0e1d4b016f18730ce4056e"

git init -q "$THEOS_DIR"
git -C "$THEOS_DIR" fetch -q --depth 1 https://github.com/theos/theos.git "$THEOS_COMMIT"
git -C "$THEOS_DIR" checkout -q FETCH_HEAD
test "$(git -C "$THEOS_DIR" rev-parse HEAD)" = "$THEOS_COMMIT"
git -C "$THEOS_DIR" submodule update -q --init --recursive --depth 1

sdks="$(mktemp -d)"
git init -q "$sdks"
git -C "$sdks" sparse-checkout set --no-cone "/$SDK_NAME/"
git -C "$sdks" fetch -q --depth 1 --filter=blob:none https://github.com/theos/sdks.git "$SDKS_COMMIT"
git -C "$sdks" checkout -q FETCH_HEAD
test "$(git -C "$sdks" rev-parse HEAD)" = "$SDKS_COMMIT"
mkdir -p "$THEOS_DIR/sdks"
mv "$sdks/$SDK_NAME" "$THEOS_DIR/sdks/"

if [ "$(uname -s)" = "Linux" ]; then
  sudo apt-get update -qq
  sudo apt-get install -y -qq build-essential fakeroot rsync curl perl git libxml2 libz3-dev zstd xz-utils
  tc="$(mktemp)"
  curl -fsSL -o "$tc" "$TOOLCHAIN_URL"
  echo "$TOOLCHAIN_SHA256  $tc" | sha256sum -c -
  mkdir -p "$THEOS_DIR/toolchain"
  tar -xJf "$tc" -C "$THEOS_DIR/toolchain/"
  test -x "$THEOS_DIR/toolchain/linux/iphone/bin/clang"
else
  brew list ldid >/dev/null 2>&1 || brew install ldid
  brew list make >/dev/null 2>&1 || brew install make
fi
echo "Theos ready at $THEOS_DIR ($THEOS_COMMIT, $SDK_NAME)"
