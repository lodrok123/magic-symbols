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
##   Alt+1 … Alt+8   luz de prueba (ver LUCES)            Alt+0   la siguiente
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
##   sol_sombra           false = el sol no da sombra (sirve de relleno difuso bajo el techo)
##   agua_brillo          brillo propio del agua (1 = el de siempre; en la cueva tenue se baja para que no parezca que alumbra)
##   sombra_blur          suavizado del borde de la sombra del sol (en las de techo tapa el escalón de los boquetes)
##   niebla               densidad de una niebla de profundidad (0 = sin niebla); niebla_color su color. Con la cámara fija, lo del norte queda más hundido.

const LUCES: Array = [
	# 3/12 (Pablo: «iluminación tenue, es una cueva; ten en cuenta el techo; la luz la darán antorchas repartidas»): SIN sol (el techo de roca no deja
	# pasar nada) y un ambiente muy bajo, frío arriba y pardo abajo, solo para que lo que queda entre antorchas no sea negro puro.
	{"nombre": "1 · Cueva tenue (antorchas)", "texto": "techo cerrado, sin sol: alumbran las antorchas repartidas; el ambiente solo deja leer las siluetas",
		# El «sol» aquí es solo un RELLENO difuso, frío y SIN sombra (el techo no lo corta): el ambiente apenas aclara estos materiales y sin
		# relleno lo que queda entre antorchas era negro.
		"sol_color": Color(0.62, 0.70, 1.0), "sol_energia": 0.32, "sol_pitch": -70.0, "sol_yaw": 30.0, "sol_sombra": false,
		"ambiente_arriba": Color(0.60, 0.63, 0.80), "ambiente_abajo": Color(0.40, 0.33, 0.27), "ambiente_energia": 0.5,
		"puntuales": 1.0, "agua_brillo": 0.55, "techo": true, "bruma_techo": false, "niebla": 0.006, "niebla_color": Color(0.05, 0.04, 0.035)},
	{"nombre": "2 · Como el juego hoy", "texto": "zona «cueva» (azul) + luz portátil de la jugadora: el resto casi negro",
		"zona": "cueva", "portatil": true},
	{"nombre": "3 · Azul de cueva", "texto": "zona «cueva» tal cual, sin luz portátil: lo que alumbra es el ambiente azul y las piezas",
		"zona": "cueva"},
	{"nombre": "4 · Tierra cálida", "texto": "Terra Fina = tierra: luz ocre tenue de arriba, rebote pardo; braseros y faroles mandan",
		"sol_color": Color(1.0, 0.76, 0.52), "sol_energia": 0.42, "sol_pitch": -74.0, "sol_yaw": 20.0,
		"ambiente_arriba": Color(0.40, 0.44, 0.58), "ambiente_abajo": Color(0.38, 0.27, 0.18), "ambiente_energia": 0.5,
		"puntuales": 1.35, "niebla": 0.012, "niebla_color": Color(0.16, 0.11, 0.08)},
	{"nombre": "5 · Tragaluces", "texto": "techo de roca con boquetes: el sol entra a chorros con polvo; fuera de los haces, azul oscuro",
		"sol_color": Color(1.0, 0.92, 0.78), "sol_energia": 2.4, "sol_pitch": -84.0, "sol_yaw": 30.0,
		"ambiente_arriba": Color(0.30, 0.40, 0.62), "ambiente_abajo": Color(0.20, 0.19, 0.22), "ambiente_energia": 0.45,
		"puntuales": 1.1, "techo": true, "sombra_blur": 4.0},
	{"nombre": "6 · Bioluminiscente", "texto": "casi sin luz de fuera: cristales, setas y plantas brillantes hacen la luz (glow alto)",
		"sol_color": Color(0.35, 0.55, 1.0), "sol_energia": 0.10, "sol_pitch": -78.0, "sol_yaw": 10.0,
		"ambiente_arriba": Color(0.13, 0.22, 0.40), "ambiente_abajo": Color(0.06, 0.10, 0.18), "ambiente_energia": 0.4,
		"puntuales": 1.7, "glow": 1.8, "niebla": 0.018, "niebla_color": Color(0.03, 0.06, 0.12)},
	{"nombre": "7 · Legible (EoW)", "texto": "para jugar: neutra-fría y clara, se lee todo; el color lo ponen las piezas",
		"sol_color": Color(0.92, 0.95, 1.0), "sol_energia": 0.9, "sol_pitch": -70.0, "sol_yaw": 20.0,
		"ambiente_arriba": Color(0.62, 0.68, 0.86), "ambiente_abajo": Color(0.40, 0.36, 0.32), "ambiente_energia": 0.6,
		"puntuales": 0.8},
	{"nombre": "8 · Tierra + tragaluces", "texto": "mezcla de la 4 y la 5: haces cálidos por los boquetes y rebote pardo; antorchas en lo oscuro",
		"sol_color": Color(1.0, 0.84, 0.62), "sol_energia": 2.0, "sol_pitch": -84.0, "sol_yaw": 30.0,
		"ambiente_arriba": Color(0.36, 0.40, 0.54), "ambiente_abajo": Color(0.32, 0.23, 0.16), "ambiente_energia": 0.45,
		"puntuales": 1.25, "techo": true, "sombra_blur": 4.0, "niebla": 0.008, "niebla_color": Color(0.14, 0.10, 0.07)},
]
## La luz con la que arranca (índice de LUCES).
const LUZ_INICIAL: int = 0

