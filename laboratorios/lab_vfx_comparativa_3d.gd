extends Node3D

## LABORATORIO DE LA COMPARATIVA DE VFX (1/11, Dirección, docs/COMPARATIVA_VFX_GODOT_UNREAL_2026-11-01.md §1.4). El mapa mínimo de la prueba A:
## un plano de 20×20 m, cuatro cubos, la jugadora montada como el juego (Pj3D.cargar + set_alto, con su clip de andar) y los tres efectos de
## presentacion/vfx/efectos instanciados DIRECTAMENTE (sin pasar por el sistema de hechizos: aquí se juzga el aspecto, no la integración).
## Teclas:  1 bola de fuego · 2 muro de fuego · 3 columna de fuego · 0 diez muros a la vez (medida de fps) · X limpia ·
##          C cámara (juego → cerca 2 m → lejos 10 m) · flechas / WASD andar · H oculta el panel · F alterna un MURO de prueba a 2/3 del largo del haz (los haces F7/F9 reciben su choque: salpicadura).
##          4 PARRILLA de los 7 elementos (otra vez = figura siguiente) · 8 (integración 10/11, la tecla la querían las dos ramas): con la parrilla puesta la REHACE con los mandos
##          de ahora; sin parrilla alterna el HUMO POR REGLA (HumoRegla). Mayús+8 alterna SIEMPRE el humo por regla (también con la parrilla puesta).
##          . (punto, 11/11) CHISPAS TIPO REPO (ChispasRepo: rayo, electrificado, brasas de magma) todas sí / todas no · , (coma) un muñeco con cápsula ELECTRIFICADO y una casilla de agua electrificada.
## Prueba 2 (fuego toon, docs/PRUEBA2_VFX_TOON_2026-11-01.md): 5 muro de fuego toon · 6 columna toon · 7 bola toon · 9 diez muros toon · RePág / AvPág eligen uno de los diez mandos · + / − lo suben y bajan ·
##          Retroceso lo devuelve a su valor de origen · el panel enseña los diez con su valor (el elegido va con «>»). Valen para los muros toon que nazcan después y para el vivo.
## Mayús+F12: PORT de la demo de gas 3D de three.js (presentacion/vfx/haz_gas/, HazGas): esfera → muro → nada. Dentro: ESPACIO chorro, C cámara, O obstáculo, 1-4 calidad, ratón orbita.
##          Con el elemento en AGUA (Z, antes o con el gas puesto) es el haz de gas en MODO AGUA (10/11): se aplasta contra la esfera o el muro de prueba y se reparte en lámina.
## Ctrl+B (27/12/2026): modo CHAMÁN Y DRUIDA (laboratorios/lab_chaman_druida.gd): seta venenosa, dardo, impacto, polvo, llama del bastón, cura, sello y hojas, sello roto, escudos y aviso.
## El panel muestra fps, luces y partículas vivas (el mismo recuento que LabVfx3D._luces_y_particulas) y las teclas.
## Abrir: laboratorios/LabVfxComparativa3D.tscn y F6. Capturas: herramientas/captura_vfx_comparativa.gd.

const ESCENA_BOLA: String = "res://presentacion/vfx/efectos/BolaFuego.tscn"
const LabVientoVeneno = preload("res://laboratorios/lab_viento_veneno.gd")     ## 11/11: teclas «,» y «.» (campo de viento y nube de veneno como gas pesado)
const LabImpactosEffekseer = preload("res://laboratorios/lab_impactos_effekseer.gd")     ## 25/11: Ctrl+4..7, comparativa de impactos de ahora frente a los traducidos de Effekseer
const LabBloquesVfx = preload("res://laboratorios/lab_bloques_vfx.gd")                   ## 25/11: Ctrl+9 / Ctrl+0, galería de efectos «bloques» (veneno del chamán, explosiones, rayo, portal, decals)
const LabCastPointsVfx = preload("res://laboratorios/lab_cast_points_vfx.gd")             ## 7/12: Ctrl+P, modo CAST POINTS (apuntar, gesto por familia, marca donde nace, cámara que gira); LAB_CAST_POINTS.cmd lo abre puesto
const LabCastLibro = preload("res://laboratorios/lab_cast_libro.gd")                       ## 9/12: Ctrl+L, modo CASTEO CON LIBRO (concepto: frente, arriba, suelo); LAB_CAST_LIBRO.cmd lo abre puesto
const LabTexturasCurso = preload("res://laboratorios/lab_texturas_curso.gd")               ## 10/12: Ctrl+T, REVISIÓN de texturas del curso en fuego, agua y tierra (actual frente a candidatas)
const LabGlifoSuelo = preload("res://laboratorios/lab_glifo_suelo.gd")                   ## 26/12: Ctrl+G, trampa del glifo de Suelo: la actual frente a tres versiones (fuego y agua)
const LabChamanDruida = preload("res://laboratorios/lab_chaman_druida.gd")               ## 27/12: Ctrl+B, modo CHAMÁN Y DRUIDA
const ESCENA_MURO: String = "res://presentacion/vfx/efectos/MuroFuego.tscn"
const ESCENA_COLUMNA: String = "res://presentacion/vfx/efectos/ColumnaFuego.tscn"
const ESCENA_MURO_TOON: String = "res://presentacion/vfx/toon/MuroFuegoToon.tscn"
const ESCENA_COLUMNA_TOON: String = "res://presentacion/vfx/toon/ColumnaFuegoToon.tscn"
const ESCENA_BOLA_TOON: String = "res://presentacion/vfx/toon/BolaFuegoToon.tscn"
const RAMPAS_TOON: PackedStringArray = ["res://presentacion/vfx/toon/rampa_fuego_5.tres", "res://presentacion/vfx/toon/rampa_azul_5.tres"]
## Los diez mandos del fuego toon: [nombre del parámetro en fuego_toon.gdshader, mínimo, máximo, paso, valor de origen]. «rampa» no es un número: + / − cambian de rampa (fuego, azul).
const MANDOS_TOON: Array = [
	["fps", 2.0, 60.0, 2.0, 12.0], ["umbral", 0.0, 0.7, 0.02, 0.3], ["altura_llama", 0.2, 1.5, 0.05, 1.0], ["desplazamiento", 0.0, 1.0, 0.05, 0.5],
	["contorno", 0.0, 1.0, 0.1, 0.0], ["rampa", 0.0, 1.0, 1.0, 0.0], ["velocidad", 0.1, 6.0, 0.2, 1.4], ["escala_ruido", 2.0, 24.0, 1.0, 9.0],
	["brillo", 0.2, 3.0, 0.05, 0.86], ["erosion", 0.0, 1.0, 0.1, 0.0]]
## Prueba 3 (fuego «toy», docs/PRUEBA3_VFX_TOY_2026-11-01.md): F1 bola estática · F2 muro · F3 pilar · F4 bola en vuelo con impacto · F5 barrera · F6 diez muros toy ·
##          los mismos RePág / AvPág / + / − / Retroceso mueven los DIEZ mandos del raíz (EfectoToy) de lo que haya vivo; el panel los muestra en castellano.
const ESCENA_TOY: Dictionary = {"bola_toy": "res://presentacion/vfx/toy/BolaFuegoToy.tscn", "bola_vuelo_toy": "res://presentacion/vfx/toy/BolaFuegoToy.tscn",
	"muro_toy": "res://presentacion/vfx/toy/MuroFuegoToy.tscn", "pilar_toy": "res://presentacion/vfx/toy/PilarFuegoToy.tscn", "barrera_toy": "res://presentacion/vfx/toy/BarreraFuegoToy.tscn"}
## [propiedad de EfectoToy, mínimo, máximo, paso, valor de origen]
const MANDOS_TOY: Array = [
	["altura", 0.3, 3.0, 0.1, 1.0], ["chisporroteo", 0.0, 1.0, 0.1, 0.6], ["blandura", 0.05, 1.0, 0.05, 0.22], ["ondulacion", 0.0, 1.5, 0.1, 0.6], ["velocidad", 0.1, 4.0, 0.1, 1.0],
	["brillo", 0.3, 3.0, 0.1, 1.0], ["halo", 0.0, 3.0, 0.1, 1.0], ["tono", 0.0, 1.0, 0.1, 0.0], ["chispas", 0.0, 1.0, 0.1, 1.0], ["luz", 0.0, 4.0, 0.1, 1.0]]
const CAMARA_TOY: Dictionary = {"Barrera": [1.9, 0.9], "Pilar": [2.1, 1.7], "Muro": [1.15, 0.7]}   ## [factor de distancia, altura a la que mira]
## Fuego paramétrico (FuegoToy, rama fuego-toy-parametrico): F7 crea el FuegoToy con la figura y el tamaño de la prueba 3 y, pulsada otra vez, pasa a la figura siguiente
## (bola → muro → pilar → barrera → haz) · U / J x más / menos · I / K y más / menos · O / L z más / menos (×1,2 cada pulsación; la geometría se rehace sola) · V bola en vuelo (sí/no) ·
## F8 devuelve los ejes al tamaño de la prueba 3 · F9 prueba `desde_hechizo` con hechizos de ejemplo (bola, muro, pilar, barrera, flecha). Los diez mandos (RePág, +, −) valen también aquí.
const FIGURAS_PARAM: Array = [
	[0, "bola", Vector3(0.4, 0.4, 0.4)], [1, "muro", Vector3(3.45, 1.5, 0.3)], [2, "pilar", Vector3(0.5, 4.0, 0.5)], [3, "barrera", Vector3(1.5, 1.5, 1.5)], [4, "haz", Vector3(1.5, 0.5, 0.15)]]
const PASO_EJE: float = 1.2
## Hechizos de ejemplo de F9: [nombre, semiejes en casillas, velocidad, solidez]
const EJEMPLOS_HECHIZO: Array = [
	["bola (esfera 0,3)", Vector3(0.3, 0.3, 0.3), 0.0, 0.0], ["muro (1,5 x 0,13 de fondo)", Vector3(1.5, 0.3, 0.13), 0.0, 0.0], ["pilar (alto 1,7)", Vector3(0.2, 1.7, 0.2), 0.0, 0.0],
	["barrera (cúpula 0,65)", Vector3(0.65, 0.65, 0.65), 0.0, 1.5], ["flecha (viaja)", Vector3(0.3, 0.3, 0.3), 8.0, 0.0], ["barrera alargada (muro sólido)", Vector3(1.2, 0.5, 0.2), 0.0, 1.5], ["haz (ᛁ línea, alcance 3)", Vector3(0.3, 0.3, 0.3), 0.0, 0.0, true]]
## Carga e impacto del fuego (rama fuego-toy-carga-impacto, FuegoToy.empezar_carga / soltar / impactar_en / rebotar / terminar_sin_choque, ImpactoFuegoToy):
##   G carga completa (brillo y chispas en la mano, SIN bola; se suelta y la bola aparece con un pop, vuela 6 m y el impacto sale en una pared)
##   B impacto en la pared · N impacto en el suelo · M fin sin choque (el hechizo se agota en el aire) · R rebote (salpica en la pared y sigue)
##   P explosión de ÁREA (agua: ImpactoAguaToy.Variante.AREA, radio 1,8 m, 3,5 m delante; fuego: impacto de suelo grande) · V con un pilar / haz de F7: lo hace MORIR y renacer
##   T elige un mando de la carga · Q baja / E sube el mando elegido (tamaño inicial, curva, nº de chispas, brillo del destello, brillo de la mano, radio de las chispas, bola visible 0/1)
## [propiedad de FuegoToy, mínimo, máximo, paso, valor de origen]
##   Y recorre el estilo del impacto: C (POR DEFECTO: golpe sutil + chispas desde el impacto hacia afuera) → A (estallido cartoon, T_VFX_Ex1d) → B (bola de fuego redonda, flipbook). Se ve en la línea de ayuda.
##   Mandos (T los recorre): carga_brillo, carga_radio, carga_bola_visible (0 = no se ve la bola al cargar, 1 = crece en la mano como antes), tam_estallido y vel_flipbook (solo estilos A y B).
const MANDOS_CARGA: Array = [
	["carga_tam_inicial", 0.03, 0.6, 0.03, 0.12], ["carga_curva", 0.3, 3.0, 0.1, 0.8], ["carga_chispas", 0, 40, 4, 28], ["carga_destello", 0.0, 3.0, 0.2, 1.0],
	["carga_brillo", 0.0, 3.0, 0.2, 1.0], ["carga_radio", 0.5, 2.0, 0.1, 1.0], ["carga_bola_visible", 0, 1, 1, 0]]
## Mandos del impacto (propiedades ESTÁTICAS de ImpactoFuegoToy; valen para los impactos que nazcan después): [propiedad, mínimo, máximo, paso, valor de origen]
const MANDOS_IMPACTO: Array = [["tam_estallido", 0.5, 2.0, 0.1, 1.0], ["vel_flipbook", 0.4, 2.5, 0.1, 1.0]]
const DURACION_CARGA_LAB: float = 1.2              ## s que dura la carga hasta llenarse
const SOSTEN_CARGA_LAB: float = 0.6                ## s que se sostiene ya llena (respira) antes de soltar: el «⧖ carga» largo
const RADIO_BOLA_LAB: float = 0.4
const RADIO_BOLA_JUEGO: float = 0.12        ## 25/11: radio de la bola de fuego en vuelo del juego (el glifo «flecha»; medido con captura_vfx_en_juego): el de F4
const RADIO_AREA_LAB: float = 1.8                  ## m de radio de la explosión de área (P)
const ID_JUGADORA: String = "jugadora_intermedia"
const ALTO_JUEGO: float = 1.0
const LADO_MAPA: float = 20.0
const VEL_ANDAR: float = 3.0                       ## m/s
const VEL_BOLA: float = 8.0                        ## m/s (COMPARATIVA §0)
const ALCANCE_BOLA: float = 6.0                    ## m que vuela antes de caer al suelo
const ALTURA_MANO: float = 0.7
const DISTANCIA_EFECTO: float = 3.0                ## m delante de la jugadora donde nacen muro y columna
const VIDA_MURO: float = 4.8                       ## nacer 0,3 + vivir 4 + morir 0,5
const VIDA_COLUMNA: float = 4.8
const DIEZ_MUROS: int = 10
const TAM_CAMARA_JUEGO: float = 6.0                ## PruebaTest2.ZOOM_INICIAL
const ELEVACION_JUEGO: float = 30.0                ## 90° − inclinación 60° de PruebaTest2
const CAMARAS: PackedStringArray = ["juego", "cerca", "lejos", "libre"]
const DIST_CERCA: float = 2.0
const DIST_LEJOS: float = 10.0
const CUBOS: Array = [Vector3(4, 0.6, 3), Vector3(-5, 0.6, -2), Vector3(2, 0.6, -6), Vector3(-3, 0.6, 6)]

