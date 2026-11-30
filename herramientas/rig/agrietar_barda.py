# Blender: versión AGRIETADA de la barda ya encajada (salida .blend de encajar_barda.py).
# Cada pieza se corta con N planos (perpendiculares a su lado más fino, por el centro con algo de azar) y los trozos se
# separan un poco hacia fuera y se tuercen unos grados: por las grietas se ve el pelo de debajo. Mismos nombres de pieza.
# uso: blender -b barda_encaje.blend -P agrietar_barda.py -- salida.glb [planos=3] [hueco=0.05] [giro_grados=4] [semilla=7]
import bpy, bmesh, sys, math, random
from mathutils import Vector, Matrix

args = sys.argv[sys.argv.index('--') + 1:]
SALIDA = args[0]
PLANOS = int(args[1]) if len(args) > 1 else 3
HUECO = float(args[2]) if len(args) > 2 else 0.05
GIRO = math.radians(float(args[3]) if len(args) > 3 else 4.0)
random.seed(int(args[4]) if len(args) > 4 else 7)

esc = bpy.context.scene
piezas = [esc.objects[n] for n in ('testera', 'lomera', 'flanquera') if n in esc.objects]


def agrietar(ob):
    me = ob.data
    mn = Vector((min(v.co.x for v in me.vertices), min(v.co.y for v in me.vertices), min(v.co.z for v in me.vertices)))
    mx = Vector((max(v.co.x for v in me.vertices), max(v.co.y for v in me.vertices), max(v.co.z for v in me.vertices)))
    centro = (mn + mx) / 2
    tam = mx - mn
    fino = min(range(3), key=lambda i: tam[i])            # eje más fino: los cortes lo contienen
    planos = []
    for k in range(PLANOS):
        ang = math.pi * (k + random.uniform(-0.25, 0.25)) / PLANOS
        n = Vector((0, 0, 0))
        ejes = [i for i in range(3) if i != fino]
        n[ejes[0]] = math.cos(ang); n[ejes[1]] = math.sin(ang)
        co = centro.copy()
        for i in ejes:
            co[i] += random.uniform(-0.15, 0.15) * tam[i]
        planos.append((co, n.normalized()))
    bm = bmesh.new(); bm.from_mesh(me)
    for co, n in planos:
        geom = bm.verts[:] + bm.edges[:] + bm.faces[:]
        res = bmesh.ops.bisect_plane(bm, geom=geom, dist=1e-6, plane_co=co, plane_no=n)
        cortadas = [e for e in res['geom_cut'] if isinstance(e, bmesh.types.BMEdge)]
        if cortadas:
            bmesh.ops.split_edges(bm, edges=cortadas)
    # trozo de cada cara = de qué lado de cada plano cae su centro
    def trozo(p):
        return tuple(int((p - co).dot(n) > 0) for co, n in planos)
    caras_de = {}
    for f in bm.faces:
        caras_de.setdefault(trozo(f.calc_center_median()), []).append(f)
    # cada trozo con sus propios vértices (los de la grieta quedan duplicados) y su desplazamiento
    uv = bm.loops.layers.uv.active
    nuevo = bmesh.new()
    uv2 = nuevo.loops.layers.uv.new('UVMap') if uv else None
    for t, caras in caras_de.items():
        c = sum((f.calc_center_median() for f in caras), Vector()) / len(caras)
        d = c - centro
        d[fino] = 0.0
        d = d.normalized() * HUECO if d.length > 1e-6 else Vector()
        eje = Vector((random.uniform(-1, 1), random.uniform(-1, 1), random.uniform(-1, 1))).normalized()
        m = Matrix.Translation(c + d) @ Matrix.Rotation(random.uniform(0.5, 1.0) * GIRO, 4, eje) @ Matrix.Translation(-c)
        mapa = {}
        for f in caras:
            vs = []
            for v in f.verts:
                if v.index not in mapa:
                    mapa[v.index] = nuevo.verts.new(m @ v.co)
                vs.append(mapa[v.index])
            try:
                nf = nuevo.faces.new(vs)
            except ValueError:
                continue
            nf.material_index = f.material_index
            nf.smooth = f.smooth
            if uv:
                for l_old, l_new in zip(f.loops, nf.loops):
                    l_new[uv2].uv = l_old[uv].uv
    bm.free()
    nuevo.normal_update()
    nuevo.to_mesh(me); nuevo.free(); me.update()
    print('AGRIETADA', ob.name, 'trozos', len(caras_de), 'vertices', len(me.vertices))


for p in piezas:
    bm0 = bmesh.new(); bm0.from_mesh(p.data); bm0.verts.index_update(); bm0.free()
    p.data.vertices.foreach_get  # (asegura índices)
    agrietar(p)
for o in esc.objects:
    o.select_set(o in piezas)
bpy.ops.export_scene.gltf(filepath=SALIDA, export_format='GLB', use_selection=True, export_animations=False,
                          export_skins=False, export_yup=True, export_image_format='JPEG', export_jpeg_quality=90)
bpy.ops.wm.save_as_mainfile(filepath=SALIDA.replace('.glb', '.blend'))
print('EXPORTADO', SALIDA)
