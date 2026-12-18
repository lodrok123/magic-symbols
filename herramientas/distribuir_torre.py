"""12/12/2026 · Revisión del interior de la Torre Verde, B3 a B5 (Pablo: «haz también B3 a B5 de la torre y añade elementos de los
packs dentro con sentido»).

Una pasada sobre escenas/interiores_sumicio/Torre_*.tscn que se puede repetir:
  - B4: el «hueco central» pasa a ser un hueco de verdad, el OJO DE LA TORRE: un pozo cuadrado con barandilla por los cuatro lados y un
    haz de luz verde que sube desde la piedra rúnica del aula y atraviesa las cinco plantas. En el despacho acaba en un cristal que flota.
    Las piezas: arte/piezas/sumicio/ojo_torre.tscn (plantas 1-4) y ojo_torre_base.tscn (aula). El suelo se recorta alrededor del pozo.
  - B3: los muebles altos de la mitad sur (la que queda entre la cámara y la sala) se llevan al norte o a los muros de los lados.
  - Vestido y Atrezo: piezas de los packs con su sentido en cada planta (estandartes, bancos, herbolario, cestos, lavamanos…).
    Vestido son instancias (las piezas están en git). Atrezo son marcadores de Lost Cave, como Magia (el pack está fuera de git).
B5 (la cámara) está en escenas/interior_torre.gd.

Uso:  python herramientas/distribuir_torre.py
"""
import math, os, re

RAIZ = os.path.normpath(os.path.join(os.path.dirname(__file__), '..'))
SALAS = os.path.join(RAIZ, 'escenas', 'interiores_sumicio')
PIEZAS = os.path.join(RAIZ, 'arte', 'piezas', 'sumicio')

# El pozo: hueco de ±MEDIO_HUECO metros en el centro de la sala; la barandilla, a ±LADO_BARANDA.
MEDIO_HUECO = 0.85
LADO_BARANDA = 1.0
BARANDA = (5.8, 3.31, 1.45)          # escala de torre_barandilla.res (0,40 × 0,19 × 0,22): 2,32 m de largo y 0,63 de alto
VERDE_OJO = (0.55, 0.95, 0.75)


def rot(giro, sx=1.0, sy=1.0, sz=1.0):
    """Filas de la base de Godot (Transform3D de .tscn) para un giro en grados sobre Y y una escala."""
    c, s = math.cos(math.radians(giro)), math.sin(math.radians(giro))
    return [c * sx, 0, s * sz, 0, sy, 0, -s * sx, 0, c * sz]


def tr(base, x, y, z):
    return 'Transform3D(%s, %.4f, %.4f, %.4f)' % (', '.join('%.6g' % v for v in base), x, y, z)


# ─────────────────────────────── las dos piezas del ojo de la torre ───────────────────────────────

def barandas():
    """Cuatro barandillas alrededor del pozo, cada una con su colisión (metadata/colision_malla)."""
    sx, sy, sz = BARANDA
    lados = [('BarandaNorte', 0, 0.0, -LADO_BARANDA), ('BarandaSur', 180, 0.0, LADO_BARANDA),
             ('BarandaEste', 90, LADO_BARANDA, 0.0), ('BarandaOeste', -90, -LADO_BARANDA, 0.0)]
    out = []
    for nombre, giro, x, z in lados:
        out += ['[node name="%s" type="MeshInstance3D" parent="."]' % nombre,
                'transform = %s' % tr(rot(giro, sx, sy, sz), x, 0, z),
                'material_override = ExtResource("madera")',
                'instance_shader_parameters/tablones = false',
                'mesh = ExtResource("baranda")',
                'metadata/colision_malla = &"Ojo%s"' % nombre, '']
    return out


def cabecera(extra_ext, extra_sub):
    ext = ['[ext_resource type="ArrayMesh" path="res://arte/meshy/piezas/torre_barandilla.res" id="baranda"]',
           '[ext_resource type="Material" path="res://arte/suelo_meshy/madera_torre_sumicio.tres" id="madera"]',
           '[ext_resource type="Shader" path="res://arte/suelo_meshy/haz_torre_sumicio.gdshader" id="haz"]'] + extra_ext
    sub = ['[sub_resource type="CylinderMesh" id="cilindro"]', 'top_radius = 0.5', 'bottom_radius = 0.5', 'height = 1.0',
           'radial_segments = 24', 'rings = 6', 'cap_top = false', 'cap_bottom = false', '',
           '[sub_resource type="ShaderMaterial" id="mat_haz"]', 'render_priority = 0', 'shader = ExtResource("haz")',
           'shader_parameter/color = Color(%.2f, %.2f, %.2f, 1)' % VERDE_OJO, ''] + extra_sub
    return ['[gd_scene format=3]', ''] + ext + [''] + sub


