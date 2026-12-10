#!/bin/bash
# uso: barrido.sh back hipsfwd drop
cd /c/Users/paranda/Documents/magic-symbols
python - "$1" "$2" "$3" <<'PY'
import sys,re
b,h,d=sys.argv[1:4]
p='herramientas/blender/clip_empuje_piloto.py'
s=open(p,encoding='utf-8',newline='').read()
s=re.sub(r'"LeftFoot": \{"mov": \(-0\.[0-9]+, ([0-9.]+), 0\.0\), "rot": \(0, 28, 0\)\}',lambda m:'"LeftFoot": {"mov": (-%s, %s, 0.0), "rot": (0, 28, 0)}'%(b,m.group(1)),s)
ds=iter([float(d),float(d)+0.01,float(d)+0.005])
s=re.sub(r'"Hips": \{"mov": \(0\.[0-9]+, -0\.01, -0\.[0-9]+\)',lambda m:'"Hips": {"mov": (%s, -0.01, -%.3f)'%(h,next(ds)),s)
s=re.sub(r'"LeftFoot": \{"mov": \(-0\.1[0-9]*,','"LeftFoot": {"mov": (-%s,'%b,s) if False else s
open(p,'w',encoding='utf-8',newline='').write(s)
PY
"/c/Program Files/Blender Foundation/Blender 5.2/blender.exe" -b --python herramientas/blender/clip_empuje_piloto.py -- --idle output/clip_empuje_piloto/idle_jugadora_intermedia.json --tira "$(pwd)/output/clip_empuje_piloto/tira3" --fotogramas 8 --sin_export 2>&1 | grep "DIAG pie\|DIAG rodilla\|DIAG suela\|DIAG cadera"
