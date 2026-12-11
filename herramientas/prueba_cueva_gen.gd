extends "res://herramientas/prueba_cueva_terrafina.gd"
## ASPECTO PILOTO DE CUEVA EN EL GENERADOR (11/12/2026, lote `cueva_terrafina_gen`: CuevaTerrafinaGen01 y CuevaTerrafinaGen02). Sin ventana, con la escena de verdad:
##   0 · el .txt es lo que el generador saca de sus parámetros, carga sin avisos y cada pieza existe (lo de las otras pruebas de nivel);
##   1 · la escena lleva el guion piloto_cueva_gen.gd y el nodo Reglas; el laboratorio de suelo y el piloto se montan;
##   2 · cada zona con nombre y tema tiene su foco, y el foco cae en suelo libre (ni en pared ni en la casilla de una pieza);
##   3 · el vestido: las líneas `; atrezo`/`; antorcha`/`; techo` están en el mapa, la escena monta todas, y la MISMA semilla da el MISMO vestido;
##   4 · el vestido no cambia por dónde se pasa: desde la entrada se llega ANDANDO a cada sala (contando lo que abre cada puzle) y a cada salida;
##   5 · los mapas viejos no cambian: sin `aspecto_piloto` el generador no escribe `tema=` ni vestido de cueva.
##   godot --headless --fixed-fps 30 --path . --script res://herramientas/prueba_cueva_gen.gd [-- rapido] [-- solo=CuevaTerrafinaGen01]
## Acaba con «FALLOS: n».
const NIVELES_GEN: Array = ["CuevaTerrafinaGen01", "CuevaTerrafinaGen02"]


func _escenario() -> void:
	Partida.carpeta = CARPETA
	kit_de_pruebas = false
	avisos_permitidos = ["la cámara tendrá que acercarse al máximo"]          # los pasillos estrechos del recorrido (como en las cuevas de revisión)
	Flags.nuevo()
	Estado.nuevo()
	var rapido: bool = OS.get_cmdline_user_args().has("rapido")
	var solo: String = ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("solo="):
			solo = a.substr(5)
	_sin_aspecto_no_cambia()
	for nombre in NIVELES_GEN:
		if solo != "" and nombre != solo:
			continue
		_ok("0 %s: existen el mapa y la escena" % nombre, FileAccess.file_exists(Exportador.ruta_mapa(nombre)) and FileAccess.file_exists(Exportador.ruta_escena(nombre)))
		_determinismo(nombre)
		await _cargar_nivel(nombre)
		await _comprobar_estatico()
		_comprobar_aspecto(nombre)
		await _comparar_colision(nombre)
		await _apagar_trampas()
		await _recorrer(not rapido)
		await _descargar()
	_borrar_carpeta()


func _cargar_nivel(nombre: String) -> void:
	await cargar(Exportador.ruta_escena(nombre), false)
	# el suelo y el vestido del piloto se montan después del velo
	var reglas: Node = maqueta.get_node_or_null("Reglas") if maqueta != null else null
	var t0: int = Time.get_ticks_msec()
	while reglas != null and (reglas.get("lab") == null or not bool(reglas.get("lab").get("listo"))) and Time.get_ticks_msec() - t0 < 120000:
		await process_frame
	await avanzar(40)
	await _preparar_nivel(nombre)
	var t1: int = Time.get_ticks_msec()
	while maqueta != null and not bool(maqueta.get("v4_listo")) and Time.get_ticks_msec() - t1 < 120000:
		await process_frame
	await avanzar(10)


## Lo que el generador saca de un mapa viejo (sin `aspecto_piloto`) no lleva ni tema ni vestido de cueva.
func _sin_aspecto_no_cambia() -> void:
	var texto: String = FileAccess.get_file_as_string(Exportador.ruta_mapa("Cueva_Terrafina"))
	var m: Dictionary = Exportador.generar_desde_texto(texto)
	var t2: String = Exportador.texto_mapa(m)
	_ok("5 Cueva_Terrafina (sin aspecto piloto): ni `tema=` ni vestido de cueva", not t2.contains(" tema=") and not t2.contains("; atrezo ") and not t2.contains("; antorcha "))
	_ok("5 Cueva_Terrafina: el texto regenerado es el del disco", Exportador._sin_fecha(t2) == Exportador._sin_fecha(texto))
	var esc: String = Exportador.texto_escena(m)
	_ok("5 Cueva_Terrafina: la escena regenerada sigue con la maqueta (no el piloto)", esc.contains("prueba_test2.gd") and not esc.contains("piloto_cueva_gen"))


