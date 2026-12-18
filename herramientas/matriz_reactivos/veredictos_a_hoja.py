# -*- coding: utf-8 -*-
"""Pasa los veredictos de Pablo sobre los reactivos (docs/conceptos/reactivos/revision.json, clave `puzles_juego`, los que guarda la revisión
jugable del muestrario) a la hoja maestra docs/BD_INTERACTUABLES.xlsx, hoja Interactuables (con Excel cerrado):

    python herramientas/matriz_reactivos/veredictos_a_hoja.py

  · verificado     -> «Pablo (visto)» en toda fila con algún sello revisado;
  · decision_pablo -> «Aceptar» si TODOS los sellos revisados de la fila están aceptados; si alguno es «a cambiar» o «rechazado» se deja como esté;
  · nota_pablo     -> una línea por sello revisado: «<fecha> <sello>: <veredicto> · <comentario>» (se sustituyen las líneas anteriores de este script).
"""
import json
import os
import sys

import openpyxl

AQUI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, AQUI)
from volcar_matriz import FILA_HOJA, RAIZ, HOJA  # noqa: E402

REVISION = os.path.join(RAIZ, "docs", "conceptos", "reactivos", "revision.json")
MARCA = "[reactivos]"
NOMBRE = {"aceptado": "aceptado", "cambiar": "A CAMBIAR", "rechazado": "RECHAZADO"}


def main():
    assert not os.path.exists(os.path.join(RAIZ, "docs", "~$BD_INTERACTUABLES.xlsx")), "cierra Excel antes"
    rev = json.load(open(REVISION, encoding="utf-8")).get("puzles_juego", {})
    tipos = {s["nombre"]: s["tipo"] for s in json.load(open(os.path.join(AQUI, "muestrario.json"), encoding="utf-8"))["sellos"]}
    wb = openpyxl.load_workbook(HOJA)
    ws = wb["Interactuables"]
    cab = [c.value for c in ws[1]]
    col = {h: i + 1 for i, h in enumerate(cab)}
    fila_de = {ws.cell(r, 1).value: r for r in range(2, ws.max_row + 1) if ws.cell(r, 1).value}
    por_fila, sin_fila = {}, []
    for sello, v in rev.items():
        fila = FILA_HOJA.get(sello, tipos.get(sello, sello))
        if fila in fila_de:
            por_fila.setdefault(fila, []).append((sello, v))
        else:
            sin_fila.append(sello)
    for fila, lista in por_fila.items():
        r = fila_de[fila]
        ws.cell(r, col["verificado"]).value = "Pablo (visto)"
        if all(v["decision"] == "aceptado" for _, v in lista):
            ws.cell(r, col["decision_pablo"]).value = "Aceptar"
        previas = [l for l in str(ws.cell(r, col["nota_pablo"]).value or "").split("\n") if l.strip() and not l.startswith(MARCA)]
        nuevas = ["%s %s %s: %s%s" % (MARCA, str(v.get("fecha", ""))[:10], sello, NOMBRE.get(v["decision"], v["decision"]),
                                      (" · " + v["comentario"]) if v.get("comentario") else "") for sello, v in lista]
        ws.cell(r, col["nota_pablo"]).value = "\n".join(previas + nuevas)
    wb.save(HOJA)
    print("%d veredictos -> %d filas de la hoja; sin fila: %s" % (len(rev), len(por_fila), sin_fila))


if __name__ == "__main__":
    main()
