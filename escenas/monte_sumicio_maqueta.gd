extends Node3D

var suelo: GridMap:
	get:
		return $Nivel_MonteSumicio/Suelo
var porton: Node3D:
	get:
		return $Nivel_MonteSumicio/Piezas/Porton
var torre: Node3D:
	get:
		return $Nivel_MonteSumicio/Piezas/TorreVerde
var obrador: Node3D:
	get:
		return $Nivel_MonteSumicio/Piezas/Obrador
var inicio: Node3D:
	get:
		return $Nivel_MonteSumicio/Marcadores/InicioFraga
var guardia: Node3D:
	get:
		return $Nivel_MonteSumicio/Piezas/Porton/Guardia
var marimanta: Node3D:
	get:
		return $Nivel_MonteSumicio/Piezas/TorreVerde/Marimanta
var caco: Node3D:
	get:
		return $Nivel_MonteSumicio/Piezas/Obrador/Caco
var cofre: Node3D:
	get:
		return $Nivel_MonteSumicio/Piezas/TorreVerde/CofreUniforme
var escolta: Node3D:
	get:
		return $Nivel_MonteSumicio/Marcadores/Escolta

var _tope_anterior: int
var _montada := false
var _hojas: Array[Node3D] = []              ## bisagras de la cancela: izquierda y derecha
var _choque_puerta: StaticBody3D           ## el cuerpo de la cancela cerrada (se quita al abrir)
var _puerta_abierta := false
var _anillo := {}                           ## la empalizada: centro, radio, ángulo de la cancela y medio hueco (para la vegetación)
const Vegetacion = preload("res://escenas/monte_sumicio_vegetacion.gd")
const Atrezo = preload("res://escenas/monte_sumicio_atrezo.gd")


func montar() -> void:
	_tope_anterior = Jugador3D.tope_niveles_nivel
	Jugador3D.tope_niveles_nivel = 4             # 12/12: el cerro de la Torre está a planta 8 (4 niveles); se sube por la escalinata
	Jugador3D.sube_saltando_nivel = false       # 20/12 (MS-360): el pueblo ya se anda sin saltar (relieve de medio escalón por casilla y escalinata a la Torre); fuera la subida de un salto
	_montada = true
	var plantas: Dictionary[Vector2i, int] = {}
	for u in suelo.get_used_cells():
		var c := Terreno3D.celda_de(suelo.to_global(suelo.map_to_local(u)))
		plantas[c] = maxi(plantas.get(c, u.y), u.y)
	# Altura real de la cara de arriba (las losetas _MEDIA quedan más bajas que su planta).
	var arriba: Dictionary = {}
	var topes := PendientesSuelo3D.topes(suelo)
	for k in topes:
		var col: Vector2i = k
		var y_global := suelo.to_global(Vector3(suelo.map_to_local(Vector3i(col.x, 0, col.y)).x, float(topes[k][0]), suelo.map_to_local(Vector3i(col.x, 0, col.y)).z))
		arriba[Terreno3D.celda_de(y_global)] = y_global.y
	for c in plantas:
		var planta := plantas[c]
		var niveles := maxi(0, floori(planta * 0.5))
		Terreno3D.fijar_altura(c, niveles)
		var base := Terreno3D.alto_suelo + float(niveles) * Terreno3D.ALTO_NIVEL
		var realce: float = float(arriba[c]) - base if arriba.has(c) else (planta - niveles * 2) * suelo.cell_size.y
		if absf(realce) > 0.001:
			Terreno3D.realces_terreno[c] = realce
	_palloza_gremio()            # la quinta palloza, antes de medir la solidez y de tocar las bisagras
	_empalizada_circular()
	_solidos_por_malla()
	for casa in casas():
		bisagra(casa).position += Vector3(0.03, 0.0, -0.04)
	var entrada := SalidaNivel3D.EntradaNivel3D.new()
	entrada.preparar(celda(inicio), "desde_fraga", "n")
	get_parent().add_child(entrada)
	_salida_fraga()
	_salida_guardabosques()
	_camino_gondemunde()


## 19/12/2026 (Pablo: «enlaza el bosque 02 de forma natural con Monte Sumicio»): se llega SUBIENDO por el camino de tierra (desde_fraga, mirando al norte) y se vuelve
## BAJÁNDOLO: la fila de casillas al sur de InicioFraga es una salida que se pisa (antes era «[E] Volver a la Fraga» en mitad del camino). Lleva al Bosque 02 del que
## se vino (`destino_fraga`): el prototipo del 19/12 (su llegada `llegada_sumicio`, al final de la subida tras el portón de leño) o, si no, el de la ruta de la demo.
const DESTINO_FRAGA := "BosqueProto02:desde_proto02"      ## 16/12 (ruta de la demo): la vuelta a la Fraga por defecto (era Bosque_02:desde_sumicio)
const DESTINO_FRAGA_PROTOTIPO := "Bosque02Prototipo01:llegada_sumicio"
var salida_fraga: SalidaNivel3D = null

## El Bosque 02 al que se vuelve: el último nivel desde el que se viajó a Monte Sumicio, si es el prototipo del Bosque 02; si no (o tras cargar una partida dentro), el de la ruta.
static func destino_fraga() -> String:
	for i in range(Niveles.viajes.size() - 1, -1, -1):
		var v: Dictionary = Niveles.viajes[i]
		if String(v.get("a", "")) == "MonteSumicio":
			return DESTINO_FRAGA_PROTOTIPO if String(v.get("de", "")) == "Bosque02Prototipo01" else DESTINO_FRAGA
	return DESTINO_FRAGA


