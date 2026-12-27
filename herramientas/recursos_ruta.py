"""21/12/2026 · QUÉ USA DE VERDAD LA RUTA (bloque 5, build ligera). Junta tres fuentes y dice qué carpetas del proyecto se pueden dejar fuera de la build.

  1. Dependencias estáticas de las escenas de la ruta, el menú y los autoloads (`ResourceLoader.get_dependencies`, recursivo).      [herramientas/recursos_ruta.gd -- cierre]
  2. Lo que queda cargado al montar cada nivel de verdad y lanzar cada hechizo de la ruta (`ResourceLoader.has_cached`).           [herramientas/recursos_ruta.gd -- nivel <N>]
  3. Rutas `res://` escritas en los .gd alcanzables y carpetas que se cargan componiendo el nombre (`"res://…/" + nombre`, `% nombre`). [el mismo cierre]
     Una carpeta cargada por nombre se da por usada pieza a pieza si el nombre de la pieza sale en los mapas de la ruta o en las tablas/scripts alcanzables.

  python herramientas/recursos_ruta.py                  lanza Godot (cierre + un nivel por proceso), calcula pesos y escribe el informe
  python herramientas/recursos_ruta.py --reutilizar     no lanza Godot: usa los JSON que ya hay en output/recorte/
  python herramientas/recursos_ruta.py --turno T.py     lanza Godot por ese envoltorio (turno.py <nombre> <tope> -- <args>), de uno en uno

Salida:
  docs/RECORTE_DEMO_2026-12-21.md            el informe (tabla por carpeta, qué se excluye, tamaño previsto, lo dudoso)
  docs/recorte_demo/usados.txt               lo que la ruta usa (ruta relativa por línea): lo lee `preparar_demo.py --ligera` para negarse a exportar si algo cae en lo excluido
  docs/recorte_demo/exclusiones.txt          patrón<TAB>firme|dudosa<TAB>MB<TAB>motivo: lo que `preparar_demo.py --ligera` añade al filtro de exclusión
El peso de un archivo es el de su versión IMPORTADA (.godot/imported, lo que entra en el .pck), no el del original. Ante la duda, no se excluye.
No exporta nada ni toca ningún archivo del proyecto salvo esas tres salidas y output/recorte/.
"""
import argparse
import datetime
import fnmatch
import json
import os
import re
import subprocess
import sys
import time

sys.stdout.reconfigure(encoding="utf-8", errors="replace")
RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
SALIDA = os.path.join(RAIZ, "output", "recorte")
DOCS_DATOS = os.path.join(RAIZ, "docs", "recorte_demo")
INFORME = os.path.join(RAIZ, "docs", "RECORTE_DEMO_2026-12-21.md")
PRESETS = os.path.join(RAIZ, "export_presets.cfg")
PCK_MEDIDO_GB = 4.98                 # el .pck de la exportación del 18/12 (docs/PROCESO_DEMO.md): sirve para escalar el peso calculado
UMBRAL_TABLA_MB = 1.0                 # el informe solo lista los patrones dudosos de más de esto (todos están en exclusiones.txt)
UMBRAL_SUELTO_MB = 0.25             # un archivo suelto en una carpeta mixta solo entra como patrón propio si pesa más que esto
TOPE_NIVEL_S = 1500
TOPE_CIERRE_S = 900
EXT_RECURSO_SIN_IMPORT = {".tscn", ".scn", ".tres", ".res", ".gd", ".gdshader", ".gdshaderinc", ".material", ".anim", ".mesh", ".shape", ".theme", ".tex", ".cfg"}
# Imágenes comprimidas que el preset no exporta (texture_format/etc2_astc=false): no pesan en el .pck.
FORMATOS_FUERA = (".etc2.", ".astc.")
# Lo que entra en la demo por decisión aunque ningún nivel de la ruta lo monte todavía: no se propone excluirlo.
CONSERVAR = ("arte/modelos/vibora/", "arte/bosque03/cb_cesto")         # 26/12, Pablo: la víbora es un enemigo de Gondemunde · 27/12: los cestos de Las terrazas secas


# ---------------------------------------------------------------------------------------------------------------------
#  La tabla de la ruta y el preset
# ---------------------------------------------------------------------------------------------------------------------

