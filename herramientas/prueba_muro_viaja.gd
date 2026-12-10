extends SceneTree
## EL MURO QUE AVANZA (8/12/2026, decisión de Pablo: «línea vertical + flecha = el muro nace delante y avanza»), sin ventana:
##   godot --headless --path . --script res://herramientas/prueba_muro_viaja.gd
## Sin `barrera` (la demo no la tiene): ᛁ vertical (`linea_z`) + ᛇ flecha = el MISMO muro de `muro_geo` pero que recorre su ruta (`Hechizo.volumen_viaja`, el código de ᛜ + ᛇ).
## Se mide: 1. las propiedades (con fuego, agua y tierra; ᛁz sin flecha no cambia; con suelo no es muro; el kit `demo` trae línea y flecha pero no barrera);
## 2. nace DELANTE y AVANZA N casillas (la solidez acompaña al muro); 3. con AGUA deja MOJADAS las casillas que barre; 4. con TIERRA es sólido y EMPUJA a un enemigo de prueba;
## 5. contra una PARED se para (no la atraviesa, no se queda dentro) y se deshace al acabar su vida; 6. con FUEGO no es sólido pero su zona recorre las mismas casillas.

class MundoFalso extends Node3D:
	var _lado: int = 24
	var _helada: Dictionary = {}
	var _bloqueadas: Dictionary = {}
	var _mapa: PackedStringArray = []
	func _letra(c: Vector2i) -> String:
		return String(_mapa[c.y][c.x])
	func _al_impactar(_elemento: String, _punto: Vector3) -> void:
		pass

class JugadorFalso extends Jugador3D:
	pass

## Un enemigo de mentira: del grupo `combate3d`; anota golpes y empujes.
class Enemigo extends Node3D:
	var muerto: bool = false
	var golpes: int = 0
	var empujes: int = 0
	var ultimo_empuje: Vector3 = Vector3.ZERO
	func _init() -> void:
		add_to_group("combate3d")
	func on_spell_hit(_rune: RuneData, _dir: Vector3 = Vector3.ZERO, _hechizo: Hechizo = null) -> void:
		golpes += 1
	func push(d: Vector3, _f: float) -> void:
		empujes += 1
		ultimo_empuje = d
	func receive_damage(_d: Variant) -> void:
		pass

const LADO: int = 24
const ORIGEN_C: Vector2i = Vector2i(4, 10)
const CASILLA: float = 2.3
const ESPERA_AGUA_S: float = 4.0       ## lo que se espera tras el muro de agua para que la simulación asiente el agua echada
const MARGEN_PARED_CAS: int = 1        ## casillas libres que quedan entre el final del alcance y la pared de la prueba de «se para»

var _fallos: int = 0
var _comprobaciones: int = 0
var _m: MundoFalso = null
var _l: Lanzador3D = null
var _jug: JugadorFalso = null
var _runas: Dictionary = {}
var _t0: int = 0
var _linaje: Object = null


func _ok(nombre: String, bien: bool, info: String = "") -> void:
	_comprobaciones += 1
	print(("OK    " if bien else "FALLO ") + nombre + "  " + info)
	if not bien:
		_fallos += 1


func _initialize() -> void:
	await process_frame
	for e in {"fuego": "fire", "agua": "water", "tierra": "earth"}:
		_runas[e] = load("res://nucleo/%s_rune.tres" % {"fuego": "fire", "agua": "water", "tierra": "earth"}[e]) as RuneData
	_propiedades()
	await _avanza_y_moja()
	await _tierra_empuja()
	await _pared()
	await _fuego()
	print("%d comprobaciones · FALLOS: %d" % [_comprobaciones, _fallos])
	quit(1 if _fallos > 0 else 0)


