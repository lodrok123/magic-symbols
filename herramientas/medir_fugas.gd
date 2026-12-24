extends "res://herramientas/escenario_base.gd"
## MIDE FUGAS DE MEMORIA (21/12/2026). Repite lo mismo varias veces y mira qué crece de una vuelta a la siguiente: objetos, nodos, recursos, nodos huérfanos (creados y nunca
## metidos en el árbol ni liberados), memoria, y las variables estáticas de los scripts del juego (sobreviven al cambio de nivel).
## La primera vuelta no cuenta: ahí se llenan las cachés. Lo que sigue creciendo después es fuga.
##
##   godot --headless --fixed-fps 30 --path . --script res://herramientas/medir_fugas.gd -- viajes [vueltas] [NivelA,NivelB]
##   godot --headless --fixed-fps 30 --path . --script res://herramientas/medir_fugas.gd -- hechizos [rondas]
##   godot --headless --fixed-fps 30 --path . --script res://herramientas/medir_fugas.gd -- nivel <Nivel>
## Un nivel de la lista de `viajes` puede llevar su entrada (`MonteSumicio:desde_fraga`); sin ella se usa `inicio`. La lista `ruta` son los niveles de Niveles.RUTA_DEMO, cada uno una vez.
## Con `--verbose` Godot enseña además, al cerrar, cada objeto que quedó vivo.

const CARPETAS: Array = ["nucleo", "jugador", "magia", "enemigos", "mundo", "objetos", "presentacion", "escenas"]
const ELEMENTOS: Array = ["fuego", "agua", "tierra", "hielo", "rayo", "viento", "magma"]
const GLIFOS: Array = [["flecha"], ["muro"], ["haz"], ["raido"], ["flecha", "rebote"], ["suelo"]]
const TOLERANCIA_OBJETOS: int = 40          ## objetos de más por vuelta que se dan por ruido (sonidos y tweens a medias)

var _estaticas: Dictionary = {}             ## ruta -> [nombres de sus static var]
var _claves: Dictionary = {}                ## "ruta:variable" -> {clave: true} de los diccionarios, en la última foto
var _claves_nuevas: Dictionary = {}         ## "ruta:variable" -> las claves que han entrado desde la foto anterior


func _escenario() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var modo: String = args[0] if args.size() > 0 else "viajes"
	_leer_estaticas()
	if modo == "nivel":
		await _nivel(args[1])
	elif modo == "hechizos":
		await _hechizos(int(args[1]) if args.size() > 1 else 4)
	else:
		var niveles: PackedStringArray = args[2].split(",") if args.size() > 2 else PackedStringArray(["Cueva_Terrafina", "Bosque01Prototipo01"])
		if niveles == PackedStringArray(["ruta"]):
			niveles = PackedStringArray([Niveles.RUTA_DEMO[0][0]])
			for t in Niveles.RUTA_DEMO:                                    # 24/12: la ruta pasa dos veces por el Bosque 02 y el puesto
				if not Array(niveles).any(func(n: String) -> bool: return n.get_slice(":", 0) == String(t[2]).get_slice(":", 0)):
					niveles.append(String(t[2]))
		await _viajes(int(args[1]) if args.size() > 1 else 3, niveles)


func _viajes(vueltas: int, niveles: PackedStringArray) -> void:
	kit_de_pruebas = false
	await cargar(Niveles.escena_de(niveles[0].get_slice(":", 0)), true)
	current_scene = maqueta
	var fotos: Array = []
	for v in range(vueltas):
		for i in range(1, niveles.size() + 1):
			var destino: String = niveles[i % niveles.size()]
			var t0: int = Time.get_ticks_msec()
			if not Niveles.ir_a(current_scene, destino if ":" in destino else destino + ":inicio"):
				_ok("viaje a %s" % destino, false, Niveles.ultimo_aviso)
				return
			while Niveles.en_curso and Time.get_ticks_msec() - t0 < 180000:
				await process_frame
			_ok("vuelta %d: llega a %s" % [v + 1, destino], not Niveles.en_curso, "%d ms" % (Time.get_ticks_msec() - t0))
		await avanzar_s(8.0)
		fotos.append(_foto("vuelta %d" % (v + 1)))
	_comparar(fotos)


