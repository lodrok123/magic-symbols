extends "res://herramientas/escenario_base.gd"
## 21/12/2026 · QUÉ USA DE VERDAD LA RUTA (bloque 5, build ligera). La parte de Godot de `herramientas/recursos_ruta.py`; el informe y las cuentas las hace él. Dos modos:
##   -- cierre            Fuentes 1 y 3. Desde las escenas de los niveles de `Niveles.RUTA_DEMO`, la escena principal (el menú) y los autoloads, recorre las dependencias
##                        estáticas (`ResourceLoader.get_dependencies`, recursivo) y, en cada script alcanzable, lo que dice su texto: rutas `res://` escritas, clases (`class_name`
##                        que nombra) y carpetas que se cargan componiendo el nombre (`"res://…/" + nombre`, `"res://…/%s.glb" % nombre`). Escribe output/recorte/cierre.json.
##   -- nivel <Nivel>     Fuente 2. Monta el nivel de verdad, espera a que esté listo, lanza cada hechizo de la ruta y apunta qué recursos del proyecto quedan cargados
##                        (`ResourceLoader.has_cached`) tras montarlo y después de cada tanda de hechizos. Escribe output/recorte/cargados_<Nivel>.json.
##   godot --headless --fixed-fps 30 --path . --script res://herramientas/recursos_ruta.gd -- cierre
##   godot --headless --fixed-fps 30 --path . --script res://herramientas/recursos_ruta.gd -- nivel BosqueCabana
## No cambia ningún archivo del proyecto: solo escribe en output/recorte/.

const Exportador = preload("res://herramientas/generador_mapas/exportador_mapa.gd")
const SALIDA: String = "res://output/recorte/"
const EXT_SIN_DEPENDENCIAS: PackedStringArray = ["png", "jpg", "jpeg", "webp", "svg", "ogg", "wav", "mp3", "exr", "hdr", "ttf", "otf", "txt", "json", "tsv", "csv", "md", "cfg", "import", "uid"]
const EXT_TEXTO_CON_RUTAS: PackedStringArray = ["txt", "json", "tsv", "csv"]      ## datos que pueden nombrar recursos con su ruta entera
const TANDA_HECHIZOS: int = 6              ## cada cuántos hechizos se vuelve a mirar la caché
const S_ENTRE_HECHIZOS: float = 0.8
const ESPERA_LISTA_MS: int = 60000
const NIVELES_SIN_RAIZ: PackedStringArray = ["res://.godot", "res://.git"]

var _usados: Dictionary = {}               ## ruta → de dónde salió: «semilla», «estatica», «literal», «clase»
var _compuestas: Array = []                ## {dir, prefijo, sufijo, ancha, origen}: carpetas que se cargan componiendo el nombre
var _faltan: Dictionary = {}               ## ruta escrita que no existe → script que la escribe
var _cola: Array = []
var _clases: Dictionary = {}               ## nombre de clase global → su script
var _re_literal: RegEx = RegEx.create_from_string("\"(res://[^\"\\n]*)\"")
var _re_clase: RegEx = RegEx.create_from_string("\\b([A-Z][A-Za-z0-9_]+)\\b")
var _re_formato: RegEx = RegEx.create_from_string("^(res://[^%]*)%[-+0-9.]*[sdfc](.*)$")
var _re_sufijo: RegEx = RegEx.create_from_string("\\+\\s*\"(\\.[A-Za-z0-9_]+)\"")
var _re_ruta_texto: RegEx = RegEx.create_from_string("res://[^\\s\"',;)\\]]+")


func _escenario() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(SALIDA))
	if args.has("cierre"):
		_cierre()
	elif args.has("nivel") and args.size() > args.find("nivel") + 1:
		await _nivel(args[args.find("nivel") + 1])
	else:
		_ok("0 se ha dicho el modo (-- cierre | -- nivel <Nivel>)", false)


