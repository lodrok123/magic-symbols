extends Node
## PRUEBA DE LUZ Y COHERENCIA VISUAL DE LA CUEVA DE TERRA FINA (3/12/2026).
## Pablo: «haz una escena de prueba para cueva terrafina; quiero probar conceptos como la iluminación y la coherencia visual de todo. Haz el
## primer filtro tú: analiza todo lo que hay y procura utilizar todos los assets posibles de esta temática siempre que tengan lógica visual».
##
## QUÉ ES. El mismo mapa de Cueva_Terrafina (copiado, el nivel de verdad NO se toca) vestido con los assets de cueva que pasaron el filtro
## (ver docs/CUEVA_TERRAFINA_LUZ_2026-12-03.md) y con varias LUCES de prueba que se cambian en caliente. Es un nodo de reglas colgado de la
## maqueta (como TerraFina3D): no cambia prueba_test2.gd.
##
## TECLAS (con la partida en marcha):
##   Alt+1 … Alt+7   luz de prueba (ver LUCES)            Alt+0   la siguiente
##   Ctrl+1 … Ctrl+7 ir a cada sala (ver SITIOS)            K       quita / pone todo el decorado (lo de siempre de la maqueta)
##   F3              panel de luz del mapa (para afinar a mano; al cambiar de luz con Alt se pisa lo que hayas tocado)
##
## PABLO: las luces se afinan AQUÍ, en LUCES (una fila por luz). Campos:
##   sol_*, ambiente_*     lo mismo que una fila de LuzZona3D.ZONAS (color, energía, inclinación y giro del sol; ambiente de dos colores)
##   puntuales            multiplica la energía de TODAS las luces de las piezas (braseros, faroles, cristales, setas): 1 = como vienen
##   exposicion           exposición del tonemap (1 = la del juego)
##   glow                 multiplica el brillo del bloom (1 = el del juego)
##   techo                true = techo de sombra con boquetes (los «; boquete» del mapa): el sol solo entra a chorros por ellos, con bruma
##   portatil             true = la luz que lleva la jugadora (LuzPortatilCueva), con el resto de la cueva a oscuras (como el nivel de verdad hoy)
##   sombra_blur          suavizado del borde de la sombra del sol (en las de techo tapa el escalón de los boquetes)
##   niebla               densidad de una niebla de profundidad (0 = sin niebla); niebla_color su color. Con la cámara fija, lo del norte queda más hundido.

const LUCES: Array = [
	{"nombre": "1 · Como el juego hoy", "texto": "zona «cueva» (azul) + luz portátil de la jugadora: el resto casi negro",
		"zona": "cueva", "portatil": true},
	{"nombre": "2 · Azul de cueva", "texto": "zona «cueva» tal cual, sin luz portátil: lo que alumbra es el ambiente azul y las piezas",
		"zona": "cueva"},
	{"nombre": "3 · Tierra cálida", "texto": "Terra Fina = tierra: luz ocre tenue de arriba, rebote pardo; braseros y faroles mandan",
		"sol_color": Color(1.0, 0.76, 0.52), "sol_energia": 0.42, "sol_pitch": -74.0, "sol_yaw": 20.0,
		"ambiente_arriba": Color(0.40, 0.44, 0.58), "ambiente_abajo": Color(0.38, 0.27, 0.18), "ambiente_energia": 0.5,
		"puntuales": 1.35, "niebla": 0.012, "niebla_color": Color(0.16, 0.11, 0.08)},
	{"nombre": "4 · Tragaluces", "texto": "techo de roca con boquetes: el sol entra a chorros con polvo; fuera de los haces, azul oscuro",
		"sol_color": Color(1.0, 0.92, 0.78), "sol_energia": 2.4, "sol_pitch": -84.0, "sol_yaw": 30.0,
		"ambiente_arriba": Color(0.30, 0.40, 0.62), "ambiente_abajo": Color(0.20, 0.19, 0.22), "ambiente_energia": 0.45,
		"puntuales": 1.1, "techo": true, "sombra_blur": 4.0},
	{"nombre": "5 · Bioluminiscente", "texto": "casi sin luz de fuera: cristales, setas y plantas brillantes hacen la luz (glow alto)",
		"sol_color": Color(0.35, 0.55, 1.0), "sol_energia": 0.10, "sol_pitch": -78.0, "sol_yaw": 10.0,
		"ambiente_arriba": Color(0.13, 0.22, 0.40), "ambiente_abajo": Color(0.06, 0.10, 0.18), "ambiente_energia": 0.4,
		"puntuales": 1.7, "glow": 1.8, "niebla": 0.018, "niebla_color": Color(0.03, 0.06, 0.12)},
	{"nombre": "6 · Legible (EoW)", "texto": "para jugar: neutra-fría y clara, se lee todo; el color lo ponen las piezas",
		"sol_color": Color(0.92, 0.95, 1.0), "sol_energia": 0.9, "sol_pitch": -70.0, "sol_yaw": 20.0,
		"ambiente_arriba": Color(0.62, 0.68, 0.86), "ambiente_abajo": Color(0.40, 0.36, 0.32), "ambiente_energia": 0.6,
		"puntuales": 0.8},
	{"nombre": "7 · Tierra + tragaluces", "texto": "mezcla de la 3 y la 4: haces cálidos por los boquetes y rebote pardo; antorchas en lo oscuro",
		"sol_color": Color(1.0, 0.84, 0.62), "sol_energia": 2.0, "sol_pitch": -84.0, "sol_yaw": 30.0,
		"ambiente_arriba": Color(0.36, 0.40, 0.54), "ambiente_abajo": Color(0.32, 0.23, 0.16), "ambiente_energia": 0.45,
		"puntuales": 1.25, "techo": true, "sombra_blur": 4.0, "niebla": 0.008, "niebla_color": Color(0.14, 0.10, 0.07)},
]
## La luz con la que arranca (índice de LUCES).
const LUZ_INICIAL: int = 2

