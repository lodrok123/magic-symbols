extends Node
## LABORATORIO DE SUELO de la Cueva de Terra Fina (4/12/2026). Pablo, con una referencia de Fae Farm y la cueva de Kena: «No me convence. Diseña
## y ejecuta las siguientes pruebas, analízalas y presenta láminas coherentes con los mejores resultados» (40 pruebas: textura, escala y forma,
## color, dónde va cada material, contacto y volumen, luz, y cinco versiones completas). Lo monta escenas/cueva_terrafina_luz.gd.
##
## Cómo funciona: el suelo de la maqueta se tapa con un material propio (escenas/suelo_lab_cueva.gdshader) que tiene un mando por prueba. Cada
## prueba es una fila de PRUEBAS: los mandos del suelo que cambia («suelo»), la luz («luz»: índice de LUCES de las reglas o una luz propia) y
## los extras de escena (sombras de contacto, piedras al pie, rocas enterradas, lajas, centro despejado, paredes teñidas, menos plantas, más
## cristales, cámara). Al pasar de una a otra se vuelve todo a la prueba 0 (el suelo de la segunda tanda) y se aplica solo lo de la nueva.
## Teclas: Alt+→ / Alt+← la siguiente / la anterior. El rótulo de arriba dice qué prueba es.
##
## PABLO: los valores de cada prueba están aquí abajo, en PRUEBAS; los mandos del suelo los explica la cabecera del shader.

## Con la que arranca la escena (nº de prueba). 4/12: la 55 = la 43 con la tercera ronda (contactos, acumulaciones, zonas húmedas y orilla).
const PRUEBA_INICIAL: int = 59
const SHADER: String = "res://escenas/suelo_lab_cueva.gdshader"
const TEX: String = "res://arte/lostcave/texturas/"
const S: float = 2.3

## Luces propias de las pruebas 33 y 34 (mismos campos que LUCES de las reglas).
const LUZ_NEUTRA: Dictionary = {"nombre": "neutra", "texto": "", "sol_color": Color(1, 1, 1), "sol_energia": 1.0, "sol_pitch": -70.0, "sol_yaw": 25.0,
	"ambiente_arriba": Color(0.62, 0.62, 0.62), "ambiente_abajo": Color(0.45, 0.45, 0.45), "ambiente_energia": 0.6, "puntuales": 0.6, "agua_brillo": 1.0}
const LUZ_CALIDA_FRIA: Dictionary = {"nombre": "calida_fria", "texto": "", "sol_color": Color(0.80, 0.84, 0.94), "sol_energia": 0.30, "sol_pitch": -70.0,
	"sol_yaw": 30.0, "sol_sombra": false, "ambiente_arriba": Color(0.56, 0.58, 0.64), "ambiente_abajo": Color(0.36, 0.33, 0.30), "ambiente_energia": 0.5,
	"puntuales": 1.35, "techo": true, "bruma_techo": false, "agua_brillo": 0.55}

## Valores por defecto del suelo de laboratorio (= el suelo de la segunda tanda).
const BASE: Dictionary = {"base": 0, "escala": 4.6, "escala_alt": 6.9, "color_alt": Color(0.24, 0.235, 0.23), "contraste_tex": 1.0, "plano": 0.0,
	"color_plano": Color(0.30, 0.295, 0.29), "normal_fuerza": 1.0, "saturacion": 1.0, "tinte": Vector3(1, 1, 1), "brillo": 1.0, "quitar_naranja": 0.0,
	"grietas": 0.0, "posterizar": 0.0, "rugosidad": 0.85, "especular": 0.5, "tierra_pared": 0.0, "roca_aflora": 0.0, "paso_liso": 0.0,
	"grava_pared": 0.0, "musgo": 0.0, "color_musgo": Color(0.16, 0.26, 0.10), "humedad_agua": 0.0, "charcos": 0.0, "arena_borde": 0.0,
	"color_arena": Color(0.55, 0.47, 0.36), "polvo_juntas": 0.0, "ondulacion": 0.0, "alt": "lajas", "pie_pared": 0.0, "pie_rincon": 1.2,
	"color_pie": Color(0.30, 0.24, 0.18), "zona_paso": 0.0, "zona_humeda": 0.0, "zona_calida": 0.0, "orilla": 0.0, "veg_suelo": 0.0,
	"color_veg": Color(0.17, 0.21, 0.10), "color_calido": Color(0.50, 0.36, 0.22), "pie_tramos": 0.0, "humedas": 0.0, "orilla_tramos": 0.0, "orilla_suave": 0.0}