func _salida_fraga() -> void:
	var c0 := celda(inicio)
	var cs: Array = []
	for dx in [-1, 0, 1]:
		var c: Vector2i = c0 + Vector2i(dx, 1)
		if Terreno3D.en_mapa(c) and not Terreno3D.bloqueada(c):
			cs.append(c)
	if cs.is_empty():
		push_warning("MonteSumicio: no hay sitio para la bajada al Bosque 02 al sur de InicioFraga")
		return
	salida_fraga = SalidaNivel3D.new()
	salida_fraga.name = "a_fraga"
	salida_fraga.rotulo = "Bosque_02"
	salida_fraga.preparar(cs, destino_fraga(), SalidaNivel3D.MODO_PISAR, false, get_parent())
	get_parent().add_child(salida_fraga)
	_sembrar_vegetacion.call_deferred()      # con el suelo ya vestido (rampas) y la hierba del nivel creada


## 11/12/2026 (ruta de la demo, Niveles.RUTA_DEMO): la salida al Bosque del Guardabosques (BosqueCabana:desde_sumicio) y su entrada de vuelta (desde_guardabosques).
## Fuera de la empalizada, en el claro de llegada: la primera casilla llana y libre al este de InicioFraga (a GUARDABOSQUES_DESDE..+4 casillas). Se pisa (con losa y rótulo).
const GUARDABOSQUES_DESDE := 4
var celda_guardabosques := Vector2i(-1, -1)

func _salida_guardabosques() -> void:
	var c0 := celda(inicio)
	for dx in range(GUARDABOSQUES_DESDE, GUARDABOSQUES_DESDE + 5):
		var c := c0 + Vector2i(dx, 0)
		var lado := c - Vector2i(1, 0)
		if Terreno3D.en_mapa(c) and not Terreno3D.bloqueada(c) and not Terreno3D.bloqueada(lado) and Terreno3D.altura_en(c) == Terreno3D.altura_en(c0) \
				and Terreno3D.altura_en(lado) == Terreno3D.altura_en(c0) and not Terreno3D.es_agua(c):
			celda_guardabosques = c
			break
	if celda_guardabosques.x < 0:
		push_warning("MonteSumicio: no hay sitio para la salida al Guardabosques al este de InicioFraga")
		return
	var en := SalidaNivel3D.EntradaNivel3D.new()
	en.name = "desde_guardabosques"
	en.preparar(celda_guardabosques - Vector2i(1, 0), "desde_guardabosques", "o")
	get_parent().add_child(en)
	# 22/12/2026: el puesto del guardabosques se visita ANTES (desde el Bosque 02). La salida solo se pone mientras la ruta pase por ella (Niveles.RUTA_DEMO): si no, es una puerta al bosque
	# viejo con goblins, y por su cueva se saldría a Gondemunde. La entrada de arriba se queda: es la vuelta de BosqueCabana.
	if not Niveles.RUTA_DEMO.any(func(t: Array) -> bool: return String(t[0]) == HiloDemo.N_SUMICIO and String(t[1]) == "a_guardabosques"):
		return
	var sa := SalidaNivel3D.new()
	sa.name = "a_guardabosques"
	sa.rotulo = "Bosque_del_Guardabosques"
	sa.preparar([celda_guardabosques], "BosqueCabana:desde_sumicio", SalidaNivel3D.MODO_PISAR, true, get_parent())
	get_parent().add_child(sa)


## 22/12/2026 (hilo de la demo, hito 6): EL CAMINO DE GONDEMUNDE: una salida al este de la cancela, FUERA de la empalizada, que lleva a Ruinas_01 y solo existe
## con el agua en el libro (`abrir_camino_gondemunde`, que llama la visita al abrir el cofre legendario de Marimanta o al montar con el sello ya ganado). Sin ella no hay nodo de salida:
## no se pisa nada y el aviso del sitio (visita) dice que falta el agua. La entrada de vuelta (`desde_gondemunde`) existe siempre, para que Ruinas_01 pueda devolver aquí.
## La casilla se busca como la del Guardabosques (no se ha medido el mapa a mano): la más cercana a la cancela, al este y fuera del anillo, a la que se llega a pie desde InicioFraga.
const DESTINO_GONDEMUNDE := HiloDemo.N_RUINAS01 + ":" + HiloDemo.ENTRADA_DESDE_SUMICIO
const GONDEMUNDE_DESDE := 3          ## casillas al este de la cancela donde empieza la búsqueda
const GONDEMUNDE_HASTA := 12
const GONDEMUNDE_FILAS := 5          ## y hasta cuántas filas al sur de la cancela (fuera del anillo)
const ALCANCE_BUSQUEDA := 20000      ## casillas máximas de la inundación desde InicioFraga
var celda_gondemunde := Vector2i(-1, -1)
## 01/01/2027 · Lección de agua (solo con `LeccionAgua.activa`): el camino se va más al este, detrás de una línea de rocas con una peña en su único hueco.
const LeccionAgua = preload("res://nucleo/leccion_agua.gd")
const CELDA_PENA := Vector2i(15, 23)
const CELDA_GONDEMUNDE_LECCION := Vector2i(17, 23)
var salida_gondemunde: SalidaNivel3D = null


