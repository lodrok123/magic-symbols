#!/usr/bin/env python3
"""Láminas de las proporciones por raza: mide con tools/medir_proporciones_razas.py y pinta las figuras con render.js.

    cd tools/laminas_proporciones_razas
    npm install three playwright          # una vez (y `npx playwright install chromium` si no hay Chromium)
    python generar.py [carpeta de salida]   # por defecto docs/capturas/proporciones_razas_2027-01-01

Escribe: lamina_sumicios.png y lamina_mouros.png (todos, a la misma altura sin gorro, con la franja donde deberían caer la barbilla
y la cadera según su figura base), comparativa_<modelo>.png (cada modelo que no cumple o está en el límite junto a su figura base),
estaturas_juego.png (a la escala con que salen en el juego) y medidas.json.
"""
import json
import os
import subprocess
import sys

AQUI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.dirname(AQUI))
import medir_proporciones_razas as mp  # noqa: E402

CORONA_EN = 0.80          # la coronilla (sin gorro) queda al 80 % del alto útil del azulejo: así caben los gorros
COLOR = {"base": "#1f5fa8", "cumple": "#2e7d4f", "limite": "#b26a00", "fuera": "#c0392b"}
ROTULO = {"base": "FIGURA BASE", "cumple": "cumple", "limite": "en el límite", "fuera": "NO CUMPLE"}
C_BARBILLA, C_HOMBRO, C_CADERA, C_RODILLA, C_CORONA = "#c0392b", "#1f6fc4", "#1f8a4c", "#7d4fc2", "#555555"
NOMBRE = {"cabezas": "cabezas", "piernas": "piernas", "tronco": "tronco", "brazo": "brazo", "hombros": "hombros", "orejas": "orejas"}
TIPO = {"varon": "varón", "mujer": "mujer", "aprendiz": "aprendiz", "anciano": "anciano", "anciana": "anciana"}


def es(x, dec=2):
    return (("%." + str(dec) + "f") % x).replace(".", ",")


def pct(x):
    return ("%+.0f %%" % (x * 100)).replace("-", "−")


def azulejo(f, **mas):
    m = f["medidas"]
    t = {"id": f["id"], "vista": "frente", "suelo": m["suelo"], "tope": m["tope"], "cx": m["centro_x"],
         "span": m["alto_glb"] * f["corona"] / CORONA_EN, "cabezaEscala": (mp.PROPORCIONES.get(f["id"]) or [None])[0]}
    t.update(mas)
    return t


def marcas_propias(f, rotulos=True, lado="izq"):
    m = f["medidas"]
    return [
        {"f": f["corona"], "color": C_CORONA, "texto": "coronilla" if rotulos else None, "lado": lado, "ancho": 1.0},
        {"f": f["barbilla"], "color": C_BARBILLA, "texto": "barbilla" if rotulos else None, "lado": lado},
        {"f": m["y_hombro"], "color": C_HOMBRO, "texto": "hombro" if rotulos else None, "lado": lado},
        {"f": m["y_cadera"], "color": C_CADERA, "texto": "cadera" if rotulos else None, "lado": lado},
        {"f": m["y_rodilla"], "color": C_RODILLA, "texto": "rodilla" if rotulos else None, "lado": lado},
    ]


def marcas_de_la_base(f, b):
    """Las líneas de la figura base llevadas al azulejo de `f` (las dos figuras están a la misma altura sin gorro)."""
    k = f["corona"] / b["corona"]
    mb = b["medidas"]
    return [{"f": v * k, "color": c, "dash": [5, 4], "ancho": 1.2} for v, c in (
        (b["barbilla"], C_BARBILLA), (mb["y_hombro"], C_HOMBRO), (mb["y_cadera"], C_CADERA), (mb["y_rodilla"], C_RODILLA))]


def lineas_medidas(f):
    r = f["relaciones"]
    return ["cabezas %s · piernas %s · tronco %s" % (es(r["cabezas"]), es(r["piernas"]), es(r["tronco"])),
            "brazo %s · hombros %s · orejas %s" % (es(r["brazo"]), es(r["hombros"]), es(r["orejas"]))]


def fallos(f):
    """Textos de las medidas fuera de tolerancia o en el límite, la peor primero."""
    orden = sorted((k for k in f["estado"] if f["estado"][k] != "cumple"), key=lambda k: -abs(f["desviacion"][k]) / mp.TOLERANCIA[k])
    return [{"texto": "%s %s (%s)%s" % (NOMBRE[k], es(f["relaciones"][k]), pct(f["desviacion"][k]), "" if f["estado"][k] == "fuera" else " · límite"),
             "color": COLOR[f["estado"][k]]} for k in orden]