const PRUEBAS: Array = [
	{"n": 0, "tanda": "", "titulo": "Suelo actual (segunda tanda)", "suelo": {}},
	# --- A · textura ---
	{"n": 1, "tanda": "A", "titulo": "Un solo color mate, sin textura", "suelo": {"plano": 1.0, "normal_fuerza": 0.0}},
	{"n": 2, "tanda": "A", "titulo": "Textura actual, mitad de contraste", "suelo": {"contraste_tex": 0.5}},
	{"n": 3, "tanda": "A", "titulo": "Textura casi imperceptible", "suelo": {"contraste_tex": 0.12, "normal_fuerza": 0.25}},
	{"n": 4, "tanda": "A", "titulo": "Color igual, sin relieve de normales", "suelo": {"normal_fuerza": 0.0}},
	{"n": 5, "tanda": "A", "titulo": "Relieve igual, color uniforme", "suelo": {"plano": 1.0}},
	{"n": 6, "tanda": "A", "titulo": "Una sola textura de roca, sin mezclas", "suelo": {"base": 1}},
	# --- B · escala y forma ---
	{"n": 7, "tanda": "B", "titulo": "Textura al doble de tamaño", "suelo": {"escala": 9.2}},
	{"n": 8, "tanda": "B", "titulo": "Textura al cuádruple de tamaño", "suelo": {"escala": 18.4}},
	{"n": 9, "tanda": "B", "titulo": "Textura a la mitad (grano)", "suelo": {"escala": 2.3}},
	{"n": 10, "tanda": "B", "titulo": "Grandes lajas irregulares", "suelo": {"base": 3, "alt": "lajas", "escala_alt": 6.9}},
	{"n": 11, "tanda": "B", "titulo": "Roca casi continua, pocas grietas", "suelo": {"base": 3, "alt": "continua", "escala_alt": 11.5}},
	{"n": 12, "tanda": "B", "titulo": "Piedra erosionada y redondeada", "suelo": {"base": 3, "alt": "erosionada", "escala_alt": 6.9}},
	# --- C · color (con la luz de ahora) ---
	{"n": 13, "tanda": "C", "titulo": "Sin manchas anaranjadas", "suelo": {"quitar_naranja": 1.0}},
	{"n": 14, "tanda": "C", "titulo": "Saturación muy baja", "suelo": {"saturacion": 0.2}},
	{"n": 15, "tanda": "C", "titulo": "Base gris cálida", "suelo": {"quitar_naranja": 1.0, "saturacion": 0.3, "tinte": Vector3(1.10, 1.0, 0.86)}},
	{"n": 16, "tanda": "C", "titulo": "Base parda de tierra compactada", "suelo": {"base": 2, "saturacion": 0.8}},
	{"n": 17, "tanda": "C", "titulo": "Solo el suelo, algo más claro", "suelo": {"brillo": 1.3}},
	{"n": 18, "tanda": "C", "titulo": "Oscurecer solo grietas grandes", "suelo": {"grietas": 1.0, "contraste_tex": 0.6}},
	# --- D · dónde va cada material ---
	{"n": 19, "tanda": "D", "titulo": "Roca de base, tierra junto a paredes", "suelo": {"base": 1, "tierra_pared": 1.8}},
	{"n": 20, "tanda": "D", "titulo": "Tierra de base, afloramientos de roca", "suelo": {"base": 2, "roca_aflora": 0.6}},
	{"n": 21, "tanda": "D", "titulo": "Franja de paso más lisa", "suelo": {"paso_liso": 1.0}},
	{"n": 22, "tanda": "D", "titulo": "Grava al pie de las paredes", "suelo": {"grava_pared": 1.3}},
	{"n": 23, "tanda": "D", "titulo": "Musgo en islas", "suelo": {"musgo": 1.0}},
	{"n": 24, "tanda": "D", "titulo": "Humedad junto al agua y goteos", "suelo": {"humedad_agua": 1.6, "charcos": 0.5}},
	# --- E · contacto y volumen ---
	{"n": 25, "tanda": "E", "titulo": "Sombras de contacto suaves", "extras": {"ssao": true}},
	{"n": 26, "tanda": "E", "titulo": "Piedrecitas al pie de las rocas", "extras": {"piedras_pie": true}},
	{"n": 27, "tanda": "E", "titulo": "Rocas semienterradas", "extras": {"enterrar": true}},
	{"n": 28, "tanda": "E", "titulo": "Lajas con volumen, muy bajas", "extras": {"lajas_vol": true}},
	{"n": 29, "tanda": "E", "titulo": "Ondulaciones amplias del terreno", "suelo": {"ondulacion": 0.22}},
	{"n": 30, "tanda": "E", "titulo": "Centro despejado, detalle en márgenes", "extras": {"centro_libre": true}},
	# --- F · luz frente a material ---
	{"n": 31, "tanda": "F", "titulo": "Suelo seco y mate", "suelo": {"rugosidad": 1.0, "especular": 0.0}},
	{"n": 32, "tanda": "F", "titulo": "Mate con parches húmedos brillantes", "suelo": {"rugosidad": 1.0, "especular": 0.0, "charcos": 0.8}},
	{"n": 33, "tanda": "F", "titulo": "Luz neutra (solo para ver materiales)", "luz": "neutra"},
	{"n": 34, "tanda": "F", "titulo": "Antorchas cálidas, ambiente frío apagado", "luz": "calida_fria"},
	{"n": 35, "tanda": "F", "titulo": "Cámara algo más cerca", "extras": {"camara": 9.0}},
	# --- G · versiones completas ---
	{"n": 36, "tanda": "G", "titulo": "Roca suave (Fae Farm)", "luz": "calida_fria",
		"suelo": {"base": 3, "alt": "continua", "escala_alt": 11.5, "color_alt": Color(0.27, 0.26, 0.245), "arena_borde": 1.3,
			"color_arena": Color(0.50, 0.44, 0.35), "musgo": 0.8, "rugosidad": 0.95, "especular": 0.2, "humedad_agua": 0.9},
		"extras": {"ssao": true, "piedras_pie": true, "enterrar": true, "centro_libre": true, "paredes": Color(1.0, 0.96, 0.90)}},
	{"n": 37, "tanda": "G", "titulo": "Tierra de cuento",
		"suelo": {"base": 2, "saturacion": 0.7, "contraste_tex": 0.45, "grietas": 0.5, "escala": 9.2, "normal_fuerza": 0.4, "rugosidad": 1.0, "especular": 0.1},
		"extras": {"ssao": true, "piedras_pie": true, "enterrar": true, "paredes": Color(0.55, 0.55, 0.6)}},
	{"n": 38, "tanda": "G", "titulo": "Cueva mineral",
		"suelo": {"base": 3, "alt": "lajas", "escala_alt": 9.2, "color_alt": Color(0.21, 0.215, 0.23), "polvo_juntas": 0.7,
			"color_arena": Color(0.48, 0.46, 0.44), "rugosidad": 0.9},
		"extras": {"ssao": true, "sin_plantas": true, "cristales": true, "lajas_vol": true}},
	{"n": 39, "tanda": "G", "titulo": "Cueva húmeda antigua",
		"suelo": {"base": 3, "alt": "erosionada", "escala_alt": 6.9, "color_alt": Color(0.165, 0.17, 0.16), "musgo": 1.0, "humedad_agua": 2.0,
			"charcos": 0.5, "rugosidad": 0.75},
		"extras": {"ssao": true, "enterrar": true, "piedras_pie": true, "paredes": Color(0.72, 0.80, 0.74)}},
	{"n": 40, "tanda": "G", "titulo": "Cueva pintada y simplificada",
		"suelo": {"base": 1, "contraste_tex": 0.3, "posterizar": 3.0, "normal_fuerza": 0.1, "saturacion": 0.5, "quitar_naranja": 1.0,
			"grietas": 0.7, "tinte": Vector3(1.05, 1.0, 0.92), "rugosidad": 1.0, "especular": 0.0},
		"extras": {"ssao": true, "centro_libre": true, "paredes": Color(0.82, 0.8, 0.78)}},
	# --- H · FINALISTAS (4/12, tras analizar las 40): lo que funcionó junto. Lo común: suelo MÁS CLARO que los muros (el valor separa suelo y
	# pared, como en la referencia), muros oscurecidos, textura tranquila de poco contraste, sin manchas naranjas, ambiente frío poco saturado y
	# antorchas cálidas (34), sombras de contacto (25), piedrecitas al pie y rocas hundidas (26, 27); musgo y humedad solo en poca cantidad.
	{"n": 41, "tanda": "H", "titulo": "Finalista 1 · Roca suave clara", "luz": "calida_fria",
		"suelo": {"base": 3, "alt": "continua", "escala_alt": 11.5, "color_alt": Color(0.37, 0.365, 0.35), "arena_borde": 1.0,
			"color_arena": Color(0.47, 0.42, 0.35), "humedad_agua": 0.8, "rugosidad": 0.95, "especular": 0.2},
		"extras": {"ssao": true, "piedras_pie": true, "enterrar": true, "paredes": Color(0.86, 0.86, 0.88)}},
	{"n": 42, "tanda": "H", "titulo": "Finalista 2 · Piedra erosionada fría", "luz": "calida_fria",
		"suelo": {"base": 3, "alt": "erosionada", "escala_alt": 9.2, "color_alt": Color(0.31, 0.32, 0.34), "humedad_agua": 1.0, "rugosidad": 0.9, "especular": 0.25},
		"extras": {"ssao": true, "piedras_pie": true, "enterrar": true, "paredes": Color(0.84, 0.84, 0.86)}},
	{"n": 43, "tanda": "H", "titulo": "Finalista 3 · Tierra de cuento clara", "luz": "calida_fria",
		"suelo": {"base": 2, "brillo": 1.5, "saturacion": 0.55, "contraste_tex": 0.45, "escala": 9.2, "normal_fuerza": 0.4, "grietas": 0.4,
			"rugosidad": 1.0, "especular": 0.1, "humedad_agua": 0.8},
		"extras": {"ssao": true, "piedras_pie": true, "enterrar": true, "paredes": Color(0.8, 0.8, 0.84)}},
	{"n": 44, "tanda": "H", "titulo": "Finalista 4 · Roca del pack, limpia", "luz": "calida_fria",
		"suelo": {"base": 1, "quitar_naranja": 1.0, "contraste_tex": 0.5, "escala": 9.2, "saturacion": 0.4, "tinte": Vector3(1.06, 1.0, 0.92),
			"brillo": 1.6, "grava_pared": 0.7, "normal_fuerza": 0.6, "rugosidad": 0.95, "especular": 0.2},
		"extras": {"ssao": true, "piedras_pie": true, "enterrar": true, "paredes": Color(0.86, 0.86, 0.88)}},
	{"n": 45, "tanda": "H", "titulo": "Finalista 5 · Mineral: brillan los cristales", "luz": 0,
		"suelo": {"base": 3, "alt": "erosionada", "escala_alt": 9.2, "color_alt": Color(0.24, 0.25, 0.28), "polvo_juntas": 0.3,
			"color_arena": Color(0.42, 0.42, 0.44), "rugosidad": 0.85, "especular": 0.35},
		"extras": {"ssao": true, "sin_plantas": true, "cristales": true, "enterrar": true, "paredes": Color(0.82, 0.83, 0.88)}},
	# --- I · sobre la 43 (Pablo, 4/12: «vamos a probar con 43, desde la 43 integra» seis cosas, en este orden). Cada una HEREDA la anterior,
	# así la lámina enseña cómo se va sumando. «hereda» = nº de prueba cuya suelo/extras/luz se toman primero.
	{"n": 46, "tanda": "I", "hereda": 43, "titulo": "43 + 1 · Pie de las paredes integrado",
		"suelo": {"pie_pared": 1.8, "pie_rincon": 1.6, "color_pie": Color(0.11, 0.08, 0.055)}, "extras": {"pie_pared": true}},
	{"n": 47, "tanda": "I", "hereda": 46, "titulo": "+ 2 · Objetos asentados (contacto y enterrados)",
		"extras": {"sombras_blob": true, "ssao_fuerte": true}},
	{"n": 48, "tanda": "I", "hereda": 47, "titulo": "+ 3 · Zonas amplias (paso claro, rincón húmedo, tierra cálida)",
		"suelo": {"zona_paso": 1.0, "zona_humeda": 1.0, "zona_calida": 1.0}},
	{"n": 49, "tanda": "I", "hereda": 48, "titulo": "+ 4 · Orilla húmeda estrecha y piedras sumergidas",
		"suelo": {"humedad_agua": 0.0, "orilla": 0.55}, "extras": {"orilla_piedras": true}},
	{"n": 50, "tanda": "I", "hereda": 49, "titulo": "+ 5 · Musgo y tierra húmeda bajo las plantas",
		"suelo": {"veg_suelo": 1.0}},
	{"n": 51, "tanda": "I", "hereda": 50, "titulo": "+ 6 · Lajas semienterradas junto a las paredes",
		"extras": {"lajas_pared": true}},
	# --- J · tercera ronda (Pablo, 4/12, tras las láminas marcadas): tres comparaciones sobre la 43, cada una sobre la anterior, y la orilla aparte.
	{"n": 52, "tanda": "J", "hereda": 43, "titulo": "43 + contactos corregidos + lajas más enterradas",
		"extras": {"sombras_base": true, "ssao_base": true, "lajas_hundidas": true}},
	{"n": 53, "tanda": "J", "hereda": 52, "titulo": "+ acumulaciones pardas estrechas junto a algunos muros",
		"suelo": {"pie_pared": 0.9, "pie_rincon": 0.7, "color_pie": Color(0.19, 0.145, 0.10), "pie_tramos": 0.5}, "extras": {"pie_frag": true}},
	{"n": 54, "tanda": "J", "hereda": 53, "titulo": "+ humedad y musgo en tres lugares concretos",
		"suelo": {"humedas": 1.0}, "extras": {"zonas_humedas": true}},
	{"n": 55, "tanda": "J", "hereda": 54, "titulo": "+ orilla interrumpida y rocas en el canto del agua",
		"suelo": {"humedad_agua": 0.0, "orilla": 0.5, "orilla_tramos": 0.5}, "extras": {"orilla_rocas": true}},
	# --- K · cuarta ronda (Pablo, 4/12, sobre la 55): orilla sin manchas negras, piedras tumbadas y un tramo de canto distinto para comparar.
	{"n": 56, "tanda": "K", "hereda": 55, "titulo": "55 + orilla continua y suave + piedras tumbadas y hundidas",
		"suelo": {"orilla": 0.0, "orilla_tramos": 0.0, "orilla_suave": 0.9}, "extras": {"orilla_rocas": false, "piedras_tumbadas": true}},
	{"n": 57, "tanda": "K", "hereda": 56, "titulo": "56 + escalón de roca en un tramo del canto", "extras": {"tramo_escalon": true}},
	{"n": 58, "tanda": "K", "hereda": 56, "titulo": "56 + rampa de roca (pendiente tendida) en el mismo tramo", "extras": {"tramo_rampa": true}},
	# 4/12: Pablo elige la rampa (58) → rampas en varios tramos de la orilla.
	{"n": 59, "tanda": "K", "hereda": 56, "titulo": "56 + rampas de roca en varios tramos de la orilla", "extras": {"rampas_orilla": true}},
]

