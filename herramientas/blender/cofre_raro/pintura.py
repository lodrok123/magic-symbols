# Material pintado del cofre raro: variante del de bosque03/taller.py para una pieza de 1 de ancho (vetas más menudas y suaves, sin nudos ni
# musgo, filo gastado fino y regulable por vértice). Se enchufa en taller.material sin tocar el archivo del taller.
# Atributos por vértice: `filo` (cuánto canto gastado, 0-1) y `fijo` (1 = sin la luz pintada por la normal: caras interiores de la tapa).
import bpy
import taller
from taller import Nodos, hexa

# nombre: (oscuro, medio, claro, filo, veta)
TONOS = {
    'azul': ('2e487e', '38578e', '43659b', '8fa9d0', 0.6),
    'azul_f': ('2e487e', '38578e', '406197', '8fa9d0', 0.6),
    'celeste': ('52b2ea', '62c4f4', '7cd4f9', 'd5f3ff', 0.2),
    'miel': ('9c5e20', 'b87528', 'ce8a35', 'ecb876', 0.85),
    'patin':    ('6a3b1c', '844f2a', '9c6338', 'e2ac74', 1.0),
    'correa': ('a8622f', 'bc763d', 'cc8749', 'e4aa70', 0.3),
    'correa_l': ('5e3319', '73401f', '854c27', 'b07444', 0.0),
    'gasto': ('9f7654', 'ae825e', 'c0946e', 'c0946e', 0.0),
    'int_c':    ('7d4420', '96562a', 'ad6a35', 'c98a52', 1.0),
    'int_t': ('8a5026', 'a26830', 'b67838', 'cf9456', 0.8),
    'int_r':    ('8a4f20', 'a6682c', 'bd7d3a', 'e0a662', 1.0),
    'metal': ('584e52', '645a5e', '6e6468', 'd8ccc8', 0.0),
    'metal_c': ('5e5458', '6b6064', '756a6e', 'd8ccc8', 0.0),
    'metal_o': ('2c2628', '3a3336', '453d40', '8a8082', 0.0),
    'remache_o': ('332e34', '3e383f', '49424a', '756c70', 0.0),
    'remache': ('4c464b', '5a5358', '696166', 'b3aaae', 0.0),
    'remache_l': ('645c62', '746b71', '847a80', 'd0c8c4', 0.0),
    'brillo': ('a79ca2', 'b8adb3', 'c9bfc4', 'ffffff', 0.0),
    'filo_m': ('c6babb', 'c6babb', 'c6babb', 'c6babb', 0.0),
    'domo': ('3c363c', '5e565c', '8e868c', 'd6ccd2', 0.0),
    'destello': ('8fd4fb', 'a9e2ff', 'c6eeff', 'ffffff', 0.0),
}


