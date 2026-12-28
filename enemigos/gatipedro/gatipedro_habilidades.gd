class_name GatipedroHabilidades
extends RefCounted
## Las travesuras del Gatipedro (27/12/2026, FICHA.md §4 y §5): goteo soporífero, lengüetazo, estornudo acuático, falsa pesadilla, alimentarse de la
## que duerme y beber. Aquí las condiciones y los efectos; el orden entre ellas lo pone el árbitro y los tiempos, la actuación por fotogramas.
## Todas se apagan con `Gatopedro3D.TRAVESURAS`; cada ataque tiene además su interruptor.

const F := preload("res://enemigos/gatipedro/gatipedro_fichas.gd")
const QUIMICA := preload("res://mundo/quimica_entorno_3d.gd")
const AGUA: RuneData = preload("res://nucleo/water_rune.tres")
const CINTAS := preload("res://presentacion/gatipedro_cintas_3d.gd")

var g: Gatopedro3D = null
var copia: GatipedroCopia = null
var gota: MeshInstance3D = null
var anillo: MeshInstance3D = null    ## borde muy tenue del radio mientras gotea
var aviso_goteo: AvisoAtaque3D = null
var gotas_formadas: int = 0          ## cuántas han caído (pruebas)
var impactos_mid: int = 0
var lametazos_dados: int = 0
var celdas_cono: Array = []          ## el último cono del estornudo
var fuga_real: Vector3 = Vector3.ZERO
var fuga_copia: Vector3 = Vector3.ZERO
var comiendo: float = 0.0
var bebiendo: bool = false

var _lengua: MeshInstance3D = null
var _aviso: AvisoAtaque3D = null
var _eje: Vector3 = Vector3.ZERO     ## dirección fijada del lengüetazo
var _calor_contado: int = 0
var _t_goteo: float = 0.0
var _t_fuera: float = 0.0
var _banda_goteo: int = 0
var _impacto: Vector3 = Vector3.ZERO
var _pesadilla_completa: bool = false
var _destino: Vector2i = Vector2i(-1, -1)   ## dónde beber


func _init(p_gato: Gatopedro3D) -> void:
	g = p_gato


func _libre(accion: String, activa: bool) -> bool:
	return Gatopedro3D.TRAVESURAS and activa and not g.muerto and float(g._recarga.get(accion, 0.0)) <= 0.0


## Lo que haya que quitar al salir de `accion`, por el motivo que sea.
func limpiar(accion: String) -> void:
	match accion:
		"goteo":
			g._recarga["goteo"] = F.GOTEO_RECARGA
			_borrar(gota)
			_borrar(anillo)
			if aviso_goteo != null and is_instance_valid(aviso_goteo):
				aviso_goteo.cancelar()
			aviso_goteo = null
			gota = null
			anillo = null
		"lenguetazo":
			_borrar(_lengua)
			_lengua = null
			if _aviso != null and is_instance_valid(_aviso):
				_aviso.cancelar()
			_aviso = null
		"pesadilla":
			if not _pesadilla_completa and copia != null and is_instance_valid(copia):
				copia.deshacer()
		"alimentacion":
			comiendo = 0.0
			bebiendo = false
			_destino = Vector2i(-1, -1)


func _borrar(n: Node) -> void:
	if n != null and is_instance_valid(n):
		n.queue_free()


func al_pose(secuencia: String, pose: Dictionary) -> void:
	var ev: String = String(pose["ev"])
	match secuencia:
		"goteo":
			_pose_goteo(ev)
		"lenguetazo":
			_pose_lengua(ev)
		"estornudo":
			if ev == "emite":
				_estornudar()
			elif ev == "alivio" and g.mundo != null and g.mundo.is_inside_tree():
				var frente := Vector3(g.mirada.x, 0.0, g.mirada.z).normalized()
				CINTAS.sacudida(g.mundo, punta_cuerno() + Vector3(0.0, -0.12, 0.0) + frente * 0.15, frente, Terreno3D.y_superficie(g.position))
		"pesadilla":
			if ev == "eriza" and g.mundo != null and g.mundo.is_inside_tree():
				CINTAS.volutas(g.mundo, g.position, g.mirada)
			elif ev == "separa":
				_separar()


