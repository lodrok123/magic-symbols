extends SceneTree
## PRUEBA DE CAPAS (22/12/2026), sin ventana:
##   godot --headless --path . --script res://herramientas/prueba_capas.gd
## El código del juego (escenas, jugador, mundo, enemigos, objetos, presentacion, magia, nucleo) NO puede depender de `laboratorios/` ni de
## `herramientas/`: ni por ruta (`res://laboratorios/…`, `res://herramientas/…`) ni por una clase (`class_name`) definida allí. Los comentarios no cuentan.
## Lo que hoy sigue dependiendo (escenas de prueba, cadenas de pilotos) está en EXCEPCIONES, cada una con archivo → dependencia y motivo.
## Falla también si: una excepción sobra (ya no se usa: quítala), o si queda en el repo una ruta vieja de `tools/mudanzas_laboratorios.json`
## (se arregla con `python -X utf8 tools/mudar_rutas.py`).
## Para añadir una pieza al juego: ponla en su carpeta de juego, no en un laboratorio. Una excepción nueva es una deuda: dilo en el motivo.

const CARPETAS_JUEGO: Array = ["escenas", "jugador", "mundo", "enemigos", "objetos", "presentacion", "magia", "nucleo"]
const CARPETAS_PROHIBIDAS: Array = ["laboratorios", "herramientas"]
## Carpetas donde se buscan rutas viejas de mudanzas (el juego + lo que vive al lado).
const CARPETAS_RUTAS_VIEJAS: Array = ["escenas", "jugador", "mundo", "enemigos", "objetos", "presentacion", "magia", "nucleo", "laboratorios", "herramientas", "tools"]
const EXT_CODIGO: Array = ["gd", "tscn", "tres", "gdshader", "gdshaderinc"]
const EXT_RUTAS_VIEJAS: Array = ["gd", "tscn", "tres", "gdshader", "gdshaderinc", "glsl", "glslinc", "import", "cfg", "json", "py", "cmd", "ps1"]
const TABLA_MUDANZAS: String = "res://tools/mudanzas_laboratorios.json"
const SALTAR_RUTAS_VIEJAS: Array = ["res://tools/mudar_rutas.py", "res://tools/mudanzas_laboratorios.json"]

## [archivo (admite * y ?), dependencia (ruta res:// o clase; admite * y ?), motivo]
const EXCEPCIONES: Array = [
	["escenas/Bosque01C.tscn", "laboratorios/santuario_abc.gd", "escena de prueba (santuario ABC), cadena de pilotos"],
	["escenas/Probar*.tscn", "herramientas/probar_*.gd", "escenas para probar una entrega (cofre, dos rebotes, dibujo…); su guion es una herramienta"],
	["escenas/PruebaAguaReferencia.tscn", "laboratorios/agua_efecto_referencia/*", "escena de prueba del agua de referencia"],
	["escenas/PruebaBosquePiloto01.tscn", "laboratorios/piloto_gen/piloto_arte_gen.gd", "escena de prueba: piloto de arte generado"],
	["escenas/PruebaDemoNovedades.tscn", "laboratorios/piloto_gen/piloto_arte_gen.gd", "escena de prueba: piloto de arte generado"],
	["escenas/PruebaCabanaGuardabosques.tscn", "laboratorios/piloto_gen/lugar_cabana.gd", "escena de prueba: lugar de la cabaña"],
	["escenas/PruebaCarcel*.tscn", "laboratorios/carcel_*/*", "escenas de prueba de la cárcel (pilotos por versión)"],
	["escenas/PruebaCuevaTerrafina*.tscn", "laboratorios/piloto_gen/piloto_cueva_gen.gd", "escenas de prueba: cueva de Terra Fina generada"],
	["escenas/PruebaPtConcepto*.tscn", "laboratorios/puzles_concepto/control_concepto.gd", "escenas de prueba de puzles de concepto"],
	["escenas/PruebaPtGmCauces.tscn", "laboratorios/gm_cauces.gd", "escena de prueba de cauces"],
	["escenas/PruebaPtGotera.tscn", "laboratorios/gotera.gd", "escena de prueba de la gotera"],
	["escenas/PruebaPtSieteCaminos.tscn", "laboratorios/siete_caminos.gd", "escena de prueba de los siete caminos"],
	["escenas/TerrafinaC.tscn", "laboratorios/pasadizo_natural.gd", "escena de prueba: pasadizo natural"],
	["escenas/cueva_terra_fina.gd", "laboratorios/piloto_cueva/piloto_cueva_v5.gd", "cadena de pilotos de cueva (v1 a v5)"],
	["escenas/nivel_pruebas.gd", "GeneradorPiezas", "banco de pruebas de piezas; solo lee GeneradorPiezas.BLOQUEA (herramientas/generador_piezas.gd)"],
	["escenas/revision_puzles.gd", "herramientas/generador_mapas/catalogo/*", "panel de revisión de playtest: lee el catálogo de puzles de la herramienta"],
	["escenas/revision_reactivos.gd", "herramientas/matriz_reactivos/*", "muestrario de reactivos: lee los json de la herramienta"],
	["presentacion/camara_perspectiva_3d.gd", "laboratorios/LabCamaraPerspectiva*.tscn", "lista de niveles de laboratorio de la cámara (las escenas LabCamaraPerspectiva* se quedan en laboratorios)"],
]

