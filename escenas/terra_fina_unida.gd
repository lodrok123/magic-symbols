extends "res://escenas/terra_fina_plaza.gd"
## TERRA FINA ENTERA (01/01/2027): el valle de Giamonios y la Mourindade en un solo nivel andable, unidos por una bajada, sin carga ni
## viaje. Escena: escenas/PrototipoTerraFinaUnida.tscn (tools\probar_terrafina_unida.cmd). Cómo está hecho:
## herramientas/terra_fina_codex/LEEME_UNION.md.
##
##   · la ciudad es la de siempre (este guion hereda de terra_fina_plaza.gd), con su (0, 0) desplazado (`origen`);
##   · el valle es el bloque de escenas/terra_fina_bloque_valle.gd, arriba y al norte, con una puerta abierta en su muro sur;
##   · la bajada es escenas/terra_fina_bajada.gd y sale por el marco «Subida a Terra Fina» de la fachada norte de la ciudad;
##   · como la cámara mira desde arriba, solo se dibuja una CAPA cada vez (valle o ciudad, las dos con la bajada), y el cambio se tapa
##     con un oscurecimiento que depende de dónde está Mid, no del tiempo;
##   · la bajada se ve desde la plaza porque en este nivel la maqueta de la ciudad se CORTA (`CORTES`): su sombreador descarta lo que queda
##     por encima de la escalera. El suelto de la plaza no cambia.
##
## Todo lo que va en «mm» son metros de la maqueta de la Mourindade; en «mv», de la del valle. mm = mv + DESPLAZA_VALLE.

const Bloque := preload("res://escenas/terra_fina_bloque_valle.gd")
const Bajada := preload("res://escenas/terra_fina_bajada.gd")
const Mirador := preload("res://escenas/terra_fina_mirador.gd")
const Recorte := preload("res://escenas/terra_fina_recorte.gd")
## De aquí salen `recortar` (quitar triángulos de una maqueta) y la boca del Túnel de los custodios.
const TutorialPlaza := preload("res://escenas/tutorial_terrafina_plaza.gd")

## El (0, 0) de la ciudad, dos casillas al este y nueve al sur que en la plaza suelta: arriba caben el valle y la bajada.
const DESPLAZA_MAPA := Vector2i(2, 9)
const DESPLAZA_VALLE := Vector3(1.95, 13.08, -53.45)

## Capas: lo que se dibuja según la z (mm) de Mid.
enum Capa { VALLE, MOURINDADE }
## Al sur, la ciudad; al norte, el valle. Va dentro del túnel y tan al norte que, al salir del negro (z -25,7), el césped del valle ya no tapa
## a Mid en el foso: desde la cámara A el borde del hueco (z -22,45) la esconde hasta z -25.
const UMBRAL := -24.6
const ANCHO_OSCURO := 1.1
## Lo que se corta de la maqueta de la ciudad (mm): [x0, x1, z0, z1, y, tope]. Se descarta lo que queda entre `y` y `tope`; con y = -1,
## desde la escalera menos `CORTE_BAJO_PELDANO`.
const CORTES: Array = [
	[3.80, 8.10, -13.6, -10.85, 4.70, 1000.0],   # la casa del arco
	[1.20, 7.56, -18.6, -13.0, -1.0, 1000.0],    # el tramo, abierto a la garganta
	[4.44, 7.56, -21.3, -18.6, -1.0, 1000.0],    # lo alto del tramo y el rellano
	# Dentro del túnel, hasta el dintel: lo que se ve por el hueco de la boca. La roca de encima se queda.
	[4.44, 7.56, -27.8, -21.3, -1.0, Bajada.H_MEDIO + Bajada.BOCA_DINTEL],
]
const CORTE_BAJO_PELDANO := 0.28
const CAPA_NEGRO := 5               ## por debajo de la interfaz
const EMPALME := 0.6                ## mm: en cuánto pasa el relieve del suelo del valle al umbral de la bajada

