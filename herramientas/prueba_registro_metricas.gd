extends "res://herramientas/base_prueba.gd"
## 30/12/2026 (I-7): lo que el juego apunta para el resumen de la partida: el evento `libro` (también si se viaja o se sale con él abierto, una sola vez), la última zona
## de cada nivel (`fin: true`), el `rotulo` de las zonas sin nombre y, en `nivel_info`, la versión y los cofres ya abiertos. Lo lee herramientas/metricas_partida.py.
##   godot --headless --fixed-fps 30 --path . --script res://herramientas/prueba_registro_metricas.gd

const CARPETA: String = "user://partidas_prueba_metricas/"

class MundoFalso extends Node3D:
	var nivel: String = "Cueva_Terrafina"
	var zona_luz: String = "bosque"
	var tilt_shift: bool = false
	var _jugador: Node3D = null
	var _hf: Dictionary = {}
	var _pisadas: Dictionary = {}

var _ruta: String = ""


func _eventos(tipo: String) -> Array:
	var out: Array = []
	for l in FileAccess.get_file_as_string(_ruta).split("\n", false):
		var d: Variant = JSON.parse_string(l)
		if d is Dictionary and String((d as Dictionary).get("evento", "")) == tipo:
			out.append(d)
	return out


## Como un nivel de verdad: la maqueta, sus zonas y el medidor. Las zonas: una con nombre y dos sin él, con la misma luz y distinto rótulo.
func _nivel() -> Dictionary:
	var mundo := MundoFalso.new()
	root.add_child(mundo)
	var zonas := Zonas3D.new()
	zonas.name = "Zonas3D"
	zonas._m = mundo
	zonas._nivel = "PruebaMetricas"
	zonas.agregar(Rect2i(0, 0, 5, 5), "cueva", {"nombre": "pz_uno", "rotulo": "La_uno"})
	zonas.agregar(Rect2i(10, 0, 5, 5), "cueva", {"rotulo": "Las_cocinas"})
	zonas.agregar(Rect2i(20, 0, 5, 5), "cueva", {"rotulo": "El_calabozo"})
	mundo.add_child(zonas)
	return {"mundo": mundo, "zonas": zonas, "log": PlayLog3D.montar(mundo, null)}


## Quitar el nivel del árbol es lo que hace `Niveles._viaje` (y cambiar de escena al salir al menú o cargar).
func _quitar(n: Dictionary) -> void:
	root.remove_child(n["mundo"])
	(n["mundo"] as Node).free()


