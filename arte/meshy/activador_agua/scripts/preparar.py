# Activador de agua y conexiones (Meshy, 7/12/2026): separa los cuatro FBX de Pablo en piezas, las deja en `piezas/` (un GLB por pieza, origen en
# el centro de la base, frente hacia -Y de Blender = +Z de Godot) y MIDE con rayos lo que necesita el agua del juego para ir por dentro de cada
# pieza: la boca y el fondo del embudo, el caño, la sección del surco, la ranura y la entrada de la columna, el engranaje, el flotador, el
# cuenco de fuego y la polea. Escribe `piezas/medidas.json` (unidades del GLB, ejes de Godot: x, y arriba, z hacia la cámara).
#
#   blender --background --factory-startup --python preparar.py -- [<carpeta de renders>]
import os, sys, math, json, bpy
from mathutils import Vector, Matrix
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import comun_aa as A
C = A.C
g = A.g

args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
RENDERS = args[0] if args else ""
PIEZAS = os.path.join(A.AQUI, "..", "piezas")
os.makedirs(PIEZAS, exist_ok=True)
M = {}


def t3(v):
    return [r4(v.x), r4(v.z), r4(v.y)]


def r4(x):
    return round(float(x), 4)


def mover(obs, d):
    for x in obs:
        C.hornear(x)
        x.data.transform(Matrix.Translation(-d))


def nodo_en(ob, centro):
    """El objeto queda con su origen en `centro` (para girarlo o deslizarlo en el juego)."""
    C.hornear(ob)
    ob.data.transform(Matrix.Translation(-centro))
    ob.location = centro


def alturas(t, x0, x1, y0, y1, paso):
    """Mapa de alturas visto desde arriba: {(i, j): z}."""
    H = {}
    nx, ny = int((x1 - x0) / paso) + 1, int((y1 - y0) / paso) + 1
    for i in range(nx):
        for j in range(ny):
            p = A.rayo(t, (x0 + i * paso, y0 + j * paso, 5.0), (0, 0, -1))
            if p is not None:
                H[(i, j)] = p.z
    return H


def cuenco(t, mn, mx, paso=0.002):
    """Boca abierta hacia arriba (embudo, cuenco), que puede estar INCLINADA. Por ángulo, del centro hacia fuera, el perfil del fondo hasta
    la CRESTA del borde. El centro es el del anillo de crestas (se repite tres veces). El agua es horizontal: a un nivel L ocupa, en cada
    ángulo, hasta donde el fondo llega a L; rebosa por la cresta más baja."""
    zmax, zmin = -1e9, 1e9
    pts = []
    for i in range(int((mx.x - mn.x) / paso) + 1):
        for j in range(int((mx.y - mn.y) / paso) + 1):
            x, y = mn.x + i * paso, mn.y + j * paso
            p = A.rayo(t, (x, y, 5.0), (0, 0, -1))
            if p is not None:
                pts.append((x, y, p.z))
                zmax = max(zmax, p.z)
                zmin = min(zmin, p.z)
    # Primera idea del centro: lo alto visto desde arriba (la boca tapa el pie; lo bajo que asoma es el pie o el caño).
    alto_ = [p for p in pts if p[2] > zmin + (zmax - zmin) * 0.5]
    cx = sum(p[0] for p in alto_) / len(alto_); cy = sum(p[1] for p in alto_) / len(alto_)
    lim = max(mx.x - mn.x, mx.y - mn.y)
    zmin = min(p[2] for p in pts if math.hypot(p[0] - cx, p[1] - cy) < lim * 0.15)        # el fondo de la boca
    for vuelta in range(4):
        crestas, r_crestas, perfiles = [], [], []
        for k in range(36):
            a = math.radians(k * 10)
            r, alto, r_alto, prof = 0.0, -1e9, 0.0, []
            while r < lim:
                p = A.rayo(t, (cx + r * math.cos(a), cy + r * math.sin(a), 5.0), (0, 0, -1))
                if p is None:
                    break
                cerca_borde = alto > zmin + (zmax - zmin) * 0.55
                if cerca_borde and p.z < alto - 0.008 and r > r_alto + 0.004:
                    break
                if p.z > alto:
                    alto, r_alto = p.z, r
                prof.append((r, p.z))
                r += paso
            crestas.append(alto)
            r_crestas.append(r_alto)
            perfiles.append([q for q in prof if q[0] <= r_alto])
        if vuelta < 3:
            anillo = [(cx + r_crestas[k] * math.cos(math.radians(k * 10)), cy + r_crestas[k] * math.sin(math.radians(k * 10))) for k in range(36)]
            cx = sum(q[0] for q in anillo) / 36; cy = sum(q[1] for q in anillo) / 36
    print("CRESTAS", [round(c, 3) for c in crestas]); print("R_CRESTAS", [round(r, 3) for r in r_crestas])
    k_m = min(range(36), key=lambda k: crestas[k])                 # la cresta más baja: por ahí rebosa (el pico, si lo hay)
    fondo = min(z for prof in perfiles for _, z in prof)
    # perfiles por ángulo (cada 4 mm), en ejes de Godot: el ángulo k*10 grados se mide desde +X hacia +Y de Blender (= -Z de Godot)
    angs = [[[r4(rr), r4(z)] for rr, z in prof[::2]] + [[r4(prof[-1][0]), r4(prof[-1][1])]] for prof in perfiles]
    return {"centro": Vector((cx, cy, max(crestas))), "borde_alto": max(crestas), "rebosa_alto": crestas[k_m], "radio_boca": sorted(r_crestas)[18],
            "perfil": angs, "fondo": fondo, "muesca_ang": k_m * 10, "muesca_radio": r_crestas[k_m]}


