# Árboles y matas propios del piloto de arte V7 (5/12/2026): tronco con carácter y copa en VOLÚMENES redondos (no tarjetas),
# pensados para verse desde arriba y de tres cuartos, como las copas de Hob o Tiny Glade.
#
#   "C:\Program Files\Blender Foundation\Blender 5.2\blender.exe" --background --factory-startup --python herramientas/blender/piloto_v7_arboles.py -- <carpeta de salida>
#
# Cada GLB lleva dos mallas, `tronco` y `copa`, sin material ni UV. Color de vértice: R = oclusión (1 expuesto, 0 hundido) · G = tono de la
# pieza (0-1) · B = altura relativa. Los colorean v7_corteza.gdshader y v7_copa.gdshader. Diseñados a 10 u de alto; Z arriba.
import bmesh
import bpy
import math
import os
import random
import sys
from mathutils import Vector, noise

SALIDA = sys.argv[sys.argv.index("--") + 1] if "--" in sys.argv else os.path.join(os.path.dirname(__file__), "salida_v7")
os.makedirs(SALIDA, exist_ok=True)


class Malla:
    def __init__(self):
        self.v, self.f, self.c = [], [], []


def esfera_base(sub):
    bm = bmesh.new()
    bmesh.ops.create_icosphere(bm, subdivisions=sub, radius=1.0)
    verts = [v.co.copy() for v in bm.verts]
    caras = [tuple(v.index for v in f.verts) for f in bm.faces]
    bm.free()
    return verts, caras


ESFERAS = {1: esfera_base(1), 2: esfera_base(2), 3: esfera_base(3), 4: esfera_base(4)}


def bola(m, centro, radio, semilla, centro_arbol, aplasta=0.80, sub=2, ruido=0.16):
    """Un volumen de copa: icosfera aplastada y abollada. La oclusión oscurece lo que mira abajo y hacia el tronco."""
    rnd = random.Random(semilla)
    verts, caras = ESFERAS[sub]
    base = len(m.v)
    desfase = Vector((rnd.uniform(-40, 40), rnd.uniform(-40, 40), rnd.uniform(-40, 40)))
    tono = rnd.random()
    c = Vector(centro)
    for p in verts:
        d = noise.noise(p * 1.7 + desfase) * 0.65 + noise.noise(p * 4.1 + desfase) * 0.35
        q = p * (1.0 + d * ruido)
        q = Vector((q.x, q.y, q.z * aplasta)) * radio + c
        fuera = (q - Vector(centro_arbol))
        fuera.z = 0.0
        lejos = min(fuera.length / max(radio * 2.2, 0.01), 1.0)
        ao = 0.30 + 0.45 * (p.z * 0.5 + 0.5) + 0.25 * lejos
        m.v.append(q)
        m.c.append((min(max(ao, 0.0), 1.0), tono, 0.0))
    for cara in caras:
        m.f.append(tuple(base + i for i in cara))


def tubo(m, puntos, radios, tono, lados=8, cierra=True):
    base = len(m.v)
    cuenta = len(puntos)
    for i, p in enumerate(puntos):
        d = (puntos[min(i + 1, cuenta - 1)] - puntos[max(i - 1, 0)]).normalized()
        lado = d.cross(Vector((0.3, 0.9, 0.1)))
        if lado.length < 0.01:
            lado = Vector((1, 0, 0))
        lado.normalize()
        otro = lado.cross(d).normalized()
        for k in range(lados):
            a = 2.0 * math.pi * k / lados
            # 5/12 (playtest V8: «poco detalle, un bloque macizo»): tercera onda fina = surcos de corteza; la oclusión (R) los sigue.
            surco = 0.10 * math.sin(a * 3.0 + i * 1.3) + 0.06 * math.sin(a * 5.0 - i * 0.7) + (0.05 * math.sin(a * 9.0 + i * 2.1) if lados >= 12 else 0.0)
            nudo = 1.0 + surco
            m.v.append(p + (lado * math.cos(a) + otro * math.sin(a)) * radios[i] * nudo)
            m.c.append((min(1.0, max(0.0, 0.55 + 0.45 * (0.5 + surco / 0.42))), tono, 0.0))
    for i in range(cuenta - 1):
        for k in range(lados):
            a = base + i * lados + k
            b = base + i * lados + (k + 1) % lados
            # 5/12 (playtest de la V8, Pablo: «los troncos salen huecos con forma de U»): las caras iban con la normal hacia DENTRO del tubo
            # (el anillo gira en sentido horario visto desde la punta) y Godot solo dibujaba la pared interior del fondo. Ahora miran hacia fuera.
            m.f.append((a, a + lados, b + lados, b))
    if cierra:
        m.v.append(puntos[-1])
        m.c.append((0.7, tono, 0.0))
        punta = len(m.v) - 1
        for k in range(lados):
            m.f.append((base + (cuenta - 1) * lados + (k + 1) % lados, base + (cuenta - 1) * lados + k, punta))


