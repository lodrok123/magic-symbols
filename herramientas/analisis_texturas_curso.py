# analisis_texturas_curso.py - mide y junta las fotos de cerca de la revisión de texturas del curso (10/12/2026).
# Entrada: carpeta con <fila>_<n>_a.png y _b.png (n = 0 actual, 1..9 candidatas), de
#   godot --path . --script res://herramientas/captura_revision_texturas_curso.gd -- <carpeta> todas
# Salida: una hoja por fila (hoja_<fila>.png) y medidas.json en la carpeta de salida.
# Uso: python herramientas/analisis_texturas_curso.py <carpeta fotos> <carpeta salida>
#
# Medidas (las fotos son de 720x720, cámara de cerca y fija, mismo fondo en todas):
#   fuego: área de llama (px), % amarillo / naranja / rojo de la llama (regla: amarillo < 20 %), movimiento (cambio medio entre a y b)
#   agua: contraste de los reflejos dentro de la bola (desviación de luminancia), detalle fino, movimiento
#   tierra: área de grieta oscura en el suelo y cuánta queda en el borde del recuadro (borde cuadrado a la vista)

import json
import os
import re
import sys

import numpy as np
from PIL import Image, ImageDraw, ImageFont

FILAS = {
    "fuego_ruido": ("Fuego · ruido de la bola", "fuego"),
    "fuego_lenguas": ("Fuego · lenguas de la llama", "fuego"),
    "agua_causticas": ("Agua · cáusticas", "agua"),
    "agua_flujo": ("Agua · flujo", "agua"),
    "tierra_marca": ("Tierra · marca del pilar", "tierra"),
}
NOMBRES = re.compile(r"\"((?:ruidos|formas|patrones)/[^\"]+)\"")


def candidatas():
    """Nombres de las candidatas por fila, leídos de laboratorios/lab_texturas_curso.gd (el mismo orden que el lab)."""
    raiz = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
    s = open(os.path.join(raiz, "laboratorios", "lab_texturas_curso.gd"), encoding="utf-8").read()
    r = {}
    for clave in FILAS:
        i = s.index('["%s"' % clave)
        j = s.find("]]", i)
        r[clave] = [m.split("/")[-1].rsplit(".", 1)[0] for m in NOMBRES.findall(s[i:j])]
    return r


def hsv(img):
    a = np.asarray(img.convert("HSV")).astype(np.float32)
    return a[..., 0] * 360.0 / 255.0, a[..., 1] / 255.0, a[..., 2] / 255.0


def medir_fuego(a, b):
    h, s, v = hsv(a)
    llama = (s > 0.35) & (v > 0.45) & (h < 70)
    blanco = (s < 0.3) & (v > 0.93)
    area = int(llama.sum() + blanco.sum())
    hl = h[llama]
    n = max(1, hl.size)
    mov = np.abs(np.asarray(a, np.float32) - np.asarray(b, np.float32)).mean(axis=2)
    zona = llama | blanco
    return {"area": area, "amarillo": round(100 * float(((hl >= 42) & (hl < 70)).sum()) / n, 1),
            "naranja": round(100 * float(((hl >= 18) & (hl < 42)).sum()) / n, 1),
            "rojo": round(100 * float((hl < 18).sum()) / n, 1),
            "blanco": round(100 * float(blanco.sum()) / max(1, area), 1),
            "movimiento": round(float(mov[zona].mean()) if zona.any() else 0.0, 1)}


def medir_agua(a, b):
    g = np.asarray(a.convert("L"), np.float32)
    h, s, v = hsv(a)
    bola = (s > 0.18) & (h > 150) & (h < 210)
    if not bola.any():
        return {"contraste": 0, "detalle": 0, "movimiento": 0}
    lap = np.abs(4 * g[1:-1, 1:-1] - g[:-2, 1:-1] - g[2:, 1:-1] - g[1:-1, :-2] - g[1:-1, 2:])
    mov = np.abs(g - np.asarray(b.convert("L"), np.float32))
    return {"contraste": round(float(g[bola].std()), 1), "detalle": round(float(lap[bola[1:-1, 1:-1]].mean()), 1),
            "movimiento": round(float(mov[bola].mean()), 1), "area": int(bola.sum())}


