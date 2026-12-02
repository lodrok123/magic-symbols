"""Pone en arte/modelos/ropa.json, en `oculta` de cada capucha de jugadora_intermedia, las zonas de pelo que esa capucha apaga
(arte/modelos/jugadora_intermedia_zonas.json, que escribe tools/autorig_jugadora_intermedia.py al partir el cuerpo). Lo llama
tools/encajar_ropa_intermedia.ps1 después de rehacer el cuerpo.

    python tools/zonas_pelo_intermedia.py
"""
import io
import json
import os

RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
z = json.load(io.open(os.path.join(RAIZ, "arte/modelos/jugadora_intermedia_zonas.json"), encoding="utf-8"))
p = os.path.join(RAIZ, "arte/modelos/ropa.json")
d = json.load(io.open(p, encoding="utf-8"))
for k, v in d.items():
    if v.get("cuerpo") != "jugadora_intermedia":
        continue
    resto = [x for x in v.get("oculta", []) if not x.startswith("pelo_")]
    v["oculta"] = resto + [n for n, ps in z.items() if k in ps]
io.open(p, "w", encoding="utf-8", newline="\n").write(json.dumps(d, ensure_ascii=False, indent="\t") + "\n")
print("zonas de pelo por prenda:", {k: len([x for x in v.get("oculta", []) if x.startswith("pelo_")]) for k, v in d.items() if v.get("cuerpo") == "jugadora_intermedia"})
