# Piezas de la lógica visible (Meshy, 16/12/2026): del FBX `originales/logica.fbx` (zip «Key_to_Lost_Time») saca el PASADOR de la memoria y
# la CLEPSIDRA del reloj, con el vidrio aparte (nodo `vidrio`: el juego le pone vidrio transparente y dibuja la arena dentro). Las mide y las
# AÑADE a `piezas/medidas.json` (claves `pasador` y `clepsidra`), sin tocar las demás. Si se vuelve a ejecutar preparar.py, ejecutar esto después.
#
#   blender --background --factory-startup --python preparar_logica.py -- [<carpeta de renders>]
import os, sys, math, json, bpy
from mathutils import Vector
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import comun_aa as A
C = A.C
g = A.g
from medir_aa import r4, t3, nodo_en  # noqa: E402

args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
RENDERS = args[0] if args else ""
PIEZAS = os.path.join(A.AQUI, "..", "piezas")
RUTA_M = os.path.join(PIEZAS, "medidas.json")
M = json.load(open(RUTA_M, encoding="utf-8"))


def foto(obs, nombre):
    if not RENDERS:
        return
    for x in [x for x in bpy.context.scene.objects if x.type == "MESH"]:
        x.hide_render = x not in obs
    mn, mx = C.caja_de(obs)
    C.render(os.path.join(RENDERS, nombre), (mn + mx) / 2, max(mx - mn) * 1.15,
             (("34", (1.0, -1.3, 0.9)), ("frente", (0, -1, 0.15)), ("lado", (1, 0, 0.15))))


o = A.importar("logica")
islas = C.separar(o)
islas = [x for x in islas if max(C.caja(x)[1] - C.caja(x)[0]) > 0.004]
cen = lambda x: (C.caja(x)[0] + C.caja(x)[1]) / 2

# El pasador es lo que queda a la izquierda (x < -0.2); el resto es la clepsidra.
pasador = [x for x in islas if cen(x).x < -0.2]
clepsidra = [x for x in islas if x not in pasador]

# ---- PASADOR: de pie, la anilla arriba; origen en el centro de su caja (el juego lo deja caer 0,3 u) ----
mn, mx = C.caja_de(pasador)
centro = (mn + mx) / 2
for x in pasador:
    C.hornear(x)
    x.data.transform(__import__("mathutils").Matrix.Translation(-centro))
mn, mx = C.caja_de(pasador)
M["pasador"] = {"glb": "pasador.glb", "tam": t3(mx - mn), "alto": r4(mx.z - mn.z)}
pa = A.unir(pasador, "pasador")
foto([pa], "pasador")
A.exportar([pa], os.path.join(PIEZAS, "pasador.glb"))
print("PASADOR", json.dumps(M["pasador"]))

# ---- CLEPSIDRA: el vidrio es la isla que va de tapa a tapa, ancha y sin ser poste ----
vidrio = max(clepsidra, key=lambda x: (C.caja(x)[1] - C.caja(x)[0]).x * (C.caja(x)[1] - C.caja(x)[0]).z
             if (C.caja(x)[1] - C.caja(x)[0]).x > 0.15 and (C.caja(x)[1] - C.caja(x)[0]).z > 0.3 else 0)
marco = [x for x in clepsidra if x is not vidrio]
# La placa del soporte (lo más a +X) va contra el muro: se gira +90° en Z para que quede detrás (+Y de Blender = -Z de Godot).
A.girar_z(clepsidra, math.pi * 0.5, Vector((0, 0, 0)))
mn, mx = C.caja_de(clepsidra)
vmn, vmx = C.caja(vidrio)
# Origen: el centro del vidrio en planta y en alto, llevado hacia atrás hasta la cara trasera de la placa.
org = Vector(((vmn.x + vmx.x) / 2, mx.y, (vmn.z + vmx.z) / 2))
for x in clepsidra:
    C.hornear(x)
    x.data.transform(__import__("mathutils").Matrix.Translation(-org))
mn, mx = C.caja_de(clepsidra)
vmn, vmx = C.caja(vidrio)
vc = (vmn + vmx) / 2
# El cuello: el alto donde el vidrio es más estrecho (rayos horizontales hacia su eje).
t = A.bvh([vidrio])
def radio_en(z):
    rs = []
    for k in range(12):
        a = k * math.pi / 6
        d = Vector((math.cos(a), math.sin(a), 0))
        p = A.rayo(t, vc + Vector((0, 0, z - vc.z)) + d * 1.0, -d)
        if p is not None:
            rs.append((Vector((p.x, p.y)) - Vector((vc.x, vc.y))).length)
    return sum(rs) / len(rs) if rs else 0.0
alto_v = vmx.z - vmn.z
muestras = [(vmn.z + alto_v * (0.15 + 0.7 * i / 40)) for i in range(41)]
radios = [(z, radio_en(z)) for z in muestras]
cuello_z, cuello_r = min(radios, key=lambda p: p[1])
bulbo_r = max(r for _, r in radios)
M["clepsidra"] = {
    "glb": "clepsidra.glb", "tam": t3(mx - mn), "alto": r4(mx.z - mn.z),
    "vidrio_centro": g(vc), "vidrio_alto": r4(alto_v), "vidrio_radio": r4(bulbo_r),
    "cuello_y": r4(cuello_z), "cuello_radio": r4(cuello_r),
    "vidrio_arriba": r4(vmx.z), "vidrio_abajo": r4(vmn.z), "delante": r4(-mn.y),
}
print("CLEPSIDRA", json.dumps(M["clepsidra"]))
vi = A.unir([vidrio], "vidrio")
ma = A.unir(marco, "clepsidra")
foto([ma, vi], "clepsidra")
A.exportar([ma, vi], os.path.join(PIEZAS, "clepsidra.glb"))

json.dump(M, open(RUTA_M, "w", encoding="utf-8", newline="\n"), ensure_ascii=False, indent=1)
print("OK medidas.json")
