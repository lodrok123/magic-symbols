# -*- coding: utf-8 -*-
"""MATRIZ DE REACTIVOS: medir y volcar (12/12/2026, docs/PLAN_REACTIVOS_2026-12-12.md, fase 2).

    python herramientas/matriz_reactivos/volcar_matriz.py --medir      pasa los cinco estímulos (una ejecución de Godot por estímulo, ~1 min cada una) y vuelca
    python herramientas/matriz_reactivos/volcar_matriz.py              solo vuelca lo ya medido (output/matriz_reactivos/<estimulo>.json)
    python herramientas/matriz_reactivos/volcar_matriz.py --hoja       además escribe la hoja «Matriz_reactivos» de docs/BD_INTERACTUABLES.xlsx (con Excel cerrado)

Sale: docs/MATRIZ_REACTIVOS.md (la tabla para leer) y output/matriz_reactivos/matriz.json (todo el detalle).
Código de salida 1 si algún escenario falla (avisos del mapa, pieza sin nodo, tipo de pieza sin medir) o si hay errores de script.
"""
import json
import os
import re
import subprocess
import sys

AQUI = os.path.dirname(os.path.abspath(__file__))
RAIZ = os.path.normpath(os.path.join(AQUI, "..", ".."))
SALIDA = os.path.join(RAIZ, "output", "matriz_reactivos")
INFORME = os.path.join(RAIZ, "docs", "MATRIZ_REACTIVOS.md")
HOJA = os.path.join(RAIZ, "docs", "BD_INTERACTUABLES.xlsx")
CONTROL = "reposo"      # la jugadora llega y no hace nada: lo que cambie aquí lo cambia el tiempo (trampas, mecanismos) y se descuenta del resto
ESTIMULOS = ["fuego", "agua", "tierra", "E", "pulso"]
PARALELO = 3
# Variables internas que cambian solas y no dicen nada de la reacción (relojes enteros, contadores de fotogramas).
RUIDO = re.compile(r"^_")
# Sello del muestrario -> id de la fila de la hoja Interactuables (cuando no coincide con el tipo de pieza).
FILA_HOJA = {"l_tronco": "tronco", "l_fogata": "fogata", "l_telarana": "telarana", "l_setas": "seta", "l_surtidor": "surtidor", "l_cuenco": "surtidor",
             "l_puerta_goblin": "puerta_goblin", "l_torre_goblin": "torre_goblin", "l_placa": "placa", "l_hierba": "hierba", "l_suelo": "casilla_suelo",
             "l_charca": "charca", "tinaja": "surtidor", "puente_losas": "puente", "puente_zarcillos": "puente_raices", "puente_arde": "puente_arde",
             "puente_barro": "puente_barro", "puente_raices": "puente_raices", "baba": "materiales", "baba_seca": "materiales", "condensador": "materiales",
             "liquidos": "materiales", "caldera": "barril_almacen", "roca_magma": "roca_empujable", "bloque_piedra": "bloque", "bloque_hielo": "bloque"}


def godot():
    local = os.path.join(RAIZ, "tools", "godot_local.txt")
    if os.environ.get("GODOT_EXE") and os.path.exists(os.environ["GODOT_EXE"]):
        return os.environ["GODOT_EXE"]
    if os.path.exists(local):
        ruta = open(local, encoding="utf-8").read().strip().strip('"')
        if os.path.exists(ruta):
            return ruta
    return os.path.join(RAIZ, "tools", "Godot_v4.7.2-stable_win64.exe")


def medir():
    os.makedirs(SALIDA, exist_ok=True)
    subprocess.run([sys.executable, os.path.join(AQUI, "generar_muestrario.py")], check=True)
    import time
    mal, cola, vivos = [], [CONTROL] + ESTIMULOS, []
    while cola or vivos:
        while cola and len(vivos) < PARALELO:
            e = cola.pop(0)
            print("midiendo %s..." % e, flush=True)
            f = open(os.path.join(SALIDA, "log_%s.txt" % e), "wb")
            pr = subprocess.Popen([godot(), "--headless", "--fixed-fps", "30", "--path", RAIZ, "--script", "res://herramientas/escenario_matriz_reactivos.gd", "--", e],
                                  stdout=f, stderr=subprocess.STDOUT)
            vivos.append((e, pr, f))
            time.sleep(4)          # el diario de la partida lleva la hora en el nombre: que no coincidan dos
        for x in list(vivos):
            if x[1].poll() is not None:
                x[2].close()
                vivos.remove(x)
                print("  %s: codigo %d" % (x[0], x[1].returncode), flush=True)
                if x[1].returncode != 0:
                    mal.append(x[0])
        time.sleep(1)
    return mal


