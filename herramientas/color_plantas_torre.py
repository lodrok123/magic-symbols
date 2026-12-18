"""12/12/2026 · Color de las plantas de la Torre Verde (Pablo: «ahora mismo cromáticamente solo hay marrón y satura»).

Una sola pasada sobre escenas/interiores_sumicio/Torre_*.tscn, que se puede repetir (no duplica nada):
  - los paños de muro (todo lo de Muros/ menos los pilares) pasan de la madera al muro de granito y cal de su planta;
  - el suelo de la planta baja pasa a losas de granito;
  - cada planta gana un nodo Alfombras y un nodo Luces, editables en el editor.
Los materiales quedan en arte/suelo_meshy/ (muro_torre_*.tres, alfombra_torre_*.tres): los colores se retocan allí.

Uso:  python herramientas/color_plantas_torre.py
"""
import os, re

RAIZ = os.path.normpath(os.path.join(os.path.dirname(__file__), '..'))
SALAS = os.path.join(RAIZ, 'escenas', 'interiores_sumicio')
MATS = os.path.join(RAIZ, 'arte', 'suelo_meshy')


def srgb(c):
    return 'Color(%.3f, %.3f, %.3f, 1)' % c


# Muros: color de la cal y cuánta piedra asoma. Todo apagado, nada saturado.
MUROS = {
    'aula':       {'cal': (0.86, 0.81, 0.70), 'desconchado': 0.18, 'zocalo': 0.62},   # cal crema: la planta de la puerta, luminosa
    'estudio':    {'cal': (0.63, 0.69, 0.57), 'desconchado': 0.14, 'zocalo': 0.62},   # verde salvia: la Torre Verde
    'biblioteca': {'cal': (0.52, 0.58, 0.64), 'desconchado': 0.12, 'zocalo': 0.62},   # azul pizarra: fresca, para leer
    'celdas':     {'cal': (0.80, 0.80, 0.76), 'desconchado': 0.26, 'zocalo': 0.62},   # cal blanca gastada: austera, mucha piedra
    'despacho':   {'cal': (0.31, 0.43, 0.35), 'desconchado': 0.06, 'zocalo': 0.90},   # verde botella con zócalo alto: el despacho
}
# Alfombras: fondo, cenefa y dibujo.
ALFOMBRAS = {
    # Las cenefas, en crema y ocre apagados: con la luz cálida, cualquier dorado se iba a amarillo (primera foto del 12/12).
    'aula':       ((0.52, 0.27, 0.21), (0.80, 0.74, 0.60), (0.26, 0.31, 0.41)),   # terracota sobre granito
    'estudio':    ((0.25, 0.29, 0.42), (0.68, 0.59, 0.43), (0.80, 0.75, 0.62)),   # añil
    'biblioteca': ((0.43, 0.19, 0.21), (0.64, 0.55, 0.40), (0.21, 0.31, 0.25)),   # vino
    'celdas_a':   ((0.58, 0.46, 0.28), (0.32, 0.25, 0.19), (0.80, 0.75, 0.62)),   # ocre
    'celdas_b':   ((0.23, 0.41, 0.41), (0.80, 0.75, 0.62), (0.56, 0.27, 0.20)),   # verde azulado
    'despacho':   ((0.45, 0.18, 0.17), (0.66, 0.56, 0.40), (0.19, 0.31, 0.23)),   # carmesí
}
# Por planta: escena, muro, alfombras [(material, x, z, ancho, fondo)], luces [(x, y, z, color, energía, alcance)].
PLANTAS = [
    ('Torre_0_Aula.tscn', 'aula', [
        ('aula', 0.0, -2.75, 4.6, 2.6),         # bajo los pupitres (12/12: corrida al norte, deja libre el ojo de la torre)
        ('aula', 0.0, 4.5, 1.3, 2.4),           # pasillo de la puerta
    ], [
        (-2.07, 1.7, -4.9, (0.86, 0.92, 1.00), 1.3, 7.5),   # luz de la ventana, fría
    ]),
    ('Torre_1_Estudio.tscn', 'estudio', [
        ('estudio', 0.0, -3.0, 3.4, 2.4),       # delante del atril
    ], [
        (0.0, 1.5, -2.6, (1.00, 0.76, 0.48), 1.1, 6.5),     # velas de los puestos
    ]),
    ('Torre_2_Biblioteca.tscn', 'biblioteca', [
        ('biblioteca', 0.0, -2.6, 4.0, 2.2),    # entre los anaqueles
    ], [
        (-2.07, 1.7, -4.9, (0.72, 0.83, 1.00), 1.4, 7.5),   # luz de ventana, azulada
    ]),
    ('Torre_3_Celdas.tscn', 'celdas', [
        ('celdas_a', -2.3, -3.75, 1.1, 0.7),    # a los pies de cada cama
        ('celdas_b', 1.86, -3.65, 1.1, 0.7),
        ('celdas_b', -2.36, 3.5, 1.1, 0.7),     # la de Mid
        ('celdas_a', 1.4, 3.5, 1.1, 0.7),
    ], [
        (-2.4, 1.2, -3.6, (1.00, 0.68, 0.40), 0.9, 4.5),    # candil de cada lado
        (2.0, 1.2, -3.6, (1.00, 0.68, 0.40), 0.9, 4.5),
        (-2.4, 1.2, 3.2, (1.00, 0.68, 0.40), 0.7, 4.0),
    ]),
    ('Torre_4_Despacho.tscn', 'despacho', [
        ('despacho', 0.0, -3.9, 5.6, 2.4),      # delante de Marimanta y sus cofres
    ], [
        (0.0, 1.8, -3.4, (1.00, 0.80, 0.52), 1.4, 7.0),     # luz cálida del despacho
    ]),
]