## Misma semilla = mismo vestido: el generador, dos veces desde el .txt, da las mismas líneas, y son las del disco.
func _determinismo(nombre: String) -> void:
	var texto: String = FileAccess.get_file_as_string(Exportador.ruta_mapa(nombre))
	var a: Dictionary = Exportador.generar_desde_texto(texto)
	var b: Dictionary = Exportador.generar_desde_texto(texto)
	var la: String = "\n".join(PackedStringArray(a["lineas"]))
	var lb: String = "\n".join(PackedStringArray(b["lineas"]))
	_ok("3 %s: dos veces el generador desde el .txt da las mismas líneas (misma semilla, mismo vestido)" % nombre, la == lb and la.length() > 100)
	var n_disco: int = 0
	var n_gen: int = 0
	for l in texto.split("\n"):
		if l.begins_with("; atrezo "):
			n_disco += 1
	for l in a["lineas"]:
		if String(l).begins_with("; atrezo "):
			n_gen += 1
	_ok("3 %s: el vestido del disco es el que sale del generador (%d piezas de atrezo)" % [nombre, n_disco], n_disco == n_gen and n_disco > 50, "%d / %d" % [n_disco, n_gen])
	_ok("3 %s: lleva techo de sombra y antorchas" % nombre, texto.contains("\n; techo -12 -12 ") and texto.contains("\n; antorcha pared "))
	_estable_ante_retoque(nombre, texto, a)
	_retoques_del_vestido(nombre, texto, a)


## El texto del mapa con unos parámetros cambiados (la línea `; generador`).
func _con_parametros(texto: String, cambios: Dictionary) -> String:
	var par: Dictionary = Exportador.parametros_de(texto)
	for k in cambios:
		par[k] = cambios[k]
	var l: PackedStringArray = texto.split("\n")
	for i in range(l.size()):
		if l[i].begins_with("; generador "):
			l[i] = "; generador " + JSON.stringify(par)
	return "\n".join(l)


## Las líneas del vestido (`; atrezo` y `; antorcha`) de un resultado de `generar`.
func _lineas_vestido(m: Dictionary) -> PackedStringArray:
	var r: PackedStringArray = PackedStringArray()
	for l in m["lineas"]:
		if String(l).begins_with("; atrezo ") or String(l).begins_with("; antorcha "):
			r.append(String(l))
	return r


