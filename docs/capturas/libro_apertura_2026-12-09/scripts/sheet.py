import sys
from PIL import Image,ImageDraw,ImageFont
tag,out,title=sys.argv[1:4]
try: F=ImageFont.truetype("arial.ttf",22)
except: F=ImageFont.load_default()
cells=[("closed 3/4","0_tres"),("open 60 3/4","60_tres"),("open 120 3/4","120_tres"),
       ("closed front","0_frente"),("open 60 front","60_frente"),("open 120 front","120_frente"),
       ("open 175 3/4","175_tres"),("open 175 front","175_frente"),("seam closeup @120","120_seam")]
S=Image.new("RGB",(1800,1800+40),"white"); d=ImageDraw.Draw(S)
d.text((10,8),title,fill="black",font=F)
for i,(lab,k) in enumerate(cells):
    im=Image.open(f"t/{tag}_{k}.png").convert("RGB")
    x,y=(i%3)*600,40+(i//3)*600
    S.paste(im,(x,y)); d.rectangle([x,y,x+330,y+28],fill="black"); d.text((x+6,y+3),lab,fill="white",font=F)
S.save(out)
