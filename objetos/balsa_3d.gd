class_name Balsa3D
extends Node3D

## BALSA (18/11/2026, puzle «Foso con cofre flotante» del laboratorio de agua). Una plataforma de tablones que descansa en el FONDO del foso y FLOTA cuando el agua de su casilla llega a `calado` u: sube con la
## superficie y entonces DERIVA, de casilla en casilla, por la `ruta` (la casilla de reposo es la de la pieza; la última de la ruta es el MUELLE, junto a la pasarela) a `vel` u/s. Solo avanza hacia una casilla
## si ahí hay agua suficiente (`calado`): si el foso se seca a medias se queda varada y se hunde donde esté; al volver el agua sigue. Al llegar al muelle queda ATRACADA (`atracada` = true, señal `atraca`; sigue
## atracada aunque luego se hunda). El agua la mueve la simulación (AguaSim3D), no un temporizador: sin agua, no hay balsa que se mueva.
##
## NO es el `Flotador3D` (un RigidBody con sondas que necesita colisión en el suelo y deja el rumbo a la corriente: aquí hace falta un recorrido garantizado y que no dependa de la física). Toma de él la idea de
## leer la superficie de la simulación (`superficie_en`) y la profundidad mínima para que cuente como agua que sostiene.
##
## LLEVA UN COFRE (`llevar(nodo)`; en el mapa, `cofre=<id de una pieza cofre>`): el cofre pasa a ser hijo de la balsa, así que se mueve con ella; cada vez que cambia de casilla se mueve también la casilla que
## bloquea. Para que no se abra desde el fondo del foso vacío, el cofre de la pieza lleva `abre_si=<id de la balsa>.atracada`: hasta que la balsa llega al muelle está sellado (el foso vacío se puede bajar y
## trepar, no es una pared: el sello es lo que lo hace inalcanzable). Pieza `balsa` del mapa (escenas/puzle.gd); dueño: Juego.

signal atraca                       ## llegó al muelle
signal a_flote(si: bool)            ## empieza a flotar (true) o se hunde (false)
signal roca_descargada(celda: Vector2i)   ## 15/12 (escora): la roca que llevaba rodó a esa casilla
signal carga_cambia(si: bool)       ## 15/12: le ponen (true) o le quitan (false) la carga de tierra

const CALADO_DEFECTO: float = 0.2   ## u de agua en su casilla para flotar (hundirse: la mitad, para no parpadear)
const VEL_DEFECTO: float = 1.5      ## u/s de deriva
const SUBE_U_S: float = 0.6         ## u/s a los que sube o baja con la superficie
const ALTO_TABLON: float = 0.14
const LADO: float = 1.7
const BALANCEO_U: float = 0.03      ## cuánto cabecea al flotar
const COTA_LLEGADA: float = 0.03    ## u a las que se da por llegada a una casilla