## La puerta del muro sur del valle (mv): el poste con su farol (que vuelve a ponerse de jambas), lo que se quita del muro y el hueco del
## suelo por el que baja la escalera.
const CAJA_POSTE := AABB(Vector3(4.44, -1.3, 23.95), Vector3(0.43, 3.4, 0.8))
const CAJA_PUERTA := AABB(Vector3(2.8, -1.3, 23.95), Vector3(2.5, 3.4, 0.8))
const CAJA_HUECO := AABB(Vector3(2.6, -2.0, 24.66), Vector3(2.9, 6.0, 6.34))
const POSTE_X := 4.66
const JAMBAS_X: Array[float] = [2.66, 5.44]
const SUELO_DEL_VALLE := "tfv_013"
## Las barreras que se abren: x y z (mv) en la puerta del muro.
const PASO_MURO := Rect2(2.84, 23.8, 2.42, 1.2)
## La casa-cantera ya no es puerta: se cierra su hueco (mv).
const CANTERA_A := Vector2(18.4, 12.9)
const CANTERA_B := Vector2(19.6, 12.9)
const CASILLA_TUNEL := Vector2i(12, 17)
const TEXTO_TUNEL := "Entrar en el Túnel de los custodios"
## El farol del poste (y de la escalera): la multimalla de la aldea que lo lleva y su escala. Solo se usan sin ventana, que no lee posiciones.
const FAROL_NODO := "Grupo_40_41_23"
const FAROL_ESCALA := 0.968
## La escalera de madera que subía por delante de la boca del túnel (mm), con su farol: se quita hasta los primeros postes (z 13,27), donde
## se queda apoyado el resto del tramo.
const ESCALERA_TUNEL := AABB(Vector3(19.95, -0.40, 10.50), Vector3(2.45, 3.0, 2.77))

var farol_malla: Mesh                ## el farol verde y dorado de la aldea del valle
var farol_escala := FAROL_ESCALA
var capa: int = Capa.MOURINDADE
var capas_activas := true            ## las pruebas y las capturas la apagan para fijar una capa
var negro: ColorRect                 ## el oscurecimiento de los umbrales
var bloque_valle: Bloque
var bajada: Bajada
var miradores: Node
var recorte: Recorte                 ## el del valle
var recorte_bajada: Recorte
var _faroles: Node3D                 ## las luces de farol de la ciudad, para apagarlas con ella
var _paredes: Array[StaticBody3D] = []
var _de_cueva: Dictionary = {}       ## el ambiente de la ciudad tal como estaba antes de poner el de día
var boca_tunel := Vector2.ZERO       ## mm


func _init() -> void:
	origen = ORIGEN + Vector3(DESPLAZA_MAPA.x * S, 0.0, DESPLAZA_MAPA.y * S)


func _ready() -> void:
	bloque_valle = Bloque.new()
	bloque_valle.name = "BloqueValle"
	bloque_valle.leer_suelo()
	bloque_valle.anfitrion = self
	bloque_valle.alto = ALTO
	bloque_valle.origen = origen + DESPLAZA_VALLE * ESCALA
	bloque_valle.relieve = _relieve
	add_child(bloque_valle)
	super._ready()
	# La casa de Mid devuelve a este nivel, que es quien tiene su entrada.
	Niveles.registrar(Comun.PLAZA, scene_file_path)
	_ajustar_puertas()
	bloque_valle.montar_maqueta(true, _retocar_valle)
	bloque_valle.ajustar_luces()
	recorte = bloque_valle.recorte
	_montar_bajada()
	_montar_barreras()
	_montar_tunel()
	miradores = Mirador.new()
	miradores.nivel_raiz = bloque_valle
	add_child(miradores)
	_montar_negro()
	_poner_capa(Capa.MOURINDADE)


func _process(delta: float) -> void:
	super._process(delta)
	if negro == null:
		return
	actualizar_capa()
	_abrir_recortes()