def errores_de_script(e):
    """{sello: [errores]} leyendo el registro: las líneas `## sello` marcan a quién se le estaba lanzando."""
    ruta = os.path.join(SALIDA, "log_%s.txt" % e)
    res, fallos, sello = {}, [], "(al cargar)"
    if not os.path.exists(ruta):
        return res, ["no hay registro de %s: no se ha medido" % e]
    datos = open(ruta, "rb").read()
    texto = datos.decode("utf-16") if datos[:2] in (b"\xff\xfe", b"\xfe\xff") else datos.decode("utf-8", "replace")
    lineas = texto.splitlines()
    for i, l in enumerate(lineas):
        l = l.strip("﻿")
        if l.startswith("## "):
            sello = l[3:].strip()
            if sello == "fin":
                sello = "(al final)"
        elif l.startswith("FALLO "):
            fallos.append(l[6:].strip())
        elif "SCRIPT ERROR" in l or l.startswith("ERROR: ") and "at exit" not in l and "leaked" not in l and "still in use" not in l:
            detalle = l.strip()
            if i + 1 < len(lineas) and lineas[i + 1].strip().startswith("at:"):
                detalle += " " + lineas[i + 1].strip()
            res.setdefault(sello, [])
            if detalle not in res[sello]:
                res[sello].append(detalle)
    return res, fallos


def _claves(celda):
    """Lo que cambió en una celda, como conjunto de claves («senal:x», «cond:abierta»...)."""
    res = set()
    for cuando in ("pronto", "tarde"):
        c = (celda or {}).get(cuando) or {}
        res.update("senal:" + s for s in c.get("senales", []))
        for grupo in ("cond", "mundo", "vars"):
            res.update(grupo + ":" + k for k in (c.get(grupo) or {}))
    return res


def resumen(celda, control=None):
    """Una frase corta de lo que pasó en una pieza con un estímulo. Lo que también cambia en el `control` (sin estímulo) no cuenta."""
    if celda is None:
        return "sin medir"
    sola = _claves(control)
    trozos = []
    for cuando in ("pronto", "tarde"):
        c = celda.get(cuando) or {}
        for s in c.get("senales", []):
            if "senal:" + s in sola:
                continue
            t = "señal %s" % s
            if t not in trozos:
                trozos.append(t)
        for grupo in ("cond", "mundo", "vars"):
            for k, v in (c.get(grupo) or {}).items():
                if (grupo == "vars" and RUIDO.match(k)) or grupo + ":" + k in sola:
                    continue
                if cuando == "tarde" and k in ("bolsa", "oro"):
                    continue          # la bolsa y el oro son de toda la partida: al final llevan lo recogido en los demás sellos
                if k == "bolsa":
                    t = "bolsa cambia"
                else:
                    t = "%s %s" % (k, v)
                if cuando == "tarde" and t not in trozos and any(x.startswith(k + " ") for x in trozos):
                    t = "%s (al final) %s" % (k, v)
                if t not in trozos:
                    trozos.append(t)
        if c.get("en_brazos") and "se coge en brazos" not in trozos:
            trozos.append("se coge en brazos")
    dice = celda.get("dice", "")
    if celda.get("salio") is False:
        return "NO MEDIDO: la flecha no salió"
    if not trozos:
        return "— (dice que reacciona y no cambia nada)" if dice == "si" else "—"
    txt = "; ".join(trozos)
    if dice == "no":
        txt += " (dice que NO reacciona)"
    return txt


