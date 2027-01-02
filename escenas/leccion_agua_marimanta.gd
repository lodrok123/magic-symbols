extends Node3D
## 01/01/2027 (MS-1145) · LA LECCIÓN DE AGUA DE MARIMANTA: las tres paradas exteriores de Monte Sumicio (láminas `apagar`, `llenar` y `partir` de
## docs/conceptos/leccion_agua_marimanta/). Solo existe con `LeccionAgua.activa`; lo cuelga `monte_sumicio_visita.gd` del mundo.
##   · Las tres piezas están desde el principio y se resuelven en cualquier orden, con o sin Marimanta delante: el flag de cada paso lo pone la pieza.
##   · Marimanta sale de la torre con Mid (con el agua ganada), anda de parada en parada por el suelo de verdad (rejilla propia sobre las colisiones, no la de casillas),
##     espera si Mid se queda atrás y comenta lo hecho al llegar. No tiene cuerpo: nunca corta el paso.
## Sin `class_name`: se usa por ruta.

const LeccionAgua = preload("res://nucleo/leccion_agua.gd")
const Abrevadero = preload("res://objetos/abrevadero_3d.gd")
const Maqueta = preload("res://escenas/monte_sumicio_maqueta.gd")
const Corrales = preload("res://escenas/monte_sumicio_corrales.gd")
const FIGURA := preload("res://arte/piezas/sumicio/sumiciu.tscn")
const ROCAS := ["res://arte/meshy/piezas/roca_est_0.glb", "res://arte/meshy/piezas/roca_est_3.glb", "res://arte/meshy/piezas/roca_est_1.glb", "res://arte/meshy/piezas/roca_est_2.glb"]
const TINTE_ROCA := Color(0.66, 0.80, 0.88)       ## el de las peñas de la escalinata del pueblo

const TALLA_LUMBRE := 0.56
const ANCHO_DIANA := 1.1          ## ancho de la caja de acierto de cada lumbre (van a 1,7 u una de otra)
const LUMBRES := [Vector3(25.1, 0.0, 15.0), Vector3(26.9, 0.0, 15.0), Vector3(28.9, 0.0, 15.0)]      ## una por casilla: una flecha parada en una casilla toca todo lo que hay en ella. La primera no puede tocar el centro de la suya: es la de delante de la puerta de la torre y quedaría cerrada
const ZONA_LUMBRES := Rect2(24.3, 13.9, 5.6, 3.0)     ## se apartan las matas de flores, solo en la lección
const ABREVADERO := Vector3(42.1, 0.0, 40.4)          ## en mitad del lado sur de la cerca del corral grande
const BEBEDEROS := {"JabaliManso": Vector3(42.65, 0.0, 39.45), "Cerdo": Vector3(41.45, 0.0, 39.45)}
const X_LINEA := 35.65                                ## la línea de rocas: la columna 15 de casillas
const LINEA := [Vector2(48.0, 52.9), Vector2(55.2, 72.0)]     ## (z desde, z hasta) de sus dos tramos; entre los dos, la peña
const CALOR_PENA := 8.0

const PARADAS := {
	"montesumicio.leccion.apagar": Vector3(23.1, 0.0, 15.9),
	"montesumicio.leccion.llenar": Vector3(40.2, 0.0, 41.8),
	"montesumicio.leccion.partir": Vector3(33.2, 0.0, 52.7),
}
const PUERTA := Vector3(23.1, 0.0, 15.6)
const VEL := 1.6                  ## u/s: el andar de Mid
const VEL_CLIP := 0.8             ## u/s a los que el clip Walking no patina
const ESPERA_A_MID := 6.0
const OIDO := 9.0                 ## a menos de esto Mid la oye
const REJILLA := Rect2(12.0, 12.0, 34.0, 46.0)
const PASO := 0.5
const RADIO := 0.3

