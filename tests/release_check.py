"""Exercise the actual GitHub installer and upgrade in a clean hosted VM."""
import hashlib
import json
import os
from pathlib import Path
import subprocess
import sys
import time

if os.getenv("RUNNER_ENVIRONMENT") != "github-hosted" or os.getenv("GITHUB_ACTIONS") != "true":
    raise SystemExit("Use a fresh GitHub-hosted runner")
windows = sys.platform == "win32"
tmp = Path(os.environ["RUNNER_TEMP"])
folder = (Path(os.environ["LOCALAPPDATA"]) / "Programs" if windows else tmp) / "RaceItUp"
exe = folder / ("RaceItUp.exe" if windows else "RaceItUp.x86_64")
asset = "RaceItUp-Setup.exe" if windows else "RaceItUp-Linux-x86_64.tar.gz"
data = folder / "Data"
if folder.exists():
    raise SystemExit("Expected a clean installation")
os.environ["RACEITUP_TEST_DATA"] = str(data)
previous = os.environ["PREVIOUS"]
target = os.environ["CANDIDATE"]
tests = Path(__file__).resolve().parent


def download(version, label):
    dest = tmp / label
    subprocess.run(["gh", "release", "download", "v" + version, "-D", dest,
                    "-p", asset, "-p", "RaceItUp-update.json", "-p", "SHA256SUMS"], check=True)
    sums = {n: h for h, n in (line.split() for line in (dest / "SHA256SUMS").read_text().splitlines())}
    for name in (asset, "RaceItUp-update.json"):
        if hashlib.sha256((dest / name).read_bytes()).hexdigest() != sums[name]:
            raise SystemExit("Checksum mismatch " + name)
    return dest


def probe(script, *args):
    log = tmp / (script + ".log")
    flags = [] if script == "native_audio" else ["--headless"]
    cmd = [exe, *flags, "--verbose", "--log-file", log,
           "--script", tests / (script + ".gd"), "--", *args]
    result = subprocess.run(cmd, timeout=240, stdout=subprocess.DEVNULL, stderr=subprocess.STDOUT)
    text = log.read_text(errors="replace") if log.exists() else ""
    if result.returncode or "SCRIPT ERROR" in text:
        print(text[-2500:])
        raise SystemExit(f"{script} failed with {result.returncode}")
    if script == "audio_shutdown" and ("Audio shutdown passed" not in text or "leaked at exit" in text or "Leaked instance:" in text):
        print(text[-2500:])
        raise SystemExit("Audio shutdown check failed")
    if script == "native_audio":
        print(*[line for line in text.splitlines() if "Native " in line])
        if (text.count("Native views 4 on") != 2 or "route Candy Circuit" not in text
                or "Native mixer FMOD tracks 20 failures 0" not in text
                or "SHADER ERROR" in text or "ObjectDB instances leaked" in text):
            print(text[-2500:])
            raise SystemExit("Native renderer or mixer failed")
    if script == "release_update":
        print(*[line for line in text.splitlines() if "Updater " in line])
    print(script, "passed", flush=True)


old = download(previous, "old")
info = json.loads(subprocess.check_output(["gh", "release", "view", "v" + target, "--json", "isPrerelease"]))
if info["isPrerelease"]:
    # Published preview has a signed per-version feed but is not yet 'latest'.
    subprocess.run(["gh", "release", "download", "v" + target, "-D", tmp,
                    "-p", "RaceItUp-update.json"], check=True)
    os.environ["STAGED_UPDATE"] = str(tmp)
    print("Testing preview feed and public download", target)
else:
    print("Testing public feed and download", target)
os.environ.pop("GH_TOKEN", None)
if windows:
    subprocess.run([old / asset, "/S"], check=True, timeout=90)
else:
    subprocess.run(["tar", "-xzf", old / asset, "-C", tmp], check=True)
probe("install_probe", "--first")
before = hashlib.sha256(exe.read_bytes()).digest()
probe("release_update")
note = data / "Update" / "result.txt"
for _ in range(90):
    if exe.exists() and not note.exists() and hashlib.sha256(exe.read_bytes()).digest() != before:
        break
    time.sleep(1)
else:
    raise SystemExit("Update failed to replace the installed executable")
time.sleep(5)
if windows:
    subprocess.run(["pwsh", "-NoProfile", "-Command", """
        $installed = (Get-ItemProperty 'HKCU:\\Software\\Microsoft\\Windows\\CurrentVersion\\Uninstall\\RaceItUp').DisplayVersion
        if ($installed -ne $env:CANDIDATE) { throw 'Registry version mismatch' }
        $game = Get-Process RaceItUp -ErrorAction Stop | Where-Object { $_.Path -eq "$env:LOCALAPPDATA\\Programs\\RaceItUp\\RaceItUp.exe" }
        if (!$game) { throw 'No restarted game' }
        $game | Stop-Process
    """], check=True)
else:
    running = []
    for link in Path("/proc").glob("[0-9]*/exe"):
        try:
            if os.readlink(link) == str(exe):
                running.append(link.parent.name)
        except (FileNotFoundError, PermissionError):
            continue
    if len(running) != 1:
        raise SystemExit(f"Expected one restarted game, found {running}")
    os.kill(int(running[0]), 15)
print("Confirmed executable replacement and automatic relaunch")
probe("install_probe")
probe("native_audio")
for _ in range(4):
    probe("audio_shutdown")
print("Verified", previous, "to", target, "with preserved profile and clean audio shutdown")
