# Cofre raro: construye el modelo, hornea la textura, anima (cerrado, pestillo, abrir) y exporta arte/meshy/piezas/cofre_raro.glb.
#   blender --background --factory-startup --python herramientas/blender/cofre_raro/modelo.py -- <ruta.glb> [muestras] [resolución]
import bpy
import bmesh
import math
import os
import sys
import time

AQUI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, AQUI)
sys.path.insert(0, os.path.join(os.path.dirname(AQUI), 'bosque03'))
sys.dont_write_bytecode = True
from mathutils import Matrix, Vector, noise
import taller
import pintura
from medidas import *

ARG = sys.argv[sys.argv.index("--") + 1:]
SALIDA = ARG[0]
MUESTRAS = int(ARG[1]) if len(ARG) > 1 else 24
RES = int(ARG[2]) if len(ARG) > 2 else 2048
FPS = 60
# Para hornear sin que una parte oscurezca a la otra, la tapa y el pestillo se construyen apartados hacia arriba.
ALTO_TAPA, ALTO_PEST = 3.0, 6.0


def gpu():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    pr = bpy.context.preferences.addons['cycles'].preferences
    try:
        pr.compute_device_type = 'CUDA'
        pr.get_devices()
        for d in pr.devices:
            d.use = d.type == 'CUDA'
        if any(d.use for d in pr.devices):
            bpy.context.scene.cycles.device = 'GPU'
    except Exception as e:
        print('sin CUDA:', e)


def marca(ob, filo=1.0, fijo=0.0):
    """Atributos de pintura de un sólido. `filo` puede ser función de la posición."""
    a = ob.data.attributes.new('filo', 'FLOAT', 'POINT')
    b = ob.data.attributes.new('fijo', 'FLOAT', 'POINT')
    for i, v in enumerate(ob.data.vertices):
        a.data[i].value = filo(v.co) if callable(filo) else filo
        b.data[i].value = fijo
    return ob


def solido(p, verts, caras, mat, eje=0, bisel=0.005, seg=2, tono=None, filo=1.0, fijo=0.0, cortes=(), arista=None):
    bm = bmesh.new()
    canto = bm.faces.layers.float.new('canto')          # 1 en las caras del bisel: ahí va el filo claro
    vs = [bm.verts.new(v) for v in verts]
    for c in caras:
        bm.faces.new([vs[i] for i in c])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    for co, no in cortes:                               # se rebana lo que sobresale del plano y se tapa el corte
        bmesh.ops.bisect_plane(bm, geom=bm.verts[:] + bm.edges[:] + bm.faces[:], plane_co=co, plane_no=no, clear_outer=True)
        abiertos = [e for e in bm.edges if e.is_boundary]
        if abiertos:
            bmesh.ops.holes_fill(bm, edges=abiertos, sides=0)
            bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    if bisel > 0:
        hecho = bmesh.ops.bevel(bm, geom=[e for e in bm.edges if e.calc_face_angle(0.0) > 0.35], offset=bisel, segments=seg, profile=0.6,
                                affect='EDGES', clamp_overlap=True)
        for f in hecho['faces']:
            f[canto] = 1.0
    bm.normal_update()
    lit = arista or (lambda n: n.y < -0.3 and (n.z > 0.28 or n.x > 0.28))          # bordes de arriba y de la derecha de una cara de frente
    medias = [1.0 if v.link_faces and all(f[canto] > 0.5 for f in v.link_faces) and lit(v.normal) else 0.0 for v in bm.verts]
    o = [i for i in range(3) if i != eje]
    ob = p._mete(bm, Matrix.Identity(4), mat, lambda q: Vector((q[eje], q[o[0]], q[o[1]])), tono)
    if mat.startswith('metal'):
        a = ob.data.attributes.new('arista', 'FLOAT', 'POINT')                     # 1 en el lomo del bisel: ahí va el filo claro
        for i, v in enumerate(medias):
            a.data[i].value = v
    return marca(ob, filo, fijo)


CARAS8 = [(0, 1, 2, 3), (7, 6, 5, 4), (0, 4, 5, 1), (1, 5, 6, 2), (2, 6, 7, 3), (3, 7, 4, 0)]


def hexa8(p, v, mat, **kw):
    """Hexaedro: v[0..3] una cara (en orden) y v[4..7] la opuesta, vértice a vértice."""
    return solido(p, v, CARAS8, mat, **kw)


def caja(p, x0, x1, y0, y1, z0, z1, mat, **kw):
    return hexa8(p, [(x0, y0, z0), (x1, y0, z0), (x1, y1, z0), (x0, y1, z0), (x0, y0, z1), (x1, y0, z1), (x1, y1, z1), (x0, y1, z1)], mat, **kw)


def prisma(p, perfil, grosor_y, y, mat, **kw):
    """Silueta en (x, z) con grosor en Y."""
    n = len(perfil)
    vs = [(x, y - grosor_y / 2, z) for x, z in perfil] + [(x, y + grosor_y / 2, z) for x, z in perfil]
    caras = [tuple(range(n)), tuple(range(2 * n - 1, n - 1, -1))] + [(i, i + n, (i + 1) % n + n, (i + 1) % n) for i in range(n)]
    return solido(p, vs, caras, mat, **kw)


def aro(p, ext, hueco, y0, y1, mat, **kw):
    """Marco rectangular con hueco: ext y hueco = (x, z0, z1); grosor de y0 a y1."""
    def rect(r):
        x, z0, z1 = r
        return [(-x, z0), (x, z0), (x, z1), (-x, z1)]
    vs = [(x, y0, z) for x, z in rect(ext)] + [(x, y0, z) for x, z in rect(hueco)] + [(x, y1, z) for x, z in rect(ext)] + [(x, y1, z) for x, z in rect(hueco)]
    caras = []
    for i in range(4):
        j = (i + 1) % 4
        caras += [(i, j, 4 + j, 4 + i), (8 + i, 12 + i, 12 + j, 8 + j), (i, 8 + i, 8 + j, j), (4 + i, 4 + j, 12 + j, 12 + i)]
    return solido(p, vs, caras, mat, **kw)