func _niveles_de_la_tabla() -> Array:
	var r: Array = []
	for t in Niveles.RUTA_DEMO:
		for n in [String(t[0]), String(t[2]).get_slice(Niveles.SEPARADOR, 0)]:
			if n != "" and not r.has(n):
				r.append(n)
	return r


# ---------------------------------------------------------------------------------------------------------------------
#  Fuentes 1 y 3: el cierre
# ---------------------------------------------------------------------------------------------------------------------

func _cierre() -> void:
	for c in ProjectSettings.get_global_class_list():
		_clases[String(c["class"])] = String(c["path"])
	_anotar(String(ProjectSettings.get_setting("application/run/main_scene", "")), "semilla", "")
	for p in ProjectSettings.get_property_list():
		var nombre: String = String(p["name"])
		if nombre.begins_with("autoload/"):
			_anotar(String(ProjectSettings.get_setting(nombre)).trim_prefix("*"), "semilla", "")
	for n in _niveles_de_la_tabla():
		if Niveles.existe(n):
			_anotar(Niveles.escena_de(n), "semilla", "")
			if HorneadorNivel.existe_nivel(n):
				_anotar(HorneadorNivel.ruta(n), "semilla", "")
			_anotar(Exportador.ruta_mapa(n), "semilla", "")
	_anotar("res://nucleo/niveles.gd", "semilla", "")
	var i: int = 0
	while i < _cola.size():
		_procesar(String(_cola[i]))
		i += 1
	var salida: Dictionary = {"usados": _usados, "compuestas": _compuestas, "faltan": _faltan, "scripts": _scripts_usados()}
	_escribir("cierre.json", salida)
	print("      cierre: %d recursos alcanzados, %d carpetas cargadas por nombre, %d rutas escritas que no existen" % [_usados.size(), _compuestas.size(), _faltan.size()])
	_ok("1 el cierre se calculó (hay recursos alcanzados)", _usados.size() > 100, str(_usados.size()))


func _scripts_usados() -> Array:
	var r: Array = []
	for p in _usados:
		if String(p).get_extension() == "gd":
			r.append(p)
	return r


## Apunta `ruta` como usada (y la pone en la cola si es nueva). `desde`: el script que la escribe (para las que no existen).
func _anotar(ruta: String, origen: String, desde: String) -> void:
	if ruta == "" or not ruta.begins_with("res://") or _usados.has(ruta):
		return
	if not (FileAccess.file_exists(ruta) or ResourceLoader.exists(ruta)):
		if _es_carpeta(ruta):
			_compuesta(ruta.trim_suffix("/") + "/", "", "", origen, desde)
		elif not _faltan.has(ruta):
			_faltan[ruta] = desde
		return
	_usados[ruta] = origen
	_cola.append(ruta)


func _es_carpeta(ruta: String) -> bool:
	return DirAccess.dir_exists_absolute(ProjectSettings.globalize_path(ruta))


func _procesar(ruta: String) -> void:
	var ext: String = ruta.get_extension().to_lower()
	if ext == "gd":
		_escanear_script(ruta)
	elif ext in EXT_TEXTO_CON_RUTAS:
		if not ruta.begins_with("res://.godot"):
			_escanear_texto(ruta)
	elif ext in EXT_SIN_DEPENDENCIAS:
		return
	else:
		for d in ResourceLoader.get_dependencies(ruta):
			_anotar(_ruta_de_dependencia(String(d)), "estatica", ruta)


## `get_dependencies` da «ruta», o «uid://…::Tipo::ruta» (con la ruta a veces vacía: entonces se pregunta por el uid).
func _ruta_de_dependencia(d: String) -> String:
	var ruta: String = ""
	var partes: PackedStringArray = d.split("::")
	for p in partes:
		if p.begins_with("res://"):
			ruta = p
	if ruta == "" and partes[0].begins_with("uid://"):
		var id: int = ResourceUID.text_to_id(partes[0])
		if ResourceUID.has_id(id):
			ruta = ResourceUID.get_id_path(id)
	return ruta