## Salas para saltar con Ctrl+número y para las capturas: [nombre, casilla donde se pone a la jugadora].
## 9/12: `var` para que otra escena dé sus propias salas.
var SITIOS: Array = [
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
var atrezo: Array = []            ## [nodo, id, casilla] de cada pieza de `; atrezo` (el laboratorio de suelo las esconde, entierra…)
var lab: Node = null              ## laboratorio de suelo (escenas/cueva_suelo_lab.gd)
## 9/12 (escena completa sobre el nivel rehecho): el vestido (`; atrezo`, `; antorcha`, `; techo`) puede ir en un archivo aparte, para no
## tocar el mapa real (lo reescribe el generador). Vacío = se lee del mapa del nivel, como siempre.
@export_file("*.txt") var mapa_vestido: String = ""
## Valores que se le pasan al laboratorio de suelo antes de prepararlo (LAJAS_FIJAS, TRAMO_SUELO, ZONAS_HUMEDAS… de SU mapa).
var lab_config: Dictionary = {}
var _luces: Array = []            ## [OmniLight3D/SpotLight3D, energía original]
var _techos: Array = []           ## nodos TechoSombra y BrumaTecho
var _glow0: float = 1.0
var _expo0: float = 1.0
var _hud: Label = null


## --- 3/12, segunda tanda (Pablo: suelo coherente con los muros, muros homogéneos y finos en interiores, antorchas repartidas, luz tenue) ---
const PAREDES_LC = preload("res://presentacion/paredes_lostcave.gd")
## Muros: «homogeneo» = una roca igual por casilla a escala 1 y lajas finas en los tabiques (presentacion/paredes_lostcave.gd). "" = los de antes.
const MODO_MUROS: String = "homogeneo"
## Suelo: la losa de roca del pack (la misma piedra que los muros) en el suelo «.» y su tierra en la tierra pisada «g». Las saca
## tools/preparar_suelo_lostcave.py; si no están, queda el suelo de cueva de siempre.
const SUELO_ROCA: String = "res://arte/lostcave/texturas/suelo_lc_roca.png"
const SUELO_TIERRA: String = "res://arte/lostcave/texturas/suelo_lc_tierra.png"
const SUELO_TIERRA_N: String = "res://arte/lostcave/texturas/suelo_lc_tierra_n.png"
## Antorchas (`; antorcha pared|pie x y` del mapa) con los modelos del juego (PiezaFuego3D: antorcha_pared / antorcha_pie) y su llama.
const ANTORCHA_ALTO_PARED: float = 1.05      ## u sobre el suelo a la que se clava la de pared
const ANTORCHA_ENERGIA: float = 3.6         ## energía de su luz (la de PiezaFuego3D es 1,2)
const ANTORCHA_ALCANCE: float = 12.0        ## u (la de PiezaFuego3D es 3,2: no llegaba ni a la casilla de al lado)
const ANTORCHA_CAIDA: float = 0.75           ## omni_attenuation: menos de 1 = la luz cae más suave y llega más lejos
const ANTORCHA_COLOR: Color = Color(1.0, 0.56, 0.26)     ## naranja, nunca amarillo
const ANTORCHA_SOMBRA: bool = true           ## las antorchas proyectan sombra (es lo que da volumen a la cueva)
## Cosas que flotan en las charcas (Flotador3D, lo último del agua): [tipo, casilla].
const FLOTANTES: Array = [["tronco", Vector2i(25, 20)], ["caja", Vector2i(22, 25)], ["tronco", Vector2i(54, 15)]]


func _ready() -> void:
	_m = get_parent() as Node3D
	PAREDES_LC.MODO = MODO_MUROS       # antes de que la maqueta monte las paredes (su _ready va después del de sus hijos)
	_iniciar.call_deferred()


func _exit_tree() -> void:
	PAREDES_LC.MODO = ""               # que no se quede puesto para el siguiente nivel


## Suelo con la piedra del pack. Se carga sin importar (Image.load_from_file): las texturas del pack no van en git.
func _suelo_pack() -> void:
	var mat: ShaderMaterial = _m.get("_mat_suelo") as ShaderMaterial
	if mat == null or not _hay_textura(SUELO_ROCA):
		push_warning("CuevaTerrafinaLuz: sin suelo del pack (tools/preparar_suelo_lostcave.py)")
		return
	var roca: Texture2D = _textura(SUELO_ROCA)
	var tierra: Texture2D = _textura(SUELO_TIERRA)
	mat.set_shader_parameter("t_hierba", roca)
	mat.set_shader_parameter("t_piedra", roca)
	mat.set_shader_parameter("t_camino", tierra)
	mat.set_shader_parameter("t_tierra", tierra)
	if _hay_textura(SUELO_TIERRA_N):
		mat.set_shader_parameter("normal_tierra", _textura(SUELO_TIERRA_N))
		mat.set_shader_parameter("usa_normal_tierra", 1.0)


## 22/12/2026: en la build el PNG suelto no va en el .pck, solo el importado: se lee el recurso y el archivo suelto queda de reserva.
## Los .import llevan mipmaps/generate=false (y no se tocan): los mipmaps se generan aquí.
func _hay_textura(ruta: String) -> bool:
	return ResourceLoader.exists(ruta) or FileAccess.file_exists(ruta)


func _textura(ruta: String) -> Texture2D:
	var img: Image = null
	if ResourceLoader.exists(ruta):
		var t: Texture2D = load(ruta) as Texture2D
		if t != null:
			img = t.get_image()
			if img != null and img.is_compressed():
				img.decompress()
	if img == null:
		img = Image.load_from_file(ProjectSettings.globalize_path(ruta))
	if img == null:
		push_warning("CuevaTerrafinaLuz: no se pudo cargar la textura " + ruta)
		return null
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)


