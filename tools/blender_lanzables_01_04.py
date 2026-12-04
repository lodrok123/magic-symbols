"""Cuatro assets VFX editables: Blender 5.2 -> GLB con pista Muestra.
La escena .blend incluye suelo/cámara para revisar; el GLB solo exporta el efecto.
"""
from pathlib import Path
import json
import math
import random
import bpy
from mathutils import Vector

RAIZ = Path(__file__).resolve().parents[1]
DIR = RAIZ / 'arte/vfx_lanzables/01_04'
EDIT = DIR / 'editables'
EDIT.mkdir(parents=True, exist_ok=True)
(EDIT / '.gdignore').write_text('')
random.seed(1104)
MODELO = []


def material(nombre, color, emision=0, alfa=1):
    m = bpy.data.materials.new(nombre)
    m.diffuse_color = (*color, alfa)
    m.use_nodes = True
    p = m.node_tree.nodes.get('Principled BSDF')
    p.inputs['Base Color'].default_value = (*color, 1)
    p.inputs['Roughness'].default_value = 0.45
    p.inputs['Emission Color'].default_value = (*color, 1)
    p.inputs['Emission Strength'].default_value = emision
    p.inputs['Alpha'].default_value = alfa
    if alfa < 1:
        m.surface_render_method = 'DITHERED'
    return m


def incluir(obj, nombre, mat=None, padre=None):
    obj.name = nombre
    if mat:
        obj.data.materials.clear()
        obj.data.materials.append(mat)
    if padre:
        obj.parent = padre
    MODELO.append(obj)
    return obj


def vacio(nombre):
    obj = bpy.data.objects.new(nombre, None)
    bpy.context.collection.objects.link(obj)
    return incluir(obj, nombre)


def esfera(nombre, pos, tam, mat, padre=None):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=20, ring_count=12, radius=1, location=pos)
    obj = incluir(bpy.context.object, nombre, mat, padre)
    obj.scale = tam
    for p in obj.data.polygons:
        p.use_smooth = True
    return obj


def malla(nombre, vertices, caras, mat, padre=None):
    mesh = bpy.data.meshes.new(nombre + '_malla')
    mesh.from_pydata(vertices, [], caras)
    mesh.update()
    uv = mesh.uv_layers.new(name='UVMap')
    for loop in mesh.loops:
        v = mesh.vertices[loop.vertex_index].co
        uv.data[loop.index].uv = ((v.x+1)/2, (v.y+1)/2)
    obj = bpy.data.objects.new(nombre, mesh)
    bpy.context.collection.objects.link(obj)
    return incluir(obj, nombre, mat, padre)


def curva(nombre, puntos, grosor, mat, padre=None):
    c = bpy.data.curves.new(nombre, 'CURVE')
    c.dimensions = '3D'
    c.bevel_depth = grosor
    c.bevel_resolution = 1
    s = c.splines.new('POLY')
    s.points.add(len(puntos)-1)
    for p, v in zip(s.points, puntos):
        p.co = (*v, 1)
    obj = bpy.data.objects.new(nombre, c)
    bpy.context.collection.objects.link(obj)
    incluir(obj, nombre, mat, padre)
    bpy.context.view_layer.objects.active = obj
    obj.select_set(True)
    bpy.ops.object.convert(target='MESH')
    obj.select_set(False)
    return obj


def escala(obj, claves):
    for f, v in claves:
        obj.scale = (v, v, v) if isinstance(v, (float, int)) else v
        obj.keyframe_insert('scale', frame=f)


def posicion(obj, claves):
    for f, v in claves:
        obj.location = v
        obj.keyframe_insert('location', frame=f)


def ventana(obj, tam, inicio, pico, fin, salida):
    escala(obj, [(1, .0001), (inicio, .0001), (pico, tam), (fin, tam), (salida, .0001), (108, .0001)])


