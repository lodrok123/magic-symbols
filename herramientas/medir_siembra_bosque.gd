extends 'res://herramientas/escenario_base.gd'
## 2/1/2027 · SIEMBRA DEL BOSQUE PINTADO (`presentacion/acabado_bosque/pintado/bosque.gd`): cuánto tarda cada sector y una huella de lo que sale.
## Con ventana (sin ella la GPU no recibe las mallas y el tiempo no vale). Comillas simples en `extends` a propósito: tiempo real.
##   tools\gd_claude.ps1 medir_siembra_bosque -Ventana -ALaVez 1 -Segundos 600 -Extra "salida=C:/ruta/huellas.json"
## Con `referencia=C:/ruta/otra.json` compara las huellas: tienen que ser iguales (el bosque no cambia aunque cambie cómo se reparte el trabajo).
## `escena=Nombre` hace solo una de las tres (y compara solo sus claves). `real=1` usa el camino del juego andando (cola, hilo y montaje por
## fotogramas) y apunta lo que se lleva del hilo principal cada fotograma.

const ESCENAS: Array[String] = ["Bosque01C", "PruebaBosqueProto02", "PuestoLeonardo"]
const SECTORES: int = 16

func _escenario() -> void:
	var salida: String = ""
	var referencia: String = ""
	var solo: String = ""
	var real: bool = false
	for a in OS.get_cmdline_user_args():
		if a.begins_with("salida="): salida = a.trim_prefix("salida=")
		elif a.begins_with("referencia="): referencia = a.trim_prefix("referencia=")
		elif a.begins_with("escena="): solo = a.trim_prefix("escena=")
		elif a == "real=1": real = true
	if solo != "" and not solo in ESCENAS:
		_ok("escena= es una de las tres", false, solo)
		return
	Engine.set_meta("lab_sin_raton", true)
	kit_de_pruebas = false
	Partida.carpeta = "user://medir_siembra_%d/" % Time.get_ticks_usec()
	Partida.ruta_flags_v1 = Partida.carpeta + "flags.json"
	Partida.ruta_misiones_v1 = Partida.carpeta + "misiones.json"
	var antes: Dictionary = {}
	if referencia != "":
		antes = JSON.parse_string(FileAccess.get_file_as_string(referencia)) as Dictionary
	var huellas: Dictionary = {}
	for esc in ESCENAS:
		if solo != "" and esc != solo:
			continue
		await cargar("res://escenas/%s.tscn" % esc, true, 4800)
		if maqueta == null:
			return
		var b: Node = null
		for i in 900:
			b = maqueta.get_node_or_null("Pintura/BosqueV9")
			if b != null and b.listo:
				break
			await avanzar(1)
		_ok("%s: el bosque pintado está listo" % esc, b != null and b.listo)
		if b == null:
			continue
		await avanzar(60)
		b.set_process(false)
		if real:
			# Lo que quedara a medias de la carga, fuera: aquí se mide un sector cada vez.
			if b.obra != null:
				b._terminar_obra()
			b.cola.clear()
		var limite: int = ceili(maqueta._lado * maqueta.S / b.PASO)
		var partes: Dictionary = {"anclas": [], "flora": [], "hierbas": [], "setos": [], "huella": [], "fotograma": [], "vertices": []}
		var hechos: int = 0
		for n in limite * limite:
			if hechos >= SECTORES:
				break
			var k := Vector2i((n * 7) % limite, ((n * 7) / limite + n * 3) % limite)
			if huellas.has("%s %s" % [esc, str(k)]):
				continue
			var nodo: Node3D
			if real:
				nodo = await _sector_real(b, k, partes)
				if nodo == null:
					_ok("%s %s: el sector llega a montarse" % [esc, str(k)], false)
					continue
			else:
				nodo = _sector(b, k, partes)
			huellas["%s %s" % [esc, str(k)]] = _huella(nodo, partes)
			nodo.queue_free()
			hechos += 1
			await avanzar(2)
		for p in partes:
			var l: Array = partes[p]
			l.sort()
			print("@@%s %s: mediana %.1f · máximo %.1f" % [esc, p, float(l[l.size() / 2]) if not l.is_empty() else 0.0, float(l[-1]) if not l.is_empty() else 0.0])
		maqueta.queue_free()
		await avanzar(5)
	if referencia != "":
		if solo != "":
			for h in antes.keys():
				if not String(h).begins_with(solo + " "):
					antes.erase(h)
		var distintas: int = 0
		for h in huellas:
			if antes.get(h, "") != huellas[h]:
				distintas += 1
		_ok("el bosque sale idéntico a la referencia", distintas == 0 and huellas.size() == antes.size(), "%d distintas de %d" % [distintas, huellas.size()])
	if salida != "":
		FileAccess.open(salida, FileAccess.WRITE).store_string(JSON.stringify(huellas, " "))


