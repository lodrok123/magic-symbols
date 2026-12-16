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
	# Los surcos de una Y hecha con logica: prueba_conexiones_combinaciones.gd (cb_fuego_y_agua y cb_grieta_pila_placa ya la usan).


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
