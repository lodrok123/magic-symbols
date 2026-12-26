extends SceneTree
## 20/12 (rendimiento del vapor): el campo de gas acelerado da EXACTAMENTE lo mismo que el de antes.
## Uso: godot --headless --path . --script res://herramientas/prueba_campo_gas_identico.gd -- <ruta absoluta del campo_gas_3d.gd original>
## Compara concentración, pérdida y versión, celda a celda y al bit, en varios casos (con y sin bloqueos, viento, flujo_local).

const Nuevo = preload("res://mundo/campo_gas_3d.gd")
var fallos: int = 0


func _init() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var Viejo: GDScript = load(args[0]) if args.size() > 0 else null
	if Viejo == null:
		print("FALTA el campo original (ruta absoluta como argumento)")
		quit(2)
		return
	var casos: Array = [
		["vapor 12³ sin bloqueos", Vector3i(12, 12, 12), 0.35, Vector3(0.4, 1.8, 0), 0.04, 0, false],
		["vapor 12³ con suelo y pared", Vector3i(12, 12, 12), 0.35, Vector3(0.4, 1.8, 0), 0.04, 1, false],
		["viento negativo", Vector3i(12, 12, 12), 0.35, Vector3(-2.5, 0.6, -1.3), 0.04, 1, false],
		["no cúbico 18×12×16", Vector3i(18, 12, 16), 0.12, Vector3(0.08, 0.35, 0), 0.25, 2, false],
		["flujo_local", Vector3i(10, 8, 9), 0.3, Vector3.ZERO, 0.15, 1, true],
	]
	for c in casos:
		_comparar(Viejo, c)
	_tiempo(Viejo)
	print("@@RESULTADO %s · %d fallos" % ["IDÉNTICO" if fallos == 0 else "DISTINTO", fallos])
	quit(0 if fallos == 0 else 1)


func _montar(S: Script, c: Array) -> RefCounted:
	var g: RefCounted = S.new()
	var tam: Vector3i = c[1]
	g.configurar(tam, c[2], Vector3(-1, -0.2, -1))
	g.viento = c[3]
	g.disipacion = c[4]
	if c[6]:
		g.flujo_local = func(p: Vector3) -> Vector3: return Vector3(sin(p.x * 3.0), 0.8 + cos(p.z * 2.0), p.y - 0.5)
	var rng := RandomNumberGenerator.new()
	rng.seed = 1234
	if int(c[5]) >= 1:
		for z in tam.z:
			for x in tam.x:
				g.bloquear(Vector3i(x, 0, z), true)
				if x == 3 and z > 2:
					for y in tam.y:
						g.bloquear(Vector3i(x, y, z), true)
	if int(c[5]) >= 2:
		for k in 40:
			g.bloquear(Vector3i(rng.randi_range(0, tam.x - 1), rng.randi_range(0, tam.y - 1), rng.randi_range(0, tam.z - 1)), true)
	g.anadir(g.origen + Vector3(tam / 2) * g.lado, 2.0)
	g.anadir(g.origen + Vector3(1, 2, 1) * g.lado, 0.7)
	return g


func _comparar(Viejo: Script, c: Array) -> void:
	var a: RefCounted = _montar(Viejo, c)
	var b: RefCounted = _montar(Nuevo, c)
	for paso in 80:
		a.paso(0.1)
		b.paso(0.1)
		if paso == 30:
			a.anadir(a.origen + Vector3(2, 3, 2) * a.lado, 1.0)
			b.anadir(b.origen + Vector3(2, 3, 2) * b.lado, 1.0)
	var ca: PackedFloat32Array = a.concentracion
	var cb: PackedFloat32Array = b.concentracion
	var distintas: int = 0
	for i in ca.size():
		if ca[i] != cb[i]:
			distintas += 1
	var ok: bool = distintas == 0 and a.perdida == b.perdida and a.version == b.version and a.total() == b.total()
	if not ok:
		fallos += 1
	print("@@CASO %-28s %s · celdas distintas %d · pérdida %.9f / %.9f · versión %d / %d · total %.9f / %.9f" % [c[0], "OK" if ok else "FALLA", distintas, a.perdida, b.perdida, a.version, b.version, a.total(), b.total()])


func _tiempo(Viejo: Script) -> void:
	var c: Array = ["t", Vector3i(12, 12, 12), 0.35, Vector3(0.4, 1.8, 0), 0.04, 1, false]
	for S in [Viejo, Nuevo]:
		var g: RefCounted = _montar(S, c)
		for k in 25:
			g._avanzar(0.1)                     # que se extienda (como una nube a medio crecer)
		var u: int = Time.get_ticks_usec()
		for k in 20:
			g._avanzar(0.1)
		print("@@TIEMPO %s: %.2f ms por tic" % ["antes" if S == Viejo else "ahora", (Time.get_ticks_usec() - u) / 20000.0])