def cambia(p, ob, mat, cuales):
    """Pinta con `mat` las caras de `ob` que cumplan `cuales(cara)`."""
    ob.data.materials.append(pintura.material(mat, p.imagen))
    i = len(ob.data.materials) - 1
    for f in ob.data.polygons:
        if cuales(f):
            f.material_index = i
    return ob


def dentro(p, ob):
    """Las caras que miran hacia el hueco del cuerpo, en madera oscura de interior."""
    return cambia(p, ob, 'int_c', lambda f: f.normal.x * f.center.x / 0.42 + f.normal.y * f.center.y / 0.22 < -0.35)


# Esquinas del alero y puntas de la cumbrera, matadas.
MATA_ALERO, MATA_CUMBRE = 0.030, 0.022
CORTES_ALERO = [(Vector((sx * (TAPA_BASE[0] - MATA_ALERO), sy * TAPA_BASE[1], 0)), Vector((sx, sy, 0)).normalized()) for sx in (-1, 1) for sy in (-1, 1)]
CORTES_CUMBRE = [(Vector((sx * (0.431 - MATA_CUMBRE), 0, CUMBRERA_Z)), Vector((sx, 0, 1)).normalized()) for sx in (-1, 1)]


def recortado(q):
    """Mete en la esquina matada del alero los puntos de las cintas que se quedarían flotando fuera."""
    sobra = abs(q.x) + abs(q.y) - (TAPA_BASE[0] + TAPA_BASE[1] - MATA_ALERO + 0.0012)
    if sobra <= 0 or q.z > 1.0:
        return q
    return Vector((q.x - math.copysign(sobra / 2, q.x), q.y - math.copysign(sobra / 2, q.y), q.z))


def gasto(p, a, b, n1, d1, n2, d2, ancho=0.009, roto=0.34, esquinas=(False, False), bisel=0.0048):
    """Canto gastado: una cinta de madera clara, irregular y a trozos, a caballo de la arista a-b. `n` = normal de cada cara,
    `d` = dirección dentro de la cara alejándose de la arista. En las `esquinas` se ensancha."""
    a, b, n1, d1, n2, d2 = (Vector(v).normalized() if i > 1 else Vector(v) for i, v in enumerate((a, b, n1, d1, n2, d2)))
    largo = (b - a).length
    n = max(3, int(largo / 0.011))
    fase = p.rnd.uniform(0, 100)
    nm = (n1 + n2).normalized()
    filas = []
    for i in range(n + 1):
        t = i / n
        e = a.lerp(b, t)
        esq = 0.0
        if esquinas[0]:
            esq = max(esq, 1.0 - t * largo / 0.06)
        if esquinas[1]:
            esq = max(esq, 1.0 - (1.0 - t) * largo / 0.06)
        v1 = noise.noise(Vector((t * largo * 34 + fase, 0.3, 0.0))) + noise.noise(Vector((t * largo * 110 + fase, 4.0, 0.0))) * 0.6
        v2 = noise.noise(Vector((t * largo * 34 + fase + 7, 2.3, 0.0))) + noise.noise(Vector((t * largo * 110 + fase, 9.0, 0.0))) * 0.6
        hay = esq > 0 or noise.noise(Vector((t * largo * 16 + fase, 7.7, 0.0))) > roto - 0.55
        w1 = ancho * max(0.12, 0.55 + v1) * (1 + 0.55 * esq)
        w2 = ancho * max(0.12, 0.50 + v2) * (1 + 0.55 * esq)
        eps = 0.0009 + 0.0009 * min(1.0, max(0.0, esq))
        filas.append((hay, [e + d1 * (bisel * 0.8 + w1) + n1 * eps, e + (d1 + d2) * bisel * 0.27 + nm * eps * 1.6,
                            e + d2 * (bisel * 0.8 + w2) + n2 * eps]))
    bm = bmesh.new()
    hechas = 0
    for (h0, p0), (h1, p1) in zip(filas, filas[1:]):
        if not (h0 and h1):
            continue
        v0 = [bm.verts.new(recortado(q)) for q in p0]
        v1 = [bm.verts.new(recortado(q)) for q in p1]
        for k in range(2):
            c = [v0[k], v1[k], v1[k + 1], v0[k + 1]]
            if (c[1].co - c[0].co).cross(c[3].co - c[0].co).dot(n1 if k == 0 else n2) < 0:
                c.reverse()
            bm.faces.new(c)
            hechas += 1
    if not hechas:
        bm.free()
        return
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=0.0002)
    marca(p._mete(bm, Matrix.Identity(4), 'gasto', lambda q: q.copy()), 0.0)


def mancha(p, sx, sy):
    """Gastado de una esquina del alero: un filo irregular que baja por el chaflán, sin pasar del ancho."""
    X, Y, c = TAPA_BASE[0], TAPA_BASE[1], MATA_ALERO
    n = Vector((sx, sy, 0)).normalized()
    largo = Vector((-sx, sy, 0)).normalized()                         # por la cara del chaflán
    gasto(p, (sx * (X - c / 2), sy * (Y - c / 2), TAPA_BASE[2] + 0.001), (sx * (X - c / 2), sy * (Y - c / 2), TAPA_ALERO[2] - 0.001),
          n, largo, n, -largo, ancho=0.0058, roto=0.0, bisel=0.0012)