## Altura que pisa Mid: la del valle, la de la bajada o la de la ciudad según su z.
func _relieve(p: Vector3) -> float:
	var z := (p.z - origen.z) / ESCALA
	if z >= Bajada.Z_MARCO or bloque_valle == null:
		return super._relieve(p)
	var m := bloque_valle.en_maqueta(p)
	var h := Bajada.altura(z)
	if z < Bajada.Z_NORTE:
		h = bloque_valle.altura_maqueta(m.x, m.y) + DESPLAZA_VALLE.y
	elif z < Bajada.Z_NORTE + EMPALME:
		# El suelo medido del valle acaba unos 11 cm por debajo del umbral: se sube en los primeros pasos de la losa, sin escalón.
		var orilla := bloque_valle.altura_maqueta(m.x, Bajada.Z_NORTE - DESPLAZA_VALLE.z) + DESPLAZA_VALLE.y
		h = lerpf(orilla, h, (z - Bajada.Z_NORTE) / EMPALME)
	return (h - PISO_BASE) * ESCALA


## ---- Capas ----

## Pone la capa y el oscurecimiento que tocan donde está Mid.
func actualizar_capa() -> void:
	var quien := bloque_valle.jugadora()
	if quien == null:
		return
	var z := (quien.position.z - origen.z) / ESCALA
	var nueva := Capa.MOURINDADE if z > UMBRAL else Capa.VALLE
	if capas_activas and nueva != capa:
		_poner_capa(nueva)
	negro.modulate.a = maxf(0.0, 1.0 - absf(z - UMBRAL) / ANCHO_OSCURO)
	_solidez_paredes()


## Las cajas de las paredes solo sirven al rayo antimuro de la cámara: chocan en la ciudad y con Mid en la plaza, no subiendo la escalera.
func _solidez_paredes() -> void:
	var quien := bloque_valle.jugadora()
	var en_la_plaza := quien == null or (quien.position.z - origen.z) / ESCALA > Bajada.Z_MARCO
	for pared in _paredes:
		pared.collision_layer = Terreno3D.CAPA_SOLIDO if capa == Capa.MOURINDADE and en_la_plaza else 0


## Para las capturas con cámara libre: deja puesta esa capa, sin oscurecimiento, esté Mid donde esté.
func fijar_capa(cual: int) -> void:
	capas_activas = false
	_poner_capa(cual)


func _poner_capa(cual: int) -> void:
	capa = cual
	bloque_valle.raiz.visible = cual == Capa.VALLE
	for marca: Node in miradores.get_children():
		if marca is Node3D and String(marca.name).begins_with("Marca_"):
			(marca as Node3D).visible = cual == Capa.VALLE
	_raiz_tf.visible = cual == Capa.MOURINDADE
	_faroles.visible = cual == Capa.MOURINDADE
	bajada.visible = true
	bajada.fondo.visible = cual == Capa.VALLE
	bajada.solo_ciudad.visible = cual == Capa.MOURINDADE
	_solidez_paredes()
	if cual == Capa.MOURINDADE:
		recorte.cerrar()
		recorte_bajada.cerrar()
	_montar_ambiente()


func _abrir_recortes() -> void:
	if _jugador == null or capa == Capa.MOURINDADE:
		return
	if (miradores.camara as Camera3D).current:
		recorte_bajada.cerrar()
		return
	var camara := get_viewport().get_camera_3d()
	var pecho: Vector3 = _jugador.position + Vector3(0.0, 0.8, 0.0)
	recorte_bajada.abrir(camara, pecho)
	# Bajando por debajo del suelo del valle no se abre nada del valle: lo que quedaría «delante» es el propio suelo, y dejaría ver el cielo.
	if (_jugador.position.z - origen.z) / ESCALA < Bajada.Z_ARRIBA:
		recorte.abrir(camara, pecho)
	else:
		recorte.cerrar()


## De día en el valle; de cueva en la ciudad, tal como la dejó la ciudad.
func _montar_ambiente() -> void:
	if bloque_valle != null and capa == Capa.VALLE:
		if _de_cueva.is_empty():
			_de_cueva = _leer_ambiente()
		bloque_valle.poner_ambiente(_env, _sol)
		return
	_reponer_ambiente()
	super._montar_ambiente()


const AMBIENTE_ENV: Array[String] = ["background_mode", "background_color", "sky", "ambient_light_source", "ambient_light_color",
	"ambient_light_energy", "fog_enabled", "fog_light_color", "fog_density", "fog_sky_affect", "tonemap_mode", "tonemap_exposure"]
