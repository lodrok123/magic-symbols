# Piezas propias del piloto de arte V3 (5/12/2026): granito de castro y raíces, generadas por script.
#
#   "C:\Program Files\Blender Foundation\Blender 5.2\blender.exe" --background --factory-startup --python herramientas/blender/piloto_v3_piezas.py -- <carpeta de salida>
#
# Cada pieza sale como GLB sin material ni UV: el color lo pone el shader de Godot (laboratorios/piloto_v3/v3_piedra.gdshader) con el
# color de vértice: R = oclusión de junta (1 expuesto, 0 hundido) · G = tono de cada piedra (0-1) · B = altura relativa en la pieza.
# Blender: Z arriba, el frente de los muros mira a -Y (en Godot, +Z). Unidades = unidades del juego (la jugadora mide ~1).
import bpy
import math
import os
import random
import sys
from mathutils import Matrix, Vector, noise

SALIDA = sys.argv[sys.argv.index("--") + 1] if "--" in sys.argv else os.path.join(os.path.dirname(__file__), "salida_v3")
os.makedirs(SALIDA, exist_ok=True)


class Malla:
    def __init__(self):
        self.v = []
        self.f = []
        self.c = []

    def sumar(self, verts, caras, colores, m=None):
        base = len(self.v)
        for p in verts:
            self.v.append((m @ Vector(p)) if m is not None else Vector(p))
        for cara in caras:
            self.f.append(tuple(base + i for i in cara))
        self.c.extend(colores)

    def exportar(self, nombre):
        bpy.ops.wm.read_factory_settings(use_empty=True)
        zs = [p.z for p in self.v]
        z0, z1 = min(zs), max(zs)
        me = bpy.data.meshes.new(nombre)
        me.from_pydata([tuple(p) for p in self.v], [], self.f)
        me.update()
        atr = me.color_attributes.new("Col", 'FLOAT_COLOR', 'POINT')
        for i, col in enumerate(self.c):
            atr.data[i].color = (col[0], col[1], (self.v[i].z - z0) / max(z1 - z0, 0.001), 1.0)
        me.color_attributes.active_color = atr
        try:
            me.color_attributes.render_color_index = 0
        except Exception:
            pass
        for p in me.polygons:
            p.use_smooth = True
        ob = bpy.data.objects.new(nombre, me)
        bpy.context.scene.collection.objects.link(ob)
        bpy.context.view_layer.objects.active = ob
        ob.select_set(True)
        ruta = os.path.join(SALIDA, nombre + ".glb")
        opciones = dict(filepath=ruta, export_format='GLB', use_selection=True, export_apply=True, export_materials='NONE', export_normals=True, export_texcoords=False)
        try:
            bpy.ops.export_scene.gltf(export_vertex_color='ACTIVE', export_all_vertex_colors=False, export_active_vertex_color_when_no_material=True, **opciones)
        except TypeError:
            try:
                bpy.ops.export_scene.gltf(export_vertex_color='ACTIVE', **opciones)
            except TypeError:
                bpy.ops.export_scene.gltf(export_colors=True, **opciones)
        print("PIEZA %s: %d vértices, %d caras, %.2f x %.2f x %.2f" % (nombre, len(self.v), len(self.f),
              max(p.x for p in self.v) - min(p.x for p in self.v), max(p.y for p in self.v) - min(p.y for p in self.v), z1 - z0))


