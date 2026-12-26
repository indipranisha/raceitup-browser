"""Sign the three finished release archives with the private release key."""
import base64
import hashlib
import json
import os
from pathlib import Path
import re
import subprocess
import sys

ROOT = Path(__file__).resolve().parents[1]
FILES = ["RaceItUp-Setup.exe", "RaceItUp-macOS.zip", "RaceItUp-Linux-x86_64.tar.gz"]


def sign(directory, version):
    if not re.fullmatch(r"[0-9]{1,6}\.[0-9]{1,6}\.[0-9]{1,6}", version):
        raise ValueError("Expected numeric major.minor.patch")
    key = Path(os.environ.get("RACEITUP_SIGNING_KEY", "~/.config/raceitup/release.pem")).expanduser()
    pub = subprocess.check_output(["openssl", "rsa", "-in", str(key), "-pubout"])
    if pub.strip() != (ROOT / "game/assets/update-key.txt").read_bytes().strip():
        raise ValueError("The selected key does not match the app")
    info = {}
    for name in FILES:
        path = directory / name
        h = hashlib.sha256()
        with path.open("rb") as src:
            for chunk in iter(lambda: src.read(1048576), b""):
                h.update(chunk)
        info[name] = {"size": path.stat().st_size, "sha256": h.hexdigest()}
    body = json.dumps({"version": version, "packages": info}, separators=(",", ":")).encode()
    sig = subprocess.check_output(["openssl", "dgst", "-sha256", "-sign", str(key)], input=body)
    envelope = {"body": body.decode(), "signature": base64.b64encode(sig).decode()}
    (directory / "RaceItUp-update.json").write_text(json.dumps(envelope) + "\n")


if __name__ == "__main__":
    sign(Path(sys.argv[1]), sys.argv[2])
