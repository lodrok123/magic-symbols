# Monta una tira por clip (dos filas: 3/4 de frente y de lado) con los rótulos, a partir de indice_fotos.json.
# Uso: python montar_tiras.py   -> docs/revision_animaciones_2026-12-06/tiras/<id>__<clip>.png
#      python montar_tiras.py despues -> tiras_despues/ desde fotos_despues/ (recaptura tras los arreglos)
import json, os, sys
SUF = "_despues" if "despues" in sys.argv[1:] else ""
from PIL import Image, ImageDraw, ImageFont
BASE = r"E:\magic-symbols\docs\revision_animaciones_2026-12-06"
FW, FH = 240, 320
def fuente(t):
    for f in ("arialbd.ttf", "arial.ttf"):
        try: return ImageFont.truetype(f, t)
        except OSError: pass
    return ImageFont.load_default()
F14, F12 = fuente(15), fuente(12)
cand = {(c["id"], c["clip"]): c for c in json.load(open(BASE + r"\candidatos.json", encoding="utf-8"))}
os.makedirs(BASE + r"\tiras" + SUF, exist_ok=True)
for e in json.load(open(BASE + r"\indice_fotos" + SUF + ".json", encoding="utf-8")):
    c = cand.get((e["id"], e["clip"]), {"roles": [], "dur": max(f["t"] for f in e["fotos"]), "avisos": []})
    n = len(e["fotos"])
    cab = 46
    im = Image.new("RGB", (n * FW, cab + 2 * FH), (30, 32, 38))
    dr = ImageDraw.Draw(im)
    dr.text((6, 4), "%s · %s  [%s]  %.2f s" % (e["id"], e["clip"], ", ".join(c["roles"]) or "sin rol", c["dur"]), font=F14, fill=(255, 230, 140))
    av = "; ".join("%s %s (%.2f s)" % (a["aviso"], a["valor"], a["t"]) for a in c["avisos"] if not a["aviso"].startswith(("tobillo", "muñeca")))[:230]
    dr.text((6, 25), av or "solo avisos de muñeca/tobillo", font=F12, fill=(200, 205, 215))
    for i, f in enumerate(e["fotos"]):
        for r, v in enumerate(("frente", "lado")):
            fo = Image.open(os.path.join(BASE, "fotos" + SUF, f["archivos"][v])).convert("RGB").resize((FW, FH), Image.LANCZOS)
            x, y = i * FW, cab + r * FH
            im.paste(fo, (x, y))
            col = (230, 40, 40) if f["marca"] else (70, 72, 80)
            dr.rectangle([x, y, x + FW - 1, y + FH - 1], outline=col, width=3 if f["marca"] else 1)
            dr.text((x + 6, y + 4), "%.2f s%s" % (f["t"], " (!)" if f["marca"] else ""), font=F12, fill=(180, 0, 0) if f["marca"] else (40, 40, 40))
    im.save(os.path.join(BASE, "tiras" + SUF, "%s__%s.png" % (e["id"], e["clip"])))
print("tiras hechas")