func _camino_gondemunde() -> void:
	var c_cancela := celda(porton)
	var a_pie := _alcanzables(celda(inicio))
	var centro: Vector3 = _anillo.get("centro", Vector3.ZERO)
	var radio: float = float(_anillo.get("radio", 0.0)) + Terreno3D.casilla
	for dx in range(GONDEMUNDE_DESDE, GONDEMUNDE_HASTA + 1):
		for dz in range(0, GONDEMUNDE_FILAS + 1):
			var c := c_cancela + Vector2i(dx, dz)
			var lado := c - Vector2i(1, 0)
			var p := punto(c)
			if not a_pie.has(c) or not a_pie.has(lado) or c == celda_guardabosques:
				continue
			if Vector2(p.x - centro.x, p.z - centro.z).length() < radio or Terreno3D.altura_en(c) != Terreno3D.altura_en(lado):
				continue
			celda_gondemunde = c
			# Se llega dos casillas al oeste, ya en el camino de tierra: en la de al lado Mid salía metida en una roca (captura de hoy).
			var llegada := lado - Vector2i(1, 0) if a_pie.has(lado - Vector2i(1, 0)) else lado
			var en := SalidaNivel3D.EntradaNivel3D.new()
			en.name = HiloDemo.ENTRADA_DESDE_GONDEMUNDE
			en.preparar(llegada, HiloDemo.ENTRADA_DESDE_GONDEMUNDE, "o")
			get_parent().add_child(en)
			if LeccionAgua.activa:
				celda_gondemunde = CELDA_GONDEMUNDE_LECCION      # la llegada se queda donde estaba, al oeste de la línea
			return
	push_warning("MonteSumicio: no hay sitio para el camino de Gondemunde al este de la cancela")


## Inundación de casillas pisables desde `origen` (sin puertas ni puzles; un nivel de diferencia como máximo entre vecinas).
func _alcanzables(origen: Vector2i) -> Dictionary:
	var vistas := {origen: true}
	var cola: Array[Vector2i] = [origen]
	while not cola.is_empty() and vistas.size() < ALCANCE_BUSQUEDA:
		var c: Vector2i = cola.pop_front()
		for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var n: Vector2i = c + d
			if vistas.has(n) or not Terreno3D.en_mapa(n) or Terreno3D.bloqueada(n) or Terreno3D.es_vacio(n) or Terreno3D.es_agua(n):
				continue
			if absi(Terreno3D.altura_en(n) - Terreno3D.altura_en(c)) > 1:
				continue
			vistas[n] = true
			cola.append(n)
	return vistas


## Abre el camino: pone la salida (al pisarla, Ruinas_01). Idempotente. false si no hay casilla o ya estaba.
func abrir_camino_gondemunde() -> bool:
	if celda_gondemunde.x < 0 or salida_gondemunde != null:
		return false
	salida_gondemunde = SalidaNivel3D.new()
	salida_gondemunde.name = "a_gondemunde"
	salida_gondemunde.rotulo = "Gondemunde"
	salida_gondemunde.preparar([celda_gondemunde], DESTINO_GONDEMUNDE, SalidaNivel3D.MODO_PISAR, true, get_parent())
	get_parent().add_child(salida_gondemunde)
	# Si la build acaba en Sumicio (HiloDemo.FIN_DE_LA_BUILD, así desde el 31/12), pisarla enseña el final en vez de viajar. Con los otros dos finales, no cambia nada.
	salida_gondemunde = FinDemo.sustituir_salida(salida_gondemunde, HiloDemo.FIN_SUMICIO) as SalidaNivel3D
	return true


## ¿Está `p` en la casilla del camino (o a una de distancia)? Para el aviso de «aún no».
func cerca_del_camino(p: Vector3) -> bool:
	if celda_gondemunde.x < 0:
		return false
	var c := Terreno3D.celda_de(p)
	var ante := CELDA_PENA if LeccionAgua.activa else celda_gondemunde
	return absi(c.x - ante.x) <= 1 and absi(c.y - ante.y) <= 1


## Hierba alta, rocas y matas al pie de la valla, de las casas y del empedrado (escenas/monte_sumicio_vegetacion.gd).
func _sembrar_vegetacion() -> void:
	var evitar: Array[Vector3] = [guardia.global_position, caco.global_position, cofre.global_position, inicio.global_position,
		marimanta.global_position, porton.global_position]
	for paso in escolta.get_children():
		evitar.append((paso as Node3D).global_position)
	if celda_guardabosques.x >= 0:
		evitar.append(punto(celda_guardabosques))       # 11/12: que no crezca nada encima de la salida al Guardabosques
	if celda_gondemunde.x >= 0:
		evitar.append(punto(celda_gondemunde))          # 22/12: ni encima del camino de Gondemunde
	if LeccionAgua.activa:
		for fila in range(21, 31):
			evitar.append(punto(Vector2i(CELDA_PENA.x, fila)))
	Vegetacion.sembrar(self, get_parent(), _anillo, casas(), torre, evitar)
	# 25/11: atrezo del pack «SH assets» (barriles, cajas, leña, cerámica, flores) junto a las casas y la valla (escenas/monte_sumicio_atrezo.gd).
	Atrezo.sembrar(self, get_parent(), _anillo, casas(), torre, obrador, evitar)


func _exit_tree() -> void:
	if _montada:
		Jugador3D.tope_niveles_nivel = _tope_anterior
		Jugador3D.sube_saltando_nivel = false


func casas() -> Array[Node3D]:
	# El orden asocia cada casa con su interior y mantiene las claves de los cofres: el gremio va QUINTO, detrás de la tienda, porque la
	# visita empareja `casas()[i]` con el hijo i de `Interiores` (escenas/PruebaMonteSumicio.tscn).
	var lista: Array[Node3D] = [$Nivel_MonteSumicio/Piezas/Pallozas/Iria, $Nivel_MonteSumicio/Piezas/Pallozas/Brais,
		$Nivel_MonteSumicio/Piezas/Pallozas/Sabela, $Nivel_MonteSumicio/Piezas/Pallozas/TiendaEste]
	var gremio := get_node_or_null("Nivel_MonteSumicio/Piezas/Pallozas/Gremio") as Node3D
	if gremio != null:
		lista.append(gremio)
	return lista


