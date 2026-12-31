"""Saca de la maqueta de Codex (valle.gd) los dos barrios de la Mourindade como escenas de Godot.

Cómo se lanza (desde la raíz del repo):
    python herramientas\\terra_fina_codex\\exportar.py [--valle <ruta a valle.gd>] [--con-ventana] [--solo-interior | --sin-interior]

No modifica nada de la carpeta de Codex: trabaja sobre una copia parcheada de `valle.gd` en una carpeta temporal fuera del repo.
"""
import argparse
import os
import subprocess
import sys
import tempfile
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import piezas_meshy  # noqa: E402

REPO = Path(__file__).resolve().parents[2]
VALLE_DE_SERIE = Path.home() / "Documents/Codex/2026-12-30/new-chat-4/Tanda_01/valle.gd"

# Cada parche: (texto que debe aparecer UNA vez en valle.gd, texto que lo sustituye). Si Codex cambia esas líneas, se para aquí.
PARCHES = [
    # 1. Tras construir la zona 1 (la Mourindade), con la roca de continuidad del sur ya puesta y antes de que junte mallas:
    #    exportar y cerrar.
    ("  registrar_fisica_vi(i)\n",
     "  if i==1 and OS.has_environment(\"TF_EXPORT\"):\n"
     "   load(\"res://herramientas/terra_fina_codex/exportar.gd\").new().exportar(self,world)\n"
     "   quit()\n"
     "   return\n"
     "  registrar_fisica_vi(i)\n"),
    # 2. Marcar lo que levanta `depth()` hasta las galerías incluidas, para mandarlo al fondo.
    (" _gal_south_vi()\n for j in 9:\n",
     " _gal_south_vi()\n"
     " for _j in range(start_gal_vi,world.get_child_count()):world.get_child(_j).set_meta(\"galeria_tf\",true)\n"
     " for j in 9:\n"),
    # 3. La cama de bloques de la casa de Mid no se exporta: el nivel pone la de Meshy (arte/terra_fina_pueblo/hogar/cama_moura.gltf).
    (" r6_bed(x,-2.037,2.416 if mid_home else 2.826,3.346,dye)\n",
     " if not (mid_home and OS.has_environment(\"TF_EXPORT\")):r6_bed(x,-2.037,2.416 if mid_home else 2.826,3.346,dye)\n"),
    # 4. El arco de caza de la pared tampoco (lo ha quitado Pablo: su cuerda atravesaba el cabecero de la cama nueva).
    #    Se van los soportes, las palas, la cuerda, la empuñadura y sus adornos. El carcaj, que viene detrás, se queda.
]
ARCO = (" for i in [-1,1]:\n"
        "  tf_block(x+i*.843,y,-3.875,.122,.188,1.114,\"9b652e\")\n"
        "  var a=Vector3(x+.15*i,y,z)\n"
        "  var b=Vector3(x+.725*i,y+.379,z)\n"
        "  var c=Vector3(x+1.112*i,y+.471,z)\n"
        "  var d=Vector3(x+1.295*i,y+.632,z)\n"
        "  fam7_line(a,b,.075,\"804423\")\n"
        "  fam7_line(b,c,.06,\"5d3023\")\n"
        "  fam7_line(c,d,.045,\"ecbb65\")\n"
        "  fam7_line(d,Vector3(x,y+.584,z),.027,\"ece6bd\")\n"
        " tf_block(x,y,z,.371,.097,.097,\"623b26\")\n"
        " for i in [-1,1]:tf_block(x+i*.182,y,z,.084,.137,.147,\"e4a750\")\n")
