extends Node
## ÁRBOLES POR DISTANCIA (17/12/2026, Pablo: «lo que tengamos cerca, calidad normal; lo lejos, mucho más inferior»).
## De serie en todos los bosques (Pablo, 17/12: «vamos por ahí» y «que de base los niveles de bosque se implementen así»), en modo Rápido:
##   · prueba_test2.gd lo monta en los niveles de estilo bosque (sin cueva ni ruinas); export `arboles_por_distancia` para apagarlo.
##   · piloto_arte_gen.gd (hereda de prueba_test2) solo le pone `comparar`.
## Con `comparar` (export `arboles_comparar` del piloto): rótulo y tecla L, Original → Equilibrado → Rápido.
##   · Trocea los lotes de árboles en trozos de TROZO × TROZO casillas, para que la distancia se mida trozo a trozo. Las copias van junto
##     al lote original (mismo padre: si el padre se esconde, ellas también). Solo se trocean los lotes VISIBLES al montarse: el piloto
##     esconde uno a uno los lotes del decorado base, y sus copias no deben aparecer.
##   · Cada trozo va dos veces: CERCA (la malla tal cual, con su sombra) hasta `radio` u de la cámara, y LEJOS (la misma malla
##     con un LOD más basto) desde ahí. Godot cambia de uno a otro solo (rango de visibilidad), también en las sombras.
##       Equilibrado: lejos con LOD 0,5 y con sombra.  Rápido: lejos con LOD 0,12 y sin sombra.
##     En los bosques normales la sombra de los árboles la da una copia reducida que solo proyecta sombra (`lote_…_sombra`, ver
##     `sombra_reducida` en prueba_test2.gd); el árbol visible ya va sin sombra. En Rápido, la copia lejana de esa sombra se esconde.
##     Los bosques con la arboleda de la Fraga (arboleda_fraga.gd) suben `radio` y usan siempre la copia de cerca: allí el salto se veía (31/12).
##   · Con el piloto (hay `_sol_tarde`), el sol de siempre solo sombrea el agua: deja de calcular sombras más allá de SOMBRA_AGUA u.
##     En los bosques normales `_sol` es el único sol y no se toca.
##   · No se tocan las copas que se rebajan en partida cerca de los arcos de ruina (`_arboles_vista` de prueba_test2): las copias no se enterarían.
## Para medir: ARBOLES_DISTANCIA=0 (original) o el radio en u; ARBOLES_MODO=1|2. Medidores: herramientas/medir_arboles_distancia_bosques.gd
## y herramientas/cabana_kit/medir_arboles_distancia.gd.

const TROZO := 3                  ## casillas por lado de cada trozo
const SOMBRA_AGUA := 15.0         ## u de sombra del sol del agua (solo con piloto)
## Árboles por el nombre de la malla: Meshy (arbol_*), piloto V7 (roble_*/olmo_*, copa y tronco; sin LOD: en ellos solo cuenta la sombra),
## pinos y sauces de la maqueta y los del pack (SM_…). `Fir` va con número para no coger SM_Fire….
const PREFIJOS_ARBOL := ["arbol_", "roble_", "olmo_", "pino_", "sauce_"]
const PATRON_PACK := "^SM_(BigTree|Tree|Oak|Elm|Kapokier|Osmanthus|Birch|Pine|Fir\\d|Spruce)"
## Lotes de la maqueta por el nombre del nodo (`lote_<id>_x_z`, y `…_sombra` para la copia reducida que da la sombra, cuya malla no tiene nombre).
const PATRON_LOTE := "^lote_(pino|sauce|arbol_|roble_|olmo_)"
const MODOS := [
	{"nombre": "Original", "lod": 1.0, "sombra": true},
	{"nombre": "Equilibrado", "lod": 0.5, "sombra": true},
	{"nombre": "Rápido", "lod": 0.12, "sombra": false},
]

@export var radio := 18.0         ## u desde la cámara: más cerca, calidad normal
@export var comparar := false     ## rótulo y tecla L para cambiar de modo
const MODO_DE_SERIE := 2          ## Rápido
var modo := 0
var activo := false               ## modo > 0
var listo := false
var originales: Array[MultiMeshInstance3D] = []
var cerca: Array[MultiMeshInstance3D] = []
var lejos: Array[MultiMeshInstance3D] = []
var sombra_original := {}
var dist_agua := 0.0
var cartel := Label.new()
var _re_pack := RegEx.create_from_string(PATRON_PACK)
var _re_lote := RegEx.create_from_string(PATRON_LOTE)
@onready var lugar = get_parent()

func _ready() -> void:
	# Esperar a que el nivel (y el piloto, si lo hay) termine de montar y agrupar su decorado.
	for i in 600:
		await get_tree().process_frame
		if not lugar.is_node_ready():
			continue
		var v4 = lugar.get("_v4")
		if v4 == null or (v4 as Node).get_children().any(func(n): return n is MultiMeshInstance3D):
			break
	await get_tree().process_frame
	await get_tree().process_frame
	_trocear()
	if comparar:
		_montar_cartel()
	else:
		cartel.free()
		cartel = null
	listo = true
	var pedido := OS.get_environment("ARBOLES_DISTANCIA")
	if pedido.is_valid_float() and float(pedido) > 0.0:
		radio = float(pedido)
	var m := OS.get_environment("ARBOLES_MODO")
	poner(0 if pedido == "0" else (int(m) if m in ["1", "2"] else MODO_DE_SERIE))

