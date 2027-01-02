extends "res://presentacion/prueba_test2.gd"
## Laboratorio de cámara EN PERSPECTIVA (4/12/2026). Compara en caliente, dentro del mismo nivel, la cámara actual con dos POC.
## No toca ningún archivo del juego: hereda de la maqueta
## y solo sobrescribe `_colocar_camara`, la entrada y `_process`.
##
## MODOS (Ins los cicla):
##   ORTO  la cámara de siempre. Todo va por `super`; solo se restaura lo que A y B cambian.
##   A     persecución elevada (estilo Mario). El ratón CAPTURADO gira la cámara (yaw) y regula a qué distancia cae el punto apuntado.
##         Encuadre fijo: los pies quedan al 65 % del alto (ENCUADRE). El punto apuntado P = pies + adelante · d_apunte (1-3 casillas)
##         se mueve aparte y la retícula va a donde cae P en pantalla. Z/C mantenidas también giran la cámara.
##   B     perspectiva elevada con giro fijo (estilo 3D World). Mira al foco de siempre; Z/C giran de 90° en 90°; ratón libre.
##
## TECLAS (F7, F8 y F9 NO sirven: F7 alterna el diorama y cambia de pigmento a la jugadora, F8 es VfxEstado y «detener» del editor,
## F9 HORNEA el nivel a disco; F10 es la capa de agua, F11 invoca un elemental y F12 es el PlayLog):
##   Ins = modo · Supr = preajuste · Fin = cielo/niebla · Mayús+Fin = oculta el texto del lab (7/12, MS-324) · Tab = cambiar de escena (bosque → cueva → ruinas → combate → alturas → escaleras → prueba A)
##   H = abre el libro (como la T), también en combate (en todo el juego desde el 4/12)
##   A: ratón = yaw y distancia del punto · rueda = distancia de la cámara · Esc suelta el cursor, clic lo recaptura · Z/C mantenidas giran
##   B: Z/C = giro de 90° · rueda = distancia · ratón libre
## Ratón en A: el cursor se suelta solo con el libro (o el inventario) abierto y se recaptura al cerrarlo.
##
## APUNTADO EN A: con el ratón capturado Godot da un `get_mouse_position()` que NO tiene por qué ser el centro de la ventana, así que un ayudante
## con prioridad de proceso alta (corre DESPUÉS del lanzador cada fotograma) llama a `Lanzador3D._actualizar_puntero(centro)` mientras
## `modo_lanzar`. Así la dirección del hechizo es «hacia donde mira la cámara» y `en_punto` / `posicion` caen en P. No se toca lanzador_3d.gd.

const ArteBosque = preload("res://presentacion/arte_bosque.gd")
## 5/12: la revisión de arte del bosque (presentacion/arte_bosque.gd) en las escenas de estilo bosque; Mayús+Ins alterna antes / después.
## Arranca ENCENDIDA. Sendero (casillas en orden) de cada nivel: la franja de hierba aplastada entre la salida y lo que hay que ver.
const SENDEROS: Dictionary = {
	"LabCamaraA": [Vector2i(6, 19), Vector2i(8, 17), Vector2i(10, 15), Vector2i(11, 13), Vector2i(12, 12)],
	"LabEscaleras": [Vector2i(4, 13), Vector2i(8, 13), Vector2i(11, 13)],
	"PilotoArteV3": [],      # 5/12: el piloto de arte V3 pinta su propio sendero (laboratorios/piloto_v3)
	"PilotoArteV8": [],
}
static var g_arte: bool = true
const PRUEBAS: Array[String] = [
	"res://laboratorios/LabCamaraPerspectiva3D.tscn",
	"res://laboratorios/LabCamaraPerspectivaCueva3D.tscn",
	"res://laboratorios/LabCamaraPerspectivaRuinas3D.tscn",     # 4/12: puzles y guardias con arqueros (RuinasCompactas)
	"res://laboratorios/LabCamaraPerspectivaCombate3D.tscn",    # 4/12: combate en cueva, 18 enemigos (PtCombate1)
	"res://laboratorios/LabCamaraPerspectivaAlturas3D.tscn",    # 4/12: tres alturas de terraza (Terra Fina)
	"res://laboratorios/LabCamaraPerspectivaEscaleras3D.tscn",  # 4/12: dos pisos con escaleras (LabEscaleras)
	"res://laboratorios/LabCamaraPerspectivaPruebaA3D.tscn"]    # 4/12: prueba de la cámara A (LabCamaraA), arranca en A