def comparativa(f, b, salida):
    der = azulejo(f, label=f["id"], color=COLOR[f["veredicto"]], marcas=marcas_de_la_base(f, b) + marcas_propias(f, True, "der"),
                  sub=lineas_medidas(f) + fallos(f))
    izq = azulejo(b, label=b["id"] + " · figura base", color=COLOR["base"], marcas=marcas_propias(b, True, "izq"), sub=lineas_medidas(b))
    return {"tileW": 400, "tileH": 450, "cols": 2, "cabecera": 64, "pie": 48 + 14 * max(1, len(fallos(f))) + 8, "salida": salida,
            "titulo": "%s frente a %s" % (f["id"], b["id"]),
            "subtitulo": ["Misma altura sin gorro. Línea continua: el propio modelo. Línea de trazos: dónde cae en la figura base.",
                          "%s · %s %s · %s" % (f["papel"], f["raza"], TIPO[f["grupo"]], ROTULO[f["veredicto"]])],
            "tiles": [izq, der]}


def franjas(b, f):
    """Dónde deben caer la barbilla y la cadera de `f` para estar dentro de la tolerancia de su base `b` (fracciones del alto del GLB de `f`)."""
    tol_c = mp.TOLERANCIA_ESTIMADA if (f.get("tapa") or b.get("tapa")) else mp.TOLERANCIA["cabezas"]
    cb = b["relaciones"]["cabezas"]
    barb = [(1 - 1 / (cb * (1 - tol_c))) * f["corona"], (1 - 1 / (cb * (1 + tol_c))) * f["corona"]]
    pb = b["relaciones"]["piernas"]
    cad = [pb * (1 - mp.TOLERANCIA["piernas"]) * f["corona"], pb * (1 + mp.TOLERANCIA["piernas"]) * f["corona"]]
    return [{"a": barb[0], "b": barb[1], "color": "rgba(192,57,43,0.16)"}, {"a": cad[0], "b": cad[1], "color": "rgba(31,138,76,0.16)"}]


def lamina_raza(raza, filas, por_id, salida):
    orden = {"varon": 0, "mujer": 1, "aprendiz": 2, "anciano": 3, "anciana": 3}
    fs = sorted([f for f in filas if f["raza"] == raza], key=lambda f: (orden[f["grupo"]], not f.get("base"), f["id"]))
    tiles = []
    for f in fs:
        b = por_id[f["figura_base"]]
        m = f["medidas"]
        marcas = [{"f": f["corona"], "color": C_CORONA, "ancho": 1.0}, {"f": f["barbilla"], "color": C_BARBILLA}, {"f": m["y_cadera"], "color": C_CADERA}]
        sub = ["%s · %s cabezas" % (TIPO[f["grupo"]], es(f["relaciones"]["cabezas"])),
               {"texto": ROTULO[f["veredicto"]] + ("" if f.get("base") else " (base: %s)" % b["id"].replace("_sumicio", "")), "color": COLOR[f["veredicto"]]}]
        tiles.append(azulejo(f, label=f["id"], color=COLOR[f["veredicto"]], marcas=marcas, bandas=franjas(b, f), sub=sub))
    titulo = {"sumicio": "SUMICIOS", "mouro": "MOUROS"}[raza]
    return {"tileW": 236, "tileH": 330, "cols": 6 if len(fs) > 10 else 5, "cabecera": 64, "pie": 50, "salida": salida,
            "titulo": "%s · todos a la misma altura sin gorro" % titulo,
            "subtitulo": ["Líneas: coronilla (gris), barbilla (roja) y cadera (verde) de cada modelo. Franjas: dónde deben caer la barbilla y la cadera",
                          "según la figura base de su tipo (barbilla ±10 % en cabezas, ±15 % si la cabeza va tapada; cadera ±12 %)."],
            "tiles": tiles}


