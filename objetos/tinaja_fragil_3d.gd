extends "res://objetos/pieza_reactiva_3d.gd"
## Apoyo consumible: cualquier hechizo o explosión rompe el recipiente.
## El derrame usa agua de verdad y los contratos del mundo; no reconoce glifos.
## Se distingue de la tinaja-fuente `u`: esta se vacía una vez, sin canal ni llave.
## 22/12/2026 (Gondemunde, el lagar): `vierte=n|e|s|o` + `volumen=<u³>` = una tinaja GRANDE arrimada a una pila: al romperse, su agua cae en la casilla de ese lado (la simulación la
## reparte). Se dibuja con la tinaja de barro del juego y deja los cascotes. Sin `vierte`, lo de siempre.
## 23/12/2026 (playtest de Pablo: «cambiaría el asset para que se entienda, por algo que deje mucha agua de golpe»): `modelo=cuba` = una CUBA de duelas abierta y llena hasta el borde, arrimada
## a la pila y algo vencida hacia ella. Al recibir un hechizo o un empujón VUELCA hacia `vierte` y suelta su agua de una vez; se queda tumbada, vacía. Mismas maderas, aros y agua que el cubo colgante.
signal derramada

const AGUA: RuneData = preload("res://nucleo/water_rune.tres")
const RADIO_CAS: float = 1.5
const VOLUMEN: float = 0.24
const GRUPO: String = "tinajas_fragiles"
var celda: Vector2i
var rota: bool = false
var alcanzadas: Array = []
var _preparada: bool = false
var _visual: Node3D
var vierte: Vector2i = Vector2i.ZERO        ## hacia qué casilla vecina cae el agua (cero = tinaja pequeña)
var volumen: float = 0.0
const ESCALA_GRANDE: float = 0.78
const Geo = preload("res://objetos/mecanismos/geometria_mecanismos.gd")
const CUBA_R: float = 0.66                  ## u: radio de la cuba
const CUBA_ALTO: float = 1.25
const CUBA_VENCIDA: float = 0.10            ## rad que ya se inclina hacia la pila antes de tocarla
const CUBA_CAIDA: float = 1.92              ## rad en que acaba: la boca por debajo del borde de la pila
const PASOS_VERTIDO: int = 24
const T_VERTIDO: float = 0.8                ## s que tarda en salir el agua
const T_VUELCO: float = 0.55                ## s que tarda en caer
var cuba: bool = false
var _pivote: Node3D = null                  ## en el canto de la cuba que da a la pila: gira alrededor de él
var _agua_cuba: MeshInstance3D = null


func preparar(c: Vector2i) -> void:
	celda = c
	position = Terreno3D.centro_de(c, Terreno3D.y_pies(c))
	Terreno3D.bloquear_celda(c)
	_preparada = true


func _ready() -> void:
	add_to_group(GRUPO)
	add_to_group("explosionable")
	monitoring = false
	collision_mask = 0
	collision_layer = Lanzador3D.CAPA_REACTIVO
	var forma := CollisionShape3D.new()
	var caja := BoxShape3D.new()
	caja.size = Vector3(0.7, 0.85, 0.7)
	forma.shape = caja
	forma.position.y = 0.425
	add_child(forma)
	if vierte != Vector2i.ZERO:
		caja.size = Vector3(0.95, 1.2, 0.95)
		forma.position.y = 0.6
		if cuba:
			caja.size = Vector3(1.3, 1.3, 1.3)
			forma.position = _hacia() * _adelanto_cuba() + Vector3(0.0, 0.65, 0.0)
			_montar_cuba()
			return
		_visual = (load("res://arte/piezas/tinaja_ruina.tscn") as PackedScene).instantiate() as Node3D
		_visual.scale = Vector3.ONE * ESCALA_GRANDE
		for cuerpo_f in _visual.find_children("*", "CollisionObject3D", true, false):
			(cuerpo_f as CollisionObject3D).collision_layer = 0          # choca y recibe golpes esta pieza, no el modelo
		add_child(_visual)
		return
	# Provisional: cerámica azul, boca abierta y agua visible; no se confunde con pólvora.
	_visual = Node3D.new()
	add_child(_visual)
	var cuerpo := MeshInstance3D.new()
	var cilindro := CylinderMesh.new()
	cilindro.top_radius = 0.26
	cilindro.bottom_radius = 0.35
	cilindro.height = 0.8
	cuerpo.mesh = cilindro
	cuerpo.position.y = 0.4
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.12, 0.48, 0.65)
	material.roughness = 0.45
	cuerpo.material_override = material
	_visual.add_child(cuerpo)
	var boca := MeshInstance3D.new()
	var aro := TorusMesh.new()
	aro.inner_radius = 0.23
	aro.outer_radius = 0.3
	boca.mesh = aro
	boca.position.y = 0.81
	boca.material_override = material
	_visual.add_child(boca)
	var agua := MeshInstance3D.new()
	var disco := CylinderMesh.new()
	disco.top_radius = 0.23
	disco.bottom_radius = 0.23
	disco.height = 0.015
	agua.mesh = disco
	agua.position.y = 0.805
	var azul := StandardMaterial3D.new()
	azul.albedo_color = Color(0.3, 0.85, 0.95)
	azul.roughness = 0.12
	agua.material_override = azul
	_visual.add_child(agua)


