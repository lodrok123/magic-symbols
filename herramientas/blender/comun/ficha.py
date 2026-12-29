# -*- coding: utf-8 -*-
"""Ficha de un tema: docs/conceptos/<tema>/ficha.json. No depende de bpy ni de numpy.

{
  "tema": "asesino_sumicio",
  "lamina": "lamina.webp",                     lámina por defecto, relativa a la carpeta de la ficha
  "fondo": "#fdf1e0",                          color del papel ("auto" = mediana del borde de la lámina)
  "colores": {"verde": "#334138",              color fijo
              "piel": [300, 200, 320, 215]},   o zona [x0,y0,x1,y1] de la lámina de la que se saca la mediana
  "vistas": {
    "frente": {"caja": [60, 70, 480, 880], "tipo": "orto", "azimut": 0, "elevacion": 0,
               "px_por_unidad": 800, "ancla_px": [294, 860], "ancla_3d": [0, 0, 0]},
    "tres":   {"caja": [...], "tipo": "puntos",
               "puntos": {"nariz": [px, py, x, y, z], ...}}          6 puntos como mínimo
  }
}
Cada vista admite además: "lamina" (otro archivo), "pose" (acción «nombre» o «nombre@12», o colección), "manda" (texto:
qué manda esta vista) y, para la silueta de la lámina: "tolerancia" (0.06), "sombra" (true: la sombra suave del suelo
es fondo), "huecos" (true: el papel encerrado, p. ej. entre brazo y torso, es fondo), "tapar" [[x0,y0,x1,y1], ...]
(rótulos u otras cosas que no son el objeto, en px de la lámina). "detalle": true = primer plano (la cara): se
compara solo lo que cae dentro de la caja, porque el objeto sigue fuera de ella.
Opcionales arriba: "juego" {"azimut": [0, 35, 180], "elevacion": 36, "fov": 55, "distancia": 7, "pantalla_alto": 1080,
"escala": 1.0} · "articulaciones" {"codo": [x,y,z]  o  {"vista": "frente", "px": [px,py], "y": 0.0}} · "notas".

Ejes: Z arriba, pies en z = 0, mira a -Y, su izquierda es +X. azimut 0 = de frente, 90 = desde +X, 180 = espalda.
Todos los píxeles son de la lámina entera, (0,0) arriba a la izquierda.

Variables de entorno: TALLER_CONCEPTOS, TALLER_SALIDA y TALLER_HERRAMIENTAS cambian las raíces; TALLER_COMUN es la
carpeta de este taller, para un parte.py que no viva en herramientas/blender/<tema>/; TALLER_CALIDAD (vóxel) y
BLENDER_EXE (qué blender.exe usa lanzar.ps1).
"""
import json
import math
import os
import re
import struct
import sys

sys.dont_write_bytecode = True

AQUI = os.path.dirname(os.path.abspath(__file__))
RAIZ = os.path.abspath(os.path.join(AQUI, "..", "..", ".."))

_HEX = re.compile(r"^#[0-9a-fA-F]{6}$")
_NOMBRE = re.compile(r"^[A-Za-z0-9_\-]+$")
CLAVES = ("tema", "lamina", "fondo", "colores", "vistas", "juego", "articulaciones", "notas")
CLAVES_VISTA = ("caja", "lamina", "tipo", "azimut", "elevacion", "px_por_unidad", "ancla_px", "ancla_3d", "puntos",
                "pose", "manda", "tolerancia", "sombra", "huecos", "tapar", "detalle")
CLAVES_JUEGO = ("azimut", "elevacion", "fov", "distancia", "pantalla_alto", "escala")


class ErrorFicha(Exception):
    pass


def dir_conceptos():
    return os.environ.get("TALLER_CONCEPTOS") or os.path.join(RAIZ, "docs", "conceptos")


def dir_salida(tema):
    return os.path.join(os.environ.get("TALLER_SALIDA") or os.path.join(RAIZ, "output"), tema)