var camara_actual: int = 0
var ultimo_efecto: Node3D = null                   ## al que miran las cámaras cerca / lejos
var _pj: Pj3D = null
var _dir: Vector3 = Vector3(0, 0, -1)
var _cam: Camera3D = null
var _panel: Label = null
var _panel_visible: bool = true
var _efectos: Node3D = null
var _bolas: Array = []                             ## [{nodo, origen}]
var _mando_toon: int = 0                           ## el mando elegido con RePág / AvPág
var _valores_toon: Dictionary = {}
var _toy: bool = false                             ## true: los mandos son los de EfectoToy (prueba 3)
var _param = null                                  ## el FuegoToy / AguaToy vivo (F7 / F9)
var elemento: String = "fuego"                     ## «fuego», «agua», «hielo», «rayo» o «magma»: lo que crean G, B, N, M, R, F7, F9 y los ejes (Z los cicla en ese orden)
const ELEMENTOS_TOY: PackedStringArray = ["fuego", "agua", "hielo", "rayo", "magma", "viento", "tierra"]
var _param_i: int = -1                             ## figura de F7 (índice de FIGURAS_PARAM)
var _param_ej: int = 0                             ## ejemplo de hechizo de F9
var _valores_toy: Dictionary = {}                  ## propiedad -> valor actual (lo que nazca después nace con él)
var _valores_carga: Dictionary = {}                ## mandos de la carga movidos con Q / E
var _mando_carga: int = 0                          ## el elegido con T
var _muro_haz_activo: bool = false                  ## F: muro de prueba del haz puesto
var _muro_haz_nodo: Node3D = null
var _obst_esfera: bool = false                     ## F12: el obstáculo del haz es una ESFERA en vez del muro
var _masa_modo: int = 0                           ## F12: prototipo de la MASA DE FUEGO (0 apagado · 1 contra el muro · 2 contra la esfera), docs/HAZ_FUEGO_VS_DEMO_2026-11-09.md
var _masa: HazMasaVista = null
var masa_sin_lamina: bool = true                   ## con la masa se quita la salpicadura plana del toy (para juzgar la masa sola)
var _pared: Node3D = null                          ## la pared de prueba de los impactos (la crea G / B / R, la quita X)
## 19/11 (Pablo: «permite activar el personaje y las animaciones de casteo asociadas a un hechizo para revisar; permite modificar la cámara para ver mejoras o errores»).
## GESTO: con `gesto_activo` (Tab), cada figura de F7 / F8 / F9 sale como en el juego: la jugadora hace el gesto de lanzar de esa figura (el cast point de CastPoints) y el efecto
## NACE en el instante del gesto; un HAZ sostiene la mano extendida lo que dura (Hechizo.HAZ_DURA_S) y vive eso. Mayús+Tab = cámara lenta (×0,25).
## La figura → el nombre derivado que el juego le daría al hechizo (x_mano · alto · abajo · haz), APROXIMADO: el juego lo saca de la receta, no de la figura.
const GESTO_DE_FIGURA: Array = ["x_mano", "abajo", "alto", "x_mano", "haz"]      ## BOLA, MURO, PILAR, BARRERA, HAZ
const FAMILIA_DE_FIGURA: Array = ["bola", "muro", "pilar", "barrera", "haz"]      ## 7/12: la familia de CastPoints.POR_FAMILIA de cada figura (mismo orden)
const CAMARA_LENTA: float = 0.25
var gesto_activo: bool = false
var _gesto: Dictionary = {}                         ## {id, clip, a, b, t_inst, vel, sostener, hold, paso}: el gesto en curso (vacío = ninguno)
var _gesto_pendiente: Node3D = null                 ## el efecto que espera al instante del gesto para nacer
## CÁMARA LIBRE (C hasta «libre»): órbita alrededor de la jugadora. Ratón: botón derecho arrastrando gira, rueda acerca, botón central arrastrando desplaza. Teclado numérico:
## 4 / 6 giran, 8 / 2 suben y bajan, 7 / 9 acercan y alejan, 5 la devuelve a como empezó. Las flechas siguen moviendo a la jugadora.
var _orb_yaw: float = 0.0
var _orb_pitch: float = 0.45
var _orb_dist: float = 6.0
var _orb_pan: Vector3 = Vector3.ZERO
const ORB_DIST: Vector2 = Vector2(1.2, 40.0)
const ORB_GIRO_S: float = 1.6                        ## rad/s con el teclado
var camara_fija: Dictionary = {}                   ## {desde, mira}: si no está vacío, las cámaras cerca / lejos usan esto (lo usan las capturas)


func _ready() -> void:
	_montar_mapa()
	_montar_jugadora()
	_efectos = Node3D.new()
	_efectos.name = "Efectos"
	add_child(_efectos)
	_cam = Camera3D.new()
	_cam.name = "Camara"
	add_child(_cam)
	_montar_panel()
	poner_camara(0)
	if OS.get_cmdline_user_args().has(LabCastPointsVfx.ARG):
		LabCastPointsVfx.poner.call_deferred(self)          # 7/12: LAB_CAST_POINTS.cmd abre el lab con el modo de cast points puesto
	if OS.get_cmdline_user_args().has(LabCastLibro.ARG):
		LabCastLibro.poner.call_deferred(self)              # 9/12: LAB_CAST_LIBRO.cmd abre el lab con el modo de casteo con libro puesto
	if OS.get_cmdline_user_args().has("texturas-curso"):
		LabTexturasCurso.alternar.call_deferred(self)       # 10/12: LAB_TEXTURAS_CURSO.cmd abre el lab con la revisión de texturas del curso puesta
	if OS.get_cmdline_user_args().has(LabGlifoSuelo.ARG):
		LabGlifoSuelo.alternar.call_deferred(self)          # 26/12: tools/probar_glifo_suelo_vfx.cmd abre el lab con la comparativa puesta


func _montar_mapa() -> void:
	var suelo: MeshInstance3D = MeshInstance3D.new()
	suelo.name = "Suelo"
	var pm: PlaneMesh = PlaneMesh.new()
	pm.size = Vector2(LADO_MAPA, LADO_MAPA)
	suelo.mesh = pm
	var ms: StandardMaterial3D = StandardMaterial3D.new()
	ms.albedo_color = Color(0.42, 0.44, 0.4)
	ms.roughness = 0.9
	suelo.material_override = ms
	add_child(suelo)
	var mc: StandardMaterial3D = StandardMaterial3D.new()
	mc.albedo_color = Color(0.5, 0.42, 0.34)
	for i in CUBOS.size():
		var c: MeshInstance3D = MeshInstance3D.new()
		c.name = "Cubo%d" % i
		var bm: BoxMesh = BoxMesh.new()
		bm.size = Vector3(1.2, 1.2, 1.2)
		c.mesh = bm
		c.material_override = mc
		c.position = CUBOS[i]
		add_child(c)
	var sol: DirectionalLight3D = DirectionalLight3D.new()
	sol.name = "Sol"
	sol.rotation_degrees = Vector3(-50, 35, 0)
	sol.light_energy = 1.0
	sol.shadow_enabled = true
	add_child(sol)
	var we: WorldEnvironment = WorldEnvironment.new()
	we.name = "Ambiente"
	var env: Environment = Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky: Sky = Sky.new()
	sky.sky_material = ProceduralSkyMaterial.new()
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.glow_enabled = true
	env.glow_intensity = 0.35
	env.glow_bloom = 0.05
	env.glow_hdr_threshold = 1.3
	we.environment = env
	add_child(we)


## La jugadora como el juego (igual que LabJugadora3D._montar_jugadora): si no está el modelo, una cápsula.
func _montar_jugadora() -> void:
	_pj = Pj3D.new()
	_pj.name = "Jugadora"
	add_child(_pj)
	if not _pj.cargar(ID_JUGADORA):
		var cap: MeshInstance3D = MeshInstance3D.new()
		var cm: CapsuleMesh = CapsuleMesh.new()
		cm.radius = 0.25
		cm.height = 1.0
		cap.mesh = cm
		cap.position = Vector3(0, 0.5, 0)
		_pj.add_child(cap)
		return
	_pj.set_alto(ALTO_JUEGO)
	if _pj._arbol != null:
		_pj._arbol.active = false
	if _pj._ap != null:
		_pj._ap.active = true
		_clip("idle")


func _clip(rol: String) -> void:
	if _pj == null or _pj._ap == null:
		return
	var c: String = _pj.clip_de(rol)
	if c != "" and _pj._ap.current_animation != c:
		_pj._ap.play(c)


func _montar_panel() -> void:
	var capa: CanvasLayer = CanvasLayer.new()
	capa.name = "Panel"
	add_child(capa)
	_panel = Label.new()
	_panel.position = Vector2(12, 10)
	_panel.add_theme_font_size_override("font_size", 15)
	_panel.add_theme_color_override("font_color", Color(1, 1, 1))
	_panel.add_theme_color_override("font_outline_color", Color(0, 0, 0))
	_panel.add_theme_constant_override("outline_size", 4)
	capa.add_child(_panel)


func _process(delta: float) -> void:
	var cast_libro: Node = LabCastLibro.de(self)
	if cast_libro != null and String(cast_libro.get("fase")) != "quieto":
		pass                                    # 9/12: el modo de casteo con libro lleva el cuerpo (si no, _andar le pone idle en cada fotograma)
	elif _gesto.is_empty():
		_andar(delta)
	else:
		_avanzar_gesto(delta)
	_teclado_camara_libre(delta)
	_mover_bolas(delta)
	_mover_naturaleza(delta)
	_seguir_camara()
	if _masa != null and is_instance_valid(_masa) and _param != null and is_instance_valid(_param) and _param.is_inside_tree():
		_masa.alimentar()                       # mientras el haz viva, la masa se alimenta (si el haz se rehace, la masa sigue)
	if _panel != null and LabCastLibro.de(self) != null:
		# 9/12: con el modo de casteo con libro, solo lo suyo
		_panel.text = ("fps %d · cámara %s (C cambia) · H oculta el panel" % [int(Engine.get_frames_per_second()), CAMARAS[camara_actual]] + LabCastLibro.texto(self)
			+ ("\nCÁMARA LIBRE: ratón dcho. gira · rueda acerca · central desplaza · teclado num. 4/6 gira, 8/2 sube/baja, 7/9 acerca/aleja, 5 repone" if camara_actual == CAMARAS.find("libre") else "")) if _panel_visible else ""
	elif _panel != null and LabCastPointsVfx.de(self) != null:
		# 7/12: con el modo de cast points, solo lo suyo (el panel entero tapa media pantalla)
		_panel.text = ("fps %d · cámara %s (C cambia) · H oculta el panel · flechas / WASD andar" % [int(Engine.get_frames_per_second()), CAMARAS[camara_actual]] + LabCastPointsVfx.texto(self)
			+ ("\nCÁMARA LIBRE: ratón dcho. gira · rueda acerca · central desplaza · teclado num. 4/6 gira, 8/2 sube/baja, 7/9 acerca/aleja, 5 repone" if camara_actual == CAMARAS.find("libre") else "")) if _panel_visible else ""
	elif _panel != null and LabChamanDruida.de(self) != null:
		# 27/12: con el modo de chamán y druida, solo lo suyo
		_panel.text = ("fps %d · cámara %s (C cambia) · H oculta el panel · flechas andar · X limpia" % [int(Engine.get_frames_per_second()), CAMARAS[camara_actual]] + LabChamanDruida.texto(self).replace(" · ", "\n")) if _panel_visible else ""
	elif _panel != null:
		var lp: Array = luces_y_particulas()
		_panel.text = ("fps %d · luces %d · partículas %d · efectos %d · cámara %s\n1 bola · 2 muro · 3 columna · 4 PARRILLA de los 7 elementos (con parrilla, 8 la rehace) · 5 muro toon · 6 columna toon · 7 bola toon · 0 diez muros · 9 diez toon · X limpia · F muro del haz · F12 masa de fuego (muro / esfera / nada) · Mayús+F12 GAS 3D (port de la demo: esfera / muro / nada) · C cámara · flechas andar · H panel\n%s"
			% [int(Engine.get_frames_per_second()), lp[0], lp[1], _efectos.get_child_count(), CAMARAS[camara_actual], _texto_mandos_toon()] + _texto_param() + _texto_carga() + _texto_dummy() + _texto_gesto_camara() + "\nSupr congelado (CongeladoToy) · \\ arder (ArdiendoToy: cuerpo incandescente, lenguas, brasas y luz; el dummy con fuego también) · Insert placa de hielo" + "\n8 humo por regla (HumoRegla; con parrilla puesta, Mayús+8): %s (magma: %s)" % ["SÍ" if HumoRegla.hay_alguna() else "no", "sí" if HumoRegla.capas.get("magma", false) else "no"] + "\n. chispas tipo repo (ChispasRepo: rayo, electrificado, brasas de magma): %s · , electrificar un muñeco y una casilla de agua (arcos en su cápsula: %s)" % ["SÍ" if ChispasRepo.hay_alguna() else "no", "sí" if ChispasRepo.activa("electrificado_capsula") else "no"] + LabVientoVeneno.texto() + "\nCtrl+1 ᚠ copias · Ctrl+2 ᚢ rebote · Ctrl+3 nace un hijo (sello: el elemento de Z) — efectos comunes de glifo (GlifoComunVfx)" + LabImpactosEffekseer.texto(self) + LabBloquesVfx.texto(self) + LabCastPointsVfx.texto(self) + LabTexturasCurso.texto(self) + LabGlifoSuelo.texto(self) + LabChamanDruida.texto(self)) if _panel_visible else ""


