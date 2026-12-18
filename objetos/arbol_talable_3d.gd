class_name ArbolTalable3D
extends Reactivo3D

## RF09 del plan de reactividad (14/12/2026, docs/PLAN_REACTIVIDAD_2026-12-14.md): un ÁRBOL SECUNDARIO que la tierra derriba.
## Enseñanza del estudio de TOTK: el árbol pasa a ser DOS objetos, tocón y tronco, y cada uno sigue su vida.
##   · Es un árbol de siempre (`Reactivo3D` de tipo `arbol`: se sacude con el golpe F) con la clave `talable=si` de la pieza `arbol`.
##   · Cada golpe de tierra (algo sólido y pesado: `Materia.golpea`) lo hace temblar; al tercero CAE hacia donde iba el golpe.
##   · Queda el TOCÓN en su casilla (sigue bloqueando: no abre ni cierra ningún paso) y un TRONCO suelto en la casilla de caída: un `Reactivo3D`
##     de tipo `tronco` como los del mapa (arde, propaga y deja carbón; bloquea su casilla hasta que se quema).
##   · DESTINO BLOQUEADO: si no hay ninguna casilla libre donde caer, el árbol no se tala (tiembla y avisa). No se pierde ni se inventa nada.
##   · PERSISTENCIA por banderas, como la colmena: `<nivel>.arbol.<id>` = "x,y" (la casilla del tronco). El tronco lleva `flag_consumido`
##     `<esa bandera>.tronco`: quemado, no vuelve. Al recargar se monta el tocón y, si no se quemó, el tronco donde cayó; sin repetir la caída ni el sonido.
## Es opcional y por árbol: los árboles de borde y los que hacen de pared no la llevan.
## 15/12/2026 (idea «el tocón rebrota con agua», aceptada por Pablo): regar el TOCÓN (agua: `Materia.riega`) cuando el tronco ya no está (se quemó) lo hace
## rebrotar a los `rebrota_s` s: vuelve el árbol entero y se puede talar otra vez. Reloj largo para que no sea madera sin fin. Regado y recargado, ya ha
## rebrotado. `rebrota=0` en el mapa lo quita.

signal talado(celda_tronco: Vector2i)

const GOLPES_TALA: int = 3
const FLAG_TROZO: String = "arbol"
const FEEDBACK = preload("res://presentacion/feedback_objeto_3d.gd")

var nivel: String = ""
var golpes: int = 0
var esta_talado: bool = false
var celda_tronco: Vector2i = Vector2i(-1, -1)
var tronco: Reactivo3D = null                ## el tronco caído (null si no hay o ya se quemó)
var talas: int = 0                           ## veces que ha caído de verdad en esta sesión (las pruebas: 0 tras recargar)
const ALCANCE_RUIDO_CAIDA: float = 12.0      ## u a las que se oye caer el árbol (unas cinco casillas)
var ruidos: int = 0                          ## ruidos de caída dados (las pruebas: uno por tala, ninguno al recargar)
var oyeron: int = 0                          ## enemigos que oyeron la última caída
var sin_sitio: int = 0                     ## veces que no pudo caer por no haber casilla libre (las pruebas)
var modelos: Callable = Callable()           ## func(id: String) -> Node3D: el modelo de una pieza del mundo ("tocon", "tronco"); sin él, primitivas
var fabrica_tronco: Callable = Callable()    ## func(celda, pos, modelo) -> Reactivo3D: el tronco como los hace el mundo (registro, hierba, liberar al consumirse)
var _tocon: Node3D = null
## 15/12 (idea «tronco que flota», aceptada por Pablo): si el golpe que lo tala va hacia una casilla de AGUA, el tronco cae en ella, FLOTA y hace de paso
## (la casilla pasa a puente, letra `b`, como el tronco del estanque). Solo hacia donde iba el golpe: nunca cae al agua de rebote. Flotando no arde
## (no es un Reactivo3D) y por eso su tocón no rebrota. `al_flotar` = cómo tiende el paso el mundo (`_al_tender_losa`); sin él, solo cambia la letra.
const HUNDIDO: float = 0.22                  ## u por debajo de la orilla a las que queda el eje del tronco
var flota: bool = false                      ## el tronco está flotando en el agua
var pasos_tendidos: int = 0                  ## pasos abiertos sobre el agua en esta sesión (las pruebas)
var al_flotar: Callable = Callable()
var _flotante: Node3D = null
const REBROTA_S: float = 90.0
var rebrota_s: float = REBROTA_S             ## s del riego al árbol nuevo (0 = el tocón no rebrota)
var regado: bool = false                     ## el tocón está regado y creciendo
var rebrotes: int = 0                        ## veces que ha rebrotado en esta sesión (las pruebas)
var _brote: Node3D = null
var _reloj_rebrote: Timer = null
var _q_visual: Quaternion = Quaternion.IDENTITY
var _era_sacudible: bool = false


