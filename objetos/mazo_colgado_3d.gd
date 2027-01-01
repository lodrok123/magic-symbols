class_name MazoColgado3D
extends "res://objetos/pieza_reactiva_3d.gd"
## 15/12/2026 · Mazo colgado (concepto `cadena_pendulo` de la tanda `fisica_totk`, aceptado por Pablo con las piezas existentes).
## Un bloque de piedra cuelga de una cadena bajo un pórtico. REACTIVO:
##   · TIERRA (o viento): lo balancea en la dirección del golpe hasta su tope (45°). Al llegar al tope golpea, como un impacto de tierra, lo que
##     haya en la casilla vecina de ese lado. La vuelta, amortiguada, no llega al tope: no golpea hacia quien lo empujó.
##   · FUEGO: quema el amarre. El mazo cae en su casilla y desde entonces PESA (pisa una placa de peso que haya debajo). Ya no hay péndulo.
## El balanceo es un péndulo calculado aquí (determinista a cualquier paso de física), no un cuerpo rígido: el ensayo `fisica_pc2/bisagras`
## midió el tramo único con tope de 45°; esto reproduce esa regla sin dejar la colisión del juego en manos del motor.
signal golpea(lado: Vector2i)
signal caido_ahora

const TIERRA: RuneData = preload("res://nucleo/earth_rune.tres")
const Assets = preload("res://objetos/mecanismos/assets_conjuntos.gd")
const CADENA: String = "res://arte/sh_assets/atrezo/sh_cadena.glb"
const PORTICO: String = "res://arte/lostcave/piezas/lost_beamsupport_a.tscn"
const TOPE: float = PI / 4.0
const W2: float = 9.0               ## (rad/s)²: periodo de unos 2 s
const FRENO: float = 0.9
const IMPULSO: float = 3.6          ## rad/s que da un golpe: llega al tope con margen
const ALTO_PIVOTE: float = 3.0
const LARGO: float = 2.1            ## del pivote al centro del bloque
const LARGO_CADENA: float = 1.2     ## el resto, hasta el bloque, es el mango
const QUEMA_S: float = 0.7

var celda: Vector2i
var arde: bool = true               ## `arde=no`: el amarre es de cadena y el fuego no lo suelta
var angulo: float = 0.0
var vel: float = 0.0
var eje := Vector2i.RIGHT           ## hacia dónde es positivo el ángulo (casillas); lo fija cada golpe
var caido: bool = false
var golpes: int = 0
var peso_valor: int = 2
var _quema: float = -1.0
var _soga: MeshInstance3D = null
var _mat_soga: StandardMaterial3D = null
var _en_tope: bool = false
var _preparado: bool = false
var _brazo: Node3D
var _bloque: Node3D
var _cadena: Node3D


func preparar(c: Vector2i) -> void:
	celda = c
	position = Terreno3D.centro_de(c, Terreno3D.y_pies(c))
	Terreno3D.bloquear_celda(c)
	_preparado = true


func _ready() -> void:
	add_to_group("reactivo3d")
	monitoring = false
	collision_mask = 0
	collision_layer = Lanzador3D.CAPA_REACTIVO
	var forma := CollisionShape3D.new()
	var caja := BoxShape3D.new()
	caja.size = Vector3(0.9, 1.3, 0.9)
	forma.shape = caja
	forma.position.y = 0.95
	add_child(forma)
	_montar_visual()