## 24/11 (sesión HECHIZOS): EFECTOS COMUNES DE GLIFO (GlifoComunVfx), sin hechizo debajo: aquí se juzga solo cómo se ven.
##   0 · ᚠ: la runa en la mano y el abanico de tres copias hacia donde mira la jugadora.   1 · ᚢ: rebote contra una pared imaginaria a 2,5 m.   2 · el hijo nace a 3 m (sello = `elemento`).
var _glifo_comun: GlifoComunVfx = null
func glifo_comun(i: int) -> Node3D:
	if _glifo_comun == null or not is_instance_valid(_glifo_comun):
		_glifo_comun = GlifoComunVfx.conectar(null, self)
	var base: Vector3 = _pj.global_position if _pj != null else Vector3.ZERO
	var d: Vector3 = Vector3(_dir.x, 0.0, _dir.z).normalized()
	var mano: Vector3 = base + Vector3(0.0, ALTURA_MANO, 0.0) + d * 0.4
	var r: Node3D = null
	match i:
		0:                                          # como en el juego: copias paralelas, separadas a un lado (aprox. el `desvio` de HechizoVivo.salida_de_copia)
			var lado: Vector3 = d.cross(Vector3.UP) * 0.45
			r = _glifo_comun.copias(_efectos, mano, [d, d, d], false, [lado, Vector3.ZERO, -lado])
		1: r = _glifo_comun.rebote(_efectos, base + Vector3(0.0, ALTURA_MANO, 0.0) + d * 2.5, -d)
		2: r = _glifo_comun.hijo_nace(_efectos, base + d * 3.0, elemento)
	if r != null:
		ultimo_efecto = r
	return r


func _unhandled_input(ev: InputEvent) -> void:
	if camara_actual == CAMARAS.find("libre") and (ev is InputEventMouseButton or ev is InputEventMouseMotion):
		_raton_camara_libre(ev)
		return
	if not (ev is InputEventKey) or not ev.is_pressed() or ev.is_echo():
		return
	var tecla: InputEventKey = ev as InputEventKey
	if tecla.ctrl_pressed and tecla.keycode == KEY_P:                                                  # 7/12: modo cast points
		if LabCastLibro.de(self) != null:
			LabCastLibro.alternar(self)                                                              # 9/12: no conviven con el de casteo con libro
		LabCastPointsVfx.alternar(self)
		return
	if tecla.ctrl_pressed and tecla.keycode == KEY_L:                                                  # 9/12: modo casteo con libro
		if LabCastPointsVfx.de(self) != null:
			LabCastPointsVfx.alternar(self)                                                          # los dos modos no conviven (mueven la misma mano)
		LabCastLibro.alternar(self)
		return
	if tecla.ctrl_pressed and tecla.keycode == KEY_T:                                                  # 10/12: revisión de texturas del curso
		LabTexturasCurso.alternar(self)
		return
	if tecla.ctrl_pressed and tecla.keycode == KEY_G:                                                  # 26/12: comparativa de la trampa del glifo de Suelo
		if LabTexturasCurso.de(self) != null:
			LabTexturasCurso.alternar(self)                                                          # no conviven (las dos cambian la cámara y esconden el mapa)
		LabGlifoSuelo.alternar(self)
		return
	if tecla.ctrl_pressed and tecla.keycode == KEY_B:                                                  # 27/12: modo chamán y druida
		LabChamanDruida.alternar(self)
		return
	var modo_cd: Node = LabChamanDruida.de(self)
	if modo_cd != null and not tecla.ctrl_pressed and bool(modo_cd.call("tecla", tecla)):
		return
	var modo_gs: Node = LabGlifoSuelo.de(self)
	if modo_gs != null and not tecla.ctrl_pressed and bool(modo_gs.call("tecla", tecla)):
		return
	var modo_tc: Node = LabTexturasCurso.de(self)
	if modo_tc != null and not tecla.ctrl_pressed and bool(modo_tc.call("tecla", tecla)):
		return
	var modo_cl: Node = LabCastLibro.de(self)
	if modo_cl != null and not tecla.ctrl_pressed and bool(modo_cl.call("tecla", tecla)):
		return
	var modo_cp: Node = LabCastPointsVfx.de(self)
	if modo_cp != null and not tecla.ctrl_pressed and bool(modo_cp.call("tecla", tecla)):
		return
	if tecla.ctrl_pressed and [KEY_1, KEY_2, KEY_3].has(tecla.keycode):
		glifo_comun(tecla.keycode - KEY_1)
		return
	if tecla.ctrl_pressed and [KEY_4, KEY_5, KEY_6, KEY_7, KEY_8].has(tecla.keycode):                  # 25/11: comparativa de impactos con Effekseer (laboratorios/lab_impactos_effekseer.gd)
		LabImpactosEffekseer.tecla(self, tecla.keycode, tecla.shift_pressed)
		return
	if tecla.ctrl_pressed and [KEY_9, KEY_0].has(tecla.keycode):                                     # 25/11: galería de efectos «bloques» (laboratorios/lab_bloques_vfx.gd)
		LabBloquesVfx.tecla(self, tecla.keycode, tecla.shift_pressed)
		return
	match (ev as InputEventKey).keycode:
		KEY_1: efecto("bola")
		KEY_2: efecto("muro")
		KEY_3: efecto("columna")
		KEY_4: parrilla(((_param_i + 1) % FIGURAS_PARAM.size()) if hay_parrilla() else maxi(_param_i, 0))     # 7/11: la parrilla de los siete elementos (otra vez = figura siguiente)
		KEY_8: tecla_8((ev as InputEventKey).shift_pressed)                                                   # integración 10/11: con parrilla, la rehace; si no (o con Mayús), humo por regla
		KEY_5: _toy = false; efecto("muro_toon")
		KEY_6: _toy = false; efecto("columna_toon")
		KEY_7: _toy = false; efecto("bola_toon")
		KEY_F1: _toy = true; efecto("bola_toy")
		KEY_F2: _toy = true; efecto("muro_toy")
		KEY_F3: _toy = true; efecto("pilar_toy")
		KEY_F4: carga_completa(RADIO_BOLA_JUEGO)                                                              # 25/11 (Pablo: «intégralo con la carga en el lab»): la bola DEL JUEGO del elemento de Z con su ciclo entero: carga en la mano → suelta → vuela con su estela → choca en la pared
		KEY_F5: _toy = true; efecto("barrera_toy")
		KEY_F6: _toy = true; diez_muros(false, true)
		KEY_Z: alternar_elemento()
		KEY_F7: fuego_param((_param_i + 1) % FIGURAS_PARAM.size())
		KEY_F8: fuego_param(maxi(_param_i, 0))
		KEY_F9: fuego_hechizo(_param_ej); _param_ej = (_param_ej + 1) % EJEMPLOS_HECHIZO.size()
		KEY_INSERT: suelo_hielo()                                                                             # 18/11: la figura SUELO del hielo (placa), que no sale de ningún hechizo
		KEY_DELETE: congelado_demo()                                                                          # 18/11: el efecto de congelado (CongeladoToy) sobre la jugadora del lab, 3 s
		KEY_BACKSLASH: ardiendo_demo()                                                                        # 18/11: el efecto de arder (ArdiendoToy) sobre la jugadora del lab, 4 s
		KEY_ENTER, KEY_KP_ENTER: dummy_tecla((ev as InputEventKey).shift_pressed, (ev as InputEventKey).ctrl_pressed)   # 18/11: el dummy de estados (LabDummyEstados): le aplica el elemento actual
		KEY_TAB: tecla_gesto((ev as InputEventKey).shift_pressed)                                         # 19/11: gesto de casteo de la jugadora (Mayús: cámara lenta)
		KEY_KP_5: reponer_camara_libre()
		KEY_F10: naturaleza_barrera()
		KEY_F11: naturaleza_bola()
		KEY_U: eje_param(0, 1)
		KEY_J: eje_param(0, -1)
		KEY_I: eje_param(1, 1)
		KEY_K: eje_param(1, -1)
		KEY_O: eje_param(2, 1)
		KEY_L: eje_param(2, -1)
		KEY_V: viaja_param()
		KEY_P: explosion_area()
		KEY_G: carga_completa()
		KEY_B: impacto_pared()
		KEY_N: impacto_suelo()
		KEY_M: lanzar_proyectil("fin")
		KEY_R: lanzar_proyectil("rebote")
		KEY_Y: alternar_estilo_impacto()
		KEY_T: _mando_carga = (_mando_carga + 1) % (MANDOS_CARGA.size() + MANDOS_IMPACTO.size())
		KEY_Q: mover_mando_carga(_mando_carga, -1)
		KEY_E: mover_mando_carga(_mando_carga, 1)
		KEY_PAGEUP: _mando_toon = (_mando_toon + _n_mandos() - 1) % _n_mandos()
		KEY_PAGEDOWN: _mando_toon = (_mando_toon + 1) % _n_mandos()
		KEY_EQUAL, KEY_PLUS, KEY_KP_ADD: mover_mando_toon(_mando_toon, 1)
		KEY_MINUS, KEY_KP_SUBTRACT: mover_mando_toon(_mando_toon, -1)
		KEY_BACKSPACE: reponer_mando_toon(_mando_toon)
		KEY_9: _toy = false; diez_muros(true)
		KEY_0: diez_muros()
		KEY_X: limpiar()
		KEY_F: alternar_muro_haz()
		KEY_F12:
			if (ev as InputEventKey).shift_pressed:
				haz_gas((_gas_modo + 1) % 3)
			else:
				haz_masa((_masa_modo + 1) % 3)
		KEY_C: poner_camara((camara_actual + 1) % CAMARAS.size())
		KEY_H: _panel_visible = not _panel_visible
		KEY_PERIOD: alternar_chispas_repo()                                                                   # 11/11: chispas tipo repo de gas (ChispasRepo) sí / no
		KEY_COMMA: electrificar()                                                                             # 11/11: un muñeco con cápsula electrificado y una casilla de agua electrificada
		KEY_HOME: LabVientoVeneno.alternar_campo(self, _pj.global_position, _dir)                                     # 11/11: campo de viento (laboratorios/lab_viento_veneno.gd); Inicio (las teclas , y . son de las chispas)
		KEY_END: LabVientoVeneno.paso_veneno(_efectos, _pj.global_position, _dir, (ev as InputEventKey).shift_pressed)   # 11/11: nube de veneno como gas pesado; Fin (Mayús+Fin: gas pesado sí / no)
		KEY_INSERT: suelo_tierra((ev as InputEventKey).shift_pressed)                                         # 18/11: la figura SUELO de la tierra (plataforma de RockForm); Mayús = puente de 3 casillas. OJO al unir con main: allí Insert es `suelo_hielo()`


# ---------------------------------------------------------------- efectos ----------------------------------------------------------------

## Lanza un efecto delante de la jugadora. Devuelve el nodo (o null si falta la escena).
func efecto(cual: String) -> Node3D:
	_toy = cual.ends_with("_toy")
	var ruta: String = ESCENA_TOY[cual] if ESCENA_TOY.has(cual) else {"bola": ESCENA_BOLA, "muro": ESCENA_MURO, "columna": ESCENA_COLUMNA, "muro_toon": ESCENA_MURO_TOON, "columna_toon": ESCENA_COLUMNA_TOON, "bola_toon": ESCENA_BOLA_TOON}.get(cual, "")
	if ruta == "" or not ResourceLoader.exists(ruta):
		push_warning("falta la escena del efecto «%s»" % cual)
		return null
	var e: Node3D = null
	if cual == "bola_vuelo_toy":
		# 25/11/2026 (Pablo: «no me gusta la bola de fuego», mirando F4): F4 lanzaba BolaFuegoToy.tscn, la escena VIEJA de la prueba 3 (EfectoToy suelto), no la bola del
		# juego. Ahora es la oficial: FuegoToy BOLA en vuelo, del tamaño de la flecha del juego (RADIO_BOLA_JUEGO), con su estela (Ctrl+8) y todo lo que lleva en el juego.
		var f := FuegoToy.new()
		f.definir(FuegoToy.Figura.BOLA, RADIO_BOLA_JUEGO, RADIO_BOLA_JUEGO, RADIO_BOLA_JUEGO, true)
		e = f
	else:
		e = (load(ruta) as PackedScene).instantiate() as Node3D
	_efectos.add_child(e)
	var pie: Vector3 = _pj.global_position
	match cual:
		"bola_toy":
			e.global_position = pie + _dir * DISTANCIA_EFECTO + Vector3(0, 1.0, 0)
			_aplicar_mandos_toy(e)
			e.call("lanzar", -1.0)
		"bola_vuelo_toy":
			e.global_position = pie + Vector3(0, ALTURA_MANO, 0) + _dir * 0.5
			e.look_at(e.global_position + _dir, Vector3.UP)   # el -Z mira hacia donde vuela: la estela cae por +Z
			e.set("proyectil", true)
			_aplicar_mandos_toy(e)
			e.call("lanzar", -1.0)
			_bolas.append({"nodo": e, "origen": e.global_position})
		"muro_toy":
			e.global_position = pie + _dir * DISTANCIA_EFECTO
			e.look_at(e.global_position + _dir, Vector3.UP)
			_aplicar_mandos_toy(e)
			e.call("lanzar", VIDA_MURO)
		"pilar_toy":
			e.global_position = pie + _dir * DISTANCIA_EFECTO
			_aplicar_mandos_toy(e)
			e.call("lanzar", VIDA_COLUMNA)
		"barrera_toy":
			e.global_position = pie
			_aplicar_mandos_toy(e)
			e.call("lanzar", -1.0)
		"bola", "bola_toon":
			e.global_position = pie + Vector3(0, ALTURA_MANO, 0) + _dir * 0.5
			e.call("lanzar", -1.0)
			_bolas.append({"nodo": e, "origen": e.global_position})
		"muro", "muro_toon":
			e.global_position = pie + _dir * DISTANCIA_EFECTO
			e.look_at(e.global_position + _dir, Vector3.UP)   # el plano del muro (su X) queda perpendicular al tiro
			if cual == "muro_toon":
				_aplicar_mandos_toon(e)
			e.call("lanzar", VIDA_MURO)
		"columna", "columna_toon":
			e.global_position = pie + _dir * DISTANCIA_EFECTO
			e.call("lanzar", VIDA_COLUMNA)
	ultimo_efecto = e
	return e


# ---------------------------------------------------------------- fuego paramétrico (FuegoToy) ----------------------------------------------------------------

## Z: cicla el ELEMENTO (fuego → agua → hielo → rayo → magma → viento → tierra → fuego) de lo que se cree a partir de ahora (G, B, N, M, R, F7, F9, ejes). Si hay un efecto paramétrico vivo (F7 / F9) se rehace con el otro elemento.
## Magma (6/11/2026, MagmaToy): G carga la roca gris que se calienta en la mano y la lanza rodando; B / N cráter con esquirlas; M la roca se enfría y cae; R esquirlas sin cráter; P cráter de área.
## Viento y tierra (6/11/2026, VientoToy / TierraToy, humo toon de humo_toy.gd): viento = jirones pálidos, cintas y hojas (G ráfaga con estela; B / N soplo radial); tierra = pedrusco y bloques
## facetados que suben con polvo pardo (G roca con terrones; B / N piedrecitas + nube de polvo; F7 muro/pilar/barrera suben del suelo y se hunden al morir).
func alternar_elemento() -> void:
	poner_elemento(ELEMENTOS_TOY[(ELEMENTOS_TOY.find(elemento) + 1) % ELEMENTOS_TOY.size()])


