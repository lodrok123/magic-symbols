import bpy, bmesh, json, math
from mathutils import Vector, Matrix
D="C:/Users/paranda/AppData/Local/Temp/claude/s/253533755396/scratchpad/libro/"
GLB="C:/Users/paranda/Documents/magic-symbols/arte/equipo/grimorio_2.glb"
ISL=json.load(open(D+"islands.json"))
STRAP={0,8,2,19,7,35,52,114,39,41,33}
FEATHER={1,4,17,22}
RIB_TOP={18,23,42}; RIB_BOT={20}
SPINE={6}; PAGES={5}
PIVX=-0.07; PIVY=0.041
PX0,PX1,PZ0,PZ1=-0.0955,0.1185,-0.1165,0.1295

def island_class():
    cl={}
    for I in ISL:
        i=I["i"]
        if i in STRAP: c="strap"
        elif i in FEATHER: c="feather"
        elif i in RIB_TOP: c="ribtop"
        elif i in RIB_BOT: c="ribbot"
        elif i in SPINE: c="spine"
        elif i in PAGES: c="pages"
        else:
            cy=(I["lo"][1]+I["hi"][1])/2
            c="front" if cy<0 else "back"
        for f in I["faces"]: cl[f]=c
    return cl

CODE={"front":0,"back":1,"pages":2,"spine":3,"strap":4,"feather":5,"ribtop":6,"ribbot":7,"frontstrap":8,"backstrap":9,"frontspine":10,"backspine":11,"pagesF":12,"pagesB":13}
NAME={v:k for k,v in CODE.items()}

def load_mesh_bm():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=GLB)
    o=[o for o in bpy.context.scene.objects if o.type=="MESH"][0]
    return o
def make_pieces(variant="A", split_pages=False, debug=False):
    """variant A: spine halves go with each cover; B: spine whole, fixed with back cover"""
    o=[o for o in bpy.context.scene.objects if o.type=="MESH"][0]
    mesh=o.data
    cl=island_class()
    bm=bmesh.new(); bm.from_mesh(mesh)
    bm.normal_update()
    lay=bm.faces.layers.int.new("cls")
    bm.faces.ensure_lookup_table()
    for f in bm.faces: f[lay]=CODE[cl[f.index]]
    # bisect strap + spine (+pages) at y=0
    cut={"strap","spine"}|({"pages"} if split_pages else set())
    geom=[f for f in bm.faces if NAME[f[lay]] in cut]
    gg=list(geom); ge={e for f in geom for e in f.edges}; gv={v for f in geom for v in f.verts}
    bmesh.ops.bisect_plane(bm,geom=gg+list(ge)+list(gv),plane_co=(0,0,0),plane_no=(0,1,0),clear_inner=False,clear_outer=False)
    bm.faces.ensure_lookup_table()
    uv=bm.loops.layers.uv.active
    for f in bm.faces:
        c=NAME[f[lay]]; cy=f.calc_center_median().y
        if c=="strap": f[lay]=CODE["frontstrap" if cy<0 else "backstrap"]
        elif c=="spine": f[lay]=CODE[("frontspine" if cy<0 else "backspine") if variant=="A" else "spine"]
        elif c=="pages" and split_pages: f[lay]=CODE["pagesF" if cy<0 else "pagesB"]
        if variant=="B" and c=="spine": pass
    # variant B: spine fixed -> merge halves into class "spine"
    if variant=="B":
        for f in bm.faces:
            if NAME[f[lay]] in("frontspine","backspine"): f[lay]=CODE["spine"]
    bm.normal_update()
    # materials: 0 orig, 1 parchment, 2 inner
    mats=list(mesh.materials)
    pm=bpy.data.materials.new("parch"); pm.use_nodes=True
    b=pm.node_tree.nodes["Principled BSDF"]; b.inputs["Base Color"].default_value=(0.80,0.66,0.42,1); b.inputs["Roughness"].default_value=0.9
    im=bpy.data.materials.new("inner"); im.use_nodes=True
    b=im.node_tree.nodes["Principled BSDF"]; b.inputs["Base Color"].default_value=(0.10,0.17,0.24,1); b.inputs["Roughness"].default_value=0.7
    # inner faces
    for f in bm.faces:
        c=NAME[f[lay]]; n=f.normal; cen=f.calc_center_median()
        if False and c in("front","back") and abs(n.y)>0.85 and 0.030<abs(cen.y)<0.040 and (n.y*cen.y<0):
            f.material_index=2
        if c in("pages","pagesF","pagesB") and abs(n.y)>0.85 and abs(cen.y)>0.030 and cen.x>-0.09:
            f.material_index=1
    pieces={}
    present=sorted({f[lay] for f in bm.faces})
    for code in present:
        b2=bm.copy(); l2=b2.faces.layers.int["cls"]
        dele=[f for f in b2.faces if f[l2]!=code]
        bmesh.ops.delete(b2,geom=dele,context="FACES")
        caps={"pages":[(-0.0365,-1),(0.0365,1)],"pagesF":[(0.0,1),(-0.0365,-1)],"pagesB":[(0.0,-1),(0.0365,1)]}.get(NAME[code],[])
        for yc,ny in caps:
            x0=PX0 if yc==0.0 else -0.072
            vs=[b2.verts.new((x,yc,z)) for x,z in ((x0,PZ0),(PX1,PZ0),(PX1,PZ1),(x0,PZ1))]
            f=b2.faces.new(vs); f.normal_update()
            if f.normal.y*ny<0: f.normal_flip()
            f.material_index=1
            bmesh.ops.triangulate(b2,faces=[f])
        me=bpy.data.meshes.new(NAME[code])
        b2.to_mesh(me); b2.free()
        for m in mats+[pm,im]: me.materials.append(m)
        ob=bpy.data.objects.new(NAME[code],me); bpy.context.scene.collection.objects.link(ob)
        pieces[NAME[code]]=ob
    bpy.data.objects.remove(o)
    return pieces
def set_pivot(ob,p):
    p=Vector(p)
    ob.data.transform(Matrix.Translation(-p)); ob.location=p
def group(pieces,names,pivot,tag):
    """join named pieces into one object with pivot"""
    obs=[pieces[n] for n in names if n in pieces]
    for o in bpy.context.scene.objects: o.select_set(False)
    for o in obs: o.select_set(True)
    bpy.context.view_layer.objects.active=obs[0]
    bpy.ops.object.join()
    r=bpy.context.view_layer.objects.active; r.name=tag
    if pivot is not None: set_pivot(r,pivot)
    return r
def stats(pieces):
    for k,o in sorted(pieces.items()):
        print("PIECE",k,"tris",sum(len(p.vertices)-2 for p in o.data.polygons))