func _escanear_texto(ruta: String) -> void:
	var texto: String = FileAccess.get_file_as_string(ruta)
	for m in _re_ruta_texto.search_all(texto):
		var lit: String = m.get_string()
		if lit.ends_with("/"):
			_compuesta(lit, "", "", "literal", ruta)
		else:
			_anotar(lit, "literal", ruta)


func _escanear_script(ruta: String) -> void:
	var texto: String = FileAccess.get_file_as_string(ruta)
	for m in _re_clase.search_all(texto):
		var nombre: String = m.get_string(1)
		if _clases.has(nombre):
			_anotar(String(_clases[nombre]), "clase", ruta)
	for m in _re_literal.search_all(texto):
		var lit: String = m.get_string(1)
		var contexto: String = texto.substr(m.get_end(), 120).get_slice("\n", 0)
		var compone: bool = contexto.strip_edges().begins_with("+")
		var suf: RegExMatch = _re_sufijo.search(contexto)
		var sufijo: String = suf.get_string(1) if suf != null else ""
		if lit.ends_with("/"):
			_compuesta(lit, "", sufijo, "literal", ruta)
		elif FileAccess.file_exists(lit) or ResourceLoader.exists(lit):
			_anotar(lit, "literal", ruta)
		elif _es_carpeta(lit):
			_compuesta(lit.trim_suffix("/") + "/", "", sufijo, "literal", ruta)
		elif lit.contains("%"):
			var f: RegExMatch = _re_formato.search(lit)
			if f != null:
				var pre: String = f.get_string(1)
				var dir: String = pre.substr(0, pre.rfind("/") + 1)
				_compuesta(dir, pre.substr(dir.length()), f.get_string(2), "literal", ruta)
		elif compone:
			var dir2: String = lit.substr(0, lit.rfind("/") + 1)
			_compuesta(dir2, lit.substr(dir2.length()), sufijo, "literal", ruta)
		elif not _faltan.has(lit):
			_faltan[lit] = ruta


func _compuesta(dir: String, prefijo: String, sufijo: String, origen: String, desde: String) -> void:
	var sin: String = dir.trim_prefix("res://").trim_suffix("/")
	var ancha: bool = sin == "" or not sin.contains("/")
	for c in _compuestas:
		if c["dir"] == dir and c["prefijo"] == prefijo and c["sufijo"] == sufijo:
			var quienes: Array = c["scripts"]
			if not quienes.has(desde) and quienes.size() < 6:
				quienes.append(desde)
			return
	_compuestas.append({"dir": dir, "prefijo": prefijo, "sufijo": sufijo, "ancha": ancha, "origen": origen, "scripts": [desde]})


# ---------------------------------------------------------------------------------------------------------------------
#  Fuente 2: lo que queda cargado al montar el nivel y lanzar los hechizos
# ---------------------------------------------------------------------------------------------------------------------

