# Materiales pintados de la tapadera (se hornean por emisión en el atlas). Nada de luz direccional: la pieza gira; solo oclusión
# en los huecos, desgaste en los cantos y las manchas que la lámina pone en sitios fijos (brillo, hollín), que van por atributos.
# Atributos por vértice: hollin, brillo, hondo (abolladuras), filo (canto gastado), oscuro (surcos), s (a lo largo del trapo).
import bpy
import math
import taller
from taller import Nodos, hexa


def _ruido(g, v, escala, det=2.0, rug=0.55):
    return g.ruido(v, escala, det, rug)


def _voro(g, v, escala, salida='Color'):
    x = g.n('ShaderNodeTexVoronoi', feature='F1')
    g.une(v, x.inputs['Vector'])
    x.inputs['Scale'].default_value = escala
    if salida == 'Color':
        s = g.n('ShaderNodeSeparateXYZ')
        g.une(x.outputs['Color'], s.inputs[0])
        return s.outputs[0]
    return x.outputs['Distance']


def _torcido(g, p, k, e):
    """Coordenada retorcida con ruido: celdas irregulares, no una rejilla."""
    n = g.n('ShaderNodeTexNoise')
    g.une(p, n.inputs['Vector'])
    n.inputs['Scale'].default_value = e
    s = g.n('ShaderNodeVectorMath', operation='SCALE')
    g.une(n.outputs['Color'], s.inputs[0])
    s.inputs['Scale'].default_value = k
    t = g.n('ShaderNodeVectorMath', operation='ADD')
    g.une(p, t.inputs[0])
    g.une(s.outputs[0], t.inputs[1])
    return t.outputs[0]


def _tres(g, base, osc, med, cla, a=0.36, b=0.50, c=0.64):
    col = g.mezcla(g.rango(base, a, b), osc, med)
    return g.mezcla(g.rango(base, b, c), col, cla)


def _por(g, col, f):
    m = g.n('ShaderNodeVectorMath', operation='SCALE')
    g.une(col, m.inputs[0])
    g.une(f, m.inputs['Scale'])
    return m.outputs[0]


def _ao(g, dist, minimo, a=0.25, b=0.85):
    ao = g.n('ShaderNodeAmbientOcclusion', samples=16)
    ao.inputs['Distance'].default_value = dist
    return g.rango(ao.outputs['AO'], a, b, minimo, 1.0)


def _raya(g, p, giro, umbral):
    return g.rango(g.ruido(g.escala(p, giro), 1.0, 0.0), umbral, umbral + 0.03)


def _altura(g, p, nombre):
    """Relieve fino de cada material, en unidades del juego (lo grande ya está en la malla)."""
    def por(a, k):
        return g.math('MULTIPLY', a, k)

    def suma(*v):
        t = v[0]
        for x in v[1:]:
            t = g.math('ADD', t, x)
        return t

    if nombre in ('cobre', 'cobre_d', 'cerco'):
        d = _voro(g, _torcido(g, p, 0.012, 120.0), 95.0, 'Distance')
        hoyo = g.math('MULTIPLY', d, d)                              # cuenco: hondo en el centro de la celda
        k = 0.0016 if nombre == 'cobre' else 0.0010
        h = suma(por(hoyo, k), por(_ruido(g, p, 150.0, 2.0), 0.00018),
                 por(_raya(g, p, (420.0, 40.0, 200.0), 0.70), -0.00030), por(_raya(g, p, (60.0, 460.0, 200.0), 0.72), -0.00025))
        if nombre == 'cobre':
            h = suma(h, por(g.atr('golpe'), -0.0007), por(g.atr('cresta'), 0.0004))
        return h
    if nombre == 'hierro':
        return suma(por(_ruido(g, p, 210.0, 2.0, 0.6), 0.0006), por(_ruido(g, p, 70.0, 2.0), 0.0010),
                    por(_raya(g, p, (380.0, 130.0, 200.0), 0.70), -0.0005))
    if nombre == 'remache':
        return por(_ruido(g, p, 220.0, 2.0), 0.0004)
    if nombre == 'laton':
        d = _voro(g, p, 130.0, 'Distance')
        return suma(por(g.math('MULTIPLY', d, d), 0.0008), por(_ruido(g, p, 200.0, 2.0), 0.0003))
    if nombre in ('cuero', 'cuero2'):
        grieta = g.rango(_voro(g, _torcido(g, p, 0.01, 100.0), 110.0, 'Distance'), 0.70, 0.95)
        return suma(por(grieta, -0.0009), por(_ruido(g, p, 240.0, 3.0, 0.6), 0.0007), por(_ruido(g, p, 55.0, 2.0), 0.0012))
    if nombre == 'saco':
        s = g.n('ShaderNodeSeparateXYZ')
        g.une(p, s.inputs[0])
        ruido = g.math('MULTIPLY', g.math('SUBTRACT', _ruido(g, p, 75.0), 0.5), 7.0)
        hx = g.math('SINE', g.math('ADD', g.math('MULTIPLY', s.outputs[0], math.tau / 0.0078), ruido))
        hy = g.math('SINE', g.math('ADD', g.math('MULTIPLY', s.outputs[1], math.tau / 0.0078), ruido))
        return suma(por(hx, 0.0006), por(hy, 0.0006))
    if nombre == 'madera':
        return suma(por(g.ruido(g.escala(p, (150.0, 14.0, 150.0)), 1.0, 2.0), 0.0022),
                    por(g.rango(g.ruido(g.escala(p, (260.0, 18.0, 260.0)), 1.0, 0.0), 0.62, 0.70), -0.0007))
    if nombre == 'trapo':
        return suma(por(_voro(g, p, 230.0, 'Distance'), 0.0009), por(_ruido(g, p, 38.0, 2.0), 0.0035))
    return None