def dir_herramientas():
    return os.environ.get("TALLER_HERRAMIENTAS") or os.path.join(RAIZ, "herramientas", "blender")


def tema_valido(tema):
    return bool(re.match(r"^[a-z0-9_]+$", tema or ""))


def tam_imagen(ruta):
    """(ancho, alto) leyendo la cabecera de un png, jpeg o webp."""
    with open(ruta, "rb") as f:
        d = f.read(64)
        if d[:8] == b"\x89PNG\r\n\x1a\n":
            return struct.unpack(">II", d[16:24])
        if d[:4] == b"RIFF" and d[8:12] == b"WEBP":
            if d[12:16] == b"VP8X":
                return (int.from_bytes(d[24:27], "little") + 1, int.from_bytes(d[27:30], "little") + 1)
            if d[12:16] == b"VP8L":
                b = int.from_bytes(d[21:25], "little")
                return ((b & 0x3FFF) + 1, ((b >> 14) & 0x3FFF) + 1)
            if d[12:16] == b"VP8 ":
                w, h = struct.unpack("<HH", d[26:30])
                return (w & 0x3FFF, h & 0x3FFF)
        if d[:2] == b"\xff\xd8":
            f.seek(2)
            while True:
                b = f.read(1)
                if not b:
                    break
                if b != b"\xff":
                    continue
                m = f.read(1)
                while m == b"\xff":
                    m = f.read(1)
                if not m:
                    break
                c = m[0]
                if c in (0x01, 0xD8) or 0xD0 <= c <= 0xD7:
                    continue
                largo = struct.unpack(">H", f.read(2))[0]
                if 0xC0 <= c <= 0xCF and c not in (0xC4, 0xC8, 0xCC):
                    h, w = struct.unpack(">HH", f.read(5)[1:5])
                    return (w, h)
                f.seek(largo - 2, 1)
    raise ErrorFicha("No sé leer el tamaño de «%s»: tiene que ser png, jpeg o webp." % ruta)


def _num(v):
    return isinstance(v, (int, float)) and not isinstance(v, bool) and math.isfinite(v)


def _lista(v, n):
    return isinstance(v, list) and len(v) == n and all(_num(x) for x in v)


def leer(tema):
    """Lee y valida la ficha del tema. Devuelve el dict, con además '_carpeta', '_ruta' y en cada vista '_lamina'
    (ruta completa) y '_tam' (ancho, alto de esa lámina). Lanza ErrorFicha con TODOS los errores."""
    carpeta = os.path.join(dir_conceptos(), tema)
    ruta = os.path.join(carpeta, "ficha.json")
    if not os.path.isfile(ruta):
        raise ErrorFicha("No existe la ficha %s\nCréala con: python herramientas\\blender\\comun\\nuevo.py %s <lámina>"
                         % (ruta, tema))
    try:
        with open(ruta, encoding="utf-8-sig") as f:
            d = json.load(f)
    except json.JSONDecodeError as e:
        raise ErrorFicha("%s no es un JSON válido: línea %d, columna %d: %s" % (ruta, e.lineno, e.colno, e.msg))
    except UnicodeDecodeError:
        raise ErrorFicha("%s no está guardado en UTF-8." % ruta)
    errores = validar(d, carpeta, tema)
    if errores:
        raise ErrorFicha("Errores en %s:\n  - %s" % (ruta, "\n  - ".join(errores)))
    d["_carpeta"], d["_ruta"] = carpeta, ruta
    for v in d["vistas"].values():
        v["_lamina"] = os.path.join(carpeta, v.get("lamina") or d["lamina"])
        v["_tam"] = tam_imagen(v["_lamina"])
    d["_lamina"] = os.path.join(carpeta, d["lamina"])
    return d