def piedra(tam, semilla, n=4, redondez=0.45, ruido=0.10, tono=None, estrecha=0.0, tapa_plana=0.0, sin_cizalla=False):
    """Un bloque redondeado (cubo-esfera deformado). Devuelve (vértices, caras, colores) centrado en el origen.
    estrecha: cuánto se afila hacia arriba (menhires). tapa_plana: 0-1, cuánto se aplana la cara superior (altares, losas)."""
    rnd = random.Random(semilla)
    hx, hy, hz = tam[0] * 0.5, tam[1] * 0.5, tam[2] * 0.5
    indice = {}
    cubo = []
    caras = []

    def vid(p):
        k = (round(p[0], 5), round(p[1], 5), round(p[2], 5))
        if k not in indice:
            indice[k] = len(cubo)
            cubo.append(k)
        return indice[k]

    for eje in range(3):
        u, v = (eje + 1) % 3, (eje + 2) % 3
        for signo in (-1.0, 1.0):
            for i in range(n):
                for j in range(n):
                    esq = []
                    for (a, b) in ((i, j), (i + 1, j), (i + 1, j + 1), (i, j + 1)):
                        p = [0.0, 0.0, 0.0]
                        p[eje] = signo
                        p[u] = -1.0 + 2.0 * a / n
                        p[v] = -1.0 + 2.0 * b / n
                        esq.append(vid(p))
                    caras.append(tuple(esq) if signo > 0 else tuple(reversed(esq)))
    desfase = Vector((rnd.uniform(-50, 50), rnd.uniform(-50, 50), rnd.uniform(-50, 50)))
    cizalla = (rnd.uniform(-0.10, 0.10), rnd.uniform(-0.10, 0.10), rnd.uniform(-0.06, 0.06))
    if sin_cizalla:
        cizalla = (0.0, 0.0, rnd.uniform(-0.25, 0.25))
    tono = rnd.random() if tono is None else min(max(tono + rnd.uniform(-0.12, 0.12), 0.0), 1.0)
    menor = min(hx, hy, hz)
    verts = []
    colores = []
    for c in cubo:
        cv = Vector(c)
        s = cv.normalized()
        p = cv * (1.0 - redondez) + s * redondez
        p = Vector((p.x * hx, p.y * hy, p.z * hz))
        d = noise.noise(p * (1.6 / max(menor * 2.0, 0.2)) + desfase) * 0.6 + noise.noise(p * 5.0 + desfase) * 0.4
        fuerza = ruido * menor * 2.0
        if tapa_plana > 0.0 and c[2] > 0.99:
            fuerza *= (1.0 - tapa_plana)
        p += s * d * fuerza
        p.z += p.x * cizalla[0] + p.y * cizalla[1]
        p.x += p.y * cizalla[2]
        if estrecha > 0.0:
            k = (c[2] * 0.5 + 0.5)
            f = 1.0 - estrecha * k * k
            p.x *= f
            p.y *= f
        a = sorted((abs(c[0]), abs(c[1]), abs(c[2])))
        arista = a[1] ** 3
        colores.append((1.0 - 0.45 * arista, tono, 0.0))
        verts.append(p)
    return verts, caras, colores


def colocar(m, tam, semilla, pos, giro_z=0.0, inclina=(0.0, 0.0), **kw):
    verts, caras, colores = piedra(tam, semilla, **kw)
    mat = Matrix.Translation(Vector(pos)) @ Matrix.Rotation(giro_z, 4, 'Z') @ Matrix.Rotation(inclina[0], 4, 'X') @ Matrix.Rotation(inclina[1], 4, 'Y')
    m.sumar(verts, caras, colores, mat)


