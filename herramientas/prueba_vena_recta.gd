extends "res://herramientas/escenario_base.gd"
## LA VENA RECTA (10/12/2026): la sala del haz, segundo lugar único de la Cueva de Terra Fina. Piezas `vena` (objetos/vena_savia_3d.gd) y `tintero` (objetos/tintero_savia_3d.gd),
## la fila de nueve raíces con `rebrota=` + `ventana=3` y el mapa mundo/datos_nivel/mapas/SalaVenaRecta.txt. Headless:
##   godot --headless --fixed-fps 30 --path . --script res://herramientas/prueba_vena_recta.gd
## 1 · La escena escenas/PruebaSalaVenaRecta.tscn monta sin avisos de Puzle3D; están la vena, el tintero y la jugadora entra por el sur.
## 2 · La vena nace seca; `llenar` la llena en ~1,2 s y emite `llena`; no tiene colisión y no se repite.
## 3 · E junto al tintero llena la vena y el tintero y da el glifo UNA vez (el libro lo gana; con el glifo ya conocido no se duplica); la flag `abierto` queda puesta.
## 4 · Las nueve raíces son una familia con `ventana=3`; prender solo algunas las hace rebrotar; prender las nueve en menos de 3 s las consume y deja libre la boca norte.
## 5 · La ventana de los demás setos no cambia (1 s): el defecto y una línea sin `ventana=`.

const RUTA: String = "res://escenas/PruebaSalaVenaRecta.tscn"
const GLIFO: String = "haz"          # 10/12/2026: ᛁ partida; el tintero da el haz (la línea horizontal)

var _z: Puzle3D = null