def cargar():
    matriz, orden = {}, []
    for e in [CONTROL] + ESTIMULOS:
        ruta = os.path.join(SALIDA, "%s.json" % e)
        if not os.path.exists(ruta):
            continue
        for fila in json.load(open(ruta, encoding="utf-8"))["filas"]:
            n = fila["nombre"]
            if n not in matriz:
                matriz[n] = {"nombre": n, "tipo": fila["tipo"], "params": fila["params"], "clase": fila.get("clase", ""), "falta_nodo": fila.get("falta_nodo", False),
                             "celdas": {}}
                orden.append(n)
            matriz[n]["celdas"][e] = fila
    return [matriz[n] for n in orden]


def volcar(filas, errores, fallos):
    medidos = [e for e in ESTIMULOS if any(e in f["celdas"] for f in filas)]
    t = ["# Matriz de reactivos: qué hace cada pieza con cada estímulo", "",
         "Generado por `herramientas/matriz_reactivos/volcar_matriz.py` a partir de `herramientas/escenario_matriz_reactivos.gd`. **Es una medida, no una opinión**: "
         "a cada pieza del nivel de prueba `MuestrarioReactivos` se le lanza una flecha de fuego, de agua y de tierra, se le pulsa E al lado y se le suelta un pulso sin elemento, "
         "y se anota qué cambia a los 1,5 s y al final (8 s después del último estímulo). «—» = no cambió nada observable (ni señales, ni estado, ni suelo, ni botín, ni bolsa).", "",
         "Límites: una sola flecha por pieza (lo que pide dos golpes no se ve), sin hechizos compuestos ni otros glifos, sin viento, hielo ni rayo (no están en la demo), "
         "y sin mirar el aspecto (eso es la revisión de Pablo, fase 3 del plan). Para verlo: `tools\\Godot_v4.7.2-stable_win64.exe --path . res://escenas/PruebaMuestrarioReactivos.tscn`.", ""]
    total = len(filas)
    solas = [(f["nombre"], sorted(_claves(f["celdas"].get(CONTROL)))) for f in filas if _claves(f["celdas"].get(CONTROL))]
    mudos = [f for f in filas if all(resumen(f["celdas"].get(e), f["celdas"].get(CONTROL)).startswith("—") for e in medidos)]
    t += ["## Resumen", "", "- Piezas medidas: %d (estímulos: %s)." % (total, ", ".join(medidos))]
    for e in medidos:
        n = sum(1 for f in filas if not resumen(f["celdas"].get(e), f["celdas"].get(CONTROL)).startswith("—"))
        t.append("- Reaccionan a **%s**: %d de %d." % (e, n, total))
    t.append("- No reaccionan a nada de la demo (%d): %s." % (len(mudos), ", ".join("`%s`" % f["nombre"] for f in mudos) or "ninguna"))
    incoh = [(f["nombre"], e) for f in filas for e in medidos if "dice que" in resumen(f["celdas"].get(e), f["celdas"].get(CONTROL))]
    t.append("- Lo que contesta la previsión (`spell_reacts`) no cuadra con lo medido en %d casos: %s." % (len(incoh), ", ".join("`%s`+%s" % x for x in incoh) or "ninguno"))
    n_err = sum(len(v) for d in errores.values() for v in d.values())
    t.append("- Errores de script durante la medida: %d." % n_err)
    for e, lista in fallos.items():
        for x in lista:
            t.append("- FALLO del escenario (%s): %s" % (e, x))
    t += ["", "## Tabla", "", "| Pieza (sello) | Tipo | " + " | ".join(medidos) + " |", "|---|---|" + "---|" * len(medidos)]
    for f in filas:
        celdas = [resumen(f["celdas"].get(e), f["celdas"].get(CONTROL)).replace("|", "\\|") for e in medidos]
        nombre = "`%s`" % f["nombre"] + (" %s" % f["params"] if f["params"] else "") + (" **(sin nodo)**" if f["falta_nodo"] else "")
        t.append("| %s | %s | %s |" % (nombre, f["tipo"], " | ".join(celdas)))
    if n_err:
        t += ["", "## Errores de script", ""]
        for e in medidos:
            for sello, lista in errores.get(e, {}).items():
                for x in lista:
                    t.append("- **%s** con `%s`: %s" % (e, sello, x[:400]))
    excl = json.load(open(os.path.join(AQUI, "muestrario.json"), encoding="utf-8"))["excluidos"]
    t += ["", "## Tipos de pieza que no se miden aquí", ""]
    for k, v in excl.items():
        t.append("- `%s`: %s." % (k, v))
    t += ["", "## Piezas que cambian solas (control sin estímulo)", "",
          "La jugadora llega al sello y no hace nada. Lo que cambia aquí lo mueve el tiempo o su presencia, y está descontado de la tabla.", ""]
    for nombre, claves in solas:
        t.append("- `%s`: %s." % (nombre, ", ".join(claves)))
    t += ["", "## Lo que falta por medir", ""]
    t += ["- Lo que no va por pieza de mapa (enredadera, flotador, tronco del estanque, tronco-puente, cofre mágico, animales): no está en el muestrario todavía.", ""]
    with open(INFORME, "w", encoding="utf-8", newline="\n") as fo:
        fo.write("\n".join(t))
    with open(os.path.join(SALIDA, "matriz.json"), "w", encoding="utf-8", newline="\n") as fo:
        json.dump({"filas": [{"nombre": f["nombre"], "tipo": f["tipo"], "params": f["params"], "clase": f["clase"],
                              "resumen": {e: resumen(f["celdas"].get(e), f["celdas"].get(CONTROL)) for e in medidos}} for f in filas], "errores": errores, "fallos": fallos}, fo, ensure_ascii=False, indent=1)
    print("%d piezas, %d sin reaccion, %d errores de script -> %s" % (total, len(mudos), n_err, INFORME))
    return medidos