func _montar(pared_x: int = -1) -> void:
	for n in [_l, _m, _jug]:
		if n != null and is_instance_valid(n):
			n.free()
	Terreno3D.alturas.clear()
	Terreno3D.conductores.clear()
	var filas: PackedStringArray = []
	for y in range(LADO):
		var f: String = ""
		for x in range(LADO):
			var borde: bool = x == 0 or y == 0 or x == LADO - 1 or y == LADO - 1
			f += "#" if (borde or (pared_x >= 0 and x == pared_x)) else "."
		filas.append(f)
	_m = MundoFalso.new()
	_m._mapa = filas
	root.add_child(_m)
	Lanzador3D.configurar(_m)
	for y in range(LADO):
		for x in range(LADO):
			if filas[y][x] == "#":
				_m._bloqueadas[Vector2i(x, y)] = true
				if pared_x >= 0 and x == pared_x:
					Lanzador3D.bloquear_celda(Vector2i(x, y))       # la pared de la prueba: lo que corta `trazar` (celda_solida)
	_jug = JugadorFalso.new()
	root.add_child(_jug)
	_jug.position = Lanzador3D.centro_de(ORIGEN_C, Terreno3D.y_pies(ORIGEN_C))
	_l = Lanzador3D.new()
	_l.mundo = _m
	_l.jugador = _jug
	root.add_child(_l)
	Lanzador3D.montar_agua_sim()


func _origen() -> Vector3:
	return Lanzador3D.centro_de(ORIGEN_C, Terreno3D.y_pies(ORIGEN_C) + 0.8)


func _hz(el: String, glifos: Dictionary) -> Hechizo:
	return Hechizo.construir(_runas[el], glifos, 1.0)


func _enemigo(dx: float) -> Enemigo:
	var e := Enemigo.new()
	_m.add_child(e)
	e.position = Lanzador3D.centro_de(ORIGEN_C, Terreno3D.y_pies(ORIGEN_C)) + Vector3(dx * CASILLA, 0.0, 0.0)
	return e


func _lanzar(h: Hechizo) -> HechizoVivo:
	_t0 = Time.get_ticks_msec()
	var hv: HechizoVivo = HechizoVivo.crear(h, _origen(), Vector3.RIGHT, _l, null, {}, true)
	_linaje = hv.linaje
	return hv


func _hasta(t: float) -> void:
	var falta: float = t - float(Time.get_ticks_msec() - _t0) / 1000.0
	if falta > 0.0:
		await create_timer(falta).timeout


## Las casillas con SolidezV2 de este lanzamiento ahora mismo.
func _solidas() -> Dictionary:
	var r: Dictionary = {}
	for s in _l._solideces_v2:
		if is_instance_valid(s) and not (s as Node).is_queued_for_deletion() and (s as Lanzador3D.SolidezV2).linaje == _linaje:
			for c in (s as Lanzador3D.SolidezV2).celdas:
				r[c] = true
	return r


## La ruta del muro: las casillas por las que pasa su centro (de la mano hacia delante), de los eventos del hechizo, sin lanzar.
func _ruta(h: Hechizo) -> Array:
	var prep: HechizoVivo = HechizoVivo.preparar(h, _l)
	var evs: Array = prep.eventos_de(h.geo(), Vector2(_origen().x, _origen().z), Vector2.RIGHT)
	prep.free()
	return evs


func _mojada(c: Vector2i) -> bool:
	return Terreno3D.agua_sim.casilla_mojada(c) or Terreno3D.estados.tiene(c, "mojada") or Terreno3D.es_agua(c)


# =====================================================================================================

func _propiedades() -> void:
	_ok("el interruptor del muro por geometría viene encendido", Hechizo.MURO_POR_GEOMETRIA)
	var demo: Dictionary = Lanzador3D.PROGRESIONES["demo"]
	_ok("el kit `demo` trae línea y flecha y NO trae posición ni la necesita (barrera aparte: no se usa)", (demo["glifos"] as Array).has("haz") and (demo["glifos"] as Array).has("muro") and (demo["glifos"] as Array).has("flecha"))
	for el in ["fuego", "agua", "tierra"]:
		var v: Hechizo = _hz(el, {"linea_z": 1, "flecha": 1})
		_ok("%s · ᛁz + ᛇ: muro_geo, es_muro, viaja como volumen y NO es proyectil ni haz (alcance %.1f, vel %.1f)" % [el, v.distancia_max, v.velocidad],
			v.muro_geo and v.es_muro and v.volumen_viaja and not v.proyectil and not v.haz and v.distancia_max > 0.0 and v.velocidad > 0.0)
		_ok("%s · ᛁz + ᛇ: nace DELANTE (no en_punto) y su figura es de muro" % el, not v.en_punto and v.figura() == "barrera" and bool(v.geo()["muro"]))
		var q: Hechizo = _hz(el, {"linea_z": 1})
		_ok("%s · ᛁz sin flecha: el muro quieto de siempre (no viaja)" % el, q.muro_geo and not q.viaja and not q.volumen_viaja and not q.proyectil)
		var b: Hechizo = _hz(el, {"flecha": 1})
		_ok("%s · ᛇ sola: sigue siendo la bola (proyectil)" % el, b.proyectil and not b.volumen_viaja and not b.muro_geo)
		var s: Hechizo = _hz(el, {"suelo": 1, "linea_z": 1, "flecha": 1})
		_ok("%s · suelo + ᛁz + ᛇ: no es muro (manda el suelo)" % el, not s.muro_geo)
		var hz: Hechizo = _hz(el, {"linea_x": 1, "flecha": 1})
		_ok("%s · ᛁx (horizontal) + ᛇ no es muro viajero" % el, not hz.muro_geo)
	_ok("agua · el muro que avanza bloquea (solidez 1,5) y la tierra también; el fuego no", _hz("agua", {"linea_z": 1, "flecha": 1}).solidez > 0.0 and _hz("tierra", {"linea_z": 1, "flecha": 1}).solidez > 0.0 and _hz("fuego", {"linea_z": 1, "flecha": 1}).solidez <= 0.0)


