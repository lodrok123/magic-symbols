extends SceneTree
## 10/12 · Prueba de la LÁMINA de un puzle (`herramientas/generador_mapas/lamina_puzle.gd`) en lo que NO necesita dibujar (sin ventana):
##   godot --headless --path . --script res://herramientas/prueba_lamina_puzle.gd
## A · la ruta de la solución de `tres_brasas`, `el_peso_de_dos`, `eco_gemelo` y `raiz_sedienta` (casillas de entrada, trazos y acciones esperados, a mano de las líneas `; prueba solucion A`).
## B · `; paso <n> <título> | <texto>`: el lector del catálogo los ordena y no da error ni aviso; las plantillas sin `; paso` siguen igual y la lámina deduce los pasos de la solución.
## C · la biblioteca da la ruta de la lámina SOLO si el archivo existe (y la textura sale reducida y se recarga si el archivo cambia).
## D · la casilla de entrada y el lado (`; entrada`).
## Lo que dibuja (plano, columna central y captura del juego) se mira a ojo con `herramientas/lamina_puzle.gd`.

const Lamina = preload("res://herramientas/generador_mapas/lamina_puzle.gd")
const Catalogo = preload("res://herramientas/generador_mapas/catalogo_puzles.gd")
const Biblioteca = preload("res://herramientas/generador_mapas/biblioteca.gd")

var _fallos: int = 0


func _ok(nombre: String, bien: bool, info: String = "") -> void:
	print(("OK    " if bien else "FALLO ") + nombre + ("  " + info if info != "" else ""))
	if not bien:
		_fallos += 1


func _initialize() -> void:
	Catalogo.recargar()
	_rutas()
	_pasos()
	_biblioteca()
	_entradas()
	print("FALLOS: %d" % _fallos)
	quit(1 if _fallos > 0 else 0)


# ---------------------------------------------------------------------------------------------------------------------

## Un trazo como texto corto: «anda 2:4>1:3», «hechizo fuego#2 2:3>4:3», «empuje 2:3>3:3», «abre 1:1>2:1».
func _tz(t: Dictionary) -> String:
	var a: Vector2i = t["a"]
	var b: Vector2i = t["b"]
	var tramo: String = "%d:%d>%d:%d" % [a.x, a.y, b.x, b.y]
	if String(t["t"]) == "hechizo":
		return "hechizo %s#%d %s" % [String(t["elem"]), int(t["n"]), tramo]
	return "%s %s" % [String(t["t"]), tramo]


func _ruta_de(cid: String) -> Dictionary:
	var e: Dictionary = Catalogo.todos().get(cid, {})
	if e.is_empty():
		_ok("la plantilla «%s» está en el catálogo" % cid, false)
		return {}
	return Lamina.ruta(e, Catalogo.ancho_de_prueba(e), int(e["alto"]))


func _comparar(cid: String, esperados: Array, inicio: Vector2i, acciones: Array) -> void:
	var r: Dictionary = _ruta_de(cid)
	if r.is_empty():
		return
	var vistos: PackedStringArray = PackedStringArray()
	for t in r["trazos"]:
		vistos.append(_tz(t))
	_ok("%s: trazos de la ruta" % cid, Array(vistos) == esperados, "\n      vistos:    %s\n      esperados: %s" % [str(vistos), str(esperados)] if Array(vistos) != esperados else "")
	_ok("%s: casilla de entrada %s" % [cid, str(inicio)], r["inicio"] == inicio, str(r["inicio"]))
	var ks: PackedStringArray = PackedStringArray()
	for a in r["acciones"]:
		ks.append(String(a["k"]))
	_ok("%s: acciones %s" % [cid, str(acciones)], Array(ks) == acciones, str(ks))


