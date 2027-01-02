#!/usr/bin/env python3
"""La textura del cuerpo de las VECINAS: la de jugadora_intermedia sin los tirantes ni el escote de la camiseta blanca (2/1/2027).

    python3 herramientas/rig/textura_cuerpo_vecina.py [<z desde la que se quita, 1.165>]

El cuerpo de ella trae pintada la ropa interior. Bajo una blusa con escote asomaba en blanco por los hombros y el pecho. Aquí, lo blanco de los
triángulos del cuerpo que quedan por encima de esa altura pasa a color de piel (el de al lado); de ahí para abajo la banda del pecho se queda.
Lee arte/modelos/jugadora_intermedia.glb; escribe arte/modelos/habitante_mujer_cuerpo.jpg, que pone jugador/cabeza_aparte.gd. La jugadora no cambia.
Necesita numpy y Pillow."""
import io
import json
import struct
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

RAIZ = Path(__file__).resolve().parents[2]
DESDE = float(sys.argv[1]) if len(sys.argv) > 1 else 1.165
b = (RAIZ / "arte/modelos/jugadora_intermedia.glb").read_bytes()
n = struct.unpack("<I", b[12:16])[0]
g = json.loads(b[20:20 + n])
binario = b[20 + n + 8:]


def leer(i):
    a = g["accessors"][i]
    v = g["bufferViews"][a["bufferView"]]
    tipo = {5126: "<f4", 5125: "<u4", 5123: "<u2", 5121: "u1"}[a["componentType"]]
    k = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4}[a["type"]]
    ini = v.get("byteOffset", 0) + a.get("byteOffset", 0)
    return np.frombuffer(binario, tipo, a["count"] * k, ini).reshape(-1, k)


img = None
mascara = None
tonos = []
for malla in g["meshes"]:
    for p in malla["primitives"]:
        nombre = g["materials"][p["material"]]["name"]
        if nombre not in ("piel", "piel_cuerpo"):
            continue
        if img is None:
            t = g["textures"][g["materials"][p["material"]]["pbrMetallicRoughness"]["baseColorTexture"]["index"]]
            v = g["bufferViews"][g["images"][t["source"]]["bufferView"]]
            img = Image.open(io.BytesIO(binario[v["byteOffset"]:v["byteOffset"] + v["byteLength"]])).convert("RGB")
            mascara = Image.new("L", img.size, 0)
            lienzo = ImageDraw.Draw(mascara)
        pos, uv, idx = leer(p["attributes"]["POSITION"]), leer(p["attributes"]["TEXCOORD_0"]), leer(p["indices"]).reshape(-1, 3)
        for tri in idx:
            c = pos[tri].mean(axis=0)
            if DESDE <= c[1] < 1.27 and abs(c[0]) < 0.2:
                lienzo.polygon([(float(u) * img.width, float(w) * img.height) for u, w in uv[tri]], fill=255)
mascara = np.asarray(mascara.filter(ImageFilter.MaxFilter(5))) > 0
a = np.asarray(img).astype(float)
maximo, minimo = a.max(axis=2), a.min(axis=2)
blanco = mascara & ((maximo - minimo) < 0.24 * maximo) & (maximo > 90)
piel = mascara & ~blanco & (a[:, :, 0] > a[:, :, 2] * 1.3)
blanco = np.asarray(Image.fromarray((blanco * 255).astype("uint8")).filter(ImageFilter.MaxFilter(9))) > 0
blanco &= mascara
tono = np.median(a[piel & ~blanco], axis=0)
print("textura %s · zona %d px · blanco %d px · piel %s" % (img.size, mascara.sum(), blanco.sum(), tono.round()))
suave = np.asarray(Image.fromarray((blanco * 255).astype("uint8")).filter(ImageFilter.GaussianBlur(2))).astype(float)[:, :, None] / 255.0
Image.fromarray((a * (1 - suave) + tono * suave).clip(0, 255).astype("uint8")).save(RAIZ / "arte/modelos/habitante_mujer_cuerpo.jpg", quality=93)
if len(sys.argv) > 2:
    Image.fromarray((blanco * 255).astype("uint8")).resize((900, 900)).save(sys.argv[2])
