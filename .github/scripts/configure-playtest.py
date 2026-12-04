"""Stamp the desktop playtest export with its release version and intake URL."""
import json
import os
import re
import sys
from pathlib import Path
from urllib.parse import urlsplit

version, = sys.argv[1:]
if not re.fullmatch(r"(?:0|[1-9][0-9]{0,5})(?:\.(?:0|[1-9][0-9]{0,5})){2}", version):
    raise SystemExit("Expected the playtest build version as MAJOR.MINOR.PATCH.")
endpoint = os.getenv("CAPY_PLAYTEST_STATS_URL", "")
url = urlsplit(endpoint)
if endpoint and (url.scheme != "https" or not url.hostname or not url.path
                 or url.username or url.query or url.fragment):
    raise SystemExit("Expected an HTTPS playtest intake URL.")
config = Path("project.godot")
contents = config.read_text()
contents = re.sub(r"^config/version=.*$", lambda _: f"config/version={json.dumps(version)}", contents, flags=re.M)
contents = re.sub(r"^usage_endpoint\.capy_playtest=.*$",
                  lambda _: f"usage_endpoint.capy_playtest={json.dumps(endpoint)}", contents, flags=re.M)
config.write_text(contents)
