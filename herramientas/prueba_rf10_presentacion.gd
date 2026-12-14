extends SceneTree
## RF10 (15/12/2026, docs/PLAN_REACTIVIDAD_2026-12-14.md): limitar SOLO la presentación. Sin ventana:
##   godot --headless --fixed-fps 30 --path . --script res://herramientas/prueba_rf10_presentacion.gd
## Una escena cargada (una fila de setos que arde en cadena, cuencos que revientan en vapor y troncos que caen al agua) se repite con la presentación en ALTA,
## en BAJA, en SILENCIO y con la fila en los cuatro giros. La traza LÓGICA (qué prende, qué se consume, qué entra en el agua y cuándo; cuánto vapor y cuánta agua
## hay) tiene que ser la misma. Además: en baja el tope tiene que haber mordido (si no, la prueba no prueba nada) y no queda trabajo pendiente.

const FUEGO := preload("res://nucleo/fire_rune.tres")
const N_SETOS: int = 9
const N_CUENCOS: int = 4
const N_TRONCOS: int = 6
const PASOS: int = 30 * 22
const GIROS: Array = [Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0), Vector2i(0, -1)]

var _fallos: int = 0


func _ok(nombre: String, bien: bool, info: String = "") -> void:
	print(("OK    " if bien else "FALLO ") + nombre + "  " + info)
	if not bien:
		_fallos += 1


func _terreno() -> void:
	var filas: PackedStringArray = []
	for y in range(60):
		filas.append("............................................................")
	Terreno3D.mapa = filas
	Terreno3D.datos_propios = true
	Terreno3D.fuente = Terreno3D.FuenteCasillas.new()
	Terreno3D.estados.limpiar()


