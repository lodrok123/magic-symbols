extends "res://herramientas/escenario_base.gd"
## 16/12/2026 · Fase 1 de docs/PRINCIPIOS_PUZLES_2026-12-16.md: la pieza `logica` (objetos/logica_3d.gd). Modos y, o, no, reloj y orden;
## memoria, flag, demora; lógica anidada; evaluación continua (por estado); arranque (la `no` nace activa); avisos de plantilla; surcos.
##   godot --headless --path . --script res://herramientas/prueba_logica.gd

const F := "prueba.logica."


func _escenario() -> void:
	Flags.nuevo()
	Estado.nuevo()
	await cargar(RUTA_BOSQUE, false)
	await avanzar(20)
	colocar_jugador(Vector2i(2, 21))
	await _y_o()
	await _no()
	await _reloj()
	await _orden()
	await _memoria_flag()
	await _anidada_y_piezas()
	await _avisos_plantilla()
	# Los surcos de una Y hecha con `logica`: prueba_conexiones_combinaciones.gd (cb_fuego_y_agua y cb_grieta_pila_placa ya la usan).
	await _visible_orden()
	await _visible_memoria()
	await _visible_reloj()
	await _visible_o()
	await _visible_no()


func _f(n: String, si: bool) -> void:
	if si:
		Flags.i().poner(F + n)
	else:
		Flags.i().quitar(F + n)


func _sala(nombre: String, texto: String) -> Puzle3D:
	var s := Puzle3D.new()
	maqueta.add_child(s)
	s.iniciar(maqueta, nombre, texto)
	return s


func _y_o() -> void:
	var s := _sala("LogY", """; pieza y logica 10 30 modo=y entradas=flag.%sa+flag.%sb+flag.%sc
; pieza o logica 10 31 modo=o entradas=flag.%sa+flag.%sb
; pieza dos logica 10 32 modo=o minimo=2 entradas=flag.%sa+flag.%sb+flag.%sc""" % [F, F, F, F, F, F, F, F])
	_ok("y/o se montan sin avisos", s.avisos.is_empty(), str(s.avisos))
	var y := s.nodo("y") as Logica3D
	var o := s.nodo("o") as Logica3D
	var dos := s.nodo("dos") as Logica3D
	await avanzar(2)
	_ok("al empezar, nada activo", not y.activo and not o.activo and not dos.activo)
	_f("a", true)
	await avanzar(2)
	_ok("una entrada: la O se activa, la Y no", o.activo and not y.activo and not dos.activo)
	_f("b", true)
	await avanzar(2)
	_ok("dos de tres: minimo=2 se activa, la Y aún no", dos.activo and not y.activo)
	_f("c", true)
	await avanzar(2)
	_ok("las tres: la Y se activa", y.activo)
	_f("b", false)
	await avanzar(2)
	_ok("se suelta una: la Y se desactiva sin memoria (es por estado, no por golpe)", not y.activo and o.activo and dos.activo)
	for n in ["a", "b", "c"]:
		_f(n, false)
	await avanzar(2)
	_ok("todas sueltas: nada activo", not y.activo and not o.activo and not dos.activo)
	s.queue_free()
	await avanzar(2)


func _no() -> void:
	var s := _sala("LogNo", "; pieza n logica 10 30 modo=no entradas=flag.%sno\n; pieza d logica 10 31 modo=no demora=1 entradas=flag.%sno2" % [F, F])
	var n := s.nodo("n") as Logica3D
	var d := s.nodo("d") as Logica3D
	await avanzar(2)
	_ok("NO: nace activa si su entrada no se cumple (y lo avisa al arrancar)", n.activo and n.veces == 1 and d.activo)
	_f("no", true)
	_f("no2", true)
	await avanzar(2)
	_ok("NO: se desactiva al cumplirse la entrada", not n.activo)
	_ok("demora: aún activa al cumplirse", d.activo)
	await avanzar_s(1.3)
	_ok("demora: pasado 1 s, se desactiva", not d.activo)
	_f("no2", false)
	await avanzar(2)
	_f("no2", true)
	await avanzar_s(0.5)
	_f("no2", false)
	await avanzar_s(0.8)
	_ok("demora: si vuelve a cumplirse antes de acabar, no llega a desactivarse", d.activo)
	_f("no", false)
	_f("no2", false)
	s.queue_free()
	await avanzar(2)


