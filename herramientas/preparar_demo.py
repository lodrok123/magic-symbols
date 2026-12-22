"""Prepara una build jugable de la demo (MS-76). El proceso entero está en docs/PROCESO_DEMO.md.

Uso (o con tools\\preparar_demo.cmd):
    python herramientas/preparar_demo.py               comprueba, exporta, prueba de humo e informe
    python herramientas/preparar_demo.py --comprobar   solo las comprobaciones previas (no exporta nada)
    python herramientas/preparar_demo.py --zip         además, deja un .zip para entregar
    python herramientas/preparar_demo.py --sin-humo    exporta sin abrir los niveles
    python herramientas/preparar_demo.py --ligera      build LIGERA (21/12/2026): exporta con una copia del preset que deja fuera lo que la ruta no usa (docs/RECORTE_DEMO_2026-12-21.md)
    python herramientas/preparar_demo.py --ligera --con-dudosas   además, las exclusiones dudosas (por defecto solo las firmes)
    python herramientas/preparar_demo.py --ligera --comprobar     dice cuánto se recorta y si algo usado cae en lo excluido, sin exportar
    python herramientas/preparar_demo.py --ligera --escribir-preset RUTA   escribe la copia del preset en RUTA (para mirarla; no exporta ni toca export_presets.cfg)

Sale en E:\\magic-symbols-builds\\MagicSymbols_demo_<AAAAMMDD>_<commit>\\ con:
    MagicSymbols.exe + MagicSymbols.pck, LEEME.txt, CREDITOS.txt, informe.txt y humo\\ (un registro por nivel).

Comprobaciones previas (si una es BLOQUEO no exporta; los AVISO se apuntan en el informe):
    · Godot 4.7.2 (GODOT_EXE, tools/godot_local.txt o tools/) y sus plantillas de exportación instaladas.
    · export_presets.cfg con el preset «Windows (demo)».
    · Los packs que no van en git están en esta máquina (sin ellos la build sale sin esas piezas).
    · Créditos presentes; lo que siga en «Licencia sin documentar» se lista para que Pablo lo decida.
    · Commit: cambios sin confirmar = AVISO (la build no se podría reproducir).
    · Espacio libre en el disco de las builds.
    · Que no queden archivos temporales PruebaMatDom*/MatDom* (los deja la matriz de dominio de puzles).
    · Con --ligera: que ningún archivo de docs/recorte_demo/usados.txt (lo que la ruta usa) caiga en un patrón de lo excluido. Si cae, BLOQUEO.
"""
import argparse
import contextlib
import datetime
import fnmatch
import os
import re
import shutil
import subprocess
import sys
import time

sys.stdout.reconfigure(encoding="utf-8")

REPO = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))


def buscar_godot():
    """22/12/2026: la misma búsqueda que herramientas/pruebas_ruta.py (godot()): GODOT_EXE, tools/godot_local.txt, tools/ del repo.
    Los .exe no van en git, así que una copia de trabajo (E:\\ms-playtest) no lo trae. Devuelve "" si no lo encuentra (lo dice comprobar())."""
    exe = os.environ.get("GODOT_EXE", "")
    if not (exe and os.path.exists(exe)):
        local = os.path.join(REPO, "tools", "godot_local.txt")
        exe = open(local, encoding="utf-8").readline().strip().strip('"') if os.path.exists(local) else ""
    if not (exe and os.path.exists(exe)):
        exe = os.path.join(REPO, "tools", "Godot_v4.7.2-stable_win64.exe")
    if not os.path.exists(exe):
        return ""
    consola = exe[:-4] + "_console.exe"          # el de consola escribe bien en un archivo
    return consola if exe.lower().endswith(".exe") and os.path.exists(consola) else exe


