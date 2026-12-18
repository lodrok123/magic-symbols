extends SceneTree
## R8 (15/12/2026, docs/PLAN_REACTIVIDAD_2026-12-14.md): microclima y vegetación. Sin ventana:
##   godot --headless --fixed-fps 30 --path . --script res://herramientas/prueba_r8_microclima.gd
## Condición del plan: «la pista de viento predice el desplazamiento en los cuatro giros. Sin crecimiento en rutas críticas ni cosecha repetida al cargar».
##   A · en los cuatro giros, la pista del decorado, el empuje del vendaval y el desplazamiento del vapor van hacia el mismo lado; al acabar, todo vuelve.
##   B · el brote: regar una vez, madurar, UNA cosecha, y lo mismo tras recargar en cada estado (sin fruto repetido); nunca bloquea su casilla.

const AGUA := preload("res://nucleo/water_rune.tres")
const FUEGO := preload("res://nucleo/fire_rune.tres")
const Campo = preload("res://mundo/campo_gas_3d.gd")
const GIROS: Array = [Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0), Vector2i(0, -1)]

var _fallos: int = 0
var _mundo: Node3D = null


func _ok(nombre: String, bien: bool, info: String = "") -> void:
	print(("OK    " if bien else "FALLO ") + nombre + "  " + info)
	if not bien:
		_fallos += 1


## Centro de masa (en el plano) de un campo de gas.
func _centro(c) -> Vector2:
	var suma := Vector2.ZERO
	var total: float = 0.0
	for z in range(c.tam.z):
		for y in range(c.tam.y):
			for x in range(c.tam.x):
				var v: float = c.concentracion[c.indice(Vector3i(x, y, z))]
				suma += Vector2(x + 0.5, z + 0.5) * v
				total += v
	return suma / total if total > 0.0 else Vector2.ZERO


func _brote(id: String, celda: Vector2i) -> BroteRegable3D:
	var b := BroteRegable3D.new()
	b.name = id
	b.nivel = "r8"
	b.preparar(celda, "bayas", 2.0, null)
	_mundo.add_child(b)
	return b


func _recargar(b: BroteRegable3D) -> BroteRegable3D:
	var guardado: Dictionary = Flags.i().a_dic()
	var id: String = String(b.name)
	var celda: Vector2i = b.celda
	if b.fruto != null and is_instance_valid(b.fruto):
		b.fruto.free()
	b.free()
	Flags.nuevo()
	Flags.i().desde_dic(guardado)
	var n := _brote(id, celda)
	await process_frame
	await process_frame
	return n