func _montar_cartel() -> void:
	var capa := CanvasLayer.new()
	capa.layer = 91
	add_child(capa)
	capa.add_child(cartel)
	cartel.position = Vector2(24, 140)
	cartel.add_theme_font_size_override("font_size", 17)
	var fondo := StyleBoxFlat.new()
	fondo.bg_color = Color(.035, .09, .10, .9)
	fondo.set_corner_radius_all(8)
	fondo.content_margin_left = 10
	fondo.content_margin_right = 10
	fondo.content_margin_top = 4
	fondo.content_margin_bottom = 4
	cartel.add_theme_stylebox_override("normal", fondo)

func _es_arbol(mmi: MultiMeshInstance3D) -> bool:
	if mmi.multimesh == null or mmi.multimesh.mesh == null or mmi.multimesh.instance_count == 0:
		return false
	if _re_lote.search(String(mmi.name)) != null:
		return true
	var nombre := mmi.multimesh.mesh.resource_name
	return PREFIJOS_ARBOL.any(func(p): return nombre.begins_with(p)) or _re_pack.search(nombre) != null

## Sin ventana (--headless) el servidor de render no guarda las posiciones de los MultiMesh: todo cae en un trozo por lote.
## No importa (allí no se dibuja nada), pero el número de trozos de las pruebas sin ventana no vale como medida.
func _trocear() -> void:
	var lado: float = TROZO * Terreno3D.casilla
	var arboles := 0
	var en_vista := {}           # MultiMesh que prueba_test2 cambia en partida (copas junto a los arcos de ruina)
	var vista = lugar.get("_arboles_vista")
	if vista is Array:
		for entrada in vista:
			en_vista[entrada["malla"]] = true
	var lista_mmi: Array = []
	for n in lugar.find_children("*", "MultiMeshInstance3D", true, false):
		var mmi := n as MultiMeshInstance3D
		if mmi.is_visible_in_tree() and not en_vista.has(mmi.multimesh) and _es_arbol(mmi):
			lista_mmi.append(mmi)
	for mmi in lista_mmi:
		originales.append(mmi)
		var trozos := {}
		for i in mmi.multimesh.instance_count:
			var t: Transform3D = mmi.global_transform * mmi.multimesh.get_instance_transform(i)
			var clave := Vector2i(floori(t.origin.x / lado), floori(t.origin.z / lado))
			if not trozos.has(clave):
				trozos[clave] = []
			trozos[clave].append(t)
			arboles += 1
		var inversa: Transform3D = mmi.get_parent().global_transform.affine_inverse() if mmi.get_parent() is Node3D else Transform3D.IDENTITY
		for clave in trozos:
			var lista: Array = trozos[clave]
			var mm := MultiMesh.new()
			mm.transform_format = MultiMesh.TRANSFORM_3D
			mm.mesh = mmi.multimesh.mesh
			mm.instance_count = lista.size()
			for i in lista.size():
				mm.set_instance_transform(i, inversa * lista[i])
			# Las dos copias, sin margen de visibilidad: con él (1,5 u hasta el 31/12), un trozo que al cargar o tras un teletransporte quedaba entre
			# 16,5 y 19,5 u no se dibujaba ni de cerca ni de lejos, y aparecía de la nada al acercarse.
			var a := _copia(mmi, mm, "cerca")
			cerca.append(a)
			var b := _copia(mmi, mm, "lejos")
			sombra_original[b] = mmi.cast_shadow
			lejos.append(b)
	print("ÁRBOLES POR DISTANCIA: %d árboles de %d lotes en %d trozos" % [arboles, originales.size(), cerca.size()])

func _copia(origen: MultiMeshInstance3D, mm: MultiMesh, tipo: String) -> MultiMeshInstance3D:
	var n := MultiMeshInstance3D.new()
	n.name = "%s_%s" % [origen.name, tipo]
	n.multimesh = mm
	n.cast_shadow = origen.cast_shadow
	n.layers = origen.layers
	n.material_override = origen.material_override
	n.visible = false
	n.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
	origen.get_parent().add_child(n)
	return n

func poner(nuevo: int) -> void:
	modo = nuevo
	activo = modo > 0
	var cfg: Dictionary = MODOS[modo]
	for n in originales:
		n.visible = not activo
	for n in cerca:
		n.visible = activo
		n.visibility_range_end = radio
	for n in lejos:
		n.visibility_range_begin = radio
		n.lod_bias = cfg["lod"]
		var solo_sombra: bool = sombra_original[n] == GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
		if cfg["sombra"]:
			n.cast_shadow = sombra_original[n]
			n.visible = activo
		elif solo_sombra:
			# Una copia que solo da sombra, sin sombra, se vería: se esconde entera.
			n.cast_shadow = sombra_original[n]
			n.visible = false
		else:
			n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			n.visible = activo
	var sol: DirectionalLight3D = lugar.get("_sol")
	if sol and lugar.get("_sol_tarde") != null:
		if dist_agua == 0.0:
			dist_agua = sol.directional_shadow_max_distance
		sol.directional_shadow_max_distance = SOMBRA_AGUA if activo else dist_agua
	var detalle := ""
	if activo:
		detalle = ": calidad normal a menos de %d u; lejos, LOD %s%s" % [int(radio), str(cfg["lod"]), "" if cfg["sombra"] else " y sin sombra"]
	if cartel:
		cartel.text = "Árboles %s%s   ·   L cambiar" % [cfg["nombre"], detalle]

func _input(e: InputEvent) -> void:
	if comparar and listo and e is InputEventKey and e.pressed and not e.echo and not e.ctrl_pressed and not e.alt_pressed and e.keycode == KEY_L:
		poner((modo + 1) % MODOS.size())
		get_viewport().set_input_as_handled()