## 14/11: LA QUINTA PALLOZA, la del gremio del gorro verde (DISENO_INTERIORES_SUMICIO.md). Va en código y NO en Nivel_MonteSumicio.tscn
## para no tocar el nivel: misma malla que las otras cuatro (`palloza_brais_meshy.glb`, que ya trae dentro el nodo `Puerta` del que tira
## `bisagra`) y su mismo fondo de vano en penumbra, con las medidas copiadas de las de la escena.
const PALLOZA := preload("res://arte/meshy/piezas/palloza_brais_meshy.glb")
## Al sur del poblado, cerca de la cancela y apartada de las tres familias (Iria (5,6), Brais (7,9), Sabela (5,11)), la tienda (15,7),
## el obrador (15,12) y la torre (10,4). A 3,6 casillas de Sabela y de la cancela, que es la separación que guardan las demás.
const GREMIO_CELDA := Vector2i(8, 13)
const VANO_PALLOZA := Vector3(0.0, 0.64, 1.26)
const VANO_PALLOZA_TAM := Vector3(0.91, 1.32, 0.22)


func _palloza_gremio() -> Node3D:
	var pallozas := get_node("Nivel_MonteSumicio/Piezas/Pallozas") as Node3D
	var ya := pallozas.get_node_or_null("Gremio") as Node3D
	if ya != null:
		return ya
	var casa := Node3D.new()
	casa.name = "Gremio"
	pallozas.add_child(casa)
	casa.position = Terreno3D.centro_de(GREMIO_CELDA, Terreno3D.y_pies(GREMIO_CELDA))
	var modelo := PALLOZA.instantiate() as Node3D
	modelo.name = "Modelo"
	casa.add_child(modelo)
	# El vano en penumbra detrás de la puerta: al abrirse se ve el interior a oscuras, no el hueco de la malla.
	var vano := MeshInstance3D.new()
	vano.name = "FondoVano"
	var caja := BoxMesh.new()
	caja.size = VANO_PALLOZA_TAM
	vano.mesh = caja
	var negro := StandardMaterial3D.new()
	negro.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	negro.albedo_color = Color.BLACK
	vano.material_override = negro
	vano.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	casa.add_child(vano)
	vano.position = VANO_PALLOZA
	return casa


## Abre la cancela de la empalizada (el guardia deja pasar a Mid). `animado`: las dos hojas giran hacia dentro; sin animar (partida
## cargada con Mid ya admitida), quedan abiertas de golpe.
func abrir_porton(animado := false) -> void:
	_puerta_abierta = true
	if _choque_puerta != null:
		_choque_puerta.queue_free()
		_choque_puerta = null
		_rehacer_solidez()
	if _hojas.is_empty():
		porton.get_node("Bisagra").rotation.y = PI * 0.5      # sin la valla de Meshy: la caja de siempre
		return
	var giros := [-deg_to_rad(PUERTA_GIRO), deg_to_rad(PUERTA_GIRO)]      # izquierda y derecha, las dos hacia dentro (+Z local)
	if not animado:
		for i in range(_hojas.size()):
			_hojas[i].rotation.y = giros[i]
		return
	var t := create_tween().set_parallel()
	for i in range(_hojas.size()):
		# La derecha sale un pelín después: dos hojas empujadas a mano, no un mecanismo.
		t.tween_property(_hojas[i], "rotation:y", giros[i], PUERTA_TIEMPO).set_delay(PUERTA_RETARDO + 0.12 * i) \
			.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func porton_abierto() -> bool:
	return _puerta_abierta


## ¿Cierra la cancela el paso? Lo que vería el cuerpo de Mid (una esfera de su radio) en el centro del vano, a la altura de la cintura.
func cancela_cierra() -> bool:
	var cancela := find_child("Cancela", true, false) as Node3D
	if cancela == null:
		return false
	var q := PhysicsShapeQueryParameters3D.new()
	var bola := SphereShape3D.new()
	bola.radius = Terreno3D.FuenteSolidez.RADIO_CUERPO
	q.shape = bola
	q.collision_mask = Terreno3D.CAPA_SOLIDO
	q.transform = Transform3D(Basis(), cancela.global_position + Vector3.UP * 0.6)
	return not get_world_3d().direct_space_state.intersect_shape(q, 1).is_empty()


## La cancela ya no tiene cuerpo: en cuanto la física lo note, la fuente de solidez vuelve a medir las casillas (solo si ya manda la colisión
## real; antes de eso, `_activar_solidez_por_nodos` mide todo por primera vez).
func _rehacer_solidez() -> void:
	await get_tree().physics_frame
	await get_tree().physics_frame
	var f := Terreno3D.fuente as Terreno3D.FuenteNodos
	if f != null:
		f.reconstruir()


# ---------- Solidez por MALLA (14/11, Pablo: «cuando horneas el nivel las colisiones son por casilla; ponlas TODAS por malla, hay muchos
# muros invisibles») ----------
# Antes cada pieza marcada `bloquea_casilla` cerraba su casilla entera (2,3 u): la empalizada, el portón, los árboles, el obrador y la torre, y
# además unos tramos invisibles del cuadrado viejo junto al portón. Ahora cada una lleva un cuerpo en la capa de lo sólido medido sobre su
# modelo (ColisionPieza: la franja donde toca el cuerpo, con sus huecos), y Monte Sumicio usa la solidez por colisión real
# (monte_sumicio_mundo._activar_solidez_por_nodos). Hechizos, enemigos y rutas siguen viendo casillas (las que la forma cubre por el centro).
const TOPE_EDIFICIO := 1.0     ## los edificios chocan hasta la cintura de Mid: por encima, los aleros de paja y los balcones, que no son obstáculo
## Hueco de la puerta de la torre (x −0,70..0,63, cara en z ≈ 3,62; ver monte_sumicio_visita.HUECO_TORRE): una tabla de choque justo por dentro.
const PUERTA_TORRE_CHOQUE := Vector3(-0.035, 0.0, 3.50)
## El vano de esa puerta en planta (x, z, ancho, fondo), que se recorta de la malla antes de medirla: el marco de piedra sobresale casi 1 u y los
## cascos de los dos lados se unían por delante tapando la entrada (Mid se quedaba a 1,2 de la puerta y no podía cruzarla).
const VANO_TORRE := Rect2(-0.75, 2.6, 1.43, 2.5)


