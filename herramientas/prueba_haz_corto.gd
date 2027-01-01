extends SceneTree
## HAZ CORTO CON DAÑO SOSTENIDO (27/12/2026, `Hechizo.HAZ_CORTO`; encendido de serie desde el 29/12, Pablo: «2 casillas»).
##   godot --headless --path . --script res://herramientas/prueba_haz_corto.gd
## Mundo falso y enemigos Combate3D de verdad, quietos (sin física: la quemadura no hace tics y el empujón no los mueve, así que la vida solo baja por el golpe y los pulsos). La página se monta por
## el camino de la jugadora (`receta_de_ficha` → `hechizo_de` → `lanzar_hechizo` → `_abrir_ventana_haz`) y el sostén se avanza a mano (`_avanzar_haz_sostenido`), sin fotogramas.
##   a) apagado (el haz de antes): 4 casillas con 1, 2 y 3 ᛁ, y sostener no quita más que el golpe inicial; b) encendido: 2 casillas; c) 1 s sostenido ≈ `HAZ_DANO_SOSTENIDO_S` (×1,5 con dos ᛁ, ×2 con tres);
##   d) salir del haz y entrar a mitad; e) el agua se corta en el primero y el fuego atraviesa; f) el escudo de frente para el pulso; g) la trampa dragón y el aliento del jefe no se acortan;
##   h) el calor y el llenado del cubo siguen la misma cuenta de ᛁ (apagado o haz ajeno ×1 · ×2 · ×3; encendido ×1 · ×1,5 · ×2).

class MundoFalso extends Node3D:
	var estilo := ""
	var _lado: int = 20
	var _helada: Dictionary = {}
	var _bloqueadas: Dictionary = {}
	var _mapa: PackedStringArray = []
	func _letra(c: Vector2i) -> String:
		return String(_mapa[c.y][c.x])
	func _al_impactar(_elemento: String, _punto: Vector3) -> void:
		pass

class JugadorFalso extends Jugador3D:
	pass

## Apunta lo que le llega del haz sostenido: calor (`calentar`) y agua (`llenar_chorro`, como el cubo con `chorro=`).
class Receptor extends Node3D:
	var calor: float = 0.0
	var agua: float = 0.0
	func calentar(segundos: float, _elemento: String) -> void:
		calor += segundos
	func llenar_chorro(segundos: float, _elemento: String) -> void:
		agua += segundos

const LADO: int = 20
const SALIDA: Vector2i = Vector2i(3, 8)
const DT: float = 0.05

var _fallos: int = 0
var _dichos: int = 0
var _m: MundoFalso = null
var _l: Lanzador3D = null
var _jug: JugadorFalso = null
var _volumenes: Array = []


func _ok(nombre: String, bien: bool, info: String = "") -> void:
	_dichos += 1
	print(("OK    " if bien else "FALLO ") + nombre + "  " + info)
	if not bien:
		_fallos += 1


func _initialize() -> void:
	ProjectSettings.set_setting(VfxToyJuego.AJUSTE, false)
	await process_frame
	var antes: Array = [Hechizo.HAZ_CORTO, Hechizo.HAZ_CORTO_FACTOR, Hechizo.HAZ_DANO_SOSTENIDO_S, Hechizo.HAZ_CORTO_FACTOR_EFECTO]
	_ok("a el haz corto viene encendido de serie, a 2 casillas; el guerrero que corre, no", Hechizo.HAZ_CORTO and is_equal_approx(Hechizo.HAZ_CORTO_FACTOR, 0.5) and not Combate3D.GUERRERO_CORRE)
	_ok("a de serie, el incremento por ᛁ del haz corto va a la mitad", is_equal_approx(Hechizo.HAZ_CORTO_FACTOR_EFECTO, 0.5))
	Hechizo.HAZ_CORTO = false
	_apagado()
	Hechizo.HAZ_CORTO = true
	_alcance_corto()
	_dano_sostenido()
	await _salir_y_entrar()
	_corte()
	_escudo()
	_ajenos()
	_calor_y_agua()
	Hechizo.HAZ_CORTO = antes[0]
	Hechizo.HAZ_CORTO_FACTOR = antes[1]
	_ok("g los interruptores quedan como estaban", [Hechizo.HAZ_CORTO, Hechizo.HAZ_CORTO_FACTOR, Hechizo.HAZ_DANO_SOSTENIDO_S, Hechizo.HAZ_CORTO_FACTOR_EFECTO] == antes and not Combate3D.GUERRERO_CORRE)
	print("COMPROBACIONES: %d · FALLOS: %d" % [_dichos, _fallos])
	quit(1 if _fallos > 0 else 0)