## Monta la escena, la deja correr PASOS pasos físicos y devuelve {"traza": Array[String], "cuenta": Dictionary}.
func _escena(nivel: int, silencio: bool, giro: Vector2i) -> Dictionary:
	_terreno()
	seed(20261215)
	CalidadPresentacion.restaurar()
	CalidadPresentacion.nivel = nivel
	CalidadPresentacion.silencio = silencio
	var raiz := Node3D.new()
	root.add_child(raiz)
	var fx := Vfx3D.new()
	raiz.add_child(fx)
	var traza: Array = []
	var paso: Array = [0]
	var centro := Vector2i(30, 30)
	# Fuego: una fila de setos pegados, desde el centro hacia `giro`. Se prende el primero.
	var setos: Array = []
	for i in range(N_SETOS):
		var s := Reactivo3D.new()
		var c: Vector2i = centro + giro * (i + 2)
		s.preparar("seto", c, "", fx, null)
		s.position = Terreno3D.centro_de(c, 0.0)
		raiz.add_child(s)
		setos.append(s)
		s.connect("consumido", func(_a: Variant = null, _b: Variant = null) -> void: traza.append("p%d seto%d se consume" % [paso[0], i]))
	# Vapor: cuencos en la perpendicular, lejos de la fila (no dependen del giro).
	var cuencos: Array = []
	for i in range(N_CUENCOS):
		var q := Reactivo3D.new()
		var c: Vector2i = Vector2i(8 + i * 3, 8)
		q.preparar("cuenco", c, "", fx, null)
		q.position = Terreno3D.centro_de(c, 0.0)
		raiz.add_child(q)
		cuencos.append(q)
	# Agua: un estanque aparte con troncos que caen escalonados.
	var agua := AguaSim3D.new()
	agua.configurar(6, 6, 3, 2.3, func(_c): return 0.0, func(_c): return false)
	for y in range(6):
		for x in range(6):
			agua.llenar_casilla(Vector2i(x, y), 0.6)
	var masa0: float = agua.volumen_total()
	var suelo := StaticBody3D.new()
	var col := CollisionShape3D.new()
	var caja := BoxShape3D.new()
	caja.size = Vector3(13.8, 1.0, 13.8)
	col.shape = caja
	suelo.add_child(col)
	raiz.add_child(suelo)
	suelo.global_position = Vector3(6.9, -0.5, 6.9)
	var troncos: Array = []
	for i in range(N_TRONCOS):
		var f := Flotador3D.new()
		f.agua = agua
		raiz.add_child(f)
		f.freeze = true                         # quietos hasta que empieza la cuenta: el paso 0 es el mismo en todas las repeticiones
		f.global_position = Vector3(2.0 + 1.9 * i, 1.6 + 0.9 * i, 3.0 + 1.3 * (i % 3))
		troncos.append(f)
		f.entro_agua.connect(func() -> void: traza.append("p%d tronco%d entra" % [paso[0], i]))
		f.salio_agua.connect(func() -> void: traza.append("p%d tronco%d sale" % [paso[0], i]))
	await process_frame
	await physics_frame
	for f in troncos:
		(f as Flotador3D).freeze = false
	var ardia: Array = []
	for i in range(N_SETOS):
		ardia.append(false)
	(setos[0] as Reactivo3D).on_spell_hit(FUEGO, Vector3.ZERO)
	for i in range(N_CUENCOS):
		(cuencos[i] as Reactivo3D).on_spell_hit(FUEGO, Vector3.ZERO)
	var vivos_max: int = 0
	for n in range(PASOS):
		paso[0] = n
		await physics_frame
		agua.paso(1.0 / 30.0)
		Terreno3D.estados.avanzar(1.0 / 30.0)
		for i in range(N_SETOS):
			var s: Variant = setos[i]
			var arde: bool = is_instance_valid(s) and bool((s as Reactivo3D).is_lit)
			if arde and not bool(ardia[i]):
				traza.append("p%d seto%d prende" % [n, i])
			ardia[i] = arde
		if n % 90 == 0:
			var vapor: int = 0
			for dy in range(-4, 5):
				for i in range(N_CUENCOS):
					for dx in range(-1, 2):
						vapor += int(Terreno3D.estados.tiene(Vector2i(8 + i * 3 + dx, 8 + dy), EstadosSuelo3D.VAPOR))
			traza.append("p%d vapor %d · cuencos llenos %d" % [n, vapor, cuencos.filter(func(q): return bool(q.get("_lleno_agua"))).size()])
		vivos_max = maxi(vivos_max, fx.get_child_count())
	traza.append("fin · agua %.4f · setos en pie %d · entradas %d" % [agua.volumen_total() - masa0, setos.filter(func(s): return is_instance_valid(s) and not (s as Node).is_queued_for_deletion()).size(),
		troncos.reduce(func(ac, f): return ac + int(f.entradas), 0)])
	var cuenta: Dictionary = {"pedidas": CalidadPresentacion.pedidas.duplicate(), "descartadas": CalidadPresentacion.descartadas.duplicate(), "emitidas": CalidadPresentacion.emitidas.duplicate(),
		"pendientes": CalidadPresentacion.pendientes(), "hijos_fx_max": vivos_max}
	raiz.queue_free()
	await process_frame
	await process_frame
	CalidadPresentacion.restaurar()
	return {"traza": traza, "cuenta": cuenta}


## Compara dos trazas. Fuego, vapor y balance: EXACTOS (mismo paso). Los cruces de agua de los troncos (cuerpos rígidos que caen): mismo orden y mismo tronco,
## con TOLERANCIA de paso, porque la misma escena repetida sin cambiar nada ya varía ±1 paso (medido el 15/12: es el suelo de ruido de la física, no la presentación).
const TOLERANCIA_TRONCOS: int = 2

func _diferencia(a: Array, b: Array) -> String:
	var ea: Array = a.filter(func(l): return not String(l).contains("tronco"))
	var eb: Array = b.filter(func(l): return not String(l).contains("tronco"))
	for i in range(maxi(ea.size(), eb.size())):
		var x: String = String(ea[i]) if i < ea.size() else "(nada)"
		var y: String = String(eb[i]) if i < eb.size() else "(nada)"
		if x != y:
			return "«%s» ≠ «%s»" % [x, y]
	var ta: Dictionary = _cruces(a)
	var tb: Dictionary = _cruces(b)
	if ta.keys() != tb.keys():
		return "cruces distintos: %s ≠ %s" % [ta.keys(), tb.keys()]
	for k in ta:
		if (ta[k] as Array).size() != (tb[k] as Array).size():
			return "%s: %s ≠ %s" % [k, ta[k], tb[k]]
		for i in range((ta[k] as Array).size()):
			if absi(int(ta[k][i]) - int(tb[k][i])) > TOLERANCIA_TRONCOS:
				return "%s: paso %d ≠ %d" % [k, ta[k][i], tb[k][i]]
	return ""