def objeto(nombre, m):
    me = bpy.data.meshes.new(nombre)
    me.from_pydata([tuple(p) for p in m.v], [], m.f)
    me.update()
    zs = [p.z for p in m.v]
    z0, z1 = min(zs), max(zs)
    atr = me.color_attributes.new("Col", 'FLOAT_COLOR', 'POINT')
    for i, col in enumerate(m.c):
        atr.data[i].color = (col[0], col[1], (m.v[i].z - z0) / max(z1 - z0, 0.001), 1.0)
    me.color_attributes.active_color = atr
    for p in me.polygons:
        p.use_smooth = True
    ob = bpy.data.objects.new(nombre, me)
    bpy.context.scene.collection.objects.link(ob)
    ob.select_set(True)
    return ob


def exportar(nombre, tronco, copa):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    if tronco is not None and tronco.v:
        objeto("tronco", tronco)
    ob = objeto("copa", copa)
    bpy.context.view_layer.objects.active = ob
    ruta = os.path.join(SALIDA, nombre + ".glb")
    opciones = dict(filepath=ruta, export_format='GLB', use_selection=True, export_apply=True, export_materials='NONE', export_normals=True, export_texcoords=False)
    try:
        bpy.ops.export_scene.gltf(export_vertex_color='ACTIVE', export_all_vertex_colors=False, export_active_vertex_color_when_no_material=True, **opciones)
    except TypeError:
        bpy.ops.export_scene.gltf(export_vertex_color='ACTIVE', **opciones)
    print("PIEZA %s: tronco %d caras, copa %d caras" % (nombre, len(tronco.f) if tronco else 0, len(copa.f)))


