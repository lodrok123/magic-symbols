# Hace las mallas de veneno del druida y una foto de revisión de cada una.
#   "C:\Program Files\Blender Foundation\Blender 5.2\blender.exe" --background --factory-startup --python herramientas/blender/vfx_veneno/hacer.py -- <carpeta glb> <carpeta fotos> [pieza,pieza…]
# Sin piezas, las hace todas. La carpeta glb del juego: presentacion/vfx/toy/mallas/veneno
import os
import sys
import time

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import comun as c

MODULOS = []
for m in ('nubes', 'seta', 'liquidos', 'proyectiles', 'suelo'):
    if os.path.exists(os.path.join(os.path.dirname(os.path.abspath(__file__)), m + '.py')):
        MODULOS.append(__import__(m))
PIEZAS = {}
for m in MODULOS:
    PIEZAS.update(m.PIEZAS)

arg = sys.argv[sys.argv.index("--") + 1:]
GLB, FOTOS = arg[0], arg[1]
CUALES = arg[2].split(",") if len(arg) > 2 else list(PIEZAS)
os.makedirs(GLB, exist_ok=True)
os.makedirs(FOTOS, exist_ok=True)
for nombre in CUALES:
    t0 = time.time()
    c.limpia()
    fn, datos = PIEZAS[nombre]
    obs = fn()
    c.exporta(obs, os.path.join(GLB, nombre + ".glb"))
    n = c.tris(obs)
    c.foto(obs, os.path.join(FOTOS, nombre), datos)
    print("PIEZA %s: %d tri, %.0f s" % (nombre, n, time.time() - t0), flush=True)
