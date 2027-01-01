# -*- coding: utf-8 -*-
"""Escribe el contrato de medidas propuesto (a partir de taller.ARTIC_PX y wolf.json) y sus dos dibujos.

  lanzar.ps1 herramientas/blender/loberno/contrato.py        (después de medir_wolf.py y recortes.py)
Salidas: output/loberno/contrato.json, capturas/contrato_lado.png (articulaciones propuestas sobre la lámina),
capturas/contrato_wolf.png (huesos Wolf en reposo a la misma escala sobre la lámina).
"""
import os
import sys
import json
import numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import taller as T

# articulación -> (hueso Wolf, extremo) con el que se corresponde
WOLF = {
    "hocico": ("Head", "cola"), "base_craneo": ("Head", "cabeza"), "base_cuello": ("Neck1", "cabeza"),
    "espina_pecho": ("Torso3", "cabeza"), "espina_media": ("Torso", "cabeza"), "espina_grupa": ("Back", "cabeza"),
    "oreja_base": ("Ear1.L", "cabeza"), "oreja_punta": ("Ear4.L", "cola"),
    "hombro": ("FrontUpperLeg.L", "cabeza"), "codo": ("FrontLowerLeg.L", "cabeza"),
    "carpo": ("FrontLowerLeg.L", "cola"), "zarpa_del": ("IKFrontLeg.L", "cabeza"),
    "cadera": ("BackLeg.L", "cabeza"), "rodilla": ("BackUpperLeg.L", "cabeza"),
    "corvejon": ("BackLowerLeg.L", "cabeza"), "zarpa_tra": ("IKBackLeg.L", "cabeza"),
    "cola_0": ("Tail1", "cabeza"), "cola_1": ("Tail3", "cabeza"), "cola_2": ("Tail5", "cabeza"),
    "cola_3": ("Tail7", "cabeza"), "cola_4": ("Tail8", "cola"),
}
# desplazamiento del rótulo (px de la imagen ×3)
ROTULO = {
    "hocico": (-40, 50), "ojo": (-90, -20), "craneo": (-130, -55), "base_craneo": (50, -95),
    "base_cuello": (70, -90), "cruz": (60, -100), "lomo_medio": (-20, -80), "grupa": (-10, -70),
    "pecho_bajo": (80, 60), "vientre": (-10, 80), "oreja_base": (80, -20), "oreja_punta": (50, 5),
    "hombro": (-190, 0), "codo": (-160, 10), "carpo": (-160, 0), "zarpa_del": (-190, -5),
    "espina_pecho": (90, 30), "espina_media": (-40, 40), "espina_grupa": (-110, -40),
    "cadera": (-150, -10), "rodilla": (-160, 10), "corvejon": (50, 0), "zarpa_tra": (60, 0),
    "cola_0": (40, -60), "cola_1": (50, -40), "cola_2": (50, -40), "cola_3": (40, -60), "cola_4": (-40, -100),
}


def fondo(escala=3):
    x0, y0, x1, y1 = T.VISTAS["lado"]
    im = T.escalar(T.lamina()[y0:y1, x0:x1], (x1 - x0) * escala, (y1 - y0) * escala).copy()
    im = im * 0.7 + 0.3   # aclarado para que se lea lo dibujado
    return im, lambda px, py: ((px - x0) * escala, (py - y0) * escala)


