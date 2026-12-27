# Saca del GLB la imagen del atlas y la deja junto a la pieza. Godot no reescribe esa imagen si ya existe: con un modelo
# nuevo y el atlas viejo, la tapadera sale con las texturas descolocadas. Uso: python atlas.py pieza.glb atlas.jpg
import json
import struct
import sys

d = open(sys.argv[1], "rb").read()
n = struct.unpack("<I", d[12:16])[0]
g = json.loads(d[20:20 + n])
v = g["bufferViews"][g["images"][0]["bufferView"]]
ini = 20 + n + 8 + v.get("byteOffset", 0)
open(sys.argv[2], "wb").write(d[ini:ini + v["byteLength"]])
print("ATLAS", v["byteLength"], "bytes")