func _initialize() -> void:
	await process_frame
	PlayLog.event("prueba_registro_metricas")
	_ruta = PlayLog._file.get_path()
	Estadisticas.reiniciar()
	Flags.i().desde_dic({})

	# 1 · Cofres ya abiertos y versión en `nivel_info`.
	var del_mapa: Array = PlayLog3D.cofres_al_entrar("Cueva_Terrafina").get("cofres", [])
	_ok("1 la cueva tiene cofres en su mapa", del_mapa.size() > 1, str(del_mapa.size()))
	Flags.i().poner(String(del_mapa[0]))
	var n: Dictionary = _nivel()
	var info: Dictionary = _eventos("nivel_info").back()
	_ok("1 nivel_info lleva el total y el ya abierto", int(info.get("cofres_total", 0)) == del_mapa.size() and info.get("cofres_abiertos") == [del_mapa[0]], str(info.get("cofres_abiertos")))
	_ok("1 y la versión (hash corto de git en el editor)", String(info.get("version", "")).length() == 9 and String(info["version"]).is_valid_hex_number(), String(info.get("version", "")))
	_ok("1 y que la lleva una prueba, para que el resumen la salte", info.get("prueba") == true, str(info.get("prueba")))
	_ok("1 de un nivel con cofres de guion no se apunta un total corto", PlayLog3D.cofres_al_entrar("MonteSumicio").is_empty())

	# 2 · El libro.
	Estadisticas.libro_abierto()
	OS.delay_msec(250)
	Estadisticas.libro_cerrado()
	Estadisticas.libro_cerrado()
	var libros: Array = _eventos("libro")
	_ok("2 abrir y cerrar da UN evento `libro`", libros.size() == 1, str(libros.size()))
	_ok("2 con sus segundos y las páginas cambiadas", not libros.is_empty() and float(libros[0]["segundos"]) >= 0.2 and libros[0].has("paginas"), str(libros))

	# 3 · Zonas: el rótulo de las que no tienen nombre.
	var z: Zonas3D = n["zonas"]
	z._entrar(z.zona_en(Vector2i(11, 1)))
	z._entrar(z.zona_en(Vector2i(21, 1)))
	var zs: Array = _eventos("zona")
	_ok("3 entre dos zonas sin nombre de la misma luz sale su evento", zs.size() == 2, str(zs.size()))
	_ok("3 con el rótulo de la que se deja", zs.size() == 2 and String(zs[1].get("rotulo", "")) == "Las cocinas", str(zs.back()))
	z._entrar(z.zona_en(Vector2i(1, 1)))
	z._entrar(z.zona_en(Vector2i(11, 1)))
	var con_nombre: Dictionary = _eventos("zona").back()
	_ok("3 la zona con nombre no lleva rótulo", String(con_nombre["anterior"]) == "pz_uno" and not con_nombre.has("rotulo"), str(con_nombre))
	_ok("3 PlayLog.zona sigue siendo el nombre o la luz", PlayLog.zona == "cueva", PlayLog.zona)

	# 4 · Viajar con el libro abierto: el libro y la última zona salen una sola vez.
	var antes_z: int = _eventos("zona").size()
	Estadisticas.libro_abierto()
	_quitar(n)
	Estadisticas.libro_cerrado()          # la pantalla del libro se cierra después: ya está contado
	_ok("4 el libro abierto al viajar se apunta una vez", _eventos("libro").size() == 2, str(_eventos("libro").size()))
	var fines: Array = _eventos("zona").filter(func(e: Dictionary) -> bool: return bool(e.get("fin", false)))
	_ok("4 la última zona se apunta al cambiar de nivel, con `fin`", fines.size() == 1 and _eventos("zona").size() == antes_z + 1, str(fines))
	_ok("4 y dice cuál era", fines.size() == 1 and String(fines[0].get("rotulo", "")) == "Las cocinas" and float(fines[0]["segundos"]) >= 0.0, str(fines))

	# 5 · Salir del juego (escribir el resumen) y después desmontar: ni el libro ni la zona se repiten.
	n = _nivel()
	Estadisticas.libro_abierto()
	(n["log"] as PlayLog3D).escribir_resumen()
	_quitar(n)
	_ok("5 al salir, un `libro` más", _eventos("libro").size() == 3, str(_eventos("libro").size()))
	fines = _eventos("zona").filter(func(e: Dictionary) -> bool: return bool(e.get("fin", false)))
	_ok("5 y una sola última zona más", fines.size() == 2, str(fines.size()))

	# 6 · «Continuar»: `nivel_info` sale antes de cargar, así que lo abierto es lo del archivo y no lo que quedaba en memoria.
	DirAccess.make_dir_recursive_absolute(CARPETA)
	Partida.carpeta = CARPETA
	var f := FileAccess.open(Partida.ruta(1), FileAccess.WRITE)
	f.store_string(JSON.stringify({"version": Partida.VERSION, "meta": {}, "jugadora": {}, "flags": {String(del_mapa[1]): true}}))
	f.close()
	Partida.continuar = true
	Partida.ranura_a_cargar = 1
	var c: Dictionary = PlayLog3D.cofres_al_entrar("Cueva_Terrafina")
	_ok("6 al continuar, los abiertos son los de la partida guardada", c.get("cofres_abiertos") == [del_mapa[1]], str(c.get("cofres_abiertos")))
	Partida.continuar = false
	Partida.ranura_a_cargar = -1
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Partida.ruta(1)))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(CARPETA))
	Partida.carpeta = Partida.CARPETA_DEFECTO

	Flags.i().desde_dic({})
	PlayLog._file = null
	DirAccess.remove_absolute(_ruta)      # el diario de la prueba no se queda entre las partidas
	_cerrar_prueba()
