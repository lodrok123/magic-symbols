extends "res://herramientas/escenario_base.gd"
## PISCINA IRREGULAR (3/12/2026) en escenas/PruebaAguaReferencia.tscn (al sur de las dos piscinas). NECESITA VENTANA.
##   godot --path . --script res://herramientas/captura_piscina_irregular.gd -- <carpeta>
## Pablo: «crea una piscina irregular para ver si el agua se comporta correctamente». Comprueba, con el acabado C:
##   1. el mapa carga sin avisos; la piscina nace a ~0,20 u en todas sus casillas y el islote y el entrante quedan secos;
##   2. vadeándola, la jugadora deja estela;
##   3. al pisar la placa el manantial del brazo echa 20 u³: el agua rodea el islote, sube por igual (+0,077 u) y no se sale de la piscina.
## Fotos con la luz del juego y la de ensayo, en A y en C.
const RUTA: String = "res://escenas/PruebaAguaReferencia.tscn"
const AGUA: Array = [Vector2i(4, 13), Vector2i(3, 14), Vector2i(13, 14), Vector2i(2, 15), Vector2i(10, 15), Vector2i(15, 15), Vector2i(3, 16),
		Vector2i(12, 16), Vector2i(5, 17), Vector2i(13, 17), Vector2i(6, 18)]
const SECAS: Array = [Vector2i(6, 15), Vector2i(5, 16), Vector2i(6, 16), Vector2i(7, 16), Vector2i(11, 17), Vector2i(9, 13), Vector2i(1, 15), Vector2i(10, 19)]

var _dir: String = ""


func _foto(nombre: String) -> void:
	await avanzar(4)
	root.get_viewport().get_texture().get_image().save_png(_dir.path_join(nombre + ".png"))


func _prof(celdas: Array) -> Array:
	var r: Array = []
	for c in celdas:
		r.append(snappedf(Terreno3D.agua_sim.profundidad_casilla(c), 0.01))
	return r


func _escenario() -> void:
	var a := OS.get_cmdline_user_args()
	_dir = a[0] if a.size() > 0 else ProjectSettings.globalize_path("user://captura_piscina_irregular")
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
	var ok0: bool = true
	for p in p0:
		ok0 = ok0 and absf(float(p) - 0.2) < 0.04
	_ok("1 nace a ~0,20 u en todas sus casillas", ok0, str(p0))
	var s0: Array = _prof(SECAS)
	_ok("1 el islote, el entrante y la orilla quedan secos", s0.max() < 0.03, str(s0))
	colocar_jugador(Vector2i(9, 11))
	await avanzar_s(0.8)
	for modo in [2, 0]:
		agua.call("poner_modo", modo)
		await _foto("irregular_%s_bosque" % ["A", "B", "C"][modo])
		maqueta.call("cambiar_luz_prueba")
		await avanzar_s(0.3)
		await _foto("irregular_%s_ensayo" % ["A", "B", "C"][modo])
		maqueta.call("cambiar_luz_prueba")
	agua.call("poner_modo", 2)
	# Vadear de oeste a este por la parte ancha
	colocar_jugador(Vector2i(1, 16))
	await avanzar_s(0.3)
	var puntos: int = 0
	mover_hacia(Vector2i(12, 16), 7.0, 0.4)
	for _i in 60:
		await avanzar(3)
		var o: AguaOndas3D = AguaOndas3D.actual
		if o != null:
			puntos = maxi(puntos, (o.datos_estela()["cuantos"] as Vector2i).x)
	await _foto("irregular_C_vadeando")
	_ok("2 vadeándola deja estela", puntos >= 3, "puntos %d" % puntos)
	await avanzar_s(4.0)
	# La placa
	var vol0: float = Terreno3D.agua_sim.volumen_total()
	colocar_jugador(Vector2i(9, 19))                 # sobre la placa (andando desde el agua se atasca en la orilla del foso)
	await avanzar_s(0.5)
	_ok("3 está en la placa", celda_jugador() == Vector2i(9, 19), str(celda_jugador()))
	await avanzar_s(2.0)
	await _foto("irregular_C_llenando")
	await avanzar_s(10.0)
	print("  a los 12 s: %s" % str(_prof(AGUA)))
	await avanzar_s(18.0)                           # el agua tarda en rodear el islote y nivelarse
	var p1: Array = _prof(AGUA)
	var sube: float = 0.0
	var dif_max: float = 0.0
	for i in p1.size():
		sube += float(p1[i]) - float(p0[i])
	sube /= float(p1.size())
	for x in p1:
		dif_max = maxf(dif_max, absf(float(x) - float(p1[0])))
	# 20 u³ por pisada repartidos en las 49 casillas de la piscina (259 u²): +0,077 u. A veces la jugadora, colocada de golpe, rebota al caer y la placa
	# (modo presencia) cuenta dos pisadas: 40 u³. La subida esperada sale del agua que ha entrado de verdad.
	var entra: float = Terreno3D.agua_sim.volumen_total() - vol0
	var pisadas: int = roundi(entra / 20.0)
	_ok("3 el manantial echa 20 u³ por pisada", pisadas >= 1 and absf(entra - 20.0 * pisadas) < 1.0, "%.1f u³ = %d pisadas" % [entra, pisadas])
	var esperado: float = entra / (49.0 * Terreno3D.casilla * Terreno3D.casilla)
	_ok("3 el agua sube por igual en toda la piscina (+%.3f u ± 25 %%, diferencia < 0,04)" % esperado, absf(sube - esperado) < esperado * 0.25 and dif_max < 0.04, "sube %.3f · antes %s · después %s" % [sube, str(p0), str(p1)])
	var s1: Array = _prof(SECAS)
	_ok("3 y no se sale (islote, entrante y orilla secos)", s1.max() < 0.03, str(s1))
	print("  volumen %.1f -> %.1f u³" % [vol0, Terreno3D.agua_sim.volumen_total()])
	colocar_jugador(Vector2i(9, 11))
	await avanzar_s(0.8)
	await _foto("irregular_C_llena_bosque")
