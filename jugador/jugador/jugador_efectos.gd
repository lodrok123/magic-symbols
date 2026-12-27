@abstract
# Jugador3D, capa 2 de 9: lo que se ve y se oye: destellos y parpadeo del golpe, sonido de beber, pisadas, río, oyente y HUD.
extends "res://jugador/jugador/jugador_datos.gd"

# Funciones que implementa una capa superior (la firma es la misma que la de la original).
@abstract func nivel_actual() -> int

## El clip saliente decide el último impacto de este tick. La distancia
## posterior al choque habilita la pisada y es el respaldo sin perfil.
func _actualizar_apoyos(recorrido: float, correr: bool) -> void:
	if not pasos_por_fase or not apoyos.preparar(pj):
		if not pasos_por_fase and apoyos.serie >= 0:
			apoyos.reiniciar()
		if recorrido > 0.0001:
			_sonar_pasos(recorrido, correr)
		return
	_dist_paso = 0.0
	var a := pj._arbol
	var largo := a.largo()
	var fase := a.posicion() / largo if largo > 0.0 and a.estado_real() == a.estado else -1.0
	var marcas := apoyos.avanzar(fase, recorrido > 0.0001 and en_suelo and not nadando and _t_roll <= 0.0)
	if marcas == 3:
		var primero := 3 - apoyos.ultimo
		_emitir_pisada(correr, primero, apoyos.punto(pj, primero, position))
		marcas = apoyos.ultimo
	if marcas != 0:
		_emitir_pisada(correr, marcas, apoyos.punto(pj, marcas, position))

func _sonar_pasos(recorrido: float, correr: bool) -> void:
	if nadando or not en_suelo or _t_roll > 0.0:
		_dist_paso = 0.0
		return
	_dist_paso += recorrido
	if _dist_paso < (DIST_PASO_CORRER if correr else DIST_PASO_ANDAR):
		return
	_dist_paso = 0.0
	_emitir_pisada(correr)

func _emitir_pisada(correr: bool, lado: int = 0, punto: Vector3 = Vector3.INF) -> void:
	Caminar3D.paso(self, correr, punto)
	var suelo := position if punto == Vector3.INF else punto
	var celda := Terreno3D.celda_de(suelo)
	var tipo: int = 0
	if mundo.has_method("_tipo_suelo"):
		tipo = int(mundo.call("_tipo_suelo", celda))
	# 27/10: sobre un puente (letra «b», tablones) suena a madera.
	var sonido := "paso_roca" if tipo == 3 else ("paso_hierba" if tipo == 0 else "paso_tierra")
	if Terreno3D.letra_de(celda) == "b":
		sonido = "paso_madera"
	Sfx3D.play(self, sonido)
	pisada.emit(lado, suelo, correr, sonido)

## El oyente va en los pies del jugador y gira como la cámara (izquierda/derecha del sonido = izquierda/derecha de la pantalla);
## y el río, que no es un punto sino un tramo largo, se oye más cuanto más cerca esté el agua más próxima.
func _actualizar_sonido(delta: float) -> void:
	if _oyente == null:
		_oyente = AudioListener3D.new()
		add_child(_oyente)
		_oyente.make_current()
		var flujo: AudioStream = Sfx3D.bucle("agua")
		if flujo != null:
			_rio = AudioStreamPlayer.new()
			_rio.stream = flujo
			_rio.volume_db = -60.0
			# 30/11: en el bus «Mundo» como las capas de AmbienteZona y los bucles de Sfx3D (antes iba al Master y no le llegaba el volumen «Mundo» del menú de pausa).
			# No hay reverberación de cueva en ningún bus: lo que hacen las cuevas hoy es el ambiente de zona, que también va por «Mundo».
			Sfx3D._asegurar_buses()
			_rio.bus = Sfx3D.BUS_MUNDO
			add_child(_rio)
	var cam: Camera3D = get_viewport().get_camera_3d()
	if cam != null:
		_oyente.global_rotation = Vector3(0.0, cam.global_rotation.y, 0.0)
	if _rio == null:
		return
	_t_rio -= delta
	if _t_rio <= 0.0:
		_t_rio = 0.2                         # 81 casillas cada 0,2 s: casi nada, y el agua no cambia más deprisa
		# 30/11 (Pablo: integrar el sfx nuevo del agua corriendo «en el generador»): antes sonaba CUALQUIER casilla de agua (una cuenca llena y en calma sonaba a río).
		# Ahora solo el agua que CORRE (río/arroyo por su forma, o cualquier casilla con corriente en la simulación), por el máximo de las casillas y no por su
		# número; ver AguaCorriente3D. Nadar en un río sigue dando el volumen pleno (la casilla propia está a distancia 0); en agua quieta, silencio.
		var oido: Vector2 = AguaCorriente3D.oido(Terreno3D.celda_de(position))
		_vol_rio_obj = oido.x
		_inten_rio = oido.y
	_vol_rio = move_toward(_vol_rio, _vol_rio_obj, delta * 1.2)      # sube y baja en ~1 s: no entra de golpe al pisar la orilla
	if _vol_rio <= 0.01:
		if _rio.playing:
			_rio.stop()
		return
	if not _rio.playing:
		_rio.play(randf() * _rio.stream.get_length())
	_rio.volume_db = DB_AGUA + linear_to_db(_vol_rio)
	_rio.pitch_scale = AguaCorriente3D.tono(_inten_rio)      # 30/11: más caudal, algo más agudo

