#!/usr/bin/env python3
"""Validate known PNG sizes, inventory files and make a local review ZIP."""
import hashlib
import json
from pathlib import Path
import struct
import zipfile

PACK = Path(__file__).resolve().parents[1]
EXPECTED = {
    "header": (920, 430), "small": (462, 174), "main": (1232, 706),
    "vertical": (748, 896), "library-capsule": (600, 900),
    "library-header": (920, 430), "library-hero": (3840, 1240),
    "library-logo": (1280, 720),
}

def png_size(path):
    data = path.read_bytes()
    if data[:8] != b"\x89PNG\r\n\x1a\n":
        raise ValueError(f"Not a PNG: {path}")
    return struct.unpack(">II", data[16:24])

for name, size in EXPECTED.items():
    path = PACK / "assets/capsules" / f"{name}.png"
    if png_size(path) != size:
        raise ValueError(f"Unexpected dimensions: {path}")
for path in (PACK / "assets/screenshots").glob("*.png"):
    width, height = png_size(path)
    if width < 1280 or height < 720:
        raise ValueError(f"Unexpected screenshot dimensions: {path}")
short = (PACK / "store-short-description.txt").read_text().strip()
if len(short) > 300 or "\n" in short:
    raise ValueError("Short description must be one line and at most 300 characters")
records = []
for path in sorted((PACK / "assets").rglob("*")):
    if not path.is_file():
        continue
    data = path.read_bytes()
    record = {"file": path.relative_to(PACK).as_posix(), "bytes": len(data),
              "sha256": hashlib.sha256(data).hexdigest()}
    if path.suffix == ".png":
        record["dimensions"] = png_size(path)
    record["status"] = "existing_launch_source" if "launch-page" in path.parts or path.stem.startswith("launch-") else "review_candidate"
    if "key-art" in path.parts:
        record["provenance"] = "Built-in ImageGen; references: existing boot splash and app icon; promotional art only"
    records.append(record)
manifest = {"prepared": "2026-12-02", "release_type": "full_release",
            "short_description_characters": len(short), "assets": records}
(PACK / "asset-manifest.json").write_text(json.dumps(manifest, indent=2) + "\n")
archive = PACK / "Capybara-City-Steam-Review-Pack.zip"
with zipfile.ZipFile(archive, "w", zipfile.ZIP_DEFLATED) as output:
    for path in sorted(PACK.rglob("*")):
        if path.is_file() and path != archive and "__pycache__" not in path.parts:
            output.write(path, "Capybara-City-Steam/" + path.relative_to(PACK).as_posix())
print(f"Validated {len(EXPECTED)} capsule/library sizes and {len(short)} description characters")
print(f"Inventoried {len(records)} asset files; created {archive}")
