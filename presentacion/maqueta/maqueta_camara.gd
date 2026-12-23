# Maqueta (prueba_test2), capa 11 de 12: API de camara (guion, encuadre, salas, zona muerta), cartografia, impactar_en e ir_a.
extends "res://presentacion/maqueta/maqueta_estado_suelo.gd"

## Teclas de la maqueta que siguen valiendo en los kits de demo (MS-75): zoom y giro de cámara.
const TECLAS_EN_DEMO: Array = [KEY_EQUAL, KEY_PLUS, KEY_KP_ADD, KEY_MINUS, KEY_KP_SUBTRACT, KEY_Z, KEY_C]

## Impactos de prueba (capturas y QA): [["fuego", Vector2i(12, 8)], ["agua", Vector2i(13, 8)], ...].
func impactar_en(lista: Array) -> void:
	_precalentando = false
	for e in lista:
		var punto: Vector3 = _centro_celda(e[1] as Vector2i, ALTO)
		_al_impactar(String(e[0]), punto)
		if _juego_aplica_estado():      # con Lanzador, el estado lo escribe `Lanzador3D.al_impactar`, que aquí no pasa: se hace como él
			Mundo3D.aplicar_accion(AccionElemental.nueva(String(e[0]), punto))

## Lleva a la chibi a una casilla (para pruebas y capturas).
func ir_a(c: Vector2i) -> void:
	if _jugador == null:
		return
	_jugador.position = _centro_celda(c, ALTO)
	_foco = _centro(_jugador)
	_camara_salto = true      # teletransporte: la cámara por sala se coloca sin suavizar
	if _hierba != null and not hierba_completa:
		_hierba.set_radio(clampi(ceili(_tam_camara * 0.95 / _hierba.lado_bloque) + 1, 2, 7))
		_hierba.actualizar(_jugador.position, true)

func _colocar_camara() -> void:
	var e: float = deg_to_rad(90.0 - _incl)
	var dir: Vector3 = (-Vector3(0.0, sin(e), cos(e))).rotated(Vector3.UP, deg_to_rad(_giro_cam))
	_camara.transform = Transform3D(Basis.looking_at(dir, Vector3.UP), _foco - dir * 40.0)
	if _guion_activo:
		_aplicar_guion()
		_camara.transform = Transform3D(Basis.looking_at(dir, Vector3.UP), _foco - dir * 40.0)
		return
	if _encuadrar_tambien():
		_camara.transform = Transform3D(Basis.looking_at(dir, Vector3.UP), _foco - dir * 40.0)
		return
	if camara_por_sala and _camara_sala_lista and _jugador != null:
		_confinar_camara_sala()
		_camara.transform = Transform3D(Basis.looking_at(dir, Vector3.UP), _foco - dir * 40.0)

## 1/12 (Pablo): pone la cámara guionizada: el foco va a `foco` y el zoom (`_camara.size`) a `zoom`, con suavizado exponencial `rapidez` (1/s). Se puede llamar cada vez que cambie el destino; la primera
## vez parte de donde está la cámara ahora. El ángulo no se toca.
func camara_guion(foco: Vector3, zoom: float, rapidez: float = RAPIDEZ_GUION) -> void:
	if not _guion_activo:
		_guion_activo = true
		_guion_foco_ahora = _foco
		_guion_zoom_ahora = _camara.size if _camara != null else _tam_camara
	_guion_foco = foco
	_guion_zoom = zoom
	_guion_rapidez = rapidez

## 1/12 (Pablo): suelta la cámara guionizada. El foco y el zoom de ESE momento pasan a `_encuadrar_tambien` / al seguimiento normal, que los llevan suavemente a su sitio (sin tirón).
func camara_guion_soltar() -> void:
	if not _guion_activo:
		return
	_guion_activo = false
	_foco = _guion_foco_ahora
	_foco_tambien = _guion_foco_ahora
	_zoom_tambien = _guion_zoom_ahora
	_zoom_vista = _guion_zoom_ahora

func camara_guion_activa() -> bool:
	return _guion_activo

