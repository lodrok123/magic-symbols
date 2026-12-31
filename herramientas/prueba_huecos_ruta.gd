extends SceneTree
## 17/12/2026 (Pablo, kit del Bosque 01: «vamos a empezar en la cueva con 2 huecos y el elemental da otro hueco más»). Sin ventana:
##   godot --headless --path . --script res://herramientas/prueba_huecos_ruta.gd
## Comprueba: la ruta de la demo arranca con 2 huecos por página; cada engarce suma uno (2 → 3); fuera de la ruta sigue la regla del 10/11
## (máx(base, 1 + engarces)); la cueva prototipo se juega con el kit de la cueva de la ruta; y su Xigantón da el engarce.

class MundoFalso extends Node3D:
	var kit: String = "demo"
	var nivel: String = ""

var _fallos: int = 0


func _ok(nombre: String, bien: bool, info: String = "") -> void:
	print(("OK    " if bien else "FALLO ") + nombre + "  " + info)
	if not bien:
		_fallos += 1


func _initialize() -> void:
	var antes: int = int(Estado.i().mejoras.get("huecos_glifo", 0))
	Estado.i().mejoras["huecos_glifo"] = 0
	Lanzador3D.aplicar_progresion(Lanzador3D.PREFIJO_RUTA + "Cueva_Terrafina")
	_ok("1 la cueva de la ruta arranca con 2 huecos", Repertoire.max_sigils_per_page == 2, str(Repertoire.max_sigils_per_page))
	_ok("1 y en la ruta el engarce suma", Repertoire.engarce_suma)
	Estado.i().mejoras["huecos_glifo"] = 1
	Mejoras.aplicar_todas(null, false)
	_ok("2 con el engarce del elemental: 3 huecos", Repertoire.max_sigils_per_page == 3, str(Repertoire.max_sigils_per_page))
	Lanzador3D.aplicar_progresion(Lanzador3D.PREFIJO_RUTA + "Bosque01Prototipo01")
	_ok("3 al viajar al Bosque 01 se conservan los 3", Repertoire.max_sigils_per_page == 3, str(Repertoire.max_sigils_per_page))
	Estado.i().mejoras["huecos_glifo"] = 0
	Lanzador3D.aplicar_progresion(Lanzador3D.PREFIJO_RUTA + "Cueva_Terrafina")
	_ok("3 sin engarce, en la cueva siguen siendo 2 (el mínimo no va hacia atrás)", Repertoire.max_sigils_per_page == 2, str(Repertoire.max_sigils_per_page))
	for n in ["Bosque01Prototipo01", "BosqueProto02", "PtCanouroJefe"]:
		Lanzador3D.aplicar_progresion(Lanzador3D.PREFIJO_RUTA + n)
		Mejoras.aplicar_todas(null, false)
		_ok("3 sin engarce, en %s hay 3 (el doble rebote los pide)" % n, Repertoire.max_sigils_per_page == 3, str(Repertoire.max_sigils_per_page))
	Estado.i().mejoras["huecos_glifo"] = 2
	Mejoras.aplicar_todas(null, false)
	_ok("3 y con dos engarces, 4 (el mínimo no quita)", Repertoire.max_sigils_per_page == 4, str(Repertoire.max_sigils_per_page))
	Estado.i().mejoras["huecos_glifo"] = 1
	Lanzador3D.aplicar_progresion("demo")
	_ok("4 fuera de la ruta, regla del 10/11: base 6 y un engarce no cambia nada", Repertoire.max_sigils_per_page == 6 and not Repertoire.engarce_suma, str(Repertoire.max_sigils_per_page))
	Lanzador3D.aplicar_progresion("bosque")
	Estado.i().mejoras["huecos_glifo"] = 2
	Mejoras.aplicar_todas(null, false)
	_ok("4 libro del bosque (base 2) con dos engarces: 3 (1 + 2)", Repertoire.max_sigils_per_page == 3, str(Repertoire.max_sigils_per_page))
	var m := MundoFalso.new()
	m.nivel = "CuevaTerrafinaPrototipo01"
	_ok("5 la cueva prototipo usa el kit de la cueva de la ruta", Lanzador3D.progresion_de(m) == Lanzador3D.PREFIJO_RUTA + "Cueva_Terrafina", Lanzador3D.progresion_de(m))
	m.free()
	var txt: String = FileAccess.get_file_as_string("res://mundo/datos_nivel/mapas/CuevaTerrafinaPrototipo01.txt")
	_ok("6 el cofre del Xigantón da el engarce (savia primero)", txt.contains("jefe1_cofre") and txt.contains("da=fragmento_savia:1+engarce_glifo:1"))
	var lote: String = FileAccess.get_file_as_string("res://herramientas/generador_mapas/lotes/cueva_terrafina_v3.json")
	_ok("6 y el lote lo guarda (regenerar no lo pierde)", lote.contains("\"jefe_da\": \"fragmento_savia:1+engarce_glifo:1"))
	Estado.i().mejoras["huecos_glifo"] = antes
	Lanzador3D.aplicar_progresion("todo")
	print("FALLOS: %d" % _fallos)
	quit(1 if _fallos > 0 else 0)