## Antorchas del mapa: `; antorcha pared|pie x y [giro=] [dx=] [dz=]`.
func _antorchas(lineas: PackedStringArray) -> int:
	var n: int = 0
	for linea in lineas:
		var t: PackedStringArray = linea.strip_edges().trim_prefix(";").strip_edges().split(" ", false)
		if t.size() < 4 or t[0] != "antorcha" or not t[2].is_valid_int() or not t[3].is_valid_int():
			continue
		var c := Vector2i(int(t[2]), int(t[3]))
		var giro: float = 0.0
		var off := Vector3.ZERO
		for k in t:
			var kv: PackedStringArray = k.split("=")
			if kv.size() == 2:
				match kv[0]:
					"giro": giro = float(kv[1])
					"dx": off.x = float(kv[1])
					"dz": off.z = float(kv[1])
		var id: String = "antorcha_pared" if t[1] == "pared" else "antorcha_pie"
		var a: PiezaFuego3D = PiezaFuego3D.crear(id)
		a.name = "Antorcha_%d_%d" % [c.x, c.y]
		_m.add_child(a)
		var base: Vector3 = Terreno3D.centro_de(c, Terreno3D.y_pies(c)) + off
		if id == "antorcha_pared":
			base.y += ANTORCHA_ALTO_PARED
		a.global_transform = Transform3D(Basis(Vector3.UP, deg_to_rad(giro)), base)
		a.poner_llama(true)
		for l in a.find_children("*", "OmniLight3D", true, false):
			var o: OmniLight3D = l as OmniLight3D
			o.light_energy = ANTORCHA_ENERGIA
			o.omni_range = ANTORCHA_ALCANCE
			o.omni_attenuation = ANTORCHA_CAIDA
			o.light_color = ANTORCHA_COLOR
			o.shadow_enabled = ANTORCHA_SOMBRA
			o.light_specular = 0.3
		n += 1
	return n