## Piezas que cuentan como «roca grande» (26, 27) y como planta (38: menos vegetación).
const ROCAS: Array = ["lost_stalagmite", "lost_stonecolumn", "lost_stonearray", "lost_totemrock", "lost_hex_a", "lost_hex_c", "lost_hex_e", "roca_",
	"estalagmitas_", "shd_rock_", "shd_forestrock_0", "pn_fantasyforest_mossyrock", "lost_crystal_"]
const PLANTAS: Array = ["fern", "mushroom", "grass", "clump", "plant", "flower", "clover", "ivy", "musgo", "helecho", "setas", "tinderfungus",
	"roundleaf", "groundcover", "bush"]
const PIEDRITAS: Array = ["piedra_est_0", "piedra_est_1", "rocas_pequenas", "piedras", "shd_forestrock_scatter_01"]
const CRISTALES: Array = ["lost_crystal_blue_a", "lost_crystal_blue_b", "lost_crystal_blue_c", "lost_singlecrystal_blue_a", "lost_hex_c"]

var listo: bool = false
var actual: int = 0
var _r: Node = null               ## las reglas (cueva_terrafina_luz.gd)
var _m: Node3D = null
var _mat: ShaderMaterial = null
var _suelos: Array = []           ## [GeometryInstance3D, material original] de lo que se tapa
var _tex_alt: Dictionary = {}     ## nombre -> [albedo, normal]
var _dist_pared: PackedFloat32Array = PackedFloat32Array()   ## por casilla (casillas a la pared más cercana)
var _densidad: PackedFloat32Array = PackedFloat32Array()     ## por casilla: fracción de pared en 5 × 5 (rincones altos)
var _ancho: int = 0
var _alto: int = 0
var _grupos: Dictionary = {}      ## extra -> Node3D con lo que se crea para él (piedras_pie, lajas_vol, cristales)
var _pos0: Dictionary = {}        ## nodo -> posición de origen (enterrar)
var _paredes: Array = []          ## MeshInstance3D de las rocas de muro (para teñirlas)
var _ssao0: Array = []
var _cam0: float = 0.0


func preparar(reglas: Node) -> void:
	_r = reglas
	_m = reglas.get_parent() as Node3D
	var env: Environment = _m.get("_env") as Environment
	_ssao0 = [env.ssao_enabled, env.ssao_intensity, env.ssao_radius, env.ssao_power, env.ssao_detail, env.ssao_light_affect]
	_cam0 = float(_m.get("_tam_camara"))
	if not _hay_tex(TEX + "lab/lajas.png"):
		push_warning("SueloLab: faltan las texturas (python tools/texturas_suelo_lab_cueva.py)")
		return
	_mat = ShaderMaterial.new()
	_mat.shader = load(SHADER) as Shader
	_mat.set_shader_parameter("t_roca", _tex(TEX + "suelo_lc_roca.png"))
	_mat.set_shader_parameter("n_roca", _tex(TEX + "suelo_lc_roca_n.png"))
	_mat.set_shader_parameter("t_tierra", _tex(TEX + "suelo_lc_tierra.png"))
	_mat.set_shader_parameter("n_tierra", _tex(TEX + "suelo_lc_tierra_n.png"))
	_mat.set_shader_parameter("t_grava", _tex(TEX + "lab/grava.png"))
	_mat.set_shader_parameter("n_grava", _tex(TEX + "lab/grava_n.png"))
	_mat.set_shader_parameter("ruido", _tex(TEX + "lab/ruido.png"))
	for nombre in ["lajas", "continua", "erosionada"]:
		_tex_alt[nombre] = [_tex(TEX + "lab/%s.png" % nombre), _tex(TEX + "lab/%s_n.png" % nombre)]
	_mascara()
	_mascara_veg()
	_mascara_humeda()
	# Lo que lleva el material del suelo de la maqueta se tapa con el de laboratorio.
	var suelo: Material = _m.get("_mat_suelo") as Material
	for g in _m.find_children("*", "GeometryInstance3D", true, false):
		var gi: GeometryInstance3D = g as GeometryInstance3D
		var mesh: Mesh = null
		if gi is MeshInstance3D:
			mesh = (gi as MeshInstance3D).mesh
		elif gi is MultiMeshInstance3D and (gi as MultiMeshInstance3D).multimesh != null:
			mesh = (gi as MultiMeshInstance3D).multimesh.mesh
		var usa: bool = gi.material_override == suelo
		if not usa and mesh != null:
			for s in range(mesh.get_surface_count()):
				if mesh.surface_get_material(s) == suelo or (gi is MeshInstance3D and (gi as MeshInstance3D).get_surface_override_material(s) == suelo):
					usa = true
		if usa:
			_suelos.append([gi, gi.material_override])
			gi.material_override = _mat
	print("SueloLab: %d mallas de suelo tapadas" % _suelos.size())
	# Rocas de muro (las del modo homogéneo), para teñirlas.
	var de_atrezo: Dictionary = {}
	for a in _r.get("atrezo"):
		de_atrezo[a[0]] = true
	for n in (_m.get("_props") as Node3D).get_children():
		var f: String = (n as Node).scene_file_path
		if not de_atrezo.has(n) and (f.ends_with("lost_stonearray_c.tscn") or f.ends_with("lost_totemrock_a.tscn")):
			for mi in n.find_children("*", "MeshInstance3D", true, false):
				_paredes.append(mi)
	listo = true
	aplicar(indice(PRUEBA_INICIAL))


## 22/12/2026: ¿existe la textura, como recurso importado (build: el PNG suelto no va en el .pck) o como archivo suelto (editor)?
static func _hay_tex(ruta: String) -> bool:
	return ResourceLoader.exists(ruta) or FileAccess.file_exists(ruta)


## 22/12/2026: la imagen se saca del recurso importado (vale en la build) y, si no, del archivo suelto. Los .import llevan
## mipmaps/generate=false y no se tocan (son del repo de Pablo): los mipmaps se generan aquí, o el suelo parpadea.
static func _imagen_tex(ruta: String) -> Image:
	var img: Image = null
	if ResourceLoader.exists(ruta):
		var t: Texture2D = load(ruta) as Texture2D
		if t != null:
			img = t.get_image()
			if img != null and img.is_compressed():
				img.decompress()
	if img == null:
		img = Image.load_from_file(ProjectSettings.globalize_path(ruta))
	return img


func _tex(ruta: String) -> Texture2D:
	var img: Image = _imagen_tex(ruta)
	if img == null:
		push_warning("SueloLab: no se pudo cargar la textura " + ruta)
		return null
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)


## Máscara (4 px por casilla): R distancia a la pared, G distancia al agua (0-4 casillas), B tierra pisada «g».
func _mascara() -> void:
	var mapa: PackedStringArray = _m.get("_mapa")
	_alto = mapa.size()
	_ancho = 0
	for f in mapa:
		_ancho = maxi(_ancho, String(f).length())
	var P: int = 4
	var w: int = _ancho * P
	var h: int = _alto * P
	var dp := PackedFloat32Array()
	var da := PackedFloat32Array()
	dp.resize(w * h)
	da.resize(w * h)
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	for y in range(h):
		for x in range(w):
			var fila: String = String(mapa[y / P])
			var l: String = fila[x / P] if x / P < fila.length() else "#"
			dp[y * w + x] = 0.0 if l == "#" or l == " " else 1e6
			da[y * w + x] = 0.0 if l == "~" else 1e6
	_chaflan(dp, w, h)
	_chaflan(da, w, h)
	# Densidad de pared por casilla (fracción de `#` en 5 × 5): alta en rincones y entre rocas; se interpola entre centros de casilla.
	_densidad.resize(_ancho * _alto)
	for cy in range(_alto):
		for cx in range(_ancho):
			var nw: int = 0
			for j in range(-2, 3):
				for i in range(-2, 3):
					var qy: int = cy + j
					var qx: int = cx + i
					var lq: String = "#"
					if qy >= 0 and qy < _alto and qx >= 0 and qx < String(mapa[qy]).length():
						lq = String(mapa[qy])[qx]
					if lq == "#" or lq == " ":
						nw += 1
			_densidad[cy * _ancho + cx] = float(nw) / 25.0
	for y in range(h):
		for x in range(w):
			var fila2: String = String(mapa[y / P])
			var l2: String = fila2[x / P] if x / P < fila2.length() else "#"
			var den: float = _densidad_en((float(x) + 0.5) / float(P), (float(y) + 0.5) / float(P))
			img.set_pixel(x, y, Color(clampf(dp[y * w + x] / (4.0 * P), 0, 1), clampf(da[y * w + x] / (4.0 * P), 0, 1), 1.0 if l2 == "g" else 0.0, den))
	_dist_pared.resize(_ancho * _alto)
	for cy in range(_alto):
		for cx in range(_ancho):
			_dist_pared[cy * _ancho + cx] = dp[(cy * P + P / 2) * w + cx * P + P / 2] / float(P)
	var t := ImageTexture.create_from_image(img)
	_mat.set_shader_parameter("mascara", t)
	_mat.set_shader_parameter("mascara_rect", Vector4(0, 0, float(_ancho) * S, float(_alto) * S))