## 3c (11/12, «ver y retocar el vestido desde la herramienta»): `vestido_quitado`, `vestido_movido` y `sin_vestir` cambian SOLO lo pedido; lo que no se puede
## (mover a una pared, un id que no existe) va a `huerfanos` con tipo «vestido»; los retoques se guardan en el .txt y vuelven igual; y un retoque sigue
## valiendo después de pintar un muro lejos de él.
func _retoques_del_vestido(nombre: String, texto: String, a: Dictionary) -> void:
	var base: PackedStringArray = _lineas_vestido(a)
	var vest: Array = a.get("vestido", [])
	_ok("3c %s: el generador da la lista del vestido con ids (%d piezas, tantas como líneas)" % [nombre, vest.size()], vest.size() == base.size() and vest.size() > 50, "%d / %d" % [vest.size(), base.size()])
	var ids: Dictionary = {}
	for v in vest:
		ids[String(v["id"])] = true
	_ok("3c %s: los ids del vestido no se repiten" % nombre, ids.size() == vest.size())
	if vest.size() < 10:
		return
	var filas: Array = a["filas"]
	# Una pieza de atrezo cualquiera, una antorcha de pie (si hay) y una casilla de suelo libre lejos de ellas.
	var pq: Dictionary = {}
	var pm: Dictionary = {}
	for v in vest:
		if pq.is_empty() and String(v["antorcha"]) == "":
			pq = v
		elif pm.is_empty() and String(v["antorcha"]) == "" and (v["c"] as Vector2i).distance_to(pq["c"]) > 6.0:
			pm = v
	var ocupadas: Dictionary = {}
	for v in vest:
		ocupadas[v["c"]] = true
	for o in a["objetos"]:
		ocupadas[o["c"]] = true
	var destino := Vector2i(-1, -1)
	for y in range(1, filas.size() - 1):
		for x in range(1, String(filas[y]).length() - 1):
			var cc := Vector2i(x, y)
			if String(filas[y])[x] == "." and not ocupadas.has(cc) and cc.distance_to(pm["c"]) > 3.0 and cc.distance_to(pq["c"]) > 3.0:
				destino = cc
				break
		if destino.x >= 0:
			break
	var pared := Vector2i(-1, -1)
	for y in range(filas.size()):
		var x2: int = String(filas[y]).find("#")
		if x2 >= 0:
			pared = Vector2i(x2, y)
			break
	# Quitar
	var b: Dictionary = Exportador.generar_desde_texto(_con_parametros(texto, {"vestido_quitado": [String(pq["id"])]}))
	var lb: PackedStringArray = _lineas_vestido(b)
	var falta: PackedStringArray = PackedStringArray()
	for l in base:
		if not lb.has(l):
			falta.append(l)
	_ok("3c %s: quitar «%s» quita su línea y nada más" % [nombre, String(pq["id"])], lb.size() == base.size() - 1 and falta.size() == 1 and falta[0].begins_with("; atrezo %s %d %d" % [String(pq["pid"]), (pq["c"] as Vector2i).x, (pq["c"] as Vector2i).y]),
		"%d → %d, faltan %s" % [base.size(), lb.size(), str(falta)])
	# Mover
	var mov: Dictionary = {String(pm["id"]): [destino.x, destino.y]}
	var t_mov: String = _con_parametros(texto, {"vestido_movido": mov})
	var cm: Dictionary = Exportador.generar_desde_texto(t_mov)
	var lc: PackedStringArray = _lineas_vestido(cm)
	var distintas: PackedStringArray = PackedStringArray()
	for l in lc:
		if not base.has(l):
			distintas.append(l)
	var movida: bool = false
	for v in cm.get("vestido", []):
		movida = movida or (String(v["id"]) == String(pm["id"]) and (v["c"] as Vector2i) == destino and (v["de"] as Vector2i) == (pm["c"] as Vector2i))
	_ok("3c %s: mover «%s» a %s cambia solo su línea (misma pieza, otra casilla)" % [nombre, String(pm["id"]), str(destino)],
		destino.x >= 0 and movida and lc.size() == base.size() and distintas.size() == 1 and distintas[0].begins_with("; atrezo %s %d %d" % [String(pm["pid"]), destino.x, destino.y]), str(distintas))
	# Mover a una pared: no se mueve y va a huérfanos
	var cp: Dictionary = Exportador.generar_desde_texto(_con_parametros(texto, {"vestido_movido": {String(pm["id"]): [pared.x, pared.y]}}))
	var h_pared: bool = (cp["huerfanos"] as Array).any(func(h: Dictionary) -> bool: return String(h["tipo"]) == "vestido" and String(h["clave"]) == String(pm["id"]))
	_ok("3c %s: mover a una pared no se aplica y queda como huérfano con su motivo" % nombre, h_pared and _lineas_vestido(cp) == base)
	# Un id que no existe
	var cx: Dictionary = Exportador.generar_desde_texto(_con_parametros(texto, {"vestido_quitado": ["999,999:nada"]}))
	_ok("3c %s: quitar un id que no existe no cambia nada y queda como huérfano" % nombre,
		(cx["huerfanos"] as Array).any(func(h: Dictionary) -> bool: return String(h["tipo"]) == "vestido" and String(h["clave"]) == "999,999:nada") and _lineas_vestido(cx) == base)
	# Sin vestir
	var cs: Vector2i = pq["c"]
	var en_cs: int = 0
	for v in vest:
		en_cs += 1 if (v["c"] as Vector2i) == cs else 0
	var d: Dictionary = Exportador.generar_desde_texto(_con_parametros(texto, {"sin_vestir": ["%d,%d" % [cs.x, cs.y]]}))
	var ld: PackedStringArray = _lineas_vestido(d)
	var nuevas_d: int = 0
	for l in ld:
		nuevas_d += 0 if base.has(l) else 1
	_ok("3c %s: «sin vestir» en %s quita sus %d piezas y nada más" % [nombre, str(cs), en_cs], ld.size() == base.size() - en_cs and nuevas_d == 0 and en_cs >= 1, "%d → %d, nuevas %d" % [base.size(), ld.size(), nuevas_d])
	# Ida y vuelta por el .txt
	var t2: String = Exportador.texto_mapa(cm)
	_ok("3c %s: el .txt guarda el retoque (`vestido_movido` en la línea del generador)" % nombre, Exportador.parametros_de(t2).has("vestido_movido"))
	var cm2: Dictionary = Exportador.generar_desde_texto(t2)
	_ok("3c %s: releído el .txt, sale el mismo vestido retocado" % nombre, _lineas_vestido(cm2) == lc)
	# Un muro pintado lejos no rompe el retoque (el id sigue existiendo)
	var lejos := Vector2i(-1, -1)
	for y in range(1, filas.size() - 1):
		for x in range(1, String(filas[y]).length() - 1):
			var c3 := Vector2i(x, y)
			if c3.distance_to(pm["c"]) > 10.0 and c3.distance_to(destino) > 10.0 and String(filas[y])[x] == "." and String(filas[y - 1])[x] == "." and String(filas[y + 1])[x] == "." and String(filas[y])[x - 1] == "." and String(filas[y])[x + 1] == ".":
				lejos = c3
				break
		if lejos.x >= 0:
			break
	var lt: PackedStringArray = t_mov.split("\n")
	lt.append("; retoques %d,%d#" % [lejos.x, lejos.y])
	var e: Dictionary = Exportador.generar_desde_texto("\n".join(lt))
	var sigue: bool = false
	for v in e.get("vestido", []):
		sigue = sigue or (String(v["id"]) == String(pm["id"]) and (v["c"] as Vector2i) == destino)
	var h_e: bool = (e["huerfanos"] as Array).any(func(h: Dictionary) -> bool: return String(h["tipo"]) == "vestido")
	_ok("3c %s: con un muro pintado lejos en %s, la pieza movida sigue movida" % [nombre, str(lejos)], lejos.x >= 0 and sigue and not h_e)