const FRASE_APAGAR := "Marimanta · Tres lumbres y un solo tintero. Apágalas."
const FRASE_DE_UNA := "Marimanta · Las tres de una vez. Así se ahorra tinta."
const FRASE_DE_VARIAS := "Marimanta · Bien. La forma decide cuántas alcanzas."
const FRASE_LLENAR := "Marimanta · Llevan desde ayer sin agua."
const FRASE_LLENO := "Marimanta · El agua no se va: se queda donde cae. Cuenta la cantidad, no la puntería."
const FRASE_PARTIR := "Marimanta · Con lo que ya sabías y con lo que has aprendido hoy."
const FRASE_PARTIDA := "Marimanta · El fuego solo la calienta y el agua sola la moja. Juntos la parten. La Historia se aprende donde ocurrió: ve a Gondemunde."

var visita: Node
var mundo: Node3D
var mid: Jugador3D
var lumbres: Array = []
var abrevadero: Node3D
var pena: MuroAgrietado3D
var linea: Node3D
var marimanta: Node3D             ## la figura exterior (null hasta que sale)
var estado := ""                  ## "" dentro · "ir" · "parada" · "charla" · "volver" · "fin"
var destino := ""                 ## el paso al que va
var comentados := {}
var camino: PackedVector3Array    ## lo que le queda por andar (las pruebas)

var _despacho: Node3D
var _encargo: Array = []         ## las frases del encargo de la visita (se usa su final tal cual)
var _golpes_lumbre := {}          ## lumbre → número de lanzamiento que la apagó
var _lanzamientos := 0
var _lanzador: Node
var _dicho := ""
var _t_dicho := 0.0
var _t_habla := 0.0
var _frase := 0
var _frases: Array = []
var _introducido := {}
var _rejilla := {}                ## Vector2i → altura del pie (solo los nodos libres)
var _andando := false


func montar(p_visita: Node, p_mundo: Node3D, p_mid: Jugador3D, p_despacho: Node3D, p_encargo: Array) -> void:
	_encargo = p_encargo
	visita = p_visita
	mundo = p_mundo
	mid = p_mid
	_despacho = p_despacho
	allanar_para_la_magia()
	_montar_linea()
	_montar_lumbres()
	_montar_abrevadero()
	_montar_pena()
	if LeccionAgua.hecho(LeccionAgua.PARTIR):
		estado = "fin"
	for paso in LeccionAgua.PASOS:
		if LeccionAgua.hecho(paso):
			comentados[paso] = true
	_apartar_matas()


## El desnivel de Monte Sumicio está hecho de casillas altas, y para un hechizo que vuela una casilla alta es una pared: en el pueblo las flechas y los haces morían al nacer.
## Se apunta esa altura como TERRAZA del terreno (lo mismo que hacen las cuestas, `cuestas_3d.gd`): la magia la sigue y solo la para un escalón de verdad, lo bloqueado o un bloque levantado.
## Estática porque la economía de prueba la necesita también con la lección apagada (escenas/economia_sumicio.gd).
static func allanar_para_la_magia() -> void:
	var suelos := {}
	for c in Terreno3D.alturas:
		suelos[c] = int(Terreno3D.alturas[c])
	Terreno3D.terrazas_suelo = suelos


func _guardar() -> void:
	Partida.autoguardar(get_tree(), "monte_sumicio_leccion")


static func _suelo(p: Vector3) -> float:
	return Terreno3D.y_pies(Terreno3D.celda_de(p)) + Terreno3D.realce_en(p)


static func _en_suelo(p: Vector3) -> Vector3:
	return Vector3(p.x, _suelo(p), p.z)


# --- 1 · APAGAR -----------------------------------------------------------------------------------------------------------------------------

func _montar_lumbres() -> void:
	var apagadas := LeccionAgua.hecho(LeccionAgua.APAGAR)
	for i in LUMBRES.size():
		var visual := _visual_brasero()
		visual.scale *= TALLA_LUMBRE          # escala uniforme: de lumbre, no de brasero de torre
		var r := Reactivo3D.new()
		r.name = "Lumbre%d" % i
		r.add_child(visual)
		var p := _en_suelo(LUMBRES[i])
		r.preparar("brasero", Terreno3D.celda_de(p), "", mundo.get("_fx") as Vfx3D, visual)
		r.position = p
		r.llama.connect(_encoger_llama.bind(r))  # antes de entrar al árbol: la primera llama nace al entrar
		r.start_lit = not apagadas
		r.solo_mecha = apagadas
		add_child(r)
		r.set_process_unhandled_input(false)      # no es una hoguera: la E no es suya
		_estrechar(r)
		r.llama.connect(_llama.bind(r))
		var cuerpo := StaticBody3D.new()          # se ve maciza: choca (y no quema al pasar)
		cuerpo.collision_layer = Terreno3D.CAPA_SOLIDO
		cuerpo.collision_mask = 0
		var cs := CollisionShape3D.new()
		var forma := CylinderShape3D.new()
		forma.radius = 0.28
		forma.height = 1.2
		cs.shape = forma
		cs.position.y = 0.6
		cuerpo.add_child(cs)
		r.add_child(cuerpo)
		lumbres.append(r)