func al_terminar(secuencia: String) -> void:
	if secuencia == "pesadilla":
		_pesadilla_completa = true


## La punta del cuerno: el punto del meta respecto al hueso `Head`; sin él, delante y encima de la cabeza.
## La punta del cuerno del modelo cuelga de la oreja izquierda y no de la cabeza (pesos medidos en el GLB el 28/12): con las orejas atrás se dobla,
## y calcularla solo con `Head` dejaba el agua naciendo en mitad del cuerno.
const PESOS_PUNTA: Dictionary = {"Ear4.L": 0.316, "Ear3.L": 0.288, "Ear2.L": 0.23, "Ear1.L": 0.166}

func punta_cuerno() -> Vector3:
	var local: Variant = F.punta_cuerno()
	if local is Vector3 and g.pj != null and g.pj.is_inside_tree():
		var sks: Array[Node] = g.pj.find_children("*", "Skeleton3D", true, false)
		if not sks.is_empty():
			var sk: Skeleton3D = sks[0] as Skeleton3D
			var i: int = sk.find_bone("Head")
			if i >= 0:
				var reposo: Vector3 = sk.get_bone_global_rest(i) * (local as Vector3)
				var p := Vector3.ZERO
				for hueso in PESOS_PUNTA:
					var b: int = sk.find_bone(hueso)
					if b < 0:
						return sk.global_transform * (sk.get_bone_global_pose(i) * (local as Vector3))
					p += float(PESOS_PUNTA[hueso]) * (sk.get_bone_global_pose(b) * (sk.get_bone_global_rest(b).affine_inverse() * reposo))
				return sk.global_transform * p
	var frente := Vector3(g.mirada.x, 0.0, g.mirada.z).normalized()
	return g.position + frente * 0.4 + Vector3(0.0, 0.78, 0.0)


# ---------------------------------------------------------------------------------------------------------------------
#  Goteo soporífero
# ---------------------------------------------------------------------------------------------------------------------
func intentar_goteo() -> bool:
	if not _libre("goteo", Gatopedro3D.GOTEO_ACTIVO) or g.miedo >= F.GOTEO_MIEDO_MAXIMO or g.hambre < F.HAMBRE_ACECHO or g.agua < F.GOTEO_COSTE_AGUA:
		return false
	if not g._hay_mid() or not g._ve_ahora or g._dist(g.jugador.position) > F.GOTEO_RADIO + 0.05 or SomnolenciaMid.duerme(g.jugador):
		return false
	return g.arbitro.pedir("goteo", _iniciar_goteo, g._limpiar.bind("goteo"))


func _iniciar_goteo() -> void:
	_t_goteo = 0.0
	_t_fuera = 0.0
	_banda_goteo = g.necesidades.banda()
	gotas_formadas = 0
	g._cambiar_estado("gotea")
	var d: Vector3 = g.jugador.position - g.position
	d.y = 0.0
	if d.length() > 0.05:
		g.mirada = d.normalized()
		g.pj.mirar(g.mirada, 0.1)
	g.actuacion.reproducir("goteo")
	# El segundo de preparación lo enseña el aviso de tinta del juego; después queda solo un borde muy tenue.
	aviso_goteo = AvisoAtaque3D.circulo(g.mundo, g.position + g.mirada * 0.4, F.GOTEO_RADIO, 1.0, g)
	aviso_goteo.ventana = 0.05
	anillo = GatipedroEfectos3D.anillo(g.mundo, g.position + g.mirada * 0.4, F.GOTEO_RADIO)
	anillo.visible = false
	if anillo.is_inside_tree():
		anillo.create_tween().tween_callback(anillo.show).set_delay(1.0)
	PlayLog.event("gatipedro_habilidad", {"accion": "goteo"})