func _reloj() -> void:
	var s := _sala("LogReloj", "; pieza r logica 10 30 modo=reloj dura=2 entradas=flag.%sr" % F)
	var r := s.nodo("r") as Logica3D
	await avanzar(2)
	_ok("reloj: en reposo", not r.activo)
	_f("r", true)
	await avanzar(2)
	_ok("reloj: la subida lo activa", r.activo and r.queda() > 1.5, "%.2f" % r.queda())
	await avanzar_s(1.4)
	_ok("reloj: que la entrada siga NO lo sostiene; aún cuenta", r.activo and r.queda() < 1.0, "%.2f" % r.queda())
	_f("r", false)
	await avanzar(2)
	_f("r", true)                          # otra subida: se rearma
	await avanzar_s(1.4)
	_ok("reloj: otra subida lo rearma (vuelve a contar)", r.activo)
	await avanzar_s(1.0)
	_ok("reloj: acabado el tiempo, se desactiva", not r.activo)
	_f("r", false)
	s.queue_free()
	await avanzar(2)


func _orden() -> void:
	var s := _sala("LogOrden", "; pieza q logica 10 30 modo=orden entradas=flag.%s1+flag.%s2+flag.%s3" % [F, F, F])
	var q := s.nodo("q") as Logica3D
	await avanzar(2)
	_f("1", true)
	await avanzar(2)
	_f("3", true)                          # fuera de turno
	await avanzar(2)
	_ok("orden: una fuera de turno lo reinicia (fallo)", q.hechas == 0 and q.fallos == 1 and not q.activo, "hechas %d fallos %d" % [q.hechas, q.fallos])
	for n in ["1", "2", "3"]:
		_f(n, false)
	await avanzar(2)
	for n in ["1", "2", "3"]:
		_f(n, true)
		await avanzar(2)
	_ok("orden: en su orden se activa", q.activo and q.hechas == 3)
	_f("2", false)
	await avanzar(2)
	_ok("orden: cumplido, queda activo aunque se suelten", q.activo)
	s._ejecutar({"id": "q", "accion": "reiniciar", "args": []})
	_ok("orden: la acción reiniciar lo vuelve a empezar", not q.activo and q.hechas == 0)
	for n in ["1", "2", "3"]:
		_f(n, false)
	s.queue_free()
	await avanzar(2)


func _memoria_flag() -> void:
	var texto := "; pieza m logica 10 30 modo=y memoria=si flag=%shecho entradas=flag.%sm" % [F, F]
	var s := _sala("LogMem", texto)
	var m := s.nodo("m") as Logica3D
	await avanzar(2)
	_f("m", true)
	await avanzar(2)
	_ok("memoria: activa y pone su flag", m.activo and Flags.i().tiene(F + "hecho"))
	_f("m", false)
	await avanzar(2)
	_ok("memoria: soltada la entrada, sigue activa", m.activo)
	s.queue_free()
	await avanzar(2)
	var otra := _sala("LogMem2", texto + "\n; pieza p puerta 12 31\n; puzle abre cuando=m.activado hace=p.abrir")
	await avanzar(2)
	_ok("flag puesta al montar: nace activa y las reglas lo aplican (partida cargada)", (otra.nodo("m") as Logica3D).activo and bool(otra.nodo("p").get("abierta")))
	otra.queue_free()
	Flags.i().quitar(F + "hecho")
	await avanzar(2)


