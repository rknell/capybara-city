"""Test discovery and address invitations with two independent Godot peers."""
import argparse
from concurrent.futures import ThreadPoolExecutor
import os
from pathlib import Path
import subprocess
import tempfile

ROOT = Path(__file__).resolve().parents[1]


def run_pair(godot, explicit_address):
    with tempfile.TemporaryDirectory(prefix="capy-lan-") as directory:
        def run(role):
            env = dict(os.environ, CAPY_TEST_EXCHANGE=directory,
                       CAPY_LAN_ADDRESS=str(int(explicit_address)),
                       XDG_DATA_HOME=str(Path(directory) / role))
            result = subprocess.run(
                [godot, "--headless", "--path", str(ROOT), "--max-fps", "60",
                 "--script", "server/coop_lan_peer.gd", "--", "--" + role],
                env=env, capture_output=True, text=True, timeout=45,
            )
            output = result.stdout + result.stderr
            print(("address" if explicit_address else "discovery"), role, output)
            return result.returncode == 0 and "LAN PASS" in output and "SCRIPT ERROR" not in output

        with ThreadPoolExecutor(max_workers=2) as executor:
            return all(list(executor.map(run, ["host", "guest"])))


if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("--godot", default="godot")
    options = parser.parse_args()
    raise SystemExit(0 if all([run_pair(options.godot, False), run_pair(options.godot, True)]) else 1)