## La llama y su luz, a la medida del brasero encogido.
func _encoger_llama(encendida: bool, r: Reactivo3D) -> void:
	if not encendida or r._llama == null:
		return
	var alto: float = float((Reactivo3D.FUENTES["brasero"] as Array)[0])
	r._llama.position.y = alto * TALLA_LUMBRE
	r._llama.scale = Vector3.ONE * TALLA_LUMBRE
	if r._luz != null:
		r._luz.position.y = (alto + 0.7) * TALLA_LUMBRE


## La caja de acierto de un brasero mide casi una casilla y aquí van juntos: se pisaban y una flecha apagaba dos.
func _estrechar(r: Node) -> void:
	for h in r.get_children():
		if h is CollisionShape3D and (h as CollisionShape3D).shape is BoxShape3D:
			var caja := ((h as CollisionShape3D).shape as BoxShape3D).duplicate() as BoxShape3D
			caja.size.x = ANCHO_DIANA
			caja.size.z = ANCHO_DIANA
			(h as CollisionShape3D).shape = caja


func _visual_brasero() -> Node3D:
	var raiz: Node3D = mundo.call("_pieza", "brasero") as Node3D
	if raiz == null or raiz.get_child_count() == 0:
		return (load("res://arte/piezas/brasero.tscn") as PackedScene).instantiate() as Node3D
	var modelo := raiz.get_child(0) as Node3D
	raiz.remove_child(modelo)
	raiz.free()
	return modelo


func _llama(encendida: bool, r: Node) -> void:
	if LeccionAgua.hecho(LeccionAgua.APAGAR):
		return
	if encendida:
		_golpes_lumbre.erase(r)
		return
	_golpes_lumbre[r] = _lanzamientos
	for l in lumbres:
		if l.is_lit:
			return
	Flags.i().poner(LeccionAgua.APAGAR)
	var de_una := true
	for v in _golpes_lumbre.values():
		de_una = de_una and v == _golpes_lumbre[r]
	set_meta("de_una", de_una and _golpes_lumbre.size() == lumbres.size())
	for l in lumbres:
		l.solo_mecha = true                   # no vuelven a encenderse
	_guardar()


## Las matas de flores que caen donde van las lumbres o en el hueco de la peña. Se siembran repartidas en varios fotogramas (y por varios
## sistemas): se espera a que estén y se repasa toda la escena.
func _apartar_matas() -> void:
	for i in 120:
		var r: Node = mundo.find_child("Vegetacion", true, false)
		if r != null and r.get_child_count() > 0:
			break
		await get_tree().process_frame
	for i in 20:
		await get_tree().process_frame
	if not is_inside_tree():
		return
	for nombre in ["Vegetacion", "AtrezoSH"]:
		var r: Node = mundo.find_child(nombre, true, false)
		if r == null:
			continue
		for h in r.get_children():
			if h is Node3D and not (h is MultiMeshInstance3D) and _estorba((h as Node3D).global_position):
				h.queue_free()
	# La escena del nivel, subiendo desde el mundo: al llegar viajando, `current_scene` está vacía mientras dura el cambio.
	var escena: Node = mundo
	while escena.get_parent() != null and escena.get_parent() != get_tree().root:
		escena = escena.get_parent()
	for m in escena.find_children("*", "MultiMeshInstance3D", true, false):
		if not is_ancestor_of(m):
			_clarear(m as MultiMeshInstance3D)


func _estorba(g: Vector3) -> bool:
	return ZONA_LUMBRES.has_point(Vector2(g.x, g.z)) or (absf(g.x - X_LINEA) < 1.2 and g.z > 51.5 and g.z < 56.5)


