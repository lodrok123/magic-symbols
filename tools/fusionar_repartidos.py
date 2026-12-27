# Uso (con una fusión abierta: git merge --no-commit <ref>):  python -X utf8 tools/fusionar_repartidos.py <ref>
# Para cada guion repartido en capas que <ref> ha cambiado ENTERO: fusiona a tres bandas el entero (el mío guardado en
# output/arq/enteros, la base común y el suyo), lo deja en su ruta, lo vuelve a repartir con tools/trocear_gd.py y lo prepara.
# Quedarse solo con la versión de la otra rama y repartirla PIERDE lo que esta rama haya cambiado en las capas (pasó el 27/12/2026).
# OJO: output/ no va en git. Los enteros solo están en el equipo donde se repartieron, y un cambio hecho a mano en una capa hay que
# llevarlo también a su entero antes de fusionar. Si faltan, el programa se para.
# Si hay choques deja el archivo con marcas en output/arq/enteros/<nombre>.CHOQUE y no toca nada de ese guion.
import pathlib, subprocess, sys

REF = sys.argv[1]
ENT = pathlib.Path(__file__).resolve().parent.parent / "output" / "arq" / "enteros"
if ENT.is_dir():
    (ENT / ".gdignore").touch()          # sin esto, `--import` registra estas copias como las clases del juego (27/12/2026)
PARES = {
    "magia/lanzador_3d.gd": "magia/lanzador/reparto_lanzador.json",
    "magia/hechizo_vivo.gd": "magia/hechizo_vivo/reparto_hechizo_vivo.json",
    "enemigos/elemental_jefe.gd": "enemigos/elemental/reparto_elemental.json",
    "objetos/objetos_3d.gd": "objetos/reactivo/reparto_reactivo.json",
    "presentacion/ui/libro_rojo.gd": "presentacion/ui/libro_rojo/reparto_libro_rojo.json",
    "jugador/jugador_3d.gd": "jugador/jugador/reparto_jugador.json",
    "jugador/pj_3d.gd": "jugador/pj/reparto_pj.json",
}

def git(*a, binario=False):
    r = subprocess.run(["git", *a], capture_output=True)
    return r.stdout if binario else r.stdout.decode("utf-8", "replace").strip()

base = git("merge-base", "HEAD", REF)
mal = 0
for orig, reparto in PARES.items():
    if subprocess.run(["git", "diff", "--quiet", base, REF, "--", orig]).returncode == 0:
        continue
    mio = ENT / orig.replace("/", "__")
    if not mio.exists():
        print("FALTA el entero de %s en output/arq/enteros: no se toca" % orig)
        mal += 1
        continue
    fb, fs = ENT / "_base.tmp", ENT / "_suyo.tmp"
    fb.write_bytes(git("show", "%s:%s" % (base, orig), binario=True))
    fs.write_bytes(git("show", "%s:%s" % (REF, orig), binario=True))
    r = subprocess.run(["git", "merge-file", "-p", "--diff3", "--diff-algorithm=histogram", "-L", "arquitectura", "-L", "base", "-L", REF, str(mio), str(fb), str(fs)], capture_output=True)
    if r.returncode != 0:
        (ENT / (orig.replace("/", "__") + ".CHOQUE")).write_bytes(r.stdout)
        print("CHOQUE %s: %d zonas (mira output/arq/enteros/%s.CHOQUE)" % (orig, r.returncode, orig.replace("/", "__")))
        mal += 1
        continue
    pathlib.Path(orig).write_bytes(r.stdout)
    t = subprocess.run([sys.executable, "-X", "utf8", "tools/trocear_gd.py", reparto], capture_output=True)
    salida = (t.stdout + t.stderr).decode("utf-8", "replace").strip().splitlines()
    if t.returncode != 0:
        print("REPARTO %s: trocear se para:" % orig)
        for l in salida[-14:]:
            print("    " + l[:200])
        mal += 1
        continue
    mio.write_bytes(r.stdout)
    git("add", "-A", "--", orig, str(pathlib.Path(reparto).parent).replace("\\", "/"))
    print("bien   %s: fusionado entero y repartido (%s)" % (orig, salida[-1][:60]))
for f in (ENT / "_base.tmp", ENT / "_suyo.tmp"):
    if f.exists():
        f.unlink()
sys.exit(1 if mal else 0)