## Densidad de pared interpolada en un punto en casillas (con decimales).
func _densidad_en(fx: float, fy: float) -> float:
	var x0: int = clampi(int(floor(fx - 0.5)), 0, _ancho - 1)
	var y0: int = clampi(int(floor(fy - 0.5)), 0, _alto - 1)
	var x1: int = mini(x0 + 1, _ancho - 1)
	var y1: int = mini(y0 + 1, _alto - 1)
	var tx: float = clampf(fx - 0.5 - float(x0), 0, 1)
	var ty: float = clampf(fy - 0.5 - float(y0), 0, 1)
	var a: float = lerpf(_densidad[y0 * _ancho + x0], _densidad[y0 * _ancho + x1], tx)
	var b: float = lerpf(_densidad[y1 * _ancho + x0], _densidad[y1 * _ancho + x1], tx)
	return lerpf(a, b, ty)


func densidad(c: Vector2i) -> float:
	if c.x < 0 or c.y < 0 or c.x >= _ancho or c.y >= _alto:
		return 1.0
	return _densidad[c.y * _ancho + c.x]


## 5: máscara de vegetación (8 px por casilla): una mancha irregular alrededor de cada planta del atrezo.
func _mascara_veg() -> void:
	var P: int = 8
	var w: int = _ancho * P
	var h: int = _alto * P
	var acc := PackedFloat32Array()
	acc.resize(w * h)
	var px_u: float = float(P) / S
	var rng := RandomNumberGenerator.new()
	rng.seed = 50
	for a in _r.get("atrezo"):
		if not _es(String(a[1]), PLANTAS) or String(a[1]).contains("flower"):
			continue
		var nd: Node3D = a[0] as Node3D
		var cx: float = nd.global_position.x * px_u
		var cz: float = nd.global_position.z * px_u
		var radio: float = (0.8 + rng.randf() * 0.5) * px_u
		var r2: int = int(ceil(radio * 1.6))
		for j in range(-r2, r2 + 1):
			for i in range(-r2, r2 + 1):
				var x: int = int(cx) + i
				var y: int = int(cz) + j
				if x < 0 or y < 0 or x >= w or y >= h:
					continue
				var d: float = Vector2(float(i), float(j)).length() / radio
				acc[y * w + x] = maxf(acc[y * w + x], clampf(1.0 - d * d * 0.6, 0.0, 1.0))
	var img := Image.create(w, h, false, Image.FORMAT_L8)
	for y in range(h):
		for x in range(w):
			img.set_pixel(x, y, Color(acc[y * w + x], 0, 0))
	_mat.set_shader_parameter("mascara_veg", ImageTexture.create_from_image(img))


## Distancia en dos pasadas (chaflán 1 / 1,41).
func _chaflan(d: PackedFloat32Array, w: int, h: int) -> void:
	for y in range(h):
		for x in range(w):
			var i: int = y * w + x
			var v: float = d[i]
			if x > 0: v = minf(v, d[i - 1] + 1.0)
			if y > 0: v = minf(v, d[i - w] + 1.0)
			if x > 0 and y > 0: v = minf(v, d[i - w - 1] + 1.414)
			if x < w - 1 and y > 0: v = minf(v, d[i - w + 1] + 1.414)
			d[i] = v
	for y in range(h - 1, -1, -1):
		for x in range(w - 1, -1, -1):
			var i: int = y * w + x
			var v: float = d[i]
			if x < w - 1: v = minf(v, d[i + 1] + 1.0)
			if y < h - 1: v = minf(v, d[i + w] + 1.0)
			if x < w - 1 and y < h - 1: v = minf(v, d[i + w + 1] + 1.414)
			if x > 0 and y < h - 1: v = minf(v, d[i + w - 1] + 1.414)
			d[i] = v


func dist_pared(c: Vector2i) -> float:
	if c.x < 0 or c.y < 0 or c.x >= _ancho or c.y >= _alto:
		return 0.0
	return _dist_pared[c.y * _ancho + c.x]


func indice(n: int) -> int:
	for i in range(PRUEBAS.size()):
		if int(PRUEBAS[i]["n"]) == n:
			return i
	return 0


func titulo(i: int) -> String:
	var p: Dictionary = PRUEBAS[i]
	return "%s%d · %s" % [("" if String(p["tanda"]) == "" else String(p["tanda"]) + " · "), int(p["n"]), String(p["titulo"])]


func aplicar(i: int) -> void:
	if not listo:
		return
	actual = posmod(i, PRUEBAS.size())
	var p: Dictionary = _resolver(PRUEBAS[actual])
	# --- suelo ---
	var s: Dictionary = BASE.duplicate()
	s.merge(p.get("suelo", {}), true)
	for k in s:
		if k == "alt":
			continue
		_mat.set_shader_parameter(k, s[k])
	var alt: Array = _tex_alt.get(String(s["alt"]), _tex_alt["lajas"])
	_mat.set_shader_parameter("t_alt", alt[0])
	_mat.set_shader_parameter("n_alt", alt[1])
	# --- luz ---
	var luz = p.get("luz", 0)
	if luz is String:
		_r.call("poner_luz_dict", LUZ_NEUTRA if luz == "neutra" else LUZ_CALIDA_FRIA)
	else:
		_r.call("poner_luz", int(luz))
	# --- extras (primero se deshace todo) ---
	var e: Dictionary = p.get("extras", {})
	_ssao(bool(e.get("ssao", false)))
	_ver_grupo("piedras_pie", bool(e.get("piedras_pie", false)))
	_ver_grupo("lajas_vol", bool(e.get("lajas_vol", false)))
	_ver_grupo("cristales", bool(e.get("cristales", false)))
	_enterrar(bool(e.get("enterrar", false)))
	if bool(e.get("ssao_fuerte", false)):
		var env2: Environment = _m.get("_env") as Environment
		env2.ssao_intensity = 4.0
		env2.ssao_radius = 1.0
		env2.ssao_power = 2.0
		env2.ssao_detail = 1.0
	_ver_grupo("pie_pared", bool(e.get("pie_pared", false)))
	_ver_grupo("sombras_blob", bool(e.get("sombras_blob", false)))
	_ver_grupo("orilla_piedras", bool(e.get("orilla_piedras", false)))
	_ver_grupo("lajas_pared", bool(e.get("lajas_pared", false)))
	if bool(e.get("ssao_base", false)):
		var env3: Environment = _m.get("_env") as Environment      # oscuridad solo en el contacto: radio corto
		env3.ssao_intensity = 3.0
		env3.ssao_radius = 0.45
		env3.ssao_power = 2.2
		env3.ssao_detail = 0.8
	_ver_grupo("sombras_base", bool(e.get("sombras_base", false)))
	_ver_grupo("lajas_hundidas", bool(e.get("lajas_hundidas", false)))
	_ver_grupo("pie_frag", bool(e.get("pie_frag", false)))
	_ver_grupo("zonas_humedas", bool(e.get("zonas_humedas", false)))
	_ver_grupo("orilla_rocas", bool(e.get("orilla_rocas", false)))
	_ver_grupo("piedras_tumbadas", bool(e.get("piedras_tumbadas", false)))
	_ver_grupo("tramo_escalon", bool(e.get("tramo_escalon", false)))
	_ver_grupo("tramo_rampa", bool(e.get("tramo_rampa", false)))
	_ver_grupo("rampas_orilla", bool(e.get("rampas_orilla", false)))
	var centro: bool = bool(e.get("centro_libre", false))
	var sin_plantas: bool = bool(e.get("sin_plantas", false))
	for a in _r.get("atrezo"):
		var nd: Node3D = a[0] as Node3D
		if not is_instance_valid(nd):
			continue
		var id: String = String(a[1])
		var oculto: bool = (centro and dist_pared(a[2]) >= 2.0) or (sin_plantas and _es(id, PLANTAS))
		nd.visible = not oculto
	_tenir_paredes(e.get("paredes", null))
	var cam: float = float(e.get("camara", _cam0))
	_m.set("_tam_camara", cam)
	var c3: Camera3D = _m.get("_camara") as Camera3D
	if c3 != null:
		c3.size = cam
	var hud: Label = _r.get("_hud") as Label
	if hud != null:
		hud.text = "PRUEBA " + titulo(actual) + "\nAlt+→ / Alt+← pruebas de suelo · Alt+1…8 luces · Ctrl+1…7 salas"
	print("SueloLab: ", titulo(actual))


## Una prueba con «hereda» toma primero lo de la prueba de la que hereda (en cadena) y encima lo suyo.
func _resolver(p: Dictionary) -> Dictionary:
	if not p.has("hereda"):
		return p
	var padre: Dictionary = {}
	for q in PRUEBAS:
		if int(q["n"]) == int(p["hereda"]):
			padre = _resolver(q)
	var r: Dictionary = {"n": p["n"], "tanda": p["tanda"], "titulo": p["titulo"], "luz": p.get("luz", padre.get("luz", 0))}
	var s: Dictionary = (padre.get("suelo", {}) as Dictionary).duplicate()
	s.merge(p.get("suelo", {}), true)
	var e: Dictionary = (padre.get("extras", {}) as Dictionary).duplicate()
	e.merge(p.get("extras", {}), true)
	r["suelo"] = s
	r["extras"] = e
	return r


func _es(id: String, lista: Array) -> bool:
	for k in lista:
		if id.contains(String(k)):
			return true
	return false


func _ssao(si: bool) -> void:
	var env: Environment = _m.get("_env") as Environment
	if si:
		env.ssao_enabled = true
		env.ssao_intensity = 3.0
		env.ssao_radius = 1.4
		env.ssao_power = 1.6
		env.ssao_detail = 0.6
		env.ssao_light_affect = 0.35
	else:
		env.ssao_enabled = _ssao0[0]
		env.ssao_intensity = _ssao0[1]
		env.ssao_radius = _ssao0[2]
		env.ssao_power = _ssao0[3]
		env.ssao_detail = _ssao0[4]
		env.ssao_light_affect = _ssao0[5]


