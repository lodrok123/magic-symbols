# Surco puente nuevo (Meshy, 16/12/2026; Pablo: «Solo el puente»): del FBX `originales/acueducto_v2.fbx` (zip «Ancient_Stone_Pathways») saca
# el puente, le quita el canal de abajo (en el juego por debajo pasan los rectos de la otra conexión) y lo mide como preparar.py medía el del
# 7/12. Sustituye `piezas/surco_puente.glb` y su entrada en `piezas/medidas.json`. Después hay que ejecutar medir_agua.py (la rejilla).
#
#   blender --background --factory-startup --python preparar_puente_v2.py -- [<carpeta de renders>]
import os, sys, json, math, bpy
from mathutils import Vector
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import comun_aa as A
C = A.C
from medir_aa import r4, t3, seccion  # noqa: E402

args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
RENDERS = args[0] if args else ""
PIEZAS = os.path.join(A.AQUI, "..", "piezas")
RUTA_M = os.path.join(PIEZAS, "medidas.json")
M = json.load(open(RUTA_M, encoding="utf-8"))

o = A.importar("acueducto_v2")
grupos = A.piezas(o, 4)
puente = max(grupos, key=lambda g: (C.caja_de(g)[1] - C.caja_de(g)[0]).z)
C.borrar([x for g in grupos if g is not puente for x in g])
# El canal de abajo es la isla larga en Y; el de arriba (con el arco), la larga en X.
tam = lambda x: C.caja(x)[1] - C.caja(x)[0]
abajo = [x for x in puente if tam(x).y > tam(x).x * 1.5]
puente = [x for x in puente if x not in abajo]
C.borrar(abajo)
# Enderezar en planta: el eje mayor del canal de arriba, a lo largo de X.
pts = [ob.matrix_world @ v.co for ob in puente for v in ob.data.vertices]
c0 = sum(pts, Vector()) / len(pts)
sxx = sum((p.x - c0.x) ** 2 for p in pts); syy = sum((p.y - c0.y) ** 2 for p in pts); sxy = sum((p.x - c0.x) * (p.y - c0.y) for p in pts)
ang = 0.5 * math.atan2(2 * sxy, sxx - syy)
A.girar_z(puente, -ang, c0)
print("GIRO", round(math.degrees(ang), 2))

# ---- lo mismo que preparar.py para el del 7/12 ----
A.a_base(puente)
t = A.bvh(puente)
mn, mx = C.caja_de(puente)
s0 = seccion(t, Vector((0, mn.y - 0.01, 0)), Vector((0, mx.y + 0.01, 0)))
yc = s0["centro"].y
perfil = []
for k in range(41):
    x = mn.x + (mx.x - mn.x) * k / 40
    zs = [A.rayo(t, (x, yc + d, 5.0), (0, 0, -1)) for d in (-s0["ancho_int"] * 0.2, 0.0, s0["ancho_int"] * 0.2)]
    zs = [p.z for p in zs if p is not None]
    if zs:
        perfil.append([r4(x), r4(min(zs))])
arco = A.rayo(t, (0.0, yc, -1.0), (0, 0, 1))
M["surco_puente"] = {"glb": "surco_puente.glb", "largo": r4(mx.x - mn.x), "perfil_fondo": perfil, "ancho_int": r4(s0["ancho_int"]),
                     "hueco_arco": r4(arco.z if arco is not None else 0.0), "centro_z": r4(-yc), "tam": t3(mx - mn),
                     "meshy": "acueducto_v2 (16/12)", "aumento": 1.6}
print("PUENTE", json.dumps({k: v for k, v in M["surco_puente"].items() if k != "perfil_fondo"}))
pu = A.unir(puente, "surco_puente")
if RENDERS:
    mn, mx = C.caja_de([pu])
    C.render(os.path.join(RENDERS, "surco_puente_v2"), (mn + mx) / 2, max(mx - mn) * 1.15,
             (("34", (1.0, -1.3, 0.9)), ("frente", (0, -1, 0.15)), ("lado", (1, 0, 0.15))))
A.exportar([pu], os.path.join(PIEZAS, "surco_puente.glb"))
json.dump(M, open(RUTA_M, "w", encoding="utf-8", newline="\n"), ensure_ascii=False, indent=1)
print("OK")
