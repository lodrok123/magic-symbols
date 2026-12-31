# Lanzador3D, capa 4 de 10: progresión: kits, progresion_de, aplicar_progresion.
extends "res://magia/lanzador/lanzador_terreno.gd"

static func progresion_de(p_mundo: Node) -> String:
	if PROGRESION_FORZADA != "":
		return PROGRESION_FORZADA
	if p_mundo != null:
		var kit: Variant = p_mundo.get("kit")
		var nivel_r: Variant = p_mundo.get("nivel")
		var sustituido: bool = kit != null and sustituir_kit.has(String(kit))
		if not sustituido and nivel_r != null and Niveles.en_ruta(String(nivel_r)):
			return PREFIJO_RUTA + String(nivel_r)
		if not sustituido and nivel_r != null and Niveles.KIT_COMO_RUTA.has(String(nivel_r)):
			return PREFIJO_RUTA + String(Niveles.KIT_COMO_RUTA[String(nivel_r)])      # 17/12: la cueva prototipo se juega con el kit de la cueva de la ruta
		if kit != null and String(kit) != "":
			return String(sustituir_kit.get(String(kit), String(kit)))
		var nivel: Variant = p_mundo.get("nivel")
		if nivel != null:
			return String(nivel)
	return "todo"

## Los glifos con los que ARRANCA un kit, ya sin los que la demo no entrega (barrera y altura en los kits de demo, mientras `Repertoire.DEMO_SIN_BARRERA_NI_ALTURA`). Lo usan `aplicar_progresion` y el
## generador de mapas (para saber qué puzles se pueden resolver con ese kit). Un kit desconocido vale «todo».
static func glifos_del_kit(nombre_kit: String) -> Array:
	if nombre_kit.begins_with(PREFIJO_RUTA):
		return Repertoire.glifos_de_kit("demo", (progresion(nombre_kit)["glifos"] as Array).duplicate())
	var clave: String = nombre_kit if PROGRESIONES.has(nombre_kit) else (nombre_kit.to_lower() if PROGRESIONES.has(nombre_kit.to_lower()) else "todo")
	return Repertoire.glifos_de_kit(clave, (PROGRESIONES[clave]["glifos"] as Array).duplicate())

## La progresión de un nombre: la de la tabla, o la de un nivel de la ruta (`PREFIJO_RUTA`), que es el kit «demo» (libro verde, páginas y capacidad) con los
## sellos y glifos de `Niveles.hechizos_ruta`. Un nombre desconocido da «todo».
static func progresion(nombre: String) -> Dictionary:
	if nombre.begins_with(PREFIJO_RUTA):
		var p: Dictionary = (PROGRESIONES["demo"] as Dictionary).duplicate(true)
		var h: Dictionary = Niveles.hechizos_ruta(nombre.trim_prefix(PREFIJO_RUTA))
		if not h.is_empty():
			p["sellos"] = h["sellos"]
			p["glifos"] = h["glifos"]
			if int(h.get("paginas", 0)) > 0:
				p["paginas"] = int(h["paginas"])       # 29/12: la ruta dice cuántas páginas hay desde cada nivel (la cuarta, cerca del final)
		p["capacidad"] = CAPACIDAD_RUTA_DEMO
		p["glifos_por_pagina"] = HUECOS_RUTA_DEMO
		return p
	var clave: String = nombre if PROGRESIONES.has(nombre) else (nombre.to_lower() if PROGRESIONES.has(nombre.to_lower()) else "todo")
	return PROGRESIONES[clave]