func _anidada_y_piezas() -> void:
	var s := _sala("LogAnid", """; pieza b1 pulsador 10 30 modo=magia
; pieza b2 pulsador 11 30 modo=magia
; pieza dentro logica 10 31 modo=y entradas=b1.activo+b2.activo
; pieza fuera logica 10 32 modo=y entradas=dentro.activo+!flag.%sbloqueo
; pieza p puerta 12 31
; puzle abre cuando=fuera.activado hace=p.abrir
; puzle cierra cuando=fuera.desactivado hace=p.cerrar""" % F)
	_ok("anidada se monta sin avisos", s.avisos.is_empty(), str(s.avisos))
	var p: Node = s.nodo("p")
	(s.nodo("b1") as Pulsador3D).pulsar()
	await avanzar(2)
	_ok("con un botón de dos, la puerta sigue cerrada", not bool(p.get("abierta")))
	(s.nodo("b2") as Pulsador3D).pulsar()
	await avanzar(2)
	_ok("los dos botones (en el orden que sea): lógica anidada abre la puerta", bool(p.get("abierta")))
	_f("bloqueo", true)
	await avanzar(2)
	_ok("una entrada negada (!flag) la cierra por regla `desactivado`", not bool(p.get("abierta")))
	_f("bloqueo", false)
	s.queue_free()
	await avanzar(2)


func _avisos_plantilla() -> void:
	var s := _sala("LogMal", """; pieza a logica 10 30 modo=y
; pieza b logica 10 31 modo=y entradas=nadie.activo
; pieza c logica 10 32 modo=y entradas=flag.%sx|flag.%sy
; pieza d logica 10 33 modo=quiza entradas=flag.%sx""" % [F, F, F])
	_ok("sin entradas: aviso", s.avisos.size() >= 1 and s.nodo("a") == null, str(s.avisos))
	_ok("entrada a una pieza que no existe: aviso y no se monta", s.nodo("b") == null)
	_ok("«|» en entradas: aviso y no se monta", s.nodo("c") == null)
	_ok("modo desconocido: aviso", s.nodo("d") == null or str(s.avisos).contains("quiza"), str(s.avisos))
	s.queue_free()
	await avanzar(2)


# ---------------------------------------------------------------------------------------------------------------------
#  16/12 · Lo que se ve (decisión de Pablo sobre la lámina docs/conceptos/logica_visible): orden en escalera, pasador, reloj.
# ---------------------------------------------------------------------------------------------------------------------

func _conexiones() -> Array:
	var r: Array = []
	var pila: Array = [maqueta]
	while not pila.is_empty():
		var n: Node = pila.pop_back()
		if n is ConexionesPuzle3D and not n.is_queued_for_deletion():
			r.append_array((n as ConexionesPuzle3D).conexiones)
		pila.append_array(n.get_children())
	return r


func _limpiar_conexiones() -> void:
	var pila: Array = [maqueta]
	while not pila.is_empty():
		var n: Node = pila.pop_back()
		if n is ConexionesPuzle3D:
			n.queue_free()
			continue
		pila.append_array(n.get_children())


const SALA_TRES := """; pieza rj puerta 12 27 modelo=reja
; pieza b1 pulsador 10 30 modo=magia
; pieza b2 pulsador 11 30 modo=magia
; pieza b3 pulsador 12 30 modo=magia
"""