## Monta un nivel, juega unos segundos, abre los menús, lo quita y mira qué queda. Sirve sobre todo para leer los errores que imprime Godot.
func _nivel(nombre: String) -> void:
	kit_de_pruebas = false
	var antes: int = Pieza3D._abiertas.size()
	await cargar(Niveles.escena_de(nombre) if Niveles.escena_de(nombre) != "" else nombre, true)
	current_scene = maqueta
	if lanzador != null:
		for g in [["flecha"], ["muro"], ["haz"]]:
			lanzar("fuego", g, Vector3.RIGHT)
			await avanzar_s(1.0)
		for k in [KEY_I, KEY_I, KEY_T, KEY_T, KEY_M, KEY_M]:
			_tecla(k, true)
			await avanzar(4)
			_tecla(k, false)
			await avanzar(20)
		await avanzar_s(6.0)
	# que acabe de leer los niveles vecinos: si se cierra a media lectura, Godot imprime decenas de «Could not preload» que no son del nivel
	var t0: int = Time.get_ticks_msec()
	while Niveles._precarga_en_marcha and Time.get_ticks_msec() - t0 < 120000:
		await process_frame
	_foto("%s montado" % nombre)
	lanzador = null
	jugador = null
	maqueta.queue_free()
	maqueta = null
	await avanzar_s(4.0)
	var f: Dictionary = _foto("%s quitado (bibliotecas %d)" % [nombre, Pieza3D._abiertas.size() - antes])
	print("  huérfanos sin dueño: %s" % [f.quien])
	print("  en la raíz: %s" % [f.raiz])


func _hechizos(rondas: int) -> void:
	await cargar()
	var fotos: Array = []
	for r in range(rondas):
		var salen: int = 0
		for e in ELEMENTOS:
			for g in GLIFOS:
				lanzador.set("tinta", 9999.0)
				if lanzar(e, g, Vector3.RIGHT.rotated(Vector3.UP, 0.7 * salen)):
					salen += 1
				await avanzar_s(0.6)
		await avanzar_s(40.0)              # que se apaguen fuegos, charcos y muros
		var f: Dictionary = _foto("ronda %d (%d hechizos)" % [r + 1, salen])
		fotos.append(f)
	_comparar(fotos)


# --------------------------------------------------------------------------------------------------------------------- medir

func _foto(nombre: String) -> Dictionary:
	var f: Dictionary = {
		"nombre": nombre,
		"objetos": int(Performance.get_monitor(Performance.OBJECT_COUNT)),
		"nodos": int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)),
		"recursos": int(Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT)),
		"huerfanos": int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)),
		"memoria_mb": Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0,
		"video_mb": Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0,
		"clases": _clases(), "quien": _huerfanos(), "estaticas": _medir_estaticas(), "raiz": _hijos_raiz()}
	print("FOTO %s: objetos %d · nodos %d · recursos %d · huérfanos %d · memoria %.1f MB · vídeo %.1f MB" % [nombre, f.objetos, f.nodos, f.recursos, f.huerfanos, f.memoria_mb, f.video_mb])
	return f


func _comparar(fotos: Array) -> void:
	if fotos.size() < 3:
		print("(hacen falta 3 vueltas para juzgar: la primera llena las cachés)")
		return
	var a: Dictionary = fotos[1]
	var b: Dictionary = fotos[-1]
	var n: int = fotos.size() - 2
	print("\n--- de «%s» a «%s» ---" % [a.nombre, b.nombre])
	for k in ["objetos", "nodos", "recursos", "huerfanos"]:
		print("  %s: %+d" % [k, b[k] - a[k]])
	print("  memoria: %+.1f MB" % (b.memoria_mb - a.memoria_mb))
	_diferencias("nodos del árbol", a.clases, b.clases)
	_diferencias("nodos huérfanos", a.quien, b.quien)
	_diferencias("hijos de la raíz", a.raiz, b.raiz)
	_diferencias("variables estáticas", a.estaticas, b.estaticas)
	print("  huérfanos en la última que no son plantillas de `Pieza3D._abiertas`: %s" % [b.quien])
	_ok("los objetos no crecen de una vuelta a otra", b.objetos - a.objetos <= TOLERANCIA_OBJETOS * n, "%+d en %d vueltas" % [b.objetos - a.objetos, n])
	_ok("no se acumulan nodos huérfanos", b.huerfanos <= a.huerfanos, "%d → %d" % [a.huerfanos, b.huerfanos])