## --- Pisos y escaleras (4/12, Pablo: «meter unas escaleras para ver cómo se vería subir en pisos») ---
## Solo en los niveles de ESCENARIOS. 1 nivel = Terreno3D.ALTO_NIVEL (1,035 u); la jugadora sube 1 nivel por paso, así que cada casilla de
## escalera es un nivel, con una rampa dentro (rampas_acotadas) para que los pies suban sin saltos.
## Por nivel: {"pisos": [[x, y, ancho, alto, niveles]], "escaleras": [[casilla noroeste del bloque 2 × 2, nivel de abajo]]}.
const ESCENARIOS: Dictionary = {
	"LabEscaleras": {"pisos": [[5, 6, 12, 4, 2], [5, 2, 6, 4, 4]], "escaleras": [[Vector2i(11, 10), 0], [Vector2i(7, 6), 2]]},
	"LabCamaraA": {"pisos": [[8, 3, 8, 4, 2]], "escaleras": [[Vector2i(11, 7), 0]]},
	"PilotoArteV3": {"pisos": [[9, 4, 12, 5, 2]], "escaleras": [[Vector2i(14, 9), 0]]},      # 5/12: terraza del santuario castreño
	"PilotoArteV8": {"pisos": [[13, 4, 12, 7, 2]], "escaleras": [[Vector2i(17, 11), 0]]},     # 5/12: piloto V8 (mapa 40 × 40 del plano de exploración)
}
## 4/12, Pablo: «hay escaleras en los packs, usa eso». Cada escalera es `lost_stair_b` (Lost Cave): sube a lo largo de su X de 0,28 a 1,71 u
## en ~3 u (pendiente 0,43, la de un nivel por casilla). A escala 1,2 (uniforme, sin deformar) sube 2,05 u ≈ 2 niveles y ocupa 2 × 2 casillas.
## Las escaleras suben hacia el norte (fila menor).
const PIEZA_ESCALERA: String = "res://arte/lostcave/piezas/lost_stair_b.tscn"
const ESCALA_ESCALERA: float = 1.2
## El modelo se adelanta hacia el norte para que su último peldaño llegue al borde del bloque (su parte alta llana queda sobre el piso), y la
## rampa de los pies sigue su perfil: empieza a 0,2 u del borde sur (donde el perfil de los peldaños, prolongado, toca el suelo).
const ADELANTO_ESCALERA: float = 1.0
const INICIO_RAMPA: float = 0.2
const COLOR_PISO: Color = Color(0.45, 0.43, 0.39)
enum Modo { ORTO, A, B }
## [nombre, fov (°), elevación sobre la horizontal (°), distancia (u)]
## A4 (4/12, Pablo: «una versión A más cercana»): 6 u, algo menos picada. Es con la que se entra en A (Ins); Supr pasa por las demás.
const PRESETS_A: Array = [["A1", 55.0, 40.0, 10.0], ["A2", 50.0, 50.0, 12.0], ["A3", 60.0, 32.0, 8.0], ["A4", 55.0, 36.0, 7.0]]   # 4/12, Pablo: distancia 7 u (era 6)
const PRESET_A_ENTRADA: int = 3
const PRESETS_B: Array = [["B1", 40.0, 50.0, 18.0], ["B2", 30.0, 55.0, 24.0], ["B3", 50.0, 45.0, 14.0]]
const DIST_A: Vector2 = Vector2(3.5, 18.0)
const DIST_B: Vector2 = Vector2(8.0, 35.0)
const SENS_YAW: float = 0.10                 ## °/px del ratón horizontal (7/12, MS-310: era 0,15; la revisión del vídeo pedía un giro más contenido)
const SENS_APUNTE: float = 0.012             ## u de d_apunte por px del ratón vertical
const APUNTE_DEFECTO: float = 2.0            ## casillas
const APUNTE_MIN: float = 1.0                ## casillas
const APUNTE_MAX: float = 3.0                ## casillas
## 4/12 (Pablo: «no es una comparación justa»): el encuadre ya NO depende del apunte. La cámara mira siempre a un punto fijo por delante
## que deja los pies de la jugadora a esta fracción de la media pantalla por debajo del centro (0,3 → al 65 % del alto, por encima de la
## barra de hechizos). El punto apuntado se mueve aparte y la retícula va a donde cae en pantalla.
const ENCUADRE: float = 0.3
const MARGEN_ARRIBA: float = 0.85           ## el punto apuntado no sube de esta fracción de la media pantalla por encima del centro
const MOSTRAR_MIRILLA: bool = false
## Oclusiones en A y B (4/12, iteración acotada): el decorado que queda ENTRE la cámara y la jugadora se agujerea con trama en un círculo
## de este radio (u, medido a la distancia de la jugadora) alrededor de su pecho, con el mismo material Ocluso3D del juego. En ORTO sigue
## la regla del 4/11 (radio 0: decorado entero y la jugadora con contorno). Cubre a la jugadora, el suelo cercano y los avisos de ataque.
const RADIO_HUECO: float = 2.4
## 26/12 (Fase 5): al apuntar, el claro se abre un poco más para ver el blanco. Despacio: un lanzamiento rápido no debe hacer palpitar los árboles.
const EXTRA_HUECO_APUNTADO: float = 0.36
const RAPIDEZ_HUECO: float = 3.0           ## /s
var _radio_hueco: float = RADIO_HUECO
const GIRO_TECLAS: float = 120.0           ## °/s con Z/C mantenidas en A (alternativa al ratón)
const RAPIDEZ_YAW: float = 7.0              ## 7/12 (MS-310): era 14; el giro de la vista persigue al del ratón más despacio (más suave)
## 7/12 (MS-310, revisión del vídeo, punto 11): ADELANTO hacia donde se apunta y ENCUADRE DE COMBATE. Todo lento y pequeño (regla: la cámara no marea).
##   · el centro del encuadre se corre hacia P esta fracción de lo que P se aleja de su distancia de siempre;
##   · con enemigos en combate, el encuadre se ABRE (fov +FOV_COMBATE) y se corre hacia el enemigo más cercano (fracción, con tope en u),
##     sin acercar la cámara; entra en ~1 s y sale en ~2 s.
const ADELANTO_APUNTE: float = 0.35
const FOV_COMBATE: float = 6.0
const HACIA_ENEMIGO: float = 0.3
const HACIA_ENEMIGO_MAX: float = 2.0
const RAPIDEZ_COMBATE: Vector2 = Vector2(1.0, 0.5)      ## 1/s al entrar · al salir
const RAPIDEZ_POS: float = 20.0
const ALTURA_CABEZA: float = 1.6
const HOLGURA_PARED: float = 0.3

## Se recuerdan al cambiar de escena con Tab (las variables estáticas sobreviven al `change_scene`).
static var g_modo: int = Modo.ORTO
static var g_preset: int = 0
static var g_cielo: bool = false
static var g_cielo_elegido: bool = false     ## 7/12 (MS-316): hasta que se pulse Fin, el bosque arranca CON cielo y niebla (fondo en perspectiva); lo demás, sin

@export var indice_escena: int = 0
## Modo con el que arranca la escena (−1 = el que traía de la anterior, o ORTO). La prueba de la cámara A arranca en A (A4).
@export var modo_inicial: int = -1

var cp_modo: int = Modo.ORTO
var cp_preset: int = 0
var cp_fov: float = 55.0
var cp_elev: float = 40.0
var cp_dist: float = 10.0
var cp_apunte: float = APUNTE_DEFECTO * 2.3   ## u (en A)
var cp_cielo: bool = false

var _yaw_vista: float = 0.0
var _pies_suave := Vector3.ZERO
var _fraccion_pared: float = 1.0
## 01/01/2027: el rayo anti-pared (acercar la cámara si un cuerpo se cruza). La cueva con los muros de piezas lo apaga: sus rocas quedan por
## debajo de la línea de visión y los cuerpos de los muros, que siguen como antes, la hacían saltar cerca y lejos. El terreno no cambia.
## 02/01/2027 (MS-1184): también en el Bosque 01 (en su escena): ahí solo choca con setos de 1,8 de alto, metía la cámara en la nuca y junto a la campana
## eso dibujaba el triple. En el Bosque 03 se queda: la cabaña y la torre sí tapan. Se comprueba con `captura_camara_pared barrido=1`.
@export var anti_pared: bool = true
var _elev_extra: float = 0.0                 ## grados que sube la cámara de A para ver por encima de un piso o terraza
const SUBIDA_MAX: float = 40.0
var _raton_liberado: bool = false
var _punto_mira := Vector3.ZERO              ## P: adonde mira la cámara en A
var _cp_lanz: Lanzador3D = null
var _capa_cp: CanvasLayer
var _hud_cp: Label
var _cp_reticula: Control
var _cp_disco: MeshInstance3D
var _entorno_orig: Dictionary = {}
var _cp_ayudante: Node
var _adelanto_suave: float = 0.0
var _combate_k: float = 0.0
var _hacia_enemigo := Vector3.ZERO
var _hud_oculto: bool = false             ## 7/12 (MS-324): Mayús+Fin oculta el texto del lab (para grabar playtests)


class Ayudante extends Node:
	var llamar: Callable
	func _process(_delta: float) -> void:
		llamar.call()