def cantos_tapa(p):
    """Los cantos gastados de aleros, limas y esquinas de la tapa."""
    niveles = [TAPA_ALERO, TAPA_MEDIO, TAPA_CUMBRE]
    Xb, Yb, Zb = TAPA_BASE
    Xa, Ya, Za = TAPA_ALERO
    for sx in (-1, 1):
        for sy in (-1, 1):
            for k, ((X0, Y0, Z0), (X1, Y1, Z1)) in enumerate(zip(niveles, niveles[1:])):      # limas
                ns = Vector((0, sy * (Z1 - Z0), Y0 - Y1))
                ne = Vector((sx * (Z1 - Z0), 0, X0 - X1))
                gasto(p, (sx * X0, sy * Y0, Z0), (sx * X1, sy * Y1, Z1), ns, (-sx, 0, 0), ne, (0, -sy, 0),
                      ancho=0.0068, roto=0.14, esquinas=(k == 0, False))
            mancha(p, sx, sy)                                               # esquina vertical del faldón
        (X1, Y1, Z1) = TAPA_MEDIO
        # testero: alero y canto de abajo
        for y0, y1, e in ((-Ya, 0.0, (True, False)), (0.0, Ya, (False, True))):
            gasto(p, (sx * Xa, y0, Za), (sx * Xa, y1, Za), (sx, 0, 0), (0, 0, -1), (sx * (Z1 - Za), 0, Xa - X1), (-(Xa - X1), 0, 0) if sx > 0 else (Xa - X1, 0, 0),
                  ancho=0.0034, roto=0.62, esquinas=e)
            gasto(p, (sx * Xb, y0, Zb), (sx * Xb, y1, Zb), (sx, 0, 0), (0, 0, 1), (0, 0, -1), (-sx, 0, 0), ancho=0.0028, roto=0.68, esquinas=e)
    for sy in (-1, 1):
        (X1, Y1, Z1) = TAPA_MEDIO
        ns = Vector((0, sy * (Z1 - Za), Ya - Y1))
        arriba = Vector((0, -sy * (Ya - Y1), Z1 - Za))
        for x0, x1, e in ((-Xa, 0.0, (True, False)), (0.0, Xa, (False, True))):
            gasto(p, (x0, sy * Ya, Za), (x1, sy * Ya, Za), (0, sy, 0), (0, 0, -1), ns, arriba, ancho=0.0038, roto=0.58, esquinas=e)
            gasto(p, (x0, sy * Yb, Zb), (x1, sy * Yb, Zb), (0, sy, 0), (0, 0, 1), (0, 0, -1), (0, -sy, 0), ancho=0.0028, roto=0.70, esquinas=e)


def revolucion(p, centro, eje, perfil, lados, mat, plano=False, **kw):
    """Cuerpo de revolución: perfil = [(radio, altura sobre el eje)], cerrado por los dos extremos."""
    eje = Vector(eje).normalized()
    u = eje.orthogonal().normalized()
    w = eje.cross(u)
    c = Vector(centro)
    vs, caras = [], []
    for r, h in perfil:
        for i in range(lados):
            t = taller.TAU * (i + 0.5) / lados
            vs.append(c + eje * h + (u * math.cos(t) + w * math.sin(t)) * r)
    for k in range(len(perfil) - 1):
        for i in range(lados):
            a, b = k * lados + i, k * lados + (i + 1) % lados
            caras.append((a, b, b + lados, a + lados))
    caras.append(tuple(reversed(range(lados))))
    caras.append(tuple(range((len(perfil) - 1) * lados, len(perfil) * lados)))
    ob = solido(p, vs, caras, mat, bisel=0.0, **kw)
    if plano:
        for f in ob.data.polygons:
            f.use_smooth = False
    return ob


