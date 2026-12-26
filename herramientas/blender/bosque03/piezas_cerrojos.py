# Cerrojos de agua y de fuego de las ruinas mouras de Gondemunde (25/12/2026): dos pilares con lengua de bronce, un cierre de tablas y una compuerta colgada.
# Los nombres de las partes y sus medidas los usa el código: no cambiarlos. El agua corre en X.
import math
import bpy
from mathutils import Vector, noise
import taller
from taller import Pieza, TAU
from piezas_ruina import PIEDRA_RUINA

PIEZAS = {}

# Tonos propios (nombres nuevos: no tocan los de las demás piezas).
taller.TONOS['bronce'] = ('36230f', '664720', '8d6832', 'c29a5e', 0.0, 0.0)          # bronce viejo, sin amarillo vivo
taller.TONOS['podrida'] = ('21170e', '473420', '6d5337', 'a2845f', 1.0, 0.8)         # madera empapada y podrida
taller.TONOS['astilla'] = ('4a3620', '7a5c39', 'a2825a', 'c8ab80', 0.8, 0.0)         # la madera por donde se ha partido
taller.TONOS['soga'] = ('7d6138', 'bd9c68', 'dcc391', 'efdfb8', 0.0, 0.0)            # soga clara: es lo que hay que quemar
taller.TONOS['mojado'] = ('0b1110', '141d1b', '202b28', '37453f', 0.0, 0.5)          # piedra mojada
taller.TONOS['corcho'] = ('57301a', '8c5530', 'b27a48', 'dcae78', 0.0, 0.0)
for _n, _c in (('brea', '0c0a0a'), ('brea_b', '1a1412')):
    taller.BRILLAN[_n] = (_c, '000000', 0.0)


def pieza(f):
    def hecha():
        taller.TONOS['piedra'] = PIEDRA_RUINA
        return f()
    PIEZAS[f.__name__] = hecha
    return f


def brillo(nombre, rugoso):
    """La brea no va horneada: material aparte, liso y oscuro, para que coja brillo."""
    m = taller._luz(nombre)
    next(n for n in m.node_tree.nodes if n.type == 'BSDF_PRINCIPLED').inputs['Roughness'].default_value = rugoso


def pilar(p, alto):
    """Zócalo, dos hiladas de sillar y cornisa. Acaba a la altura `alto`."""
    p.musgo = 0.45
    p.bloque((0.96, 0.96, 0.19), (0, 0, 0.09), tosco=0.3, cortes=1, musgo=0.7)
    h = (alto - 0.18 - 0.14) / 2
    for k in range(2):
        z = 0.18 + h * (k + 0.5)
        corte = 0.09 if k else -0.11
        for s in (-1, 1):
            w = 0.43 - s * corte
            p.bloque((w * 0.975, 0.84, h * 0.97), (s * (0.43 - w / 2), 0, z), tosco=0.4, cortes=1)
    p.bloque((0.94, 0.94, 0.14), (0, 0, alto - 0.07), tosco=0.3, cortes=1, musgo=0.55)


def llama(p, y, z):
    """Frontón triangular con una llama tallada: «esto pide fuego»."""
    p.perfil([(-0.36, -0.24), (0.36, -0.24), (0.0, 0.30)], 0.06, (0, y, z), (0, 0, -90), 'piedra', bisel=0.018, tono=1.0, musgo=0)
    forma = [(0.025, 0.24), (0.035, 0.13), (0.10, 0.05), (0.125, 0.11), (0.165, -0.03), (0.15, -0.13), (0.085, -0.205), (-0.02, -0.22),
             (-0.11, -0.185), (-0.155, -0.10), (-0.14, -0.015), (-0.10, 0.055), (-0.085, -0.02), (-0.045, 0.02), (-0.055, 0.11)]
    p.perfil(forma, 0.026, (0, y - 0.035, z), (0, 0, -90), 'surco', bisel=0.004)
    p.perfil([(a * 0.66, b * 0.66 - 0.055) for a, b in forma], 0.024, (0, y - 0.047, z), (0, 0, -90), 'rojo', bisel=0.004)