func _montar_visual() -> void:
	if ResourceLoader.exists(PORTICO):
		var p: Node3D = (load(PORTICO) as PackedScene).instantiate()
		add_child(p)
		var cp: AABB = Pulsador3D.aabb_de(p)
		var k: float = (ALTO_PIVOTE + 0.25) / maxf(cp.size.y, 0.001)      # escala uniforme: el travesaño queda a la altura del pivote
		p.scale = Vector3.ONE * k
		p.position = -Vector3(cp.get_center().x, cp.position.y, cp.get_center().z) * k
	_brazo = Node3D.new()
	_brazo.position.y = ALTO_PIVOTE
	add_child(_brazo)
	_cadena = Node3D.new()
	_brazo.add_child(_cadena)
	if arde:
		# 15/12 (Pablo: «está bien si es la cuerda lo que se quema»): lo que arde es una SOGA; la cadena queda para `arde=no`.
		_soga = MeshInstance3D.new()
		var cil := CylinderMesh.new()
		cil.top_radius = 0.04
		cil.bottom_radius = 0.04
		cil.height = LARGO_CADENA
		cil.radial_segments = 8
		_soga.mesh = cil
		_mat_soga = StandardMaterial3D.new()
		_mat_soga.albedo_color = Color(0.62, 0.47, 0.28)
		_mat_soga.roughness = 0.95
		_soga.material_override = _mat_soga
		_soga.position.y = -LARGO_CADENA * 0.5
		_cadena.add_child(_soga)
		for i in range(3):        # tres nudos, para que se lea cuerda y no barra
			var nudo := MeshInstance3D.new()
			var esf := SphereMesh.new()
			esf.radius = 0.065
			esf.height = 0.11
			nudo.mesh = esf
			nudo.material_override = _mat_soga
			nudo.position.y = -LARGO_CADENA * (0.08 + 0.42 * float(i))
			_cadena.add_child(nudo)
	elif ResourceLoader.exists(CADENA):
		var muestra: Node3D = (load(CADENA) as PackedScene).instantiate()
		var cc: AABB = Pulsador3D.aabb_de(muestra)
		muestra.free()
		var tramo: float = maxf(cc.size.y, 0.1)
		var n: int = maxi(1, roundi(LARGO_CADENA / tramo))
		for i in range(n):
			var e: Node3D = (load(CADENA) as PackedScene).instantiate()
			e.position = Vector3(-cc.get_center().x, -cc.position.y - cc.size.y - tramo * i, -cc.get_center().z)
			_cadena.add_child(e)
	_bloque = Node3D.new()
	_bloque.position.y = -LARGO
	_brazo.add_child(_bloque)
	# El mazo de las trampas: mango con horquilla (boca abajo, la horquilla abraza el bloque) y bloque de prensa.
	var mango: Node3D = Assets.pieza(_bloque, "mango_horquilla", LARGO - LARGO_CADENA, 1)
	if mango != null:
		mango.rotation.x = PI
		mango.position.y = LARGO - LARGO_CADENA
	var b: Node3D = Assets.pieza(_bloque, "bloque_prensa", 1.0, 0)
	if b != null:
		b.position.y = -0.3
	else:
		var m := MeshInstance3D.new()
		var cubo := BoxMesh.new()
		cubo.size = Vector3(0.8, 0.7, 0.7)
		m.mesh = cubo
		_bloque.add_child(m)


func _es_empuje(runa: RuneData, hechizo: Hechizo) -> bool:
	var m: Dictionary = Materia.de(hechizo if hechizo != null else runa)
	return Materia.golpea(m) or Materia.sopla(m)


func _es_fuego(runa: RuneData, hechizo: Hechizo) -> bool:
	return Materia.calienta(Materia.de(hechizo if hechizo != null else runa))


func spell_reacts(runa: RuneData, _direccion: Vector3 = Vector3.ZERO, hechizo: Hechizo = null) -> bool:
	if caido or runa == null:
		return false
	return _es_empuje(runa, hechizo) or (arde and _quema < 0.0 and _es_fuego(runa, hechizo))