func paso_goteo(delta: float) -> void:
	_t_goteo += delta
	var lejos: bool = not g._hay_mid() or g._dist(g.jugador.position) > F.GOTEO_RADIO
	_t_fuera = _t_fuera + delta if lejos else 0.0
	if _t_fuera > F.GOTEO_FUERA_S or g.necesidades.banda() > _banda_goteo or SomnolenciaMid.duerme(g.jugador):
		g.actuacion.cancelar()
		g.arbitro.acabar("goteo")
		return
	if not lejos:
		var s: SomnolenciaMid = SomnolenciaMid.de(g.jugador, true)
		s.en_goteo()
	if _t_goteo >= F.GOTEO_MAXIMO_BUCLE + 0.02:
		g.actuacion.salir()
	if gota != null and is_instance_valid(gota) and g.actuacion.activa() and g.actuacion.fotograma >= 41 and g.actuacion.fotograma <= 48:
		var k: float = clampf(float(g.actuacion.fotograma - 41) / 8.0, 0.0, 1.0)
		gota.position = punta_cuerno().lerp(_impacto, k * k)


func _pose_goteo(ev: String) -> void:
	match ev:
		"forma_gota":
			_borrar(gota)
			gota = null
			if g.agua < F.GOTEO_COSTE_AGUA:
				g.actuacion.cancelar()
				g.arbitro.acabar("goteo")
				return
			gota = GatipedroEfectos3D.gota(g.mundo, punta_cuerno())
			Sfx3D.play(g, "agua_carga")
		"gota_cae":
			g.agua -= F.GOTEO_COSTE_AGUA
			gotas_formadas += 1
			var p: Vector3 = punta_cuerno()
			_impacto = Vector3(p.x, Terreno3D.y_superficie(p) + 0.04, p.z)
		"gota_impacto":
			_borrar(gota)
			gota = null
			Sfx3D.play(g, "chapoteo")
			GatipedroEfectos3D.impacto(g.mundo, _impacto, F.GOTEO_RADIO)      # en el mismo instante en que toca el suelo
			if g._hay_mid():
				var d: Vector3 = g.jugador.position - _impacto
				d.y = 0.0
				if d.length() <= F.GOTEO_RADIO:
					impactos_mid += 1
					SomnolenciaMid.de(g.jugador, true).sumar(F.GOTEO_SOMNOLENCIA_MID)


# ---------------------------------------------------------------------------------------------------------------------
#  Lengüetazo
# ---------------------------------------------------------------------------------------------------------------------
## La ventana en tiempo real: apuntando (`modo_lanzar`, el mundo va lento pero corre) y el conjuro antes de salir (`conjurando`).
func mid_prepara() -> bool:
	var l: Lanzador3D = g.lanz
	return l != null and is_instance_valid(l) and (l.modo_lanzar or l.conjurando)


func intentar_lenguetazo() -> bool:
	if not _libre("lenguetazo", Gatopedro3D.LENGUETAZO_ACTIVO) or g.necesidades.banda() != F.BANDA_DEFENSA:
		return false
	if not mid_prepara() or not g._hay_mid() or not g._ve_ahora or g._dist(g.jugador.position) > F.LENGUETAZO_ALCANCE:
		return false
	if not g.arbitro.pedir("lenguetazo", _iniciar_lengua, g._limpiar.bind("lenguetazo")):
		return false
	g._recarga["lenguetazo"] = F.LENGUETAZO_RECARGA
	return true


func _iniciar_lengua() -> void:
	g._cambiar_estado("lenguetazo")
	_apuntar_lengua()
	g.actuacion.reproducir("lenguetazo", 1, false)
	PlayLog.event("gatipedro_habilidad", {"accion": "lenguetazo"})


## Hasta dónde se deja estirar la lengua de la malla (u desde el gato): hasta la jugadora si está en su camino; si no, hasta donde la corte el mundo.
func largo_lengua() -> float:
	var largo: float = F.LENGUETAZO_ALCANCE
	var fin: Vector3 = AvisoAtaque3D.fin_de_vuelo(g.position + Vector3(0, 0.45, 0), g.position + _eje * largo + Vector3(0, 0.45, 0), g.lanz)
	largo = Vector2(fin.x - g.position.x, fin.z - g.position.z).length()
	if g._hay_mid():
		var rel: Vector3 = g.jugador.position - g.position
		rel.y = 0.0
		var delante: float = rel.dot(_eje)
		if delante > 0.0 and (rel - _eje * delante).length() <= F.LENGUETAZO_MEDIO_ANCHO:
			largo = minf(largo, delante)
	return largo


