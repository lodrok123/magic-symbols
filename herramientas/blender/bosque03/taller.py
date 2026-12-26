# Taller de piezas del Bosque 03 (25/12/2026): madera, hierro, oro, piedra, cuerda, saco y carbón con el color pintado en la textura.
# Las piezas están en piezas_*.py; se lanzan con hacer.py. Blender: Z arriba, +Y = hacia donde mira la pieza (en Godot, -Z). Unidades del juego.
import bpy
import bmesh
import math
import random
import time
from mathutils import Matrix, Vector, noise

TAU = math.tau


def lin(c):
    """sRGB 0-1 -> lineal."""
    return tuple((v / 12.92 if v <= 0.04045 else ((v + 0.055) / 1.055) ** 2.4) for v in c)


def hexa(h):
    h = h.lstrip('#')
    return tuple(int(h[i:i + 2], 16) / 255.0 for i in (0, 2, 4))


# --------------------------------------------------------------------------------------------- materiales pintados
class Nodos:
    def __init__(self, mat):
        self.t = mat.node_tree
        self.t.nodes.clear()

    def n(self, tipo, **kw):
        x = self.t.nodes.new(tipo)
        for k, v in kw.items():
            setattr(x, k, v)
        return x

    def une(self, a, b):
        self.t.links.new(a, b)

    def pon(self, entrada, v):
        if hasattr(v, 'links') or hasattr(v, 'is_output'):
            self.une(v, entrada)
        else:
            entrada.default_value = v

    def math(self, op, a, b=0.0, c=0.0, tope=False):
        x = self.n('ShaderNodeMath', operation=op, use_clamp=tope)
        self.pon(x.inputs[0], a)
        self.pon(x.inputs[1], b)
        if op in ('MULTIPLY_ADD', 'SMOOTH_MIN'):
            self.pon(x.inputs[2], c)
        return x.outputs[0]

    def rango(self, v, a, b, c=0.0, d=1.0, suave=True):
        x = self.n('ShaderNodeMapRange', interpolation_type='SMOOTHSTEP' if suave else 'LINEAR')
        self.pon(x.inputs[0], v)
        for i, k in enumerate((a, b, c, d)):
            x.inputs[i + 1].default_value = k
        return x.outputs[0]

    def mezcla(self, f, a, b, modo='MIX'):
        x = self.n('ShaderNodeMix', data_type='RGBA', blend_type=modo)
        self.pon(x.inputs[0], f)
        for i, v in ((6, a), (7, b)):
            if isinstance(v, tuple):
                x.inputs[i].default_value = (*lin(v), 1.0)
            else:
                self.une(v, x.inputs[i])
        return x.outputs[2]

    def atr(self, nombre, cual='Fac'):
        return self.n('ShaderNodeAttribute', attribute_name=nombre).outputs[cual]

    def escala(self, v, e):
        x = self.n('ShaderNodeVectorMath', operation='MULTIPLY')
        self.une(v, x.inputs[0])
        x.inputs[1].default_value = e
        return x.outputs[0]

    def ruido(self, v, e=1.0, det=3.0, rug=0.55, dist=0.0):
        x = self.n('ShaderNodeTexNoise')
        self.une(v, x.inputs['Vector'])
        x.inputs['Scale'].default_value = e
        x.inputs['Detail'].default_value = det
        x.inputs['Roughness'].default_value = rug
        x.inputs['Distortion'].default_value = dist
        return x.outputs[0]


