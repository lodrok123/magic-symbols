extends "res://herramientas/escenario_base.gd"
## PISCINA DE PLAYA (3/12/2026) en escenas/PruebaAguaReferencia.tscn (filas 21-27, al sur de la piscina irregular). NECESITA VENTANA.
##   godot --path . --script res://herramientas/captura_piscina_playa.gd -- <carpeta>
## Pablo: «crea una piscina con formas redondeadas tipo orilla de una playa». Es una charca `~` de 62 casillas con la orilla natural del juego
## (OrillaNatural3D: playa, talud y cantos). Comprueba, con el acabado C:
##   1. el mapa carga sin avisos; la charca está llena en todas sus casillas y la hierba de alrededor seca; la orilla natural está montada;
##   2. quieta 8 s no gana ni pierde agua;
##   3. echándole 8 u³ en medio la ola cruza la charca, el nivel se iguala (+8/(62·5,29) = +0,024 u, por debajo de los 4 cm que quedan
##      hasta la hierba) y no se sale a la orilla.
## Fotos con la luz del juego y la de ensayo, en A y en C, y de la ola.
const RUTA: String = "res://escenas/PruebaAguaReferencia.tscn"
const AGUA: Array = [Vector2i(6, 21), Vector2i(10, 21), Vector2i(3, 23), Vector2i(8, 23), Vector2i(14, 24), Vector2i(4, 25),
		Vector2i(12, 25), Vector2i(5, 26), Vector2i(13, 26), Vector2i(7, 27), Vector2i(11, 27)]
const SECAS: Array = [Vector2i(5, 21), Vector2i(11, 21), Vector2i(3, 22), Vector2i(2, 23), Vector2i(15, 24), Vector2i(3, 25), Vector2i(4, 26),
		Vector2i(6, 27), Vector2i(12, 27), Vector2i(9, 28), Vector2i(9, 20)]
const ECHA: Vector2i = Vector2i(9, 24)        # en medio: echada junto a la orilla, parte cae en la hierba y el suelo se la bebe
const VOLUMEN: float = 8.0
const CASILLAS: int = 62

var _dir: String = ""


func _foto(nombre: String) -> void:
	await avanzar(4)
	root.get_viewport().get_texture().get_image().save_png(_dir.path_join(nombre + ".png"))


func _niveles(celdas: Array) -> Array:
	var r: Array = []
	for c in celdas:
		r.append(snappedf(Terreno3D.agua_sim.superficie_en(Terreno3D.centro_de(c)), 0.001))
	return r


func _prof(celdas: Array) -> Array:
	var r: Array = []
	for c in celdas:
		r.append(snappedf(Terreno3D.agua_sim.profundidad_casilla(c), 0.01))
	return r


func _dif(a: Array) -> float:
	return float(a.max()) - float(a.min())


func _escenario() -> void:
	var a := OS.get_cmdline_user_args()
	_dir = a[0] if a.size() > 0 else ProjectSettings.globalize_path("user://captura_piscina_playa")
	DirAccess.make_dir_recursive_absolute(_dir)
	root.get_window().size = Vector2i(1600, 1000)
	await cargar(RUTA, false)
	for _i in 600:
		if bool(maqueta.get("_ref_lista")):
			break
		await avanzar(1)
	(maqueta.get("_hud_ref") as Label).get_parent().get_parent().hide()
	var pz: Puzle3D = maqueta.get_node("Puzles") as Puzle3D
	_ok("1 el mapa carga sin avisos", pz != null and pz.avisos.is_empty(), str(pz.avisos.slice(0, 4)) if pz != null else "")
	var agua = maqueta.get("agua_ensayo")
	agua.call("poner_modo", 2)
	if bool(maqueta.get("luz_ref")):
		maqueta.call("cambiar_luz_prueba")          # luz del juego
	await avanzar_s(3.0)
	var p0: Array = _prof(AGUA)
	_ok("1 llena en todas sus casillas", float(p0.min()) > 0.5, str(p0))
	_ok("1 la hierba de alrededor seca", float(_prof(SECAS).max()) < 0.01, str(_prof(SECAS)))
	var med: Dictionary = maqueta.get("orilla_natural_medida")
	_ok("1 la orilla natural está montada (playa, talud y cantos)", int(med.get("bordes", 0)) > 0, str(med))
	var v0: float = Terreno3D.agua_sim.volumen_total()
	var n0: Array = _niveles(AGUA)
	colocar_jugador(Vector2i(9, 20))
	await avanzar_s(0.8)
	for modo in [2, 0]:
		agua.call("poner_modo", modo)
		await _foto("playa_%s_bosque" % ["A", "B", "C"][modo])
		maqueta.call("cambiar_luz_prueba")
		await avanzar_s(0.3)
		await _foto("playa_%s_ensayo" % ["A", "B", "C"][modo])
		maqueta.call("cambiar_luz_prueba")
	agua.call("poner_modo", 2)
	await avanzar_s(4.0)
	var v1: float = Terreno3D.agua_sim.volumen_total()
	_ok("2 quieta no gana ni pierde agua (< 0,5 %)", absf(v1 - v0) < v0 * 0.005, "%.2f -> %.2f u³ · niveles %s" % [v0, v1, str(n0)])
	# La ola
	var base: Array = _niveles(AGUA)
	Terreno3D.agua_sim.anadir(Terreno3D.centro_de(ECHA, float(base[0])), VOLUMEN, Terreno3D.casilla * 0.45)
	await avanzar_s(0.6)
	var n_ola: Array = _niveles(AGUA)
	await _foto("playa_C_ola")
	_ok("3 la ola se nota al principio (el nivel no es plano)", _dif(n_ola) > 0.005, str(n_ola))
	for k in 4:
		await avanzar_s(6.0)
		print('  a los %d s: %s' % [6 * (k + 1), str(_niveles(AGUA))])
	var n1: Array = _niveles(AGUA)
	var sube: float = 0.0
	for i in n1.size():
		sube += float(n1[i]) - float(base[i])
	sube /= float(n1.size())
	var esperado: float = VOLUMEN / (float(CASILLAS) * Terreno3D.casilla * Terreno3D.casilla)
	_ok("3 el nivel se iguala (+%.3f u ± 30 %%, diferencia < 0,005)" % esperado, absf(sube - esperado) < esperado * 0.3 and _dif(n1) < 0.005,
			"sube %.4f · niveles %s" % [sube, str(n1)])
	_ok("3 y no se sale a la orilla", float(_prof(SECAS).max()) < 0.01, str(_prof(SECAS)))
	print("  volumen %.1f -> %.1f u³" % [v1, Terreno3D.agua_sim.volumen_total()])
	await _foto("playa_C_calma")