## Un paso del guion (desde `_colocar_camara`): mismo suavizado exponencial que `_encuadrar_tambien`; manda sobre él y sobre el confinamiento por sala.
func _aplicar_guion() -> void:
	var dt: float = _dt_camara
	var inmediato: bool = _camara_salto or dt <= 0.0
	_camara_salto = false
	var k: float = 1.0 if inmediato else 1.0 - exp(-_guion_rapidez * dt)
	_guion_foco_ahora = _guion_foco_ahora.lerp(_guion_foco, k)
	_guion_zoom_ahora = lerpf(_guion_zoom_ahora, _guion_zoom, k)
	_foco = _guion_foco_ahora
	_foco_final = _foco
	_foco_tambien = _foco
	_zoom_tambien = _guion_zoom_ahora
	_zoom_vista = _guion_zoom_ahora
	_camara.size = _guion_zoom_ahora

## Que la cámara mantenga `n` en pantalla junto a la jugadora (ver `_camara_tambien`). Para jefes.
func camara_tambien_ver(n: Node3D) -> void:
	if n != null and not _camara_tambien.has(n):
		_camara_tambien.append(n)

func camara_dejar_de_ver(n: Node3D) -> void:
	_camara_tambien.erase(n)

## Encuadra a la jugadora y a los nodos de `_camara_tambien`. Devuelve true si ha colocado el foco (y entonces no se confina por sala).
func _encuadrar_tambien() -> bool:
	var vivos: Array[Node3D] = []
	for n in _camara_tambien:
		if is_instance_valid(n) and n.is_inside_tree() and n.visible:
			vivos.append(n)
	_camara_tambien = vivos
	var dt: float = _dt_camara
	var inmediato: bool = _camara_salto or dt <= 0.0
	if vivos.is_empty() or _jugador == null:
		if _zoom_tambien > 0.0:
			# Vuelta al zoom normal, poco a poco (el foco ya lo devuelve a la jugadora el seguimiento de `_process`).
			_zoom_tambien = lerpf(_zoom_tambien, _tam_camara, 1.0 - exp(-RAPIDEZ_TAMBIEN * dt)) if not inmediato else _tam_camara
			if absf(_zoom_tambien - _tam_camara) < 0.02:
				_zoom_tambien = -1.0
				_zoom_vista = -1.0
			_camara.size = _tam_camara if _zoom_tambien < 0.0 else _zoom_tambien
		return false
	_camara_salto = false
	var b: Basis = _camara.global_basis
	var der: Vector3 = b.x
	var arr: Vector3 = b.y
	var pts: Array[Vector3] = [_jugador.position, _jugador.position + Vector3(0.0, _jugador.alto_modelo() * _jugador.scale.y, 0.0)]
	for n in vivos:
		var alto: float = float(n.get_meta("alto_camara", ALTO_TAMBIEN))
		pts.append(n.global_position)
		pts.append(n.global_position + Vector3(0.0, alto, 0.0))
	var lo := Vector2(INF, INF)
	var hi := Vector2(-INF, -INF)
	for p in pts:
		var q := Vector2(p.dot(der), p.dot(arr))
		lo = lo.min(q)
		hi = hi.max(q)
	var vp: Vector2 = Vector2(get_viewport().get_visible_rect().size)
	var aspecto: float = vp.x / maxf(vp.y, 1.0)
	var util: float = 1.0 - 2.0 * MARGEN_TAMBIEN
	var tam: Vector2 = (hi - lo) / util
	var zoom_obj: float = maxf(tam.y, tam.x / aspecto) if _camara.keep_aspect == Camera3D.KEEP_HEIGHT else maxf(tam.x, tam.y * aspecto)
	zoom_obj = clampf(zoom_obj, _tam_camara, _tam_camara * ZOOM_TAMBIEN_MAX)
	var centro: Vector2 = (lo + hi) * 0.5
	var f_obj: Vector3 = _foco + der * (centro.x - _foco.dot(der)) + arr * (centro.y - _foco.dot(arr))
	if inmediato:
		_foco_tambien = f_obj
		_zoom_tambien = zoom_obj
	elif _zoom_tambien < 0.0:
		_foco_tambien = _foco              # al empezar a encuadrar, desde donde estaba la cámara (sin tirón)
		_zoom_tambien = _camara.size
	var k: float = 1.0 if inmediato else 1.0 - exp(-RAPIDEZ_TAMBIEN * dt)
	_foco_tambien = _foco_tambien.lerp(f_obj, k)
	_zoom_tambien = lerpf(_zoom_tambien, zoom_obj, k)
	_foco = _foco_tambien
	_foco_final = _foco
	_zoom_vista = _zoom_tambien
	_camara.size = _zoom_tambien
	return true

