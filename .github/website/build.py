"""Render one complete GitHub release into a disposable gh-pages checkout."""
import hashlib
import json
import re
import shutil
import subprocess
import sys
from html import escape
from pathlib import Path
from string import Template
from urllib.parse import quote

HERE = Path(__file__).resolve().parent
NAME = "indipranisha/RaceItUp"
REPO = "https://github.com/" + NAME
VERSION = re.compile(r"v[0-9]+\.[0-9]+\.[0-9]+")
PACKAGES = {
    "RaceItUp-Setup.exe": ("Windows", "x64 · EXE"),
    "RaceItUp-macOS.zip": ("macOS", "Apple Silicon &amp; Intel · ZIP"),
    "RaceItUp-Linux-x86_64.tar.gz": ("Linux", "x86_64 · TAR.GZ"),
}


def stable(release):
    return (not release["draft"] and not release["prerelease"]
            and VERSION.fullmatch(release["tag_name"]))


def changed_images(release):
    def api(endpoint):
        return json.loads(subprocess.check_output(["gh", "api", f"repos/{NAME}/{endpoint}"]))

    previous = max((r for r in api("releases?per_page=100")
                    if stable(r) and r["published_at"] < release["published_at"]),
                   key=lambda r: r["published_at"], default=None)
    if not previous:
        return []
    diff = api(f"compare/{previous['tag_name']}...{release['tag_name']}")
    return sorted(f["filename"] for f in diff["files"] if f["status"] != "removed"
                  and re.fullmatch(r"docs/[a-zA-Z0-9 _-]+\.(?:png|jpe?g|webp)", f["filename"]))


def notes(body):
    # Render text only, including the titles of Markdown links. Leave installation
    # steps and contributor boilerplate on the full release page.
    blocks = []
    in_list = False
    for line in (body or "").splitlines():
        line = line.strip()
        if not line:
            continue
        if re.match(r"^#{1,6}\s+(install|fresh install|downloads?|upgrad|checksums?|new contributors|full changelog)", line, re.I):
            break
        if re.match(r"^(?:\*\*)?full changelog|^!\[", line, re.I):
            continue
        item = re.match(r"^(?:[-*+]|\d+\.)\s+", line)
        line = line[item.end():] if item else re.sub(r"^#+\s*", "", line)
        line = re.sub(r"\[([^]]+)\]\([^)]+\)", r"\1", line)
        line = line.replace("**", "").replace(chr(96), "").strip()
        if not line or line.lower() in ("what's new", "what’s new", "what's changed", "highlights"):
            continue
        if bool(item) != in_list:
            blocks.append("<ul>" if item else "</ul>")
            in_list = bool(item)
        tag = "li" if item else "p"
        blocks.append(f"<{tag}>{escape(line)}</{tag}>")
    if in_list:
        blocks.append("</ul>")
    return "\n        ".join(blocks) or "<p>See the full release on GitHub for details.</p>"


def render(release, source, site, changed):
    if not stable(release):
        raise ValueError("Expected a published, stable RaceItUp version")
    version = release["tag_name"]
    files = {a["name"] for a in release["assets"] if a["state"] == "uploaded" and a["size"] > 0}
    missing = (set(PACKAGES) | {"SHA256SUMS"}) - files
    if missing:
        raise ValueError(f"Incomplete release, keeping the existing site. Missing {sorted(missing)}")
    base = f"{REPO}/releases/download/{version}/"
    downloads = [f'<a class="action" href="{base}{name}">{os} <small>{kind}</small></a>'
                 for name, (os, kind) in PACKAGES.items()]

    assets = site / "assets"
    game = source / "game/assets"
    def copy_image(path, dest):
        if path.is_symlink() or not path.is_file() or not path.stat().st_size:
            raise ValueError(f"Invalid screenshot: {path}")
        shutil.copyfile(path, dest)
        return f"{quote(dest.relative_to(site).as_posix())}?v={version}"

    cameras = []
    for i, name in enumerate(("Chase", "Cockpit", "Bonnet", "Bumper")):
        file = f"camera{i}.jpg"
        link = copy_image(game / file, assets / file)
        current = ' aria-current="true"' if not i else ''
        cameras.append(f'<a href="{link}"{current} data-alt="{name} view on Sunny Coast">{name}</a>')

    run = (source / "game/src/run.gd").read_text()
    labels = json.loads(re.search(r"const\s+MAPS\s*=\s*(\[[^\]]+\])", run)[1])
    maps = []
    for i, label in enumerate(labels):
        file = f"route{i}.jpg"
        if (game / file).is_file():
            link = copy_image(game / file, assets / file)
            maps.append(f'<div><img width="384" height="216" src="{link}" alt="">{escape(label)}</div>')
    if not maps:
        raise ValueError("No map images in the release")

    gallery = assets / "screenshots"
    if gallery.exists():
        shutil.rmtree(gallery)
    gallery.mkdir()
    shots = []
    for filename in changed:
        path = source / filename
        link = copy_image(path, gallery / path.name)
        label = escape(re.sub(r"[-_]", " ", path.stem).title())
        shots.append(f'<a href="{link}"><img loading="lazy" src="{link}" alt=""><span>{label}</span></a>')
    screenshots = '<div class="shots">' + "\n        ".join(shots) + '</div>' if shots else ""
    css = (HERE / "style.css").read_bytes()
    page = Template((HERE / "index.html").read_text()).substitute(
        version=version, repo=REPO, notes=notes(release.get("body")), screenshots=screenshots,
        css_hash=hashlib.sha256(css).hexdigest()[:10], checksums=base+"SHA256SUMS",
        cameras="\n          ".join(cameras), maps="\n        ".join(maps),
        downloads="\n          ".join(downloads))
    (site / "index.html").write_text(page)
    (site / "style.css").write_bytes(css)
    (site / "release.js").unlink(missing_ok=True)
    print(f"{version}: {len(downloads)} installers, {len(cameras)} views, {len(maps)} maps, {len(shots)} new screenshots")


if __name__ == "__main__":
    metadata, source, site = map(Path, sys.argv[1:])
    release = json.loads(metadata.read_text())
    render(release, source, site, changed_images(release))
