extends "res://herramientas/prueba_cueva_gen.gd"
## EL RECORRIDO NUEVO DE LA CUEVA DE TERRA FINA (11/12/2026, lote `cueva_terrafina_recorrido`, nivel CuevaTerrafinaRecorrido01, receta `cueva_terrafina_recorrido`).
## Sin ventana, con la escena de verdad. Además de lo de `prueba_cueva_gen.gd` (carga sin avisos, focos, vestido, recorrido a pie):
##   7 · el orden de las salas es el de la receta (cada unión de la receta es una puerta, directa o por un pasillo) y la ruta principal tiene 10–14 salas;
##   8 · los dos lugares únicos (la sala del rostro y la vena recta) están UNA vez, y su atrezo (`pide_escena atrezo_en_cueva`) también UNA vez: ni duplicado ni
##       vestido generado dentro del recuadro del lugar;
##   9 · la arena del jefe mide ≥ 10 × 10, es la penúltima sala de la ruta y lleva al elemental del bosque (G); la salida va al Bosque_01 con su llegada;
##   10 · el tintero de la vena recta da el glifo `haz`;
##   11 · el tema `obra`: las salas del camino principal (menos boca, jefe y salida) lo llevan y los ramales no; el vestido de obra monta sus piezas sin «no está la pieza»;
##   12 · tiempo de la ruta principal a pie (informativo: casillas por el camino real, 2,3 u por casilla a 3,0 u/s).
## Los puzles de la receta se resuelven con `comprobar_puzles_agua.gd` (cada plantilla con `; prueba`), no aquí.
##   godot --headless --fixed-fps 30 --path . --script res://herramientas/prueba_cueva_recorrido.gd [-- rapido]
## Acaba con «FALLOS: n».
## 11/12: otro nivel del lote con la misma receta se prueba con `-- nivel=CuevaTerrafinaRecorrido02`.
const NIVEL_REC: String = "CuevaTerrafinaRecorrido01"
const LOTE_REC: String = "res://herramientas/generador_mapas/lotes/cueva_terrafina_recorrido.json"
## 11/12: la receta del nivel que se prueba: la de su `receta_de` en el lote (la original del 01 no lleva `camino`: sus nodos son los de la «_glifos»).
var _receta_ruta: String = "res://herramientas/generador_mapas/recetas/cueva_terrafina_recorrido_glifos.json"
const U_POR_CASILLA: float = 2.3
const V_CORRER: float = 3.0


func _escenario() -> void:
	Partida.carpeta = CARPETA
	kit_de_pruebas = false
	# 11/12: los avisos de la receta con glifos que son decisión de Pablo, no fallos del generador: el lote declara `runas: fuego,flecha` y `dos_riegos` pide agua; y tras el haz
	# solo hay 2 salas principales que lo pidan (la regla de Zelda pide 3), y la sala del rostro da la guardia sin que ninguna sala principal la enseñe (la receta de 02 es de antes). Ver docs/INVESTIGACION_GENERACION_COHERENTE_2026-12-11.md.
	avisos_permitidos = ["la cámara tendrá que acercarse al máximo", "pide agua, que aquí aún no se tiene", "tras darte haz solo hay 2 salas", "tras darte guardia", "el primer examen de guardia"]
	Flags.nuevo()
	Estado.nuevo()
	var rapido: bool = OS.get_cmdline_user_args().has("rapido")
	var nombre: String = NIVEL_REC
	for a in OS.get_cmdline_user_args():
		if String(a).begins_with("nivel="):
			nombre = String(a).substr(6)
	# 16/12: el prototipo de Terra Fina (lote `cueva_terrafina_v3`) se prueba con `-- nivel=CuevaTerrafinaPrototipo01 lote=cueva_terrafina_v3`.
	var lote_ruta: String = LOTE_REC
	for a in OS.get_cmdline_user_args():
		if String(a).begins_with("lote="):
			lote_ruta = "res://herramientas/generador_mapas/lotes/%s.json" % String(a).substr(5)
	var lote: Variant = JSON.parse_string(FileAccess.get_file_as_string(lote_ruta))
	if lote is Dictionary:
		for nv in (lote as Dictionary).get("niveles", []):
			if String((nv as Dictionary).get("nombre", "")) == nombre and String(nv.get("receta_de", "")) not in ["", "cueva_terrafina_recorrido"]:
				_receta_ruta = "res://herramientas/generador_mapas/recetas/%s.json" % String(nv["receta_de"])
	_ok("0 %s: existen el mapa y la escena" % nombre, FileAccess.file_exists(Exportador.ruta_mapa(nombre)) and FileAccess.file_exists(Exportador.ruta_escena(nombre)))
	_determinismo(nombre)
	_comprobar_receta(nombre)
	await _cargar_nivel(nombre)
	await _comprobar_estatico()
	_comprobar_aspecto(nombre)
	_comprobar_obra(nombre)
	await _comparar_colision(nombre)
	await _apagar_trampas()
	await _recorrer(not rapido)
	_tiempo_de_ruta()
	await _descargar()
	_borrar_carpeta()