# nombre: (oscuro, medio, claro, filo, veta, musgo que admite)
TONOS = {
    'madera':  ('2a1710', '5c331d', '844d2c', 'b87a45', 1.0, 1.0),
    'oscura':  ('1f120d', '442617', '653a23', '966038', 1.0, 1.0),
    'clara':   ('7c5030', 'b98451', 'd9a86c', 'f0cc92', 0.8, 0.0),
    'corte':   ('8a5c36', 'c4915b', 'dcae74', 'f2d09a', 0.0, 0.0),
    'hierro':  ('1b1e24', '353a42', '505760', '8b949c', 0.0, 0.3),
    'oro':     ('7d5118', 'b98127', 'dba63c', 'ffe08a', 0.0, 0.0),
    'cuerda':  ('5a3b20', '9d7443', 'c79a5f', 'e4bf85', 0.0, 0.2),
    'piedra':  ('2f3835', '58625d', '7f8a80', 'a9b3a2', 0.0, 1.0),
    'pizarra': ('1c2c2e', '34494a', '4d6564', '7f9890', 0.0, 1.0),
    'tela':    ('4b3524', '85653f', 'a98755', 'cba978', 0.0, 0.0),
    'carbon':  ('0b0c11', '1b1d25', '2e323d', '66707e', 0.0, 0.0),
    'barro':   ('1c110c', '3a241a', '543829', '7a5a45', 0.0, 0.0),
    'tierra':  ('15110f', '2c231d', '43362c', '5f4e3f', 0.0, 1.0),
    'virutas': ('8f6336', 'cf9c5c', 'e8c081', 'fbe3b0', 0.0, 0.0),
    'cobre':   ('3f1c12', '8a4424', 'b9683a', 'eda56c', 0.0, 0.9),
    'verdin':  ('17403c', '2c6a62', '4a9386', '86c3b0', 0.0, 0.0),
    'raiz':    ('24160f', '5a3d28', '8a6443', 'b58e63', 1.0, 0.6),
    'negra':   ('08080a', '17161a', '2a282d', '4a4648', 0.0, 0.0),
    'surco':   ('10181a', '18211f', '242e2a', '2b3632', 0.0, 0.0),
    'nitido':  ('5d666c', '8d979c', 'b4bdc0', 'e4eaea', 0.0, 0.0),
    'seta':    ('6b3a1e', 'a9652f', 'd08f49', 'ecc07e', 0.0, 0.0),
    'pie':     ('a08a68', 'cdb890', 'e2d3b0', 'f3e8cc', 0.0, 0.0),
    'rojo':    ('4a1612', '7d261c', 'a43b2a', 'c86a4c', 0.0, 0.0),
    'hoja':    ('16301c', '2b5a2c', '4b8238', '86ad52', 0.0, 0.0),
}
PATINA = ('1f4f49', '35786d', '6fae9d')
BRILLAN = {'luz': ('ffc062', 'ffa83c', 2.5), 'ascua': ('e23a0a', 'ff3a08', 1.5), 'agua': ('2f86a0', '1f6f8c', 0.15)}
MUSGO = ('24361a', '4a5f26', '748238')