def validar(d, carpeta, tema=None):
    """Lista de errores (vacía si la ficha está bien)."""
    e = []
    if not isinstance(d, dict):
        return ["la ficha tiene que ser un objeto {...}"]
    for k in d:
        if k not in CLAVES:
            e.append("clave desconocida «%s» (valen: %s)" % (k, ", ".join(CLAVES)))
    if not isinstance(d.get("tema"), str):
        e.append("falta «tema» (texto)")
    elif tema and d["tema"] != tema:
        e.append("«tema» dice «%s» pero la carpeta es «%s»" % (d["tema"], tema))
    tam = {}

    def lamina(nombre, donde):
        if not isinstance(nombre, str) or not nombre:
            e.append("%s: «lamina» tiene que ser el nombre de un archivo" % donde)
            return None
        if nombre not in tam:
            r = os.path.join(carpeta, nombre)
            if not os.path.isfile(r):
                e.append("%s: no existe la lámina %s" % (donde, r))
                tam[nombre] = None
            else:
                try:
                    tam[nombre] = tam_imagen(r)
                except ErrorFicha as x:
                    e.append(str(x))
                    tam[nombre] = None
        return tam[nombre]

    base = lamina(d.get("lamina"), "ficha")
    f = d.get("fondo")
    if not (f == "auto" or (isinstance(f, str) and _HEX.match(f))):
        e.append("«fondo» tiene que ser «#rrggbb» o «auto», y es %r" % (f,))
    col = d.get("colores", {})
    if not isinstance(col, dict):
        e.append("«colores» tiene que ser un objeto {nombre: «#rrggbb» o [x0,y0,x1,y1]}")
    else:
        for n, v in col.items():
            if isinstance(v, str) and _HEX.match(v):
                continue
            if _lista(v, 4) and v[0] < v[2] and v[1] < v[3]:
                if base and not (0 <= v[0] and v[2] <= base[0] and 0 <= v[1] and v[3] <= base[1]):
                    e.append("colores.%s: la zona %s se sale de la lámina (%d x %d)" % (n, v, base[0], base[1]))
                continue
            e.append("colores.%s: se esperaba «#rrggbb» o una zona [x0,y0,x1,y1] con x0<x1 e y0<y1, y es %r" % (n, v))
    vistas = d.get("vistas")
    if not isinstance(vistas, dict) or not vistas:
        e.append("«vistas» tiene que ser un objeto con al menos una vista")
        vistas = {}
    for n, v in vistas.items():
        q = "vistas.%s" % n
        if not _NOMBRE.match(n):
            e.append("%s: el nombre solo admite letras sin acentos, números, _ y -" % q)
        if not isinstance(v, dict):
            e.append("%s: tiene que ser un objeto {...}" % q)
            continue
        for k in v:
            if k not in CLAVES_VISTA:
                e.append("%s: clave desconocida «%s»" % (q, k))
        t = lamina(v["lamina"], q) if "lamina" in v else base
        c = v.get("caja")
        if not _lista(c, 4) or not (c[0] < c[2] and c[1] < c[3]) or not all(x == int(x) for x in c):
            e.append("%s: «caja» tiene que ser [x0,y0,x1,y1] en píxeles enteros con x0<x1 e y0<y1, y es %r" % (q, c))
        elif t and not (0 <= c[0] and c[2] <= t[0] and 0 <= c[1] and c[3] <= t[1]):
            e.append("%s: la caja %s se sale de la lámina (%d x %d)" % (q, c, t[0], t[1]))
        tipo = v.get("tipo")
        if tipo == "orto":
            for k in ("azimut", "elevacion"):
                if not _num(v.get(k)):
                    e.append("%s: una vista «orto» necesita «%s» (grados)" % (q, k))
            if not (_num(v.get("px_por_unidad")) and v["px_por_unidad"] > 0):
                e.append("%s: una vista «orto» necesita «px_por_unidad» mayor que 0" % q)
            if not _lista(v.get("ancla_px"), 2):
                e.append("%s: una vista «orto» necesita «ancla_px» [px,py]" % q)
            if not _lista(v.get("ancla_3d"), 3):
                e.append("%s: una vista «orto» necesita «ancla_3d» [x,y,z]" % q)
        elif tipo == "puntos":
            p = v.get("puntos")
            if not isinstance(p, dict) or len(p) < 6:
                e.append("%s: una vista «puntos» necesita «puntos» con 6 como mínimo (hay %d)"
                         % (q, len(p) if isinstance(p, dict) else 0))
            if isinstance(p, dict):
                for np_, val in p.items():
                    if not _lista(val, 5):
                        e.append("%s.puntos.%s: se esperaba [px,py,x,y,z], y es %r" % (q, np_, val))
        else:
            e.append("%s: «tipo» tiene que ser «orto» o «puntos», y es %r" % (q, tipo))
        if "pose" in v and not isinstance(v["pose"], str):
            e.append("%s: «pose» tiene que ser texto («accion», «accion@12» o una colección)" % q)
        if "tapar" in v and not (isinstance(v["tapar"], list) and all(_lista(x, 4) for x in v["tapar"])):
            e.append("%s: «tapar» tiene que ser una lista de cajas [[x0,y0,x1,y1], ...]" % q)
    j = d.get("juego", {})
    if not isinstance(j, dict):
        e.append("«juego» tiene que ser un objeto")
    else:
        for k in j:
            if k not in CLAVES_JUEGO:
                e.append("juego: clave desconocida «%s» (valen: %s)" % (k, ", ".join(CLAVES_JUEGO)))
    art = d.get("articulaciones", {})
    if not isinstance(art, dict):
        e.append("«articulaciones» tiene que ser un objeto")
    else:
        for n, v in art.items():
            if _lista(v, 3):
                continue
            if isinstance(v, dict) and v.get("vista") in vistas and _lista(v.get("px"), 2) \
                    and vistas[v["vista"]].get("tipo") == "orto" and any(_num(v.get(k)) for k in "xyz"):
                continue
            e.append("articulaciones.%s: [x,y,z] o {«vista» (orto), «px»: [px,py], «x», «y» o «z»}" % n)
    return e