## 26/12/2026 · DEUDA DEL NÚCLEO. `nucleo/` es la capa de abajo (datos y reglas): no debería nombrar clases de las de arriba, porque entonces todo depende de todo
## (hoy un solo ciclo une unos 400 archivos). Lo que ya las nombra está aquí, archivo por archivo, y la lista solo puede ENCOGER: una dependencia nueva falla.
## Cómo quitar una: que el núcleo avise con una señal o reciba un Callable / el dato ya hecho, o mudar el archivo a su carpeta si en realidad no es núcleo.
const DEUDA_NUCLEO: Dictionary = {
	"nucleo/ambiente_zona.gd": ["CicloDia3D"],
	"nucleo/aviso_objeto.gd": ["MarcoCalidad", "TemaInterfaz"],
	"nucleo/botin.gd": ["BotinObjeto3D", "Combate3D", "Jugador3D", "Terreno3D"],
	"nucleo/cartografia.gd": ["HorneadorNivel"],
	"nucleo/choques_3d.gd": ["Combate3D", "HechizoVivo", "MuroAgrietado3D", "Rompible3D", "Sensacion3D", "Terreno3D", "VfxPuzle3D"],
	"nucleo/combos_sellos.gd": ["Grimorio"],
	"nucleo/contacto.gd": ["Combate3D", "Guardia", "Lanzador3D", "Terreno3D", "Vfx3D"],
	"nucleo/fin_demo.gd": ["MenuPausa", "Mundo3D", "SalidaNivel3D", "Terreno3D"],
	"nucleo/guardia_tiempo.gd": ["Logros3D", "TiempoBruja"],
	"nucleo/hechizo.gd": ["CastPoints", "Terreno3D"],
	"nucleo/hilo_demo.gd": ["Terreno3D"],
	"nucleo/lanzables.gd": ["AccionElemental", "EstadosSuelo3D", "Lanzable3D", "Mundo3D", "Pj3D", "Terreno3D"],
	"nucleo/niveles.gd": ["FormasHechizo", "MenuPausa", "ResumenNivel", "Terreno3D"],
	"nucleo/nombre_hechizo.gd": ["PrevisionCasteo3D"],
	"nucleo/partida.gd": ["CicloDia3D", "ElementalJefe", "EstadoZona3D", "SecuenciaJefe", "Terreno3D"],
	"nucleo/peso_3d.gd": ["AnimaCompana3D", "Barril3D", "Combate3D", "Gatopedro3D", "JarronCargado", "MouroEspectro3D", "Rompible3D", "Terreno3D", "Verraco3D"],
	"nucleo/playlog_3d.gd": ["Lanzador3D", "Terreno3D"],
	"nucleo/sfx_3d.gd": ["Terreno3D"],
	"nucleo/sigils.gd": ["Terreno3D"],
	"nucleo/tinta_reaccion.gd": ["Combate3D", "Escudo3D", "Mundo3D"],
}

var _fallos: int = 0
var _clases: Dictionary = {}          ## class_name definido en laboratorios/ o herramientas/ -> archivo
var _usadas: Array = []               ## cuántas veces se aplicó cada excepción
var _re_ruta: RegEx = RegEx.new()
var _re_palabra: RegEx = RegEx.new()
var _re_tipo_tscn: RegEx = RegEx.new()


func _ok(nombre: String, bien: bool, info: String = "") -> void:
	print(("OK    " if bien else "FALLO ") + nombre + ("  " + info if info != "" else ""))
	if not bien:
		_fallos += 1