func _montar() -> void:
	for n in [_l, _m, _jug]:
		if n != null and is_instance_valid(n):
			n.free()
	Terreno3D.alturas.clear()
	Terreno3D.conductores.clear()
	Terreno3D.plataformas_tierra.clear()
	var filas: PackedStringArray = []
	for y in range(LADO):
		var f: String = ""
		for x in range(LADO):
			f += "#" if (x == 0 or y == 0 or x == LADO - 1 or y == LADO - 1) else "."
		filas.append(f)
	_m = MundoFalso.new()
	_m._mapa = filas
	root.add_child(_m)
	Lanzador3D.configurar(_m)
	for y in range(LADO):
		for x in range(LADO):
			if filas[y][x] == "#":
				_m._bloqueadas[Vector2i(x, y)] = true
	_jug = JugadorFalso.new()
	root.add_child(_jug)
	_jug.position = Lanzador3D.centro_de(Vector2i(2, 2), Terreno3D.y_pies(Vector2i(2, 2)))
	_l = Lanzador3D.new()
	_l.mundo = _m
	_l.jugador = _jug
	root.add_child(_l)
	_volumenes.clear()
	_l.hechizo_v2.connect(func(_estado: String, _el: String, vol: Dictionary, _o: Vector3, _d: Vector3, _p: Dictionary) -> void: _volumenes.append(vol))


func _origen() -> Vector3:
	return Lanzador3D.centro_de(SALIDA, Terreno3D.y_pies(SALIDA) + 0.8)


func _enemigo(c: Vector2i) -> Combate3D:
	var modelo := Pj3D.new()
	modelo.position = Lanzador3D.centro_de(c, Terreno3D.y_pies(c))
	_m.add_child(modelo)
	var e: Combate3D = Combate3D.equipar(modelo, _m, _jug, _l)
	e.set_physics_process(false)
	e.altura = 0.85
	e.congelado = 99.0
	e.vida_max = 1000.0
	e.health = 1000.0
	return e


## El trazo del haz consulta la física: tras mover un cuerpo hay que dejar pasar fotogramas de física (con el lanzador sin `_process`, para que el sostén solo avance a mano).
func _mover(e: Combate3D, c: Vector2i) -> void:
	var p: Vector3 = Lanzador3D.centro_de(c, Terreno3D.y_pies(c))
	e.position = p
	e.pj.position = p
	_l.set_process(false)
	_l.set_physics_process(false)
	await physics_frame
	await physics_frame


func _datos(elemento: String, n_linea: int) -> Dictionary:
	var runa: RuneData = load("res://nucleo/%s_rune.tres" % elemento) as RuneData
	var sellos: Array = []
	var calidades: Array = []
	for i in range(n_linea):
		sellos.append("linea_x")
		calidades.append(1.0)
	var d: Dictionary = Lanzador3D.receta_de_ficha({"element": Runes.Type.NONE, "element_q": 1.0, "components": [{"direction": Vector2.RIGHT, "sigils": sellos, "quality": calidades}]}, runa)
	d["indice"] = 0
	return d


## Lanza el haz de la jugadora hacia el este. Devuelve su volumen (lo que se dibuja).
func _lanzar(elemento: String, n_linea: int) -> Dictionary:
	_volumenes.clear()
	var datos: Dictionary = _datos(elemento, n_linea)
	var h: Hechizo = _l.hechizo_de(datos)
	_l.lanzar_hechizo(h, _origen(), Vector3.RIGHT)
	_l._abrir_ventana_haz(datos, h, _origen(), Vector3.RIGHT, _l._vivo_reciente)
	return _volumenes[0] if not _volumenes.is_empty() else {}