def material(nombre, imagen):
    m = bpy.data.materials.get('p_' + nombre)
    if m is not None:
        return m
    m = bpy.data.materials.new('p_' + nombre)
    m.use_nodes = True
    g = Nodos(m)
    osc, med, cla, filo, veta, musgo_k = TONOS[nombre]
    osc, med, cla, filo = (hexa(h) for h in (osc, med, cla, filo))
    lp = g.atr('lp', 'Vector')
    tono = g.atr('tono')
    pos = g.n('ShaderNodeNewGeometry')
    grande = g.ruido(lp, 1.7, 2.0)                                        # manchas anchas, como pinceladas
    if veta > 0:
        fibra = g.ruido(g.escala(lp, (0.9, 9.0, 9.0)), 1.0, 2.5, 0.5, 0.35)
        fina = g.ruido(g.escala(lp, (1.6, 34.0, 34.0)), 1.0, 1.5, 0.5, 0.2)
        base = g.math('ADD', g.math('MULTIPLY', fibra, 0.75), g.math('MULTIPLY', grande, 0.25))
    elif nombre == 'cuerda':
        fibra = g.ruido(g.escala(lp, (6.0, 30.0, 30.0)), 1.0, 2.0)
        base = g.math('ADD', g.math('MULTIPLY', fibra, 0.5), g.math('MULTIPLY', grande, 0.5))
    elif nombre == 'tela':
        fibra = g.ruido(g.escala(lp, (30.0, 30.0, 30.0)), 1.0, 1.0)
        base = g.math('ADD', g.math('MULTIPLY', fibra, 0.35), g.math('MULTIPLY', grande, 0.65))
    else:
        fibra = g.ruido(lp, 5.5, 4.0, 0.6)
        base = g.math('ADD', g.math('MULTIPLY', fibra, 0.55), g.math('MULTIPLY', grande, 0.45))
    base = g.math('ADD', base, g.math('MULTIPLY', g.math('SUBTRACT', tono, 0.5), 0.32))
    col = g.mezcla(g.rango(base, 0.30, 0.50), osc, med)
    col = g.mezcla(g.rango(base, 0.50, 0.72), col, cla)
    if veta > 0:                                                          # rayas hondas y nudos
        raya = g.rango(fina, 0.60, 0.72)
        col = g.mezcla(g.math('MULTIPLY', raya, 0.65), col, osc)
        nudo = g.n('ShaderNodeTexVoronoi', feature='F1')
        g.une(g.escala(lp, (1.3, 3.6, 3.6)), nudo.inputs['Vector'])
        ani = g.rango(nudo.outputs['Distance'], 0.17, 0.08)
        col = g.mezcla(g.math('MULTIPLY', ani, 0.7), col, osc)
    if nombre in ('piedra', 'pizarra'):
        gri = g.n('ShaderNodeTexVoronoi', feature='DISTANCE_TO_EDGE')
        g.une(lp, gri.inputs['Vector'])
        gri.inputs['Scale'].default_value = 1.5
        corte = g.math('MULTIPLY', g.rango(gri.outputs['Distance'], 0.030, 0.004), g.rango(grande, 0.46, 0.56))
        col = g.mezcla(g.math('MULTIPLY', corte, 0.75), col, osc)
    # Filo gastado: donde la normal redondeada se separa de la de verdad.
    bis = g.n('ShaderNodeBevel', samples=6)
    bis.inputs['Radius'].default_value = 0.028
    pto = g.n('ShaderNodeVectorMath', operation='DOT_PRODUCT')
    g.une(bis.outputs[0], pto.inputs[0])
    g.une(pos.outputs['True Normal'], pto.inputs[1])
    borde = g.rango(pto.outputs['Value'], 0.985, 0.86)
    ao = g.n('ShaderNodeAmbientOcclusion', samples=12)
    ao.inputs['Distance'].default_value = 0.35
    aire = ao.outputs['AO']
    fil = g.math('MULTIPLY', g.math('MULTIPLY', borde, g.rango(aire, 0.45, 0.8)), g.rango(g.ruido(lp, 7.0, 2.0), 0.34, 0.56, 0.25, 1.0))
    col = g.mezcla(g.math('MULTIPLY', fil, 0.85), col, filo)
    # Luz pintada: más clara arriba, más fría y oscura en los huecos y hacia abajo.
    sep = g.n('ShaderNodeSeparateXYZ')
    g.une(pos.outputs['Normal'], sep.inputs[0])
    arriba = g.rango(sep.outputs[2], -0.6, 0.9, 0.74, 1.12)
    hueco = g.rango(aire, 0.10, 0.85, 0.26, 1.0)
    luz = g.math('MULTIPLY', arriba, hueco)
    mul = g.n('ShaderNodeVectorMath', operation='SCALE')
    g.une(col, mul.inputs[0])
    g.une(luz, mul.inputs['Scale'])
    col = mul.outputs[0]
    if musgo_k > 0:
        mm = g.math('MULTIPLY', g.atr('musgo'), musgo_k)
        r = g.ruido(pos.outputs['Position'], 1.5, 5.0, 0.62)
        cae = g.rango(sep.outputs[2], 0.05, 0.75)
        rinc = g.rango(aire, 0.85, 0.35, 0.0, 0.10)
        mx = g.math('ADD', g.math('ADD', r, rinc), g.math('MULTIPLY', cae, 0.10))
        umb = g.math('SUBTRACT', 0.92, g.math('MULTIPLY', mm, 0.42))
        k = g.math('MULTIPLY', g.math('SUBTRACT', mx, umb), 16.0, tope=True)
        k = g.math('MULTIPLY', k, g.rango(cae, 0.0, 0.35))
        mr = g.ruido(pos.outputs['Position'], 13.0, 2.0)
        MG = PATINA if nombre == 'cobre' else MUSGO
        vm = g.mezcla(g.rango(mr, 0.35, 0.52), hexa(MG[0]), hexa(MG[1]))
        vm = g.mezcla(g.rango(mr, 0.52, 0.70), vm, hexa(MG[2]))
        ml = g.n('ShaderNodeVectorMath', operation='SCALE')
        g.une(vm, ml.inputs[0])
        g.une(hueco, ml.inputs['Scale'])
        col = g.mezcla(k, col, ml.outputs[0])
    em = g.n('ShaderNodeEmission')
    g.une(col, em.inputs[0])
    sal = g.n('ShaderNodeOutputMaterial')
    g.une(em.outputs[0], sal.inputs[0])
    im = g.n('ShaderNodeTexImage')
    im.image = imagen
    g.t.nodes.active = im
    return m