## Lo que se crea para un extra se crea la primera vez y después solo se enseña o se esconde.
func _ver_grupo(nombre: String, si: bool) -> void:
	if si and not _grupos.has(nombre):
		var props: Node3D = _m.get("_props") as Node3D
		var antes: int = props.get_child_count()
		call("_crear_" + nombre)
		var g := Node3D.new()
		g.name = "Lab_" + nombre
		_m.add_child(g)
		var nuevos: Array = []
		for k in range(antes, props.get_child_count()):
			nuevos.append(props.get_child(k))
		for n in nuevos:
			n.reparent(g, true)
		_grupos[nombre] = g
	if _grupos.has(nombre):
		(_grupos[nombre] as Node3D).visible = si
		if si:
			print("SueloLab: %s con %d piezas" % [nombre, (_grupos[nombre] as Node3D).get_child_count()])


func _poner(id: String, pos: Vector3, giro: float, dy: float = 0.0) -> void:
	var c := Vector2i(int(floor(pos.x / S)), int(floor(pos.z / S)))
	var centro := Vector3((float(c.x) + 0.5) * S, 0.0, (float(c.y) + 0.5) * S)
	var t := PackedStringArray(["atrezo", id, str(c.x), str(c.y), "giro=%.1f" % giro, "dx=%.3f" % (pos.x - centro.x), "dz=%.3f" % (pos.z - centro.z),
		"dy=%.3f" % dy])
	_m.call("_atrezo_del_mapa", t)


## 26: 4-6 piedrecitas alrededor de cada roca grande del atrezo y unas pocas al pie de las paredes.
func _crear_piedras_pie() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 26
	for a in _r.get("atrezo"):
		if not _es(String(a[1]), ROCAS):
			continue
		var nd: Node3D = a[0] as Node3D
		var radio: float = _radio(nd) + 0.25
		for k in range(rng.randi_range(4, 6)):
			var ang: float = rng.randf() * TAU
			var p: Vector3 = nd.global_position + Vector3(cos(ang), 0, sin(ang)) * radio * rng.randf_range(0.85, 1.25)
			_poner(PIEDRITAS[rng.randi() % PIEDRITAS.size()], p, rng.randf() * 360.0)
	for cy in range(_alto):
		for cx in range(_ancho):
			var c := Vector2i(cx, cy)
			if dist_pared(c) < 0.9 or dist_pared(c) > 1.3 or rng.randf() > 0.35:
				continue
			var p2 := Vector3((float(cx) + rng.randf()) * S, 0.0, (float(cy) + rng.randf()) * S)
			_poner(PIEDRITAS[rng.randi() % PIEDRITAS.size()], p2, rng.randf() * 360.0)


## 28: lajas de verdad (lost_flatstone) hundidas hasta que solo asoma un canto bajo, en suelo abierto.
func _crear_lajas_vol() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 28
	var puestas: Array = []
	for cy in range(_alto):
		for cx in range(_ancho):
			var c := Vector2i(cx, cy)
			if dist_pared(c) < 2.2 or rng.randf() > 0.08:
				continue
			var ok: bool = true
			for q in puestas:
				if (q as Vector2i).distance_to(c) < 6.0:
					ok = false
			if not ok:
				continue
			puestas.append(c)
			var id: String = "lost_flatstone_a" if rng.randf() < 0.6 else "lost_flatstone_b"
			var hundir: float = 1.06 if id == "lost_flatstone_a" else 1.68     # asoman ~0,15 u (lajas de 1,21 y 1,85 u de alto)
			_poner(id, Vector3((float(cx) + 0.5) * S, 0, (float(cy) + 0.5) * S), rng.randf() * 360.0, -hundir)


## 38: racimos de cristales azules junto a las paredes, separados.
func _crear_cristales() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 38
	var puestas: Array = []
	for cy in range(_alto):
		for cx in range(_ancho):
			var c := Vector2i(cx, cy)
			if dist_pared(c) > 1.3 or dist_pared(c) < 0.7 or rng.randf() > 0.12:
				continue
			var ok: bool = true
			for q in puestas:
				if (q as Vector2i).distance_to(c) < 7.0:
					ok = false
			if not ok:
				continue
			puestas.append(c)
			for k in range(3):
				var p := Vector3((float(cx) + 0.2 + rng.randf() * 0.6) * S, 0, (float(cy) + 0.2 + rng.randf() * 0.6) * S)
				_poner(CRISTALES[rng.randi() % CRISTALES.size()], p, rng.randf() * 360.0)


## --- segunda ronda sobre la 43 ---

func _letra(c: Vector2i) -> String:
	var mapa: PackedStringArray = _m.get("_mapa")
	if c.y < 0 or c.y >= mapa.size() or c.x < 0 or c.x >= String(mapa[c.y]).length():
		return "#"
	return String(mapa[c.y])[c.x]


func _suelo(c: Vector2i) -> bool:
	return _letra(c) in [".", "g", "T", "S"]


const DIRS4: Array = [Vector2i(0, -1), Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0)]
const FRAGMENTOS: Array = ["piedra_est_0", "piedra_est_1", "piedra_est_2", "rocas_pequenas", "piedras", "shd_forestrock_scatter_01", "shd_rock_03"]


## 1: fragmentos al pie de las paredes; en los rincones (densidad de pared alta) muchos más que en lo abierto.
func _crear_pie_pared() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 46
	for cy in range(_alto):
		for cx in range(_ancho):
			var c := Vector2i(cx, cy)
			if not _suelo(c):
				continue
			var paredes: Array = []
			for d in DIRS4:
				if _letra(c + d) == "#":
					paredes.append(d)
			if paredes.is_empty():
				continue
			var p: float = 0.12 + 0.75 * smoothstep(0.3, 0.62, densidad(c))
			if rng.randf() > p:
				continue
			var n: int = rng.randi_range(1, 2) + (2 if densidad(c) > 0.5 else 0)
			for k in range(n):
				var d2: Vector2i = paredes[rng.randi() % paredes.size()]
				var perp := Vector3(float(d2.y), 0, float(d2.x))
				var pos := Vector3((float(cx) + 0.5) * S, 0, (float(cy) + 0.5) * S) + Vector3(float(d2.x), 0, float(d2.y)) * S * rng.randf_range(0.12, 0.36) \
					+ perp * rng.randf_range(-0.9, 0.9)
				_poner(FRAGMENTOS[rng.randi() % FRAGMENTOS.size()], pos, rng.randf() * 360.0, -0.04)


## 2: sombra de contacto suave (Decal) bajo cada pieza de atrezo y de puzle.
func _crear_sombras_blob() -> void:
	var g := Gradient.new()
	g.set_color(0, Color(0, 0, 0, 0.8))
	g.set_color(1, Color(0, 0, 0, 0.0))
	g.add_point(0.55, Color(0, 0, 0, 0.45))
	var tex := GradientTexture2D.new()
	tex.gradient = g
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(1.0, 0.5)
	tex.width = 128
	tex.height = 128
	var nodos: Array = []
	for a in _r.get("atrezo"):
		nodos.append(a[0])
	# piezas de puzle del mapa (jarrones, cofres, braseros, placa, bloque, cristal…): se llaman como su id
	var ruta: String = HorneadorNivel.ruta_mapa(String(_m.get("nivel")))
	for linea in FileAccess.get_file_as_string(ruta).split("\n"):
		var t: PackedStringArray = linea.strip_edges().trim_prefix(";").strip_edges().split(" ", false)
		if t.size() >= 3 and t[0] == "pieza":
			var nd: Node = _m.find_child(t[1], true, false)
			if nd is Node3D:
				nodos.append(nd)
	var props: Node3D = _m.get("_props") as Node3D
	for nd2 in nodos:
		var n3: Node3D = nd2 as Node3D
		if not is_instance_valid(n3):
			continue
		var r: float = clampf(_radio(n3) * 1.15, 0.3, 1.8)
		var dec := Decal.new()
		dec.texture_albedo = tex
		dec.size = Vector3(r * 2.0, 1.0, r * 2.0)
		dec.albedo_mix = 1.0
		dec.modulate = Color(1, 1, 1, 0.7)
		dec.upper_fade = 0.3
		dec.lower_fade = 0.3
		props.add_child(dec)
		dec.global_position = Vector3(n3.global_position.x, n3.global_position.y + 0.25, n3.global_position.z)


## 4: piedras en la orilla, medio metidas en el agua.
const PIEDRAS_ORILLA: Array = ["pn_mountains_stone1", "roca_est_3", "piedra_est_2", "shd_rock_03", "shd_rock_05", "rocas_salpicadura"]
func _crear_orilla_piedras() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 49
	var puestas: Array = []
	for cy in range(_alto):
		for cx in range(_ancho):
			var c := Vector2i(cx, cy)
			if not _suelo(c):
				continue
			var agua: Array = []
			for d in DIRS4:
				if _letra(c + d) == "~":
					agua.append(d)
			if agua.is_empty() or rng.randf() > 0.3:
				continue
			var lejos: bool = true
			for q in puestas:
				if (q as Vector2i).distance_to(c) < 2.5:
					lejos = false
			if not lejos:
				continue
			puestas.append(c)
			var d2: Vector2i = agua[rng.randi() % agua.size()]
			var perp := Vector3(float(d2.y), 0, float(d2.x))
			for k in range(rng.randi_range(1, 2)):
				var pos := Vector3((float(cx) + 0.5) * S, 0, (float(cy) + 0.5) * S) + Vector3(float(d2.x), 0, float(d2.y)) * S * rng.randf_range(0.5, 0.75) \
					+ perp * rng.randf_range(-0.7, 0.7)
				_poner(PIEDRAS_ORILLA[rng.randi() % PIEDRAS_ORILLA.size()], pos, rng.randf() * 360.0, -0.3)


