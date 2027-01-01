# La bola del druida (vaina de esporas y sus jirones), el dardo (espina retorcida y jirones en hélice) y la llama del orbe.
# «Delante» es el +Y de Blender (-Z en Godot). Jirones con UV: u = a lo largo (0 nace, 1 punta), v = a lo ancho.
import math
import random
from mathutils import Vector
import comun as c

OLIVA = c.hexa('5f7a14')
LIMA = c.hexa('a9dc14')
LIMA_CLARO = c.hexa('e2f85a')
CIRUELA = c.hexa('4a1f4e')
CIRUELA_HONDA = c.hexa('2a0f30')


def cinta(nombre, puntos, anchos, lado_fn, semilla=0, n=5):
    """Jirón: cinta abombada (n vértices a lo ancho) de borde rasgado. Devuelve (objeto, [(u, v)])."""
    pts = [Vector(p) for p in puntos]
    verts, caras, uv = [], [], []
    for i, p in enumerate(pts):
        u = i / (len(pts) - 1)
        t = (pts[min(i + 1, len(pts) - 1)] - pts[max(i - 1, 0)]).normalized()
        lado = lado_fn(u, t).normalized()
        nor = t.cross(lado).normalized()
        for k in range(n):
            v = k / (n - 1) * 2.0 - 1.0
            diente = 1.0 + (1.1 * c.ruido((u * 17.0, v * 2.3, semilla)) if abs(v) > 0.9 else 0.0)
            if i % 4 == 2 and abs(v) > 0.9 and 0.1 < u < 0.9:
                diente *= 0.35                                    # mellas: el jirón está rasgado
            verts.append(p + lado * v * anchos[i] * diente + nor * (1.0 - v * v) * anchos[i] * 0.45)
            uv.append((u, k / (n - 1)))
    for i in range(len(pts) - 1):
        for k in range(n - 1):
            a = i * n + k
            caras.append((a, a + 1, a + n + 1, a + n))
    ob = c.objeto(nombre, verts, caras)
    return ob, uv


def _pinta_cinta(ob, uv, c0, c1, c2):
    def color(i, co, nn):
        u = uv[i][0]
        v = abs(uv[i][1] * 2.0 - 1.0)
        col = c.mezcla(c0, c1, c.suave(0.0, 0.45, u))
        col = c.mezcla(col, c2, c.suave(0.45, 1.0, u))
        col = c.mezcla(col, col * 0.55, c.suave(0.5, 1.0, v))
        return (col.x, col.y, col.z, 1.0)
    c.colorea(ob, color)
    c.uvs(ob, lambda i: uv[i])


# ------------------------------------------------------------------ la bola ------------------------------------------------------------------
def bola_gas():
    """Esfera de gas de radio ~1, grumosa y suave (lámina, viñeta 2). El remolino y el borde encendido los pone el shader."""
    ob = c.bolas('bola', [((0, 0, 0), 1.0)], sub=5)
    for v in ob.data.vertices:
        d = v.co.normalized()
        v.co = d * (1.0 + c.ruido(d, 2.1) * 0.13 + c.ruido(d + Vector((3, 1, 7)), 4.4) * 0.045)
    for p in ob.data.polygons:
        p.use_smooth = True
    return [ob]


