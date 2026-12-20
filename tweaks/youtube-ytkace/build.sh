#!/usr/bin/env bash
# Usage: build.sh <src-dir> <out-dir>   (THEOS must be set)
set -euo pipefail
SRC="${1:?src dir}"; OUT="${2:?out dir}"
: "${THEOS:?}"
FFMPEG_VERSION="8.1.2"
FFMPEG_SHA256="464beb5e7bf0c311e68b45ae2f04e9cc2af88851abb4082231742a74d97b524c"

cd "$SRC"
# 1. Do not trust the prebuilt static libraries in the repository: rebuild FFmpeg from the official source tarball.
mkdir -p .build/ffmpeg
curl -fsSL -o ".build/ffmpeg/ffmpeg-$FFMPEG_VERSION.tar.xz" "https://ffmpeg.org/releases/ffmpeg-$FFMPEG_VERSION.tar.xz"
echo "$FFMPEG_SHA256  .build/ffmpeg/ffmpeg-$FFMPEG_VERSION.tar.xz" | sha256sum -c -
rm -f Vendor/FFmpeg/lib/*.a
# The toolchain's ar/ranlib/nm/strip wrappers look for aarch64-apple-darwin14-* tools that are not installed: use the llvm tools.
TC="$THEOS/toolchain/linux/iphone/bin"
export TC_UTILS="$SRC/.build/tc"
mkdir -p "$TC_UTILS"
ln -sf "$TC/llvm-ar" "$TC_UTILS/ar"
ln -sf "$TC/llvm-ar" "$TC_UTILS/ranlib"
for t in nm strip; do
  if [ -x "$TC/llvm-$t" ]; then ln -sf "$TC/llvm-$t" "$TC_UTILS/$t"; else ln -sf "$(command -v llvm-$t || command -v $t)" "$TC_UTILS/$t"; fi
done
if ! FFMPEG_VERSION="$FFMPEG_VERSION" THEOS="$THEOS" SDK="$THEOS/sdks/iPhoneOS16.5.sdk" bash Scripts/build-ffmpeg.sh; then
  echo "---- FFmpeg configure log (tail) ----"
  tail -60 .build/ffmpeg/build-arm64/ffbuild/config.log || true
  ls "$THEOS/toolchain/linux/iphone/bin" | head -50
  exit 1
fi
for l in avformat avcodec avutil swscale; do test -s "Vendor/FFmpeg/lib/lib$l.a"; done

# 2. Release build, rootless scheme (like the upstream rootless package).
make clean
make package FINALPACKAGE=1 THEOS_PACKAGE_SCHEME=rootless DISABLE_ROOTLESS_COMPAT_WARNING=1

deb="$(ls packages/*.deb | head -1)"
version="$(awk '/^Version:/ {print $2}' control)"
cp "$deb" "$OUT/com.itzzace.ytkace_${version}_rootless.deb"
