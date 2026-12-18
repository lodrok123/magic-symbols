"""Separa las dos láminas de Meshy del 12/12/2026. Ejecutar desde la raíz con Python y numpy."""
import json
import struct
from pathlib import Path
import numpy as np

OUT = Path("arte/cabana_guardabosques/godot/patio")
OUT.mkdir(parents=True, exist_ok=True)


def separar(tipo, prefijo, piezas):
    src = Path.home() / "Downloads" / f"Meshy_AI_{tipo}_20261212_texture.glb"
    raw = src.read_bytes()
    size = struct.unpack_from("<I", raw, 12)[0]
    doc = json.loads(raw[20:20+size])
    data = raw[28+size:]

    def vista(i):
        v = doc["bufferViews"][i]
        offset = v.get("byteOffset", 0)
        return data[offset:offset+v["byteLength"]]

    arrays = [np.frombuffer(vista(a["bufferView"]), "<f4" if i < 3 else "<u4").reshape(-1, n)
              for i, (a, n) in enumerate(zip(doc["accessors"], [3, 2, 3, 3]))]
    pos, uv, normals, faces = arrays
    for i, img in enumerate(doc["images"]):
        name = prefijo + str(i) + (".jpg" if img["mimeType"] == "image/jpeg" else ".png")
        (OUT/name).write_bytes(vista(img.pop("bufferView")))
        img["uri"] = name
    doc["bufferViews"] = doc["bufferViews"][:4]
    # Cortes en los huecos de las láminas, en coordenadas glTF (Y vertical).
    x, y, z = pos.T
    if prefijo == "piedra":
        ids = np.where(y > 0, 0, np.where(x < 0, 1, 2))
    else:
        ids = np.where((z < -.15) & (y > 0), 0, np.where(x < .035, 1, 2))
        # Votar por componente conexa, incluyendo costuras duplicadas de UV.
        _, weld = np.unique(pos, axis=0, return_inverse=True)
        weld = weld.reshape(-1)
        links = weld[faces]
        parent = np.arange(weld.max()+1)
        while True:
            prev = parent.copy()
            np.minimum.at(parent, links, parent[links].min(1)[:, None])
            parent = parent[parent]
            if np.array_equal(prev, parent):
                break
        for group in np.unique(parent):
            mask = parent[weld] == group
            ids[mask] = np.bincount(ids[mask]).argmax()
    assert np.all(np.ptp(ids[faces], axis=1) == 0), "El corte atraviesa triángulos"
    for i, (name, dims) in enumerate(piezas):
        indices, inverse = np.unique(faces[ids[faces[:, 0]] == i], return_inverse=True)
        p = pos[indices].copy()
        n = normals[indices].copy()
        # Alinear la huella rectangular sin modificar las UV.
        def giro(a):
            c, s = np.cos(a), np.sin(a)
            return np.array([[c, -s], [s, c]])
        angle = min(np.linspace(-.55, .55, 221), key=lambda a: np.ptp(p[:, [0,2]] @ giro(a), axis=0).prod())
        if name == "tinaja_barro":
            angle = 0
        for v in (p, n):
            v[:, [0,2]] = v[:, [0,2]] @ giro(angle)
        print(name, len(indices), angle, np.ptp(p, axis=0))
        scale = np.array(dims) / np.ptp(p, axis=0)
        p -= (p.max(0) + p.min(0))/2
        p *= scale
        p[:, 1] -= p[:, 1].min()
        n /= scale
        n /= np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-8)
        buf = bytearray()
        for a, v, arr in zip(doc["accessors"], [doc["bufferViews"][a["bufferView"]] for a in doc["accessors"]], [p, uv[indices], n, inverse.astype("<u4").reshape(-1)]):
            a["count"] = len(arr)
            if "min" in a:
                a.update(min=arr.min(0).tolist(), max=arr.max(0).tolist())
            v.update(byteOffset=len(buf), byteLength=arr.nbytes)
            buf.extend(arr.tobytes())
        doc["buffers"] = [{"uri": name+".bin", "byteLength": len(buf)}]
        doc["nodes"][0]["name"] = name
        (OUT/(name+".bin")).write_bytes(buf)
        (OUT/(name+".gltf")).write_text(json.dumps(doc), encoding="utf8")


separar("Mossy_Stone_Slabs", "piedra", [
    ("pontella_tramo", (2.3,.30,1.8)), ("pontella_apoyo", (1.6,.62,.65)), ("escalon_granito", (1.8,.22,.65))])
separar("Rustic_Autumn_Still_Life", "patio", [
    ("banco_castano", (1.8,.95,.58)), ("manta_respaldo", (.60,.48,.26)), ("tinaja_barro", (.42,.58,.42))])