func _visible_orden() -> void:
	_limpiar_conexiones()
	await avanzar(2)
	var s := _sala("LogVerOrden", SALA_TRES + """; pieza q logica 12 28 modo=orden entradas=b1.activo+b2.activo+b3.activo
; puzle abre cuando=q.activado hace=rj.abrir""")
	await avanzar(3)
	if not s.avisos.is_empty():
		print("  avisos: ", s.avisos)
	var cx: Array = _conexiones()
	_ok("orden: un cerrojo por entrada (3)", cx.size() == 3, str(cx.size()))
	if cx.size() != 3:
		s.queue_free()
		return
	var por_turno: Dictionary = {}
	for c in cx:
		por_turno[(c as ConexionesPuzle3D.Conexion).turno] = c
	_ok("orden: cada cerrojo sabe su turno (0, 1, 2)", por_turno.has(0) and por_turno.has(1) and por_turno.has(2), str(por_turno.keys()))
	var p0: Vector3 = (por_turno[0] as ConexionesPuzle3D.Conexion)._pos_cerrojo
	var p1: Vector3 = (por_turno[1] as ConexionesPuzle3D.Conexion)._pos_cerrojo
	var p2: Vector3 = (por_turno[2] as ConexionesPuzle3D.Conexion)._pos_cerrojo
	_ok("orden: escalera en un solo lado del marco", Vector2(p0.x, p0.z).distance_to(Vector2(p1.x, p1.z)) < 0.05 and Vector2(p0.x, p0.z).distance_to(Vector2(p2.x, p2.z)) < 0.05, "%s %s %s" % [p0, p1, p2])
	_ok("orden: el I arriba, el III abajo", p0.y > p1.y and p1.y > p2.y, "%.2f %.2f %.2f" % [p0.y, p1.y, p2.y])
	var etiquetas: int = 0
	for c in cx:
		for h in (c as Node).get_children():
			if h is Label3D:
				etiquetas += 1
	_ok("orden: cada cerrojo lleva su número", etiquetas == 3, str(etiquetas))
	(s.nodo("b1") as Pulsador3D).pulsar()
	await avanzar_s(2.0)
	_ok("orden: la I en su turno abre su cerrojo y solo ese", (por_turno[0] as ConexionesPuzle3D.Conexion).cerrojo_abierto and not (por_turno[1] as ConexionesPuzle3D.Conexion).cerrojo_abierto)
	(s.nodo("b3") as Pulsador3D).pulsar()
	await avanzar_s(2.0)
	_ok("orden: la III fuera de turno cierra los cerrojos (también el de la I)", not (por_turno[0] as ConexionesPuzle3D.Conexion).cerrojo_abierto and not (por_turno[2] as ConexionesPuzle3D.Conexion).cerrojo_abierto)
	_limpiar_conexiones()
	s.queue_free()
	await avanzar(2)


func _visible_memoria() -> void:
	_limpiar_conexiones()
	await avanzar(2)
	var s := _sala("LogVerMem", """; pieza rj puerta 12 27 modelo=reja
; pieza b1 pulsador 10 30 modo=magia rearme=1
; pieza b2 pulsador 12 30 modo=magia rearme=1
; pieza m logica 12 28 modo=y memoria=si entradas=b1.activo+b2.activo
; puzle abre cuando=m.activado hace=rj.abrir""")
	await avanzar(3)
	if not s.avisos.is_empty():
		print("  avisos: ", s.avisos)
	var cx: Array = _conexiones()
	var con_pasador: int = cx.filter(func(c: Object) -> bool: return c.get("_pasador") != null).size()
	_ok("memoria: cada cerrojo lleva su pasador, a la vista antes de resolver", cx.size() == 2 and con_pasador == 2, "%d de %d" % [con_pasador, cx.size()])
	(s.nodo("b1") as Pulsador3D).pulsar()
	(s.nodo("b2") as Pulsador3D).pulsar()
	await avanzar_s(0.6)
	_ok("memoria: resuelto, los pasadores caen (clavado)", cx.all(func(c: Object) -> bool: return bool(c.get("clavado"))))
	await avanzar_s(3.0)
	_ok("memoria: soltados los botones, los cerrojos siguen abiertos (clavados)", cx.all(func(c: Object) -> bool: return bool(c.get("cerrojo_abierto")) and bool(c.get("clavado"))))
	_limpiar_conexiones()
	s.queue_free()
	await avanzar(2)