## 3b (11/12, «un dado por sala» del vestido de cueva): pintar un muro en una sala (retoque `#`) solo cambia el vestido de ESA sala. Fuera de ella (con un margen
## de 3 casillas: la separación entre fuegos y el hueco de las piezas de centro cruzan el borde) las líneas `; atrezo` y `; antorcha` tienen que ser las mismas.
func _estable_ante_retoque(nombre: String, texto: String, a: Dictionary) -> void:
	var filas: Array = a["filas"]
	var sala := Rect2i()
	var celda := Vector2i(-1, -1)
	for l in a["lineas"]:
		var t: PackedStringArray = String(l).split(" ", false)
		if not String(l).begins_with("; zona ") or not String(l).contains(" nombre=") or t.size() < 3 or not t[2].contains(".."):
			continue
		var p0: PackedStringArray = t[2].get_slice("..", 0).split(",")
		var p1: PackedStringArray = t[2].get_slice("..", 1).split(",")
		var r := Rect2i(Vector2i(p0[0].to_int(), p0[1].to_int()), Vector2i(p1[0].to_int() - p0[0].to_int() + 1, p1[1].to_int() - p0[1].to_int() + 1))
		for y in range(r.position.y + 1, r.end.y - 1):
			for x in range(r.position.x + 1, r.end.x - 1):
				var todo_suelo: bool = true
				for j in range(-1, 2):
					for i in range(-1, 2):
						todo_suelo = todo_suelo and String(filas[y + j])[x + i] == "."
				if todo_suelo:
					celda = Vector2i(x, y)
					break
			if celda.x >= 0:
				break
		if celda.x >= 0:
			sala = r
			break
	_ok("3b %s: hay una sala con suelo libre donde pintar un muro" % nombre, celda.x >= 0)
	if celda.x < 0:
		return
	var token: String = "%d,%d#" % [celda.x, celda.y]
	var lineas_txt: PackedStringArray = texto.split("\n")
	var puesto: bool = false
	for i in range(lineas_txt.size()):
		if lineas_txt[i].begins_with("; retoques "):
			lineas_txt[i] += " " + token
			puesto = true
	if not puesto:
		lineas_txt.append("; retoques " + token)
	var b: Dictionary = Exportador.generar_desde_texto("\n".join(lineas_txt))
	var cerca: Rect2i = sala.grow(3)
	var vestido_fuera: Callable = func(lin: Array) -> PackedStringArray:
		var res: PackedStringArray = PackedStringArray()
		for l in lin:
			var t: PackedStringArray = String(l).split(" ", false)
			var xy := Vector2i(-999, -999)
			if String(l).begins_with("; atrezo ") and t.size() >= 5:
				xy = Vector2i(t[3].to_int(), t[4].to_int())
			elif String(l).begins_with("; antorcha ") and t.size() >= 5:
				xy = Vector2i(t[3].to_int(), t[4].to_int())
			else:
				continue
			if not cerca.has_point(xy):
				res.append(String(l))
		return res
	var fa: PackedStringArray = vestido_fuera.call(a["lineas"])
	var fb: PackedStringArray = vestido_fuera.call(b["lineas"])
	var distintas: int = 0
	var ejemplo: String = ""
	var en_b: Dictionary = {}
	for l in fb:
		en_b[l] = true
	for l in fa:
		if not en_b.has(l):
			distintas += 1
			if ejemplo == "":
				ejemplo = l
	_ok("3b %s: un muro pintado en %s (sala %s) no cambia el vestido del resto del mapa (%d líneas fuera de la sala)" % [nombre, str(celda), str(sala), fa.size()],
		distintas == 0 and fa.size() == fb.size() and fa.size() > 50, "%d distintas, %d / %d; p. ej. «%s»" % [distintas, fa.size(), fb.size(), ejemplo])


