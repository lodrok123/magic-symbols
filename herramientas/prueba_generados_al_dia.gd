extends SceneTree
## ¿ESTÁN AL DÍA LOS NIVELES GENERADOS? (30/11/2026, auditoría pedida por Pablo: «que para el generador y los niveles generados esté la última versión de TODO:
## último libro y sistemas aprobados; últimos SFX; últimos VFX; últimos modelos/animaciones»). Falla si un nivel generado (o lo que escribe el exportador)
## se queda atrás en lo que se puede comprobar sin ventana ni oído:
##   1. Escenas generadas (`metadata/generador_mapas`): todas sus propiedades existen en la maqueta (ninguna obsoleta), llevan los flags que el exportador
##      escribe HOY (fuego_nuevo, agua_fisica, kit conocido, luz conocida, decorado por bioma en bosque/ruinas, cámara por sala, luz portátil en cueva).
##   2. El exportador (`texto_escena`) cumple lo mismo con un mapa de bosque y otro de cueva.
##   3. Libro y kits: todas las progresiones con el libro «avanzado»; los kits de demo sin barrera ni altura, con sellos solo de fuego/agua/tierra,
##      y el muro por línea encendido (decisión del 28/11, diario 561).
##   4. Catálogo de puzles: ningún `; necesita` pide barrera, altura o levitación.
##   5. VFX: el dibujo procedural (FuegoToy y compañía, `VfxToyJuego`) y el haz de gas encendidos para fuego, agua y tierra; nada de SpellFlame/EffectBlocks
##      en mapas ni escenas generadas.
##   6. SFX: toda clave literal que el código pide a `Sfx`/`Sfx3D` existe en su catálogo y resuelve a archivos que están; el ambiente de zona y el agua
##      que corre (`agua_flujo_referencia_loop.wav`, 29/11) resuelven.
## Lo que es decisión pendiente de Pablo (cofres que prometen barrera en un kit de demo, piezas descartadas sin sustituta) sale como AVISO, no como fallo.
##   godot --headless --path . --script res://herramientas/prueba_generados_al_dia.gd

const Exportador = preload("res://herramientas/generador_mapas/exportador_mapa.gd")
const MAQUETA: String = "res://presentacion/prueba_test2.gd"
const DIR_CATALOGO: String = "res://herramientas/generador_mapas/catalogo/"
const SELLOS_DEMO: Array = ["fuego", "agua", "tierra"]
## Piezas con estado «Descartado» en docs/BD_INTERACTUABLES.xlsx (hoja Assets) que NO tienen sustituta en `Pieza3D.SUSTITUTAS` (las que la tienen se cambian solas).
const DESCARTADAS_SIN_SUSTITUTA: Array = ["cartel", "matas", "baldosa_guardado", "pasadero"]
## Claves que el código pide y no están en el catálogo, conocidas y FUERA de lo que monta un nivel generado (no cuentan como fallo).
const CLAVES_FUERA_DE_GENERADOS: Dictionary = {"golem_carga": "verraco_3d.gd: jefe hecho a mano (Sala del Verraco)", "nombre": "comentario de sfx.gd"}
const DIRS_CODIGO: Array = ["res://escenas", "res://objetos", "res://presentacion", "res://mundo", "res://enemigos", "res://jugador", "res://magia", "res://nucleo"]

var _fallos: int = 0
var _avisos: int = 0


func _initialize() -> void:
	_escenas_generadas()
	_exportador()
	_libro_y_kits()
	_catalogo()
	_vfx()
	_sfx()
	print("AVISOS: %d" % _avisos)
	print("FALLOS: %d" % _fallos)
	quit(1 if _fallos > 0 else 0)


func _ok(nombre: String, bien: bool, info: String = "") -> void:
	print(("OK    " if bien else "FALLO ") + nombre + ("  " + info if info != "" else ""))
	if not bien:
		_fallos += 1


func _aviso(nombre: String, info: String = "") -> void:
	_avisos += 1
	print("AVISO " + nombre + ("  " + info if info != "" else ""))