def medir_tierra(a, b):
    g = np.asarray(a.convert("L"), np.float32)
    h, s, v = hsv(a)
    suelo = float(np.median(g[s < 0.12]))
    grieta = (g < suelo - 35) & (s < 0.25)
    ys, xs = np.nonzero(grieta)
    if xs.size == 0:
        return {"grieta": 0, "borde_recto": 0}
    # Borde cuadrado: proporción de grieta en una franja fina junto a su caja; una marca redonda deja la caja casi vacía en las esquinas.
    x0, x1, y0, y1 = xs.min(), xs.max(), ys.min(), ys.max()
    w, hh = x1 - x0 + 1, y1 - y0 + 1
    cx, cy = (x0 + x1) / 2, (y0 + y1) / 2
    esquina = (np.abs(xs - cx) > w * 0.3) & (np.abs(ys - cy) > hh * 0.3)
    return {"grieta": int(grieta.sum()), "esquinas": round(100 * float(esquina.sum()) / xs.size, 1)}


def main():
    entrada, salida = sys.argv[1], sys.argv[2]
    os.makedirs(salida, exist_ok=True)
    cands = candidatas()
    try:
        f_t = ImageFont.truetype("C:/Windows/Fonts/segoeui.ttf", 22)
        f_n = ImageFont.truetype("C:/Windows/Fonts/segoeui.ttf", 16)
    except OSError:
        f_t = f_n = ImageFont.load_default()
    todo = {}
    for clave, (titulo, tipo) in FILAS.items():
        nombres = ["ACTUAL"] + cands[clave]
        medidas = []
        for n in range(len(nombres)):
            pa = os.path.join(entrada, "%s_%d_a.png" % (clave, n))
            pb = os.path.join(entrada, "%s_%d_b.png" % (clave, n))
            if not os.path.exists(pa):
                medidas.append(None)
                continue
            a, b = Image.open(pa).convert("RGB"), Image.open(pb).convert("RGB")
            m = {"fuego": medir_fuego, "agua": medir_agua, "tierra": medir_tierra}[tipo](a, b)
            m["n"] = n + 1 if n else 1
            m["textura"] = nombres[n]
            medidas.append(m)
        todo[clave] = medidas
        # Hoja: 5 columnas x 2 filas, foto «a» recortada al centro, con nombre y medidas.
        c, recorte = 300, 480
        hoja = Image.new("RGB", (5 * c, 2 * (c + 52) + 44), (28, 28, 32))
        d = ImageDraw.Draw(hoja)
        d.text((10, 8), titulo + "  (1 = actual)", fill=(255, 200, 120), font=f_t)
        for n, m in enumerate(medidas):
            if m is None:
                continue
            im = Image.open(os.path.join(entrada, "%s_%d_a.png" % (clave, n))).convert("RGB")
            W, H = im.size
            im = im.crop(((W - recorte) // 2, (H - recorte) // 2, (W + recorte) // 2, (H + recorte) // 2)).resize((c, c))
            x, y = (n % 5) * c, 44 + (n // 5) * (c + 52)
            hoja.paste(im, (x, y))
            etiqueta = "%d · %s" % (n + 1, m["textura"])
            if tipo == "fuego":
                dato = "área %d · amarillo %.0f%% · rojo %.0f%% · mov %.0f" % (m["area"], m["amarillo"], m["rojo"], m["movimiento"])
            elif tipo == "agua":
                dato = "contraste %.0f · detalle %.1f · mov %.1f" % (m["contraste"], m["detalle"], m["movimiento"])
            else:
                dato = "grieta %d px · esquinas %.0f%%" % (m["grieta"], m.get("esquinas", 0))
            d.text((x + 6, y + c + 4), etiqueta, fill=(235, 235, 235), font=f_n)
            d.text((x + 6, y + c + 25), dato, fill=(170, 200, 230), font=f_n)
        hoja.save(os.path.join(salida, "hoja_%s.png" % clave))
    json.dump(todo, open(os.path.join(salida, "medidas.json"), "w", encoding="utf-8"), ensure_ascii=False, indent=1)
    for clave, medidas in todo.items():
        print("==", clave)
        for m in medidas:
            print("  ", m)


if __name__ == "__main__":
    main()