## 11/12: el camino principal es lo que dice la receta (`"camino": "principal"`, en el orden de sus nodos), no una lista fija.
func _camino() -> Array:
	var res: Array = []
	var rec: Variant = JSON.parse_string(FileAccess.get_file_as_string(_receta_ruta))
	if rec is Dictionary:
		for nd in (rec as Dictionary).get("nodos", []):
			if String((nd as Dictionary).get("camino", "")) == "principal":
				res.append(String(nd["id"]))
	return res


func _puerta_entre(m: Dictionary, a: int, b: int) -> bool:
	for p in m["puertas"]:
		var s: Array = p["salas"]
		if s.has(a) and s.has(b):
			return true
	return false


## ¿Se llega de la sala a a la b pasando solo por pasillos (salas con `pasillo`)?
func _unidas(m: Dictionary, a: int, b: int) -> bool:
	if _puerta_entre(m, a, b):
		return true
	var vistas: Dictionary = {a: true}
	var cola: Array = [a]
	var k: int = 0
	while k < cola.size():
		var s: int = cola[k]
		k += 1
		for p in m["puertas"]:
			var ss: Array = p["salas"]
			if not ss.has(s):
				continue
			var o: int = int(ss[1]) if int(ss[0]) == s else int(ss[0])
			if o == b:
				return true
			if vistas.has(o) or not bool((m["salas"] as Array)[o].get("pasillo", false)):
				continue
			vistas[o] = true
			cola.append(o)
	return false


