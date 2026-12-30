"""Check the exported web bundles after running scripts/build_web.sh."""
import gzip
import hashlib
import json
from pathlib import Path
import re
import sys

root = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(root / "scripts"))
from web_packs import read_pack

run = root / "dist/run"
html = (run / "index.html").read_text()
packs = json.loads(re.search(r"const packs = (.+);", html)[1])
manifest = json.loads((run / "build.json").read_text())
assert set(packs) == {"index", "fleet", "tracks"}
# An unchanged file must have the same cache key across releases.
hashes = json.loads(re.search(r"const files = (.+);", html)[1])
assert set(hashes) == set(manifest) - {"index.html", "cache-worker.js"}
worker = (run / "cache-worker.js").read_text()
assert worker == (root / "web/cache-worker.js").read_text()
for filename in hashes:
    assert f"'{filename}'" in worker, filename
for filename, metadata in manifest.items():
    data = (run / filename).read_bytes()
    digest = hashlib.sha256(data).hexdigest()
    assert metadata == {"bytes": len(data), "sha256": digest}, filename
    if filename in hashes:
        assert hashes[filename] == digest, filename
loader = (run / "index.js").read_text()
for suffix in ("wasm", "audio.worklet.js", "audio.position.worklet.js"):
    assert "gameFile(`${loadPath}." + suffix + "`)" in loader
assert "gameFile('index.js')" in html and "gameFile('index.png')" in html
assert html.count('data-game-icon=') == 2
locations = {}
for name, config in packs.items():
    filename = name + ".pck"
    data = (run / filename).read_bytes()
    digest = hashlib.sha256(data).hexdigest()
    assert config == {"bytes": len(data), "hash": digest}
    assert manifest[filename] == {"bytes": len(data), "sha256": digest}
    assert gzip.decompress((run / (filename + ".gz")).read_bytes()) == data
    for path in read_pack(data):
        assert path not in locations, path
        locations[path] = name


def check(path, pack):
    if path in locations:
        assert locations[path] == pack, path
        return
    descriptor = files[path + ".import"]
    targets = re.findall(rb'path[^=\n]*="res://([^"]+)"', descriptor)
    assert targets, path
    for target in targets:
        assert locations[target.decode()] == pack, path


files = read_pack((run / "index.pck").read_bytes())
for script in (root / "game/src").glob("*.gd"):
    for asset in re.findall(r'preload\("res://(assets/[^"]+)"\)', script.read_text()):
        check(asset, "index")
check("assets/Engine-Recordings.txt", "index")
engines = sorted((root / "game/assets/engines").glob("*.wav"))
assert len(engines) == 27
for wav in engines:
    check("assets/engines/" + wav.name, "index" if wav.name.startswith("hatch_") else "fleet")
for path in ("vehicles/blue-hatchback-car.res", "coachwork/wheel0.glb",
             "rivals.jpg", "ring.jpg", "collectibles/cup.png"):
    check("assets/" + path, "index")
for path in ("vehicles/creta.res", "coachwork/wheel4.glb"):
    check("assets/" + path, "fleet")
for path in ("collectibles/shell.png", "world/site0.glb", "driving/candy.wav", "roadside/rock_07.res"):
    check("assets/" + path, "tracks")
print(f"Verified {len(locations)} unique resources, startup preloads, gzip and pack hashes")
