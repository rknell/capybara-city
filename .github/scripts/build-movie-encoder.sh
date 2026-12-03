#!/usr/bin/env bash
# Build the two offline codecs from pinned source. Runtime needs no downloads.
set -euo pipefail
platform=${1:?linux or windows}
output=$(realpath -m "${2:?output directory}")
recipe=$(realpath "${BASH_SOURCE[0]}")
work=$(mktemp -d)
trap 'rm -rf -- "$work"' EXIT
mkdir -p "$output" "$output/sources"
cd "$work"
fetch() {
  if [[ -f "${CAPY_MEDIA_SOURCE_CACHE:-/nonexistent}/$1" ]]; then
    cp "$CAPY_MEDIA_SOURCE_CACHE/$1" .
  else
    curl -fLsS --retry 3 "$2" -o "$1"
  fi
}
fetch ffmpeg-7.1.3.tar.xz https://ffmpeg.org/releases/ffmpeg-7.1.3.tar.xz
fetch openh264-2.6.0.tar.gz https://codeload.github.com/cisco/openh264/tar.gz/refs/tags/v2.6.0
sha256sum --check <<'SUMS'
f0bf043299db9e3caacb435a712fc541fbb07df613c4b893e8b77e67baf3adbe  ffmpeg-7.1.3.tar.xz
558544ad358283a7ab2930d69a9ceddf913f4a51ee9bf1bfb9e377322af81a69  openh264-2.6.0.tar.gz
SUMS
cp ffmpeg-7.1.3.tar.xz "$output/sources/"
cp "$recipe" "$output/sources/build-movie-encoder.sh"
tar -xf ffmpeg-7.1.3.tar.xz
tar -xf openh264-2.6.0.tar.gz
# The upstream test videos account for most of the archive and are not linked.
tar --exclude='openh264-2.6.0/res' -cJf "$output/sources/openh264-code-2.6.0.tar.xz" openh264-2.6.0
prefix="$work/install"
jobs=${CAPY_BUILD_JOBS:-4}
cc=gcc
cxx=g++
ar=ar
os=linux
suffix=
cross_args=()
case "$platform" in
  windows)
    cc=x86_64-w64-mingw32-gcc-posix
    cxx=x86_64-w64-mingw32-g++-posix
    ar=x86_64-w64-mingw32-ar
    os=mingw_nt
    suffix=.exe
    cross_args=(--enable-cross-compile --target-os=mingw32 --arch=x86_64 --cross-prefix=x86_64-w64-mingw32- --cc="$cc" --cxx="$cxx")
    ;;
  linux) ;;
  *) exit 2 ;;
esac
make -C openh264-2.6.0 -j"$jobs" install-static OS="$os" ARCH=x86_64 CC="$cc" CXX="$cxx" AR="$ar" USE_ASM=Yes PREFIX="$prefix"
cd ffmpeg-7.1.3
PKG_CONFIG_LIBDIR="$prefix/lib/pkgconfig" ./configure "${cross_args[@]}" --pkg-config=pkg-config --pkg-config-flags=--static \
  --extra-cflags="-I$prefix/include" --extra-ldflags="-L$prefix/lib -static" --extra-libs="-lstdc++ -lpthread" \
  --disable-autodetect --disable-network --disable-everything --disable-doc --disable-debug --disable-ffplay --disable-ffprobe \
  --enable-libopenh264 --enable-ffmpeg --enable-protocol=file,pipe \
  --enable-demuxer=rawvideo,wav --enable-decoder=rawvideo,pcm_s16le --enable-encoder=libopenh264,aac \
  --enable-muxer=mp4 --enable-filter=scale,format,aformat,aresample,trim,atrim,null,anull,buffer,buffersink,abuffer,abuffersink
make -j"$jobs" "ffmpeg$suffix"
cp "ffmpeg$suffix" "$output/"
cp COPYING.LGPLv2.1 "$output/FFmpeg-LICENSE.txt"
cp "$work/openh264-2.6.0/LICENSE" "$output/OpenH264-LICENSE.txt"