# --------------------------------------------------------------------------------------------------------------------
#  Muro circular de castro (mampostería en seco, arruinado). El origen es el CENTRO del círculo.
# --------------------------------------------------------------------------------------------------------------------
def muro_arco(nombre, semilla, radio, arco_grados, perfil, grosor=0.70, cascotes=7):
    rnd = random.Random(semilla)
    m = Malla()
    arco = math.radians(arco_grados)
    z = -0.12
    hilada = 0
    while z < 2.4:
        alto = rnd.uniform(0.22, 0.42) * (1.25 if hilada == 0 else 1.0)
        ang = -arco * 0.5 + rnd.uniform(-0.05, 0.02)
        alguna = False
        while ang < arco * 0.5:
            largo = rnd.uniform(0.38, 1.05) * (1.25 if hilada == 0 else 1.0)
            da = largo / radio
            medio = ang + da * 0.5
            t = (medio + arco * 0.5) / arco
            tope = perfil(min(max(t, 0.0), 1.0)) + rnd.uniform(-0.10, 0.10)
            if z + alto * 0.55 <= tope and medio < arco * 0.5 + 0.02:
                r = radio + rnd.uniform(-0.05, 0.05)
                pos = (math.sin(medio) * r, -math.cos(medio) * r, z + alto * 0.5)
                colocar(m, (largo * 1.05, grosor * rnd.uniform(0.82, 1.16), alto * 1.10), rnd.randrange(1 << 30), pos,
                        giro_z=medio + rnd.uniform(-0.09, 0.09), inclina=(rnd.uniform(-0.05, 0.05), rnd.uniform(-0.05, 0.05)), n=3, redondez=0.27, ruido=0.13)
                alguna = True
            ang += da * 1.01
        if not alguna:
            break
        z += alto
        hilada += 1
    # Cascotes al pie: piedras caídas a medio enterrar, dentro y fuera.
    for i in range(cascotes):
        medio = rnd.uniform(-arco * 0.5, arco * 0.5)
        r = radio + rnd.choice((-1, 1)) * rnd.uniform(0.55, 1.25)
        t = rnd.uniform(0.22, 0.48)
        colocar(m, (t * rnd.uniform(1.0, 1.6), t, t * rnd.uniform(0.6, 0.9)), rnd.randrange(1 << 30),
                (math.sin(medio) * r, -math.cos(medio) * r, t * 0.12), giro_z=rnd.uniform(0, 6.28), inclina=(rnd.uniform(-0.3, 0.3), rnd.uniform(-0.3, 0.3)), n=3, redondez=0.5, ruido=0.14)
    m.exportar(nombre)


# --------------------------------------------------------------------------------------------------------------------
#  Muro de contención de la terraza: sillares ciclópeos con talud. Corre a lo largo de X, frente en -Y, base en z = 0.
# --------------------------------------------------------------------------------------------------------------------
def muro_talud(nombre, semilla, ancho=2.38, alto=2.07, grosor=0.62):
    rnd = random.Random(semilla)
    m = Malla()
    z = -0.18
    hilada = 0
    while z < alto - 0.05:
        resto = alto - z
        h = rnd.uniform(0.40, 0.62) if hilada == 0 else rnd.uniform(0.30, 0.50)
        if resto - h < 0.24:
            h = resto
        x = -ancho * 0.5 + (rnd.uniform(-0.30, 0.0) if hilada % 2 else 0.0)
        retranqueo = 0.20 * (z + h * 0.5) / alto
        while x < ancho * 0.5:
            largo = rnd.uniform(0.55, 1.15) if hilada < 3 else rnd.uniform(0.42, 0.85)
            largo = min(largo, ancho * 0.5 - x + 0.12)
            if largo < 0.25:
                break
            pos = (x + largo * 0.5, retranqueo + rnd.uniform(-0.04, 0.04) + grosor * 0.5, z + h * 0.5)
            colocar(m, (largo * 1.04, grosor * rnd.uniform(0.92, 1.12), h * 1.06), rnd.randrange(1 << 30), pos,
                    giro_z=rnd.uniform(-0.05, 0.05), inclina=(rnd.uniform(-0.035, 0.035), rnd.uniform(-0.035, 0.035)), n=3, redondez=0.24, ruido=0.11)
            x += largo * 1.005
        z += h
        hilada += 1
    m.exportar(nombre)


def esquina_talud(nombre, semilla, alto=2.07):
    rnd = random.Random(semilla)
    m = Malla()
    z = -0.18
    while z < alto - 0.05:
        h = rnd.uniform(0.42, 0.62)
        if alto - z - h < 0.25:
            h = alto - z
        lado = rnd.uniform(0.82, 1.0) * (1.0 - 0.12 * z / alto)
        colocar(m, (lado, lado * rnd.uniform(0.88, 1.0), h * 1.05), rnd.randrange(1 << 30), (0.0, 0.0, z + h * 0.5), giro_z=rnd.uniform(-0.12, 0.12), n=3, redondez=0.38, ruido=0.10)
        z += h
    m.exportar(nombre)