## 3/12/2026 (Pablo, tras jugar las ruinas: «me he perdido. Cartografía el mapa. Haz que la cámara siga a la jugadora, no veo los bordes, tengo
## que estar intuyendo»). En las RUINAS DE INTERIOR:
##   · la cámara SIGUE a la jugadora con su zoom normal: sin el confinamiento a la sala (que la frenaba en el borde y la acercaba en las salas pequeñas)
##     ni la zona muerta (que la dejaba atrás);
##   · el mapa del nivel se CARTOGRAFÍA al andar (Cartografia: lo que ve alrededor y la ruta pisada) y se ve con la tecla del mapa (M), sin el encargo
##     de Marimanta. Fuera de las ruinas de interior no cambia nada.
const CARTO_CADA: float = 0.25

var _t_carto: float = 0.0

func _ruinas_mapa_y_camara() -> void:
	Cartografia.libre = _interior()
	# 16/12/2026 (ruta de la demo): el bosque del encargo de Marimanta (Cartografia.NIVEL_ENCARGO) lleva su nodo, montado aquí y no en la escena para
	# que no se pierda si el generador rehace la escena del nivel.
	if nivel == Cartografia.NIVEL_ENCARGO and get_node_or_null("EncargoMarimanta") == null:
		var encargo := Node.new()
		encargo.name = "EncargoMarimanta"
		encargo.set_script(load("res://escenas/encargo_marimanta_bosque.gd"))
		add_child(encargo)
	# 23/12/2026 (hito 9): el objetivo escrito de Gondemunde, en la calle y en sus tres plantas. Aquí por lo mismo: a las escenas de casas, prisión y torre las reescribe montar_gondemunde.py.
	if HiloDemo.GONDEMUNDE_NIVELES.has(nivel) and get_node_or_null("HiloDemoNivel") == null:
		var hilo := Node.new()
		hilo.name = "HiloDemoNivel"
		hilo.set_script(load("res://escenas/hilo_demo_nivel.gd"))
		add_child(hilo)
	# 22/12/2026 (Pablo: «créalo de base para cuando Marimanta te da la habilidad»): el mapa se prepara en TODOS los niveles; solo se apunta desde que ella
	# lo enseña (Cartografia.desbloqueado). El bosque del encargo lo prepara y lo registra su propio nodo; en Monte Sumicio se sigue viendo la Fraga.
	if nivel in Cartografia.SIN_MAPA:
		if Cartografia.alto() == 0:
			Cartografia.preparar_desde_mapa(Cartografia.NIVEL_ENCARGO)
	elif nivel != Cartografia.NIVEL_ENCARGO and not Cartografia.preparar_desde_mapa(nivel):
		Cartografia.preparar(nivel, PackedStringArray())        # sin mapa de letras: la página lo dice, en vez de enseñar el del nivel anterior
	if estilo == "ruinas" and Cartografia.nivel == nivel:
		Cartografia.bioma = "ruinas"
	if not _interior():
		return
	camara_por_sala = false
	camara_zona_muerta = Vector2.ZERO

## 22/12: en cualquier nivel (antes, solo en las ruinas de interior). `Cartografia.nivel == nivel` evita apuntar en el mapa de otra zona (Monte Sumicio).
func _cartografiar_nivel(delta: float) -> void:
	if _jugador == null or Cartografia.nivel != nivel or nivel == Cartografia.NIVEL_ENCARGO or not Cartografia.desbloqueado():
		return
	_t_carto -= delta
	if _t_carto <= 0.0:
		_t_carto = CARTO_CADA
		Cartografia.registrar(Terreno3D.celda_de(_jugador.position))

## 20/11: lee las salas de cámara del mapa (líneas `; camara`) y coloca la cámara de golpe la primera vez.
func _montar_camara_salas() -> void:
	if not camara_por_sala or _camara == null:
		return
	_limites_mapa_cam = Rect2(Vector2.ZERO, Vector2(_ancho, _alto) * S).grow(-0.15)
	_limites_vista_cam = _limites_mapa_cam
	var ruta: String = HorneadorNivel.ruta_mapa(nivel)
	if ruta != "" and FileAccess.file_exists(ruta):
		_salas_camara = CamaraSalas.leer(FileAccess.get_file_as_string(ruta))
	_camara_sala_lista = true
	_camara_salto = true
	_colocar_camara()

