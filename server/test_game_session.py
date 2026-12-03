"""Run two game clients with isolated profiles over a loopback relay or local network."""
import argparse
import os
from pathlib import Path
import socket
import subprocess
import sys
import tempfile
import time

ROOT = Path(__file__).resolve().parents[1]


def main(godot, lan):
    with tempfile.TemporaryDirectory(prefix="capy-coop-") as directory:
        folder = Path(directory)
        with socket.socket() as reservation:
            reservation.bind(("127.0.0.1", 0))
            port = reservation.getsockname()[1]
        relay = None
        url = "lan://" if lan else "ws://127.0.0.1:" + str(port)
        peers = []
        try:
            if not lan:
                relay = subprocess.Popen([sys.executable, str(ROOT/"server/relay.py"), "--playtest", "--port", str(port)])
                for attempt in range(80):
                    try:
                        with socket.create_connection(("127.0.0.1", port), timeout=.2):
                            break
                    except OSError:
                        time.sleep(.05)
            for role in ("host", "guest"):
                env = dict(os.environ, XDG_DATA_HOME=str(folder/role), CAPY_TEST_EXCHANGE=directory,
                           CAPY_RELAY_URL=url)
                command = [godot, "--headless", "--path", str(ROOT), "--max-fps", "25",
                           "--script", "server/coop_playtest.gd", "--", "--host" if role == "host" else "--guest-pass"]
                path = folder/(role+".log")
                with path.open("w") as log:
                    peers.append((subprocess.Popen(command, cwd=ROOT, env=env, stdout=log, stderr=subprocess.STDOUT), path))
            result = 0
            for peer, path in peers:
                try:
                    code = peer.wait(timeout=110)
                except subprocess.TimeoutExpired:
                    peer.kill()
                    code = 1
                output = path.read_text()
                print(path.name, output[-8000:])
                if code or "SCRIPT ERROR" in output or "COOP PLAYTEST PASSED" not in output:
                    result = 1
            return result
        finally:
            for peer, _ in peers:
                if peer.poll() is None:
                    peer.kill()
                peer.wait()
            if relay:
                relay.terminate()
                relay.wait()


if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("--godot", default="godot")
    parser.add_argument("--lan", action="store_true", help="Use standalone local discovery")
    options = parser.parse_args()
    sys.exit(main(options.godot, options.lan))