func _rutas() -> void:
	_comparar("tres_brasas",
		["hechizo agua#0 2:4>2:2", "anda 2:4>2:3", "hechizo fuego#1 2:3>4:3", "anda 2:3>0:0", "hechizo fuego#2 0:0>2:0", "anda 0:0>2:3", "hechizo fuego#3 2:3>0:3", "abre 2:3>2:1"],
		Vector2i(2, 4), ["golpe", "golpe", "golpe", "golpe", "abre"])
	_comparar("el_peso_de_dos",
		["anda 2:4>1:3", "empuje 2:3>3:3", "anda 2:3>3:4", "empuje 3:3>3:1", "anda 3:2>1:1", "abre 1:1>2:1"],
		Vector2i(2, 4), ["empuja", "empuja", "cruza", "abre"])
	_comparar("eco_gemelo",
		["hechizo tierra#0 1:3>1:2", "anda 1:3>1:0"],
		Vector2i(1, 3), ["golpe", "cruza"])
	_comparar("raiz_sedienta",
		["anda 2:6>4:4", "hechizo agua#0 4:4>5:4", "anda 4:4>5:1", "abre 5:1>5:0"],
		Vector2i(2, 6), ["golpe", "cruza", "abre"])
	# los glifos de un golpe y el blanco por NOMBRE DE PIEZA se leen (mural de tres_brasas en 2:2, veta de eco_gemelo en 1:2)
	var eco: Dictionary = _ruta_de("eco_gemelo")
	_ok("eco_gemelo: el golpe lleva «flecha+raido»", not eco.is_empty() and String(eco["acciones"][0]["glifos"]) == "flecha+raido")
	var tres: Dictionary = _ruta_de("tres_brasas")
	_ok("tres_brasas: `golpe agua mural` apunta a la casilla de la pieza mural (2:2)", not tres.is_empty() and tres["acciones"][0]["celda"] == Vector2i(2, 2))
	# lo que no se entiende se salta sin romper: una plantilla sin solución, y una con pasos y casillas rotas
	var sin: Dictionary = Catalogo.leer_texto("; catalogo xx\n; titulo X\n...\n...\n", "xx")
	var r0: Dictionary = Lamina.ruta(sin, 3, 2)
	_ok("sin `; prueba solucion`: ruta vacía, no falla", (r0["trazos"] as Array).is_empty() and (r0["acciones"] as Array).is_empty())
	var rota: Dictionary = Catalogo.leer_texto("; catalogo xx\n; prueba solucion A: golpe fuego nada_de_nada | golpe agua x:y | cruza 1:1 a 1:0 | espera algo | max 4 | empuja ?? n | reposo 1\n...\n...\n; pieza c cofre 1 0\n", "xx")
	var r1: Dictionary = Lamina.ruta(rota, 3, 2)
	var mal: PackedStringArray = PackedStringArray()
	for t in r1["trazos"]:
		mal.append(_tz(t))
	_ok("una solución con casillas y piezas mal escritas: solo queda lo que se entiende (el cruce)", Array(mal) == ["anda 1:1>1:0"], str(mal))


func _pasos() -> void:
	var texto: String = "; catalogo xx\n; titulo X\n; paso 2 Segundo paso | Texto dos.\n; paso 1 Primero | Texto uno.\n; paso 3 Solo título\n; paso x Mal numerado | no vale\n...\n...\n"
	var e: Dictionary = Catalogo.leer_texto(texto, "xx")
	_ok("`; paso`: leídos y ordenados por número, [título, texto]", e["pasos"] == [["Primero", "Texto uno."], ["Segundo paso", "Texto dos."], ["Solo título", ""]], str(e["pasos"]))
	var a: Dictionary = Catalogo.analizar_texto(texto)
	var raros: PackedStringArray = PackedStringArray()
	for h in a["hallazgos"]:
		if String(h["texto"]).contains("paso"):
			raros.append(String(h["texto"]))
	_ok("`; paso` no da error ni aviso de directiva desconocida", (a["errores"] as PackedStringArray).is_empty() and raros.is_empty(), str(a["errores"]) + str(raros))
	_ok("`Lamina.pasos` usa los `; paso` cuando los hay (máximo tres)", Lamina.pasos(e, 3, 2) == [["Primero", "Texto uno."], ["Segundo paso", "Texto dos."], ["Solo título", ""]])
	# las plantillas del catálogo no cambian: ninguna de las cuatro lleva `; paso` y todas dan pasos deducidos de su solución
	for cid in ["tres_brasas", "el_peso_de_dos", "eco_gemelo", "raiz_sedienta"]:
		var ec: Dictionary = Catalogo.todos().get(cid, {})
		var ps: Array = Lamina.pasos(ec, Catalogo.ancho_de_prueba(ec), int(ec["alto"])) if not ec.is_empty() else []
		_ok("%s: sin `; paso`, %d pasos deducidos de la solución (1 a 3)" % [cid, ps.size()], not ec.is_empty() and (ec["pasos"] as Array).is_empty() and ps.size() >= 1 and ps.size() <= 3)
	var esperados: Dictionary = {
		"tres_brasas": [["Lanza agua al mural", ""], ["Enciende los braseros", "En este orden: derecha, fondo e izquierda."], ["Abre el cofre", ""]],
		"el_peso_de_dos": [["Empuja la roca", "Una casilla a la derecha y dos casillas hacia el fondo."], ["Pisa la placa de la izquierda", ""], ["Abre el cofre", ""]],
		"eco_gemelo": [["Lanza tierra con Flecha + Pulso a la veta", ""], ["Cruza hasta la reja", ""]],
		"raiz_sedienta": [["Lanza agua con Haz a la raíz", ""], ["Cruza hasta junto al cofre", ""], ["Abre el cofre", ""]]}
	for cid in esperados:
		var ec2: Dictionary = Catalogo.todos().get(cid, {})
		var pt: Array = Lamina.pasos(ec2, Catalogo.ancho_de_prueba(ec2), int(ec2["alto"]))
		_ok("%s: pasos sin coordenadas ni ids" % cid, pt == esperados[cid], str(pt))
	# el recorrido de la jugadora: solo casillas contiguas (nada de diagonales), sin pisar lo que estorba
	for cid in ["tres_brasas", "el_peso_de_dos", "eco_gemelo", "raiz_sedienta"]:
		var r: Dictionary = _ruta_de(cid)
		var bien: bool = not r.is_empty()
		for t in r.get("trazos", []):
			if String(t["t"]) == "anda":
				var pts: Array = t["puntos"]
				for k in range(pts.size() - 1):
					bien = bien and absi(pts[k].x - pts[k + 1].x) + absi(pts[k].y - pts[k + 1].y) == 1
				bien = bien and pts[0] == t["a"] and pts[pts.size() - 1] == t["b"]
		_ok("%s: los tramos de andar son caminos por casillas contiguas" % cid, bien)
	_ok("los números de disparo son por grupo: los 3 braseros 1-2-3 y el mural sin número", _tz(_ruta_de("tres_brasas")["trazos"][0]).begins_with("hechizo agua#0"))
	_ok("nombres de glifos de jugadora", Lamina.nombre_glifos("flecha+raido") == "Flecha + Pulso" and Lamina.nombre_glifos("linea_x") == "Haz")


