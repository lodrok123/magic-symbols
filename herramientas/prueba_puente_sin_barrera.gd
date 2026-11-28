extends "res://herramientas/escenario_base.gd"
## 28/11/2026 · MEDIDA (no decisión): ¿qué combinaciones de la DEMO permiten cruzar un hueco (un precipicio de 2 casillas sin suelo) ahora que la barrera sale de la demo?
## El puente de tierra de siempre es `tierra + barrera + ᛁ…` (`Hechizo.es_plataforma_tierra`: la losa que se tiende sobre el vacío). Sin barrera se queda sin receta; esta prueba mide, con hechizos reales
## (`Lanzador3D.lanzar_ahora`), qué hace cada receta de la demo apuntada a las dos casillas de un hueco, y deja escrito el resultado para decidir (docs/DIARIO.md, entrada 561):
##   godot --headless --fixed-fps 30 --path . --script res://herramientas/prueba_puente_sin_barrera.gd
## Termina con `FALLOS: n`: las comprobaciones fijan lo MEDIDO hoy (si Pablo decide una receta nueva para el puente, esta prueba es la que hay que actualizar).

const RECETAS: Array = [
	["tierra sola (losa)", []],
	["tierra + línea vertical (muro de tierra)", ["linea_z"]],
	["tierra + línea horizontal (púas)", ["linea_x"]],
	["tierra + línea vertical ×3", ["linea_z", "linea_z", "linea_z"]],
	["tierra + suelo (ᛒ)", ["suelo"]],
	["tierra + posición", ["posicion"]],
	["tierra + flecha", ["flecha"]],
	["tierra + suelo + línea vertical", ["suelo", "linea_z"]],
	["tierra + barrera + línea (el puente de siempre; CONTROL, barrera fuera de la demo)", ["barrera", "linea_x", "linea_x"]],
]

var _medidas: Array = []


func _escenario() -> void:
	await cargar()
	Repertoire.activate_all()
	Repertoire.max_sigils_per_page = 0
	Repertoire.aim_with_mouse = true
	# una tira de 6 casillas de suelo seco y firme (la 1.ª es el borde de donde se lanza) y se corta un hueco de 2 en el medio
	var primera := Vector2i(-1, -1)
	var paso := Vector2i.ZERO
	var lado: int = Terreno3D.lado_del_mapa()
	for z in range(lado):
		for x in range(lado):
			var c := Vector2i(x, z)
			for d in [Vector2i.RIGHT, Vector2i.DOWN]:
				var vale: bool = true
				for i in range(6):
					var t: Vector2i = c + d * i
					if lanzador._rechazo_anclaje_tierra(t) != "" or Terreno3D.altura_en(t) != 0 or not is_equal_approx(Terreno3D.y_pies(t), Terreno3D.y_pies(c)):
						vale = false
						break
				if vale and primera == Vector2i(-1, -1):
					primera = c
					paso = d
			if primera != Vector2i(-1, -1):
				break
		if primera != Vector2i(-1, -1):
			break
	_ok("hay una tira de 6 casillas de suelo firme para probar", primera != Vector2i(-1, -1))
	if primera == Vector2i(-1, -1):
		return
	var huecos: Array[Vector2i] = [primera + paso * 2, primera + paso * 3]
	var antes: Array = []
	for c in huecos:
		antes.append(Terreno3D.letra_de(c))
		Terreno3D.poner_letra(c, " ")
	_ok("el hueco de 2 casillas es vacío (no se pisa)", Terreno3D.es_vacio(huecos[0]) and Terreno3D.es_vacio(huecos[1]))
	var dir := Vector3(paso.x, 0, paso.y)
	var borde: Vector2i = primera + paso                       # la última casilla firme antes del hueco
	print("")
	print("== PUENTE SIN BARRERA · hueco de 2 casillas: qué hace cada receta de la demo apuntada a cada casilla del hueco ==")
	for r in RECETAS:
		var nombre: String = String(r[0])
		var glifos: Array = r[1]
		var cubiertas: int = 0
		var rechazos: Array = []
		for k in range(2):
			lanzador._avanzar_caducidades(0.0)
			colocar_jugador(primera if glifos.has("barrera") else borde)       # el puente de siempre se lanza desde un paso atrás del borde, que es donde nace
			var objetivo: Vector2i = huecos[k]
			lanzador.select_page(0)
			lanzador.clear_sequence()
			lanzador.place_element("tierra")
			for g in glifos:
				lanzador.place_sigil(String(g))
			lanzador.cooldown_left[0] = 0.0
			jugador.tinta.actual = jugador.tinta.maxima
			var ok_prep: bool = lanzador._preparar_pagina(0)
			if not ok_prep:
				rechazos.append("no se prepara")
				continue
			var datos: Dictionary = lanzador._preparado.duplicate()
			var origen: Vector3 = Terreno3D.centro_de(objetivo, Terreno3D.y_pies(borde))
			if glifos.has("barrera") and k == 0:
				origen = Terreno3D.centro_de(borde, Terreno3D.y_pies(borde))          # el puente nace en el borde firme y se tiende sobre el vacío
			var motivo: String = lanzador.rechazo_de_construccion(datos, origen, dir)
			var salio: bool = motivo == "" and lanzador.lanzar_ahora(datos, origen, dir)
			if not salio:
				rechazos.append(motivo if motivo != "" else "no sale")
			if glifos.has("barrera"):
				break                                                                  # el puente de siempre ya cubre las dos casillas con un solo hechizo
		for c in huecos:
			if Terreno3D.plataformas_tierra.has(c) or Terreno3D.altura_en(c) > 0:
				cubiertas += 1
		var cruza: bool = cubiertas == 2
		_medidas.append([nombre, cubiertas, cruza, rechazos])
		print("  %-84s hueco cubierto %d/2 · %s%s" % [nombre, cubiertas, "SE CRUZA" if cruza else "no se cruza", (" · rechazos: " + str(rechazos)) if not rechazos.is_empty() else ""])
		# se deshace todo antes de la receta siguiente
		lanzador._avanzar_caducidades(60.0)
		for c in huecos:
			Terreno3D.plataformas_tierra.erase(c)
	# lo medido hoy
	var por_nombre: Dictionary = {}
	for m in _medidas:
		por_nombre[String(m[0])] = m
	_ok("CONTROL: tierra + barrera + ᛁ (el puente de siempre) cubre el hueco entero", bool((por_nombre["tierra + barrera + línea (el puente de siempre; CONTROL, barrera fuera de la demo)"] as Array)[2]))
	_ok("tierra + línea vertical (el muro) NO tiende puente sobre el vacío (no hay suelo)", not bool((por_nombre["tierra + línea vertical (muro de tierra)"] as Array)[2]))
	_ok("tierra + línea vertical ×3 NO tiende puente", not bool((por_nombre["tierra + línea vertical ×3"] as Array)[2]))
	_ok("tierra + línea horizontal (púas) NO tiende puente", not bool((por_nombre["tierra + línea horizontal (púas)"] as Array)[2]))
	_ok("tierra sola NO tiende puente sobre el vacío (la losa pide suelo firme)", not bool((por_nombre["tierra sola (losa)"] as Array)[2]))
	var suelo: Array = por_nombre["tierra + suelo (ᛒ)"]
	_ok("tierra + suelo (ᛒ) planta UNA losa por casilla sobre el vacío: dos hechizos cubren el hueco de 2 (%d/2)" % int(suelo[1]), bool(suelo[2]))
	for c in range(huecos.size()):
		Terreno3D.poner_letra(huecos[c], String(antes[c]))