func _ms(desde: int) -> float:
	return float(Time.get_ticks_usec() - desde) / 1000.0


## Un sector entero de una vez, igual que `_crear`, cronometrado por partes.
func _sector(b: Node, k: Vector2i, partes: Dictionary) -> Node3D:
	var t: int = Time.get_ticks_usec()
	var anclajes: Dictionary = {}
	for loc: Vector3 in b.musgo.anchors:
		if Vector2i((Vector2(loc.x, loc.z) / b.PASO).floor()) == k:
			anclajes[loc] = b.musgo.anchors[loc]
	partes["anclas"].append(_ms(t))
	t = Time.get_ticks_usec()
	var f: Node3D = b.Flora.new()
	b.add_child(f)
	f.grow(maqueta, b.campo.fields, k * b.PASO, b.PASO, anclajes, b.windmat, b.dustmat)
	partes["flora"].append(_ms(t))
	t = Time.get_ticks_usec()
	var h: Node3D = b.Hierbas.new()
	f.add_child(h)
	h.moss = b.musgo
	h.plant(maqueta, b.datos, b.cielo, k * b.PASO, b.PASO)
	partes["hierbas"].append(_ms(t))
	if b.grupos.has(k):
		t = Time.get_ticks_usec()
		var borde: Node3D = b.Setos.new()
		f.add_child(borde)
		borde.generar(b.grupos[k], b.tinta, b.campo.fields.prox7, maqueta._lado * maqueta.S)
		partes["setos"].append(_ms(t))
	t = Time.get_ticks_usec()
	b.huella.update(b.musgo.mask)
	partes["huella"].append(_ms(t))
	return f


## El camino del juego andando: el sector a la cola y un `_avanzar_obra` por fotograma (es lo que `_process` gasta en sembrar).
func _sector_real(b: Node, k: Vector2i, partes: Dictionary) -> Node3D:
	if b.sectores.has(k):
		b.sectores[k].queue_free()
		b.sectores.erase(k)
	b.sector = k
	b.cola.append(k)
	var peor: float = 0.0
	for i in 3000:
		var t: int = Time.get_ticks_usec()
		b._avanzar_obra()
		var ms: float = _ms(t)
		partes["fotograma"].append(ms)
		peor = maxf(peor, ms)
		if b.sectores.has(k):
			break
		await avanzar(1)
	if not b.sectores.has(k):
		return null
	print("  %s: peor fotograma %.1f ms" % [str(k), peor])
	var nodo: Node3D = b.sectores[k]
	b.sectores.erase(k)
	return nodo


## Todos los vértices y colores, por material y en orden: partir una malla en varias no cambia la huella; mover una hoja, sí.
func _huella(nodo: Node3D, partes: Dictionary) -> String:
	var por_material: Dictionary = {}
	var total: int = 0
	for mi in nodo.find_children("*", "MeshInstance3D", true, false):
		var malla: Mesh = (mi as MeshInstance3D).mesh
		for s in malla.get_surface_count():
			var m: Material = malla.surface_get_material(s)
			var clave: String = "viento" if m == maqueta.get_node("Pintura/BosqueV9").windmat else ("polvo" if m == maqueta.get_node("Pintura/BosqueV9").dustmat else ("seto" if m == maqueta.get_node("Pintura/BosqueV9").tinta else "hierba"))
			var a: Array = malla.surface_get_arrays(s)
			if not por_material.has(clave):
				por_material[clave] = [PackedVector3Array(), PackedColorArray()]
			por_material[clave][0].append_array(a[Mesh.ARRAY_VERTEX])
			por_material[clave][1].append_array(a[Mesh.ARRAY_COLOR])
			total += (a[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
	partes["vertices"].append(total)
	var claves: Array = por_material.keys()
	claves.sort()
	var ctx := HashingContext.new()
	ctx.start(HashingContext.HASH_MD5)
	for c in claves:
		ctx.update(String(c).to_utf8_buffer())
		if not por_material[c][0].is_empty():
			ctx.update(por_material[c][0].to_byte_array())
			ctx.update(por_material[c][1].to_byte_array())
	return ctx.finish().hex_encode()
