class_name JarronCargado
extends RefCounted

## JARRONES CARGADOS (6/12/2026): un `Rompible3D` con `contenido=<resina|agua|baba|humo>` guarda algo dentro y lo suelta, UNA vez, en el punto donde se rompe y por la causa que sea:
##   · lanzado por la jugadora (`CargarObjeto3D`, al caer o chocar)                              → causa «lanzado»
##   · golpeado donde está (un hechizo, un empujón, una explosión, otro jarrón que revienta al lado) → causa «golpe»
##   · se le cae de los brazos porque la golpean (o muere con él encima): estalla a sus pies          → causa «en_brazos» (el riesgo de cargarlo)
## Un jarrón que nace roto (su flag ya estaba puesta) no hace nada. Sin `contenido`, el jarrón es el de siempre, byte a byte.
##
## QUÉ HACE CADA CONTENIDO (reutiliza lo que ya existe, no inventa reglas):
##   resina → el mismo efecto que el lanzable `bomba_resina` (`Lanzables.aplicar`: prende la casilla y hace su daño)
##   baba   → el de `tarro_baba` (la casilla y sus cuatro vecinas, pegajosas)
##   humo   → el de `bomba_humo` (los enemigos cerca pierden de vista a la jugadora)
##   agua   → el derrame SIN daño de la tinaja frágil (`tinaja_fragil_3d.gd`: sus funciones estáticas), centrado en la casilla donde rompe; rompe la costra de brasa, ablanda el barro…
## Sin los consumibles gastados: es un efecto del escenario, no sale de la bolsa.

const Tinaja = preload("res://objetos/tinaja_fragil_3d.gd")

## Interruptor de todo lo de los jarrones cargados. Apagado, un jarrón con `contenido` se rompe como uno vacío (sin efecto ni marca).
static var ACTIVO: bool = true

## Una fila por contenido: `nombre` = cómo se dice en la pista («Coger (resina)») · `color` = el de la marca del jarrón y del rótulo · `objeto` = el consumible lanzable cuyo efecto copia (en el agua no hay: es el derrame).
## Los colores salen del color de cada objeto en `objetos.tsv` (resina #D9772B, humo #9A9A94, baba #7FBF4F) y del agua del mundo.
static var CONTENIDOS: Dictionary = {
	"resina": {"nombre": "resina", "color": Color(0.851, 0.467, 0.169), "objeto": "bomba_resina"},
	"agua": {"nombre": "agua", "color": Color(0.30, 0.78, 0.95), "objeto": ""},
	"baba": {"nombre": "baba", "color": Color(0.498, 0.749, 0.310), "objeto": "tarro_baba"},
	"humo": {"nombre": "humo", "color": Color(0.604, 0.604, 0.580), "objeto": "bomba_humo"},
}

# La marca visible (PROVISIONAL, hasta que haya un modelo de jarrón tapado): un aro y un tapón de primitivas, del color del contenido, encima de la boca. No toca el modelo (nada se estira).
static var MARCA_ALTO_K: float = 0.96        ## altura del aro sobre la base, como fracción del alto del jarrón (`Rompible3D._alto`)
static var MARCA_RADIO_ARO: float = 0.27     ## u: radio medio del aro (la boca del jarrón mide ~0,3)
static var MARCA_GROSOR_ARO: float = 0.045   ## u: grosor del aro
static var MARCA_RADIO_TAPON: float = 0.11   ## u: radio del tapón (esfera de color encima de la boca)


static func valido(contenido: String) -> bool:
	return CONTENIDOS.has(contenido)


## Cómo se dice el contenido en la pista de proximidad («resina»); "" si no es un contenido.
static func nombre_de(contenido: String) -> String:
	return String((CONTENIDOS[contenido] as Dictionary).get("nombre", "")) if CONTENIDOS.has(contenido) else ""