var ruta: Array[Vector2i] = []      ## ruta[0] = reposo; ruta.back() = muelle
var calado: float = CALADO_DEFECTO
var vel: float = VEL_DEFECTO
## 15/12 (pruebas de física): viento, corriente e hielo. Con `arrastre` 0 y sin `sensible_al_hielo` la balsa hace el recorrido de siempre.
var arrastre: float = 0.0           ## cuánto la lleva la corriente del agua (u/s de corriente → u/s de balsa)
var impulso := Vector2.ZERO         ## empuje del viento acumulado; se disipa solo
var velocidad_actual := 0.0         ## u/s reales de este paso (0 si no avanza); solo lectura
var sensible_al_hielo := false      ## el hielo en su casilla o en la siguiente la detiene
var bloqueada_por_hielo := false
## 15/12 (concepto `carga_calado`, tanda fisica_totk): con `admite_carga`, un golpe de TIERRA le pone un bloque encima y cala `calado_carga` más
## (0,20 → 0,28, lo medido en el ensayo de carga); el AGUA lo deshace. Cargada se hunde más: pasa bajo una viga baja y encalla en un vado.
## Los obstáculos (ObstaculoBalsa3D, grupo «obstaculos_balsa») deciden si la dejan entrar en su casilla.
const CALADO_CARGA: float = 0.08
const MARCA: Color = Color(0.78, 0.25, 0.16)      ## la franja de calado: la misma en la balsa y en la viga
var admite_carga: bool = false
var cargada: bool = false
var frenada_por: String = ""       ## "viga" | "vado" | "": qué obstáculo la tiene parada (solo lectura)
var _bloque_carga: Node3D = null
## 15/12 (concepto `carga_escora`, por casillas como pidió Pablo): la balsa lleva una ROCA (`roca=mediana|pequena`). A flote, un golpe de tierra clava un bloque en la
## punta hacia la que viaja el hechizo: la balsa escora hacia ese lado y la roca rueda a la casilla vecina, si es suelo libre. La inclinación es solo animación.
const ESCORA_RAD: float = 0.24      ## 14°: la medida (3°) no se veía
const ESCORA_S: float = 1.1         ## s que dura: baja, aguanta y vuelve
var roca_tam: String = ""           ## "" = no lleva roca
var lleva_roca: bool = false
var mundo_ref: Node = null
var escorando: bool = false
var escoras_fallidas: int = 0       ## veces que escoró sin poder soltar la roca (las pruebas)
var _roca_vis: Node3D = null
var _cuna: Node3D = null
var _escora_dir := Vector2i.ZERO
var _escora_t: float = 0.0
var _escora_suelta: bool = false
var flota: bool = false
var atracada: bool = false
var indice: int = 0                 ## en qué casilla de la ruta está (la última que alcanzó)
var cofre: Node3D = null
var varada: bool = false            ## flota pero la casilla siguiente no tiene agua bastante

var _y_actual: float = 0.0
var _t: float = 0.0
var _celda_cofre: Vector2i = Vector2i(-9999, -9999)


## `p_ruta`: las casillas por las que pasa, la primera es el reposo. Se llama ANTES de colgarla del árbol.
func preparar(p_ruta: Array, p_calado: float = CALADO_DEFECTO, p_vel: float = VEL_DEFECTO) -> void:
	ruta.clear()
	for c in p_ruta:
		ruta.append(c as Vector2i)
	if ruta.is_empty():
		ruta.append(Vector2i.ZERO)
	calado = maxf(p_calado, 0.02)
	vel = maxf(p_vel, 0.1)
	indice = 0
	_y_actual = _y_reposo(ruta[0])
	position = Terreno3D.centro_de(ruta[0], _y_actual)


func _ready() -> void:
	add_to_group("balsa")
	_construir()
	if admite_carga:
		_montar_carga()
	set_physics_process(true)
	if roca_tam != "":
		_montar_roca()


func celda_actual() -> Vector2i:
	return ruta[indice]


## Altura de la balsa tumbada en el fondo de la casilla `c`.
func _y_reposo(c: Vector2i) -> float:
	return Terreno3D.y_pies(c) + 0.03


func _agua() -> AguaSim3D:
	return Terreno3D.agua_sim


func _profundidad(c: Vector2i) -> float:
	var a: AguaSim3D = _agua()
	return a.profundidad_casilla(c) if a != null else 0.0


## Los tablones (dos capas cruzadas) con dos travesaños y unas cuerdas de las que se ve que flota. Primitivas.
func _construir() -> void:
	# 3/12/2026 (Pablo: «Sí, móntalas»): la balsa de tablones y troncos con cuerdas del set de trampas de Meshy (arte/meshy/trampas/);
	# sin el GLB, las primitivas de siempre. Escala uniforme a su lado.
	var trampa: GDScript = load("res://objetos/trampa_mecanica_ruinas.gd")
	var modelo: Node3D = trampa.modelo("balsa")
	if modelo != null:
		modelo.name = "Modelo"
		add_child(modelo)
		Pulsador3D.encajar(modelo, LADO)
		return
	var madera := StandardMaterial3D.new()
	madera.albedo_color = Color(0.5, 0.34, 0.18)
	madera.roughness = 0.9
	var oscura := StandardMaterial3D.new()
	oscura.albedo_color = Color(0.3, 0.2, 0.1)
	oscura.roughness = 0.95
	for i in range(4):
		var t := MeshInstance3D.new()
		t.name = "Tablon%d" % i
		var b := BoxMesh.new()
		b.size = Vector3(LADO, ALTO_TABLON * 0.5, LADO * 0.23)
		t.mesh = b
		t.material_override = madera
		t.position = Vector3(0.0, ALTO_TABLON * 0.25, -LADO * 0.375 + LADO * 0.25 * float(i))
		add_child(t)
	for i in range(2):
		var v := MeshInstance3D.new()
		v.name = "Travesano%d" % i
		var b2 := BoxMesh.new()
		b2.size = Vector3(LADO * 0.14, ALTO_TABLON * 0.5, LADO)
		v.mesh = b2
		v.material_override = oscura
		v.position = Vector3(-LADO * 0.3 + LADO * 0.6 * float(i), ALTO_TABLON * 0.72, 0.0)
		add_child(v)