# ---------------------------------------------------------------------------------------------------------------------
#  1 y 2 · escenas generadas y exportador
# ---------------------------------------------------------------------------------------------------------------------

## Propiedades del nodo raíz de un .tscn (texto entre la línea [node ...] raíz y el siguiente encabezado) y los nombres de los nodos hijos.
func _leer_escena(texto: String) -> Dictionary:
	var props: Dictionary = {}
	var nodos: Array = []
	var scripts: Dictionary = {}          # id de ext_resource -> ruta (10/12: para saber qué guion lleva la raíz)
	var en_raiz: bool = false
	var raiz_vista: bool = false
	for l in texto.split("\n"):
		var t: String = l.strip_edges()
		if t.begins_with("[ext_resource ") and t.contains("type=\"Script\""):
			var ip: int = t.find("path=\"")
			var ii: int = t.find(" id=\"")
			if ip >= 0 and ii >= 0:
				scripts[t.substr(ii + 5, t.find("\"", ii + 5) - ii - 5)] = t.substr(ip + 6, t.find("\"", ip + 6) - ip - 6)
			continue
		if t.begins_with("[node "):
			if not raiz_vista:
				raiz_vista = true
				en_raiz = true
			else:
				en_raiz = false
				var i: int = t.find("name=\"")
				if i >= 0:
					nodos.append(t.substr(i + 6, t.find("\"", i + 6) - i - 6))
			continue
		if t.begins_with("["):
			en_raiz = false
			continue
		if en_raiz and t.contains(" = ") and not t.begins_with(";"):
			var k: String = t.get_slice(" = ", 0)
			var v: String = t.substr(k.length() + 3)
			props[k] = v
	var ruta_guion: String = ""
	var sg: String = String(props.get("script", ""))
	if sg.begins_with("ExtResource(\""):
		ruta_guion = String(scripts.get(sg.substr(13, sg.length() - 15), ""))
	return {"props": props, "nodos": nodos, "guion": ruta_guion}


func _nombres_maqueta(ruta: String = MAQUETA) -> Dictionary:
	var r: Dictionary = {}
	var s: Script = load(ruta) as Script
	while s != null:   # 22/12/2026: la maqueta es una cadena de capas: se recorren los scripts base
		for p in s.get_script_property_list():
			r[String(p["name"])] = true
		s = s.get_base_script()
	return r


func _valor(props: Dictionary, k: String) -> String:
	return String(props.get(k, "")).trim_prefix("\"").trim_suffix("\"")


## Las reglas de «al día» sobre una escena (sus propiedades de la raíz). `cab` = parámetros de la cabecera `; generador` del mapa ({} si no hay).
func _revisar_escena(nombre: String, esc: Dictionary, cab: Dictionary, maqueta: Dictionary) -> void:
	var props: Dictionary = esc["props"]
	# 10/12: las escenas con aspecto piloto (5/12) llevan el guion del piloto, no la maqueta: sus propiedades se comparan con el suyo.
	# 11/12: también el de la cueva (piloto_cueva_gen.gd).
	var guion_esc: String = String(esc.get("guion", ""))
	var piloto: bool = guion_esc == Exportador.GUION_PILOTO or guion_esc == Exportador.GUION_PILOTO_CUEVA
	# 27/12/2026: la cámara A va de serie (16/12) con su propio guion, que tiene `modo_inicial`; no es un piloto (no apaga `usar_escena`).
	var lista: Dictionary = _nombres_maqueta(guion_esc) if piloto or guion_esc == Exportador.GUION_CAMARA_A else maqueta
	var obsoletas: Array = []
	for k in props:
		if String(k) in ["script", "metadata/generador_mapas"]:
			continue
		if not lista.has(String(k)):
			obsoletas.append(k)
	_ok("%s: ninguna propiedad obsoleta (todas existen en prueba_test2.gd)" % nombre, obsoletas.is_empty(), str(obsoletas))
	_ok("%s: fuego_nuevo y agua_fisica encendidos" % nombre, _valor(props, "fuego_nuevo") == "true" and _valor(props, "agua_fisica") == "true")
	var kit: String = _valor(props, "kit")
	_ok("%s: kit conocido («%s»)" % [nombre, kit], Lanzador3D.PROGRESIONES.has(kit))
	var luz: String = _valor(props, "zona_luz")
	_ok("%s: luz de zona conocida («%s»)" % [nombre, luz], LuzZona3D.ZONAS.has(luz))
	var estilo: String = _valor(props, "estilo")
	_ok("%s: estilo conocido («%s»)" % [nombre, estilo], Exportador.ESTILOS.has(estilo))
	if piloto:
		_ok("%s: aspecto piloto (5/12): usar_escena apagado y modo_inicial presente" % nombre, _valor(props, "usar_escena") == "false" and props.has("modo_inicial"))
	elif estilo in ["bosque", "ruinas"] and bool(cab.get("decorado", true)):
		_ok("%s: decorado por bioma y riqueza del suelo (26/11)" % nombre, _valor(props, "decorado_bioma") == "true" and _valor(props, "riqueza_suelo") == "true"
			and props.has("semilla_decorado"))
	if estilo == "cueva":
		_ok("%s: luz portátil de cueva" % nombre, (esc["nodos"] as Array).has("LuzPortatilCueva"))
	if bool(cab.get("camara_sala", true)):
		_ok("%s: cámara por sala" % nombre, _valor(props, "camara_por_sala") == "true")