func _apuntar_lengua() -> void:
	var d: Vector3 = g.jugador.position - g.position
	d.y = 0.0
	if d.length() > 0.05:
		_eje = d.normalized()
		g.mirada = _eje
		g.pj.mirar(_eje, 0.05)


func _pose_lengua(ev: String) -> void:
	match ev:
		"apunta":
			_aviso_lengua(10.0 / F.FPS)
		"agazapa":
			if g._hay_mid():
				_apuntar_lengua()            # la dirección queda fijada aquí: de lado ya no la sigue
			_aviso_lengua(6.0 / F.FPS)
		"contacto":
			_contacto_lengua()
		"retroceso":
			_borrar(_lengua)
			_lengua = null


func _aviso_lengua(t: float) -> void:
	if _aviso != null and is_instance_valid(_aviso):
		_aviso.cancelar()
	# Franja del ancho que hiere (el parámetro es la MITAD del ancho) y sin ventana blanca: el aviso dura menos que la ventana de serie.
	_aviso = AvisoAtaque3D.rectangulo(g.mundo, g.position, _eje, F.LENGUETAZO_ALCANCE, F.LENGUETAZO_MEDIO_ANCHO, t, g, 0.0)
	_aviso.ventana = 0.04


func _contacto_lengua() -> void:
	var boca: Vector3 = g.position + _eje * 0.25 + Vector3(0, 0.45, 0)
	var fin: Vector3 = AvisoAtaque3D.fin_de_vuelo(boca, boca + _eje * F.LENGUETAZO_ALCANCE, g.lanz)
	var hasta: float = Vector2(fin.x - g.position.x, fin.z - g.position.z).length()
	_borrar(_lengua)
	_lengua = null
	if g.actuacion.usa_reserva:          # con el clip del modelo la lengua ya es suya (llega a 1,95 u)
		_lengua = GatipedroEfectos3D.lengua(g.mundo, boca, Vector3(fin.x, g.position.y + 0.35, fin.z))
	if _aviso != null and is_instance_valid(_aviso):
		_aviso.cancelar()                    # en el contacto ya no hay nada que avisar: sin destello
	_aviso = null
	# Lo que toca por el camino: sal (la espanta) y calor (la asusta).
	var sal: Vector2i = Vector2i(-1, -1)
	var calor: bool = false
	var fuego: Dictionary = g._fuego_aqui()
	var s: float = 0.4
	while s <= hasta + 0.001:
		var c: Vector2i = Terreno3D.celda_de(g.position + _eje * s)
		if sal.x < 0 and SalNivel.hay_seca(g.get_tree(), c):
			sal = c
		for f in fuego:
			if int(fuego[f]) >= Combate3D.FUEGO_PELIGRO and maxi(absi(f.x - c.x), absi(f.y - c.y)) <= F.LENGUETAZO_CALOR_CASILLAS:
				calor = true
		s += 0.3
	if calor:
		_calor_contado += 1
		g.necesidades.sumar_miedo("llama_pequena", "lengua_calor:%d" % _calor_contado)
		g.necesidades.olvidar("lengua_calor:%d" % _calor_contado)
	if sal.x >= 0:
		if g._sal_sitios.has(sal):               # ya la conoce: recoge la lengua sin más susto
			Sfx3D.play(g, "chapoteo")
			PlayLog.event("gatipedro_rechaza_sal", {"celda": [sal.x, sal.y], "lengua": true})
		else:
			g.tocar_sal(false, sal)
		return
	if not g._hay_mid():
		return
	var rel: Vector3 = g.jugador.position - g.position
	rel.y = 0.0
	var largo: float = rel.dot(_eje)
	var lado: float = (rel - _eje * largo).length()
	if largo <= 0.0 or largo > F.LENGUETAZO_ALCANCE or lado > F.LENGUETAZO_MEDIO_ANCHO or largo > hasta + 0.3:
		return                                                    # esquivado, o el primer obstáculo la cortó antes
	if not Terreno3D.linea_libre(g.position, g.jugador.position) or g.jugador.guardia_alzada():
		return
	lametazos_dados += 1
	if g.lanz != null and is_instance_valid(g.lanz):
		if not g.lanz.cancelar_conjuro() and g.lanz.modo_lanzar:
			g.lanz.call("_cancelar_modo")
	SomnolenciaMid.de(g.jugador, true).bloquear_lanzar(F.LENGUETAZO_CORTE)
	Sfx3D.play(g, "chapoteo")
	PlayLog.event("gatipedro_lengua_corta")