def lengua(p, x0):
    """Barra de bronce de x0 a 2,25, con la muesca y la punta roma."""
    z = 0.98
    p.abre('lengua', (0, 0, z))
    p.musgo = 0
    p.caja((1.99 - x0, 0.23, 0.20), ((x0 + 1.99) / 2, 0, z), mat='bronce', bisel=0.045, tosco=0.15, tono=0.75)
    p.caja((0.13, 0.11, 0.13), (2.035, 0, z), mat='bronce', bisel=0.02, tosco=0.1, tono=0.2)
    p.bloque((0.19, 0.29, 0.24), (2.155, 0, z), mat='bronce', tosco=0.12, bisel=0.085, cortes=0, tono=0.9)
    p.caja((0.07, 0.27, 0.235), (x0 + 0.036, 0, z), mat='bronce', bisel=0.025, tosco=0.1, tono=0.2)
    for x in (0.98, 1.62):
        p.caja((0.09, 0.265, 0.228), (x, 0, z), mat='bronce', bisel=0.02, tosco=0.1, tono=0.15)
        for s in (-1, 1):
            p.bola((x, s * 0.065, z + 0.112), 0.033, 'verdin', 2, achata=(1, 1, 0.7))
    p.caja((1.0, 0.035, 0.012), (1.45, 0, z + 0.101), mat='surco', bisel=0)


@pieza
def go_cerrojo_pez():
    p = Pieza('go_cerrojo_pez', 1024, 501)
    pilar(p, 0.80)
    llama(p, -0.478, 0.42)
    p.musgo = 0
    # caja de bronce abierta por arriba; la lengua la atraviesa
    for s in (-1, 1):
        p.caja((0.68, 0.09, 0.30), (-0.02, s * 0.245, 0.945), mat='bronce', bisel=0.022, tosco=0.25, tono=0.45)
        p.caja((0.72, 0.12, 0.055), (-0.02, s * 0.245, 1.095), mat='bronce', bisel=0.015, tosco=0.25, tono=0.85)
        for x in (-0.315, 0.275):
            p.caja((0.09, 0.14, 0.31), (x, s * 0.19, 0.95), mat='bronce', bisel=0.022, tosco=0.2, tono=0.6)
            p.bola((x, s * 0.19, 1.113), 0.038, 'verdin', 2)
        p.bola((-0.02, s * 0.295, 0.93), 0.05, 'bronce', 2, tono=0.9)
    for x in (-0.315, 0.275):
        p.caja((0.09, 0.26, 0.075), (x, 0, 0.837), mat='bronce', bisel=0.015, tosco=0.2)
    p.caja((0.55, 0.40, 0.02), (-0.02, 0, 0.812), mat='surco', bisel=0)
    lengua(p, -0.35)

    # la pez: pegote abombado con goterones
    c = Vector((0.01, -0.005, 1.14))
    p.abre('pez', tuple(c))
    brillo('brea', 0.22)
    brillo('brea_b', 0.34)

    def domo(u, v):
        a = TAU * u
        cr = 1 + 0.16 * noise.noise(Vector((math.cos(a) * 1.7, math.sin(a) * 1.7, 4.2))) + 0.07 * noise.noise(Vector((math.cos(a) * 4.1, math.sin(a) * 4.1, 1.0)))
        if v < 0.72:
            t = v / 0.72 * math.pi / 2
            q, z = math.sin(t), 0.02 + 0.16 * math.cos(t) ** 0.8
        else:
            t = (v - 0.72) / 0.28
            q, z = 1.0 - 0.10 * t * t, 0.02 - 0.15 * t * (1 + 0.5 * noise.noise(Vector((math.cos(a) * 3.3, math.sin(a) * 3.3, 7))))
        x, y = math.cos(a) * q * 0.375 * cr, math.sin(a) * q * 0.325 * cr
        z += 0.035 * noise.noise(Vector((x * 8, y * 8, 2.5))) * min(1.0, q * 3)
        return c + Vector((x, y, z))
    p.superficie(domo, 40, 18, 'brea')
    for dx, dy, r in ((-0.14, 0.07, 0.105), (0.10, -0.09, 0.095), (0.15, 0.10, 0.075), (-0.07, -0.14, 0.065)):
        p.bola((c.x + dx, c.y + dy, c.z + 0.09), r, 'brea_b', 3, 0.12, (1, 1, 0.72))
    # goterones: por las paredes de la caja y por la cornisa
    for x, y, fin, g in ((-0.22, -0.30, 0.62, 0.050), (0.06, -0.32, 0.77, 0.042), (0.24, -0.27, 0.69, 0.036), (-0.33, -0.13, 0.80, 0.046),
                         (-0.18, 0.31, 0.72, 0.045), (0.19, 0.30, 0.81, 0.04), (0.35, 0.08, 0.86, 0.034), (0.35, -0.12, 0.90, 0.032)):
        s = 1 if y >= 0 else -1
        lado = abs(y) > 0.2
        yb = s * 0.325 if lado and fin >= 0.8 else (s * 0.49 if lado else y)
        pts = [(x * 0.9, y * 0.85, 1.11), (x, y, 1.03)]
        if fin < 0.8 and lado:
            pts += [(x, s * 0.33, 0.90), (x, s * 0.43, 0.815), (x, yb, 0.77), (x, yb, fin)]
        else:
            pts += [(x * 1.02, y * 1.05, (1.03 + fin) / 2), (x * 1.02, y * 1.05, fin)]
        p.cuerda(pts, g, 'brea', trenza=False, lados=8, r_fin=g * 0.55)
        e = Vector(pts[-1])
        p.bola(e, g * 0.95, 'brea', 2, achata=(1, 1, 1.3))
    return p


