# Arreglo del «Dungeon Trap Set» de Meshy para que se parezca al concepto de Pablo (3/12/2026):
#   · placa de pinchos: losa limpia (piedra con marco, de la textura de las reliquias) con 9 aros de hierro en cuadrícula 3 × 3 (copias del mejor aro);
#   · pincho: la misma forma, pero de hierro oscuro (se oscurece su zona de la textura);
#   · balsa: 6 tablones paralelos que cruzan los dos troncos (copias de un tablón suyo) en vez de 4 en cuadrícula.
# blender --background --factory-startup --python arreglar_trampas.py -- <glb> <textura_reliquias.png> <salida.glb> <prefijo_renders>
import sys, os, math, bpy, bmesh
from mathutils import Vector, Matrix
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import comun as C

args = sys.argv[sys.argv.index("--") + 1:]
glb, tex_rel, salida, renders = args
o = C.importar(glb)
mat0 = o.material_slots[0].material
img = [n.image for n in mat0.node_tree.nodes if n.type == "TEX_IMAGE"][0]
islas = C.separar(o)
grupos = C.grupos_planta(islas)
# la balsa es el grupo cuyo centro está más al +X+Y; el otro grupo es placa + pincho
cen = lambda g: sum(((a + b) / 2 for a, b in (C.caja(x) for x in g)), Vector()) / len(g)
grupos.sort(key=lambda g: cen(g).x + cen(g).y)
placa_g, balsa = grupos[0], grupos[-1]
pincho = [x for x in placa_g if (C.caja(x)[1].z - C.caja(x)[0].z) > 0.2 or C.caja(x)[1].z > 0.06]
placa = [x for x in placa_g if x not in pincho]
print("placa %d islas, pincho %d, balsa %d" % (len(placa), len(pincho), len(balsa)))

# ---------- PINCHO: hierro oscuro (se oscurece su zona de la textura) ----------
W, H = img.size
px = list(img.pixels)
marcado = bytearray(W * H)
def tri(a, b, c):
    xs = [p[0] for p in (a, b, c)]; ys = [p[1] for p in (a, b, c)]
    x0, x1 = max(0, int(min(xs)) - 1), min(W - 1, int(max(xs)) + 1)
    y0, y1 = max(0, int(min(ys)) - 1), min(H - 1, int(max(ys)) + 1)
    def lado(p, q, r): return (q[0] - p[0]) * (r[1] - p[1]) - (q[1] - p[1]) * (r[0] - p[0])
    area = lado(a, b, c)
    if abs(area) < 1e-9: return
    for y in range(y0, y1 + 1):
        for x in range(x0, x1 + 1):
            p = (x + 0.5, y + 0.5)
            w0, w1, w2 = lado(b, c, p), lado(c, a, p), lado(a, b, p)
            if (w0 >= -area * 0.02 and w1 >= -area * 0.02 and w2 >= -area * 0.02) if area > 0 else (w0 <= -area * 0.02 and w1 <= -area * 0.02 and w2 <= -area * 0.02):
                marcado[y * W + x] = 1
for ob in pincho:
    me = ob.data; uv = me.uv_layers.active.data
    for p in me.polygons:
        pts = [(uv[li].uv[0] * W, uv[li].uv[1] * H) for li in p.loop_indices]
        for k in range(1, len(pts) - 1):
            tri(pts[0], pts[k], pts[k + 1])
n_osc = 0
for i in range(W * H):
    if marcado[i]:
        r, g, b = px[i * 4], px[i * 4 + 1], px[i * 4 + 2]
        lum = 0.3 * r + 0.59 * g + 0.11 * b
        v = 0.06 + lum * 0.42          # hierro oscuro, conserva el martillado
        px[i * 4], px[i * 4 + 1], px[i * 4 + 2] = v, v * 1.02, v * 1.07
        n_osc += 1
img.pixels[:] = px
print("pincho: %d píxeles oscurecidos" % n_osc)

# ---------- PLACA: losa limpia + 9 aros ----------
pmn, pmx = C.caja_de(placa)
print("placa caja", tuple(round(v, 3) for v in pmn), tuple(round(v, 3) for v in pmx))
cand = []
for x in placa:
    a, b = C.caja(x); t = b - a
    if 0.05 < t.x < 0.11 and 0.05 < t.y < 0.11 and t.z < 0.05:
        cand.append(x)
