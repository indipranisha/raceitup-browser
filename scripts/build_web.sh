#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
# Supply a Godot 4.4.1 executable and matching official export templates.
godot_bin=${GODOT_BIN:-godot}
mkdir -p dist/run
"$godot_bin" --headless --path game --import
"$godot_bin" --headless --path game --export-release Web
cp web/hosting.htaccess dist/run/.htaccess
python3 - <<'PY'
from pathlib import Path
import gzip,json,hashlib
root=Path('dist/run')
manifest={}
for p in root.iterdir():
    if p.is_file() and p.suffix in ('.wasm','.pck','.js','.html'):
        data=p.read_bytes()
        manifest[p.name]={'bytes':len(data),'sha256':hashlib.sha256(data).hexdigest()}
        p.with_name(p.name+'.gz').write_bytes(gzip.compress(data,compresslevel=9,mtime=0))
(root/'build.json').write_text(json.dumps(manifest,indent=2)+'\n')
print('Upload the contents of dist/run to the website run/ directory.')
PY
