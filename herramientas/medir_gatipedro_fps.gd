extends "res://herramientas/escenario_base.gd"
## 27/12/2026 · LOS FPS DEL GATIPEDRO A TIEMPO REAL (sala PtGatipedro). NECESITA VENTANA y NO lleva --fixed-fps:
##   godot --path . --resolution 1600x900 --script res://herramientas/medir_gatipedro_fps.gd --log-file <ruta>
## `medir_gatipedro.gd` va a un paso de física por fotograma y por eso no ve el ATASCO de la física: si un paso cuesta más de 1/60 s, Godot mete hasta
## 8 pasos por fotograma para ponerse al día, cada uno igual de caro, y el juego cae a ~7 fps (8/60 = 133 ms). Aquí el reloj es el de verdad.
## Alterna tres casos bajo la misma carga: gatos tranquilos · en pánico (código de hoy) · en pánico con la búsqueda de camino del 27/12 por la mañana
## (cuatro recorridos de casillas por paso de física, copiados de aquella versión y ejecutados además de lo de hoy).
## El pánico se sostiene a mano (miedo 100): esto mide, no comprueba.

const ESCENA: String = "res://escenas/PruebaPtGatipedro.tscn"
const SEGUNDOS: float = 7.0
const VUELTAS: int = 2

var _en_panico: Array = []
var _viejo: bool = false
var _pasos: int = 0
var _ms_viejo: Array = []
var _ms_gato: Array = []


func _escenario() -> void:
	kit_de_pruebas = false
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	await cargar(ESCENA, true)
	if maqueta == null:
		return
	var gatos: Dictionary = {}
	for g in maqueta.get_node("Gatipedro").gatos():
		gatos[g.apodo] = g
	physics_frame.connect(_paso)
	colocar_jugador(Vector2i(16, 5))
	await _espera(4.0)
	for vuelta in range(VUELTAS):
		await _caso("tranquilos", [], false)
		await _caso("1 en pánico, hoy", [gatos["hambriento"]], false)
		await _caso("1 en pánico, búsqueda de antes", [gatos["hambriento"]], true)
		await _caso("2 en pánico, hoy", [gatos["hambriento"], gatos["paseante"]], false)
		await _caso("2 en pánico, búsqueda de antes", [gatos["hambriento"], gatos["paseante"]], true)


func _espera(s: float) -> void:
	var t0: int = Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < int(s * 1000.0):
		await process_frame


func _paso() -> void:
	_pasos += 1
	for g in _en_panico:
		g.miedo = 100.0
		if not (g.arbitro.actual in ["huida", "fuego"]):
			g._amenaza(jugador.position)
			g._pedir_huida()
		g.set_physics_process(false)
		var t0: int = Time.get_ticks_usec()
		g._physics_process(1.0 / 60.0)
		_ms_gato.append(float(Time.get_ticks_usec() - t0) / 1000.0)
		if _viejo:
			var t1: int = Time.get_ticks_usec()
			if _refugio_viejo(g) == null:
				_refugio_viejo(g)                      # sin jaula a mano lo volvía a buscar para el rumbo
			else:
				_siguiente_viejo(g, _refugio_viejo(g).celda)
			_ms_viejo.append(float(Time.get_ticks_usec() - t1) / 1000.0)


func _caso(nombre: String, en_panico: Array, viejo: bool) -> void:
	for g in _en_panico:
		g.set_physics_process(true)
	_en_panico = en_panico
	_viejo = viejo
	await _espera(1.0)
	_ms_viejo.clear()
	_ms_gato.clear()
	var ms: Array = []
	var pasos_max: int = 0
	var t_ini: int = Time.get_ticks_msec()
	var t_ant: int = Time.get_ticks_usec()
	_pasos = 0
	while Time.get_ticks_msec() - t_ini < int(SEGUNDOS * 1000.0):
		var antes: int = _pasos
		await process_frame
		pasos_max = maxi(pasos_max, _pasos - antes)
		var ahora: int = Time.get_ticks_usec()
		ms.append(float(ahora - t_ant) / 1000.0)
		t_ant = ahora
	print("CASO %-32s | fps %5.1f | fotograma p50 %6.1f p95 %6.1f máx %6.1f ms | pasos de física por fotograma: media %.1f máx %d | gato %.2f/%.2f ms | búsqueda vieja %.2f/%.2f ms (media/p95 por paso)" % [
		nombre, ms.size() / SEGUNDOS, _pct(ms, 0.5), _pct(ms, 0.95), _pct(ms, 1.0), float(_pasos) / maxf(ms.size(), 1.0), pasos_max,
		_media(_ms_gato), _pct(_ms_gato, 0.95), _media(_ms_viejo), _pct(_ms_viejo, 0.95)])


func _media(v: Array) -> float:
	var s: float = 0.0
	for x in v:
		s += float(x)
	return s / maxf(v.size(), 1.0)


func _pct(v: Array, p: float) -> float:
	if v.is_empty():
		return 0.0
	var o: Array = v.duplicate()
	o.sort()
	return float(o[mini(int(o.size() * p), o.size() - 1)])


# --- La búsqueda tal como estaba en 8157b8d1c (enemigos/gatopedro_3d.gd: _jaula_refugio y _siguiente_hacia) ------------------------------------------
func _refugio_viejo(g: Gatopedro3D) -> JaulaGato3D:
	var mejor: JaulaGato3D = null
	var mejor_d: float = INF
	for j in JaulaGato3D.libres(self):
		var c: Vector2i = (j as JaulaGato3D).celda
		var p: Vector3 = Terreno3D.centro_de(c)
		var d: float = Vector2(p.x - g.position.x, p.z - g.position.z).length()
		if d < mejor_d and (c == Terreno3D.celda_de(g.position) or _siguiente_viejo(g, c) != Vector2i(-1, -1)):
			mejor = j
			mejor_d = d
	if mejor == null:
		return null
	var casa_c: Vector2i = Terreno3D.celda_de(g.casa)
	var a_casa: bool = casa_c == Terreno3D.celda_de(g.position) or _siguiente_viejo(g, casa_c) != Vector2i(-1, -1)
	var d_casa: float = Vector2(g.casa.x - g.position.x, g.casa.z - g.position.z).length()
	return mejor if not a_casa or mejor_d < d_casa else null


func _siguiente_viejo(g: Gatopedro3D, destino: Vector2i, pasos: int = 24) -> Vector2i:
	var origen: Vector2i = Terreno3D.celda_de(g.position)
	var primera: Dictionary = {origen: origen}
	var frente: Array = [origen]
	for i in range(pasos):
		var siguiente: Array = []
		for c in frente:
			var desde: Vector3 = Terreno3D.centro_de(c, Terreno3D.y_pies(c))
			for v in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
				var n: Vector2i = c + v
				if primera.has(n) or not Terreno3D.en_mapa(n) or not g.puede_pisar_copia(desde, Terreno3D.centro_de(n, Terreno3D.y_pies(n))):
					continue
				primera[n] = n if c == origen else primera[c]
				if n == destino:
					return primera[n]
				siguiente.append(n)
		frente = siguiente
	return Vector2i(-1, -1)