## Agua: nace delante, avanza N casillas (la solidez acompaña) y deja mojadas las que barre.
func _avanza_y_moja() -> void:
	_montar()
	var h: Hechizo = _hz("agua", {"linea_z": 1, "flecha": 1})
	var adelanto: float = Lanzador3D.GeometriaV2.adelanto(h.geo())
	var c_nace: Vector2i = ORIGEN_C + Vector2i(int(roundf(adelanto)), 0)
	var evs: Array = _ruta(h)
	var alcance_cas: int = 0
	for e in evs:
		alcance_cas = maxi(alcance_cas, int(roundf((e["pos"] as Vector2).distance_to(Vector2(_origen().x, _origen().z)) / CASILLA)))
	var celdas_ruta: Array = []
	for x in range(c_nace.x, ORIGEN_C.x + alcance_cas + 1):
		celdas_ruta.append(Vector2i(x, ORIGEN_C.y))
	_ok("agua · el muro recorre N = %d casillas (alcance de la flecha %.1f) en %d pasos" % [alcance_cas, h.distancia_max, evs.size()], alcance_cas >= 2 and evs.size() >= 3)
	await process_frame
	var hv: HechizoVivo = _lanzar(h)
	_ok("agua · no sale una bola: no hay proyectil activo y ocupa casillas (%d)" % hv.casillas, not hv.proyectil and not hv.activo and hv.casillas > 0)
	await _hasta(0.15)
	var s0: Dictionary = _solidas()
	_ok("agua · al nacer la solidez está DELANTE (en %s), no en la casilla de quien lanza %s" % [str(c_nace), str(ORIGEN_C)], s0.has(c_nace) and not s0.has(ORIGEN_C), str(s0.keys()))
	var avance_t: float = float(h.distancia_max) / maxf(h.velocidad, 0.001)
	await _hasta(0.15 + avance_t * 0.6)
	var s1: Dictionary = _solidas()
	var x_max: int = -1
	var x_min: int = 999
	for c in s1:
		x_max = maxi(x_max, (c as Vector2i).x)
		x_min = mini(x_min, (c as Vector2i).x)
	_ok("agua · a mitad de camino el muro está más allá de donde nació (x %d..%d, nació en x %d) y ya no en la de nacimiento" % [x_min, x_max, c_nace.x], x_max > c_nace.x and not s1.has(c_nace), str(s1.keys()))
	await _hasta(ESPERA_AGUA_S + avance_t)
	var mojadas: Array = []
	var secas: Array = []
	for c in celdas_ruta:
		if _mojada(c as Vector2i):
			mojadas.append(c)
		else:
			secas.append(c)
	_ok("agua · deja MOJADAS las casillas recorridas: %d de %d (secas %s)" % [mojadas.size(), celdas_ruta.size(), str(secas)], secas.is_empty() and not mojadas.is_empty())
	var antes_nace: Vector2i = ORIGEN_C - Vector2i(2, 0)
	_ok("agua · y NO las de detrás de quien lanza %s" % str(antes_nace), not _mojada(antes_nace))


