"""21/12/2026 · LA RUTA, DE UN VISTAZO. Pasa `herramientas/prueba_nivel_ruta.gd` por todos los niveles de `Niveles.RUTA_DEMO`, de uno en uno (un proceso de
Godot por nivel, con su tope de tiempo), y deja una tabla (nivel, estado, segundos, primer fallo) por pantalla y en `output/pruebas_ruta/<fecha>.md`.

  tools\\pruebas_ruta.cmd                      todos los niveles de la tabla
  tools\\pruebas_ruta.cmd Bosque01Prototipo01  solo esos (varios, separados por espacios)
  tools\\pruebas_ruta.cmd --lista              solo dice qué niveles hay en la tabla
Opciones: --tope S (segundos por nivel, 900), --sin-camino (salta el andar a pie, para iterar), --turno RUTA_TURNO_PY (en vez de lanzar Godot, pasa por ese
envoltorio `turno.py <nombre> <tope> -- <args>`; para máquinas con la memoria justa).
Godot: la variable GODOT_EXE, o la ruta de `tools/godot_local.txt`, o `tools/Godot_v4.7.2-stable_win64.exe`. Sale con 0 si todos van OK y con 1 si no.
"""
import argparse
import datetime
import os
import re
import subprocess
import sys
import time

sys.stdout.reconfigure(encoding="utf-8", errors="replace")
RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
TABLA = os.path.join(RAIZ, "nucleo", "niveles.gd")
SCRIPT = "res://herramientas/prueba_nivel_ruta.gd"
TOPE_DEFECTO_S = 900
MARGEN_S = 120                    # el corredor da este margen sobre el tope de la prueba antes de matar el proceso
MALOS = re.compile(r"SCRIPT ERROR|Parse Error|Compile Error|Failed to load script")


def niveles_de_la_tabla() -> list:
    """Los niveles de `RUTA_DEMO` en orden (el primero de cada tramo y el destino del último) y, detrás, los de `SUBNIVELES`. Se lee de la tabla, no se repite aquí."""
    texto = open(TABLA, encoding="utf-8").read()
    ini = texto.index("const RUTA_DEMO")
    bloque = texto[ini:texto.index("\n]", ini)]
    niveles = []
    for linea in bloque.splitlines():
        linea = linea.split("#")[0]
        m = re.search(r'\[\s*"([^"]+)"\s*,\s*"([^"]*)"\s*,\s*"([^"]+)"', linea)
        if not m:
            continue
        for n in (m.group(1), m.group(3).split(":")[0]):
            if n not in niveles:
                niveles.append(n)
    # 30/12/2026: los subniveles (`Niveles.SUBNIVELES`: las casas, la prisión, la torre, la ladera y las terrazas de Gondemunde) se juegan dentro de la ruta
    # sin fila propia en `RUTA_DEMO`. La prueba por nivel ya los aceptaba; el barrido no los pasaba.
    sub = re.search(r"const SUBNIVELES\s*:\s*Dictionary\s*=\s*\{([^}]*)\}", texto)
    if sub:
        for n in re.findall(r'"([^"]+)"\s*:', sub.group(1)):
            if n not in niveles:
                niveles.append(n)
    return niveles


def fuera_de_la_build() -> list:
    """30/12/2026: los niveles de `RUTA_DEMO` que van detrás de `HiloDemo.FIN_DE_LA_BUILD`. Se pasan y se dice cómo están, pero no cuentan para el código de salida."""
    hilo = open(os.path.join(RAIZ, "nucleo", "hilo_demo.gd"), encoding="utf-8").read()
    m = re.search(r'const FIN_DE_LA_BUILD\s*:\s*String\s*=\s*"([^"]+)"', hilo)
    texto = open(TABLA, encoding="utf-8").read()
    ini = texto.index("const RUTA_DEMO")
    orden = []
    for linea in texto[ini:texto.index("\n]", ini)].splitlines():
        t = re.search(r'\[\s*"([^"]+)"\s*,\s*"([^"]*)"\s*,\s*"([^"]+)"', linea.split("#")[0])
        if t:
            orden += [n for n in (t.group(1), t.group(3).split(":")[0]) if n not in orden]
    if not m or m.group(1) not in orden:
        return []
    fuera = orden[orden.index(m.group(1)) + 1:]
    # 31/12/2026: con el final en Monte Sumicio, los subniveles de Gondemunde tampoco entran: van con su nivel padre.
    sub = re.search(r"const SUBNIVELES\s*:\s*Dictionary\s*=\s*\{([^}]*)\}", texto)
    if sub:
        fuera += [n for n, padre in re.findall(r'"([^"]+)"\s*:\s*"([^"]+)"', sub.group(1)) if padre in fuera]
    return fuera


