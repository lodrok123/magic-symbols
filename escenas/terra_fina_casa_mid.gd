extends "res://presentacion/camara_perspectiva_3d.gd"
## TERRA FINA, LA CASA DE MID POR DENTRO (fase 2, 30/12/2026): la sala de la maqueta de Codex (puerta 29) con la cámara A.
## Escena: escenas/PrototipoTerraFinaCasaMid.tscn. Se entra andando desde la plaza (tools\probar_terrafina_plaza.cmd).
##
##   · lo que se ve = arte/terra_fina_pueblo/casa_mid_interior.scn, que escribe herramientas/terra_fina_codex/exportar.py;
##   · la cama      = la de Meshy (arte/terra_fina_pueblo/hogar/), en el sitio de la de bloques, que no se exporta;
##   · paredes      = cajas en la capa de sólidos (paran hechizos) y barreras para la jugadora;
##   · muebles      = barreras que solo frenan a la jugadora (`Terreno3D.jambas`).
## Las coordenadas de aquí son las de la sala en la maqueta: x de -6 a 6, z de -4,5 (fondo) a 4,6 (puerta).

const Comun := preload("res://escenas/terra_fina_comun.gd")
const INTERIOR := "res://arte/terra_fina_pueblo/casa_mid_interior.scn"
## Los muebles de la maqueta están hechos para una Mid de unos 2,2 m, no de 1,65 como la plaza (mesa y carcaj de 1,01 m, arco de
## 2,6 m de ancho, techo a 4,25 m): con 1/2,2 la mesa queda a 0,46 u, por la cintura de Mid. La misma escala en los tres ejes.
const ESCALA := 1.0 / 2.2
## La cama de Meshy: largo en unidades del juego. El factor sale de aquí y es el mismo en los tres ejes.
const CAMA := "res://arte/terra_fina_pueblo/hogar/cama_moura.gltf"
const CAMA_LARGO_U := 1.30
## La cama en la sala: la x de su centro y la z del cabecero, pegado a la pared del fondo (el centro del largo sale del tamaño).
const CAMA_X := -3.926
const CABECERO_Z := -3.712
## Cara de arriba de la tarima.
const TARIMA := 0.009
## El (0, 0) de la sala en el centro de las casillas R (columnas 1-4, filas 1-3).
const ORIGEN := Vector3(3.0 * S, ALTO, 2.5 * S)
## Donde se aparece al entrar de la calle.
const ENTRADA := Vector2(0.0, 3.3)
## El hueco de la puerta: a partir de esta z (hacia el sur) se sale.
const PUERTA_Z := 3.95
const PUERTA_ANCHO := 1.0
## Muebles: rectángulos (x0, z0, x1, z1).
const MUEBLES: Array[Vector4] = [
	Vector4(-4.82, -0.13, -3.04, 0.75),    # arcón a los pies
	Vector4(2.17, 0.88, 5.18, 2.12),       # mesa
	Vector4(2.45, -4.45, 4.60, -2.45),     # hogar
	Vector4(-0.05, -4.45, 1.65, -3.15),    # sillar del trisquel
	Vector4(-2.20, -4.45, -0.35, -3.80),   # estante
	Vector4(4.20, -1.70, 5.65, -0.85),     # cajón de la leña
]
## Cosas redondas: (x, z, radio), en metros de la sala como los rectángulos.
const BULTOS: Array[Vector3] = [
	Vector3(3.59, 2.69, 0.41),    # silla
	Vector3(-4.37, 2.51, 0.50),   # cesto y arco
	Vector3(-2.44, 2.58, 0.36),   # tinaja con planta
	Vector3(-5.28, 3.39, 0.26),   # planta del rincón
	Vector3(-5.25, 0.13, 0.20),   # carcaj
]

## Terra Fina es de antes del Canouro: Mid no lleva el Brazal en el antebrazo, ni hay guardia, hasta tenerlo en la mochila (`Guardia._activa`).
var pide_brazal := true
## En la ciudad no se lanzan hechizos (`Lanzador3D.sin_hechizos`): ni teclas, ni libro de hechizos, ni sus huecos en pantalla.
var sin_hechizos := true
var _mat_estados: ShaderMaterial
var _llega_de_la_calle := false


func _ready() -> void:
	Comun.dar_de_alta()
	_llega_de_la_calle = Niveles.entrada_pendiente == "inicio"
	if _llega_de_la_calle:
		Comun.sin_resumen()
	super._ready()
	_ocultar_dibujo_del_juego()
	_montar_sala()
	_cerrar_sala()
	_montar_cama()
	var lamina := Comun.lamina_estados(_lado, S, ALTO, Callable())
	_mat_estados = lamina.material_override
	_recortar_a_la_sala(lamina)
	add_child(lamina)
	_montar_luces()
	_montar_puerta()
	_colocar_jugadora(ENTRADA)
	_hud_oculto = true


