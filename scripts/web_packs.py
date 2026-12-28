"""Partition an unencrypted Godot 4.4 export without re-encoding any resources."""
import gzip
import hashlib
import json
from pathlib import Path
import re
import shutil
import struct


def group(path):
    # Keep the default car and everything preloaded by scripts in the first pack.
    if path.startswith("assets/vehicles/") and "/blue-hatchback-car" not in path:
        return "fleet"
    if path.startswith("assets/engines/") and "/hatch_" not in path:
        return "fleet"
    if re.match(r"assets/(coachwork/wheel[1-4]\.glb|camera\d\.jpg)", path):
        return "fleet"
    if path.startswith(("assets/world/", "assets/roadside/")):
        return "tracks"
    if path.startswith("assets/collectibles/") and path != "assets/collectibles/cup.png":
        return "tracks"
    if path in ("assets/driving/candy.wav", "assets/driving/park.wav"):
        return "tracks"
    return "index"


def read_pack(data):
    # PCK v2: header, padded UTF-8 paths and file records, then aligned payloads.
    magic, version, major, minor, patch, flags, base = struct.unpack_from("<4s5IQ", data)
    if (magic, version, major, minor, flags) != (b"GDPC", 2, 4, 4, 0):
        raise ValueError("Expected the pinned Godot 4.4 unencrypted export")
    count, = struct.unpack_from("<I", data, 96)
    cursor = 100
    files = {}
    for _ in range(count):
        length, = struct.unpack_from("<I", data, cursor)
        cursor += 4
        name = data[cursor:cursor+length].rstrip(b"\0").decode()
        cursor += length
        offset, size, checksum, flags = struct.unpack_from("<QQ16sI", data, cursor)
        cursor += 36
        payload = data[base+offset:base+offset+size]
        if flags or name in files or len(payload) != size or hashlib.md5(payload).digest() != checksum:
            raise ValueError(f"Invalid PCK entry: {name}")
        files[name] = payload
    return files


def write_pack(header, files):
    directory = bytearray(header + struct.pack("<I", len(files)))
    body = bytearray()
    for path, payload in files.items():
        name = path.encode()
        name += bytes(-len(name) % 4)
        directory += struct.pack("<I", len(name)) + name
        directory += struct.pack("<QQ16sI", len(body), len(payload), hashlib.md5(payload).digest(), 0)
        body += payload
        body += bytes(-len(body) % 32)
    directory += bytes(-len(directory) % 32)
    struct.pack_into("<Q", directory, 24, len(directory))
    return bytes(directory + body)


def split_pack(export):
    files = read_pack(export)
    groups = {"index": {}, "fleet": {}, "tracks": {}}
    # Move each import's actual remapped payload, including platform variants.
    # Keep small import descriptors and the UID cache available to Godot at boot.
    assignments = {}
    for path, payload in files.items():
        if path.endswith(".import"):
            for target in re.findall(rb'path[^=\n]*="res://([^"]+)"', payload):
                assignments[target.decode()] = group(path[:-7])
    for path, payload in files.items():
        dest = "index" if path.endswith(".import") else assignments.get(path, group(path))
        groups[dest][path] = payload
    result = {}
    for name, subset in groups.items():
        if not subset:
            raise ValueError(f"Empty {name} pack")
        data = write_pack(export[:96], subset)
        if read_pack(data) != subset:
            raise ValueError(f"Resource mismatch in {name}")
        result[name] = data
    return result


def cache_files(root):
    # The pinned Godot loader constructs these URLs internally. Resolve them
    # against the page's hashes without embedding other files' versions in JS.
    loader = root / "index.js"
    script = loader.read_text()
    for suffix, count in (("wasm", 2), ("audio.worklet.js", 1), ("audio.position.worklet.js", 1)):
        url = "`${loadPath}." + suffix + "`"
        if script.count(url) != count:
            raise ValueError(f"Unexpected Godot loader for {suffix}")
        script = script.replace(url, f"gameFile({url})")
    loader.write_text(script)
    shutil.copyfile("web/cache-worker.js", root / "cache-worker.js")
    return {p.name: hashlib.sha256(p.read_bytes()).hexdigest()
            for p in sorted(root.iterdir()) if p.name.startswith(("index.", "fleet.", "tracks."))
            and p.suffix in (".wasm", ".js", ".pck", ".png")}


def build(root):
    packs = split_pack((root/"index.pck").read_bytes())
    for name, data in packs.items():
        (root/f"{name}.pck").write_bytes(data)
    html = root/"index.html"
    files = cache_files(root)
    config = {name: {"bytes": len(data), "hash": files[name + ".pck"]}
              for name, data in packs.items()}
    shell = html.read_text()
    if shell.count("@WEB_PACKS@") != 1 or shell.count("@WEB_FILES@") != 1:
        raise ValueError("Expected fresh Godot export with web pack placeholder")
    shell = shell.replace("@WEB_FILES@", json.dumps(files, separators=(",", ":")))
    for icon in ("index.icon.png", "index.apple-touch-icon.png"):
        shell = shell.replace(f'href="{icon}"', f'data-game-icon="{icon}"')
    shell = shell.replace("@WEB_PACKS@", json.dumps(config, separators=(",", ":")))
    shell, count = re.subn(r'("index\.pck":)\d+', lambda m: m[1]+str(len(packs["index"])), shell)
    if count != 1:
        raise ValueError("Unexpected export shell")
    html.write_text(shell)
    manifest = {}
    for p in sorted(root.iterdir()):
        if p.is_file() and p.suffix in (".wasm", ".pck", ".js", ".html", ".png"):
            data = p.read_bytes()
            manifest[p.name] = {"bytes": len(data), "sha256": hashlib.sha256(data).hexdigest()}
            if p.suffix == ".png":
                continue
            compressed = gzip.compress(data, compresslevel=9, mtime=0)
            p.with_name(p.name+".gz").write_bytes(compressed)
            print(f"{p.name}: {len(data)} bytes, {len(compressed)} gzip")
    (root/"build.json").write_text(json.dumps(manifest, indent=2)+"\n")


if __name__ == "__main__":
    build(Path("dist/run"))
