"""Monta la lámina comparativa de capacidades (17/12/2026).

Lee las fotos y medidas.json que deja captura_lamina_capacidades.gd en docs/capturas/lamina_capacidades/<bosque|cueva>/
y escribe docs/capturas/lamina_capacidades/LAMINA_CAPACIDADES.png:
  1. Antes / después de cada ajuste fotografiable, con el coste de GPU medido y la mejora estimada.
  2. Matriz trabajo × mejora de las 20 tarjetas de «Por hacer» (las fotografiables y las que no).
Uso: python herramientas/lamina_capacidades.py
"""
import json
import os
from PIL import Image, ImageDraw, ImageFont, ImageOps

RAIZ = os.path.join(os.path.dirname(__file__), "..", "docs", "capturas", "lamina_capacidades")
SALIDA = os.path.join(RAIZ, "LAMINA_CAPACIDADES.png")
FONDO = (24, 28, 26)
TEXTO = (232, 232, 224)
GRIS = (150, 156, 150)
VERDE = (120, 200, 120)
AMBAR = (230, 170, 90)


def fuente(t, negrita=False):
    for n in (["segoeuib.ttf", "arialbd.ttf"] if negrita else ["segoeui.ttf", "arial.ttf"]):
        try:
            return ImageFont.truetype(n, t)
        except OSError:
            pass
    return ImageFont.load_default()


F_TIT, F_SUB, F_TXT, F_PEQ = fuente(40, True), fuente(26, True), fuente(20), fuente(17)

# (escena, variante, título, trabajo, mejora estimada, zoom, nota)
FILAS = [
    ("bosque", "niebla_altura", "Niebla de altura + perspectiva aérea", "XS-S", 4, False,
     "Con la cámara A el bosque está cerca: a 0,018 casi no se nota y a 0,03 todo se vuelve lechoso. Hay que afinarla por zona y mirar si CicloDia3D la pisa."),
    ("bosque", "sombras_nubes", "Sombras de nubes (prototipo)", "S-M", 4, False,
     "Manchas grandes y frías que se moverían con el viento. Prototipo: un Decal con ruido sobre el suelo."),
    ("bosque", "lut_bioma", "LUT por bioma (prototipo)", "S-M", 4, False,
     "Sombras más frías y verdosas, luces neutras sin amarillo. La LUT de verdad se pinta por bioma."),
    ("cueva", "ssil", "SSIL: rebote de color (cueva)", "S", 3, False,
     "Casi no se nota en esta sala: la luz es baja y las paredes están lejos. Sube el coste de GPU."),
    ("bosque", "sombra_blanda_pcss", "Sombra blanda tipo PCSS (sol a 3°)", "XS", 2, True,
     "La sombra de la jugadora y de las copas se ablanda con la distancia. Zoom ×2."),
    ("bosque", "mezcla_cascadas", "Mezcla de cascadas de sombra", "XS", 2, True,
     "Quita el salto de nitidez entre cascadas. Solo se ve al moverse la cámara. Zoom ×2."),
    ("bosque", "smaa", "SMAA en vez de FXAA (la 4.7 lo trae)", "XS", 2, True,
     "Bordes de hierba algo más limpios. Zoom ×2."),
    ("bosque", "fsr2_67", "FSR 2 al 67 %", "S", 4, True,
     "En esta máquina NO ahorra GPU (mismo tiempo): hay que averiguar por qué antes de contar con ello para MS-496. Zoom ×2."),
]

ZOOM_CAJA = (560, 380, 1040, 650)  # alrededor de la jugadora y su sombra
ANCHO_IMG, ALTO_IMG = 640, 360
MARGEN = 40
COL_TXT = 460
ANCHO = MARGEN * 2 + COL_TXT + ANCHO_IMG * 2 + 20
ALTO_FILA = ALTO_IMG + 40