func _biblioteca() -> void:
	var id: String = "zz_prueba_lamina"
	var ruta: String = Lamina.ruta_lamina(id)
	var global: String = ProjectSettings.globalize_path(ruta)
	if FileAccess.file_exists(ruta):
		DirAccess.remove_absolute(global)
	var b: VBoxContainer = Biblioteca.new()
	var en: Dictionary = {"id": id, "e": {"titulo": "x"}, "clase": "puzle"}
	_ok("sin archivo: la biblioteca no da ruta de lámina", b.call("ruta_lamina", en) == "" and Lamina.lamina_si_existe(id) == "" and b.call("imagen_lamina", en) == null)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(Lamina.DIR))
	var img: Image = Image.create(1800, 720, false, Image.FORMAT_RGBA8)
	img.fill(Color(0.2, 0.4, 0.4))
	img.save_png(global)
	_ok("con archivo: la biblioteca da su ruta", String(b.call("ruta_lamina", en)) == ruta, String(b.call("ruta_lamina", en)))
	var tex: Texture2D = b.call("imagen_lamina", en) as Texture2D
	_ok("la textura sale reducida al ancho de la ficha (%d × 192)" % Biblioteca.ANCHO_LAMINA, tex != null and tex.get_width() == Biblioteca.ANCHO_LAMINA and tex.get_height() == 192, str(tex.get_size()) if tex != null else "null")
	_ok("segunda petición: la misma textura (caché)", b.call("imagen_lamina", en) == tex)
	var en_sin_plantilla: Dictionary = {"id": id, "e": {}, "clase": "enemigo"}
	_ok("una fila sin plantilla (enemigo, objeto…) nunca lleva lámina aunque el id coincida", b.call("ruta_lamina", en_sin_plantilla) == "")
	DirAccess.remove_absolute(global)
	_ok("al borrar el archivo, otra vez sin ruta ni imagen", b.call("ruta_lamina", en) == "" and b.call("imagen_lamina", en) == null)
	b.free()
	if FileAccess.file_exists(ruta + ".import"):
		DirAccess.remove_absolute(global + ".import")


func _entradas() -> void:
	var def: Dictionary = Catalogo.leer_texto("; catalogo xx\n...\n...\n...\n", "xx")
	_ok("lado de entrada de serie: sur", Lamina.lado_entrada(def) == "s" and Lamina.casilla_entrada(def, 3, 3) == Vector2i(1, 2))
	var n: Dictionary = Catalogo.leer_texto("; catalogo xx\n; entrada n\n.....\n.....\n.....\n", "xx")
	_ok("`; entrada n`: la casilla del medio de la fila de arriba", Lamina.lado_entrada(n) == "n" and Lamina.casilla_entrada(n, 5, 3) == Vector2i(2, 0))
	var o: Dictionary = Catalogo.leer_texto("; catalogo xx\n; entrada o\n.....\n.....\n.....\n", "xx")
	_ok("`; entrada o`: la casilla del medio de la columna de la izquierda", Lamina.casilla_entrada(o, 5, 3) == Vector2i(0, 1))
	var ocupada: Dictionary = Catalogo.leer_texto("; catalogo xx\n...\n...\n; pieza p roca 1 1\n", "xx")
	_ok("una pieza en la fila de entrada: la casilla de entrada sale a la antesala (1, 2)", Lamina.casilla_entrada(ocupada, 3, 2) == Vector2i(1, 2), str(Lamina.casilla_entrada(ocupada, 3, 2)))