const AMBIENTE_SOL: Array[String] = ["rotation", "light_color", "light_energy", "shadow_enabled", "directional_shadow_max_distance"]


func _leer_ambiente() -> Dictionary:
	var d: Dictionary = {}
	for k in AMBIENTE_ENV:
		d["env:" + k] = _env.get(k)
	for k in AMBIENTE_SOL:
		d["sol:" + k] = _sol.get(k)
	return d


func _reponer_ambiente() -> void:
	for clave: String in _de_cueva:
		var objeto: Object = _env if clave.begins_with("env:") else _sol
		objeto.set(clave.substr(4), _de_cueva[clave])


## ---- La ciudad, con lo que cambia aquí ----

## ---- El corte de la maqueta ----

## ¿Se descarta este punto (mm) de la maqueta de la ciudad? La misma regla que lleva su sombreador (`_bloque_extra`).
func cortado(p_mm: Vector3) -> bool:
	for c: Array in CORTES:
		var desde: float = c[4] if c[4] >= 0.0 else Bajada.altura(p_mm.z) - CORTE_BAJO_PELDANO
		if p_mm.x > c[0] and p_mm.x < c[1] and p_mm.z > c[2] and p_mm.z < c[3] and p_mm.y > desde and p_mm.y < c[5]:
			return true
	return false


## La prueba lo apaga (`--romper=corte`) para ver que se entera.
func _hay_corte() -> bool:
	return not Engine.has_meta("tfu_sin_corte")


func _lleva_corte(caja_mundo: AABB) -> bool:
	if not _hay_corte():
		return false
	var caja := AABB((caja_mundo.position - origen) / ESCALA, caja_mundo.size / ESCALA)
	for c: Array in CORTES:
		# La altura más baja de la región es la de su extremo sur.
		var desde: float = c[4] if c[4] >= 0.0 else Bajada.altura(c[3]) - CORTE_BAJO_PELDANO
		if caja.intersects(AABB(Vector3(c[0], desde, c[2]), Vector3(c[1] - c[0], c[5] - desde, c[3] - c[2]))):
			return true
	return false


func _funciones_extra() -> String:
	if not _hay_corte():
		return ""
	# `tf_alt` es `Bajada.altura`, con sus mismos números.
	return """
float tf_alt(float z) {
	if (z <= %f) return %f;
	if (z <= %f) return mix(%f, %f, (%f - z) / %f);
	if (z <= %f) return %f;
	if (z <= %f) return mix(%f, %f, (%f - z) / %f);
	return %f;
}
""" % [Bajada.Z_ARRIBA, Bajada.H_ARRIBA,
		Bajada.Z_MEDIO_NORTE, Bajada.H_MEDIO, Bajada.H_ARRIBA, Bajada.Z_MEDIO_NORTE, Bajada.Z_MEDIO_NORTE - Bajada.Z_ARRIBA,
		Bajada.Z_MEDIO_SUR, Bajada.H_MEDIO,
		Bajada.Z_ESTRECHO, Bajada.H_ABAJO, Bajada.H_MEDIO, Bajada.Z_ESTRECHO, Bajada.Z_ESTRECHO - Bajada.Z_MEDIO_SUR,
		Bajada.H_ABAJO]


func _bloque_extra() -> String:
	if not _hay_corte():
		return ""
	var regiones: Array[String] = []
	for c: Array in CORTES:
		var desde := "%f" % c[4] if c[4] >= 0.0 else "tf_alt(tfc.z) - %f" % CORTE_BAJO_PELDANO
		regiones.append("(tfc.x > %f && tfc.x < %f && tfc.z > %f && tfc.z < %f && tfc.y > %s && tfc.y < %f)" % [c[0], c[1], c[2], c[3], desde, c[5]])
	return """
	{
		vec3 tfc = ((INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz - vec3(%f, %f, %f)) * %f;
		if (%s) {
			discard;
		}
	}
""" % [origen.x, origen.y, origen.z, 1.0 / ESCALA, " || ".join(regiones)]


## En la ciudad no hay hechizos: sin lámina de estados.
func _montar_estados() -> void:
	pass


