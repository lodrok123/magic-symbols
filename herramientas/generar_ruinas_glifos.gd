extends "res://herramientas/generar_niveles_cueva_ruinas.gd"
## Nivel aislado de los nueve diseños. Usa el generador pagina con estilo ruinas,
## sus plantillas, su buscador de salas y su exportador. No cambia otros niveles.
## godot --headless --path . --script res://herramientas/generar_ruinas_glifos.gd
## -- semilla=N fija una semilla; -- buscar busca otra. -- sin_cargar solo exporta.

const NOMBRE_GLIFOS: String = "RuinasGlifos"
const SALAS_GLIFOS: Array = ["rg_patio_oficios", "rg_pila_esquina", "rg_galeria_partida", "rg_guardian_oficio", "rg_pasillo_prestado", "rg_cisterna", "rg_puerta_escucha", "rg_fuego_elige", "rg_perseguidor_losa"]
const CONTROL: String = "res://escenas/ruinas_glifos_control.gd"

func _escenario() -> void:
	Catalogo.recargar()
	var semilla: int = 9
	var cargar_escena: bool = true
	for argumento in OS.get_cmdline_user_args():
		if argumento.begins_with("semilla="): semilla = int(argumento.substr(8))
		if argumento == "buscar": semilla = 0
		if argumento == "sin_cargar": cargar_escena = false
	var cfg: Dictionary = {
		"nombre": NOMBRE_GLIFOS, "muestrarios": [], "puzles": SALAS_GLIFOS, "enemigos_extra": [], "avisos_ok": AVISOS_CAMARA,
		"params": {"estilo": "ruinas", "luz": "mazmorra", "titulo_nivel": "Ruinas de los glifos - nueve salas", "algoritmo": "pagina", "ancho": 76, "alto": 66, "n_salas": 13,
			"lado_min": 11, "lado_max": 16, "simetria": false, "pasillos": 30, "bucles": 25, "enemigos": 0.0, "arqueros": 0, "ruinas_completas": true,
			"braseros": 0.0, "jarrones": 0.0, "decorado": false, "tesoro": false, "runas": "fuego,agua,tierra,flecha,linea,rebote,buscar,raido,suelo"}}
	var elegido: Dictionary = {}
	var motivos: PackedStringArray = []
	for s in ([semilla] if semilla > 0 else range(1, 81)):
		printerr("RuinasGlifos: semilla %d" % s)
		var r: Array = _colocar(_parametros(cfg, int(s)), cfg, motivos)
		if not r.is_empty():
			elegido = r[1]
			break
	_ok("el generador coloca las nueve salas", not elegido.is_empty(), "\n".join(motivos.slice(maxi(0, motivos.size() - 3))))
	if elegido.is_empty(): return
	adaptar_huecos(elegido)
	var exportado: Dictionary = Exportador.exportar(elegido)
	_ok("se exportan mapa y escena de ruinas", bool(exportado["ok"]), str(exportado))
	if not bool(exportado["ok"]): return
	var ruta: String = Exportador.ruta_escena(NOMBRE_GLIFOS)
	var escena: String = FileAccess.get_file_as_string(ruta)
	escena = escena.replace("[node name=\"Prueba", "[ext_resource type=\"Script\" path=\"%s\" id=\"9_glifos\"]\n\n[node name=\"Prueba" % CONTROL)
	escena += "\n[node name=\"RuinasGlifos\" type=\"Node3D\" parent=\".\"]\nscript = ExtResource(\"9_glifos\")\n"
	var archivo := FileAccess.open(ruta, FileAccess.WRITE)
	archivo.store_string(escena)
	archivo.close()
	print("SEMILLA ELEGIDA: ", elegido["parametros"]["semilla"])
	for sid in elegido["puzles"]: print("SALA ", sid, ": ", elegido["puzles"][sid])
	if cargar_escena:
		await cargar(ruta, false)
		var pz: Puzle3D = maqueta.get_node("Puzles")
		_ok("las piezas y reglas se montan sin avisos", pz.avisos.is_empty(), str(pz.avisos))

## Los espacios de una plantilla significan «no tocar». Por eso se reserva el
## hueco como cuenca y se convierte DESPUES de colocar las salas, antes de exportar.
## La reserva se quita: nunca se monta agua sobre estas casillas.
static func adaptar_huecos(m: Dictionary) -> void:
	var quitar: Array = []
	var huecos: Array = []
	for linea in m["lineas"]:
		var t: PackedStringArray = String(linea).split(" ", false)
		if t.size() < 7 or t[1] != "pieza" or not (t[2].ends_with("_galeria_vacio") or t[2].ends_with("_patio_vacio")): continue
		quitar.append(linea)
		for parte in t:
			if not parte.begins_with("celdas="): continue
			for xy in parte.substr(7).split("+", false):
				var par: PackedStringArray = xy.split(",")
				var c := Vector2i(int(par[0]), int(par[1]))
				var fila: String = m["filas"][c.y]
				m["filas"][c.y] = fila.substr(0, c.x) + " " + fila.substr(c.x + 1)
				huecos.append(c)
	for linea in quitar: m["lineas"].erase(linea)
	m["precipicio"] = huecos
	if not String(m.get("letras_extra", "")).contains(" "): m["letras_extra"] = String(m.get("letras_extra", "")) + " "

func _poner(par: Dictionary, orden: Array, asign: Dictionary, cid: String, sem: int, motivos: PackedStringArray) -> bool:
	var ultimo: String = ""
	for sala in orden:
		var sid: int = int(sala["id"])
		if asign.has(sid): continue
		var prueba: Dictionary = asign.duplicate()
		prueba[sid] = cid
		var m: Dictionary = Generador.new().generar(par, {}, {}, prueba)
		var todos: bool = (m["errores"] as Array).is_empty()
		for clave in prueba: todos = todos and String(m["puzles"].get(clave, "")) == String(prueba[clave])
		if todos:
			asign[sid] = cid
			printerr("  %s en sala %d" % [cid, sid])
			return true
		ultimo = str(m["errores"]) + " " + str(m["avisos"])
	motivos.append("%s: %s" % [cid, ultimo])
	printerr("  NO cabe %s: %s" % [cid, ultimo])
	return false