# ------------------------------------------------------------------------------------------------ cuerpo
def cuerpo(p):
    g = 0.036                                                        # grosor de pared
    for cortes, costados in (([PARED_Z0, 0.182, 0.240, PARED_Z1], False), ([PARED_Z0, 0.141, 0.192, 0.242, PARED_Z1], True)):
        for a, b in zip(cortes, cortes[1:]):
            (X0, Y0), (X1, Y1) = pared(a), pared(b)
            for s in (-1, 1):
                if not costados:        # frente y espalda (a lo largo de X)
                    ob = hexa8(p, [(-X0, s * Y0, a), (X0, s * Y0, a), (X1, s * Y1, b), (-X1, s * Y1, b),
                              (-X0 + g, s * (Y0 - g), a), (X0 - g, s * (Y0 - g), a), (X1 - g, s * (Y1 - g), b), (-X1 + g, s * (Y1 - g), b)],
                          'miel', eje=0, filo=0.6)
                else:                   # costados (a lo largo de Y)
                    ob = hexa8(p, [(s * X0, -Y0, a), (s * X0, Y0, a), (s * X1, Y1, b), (s * X1, -Y1, b),
                              (s * (X0 - g), -Y0 + g, a), (s * (X0 - g), Y0 - g, a), (s * (X1 - g), Y1 - g, b), (s * (X1 - g), -Y1 + g, b)],
                          'miel', eje=1, filo=0.6)
                dentro(p, ob)
    # suelo de tablas
    ys = [-0.158, -0.053, 0.053, 0.158]
    for y0, y1 in zip(ys, ys[1:]):
        caja(p, -0.358, 0.358, y0, y1, 0.096, 0.122, 'int_c', eje=0, filo=0.1)
    # listones de esquina: en L hacia dentro, sobresalen un poco
    z0, z1 = PARED_Z0 - 0.002, MARCO_Z0 + 0.004
    (X0, Y0), (X1, Y1) = pared(z0), pared(z1)
    for sx in (-1, 1):
        for sy in (-1, 1):
            def q(X, Y, z, dx, dy):
                return (sx * (X + dx), sy * (Y + dy), z)
            e, ax, ay = 0.010, 0.072, 0.058
            ob = hexa8(p, [q(X0, Y0, z0, -ax, -ay), q(X0, Y0, z0, e, -ay), q(X0, Y0, z0, e, e), q(X0, Y0, z0, -ax, e),
                      q(X1, Y1, z1, -ax, -ay), q(X1, Y1, z1, e, -ay), q(X1, Y1, z1, e, e), q(X1, Y1, z1, -ax, e)], 'miel', eje=2, bisel=0.008)
            dentro(p, ob)
    # marco del borde: cuatro tablas a inglete
    a = 0.056
    X, Y = MARCO_X, MARCO_Y
    for s in (-1, 1):
        v = [(-X, s * Y), (X, s * Y), (X - a, s * (Y - a)), (-X + a, s * (Y - a))]
        hexa8(p, [(x, y, MARCO_Z0) for x, y in v] + [(x, y, MARCO_Z1) for x, y in v], 'miel', eje=0, bisel=0.008)
        v = [(s * X, -Y), (s * X, Y), (s * (X - a), Y - a), (s * (X - a), -Y + a)]
        hexa8(p, [(x, y, MARCO_Z0) for x, y in v] + [(x, y, MARCO_Z1) for x, y in v], 'miel', eje=1, bisel=0.008)
    # patines con las puntas hacia arriba
    medio = [(0.0, 0.0), (0.335, 0.0), (0.385, 0.010), (0.428, 0.036), (0.456, 0.067), (0.457, 0.084), (0.443, 0.097), (0.425, 0.098),
             (0.390, 0.089), (0.345, 0.086), (0.295, 0.085)]
    perfil = [(x, z) for x, z in medio] + [(-x, z) for x, z in reversed(medio[1:])]
    for s in (-1, 1):
        prisma(p, perfil, 0.094, s * PATIN_Y, 'patin', eje=0, bisel=0.009, seg=1)
    # tacos
    for sx in (-1, 1):
        for sy in (-1, 1):
            x = sx * TACO_X
            prisma(p, [(x - 0.042, 0.058), (x + 0.042, 0.058), (x + 0.035, 0.119), (x - 0.035, 0.119)], 0.074, sy * 0.182, 'miel', eje=2, bisel=0.007)
    # placa del frente con la gema: gruesa y de cantos redondeados; la gema llena el hueco
    aro(p, (0.047, 0.218, 0.354), (0.027, 0.243, 0.331), -0.2618, -0.222, 'metal', bisel=0.0075, filo=0.55, arista=lambda n: n.y < -0.3 and n.z > 0.28)
    caja(p, -0.030, 0.030, -0.240, -0.222, 0.240, 0.334, 'metal_o', bisel=0.0, filo=0.0)
    caja(p, -0.0255, 0.0255, -0.2700, -0.236, 0.2458, 0.3283, 'cofre_raro_gema', bisel=0.006, seg=2)
    # mitad fija de las bisagras: los dos tramos de fuera del cilindro y su pletina
    y, z = BISAGRA[1], BISAGRA[2]
    for s in (-1, 1):
        x = s * BISAGRA_X
        for t in (-1, 1):
            revolucion(p, (x + t * 0.046, y, z), (t, 0, 0), [(0.024, -0.022), (0.030, -0.018), (0.030, 0.018), (0.023, 0.022), (0.011, 0.025)], 14, 'remache_l')
        caja(p, x - 0.058, x + 0.058, 0.228, 0.246, 0.292, 0.346, 'metal_o', bisel=0.003)


