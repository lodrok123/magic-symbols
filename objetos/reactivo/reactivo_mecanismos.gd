@abstract
# Reactivo3D · mecanismos: tótem, cristal emisor de rayo, puente, placa de peso, surtidor y cuenco (brotar) y la nube de vapor.
extends "res://objetos/reactivo/reactivo_fuentes.gd"

# Funciones que implementa una capa superior (la firma es la misma que la de la original).
@abstract func _montar_tinaja() -> void
@abstract func _brotar_tinaja(instantaneo: bool) -> void

## Vapor de un recipiente (`hace_vapor`): marca su casilla y las 8 de alrededor (radio 1) y sigue humeando. Una casilla de vapor vive `EstadosSuelo3D.VAPOR_S` (4 s) y cada marcado le renueva el reloj:
## con VAPOR_MARCADOS marcados, uno cada VAPOR_INTERVALO_S s, la nube dura (VAPOR_MARCADOS - 1) * VAPOR_INTERVALO_S + VAPOR_S = 7 s. El tope global (`MAX_CASILLAS_VIVAS["vapor"]` = 20) no se toca: son 9 casillas.
## Esta es la vía de SERIE (el surtidor y cualquier pieza con `+hace_vapor`). Cada tipo puede tener la suya en VAPOR_POR_TIPO, sin tocar estas tres.
const VAPOR_RADIO: int = 1

const VAPOR_MARCADOS: int = 3

const VAPOR_INTERVALO_S: float = 1.5

## Vapor del CUENCO (7/11, Pablo: «mucho vapor»): el MISMO radio (9 casillas: deja margen en el tope de 20 para el vapor de la jugadora) pero dura más, y la bocanada que se ve es más gorda.
##   · duración: (VAPOR_CUENCO_MARCADOS - 1) * VAPOR_CUENCO_INTERVALO_S + VAPOR_S = 4 * 1,25 + 4 = 9 s (el surtidor, 7).
##   · bocanada: `ArteEntorno3D.vapor_emisor` ya recibe escala (`esc`) y radio de emisión; la CANTIDAD de bocanadas no es parámetro suyo, así que se sube en el emisor que devuelve (`amount`).
const ARTE_ENTORNO = preload("res://presentacion/arte_entorno_3d.gd")     ## sin class_name: el vapor de la hoja vapor.png (`vapor_emisor`)

const VAPOR_CUENCO_MARCADOS: int = 5

const VAPOR_CUENCO_INTERVALO_S: float = 1.25

const VAPOR_CUENCO_ESCALA: float = 2.2          ## × la escala del Vfx3D (el vapor de siempre es 1)

const VAPOR_CUENCO_RADIO_EMISION: float = 0.7   ## u antes de la escala (el de siempre, 0,4)

const VAPOR_CUENCO_CANTIDAD: int = 24           ## bocanadas por marcado (el de siempre, 8)

## tipo -> [marcados, segundos entre marcados, escala de la bocanada, radio de emisión, bocanadas]. Lo que no está aquí usa la vía de serie (VAPOR_MARCADOS, VAPOR_INTERVALO_S y el `fx.vapor` de siempre).
const VAPOR_POR_TIPO: Dictionary = {
	"cuenco": [VAPOR_CUENCO_MARCADOS, VAPOR_CUENCO_INTERVALO_S, VAPOR_CUENCO_ESCALA, VAPOR_CUENCO_RADIO_EMISION, VAPOR_CUENCO_CANTIDAD],
}

func _montar_totem() -> void:
	var c: Color = COLOR_ELEMENTO.get(elemento, Color.WHITE)
	# Círculo rúnico en el suelo (pieza 3D plana, Formas3D "runa"): apagado = casi del color del suelo; al activarse, el del elemento.
	_disco = Formas3D.instancia("runa", c.lerp(Color(0.62, 0.6, 0.56), 0.72))
	_disco.scale = Vector3(S * 1.1, 1.0, S * 1.1)
	_disco.position = Vector3(0.0, 0.02, 0.0)      # = Y_DECAL - ALTO de prueba_test2.gd: una sola altura para todo decal
	add_child(_disco)
	_pintar_emision(c, 0.0)