## Los matojos y las flores van en MultiMesh: las copias que caen en la zona (y a la altura del suelo de allí) se dejan sin tamaño.
func _clarear(m: MultiMeshInstance3D) -> void:
	if m.multimesh == null:
		return
	var sobran: Array[int] = []
	for i in m.multimesh.instance_count:
		var g: Vector3 = m.global_transform * m.multimesh.get_instance_transform(i).origin
		if _estorba(g) and absf(g.y - _en_suelo(g).y) < 1.0:
			sobran.append(i)
	if sobran.is_empty():
		return
	var mm := m.multimesh.duplicate() as MultiMesh      # la copia es solo de esta carga
	for i in sobran:
		mm.set_instance_transform(i, Transform3D(Basis.IDENTITY.scaled(Vector3.ZERO), mm.get_instance_transform(i).origin))
	m.multimesh = mm

# --- 2 · LLENAR -----------------------------------------------------------------------------------------------------------------------------

func _montar_abrevadero() -> void:
	var a := Abrevadero.new()
	add_child(a)
	a.position = _en_suelo(ABREVADERO)
	abrevadero = a
	if LeccionAgua.hecho(LeccionAgua.LLENAR):
		a.llenar_ya()
		_beber.call_deferred(true)
	a.llenado.connect(func() -> void:
		Flags.i().poner(LeccionAgua.LLENAR)
		_guardar()
		_beber(false))


func _beber(ya: bool) -> void:
	var corral := mundo.get_node_or_null("Corrales/CorralGrande")
	if corral == null:
		return
	for nombre in BEBEDEROS:
		var animal := corral.get_node_or_null(nombre) as Node3D
		if animal == null:
			continue
		var p := _en_suelo(BEBEDEROS[nombre])
		var mira := Vector3(p.x, p.y, ABREVADERO.z)
		if animal.has_method("ir_a_beber"):
			animal.call("ir_a_beber", p, mira, ya)
		elif ya:
			animal.global_position = p
			animal.rotation.y = PI * 0.5           # AnimalVivo mira a −X: con este giro, a +Z, al agua
		else:
			var tw := animal.create_tween()
			tw.tween_property(animal, "rotation:y", PI * 0.5, 0.6)
			tw.tween_property(animal, "global_position", p, animal.global_position.distance_to(p) / 0.5)


# --- 3 · PARTIR -----------------------------------------------------------------------------------------------------------------------------

func _montar_pena() -> void:
	if LeccionAgua.hecho(LeccionAgua.PARTIR):
		return
	pena = MuroAgrietado3D.new()
	pena.name = "Pena"
	pena.como_termica(CALOR_PENA)
	pena.modelo_id = "roca_est_1"
	pena.preparar(Maqueta.CELDA_PENA, 2, mundo)
	add_child(pena)
	pena.roto.connect(func() -> void:
		Flags.i().poner(LeccionAgua.PARTIR)
		_rejilla.clear()
		_guardar())