GODOT = buscar_godot()
# 22/12/2026: la prueba de humo abre los niveles con el .exe sin consola: el _console es un lanzador que arranca el otro, y al cerrarlo el juego podría
# quedarse abierto. El registro sale igual (--log-file).
GODOT_VENTANA = GODOT[:-12] + ".exe" if GODOT.lower().endswith("_console.exe") and os.path.exists(GODOT[:-12] + ".exe") else GODOT
VERSION_GODOT = "4.7.2.stable"
PRESET = "Windows (demo)"
BUILDS = os.path.join(os.path.dirname(REPO), "magic-symbols-builds")
PLANTILLAS = os.path.join(os.environ.get("APPDATA", ""), "Godot", "export_templates", VERSION_GODOT)
CREDITOS = os.path.join(REPO, "nucleo", "datos", "creditos.txt")
NIVELES_GD = os.path.join(REPO, "nucleo", "niveles.gd")
ESPACIO_MIN_GB = 40
# Build ligera (21/12/2026): lo que dice docs/RECORTE_DEMO_2026-12-21.md (lo escribe herramientas/recursos_ruta.py).
PRESET_LIGERA = "Windows (demo ligera)"
DATOS_RECORTE = os.path.join(REPO, "docs", "recorte_demo")
USADOS_TXT = os.path.join(DATOS_RECORTE, "usados.txt")
EXCLUSIONES_TXT = os.path.join(DATOS_RECORTE, "exclusiones.txt")

# Carpetas de packs que .gitignore deja fuera: se comprueba que en esta máquina tengan algo más que el LEEME.
PACKS_FUERA_DE_GIT = {
    "arte/lostcave": "tools\\preparar_lostcave.cmd",
    "arte/pure_nature": "arte/pure_nature/LEEME.md",
    "arte/stylescape": "arte/stylescape/LEEME.md",
    "arte/stylescape_hd": "arte/stylescape_hd/LEEME.md",
    "arte/fantasy_env": "arte/fantasy_env/LEEME.md",
    "arte/sh_assets": "arte/sh_assets/LEEME.md",
    "arte/vfx_curso": "arte/vfx_curso/LEEME.md",
}

# Prueba de humo: segundos que se deja abierto cada nivel y textos del registro que cuentan como fallo.
HUMO_SEGUNDOS = 40
PATRONES_FALLO = ("SCRIPT ERROR", "ERROR:", "Failed loading resource", "Cannot open file", "Parse Error")
# Estos no son un aviso: un script que no compila o que falta en el .pck rompe el juego (18/12: el menú no arrancaba y salía solo como aviso).
PATRONES_SCRIPT_ROTO = ("Parse Error", "Compile Error", "Failed to load script")
# 22/12/2026: la cueva (primer nivel) salía sin suelo ni piloto en la build y solo avisaba con push_warning: la prueba de humo no lo veía.
# Estos avisos son FALLO y cada nivel de EXITOS_POR_NIVEL tiene que imprimir sus líneas (cueva_suelo_lab.gd, piloto_cueva_v1.gd, pasadizo_natural.gd).
AVISOS_QUE_ROMPEN = ("SueloLab: faltan", "sin suelo del pack", "laboratorio de suelo no está listo", "el piloto no se monta", "no se pudo cargar la textura")
EXITOS_POR_NIVEL = {"Cueva_Terrafina": ("mallas de suelo tapadas", "PilotoCuevaV1:", "TERRA ruta")}
HUMO_SEGUNDOS_NIVEL = {"Cueva_Terrafina": 150}   # el piloto espera hasta 90 s antes de rendirse


class Informe:
    def __init__(self):
        self.lineas, self.bloqueos, self.avisos = [], 0, 0

    def ok(self, txt):
        self._p("BIEN    ", txt)

    def aviso(self, txt):
        self.avisos += 1
        self._p("AVISO   ", txt)

    def bloqueo(self, txt):
        self.bloqueos += 1
        self._p("BLOQUEO ", txt)

    def nota(self, txt):
        self._p("        ", txt)

    def _p(self, pre, txt):
        linea = pre + txt
        print(linea)
        self.lineas.append(linea)


def git(*args):
    r = subprocess.run(["git", "-C", REPO, *args], capture_output=True, text=True, encoding="utf-8")
    return r.stdout.strip()


def tam_carpeta(ruta):
    total = 0
    for r, _, fs in os.walk(ruta):
        for f in fs:
            try:
                total += os.path.getsize(os.path.join(r, f))
            except OSError:
                pass
    return total


def niveles_de_la_ruta():
    """[(nivel, escena)] en el orden de Niveles.RUTA_DEMO, leído de nucleo/niveles.gd."""
    txt = open(NIVELES_GD, encoding="utf-8").read()
    escenas = dict(re.findall(r'"(\w+)"\s*:\s*"(res://[^"]+\.tscn)"', txt))
    bloque = txt[txt.index("const RUTA_DEMO"):]
    bloque = bloque[:bloque.index("\n]")]
    orden = []
    for origen, destino in re.findall(r'\["(\w+)",\s*"[^"]*",\s*"(\w+)', bloque):
        for n in (origen, destino):
            if n not in orden:
                orden.append(n)
    return [(n, escenas.get(n, "")) for n in orden]