func _ready() -> void:
	if estilo == "bosque":
		ArteBosque.antes_de_montar(self)     # la paleta del arbusto se pone al crear los lotes, dentro de super._ready()
	super._ready()
	_cp_lanz = get_tree().get_first_node_in_group("spellcaster") as Lanzador3D
	if _cp_lanz != null:
		_cp_lanz.puntero_externo = _puntero_de_reticula      # 5/12: también al SOLTAR la tecla y en el lanzamiento inteligente se apunta a la retícula
	_capa_cp = CanvasLayer.new()
	_capa_cp.name = "HudCamaraPerspectiva"
	_capa_cp.layer = 45
	add_child(_capa_cp)
	_hud_cp = Label.new()
	_hud_cp.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	_hud_cp.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_hud_cp.position = Vector2(-16, 10)
	_hud_cp.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_hud_cp.add_theme_font_size_override("font_size", 15)
	_hud_cp.add_theme_color_override("font_shadow_color", Color.BLACK)
	_hud_cp.add_theme_constant_override("shadow_offset_x", 2)
	_hud_cp.add_theme_constant_override("shadow_offset_y", 2)
	_hud_cp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_capa_cp.add_child(_hud_cp)
	_cp_reticula = Control.new()
	_cp_reticula.set_anchors_preset(Control.PRESET_FULL_RECT)
	_cp_reticula.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cp_reticula.draw.connect(_dibujar_reticula)
	_capa_cp.add_child(_cp_reticula)
	_cp_disco = MeshInstance3D.new()
	var cil := CylinderMesh.new()
	cil.top_radius = 0.4
	cil.bottom_radius = 0.4
	cil.height = 0.02
	cil.radial_segments = 24
	_cp_disco.mesh = cil
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(1.0, 0.85, 0.3, 0.35)
	_cp_disco.material_override = mat
	_cp_disco.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_cp_disco.visible = false
	add_child(_cp_disco)
	_cp_ayudante = Ayudante.new()
	_cp_ayudante.process_priority = 1000
	_cp_ayudante.llamar = _ayudante_cada_fotograma
	# 4/12, Pablo: «cuando aparezca el libro, que aparezca el ratón». El libro PAUSA el árbol y el lab con él, así que el ratón se
	# suelta y se recaptura desde aquí, que sigue corriendo en pausa.
	_cp_ayudante.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(_cp_ayudante)
	cp_cielo = g_cielo if g_cielo_elegido else estilo == "bosque"
	if ESCENARIOS.has(nivel):
		_montar_escaleras()
	if estilo == "bosque":
		ArteBosque.montar(self, SENDEROS.get(nivel, []), _casillas_escalera())
		ArteBosque.encender(self, g_arte)
	# (4/12: la H abre el libro y el libro se abre en combate en TODO el juego: Lanzador3D.LIBRO_EN_COMBATE y la acción «libro».)
	if modo_inicial >= 0:
		g_modo = modo_inicial
		g_preset = PRESET_A_ENTRADA if modo_inicial == Modo.A else 0
	fijar_modo(g_modo, g_preset)


## Las casillas de las escaleras y la fila de delante de su pie: ahí no se siembran plantas del borde.
func _casillas_escalera() -> Array:
	var res: Array = []
	if not ESCENARIOS.has(nivel):
		return res
	for e in ESCENARIOS[nivel]["escaleras"]:
		var no: Vector2i = e[0]
		for dy in 3:
			for dx in 2:
				res.append(Vector2i(no.x + dx, no.y + dy))
	return res


func _montar_escaleras() -> void:
	var an: float = Terreno3D.ALTO_NIVEL
	var s: float = Terreno3D.casilla
	var base: float = Terreno3D.alto_suelo
	var raiz := Node3D.new()
	raiz.name = "EscalerasLab"
	add_child(raiz)
	# Como Terra Fina: sin esto la jugadora no puede estar por encima del nivel 1 (MAX_NIVELES_SUBIBLES). Se suelta en `_exit_tree`.
	Jugador3D.tope_niveles_nivel = 6
	var mat_piso := StandardMaterial3D.new()
	mat_piso.albedo_color = COLOR_PISO
	mat_piso.roughness = 0.95
	# 5/12 (revisión de arte: «el gran plano gris… necesita un acabado y una unión con el terreno»): los costados llevan el material del costado
	# del suelo (el de los taludes y las terrazas) y la tapa el MISMO material del suelo, que lee la casilla de debajo (hierba). El pie lo viste
	# ArteBosque (plantas al pie de lo alto). Sin esos materiales (otra maqueta), la caja gris de antes.
	var mat_lado: Material = _mat_lado_suelo if _mat_lado_suelo != null else mat_piso
	# 5/12 (revisión del vídeo, punto 6: «textura de tierra que parece estirada»): el costado de los pisos con la textura del talud el doble de menuda
	# y un 15 % más oscura, para que la pared se separe de la tapa. Copia: el material del juego no cambia.
	if _mat_lado_suelo is StandardMaterial3D:
		var ml: StandardMaterial3D = (_mat_lado_suelo as StandardMaterial3D).duplicate() as StandardMaterial3D
		ml.uv1_scale = ml.uv1_scale * TALUD_ESCALA_TEX
		ml.albedo_color = ml.albedo_color * TALUD_OSCURO
		mat_lado = ml
	var caja := func(centro_xz: Vector3, ancho: float, fondo: float, y0: float, y1: float, mat: Material) -> void:
		var mi := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(ancho, maxf(y1 - y0, 0.01), fondo)
		mi.mesh = bm
		mi.material_override = mat_lado if mat == mat_piso else mat
		mi.position = Vector3(centro_xz.x, (y0 + y1) * 0.5, centro_xz.z)
		raiz.add_child(mi)
		if _mat_suelo != null and mat == mat_piso:
			var tapa := MeshInstance3D.new()
			var pm := PlaneMesh.new()
			pm.size = Vector2(ancho, fondo)
			tapa.mesh = pm
			tapa.material_override = _mat_suelo
			tapa.position = Vector3(centro_xz.x, y1 + 0.005, centro_xz.z)
			raiz.add_child(tapa)
	var esc: Dictionary = ESCENARIOS[nivel]
	for p in esc["pisos"]:
		for y in range(int(p[1]), int(p[1]) + int(p[3])):
			for x in range(int(p[0]), int(p[0]) + int(p[2])):
				var c := Vector2i(x, y)
				Terreno3D.fijar_altura(c, int(p[4]))
				caja.call(Terreno3D.centro_de(c, 0.0), s, s, base - 0.05, base + float(p[4]) * an, mat_piso)
	var pieza: PackedScene = load(PIEZA_ESCALERA) as PackedScene
	for e in esc["escaleras"]:
		var no: Vector2i = e[0]
		var abajo: int = int(e[1])
		var y_abajo: float = base + float(abajo) * an
		# Fila de arriba (no.y) y de abajo (no.y + 1), dos columnas. Cada casilla se queda en su nivel de abajo y su rampa llega a ras de la
		# siguiente: la jugadora solo entra en una casilla cuyo suelo esté a menos de TOLERANCIA_SUELO (0,55 u) de sus pies.
		# Perfil de los pies (el norte es −Z): de 0 en z_ini a 2 niveles en el borde norte; z_b es la línea entre las dos filas.
		var z_norte: float = Terreno3D.centro_de(no, 0.0).z - s * 0.5
		var z_b: float = z_norte + s
		var z_ini: float = z_norte + 2.0 * s - INICIO_RAMPA
		var h_b: float = 2.0 * an * (z_ini - z_b) / (z_ini - z_norte)
		for dy in 2:
			for dx in 2:
				var c := Vector2i(no.x + dx, no.y + dy)
				var n: int = abajo + (1 - dy)          # fila de abajo: nivel `abajo`; fila de arriba: `abajo + 1`
				Terreno3D.fijar_altura(c, n)
				var cc: Vector3 = Terreno3D.centro_de(c, 0.0)
				if abajo > 0:
					caja.call(cc, s, s, base - 0.05, y_abajo, mat_piso)     # lo macizo bajo la escalera (sobre un piso)
				# Alturas relativas al suelo de ESTA casilla. La fila de arriba arranca por debajo de su suelo (h_b − 1 nivel).
				var tramo: Dictionary = {"inicio": Vector3(cc.x, 0.0, z_ini), "fin": Vector3(cc.x, h_b, z_b), "semiancho": s * 0.5} if dy == 1 \
					else {"inicio": Vector3(cc.x, h_b - an, z_b), "fin": Vector3(cc.x, an, z_norte), "semiancho": s * 0.5}
				Terreno3D.rampas_acotadas.append(tramo)
		if pieza != null:
			var m: Node3D = pieza.instantiate() as Node3D
			# El modelo sube hacia su +X: girado 90° sube hacia −Z (el norte). Centrado en el bloque 2 × 2, apoyado en el nivel de abajo.
			var centro: Vector3 = (Terreno3D.centro_de(no, 0.0) + Terreno3D.centro_de(no + Vector2i(1, 1), 0.0)) * 0.5
			m.rotation_degrees = Vector3(0.0, 90.0, 0.0)
			m.scale = Vector3.ONE * ESCALA_ESCALERA
			m.position = Vector3(centro.x, y_abajo, centro.z - ADELANTO_ESCALERA)
			raiz.add_child(m)
	_vestir_taludes(raiz)


