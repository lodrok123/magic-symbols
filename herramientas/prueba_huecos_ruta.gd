extends SceneTree
## 17/12/2026 (Pablo, kit del Bosque 01: «vamos a empezar en la cueva con 2 huecos y el elemental da otro hueco más»). Sin ventana:
##   godot --headless --path . --script res://herramientas/prueba_huecos_ruta.gd
## Comprueba: la ruta de la demo arranca con 2 huecos por página; cada engarce suma uno (2 → 3); fuera de la ruta sigue la regla del 10/11
## (máx(base, 1 + engarces)); la cueva prototipo es la de la ruta; y su Xigantón da el engarce, el único de la ruta.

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
	Lanzador3D.aplicar_progresion(Lanzador3D.PREFIJO_RUTA + "CuevaTerrafinaPrototipo01")
	_ok("1 la cueva de la ruta arranca con 2 huecos", Repertoire.max_sigils_per_page == 2, str(Repertoire.max_sigils_per_page))
	_ok("1 y en la ruta el engarce suma", Repertoire.engarce_suma)
	Estado.i().mejoras["huecos_glifo"] = 1
	Mejoras.aplicar_todas(null, false)
	_ok("2 con el engarce del elemental: 3 huecos", Repertoire.max_sigils_per_page == 3, str(Repertoire.max_sigils_per_page))
	Lanzador3D.aplicar_progresion(Lanzador3D.PREFIJO_RUTA + "Bosque01Prototipo01")
	_ok("3 al viajar al Bosque 01 se conservan los 3", Repertoire.max_sigils_per_page == 3, str(Repertoire.max_sigils_per_page))
	Lanzador3D.aplicar_progresion("demo")
	_ok("4 fuera de la ruta, regla del 10/11: base 6 y un engarce no cambia nada", Repertoire.max_sigils_per_page == 6 and not Repertoire.engarce_suma, str(Repertoire.max_sigils_per_page))
	Lanzador3D.aplicar_progresion("bosque")
	Estado.i().mejoras["huecos_glifo"] = 2
	Mejoras.aplicar_todas(null, false)
	_ok("4 libro del bosque (base 2) con dos engarces: 3 (1 + 2)", Repertoire.max_sigils_per_page == 3, str(Repertoire.max_sigils_per_page))
	var m := MundoFalso.new()
	m.nivel = "CuevaTerrafinaPrototipo01"
	_ok("5 la cueva prototipo ya es la de la ruta (26/12) y usa su kit", Lanzador3D.progresion_de(m) == Lanzador3D.PREFIJO_RUTA + "CuevaTerrafinaPrototipo01", Lanzador3D.progresion_de(m))
	m.free()
	var txt: String = FileAccess.get_file_as_string("res://mundo/datos_nivel/mapas/CuevaTerrafinaPrototipo01.txt")
	_ok("6 el cofre del Xigantón da el engarce, lo primero (26/12: la ceremonia enseña el hueco)", txt.contains("jefe1_cofre") and txt.contains("da=engarce_glifo:1+fragmento_savia:1"))
	var lote: String = FileAccess.get_file_as_string("res://herramientas/generador_mapas/lotes/cueva_terrafina_v3.json")
	_ok("6 y el lote lo guarda (regenerar no lo pierde)", lote.contains("\"jefe_da\": \"engarce_glifo:1+fragmento_savia:1"))
	# 26/12: el engarce de la cueva es el ÚNICO de la ruta: ningún otro cofre ni el cuerpo del jefe abren un cuarto hueco.
	var cofres: int = 0
	for n in ["CuevaTerrafinaPrototipo01", "Bosque01Prototipo01", "BosqueProto02", "BosqueCabana", "PtCanouroJefe"]:
		cofres += FileAccess.get_file_as_string("res://mundo/datos_nivel/mapas/%s.txt" % n).count("engarce_glifo:")
	# (la línea `; generador` de la cueva repite el botín del jefe como parámetro)
	_ok("7 un solo engarce en los mapas de la ruta", cofres - txt.count("\"jefe_da\":\"engarce_glifo:") == 1, str(cofres))
	Estado.i().mejoras["huecos_glifo"] = antes
	Lanzador3D.aplicar_progresion("todo")
	print("FALLOS: %d" % _fallos)
	quit(1 if _fallos > 0 else 0)