func poner_elemento(nuevo: String) -> void:
	if nuevo == elemento:
		return
	elemento = nuevo
	if _gas != null and is_instance_valid(_gas):
		_gas.poner_elemento(elemento if elemento in HazGas.ELEMENTOS else "fuego")      # 10/11: con el gas puesto, Z lo pasa a agua (y de vuelta a fuego)
	if _param != null and is_instance_valid(_param):
		var fig: int = _param_i
		fuego_param(maxi(fig, 0))


## Un efecto «toy» nuevo del elemento activo (FuegoToy, AguaToy, HieloToy, RayoToy o MagmaToy: la misma API).
func _nuevo_toy() -> Node3D:
	match elemento:
		"agua":
			return AguaToy.new()
		"hielo":
			return HieloToy.new()
		"rayo":
			return RayoToy.new()
		"magma":
			return MagmaToy.new()
		"viento":
			return VientoToy.new()
		"tierra":
			return TierraToy.new()
	return FuegoToy.new()


## ¿Es un efecto «toy» (de cualquiera de los cinco elementos)?
func _es_toy(e: Node) -> bool:
	return e is FuegoToy or e is AguaToy or e is HieloToy or e is RayoToy or e is MagmaToy or e is VientoToy or e is TierraToy


## El nombre del elemento de un efecto «toy» (para el rótulo).
func _nombre_toy(e: Node) -> String:
	if e is AguaToy:
		return "AGUA"
	if e is HieloToy:
		return "HIELO"
	if e is RayoToy:
		return "RAYO"
	if e is MagmaToy:
		return "MAGMA"
	if e is VientoToy:
		return "VIENTO"
	if e is TierraToy:
		return "TIERRA"
	return "FUEGO"


## Un impacto del elemento activo (ImpactoFuegoToy, ImpactoAguaToy, ImpactoHieloToy, ImpactoRayoToy o ImpactoMagmaToy; las variantes GOLPE, FIN y REBOTE tienen los mismos números, y AREA = 3 en agua, hielo, rayo y magma).
func _nuevo_impacto(variante: int, normal: Vector3, radio: float) -> Node3D:
	match elemento:
		"agua":
			var ia: ImpactoAguaToy = ImpactoAguaToy.crear(variante as ImpactoAguaToy.Variante, normal, radio)
			ia.sobre_fuego = true            # el lab hace como si el agua cayera sobre brasas: con la tecla 8 (HumoRegla.capas["vapor"]) levanta vapor por regla
			return ia
		"hielo":
			return ImpactoHieloToy.crear(variante as ImpactoHieloToy.Variante, normal, radio)
		"rayo":
			return ImpactoRayoToy.crear(variante as ImpactoRayoToy.Variante, normal, radio)
		"magma":
			return ImpactoMagmaToy.crear(variante as ImpactoMagmaToy.Variante, normal, radio)
		"viento":
			return ImpactoVientoToy.crear(variante as ImpactoVientoToy.Variante, normal, radio)
		"tierra":
			return ImpactoTierraToy.crear(variante as ImpactoTierraToy.Variante, normal, radio)
	return ImpactoFuegoToy.crear(variante as ImpactoFuegoToy.Variante, normal, radio)


## Insert: la PLATAFORMA de tierra (TierraToy.Figura.SUELO) delante de la jugadora, saliendo del suelo; otra pulsación la hunde (morir) y la siguiente pone otra.
## `puente` (Mayús+Insert): tres casillas de largo en vez de una.
var _plataforma_tierra: TierraToy = null


func suelo_tierra(puente: bool = false) -> TierraToy:
	if _plataforma_tierra != null and is_instance_valid(_plataforma_tierra):
		_plataforma_tierra.morir()
		_plataforma_tierra = null
		return null
	var e: TierraToy = TierraToy.new()
	e.definir(TierraToy.Figura.SUELO, TierraToy.REF_SUELO.x * (3.0 if puente else 1.0), TierraToy.REF_SUELO.y, TierraToy.REF_SUELO.z, false)
	_efectos.add_child(e)
	e.global_position = Vector3(_pj.global_position.x, 0.0, _pj.global_position.z) + Vector3(_dir.x, 0.0, _dir.z).normalized() * 2.6
	e.lanzar(-1.0)
	_plataforma_tierra = e
	return e


## Intro: el DUMMY DE ESTADOS (laboratorios/lab_dummy_estados.gd). La primera vez lo pone delante de la jugadora; cada Intro le aplica el elemento actual (Z lo cambia) con las reglas
## del juego y el panel dice en qué estado queda. Mayús+Intro le quita los estados; Ctrl+Intro quita el dummy.
var _dummy: LabDummyEstados = null


func dummy_estados() -> LabDummyEstados:
	if _dummy == null or not is_instance_valid(_dummy):
		_dummy = LabDummyEstados.new()
		_dummy.name = "DummyEstados"
		add_child(_dummy)                                              # del lab, no de `_efectos`: X (limpiar efectos) no se lo lleva
		_dummy.global_position = Vector3(_pj.global_position.x, 0.0, _pj.global_position.z) + Vector3(_dir.x, 0.0, _dir.z).normalized() * DISTANCIA_EFECTO
	return _dummy


func dummy_aplicar(el: String = "") -> Dictionary:
	return dummy_estados().aplicar(el if el != "" else elemento)


func dummy_tecla(mayus: bool, ctrl: bool) -> void:
	if ctrl:
		if _dummy != null and is_instance_valid(_dummy):
			_dummy.queue_free()
		_dummy = null
	elif mayus:
		dummy_estados().limpiar()
	else:
		dummy_aplicar()


## 19/11: si el DUMMY está en la línea de un haz, el haz le DA. El de HIELO se corta en él (`haz_tope`), le aplica el elemento cuando llega (`haz_llego`) y su corona crece a sus
## pies. FUEGO, AGUA y RAYO se cortan con su `choques` (el del juego) y dibujan su impacto; TIERRA para su línea de púas (`haz_tope`); VIENTO y MAGMA no saben cortarse y lo atraviesan.
## A todos estos el elemento se les aplica por tiempo, a ojo (no avisan al llegar).
## Se llama ANTES de meter el haz en el árbol (se construye en _ready).
const HAZ_DUMMY_ESPERA_S: float = 0.45
## «muro» = el haz se corta en el dummy (lo que pidió Pablo para verlo). OJO: en el JUEGO un haz solo se corta en topes (muros, casillas sólidas, barreras) y a los enemigos y objetos
## los ATRAVIESA envolviéndolos (HazChoque.largo_corte); para ver eso aquí, «enemigo».
const HAZ_DUMMY_TIPO: String = "muro"


func _haz_al_dummy(e, origen: Vector3, dir: Vector3) -> void:
	if _dummy == null or not is_instance_valid(_dummy):
		return
	var dh: Vector3 = Vector3(dir.x, 0.0, dir.z).normalized()
	var hacia: Vector3 = _dummy.global_position - origen
	hacia.y = 0.0
	var lejos: float = hacia.dot(dh)
	var de_lado: float = (hacia - dh * lejos).length()
	var cara: float = lejos - LabDummyEstados.RADIO                           # de la mano a la cara del dummy
	if cara <= 0.2 or de_lado > LabDummyEstados.RADIO + 0.25 or cara > e.semieje_x * 2.0:
		return                                                                # no está delante, o el haz no llega
	var el: String = elemento
	if e is HieloToy:
		(e as HieloToy).haz_tope = cara
		(e as HieloToy).haz_tope_radio = LabDummyEstados.RADIO
		(e as HieloToy).haz_llego.connect(func() -> void:
			if _dummy != null and is_instance_valid(_dummy):
				_dummy.aplicar(el))
	else:
		var largo: float = e.semieje_x * 2.0
		var cortado: bool = false
		if "choques" in e:
			# FUEGO, AGUA y RAYO: el choque del juego (mismo formato que el muro de F), en la cara del dummy. Con tipo «muro» el haz se CORTA ahí y dibuja su impacto;
			# con «enemigo» (HAZ_DUMMY_TIPO) lo atravesaría envolviéndolo, que es lo que hace el juego con los enemigos.
			var punto: Vector3 = origen + dh * cara
			var nuevos: Array = VfxToyJuego._choques_locales([{"punto": Vector3(punto.x, 1.0, punto.z), "normal": -dh, "tipo": HAZ_DUMMY_TIPO}], origen, dh * largo)
			var d_muro: float = INF
			for ch in e.choques:
				if ch is Dictionary and (ch as Dictionary).has("d"):
					d_muro = minf(d_muro, float((ch as Dictionary)["d"]))
			if cara < d_muro:                                                    # el dummy está antes que el muro de F (si lo hay): manda el dummy
				e.choques = nuevos
				cortado = true
		elif "haz_tope" in e:
			e.haz_tope = cara                                                     # TIERRA: la línea de púas se para en el dummy
			cortado = true
		# estos haces no avisan al llegar: el elemento se aplica cuando el haz ha recorrido, a ojo, el trecho hasta el dummy (VIENTO y MAGMA no se cortan: lo atraviesan)
		var espera: float = HAZ_DUMMY_ESPERA_S * (clampf(cara / maxf(largo, 0.01), 0.25, 1.0) if cortado else 1.0)
		get_tree().create_timer(espera).timeout.connect(func() -> void:
			if _dummy != null and is_instance_valid(_dummy):
				_dummy.aplicar(el))


func _texto_dummy() -> String:
	return _dummy.texto() if (_dummy != null and is_instance_valid(_dummy)) else "\nDUMMY DE ESTADOS: Intro lo pone y le aplica el elemento actual (Z lo cambia); con el dummy puesto, un HAZ (F7) le da"


## Supr: el CONGELADO (CongeladoToy: costra de hielo, cuadraditos celestes y vaho) sobre la jugadora del lab durante `dura` s.
func congelado_demo(dura: float = 3.0) -> CongeladoToy:
	var esc: float = _pj.global_basis.get_scale().y                  # el efecto va en metros del mundo (no cuelga de la jugadora, que en el lab va escalada)
	return CongeladoToy.poner(_pj, 1.5 * esc, 0.34 * esc, dura)


## \ (tecla de la barra invertida): el ARDER (ArdiendoToy: el cuerpo incandescente, lenguas en cabeza y hombros, brasas y luz) sobre la jugadora del lab durante `dura` s.
## Con el dummy de estados puesto (Intro con el fuego como elemento) se ve igual sobre él mientras le dura la quemadura.
func ardiendo_demo(dura: float = 4.0) -> ArdiendoToy:
	var esc: float = _pj.global_basis.get_scale().y
	return ArdiendoToy.poner(_pj, 1.5 * esc, 0.34 * esc, dura)


## Insert: la PLACA de hielo (HieloToy.Figura.SUELO) delante de la jugadora, con su nacer; otra pulsación la rompe (morir) y la siguiente pone otra.
var _placa_hielo: HieloToy = null


func suelo_hielo() -> HieloToy:
	if _placa_hielo != null and is_instance_valid(_placa_hielo):
		_placa_hielo.morir()
		_placa_hielo = null
		return null
	var e: HieloToy = HieloToy.new()
	e.definir(HieloToy.Figura.SUELO, HieloToy.REF_SUELO.x, HieloToy.REF_SUELO.y, HieloToy.REF_SUELO.z, false)
	_efectos.add_child(e)
	e.global_position = Vector3(_pj.global_position.x, 0.0, _pj.global_position.z) + Vector3(_dir.x, 0.0, _dir.z).normalized() * 2.6
	e.lanzar(-1.0)
	_placa_hielo = e
	return e


## F7 / F8: crea el FuegoToy (o AguaToy) con la figura y el tamaño de la prueba 3 (i = índice de FIGURAS_PARAM) y lo coloca como las escenas validadas.
func fuego_param(i: int) -> Node3D:
	_toy = true
	_param_i = clampi(i, 0, FIGURAS_PARAM.size() - 1)
	var d: Array = FIGURAS_PARAM[_param_i]
	var s: Vector3 = d[2]
	var e = _nuevo_toy()
	e.definir(d[0], s.x, s.y, s.z, false)
	_poner_param(e, 0.0)
	return e


## F9: crea el FuegoToy (o AguaToy) a partir de un Hechizo de ejemplo con `desde_hechizo` (figura, tamaño y vuelo salen solos).
func fuego_hechizo(i: int) -> Node3D:
	_toy = true
	var d: Array = EJEMPLOS_HECHIZO[i % EJEMPLOS_HECHIZO.size()]
	var h: Hechizo = Hechizo.new()
	var s: Vector3 = d[1]
	h.semieje_x = s.x
	h.semieje_y = s.y
	h.semieje_z = s.z
	h.velocidad = float(d[2])
	h.solidez = float(d[3])
	if d.size() > 4:
		h.glifos = {"linea_x": 1}       # ᛁ: con estado de materia que no sea sólido es un haz
		h.estado_materia = "plasma"
	var e = _nuevo_toy()
	e.desde_hechizo(h)
	var giro: float = e.rotation.y
	e.rotation = Vector3.ZERO
	_param_i = int(e.figura)
	_poner_param(e, giro)
	return e


func _poner_param(e, giro: float) -> void:
	_quitar_param()
	_aplicar_mandos_toy(e)
	if gesto_activo and _pj != null and _pj._ap != null and not e.viaja:
		_gesto_y_lanzar(e, giro)
		return
	_poner_param_ya(e, giro)


## Coloca y lanza el efecto. `vida` > 0: vive eso (el haz con gesto, lo que en el juego).
func _poner_param_ya(e, giro: float, vida: float = -1.0) -> void:
	var pie: Vector3 = _pj.global_position
	if e.figura == FuegoToy.Figura.HAZ:       # los choques han de estar ANTES de entrar en el árbol (el haz se construye en _ready), como en VfxToyJuego
		_muro_haz(e, e.semieje_x * 2.0, pie + _dir * 0.5, _dir.rotated(Vector3.UP, giro))
		_haz_al_dummy(e, pie + _dir * 0.5, _dir.rotated(Vector3.UP, giro))
	_efectos.add_child(e)
	match e.figura:
		FuegoToy.Figura.BOLA:
			e.global_position = pie + _dir * DISTANCIA_EFECTO + Vector3(0, 1.0, 0)
		FuegoToy.Figura.BARRERA:
			e.global_position = pie
		FuegoToy.Figura.HAZ:
			e.global_position = pie + _dir * 0.5            # sale de la mano hacia delante
			e.look_at(e.global_position + _dir, Vector3.UP)
		_:
			e.global_position = pie + _dir * DISTANCIA_EFECTO
			e.look_at(e.global_position + _dir, Vector3.UP)     # el X del muro queda de lado al tiro
	e.rotate_y(giro)
	e.lanzar(vida)
	_param = e
	ultimo_efecto = e
	_actualizar_masa(e)
	if e.viaja:
		_lanzar_param_en_vuelo()