def niveles_de_la_tabla() -> list:
    if __package__:
        from .ruta_validacion import destinos
    else:
        from ruta_validacion import destinos
    return [n for n, _ in destinos()]


def leer_preset(nombre: str = "Windows (demo)") -> dict:
    """include_filter y exclude_filter del preset (listas de patrones)."""
    texto = open(PRESETS, encoding="utf-8").read()
    for bloque in re.split(r"\n(?=\[preset\.\d+\]\n)", texto):
        if 'name="%s"' % nombre in bloque:
            def lista(clave):
                m = re.search(r'^%s="([^"]*)"' % clave, bloque, re.M)
                return [p.strip() for p in (m.group(1) if m else "").split(",") if p.strip()]
            return {"include": lista("include_filter"), "exclude": lista("exclude_filter")}
    sys.exit("export_presets.cfg no tiene el preset «%s»" % nombre)


def regex_de(patron: str):
    """El patrón de Godot (`*` cubre también las barras, `?` un carácter, sin distinguir mayúsculas) como expresión regular."""
    return re.compile(fnmatch.translate(patron.replace("\\", "/")), re.I)


def coincide(rel: str, patrones: list) -> bool:
    return any(p.match(rel) for p in patrones)


# ---------------------------------------------------------------------------------------------------------------------
#  Lo que se exporta hoy y lo que pesa
# ---------------------------------------------------------------------------------------------------------------------

def peso_importado(abs_path: str) -> int:
    """Bytes que el archivo mete en el .pck: los `dest_files` de su `.import` (sin el .md5 ni las texturas que el preset no exporta), o 0 si no tiene."""
    try:
        txt = open(abs_path + ".import", encoding="utf-8", errors="replace").read()
    except OSError:
        return -1
    m = re.search(r"^dest_files=\[(.*?)\]", txt, re.M)
    if not m:
        return 0
    total = 0
    for d in re.findall(r'"res://([^"]+)"', m.group(1)):
        if d.endswith(".md5") or any(f in d for f in FORMATOS_FUERA):
            continue
        try:
            total += os.path.getsize(os.path.join(RAIZ, d))
        except OSError:
            pass
    return total


def exportados(preset: dict) -> dict:
    """{ruta relativa: bytes} de todo lo que el preset exporta hoy."""
    excluye = [regex_de(p) for p in preset["exclude"]]
    incluye = [regex_de(p) for p in preset["include"]]
    res = {}
    for raiz, dirs, archivos in os.walk(RAIZ):
        dirs[:] = [d for d in dirs if not d.startswith(".")]
        if ".gdignore" in archivos:
            dirs[:] = []
            continue
        for a in archivos:
            if a.startswith(".") or a.endswith((".import", ".uid", ".md5")):
                continue
            ap = os.path.join(raiz, a)
            rel = os.path.relpath(ap, RAIZ).replace("\\", "/")
            if coincide(rel, excluye):
                continue
            p = peso_importado(ap)
            if p >= 0:
                res[rel] = p
            elif os.path.splitext(a)[1].lower() in EXT_RECURSO_SIN_IMPORT or coincide(rel, incluye):
                res[rel] = os.path.getsize(ap)
    return res


# ---------------------------------------------------------------------------------------------------------------------
#  Godot
# ---------------------------------------------------------------------------------------------------------------------

def lanzar_godot(nombre: str, tope: int, args: list, turno: str) -> str:
    """Lanza `recursos_ruta.gd` con `args`. Devuelve el registro (texto)."""
    base = ["--fixed-fps", "30", "--script", "res://herramientas/recursos_ruta.gd", "--"] + args
    t0 = time.time()
    if turno:
        r = subprocess.run([sys.executable, turno, nombre, str(tope + 120), "--"] + base, capture_output=True, text=True, encoding="utf-8", errors="replace")
        log = os.path.join(os.path.dirname(turno), "logs", nombre + ".log")
        print("    %s: %s" % (nombre, [l for l in r.stdout.splitlines() if l.startswith("salida")][:1]))
        return open(log, encoding="utf-8", errors="replace").read() if os.path.exists(log) else r.stdout
    from pruebas_ruta import godot
    log = os.path.join(SALIDA, nombre + ".log")
    with open(log, "wb") as f:
        p = subprocess.Popen([godot(), "--headless", "--path", RAIZ] + base, stdout=f, stderr=subprocess.STDOUT, cwd=RAIZ)
        try:
            p.wait(tope + 120)
        except subprocess.TimeoutExpired:
            subprocess.run(["taskkill", "/T", "/F", "/PID", str(p.pid)], capture_output=True)
            print("    %s: CORTADO POR TIEMPO" % nombre)
    print("    %s: %.0f s" % (nombre, time.time() - t0))
    return open(log, encoding="utf-8", errors="replace").read()