def archivos_matdom():
    """Rutas (relativas al repo) de archivos cuyo nombre empieza por PruebaMatDom o MatDom, fuera de las carpetas que el preset no exporta."""
    hallados = []
    for raiz, dirs, archivos in os.walk(REPO):
        if raiz == REPO:
            dirs[:] = [d for d in dirs if d not in CARPETAS_FUERA]
        for a in archivos:
            if a.startswith(("PruebaMatDom", "MatDom")):
                hallados.append(os.path.relpath(os.path.join(raiz, a), REPO).replace("\\", "/"))
    return sorted(hallados)


def comprobar(inf):
    inf.nota("--- Comprobaciones previas (%s)" % datetime.datetime.now().strftime("%d/%m/%Y %H:%M"))
    # Godot y plantillas
    if GODOT and os.path.isfile(GODOT):
        inf.ok("Godot: " + GODOT)
    else:
        inf.bloqueo("No encuentro Godot: pon su ruta en GODOT_EXE o en tools\\godot_local.txt (o el exe en tools\\)")
    plantilla = os.path.join(PLANTILLAS, "windows_release_x86_64.exe")
    if os.path.isfile(plantilla):
        inf.ok("Plantillas de exportación " + VERSION_GODOT)
    else:
        inf.bloqueo("Faltan las plantillas de exportación %s (%s). En el editor: Editor > Gestionar plantillas "
                    "de exportación > Descargar e instalar." % (VERSION_GODOT, PLANTILLAS))
    # Preset
    presets = os.path.join(REPO, "export_presets.cfg")
    if os.path.isfile(presets) and ('name="%s"' % PRESET) in open(presets, encoding="utf-8").read():
        inf.ok("Preset «%s» en export_presets.cfg" % PRESET)
    else:
        inf.bloqueo("export_presets.cfg no tiene el preset «%s»" % PRESET)
    # Packs fuera de git
    for carpeta, como in PACKS_FUERA_DE_GIT.items():
        ruta = os.path.join(REPO, carpeta)
        hay = [f for f in os.listdir(ruta) if not f.upper().startswith("LEEME")] if os.path.isdir(ruta) else []
        if hay:
            inf.ok("Pack %s (%.0f MB)" % (carpeta, tam_carpeta(ruta) / 1e6))
        else:
            inf.bloqueo("Pack %s vacío en esta máquina: prepararlo antes (%s)" % (carpeta, como))
    sn = [f for f in os.listdir(os.path.join(REPO, "audio")) if f.startswith("sn_")]
    if sn:
        inf.ok("Foley de Sonniss: %d archivos audio/sn_*" % len(sn))
    else:
        inf.bloqueo("No hay audio/sn_* (foley de Sonniss): ver audio/LICENCIAS.md")
    # Créditos y licencias
    if os.path.isfile(CREDITOS):
        txt = open(CREDITOS, encoding="utf-8").read()
        inf.ok("Créditos: nucleo/datos/creditos.txt")
        if "Leonardo Calvo" not in txt:
            inf.bloqueo("Los créditos no citan a Leonardo Calvo (CC BY 4.0, obligatorio)")
        m = re.search(r"^# Licencia sin documentar\s*$(.*?)(?=^# |\Z)", txt, re.M | re.S)
        if m:
            puntos = [l.strip(" ·-") for l in m.group(1).splitlines() if l.strip().startswith("·")]
            for p in puntos:
                inf.aviso("Licencia sin documentar (decide Pablo antes de repartir la build): " + p[:160])
    else:
        inf.bloqueo("Faltan los créditos (nucleo/datos/creditos.txt)")
    # 22/12/2026: mapas y escenas temporales de la matriz de dominio (herramientas/matriz_dominio_puzles.gd): no son del juego y no se reparten.
    matdom = archivos_matdom()
    if matdom:
        inf.bloqueo("Hay %d archivos PruebaMatDom*/MatDom* en la copia (no se exporta): %s" % (len(matdom), ", ".join(matdom[:5])))
    else:
        inf.ok("Sin archivos PruebaMatDom*/MatDom*")
    # Git
    commit = git("rev-parse", "--short", "HEAD") or "sincommit"
    cambios = [l for l in git("status", "--porcelain").splitlines() if l.strip()]
    rama = git("branch", "--show-current")
    if cambios:
        inf.aviso("%d archivos sin confirmar en %s: la build no se podrá reproducir desde el commit %s"
                  % (len(cambios), rama, commit))
    else:
        inf.ok("Copia de trabajo limpia: rama %s, commit %s" % (rama, commit))
    # Disco
    os.makedirs(BUILDS, exist_ok=True)
    libre = shutil.disk_usage(BUILDS).free / 1e9
    if libre < ESPACIO_MIN_GB:
        inf.bloqueo("Solo quedan %.0f GB libres en el disco de las builds (pide %d)" % (libre, ESPACIO_MIN_GB))
    else:
        inf.ok("Espacio libre: %.0f GB" % libre)
    # Ruta
    ruta = niveles_de_la_ruta()
    sin_escena = [n for n, e in ruta if not e]
    if sin_escena:
        inf.aviso("Niveles de la ruta sin escena conocida (no tendrán prueba de humo): " + ", ".join(sin_escena))
    inf.ok("Ruta de la demo: " + " → ".join(n for n, _ in ruta))
    return commit


