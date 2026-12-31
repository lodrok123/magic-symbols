extends "res://presentacion/camara_perspectiva_3d.gd"
## TERRA FINA, LA PLAZA ALTA DE LA MOURINDADE (fase 1, 30/12/2026): el trozo de la maqueta de Codex andando con la jugadora, la cámara A y
## los hechizos del juego. Escena: escenas/PrototipoTerraFinaPlaza.tscn (tools\probar_terrafina_plaza.cmd).
##
##   · lo pisable  = mundo/datos_nivel/mapas/TerraFinaPlaza.txt, más los círculos de `_cerrar_atrezo` (barandas, forja, barriles…);
##   · lo que se ve = arte/terra_fina_pueblo/mourindade_{plaza,fondo}.scn, que escribe herramientas/terra_fina_codex/exportar.py;
##   · el suelo del juego no se dibuja aquí: los estados (mojado, quemado, helado) se pintan en una lámina propia sobre el empedrado.
##
## El río de abajo es solo imagen: no es agua del juego.

const CARPETA := "res://arte/terra_fina_pueblo/"
## La maqueta está hecha para una Mid de unos 2,2 m (puertas de 2,75 m), igual que el interior de la casa: 1/2,2, uniforme en los tres ejes.
const ESCALA := 1.0 / 2.2
## Altura del empedrado de la plaza en la maqueta: queda a ras del suelo del juego (ALTO).
const PISO_MAQUETA := 4.68
## Dónde cae el (0, 0) de la maqueta: x = 0 (el río) en el centro de la columna 6, y z = -5 (el puente) en el centro de la fila 5.
const ORIGEN := Vector3(6.5 * S, ALTO - PISO_MAQUETA * ESCALA, 5.5 * S + 5.0 * ESCALA)
## Lo que se ve en cada borde del empedrado (maqueta): cara de las barandas del río, fachadas, borde sur, extremos y pretiles del puente.
const CARA_BARANDA := 3.66
const FACHADAS_Z := -10.9
const BORDE_SUR_Z := -1.35
const EXTREMO_X := 20.7
const PRETIL := 1.95
## A cuánto llega el centro de Mid de cada uno (u). La barrera para a `MARGEN_HUELLA` de su línea, así que la línea va esa diferencia por fuera.
const ARRIMO := 0.1
const METE := (Terreno3D.MARGEN_HUELLA - ARRIMO) / ESCALA
## Delante de la Casa de Mid (maqueta).
const INICIO_MAQUETA := Vector2(-11.45, -9.4)
## Donde se aparece al salir de la casa.
const SALIDA_DE_CASA := Vector2(-11.45, -9.3)
## La puerta: a partir de esta z (hacia el norte) se entra.
const PUERTA_MID := Vector2(-11.45, -9.95)
## «Subida a Terra Fina», el marco de la fachada norte: a partir de esta z se sube al valle; al bajar de él se aparece delante.
const PUERTA_VALLE := Vector2(6.0, -10.2)
const LLEGADA_DEL_VALLE := Vector2(6.0, -9.1)
const Comun := preload("res://escenas/terra_fina_comun.gd")
const COLOR_FONDO := Color(0.030, 0.043, 0.085)
const COLOR_FAROL := Color(1.0, 0.66, 0.32)

## Para las capturas: sin la roca, la cascada ni la galería.
@export var con_fondo: bool = true
## Terra Fina es de antes del Canouro: Mid no lleva el Brazal en el antebrazo, ni hay guardia, hasta tenerlo en la mochila (`Guardia._activa`).
var pide_brazal := true
## En la ciudad no se lanzan hechizos (`Lanzador3D.sin_hechizos`): ni teclas, ni libro de hechizos, ni sus huecos en pantalla.
var sin_hechizos := true

var _raiz_tf: Node3D
var _perfil := PackedVector2Array()
var _mat_estados: ShaderMaterial
var _llega_de_la_casa := false
var _llega_del_valle := false


func _ready() -> void:
	Comun.dar_de_alta()
	_llega_de_la_casa = Niveles.entrada_pendiente == "casa_mid"
	_llega_del_valle = Niveles.entrada_pendiente == "valle"
	if _llega_de_la_casa or _llega_del_valle:
		Comun.sin_resumen()
	super._ready()
	_ocultar_dibujo_del_juego()
	_montar_maqueta()
	_cerrar_atrezo()
	_montar_estados()
	_montar_luces()
	_montar_pared_norte()
	_montar_puerta()
	_colocar_jugadora(INICIO_MAQUETA)
	_hud_oculto = true      # el texto de laboratorio de la cámara A no sale en este nivel


func _exit_tree() -> void:
	Terreno3D.perfil_relieve = Callable()
	Terreno3D.jambas.clear()
	super._exit_tree()


