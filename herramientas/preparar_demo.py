"""Prepara una build jugable de la demo (MS-76). El proceso entero está en docs/PROCESO_DEMO.md.

Uso (o con tools\\preparar_demo.cmd):
    python herramientas/preparar_demo.py               comprueba, exporta, prueba de humo e informe
    python herramientas/preparar_demo.py --comprobar   solo las comprobaciones previas (no exporta nada)
    python herramientas/preparar_demo.py --zip         además, deja un .zip para entregar
    python herramientas/preparar_demo.py --sin-humo    exporta sin abrir los niveles

Sale en E:\\magic-symbols-builds\\MagicSymbols_demo_<AAAAMMDD>_<commit>\\ con:
    MagicSymbols.exe + MagicSymbols.pck, LEEME.txt, CREDITOS.txt, informe.txt y humo\\ (un registro por nivel).

Comprobaciones previas (si una es BLOQUEO no exporta; los AVISO se apuntan en el informe):
    · Godot 4.7.2 del repo y sus plantillas de exportación instaladas.
    · export_presets.cfg con el preset «Windows (demo)».
    · Los packs que no van en git están en esta máquina (sin ellos la build sale sin esas piezas).
    · Créditos presentes; lo que siga en «Licencia sin documentar» se lista para que Pablo lo decida.
    · Commit: cambios sin confirmar = AVISO (la build no se podría reproducir).
    · Espacio libre en el disco de las builds.
"""
import argparse
import datetime
import os
import re
import shutil
import subprocess
import sys
import time

sys.stdout.reconfigure(encoding="utf-8")

REPO = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
GODOT = os.path.join(REPO, "tools", "Godot_v4.7.2-stable_win64.exe")
VERSION_GODOT = "4.7.2.stable"
PRESET = "Windows (demo)"
BUILDS = os.path.join(os.path.dirname(REPO), "magic-symbols-builds")
PLANTILLAS = os.path.join(os.environ.get("APPDATA", ""), "Godot", "export_templates", VERSION_GODOT)
CREDITOS = os.path.join(REPO, "nucleo", "datos", "creditos.txt")
NIVELES_GD = os.path.join(REPO, "nucleo", "niveles.gd")
ESPACIO_MIN_GB = 40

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


def comprobar(inf):
    inf.nota("--- Comprobaciones previas (%s)" % datetime.datetime.now().strftime("%d/%m/%Y %H:%M"))
    # Godot y plantillas
    if os.path.isfile(GODOT):
        inf.ok("Godot del repo: " + GODOT)
    else:
        inf.bloqueo("Falta " + GODOT)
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


def exportar(inf, destino):
    inf.nota("--- Exportación a " + destino)
    os.makedirs(destino, exist_ok=True)
    exe = os.path.join(destino, "MagicSymbols.exe")
    registro = os.path.join(destino, "exportacion.log")
    t0 = time.time()
    with open(registro, "w", encoding="utf-8", errors="replace") as log:
        r = subprocess.run([GODOT, "--headless", "--path", REPO, "--export-release", PRESET, exe],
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
    escenas = [("menu", "")] + [(n, e) for n, e in niveles_de_la_ruta() if e]
    pck = os.path.join(destino, "MagicSymbols.pck")
    for nombre, escena in escenas:
        log = os.path.join(carpeta, nombre + ".log")
        if escena:
            # 18/12/2026: el .exe release NO deja abrir una escena por la línea de comandos («compiled without support for path overrides»). Los niveles se
            # abren con el Godot del repo cargando el MISMO .pck exportado (`--main-pack`); el menú, con el .exe de verdad. Desde la carpeta de la build, para
            # que no coja el project.godot del repo.
            args = [GODOT, "--main-pack", pck, "--log-file", log, "--windowed", "--resolution", "1280x720", escena]
        else:
            args = [exe, "--log-file", log, "--windowed", "--resolution", "1280x720"]
        p = subprocess.Popen(args, cwd=destino, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
        try:
            p.wait(timeout=HUMO_SEGUNDOS)
            cerrado_solo = True
        except subprocess.TimeoutExpired:
            p.kill()
            p.wait()
            cerrado_solo = False
        lineas = open(log, encoding="utf-8", errors="replace").read().splitlines() if os.path.isfile(log) else []
        fallos = [l for l in lineas if any(x in l for x in PATRONES_FALLO)]
        de_script = [l for l in lineas if any(x in l for x in PATRONES_SCRIPT_ROTO)]
        if not lineas:
            inf.aviso("%s: no dejó registro" % nombre)
        elif cerrado_solo and p.returncode != 0:
            inf.bloqueo("%s: se cerró sola con código %s (humo/%s.log)" % (nombre, p.returncode, nombre))
        elif de_script:
            inf.bloqueo("%s: scripts que no compilan o no están en el .pck (%d líneas en humo/%s.log); la primera: %s"
                        % (nombre, len(de_script), nombre, de_script[0][:140]))
        elif fallos:
            inf.aviso("%s: %d errores en humo/%s.log; el primero: %s" % (nombre, len(fallos), nombre, fallos[0][:140]))
        else:
            inf.ok("%s: abre sin errores" % nombre)


LEEME = """MAGIC SYMBOLS · DEMO ({fecha}, versión {commit})

Cómo jugar
  Abre MagicSymbols.exe. No hace falta instalar nada. Teclado y ratón (sin mando todavía).
  Los controles se pueden ver y cambiar en el menú de opciones.

La ruta
  {ruta}

Tus partidas nos ayudan
  El juego guarda un registro de cada partida en:
    %APPDATA%\\Godot\\app_userdata\\Magic_Symbols\\playtest_logs
  (pégalo en la barra del Explorador de archivos). Al acabar, comprime esa carpeta y envíala
  junto con tus notas. Si grabas la pantalla, mejor aún.

Créditos y licencias: CREDITOS.txt
"""


def empaquetar(inf, destino, commit, con_zip):
    fecha = datetime.date.today().strftime("%d/%m/%Y")
    ruta = " → ".join(n for n, _ in niveles_de_la_ruta())
    with open(os.path.join(destino, "LEEME.txt"), "w", encoding="utf-8") as f:
        f.write(LEEME.format(fecha=fecha, commit=commit, ruta=ruta))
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
    a = ap.parse_args()

    inf = Informe()
    commit = comprobar(inf)
    destino = os.path.join(BUILDS, "MagicSymbols_demo_%s_%s" % (datetime.date.today().strftime("%Y%m%d"), commit))
    if a.comprobar:
        inf.nota("--- Resultado: %d bloqueos, %d avisos (no se ha exportado)" % (inf.bloqueos, inf.avisos))
        return 1 if inf.bloqueos else 0
    if inf.bloqueos:
        inf.nota("--- No se exporta: hay %d bloqueos" % inf.bloqueos)
        return 1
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