## La línea natural de granito, de la empalizada al borde sur (y el tapón del norte, para que no se rodee el castro): rocas del pueblo a escala uniforme y, debajo, una pared continua sin juntas por casilla.
func _montar_linea() -> void:
	linea = Node3D.new()
	linea.name = "LineaGranito"
	add_child(linea)
	var rng := RandomNumberGenerator.new()
	rng.seed = 1012027
	var materiales := {}
	var k := 0
	var tramos := []
	for t: Vector2 in LINEA:
		tramos.append(Vector3(X_LINEA, t.x, t.y))
	# El rodeo por detrás: por fuera de la empalizada se daba la vuelta al castro y se bajaba al camino sin partir la peña (medido, 01/01/2027).
	# Se cierra donde es más estrecho, al norte, entre la empalizada y el borde del mapa.
	var anillo: Dictionary = mundo.get_node("Maqueta")._anillo
	if not anillo.is_empty():
		tramos.append(Vector3(anillo.centro.x, 0.0, anillo.centro.z - float(anillo.radio) + 0.3))
	for tramo3: Vector3 in tramos:
		var x := tramo3.x
		var tramo := Vector2(tramo3.y, tramo3.z)
		var z := tramo.x
		while z < tramo.y - 0.01:
			var largo := minf(1.15, tramo.y - z)
			var centro := Vector3(x, 0.0, z + largo * 0.5)
			centro.y = _suelo(Vector3(x, 0.0, minf(centro.z, 71.0))) + 1.5
			var cuerpo := StaticBody3D.new()
			cuerpo.collision_layer = Terreno3D.CAPA_SOLIDO
			cuerpo.collision_mask = 0
			cuerpo.add_to_group("bloquea")
			var cs := CollisionShape3D.new()
			var caja := BoxShape3D.new()
			caja.size = Vector3(1.2, 4.0, largo)
			cs.shape = caja
			cuerpo.add_child(cs)
			linea.add_child(cuerpo)
			cuerpo.position = centro
			z += largo
		var largo_tramo := tramo.y - tramo.x
		var n := int(ceil(largo_tramo / 0.9))
		for i in n:
			var zr := tramo.x + largo_tramo * (float(i) + 0.5) / float(n)
			if zr > 71.2:
				continue
			_roca(Vector3(x + rng.randf_range(-0.14, 0.14), 0.0, zr), rng.randf_range(1.35, 1.7), k, rng, materiales)
			if k % 3 == 1:
				_roca(Vector3(x + (0.55 if k % 2 == 0 else -0.55), 0.0, zr + 0.45), rng.randf_range(0.65, 0.9), k + 1, rng, materiales)
			k += 1


func _roca(p: Vector3, ancho: float, k: int, rng: RandomNumberGenerator, materiales: Dictionary) -> void:
	var pieza := (load(ROCAS[k % ROCAS.size()]) as PackedScene).instantiate() as Node3D
	linea.add_child(pieza)
	var mi := pieza.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D
	var bb: AABB = (pieza.global_transform.affine_inverse() * mi.global_transform) * mi.get_aabb()
	var escala := ancho / maxf(maxf(bb.size.x, bb.size.z), 0.01)
	pieza.scale = Vector3.ONE * escala
	pieza.rotation.y = rng.randf() * TAU
	var pie := _en_suelo(p)
	pieza.position = Vector3.ZERO
	pieza.position = pie - pieza.basis * Vector3(bb.get_center().x, bb.position.y, bb.get_center().z) + Vector3.DOWN * 0.12
	for s in mi.mesh.get_surface_count():
		var original := mi.mesh.surface_get_material(s) as BaseMaterial3D
		if original == null:
			continue
		if not materiales.has(original):
			var m := original.duplicate() as BaseMaterial3D
			m.albedo_color *= TINTE_ROCA
			materiales[original] = m
		mi.set_surface_override_material(s, materiales[original])


# --- MARIMANTA ------------------------------------------------------------------------------------------------------------------------------

## La pone ya en la parada del paso pendiente, quieta (para empezar a probar a mitad de la lección).
func colocar_en_parada() -> void:
	var paso := _paso_pendiente()
	if marimanta == null or paso == "":
		return
	marimanta.global_position = _en_suelo(PARADAS[paso])
	destino = paso
	camino = PackedVector3Array()
	estado = "parada"


## ¿Está fuera (y por tanto la del despacho no)?
func fuera() -> bool:
	return marimanta != null and estado != "fin"


## La plaquita de arriba mientras dura la lección ("" = la de siempre).
func objetivo() -> String:
	if LeccionAgua.hecho(LeccionAgua.PARTIR) or not EncargoMarimanta.tiene_agua():
		return ""
	if visita.get("_interior") != null:
		return "Sal con Marimanta."
	match LeccionAgua.siguiente():
		LeccionAgua.APAGAR:
			return "Apaga las tres lumbres."
		LeccionAgua.LLENAR:
			return "Da de beber a los animales del corral."
		LeccionAgua.PARTIR:
			return "Abre el camino de Gondemunde."
	return ""


## E: pasar de frase en la conversación del camino.
func interactuar() -> bool:
	if estado != "charla" or visita.get("_interior") != null or _a_mid() > OIDO:
		return false
	_frase += 1
	if _frase < _frases.size():
		_decir_charla()
		return true
	_dialogo().text = ""
	if not EncargoMarimanta.recibido():
		Flags.i().poner(EncargoMarimanta.RECIBIDO)
		EncargoMarimanta.sincronizar()
		Partida.autoguardar(get_tree(), "monte_sumicio_encargo")
	_volver()
	return true