func _solidos_por_malla() -> void:
	var n := 0
	var sueltas: Array[String] = []
	for casa in casas():
		n += _cuerpo_de_modelo(casa, casa.get_node("Modelo"), "contorno", TOPE_EDIFICIO)
	n += _cuerpo_de_modelo(torre, torre.get_node("Modelo"), "contorno", TOPE_EDIFICIO, VANO_TORRE)
	var tabla := CollisionShape3D.new()
	var caja := BoxShape3D.new()
	caja.size = Vector3(1.4, 1.6, 0.2)
	tabla.shape = caja
	tabla.position = PUERTA_TORRE_CHOQUE + Vector3.UP * 0.8
	var cuerpo_torre := torre.get_node_or_null("Solido") as StaticBody3D
	if cuerpo_torre != null:
		cuerpo_torre.add_child(tabla)
	n += _cuerpo_de_modelo(obrador, obrador.get_node("Modelo"), "contorno", TOPE_EDIFICIO)
	# El resto de piezas marcadas: árboles (su tronco) y lo que se añada en el editor (su contorno). Los muros de ayuda de los edificios, los
	# tramos del cuadrado de la empalizada y el portón no: ya tienen su cuerpo (el edificio, el círculo, la cancela).
	for pieza in $Nivel_MonteSumicio/Piezas.find_children("*", "Node3D", true, false):
		if not pieza.has_meta("bloquea_casilla") or pieza == porton:
			continue
		var padre := pieza.get_parent()
		if padre == torre or padre == obrador or padre.name == "Empalizada" or padre.get_parent() == casas()[0].get_parent():
			continue
		var es_arbol := padre.name == "Arboles"
		var hecho := _cuerpo_de_modelo(pieza, pieza, "tronco" if es_arbol else "contorno", ColisionPieza.BANDA_MAX)
		# 11/12 (revisión A6): `arbol_sumicio` elige al azar una variante del pack (VarianteVegetal) y en alguna el modo «tronco» no
		# encuentra tronco: se prueba la franja baja y, si tampoco, un tronco cilíndrico como el del árbol original (no la casilla entera).
		if hecho == 0 and es_arbol:
			hecho = _cuerpo_de_modelo(pieza, pieza, "tronco_bajo", ColisionPieza.BANDA_MAX)
		if hecho == 0 and es_arbol:
			hecho = _tronco_cilindrico(pieza)
		if hecho == 0:
			Terreno3D.bloquear_celda_completa(celda(pieza))      # sin malla que medir: la casilla, como antes
			sueltas.append(String(pieza.name))
		n += hecho
	print("Monte Sumicio: %d cuerpos medidos sobre su malla%s" % [n, (" · por casilla (sin malla): %s" % ", ".join(sueltas)) if not sueltas.is_empty() else ""])


## Un cuerpo «Solido» (capa de lo sólido) en `pieza` con los cascos medidos sobre las mallas visibles de `malla` (la propia pieza o su «Modelo»).
## Los cascos van en el espacio de `pieza` con la base en su origen. Devuelve 1 si lo puso, 0 si no había nada que medir.
func _cuerpo_de_modelo(pieza: Node3D, malla: Node3D, modo: String, tope: float, vano := Rect2()) -> int:
	var tris := PackedVector3Array()
	if malla == pieza:
		for h in pieza.get_children():
			if h is Node3D and (h as Node3D).visible and not h.has_meta("bloquea_casilla"):
				tris.append_array(ColisionPieza._triangulos(h, Transform3D.IDENTITY))
	else:
		tris = ColisionPieza._triangulos(malla, Transform3D.IDENTITY)
	if vano.has_area():
		# Fuera los triángulos cuyo centro cae en el vano (en planta): así el hueco de la puerta separa los trozos de cada lado.
		var quedan := PackedVector3Array()
		for i in range(0, tris.size() - 2, 3):
			var m := (tris[i] + tris[i + 1] + tris[i + 2]) / 3.0
			if not vano.has_point(Vector2(m.x, m.z)):
				quedan.append_array([tris[i], tris[i + 1], tris[i + 2]])
		tris = quedan
	var lista := ColisionPieza.cascos_triangulos(tris, modo, ColisionPieza.BANDA_MIN, tope)
	if lista.is_empty():
		return 0
	var cuerpo := StaticBody3D.new()
	cuerpo.name = "Solido"
	cuerpo.collision_layer = Terreno3D.CAPA_SOLIDO
	cuerpo.collision_mask = 0
	cuerpo.add_to_group("bloquea")
	for nube in lista:
		var cs := CollisionShape3D.new()
		var sh := ConvexPolygonShape3D.new()
		sh.points = nube
		cs.shape = sh
		cuerpo.add_child(cs)
	pieza.add_child(cuerpo)
	return 1