func _activar_totem() -> void:
	activo = true
	var c: Color = COLOR_ELEMENTO.get(elemento, Color.WHITE)
	_luz = _crear_luz(c, 1.0, 3.5, Vector3(0.0, 1.4, 0.0))
	fx.chispazo(global_position + Vector3(0.0, 1.0, 0.0), elemento)
	# Motas sutiles que se quedan saliendo de la runa (como `_particulas_runa` del 2D).
	_motas = Node3D.new()
	_motas.position = Vector3(0.0, 1.1, 0.12)
	add_child(_motas)
	var gp: GPUParticles3D = fx.chispas_mano(elemento, 1.2)
	_motas.add_child(gp)
	if elemento == "rayo":
		# Encendido para siempre: chispas eléctricas continuas por el suelo.
		var suelo: GPUParticles3D = fx.chispas_mano("rayo", 1.6)
		suelo.position = Vector3(0.0, 0.1, 0.0)
		(suelo.process_material as ParticleProcessMaterial).emission_sphere_radius = S * 0.4
		_motas.add_child(suelo)
		suelo.global_position = global_position + Vector3(0.0, 0.1, 0.0)
	_animar_k(1.0)
	if _disco != null:
		_disco.set_surface_override_material(0, Formas3D.material_tinte(c, true))
	activado.emit("totem", elemento)


## --- Fogatas y braseros ---

const COLOR_RAYO: Color = Color(1.0, 0.92, 0.4)

var _t_chispa: Timer = null              ## emisor_rayo: cada cuánto salta un chispazo grande

## Chispas que no paran (dos emisores a distinta altura), luz amarilla que parpadea a golpes irregulares y, cada 1–2,5 s,
## un chispazo grande en un punto al azar del cristal. Por qué tanto: es lo único que dice «esto da corriente» antes de que
## el jugador vea el agua electrificada.
## Tiñe el modelo del cristal de amarillo (material propio por malla, con un brillo suave).
func _tinte_amarillo(nodo: Node) -> void:
	Pieza3D.tinte_amarillo(nodo)      # 13/10: el mismo tinte que el marcador `e` en el editor (vive en Pieza3D)

func _montar_emisor() -> void:
	_pintar_emision(COLOR_RAYO, 0.6)
	if visual != null:
		_tinte_amarillo(visual)          # 12/10: el cristal es amarillo con chispas, no azul (el modelo trae el azul de serie)
	_motas = Node3D.new()
	add_child(_motas)
	# 13/10 (Pablo): las chispas del cristal, mucho más sutiles: menos, más pequeñas y apagadas (BRILLO_CHISPAS_CRISTAL).
	for alto in [0.7, 1.35]:
		var gp: GPUParticles3D = fx.chispas_mano("rayo", 1.5)
		(gp.process_material as ParticleProcessMaterial).emission_sphere_radius = 0.45
		gp.amount = 4
		Vfx3D.atenuar(gp, BRILLO_CHISPAS_CRISTAL)
		_motas.add_child(gp)
		gp.global_position = global_position + Vector3(0.0, float(alto), 0.0)
	_luz = _crear_luz(COLOR_RAYO, LUZ_CRISTAL, 4.0, Vector3(0.0, 1.3, 0.0))
	var tw := _luz.create_tween().set_loops()
	for e in [1.7, 0.6, 1.3, 0.4, 1.9, 0.8]:          # parpadeo de tubo que falla, no un seno suave
		tw.tween_property(_luz, "light_energy", float(e) * LUZ_CRISTAL, 0.07)
		tw.tween_interval(0.05 + 0.1 * float(e))
	_t_chispa = Timer.new()
	_t_chispa.one_shot = true
	add_child(_t_chispa)
	_t_chispa.timeout.connect(_chispa_grande)
	_t_chispa.start(randf_range(0.5, 1.5))

func _chispa_grande() -> void:
	if fx != null:
		fx.chispazo_suave(global_position + Vector3(randf_range(-0.4, 0.4), randf_range(0.6, 1.5), randf_range(-0.4, 0.4)),
			COLOR_RAYO)
	_t_chispa.start(randf_range(2.5, 5.0))         # 13/10: menos a menudo (antes cada 1-2,5 s) y más pequeño

## 13/10 (Pablo: «mucho más sutiles»): brillo de las chispas del cristal (1 = el de antes) y energía de su luz (antes 1).
const BRILLO_CHISPAS_CRISTAL: float = 0.4

const LUZ_CRISTAL: float = 0.4