func _diferencias(titulo: String, a: Dictionary, b: Dictionary) -> void:
	var l: Array = []
	for k in b:
		var d: int = int(b[k]) - int(a.get(k, 0))
		if d != 0:
			l.append([d, k])
	l.sort_custom(func(x: Array, y: Array) -> bool: return x[0] > y[0])
	if not l.is_empty():
		print("  %s que cambian:" % titulo)
		for x in l.slice(0, 25):
			print("    %+d  %s" % x)
			if not (_claves_nuevas.get(x[1], []) as Array).is_empty():
				print("          claves nuevas (%d): %s" % [(_claves_nuevas[x[1]] as Array).size(), (_claves_nuevas[x[1]] as Array).slice(0, 6)])


static func _firma(n: Node) -> String:
	var s: Script = n.get_script()
	return "%s %s" % [n.get_class(), s.resource_path.get_file() if s != null and s.resource_path != "" else ""]


func _clases() -> Dictionary:
	var r: Dictionary = {}
	var pila: Array = [root]
	while not pila.is_empty():
		var n: Node = pila.pop_back()
		var k: String = _firma(n)
		r[k] = int(r.get(k, 0)) + 1
		pila.append_array(n.get_children(true))
	return r


func _hijos_raiz() -> Dictionary:
	var r: Dictionary = {}
	for n in root.get_children():
		var k: String = "%s %s" % [_firma(n), String(n.name).rstrip("0123456789")]
		r[k] = int(r.get(k, 0)) + 1
	return r


func _huerfanos() -> Dictionary:
	var r: Dictionary = {}
	for id in Node.get_orphan_node_ids():
		var n: Node = instance_from_id(id) as Node
		if n == null or n.get_parent() != null or Pieza3D._abiertas.values().has(n):
			continue
		var k: String = "%s «%s» (%d hijos)" % [_firma(n), String(n.name).rstrip("0123456789"), n.get_child_count()]
		r[k] = int(r.get(k, 0)) + 1
	return r


# --------------------------------------------------------------------------------------------------------------------- variables estáticas

func _leer_estaticas() -> void:
	var re := RegEx.create_from_string("(?m)^static var (\\w+)")
	var pila: Array = CARPETAS.map(func(c: String) -> String: return "res://" + c)
	while not pila.is_empty():
		var dir: String = pila.pop_back()
		for d in DirAccess.get_directories_at(dir):
			pila.append(dir + "/" + d)
		for a in DirAccess.get_files_at(dir):
			if a.ends_with(".gd"):
				var nombres: Array = []
				for m in re.search_all(FileAccess.get_file_as_string(dir + "/" + a)):
					nombres.append(m.get_string(1))
				if not nombres.is_empty():
					_estaticas[dir + "/" + a] = nombres


## Elementos (contados a fondo) de cada variable estática de colección. Avisa de las que guardan objetos ya liberados o nodos fuera del árbol.
func _medir_estaticas() -> Dictionary:
	var r: Dictionary = {}
	for ruta in _estaticas:
		if not ResourceLoader.has_cached(ruta):
			continue
		var s: Script = load(ruta)
		for nombre in _estaticas[ruta]:
			var cuenta: Dictionary = {"n": 0, "muertos": 0, "nodos": 0}
			var v: Variant = s.get(nombre)
			_contar(v, cuenta, 0)
			var k: String = "%s:%s" % [String(ruta).trim_prefix("res://"), nombre]
			if v is Dictionary:
				var antes: Dictionary = _claves.get(k, {})
				var ahora: Dictionary = {}
				var nuevas: Array = []
				for x in v:
					ahora[str(x)] = true
					if not antes.has(str(x)):
						nuevas.append(str(x).left(110))
				_claves[k] = ahora
				_claves_nuevas[k] = nuevas
			if cuenta.n > 0:
				r[k] = cuenta.n
			if cuenta.muertos > 0:
				r[k + " (objetos ya liberados)"] = cuenta.muertos
			if cuenta.nodos > 0:
				r[k + " (nodos fuera del árbol)"] = cuenta.nodos
	return r


func _contar(v: Variant, cuenta: Dictionary, hondo: int) -> void:
	if hondo > 4:
		return
	match typeof(v):
		TYPE_ARRAY:
			cuenta.n += (v as Array).size()
			for x in v:
				_contar(x, cuenta, hondo + 1)
		TYPE_DICTIONARY:
			cuenta.n += (v as Dictionary).size()
			for x in v:
				_contar(x, cuenta, hondo + 1)
				_contar(v[x], cuenta, hondo + 1)
		TYPE_OBJECT:
			if not is_instance_valid(v):
				if not is_same(v, null):
					cuenta.muertos += 1
			elif v is Node and not (v as Node).is_inside_tree():
				cuenta.nodos += 1
