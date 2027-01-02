extends 'res://herramientas/escenario_base.gd'
## 2/1/2027 · La siembra del bosque pintado en un hilo (`presentacion/acabado_bosque/pintado/bosque.gd`): los casos que andando casi no se dan.
##   1 · un sector sale igual de una vez que por el hilo;
##   2 · un salto que necesita el sector en curso lo espera y lo monta entero, sin crearlo dos veces;
##   3 · el sector en curso que se queda lejos se descarta;
##   4 · andando no queda ningún sector sin sembrar alrededor ni sobra ninguno lejos;
##   5 · salir del nivel con el hilo en marcha no falla.
## Uso: tools\gd_claude.ps1 prueba_siembra_bosque        (vale sin ventana; comillas simples en `extends`: los hilos van a tiempo real)

const ESCENA: String = "res://escenas/PuestoLeonardo.tscn"

var b: Node = null


func _escenario() -> void:
	Engine.set_meta("lab_sin_raton", true)
	kit_de_pruebas = false
	Partida.carpeta = "user://prueba_siembra_%d/" % Time.get_ticks_usec()
	Partida.ruta_flags_v1 = Partida.carpeta + "flags.json"
	Partida.ruta_misiones_v1 = Partida.carpeta + "misiones.json"
	await cargar(ESCENA, true, 4800)
	if maqueta == null:
		return
	for i in 900:
		b = maqueta.get_node_or_null("Pintura/BosqueV9")
		if b != null and b.listo:
			break
		await avanzar(1)
	_ok("0 el bosque pintado está listo", b != null and b.listo)
	if b == null or not b.listo:
		return
	await _acabar_cola()
	_ok("0 tras cargar no queda nada a medias", b.obra == null and b.cola.is_empty())

	b.set_process(false)
	var k: Vector2i = b.sector
	_quitar(k)
	b._crear(k)
	var directa: PackedByteArray = _datos(b.sectores[k])
	_quitar(k)
	b.cola.append(k)
	b._avanzar_obra()
	_ok("1 el sector va por el hilo", b.obra != null and b.obra.k == k and not b.sectores.has(k))
	for i in 3000:
		if b.obra == null:
			break
		b._avanzar_obra()
		await avanzar(1)
	_ok("1 por el hilo sale igual que de una vez", b.sectores.has(k) and not directa.is_empty() and _datos(b.sectores[k]) == directa, "%d bytes" % directa.size())

	# 2: se encarga un sector del primer anillo y, sin dejarle acabar, se finge un salto que lo necesita.
	_quitar(k)
	var hijos: int = b.get_child_count()
	b.cola.append(k)
	b._avanzar_obra()
	b.sector = k + Vector2i(40, 40)
	b._process(0.0)
	_ok("2 el salto espera al hilo y monta el sector", b.sectores.has(k) and _datos(b.sectores[k]) == directa)
	_ok("2 no lo crea dos veces", b.get_child_count() == hijos + 1, "%d hijos, eran %d" % [b.get_child_count(), hijos])
	b.set_process(true)
	await _acabar_cola()
	b.set_process(false)

	# 3
	_quitar(k)
	b.cola.clear()
	b.cola.append(k)
	b._avanzar_obra()
	b.sector = k + Vector2i(5, 0)
	for i in 3000:
		if b.obra == null:
			break
		b._avanzar_obra()
		await avanzar(1)
	_ok("3 el que se queda lejos se descarta", b.obra == null and not b.sectores.has(k))
	b.sector = Vector2i(-999, -999)
	b.set_process(true)
	await _acabar_cola()

	# 4: de sector en sector, sin saltos mayores que uno.
	var faltan: int = 0
	var sobran: int = 0
	for paso in 3:
		jugador.global_position.x -= float(b.PASO)
		await avanzar(2)
		await _acabar_cola()
		var limite: int = ceili(maqueta._lado * maqueta.S / b.PASO)
		for y in range(-2, 3):
			for x in range(-2, 3):
				var q: Vector2i = b.sector + Vector2i(x, y)
				if q.x >= 0 and q.y >= 0 and q.x < limite and q.y < limite and not b.sectores.has(q):
					faltan += 1
		for q: Vector2i in b.sectores:
			if b._lejos(q):
				sobran += 1
	_ok("4 andando no falta ningún sector ni sobra ninguno", faltan == 0 and sobran == 0, "faltan %d, sobran %d" % [faltan, sobran])

	# 5
	b.set_process(false)
	_quitar(b.sector)
	b.cola.append(b.sector)
	b._avanzar_obra()
	_ok("5 hay un hilo en marcha al salir", b.obra != null and b.obra.tarea >= 0)
	maqueta.queue_free()
	await avanzar(10)
	_ok("5 se sale del nivel sin fallo", not is_instance_valid(b))


func _quitar(k: Vector2i) -> void:
	if b.sectores.has(k):
		b.sectores[k].free()
		b.sectores.erase(k)


func _acabar_cola() -> void:
	for i in 6000:
		if b.obra == null and b.cola.is_empty() and not b.sectores.keys().any(func(q: Vector2i) -> bool: return b._lejos(q)):
			return
		await avanzar(1)


func _datos(nodo: Node3D) -> PackedByteArray:
	var r := PackedByteArray()
	for mi in nodo.find_children("*", "MeshInstance3D", true, false):
		var malla: Mesh = (mi as MeshInstance3D).mesh
		for s in malla.get_surface_count():
			var a: Array = malla.surface_get_arrays(s)
			r.append_array((a[Mesh.ARRAY_VERTEX] as PackedVector3Array).to_byte_array())
			r.append_array((a[Mesh.ARRAY_COLOR] as PackedColorArray).to_byte_array())
	return r