## Tecla 8 (integración 10/11 de main con claude/vfx-erosion: las dos ramas la usaban). Con la PARRILLA puesta y sin Mayús, la rehace con la misma figura y los mandos de
## ahora (lo de vfx-erosion); en cualquier otro caso alterna el HUMO POR REGLA (lo de main). Así ninguna de las dos funciones se pierde.
func tecla_8(mayus: bool = false) -> void:
	if not mayus and hay_parrilla():
		parrilla(maxi(_param_i, 0))
	else:
		alternar_humo_regla()


## 8: HUMO POR REGLA (presentacion/vfx/toy/humo_regla.gd) encendido / apagado en TODAS sus capas (HumoRegla.capas) para lo que se cree a partir de ahora; la figura viva de F7 / F9 / Z se rehace para que lo dibuje.
## Con fuego: impacto de la bola (G, B, N), cima de muro y pilar (F7 / F9), haz donde choca (F7 haz + F). Con agua: B / N / P levantan vapor (el lab los trata como agua sobre brasas). Tierra y viento: B / N polvo a ras de suelo.
func alternar_humo_regla() -> void:
	HumoRegla.poner_todas(not HumoRegla.hay_alguna())
	if _param != null and is_instance_valid(_param):
		fuego_param(maxi(_param_i, 0))


## . (11/11): CHISPAS TIPO REPO DE GAS (presentacion/vfx/toy/chispas_repo.gd, ChispasRepo.capas). De serie van TODAS encendidas (también «electrificado_capsula»: Pablo, 11/11).
## La tecla es un todo / nada: si están TODAS encendidas (de serie) las APAGA todas (para comparar con el dibujo de antes); si alguna está apagada, las ENCIENDE todas. Se ve con Z = rayo o magma:
## B / N impacto, G bola en vuelo, F7 pilar (rayo); con «,» el estado electrificado.
func alternar_chispas_repo() -> void:
	var todas: bool = true
	for k in ChispasRepo.capas:
		todas = todas and bool(ChispasRepo.capas[k])
	ChispasRepo.poner_todas(not todas)
	if _param != null and is_instance_valid(_param):
		fuego_param(maxi(_param_i, 0))


## , (11/11): un MUÑECO (cápsula visible con su CapsuleShape3D, como los enemigos) delante de la jugadora con el ESTADO ELECTRIFICADO (EstadoRayoToy ENTIDAD, 6 s) y, a su lado, una casilla de agua
## electrificada (EstadoRayoToy SUPERFICIE, 6 s). Con «.» se ven las chispas del repo y los arcos agarrados a la cápsula real.
func electrificar() -> Node3D:
	_toy = true
	var m: StaticBody3D = StaticBody3D.new()
	m.name = "Muneco"
	var f: CapsuleShape3D = CapsuleShape3D.new()
	f.radius = 0.32
	f.height = 1.3
	var cs: CollisionShape3D = CollisionShape3D.new()
	cs.shape = f
	cs.position = Vector3(0, f.height * 0.5, 0)
	m.add_child(cs)
	var vis: MeshInstance3D = MeshInstance3D.new()
	var cm: CapsuleMesh = CapsuleMesh.new()
	cm.radius = f.radius
	cm.height = f.height
	vis.mesh = cm
	vis.position = cs.position
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.albedo_color = Color(0.45, 0.5, 0.4)
	vis.material_override = mat
	m.add_child(vis)
	_efectos.add_child(m)
	m.global_position = Vector3(_pj.global_position.x, 0.0, _pj.global_position.z) + _dir * DISTANCIA_EFECTO
	var e: EstadoRayoToy = EstadoRayoToy.para_entidad(f.height, f.radius, 6.0)
	e.name = "EstadoElectrificado"
	m.add_child(e)
	var s: EstadoRayoToy = EstadoRayoToy.para_superficie(2.0, 2.0)
	s.dur = 6.0
	_efectos.add_child(s)
	s.global_position = m.global_position + _dir.cross(Vector3.UP).normalized() * 1.8 + Vector3(0, 0.02, 0)
	ultimo_efecto = m
	return m

## F: alterna el MURO de prueba del haz. Con muro, todo haz (F7 / F9 / Z / V / ejes) recibe un choque en su cara; se rehace el haz vivo para que lo dibuje.
func alternar_muro_haz() -> void:
	_muro_haz_activo = not _muro_haz_activo
	if not _muro_haz_activo:
		_quitar_muro_haz()
	if _param != null and is_instance_valid(_param) and _param.figura == FuegoToy.Figura.HAZ:
		var sx: Vector3 = Vector3(_param.semieje_x, _param.semieje_y, _param.semieje_z)
		var e = fuego_param(_param_i)
		e.semieje_x = sx.x
		e.semieje_y = sx.y
		e.semieje_z = sx.z


## Pone (o quita) el muro a 2/3 del largo del haz `e` (ya colocado y orientado) y le da el choque con el MISMO formato que el juego: VfxToyJuego._choques_locales (punto y normal de mundo → {d, x, n}).
## El haz se dibuja con su largo completo y el choque solo marca dónde salpica, como en el juego.
func _muro_haz(e, largo: float, desde: Vector3, dir: Vector3) -> void:
	if not _muro_haz_activo:
		if "choques" in e:         # 11/11: el VientoToy no tiene choques (con VIENTO, F7 hasta HAZ daba un error de script aquí)
			e.choques = []
		return
	var d: float = largo * 2.0 / 3.0
	var punto: Vector3 = desde + dir * d
	_quitar_muro_haz()
	_muro_haz_nodo = MeshInstance3D.new()
	_muro_haz_nodo.name = "MuroHaz"
	var mt: StandardMaterial3D = StandardMaterial3D.new()
	mt.albedo_color = Color(0.5, 0.5, 0.52)
	mt.roughness = 0.95
	_muro_haz_nodo.material_override = mt
	if _obst_esfera:
		var sm: SphereMesh = SphereMesh.new()
		sm.radius = RADIO_ESFERA_HAZ
		sm.height = RADIO_ESFERA_HAZ * 2.0
		_muro_haz_nodo.mesh = sm
		add_child(_muro_haz_nodo)
		_muro_haz_nodo.global_position = Vector3(punto.x, 0.5, punto.z) + dir * RADIO_ESFERA_HAZ       # el ecuador a la altura del chorro; la piel queda en el punto
	else:
		var bm: BoxMesh = BoxMesh.new()
		bm.size = Vector3(1.0, 2.4, 0.3)
		_muro_haz_nodo.mesh = bm
		add_child(_muro_haz_nodo)
		_muro_haz_nodo.global_position = Vector3(punto.x, 1.2, punto.z) + dir * 0.15       # la cara delantera queda justo en el punto
	_muro_haz_nodo.look_at(_muro_haz_nodo.global_position + dir, Vector3.UP)
	if "choques" in e:             # 13/11: el VientoToy no tiene choques (con VIENTO y F12 / F, el haz daba un error de script aquí y se quedaba a medias)
		e.choques = VfxToyJuego._choques_locales([{"punto": Vector3(punto.x, 1.0, punto.z), "normal": -dir, "tipo": "muro"}], desde, dir * largo)


const RADIO_ESFERA_HAZ: float = 0.8


## F12: PROTOTIPO de la masa de fuego (docs/HAZ_FUEGO_VS_DEMO_2026-11-09.md). 0 apagado (el haz de siempre), 1 haz contra el muro + masa, 2 haz contra una esfera + masa.
## El chorro es el FuegoToy de siempre (cortado en el obstáculo); la masa es un nodo propio (HazMasaVista) que se alimenta mientras el haz vive y sobrevive a su rehacer (V).
func haz_masa(modo: int) -> void:
	_masa_modo = clampi(modo, 0, 2)
	_obst_esfera = _masa_modo == 2
	_muro_haz_activo = _masa_modo > 0
	if _masa_modo == 0:
		_quitar_masa()
		_quitar_muro_haz()
	fuego_param(4)


## Mayús+F12: PORT FIEL de la demo de gas de three.js (presentacion/vfx/haz_gas/, HazGas: simulación 3D en compute + raymarch + luz por volúmenes + chispas GPU).
## 0 apagado · 1 contra la esfera escudo de la demo · 2 contra el muro (caja). vista: «demo» (la escena y la cámara de la demo) o «juego» (el dominio escalado con la
## boquilla en la mano de la jugadora y la cámara del juego). Mientras está puesto se esconden el suelo, los cubos, el sol y el panel del lab y el entorno pasa a
## negro con ACES y glow (como la demo); al quitarlo vuelve todo. F12 sin Mayús sigue siendo la «versión CPU» (bocanadas) para comparar.
## 9/11, prototipo A: por defecto el gas se DIBUJA en TOON (el lenguaje de FuegoToy) y entonces el lab se queda como siempre (suelo, cubos, sol, entorno) y la vista
## es la del juego; R (dentro del modo) alterna con el dibujo realista, que vuelve al escenario negro de la demo. toon = false para empezar en realista.
var _gas: HazGas = null
var _gas_modo: int = 0
var _gas_ocultos: Array = []
var _gas_env_previo: Environment = null


## cfg: entrada del modo PROCEDURAL de HazGas (derivar_haz: largo, ancho, alto, obstaculo, tam, dist). Sin cfg: en toon, el haz de referencia del lab contra la
## esfera (0,8 m) o el muro de prueba (1 x 2,4 x 0,3 m, semialtura 1,2) a 2 m; en realista, la demo tal cual. Dentro: U/J I/K O/L B N/M V/F (ver HazGas.AYUDA).
func haz_gas(modo: int, vista: String = "", toon: bool = true, cfg: Dictionary = {}) -> HazGas:
	_gas_modo = clampi(modo, 0, 2)
	if _gas_modo == 0:
		_quitar_gas()
		return null
	if _gas == null or not is_instance_valid(_gas):
		limpiar()
		_gas_modo = clampi(modo, 0, 2)
		_gas = HazGas.new()
		_gas.name = "HazGas"
		_gas.camara_juego = _cam
		_gas.mano_juego = _mano()
		_gas.dir_juego = _dir
		_gas.jugadora_juego = _pj
		_gas.obstaculo = "esfera" if _gas_modo == 1 else "muro"
		_gas.toon = toon
		_gas.elemento = elemento if elemento in HazGas.ELEMENTOS else "fuego"      # 10/11: Z en AGUA antes de Mayús+F12 = el haz de gas en modo agua
		if not cfg.is_empty():
			_gas.haz_cfg = cfg
		elif toon:
			_gas.haz_cfg = _gas_cfg_lab(_gas_modo)
		_gas.vista = vista if vista != "" else ("juego" if toon else "demo")
		_gas_ocultos.clear()
		var we: WorldEnvironment = get_node_or_null("Ambiente") as WorldEnvironment
		if we != null:
			_gas_env_previo = we.environment
		_gas.dibujo_cambiado.connect(_gas_escenario)
		add_child(_gas)
		_gas_escenario(toon)
		_panel_visible = false
		poner_camara(0)
	else:
		if not cfg.is_empty():
			_gas.configurar_haz(cfg)
		elif not _gas.haz_cfg.is_empty():
			var c: Dictionary = _gas.haz_cfg.duplicate()
			c.merge(_gas_cfg_lab(_gas_modo), true)
			_gas.configurar_haz(c)
		else:
			_gas.poner_obstaculo("esfera" if _gas_modo == 1 else "muro")
		if vista != "" and vista != _gas.vista:
			_gas.poner_vista(vista)
	return _gas


func _gas_cfg_lab(modo: int) -> Dictionary:
	var c: Dictionary = HazGas.HAZ_REF.duplicate()
	c["obstaculo"] = "esfera" if modo == 1 else "caja"
	c["tam"] = RADIO_ESFERA_HAZ if modo == 1 else 1.2
	return c


## El escenario del lab según el dibujo del gas: toon = el lab de siempre (para juzgarlo como en el juego); realista = suelo, cubos y sol escondidos y entorno negro de la demo.
func _gas_escenario(toon: bool) -> void:
	for n in _gas_ocultos:
		if is_instance_valid(n):
			n.visible = true
	_gas_ocultos.clear()
	var we: WorldEnvironment = get_node_or_null("Ambiente") as WorldEnvironment
	if toon:
		if we != null and _gas_env_previo != null:
			we.environment = _gas_env_previo
		return
	for n in get_children():
		if n is VisualInstance3D and (n.name == "Suelo" or String(n.name).begins_with("Cubo") or n.name == "Sol") and n.visible:
			n.visible = false
			_gas_ocultos.append(n)
	if we != null and _gas != null:
		we.environment = _gas.entorno()


func _quitar_gas() -> void:
	_gas_modo = 0
	if _gas != null and is_instance_valid(_gas):
		remove_child(_gas)
		_gas.queue_free()
		var we: WorldEnvironment = get_node_or_null("Ambiente") as WorldEnvironment
		if we != null and _gas_env_previo != null:
			we.environment = _gas_env_previo
		for n in _gas_ocultos:
			if is_instance_valid(n):
				n.visible = true
		_gas_ocultos.clear()
		if _pj != null:
			_pj.visible = true
		_cam.make_current()
		_panel_visible = true
	_gas = null


func _quitar_masa() -> void:
	if _masa != null and is_instance_valid(_masa):
		_masa.queue_free()
	_masa = null
	_masa_modo = 0
	_obst_esfera = false