def godot() -> str:
    exe = os.environ.get("GODOT_EXE", "")
    if not (exe and os.path.exists(exe)):
        local = os.path.join(RAIZ, "tools", "godot_local.txt")
        exe = open(local, encoding="utf-8").readline().strip().strip('"') if os.path.exists(local) else ""
    if not (exe and os.path.exists(exe)):
        exe = os.path.join(RAIZ, "tools", "Godot_v4.7.2-stable_win64.exe")
    if not os.path.exists(exe):
        sys.exit("No encuentro Godot: pon su ruta en GODOT_EXE o en tools\\godot_local.txt")
    consola = exe[:-4] + "_console.exe"          # el de consola escribe bien en un archivo
    return consola if exe.lower().endswith(".exe") and os.path.exists(consola) else exe


def analizar(lineas: list, cod, fuera: bool) -> tuple:
    """(estado, primer fallo) a partir del registro."""
    malas = [x.strip() for x in lineas if MALOS.search(x)]
    fallos = [x.strip() for x in lineas if x.startswith("FALLO") and not x.startswith("FALLOS")]
    resumen = [x for x in lineas if x.startswith("FALLOS:")]
    n = int(resumen[-1].split(":")[1]) if resumen else None
    primero = (fallos or malas or [""])[0]
    if any("TOPE DE TIEMPO" in x for x in fallos) or fuera:
        return "TOPE", primero or "el proceso no acabó en el tiempo"
    if n is None:
        return "SIN RESULTADO", primero or "no hay línea «FALLOS: n» (no compiló o se colgó)"
    if malas and n == 0:
        return "ERROR DE SCRIPT", malas[0]
    if n > 0 or malas:
        return "FALLOS (%d%s)" % (n, ", %d errores de script" % len(malas) if malas else ""), primero
    return "OK", ""


def pasar(nivel: str, tope: int, sin_camino: bool, turno: str, carpeta_logs: str) -> tuple:
    args = ["--fixed-fps", "30", "--script", SCRIPT, "--", nivel, "tope=%d" % tope] + (["sin_camino"] if sin_camino else [])
    t0 = time.time()
    if turno:
        nombre = "ruta_" + nivel
        orden = [sys.executable, turno, nombre, str(tope + MARGEN_S), "--"] + args
        r = subprocess.run(orden, capture_output=True, text=True, encoding="utf-8", errors="replace")
        log = os.path.join(os.path.dirname(turno), "logs", nombre + ".log")
        segundos = time.time() - t0
        m = re.search(r"salida \S+ en (\d+) s", r.stdout)
        if m:
            segundos = float(m.group(1))                # sin la cola del turno
        fuera = "CORTADO POR TIEMPO" in r.stdout
        cod = 0
    else:
        log = os.path.join(carpeta_logs, nivel + ".log")
        orden = [godot(), "--headless", "--path", RAIZ] + args
        fuera = False
        with open(log, "wb") as f:
            p = subprocess.Popen(orden, stdout=f, stderr=subprocess.STDOUT, cwd=RAIZ)
            try:
                cod = p.wait(tope + MARGEN_S)
            except subprocess.TimeoutExpired:
                subprocess.run(["taskkill", "/T", "/F", "/PID", str(p.pid)], capture_output=True)
                cod, fuera = "TOPE", True
        segundos = time.time() - t0
    lineas = open(log, encoding="utf-8", errors="replace").read().splitlines() if os.path.exists(log) else []
    estado, primero = analizar(lineas, cod, fuera)
    return estado, segundos, primero, log