def fase_godot(niveles: list, turno: str) -> None:
    os.makedirs(SALIDA, exist_ok=True)
    print("... cierre estático (fuentes 1 y 3)")
    lanzar_godot("recorte_cierre", TOPE_CIERRE_S, ["cierre"], turno)
    for n in niveles:
        print("... nivel %s (fuente 2)" % n)
        lanzar_godot("recorte_nivel_" + n, TOPE_NIVEL_S, ["nivel", n], turno)


def leer_json(nombre: str):
    ruta = os.path.join(SALIDA, nombre)
    if not os.path.exists(ruta):
        return None
    return json.load(open(ruta, encoding="utf-8"))


# ---------------------------------------------------------------------------------------------------------------------
#  Clasificar
# ---------------------------------------------------------------------------------------------------------------------

def sin_res(p: str) -> str:
    return p[6:] if p.startswith("res://") else p


def fichas_de_nombres(scripts: list, niveles: list) -> set:
    """Las palabras que nombran piezas en los mapas de la ruta, en las tablas de datos y en los textos de los scripts alcanzables."""
    palabras = set()
    rx = re.compile(r"[A-Za-z0-9_]{3,}")
    for n in niveles:
        ruta = os.path.join(RAIZ, "mundo", "datos_nivel", "mapas", n + ".txt")
        if os.path.exists(ruta):
            palabras.update(w.lower() for w in rx.findall(open(ruta, encoding="utf-8", errors="replace").read()))
    comillas = re.compile(r'"([A-Za-z0-9_\-./]{3,})"')
    for s in scripts:
        ruta = os.path.join(RAIZ, sin_res(s))
        if os.path.exists(ruta):
            for t in comillas.findall(open(ruta, encoding="utf-8", errors="replace").read()):
                palabras.add(t.lower())
                palabras.add(os.path.splitext(os.path.basename(t))[0].lower())
    datos = os.path.join(RAIZ, "nucleo", "datos")
    for r, _, fs in os.walk(datos):
        for f in fs:
            if f.endswith((".tsv", ".json", ".txt", ".csv")):
                palabras.update(w.lower() for w in rx.findall(open(os.path.join(r, f), encoding="utf-8", errors="replace").read()))
    return palabras


def clasificar(pesos: dict, usados: set, compuestas: list, palabras: set) -> dict:
    """ruta → 'usado' | 'por_nombre' | 'firme' | 'dudosa'. Firme: nada la nombra ni la carga. Dudosa: alguna carpeta se carga por nombre y ninguna evidencia nombra esta pieza."""
    patrones = []
    for c in compuestas:
        dir_rel = sin_res(c["dir"])
        patrones.append((dir_rel, c["prefijo"].lower(), c["sufijo"].lower()))
    res = {}
    for rel in pesos:
        if rel in usados:
            res[rel] = "usado"
            continue
        if rel.startswith(CONSERVAR):
            res[rel] = "por_nombre"
            continue
        nombre = rel.lower()
        base = os.path.splitext(os.path.basename(rel))[0].lower()
        casa = False
        evidencia = False
        for dir_rel, pre, suf in patrones:
            if dir_rel and not nombre.startswith(dir_rel.lower()):
                continue
            resto = nombre[len(dir_rel):]
            ult = resto.rsplit("/", 1)[-1]
            if pre and not ult.startswith(pre):
                continue
            if suf and not resto.endswith(suf):
                continue
            casa = True
            nucleo = ult[:-len(suf)] if suf and ult.endswith(suf) else os.path.splitext(ult)[0]
            if pre and nucleo.startswith(pre):
                nucleo = nucleo[len(pre):]
            if nucleo in palabras or base in palabras:
                evidencia = True
                break
        if evidencia:
            res[rel] = "por_nombre"
        elif casa:
            res[rel] = "dudosa"
        else:
            res[rel] = "firme"
    return res


