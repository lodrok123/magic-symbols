import bpy, math
from mathutils import Vector
def setup(res=600, world=1.2):
    sc=bpy.context.scene
    sc.render.engine="BLENDER_EEVEE"
    try: sc.render.engine="BLENDER_EEVEE_NEXT"
    except: pass
    sc.render.resolution_x=sc.render.resolution_y=res
    sc.view_settings.view_transform="AgX"; sc.view_settings.look="None"
    w=bpy.data.worlds.new("w"); sc.world=w; w.use_nodes=True
    bg=w.node_tree.nodes["Background"]; bg.inputs[0].default_value=(0.55,0.58,0.65,1); bg.inputs[1].default_value=world
    sun=bpy.data.objects.new("sun",bpy.data.lights.new("sun","SUN")); sc.collection.objects.link(sun)
    sun.data.energy=4; sun.rotation_euler=(math.radians(50),math.radians(10),math.radians(-30))
    sun2=bpy.data.objects.new("sun2",bpy.data.lights.new("sun2","SUN")); sc.collection.objects.link(sun2)
    sun2.data.energy=2; sun2.rotation_euler=(math.radians(60),math.radians(0),math.radians(150))
    cam=bpy.data.objects.new("c",bpy.data.cameras.new("c")); sc.collection.objects.link(cam); sc.camera=cam
    return cam
def shoot(cam,target,direction,dist,path,ortho=None,lens=None):
    sc=bpy.context.scene
    dv=Vector(direction).normalized()
    cam.location=Vector(target)+dv*dist
    cam.rotation_euler=(-dv).to_track_quat("-Z","Y" if abs(dv.z)<0.99 else "Y").to_euler()
    if ortho: cam.data.type="ORTHO"; cam.data.ortho_scale=ortho
    else: cam.data.type="PERSP"; cam.data.lens=lens or 50
    sc.render.filepath=path; bpy.ops.render.render(write_still=True)