## Bajo los muros gruesos, un plano con la MISMA roca del suelo pero oscura: lo que asoma entre roca y roca se lee como grieta del muro y no
## como suelo pisable. Con sombreado (las antorchas lo alumbran), no el plano negro sin luz que se descartó el 28/11. Los tabiques no llevan.
const RELLENO_OSCURO: float = 0.32           ## brillo de la roca bajo los muros (1 = como el suelo)
const RELLENO_ALTO: float = 0.04             ## u sobre el suelo
func _relleno_muros() -> void:
	var mapa: PackedStringArray = _m.get("_mapa")
	if mapa.is_empty() or not _hay_textura(SUELO_ROCA):
		return
	var S: float = 2.3
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n: int = 0
	for cy in range(mapa.size()):
		var fila: String = String(mapa[cy])
		for cx in range(fila.length()):
			if fila[cx] != "#":
				continue
			var c := Vector2i(cx, cy)
			var su: Callable = func(q: Vector2i) -> bool: return bool(_m.call("_suelo_de_cueva", q))
			if (su.call(c + Vector2i(0, 1)) and su.call(c - Vector2i(0, 1))) or (su.call(c + Vector2i(1, 0)) and su.call(c - Vector2i(1, 0))):
				continue
			var y: float = Terreno3D.y_pies(c) + RELLENO_ALTO
			var x0: float = float(cx) * S
			var z0: float = float(cy) * S
			for v in [Vector3(x0, y, z0), Vector3(x0 + S, y, z0), Vector3(x0 + S, y, z0 + S), Vector3(x0, y, z0), Vector3(x0 + S, y, z0 + S), Vector3(x0, y, z0 + S)]:
				st.set_normal(Vector3.UP)
				st.set_uv(Vector2(v.x, v.z) / (S * 2.0))
				st.add_vertex(v)
			n += 1
	if n == 0:
		return
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = _textura(SUELO_ROCA)
	mat.albedo_color = Color(RELLENO_OSCURO, RELLENO_OSCURO, RELLENO_OSCURO)
	mat.roughness = 1.0
	st.set_material(mat)
	var mi := MeshInstance3D.new()
	mi.name = "RellenoMuros"
	mi.mesh = st.commit()
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_m.add_child(mi)


func _flotantes() -> void:
	for f in FLOTANTES:
		var c: Vector2i = f[1]
		var fl: Flotador3D = Flotador3D.crear(String(f[0]))
		_m.add_child(fl)
		fl.global_position = Terreno3D.centro_de(c, Terreno3D.y_pies(c)) + Vector3.UP * 1.5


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
	# 4/12: laboratorio de suelo (las 40 pruebas de Pablo). Alt+flechas izquierda/derecha; arranca en la prueba 0 (el suelo de ahora).
	lab = (load("res://escenas/cueva_suelo_lab.gd") as GDScript).new()
	lab.name = "SueloLab"
	for k in lab_config:
		lab.set(k, lab_config[k])
	add_child(lab)
	await lab.preparar(self)