## Fija el repertorio (qué sellos y glifos se enseñan y se pueden usar), cuántas páginas hay y cuántos glifos caben en una.
## Devuelve el nombre de la progresión que se aplicó. Un nombre desconocido aplica «todo».
static func aplicar_progresion(nombre: String) -> String:
	# El nombre del nivel llega como lo escribe la escena («Bosque»); las progresiones van en minúsculas.
	var ruta: bool = nombre.begins_with(PREFIJO_RUTA)
	var clave: String = nombre if ruta or PROGRESIONES.has(nombre) else (nombre.to_lower() if PROGRESIONES.has(nombre.to_lower()) else "todo")
	var p: Dictionary = progresion(clave)
	Repertoire.max_pages = int(p["paginas"])
	# 29/12/2026: en la ruta de la demo las páginas las decide la ruta (`Niveles.HECHIZOS_RUTA`): 3 y, cerca del final, 4. Una hoja de grimorio no adelanta la cuarta
	# (`Repertoire.tope_paginas`); fuera de la ruta las hojas suman hasta el tope del libro, como dice su tabla.
	# 31/12: se puede VOLVER a un nivel anterior (de Monte Sumicio al Bosque 02): una cuarta página ya escrita no desaparece al desandar.
	if ruta and Repertoire.paginas.size() > Repertoire.max_pages:
		Repertoire.max_pages = mini(Repertoire.paginas.size(), Grimorio.TECLAS_PAGINA)
	Repertoire.tope_paginas = Repertoire.max_pages if ruta else 0
	# El acceso directo y una partida sin el cofre del Xigantón deben poder hacer el muro triple.
	# Es un mínimo del nivel, no otra mejora. El primer engarce de la cueva cubre ese mismo hueco.
	Mejoras.minimo_huecos_ruta = 3 if ruta and nombre.trim_prefix(PREFIJO_RUTA) in ["Bosque01Prototipo01", "BosqueProto02", "BosqueCabana", "PuestoLeonardo", "CuevaCanouro", "MonteSumicio", "Ruinas_01", "GondCasas", "GondPrision", "GondTorre", "GondLadera", "GondTerrazas", "TransitoPantano"] else 0
	Repertoire.engarce_suma = ruta           # 17/12: en la ruta cada engarce suma un hueco a la base (HUECOS_RUTA_DEMO)
	# El libro avanzado se gana jugando (cofre → `Repertoire.cambiar_libro`): si ya se tiene, el nivel no lo pisa con su
	# lámina ni con sus huecos base. Sin esto, una partida cargada con el avanzado volvía al «bosque» al montar el nivel.
	if not Repertoire.libro_conseguido:
		Repertoire.max_sigils_per_page = int(p["glifos_por_pagina"])
		Repertoire.libro = String(p.get("libro", ""))
		if ruta:
			# 17/12: la base nueva (2) no debe dejar fuera los engarces ya ganados (el del elemental): se vuelven a sumar, como en `Repertoire.cambiar_libro`.
			Mejoras._libro_puesto["max_sigils_per_page"] = -1
			Mejoras._libro_sumado["max_sigils_per_page"] = 0
			Mejoras.aplicar_todas(null, false)
	var cap: Array = p.get("capacidad", [0, 0])
	Repertoire.fijar_capacidad(int(cap[0]), int(cap[1]))
	Equipo3D.nivel_grimorio = clampi(int(p.get("grimorio", GRIMORIO_POR_DEFECTO)), 1, 3)      # 30/11: el libro (el del cinto y la lámina del libro abierto) es el del kit; el modelo ya montado lo refresca `Jugador3D.montar`
	# 10/12/2026 (Pablo: «siempre usa el libro más reciente, en este caso el verde»): un kit que no dice `libro_ui` lleva el más reciente (LIBRO_UI_POR_DEFECTO).
	libro_ui_del_kit = String(p.get("libro_ui", LIBRO_UI_POR_DEFECTO))
	Repertoire.kit_de_demo = ruta or Repertoire.KITS_DE_DEMO.has(clave)         # 28/11: en los kits de demo `Repertoire.unlock_sigil` no entrega barrera ni altura (interruptor `DEMO_SIN_BARRERA_NI_ALTURA`); 16/12: la ruta también
	Repertoire.set_active(PackedStringArray(p["sellos"]), PackedStringArray(glifos_del_kit(clave)))
	return clave