func _cabecera(ruta_mapa: String) -> Dictionary:
	var t: String = FileAccess.get_file_as_string(ruta_mapa)
	for l in t.split("\n"):
		if l.begins_with("; generador "):
			var j: Variant = JSON.parse_string(l.substr(12))
			return j if j is Dictionary else {}
	return {}


func _escenas_generadas() -> void:
	var maqueta: Dictionary = _nombres_maqueta()
	var n: int = 0
	for f in DirAccess.get_files_at("res://escenas"):
		if not (f.begins_with("Prueba") and f.ends_with(".tscn")):
			continue
		var texto: String = FileAccess.get_file_as_string("res://escenas/" + f)
		if not texto.contains(Exportador.MARCA_ESCENA):
			continue
		n += 1
		var esc: Dictionary = _leer_escena(texto)
		var nivel: String = _valor(esc["props"], "nivel")
		var ruta_mapa: String = Exportador.DIR_MAPAS + nivel + ".txt"
		_ok("%s: su mapa existe (%s)" % [f, ruta_mapa], FileAccess.file_exists(ruta_mapa))
		var cab: Dictionary = _cabecera(ruta_mapa) if FileAccess.file_exists(ruta_mapa) else {}
		_revisar_escena(f, esc, cab, maqueta)
		if not FileAccess.file_exists(ruta_mapa):
			continue
		var mapa: String = FileAccess.get_file_as_string(ruta_mapa)
		for prohibido in ["SpellFlame", "EffectBlocks", "spell_flame"]:
			_ok("%s: el mapa no nombra %s" % [f, prohibido], not mapa.contains(prohibido) and not texto.contains(prohibido))
		# Una `A` en la rejilla es un ARQUERO solo si la escena lo pide (`arqueros`); sin ello sale un espadachín.
		var n_a: int = 0
		for l in mapa.split("\n"):
			if l != "" and not l.begins_with(";"):
				n_a += l.count("A")
		if n_a > 0:
			_ok("%s: sus %d «A» salen como arqueros (arqueros = true)" % [f, n_a], _valor(esc["props"], "arqueros") == "true")
		# Cofres que prometen un glifo que el kit de demo no entrega (decisión del 28/11): aviso, es contenido que decide Pablo.
		var kit: String = _valor(esc["props"], "kit")
		for l in mapa.split("\n"):
			if not l.begins_with("; pieza "):
				continue
			for g in Repertoire.GLIFOS_FUERA_DE_DEMO:
				if Repertoire.KITS_DE_DEMO.has(kit) and l.contains(" glifo=%s" % g):
					_aviso("%s: un cofre da «%s» con el kit de demo «%s» (la demo no lo entrega: el cofre solo da su botín)" % [f, g, kit], l.substr(0, 90))
			for d in DESCARTADAS_SIN_SUSTITUTA:
				if l.contains(" %s " % d) or l.contains("modelo=%s" % d):
					_aviso("%s: usa la pieza descartada «%s» (sin sustituta aprobada)" % [f, d], l.substr(0, 90))
		var cabana: String = String(cab.get("cabana", ""))
		if cabana != "":
			_aviso("%s: la cabaña «%s» pone en su atrezo la pieza «cartel» (Descartado en la hoja Assets, sin sustituta)" % [f, cabana])
	_ok("1 hay escenas generadas que revisar", n > 0, "%d escenas" % n)


