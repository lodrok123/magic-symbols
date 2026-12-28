extends "res://herramientas/escenario_base.gd"
## 26/12/2026 · Fase 4 del pulido: la víbora viva (`pt_vibora_provisional.gd`, VIVA). Al sol respira, saca la lengua y vigila; tendida jadea; al recibir da un latigazo; y muere panza arriba.
## Se juega lo mismo con VIVA encendida y apagada: lo golpeable (las dianas), los estados y el daño tienen que salir iguales, fotograma a fotograma.
##   godot --headless --fixed-fps 30 --path . --script res://herramientas/prueba_vibora_viva.gd

const Vibora = preload("res://escenas/pt_vibora_provisional.gd")
const E = Vibora.Estado
const DT: float = 1.0 / 30.0
var guion: Node = null
var v: Node3D = null
var j: Jugador3D = null


func _escenario() -> void:
	Partida.AUTOGUARDADO = false
	Flags.nuevo()
	Estado.nuevo()
	Engine.set_meta("lab_sin_raton", true)
	await cargar("res://escenas/PruebaPtViboraSurco.tscn")
	if lanzador == null:
		return
	await avanzar(10)
	guion = maqueta.get_node("ViboraSurco")
	guion.set_process(false)
	v = guion.viboras[0]
	j = jugador as Jugador3D
	j.set_physics_process(false)
	var con: Dictionary = {}
	var sin: Dictionary = {}
	for encendida in [true, false]:
		Vibora.VIVA = encendida
		var r: Dictionary = con if encendida else sin
		r["sol"] = _sol()
		r["tendida"] = _tendida(false)
		r["golpe"] = _tendida(true)
		r["muere"] = _muere(false)
		r["muere_sol"] = _muere(true)
		await avanzar(1)
	Vibora.VIVA = true
	for caso in ["sol", "tendida", "golpe"]:
		var a: Array = con[caso]
		var b: Array = sin[caso]
		var peor: float = 0.0
		var iguales: bool = a.size() == b.size()
		for i in mini(a.size(), b.size()):
			iguales = iguales and a[i]["estado"] == b[i]["estado"] and a[i]["activas"] == b[i]["activas"] and is_equal_approx(a[i]["vida"], b[i]["vida"])
			for k in (a[i]["dianas"] as Array).size():
				peor = maxf(peor, (a[i]["dianas"][k] as Vector3).distance_to(b[i]["dianas"][k]))
		_ok("%s: mismos estados, misma vida y mismas dianas activas" % caso, iguales, "%d / %d fotogramas" % [a.size(), b.size()])
		_ok("%s: lo golpeable está en el mismo sitio" % caso, peor < 0.001, "%.4f u" % peor)
	_mirar(con, sin)
	_vuelve()


func _fila() -> Dictionary:
	var m: Node3D = v._modelo
	return {"estado": v.estado, "t": v.t, "vida": v.maestra.health, "dianas": v.partes.map(func(d: Combate3D) -> Vector3: return d.position), "activas": v.partes.map(func(d: Combate3D) -> bool: return d.activa),
		"nuca": m.nuca, "frente": m.frente, "columna": m.origenes.duplicate(), "grosor": m._esqueleto.get_bone_pose_scale(m._col[8]).x, "lengua": m._lengua.visible, "boca": m.apertura(),
		"lomo": m._esqueleto.get_bone_global_pose(m._cabeza).basis.z.normalized().y, "alfa": v._materiales[0].albedo_color.a, "se_ve": v._cuerpo.visible, "agujero": v._agujero_abierto}


func _de_cero() -> void:
	v.volver_a_casa()
	v._reloj = 0.0
	j.position = v.casa + Vector3(0.0, 0.0, 25.0)


## 6 s lejos, 1,5 s a 6 casillas y a un lado, y luego a 3: se entierra.
func _sol() -> Array:
	_de_cero()
	var r: Array = []
	for i in 260:
		if i == 180:
			j.position = v.casa + Vector3(4.0, 0.0, 5.0 * Terreno3D.casilla)
		if i == 225:
			j.position = v.casa + Vector3(0.0, 0.0, 3.0 * Terreno3D.casilla)
		v.paso(DT, j)
		r.append(_fila())
		if v.bajo_tierra():
			break
	return r


func _sacar() -> void:
	_de_cero()
	v.position = v.casa + Vector3(-1.2, 0.0, 2.6)
	v.estado = E.SURCO
	v.rumbo = Vector3(1.0, 0.0, 0.15).normalized()
	v.sacar("trampa")


func _tendida(con_golpe: bool) -> Array:
	_sacar()
	var r: Array = []
	for i in 110:
		if con_golpe and i == 20:
			v._via = "golpe"
			v.maestra.receive_damage(8.0)
		v.paso(DT, j)
		r.append(_fila())
		if v.bajo_tierra():
			break
	return r


func _muere(en_piedra: bool) -> Array:
	if en_piedra:
		_de_cero()
	else:
		_sacar()
	for i in 12:
		v.paso(DT, j)
	v.maestra.receive_damage(500.0)
	var r: Array = []
	for i in 90:
		v.paso(DT, j)
		r.append(_fila())
		if not v._cuerpo.visible:
			break
	return r