## 6: grupos de lajas planas semienterradas junto a alguna pared: una grande o mediana y dos o tres pequeñas.
const LAJA_GRANDE: Array = [["lost_flatstone_a", -0.85], ["lost_stair_d", -0.2]]     ## [pieza, hundir] (asoman ~0,25-0,3 u)
const LAJA_PEQUENA: Array = [["laja_piedra", 0.04], ["cuenco_piedra", 0.0]]
## Grupos puestos a mano (dentro de las vistas de la lámina: la charca y la galería) y tope de grupos en todo el mapa («unas pocas»).
## 9/12: `var` (no const) para que otra escena las dé para su mapa (cueva_terrafina_luz.gd → `lab_config`).
var LAJAS_FIJAS: Array = [Vector2i(30, 22), Vector2i(23, 16)]
const LAJAS_GRUPOS: int = 8
func _crear_lajas_pared() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 51
	var puestas: Array = []
	var candidatas: Array = LAJAS_FIJAS.duplicate()
	for cy in range(_alto):
		for cx in range(_ancho):
			candidatas.append(Vector2i(cx, cy))
	for c in candidatas:
			var cx: int = c.x
			var cy: int = c.y
			if puestas.size() >= LAJAS_GRUPOS:
				break
			if not _suelo(c) or dist_pared(c) > 1.3 or (not LAJAS_FIJAS.has(c) and rng.randf() > 0.25):
				continue
			var pared: Vector2i = Vector2i.ZERO
			for d in DIRS4:
				if _letra(c + d) == "#" and d != Vector2i(0, 1):
					pared = d
			if pared == Vector2i.ZERO:
				continue
			var lejos: bool = true
			for q in puestas:
				if (q as Vector2i).distance_to(c) < 11.0:
					lejos = false
			if not lejos:
				continue
			puestas.append(c)
			var base := Vector3((float(cx) + 0.5) * S, 0, (float(cy) + 0.5) * S) + Vector3(float(pared.x), 0, float(pared.y)) * S * 0.35
			var gr: Array = LAJA_GRANDE[rng.randi() % LAJA_GRANDE.size()]
			_poner(String(gr[0]), base, rng.randf() * 360.0, float(gr[1]))
			for k in range(rng.randi_range(2, 3)):
				var pq: Array = LAJA_PEQUENA[rng.randi() % LAJA_PEQUENA.size()]
				var ang: float = rng.randf() * TAU
				_poner(String(pq[0]), base + Vector3(cos(ang), 0, sin(ang)) * rng.randf_range(1.3, 2.0), rng.randf() * 360.0, float(pq[1]))


## --- tercera ronda (52-55) ---

var _ruido_img: Image = null

## El mismo ruido que usa el shader (lab/ruido.png), en (x, z) de mundo / escala + desfase. 0-1.
func _ruido_en(x: float, z: float, escala: float, desfase: Vector2) -> float:
	if _ruido_img == null:
		_ruido_img = _imagen_tex(TEX + "lab/ruido.png")   # 22/12/2026: también en la build
	var u: float = fposmod(x / escala + desfase.x, 1.0)
	var v: float = fposmod(z / escala + desfase.y, 1.0)
	return _ruido_img.get_pixel(int(u * (_ruido_img.get_width() - 1)), int(v * (_ruido_img.get_height() - 1))).r


## Caja de las mallas de un nodo en SU espacio (sin su giro): para la forma de la sombra de contacto.
func _caja_local(nd: Node3D) -> AABB:
	var inv: Transform3D = nd.global_transform.affine_inverse()
	var caja := AABB()
	var primero: bool = true
	for mi in nd.find_children("*", "MeshInstance3D", true, false):
		var m: MeshInstance3D = mi as MeshInstance3D
		if m.mesh == null:
			continue
		var b: AABB = (inv * m.global_transform) * m.mesh.get_aabb()
		caja = b if primero else caja.merge(b)
		primero = false
	return caja


## 52 · sombra de contacto CORREGIDA: solo en la base, con la forma (ancho y fondo) de lo que apoya, girada como el objeto, caída rápida y
## nada en lo diminuto (antes salían puntos sueltos sobre el terreno). La calca solo alcanza un palmo de alto: no sube por el objeto.
const BASE_MIN: float = 0.24          ## u: lo que tenga un apoyo menor no lleva sombra
func _crear_sombras_base() -> void:
	var g := Gradient.new()
	g.set_color(0, Color(0, 0, 0, 0.9))
	g.set_color(1, Color(0, 0, 0, 0.0))
	g.add_point(0.32, Color(0, 0, 0, 0.55))
	g.add_point(0.62, Color(0, 0, 0, 0.0))
	var tex := GradientTexture2D.new()
	tex.gradient = g
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(1.0, 0.5)
	tex.width = 128
	tex.height = 128
	var nodos: Array = []
	for a in _r.get("atrezo"):
		nodos.append(a[0])
	var ruta: String = HorneadorNivel.ruta_mapa(String(_m.get("nivel")))
	for linea in FileAccess.get_file_as_string(ruta).split("\n"):
		var t: PackedStringArray = linea.strip_edges().trim_prefix(";").strip_edges().split(" ", false)
		if t.size() >= 3 and t[0] == "pieza":
			var nd: Node = _m.find_child(t[1], true, false)
			if nd is Node3D:
				nodos.append(nd)
	var props: Node3D = _m.get("_props") as Node3D
	for nd2 in nodos:
		var n3: Node3D = nd2 as Node3D
		if not is_instance_valid(n3) or not n3.visible:
			continue
		var caja: AABB = _caja_local(n3)
		var sx: float = minf(caja.size.x * n3.scale.x, 3.0)
		var sz: float = minf(caja.size.z * n3.scale.z, 3.0)
		if maxf(sx, sz) < BASE_MIN * 2.0 or caja.size.y < 0.08:
			continue
		var dec := Decal.new()
		dec.texture_albedo = tex
		dec.size = Vector3(sx * 1.25, 0.5, sz * 1.25)
		dec.albedo_mix = 1.0
		dec.modulate = Color(1, 1, 1, 0.8)
		dec.upper_fade = 0.6
		dec.lower_fade = 0.3
		props.add_child(dec)
		var centro: Vector3 = n3.global_transform * caja.get_center()
		dec.global_transform = Transform3D(Basis(Vector3.UP, n3.global_rotation.y), Vector3(centro.x, n3.global_position.y + 0.12, centro.z))


## 52 · lajas MÁS enterradas: inclinadas (asoma un canto, el resto bajo tierra), de tamaños y giros distintos y sin solaparse.
const LAJAS_H: Array = [["lost_flatstone_a", 1.21], ["lost_flatstone_b", 1.85], ["lost_stair_d", 0.51], ["laja_piedra", 0.1], ["cuenco_piedra", 0.13]]
func _crear_lajas_hundidas() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 52
	var props: Node3D = _m.get("_props") as Node3D
	var puestas: Array = []
	var candidatas: Array = LAJAS_FIJAS.duplicate()
	for cy in range(_alto):
		for cx in range(_ancho):
			candidatas.append(Vector2i(cx, cy))
	for c in candidatas:
		if puestas.size() >= 6:
			break
		if not _suelo(c) or dist_pared(c) > 1.3 or (not LAJAS_FIJAS.has(c) and rng.randf() > 0.2):
			continue
		var pared: Vector2i = Vector2i.ZERO
		for d in DIRS4:
			if _letra(c + d) == "#" and d != Vector2i(0, 1):
				pared = d
		if pared == Vector2i.ZERO:
			continue
		var lejos: bool = true
		for q in puestas:
			if (q as Vector2i).distance_to(c) < 11.0:
				lejos = false
		if not lejos:
			continue
		puestas.append(c)
		var base := Vector3((float(c.x) + 0.5) * S, 0, (float(c.y) + 0.5) * S) + Vector3(float(pared.x), 0, float(pared.y)) * S * 0.3
		var piezas: Array = [LAJAS_H[rng.randi() % 3], LAJAS_H[3 + rng.randi() % 2], LAJAS_H[3 + rng.randi() % 2]]
		var usadas: Array = []
		for k in range(piezas.size()):
			var pz: Array = piezas[k]
			var pos: Vector3 = base
			if k > 0:
				for intento in range(12):
					var ang: float = rng.randf() * TAU
					pos = base + Vector3(cos(ang), 0, sin(ang)) * rng.randf_range(1.8, 2.6)
					var libre: bool = true
					for p0 in usadas:
						if (p0 as Vector3).distance_to(pos) < 1.4:
							libre = false
					if libre:
						break
			usadas.append(pos)
			var alto: float = float(pz[1])
			var asoma: float = rng.randf_range(0.08, 0.2) if alto > 0.3 else 0.03
			var antes: int = props.get_child_count()
			_poner(String(pz[0]), pos, rng.randf() * 360.0, asoma - alto)
			if props.get_child_count() > antes and alto > 0.3:
				var nd: Node3D = props.get_child(props.get_child_count() - 1) as Node3D
				var eje := Vector3(rng.randf_range(-1, 1), 0, rng.randf_range(-1, 1)).normalized()
				nd.global_transform.basis = Basis(eje, deg_to_rad(rng.randf_range(5.0, 12.0))) * nd.global_transform.basis