func _exportador() -> void:
	var maqueta: Dictionary = _nombres_maqueta()
	for estilo in ["bosque", "cueva", "ruinas"]:
		var par: Dictionary = {"nombre": "AlDia_" + estilo, "estilo": estilo, "luz": "cueva" if estilo == "cueva" else estilo, "kit": "demo", "semilla": 5,
			"rotulo": false, "decorado": true, "acabado": true, "camara_sala": true}
		var m: Dictionary = {"parametros": par, "arqueros": true}
		var texto: String = Exportador.texto_escena(m)
		_revisar_escena("exportador (%s)" % estilo, _leer_escena(texto), par, maqueta)
		_ok("exportador (%s): no escribe flags retirados" % estilo, not texto.contains("SpellFlame") and not texto.contains("vfx_viejo"))


# ---------------------------------------------------------------------------------------------------------------------
#  3 · libro y kits
# ---------------------------------------------------------------------------------------------------------------------

func _libro_y_kits() -> void:
	for clave in Lanzador3D.PROGRESIONES:
		var p: Dictionary = Lanzador3D.PROGRESIONES[clave]
		_ok("3 kit «%s»: libro «avanzado» (diario 555)" % clave, String(p.get("libro", "")) == "avanzado")
		var raros: Array = (p["glifos"] as Array).filter(func(g: Variant) -> bool: return not GestureLibrary.SIGILS.has(String(g)))
		_ok("3 kit «%s»: todos sus glifos existen en GestureLibrary.SIGILS" % clave, raros.is_empty(), str(raros))
	_ok("3 la demo no entrega barrera ni altura (Repertoire.DEMO_SIN_BARRERA_NI_ALTURA, 28/11)", Repertoire.DEMO_SIN_BARRERA_NI_ALTURA)
	_ok("3 el muro sale de la línea vertical (Hechizo.MURO_POR_GEOMETRIA, 28/11)", Hechizo.MURO_POR_GEOMETRIA)
	for kit in Repertoire.KITS_DE_DEMO:
		_ok("3 kit de demo «%s» existe" % kit, Lanzador3D.PROGRESIONES.has(kit))
		if not Lanzador3D.PROGRESIONES.has(kit):
			continue
		var glifos: Array = Lanzador3D.glifos_del_kit(kit)
		var fuera: Array = glifos.filter(func(g: Variant) -> bool: return Repertoire.GLIFOS_FUERA_DE_DEMO.has(String(g)))
		_ok("3 kit de demo «%s»: arranca sin barrera ni altura" % kit, fuera.is_empty(), str(glifos))
		var sellos: Array = (Lanzador3D.PROGRESIONES[kit]["sellos"] as Array).filter(func(s: Variant) -> bool: return not SELLOS_DEMO.has(String(s)))
		_ok("3 kit de demo «%s»: sellos solo de fuego, agua y tierra (18/11)" % kit, sellos.is_empty(), str(sellos))


# ---------------------------------------------------------------------------------------------------------------------
#  4 · catálogo
# ---------------------------------------------------------------------------------------------------------------------

