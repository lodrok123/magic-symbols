#!/bin/bash
cd /c/Users/paranda/Documents/magic-symbols
"/c/Program Files/Blender Foundation/Blender 5.2/blender.exe" -b --python herramientas/blender/clip_empuje_piloto.py -- --idle output/clip_empuje_piloto/idle_jugadora_intermedia.json --tira "$(pwd)/output/clip_empuje_piloto/tira3" --fotogramas 0,3,8,10 --manos --sin_export 2>&1 | grep -i "Traceback\|Error:"
python - <<'PY'
from PIL import Image
d='output/clip_empuje_piloto/tira3/'
names=['mano_a_f00','mano_b_f00','mano_a_f03','mano_b_f03','mano_a_f08','mano_b_f08','mano_a_f10','mano_b_f10']
out=Image.new('RGB',(4*480,2*480))
for i,n in enumerate(names):
    out.paste(Image.open(d+n+'.png').convert('RGB'),((i//2)*480,(i%2)*480))
out.save('output/clip_empuje_piloto/manos.png')
PY