func _initialize() -> void:
	await process_frame
	var filas: PackedStringArray = []
	for y in range(30):
		filas.append("..............................")
	Terreno3D.mapa = filas
	Terreno3D.datos_propios = true
	Terreno3D.fuente = Terreno3D.FuenteCasillas.new()
	Terreno3D.estados.limpiar()
	Flags.nuevo()
	_mundo = Node3D.new()
	root.add_child(_mundo)

	# ---------- A · la pista de viento ----------
	var zona := EstadoZona3D.new()
	_mundo.add_child(zona)
	EstadoZona3D.actual = zona
	var ref := Vector2i(10, 10)
	var dir0: Vector2 = Ocluso3D.VIENTO_DIR
	var racha0: float = Ocluso3D.RACHA_FUERZA
	Microclima3D.restaurar()
	Microclima3D.tic(ref)
	_ok("A sin vendaval no hay pista y el decorado no cambia", Microclima3D.pista == Vector2i.ZERO and Ocluso3D.VIENTO_DIR == dir0 and Microclima3D.cambios == 0)
	for g in GIROS:
		var d: Vector2i = g
		zona.quitar("vendaval")
		_ok("A giro %s: se puede poner el vendaval" % d, zona.poner("vendaval", 0.0, {"direccion": d}))
		Microclima3D.tic(ref)
		var pista := Vector2(Ocluso3D.viento_global().x, Ocluso3D.viento_global().y)
		var empuje: Vector3 = zona.viento_en(ref)
		# El vapor: un campo cerrado con el viento que le da el microclima; se mira hacia dónde se va su centro.
		var campo = Campo.new()
		campo.configurar(Vector3i(12, 12, 12), 0.35, Vector3(-2.1, -0.3, -2.1))
		campo.disipacion = 0.0
		campo.anadir(Vector3(0, 1.5, 0), 1.0)
		var c0: Vector2 = _centro(campo)
		campo.viento = Microclima3D.viento_para_vapor(ref, campo.viento)
		for i in range(30):
			campo.paso(1.0 / 30.0)
		var mov: Vector2 = _centro(campo) - c0
		var vd := Vector2(float(d.x), float(d.y))
		_ok("A giro %s: la pista del decorado apunta hacia donde sopla" % d, pista.dot(vd) > 0.99 and is_equal_approx(Ocluso3D.RACHA_FUERZA, Microclima3D.RACHA_VENDAVAL), str(pista))
		_ok("A giro %s: el empuje a la jugadora va hacia la pista" % d, Vector2(empuje.x, empuje.z).length() > 0.0 and Vector2(empuje.x, empuje.z).normalized().dot(pista) > 0.99, str(empuje))
		_ok("A giro %s: el vapor se desplaza hacia la pista" % d, mov.length() > 0.2 and mov.normalized().dot(pista) > 0.9, "%.2f casillas del campo, coseno %.2f" % [mov.length(), mov.normalized().dot(pista) if mov.length() > 0.0 else 0.0])
	var cambios_giros: int = Microclima3D.cambios
	Microclima3D.tic(ref)
	Microclima3D.tic(ref)
	_ok("A sin cambio de viento no se vuelve a tocar el decorado", Microclima3D.cambios == cambios_giros and cambios_giros == 4, str(cambios_giros))
	zona.quitar("vendaval")
	Microclima3D.tic(ref)
	_ok("A al acabar el vendaval vuelve el viento de siempre", Ocluso3D.VIENTO_DIR == dir0 and is_equal_approx(Ocluso3D.RACHA_FUERZA, racha0) and Microclima3D.pista == Vector2i.ZERO, str(Ocluso3D.VIENTO_DIR))
	var propio := Vector3(0.4, 1.8, 0.0)
	_ok("A sin vendaval el vapor conserva su viento", Microclima3D.viento_para_vapor(ref, propio) == propio)
	Microclima3D.restaurar()
	EstadoZona3D.actual = null
	zona.free()

	# ---------- B · el brote ----------
	var c := Vector2i(6, 6)
	var b := _brote("b1", c)
	await process_frame
	_ok("B el brote seco no bloquea su casilla", not Terreno3D.bloqueada(c) and b.estado == BroteRegable3D.SECO)
	_ok("B el fuego no le hace nada", not b.spell_reacts(FUEGO))
	b.on_spell_hit(FUEGO)
	_ok("B (sigue seco)", b.estado == BroteRegable3D.SECO and b.riegos == 0)
	var seco2 := await _recargar(b)
	_ok("B recargar un brote seco lo deja seco", seco2.estado == BroteRegable3D.SECO and seco2.fruto == null)
	b = seco2
	b.on_spell_hit(AGUA)
	b.on_spell_hit(AGUA)
	_ok("B el agua lo riega una vez (regar lo regado no cuenta)", b.estado == BroteRegable3D.REGADO and b.riegos == 1 and not b.spell_reacts(AGUA), "riegos %d" % b.riegos)
	_ok("B regado no hay fruto todavía", b.fruto == null and String(Flags.i().valor(b.flag(), "")) == "regado")
	for i in range(30 * 3):
		await process_frame
	_ok("B a los 2 s madura y aparece la planta de siempre", b.estado == BroteRegable3D.MADURO and b.fruto != null and b.fruto.is_inside_tree() and not b.fruto.recogido_ya, b.estado)
	_ok("B madura no bloquea su casilla", not Terreno3D.bloqueada(c))
	# Recargar maduro: sigue maduro, con UN fruto.
	b = await _recargar(b)
	_ok("B recargar maduro: sigue maduro con un fruto por coger", b.estado == BroteRegable3D.MADURO and b.fruto != null and not b.fruto.recogido_ya)
	var objeto: String = b.fruto.objeto
	var n0: int = Estado.i().cuenta(objeto)
	var cogido: bool = b.fruto.recoger()
	_ok("B se coge: UNA cosecha", cogido and b.estado == BroteRegable3D.COSECHADO and b.cosechas == 1 and String(Flags.i().valor(b.flag(), "")) == "cosechado", "objeto «%s»" % objeto)
	_ok("B cogerlo otra vez no da nada", not b.fruto.recoger() and b.cosechas == 1)
	_ok("B la mochila tiene lo que daba la mata y no más", Estado.i().cuenta(objeto) == n0 + b.fruto.cantidad, "%d → %d" % [n0, Estado.i().cuenta(objeto)])
	# Recargar cosechado: la mata vacía, sin fruto que coger. Y regarla no la reinicia.
	b = await _recargar(b)
	_ok("B recargar cosechado: mata vacía, nada que coger", b.estado == BroteRegable3D.COSECHADO and b.fruto != null and b.fruto.recogido_ya and not b.fruto.recoger() and b.cosechas == 0)
	b.on_spell_hit(AGUA)
	_ok("B regar la mata cosechada no la reinicia", b.estado == BroteRegable3D.COSECHADO and not b.regar())
	# Regado y recargar sin esperar: «volver después» = ya creció.
	var b2 := _brote("b2", Vector2i(9, 6))
	await process_frame
	b2.regar()
	b2 = await _recargar(b2)
	_ok("B regado y al volver: maduro (creció mientras no estábamos), una sola mata", b2.estado == BroteRegable3D.MADURO and b2.fruto != null and not b2.fruto.recogido_ya)
	# El suelo mojado de su casilla también lo riega.
	var b3 := _brote("b3", Vector2i(12, 6))
	await process_frame
	Terreno3D.estados.poner(Vector2i(12, 6), EstadosSuelo3D.MOJADA, true)
	for i in range(30):
		await process_frame
	_ok("B el suelo mojado de su casilla lo riega", b3.estado != BroteRegable3D.SECO and b3.riegos == 1, b3.estado)
	# Dos brotes distintos no comparten bandera.
	_ok("B cada brote tiene su identidad", b.flag() != b2.flag() and b2.flag() != b3.flag(), "%s · %s" % [b.flag(), b2.flag()])

	Terreno3D.estados.limpiar()
	Flags.nuevo()
	print("FALLOS: %d" % _fallos)
	quit(1 if _fallos > 0 else 0)