def luz(y, energia, alcance):
    return ['[node name="Luz" type="OmniLight3D" parent="."]',
            'transform = Transform3D(1, 0, 0, 0, 1, 0, 0, 0, 1, 0, %.2f, 0)' % y,
            'light_color = Color(%.2f, %.2f, %.2f, 1)' % VERDE_OJO,
            'light_energy = %.2f' % energia, 'omni_range = %.2f' % alcance, '']


def haz(y_bajo, y_alto, radio):
    alto = y_alto - y_bajo
    return ['[node name="Haz" type="MeshInstance3D" parent="."]',
            'transform = %s' % tr([radio / 0.5, 0, 0, 0, alto, 0, 0, 0, radio / 0.5], 0, (y_alto + y_bajo) / 2, 0),
            'cast_shadow = 0', 'mesh = SubResource("cilindro")', 'surface_material_override/0 = SubResource("mat_haz")', '']


def escribir_ojos():
    # Plantas 1-4: pozo de granito que baja 2,6 m hasta un fondo en penumbra; el haz sube desde el fondo y se apaga encima de la planta.
    lineas = cabecera(['[ext_resource type="Material" path="res://arte/suelo_meshy/muro_torre_celdas.tres" id="piedra"]'],
                      ['[sub_resource type="BoxMesh" id="caja"]', 'size = Vector3(1, 1, 1)', '',
                       '[sub_resource type="StandardMaterial3D" id="mat_fondo"]', 'albedo_color = Color(0.05, 0.07, 0.06, 1)',
                       'emission_enabled = true', 'emission = Color(%.2f, %.2f, %.2f, 1)' % VERDE_OJO,
                       'emission_energy_multiplier = 0.35', ''])
    lineas += ['[node name="OjoTorre" type="Node3D"]', 'metadata/nota = "Hueco central de la Torre Verde (revisión B4, 12/12/2026)"', '']
    lineas += barandas()
    m = MEDIO_HUECO
    for nombre, x, z, ex, ez in [('PozoNorte', 0, -m - 0.05, 2 * m + 0.2, 0.1), ('PozoSur', 0, m + 0.05, 2 * m + 0.2, 0.1),
                                 ('PozoEste', m + 0.05, 0, 0.1, 2 * m + 0.2), ('PozoOeste', -m - 0.05, 0, 0.1, 2 * m + 0.2)]:
        lineas += ['[node name="%s" type="MeshInstance3D" parent="."]' % nombre,
                   'transform = %s' % tr([ex, 0, 0, 0, 2.6, 0, 0, 0, ez], x, -1.36, z),
                   'material_override = ExtResource("piedra")', 'mesh = SubResource("caja")', '']
    lineas += ['[node name="Fondo" type="MeshInstance3D" parent="."]',
               'transform = %s' % tr([2 * m + 0.2, 0, 0, 0, 0.1, 0, 0, 0, 2 * m + 0.2], 0, -2.66, 0),
               'material_override = SubResource("mat_fondo")', 'mesh = SubResource("caja")', '']
    lineas += haz(-2.6, 2.6, 0.62)
    lineas += luz(-0.35, 1.1, 3.4)
    open(os.path.join(PIEZAS, 'ojo_torre.tscn'), 'w', encoding='utf-8', newline='\n').write('\n'.join(l for l in lineas if l is not None))

    # Planta baja: el origen de la luz. La piedra rúnica en el suelo y un cristal encima, con la misma barandilla.
    lineas = cabecera(['[ext_resource type="ArrayMesh" path="res://arte/meshy/piezas/sumicio_piedra_runica.res" id="piedra_runica"]',
                       '[ext_resource type="PackedScene" path="res://arte/piezas/cristal_sanctuario.tscn" id="cristal"]'], [])
    lineas += ['[node name="OjoTorreBase" type="Node3D"]', 'metadata/nota = "Piedra rúnica de la que nace la luz de la torre (B4, 12/12/2026)"', '']
    lineas += barandas()
    lineas += ['[node name="PiedraRunica" type="MeshInstance3D" parent="."]',
               'transform = %s' % tr(rot(0, 5.4, 5.0, 5.4), 0, 0.0, 0), 'mesh = ExtResource("piedra_runica")', '',
               '[node name="Cristal" parent="." instance=ExtResource("cristal")]',
               'transform = %s' % tr(rot(20, 0.55, 0.55, 0.55), 0, 0.33, 0), '']
    lineas += haz(0.2, 3.6, 0.55)
    lineas += luz(0.9, 1.2, 4.0)
    open(os.path.join(PIEZAS, 'ojo_torre_base.tscn'), 'w', encoding='utf-8', newline='\n').write('\n'.join(l for l in lineas if l is not None))