@pieza
def go_cerrojo_cuenco():
    p = Pieza('go_cerrojo_cuenco', 1024, 502)
    pilar(p, 0.66)
    p.musgo = 0.35
    sur = TAU * 0.75

    def raja(a):
        d = math.atan2(math.sin(a - sur), math.cos(a - sur))
        return max(0.0, 1 - abs(d - 0.05) / 0.22)
    perfil = [(0.0, 0.62), (0.33, 0.62), (0.42, 0.68), (0.545, 0.80), (0.605, 0.93), (0.625, 1.03), (0.615, 1.085), (0.585, 1.10),
              (0.54, 1.10), (0.505, 1.09), (0.495, 1.03), (0.47, 0.86), (0.42, 0.76), (0.30, 0.725), (0.0, 0.72)]

    def cuenco(u, v):
        a = TAU * u
        k = v * (len(perfil) - 1)
        i = min(int(k), len(perfil) - 2)
        t = k - i
        r = perfil[i][0] * (1 - t) + perfil[i + 1][0] * t
        z = perfil[i][1] * (1 - t) + perfil[i + 1][1] * t
        if z > 0.93:
            z -= (z - 0.93) / 0.17 * 0.15 * raja(a)
        r *= 1 + 0.010 * noise.noise(Vector((math.cos(a) * 3, math.sin(a) * 3, z * 5)))
        return Vector((math.cos(a) * r, math.sin(a) * r, z))
    p.superficie(cuenco, 72, 28, 'piedra', tono=1.0)
    for i in range(12):                                        # juntas del labio
        a = TAU * (i + 0.5) / 12
        if raja(a) == 0:
            p.caja((0.11, 0.018, 0.012), (math.cos(a) * 0.555, math.sin(a) * 0.555, 1.101), (0, 0, math.degrees(a)), 'surco', bisel=0)
    # la raja por fuera y el reguero que baja
    p.musgo = 0

    def en(a, r, z):
        return (math.cos(a) * r, math.sin(a) * r, z)
    p.cuerda([en(sur + 0.05, 0.505, 0.955), en(sur + 0.05, 0.57, 0.958), en(sur + 0.03, 0.622, 0.945), en(sur - 0.05, 0.615, 0.90), en(sur + 0.04, 0.575, 0.84), en(sur - 0.02, 0.52, 0.775), en(sur + 0.02, 0.43, 0.69)],
             0.036, 'negra', trenza=False, lados=6, r_fin=0.014)
    p.cuerda([en(sur - 0.05, 0.615, 0.90), en(sur - 0.17, 0.608, 0.875), en(sur - 0.21, 0.585, 0.84)], 0.022, 'negra', trenza=False, lados=5, r_fin=0.006)

    def reguero(y0, z0, z1, ancho, semilla):
        def f(u, v):
            z = z0 + (z1 - z0) * v
            w = ancho * (0.75 + 0.5 * noise.noise(Vector((v * 4, semilla, 0))) + 0.35 * v)
            x = 0.035 + 0.04 * noise.noise(Vector((v * 3, semilla + 7, 0))) + (u - 0.5) * w
            return Vector((x, y0 - 0.006 * math.sin(u * math.pi), z))
        p.superficie(f, 6, 14, 'mojado', tono=0.4)
    reguero(-0.473, 0.66, 0.52, 0.17, 1)
    reguero(-0.428, 0.53, 0.17, 0.16, 2)
    reguero(-0.487, 0.19, 0.01, 0.24, 3)

    def charco(u, v):
        a = TAU * u
        q = v * (1 + 0.3 * noise.noise(Vector((math.cos(a) * 2, math.sin(a) * 2, 9))))
        return Vector((0.04 + math.cos(a) * q * 0.27, -0.58 + math.sin(a) * q * 0.14, 0.012 - 0.008 * v))
    p.superficie(charco, 26, 3, 'mojado', tono=0.8)
    # soporte de bronce por donde sale la lengua
    for s in (-1, 1):
        p.caja((0.25, 0.075, 0.29), (0.69, s * 0.17, 0.965), mat='bronce', bisel=0.022, tosco=0.2, tono=0.55)
        p.bola((0.72, s * 0.17, 1.115), 0.036, 'verdin', 2)
    p.caja((0.25, 0.42, 0.065), (0.69, 0, 0.832), mat='bronce', bisel=0.018, tosco=0.2, tono=0.3)
    p.tubo((0.42, 0, 0.62), (0.69, 0, 0.82), 0.055, 'bronce', 10, tosco=0)
    lengua(p, 0.53)

    p.abre('flotador', (0, 0, 0.74))
    z = 0.74

    def boya(u, v):
        a = TAU * u
        t = v * math.pi
        q = 0.175 * math.sin(t) ** 0.75
        return Vector((math.cos(a) * q, math.sin(a) * q, z + 0.11 - 0.11 * math.cos(t)))
    p.superficie(boya, 30, 14, 'corcho', tono=0.7)
    p.anillo((0, 0, z + 0.11), 0.155, 0.192, 0.055, 'bronce', 30, 'Z')
    for i in range(4):
        p.cuerda([(math.cos(TAU * i / 4) * r, math.sin(TAU * i / 4) * r, z + h) for r, h in ((0.182, 0.12), (0.135, 0.19), (0.04, 0.225))], 0.016, 'bronce', trenza=False, lados=6)
    p.tubo((0, 0, z + 0.20), (0, 0, z + 0.42), 0.030, 'bronce', 10, tosco=0)
    p.bola((0, 0, z + 0.455), 0.068, 'verdin', 3)
    return p