def material(nombre, imagen):
    m = bpy.data.materials.get('p_' + nombre)
    if m is not None:
        return m
    m = bpy.data.materials.new('p_' + nombre)
    m.use_nodes = True
    g = Nodos(m)
    osc, med, cla, filo, veta = TONOS[nombre]
    osc, med, cla, filo = (hexa(h) for h in (osc, med, cla, filo))
    if nombre == 'filo_m':                                          # filo claro del metal: color liso, sin sombras ni ruido
        return _sale(m, g, g.mezcla(0.0, filo, filo), imagen)
    if nombre == 'domo':
        return _sale(m, g, _domo(g, osc, med, cla, filo), imagen)
    if nombre.startswith(('metal', 'correa')):
        return _sale(m, g, _liso(g, nombre, osc, med, cla, filo), imagen)
    lp = g.atr('lp', 'Vector')
    tono = g.atr('tono')
    pos = g.n('ShaderNodeNewGeometry')
    grande = g.ruido(lp, 6.0, 2.0)
    if veta > 0:
        fibra = g.ruido(g.escala(lp, (3.0, 42.0, 42.0)), 1.0, 2.0, 0.5, 0.0)
        base = g.math('ADD', g.math('MULTIPLY', fibra, 0.65), g.math('MULTIPLY', grande, 0.35))
    else:
        fibra = g.ruido(lp, 22.0, 3.0, 0.6)
        base = g.math('ADD', g.math('MULTIPLY', fibra, 0.45), g.math('MULTIPLY', grande, 0.55))
    por_tabla = 0.34 if nombre.startswith('azul') else 0.14                # en la tapa, cada tabla con su azul
    base = g.math('ADD', base, g.math('MULTIPLY', g.math('SUBTRACT', tono, 0.5), por_tabla))
    col = g.mezcla(g.rango(base, 0.36, 0.48), osc, med)
    col = g.mezcla(g.rango(base, 0.54, 0.66), col, cla)
    if veta > 0:                                                  # pinceladas cortas a lo largo de la tabla
        trazo = g.ruido(g.escala(lp, (8.0, 80.0, 80.0)), 1.0, 0.0)
        col = g.mezcla(g.math('MULTIPLY', g.rango(trazo, 0.62, 0.66), 0.70 * veta), col, osc)
        luz_t = g.ruido(g.escala(lp, (7.0, 65.0, 65.0)), 1.0, 0.0)
        col = g.mezcla(g.math('MULTIPLY', g.rango(luz_t, 0.33, 0.29), 0.65 * veta), col, cla)
    # Filo claro y fino en las caras del bisel (atributo `canto`), a trozos.
    ao = g.n('ShaderNodeAmbientOcclusion', samples=16)
    ao.inputs['Distance'].default_value = 0.075
    aire = ao.outputs['AO']
    roto = g.rango(g.ruido(lp, 24.0, 2.0), 0.38, 0.56, 0.20, 1.0)
    fil = g.math('MULTIPLY', g.math('MULTIPLY', g.atr('canto'), g.atr('filo')), roto)
    col = g.mezcla(g.math('MULTIPLY', fil, 0.85, tope=True), col, filo)
    # Luz pintada suave: algo más clara arriba, huecos más oscuros.
    sep = g.n('ShaderNodeSeparateXYZ')
    g.une(pos.outputs['Normal'], sep.inputs[0])
    arriba = g.rango(sep.outputs[2], -0.7, 0.9, 0.84, 1.05)
    fijo = g.atr('fijo')
    arriba = g.math('ADD', g.math('MULTIPLY', arriba, g.math('SUBTRACT', 1.0, fijo)), g.math('MULTIPLY', fijo, 1.04))
    hueco = g.rango(aire, 0.15, 0.82, 0.42, 1.0)
    junta = g.n('ShaderNodeAmbientOcclusion', samples=16)          # línea oscura, como de tinta, donde una pieza toca a otra
    junta.inputs['Distance'].default_value = 0.016
    hueco = g.math('MULTIPLY', hueco, g.rango(junta.outputs['AO'], 0.35, 0.85, 0.55, 1.0))
    if nombre in ('int_c', 'int_t', 'int_r'):                      # el interior se oscurece hacia el fondo y las esquinas
        xyz = g.n('ShaderNodeSeparateXYZ')
        g.une(pos.outputs['Position'], xyz.inputs[0])
        ax = g.math('ABSOLUTE', xyz.outputs[0])
        if nombre == 'int_c':
            hondo = g.math('MULTIPLY', g.rango(xyz.outputs[2], 0.10, 0.34, 0.62, 1.0), g.rango(ax, 0.20, 0.42, 1.0, 0.72))
        else:
            hondo = g.math('MULTIPLY', g.rango(ax, 0.16, 0.43, 1.0, 0.56), g.rango(g.math('ABSOLUTE', xyz.outputs[1]), 0.08, 0.22, 1.0, 0.70))
        hueco = g.math('MULTIPLY', hondo, g.rango(aire, 0.15, 0.82, 0.70, 1.0))
    mul = g.n('ShaderNodeVectorMath', operation='SCALE')
    g.une(col, mul.inputs[0])
    g.une(g.math('MULTIPLY', arriba, hueco), mul.inputs['Scale'])
    return _sale(m, g, mul.outputs[0], imagen)


def _sale(m, g, color, imagen):
    em = g.n('ShaderNodeEmission')
    if isinstance(color, (tuple, list)):
        em.inputs[0].default_value = tuple(color) if len(color) == 4 else (*color, 1)
    else:
        g.une(color, em.inputs[0])
    sal = g.n('ShaderNodeOutputMaterial')
    g.une(em.outputs[0], sal.inputs[0])
    im = g.n('ShaderNodeTexImage')
    im.image = imagen
    g.t.nodes.active = im
    return m


