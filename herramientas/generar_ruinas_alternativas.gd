extends "res://herramientas/generar_ruinas_glifos.gd"
## Tres alas de siete salas. Se mantienen los planos del generador de ruinas
## y sus instancias del catálogo; cada ala se carga por separado para acotar memoria.
## Primero: python tools/preparar_ruinas_variantes.py
## godot --headless --path . --script res://herramientas/generar_ruinas_alternativas.gd -- sin_cargar [ala=A]
const CONFIG_ALTERNATIVAS: String = "res://mundo/datos_nivel/ruinas_alternativas.json"

func _escenario() -> void:
	Catalogo.recargar()
	var config: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(CONFIG_ALTERNATIVAS))
	var filtro: String = ""
	var cargar_alas: bool = true
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("ala="): filtro = arg.substr(4)
		if arg == "sin_cargar": cargar_alas = false
	for ala in config["alas"]:
		if filtro != "" and not String(ala["nombre"]).ends_with(filtro): continue
		if OS.get_cmdline_user_args().has("buscar"): ala["semilla"] = 0
		await _generar_ala(ala, cargar_alas)

func _generar_ala(ala: Dictionary, cargar_ala: bool) -> void:
	var nombre: String = ala["nombre"]
	var pedidos: Array = []
	for sala in ala["salas"]: pedidos.append(sala["id"])
	# Primero las piezas grandes; el número visible de sala no depende de la
	# distancia de colocación: el selector conserva la numeración 10..30.
	pedidos.sort_custom(func(a: String, b: String) -> bool:
		var ca: Dictionary = Catalogo.todos()[a]
		var cb: Dictionary = Catalogo.todos()[b]
		return int(ca["ancho"]) * int(ca["alto"]) > int(cb["ancho"]) * int(cb["alto"]))
	var cfg: Dictionary = {"nombre": nombre, "muestrarios": [], "puzles": pedidos, "enemigos_extra": [], "avisos_ok": AVISOS_CAMARA,
		"params": {"estilo": "ruinas", "luz": "mazmorra", "algoritmo": "pagina", "titulo_nivel": ala["titulo"],
			"ancho": 68, "alto": 58, "n_salas": 12, "lado_min": 11, "lado_max": 14, "simetria": false, "pasillos": 30, "bucles": 25,
			"enemigos": 0.0, "arqueros": 0, "ruinas_completas": true, "braseros": 0.0, "jarrones": 0.0,
			"decorado": false, "tesoro": false, "runas": "fuego,agua,tierra,flecha,linea,rebote,buscar,raido,suelo"}}
	var mapa: Dictionary = {}
	var motivos: PackedStringArray = []
	var semilla_fija: int = int(ala.get("semilla", 0))
	for semilla in ([semilla_fija] if semilla_fija > 0 else range(1, 41)):
		printerr("%s: semilla %d" % [nombre, semilla])
		var resultado: Array = _colocar(_parametros(cfg, semilla), cfg, motivos)
		if not resultado.is_empty():
			mapa = resultado[1]
			break
	_ok(nombre + ": caben las siete salas", not mapa.is_empty(), "\n".join(motivos.slice(maxi(0, motivos.size() - 2))))
	if mapa.is_empty(): return
	var res: Dictionary = Exportador.exportar(mapa)
	_ok(nombre + ": exportado por el generador", bool(res["ok"]), str(res))
	if not bool(res["ok"]): return
	var destinos: Array = []
	for datos_sala in ala["salas"]:
		for sala in mapa["salas"]:
			if String(sala.get("catalogo", "")) != String(datos_sala["id"]): continue
			var entrada: Vector2i = _entrada_de_sala(mapa, sala, datos_sala)
			destinos.append({"numero": int(datos_sala["numero"]), "titulo": datos_sala["titulo"], "id": datos_sala["id"], "celda": entrada})
	var ruta: String = Exportador.ruta_escena(nombre)
	var escena: String = FileAccess.get_file_as_string(ruta)
	escena = escena.replace("[node name=\"Prueba", "[ext_resource type=\"Script\" path=\"res://escenas/ruinas_alternativas_control.gd\" id=\"9_alt\"]\n\n[node name=\"Prueba")
	escena += "\n[node name=\"RuinasAlternativas\" type=\"Node\" parent=\".\"]\nscript = ExtResource(\"9_alt\")\ndestinos = " + var_to_str(destinos) + "\n"
	var f := FileAccess.open(ruta, FileAccess.WRITE)
	f.store_string(escena)
	f.close()
	print(nombre, " SEMILLA ", mapa["parametros"]["semilla"], " SALAS ", destinos.size())
	if cargar_ala:
		await cargar(ruta, false)
		var pz: Puzle3D = maqueta.get_node("Puzles")
		_ok(nombre + ": sin avisos de piezas", pz.avisos.is_empty(), str(pz.avisos))
		maqueta.get_parent().remove_child(maqueta)
		maqueta.queue_free()
		maqueta = null
		await avanzar(8)

static func _entrada_de_sala(mapa: Dictionary, sala: Dictionary, datos: Dictionary) -> Vector2i:
	var origen: Vector2i = Vector2i.ZERO
	var plantilla: Dictionary = Catalogo.todos()[String(datos["id"])]
	for linea in plantilla["lineas"]:
		var t: PackedStringArray = String(linea).split(" ", false)
		if t.size() < 6 or t[1] != "pieza" or not t[4].is_valid_int() or not t[5].is_valid_int(): continue
		var ancla: String = String(sala["inst"]) + "_" + t[2]
		for global in mapa["lineas"]:
			var g: PackedStringArray = String(global).split(" ", false)
			if g.size() >= 6 and g[1] == "pieza" and g[2] == ancla:
				origen = Vector2i(int(g[4]) - int(t[4]), int(g[5]) - int(t[5]))
		break
	var x: int = int(datos["entrada"][0])
	if x < 0:
		var ancho: int = int(sala["rect"].size.x)
		x = int((ancho - 1) / 2) if x == -1 else ancho - 1
	return origen + Vector2i(x, int(datos["entrada"][1]))