def regex_de(patron):
    """Un patrón del filtro de exportación de Godot (`*` cubre también las barras, `?` un carácter, sin distinguir mayúsculas) como expresión regular."""
    return re.compile(fnmatch.translate(patron.replace("\\", "/")), re.I)


def leer_exclusiones(con_dudosas):
    """[(patrón, tipo, MB)] de docs/recorte_demo/exclusiones.txt: las firmes y, con `con_dudosas`, también las dudosas. None si el archivo no existe."""
    if not os.path.isfile(EXCLUSIONES_TXT):
        return None
    res = []
    for linea in open(EXCLUSIONES_TXT, encoding="utf-8"):
        if not linea.strip() or linea.startswith("#"):
            continue
        campos = linea.rstrip("\n").split("\t")
        if len(campos) >= 3 and (campos[1] == "firme" or (con_dudosas and campos[1] == "dudosa")):
            res.append((campos[0], campos[1], float(campos[2])))
    return res


def comprobar_recorte(inf, exclusiones):
    """Build ligera: se niega a exportar (BLOQUEO) si algo de lo que la ruta usa cae en lo que se va a excluir. Devuelve los patrones que valen para el filtro."""
    if exclusiones is None:
        inf.bloqueo("Falta %s: genera el recorte con `python herramientas/recursos_ruta.py` (docs/RECORTE_DEMO_2026-12-21.md)" % EXCLUSIONES_TXT)
        return []
    if not os.path.isfile(USADOS_TXT):
        inf.bloqueo("Falta %s (la lista de lo que la ruta usa): sin ella no se puede comprobar el recorte" % USADOS_TXT)
        return []
    # Un patrón con coma o comillas rompería la lista del filtro (se separa por comas): no se aplica y se avisa.
    validos = [e for e in exclusiones if "," not in e[0] and '"' not in e[0]]
    for e in exclusiones:
        if e not in validos:
            inf.aviso("Patrón no aplicable (lleva una coma o comillas), no se excluye: " + e[0])
    regs = [(p, regex_de(p)) for p, _, _ in validos]
    usados = [l.strip() for l in open(USADOS_TXT, encoding="utf-8") if l.strip()]
    choques = []
    for u in usados:
        for p, rx in regs:
            if rx.match(u):
                choques.append((u, p))
                break
    if choques:
        inf.bloqueo("%d archivos que la ruta usa caen en lo excluido (no se exporta la ligera). Los primeros: %s" % (
            len(choques), "; ".join("%s ← %s" % c for c in choques[:5])))
    else:
        inf.ok("Recorte: ninguno de los %d archivos que la ruta usa cae en los %d patrones excluidos" % (len(usados), len(regs)))
    firmes = sum(mb for _, t, mb in validos if t == "firme")
    dudosas = sum(mb for _, t, mb in validos if t == "dudosa")
    inf.nota("Se quitan unos %.2f GB de archivos importados (firmes %.2f GB, dudosas %.2f GB)" % ((firmes + dudosas) / 1000, firmes / 1000, dudosas / 1000))
    return [p for p, _, _ in validos]