def a_relieve(m, imagen):
    """Deja el material sacando su normal (bisel de los cantos + relieve fino) y apunta la imagen del horno."""
    t = m.node_tree
    sal = next(n for n in t.nodes if n.type == 'OUTPUT_MATERIAL')
    t.links.new(t.nodes['relieve'].outputs[0], sal.inputs[0])
    t.nodes['horno'].image = imagen
    t.nodes.active = t.nodes['horno']


def _sale(m, g, color, imagen):
    em = g.n('ShaderNodeEmission')
    g.une(color, em.inputs[0])
    sal = g.n('ShaderNodeOutputMaterial')
    g.une(em.outputs[0], sal.inputs[0])
    im = g.n('ShaderNodeTexImage')
    im.image = imagen
    im.name = 'horno'
    g.t.nodes.active = im
    bisel = g.n('ShaderNodeBevel', samples=6)
    bisel.inputs['Radius'].default_value = 0.0022
    normal = bisel.outputs[0]
    nombre = m.name[2:]
    h = _altura(g, g.atr('lp', 'Vector'), nombre)
    if h is not None:
        bump = g.n('ShaderNodeBump')
        bump.inputs['Strength'].default_value = 1.0
        bump.inputs['Distance'].default_value = 1.0
        g.une(h, bump.inputs['Height'])
        g.une(normal, bump.inputs['Normal'])
        normal = bump.outputs[0]
    dif = g.n('ShaderNodeBsdfDiffuse')
    dif.name = 'relieve'
    g.une(normal, dif.inputs['Normal'])
    return m


def _cobre(g, p, dentro):
    """Cobre martillado: golpes menudos (celdas), manchas anchas y motas."""
    def torcido(k, e):
        t = g.n('ShaderNodeVectorMath', operation='ADD')
        g.une(p, t.inputs[0])
        n = g.n('ShaderNodeTexNoise')
        g.une(p, n.inputs['Vector'])
        n.inputs['Scale'].default_value = e
        s = g.n('ShaderNodeVectorMath', operation='SCALE')
        g.une(n.outputs['Color'], s.inputs[0])
        s.inputs['Scale'].default_value = k
        g.une(s.outputs[0], t.inputs[1])
        return t.outputs[0]
    pt = torcido(0.022, 110.0)
    celda = _voro(g, pt, 78.0)
    menudo = _voro(g, p, 190.0)
    grande = _ruido(g, p, 11.0, 3.0, 0.6)
    medio = _ruido(g, p, 34.0, 3.0, 0.6)
    base = g.math('ADD', g.math('MULTIPLY', grande, 0.50), g.math('MULTIPLY', medio, 0.22))
    base = g.math('ADD', base, g.math('MULTIPLY', celda, 0.14))
    base = g.math('ADD', base, g.math('MULTIPLY', menudo, 0.07))
    if dentro:
        col = _tres(g, base, hexa('3b241d'), hexa('573327'), hexa('7c3f2a'), 0.39, 0.50, 0.62)
    else:
        col = _tres(g, base, hexa('832a14'), hexa('a93f1e'), hexa('ca592e'), 0.37, 0.49, 0.63)
    # picadas del martillo: arco claro y punto oscuro
    dist = _voro(g, pt, 78.0, 'Distance')
    col = g.mezcla(g.math('MULTIPLY', g.rango(dist, 0.55, 0.90), 0.42), col, hexa('3a130c') if not dentro else hexa('22120e'))
    motas = g.rango(_ruido(g, p, 150.0, 0.0), 0.74, 0.80)
    col = g.mezcla(g.math('MULTIPLY', motas, 0.35), col, hexa('d8714a') if not dentro else hexa('70351f'))
    motas2 = g.rango(_ruido(g, g.escala(p, (1.0, 1.0, 1.0)), 120.0, 0.0), 0.26, 0.20)
    col = g.mezcla(g.math('MULTIPLY', motas2, 0.5), col, hexa('4a1c12'))
    return col, celda, medio