func _dialogo() -> Object:
	return visita.get("_dialogo")


func _decir(texto: String) -> void:
	var d: Object = _dialogo()
	d.set("tecla", "")
	d.set("text", texto)
	_dicho = texto
	_t_dicho = 0.0
	_t_habla = 3.5


func _decir_charla() -> void:
	var d: Object = _dialogo()
	d.set("tecla", "[E] continuar" if _frase < _frases.size() - 1 else "")
	d.set("text", _frases[_frase])
	d.set("tecla", "")
	_dicho = ""
	_t_habla = 3.5


func _a_mid() -> float:
	return Vector2(mid.position.x - marimanta.global_position.x, mid.position.z - marimanta.global_position.z).length()


func _salir() -> void:
	var f := FIGURA.instantiate() as Node3D
	f.name = "MarimantaFuera"
	f.set("nombre_visible", "Marimanta")
	f.set("oficio", 3)
	f.set("estatura", 1.05)
	add_child(f)
	f.global_position = _en_suelo(PUERTA)
	var rotulo := f.get_node_or_null("Nombre") as Label3D
	if rotulo != null:
		rotulo.pixel_size = 0.0065
		rotulo.outline_size = 10
	marimanta = f
	estado = "ir"
	destino = ""


func _pj() -> Pj3D:
	return marimanta.get_node_or_null("Modelo") as Pj3D


func _volver() -> void:
	estado = "volver"
	camino = _ruta(marimanta.global_position, _en_suelo(PUERTA))


func _entrar_en_la_torre() -> void:
	estado = "fin"
	marimanta.queue_free()
	marimanta = null
	var sala: Node = visita.get("_sala_torre")
	if sala != null:
		sala.call("_aplicar_invitados")
		var aula := sala.get_node_or_null("Plantas/Aula/Habitantes/MarimantaEnAula") as Node3D
		if aula != null:
			aula.visible = Flags.i().tiene("montesumicio.torre.uniforme_recogido")


func _esconder_despacho() -> void:
	if _despacho != null:
		_despacho.visible = false
	var sala: Node = visita.get("_sala_torre")
	if sala != null:
		var aula := sala.get_node_or_null("Plantas/Aula/Habitantes/MarimantaEnAula") as Node3D
		if aula != null:
			aula.visible = false


func _paso_pendiente() -> String:
	if LeccionAgua.hecho(LeccionAgua.PARTIR):
		return "" if comentados.has(LeccionAgua.PARTIR) else LeccionAgua.PARTIR
	for paso in LeccionAgua.PASOS:
		if not comentados.has(paso):
			return paso
	return ""


func _physics_process(delta: float) -> void:
	if visita == null or mid == null:
		return
	if _lanzador == null:
		_lanzador = get_tree().get_first_node_in_group("spellcaster")
		if _lanzador != null:
			_lanzador.lanzado.connect(func(_e, _f, _n) -> void: _lanzamientos += 1)
	var dentro: bool = visita.get("_interior") != null
	if marimanta == null:
		if estado == "" and not dentro and EncargoMarimanta.tiene_agua() and not bool(visita.call("_en_ceremonia")):
			_salir()
		return
	_esconder_despacho()
	marimanta.visible = not dentro
	if estado == "volver" and dentro:
		_entrar_en_la_torre()
		return
	if dentro:
		return
	if _dicho != "":
		_t_dicho += delta
		if _t_dicho > 7.0:
			if String(_dialogo().get("text")) == _dicho:
				_dialogo().set("text", "")
			_dicho = ""
	_t_habla = maxf(0.0, _t_habla - delta)
	var andando := false
	match estado:
		"ir":
			var paso := _paso_pendiente()
			if paso == "":
				_volver()
			elif paso != destino or camino.is_empty() and _distancia(PARADAS[paso]) > 0.6:
				destino = paso
				camino = _ruta(marimanta.global_position, _en_suelo(PARADAS[paso]))
			elif camino.is_empty():
				estado = "parada"
			elif _t_habla <= 0.0:
				andando = _andar(delta, _en_suelo(PARADAS[paso]))
		"parada":
			_en_parada()
		"volver":
			if camino.is_empty():
				_entrar_en_la_torre()
				return
			if _t_habla <= 0.0:
				andando = _andar(delta, Vector3.INF)
	_animar(delta, andando)