## El tronco del `arbol_sumicio` original (cilindro de radio 0,24 en la base) como cuerpo sólido, para las variantes sin tronco medible.
func _tronco_cilindrico(pieza: Node3D) -> int:
	var cuerpo := StaticBody3D.new()
	cuerpo.name = "Solido"
	cuerpo.collision_layer = Terreno3D.CAPA_SOLIDO
	cuerpo.collision_mask = 0
	cuerpo.add_to_group("bloquea")
	var cs := CollisionShape3D.new()
	var cil := CylinderShape3D.new()
	cil.radius = 0.28
	cil.height = 2.2
	cs.shape = cil
	cs.position = Vector3.UP * 1.1
	cuerpo.add_child(cs)
	pieza.add_child(cuerpo)
	return 1


func bisagra(casa: Node3D) -> Node3D:
	# La Torre Verde lleva su puerta en el propio nodo (el modelo de Meshy es una sola malla); las pallozas, dentro del modelo.
	var propia := casa.get_node_or_null("Puerta") as Node3D
	return propia if propia != null else casa.get_node("Modelo/Puerta")


func mostrar_interiores(posicion: Vector3) -> void:
	# Meshy entrega la torre como una sola malla. Al cruzar el umbral se
	# descubre la sala de audiencia, que conserva sus propios muros.
	# 14/11: desde que la torre tiene su propia escena (InteriorTorre, se entra por la puerta animada) ya no se descubre la sala por dentro:
	# esconder el modelo al llegar al arco hacía desaparecer la torre delante de la puerta. La torre se ve siempre; sus muros de colisión, nunca.
	var dentro := false
	torre.get_node("Modelo").visible = not dentro
	for muro in torre.get_children():
		if muro.has_meta("bloquea_casilla"):
			muro.visible = dentro


## 14/11 (Pablo): la empalizada es CIRCULAR, como la planta de un castro. En el editor sigue siendo el cuadrado de tramos (fácil de
## mover); al montar, el círculo se inscribe en ese cuadrado: mismo centro, radio = medio lado. Los tramos del cuadrado se esconden y dejan
## de bloquear; bloquean las casillas que pisa el círculo.
## 14/11, 2.ª pasada (Pablo: «no me gusta cómo está integrada la valla; pon una puerta cerrada que se abra cuando el guardia te deje pasar»):
##   · el hueco sale del PORTÓN (Piezas/Porton): en su dirección desde el centro, PUERTA_ANCHO de vano más un poste a cada lado. Los paneles
##     se reparten a partes iguales por el resto del círculo y acaban justo en los postes (antes se saltaban paneles enteros y el hueco
##     quedaba con bordes al azar, con la caja del portón metida 1,4 m por dentro del círculo);
##   · sin escalones: cada panel se clava en el punto MÁS BAJO que pisa (nunca flota) y su punta sigue una línea suavizada a lo largo del
##     círculo (antes cada panel tomaba la altura de su casilla y saltaba al cambiar de casilla);
##   · sin la franja de sombra al pie (en los desniveles se metía en el suelo y dejaba cuñas claras); el travesaño de abajo queda enterrado;
##   · paneles algo solapados y alternos hacia dentro y hacia fuera, para que los travesaños no se corten entre panel y panel;
##   · la cancela: dos hojas de la misma valla modular de Meshy (valla_cancela) entre dos postes más altos (valla_esquina). Cerrada,
##     una caja invisible con su forma cierra el paso; `abrir_porton(true)` las gira hacia dentro.
const VALLA_PANEL := 1.15        # ancho de cada panel en el círculo (media casilla: curva suave con paneles planos)
const VALLA_ALTO := 2.5          # alto de la valla sobre el suelo
const VALLA_SOLAPE := 1.10       # cada panel, un 10 % más ancho que su trozo de círculo (los travesaños se montan, no se cortan)
const VALLA_HUNDIDO := 0.22      # cuánto se clava cada panel bajo el punto más bajo que pisa
const VALLA_SUAVIZADO := 3       # paneles a cada lado con los que se promedia la línea de las puntas
const VALLA_LADEO := 1.2         # grados de cabeceo al azar de cada panel (clavados a mano); 1 de cada 20, el doble
const PUERTA_ANCHO := 2.3        # vano de la cancela (una casilla: el camino)
const PUERTA_ALTO := 2.25        # alto de cada hoja
const PUERTA_GIRO := 86.0        # grados que gira cada hoja al abrirse, hacia dentro
const PUERTA_TIEMPO := 1.1       # segundos que tarda en abrirse
const PUERTA_RETARDO := 0.35     # el guardia habla y, un instante después, empuja
const POSTE_ANCHO := 0.62        # postes de la cancela (valla_esquina, más altos que la valla)
const POSTE_ALTO := 3.05
const VALLA_GROSOR := 0.3      ## grosor del choque de cada panel (las estacas miden ~0,25 de fondo)