func _exit_tree() -> void:
	Terreno3D.jambas.clear()
	super._exit_tree()


func _process(delta: float) -> void:
	super._process(delta)
	if _mat_estados != null and _mat_suelo != null:
		_mat_estados.set_shader_parameter("estado_juego", _mat_suelo.get_shader_parameter("estado_juego"))
	# Tras un viaje, de la casilla de la entrada a delante de la puerta, aún con la pantalla en negro.
	if _llega_de_la_calle and Niveles.entrada_pendiente == "" and _jugador != null:
		_llega_de_la_calle = false
		_montar_ambiente()      # el viaje acaba de reponer la luz de la zona
		Comun.llegar(self, punto_maqueta(ENTRADA.x, ENTRADA.y), Vector3(0.0, 0.0, -1.0))
		_pies_suave = punto_maqueta(ENTRADA.x, ENTRADA.y)
		_camara_salto = true


## Coordenadas de la sala (x, z) → punto del mundo del juego, a ras del suelo.
func punto_maqueta(x: float, z: float) -> Vector3:
	return Vector3(ORIGEN.x + x * ESCALA, ALTO, ORIGEN.z + z * ESCALA)


func _ocultar_dibujo_del_juego() -> void:
	_props.visible = false
	# El borde del mapa que dibuja el juego asomaba como un marco oscuro alrededor de la sala.
	for nombre: String in ["BordesMapa", "Precipicio"]:
		var borde := get_node_or_null(nombre) as Node3D
		if borde != null:
			borde.visible = false
	for hijo in get_children():
		if hijo is MultiMeshInstance3D:
			(hijo as MultiMeshInstance3D).visible = false


func _montar_sala() -> void:
	var sala := (load(INTERIOR) as PackedScene).instantiate() as Node3D
	sala.position = ORIGEN
	sala.scale = Vector3.ONE * ESCALA
	add_child(sala)


## La lámina de estados cubre casillas enteras (R: columnas 1-4, filas 1-3) y la sala es más pequeña: se encoge a sus paredes para
## que no salgan charcos ni quemaduras en lo negro de alrededor. Cada punto sigue leyendo el estado de donde está.
func _recortar_a_la_sala(lamina: Node3D) -> void:
	var a := punto_maqueta(-6.0, -4.5)
	var b := punto_maqueta(6.0, 4.6)
	var k := Vector3((b.x - a.x) / (4.0 * S), 1.0, (b.z - a.z) / (3.0 * S))
	lamina.scale = k
	lamina.position = Vector3(a.x - S * k.x, 0.0, a.z - S * k.z)


func _cerrar_sala() -> void:
	# Paredes para la jugadora: fondo, costados y fachada (con el hueco de la puerta) y, detrás del hueco, un tope.
	_barrera(Vector2(-6.0, -4.45), Vector2(6.0, -4.45), 0.0)
	for lado: float in [-1.0, 1.0]:
		_barrera(Vector2(lado * 5.9, -4.45), Vector2(lado * 5.9, 4.6), 0.0)
		_barrera(Vector2(lado * 1.25, 4.62), Vector2(lado * 6.0, 4.62), 0.0)
	_barrera(Vector2(-1.25, 5.0), Vector2(1.25, 5.0), 0.0)
	for m: Vector4 in MUEBLES:
		_cercar(m)
	for b: Vector3 in BULTOS:
		_barrera(Vector2(b.x, b.y), Vector2(b.x, b.y), b.z * ESCALA)
	# Paredes para los hechizos: (centro x, centro z, ancho, fondo, alto), todo en metros de la sala.
	_pared(0.0, -4.75, 12.4, 0.5, 4.29)
	for lado: float in [-1.0, 1.0]:
		_pared(lado * 6.2, 0.0, 0.4, 9.2, 1.65)
		_pared(lado * 3.6, 4.65, 4.8, 0.36, 0.74)


