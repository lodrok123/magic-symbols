#!/bin/bash
# PASA EL ARMARIO de jugadora_intermedia al habitante varón: cada prenda `<x>_int` de arte/modelos/ropa.json -> `<x>_var`
# (arte/modelos/ropa_var_<x>.glb), con herramientas/pasar_ropa_a_cuerpo.gd, y la apunta en ropa.json con lo mismo que apaga la de ella.
#
#   herramientas/rig/pasar_armario.sh [<prenda sin sufijo> ...]      sin argumentos: todas las que ya tienen entrada `_var`
#   herramientas/rig/pasar_armario.sh corpino                        una prenda nueva: la pasa y le crea la entrada
#
# El margen sobre la piel va por capa, para que una prenda de encima no se cruce con la de debajo (las dos se ciñen a la MISMA piel):
#   base (el conjunto) 2 mm · capa «medio» (chaleco, túnica, mandil) 14 mm · capa «exterior» (capas y capuchas) 20 mm.
# Después hay que volver a lanzar tools/autorig_habitante_varon.py: calcula qué pelo sobresale de cada capucha y lo apunta en ropa.json.
# Variable: GODOT (el ejecutable de Godot 4).
set -e
cd "$(dirname "$0")/../.."
godot="${GODOT:-godot}"
python3 - "$@" <<'PY' > /tmp/pasar_armario.$$
import json, sys
ruta = "arte/modelos/ropa.json"
d = json.load(open(ruta, encoding="utf-8"))
pedidas = sys.argv[1:] or [k[:-4] for k, v in d.items() if k.endswith("_var") and v.get("cuerpo") == "habitante_varon" and k[:-4] + "_int" in d]      # las de un kit propio de él (cantero_*) no vienen de ella
for p in pedidas:
    de = d.get(p + "_int")
    if de is None:
        sys.stderr.write("no hay prenda %s_int en ropa.json\n" % p)
        continue
    glb = de["glb"]
    sal = glb.replace("ropa_int_", "ropa_var_")
    nueva = dict(d.get(p + "_var", de))
    nueva.update({"glb": sal, "cuerpo": "habitante_varon"})
    if p + "_var" not in d:
        nueva["oculta"] = [z for z in de.get("oculta", []) if not z.startswith("pelo_fuera_")]
    d[p + "_var"] = nueva
    base = p == "conjunto"
    margen = 0.002 if base else (0.020 if de.get("capa") == "exterior" else 0.014)
    print(glb, sal, margen)
open(ruta, "w", encoding="utf-8").write(json.dumps(d, ensure_ascii=False, indent="\t") + "\n")
PY
while read -r glb sal margen; do
	"$godot" --headless --path . --script res://herramientas/pasar_ropa_a_cuerpo.gd -- "res://arte/modelos/$glb.glb" res://arte/modelos/jugadora_intermedia.glb \
		res://arte/modelos/habitante_varon.glb "arte/modelos/$sal.glb" "margen=$margen" 2>&1 | grep -a "^PASADA\|SCRIPT ERROR" | cut -c1-200 || true
done < /tmp/pasar_armario.$$
rm -f /tmp/pasar_armario.$$
