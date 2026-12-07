extends SceneTree
## 7/12/2026 · ¿El agua del surco va DENTRO de las piezas, combine como combine? Pablo: «haz pruebas combinando geometrías para testear que
## el agua se comporta dentro del molde del asset». Monta surcos sueltos (sin mapa) con el MISMO código del juego
## (`ConexionesPuzle3D.Conexion._dibujar_surco` → `AcueductoMeshy.tender_surco`): rectos más cortos y más largos que una pieza, giros a
## los dos lados con brazos cortos y largos, U, S, zigzag, bajadas (un desnivel) antes y después de un giro y 30 caminos al azar; en
## ruinas, bosque y cueva. Los llena y pasa `molde_agua.gd` (rayos contra las mallas de verdad). El embudo y la columna, en sus puzles:
## `prueba_conexiones_combinaciones.gd`.
##   godot --headless --path . --script res://herramientas/prueba_agua_en_molde.gd [-- <bioma> <caso>]

const MoldeAgua = preload("res://herramientas/molde_agua.gd")
const BIOMAS: Array = ["ruinas", "bosque", "cueva"]
const DIRS: Dictionary = {"E": Vector3(1, 0, 0), "W": Vector3(-1, 0, 0), "N": Vector3(0, 0, -1), "S": Vector3(0, 0, 1)}

var _fallos: int = 0
var _casos: int = 0
var _tabla: Dictionary = {}


func _initialize() -> void:
	_main.call_deferred()


## Caminos: [dirección, largo, baja] por tramo (baja > 0: el tramo desciende esos u, como el desnivel de una grieta).
func _casos_fijos() -> Dictionary:
	return {
		"recto 0,3": [["E", 0.3, 0.0]],
		"recto 0,8": [["E", 0.8, 0.0]],
		"recto 2,3": [["N", 2.3, 0.0]],
		"recto 6": [["E", 6.0, 0.0]],
		"L dcha 2+2": [["E", 2.0, 0.0], ["S", 2.0, 0.0]],
		"L izq 2+2": [["E", 2.0, 0.0], ["N", 2.0, 0.0]],
		"L corta 0,6+0,6": [["N", 0.6, 0.0], ["E", 0.6, 0.0]],
		"L 0,9+3,4": [["W", 0.9, 0.0], ["S", 3.4, 0.0]],
		"U 2-1-2": [["E", 2.0, 0.0], ["S", 1.0, 0.0], ["W", 2.0, 0.0]],
		"U estrecha 2-0,5-2": [["E", 2.0, 0.0], ["S", 0.5, 0.0], ["W", 2.0, 0.0]],
		"S 2-1,2-2": [["E", 2.0, 0.0], ["S", 1.2, 0.0], ["E", 2.0, 0.0]],
		"zigzag 1×6": [["E", 1.0, 0.0], ["N", 1.0, 0.0], ["E", 1.0, 0.0], ["N", 1.0, 0.0], ["E", 1.0, 0.0], ["N", 1.0, 0.0]],
		"bajada en medio": [["E", 2.0, 0.0], ["E", 2.0, 0.94], ["E", 2.0, 0.0]],
		"bajada al principio": [["S", 2.0, 0.94], ["S", 2.0, 0.0]],
		"bajada al final": [["S", 2.0, 0.0], ["S", 2.0, 0.94]],
		"giro y bajada": [["E", 2.0, 0.0], ["S", 2.0, 0.94], ["S", 1.5, 0.0]],
		"bajada y giro": [["E", 2.0, 0.94], ["N", 2.0, 0.0]],
		"bajada suave larga": [["W", 1.0, 0.0], ["W", 4.0, 0.5], ["N", 2.0, 0.0]],
	}


func _casos_azar(n: int) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = 20261207
	var r: Dictionary = {}
	var gira: Dictionary = {"E": ["N", "S"], "W": ["N", "S"], "N": ["E", "W"], "S": ["E", "W"]}
	while r.size() < n:
		var d: String = ["E", "W", "N", "S"][rng.randi_range(0, 3)]
		var tramos: Array = []
		for k in range(rng.randi_range(1, 6)):
			if k > 0:
				d = gira[d][rng.randi_range(0, 1)]
			var largo: float = snappedf(rng.randf_range(0.35, 3.6), 0.05)
			var baja: float = 0.0
			if largo >= 1.5 and rng.randf() < 0.2:
				baja = snappedf(rng.randf_range(0.3, 1.0), 0.02)
			tramos.append([d, largo, baja])
		if _se_cruza(_puntos(tramos)):
			continue                       # el camino del juego va por casillas y nunca se cruza consigo mismo
		r["azar %02d" % (r.size() + 1)] = tramos
	return r