func _rango(filas: Array, dato: Callable) -> float:
	var x: Array = filas.map(dato)
	return float(x.max()) - float(x.min())


func _mirar(con: Dictionary, sin: Dictionary) -> void:
	var grosor := func(f: Dictionary) -> float: return f["grosor"]
	var alto := func(f: Dictionary) -> float: return (f["nuca"] as Vector3).y
	var sol: Array = con["sol"]
	var calma: Array = sol.slice(0, 180)
	_ok("al sol respira, y antes no", _rango(calma, grosor) > 0.08 and _rango((sin["sol"] as Array).slice(0, 180), grosor) == 0.0, "%.3f" % _rango(calma, grosor))
	var toques: int = 0
	for i in range(1, calma.size()):
		if calma[i]["lengua"] and not calma[i - 1]["lengua"]:
			toques += 1
	_ok("al sol saca la lengua una o dos veces en 6 s", toques in [1, 2], str(toques))
	var vigila: Dictionary = sol[222]
	_ok("al acercarse levanta la cabeza sin dejar la piedra", vigila["estado"] == E.AL_SOL and alto.call(vigila) > alto.call(sol[100]) + 0.2, "%.2f / %.2f" % [alto.call(vigila), alto.call(sol[100])])
	var hacia := Vector3(4.0, 0.0, 5.0 * Terreno3D.casilla).normalized()
	_ok("y la mira", (vigila["frente"] as Vector3).slide(Vector3.UP).normalized().dot(hacia) > 0.97, str(vigila["frente"]))
	_ok("a 3 casillas se entierra, como siempre", sol.any(func(f: Dictionary) -> bool: return f["estado"] == E.SE_ENTIERRA))
	var ten: Array = (con["tendida"] as Array).filter(func(f: Dictionary) -> bool: return f["estado"] == E.TENDIDA)
	_ok("tendida jadea e intenta levantar la cabeza", _rango(ten.slice(10), grosor) > 0.1 and _rango(ten.slice(10), alto) > 0.15, "%.2f u" % _rango(ten.slice(10), alto))
	var recto: Array = (sin["tendida"] as Array).filter(func(f: Dictionary) -> bool: return f["estado"] == E.TENDIDA)
	_ok("antes estaba inmóvil", _rango(recto.slice(10), alto) < 0.001 and _rango(recto.slice(10), grosor) == 0.0)
	# El latigazo: se compara con la tendida sin golpe, que lleva los mismos segundos.
	var des := func(i: int) -> float:
		var x: float = 0.0
		for k in range(0, 8):
			x = maxf(x, (con["golpe"][i]["columna"][k] as Vector3).distance_to(con["tendida"][i]["columna"][k]))
		return x
	_ok("al recibir, un latigazo", float(range(20, 28).map(des).max()) > 0.12 and des.call(18) < 0.001, "%.2f u" % float(range(20, 28).map(des).max()))
	_ok("abre la boca y a los 0,5 s ya ha pasado", range(20, 26).any(func(i: int) -> bool: return con["golpe"][i]["boca"] > 25.0) and des.call(36) < 0.01, "%.3f" % des.call(36))
	for caso in ["muere", "muere_sol"]:
		var m: Array = con[caso]
		var n: int = m.size()
		_ok("%s: se yergue con la boca abierta" % caso, float(m.slice(0, 14).map(alto).max()) > 0.8 and m[8]["boca"] > 30.0, "%.2f" % float(m.slice(0, 14).map(alto).max()))
		_ok("%s: cae y queda panza arriba, aún entera" % caso, alto.call(m[31]) < 0.45 and m[31]["lomo"] < -0.8 and m[31]["alfa"] == 1.0, "alto %.2f · lomo %.2f" % [alto.call(m[31]), m[31]["lomo"]])
		_ok("%s: después se desvanece del todo" % caso, not m[n - 1]["se_ve"] and absf(n * DT - Vibora.T_AGONIA - Vibora.T_DESVANECE) < 0.1, "%.2f s" % (n * DT))
		_ok("%s: desde el golpe no se le puede dar más" % caso, not (m[0]["activas"] as Array).has(true))
	_ok("muere en su piedra: no hay agujero", not con["muere_sol"][5]["agujero"] and con["muere"][5]["agujero"])


func _vuelve() -> void:
	v.volver_a_casa()
	var f: Dictionary = _fila()
	_ok("al reiniciar vuelve entera, enroscada y del derecho", f["alfa"] == 1.0 and f["se_ve"] and f["lomo"] > 0.5 and f["estado"] == E.AL_SOL and not v.muerta)
	var us: int = Time.get_ticks_usec()
	for i in 120:
		v._dibujar_cuerpo()
	var viva: float = (Time.get_ticks_usec() - us) / 120000.0
	_sacar()
	us = Time.get_ticks_usec()
	for i in 120:
		v._dibujar_cuerpo()
	print("INFO  dibujarla cuesta %.2f ms al sol y %.2f ms tendida" % [viva, (Time.get_ticks_usec() - us) / 120000.0])