func _comprobar_aspecto(nombre: String) -> void:
	var reglas: Node = maqueta.get_node_or_null("Reglas")
	_ok("1 %s: la escena lleva el guion del piloto de cueva y el nodo Reglas" % nombre, String(maqueta.get_script().resource_path) == Exportador.GUION_PILOTO_CUEVA and reglas != null)
	if reglas == null:
		return
	_ok("1 %s: el laboratorio de suelo está listo y el piloto V5 montado" % nombre, reglas.get("lab") != null and bool(reglas.get("lab").get("listo")) and bool(maqueta.get("v4_listo")))
	# 2 · focos
	var zonas: Array = maqueta.get("_g_zonas")
	var focos: Array = maqueta.get("_g_focos")
	var piezas: Dictionary = maqueta.get("_g_piezas")
	var filas: PackedStringArray = maqueta.get("_g_filas")
	_ok("2 %s: el mapa trae zonas con tema (%d)" % [nombre, zonas.size()], zonas.size() >= 8)
	var mal: PackedStringArray = PackedStringArray()
	var sin_foco: PackedStringArray = PackedStringArray()
	var con_rotulo: int = 0
	for z in zonas:
		var r: Rect2i = z["rect"]
		if bool(z["rotulo"]):
			con_rotulo += 1
		var hay: bool = false
		for f in focos:
			var c: Vector2i = f[1]
			if r.has_point(c) and String(z["tema"]) != "":
				hay = true
				var letra: String = filas[c.y][c.x]
				if letra == "#" or piezas.has(c) or not ".g".contains(letra):
					mal.append("%s %s «%s»" % [String(z["nombre"]), str(c), letra])
		if not hay:
			sin_foco.append(String(z["nombre"]))
	_ok("2 %s: hay foco en cada sala con nombre y tema (%d zonas, %d con rótulo)" % [nombre, zonas.size(), con_rotulo], sin_foco.is_empty(), "sin foco: " + ", ".join(sin_foco))
	_ok("2 %s: ningún foco cae en pared ni en la casilla de una pieza" % nombre, mal.is_empty(), ", ".join(mal))
	# focos distintos entre sí y alguno en cada tema
	var temas: Dictionary = {}
	for z in zonas:
		temas[String(z["tema"])] = true
	_ok("2 %s: salas de varios temas (%s)" % [nombre, ", ".join(PackedStringArray(temas.keys()))], temas.size() >= 4)
	# antorchas de pie de cada foco montadas
	var focos_v3: int = 0
	var v3: Node = maqueta.get("_v3") as Node
	if v3 != null:
		for n in v3.get_children():
			focos_v3 += 1 if n is PiezaFuego3D else 0
	_ok("2 %s: el piloto monta una antorcha de pie por foco (%d de %d)" % [nombre, focos_v3, focos.size()], focos_v3 == focos.size(), "%d montadas" % focos_v3)
	# hitos, recorrido y pozos: informativo + que no haya hito en la casilla de una pieza
	var hitos: Array = maqueta.get("v5_hitos")
	var hito_mal: PackedStringArray = PackedStringArray()
	for h in hitos:
		var cel: Vector2i = h["celda"]
		if piezas.has(cel):
			hito_mal.append("%s en %s" % [String(h["tipo"]), str(cel)])
	_ok("2 %s: ningún hito sobre una pieza; hitos puestos: %s" % [nombre, str(hitos.map(func(h: Dictionary) -> String: return "%s/%s" % [h["sala"], h["tipo"]]))], hito_mal.is_empty(), ", ".join(hito_mal))
	_ok("2 %s: al menos el hito de la raíz (sala del inicio) está puesto" % nombre, hitos.any(func(h: Dictionary) -> bool: return String(h["tipo"]) == "raiz"))
	# 3 · el vestido montado
	var atrezo: Array = reglas.get("atrezo")
	var n_lineas: int = 0
	for l in FileAccess.get_file_as_string(Exportador.ruta_mapa(nombre)).split("\n"):
		if l.begins_with("; atrezo "):
			n_lineas += 1
	_ok("3 %s: la escena monta el atrezo del mapa (%d de %d líneas; el resto, atrezo que el piloto quita para dejar sitio a los hitos)" % [nombre, atrezo.size(), n_lineas], atrezo.size() >= int(n_lineas * 0.7), "%d montadas" % atrezo.size())
	var n_ant: int = 0
	for n in maqueta.get_children():
		n_ant += 1 if String(n.name).begins_with("Antorcha_") else 0
	_ok("3 %s: monta las antorchas del vestido (%d)" % [nombre, n_ant], n_ant >= 3)
	var sitios: Array = reglas.get("SITIOS")
	_ok("3 %s: Reglas.SITIOS trae entrada, salas y salida (%d)" % [nombre, sitios.size()], sitios.size() >= 5 and String(sitios[0][0]) == "entrada")
	var lab_cfg: Dictionary = reglas.get("lab_config")
	_ok("3 %s: suelo de la prueba 59: zonas húmedas, lajas y tramo fuera" % nombre, not (lab_cfg.get("ZONAS_HUMEDAS", []) as Array).is_empty() and (lab_cfg.get("LAJAS_FIJAS", []) as Array).size() >= 1 and lab_cfg.get("TRAMO_SUELO") == Vector2i(-50, -50))
	for c in (lab_cfg.get("LAJAS_FIJAS", []) as Array):
		_ok("3 %s: la laja fija %s está en suelo libre" % [nombre, str(c)], ".g".contains(filas[c.y][c.x]) and not piezas.has(c))
	# la luz azul de las zonas, apagada
	var z3d: Node = maqueta.get_node_or_null("Zonas3D")
	var azul: bool = false
	if z3d != null:
		for zz in z3d.get("zonas"):
			azul = azul or String((zz as Dictionary).get("luz", "")) != ""
	_ok("3 %s: sin la luz azul de las zonas" % nombre, z3d != null and not azul)