def llamas_bola():
    """Tres llamas de gas cortas hacia atrás (-Y). UV: u = a lo largo (0 nace, 1 punta)."""
    obs = []
    for j, (ang, largo, grueso, sep) in enumerate(((1.45, 2.30, 0.46, 0.45), (3.75, 1.70, 0.36, 0.55), (5.75, 1.45, 0.32, 0.58))):
        d = Vector((math.cos(ang), 0, math.sin(ang)))
        pts = c.bezier(d * sep + Vector((0, -0.15, 0)), d * 1.05 + Vector((0, -0.75, 0)), d * 0.45 + Vector((0, -largo * 0.80, 0)), d * 0.80 + Vector((0, -largo - 0.45, 0)), 18)
        n = 14
        ob = c.tubo('llama_%d' % j, pts, [grueso * (math.sin(math.pi * min(i / 18 * 0.80 + 0.20, 1.0)) ** 0.9) * (1.0 - (i / 18) ** 2) + 0.004 for i in range(19)], n)
        for p in ob.data.polygons:
            p.use_smooth = True
        c.uvs(ob, lambda i: ((i // n) / 18.0, (i % n) / n))
        obs.append(ob)
    return [c.junta('llamas', obs)]

# ------------------------------------------------------------------ el dardo ------------------------------------------------------------------
def espina():
    """Asta recta, fina y brillante de 1 u (cola -0,5, punta +0,5 sobre +Y) con su cabeza barbada. Se ve entera."""
    obs = []
    n = 30
    obs.append(c.tubo('asta', [(0, -0.56 + 0.92 * i / n, 0) for i in range(n + 1)],
                      [0.0080 + 0.0185 * min(i / n * 2.4, 1.0) ** 0.8 for i in range(n + 1)], 12, lambda i, a: 1.0 + 0.16 * math.cos(3 * a + i * 0.45)))
    # la punta: cabeza de espina y dos barbas grandes hacia atrás (la silueta de flecha, sin ser un triángulo)
    obs.append(c.tubo('cabeza', [(0, 0.30, 0), (0, 0.345, 0), (0.002, 0.39, 0), (0.006, 0.44, 0), (0.004, 0.50, 0), (-0.004, 0.57, 0)],
                      [0.030, 0.056, 0.050, 0.034, 0.018, 0.001], 12, lambda i, a: 1.0 + 0.22 * math.cos(3 * a + i * 1.2)))
    for k, ang in enumerate((0.0, math.pi, math.pi * 0.52, math.pi * 1.5)):
        d = Vector((math.cos(ang), 0, math.sin(ang)))
        g = 1.0 if k < 2 else 0.62
        p0 = d * 0.030 + Vector((0, 0.385, 0))
        pts = c.bezier(p0, p0 + d * 0.060 * g + Vector((0, -0.010, 0)), p0 + d * 0.092 * g + Vector((0, -0.075 * g, 0)), p0 + d * 0.098 * g + Vector((0, -0.165 * g, 0)), 10)
        obs.append(c.tubo('barba', pts, [0.024 * g * (1.0 - i / 10.4) + 0.0012 for i in range(11)], 8))
    ob = c.junta('espina', obs)
    c.funde(ob, 0.0048, alisa=1, tris=6000)

    def color(i, co, nn):
        u = c.suave(-0.56, 0.45, co.y)
        col = c.mezcla(c.hexa('8fbe16'), LIMA, c.suave(0.0, 0.45, u))
        col = c.mezcla(col, LIMA_CLARO, c.suave(0.45, 1.0, u))
        return (col.x, col.y, col.z, 1.0)
    c.colorea(ob, color)
    return [ob]


def jirones_dardo():
    """Dos hebras de gas finas en hélice suave alrededor del asta (giran en el juego)."""
    obs = []
    for j, (fase, vueltas, y0, y1, ancho) in enumerate(((0.3, 1.1, 0.24, -0.78, 0.010), (3.4, 0.9, 0.10, -0.62, 0.008))):
        n = 44
        pts, anchos = [], []
        for i in range(n + 1):
            u = i / n
            a = fase + u * vueltas * c.TAU
            r = 0.028 + 0.062 * math.sin(math.pi * min(u * 0.80 + 0.06, 1.0))
            pts.append(Vector((math.cos(a) * r, y0 + (y1 - y0) * u, math.sin(a) * r)))
            anchos.append(ancho * math.sin(math.pi * min(u * 0.90 + 0.06, 1.0)) + 0.001)
        ob, uv = cinta('helice_%d' % j, pts, anchos, lambda u, t: t.cross(Vector((0, 1, 0))).cross(t), j)
        _pinta_cinta(ob, uv, c.hexa('a9dc14'), c.hexa('7da816'), c.hexa('5f7f14'))
        obs.append(ob)
    return [c.junta('helices', obs)]

# ------------------------------------------------------------------ la llama del orbe ------------------------------------------------------------------
def llama():
    """Llama de 2,4 u sobre un orbe de radio 0,5 (en el juego, × 0,11). Hueco oscuro delante (-Y) y lenguas desiguales. UV.y = altura."""
    obs = []
    obs.append(c.bolas('asiento', [((0, 0.06, 0.02), 0.60), ((0, 0.10, 0.34), 0.45)], sub=3))
    for (x, y, alto, gr, giro) in ((0.02, 0.10, 2.35, 0.44, 0.30), (-0.42, 0.06, 1.55, 0.27, -0.40), (0.45, 0.08, 1.75, 0.26, 0.36), (0.18, -0.02, 1.05, 0.17, 0.25)):
        pts = c.bezier((x * 0.7, y, 0.20), (x * 1.5 - giro * 0.3, y, alto * 0.40), (x * 0.6 + giro, y, alto * 0.62), (x * 0.9 + giro * 0.15, y, alto), 18)
        obs.append(c.tubo('lengua', pts, [gr * (1.0 - i / 18) ** 0.85 + 0.022 for i in range(19)], 14))
    ob = c.junta('llama', obs)
    c.funde(ob, 0.05, alisa=2)
    hueco = []
    for v in ob.data.vertices:
        d = math.sqrt((v.co.x / 0.40) ** 2 + ((v.co.z - 0.66) / 0.50) ** 2)
        k = c.suave(1.25, 0.55, d) if v.co.y < 0.05 else 0.0
        v.co.y += 0.50 * k
        hueco.append(k)
    c.funde(ob, 0.045, alisa=1, tris=4200)
    zs = [v.co.z for v in ob.data.vertices]
    hi = max(zs)

    def color(i, co, nn):
        u = min(max(co.z / hi, 0.0), 1.0)
        d = math.sqrt((co.x / 0.40) ** 2 + ((co.z - 0.66) / 0.50) ** 2)
        k = c.suave(1.15, 0.6, d) if co.y < 0.45 else 0.0
        col = c.mezcla(LIMA, OLIVA, c.suave(0.45, 0.95, u))
        col = c.mezcla(col, LIMA_CLARO, c.suave(0.45, 0.10, u) * 0.7 + c.suave(1.6, 1.1, d) * c.suave(0.9, 1.15, d) * 0.8)
        col = c.mezcla(col, CIRUELA_HONDA, k)
        return (col.x, col.y, col.z, 1.0)
    c.colorea(ob, color)
    c.uvs(ob, lambda i: (0.0, min(max(ob.data.vertices[i].co.z / hi, 0.0), 1.0)))
    # dos volutas sueltas que se rizan por encima
    vol = []
    for j, (x0, z0, s) in enumerate(((-0.55, 1.55, -1.0), (0.50, 2.05, 1.0))):
        pts, anchos = [], []
        for i in range(21):
            u = i / 20
            a = u * 4.6
            r = 0.36 * (1.0 - 0.55 * u)
            pts.append(Vector((x0 + s * (r * (1 - math.cos(a)) * 0.9 - 0.05), 0.05, z0 + u * 0.55 + r * math.sin(a) * 0.9)))
            anchos.append(0.115 * math.sin(math.pi * min(u * 0.82 + 0.14, 1.0)) * (1.0 - 0.5 * u) + 0.006)
        o, uv = cinta('voluta_%d' % j, pts, anchos, lambda u, t: t.cross(Vector((0, 1, 0))), j)
        _pinta_cinta(o, uv, c.hexa('b4e418'), c.hexa('7da016'), OLIVA)
        vol.append(o)
    return [ob, c.junta('volutas', vol)]


PIEZAS = {
    'bola_gas': (bola_gas, True),
    'llamas_bola': (llamas_bola, True),
    'espina': (espina, False),
    'jirones_dardo': (jirones_dardo, False),
    'llama_orbe': (llama, False),
}