func _hacia() -> Vector3:
	return Vector3(float(vierte.x), 0.0, float(vierte.y))


## Lo que se arrima la cuba a la pila desde el centro de su casilla.
func _adelanto_cuba() -> float:
	return Terreno3D.casilla * 0.5 - CUBA_R - 0.12


func _montar_cuba() -> void:
	var madera: Material = Geo.comun("madera")
	var hierro: Material = Geo.comun("hierro")
	_pivote = Node3D.new()
	_pivote.name = "Cuba"
	add_child(_pivote)
	_pivote.position = _hacia() * (_adelanto_cuba() + CUBA_R)
	var c := Node3D.new()
	_pivote.add_child(c)
	c.position = -_hacia() * CUBA_R
	var n: int = 18
	for i in range(n):
		var a: float = TAU * float(i) / float(n)
		var duela := _malla_cuba(_caja_cuba(Vector3(TAU * CUBA_R / float(n) - 0.012, CUBA_ALTO + (0.05 if i % 4 == 0 else 0.0), 0.115)), madera, c)
		duela.position = Vector3(cos(a) * CUBA_R, CUBA_ALTO * 0.5, sin(a) * CUBA_R)
		duela.rotation.y = -a + PI * 0.5
	var base := CylinderMesh.new()
	base.top_radius = CUBA_R - 0.02
	base.bottom_radius = CUBA_R - 0.02
	base.height = 0.08
	_malla_cuba(base, madera, c).position.y = 0.06
	for y in [0.2, 0.68, CUBA_ALTO - 0.14]:
		var aro := TorusMesh.new()
		aro.inner_radius = CUBA_R + 0.015
		aro.outer_radius = CUBA_R + 0.07
		_malla_cuba(aro, hierro, c).position.y = float(y)
	var disco := CylinderMesh.new()
	disco.top_radius = CUBA_R - 0.03
	disco.bottom_radius = CUBA_R - 0.03
	disco.height = 0.04
	_agua_cuba = _malla_cuba(disco, agua_quieta(0.34), c)                    # 25/12/2026: el agua aprobada, oscura y quieta dentro de la cuba
	_agua_cuba.position.y = CUBA_ALTO - 0.145
	# La cuña de atrás explica por qué está vencida hacia la pila (y por qué cae con un golpe).
	var cuna := _malla_cuba(_caja_cuba(Vector3(0.5, 0.16, 0.5)), madera, self)
	cuna.position = _hacia() * (_adelanto_cuba() - CUBA_R + 0.12) + Vector3(0.0, 0.05, 0.0)
	_girar_cuba(CUBA_VENCIDA)


