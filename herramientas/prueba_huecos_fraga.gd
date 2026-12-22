extends SceneTree

var fallos := 0

func _initialize() -> void:
	call_deferred("_prueba")

func _ver(nivel: String, cuantos: int) -> void:
	Lanzador3D.aplicar_progresion("ruta_demo:" + nivel)
	Mejoras.aplicar_todas()
	var n := Grimorio.huecos_abiertos()
	print("HUECOS ",nivel, " ",n," esperados ",cuantos)
	if n != cuantos or Repertoire.max_sigils_per_page != cuantos:
		fallos += 1

func _prueba() -> void:
	Partida.nueva()
	_ver("Cueva_Terrafina",2)
	_ver("Bosque01Prototipo01",3)
	var caster = load("res://magia/spellcaster.gd").new()
	root.add_child(caster)
	caster.place_element("fuego")
	for sector in [Vector2.UP,Vector2.LEFT,Vector2.RIGHT]:
		caster.add_sigil(sector,"linea_z")
	print("MURO ",caster.sigils_used())
	if caster.sigils_used()!=3: fallos += 1
	caster.queue_free()
	_ver("BosqueProto02",3)
	_ver("Cueva_Terrafina",2)
	Mejoras.subir("huecos_glifo")
	_ver("Bosque01Prototipo01",3)
	_ver("BosqueProto02",3)
	Mejoras.subir("huecos_glifo")
	_ver("Bosque01Prototipo01",4)
	print("FALLOS ",fallos)
	quit(fallos)
