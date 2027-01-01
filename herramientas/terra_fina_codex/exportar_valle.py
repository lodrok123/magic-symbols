"""Saca de la maqueta de Codex (valle.gd) el VALLE (zona 0: aldea, templo, titán, río, montañas) como escenas de Godot, mide el suelo
pisable con la propia cápsula de la maqueta y escribe el mapa de letras del nivel TerraFinaValle.

Cómo se lanza (desde la raíz del repo):
    python herramientas\\terra_fina_codex\\exportar_valle.py [--valle <ruta a valle.gd>] [--con-ventana] [--solo-suelo]

No modifica nada de la carpeta de Codex: trabaja sobre una copia parcheada de `valle.gd` en una carpeta temporal fuera del repo.
Salida: arte/terra_fina_pueblo/valle_{aldea,naturaleza,titan,horizonte}.scn, valle_suelo.res y mundo/datos_nivel/mapas/TerraFinaValle.txt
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
    # 1. Construida la zona 0 y antes de que junte mallas (borra las originales): registrar la física (para medir), exportar y cerrar.
    ("  registrar_fisica_vi(i)\n",
     "  if i==0 and OS.has_environment(\"TF_EXPORT_VALLE\"):\n"
     "   registrar_fisica_vi(0)\n"
     "   await load(\"res://herramientas/terra_fina_codex/exportar_valle.gd\").new().exportar(self,world)\n"
     "   quit()\n"
     "   return\n"
     "  registrar_fisica_vi(i)\n"),
    # 2. El titán y la vegetación de sus laderas van a su propio archivo.
    (" titan.set_meta(\"fis\",\"ignore\")\n",
     " titan.set_meta(\"fis\",\"ignore\")\n titan.set_meta(\"valle\",\"titan\")\n"),
    (" titan_grove()\n landscape()\n",
     " var _desde=world.get_child_count()\n"
     " titan_grove()\n"
     " for _j in range(_desde,world.get_child_count()):world.get_child(_j).set_meta(\"valle\",\"titan\")\n"
     " landscape()\n"),
]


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
    ap.add_argument("--solo-suelo", action="store_true", help="solo mide el suelo y escribe el mapa: deja las escenas como están")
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
        codigo = piezas_meshy.poner_en_valle(codigo)

    with tempfile.TemporaryDirectory(prefix="tf_valle_") as tmp:
        copia = Path(tmp) / "valle_exportar.gd"
        copia.write_text(codigo, encoding="utf-8", newline="\n")
        entorno = dict(os.environ, TF_DIR=str(valle.parent), TF_FAST="1", TF_EXPORT_VALLE="1")
        if args.solo_suelo:
            entorno["TF_SOLO_SUELO"] = "1"
        orden = [buscar_godot()]
        if not args.con_ventana:
            orden.append("--headless")
        orden += ["--path", str(REPO), "--script", str(copia)]
        res = subprocess.run(orden, env=entorno, capture_output=True, text=True, encoding="utf-8", errors="replace", timeout=1200)
        sys.stdout.reconfigure(encoding="utf-8", errors="replace")
        sys.stderr.reconfigure(encoding="utf-8", errors="replace")
        print(res.stdout)
        print(res.stderr, file=sys.stderr)
        if res.returncode != 0 or "EXPORTADO_VALLE" not in res.stdout:
            print(f"La exportación NO ha terminado bien (código {res.returncode}).")
            return 1
    return 0


if __name__ == "__main__":
    sys.exit(main())