func _montar_luces() -> void:
	var antes := get_children()
	super._montar_luces()
	_faroles = Node3D.new()
	_faroles.name = "FarolesMourindade"
	add_child(_faroles)
	for hijo in get_children():
		if hijo is OmniLight3D and not antes.has(hijo):
			hijo.reparent(_faroles)


## Como la de la plaza, con la pared norte partida para dejar pasar la bajada (x 4,2 … 7,8).
func _montar_paredes() -> void:
	_pared("ParedNorte", Vector2(-11.9, -12.4), Vector2(32.2, 1.5))
	_pared("ParedNorteEste", Vector2(17.9, -12.4), Vector2(20.2, 1.5))
	_pared("ParedSur", Vector2(0.0, 24.0), Vector2(56.0, 1.0))
	_pared("ParedEste", Vector2(26.0, 6.0), Vector2(1.0, 37.0))
	_pared("ParedOeste", Vector2(-26.0, 6.0), Vector2(1.0, 37.0))
	for hijo in get_children():
		if hijo is StaticBody3D and String(hijo.name).begins_with("Pared"):
			_paredes.append(hijo)


## Fuera la subida al valle (se va andando). La puerta de la casa de Mid solo mira hacia el norte: sin tope, dispararía también en el valle.
func _ajustar_puertas() -> void:
	var subida := get_node_or_null("PuertaValle")
	if subida != null:
		remove_child(subida)
		subida.queue_free()
	var casa := get_node_or_null("PuertaCasaMid")
	if casa != null:
		casa.dentro = func(p: Vector3) -> bool:
			var m := Vector2((p.x - origen.x) / ESCALA, (p.z - origen.z) / ESCALA)
			return absf(m.x - PUERTA_MID.x) < 0.75 and m.y < PUERTA_MID.y and m.y > UMBRAL


## ---- El valle, la bajada y el túnel ----

## La puerta del muro sur (sus dos sillares y el poste, que pasa a los lados como jambas) y el hueco del suelo.
func _retocar_valle(raiz: Node3D) -> void:
	var aldea := raiz.find_child("ValleAldea", true, false) as Node3D
	var recorte_poste := TutorialPlaza.recortar(aldea, raiz, CAJA_POSTE, false)
	var poste := ArrayMesh.new()
	for s in recorte_poste.get_surface_count():
		var mat := recorte_poste.surface_get_material(s)
		if mat != null and mat.resource_name == SUELO_DEL_VALLE:
			continue
		poste.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, recorte_poste.surface_get_arrays(s))
		poste.surface_set_material(poste.get_surface_count() - 1, mat)
	if poste.get_surface_count() == 0:
		push_error("Terra Fina unida: no se encuentra el poste del muro sur del valle")
	TutorialPlaza.recortar(aldea, raiz, CAJA_PUERTA, true)
	TutorialPlaza.recortar(aldea, raiz, CAJA_HUECO, true)
	# La luz del farol que se quita, si la maqueta la tiene, se va con él a las jambas.
	var luces: Array[OmniLight3D] = []
	var zona := CAJA_POSTE.grow(0.5)
	for luz: OmniLight3D in raiz.find_children("*", "OmniLight3D", true, false):
		if zona.has_point(raiz.global_transform.affine_inverse() * luz.global_position):
			luces.append(luz)
	for x in JAMBAS_X:
		var jamba := MeshInstance3D.new()
		jamba.name = "JambaPuerta"
		jamba.mesh = poste
		jamba.position = Vector3(x - POSTE_X, 0.0, 0.0)
		raiz.add_child(jamba, true)
		for luz in luces:
			var copia := luz.duplicate() as OmniLight3D
			raiz.add_child(copia, true)
			copia.global_position = luz.global_position + Vector3((x - POSTE_X) * ESCALA, 0.0, 0.0)
	for luz in luces:
		luz.get_parent().remove_child(luz)
		luz.queue_free()
	_pasar_farol_a_las_jambas(raiz, aldea)