# ---------------------------------------------------------------------------------------------------------------------
#  Exclusiones: carpetas enteras y piezas sueltas
# ---------------------------------------------------------------------------------------------------------------------

def nombra(rel: str) -> set:
    """Las rutas del proyecto que un recurso lleva escritas dentro (escenas, materiales, mallas) o en su `.import` (materiales externos de un .glb)."""
    res = set()
    rutas = [rel + ".import"]
    if os.path.splitext(rel)[1].lower() in EXT_RECURSO_SIN_IMPORT - {".gd"}:
        rutas.append(rel)
    for r in rutas:
        try:
            datos = open(os.path.join(RAIZ, r), "rb").read()
        except OSError:
            continue
        for d in re.findall(rb'res://([^"\x00\r\n]+)', datos):
            d = d.decode("utf-8", "replace")
            if not d.startswith(".godot/"):
                res.add(d)
    return res


def seguir_dependencias(pesos: dict, clase: dict) -> int:
    """25/12/2026: lo que necesita una pieza usada también se usa. Las piezas dadas por usadas POR SU NOMBRE no pasan por el cierre de Godot: la primera build
    ligera salió con las antorchas y las cajas dentro pero sin sus materiales ni sus mallas. Cambia `clase` y devuelve cuántos archivos ha recuperado."""
    cola = [r for r in pesos if clase[r] in ("usado", "por_nombre")]
    n = 0
    while cola:
        for d in nombra(cola.pop()):
            if clase.get(d) in ("firme", "dudosa"):
                clase[d] = "por_nombre"
                cola.append(d)
                n += 1
    return n


def proponer(pesos: dict, clase: dict) -> list:
    """[(patrón, 'firme'|'dudosa', bytes, motivo)]. Una carpeta entera si todo lo que exporta es firme/dudoso; si no, sus archivos sueltos pesados."""
    arbol = {}
    for rel in pesos:
        partes = rel.split("/")
        for i in range(len(partes)):
            d = "/".join(partes[:i])
            arbol.setdefault(d, []).append(rel)
    def sobra(rel):
        return clase[rel] in ("firme", "dudosa")
    def tipo(archivos):
        return "dudosa" if any(clase[a] == "dudosa" for a in archivos) else "firme"
    propuestas = []
    cubiertos = set()
    for d in sorted((x for x in arbol if x), key=lambda x: x.count("/")):
        if d in cubiertos or any(d.startswith(c + "/") for c in cubiertos):
            continue
        archivos = arbol[d]
        if all(sobra(a) for a in archivos) and sum(pesos[a] for a in archivos) > 0:
            propuestas.append((d + "/*", tipo(archivos), sum(pesos[a] for a in archivos), "carpeta entera sin nada usado"))
            cubiertos.add(d)
    for rel, p in pesos.items():
        if any(rel.startswith(c + "/") for c in cubiertos) or not sobra(rel) or p < UMBRAL_SUELTO_MB * 1e6:
            continue
        propuestas.append((rel, clase[rel], p, "archivo suelto en una carpeta con cosas usadas"))
    return propuestas


def mb(b) -> str:
    return "%.1f" % (b / 1e6)