# Densidad mágica (decisión de Pablo MS-363, 11/12: «también puedes añadir más densidad ya que tenemos más assets (del tipo mágico)»).
# Las piezas son del pack Lost Cave (arte/lostcave, fuera de git): cada una es un Marker3D en el nodo Magia de la planta, con la pieza en
# metadata/pieza; interior_torre.gd la carga al montar si está (en otra máquina sin el pack, la planta sale sin ellas y no falla).
# (pieza, x, y, z, giro en grados, escala, luz o None). y = altura del sitio: 0,03 el suelo, 0,83 las mesas, 0,95 los pupitres, 1,55 los anaqueles.
AZUL = (0.45, 0.70, 1.00)
ROJO = (1.00, 0.45, 0.40)
VERDE = (0.55, 1.00, 0.70)
MAGIA = {
    'aula': [
        ('lost_crystal_blue_b', 5.0, 0.03, -5.0, 20, 0.7, AZUL),         # rincón del noreste
        ('lost_smallcrystals', 5.0, 0.03, 5.0, -30, 0.8, None),          # rincón del sureste
        ('lost_glowingplant_a', -5.1, 0.03, 4.9, 0, 1.0, VERDE),         # rincón del suroeste
        ('lost_glowingplant_b', -4.8, 0.03, 5.15, 40, 0.9, None),
        ('lost_bottle_a', -3.4, 0.83, -4.6, 0, 1.0, None),               # mesa de lectura de la ventana
        ('lost_candle_c', -0.7, 0.83, -4.5, 15, 1.0, None),
        ('lost_singlecrystal_blue_a', 1.9, 0.83, -4.7, 10, 0.45, None),  # mesa de lectura del este
        ('lost_bottle_c', 2.3, 0.83, -4.6, 0, 1.0, None),
    ],
    'estudio': [
        ('lost_crystal_red_a', 5.0, 0.03, -5.0, -15, 0.9, ROJO),
        ('lost_glowingplant_a', -5.1, 0.03, -5.0, 0, 1.0, VERDE),
        ('lost_glowingplant_b', -4.8, 0.03, -5.2, 60, 0.9, None),
        ('lost_bottle_e', -2.5, 0.95, -4.2, 0, 0.8, None),               # puesto 3
        ('lost_singlecrystal_red_a', 2.45, 0.95, -4.15, 30, 0.45, None), # puesto 4
        ('lost_smallcrystals', 5.0, 0.03, 5.0, 10, 0.7, None),
    ],
    'biblioteca': [
        ('lost_crystal_blue_a', 5.0, 0.03, -5.0, 25, 0.55, AZUL),
        ('lost_lantern', -2.8, 1.55, -4.25, 0, 1.0, None),               # encima del anaquel 2
        ('lost_bottle_a', 1.4, 1.55, -4.25, 0, 1.0, None),               # encima del anaquel 4
        ('lost_book_a', -1.0, 0.83, -3.4, 25, 1.0, None),                # mesa de lectura
        ('lost_candle_c', -3.8, 0.83, -3.3, 0, 1.0, None),
        ('lost_singlecrystal_blue_a', 0.25, 0.83, -3.45, -20, 0.45, None),
        ('lost_glowingplant_a', -5.1, 0.03, 5.0, 0, 1.0, VERDE),
    ],
    'celdas': [
        ('lost_lantern', -3.55, 0.03, -4.6, 0, 1.0, None),               # junto a cada cama
        ('lost_bottle_c', 2.95, 0.03, -4.5, 0, 1.0, None),
        ('lost_glowingplant_b', -3.6, 0.03, 4.6, 0, 1.0, VERDE),         # la cama de Mid
        ('lost_smallcrystals', 2.7, 0.03, 4.6, 45, 0.5, None),
        ('lost_crystal_blue_b', 5.0, 0.03, -5.0, -10, 0.6, AZUL),
    ],
    'despacho': [
        ('lost_crystal_red_a', -5.0, 0.03, -5.0, 10, 1.0, ROJO),         # los rincones de la Maestre
        ('lost_crystal_blue_b', 5.0, 0.03, -5.0, -25, 0.8, AZUL),
        ('lost_spiral_plant', -5.0, 0.03, 1.0, 0, 0.9, None),          # 12/12: la estantería ocupa ahora la pared oeste
        ('lost_glowingplant_a', 5.1, 0.03, -2.6, 0, 1.0, VERDE),
        ('lost_glowingplant_b', 4.85, 0.03, -2.35, 70, 0.9, None),
    ],
}