## Salas para saltar con Ctrl+número y para las capturas: [nombre, casilla donde se pone a la jugadora].
const SITIOS: Array = [
	["boca_sur", Vector2i(24, 34)],
	["galeria_raices", Vector2i(20, 14)],
	["charca_cristales", Vector2i(28, 21)],
	["mina_goblin", Vector2i(35, 29)],
	["santuario_norte", Vector2i(36, 7)],
	["setas_oeste", Vector2i(8, 13)],
	["cristales_este", Vector2i(67, 8)],
]

var _m: Node3D = null
var _actual: int = -1
var _luces: Array = []            ## [OmniLight3D/SpotLight3D, energía original]
var _techos: Array = []           ## nodos TechoSombra y BrumaTecho
var _glow0: float = 1.0
var _expo0: float = 1.0
var _hud: Label = null


func _ready() -> void:
	_m = get_parent() as Node3D
	_iniciar.call_deferred()


func _iniciar() -> void:
	# La maqueta monta el nivel en su _ready y en fotogramas siguientes (velo de precalentado): se espera a que haya entorno, sol y jugadora.
	var n: int = 0
	while n < 600 and (_m.get("_env") == null or _m.get("_sol") == null or _m.get("_jugador") == null):
		await get_tree().process_frame
		n += 1
	for _i in range(20):
		await get_tree().process_frame
	_atrezo_y_techo()
	var env: Environment = _m.get("_env") as Environment
	_glow0 = env.glow_intensity
	_expo0 = env.tonemap_exposure
	for nd in _m.find_children("*", "", true, false):
		if nd.name.begins_with("TechoSombra") or nd.name.begins_with("BrumaTecho"):
			_techos.append(nd)
	_recoger_luces()
	_montar_hud()
	poner_luz(LUZ_INICIAL)


## Las líneas `; atrezo` y `; techo` / `; boquete` del mapa. La maqueta solo las lee en el estilo «ruinas» (`_extras_ss`); aquí se leen con sus
## mismas funciones para no tocar prueba_test2.gd. (Si se quieren en las cuevas de verdad, basta con llamar a `_extras_ss()` también con estilo cueva.)
func _atrezo_y_techo() -> void:
	var ruta: String = HorneadorNivel.ruta_mapa(String(_m.get("nivel")))
	if ruta == "" or not FileAccess.file_exists(ruta):
		push_warning("CuevaTerrafinaLuz: no encuentro el mapa %s" % ruta)
		return
	var lineas: PackedStringArray = FileAccess.get_file_as_string(ruta).split("\n")
	var n: int = 0
	for linea in lineas:
		var t: PackedStringArray = linea.strip_edges().trim_prefix(";").strip_edges().split(" ", false)
		if t.size() >= 4 and t[0] == "atrezo" and t[2].is_valid_int() and t[3].is_valid_int():
			_m.call("_atrezo_del_mapa", t)
			n += 1
	_m.call("_techos_del_mapa", lineas)
	print("CuevaTerrafinaLuz: %d piezas de atrezo" % n)


## Las luces de las piezas (braseros, faroles, cristales…), con su energía de origen. No entra la portátil.
func _recoger_luces() -> void:
	_luces.clear()
	for nd in _m.find_children("*", "Light3D", true, false):
		if nd is DirectionalLight3D or nd.name == "LuzPortatilCueva":
			continue
		_luces.append([nd, (nd as Light3D).light_energy])