## La sala de cámara donde está la jugadora (-1 = pasillo). Si se solapan, manda la última.
func sala_camara_actual() -> int:
	return _sala_camara

## El zoom que se ve ahora (el pedido o menos, en una sala pequeña).
func zoom_vista() -> float:
	return _zoom_vista if _zoom_vista > 0.0 else _tam_camara

func _confinar_camara_sala() -> void:
	var dt: float = _dt_camara
	var inmediato: bool = _camara_salto or dt <= 0.0
	_camara_salto = false
	# 1 · Sala: el límite pasa de una a otra (y al del mapa en los pasillos) suavemente.
	var celda: Vector2i = Terreno3D.celda_de(_jugador.position)
	var antes: int = _sala_camara
	_sala_camara = -1
	for i in range(_salas_camara.size() - 1, -1, -1):
		if _salas_camara[i].has_point(celda):
			_sala_camara = i
			break
	if antes != _sala_camara and not inmediato:
		_t_cruce_sala = 0.9
	_t_cruce_sala = maxf(_t_cruce_sala - dt, 0.0)
	var destino: Rect2 = CamaraSalas.rect_sala(_salas_camara[_sala_camara], S, _limites_mapa_cam) if _sala_camara >= 0 else _limites_mapa_cam
	var mezcla: float = 1.0 if inmediato else 1.0 - exp(-CamaraSalas.RAPIDEZ_LIMITE * dt)
	_limites_vista_cam = Rect2(_limites_vista_cam.position.lerp(destino.position, mezcla), _limites_vista_cam.size.lerp(destino.size, mezcla))
	# 2 · Zoom: el pedido, o el que cabe en la sala; se cambia poco a poco. En los pasillos se conserva el de la última sala.
	if _sala_camara >= 0 or _zoom_destino_sala < 0.0 or inmediato:
		_camara.size = _tam_camara
		_zoom_destino_sala = clampf(CamaraSalas.zoom_que_cabe(_camara, destino), CamaraSalas.ZOOM_MINIMO_SALA, _tam_camara)
	var zoom_obj: float = minf(_zoom_destino_sala, _tam_camara)
	if _zoom_vista <= 0.0 or inmediato:
		_zoom_vista = zoom_obj
		_vel_zoom[0] = 0.0
	else:
		_zoom_vista = CamaraSalas.paso_zoom(_zoom_vista, zoom_obj, _vel_zoom, dt)
	_camara.size = _zoom_vista
	if camara_encuadra_sala and _sala_camara >= 0:
		# La sala entera en pantalla y la cámara quieta: el zoom es el MENOR con el que el suelo que se ve cubre la sala en los dos ejes, y el foco, el que la centra.
		var v0: Rect2 = CamaraSalas.huella(_camara)
		if v0.size.x > 0.0 and v0.size.y > 0.0:
			_zoom_vista = _camara.size * maxf(destino.size.x / v0.size.x, destino.size.y / v0.size.y) * 1.02
			_camara.size = _zoom_vista
		var v1: Rect2 = CamaraSalas.huella_desde_foco(_camara, _foco, ALTO)
		_foco = Vector3(destino.get_center().x - v1.get_center().x, _foco.y, destino.get_center().y - v1.get_center().y)
		_foco_final = _foco
		return
	# 3 · Foco: dentro del límite; mientras cambia de sala se acerca a velocidad limitada (sin tirón).
	var vista: Rect2 = CamaraSalas.huella_desde_foco(_camara, _foco, ALTO)
	var limitado: Vector3 = CamaraSalas.limitar(_foco, _limites_vista_cam, vista)
	# 28/11 (salto de cámara al cruzar una puerta; medido en PruebaPtTabiques y PruebaPtNuevos1: 1,36 u en UN fotograma con el paso normal de 0,053 u): el límite de la sala retiene la
	# cámara mientras la jugadora sale hacia la puerta, y en cuanto pisa la casilla de la puerta (que no es de ninguna sala) el límite se suelta y `_process` (que ya movió el foco
	# hacia ella con su seguimiento) deja que la cámara recupere de golpe los ~4 u de retraso. Ahora, desde que un límite SUELTA la cámara (o durante `_t_cruce_sala`), el foco final no se
	# mueve más de `VELOCIDAD_SOLTAR_FOCO` por segundo respecto al del fotograma anterior, hasta que el tope deja de mandar (la cámara alcanzó a la jugadora o el límite de la sala nueva). Retener y soltar NO se mezclan: si la sala nueva retiene la cámara mientras el tope manda, sigue el tope (sin chasquido).
	# La jugadora sigue entera en pantalla porque `_mantener_jugadora_visible` va DESPUÉS. Los niveles sin cámara por sala no pasan por aquí.
	var retenida: bool = Vector2(limitado.x - _foco.x, limitado.z - _foco.z).length() > CamaraSalas.UMBRAL_RETENIDA
	if inmediato:
		_foco_retenido = false
		_foco_soltando = false
	elif retenida:
		_foco_retenido = true
	elif _foco_retenido:
		_foco_retenido = false
		_foco_soltando = true
	if _t_cruce_sala > 0.0 and not inmediato:
		_foco_soltando = true
	_foco = limitado
	if _foco_soltando:
		var paso: Vector2 = Vector2(_foco.x - _foco_final.x, _foco.z - _foco_final.z)
		var tope: float = CamaraSalas.VELOCIDAD_SOLTAR_FOCO * dt
		if paso.length() > tope:
			paso = paso.normalized() * tope
			_foco.x = _foco_final.x + paso.x
			_foco.z = _foco_final.z + paso.y
		elif _t_cruce_sala <= 0.0:
			_foco_soltando = false          # el tope ya no manda: la cámara alcanzó su sitio (la jugadora o el límite de la sala nueva)
	# La jugadora siempre entera en pantalla (la cabeza cruza el umbral antes que los pies), y nunca fuera del mapa.
	_foco = _mantener_jugadora_visible(_foco, vista)
	_foco = CamaraSalas.limitar(_foco, _limites_mapa_cam, vista)
	_foco_final = _foco