# ─────────────────────────────── edición de las escenas ───────────────────────────────

def bloques(t):
    """Trozos del .tscn: cabecera y un bloque por cada [node …] o [connection …]."""
    partes = re.split(r'\n(?=\[node |\[connection |\[editable )', t)
    return partes


def nombre_ruta(b):
    m = re.match(r'\[node name="([^"]+)"(?: type="\w+")?(?: parent="([^"]*)")?', b)
    if not m:
        return None
    nombre, padre = m.groups()
    if padre is None:
        return ''
    return nombre if padre == '.' else padre + '/' + nombre


def anadir_ext(t, tipo, ruta, ident):
    if 'id="%s"' % ident in t:
        return t
    linea = '[ext_resource type="%s" path="%s" id="%s"]\n' % (tipo, ruta, ident)
    ultimos = list(re.finditer(r'^\[ext_resource [^\n]*\n', t, re.M))
    return t[:ultimos[-1].end()] + linea + t[ultimos[-1].end():]


def poner_transform(t, ruta, nuevo):
    partes = bloques(t)
    for i, b in enumerate(partes):
        if nombre_ruta(b) == ruta:
            if re.search(r'^transform = .*$', b, re.M):
                partes[i] = re.sub(r'^transform = .*$', 'transform = ' + nuevo, b, count=1, flags=re.M)
            else:
                cab, _, resto = b.partition('\n')
                partes[i] = cab + '\ntransform = ' + nuevo + '\n' + resto
            return '\n'.join(partes)
    raise KeyError(ruta)


def transform_de(t, ruta):
    for b in bloques(t):
        if nombre_ruta(b) == ruta:
            m = re.search(r'^transform = Transform3D\(([^)]*)\)', b, re.M)
            return [float(v) for v in m.group(1).split(',')] if m else [1, 0, 0, 0, 1, 0, 0, 0, 1, 0, 0, 0]
    raise KeyError(ruta)


def quitar_hijos(t, padre):
    partes = [b for b in bloques(t) if not (nombre_ruta(b) or '').startswith(padre + '/')]
    return '\n'.join(partes)


def insertar_tras(t, ruta, nuevo):
    """Inserta `nuevo` (texto de nodos) justo después del bloque `ruta` (y de sus hijos, que ya no hay)."""
    partes = bloques(t)
    for i, b in enumerate(partes):
        if nombre_ruta(b) == ruta:
            partes[i] = b.rstrip('\n') + '\n\n' + nuevo.rstrip('\n') + '\n'
            return '\n'.join(partes)
    raise KeyError(ruta)