def vuelo(nombre, mat, z_final=.13, conservar=False):
    padre = vacio('Trayectoria')
    for f in range(1, 20):
        t = (f-1)/24
        total = .75
        vz = 2.2
        g = 2*(.5+vz*total-z_final)/(total*total)
        padre.location = (-1.65 + 1.65*t/total, .2*(1-t/total), .5+vz*t-.5*g*t*t)
        padre.keyframe_insert('location', frame=f)
        padre.rotation_euler.y = -math.atan2(vz-g*t, 1.65/total)
        padre.keyframe_insert('rotation_euler', frame=f)
    padre.location = (0,0,z_final)
    padre.keyframe_insert('location', frame=108)
    obj = esfera(nombre, (0,0,0), (.12,.12,.12), mat, padre)
    if conservar:
        padre.rotation_euler = (0,0,0)
        padre.keyframe_insert('rotation_euler', frame=20)
        padre.keyframe_insert('rotation_euler', frame=108)
        escala(obj, [(1,.12),(19,.12),(108,.12)])
    else:
        escala(obj, [(1,.12),(18,.12),(19,.0001),(108,.0001)])
    return padre, obj


def aro(nombre, radio, ancho, mat):
    verts, caras = [], []
    for k in range(65):
        a = k*math.tau/64
        for r in [radio-ancho, radio+ancho]:
            verts.append((math.cos(a)*r, math.sin(a)*r, 0))
    for k in range(64):
        caras.append((k*2,k*2+1,k*2+3,k*2+2))
    obj = malla(nombre, verts, caras, mat)
    obj.location.z = .028
    return obj


def cristal(nombre, base, radio, alto, mat):
    verts=[]
    for z, r in [(0,radio*.7),(alto*.67,radio)]:
        for j in range(6):
            a=j*math.tau/6
            verts.append((math.cos(a)*r,math.sin(a)*r,z))
    verts.append((radio*.2,-radio*.12,alto))
    caras=[]
    for j in range(6):
        k=(j+1)%6
        caras.append((j,k,k+6,j+6))
        caras.append((j+6,k+6,12))
    caras.append(tuple(reversed(range(6))))
    obj=malla(nombre,verts,caras,mat)
    obj.location=base
    uv=obj.data.uv_layers.new(name='UVMap')
    col=obj.data.color_attributes.new(name='Color', type='FLOAT_COLOR', domain='CORNER')
    for poly in obj.data.polygons:
        for n, li in enumerate(poly.loop_indices):
            vi=obj.data.loops[li].vertex_index
            uv.data[li].uv=((n%2),verts[vi][2]/alto)
            col.data[li].color=(verts[vi][2]/alto,1,1,1)
    return obj


def preparar():
    MODELO.clear()
    bpy.ops.object.select_all(action='SELECT')
    bpy.ops.object.delete(use_global=False)
    bpy.context.scene.frame_start=1
    bpy.context.scene.frame_end=108
    bpy.context.scene.render.fps=24
    bpy.context.preferences.filepaths.save_version=0


def guardar(ident):
    # Pistas con el mismo nombre se agrupan en un único clip glTF.
    for obj in MODELO:
        if not obj.animation_data or not obj.animation_data.action:
            continue
        action=obj.animation_data.action
        track=obj.animation_data.nla_tracks.new()
        track.name='Muestra'
        track.strips.new('Muestra',1,action)
        obj.animation_data.action=None
    scene=bpy.context.scene
    scene.frame_set(36)
    bpy.ops.mesh.primitive_plane_add(size=12)
    suelo=bpy.context.object
    suelo.name='Suelo_solo_revision'
    suelo.data.materials.append(material('Suelo',(0.085,.12,.11)))
    suelo.location.z=-.035
    bpy.ops.object.camera_add(location=(3,-5,5.2))
    cam=bpy.context.object
    cam.rotation_euler=(Vector((0,0,.35))-cam.location).to_track_quat('-Z','Y').to_euler()
    cam.data.type='ORTHO'
    cam.data.ortho_scale=4.6
    scene.camera=cam
    bpy.ops.object.light_add(type='AREA',location=(-2,-3,5))
    bpy.context.object.data.energy=450
    bpy.context.object.data.shape='DISK'
    bpy.context.object.data.size=5
    if ident=='01_bulbo_luz':
        bpy.ops.object.light_add(type='POINT')
        punto=bpy.context.object
        punto.name='Luz_zona_solo_revision'
        punto.parent=next(ob for ob in MODELO if ob.name=='Trayectoria')
        punto.location=(0,0,0)
        punto.data.color=(1.0,.8,.42)
        punto.data.energy=80
        punto.data.shadow_soft_size=.8
    scene.render.engine='BLENDER_EEVEE'
    scene.render.resolution_x=960
    scene.render.resolution_y=640
    scene.render.resolution_percentage=100
    scene.world.color=(.12,.12,.12)
    bpy.ops.wm.save_as_mainfile(filepath=str(EDIT/f'{ident}.blend'))
    bpy.ops.object.select_all(action='DESELECT')
    for ob in MODELO:
        ob.select_set(True)
    scene.frame_set(1)
    bpy.ops.export_scene.gltf(filepath=str(DIR/f'{ident}.glb'),export_format='GLB',use_selection=True,
                              export_animations=True,export_animation_mode='NLA_TRACKS',
                              export_frame_range=True,export_force_sampling=True)
    print('ASSET_OK',ident,len(MODELO),'objetos')


