extends SceneTree
## 28/11/2026 · PRUEBA DE LA OPCIÓN `muros_interiores: "finos"` del generador de mapas (algoritmo «pagina»; idea de Pablo: «muros gruesos para el límite del mapa y finos para el entrenivel»).
##   godot --headless --fixed-fps 30 --path . --script res://herramientas/prueba_muros_finos.gd
## Sin ventana y sin escribir nada. Por cada semilla, con y sin puzles del catálogo:
##   1. todas las salas están unidas por puertas (un solo grupo) y de cada una se llega ANDANDO desde el inicio (suelo alcanzable en el plano);
##   2. borde de roca de al menos 2 casillas;
##   3. ningún tabique interior de más de 1 casilla: no hay un bloque de 2 × 2 «#» fuera de las salas y del borde (las paredes gordas de las plantillas están DENTRO del rectángulo de su sala);
##   4. ninguna puerta ciega (las dos casillas de sus lados son suelo);
##   5. ninguna puerta en línea de tiro (≤ 7 casillas, sin pared en medio) con una pieza que reacciona a hechizos, salvo que el generador lo avisara;
##   6. `Generador.tamano_para` da un tamaño en el que caben las salas pedidas;
##   7. con la opción apagada (o `""`) el mapa es idéntico al de siempre, y `muros_irregulares: 0` reproduce la partición recta de la primera prueba (cruces en + ≤ los de 100).
## Imprime una línea OK/FALLO por comprobación y «FALLOS: n».

const Generador = preload("res://herramientas/generador_mapas/generador_mazmorra.gd")
const Catalogo = preload("res://herramientas/generador_mapas/catalogo_puzles.gd")
const SEMILLAS: int = 12
const DISPARABLES: Array = ["brasero", "barril", "seto", "cristal", "receptor", "geoda", "prisma", "mural", "muro", "trampa_dragon", "trampa_flechas"]

var _fallos: int = 0
var _n: int = 0