## {"tronco3 entra": [pasos…]} con las claves ordenadas.
func _cruces(t: Array) -> Dictionary:
	var d: Dictionary = {}
	for l in t:
		var s: String = String(l)
		if not s.contains("tronco"):
			continue
		var sp: int = s.find(" ")
		var k: String = s.substr(sp + 1)
		if not d.has(k):
			d[k] = []
		(d[k] as Array).append(int(s.substr(1, sp - 1)))
	var orden: Array = d.keys()
	orden.sort()
	var res: Dictionary = {}
	for k in orden:
		res[k] = d[k]
	return res

func _initialize() -> void:
	await process_frame
	var alta: Dictionary = await _escena(CalidadPresentacion.ALTA, false, GIROS[0])
	var traza: Array = alta["traza"]
	print("traza (alta): %d líneas" % traza.size())
	for l in traza:
		print("   ", l)
	print("alta: ", alta["cuenta"])
	_ok("0 la escena hace cosas: la fila arde entera, hay vapor y los troncos entran", traza.filter(func(l): return String(l).ends_with("prende")).size() == N_SETOS
		and traza.filter(func(l): return String(l).ends_with("entra")).size() >= N_TRONCOS and traza.any(func(l): return String(l).contains("vapor 20")), "%d líneas" % traza.size())
	var alta2: Dictionary = await _escena(CalidadPresentacion.ALTA, false, GIROS[0])
	_ok("1 la escena es repetible (dos veces en alta dan la misma traza)", _diferencia(traza, alta2["traza"]) == "", _diferencia(traza, alta2["traza"]))
	var baja: Dictionary = await _escena(CalidadPresentacion.BAJA, false, GIROS[0])
	print("baja: ", baja["cuenta"])
	_ok("2 en BAJA el tope ha mordido (se han descartado avisos)", CalidadPresentacion.total(baja["cuenta"]["descartadas"]) > 0, str(baja["cuenta"]["descartadas"]))
	_ok("2 y se han pedido los mismos avisos que en alta (la lógica pide lo mismo)", baja["cuenta"]["pedidas"] == alta["cuenta"]["pedidas"], "%s / %s" % [baja["cuenta"]["pedidas"], alta["cuenta"]["pedidas"]])
	_ok("2 misma traza lógica en BAJA que en ALTA", _diferencia(traza, baja["traza"]) == "", _diferencia(traza, baja["traza"]))
	_ok("2 no queda trabajo pendiente y los efectos vivos no crecen", int(baja["cuenta"]["pendientes"]) == 0 and int(baja["cuenta"]["hijos_fx_max"]) <= int(alta["cuenta"]["hijos_fx_max"]),
		"vivos a la vez: baja %d · alta %d" % [baja["cuenta"]["hijos_fx_max"], alta["cuenta"]["hijos_fx_max"]])
	var mudo: Dictionary = await _escena(CalidadPresentacion.ALTA, true, GIROS[0])
	print("silencio: ", mudo["cuenta"])
	_ok("3 en SILENCIO no ha sonado nada y se pidió lo mismo", int((mudo["cuenta"]["emitidas"] as Dictionary).get("sonido", 0)) == 0 and int((mudo["cuenta"]["pedidas"] as Dictionary).get("sonido", 0)) > 0
		and mudo["cuenta"]["pedidas"] == alta["cuenta"]["pedidas"], str(mudo["cuenta"]["pedidas"]))
	_ok("3 misma traza lógica en SILENCIO", _diferencia(traza, mudo["traza"]) == "", _diferencia(traza, mudo["traza"]))
	for g in range(1, 4):
		var giro: Dictionary = await _escena(CalidadPresentacion.BAJA if g % 2 == 1 else CalidadPresentacion.ALTA, g == 2, GIROS[g])
		_ok("4 giro %d (%s): misma traza lógica" % [g, GIROS[g]], _diferencia(traza, giro["traza"]) == "", _diferencia(traza, giro["traza"]))
	Terreno3D.estados.limpiar()
	print("FALLOS: %d" % _fallos)
	quit(1 if _fallos > 0 else 0)