## La pila de piedra alrededor del pilar (la pieza `pilar` es el visual) y su agua, apagada hasta el primer chorro.
func _montar_surtidor() -> void:
	if visual != null and (visual.name == "tinaja_ruina" or visual.find_child("tinaja_ruina", true, false) != null):
		_montar_tinaja()
		return
	var piedra := StandardMaterial3D.new()
	piedra.albedo_color = Color(0.58, 0.56, 0.52)
	piedra.roughness = 0.95
	var borde := CylinderMesh.new()
	borde.top_radius = 0.95
	borde.bottom_radius = 1.0
	borde.height = 0.3
	borde.material = piedra
	var pila := MeshInstance3D.new()
	pila.mesh = borde
	pila.position = Vector3(0.0, 0.15, 0.0)
	add_child(pila)
	var agua := StandardMaterial3D.new()
	agua.albedo_color = Color(0.35, 0.62, 0.9, 0.85)
	agua.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	agua.roughness = 0.1
	agua.emission_enabled = true
	agua.emission = Color(0.2, 0.45, 0.7)
	agua.emission_energy_multiplier = 0.3
	var disco := CylinderMesh.new()
	disco.top_radius = 0.85
	disco.bottom_radius = 0.85
	disco.height = 0.02
	disco.material = agua
	_agua_pila = MeshInstance3D.new()
	_agua_pila.mesh = disco
	_agua_pila.position = Vector3(0.0, 0.31, 0.0)
	_agua_pila.visible = false
	add_child(_agua_pila)

## --- Cuenco de piedra con agua (7/11) ---
## Tipo `cuenco`: es el camino del surtidor con otra pila. `_agua_pila` es la lámina de agua, `_lleno_agua` lo que dice si hay agua (`brotar` la llena, `_vaporizar` la quita) y la nube es la de `hace_vapor`.
## La diferencia con el surtidor es que NACE LLENO y con el agua a la vista: lo que enseña «aquí hay agua» es lo que dice qué le hará el fuego.
## Modelo: la pila de piedra del puzle (`pila_piedra`, 1,1 de ancho × 0,38 de alto, hueco de radio ~0,4 con el fondo a 0,11 y el borde a 0,37). `cuenco_piedra.glb` NO sirve: es una laja plana (0,175 × 0,03 sin escalar, sin hueco).
const CUENCO_MODELO: String = "pila_piedra"

const CUENCO_ESCALA: float = 1.4                 ## la pila mide 1,1: a 1,4 ocupa 1,54 de una casilla de 2,3 y su borde queda a 0,53

const CUENCO_AGUA_Y: float = 0.30 * CUENCO_ESCALA       ## altura de la lámina (el hueco llega a 0,37 sin escalar)

const CUENCO_AGUA_RADIO: float = 0.36 * CUENCO_ESCALA   ## menos que el hueco (~0,4): a 0,40 la lámina asomaba por la pared (visto en captura). Solo para el respaldo de primitivas.

## 13/12 (Pablo, revisión de reactivos: «el agua no se adapta al cuenco», «no parece un cuenco con agua»): el hueco del modelo NO está centrado ni es un
## círculo limpio (medido en la malla: centro en x −0,026 z +0,006, radio 0,39–0,47) y su pared es fina, así que ningún disco vale: o deja rendija o asoma.
## La lámina se hace A LA MEDIDA del hueco (`LaminaHueco`: mide la pared interior de la malla a la altura del agua) y lleva el agua APROBADA.
const LAMINA_HUECO = preload("res://presentacion/lamina_hueco.gd")