## El cofre pasa a ir encima de la balsa. `nodo` es el nodo del cofre (CofrePuzle); se queda donde el cofre ya estaba (la casilla de reposo).
func llevar(nodo: Node3D) -> void:
	if nodo == null or not is_instance_valid(nodo):
		return
	cofre = nodo
	if is_inside_tree() and nodo.is_inside_tree():
		nodo.reparent(self, false)
	else:
		if nodo.get_parent() != null:
			nodo.get_parent().remove_child(nodo)
		add_child(nodo)
	nodo.position = Vector3(0.0, ALTO_TABLON * 0.9, 0.0)
	nodo.rotation = Vector3.ZERO
	_celda_cofre = Vector2i(-9999, -9999)
	_mover_bloqueo()


## La casilla bloqueada por el cofre sigue a la balsa (si no, quedaría un obstáculo invisible en el reposo y el muelle libre).
func _mover_bloqueo() -> void:
	if cofre == null or not is_instance_valid(cofre) or not cofre.has_method("_colision"):
		return
	var c: Vector2i = celda_actual()
	if c == _celda_cofre:
		return
	if _celda_cofre != Vector2i(-9999, -9999) or bool(cofre.get("_bloqueada")):
		cofre.call("_colision", false)
	cofre.set("celda", c)
	if not bool(cofre.get("es_oculto")):
		cofre.call("_colision", true)
	_celda_cofre = c


func _montar_roca() -> void:
	lleva_roca = true
	var id: String = RocasEstilizadas.id_de(String(RocasEstilizadas.FORMA_DEFECTO[roca_tam]), "")
	_roca_vis = Pieza3D.crear_visual(id)
	if _roca_vis == null:
		_roca_vis = MeshInstance3D.new()
		var esf := SphereMesh.new()
		esf.radius = 0.4
		esf.height = 0.7
		(_roca_vis as MeshInstance3D).mesh = esf
	_roca_vis.name = "RocaCarga"
	add_child(_roca_vis)
	_roca_vis.position = Vector3(0.0, ALTO_TABLON * 0.9, 0.0)
	# La cuña de tierra que se clava en la punta (solo mientras escora).
	_cuna = Node3D.new()
	_cuna.name = "CunaTierra"
	_cuna.visible = false
	add_child(_cuna)
	var ruta_m: String = "res://arte/meshy/piezas/bloque_tierra_0.glb"
	if ResourceLoader.exists(ruta_m):
		var m: Node3D = (load(ruta_m) as PackedScene).instantiate()
		_cuna.add_child(m)
		Pulsador3D.encajar(m, LADO * 0.3)
	var zona := ZonaEscora.new()
	zona.name = "ZonaEscora"
	zona.balsa = self
	add_child(zona)


## ¿Puede rodar la roca a la casilla `c`? Suelo libre: ni pared, ni agua, ni cauce, ni nada que la ocupe.
func _suelo_para_roca(c: Vector2i) -> bool:
	if not Terreno3D.en_mapa(c) or Terreno3D.bloqueada(c) or Terreno3D.es_agua(c) or Terreno3D.es_canal(c):
		return false
	return not (Terreno3D.letra_de(c) in ["#", " ", ""])