# ---------------------------------------------------------------------------------------------------------------------
#  Estornudo acuático
# ---------------------------------------------------------------------------------------------------------------------
func intentar_estornudo(objetivo: Vector3) -> bool:
	if not _libre("estornudo", Gatopedro3D.ESTORNUDO_ACTIVO):
		return false
	if g.miedo >= F.ESTORNUDO_MIEDO_MAXIMO or g.agua < F.ESTORNUDO_COSTE_AGUA or g._t_sin_impacto < F.ESTORNUDO_SIN_IMPACTO_S:
		return false
	var d: Vector3 = objetivo - g.position
	d.y = 0.0
	if g._fuego_cerca < 1 or g._fuego_cerca >= F.CASILLAS_MURO_FUEGO or d.length() > F.ESTORNUDO_ALCANCE or d.length() < 0.05:
		return false
	if not g.arbitro.pedir("estornudo", _iniciar_estornudo.bind(d.normalized()), g._limpiar.bind("estornudo")):
		return false
	g._recarga["estornudo"] = F.ESTORNUDO_RECARGA
	return true


## Para abrirse paso entre la sal estando acorralado: sin las condiciones de la llama pequeña, solo agua y recarga.
func puede_estornudar_sal() -> bool:
	return _libre("estornudo", Gatopedro3D.ESTORNUDO_ACTIVO) and g.agua >= F.ESTORNUDO_COSTE_AGUA


func intentar_estornudo_sal(objetivo: Vector3) -> bool:
	if not puede_estornudar_sal():
		return false
	var d: Vector3 = objetivo - g.position
	d.y = 0.0
	if d.length() > F.ESTORNUDO_ALCANCE or d.length() < 0.05:
		return false
	g.arbitro.acabar("huida")                    # es su salida: deja de huir para estornudar (un impacto o más sal lo cortan)
	if not g.arbitro.pedir("estornudo", _iniciar_estornudo.bind(d.normalized()), g._limpiar.bind("estornudo")):
		return false
	g._recarga["estornudo"] = F.ESTORNUDO_RECARGA
	return true


func _iniciar_estornudo(dir: Vector3) -> void:
	_eje = dir
	g.mirada = dir
	g.pj.mirar(dir, 0.05)
	g._cambiar_estado("estornudo")
	g.actuacion.reproducir("estornudo", 1, false)
	PlayLog.event("gatipedro_habilidad", {"accion": "estornudo"})


## Las casillas que moja el cono (35°, 3 u) hacia `dir`.
func cono(dir: Vector3) -> Array:
	var r: Array = []
	var c0: Vector2i = Terreno3D.celda_de(g.position)
	var n: int = int(ceil(F.ESTORNUDO_ALCANCE / Terreno3D.casilla)) + 1
	for dy in range(-n, n + 1):
		for dx in range(-n, n + 1):
			var c: Vector2i = c0 + Vector2i(dx, dy)
			if not Terreno3D.en_mapa(c):
				continue
			var p: Vector3 = Terreno3D.centro_de(c, g.position.y)
			var v: Vector3 = p - g.position
			v.y = 0.0
			var d: float = v.length()
			if d < 0.3 or d > F.ESTORNUDO_ALCANCE + 0.6:
				continue
			var margen: float = atan(0.8 / d)                     # la casilla tiene su ancho
			if absf(v.normalized().angle_to(dir)) > deg_to_rad(F.ESTORNUDO_CONO_GRADOS * 0.5) + margen:
				continue
			# 27/12: un brasero tapa su propia casilla y el chorro no llegaba a apagarlo: si lo que corta la vista es el objeto ardiendo de ESA
			# casilla, vale con llegar hasta su cara.
			if Terreno3D.linea_libre(g.position, p) or (_arde_en(c) and Terreno3D.linea_libre(g.position, p - v.normalized() * Terreno3D.casilla * 0.75)):
				r.append(c)
	return r