## 5/12 (revisión del vídeo, punto 6: los cortes del terreno «parecen una pieza de construcción provisional»): en cada borde de piso que da a algo
## más bajo (no en la escalera) el LABIO y la FALDA del juego (BordePiedras3D, los mismos de las terrazas: transición césped-pared y pie fundido con el
## suelo) y, en algunos tramos, raíces de Lost Cave colgando de la pared para romper la arista recta. Las plantas del pie las pone ArteBosque.
const TALUD_ESCALA_TEX: float = 2.0
const TALUD_OSCURO: Color = Color(0.85, 0.85, 0.85)
## [pieza, alto del modelo (u), fondo del modelo (u)]: se escalan (uniforme) a la altura de la pared, del pie hasta arriba.
const RAICES_TALUD: Array = [["res://arte/lostcave/piezas/lost_root_a.tscn", 7.02, 1.05], ["res://arte/lostcave/piezas/lost_root_c.tscn", 1.74, 0.84],
	["res://arte/lostcave/piezas/lost_root_b.tscn", 4.28, 1.81]]
const RAIZ_TALUD_PROB: float = 0.45
## Helechos que asoman por el borde de arriba (rompen la línea recta del corte).
const HELECHO_BORDE: String = "res://arte/stylescape_hd/piezas/shd_fern_01.tscn"
const HELECHO_BORDE_PROB: float = 0.55


func _vestir_taludes(raiz: Node3D) -> void:
	var escalera: Array = _casillas_escalera()
	var bordes: Array = []
	var dirs: Array = [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]
	var rng := RandomNumberGenerator.new()
	rng.seed = 51226
	var ps_helecho: PackedScene = load(HELECHO_BORDE) as PackedScene if ResourceLoader.exists(HELECHO_BORDE) else null
	for c in Terreno3D.alturas.keys():
		var n: int = Terreno3D.altura_en(c)
		if n <= 0 or escalera.has(c):
			continue
		for v in dirs:
			var vec: Vector2i = (c as Vector2i) + (v as Vector2i)
			if not _en_mapa(vec) or _letra(vec) == "#" or escalera.has(vec):
				continue
			var nv: int = Terreno3D.altura_en(vec)
			if nv >= n:
				continue
			var y_alto: float = Terreno3D.alto_suelo + float(n) * Terreno3D.ALTO_NIVEL
			var y_bajo: float = Terreno3D.alto_suelo + float(nv) * Terreno3D.ALTO_NIVEL
			bordes.append({"c": c, "v": v, "y_alto": y_alto, "y_bajo": y_bajo, "piedras": false,
				"color": TerraFina3D.COLOR_TOPE.get(_letra(c as Vector2i), TerraFina3D.COLOR_TOPE["."])})
			var cc: Vector3 = Terreno3D.centro_de(c, 0.0)
			var fuera := Vector3(float(v.x), 0.0, float(v.y))
			var lado_v := Vector3(fuera.z, 0.0, -fuera.x)
			if rng.randf() < RAIZ_TALUD_PROB:
				var e: Array = RAICES_TALUD[rng.randi() % RAICES_TALUD.size()]
				var ps_r: PackedScene = load(String(e[0])) as PackedScene
				if ps_r != null:
					var r: Node3D = ps_r.instantiate() as Node3D
					var esc: float = (y_alto - y_bajo) / float(e[1]) * rng.randf_range(0.85, 1.0)
					# Del pie hasta casi arriba, pegada a la cara de la pared (su lado fino hacia fuera).
					r.position = cc + fuera * (S * 0.5 + float(e[2]) * esc * 0.4) + Vector3(0.0, y_bajo - 0.03, 0.0) + lado_v * rng.randf_range(-0.6, 0.6)
					r.rotation.y = atan2(fuera.x, fuera.z)
					r.scale = Vector3.ONE * esc
					raiz.add_child(r)
			if ps_helecho != null and rng.randf() < HELECHO_BORDE_PROB:
				var h: Node3D = ps_helecho.instantiate() as Node3D
				h.position = cc + fuera * (S * 0.5 - 0.25) + Vector3(0.0, y_alto - 0.02, 0.0) + lado_v * rng.randf_range(-0.7, 0.7)
				h.rotation.y = rng.randf() * TAU
				h.scale = Vector3.ONE * rng.randf_range(0.8, 1.1)
				raiz.add_child(h)
	if bordes.is_empty():
		return
	var bp := BordePiedras3D.new()
	bp.name = "BordesPisos"
	bp.ancho_labio = BORDE_LABIO_ANCHO
	bp.sobresale_labio = BORDE_LABIO_SOBRESALE
	raiz.add_child(bp)
	bp.construir(bordes, S, _mat_lado_suelo, _mat_suelo)
	# Lo que nace en un piso (el arquero) se sube a su altura.
	for n in _goblins + ([_jugador] if _jugador != null else []):
		if n is Node3D and is_instance_valid(n):
			var c2: Vector2i = Terreno3D.celda_de((n as Node3D).position)
			(n as Node3D).position.y = Terreno3D.y_pies(c2)


## En la sala de escaleras no se dibuja el labio de terraza de la maqueta: cruzaba la escalera del pack como una franja de césped entre sus dos
## filas de casillas (cada fila está a un nivel). Los pisos son cajas y no lo necesitan.
func _vigilar_alturas(delta: float) -> void:
	if ESCENARIOS.has(nivel):
		return
	super._vigilar_alturas(delta)


## Las capturas y las pruebas hacen `Engine.set_meta("lab_sin_raton", true)`: así no capturan el ratón del escritorio.
func _sin_captura() -> bool:
	return Engine.has_meta("lab_sin_raton")


func _exit_tree() -> void:
	super._exit_tree()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if ESCENARIOS.has(nivel):
		Jugador3D.tope_niveles_nivel = 0


## --- Modos y preajustes ---

