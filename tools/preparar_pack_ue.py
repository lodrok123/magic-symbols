"""PREPARAR PACK DE UNREAL (2/12/2026): lleva a Godot lo exportado con tools/ue_exportar_pack.py.

Es la versión general de preparar_pure_nature.py, para los packs que vienen como proyecto de Unreal entero:
    fantasy_env    «Fantasy Environment» (East Gate of Stratholme, UE 4.27)   E:/ue_proyectos/FantasyEnvironment_export
    stylescape_hd  «Stylescape HD» (naturaleza, UE 5.6)                        E:/ue_proyectos/StylescapeNwiro_export

Uso (desde la raíz del repo):
    python tools/preparar_pack_ue.py fantasy_env
    python tools/preparar_pack_ue.py stylescape_hd
    python tools/preparar_pack_ue.py <carpeta_de_arte> <carpeta_export>      (otro pack)

Copia las mallas FBX a arte/<pack>/mallas/ y las texturas a arte/<pack>/texturas/ en PNG a 1K como máximo (lo que pidió Pablo
para Lost Cave). Las normales de Unreal vienen en convenio DirectX: se les invierte el verde para Godot (OpenGL). Se reconocen por
la compresión que les puso Unreal (TC_NORMALMAP) o por el nombre del parámetro. Solo convierte lo que falta.
Nada de esto va a git (licencia de Fab). Después: importar en Godot y herramientas/generar_piezas_pack_ue.gd.
"""
import json
import os
import shutil
import sys

from PIL import Image

Image.MAX_IMAGE_PIXELS = None
LADO_MAX = 1024
CONOCIDOS = {
	"fantasy_env": "E:/ue_proyectos/FantasyEnvironment_export",
	"stylescape_hd": "E:/ue_proyectos/StylescapeNwiro_export",
}


# ----------------------------------------------------------------------------------------------------------------------
# RECETA SIMPLE de cada material: lo que cabe en un StandardMaterial3D de Godot (color, relieve, rugosidad, oclusión, metal,
# emisión, tinte y recorte). No copia el grafo del maestro de Unreal (viento, translucidez de hoja, musgo por vértices, nieve):
# eso sería portar cada maestro como se hizo con M_RuinsMaster. Sirve para ver y colocar las piezas con su textura.
# Se elige StandardMaterial3D a propósito: es el que el juego convierte a su material (el que se quema, se moja y se hiela).
# ----------------------------------------------------------------------------------------------------------------------
P_COLOR = ("basecolor", "base color", "diffuse", "albedo", "c", "d", "color", "rock diffuse", "grass diffuse")
P_NORMAL = ("normal", "n", "normal map", "rock normal")
## Parámetros de capas que la receta simple no pinta (musgo, tierra, pintura por vértices) o que no son de superficie (viento, cielo).
P_FUERA = ("moss", "dirt", "vertex", "noise", "wave", "sky", "cliffs normal")
P_EMISION = ("emmisive", "emissive", "e")
P_OPACIDAD = ("op", "opacity", "opacity mask", "mask", "alpha")
CANALES = "rgba"
## Qué significa cada sigla en el nombre de una textura empaquetada (T_Bush_R_SS_AO_OM = rugosidad, translucidez, oclusión, opacidad).
SIGLAS = {"R": "rugosidad", "AO": "oclusion", "O": "oclusion", "M": "metal", "OM": "opacidad", "SS": "", "H": "", "S": ""}


def _param(tx: dict, nombres) -> str:
	"""La textura del primer nombre de `nombres` que tenga el material (el orden de la lista es la prioridad)."""
	por_nombre = {p.strip().lower(): t for p, t in tx.items() if t}
	for n in nombres:
		if n in por_nombre:
			return por_nombre[n]
	return ""


