# Plató de Blender de «El Canouro en la cabaña» (25/12/2026): posturas y láminas de referencia con los modelos del juego.
# Coordenadas de los planos: las de Godot en local de la sala de la casa (x este, y arriba, z sur). G() las pasa a Blender.
#   blender --background --factory-startup --python laminas.py -- <carpeta de glb> <salida> <anchura> <muestras> 1,2,3…
import bpy, math, sys, os
import numpy as np
from mathutils import Vector, Matrix
S = 3.48                      # tamaño del Canouro en el combate (1,07 de alto x 1,7)


def G(p):
    return Vector((p[0], -p[2], p[1]))


def importa(ruta):
    antes = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=ruta)
    nue = [o for o in bpy.data.objects if o not in antes]
    for o in [o for o in nue if o.name.startswith('Icosphere')]:
        nue.remove(o); bpy.data.objects.remove(o)
    return nue


class Bicho:
    """El Canouro: postura = un fotograma de un gesto del combate + giros a mano (hueso, eje, grados) en el espacio del animal (x = su izquierda, y = atrás, z = arriba)."""
    def __init__(self, carpeta):
        self.nue = importa(carpeta + '/canouro.glb')
        self.arm = next(o for o in self.nue if o.type == 'ARMATURE')
        self.malla = next(o for o in self.nue if o.name.startswith('CanouroJefe'))
        self.raiz = next(o for o in self.nue if o.parent is None)
        ad = self.arm.animation_data
        if ad:
            for t in list(ad.nla_tracks): ad.nla_tracks.remove(t)
        self.piel()

    def piel(self):
        me = self.malla.data
        m = me.materials[0]; nt = m.node_tree
        tex = next(n for n in nt.nodes if n.type == 'TEX_IMAGE')
        im = tex.image; w, h = im.size
        px = np.empty(w * h * 4, np.float32); im.pixels.foreach_get(px); px = px.reshape(h, w, 4)
        uv = np.empty(len(me.loops) * 2, np.float32); me.uv_layers[0].data.foreach_get('uv', uv); uv = uv.reshape(-1, 2) % 1.0
        c = px[(uv[:, 1] * (h - 1)).astype(int), (uv[:, 0] * (w - 1)).astype(int), :3]
        vi = np.empty(len(me.loops), np.int32); me.loops.foreach_get('vertex_index', vi)
        co = np.empty(len(me.vertices) * 3, np.float32); me.vertices.foreach_get('co', co); co = co.reshape(-1, 3)[vi]
        claro = np.minimum(np.minimum(c[:, 0], c[:, 1]), c[:, 2])
        ojo = np.zeros(len(co), np.float32)                      # los dos ojos, medidos en la malla en reposo (la cabeza va girada)
        for q in ((-0.055, -0.499, 0.375), (-0.014, -0.518, 0.375)):
            ojo[(np.linalg.norm(co - np.array(q, np.float32), axis=1) < 0.017) & (claro > 0.40)] = 1
        print('OJOS', int(ojo.sum()))
        a = me.color_attributes.new('ojo', 'FLOAT_COLOR', 'CORNER')
        a.data.foreach_set('color', np.repeat(ojo[:, None], 4, 1).ravel())
        b = nt.nodes['Principled BSDF']
        for l in list(b.inputs['Base Color'].links): nt.links.remove(l)
        hs = nt.nodes.new('ShaderNodeHueSaturation'); hs.inputs['Saturation'].default_value = 0.62; hs.inputs['Value'].default_value = 0.42
        nt.links.new(tex.outputs[0], hs.inputs['Color']); nt.links.new(hs.outputs[0], b.inputs['Base Color'])
        b.inputs['Roughness'].default_value = 0.62; b.inputs['Metallic'].default_value = 0
        at = nt.nodes.new('ShaderNodeVertexColor'); at.layer_name = 'ojo'
        b.inputs['Emission Color'].default_value = (0.62, 0.86, 1.0, 1)
        self.brillo = nt.nodes.new('ShaderNodeMath'); self.brillo.operation = 'MULTIPLY'; self.brillo.inputs[1].default_value = 9.0
        nt.links.new(at.outputs[0], self.brillo.inputs[0]); nt.links.new(self.brillo.outputs[0], b.inputs['Emission Strength'])

    def gira(self, hueso, eje, g):
        pb = self.arm.pose.bones[hueso]
        c = pb.matrix.to_translation()
        pb.matrix = Matrix.Translation(c) @ Matrix.Rotation(math.radians(g), 4, eje) @ Matrix.Translation(-c) @ pb.matrix
        bpy.context.view_layer.update()

    def postura(self, clip, frac, giros=()):
        ad = self.arm.animation_data or self.arm.animation_data_create()
        a = next(a for a in bpy.data.actions if a.name.startswith(clip))
        ad.action = a
        if a.slots: ad.action_slot = a.slots[0]
        f0, f1 = a.frame_range
        bpy.context.scene.frame_set(int(round(f0 + (f1 - f0) * frac)))
        quieta = {pb.name: pb.matrix_basis.copy() for pb in self.arm.pose.bones}
        ad.action = None
        for n, q in quieta.items(): self.arm.pose.bones[n].matrix_basis = q
        bpy.context.view_layer.update()
        for h, e, g in giros: self.gira(h, e, g)

    def coloca(self, hueso, punto, yaw=0.0, cabeceo=0.0, alabeo=0.0):
        """Pone el animal girado y con `hueso` en `punto` (Godot)."""
        self.raiz.rotation_mode = 'XYZ'; self.raiz.scale = (S,) * 3
        self.raiz.rotation_mode = 'QUATERNION'
        self.raiz.rotation_quaternion = (Matrix.Rotation(math.radians(yaw), 3, 'Z') @ Matrix.Rotation(math.radians(cabeceo), 3, 'X') @ Matrix.Rotation(math.radians(alabeo), 3, 'Y')).to_quaternion()
        self.raiz.location = (0, 0, 0); bpy.context.view_layer.update()
        p = self.arm.matrix_world @ self.arm.pose.bones[hueso].matrix.to_translation()
        self.raiz.location = G(punto) - p; bpy.context.view_layer.update()

    def punto(self, hueso):
        q = self.arm.matrix_world @ self.arm.pose.bones[hueso].matrix.to_translation()
        return (round(q.x, 2), round(q.z, 2), round(-q.y, 2))


