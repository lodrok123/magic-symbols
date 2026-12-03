# Arreglo de «Ancient Stone Relics» de Meshy para que se parezca al concepto (3/12/2026):
#   · el bloque con cinchos venía TORCIDO (~20°): se endereza con sus caras planas y se asienta en el suelo;
#   · el poste de madera eran 4 tambores sueltos: queda de una pieza (el tambor más alto, alargado a lo largo de la veta) y lleva
#     4 muescas de hierro en diagonal, como el concepto. El pilar con la guía se queda como está.
# blender --background --factory-startup --python arreglar_reliquias.py -- <glb> <salida.glb> <prefijo_renders>
import sys, os, math, bpy, bmesh
from mathutils import Vector, Matrix
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import comun as C

args = sys.argv[sys.argv.index("--") + 1:]
glb, salida, renders = args
o = C.importar(glb)
mat0 = o.material_slots[0].material
img = [n.image for n in mat0.node_tree.nodes if n.type == "TEX_IMAGE"][0]
W, H = img.size
px = list(img.pixels)
islas = C.separar(o)
grupos = C.grupos_planta(islas)
cen = lambda g: sum(((a + b) / 2 for a, b in (C.caja(x) for x in g)), Vector()) / len(g)
grupos.sort(key=lambda g: cen(g).x)
pilar, bloque, poste = grupos[0], grupos[1], grupos[2]
suelo = C.caja_de(pilar)[0].z
print("pilar %d, bloque %d, poste %d islas; suelo %.3f" % (len(pilar), len(bloque), len(poste), suelo))

# ---------- BLOQUE: enderezar con sus caras planas ----------
for x in bloque:
    C.hornear(x)
normales = []
for x in bloque:
    for p in x.data.polygons:
        normales.append((p.normal.copy(), p.area))