func _empezar_sosten() -> bool:
	if _l._haz_sost.is_empty():
		return false
	_l.jugador = null                  # sin cuerpo de verdad: el sostén no pide gesto ni motivo de corte
	_l._haz_sost["activo"] = true
	return true


func _sostener(segundos: float) -> void:
	for i in range(int(round(segundos / DT))):
		_l._avanzar_haz_sostenido(DT)


func _soltar() -> void:
	_l._terminar_haz_sostenido("suelta")
	_l.jugador = _jug


func _largo_cas(vol: Dictionary) -> float:
	return float(vol["haz"]["alcance"]) if vol.has("haz") else -1.0


func _apagado() -> void:
	for n in [1, 2, 3]:
		_montar()
		var vol: Dictionary = _lanzar("water", n)
		_ok("a apagado, %d ᛁ: el haz mide 4 (%.2f)" % [n, _largo_cas(vol)], is_equal_approx(_largo_cas(vol), 4.0))
	_montar()
	var e: Combate3D = _enemigo(Vector2i(4, 8))
	_lanzar("water", 1)
	var tras_golpe: float = e.health
	_ok("a apagado: el golpe inicial hiere (%.1f)" % (1000.0 - tras_golpe), tras_golpe < 1000.0)
	_ok("a apagado: se puede sostener", _empezar_sosten())
	_sostener(1.0)
	_ok("a apagado: sostener 1 s no quita más vida (%.1f → %.1f)" % [tras_golpe, e.health], is_equal_approx(e.health, tras_golpe) and not _l._haz_sost.has("dados"))
	_soltar()


func _alcance_corto() -> void:
	for n in [1, 2, 3]:
		_montar()
		var vol: Dictionary = _lanzar("water", n)
		_ok("b encendido, %d ᛁ: el haz mide 2 (%.2f)" % [n, _largo_cas(vol)], is_equal_approx(_largo_cas(vol), 2.0))
		var h: Hechizo = _l.hechizo_de(_datos("water", n))
		var golpe: int = (preload("res://presentacion/ui/casillas_hechizo.gd").calcular(h)["golpe"] as Dictionary).size()
		var res: Dictionary = HechizoVivo.prever(h, _l, _origen(), Vector3.RIGHT)
		var camino: PackedVector3Array = (res["caminos"] as Array)[0] if not (res["caminos"] as Array).is_empty() else PackedVector3Array()
		var largo_prev: float = (camino[camino.size() - 1].x - _origen().x) / Terreno3D.casilla if not camino.is_empty() else -1.0
		_ok("b %d ᛁ: el esquema del libro pinta 2 casillas (%d) y la previsión acaba a ≤ 2,6 (%.2f)" % [n, golpe, largo_prev], golpe == 2 and largo_prev > 1.0 and largo_prev <= 2.6)
	Hechizo.HAZ_CORTO_FACTOR = 0.75
	_montar()
	var v3: Dictionary = _lanzar("water", 1)
	_ok("b con el factor a 0,75 mide 3 (%.2f)" % _largo_cas(v3), is_equal_approx(_largo_cas(v3), 3.0))
	Hechizo.HAZ_CORTO_FACTOR = 0.5
	_montar()
	var cerca: Combate3D = _enemigo(Vector2i(4, 8))
	_lanzar("water", 1)
	_ok("b un enemigo a 1 casilla recibe el golpe (%.1f)" % (1000.0 - cerca.health), cerca.health < 1000.0)
	_montar()
	var lejos: Combate3D = _enemigo(Vector2i(6, 8))
	_lanzar("water", 1)
	_empezar_sosten()
	_sostener(1.0)
	_ok("b uno a 3 casillas no recibe ni golpe ni pulsos (%.1f)" % lejos.health, is_equal_approx(lejos.health, 1000.0))
	_soltar()