func _nivel(nombre: String) -> void:
	_ok("0 %s está en la tabla de la ruta y tiene escena" % nombre, _niveles_de_la_tabla().has(nombre) and Niveles.existe(nombre), Niveles.escena_de(nombre))
	if not Niveles.existe(nombre):
		return
	var todos: PackedStringArray = _lista_recursos("res://")
	Flags.nuevo()
	Estado.nuevo()
	kit_de_pruebas = false
	await cargar(Niveles.escena_de(nombre), HorneadorNivel.existe_nivel(nombre))
	if maqueta == null or jugador == null:
		return
	var t0: int = Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < ESPERA_LISTA_MS and not Niveles._lista(self, maqueta):
		await process_frame
	await avanzar(60)
	var cargados: Dictionary = {}
	_tomar(cargados, todos)
	var tras_montar: int = cargados.size()
	var intentos: Array = _hechizos_de_la_ruta()
	var salieron: int = 0
	var no_salieron: Array = []
	for g in (intentos[1] as Array):
		Repertoire.unlock_sigil(String(g))
	for e in (intentos[0] as Array):
		Repertoire.unlock_element(String(e))
	var n: int = 0
	for e in (intentos[0] as Array):
		for gl in [[]] + (intentos[1] as Array).map(func(x: Variant) -> Array: return [x]):
			if Partida.tinta != null:
				Partida.tinta.actual = Partida.tinta.maxima
			var salio: bool = await lanzar(String(e), gl, Vector3.RIGHT)
			if salio:
				salieron += 1
			else:
				no_salieron.append("%s %s" % [e, str(gl)])
			await avanzar_s(S_ENTRE_HECHIZOS)
			n += 1
			if n % TANDA_HECHIZOS == 0:
				_tomar(cargados, todos)
	await avanzar_s(2.0)
	_tomar(cargados, todos)
	print("      %s: %d recursos cargados tras montar, %d al final; hechizos que salieron %d, no salieron %s" % [nombre, tras_montar, cargados.size(), salieron, str(no_salieron)])
	_escribir("cargados_%s.json" % nombre, {"nivel": nombre, "tras_montar": tras_montar, "cargados": cargados.keys(), "hechizos_salieron": salieron, "hechizos_no_salieron": no_salieron,
		"elementos": intentos[0], "glifos": intentos[1]})
	_ok("2 %s: hay recursos cargados y salió algún hechizo" % nombre, cargados.size() > 100 and salieron > 0, "%d recursos, %d hechizos" % [cargados.size(), salieron])


## [elementos, glifos] de toda la ruta: lo del libro al acabar (`Niveles.hechizos_ruta` del último nivel) más lo que dan los cofres (`glifo=`, `sello=`) de los mapas de la ruta.
func _hechizos_de_la_ruta() -> Array:
	var elementos: Array = []
	var glifos: Array = []
	var ultimo: String = String(_niveles_de_la_tabla()[-1])
	var h: Dictionary = Niveles.hechizos_ruta(ultimo)
	for x in h.get("sellos", []):
		elementos.append(String(x))
	for x in h.get("glifos", []):
		glifos.append(String(x))
	for n in _niveles_de_la_tabla():
		for linea in FileAccess.get_file_as_string(Exportador.ruta_mapa(n)).split("\n"):
			var s: String = String(linea).strip_edges()
			if not s.begins_with(";"):
				continue
			for t in s.substr(1).strip_edges().split(" ", false):
				if t.begins_with("glifo=") and not glifos.has(t.substr(6)):
					glifos.append(t.substr(6))
				elif t.begins_with("sello=") and not elementos.has(t.substr(6)):
					elementos.append(t.substr(6))
	glifos = glifos.filter(func(x: Variant) -> bool: return not Repertoire.GLIFOS_FUERA_DE_DEMO.has(String(x)))
	return [elementos, glifos]


func _tomar(cargados: Dictionary, todos: PackedStringArray) -> void:
	for p in todos:
		if not cargados.has(p) and ResourceLoader.has_cached(p):
			cargados[p] = true


## Todos los archivos del proyecto (menos .godot y .git).
func _lista_recursos(dir: String) -> PackedStringArray:
	var r: PackedStringArray = PackedStringArray()
	var d: DirAccess = DirAccess.open(dir)
	if d == null:
		return r
	for f in d.get_files():
		if f.get_extension() != "import" and f.get_extension() != "uid":
			r.append(dir.path_join(f))
	for sub in d.get_directories():
		var ruta: String = dir.path_join(sub)
		if sub.begins_with(".") or NIVELES_SIN_RAIZ.has(ruta):
			continue
		r.append_array(_lista_recursos(ruta))
	return r


func _escribir(nombre: String, datos: Dictionary) -> void:
	var f: FileAccess = FileAccess.open(SALIDA + nombre, FileAccess.WRITE)
	if f == null:
		_ok("0 se puede escribir %s" % nombre, false, str(FileAccess.get_open_error()))
		return
	f.store_string(JSON.stringify(datos))
	f.close()