def _empaquetado(nombre_tex: str) -> dict:
	"""{'rugosidad': 'r', 'oclusion': 'b', ...} según las siglas del final del nombre. ORM y sus variantes van por letras."""
	corto = nombre_tex.split("__")[-1]
	trozos = corto.split("_")
	if trozos[-1].upper() in ("ORM", "AORM"):
		return {"oclusion": "r", "rugosidad": "g", "metal": "b"}
	if trozos[-1].upper() in ("AORS",):
		return {"oclusion": "r", "rugosidad": "g"}
	cola = []
	for t in reversed(trozos):
		if t.upper() in SIGLAS:
			cola.insert(0, t.upper())
		else:
			break
	return {SIGLAS[s]: CANALES[i] for i, s in enumerate(cola[:4]) if SIGLAS[s]}


def _con_alfa(ruta: str) -> bool:
	"""¿La textura trae un canal alfa que recorta algo (no todo opaco)?"""
	if not os.path.exists(ruta):
		return False
	im = Image.open(ruta)
	if im.mode != "RGBA":
		return False
	return im.getchannel("A").getextrema()[0] < 128


# ----------------------------------------------------------------------------------------------------------------------
# ACERCAR LA PIEDRA Y LA MADERA A LAS DEL PROYECTO (3/12/2026, Pablo: «aproxima los materiales a los usados en el proyecto para que no
# desentonen; la piedra y la madera en el pack son más oscuras»).
# El color de referencia es la media de las texturas que ya viste el juego en las ruinas (arte/stylescape/texturas, medidas el 3/12):
#   piedra  T_StoneRuins_D 125·118·107, T_WallTrim_NoMoss_D 113·106·96, T_WallTrim_Dmg_D 110·103·92  -> 116·109·98 (gris cálido, saturación 0,08)
#   madera  T_Wood_D 124·93·67 (las puertas)
# Medido en los packs, con su tinte: brasero de piedra 48·46·37, muralla 43·40·31, rocas de Fantasy 67·47·23, farol 52·42·40, cofres 82·77·74;
# las rocas y troncos de Stylescape HD ya andan cerca (0,31-0,55 de luminosidad).
# Qué se hace: a la textura de color de cada material de piedra o de madera se le multiplica cada canal para llevar SU media hacia la de
# referencia (FUERZA = cuánto del camino: 1 la iguala, 0 la deja como viene), el tinte del pack queda horneado dentro y se guarda como
# `aj__<material>.png`. La textura original no se toca. Es un cambio de nivel y de tono, no de dibujo: las vetas y las juntas son las del pack.
# ----------------------------------------------------------------------------------------------------------------------
OBJETIVO = {"piedra": (116.0, 109.0, 98.0), "madera": (124.0, 93.0, 67.0)}
FUERZA = 0.75
GANANCIA_MAX = 2.6
## Por el nombre del material. Fuera a propósito: nieve, cañones de desierto (arenisca roja), el escaparate y lo que no es piedra ni madera.
ES_PIEDRA = ("bigtorch", "mi_torch", "tower", "rocks", "mi_rock", "forestrock", "cliff", "stone_fence", "cobblestone", "mountain")
ES_MADERA = ("barrelsandcoins", "chests", "woodplanks", "streetlight", "trunk", "bark", "fallenlog", "driftwood", "stump", "dead_tree", "mi_branches")
NO_AJUSTAR = ("snow", "canyon", "platform", "impostor")


def _clase_material(clave: str) -> str:
	n = clave.split("__")[-1].lower()
	if any(x in n for x in NO_AJUSTAR):
		return ""
	if any(x in n for x in ES_PIEDRA):
		return "piedra"
	if any(x in n for x in ES_MADERA):
		return "madera"
	return ""


