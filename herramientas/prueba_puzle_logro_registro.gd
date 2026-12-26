extends SceneTree

## 22/12/2026 (playtest, regla 3): `Puzle3D._logro` apunta el evento `puzle_logro` en el diario (nivel, sala, pieza, señal y qué pisa
## las placas de esa sala), antes del filtro de repetidos y respetando `silencio_logros`. Lo lee metricas_partida.py. Uso: turno.py … -- --fixed-fps 30 --script res://herramientas/prueba_puzle_logro_registro.gd

class MundoFalso extends Node3D:
	var nivel: String = "PruebaNivel"
	var _props: Node3D = null

var _fallos: int = 0


func _ok(cond: bool, msg: String) -> void:
	if not cond:
		_fallos += 1
		print("FALLO: ", msg)
	else:
		print("ok: ", msg)


func _eventos(ruta: String) -> Array:
	var out: Array = []
	var f: FileAccess = FileAccess.open(ruta, FileAccess.READ)
	if f == null:
		return out
	while not f.eof_reached():
		var l: String = f.get_line()
		if l.is_empty():
			continue
		var d: Variant = JSON.parse_string(l)
		if d is Dictionary and String((d as Dictionary).get("evento", "")) == "puzle_logro":
			out.append(d)
	return out


func _initialize() -> void:
	await process_frame                      # hasta el primer fotograma la raíz no está en el árbol y las piezas no tienen posición global
	Terreno3D.datos_propios = true           # suelo llano de 30 × 30, sin maqueta
	Terreno3D.mapa = []
	for _y in 30:
		Terreno3D.mapa.append(".".repeat(30))
	PlayLog.event("prueba_puzle_logro")        # abre el diario
	var ruta: String = PlayLog._file.get_path() if PlayLog._file != null else ""
	_ok(ruta != "", "el diario está abierto")
	var pieza := Node3D.new()
	pieza.name = "cat9_puerta"
	root.add_child(pieza)
	Puzle3D.silencio_logros = false
	Puzle3D._logro_en.clear()
	Puzle3D._logro("puzle_resuelto", pieza)
	Puzle3D._logro("puzle_resuelto", pieza)      # mismo fotograma: el aviso lo filtra, el diario NO
	var ev: Array = _eventos(ruta)
	_ok(ev.size() == 2, "dos llamadas = dos eventos puzle_logro (hay %d)" % ev.size())
	if ev.size() == 2:
		var a: Dictionary = ev[0]
		_ok(String(a.get("senal", "")) == "puzle_resuelto", "lleva la señal")
		_ok(String(a.get("pieza", "")) == "cat9_puerta", "lleva la pieza")
		_ok(a.has("nivel") and a.has("t"), "lleva nivel y tiempo")
		_ok(not bool(a.get("repetido", true)), "la primera no es repetida")
		_ok(bool((ev[1] as Dictionary).get("repetido", false)), "la segunda va marcada como repetida")
	Puzle3D.silencio_logros = true
	Puzle3D._logro("puzle_resuelto", pieza)
	_ok(_eventos(ruta).size() == 2, "con silencio_logros no se apunta nada")
	Puzle3D.silencio_logros = false
	Puzle3D._logro("sala_limpia", null)      # sin nodo
	_ok(_eventos(ruta).size() == 3, "sin nodo también se apunta")
	_sala_y_peso(ruta, pieza)
	pieza.free()
	# Limpieza: cerrar y borrar el diario de la prueba para no ensuciar playtest_logs.
	PlayLog._file = null
	if ruta != "":
		DirAccess.remove_absolute(ruta)
	print("FALLOS: ", _fallos)
	quit(1 if _fallos > 0 else 0)


## La sala es la zona donde está la PIEZA (no donde está la jugadora), y se apunta qué pisa cada placa pisada de esa sala.
func _sala_y_peso(ruta: String, pieza: Node3D) -> void:
	var mundo := MundoFalso.new()
	var zonas := Zonas3D.new()
	zonas.name = "Zonas3D"
	zonas.agregar(Rect2i(0, 0, 10, 10), "bosque", {"nombre": "pz_rocas_dos_placas"})
	zonas.agregar(Rect2i(20, 0, 10, 10), "bosque", {"nombre": "pz_otra"})
	mundo.add_child(zonas)
	mundo._props = Node3D.new()
	root.add_child(mundo._props)
	var medidor := PlayLog3D.new()
	medidor.mundo = mundo
	PlayLog3D.instancia = medidor
	pieza.position = Terreno3D.centro_de(Vector2i(4, 4), 0.0)
	var sueltos: Array = [mundo, medidor, mundo._props]
	for celda in [Vector2i(6, 4), Vector2i(8, 4), Vector2i(22, 4)]:      # pisada en la sala, sin pisar en la sala y pisada en OTRA sala
		var pu := Pulsador3D.new()
		pu.name = "placa_%d" % celda.x
		pu.preparar(celda, "presencia")
		mundo._props.add_child(pu)
		pu.activo = celda.x != 8
		var roca := Node3D.new()
		roca.name = "roca_%d" % celda.x
		roca.add_to_group("peso")
		roca.position = Terreno3D.centro_de(celda, 0.0)
		root.add_child(roca)
		sueltos.append(roca)
	Puzle3D._logro("puerta_abierta", pieza)
	var ev: Dictionary = _eventos(ruta).back()
	_ok(String(ev.get("nivel", "")) == "PruebaNivel", "lleva el nivel")
	_ok(String(ev.get("sala", "")) == "pz_rocas_dos_placas", "la sala es la zona de la pieza («%s»)" % ev.get("sala", ""))
	_ok(str(ev.get("pesa", {})) == str({"placa_6": ["roca_6"]}), "dice qué pisa la placa pisada de esa sala, y solo esa (%s)" % ev.get("pesa", {}))
	# El cerrojo avisa con su primera reja, que se llama «puerta_x_y» en todos los niveles: se apunta el cerrojo.
	var cerrojo := Puzle3D.CerrojoPuzle.new()
	cerrojo.name = "cerrojo_7"
	root.add_child(cerrojo)
	sueltos.append(cerrojo)
	var reja := Puzle3D.PuertaPuzle.new()
	reja.name = "puerta_4_4"
	cerrojo.add_child(reja)
	Puzle3D._logro("cofre_aparece", reja)
	_ok(String((_eventos(ruta).back() as Dictionary).get("pieza", "")) == "cerrojo_7", "la reja de un cerrojo se apunta con el nombre del cerrojo")
	PlayLog3D.instancia = null
	for n in sueltos:
		(n as Node).free()