func _distancia(p: Vector3) -> float:
	return Vector2(p.x - marimanta.global_position.x, p.z - marimanta.global_position.z).length()


func _en_parada() -> void:
	var paso := destino
	if LeccionAgua.hecho(LeccionAgua.PARTIR) and paso != LeccionAgua.PARTIR:
		estado = "ir"
		return
	if _a_mid() > OIDO or _t_habla > 0.0:
		return
	if not LeccionAgua.hecho(paso):
		if not _introducido.has(paso):
			_introducido[paso] = true
			_decir({LeccionAgua.APAGAR: FRASE_APAGAR, LeccionAgua.LLENAR: FRASE_LLENAR, LeccionAgua.PARTIR: FRASE_PARTIR}[paso])
		return
	comentados[paso] = true
	match paso:
		LeccionAgua.APAGAR:
			_decir(FRASE_DE_UNA if get_meta("de_una", false) else FRASE_DE_VARIAS)
			estado = "ir"
		LeccionAgua.LLENAR:
			_decir(FRASE_LLENO)
			estado = "ir"
		LeccionAgua.PARTIR:
			_frases = [FRASE_PARTIDA]
			if not EncargoMarimanta.recibido():
				_frases.append_array([_encargo[2], _encargo[3]])
			_frase = 0
			estado = "charla"
			_decir_charla()
			if _frases.size() == 1:
				_dicho = FRASE_PARTIDA
				_t_dicho = 0.0
				_volver()


func _andar(delta: float, meta: Vector3) -> bool:
	var yo := marimanta.global_position
	# Espera si Mid se queda atrás (más lejos que ella de donde van).
	if meta != Vector3.INF and _a_mid() > ESPERA_A_MID \
			and Vector2(mid.position.x - meta.x, mid.position.z - meta.z).length() > _distancia(meta):
		return false
	var queda := VEL * delta
	while queda > 0.0 and not camino.is_empty():
		var a := Vector2(camino[0].x - yo.x, camino[0].z - yo.z)
		var d := a.length()
		if d <= queda:
			yo.x = camino[0].x
			yo.z = camino[0].z
			camino.remove_at(0)
			queda -= d
		else:
			yo.x += a.x / d * queda
			yo.z += a.y / d * queda
			queda = 0.0
	var antes := marimanta.global_position
	yo.y = _suelo(yo)
	marimanta.global_position = yo
	var pj := _pj()
	var dir := Vector3(yo.x - antes.x, 0.0, yo.z - antes.z)
	if pj != null and dir.length() > 0.001:
		pj.girar_hacia(dir.normalized(), delta, 8.0)
	return true


func _animar(delta: float, andando: bool) -> void:
	var pj := _pj()
	if pj == null:
		return
	if andando:
		pj.jugar("Walking", false, VEL / VEL_CLIP)
		_andando = true
		return
	_andando = false
	pj.jugar("talk" if _t_habla > 0.0 else "idle")
	var a := Vector3(mid.position.x - marimanta.global_position.x, 0.0, mid.position.z - marimanta.global_position.z)
	if a.length() < OIDO and a.length() > 0.2:
		pj.girar_hacia(a.normalized(), delta, 5.0)


# --- POR DÓNDE ANDA -------------------------------------------------------------------------------------------------------------------------

