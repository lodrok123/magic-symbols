extends SceneTree
## 12/12/2026 (Pablo: «Mételo todo dentro del pueblo. Amplía el pueblo. Dale la geografía irregular que tiene y unas escaleras para acceder a la
## torre como en el concept»). Reescribe mundo/datos_nivel/Nivel_MonteSumicio.tscn UNA vez (la escena sigue editándose a mano en Godot después):
##   · La empalizada pasa del cuadrado de tramos x 3..17 × z 2..16 (radio 17,5 m) al x 1..21 × z 1..21 (radio 24,4 m): casi el doble de pueblo.
##     Las casas, la torre y el obrador no se mueven; lo ganado queda al este, al oeste y al sur (donde antes empezaba la subida).
##   · La cancela baja 5 filas (casilla (11, 21)) y la subida entera se corre 5 filas al sur y 1 al este (filas 21..30). La Fraga, en (9, 29).
##   · Relieve (plantas de 0,5175 m; dos plantas = un nivel): pueblo a 4, lomas a 5 (noroeste, noreste con un peñasco a 6, sureste),
##     hondonada a 3 (suroeste y la entrada). Entre casillas vecinas, como mucho una planta: todo se anda sin saltar.
##   · El CERRO DE LA TORRE: la torre sube un nivel entero (planta 8, +2,07 m) sobre un cerro de granito. Se sube por una ESCALINATA en la
##     columna 10: casillas (10,10) a 5, (10,9) a 6 y (10,8) a 7 hasta el rellano de la fila 7. Los lados del cerro son paredes de 2 m.
##     Los peldaños de piedra y las peñas los pone escenas/monte_sumicio_escalinata.gd al montar.
##   · Escolta: pie de la escalinata y rellano añadidos; la torre y sus dos pasos, 2,07 m más altos.
##   godot --headless --path . --script res://herramientas/ampliar_pueblo_sumicio.gd            (escribe la escena)
##   godot --headless --path . --script res://herramientas/ampliar_pueblo_sumicio.gd -- probar  (solo cuenta, no escribe)

const RUTA := "res://mundo/datos_nivel/Nivel_MonteSumicio.tscn"
const S := 2.3
const P := 0.5175                   ## alto de una planta del GridMap
const HIERBA := 0
const EMPEDRADO := 3
const FILAS := 31                   ## filas 0..30: el pueblo y la subida (los interiores, en las filas 52..58, no se tocan)
const ANCHO := 24                   ## columnas 0..23
const SUBIDA_DESDE := 21            ## la subida nueva empieza en la fila de la cancela
const CORRE := Vector2i(1, 5)       ## cuánto se corre la subida vieja (columna, fila)
const CANCELA := Vector2i(11, 21)
const CUADRADO := Rect2i(1, 1, 21, 21)       ## tramos del cuadrado de la empalizada: x 1..21, z 1..21
const ESCALINATA := {Vector2i(10, 10): 5, Vector2i(10, 9): 6, Vector2i(10, 8): 7}
const SUBIR_TORRE := 2.07           ## m que sube la torre (un nivel)


## Planta de cada casilla del pueblo (filas 0..20). -1 = sin suelo.
static func planta_pueblo(c: Vector2i) -> int:
	if ESCALINATA.has(c):
		return ESCALINATA[c]
	if cerro(c):
		return 8
	if c in [Vector2i(9, 9), Vector2i(11, 9)]:
		return 7                    # los costados de la escalinata (peñas encima)
	if c in [Vector2i(9, 10), Vector2i(11, 10)]:
		return 5
	if c.y <= 2 and c.x >= 17 and c.x <= 19:
		return 6                    # peñasco del noreste
	if c.y <= 4 and (c.x <= 6 or c.x >= 15) or c.y <= 1:
		return 5                    # lomas del norte (y la franja de detrás del cerro, por donde pasa la empalizada)
	if c.y >= 14 and c.y <= 18 and c.x >= 17:
		return 5                    # loma del sureste (el corral grande)
	if c.y >= 12 and c.x <= 4:
		return 3                    # hondonada del suroeste (el corral pequeño)
	if c.y >= 19 and c.x <= 16:
		return 3                    # la entrada, por debajo del pueblo
	return 4


## Empieza en la fila 2: la empalizada pasa por las filas 0-1 y, si cruzaba el borde del cerro, quedaba abierta (prueba_colisiones 3.1).
static func cerro(c: Vector2i) -> bool:
	match c.y:
		2, 3:
			return c.x >= 7 and c.x <= 14
		4:
			return c.x >= 8 and c.x <= 14
		5:
			return c.x >= 8 and c.x <= 13
		6, 7:
			return c.x >= 8 and c.x <= 12
		8:
			return c.x == 9 or c.x == 11
	return false


static func empedrada(c: Vector2i) -> bool:
	if ESCALINATA.has(c):
		return true
	if c.y == 7 and c.x >= 9 and c.x <= 11:
		return true                 # el rellano delante de la puerta
	if c == Vector2i(10, 11):
		return true                 # el pie de la escalinata: era una loseta a media altura (0,26 m más baja) y el primer peldaño quedaba a 0,78
	return c.y >= 15 and c.y <= 20 and c.x >= 10 and c.x <= 12      # la calle nueva hasta la cancela