func flag() -> String:
	return "%s.%s.%s" % [Rompible3D._limpio(nivel), FLAG_TROZO, Rompible3D._limpio(String(name))]


func _ready() -> void:
	super._ready()
	if nivel != "" and Flags.i().tiene(flag()):
		var v: PackedStringArray = String(Flags.i().valor(flag(), "")).split(",")
		if v.size() == 3 and v[2] == "regado":
			# Regado antes de salir: al volver ya es un árbol otra vez (sin animación ni sonido).
			Flags.i().quitar(flag())
			Flags.i().quitar(flag() + ".tronco")
			return
		var c: Vector2i = Vector2i(int(v[0]), int(v[1])) if v.size() >= 2 else Vector2i(-1, -1)
		_dejar_talado(c, Vector3.ZERO, false)


func spell_reacts(rune_data: RuneData, direccion: Vector3 = Vector3.ZERO, hechizo: Hechizo = null) -> bool:
	if esta_talado:
		return rune_data != null and puede_regarse() and Materia.riega(Materia.de(hechizo if hechizo != null else rune_data))
	if rune_data != null and Materia.golpea(Materia.de(hechizo if hechizo != null else rune_data)):
		return true
	return super.spell_reacts(rune_data, direccion, hechizo)


func on_spell_hit(rune_data: RuneData, direccion: Vector3 = Vector3.ZERO, hechizo: Hechizo = null) -> void:
	if esta_talado:
		if spell_reacts(rune_data, direccion, hechizo):
			regar_tocon()
		return
	if rune_data != null and Materia.golpea(Materia.de(hechizo if hechizo != null else rune_data)):
		golpear_tala(direccion)
		return
	super.on_spell_hit(rune_data, direccion, hechizo)


func sacudir(ahora: float = -1.0) -> Array:
	return [] if esta_talado else super.sacudir(ahora)


## Un golpe de tala. Devuelve true si con este golpe ha caído.
func golpear_tala(direccion: Vector3 = Vector3.ZERO) -> bool:
	if esta_talado:
		return false
	golpes = mini(golpes + 1, GOLPES_TALA)
	if visual != null and is_inside_tree():
		FEEDBACK.sacudir(visual, 0.04 + 0.03 * float(golpes))
	if golpes < GOLPES_TALA:
		return false
	var c: Vector2i = casilla_de_caida(direccion)
	if c == celda:
		# Destino bloqueado: no cae. Se queda a un golpe de caer y lo dice.
		golpes = GOLPES_TALA - 1
		sin_sitio += 1
		var lanz: Node = get_tree().get_first_node_in_group("spellcaster") if is_inside_tree() else null
		if lanz != null and lanz.has_method("avisar"):
			lanz.call("avisar", "No hay sitio para que caiga")
		return false
	talas += 1
	if nivel != "":
		Flags.i().poner(flag(), "%d,%d" % [c.x, c.y])
	_dejar_talado(c, direccion, true)
	# R7 (rumor y búsqueda): la caída es un RUIDO del mundo (`Combate3D.ruido`), no un sonido: los enemigos sin objetivo van a mirar aunque el juego esté en silencio.
	ruidos += 1
	if is_inside_tree():
		oyeron = Combate3D.ruido(get_tree(), Terreno3D.centro_de(c, Terreno3D.y_pies(c)), ALCANCE_RUIDO_CAIDA)
	talado.emit(c)
	return true


