#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""Muda archivos del juego fuera de laboratorios/ y herramientas/ y arregla las rutas que los citan.

Lee tools/mudanzas_laboratorios.json: una lista de {"de": ruta vieja, "a": ruta nueva, "nota": opcional}.
  - Ruta de archivo: se mueve con `git mv` junto con su .uid y su .import (si existen).
  - Ruta que termina en "/": se mueve la carpeta entera, archivo a archivo (la carpeta nueva puede existir ya).
Después sustituye la ruta vieja por la nueva en los archivos de texto del repo (versionados o nuevos).

Se puede ejecutar otra vez cuando llegue código de otra rama que aún use las rutas viejas: lo que ya se movió se salta
y solo se vuelven a sustituir las rutas.

  python -X utf8 tools/mudar_rutas.py               # muda y sustituye
  python -X utf8 tools/mudar_rutas.py --comprobar   # solo lista lo que queda con ruta vieja; sale con 1 si hay algo
  python -X utf8 tools/mudar_rutas.py --simular     # dice lo que haría, sin tocar nada

NO toca docs/, respaldos/, arte/, copias congeladas (*.gd.txt, herramientas/piloto_v8/copia_*), ni a sí mismo.
Lee y escribe en UTF-8 sin cambiar finales de línea ni añadir BOM.
"""
import json
import os
import subprocess
import sys

RAIZ = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
TABLA = os.path.join(RAIZ, "tools", "mudanzas_laboratorios.json")

EXT_TEXTO = {".gd", ".tscn", ".tres", ".gdshader", ".gdshaderinc", ".glsl", ".glslinc", ".import", ".cfg", ".godot", ".json", ".py", ".cmd", ".ps1"}
# .txt: solo en datos de nivel, en tools, en los créditos y en las carpetas a las que se muda algo (p. ej. la licencia del haz de gas)
TXT_CARPETAS_FIJAS = ("mundo/datos_nivel/", "tools/", "nucleo/datos/")
EXCLUIDOS_PREFIJO = ("docs/", "respaldos/", "arte/", "output/", ".godot/", ".git/", "herramientas/piloto_v8/copia_")
EXCLUIDOS_EXACTOS = ("tools/mudar_rutas.py", "tools/mudanzas_laboratorios.json")


def git(*args):
    r = subprocess.run(["git", *args], cwd=RAIZ, capture_output=True, text=True, encoding="utf-8")
    if r.returncode != 0:
        raise RuntimeError("git %s: %s" % (" ".join(args), r.stderr.strip()))
    return r.stdout


def cargar_tabla():
    with open(TABLA, "r", encoding="utf-8") as f:
        datos = json.load(f)
    if isinstance(datos, dict):
        datos = datos.get("mudanzas", [])
    return [(d["de"].replace("\\", "/"), d["a"].replace("\\", "/")) for d in datos]


def archivos_del_repo():
    """Rutas relativas (con /) versionadas o nuevas sin ignorar."""
    sal = git("-c", "core.quotepath=off", "ls-files", "-z", "--cached", "--others", "--exclude-standard")
    return [p for p in sal.split("\0") if p]


def es_texto_a_revisar(rel, carpetas_destino):
    if rel in EXCLUIDOS_EXACTOS or rel.startswith(EXCLUIDOS_PREFIJO) or rel.endswith(".gd.txt"):
        return False
    if not os.path.isfile(os.path.join(RAIZ, rel)):
        return False
    ext = os.path.splitext(rel)[1].lower()
    if ext in EXT_TEXTO:
        return True
    if ext == ".txt":
        return rel.startswith(TXT_CARPETAS_FIJAS) or rel.startswith(carpetas_destino)
    return False


def leer(rel):
    with open(os.path.join(RAIZ, rel), "rb") as f:
        crudo = f.read()
    try:
        return crudo.decode("utf-8")
    except UnicodeDecodeError:
        return None


def escribir(rel, texto):
    with open(os.path.join(RAIZ, rel), "wb") as f:
        f.write(texto.encode("utf-8"))


def pares_de_archivo(de, a):
    """Un archivo y sus acompañantes (.uid, .import)."""
    return [(de, a), (de + ".uid", a + ".uid"), (de + ".import", a + ".import")]


def mover(de, a, simular, versionados):
    """Mueve un archivo si aún existe en la ruta vieja. Devuelve cuántos movió."""
    n = 0
    for d, nuevo in pares_de_archivo(de, a):
        ruta_d = os.path.join(RAIZ, d)
        if not os.path.exists(ruta_d):
            continue
        ruta_n = os.path.join(RAIZ, nuevo)
        if os.path.exists(ruta_n):
            print("  AVISO: el destino ya existe, no se mueve: %s -> %s" % (d, nuevo))
            continue
        print("  mv %s -> %s" % (d, nuevo))
        n += 1
        if simular:
            continue
        os.makedirs(os.path.dirname(ruta_n), exist_ok=True)
        if d in versionados:
            git("mv", d, nuevo)
        else:
            os.rename(ruta_d, ruta_n)
    return n


def expandir(tabla):
    """Convierte las carpetas ("de" acabado en /) en pares de archivos y devuelve (pares_archivo, pares_texto, carpetas_destino)."""
    pares = []
    carpetas_destino = []
    for de, a in tabla:
        if de.endswith("/"):
            if not a.endswith("/"):
                a += "/"
            carpetas_destino.append(a)
            base = os.path.join(RAIZ, de)
            if os.path.isdir(base):
                for dirpath, _dirs, ficheros in os.walk(base):
                    for nom in ficheros:
                        if nom.endswith((".uid", ".import")):
                            continue
                        rel = os.path.relpath(os.path.join(dirpath, nom), RAIZ).replace("\\", "/")
                        pares.append((rel, a + rel[len(de):]))
        else:
            pares.append((de, a))
    return pares, tuple(carpetas_destino)


def main():
    comprobar = "--comprobar" in sys.argv
    simular = "--simular" in sys.argv
    tabla = cargar_tabla()
    pares, carpetas_destino = expandir(tabla)
    # sustituciones de texto: carpetas y archivos; lo más largo primero
    sust = sorted(set(tabla), key=lambda p: -len(p[0]))
    # los archivos sueltos de carpetas ya se cubren con la sustitución de la carpeta; los .uid/.import no se citan por ruta
    lista = archivos_del_repo()
    versionados = set(git("ls-files", "-z").split("\0"))

    if not comprobar:
        total = 0
        for de, a in pares:
            total += mover(de, a, simular, versionados)
        print("Movidos: %d archivos%s" % (total, " (simulado)" if simular else ""))
        lista = archivos_del_repo() if not simular else lista

    cambiados = 0
    pendientes = []
    for rel in lista:
        if not es_texto_a_revisar(rel, carpetas_destino):
            continue
        t = leer(rel)
        if t is None:
            with open(os.path.join(RAIZ, rel), "rb") as f:
                crudo = f.read()
            if any(de.encode("utf-8") in crudo for de, _a in sust):
                print("AVISO: no es UTF-8 y cita una ruta vieja; arréglalo a mano: " + rel)
                if comprobar:
                    pendientes.append(rel)
            continue
        nuevo = t
        for de, a in sust:
            if de in nuevo:
                nuevo = nuevo.replace(de, a)
        if nuevo != t:
            if comprobar or simular:
                pendientes.append(rel)
            else:
                escribir(rel, nuevo)
                cambiados += 1
    if comprobar:
        if pendientes:
            print("Quedan %d archivos con ruta vieja:" % len(pendientes))
            for p in pendientes:
                print("  " + p)
            return 1
        print("Sin rutas viejas.")
        return 0
    if simular:
        print("Rutas por sustituir en %d archivos:" % len(pendientes))
        for p in pendientes:
            print("  " + p)
        return 0
    print("Rutas sustituidas en %d archivos." % cambiados)
    return 0


if __name__ == "__main__":
    sys.exit(main())