# (modelo, rótulo, alto total en u de juego con gorro, de dónde sale)
ESTATURAS = [
    ("jugadora_intermedia", "Mid (jugadora)", 1.00, "ALTO_PJ"),
    ("elfo_base", "elfo base", 1.00, "ALTO_PJ"),
    ("fantasma_elfo_rig", "mouro espectral", 0.90, "MouroEspectro3D.ALTO"),
    ("goblin_warrior_chibi", "goblin guerrero (Fraga)", 0.85, "ALTO_PJ"),
    ("goblin_warrior_chibi", "vecino (poblado)", 1.06, "Sumiciu.estatura"),
    ("goblin_warrior_chibi", "guardia (poblado)", 1.16, "visita"),
    ("goblin_warrior_chibi", "peque (poblado)", 0.69, "Palloza_Iria"),
    ("goblin_archer_chibi", "aprendiz (torre)", 0.95, "Torre_1_Estudio"),
    ("goblin_base", "gorro verde (gremio)", 1.05, "Gremio"),
    ("mira_sumicio", "escriba Mira", 1.16, "Torre_1_Estudio"),
    ("iria_sumicio", "panadera Iria", 1.06, "Sumiciu.estatura"),
    ("marimanta", "Marimanta (poblado)", 1.05, "visita"),
    ("marimanta", "Marimanta (ALTO_PJ)", 0.80, "ALTO_PJ"),
]
U_JUEGO = 1.42            # u de juego que caben en el alto útil del azulejo de estaturas


def lamina_estaturas(por_id, salida):
    tiles = []
    for ident, rotulo, alto, _origen in ESTATURAS:
        f = por_id[ident]
        m = f["medidas"]
        sin = alto * f["corona"]
        marcas = [{"f": 1.0 / alto, "color": "#1f6fc4", "dash": [5, 4], "ancho": 1.1}, {"f": f["corona"], "color": C_CORONA, "ancho": 1.2}]
        tiles.append(azulejo(f, span=U_JUEGO * m["alto_glb"] / alto, label=rotulo, marcas=marcas,
                             sub=["%s u con gorro" % es(alto), {"texto": "%s u sin gorro" % es(sin), "color": "#1b1b1b"}]))
    return {"tileW": 172, "tileH": 330, "cols": len(tiles), "cabecera": 64, "pie": 50, "salida": salida,
            "titulo": "ESTATURA EN EL JUEGO · cada figura a la escala con que sale",
            "subtitulo": ["Línea de trazos azul: 1,00 u, la coronilla de Mid. Línea gris: la coronilla de cada figura sin contar el gorro.",
                          "El mismo modelo de goblin mide 0,85 u en la Fraga y entre 0,69 y 1,16 u en el poblado."],
            "tiles": tiles}


def main():
    salida = os.path.abspath(sys.argv[1]) if len(sys.argv) > 1 else os.path.join(mp.RAIZ, "docs", "capturas", "proporciones_razas_2027-01-01")
    os.makedirs(salida, exist_ok=True)
    filas = mp.evaluar(mp.medir_todo())
    por_id = {f["id"]: f for f in filas}
    specs = [lamina_raza("sumicio", filas, por_id, os.path.join(salida, "lamina_sumicios.png")),
             lamina_raza("mouro", filas, por_id, os.path.join(salida, "lamina_mouros.png")),
             lamina_estaturas(por_id, os.path.join(salida, "estaturas_juego.png"))]
    for f in filas:
        if f["veredicto"] in ("fuera", "limite"):
            specs.append(comparativa(f, por_id[f["figura_base"]], os.path.join(salida, "comparativa_%s.png" % f["id"])))
    with open(os.path.join(salida, "medidas.json"), "w", encoding="utf-8") as fh:
        limpio = [{k: v for k, v in f.items()} for f in filas]
        for f in limpio:
            f["medidas"] = {k: v for k, v in f["medidas"].items() if k != "articulaciones"}
        json.dump({"tolerancia": mp.TOLERANCIA, "tolerancia_cabeza_tapada": mp.TOLERANCIA_ESTIMADA, "margen_limite": mp.MARGEN, "modelos": limpio},
                  fh, ensure_ascii=False, indent=1)
    ruta = os.path.join(AQUI, "_laminas.json")
    with open(ruta, "w", encoding="utf-8") as fh:
        json.dump(specs, fh)
    try:
        codigo = subprocess.call(["node", os.path.join(AQUI, "render.js"), ruta], cwd=AQUI)
    finally:
        os.remove(ruta)
    try:      # paleta de 256 colores: las láminas pesan la cuarta parte y se ven igual
        from PIL import Image
        for s in specs:
            if os.path.exists(s["salida"]):
                Image.open(s["salida"]).convert("RGB").quantize(colors=256, method=Image.Quantize.MEDIANCUT, dither=Image.Dither.FLOYDSTEINBERG).save(s["salida"], optimize=True)
    except ImportError:
        pass
    return codigo


if __name__ == "__main__":
    sys.exit(main())