# --------------------------------------------------------------------------------------------- el banco de trabajo
class Pieza:
    """Una pieza: sólidos sueltos que al final son una malla por `parte`, con una sola textura."""

    def __init__(self, nombre, res=1024, semilla=1):
        self.nombre = nombre
        self.res = res
        self.rnd = random.Random(semilla)
        self.obs = []
        self.origenes = {'': Vector()}
        self.m = Matrix.Identity(4)
        self.parte = ''
        self.musgo = 0.0
        self.anclas = {}
        self.imagen = bpy.data.images.new(nombre, res, res)

    def mueve(self, pos=(0, 0, 0), giro=(0, 0, 0)):
        """Pone el sistema de la siguiente tanda de sólidos (grados)."""
        r = Matrix.Rotation(math.radians(giro[2]), 4, 'Z') @ Matrix.Rotation(math.radians(giro[1]), 4, 'Y') @ Matrix.Rotation(math.radians(giro[0]), 4, 'X')
        self.m = Matrix.Translation(Vector(pos)) @ r

    def abre(self, parte, origen):
        self.parte = parte
        self.origenes[parte] = Vector(origen)

    def _mete(self, bm, local, mat, lp, tono=None, musgo=None, liso=False):
        """`lp(p)` = coordenada de la veta (x a lo largo) de cada vértice, en el sistema del sólido."""
        me = bpy.data.meshes.new('s')
        bm.normal_update()
        for e in bm.edges:
            e.smooth = len(e.link_faces) == 2 and e.calc_face_angle(0.0) < math.radians(80 if liso else 46)
        for f in bm.faces:
            f.smooth = True
        desf = Vector((self.rnd.uniform(-40, 40), self.rnd.uniform(-40, 40), self.rnd.uniform(-40, 40)))
        puntos = [lp(v.co) + desf for v in bm.verts]
        bm.transform(self.m @ local)
        bm.to_mesh(me)
        bm.free()
        a = me.attributes.new('lp', 'FLOAT_VECTOR', 'POINT')
        b = me.attributes.new('tono', 'FLOAT', 'POINT')
        c = me.attributes.new('musgo', 'FLOAT', 'POINT')
        t = self.rnd.random() if tono is None else tono
        for i, p in enumerate(puntos):
            a.data[i].vector = p
            b.data[i].value = t
            c.data[i].value = self.musgo if musgo is None else musgo
        ob = bpy.data.objects.new('s', me)
        me.materials.append(material(mat, self.imagen) if mat not in BRILLAN else _luz(mat))
        ob['parte'] = self.parte
        bpy.context.scene.collection.objects.link(ob)
        self.obs.append(ob)
        return ob

    # --- sólidos
    def caja(self, tam, pos, giro=(0, 0, 0), mat='madera', bisel=None, tosco=1.0, tono=None, musgo=None, puntas=0.0):
        """Tabla o viga: cantos matados, un poco torcida, con la veta a lo largo del lado mayor."""
        tam = Vector(tam)
        eje = max(range(3), key=lambda i: tam[i])
        menor = min(tam)
        bisel = min(menor * 0.26, 0.035) if bisel is None else bisel
        bm = bmesh.new()
        bmesh.ops.create_cube(bm, size=1.0)
        for v in bm.verts:
            v.co = Vector((v.co.x * tam.x, v.co.y * tam.y, v.co.z * tam.z))
        if bisel > 0.0:
            bmesh.ops.bevel(bm, geom=list(bm.edges), offset=bisel, segments=2, profile=0.6, affect='EDGES')
        largo = tam[eje]
        n = min(10, max(1, int(largo / max(menor * 2.2, 0.16))))
        no = Vector((0, 0, 0))
        no[eje] = 1.0
        for i in range(1, n):
            co = Vector((0, 0, 0))
            co[eje] = -largo * 0.5 + largo * i / n
            bmesh.ops.bisect_plane(bm, geom=list(bm.verts) + list(bm.edges) + list(bm.faces), plane_co=co, plane_no=no)
        s = self.rnd.uniform(0, 100)
        otros = [i for i in range(3) if i != eje]
        amp = menor * 0.055 * tosco
        inc = [self.rnd.uniform(-1, 1) * menor * 0.10 * tosco for _ in range(4)]
        for v in bm.verts:
            u = v.co[eje] / max(largo, 0.001)
            for j, k in enumerate(otros):
                lado = 1.0 if v.co[k] > 0 else -1.0
                v.co[k] += (noise.noise(Vector((u * largo * 2.1 + s, lado * 3.1 + j * 7.0, s))) * amp) * 2.0
                v.co[k] *= 1.0 - puntas * abs(u * 2.0) ** 3
            if abs(u) > 0.40:                                   # cada punta, cortada a su manera
                q = inc[0 if u > 0 else 1]
                v.co[eje] += q * v.co[otros[0]] / max(tam[otros[0]], 0.01)
        ord_ = (eje, otros[0], otros[1])
        loc = Matrix.Translation(Vector(pos)) @ _giro(giro)
        return self._mete(bm, loc, mat, lambda p: Vector((p[ord_[0]], p[ord_[1]], p[ord_[2]])), tono, musgo)

    def tubo(self, a, b, r, mat='madera', lados=12, r2=None, tosco=0.6, bisel=0.0, tono=None, musgo=None, tapa=None):
        """Palo, eje o tronco de `a` a `b`. `tapa`: material del corte."""
        a, b = Vector(a), Vector(b)
        d = b - a
        L = d.length
        r2 = r if r2 is None else r2
        bm = bmesh.new()
        n = max(1, min(10, int(L / max(r * 2.5, 0.1))))
        s = self.rnd.uniform(0, 100)
        est = [(0.0, 0.0)] + ([(0.0, 1.0)] if bisel == 0 else [(0.0, 1.0 - bisel / r), (bisel, 1.0)])
        est += [(L * i / n, 1.0) for i in range(1, n)]
        est += ([(L, 1.0)] if bisel == 0 else [(L - bisel, 1.0), (L, 1.0 - bisel / r)])
        anillos = []
        for x, k in est[1:]:
            rr = (r + (r2 - r) * x / L) * k
            an = []
            for i in range(lados):
                t = TAU * i / lados
                q = 1.0 + noise.noise(Vector((math.cos(t) * 1.3 + s, math.sin(t) * 1.3, x * 1.7 / max(r * 5, 0.2)))) * 0.13 * tosco
                an.append(bm.verts.new((x, math.cos(t) * rr * q, math.sin(t) * rr * q)))
            anillos.append(an)
        for p, q in zip(anillos, anillos[1:]):
            for i in range(lados):
                bm.faces.new((p[i], p[(i + 1) % lados], q[(i + 1) % lados], q[i]))
        t0 = bm.faces.new(tuple(reversed(anillos[0])))
        t1 = bm.faces.new(tuple(anillos[-1]))
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
        rot = d.to_track_quat('X', 'Z').to_matrix().to_4x4()
        t0.material_index = t1.material_index = 1 if tapa else 0
        ob = self._mete(bm, Matrix.Translation(a) @ rot, mat, lambda p: p.copy(), tono, musgo)
        if tapa:
            ob.data.materials.append(material(tapa, self.imagen))
        return ob

    def rueda_maciza(self, centro, r, ancho, radios=8, llanta='madera', aro='hierro', eje=(1, 0, 0)):
        """Rueda de carro: llanta de madera, aro de hierro, cubo y radios. Eje en X."""
        c = Vector(centro)
        self.anillo(c, r * 0.74, r * 0.95, ancho, llanta, 24)
        self.anillo(c, r * 0.93, r, ancho * 1.12, aro, 24)
        self.tubo(c - Vector((ancho * 0.85, 0, 0)), c + Vector((ancho * 0.85, 0, 0)), r * 0.24, llanta, 12, bisel=r * 0.05)
        self.tubo(c - Vector((ancho * 1.05, 0, 0)), c + Vector((ancho * 1.05, 0, 0)), r * 0.12, aro, 10, bisel=r * 0.03)
        for i in range(radios):
            t = TAU * i / radios
            self.caja((ancho * 0.5, r * 0.13, r * 0.66), c + Vector((0, -math.sin(t), math.cos(t))) * r * 0.48, (math.degrees(t), 0, 0), llanta)
        for i in range(radios):
            t = TAU * (i + 0.5) / radios
            for s in (-1, 1):
                self.bola(c + Vector((s * ancho * 0.5, -math.sin(t) * r * 0.85, math.cos(t) * r * 0.85)), r * 0.05, aro, 1)

    def anillo(self, c, r0, r1, ancho, mat, lados=24, eje='X'):
        bm = bmesh.new()
        h = ancho * 0.5
        bi = min(ancho, r1 - r0) * 0.18
        perfil = [(-h, r0 + bi), (-h + bi, r0), (h - bi, r0), (h, r0 + bi), (h, r1 - bi), (h - bi, r1), (-h + bi, r1), (-h, r1 - bi)]
        an = []
        for i in range(lados):
            t = TAU * i / lados
            an.append([bm.verts.new((x, -math.sin(t) * q, math.cos(t) * q)) for x, q in perfil])
        for i in range(lados):
            p, q = an[i], an[(i + 1) % lados]
            for j in range(8):
                bm.faces.new((p[j], p[(j + 1) % 8], q[(j + 1) % 8], q[j]))
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
        rr = (r0 + r1) * 0.5
        rot = {'X': Matrix.Identity(4), 'Y': Matrix.Rotation(math.pi / 2, 4, 'Z'), 'Z': Matrix.Rotation(math.pi / 2, 4, 'Y')}[eje]
        return self._mete(bm, Matrix.Translation(Vector(c)) @ rot, mat, lambda p: Vector((math.atan2(p.y, p.z) * rr, p.x, Vector((p.y, p.z)).length)))

    def bola(self, c, r, mat='piedra', sub=3, tosco=0.0, achata=(1, 1, 1), musgo=None, tono=None, giro=(0, 0, 0)):
        bm = bmesh.new()
        bmesh.ops.create_icosphere(bm, subdivisions=sub, radius=1.0)
        s = self.rnd.uniform(0, 100)
        for v in bm.verts:
            d = v.co.normalized()
            q = 1.0 + tosco * (noise.noise(d * 1.6 + Vector((s, 0, 0))) * 0.75 + noise.noise(d * 4.0 + Vector((0, s, 0))) * 0.3)
            v.co = Vector((d.x * achata[0], d.y * achata[1], d.z * achata[2])) * r * q
        return self._mete(bm, Matrix.Translation(Vector(c)) @ _giro(giro), mat, lambda p: p.copy(), tono, musgo, liso=True)

    def bloque(self, tam, pos, giro=(0, 0, 0), mat='piedra', tosco=1.0, bisel=None, musgo=None, tono=None, cortes=2):
        """Sillar: caja con esquinas comidas y caras algo abombadas."""
        tam = Vector(tam)
        menor = min(tam)
        bm = bmesh.new()
        bmesh.ops.create_cube(bm, size=1.0)
        s = self.rnd.uniform(0, 100)
        for v in bm.verts:
            v.co = Vector((v.co.x * tam.x, v.co.y * tam.y, v.co.z * tam.z)) * 1.0
            v.co += Vector([noise.noise(v.co * 2.0 + Vector((s, j * 9.0, 0))) for j in range(3)]) * menor * 0.10 * tosco
        bi = min(menor * 0.17, 0.09) if bisel is None else bisel
        bmesh.ops.bevel(bm, geom=list(bm.edges), offset=bi, segments=2, profile=0.55, affect='EDGES')
        if cortes:
            bmesh.ops.subdivide_edges(bm, edges=[e for e in bm.edges if e.calc_length() > menor * 0.55], cuts=cortes, use_grid_fill=True)
            bmesh.ops.triangulate(bm, faces=[f for f in bm.faces if len(f.verts) > 4])
            for v in bm.verts:
                n = Vector([noise.noise(v.co * 2.6 / max(menor * 2.0, 0.3) + Vector((s, j * 5.0, 3.0))) for j in range(3)])
                v.co += n * menor * 0.075 * tosco
        return self._mete(bm, Matrix.Translation(Vector(pos)) @ _giro(giro), mat, lambda p: p.copy(), tono, musgo)

    def casco(self, c, r, mat='carbon', achata=(1, 1, 1), puntos=11, tono=None):
        """Trozo anguloso (carbón, cascote): la envolvente de unos puntos al azar."""
        bm = bmesh.new()
        for _ in range(puntos):
            d = Vector((self.rnd.gauss(0, 1), self.rnd.gauss(0, 1), self.rnd.gauss(0, 1))).normalized() * self.rnd.uniform(0.8, 1.0)
            bm.verts.new((d.x * r * achata[0], d.y * r * achata[1], d.z * r * achata[2]))
        res = bmesh.ops.convex_hull(bm, input=list(bm.verts))
        bmesh.ops.delete(bm, geom=[g for g in set(res['geom_interior']) | set(res['geom_unused']) if isinstance(g, bmesh.types.BMVert)], context='VERTS')
        bmesh.ops.dissolve_limit(bm, angle_limit=math.radians(14), verts=list(bm.verts), edges=list(bm.edges))
        bmesh.ops.bevel(bm, geom=list(bm.edges), offset=r * 0.06, segments=1, affect='EDGES')
        return self._mete(bm, Matrix.Translation(Vector(c)), mat, lambda p: p.copy(), tono, 0.0)

    def cuerda(self, puntos, r=0.03, mat='cuerda', cerrada=False, trenza=True, lados=9, r_fin=None):
        """Cuerda de tres cabos que sigue `puntos` (con curva suave)."""
        ps = _curva([Vector(p) for p in puntos], cerrada, max(r * 0.8, 0.012))
        bm = bmesh.new()
        ant = Vector((0, 0, 1))
        an, acum, xs = [], 0.0, []
        N = len(ps)
        r0 = r
        for i, p in enumerate(ps):
            r = r0 if r_fin is None else r0 + (r_fin - r0) * i / N
            q = ps[(i + 1) % N] if (cerrada or i < N - 1) else p
            o = ps[i - 1] if (cerrada or i > 0) else p
            t = (q - o).normalized()
            u = (ant - t * ant.dot(t))
            u = u.normalized() if u.length > 0.01 else t.orthogonal().normalized()
            ant = u
            w = t.cross(u)
            if i > 0:
                acum += (p - ps[i - 1]).length
            fase = acum / (r * 7.0) * TAU
            fila = []
            for k in range(lados):
                a = TAU * k / lados
                rr = r * (0.80 + 0.26 * abs(math.cos((a - fase) * 1.5))) if trenza else r
                fila.append(bm.verts.new(p + (u * math.cos(a) + w * math.sin(a)) * rr))
            an.append(fila)
            xs.append(acum)
        dato = {}
        for f, x in zip(an, xs):
            for k, v in enumerate(f):
                dato[v.co.copy().freeze()] = Vector((x, math.cos(TAU * k / lados) * r, math.sin(TAU * k / lados) * r))
        pares = list(zip(an, an[1:])) + ([(an[-1], an[0])] if cerrada else [])
        for p, q in pares:
            for k in range(lados):
                bm.faces.new((p[k], p[(k + 1) % lados], q[(k + 1) % lados], q[k]))
        if not cerrada:
            bm.faces.new(tuple(reversed(an[0])))
            bm.faces.new(tuple(an[-1]))
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
        return self._mete(bm, Matrix.Identity(4), mat, lambda p: dato.get(p.copy().freeze(), p.copy()), liso=True)

    def perfil(self, puntos, ancho, pos=(0, 0, 0), giro=(0, 0, 0), mat='madera', bisel=0.02, tono=None, musgo=None):
        """Silueta plana (y, z) con grosor en X: patines, hachas, aguilones, cuñas."""
        bm = bmesh.new()
        h = ancho * 0.5
        a = [bm.verts.new((-h, y, z)) for y, z in puntos]
        b = [bm.verts.new((h, y, z)) for y, z in puntos]
        n = len(puntos)
        bm.faces.new(a)
        bm.faces.new(tuple(reversed(b)))
        for i in range(n):
            bm.faces.new((a[i], a[(i + 1) % n], b[(i + 1) % n], b[i]))
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
        if bisel > 0:
            bmesh.ops.bevel(bm, geom=[e for e in bm.edges if e.calc_face_angle(0.0) > 0.6], offset=bisel, segments=2, profile=0.6, affect='EDGES', clamp_overlap=True)
        return self._mete(bm, Matrix.Translation(Vector(pos)) @ _giro(giro), mat, lambda p: Vector((p.y, p.x, p.z)), tono, musgo)

    def superficie(self, f, nu, nv, mat, grosor=0.0, tono=None, musgo=None):
        """Malla de f(u, v) con u, v en 0-1 (montones, sacos, cuencos)."""
        bm = bmesh.new()
        vs = [[bm.verts.new(f(i / nu, j / nv)) for j in range(nv + 1)] for i in range(nu + 1)]
        for i in range(nu):
            for j in range(nv):
                bm.faces.new((vs[i][j], vs[i + 1][j], vs[i + 1][j + 1], vs[i][j + 1]))
        bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=0.0008)
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
        if grosor:
            bmesh.ops.solidify(bm, geom=list(bm.faces), thickness=grosor)
        return self._mete(bm, Matrix.Identity(4), mat, lambda p: p.copy(), tono, musgo, liso=True)

    # --- acabado
    def termina(self, muestras=12):
        esc = bpy.context.scene
        for i, ob in enumerate(self.obs):
            k = list(self.origenes).index(ob['parte'])
            a = ob.data.attributes.new('parte', 'INT', 'FACE')
            for d in a.data:
                d.value = k
        luces = [o for o in self.obs if o.data.materials[0].name in BRILLAN]
        solidos = [o for o in self.obs if o not in luces]
        ob = _une(solidos)
        ob.name = self.nombre
        mw = ob.modifiers.new('n', 'WEIGHTED_NORMAL')
        mw.keep_sharp = True
        mw.weight = 60
        bpy.ops.object.modifier_apply(modifier='n')
        bpy.ops.object.mode_set(mode='EDIT')
        bpy.ops.mesh.select_all(action='SELECT')
        bpy.ops.uv.smart_project(angle_limit=math.radians(60), island_margin=0.0, area_weight=0.0, scale_to_bounds=False)
        bpy.ops.uv.average_islands_scale()
        bpy.ops.uv.pack_islands(margin_method='ADD', margin=1.2 / self.res, rotate=True, shape_method='AABB')
        bpy.ops.object.mode_set(mode='OBJECT')
        esc.render.engine = 'CYCLES'
        esc.cycles.samples = muestras
        esc.cycles.use_denoising = False
        esc.render.bake.margin = max(4, self.res // 256)
        for l in luces:
            l.hide_render = True
        _solo(ob)
        t0 = time.time()
        bpy.ops.object.bake(type='EMIT')
        print('  solo horno %.0f s' % (time.time() - t0), flush=True)
        fin = bpy.data.materials.new(self.nombre)
        fin.use_nodes = True
        bs = next(n for n in fin.node_tree.nodes if n.type == 'BSDF_PRINCIPLED')
        im = fin.node_tree.nodes.new('ShaderNodeTexImage')
        im.image = self.imagen
        fin.node_tree.links.new(im.outputs[0], bs.inputs['Base Color'])
        bs.inputs['Roughness'].default_value = 0.82
        ob.data.materials.clear()
        ob.data.materials.append(fin)
        for p in ob.data.polygons:
            p.material_index = 0
        if luces:
            for l in luces:
                l.hide_render = False
            ob = _une([ob] + luces)
        self.imagen.pack()
        # Una malla por parte, con su origen.
        nombres = list(self.origenes)
        hechos = []
        for k, nom in enumerate(nombres):
            me = ob.data.copy()
            bm = bmesh.new()
            bm.from_mesh(me)
            capa = bm.faces.layers.int['parte']
            bmesh.ops.delete(bm, geom=[f for f in bm.faces if f[capa] != k], context='FACES')
            if not bm.faces:
                bm.free()
                continue
            bm.transform(Matrix.Translation(-self.origenes[nom]))
            bm.to_mesh(me)
            bm.free()
            for a in ('lp', 'tono', 'musgo', 'parte'):
                if a in me.attributes:
                    me.attributes.remove(me.attributes[a])
            o = bpy.data.objects.new(nom or self.nombre, me)
            o.location = self.origenes[nom]
            esc.collection.objects.link(o)
            hechos.append(o)
        bpy.data.objects.remove(ob)
        for n, q in self.anclas.items():
            e = bpy.data.objects.new(n, None)
            e.location = q
            esc.collection.objects.link(e)
            hechos.append(e)
        for o in hechos[1:]:
            o.parent = hechos[0]
        return hechos


def _giro(g):
    return Matrix.Rotation(math.radians(g[2]), 4, 'Z') @ Matrix.Rotation(math.radians(g[1]), 4, 'Y') @ Matrix.Rotation(math.radians(g[0]), 4, 'X')


def _luz(n='luz'):
    base, luz, fuerza = BRILLAN[n]
    m = bpy.data.materials.get(n)
    if m is None:
        m = bpy.data.materials.new(n)
        m.use_nodes = True
        b = next(n for n in m.node_tree.nodes if n.type == 'BSDF_PRINCIPLED')
        b.inputs['Base Color'].default_value = (*lin(hexa(base)), 1)
        b.inputs['Emission Color'].default_value = (*lin(hexa(luz)), 1)
        b.inputs['Emission Strength'].default_value = fuerza
    return m


def _curva(ps, cerrada, paso):
    """Catmull-Rom con puntos cada `paso`."""
    n = len(ps)
    if n < 3 and not cerrada:
        k = max(2, int((ps[1] - ps[0]).length / paso))
        return [ps[0].lerp(ps[1], i / k) for i in range(k + 1)]
    sal = []
    for i in range(n if cerrada else n - 1):
        p0 = ps[(i - 1) % n] if (cerrada or i > 0) else ps[0]
        p1, p2 = ps[i], ps[(i + 1) % n]
        p3 = ps[(i + 2) % n] if (cerrada or i < n - 2) else ps[-1]
        k = max(1, int((p2 - p1).length / paso))
        for j in range(k):
            t = j / k
            sal.append(0.5 * ((2 * p1) + (p2 - p0) * t + (2 * p0 - 5 * p1 + 4 * p2 - p3) * t * t + (3 * p1 - p0 - 3 * p2 + p3) * t ** 3))
    if not cerrada:
        sal.append(ps[-1])
    return sal


def _solo(ob):
    bpy.ops.object.select_all(action='DESELECT')
    ob.select_set(True)
    bpy.context.view_layer.objects.active = ob


def _une(obs):
    bpy.ops.object.select_all(action='DESELECT')
    for o in obs:
        o.select_set(True)
    bpy.context.view_layer.objects.active = obs[0]
    if len(obs) > 1:
        bpy.ops.object.join()
    return bpy.context.view_layer.objects.active
