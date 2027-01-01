#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""Pasa a herramientas/base_prueba.gd las pruebas que repiten el molde viejo (su propio `_fallos` y su propio `_ok`).

  python -X utf8 tools/sanear_pruebas.py                  # convierte herramientas/prueba_*.gd y escenario_*.gd
  python -X utf8 tools/sanear_pruebas.py --simular        # dice lo que haría, sin tocar nada
  python -X utf8 tools/sanear_pruebas.py --comprobar      # no escribe; sale con 1 si queda alguna convertible (tras fusionar)
  python -X utf8 tools/sanear_pruebas.py --diff a.gd b.gd # antes/después de esos archivos, sin escribir
  python -X utf8 tools/sanear_pruebas.py a.gd b.gd        # solo esos archivos

Se puede ejecutar las veces que haga falta: lo ya convertido no se vuelve a tocar.

Qué hace con cada prueba que cumple las condiciones:
  - `extends SceneTree` -> `extends "res://herramientas/base_prueba.gd"`;
  - fuera `var _fallos: int = 0` y el `func _ok` (con sus `##`), y también `_avisos`/`_aviso` si son los del padre;
  - el par `print("FALLOS: %d" % _fallos)` + `quit(1 if _fallos > 0 else 0)` pasa a `_cerrar_prueba()` solo si no hay ninguna
    comprobación por fuera de `_ok` (ni en el archivo ni en las pruebas que heredan de él).