func _sonar_beber() -> void:
	_parar_sonido_beber(0.0)
	_snd_beber = Sfx.bucle(self, "pocion")
	if _snd_beber != null and is_inside_tree():
		get_tree().create_timer(T_SONIDO_BEBER_S).timeout.connect(_cortar_sonido_beber.bind(weakref(_snd_beber)))

## Pasado `T_SONIDO_BEBER_S` corta el bucle de la poción si aún suena (el reproductor puede haberse liberado ya al terminar o cancelar: por eso un WeakRef y no una captura).
func _cortar_sonido_beber(ref: WeakRef) -> void:
	var p: Object = ref.get_ref()
	if p != null:
		Sfx.parar(p as Node, 0.1)

func _parar_sonido_beber(fundido: float = 0.1) -> void:
	if _snd_beber != null and is_instance_valid(_snd_beber):
		Sfx.parar(_snd_beber, fundido)
	_snd_beber = null

## Destello de color sobre los materiales de la jugadora: emisión de `color` a `energia` que baja a 0 en `dur` s y devuelve la emisión que tenían. Sin sensación, no se hace.
func destello_color(color: Color, dur: float, energia: float) -> void:
	if not Sensacion3D.ACTIVA or pj == null or not is_inside_tree():
		return
	_fin_destello_color()
	for m in pj._materiales:
		if is_instance_valid(m):
			_emision_destello_beber.append([m, m.emission_enabled, m.emission, m.emission_energy_multiplier])
			m.emission_enabled = true
			m.emission = color
			m.emission_energy_multiplier = energia
	pj.sincronizar_juguete()
	_tw_destello_beber = create_tween()
	_tw_destello_beber.tween_method(_paso_destello_color.bind(energia), 1.0, 0.0, dur)
	_tw_destello_beber.tween_callback(_fin_destello_color)

func _paso_destello_color(k: float, energia: float) -> void:
	for e in _emision_destello_beber:
		if is_instance_valid(e[0]):
			(e[0] as StandardMaterial3D).emission_energy_multiplier = energia * k
	pj.sincronizar_juguete()

func _fin_destello_color() -> void:
	if _tw_destello_beber != null and _tw_destello_beber.is_valid():
		_tw_destello_beber.kill()
	for e in _emision_destello_beber:
		if is_instance_valid(e[0]):
			var m: StandardMaterial3D = e[0]
			m.emission_enabled = bool(e[1])
			m.emission = e[2]
			m.emission_energy_multiplier = float(e[3])
	_emision_destello_beber.clear()
	_parpadeo_activo = false
	if pj != null:
		pj.sincronizar_juguete()

func destello_golpe(golpe: bool = true) -> void:
	if not Sensacion3D.ACTIVA or pj == null or not is_inside_tree():
		return
	_fin_destello_color()
	for m in pj._materiales:
		if is_instance_valid(m):
			_emision_destello_beber.append([m, m.emission_enabled, m.emission, m.emission_energy_multiplier])
			m.emission_enabled = true
	_parpadeo_activo = true
	var t0: float = 0.0 if golpe else DESTELLO_BLANCO_S + DESTELLO_ROJO_S
	var total: float = maxf(_t_inv, t0 + 0.01) if golpe else t0 + maxf(_t_inv, 0.01)
	_paso_destello_golpe(t0)
	_tw_destello_beber = create_tween()
	_tw_destello_beber.tween_method(_paso_destello_golpe, t0, total, total - t0)
	_tw_destello_beber.tween_callback(_fin_destello_color)
	if golpe:
		_poner_squash_golpe(SQUASH_GOLPE)
		if _tw_squash_golpe != null and _tw_squash_golpe.is_valid():
			_tw_squash_golpe.kill()
		_tw_squash_golpe = create_tween()
		_tw_squash_golpe.tween_method(_poner_squash_golpe, SQUASH_GOLPE, Vector3.ONE, SQUASH_GOLPE_S).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