## La cama entra a su tamaño (sin estirar), apoyada en la tarima y con el cabecero (−Z del modelo) hacia la pared del fondo.
## Su huella para la jugadora se mide del propio modelo.
func _montar_cama() -> void:
	var cama := (load(CAMA) as PackedScene).instantiate() as Node3D
	cama.name = "CamaMoura"
	var caja := _caja_de(cama, Transform3D.IDENTITY)
	var factor := CAMA_LARGO_U / caja.size.z
	cama.scale = Vector3.ONE * factor
	var centro := caja.get_center() * factor
	var medio := Vector2(caja.size.x, caja.size.z) * factor * 0.5 / ESCALA
	var en_sala := Vector2(CAMA_X, CABECERO_Z + medio.y)
	cama.position = punto_maqueta(en_sala.x, en_sala.y) - Vector3(centro.x, 0.0, centro.z)
	cama.position.y = ALTO + TARIMA * ESCALA - caja.position.y * factor
	add_child(cama)
	_cercar(Vector4(en_sala.x - medio.x, en_sala.y - medio.y, en_sala.x + medio.x, en_sala.y + medio.y))


## Caja de las mallas de `nodo`, en las coordenadas de su padre sin la transformación de `nodo`.
func _caja_de(nodo: Node3D, hasta: Transform3D) -> AABB:
	var caja := AABB()
	if nodo is MeshInstance3D:
		caja = hasta * (nodo as MeshInstance3D).mesh.get_aabb()
	for hijo in nodo.get_children():
		if hijo is Node3D:
			var otra := _caja_de(hijo, hasta * (hijo as Node3D).transform)
			if otra.size != Vector3.ZERO:
				caja = otra if caja.size == Vector3.ZERO else caja.merge(otra)
	return caja


## Las cuatro caras de un mueble rectangular (x0, z0, x1, z1).
func _cercar(m: Vector4) -> void:
	_barrera(Vector2(m.x, m.y), Vector2(m.z, m.y), 0.0)
	_barrera(Vector2(m.x, m.w), Vector2(m.z, m.w), 0.0)
	_barrera(Vector2(m.x, m.y), Vector2(m.x, m.w), 0.0)
	_barrera(Vector2(m.z, m.y), Vector2(m.z, m.w), 0.0)


func _barrera(a: Vector2, b: Vector2, r: float) -> void:
	Comun.barrera(punto_maqueta(a.x, a.y), punto_maqueta(b.x, b.y), r)


func _pared(x: float, z: float, ancho: float, fondo: float, alto_sala: float) -> void:
	var alto := alto_sala * ESCALA
	var cuerpo := StaticBody3D.new()
	cuerpo.collision_layer = Terreno3D.CAPA_SOLIDO
	cuerpo.collision_mask = 0
	var forma := CollisionShape3D.new()
	var caja := BoxShape3D.new()
	caja.size = Vector3(ancho * ESCALA, alto, fondo * ESCALA)
	forma.shape = caja
	forma.position = punto_maqueta(x, z) + Vector3(0.0, alto * 0.5, 0.0)
	cuerpo.add_child(forma)
	add_child(cuerpo)


## Noche fuera (fondo azul casi negro) y una luz general cálida y baja.
func _montar_ambiente() -> void:
	_env.background_mode = Environment.BG_COLOR
	_env.background_color = Color(0.018, 0.030, 0.045)
	_env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	_env.ambient_light_color = Color(0.74, 0.66, 0.66)
	_env.ambient_light_energy = 0.40
	_env.tonemap_exposure = 0.85
	_sol.light_color = Color(0.70, 0.76, 1.0)
	_sol.light_energy = 0.15


## Dentro mandan el hogar y los faroles de la maqueta.
func _montar_luces() -> void:
	_montar_ambiente()
	for luz: OmniLight3D in find_children("*", "OmniLight3D", true, false):
		if luz.get_parent().name != "CasaMid":
			continue
		luz.omni_range *= ESCALA
		luz.light_energy *= 0.6
		luz.light_specular = 0.1
	var hogar := OmniLight3D.new()
	# Altura y alcance en metros de la sala, para que encojan con ella.
	hogar.position = punto_maqueta(3.52, -2.2) + Vector3(0.0, 0.99 * ESCALA, 0.0)
	hogar.light_color = Color(1.0, 0.55, 0.22)
	hogar.light_energy = 1.1
	hogar.light_specular = 0.1
	hogar.omni_range = 5.94 * ESCALA
	add_child(hogar)


func _montar_puerta() -> void:
	var puerta := Comun.Puerta.new()
	puerta.name = "PuertaCalle"
	puerta.nivel_raiz = self
	puerta.salida = "a_plaza"
	puerta.dentro = func(p: Vector3) -> bool:
		var m := Vector2((p.x - ORIGEN.x) / ESCALA, (p.z - ORIGEN.z) / ESCALA)
		return absf(m.x) < PUERTA_ANCHO and m.y > PUERTA_Z
	add_child(puerta)


func _colocar_jugadora(p: Vector2) -> void:
	if _jugador == null:
		return
	_jugador.position = punto_maqueta(p.x, p.y)
	_pies_suave = _jugador.position
	_camara_salto = true