func _process(delta: float) -> void:
	super._process(delta)
	if _mat_estados != null and _mat_suelo != null:
		_mat_estados.set_shader_parameter("estado_juego", _mat_suelo.get_shader_parameter("estado_juego"))
	# El viaje ya ha puesto a la jugadora en el centro de la casilla de la entrada: se arrima a la puerta, aún con la pantalla en negro.
	if (_llega_de_la_casa or _llega_del_valle) and Niveles.entrada_pendiente == "" and _jugador != null:
		var delante := LLEGADA_DEL_VALLE if _llega_del_valle else SALIDA_DE_CASA
		_llega_de_la_casa = false
		_llega_del_valle = false
		_montar_ambiente()      # el viaje acaba de reponer la luz de la zona
		Comun.llegar(self, punto_maqueta(delante.x, delante.y), Vector3(0.0, 0.0, 1.0))
		_pies_suave = punto_maqueta(delante.x, delante.y)
		_camara_salto = true


## Coordenadas de la maqueta (x, z) → punto del mundo del juego, a ras de la plaza.
func punto_maqueta(x: float, z: float) -> Vector3:
	return Vector3(ORIGEN.x + x * ESCALA, ALTO, ORIGEN.z + z * ESCALA)


## La maqueta del juego dibuja suelo, muros y adornos a partir de las letras: aquí todo eso lo pone la maqueta de Codex.
func _ocultar_dibujo_del_juego() -> void:
	_props.visible = false
	for hijo in get_children():
		if hijo is MultiMeshInstance3D:
			(hijo as MultiMeshInstance3D).visible = false


func _montar_maqueta() -> void:
	_raiz_tf = Node3D.new()
	_raiz_tf.name = "Mourindade"
	_raiz_tf.position = ORIGEN
	_raiz_tf.scale = Vector3.ONE * ESCALA
	add_child(_raiz_tf)
	var plaza := (load(CARPETA + "mourindade_plaza.scn") as PackedScene).instantiate() as Node3D
	_raiz_tf.add_child(plaza)
	if con_fondo:
		_raiz_tf.add_child((load(CARPETA + "mourindade_fondo.scn") as PackedScene).instantiate())
	_perfil = plaza.get_meta("puente_perfil", PackedVector2Array())
	Terreno3D.perfil_relieve = _relieve_puente
	for ap: AnimationPlayer in plaza.find_children("*", "AnimationPlayer", true, false):
		for clip in ap.get_animation_list():
			if "idle" in clip.to_lower():
				ap.get_animation(clip).loop_mode = Animation.LOOP_LINEAR
				ap.play(clip)
				break


## La jugadora pisa las losas del puente, que suben al centro y quedan algo hundidas a los lados: altura respecto a la plaza, en unidades del juego.
func _relieve_puente(p: Vector3) -> float:
	var x := (p.x - ORIGEN.x) / ESCALA
	var z := (p.z - ORIGEN.z) / ESCALA
	if _perfil.size() < 2 or z < -7.2 or z > -2.8 or x <= _perfil[0].x or x >= _perfil[_perfil.size() - 1].x:
		return 0.0
	for i in range(_perfil.size() - 1):
		if x <= _perfil[i + 1].x:
			var t := inverse_lerp(_perfil[i].x, _perfil[i + 1].x, x)
			return (lerpf(_perfil[i].y, _perfil[i + 1].y, t) - PISO_MAQUETA) * ESCALA
	return 0.0


## Lo que se ve y no se atraviesa, en coordenadas de la maqueta. Son círculos que solo frenan a la jugadora (`Terreno3D.jambas`):
## los hechizos les pasan por encima.
func _cerrar_atrezo() -> void:
	var rio := CARA_BARANDA - METE
	var norte := FACHADAS_Z - METE
	var sur := BORDE_SUR_Z + METE
	var fin := EXTREMO_X + METE
	var pretil := PRETIL + METE
	for lado: float in [-1.0, 1.0]:
		# Barandas del río, a los dos lados del puente, y pretiles del puente: se juntan en las cuatro esquinas.
		_barrera(Vector2(lado * rio, norte), Vector2(lado * rio, -5.0 - pretil), 0.0)
		_barrera(Vector2(lado * rio, -5.0 + pretil), Vector2(lado * rio, sur), 0.0)
		_barrera(Vector2(-rio, -5.0 + lado * pretil), Vector2(rio, -5.0 + lado * pretil), 0.0)
		# Fachadas, borde sur (la plaza baja por las escaleras, que no se pisan) y los dos extremos con sus escaleras a la galería.
		_barrera(Vector2(lado * rio, norte), Vector2(lado * fin, norte), 0.0)
		_barrera(Vector2(lado * rio, sur), Vector2(lado * fin, sur), 0.0)
		_barrera(Vector2(lado * fin, norte), Vector2(lado * fin, sur), 0.0)
		# Barril, caja y el poste con su farol.
		_barrera(Vector2(lado * 19.4, -8.6), Vector2(lado * 19.4, -8.6), 0.5)
		_barrera(Vector2(lado * 20.5, -8.75), Vector2(lado * 20.5, -8.75), 0.5)
		_barrera(Vector2(lado * 17.84, -7.67), Vector2(lado * 17.84, -7.67), 0.13)
	# Sillares, sillar del trisquel, forja, telares y cesto.
	for x: float in [-16.0, -8.0]:
		_barrera(Vector2(x - 0.95, -7.8), Vector2(x + 0.95, -7.8), 0.17)
	_barrera(Vector2(-12.0, -5.0), Vector2(-12.0, -5.0), 0.56)
	_barrera(Vector2(-20.4, -1.9), Vector2(-18.3, -1.9), 0.91)
	for x: float in [9.0, 15.0]:
		_barrera(Vector2(x - 0.95, -7.0), Vector2(x + 0.95, -7.0), 0.08)
	_barrera(Vector2(-15.0, -4.0), Vector2(-15.0, -4.0), 0.36)
	# Los vecinos de adorno.
	for v: Node in _raiz_tf.find_children("Vecino_*", "Node3D", true, false):
		var p := (v as Node3D).position
		_barrera(Vector2(p.x, p.z), Vector2(p.x, p.z), 0.33)