func _montar_cuenco() -> void:
	var malla: Mesh = PiezaPuzle3D.malla_modelo(CUENCO_MODELO)
	var cuerpo := MeshInstance3D.new()
	cuerpo.name = "cuenco_piedra"
	if malla != null:
		cuerpo.mesh = malla
		cuerpo.scale = Vector3.ONE * CUENCO_ESCALA
	else:                                      # sin el GLB del puzle (o con `usar_modelos` apagado): una pila de piedra de primitivas
		var borde := CylinderMesh.new()
		borde.top_radius = 0.5 * CUENCO_ESCALA
		borde.bottom_radius = 0.55 * CUENCO_ESCALA
		borde.height = 0.37 * CUENCO_ESCALA
		var piedra := StandardMaterial3D.new()
		piedra.albedo_color = Color(0.58, 0.56, 0.52)
		piedra.roughness = 0.95
		borde.material = piedra
		cuerpo.mesh = borde
		cuerpo.position = Vector3(0.0, borde.height * 0.5, 0.0)
	cambiar_visual(cuerpo)                     # quita el visual que traiga (la pieza de `_reactivo_pieza`), recoge los materiales de este
	_pintar_tinte(0.0)                         # `cambiar_visual` lo deja con el tinte de «apagado» (pensado para el brasero): la piedra va con su color
	if _forma_cuerpo != null and _forma_cuerpo.shape is BoxShape3D:
		_ajustar_cuerpo(_forma_cuerpo.shape as BoxShape3D, _forma_cuerpo)         # `_ready` ya la ajustó al visual de antes
	# La lámina de agua: el mismo agua de la boca de la tinaja (`material_caudal`, opaca) pero casi quieta, que es un cuenco y no un arroyo.
	var disco := CylinderMesh.new()
	disco.top_radius = CUENCO_AGUA_RADIO
	disco.bottom_radius = CUENCO_AGUA_RADIO
	disco.height = 0.01
	disco.radial_segments = 24
	disco.rings = 1
	disco.radial_segments = 40
	var lamina: ArrayMesh = LAMINA_HUECO.malla(malla, CUENCO_AGUA_Y / CUENCO_ESCALA, CUENCO_ESCALA) if malla != null else null
	_agua_pila = MeshInstance3D.new()
	_agua_pila.mesh = lamina if lamina != null else disco
	_agua_pila.material_override = AcueductoMeshy.material_agua(false)       # 13/12: el agua APROBADA (RecursosElementales.liquido), como en embudos y surcos; antes, `material_caudal`
	_agua_pila.position = Vector3(0.0, CUENCO_AGUA_Y, 0.0)
	_agua_pila.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_agua_pila)
	_lleno_agua = true                         # nace lleno: se ve el agua antes del primer golpe

## `hace_vapor`: el calor revienta el recipiente. El primer marcado es ya; los demás, cada VAPOR_INTERVALO_S s (en `_avanzar_relojes`). Queda vacío hasta que `brotar` lo llene.
func _vaporizar() -> void:
	_humedad_visual = 1.0
	if get_parent() is Node3D:
		preload("res://presentacion/feedback_objeto_3d.gd").rafaga(get_parent(),global_position+Vector3.UP*CUENCO_AGUA_Y,"burbuja",Color(0.55,0.77,0.85),6,0.7)
		preload("res://presentacion/feedback_objeto_3d.gd").rafaga(get_parent(),global_position+Vector3.UP*CUENCO_AGUA_Y,"gota",Color(0.45,0.7,0.85),4,0.6)
	_lleno_agua = false
	if _agua_pila != null:
		_agua_pila.visible = false
	var num: Array = _num_vapor()
	_vapor_faltan = int(num[0]) - 1
	_vapor_s = float(num[1])
	_marcar_vapor()
	set_process(true)

## [marcados, segundos entre marcados, escala de la bocanada, radio de emisión, bocanadas] de ESTA pieza: su fila de VAPOR_POR_TIPO, o la vía de serie (escala 0 = el `fx.vapor` de siempre).
func _num_vapor() -> Array:
	if VAPOR_POR_TIPO.has(tipo):
		return VAPOR_POR_TIPO[tipo] as Array
	return [VAPOR_MARCADOS, VAPOR_INTERVALO_S, 0.0, 0.0, 0]

## Marca `vapor` en la casilla de la pieza y en las de radio VAPOR_RADIO, con el `Terreno3D.estados.poner` de los demás estados de suelo (sobre una casilla viva le renueva el reloj).
## Además suelta la bocanada: la de serie (`fx.vapor`) o, si el tipo tiene fila propia, una más gorda.
func _marcar_vapor() -> void:
	for dx in range(-VAPOR_RADIO, VAPOR_RADIO + 1):
		for dy in range(-VAPOR_RADIO, VAPOR_RADIO + 1):
			Terreno3D.estados.poner(celda + Vector2i(dx, dy), EstadosSuelo3D.VAPOR, true)
	if fx == null:
		return
	var num: Array = _num_vapor()
	if float(num[2]) <= 0.0:
		fx.vapor(global_position + Vector3(0.0, 0.5, 0.0))
		return
	# Mismo emisor que `Vfx3D.vapor` (el flipbook de vapor.png), con más escala, más radio y más bocanadas.
	var gp: GPUParticles3D = ARTE_ENTORNO.vapor_emisor(fx, global_position + Vector3(0.0, 0.7, 0.0), maxf(fx.escala, 0.1) * float(num[2]), false, float(num[3]))
	gp.amount = int(num[4])

