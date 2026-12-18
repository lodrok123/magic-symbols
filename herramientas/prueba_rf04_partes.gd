extends SceneTree
## RF04 (15/12/2026, docs/PLAN_REACTIVIDAD_2026-12-14.md): resolver el impacto POR PARTE, solo donde cambia el resultado. Sin ventana:
##   godot --headless --fixed-fps 30 --path . --script res://herramientas/prueba_rf04_partes.gd
## Primer uso: cuenco (contenido / recipiente). Segundo uso: molino (palas / eje). Controles del plan: un área que toca dos partes consume una vez; sin pedir
## partes la pieza hace lo de siempre; un efecto de superficie se ve aunque no sea la reacción principal.

const FUEGO := preload("res://nucleo/fire_rune.tres")
const AGUA := preload("res://nucleo/water_rune.tres")

var _fallos: int = 0
var _fx: Vfx3D = null
var _mundo: Node3D = null


func _ok(nombre: String, bien: bool, info: String = "") -> void:
	print(("OK    " if bien else "FALLO ") + nombre + "  " + info)
	if not bien:
		_fallos += 1


func _cuenco(x: int, por_partes: bool) -> Reactivo3D:
	var r := Reactivo3D.new()
	if por_partes:
		r.papeles = PackedStringArray(["+por_partes"])
	var c := Vector2i(x, 4)
	r.preparar("cuenco", c, "", _fx, null)
	r.position = Terreno3D.centro_de(c, 0.0)
	_mundo.add_child(r)
	return r


## Un impacto con punto conocido, como lo deja el Lanzador (`ultimo_impacto` solo vale durante el aviso).
func _dar(r: Node, runa: RuneData, punto_local: Vector3, radio: float = 0.0, hechizo: Hechizo = null) -> void:
	Lanzador3D.ultimo_impacto = (r as Node3D).to_global(punto_local)
	Reactivo3D.radio_impacto = radio
	r.call("on_spell_hit", runa, Vector3(0, 0, -1), hechizo)
	Lanzador3D.ultimo_impacto = Vector3.INF
	Reactivo3D.radio_impacto = 0.0