def informe(pesos, clase, propuestas, usados_cierre, usados_nivel, compuestas, faltan, niveles, hechizos, sin_nivel) -> str:
    total = sum(pesos.values())
    usado = sum(p for r, p in pesos.items() if clase[r] in ("usado", "por_nombre"))
    firmes = sum(p for pat, t, p, _ in propuestas if t == "firme")
    dudosas = sum(p for pat, t, p, _ in propuestas if t == "dudosa")
    escala = PCK_MEDIDO_GB * 1e9 / total if total else 1.0
    def previsto(quitar):
        return (total - quitar) * escala / 1e9
    carpetas = {}
    for rel, p in pesos.items():
        partes = rel.split("/")
        for prof in (1, 2, 3):
            if len(partes) > prof:
                k = "/".join(partes[:prof])
                c = carpetas.setdefault(k, [0, 0, 0, 0])
                c[0] += p
                if clase[rel] in ("usado", "por_nombre"):
                    c[1] += p
    excl_por_carpeta = {}
    for pat, t, p, _ in propuestas:
        base = pat[:-2] if pat.endswith("/*") else pat
        partes = base.split("/")
        for prof in (1, 2, 3):
            if len(partes) >= prof:
                c = carpetas.setdefault("/".join(partes[:prof]), [0, 0, 0, 0])
                c[2 if t == "firme" else 3] += p
    sal = []
    A = sal.append
    A("# Recorte de la build de la demo (21/12/2026)\n")
    A("Qué usa de verdad la ruta y qué se puede dejar fuera de la build. Lo genera `python herramientas/recursos_ruta.py` (no exporta nada). "
      "El peso que cuenta es el del archivo **importado** (`.godot/imported`, lo que entra en el `.pck`), no el del original. Ante la duda, no se excluye.\n")
    A("## Resumen\n")
    A("- Niveles de la ruta (de `Niveles.RUTA_DEMO`): %s." % ", ".join(niveles))
    if sin_nivel:
        A("- **Sin fuente 2** (no se pudo montar, no hay `cargados_<N>.json`): %s." % ", ".join(sin_nivel))
    A("- Hoy el preset exporta %d archivos con peso, **%.2f GB** importados (el `.pck` medido el 18/12 fue de %.2f GB; los tamaños previstos se escalan a esa medida)." % (
        len([1 for p in pesos.values() if p > 0]), total / 1e9, PCK_MEDIDO_GB))
    A("- Usado por la ruta: **%.2f GB** (%d%%)." % (usado / 1e9, round(100 * usado / total) if total else 0))
    A("- Se propone excluir con seguridad (firme): **%.2f GB**. Tamaño previsto: **%.2f GB**." % (firmes / 1e9, previsto(firmes)))
    A("- Exclusiones dudosas (no se aplican salvo `--con-dudosas`): **%.2f GB** más. Tamaño previsto con todas: **%.2f GB**." % (dudosas / 1e9, previsto(firmes + dudosas)))
    A("- **La build ligera no se ha exportado ni probado.** El tamaño previsto es una cuenta, no una medida.\n")
    A("## Cómo se ha decidido\n")
    A("Un archivo se da por **usado** si lo nombra alguna de las tres fuentes:\n")
    A("1. Dependencias estáticas (`ResourceLoader.get_dependencies`, recursivo) desde las escenas de la ruta, el menú y los autoloads: %d recursos (con las rutas escritas en los scripts y las clases que nombran: %d en total)." % (
        len([1 for o in usados_cierre.values() if o in ("semilla", "estatica")]), len(usados_cierre)))
    A("2. Lo que queda cargado al montar cada nivel y lanzar los hechizos de la ruta (`ResourceLoader.has_cached`): %d recursos distintos entre todos los niveles." % len(usados_nivel))
    A("3. Rutas `res://` escritas en los `.gd` alcanzables y carpetas que se cargan componiendo el nombre (%d patrones). Una pieza de una carpeta cargada por nombre cuenta como usada si su nombre sale en los mapas "
      "de la ruta, en las tablas de datos o en los textos de los scripts alcanzables («por nombre»); si no, es **dudosa**.\n" % len(compuestas))
    A("- **firme**: ninguna fuente la nombra y ninguna carga por nombre puede llegar a ella.")
    A("- **dudosa**: una carga por nombre podría llegar a ella y nada la nombra. Es el caso de las piezas que el juego saca por un dado o una tabla de bioma que la ruta no pisa; no se excluye por defecto.\n")
    A("## Tabla por carpeta (MB importados)\n")
    A("| Carpeta | Exportado | Usado | Sobra | Se excluye (firme) | Dudosa |")
    A("|---|---:|---:|---:|---:|---:|")
    for k in sorted(carpetas, key=lambda k: (k.split("/")[0], k.count("/"), -carpetas[k][0])):
        c = carpetas[k]
        prof = k.count("/")
        if c[0] < (0.5e6 if prof == 0 else 20e6 if prof == 1 else 100e6):
            continue
        A("| %s%s | %s | %s | %s | %s | %s |" % ("&nbsp;&nbsp;" * prof, k, mb(c[0]), mb(c[1]), mb(c[0] - c[1]), mb(c[2]), mb(c[3])))
    A("\n(Se listan las carpetas de primer nivel con más de 0,5 MB, las de segundo con más de 20 MB y las de tercero con más de 100 MB.)\n")
    A("## Qué se propone excluir\n")
    A("Los patrones están en `docs/recorte_demo/exclusiones.txt` y `preparar_demo.py --ligera` los suma al `exclude_filter` de una COPIA del preset (el normal no se toca). "
      "Antes de exportar comprueba que ningún archivo de `docs/recorte_demo/usados.txt` caiga en un patrón.\n")
    A("### Firmes\n")
    A("| Patrón | MB | Por qué |")
    A("|---|---:|---|")
    for pat, t, p, m in sorted(propuestas, key=lambda x: -x[2]):
        if t == "firme":
            A("| `%s` | %s | %s |" % (pat, mb(p), m))
    A("\n### Dudosas (no se aplican por defecto)\n")
    A("| Patrón | MB | Por qué es dudosa |")
    A("|---|---:|---|")
    omitidas = 0
    for pat, t, p, m in sorted(propuestas, key=lambda x: -x[2]):
        if t == "dudosa":
            if p < UMBRAL_TABLA_MB * 1e6:
                omitidas += 1
                continue
            A("| `%s` | %s | %s; una carga por nombre podría llegar a ella y ningún mapa de la ruta, tabla o script alcanzable la nombra |" % (pat, mb(p), m))
    if omitidas:
        A("\n(%d patrones dudosos de menos de %.0f MB no se listan aquí; están en `docs/recorte_demo/exclusiones.txt`.)" % (omitidas, UMBRAL_TABLA_MB))
    A("\n## Cargas por nombre que no se pueden resolver (revisar a mano)\n")
    A("Carpetas anchas (de un solo nivel o la raíz): no se puede saber qué piezas piden. Ningún archivo se da por firme-excluible por culpa de ellas más allá de lo que sus nombres evidencian.\n")
    for c in compuestas:
        if c["ancha"]:
            A("- `%s%s…%s` en %s" % (c["dir"], c["prefijo"], c["sufijo"], ", ".join("`%s`" % s for s in c["scripts"][:3])))
    A("\n## Carpetas cargadas por nombre\n")
    A("| Carpeta | Nombre | Quién la carga |")
    A("|---|---|---|")
    for c in sorted(compuestas, key=lambda c: c["dir"]):
        if not c["ancha"]:
            A("| `%s` | `%s…%s` | %s |" % (c["dir"], c["prefijo"], c["sufijo"], ", ".join("`%s`" % os.path.basename(s) for s in c["scripts"][:3])))
    if hechizos:
        A("\n## Hechizos lanzados al montar cada nivel\n")
        for n, (sal_ok, no_ok) in hechizos.items():
            A("- %s: salieron %d; no salieron: %s" % (n, sal_ok, ", ".join(no_ok) if no_ok else "ninguno"))
    if faltan:
        A("\n## Rutas escritas en los scripts que no existen (código muerto o carpetas fuera de git)\n")
        A("%d rutas; las 15 primeras: %s" % (len(faltan), ", ".join("`%s`" % k for k in list(faltan)[:15])))
    A("\n## Qué no cubre esto\n")
    A("- Es una cuenta sobre archivos de `res://`; no sabe de variantes aleatorias que la ruta pida en otras partidas. Por eso lo que depende de una carga por nombre sin evidencia se marca dudoso.")
    A("- Los niveles se montan y se lanzan los hechizos, pero no se juegan: una pieza que solo aparece al resolver un puzle o al vencer a un jefe puede no estar entre las cargadas. La fuente 1 y la 3 la cubren si está en una escena o en un script alcanzable.")
    A("- Los packs que no van en git (Lost Cave, Pure Nature, Stylescape…) se pesan tal como están en esta máquina.")
    A("- **La build ligera no se ha exportado ni probado.** Hay que exportarla (`tools\\preparar_demo.cmd --ligera`), pasar la prueba de humo y jugar la ruta antes de fiarse del recorte.")
    return "\n".join(sal) + "\n"


