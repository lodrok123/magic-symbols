extends Node
## ÁRBOLES POR DISTANCIA (17/12/2026, Pablo: «lo que tengamos cerca, calidad normal; lo lejos, mucho más inferior»).
## Lo monta piloto_arte_gen.gd en todos los bosques con piloto, en modo Rápido (Pablo, 17/12: «vamos por ahí»).
## Con `comparar` (laboratorios/CabanaArbolesDistancia.tscn): rótulo y tecla L, Original → Equilibrado → Rápido.
##   · Trocea los lotes de árboles (6 × 6 casillas) en trozos de TROZO × TROZO casillas, para que la distancia se mida trozo a trozo.
##   · Cada trozo va dos veces: CERCA (la malla tal cual, con sombra) hasta `radio` u de la cámara, y LEJOS (la misma malla
##     con un LOD más basto) desde ahí. Godot cambia de uno a otro solo (rango de visibilidad), también en las sombras.
##       Equilibrado: lejos con LOD 0,5 y con sombra.  Rápido: lejos con LOD 0,12 y sin sombra.
##     Con 0,12 y sin sombra, el fondo del bosque pierde los grupos de hojas y los huecos oscuros entre copas (se ve en la vista de conjunto).
##   · El sol de siempre, que solo sombrea el agua, deja de calcular sombras más allá de SOMBRA_AGUA u.
## Para medir: ARBOLES_DISTANCIA=0 (original) o el radio en u; ARBOLES_MODO=1|2. Medidor: herramientas/cabana_kit/medir_arboles_distancia.gd

const TROZO := 3                  ## casillas por lado de cada trozo
const MARGEN := 1.5               ## u de holgura para que un trozo justo en el borde no parpadee
const SOMBRA_AGUA := 15.0         ## u de sombra del sol del agua
## Árboles de Meshy (arbol_*), del pack (SM_*) y los propios del piloto V7 (roble_*/olmo_*, copa y tronco). Los V7 no traen LOD: en ellos solo cuenta la sombra.
const NOMBRES_ARBOL := ["arbol_", "Tree", "Oak", "Elm", "Kapokier", "Osmanthus", "Birch", "roble_", "olmo_"]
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
@onready var lugar = get_parent()

func _ready() -> void:
	for i in 600:
		await get_tree().process_frame
		if lugar.get("_v4") != null and lugar._v4.get_children().any(func(n): return n is MultiMeshInstance3D):
			break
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
	if mmi.multimesh == null or mmi.multimesh.mesh == null:
		return false
	var nombre := mmi.multimesh.mesh.resource_name
	return NOMBRES_ARBOL.any(func(t): return nombre.contains(t))

## Sin ventana (--headless) el servidor de render no guarda las posiciones de los MultiMesh: todo cae en un trozo por lote.
## No importa (allí no se dibuja nada), pero el número de trozos de las pruebas sin ventana no vale como medida.
func _trocear() -> void:
	var lado: float = TROZO * Terreno3D.casilla
	var arboles := 0
	for hijo in lugar._v4.get_children():
		if not (hijo is MultiMeshInstance3D) or not _es_arbol(hijo):
			continue
		var mmi := hijo as MultiMeshInstance3D
		originales.append(mmi)
		var trozos := {}
		for i in mmi.multimesh.instance_count:
			var t := mmi.global_transform * mmi.multimesh.get_instance_transform(i)
			var clave := Vector2i(floori(t.origin.x / lado), floori(t.origin.z / lado))
			if not trozos.has(clave):
				trozos[clave] = []
			trozos[clave].append(t)
			arboles += 1
		for clave in trozos:
			var lista: Array = trozos[clave]
			var mm := MultiMesh.new()
			mm.transform_format = MultiMesh.TRANSFORM_3D
			mm.mesh = mmi.multimesh.mesh
			mm.instance_count = lista.size()
			for i in lista.size():
				mm.set_instance_transform(i, lista[i])
			var a := _copia(mmi, mm, "cerca")
			a.visibility_range_end_margin = MARGEN
			cerca.append(a)
			var b := _copia(mmi, mm, "lejos")
			b.visibility_range_begin_margin = MARGEN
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
	lugar._v4.add_child(n)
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
		n.visible = activo
		n.visibility_range_begin = radio
		n.lod_bias = cfg["lod"]
		n.cast_shadow = sombra_original[n] if cfg["sombra"] else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var sol: DirectionalLight3D = lugar.get("_sol")
	if sol:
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