## Lo que arde dentro de `celdas` (braseros, fogatas, setos, cajas), lo más cercano primero.
func _ardiendo_en(celdas: Array) -> Array:
	var r: Array = []
	for grupo in [Reactivo3D.GRUPO_REACTIVO, "reactivo3d"]:
		for n in g.get_tree().get_nodes_in_group(grupo):
			if n is Node3D and n.has_method("esta_ardiendo") and not r.has(n) and n.esta_ardiendo() and celdas.has(Terreno3D.celda_de((n as Node3D).global_position)):
				r.append(n)
	r.sort_custom(func(a: Node3D, b: Node3D) -> bool: return a.global_position.distance_squared_to(g.position) < b.global_position.distance_squared_to(g.position))
	return r


func _arde_en(c: Vector2i) -> bool:
	for n in g.get_tree().get_nodes_in_group(Reactivo3D.GRUPO_REACTIVO):
		var o: Reactivo3D = n as Reactivo3D
		if o != null and o.is_inside_tree() and o.esta_ardiendo() and Terreno3D.celda_de(o.global_position) == c:
			return true
	return false


func _estornudar() -> void:
	g.agua -= F.ESTORNUDO_COSTE_AGUA
	celdas_cono = cono(_eje)
	var hechizo: Hechizo = Hechizo.construir(AGUA, {})
	var ardian: Array = _ardiendo_en(celdas_cono)          # antes de mojar: hacia allí va el chorro
	var suelo: float = Terreno3D.y_superficie(g.position)
	var destino: Vector3 = g.position + _eje * F.ESTORNUDO_ALCANCE * 0.85
	destino.y = Terreno3D.y_superficie(destino) + 0.06
	if not ardian.is_empty():
		var llama: Node3D = ardian[0]
		destino = llama.call("punto_activacion") if llama.has_method("punto_activacion") else llama.global_position + Vector3(0.0, 0.3, 0.0)
	# 28/12: donde el gato apaga una llama no salen las bocanadas de vapor del juego, sino UN hilo de humo (solo se ve; lo que moja no cambia).
	var antes: bool = CalidadPresentacion.sin_vapor
	CalidadPresentacion.sin_vapor = true
	for c in celdas_cono:
		if Terreno3D.estados != null:
			Terreno3D.estados.aplicar(c, "agua")
	QUIMICA.mojar(g.get_tree(), celdas_cono, g.position, AGUA, hechizo, g)
	CalidadPresentacion.sin_vapor = antes
	if g.mundo != null and g.mundo.is_inside_tree():
		CINTAS.chorro(g.mundo, punta_cuerno, destino, suelo)
		if ardian.is_empty():
			GatipedroEfectos3D.onda(g.mundo, destino, 0.55)
		var hilo: bool = false
		for o in ardian:
			if not is_instance_valid(o) or o.esta_ardiendo():
				continue
			for h in (o as Node).find_children("HumoFinal", "", true, false):
				h.queue_free()                              # la llama que muere soltaba además sus bocanadas pardas
			if not hilo:
				hilo = true
				CINTAS.hilo_humo(g.mundo, destino)
	if g._hay_mid():
		var v: Vector3 = g.jugador.position - g.position
		v.y = 0.0
		if v.length() <= F.ESTORNUDO_ALCANCE and absf(v.normalized().angle_to(_eje)) <= deg_to_rad(F.ESTORNUDO_CONO_GRADOS * 0.5) \
				and Terreno3D.linea_libre(g.position, g.jugador.position):
			g.jugador.aplicar_estado("agua", F.ESTORNUDO_MOJA_MID_S)      # mojada, sin daño
	Combate3D.olvidar_fuego()
	Sfx3D.play(g, "agua_impacto")


