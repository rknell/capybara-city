#!/usr/bin/env bash
set -euo pipefail

output_dir=$(realpath -m "${1:-builds/linux-release}")
staging=$(mktemp -d)
trap 'rm -rf -- "$staging"' EXIT
app_dir="$staging/CapybaraCity.AppDir"
mkdir -p "$app_dir/notices" "$output_dir"

"${GODOT_BIN:-godot}" --headless --path . --import
"${GODOT_BIN:-godot}" --headless --path . --export-release Linux "$app_dir/CapybaraCity.x86_64"
ln -s CapybaraCity.x86_64 "$app_dir/AppRun"
if [[ ! -f builds/movie-encoder/ffmpeg ]]; then
  bash .github/scripts/build-movie-encoder.sh linux builds/movie-encoder
fi
cp -a builds/movie-encoder "$app_dir/media"
chmod +x "$app_dir/media/ffmpeg"
cp LICENSE "$app_dir/LICENSE.txt"
cp launcher/notices/Godot-{LICENSE,COPYRIGHT}.txt "${APPIMAGE_RUNTIME_LICENSE:?}" "$app_dir/notices/"
if [[ -d assets/plot/sign-editor ]]; then
  cp assets/plot/sign-editor/{DejaVu-LICENSE,Pacifico-OFL}.txt "$app_dir/notices/"
fi
cp assets/ui/app-icon.png "$app_dir/capybara-city.png"
ln -s capybara-city.png "$app_dir/.DirIcon"
cat > "$app_dir/capybara-city.desktop" <<'EOF'
[Desktop Entry]
Type=Application
Name=Capybara City
Exec=CapybaraCity.x86_64
Icon=capybara-city
Categories=Game;Simulation;
Terminal=false
EOF

image="$output_dir/CapybaraCity-x86_64.AppImage"
update_info='gh-releases-zsync|rknell|capybara-city|latest|CapybaraCity-x86_64.AppImage.zsync'
cd "$output_dir"
APPIMAGE_EXTRACT_AND_RUN=1 ARCH=x86_64 "${APPIMAGETOOL_BIN:?}" --no-appstream \
  --runtime-file "${APPIMAGE_RUNTIME:?}" --updateinformation "$update_info" "$app_dir" "$image"
test "$("$image" --appimage-updateinformation)" = "$update_info"
test -s "$image.zsync"

log="$staging/game.log"
XDG_DATA_HOME="$staging/user-data" timeout 30s "$image" --appimage-extract-and-run --headless --log-file "$log" -- --smoke-test
if ! grep -q 'Godot Engine' "$log" || grep -q 'ERROR:' "$log"; then
  cat "$log"
  exit 1
fi