func _initialize() -> void:
	var probar := OS.get_cmdline_user_args().has("probar")
	var escena := load(RUTA) as PackedScene
	var raiz := escena.instantiate() as Node3D
	if (raiz.get_node("Piezas/Porton") as Node3D).position.z > 45.0:
		print("El nivel ya está ampliado (la cancela está en la fila 21): no se vuelve a aplicar.")
		quit(1)
		return
	var suelo := raiz.get_node("Suelo") as GridMap
	# Lo que había: casilla -> [[planta, objeto], ...]
	var viejo := {}
	for u in suelo.get_used_cells():
		var k := Vector2i(u.x, u.z)
		if not viejo.has(k):
			viejo[k] = []
		(viejo[k] as Array).append([u.y, suelo.get_cell_item(u)])
	var cambiadas := 0
	var nuevo := {}
	for z in range(FILAS):
		for x in range(ANCHO):
			var c := Vector2i(x, z)
			if z < SUBIDA_DESDE:
				var pl := planta_pueblo(c)
				var cols: Array = viejo.get(c, [])
				var arriba := -1
				for e in cols:
					arriba = maxi(arriba, int(e[0]))
				# Se conserva tal cual (con sus losetas a media altura y sus apiladas) lo que ya era pueblo a planta 4 y lo sigue siendo.
				if z <= 14 and arriba == 4 and pl == 4 and not empedrada(c):
					continue
				nuevo[c] = [[pl, EMPEDRADO if empedrada(c) else HIERBA]]
			else:
				var o := c - CORRE
				nuevo[c] = viejo.get(o, []) if (o.y >= 16) else []
	# Escribir: limpiar cada columna tocada y la zona vieja de la subida que se queda vacía.
	for k in viejo:
		var c: Vector2i = k
		if c.y < FILAS and c.x < ANCHO and (nuevo.has(c) or c.y >= 15):
			for e in viejo[c]:
				suelo.set_cell_item(Vector3i(c.x, int(e[0]), c.y), GridMap.INVALID_CELL_ITEM)
	for k in nuevo:
		var c: Vector2i = k
		for e in nuevo[c]:
			suelo.set_cell_item(Vector3i(c.x, int(e[0]), c.y), int(e[1]))
		cambiadas += 1
	print("casillas reescritas: ", cambiadas)
	_empalizada(raiz)
	_piezas(raiz)
	var pend := raiz.get_node_or_null("Pendientes")
	if pend != null and pend.has_method("construir"):
		pend.call("construir")
	if probar:
		print("probar: no se escribe")
		quit()
		return
	var nueva := PackedScene.new()
	var err := nueva.pack(raiz)
	if err == OK:
		err = ResourceSaver.save(nueva, RUTA)
	print("guardado: ", error_string(err))
	quit(0 if err == OK else 1)


func _empalizada(raiz: Node3D) -> void:
	var emp := raiz.get_node("Piezas/Empalizada")
	var molde := emp.get_child(0) as Node3D
	var viejos := emp.get_children()
	var y_de := func(c: Vector2i) -> float:
		return float(planta_pueblo(c)) * P + 2.07 - 2.0 * P      # planta 4 = 3,105
	var n := 0
	for z in range(CUADRADO.position.y, CUADRADO.end.y):
		for x in range(CUADRADO.position.x, CUADRADO.end.x):
			var borde := x == CUADRADO.position.x or x == CUADRADO.end.x - 1 or z == CUADRADO.position.y or z == CUADRADO.end.y - 1
			var c := Vector2i(x, z)
			if not borde or c == CANCELA:
				continue
			var t := molde.duplicate() as Node3D
			t.name = "Tramo_%d_%d" % [x, z]
			t.position = Vector3((x + 0.5) * S, y_de.call(c), (z + 0.5) * S)
			emp.add_child(t)
			t.owner = raiz
			n += 1
	for v in viejos:
		emp.remove_child(v)
		v.free()
	print("tramos de la empalizada: ", n)


func _piezas(raiz: Node3D) -> void:
	var porton := raiz.get_node("Piezas/Porton") as Node3D
	porton.position = Vector3((CANCELA.x + 0.5) * S, 2.07, (CANCELA.y + 0.5) * S)
	var torre := raiz.get_node("Piezas/TorreVerde") as Node3D
	torre.position.y += SUBIR_TORRE
	var ini := raiz.get_node("Marcadores/InicioFraga") as Node3D
	ini.position += Vector3(CORRE.x * S, 0.0, CORRE.y * S)
	for a in raiz.get_node("Piezas/Arboles").get_children():
		(a as Node3D).position += Vector3(CORRE.x * S, 0.0, CORRE.y * S)
		var c := Vector2i(int((a as Node3D).position.x / S), int((a as Node3D).position.z / S))
		a.name = "Arbol_%d_%d" % [c.x, c.y]
	# Escolta: de la cancela por la calle nueva, al pie de la escalinata, al rellano y a la puerta (los dos últimos, los de antes, más altos).
	var esc := raiz.get_node("Marcadores/Escolta")
	var pasos := [
		Vector3(26.45, 2.5875, 47.15),        # dentro de la cancela (fila 20, planta 3)
		Vector3(26.45, 3.105, 37.95),         # calle nueva (fila 16)
		Vector3(24.15, 3.105, 28.75),         # la calle de siempre (fila 12)
		Vector3(24.15, 3.105, 26.45),         # pie de la escalinata (fila 11)
		Vector3(24.15, 5.175, 17.25),         # rellano (fila 7)
		Vector3(24.15, 5.175, 10.35),         # la torre (el guardia se para antes: delante de la puerta)
		Vector3(26.45, 5.175, 12.65),         # donde espera durante la audiencia
	]
	var molde := (esc.get_child(0) as Node3D).duplicate() as Node3D
	for h in esc.get_children():
		esc.remove_child(h)
		h.free()
	for i in pasos.size():
		var p := molde.duplicate() as Node3D
		p.name = "Paso%d" % (i + 1)
		p.position = pasos[i]
		esc.add_child(p)
		p.owner = raiz
	print("pasos de la escolta: ", pasos.size())