## Tras colocar un haz: pone la masa (si hay modo) con el origen, la dirección y el obstáculo de ESTE haz, y le quita al toy la salpicadura plana.
func _actualizar_masa(e) -> void:
	if _masa_modo == 0 or e.figura != FuegoToy.Figura.HAZ:
		return
	# 13/11 (Pablo: «todo vs muro da fuego»): la masa (HazMasaVista) es FUEGO y solo fuego (lenguas, humo y brasas). Con otro elemento (Z) el F12 dejaba el haz
	# toy del elemento contra el muro y le ponía encima la masa de fuego. Ahora, con otro elemento, F12 pone solo el haz toy del elemento contra el muro / la
	# esfera, con su propio choque. El gas de cada elemento (con su choque propio) es Mayús+F12.
	if elemento != "fuego":
		if _masa != null and is_instance_valid(_masa):
			_masa.queue_free()
		_masa = null
		return
	if _masa == null or not is_instance_valid(_masa):
		_masa = HazMasaVista.new()
		_masa.name = "HazMasa"
		add_child(_masa)
	var dir: Vector3 = -e.global_basis.z
	var h: float = maxf(e.semieje_y, 0.4)
	_masa.sim.configurar(e.global_position + Vector3(0, h, 0), dir, e.semieje_x * 2.0)
	if _muro_haz_nodo != null and is_instance_valid(_muro_haz_nodo) and _muro_haz_activo:
		if _obst_esfera:
			_masa.sim.poner_esfera(_muro_haz_nodo.global_position, RADIO_ESFERA_HAZ)
		else:
			_masa.sim.poner_caja(_muro_haz_nodo.global_position, Vector3(0.5, 1.2, 0.15), _muro_haz_nodo.global_basis)
	else:
		_masa.sim.quitar_obstaculo()
	if masa_sin_lamina:
		for patron in ["Salpicadura*", "ChispasChoque*", "Brasas*"]:
			for n in e.find_children(patron, "", true, false):
				n.queue_free()
	_masa.alimentar()


func _quitar_muro_haz() -> void:
	if _muro_haz_nodo != null and is_instance_valid(_muro_haz_nodo):
		_muro_haz_nodo.queue_free()
	_muro_haz_nodo = null


## 7/11/2026 (Pablo: «integra todo en un laboratorio para revisar todos los elementos»): LA PARRILLA. Los SIETE elementos con toy a la vez, uno al lado de otro, todos con la MISMA figura y
## el mismo tamaño, para compararlos de un vistazo en lugar de ir ciclando con Z y acordarse del anterior. Cada uno con su rótulo delante. 4 la monta (y la rehace con la figura de al lado si ya
## está puesta), 8 cambia de figura sin moverse (bola → muro → pilar → barrera → haz). X la quita, como a todo lo demás. No inventa nada: cada toy se crea con el mismo `definir` que usa F7.
const META_PARRILLA: StringName = &"parrilla_lab"   ## marca de lo que montó la parrilla, para quitarlo sin tocar el resto
const PARRILLA_PASO: float = 2.6                   ## m entre un elemento y el siguiente
const PARRILLA_HUECO: float = 1.2                  ## m de aire entre un elemento y el de al lado (el paso sale del ancho de la figura mas esto)
const PARRILLA_CAMARA_ATRAS: float = 0.72          ## x el ancho de la fila: lo justo para que entren los siete (con 96 grados de campo horizontal, media anchura / tan(48) y un margen)
const PARRILLA_CAMARA_ALTO: float = 0.14           ## x el ancho de la fila: la altura de esa camara (minimo PARRILLA_CAMARA_ALTO_MIN)
const PARRILLA_CAMARA_ALTO_MIN: float = 3.0        ## m
const PARRILLA_ALTO_ROTULO: float = 2.6            ## m sobre el suelo a los que va el nombre

func parrilla(fig_i: int) -> void:
	_toy = true
	_param_i = clampi(fig_i, 0, FIGURAS_PARAM.size() - 1)
	_quitar_parrilla()
	var d: Array = FIGURAS_PARAM[_param_i]
	var s: Vector3 = d[2]
	var pie: Vector3 = _pj.global_position
	var lado := Vector3(_dir.z, 0.0, -_dir.x)                                   # la derecha de la jugadora: la fila se abre a lo ancho de la cámara
	var paso: float = maxf(PARRILLA_PASO, s.x * 2.0 + PARRILLA_HUECO)           # el muro mide 3,45 de semieje: con un paso fijo los siete se tocaban y parecían una sola cinta
	var centro: float = float(ELEMENTOS_TOY.size() - 1) * 0.5
	for i in ELEMENTOS_TOY.size():
		var el: String = ELEMENTOS_TOY[i]
		var e = _nuevo_toy_de(el)
		e.definir(d[0], s.x, s.y, s.z, false)
		_aplicar_mandos_toy(e)
		_efectos.add_child(e)
		e.set_meta(META_PARRILLA, true)
		var sitio: Vector3 = pie + _dir * DISTANCIA_EFECTO + lado * ((float(i) - centro) * paso)
		match int(d[0]):
			FuegoToy.Figura.BOLA:
				e.global_position = sitio + Vector3(0, 1.0, 0)
			FuegoToy.Figura.HAZ:
				e.global_position = sitio - _dir * (DISTANCIA_EFECTO - 0.5)     # el haz sale de la altura de la mano hacia delante, como en F7
				e.look_at(e.global_position + _dir, Vector3.UP)
			_:
				e.global_position = sitio
				e.look_at(e.global_position + _dir, Vector3.UP)
		e.lanzar(-1.0)
		var r := Label3D.new()
		r.text = el.to_upper()
		r.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		r.pixel_size = 0.005
		r.modulate = Color(1, 1, 1)
		r.outline_size = 10
		_efectos.add_child(r)
		r.set_meta(META_PARRILLA, true)
		r.global_position = sitio + Vector3(0, PARRILLA_ALTO_ROTULO, 0)
		ultimo_efecto = e
	# la cámara, FIJA y echada atrás lo que haga falta para que entren los siete: si siguiera a `ultimo_efecto` se iría al del extremo y la fila se saldría de cuadro
	var ancho: float = float(ELEMENTOS_TOY.size() - 1) * paso
	var centro_fila: Vector3 = pie + _dir * DISTANCIA_EFECTO + Vector3(0, 0.9, 0)
	camara_fija = {"desde": centro_fila - _dir * (ancho * PARRILLA_CAMARA_ATRAS) + Vector3(0, maxf(ancho * PARRILLA_CAMARA_ALTO, PARRILLA_CAMARA_ALTO_MIN), 0), "mira": centro_fila}


## ¿Hay parrilla puesta? (para que 4 la rehaga con la figura siguiente en vez de amontonar otra encima)
func hay_parrilla() -> bool:
	for n in _efectos.get_children():
		if (n as Node).has_meta(META_PARRILLA):
			return true
	return false


func _quitar_parrilla() -> void:
	for n in _efectos.get_children():
		if (n as Node).has_meta(META_PARRILLA):
			(n as Node).queue_free()


## Un toy del elemento que se le pida (no del activo): lo que necesita la parrilla para tenerlos todos a la vez.
func _nuevo_toy_de(el: String) -> Node3D:
	var antes: String = elemento
	elemento = el
	var e: Node3D = _nuevo_toy()
	elemento = antes
	return e


func _quitar_param() -> void:
	if _param != null and is_instance_valid(_param):
		_bolas = _bolas.filter(func(b: Dictionary) -> bool: return b["nodo"] != _param)
		_param.get_parent().remove_child(_param)
		_param.queue_free()
	_param = null


## U/J, I/K, O/L: sube o baja un semieje (x, y, z) un 20 %. La geometría se rehace sola.
func eje_param(eje: int, signo: int) -> void:
	if _param == null or not is_instance_valid(_param):
		fuego_param(maxi(_param_i, 0))
	var f: float = PASO_EJE if signo > 0 else 1.0 / PASO_EJE
	if _param.figura == FuegoToy.Figura.HAZ:
		_muro_haz(_param, (clampf(_param.semieje_x * f, 0.05, 8.0) if eje == 0 else _param.semieje_x) * 2.0, _param.global_position, -_param.global_basis.z)
	match eje:
		0: _param.semieje_x = clampf(_param.semieje_x * f, 0.05, 8.0)
		1: _param.semieje_y = clampf(_param.semieje_y * f, 0.05, 8.0)
		2: _param.semieje_z = clampf(_param.semieje_z * f, 0.05, 8.0)


## V: la bola (solo la figura bola) vuela en bucle por delante de la jugadora, o vuelve a quedarse quieta.
func viaja_param() -> void:
	if _param != null and is_instance_valid(_param) and int(_param.figura) != 0:
		_morir_y_rehacer_param()
		return
	if _param == null or not is_instance_valid(_param):
		fuego_param(0)
	_param.viaja = not _param.viaja
	if _param.viaja:
		_lanzar_param_en_vuelo()
	else:
		_bolas = _bolas.filter(func(b: Dictionary) -> bool: return b["nodo"] != _param)
		_param.rotation = Vector3.ZERO
		_param.global_position = _pj.global_position + _dir * DISTANCIA_EFECTO + Vector3(0, 1.0, 0)


## V con una figura que no es la bola (pilar, haz...): la hace MORIR (el pilar se desploma y deja charco; el haz se suelta) y 2,4 s después la vuelve a hacer nacer.
func _morir_y_rehacer_param() -> void:
	var fig: int = int(_param.figura)
	_param.morir()
	await get_tree().create_timer(2.4).timeout
	if _param == null or not is_instance_valid(_param):
		fuego_param(fig)


## P: EXPLOSIÓN DE ÁREA 3 m delante de la jugadora. Con agua es ImpactoAguaToy.Variante.AREA (radio 1,8 m); con fuego, el impacto de suelo grande.
func explosion_area(radio: float = RADIO_AREA_LAB) -> Node3D:
	_toy = true
	var imp: Node3D = _nuevo_impacto(0 if elemento == "fuego" else 3, Vector3.UP, radio * 0.5 if elemento == "fuego" else radio)
	_efectos.add_child(imp)
	imp.global_position = Vector3(_pj.global_position.x, 0.0, _pj.global_position.z) + _dir * 3.5
	ultimo_efecto = imp
	return imp


func _lanzar_param_en_vuelo() -> void:
	var o: Vector3 = _pj.global_position + Vector3(0, ALTURA_MANO, 0) + _dir * 0.5
	_param.global_position = o
	_param.look_at(o + _dir, Vector3.UP)      # su -Z mira hacia donde vuela
	_bolas.append({"nodo": _param, "origen": o, "bucle": true})


func _texto_param() -> String:
	if _param == null or not is_instance_valid(_param):
		return "\n%s PARAMETRICO: F7 figura (bola > muro > pilar > barrera > haz) · F9 hechizo de ejemplo · U/J x · I/K y · O/L z · V bola en vuelo · F8 tamano de la prueba 3 · Z fuego/agua/hielo/rayo/magma/viento/tierra" % elemento.to_upper()
	return "\n%s PARAMETRICO [%s] x %.2f · y %.2f · z %.2f m%s  (F7 figura · F9 hechizo · U/J x · I/K y · O/L z · V vuelo · F8 prueba 3 · Z fuego/agua/hielo/rayo/magma/viento/tierra)" % [
		_nombre_toy(_param), ["bola", "muro", "pilar", "barrera", "haz"][int(_param.figura)], _param.semieje_x, _param.semieje_y, _param.semieje_z, " · EN VUELO" if _param.viaja else ""]


## Diez muros en dos filas, para leer el fps con el presupuesto a tope.
func diez_muros(toon: bool = false, toy: bool = false) -> void:
	_toy = toy
	var ruta: String = ESCENA_TOY["muro_toy"] if toy else (ESCENA_MURO_TOON if toon else ESCENA_MURO)
	if not ResourceLoader.exists(ruta):
		return
	for i in DIEZ_MUROS:
		var e: Node3D = (load(ruta) as PackedScene).instantiate() as Node3D
		_efectos.add_child(e)
		if toon:
			_aplicar_mandos_toon(e)
		if toy:
			_aplicar_mandos_toy(e)
		e.global_position = Vector3(-7.0 + float(i % 5) * 3.5, 0.0, -6.0 + float(i / 5) * 5.0)
		e.rotation_degrees = Vector3(0, 90.0, 0)
		e.call("lanzar", VIDA_MURO)
		ultimo_efecto = e


# ---------------------------------------------------------------- mandos del fuego toon ----------------------------------------------------------------

## Materiales de fuego (los de los planos) de un efecto toon.
func _materiales_toon(e: Node) -> Array:
	var r: Array = []
	for n in e.find_children("*", "GeometryInstance3D", true, false):
		var m: ShaderMaterial = (n as GeometryInstance3D).material_override as ShaderMaterial
		if m != null and m.shader != null and m.shader.resource_path.get_file() in ["fuego_toon.gdshader", "lengua_toon.gdshader", "cinta_toon.gdshader", "base_toon.gdshader", "halo_toon.gdshader", "chispa_toon.gdshader"]:
			r.append(m)
	return r


func _valor_mando_toon(i: int) -> float:
	var d: Array = MANDOS_TOON[i]
	return float(_valores_toon.get(d[0], d[4]))


## Pone en un efecto toon los valores que el usuario ha movido con el teclado.
func _aplicar_mandos_toon(e: Node) -> void:
	if _valores_toon.has("fps"):
		for gp in e.find_children("*", "GPUParticles3D", true, false):
			(gp as GPUParticles3D).fixed_fps = int(_valores_toon["fps"])   # las partículas llevan su propio fps
	for m in _materiales_toon(e):
		for i in MANDOS_TOON.size():
			var nombre: String = MANDOS_TOON[i][0]
			if not _valores_toon.has(nombre):
				continue
			if nombre == "rampa":
				m.set_shader_parameter("rampa", load(RAMPAS_TOON[int(_valores_toon[nombre]) % RAMPAS_TOON.size()]))
			else:
				m.set_shader_parameter(nombre, _valores_toon[nombre])


## Sube (+1) o baja (−1) un mando un paso, dentro de su rango, en todos los muros toon vivos.
func mover_mando_toon(i: int, signo: int) -> void:
	if _toy:
		var dt: Array = MANDOS_TOY[i]
		_valores_toy[dt[0]] = snappedf(clampf(_valor_mando_toy(i) + float(signo) * float(dt[3]), float(dt[1]), float(dt[2])), 0.001)
		for e in _efectos.get_children():
			_aplicar_mandos_toy(e)
		return
	var d: Array = MANDOS_TOON[i]
	var nuevo: float
	if d[0] == "rampa":
		nuevo = float((int(_valor_mando_toon(i)) + signo + RAMPAS_TOON.size()) % RAMPAS_TOON.size())
	else:
		nuevo = clampf(_valor_mando_toon(i) + float(signo) * float(d[3]), float(d[1]), float(d[2]))
	_valores_toon[d[0]] = nuevo
	for e in _efectos.get_children():
		_aplicar_mandos_toon(e)


func reponer_mando_toon(i: int) -> void:
	if _toy:
		_valores_toy.erase(MANDOS_TOY[i][0])
		for e in _efectos.get_children():
			if e.has_method("lanzar"):
				e.set(MANDOS_TOY[i][0], MANDOS_TOY[i][4])
		return
	_valores_toon.erase(MANDOS_TOON[i][0])
	var d: Array = MANDOS_TOON[i]
	for e in _efectos.get_children():
		for m in _materiales_toon(e):
			if d[0] == "rampa":
				m.set_shader_parameter("rampa", load(RAMPAS_TOON[0]))
			else:
				m.set_shader_parameter(d[0], d[4])