# ------------------------------------------------------------------------------------------------ tapa
def tapa(p):
    B, A, M, C = TAPA_BASE, TAPA_ALERO, TAPA_MEDIO, TAPA_CUMBRE

    def mete(nivel, d, dz=0.0):
        X, Y, Z = nivel
        return (X - d, Y - d, Z - dz)

    def banda(n0, n1, mat, grosor0, grosor1, filo_borde, filo_medio, fijo=0.0, faldon=False, tono=None):
        """Un anillo de cuatro tablas a inglete entre dos niveles. `n0`/`n1` = (X, Y, Z) de fuera; `grosor*` = (hacia dentro, hacia abajo)."""
        (X0, Y0, Z0), (X1, Y1, Z1) = n0, n1
        xi0, yi0, zi0 = mete(n0, *grosor0)
        xi1, yi1, zi1 = mete(n1, *grosor1)
        for s in (-1, 1):
            # pendiente delantera / trasera
            hexa8(p, [(-X0, s * Y0, Z0), (X0, s * Y0, Z0), (X1, s * Y1, Z1), (-X1, s * Y1, Z1),
                      (-xi0, s * yi0, zi0), (xi0, s * yi0, zi0), (xi1, s * yi1, zi1), (-xi1, s * yi1, zi1)],
                  mat, eje=0, bisel=0.004, cortes=CORTES_ALERO, filo=lambda q, a=X1: filo_borde if (abs(q.x) > a - 0.03 or faldon) else filo_medio, fijo=fijo,
                  tono=None if tono is None else tono + 0.08 * s)
            # testero
            hexa8(p, [(s * X0, -Y0, Z0), (s * X0, Y0, Z0), (s * X1, Y1, Z1), (s * X1, -Y1, Z1),
                      (s * xi0, -yi0, zi0), (s * xi0, yi0, zi0), (s * xi1, yi1, zi1), (s * xi1, -yi1, zi1)],
                  mat if mat != 'azul' else 'azul_f', eje=1, bisel=0.004, cortes=CORTES_ALERO, filo=filo_borde * 0.6, fijo=fijo, tono=tono)

    # azul: faldón (su canto de abajo es el marco azul que se ve al abrir) y dos tablas por pendiente
    banda(B, A, 'azul', (0.037, 0.0), (0.037, 0.0), 0.7, 0.55, faldon=True, tono=0.12)
    banda(A, M, 'azul', (0.024, 0.002), (0.022, 0.012), 0.5, 0.3, tono=0.80)
    banda(M, C, 'azul', (0.022, 0.012), (0.018, 0.022), 0.5, 0.2, tono=0.38)
    # forro de madera (se ve el hueco al abrir): pendientes de ancho fijo y dos testeros planos
    lomo = [(B[1] - 0.035, 0.371), (A[1] - 0.035, A[2] - 0.004), (0.176, 0.436), (M[1] - 0.022, M[2] - 0.012), (C[1] - 0.018, C[2] - 0.022)]
    g, xf = 0.012, 0.415
    for (y0, z0), (y1, z1) in zip(lomo, lomo[1:]):
        for sg in (-1, 1):
            hexa8(p, [(-xf, sg * y0, z0), (xf, sg * y0, z0), (xf, sg * y1, z1), (-xf, sg * y1, z1),
                      (-xf, sg * (y0 - g), z0 - 0.003), (xf, sg * (y0 - g), z0 - 0.003), (xf, sg * (y1 - g), z1 - 0.008), (-xf, sg * (y1 - g), z1 - 0.008)],
                  'int_t', eje=0, bisel=0.0045, filo=0.3, fijo=1.0)
    yc, zc = lomo[-1]
    caja(p, -xf, xf, -yc - 0.004, yc + 0.004, zc - 0.012, zc + 0.002, 'int_t', eje=0, fijo=1.0, filo=0.1)
    # testeros por dentro, en tablas tumbadas
    for sg in (-1, 1):
        for (y0, z0), (y1, z1) in zip(lomo, lomo[1:]):
            hexa8(p, [(sg * 0.412, -y0, z0), (sg * 0.412, y0, z0), (sg * 0.412, y1, z1), (sg * 0.412, -y1, z1),
                      (sg * 0.430, -y0 + 0.012, z0), (sg * 0.430, y0 - 0.012, z0), (sg * 0.430, y1 - 0.012, z1), (sg * 0.430, -y1 + 0.012, z1)],
                  'int_t', eje=1, bisel=0.004, filo=0.25, fijo=1.0)
    for sg in (-1, 1):          # marco de madera en la boca, a ras, que cierra el hueco entre el forro y el faldón azul
        caja(p, min(sg * 0.408, sg * 0.464), max(sg * 0.408, sg * 0.464), -0.212, 0.156, 0.366, 0.382, 'int_r', eje=1, bisel=0.005, fijo=1.0, filo=0.7)
    # travesaños de la tapa (de delante atrás, al ras del hueco) y el listón del lado de la bisagra
    for s in (-1, 1):
        caja(p, s * 0.268 - 0.033, s * 0.268 + 0.033, -0.212, 0.212, 0.3635, 0.386, 'int_r', eje=1, bisel=0.006, fijo=1.0, filo=0.7)
    caja(p, -0.462, 0.462, 0.156, 0.212, 0.366, 0.388, 'int_r', eje=0, bisel=0.006, fijo=1.0, filo=0.7)
    # cumbrera celeste: una tabla con el lomo redondeado
    perfil = [(-0.056, 0.546), (-0.045, 0.565), (-0.024, CUMBRERA_Z), (0.024, CUMBRERA_Z), (0.045, 0.565), (0.056, 0.546), (0.030, 0.536), (-0.030, 0.536)]
    X = 0.431
    n = len(perfil)
    vs = [(-X, y, z) for y, z in perfil] + [(X, y, z) for y, z in perfil]
    caras = [tuple(range(n)), tuple(range(2 * n - 1, n - 1, -1))] + [(i, i + n, (i + 1) % n + n, (i + 1) % n) for i in range(n)]
    solido(p, vs, caras, 'celeste', eje=0, bisel=0.006, filo=0.18, cortes=CORTES_CUMBRE)
    cantos_tapa(p)
    # correas y remaches
    for s in (-1, 1):
        correa(p, s * CORREA_X)
    # chapa del cierre con sus dos remaches
    caja(p, -0.069, 0.069, -0.2608, -0.238, 0.329, 0.419, 'metal', bisel=0.0085, filo=0.55)
    for s in (-1, 1):
        revolucion(p, (s * 0.051, -0.2615, 0.393), (0, -1, 0), [(0.0125, -0.002), (0.0115, 0.004), (0.006, 0.008)], 12, 'remache_l')
        revolucion(p, (s * 0.061, -0.2615, 0.340), (0, -1, 0), [(0.005, -0.002), (0.004, 0.002)], 8, 'remache')
    # medio cilindro de la bisagra que va con la tapa, y su pletina
    y, z = BISAGRA[1], BISAGRA[2]
    for s in (-1, 1):
        x = s * BISAGRA_X
        revolucion(p, (x, y, z), (1, 0, 0), [(0.024, -0.023), (0.0295, -0.020), (0.0295, 0.020), (0.024, 0.023)], 14, 'remache_l')
        caja(p, x - 0.058, x + 0.058, 0.206, 0.250, 0.3505, 0.360, 'metal', bisel=0.0028, filo=0.6)


# Cara de dentro de la correa, de delante a atrás, en (y, z): es el perfil del tejado (faldón, dos pendientes y cumbrera).
CORREA = [(-0.2462, 0.336), (-0.2462, 0.3998), (-0.1468, 0.4828), (-0.060, 0.5462), (-0.045, 0.5648), (-0.023, 0.5732),
          (0.023, 0.5732), (0.045, 0.5648), (0.060, 0.5462), (0.1468, 0.4828), (0.2462, 0.3998), (0.2462, 0.352)]
GRUESO = 0.0212


