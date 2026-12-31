extends "res://herramientas/escenario_base.gd"
## MEDIDA (31/12/2026): ¿sigue siendo vencible un guerrero con el chamán protector? Sala real, jugadora en la 2,2 sin moverse; cuando el guerrero vigilado la tiene a tiro (≤ 5 u) le lanza una flecha
## de verdad (`Lanzador3D.lanzar_ahora`) cada CADA s, siempre al mismo, hasta que cae (tope TOPE s). Tres casos (guardia apagada, encendida, chamán muerto), agua y fuego, tres semillas.
## Dos variantes: la sala tal cual (llevan tapadera de madera y le tira de frente) y con la tapadera quitada (como pegarle por el flanco).
##   godot --headless --fixed-fps 30 --path . --script res://herramientas/medir_chaman_guardia.gd

const RUTA_SALA: String = "res://escenas/PruebaSalaChaman.tscn"
const CADA: float = 1.2
const TOPE: float = 30.0


func _disparar(j: Jugador3D, el: String, a: Vector3) -> void:
	lanzador.select_page(0)
	lanzador.clear_sequence()
	lanzador.place_element(el)
	lanzador.place_sigil("flecha")
	lanzador.cooldown_left[0] = 0.0
	if lanzador.tinta != null:
		lanzador.tinta.rellenar_barra()
	lanzador.cast_page(0)
	var prep: Dictionary = lanzador._preparado
	lanzador._salir_modo(true)
	lanzador._preparado = {}
	var dir: Vector3 = a - j.position
	dir.y = 0.0
	lanzador.lanzar_ahora(prep, j.position, dir.normalized())


func _caso(el: String, caso: String, semilla: int, tapadera: bool) -> void:
	if maqueta != null:
		maqueta.queue_free()
		await avanzar(5)
	seed(semilla)
	Flags.nuevo()
	Estado.nuevo()
	Chaman3D.GUARDIA_RAPIDA = caso != "apagada"
	await cargar(RUTA_SALA, true)
	Repertoire.activate_all()
	await avanzar(3)
	var j: Jugador3D = jugador as Jugador3D
	var z: Puzle3D = maqueta.get_node_or_null("Puzles") as Puzle3D
	var ch: Chaman3D = z.nodo("chaman_a") as Chaman3D
	var gs: Array = []
	for n in get_nodes_in_group("combate3d"):
		if n is Combate3D and not (n is Chaman3D):
			gs.append(n)
	if not tapadera:
		for n in gs:
			var t: Combate3D = n
			if t.escudo != null and is_instance_valid(t.escudo):
				t.escudo.queue_free()
				t.escudo = null
	if caso == "muerto":
		ch.receive_damage(1000.0)
	var c := Vector2i(2, 2)
	var p := Vector3((float(c.x) + 0.5) * Terreno3D.casilla, Terreno3D.y_pies(c), (float(c.y) + 0.5) * Terreno3D.casilla)
	j.pj.position = p
	j.position = p
	var g: Combate3D = gs[0]
	var t0: float = reloj.t
	var vivo: bool = caso != "muerto"
	var hojas: Array = [0, 0, 0]                    # escudos del ritual, hojas puestas, hojas empezadas
	while reloj.t - t0 < 40.0 and g._dist(j.position) > 5.0:
		await process_frame
		j.vida = 100000.0
	var llego: float = reloj.t - t0
	var ini: float = reloj.t
	var tiro: float = 0.0
	var tiros: int = 0
	var absorbido: float = 0.0
	var vistos: Dictionary = {}
	while reloj.t - ini < TOPE and is_instance_valid(g) and not g.muerto:
		if reloj.t - ini >= tiro:
			tiro += CADA
			tiros += 1
			_disparar(j, el, g.position)
		await process_frame
		j.vida = 100000.0
		j._empuje = Vector3.ZERO
		j.position = p
		j.pj.position = p
		if is_instance_valid(g) and g.escudo_natural != null and is_instance_valid(g.escudo_natural):
			vistos[g.escudo_natural] = [g.escudo_natural.absorbidos, g.escudo_natural.estado]
	if vivo and is_instance_valid(ch):
		hojas = [ch.escudos_dados, ch.guardias_puestas, ch.guardias]
	for e in vistos:
		absorbido += float(e.absorbidos) if is_instance_valid(e) else float(vistos[e][0])
	var cae: bool = not is_instance_valid(g) or g.muerto
	print("MEDIDA %s | %s | semilla %d | %s | tiros %d | vida %.1f | escudos %d (absorben %.1f) | ritual %d guardia %d/%d | llega %.1f s" % [el + (" con tapadera" if tapadera else " sin tapadera"), caso, semilla,
		("%.1f s" % (reloj.t - ini)) if cae else "NO CAE", tiros, g.health if is_instance_valid(g) else 0.0, vistos.size(), absorbido, hojas[0], hojas[1], hojas[2], llego])


func _escenario() -> void:
	for tapadera in [true, false]:
		for el in ["agua", "fuego"]:
			for caso in ["apagada", "encendida", "muerto"]:
				for semilla in [1, 2, 3]:
					await _caso(el, caso, semilla, tapadera)
	Chaman3D.GUARDIA_RAPIDA = true