COLGADO = [('BackLeg_L', 'X', 78), ('BackLeg_R', 'X', 66), ('BackLowerLeg_L', 'X', -12), ('BackLowerLeg_R', 'X', -8),
           ('FrontUpperLeg_L', 'X', -58), ('FrontUpperLeg_R', 'X', -40), ('FrontLowerLeg_L', 'X', -12), ('FrontLowerLeg_R', 'X', 18),
           ('Neck1', 'X', -22), ('Neck2', 'X', -24), ('Neck3', 'X', -20), ('Head', 'X', -10), ('Tail1', 'X', 30), ('Tail3', 'X', 18)]

if __name__ == '__main__':
    A = sys.argv[sys.argv.index('--') + 1:]
    CAR, SAL, ANCHO, MU, CUALES = A[0], A[1], int(A[2]), int(A[3]), [int(x) for x in A[4].split(',')]
    bpy.ops.wm.read_factory_settings(use_empty=True)
    esc = bpy.context.scene
    pr = bpy.context.preferences.addons['cycles'].preferences
    pr.compute_device_type = 'CUDA'; pr.get_devices()
    for q in pr.devices: q.use = q.type == 'CUDA'
    esc.render.engine = 'CYCLES'; esc.cycles.device = 'GPU'; esc.cycles.samples = MU; esc.cycles.use_denoising = True
    esc.render.resolution_x = ANCHO; esc.render.resolution_y = ANCHO * 9 // 16; esc.render.image_settings.file_format = 'JPEG'
    esc.render.film_transparent = True          # fuera de la sala, negro como en el juego
    esc.view_settings.view_transform = 'Standard'
    casa = importa(CAR + '/casa.glb')
    for o in casa:
        if o.parent is None and o.type == 'EMPTY': o.location = (0, 0, 0)
    def madera(n, col, vetas):
        m = bpy.data.materials.new(n); m.use_nodes = True; nt = m.node_tree; q = nt.nodes['Principled BSDF']; q.inputs['Roughness'].default_value = 0.7
        co = nt.nodes.new('ShaderNodeTexCoord'); mp = nt.nodes.new('ShaderNodeMapping'); mp.inputs['Scale'].default_value = vetas
        no = nt.nodes.new('ShaderNodeTexNoise'); no.inputs['Scale'].default_value = 3; no.inputs['Detail'].default_value = 5
        ra = nt.nodes.new('ShaderNodeMix'); ra.data_type = 'RGBA'; ra.inputs[6].default_value = (*[c * 0.35 for c in col], 1); ra.inputs[7].default_value = (*col, 1)
        nt.links.new(co.outputs['Object'], mp.inputs[0]); nt.links.new(mp.outputs[0], no.inputs[0]); nt.links.new(no.outputs[0], ra.inputs[0]); nt.links.new(ra.outputs[2], q.inputs['Base Color'])
        return m
    for o in casa:
        if o.type == 'MESH' and (o.name.startswith('Suelo') or o.name.startswith('Viga')):
            o.data.materials.clear(); o.data.materials.append(madera('mad', (0.17, 0.10, 0.055), (0.6, 9, 9)))
            if o.name.startswith('Viga1'): tercera = o
    v2 = tercera.copy(); v2.location.y -= 1.6; esc.collection.objects.link(v2)          # la viga nueva, en z = 1,0
    bpy.context.view_layer.update()
    for o in casa:
        if o.type == 'MESH' and any(k in (o.parent.name if o.parent else '') + o.name for k in ('Vela', 'Escritorio', 'Hogar')):
            cc = [o.matrix_world @ Vector(q) for q in o.bound_box]
            print('CAJA', o.parent.name if o.parent else '', o.name, [round(min(q[i] for q in cc), 2) for i in range(3)], [round(max(q[i] for q in cc), 2) for i in range(3)])
    def ascua(p, r, col, e, alto=1.0):
        bpy.ops.mesh.primitive_uv_sphere_add(radius=r, location=G(p)); o = bpy.context.object; o.scale.z = alto; o.name = 'Ascua'
        m = bpy.data.materials.new('a'); m.use_nodes = True; q = m.node_tree.nodes['Principled BSDF']; q.inputs['Emission Color'].default_value = (*col, 1); q.inputs['Emission Strength'].default_value = e; q.inputs['Base Color'].default_value = (0, 0, 0, 1)
        o.data.materials.append(m); o.visible_shadow = False
        return o
    ellas = {}
    for k in ('leer', 'susto', 'miedo'):
        n = importa(CAR + '/jugadora_%s.glb' % k)
        ellas[k] = next(o for o in n if o.parent is None)
    b = Bicho(CAR)
    w = bpy.data.worlds.new('w'); w.use_nodes = True; esc.world = w
    w.node_tree.nodes['Background'].inputs[0].default_value = (0.02, 0.035, 0.07, 1)
    cam = bpy.data.objects.new('c', bpy.data.cameras.new('c')); esc.collection.objects.link(cam); esc.camera = cam; cam.data.clip_start = 0.02

    def luz(p, e, col, r=0.1, tipo='POINT', mira=None, ang=50):
        l = bpy.data.lights.new('L', tipo); l.energy = e; l.color = col
        if tipo != 'SUN': l.shadow_soft_size = r
        if tipo == 'SPOT': l.spot_size = math.radians(ang); l.spot_blend = 0.6
        o = bpy.data.objects.new('L', l); o.location = G(p); esc.collection.objects.link(o)
        if mira: o.rotation_euler = (G(mira) - G(p)).to_track_quat('-Z', 'Y').to_euler()
        return o

    def ella(k, p, yaw):
        for q, r in ellas.items():
            for o in [r] + list(r.children_recursive): o.hide_render = q != k or 'Realce' in o.name or 'Sombra' in o.name or (o.type == 'MESH' and o.dimensions.z < 0.02)
        if k:
            r = ellas[k]; r.rotation_mode = 'XYZ'; r.rotation_euler = (0, 0, math.radians(yaw)); r.location = G(p)

    FUE, FRIA = (1.0, 0.42, 0.12), (0.35, 0.52, 1.0)
    M = (0.9, 0.0, -1.2)                       # la marca de la jugadora, junto al escritorio
    from planos import PLANOS
    for i in CUALES:
        for o in [o for o in bpy.data.objects if o.type == 'LIGHT' or o.name.startswith('Ascua')]: bpy.data.objects.remove(o)
        P = PLANOS(i, b, ella, luz, M, FUE, FRIA, COLGADO, ascua)
        cam.location = G(P['cam']); cam.data.angle = 2 * math.atan(math.tan(math.radians(P['fov']) / 2) * 16 / 9)
        q = (G(P['mira']) - G(P['cam'])).to_track_quat('-Z', 'Y')
        cam.rotation_euler = (q @ Matrix.Rotation(math.radians(P.get('ladeo', 0)), 3, 'Z').to_quaternion()).to_euler()
        cam.data.dof.use_dof = 'foco' in P
        if 'foco' in P: cam.data.dof.focus_distance = (G(P['foco']) - G(P['cam'])).length; cam.data.dof.aperture_fstop = P.get('f', 1.2)
        w.node_tree.nodes['Background'].inputs[1].default_value = P.get('mundo', 0.25)
        esc.view_settings.exposure = P.get('exp', 0.3)
        b.brillo.inputs[1].default_value = P.get('ojos', 6.0)
        b.malla.hide_render = not P.get('bicho', True)
        esc.render.filepath = '%s/plano_%d.jpg' % (SAL, i)
        bpy.ops.render.render(write_still=True)
        print('PLANO', i, {h: b.punto(h) for h in ('Head', 'Torso3', 'Back', 'FrontLowerLeg_L', 'BackLowerLeg_L')})