def arbol(nombre, semilla, alto=10.0, r0=0.42, copa_desde=0.50, ancho_copa=0.42, bolas=9, inclina=0.0, tuerce=0.6, raices=5, ramas=3, sub=3, copa_alta=0.0):
    rnd = random.Random(semilla)
    tronco = Malla()
    copa = Malla()
    # 5/12 (playtest V8, Pablo: «los troncos ocupan mucha masa visual»): fuste un 28 % más fino y pie menos acampanado (un roble de 12 u medía 2,4 u de pie,
    # más que una casilla). La copa no cambia (se calcula con `alto`).
    r0 *= 0.72
    tono = rnd.random()
    # Tronco: curva en S, base ensanchada, se afila hacia la copa.
    fase = rnd.uniform(0, 6.28)
    rumbo = rnd.uniform(0, 6.28)
    cima_t = 0.80
    puntos, radios = [], []
    pasos = 18
    for k in range(pasos):
        t = k / (pasos - 1)
        z = -0.6 + (alto * cima_t + 0.6) * t
        zr = max(z, 0.0) / alto
        desvio = tuerce * (math.sin(zr * 4.2 + fase) * 0.35 * zr + inclina * zr * zr * 2.2)
        puntos.append(Vector((math.cos(rumbo) * desvio, math.sin(rumbo) * desvio, z)))
        ensancha = 1.0 + 0.80 * math.exp(-max(z, 0.0) / (alto * 0.045))
        radios.append(r0 * ensancha * (1.0 - 0.62 * zr / cima_t))
    tubo(tronco, puntos, radios, tono, lados=12)

    def eje(z):
        zr = max(z, 0.0) / alto
        desvio = tuerce * (math.sin(zr * 4.2 + fase) * 0.35 * zr + inclina * zr * zr * 2.2)
        return Vector((math.cos(rumbo) * desvio, math.sin(rumbo) * desvio, z))

    # Raíces: contrafuertes que se abren y se hunden.
    for i in range(raices):
        a = 2.0 * math.pi * (i + rnd.uniform(-0.3, 0.3)) / raices
        largo = r0 * rnd.uniform(1.3, 2.1)
        pr, rr = [], []
        for k in range(6):
            t = k / 5.0
            d = r0 * 0.6 + largo * t
            giro = a + 0.35 * math.sin(t * 3.0 + i)
            z = r0 * 0.95 * (1.0 - t) ** 2.0 - 0.08 - 0.20 * t * t
            pr.append(Vector((math.cos(giro) * d, math.sin(giro) * d, z)))
            rr.append(r0 * (0.40 * (1.0 - 0.75 * t) + 0.05))
        tubo(tronco, pr, rr, tono * 0.9, lados=6)
    # Ramas maestras: salen del tronco hacia donde irán las bolas laterales.
    z_copa = alto * copa_desde
    centro_arbol = eje(alto * (copa_desde + 0.22 + copa_alta))
    direcciones = []
    for i in range(bolas - 1):
        a = 2.0 * math.pi * (i * 0.618 + rnd.uniform(-0.08, 0.08))
        direcciones.append(a)
    for i in range(min(ramas, len(direcciones))):
        a = direcciones[i * max(1, len(direcciones) // max(ramas, 1))]
        z0 = z_copa * rnd.uniform(0.80, 0.98)
        p0 = eje(z0)
        pr, rr = [], []
        for k in range(6):
            t = k / 5.0
            fuera = alto * ancho_copa * 0.62 * t
            pr.append(p0 + Vector((math.cos(a) * fuera, math.sin(a) * fuera, alto * 0.16 * t + alto * 0.05 * math.sin(t * 3.1))))
            rr.append(r0 * 0.42 * (1.0 - 0.7 * t) + 0.03)
        tubo(tronco, pr, rr, tono, lados=6)
    # Copa: una bola alta dominante y un anillo de bolas laterales a dos alturas, con alguna pequeña descolgada.
    R = alto * ancho_copa
    bola(copa, eje(alto * (0.80 + copa_alta)) + Vector((0, 0, R * 0.10)), R * rnd.uniform(0.56, 0.64), rnd.randrange(1 << 30), centro_arbol, sub=sub)
    for i, a in enumerate(direcciones):
        nivel = i % 3
        dist = R * (0.62 if nivel != 2 else 0.42) * rnd.uniform(0.85, 1.12)
        z = alto * ((0.60, 0.70, 0.86)[nivel] + copa_alta) + rnd.uniform(-0.25, 0.25)
        radio = R * (0.50, 0.46, 0.40)[nivel] * rnd.uniform(0.85, 1.12)
        c = eje(z) + Vector((math.cos(a) * dist, math.sin(a) * dist, 0.0))
        bola(copa, c, radio, rnd.randrange(1 << 30), centro_arbol, sub=sub)
    for i in range(max(2, bolas // 4)):
        a = rnd.uniform(0, 6.28)
        c = eje(alto * (copa_desde + 0.02 + copa_alta)) + Vector((math.cos(a) * R * 0.85, math.sin(a) * R * 0.85, rnd.uniform(-0.2, 0.3)))
        bola(copa, c, R * rnd.uniform(0.22, 0.30), rnd.randrange(1 << 30), centro_arbol, sub=max(sub - 1, 1))
    exportar(nombre, tronco, copa)


def mata(nombre, semilla, bolas=4, ancho=1.0):
    rnd = random.Random(semilla)
    copa = Malla()
    centro = Vector((0, 0, 0.45))
    bola(copa, (0, 0, 0.52), 0.55, rnd.randrange(1 << 30), centro, aplasta=0.85, sub=3, ruido=0.20)
    for i in range(bolas):
        a = 2.0 * math.pi * (i + rnd.uniform(-0.25, 0.25)) / bolas
        d = ancho * rnd.uniform(0.38, 0.62)
        bola(copa, (math.cos(a) * d, math.sin(a) * d, rnd.uniform(0.22, 0.40)), rnd.uniform(0.32, 0.46), rnd.randrange(1 << 30), centro, aplasta=0.85, sub=2, ruido=0.22)
    exportar(nombre, None, copa)


# Robles: anchos, de tronco grueso.
arbol("roble_a", 11, r0=0.44, copa_desde=0.46, ancho_copa=0.44, bolas=9, tuerce=0.7)
arbol("roble_b", 12, r0=0.40, copa_desde=0.50, ancho_copa=0.40, bolas=8, inclina=0.22, tuerce=0.9)
arbol("roble_c", 13, r0=0.48, copa_desde=0.42, ancho_copa=0.47, bolas=10, tuerce=0.5, ramas=4)
# El roble del puente: árbol único del nivel. Tronco retorcido y muy grueso, raíces largas, copa enorme y baja.
arbol("roble_hito", 21, r0=0.62, copa_desde=0.40, ancho_copa=0.56, bolas=14, inclina=0.18, tuerce=1.3, raices=7, ramas=5, sub=4)
# Olmos: más altos y estrechos, copa apilada.
arbol("olmo_a", 31, r0=0.32, copa_desde=0.52, ancho_copa=0.30, bolas=8, tuerce=0.4, copa_alta=0.03)
arbol("olmo_b", 32, r0=0.30, copa_desde=0.56, ancho_copa=0.27, bolas=7, inclina=-0.15, tuerce=0.5, copa_alta=0.04)
# Abedules: fuste fino y claro, copa pequeña y alta.
arbol("abedul_a", 41, r0=0.17, copa_desde=0.58, ancho_copa=0.24, bolas=6, tuerce=0.5, raices=3, ramas=2, copa_alta=0.05)
arbol("abedul_b", 42, r0=0.15, copa_desde=0.60, ancho_copa=0.22, bolas=6, inclina=0.25, tuerce=0.7, raices=3, ramas=2, copa_alta=0.05)
for i in range(3):
    mata("mata_%s" % "abc"[i], 51 + i, bolas=3 + i, ancho=0.9 + 0.15 * i)
print("HECHO")