@pieza
def go_tablazon():
    p = Pieza('go_tablazon', 1024, 503)
    p.musgo = 0.6
    for s in (-1, 1):
        # jamba: espaldar y dos carrillos que dejan la ranura (abierta por arriba)
        z = -0.95
        for h in (0.50, 0.45, 0.45):
            p.bloque((0.34, 0.17, h * 0.98), (0, s * 1.085, z + h / 2), tosco=0.35, cortes=1)
            for t in (-1, 1):
                p.bloque((0.085, 0.12, h * 0.98), (t * 0.127, s * 0.955, z + h / 2), tosco=0.25, cortes=1, bisel=0.018)
            z += h
        p.caja((0.16, 0.012, 1.38), (0, s * 0.998, -0.25), mat='surco', bisel=0)
    p.musgo = 0.25
    paso = 1.40 / 6
    for i in range(6):
        zc = -0.90 + paso * (i + 0.5)
        x = (0.012, -0.014, 0.016, -0.008, 0.012, -0.004)[i]
        giro = (1.0, -1.3, 0.7, -0.6, 1.2, -0.9)[i]
        p.abre('tabla_%d' % i, (x, 0, zc))
        largo = 1.85 - (0.012 * (i % 3))
        if i < 5:
            p.caja((0.14, largo, paso * 0.95), (x, 0, zc), (giro, 0, 0), 'podrida', bisel=0.022, tosco=0.9, tono=0.35 + 0.12 * (i % 3))
        else:                                                   # la de arriba: canto astillado
            borde = [(-0.925, -0.115), (0.925, -0.115), (0.925, 0.10)]
            for y, dz in ((0.76, 0.095), (0.70, 0.045), (0.62, 0.115), (0.45, 0.08), (0.30, 0.11), (0.22, 0.02), (0.13, 0.09), (-0.10, 0.115), (-0.28, 0.07),
                          (-0.36, 0.125), (-0.47, 0.04), (-0.55, 0.10), (-0.78, 0.085), (-0.925, 0.11)):
                borde.append((y, dz))
            p.perfil(borde, 0.155, (x, 0, zc), (giro * 0.4, 0, 0), 'podrida', bisel=0.015, tono=0.8, musgo=0)
            for y0, y1, z0, z1 in ((0.70, 0.62, 0.05, 0.115), (0.22, 0.30, 0.02, 0.11), (0.13, 0.22, 0.09, 0.02), (-0.47, -0.36, 0.04, 0.125)):
                p.cuerda([(x, y0, zc + z0), (x, y1, zc + z1)], 0.030, 'astilla', trenza=False, lados=5, r_fin=0.012)
            for (y0, z0), (y1, z1) in zip(borde[2:], borde[3:]):   # la madera viva, clara, por donde se partió
                p.cuerda([(x + 0.038, y0, zc + z0 - 0.004), (x + 0.038, y1, zc + z1 - 0.004)], 0.027, 'astilla', trenza=False, lados=5)
            for a, b in ((-0.68, 0.107), (0.52, 0.10), (-0.02, 0.107)):
                p.tubo((x - 0.035, a, zc + b - 0.03), (x - 0.035, a, zc + b + 0.035), 0.040, 'bronce', 8, tosco=0)
                p.bola((x - 0.035, a, zc + b + 0.040), 0.062, 'bronce', 2, achata=(1, 1, 0.55), tono=1.0)
        for y in (-0.80, 0.80):                                 # clavos en las caras
            for t in (-1, 1):
                p.bola((x + t * 0.072, y, zc), 0.028, 'bronce', 2, tono=0.6)
    a, b = Vector((-0.125, -0.82, -0.78)), Vector((-0.125, 0.82, 0.49))
    p.abre('travesano', tuple((a + b) / 2))
    p.tubo(a, b, 0.065, 'podrida', 10, tosco=1.0, tapa='astilla', tono=0.9, musgo=0)
    for k in (0.07, 0.36, 0.64, 0.95):
        q = a.lerp(b, k)
        p.bola((q.x - 0.06, q.y, q.z), 0.048, 'bronce', 2, achata=(0.7, 1, 1), tono=0.8)
        p.bola((q.x, q.y, q.z + 0.062), 0.036, 'bronce', 2, achata=(1, 1, 0.6), tono=0.9)
    return p