## 25/12/2026: el agua APROBADA vista dentro de un recipiente. Los mismos tonos, oscurecidos (`luz` 0..1), casi parada y sin espuma de contacto: con los de serie, que no llevan
## sombra, un disco pequeño salía como un tapón blanco. Cada llamada da un material propio.
static func agua_quieta(luz: float) -> Material:
	var mat: ShaderMaterial = AcueductoMeshy.material_agua()
	for nombre in ["tono_a", "tono_b", "tono_c", "color_causticas", "tinte_fresnel"]:
		var v: Variant = mat.get_shader_parameter(nombre)
		if v is Color:
			var c: Color = v as Color
			var fuerza: float = luz * (0.6 if nombre in ["tono_c", "color_causticas", "tinte_fresnel"] else 1.0)
			mat.set_shader_parameter(nombre, Color(c.r * fuerza, c.g * fuerza, c.b * fuerza, c.a))
	mat.set_shader_parameter("velocidad", 0.2)
	mat.set_shader_parameter("suavidad_contacto", 0.002)
	mat.set_shader_parameter("espuma_contacto", 0.0)
	return mat


func _caja_cuba(tam: Vector3) -> BoxMesh:
	var b := BoxMesh.new()
	b.size = tam
	return b


func _malla_cuba(malla: Mesh, mat: Material, padre: Node3D) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = malla
	mi.material_override = mat
	padre.add_child(mi)
	return mi


func _girar_cuba(angulo: float) -> void:
	_pivote.basis = Basis(Vector3.UP.cross(_hacia()).normalized(), angulo)


## Cae, y a media caída sale el agua: el golpe se ve en la cuba, en el chorro y en la pila, por ese orden.
func _volcar_cuba() -> void:
	var tw: Tween = create_tween()
	tw.tween_method(_girar_cuba, CUBA_VENCIDA, CUBA_CAIDA, T_VUELCO).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.parallel().tween_callback(_soltar_agua_cuba).set_delay(T_VUELCO * 0.62)
	tw.tween_method(_girar_cuba, CUBA_CAIDA, CUBA_CAIDA - 0.09, 0.12)
	tw.tween_method(_girar_cuba, CUBA_CAIDA - 0.09, CUBA_CAIDA, 0.14)


func _verter_tanda() -> void:
	if Terreno3D.agua_sim != null:
		Terreno3D.agua_sim.anadir(Terreno3D.centro_de(celda + vierte), volumen / float(PASOS_VERTIDO), 0.95)


func _soltar_agua_cuba() -> void:
	_agua_cuba.visible = false
	# De una sentada, 5 u³ en un círculo de 0,7 u levantan una torre de agua de tres unidades: se echan en PASOS_VERTIDO tandas, lo que dura la lengua.
	var tv: Tween = create_tween()
	for _k in PASOS_VERTIDO:
		tv.tween_callback(_verter_tanda)
		tv.tween_interval(T_VERTIDO / float(PASOS_VERTIDO))
	Sfx.play(self, "salpicadura")
	var liq: Material = AcueductoMeshy.material_agua()
	# La lengua de agua: de la boca al centro de la pila, se adelgaza y desaparece.
	var lengua := CylinderMesh.new()
	lengua.top_radius = 0.34
	lengua.bottom_radius = 0.5
	lengua.height = 1.0
	var l := _malla_cuba(lengua, liq, self)
	l.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var desde: Vector3 = _hacia() * (Terreno3D.casilla * 0.5 + 0.55) + Vector3(0.0, 0.55, 0.0)
	var hasta: Vector3 = _hacia() * (Terreno3D.casilla * 0.5 + 1.25) + Vector3(0.0, -0.75, 0.0)
	var y: Vector3 = (desde - hasta).normalized()
	var x: Vector3 = y.cross(_hacia()).normalized()
	l.transform = Transform3D(Basis(x, y, x.cross(y).normalized()) * Basis.from_scale(Vector3(1.0, desde.distance_to(hasta), 1.0)), (desde + hasta) * 0.5)
	var ancho: Vector3 = l.scale
	var tl: Tween = create_tween()
	tl.tween_interval(0.45)
	tl.tween_property(l, "scale", Vector3(ancho.x * 0.12, ancho.y, ancho.z * 0.12), 0.5).set_trans(Tween.TRANS_SINE)
	tl.tween_callback(l.queue_free)
	var gotas := CPUParticles3D.new()
	gotas.one_shot = true
	gotas.explosiveness = 0.55
	gotas.amount = 60
	gotas.lifetime = 0.8
	gotas.direction = Vector3(0.0, 1.0, 0.0) + _hacia() * 0.6
	gotas.spread = 48.0
	gotas.initial_velocity_min = 2.0
	gotas.initial_velocity_max = 4.6
	gotas.gravity = Vector3(0.0, -12.0, 0.0)
	var g := SphereMesh.new()
	g.radius = 0.06
	g.height = 0.12
	g.radial_segments = 8
	g.rings = 4
	g.material = liq
	gotas.mesh = g
	gotas.position = hasta + Vector3(0.0, 0.25, 0.0)
	add_child(gotas)
	gotas.emitting = true
	gotas.finished.connect(gotas.queue_free)