def correa(p, x):
    n = len(CORREA)
    dentro_ = [Vector(q) for q in CORREA]
    fuera = []
    for i, q in enumerate(dentro_):
        ds = [(dentro_[j + 1] - dentro_[j]).normalized() for j in (i - 1, i) if 0 <= j < n - 1]
        ns = [Vector((-d.y, d.x)) for d in ds]                   # normal hacia fuera (recorrido por arriba)
        m = sum(ns, Vector((0, 0))).normalized()
        fuera.append(q + m * (GRUESO / max(m.dot(ns[0]), 0.5)))
    vs = []
    for i in range(n):
        ancho = 0.111 if CORREA[i][1] < 0.43 else 0.101          # algo más ancha abajo
        for sx in (-1, 1):
            vs.append((x + sx * ancho / 2, fuera[i].x, fuera[i].y))
            vs.append((x + sx * ancho / 2, dentro_[i].x, dentro_[i].y))
    caras = []
    for i in range(n - 1):
        a, b = i * 4, (i + 1) * 4          # 0 fuera-izq, 1 dentro-izq, 2 fuera-der, 3 dentro-der
        caras += [(a, b, b + 2, a + 2), (a + 1, a + 3, b + 3, b + 1), (a, a + 1, b + 1, b), (a + 2, b + 2, b + 3, a + 3)]
    caras += [(0, 2, 3, 1), ((n - 1) * 4, (n - 1) * 4 + 1, (n - 1) * 4 + 3, (n - 1) * 4 + 2)]
    ob = solido(p, vs, caras, 'correa', eje=1, bisel=0.006, filo=1.0)
    cambia(p, ob, 'correa_l', lambda f: abs(f.normal.x) > 0.9)       # los lados, en sombra
    lp = ob.data.attributes['lp']
    for i, v in enumerate(ob.data.vertices):
        q = Vector((v.co.y, v.co.z - p.m.translation.z))
        mejor, recorrido, largo = None, 0.0, 0.0
        for a, b in zip(dentro_, dentro_[1:]):
            d = b - a
            t = min(max((q - a).dot(d) / d.length_squared, 0.0), 1.0)
            dist = (q - a - d * t).length
            if mejor is None or dist < mejor:
                mejor, recorrido = dist, largo + d.length * t
            largo += d.length
        lp.data[i].vector = (recorrido + 3.0 * x, v.co.x, 0.0)
    canto = ob.data.attributes['canto']
    for f in ob.data.polygons:
        if abs(f.normal.x) < 0.3 and f.center.z - (ALTO_TAPA if f.center.z > 1.5 else 0.0) > 0.37:
            canto.data[f.index].value = 0.0                          # sin rayas claras a través de la correa
    # dos remaches delante y uno detrás, asentados sobre la cara de fuera
    d, base = Vector((0.0998, 0.0830)).normalized(), Vector((-0.2462, 0.3998))
    ny = Vector((-d.y, d.x))
    for y, s in ((-0.2350, -1), (-0.1715, -1), (0.2000, 1)):
        t = (-abs(y) - base.x - ny.x * GRUESO) / d.x
        q = base + d * t + ny * GRUESO
        remache(p, Vector((x, -s * q.x if s > 0 else q.x, q.y)), Vector((0, -s * ny.x if s > 0 else ny.x, ny.y)))


def remache(p, c, nor):
    """Casquete abombado (alto ≈ 0,3 del diámetro). El color, la sombra de abajo y la estrella van pintados (material `domo`)."""
    nor = nor.normalized()
    u = Vector((1, 0, 0))
    w = nor.cross(u).normalized()
    if w.z < 0:
        w = -w
    N, R = 24, 0.0240
    perfil = [(1.0, -0.0030), (1.0, 0.0022), (0.95, 0.0062), (0.82, 0.0100), (0.62, 0.0127), (0.38, 0.0142), (0.16, 0.0148)]
    vs = []
    for r, h in perfil:
        vs += [c + nor * h + (u * math.cos(taller.TAU * i / N) + w * math.sin(taller.TAU * i / N)) * (r * R) for i in range(N)]
    vs.append(c + nor * 0.0150)
    caras = []
    for k in range(len(perfil) - 1):
        caras += [(k * N + i, k * N + (i + 1) % N, (k + 1) * N + (i + 1) % N, (k + 1) * N + i) for i in range(N)]
    ult = (len(perfil) - 1) * N
    caras += [(ult + i, ult + (i + 1) % N, len(vs) - 1) for i in range(N)]
    caras.append(tuple(reversed(range(N))))
    ob = solido(p, vs, caras, 'domo', bisel=0.0, filo=0.0)
    centro = p.m @ c
    a, b = ob.data.attributes.new('du', 'FLOAT', 'POINT'), ob.data.attributes.new('dv', 'FLOAT', 'POINT')
    for i, v in enumerate(ob.data.vertices):
        a.data[i].value = (v.co - centro).dot(u) / R
        b.data[i].value = (v.co - centro).dot(w) / R


# ------------------------------------------------------------------------------------------------ pestillo
def pestillo(p):
    """Marco grueso con hueco, construido colgando de su eje (cerrado), con el taco que lo une a la chapa."""
    x0, y0, z0 = PEST_CERRADO['pos']
    aro(p, (0.0515, z0 - 0.149, z0), (0.030, z0 - 0.124, z0 - 0.032), y0 - 0.009, y0 + 0.009, 'metal_c', bisel=0.0056, filo=0.3)
    aro(p, (0.0312, z0 - 0.1252, z0 - 0.0308), (0.0262, z0 - 0.1202, z0 - 0.0358), y0 - 0.0072, y0 + 0.0078, 'metal_o', bisel=0.0, filo=0.0)
    caja(p, 0.030, 0.050, y0 + 0.006, y0 + 0.056, z0 - 0.030, z0 - 0.006, 'metal', bisel=0.0045, filo=0.7)