func fijar_modo(nuevo: int, nuevo_preset: int = 0) -> void:
	cp_modo = nuevo
	cp_preset = nuevo_preset
	g_modo = cp_modo
	g_preset = cp_preset
	_giro_cam = 0.0
	_yaw_vista = 0.0
	_fraccion_pared = 1.0
	_elev_extra = 0.0
	_raton_liberado = false
	_camara_salto = true
	if _jugador != null:
		_pies_suave = _jugador.position
	if cp_modo == Modo.ORTO:
		_camara.projection = Camera3D.PROJECTION_ORTHOGONAL
		_camara.size = _tam_camara
		_zoom_vista = -1.0
	else:
		var lista: Array = PRESETS_A if cp_modo == Modo.A else PRESETS_B
		var p: Array = lista[cp_preset % lista.size()]
		cp_fov = p[1]
		cp_elev = p[2]
		cp_dist = p[3]
		_camara.projection = Camera3D.PROJECTION_PERSPECTIVE
		_camara.fov = cp_fov
		cp_apunte = clampf(APUNTE_DEFECTO * Terreno3D.casilla, APUNTE_MIN * Terreno3D.casilla, _apunte_maximo())
	_camara.near = 0.1
	_camara.far = 300.0
	_aplicar_cielo(cp_cielo and cp_modo != Modo.ORTO)
	# El diorama (desenfoque de fondo y banda tilt-shift) está pensado para la ortográfica: en A y B se apaga; en ORTO, como el juego.
	if _tilt != null:
		_tilt.encendido = tilt_shift and cp_modo == Modo.ORTO
	_actualizar_diorama()
	# 4/12, Pablo: «no hace falta que esté siempre, ya existe un apuntado». La mirilla y el disco quedan apagados: al apuntar se ve el
	# apuntado del lanzador, que sigue a P por `_apuntar_al_centro`. MOSTRAR_MIRILLA = true los vuelve a encender.
	_cp_disco.visible = MOSTRAR_MIRILLA and cp_modo == Modo.A
	_cp_reticula.visible = MOSTRAR_MIRILLA and cp_modo == Modo.A
	_actualizar_raton()
	_colocar_camara()


func _siguiente_modo() -> void:
	var nuevo: int = (cp_modo + 1) % 3
	fijar_modo(nuevo, PRESET_A_ENTRADA if nuevo == Modo.A else 0)


func _siguiente_preset() -> void:
	if cp_modo != Modo.ORTO:
		fijar_modo(cp_modo, (cp_preset + 1) % (PRESETS_A if cp_modo == Modo.A else PRESETS_B).size())


func _nombre_preset() -> String:
	if cp_modo == Modo.ORTO:
		return "-"
	return String((PRESETS_A if cp_modo == Modo.A else PRESETS_B)[cp_preset][0])


## Distancia en el suelo, por delante de los pies, del punto al que mira la cámara para que los pies queden a `ENCUADRE` bajo el centro.
func _adelanto_encuadre(elev: float = -1.0) -> float:
	var el: float = deg_to_rad(cp_elev if elev < 0.0 else elev)
	var kt: float = ENCUADRE * tan(deg_to_rad(cp_fov) * 0.5)
	return kt * cp_dist / (sin(el) + kt * cos(el))


## Hasta dónde puede caer P: 3 casillas, salvo que se saliera por arriba de la pantalla (con margen).
func _apunte_maximo() -> float:
	var el: float = deg_to_rad(cp_elev)
	var ang: float = el - MARGEN_ARRIBA * deg_to_rad(cp_fov) * 0.5      # ángulo bajo la horizontal del borde alto útil
	var tope: float = APUNTE_MAX * Terreno3D.casilla
	if ang > 0.01:
		var alto: float = cp_dist * sin(el)
		var atras: float = cp_dist * cos(el)
		tope = minf(tope, _adelanto_encuadre() + alto / tan(ang) - atras)
	return maxf(tope, APUNTE_MIN * Terreno3D.casilla)


## Desde dónde puede caer P: una casilla; con el glifo Posición, mientras se apunta, desde los propios pies (24/12, `Lanzador3D.POSICION_BAJO_PIES`).
func _apunte_minimo() -> float:
	return 0.0 if _cp_lanz != null and _cp_lanz.apunta_a_los_pies() else APUNTE_MIN * Terreno3D.casilla


## Dónde cae P en pantalla (la retícula y el puntero del lanzador van ahí).
func _pantalla_apunte() -> Vector2:
	if _camara == null or _camara.is_position_behind(_punto_mira):
		return get_viewport().get_visible_rect().size * 0.5
	return _camara.unproject_position(_punto_mira)


## --- Cielo y niebla ---

func _aplicar_cielo(activo: bool) -> void:
	if _env == null:
		return
	if _entorno_orig.is_empty():
		_entorno_orig = {"modo": _env.background_mode, "sky": _env.sky, "niebla": _env.fog_enabled, "dens": _env.fog_density,
			"luz": _env.fog_light_color, "afecta": _env.fog_sky_affect}
	if activo:
		var m := ProceduralSkyMaterial.new()
		m.sky_top_color = Color(0.32, 0.52, 0.85)
		m.sky_horizon_color = Color(0.78, 0.87, 0.95)
		m.ground_horizon_color = Color(0.78, 0.87, 0.95)
		m.ground_bottom_color = Color(0.55, 0.62, 0.62)
		var sky := Sky.new()
		sky.sky_material = m
		_env.sky = sky
		_env.background_mode = Environment.BG_SKY
		_env.fog_enabled = true
		_env.fog_light_color = Color(0.78, 0.87, 0.95)
		_env.fog_density = 0.006
		_env.fog_sky_affect = 0.0
	else:
		_env.background_mode = _entorno_orig["modo"]
		_env.sky = _entorno_orig["sky"]
		_env.fog_enabled = _entorno_orig["niebla"]
		_env.fog_density = _entorno_orig["dens"]
		_env.fog_light_color = _entorno_orig["luz"]
		_env.fog_sky_affect = _entorno_orig["afecta"]


## --- Cámara ---

