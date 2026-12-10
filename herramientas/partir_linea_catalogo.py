#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
10/12/2026 (Pablo): el glifo ᛁ «linea» se parte en dos glifos que se ganan por separado: HAZ (= linea_x, trazo horizontal)
y MURO (= linea_z, trazo vertical). Este script reclasifica la cabecera `; necesita` de las plantillas del catalogo
(herramientas/generador_mapas/catalogo/*.txt) que piden `linea`:

  - Mira sus lineas `; prueba solucion ...` EN ORDEN (la A primero). La primera solucion que nombra `linea_x` / `linea_z` decide:
      solo linea_x  -> haz
      solo linea_z  -> muro
      las dos       -> haz+muro
  - Una plantilla sin ninguna solucion que nombre linea se deja con `linea` y se lista (la resuelve a mano quien la mantiene).
  - Solo cambia la linea `; necesita ...` (la palabra `linea` entera); el resto del archivo queda byte a byte igual.

Uso:
    python herramientas/partir_linea_catalogo.py            informa (no escribe nada)
    python herramientas/partir_linea_catalogo.py --aplicar  escribe los cambios
"""
import re
import sys
from pathlib import Path

CATALOGO = Path(__file__).resolve().parent / "generador_mapas" / "catalogo"
RE_NECESITA = re.compile(r"^(;\s*necesita\s+)(.*)$")
RE_LINEA = re.compile(r"(?<![A-Za-z0-9_])linea(?![A-Za-z0-9_])")
RE_SOLUCION = re.compile(r"^;\s*prueba\s+solucion\b(.*)$")


def decidir(lineas):
    """Devuelve 'haz', 'muro', 'haz+muro' o '' (sin resolver) mirando las soluciones en orden."""
    for ln in lineas:
        m = RE_SOLUCION.match(ln)
        if not m:
            continue
        txt = m.group(1)
        x = "linea_x" in txt
        z = "linea_z" in txt
        if x and z:
            return "haz+muro"
        if x:
            return "haz"
        if z:
            return "muro"
    return ""


def main():
    aplicar = "--aplicar" in sys.argv
    cambios = {"haz": [], "muro": [], "haz+muro": [], "sin_resolver": []}
    for ruta in sorted(CATALOGO.glob("*.txt")):
        crudo = ruta.read_bytes()
        texto = crudo.decode("utf-8")
        fin = "\r\n" if "\r\n" in texto else "\n"
        lineas = texto.split(fin)
        idx = None
        for i, ln in enumerate(lineas):
            m = RE_NECESITA.match(ln)
            if m and RE_LINEA.search(m.group(2)):
                idx = i
                break
        if idx is None:
            continue
        nuevo = decidir(lineas)
        if nuevo == "":
            cambios["sin_resolver"].append(ruta.name)
            continue
        m = RE_NECESITA.match(lineas[idx])
        lineas[idx] = m.group(1) + RE_LINEA.sub(nuevo, m.group(2))
        cambios[nuevo].append((ruta.name, lineas[idx]))
        if aplicar:
            ruta.write_bytes(fin.join(lineas).encode("utf-8"))
    for clave in ("haz", "muro", "haz+muro"):
        print("== %s: %d" % (clave, len(cambios[clave])))
        for nombre, ln in cambios[clave]:
            print("   %-38s %s" % (nombre, ln))
    print("== sin resolver (se dejan con `linea`): %d" % len(cambios["sin_resolver"]))
    for nombre in cambios["sin_resolver"]:
        print("   " + nombre)
    print("(aplicado)" if aplicar else "(solo informe: usa --aplicar para escribir)")


if __name__ == "__main__":
    main()