func _comprobar_receta(nombre: String) -> void:
	var texto: String = FileAccess.get_file_as_string(Exportador.ruta_mapa(nombre))
	var m: Dictionary = Exportador.generar_desde_texto(texto)
	var por_nodo: Dictionary = {}
	for s in m["salas"]:
		if s.has("nodo"):
			por_nodo[String(s["nodo"])] = s
	var rec: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(_receta_ruta))
	var nodos: Array = rec["nodos"]
	_ok("7 %s: hay una sala por cada nodo de la receta (%d)" % [nombre, nodos.size()], por_nodo.size() == nodos.size(), "%d salas con nodo" % por_nodo.size())
	var sin_unir: PackedStringArray = PackedStringArray()
	for u in rec["uniones"]:
		var sa: Dictionary = por_nodo.get(String(u["de"]), {})
		var sb: Dictionary = por_nodo.get(String(u["a"]), {})
		if sa.is_empty() or sb.is_empty() or not _unidas(m, int(sa["id"]), int(sb["id"])):
			sin_unir.append("%s-%s" % [u["de"], u["a"]])
	_ok("7 %s: cada unión de la receta es una puerta (directa o por un pasillo)" % nombre, sin_unir.is_empty(), ", ".join(sin_unir))
	var camino: Array = _camino()
	_ok("7 %s: la receta marca un camino principal (`camino: principal`: %d nodos)" % [nombre, camino.size()], camino.size() >= 10)
	var orden_ok: bool = true
	var salas_ruta: int = 0
	for i in range(camino.size() - 1):
		var a: Dictionary = por_nodo.get(String(camino[i]), {})
		var b: Dictionary = por_nodo.get(String(camino[i + 1]), {})
		if a.is_empty() or b.is_empty() or not _unidas(m, int(a["id"]), int(b["id"])):
			orden_ok = false
	for c in camino:
		if not String(c).begins_with("pas"):
			salas_ruta += 1
	_ok("7 %s: el camino principal sigue el orden de la receta (%s)" % [nombre, " → ".join(PackedStringArray(camino))], orden_ok)
	_ok("7 %s: la ruta principal tiene entre 10 y 14 salas (%d, sin los pasillos)" % [nombre, salas_ruta], salas_ruta >= 10 and salas_ruta <= 14)
	# 8 · lugares: una vez y atrezo una vez
	_ok("8 %s: los dos lugares únicos están una vez" % nombre, (m["lugares"] as Array).size() == 2, str((m["lugares"] as Array).size()))
	var lineas: PackedStringArray = texto.split("\n")
	var n_cara: int = 0
	var n_haz: int = 0
	var n_tintero: int = 0
	for l in lineas:
		# 11/12: por el TIPO de la pieza (el prefijo `cats<N>_` cambia con el orden en que se estampan los lugares)
		var tk: PackedStringArray = l.split(" ", false)
		if not l.begins_with("; pieza ") or tk.size() < 4:
			continue
		if tk[3] == "rostro":
			n_cara += 1
		elif tk[3] == "vena":
			n_haz += 1
		elif tk[3] == "tintero" and l.contains("glifo=haz"):
			n_tintero += 1
	_ok("8 %s: la sala del rostro, la vena y el tintero (glifo haz) una sola vez" % nombre, n_cara == 1 and n_haz == 1 and n_tintero == 1, "rostro %d, vena %d, tintero %d" % [n_cara, n_haz, n_tintero])
	# el atrezo del lugar sale de su propia plantilla (pide_escena atrezo_en_cueva): con el aspecto piloto NO se pide a la escena (no se duplica)
	var escena: String = FileAccess.get_file_as_string(Exportador.ruta_escena(nombre))
	_ok("8 %s: la escena no pide `atrezo_en_cueva` (el vestido del lugar ya va una vez en el mapa)" % nombre, not escena.contains("atrezo_en_cueva"))
	# el vestido generado no cae dentro del recuadro de un lugar
	var dentro: PackedStringArray = PackedStringArray()
	for lp in m["lugares"]:
		var marco: Rect2i = lp["marco"] if lp.has("marco") else Rect2i()
		var en_vestido: bool = false
		for l in lineas:
			if l.begins_with("; --- vestido de cueva"):
				en_vestido = true          # lo que va tras esta cabecera es el vestido generado (el atrezo del lugar va antes, con sus piezas)
				continue
			if not en_vestido or not (l.begins_with("; atrezo ") or l.begins_with("; antorcha ")):
				continue
			var t: PackedStringArray = l.split(" ", false)
			if t.size() >= 4 and marco.has_point(Vector2i(t[2].to_int(), t[3].to_int())):
				dentro.append(l.left(60))
	_ok("8 %s: ningún atrezo del vestido generado cae dentro de un lugar" % nombre, dentro.is_empty(), "; ".join(dentro))
	# 9 · jefe y salida
	var j: Dictionary = por_nodo.get("jefe", {})
	var r: Rect2i = j["rect"] if not j.is_empty() else Rect2i()
	_ok("9 %s: la arena del jefe mide ≥ 10 × 10 (%d × %d)" % [nombre, r.size.x, r.size.y], r.size.x >= 10 and r.size.y >= 10)
	var elementales: int = 0
	for y in range(r.position.y, r.end.y):
		for x in range(r.position.x, r.end.x):
			elementales += 1 if String((m["filas"] as PackedStringArray)[y][x]) == "G" else 0
	_ok("9 %s: el elemental del bosque (G) está en la arena del jefe" % nombre, elementales == 1, "%d G" % elementales)
	_ok("9 %s: el jefe es la sala justo antes de la salida" % nombre, _unidas(m, int(j["id"]), int(por_nodo["salida"]["id"])))
	var hacia_bosque: bool = false
	for o in m["objetos"]:
		if String(o["tipo"]) == "salida" and String(o.get("destino", "")).begins_with("Bosque_01"):
			hacia_bosque = true
	hacia_bosque = hacia_bosque or texto.contains("a=Bosque_01:inicio")
	_ok("9 %s: la salida va a Bosque_01:inicio" % nombre, hacia_bosque)
	_ok("9 %s: el nombre del jefe es «Elemental del bosque» (no Gigantón)" % nombre, not texto.contains("Gigant"))