def dominante(excluir=None):
    mejor, peso = None, -1
    for n, _ in normales[::max(1, len(normales) // 600)]:
        if excluir is not None and abs(n.dot(excluir)) > 0.2:
            continue
        s = sum(a for m, a in normales if abs(m.dot(n)) > 0.97)
        if s > peso:
            mejor, peso = n, s
    return mejor
n1 = dominante()
n2 = dominante(n1)
n2 = (n2 - n1 * n2.dot(n1)).normalized()
n3 = n1.cross(n2)
ejes = [n1, n2, n3]
# cada eje propio va al eje del mundo al que más se parece
mundo = [Vector((1, 0, 0)), Vector((0, 1, 0)), Vector((0, 0, 1))]
destino = [None, None, None]
usados = set()
for e in sorted(ejes, key=lambda e: -max(abs(e.dot(w)) for w in mundo)):
    k = max((k for k in range(3) if k not in usados), key=lambda k: abs(e.dot(mundo[k])))
    usados.add(k)
    destino[k] = e if e.dot(mundo[k]) > 0 else -e
R = Matrix((destino[0], destino[1], destino[2]))        # filas = ejes propios: lleva cada eje propio a su eje del mundo
angulo = math.degrees(R.to_quaternion().angle)
bmn, bmx = C.caja_de(bloque)
bc = (bmn + bmx) / 2
T = Matrix.Translation(bc) @ R.to_4x4() @ Matrix.Translation(-bc)
for x in bloque:
    x.data.transform(T)
bmn, bmx = C.caja_de(bloque)
for x in bloque:
    x.data.transform(Matrix.Translation(Vector((0, 0, suelo - bmn.z))))
print("bloque enderezado: giro de %.1f°" % angulo)

# ---------- POSTE: una pieza + 4 muescas ----------
for x in poste:
    C.hornear(x)
info = []
for x in poste:
    a, b = C.caja(x)
    info.append((x, a, b, b - a))
pmn, pmx = C.caja_de(poste)
ancho = max(it[3].x for it in info)
# tambores: islas casi tan anchas como el poste y más altas que anchas a medias; el collar de arriba es la parte más alta
# el collar de hierro de arriba se queda; todo lo de debajo (tambores, juntas) se cambia por UN cilindro de madera
collar = [it for it in info if it[1].z > pmx.z - 0.11]
z_collar = min(it[1].z for it in collar)
debajo = [it for it in info if it not in collar]
print("poste: %d islas de collar (desde z %.3f), %d debajo" % (len(collar), z_collar, len(debajo)))
if debajo:
    a, b = C.caja_de([it[0] for it in debajo])
    cxy = Vector(((a.x + b.x) / 2, (a.y + b.y) / 2, 0))
    radio = min(b.x - a.x, b.y - a.y) / 2 * 0.97
    z0, z1 = a.z, z_collar + 0.01
    C.borrar([it[0] for it in debajo])
    bm = bmesh.new()
    seg = 20
    bmesh.ops.create_cone(bm, cap_ends=True, segments=seg, radius1=radio, radius2=radio, depth=(z1 - z0))
    me = bpy.data.meshes.new("poste"); bm.to_mesh(me); bm.free()
    poste_n = bpy.data.objects.new("poste", me); bpy.context.scene.collection.objects.link(poste_n)
    poste_n.data.transform(Matrix.Translation(Vector((cxy.x, cxy.y, (z0 + z1) / 2))))
    # UV: el tramo LIMPIO de la tira de madera de veta vertical (u 0.005–0.13, v 0.32–0.46: por debajo hay juntas), envuelto alrededor del
    # poste y alargado a lo largo de la veta; el extremo con musgo (v 0.46) abajo, como en el concepto
    uvl = poste_n.data.uv_layers.new().data
    for p in poste_n.data.polygons:
        for li in p.loop_indices:
            co = poste_n.data.vertices[poste_n.data.loops[li].vertex_index].co
            ang = (math.atan2(co.y - cxy.y, co.x - cxy.x) / (2 * math.pi)) % 1.0
            t = (co.z - z0) / (z1 - z0)
            if abs(p.normal.z) > 0.7:
                uvl[li].uv = (0.07 + (co.x - cxy.x) / radio * 0.05, 0.39 + (co.y - cxy.y) / radio * 0.04)
            else:
                uvl[li].uv = (0.005 + 0.125 * ang, 0.46 - 0.14 * t)
    poste_n.data.materials.append(mat0)
    # muescas de hierro: 4 tiras en diagonal en la cara que mira a -Y, en la mitad de arriba; color de un cincho del bloque
    hierro = (0.16, 0.855)
    k = (int(hierro[1] * H) * W + int(hierro[0] * W)) * 4
    print("hierro de la textura en", hierro, "color", [round(c, 2) for c in px[k:k + 3]])
    for i in range(4):
        bm = bmesh.new()
        bmesh.ops.create_cube(bm, size=1.0)
        bmesh.ops.scale(bm, vec=(radio * 0.75, 0.016, 0.014), verts=bm.verts)
        bmesh.ops.bevel(bm, geom=[e for e in bm.edges], offset=0.003, segments=1, affect="EDGES")
        me = bpy.data.meshes.new("muesca"); bm.to_mesh(me); bm.free()
        m = bpy.data.objects.new("muesca", me); bpy.context.scene.collection.objects.link(m)
        z = z0 + (z1 - z0) * (0.62 + i * 0.075)
        m.data.transform(Matrix.Rotation(math.radians(14), 4, "Y"))
        m.data.transform(Matrix.Translation(Vector((cxy.x, cxy.y - radio * 0.96, z))))
        C.uv_punto(m, hierro[0], hierro[1], mat0)

todo = [x for x in bpy.context.scene.objects if x.type == "MESH"]
mn, mx = C.caja_de(todo)
C.render(renders, (mn + mx) / 2, max(mx - mn), vistas=(("34", (1.0, -1.3, 0.6)), ("frente", (0, -1, 0.08))))
C.unir(todo, "reliquias")
C.exportar(salida)
print("EXPORTADO", salida)