func _initialize() -> void:
	_re_ruta.compile("res://(?:laboratorios|herramientas)/[^\"'\\s)\\]},;]*")
	_re_palabra.compile("[A-Za-z_][A-Za-z0-9_]*")
	_re_tipo_tscn.compile("type=\"([A-Za-z0-9_]+)\"")
	_usadas.resize(EXCEPCIONES.size())
	_usadas.fill(0)
	_recoger_clases()
	_ok("0 clases con class_name en laboratorios/ y herramientas/", _clases.size() > 5, "%d clases" % _clases.size())

	# 1 · el código del juego no depende de laboratorios/ ni de herramientas/
	var pendientes: Array = []     # [archivo, dependencia]
	var n_archivos: int = 0
	for carpeta in CARPETAS_JUEGO:
		for ruta in _listar("res://" + carpeta, EXT_CODIGO):
			n_archivos += 1
			for dep in _dependencias(ruta):
				if not _cubierta(ruta, dep):
					pendientes.append([ruta, dep])
	pendientes.sort()
	for p in pendientes:
		print("FALLO %s  depende de  %s" % [p[0].trim_prefix("res://"), p[1].trim_prefix("res://")])
		_fallos += 1
	_ok("1 el juego (%d archivos) no depende de laboratorios/ ni de herramientas/ fuera de las excepciones" % n_archivos, pendientes.is_empty(), "%d dependencias sin excepción" % pendientes.size())

	# 2 · ninguna excepción sobra
	var sobran: int = 0
	for i in EXCEPCIONES.size():
		if _usadas[i] == 0:
			sobran += 1
			print("FALLO excepción sobrante (ya no se usa, quítala): %s -> %s  [%s]" % [EXCEPCIONES[i][0], EXCEPCIONES[i][1], EXCEPCIONES[i][2]])
			_fallos += 1
	_ok("2 ninguna excepción sobra (%d excepciones)" % EXCEPCIONES.size(), sobran == 0)

	# 3 · rutas viejas de las mudanzas
	var viejas: Array = _rutas_viejas()
	for v in viejas:
		print("FALLO ruta vieja %s en %s" % [v[1], v[0]])
		_fallos += 1
	_ok("3 no queda ninguna ruta vieja de tools/mudanzas_laboratorios.json", viejas.is_empty(), "" if viejas.is_empty() else "arréglalo con: python -X utf8 tools/mudar_rutas.py")

	# 4 · el núcleo no depende de más cosas de arriba que las ya anotadas
	_nucleo()

	print("FALLOS: %d" % _fallos)
	quit(1 if _fallos > 0 else 0)


## ---------------------------------------------------------------------------------------------------------------------------------------

func _listar(base: String, extensiones: Array) -> Array:
	var res: Array = []
	var d: DirAccess = DirAccess.open(base)
	if d == null:
		return res
	d.list_dir_begin()
	var nombre: String = d.get_next()
	while nombre != "":
		if not nombre.begins_with("."):
			var ruta: String = base + "/" + nombre
			if d.current_is_dir():
				res.append_array(_listar(ruta, extensiones))
			elif extensiones.has(nombre.get_extension().to_lower()) and not nombre.ends_with(".gd.txt"):
				res.append(ruta)
		nombre = d.get_next()
	d.list_dir_end()
	return res


func _leer(ruta: String) -> String:
	# Como ASCII: algunos .cmd viejos están en ANSI y get_as_text() protesta; las rutas y los nombres que buscamos son ASCII.
	if not FileAccess.file_exists(ruta):
		return ""
	return FileAccess.get_file_as_bytes(ruta).get_string_from_ascii()


func _recoger_clases() -> void:
	var re: RegEx = RegEx.new()
	re.compile("(?m)^class_name\\s+([A-Za-z0-9_]+)")
	for carpeta in CARPETAS_PROHIBIDAS:
		for ruta in _listar("res://" + carpeta, ["gd"]):
			var m: RegExMatch = re.search(_leer(ruta))
			if m != null:
				_clases[m.get_string(1)] = ruta


## Separa un archivo en `codigo` (sin comentarios ni contenido de cadenas) y `cadenas` (el contenido de las cadenas, sin comentarios).
## .gd: `#` comentario; `"""` cadena de varias líneas. .gdshader/.gdshaderinc: `//` y `/* */`. .tscn/.tres: `;` al principio de línea.
func _separar(ruta: String, texto: String) -> Array:
	var codigo: String = ""
	var cadenas: String = ""
	var ext: String = ruta.get_extension().to_lower()
	if ext == "tscn" or ext == "tres":
		for linea in texto.split("\n"):
			if linea.begins_with(";"):
				continue
			codigo += linea + "\n"
			cadenas += linea + "\n"
		return [codigo, cadenas]
	var es_gd: bool = ext == "gd"
	var en_triple: bool = false
	var en_bloque: bool = false     # /* */ de los shaders
	for linea in texto.split("\n"):
		var i: int = 0
		var n: int = linea.length()
		while i < n:
			var c: String = linea[i]
			if en_triple:
				if linea.substr(i, 3) == "\"\"\"":
					en_triple = false
					i += 3
					cadenas += "\n"
					continue
				cadenas += c
				i += 1
				continue
			if en_bloque:
				if linea.substr(i, 2) == "*/":
					en_bloque = false
					i += 2
				else:
					i += 1
				continue
			if es_gd and c == "#":
				break
			if not es_gd and linea.substr(i, 2) == "//":
				break
			if not es_gd and linea.substr(i, 2) == "/*":
				en_bloque = true
				i += 2
				continue
			if c == "\"" or (es_gd and c == "'"):
				if es_gd and c == "\"" and linea.substr(i, 3) == "\"\"\"":
					en_triple = true
					i += 3
					continue
				var cierre: String = c
				var j: int = i + 1
				var contenido: String = ""
				while j < n and linea[j] != cierre:
					if linea[j] == "\\" and j + 1 < n:
						contenido += linea[j + 1]
						j += 2
						continue
					contenido += linea[j]
					j += 1
				cadenas += contenido + "\n"
				codigo += " "
				i = j + 1
				continue
			codigo += c
			i += 1
		codigo += "\n"
		if not en_triple:
			cadenas += "\n"
	return [codigo, cadenas]