## El modelo del farol del poste no es parte de su malla: es una instancia de multimalla. Se esconde (base de escala cero) y se pone uno en
## cada jamba. Sin ventana no hay datos de las instancias (se leen como la identidad): no se encuentra y las jambas quedan sin farol.
func _pasar_farol_a_las_jambas(raiz: Node3D, aldea: Node3D) -> void:
	var zona := CAJA_POSTE.grow(0.3)
	for mm: MultiMeshInstance3D in aldea.find_children("*", "MultiMeshInstance3D", true, false):
		var t := raiz.global_transform.affine_inverse() * mm.global_transform
		var propia := false
		for i in mm.multimesh.instance_count:
			var x := t * mm.multimesh.get_instance_transform(i)
			if not zona.has_point(x.origin):
				continue
			if not propia:
				# El recurso es el de la escena en caché, que usa también el valle suelto.
				mm.multimesh = mm.multimesh.duplicate() as MultiMesh
				propia = true
			farol_malla = _malla_de_farol(mm)
			farol_escala = x.basis.get_scale().x
			var suya := mm.multimesh.get_instance_transform(i)
			mm.multimesh.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ZERO), suya.origin))
			for jx in JAMBAS_X:
				var farol := MeshInstance3D.new()
				farol.name = "FarolDeJamba"
				farol.mesh = farol_malla
				farol.transform = Transform3D(x.basis, x.origin + Vector3(jx - POSTE_X, 0.0, 0.0))
				raiz.add_child(farol, true)
	if farol_malla != null:
		return
	# Respaldo para la escalera: sin ventana no se leen las posiciones, así que se coge la malla por el nombre del nodo.
	var nodo := aldea.find_child(FAROL_NODO, true, false) as MultiMeshInstance3D
	if nodo != null:
		farol_malla = _malla_de_farol(nodo)
	else:
		push_warning("Terra Fina unida: no se encuentra el farol de la aldea del valle")


## La malla de esa multimalla con su material puesto: en la maqueta lo lleva el nodo (`material_override`), no la malla.
func _malla_de_farol(nodo: MultiMeshInstance3D) -> Mesh:
	var malla := nodo.multimesh.mesh.duplicate() as Mesh
	if nodo.material_override != null:
		for s in malla.get_surface_count():
			malla.surface_set_material(s, nodo.material_override)
	return malla


func _montar_bajada() -> void:
	var materiales := Bajada.buscar_materiales([bloque_valle.raiz, _raiz_tf])
	bajada = Bajada.new()
	bajada.name = "Bajada"
	bajada.position = origen
	bajada.scale = Vector3.ONE * ESCALA
	add_child(bajada)
	bajada.montar(materiales, farol_malla, farol_escala)
	recorte_bajada = Recorte.new(Bloque.REGLA_SUELO)
	recorte_bajada.anadir(bajada)
	bajada.montar_boca()                  # después del recorte: la boca del túnel no se abre


## Las del valle, la puerta del muro abierta, la fachada norte abierta en el marco, la casa-cantera cerrada y las de la bajada.
func _montar_barreras() -> void:
	bloque_valle.cerrar()
	Comun.quitar_barreras(func(p: Vector2) -> bool:
		return PASO_MURO.has_point(bloque_valle.en_maqueta(Vector3(p.x, 0.0, p.y))))
	# En la fachada se quita además lo que, desde fuera del hueco, frenaría dentro de él (METE): lo cierran los muros de la bajada.
	var hueco := Bajada.MEDIO_PIE + Bajada.METE - 0.01
	Comun.quitar_barreras(func(p: Vector2) -> bool:
		var m := (p - Vector2(origen.x, origen.z)) / ESCALA
		return absf(m.x - Bajada.EJE_X) < hueco and m.y > -11.6 and m.y < -10.2)
	bajada.cerrar()
	Comun.barrera(bloque_valle.punto_maqueta(CANTERA_A.x, CANTERA_A.y), bloque_valle.punto_maqueta(CANTERA_B.x, CANTERA_B.y), 0.0)