# ---------------------------------------------------------------------------------------------------------------------
#  Falsa pesadilla
# ---------------------------------------------------------------------------------------------------------------------
## Dos huidas válidas y separadas al menos PESADILLA_SEPARACION_GRADOS ([] si no las hay).
func dos_rutas() -> Array:
	var libres: Array = []
	var hacia_mid := Vector3.ZERO
	if g._hay_mid():
		hacia_mid = g.jugador.position - g.position
		hacia_mid.y = 0.0
		hacia_mid = hacia_mid.normalized()
	for i in range(12):
		var d: Vector3 = Vector3(1, 0, 0).rotated(Vector3.UP, TAU * float(i) / 12.0)
		if hacia_mid != Vector3.ZERO and d.angle_to(hacia_mid) < deg_to_rad(50.0):
			continue
		if g._puede_estar(g.position + d * F.LENGUA_APOYO_U * 2.0) and g._puede_estar(g.position + d * 2.3):
			libres.append(d)
	var mejor: Array = []
	var mejor_p: float = -INF
	# La copia no teme la sal: sus rumbos se miran sin ella y, si puede pasar por encima, lo prefiere (es la pista para distinguirlas).
	var de_copia: Dictionary = {}
	for i in range(12):
		var d: Vector3 = Vector3(1, 0, 0).rotated(Vector3.UP, TAU * float(i) / 12.0)
		if g.puede_pisar_copia(g.position, g.position + d * 2.3):
			var cruza: bool = SalNivel.hay_seca(g.get_tree(), Terreno3D.celda_de(g.position + d * 2.3))
			de_copia[d] = 1.5 if cruza else 0.0
	for a in libres:
		for b in de_copia:
			if (a as Vector3).angle_to(b) < deg_to_rad(F.PESADILLA_SEPARACION_GRADOS) - 0.01:
				continue
			var p: float = (a as Vector3).angle_to(b) - (a as Vector3).dot(hacia_mid) * 2.0 + float(de_copia[b])
			if p > mejor_p:
				mejor_p = p
				mejor = [a, b]
	return mejor


func intentar_pesadilla() -> bool:
	if not _libre("pesadilla", Gatopedro3D.PESADILLA_ACTIVA) or g.miedo <= F.PESADILLA_MIEDO_MINIMO \
			or g.necesidades.banda() == F.BANDA_PANICO or g.onirica < F.PESADILLA_COSTE_ONIRICA:
		return false
	var rutas: Array = dos_rutas()
	if rutas.is_empty():
		return false
	if not g.arbitro.pedir("pesadilla", _iniciar_pesadilla.bind(rutas), g._limpiar.bind("pesadilla")):
		return false
	g._recarga["pesadilla"] = F.PESADILLA_RECARGA
	return true


func _iniciar_pesadilla(rutas: Array) -> void:
	_pesadilla_completa = false
	fuga_real = rutas[0]
	fuga_copia = rutas[1]
	g._cambiar_estado("pesadilla")
	g.actuacion.reproducir("pesadilla", 1, false)
	PlayLog.event("gatipedro_habilidad", {"accion": "pesadilla"})


func _separar() -> void:
	if copia != null and is_instance_valid(copia):
		copia.deshacer()
	g.onirica -= F.PESADILLA_COSTE_ONIRICA
	copia = GatipedroCopia.crear(g, fuga_copia)


## La real huye en su dirección en las poses de fuga (43-54).
func paso_pesadilla(delta: float, vel: float) -> void:
	if g.actuacion.fotograma < 43:
		return
	g.mirada = fuga_real
	g._corriendo_ahora = true
	var v: float = F.PESADILLA_VEL * vel
	if g._mover_paso(fuga_real * v * delta):
		g.moviendo = 2
		g._vel_real = v
		g._rumbo = fuga_real
		g.pj.mirar(fuga_real, 0.05)


# ---------------------------------------------------------------------------------------------------------------------
#  Alimentarse de la que duerme y beber
# ---------------------------------------------------------------------------------------------------------------------
func alimentarse() -> bool:
	if not Gatopedro3D.TRAVESURAS or g.muerto or not g._hay_mid() or g.miedo >= F.GOTEO_MIEDO_MAXIMO:
		return false
	if not SomnolenciaMid.duerme(g.jugador) or g._dist(g.jugador.position) > F.ALIMENTO_DIST_MID or not Terreno3D.linea_libre(g.position, g.jugador.position):
		return false
	return g.arbitro.pedir("alimentacion", _iniciar_comida, g._limpiar.bind("alimentacion"))