func _n_mandos() -> int:
	return MANDOS_TOY.size() if _toy else MANDOS_TOON.size()


func _valor_mando_toy(i: int) -> float:
	return float(_valores_toy.get(MANDOS_TOY[i][0], MANDOS_TOY[i][4]))


## Pone en un efecto de la prueba 3 los valores que se han movido con el teclado (el raíz es un EfectoToy: son sus exports).
func _aplicar_mandos_toy(e: Node) -> void:
	if not e.has_method("lanzar"):
		return
	for k in _valores_toy:
		e.set(k, _valores_toy[k])


func _texto_mandos_toon() -> String:
	if _toy:
		var st: String = "MANDOS TOY (RePág/AvPág elige · +/− cambia · Retroceso repone):"
		for i in MANDOS_TOY.size():
			st += "\n%s %s %.2f" % [">" if i == _mando_toon else " ", String(MANDOS_TOY[i][0]), _valor_mando_toy(i)]
		return st
	var s: String = "MANDOS TOON (RePág/AvPág elige · +/− cambia · Retroceso repone):"
	for i in MANDOS_TOON.size():
		var d: Array = MANDOS_TOON[i]
		var v: float = _valor_mando_toon(i)
		var txt: String = ["fuego", "azul"][int(v) % 2] if d[0] == "rampa" else ("%.2f" % v)
		s += "\n%s %s %s" % [">" if i == _mando_toon else " ", String(d[0]), txt]
	return s


func limpiar() -> void:
	for h in _efectos.get_children():
		h.queue_free()
	_bolas.clear()
	ultimo_efecto = null
	camara_fija = {}                       # 7/11: si estaba puesta la parrilla, la cámara vuelve a seguir a la jugadora
	if _pared != null and is_instance_valid(_pared):
		_pared.queue_free()
	_pared = null
	_quitar_muro_haz()
	_quitar_masa()
	_quitar_gas()


# ---------------------------------------------------------------- carga e impacto del fuego (FuegoToy / ImpactoFuegoToy) ----------------------------------------------------------------

func _mano() -> Vector3:
	return _pj.global_position + Vector3(0, ALTURA_MANO, 0) + _dir * 0.5


## Pared de prueba perpendicular al tiro, a ALCANCE_BOLA m de la mano (su cara delantera está justo ahí).
func _poner_pared() -> void:
	if _pared != null and is_instance_valid(_pared):
		_pared.queue_free()
	_pared = Node3D.new()
	_pared.name = "ParedImpacto"
	var mi: MeshInstance3D = MeshInstance3D.new()
	var bm: BoxMesh = BoxMesh.new()
	bm.size = Vector3(9.0, 3.2, 0.3)
	mi.mesh = bm
	var mt: StandardMaterial3D = StandardMaterial3D.new()
	mt.albedo_color = Color(0.56, 0.52, 0.47)
	mt.roughness = 0.95
	mi.material_override = mt
	mi.position = Vector3(0, 1.6, 0)
	_pared.add_child(mi)
	add_child(_pared)
	var pie: Vector3 = _pj.global_position
	_pared.global_position = Vector3(pie.x, 0.0, pie.z) + _dir * (ALCANCE_BOLA + 0.15)       # la cara delantera queda a ALCANCE_BOLA m de la jugadora
	_pared.look_at(_pared.global_position + _dir, Vector3.UP)


func _aplicar_mandos_carga(e: Node) -> void:
	for k in _valores_carga:
		e.set(k, bool(_valores_carga[k]) if k == "carga_bola_visible" else _valores_carga[k])


func mover_mando_carga(i: int, signo: int) -> void:
	if i >= MANDOS_CARGA.size():
		var di: Array = MANDOS_IMPACTO[i - MANDOS_CARGA.size()]
		var vi: float = clampf(_valor_impacto(di[0]) + float(signo) * float(di[3]), float(di[1]), float(di[2]))
		if di[0] == "tam_estallido":
			ImpactoFuegoToy.tam_estallido = snappedf(vi, 0.001)
		else:
			ImpactoFuegoToy.vel_flipbook = snappedf(vi, 0.001)
		return
	var d: Array = MANDOS_CARGA[i]
	var v: float = float(_valores_carga.get(d[0], d[4])) + float(signo) * float(d[3])
	v = clampf(v, float(d[1]), float(d[2]))
	_valores_carga[d[0]] = int(round(v)) if (d[0] == "carga_chispas" or d[0] == "carga_bola_visible") else snappedf(v, 0.001)
	for e in _efectos.get_children():
		if _es_toy(e):
			_aplicar_mandos_carga(e)


func _valor_impacto(nombre: String) -> float:
	return ImpactoFuegoToy.tam_estallido if nombre == "tam_estallido" else ImpactoFuegoToy.vel_flipbook


## Y: recorre el estilo de los impactos nuevos: C (golpe sutil + chispas hacia afuera, por defecto) → A (estallido cartoon) → B (bola de fuego redonda) → C.
func alternar_estilo_impacto() -> void:
	match ImpactoFuegoToy.estilo:
		ImpactoFuegoToy.Estilo.C:
			ImpactoFuegoToy.estilo = ImpactoFuegoToy.Estilo.A
		ImpactoFuegoToy.Estilo.A:
			ImpactoFuegoToy.estilo = ImpactoFuegoToy.Estilo.B
		_:
			ImpactoFuegoToy.estilo = ImpactoFuegoToy.Estilo.C


func nombre_estilo_impacto() -> String:
	match ImpactoFuegoToy.estilo:
		ImpactoFuegoToy.Estilo.A:
			return "A (estallido cartoon Ex1d)"
		ImpactoFuegoToy.Estilo.B:
			return "B (bola de fuego, flipbook)"
	return "C (golpe sutil + chispas)"


func _texto_carga() -> String:
	var s: String = "\nELEMENTO: %s (Z cicla fuego/agua/hielo/rayo/magma/viento/tierra)  ·  CARGA / IMPACTO [impacto %s]: G carga>suelta>vuelo>pared · B pared · N suelo · M fin · R rebote · P explosion de AREA (agua, hielo, rayo, magma; el pilar de F7 nace solo, V lo hace morir) · Y estilo C/A/B (solo fuego) · T mando · Q- E+  |" % [
		elemento.to_upper(), nombre_estilo_impacto() if elemento == "fuego" else {"agua": "salpicadura de agua", "hielo": "esquirlas de hielo", "rayo": "descarga", "magma": "esquirlas y crater de magma", "viento": "soplo de jirones y hojas", "tierra": "piedrecitas y polvo"}[elemento]]
	for i in MANDOS_CARGA.size():
		var d: Array = MANDOS_CARGA[i]
		s += " %s%s %.2f" % [">" if i == _mando_carga else "", String(d[0]).replace("carga_", ""), float(_valores_carga.get(d[0], d[4]))]
	for j in MANDOS_IMPACTO.size():
		var di: Array = MANDOS_IMPACTO[j]
		s += " %s%s %.2f" % [">" if MANDOS_CARGA.size() + j == _mando_carga else "", String(di[0]), _valor_impacto(di[0])]
	return s


## G: brillo y chispas en la mano durante DURACION_CARGA_LAB s, se sostiene SOSTEN_CARGA_LAB s más (respira), se suelta (la bola aparece con un pop), vuela hasta la pared y el impacto sale por su normal.
func carga_completa(radio: float = RADIO_BOLA_LAB) -> Node3D:
	_toy = true
	_poner_pared()
	var e = _nuevo_toy()
	_aplicar_mandos_toy(e)
	_aplicar_mandos_carga(e)
	_efectos.add_child(e)
	e.global_position = _mano()
	e.look_at(e.global_position + _dir, Vector3.UP)
	e.empezar_carga(DURACION_CARGA_LAB, radio)
	ultimo_efecto = e
	_suelta_y_vuela(e, DURACION_CARGA_LAB + SOSTEN_CARGA_LAB, "golpe")
	return e


## M / R: carga corta y proyectil que (M) se agota en el aire a 3,5 m o (R) rebota en la pared y se agota 2 m después.
func lanzar_proyectil(modo: String, radio: float = RADIO_BOLA_LAB) -> Node3D:
	_toy = true
	if modo == "rebote":
		_poner_pared()
	var e = _nuevo_toy()
	_aplicar_mandos_toy(e)
	_aplicar_mandos_carga(e)
	_efectos.add_child(e)
	e.global_position = _mano()
	e.look_at(e.global_position + _dir, Vector3.UP)
	e.empezar_carga(0.35, radio)
	ultimo_efecto = e
	_suelta_y_vuela(e, 0.4, modo)
	return e


func _suelta_y_vuela(e: Node3D, tras: float, modo: String) -> void:
	var dir: Vector3 = _dir
	await get_tree().create_timer(tras).timeout
	if not is_instance_valid(e) or not e.is_inside_tree():
		return
	e.call("soltar", dir)
	_bolas.append({"nodo": e, "origen": e.global_position, "dir": dir, "modo": modo, "alcance": 3.5 if modo == "fin" else ALCANCE_BOLA - 0.5, "normal": -dir})


## B: el impacto solo (sin bola) en la pared de prueba, orientado por su normal.
func impacto_pared(variante: int = 0) -> Node3D:
	_toy = true
	_poner_pared()
	var imp: Node3D = _nuevo_impacto(variante, -_dir, RADIO_BOLA_LAB)
	_efectos.add_child(imp)
	imp.global_position = _mano() + _dir * (ALCANCE_BOLA - 0.5)
	ultimo_efecto = imp
	return imp


## N: el impacto solo en el suelo (corona hacia arriba).
func impacto_suelo(variante: int = 0) -> Node3D:
	_toy = true
	var imp: Node3D = _nuevo_impacto(variante, Vector3.UP, RADIO_BOLA_LAB)
	_efectos.add_child(imp)
	imp.global_position = Vector3(_pj.global_position.x, 0.0, _pj.global_position.z) + _dir * 3.0
	ultimo_efecto = imp
	return imp


func _mover_bolas(delta: float) -> void:
	var quedan: Array = []
	for b in _bolas:
		var n: Node3D = b["nodo"]
		if not is_instance_valid(n) or not n.is_inside_tree():
			continue
		if b.has("modo"):
			var dv: Vector3 = b["dir"]
			if (n.global_position - (b["origen"] as Vector3)).length() >= float(b["alcance"]):
				var punto: Vector3 = n.global_position
				match String(b["modo"]):
					"golpe":
						n.call("impactar_en", punto, b["normal"])
					"rebote":
						var nd: Vector3 = n.call("rebotar", punto, b["normal"])
						quedan.append({"nodo": n, "origen": punto, "dir": nd, "modo": "fin", "alcance": 2.0, "normal": Vector3.UP})
					_:
						n.call("terminar_sin_choque")
				continue
			n.global_position += dv * VEL_BOLA * delta
			quedan.append(b)
			continue
		var d: Vector3 = (n.global_position - (b["origen"] as Vector3))
		if d.length() >= ALCANCE_BOLA and b.get("bucle", false):
			n.global_position = b["origen"]          # el FuegoToy en vuelo (V) da vueltas: vuelve a la mano y sigue
			quedan.append(b)
			continue
		if d.length() >= ALCANCE_BOLA:
			n.global_position.y = 0.05
			n.call("impactar")
			if _efectos.get_child_count() > 0 and _efectos.get_child(_efectos.get_child_count() - 1) != n:
				ultimo_efecto = _efectos.get_child(_efectos.get_child_count() - 1) as Node3D   # las cámaras cerca / lejos miran la llamarada
			continue
		n.global_position += _dir * VEL_BOLA * delta
		quedan.append(b)
	_bolas = quedan


# ---------------------------------------------------------------- gesto de casteo (19/11) ----------------------------------------------------------------

func tecla_gesto(mayus: bool) -> void:
	if mayus:
		Engine.time_scale = 1.0 if Engine.time_scale < 0.99 else CAMARA_LENTA
	else:
		gesto_activo = not gesto_activo


## El cast point (id de CastPoints) que el juego usaría con esta figura; "" si no hay.
## 7/12: con `CastPoints.usar_familia` (lo del juego) lo dice la tabla por familia VFX (`CastPoints.POR_FAMILIA`); si no, el nombre derivado de antes.
static func gesto_de(figura: int) -> String:
	var i: int = clampi(figura, 0, GESTO_DE_FIGURA.size() - 1)
	if CastPoints.usar_familia:
		var id: String = String(CastPoints.POR_FAMILIA.get(FAMILIA_DE_FIGURA[i], ""))
		if CastPoints.existe(id):
			return id
	return CastPoints.variacion_de(String(GESTO_DE_FIGURA[i]))


## La jugadora hace el gesto de la figura de `e` y el efecto nace en el instante (como Lanzador3D con el cast point). Sin clip, sale ya.
func _gesto_y_lanzar(e, giro: float) -> void:
	var id: String = gesto_de(int(e.figura))
	var es_haz: bool = int(e.figura) == FuegoToy.Figura.HAZ
	var sostener: float = Hechizo.HAZ_DURA_S if es_haz else -1.0
	if id == "" or not empezar_gesto(id, sostener):
		_poner_param_ya(e, giro)
		return
	if _gesto_pendiente != null and is_instance_valid(_gesto_pendiente) and not _gesto_pendiente.is_inside_tree():
		_gesto_pendiente.free()
	_gesto_pendiente = e
	await get_tree().create_timer(maxf(float(_gesto["t_inst"]) - float(_gesto["a"]), 0.0) / maxf(float(_gesto["vel"]), 0.01)).timeout
	if _gesto_pendiente != e or not is_instance_valid(e):
		return                                                        # otro lanzamiento lo ha sustituido
	_gesto_pendiente = null
	_poner_param_ya(e, giro, Hechizo.HAZ_DURA_S if es_haz else -1.0)