def recortar_suelo(t):
    """Parte cada tabla del suelo que pisa el hueco del pozo en las que lo rodean (cajas sin giro: escala en la diagonal)."""
    m = MEDIO_HUECO
    partes = bloques(t)
    salida = []
    for b in partes:
        ruta = nombre_ruta(b) or ''
        mt = re.search(r'^transform = Transform3D\(([^)]*)\)', b, re.M)
        if not ruta.startswith('Suelo/') or not mt:
            salida.append(b)
            continue
        v = [float(x) for x in mt.group(1).split(',')]
        sx, sy, sz, ox, oy, oz = v[0], v[4], v[8], v[9], v[10], v[11]
        x0, x1, z0, z1 = ox - sx / 2, ox + sx / 2, oz - sz / 2, oz + sz / 2
        eps = 0.005   # tablas que solo tocan el borde del hueco (otra pasada del script) se dejan como están
        if x1 <= -m + eps or x0 >= m - eps or z1 <= -m + eps or z0 >= m - eps:
            salida.append(b)
            continue
        trozos = []
        if z0 < -m:
            trozos.append((x0, x1, z0, -m))
        if z1 > m:
            trozos.append((x0, x1, m, z1))
        if x0 < -m:
            trozos.append((x0, -m, max(z0, -m), min(z1, m)))
        if x1 > m:
            trozos.append((m, x1, max(z0, -m), min(z1, m)))
        trozos = [p for p in trozos if p[1] - p[0] > eps and p[3] - p[2] > eps]
        nombre = ruta.split('/')[-1]
        for i, (a0, a1, b0, b1) in enumerate(trozos):
            nb = re.sub(r'^transform = .*$', 'transform = Transform3D(%.4f, 0, 0, 0, %.4f, 0, 0, 0, %.4f, %.4f, %.4f, %.4f)'
                        % (a1 - a0, sy, b1 - b0, (a0 + a1) / 2, oy, (b0 + b1) / 2), b, count=1, flags=re.M)
            if i > 0:
                nb = re.sub(r'^\[node name="[^"]+"([^\]]*?)( unique_id=\d+)?\]', lambda mm: '[node name="%s_%d"%s]' % (nombre, i, mm.group(1)), nb, count=1)
            salida.append(nb)
    return '\n'.join(salida)


# Vestido: (pieza res://…, x, y, z, giro, escala). Atrezo: (pieza de Lost Cave, x, y, z, giro, escala).
# Todo con sentido para la planta: la escuela abajo, el herbolario en el estudio, el archivo en la biblioteca, el lavamanos en las celdas
# y la sala de espera de la Maestre arriba.
# Ojo con las escalas: varias piezas de arte/piezas llevan dentro un modelo ya escalado ×3,5-4,3 (jarron, cristal_resonante…).
# El estandarte tiene el origen en el suelo y la vara a 1,56 m: se pone a y = 0, pegado al muro (cara a z = -5,75).
EST = 'res://arte/piezas/estandarte_trisquel.tscn'
BANCO = 'res://arte/piezas/prov_bench.tscn'
VESTIDO = {
    'Torre_0_Aula.tscn': [
        (EST, 2.3, 0.0, -5.8, 0, 1.0),                                           # el trisquel de la escuela, junto a la ventana
        (BANCO, 5.2, 0.0, 3.3, 0, 1.0),                                          # banco de espera junto a la puerta
        ('res://arte/piezas/sumicio/libro.tscn', 5.15, 0.56, 2.7, 15, 1.0),      # un libro olvidado en el banco
    ],
    'Torre_1_Estudio.tscn': [
        ('res://arte/meshy/piezas/sumicio_mesa_sintesis.res', 5.05, 0.0, -2.6, -90, 5.0),  # Herboristería: la mesa de síntesis
        ('res://arte/meshy/piezas/hogar_varas_ahumado.res', -5.45, 0.0, 3.8, 90, 4.5),     # hierbas secándose en la pared oeste
        ('res://arte/meshy/piezas/hogar_cesto.res', -4.55, 0.0, 5.1, 0, 2.6),               # cestos de la recolección
        ('res://arte/meshy/piezas/hogar_cesto.res', -3.85, 0.0, 5.35, 40, 2.2),
        ('res://arte/piezas/planta_violeta.tscn', 4.3, 0.0, 5.3, 0, 1.6),                   # una planta de muestra
    ],
    'Torre_2_Biblioteca.tscn': [
        ('res://arte/meshy/piezas/hogar_cesto.res', 4.35, 0.0, 5.2, 0, 2.6),                # cesto de pergaminos junto al archivo
        ('res://arte/piezas/sumicio/pergamino.tscn', 4.3, 0.5, 5.15, 60, 1.2),
        ('res://arte/piezas/sumicio/pergamino.tscn', 4.42, 0.53, 5.25, -20, 1.2),
        ('res://arte/piezas/sumicio/libro_granate.tscn', -3.95, 0.0, -2.2, 10, 1.1),        # una pila de libros por colocar
        ('res://arte/piezas/sumicio/libro_azul.tscn', -3.95, 0.09, -2.2, -25, 1.0),
        ('res://arte/piezas/sumicio/libro_castano.tscn', -3.95, 0.17, -2.2, 40, 0.95),
        (EST, 4.2, 0.0, -5.8, 0, 0.9),
    ],
    'Torre_3_Celdas.tscn': [
        # Lavamanos: una jarra de agua sobre cada arcón.
        ('res://arte/piezas/jarron.tscn', -1.29, 0.345, -4.74, 0, 0.45),
        ('res://arte/piezas/jarron.tscn', 3.06, 0.345, -4.64, 40, 0.45),
        ('res://arte/piezas/jarron.tscn', 2.75, 0.345, 4.51, 80, 0.45),
        ('res://arte/piezas/prov_stool.tscn', -1.15, 0.0, 3.25, 20, 0.8),                   # el taburete de Mid, con su libro de runas
        ('res://arte/piezas/sumicio/libro_azul.tscn', -1.15, 0.42, 3.25, -10, 1.0),
    ],
    'Torre_4_Despacho.tscn': [
        (EST, 2.3, 0.0, -5.8, 0, 1.0),                                           # el trisquel detrás del cofre del uniforme
        (BANCO, 0.0, 0.0, 5.0, 90, 1.0),                                      # banco de espera de la audiencia, de cara a la Maestre
        ('res://arte/piezas/sumicio/libro_castano.tscn', 0.35, 0.86, -3.7, 20, 1.0),       # libros y cartas en el escritorio
        ('res://arte/piezas/sumicio/pergamino.tscn', -0.45, 0.86, -3.55, -15, 1.0),
    ],
}
ATREZO = {
    'Torre_2_Biblioteca.tscn': [
        ('lost_book_b', -3.6, 0.03, -4.95, 30, 1.0),                            # libros al pie de los anaqueles
        ('lost_book_e', 3.6, 0.03, -4.95, -20, 1.0),
    ],
    'Torre_3_Celdas.tscn': [
        ('lost_bag_a', -3.35, 0.03, 3.45, 70, 0.75),                            # la mochila de Mid, junto a su cama
        ('lost_bag_b', 3.9, 0.03, -5.25, -30, 0.7),
    ],
    'Torre_4_Despacho.tscn': [
        ('lost_book_a', 0.8, 0.86, -3.85, -15, 1.0),
    ],
}