# Matriz trabajo × mejora (20 tarjetas de Por hacer, 17/12)
COLS = ["XS", "S", "S-M", "M", "M-L", "L"]
MATRIZ = {
    (4, "XS"): ["Niebla de altura"],
    (4, "S"): ["FSR de serie*", "Reverb + ducking (MS-336)"],
    (4, "S-M"): ["Sombras de nubes", "Anti-tiling suelos", "LUT por bioma"],
    (4, "M"): ["Fractura prefracturada", "Música por capas**"],
    (4, "M-L"): ["Ragdoll goblins"],
    (4, "L"): ["LightmapGI (prueba)"],
    (3, "XS"): ["Alpha-to-coverage + SMAA"],
    (3, "S"): ["Relleno y contraluz", "Cookies de luz", "Polvo en suspensión", "Rangos de visibilidad",
               "Colisión de partículas", "Horneado de shaders", "Grises + tira de color"],
    (2, "XS"): ["Cascadas, PCSS, caja, rugosidad"],
    (2, "S"): ["Normales ponderadas"],
}


def tarjeta_imagen(ruta, zoom):
    im = Image.open(ruta).convert("RGB")
    if zoom:
        im = im.crop(ZOOM_CAJA)
    return im.resize((ANCHO_IMG, ALTO_IMG), Image.LANCZOS)


def envolver(d, texto, f, ancho):
    lineas, actual = [], ""
    for p in texto.split():
        prueba = (actual + " " + p).strip()
        if d.textlength(prueba, font=f) > ancho:
            lineas.append(actual)
            actual = p
        else:
            actual = prueba
    if actual:
        lineas.append(actual)
    return lineas


def medidas(escena):
    try:
        return json.load(open(os.path.join(RAIZ, escena, "medidas.json"), encoding="utf-8"))
    except OSError:
        return {}