func _initialize() -> void:
	Catalogo.recargar()
	var base: Dictionary = {"algoritmo": "pagina", "nombre": "PruebaMurosFinos", "kit": "pruebas", "estilo": "cueva", "luz": "cueva", "paredes": "kit", "n_salas": 8, "lado_min": 7, "lado_max": 11,
		"simetria": false, "pasillos": 20, "bucles": 20, "enemigos": 0.0, "arqueros": 0, "jarrones": 0.0, "braseros": 0.0, "charcas": 0, "tesoro": false, "llave": false,
		"salas_cerradas": 0, "barreras": 0, "campamentos": 0, "sala_jefe": "no", "muros_interiores": "finos", "ancho": 46, "alto": 36}
	if OS.get_cmdline_user_args().has("sin_regla"):
		base["puertas_sin_tiro"] = false          # prueba de la prueba: apagada la regla de las puertas, la comprobación 5 DEBE fallar
	var mal: Dictionary = {}
	var con_puzles: int = 0
	var puertas_total: int = 0
	var avisadas: int = 0
	for puzles in [0, 4]:
		for s in range(1, SEMILLAS + 1):
			var par: Dictionary = base.duplicate()
			par["semilla"] = s
			par["puzles"] = puzles
			if puzles > 0:
				par["solo_aceptados"] = true
			var m: Dictionary = Generador.new().generar(par)
			var etiqueta: String = "semilla %d, %d puzles" % [s, puzles]
			if puzles > 0:
				con_puzles += (m["puzles"] as Dictionary).size()
			if not (m["errores"] as Array).is_empty():
				_ok("%s: sin errores del generador" % etiqueta, false, str(m["errores"]))
				continue
			var r: Array = _revisar(m)
			puertas_total += (m["puertas"] as Array).size()
			avisadas += int(r[5])
			for i in range(5):
				if String(r[i]) != "":
					if not mal.has(i):
						mal[i] = []
					(mal[i] as Array).append("%s: %s" % [etiqueta, r[i]])
	var nombres: Array = ["salas unidas por puertas y alcanzables andando", "borde de roca de al menos 2 casillas", "ningún tabique interior de más de 1 casilla (fuera de plantillas)",
		"ninguna puerta ciega", "ninguna puerta en línea de tiro (o avisada por el generador)"]
	for i in range(5):
		_ok("%d · %s (%d mapas, %d puertas, %d plantillas puestas, %d puertas avisadas)" % [i + 1, nombres[i], SEMILLAS * 2, puertas_total, con_puzles, avisadas], not mal.has(i), "; ".join((mal.get(i, []) as Array).slice(0, 3)))
	# 6 · tamaño automático: caben las salas pedidas
	var planos: Array = [Vector2i(5, 3), Vector2i(11, 7), Vector2i(7, 2), Vector2i(7, 6), Vector2i(9, 8), Vector2i(11, 8)]
	var t: Vector2i = Generador.tamano_para(8, planos, 7)
	var caben: int = 0
	for s in range(1, SEMILLAS + 1):
		var par6: Dictionary = base.duplicate()
		par6["ancho"] = t.x
		par6["alto"] = t.y
		par6["semilla"] = s
		var m6: Dictionary = Generador.new().generar(par6)
		if (m6["salas"] as Array).size() >= 8:
			caben += 1
	_ok("6 · tamano_para(8 salas, 6 planos) = %d x %d: caben las 8 salas en %d de %d semillas" % [t.x, t.y, caben, SEMILLAS], caben >= SEMILLAS * 3 / 4)
	# 7 · apagada = como siempre; muros_irregulares 0 = partición recta
	var igual: bool = true
	for s in range(1, 6):
		var a: Dictionary = base.duplicate()
		a.erase("muros_interiores")
		a["semilla"] = s
		var b: Dictionary = a.duplicate()
		b["muros_interiores"] = ""
		var ma: Dictionary = Generador.new().generar(a)
		var mb: Dictionary = Generador.new().generar(b)
		igual = igual and str(ma["filas"]) == str(mb["filas"]) and str(ma["objetos"]) == str(mb["objetos"])
	_ok("7a · con la opción apagada (ausente o \"\") el mapa es el mismo", igual)
	var cruces: Dictionary = {0: 0, 100: 0}
	for irr in [0, 100]:
		for s in range(1, 31):
			var par7: Dictionary = base.duplicate()
			par7["muros_irregulares"] = irr
			par7["semilla"] = s
			par7["ancho"] = t.x
			par7["alto"] = t.y
			cruces[irr] = int(cruces[irr]) + _cruces(Generador.new().generar(par7))
	_ok("7b · cruces en + de 30 mapas: %d con muros_irregulares 0 y %d con 100 (los escalonados no tienen más)" % [cruces[0], cruces[100]], int(cruces[100]) <= int(cruces[0]))
	print("FALLOS: %d" % _fallos)
	quit(1 if _fallos > 0 else 0)


func _ok(nombre: String, bien: bool, info: String = "") -> void:
	_n += 1
	if bien:
		print("OK    %s" % nombre)
	else:
		_fallos += 1
		print("FALLO %s  %s" % [nombre, info])