Conserva el BOM y los finales de línea. No toca herramientas/escenario_base.gd (va a mano).
"""
import difflib
import glob
import os
import re
import sys

RAIZ = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
BOM = b"\xef\xbb\xbf"
PADRE = "res://herramientas/base_prueba.gd"
INTACTOS = ("herramientas/escenario_base.gd", "herramientas/base_prueba.gd")
SIN_MIRAR = (".git", ".godot", "respaldos", "arte", "output")

FIRMA_OK = 'func _ok(nombre: String, bien: bool, info: String = "") -> void:'
VARIANTES_OK = (
    [FIRMA_OK,
     '\tprint(("OK    " if bien else "FALLO ") + nombre + "  " + info)',
     '\tif not bien:',
     '\t\t_fallos += 1'],
    [FIRMA_OK,
     '\tif not bien:',
     '\t\t_fallos += 1',
     '\tprint(("OK    " if bien else "FALLO ") + nombre + ("  " + info if info != "" else ""))'],
    [FIRMA_OK,
     '\tif not bien: _fallos += 1',
     '\tprint(("OK    " if bien else "FALLO ") + nombre + ("  " + info if info != "" else ""))'],
)
AVISO_PADRE = [
    'func _aviso(nombre: String, info: String = "") -> void:',
    '\t_avisos += 1',
    '\tprint("AVISO " + nombre + "  " + info)',
]
CIERRE_PRINT = 'print("FALLOS: %d" % _fallos)'
CIERRE_QUIT = 'quit(1 if _fallos > 0 else 0)'

DECLARA = re.compile(r"^(?:@\w+(?:\([^)]*\))?\s+)*(?:static\s+)?(var|const|func|signal|class)\s+(\w+)")
VAR_FALLOS = re.compile(r"^var _fallos: int = 0[ \t]*(#.*)?$")
VAR_AVISOS = re.compile(r"^var _avisos: int = 0[ \t]*(#.*)?$")
RESERVADOS = ("_dichos", "_avisos", "_aviso", "_cerrar_prueba", "_soltar_precargas", "_se_salta", "_saltar_prueba")


# ---------------------------------------------------------------- leer GDScript sin Godot

def solo_codigo(lineas):
    """Cada línea sin comentarios y con las cadenas vaciadas (atiende a las de tres comillas que ocupan varias líneas)."""
    res = []
    abierta = None   # comilla que sigue abierta
    for l in lineas:
        l = l.rstrip("\r\n")
        fuera = []
        i = 0
        while i < len(l):
            c = l[i]
            if abierta:
                if c == "\\":
                    i += 2
                    continue
                if l.startswith(abierta, i):
                    i += len(abierta)
                    fuera.append('"')
                    abierta = None
                    continue
                i += 1
                continue
            if c == "#":
                break
            if c in "\"'":
                abierta = c * 3 if l.startswith(c * 3, i) else c
                i += len(abierta)
                fuera.append('"')
                continue
            fuera.append(c)
            i += 1
        res.append("".join(fuera).rstrip())
    return res


def fin_de_bloque(lineas, codigo, i):
    """Índice de la última línea sangrada del bloque que abre lineas[i] (la propia i si no tiene cuerpo)."""
    fin = i
    j = i + 1
    while j < len(lineas):
        texto = lineas[j].rstrip()
        if texto and texto[0] not in " \t" and codigo[j]:
            break
        if texto and texto[0] in " \t":
            fin = j
        j += 1
    return fin


def declaraciones(codigo):
    """[(índice, clase, nombre)] de lo declarado a nivel de archivo."""
    res = []
    for i, c in enumerate(codigo):
        m = DECLARA.match(c)
        if m:
            res.append((i, m.group(1), m.group(2)))
    return res


def usa(codigo, nombre, quitadas=()):
    patron = re.compile(r"\b%s\b" % nombre)
    return [i for i, c in enumerate(codigo) if i not in quitadas and patron.search(c)]


class Guion:
    def __init__(self, ruta):
        self.ruta = ruta
        self.rel = os.path.relpath(ruta, RAIZ).replace("\\", "/")
        with open(ruta, "rb") as f:
            crudo = f.read()
        self.bom = crudo.startswith(BOM)
        texto = crudo[len(BOM):] if self.bom else crudo
        self.texto = texto.decode("utf-8")
        self.lineas = re.findall(r"[^\n]*\n|[^\n]+$", self.texto)
        self.codigo = solo_codigo(self.lineas)

    def extiende(self):
        """Ruta relativa al repo del guion del que hereda, "SceneTree"/nombre de clase, o ""."""
        for i, c in enumerate(self.codigo):
            if c.startswith("extends "):
                m = re.match(r'^extends\s+"([^"]+)"', self.lineas[i])
                if not m:
                    return c.split()[1]
                p = m.group(1)
                if p.startswith("res://"):
                    return p[len("res://"):]
                return os.path.normpath(os.path.join(os.path.dirname(self.rel), p)).replace("\\", "/")
        return ""

    def primera_de_codigo(self):
        for i, c in enumerate(self.codigo):
            if c:
                return i
        return None


def todos_los_guiones():
    res = {}
    for carpeta, subcarpetas, archivos in os.walk(RAIZ):
        subcarpetas[:] = [s for s in subcarpetas if s not in SIN_MIRAR]
        for a in archivos:
            if a.endswith(".gd"):
                try:
                    g = Guion(os.path.join(carpeta, a))
                except UnicodeDecodeError:
                    continue
                res[g.rel] = g
    return res


def herederas(repo):
    """rel del padre -> lista de hijas directas."""
    hijas = {}
    for g in repo.values():
        hijas.setdefault(g.extiende(), []).append(g.rel)
    return hijas


def descendencia(rel, hijas):
    vistos, cola = [], [rel]
    while cola:
        for h in sorted(hijas.get(cola.pop(), [])):
            if h not in vistos:
                vistos.append(h)
                cola.append(h)
    return vistos


def choca_con_el_padre(g):
    """Declaraciones de una heredera que romperían al colgar su antepasado de base_prueba.gd."""
    return sorted({n for _, _, n in declaraciones(g.codigo) if n in RESERVADOS})


def motivo_sin_cerrar(g):
    """Por qué una heredera obliga a dejar el cierre como está (o None)."""
    nombres = {n for _, _, n in declaraciones(g.codigo)}
    if "_ok" in nombres:
        return "tiene su propio _ok (no contaría _dichos)"
    if usa(g.codigo, "_fallos"):
        return "toca _fallos a mano"
    if nombres & {"_initialize", "_init", "_process"} and not usa(g.codigo, "_ok"):
        return "arranca por su cuenta y no llama a _ok"
    return None


def cabecera_pide_fps(lineas):
    """Lo mismo que mira tools/resumen_prueba.ps1 para añadir --fixed-fps 30."""
    sigue = True
    cab = []
    for n, l in enumerate(lineas[:40]):
        if sigue and not re.match(r"^\s*(#|extends\b|class_name\b|@tool\b|$)", l.rstrip("\r\n")):
            sigue = False
        if sigue:
            cab.append(l)
    return "--fixed-fps 30" in "".join(cab)


# ---------------------------------------------------------------- convertir

class Resultado:
    def __init__(self):
        self.motivos = []        # por qué NO se convierte
        self.nuevo = None        # texto nuevo si se convierte
        self.quitadas = 0        # líneas de menos
        self.cerrar = 0          # pares sustituidos por _cerrar_prueba()
        self.sin_cerrar = None   # por qué se deja el cierre
        self.notas = []


def analizar(g, hijas, repo):
    """None si no es candidata (no es `extends SceneTree` o no tiene `_ok`)."""
    p = g.primera_de_codigo()
    if p is None or g.lineas[p].rstrip() != "extends SceneTree":
        return None
    lineas, codigo = g.lineas, g.codigo
    limpias = [l.rstrip() for l in lineas]
    decl = declaraciones(codigo)
    oks = [i for i, k, n in decl if k == "func" and n == "_ok"]
    if not oks:
        return None
    r = Resultado()

    # b) el contador
    contadores = [i for i, k, n in decl if k == "var" and n == "_fallos"]
    if len(contadores) != 1 or not VAR_FALLOS.match(limpias[contadores[0]]):
        if not contadores:
            r.motivos.append("no declara _fallos (cuenta con otro nombre)")
        else:
            r.motivos.append("_fallos no está declarado como `var _fallos: int = 0`")

    # c) el _ok
    fin_ok = None
    if len(oks) != 1:
        r.motivos.append("tiene más de un func _ok")
    else:
        fin_ok = fin_de_bloque(lineas, codigo, oks[0])
        bloque = limpias[oks[0]:fin_ok + 1]
        if bloque not in VARIANTES_OK:
            r.motivos.append("su _ok tiene la misma firma pero otro cuerpo" if bloque[0] == FIRMA_OK
                             else "su _ok tiene otra firma")

    # d) nombres del padre
    mios = [(i, k, n) for i, k, n in decl if n in RESERVADOS]
    avisos_iguales = []
    if mios:
        nombres = sorted((k, n) for _, k, n in mios)
        if nombres == [("func", "_aviso"), ("var", "_avisos")]:
            iv = [i for i, k, n in mios if k == "var"][0]
            ia = [i for i, k, n in mios if k == "func"][0]
            fa = fin_de_bloque(lineas, codigo, ia)
            if VAR_AVISOS.match(limpias[iv]) and limpias[ia:fa + 1] == AVISO_PADRE:
                avisos_iguales = [(iv, iv), (ia, fa)]
        if not avisos_iguales:
            r.motivos.append("declara por su cuenta %s" % ", ".join(sorted({n for _, _, n in mios})))

    # e) clases internas y funciones static
    for i, c in enumerate(codigo):
        if re.match(r"^(class|static\s+func)\b", c):
            dentro = codigo[i:fin_de_bloque(lineas, codigo, i) + 1]
            if usa(dentro, "_fallos") or usa(dentro, "_ok"):
                r.motivos.append("una clase interna o función static usa _fallos/_ok")
                break

    # herederas: no pueden volver a declarar lo que ahora trae el padre
    desc = descendencia(g.rel, hijas)
    for h in desc:
        choques = choca_con_el_padre(repo[h])
        if choques:
            r.motivos.append("una heredera declara %s (%s)" % (", ".join(choques), os.path.basename(h)))
    if r.motivos:
        return r

    # --- qué se quita ---
    def doc_encima(i):
        """Primera línea de los `##` pegados encima de i; si tocan la línea del extends son la doc del archivo y se quedan."""
        j = i
        while j > 0 and lineas[j - 1].startswith("##"):
            j -= 1
        if j == 0 or j - 1 == p:
            return i
        return j

    tramos = [(contadores[0], contadores[0]), (doc_encima(oks[0]), fin_ok)]
    tramos += [(doc_encima(a) if a != b else a, b) for a, b in avisos_iguales]
    quitadas = set()
    for a, b in tramos:
        quitadas.update(range(a, b + 1))
    # (si el bloque de `##` toca el extends es la doc del archivo, no la del contador)
    if lineas[contadores[0] - 1].startswith("##") and doc_encima(contadores[0]) != contadores[0]:
        r.notas.append("queda un ## que documentaba a `var _fallos`")

    # --- el cierre ---
    pares = []
    for i in range(len(lineas) - 1):
        if codigo[i] and limpias[i].strip() == CIERRE_PRINT and limpias[i + 1].strip() == CIERRE_QUIT:
            sangria = limpias[i][:len(limpias[i]) - len(limpias[i].lstrip())]
            if sangria and limpias[i + 1] == sangria + CIERRE_QUIT:
                pares.append((i, sangria))
    en_pares = {j for i, _ in pares for j in (i, i + 1)}
    otros = usa(codigo, "_fallos", quitadas | en_pares)
    llamadas = usa(codigo, "_ok", quitadas)
    if not pares:
        r.sin_cerrar = "no tiene el par print/quit seguido"
    elif otros:
        r.sin_cerrar = "usa _fallos en otros sitios"
    elif not llamadas:
        r.sin_cerrar = "define _ok y no lo llama"
    elif any("SALTADA" in l for i, _ in pares for l in lineas[max(0, i - 4):i]):
        r.sin_cerrar = "el cierre sigue a un SALTADA (no comprueba nada a propósito)"
    else:
        for h in desc:
            m = motivo_sin_cerrar(repo[h])
            if m:
                r.sin_cerrar = "la heredera %s %s" % (os.path.basename(h), m)
                break
    cambios = {}
    if r.sin_cerrar is None:
        r.cerrar = len(pares)
        for i, sangria in pares:
            fin = lineas[i + 1][len(lineas[i + 1].rstrip("\r\n")):]
            cambios[i] = sangria + "_cerrar_prueba()" + fin
            quitadas.add(i + 1)

    # --- montar ---
    fin_p = lineas[p][len(lineas[p].rstrip("\r\n")):]
    cambios[p] = 'extends "%s"%s' % (PADRE, fin_p)
    salida = []
    hueco = False
    for i, l in enumerate(lineas):
        if i in quitadas:
            hueco = True
            continue
        l = cambios.get(i, l)
        if hueco:
            if not l.strip():
                if len(salida) >= 2 and not salida[-1].strip() and not salida[-2].strip():
                    continue
            else:
                hueco = False
        salida.append(l)
    if hueco:
        while salida and not salida[-1].strip():
            salida.pop()
    r.nuevo = "".join(salida)
    r.quitadas = len(lineas) - len(salida)
    if cabecera_pide_fps(salida) != cabecera_pide_fps(lineas):
        r.notas.append("cambia si la batería le pone --fixed-fps 30 (cabecera)")
    if len(pares) > 1:
        r.notas.append("tiene %d cierres" % len(pares))
    if desc:
        r.notas.append("padre de %d: %s" % (len(desc), ", ".join(os.path.basename(h)[:-3] for h in desc)))
    return r


def avisos_de_herederas(repo, hijas):
    """Lo ya convertido: herederas nuevas (de otra rama) que chocan con el padre o dejan mal su `_cerrar_prueba()`."""
    res = []
    base = PADRE[len("res://"):]
    for h in descendencia(base, hijas):
        choques = choca_con_el_padre(repo[h])
        if choques:
            res.append("%s declara %s, que ya trae el padre" % (h, ", ".join(choques)))
        antepasado = repo.get(repo[h].extiende())
        while antepasado is not None and antepasado.rel != base:
            if usa(antepasado.codigo, "_cerrar_prueba"):
                m = motivo_sin_cerrar(repo[h])
                if m:
                    res.append("%s %s y %s cierra con _cerrar_prueba()" % (h, m, antepasado.rel))
                break
            antepasado = repo.get(antepasado.extiende())
    return res


def main(argv):
    opciones = {a for a in argv if a.startswith("--")}
    desconocidas = opciones - {"--simular", "--comprobar", "--diff"}
    if desconocidas:
        print(__doc__)
        print("Opción desconocida: " + ", ".join(sorted(desconocidas)))
        return 2
    pedidos = [a for a in argv if not a.startswith("--")]
    escribir = not opciones
    if pedidos:
        rutas = [os.path.abspath(a) if os.path.isfile(a) else os.path.join(RAIZ, "herramientas", os.path.basename(a))
                 for a in pedidos]
    else:
        rutas = sorted(glob.glob(os.path.join(RAIZ, "herramientas", "prueba_*.gd")) +
                       glob.glob(os.path.join(RAIZ, "herramientas", "escenario_*.gd")))
    repo = todos_los_guiones()
    hijas = herederas(repo)

    convertidas, rechazadas = [], []
    for ruta in rutas:
        if not os.path.isfile(ruta):
            print("No existe: " + ruta)
            return 2
        g = Guion(ruta)
        if g.rel in INTACTOS:
            continue
        r = analizar(g, hijas, repo)
        if r is None:
            if "--diff" in opciones:
                print("%s: no es candidata (no es `extends SceneTree` con su _ok)" % g.rel)
            continue
        if r.nuevo is None:
            rechazadas.append((g, r))
            if "--diff" in opciones:
                print("%s: NO se convierte: %s" % (g.rel, "; ".join(r.motivos)))
            continue
        convertidas.append((g, r))
        if "--diff" in opciones:
            sys.stdout.writelines(difflib.unified_diff(
                [l.rstrip("\r\n") + "\n" for l in g.lineas],
                [l.rstrip("\r\n") + "\n" for l in re.findall(r"[^\n]*\n|[^\n]+$", r.nuevo)],
                g.rel, g.rel + " (convertida)", n=3))

    if escribir and convertidas:
        if not os.path.isfile(os.path.join(RAIZ, PADRE[len("res://"):])):
            print("Falta %s: cópialo antes de convertir (no se ha escrito nada)." % PADRE)
            return 2
        for g, r in convertidas:
            with open(g.ruta, "wb") as f:
                f.write((BOM if g.bom else b"") + r.nuevo.encode("utf-8"))

    verbo = "Convertidas" if escribir else "Se convertirían"
    con_cerrar = sum(1 for _, r in convertidas if r.cerrar)
    print("%s: %d  (con _cerrar_prueba(): %d). Líneas de menos: %d." %
          (verbo, len(convertidas), con_cerrar, sum(r.quitadas for _, r in convertidas)))

    sin = {}
    for g, r in convertidas:
        if not r.cerrar:
            sin.setdefault(re.sub(r"^la heredera \S+ ", "una heredera ", r.sin_cerrar), []).append(g.rel)
    for motivo, lista in sorted(sin.items(), key=lambda x: -len(x[1])):
        print("\nSin _cerrar_prueba() porque %s (%d):" % (motivo, len(lista)))
        for x in lista:
            print("    " + x)

    notas = [(g, n) for g, r in convertidas for n in r.notas]
    if notas:
        print("\nPara mirar:")
        for g, n in notas:
            print("    %s: %s" % (g.rel, n))

    por_motivo = {}
    for g, r in rechazadas:
        por_motivo.setdefault(" + ".join(r.motivos), []).append(g.rel)
    print("\nCon _ok y NO se convierten: %d" % len(rechazadas))
    for motivo, lista in sorted(por_motivo.items(), key=lambda x: -len(x[1])):
        print("\n  %s (%d):" % (motivo, len(lista)))
        for x in lista:
            print("    " + x)

    peligros = avisos_de_herederas(repo, hijas)
    if peligros:
        print("\nATENCIÓN, herederas de pruebas ya convertidas:")
        for x in peligros:
            print("    " + x)

    if "--comprobar" in opciones and (convertidas or peligros):
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
