"""Crea raíces de madera con crecimiento progresivo y vueltas alrededor del objetivo.
Blender --background --factory-startup --python tools/blender_raices_lanzable.py
"""
from pathlib import Path
import math
import random
import bpy

RAIZ = Path(__file__).resolve().parents[1]
DIR = RAIZ / 'arte/vfx_lanzables'
EDITABLES = DIR / 'editables'
EDITABLES.mkdir(parents=True, exist_ok=True)
(EDITABLES / '.gdignore').write_text('')
bpy.ops.object.select_all(action='SELECT')
bpy.ops.object.delete(use_global=False)
random.seed(11230)

mat = bpy.data.materials.new('Madera_raices')
mat.diffuse_color = (0.27, 0.12, 0.045, 1)
mat.use_nodes = True
bsdf = mat.node_tree.nodes.get('Principled BSDF')
col = mat.node_tree.nodes.new('ShaderNodeVertexColor')
col.layer_name = 'Color'
bsdf.inputs['Base Color'].default_value = (0.27, 0.12, 0.045, 1)
bsdf.inputs['Roughness'].default_value = 0.88


def camino(u, rama):
    fase = (rama - 1.5) * 0.32
    a0 = math.pi + fase
    r = 0.35 + rama * 0.018
    if u < 0.62:
        v = u / 0.62
        return (-1.7 + (2.2 + math.cos(a0) * r) * v,
                fase * (1 - v) + math.sin(a0) * r * v + math.sin(v * math.pi * 3 + rama) * 0.07 * math.sin(v * math.pi),
                0.045 + math.sin(v * math.pi) * 0.1)
    v = (u - 0.62) / 0.38
    a = a0 + v * math.pi * (1.35 + rama * 0.1)
    return (0.5 + math.cos(a) * r, math.sin(a) * r, 0.045 + v * (1.0 + rama * 0.065))


def geometria(rama, progreso):
    puntos = []
    for k in range(97):
        u = k / 96
        v = min(u, max(progreso, 0))
        p = camino(v, rama)
        sig = camino(min(v + 0.002, 1), rama)
        ant = camino(max(v - 0.002, 0), rama)
        from mathutils import Vector
        eje = (Vector(sig) - Vector(ant)).normalized()
        derecha = eje.cross(Vector((0, 0, 1)))
        if derecha.length < 0.01:
            derecha = eje.cross(Vector((0, 1, 0)))
        derecha.normalize()
        arriba = derecha.cross(eje).normalized()
        radio = (0.105 - u * 0.065) * (1 + math.sin(u * 34 + rama) * 0.08)
        if u > 0.91:
            radio *= max(0.08, (1 - u) / 0.09)
        if u > progreso or progreso <= 0:
            radio = 0.0002
        centro = Vector(p)
        if progreso <= 0:
            centro.z = -0.2
        for j in range(8):
            a = j * math.tau / 8
            relieve = 1 + math.sin(a * 3 + u * 11) * 0.1
            puntos.append(centro + (derecha * math.cos(a) + arriba * math.sin(a)) * radio * relieve)
    return puntos


for rama in range(4):
    vertices = geometria(rama, 0)
    caras = []
    for k in range(96):
        for j in range(8):
            caras.append((k*8+j, k*8+(j+1)%8, (k+1)*8+(j+1)%8, (k+1)*8+j))
    caras.extend([tuple(reversed(range(8))), tuple(96*8+j for j in range(8))])
    mesh = bpy.data.meshes.new(f'Raiz_{rama+1}_malla')
    mesh.from_pydata(vertices, [], caras)
    mesh.materials.append(mat)
    mesh.update()
    ob = bpy.data.objects.new(f'Raiz_{rama+1}', mesh)
    bpy.context.collection.objects.link(ob)
    for p in mesh.polygons:
        p.use_smooth = True
    atributo = mesh.color_attributes.new(name='Color', type='FLOAT_COLOR', domain='POINT')
    for k, c in enumerate(atributo.data):
        u = (k // 8) / 96
        luz = 0.85 + (k % 8) * 0.045 + math.sin(u * 18 + rama) * 0.06
        c.color = (0.31 * luz, 0.145 * luz, 0.055 * luz, 1)
    ob.shape_key_add(name='Oculta')
    for paso, progreso in enumerate([0.28, 0.61, 0.82, 1.0]):
        key = ob.shape_key_add(name=f'Crece_{paso+1}')
        for vert, pos in zip(key.data, geometria(rama, progreso)):
            vert.co = pos
        inicio = [1, 10, 18, 26][paso] + rama
        pico = [10, 18, 26, 36][paso] + rama
        key.value = 0
        key.keyframe_insert('value', frame=inicio)
        key.value = 1
        key.keyframe_insert('value', frame=pico)
        if paso < 3:
            key.value = 0
            key.keyframe_insert('value', frame=[18, 26, 36][paso] + rama)
        else:
            key.keyframe_insert('value', frame=86)
            key.value = 0
            key.keyframe_insert('value', frame=108)
    accion = ob.data.shape_keys.animation_data.action
    accion.name = f'crecer_raiz_{rama+1}'

scene = bpy.context.scene
scene.render.fps = 30
scene.frame_start = 1
scene.frame_end = 108
scene.frame_set(1)
bpy.context.preferences.filepaths.save_version = 0
bpy.ops.wm.save_as_mainfile(filepath=str(EDITABLES / 'raices_atrapar.blend'))
bpy.ops.export_scene.gltf(filepath=str(DIR / 'raices_atrapar.glb'), export_format='GLB',
                          export_animations=True, export_morph=True, export_frame_range=True,
                          export_animation_mode='SCENE', export_force_sampling=True)
print('RAICES_OK: 4 raices, 4 fases de crecimiento, editable y GLB')
