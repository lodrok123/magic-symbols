class_name Atuendos
extends RefCounted

## ATUENDOS (12/11, encargo de Pablo: «un sistema de equipamiento del personaje donde podrás ponerte cada uno de los 3 vestidos»). Un atuendo es un objeto de
## `nucleo/datos/objetos.tsv` con `uso = atuendo` y, en `efecto`, `prendas=<ids separados por comas>` (prendas de `arte/modelos/ropa.json`, cada una con su
## ranura) y opcionalmente `inicial` (se tiene desde el principio sin ocupar hueco de la mochila: el atuendo de viaje verde). Los demás se consiguen como
## objetos normales (la librera vende el uniforme de Monte Sumicio y el atuendo del lobo, `tiendas.tsv`): está en la mochila = se tiene.
## Ponerse uno = quitar TODA la ropa puesta y poner sus prendas (`Pj3D.poner_ropa`); la partida guarda lo puesto como siempre (`ropa_puesta`). La pestaña
## «Vestuario» del menú (`MenuPestanas`) los enseña (icono `arte/iconos/<id>.png`, prendas, si lo tienes y si lo llevas) y lo pone con Enter; Enter sobre
## el objeto en Inventario hace lo mismo. Aquí solo las reglas; sin escena.

# El efecto se deduce de las prendas reales, también al cargar partida.
const PASIVAS := {
	"atuendo_verde": {"nombre":"Paso ligero", "cambio":15, "icono":0, "texto":"Atraes el botín desde un %d %% más lejos."},
	"atuendo_aventurera": {"nombre":"Pulso del bosque", "cambio":15, "icono":1, "texto":"Recuperas el aguante del brazal un %d %% más rápido."},
	"atuendo_teja": {"nombre":"Manos diestras", "cambio":-20, "icono":2, "texto":"Tardas un %d %% menos en beber pociones."},
	"atuendo_sumicio": {"nombre":"Afinidad arcana", "cambio":15, "icono":3, "texto":"Las reacciones que dan tinta otorgan un %d %% más."},
	"atuendo_lobo": {"nombre":"Instinto salvaje", "cambio":-10, "icono":4, "texto":"La voltereta tarda un %d %% menos en recargarse."}
}

static func factor(actual: String, requerido: String) -> float:
	if actual != requerido or not PASIVAS.has(actual):
		return 1.0
	return 1.0 + float(PASIVAS[actual].cambio)/100.0

static func beneficio(id: String) -> String:
	if not PASIVAS.has(id):
		return ""
	return String(PASIVAS[id].texto) % absi(int(PASIVAS[id].cambio))


const USO: String = "atuendo"
const CUERPO_BASE: String = "jugadora_base"      ## el cuerpo para el que están hechas las prendas de `prendas=` (las de otro cuerpo van en `prendas_<cuerpo>=`)


## Los ids de los atuendos, en el orden de la tabla.
static func ids() -> Array:
	var r: Array = []
	for id in Objetos.DATOS:
		if String((Objetos.DATOS[id] as Dictionary).get("uso", "")) == USO:
			r.append(String(id))
	return r


static func es_atuendo(id: String) -> bool:
	return String((Objetos.DATOS.get(id, {}) as Dictionary).get("uso", "")) == USO


## Las prendas (ids de ropa.json) del atuendo; [] si no es un atuendo.
## 3/12 (jugadora nueva): cada prenda está encajada para UN cuerpo. Con `cuerpo` (el id del personaje), si no es jugadora_base se usan las de
## `prendas_<cuerpo>=` del efecto del atuendo; si no las trae, [] (ese atuendo todavía no existe para ese cuerpo).
static func prendas(id: String, cuerpo: String = "") -> Array:
	var r: Array = []
	var clave: String = "prendas" if cuerpo == "" or cuerpo == CUERPO_BASE else "prendas_" + cuerpo
	for p in String(Objetos.efecto(id).get(clave, "")).split(","):
		var s: String = p.strip_edges()
		if s != "":
			r.append(s)
	return r


## ¿Se tiene desde el principio (sin objeto en la mochila)?
static func inicial(id: String) -> bool:
	return Objetos.efecto(id).has("inicial")


## ¿Se tiene (es inicial o está en la mochila)?
static func tiene(id: String, e: Estado = null) -> bool:
	if not es_atuendo(id):
		return false
	if inicial(id):
		return true
	return (e if e != null else Estado.i()).cuenta(id) > 0


## El atuendo que lleva puesto `pj` (todas sus prendas puestas); "" si lleva otra cosa o nada.
static func puesto(pj: Node) -> String:
	if pj == null:
		return ""
	var puestas: Array = pj.call("ropa_puesta")
	for id in ids():
		var ps: Array = prendas(String(id), cuerpo_de(pj))
		if ps.is_empty():
			continue
		var todas: bool = true
		for p in ps:
			if not puestas.has(p):
				todas = false
				break
		if todas:
			return String(id)
	return ""


## Se pone el atuendo `id` en `pj` (Pj3D): quita lo puesto y pone sus prendas. false si no se tiene o alguna prenda no carga.
static func poner(pj: Node, id: String, e: Estado = null) -> bool:
	if pj == null or not tiene(id, e):
		return false
	var suyas: Array = prendas(id, cuerpo_de(pj))
	if suyas.is_empty():
		return false      # 3/12: este atuendo no existe para su cuerpo: no se le quita lo que lleva
	for p in (pj.call("ropa_puesta") as Array).duplicate():
		pj.call("quitar_ropa", String(p))
	var bien: bool = true
	for p in suyas:
		bien = bool(pj.call("poner_ropa", String(p))) and bien
	if bien:
		(e if e != null else Estado.i()).registrar_uso(id)
	return bien


## El cuerpo de `pj` para elegir prendas: su id de personaje ("" si no lo dice).
static func cuerpo_de(pj: Node) -> String:
	return String(pj.get("id")) if pj != null and pj.get("id") != null else ""


## El Pj3D de la jugadora en el árbol (por el lanzador, como hace Partida); null si no hay.
static func pj_de(arbol: SceneTree) -> Node:
	if arbol == null:
		return null
	var lanz: Node = arbol.get_first_node_in_group("spellcaster")
	if lanz == null:
		return null
	var jug: Variant = lanz.get("jugador")
	if jug == null or not (jug is Object):
		return null
	return (jug as Object).get("pj") as Node


## Dónde se consigue (para la ficha): el nombre de la tienda que lo vende, o "".
static func vendedor(id: String) -> String:
	for t in BD.tiendas():
		for fila in BD.tienda(String(t)):
			if String((fila as Dictionary).get("objeto", "")) == id:
				return String(t)
	return ""
