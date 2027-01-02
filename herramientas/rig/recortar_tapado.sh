#!/bin/bash
# RECORTA de una prenda de jugadora_intermedia lo que otras tapan y vuelve a montar su .glb (ver recortar_tapado.py):
#   herramientas/rig/recortar_tapado.sh <pieza de debajo> <pieza de arriba>[,<otra>...] [fuera=0.04] [dentro=0.05] [anillos=2] [doble_cara]
# Las dos tienen que estar ya instaladas (instalar_prenda.sh). Variables: BLENDER y GODOT, como instalar_prenda.sh.
set -e
abajo="$1"; arriba="$2"; shift 2
opciones=(); montaje=(); for a in "$@"; do if [ "$a" = "doble_cara" ]; then montaje+=("$a"); else opciones+=("$a"); fi; done
raiz="$(cd "$(dirname "$0")/../.." && pwd)"; cd "$raiz"
blender="${BLENDER:-herramientas/rig/blender_nube.sh}"; godot="${GODOT:-godot}"
d="arte/meshy/entrada/jugadora_intermedia/ropa"
rutas=(); IFS=',' read -ra ar <<< "$arriba"; for x in "${ar[@]}"; do rutas+=("$d/$x/$x.json"); done
"$blender" -b --factory-startup -P herramientas/rig/recortar_tapado.py -- "$d/$abajo/$abajo.json" "${rutas[@]}" "${opciones[@]}" | grep -a "^RECORTADA\|Error\|Traceback" || true
nombre="$(python3 -c "import sys; print(''.join(p.capitalize() for p in sys.argv[1].split('_')))" "$abajo")"
"$godot" --headless --path . --script res://herramientas/montar_ropa_glb.gd -- "$d/$abajo" "$abajo" "arte/modelos/ropa_int_$abajo.glb" "$nombre" \
	"base=res://arte/modelos/jugadora_intermedia.glb" muslos espinilla "${montaje[@]}" 2>&1 | grep -a "^ERROR: \(no\|el\|uso\)\|SCRIPT ERROR\|escrito\|guardad" || true
