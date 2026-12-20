extends "res://herramientas/escenario_base.gd"
## 20/12/2026 · F4 DE LA TIERRA: EL PESO (tanda tierra_identidad, láminas 5 y 6, aceptadas por Pablo). En las salas 7 y 8 del nivel PtTierra:
##   1 · ascensor sin peso: la jugadora en la plataforma no llega a la cornisa (+1);
##   2 · la piedra de la tierra sola que cae en el plato se queda y pesa 1: la plataforma sube con la jugadora y la cornisa se pisa;
##   3 · la piedra se deshace (12 s) y la plataforma baja sola, con la jugadora, hasta el suelo (nunca se para a medias);
##   4 · balanza nivelada: una piedra no abre; dos (= la pesa fija de 2) abren la reja; tres la cierran.
##   godot --headless --fixed-fps 30 --path . --script res://herramientas/prueba_tierra_peso.gd

const RUTA: String = "res://escenas/PruebaPtTierra.tscn"


func _todos(n: Node, clase: String, out: Array) -> void:
	if n.get_script() != null and (n.get_script() as Script).get_global_name() == clase:
		out.append(n)
	for h in n.get_children():
		_todos(h, clase, out)


## Lanza la tierra sola (nace la piedra) y la deja caer en la casilla `c`: la piedra se pone encima y se suelta.
func _piedra_en(c: Vector2i) -> PiedraTierra:
	lanzador.select_page(0)
	lanzador.clear_sequence()
	lanzador.place_element("tierra")
	lanzador.cooldown_left[0] = 0.0
	lanzador.tinta.actual = 100.0
	lanzador.lanzar_pagina_ya(0, jugador.position, Vector3(0, 0, 1))
	await avanzar(2)
	var p: PiedraTierra = lanzador.piedra_tierra()
	if p == null:
		return null
	p.global_position = Terreno3D.centro_de(c, Terreno3D.y_pies(c) + 1.0)
	p.jugador = null
	p.soltar()
	await avanzar_s(0.6)
	return p


func _escenario() -> void:
	Flags.nuevo()
	Estado.nuevo()
	await cargar(RUTA)
	Repertoire.unlock_element("tierra")
	Repertoire.activate_all()
	if lanzador == null or jugador == null:
		_ok("escena preparada", false)
		return
	lanzador.lanzamiento_inteligente = false
	(jugador as Jugador3D).vida = 100000.0
	await avanzar_s(3.0)
	var ascs: Array = []
	_todos(get_root(), "PlataformaContrapeso3D", ascs)
	var cols: Array = []
	_todos(get_root(), "PesoColgante3D", cols)
	var bz: PesoColgante3D = null
	for c in cols:
		if (c as PesoColgante3D).justa > 0.0:
			bz = c
	_ok("0 PtTierra trae el ascensor y la balanza nivelada", ascs.size() == 1 and bz != null, "%d ascensores · balanza %s" % [ascs.size(), str(bz != null)])
	if ascs.is_empty() or bz == null:
		return
	var asc: PlataformaContrapeso3D = ascs[0]
	var j: Jugador3D = jugador as Jugador3D
	var corn: Vector2i = asc.celda + Vector2i(0, -1)

	# --- 1 · sin peso no se llega a la cornisa ---
	colocar_jugador(asc.celda)
	await avanzar_s(0.5)
	var y_suelo: float = j.position.y
	_ok("1.1 la cornisa está a +1 y la plataforma, abajo", Terreno3D.altura_en(corn) == 1 and asc.en_el_suelo and absf(y_suelo - asc.cota()) < 0.05, "altura %d · y %.2f / cota %.2f" % [Terreno3D.altura_en(corn), y_suelo, asc.cota()])
	_ok("1.2 desde abajo no se entra en la cornisa", not j._puede_estar_centro(Terreno3D.centro_de(corn, j.position.y)))

	# --- 2 · la piedra en el plato: sube con la jugadora ---
	var p: PiedraTierra = await _piedra_en(asc.plato)
	_ok("2.1 la piedra se queda en el plato y pesa 1", p != null and is_instance_valid(p) and p.estado == PiedraTierra.Estado.POSADA and asc.carga == 1.0, "carga %.1f" % asc.carga)
	await avanzar_s(2.0)
	var y_corn: float = Terreno3D.y_pies(corn)
	_ok("2.2 la plataforma sube a la cornisa con la jugadora encima", asc.en_lo_alto and absf(asc.cota() - y_corn) < 0.02 and absf(j.position.y - y_corn) < 0.05, "cota %.2f · jugadora %.2f · cornisa %.2f" % [asc.cota(), j.position.y, y_corn])
	_ok("2.3 arriba, la cornisa se pisa", j._puede_estar_centro(Terreno3D.centro_de(corn, j.position.y)))
	var pp: Vector3 = p.global_position if is_instance_valid(p) else Vector3.ZERO
	_ok("2.4 la piedra baja con el plato", is_instance_valid(p) and pp.y < Terreno3D.y_pies(asc.plato) + PiedraTierra.TAMANO_U * 0.45, "y %.2f" % pp.y)

	# --- 3 · se deshace y baja sola ---
	var medio_visto: bool = false
	var t: float = 0.0
	while t < 16.0 and not asc.en_el_suelo:
		await avanzar(3)
		t += 0.1
		if not asc.en_lo_alto and not asc.en_el_suelo and absf(j.position.y - asc.cota()) > 0.12:
			medio_visto = true
	_ok("3.1 la piedra se deshace y la plataforma vuelve al suelo", not is_instance_valid(p) and asc.en_el_suelo, "%.1f s" % t)
	_ok("3.2 la jugadora baja pegada a la tabla", not medio_visto and absf(j.position.y - y_suelo) < 0.05, "y %.2f" % j.position.y)

	# --- 4 · balanza: contar ---
	colocar_jugador(bz.celda + Vector2i(0, 1))
	await avanzar_s(0.5)
	await _piedra_en(bz.celda)
	await avanzar_s(1.0)
	_ok("4.1 con una piedra la balanza no se nivela", not bz.equilibrada, "%.1f / %.1f" % [bz.carga, bz.carga_otra])
	await _piedra_en(bz.celda)
	await avanzar_s(1.0)
	_ok("4.2 con dos (= la pesa de 2) se nivela", bz.equilibrada, "%.1f / %.1f" % [bz.carga, bz.carga_otra])
	await _piedra_en(bz.celda)
	await avanzar_s(1.0)
	_ok("4.3 con tres se pasa", not bz.equilibrada, "%.1f / %.1f" % [bz.carga, bz.carga_otra])