## ¿Dos tramos no seguidos pasan a menos de 0,8 u en planta?
func _se_cruza(pts: Array) -> bool:
	for i in range(pts.size() - 1):
		for j in range(i + 2, pts.size() - 1):
			var a0 := Vector2((pts[i] as Vector3).x, (pts[i] as Vector3).z)
			var a1 := Vector2((pts[i + 1] as Vector3).x, (pts[i + 1] as Vector3).z)
			var b0 := Vector2((pts[j] as Vector3).x, (pts[j] as Vector3).z)
			var b1 := Vector2((pts[j + 1] as Vector3).x, (pts[j + 1] as Vector3).z)
			var cp: PackedVector2Array = Geometry2D.get_closest_points_between_segments(a0, a1, b0, b1)
			if cp[0].distance_to(cp[1]) < 0.8:
				return true
	return false


func _puntos(tramos: Array) -> Array:
	var p := Vector3.ZERO
	var pts: Array = [p]
	for t in tramos:
		p = p + (DIRS[String(t[0])] as Vector3) * float(t[1]) - Vector3(0.0, float(t[2]), 0.0)
		pts.append(p)
	return pts


func _main() -> void:
	var filtro: PackedStringArray = OS.get_cmdline_user_args()
	var casos: Dictionary = _casos_fijos()
	casos.merge(_casos_azar(30))
	var molde := MoldeAgua.new(self)
	for bioma in BIOMAS:
		if filtro.size() > 0 and not filtro.has(bioma) and BIOMAS.any(func(b: String) -> bool: return filtro.has(b)):
			continue
		AcueductoMeshy.bioma = bioma
		var malos_bioma: int = 0
		for nombre in casos.keys():
			if filtro.size() > 0 and not filtro.has(nombre) and casos.keys().any(func(c: String) -> bool: return filtro.has(c)):
				continue
			_casos += 1
			var c: ConexionesPuzle3D.Conexion = ConexionesPuzle3D.Conexion.new()
			root.add_child(c)
			c.set_process(false)
			c.contenido = "agua"
			c._meshy = true
			c._normal = Vector3(0, 0, 1)
			c.puntos = _puntos(casos[nombre])
			c._medir()
			c._dibujar_surco()
			for k in range(c._rellenos.size()):             # lleno: cada tramo entero
				var piv: Node3D = c._rellenos[k]["pivote"]
				if piv != null:
					piv.visible = true
					piv.scale = Vector3.ONE
					piv.global_position = c.puntos[k]
			var surco: Node = c.find_child("SurcoMeshy", false, false)
			var piezas: Array = surco.get_children() if surco != null else []
			await molde.preparar(piezas, c._aguas_pieza.map(func(x: Dictionary) -> Node: return x["nodo"]))
			var malos: Array = molde.surco(c)
			var piezas_txt: String = "%d piezas" % piezas.size()
			if malos.is_empty():
				print("ok    %-7s %-22s %s" % [bioma, nombre, piezas_txt])
			else:
				malos_bioma += 1
				_fallos += malos.size()
				print("FALLO %-7s %-22s %s · %s" % [bioma, nombre, piezas_txt, str(casos[nombre])])
				for m in malos:
					print("        " + String(m))
			molde.limpiar()
			c.queue_free()
			await process_frame
		_tabla[bioma] = malos_bioma
	print("")
	print("Medidas (peor caso): ")
	for k in molde.stats.keys():
		print("  %-62s %s" % [k, ("%.4f u" % float(molde.stats[k])) if not String(k).contains("(") and not String(k).contains("agujeritos") else str(int(molde.stats[k]))])
	print("Casos con fallos por bioma: %s" % str(_tabla))
	print("CASOS: %d · FALLOS: %d" % [_casos, _fallos])
	quit(1 if _fallos > 0 else 0)