def preset_ligero(texto, patrones):
    """El texto de export_presets.cfg con UNA COPIA del preset «Windows (demo)» al final, llamada «Windows (demo ligera)» y con `patrones` sumados a su exclude_filter. El preset normal queda como está."""
    secciones = re.split(r"(?m)^(?=\[)", texto)
    idx = None
    for s in secciones:
        m = re.match(r"\[preset\.(\d+)\]", s)
        if m and ('name="%s"' % PRESET) in s:
            idx = m.group(1)
    if idx is None:
        raise ValueError("export_presets.cfg no tiene el preset «%s»" % PRESET)
    nuevo = str(max(int(x) for x in re.findall(r"(?m)^\[preset\.(\d+)\]", texto)) + 1)
    copia = []
    for s in secciones:
        if re.match(r"\[preset\.%s\]" % idx, s):
            s = s.replace("[preset.%s]" % idx, "[preset.%s]" % nuevo, 1)
            s = s.replace('name="%s"' % PRESET, 'name="%s"' % PRESET_LIGERA, 1)
            s = re.sub(r'(?m)^exclude_filter="([^"]*)"', lambda m: 'exclude_filter="%s"' % ", ".join([m.group(1)] + list(patrones)), s, count=1)
            s = re.sub(r'(?m)^export_path="[^"]*"', 'export_path="../magic-symbols-builds/demo_ligera/MagicSymbols.exe"', s, count=1)
            copia.append(s.rstrip("\n") + "\n\n")
        elif re.match(r"\[preset\.%s\.options\]" % idx, s):
            copia.append(s.replace("[preset.%s.options]" % idx, "[preset.%s.options]" % nuevo, 1).rstrip("\n") + "\n")
    return texto.rstrip("\n") + "\n\n" + "".join(copia)


@contextlib.contextmanager
def preset_temporal(texto_nuevo):
    """Pone la copia del preset en export_presets.cfg SOLO mientras Godot exporta y deja el archivo exactamente como estaba (también si se corta)."""
    with open(os.path.join(REPO, "export_presets.cfg"), "rb") as f:
        original = f.read()
    ruta = os.path.join(REPO, "export_presets.cfg")
    try:
        with open(ruta, "w", encoding="utf-8", newline="\n") as f:
            f.write(texto_nuevo)
        yield
    finally:
        with open(ruta, "wb") as f:
            f.write(original)


def exportar(inf, destino, preset=PRESET):
    inf.nota("--- Exportación a " + destino)
    os.makedirs(destino, exist_ok=True)
    exe = os.path.join(destino, "MagicSymbols.exe")
    registro = os.path.join(destino, "exportacion.log")
    t0 = time.time()
    with open(registro, "w", encoding="utf-8", errors="replace") as log:
        r = subprocess.run([GODOT, "--headless", "--path", REPO, "--export-release", preset, exe],
                           stdout=log, stderr=subprocess.STDOUT)
    minutos = (time.time() - t0) / 60
    pck = os.path.join(destino, "MagicSymbols.pck")
    if r.returncode != 0 or not os.path.isfile(exe) or not os.path.isfile(pck):
        inf.bloqueo("La exportación falló (código %s, %.1f min): mira %s" % (r.returncode, minutos, registro))
        return None
    inf.ok("Exportada en %.1f min: .pck de %.2f GB" % (minutos, os.path.getsize(pck) / 1e9))
    errores = [l.strip() for l in open(registro, encoding="utf-8", errors="replace") if "ERROR" in l]
    if errores:
        inf.aviso("%d líneas ERROR al exportar (exportacion.log); la primera: %s" % (len(errores), errores[0][:160]))
    # 18/12/2026: la primera build salió rota porque otra sesión cambió fuego_toy.gd y creó los scripts que usa MIENTRAS se exportaba: el .pck se llevó el
    # fuego_toy nuevo sin sus scripts y el menú no compilaba. Si algo del juego cambió durante la exportación, la build no vale: hay que repetirla.
    cambiados = cambiados_desde(t0)
    if cambiados:
        inf.bloqueo("%d archivos del juego cambiaron DURANTE la exportación (otra sesión trabajando): la build puede salir rota. Repite cuando nadie toque el repo. "
                    "Primeros: %s" % (len(cambiados), ", ".join(cambiados[:5])))
    return exe


# Lo que cuenta como «del juego» para ver si cambió durante la exportación (las carpetas que el preset excluye no cuentan).
EXT_JUEGO = (".gd", ".tscn", ".tres", ".gdshader", ".res", ".scn", ".txt", ".json", ".glb", ".png", ".ogg", ".wav")
CARPETAS_FUERA = {".git", ".godot", "output", "Resultados", "respaldos", "videos", "docs", "referencias", "pipeline", "pipeline_output",
                  "tools", "export_templates", "_a_eliminar", "_to_delete", "playtest_logs"}