def _acercar_al_proyecto(clave: str, r: dict, dir_tex: str) -> None:
	clase = _clase_material(clave)
	if not clase or not r["albedo"] or r["recorte"]:
		return
	im = Image.open(os.path.join(dir_tex, r["albedo"] + ".png")).convert("RGB")
	# el tinte de Unreal es lineal: sobre una textura sRGB equivale más o menos a multiplicar por tinte^(1/2,2)
	tinte = [max(float(x), 0.0) ** (1.0 / 2.2) for x in r["tinte"]]
	pequena = im.resize((64, 64), Image.BOX)
	px = list(pequena.getdata()) if not hasattr(pequena, "get_flattened_data") else list(pequena.get_flattened_data())
	media = [sum(p[i] for p in px) / len(px) * tinte[i] for i in range(3)]
	ganancia = []
	for i in range(3):
		destino = media[i] + (OBJETIVO[clase][i] - media[i]) * FUERZA
		ganancia.append(min(destino / max(media[i], 1.0), GANANCIA_MAX) * tinte[i])
	canales = [c.point(lambda v, g=ganancia[i]: min(255, int(round(v * g)))) for i, c in enumerate(im.split())]
	nombre = "aj__" + clave.replace("/", "_")
	Image.merge("RGB", canales).save(os.path.join(dir_tex, nombre + ".png"))
	r["ajuste"] = {"clase": clase, "media_pack": [round(x) for x in media], "ganancia": [round(g, 2) for g in ganancia], "albedo_original": r["albedo"]}
	r["albedo"] = nombre
	r["tinte"] = [1, 1, 1]


def receta(clave: str, m: dict, informe: dict, destino: str) -> dict:
	tx = m.get("texturas", {})
	ve = m.get("vectores", {})
	sw = m.get("interruptores", {})
	es = m.get("escalares", {})
	dir_tex = os.path.join(destino, "texturas")
	r = {"padre": m.get("padre"), "albedo": _param(tx, P_COLOR), "normal": _param(tx, P_NORMAL), "emision": "", "tinte": [1, 1, 1],
		"recorte": False, "dos_caras": bool(m.get("dos_caras")), "rugosidad": None, "oclusion": None, "metal": None, "nota": ""}
	for t in list(r):
		if t in ("albedo", "normal") and r[t] and not os.path.exists(os.path.join(dir_tex, r[t] + ".png")):
			r["nota"] += "falta la textura %s; " % r[t].split("__")[-1]
			r[t] = ""
	# empaquetada: el parámetro que no es color, normal, emisión ni opacidad y cuyo nombre de textura lleva siglas
	for p, t in tx.items():
		if not t or t in (r["albedo"], r["normal"]) or not os.path.exists(os.path.join(dir_tex, t + ".png")):
			continue
		if p.strip().lower() in P_EMISION + P_OPACIDAD or any(x in p.lower() for x in P_FUERA):
			continue
		for que, canal in _empaquetado(t).items():
			if que == "opacidad":
				r["_opacidad"] = [t, canal]
			elif r.get(que) is None:
				r[que] = [t, canal]
	# emisión: solo si el maestro la tiene encendida (el pack Fantasy la apaga con un interruptor o con la intensidad a 0)
	em = _param(tx, P_EMISION)
	encendida = any(v for k, v in sw.items() if "emissive" in k.lower()) or float(es.get("EmInt", 0.0)) > 0.0
	if em and encendida and os.path.exists(os.path.join(dir_tex, em + ".png")):
		r["emision"] = em
	# tinte: solo si su interruptor está encendido (o no hay interruptor y el maestro tiene un color de tinte explícito)
	for nombre in ("Color Tint", "Base color", "Tint"):
		if nombre in ve:
			inter = [v for k, v in sw.items() if "tint" in k.lower()]
			if not inter or any(inter):
				r["tinte"] = [round(float(x), 4) for x in ve[nombre][:3]]
	# recorte (hojas, hierba): material «masked» con una opacidad de verdad, en el alfa del color o en otra textura
	if "MASKED" in str(m.get("modo_mezcla", "")) and r["albedo"]:
		ruta_color = os.path.join(dir_tex, r["albedo"] + ".png")
		op = r.pop("_opacidad", None) or ([_param(tx, P_OPACIDAD), "r"] if _param(tx, P_OPACIDAD) else None)
		if _con_alfa(ruta_color):
			r["recorte"] = True
		elif op and os.path.exists(os.path.join(dir_tex, op[0] + ".png")):
			# Godot no tiene «textura de opacidad» aparte: se mete en el alfa de una copia del color
			color = Image.open(ruta_color).convert("RGB")
			mascara = Image.open(os.path.join(dir_tex, op[0] + ".png"))
			canal = mascara.convert("RGBA").getchannel(op[1].upper()) if mascara.mode in ("RGBA", "RGB") else mascara.convert("L")
			if canal.getextrema()[0] < 128:
				if canal.size != color.size:
					canal = canal.resize(color.size, Image.LANCZOS)
				nombre = "rec__" + clave.replace("/", "_")
				color.putalpha(canal)
				color.save(os.path.join(dir_tex, nombre + ".png"))
				r["albedo"] = nombre
				r["recorte"] = True
	r.pop("_opacidad", None)
	_acercar_al_proyecto(clave, r, dir_tex)
	if "Impostor" in clave:
		r["nota"] += "impostor (cartel del árbol para lejos): no se usa; "
	return r


