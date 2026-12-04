"""Prepare an unpublished storefront build with its local purchase and relay settings."""
import argparse
import hashlib
import json
import re
import shutil
import subprocess
import tarfile
import tempfile
import urllib.request
from pathlib import Path
from urllib.parse import urlsplit

ROOT = Path(__file__).resolve().parents[2]
ARCHIVE = "godotsteam-g472-s165-gs424-templates.tar.xz"
SOURCE = "https://github.com/GodotSteam/GodotSteam/releases/download/v4.24/" + ARCHIVE
DIGEST = "195f7af8ff81f66d174c6d8cadce6fc2063838ae907fbc6999696884f9995df9"


def require(condition, error):
    if not condition:
        raise SystemExit(error)


def steam_templates(cache, target, temporary):
    cache.mkdir(parents=True, exist_ok=True)
    archive = cache / ARCHIVE
    if not archive.is_file():
        with tempfile.NamedTemporaryFile(dir=cache, delete=False) as download:
            with urllib.request.urlopen(SOURCE, timeout=90) as source:
                shutil.copyfileobj(source, download)
        Path(download.name).replace(archive)
    with archive.open("rb") as stream:
        require(hashlib.file_digest(stream, "sha256").hexdigest() == DIGEST, "GodotSteam template checksum mismatch")
    windows = target == "windows"
    platform = "win64" if windows else "linux64"
    binary = "godotsteam.472.template." + ("win64.exe" if windows else "x86_64")
    library = "steam_api64.dll" if windows else "libsteam_api.so"
    with tarfile.open(archive, "r:xz") as bundle:
        for name in (binary, library):
            member = bundle.getmember(platform+"/"+name)
            require(member.isfile(), "Expected a regular Steam runtime file")
            with bundle.extractfile(member) as source, (temporary/name).open("wb") as sink:
                shutil.copyfileobj(source, sink)
    (temporary/binary).chmod(0o755)
    return temporary/binary, temporary/library


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("platform", choices=["windows", "linux", "ipad"])
    parser.add_argument("--godot", default="godot")
    parser.add_argument("--output", type=Path, required=True)
    parser.add_argument("--relay", required=True, help="Public wss:// game relay")
    parser.add_argument("--steam-app", type=int)
    parser.add_argument("--steam-dlc", type=int)
    parser.add_argument("--template-cache", type=Path, default=Path.home()/".cache/capybara-city")
    parser.add_argument("--media", type=Path, help="Directory prepared by build-movie-encoder.sh")
    parser.add_argument("--apple-product")
    parser.add_argument("--apple-team")
    parser.add_argument("--apple-bundle")
    args = parser.parse_args()
    url = urlsplit(args.relay)
    require(url.scheme == "wss" and url.hostname and not url.username and not url.query and not url.fragment,
            "Supply the TLS relay URL without credentials or query parameters.")
    ios = args.platform == "ipad"
    if ios:
        require(all((args.apple_product, args.apple_team, args.apple_bundle)), "Supply the Apple product, team and bundle identifiers")
        require((ROOT/"addons/capy_movie_ios/capy_movie.gdextension").is_file(), "Build native/movie_media/build.sh on macOS first.")
    else:
        require(args.steam_app and args.steam_app > 0 and args.steam_dlc and args.steam_dlc > 0, "Supply the free base App ID and paid DLC App ID")
        encoder = "ffmpeg.exe" if args.platform == "windows" else "ffmpeg"
        require(args.media and (args.media/encoder).is_file(), "Supply the packaged movie encoder directory.")
    output = args.output.resolve()
    require(not output.exists() or (output.is_dir() and not any(output.iterdir())), "Use a new or empty depot directory.")
    output.mkdir(parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory(prefix="capy-store-") as staging:
        stage = Path(staging)
        for name in ("assets", "scripts", "scenes"):
            shutil.copytree(ROOT/name, stage/name)
        for name in ("project.godot","default_bus_layout.tres","LICENSE"):
            shutil.copy2(ROOT/name, stage/name)
        if ios:
            shutil.copytree(ROOT/"addons/capy_movie_ios",stage/"addons/capy_movie_ios")
        number = {"linux":0, "windows":1, "ipad":2}[args.platform]
        sections = re.split(r"(?=^\[preset\.\d+\]$)", (ROOT/"export_presets.cfg").read_text(), flags=re.M)
        preset = next(section for section in sections if section.startswith(f"[preset.{number}]"))
        preset = preset.replace(f"[preset.{number}", "[preset.0")
        preset = preset.replace('include_filter="','include_filter="store.cfg,',1)
        feature = "capy_apple" if ios else "capy_steam"
        preset = re.sub(r"^custom_features=.*\n", "", preset, flags=re.M)
        preset = preset.replace('runnable=true',f'runnable=true\ncustom_features="{feature}"',1)
        if ios:
            for key, value in (("app_store_team_id", args.apple_team), ("bundle_identifier",args.apple_bundle)):
                preset = re.sub(f'^application/{key}=.*$',f'application/{key}='+json.dumps(value),preset,flags=re.M)
            name, filename = "iPad", "CapybaraCity.xcodeproj"
            settings = "[apple]\nfull_product="+json.dumps(args.apple_product)+"\n"
        else:
            template, lib = steam_templates(args.template_cache, args.platform, stage)
            preset += '\ncustom_template/release='+json.dumps(str(template))+'\n'
            name = "Windows Desktop" if args.platform == "windows" else "Linux"
            filename = "CapybaraCityGame.exe" if args.platform == "windows" else "CapybaraCity.x86_64"
            settings = f"[steam]\napp_id={args.steam_app}\nfull_dlc={args.steam_dlc}\n"
        (stage/"export_presets.cfg").write_text(preset)
        (stage/"store.cfg").write_text(settings+'\n[coop]\nrelay='+json.dumps(args.relay)+'\n')
        subprocess.run([args.godot, "--headless", "--path", str(stage), "--import"], check=True)
        subprocess.run([args.godot, "--headless", "--path", str(stage), "--export-release", name, str(output/filename)], check=True)
        if not ios:
            shutil.copy2(lib, output/lib.name)
            shutil.copytree(args.media, output/"media")
            shutil.copytree(ROOT/"launcher/notices", output/"notices")
            for license_file in ("DejaVu-LICENSE.txt","Pacifico-OFL.txt"):
                shutil.copy2(ROOT/"assets/plot/sign-editor"/license_file,output/"notices"/license_file)
            shutil.copy2(ROOT/"assets/notices/GodotSteam-LICENSE.txt",output/"notices")
        shutil.copy2(ROOT/"LICENSE",output/"LICENSE.txt")

if __name__ == "__main__":
    main()
