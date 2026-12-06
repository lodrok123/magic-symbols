# Lámina de revisión: una ficha por animación del catálogo (fotograma peor de frente y de lado + qué pasa y cómo arreglarlo).
# Salida: docs/revision_animaciones_2026-12-06/LAMINA_REVISION_ANIMACIONES.png
import json, os, textwrap
from PIL import Image, ImageDraw, ImageFont
BASE = r"E:\magic-symbols\docs\revision_animaciones_2026-12-06"
def fuente(t, negrita=False):
    try: return ImageFont.truetype("arialbd.ttf" if negrita else "arial.ttf", t)
    except OSError: return ImageFont.load_default()
FT, FN, FB, FS = fuente(34, True), fuente(15), fuente(17, True), fuente(13)
cat = json.load(open(os.path.join(BASE, "catalogo.json"), encoding="utf-8"))["clips"]
idx = {(e["id"], e["clip"]): e for e in json.load(open(os.path.join(BASE, "indice_fotos.json"), encoding="utf-8"))}
# Las arregladas: a la izquierda ANTES y a la derecha DESPUÉS (3/4 de frente, mismo instante; fotos de la recaptura en fotos_despues/).
ID2 = os.path.join(BASE, "indice_fotos_despues.json")
idx2 = {(e["id"], e["clip"]): e for e in json.load(open(ID2, encoding="utf-8"))} if os.path.exists(ID2) else {}
IW, IH, TW, PAD = 180, 240, 560, 12
CW, CH = 2 * IW + TW + 3 * PAD, IH + 2 * PAD
COLS = 2
COL = {"mal": (225, 70, 60), "mejorable": (235, 170, 50), "arreglada": (110, 210, 120)}
filas = (len(cat) + COLS - 1) // COLS
cab = 110
im = Image.new("RGB", (COLS * CW + PAD, cab + filas * (CH + PAD) + PAD), (24, 26, 31))
dr = ImageDraw.Draw(im)
nm = sum(1 for e in cat if e["veredicto"] == "mal")
na = sum(1 for e in cat if e["veredicto"] == "arreglada")
dr.text((PAD, 14), "Revisión de animaciones · 6/12/2026", font=FT, fill=(255, 230, 140))
dr.text((PAD, 60), "%d arregladas (verde: antes | después), %d mal (rojo) y %d mejorables (ámbar). Fotograma peor de 3/4 frente y de lado; esqueleto azul = izquierda, rojo = derecha." % (na, nm, len(cat) - nm - na), font=FN, fill=(200, 205, 215))
dr.text((PAD, 82), "Fuera: lo que Pablo ya validó o descartó y lo que se ve bien. Verlas en movimiento: REVISION_ANIMACIONES.cmd", font=FN, fill=(200, 205, 215))
for i, e in enumerate(cat):
    x = PAD + (i % COLS) * CW
    y = cab + (i // COLS) * (CH + PAD)
    dr.rectangle([x, y, x + CW - PAD, y + CH], fill=(36, 39, 46), outline=COL[e["veredicto"]], width=3)
    fo = idx.get((e["id"], e["clip"]))
    fo2 = idx2.get((e["id"], e["clip"])) if e["veredicto"] == "arreglada" else None
    if fo and fo2:
        f = min(fo["fotos"], key=lambda f: abs(f["t"] - e["instante"]))
        f2 = min(fo2["fotos"], key=lambda g: abs(g["t"] - e["instante"]))
        for k, (carpeta, ff, rot) in enumerate((("fotos", f, "ANTES"), ("fotos_despues", f2, "DESPUÉS"))):
            ph = Image.open(os.path.join(BASE, carpeta, ff["archivos"]["frente"])).convert("RGB").resize((IW, IH), Image.LANCZOS)
            im.paste(ph, (x + PAD + k * (IW + 4), y + PAD))
            dr.text((x + PAD + k * (IW + 4) + 4, y + PAD + 2), "%s %.2f s" % (rot, ff["t"]), font=FS, fill=(150, 0, 0) if k == 0 else (0, 110, 30))
    elif fo or fo2:
        # 7/12: los arreglos pedidos en el lab que no tenían fotos de antes salen solo con las de después (de frente y de lado).
        carpeta = "fotos" if fo else "fotos_despues"
        f = min((fo or fo2)["fotos"], key=lambda f: abs(f["t"] - e["instante"]))
        for k, v in enumerate(("frente", "lado")):
            ph = Image.open(os.path.join(BASE, carpeta, f["archivos"][v])).convert("RGB").resize((IW, IH), Image.LANCZOS)
            im.paste(ph, (x + PAD + k * (IW + 4), y + PAD))
        dr.text((x + PAD + 4, y + PAD + 2), ("%.2f s" if fo else "DESPUÉS %.2f s") % f["t"], font=FS, fill=(150, 0, 0) if fo else (0, 110, 30))
    tx = x + 2 * IW + 2 * PAD + 6
    dr.text((tx, y + PAD), "%s · %s" % (e["id"], e["clip"]), font=FB, fill=COL[e["veredicto"]])
    dr.text((tx, y + PAD + 22), "%s · %s · usa: %s" % (e["veredicto"].upper(), "%.2f s" % e["dur"], ", ".join(e["roles"]) or "sin rol"), font=FS, fill=(170, 175, 185))
    ty = y + PAD + 44
    if e["veredicto"] == "arreglada":
        lineas = textwrap.wrap("Qué pasaba: " + e["problema"], 70)[:4] + [""] + textwrap.wrap("Qué se ha hecho: " + e.get("hecho", ""), 70)
    else:
        lineas = textwrap.wrap(e["problema"], 70) + [""] + textwrap.wrap("Arreglo: " + e["arreglo"], 70)
    if e.get("pablo_comentario", "").strip():
        lineas += [""] + textwrap.wrap("Pablo (%s): %s" % (e["pablo_estado"], e["pablo_comentario"].strip()), 70)
    for l in lineas[:12]:
        dr.text((tx, ty), l, font=FS, fill=(225, 228, 235))
        ty += 16
im.save(os.path.join(BASE, "LAMINA_REVISION_ANIMACIONES.png"))
print("lámina", im.size)