def main():
    with open(os.path.join(T.SALIDA, "wolf.json"), encoding="utf-8") as f:
        wolf = json.load(f)
    hueso = {b["nombre"]: b for b in wolf["huesos"]}
    tabla = {}
    for n, (px, py, x) in T.ARTIC_PX.items():
        p = T.artic(n)
        e = {"px": [px, py], "blender": [round(float(v), 3) for v in p]}
        if n in WOLF:
            h, extremo = WOLF[n]
            w = np.array(hueso[h][extremo])
            if n == "hocico":   # el hueso Head acaba antes que la trufa: se compara con la punta de la malla
                w = np.array((0.0, wolf["malla"]["minimo"][1], 1.91))
                e["nota"] = "punta de la malla actual, no del hueso"
            e["wolf_hueso"] = h + "." + ("head" if extremo == "cabeza" else "tail")
            e["wolf"] = [round(float(v), 3) for v in w]
            e["mover"] = [round(float(a - b), 3) for a, b in zip(p, w)]
            e["distancia"] = round(float(np.linalg.norm(p - w)), 3)
        tabla[n] = e
    # Boca abrible (ronda 20 de la cabeza). No salen de la lámina: los fija cabeza.py (MAND_EJE y la punta de la malla
    # «Cabeza_mandibula»). El hueso de la mandíbula gira sobre el eje X que pasa por «mandibula»; «menton» es su punta.
    for n, b, nota in (("mandibula", (0.0, -2.44, 2.09), "eje transversal (X) de la mandíbula, tras la comisura; peso por vértice en el atributo «mandibula»"),
                       ("menton", (0.0, -2.886, 1.998), "punta de la mandíbula inferior (boca cerrada)")):
        px, py = T.a_lado(b[1], b[2])
        tabla[n] = {"px": [int(round(px)), int(round(py))], "blender": list(b), "nota": nota}

    # Orejas (ronda 24 de la cabeza): llevadas a las marcas de la lámina de lado; las fija cabeza.py (OR_B, OR_P).
    for n, b in (("oreja_base", (0.36, -2.09, 2.62)), ("oreja_punta", (0.471, -2.231, 3.187))):
        px, py = T.a_lado(b[1], b[2])
        tabla[n].update({"px": [int(round(px)), int(round(py))], "blender": list(b),
                         "nota": "R24: fijada por cabeza.py (oreja llevada a las marcas de la lámina de lado)"})
        if "wolf" in tabla[n]:
            w = np.array(tabla[n]["wolf"])
            tabla[n]["mover"] = [round(float(v), 3) for v in np.array(b) - w]
            tabla[n]["distancia"] = round(float(np.linalg.norm(np.array(b) - w)), 3)

    def largo(a, b, fuente):
        return round(float(np.linalg.norm(np.array(tabla[a][fuente]) - np.array(tabla[b][fuente]))), 3)

    segmentos = {}
    for a, b in (("hocico", "base_craneo"), ("base_craneo", "base_cuello"), ("base_cuello", "espina_grupa"),
                 ("hombro", "codo"), ("codo", "carpo"), ("carpo", "zarpa_del"), ("cadera", "rodilla"),
                 ("rodilla", "corvejon"), ("corvejon", "zarpa_tra"), ("cola_0", "cola_4"),
                 ("oreja_base", "oreja_punta")):
        l, w = largo(a, b, "blender"), largo(a, b, "wolf")
        segmentos[a + "-" + b] = {"lamina": l, "wolf": w, "razon": round(l / w, 2)}
    contrato = {
        "ejes": "Blender, Z arriba, zarpas en z=0, mira a -Y, su izquierda es +X (la que se ve en la vista lado)",
        "K": T.K, "PX0": T.PX0, "SUELO": T.SUELO,
        "formula_lado": "Y = (px - 1217) * 0.013 ; Z = (254 - py) * 0.013   (px de la lámina de 1536x1024)",
        "formula_cabeza_frente": "X = (px - 188) * 0.00421 ; Z = 2.07 + (889 - py) * 0.00421",
        "altura_cruz": {"lamina_con_melena": round(float((T.SUELO - 42) * T.K), 3), "wolf": wolf["altura_cruz"]},
        "semianchos_X": {"orejas_punta": 0.44, "ojos": 0.18, "melena": 0.75, "tronco": 0.55, "hombro": 0.42,
                         "cadera": 0.40, "zarpas": 0.34, "cola_radio_max": 0.5},
        "simetria": "esqueleto simétrico: cada par de patas usa el promedio de las dos de la lámina",
        "articulaciones": tabla,
        "segmentos": segmentos,
    }
    with open(os.path.join(T.SALIDA, "contrato.json"), "w", encoding="utf-8") as f:
        json.dump(contrato, f, ensure_ascii=False, indent=1)
    for n, e in tabla.items():
        print("ART %-12s px %-12s B (%5.2f %5.2f %5.2f)%s" % (n, e["px"], *e["blender"],
              "  %-22s W (%5.2f %5.2f %5.2f) mover (%5.2f %5.2f %5.2f) = %.2f" % (e["wolf_hueso"], *e["wolf"],
                                                                        *e["mover"], e["distancia"])
              if "wolf" in e else ""))
    for n, s in segmentos.items():
        print("SEG %-24s lámina %.2f wolf %.2f x%.2f" % (n, s["lamina"], s["wolf"], s["razon"]))

    # ---- articulaciones propuestas
    im, p = fondo()
    cadenas = (("hocico", "base_craneo", "base_cuello", "espina_pecho", "espina_media", "espina_grupa", "cola_0",
                "cola_1", "cola_2", "cola_3", "cola_4"), ("espina_pecho", "hombro", "codo", "carpo", "zarpa_del"),
               ("espina_grupa", "cadera", "rodilla", "corvejon", "zarpa_tra"), ("oreja_base", "oreja_punta"),
               ("cruz", "lomo_medio", "grupa"))
    for c in cadenas:
        for a, b in zip(c, c[1:]):
            T.dibujo.linea(im, p(*T.ARTIC_PX[a][:2]), p(*T.ARTIC_PX[b][:2]), (0.0, 0.45, 0.9), 3)
    for n, (px, py, _) in T.ARTIC_PX.items():
        x, y = p(px, py)
        dx, dy = ROTULO.get(n, (20, -20))
        T.dibujo.linea(im, (x, y), (x + dx + len(n) * 6, y + dy + 8), (0.15, 0.15, 0.15), 1)
        T.dibujo.disco(im, x, y, 6, (0, 0, 0))
        T.dibujo.disco(im, x, y, 4, (1.0, 0.9, 0.0))
    for n, (px, py, _) in T.ARTIC_PX.items():
        x, y = p(px, py)
        dx, dy = ROTULO.get(n, (20, -20))
        T.dibujo.texto(im, x + dx, y + dy, n, escala=2)
    T.guardar(os.path.join(T.CAPTURAS, "contrato_lado.png"), im)

    # ---- huesos Wolf actuales a la misma escala (con las propuestas en amarillo)
    im, p = fondo()

    def q(v):
        return p(*T.a_lado(v[1], v[2]))

    for b in wolf["huesos"]:
        n = b["nombre"]
        if n.endswith(".R") or n.startswith("PoleTarget") or n == "Body":
            continue
        T.dibujo.linea(im, q(b["cabeza"]), q(b["cola"]), (0.0, 0.0, 0.0), 5)
        T.dibujo.linea(im, q(b["cabeza"]), q(b["cola"]), (0.0, 0.8, 1.0), 3)
    for n, e in tabla.items():
        if "wolf" in e:
            a, b = q(e["wolf"]), p(*e["px"])
            T.dibujo.linea(im, a, b, (0.9, 0.0, 0.5), 2)
            T.dibujo.disco(im, a[0], a[1], 4, (0.0, 0.8, 1.0))
            T.dibujo.disco(im, b[0], b[1], 5, (1.0, 0.9, 0.0))
    T.dibujo.texto(im, 10, 10, "CIAN = WOLF EN REPOSO", escala=2)
    T.dibujo.texto(im, 10, 32, "AMARILLO = PROPUESTA. ROSA = CUANTO SE MUEVE", escala=2)
    T.guardar(os.path.join(T.CAPTURAS, "contrato_wolf.png"), im)
    print("CONTRATO hecho")


if __name__ == "__main__":
    main()