## Las líneas `; atrezo` y `; techo` / `; boquete` del mapa. La maqueta solo las lee en el estilo «ruinas» (`_extras_ss`); aquí se leen con sus
## mismas funciones para no tocar prueba_test2.gd. (Si se quieren en las cuevas de verdad, basta con llamar a `_extras_ss()` también con estilo cueva.)
func _atrezo_y_techo() -> void:
	var ruta: String = mapa_vestido if mapa_vestido != "" else HorneadorNivel.ruta_mapa(String(_m.get("nivel")))
	if ruta == "" or not FileAccess.file_exists(ruta):
		push_warning("CuevaTerrafinaLuz: no encuentro el mapa %s" % ruta)
		return
	var lineas: PackedStringArray = FileAccess.get_file_as_string(ruta).split("\n")
	var n: int = 0
	var props: Node3D = _m.get("_props") as Node3D
	for linea in lineas:
		var t: PackedStringArray = linea.strip_edges().trim_prefix(";").strip_edges().split(" ", false)
		if t.size() >= 4 and t[0] == "atrezo" and t[2].is_valid_int() and t[3].is_valid_int():
			var antes: int = props.get_child_count() if props != null else 0
			_m.call("_atrezo_del_mapa", t)
			if props != null and props.get_child_count() > antes:
				atrezo.append([props.get_child(props.get_child_count() - 1), t[1], Vector2i(int(t[2]), int(t[3]))])
			n += 1
	_m.call("_techos_del_mapa", lineas)
	var na: int = _antorchas(lineas)
	_suelo_pack()
	if MODO_MUROS == "homogeneo":
		_relleno_muros()
	_flotantes()
	print("CuevaTerrafinaLuz: %d piezas de atrezo, %d antorchas" % [n, na])


## Las luces de las piezas (braseros, faroles, cristales…), con su energía de origen. No entra la portátil.
func _recoger_luces() -> void:
	_luces.clear()
	for nd in _m.find_children("*", "Light3D", true, false):
		if nd is DirectionalLight3D or nd.name == "LuzPortatilCueva":
			continue
		_luces.append([nd, (nd as Light3D).light_energy])


func poner_luz(i: int) -> void:
	_actual = posmod(i, LUCES.size())
	poner_luz_dict(LUCES[_actual])


## Pone una luz con los campos de una fila de LUCES (la usa también el laboratorio de suelo, que trae luces propias).
func poner_luz_dict(l: Dictionary) -> void:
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
	sol.shadow_enabled = bool(l.get("sol_sombra", true))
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
	var bruma: bool = techo and bool(l.get("bruma_techo", true))
	for t in _techos:
		if is_instance_valid(t):
			t.visible = bruma if String(t.name).begins_with("BrumaTecho") else techo
	if bruma:
		env.volumetric_fog_enabled = true
		env.volumetric_fog_density = 0.0
	else:
		env.volumetric_fog_enabled = false
	# El agua tiene brillo propio (se lee en la oscuridad): en la luz tenue se baja para que no parezca que alumbra.
	var agua: Object = _m.get("_agua_render")
	if agua != null and agua.has_method("ajustar"):
		agua.call("ajustar", "brillo", float(l.get("agua_brillo", 1.0)))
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
	if not Repertoire.teclas_de_prueba():          # 26/12: la cueva es el primer nivel de la demo: ni luces ni saltos de sala a mano
		return
	var k: InputEventKey = ev as InputEventKey
	if k == null or not k.pressed or k.echo:
		return
	# 22/12/2026: Ctrl+1..7 teletransporta y Ctrl es la voltereta: fuera de la build.
	if not Repertoire.teclas_de_prueba():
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
	if not Repertoire.teclas_de_prueba():          # 26/12: en la demo, sin el texto de laboratorio (`_pintar_hud` ya cuenta con que no esté)
		return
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
	_hud.visible = Repertoire.teclas_de_prueba()   # 22/12/2026: el rótulo de luces es de laboratorio
	var l: Dictionary = LUCES[_actual]
	_hud.text = "LUZ %s\n%s\nAlt+1…%d luz · Alt+0 siguiente · Ctrl+1…%d salas · K sin decorado · F3 panel" % [
		String(l["nombre"]), String(l["texto"]), LUCES.size(), SITIOS.size()]