def a_la_hoja(filas, medidos):
    import copy
    import datetime
    import openpyxl
    assert not os.path.exists(os.path.join(RAIZ, "docs", "~$BD_INTERACTUABLES.xlsx")), "cierra Excel antes"
    wb = openpyxl.load_workbook(HOJA)
    if "Matriz_reactivos" in wb.sheetnames:
        del wb["Matriz_reactivos"]
    ws = wb.create_sheet("Matriz_reactivos", wb.sheetnames.index("Interacciones") + 1)
    wi = wb["Interactuables"]
    cab = ["sello", "tipo", "claves", "fila_hoja"] + medidos
    estilo = wi.cell(1, 8)._style
    for c, h in enumerate(cab, 1):
        ws.cell(1, c).value = h
        ws.cell(1, c)._style = copy.copy(estilo)
        ws.column_dimensions[ws.cell(1, c).column_letter].width = 22 if c <= 4 else 48
    ids = {wi.cell(r, 1).value: r for r in range(2, wi.max_row + 1)}
    col_ver = [c.value for c in wi[1]].index("verificado") + 1
    hoy = datetime.date.today().strftime("%d/%m/%Y")
    probadas = set()
    for r, f in enumerate(filas, 2):
        fila_hoja = FILA_HOJA.get(f["nombre"], f["tipo"])
        valores = [f["nombre"], f["tipo"], f["params"], fila_hoja if fila_hoja in ids else ""] + [resumen(f["celdas"].get(e), f["celdas"].get(CONTROL)) for e in medidos]
        for c, v in enumerate(valores, 1):
            ws.cell(r, c).value = v
            ws.cell(r, c).alignment = openpyxl.styles.Alignment(wrap_text=True, vertical="top")
        if fila_hoja in ids and not f["falta_nodo"]:
            probadas.add(fila_hoja)
    ws.freeze_panes = "B2"
    ws.auto_filter.ref = "A1:%s%d" % (ws.cell(1, len(cab)).column_letter, len(filas) + 1)
    for i in probadas:
        if wi.cell(ids[i], col_ver).value != "Pablo (visto)":
            wi.cell(ids[i], col_ver).value = "Claude (probado)"
    wb.save(HOJA)
    print("hoja Matriz_reactivos escrita (%d filas); %d filas de Interactuables pasan a «Claude (probado)» (%s)" % (len(filas), len(probadas), hoy))


if __name__ == "__main__":
    mal = medir() if "--medir" in sys.argv else []
    errores, fallos = {}, {}
    for e in [CONTROL] + ESTIMULOS:
        err, fa = errores_de_script(e)
        if err:
            errores[e] = err
        if fa:
            fallos[e] = fa
    filas = cargar()
    medidos = volcar(filas, errores, fallos)
    if "--hoja" in sys.argv:
        a_la_hoja(filas, medidos)
    sys.exit(1 if mal or fallos or errores else 0)