## Dónde cae el tronco: la casilla vecina hacia donde iba el golpe; si está ocupada, la primera vecina libre; si no hay ninguna, la suya (= no cae).
func casilla_de_caida(direccion: Vector3 = Vector3.ZERO) -> Vector2i:
	var orden: Array = []
	if absf(direccion.x) > 0.01 or absf(direccion.z) > 0.01:
		orden.append(Vector2i(signi(roundi(direccion.x)), 0) if absf(direccion.x) >= absf(direccion.z) else Vector2i(0, signi(roundi(direccion.z))))
	for d in [Vector2i(0, 1), Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, -1)]:
		if not orden.has(d):
			orden.append(d)
	if not orden.is_empty() and absf(direccion.x) + absf(direccion.z) > 0.01:
		var c_agua: Vector2i = celda + (orden[0] as Vector2i)
		if Terreno3D.en_mapa(c_agua) and Terreno3D.es_agua(c_agua):
			return c_agua              # al agua: flota y hace de paso
	var j: Node3D = Botin.jugador_de(self)
	var c_jug: Vector2i = Terreno3D.celda_de(j.global_position) if j != null else Vector2i(-9999, -9999)
	for d in orden:
		var c: Vector2i = celda + d
		if d != Vector2i.ZERO and c != c_jug and Terreno3D.en_mapa(c) and not Terreno3D.bloqueada(c) and not Terreno3D.es_agua(c) and not Terreno3D.es_vacio(c):
			return c
	return celda


func _modelo(id: String) -> Node3D:
	return modelos.call(id) as Node3D if modelos.is_valid() else null


## Deja el árbol talado: tocón aquí y, si no se quemó ya, el tronco en `c`. `con_efecto` false = al recargar (sin caída, polvo ni sonido).
func _dejar_talado(c: Vector2i, direccion: Vector3, con_efecto: bool) -> void:
	esta_talado = true
	celda_tronco = c
	if visual != null:
		_q_visual = visual.quaternion
	_era_sacudible = is_in_group(GRUPO_SACUDIBLE)
	if is_in_group(GRUPO_SACUDIBLE):
		remove_from_group(GRUPO_SACUDIBLE)
	_tocon = _modelo("tocon")
	if _tocon == null:
		_tocon = _primitiva(Vector3(0.7, 0.45, 0.7), Color(0.42, 0.3, 0.18))
		_tocon.position.y = 0.22
	add_child(_tocon)
	if visual != null:
		if con_efecto and is_inside_tree():
			# El árbol se inclina hacia donde cae y desaparece al tocar el suelo; el tronco ya está esperando debajo.
			var eje: Vector3 = Vector3(direccion.z, 0.0, -direccion.x).normalized() if Vector2(direccion.x, direccion.z).length() > 0.01 else Vector3.RIGHT
			var tw := create_tween()
			var q0: Quaternion = visual.quaternion
			tw.tween_method(func(k: float) -> void:
				if is_instance_valid(visual):
					visual.quaternion = Quaternion(eje, k * PI * 0.5) * q0, 0.0, 1.0, 0.55).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
			tw.tween_callback(func() -> void:
				if is_instance_valid(visual):
					visual.visible = false
				if tronco != null and is_instance_valid(tronco):
					tronco.visible = true           # el tronco aparece cuando el árbol toca el suelo, no antes
				var padre: Node3D = get_parent() as Node3D
				if padre != null and Terreno3D.en_mapa(c) and not flota:
					VfxPuzle3D.polvo(padre, Terreno3D.centro_de(c, Terreno3D.y_pies(c)) + Vector3(0.0, 0.1, 0.0), 1.2)
				Sfx3D.play(self, "derrumbe", -6.0, 1.2))
		else:
			visual.visible = false
	if c == Vector2i(-1, -1) or not Terreno3D.en_mapa(c):
		return
	var f_tronco: String = flag() + ".tronco" if nivel != "" else ""
	if f_tronco != "" and Flags.i().tiene(f_tronco):
		return                                  # ya se quemó: solo queda el tocón
	var pos: Vector3 = Terreno3D.centro_de(c, Terreno3D.y_pies(c))
	var modelo: Node3D = _modelo("tronco")
	if modelo == null:
		modelo = _primitiva(Vector3(1.7, 0.45, 0.45), Color(0.45, 0.32, 0.2))
		modelo.position.y = 0.22
	if Terreno3D.es_agua(c):
		# Cae al agua: flota a ras de la orilla y la casilla pasa a ser paso.
		flota = true
		_flotante = Node3D.new()
		_flotante.name = String(name) + "_tronco_flotante"
		_flotante.add_child(modelo)
		var d_f: Vector2i = c - celda
		_flotante.rotation.y = PI * 0.5 if d_f.x == 0 else 0.0
		_flotante.position = Terreno3D.centro_de(c, Terreno3D.y_pies(celda) - HUNDIDO)
		if con_efecto and visual != null and is_inside_tree():
			_flotante.visible = false
		var padre_f: Node = get_parent()
		if padre_f != null:
			if con_efecto:
				padre_f.add_child(_flotante)
			else:
				padre_f.add_child.call_deferred(_flotante)
		if al_flotar.is_valid():
			al_flotar.call(c)
		else:
			Terreno3D.poner_letra(c, "b")
		if con_efecto:
			pasos_tendidos += 1
			if is_inside_tree():
				var base_y: float = _flotante.position.y
				var tw_f := create_tween()
				tw_f.tween_interval(0.55)
				tw_f.tween_callback(func() -> void:
					if is_instance_valid(_flotante):
						_flotante.visible = true
						_flotante.position.y = base_y - 0.25
					Sfx.play(self, "agua"))
				tw_f.tween_property(_flotante, "position:y", base_y, 0.6).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		return
	if fabrica_tronco.is_valid():
		tronco = fabrica_tronco.call(c, pos, modelo) as Reactivo3D
	else:
		tronco = Reactivo3D.new()
		tronco.add_child(modelo)
		tronco.preparar("tronco", c, "", fx, modelo)
		tronco.position = pos
	tronco.name = String(name) + "_tronco"
	tronco.flag_consumido = f_tronco
	# Tumbado a lo largo de la caída: el modelo es alargado en X.
	var d: Vector2i = c - celda
	tronco.rotation.y = PI * 0.5 if d.x == 0 else 0.0
	Terreno3D.bloquear_celda(c)
	tronco.consumido.connect(func(cc: Vector2i) -> void:
		Terreno3D.liberar_celda(cc)
		tronco = null)
	if con_efecto and visual != null and is_inside_tree():
		tronco.visible = false                  # lo enseña el final de la caída (ver arriba); bloquea y cuenta desde ya
	var padre2: Node = get_parent()
	if padre2 != null:
		if con_efecto:
			padre2.add_child(tronco)
		else:
			padre2.add_child.call_deferred(tronco)      # al recargar se llega desde `_ready`: el padre aún está montando a sus hijos


