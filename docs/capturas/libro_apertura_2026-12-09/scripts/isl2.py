import bpy, bmesh, json
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath="C:/Users/paranda/Documents/magic-symbols/arte/equipo/grimorio_2.glb")
o=[o for o in bpy.context.scene.objects if o.type=="MESH"][0]
m=o.data
par={}
def fd(a):
    while par.setdefault(a,a)!=a:
        par[a]=par[par[a]]; a=par[a]
    return a
key=lambda v:tuple(round(c*20000) for c in m.vertices[v].co)
for p in m.polygons:
    ks=[key(v) for v in p.vertices]
    for k in ks[1:]: par[fd(k)]=fd(ks[0])
grp={}
for p in m.polygons:
    grp.setdefault(fd(key(p.vertices[0])),[]).append(p.index)
isl=sorted(grp.values(),key=len,reverse=True)
out=[]
for i,fs in enumerate(isl):
    vs={v for f in fs for v in m.polygons[f].vertices}
    lo=[min(m.vertices[v].co[k] for v in vs) for k in range(3)]; hi=[max(m.vertices[v].co[k] for v in vs) for k in range(3)]
    out.append(dict(i=i,n=len(fs),lo=lo,hi=hi,faces=fs))
json.dump(out,open("islands.json","w"))
print("NISL",len(out))
