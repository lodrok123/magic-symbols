# -*- coding: utf-8 -*-
"""Compara cada nivel de la ruta con y sin la química del entorno (prueba_atajos_quimica.gd). Lo que solo cambia con ella es un posible atajo.
   python herramientas/atajos_quimica.py [escena.tscn ...]     (GODOT_EXE: el Godot de consola)"""
import io, os, re, subprocess, sys
from concurrent.futures import ThreadPoolExecutor
RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
RUTA = ["TerrafinaC", "Bosque01C", "PruebaBosqueProto02", "PruebaBosqueCabana", "PruebaPtCanouroJefe", "PruebaRuinas01"]
GODOT = os.environ.get("GODOT_EXE") or os.path.expanduser(r"~\Downloads\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64_console.exe")
SALIDA = os.path.join(RAIZ, "output", "atajos_quimica")


def pasa(t):
    escena, q = t
    r = subprocess.run([GODOT, "--headless", "--fixed-fps", "30", "--path", RAIZ, "--script", "res://herramientas/prueba_atajos_quimica.gd", "--", "res://escenas/%s.tscn" % escena],
                       capture_output=True, stdin=subprocess.DEVNULL, env=dict(os.environ, MS_QUIMICA=q))
    txt = r.stdout.decode("utf-8", "replace") + r.stderr.decode("utf-8", "replace")
    os.makedirs(SALIDA, exist_ok=True)
    io.open(os.path.join(SALIDA, "%s_%s.txt" % (escena, q)), "w", encoding="utf-8").write(txt)
    return txt


def main():
    sys.stdout.reconfigure(encoding="utf-8")
    escenas = sys.argv[1:] or RUTA
    with ThreadPoolExecutor(2) as ex:
        for e in escenas:
            sin, con = ex.map(pasa, [(e, "0"), (e, "1")])
            a, b = (set(l.strip() for l in t.split("\n") if l.startswith("CAMBIA")) for t in (sin, con))
            pz = re.findall(r"PIEZAS .*", con)
            print("##", e, pz[0] if pz else "NO TERMINA DE CARGAR", "| acaba:", "FALLOS" in sin and "FALLOS" in con, "| SCRIPT ERROR:", con.count("SCRIPT ERROR"))
            print("   sin / con:", [re.findall(r"PLANTAS .*", x)[:1] for x in (sin, con)])
            print("   solo con la química:", sorted(b - a) or "nada")
            print("   solo sin ella:", sorted(a - b) or "nada", flush=True)


main()