## Rejilla fina sobre las colisiones de verdad: casas, rocas, vallas y la cancela quedan fuera; los escalones de una planta se andan.
func _montar_rejilla() -> void:
	_rejilla.clear()
	var espacio := get_world_3d().direct_space_state
	var consulta := PhysicsShapeQueryParameters3D.new()
	var esfera := SphereShape3D.new()
	esfera.radius = RADIO
	consulta.shape = esfera
	consulta.collision_mask = Terreno3D.CAPA_SOLIDO
	var excluir: Array[RID] = []
	for c in mid.find_children("*", "CollisionObject3D", true, false):
		excluir.append((c as CollisionObject3D).get_rid())
	if (mid as Node) is CollisionObject3D:
		excluir.append(((mid as Node) as CollisionObject3D).get_rid())
	consulta.exclude = excluir
	for i in int(REJILLA.size.x / PASO) + 1:
		for j in int(REJILLA.size.y / PASO) + 1:
			var p := Vector3(REJILLA.position.x + i * PASO, 0.0, REJILLA.position.y + j * PASO)
			var c := Terreno3D.celda_de(p)
			if not Terreno3D.en_mapa(c) or Terreno3D.es_vacio(c) or Terreno3D.es_agua(c):
				continue
			if pena != null and not pena.roto_ya and c == pena.celda:
				continue
			var y := _suelo(p)
			consulta.transform = Transform3D(Basis.IDENTITY, Vector3(p.x, y + 0.62, p.z))
			if espacio.intersect_shape(consulta, 1).is_empty():
				_rejilla[Vector2i(i, j)] = y


func _nodo(p: Vector3) -> Vector2i:
	var base := Vector2i(roundi((p.x - REJILLA.position.x) / PASO), roundi((p.z - REJILLA.position.y) / PASO))
	for r in 7:
		var mejor := Vector2i(-1, -1)
		var lejos := INF
		for di in range(-r, r + 1):
			for dj in range(-r, r + 1):
				var n := base + Vector2i(di, dj)
				if _rejilla.has(n) and Vector2(di, dj).length() < lejos and absf(float(_rejilla[n]) - p.y) < 0.9:
					mejor = n
					lejos = Vector2(di, dj).length()
		if mejor.x >= 0:
			return mejor
	return Vector2i(-1, -1)


func _punto_de(n: Vector2i) -> Vector3:
	return Vector3(REJILLA.position.x + n.x * PASO, float(_rejilla[n]), REJILLA.position.y + n.y * PASO)


## A* sobre la rejilla y tensado de los tramos rectos. Vacío si no hay paso.
func _ruta(desde: Vector3, hasta: Vector3) -> PackedVector3Array:
	if _rejilla.is_empty():
		_montar_rejilla()
	var a := _nodo(desde)
	var b := _nodo(hasta)
	var salida := PackedVector3Array()
	if a.x < 0 or b.x < 0:
		push_warning("Lección de agua: Marimanta no tiene dónde pisar (%s → %s)" % [desde, hasta])
		return salida
	var estrella := AStar2D.new()
	var id := func(n: Vector2i) -> int: return n.x * 1000 + n.y
	for n in _rejilla:
		estrella.add_point(id.call(n), Vector2(n))
	for n in _rejilla:
		for d in [Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1), Vector2i(-1, 1)]:
			var v: Vector2i = n + d
			if not _rejilla.has(v) or absf(float(_rejilla[v]) - float(_rejilla[n])) > 0.55:
				continue
			if d.x != 0 and d.y != 0 and not (_rejilla.has(n + Vector2i(d.x, 0)) and _rejilla.has(n + Vector2i(0, d.y))):
				continue
			estrella.connect_points(id.call(n), id.call(v))
	var ids := estrella.get_id_path(id.call(a), id.call(b))
	if ids.is_empty():
		push_warning("Lección de agua: no hay paso de %s a %s" % [desde, hasta])
		return salida
	var nodos: Array = []
	for i in ids:
		nodos.append(Vector2i(int(i) / 1000, int(i) % 1000))
	var i := 0
	while i < nodos.size() - 1:
		var j := nodos.size() - 1
		while j > i + 1 and not _recto(nodos[i], nodos[j]):
			j -= 1
		salida.append(_punto_de(nodos[j]))
		i = j
	return salida


func _recto(a: Vector2i, b: Vector2i) -> bool:
	var n := int(ceil(Vector2(b - a).length() * 2.0))
	var y := float(_rejilla[a])
	for i in range(1, n + 1):
		var q := Vector2(a).lerp(Vector2(b), float(i) / float(n))
		for d in [Vector2(0.3, 0), Vector2(-0.3, 0), Vector2(0, 0.3), Vector2(0, -0.3)]:
			if not _rejilla.has(Vector2i((q + d).round())):
				return false
		var aqui := float(_rejilla[Vector2i(q.round())]) if _rejilla.has(Vector2i(q.round())) else INF
		if absf(aqui - y) > 0.55:
			return false
		y = aqui
	return true