## Dependencias de un archivo: rutas res://laboratorios|herramientas/… en cadenas, y clases de esas carpetas en el código.
func _dependencias(ruta: String) -> Array:
	var texto: String = _leer(ruta)
	var sep: Array = _separar(ruta, texto)
	var deps: Dictionary = {}
	for m in _re_ruta.search_all(sep[1]):
		deps[m.get_string()] = true
	var ext: String = ruta.get_extension().to_lower()
	if ext == "gd":
		for m in _re_palabra.search_all(sep[0]):
			var w: String = m.get_string()
			if _clases.has(w) and _clases[w] != ruta:
				deps[w] = true
	elif ext == "tscn" or ext == "tres":
		for m in _re_tipo_tscn.search_all(sep[0]):
			var w: String = m.get_string(1)
			if _clases.has(w):
				deps[w] = true
	return deps.keys()


func _cubierta(archivo: String, dep: String) -> bool:
	var a: String = archivo.trim_prefix("res://")
	var cubierta: bool = false
	for i in EXCEPCIONES.size():
		var e: Array = EXCEPCIONES[i]
		if a.match(e[0]) and (dep.match(e[1]) or dep.match("res://" + e[1])):
			_usadas[i] += 1
			cubierta = true
	return cubierta


func _nucleo() -> void:
	var de_arriba: Dictionary = {}          # class_name definida en una carpeta del juego que no es nucleo/
	var re: RegEx = RegEx.new()
	re.compile("(?m)^class_name\\s+([A-Za-z0-9_]+)")
	for carpeta in CARPETAS_JUEGO:
		if carpeta == "nucleo":
			continue
		for ruta in _listar("res://" + carpeta, ["gd"]):
			var m: RegExMatch = re.search(_leer(ruta))
			if m != null:
				de_arriba[m.get_string(1)] = true
	var nuevas: int = 0
	var pagadas: int = 0
	var total: int = 0
	for ruta in _listar("res://nucleo", ["gd"]):
		var corto: String = ruta.trim_prefix("res://")
		var usa: Dictionary = {}
		for m in _re_palabra.search_all(_separar(ruta, _leer(ruta))[0]):
			if de_arriba.has(m.get_string()):
				usa[m.get_string()] = true
		total += usa.size()
		var anotadas: Array = DEUDA_NUCLEO.get(corto, [])
		for c in usa:
			if not anotadas.has(c):
				nuevas += 1
				_fallos += 1
				print("FALLO el núcleo depende de algo nuevo de arriba: %s -> %s" % [corto, c])
		for c in anotadas:
			if not usa.has(c):
				pagadas += 1
				_fallos += 1
				print("FALLO deuda ya pagada, quítala de DEUDA_NUCLEO: %s -> %s" % [corto, c])
	_ok("4 el núcleo no depende de más cosas de arriba (%d anotadas)" % total, nuevas == 0 and pagadas == 0)


func _rutas_viejas() -> Array:
	var res: Array = []
	var olds: Array = []
	var t: String = _leer(TABLA_MUDANZAS)
	var datos: Variant = JSON.parse_string(t)
	if not (datos is Array):
		_ok("3a la tabla de mudanzas se lee", false, TABLA_MUDANZAS)
		return res
	for e in datos:
		olds.append(String(e["de"]))
	for carpeta in CARPETAS_RUTAS_VIEJAS:
		for ruta in _listar("res://" + carpeta, EXT_RUTAS_VIEJAS):
			if SALTAR_RUTAS_VIEJAS.has(ruta) or ruta.begins_with("res://herramientas/piloto_v8/copia_"):
				continue
			var texto: String = _leer(ruta)
			for o in olds:
				if texto.contains(o):
					res.append([ruta.trim_prefix("res://"), o])
	return res
