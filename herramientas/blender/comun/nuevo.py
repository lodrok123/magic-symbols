# -*- coding: utf-8 -*-
"""Arranca un tema nuevo. Vale con el Python normal (no necesita Blender).

  python herramientas\\blender\\comun\\nuevo.py <tema> <lámina> [más láminas]

Crea docs/conceptos/<tema>/ (láminas copiadas, ficha.json de partida y PLAN.md) y herramientas/blender/<tema>/parte.py
(ejemplo que funciona). No sobrescribe nada: lo que ya existe se queda como está, y si la carpeta de herramientas del
tema ya existe no se escribe nada en ella.
"""
import json
import os
import shutil
import sys

sys.dont_write_bytecode = True
_AQUI = os.path.dirname(os.path.abspath(__file__))
if _AQUI not in sys.path:
    sys.path.insert(0, _AQUI)
import ficha as F  # noqa: E402

PLAN = """# {tema}

Ficha: `ficha.json`. Láminas: {laminas}.

## Qué es y dónde se usa

## Qué manda si la lámina se contradice

## Medidas

## Partes y quién las hace

## Rondas

## Diferencias que se quedan y por qué
"""

PARTE = '''# -*- coding: utf-8 -*-
"""Parte de ejemplo de «{tema}»: cámbiala por la primera pieza de verdad. La cabecera de comun/taller.py lo explica.
  herramientas\\\\blender\\\\comun\\\\lanzar.ps1 herramientas\\\\blender\\\\{tema}\\\\parte.py
"""
import os
import sys

sys.dont_write_bytecode = True
_COMUN = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "comun")
sys.path.insert(0, os.environ.get("TALLER_COMUN") or _COMUN)
import taller as T  # noqa: E402

T.abrir("{tema}")
T.nueva()
T.coleccion("parte")


def cuerpo(p):
    return T.union_s(T.capsula(p, (0, 0, 0.12), (0, 0, 0.55), 0.12, 0.16), T.esfera(p, (0, 0, 0.78), 0.17), 0.06)


ob = T.malla_sdf("cuerpo", cuerpo, (-0.3, -0.3, -0.05), (0.3, 0.3, 1.0), voxel=0.006)
T.pintar(ob, "base")
T.poner(ob, T.material())
print("REVISAR", T.revisar(ob))
T.guardar_parte("parte")
T.comparar("{vista}", "parte")
'''


def crear(tema, laminas):
    """Devuelve (creados, respetados)."""
    if not F.tema_valido(tema):
        raise F.ErrorFicha("El tema «%s» no vale: solo minúsculas sin acentos, números y _" % tema)
    if not laminas:
        raise F.ErrorFicha("Falta la lámina")
    tams = []
    for l in laminas:
        if not os.path.isfile(l):
            raise F.ErrorFicha("No existe la lámina %s" % l)
        tams.append(F.tam_imagen(l))
    nombres = [os.path.basename(l) for l in laminas]
    if len({n.lower() for n in nombres}) != len(nombres):
        raise F.ErrorFicha("Dos láminas se llaman igual: %s" % ", ".join(nombres))
    creados, respetados = [], []
    carpeta = os.path.join(F.dir_conceptos(), tema)
    os.makedirs(carpeta, exist_ok=True)
    for l, n in zip(laminas, nombres):
        destino = os.path.join(carpeta, n)
        if os.path.exists(destino):
            respetados.append(destino)
        else:
            shutil.copyfile(l, destino)
            creados.append(destino)
    vistas = {}
    for i, (n, (w, h)) in enumerate(zip(nombres, tams)):
        v = {"caja": [0, 0, w, h], "tipo": "orto", "azimut": 0, "elevacion": 0, "px_por_unidad": h,
             "ancla_px": [w // 2, h], "ancla_3d": [0, 0, 0]}
        if i:
            v["lamina"] = n
        vistas["entera" if i == 0 else "entera_%d" % (i + 1)] = v
    ficha = {"tema": tema, "lamina": nombres[0], "fondo": "auto", "colores": {}, "vistas": vistas}

    def escribir(ruta, texto):
        if os.path.exists(ruta):
            respetados.append(ruta)
            return
        with open(ruta, "x", encoding="utf-8", newline="\n") as f:
            f.write(texto)
        creados.append(ruta)

    escribir(os.path.join(carpeta, "ficha.json"), json.dumps(ficha, ensure_ascii=False, indent=2) + "\n")
    escribir(os.path.join(carpeta, "PLAN.md"), PLAN.format(tema=tema, laminas=", ".join("`%s`" % n for n in nombres)))
    herr = os.path.join(F.dir_herramientas(), tema)
    if os.path.exists(herr):
        respetados.append(herr + " (ya existe: no se escribe nada dentro)")
    else:
        os.makedirs(herr)
        escribir(os.path.join(herr, "parte.py"), PARTE.format(tema=tema, vista="entera"))
    return creados, respetados


def main(argv):
    if len(argv) < 2:
        print("Uso: nuevo.py <tema> <lámina> [más láminas]")
        return 2
    try:
        creados, respetados = crear(argv[0], argv[1:])
    except F.ErrorFicha as x:
        print("ERROR:", x)
        return 1
    for r in creados:
        print("CREADO", r)
    for r in respetados:
        print("YA EXISTE (no se toca)", r)
    return 0


if __name__ == "__main__":
    codigo = main(sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else sys.argv[1:])
    if codigo:
        sys.exit(codigo)