def main() -> None:
	if len(sys.argv) < 2 or (len(sys.argv) < 3 and sys.argv[1] not in CONOCIDOS):
		print(__doc__)
		sys.exit(1)
	pack = sys.argv[1]
	origen = sys.argv[2] if len(sys.argv) > 2 else CONOCIDOS[pack]
	destino = os.path.join("arte", pack)
	for d in ("mallas", "texturas"):
		os.makedirs(os.path.join(destino, d), exist_ok=True)
	with open(os.path.join(origen, "informe.json"), encoding="utf-8") as f:
		informe = json.load(f)
	nm = 0
	for f in sorted(os.listdir(os.path.join(origen, "mallas"))):
		dst = os.path.join(destino, "mallas", f)
		if f.endswith(".fbx") and not os.path.exists(dst):
			shutil.copyfile(os.path.join(origen, "mallas", f), dst)
			nm += 1
	normales = {n for n, d in informe["texturas"].items() if len(d) > 2 and "NORMALMAP" in str(d[2]).upper()}
	for m in informe["materiales"].values():
		for param, tex in m["texturas"].items():
			if tex and "normal" in param.lower():
				normales.add(tex)
	nt = 0
	fallos = []
	for f in sorted(os.listdir(os.path.join(origen, "texturas"))):
		nombre = os.path.splitext(f)[0]
		dst = os.path.join(destino, "texturas", nombre + ".png")
		if os.path.exists(dst):
			continue
		try:
			im = Image.open(os.path.join(origen, "texturas", f))
			im.load()
		except Exception as e:  # texturas HDR o de 16 bits que PIL no abre
			fallos.append("%s (%s)" % (f, e))
			continue
		im = im.convert("RGBA" if im.mode in ("RGBA", "LA", "P") else "RGB")
		if max(im.size) > LADO_MAX:
			k = LADO_MAX / max(im.size)
			im = im.resize((max(1, round(im.size[0] * k)), max(1, round(im.size[1] * k))), Image.LANCZOS)
		if nombre in normales:
			r, g, b = im.split()[:3]
			im = Image.merge("RGB", (r, g.point(lambda v: 255 - v), b))
		im.save(dst)
		nt += 1
	shutil.copyfile(os.path.join(origen, "informe.json"), os.path.join(destino, "informe.json"))
	recetas = {k: receta(k, m, informe, destino) for k, m in informe["materiales"].items()}
	with open(os.path.join(destino, "recetas.json"), "w", encoding="utf-8") as f:
		json.dump(recetas, f, indent=1, ensure_ascii=False)
	print("recetas: %d (con recorte %d, sin color %d)" % (len(recetas), sum(1 for r in recetas.values() if r["recorte"]),
		sum(1 for r in recetas.values() if not r["albedo"])))
	print("%s: nuevas mallas %d, texturas %d (normales %d) · %s" % (pack, nm, nt, len(normales), informe.get("packs")))
	for x in fallos:
		print("  NO CONVERTIDA:", x)


if __name__ == "__main__":
	main()
