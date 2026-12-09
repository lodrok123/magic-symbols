import sys; sys.path.insert(0,"C:/Users/paranda/AppData/Local/Temp/claude/s/253533755396/scratchpad/libro")
from build import *; import lib, math
def assemble(variant,split):
    load_mesh_bm()
    P=make_pieces(variant,split); stats(P)
    fnames=["front","frontstrap"]+(["frontspine"] if variant=="A" else [])+(["pagesF"] if split else [])
    bnames=["back","backstrap","spine","pages","feather","ribtop","ribbot","backspine","pagesB"]
    for n in ("pages","pagesB"):
        pass
    fr=group(P,fnames,(PIVX,-PIVY,0),"FRONT")
    bk=group(P,bnames,None,"BASE")
    return fr,bk
def render_set(tag,variant,split,angles,views,res=600):
    fr,bk=assemble(variant,split)
    cam=lib.setup(res)
    for a in angles:
        fr.rotation_euler=(0,0,-math.radians(a))
        vv=dict(views)
        if a==120: vv["seam"]=((-0.08,-0.05,0.11),(0.25,-0.8,0.9),0.16)
        for vn,(tg,d,sc) in vv.items():
            lib.shoot(cam,tg,d,1.5,D+f"t/{tag}_{a}_{vn}.png",ortho=sc)
if __name__=="__main__":
    if sys.argv[sys.argv.index('--')+1]=="O":
        load_mesh_bm(); cam=lib.setup()
        for vn,(tg,d,sc) in {"tres":((0,0,0),(0.5,-1,0.6),0.46),"frente":((0,0,0),(0,-1,0),0.46)}.items(): lib.shoot(cam,tg,d,1.5,D+f"t/ORIG_0_{vn}.png",ortho=sc)
        sys.exit()
    variant,split,tag=sys.argv[sys.argv.index("--")+1:][:3]
    views={"tres":((0,0,0),(0.5,-1,0.6),0.46),"frente":((0,0,0),(0,-1,0),0.46)}
    render_set(tag,variant,split=="1",[int(a) for a in sys.argv[sys.argv.index('--')+4].split(',')],views)
    # seam closeup @120 handled separately