## [1 unidas, 2 borde, 3 tabique, 4 puerta ciega, 5 línea de tiro: texto del problema o "", 6: nº de puertas avisadas por el generador]
func _revisar(m: Dictionary) -> Array:
	var filas: PackedStringArray = m["filas"]
	var w: int = int(m["ancho"])
	var h: int = int(m["alto"])
	var salas: Array = m["salas"]
	var rects: Array = []
	for s in salas:
		rects.append(s["rect"])
	var res: Array = ["", "", "", "", "", 0]
	# 1 · unidas por puertas y alcanzables andando
	var padre: Dictionary = {}
	for s in salas:
		padre[int(s["id"])] = int(s["id"])
	for pu in m["puertas"]:
		var ss: Array = pu["salas"]
		if ss.size() == 2:
			var a: int = int(ss[0])
			var b: int = int(ss[1])
			while padre[a] != a:
				a = padre[a]
			while padre[b] != b:
				b = padre[b]
			padre[a] = b
	var raices: Dictionary = {}
	for s in salas:
		var a2: int = int(s["id"])
		while padre[a2] != a2:
			a2 = padre[a2]
		raices[a2] = true
	if raices.size() > 1:
		res[0] = "%d grupos de salas sin unir por puertas" % raices.size()
	var ini: Vector2i = m["inicio"]
	var vistas: Dictionary = {ini: true}
	var cola: Array = [ini]
	var q: int = 0
	while q < cola.size():
		var c: Vector2i = cola[q]
		q += 1
		for d in Generador.DIRS:
			var n: Vector2i = c + d
			if n.x >= 0 and n.y >= 0 and n.x < w and n.y < h and not vistas.has(n) and not "# TzB".contains(filas[n.y][n.x]):
				vistas[n] = true
				cola.append(n)
	for s in salas:
		var alcanza: bool = false
		for c in vistas:
			if (s["rect"] as Rect2i).has_point(c):
				alcanza = true
				break
		if not alcanza and String(res[0]) == "":
			res[0] = "no se llega andando a la sala %s" % str(s["rect"])
	# 2 · borde
	for y in range(h):
		for x in range(w):
			if (x < 2 or y < 2 or x >= w - 2 or y >= h - 2) and filas[y][x] != "#" and String(res[1]) == "":
				res[1] = "casilla %s del borde no es pared" % str(Vector2i(x, y))
	# 3 · tabiques de más de 1 casilla
	for y in range(3, h - 4):
		for x in range(3, w - 4):
			if String(res[2]) != "":
				break
			var cuatro: bool = true
			for d in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1)]:
				var c: Vector2i = Vector2i(x, y) + d
				if filas[c.y][c.x] != "#":
					cuatro = false
				for r in rects:
					if (r as Rect2i).has_point(c):
						cuatro = false
			if cuatro:
				res[2] = "bloque de pared de 2x2 fuera de las salas en %s" % str(Vector2i(x, y))
	# 4 y 5 · puertas
	var dis: Dictionary = {}
	for l in m["lineas"]:
		var t: PackedStringArray = String(l).substr(1).strip_edges().split(" ", false)
		if t.size() >= 5 and t[0] == "pieza" and t[3].is_valid_int() and t[4].is_valid_int():
			if DISPARABLES.has(t[2]) or (t[2] == "pulsador" and String(l).contains("modo=magia")):
				dis[Vector2i(t[3].to_int(), t[4].to_int())] = true
	for y in range(h):
		for x in range(w):
			if filas[y][x] == "T" or filas[y][x] == "z":
				dis[Vector2i(x, y)] = true
	for pu in m["puertas"]:
		var c: Vector2i = pu["c"]
		var vertical: bool = filas[c.y][c.x - 1] == "#" and filas[c.y][c.x + 1] == "#"
		var d: Vector2i = Vector2i(0, 1) if vertical else Vector2i(1, 0)
		var a: String = filas[(c - d).y][(c - d).x]
		var b: String = filas[(c + d).y][(c + d).x]
		if (a == "#" or b == "#") and String(res[3]) == "":
			res[3] = "puerta ciega en %s" % str(c)
		var vistos: int = 0
		for sg in [-1, 1]:
			for k in range(1, 8):
				var e: Vector2i = c + d * sg * k
				if e.x < 0 or e.y < 0 or e.x >= w or e.y >= h:
					break
				if dis.has(e):
					vistos += 1
				if filas[e.y][e.x] == "#":
					break
		if vistos > 0:
			var avisada: bool = false
			for av in m["avisos"]:
				if String(av).contains("línea de tiro") and String(av).contains("%d,%d" % [c.x, c.y]):
					avisada = true
			if avisada:
				res[5] = int(res[5]) + 1
			elif String(res[4]) == "":
				res[4] = "puerta %s en línea de tiro con %d pieza(s) y sin aviso" % [str(c), vistos]
	return res


## Casillas de la red de tabiques (fuera de las salas y del borde de 3) con las cuatro vecinas también de la red: una cruz en +.
func _cruces(m: Dictionary) -> int:
	var w: int = int(m["ancho"])
	var h: int = int(m["alto"])
	var red: Dictionary = {}
	for y in range(3, h - 3):
		for x in range(3, w - 3):
			var dentro: bool = false
			for s in m["salas"]:
				if (s["rect"] as Rect2i).has_point(Vector2i(x, y)):
					dentro = true
					break
			if not dentro:
				red[Vector2i(x, y)] = true
	var n: int = 0
	for c in red:
		if red.has(c + Vector2i(1, 0)) and red.has(c + Vector2i(-1, 0)) and red.has(c + Vector2i(0, 1)) and red.has(c + Vector2i(0, -1)):
			n += 1
	return n