## Lo que se ve a los `t` s del golpe: blanco, rojo que se apaga y luego el parpadeo (apagado si ya ha muerto o rueda).
func _paso_destello_golpe(t: float) -> void:
	var color: Color = COLOR_INVULNERABLE
	var energia: float = 0.0
	if t < DESTELLO_BLANCO_S:
		color = Color.WHITE
		energia = ENERGIA_GOLPE
	elif t < DESTELLO_BLANCO_S + DESTELLO_ROJO_S:
		color = COLOR_GOLPE
		energia = ENERGIA_GOLPE * (1.0 - (t - DESTELLO_BLANCO_S) / maxf(DESTELLO_ROJO_S, 0.001))
	elif not muerto and _t_roll <= 0.0 and not TiempoBruja.activa():
		energia = ENERGIA_INVULNERABLE if int(t * HZ_PARPADEO * 2.0) % 2 == 0 else 0.0
	for e in _emision_destello_beber:
		if is_instance_valid(e[0]):
			var m: StandardMaterial3D = e[0]
			m.emission = color
			m.emission_energy_multiplier = energia
	pj.sincronizar_juguete()

## Aplastamiento del golpe recibido, compuesto con la escala que ya tuviera el modelo (como `Combate3D._poner_squash`).
func _poner_squash_golpe(f: Vector3) -> void:
	if pj == null:
		return
	var s: Vector3 = pj.scale
	pj.scale = Vector3(s.x / _squash_golpe.x * f.x, s.y / _squash_golpe.y * f.y, s.z / _squash_golpe.z * f.z)
	_squash_golpe = f

func _sincronizar() -> void:
	pj.position = position
	_ultima = position
	# G7 (22/11): ya NO se oculta al ser invulnerable (en las fotos desaparecía justo al recibir el golpe). El parpadeo es de brillo (`destello_golpe`); si la invulnerabilidad
	# llega sin golpe (al reaparecer), se arranca aquí solo el parpadeo. En la voltereta y en el tiempo bruja, no (taparía las copias y parecería daño). El umbral de 0,15 s
	# evita un parpadeo suelto con el resto de invulnerabilidad que deja la voltereta al acabar.
	pj.visible = true
	if _t_inv > 0.15 and not muerto and _t_roll <= 0.0 and not TiempoBruja.activa() and not _parpadeo_activo \
			and not (_tw_destello_beber != null and _tw_destello_beber.is_valid()):
		destello_golpe(false)


## =====================================================================================================
##  Vida en pantalla
## =====================================================================================================

func _construir_hud() -> void:
	var capa := CanvasLayer.new()
	capa.layer = 9
	add_child(capa)
	# La vida, los frascos de tinta + su barra y el consumible equipado los pinta `HudEoW` (24/10). Arriba a la izquierda (15/10, Pablo), desde `Y_BARRAS`: 80 y no 8
	# porque la maqueta (Pipeline) pintaba ahí su texto de depuración (FPS, atajos, avisos: ~3 líneas); ese texto ya no sale en los niveles (solo en los labs de hechizos), así que `Y_BARRAS` se puede subir si hace falta.
	hud_eow = HudEoW.new()
	hud_eow.name = "HudEoW"
	hud_eow.jugador = self
	add_child(hud_eow)
	var tienda := TiendaUI.new()           # 11/11: la pantalla de tienda; se abre sola cuando el alquimista o la librera avisan (`Tiendas.tienda_abierta`)
	tienda.name = "TiendaUI"
	add_child(tienda)
	_hud_texto = Label.new()
	_hud_texto.add_theme_font_size_override("font_size", 14)
	_hud_texto.add_theme_color_override("font_outline_color", Color.BLACK)
	_hud_texto.add_theme_constant_override("outline_size", 5)
	_hud_texto.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud_texto.visible = false             # 4/12 (Pablo): texto de pruebas. La vida y el oro los enseña HudEoW y los controles el menú de pausa; se sigue escribiendo (prueba_golpe_cuerpo lo lee)
	capa.add_child(_hud_texto)
	_hud_texto.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)    # el texto de ayuda se queda abajo
	_hud_texto.offset_left = 14.0
	_hud_texto.offset_top = -50.0
	_hud_texto.offset_right = 560.0
	_hud_texto.offset_bottom = -8.0

func _actualizar_hud() -> void:
	if _hud_texto == null:
		return
	var extra: String = ""
	if nadando:
		extra = " · nadando"
	elif not en_suelo:
		extra = " · en el aire"
	elif nivel_actual() > 0:
		extra = " · nivel %d" % nivel_actual()
	_hud_texto.text = "Vida %d/%d · oro %d%s\nT libro · mantén 1/2/3 para apuntar, suelta para lanzar · F golpe · Q usar consumible · R cambiar · I menú · Espacio saltar · F12 medición" % [
		int(vida), int(Estado.i().vida_max), Estado.i().oro, extra]



## =====================================================================================================
##  28/10 · C1 · Golpe cuerpo a cuerpo (F)
## =====================================================================================================
