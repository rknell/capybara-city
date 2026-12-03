#!/usr/bin/env bash
# Run before Godot imports/exports the iPad project on a Mac with Xcode and SCons.
set -euo pipefail
root=$(cd "$(dirname "$0")/../.." && pwd)
work="$root/builds/ios-movie-build"
output="$root/addons/capy_movie_ios"
cpp="$work/godot-cpp"
revision=e83fd0904c13356ed1d4c3d09f8bb9132bdc6b77
mkdir -p "$work" "$output"
if [[ ! -d "$cpp/.git" ]]; then
  git clone --quiet https://github.com/godotengine/godot-cpp.git "$cpp"
fi
git -C "$cpp" checkout --quiet --detach "$revision"
xcrun --sdk macosx clang -dynamiclib -arch arm64 -arch x86_64 -mmacosx-version-min=12.0 -fvisibility=hidden   -I"$cpp/gdextension" "$root/native/movie_media/editor_stub.c" -o "$output/editor_stub.dylib"
for target in iphoneos iphonesimulator; do
  sim=no
  triple=arm64-apple-ios18.0
  [[ $target == iphoneos ]] || { sim=yes; triple=arm64-apple-ios18.0-simulator; }
  (cd "$cpp" && scons -j"$(sysctl -n hw.logicalcpu)" platform=ios arch=arm64 ios_simulator="$sim" ios_min_version=18.0 target=template_release build_profile="$root/native/movie_media/profile.json")
  sdk=$(xcrun --sdk "$target" --show-sdk-path)
  xcrun --sdk "$target" clang++ -std=c++17 -O2 -fobjc-arc -fmodules -fvisibility=hidden -target "$triple" -isysroot "$sdk" \
    -I"$cpp/include" -I"$cpp/gen/include" -I"$cpp/gdextension" -c "$root/native/movie_media/writer.mm" -o "$work/writer-$target.o"
  xcrun --sdk "$target" swiftc -parse-as-library -swift-version 5 -O -target "$triple" -sdk "$sdk" -emit-object \
    "$root/native/movie_media/Purchases.swift" -o "$work/purchases-$target.o"
  if [[ $sim == yes ]]; then
    archive=$(find "$cpp/bin" -name '*ios*template_release*simulator*.a' -print -quit)
  else
    archive=$(find "$cpp/bin" -name '*ios*template_release*.a' ! -name '*simulator*' -print -quit)
  fi
  mkdir -p "$work/$target"
  xcrun libtool -static -o "$work/$target/libcapy_movie.a" "$work/writer-$target.o" "$work/purchases-$target.o" "$archive"
done
rm -rf -- "$output/libcapy_movie.xcframework"
xcodebuild -create-xcframework -library "$work/iphoneos/libcapy_movie.a" -library "$work/iphonesimulator/libcapy_movie.a" -output "$output/libcapy_movie.xcframework"
cat > "$output/capy_movie.gdextension" <<'MANIFEST'
[configuration]
entry_symbol = "capy_movie_media_init"
compatibility_minimum = "4.5"

[libraries]
macos.editor = "res://addons/capy_movie_ios/editor_stub.dylib"
ios = "res://addons/capy_movie_ios/libcapy_movie.xcframework"
MANIFEST