def bloque_vestido(lista_v, lista_a, t):
    lineas = ['[node name="Vestido" type="Node3D" parent="."]', '']
    vistos = {}
    for item in lista_v:
        if item is None:
            continue
        pieza, x, y, z, giro, esc = item
        ident = 'vest_' + os.path.splitext(os.path.basename(pieza))[0]
        t = anadir_ext(t, 'ArrayMesh' if pieza.endswith('.res') else 'PackedScene', pieza, ident)
        base = os.path.splitext(os.path.basename(pieza))[0]
        vistos[base] = vistos.get(base, 0) + 1
        nombre = base + ('' if vistos[base] == 1 else str(vistos[base]))
        if pieza.endswith('.res'):
            lineas += ['[node name="%s" type="MeshInstance3D" parent="Vestido"]' % nombre,
                       'transform = %s' % tr(rot(giro, esc, esc, esc), x, y, z), 'mesh = ExtResource("%s")' % ident]
        else:
            lineas += ['[node name="%s" parent="Vestido" instance=ExtResource("%s")]' % (nombre, ident),
                       'transform = %s' % tr(rot(giro, esc, esc, esc), x, y, z)]
        # Lo que está en el suelo es un mueble: Mid no lo atraviesa. Lo que está encima de otro mueble, no.
        if y < 0.05:
            lineas.append('metadata/colision_malla = "Vestido%s"' % nombre)
        lineas.append('')
    if lista_a:
        lineas += ['[node name="Atrezo" type="Node3D" parent="."]', '']
        vistos = {}
        for pieza, x, y, z, giro, esc in lista_a:
            vistos[pieza] = vistos.get(pieza, 0) + 1
            nombre = pieza.replace('lost_', '') + ('' if vistos[pieza] == 1 else str(vistos[pieza]))
            lineas += ['[node name="%s" type="Marker3D" parent="Atrezo"]' % nombre,
                       'transform = %s' % tr(rot(giro, esc, esc, esc), x, y, z), 'metadata/pieza = "%s"' % pieza, '']
    return t, '\n'.join(lineas)