func on_spell_hit(runa: RuneData, direccion: Vector3 = Vector3.ZERO, hechizo: Hechizo = null) -> void:
	if caido or runa == null:
		return
	if _es_empuje(runa, hechizo):
		empujar(direccion)
	elif arde and _quema < 0.0 and _es_fuego(runa, hechizo):
		_quema = QUEMA_S
		Sfx.play(self, "fuego_impacto")
		if _mat_soga != null:        # la soga se pone al rojo mientras se quema
			_mat_soga.albedo_color = Color(1.0, 0.5, 0.15)
			_mat_soga.emission_enabled = true
			_mat_soga.emission = Color(1.0, 0.45, 0.1)
			_mat_soga.emission_energy_multiplier = 2.5
			var luz := OmniLight3D.new()
			luz.light_color = Color(1.0, 0.55, 0.2)
			luz.omni_range = 2.5
			luz.position.y = -LARGO_CADENA * 0.5
			_cadena.add_child(luz)


func push(fuerza: Vector3) -> void:
	empujar(fuerza)


## Lo balancea hacia `direccion` (se queda con el eje dominante: el mazo se mueve entre casillas, no en diagonal).
func empujar(direccion: Vector3) -> void:
	if caido:
		return
	var lado := Vector2i(int(signf(direccion.x)), 0) if absf(direccion.x) >= absf(direccion.z) else Vector2i(0, int(signf(direccion.z)))
	if lado == Vector2i.ZERO:
		return
	if lado == -eje:
		vel = -IMPULSO                 # mismo plano, sentido contrario
	else:
		if lado != eje:
			angulo = 0.0               # cambia de plano: parte de la vertical
		eje = lado
		vel = IMPULSO
	_en_tope = false


func soltar() -> void:
	if caido:
		return
	caido = true
	angulo = 0.0
	vel = 0.0
	_quema = -1.0
	_cadena.hide()
	_aplicar()
	add_to_group("peso")
	var t := create_tween()
	t.tween_property(_bloque, "position:y", -ALTO_PIVOTE + 0.3, 0.28).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	Sfx.play(self, "tinaja_rompe")
	caido_ahora.emit()


func _physics_process(delta: float) -> void:
	if caido:
		return
	if _quema >= 0.0:
		_quema -= delta
		if _quema < 0.0:
			soltar()
			return
	if is_zero_approx(vel) and is_zero_approx(angulo):
		return
	# Subpasos fijos: el mismo recorrido a 30, 60 o 120 pasos por segundo.
	var resto: float = delta
	while resto > 0.0:
		var dt: float = minf(resto, 1.0 / 240.0)
		resto -= dt
		vel += (-W2 * sin(angulo) - FRENO * vel) * dt
		angulo += vel * dt
		if absf(angulo) >= TOPE:
			angulo = TOPE * signf(angulo)
			if not _en_tope:
				_en_tope = true
				_golpear(eje * int(signf(angulo)))
			vel = -vel * 0.25
		elif absf(angulo) < TOPE * 0.8:
			_en_tope = false
	if absf(angulo) < 0.03 and absf(vel) < 0.08:
		angulo = 0.0
		vel = 0.0
	_aplicar()


func _aplicar() -> void:
	# El ángulo positivo lleva el bloque hacia `eje` (x o z del mundo).
	_brazo.rotation = Vector3(-angulo * eje.y, 0.0, angulo * eje.x)


## Impacto de tierra en la casilla vecina del lado `lado`.
func _golpear(lado: Vector2i) -> void:
	golpes += 1
	var destino: Vector2i = celda + lado
	var dir := Vector3(lado.x, 0.0, lado.y)
	var vistos: Dictionary = {}
	if is_inside_tree():
		for grupo in ["reactivo3d", "tinajas_fragiles", "barriles_polvora", "explosionable", "combate3d"]:
			for n in get_tree().get_nodes_in_group(grupo):
				if not (n is Node3D) or n == self or vistos.has(n) or not n.has_method("on_spell_hit"):
					continue
				vistos[n] = true
				if Terreno3D.celda_de((n as Node3D).global_position) == destino:
					n.on_spell_hit(TIERRA, dir)
		Sfx.play(self, "tinaja_rompe")
	golpea.emit(lado)


func _exit_tree() -> void:
	if _preparado:
		Terreno3D.liberar_celda(celda)