func _colocar_camara() -> void:
	if cp_modo == Modo.ORTO or _jugador == null:
		super._colocar_camara()
		return
	var snap: bool = _camara_salto or _dt_camara <= 0.0
	_camara_salto = false
	var dt: float = _dt_camara
	var el: float = deg_to_rad(cp_elev)
	# El yaw suave persigue a `_giro_cam` (en A lo escribe el ratón, en B Z/C), que es lo que gira el WASD.
	var objetivo: float = deg_to_rad(_giro_cam)
	_yaw_vista = rad_to_deg(lerp_angle(deg_to_rad(_yaw_vista), objetivo, 1.0 if snap else 1.0 - exp(-RAPIDEZ_YAW * dt)))
	var h: Vector3 = Vector3(0.0, 0.0, -1.0).rotated(Vector3.UP, deg_to_rad(_yaw_vista))
	var dir: Vector3 = Vector3(h.x * cos(el), -sin(el), h.z * cos(el))
	if cp_modo == Modo.B:
		_camara.fov = cp_fov
		var dist_b: float = _jefe_en_encuadre(_foco, _jugador.position, dt, snap)      # 19/12: guion de la presentación y jefe en pantalla (la cueva de la ruta usa B)
		_camara.transform = Transform3D(Basis.looking_at(dir, Vector3.UP), _base_jefe - dir * dist_b)
		return
	# --- A ---
	var pies: Vector3 = _jugador.position
	_pies_suave = pies if snap else _pies_suave.lerp(pies, 1.0 - exp(-RAPIDEZ_POS * dt))
	cp_apunte = clampf(cp_apunte, _apunte_minimo(), _apunte_maximo())
	var base: Vector3 = Vector3(_pies_suave.x, pies.y, _pies_suave.z)
	_punto_mira = base + h * cp_apunte
	# 7/12 (MS-310): adelanto suave hacia P y encuadre de combate (ver ADELANTO_APUNTE).
	var adel_obj: float = (cp_apunte - APUNTE_DEFECTO * Terreno3D.casilla) * ADELANTO_APUNTE
	_adelanto_suave = adel_obj if snap else lerpf(_adelanto_suave, adel_obj, 1.0 - exp(-3.0 * dt))
	var enemigos: Array = Sensacion3D.enemigos_en_combate(_jugador)
	var hacia_obj := Vector3.ZERO
	if not enemigos.is_empty():
		var cerca: Node3D = null
		for e in enemigos:
			if cerca == null or (e as Node3D).global_position.distance_to(pies) < cerca.global_position.distance_to(pies):
				cerca = e
		var v: Vector3 = cerca.global_position - pies
		v.y = 0.0
		hacia_obj = v * HACIA_ENEMIGO
		if hacia_obj.length() > HACIA_ENEMIGO_MAX:
			hacia_obj = hacia_obj.normalized() * HACIA_ENEMIGO_MAX
	var k_obj: float = 0.0 if enemigos.is_empty() else 1.0
	if snap:
		_combate_k = k_obj
		_hacia_enemigo = hacia_obj
	else:
		var rap: float = RAPIDEZ_COMBATE.x if k_obj > _combate_k else RAPIDEZ_COMBATE.y
		_combate_k = move_toward(_combate_k, k_obj, rap * dt)
		_hacia_enemigo = _hacia_enemigo.lerp(hacia_obj, 1.0 - exp(-1.5 * dt))
	base += h * _adelanto_suave + _hacia_enemigo * _combate_k
	var dist: float = _jefe_en_encuadre(base, pies, dt, snap)
	base = _base_jefe
	var cabeza: Vector3 = pies + Vector3(0.0, ALTURA_CABEZA * _jugador.scale.y, 0.0)
	# Terreno (pisos, terrazas) entre la cámara y las PIERNAS: la cámara SUBE (más picado, misma distancia) hasta verlas; sube deprisa y
	# vuelve despacio. Solo si ni a +SUBIDA_MAX basta, la cámara se acerca (más abajo).
	var piernas: Vector3 = pies + Vector3(0.0, 0.05, 0.0)     # los pies: con 0,4 el borde de un piso aún tapaba las piernas
	var extra_obj: float = 0.0
	var e: float = 0.0
	while e <= SUBIDA_MAX:
		extra_obj = e
		var de: float = deg_to_rad(cp_elev + e)
		var dir_e := Vector3(h.x * cos(de), -sin(de), h.z * cos(de))
		if _fraccion_terreno(piernas, base + h * _adelanto_encuadre(cp_elev + e) - dir_e * dist) >= 0.999:
			break
		e += 2.0
	if snap or extra_obj > _elev_extra:
		_elev_extra = extra_obj if snap else lerpf(_elev_extra, extra_obj, 1.0 - exp(-10.0 * dt))
	else:
		_elev_extra = lerpf(_elev_extra, extra_obj, 1.0 - exp(-2.0 * dt))
	el = deg_to_rad(cp_elev + _elev_extra)
	dir = Vector3(h.x * cos(el), -sin(el), h.z * cos(el))
	var centro: Vector3 = base + h * _adelanto_encuadre(cp_elev + _elev_extra)
	var completa: Vector3 = centro - dir * dist
	# Anti-pared: del cráneo de la jugadora a la cámara; si algo sólido se interpone, la cámara se acerca.
	var objetivo_fr: float = 1.0
	var largo: float = cabeza.distance_to(completa)
	if largo > 0.01 and is_inside_tree():
		if anti_pared:
			var q := PhysicsRayQueryParameters3D.create(cabeza, completa, 1 | Lanzador3D.CAPA_SOLIDO)
			var golpe: Dictionary = get_world_3d().direct_space_state.intersect_ray(q)
			if not golpe.is_empty():
				objetivo_fr = clampf((cabeza.distance_to(golpe["position"] as Vector3) - HOLGURA_PARED) / largo, 0.05, 1.0)
		objetivo_fr = minf(objetivo_fr, _fraccion_terreno(cabeza, completa))
	if snap or objetivo_fr < _fraccion_pared:
		_fraccion_pared = objetivo_fr
	else:
		_fraccion_pared = lerpf(_fraccion_pared, objetivo_fr, 1.0 - exp(-4.0 * dt))
	var pos: Vector3 = cabeza.lerp(completa, _fraccion_pared)
	_camara.fov = cp_fov + FOV_COMBATE * _combate_k
	_camara.transform = Transform3D(Basis.looking_at(centro - pos, Vector3.UP), pos)
	_cp_disco.position = _punto_mira + Vector3(0.0, 0.05, 0.0)


## 19/12/2026 (Pablo: «para el xiganton hay una animación y un setting, revísalo»): en la cueva de la ruta su presentación no se veía, porque la cámara A
## solo seguía a la jugadora. Ahora obedece también a lo que la presentación de jefe pide a la cámara de prueba_test2, sin girar ni cambiar de ángulo:
##   · el GUION (`camara_guion`): el foco va adonde diga y la distancia sigue a su zoom (zoom / `_tam_camara`, entre 0,6 y 1,6 veces la de siempre);
##     al soltarlo vuelve a la jugadora en MEZCLA_GUION_S s, sin tirón;
##   · los nodos de `camara_tambien_ver` (el jefe vivo): el foco va al punto medio entre ella y ellos y la cámara se aleja lo justo para que quepan
##     (hasta ZOOM_TAMBIEN_MAX veces la distancia de siempre).
## Sin guion ni jefe, todo igual que antes. Deja en `_base_jefe` el punto al que mirar y devuelve la distancia.
const MEZCLA_GUION_S: float = 1.2
const DIST_MAX_TAMBIEN: float = 35.0        ## u: más lejos que esto de la jugadora, un nodo de `_camara_tambien` no cuenta para el encuadre (22/12/2026)
const CABER_TAMBIEN: float = 1.6           ## (1,15 dejaba al jefe cortado arriba y a ella en el borde, medido en la cueva) distancia de cámara por unidad de separación entre la jugadora y el jefe
var _base_jefe: Vector3 = Vector3.ZERO
var _dist_jefe: float = 0.0
var _base_normal: Vector3 = Vector3.ZERO
var _k_guion: float = 0.0
var _k_tambien: float = 0.0
var _medio_tambien: Vector3 = Vector3.ZERO
var _dist_tambien: float = 0.0


func camara_guion(foco: Vector3, zoom: float, rapidez: float = RAPIDEZ_GUION) -> void:
	var empieza: bool = not _guion_activo
	super.camara_guion(foco, zoom, rapidez)
	if empieza and cp_modo != Modo.ORTO:
		_guion_foco_ahora = _base_jefe if _base_jefe != Vector3.ZERO else foco
		_guion_zoom_ahora = _tam_camara