# --------------------------------------------------------------------------------------------------------------------
#  Piezas sueltas
# --------------------------------------------------------------------------------------------------------------------
def suelta(nombre, tam, semilla, **kw):
    m = Malla()
    colocar(m, tam, semilla, (0.0, 0.0, tam[2] * 0.5), **kw)
    m.exportar(nombre)


def puerta(nombre, semilla):
    rnd = random.Random(semilla)
    m = Malla()
    for lado in (-1, 1):
        colocar(m, (0.56, 0.44, 1.75 + lado * 0.12), rnd.randrange(1 << 30), (lado * 0.86, 0.0, 0.78), giro_z=rnd.uniform(-0.2, 0.2), inclina=(rnd.uniform(-0.05, 0.05), lado * 0.05), n=4, redondez=0.28, ruido=0.2, estrecha=0.16)
        for i in range(2):
            t = rnd.uniform(0.25, 0.4)
            colocar(m, (t * 1.3, t, t * 0.8), rnd.randrange(1 << 30), (lado * rnd.uniform(1.2, 1.6), rnd.uniform(-0.4, 0.4), t * 0.2), giro_z=rnd.uniform(0, 6.28), n=3, redondez=0.5, ruido=0.14)
    colocar(m, (1.5, 0.62, 0.16), rnd.randrange(1 << 30), (0.0, 0.0, 0.02), n=4, redondez=0.3, ruido=0.06, tapa_plana=0.7)
    m.exportar(nombre)


def tubo(m, puntos, radios, tono, lados=6):
    """Tubo a lo largo de una polilínea (raíces). puntos: [Vector], radios: [float]."""
    base = len(m.v)
    cuenta = len(puntos)
    for i, p in enumerate(puntos):
        d = (puntos[min(i + 1, cuenta - 1)] - puntos[max(i - 1, 0)]).normalized()
        lado = d.cross(Vector((0, 0, 1)))
        if lado.length < 0.01:
            lado = Vector((1, 0, 0))
        lado.normalize()
        arriba = lado.cross(d).normalized()
        for k in range(lados):
            a = 2.0 * math.pi * k / lados
            m.v.append(p + (lado * math.cos(a) + arriba * math.sin(a)) * radios[i] * (1.0 + 0.12 * math.sin(a * 2.0 + i)))
            m.c.append((0.55 + 0.45 * max(math.sin(a), 0.0), tono, 0.0))
    for i in range(cuenta - 1):
        for k in range(lados):
            a = base + i * lados + k
            b = base + i * lados + (k + 1) % lados
            m.f.append((a, b, b + lados, a + lados))
    m.v.append(puntos[-1])
    m.c.append((0.6, tono, 0.0))
    punta = len(m.v) - 1
    for k in range(lados):
        m.f.append((base + (cuenta - 1) * lados + k, base + (cuenta - 1) * lados + (k + 1) % lados, punta))


def raices(nombre, semilla, cuantas=5, largo=2.2):
    rnd = random.Random(semilla)
    m = Malla()
    for i in range(cuantas):
        ang = 2.0 * math.pi * (i + rnd.uniform(-0.3, 0.3)) / cuantas
        lon = largo * rnd.uniform(0.6, 1.0)
        r0 = rnd.uniform(0.11, 0.19)
        pasos = 9
        puntos = []
        radios = []
        fase = rnd.uniform(0, 6.28)
        curva = rnd.uniform(-0.5, 0.5)
        for k in range(pasos):
            t = k / (pasos - 1)
            a = ang + curva * t + 0.18 * math.sin(t * 5.0 + fase)
            d = 0.25 + lon * t
            z = 0.42 * (1.0 - t) ** 2.2 + 0.07 * math.sin(t * 7.0 + fase) * (1.0 - t) - 0.16 * t * t - 0.02
            puntos.append(Vector((math.cos(a) * d, math.sin(a) * d, z)))
            radios.append(r0 * (1.0 - 0.72 * t) + 0.015)
        tubo(m, puntos, radios, rnd.random())
        # Una raíz secundaria que se bifurca a media longitud.
        if rnd.random() < 0.6:
            k0 = rnd.randint(2, 4)
            p0 = puntos[k0]
            a2 = ang + rnd.choice((-1, 1)) * rnd.uniform(0.5, 0.9)
            sub = []
            rad = []
            for k in range(6):
                t = k / 5.0
                sub.append(p0 + Vector((math.cos(a2), math.sin(a2), 0.0)) * (lon * 0.42 * t) + Vector((0, 0, -p0.z * t - 0.10 * t * t)))
                rad.append(radios[k0] * 0.62 * (1.0 - 0.75 * t) + 0.012)
            tubo(m, sub, rad, rnd.random())
    m.exportar(nombre)