## ¿Se puede regar ahora el tocón? Talado, con rebrote, sin regar todavía y con el tronco ya fuera del mundo (quemado).
func puede_regarse() -> bool:
	return esta_talado and rebrota_s > 0.0 and not regado and not flota and (tronco == null or not is_instance_valid(tronco))


## Riega el tocón: sale un brote y a los `rebrota_s` s vuelve el árbol. Devuelve si lo ha regado.
func regar_tocon() -> bool:
	if not puede_regarse():
		return false
	regado = true
	if nivel != "":
		Flags.i().poner(flag(), "%d,%d,regado" % [celda_tronco.x, celda_tronco.y])
	_brote = _primitiva(Vector3(0.12, 0.34, 0.12), Color(0.36, 0.62, 0.24))
	_brote.position = Vector3(0.0, 0.6, 0.0)
	add_child(_brote)
	if is_inside_tree():
		Sfx.play(self, "agua")
		_reloj_rebrote = Timer.new()
		_reloj_rebrote.one_shot = true
		_reloj_rebrote.wait_time = rebrota_s
		_reloj_rebrote.timeout.connect(rebrotar)
		add_child(_reloj_rebrote)
		_reloj_rebrote.start()
	return true


## El árbol vuelve: fuera el tocón y el brote, el árbol entero otra vez, sin golpes, y las banderas de la tala borradas (una tala nueva da un tronco nuevo).
func rebrotar() -> void:
	if not esta_talado:
		return
	esta_talado = false
	regado = false
	golpes = 0
	celda_tronco = Vector2i(-1, -1)
	rebrotes += 1
	for n in [_tocon, _brote, _reloj_rebrote]:
		if n != null and is_instance_valid(n):
			n.queue_free()
	_tocon = null
	_brote = null
	_reloj_rebrote = null
	if nivel != "":
		Flags.i().quitar(flag())
		Flags.i().quitar(flag() + ".tronco")
	if _era_sacudible:
		add_to_group(GRUPO_SACUDIBLE)
	if visual != null and is_instance_valid(visual):
		visual.quaternion = _q_visual
		visual.visible = true
		if is_inside_tree():
			var e0: Vector3 = visual.scale
			visual.scale = e0 * 0.25                 # crece por igual en los tres ejes (sin deformar)
			create_tween().tween_property(visual, "scale", e0, 0.9).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	rebrotado.emit(celda)


func _primitiva(tam: Vector3, color: Color) -> Node3D:
	var m := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = tam
	m.mesh = b
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	m.material_override = mat
	return m