func _catalogo() -> void:
	var n: int = 0
	var malos: Array = []
	for f in DirAccess.get_files_at(DIR_CATALOGO):
		if not f.ends_with(".txt"):
			continue
		n += 1
		for l in FileAccess.get_file_as_string(DIR_CATALOGO + f).split("\n"):
			if l.begins_with("; necesita"):
				for g in Repertoire.GLIFOS_FUERA_DE_DEMO:
					if l.contains(g):
						malos.append("%s: %s" % [f, l])
	_ok("4 ninguna plantilla del catálogo pide barrera, altura ni levitación (%d plantillas)" % n, n > 0 and malos.is_empty(), str(malos))
	# 30/11: un brasero de plantilla sin `$MODELO` salía con el brasero del Bosque (1,4 de alto) también en las cuevas, en vez de `brasero_cueva` (24/10). Se añadió a las seis
	# plantillas que no lo llevaban; el brasero que se MUEVE (`ruta=`, buscar_farol_movil, puzle aceptado) queda fuera a propósito hasta que Pablo lo vea.
	var sin_modelo: Array = []
	for f in DirAccess.get_files_at(DIR_CATALOGO):
		if not f.ends_with(".txt"):
			continue
		for l in FileAccess.get_file_as_string(DIR_CATALOGO + f).split("\n"):
			var t: PackedStringArray = l.split(" ", false)
			if l.begins_with("; pieza ") and t.size() > 3 and t[3] == "brasero" and not l.contains("$MODELO") and not l.contains("modelo=") and not l.contains("ruta="):
				sin_modelo.append("%s: %s" % [f, l])
	_ok("4 todo brasero quieto de plantilla lleva su modelo por bioma ($MODELO)", sin_modelo.is_empty(), str(sin_modelo))


# ---------------------------------------------------------------------------------------------------------------------
#  5 · VFX
# ---------------------------------------------------------------------------------------------------------------------

func _vfx() -> void:
	_ok("5 VFX procedural (FuegoToy, AguaToy, TierraToy…) encendido en el proyecto", VfxToyJuego.activo())
	for e in SELLOS_DEMO:
		_ok("5 el toy dibuja «%s»" % e, VfxToyJuego.usa_toy(e))
	_ok("5 haz de gas encendido (fuego) y para el agua", bool(ProjectSettings.get_setting("magic_symbols/vfx_haz_gas", false))
		and bool(ProjectSettings.get_setting("magic_symbols/vfx_haz_gas_agua", false)))


# ---------------------------------------------------------------------------------------------------------------------
#  6 · SFX
# ---------------------------------------------------------------------------------------------------------------------

func _gd_de(dir: String, salida: Array) -> void:
	for f in DirAccess.get_files_at(dir):
		if f.ends_with(".gd"):
			salida.append(dir + "/" + f)
	for d in DirAccess.get_directories_at(dir):
		_gd_de(dir + "/" + d, salida)


func _resuelve_sfx(cfg: Dictionary) -> bool:
	var lista: Array = Sfx.archivos_de(cfg)
	if lista.is_empty():
		return false
	for a in lista:
		if not ResourceLoader.exists(Sfx.CARPETA + String(a)):
			return false
	return true


func _resuelve_sfx3d(cfg: Dictionary) -> bool:
	for clave in ["f_lc", "f_sn", "f"]:
		if not cfg.has(clave):
			continue
		var v: Variant = cfg[clave]
		var lista: Array = v if v is Array else [v]
		var todos: bool = not lista.is_empty()
		for a in lista:
			todos = todos and ResourceLoader.exists(Sfx3D.CARPETA + String(a))
		if todos:
			return true
	# 10/12: el juego cae a `f_respaldo` si falta el archivo principal (los `sn_*` están en .gitignore y no están en todas las máquinas).
	if cfg.has("f_respaldo") and ResourceLoader.exists(Sfx3D.CARPETA + String(cfg["f_respaldo"])):
		return true
	return false