func _dano_sostenido() -> void:
	var veces: Array = [1.0, 1.5, 2.0]
	for n in [1, 2, 3]:
		_montar()
		var e: Combate3D = _enemigo(Vector2i(4, 8))
		_lanzar("water", n)
		var tras_golpe: float = e.health
		_empezar_sosten()
		_sostener(1.0)
		var quitado: float = tras_golpe - e.health
		var r: float = e.multiplicador("agua")
		var esperado: float = Hechizo.HAZ_DANO_SOSTENIDO_S * r * float(veces[n - 1])
		var paso: float = esperado * Hechizo.HAZ_SOSTENIDO_PASO_S
		_ok("c %d ᛁ, 1 s sostenido: %.1f de más (esperado %.1f ± un paso %.1f; R = %.2f)" % [n, quitado, esperado, paso, r], absf(quitado - esperado) <= paso + 0.001)
		_ok("c %d ᛁ: el total apuntado para el registro cuadra (%.1f)" % [n, float(_l._haz_sost.get("dano_total", 0.0))], is_equal_approx(float(_l._haz_sost.get("dano_total", 0.0)), quitado) and (_l._haz_sost.get("dados", {}) as Dictionary).size() == 1)
		var antes_soltar: float = e.health
		_soltar()
		_ok("c %d ᛁ: el dibujo final al soltar no hace daño" % n, is_equal_approx(e.health, antes_soltar))


func _salir_y_entrar() -> void:
	_montar()
	var e: Combate3D = _enemigo(Vector2i(4, 8))
	_lanzar("water", 1)
	_empezar_sosten()
	_sostener(0.5)
	var antes: float = e.health
	await _mover(e, Vector2i(4, 11))
	_sostener(0.75)
	_ok("d el que sale del haz deja de recibir (%.1f → %.1f)" % [antes, e.health], is_equal_approx(e.health, antes) and antes < 1000.0)
	_soltar()
	_montar()
	var f: Combate3D = _enemigo(Vector2i(4, 11))
	_lanzar("water", 1)
	_empezar_sosten()
	_sostener(0.1)                     # primer paso (t = 0), sin nadie dentro
	await _mover(f, Vector2i(4, 8))
	_sostener(0.2)                     # segundo paso: entra → golpe entero, sin pulso
	var golpe: float = 1000.0 - f.health
	_sostener(0.25)                    # tercer paso: ya pulso
	var pulso: float = 1000.0 - f.health - golpe
	var esperado: float = Hechizo.HAZ_DANO_SOSTENIDO_S * Hechizo.HAZ_SOSTENIDO_PASO_S * f.multiplicador("agua")
	_ok("d el que entra a mitad cobra primero el golpe (%.1f) y desde el paso siguiente el pulso (%.2f, esperado %.2f)" % [golpe, pulso, esperado], golpe > esperado + 0.01 and is_equal_approx(pulso, esperado))
	_soltar()


func _corte() -> void:
	for el in ["water", "fire"]:
		_montar()
		var e1: Combate3D = _enemigo(Vector2i(4, 8))
		var e2: Combate3D = _enemigo(Vector2i(5, 8))
		_lanzar(el, 1)
		var v1: float = e1.health
		var v2: float = e2.health
		_empezar_sosten()
		_sostener(1.0)
		if el == "water":
			_ok("e agua: pulsos solo al primero (%.1f → %.1f); el de detrás ni golpe ni pulso (%.1f)" % [v1, e1.health, e2.health], e1.health < v1 and is_equal_approx(e2.health, 1000.0))
		else:
			_ok("e fuego: golpe y pulsos a toda la fila (%.1f → %.1f, %.1f → %.1f)" % [v1, e1.health, v2, e2.health], v1 < 1000.0 and v2 < 1000.0 and e1.health < v1 and e2.health < v2)
		_soltar()