func _mantener_jugadora_visible(foco: Vector3, vista: Rect2) -> Vector3:
	var pies: Vector3 = _jugador.position
	var altura: float = _jugador.alto_modelo() * _jugador.scale.y
	var dir: Vector3 = -_camara.global_basis.z
	var suelo_pies: Vector3 = pies + dir * ((pies.y - ALTO) / -dir.y)
	var cabeza: Vector3 = pies + Vector3(0.0, altura, 0.0)
	var suelo_cabeza: Vector3 = cabeza + dir * ((cabeza.y - ALTO) / -dir.y)
	var menor: Vector2 = Vector2(suelo_pies.x, suelo_pies.z).min(Vector2(suelo_cabeza.x, suelo_cabeza.z)) - Vector2(0.35, 0.2)
	var mayor: Vector2 = Vector2(suelo_pies.x, suelo_pies.z).max(Vector2(suelo_cabeza.x, suelo_cabeza.z)) + Vector2(0.35, 0.2)
	var desde: Vector2 = mayor - vista.end
	var hasta: Vector2 = menor - vista.position
	foco.x = clampf(foco.x, desde.x, hasta.x) if desde.x <= hasta.x else foco.x
	foco.z = clampf(foco.z, desde.y, hasta.y) if desde.y <= hasta.y else foco.z
	return foco

var _foco_muerto: Vector3 = Vector3.INF

func _objetivo_foco() -> Vector3:
	var j: Vector3 = _centro(_jugador)
	if camara_zona_muerta == Vector2.ZERO:
		return j + Sensacion3D.adelanto_actual * (_tam_camara / ZOOM_INICIAL)
	if _foco_muerto == Vector3.INF:
		_foco_muerto = j
	var hx: float = camara_zona_muerta.x * S * 0.5
	var hz: float = camara_zona_muerta.y * S * 0.5
	_foco_muerto = Vector3(clampf(_foco_muerto.x, j.x - hx, j.x + hx), j.y, clampf(_foco_muerto.z, j.z - hz, j.z + hz))
	return _foco_muerto + _adelanto_muerto_paso()