cand.sort(key=lambda x: -len(x.data.vertices))
aro = cand[0]
ac = (C.caja(aro)[0] + C.caja(aro)[1]) / 2
tapa = [x for x in cand[1:] if ((C.caja(x)[0] + C.caja(x)[1]) / 2 - ac).length < 0.015]
print("aro: %d vértices, %d tapas, %d candidatos" % (len(aro.data.vertices), len(tapa), len(cand)))
plantilla = [C.copiar(aro)] + [C.copiar(t) for t in tapa]
for x in plantilla:
    C.hornear(x)
    x.data.transform(Matrix.Translation(-Vector((ac.x, ac.y, 0))))
amin_z = min(C.caja(x)[0].z for x in plantilla)
C.borrar(placa)
lado = min(pmx.x - pmn.x, pmx.y - pmn.y) * 0.98
alto = 0.05
cx, cy = (pmn.x + pmx.x) / 2, (pmn.y + pmx.y) / 2
z_sup = pmn.z + alto
bm = bmesh.new()
bmesh.ops.create_cube(bm, size=1.0)
bmesh.ops.scale(bm, vec=(lado, lado, alto), verts=bm.verts)
bmesh.ops.translate(bm, vec=(cx, cy, pmn.z + alto / 2), verts=bm.verts)
bmesh.ops.bevel(bm, geom=[e for e in bm.edges], offset=0.008, segments=2, affect="EDGES")
me = bpy.data.meshes.new("losa"); bm.to_mesh(me); bm.free()
losa = bpy.data.objects.new("losa", me); bpy.context.scene.collection.objects.link(losa)
mat_piedra = C.material_con_imagen("piedra_reliquias", tex_rel)
# el panel de piedra con marco de la textura de las reliquias: u 0.20–0.44, v (de abajo arriba) 0.22–0.53
C.caja_uv(losa, (0.205, 0.225, 0.435, 0.525), mat_piedra)
paso = lado * 0.29
# el FONDO del agujero: un disco negro dentro de cada aro (todo el disco a un píxel negro de la textura, lejos de cualquier isla)
negro = None
for yy in range(40, H - 40, 16):
    for xx in range(40, W - 40, 16):
        ok = True
        for dy in range(-12, 13, 4):
            for dx in range(-12, 13, 4):
                k = ((yy + dy) * W + (xx + dx)) * 4
                if px[k] + px[k + 1] + px[k + 2] > 0.03:
                    ok = False; break
            if not ok: break
        if ok:
            negro = ((xx + 0.5) / W, (yy + 0.5) / H); break
    if negro: break
print("negro de la textura en", negro)
amn, amx = C.caja(plantilla[0])
r_in = min(amx.x - amn.x, amx.y - amn.y) * 0.5 * 0.62
bm = bmesh.new()
bmesh.ops.create_cone(bm, cap_ends=True, segments=24, radius1=r_in, radius2=r_in, depth=0.03)
me = bpy.data.meshes.new("fondo"); bm.to_mesh(me); bm.free()
fondo = bpy.data.objects.new("fondo", me); bpy.context.scene.collection.objects.link(fondo)
C.uv_punto(fondo, negro[0], negro[1], mat0)
aros = []
for i in (-1, 0, 1):
    for j in (-1, 0, 1):
        for x in plantilla:
            c = C.copiar(x)
            c.data.transform(Matrix.Translation(Vector((cx + i * paso, cy + j * paso, z_sup - amin_z - 0.004))))
            aros.append(c)
        f = C.copiar(fondo)
        f.data.transform(Matrix.Translation(Vector((cx + i * paso, cy + j * paso, z_sup - 0.012))))
        aros.append(f)
C.borrar(plantilla + [fondo])
# el pincho venía montado sobre la esquina de la losa: se aparta a su sitio, al lado
smn, smx = C.caja_de(pincho)
sc = (smn + smx) / 2
destino = Vector((pmx.x + 0.14, cy - lado * 0.25, sc.z))
for x in pincho:
    C.hornear(x)
    x.data.transform(Matrix.Translation(destino - sc))
print("pincho apartado a", tuple(round(v, 3) for v in destino))
print("placa nueva: losa %.3f x %.3f, %d piezas de aro" % (lado, lado, len(aros)))

# ---------- BALSA: 6 tablones paralelos ----------
info = []
for x in balsa:
    a, b = C.caja(x); t = b - a
    info.append((x, a, b, t))