func poner_luz(i: int) -> void:
	_actual = posmod(i, LUCES.size())
	var l: Dictionary = LUCES[_actual]
	var env: Environment = _m.get("_env") as Environment
	var sol: DirectionalLight3D = _m.get("_sol") as DirectionalLight3D
	var portatil: Node = _m.get_node_or_null("LuzPortatilCueva")
	var con_portatil: bool = bool(l.get("portatil", false)) and portatil != null
	# Factores locales del ambiente y del sol: los que usa la luz portátil (casi negro) o 1.
	var f := Vector2(float(portatil.get("ambiente_oscuro")), float(portatil.get("sol_oscuro"))) if con_portatil else Vector2.ONE
	env.set_meta(LuzZona3D.META_FACTORES_LOCALES, f)
	if portatil != null:
		portatil.set("vista", 1 if con_portatil else 0)      # 1 = RADIO_BASE, 0 = ORIGINAL (apagada)
		(portatil as Node3D).visible = con_portatil
	var v: Dictionary = LuzZona3D.valores(String(l["zona"])) if l.has("zona") else {
		"sol_color": l["sol_color"], "sol_energia": float(l["sol_energia"]), "sol_pitch": float(l["sol_pitch"]), "sol_yaw": float(l["sol_yaw"]),
		"ambiente_arriba": l["ambiente_arriba"], "ambiente_abajo": l["ambiente_abajo"], "ambiente_energia": float(l["ambiente_energia"])}
	if l.has("sombra_blur"):
		v["sombra_blur"] = float(l["sombra_blur"])
	LuzZona3D.aplicar_valores(env, sol, v)
	m_zona(String(l.get("zona", "")))
	env.tonemap_exposure = _expo0 * float(l.get("exposicion", 1.0))
	env.glow_intensity = _glow0 * float(l.get("glow", 1.0))
	var niebla: float = float(l.get("niebla", 0.0))
	env.fog_enabled = niebla > 0.0
	if niebla > 0.0:
		env.fog_mode = Environment.FOG_MODE_EXPONENTIAL
		env.fog_density = niebla
		env.fog_light_color = l.get("niebla_color", Color(0.05, 0.06, 0.1))
		env.fog_light_energy = 1.0
		env.fog_sky_affect = 0.0
		env.fog_sun_scatter = 0.0
	var techo: bool = bool(l.get("techo", false))
	for t in _techos:
		if is_instance_valid(t):
			t.visible = techo
	if techo:
		env.volumetric_fog_enabled = true
		env.volumetric_fog_density = 0.0
	else:
		env.volumetric_fog_enabled = false
	var k: float = float(l.get("puntuales", 1.0))
	for e in _luces:
		if is_instance_valid(e[0]):
			(e[0] as Light3D).light_energy = float(e[1]) * k
	_pintar_hud()
	print("Cueva Terra Fina · luz %s" % String(l["nombre"]))


## Deja apuntado en la maqueta el nombre de la zona (lo leen la luz portátil y el panel F3 cuando recalculan).
func m_zona(zona: String) -> void:
	if zona != "":
		_m.set("zona_luz", zona)


func ir_a(i: int) -> void:
	if i < 0 or i >= SITIOS.size():
		return
	var lanzador: Node = get_tree().get_first_node_in_group("spellcaster")
	var jugador: Node3D = lanzador.get("jugador") as Node3D if lanzador != null else null
	if jugador == null:
		return
	var c: Vector2i = SITIOS[i][1]
	var p: Vector3 = Terreno3D.centro_de(c, Terreno3D.y_pies(c))
	var pj: Node3D = jugador.get("pj") as Node3D
	if pj != null:
		pj.position = p
	jugador.position = p
	print("Cueva Terra Fina · sala %s" % String(SITIOS[i][0]))


func luz_actual() -> int:
	return _actual


func _unhandled_input(ev: InputEvent) -> void:
	var k: InputEventKey = ev as InputEventKey
	if k == null or not k.pressed or k.echo:
		return
	var num: int = -1
	if k.keycode >= KEY_0 and k.keycode <= KEY_9:
		num = int(k.keycode - KEY_0)
	if num < 0:
		return
	if k.alt_pressed:
		poner_luz(_actual + 1 if num == 0 else num - 1)
		get_viewport().set_input_as_handled()
	elif k.ctrl_pressed and num >= 1:
		ir_a(num - 1)
		get_viewport().set_input_as_handled()


func _montar_hud() -> void:
	var capa := CanvasLayer.new()
	capa.name = "HudLuzCueva"
	capa.layer = 50
	add_child(capa)
	_hud = Label.new()
	_hud.position = Vector2(16, 12)
	_hud.add_theme_font_size_override("font_size", 15)
	_hud.add_theme_color_override("font_color", Color(1, 0.96, 0.88))
	_hud.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	_hud.add_theme_constant_override("outline_size", 5)
	capa.add_child(_hud)


func _pintar_hud() -> void:
	if _hud == null:
		return
	var l: Dictionary = LUCES[_actual]
	_hud.text = "LUZ %s\n%s\nAlt+1…%d luz · Alt+0 siguiente · Ctrl+1…%d salas · K sin decorado · F3 panel" % [
		String(l["nombre"]), String(l["texto"]), LUCES.size(), SITIOS.size()]