## Escora hacia `dir` (una casilla). true si empieza. Solo a flote y parada (varada o en el muelle): navegando no hay dónde soltarla.
func escorar(dir: Vector2i) -> bool:
	if not lleva_roca or escorando or not flota or dir == Vector2i.ZERO or not (atracada or varada):
		return false
	escorando = true
	_escora_dir = dir
	_escora_t = 0.0
	_escora_suelta = false
	_cuna.visible = true
	_cuna.position = Vector3(dir.x, 0.0, dir.y) * LADO * 0.36 + Vector3(0.0, ALTO_TABLON * 0.9, 0.0)
	Sfx.play(self, "balsa_flota")
	return true


func _avanzar_escora(delta: float) -> float:
	if not escorando:
		return 0.0
	_escora_t += delta
	var k: float = _escora_t / ESCORA_S
	var ang: float = ESCORA_RAD * sin(PI * clampf(k, 0.0, 1.0))
	var d := Vector3(_escora_dir.x, 0.0, _escora_dir.y)
	if not _escora_suelta:
		# La roca resbala por la cubierta hacia el lado bajo; a media escora cae a la casilla vecina, si hay suelo.
		_roca_vis.position = d * LADO * 0.45 * clampf(k * 2.0, 0.0, 1.0) + Vector3(0.0, ALTO_TABLON * 0.9, 0.0)
		if k >= 0.5:
			_escora_suelta = true
			var destino: Vector2i = celda_actual() + _escora_dir
			if _suelo_para_roca(destino):
				_soltar_roca(destino)
			else:
				escoras_fallidas += 1
	elif lleva_roca:
		_roca_vis.position = d * LADO * 0.45 * clampf(2.0 - k * 2.0, 0.0, 1.0) + Vector3(0.0, ALTO_TABLON * 0.9, 0.0)     # no había suelo: vuelve al centro
	if k >= 1.0:
		escorando = false
		_cuna.visible = false
		return 0.0
	return ang


func _soltar_roca(c: Vector2i) -> void:
	lleva_roca = false
	_roca_vis.visible = false
	var roca := BloqueEmpujable3D.new()
	roca.name = String(name) + "_roca"
	roca.preparar(c, "roca", mundo_ref, roca_tam)
	get_parent().add_child(roca)
	Sfx.play(self, "balsa_atraca")
	roca_descargada.emit(c)


class ZonaEscora extends Area3D:
	var balsa: Balsa3D

	func _ready() -> void:
		add_to_group("reactivo3d")
		monitoring = false
		collision_mask = 0
		collision_layer = Lanzador3D.CAPA_REACTIVO
		var forma := CollisionShape3D.new()
		var caja := BoxShape3D.new()
		caja.size = Vector3(Balsa3D.LADO, 1.0, Balsa3D.LADO)
		forma.shape = caja
		forma.position.y = 0.5
		add_child(forma)

	func _eje(direccion: Vector3) -> Vector2i:
		if absf(direccion.x) < 0.01 and absf(direccion.z) < 0.01:
			return Vector2i.ZERO
		return Vector2i(int(signf(direccion.x)), 0) if absf(direccion.x) >= absf(direccion.z) else Vector2i(0, int(signf(direccion.z)))

	func spell_reacts(runa: RuneData, _direccion: Vector3 = Vector3.ZERO, hechizo: Hechizo = null) -> bool:
		return runa != null and balsa.lleva_roca and balsa.flota and Materia.golpea(Materia.de(hechizo if hechizo != null else runa))

	func on_spell_hit(runa: RuneData, direccion: Vector3 = Vector3.ZERO, hechizo: Hechizo = null) -> void:
		if runa != null and Materia.golpea(Materia.de(hechizo if hechizo != null else runa)):
			balsa.escorar(_eje(direccion))


## Lo que cala ahora: su calado más el de la carga.
func calado_efectivo() -> float:
	return calado + (CALADO_CARGA if cargada else 0.0)


func cargar() -> void:
	if cargada:
		return
	cargada = true
	if _bloque_carga != null:
		_bloque_carga.show()
	Sfx.play(self, "balsa_flota")
	carga_cambia.emit(true)