# 01: núcleo que queda fijo. El halo se suaviza con el material del visor Godot.
preparar()
luz=material('Luz_nucleo',(1,.88,.55),3)
halo=material('Halo_calido',(1,.76,.3),.3,.12)
# El editable de Blender también lleva el halo con borde suave.
nt=halo.node_tree
uv=nt.nodes.new('ShaderNodeTexCoord')
dist=nt.nodes.new('ShaderNodeVectorMath')
dist.operation='DISTANCE'
dist.inputs[1].default_value=(.5,.5,0)
nt.links.new(uv.outputs['UV'],dist.inputs[0])
rampa=nt.nodes.new('ShaderNodeValToRGB')
rampa.color_ramp.elements[0].position=0
rampa.color_ramp.elements[0].color=(.55,.55,.55,1)
rampa.color_ramp.elements[1].position=.46
rampa.color_ramp.elements[1].color=(0,0,0,1)
medio=rampa.color_ramp.elements.new(.16)
medio.color=(.12,.12,.12,1)
nt.links.new(dist.outputs['Value'],rampa.inputs[0])
nt.links.new(rampa.outputs['Color'],nt.nodes.get('Principled BSDF').inputs['Alpha'])
p,n=vuelo('Luz_Nucleo',luz,.45,True)
bpy.ops.mesh.primitive_plane_add(size=2)
q=incluir(bpy.context.object,'Halo_Suave',halo,p)
q.location=(0,0,0)
q.scale=(.75,.75,.75)
for j in range(7):
    a=j*math.tau/7
    r=.17+(j%3)*.06
    pts=[(math.cos(a)*r,math.sin(a)*r,0),(math.cos(a)*(r+.12),math.sin(a)*(r+.12),.015)]
    ob=curva(f'Luz_Destello_{j}',pts,.005,luz,p)
    ventana(ob,1,18+j,22+j,27+j,34+j)
guardar('01_bulbo_luz')

# 02: flecha de fuego en parábola y estallido de menos de una casilla.
preparar()
fuego=material('Fuego_cuerpo',(1,.17,.015),1.6)
caliente=material('Fuego_nucleo',(1,.72,.1),2.3)
p,n=vuelo('Fuego_Bola',fuego)
centro=esfera('Fuego_Centro',(0,0,0),(.08,.08,.08),caliente,p)
ventana(centro,.08,1,2,18,19)
for j in range(4):
    verts=[]
    for k in range(13):
        u=k/12
        x=-u*.6
        z=math.sin(u*5+j)*.055
        w=.11*(1-u)+.002
        verts.extend([(x,-w,z),(x,w,z)])
    ob=malla(f'Fuego_Cola_{j}',verts,[(k*2,k*2+1,k*2+3,k*2+2) for k in range(12)],fuego,p)
    ob.rotation_euler.x=j*math.pi/4
    ventana(ob,1,1,2,18,19)
expl=esfera('Fuego_Explosion',(0,0,.18),(.1,.1,.1),caliente)
ventana(expl,(.42,.42,.3),18,21,22,29)
for j in range(7):
    a=j*math.tau/7
    verts=[]
    for k in range(13):
        u=k/12
        r=.12+u*.48
        centro=Vector((math.cos(a)*r,math.sin(a)*r,.04+math.sin(u*math.pi)*(.45+(j%3)*.08)))
        lateral=Vector((-math.sin(a),math.cos(a),0))*(.13*(1-u)+.003)
        verts.extend([tuple(centro-lateral),tuple(centro+lateral)])
    ob=malla(f'Fuego_Lengua_{j}',verts,[(k*2,k*2+1,k*2+3,k*2+2) for k in range(12)],fuego)
    ventana(ob,1,19,22,24,31)