## El Túnel de los custodios, abierto desde el principio (como al final del tutorial, sin gato ni sillares): sin tablones, con el fondo
## negro y el arco de ladrillo. Se entra con E (pieza `a_cueva` del mapa).
func _montar_tunel() -> void:
	var centro := Terreno3D.centro_de(CASILLA_TUNEL, ALTO)
	boca_tunel = Vector2((centro.x - origen.x) / ESCALA, (centro.z - origen.z) / ESCALA) + TutorialPlaza.BOCA_DESDE_CASILLA
	var bajo := _raiz_tf.find_child("MourindadeBaja", true, false) as Node3D
	TutorialPlaza.recortar(bajo, _raiz_tf, AABB(Vector3(20.0, -0.1, 9.08), Vector3(3.0, 3.16, 0.42)), true)
	# La prueba deja puesta la escalera (`--romper=tunel`) para ver que se entera.
	if not Engine.has_meta("tfu_dejar_escalera"):
		var cierre := _raiz_tf.find_child("MourindadeCierre", true, false) as Node3D
		TutorialPlaza.recortar(cierre, _raiz_tf, ESCALERA_TUNEL, true)
		_cortar_largueros(cierre, ESCALERA_TUNEL)
	var fondo := MeshInstance3D.new()
	fondo.name = "FondoDelTunel"
	var q := QuadMesh.new()
	q.size = Vector2(2.4, 2.7)
	fondo.mesh = q
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color(0.012, 0.01, 0.014)
	fondo.material_override = m
	fondo.position = Vector3(boca_tunel.x, 1.35, boca_tunel.y - 0.1)
	_raiz_tf.add_child(fondo)
	var arco := (load("res://arte/piezas/arco_moura_ladrillo.tscn") as PackedScene).instantiate() as Node3D
	arco.name = "ArcoEntrada"
	arco.position = Vector3(boca_tunel.x, 0.0, boca_tunel.y + 0.35)
	_raiz_tf.add_child(arco)
	# Las barreras: fuera las del rincón (boca tapiada y extremo) y puestas las de la entrada.
	Comun.quitar_barreras(func(p: Vector2) -> bool:
		var en := (p - Vector2(origen.x, origen.z)) / ESCALA
		return en.x > 18.5 and en.y > PIE_TALUD_Z + 0.5 and en.y < boca_tunel.y + 2.4)
	var fin := EXTREMO_BAJO_X + METE
	_barrera(Vector2(boca_tunel.x - 1.7, PIE_TALUD_Z), Vector2(boca_tunel.x - 1.7, boca_tunel.y - 0.6), 0.0)
	_barrera(Vector2(boca_tunel.x - 1.7, boca_tunel.y - 1.0), Vector2(boca_tunel.x + 1.75, boca_tunel.y - 1.0), 0.0)
	_barrera(Vector2(boca_tunel.x + 1.75, boca_tunel.y - 1.0), Vector2(boca_tunel.x + 1.75, boca_tunel.y + 2.8), 0.0)
	_barrera(Vector2(fin, boca_tunel.y + 2.8), Vector2(boca_tunel.x + 1.75, boca_tunel.y + 2.8), 0.0)
	for lado: float in [-1.0, 1.0]:
		var pilar := Vector2(boca_tunel.x + lado * 1.4, boca_tunel.y + 0.35)
		_barrera(pilar, pilar, 0.15)
	var pista := PistaTunel.new()
	pista.name = "PistaTunel"
	pista.nivel_raiz = self
	add_child(pista)