func _visible_reloj() -> void:
	_limpiar_conexiones()
	await avanzar(2)
	var s := _sala("LogVerReloj", """; pieza rj puerta 12 27 modelo=reja
; pieza b1 pulsador 10 30 modo=magia rearme=0.5
; pieza r logica 12 28 modo=reloj dura=4 entradas=b1.activo
; puzle abre cuando=r.activado hace=rj.abrir
; puzle cierra cuando=r.desactivado hace=rj.cerrar""")
	await avanzar(3)
	if not s.avisos.is_empty():
		print("  avisos: ", s.avisos)
	var cx: Array = _conexiones()
	_ok("reloj: entrada que no es agua = clepsidra junto al cerrojo", cx.size() == 1 and (cx[0] as Object).get("_clepsidra") != null)
	if cx.size() != 1:
		s.queue_free()
		return
	var c: ConexionesPuzle3D.Conexion = cx[0]
	(s.nodo("b1") as Pulsador3D).pulsar()
	await avanzar_s(0.5)
	var f0: float = c.reloj_frac
	_ok("reloj: al armarse la arena está arriba y el cerrojo abierto", f0 > 0.8 and c.cerrojo_abierto, "%.2f" % f0)
	await avanzar_s(2.0)
	_ok("reloj: la arena baja con el tiempo", c.reloj_frac < f0 - 0.3, "%.2f" % c.reloj_frac)
	await avanzar_s(1.2)
	_ok("reloj: al final avisa (la arena se enciende)", c._mat_arena.emission_enabled, "%.2f" % c.reloj_frac)
	await avanzar_s(1.0)
	_ok("reloj: acabado, el cerrojo se cierra", not c.cerrojo_abierto)
	_limpiar_conexiones()
	s.queue_free()
	await avanzar(2)

## 16/12 · O y NO: un cerrojo común al que llegan todos los surcos; se suelta con el «clac» al resolverse.
func _comun(cx: Array) -> Array:
	return cx.filter(func(c: Object) -> bool: return not bool(c.get("_sin_cerrojo")))


func _visible_o() -> void:
	_limpiar_conexiones()
	await avanzar(2)
	var s := _sala("LogVerO", SALA_TRES + """; pieza q logica 12 28 modo=o entradas=b1.activo+b2.activo+b3.activo
; puzle abre cuando=q.activado hace=rj.abrir""")
	await avanzar(3)
	if not s.avisos.is_empty():
		print("  avisos: ", s.avisos)
	var cx: Array = _conexiones()
	var con: Array = _comun(cx)
	_ok("O: un surco por entrada y UN cerrojo común", cx.size() == 3 and con.size() == 1, "%d surcos, %d cerrojos" % [cx.size(), con.size()])
	if cx.size() != 3 or con.size() != 1:
		s.queue_free()
		return
	var fin0: Vector3 = (cx[0] as ConexionesPuzle3D.Conexion).puntos.back()
	_ok("O: los tres surcos suben al mismo punto del marco", cx.all(func(c: Object) -> bool: return ((c as ConexionesPuzle3D.Conexion).puntos.back() as Vector3).distance_to(fin0) < 0.05))
	(s.nodo("b2") as Pulsador3D).pulsar()
	await avanzar_s(1.5)
	_ok("O: con una sola entrada, el cerrojo común se suelta", (con[0] as ConexionesPuzle3D.Conexion).cerrojo_abierto)
	_limpiar_conexiones()
	s.queue_free()
	await avanzar(2)


func _visible_no() -> void:
	_limpiar_conexiones()
	await avanzar(2)
	_f("no_v", true)
	var s := _sala("LogVerNo", """; pieza rj puerta 12 27 modelo=reja
; pieza b1 pulsador 10 30 modo=magia rearme=2
; pieza n logica 12 28 modo=no entradas=b1.activo
; puzle abre cuando=n.activado hace=rj.abrir
; puzle cierra cuando=n.desactivado hace=rj.cerrar""")
	(s.nodo("b1") as Pulsador3D).pulsar()
	await avanzar(3)
	var cx: Array = _conexiones()
	_ok("NO: su entrada llega a un cerrojo", cx.size() == 1 and _comun(cx).size() == 1, str(cx.size()))
	if cx.size() != 1:
		s.queue_free()
		return
	var c: ConexionesPuzle3D.Conexion = cx[0]
	await avanzar_s(0.5)
	_ok("NO: con la entrada activa, el surco lleno tiene el cerrojo echado", c.cumplida and not c.cerrojo_abierto)
	await avanzar_s(2.5)
	_ok("NO: al soltarse la entrada, el cerrojo común se suelta", not c.cumplida and c.cerrojo_abierto)
	_f("no_v", false)
	_limpiar_conexiones()
	s.queue_free()
	await avanzar(2)