def tabla_texto(filas: list) -> str:
    cab = ("Nivel", "Estado", "Segundos", "Primer fallo")
    ancho = [max(len(str(f[i])) for f in [cab] + filas) for i in range(3)]
    sal = []
    for f in [cab] + filas:
        sal.append("  ".join(str(f[i]).ljust(ancho[i]) for i in range(3)) + "  " + str(f[3]))
    return "\n".join(sal)


def tabla_md(filas: list) -> str:
    sal = ["| Nivel | Estado | Segundos | Primer fallo |", "|---|---|---:|---|"]
    for n, e, s, p in filas:
        sal.append("| %s | %s | %s | %s |" % (n, e, s, p.replace("|", "\\|")))
    return "\n".join(sal)


def main() -> int:
    ap = argparse.ArgumentParser(description="Pasa la prueba rápida por cada nivel de la ruta de la demo.")
    ap.add_argument("niveles", nargs="*", help="solo estos niveles (por defecto, todos los de la tabla)")
    ap.add_argument("--tope", type=int, default=TOPE_DEFECTO_S, help="segundos por nivel")
    ap.add_argument("--sin-camino", action="store_true", help="no anda a pie por el nivel (más rápido)")
    ap.add_argument("--lista", action="store_true", help="solo escribe los niveles de la tabla")
    ap.add_argument("--turno", default="", help="ruta de un turno.py que lanza Godot de uno en uno")
    a = ap.parse_args()
    tabla = niveles_de_la_tabla()
    fuera_build = fuera_de_la_build()
    if a.lista:
        print("\n".join(n + ("  (fuera de la build)" if n in fuera_build else "") for n in tabla))
        return 0
    niveles = a.niveles or tabla
    desconocidos = [n for n in niveles if n not in tabla]
    if desconocidos:
        print("AVISO: no están en Niveles.RUTA_DEMO ni en Niveles.SUBNIVELES: %s (se pasan igualmente y la prueba dirá que no son de la ruta)" % ", ".join(desconocidos))
    ahora = datetime.datetime.now()
    carpeta = os.path.join(RAIZ, "output", "pruebas_ruta")
    carpeta_logs = os.path.join(carpeta, ahora.strftime("%Y-%m-%d_%H%M%S") + "_registros")
    os.makedirs(carpeta_logs, exist_ok=True)
    print("Niveles de la ruta (de la tabla): %s" % ", ".join(tabla))
    filas = []
    for n in niveles:
        print("... %s" % n, flush=True)
        estado, seg, primero, log = pasar(n, a.tope, a.sin_camino, a.turno, carpeta_logs)
        filas.append((n, estado + (" (fuera de la build)" if n in fuera_build else ""), "%.0f" % seg, primero))
        print("    %s en %.0f s  %s" % (estado, seg, primero), flush=True)
    todo_ok = all(f[1] == "OK" for f in filas if f[0] not in fuera_build)
    print()
    print(tabla_texto(filas))
    md = "# Pruebas de la ruta · %s\n\nGodot: `%s` · tope %d s por nivel%s\n\n%s\n\nRegistros: `%s`\n" % (
        ahora.strftime("%Y-%m-%d %H:%M"), "turno.py" if a.turno else godot(), a.tope, " · sin camino" if a.sin_camino else "", tabla_md(filas),
        os.path.relpath(carpeta_logs, RAIZ))
    destino = os.path.join(carpeta, ahora.strftime("%Y-%m-%d_%H%M%S") + ".md")
    open(destino, "w", encoding="utf-8").write(md)
    print("\nTabla guardada en %s" % os.path.relpath(destino, RAIZ))
    print("RUTA SANA" if todo_ok else "LA RUTA TIENE FALLOS")
    return 0 if todo_ok else 1


if __name__ == "__main__":
    sys.exit(main())