func _iniciar_comida() -> void:
	bebiendo = false
	comiendo = 0.0
	g.actuacion.cancelar()
	g._cambiar_estado("se_alimenta")
	PlayLog.event("gatipedro_habilidad", {"accion": "alimentacion"})


## Busca la casilla mojada o el charco más cercano dentro de su radio y va a beber.
func intentar_beber() -> bool:
	if not Gatopedro3D.TRAVESURAS or g.muerto or g.agua >= F.AGUA_SEDIENTO or g.miedo >= F.MIEDO_MAX_ACECHO:
		return false
	var mejor := Vector2i(-1, -1)
	var mejor_d: float = INF
	var n: int = int(Gatopedro3D.RADIO_CASA / Terreno3D.casilla) + 1
	var casa_c: Vector2i = Terreno3D.celda_de(g.casa)
	for dy in range(-n, n + 1):
		for dx in range(-n, n + 1):
			var c: Vector2i = casa_c + Vector2i(dx, dy)
			if not Terreno3D.en_mapa(c) or not _hay_agua(c):
				continue
			var d: float = Vector2(float(c.x), float(c.y)).distance_to(Vector2(Terreno3D.celda_de(g.position)))
			if d < mejor_d and (c == Terreno3D.celda_de(g.position) or g._siguiente_hacia(c) != Vector2i(-1, -1)):
				mejor_d = d
				mejor = c
	if mejor.x < 0 or not g.arbitro.pedir("alimentacion", _iniciar_bebida.bind(mejor), g._limpiar.bind("alimentacion")):
		return false
	return true


func _hay_agua(c: Vector2i) -> bool:
	return Terreno3D.estados != null and Terreno3D.estados.tiene(c, EstadosSuelo3D.MOJADA)


func _iniciar_bebida(c: Vector2i) -> void:
	bebiendo = true
	_destino = c
	g.actuacion.cancelar()
	g._cambiar_estado("va_a_beber")


func paso_alimento(delta: float, vel: float) -> void:
	var meta_c: Vector2i
	var cerca: bool
	if bebiendo:
		if not g._sin_amenaza() or not _hay_agua(_destino):
			g.arbitro.acabar("alimentacion")
			return
		meta_c = _destino
		cerca = Terreno3D.celda_de(g.position) == _destino
	else:
		if comiendo <= 0.0 and not SomnolenciaMid.duerme(g.jugador):
			g.arbitro.acabar("alimentacion")
			return
		meta_c = Terreno3D.celda_de(g.jugador.position)
		cerca = g._dist(g.jugador.position) <= F.ALIMENTO_PASO
	if not cerca and comiendo <= 0.0:
		var destino: Vector3 = g.jugador.position if not bebiendo else Terreno3D.centro_de(meta_c, g.position.y)
		var sig: Vector2i = g._siguiente_hacia(meta_c)
		if sig != Vector2i(-1, -1) and sig != meta_c:
			destino = Terreno3D.centro_de(sig, g.position.y)
		var d: Vector3 = destino - g.position
		d.y = 0.0
		if d.length() < 0.05:
			return
		g.mirada = d.normalized()
		var v: float = F.VEL_ALIMENTO * vel
		if g._mover_paso(g.mirada * minf(v * delta, d.length())):
			g.moviendo = 1
			g._vel_real = v
		return
	if comiendo <= 0.0:
		g._cambiar_estado("bebe" if bebiendo else "se_alimenta")
		g.actuacion.cancelar()
		g.pj.jugar("eating")
	comiendo += delta
	if bebiendo:
		g.agua += F.AGUA_BEBIENDO_POR_S * delta
		if g.agua >= F.AGUA_HARTO:
			g.arbitro.acabar("alimentacion")
		return
	if comiendo >= F.ALIMENTO_S or not SomnolenciaMid.duerme(g.jugador):
		if comiendo >= F.ALIMENTO_MINIMO_S:
			g.hambre += F.ALIMENTO_HAMBRE
			g.onirica += F.ALIMENTO_ONIRICA
			g._t_confiado = F.CONFIADO_S
			PlayLog.event("gatipedro_alimentado")
		g.arbitro.acabar("alimentacion")