func _jefe_en_encuadre(base: Vector3, pies: Vector3, dt: float, snap: bool) -> float:
	_base_normal = base
	var dist: float = cp_dist
	# Jefe en pantalla.
	var vivos: Array[Node3D] = []
	for n in _camara_tambien:
		# 22/12/2026: tope de distancia. Al morir ante el Xigantón ella reaparece a ~90 u del jefe y el punto medio sacaba a la jugadora de plano. Mayor que la arena (diagonal ~32,5 u).
		if is_instance_valid(n) and n.is_inside_tree() and n.visible and Vector2(n.global_position.x - pies.x, n.global_position.z - pies.z).length() <= DIST_MAX_TAMBIEN:
			vivos.append(n)
	var k_t_obj: float = 0.0 if vivos.is_empty() else 1.0
	if not vivos.is_empty():
		var medio: Vector3 = pies
		for n in vivos:
			medio += n.global_position
		medio /= float(vivos.size() + 1)
		var sep: float = 0.0
		for n in vivos:
			sep = maxf(sep, Vector2(n.global_position.x - pies.x, n.global_position.z - pies.z).length())
		var d_obj: float = clampf(sep * CABER_TAMBIEN, cp_dist, cp_dist * ZOOM_TAMBIEN_MAX)
		# Mantener el aviso del barrido en plano incluso cuerpo a cuerpo.
		for n in vivos:
			d_obj = maxf(d_obj, float(n.get_meta("distancia_minima_encuadre", 0.0)))
		var k_s: float = 1.0 if snap else 1.0 - exp(-RAPIDEZ_TAMBIEN * dt)
		_medio_tambien = Vector3(medio.x, pies.y, medio.z) if _k_tambien <= 0.0 else _medio_tambien.lerp(Vector3(medio.x, pies.y, medio.z), k_s)
		_dist_tambien = d_obj if _k_tambien <= 0.0 else lerpf(_dist_tambien, d_obj, k_s)
	_k_tambien = k_t_obj if snap else move_toward(_k_tambien, k_t_obj, dt / MEZCLA_GUION_S)
	var b: Vector3 = base.lerp(_medio_tambien, _k_tambien) if _k_tambien > 0.0 else base
	dist = lerpf(cp_dist, _dist_tambien, _k_tambien) if _k_tambien > 0.0 else cp_dist
	# Guion de la presentación: manda sobre todo lo anterior.
	if _guion_activo:
		var k_g: float = 1.0 if snap else 1.0 - exp(-_guion_rapidez * dt)
		_guion_foco_ahora = _guion_foco_ahora.lerp(_guion_foco, k_g)
		_guion_zoom_ahora = lerpf(_guion_zoom_ahora, _guion_zoom, k_g)
	_k_guion = (1.0 if _guion_activo else 0.0) if snap else move_toward(_k_guion, 1.0 if _guion_activo else 0.0, dt / (0.25 if _guion_activo else MEZCLA_GUION_S))
	if _k_guion > 0.0:
		var g: Vector3 = Vector3(_guion_foco_ahora.x, base.y, _guion_foco_ahora.z)
		var d_g: float = cp_dist * clampf(_guion_zoom_ahora / maxf(_tam_camara, 0.1), 0.6, 1.6)
		var s: float = smoothstep(0.0, 1.0, _k_guion)
		b = b.lerp(g, s)
		dist = lerpf(dist, d_g, s)
	_base_jefe = b
	_dist_jefe = dist
	return dist


func _actualizar_diorama() -> void:
	if cp_modo != Modo.ORTO and _camara_dof != null:
		_camara_dof.dof_blur_far_enabled = false
		return
	super._actualizar_diorama()


## Oclusión por el TERRENO (terrazas y escalones): las caras de una terraza no llevan el material de Ocluso3D ni están en la capa sólida, así que
## se recorre el tramo cabeza → cámara por la rejilla y, si pasa por debajo del suelo de alguna casilla, la cámara se acerca hasta antes de ella.
func _fraccion_terreno(cabeza: Vector3, completa: Vector3) -> float:
	var largo: float = cabeza.distance_to(completa)
	if largo < 0.01:
		return 1.0
	var pasos: int = int(ceil(largo / 0.15))
	for i in range(1, pasos + 1):
		var t: float = float(i) / float(pasos)
		var p: Vector3 = cabeza.lerp(completa, t)
		var c: Vector2i = Terreno3D.celda_de(p)
		if Terreno3D.altura_en(c) <= 0:
			continue
		if p.y < Terreno3D.y_pies(c) + 0.1:
			return clampf((t * largo - HOLGURA_PARED - 0.15) / largo, 0.05, 1.0)
	return 1.0


func _process(delta: float) -> void:
	# A: Z/C mantenidas giran la cámara de forma continua (además del ratón).
	if cp_modo == Modo.A and not _ui_abierta():
		var giro: float = (1.0 if Input.is_key_pressed(KEY_Z) else 0.0) - (1.0 if Input.is_key_pressed(KEY_C) else 0.0)
		if giro != 0.0:
			_giro_cam = fposmod(_giro_cam + giro * GIRO_TECLAS * delta, 360.0)
	# En perspectiva el radio de hierba depende del radio máximo, no de `_tam_camara`: se salta el cálculo de la base y se hace aquí.
	var salto_hierba: bool = cp_modo != Modo.ORTO and _hierba != null and not hierba_completa
	if salto_hierba:
		hierba_completa = true
	super._process(delta)
	if salto_hierba:
		hierba_completa = false
		if _jugador != null:
			_hierba.set_radio(7)
			_hierba.actualizar(_jugador.position)
	if cp_modo != Modo.ORTO and _jugador != null and transparencia_jugador and decorado_por_lotes:
		var hueco: float = RADIO_HUECO + (EXTRA_HUECO_APUNTADO if Sensacion3D.ACTIVA and Sensacion3D.apuntando(_jugador) else 0.0)
		_radio_hueco = lerpf(_radio_hueco, hueco, 1.0 - exp(-RAPIDEZ_HUECO * minf(delta, 0.08)))
		Ocluso3D.actualizar(_jugador.position + Vector3(0.0, 0.8, 0.0), _radio_hueco)
	if estilo == "bosque":
		ArteBosque.aplicar_rim(self)        # Pj3D rehace su material de borde al cambiar de ropa o de rol
		ArteBosque.por_fotograma(self, delta)
	_actualizar_raton()
	_cp_actualizar_hud()
	if _cp_reticula != null and cp_modo == Modo.A:
		_cp_reticula.queue_redraw()


func _ui_abierta() -> bool:
	if _cp_lanz == null:
		return false
	# 4/12: antes miraba `.visible`, pero el libro y el menú son Control que están SIEMPRE visibles (se abren por dentro): el lab creía que
	# había algo abierto, no capturaba el ratón y Z/C no giraban. Se pregunta por su estado de abierto.
	if _cp_lanz.libro_abierto() or _cp_lanz.libro_nuevo_abierto() or get_tree().paused or get_tree().has_group(CeremoniaCofre3D.GRUPO_DIBUJO):          # 22/12: la runa del cofre la repasa ella con el ratón
		return true
	return _cp_lanz.menu != null and _cp_lanz.menu.abierta