func descargar() -> void:
	if not cargada:
		return
	cargada = false
	if _bloque_carga != null:
		_bloque_carga.hide()
	carga_cambia.emit(false)


## La franja de calado, el bloque de tierra (oculto) y la zona que recibe los hechizos.
func _montar_carga() -> void:
	var rojo := StandardMaterial3D.new()
	rojo.albedo_color = MARCA
	rojo.roughness = 0.8
	for i in range(4):
		var f := MeshInstance3D.new()
		f.name = "MarcaCalado%d" % i
		var b := BoxMesh.new()
		b.size = Vector3(LADO * 1.02, 0.05, 0.04)
		f.mesh = b
		f.material_override = rojo
		f.rotation.y = PI * 0.5 * float(i)
		f.position = Vector3(0.0, 0.05, LADO * 0.51).rotated(Vector3.UP, PI * 0.5 * float(i))
		add_child(f)
	_bloque_carga = Node3D.new()
	_bloque_carga.name = "CargaTierra"
	_bloque_carga.position = Vector3(0.0, ALTO_TABLON * 0.9, 0.0)
	add_child(_bloque_carga)
	var ruta_m: String = "res://arte/meshy/piezas/bloque_tierra_0.glb"
	if ResourceLoader.exists(ruta_m):
		var m: Node3D = (load(ruta_m) as PackedScene).instantiate()
		_bloque_carga.add_child(m)
		var caja: AABB = Pulsador3D.aabb_de(m)
		var k: float = 0.95 / maxf(caja.size.x, 0.001)
		m.scale = Vector3.ONE * k
		m.position = -Vector3(caja.get_center().x, caja.position.y, caja.get_center().z) * k
	else:
		var mi := MeshInstance3D.new()
		var cubo := BoxMesh.new()
		cubo.size = Vector3(0.9, 0.7, 0.9)
		mi.mesh = cubo
		mi.position.y = 0.35
		_bloque_carga.add_child(mi)
	_bloque_carga.visible = cargada
	var zona := ZonaCarga.new()
	zona.name = "ZonaCarga"
	zona.balsa = self
	add_child(zona)


class ZonaCarga extends Area3D:
	var balsa: Balsa3D

	func _ready() -> void:
		add_to_group("reactivo3d")
		monitoring = false
		collision_mask = 0
		collision_layer = Lanzador3D.CAPA_REACTIVO
		var forma := CollisionShape3D.new()
		var caja := BoxShape3D.new()
		caja.size = Vector3(Balsa3D.LADO, 1.0, Balsa3D.LADO)
		forma.shape = caja
		forma.position.y = 0.5
		add_child(forma)

	func _pone(runa: RuneData, hechizo: Hechizo) -> bool:
		return Materia.golpea(Materia.de(hechizo if hechizo != null else runa))

	func _quita(runa: RuneData, hechizo: Hechizo) -> bool:
		var m: Dictionary = Materia.de(hechizo if hechizo != null else runa)
		return Materia.riega(m) or Materia.moja(m)

	func spell_reacts(runa: RuneData, _direccion: Vector3 = Vector3.ZERO, hechizo: Hechizo = null) -> bool:
		if runa == null:
			return false
		return (not balsa.cargada and _pone(runa, hechizo)) or (balsa.cargada and _quita(runa, hechizo))

	func on_spell_hit(runa: RuneData, _direccion: Vector3 = Vector3.ZERO, hechizo: Hechizo = null) -> void:
		if runa == null:
			return
		if _pone(runa, hechizo):
			balsa.cargar()
		elif _quita(runa, hechizo):
			balsa.descargar()


## ¿Qué obstáculo de la casilla `c` no la deja entrar? "" si ninguno.
func _obstaculo_en(c: Vector2i) -> String:
	if not is_inside_tree():
		return ""
	for o in get_tree().get_nodes_in_group("obstaculos_balsa"):
		if o.get("celda") == c and not bool(o.call("deja_pasar", self)):
			return String(o.get("tipo"))
	return ""