@pieza
def go_guillotina():
    p = Pieza('go_guillotina', 1024, 504)
    for s in (-1, 1):
        p.musgo = 0.6
        p.bloque((0.44, 0.34, 0.26), (0, s * 1.07, 0.13), tosco=0.35, cortes=1)
        p.bloque((0.38, 0.28, 0.55), (0, s * 1.06, -0.27), tosco=0.35, cortes=1)
        p.bloque((0.38, 0.28, 0.42), (0, s * 1.06, -0.75), tosco=0.35, cortes=1)
        p.musgo = 0.15
        p.caja((0.30, 0.23, 1.62), (0, s * 1.035, 1.02), mat='podrida', bisel=0.04, tosco=0.6, tono=0.5)
        for z in (0.33, 1.66):
            p.caja((0.335, 0.262, 0.085), (0, s * 1.035, z), mat='bronce', bisel=0.015, tosco=0.2, tono=0.35)
        p.caja((0.60, 0.25, 0.08), (0, s * 1.035, 1.755), mat='podrida', bisel=0.018, tosco=0.4, tono=0.8)   # zapata del travesaño
    p.musgo = 0.1
    # travesaño doble: la polea va en medio y la soga se ve desde arriba
    for t in (-1, 1):
        p.caja((0.11, 2.40, 0.20), (t * 0.235, 0, 1.87), mat='podrida', bisel=0.03, tosco=0.7, tono=0.65)
        for y in (-1.035, 1.035):
            p.bola((t * 0.295, y, 1.87), 0.045, 'bronce', 2, achata=(0.6, 1, 1))
    for y, z, r in ((-0.17, 1.95, 0.17), (-1.06, 1.98, 0.14)):
        p.anillo((0, y, z), r * 0.62, r - 0.035, 0.07, 'bronce', 28, 'X')
        for t in (-1, 1):
            p.anillo((t * 0.062, y, z), r * 0.50, r + 0.015, 0.028, 'bronce', 28, 'X')
        p.tubo((-0.30, y, z), (0.30, y, z), 0.036, 'bronce', 10, tosco=0)
        for t in (-1, 1):
            p.caja((0.07, 0.12, z - 1.90), (t * 0.285, y, (z + 1.93) / 2), mat='bronce', bisel=0.012, tosco=0.1)

    # hoja, abierta: de z=0,35 a 1,75
    p.abre('hoja', (0, 0, 1.05))
    p.musgo = 0.12
    y = -0.90
    for i, w in enumerate((0.34, 0.39, 0.33, 0.40, 0.34)):
        p.caja((0.15, w - 0.012, 1.31), (0, y + w / 2, 1.09 - (0.008 if i % 2 else 0)), mat='podrida', bisel=0.022, tosco=0.5, tono=0.25 + 0.13 * (i % 3))
        y += w
    for z in (0.70, 1.42):
        for t in (-1, 1):
            p.caja((0.075, 1.78, 0.15), (t * 0.108, 0, z), mat='podrida', bisel=0.014, tosco=0.5, tono=0.9)
            for yy in (-0.72, -0.36, 0.0, 0.36, 0.72):
                p.bola((t * 0.146, yy, z), 0.036, 'bronce', 2, tono=0.8)
    p.caja((0.235, 1.79, 0.15), (0, 0, 0.425), mat='bronce', bisel=0.035, tosco=0.2, tono=0.6)
    p.caja((0.27, 1.79, 0.085), (0, 0, 1.702), mat='bronce', bisel=0.024, tosco=0.2, tono=1.0)
    for yy in (-0.62, -0.20, 0.34, 0.66):
        p.bola((0, yy, 1.743), 0.040, 'bronce', 2, achata=(1, 1, 0.5), tono=0.9)
    p.anillo((0, 0, 1.775), 0.045, 0.085, 0.06, 'bronce', 16, 'Y')

    p.abre('soga', (0, 0, 0))
    p.musgo = 0.0
    r = 0.058
    recorrido = [(0, 0.0, 1.78), (0, 0.0, 1.95), (0, -0.045, 2.075), (0, -0.17, 2.128), (0, -0.55, 2.118), (0, -1.06, 2.128), (0, -1.16, 2.09),
                 (0, -1.20, 1.98), (0, -1.205, 1.40), (0, -1.215, 0.90), (0, -1.225, 0.56)]
    p.cuerda(recorrido, r, 'soga')
    p.cuerda([(0, 0.0, 1.80), (0, 0.0, 1.87)], r * 1.5, 'soga')                  # nudo sobre la argolla
    # cornamusa y dos vueltas
    p.caja((0.12, 0.10, 0.20), (0, -1.175, 0.45), mat='bronce', bisel=0.025, tosco=0.1, tono=0.4)
    p.tubo((-0.25, -1.235, 0.45), (0.25, -1.235, 0.45), 0.042, 'bronce', 10, tosco=0)
    for t in (-1, 1):
        p.bola((t * 0.255, -1.235, 0.45), 0.058, 'bronce', 2, tono=0.9)
    vueltas = [(0, -1.225, 0.56)]
    for i in range(1, 25):
        k = i / 24
        a = math.pi / 2 + k * TAU * 2
        vueltas.append((-0.02 - 0.13 * math.sin(k * math.pi) if i < 12 else -0.13 + 0.26 * (k - 0.5) * 2, -1.235 + math.cos(a) * 0.095, 0.45 + math.sin(a) * 0.105))
    vueltas += [(0.13, -1.30, 0.40), (0.15, -1.29, 0.24), (0.12, -1.28, 0.13)]
    p.cuerda(vueltas, r * 0.92, 'soga')
    p.cuerda([(0.12, -1.28, 0.15), (0.11, -1.28, 0.06)], r * 1.15, 'soga', r_fin=r * 0.6)
    return p