func _empalizada_circular() -> void:
	var raiz := get_node_or_null("Nivel_MonteSumicio/Piezas/Empalizada") as Node3D
	if raiz == null or raiz.get_child_count() < 8:
		return
	var tramos: Array[Node3D] = []
	var celdas := {}
	var minimo := Vector2(INF, INF)
	var maximo := Vector2(-INF, -INF)
	for t in raiz.get_children():
		if t is Node3D and t.has_meta("bloquea_casilla"):
			tramos.append(t)
			var p: Vector3 = t.global_position
			minimo = Vector2(minf(minimo.x, p.x), minf(minimo.y, p.z))
			maximo = Vector2(maxf(maximo.x, p.x), maxf(maximo.y, p.z))
	var malla_a := _pieza_valla("tramo_a")
	var malla_b := _pieza_valla("tramo_b")
	if malla_a == null or malla_b == null:
		return
	var centro := (minimo + maximo) * 0.5
	var c3 := Vector3(centro.x, 0.0, centro.y)
	# Un poco más que medio lado: el círculo inscrito justo cortaba la forja del este.
	var lado := minf(maximo.x - minimo.x, maximo.y - minimo.y) * 0.5
	var radio := lado + Terreno3D.casilla * 0.6
	# Celdas del cuadrado que eran valla: las que faltan en su perímetro son huecos (el portón).
	for t in tramos:
		celdas[celda(t)] = t
	for t in tramos:
		t.visible = false
		# 14/11: los tramos del cuadrado ya no bloquean nada (antes los de junto al portón seguían cerrando su casilla, invisibles): el círculo
		# está cerrado por sus propios cuerpos y la cancela.
		t.remove_meta("bloquea_casilla")
	var curva := Node3D.new()
	curva.name = "EmpalizadaCircular"
	raiz.add_child(curva)
	# El hueco, en la dirección del portón. Los paneles van de poste a poste por el resto del círculo.
	var hacia := porton.global_position - c3
	var ang_puerta := atan2(hacia.x, -hacia.z)
	var medio_hueco := (PUERTA_ANCHO + POSTE_ANCHO) * 0.5 / radio        # del centro del vano al centro de cada poste
	var arco := TAU - 2.0 * medio_hueco
	var n := int(ceil(arco * radio / VALLA_PANEL))
	var paso := arco / float(n)
	var cuerda := 2.0 * radio * sin(paso * 0.5)
	var y_defecto := porton.global_position.y
	# Alturas: lo más bajo que pisa cada panel (sus dos extremos y el centro) y el suelo en su centro, para la línea de las puntas.
	var bajo := PackedFloat32Array()
	var medio := PackedFloat32Array()
	for i in range(n):
		var a := ang_puerta + medio_hueco + paso * (float(i) + 0.5)
		var m := INF
		for k: float in [-0.5, 0.0, 0.5]:
			m = minf(m, _suelo_en(_en_circulo(c3, radio, a + paso * k), y_defecto))
		bajo.append(m)
		medio.append(_suelo_en(_en_circulo(c3, radio, a), y_defecto))
	# La base también va suavizada (si no, los travesaños saltan donde cambia el suelo), pero nunca por encima de lo más bajo que pisa.
	var minimos := PackedFloat32Array()
	for i in range(n):
		var m := INF
		for j in range(maxi(0, i - 2), mini(n - 1, i + 2) + 1):
			m = minf(m, bajo[j])
		minimos.append(m)
	var rng := RandomNumberGenerator.new()
	rng.seed = 1411
	# 14/11: el choque de la valla, un cuerpo con una caja fina por panel (lo que se ve), no las casillas que pisa.
	var solido := StaticBody3D.new()
	solido.name = "SolidoValla"
	solido.collision_layer = Terreno3D.CAPA_SOLIDO
	solido.collision_mask = 0
	curva.add_child(solido)
	for i in range(n):
		var a := ang_puerta + medio_hueco + paso * (float(i) + 0.5)
		# Punta: el suelo medio de los vecinos (sin cruzar la cancela, que corta el anillo) más el alto de la valla.
		var suma := 0.0
		var suma_base := 0.0
		var cuenta := 0
		for j in range(maxi(0, i - VALLA_SUAVIZADO), mini(n - 1, i + VALLA_SUAVIZADO) + 1):
			suma += medio[j]
			suma_base += minimos[j]
			cuenta += 1
		var base := minf(bajo[i], suma_base / float(cuenta)) - VALLA_HUNDIDO
		var punta := maxf(suma / float(cuenta) + VALLA_ALTO, bajo[i] + VALLA_ALTO * 0.85)
		var p := _en_circulo(c3, radio, a)
		var fuera := (p - c3).normalized()
		p += fuera * (0.03 if i % 2 == 0 else -0.03)       # alternos: los solapes no parpadean
		p.y = base
		var malla: Mesh = malla_a if i % 2 == 0 else malla_b
		var bb := malla.get_aabb()
		var mi := MeshInstance3D.new()
		mi.mesh = malla
		mi.material_override = VallaMadera.material(malla)
		curva.add_child(mi)
		mi.global_position = p
		var ladeo := VALLA_LADEO * (2.0 if rng.randf() < 0.05 else 1.0)
		mi.rotation = Vector3(deg_to_rad(rng.randf_range(-ladeo, ladeo)), -a, deg_to_rad(rng.randf_range(-ladeo * 0.6, ladeo * 0.6)))   # la cara, tangente al círculo
		mi.scale = Vector3(cuerda * VALLA_SOLAPE / bb.size.x, (punta - base) / bb.size.y, VALLA_PANEL / bb.size.x)
		var alto_suelo_max := maxf(medio[i], bajo[i])
		for k: float in [-0.5, 0.5]:
			alto_suelo_max = maxf(alto_suelo_max, _suelo_en(_en_circulo(c3, radio, a + paso * k), y_defecto))
		_caja_solida(solido, Vector3(p.x, 0.0, p.z), -a, Vector2(cuerda, VALLA_GROSOR), bajo[i] - 0.1, alto_suelo_max + ColisionPieza.BANDA_MAX)
	_cancela(curva, c3, radio, ang_puerta, medio_hueco, y_defecto, solido)
	_anillo = {"centro": c3, "radio": radio, "puerta": ang_puerta, "medio_hueco": medio_hueco}
	print("Empalizada circular: centro %s, radio %.1f m, %d paneles, cancela a %.0f°" % [centro, radio, n, rad_to_deg(ang_puerta)])


