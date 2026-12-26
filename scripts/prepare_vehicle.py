"""Split a CC0 source GLB into a geometry-only GLB and the three original PBR maps.
Usage: python3 scripts/prepare_vehicle.py path/to/blue-suv.glb
No network access. Only the single-mesh format in the scenery register is supported.
"""
import json
from pathlib import Path
import struct
import sys


def split_vehicle(file):
    out = Path(__file__).resolve().parents[1] / "game/assets/vehicles"
    raw = file.read_bytes()
    n = struct.unpack_from("<I",raw,12)[0]
    doc = json.loads(raw[20:20+n])
    data = raw[28+n:]
    views = doc["bufferViews"]
    assert len(doc["meshes"]) == 1 and len(doc["accessors"]) == 4
    for image in doc.pop("images"):
        info = views[image["bufferView"]]
        offset = info["byteOffset"]
        assert image["mimeType"] == "image/jpeg" and image["name"] in ("normal","diffuse","orm")
        (out / (file.stem+"_"+image["name"]+".jpg")).write_bytes(data[offset:offset+info["byteLength"]])
    for k in ("textures","materials","samplers"):
        doc.pop(k,None)
    doc["meshes"][0]["primitives"][0].pop("material")
    doc["bufferViews"]=views[:4]
    size=views[3]["byteOffset"]+views[3]["byteLength"]
    doc["buffers"][0]["byteLength"]=size
    blob=data[:(size+3)//4*4]
    header=json.dumps(doc,separators=(",",":")).encode()
    header += b" "*(-len(header)%4)
    binary=struct.pack("<4sIII4s",b"glTF",2,len(header)+len(blob)+28,len(header),b"JSON")
    (out.parents[2]/"art/vehicles"/file.name).write_bytes(binary+header+struct.pack("<I4s",len(blob),b"BIN\0")+blob)


if __name__ == "__main__":
    for arg in sys.argv[1:]:
        split_vehicle(Path(arg))