func _initialize() -> void:
	await process_frame
	var filas: PackedStringArray = []
	for y in range(40):
		filas.append("........................................")
	Terreno3D.mapa = filas
	Terreno3D.datos_propios = true
	Terreno3D.fuente = Terreno3D.FuenteCasillas.new()
	Terreno3D.estados.limpiar()
	_mundo = Node3D.new()
	root.add_child(_mundo)
	_fx = Vfx3D.new()
	_mundo.add_child(_fx)
	var boca := Vector3(0.0, 0.9, 0.0)          # sobre el agua
	var pared := Vector3(0.85, 0.5, 0.0)        # el costado de piedra

	# 0) Las definiciones están bien escritas (lo mismo que mira el validador).
	_ok("0 las partes del cuenco no tienen defectos", PartesReactivo.errores(Reactivo3D.PARTES_POR_TIPO["cuenco"], Reactivo3D.REACCIONES).is_empty(), str(PartesReactivo.errores(Reactivo3D.PARTES_POR_TIPO["cuenco"], Reactivo3D.REACCIONES)))
	_ok("0 las partes del molino no tienen defectos", PartesReactivo.errores(Molino3D.PARTES).is_empty())
	var rota: Array = [{"id": "a", "cajas": []}, {"id": "a", "cajas": [[Vector3.ZERO, Vector3(1, 0, 1)]], "cambia": {"vaporiza": "evapora"}}]
	_ok("0 una definición rota se detecta (sin cajas, id repetido, lado nulo, reacción desconocida)", PartesReactivo.errores(rota, Reactivo3D.REACCIONES).size() == 4, str(PartesReactivo.errores(rota, Reactivo3D.REACCIONES)))

	# 1) Control: un cuenco SIN partes hace lo de siempre dé donde dé el fuego (el calor revienta el agua).
	var normal := _cuenco(4, false)
	await process_frame
	_ok("1 de serie el cuenco no tiene partes", normal.partes().is_empty() and (normal.inspeccion()["partes"] as PackedStringArray).is_empty())
	_dar(normal, FUEGO, pared)
	_ok("1 sin partes, el fuego en la pared revienta el agua igual", not bool(normal.get("_lleno_agua")) and normal.ultima_parte == "", "lleno %s" % normal.get("_lleno_agua"))

	# 2) Con partes: el fuego en la PARED calienta la piedra y deja el agua; en la BOCA la revienta.
	var c := _cuenco(8, true)
	await process_frame
	_ok("2 con +por_partes el inspector enseña las dos partes", Array(c.inspeccion()["partes"]) == ["contenido", "recipiente"], str(c.inspeccion()["partes"]))
	_dar(c, FUEGO, pared)
	_ok("2 fuego en el recipiente: el agua sigue", bool(c.get("_lleno_agua")) and c.ultima_parte == "recipiente", "parte «%s»" % c.ultima_parte)
	_ok("2 y la piedra queda caliente (efecto de superficie visible)", float(c.get("_caliente_s")) > 0.0, "%.1f s" % float(c.get("_caliente_s")))
	await physics_frame
	_dar(c, FUEGO, boca)
	_ok("2 fuego en el contenido: revienta el agua", not bool(c.get("_lleno_agua")) and c.ultima_parte == "contenido", "parte «%s»" % c.ultima_parte)
	await physics_frame
	_dar(c, AGUA, pared)
	_ok("2 el agua lo vuelve a llenar dé donde dé (la parte no cambia lo que no decide)", bool(c.get("_lleno_agua")), "parte «%s»" % c.ultima_parte)

	# 3) Un área que toca las DOS partes se resuelve en una (la de más prioridad) y consume una vez.
	var d := _cuenco(12, true)
	await process_frame
	var vapores: Array = [0]
	d.connect("activado", func(_a: Variant = null, _b: Variant = null) -> void: vapores[0] += 1)
	var tocadas: PackedStringArray = PartesReactivo.tocadas(Reactivo3D.PARTES_POR_TIPO["cuenco"], pared, 0.6)
	_ok("3 un área de 0,6 u en la pared toca las dos partes", Array(tocadas) == ["contenido", "recipiente"], str(tocadas))
	_dar(d, FUEGO, pared, 0.6)
	_ok("3 se resuelve en el contenido y revienta UNA vez", d.ultima_parte == "contenido" and not bool(d.get("_lleno_agua")) and int(d.impactos_por_parte.get("contenido", 0)) == 1 and not d.impactos_por_parte.has("recipiente"), str(d.impactos_por_parte))

	# 4) Dos avisos del MISMO impacto (mismo hechizo, mismo paso físico): el segundo se descarta. En otro paso, cuenta.
	var e := _cuenco(16, true)
	await process_frame
	var h := Hechizo.new()
	_dar(e, FUEGO, pared, 0.0, h)
	_dar(e, FUEGO, boca, 0.0, h)
	_ok("4 el segundo aviso del mismo impacto no se aplica", bool(e.get("_lleno_agua")) and e.impactos_descartados == 1 and e.ultima_parte == "recipiente", "descartados %d" % e.impactos_descartados)
	await physics_frame
	await physics_frame
	_dar(e, FUEGO, boca, 0.0, h)
	# (un Hechizo vacío no lleva materia: no revienta nada; aquí solo se mira que el aviso ENTRA y se resuelve en su parte)
	_ok("4 en otro paso físico es otro impacto", e.impactos_descartados == 1 and e.ultima_parte == "contenido" and int(e.impactos_por_parte.get("contenido", 0)) == 1, str(e.impactos_por_parte))

	# 5) Sin punto conocido (una regla del mapa, un contagio): lo de siempre.
	var f := _cuenco(20, true)
	await process_frame
	f.on_spell_hit(FUEGO, Vector3.ZERO)
	_ok("5 sin punto de impacto no se resuelve parte y reacciona como siempre", not bool(f.get("_lleno_agua")) and f.ultima_parte == "")

	# 6) Una pieza SIN partes definidas con el papel puesto no cambia (el papel solo cuenta donde hay partes).
	var seto := Reactivo3D.new()
	seto.papeles = PackedStringArray(["+por_partes"])
	seto.preparar("seto", Vector2i(24, 4), "", _fx, null)
	seto.position = Terreno3D.centro_de(Vector2i(24, 4), 0.0)
	_mundo.add_child(seto)
	await process_frame
	_dar(seto, FUEGO, Vector3(0, 0.5, 0))
	_ok("6 un seto con +por_partes arde como siempre", seto.partes().is_empty() and seto.is_lit, str(seto.is_lit))

	# 7) Segundo uso: el molino. Sin partes, el agua empuja dé donde dé; con partes, en el eje no empuja y en las palas sí.
	var m0 := Molino3D.new()
	m0.preparar(Vector2i(4, 12), 0.3, true)
	root.add_child(m0)
	var m1 := Molino3D.new()
	m1.partes = true
	m1.preparar(Vector2i(4, 20), 0.3, true)
	root.add_child(m1)
	await process_frame
	var cy: float = float(m1.get("_cy"))
	var en_eje := Vector3(0.62, cy, 0.0)
	var en_pala := Vector3(0.0, cy - 0.6, 0.0)
	_ok("7 la parte se lee bien: eje y palas", m1.parte_en(m1.to_global(en_eje)) == "eje" and m1.parte_en(m1.to_global(en_pala)) == "palas", "%s · %s" % [m1.parte_en(m1.to_global(en_eje)), m1.parte_en(m1.to_global(en_pala))])
	_dar(m0, AGUA, en_eje)
	for i in range(10):
		await physics_frame
	_ok("7 sin partes, el agua en el eje empuja como siempre", absf(m0.velocidad) > 0.3, "ω %.2f" % m0.velocidad)
	_dar(m1, AGUA, en_eje)
	for i in range(10):
		await physics_frame
	_ok("7 con partes, el agua en el eje no empuja", absf(m1.velocidad) < 0.05 and m1.golpes_eje == 1 and m1.ultima_parte == "eje", "ω %.2f" % m1.velocidad)
	_dar(m1, AGUA, en_pala)
	for i in range(10):
		await physics_frame
	_ok("7 con partes, el agua en las palas empuja", absf(m1.velocidad) > 0.3 and m1.ultima_parte == "palas", "ω %.2f" % m1.velocidad)
	# El molino girado (eje norte-sur): el marco gira con él.
	var m2 := Molino3D.new()
	m2.partes = true
	m2.preparar(Vector2i(4, 28), 0.3, false)
	root.add_child(m2)
	await process_frame
	var cy2: float = float(m2.get("_cy"))
	_ok("7 con el molino girado el eje va en el otro sentido", m2.parte_en(m2.to_global(Vector3(0.0, cy2, 0.62))) == "eje" and m2.parte_en(m2.to_global(Vector3(0.62, cy2 - 0.5, 0.0))) == "palas",
		"%s · %s" % [m2.parte_en(m2.to_global(Vector3(0.0, cy2, 0.62))), m2.parte_en(m2.to_global(Vector3(0.62, cy2 - 0.5, 0.0)))])

	Terreno3D.estados.limpiar()
	print("FALLOS: %d" % _fallos)
	quit(1 if _fallos > 0 else 0)