func _actualizar_raton() -> void:
	var quiero: int = Input.MOUSE_MODE_VISIBLE
	if cp_modo == Modo.A and not _sin_captura() and not _raton_liberado and not _ui_abierta():
		quiero = Input.MOUSE_MODE_CAPTURED
	if Input.mouse_mode != quiero:
		Input.mouse_mode = quiero


func _ayudante_cada_fotograma() -> void:
	_actualizar_raton()
	_apuntar_al_centro()


## Corre con prioridad alta, tras el lanzador: mientras se apunta, el puntero es el centro de la pantalla (= P).
func _apuntar_al_centro() -> void:
	if cp_modo != Modo.A or _cp_lanz == null or not _cp_lanz.modo_lanzar or _jugador == null:
		return
	if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED and not _sin_captura():
		return
	_cp_lanz._actualizar_puntero(_pantalla_apunte())


## Lo que el lanzador usa como puntero (`Lanzador3D.puntero_externo`): la retícula en el modo A con el ratón capturado; si no (Esc soltó el cursor,
## modo B u orto), null y el lanzador lee el ratón de siempre.
func _puntero_de_reticula() -> Variant:
	if cp_modo != Modo.A or _jugador == null:
		return null
	if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED and not _sin_captura():
		return null
	return _pantalla_apunte()


func _dibujar_reticula() -> void:
	var c: Vector2 = _pantalla_apunte()
	var col := Color(1, 1, 1, 0.9)
	_cp_reticula.draw_circle(c, 2.5, col)
	for v in [Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1), Vector2(0, -1)]:
		_cp_reticula.draw_line(c + v * 7.0, c + v * 13.0, col, 2.0)


func _cp_actualizar_hud() -> void:
	# 22/12/2026: el texto de laboratorio solo sale con teclas de prueba (en la build de la demo no; el nodo se queda: otros guiones lo buscan).
	_hud_cp.visible = not _hud_oculto and Repertoire.teclas_de_prueba()
	if _hud_oculto or not _hud_cp.visible:
		return
	var l1: String
	if cp_modo == Modo.ORTO:
		l1 = "ORTO · cámara actual · zoom %.1f · incl %.0f°" % [_tam_camara, _incl]
	else:
		l1 = "MODO %s · %s · fov %.0f° · elev %.0f° · dist %.1f u" % ["A persecución" if cp_modo == Modo.A else "B giro fijo", _nombre_preset(), cp_fov, cp_elev, cp_dist]
		if cp_modo == Modo.A:
			l1 += " · apunte %.1f casillas" % (cp_apunte / Terreno3D.casilla)
			if _elev_extra > 0.5:
				l1 += " · SUBE +%.0f°" % _elev_extra
			if _fraccion_pared < 0.98:
				l1 += " · PARED %.0f%%" % (_fraccion_pared * 100.0)
			if _combate_k > 0.01:
				l1 += " · COMBATE %.0f%%" % (_combate_k * 100.0)
	if estilo == "bosque":
		l1 += " · arte %s" % ("NUEVO" if ArteBosque.encendido else "antes")
	_hud_cp.text = "%s · %d fps · cielo %s\nIns modo · Mayús+Ins arte · Supr preajuste · Fin cielo · Mayús+Fin oculta este texto · Tab escena · rueda dist · %s" % [l1, Engine.get_frames_per_second(), "sí" if cp_cielo else "no",
		"ratón o Z/C=giro, ratón vertical=apunte, Esc suelta" if cp_modo == Modo.A else ("Z/C gira 90°" if cp_modo == Modo.B else "cámara de referencia")]


## --- Entrada ---

func _input(ev: InputEvent) -> void:
	if ev is InputEventKey and ev.pressed and not ev.echo and ev.keycode == KEY_ESCAPE and cp_modo == Modo.A:
		_raton_liberado = true          # no se consume: el lanzador cancela el cp_modo de apuntar con la misma tecla
		return
	if cp_modo == Modo.ORTO:
		return
	if ev is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED and cp_modo == Modo.A:
		var rel: Vector2 = (ev as InputEventMouseMotion).relative
		_giro_cam = fposmod(_giro_cam - rel.x * SENS_YAW, 360.0)
		cp_apunte = clampf(cp_apunte - rel.y * SENS_APUNTE * 3.0, _apunte_minimo(), _apunte_maximo())
	elif ev is InputEventMouseButton and (ev as InputEventMouseButton).pressed:
		var mb: InputEventMouseButton = ev as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT and cp_modo == Modo.A and _raton_liberado and not _ui_abierta():
			_raton_liberado = false          # clic para recapturar: no dispara nada
			_actualizar_raton()
			get_viewport().set_input_as_handled()
		elif (mb.button_index == MOUSE_BUTTON_WHEEL_UP or mb.button_index == MOUSE_BUTTON_WHEEL_DOWN) and not _ui_abierta():
			var rango: Vector2 = DIST_A if cp_modo == Modo.A else DIST_B
			cp_dist = clampf(cp_dist * (0.92 if mb.button_index == MOUSE_BUTTON_WHEEL_UP else 1.0 / 0.92), rango.x, rango.y)
			if cp_modo == Modo.A:
				cp_apunte = minf(cp_apunte, _apunte_maximo())
			get_viewport().set_input_as_handled()


func _unhandled_input(ev: InputEvent) -> void:
	# 16/12/2026 (MS-75, ruta de la demo: la Cueva del Canouro usa este guion): en la demo no hay teclas del lab (Insert, Supr, Fin, Tab, que cambiaba de escena).
	# Z/C siguen girando la cámara, como en la maqueta.
	if ev is InputEventKey and ev.pressed and not ev.echo and not Repertoire.teclas_de_prueba() and ev.keycode in [KEY_INSERT, KEY_DELETE, KEY_END, KEY_TAB]:
		get_viewport().set_input_as_handled()
		return
	if ev is InputEventKey and ev.pressed and not ev.echo:
		match ev.keycode:
			KEY_INSERT:
				if (ev as InputEventKey).shift_pressed:
					if estilo == "bosque":
						g_arte = not ArteBosque.encendido
						ArteBosque.encender(self, g_arte)
					get_viewport().set_input_as_handled()
					return
				_siguiente_modo()
				get_viewport().set_input_as_handled()
				return
			KEY_DELETE:
				_siguiente_preset()
				get_viewport().set_input_as_handled()
				return
			KEY_END:
				if (ev as InputEventKey).shift_pressed:
					_hud_oculto = not _hud_oculto
					_cp_actualizar_hud()
					get_viewport().set_input_as_handled()
					return
				cp_cielo = not cp_cielo
				g_cielo = cp_cielo
				g_cielo_elegido = true
				_aplicar_cielo(cp_cielo and cp_modo != Modo.ORTO)
				get_viewport().set_input_as_handled()
				return
			KEY_TAB:
				get_viewport().set_input_as_handled()     # antes de cambiar: después ya no hay viewport
				get_tree().change_scene_to_file(PRUEBAS[(indice_escena + 1) % PRUEBAS.size()])
				return
			KEY_Z, KEY_C:
				if cp_modo == Modo.B:
					_giro_cam = fposmod(_giro_cam + (90.0 if ev.keycode == KEY_Z else -90.0), 360.0)
				if cp_modo != Modo.ORTO:
					get_viewport().set_input_as_handled()
					return
	super._unhandled_input(ev)