# --------------------------------------------------------------------------------------------------------------------
perfiles = {
    "a": lambda t: 1.55 - 1.05 * t * t,                              # entero por un lado, se derrumba hacia el otro
    "b": lambda t: 1.30 - 0.75 * math.exp(-((t - 0.55) / 0.13) ** 2),  # con una brecha
    "c": lambda t: 0.42 + 0.45 * math.sin(t * 3.1) * (1.0 - 0.4 * t),  # poco más que el arranque
    "d": lambda t: 0.55 + 0.95 * t,                                   # sube hacia un extremo
}
for clave, perfil in perfiles.items():
    muro_arco("castro_muro_%s" % clave, 100 + ord(clave), 3.4, 62.0, perfil)
for clave, perfil in (("a", perfiles["a"]), ("b", perfiles["c"]), ("c", perfiles["d"])):
    muro_arco("castro_casa_%s" % clave, 300 + ord(clave), 2.15, 84.0, lambda t, p=perfil: p(t) * 0.82, grosor=0.55, cascotes=5)
for i, clave in enumerate("abcd"):
    muro_talud("talud_%s" % clave, 500 + i)
esquina_talud("talud_esquina", 601)
# Bloques sueltos (estribos del puente, escalones, ruinas dispersas) y losas.
for i, tam in enumerate(((0.95, 0.62, 0.48), (0.70, 0.55, 0.42), (1.25, 0.70, 0.52), (0.55, 0.50, 0.36), (0.85, 0.80, 0.60), (1.50, 0.85, 0.40))):
    suelta("bloque_%s" % "abcdef"[i], tam, 700 + i, n=4, redondez=0.28, ruido=0.14)
for i, tam in enumerate(((1.30, 0.95, 0.15), (0.95, 0.80, 0.14), (1.55, 1.05, 0.16), (0.72, 0.62, 0.13), (1.15, 0.72, 0.15))):
    suelta("losa_%s" % "abcde"[i], (tam[0], tam[1], 0.13), 800 + i, n=4, redondez=0.22, ruido=0.10, tapa_plana=0.92, sin_cizalla=True)
suelta("menhir_a", (0.86, 0.50, 2.70), 901, n=6, redondez=0.30, ruido=0.24, estrecha=0.38, inclina=(0.05, 0.04))
suelta("menhir_b", (0.72, 0.42, 1.85), 902, n=5, redondez=0.30, ruido=0.25, estrecha=0.30, inclina=(-0.07, 0.05))
suelta("menhir_c", (1.05, 0.58, 3.30), 903, n=7, redondez=0.30, ruido=0.22, estrecha=0.40, inclina=(0.03, -0.03))
suelta("altar", (2.00, 1.35, 0.72), 911, n=6, redondez=0.42, ruido=0.10, tapa_plana=0.85)
suelta("petroglifo_a", (2.70, 2.20, 0.62), 921, n=7, redondez=0.5, ruido=0.08, tapa_plana=0.9)
suelta("petroglifo_b", (1.90, 1.60, 0.50), 922, n=6, redondez=0.5, ruido=0.08, tapa_plana=0.9)
puerta("castro_puerta", 931)
for i, clave in enumerate("abc"):
    raices("raices_%s" % clave, 1000 + i, cuantas=5 + i, largo=2.0 + 0.4 * i)
print("HECHO")