func _tierra_empuja() -> void:
	_montar()
	var h: Hechizo = _hz("tierra", {"linea_z": 1, "flecha": 1})
	var adelanto: int = int(roundf(Lanzador3D.GeometriaV2.adelanto(h.geo())))
	var e: Enemigo = _enemigo(float(adelanto + 2))        # en la ruta, dos casillas después de donde nace el muro
	await process_frame
	var hv: HechizoVivo = _lanzar(h)
	var fue_proyectil: bool = hv.proyectil          # antes de que el nodo muera
	await _hasta(0.15)
	var s0: Dictionary = _solidas()
	_ok("tierra · es sólido: bloquea la casilla donde nace %s" % str(ORIGEN_C + Vector2i(adelanto, 0)), s0.has(ORIGEN_C + Vector2i(adelanto, 0)) and _l._barrera_en(Lanzador3D.centro_de(ORIGEN_C + Vector2i(adelanto, 0), Terreno3D.y_pies(ORIGEN_C) + 0.3), 0))
	await _hasta(float(h.distancia_max) / maxf(h.velocidad, 0.001) + 0.6)
	_ok("tierra · empuja al enemigo que encuentra en la dirección del avance (empujes %d, dirección %s)" % [e.empujes, str(e.ultimo_empuje)], e.empujes >= 1 and e.ultimo_empuje.dot(Vector3.RIGHT) > 0.9)
	_ok("tierra · y lo golpea (%d)" % e.golpes, e.golpes >= 1)
	_ok("tierra · no es un proyectil: %s" % str(fue_proyectil), not fue_proyectil)


## Contra una pared: se para antes y no la atraviesa; y se deshace al acabar su vida.
func _pared() -> void:
	var h0: Hechizo = _hz("agua", {"linea_z": 1, "flecha": 1})
	var adelanto: int = int(roundf(Lanzador3D.GeometriaV2.adelanto(h0.geo())))
	var pared_x: int = ORIGEN_C.x + adelanto + 2         # a 2 casillas de donde nace: el muro (alcance mayor) no puede pasar
	_montar(pared_x)
	var h: Hechizo = _hz("agua", {"linea_z": 1, "flecha": 1})
	await process_frame
	_lanzar(h)
	var maxx: int = -1
	var t_fin: float = float(h.distancia_max) / maxf(h.velocidad, 0.001) + 1.0
	var paso: float = 0.1
	var t: float = 0.0
	while t < t_fin:
		await create_timer(paso).timeout
		t += paso
		for c in _solidas():
			maxx = maxi(maxx, (c as Vector2i).x)
	_ok("pared · el muro se para ANTES de la pared (x máx %d, pared en x %d, alcance %.1f cas)" % [maxx, pared_x, h.distancia_max], maxx > 0 and maxx < pared_x and ORIGEN_C.x + adelanto + int(h.distancia_max) >= pared_x)       # sin la pared habría llegado a ella (nace en x+adelanto y avanza `distancia_max`)
	_ok("pared · la solidez nunca ocupó la casilla de la pared", maxx != pared_x)
	var vida: float = maxf(h.persiste + h.permanencia, HechizoVivo.VIDA_MIN_SOLIDEZ_V2)
	await create_timer(vida + 1.5).timeout
	_ok("pared · y se DESHACE al acabar su vida (%.1f s): no queda solidez (%d casillas)" % [vida, _solidas().size()], _solidas().is_empty())
	for y in range(1, LADO - 1):
		Lanzador3D.liberar_celda(Vector2i(pared_x, y))       # que la pared no se quede en el terreno para las demás pruebas


## Fuego: no es sólido, pero lo que hace su estado (zona de daño) recorre las mismas casillas y golpea al enemigo.
func _fuego() -> void:
	_montar()
	var h: Hechizo = _hz("fuego", {"linea_z": 1, "flecha": 1})
	var adelanto: int = int(roundf(Lanzador3D.GeometriaV2.adelanto(h.geo())))
	var e: Enemigo = _enemigo(float(adelanto + 2))
	await process_frame
	var hv: HechizoVivo = _lanzar(h)
	var fue_proyectil: bool = hv.proyectil
	await _hasta(float(h.distancia_max) / maxf(h.velocidad, 0.001) + 0.8)
	_ok("fuego · sin solidez (no bloquea) y no es proyectil", h.solidez <= 0.0 and not fue_proyectil and _solidas().is_empty())
	_ok("fuego · lo que cruza se golpea (%d)" % e.golpes, e.golpes >= 1)


