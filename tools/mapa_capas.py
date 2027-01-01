#!/usr/bin/env python3
"""Escribe en ARQUITECTURA.md la tabla de guiones repartidos en capas, sacada de los reparto_*.json (27/12/2026).

    python -X utf8 tools/mapa_capas.py              reescribe el bloque entre las marcas de ARQUITECTURA.md
    python -X utf8 tools/mapa_capas.py --comprobar  no escribe: sale con 1 si el bloque no esta al dia

El bloque va entre `<!-- mapa_capas:inicio -->` y `<!-- mapa_capas:fin -->`. La tabla no se edita a mano: se cambia el
reparto (o se anade uno nuevo) y se relanza esto. Asi el documento no puede decir otra cosa que lo que hay en el repo.
"""
import glob, io, json, os, re, sys

RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
DOC = os.path.join(RAIZ, "ARQUITECTURA.md")
INI, FIN = "<!-- mapa_capas:inicio -->", "<!-- mapa_capas:fin -->"
CARPETAS = ("nucleo", "mundo", "magia", "objetos", "enemigos", "jugador", "presentacion", "escenas")


def tabla():
    repartos = []
    for c in CARPETAS:
        repartos += glob.glob(os.path.join(RAIZ, c, "**", "reparto_*.json"), recursive=True)
    filas = []
    for p in sorted(repartos):
        with io.open(p, "r", encoding="utf-8") as h:
            r = json.load(h)
        orig = r["original"]
        with io.open(os.path.join(RAIZ, orig), "r", encoding="utf-8") as h:
            m = re.search(r"^class_name\s+(\w+)", h.read(), re.M)
        capas = [c["archivo"] for c in r["capas"]]
        carpeta = os.path.dirname(capas[0])
        # el nombre corto de la capa: el archivo sin el prefijo comun
        nombres = [os.path.basename(c)[:-3] for c in capas]
        pref = os.path.commonprefix(nombres)
        pref = pref[:pref.rfind("_") + 1] if "_" in pref else ""
        # sin recuentos de lineas: cambian con cada edicion y la comprobacion fallaria sin que la estructura haya cambiado
        filas.append("| `%s`%s | `%s/`: %s | `%s` |" % (
            orig, " (`%s`)" % m.group(1) if m else "", carpeta,
            ", ".join("`%s`" % n[len(pref):] for n in nombres), os.path.basename(p)))
    cab = ["| guion (el de siempre: su ruta y su `class_name`) | capas, de la más baja a la más alta | reparto |", "|---|---|---|"]
    return "\n".join(cab + filas)


def main():
    with io.open(DOC, "r", encoding="utf-8", newline="") as h:
        t = h.read()
    nl = "\r\n" if "\r\n" in t else "\n"
    if INI not in t or FIN not in t:
        print("FALLO: faltan las marcas %s / %s en ARQUITECTURA.md" % (INI, FIN))
        return 1
    antes, resto = t.split(INI, 1)
    _viejo, despues = resto.split(FIN, 1)
    nuevo = antes + INI + nl + tabla().replace("\n", nl) + nl + FIN + despues
    if "--comprobar" in sys.argv:
        if nuevo != t:
            print("FALLO: la tabla de capas de ARQUITECTURA.md no esta al dia; lanza  python -X utf8 tools/mapa_capas.py")
            return 1
        print("OK    la tabla de capas de ARQUITECTURA.md esta al dia")
        return 0
    with io.open(DOC, "w", encoding="utf-8", newline="") as h:
        h.write(nuevo)
    print("escrito: %d guiones en capas" % (tabla().count("\n") - 1))
    return 0


if __name__ == "__main__":
    sys.exit(main())
