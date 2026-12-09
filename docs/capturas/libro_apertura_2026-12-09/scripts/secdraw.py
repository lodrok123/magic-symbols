import json
from PIL import Image,ImageDraw
d=json.load(open("secs.json"))
S=900
tiles=[]
for k,segs in d.items():
    im=Image.new("RGB",(S,S),"white"); dr=ImageDraw.Draw(im)
    if k.startswith("x"):  # horiz = y (-0.08..0.08), vert = z
        sc=S/0.36; ox=S/2; oy=S/2
        for a,b,c,e in segs: dr.line([ox+a*sc,oy-b*sc,ox+c*sc,oy-e*sc],fill="black",width=2)
        for yy in (-0.073,-0.05,-0.025,0,0.025,0.05,0.073):
            dr.line([ox+yy*sc,0,ox+yy*sc,S],fill=(255,150,150),width=1); dr.text((ox+yy*sc+2,5),f"{yy:+.3f}",fill="red")
        dr.text((10,S-20),k+"  (horiz=y, vert=z)",fill="blue")
    else: # z: horiz = x, vert=y (scale larger)
        sc=S/0.36; ox=S/2; oy=S/2
        for a,b,c,e in segs: dr.line([ox+a*sc,oy-b*sc*1,ox+c*sc,oy-e*sc],fill="black",width=2)
        for yy in (-0.073,-0.05,-0.025,0,0.025,0.05,0.073):
            dr.line([0,oy-yy*sc,S,oy-yy*sc],fill=(255,150,150),width=1); dr.text((5,oy-yy*sc),f"y{yy:+.3f}",fill="red")
        dr.text((10,S-20),k+"  (horiz=x, vert=y)",fill="blue")
    tiles.append(im.resize((600,600)))
sheet=Image.new("RGB",(1800,1200),"white")
for i,t in enumerate(tiles): sheet.paste(t,((i%3)*600,(i//3)*600))
sheet.save("cortes.png")