tablones = [it for it in info if it[3].x > 0.12 and it[3].y > 0.1 and it[3].z < 0.06]
troncos = [it for it in info if max(it[3].x, it[3].y) > 0.35]
print("balsa: %d tablones, %d troncos" % (len(tablones), len(troncos)))
eje_tronco = "x" if troncos[0][3].x > troncos[0][3].y else "y"
tmn, tmx = C.caja_de([it[0] for it in tablones])
# un tablón ENTERO (todas sus islas: cara de arriba, cantos, musgo), el de madera más marrón
def color_medio(ob):
    me = ob.data; uv = me.uv_layers.active.data
    s = [0.0, 0.0, 0.0]; n = 0
    for i in range(0, len(uv), 7):
        d = uv[i]
        x = min(W - 1, int(d.uv[0] * W)); y = min(H - 1, int(d.uv[1] * H)); k = (y * W + x) * 4
        s[0] += px[k]; s[1] += px[k + 1]; s[2] += px[k + 2]; n += 1
    return [v / max(n, 1) for v in s]
# los 4 tablones viejos van en cuadrícula 2 × 2 y se tocan: un tablón = las islas de UN cuadrante
tcx, tcy = (tmn.x + tmx.x) / 2, (tmn.y + tmx.y) / 2
cuadrantes = {}
for it in tablones:
    c = (it[1] + it[2]) / 2
    cuadrantes.setdefault((c.x > tcx, c.y > tcy), []).append(it[0])
def marron(g):
    r, gg, b = color_medio(max(g, key=lambda x: len(x.data.vertices)))
    return (r - gg) + (r - b) * 0.5
grupos_tab = sorted(cuadrantes.values(), key=marron, reverse=True)
print("tablones por cuadrante:", [len(g) for g in grupos_tab], "marrón:", [round(marron(g), 3) for g in grupos_tab])
piezas_tab = [C.copiar(x) for x in grupos_tab[0]]
for x in piezas_tab:
    C.hornear(x)
base = C.unir(piezas_tab, "tablon")
bmn, bmx = C.caja(base); bc = (bmn + bmx) / 2
base.data.transform(Matrix.Translation(-bc))
bt = bmx - bmn
# el tablón tiene que ir PERPENDICULAR a los troncos: su largo, en el eje que no es el del tronco
largo_actual = bt.x if eje_tronco == "y" else bt.y
largo_quiero = (tmx.y - tmn.y) if eje_tronco == "x" else (tmx.x - tmn.x)
ancho_total = (tmx.x - tmn.x) if eje_tronco == "x" else (tmx.y - tmn.y)
# girar si su largo va en el eje del tronco
largo_en_x = bt.x >= bt.y
if (eje_tronco == "x") == largo_en_x:
    base.data.transform(Matrix.Rotation(math.radians(90), 4, "Z"))
    bt = Vector((bt.y, bt.x, bt.z))
N = 6
hueco = 0.006
ancho_quiero = (ancho_total - hueco * (N - 1)) / N
if eje_tronco == "x":
    base.data.transform(Matrix.Diagonal((ancho_quiero / bt.x, largo_quiero * 1.06 / bt.y, 1.0, 1.0)))
else:
    base.data.transform(Matrix.Diagonal((largo_quiero * 1.06 / bt.x, ancho_quiero / bt.y, 1.0, 1.0)))
C.borrar([it[0] for it in tablones])
nuevos = []
for k in range(N):
    off = -ancho_total / 2 + ancho_quiero / 2 + k * (ancho_quiero + hueco)
    c = C.copiar(base)
    centro = Vector(((tmn.x + tmx.x) / 2, (tmn.y + tmx.y) / 2, bc.z))
    d = Vector((off, 0, 0)) if eje_tronco == "x" else Vector((0, off, 0))
    c.data.transform(Matrix.Translation(centro + d))
    nuevos.append(c)
C.borrar([base])
print("balsa nueva: %d tablones de %.3f de ancho" % (N, ancho_quiero))

todo = [x for x in bpy.context.scene.objects if x.type == "MESH"]
mn, mx = C.caja_de(todo)
C.render(renders, (mn + mx) / 2, max(mx - mn))
for nombre, g in (("placa", aros + [losa] + pincho), ("balsa", [x for x in todo if x in balsa or x in nuevos])):
    gm, gx = C.caja_de(g)
    for x in todo:
        x.hide_render = x not in g
    C.render(renders + "_" + nombre, (gm + gx) / 2, max(gx - gm))
for x in todo:
    x.hide_render = False
unido = C.unir(todo, "trampas")
C.exportar(salida)
print("EXPORTADO", salida)
