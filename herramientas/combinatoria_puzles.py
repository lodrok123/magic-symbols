# -*- coding: utf-8 -*-
"""COMBINATORIA DE LOS PUZLES DE LOS BOSQUES (01/01/2027).

Pablo: «Haz combinatoria aqui para que ningun puzzle sea parecido». Cada puzle se describe con cuatro rasgos y se compara con todos los demás.
Datos en docs/conceptos/combinatoria_bosques.json (se editan a mano al poner, quitar o cambiar un puzle).

    python -X utf8 herramientas\\combinatoria_puzles.py              los puzles montados hoy
    python -X utf8 herramientas\\combinatoria_puzles.py --propuesta  con las salidas y entradas propuestas ya aplicadas

Parecido entre dos puzles, de 0 a 1: recetas en común (0,4) + lo que se golpea (0,25) + lo que estorba (0,15) + lo que hay que hacer (0,2).
Desde 0,6 se avisa. Las recetas se comparan enteras: «flecha+rebote» y «flecha+rebote+buscar» son distintas.
"""
import itertools
import json
import sys
from collections import Counter
from pathlib import Path

DATOS = Path(__file__).resolve().parent.parent / "docs" / "conceptos" / "combinatoria_bosques.json"
AVISO = 0.6
BASES = ("flecha", "haz", "muro")


def parecido(a, b):
    ra, rb = set(a["recetas"]), set(b["recetas"])
    junto = len(ra & rb) / len(ra | rb) if ra | rb else 0.0
    return (0.4 * junto + 0.25 * (a["recibe"] == b["recibe"]) + 0.15 * (a["estorbo"] == b["estorbo"]) + 0.2 * (a["gesto"] == b["gesto"]))


def parejas(puzles):
    """Las parejas que pasan del aviso, de más a menos parecida."""
    todas = ((parecido(a, b), a, b) for a, b in itertools.combinations(puzles, 2))
    return sorted((t for t in todas if t[0] >= AVISO - 1e-9), key=lambda t: -t[0])


def reparto(puzles):
    """Cuántos puzles admiten cada forma y cuántos cada combinación con apoyo."""
    formas, mezclas = Counter(), Counter()
    for p in puzles:
        formas.update({g for r in p["recetas"] for g in r.split("+") if g in BASES} or {"sin forma"})
        mezclas.update({r for r in p["recetas"] if "+" in r})
    return formas, mezclas


def elegir(datos, propuesta):
    if not propuesta:
        return [p for p in datos["puzles"] if not p.get("entra")]
    return [p for p in datos["puzles"] if not p.get("sale")]


def main():
    sys.stdout.reconfigure(encoding="utf-8")
    puzles = elegir(json.loads(DATOS.read_text(encoding="utf-8")), "--propuesta" in sys.argv)
    for nivel in sorted({p["nivel"] for p in puzles}):
        de_aqui = [p for p in puzles if p["nivel"] == nivel]
        formas, mezclas = reparto(de_aqui)
        print("\n%s: %d puzles" % (nivel, len(de_aqui)))
        for p in de_aqui:
            print("  %-10s %-32s %s" % (p["id"], p["titulo"], " | ".join(p["recetas"]) or "empujar"))
        print("  Formas: " + ", ".join("%s %d" % t for t in formas.most_common()))
        print("  Combinaciones: " + (", ".join("%s %d" % t for t in mezclas.most_common()) or "ninguna"))
    juntas = parejas(puzles)
    print("\nParejas parecidas (%.1f o más): %d" % (AVISO, len(juntas)))
    for v, a, b in juntas:
        print("  %.2f  %s (%s) y %s (%s)" % (v, a["titulo"], a["nivel"], b["titulo"], b["nivel"]))


if __name__ == "__main__":
    main()