## Cuelga del jarrón `raiz` la marca del color de `contenido` (aro + tapón de primitivas, sin tocar el modelo). Devuelve el nodo.
static func poner_marca(raiz: Node3D, contenido: String, alto: float) -> Node3D:
	var color: Color = (CONTENIDOS[contenido] as Dictionary)["color"]
	var marca := Node3D.new()
	marca.name = "marca_contenido"
	marca.position = Vector3(0.0, alto * MARCA_ALTO_K, 0.0)
	var mat: Material
	if contenido == "resina":
		mat = Sustancias.resina()      # 8/12 (Pablo): la resina usa el shader común de sustancia
	else:
		var sm := StandardMaterial3D.new()
		sm.albedo_color = color
		sm.roughness = 0.5
		sm.emission_enabled = true
		sm.emission = color
		sm.emission_energy_multiplier = 0.6
		mat = sm
	var aro := MeshInstance3D.new()
	var toro := TorusMesh.new()
	toro.inner_radius = MARCA_RADIO_ARO - MARCA_GROSOR_ARO
	toro.outer_radius = MARCA_RADIO_ARO + MARCA_GROSOR_ARO
	aro.mesh = toro
	aro.material_override = mat
	aro.name = "aro"
	marca.add_child(aro)
	var tapon := MeshInstance3D.new()
	var esfera := SphereMesh.new()
	esfera.radius = MARCA_RADIO_TAPON
	esfera.height = MARCA_RADIO_TAPON * 2.0
	tapon.mesh = esfera
	tapon.material_override = mat
	tapon.position = Vector3(0.0, MARCA_RADIO_TAPON * 0.6, 0.0)
	tapon.name = "tapon"
	marca.add_child(tapon)
	if contenido == "resina":
		# 8/12 (Pablo, 2.ª pasada): la resina rebosa un poco: una masa viscosa pegada al borde que escurre por fuera (cuelga del aro, hijo 0 de la marca)
		var desborde := ResinaColgante.new()
		desborde.montar(0.24, 0.0, 0.0, false, false, 0.5)
		desborde.position = Vector3(MARCA_RADIO_ARO + 0.01, 0.0, 0.0)
		desborde.name = "desborde"
		aro.add_child(desborde)
	raiz.add_child(marca)
	return marca


## Suelta el contenido en `punto` (suelo). Devuelve {contenido, causa, efecto, enemigos, ...} y apunta el evento «jarron_cargado» en el diario.
## `arbol`: el árbol de la escena · `jugador`: la jugadora (para el humo y la resina) · `causa`: «lanzado», «golpe» o «en_brazos».
static func romper_en(arbol: SceneTree, contenido: String, punto: Vector3, jugador: Node3D, causa: String) -> Dictionary:
	var res: Dictionary = {"contenido": contenido, "causa": causa, "efecto": "", "enemigos": 0}
	if arbol == null or not CONTENIDOS.has(contenido):
		return res
	var fila: Dictionary = CONTENIDOS[contenido]
	if contenido == "agua":
		var d: Dictionary = derramar(arbol, punto)
		res["efecto"] = "derrame"
		res["enemigos"] = int(d["enemigos"])
		res["celdas"] = int(d["celdas"])
		res["alcanzados"] = int(d["alcanzados"])
	else:
		var lanz: Node = arbol.get_first_node_in_group("spellcaster")
		var r: Dictionary = Lanzables.aplicar(arbol, lanz, jugador, String(fila["objeto"]), punto)
		res["efecto"] = String(r.get("efecto", ""))
		res["enemigos"] = int(r.get("enemigos", 0))
		res["objetos"] = int(r.get("objetos", 0))
		res["casillas"] = int(r.get("casillas", 0))
	PlayLog.event("jarron_cargado", {"contenido": contenido, "causa": causa, "enemigos": res["enemigos"]})
	return res


## El derrame sin daño de la tinaja frágil (mismas funciones y mismos contratos que `TinajaFragil3D.romper`), centrado en la casilla de `punto`.
## Devuelve {celdas, alcanzados (receptores que recibieron el agua), enemigos (de ellos, los de `combate3d`)}.
static func derramar(arbol: SceneTree, punto: Vector3) -> Dictionary:
	var centro: Vector2i = Terreno3D.celda_de(punto)
	var alcanzadas: Array = Tinaja.celdas_del_derrame(centro)
	for c in alcanzadas:
		var p: Vector3 = Terreno3D.centro_de(c, Terreno3D.y_pies(c))
		Mundo3D.aplicar_accion(AccionElemental.nueva("agua", p, 0.0, Tinaja.VOLUMEN / maxf(1, alcanzadas.size())))
	var vistos: Dictionary = {}
	var agua: Hechizo = Tinaja.agua_sin_dano()
	var enemigos: int = 0
	var recibieron: int = 0
	for grupo in ["combate3d", "reactivo3d", "barriles_polvora"]:
		for n in arbol.get_nodes_in_group(grupo):
			if not (n is Node3D) or vistos.has(n) or not n.has_method("on_spell_hit"):
				continue
			vistos[n] = true
			if not alcanzadas.has(Terreno3D.celda_de(n.global_position)) or absf(n.global_position.y - punto.y) > Terreno3D.ALTO_NIVEL * 0.5:
				continue
			# Cada receptor conserva su regla (barro se ablanda, brasa se rompe, madera mojada no prende, un limo de agua absorbe el agua).
			n.on_spell_hit(Tinaja.AGUA, n.global_position - punto, agua)
			recibieron += 1
			if grupo == "combate3d":
				enemigos += 1
	return {"celdas": alcanzadas.size(), "alcanzados": recibieron, "enemigos": enemigos}