## Tramo de `a` a `b` con radio `r`, todo en metros de la maqueta.
func _barrera(a: Vector2, b: Vector2, r: float) -> void:
	Comun.barrera(punto_maqueta(a.x, a.y), punto_maqueta(b.x, b.y), r * ESCALA)


## Lámina de estados sobre el empedrado.
func _montar_estados() -> void:
	var lamina := Comun.lamina_estados(_lado, S, ALTO, _relieve_puente)
	_mat_estados = lamina.material_override
	add_child(lamina)


## La puerta de la Casa de Mid y la subida al valle: se entra andando hasta ellas (o con E).
func _montar_puerta() -> void:
	var puerta := Comun.Puerta.new()
	puerta.name = "PuertaCasaMid"
	puerta.nivel_raiz = self
	puerta.salida = "a_casa"
	puerta.dentro = func(p: Vector3) -> bool:
		var m := Vector2((p.x - ORIGEN.x) / ESCALA, (p.z - ORIGEN.z) / ESCALA)
		return absf(m.x - PUERTA_MID.x) < 0.75 and m.y < PUERTA_MID.y
	add_child(puerta)
	var subida := Comun.Puerta.new()
	subida.name = "PuertaValle"
	subida.nivel_raiz = self
	subida.salida = "a_valle"
	subida.dentro = func(p: Vector3) -> bool:
		var m := Vector2((p.x - ORIGEN.x) / ESCALA, (p.z - ORIGEN.z) / ESCALA)
		return absf(m.x - PUERTA_VALLE.x) < 0.7 and m.y < PUERTA_VALLE.y
	add_child(subida)


## Cueva de noche: fondo azul oscuro y la luz la ponen los faroles. Las energías de la maqueta son del render de compatibilidad.
func _montar_ambiente() -> void:
	_env.background_mode = Environment.BG_COLOR
	_env.background_color = COLOR_FONDO
	_env.ambient_light_color = Color(0.42, 0.52, 0.80)
	_env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	_env.ambient_light_energy = 0.34
	_env.tonemap_exposure = 0.78
	_sol.light_color = Color(0.55, 0.68, 1.0)
	_sol.light_energy = 0.12


func _montar_luces() -> void:
	_montar_ambiente()
	for luz: OmniLight3D in _raiz_tf.find_children("*", "OmniLight3D", true, false):
		# El alcance de una luz no se escala con la raíz: se pasa a mano.
		luz.omni_range *= ESCALA
		luz.light_energy *= 0.55
		luz.light_specular = 0.1
	var plaza := _raiz_tf.get_child(0) as Node3D
	var faroles: PackedVector3Array = plaza.get_meta("faroles", PackedVector3Array())
	for f in faroles:
		var luz := OmniLight3D.new()
		luz.position = ORIGEN + f * ESCALA
		luz.light_color = COLOR_FAROL
		luz.light_energy = 0.55
		luz.light_specular = 0.1
		luz.omni_range = 4.29 * ESCALA
		add_child(luz)


## Las fachadas del norte, como caja en la capa de sólidos: la cámara A no se mete en la roca al mirar hacia el sur.
func _montar_pared_norte() -> void:
	var cuerpo := StaticBody3D.new()
	cuerpo.name = "ParedNorte"
	cuerpo.collision_layer = Terreno3D.CAPA_SOLIDO
	cuerpo.collision_mask = 0
	var forma := CollisionShape3D.new()
	var caja := BoxShape3D.new()
	caja.size = Vector3(56.0, 9.9, 1.5) * ESCALA
	forma.shape = caja
	forma.position = punto_maqueta(0.0, -12.4) + Vector3(0.0, caja.size.y * 0.5, 0.0)
	cuerpo.add_child(forma)
	add_child(cuerpo)


func _colocar_jugadora(p: Vector2) -> void:
	if _jugador == null:
		return
	_jugador.position = punto_maqueta(p.x, p.y)
	_pies_suave = _jugador.position
	_camara_salto = true