## Los dos postes y las dos hojas de la cancela, en el hueco del círculo. Las hojas cuelgan de una bisagra cada una (`_hojas`):
## la de la izquierda (vista desde fuera, a la derecha) gira con Y negativa y la otra con Y positiva, las dos hacia dentro del castro.
func _cancela(padre: Node3D, c3: Vector3, radio: float, ang: float, medio_hueco: float, y_defecto: float, solido: StaticBody3D) -> void:
	var hoja := _pieza_valla("cancela")
	var poste := _pieza_valla("esquina")
	if hoja == null or poste == null:
		return
	var puerta := Node3D.new()
	puerta.name = "Cancela"
	padre.add_child(puerta)
	var p := _en_circulo(c3, radio, ang)
	p.y = _suelo_en(p, y_defecto)
	puerta.global_position = p
	puerta.rotation.y = -ang          # X local: a lo largo del círculo; +Z local: hacia dentro
	# Postes: en cada borde del vano, clavados como la valla y más altos que ella.
	var bp := poste.get_aabb()
	for lado: float in [-1.0, 1.0]:
		var a := ang + lado * medio_hueco
		var q := _en_circulo(c3, radio, a)
		var suelo := minf(_suelo_en(q, y_defecto), p.y)
		var mi := MeshInstance3D.new()
		mi.name = "Poste"
		mi.mesh = poste
		mi.material_override = VallaMadera.material(poste)
		padre.add_child(mi)
		mi.global_position = Vector3(q.x, suelo - VALLA_HUNDIDO, q.z)
		mi.rotation.y = -a
		mi.scale = Vector3(POSTE_ANCHO / bp.size.x, (POSTE_ALTO + VALLA_HUNDIDO) / bp.size.y, POSTE_ANCHO * 0.8 / bp.size.z)
		_caja_solida(solido, Vector3(q.x, 0.0, q.z), -a, Vector2(POSTE_ANCHO, POSTE_ANCHO * 0.8), suelo - 0.1, suelo + ColisionPieza.BANDA_MAX)
	# Hojas: el modelo trae los goznes a la izquierda (x mínima) y la cara buena hacia +Z; aquí la cara buena mira hacia fuera (−Z local).
	var bh := hoja.get_aabb()
	var media := PUERTA_ANCHO * 0.5
	var esc := Vector3((media + 0.02) / bh.size.x, PUERTA_ALTO / bh.size.y, VALLA_PANEL / bh.size.x)
	_hojas.clear()
	for lado: float in [-1.0, 1.0]:
		var bisagra := Node3D.new()
		bisagra.name = "BisagraIzquierda" if lado < 0.0 else "BisagraDerecha"
		puerta.add_child(bisagra)
		bisagra.position = Vector3(lado * media, 0.03, 0.0)
		var mi := MeshInstance3D.new()
		mi.name = "Hoja"
		mi.mesh = hoja
		mi.material_override = VallaMadera.material(hoja)
		bisagra.add_child(mi)
		mi.position = Vector3(-lado * media * 0.5, 0.0, 0.0)
		if lado < 0.0:
			mi.scale = Vector3(esc.x, esc.y, -esc.z)          # espejo en Z: goznes en la bisagra, cara buena hacia fuera
		else:
			mi.rotation.y = PI                               # media vuelta: goznes a la derecha, cara buena hacia fuera
			mi.scale = esc
		_hojas.append(bisagra)
	# La caja vieja del portón ya no se ve: la cancela la sustituye (el nodo sigue marcando el sitio y la casilla del guardia).
	porton.get_node("Bisagra").visible = false
	# Choque: un cuerpo propio con la forma de la cancela cerrada (se quita al abrir; `abrir_porton`).
	_choque_puerta = StaticBody3D.new()
	_choque_puerta.name = "SolidoCancela"
	_choque_puerta.collision_layer = Terreno3D.CAPA_SOLIDO
	_choque_puerta.collision_mask = 0
	padre.add_child(_choque_puerta)
	_caja_solida(_choque_puerta, Vector3(p.x, 0.0, p.z), -ang, Vector2(PUERTA_ANCHO, VALLA_GROSOR + 0.06), p.y - 0.1, p.y + ColisionPieza.BANDA_MAX)
	_puerta_abierta = false


## Una caja de choque en `cuerpo`: centrada en `en` (x, z), girada `giro` en Y, de `planta` (largo a lo largo, grosor) y de `y0` a `y1`.
static func _caja_solida(cuerpo: StaticBody3D, en: Vector3, giro: float, planta: Vector2, y0: float, y1: float) -> void:
	var cs := CollisionShape3D.new()
	var caja := BoxShape3D.new()
	caja.size = Vector3(planta.x, maxf(y1 - y0, 0.2), planta.y)
	cs.shape = caja
	cuerpo.add_child(cs)
	cs.global_transform = Transform3D(Basis(Vector3.UP, giro), Vector3(en.x, (y0 + y1) * 0.5, en.z))


static func _en_circulo(c3: Vector3, radio: float, a: float) -> Vector3:
	return Vector3(c3.x + sin(a) * radio, 0.0, c3.z - cos(a) * radio)


## Altura del suelo bajo `p` (la de su casilla); si no tiene sentido (fuera del mapa, vacío), `defecto`.
static func _suelo_en(p: Vector3, defecto: float) -> float:
	var y := Terreno3D.y_pies(Terreno3D.celda_de(p))
	return y if is_finite(y) and absf(y - defecto) < 4.0 else defecto


static func _pieza_valla(nombre: String) -> Mesh:
	var ruta := "res://arte/meshy/piezas/valla_%s.res" % nombre
	return load(ruta) if ResourceLoader.exists(ruta) else null


static func celda(nodo: Node3D) -> Vector2i:
	return Terreno3D.celda_de(nodo.global_position)


static func punto(c: Vector2i) -> Vector3:
	return Terreno3D.centro_de(c, Terreno3D.y_pies(c))