## Empieza el gesto `id` (recorte del clip, a su velocidad) con el libro en la mano. `sostener` ≥ 0: s que se queda congelado en el instante (si no, el de la tabla).
## El lab no usa el árbol de animación del juego: el clip va directo por el AnimationPlayer. Devuelve false si este modelo no tiene el clip.
func empezar_gesto(id: String, sostener: float = -1.0) -> bool:
	var d: Dictionary = CastPoints.datos(id)
	var clip: String = _pj.clip_de(CastPoints.rol_clip(id))
	if clip == "":
		clip = _pj.clip_de(String(d.get("clip", "")))
	if clip == "" or d.is_empty():
		return false
	var largo: float = _pj._ap.get_animation(clip).length
	var rec: Vector2 = CastPoints.recorte(id)
	var a: float = rec.x * largo
	var b: float = rec.y * largo
	var vel: float = float(d["velocidad"]) / maxf(CastPoints.escala_tiempo(elemento), 0.05)
	if _pj.has_method("libro_en_manos"):
		_pj.libro_en_manos(true, 0.25, CastPoints.mano_libro(id), true)
	_pj._ap.play(clip, 0.12, vel)
	_pj._ap.seek(a, true)
	_gesto = {"id": id, "clip": clip, "a": a, "b": b, "t_inst": a + clampf(float(d["instante"]), 0.0, 1.0) * (b - a), "vel": vel,
		"sostener": sostener if sostener >= 0.0 else float(d["sostener"]), "hold": 0.0, "paso": false}
	return true


func _avanzar_gesto(delta: float) -> void:
	if _gesto.is_empty() or _pj._ap == null:
		return
	if float(_gesto["hold"]) > 0.0:
		_gesto["hold"] = float(_gesto["hold"]) - delta
		if float(_gesto["hold"]) <= 0.0:
			_pj._ap.play()                                              # sigue desde el instante
		return
	var t: float = _pj._ap.current_animation_position
	if not bool(_gesto["paso"]) and t >= float(_gesto["t_inst"]):
		_gesto["paso"] = true
		if float(_gesto["sostener"]) > 0.0:
			_pj._ap.pause()                                             # la mano se queda ahí lo que dure
			_gesto["hold"] = float(_gesto["sostener"])
			return
	if t >= float(_gesto["b"]) - 0.001 or _pj._ap.current_animation != String(_gesto["clip"]):
		_gesto = {}
		if _pj.has_method("libro_en_manos"):
			_pj.libro_en_manos(false)
		_clip("idle")


## (pruebas y capturas) el gesto en curso: {id, sostenido (bool), fase: "" | "hacia" | "sostiene" | "vuelve"}.
func estado_gesto() -> Dictionary:
	if _gesto.is_empty():
		return {"id": "", "fase": ""}
	return {"id": String(_gesto["id"]), "fase": "sostiene" if float(_gesto["hold"]) > 0.0 else ("vuelve" if bool(_gesto["paso"]) else "hacia")}


# ---------------------------------------------------------------- cámara libre (19/11) ----------------------------------------------------------------

func reponer_camara_libre() -> void:
	_orb_yaw = atan2(-_dir.x, -_dir.z) + 0.6
	_orb_pitch = 0.45
	_orb_dist = 6.0
	_orb_pan = Vector3.ZERO


func _raton_camara_libre(ev: InputEvent) -> void:
	if ev is InputEventMouseButton and (ev as InputEventMouseButton).pressed:
		var bi: int = (ev as InputEventMouseButton).button_index
		if bi == MOUSE_BUTTON_WHEEL_UP:
			_orb_dist = clampf(_orb_dist * 0.9, ORB_DIST.x, ORB_DIST.y)
		elif bi == MOUSE_BUTTON_WHEEL_DOWN:
			_orb_dist = clampf(_orb_dist / 0.9, ORB_DIST.x, ORB_DIST.y)
	elif ev is InputEventMouseMotion:
		var mm: InputEventMouseMotion = ev
		if mm.button_mask & MOUSE_BUTTON_MASK_RIGHT:
			_orb_yaw -= mm.relative.x * 0.008
			_orb_pitch = clampf(_orb_pitch + mm.relative.y * 0.006, -0.2, 1.5)
		elif mm.button_mask & MOUSE_BUTTON_MASK_MIDDLE and _cam != null:
			var k: float = _orb_dist * 0.0015
			_orb_pan += (-_cam.global_basis.x * mm.relative.x + _cam.global_basis.y * mm.relative.y) * k


func _teclado_camara_libre(delta: float) -> void:
	if camara_actual != CAMARAS.find("libre"):
		return
	var d: float = delta / maxf(Engine.time_scale, 0.01)                 # la cámara va a su ritmo aunque el mundo vaya a cámara lenta
	if Input.is_key_pressed(KEY_KP_4):
		_orb_yaw += ORB_GIRO_S * d
	if Input.is_key_pressed(KEY_KP_6):
		_orb_yaw -= ORB_GIRO_S * d
	if Input.is_key_pressed(KEY_KP_8):
		_orb_pitch = clampf(_orb_pitch + ORB_GIRO_S * 0.6 * d, -0.2, 1.5)
	if Input.is_key_pressed(KEY_KP_2):
		_orb_pitch = clampf(_orb_pitch - ORB_GIRO_S * 0.6 * d, -0.2, 1.5)
	if Input.is_key_pressed(KEY_KP_7):
		_orb_dist = clampf(_orb_dist * (1.0 - 1.2 * d), ORB_DIST.x, ORB_DIST.y)
	if Input.is_key_pressed(KEY_KP_9):
		_orb_dist = clampf(_orb_dist * (1.0 + 1.2 * d), ORB_DIST.x, ORB_DIST.y)


func _camara_libre() -> void:
	var foco: Vector3 = _pj.global_position + Vector3(0, 0.9, 0) + _orb_pan
	var desde: Vector3 = foco + Vector3(sin(_orb_yaw) * cos(_orb_pitch), sin(_orb_pitch), cos(_orb_yaw) * cos(_orb_pitch)) * _orb_dist
	_cam.global_position = desde
	_cam.look_at(foco, Vector3.UP)


func _texto_gesto_camara() -> String:
	var eg: Dictionary = estado_gesto()
	var s: String = "\nGESTO DE CASTEO (Tab): %s%s · Mayús+Tab cámara lenta: %s" % ["SÍ: F7 / F8 / F9 lanzan con el gesto de la figura" if gesto_activo else "no",
		(" · ahora %s (%s)" % [eg["id"], eg["fase"]]) if String(eg["id"]) != "" else "", "SÍ (×%.2f)" % Engine.time_scale if Engine.time_scale < 0.99 else "no"]
	if camara_actual == CAMARAS.find("libre"):
		s += "\nCÁMARA LIBRE: ratón dcho. gira · rueda acerca · central desplaza · teclado num. 4/6 gira, 8/2 sube/baja, 7/9 acerca/aleja, 5 repone"
	return s


# ---------------------------------------------------------------- jugadora y cámara ----------------------------------------------------------------

func _andar(delta: float) -> void:
	var v: Vector3 = Vector3.ZERO
	if Input.is_key_pressed(KEY_LEFT) or Input.is_key_pressed(KEY_A):
		v.x -= 1.0
	if Input.is_key_pressed(KEY_RIGHT) or Input.is_key_pressed(KEY_D):
		v.x += 1.0
	if Input.is_key_pressed(KEY_UP) or Input.is_key_pressed(KEY_W):
		v.z -= 1.0
	if Input.is_key_pressed(KEY_DOWN) or Input.is_key_pressed(KEY_S):
		v.z += 1.0
	if v.length() > 0.0:
		v = v.normalized()
		_dir = v
		_pj.global_position += v * VEL_ANDAR * delta
		_pj.global_position.x = clampf(_pj.global_position.x, -LADO_MAPA * 0.5, LADO_MAPA * 0.5)
		_pj.global_position.z = clampf(_pj.global_position.z, -LADO_MAPA * 0.5, LADO_MAPA * 0.5)
		_pj.look_at(_pj.global_position + v, Vector3.UP)
		_pj.rotate_y(PI)      # los modelos miran a +Z
		_clip("walk")
	else:
		_clip("idle")


func poner_camara(i: int) -> void:
	camara_actual = clampi(i, 0, CAMARAS.size() - 1)
	_cam.projection = Camera3D.PROJECTION_ORTHOGONAL if camara_actual == 0 else Camera3D.PROJECTION_PERSPECTIVE
	_cam.size = TAM_CAMARA_JUEGO
	_cam.fov = 60.0
	if camara_actual == CAMARAS.find("libre"):
		reponer_camara_libre()
	_seguir_camara()


func _seguir_camara() -> void:
	if _cam == null or _pj == null:
		return
	var foco: Vector3 = _pj.global_position + Vector3(0, 0.85, 0)
	if camara_actual == 0:
		var atras: Vector3 = Vector3(0, sin(deg_to_rad(ELEVACION_JUEGO)), cos(deg_to_rad(ELEVACION_JUEGO))) * 20.0
		_cam.global_position = foco + atras
		_cam.look_at(foco, Vector3.UP)
		return
	if camara_actual == CAMARAS.find("libre"):
		_camara_libre()
		return
	if not camara_fija.is_empty():
		_cam.global_position = camara_fija["desde"]
		_cam.look_at(camara_fija["mira"], Vector3.UP)
		return
	var objetivo: Vector3 = foco + _dir * DISTANCIA_EFECTO
	if ultimo_efecto != null and is_instance_valid(ultimo_efecto) and ultimo_efecto.is_inside_tree():
		objetivo = ultimo_efecto.global_position + Vector3(0, 0.8, 0)
	var dist: float = DIST_CERCA if camara_actual == 1 else DIST_LEJOS
	if ultimo_efecto != null and is_instance_valid(ultimo_efecto):
		for clave in CAMARA_TOY:                     # los efectos grandes piden la cámara más atrás y más alta (la barrera mide 3 m, el pilar 4)
			if ultimo_efecto.name.begins_with(clave):
				dist *= float(CAMARA_TOY[clave][0])
				objetivo = ultimo_efecto.global_position + Vector3(0, float(CAMARA_TOY[clave][1]), 0)
	if is_instance_valid(ultimo_efecto) and _es_toy(ultimo_efecto):
		# FuegoToy / AguaToy: la cámara de cada figura de la prueba 3 (CAMARA_TOY) escalada por lo que crece o mengua respecto al tamaño validado
		var ft = ultimo_efecto
		var clave: String = ["", "Muro", "Pilar", "Barrera", "Muro"][int(ft.figura)]
		var fc: Array = CAMARA_TOY.get(clave, [1.0, 0.8])
		var ref_y: float = [FuegoToy.REF_BOLA.x, FuegoToy.REF_MURO.y, FuegoToy.REF_PILAR.y, FuegoToy.REF_BARRERA.y, FuegoToy.REF_HAZ.y][int(ft.figura)]
		var ext: float = ft.extension() / FuegoToy._extension_ref(int(ft.figura) as FuegoToy.Figura)
		dist *= float(fc[0]) * clampf(ext, 0.45, 3.5)
		var yo: float = ft.semieje_y if int(ft.figura) != FuegoToy.Figura.BOLA else maxf(ft.semieje_x, ft.semieje_z)
		objetivo = ft.global_position + Vector3(0, float(fc[1]) * yo / ref_y, 0)
		if int(ft.figura) == FuegoToy.Figura.HAZ:
			objetivo = ft.global_transform * Vector3(0, maxf(ft.semieje_y, 0.4), -ft.semieje_x)       # mira al centro del haz
	var lado: Vector3 = Vector3(-_dir.z, 0, _dir.x) * 0.6 - _dir * 0.8
	var desde: Vector3 = objetivo + lado.normalized() * dist + Vector3(0, dist * 0.35, 0)
	_cam.global_position = desde
	_cam.look_at(objetivo, Vector3.UP)


## [luces, partículas] visibles en el árbol de efectos (el mismo recuento que LabVfx3D).
func luces_y_particulas() -> Array:
	var luces: int = 0
	var part: int = 0
	for n in _efectos.find_children("*", "", true, false):
		if n is Light3D and (n as Light3D).visible:
			luces += 1
		elif n is GPUParticles3D and (n as GPUParticles3D).emitting:
			part += (n as GPUParticles3D).amount
	return [luces, part]


# ---------------------------------------------------------------- naturaleza del chamán goblin (5/11/2026): F10 barrera · F11 bola ----------------------------------------------------------------
## F10: la barrera de hierba y hojas a los pies de la cápsula. Cada pulsación hace lo siguiente: nacer → golpe → roto por golpes; otra vez nacer → golpe → quemado por fuego; y así alternando.
## F11: la bola de naturaleza en arco desde la mano, con su estela y hojas; al llegar estalla en hojas. Sin lógica de juego: es solo el aspecto (NaturalezaBarreraToy / NaturalezaProyectilToy).
var _nat_barrera: NaturalezaBarreraToy = null
var _nat_paso: int = 0
var _nat_quema: bool = false
var _nat_bolas: Array = []                        ## [{vfx, t, o, d}]


func naturaleza_barrera() -> NaturalezaBarreraToy:
	if _nat_barrera == null or not is_instance_valid(_nat_barrera) or _nat_barrera.estado != "activo":
		_nat_barrera = NaturalezaBarreraToy.new()
		_nat_barrera.name = "NaturalezaBarrera"
		_efectos.add_child(_nat_barrera)
		_nat_barrera.global_position = _pj.global_position
		_nat_barrera.montar(1.0)
		_nat_paso = 0
	elif _nat_paso == 0:
		_nat_barrera.poner_vida(0.7)
		_nat_barrera.golpe()
		_nat_paso = 1
	else:
		_nat_barrera.romper("fuego" if _nat_quema else "golpes")
		_nat_quema = not _nat_quema
	return _nat_barrera


func naturaleza_bola() -> NaturalezaProyectilToy:
	var v := NaturalezaProyectilToy.new()
	v.name = "NaturalezaBola"
	_efectos.add_child(v)
	var o: Vector3 = _mano()
	v.global_position = o
	v.montar(Color(0.55, 0.92, 0.3), o.y - ALTURA_MANO)
	_nat_bolas.append({"vfx": v, "t": 0.0, "o": o, "d": o + _dir * 6.0 + Vector3(0, -ALTURA_MANO, 0)})
	return v


func _mover_naturaleza(delta: float) -> void:
	for b in _nat_bolas.duplicate():
		var v: NaturalezaProyectilToy = b["vfx"]
		if v == null or not is_instance_valid(v):
			_nat_bolas.erase(b)
			continue
		b["t"] = float(b["t"]) + delta
		var k: float = clampf(float(b["t"]) / 1.4, 0.0, 1.0)
		if v.en_vuelo:
			var p: Vector3 = (b["o"] as Vector3).lerp(b["d"], k)
			p.y += 4.0 * 1.2 * k * (1.0 - k)
			v.global_position = p
			if k >= 1.0:
				v.estallar(p)
		elif float(b["t"]) > 4.0:
			v.queue_free()
			_nat_bolas.erase(b)