def _liso(g, nombre, osc, med, cla, filo):
    """Metal y correas: color limpio. Metal = manchas muy suaves; correa = veta suave a lo largo (lp.x = recorrido)."""
    lp = g.atr('lp', 'Vector')
    if nombre.startswith('correa'):
        base = g.ruido(g.escala(lp, (3.0, 55.0, 55.0)), 1.0, 1.0)
        col = g.mezcla(g.rango(base, 0.30, 0.46), osc, med)
        col = g.mezcla(g.rango(base, 0.54, 0.68), col, cla)
        col = g.mezcla(g.math('MULTIPLY', g.math('MULTIPLY', g.atr('canto'), g.atr('filo')), 0.6, tope=True), col, filo)
    else:
        base = g.ruido(lp, 16.0, 1.0)
        col = g.mezcla(g.rango(base, 0.35, 0.50), osc, med)
        col = g.mezcla(g.rango(base, 0.50, 0.66), col, cla)
        # filo sobre la arista, de grosor e intensidad irregulares y con alguna interrupción
        ancho = g.rango(g.ruido(lp, 55.0, 1.0), 0.36, 0.64, 0.14, 0.46)
        linea = g.math('SUBTRACT', g.atr('arista'), g.math('SUBTRACT', 1.0, ancho))
        linea = g.math('MULTIPLY', linea, 9.0, tope=True)
        linea = g.math('MULTIPLY', linea, g.rango(g.ruido(lp, 34.0, 1.0), 0.37, 0.45))
        linea = g.math('MULTIPLY', linea, g.rango(g.ruido(lp, 30.0, 1.0), 0.35, 0.65, 0.45, 0.9))
        col = g.mezcla(linea, col, filo)
        motas = g.rango(g.ruido(lp, 95.0, 0.0), 0.805, 0.83)                     # pocas motas y arañazos claros
        raya = g.math('MULTIPLY', g.rango(g.ruido(g.escala(lp, (25.0, 260.0, 90.0)), 1.0, 0.0), 0.755, 0.775),
                      g.rango(g.ruido(lp, 20.0, 0.0), 0.56, 0.62))
        col = g.mezcla(g.math('MULTIPLY', g.math('MAXIMUM', motas, raya), 0.4), col, filo)
    pos = g.n('ShaderNodeNewGeometry')
    sep = g.n('ShaderNodeSeparateXYZ')
    g.une(pos.outputs['Normal'], sep.inputs[0])
    if nombre.startswith('correa'):
        luz = g.rango(sep.outputs[2], -0.7, 0.9, 0.86, 1.05)
    else:                                                          # el canto de abajo y el de la izquierda, en sombra
        luz = g.math('MULTIPLY', g.rango(sep.outputs[2], -0.8, 0.0, 0.55, 1.0), g.rango(sep.outputs[0], -0.9, 0.0, 0.70, 1.0))
    ao = g.n('ShaderNodeAmbientOcclusion', samples=16)
    ao.inputs['Distance'].default_value = 0.03
    luz = g.math('MULTIPLY', luz, g.rango(ao.outputs['AO'], 0.2, 0.8, 0.72, 1.0))
    mul = g.n('ShaderNodeVectorMath', operation='SCALE')
    g.une(col, mul.inputs[0])
    g.une(luz, mul.inputs['Scale'])
    return mul.outputs[0]


def _domo(g, osc, med, cla, brillo):
    """Remache abombado: claro arriba, borde de abajo oscuro y una estrella corta que sale del centro y se apaga (du, dv en radios)."""
    du, dv = g.atr('du'), g.atr('dv')
    col = g.mezcla(g.rango(dv, -0.75, 0.05), osc, med)
    col = g.mezcla(g.rango(dv, 0.0, 0.85), col, cla)
    r = g.math('SQRT', g.math('ADD', g.math('MULTIPLY', du, du), g.math('MULTIPLY', dv, dv)))
    borde = g.math('MULTIPLY', g.rango(r, 0.74, 0.92), g.rango(dv, 0.35, -0.35))
    col = g.mezcla(borde, col, hexa('1f1b1f'))
    estrella = None
    for dx, dy, largo in ((0.707, 0.707, 0.66), (-0.707, 0.707, 0.84), (-0.707, -0.707, 0.52), (0.707, -0.707, 0.60)):
        t = g.math('DIVIDE', g.math('ADD', g.math('MULTIPLY', du, dx), g.math('MULTIPLY', dv, dy)), largo)
        lado = g.math('ABSOLUTE', g.math('SUBTRACT', g.math('MULTIPLY', du, dy), g.math('MULTIPLY', dv, dx)))
        ancho = g.math('ADD', g.math('MULTIPLY', g.math('SUBTRACT', 1.0, t, tope=True), 0.085), 0.012)
        v = g.math('SUBTRACT', 1.0, g.math('DIVIDE', lado, ancho), tope=True)
        v = g.math('MULTIPLY', v, g.math('SUBTRACT', 1.0, t, tope=True))
        v = g.math('MULTIPLY', v, g.math('GREATER_THAN', t, 0.0))
        estrella = v if estrella is None else g.math('MAXIMUM', estrella, v)
    return g.mezcla(g.math('MULTIPLY', estrella, 1.6, tope=True), col, brillo)


def enchufa():
    """Hace que taller.Pieza pinte con estos materiales y que la gema sea un material aparte con emisión."""
    taller.material = material
    taller.BRILLAN['cofre_raro_gema'] = ('2580d8', '2a8ae0', 0.22)