## 53 · fragmentos SOLO en los tramos con tierra acumulada (el mismo ruido que `pie_tramos` del shader), pegados a la roca.
func _crear_pie_frag() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 53
	for cy in range(_alto):
		for cx in range(_ancho):
			var c := Vector2i(cx, cy)
			if not _suelo(c):
				continue
			var paredes: Array = []
			for d in DIRS4:
				if _letra(c + d) == "#":
					paredes.append(d)
			if paredes.is_empty():
				continue
			var d2: Vector2i = paredes[rng.randi() % paredes.size()]
			var pos := Vector3((float(cx) + 0.5) * S, 0, (float(cy) + 0.5) * S) + Vector3(float(d2.x), 0, float(d2.y)) * S * 0.34
			if _ruido_en(pos.x, pos.z, 16.0, Vector2(0.41, 0.13)) < 0.5 or rng.randf() > 0.55:
				continue
			var perp := Vector3(float(d2.y), 0, float(d2.x))
			for k in range(rng.randi_range(2, 4)):
				_poner(FRAGMENTOS[rng.randi() % FRAGMENTOS.size()], pos + perp * rng.randf_range(-0.9, 0.9) + Vector3(float(d2.x), 0, float(d2.y)) * rng.randf_range(-0.1, 0.2),
					rng.randf() * 360.0, -0.05)


## 54 · tres zonas húmedas CONCRETAS, con causa: [centro (casillas), semiejes (casillas), giro (grados), plantas que nacen dentro].
var ZONAS_HUMEDAS: Array = [
	[Vector2(30.2, 23.0), Vector2(0.9, 1.9), 0.0, ["lost_fern_a", "helechos_cueva", "lost_wallgrassclump_a", "lost_wallgrassclump_c", "lost_smallmushrooms_a"]],   # rincón de la charca, contra el muro
	[Vector2(24.6, 24.2), Vector2(2.3, 0.8), 0.0, ["lost_wallgrassclump_b", "lost_roundleaf_cluster", "lost_smallmushrooms_b", "lost_groundmushrooms_a"]],          # junto a la orilla
	[Vector2(19.8, 12.7), Vector2(1.8, 0.75), 25.0, ["lost_fern_a", "shd_fern_01", "lost_smallmushrooms_c", "lost_wallgrassclump_a"]],                          # grieta junto al pozo de la galería
]
func _mascara_humeda() -> void:
	var P: int = 8
	var w: int = _ancho * P
	var h: int = _alto * P
	var img := Image.create(w, h, false, Image.FORMAT_L8)
	for z in ZONAS_HUMEDAS:
		var c: Vector2 = z[0]
		var r: Vector2 = z[1]
		var giro: float = deg_to_rad(float(z[2]))
		var x0: int = int((c.x - 3.0) * P)
		var y0: int = int((c.y - 3.0) * P)
		for y in range(maxi(y0, 0), mini(y0 + 6 * P, h)):
			for x in range(maxi(x0, 0), mini(x0 + 6 * P, w)):
				var p := Vector2((float(x) + 0.5) / P, (float(y) + 0.5) / P) - c
				p = p.rotated(-giro)
				var d: float = Vector2(p.x / r.x, p.y / r.y).length()
				var ruido: float = _ruido_en(p.x * S, p.y * S, 3.0, Vector2(0.2, 0.6)) - 0.5
				var v: float = clampf(1.0 - d + ruido * 0.6, 0.0, 1.0)
				img.set_pixel(x, y, Color(maxf(v, img.get_pixel(x, y).r), 0, 0))
	_mat.set_shader_parameter("mascara_humeda", ImageTexture.create_from_image(img))


func _crear_zonas_humedas() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 54
	for z in ZONAS_HUMEDAS:
		var c: Vector2 = z[0]
		var r: Vector2 = z[1]
		var giro: float = deg_to_rad(float(z[2]))
		var plantas: Array = z[3]
		for k in range(rng.randi_range(6, 9)):
			var p := Vector2(rng.randf_range(-1, 1) * r.x, rng.randf_range(-1, 1) * r.y) * 0.8
			if Vector2(p.x / r.x, p.y / r.y).length() > 0.85:
				continue
			p = p.rotated(giro) + c
			_poner(String(plantas[rng.randi() % plantas.size()]), Vector3(p.x * S, 0, p.y * S), rng.randf() * 360.0)


## 55 · rocas EN el canto del agua (mitad dentro, mitad fuera): rompen el borde azul vertical y continuo.
const ROCAS_CANTO: Array = ["roca_est_0", "roca_est_1", "roca_est_2", "roca_est_3", "shd_rock_05"]     ## sin pn_meadows_stone2: sale verde lima
func _crear_orilla_rocas() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 55
	var puestas: Array = []
	for cy in range(_alto):
		for cx in range(_ancho):
			var c := Vector2i(cx, cy)
			if not _suelo(c):
				continue
			var agua: Array = []
			for d in DIRS4:
				if _letra(c + d) == "~":
					agua.append(d)
			if agua.is_empty() or rng.randf() > 0.45:
				continue
			var lejos: bool = true
			for q in puestas:
				if (q as Vector2i).distance_to(c) < 2.0:
					lejos = false
			if not lejos:
				continue
			puestas.append(c)
			var d2: Vector2i = agua[rng.randi() % agua.size()]
			var perp := Vector3(float(d2.y), 0, float(d2.x))
			var pos := Vector3((float(cx) + 0.5) * S, 0, (float(cy) + 0.5) * S) + Vector3(float(d2.x), 0, float(d2.y)) * S * 0.5 + perp * rng.randf_range(-0.8, 0.8)
			_poner(ROCAS_CANTO[rng.randi() % ROCAS_CANTO.size()], pos, rng.randf() * 360.0, -0.35)


## --- cuarta ronda (56-58): la orilla ---

## Pone una pieza y la inclina `grados` alrededor de `eje` (horizontal, en mundo) sobre su propio origen.
func _poner_inclinado(id: String, pos: Vector3, giro: float, dy: float, eje: Vector3, grados: float) -> Node3D:
	var props: Node3D = _m.get("_props") as Node3D
	var antes: int = props.get_child_count()
	_poner(id, pos, giro, dy)
	if props.get_child_count() <= antes:
		return null
	var nd: Node3D = props.get_child(props.get_child_count() - 1) as Node3D
	nd.global_transform.basis = Basis(eje.normalized(), deg_to_rad(grados)) * nd.global_transform.basis
	return nd


## 56 · piedras del borde TUMBADAS (caídas hacia el agua) y más hundidas: parte del volumen queda bajo el agua. Menos y más bajas que en la 55.
const PIEDRAS_TUMBADAS: Array = [["roca_est_1", -0.62], ["roca_est_3", -0.7], ["shd_rock_03", -0.22], ["shd_rock_05", -0.5], ["piedra_est_2", -0.12]]
func _crear_piedras_tumbadas() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 56
	var puestas: Array = []
	for cy in range(_alto):
		for cx in range(_ancho):
			var c := Vector2i(cx, cy)
			if not _suelo(c):
				continue
			var agua: Array = []
			for d in DIRS4:
				if _letra(c + d) == "~":
					agua.append(d)
			if agua.is_empty() or rng.randf() > 0.35:
				continue
			var lejos: bool = true
			for q in puestas:
				if (q as Vector2i).distance_to(c) < 2.5:
					lejos = false
			if not lejos:
				continue
			puestas.append(c)
			var d2: Vector2i = agua[rng.randi() % agua.size()]
			var hacia := Vector3(float(d2.x), 0, float(d2.y))
			var perp := Vector3(float(d2.y), 0, float(d2.x))
			var pz: Array = PIEDRAS_TUMBADAS[rng.randi() % PIEDRAS_TUMBADAS.size()]
			var pos := Vector3((float(cx) + 0.5) * S, 0, (float(cy) + 0.5) * S) + hacia * S * rng.randf_range(0.52, 0.62) + perp * rng.randf_range(-0.7, 0.7)
			# tumbada: gira 55-80° alrededor del eje paralelo al borde, cayendo hacia el agua
			_poner_inclinado(String(pz[0]), pos, rng.randf() * 360.0, float(pz[1]), perp, rng.randf_range(55.0, 80.0) * (1.0 if rng.randf() < 0.5 else -1.0))
			if rng.randf() < 0.5:     # a veces un canto pequeño al lado, casi enterrado
				_poner("piedra_est_0", pos + perp * rng.randf_range(0.5, 0.8) - hacia * 0.3, rng.randf() * 360.0, -0.1)


## 57 / 58 · UN tramo corto del canto, en la charca (la vista de cerca): el borde entre la casilla de suelo (27, 21) y el agua de (26, 21).
var TRAMO_SUELO: Vector2i = Vector2i(27, 21)
var TRAMO_HACIA: Vector2i = Vector2i(-1, 0)         ## hacia el agua
const ESCALON_HONDO: Vector2 = Vector2(0.2, 0.45)    ## u bajo la superficie del agua de la repisa y del segundo escalón


## Alturas reales del tramo: el suelo y la superficie del agua (las piezas se colocan respecto a ellas, no a ojo).
func _alturas_tramo() -> Vector2:
	var suelo_y: float = Terreno3D.y_pies(TRAMO_SUELO)
	var agua_y: float = Terreno3D.superficie_agua(TRAMO_SUELO + TRAMO_HACIA)
	print("SueloLab: tramo del canto: suelo %.2f u, agua %.2f u (%.2f bajo el suelo)" % [suelo_y, agua_y, suelo_y - agua_y])
	return Vector2(suelo_y, agua_y)