def main():
    alto_cab = 170
    alto_mat = 140 + 5 * 3 * 34 + 120
    alto_grises = ALTO_IMG + 120
    alto = alto_cab + len(FILAS) * ALTO_FILA + 60 + alto_grises + alto_mat
    lam = Image.new("RGB", (ANCHO, alto), FONDO)
    d = ImageDraw.Draw(lam)
    d.text((MARGEN, 30), "Lámina comparativa de capacidades · Godot 4.7 + Magic Symbols", font=F_TIT, fill=TEXTO)
    d.text((MARGEN, 86), "17/12/2026 · capturas reales con cámara A (Demo de novedades y Cueva Terra Fina prototipo) · "
           "GPU medida en esta máquina, media de 90 fotogramas · mejora estimada de 0 a 5", font=F_PEQ, fill=GRIS)
    d.text((MARGEN, 112), "Informe: docs/AUDITORIA_CAPACIDADES_2026-12-17.md · fotos: docs/capturas/lamina_capacidades/ · "
           "las animaciones (hierba, partículas) cambian algo entre fotos", font=F_PEQ, fill=GRIS)
    x_a = MARGEN + COL_TXT
    x_d = x_a + ANCHO_IMG + 20
    d.text((x_a, 140), "ANTES (de serie)", font=F_SUB, fill=GRIS)
    d.text((x_d, 140), "DESPUÉS", font=F_SUB, fill=VERDE)
    y = alto_cab
    for escena, var, tit, trabajo, mejora, zoom, nota in FILAS:
        m = medidas(escena)
        base = m.get("base", {}).get("gpu_ms")
        gpu = m.get(var, {}).get("gpu_ms")
        lam.paste(tarjeta_imagen(os.path.join(RAIZ, escena, "base.png"), zoom), (x_a, y))
        lam.paste(tarjeta_imagen(os.path.join(RAIZ, escena, var + ".png"), zoom), (x_d, y))
        d.text((MARGEN, y), tit, font=F_SUB, fill=TEXTO)
        yy = y + 40
        d.text((MARGEN, yy), f"Trabajo: {trabajo}    Mejora: {'●' * mejora}{'○' * (5 - mejora)}", font=F_TXT, fill=AMBAR)
        yy += 30
        if base is not None and gpu is not None:
            delta = gpu - base
            txt = f"GPU: {base:.2f} → {gpu:.2f} ms ({delta:+.2f})"
            if abs(delta) < 0.35:
                txt += " ≈ ruido"
            d.text((MARGEN, yy), txt, font=F_TXT, fill=TEXTO)
            yy += 30
        d.text((MARGEN, yy), "Escena: " + escena, font=F_PEQ, fill=GRIS)
        yy += 30
        for linea in envolver(d, nota, F_PEQ, COL_TXT - 30):
            d.text((MARGEN, yy), linea, font=F_PEQ, fill=TEXTO)
            yy += 23
        y += ALTO_FILA

    # Herramienta de grises (jerarquía de valores)
    y += 20
    d.line((MARGEN, y, ANCHO - MARGEN, y), fill=GRIS, width=1)
    y += 20
    d.text((MARGEN, y), "Herramienta: captura en grises (jerarquía de valores)", font=F_SUB, fill=TEXTO)
    d.text((MARGEN, y + 40), "Trabajo: S    Mejora: ●●●○○", font=F_TXT, fill=AMBAR)
    for i, linea in enumerate(envolver(d, "Sin color se ve qué manda en la foto. Aquí, el claro de la jugadora y "
                                          "el suelo de hierba tienen casi el mismo valor; el arbusto oscuro de la derecha sí separa.",
                                       F_PEQ, COL_TXT - 30)):
        d.text((MARGEN, y + 75 + i * 23), linea, font=F_PEQ, fill=TEXTO)
    for j, escena in enumerate(["bosque", "cueva"]):
        im = Image.open(os.path.join(RAIZ, escena, "base.png")).convert("L").convert("RGB")
        lam.paste(im.resize((ANCHO_IMG, ALTO_IMG), Image.LANCZOS), (x_a if j == 0 else x_d, y + 50))
    y += alto_grises

    # Matriz trabajo × mejora
    d.line((MARGEN, y, ANCHO - MARGEN, y), fill=GRIS, width=1)
    y += 20
    d.text((MARGEN, y), "Las 20 tarjetas de «Por hacer»: trabajo × mejora estimada", font=F_SUB, fill=TEXTO)
    d.text((MARGEN, y + 36), "Arriba a la izquierda = más mejora por menos trabajo. * FSR: en esta máquina no ahorra, ver arriba.  "
           "** Música: hace falta la música en capas (MS-69).", font=F_PEQ, fill=GRIS)
    y += 80
    col_ancho = (ANCHO - MARGEN * 2 - 120) // len(COLS)
    for c, nom in enumerate(COLS):
        d.text((MARGEN + 120 + c * col_ancho + 8, y), "Trabajo " + nom, font=F_TXT, fill=GRIS)
    y += 34
    for mejora in (4, 3, 2):
        filas = max(len(MATRIZ.get((mejora, c), [])) for c in COLS)
        h = max(filas, 1) * 26 + 20
        d.text((MARGEN, y + 8), f"Mejora {mejora}", font=F_TXT, fill=GRIS)
        for c, nom in enumerate(COLS):
            x0 = MARGEN + 120 + c * col_ancho
            items = MATRIZ.get((mejora, nom), [])
            bueno = (mejora - 1) * 2 - c  # más verde cuanto más mejora y menos trabajo
            tono = max(0, min(6, bueno))
            color = (30 + tono * 4, 40 + tono * 14, 34 + tono * 6) if items else (32, 36, 34)
            d.rectangle((x0 + 2, y, x0 + col_ancho - 4, y + h - 4), fill=color)
            for k, it in enumerate(items):
                d.text((x0 + 10, y + 8 + k * 26), it, font=F_PEQ, fill=TEXTO)
        y += h
    lam = lam.crop((0, 0, ANCHO, y + MARGEN))
    lam.save(SALIDA)
    print("lamina:", os.path.abspath(SALIDA), lam.size)


if __name__ == "__main__":
    main()