# ------------------------------------------------------------------------------------------------ montaje
def degradado_gema(ob):
    """La gema no se hornea: lleva una imagen pequeña propia, clara arriba. Columnas: cara, bisel de arriba, biseles de lado, bisel de abajo."""
    def rgb(h):
        return [int(h[i:i + 2], 16) / 255 for i in (0, 2, 4)]
    cols, filas = 4, 128
    paradas = [(0.0, rgb('155498')), (0.45, rgb('1f72c0')), (0.86, rgb('2f8ad6')), (0.89, rgb('c8eeff')), (0.93, rgb('c8eeff')), (0.96, rgb('2f8ad6')), (1.0, rgb('2f8ad6'))]
    px = []
    for j in range(filas):
        t = j / (filas - 1)
        for (a, ca), (b, cb) in zip(paradas, paradas[1:]):
            if a <= t <= b:
                base = [x + (y - x) * (t - a) / (b - a) for x, y in zip(ca, cb)]
        for tinte, mezcla in (((0, 0, 0), 0.0), ((0.60, 0.86, 1.0), 0.45), ((0.02, 0.12, 0.30), 0.70), ((0.02, 0.10, 0.26), 0.80)):
            px += [x * (1 - mezcla) + y * mezcla for x, y in zip(base, tinte)] + [1.0]
    img = bpy.data.images.new('gema_degradado', cols, filas, alpha=True)
    img.pixels.foreach_set(px)
    img.pack()
    mat = next(m for m in ob.data.materials if m.name == 'cofre_raro_gema')
    idx = list(ob.data.materials).index(mat)
    caras = [f for f in ob.data.polygons if f.material_index == idx]
    zs = [ob.data.vertices[v].co.z for f in caras for v in f.vertices]
    z0, z1 = min(zs), max(zs)
    uv = ob.data.uv_layers.active or ob.data.uv_layers.new()
    for f in caras:
        n = f.normal
        col = 0 if n.y < -0.9 else 3 if n.z < -0.3 else 2 if abs(n.x) > 0.3 else 1 if n.z > 0.3 else 0
        for li in f.loop_indices:
            z = ob.data.vertices[ob.data.loops[li].vertex_index].co.z
            uv.data[li].uv = ((col + 0.5) / cols, 0.02 + 0.96 * (z - z0) / (z1 - z0))
    nt = mat.node_tree
    bs = next(n for n in nt.nodes if n.type == 'BSDF_PRINCIPLED')
    tx = nt.nodes.new('ShaderNodeTexImage')
    tx.image, tx.extension = img, 'EXTEND'
    nt.links.new(tx.outputs['Color'], bs.inputs['Base Color'])


class _Con:
    """`bpy` con algún operador cambiado, solo para taller."""
    def __init__(self, real, **cambios):
        self._real = real
        self.__dict__.update(cambios)

    def __getattr__(self, n):
        return getattr(self._real, n)


def _islas_grandes():
    """Tras igualar la escala de las islas UV, agranda las de las piezas que se miran de cerca (el empaquetado respeta la proporción)."""
    bpy.ops.uv.average_islands_scale()
    ob = bpy.context.edit_object
    bm = bmesh.from_edit_mesh(ob.data)
    uv = bm.loops.layers.uv.active
    nombres = [m.name for m in ob.data.materials]
    for f in bm.faces:
        n = nombres[f.material_index]
        k = 3.2 if n.startswith(('p_metal', 'p_filo', 'p_domo', 'p_remache')) else 1.8 if n.startswith('p_correa') else 1.0
        if k > 1.0:
            for l in f.loops:
                l[uv].uv *= k
    bmesh.update_edit_mesh(ob.data)


def construir():
    pintura.enchufa()
    taller.bpy = _Con(bpy, ops=_Con(bpy.ops, uv=_Con(bpy.ops.uv, average_islands_scale=_islas_grandes)))
    p = taller.Pieza('cofre_raro', res=RES, semilla=7)
    p.abre('', (0, 0, 0))
    cuerpo(p)
    bis = Vector(BISAGRA)
    pes = Vector(PEST_CERRADO['pos'])
    p.abre('cofre_tapa', bis + Vector((0, 0, ALTO_TAPA)))
    p.m = Matrix.Translation((0, 0, ALTO_TAPA))
    tapa(p)
    p.abre('cofre_pestillo', pes + Vector((0, 0, ALTO_PEST)))
    p.m = Matrix.Translation((0, 0, ALTO_PEST))
    pestillo(p)
    objs = p.termina(muestras=MUESTRAS)
    por = {o.name: o for o in objs}
    c, t, pe = objs[0], por['cofre_tapa'], por['cofre_pestillo']
    c.name = 'cofre_cuerpo'
    c.data.name = 'cofre_cuerpo'
    raiz = bpy.data.objects.new('cofre_raro', None)
    bpy.context.scene.collection.objects.link(raiz)
    for o in (c, t, pe):
        o.parent = None
        o.data.name = o.name
        for a in ('filo', 'fijo', 'canto', 'du', 'dv', 'arista'):
            if a in o.data.attributes:
                o.data.attributes.remove(o.data.attributes[a])
        usados = sorted({f.material_index for f in o.data.polygons})
        mats = [o.data.materials[i] for i in usados]
        idx = [usados.index(f.material_index) for f in o.data.polygons]
        o.data.materials.clear()
        for m in mats:
            o.data.materials.append(m)
        o.data.polygons.foreach_set('material_index', idx)
    degradado_gema(c)
    # ancho 1,0 exacto y apoyado en el suelo
    xs = [v.co.x for o in (c, t) for v in o.data.vertices]
    zmin = min(v.co.z for v in c.data.vertices)
    k = 1.0 / (max(xs) - min(xs))
    cx = (max(xs) + min(xs)) / 2
    c.data.transform(Matrix.Translation((-cx, 0, -zmin)))
    for o in (c, t, pe):
        o.data.transform(Matrix.Scale(k, 4))
    c.location = (0, 0, 0)
    t.location = (bis - Vector((0, 0, zmin))) * k
    pe_mundo = (pes - Vector((0, 0, zmin))) * k
    c.parent = raiz
    t.parent = raiz
    pe.parent = t
    pe.location = pe_mundo - t.location
    for m in bpy.data.materials:
        if m.name == 'cofre_raro':
            bs = next(n for n in m.node_tree.nodes if n.type == 'BSDF_PRINCIPLED')
            bs.inputs['Specular IOR Level'].default_value = 0.2
    return raiz, c, t, pe, k, zmin