## El surtidor echa agua: columna de agua de 2 s, salpicadura en la pila y la pila se llena (se queda llena). Público para que
## el Juego lo dispare también sin hechizo (p. ej. al cargar una partida con el cauce ya lleno).
func brotar(instantaneo: bool = false) -> void:
	_humedad_visual = 1.0
	if _feedback_materia != null: _feedback_materia.estado(1)
	if not instantaneo and get_parent() is Node3D:
		preload("res://presentacion/feedback_objeto_3d.gd").rafaga(get_parent(),global_position+Vector3.UP*CUENCO_AGUA_Y,"onda",Color(0.45,0.72,0.85),2,1.7)
	if _es_tinaja:
		_brotar_tinaja(instantaneo)
		return
	var es_cuenco: bool = tipo == "cuenco"
	if fx != null:
		if es_cuenco:
			fx.salpicadura(global_position + Vector3(0.0, CUENCO_AGUA_Y, 0.0), 0.7)      # el cuenco solo se llena: salpicadura en la lámina, sin la columna del surtidor
		else:
			fx.lanzar_forma("columna", "agua", global_position, global_position, {"dura": 2.0})
			fx.salpicadura(global_position + Vector3(0.0, 0.32, 0.0), 0.6)
	if _agua_pila != null and not _agua_pila.visible:
		_agua_pila.visible = true
		_agua_pila.scale = Vector3(0.2, 1.0, 0.2)
		_agua_pila.create_tween().tween_property(_agua_pila, "scale", Vector3.ONE, 0.8).set_trans(Tween.TRANS_SINE)
	usado = true
	_lleno_agua = true
	activado.emit(tipo if es_cuenco else "surtidor", "agua")      # el cuenco avisa con su nombre: lo que escucha «surtidor» (el cauce del Bosque 1) no es suyo

func tender() -> void:
	if tipo != "puente" or usado:
		return
	usado = true
	_plegado = false
	var tw := create_tween()
	tw.tween_property(self, "rotation:z", 0.0, 0.9).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	tw.tween_callback(fx.chispazo.bind(global_position + Vector3(S * 0.5, 0.3, 0.0), "rayo"))
	activado.emit("puente", "")

## Algo con peso encima: se hunde y se queda (una vez, como en el 2D).
func pesar() -> void:
	if tipo != "placa" or usado:
		return
	usado = true
	_cedida = false
	var tw := create_tween()
	tw.tween_property(visual, "position:y", _y_placa - HUNDE_PLACA, 0.2)
	_pintar_emision(Color(0.5, 0.9, 0.6), 0.6)
	fx.chispazo(global_position + Vector3(0.0, 0.2, 0.0), "agua")
	activado.emit("placa", "")

## 13/12 (Pablo, revisión de reactivos: «revisar la reactividad al pisado»). La jugadora NO pesa bastante para hundir la placa de PESO (el puzle es traerle
## algo que pese: Bosque_02), pero pisarla ya no es mudo: mientras está encima la placa CEDE un poco y se tiñe tenue; al bajarse vuelve. No emite nada.
## Medido (exp_reactivos_a.gd): el modelo descansaba en y local −0,195, con el disco del centro bajo la hierba (solo se veía el aro), y al «hundirse» iba a −0,06 ABSOLUTO,
## es decir, SUBÍA 13 cm. Ahora descansa en −0,085 (aro, musgo y disco a la vista), cede a −0,105 con la jugadora y se hunde a −0,125 con peso
## (aún a la vista: a −0,155 la hierba ya la tapa casi entera, foto del 14/12).
const ALZA_PLACA: float = 0.11

const CEDE_PLACA: float = 0.02

const HUNDE_PLACA: float = 0.04

var _y_placa: float = 0.0

var _cedida: bool = false

var cedida: bool:
	get: return _cedida

func _ceder_placa(si: bool) -> void:
	if si == _cedida or visual == null or usado:
		return
	_cedida = si
	var tw := create_tween()
	tw.tween_property(visual, "position:y", _y_placa - (CEDE_PLACA if si else 0.0), 0.12)
	_pintar_emision(Color(0.5, 0.9, 0.6), 0.2 if si else 0.0)
	if si:
		Sfx.play(self, "placa_hunde", 0.0, -8.0)

func _jugadora_encima() -> bool:
	var j: Node3D = Puzle3D.jugador_nodo(get_tree(), null) if is_inside_tree() else null
	if j == null:
		return false
	var d: Vector3 = j.global_position - global_position
	return absf(d.x) <= S * 0.45 and absf(d.z) <= S * 0.45 and absf(d.y) < 1.0