func on_spell_hit(runa: RuneData, _direccion: Vector3 = Vector3.ZERO, _hechizo: Hechizo = null) -> void:
	if runa != null:
		romper()


func spell_reacts(runa: RuneData, _direccion: Vector3 = Vector3.ZERO, _hechizo: Hechizo = null) -> bool:
	return runa != null and not rota


func recibir_explosion(_punto: Vector3) -> void:
	romper()


func push(_fuerza: Vector3) -> void:
	romper()


## Un bloqueo alcanzado recibe el agua pero la detiene. No salpica tras muros
## ni a otro piso: el agua sigue el suelo, no un círculo que atraviesa paredes.
static func celdas_del_derrame(desde: Vector2i) -> Array:
	var vistas: Dictionary = {desde: true}
	var cola: Array = [desde]
	var salida: Array = []
	var i: int = 0
	var nivel: int = Terreno3D.altura_en(desde)
	while i < cola.size():
		var c: Vector2i = cola[i]
		i += 1
		if not Terreno3D.en_mapa(c) or Terreno3D.letra_de(c) == "#" or Terreno3D.altura_en(c) != nivel:
			continue
		salida.append(c)
		if c != desde and Terreno3D.bloqueada(c):
			continue
		for d in [Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT]:
			var n: Vector2i = c + d
			if not vistas.has(n) and Vector2(n - desde).length() <= RADIO_CAS:
				vistas[n] = true
				cola.append(n)
	return salida


static func agua_sin_dano() -> Hechizo:
	var h: Hechizo = Hechizo.construir(AGUA, {})
	h.dano = 0.0
	h.dano_periodico = 0.0
	h.fuerza_golpe = 0.0
	h.empuje = 0.0
	return h


func romper() -> void:
	if rota or not is_inside_tree():
		return
	rota = true                              # antes de avisar: una cadena no la vacía dos veces
	Sfx.play(self, "tronco_cruje" if cuba else "tinaja_rompe")          # 6/12 revisión SFX H06: una rotura por tinaja (el guardia de `rota` impide la segunda)
	collision_layer = 0
	Terreno3D.liberar_celda(celda)
	preload("res://enemigos/audicion_sala.gd").emitir(self, "tinaja", global_position, 4.0)
	if _visual != null:
		_visual.hide()
	if cuba:
		_volcar_cuba()
	# La grande lo vuelca todo en la pila: si mojara también sus pies, romperla con fuego dejaría una nube de vapor que para el siguiente hechizo.
	alcanzadas = [celda + vierte] if vierte != Vector2i.ZERO else celdas_del_derrame(celda)
	for c in alcanzadas:
		var punto: Vector3 = Terreno3D.centro_de(c, Terreno3D.y_pies(c))
		Mundo3D.aplicar_accion(AccionElemental.nueva("agua", punto, 0.0, VOLUMEN / maxf(1, alcanzadas.size())))
	preload("res://mundo/quimica_entorno_3d.gd").mojar(get_tree(), alcanzadas, global_position, AGUA, agua_sin_dano(), self)
	if vierte != Vector2i.ZERO and not cuba and Terreno3D.agua_sim != null:
		Terreno3D.agua_sim.anadir(Terreno3D.centro_de(celda + vierte), volumen, 0.7)
		if ResourceLoader.exists("res://arte/piezas/jarron_roto.tscn"):
			var trozos: Node3D = (load("res://arte/piezas/jarron_roto.tscn") as PackedScene).instantiate() as Node3D
			for cuerpo_f in trozos.find_children("*", "CollisionObject3D", true, false):
				(cuerpo_f as CollisionObject3D).collision_layer = 0
			add_child(trozos)
	derramada.emit()


func _exit_tree() -> void:
	if _preparada and not rota:
		Terreno3D.liberar_celda(celda)