def material(nombre, imagen):
    m = bpy.data.materials.get('p_' + nombre)
    if m is not None:
        return m
    m = bpy.data.materials.new('p_' + nombre)
    m.use_nodes = True
    g = Nodos(m)
    p = g.atr('lp', 'Vector')
    filo_t = g.math('MAXIMUM', g.atr('filo'), g.atr('arista'))        # arista: por cara (biseles y labios, sin derrame)
    if nombre in ('cobre', 'cobre_d', 'cerco'):
        dentro = nombre == 'cobre_d'
        pt = _torcido(g, p, 0.020, 110.0)
        grande = _ruido(g, p, 11.0, 3.0, 0.6)
        medio = _ruido(g, p, 34.0, 2.0, 0.55)
        base = g.math('ADD', g.math('MULTIPLY', grande, 0.46), g.math('MULTIPLY', medio, 0.27))
        base = g.math('ADD', base, g.math('MULTIPLY', _voro(g, pt, 80.0), 0.27))
        if dentro:
            col = _tres(g, base, hexa('43291f'), hexa('4d2f24'), hexa('593427'), 0.40, 0.50, 0.62)
            col = g.mezcla(g.math('MULTIPLY', g.rango(_ruido(g, p, 24.0, 4.0, 0.62), 0.48, 0.66), 0.45), col, hexa('6e2c1a'))
            col = g.mezcla(g.math('MULTIPLY', g.atr('oscuro'), 0.75), col, hexa('1f110d'))
        else:
            col = _tres(g, base, hexa('953318'), hexa('a94020'), hexa('ba4d27'), 0.37, 0.50, 0.64)
            dist = _voro(g, pt, 80.0, 'Distance')
            col = g.mezcla(g.math('MULTIPLY', g.rango(dist, 0.55, 0.90), 0.10), col, hexa('611c0e'))
            col = g.mezcla(g.math('MULTIPLY', g.rango(_voro(g, _torcido(g, p, 0.008, 90.0), 140.0, 'Distance'), 0.50, 0.15), 0.06), col, hexa('d96a38'))
            col = g.mezcla(g.math('MULTIPLY', g.atr('oscuro'), 0.74), col, hexa('3d120a'))
            # color de cada golpe, del mismo campo que mueve la malla: el fondo algo más hondo de tono y el canto más claro
            col = g.mezcla(g.math('MULTIPLY', g.rango(g.atr('golpe'), 0.35, 1.0), 0.30), col, hexa('6e2210'))
            col = g.mezcla(g.math('MULTIPLY', g.atr('cresta'), 0.40), col, hexa('d96d3c'))
            # el brillo lo pone la luz; aquí solo un resto suave donde lo junta la lámina
            col = g.mezcla(g.math('MULTIPLY', g.rango(g.atr('brillo'), 0.10, 1.0), 0.22), col, hexa('d8703f'))
            ho = g.atr('hollin')
            n1 = g.math('SUBTRACT', _ruido(g, p, 38.0, 5.0, 0.68), 0.5)
            n2 = g.math('SUBTRACT', _ruido(g, p, 120.0, 2.0, 0.6), 0.5)
            h = g.math('ADD', ho, g.math('ADD', g.math('MULTIPLY', n1, 2.3), g.math('MULTIPLY', n2, 1.7)))
            h = g.math('MULTIPLY', h, g.rango(ho, 0.0, 0.22))
            hcol = _tres(g, _ruido(g, p, 70.0, 3.0, 0.65), hexa('251712'), hexa('34211a'), hexa('472a1e'), 0.40, 0.52, 0.66)
            col = g.mezcla(g.math('MULTIPLY', g.rango(h, 0.22, 0.62), 0.93, tope=True), col, hcol)
            col = g.mezcla(g.math('MULTIPLY', g.atr('hondo'), 0.55), col, hexa('34100a'))
        col = g.mezcla(g.math('MULTIPLY', g.atr('sombra'), 0.50), col, hexa('2a0d07') if not dentro else hexa('150b08'))
        roto = g.rango(_ruido(g, p, 75.0, 3.0, 0.65), 0.34, 0.54, 0.45, 1.0)
        col = g.mezcla(g.math('MULTIPLY', g.math('MULTIPLY', filo_t, roto), 0.62, tope=True), col, hexa('e3804c'))
        chispa = g.math('MULTIPLY', filo_t, g.rango(_ruido(g, p, 100.0, 1.0), 0.58, 0.66))
        col = g.mezcla(g.math('MULTIPLY', chispa, 0.30), col, hexa('ffc590'))
        col = _por(g, col, _ao(g, 0.022, 0.55))
    elif nombre in ('hierro', 'remache'):
        base = _ruido(g, p, 20.0, 2.0, 0.5)
        if nombre == 'remache':
            col = _tres(g, base, hexa('4f3e37'), hexa('56453d'), hexa('615047'), 0.40, 0.50, 0.60)
            col = g.mezcla(g.atr('brillo'), col, hexa('d3c0b4'))
        else:
            col = _tres(g, base, hexa('50433e'), hexa('574944'), hexa('60524c'), 0.40, 0.50, 0.60)
            col = g.mezcla(g.math('MULTIPLY', g.rango(_ruido(g, p, 70.0, 3.0, 0.6), 0.52, 0.66), 0.35), col, hexa('45342c'))
            # arañazos finos
            for giro, umbral in (((380.0, 130.0, 200.0), 0.715),):
                raya = g.rango(g.ruido(g.escala(p, giro), 1.0, 0.0), umbral, umbral + 0.02)
                col = g.mezcla(g.math('MULTIPLY', g.math('MULTIPLY', raya, g.rango(_ruido(g, p, 26.0, 0.0), 0.50, 0.60)), 0.55), col, hexa('8e7c72'))
        ox = g.math('MULTIPLY', g.atr('oxido'), g.rango(_ruido(g, p, 55.0, 4.0, 0.65), 0.47, 0.60))
        col = g.mezcla(g.math('MULTIPLY', ox, 0.9), col, hexa('733a22'))
        col = g.mezcla(g.math('MULTIPLY', g.atr('oscuro'), 0.8), col, hexa('2a1e1b'))
        col = g.mezcla(g.math('MULTIPLY', g.atr('sombra'), 0.7), col, hexa('2b1f1b'))
        fil = g.math('MULTIPLY', filo_t, g.rango(_ruido(g, p, 60.0, 2.0), 0.34, 0.52, 0.6, 1.0))
        col = g.mezcla(g.math('MULTIPLY', fil, 0.92), col, hexa('c9b4a8'))
        col = _por(g, col, _ao(g, 0.016, 0.5))
    elif nombre == 'laton':
        col = _tres(g, _ruido(g, p, 26.0, 3.0, 0.55), hexa('7a4f19'), hexa('875a1d'), hexa('976822'), 0.40, 0.50, 0.60)
        man = g.rango(_ruido(g, p, 80.0, 2.0, 0.6), 0.66, 0.72)
        col = g.mezcla(g.math('MULTIPLY', man, 0.35), col, hexa('6b4515'))
        col = g.mezcla(g.math('MULTIPLY', g.atr('oscuro'), 0.82), col, hexa('45270a'))
        col = g.mezcla(g.math('MULTIPLY', g.atr('brillo'), 0.9, tope=True), col, hexa('dcae52'))
        col = g.mezcla(g.math('MULTIPLY', filo_t, 0.85), col, hexa('ecca7c'))
        col = _por(g, col, _ao(g, 0.014, 0.55))
    elif nombre in ('cuero', 'cuero2'):
        base = _ruido(g, p, 24.0, 3.0, 0.55)
        if nombre == 'cuero':
            col = _tres(g, base, hexa('56301f'), hexa('5e3624'), hexa('683d29'), 0.40, 0.50, 0.60)
        else:
            col = _tres(g, base, hexa('47281b'), hexa('4f2e1f'), hexa('593424'), 0.40, 0.50, 0.60)
        col = g.mezcla(g.math('MULTIPLY', g.rango(_ruido(g, p, 55.0, 4.0, 0.65), 0.50, 0.66), 0.45), col, hexa('2e1a11'))
        col = g.mezcla(g.math('MULTIPLY', g.rango(_ruido(g, p, 90.0, 3.0, 0.6), 0.60, 0.70), 0.35), col, hexa('8a5638'))
        grieta = g.rango(_voro(g, p, 110.0, 'Distance'), 0.78, 0.96)
        col = g.mezcla(g.math('MULTIPLY', grieta, 0.18), col, hexa('24140e'))
        col = g.mezcla(g.math('MULTIPLY', g.atr('oscuro'), 0.85), col, hexa('150a06'))
        col = g.mezcla(g.math('MULTIPLY', filo_t, 0.85), col, hexa('a8734e'))
        col = _por(g, col, _ao(g, 0.018, 0.45))
    elif nombre == 'saco':
        base = g.math('ADD', g.math('MULTIPLY', _ruido(g, p, 22.0, 3.0, 0.6), 0.6), g.math('MULTIPLY', _voro(g, p, 150.0), 0.3))
        col = _tres(g, base, hexa('704522'), hexa('946233'), hexa('b17e48'), 0.35, 0.48, 0.62)
        # trama de la arpillera: hilos cruzados
        s = g.n('ShaderNodeSeparateXYZ')
        g.une(p, s.inputs[0])
        ruido = g.math('MULTIPLY', g.math('SUBTRACT', _ruido(g, p, 75.0), 0.5), 7.0)
        hx = g.math('SINE', g.math('ADD', g.math('MULTIPLY', s.outputs[0], math.tau / 0.0078), ruido))
        hy = g.math('SINE', g.math('ADD', g.math('MULTIPLY', s.outputs[1], math.tau / 0.0078), ruido))
        col = g.mezcla(g.math('MULTIPLY', g.rango(g.math('MINIMUM', hx, hy), -0.4, -0.95), 0.45), col, hexa('3f2612'))
        col = g.mezcla(g.math('MULTIPLY', g.rango(g.math('MAXIMUM', hx, hy), 0.7, 0.98), 0.45), col, hexa('d3a468'))
        col = g.mezcla(g.math('MULTIPLY', g.atr('filo'), 0.6), col, hexa('c4955a'))
        col = _por(g, col, _ao(g, 0.03, 0.42))
    elif nombre == 'madera':
        veta = g.ruido(g.escala(p, (150.0, 14.0, 150.0)), 1.0, 2.0)
        base = g.math('ADD', g.math('MULTIPLY', veta, 0.75), g.math('MULTIPLY', _ruido(g, p, 18.0), 0.25))
        col = _tres(g, base, hexa('8a5526'), hexa('bb8146'), hexa('e0ae6e'), 0.38, 0.50, 0.62)
        col = g.mezcla(g.math('MULTIPLY', g.atr('oscuro'), 0.65), col, hexa('4a2a10'))
        raya = g.rango(g.ruido(g.escala(p, (260.0, 18.0, 260.0)), 1.0, 0.0), 0.64, 0.70)
        col = g.mezcla(g.math('MULTIPLY', raya, 0.75), col, hexa('3c200c'))
        col = g.mezcla(g.math('MULTIPLY', g.atr('filo'), 0.8), col, hexa('f2cb8e'))
        col = _por(g, col, _ao(g, 0.018, 0.5))
    elif nombre == 'trapo':
        base = g.math('ADD', g.math('MULTIPLY', _ruido(g, p, 16.0, 2.0, 0.5), 0.55), g.math('MULTIPLY', _voro(g, p, 230.0), 0.45))
        col = _tres(g, base, hexa('97271d'), hexa('ad3025'), hexa('c03c2d'), 0.36, 0.50, 0.64)
        col = g.mezcla(g.math('MULTIPLY', g.rango(_voro(g, p, 190.0, 'Distance'), 0.55, 0.85), 0.30), col, hexa('7a1c15'))
        col = g.mezcla(g.math('MULTIPLY', g.atr('oscuro'), 0.82), col, hexa('5c140f'))
        col = g.mezcla(g.math('MULTIPLY', g.atr('filo'), 0.75), col, hexa('d24b39'))
        col = g.mezcla(g.math('MULTIPLY', g.atr('arista'), 0.8), col, hexa('d55541'))
        col = _por(g, col, _ao(g, 0.02, 0.6))
    elif nombre == 'negro':
        col = g.mezcla(0.0, hexa('180b07'), hexa('180b07'))
    else:
        raise ValueError(nombre)
    return _sale(m, g, col, imagen)