func _sfx() -> void:
	var re := RegEx.new()
	re.compile("\\b(Sfx3D|Sfx)\\.(play|play_en|play_ui|bucle|ambiente)\\(\\s*(?:[^,()\"]+(?:\\([^()]*\\))?\\s*,\\s*)?\"([a-z0-9_]+)\"")
	var archivos: Array = []
	for d in DIRS_CODIGO:
		_gd_de(d, archivos)
	var pedidas: Dictionary = {}          # "Sfx|clave" -> primer sitio
	for ruta in archivos:
		var lineas: PackedStringArray = FileAccess.get_file_as_string(ruta).split("\n")
		for i in range(lineas.size()):
			for m in re.search_all(lineas[i]):
				# 27/12/2026: un literal seguido de «+» es solo el principio de una clave compuesta («lesma_»+variante, `limo_3d.gd`), no una clave.
				if lineas[i].substr(m.get_end()).strip_edges().begins_with("+"):
					continue
				var cls: String = m.get_string(1)
				var fn: String = m.get_string(2)
				var tabla: String = "AMB" if fn == "ambiente" else cls
				var k: String = "%s|%s" % [tabla, m.get_string(3)]
				if not pedidas.has(k):
					pedidas[k] = "%s:%d" % [ruta, i + 1]
	var faltan: Array = []
	var sin_archivo: Array = []
	for k in pedidas:
		var tabla: String = String(k).get_slice("|", 0)
		var clave: String = String(k).get_slice("|", 1)
		var existe: bool = false
		var resuelve: bool = false
		if tabla == "Sfx":
			existe = Sfx.CATALOGO.has(clave)
			resuelve = existe and _resuelve_sfx(Sfx.CATALOGO[clave])
		elif tabla == "Sfx3D":
			existe = Sfx3D.CATALOGO.has(clave) or Sfx3D.AMBIENTES.has(clave)
			resuelve = existe and _resuelve_sfx3d(Sfx3D.CATALOGO[clave] if Sfx3D.CATALOGO.has(clave) else Sfx3D.AMBIENTES[clave])
		else:
			existe = Sfx3D.AMBIENTES.has(clave)
			resuelve = existe and _resuelve_sfx3d(Sfx3D.AMBIENTES[clave])
		if not existe:
			if CLAVES_FUERA_DE_GENERADOS.has(clave):
				_aviso("6 clave «%s» pedida y sin catálogo, fuera de los generados: %s" % [clave, CLAVES_FUERA_DE_GENERADOS[clave]], String(pedidas[k]))
			else:
				faltan.append("%s (%s)" % [k, pedidas[k]])
		elif not resuelve:
			sin_archivo.append("%s (%s)" % [k, pedidas[k]])
	_ok("6 toda clave de SFX que pide el código existe en su catálogo (%d claves)" % pedidas.size(), faltan.is_empty(), str(faltan))
	_ok("6 toda clave de SFX pedida resuelve a archivos que están", sin_archivo.is_empty(), str(sin_archivo))
	for tipo in AmbienteZona.SONIDO_POR_TIPO:
		var clave: String = String(AmbienteZona.SONIDO_POR_TIPO[tipo])
		if tipo == "lago":
			# 10/12: el lago no usa Sfx.CATALOGO: `AmbienteZona._arrancar` toca `Sfx3D.bucle("agua")`.
			_ok("6 ambiente de zona «%s» → bucle 3D «agua» resuelve" % tipo, Sfx3D.AMBIENTES.has("agua") and _resuelve_sfx3d(Sfx3D.AMBIENTES["agua"]))
			continue
		_ok("6 ambiente de zona «%s» → «%s» resuelve" % [tipo, clave], Sfx.CATALOGO.has(clave) and _resuelve_sfx(Sfx.CATALOGO[clave]))
	_ok("6 pájaros del ambiente resuelven", Sfx.CATALOGO.has(AmbienteZona.SONIDO_PAJAROS) and _resuelve_sfx(Sfx.CATALOGO[AmbienteZona.SONIDO_PAJAROS]))
	for clave in Sfx3D.AMBIENTES:
		_ok("6 bucle de ambiente «%s» resuelve" % clave, _resuelve_sfx3d(Sfx3D.AMBIENTES[clave]))
	_ok("6 el agua que corre suena con la referencia de Pablo (29/11)", String((Sfx3D.AMBIENTES["agua"] as Dictionary)["f"]) == "agua_flujo_referencia_loop.wav")
	for luz in LuzZona3D.ZONAS:
		_ok("6 la luz «%s» tiene ambiente sonoro" % luz, AmbienteZona.SONIDO_POR_TIPO.has(AmbienteZona.tipo_de_luz(String(luz))))