ring=aro('Fuego_Onda',.6,.018,fuego)
escala(ring,[(1,.0001),(18,.0001),(20,.35),(26,1),(30,.0001),(108,.0001)])
for j in range(16):
    a=j*2.39996
    ob=esfera(f'Fuego_Brasa_{j}',(0,0,.15),(.025,.025,.025),fuego)
    ventana(ob,.018+(j%3)*.006,19,20,30,42)
    posicion(ob,[(19,(0,0,.15)),(25,(math.cos(a)*.42,math.sin(a)*.42,.4+(j%3)*.06)),(39,(math.cos(a)*.65,math.sin(a)*.65,.025))])
guardar('02_bomba_resina')

# 03: hielo facetado, crecimiento escalonado y fragmentación.
preparar()
ice=material('Hielo_cristal',(.47,.69,.87),0,.86)
nieve=material('Hielo_escarcha',(.81,.91,.98),0,.55)
p,n=vuelo('Hielo_Bola',ice)
for j in range(7):
    a=j*2.39996
    r=0 if j==0 else .24+(j%3)*.12
    alto=1.12 if j==0 else .42+(j%3)*.18
    ob=cristal(f'Hielo_Cristal_{j}',(math.cos(a)*r,math.sin(a)*r,.015),.18 if j==0 else .105,alto,ice)
    if j:
        ob.rotation_euler=(math.cos(a)*.35,math.sin(a)*.35,a)
    ventana(ob,1,19+j%3,25+j%3,73,78)
floor=aro('Hielo_Escarcha',.5,.48,nieve)
escala(floor,[(1,.0001),(18,.0001),(24,1),(77,1),(95,.0001),(108,.0001)])
onda=aro('Hielo_Onda',.9,.025,nieve)
escala(onda,[(1,.0001),(18,.0001),(19,.2),(27,1.15),(30,.0001),(108,.0001)])
for j in range(20):
    a=j*2.39996
    ob=cristal(f'Hielo_Esquirla_{j}',(0,0,.3),.035,.1+(j%3)*.03,ice)
    ventana(ob,1,75,78,88,100)
    posicion(ob,[(76,(math.cos(a)*.2,math.sin(a)*.2,.3+(j%4)*.16)),(83,(math.cos(a)*.55,math.sin(a)*.55,.65+(j%3)*.12)),(96,(math.cos(a)*.9,math.sin(a)*.9,.03))])
guardar('03_bola_helada')

# 04: descarga fina, breve y de baja intensidad, con halo local amarillo.
preparar()
electric=material('Chispa_cuerpo',(1,.65,.12),.5)
hilo=material('Chispa_hilo',(1,.94,.72),1.3)
p,n=vuelo('Chispa_Bulbo',electric)
for j in range(3):
    puntos=[]
    for k in range(9):
        u=k/8
        puntos.append(((math.sin(k*4.2+j)*.11 if k not in [0,8] else 0),j*.035,.09+(1-u)*1.2))
    ob=curva(f'Chispa_Relampago_{j}',puntos,.009 if j else .013,hilo)
    ventana(ob,1,19+j*2,20+j*2,21+j*2,23+j*2)
for j in range(4):
    a=j*math.tau/4+.3
    puntos=[(0,0,.12),(.25*math.cos(a+.3),.25*math.sin(a+.3),.25),(.45*math.cos(a),.45*math.sin(a),.08)]
    ob=curva(f'Chispa_Rama_{j}',puntos,.006,hilo)
    ventana(ob,1,20,21,23,26)
ob=aro('Chispa_Onda',.45,.009,electric)
ventana(ob,1,19,22,24,30)
guardar('04_fruto_chispa')

manifest={"fps":24,"frames":108,"impacto_s":.75,"assets":["01_bulbo_luz","02_bomba_resina","03_bola_helada","04_fruto_chispa"],"origen":"Geometría y animaciones creadas en Blender; montaje y materiales finales en Godot"}
(DIR/'manifest.json').write_text(json.dumps(manifest,ensure_ascii=False,indent=2),encoding='utf-8')
print('TOTAL_ASSETS_OK: 4')