## Velocidad en un tramo con rumbo `rumbo`: la de diseño más lo que aportan corriente y viento a favor o en contra, entre la mitad y vez y media.
func velocidad_tramo(rumbo: Vector2, corriente: Vector2) -> float:
	var aporte := (corriente * arrastre + impulso).dot(rumbo.normalized())
	return clampf(vel + aporte, vel * 0.5, vel * 1.5)


## El viento la empuja (solo si navega). Las ráfagas se acumulan hasta `vel`.
func soplar(direccion: Vector3, fuerza: float) -> void:
	if flota and not atracada and not varada and not bloqueada_por_hielo:
		var horizontal := Vector2(direccion.x, direccion.z).limit_length()
		impulso = (impulso + horizontal * vel * fuerza / Lanzador3D.FUERZA_EMPUJE).limit_length(vel)


func _physics_process(delta: float) -> void:
	velocidad_actual = 0.0
	impulso = impulso.move_toward(Vector2.ZERO, vel * delta / 2.0)
	_t += delta
	var c: Vector2i = celda_actual()
	var d: float = _profundidad(c)
	var antes: bool = flota
	if flota:
		flota = d >= calado * 0.5
	else:
		flota = d >= calado
	if flota != antes:
		if flota:
			Sfx.play(self, "balsa_flota")      # 6/12 revisión SFX H05: al ponerse a flote (la histéresis del calado evita repetirlo)
		a_flote.emit(flota)
	# Altura: en el fondo, o sobre la superficie de su casilla.
	var y_obj: float = _y_reposo(c) + ((d - (CALADO_CARGA if cargada else 0.0)) if flota else 0.0)
	_y_actual = move_toward(_y_actual, y_obj, SUBE_U_S * delta)
	var p: Vector3 = Terreno3D.centro_de(c, 0.0)
	var meta_x: float = p.x
	var meta_z: float = p.z
	varada = false
	bloqueada_por_hielo = false
	frenada_por = ""
	if flota and not atracada and indice < ruta.size() - 1:
		var sig: Vector2i = ruta[indice + 1]
		frenada_por = _obstaculo_en(sig)
		bloqueada_por_hielo = sensible_al_hielo and (_agua().hielo_en_casilla(c) > -INF or _agua().hielo_en_casilla(sig) > -INF)
		if bloqueada_por_hielo:
			impulso = Vector2.ZERO
		elif frenada_por != "":
			varada = true
		elif _profundidad(sig) >= calado:
			var q: Vector3 = Terreno3D.centro_de(sig, 0.0)
			var aqui := Vector2(position.x, position.z)
			var destino := Vector2(q.x, q.z)
			var corriente := _agua().corriente_en(global_position) if arrastre > 0.0 else Vector2.ZERO
			velocidad_actual = velocidad_tramo(destino - aqui, corriente)
			var nuevo: Vector2 = aqui.move_toward(destino, velocidad_actual * delta)
			position.x = nuevo.x
			position.z = nuevo.y
			if nuevo.distance_to(Vector2(q.x, q.z)) <= COTA_LLEGADA:
				indice += 1
				_mover_bloqueo()
				if indice >= ruta.size() - 1:
					atracada = true
					Sfx.play(self, "balsa_atraca")      # 6/12 revisión SFX H05: una vez, al llegar al muelle
					atraca.emit()
		else:
			varada = true
	elif not flota or atracada:
		# Parada (hundida o en el muelle): se queda centrada en su casilla.
		var aqui2 := Vector2(position.x, position.z)
		var nuevo2: Vector2 = aqui2.move_toward(Vector2(meta_x, meta_z), vel * delta)
		position.x = nuevo2.x
		position.z = nuevo2.y
	position.y = _y_actual + (BALANCEO_U * sin(_t * 2.2) if flota else 0.0)
	var esc: float = _avanzar_escora(delta)
	rotation.z = ((0.03 * sin(_t * 1.7)) if flota else 0.0) - float(_escora_dir.x) * esc
	rotation.x = ((0.025 * sin(_t * 1.3 + 1.0)) if flota else 0.0) + float(_escora_dir.y) * esc


## Fracción 0..1 del recorrido hecho (las pruebas y el HUD).
func progreso() -> float:
	if ruta.size() <= 1:
		return 1.0
	return float(indice) / float(ruta.size() - 1)