def main() -> int:
    ap = argparse.ArgumentParser(description="Qué usa de verdad la ruta de la demo (recorte de la build).")
    ap.add_argument("--reutilizar", action="store_true", help="no lanza Godot: usa los JSON de output/recorte/")
    ap.add_argument("--turno", default="", help="ruta de un turno.py que lanza Godot de uno en uno")
    ap.add_argument("--niveles", nargs="*", help="solo estos niveles para la fuente 2")
    a = ap.parse_args()
    niveles = niveles_de_la_tabla()
    montables = a.niveles or niveles
    if not a.reutilizar:
        fase_godot(montables, a.turno)
    cierre = leer_json("cierre.json")
    if cierre is None:
        print("No hay output/recorte/cierre.json: falta lanzar Godot (quita --reutilizar).")
        return 1
    usados_cierre = cierre["usados"]
    cargados = set()
    hechizos = {}
    sin_nivel = []
    for n in niveles:
        d = leer_json("cargados_%s.json" % n)
        if d is None:
            sin_nivel.append(n)
            continue
        cargados.update(d["cargados"])
        hechizos[n] = (d.get("hechizos_salieron", 0), d.get("hechizos_no_salieron", []))
    usados = {sin_res(p) for p in usados_cierre} | {sin_res(p) for p in cargados}
    # Una pasada parcial no debe eliminar dependencias de una visita anterior.
    previo = os.path.join(DOCS_DATOS, "usados.txt")
    if sin_nivel and os.path.isfile(previo):
        with open(previo, encoding="utf-8") as f:
            usados.update(line.strip() for line in f if line.strip())
        print("Inventario conservador. Niveles sin medición dinámica:", ", ".join(sin_nivel))
    preset = leer_preset()
    pesos = exportados(preset)
    palabras = fichas_de_nombres(cierre.get("scripts", []), niveles)
    # Un `"res://"` suelto (p. ej. `nombre.begins_with("res://")`) no carga nada: dejarlo daría por dudoso todo el proyecto.
    cierre["compuestas"] = [c for c in cierre["compuestas"] if not (c["dir"] == "res://" and not c["prefijo"] and not c["sufijo"])]
    clase = clasificar(pesos, usados, cierre["compuestas"], palabras)
    print("Recuperados por ser dependencia de una pieza usada: %d archivos" % seguir_dependencias(pesos, clase))
    propuestas = proponer(pesos, clase)
    os.makedirs(DOCS_DATOS, exist_ok=True)
    with open(os.path.join(DOCS_DATOS, "usados.txt"), "w", encoding="utf-8", newline="\n") as f:
        f.write("\n".join(sorted(r for r in pesos if clase[r] in ("usado", "por_nombre")) + sorted(usados - set(pesos))) + "\n")
    with open(os.path.join(DOCS_DATOS, "exclusiones.txt"), "w", encoding="utf-8", newline="\n") as f:
        f.write("# patrón<TAB>firme|dudosa<TAB>MB<TAB>motivo. Lo genera herramientas/recursos_ruta.py (%s). Lo lee preparar_demo.py --ligera.\n" % datetime.date.today())
        for pat, t, p, m in sorted(propuestas, key=lambda x: (x[1], -x[2])):
            f.write("%s\t%s\t%s\t%s\n" % (pat, t, mb(p), m))
    texto = informe(pesos, clase, propuestas, usados_cierre, cargados, cierre["compuestas"], cierre.get("faltan", {}), niveles, hechizos, sin_nivel)
    open(INFORME, "w", encoding="utf-8", newline="\n").write(texto)
    total = sum(pesos.values())
    firmes = sum(p for _, t, p, _ in propuestas if t == "firme")
    dudosas = sum(p for _, t, p, _ in propuestas if t == "dudosa")
    print("Exportado hoy %.2f GB · usado %.2f GB · excluir firme %.2f GB, dudosa %.2f GB" % (
        total / 1e9, sum(p for r, p in pesos.items() if clase[r] in ("usado", "por_nombre")) / 1e9, firmes / 1e9, dudosas / 1e9))
    print("Informe: %s" % os.path.relpath(INFORME, RAIZ))
    return 0


if __name__ == "__main__":
    sys.exit(main())
