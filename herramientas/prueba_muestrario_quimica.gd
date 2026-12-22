extends "res://herramientas/escenario_base.gd"
## 21/12/2026 (y 22/12, el agua): los quince sellos «q_» del muestrario (química del entorno) EN EL MAPA DE VERDAD y con SU demostración automática: lo mismo que ve Pablo al llegar a cada uno con
## tools\probar_muestrario_reactivos.cmd quimica. Los hechizos los lanza el Lanzador3D (no se llama a `on_spell_hit` a mano).
##   godot --headless --fixed-fps 30 --path . --script res://herramientas/prueba_muestrario_quimica.gd -- solo=q_
## Con ventana y `-- solo=q_ fotos=<carpeta>` guarda una foto de cada sello en su momento.

const ESCENA: String = "res://escenas/PruebaMuestrarioReactivos.tscn"
var _rev: Node = null
var _z: Puzle3D = null


func _nodo(id: String) -> Node:
	var p: Puzle3D.Pieza = _z._piezas.get(id, null)
	return p.nodo if p != null else null


## Lo que hay en la casilla (x, y) del sello actual (setos y troncos puestos por letra).
func _en(x: int, y: int) -> Reactivo3D:
	var c: Vector2i = (_rev.piezas[_rev.actual]["origen"] as Vector2i) + Vector2i(x, y)
	for n in get_nodes_in_group(Reactivo3D.GRUPO_REACTIVO):
		if is_instance_valid(n) and n is Reactivo3D and not n.is_queued_for_deletion() and (n as Reactivo3D).celda == c:
			return n
	return null


func _ha_ardido(o: Variant) -> bool:
	return not is_instance_valid(o) or (o as Reactivo3D).estado != Reactivo3D.EstadoObj.SANO


func _foto(nombre: String) -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("fotos=") and DisplayServer.get_name() != "headless":
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png(a.trim_prefix("fotos=") + "/" + nombre + ".png")


func _ir(id: String) -> bool:
	for i in _rev.piezas.size():
		if String(_rev.piezas[i]["id"]) == id:
			_rev.demo_activa = true
			_rev.ir_a(i)
			return true
	return false


## Espera hasta que `cond` se cumpla; devuelve si llegó.
func _hasta(cond: Callable, tope: float) -> bool:
	var t0: float = reloj.t
	while reloj.t - t0 < tope:
		if bool(cond.call()):
			return true
		await process_frame
	return bool(cond.call())


