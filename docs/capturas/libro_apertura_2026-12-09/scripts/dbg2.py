import sys; sys.path.insert(0,"C:/Users/paranda/AppData/Local/Temp/claude/s/253533755396/scratchpad/libro")
from build import *
load_mesh_bm()
o=[o for o in bpy.context.scene.objects if o.type=="MESH"][0]
cl=island_class()
bm=bmesh.new(); bm.from_mesh(o.data); bm.normal_update(); bm.faces.ensure_lookup_table()
rows=[]
for f in bm.faces:
    if cl[f.index]=="pages" and abs(f.normal.y)>0.85:
        rows.append((round(f.calc_center_median().y,4),round(f.normal.y,2),round(f.calc_area()*1e6),f.index))
rows.sort(key=lambda r:-r[3])
print("NPAGEYFACES",len(rows))
for r in rows: print("R",r)
print("----")
rows=[]
for f in bm.faces:
    c=cl[f.index]
    if c in("front","back","spine") and abs(f.normal.y)>0.85 and f.calc_area()>2e-5:
        cen=f.calc_center_median()
        rows.append((c,round(cen.y,4),round(f.normal.y,2),round(f.calc_area()*1e6),round(cen.x,3),f.index))
rows.sort(key=lambda r:-r[3])
for r in rows: print("Q",r)