func _comprobar_obra(nombre: String) -> void:
	var texto: String = FileAccess.get_file_as_string(Exportador.ruta_mapa(nombre))
	var obra: PackedStringArray = PackedStringArray()
	var no_obra: PackedStringArray = PackedStringArray()
	for l in texto.split("\n"):
		if not l.begins_with("; zona ") or not l.contains(" nombre="):
			continue
		var nom: String = l.substr(l.find(" nombre=") + 8).split(" ")[0]
		if l.contains(" tema=obra"):
			obra.append(nom)
		else:
			no_obra.append(nom)
	# 11/12: los nombres de zona salen de la receta (nodos principales con puzle o lugar → obra; ramales, boca, jefe y salida → no) y de las plantillas puestas en cada sala
	var m: Dictionary = Exportador.generar_desde_texto(texto)
	var rec: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(_receta_ruta))
	var sala_de: Dictionary = {}
	for sa in m["salas"]:
		if sa.has("nodo"):
			sala_de[String(sa["nodo"])] = int(sa["id"])
	var deben: Array = []
	var no_deben: Array = []
	for nd in rec["nodos"]:
		var sid: int = int(sala_de.get(String(nd["id"]), -1))
		var pl: String = String((m["puzles"] as Dictionary).get(sid, ""))
		var principal: bool = String(nd.get("camino", "")) == "principal"
		if ["puzle", "lugar"].has(String(nd["tipo"])) and pl != "":
			(deben if principal else no_deben).append("pz_" + pl)
		elif ["inicio", "jefe", "salida"].has(String(nd["tipo"])):
			no_deben.append("claro_%d" % sid)
	var faltan: PackedStringArray = PackedStringArray()
	for d in deben:
		if not obra.has(d):
			faltan.append(d)
	_ok("11 %s: las salas del camino principal con puzle o lugar llevan el tema obra (%d)" % [nombre, obra.size()], faltan.is_empty(), "sin obra: " + ", ".join(faltan))
	var colado: PackedStringArray = PackedStringArray()
	for n in no_deben:
		if obra.has(n):
			colado.append(n)
	_ok("11 %s: ni los ramales ni la boca, el jefe y la salida llevan obra" % nombre, colado.is_empty(), ", ".join(colado))
	var n_pil: int = texto.count("; atrezo ss_pillar_") + texto.count("; atrezo ss_rubble_") + texto.count("; atrezo lost_calca_symbol")
	_ok("11 %s: el vestido de obra pone columnas rotas, escombro y símbolos de calcado (%d piezas)" % [nombre, n_pil], n_pil >= 10)
	var av: Array = maqueta.get("_avisos") if maqueta != null and maqueta.get("_avisos") != null else []
	var sin_pieza: PackedStringArray = PackedStringArray()
	for a in av:
		if String(a).contains("no está la pieza") or String(a).contains("sin pieza"):
			sin_pieza.append(String(a).left(80))
	_ok("11 %s: ninguna pieza de la paleta de obra falta en la biblioteca" % nombre, sin_pieza.is_empty(), "; ".join(sin_pieza.slice(0, 5)))


## Cuenta las casillas del camino real entre los centros de las salas de la ruta (BFS contando lo que abren los puzles) y da el tiempo corriendo.
func _tiempo_de_ruta() -> void:
	var por_nodo: Dictionary = {}
	for s in _m["salas"]:
		if s.has("nodo"):
			por_nodo[String(s["nodo"])] = s
	var aqui: Vector2i = _suelo_de(por_nodo["boca"]["rect"])          # (la jugadora ya no está en la entrada si el recorrido a pie acabó antes)
	var previo: Dictionary = _bfs(aqui, true)
	var total: int = 0
	for c in _camino():
		if not por_nodo.has(c):
			continue
		var meta: Vector2i = _suelo_de(por_nodo[c]["rect"])
		if meta.x < 0:
			continue
		var pv: Dictionary = _bfs(aqui, true)
		if not pv.has(meta):
			continue
		total += _ruta(pv, aqui, meta).size() - 1
		aqui = meta
	var seg: float = float(total) * U_POR_CASILLA / V_CORRER
	print("      %s: ruta principal %d casillas por el camino real = %.0f s corriendo en línea (sin combates ni puzles); %d casillas alcanzables" % [_nivel_actual, total, seg, previo.size()])
	_ok("12 %s: la ruta principal se anda de la boca a la salida (%d casillas, %.0f s)" % [_nivel_actual, total, seg], total > 50)