def escribir_materiales():
    for planta, m in MUROS.items():
        texto = ('[gd_resource type="ShaderMaterial" format=3]\n\n'
                 '[ext_resource type="Shader" path="res://arte/suelo_meshy/muro_torre_sumicio.gdshader" id="1"]\n\n'
                 '[resource]\nresource_name = "Muro torre %s"\nrender_priority = 0\nshader = ExtResource("1")\n'
                 'shader_parameter/cal = %s\nshader_parameter/desconchado = %.2f\nshader_parameter/alto_zocalo = %.2f\n'
                 % (planta, srgb(m['cal']), m['desconchado'], m['zocalo']))
        open(os.path.join(MATS, 'muro_torre_%s.tres' % planta), 'w', encoding='utf-8', newline='\n').write(texto)
    texto = ('[gd_resource type="ShaderMaterial" format=3]\n\n'
             '[ext_resource type="Shader" path="res://arte/suelo_meshy/muro_torre_sumicio.gdshader" id="1"]\n\n'
             '[resource]\nresource_name = "Losas torre"\nrender_priority = 0\nshader = ExtResource("1")\n'
             'shader_parameter/losas = true\n')
    open(os.path.join(MATS, 'losas_torre_sumicio.tres'), 'w', encoding='utf-8', newline='\n').write(texto)
    for nombre, (fondo, cenefa, dibujo) in ALFOMBRAS.items():
        texto = ('[gd_resource type="ShaderMaterial" format=3]\n\n'
                 '[ext_resource type="Shader" path="res://arte/suelo_meshy/alfombra_torre_sumicio.gdshader" id="1"]\n\n'
                 '[resource]\nresource_name = "Alfombra %s"\nrender_priority = 0\nshader = ExtResource("1")\n'
                 'shader_parameter/fondo = %s\nshader_parameter/cenefa = %s\nshader_parameter/dibujo = %s\n'
                 % (nombre, srgb(fondo), srgb(cenefa), srgb(dibujo)))
        open(os.path.join(MATS, 'alfombra_torre_%s.tres' % nombre), 'w', encoding='utf-8', newline='\n').write(texto)


def anadir_ext(t, tipo, ruta, ident):
    if 'id="%s"' % ident in t:
        return t
    linea = '[ext_resource type="%s" path="%s" id="%s"]\n' % (tipo, ruta, ident)
    ultimos = list(re.finditer(r'^\[ext_resource [^\n]*\n', t, re.M))
    pos = ultimos[-1].end()
    return t[:pos] + linea + t[pos:]