## 3/12/2026 (Pablo, en las 30 salas: «es necesario que la cámara acompañe, aquí no se ve que la salida es en el norte»): con la zona muerta la cámara
## se quedaba DETRÁS de la jugadora al andar (justo media zona muerta), y hacia el norte apenas se veía lo que venía. Ahora se ADELANTA hacia donde
## anda: `ADELANTO_ANDAR` casillas al ir a paso normal o más. Sale de cuánto se DESPLAZA la jugadora cada fotograma, no de la mirada ni de apuntar: girarse
## sin moverse no mueve la cámara (lo que se quitó el 2/12). Al pararse, el adelanto SE QUEDA (la cámara no se mueve sola con la jugadora quieta).
const ADELANTO_ANDAR: float = 2.0          ## casillas por delante. Medido el 3/12 en RuinasGlifos andando al norte: con 1,3 la jugadora quedaba a media pantalla (la zona muerta se come 0,7); con 2,0, donde está en reposo

const ADELANTO_ANDAR_SUAVE: float = 2.2    ## 1/s: lo que tarda en girar el adelanto al cambiar de rumbo

var _adelanto_muerto: Vector3 = Vector3.ZERO

var _pos_adelanto: Vector3 = Vector3.INF

func _adelanto_muerto_paso() -> Vector3:
	var v := Vector3.ZERO
	if _jugador != null and _dt_camara > 0.0:
		if _pos_adelanto != Vector3.INF:
			v = (_jugador.position - _pos_adelanto) / _dt_camara
		_pos_adelanto = _jugador.position
	v.y = 0.0
	if v.length() > 8.0:
		v = Vector3.ZERO          # un teletransporte (colocar, cambiar de nivel) no es andar
	if v.length() > 0.3:
		var meta: Vector3 = v.normalized() * ADELANTO_ANDAR * S * clampf(v.length() / 1.6, 0.0, 1.0)
		_adelanto_muerto = _adelanto_muerto.lerp(meta, 1.0 - exp(-ADELANTO_ANDAR_SUAVE * maxf(_dt_camara, 0.0)))
	return _adelanto_muerto

func _pisable(p: Vector3) -> bool:
	var c := Vector2i(int(floorf(p.x / S)), int(floorf(p.z / S)))
	if c.x < 0 or c.y < 0 or c.y >= _lado or c.x >= _mapa[c.y].length():
		return false
	if _hf.has(c) and int((_hf[c] as Dictionary)["fase"]) == Fase.CRECIDA and float((_hf[c] as Dictionary)["v"]) > 0.5:
		return false      # la hierba crecida es sólida (grass_block.gd GROWN)
	return not _bloqueadas.has(c)

func _mover(delta: float) -> void:
	var entrada := Vector2.ZERO
	if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT):
		entrada.x -= 1.0
	if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT):
		entrada.x += 1.0
	if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP):
		entrada.y -= 1.0
	if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN):
		entrada.y += 1.0
	if entrada == Vector2.ZERO:
		if _t_cast <= 0.0:
			_jugador.jugar("idle")
		return
	var mov: Vector3 = Vector3(entrada.x, 0.0, entrada.y).normalized().rotated(Vector3.UP, deg_to_rad(_giro_cam))
	var correr: bool = Input.is_key_pressed(KEY_SHIFT)
	var paso: Vector3 = mov * (VEL_CORRER if correr else VEL_ANDAR) * delta
	var destino: Vector3 = _jugador.position + paso
	if not _pisable(destino):
		destino = _jugador.position + Vector3(paso.x, 0.0, 0.0)
		if not _pisable(destino):
			destino = _jugador.position + Vector3(0.0, 0.0, paso.z)
			if not _pisable(destino):
				destino = _jugador.position
	# Sobre el puente se va a la altura del agua + tablas; en tierra, a la del bloque.
	var c := Vector2i(int(floorf(destino.x / S)), int(floorf(destino.z / S)))
	destino.y = ALTO_AGUA + 0.12 if (_letra(c) == "b" or Terreno3D.helada(c)) else ALTO
	_jugador.position = destino
	marcar_pisado(c, 0.35)      # pisa la hierba de su casilla (solo aspecto)
	_jugador.mirar(mov, delta)
	_jugador.jugar("run" if correr else "walk")