def seccion(t, a, b, n=160):
    """Corte de un surco entre a y b (puntos en planta): devuelve fondo, labio, centro y anchos (interior a media altura, exterior)."""
    zs = []
    for k in range(n + 1):
        p = a.lerp(b, k / n)
        h = A.rayo(t, (p.x, p.y, 5.0), (0, 0, -1))
        zs.append((p, h.z if h is not None else None))
    con = [(p, z) for p, z in zs if z is not None]
    fondo = min(z for _, z in con[len(con) // 4: 3 * len(con) // 4])
    labio = max(z for _, z in con)
    medio = (fondo + labio) * 0.5
    # el canal: el tramo SEGUIDO bajo la media altura que contiene el punto más hondo del centro (fuera de los labios también baja)
    k0 = min(range(len(con) // 4, 3 * len(con) // 4), key=lambda k: con[k][1])
    i0 = k0
    while i0 > 0 and con[i0 - 1][1] < medio:
        i0 -= 1
    i1 = k0
    while i1 < len(con) - 1 and con[i1 + 1][1] < medio:
        i1 += 1
    dentro = [p for p, z in con[i0:i1 + 1]]
    cen = sum(dentro, Vector()) / len(dentro)
    return {"fondo": fondo, "labio": labio, "centro": cen, "ancho_int": (dentro[-1] - dentro[0]).length,
            "ancho_ext": (con[-1][0] - con[0][0]).length}


def foto(obs, nombre, vistas=(("34", (1.0, -1.3, 0.9)), ("frente", (0, -1, 0.15)), ("arriba", (0, -0.001, 1)))):
    if not RENDERS:
        return
    todos = [x for x in bpy.context.scene.objects if x.type == "MESH"]
    for x in todos:
        x.hide_render = x not in obs
    mn, mx = C.caja_de(obs)
    C.render(os.path.join(RENDERS, nombre), (mn + mx) / 2, max(mx - mn) * 1.15, vistas)


def borrar_resto(guardar):
    C.borrar([x for x in bpy.context.scene.objects if x.type == "MESH" and x not in guardar])


# =====================================================================================================================
# TALLER: embudo, columna con engranaje, flotador con cremallera
# =====================================================================================================================
o = A.importar("taller")
embudo, columna, flotador = A.piezas(o, 3)

# ---- EMBUDO ----
A.a_base(embudo)
t = A.bvh(embudo)
mn, mx = C.caja_de(embudo)
cu = cuenco(t, mn, mx)
# Caño (+X): rayos desde +X; la cara del caño es lo que más sale; su agujero, lo que queda hundido dentro de esa cara.
paso = 0.0015
caras = []
for j in range(int((mx.y - mn.y) / paso) + 1):
    for k in range(int((cu["fondo"] - mn.z) / paso) + 1):
        y, z = mn.y + j * paso, mn.z + k * paso
        p = A.rayo(t, (5.0, y, z), (-1, 0, 0))
        if p is not None:
            caras.append((y, z, p.x))
xs = max(c[2] for c in caras)
cara = [c for c in caras if c[2] > xs - 0.03]                       # lo que asoma del pie: el caño
cara_y = (min(c[0] for c in cara), max(c[0] for c in cara)); cara_z = (min(c[1] for c in cara), max(c[1] for c in cara))
agujero = [c for c in caras if cara_y[0] < c[0] < cara_y[1] and cara_z[0] < c[1] < cara_z[1] and c[2] < xs - 0.012]
if agujero:
    ay = sum(c[0] for c in agujero) / len(agujero)
    az0 = min(c[1] for c in agujero); az1 = max(c[1] for c in agujero)
else:
    ay = sum(cara_y) / 2; az0 = cara_z[0]; az1 = cara_z[1]
M["embudo"] = {
    "glb": "embudo.glb", "tam": t3(mx - mn), "ancho_planta": r4(max(mx.x - mn.x, mx.y - mn.y)),
    "boca_centro": g(cu["centro"]), "borde_alto": r4(cu["borde_alto"]), "rebosa_alto": r4(cu["rebosa_alto"]), "radio_boca": r4(cu["radio_boca"]),
    "fondo_alto": r4(cu["fondo"]), "perfil": cu["perfil"],
    "cano_salida": g(Vector((xs, ay, az0))), "cano_hueco_alto": r4(az1 - az0), "cano_hueco_ancho": r4(max(c[0] for c in agujero) - min(c[0] for c in agujero)) if agujero else 0.0,
}
print("EMBUDO", json.dumps({k: v for k, v in M["embudo"].items() if k != "perfil"}))
emb = A.unir(embudo, "embudo")
foto([emb], "embudo")
A.exportar([emb], os.path.join(PIEZAS, "embudo.glb"))

# ---- COLUMNA: cuerpo + engranaje aparte (gira sobre su eje X) ----
mnc, mxc = C.caja_de(columna)
eng_islas = [x for x in columna if (C.caja(x)[0] + C.caja(x)[1]).x / 2 > mnc.x + (mxc.x - mnc.x) * 0.62 and (C.caja(x)[0] + C.caja(x)[1]).z / 2 > (mnc.z + mxc.z) / 2]
cuerpo = [x for x in columna if x not in eng_islas]
entrada_isla = min(cuerpo, key=lambda x: (C.caja(x)[0] + C.caja(x)[1]).z / 2)
bmn, bmx = C.caja_de(cuerpo)
base = Vector(((bmn.x + bmx.x) / 2, (bmn.y + bmx.y) / 2, bmn.z))
mover(columna, base)
cuerpo_t = A.bvh(cuerpo)
bmn, bmx = C.caja_de(cuerpo)
# Ranura: mirando de frente (-Y), lo que queda hundido respecto a la cara.
paso = 0.0015
hondo = []
frente = []
for i in range(int((bmx.x - bmn.x) / paso) + 1):
    for k in range(int((bmx.z - bmn.z) / paso) + 1):
        x, z = bmn.x + i * paso, bmn.z + k * paso
        p = A.rayo(cuerpo_t, (x, -5.0, z), (0, 1, 0))
        if p is not None:
            frente.append((x, z, p.y))
ys = sorted(c[2] for c in frente if bmn.z + 0.3 * (bmx.z - bmn.z) < c[1] < bmn.z + 0.8 * (bmx.z - bmn.z))
cara_y = ys[len(ys) // 5]                              # la cara de delante (la mayoría de los rayos)
ranura = [c for c in frente if c[2] > cara_y + 0.012 and abs(c[0]) < (bmx.x - bmn.x) * 0.35 and c[1] > bmn.z + 0.08 * (bmx.z - bmn.z)]
rx0 = sorted(c[0] for c in ranura)[len(ranura) // 50]; rx1 = sorted(c[0] for c in ranura)[-len(ranura) // 50 - 1]
# Alto de la ranura: las filas en las que casi todo el ancho está hundido, y de ellas el tramo seguido más largo.
n_ancho = max(1, int((rx1 - rx0) / paso))
filas = {}
for c in ranura:
    if rx0 <= c[0] <= rx1:
        filas[round(c[1] / paso)] = filas.get(round(c[1] / paso), 0) + 1
buenas = sorted(k for k, n in filas.items() if n >= 0.7 * n_ancho)
mejor, actual = [], []
for k in buenas:
    actual = actual + [k] if actual and k == actual[-1] + 1 else [k]
    if len(actual) > len(mejor):
        mejor = actual
rz0, rz1 = mejor[0] * paso, mejor[-1] * paso
r_fondo = sorted(c[2] for c in ranura)[len(ranura) // 2]
# Entrada (abajo, delante): su boca es lo hundido dentro de su silueta.
emn, emx = C.caja(entrada_isla)
ent = [c for c in frente if emn.x < c[0] < emx.x and emn.z < c[1] < emx.z]
ent_cara = min(c[2] for c in ent)
ent_hueco = [c for c in ent if c[2] > ent_cara + 0.006]
if ent_hueco:
    ex = sum(c[0] for c in ent_hueco) / len(ent_hueco); ez = min(c[1] for c in ent_hueco)
    eh = max(c[1] for c in ent_hueco) - ez; ew = max(c[0] for c in ent_hueco) - min(c[0] for c in ent_hueco)
else:
    ex = (emn.x + emx.x) / 2; ez = emn.z; eh = emx.z - emn.z; ew = emx.x - emn.x
gmn, gmx = C.caja_de(eng_islas)
gc = (gmn + gmx) / 2
radio_eng = max(gmx.y - gmn.y, gmx.z - gmn.z) / 2
M["columna"] = {
    "glb": "columna.glb", "tam": t3(bmx - bmn), "alto": r4(bmx.z - bmn.z),
    "cara_delante": r4(-cara_y),
    "ranura_x": [r4(rx0), r4(rx1)], "ranura_y": [r4(rz0), r4(rz1)], "ranura_fondo": r4(-r_fondo),
    "entrada": g(Vector((ex, emn.y, ez))), "entrada_alto": r4(eh), "entrada_ancho": r4(ew),
    "engranaje_centro": g(gc), "engranaje_radio": r4(radio_eng), "engranaje_eje": "x",
}
print("COLUMNA", json.dumps(M["columna"]))
eng = A.unir(eng_islas, "engranaje")
cue = A.unir(cuerpo, "columna")
nodo_en(eng, gc)
foto([cue, eng], "columna")
A.exportar([cue, eng], os.path.join(PIEZAS, "columna.glb"))

# ---- FLOTADOR ----
A.a_base(flotador)
bloque = max(flotador, key=lambda x: (C.caja(x)[1] - C.caja(x)[0]).x)
barra = [x for x in flotador if x is not bloque]
fmn, fmx = C.caja(bloque)
cmn, cmx = C.caja_de(barra) if barra else (fmn, fmx)
M["flotador"] = {"glb": "flotador.glb", "bloque": t3(fmx - fmn), "bloque_alto": r4(fmx.z - fmn.z), "barra_arriba": r4(cmx.z),
                 "barra_ancho": r4(max(cmx.x - cmn.x, cmx.y - cmn.y)), "ancho": r4(max(fmx.x - fmn.x, fmx.y - fmn.y))}
print("FLOTADOR", json.dumps(M["flotador"]))
flo = A.unir(flotador, "flotador")
foto([flo], "flotador")
A.exportar([flo], os.path.join(PIEZAS, "flotador.glb"))

# =====================================================================================================================
# ACUEDUCTO: surco recto, codo y T
# =====================================================================================================================
o = A.importar("acueducto")
recto, codo, te = A.piezas(o, 3)

# ---- RECTO: venía girado en planta; se endereza a lo largo de X ----
ob = recto[0]
pts = [ob.matrix_world @ v.co for v in ob.data.vertices]
c0 = sum(pts, Vector()) / len(pts)
sxx = sum((p.x - c0.x) ** 2 for p in pts); syy = sum((p.y - c0.y) ** 2 for p in pts); sxy = sum((p.x - c0.x) * (p.y - c0.y) for p in pts)
ang = 0.5 * math.atan2(2 * sxy, sxx - syy)
A.girar_z(recto, -ang, c0)
A.a_base(recto)
t = A.bvh(recto)
mn, mx = C.caja_de(recto)
secs = [seccion(t, Vector((x, mn.y - 0.01, 0)), Vector((x, mx.y + 0.01, 0))) for x in (mn.x * 0.5, 0.0, mx.x * 0.5)]
s = secs[1]
M["surco_recto"] = {"glb": "surco_recto.glb", "largo": r4(mx.x - mn.x), "ancho_ext": r4(mx.y - mn.y), "fondo": r4(min(x["fondo"] for x in secs)),
                    "labio": r4(s["labio"]), "ancho_int": r4(s["ancho_int"]), "centro_z": r4(-s["centro"].y), "giro_meshy_grados": r4(math.degrees(ang))}
print("RECTO", json.dumps(M["surco_recto"]))
rec = A.unir(recto, "surco_recto")
foto([rec], "surco_recto")
A.exportar([rec], os.path.join(PIEZAS, "surco_recto.glb"))

# ---- CODO: brazos hacia +X y +Y de Blender (+X y -Z de Godot) ----
A.a_base(codo)
# Meshy sacó el brazo largo (+Y) torcido unos grados: se endereza (solo ese brazo, desde la curva) para que siga a los rectos.
t = A.bvh(codo)
mn, mx = C.caja_de(codo)
s_h = seccion(t, Vector((mx.x - 0.02, mn.y - 0.01, 0)), Vector((mx.x - 0.02, mx.y + 0.01, 0)))           # brazo horizontal (+X)
y_curva = s_h["centro"].y + 0.07
c1 = seccion(t, Vector((mn.x - 0.01, y_curva + 0.03, 0)), Vector((mx.x + 0.01, y_curva + 0.03, 0)))["centro"]
c2 = seccion(t, Vector((mn.x - 0.01, mx.y - 0.02, 0)), Vector((mx.x + 0.01, mx.y - 0.02, 0)))["centro"]
pend = (c2.x - c1.x) / max(c2.y - c1.y, 1e-4)
print("CODO torcido: %.2f grados" % math.degrees(math.atan(pend)))
for ob in codo:
    C.hornear(ob)
    for v in ob.data.vertices:
        if v.co.y > y_curva:
            v.co.x -= (v.co.y - y_curva) * pend
A.a_base(codo)
t = A.bvh(codo)
mn, mx = C.caja_de(codo)
s_y = seccion(t, Vector((mn.x - 0.01, mx.y - 0.012, 0)), Vector((mx.x + 0.01, mx.y - 0.012, 0)))   # cerca del extremo +Y: corta a lo ancho (X)
s_x = seccion(t, Vector((mx.x - 0.012, mn.y - 0.01, 0)), Vector((mx.x - 0.012, mx.y + 0.01, 0)))   # cerca del extremo +X: corta a lo ancho (Y)
# el corte cerca de +Y atraviesa solo el brazo vertical (está en x bajos); el de +X, solo el horizontal
esq = Vector((s_y["centro"].x, s_x["centro"].y, 0))
M["surco_codo"] = {"glb": "surco_codo.glb", "esquina": g(esq), "fin_x": r4(mx.x), "fin_menos_z": r4(-mx.y),
                   "brazo_x": r4(mx.x - esq.x), "brazo_z": r4(mx.y - esq.y), "fondo": r4(min(s_x["fondo"], s_y["fondo"])),
                   "labio": r4(s_x["labio"]), "ancho_int": r4((s_x["ancho_int"] + s_y["ancho_int"]) / 2), "tam": t3(mx - mn)}
print("CODO", json.dumps(M["surco_codo"]))
cod = A.unir(codo, "surco_codo")
foto([cod], "surco_codo")
A.exportar([cod], os.path.join(PIEZAS, "surco_codo.glb"))

# ---- T: barra a lo largo de X y brazo hacia +Y de Blender (-Z de Godot) ----
A.a_base(te)
t = A.bvh(te)
mn, mx = C.caja_de(te)
s_y = seccion(t, Vector((mn.x - 0.01, mx.y - 0.012, 0)), Vector((mx.x + 0.01, mx.y - 0.012, 0)))
s_x = seccion(t, Vector((mx.x - 0.012, mn.y - 0.01, 0)), Vector((mx.x - 0.012, mx.y + 0.01, 0)))
cruce = Vector((s_y["centro"].x, s_x["centro"].y, 0))
M["surco_t"] = {"glb": "surco_t.glb", "cruce": g(cruce), "fin_x": [r4(mn.x), r4(mx.x)], "fin_menos_z": r4(-mx.y),
                "fondo": r4(min(s_x["fondo"], s_y["fondo"])), "labio": r4(s_x["labio"]), "ancho_int": r4((s_x["ancho_int"] + s_y["ancho_int"]) / 2), "tam": t3(mx - mn)}
print("TE", json.dumps(M["surco_t"]))
tt = A.unir(te, "surco_t")
foto([tt], "surco_t")
A.exportar([tt], os.path.join(PIEZAS, "surco_t.glb"))

# =====================================================================================================================
# MECANISMOS: puente, cerrojo con pestillo aparte, cuenco de fuego
# =====================================================================================================================
o = A.importar("mecanismos")
puente, cerrojo, boca = A.piezas(o, 3)

# ---- PUENTE: el surco de encima va a lo largo de X; el de debajo pasa por el arco a lo largo de Y ----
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
                     "hueco_arco": r4(arco.z if arco is not None else 0.0), "centro_z": r4(-yc), "tam": t3(mx - mn)}
print("PUENTE", json.dumps({k: v for k, v in M["surco_puente"].items() if k != "perfil_fondo"}))
pu = A.unir(puente, "surco_puente")
foto([pu], "surco_puente")
A.exportar([pu], os.path.join(PIEZAS, "surco_puente.glb"))

# ---- CERROJO: placa detrás (+Y de Blender = -Z de Godot), pestillo que sale hacia +X; origen en el centro de la cara de atrás ----
pest = max(cerrojo, key=lambda x: (C.caja(x)[1] - C.caja(x)[0]).x / max((C.caja(x)[1] - C.caja(x)[0]).z, 1e-4))
resto = [x for x in cerrojo if x is not pest]
zocalo = min(resto, key=lambda x: (C.caja(x)[0] + C.caja(x)[1]).z / 2 if (C.caja(x)[1] - C.caja(x)[0]).length > 0.05 else 9)
rmn, rmx = C.caja_de(resto)
atras = Vector(((rmn.x + rmx.x) / 2, rmx.y, (rmn.z + rmx.z) / 2))
mover(cerrojo, atras)
rmn, rmx = C.caja_de(resto)
pmn, pmx = C.caja(pest)
placa = max(resto, key=lambda x: (C.caja(x)[1] - C.caja(x)[0]).z)
lmn, lmx = C.caja(placa)
zmn, zmx = C.caja(zocalo)
M["cerrojo"] = {"glb": "cerrojo.glb", "tam": t3(rmx - rmn), "alto": r4(rmx.z - rmn.z),
                "pestillo_centro": g((pmn + pmx) / 2), "pestillo_punta_x": r4(pmx.x), "pestillo_largo": r4(pmx.x - pmn.x),
                "pestillo_recorrido": r4(max(0.02, pmx.x - lmx.x + 0.004)), "boca": g(Vector(((zmn.x + zmx.x) / 2, (zmn.y + zmx.y) / 2, zmn.z)))}
print("CERROJO", json.dumps(M["cerrojo"]))
pe = A.unir([pest], "pestillo")
nodo_en(pe, (pmn + pmx) / 2)
ce = A.unir(resto, "cerrojo")
foto([ce, pe], "cerrojo")
A.exportar([ce, pe], os.path.join(PIEZAS, "cerrojo.glb"))

# ---- CUENCO DE FUEGO: escuadra detrás (+X); el pico hacia donde llega el surco ----
A.a_base(boca)
mn, mx = C.caja_de(boca)
vaso = max(boca, key=lambda x: (lambda d: d.x * d.y * d.z)(C.caja(x)[1] - C.caja(x)[0]))     # solo el cuenco (la escuadra lo taparía)
t = A.bvh([vaso])
cb = cuenco(t, *C.caja(vaso))
a = math.radians(cb["muesca_ang"])
pico = cb["centro"] + Vector((math.cos(a), math.sin(a), 0)) * cb["muesca_radio"]
ppico = A.rayo(t, (pico.x - math.cos(a) * 0.01, pico.y - math.sin(a) * 0.01, 5.0), (0, 0, -1))
M["cuenco_fuego"] = {"glb": "cuenco_fuego.glb", "tam": t3(mx - mn), "boca_centro": g(cb["centro"]), "borde_alto": r4(cb["borde_alto"]), "rebosa_alto": r4(cb["rebosa_alto"]),
                     "radio_boca": r4(cb["radio_boca"]), "fondo_alto": r4(cb["fondo"]), "perfil": cb["perfil"],
                     "pico": g(Vector((pico.x, pico.y, ppico.z if ppico else cb["borde_alto"]))), "pico_dir": g(Vector((math.cos(a), math.sin(a), 0))),
                     "dorso_x": r4(mx.x)}
print("CUENCO", json.dumps({k: v for k, v in M["cuenco_fuego"].items() if k != "perfil"}))
bo = A.unir(boca, "cuenco_fuego")
foto([bo], "cuenco_fuego")
A.exportar([bo], os.path.join(PIEZAS, "cuenco_fuego.glb"))

# =====================================================================================================================
# POLEA: rueda aparte (gira sobre su eje X)
# =====================================================================================================================
o = A.importar("polea")
(pol,) = A.piezas(o, 1)
A.a_base(pol)
rueda = max(pol, key=lambda x: (C.caja(x)[1] - C.caja(x)[0]).z if (C.caja(x)[1] - C.caja(x)[0]).x < 0.5 else 0)
resto = [x for x in pol if x is not rueda]
wmn, wmx = C.caja(rueda)
wc = (wmn + wmx) / 2
t = A.bvh([rueda])
garganta = A.rayo(t, (wc.x, wc.y, 5.0), (0, 0, -1))
mn, mx = C.caja_de(pol)
M["polea"] = {"glb": "polea.glb", "tam": t3(mx - mn), "rueda_centro": g(wc), "rueda_radio": r4(max(wmx.y - wmn.y, wmx.z - wmn.z) / 2),
              "garganta_radio": r4((garganta.z - wc.z) if garganta else (wmx.z - wc.z)), "rueda_eje": "x"}
print("POLEA", json.dumps(M["polea"]))
ru = A.unir([rueda], "rueda")
nodo_en(ru, wc)
so = A.unir(resto, "soporte")
foto([so, ru], "polea")
A.exportar([so, ru], os.path.join(PIEZAS, "polea.glb"))

with open(os.path.join(PIEZAS, "medidas.json"), "w", encoding="utf-8") as f:
    json.dump(M, f, ensure_ascii=False, indent=1)
print("OK medidas.json")