def cambiar_material(t, padre, condicion, ident):
    def sustituir(m):
        nombre = m.group(1)
        if not condicion(nombre):
            return m.group(0)
        return m.group(0).replace('material_override = ExtResource("madera_torre")',
                                  'material_override = ExtResource("%s")' % ident)
    return re.sub(r'\[node name="([^"]+)" type="MeshInstance3D" parent="%s"[^\]]*\]\n(?:[^\[\n].*\n)*' % re.escape(padre),
                  sustituir, t)


def procesar(archivo, planta, alfombras, luces):
    ruta = os.path.join(SALAS, archivo)
    t = open(ruta, encoding='utf-8').read()
    t = anadir_ext(t, 'Material', 'res://arte/suelo_meshy/muro_torre_%s.tres' % planta, 'muro_planta')
    t = cambiar_material(t, 'Muros', lambda n: not n.startswith('Pilar'), 'muro_planta')
    if planta == 'aula':
        t = anadir_ext(t, 'Material', 'res://arte/suelo_meshy/losas_torre_sumicio.tres', 'losas_torre')
        t = cambiar_material(t, 'Suelo', lambda n: True, 'losas_torre')
    for nombre in sorted({a[0] for a in alfombras}):
        t = anadir_ext(t, 'Material', 'res://arte/suelo_meshy/alfombra_torre_%s.tres' % nombre, 'alfombra_' + nombre)
    # Alfombras, Luces y Magia van al final: si ya estaban (otra pasada), se quitan y se vuelven a poner.
    # Lo que pone después herramientas/distribuir_torre.py (Vestido y Atrezo) se conserva tal cual.
    cola = ''
    marca = t.find('\n[node name="Alfombras" type="Node3D" parent="."]')
    if marca >= 0:
        fin = t.find('\n[node name="Vestido" type="Node3D" parent="."]', marca)
        cola = t[fin:] if fin >= 0 else ''
        t = t[:marca]
    t = t.rstrip('\n') + '\n'
    bloque = ['', '[node name="Alfombras" type="Node3D" parent="."]', '']
    for i, (mat, x, z, ancho, fondo) in enumerate(alfombras):
        bloque += ['[node name="Alfombra%s" type="MeshInstance3D" parent="Alfombras"]' % ('' if i == 0 else i + 1),
                   'transform = Transform3D(%.3f, 0, 0, 0, 0.02, 0, 0, 0, %.3f, %.3f, 0.04, %.3f)' % (ancho, fondo, x, z),
                   'material_override = ExtResource("alfombra_%s")' % mat,
                   'cast_shadow = 0',
                   'mesh = SubResource("ModuloMaderaTorre")', '']
    bloque += ['[node name="Luces" type="Node3D" parent="."]', '']
    for i, (x, y, z, color, energia, alcance) in enumerate(luces):
        bloque += ['[node name="Luz%s" type="OmniLight3D" parent="Luces"]' % ('' if i == 0 else i + 1),
                   'transform = Transform3D(1, 0, 0, 0, 1, 0, 0, 0, 1, %.3f, %.3f, %.3f)' % (x, y, z),
                   'light_color = %s' % srgb(color),
                   'light_energy = %.2f' % energia,
                   'omni_range = %.2f' % alcance, '']
    bloque += ['[node name="Magia" type="Node3D" parent="."]', '']
    vistos = {}
    for pieza, x, y, z, giro, escala, luz in MAGIA[planta]:
        vistos[pieza] = vistos.get(pieza, 0) + 1
        nombre = pieza.replace('lost_', '') + ('' if vistos[pieza] == 1 else str(vistos[pieza]))
        import math
        c, s = math.cos(math.radians(giro)) * escala, math.sin(math.radians(giro)) * escala
        bloque += ['[node name="%s" type="Marker3D" parent="Magia"]' % nombre,
                   'transform = Transform3D(%.4f, 0, %.4f, 0, %.4f, 0, %.4f, 0, %.4f, %.3f, %.3f, %.3f)' % (c, -s, escala, s, c, x, y, z),
                   'metadata/pieza = "%s"' % pieza]
        if luz:
            bloque.append('metadata/luz = %s' % srgb(luz))
        bloque.append('')
    t += '\n'.join(bloque)
    if cola:
        t = t.rstrip('\n') + '\n' + cola
    open(ruta, 'w', encoding='utf-8', newline='\n').write(t)
    print(archivo, 'listo')


if __name__ == '__main__':
    escribir_materiales()
    for archivo, planta, alfombras, luces in PLANTAS:
        procesar(archivo, planta, alfombras, luces)
