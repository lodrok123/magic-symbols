# Saca del GLB sus imágenes (atlas de color y mapa de normales) y las deja junto a la pieza, con el nombre que les da Godot.
# Godot no las reescribe si ya existen: con un modelo nuevo y las imágenes viejas, la tapadera sale con las texturas descolocadas.
# Uso: python atlas.py pieza.glb        -> pieza_<nombre de la imagen>.jpg|png
import json
import os
import struct
import sys

d = open(sys.argv[1], "rb").read()
n = struct.unpack("<I", d[12:16])[0]
g = json.loads(d[20:20 + n])
base = os.path.splitext(sys.argv[1])[0]
for img in g["images"]:
    v = g["bufferViews"][img["bufferView"]]
    ini = 20 + n + 8 + v.get("byteOffset", 0)
    ruta = "%s_%s%s" % (base, img["name"], ".png" if img["mimeType"] == "image/png" else ".jpg")
    open(ruta, "wb").write(d[ini:ini + v["byteLength"]])
    print("IMAGEN", os.path.basename(ruta), v["byteLength"], "bytes")