func _escenario() -> void:
	Flags.nuevo()
	await cargar(RUTA, false)
	if maqueta == null or jugador == null:
		return
	await avanzar(20)
	_z = maqueta.get_node_or_null("Puzles") as Puzle3D
	_ok("1 Puzle3D está y no avisa de nada", _z != null and _z.avisos.is_empty(), str(_z.avisos) if _z != null else "sin Puzle3D")
	if _z == null:
		return
	var vena: VenaSavia3D = _z.nodo("vena") as VenaSavia3D
	var tintero: TinteroSavia3D = _z.nodo("tintero") as TinteroSavia3D
	_ok("1 existen la vena y el tintero", vena != null and tintero != null)
	if vena == null or tintero == null:
		return
	_ok("1 la jugadora entra por el sur, cerca del este (13,8)", celda_jugador() == Vector2i(13, 8), str(celda_jugador()))
	_ok("1 el tintero apunta a la vena y pide la línea", tintero.vena == vena and tintero.glifo == GLIFO, "glifo %s" % tintero.glifo)
	_ok("1 hay un tintero sólido y la vena no tiene cuerpos (se pisa)", tintero.find_children("*", "StaticBody3D", true, false).size() == 1 and vena.find_children("*", "CollisionObject3D", true, false).is_empty())
	var s: float = Terreno3D.casilla
	_ok("1 la vena corre de la casilla (2,4) hacia el este, 12 casillas, y acaba contra el tintero (14,4)", vena.celda == Vector2i(2, 4) and vena.largo == 12 and vena.dir == "e"
		and is_equal_approx(vena.position.x, 2.0 * s) and is_equal_approx(tintero.position.x, 14.5 * s) and is_equal_approx(vena.position.x + 12.0 * s, 14.0 * s),
		"vena x %.2f largo %d · tintero x %.2f" % [vena.position.x, vena.largo, tintero.position.x])

	# 2 · La vena sola
	_ok("2 nace seca", not vena.llena_ya and not vena.corriendo and not bool(_z.cumple_expr(_z_expr("vena.llena"))))
	var llegadas: Array = [0]
	vena.llena.connect(func() -> void: llegadas[0] += 1)
	_ok("2 `llenar` echa a correr la savia", vena.llenar() and vena.corriendo)
	_ok("2 pedirlo otra vez, corriendo, no hace nada", not vena.llenar())
	var t0: float = reloj.t
	while reloj.t - t0 < 3.0 and llegadas[0] == 0:
		await avanzar(1)
	var tarda: float = reloj.t - t0
	_ok("2 la savia llega al final en ~1,2 s y avisa UNA vez", llegadas[0] == 1 and vena.llena_ya and tarda >= 1.1 and tarda <= 1.5, "%.2f s, %d avisos" % [tarda, llegadas[0]])
	_ok("2 la condición `vena.llena` del mapa se cumple y `llenar` ya llena no repite el aviso", bool(_z.cumple_expr(_z_expr("vena.llena"))) and not vena.llenar())
	await avanzar(5)
	_ok("2 una vez llena sigue encendida (luces y latido) y no vuelve a avisar", llegadas[0] == 1 and (vena.get_node("Luz0") as OmniLight3D).light_energy > 0.1)

	# 3 · El tintero (se reinicia la vena: una nueva, seca, en la misma sala, para probar el camino completo por E)
	vena.queue_free()
	await avanzar(2)
	var vena2 := VenaSavia3D.new()
	vena2.name = "Vena2"
	vena2.preparar(Vector2i(2, 4), 12, "e", false)
	_z._contenedor().add_child(vena2)
	tintero.vena = vena2
	Repertoire.lock_sigil(GLIFO)
	_ok("3 sin el glifo antes de usar el tintero", not Repertoire.sigil_active(GLIFO))
	colocar_jugador(Vector2i(13, 4))
	await avanzar_s(0.3)
	var escritos: Array = [0]
	tintero.escrito.connect(func() -> void: escritos[0] += 1)
	var llenos: Array = [0]
	tintero.lleno.connect(func() -> void: llenos[0] += 1)
	_tecla(KEY_E, true)
	await avanzar(2)
	_tecla(KEY_E, false)
	await avanzar(2)
	_ok("3 E junto al tintero pide la vena (corre) y el tintero espera", tintero.pidiendo and (vena2.corriendo or vena2.llena_ya) and not tintero.esta_lleno)
	var t1: float = reloj.t
	while reloj.t - t1 < 4.0 and not tintero.esta_lleno:
		await avanzar(1)
	_ok("3 la vena llega y entonces el tintero se llena (≈1,2 + 1 s)", vena2.llena_ya and tintero.esta_lleno and llenos[0] == 1, "%.2f s" % (reloj.t - t1))
	# La ceremonia del cofre sin cofre: escribe la runa y entrega (`recompensa_lista`) ~8 s después.
	var t2: float = reloj.t
	while reloj.t - t2 < 20.0 and escritos[0] == 0:
		await avanzar(1)
	_ok("3 la ceremonia entrega: `escrito` UNA vez y el glifo es nuevo en el libro", escritos[0] == 1 and tintero.escrito_ya and Repertoire.sigil_active(GLIFO), "%.1f s, %d escritos" % [reloj.t - t2, escritos[0]])
	var cer: CeremoniaCofre3D = tintero.secuencia
	_ok("3 se usó la ceremonia de cofre con el glifo y fue nuevo (no duplicado)", cer != null and cer.glifo == GLIFO and cer.glifo_nuevo, "glifo %s nuevo %s" % [cer.glifo if cer != null else "-", str(cer.glifo_nuevo) if cer != null else "-"])
	_ok("3 la flag `abierto` queda puesta y la global del glifo también", Flags.i().tiene("salavenarecta.tintero.escrito") and Flags.i().tiene(Puzle3D.FLAG_GLIFO_GANADO + GLIFO))
	var n_activos: int = Repertoire.active_sigils().size()
	# Una vez: E otra vez no hace nada; con el glifo ya conocido (otro tintero, el mismo glifo) no se duplica ni suma.
	_ok("3 el tintero ya escrito no vuelve a usarse", not tintero.usar())
	var otro := TinteroSavia3D.new()
	otro.name = "OtroTintero"
	otro.preparar(Vector2i(14, 6), GLIFO, "", null)
	maqueta.add_child(otro)
	await avanzar(2)
	if cer != null:
		cer.saltable = true
		cer.saltar() if cer.activa else null
	for g in get_nodes_in_group("ceremonia_cofre_activa"):
		if g is CeremoniaCofre3D and (g as CeremoniaCofre3D).esperando_input:
			(g as CeremoniaCofre3D).continuar()
	await avanzar_s(3.0)
	otro.usar()
	var t3: float = reloj.t
	var escritos2: Array = [0]
	otro.escrito.connect(func() -> void: escritos2[0] += 1)
	while reloj.t - t3 < 24.0 and escritos2[0] == 0:
		await avanzar(1)
	var cer2: CeremoniaCofre3D = otro.secuencia
	_ok("3 con el glifo ya conocido la ceremonia no lo duplica (ni suma otro al libro)", escritos2[0] == 1 and cer2 != null and not cer2.glifo_nuevo and Repertoire.active_sigils().size() == n_activos,
		"escritos %d · activos %d → %d" % [escritos2[0], n_activos, Repertoire.active_sigils().size()])
	otro.queue_free()

	# 4 · Las nueve raíces
	var raices: Array = []
	for i in range(1, 10):
		raices.append(_z.nodo("raiz_%d" % i))
	var todas: bool = raices.size() == 9
	for r in raices:
		todas = todas and r is Reactivo3D
	_ok("4 hay nueve raíces (setos) en la fila y=2, x=2..10", todas and (raices[0] as Reactivo3D).celda == Vector2i(2, 2) and (raices[8] as Reactivo3D).celda == Vector2i(10, 2))
	if not todas:
		return
	var misma: bool = true
	var ventana3: bool = true
	for r in raices:
		misma = misma and (r as Reactivo3D).rebrote_familia.size() == 9 and (r as Reactivo3D).rebrote_familia == (raices[0] as Reactivo3D).rebrote_familia
		ventana3 = ventana3 and is_equal_approx((r as Reactivo3D).rebrote_ventana, 3.0)
	_ok("4 las nueve son UNA familia que rebrota, con ventana 3 s", misma and ventana3)
	_ok("4 la fila tapa la boca norte (3,1): la casilla (3,2) está bloqueada y no hay rodeo por (2..10,2)", Terreno3D.bloqueada(Vector2i(3, 2)) or (raices[1] as Reactivo3D).collision_layer != 0, "bloqueada %s" % str(Terreno3D.bloqueada(Vector2i(3, 2))))
	# 4a · Solo algunas: rebrotan (y no se pasan la llama)
	var rebrotes: Array = [0]
	for r in raices:
		(r as Reactivo3D).rebrotado.connect(func(_c: Vector2i) -> void: rebrotes[0] += 1)
	for i in [6, 7, 8]:
		(raices[i] as Reactivo3D).ignite()
	await avanzar_s(1.0)
	var vecina_sana: bool = (raices[5] as Reactivo3D).estado == Reactivo3D.EstadoObj.SANO and not (raices[5] as Reactivo3D).is_lit
	_ok("4 prender solo tres: no pasan la llama a la vecina", vecina_sana)
	await avanzar_s(8.0)
	var siguen: bool = true
	for r in raices:
		siguen = siguen and is_instance_valid(r) and (r as Reactivo3D).estado == Reactivo3D.EstadoObj.SANO
	_ok("4 las tres que ardieron rebrotan y ninguna se consume", rebrotes[0] == 3 and siguen, "rebrotes %d" % rebrotes[0])
	# 4b · Prender las nueve repartidas en 2,0 s (el haz sostenido a 4 casillas/s tarda ~2,25 s): se consumen todas
	var consumidas: Array = [0]
	for r in raices:
		(r as Reactivo3D).consumido.connect(func(_c: Vector2i) -> void: consumidas[0] += 1)
	for k in range(8, -1, -1):
		(raices[k] as Reactivo3D).ignite()
		await avanzar_s(0.25)
	await avanzar_s(9.0)
	var todas_consumidas: bool = true
	for r in raices:
		todas_consumidas = todas_consumidas and (not is_instance_valid(r) or (r as Reactivo3D).estado == Reactivo3D.EstadoObj.CONSUMIDO)
	_ok("4 prendidas las nueve en menos de 3 s caen TODAS (señal `consumido` nueve veces)", todas_consumidas and consumidas[0] == 9, "consumidas %d · rebrotes %d" % [consumidas[0], rebrotes[0]])
	_ok("4 las condiciones del mapa lo ven (`raiz_1.consumido`) y la casilla (3,2) queda libre: la boca norte abre", bool(_z.cumple_expr(_z_expr("raiz_1.consumido"))) and bool(_z.cumple_expr(_z_expr("raiz_9.consumido"))) and not Terreno3D.bloqueada(Vector2i(3, 2)),
		"bloqueada(3,2) %s" % str(Terreno3D.bloqueada(Vector2i(3, 2))))

	# 5 · Los demás setos no cambian
	_ok("5 el defecto sigue siendo 1 s (constante y reactivo nuevo)", is_equal_approx(Reactivo3D.REBROTE_VENTANA, 1.0) and is_equal_approx(Reactivo3D.new().rebrote_ventana, 1.0))
	var texto: String = FileAccess.get_file_as_string("res://herramientas/generador_mapas/catalogo/muro_fuego_raices.txt")
	var r2: Dictionary = Puzle3D.parsear(texto.replace("$ID", "mf"))
	var sin_ventana: bool = (r2["avisos"] as Array).is_empty() and (r2["piezas"] as Array).size() == 3
	for pz in r2["piezas"]:
		sin_ventana = sin_ventana and not (pz as Object).get("p").has("ventana") and String((pz as Object).get("p").get("rebrota", "")) == "mf"
	_ok("5 `muro_fuego_raices` no escribe `ventana`: su familia queda en el defecto", sin_ventana, str(r2["avisos"]))


## Una condición `pieza.estado` del mapa como expresión (un grupo con un solo término: la forma que lee `cumple_expr`).
func _z_expr(condicion: String) -> Array:
	return [[{"neg": false, "tipo": "pieza", "id": condicion.split(".")[0], "cond": condicion.split(".")[1]}]]