## Los largueros y barandillas de esa escalera son piezas de una sola tirada hasta arriba: `recortar` (triángulos enteros) no los toca y
## seguirían cruzando el rincón. Lo que empieza dentro de la caja y sale de ella por el sur se corta por su cara sur y se queda lo de fuera.
func _cortar_largueros(raiz: Node3D, caja: AABB) -> void:
	for mi: MeshInstance3D in raiz.find_children("*", "MeshInstance3D", true, false):
		if mi.mesh == null:
			continue
		var t := _raiz_tf.global_transform.affine_inverse() * mi.global_transform
		if not (t * mi.mesh.get_aabb()).intersects(caja):
			continue
		var nueva := ArrayMesh.new()
		var cambiada := false
		for s in mi.mesh.get_surface_count():
			var a := mi.mesh.surface_get_arrays(s)
			var v: PackedVector3Array = t * (a[Mesh.ARRAY_VERTEX] as PackedVector3Array)
			var idx: PackedInt32Array = a[Mesh.ARRAY_INDEX]
			var queda := PackedInt32Array()
			for i in range(0, idx.size(), 3):
				var tri: Array[int] = [idx[i], idx[i + 1], idx[i + 2]]
				var c := AABB(v[tri[0]], Vector3.ZERO).expand(v[tri[1]]).expand(v[tri[2]])
				var es_suyo := c.position.x >= caja.position.x and c.end.x <= caja.end.x and c.position.z >= caja.position.z \
					and c.position.z < caja.end.z - 0.001 and c.position.y >= caja.position.y and c.position.y < caja.end.y
				if not es_suyo:
					queda.append_array(tri)
					continue
				cambiada = true
				# El polígono que queda al sur del corte, y en abanico.
				var poli: Array[int] = []
				for k in 3:
					var p := tri[k]
					var q := tri[(k + 1) % 3]
					var dp := v[p].z - caja.end.z
					var dq := v[q].z - caja.end.z
					if dp >= 0.0:
						poli.append(p)
					if (dp >= 0.0) != (dq >= 0.0):
						poli.append(_vertice_entre(a, p, q, dp / (dp - dq)))
						v.append(v[p].lerp(v[q], dp / (dp - dq)))
				for k in range(1, poli.size() - 1):
					queda.append_array([poli[0], poli[k], poli[k + 1]])
			a[Mesh.ARRAY_INDEX] = queda if not queda.is_empty() else PackedInt32Array([0, 0, 0])
			nueva.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
			nueva.surface_set_material(s, mi.mesh.surface_get_material(s))
		if cambiada:
			mi.mesh = nueva


## Añade a los datos de una superficie el vértice que hay a `k` de camino entre `p` y `q` y devuelve su índice.
func _vertice_entre(a: Array, p: int, q: int, k: float) -> int:
	var verts: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var n := verts.size()
	verts.append(verts[p].lerp(verts[q], k))
	a[Mesh.ARRAY_VERTEX] = verts
	if a[Mesh.ARRAY_NORMAL] != null:
		var normales: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
		normales.append(normales[p].lerp(normales[q], k).normalized())
		a[Mesh.ARRAY_NORMAL] = normales
	if a[Mesh.ARRAY_TANGENT] != null:
		var tangentes: PackedFloat32Array = a[Mesh.ARRAY_TANGENT]
		for j in 4:
			tangentes.append(tangentes[p * 4 + j])
		a[Mesh.ARRAY_TANGENT] = tangentes
	if a[Mesh.ARRAY_COLOR] != null:
		var colores: PackedColorArray = a[Mesh.ARRAY_COLOR]
		colores.append(colores[p].lerp(colores[q], k))
		a[Mesh.ARRAY_COLOR] = colores
	for cual: int in [Mesh.ARRAY_TEX_UV, Mesh.ARRAY_TEX_UV2]:
		if a[cual] != null:
			var uvs: PackedVector2Array = a[cual]
			uvs.append(uvs[p].lerp(uvs[q], k))
			a[cual] = uvs
	return n


func _montar_negro() -> void:
	var lienzo := CanvasLayer.new()
	lienzo.name = "Oscurecimiento"
	lienzo.layer = CAPA_NEGRO
	add_child(lienzo)
	negro = ColorRect.new()
	negro.color = Color(0, 0, 0, 1)
	negro.set_anchors_preset(Control.PRESET_FULL_RECT)
	negro.mouse_filter = Control.MOUSE_FILTER_IGNORE
	negro.modulate.a = 0.0
	lienzo.add_child(negro)


## El letrero de la E ante el túnel (la salida `modo=usar` no trae uno).
class PistaTunel extends Node:
	var nivel_raiz: Node

	func _ready() -> void:
		add_to_group(PistaProximidad.GRUPO)
		PistaProximidad.asegurar(get_tree())

	func accion_pista() -> String:
		var salida := nivel_raiz.find_child("a_cueva", true, false) as SalidaNivel3D
		if salida == null or Niveles.en_curso or not salida.cerca():
			return ""
		return TEXTO_TUNEL
