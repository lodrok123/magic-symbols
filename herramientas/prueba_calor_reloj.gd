extends SceneTree
## Aísla el reloj de Lanzador3D. Sustituye la emisión gráfica y la búsqueda
## espacial por un receptor fijo. Se usa el cálculo térmico real del lanzador.

## 01/01/2027: desde el 30/12 el chorro sostenido gira hacia el ratón (`Hechizo.HAZ_GIRA`) y `_avanzar_haz_sostenido` lee `dir` y barre entre pasos.
## El banco no tenía `dir` y daba un error de script en cada paso (dosis 0 en todos los casos). Aquí el chorro no gira (el receptor es fijo): el giro y el
## barrido se sustituyen igual que la emisión, y el estado lleva su `origen` y su `dir`.
class Banco extends Lanzador3D:
	func _emitir_paso_haz(_final: bool) -> void:
		pass
	func _girar_haz(_dt: float) -> void:
		pass
	func _emitir_barrido_haz() -> void:
		pass
	func _negar(_i: int, _t: String, _c: Color = Color.WHITE, _b: Color = Color.WHITE, _s: bool = true) -> void:
		pass

class Receptor extends Node3D:
	var dosis := 0.0
	func calentar(cantidad: float, elemento: String) -> void:
		if elemento == "fuego":
			dosis += cantidad

var fallos := 0

func _medir(pasos: Array, esperado: float, tinta: float = 10.0, lineas: int = 1) -> void:
	var emisor := Banco.new()
	var receptor := Receptor.new()
	root.add_child(receptor)
	var h := Hechizo.new()
	h.elemento = "fuego"
	h.glifos = {"linea_x": lineas}
	emisor.tinta = Tinta.new()
	emisor.tinta.actual = tinta
	emisor._haz_sost = {"activo": true, "hechizo": h,
		"receptores_calor": {receptor.get_instance_id(): Terreno3D.celda_de(receptor.global_position)},
		"t": 0.0, "t_paso": 0.0, "coste_s": 1.0, "pedido": 4.0, "pagina": 0, "largo": 4.0,
		"origen": Vector3.ZERO, "dir": Vector3.FORWARD}
	for dt in pasos:
		emisor._avanzar_haz_sostenido(dt)
	var gasto := tinta - emisor.tinta.actual
	var bien := is_equal_approx(receptor.dosis, esperado * lineas) and is_equal_approx(gasto, esperado)
	print("OK " if bien else "FALLO ", pasos.size(), " pasos, líneas=", lineas, " dosis=", receptor.dosis, " gasto=", gasto)
	if not bien:
		fallos += 1
	emisor.free()
	receptor.free()

func _initialize() -> void:
	await process_frame
	for fps in [20, 30, 60, 120, 144]:
		var pasos := []
		pasos.resize(fps * 2)
		pasos.fill(1.0 / float(fps))
		_medir(pasos, 2.0)
	_medir([0.05], 0.05)
	_medir([0.13, 0.41, 0.09, 0.87, 0.5], 2.0)
	_medir([0.11, 0.2, 0.6], 0.39, 0.39)
	_medir([1.2, 1.3, 0.8], 3.0)
	_medir([0.5, 0.25], 0.75, 10.0, 2)
	print("FALLOS: ", fallos)
	quit(1 if fallos else 0)