## 57 · escalón de roca: una losa como repisa justo por encima del agua, pegada al canto, y otra un poco más baja, a ras del agua, más
## adentro. Tapan el canto en ese tramo y bajan del suelo al agua en dos saltos.
func _crear_tramo_escalon() -> void:
	var h: Vector2 = _alturas_tramo()
	var hacia := Vector3(float(TRAMO_HACIA.x), 0, float(TRAMO_HACIA.y))
	var borde := Vector3((float(TRAMO_SUELO.x) + 0.5) * S, 0, (float(TRAMO_SUELO.y) + 0.5) * S) + hacia * S * 0.5
	var giro: float = 90.0 if TRAMO_HACIA.y == 0 else 0.0     # lo largo de la losa (3,74 u) a lo largo del borde
	var salto: float = h.x - h.y
	# lost_stair_d mide 0,51 u de alto y 2,26 de fondo: el centro, a medio fondo del borde hacia el agua
	# el agua está casi a ras de suelo (0,04 u): el «canto azul» es la pared de tierra bajo el agua. La repisa va 0,2 u bajo la superficie
	# (se ve a través del agua como fondo somero) y el segundo escalón 0,45 u, más adentro.
	_poner("lost_stair_d", borde + hacia * 1.0, giro, -salto - ESCALON_HONDO.x - 0.51)
	_poner("lost_stair_d", borde + hacia * 2.4 + Vector3(0, 0, 0.5), giro + 10.0, -salto - ESCALON_HONDO.y - 0.51)
	_poner("piedra_est_2", borde - hacia * 0.3 + Vector3(0, 0, -1.5), 30.0, -0.1)
	_poner("piedra_est_0", borde + hacia * 0.8 + Vector3(0, 0, 1.2), 70.0, -salto - ESCALON_HONDO.x)
	_poner("piedra_est_1", borde + hacia * 1.3 + Vector3(0, 0, -0.9), 20.0, -salto - ESCALON_HONDO.x)


## 58 · rampa de roca: una laja grande que arranca a ras del suelo en el borde y baja, inclinada, hasta meterse en el agua.
func _crear_tramo_rampa() -> void:
	var h: Vector2 = _alturas_tramo()
	var hacia := Vector3(float(TRAMO_HACIA.x), 0, float(TRAMO_HACIA.y))
	var borde := Vector3((float(TRAMO_SUELO.x) + 0.5) * S, 0, (float(TRAMO_SUELO.y) + 0.5) * S) + hacia * S * 0.5
	var giro: float = 0.0 if TRAMO_HACIA.y == 0 else 90.0     # lo largo de la laja (7,3 u) perpendicular al borde
	var eje := Vector3(float(TRAMO_HACIA.y), 0, float(-TRAMO_HACIA.x))    # horizontal, paralelo al borde
	var grados: float = 11.0
	var medio: float = 3.65 - 0.25                             # el extremo de tierra queda 0,25 u tierra adentro del borde
	# arriba en el centro de la laja = a ras de suelo menos lo que baja en medio largo
	var dy: float = -(h.x - h.y) - 0.04 - medio * sin(deg_to_rad(grados)) - 1.21      # arriba en el borde: 0,04 u bajo el agua
	var nd: Node3D = _poner_inclinado("lost_flatstone_a", borde + hacia * medio, giro, dy, eje, grados)
	if nd != null:
		# el giro se hizo sobre la base: comprobar hacia dónde baja y darle la vuelta si sube hacia el agua
		var lejos: Vector3 = nd.global_transform * Vector3(0, 1.21, 0) + hacia * 3.0
		var cerca: Vector3 = nd.global_transform * Vector3(0, 1.21, 0) - hacia * 3.0
		if nd.global_transform.basis.y.dot(hacia) < 0.0:      # la cara de arriba tiene que mirar hacia el agua: así baja hacia ella
			nd.global_transform.basis = Basis(eje.normalized(), deg_to_rad(-2.0 * grados)) * nd.global_transform.basis
	_poner("piedra_est_1", borde - hacia * 0.9 + Vector3(0, 0, 1.8), 10.0, -0.1)
	_poner("piedra_est_0", borde - hacia * 0.6 + Vector3(0, 0, -1.9), 50.0, -0.1)


## 59 · RAMPAS EN VARIOS TRAMOS (Pablo, 4/12: elige la rampa, prueba 58). En la orilla, cada ~3-4 casillas al azar (y siempre el tramo de la 58),
## una laja que arranca a ras del agua en el borde y baja inclinada. La pieza depende de lo ancha que sea el agua en esa dirección, para que no
## asome por la orilla de enfrente: 3 casillas o más, la laja grande (7,3 u, 11°); 2 casillas, una más corta (`lost_stair_d`, 3,7 u, 15°).
const RAMPA_PROB: float = 0.5
const RAMPA_SEPARACION: float = 3.5
func _crear_rampas_orilla() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 59
	var puestas: Array = []
	var candidatas: Array = [[TRAMO_SUELO, TRAMO_HACIA]]
	for cy in range(_alto):
		for cx in range(_ancho):
			var c := Vector2i(cx, cy)
			if not _suelo(c):
				continue
			for d in DIRS4:
				if _letra(c + d) == "~":
					candidatas.append([c, d])
	for cand in candidatas:
		var c2: Vector2i = cand[0]
		var d2: Vector2i = cand[1]
		var fija: bool = c2 == TRAMO_SUELO and d2 == TRAMO_HACIA
		if not fija and rng.randf() > RAMPA_PROB:
			continue
		var lejos: bool = true
		for q in puestas:
			if (q as Vector2i).distance_to(c2) < RAMPA_SEPARACION:
				lejos = false
		if not lejos:
			continue
		var hondo: int = 0
		while hondo < 4 and _letra(c2 + d2 * (hondo + 1)) == "~":
			hondo += 1
		if hondo < 2:
			continue
		puestas.append(c2)
		_rampa_en(c2, d2, "lost_flatstone_a" if hondo >= 3 else "lost_stair_d", rng)


## Una rampa en el borde entre la casilla de suelo `c` y el agua de `c + d`.
func _rampa_en(c: Vector2i, d: Vector2i, id: String, rng: RandomNumberGenerator) -> void:
	var suelo_y: float = Terreno3D.y_pies(c)
	var agua_y: float = Terreno3D.superficie_agua(c + d)
	var hacia := Vector3(float(d.x), 0, float(d.y))
	var borde := Vector3((float(c.x) + 0.5) * S, 0, (float(c.y) + 0.5) * S) + hacia * S * 0.5
	var largo: float = 7.3 if id == "lost_flatstone_a" else 3.74
	var alto: float = 1.21 if id == "lost_flatstone_a" else 0.51
	var grados: float = (11.0 if id == "lost_flatstone_a" else 15.0) + rng.randf_range(-1.5, 1.5)
	var giro: float = (0.0 if d.y == 0 else 90.0) + rng.randf_range(-8.0, 8.0)       # lo largo de la pieza perpendicular al borde
	var eje := Vector3(float(d.y), 0, float(-d.x))
	var medio: float = largo * 0.5 - 0.25
	var dy: float = -(suelo_y - agua_y) - 0.04 - medio * sin(deg_to_rad(grados)) - alto
	var perp := Vector3(float(d.y), 0, float(d.x))
	var nd: Node3D = _poner_inclinado(id, borde + hacia * medio + perp * rng.randf_range(-0.4, 0.4), giro, dy, eje, grados)
	if nd != null and nd.global_transform.basis.y.dot(hacia) < 0.0:
		nd.global_transform.basis = Basis(eje.normalized(), deg_to_rad(-2.0 * grados)) * nd.global_transform.basis


func _radio(nd: Node3D) -> float:
	var r: float = 0.3
	for mi in nd.find_children("*", "MeshInstance3D", true, false):
		var m: MeshInstance3D = mi as MeshInstance3D
		if m.mesh != null:
			var caja: AABB = m.global_transform * m.mesh.get_aabb()
			r = maxf(r, maxf(caja.size.x, caja.size.z) * 0.5)
	return minf(r, 2.5)


func _alto_de(nd: Node3D) -> float:
	var hmax: float = 0.0
	for mi in nd.find_children("*", "MeshInstance3D", true, false):
		var m: MeshInstance3D = mi as MeshInstance3D
		if m.mesh != null:
			hmax = maxf(hmax, (m.global_transform * m.mesh.get_aabb()).size.y)
	return hmax


## 27: las rocas grandes del atrezo bajan un 22 % de su alto (no se deforman: se hunden).
func _enterrar(si: bool) -> void:
	for a in _r.get("atrezo"):
		if not _es(String(a[1]), ROCAS):
			continue
		var nd: Node3D = a[0] as Node3D
		if not _pos0.has(nd):
			_pos0[nd] = [nd.position, _alto_de(nd)]
		var p0: Vector3 = _pos0[nd][0]
		nd.position = p0 - Vector3(0, float(_pos0[nd][1]) * 0.22, 0) if si else p0


## Tinte de las rocas de muro: una capa que multiplica el color (sin tocar su material).
func _tenir_paredes(color) -> void:
	var mat: StandardMaterial3D = null
	if color is Color:
		mat = StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.blend_mode = BaseMaterial3D.BLEND_MODE_MUL
		mat.albedo_color = color
	for mi in _paredes:
		if is_instance_valid(mi):
			(mi as MeshInstance3D).material_overlay = mat


func _unhandled_input(ev: InputEvent) -> void:
	if not Repertoire.teclas_de_prueba():          # 26/12: en la demo no se cambia de suelo con Alt+flechas
		return
	var k: InputEventKey = ev as InputEventKey
	if k == null or not k.pressed or k.echo or not k.alt_pressed:
		return
	if not Repertoire.teclas_de_prueba():   # 22/12/2026: Alt+flechas cambia el suelo; fuera de la build
		return
	if k.keycode == KEY_RIGHT:
		aplicar(actual + 1)
		get_viewport().set_input_as_handled()
	elif k.keycode == KEY_LEFT:
		aplicar(actual - 1)
		get_viewport().set_input_as_handled()