# ------------------------------------------------------------------------------------------------ animación
def suave(t):
    return t * t * (3 - 2 * t)


def tramos(claves, t):
    """claves = [(t, valor)]; suavizado entre claves."""
    if t <= claves[0][0]:
        return claves[0][1]
    for (t0, v0), (t1, v1) in zip(claves, claves[1:]):
        if t <= t1:
            return v0 + (v1 - v0) * suave((t - t0) / (t1 - t0))
    return claves[-1][1]


def animar(t_ob, pe, k, zmin):
    bis_z = t_ob.location.copy()

    def pest(a, b=None, f=0.0, giro=None, bulto=0.0):
        """Pestillo entre las poses `a` (f=0) y `b` (f=1); `bulto` lo separa hacia delante a mitad de camino."""
        b = b or a
        pos = Vector(a['pos']).lerp(Vector(b['pos']), f)
        pos.y -= bulto * math.sin(math.pi * min(max(f, 0.0), 1.0))
        pos = (pos - Vector((0, 0, zmin))) * k - bis_z
        g = a['giro'] + (b['giro'] - a['giro']) * f if giro is None else giro
        return pos, math.radians(g), Vector((1, 1, 1))

    def clip(ob, nombre, n, fn):
        ob.animation_data_create()
        ac = bpy.data.actions.new('%s_%s' % (nombre, ob.name))
        ob.animation_data.action = ac
        ob.rotation_mode = 'QUATERNION'
        antes = None
        for i in range(n + 1):
            pos, giro, esc = fn(i / FPS)
            q = Matrix.Rotation(giro, 4, 'X').to_quaternion()
            # continuidad del cuaternión (el pestillo pasa de 180°)
            q = Vector((math.cos(giro / 2), math.sin(giro / 2), 0, 0))
            ob.location, ob.scale = pos, esc
            ob.rotation_quaternion = (q.x, q.y, q.z, q.w)
            for d in ('location', 'rotation_quaternion', 'scale') if ob is pe else ('rotation_quaternion',):
                ob.keyframe_insert(d, frame=i)
        tr = ob.animation_data.nla_tracks.new()
        tr.name = nombre
        tr.strips.new(nombre, 0, ac).name = nombre
        ob.animation_data.action = None
        tr.mute = True

    ang = ANGULO_ABIERTA
    quieta = lambda s: (bis_z, 0.0, Vector((1, 1, 1)))
    abre = lambda s: (bis_z, -math.radians(tramos([(0, 0), (0.07, 5), (0.36, ang + 3.0), (0.46, ang - 1.8), (0.55, ang)], s)), Vector((1, 1, 1)))
    C, A, K = PEST_CERRADO, PEST_ARRIBA, PEST_CAIDO
    g = A['giro']
    salta = lambda s: pest(C, A, min(tramos([(0, 0), (0.12, 1.0), (0.25, 1.0)], s), 1.0),
                           tramos([(0, 0), (0.12, g - 9), (0.17, g + 0.5), (0.22, g - 3), (0.25, g)], s), bulto=0.042)
    # con la tapa ya muy abierta cae por su peso sobre el canto, con un botecito
    cae = lambda s: pest(A, K, tramos([(0.22, 0.0), (0.40, 1.0), (0.46, 0.87), (0.52, 1.0), (0.55, 1.0)], s), bulto=0.028)
    clip(t_ob, 'cerrado', 1, quieta)
    clip(t_ob, 'abrir', 33, abre)
    clip(pe, 'cerrado', 1, lambda s: pest(C))
    clip(pe, 'pestillo', 15, salta)
    clip(pe, 'abrir', 33, cae)
    # reposo = cerrado
    for ob, fn in ((t_ob, quieta), (pe, lambda s: pest(PEST_CERRADO))):
        pos, _, esc = fn(0)
        ob.location, ob.scale, ob.rotation_quaternion = pos, esc, (1, 0, 0, 0)


def main():
    t0 = time.time()
    gpu()
    bpy.context.scene.render.fps = FPS
    raiz, c, t, pe, k, zmin = construir()
    animar(t, pe, k, zmin)
    bpy.context.scene.frame_set(0)
    bpy.ops.object.select_all(action='DESELECT')
    for o in (raiz, c, t, pe):
        o.select_set(True)
    bpy.context.view_layer.objects.active = raiz
    os.makedirs(os.path.dirname(SALIDA), exist_ok=True)
    bpy.ops.export_scene.gltf(filepath=SALIDA, export_format='GLB', use_selection=True, export_yup=True, export_image_format='JPEG',
                              export_image_quality=92, export_tangents=False, export_animations=True, export_animation_mode='NLA_TRACKS',
                              export_force_sampling=True, export_optimize_animation_size=False, export_optimize_animation_keep_anim_object=True,
                              export_anim_slide_to_zero=True, export_frame_range=False)
    bpy.context.view_layer.update()
    pts = [o.matrix_world @ v.co for o in (c, t, pe) for v in o.data.vertices]
    caja_ = [(min(q[i] for q in pts), max(q[i] for q in pts)) for i in range(3)]
    tri = {o.name: sum(len(f.vertices) - 2 for f in o.data.polygons) for o in (c, t, pe)}
    print('PIEZA cofre_raro: %d tri %s | x %.4f..%.4f y %.4f..%.4f z %.4f..%.4f | escala %.4f | %.0f s'
          % (sum(tri.values()), tri, *caja_[0], *caja_[1], *caja_[2], k, time.time() - t0), flush=True)


main()