func _escenario() -> void:
	Engine.set_meta("revision_solo", "q_")
	Flags.nuevo()
	Estado.nuevo()
	const REV = preload("res://escenas/revision_reactivos.gd")
	REV.ruta_de_prueba = "user://prueba_muestrario_quimica.json"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(REV.ruta_de_prueba))
	await cargar(ESCENA, false, 3000)
	_z = maqueta.get_node_or_null("Puzles") as Puzle3D
	for n in maqueta.find_children("*", "", true, false):
		if n.get_script() == REV:
			_rev = n
	_ok("0 están el muestrario y su revisión", _z != null and _rev != null)
	if _z == null or _rev == null:
		return
	await _hasta(func() -> bool: return _z.listo and _rev._listo, 60.0)
	_ok("0 con «solo=q_» la revisión enseña los quince sellos de química", _rev.piezas.size() == 15, str(_rev.piezas.size()))

	_ir("q_gas_mecha")
	var lejos: Reactivo3D = _en(5, 3)
	var nube: NubeVeneno3D = _nodo("q_gas_mecha") as NubeVeneno3D
	_ok("1 hay nube y arbusto al otro lado", lejos != null and nube != null)
	var prendio: bool = await _hasta(func() -> bool: return not is_instance_valid(nube) or nube.ardiendo, 14.0)
	await avanzar_s(0.5)
	await _foto("gas")
	_ok("1 la llama del arbusto prende el gas", prendio)
	_ok("1 y el gas la lleva al arbusto del otro lado", await _hasta(func() -> bool: return _ha_ardido(lejos), 5.0))

	_ir("q_explosion")
	var ba: Barril3D = _nodo("q_explosion") as Barril3D
	var tr: Reactivo3D = _en(4, 3)
	var se: Reactivo3D = _en(3, 2)
	_ok("2 el barril explota", await _hasta(func() -> bool: return ba.explotado, 12.0))
	await avanzar_s(0.7)
	await _foto("explosion")
	_ok("2 y prende el tronco y el arbusto", _ha_ardido(tr) and _ha_ardido(se))

	_ir("q_cadena_cortada")
	var b1: Barril3D = _nodo("q_cadena_cortada") as Barril3D
	var b2: Barril3D = _nodo("q_cadena_cortada_b") as Barril3D
	_ok("3 el riego moja el barril de la derecha", await _hasta(func() -> bool: return b2.mojado_s > 0.0, 12.0))
	await avanzar_s(0.3)
	await _foto("barril_mojado")
	_ok("3 el de la izquierda explota", await _hasta(func() -> bool: return b1.explotado, 14.0))
	await avanzar_s(3.0)
	_ok("3 el mojado no", not b2.explotado and not b2.encendido)

	_ir("q_choque_muro")
	var m: MuroAgrietado3D = _nodo("q_choque_muro") as MuroAgrietado3D
	_ok("4 el fuego pone al rojo el muro", await _hasta(func() -> bool: return m.caliente, 12.0))
	await avanzar_s(0.8)
	await _foto("muro_al_rojo")
	_ok("4 y el agua lo parte", await _hasta(func() -> bool: return m.roto_ya, 10.0))
	await avanzar_s(0.3)
	await _foto("muro_partido")

	_ir("q_choque_tinaja")
	var mt: MuroAgrietado3D = _nodo("q_choque_tinaja") as MuroAgrietado3D
	_ok("5 el agua de la tinaja parte el muro al rojo", await _hasta(func() -> bool: return mt.roto_ya, 16.0))

	_ir("q_cortafuegos")
	var sc: Reactivo3D = _en(3, 3)
	var s2: Reactivo3D = _en(2, 3)
	var s4: Reactivo3D = _en(4, 3)
	_ok("6 el riego moja el arbusto del centro", await _hasta(func() -> bool: return sc.esta_mojado(), 12.0))
	await avanzar_s(0.3)
	await _foto("seto_regado")
	_ok("6 el fuego llega al de al lado", await _hasta(func() -> bool: return _ha_ardido(s2), 12.0))
	await avanzar_s(1.0)
	await _foto("cortafuegos")
	await avanzar_s(6.0)
	_ok("6 y no pasa del regado", not _ha_ardido(sc) and not _ha_ardido(s4))

	_ir("q_tronco_astillado")
	var ti: Reactivo3D = _en(1, 3)
	var td: Reactivo3D = _en(5, 3)
	_ok("7 la tierra astilla el tronco", await _hasta(func() -> bool: return ti.astillado, 12.0))
	await avanzar_s(0.3)
	await _foto("tronco_astillado")
	_ok("7 el astillado se consume", await _hasta(func() -> bool: return not is_instance_valid(ti) or ti.estado == Reactivo3D.EstadoObj.CONSUMIDO, 12.0))
	_ok("7 y el entero también arde", await _hasta(func() -> bool: return _ha_ardido(td), 10.0))

	_ir("q_incendio")
	var seta: Recolectable3D = _nodo("q_incendio_s") as Recolectable3D
	var ramas: Recolectable3D = _nodo("q_incendio_r") as Recolectable3D
	var caja: Rompible3D = _nodo("q_incendio_c") as Rompible3D
	_ok("8 el arbusto que arde prende la caja", await _hasta(func() -> bool: return caja.ardiendo or caja.quemada, 14.0))
	await avanzar_s(0.6)
	await _foto("incendio")
	_ok("8 asa la seta y hace carbón de las ramas", await _hasta(func() -> bool: return seta.objeto == "seta_asada" and ramas.objeto == "carbon", 4.0), "%s, %s" % [seta.objeto, ramas.objeto])
	await avanzar_s(4.0)
	await _foto("incendio_despues")

	_ir("q_resina_rio")
	var orilla: Reactivo3D = _nodo("q_resina_rio_b") as Reactivo3D
	var arb: Reactivo3D = _en(0, 2)
	_ok("9 el jarrón de resina tirado al río deja una mancha ardiendo", await _hasta(func() -> bool: return not get_nodes_in_group("mancha_resina").is_empty(), 16.0))
	await avanzar_s(0.8)
	_ok("9 en medio del río aún no llega a la otra orilla", not orilla.is_lit)
	await _foto("resina_flota")
	_ok("9 empujada con agua, enciende el brasero y el arbusto de enfrente", await _hasta(func() -> bool: return orilla.is_lit and _ha_ardido(arb), 12.0), "brasero %s" % orilla.is_lit)
	await _foto("resina_orilla")

	_ir("q_inundacion")
	var bi: Reactivo3D = _nodo("q_inundacion") as Reactivo3D
	var ai: Reactivo3D = _en(5, 5)
	await avanzar_s(1.0)
	_ok("10 el brasero empieza encendido", bi.is_lit)
	_ok("10 la inundación lo apaga", await _hasta(func() -> bool: return not bi.is_lit, 22.0))
	await _foto("inundacion")
	_ok("10 y empapa el arbusto", await _hasta(func() -> bool: return ai.esta_mojado(), 10.0))

	_ir("q_apagar")
	var r1: Recolectable3D = _nodo("q_apagar") as Recolectable3D
	var r2: Recolectable3D = _nodo("q_apagar_b") as Recolectable3D
	var cj: Rompible3D = _nodo("q_apagar_c") as Rompible3D
	_ok("11 las ramas arden", await _hasta(func() -> bool: return r1.arde_t > 0.0, 10.0))
	_ok("11 el agua las apaga antes de tiempo", await _hasta(func() -> bool: return r1.arde_t <= 0.0, 2.8))
	await _hasta(func() -> bool: return r2.arde_t > 0.0, 8.0)
	_ok("11 y la tierra las otras", await _hasta(func() -> bool: return r2.arde_t <= 0.0 and r2.objeto == "carbon", 2.8))
	_ok("11 la caja prende", await _hasta(func() -> bool: return cj.ardiendo, 10.0))
	_ok("11 y regada se salva", await _hasta(func() -> bool: return not cj.ardiendo, 3.0) and not cj.roto_ya)
	await avanzar_s(0.3)
	await _foto("caja_salvada")

	_ir("q_gas_lavado")
	var nu: NubeVeneno3D = _nodo("q_gas_lavado") as NubeVeneno3D
	_ok("12 el agua se lleva la nube", await _hasta(func() -> bool: return not is_instance_valid(nu), 12.0))

	_ir("q_bejin")
	var j1: Recolectable3D = _nodo("q_bejin") as Recolectable3D
	var j2: Recolectable3D = _nodo("q_bejin_b") as Recolectable3D
	_ok("13 el fuego revienta el bejín", await _hasta(func() -> bool: return j1.estallidos == 1, 12.0))
	await avanzar_s(0.8)
	await _foto("bejin")
	_ok("13 y la tierra el otro", await _hasta(func() -> bool: return j2.estallidos == 1, 12.0))

	_ir("q_vapor")
	var bv: Reactivo3D = _nodo("q_vapor") as Reactivo3D
	var cv: Vector2i = Terreno3D.celda_de(bv.global_position)
	_ok("14 el agua apaga el brasero y deja vapor alrededor", await _hasta(func() -> bool: return not bv.is_lit and Terreno3D.estados.tiene(cv + Vector2i(1, 0), EstadosSuelo3D.VAPOR), 12.0))
	await avanzar_s(0.9)
	await _foto("vapor")

	_ir("q_llama_seca")
	var se1: Reactivo3D = _en(2, 3)
	var se2: Reactivo3D = _en(6, 3)
	_ok("15 los dos arbustos se mojan", await _hasta(func() -> bool: return se2.esta_mojado(), 14.0))
	_ok("15 el del brasero se seca y el otro sigue mojado", await _hasta(func() -> bool: return not se1.esta_mojado(), 6.0) and se2.esta_mojado())
	await _foto("llama_seca")