# 5. Dos puertas de la plaza alta quedaban dentro de la roca de detrás: la del toldo rojo (le comía la esquina de arriba) y la verde del
#    extremo este (casi entera). Esos resaltes, con su musgo y sus helechos, se retiran hacia el fondo una vez puestos: así no cambian de forma.
PARCHES += [
    ("  var h=5.54+1.41*cos(x*.69)\n",
     "  var h=5.54+1.41*cos(x*.69)\n"
     "  var antes_tf=world.get_child_count()\n"),
    ("   use_mesh(\"meshy/piezas/helechos_cueva\",x,8.48,z+2.42,1.96,1.53,1.81)\n",
     "   use_mesh(\"meshy/piezas/helechos_cueva\",x,8.48,z+2.42,1.96,1.53,1.81)\n"
     "  var atras_tf=.8 if s<0 and j==5 else (1.3 if s>0 and j>=7 else 0.0)\n"
     "  for i in range(antes_tf,world.get_child_count()):world.get_child(i).position.z-=atras_tf\n"),
    ("   boulder(xx,4.4,-16.46,6.84,5.54,5.9,basalt).set_meta(\"fis\",\"ignore\")\n",
     "   var peña_tf=boulder(xx,4.4,-16.46,6.84,5.54,5.9,basalt)\n"
     "   peña_tf.set_meta(\"fis\",\"ignore\")\n"
     "   if side>0 and j==3:peña_tf.position.z-=.9\n"),
]
PARCHES.append((ARCO," if not OS.has_environment(\"TF_EXPORT\"):\n" + "".join(" " + linea + "\n" for linea in ARCO.splitlines())))


def buscar_godot() -> str:
    local = REPO / "tools/godot_local.txt"
    if local.exists():
        ruta = local.read_text(encoding="utf-8-sig").strip().strip('"')
        if Path(ruta).exists():
            return ruta
    return str(REPO / "tools/Godot_v4.7.2-stable_win64.exe")


def main() -> int:
    ap = argparse.ArgumentParser(description=__doc__)
    ap.add_argument("--valle", default=str(VALLE_DE_SERIE))
    ap.add_argument("--con-ventana", action="store_true", help="sin --headless, por si algo no se construye sin ventana")
    ap.add_argument("--solo-interior", action="store_true", help="solo la casa de Mid: deja las escenas de la ciudad como están")
    ap.add_argument("--sin-interior", action="store_true", help="solo las escenas de la ciudad: deja la casa de Mid como está")
    ap.add_argument("--sin-piezas", action="store_true", help="con las puertas, ventanas y balcones de cajas de la maqueta, sin las piezas de Meshy")
    args = ap.parse_args()

    valle = Path(args.valle)
    if not valle.exists():
        print(f"No encuentro {valle}")
        return 1
    codigo = valle.read_text(encoding="utf-8").replace("\r\n", "\n")
    for viejo, nuevo in PARCHES:
        if codigo.count(viejo) != 1:
            print(f"valle.gd ha cambiado: esperaba una sola vez {viejo!r} y hay {codigo.count(viejo)}")
            return 1
        codigo = codigo.replace(viejo, nuevo)
    if not args.sin_piezas:
        codigo = piezas_meshy.parchear(codigo)

    with tempfile.TemporaryDirectory(prefix="tf_export_") as tmp:
        copia = Path(tmp) / "valle_exportar.gd"
        copia.write_text(codigo, encoding="utf-8", newline="\n")
        entorno = dict(os.environ, TF_DIR=str(valle.parent), TF_FAST="1", TF_EXPORT="1")
        if args.solo_interior:
            entorno["TF_SOLO_INTERIOR"] = "1"
        if args.sin_interior:
            entorno["TF_SIN_INTERIOR"] = "1"
        orden = [buscar_godot()]
        if not args.con_ventana:
            orden.append("--headless")
        orden += ["--path", str(REPO), "--script", str(copia)]
        res = subprocess.run(orden, env=entorno, capture_output=True, text=True, encoding="utf-8", errors="replace", timeout=900)
        print(res.stdout)
        print(res.stderr, file=sys.stderr)
        final = "EXPORTADO\n" if args.sin_interior else "EXPORTADO_INTERIOR"
        if res.returncode != 0 or final not in res.stdout:
            print(f"La exportación NO ha terminado bien (código {res.returncode}).")
            return 1
    return 0


if __name__ == "__main__":
    sys.exit(main())
