#!/bin/bash
# BLENDER DONDE NO ESTÁ INSTALADO (una sesión en la nube): hace de «blender -b [--factory-startup] -P guion.py -- argumentos» con el
# módulo `bpy` de pip, que es Blender entero sin ventana. La primera vez lo descarga (1 GB, unos 10 s) en $BLENDER_NUBE.
#
#   herramientas/rig/blender_nube.sh -b -P herramientas/rig/encajar_ropa.py -- <prenda.glb> <cuerpo.glb> <salida> <config.json>
#
# Por qué no basta `python3 guion.py`: los guiones hacen `import bmesh` antes que `import bpy`, y fuera de Blender `bmesh` no existe
# hasta que se ha cargado `bpy`.
# Probado el 1/1/2027 con bpy 5.3.1: decimar_por_zonas + autorig_jugadora_intermedia rehacen el cuerpo de la jugadora (mismos 66 huesos
# y 17 superficies; 25.906 vértices frente a 25.908) y encajar_ropa da el chaleco con sus mismos 11.413 vértices.
set -e
donde="${BLENDER_NUBE:-$HOME/.cache/blender_nube}"
guion=""
resto=()
while [ $# -gt 0 ]; do
	case "$1" in
		-b|--background|--factory-startup) shift ;;
		-P|--python) guion="$2"; shift 2 ;;
		--) resto=("$@"); break ;;
		*) shift ;;
	esac
done
if [ -z "$guion" ]; then
	echo "uso: $0 -b -P <guion.py> -- <argumentos>" >&2
	exit 2
fi
if [ ! -d "$donde/bpy" ]; then
	pip install --quiet --target "$donde" "bpy==5.3.1"
fi
PYTHONPATH="$donde" exec python3 -c '
import runpy, sys
import bpy, bmesh, mathutils
guion = sys.argv[1]
sys.argv = ["blender", "-b", "-P", guion] + sys.argv[2:]
bpy.ops.wm.read_factory_settings()
runpy.run_path(guion, run_name="__main__")
' "$guion" "${resto[@]}"