func _escudo() -> void:
	_montar()
	var e: Combate3D = _enemigo(Vector2i(4, 8))
	e.mirada = Vector3.LEFT
	Escudo3D.equipar(e, false)
	_ok("f el escudo cubre de frente", e.escudo_cubre(Vector3.RIGHT))
	_lanzar("water", 1)
	var tras: float = e.health
	_empezar_sosten()
	_sostener(1.0)
	_ok("f con escudo de frente el pulso no llega (%.1f → %.1f)" % [tras, e.health], e.escudo_cubre(Vector3.RIGHT) and is_equal_approx(e.health, tras) and not _l._haz_sost.has("dados"))
	e.escudo.estado = "roto"
	_sostener(0.5)
	_ok("f roto el escudo, el mismo haz sí pulsa (%.1f)" % e.health, e.health < tras)
	_soltar()


## Los haces que no salen de la mano de la jugadora miden lo mismo con el interruptor puesto o quitado.
func _ajenos() -> void:
	var trampa: Array = []
	var jefe: Array = []
	var mio: Array = []
	for corto in [false, true]:
		Hechizo.HAZ_CORTO = corto
		_montar()
		var t := TrampaDragon3D.new()
		t.preparar(Vector2i(2, 5), "e", "fuego", 5, _m)
		t.preparar_ciclo(2.0, 1.0, 0.0)
		_m.add_child(t)
		_volumenes.clear()
		t._tick()
		trampa.append(_largo_cas(_volumenes[0]) if not _volumenes.is_empty() else -1.0)
		var j := DragonJefe3D.new()
		j.preparar_jefe(Vector2i(2, 13), "e", 6, 0.0, 100.0, "Prueba", "", _m)
		_m.add_child(j)
		_volumenes.clear()
		j._soplo()
		jefe.append(_largo_cas(_volumenes[0]) if not _volumenes.is_empty() else -1.0)
		_montar()
		mio.append(_largo_cas(_lanzar("fire", 1)))
	Hechizo.HAZ_CORTO = true
	_ok("g el haz de la jugadora se acorta (%s)" % str(mio), mio == [4.0, 2.0])
	_ok("g la trampa dragón mide lo mismo (%s)" % str(trampa), trampa[0] == trampa[1] and trampa[0] > 0.0)
	_ok("g el aliento del dragón jefe mide lo mismo (%s)" % str(jefe), jefe[0] == jefe[1] and jefe[0] > 0.0)


## El calor a los objetos y el llenado del cubo con 1, 2 y 3 ᛁ, por 1 s. Se llama a los dos métodos del sostén con el hechizo de la jugadora y un receptor apuntado a mano.
## El agua que entra en la simulación (u³ en el fondo de un foso) usa el mismo multiplicador y aquí no se mide: no hay simulación montada.
func _calor_y_agua() -> void:
	for caso in [[false, true, [1.0, 2.0, 3.0], "apagado"], [true, true, [1.0, 1.5, 2.0], "encendido"], [true, false, [1.0, 2.0, 3.0], "encendido, haz ajeno"]]:
		Hechizo.HAZ_CORTO = caso[0]
		var calor: Array = []
		var agua: Array = []
		for n in [1, 2, 3]:
			_montar()
			var r := Receptor.new()
			_m.add_child(r)
			r.position = Lanzador3D.centro_de(Vector2i(4, 8), 0.0)
			var h: Hechizo = _l.hechizo_de(_datos("water", n))
			h.haz_de_jugadora = caso[1]
			_l._haz_sost = {"hechizo": h, "origen": _origen(), "receptores_calor": {r.get_instance_id(): Vector2i(4, 8)}, "receptores_chorro": {r.get_instance_id(): true}, "estado": {"tocados": {r.get_instance_id(): true}, "celdas": {}}}
			_l._calentar_tocados(1.0)
			_l._llenar_con_haz(1.0)
			_l._haz_sost = {}
			calor.append(r.calor)
			agua.append(r.agua)
		var bien: Array = caso[2]
		_ok("h %s: el calor de 1 s con 1, 2 y 3 ᛁ es %s (%s)" % [caso[3], str(bien), str(calor)], calor == bien)
		_ok("h %s: el llenado del cubo en 1 s con 1, 2 y 3 ᛁ es %s (%s)" % [caso[3], str(bien), str(agua)], agua == bien)
	Hechizo.HAZ_CORTO = true