def mover(t, ruta, x=None, y=None, z=None, base=None):
    v = transform_de(t, ruta)
    b = base if base is not None else v[:9]
    return poner_transform(t, ruta, tr(b, v[9] if x is None else x, v[10] if y is None else y, v[11] if z is None else z))


def distribuir(archivo):
    ruta = os.path.join(SALAS, archivo)
    t = open(ruta, encoding='utf-8').read()
    base = archivo == 'Torre_0_Aula.tscn'

    # B4: el ojo de la torre en lugar de las tres barandillas sueltas.
    t = anadir_ext(t, 'PackedScene', 'res://arte/piezas/sumicio/%s.tscn' % ('ojo_torre_base' if base else 'ojo_torre'), 'ojo_torre')
    t = quitar_hijos(t, 'HuecoCentral')
    hijos = '[node name="Ojo" parent="HuecoCentral" instance=ExtResource("ojo_torre")]\n'
    if archivo == 'Torre_4_Despacho.tscn':
        t = anadir_ext(t, 'PackedScene', 'res://arte/piezas/cristal_elemental.tscn', 'cristal_flotante')
        hijos += ('\n[node name="CristalFlotante" parent="HuecoCentral" instance=ExtResource("cristal_flotante")]\n'
                  'transform = %s\n' % tr(rot(0, 1.2, 1.2, 1.2), 0, 0.75, 0))   # a la altura de la barandilla: no tapa a Marimanta
    t = insertar_tras(t, 'HuecoCentral', hijos)
    if not base:
        t = recortar_suelo(t)

    # B3: lo alto del sur, fuera de la vista.
    if archivo == 'Torre_1_Estudio.tscn':
        t = mover(t, 'Muebles/Puesto5', x=2.18, z=-2.35)                       # el tercer puesto, al este, junto al cuarto
    if archivo == 'Torre_2_Biblioteca.tscn':
        # Los tres armarios de mapas (el archivo) a la pared este, de cara a la sala; el Estanteria padre está en (-2,7, 0,85, 0,05).
        sx, sy, sz = 2.2048, 1.73, 1.3674
        for nodo, z in [('Estanteria/ArmarioMapas', 2.95), ('Estanteria/ArmarioMapas2', 4.7), ('Estanteria/ArmarioMapas3', -2.6)]:
            t = poner_transform(t, nodo, tr(rot(-90, sx, sy, sz), 5.36 + 2.7, 0.015, z - 0.05))
        t = mover(t, 'Rotulos/Archivo de mapas · cerrado', x=5.0, z=3.8)
        t = mover(t, 'Habitantes/AyudanteArchivo', x=3.4, z=4.35)            # el ayudante, delante de su archivo (sin taparlo)
    if archivo == 'Torre_4_Despacho.tscn':
        # El escritorio y el sillón detrás de Marimanta (que da un paso al frente: PUNTOS en interior_torre.gd), bajo la ventana.
        dz = -3.75 - 4.89
        t = mover(t, 'Muebles/Escritorio', x=0.0, z=-3.75)
        t = mover(t, 'Muebles/Sillon', x=0.15, z=4.050656 + dz)
        t = mover(t, 'Muebles/Vela2', x=1.2432631 - 1.3352994, z=5.1462502 + dz)
        # El velador con su vela, en el rincón del noreste; la estantería, en la pared oeste.
        t = mover(t, 'Velador', x=3.45 - 1.9194114, z=-5.15 - 1.7780099)
        t = mover(t, 'Muebles/Vela', x=3.45, z=-5.15)
        t = mover(t, 'Estanteria/EstanteriaDespacho', x=-5.38 + 4.4850006, z=-1.2 - 2.1850052, base=rot(90, 2.2817836, 1.59, 1.5137898))

    # Vestido y Atrezo: siempre al final, se quitan y se vuelven a poner.
    marca = t.find('\n[node name="Vestido" type="Node3D" parent="."]')
    if marca >= 0:
        t = t[:marca]
    t, bloque = bloque_vestido(VESTIDO.get(archivo, []), ATREZO.get(archivo, []), t)
    t = t.rstrip('\n') + '\n\n' + bloque.rstrip('\n') + '\n'
    open(ruta, 'w', encoding='utf-8', newline='\n').write(t)
    print(archivo, 'listo')


if __name__ == '__main__':
    escribir_ojos()
    for archivo in sorted(VESTIDO):
        distribuir(archivo)
