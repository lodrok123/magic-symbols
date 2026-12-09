import bpy,sys
sys.path.insert(0,".")
import lib
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath="C:/Users/paranda/Documents/magic-symbols/arte/equipo/grimorio_2.glb")
cam=lib.setup()
for n,d in {"o_frente":(0,-1,0),"o_tres":(1,-1.2,0.7),"o_lomo":(-1,0,0),"o_arriba":(0,0,1)}.items():
    lib.shoot(cam,(0,0,0),d,1.5,f"C:/Users/paranda/AppData/Local/Temp/claude/s/253533755396/scratchpad/libro/t/{n}.png",ortho=0.42)