def cambiados_desde(t0):
    """Archivos del juego modificados después de `t0` (epoch), relativos al repo."""
    fuera = []
    for raiz, dirs, archivos in os.walk(REPO):
        if raiz == REPO:
            dirs[:] = [d for d in dirs if d not in CARPETAS_FUERA]
        for a in archivos:
            if a.startswith("PruebaCatComp"):
                continue                         # escenas temporales de las pruebas de otras sesiones; el preset no las exporta
            if a.endswith(EXT_JUEGO):
                p = os.path.join(raiz, a)
                try:
                    if os.path.getmtime(p) > t0:
                        fuera.append(os.path.relpath(p, REPO).replace("\\", "/"))
                except OSError:
                    pass
    return sorted(fuera)


def humo(inf, exe, destino):
    """Abre el menú y cada nivel de la ruta en la build exportada y busca errores en su registro."""
    inf.nota("--- Prueba de humo (%d s por escena; solo dice si carga sin errores, no si se juega bien)" % HUMO_SEGUNDOS)
    carpeta = os.path.join(destino, "humo")
    os.makedirs(carpeta, exist_ok=True)
    # 22/12/2026: perfil aparte y vacío, como el de quien prueba: los niveles autoguardan y con el perfil de siempre pisarían las partidas de Pablo.
    perfil = os.path.join(carpeta, "perfil")
    shutil.rmtree(perfil, ignore_errors=True)
    os.makedirs(perfil)
    entorno = dict(os.environ, APPDATA=perfil)
    escenas = [("menu", "")] + [(n, e) for n, e in niveles_de_la_ruta() if e]
    pck = os.path.join(destino, "MagicSymbols.pck")
    for nombre, escena in escenas:
        log = os.path.join(carpeta, nombre + ".log")
        if escena:
            # 18/12/2026: el .exe release NO deja abrir una escena por la línea de comandos («compiled without support for path overrides»). Los niveles se
            # abren con el Godot del repo cargando el MISMO .pck exportado (`--main-pack`); el menú, con el .exe de verdad. Desde la carpeta de la build, para
            # que no coja el project.godot del repo.
            args = [GODOT_VENTANA, "--main-pack", pck, "--log-file", log, "--windowed", "--resolution", "1280x720", escena]
        else:
            args = [exe, "--log-file", log, "--windowed", "--resolution", "1280x720"]
        if os.path.isfile(log):
            os.remove(log)                       # el de una pasada anterior daría por buenas sus líneas
        # 22/12/2026: un nivel con líneas de éxito exigidas se deja abierto hasta que salgan todas (o hasta su tope), y nunca menos que los demás.
        exigidas = EXITOS_POR_NIVEL.get(nombre, ())
        tope = HUMO_SEGUNDOS_NIVEL.get(nombre, HUMO_SEGUNDOS)
        p = subprocess.Popen(args, cwd=destino, env=entorno, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
        cerrado_solo = False
        t0 = time.time()
        while True:
            try:
                p.wait(timeout=2)
                cerrado_solo = True
                break
            except subprocess.TimeoutExpired:
                pass
            abierto = time.time() - t0
            if abierto < HUMO_SEGUNDOS:
                continue
            vistas = leer_registro(log)
            if abierto > tope or all(any(x in l for l in vistas) for x in exigidas):
                break
        if not cerrado_solo:
            p.kill()
            p.wait()
        lineas = leer_registro(log)
        fallos = [l for l in lineas if any(x in l for x in PATRONES_FALLO)]
        de_script = [l for l in lineas if any(x in l for x in PATRONES_SCRIPT_ROTO)]
        malos_nivel = [l for l in lineas if any(x in l for x in AVISOS_QUE_ROMPEN)]
        faltan = [x for x in exigidas if not any(x in l for l in lineas)]
        otros_avisos = [l for l in lineas if "WARNING" in l and l not in malos_nivel]
        if not lineas:
            (inf.bloqueo if exigidas else inf.aviso)("%s: no dejó registro" % nombre)
        elif cerrado_solo and p.returncode != 0:
            inf.bloqueo("%s: se cerró sola con código %s (humo/%s.log)" % (nombre, p.returncode, nombre))
        elif de_script:
            inf.bloqueo("%s: scripts que no compilan o no están en el .pck (%d líneas en humo/%s.log); la primera: %s"
                        % (nombre, len(de_script), nombre, de_script[0][:140]))
        elif malos_nivel:
            inf.bloqueo("%s: el nivel avisa de que no se monta (humo/%s.log): %s" % (nombre, nombre, malos_nivel[0][:160]))
        elif faltan:
            inf.bloqueo("%s: faltan en el registro las líneas de éxito %s tras %d s (humo/%s.log)" % (
                nombre, ", ".join("«%s»" % x for x in faltan), tope, nombre))
        elif fallos:
            inf.aviso("%s: %d errores en humo/%s.log; el primero: %s" % (nombre, len(fallos), nombre, fallos[0][:140]))
        else:
            inf.ok("%s: abre sin errores%s" % (nombre, (" y monta (%s)" % ", ".join(exigidas)) if exigidas else ""))
        if otros_avisos:
            inf.aviso("%s: %d líneas WARNING en humo/%s.log; la primera: %s" % (nombre, len(otros_avisos), nombre, otros_avisos[0].strip()[:140]))


def leer_registro(ruta):
    """Líneas del registro de Godot (puede estar abierto aún por el juego); [] si no existe o no se puede leer."""
    try:
        return open(ruta, encoding="utf-8", errors="replace").read().splitlines() if os.path.isfile(ruta) else []
    except OSError:
        return []


# 22/12/2026: el LEEME es para quien prueba, no para nosotros: sin nombres internos de niveles ni el recorrido (eso va en informe.txt).
LEEME = """MAGIC SYMBOLS · DEMO (versión 0.1, {fecha}, {commit})

Para abrirlo
  1. Descomprime TODO el .zip en una carpeta (no lo abras desde dentro del zip).
     MagicSymbols.exe y MagicSymbols.pck tienen que quedar juntos.
  2. Abre MagicSymbols.exe. No hace falta instalar nada.
  3. Windows puede avisar con «Windows protegió su PC», porque el programa no está firmado.
     Pulsa «Más información» y luego «Ejecutar de todas formas».

Controles (teclado y ratón; todavía sin mando)
  Moverse: WASD o flechas · Correr: Mayús · Saltar: Espacio · Voltereta: Ctrl
  Golpe: F · Guardia: C (mantener) o clic derecho · Interactuar: E
  Hechizos: mantén 1, 2 o 3 (la página del libro), apunta con el ratón y suelta · Libro: T o H
  Mochila: I · Equipo: B · Misiones: J · Mapa: M · Pausa y ajustes: Esc
  La lista completa está en «Controles», en el menú de pausa (Esc). Ahí se pueden cambiar las teclas.

Tus partidas nos ayudan
  El juego guarda un registro de cada partida. Al acabar, devuelve las carpetas «playtest_logs» y
  «logs» que están en:
    %APPDATA%\\Godot\\app_userdata\\Magic_Symbols
  Para abrirla, ejecuta abrir_registros.cmd (viene con el juego) o pega esa ruta en la barra del
  Explorador de archivos. Comprímelas y envíalas junto con tus notas. Si grabas la pantalla, mejor aún.
  La partida se guarda sola; para empezar de cero, elige «Nueva partida» en el menú.

Marcar un momento
  Si algo te falla, te confunde o te encanta, apunta la hora y qué ha pasado: con la hora encontramos
  ese punto en el registro. Si puedes, pulsa también F12: sale un panel con datos de la partida que nos
  ayuda si grabas la pantalla o haces una captura. Otra vez F12 lo cierra.

Créditos y licencias: CREDITOS.txt
"""

ABRIR_REGISTROS_CMD = """@echo off
rem Abre la carpeta donde el juego guarda sus registros y partidas.
set "CARPETA=%APPDATA%\\Godot\\app_userdata\\Magic_Symbols"
if not exist "%CARPETA%" (
  echo Todavia no hay registros: juega primero una partida y vuelve a ejecutar esto.
  pause
  exit /b
)
explorer "%CARPETA%"
"""


def empaquetar(inf, destino, commit, con_zip):
    fecha = datetime.date.today().strftime("%d/%m/%Y")
    with open(os.path.join(destino, "LEEME.txt"), "w", encoding="utf-8") as f:
        f.write(LEEME.format(fecha=fecha, commit=commit))
    with open(os.path.join(destino, "abrir_registros.cmd"), "w", encoding="ascii", newline="\r\n") as f:
        f.write(ABRIR_REGISTROS_CMD)
    shutil.copyfile(CREDITOS, os.path.join(destino, "CREDITOS.txt"))
    if con_zip and inf.bloqueos:
        inf.nota("--- No se comprime: hay %d bloqueos (una build con bloqueos no se entrega)" % inf.bloqueos)
    elif con_zip:
        inf.nota("--- Comprimiendo (puede tardar)")
        base = destino.rstrip("\\/")
        excluir = {"humo", "exportacion.log", "informe.txt"}
        tmp = base + "_entrega"
        if os.path.isdir(tmp):
            shutil.rmtree(tmp)
        os.makedirs(tmp)
        for f in os.listdir(destino):
            if f not in excluir:
                shutil.copy2(os.path.join(destino, f), tmp)
        z = shutil.make_archive(base, "zip", tmp)
        shutil.rmtree(tmp)
        inf.ok("Para entregar: %s (%.2f GB)" % (z, os.path.getsize(z) / 1e9))


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--comprobar", action="store_true", help="solo las comprobaciones previas")
    ap.add_argument("--zip", action="store_true", help="dejar un .zip para entregar")
    ap.add_argument("--sin-humo", action="store_true", help="no abrir los niveles tras exportar")
    ap.add_argument("--ligera", action="store_true", help="build ligera: copia del preset con lo que la ruta no usa excluido (docs/RECORTE_DEMO_2026-12-21.md)")
    ap.add_argument("--con-dudosas", action="store_true", help="con --ligera, excluye también lo dudoso (por defecto solo lo firme)")
    ap.add_argument("--escribir-preset", metavar="RUTA", help="con --ligera, escribe el export_presets.cfg con la copia en RUTA y sale (no exporta ni toca el del repo)")
    a = ap.parse_args()

    inf = Informe()
    commit = comprobar(inf)
    patrones = []
    bloqueos_recorte = 0
    if a.ligera:
        inf.nota("--- Build ligera (%s)" % ("firmes y dudosas" if a.con_dudosas else "solo exclusiones firmes"))
        antes = inf.bloqueos
        patrones = comprobar_recorte(inf, leer_exclusiones(a.con_dudosas))
        bloqueos_recorte = inf.bloqueos - antes
    nombre = "MagicSymbols_demo%s_%s_%s" % ("_ligera" if a.ligera else "", datetime.date.today().strftime("%Y%m%d"), commit)
    destino = os.path.join(BUILDS, nombre)
    if a.escribir_preset:
        if not a.ligera:
            inf.bloqueo("--escribir-preset solo vale con --ligera")
        elif not bloqueos_recorte:
            texto = preset_ligero(open(os.path.join(REPO, "export_presets.cfg"), encoding="utf-8").read(), patrones)
            with open(a.escribir_preset, "w", encoding="utf-8", newline="\n") as f:
                f.write(texto)
            inf.ok("Copia del preset escrita en %s (%d patrones sumados al exclude_filter)" % (a.escribir_preset, len(patrones)))
        return 1 if (bloqueos_recorte or not a.ligera) else 0
    if a.comprobar:
        inf.nota("--- Resultado: %d bloqueos, %d avisos (no se ha exportado)" % (inf.bloqueos, inf.avisos))
        return 1 if inf.bloqueos else 0
    if inf.bloqueos:
        inf.nota("--- No se exporta: hay %d bloqueos" % inf.bloqueos)
        return 1
    if a.ligera:
        with preset_temporal(preset_ligero(open(os.path.join(REPO, "export_presets.cfg"), encoding="utf-8").read(), patrones)):
            exe = exportar(inf, destino, PRESET_LIGERA)
    else:
        exe = exportar(inf, destino)
    if exe:
        if not a.sin_humo:
            humo(inf, exe, destino)
        empaquetar(inf, destino, commit, a.zip)
    inf.nota("--- Resultado: %d bloqueos, %d avisos" % (inf.bloqueos, inf.avisos))
    if os.path.isdir(destino):
        with open(os.path.join(destino, "informe.txt"), "w", encoding="utf-8") as f:
            f.write("\n".join(inf.lineas) + "\n")
        print("Informe: " + os.path.join(destino, "informe.txt"))
    return 1 if inf.bloqueos else 0


if __name__ == "__main__":
    sys.exit(main())
