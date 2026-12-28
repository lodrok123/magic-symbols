# -*- coding: utf-8 -*-
"""Firmas y descripciones del taller sin abrir los archivos (Python normal, sin Blender).

  python herramientas\\blender\\comun\\firmas.py            grupo, firma y primera línea de cada función pública
  python herramientas\\blender\\comun\\firmas.py material    solo las que encajen por nombre o descripción, enteras
"""
import ast
import os
import re
import sys
import unicodedata

AQUI = os.path.dirname(os.path.abspath(__file__))
ARCHIVOS = ("taller.py", "pelo.py", "tela.py")
_GRUPO = re.compile(r"^# -{10,} *(.+?) *$")


def _llano(t):
    return "".join(c for c in unicodedata.normalize("NFD", t.lower()) if not unicodedata.combining(c))


def _firma(n):
    if isinstance(n, ast.ClassDef):
        ini = next((m for m in n.body if isinstance(m, ast.FunctionDef) and m.name == "__init__"), None)
        args = ini.args if ini else None
        if args:
            args.args = args.args[1:]
        return "%s(%s)" % (n.name, ast.unparse(args) if args else "")
    return "%s(%s)" % (n.name, ast.unparse(n.args))


def funciones():
    """[(archivo, grupo, nombre, firma, descripción)] de las funciones y clases públicas."""
    out = []
    for archivo in ARCHIVOS:
        with open(os.path.join(AQUI, archivo), encoding="utf-8-sig") as f:
            texto = f.read()
        grupos = [(i + 1, m.group(1)) for i, linea in enumerate(texto.splitlines()) for m in [_GRUPO.match(linea)] if m]
        for n in ast.parse(texto).body:
            if not isinstance(n, (ast.FunctionDef, ast.ClassDef)) or n.name.startswith("_"):
                continue
            grupo = ([g for linea, g in grupos if linea < n.lineno] or [archivo[:-3]])[-1]
            out.append((archivo, grupo, n.name, _firma(n), ast.get_docstring(n) or ""))
    return out


def main(argv):
    if hasattr(sys.stdout, "reconfigure") and not sys.stdout.isatty():
        sys.stdout.reconfigure(encoding="utf-8")
    pide = _llano(" ".join(argv))
    lista = funciones()
    if pide:
        # si hay un nombre exacto, solo ese; si no, los que lo lleven en el nombre o en la descripción
        lista = [f for f in lista if _llano(f[2]) == pide] or [f for f in lista if pide in _llano(f[2] + " " + f[4])]
    if not lista:
        print("Nada encaja con «%s»." % " ".join(argv))
        return 1
    anterior = None
    for archivo, grupo, _, firma, doc in lista:
        if (archivo, grupo) != anterior:
            anterior = (archivo, grupo)
            print("\n== %s  (%s)" % (grupo, archivo))
        if pide:
            print(firma)
            for linea in (doc or "(sin descripción)").splitlines():
                print("    " + linea)
        else:
            print("  %s\n      %s" % (firma, doc.splitlines()[0] if doc else "(sin descripción)"))
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