# ------------------------------------------------------------------ cámara ortográfica
def ejes(azimut, elevacion):
    """(d, r, u): del objeto hacia la cámara, derecha de la imagen y arriba de la imagen. Grados."""
    a, e = math.radians(azimut), math.radians(elevacion)
    d = (math.sin(a) * math.cos(e), -math.cos(a) * math.cos(e), math.sin(e))
    r = (math.cos(a), math.sin(a), 0.0)
    u = (-math.sin(e) * math.sin(a), math.sin(e) * math.cos(a), math.cos(e))
    return d, r, u


def _punto(a, b):
    return sum(x * y for x, y in zip(a, b))


def a_px(vista, p):
    """Punto 3D -> (px, py) de la lámina en una vista orto."""
    _, r, u = ejes(vista["azimut"], vista["elevacion"])
    q = [p[i] - vista["ancla_3d"][i] for i in range(3)]
    s = vista["px_por_unidad"]
    return (vista["ancla_px"][0] + s * _punto(q, r), vista["ancla_px"][1] - s * _punto(q, u))


def a_3d(vista, px, py, x=None, y=None, z=None):
    """Píxel de la lámina en una vista orto -> (x, y, z), dando UNA coordenada: la que esa vista no ve
    (de frente, y; de lado, x; desde arriba, z)."""
    dadas = [(i, v) for i, v in enumerate((x, y, z)) if v is not None]
    if len(dadas) != 1:
        raise ErrorFicha("a_3d necesita exactamente una de x, y, z")
    i, v = dadas[0]
    d, r, u = ejes(vista["azimut"], vista["elevacion"])
    if abs(d[i]) < 1e-6:
        raise ErrorFicha("en esta vista (azimut %s, elevación %s) dar «%s» no sirve: da la coordenada de profundidad"
                         % (vista["azimut"], vista["elevacion"], "xyz"[i]))
    s = vista["px_por_unidad"]
    dr, du = (px - vista["ancla_px"][0]) / s, (vista["ancla_px"][1] - py) / s
    base = [vista["ancla_3d"][k] + r[k] * dr + u[k] * du for k in range(3)]
    t = (v - base[i]) / d[i]
    return tuple(base[k] + d[k] * t for k in range(3))
