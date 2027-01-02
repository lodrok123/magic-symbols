#!/bin/bash
# ENCAJA E INSTALA una prenda de Meshy sobre jugadora_intermedia, de una vez (los dos pasos que antes se lanzaban a mano):
#   1. Blender: herramientas/rig/encajar_ropa.py con la config herramientas/rig/ropa_intermedia_<pieza>.json
#      -> arte/meshy/entrada/jugadora_intermedia/ropa/<pieza>/<pieza>.json y su textura
#   2. Godot:   herramientas/montar_ropa_glb.gd -> arte/modelos/ropa_int_<pieza>.glb, con el esqueleto del cuerpo del juego
#
#   herramientas/rig/instalar_prenda.sh <pieza> <prenda_meshy.glb> [rigido=<hueso>] [doble_cara] [zonas=<reglas.json>]
#
# `rigido_sobre=mixamorig_Head:1.39`: solo lo que queda por encima de esa altura (una cabeza de recambio).
# `rigido=mixamorig_Head`: la prenda entera pesa en ese hueso (un sombrero, un pañuelo). Sin ello los pesos se copian del punto más cercano
# del cuerpo, y el ala de un sombrero cogería peso del cuello y de los hombros: se doblaría al girar la cabeza.
# Variables: BLENDER (por omisión, herramientas/rig/blender_nube.sh) y GODOT (el ejecutable de Godot 4).
# CUERPO=habitante_varon la encaja sobre el varón (1/1/2027, kits por oficio): config herramientas/rig/ropa_varon_<pieza>.json, salida en
# arte/meshy/entrada/habitante_varon/ropa/<pieza> y arte/modelos/ropa_var_<pieza>.glb. Sin ello, todo como siempre, sobre jugadora_intermedia.
# El comando de montaje es el de las prendas que ya hay: con él, el chaleco rojo sale idéntico al instalado (comprobado el 1/1/2027).
set -e
pieza="$1"; glb="$2"; shift 2
rigido=""; rigido_sobre=""; extra=()
for a in "$@"; do
	case "$a" in
		rigido=*) rigido="${a#rigido=}" ;;
		rigido_sobre=*) rigido_sobre="${a#rigido_sobre=}" ;;
		*) extra+=("$a") ;;
	esac
done
raiz="$(cd "$(dirname "$0")/../.." && pwd)"
cd "$raiz"
blender="${BLENDER:-herramientas/rig/blender_nube.sh}"
godot="${GODOT:-godot}"
cuerpo="${CUERPO:-jugadora_intermedia}"
if [ "$cuerpo" = "habitante_varon" ]; then
	config="herramientas/rig/ropa_varon_$pieza.json"; destino="arte/modelos/ropa_var_$pieza.glb"; forma=()
else
	config="herramientas/rig/ropa_intermedia_$pieza.json"; destino="arte/modelos/ropa_int_$pieza.glb"; forma=(muslos espinilla)
fi
salida="arte/meshy/entrada/$cuerpo/ropa/$pieza"
"$blender" -b -P herramientas/rig/encajar_ropa.py -- "$glb" "arte/modelos/${cuerpo}_encaje.glb" "$salida" "$config" \
	| grep -a "^PRENDA\|^EXPORTADA\|^INFORME\|dentro\|Error\|Traceback" || true
if [ -n "$rigido" ]; then
	python3 - "$salida/$pieza.json" "$rigido" <<'PY'
import json, sys
ruta, hueso = sys.argv[1], sys.argv[2]
d = json.load(open(ruta))
d["huesos"] = [hueso]
d["joints"] = [[0, 0, 0, 0]] * len(d["pos"])
d["weights"] = [[1.0, 0.0, 0.0, 0.0]] * len(d["pos"])
json.dump(d, open(ruta, "w"))
print("RIGIDO: %d vértices a %s" % (len(d["pos"]), hueso))
PY
fi
if [ -n "$rigido_sobre" ]; then
	# `rigido_sobre=<hueso>:<altura>` (una cabeza de recambio): por encima de esa altura todo pesa en ese hueso; por debajo se quedan los pesos
	# copiados del cuerpo, para que el borde del cuello se mueva con el cuello de él y no se abra al girar la cabeza.
	python3 - "$salida/$pieza.json" "${rigido_sobre%%:*}" "${rigido_sobre##*:}" <<'PY'
import json, sys
ruta, hueso, alto = sys.argv[1], sys.argv[2], float(sys.argv[3])
d = json.load(open(ruta))
if hueso not in d["huesos"]:
    d["huesos"].append(hueso)
h = d["huesos"].index(hueso)
n = 0
for k, p in enumerate(d["pos"]):
    if p[1] > alto:
        d["joints"][k] = [h, 0, 0, 0]
        d["weights"][k] = [1.0, 0.0, 0.0, 0.0]
        n += 1
json.dump(d, open(ruta, "w"))
print("RIGIDO: %d de %d vértices a %s (por encima de %.2f)" % (n, len(d["pos"]), hueso, alto))
PY
fi
nombre="$(python3 -c "import sys; print(''.join(p.capitalize() for p in sys.argv[1].split('_')))" "$pieza")"
"$godot" --headless --path . --script res://herramientas/montar_ropa_glb.gd -- "$salida" "$pieza" "$destino" "$nombre" \
	"base=res://arte/modelos/$cuerpo.glb" "${forma[@]}" "${extra[@]}" 2>&1 | grep -a "^ERROR: \(no\|el\|uso\)\|SCRIPT ERROR\|escrito\|guardad" || true
ls -la "$destino" | awk '{print "INSTALADA", $NF, $5, "bytes"}'
