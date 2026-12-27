extends "res://herramientas/escenario_base.gd"
## 22/12/2026 · BLOQUE «GUARDADO» DEL PLAYTEST. Lo que cambió con «Salir», la X de la ventana, el autoguardado por progreso, la precarga fallida, los nombres de nivel,
## la pantalla completa, el portón de Sumicio y el final de la demo. Todo contra una carpeta de ranuras de prueba (`user://partidas_prueba_cierre/`) y un .cfg de ajustes
## de prueba: NUNCA toca `user://partidas/` ni `user://ajustes.cfg`. Lo que no se puede ejecutar aquí (el temporizador real del final, que en headless no se arma, y el
## cierre real del juego) se prueba por sus piezas.
##   godot --headless --fixed-fps 30 --path . --script res://herramientas/prueba_guardado_cierre.gd

const CARPETA: String = "user://partidas_prueba_cierre/"
const AJUSTES: String = "user://ajustes_prueba_guardado_cierre.cfg"
const ESCENA_ROTA: String = "user://prueba_escena_rota.tscn"
const SUMICIO: String = "res://escenas/PruebaMonteSumicio.tscn"


func _escenario() -> void:
	print("ERRORES ESPERADOS: 5")      # las cinco lecturas a propósito de la escena rota (`_precarga_rota` y el final de `_sumicio`); las cuenta tools\pruebas_paralelo.ps1
	Partida.carpeta = CARPETA
	Partida.ruta_flags_v1 = CARPETA + "flags.json"
	Partida.ruta_misiones_v1 = CARPETA + "misiones.json"
	Partida.AUTOGUARDADO = true
	Partida.AUTOGUARDADO_EN_HEADLESS = true
	MenuPausa.RUTA_AJUSTES = AJUSTES
	_limpiar()
	var pantalla0: bool = MenuPausa.PANTALLA_COMPLETA

	_nombres()
	_tabla_de_flags()
	_pantalla_completa()
	_precarga_rota()
	await _sumicio()
	await _en_el_nivel()      # lo último: acaba pidiendo el cierre del juego

	MenuPausa.PANTALLA_COMPLETA = pantalla0
	_limpiar()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(CARPETA))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(AJUSTES))
	Partida.carpeta = Partida.CARPETA_DEFECTO
	Partida.ruta_flags_v1 = Partida.RUTA_FLAGS_V1
	Partida.ruta_misiones_v1 = Partida.RUTA_MISIONES_V1
	Partida.AUTOGUARDADO_EN_HEADLESS = false
	MenuPausa.RUTA_AJUSTES = "user://ajustes.cfg"


func _limpiar() -> void:
	for n in range(Partida.RANURAS_MAX + 2):
		Partida.borrar(n)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(CARPETA + "ranura_0.json.tmp"))


# ---------------------------------------------------------------------------------------------------------------------
#  7 · nombres visibles
# ---------------------------------------------------------------------------------------------------------------------

func _nombres() -> void:
	var niveles: Array = []
	for t in Niveles.RUTA_DEMO:
		for n in [String(t[0]), String(t[2]).get_slice(Niveles.SEPARADOR, 0)]:
			if not niveles.has(n):
				niveles.append(n)
	_ok("7 la ruta tiene ocho niveles distintos", niveles.size() == 8, str(niveles))
	var mal: Array = []
	for n in niveles:
		var v: String = Niveles.nombre_visible(String(n))
		if not Niveles.NOMBRES_VISIBLES.has(n) or v == "" or v.contains("Proto") or v.contains("Pt") or v.contains("_") or v == n:
			mal.append("%s → %s" % [n, v])
	_ok("7 cada nivel de RUTA_DEMO tiene nombre visible, sin «Proto», «Pt» ni «_»", mal.is_empty(), str(mal))
	_ok("7 un nivel que no está en la tabla cae en su identificador con espacios", Niveles.nombre_visible("Prueba_Nivel") == "Prueba Nivel" and Niveles.nombre_visible("Cueva") == "Cueva")
	_ok("7 la tabla no cambia el identificador (el guardado lo sigue usando)", Niveles.escena_de("Bosque01Prototipo01") != "" and Niveles.ESCENAS.has("PtCanouroJefe"))


# ---------------------------------------------------------------------------------------------------------------------
#  2 · qué flags cuentan como progreso
# ---------------------------------------------------------------------------------------------------------------------

func _tabla_de_flags() -> void:
	var si: Array = [["bosque01prototipo01.cats3.cofre", true], ["ptcanourojefe.jefe.hecho", true], ["ruinas01.umbral.abierto", true], ["ruinas01.obras.antorchas", true],
		["gondtorre.gs_pozo.puerta", true], ["gondtorre.gs_cima.tierra", true], ["gondtorre.gs_hiedra.riego", true], ["gondprision.gs_acequia.ramal", true],      # los subniveles de Gondemunde
		["bosqueproto02.jefe1.limpio", true], ["cueva_terrafina.puerta_1.abierta", true], ["x.y.z", "abierto"], ["x.y.z", "derrotado"]]
	var no: Array = [["fraga.viaje.proteccion", 180], ["fraga.viaje.proteccion", true], ["fraga.bolsa.pan", 3], ["x.y.cofre", false], ["x.y.z", "agua:0.200"],
		["cartografia.bosque.visto", "00ff"], ["x.y.cofre", 0], ["solo.dos", true]]
	var mal: Array = []
	for f in si:
		if not Partida.es_flag_de_progreso(String(f[0]), f[1]):
			mal.append("debía contar: %s" % str(f))
	for f in no:
		if Partida.es_flag_de_progreso(String(f[0]), f[1]):
			mal.append("NO debía contar: %s" % str(f))
	_ok("2 cofre, jefe, sala limpia, puzle y obra cuentan; contadores, protección de la Fraga y estados continuos no", mal.is_empty(), str(mal))


# ---------------------------------------------------------------------------------------------------------------------
#  9 · pantalla completa
# ---------------------------------------------------------------------------------------------------------------------

func _pantalla_completa() -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path(AJUSTES))
	var p := MenuPausa.new()
	root.add_child(p)
	var alto: float = p._panel.get_combined_minimum_size().y
	_ok("9 con la fila nueva la pausa sigue cabiendo en la ventana de fábrica (648 px)", alto <= 648.0, "%.0f px" % alto)
	_ok("9 la fila «Pantalla completa» está en la pausa y en los Ajustes del menú", p.ids_visibles().has("pantalla"))
	MenuPausa.PANTALLA_COMPLETA = false
	p.fila = p._indice("pantalla")
	p.accion()
	_ok("9 Enter en la fila la enciende y la guarda en ajustes.cfg", MenuPausa.PANTALLA_COMPLETA)
	var c := ConfigFile.new()
	_ok("9 [pantalla] completa = true en ajustes.cfg", c.load(AJUSTES) == OK and bool(c.get_value("pantalla", "completa", false)))
	_ok("9 la fila enseña «sí»", (p._filas[p._indice("pantalla")]["valor"] as Label).text == "sí")
	MenuPausa.PANTALLA_COMPLETA = false
	MenuPausa.cargar_ajustes()
	_ok("9 al arrancar (cargar_ajustes) se lee de ajustes.cfg", MenuPausa.PANTALLA_COMPLETA)
	p.accion()
	c = ConfigFile.new()
	_ok("9 y al volver a pulsar se apaga y se guarda", not MenuPausa.PANTALLA_COMPLETA and c.load(AJUSTES) == OK and not bool(c.get_value("pantalla", "completa", true)))
	_ok("9 project.godot no fija modo de ventana (lo heredarían las pruebas y las capturas)", int(ProjectSettings.get_setting("display/window/size/mode", 0)) == 0)
	p.free()


# ---------------------------------------------------------------------------------------------------------------------
#  3 · precarga fallida
# ---------------------------------------------------------------------------------------------------------------------

func _escribir(ruta: String, texto: String) -> void:
	var fa := FileAccess.open(ruta, FileAccess.WRITE)
	fa.store_string(texto)
	fa.close()


func _precarga_rota() -> void:
	Niveles.registrar("RotaPrueba", ESCENA_ROTA)
	_escribir(ESCENA_ROTA, "esto no es una escena ((")
	ResourceLoader.load_threaded_request(ESCENA_ROTA, "PackedScene", false)
	var t0: int = Time.get_ticks_msec()
	while ResourceLoader.load_threaded_get_status(ESCENA_ROTA) == ResourceLoader.THREAD_LOAD_IN_PROGRESS and Time.get_ticks_msec() - t0 < 10000:
		OS.delay_msec(20)
	_ok("3 (preparación) la lectura en segundo plano de una escena rota queda FAILED", ResourceLoader.load_threaded_get_status(ESCENA_ROTA) == ResourceLoader.THREAD_LOAD_FAILED)
	# Rota y sigue rota: el viaje NO empieza, no se queda en negro.
	var arranco: bool = Niveles.ir_a(root, "RotaPrueba:inicio")
	_ok("3 con la escena rota el viaje no arranca y no se queda «en curso»", not arranco and not Niveles.en_curso)
	_ok("3 y avisa", Niveles.ultimo_aviso.contains("no se pudo leer"), Niveles.ultimo_aviso)
	_ok("3 la tarea fallida se soltó (ya no está FAILED)", ResourceLoader.load_threaded_get_status(ESCENA_ROTA) != ResourceLoader.THREAD_LOAD_FAILED)
	_ok("3 no se guardó ningún null como precargada", not Niveles._precargadas.has(ESCENA_ROTA))
	# Rota, precargada, ARREGLADA: el viaje la lee.
	_escribir(ESCENA_ROTA, "esto no es una escena ((")
	ResourceLoader.load_threaded_request(ESCENA_ROTA, "PackedScene", false)
	t0 = Time.get_ticks_msec()
	while ResourceLoader.load_threaded_get_status(ESCENA_ROTA) == ResourceLoader.THREAD_LOAD_IN_PROGRESS and Time.get_ticks_msec() - t0 < 10000:
		OS.delay_msec(20)
	_ok("3 (preparación) otra vez FAILED", ResourceLoader.load_threaded_get_status(ESCENA_ROTA) == ResourceLoader.THREAD_LOAD_FAILED)
	_escribir(ESCENA_ROTA, "[gd_scene format=3]\n\n[node name=\"Prueba\" type=\"Node3D\"]\n")
	_ok("3 arreglada la escena, el reintento la lee y la guarda", Niveles._escena_leible("RotaPrueba") and Niveles._precargadas.get(ESCENA_ROTA) is PackedScene)
	Niveles._precargadas.erase(ESCENA_ROTA)
	Niveles.registrar("RotaPrueba", "")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(ESCENA_ROTA))


# ---------------------------------------------------------------------------------------------------------------------
#  5 · portón de Sumicio · 8 · final de la demo
# ---------------------------------------------------------------------------------------------------------------------

func _montar_sumicio() -> Node:
	Misiones.nuevo()
	var m: Node = (load(SUMICIO) as PackedScene).instantiate()
	root.add_child(m)
	current_scene = m
	await avanzar(70)
	return m


func _sumicio() -> void:
	Estado.nuevo()
	Flags.nuevo()
	Partida.nueva()
	Partida.carpeta = CARPETA
	Flags.i().poner("montesumicio.guardia.paso")      # la del hilo de la demo (HiloDemo.F_GUARDIA_SUMICIO)
	var m: Node = await _montar_sumicio()
	var v: Node = m.get_node("Visita")
	var mq: Node = m.get_node("Maqueta")
	_ok("5 con la flag del guardia y sin admisión la visita arranca en AUDIENCIA y no en PORTON", v._fase == v.Fase.AUDIENCIA, str(v._fase))
	_ok("5 …con la cancela abierta (se puede entrar y llegar a la torre)", mq.porton_abierto())
	m.free()
	await avanzar(2)
	Flags.nuevo()
	Partida.nueva()
	Partida.carpeta = CARPETA
	m = await _montar_sumicio()
	v = m.get_node("Visita")
	mq = m.get_node("Maqueta")
	_ok("5 (control) sin la flag la visita sigue en PORTON y la cancela cerrada", v._fase == v.Fase.PORTON and not mq.porton_abierto())
	v._colocar_mid(mq.guardia.global_position + Vector3.RIGHT * 1.0, Vector3.FORWARD)
	var atendio: bool = v._interactuar()
	_ok("5 hablar con el guardia abre la cancela, pone la flag y empieza la escolta", atendio and Flags.i().tiene(v.PORTON_ABIERTO) and v._fase == v.Fase.ESCOLTA and mq.porton_abierto())

	# 8 · el final de la demo no echa de otra escena. En headless no se arma el temporizador: se prueba el que vence con otra escena delante.
	var escena_vieja: Node = Node.new()
	var guardadas0: int = Partida.autoguardados
	var id_vieja: int = escena_vieja.get_instance_id()
	escena_vieja.free()      # como en el juego: al vencer, la escena de entonces ya no existe
	FinDemo._volver_al_menu(self, id_vieja)
	_ok("8 el temporizador del final no hace nada si la escena ya no es la de entonces", current_scene == m and Partida.autoguardados == guardadas0)
	Niveles.entrando = true
	FinDemo._volver_al_menu(self, m.get_instance_id())
	Niveles.entrando = false
	_ok("8 ni con otro cambio de escena en marcha", current_scene == m and Partida.autoguardados == guardadas0)
	FinDemo._rotulo(self)
	_ok("8 (preparación) el rótulo del final está en la raíz", root.get_node_or_null(FinDemo.NOMBRE_CAPA) != null)
	FinDemo._quitar_rotulo(self)
	await avanzar(2)
	_ok("8 al salir del nivel el rótulo se quita", root.get_node_or_null(FinDemo.NOMBRE_CAPA) == null and FinDemo.rotulo == null)

	# 3 · el viaje entero a una escena que no se lee y que nadie había precargado: acaba en el menú principal, no en negro.
	_escribir(ESCENA_ROTA, "esto no es una escena ((")
	Niveles.registrar("RotaPrueba", ESCENA_ROTA)
	_ok("3 (preparación) el viaje a la escena rota sin precargar arranca", Niveles.ir_a(m, "RotaPrueba:inicio"))
	await _hasta_el_menu()
	_ok("3 y acaba en el menú principal, sin negro y sin viaje en curso", current_scene is MenuPrincipal and not Niveles.en_curso and Niveles.alfa_fundido(self) < 0.0)
	# …y lo mismo al entrar desde el menú (cargar una partida cuyo nivel no se lee): vuelve al menú y suelta la carga pendiente.
	Partida.preparar_carga(3)
	Niveles.entrar(self, ESCENA_ROTA)
	var mp: MenuPrincipal = current_scene as MenuPrincipal
	mp.fila = mp.ids().find("nueva")
	mp.accion()
	_ok("6 con un fundido en marcha el menú principal no empieza otra partida (se quedaba sin teclado)", mp.confirmando == "" and mp.destino == "" and mp.is_processing_input())
	while Niveles.entrando:
		await process_frame
	_ok("3 entrar en una escena rota vuelve al menú principal sin carga pendiente", current_scene is MenuPrincipal and not Partida.continuar and Niveles.alfa_fundido(self) < 0.0)
	Niveles.registrar("RotaPrueba", "")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(ESCENA_ROTA))
	current_scene.free()
	await avanzar(2)
	current_scene = null


func _hasta_el_menu() -> void:
	var t0: int = Time.get_ticks_msec()
	while not (current_scene is MenuPrincipal and not Niveles.en_curso) and Time.get_ticks_msec() - t0 < 20000:
		await process_frame
	await avanzar(2)


# ---------------------------------------------------------------------------------------------------------------------
#  1 · 2 · 4 · sobre un nivel de verdad
# ---------------------------------------------------------------------------------------------------------------------

func _jefe_falso(en: Vector3) -> Node3D:
	var gs := GDScript.new()
	gs.source_code = "extends Node3D\nvar _jefe_elem = 1\nvar muerto: bool = false\n"
	gs.reload()
	var n := Node3D.new()
	n.set_script(gs)
	n.add_to_group("combate3d")
	root.add_child(n)
	n.global_position = en
	return n


func _en_el_nivel() -> void:
	Estado.nuevo()
	Flags.nuevo()
	Misiones.nuevo()
	Estadisticas.reiniciar()
	Partida.nueva()
	Partida.carpeta = CARPETA
	await cargar(RUTA_BOSQUE, false)
	if maqueta == null or jugador == null or lanzador == null:
		return
	current_scene = maqueta
	Partida.vigilar_misiones()
	_ok("4 dentro de un nivel el cierre automático está apagado (PlayLog3D atiende la X)", not is_auto_accept_quit())

	# 1 · guardar al cerrar
	colocar_jugador(celda_jugador() + Vector2i(2, 0))
	jugador.set("puntos_inicio", Terreno3D.centro_de(celda_jugador() + Vector2i(-4, 0), Terreno3D.y_pies(celda_jugador())))
	await avanzar(2)
	var pos: Vector3 = jugador.position
	Partida.borrar(0)
	var t_us: int = Time.get_ticks_usec()
	Partida.guardar_al_cerrar(self)
	print("    (medida: un autoguardado tarda %.1f ms)" % (float(Time.get_ticks_usec() - t_us) / 1000.0))
	Partida.borrar(0)
	_ok("1 en el suelo, con el árbol en pausa (menú de pausa): guarda en la ranura auto", _con_pausa(func() -> bool: return Partida.guardar_al_cerrar(self)) and Partida.existe(0))
	var p_json: Array = Partida.leer(0)["jugadora"]["posicion"]
	_ok("1 …en la posición exacta de la jugadora", Vector3(float(p_json[0]), float(p_json[1]), float(p_json[2])).distance_to(pos) < 0.05)
	_ok("1 …con el motivo «cerrar» y sin dejar nada diferido", Partida.ultimo_motivo_auto == "cerrar" and not Partida.diferido)
	var inicio: Vector3 = jugador.get("puntos_inicio")
	jugador.set("en_suelo", false)
	Partida.borrar(0)
	_ok("1 en el aire guarda el punto de inicio, no la posición exacta", Partida.guardar_al_cerrar(self) and _pos_guardada().distance_to(inicio) < 0.05 and _pos_guardada().distance_to(pos) > 1.0)
	jugador.set("en_suelo", true)
	jugador.set("nadando", true)
	Partida.borrar(0)
	_ok("1 nadando, lo mismo", Partida.guardar_al_cerrar(self) and _pos_guardada().distance_to(inicio) < 0.05)
	jugador.set("nadando", false)
	var jefe: Node3D = _jefe_falso(jugador.global_position + Vector3(10.0, 0.0, 0.0))
	Partida.borrar(0)
	_ok("1 con un jefe cerca, lo mismo (no se guarda en plena arena)", Partida.guardar_al_cerrar(self) and _pos_guardada().distance_to(inicio) < 0.05)
	var je := ElementalJefe.new()
	je.secuencia = SecuenciaJefe.new()
	jefe.set("_jefe_elem", je)
	Partida.borrar(0)
	_ok("1 con el jefe cerca pero sin despertar (presentación sin disparar) guarda la posición exacta", Partida.guardar_al_cerrar(self) and _pos_guardada().distance_to(pos) < 0.05)
	je.secuencia.fase = SecuenciaJefe.Fase.CIERRE
	Partida.borrar(0)
	_ok("1 y en cuanto empieza su presentación, el punto de inicio", Partida.guardar_al_cerrar(self) and _pos_guardada().distance_to(inicio) < 0.05)
	je.secuencia.free()
	jefe.set("_jefe_elem", 1)
	jefe.set("muerto", true)
	Partida.borrar(0)
	_ok("1 con el jefe vencido vuelve a guardar la posición exacta", Partida.guardar_al_cerrar(self) and _pos_guardada().distance_to(pos) < 0.05)
	jefe.free()
	Partida.borrar(0)
	Niveles.en_curso = true
	var guardo_v: bool = Partida.guardar_al_cerrar(self)
	Niveles.en_curso = false
	_ok("1 con un viaje en curso no guarda (el guardado del viaje ya apunta al destino)", not guardo_v and not Partida.existe(0))
	Niveles.entrando = true
	var guardo_e: bool = Partida.guardar_al_cerrar(self)
	Niveles.entrando = false
	_ok("1 entrando desde el menú tampoco", not guardo_e and not Partida.existe(0))
	Partida.continuar = true
	var guardo_c: bool = Partida.guardar_al_cerrar(self)
	Partida.continuar = false
	_ok("1 con una carga pendiente no guarda", not guardo_c and not Partida.existe(0))
	jugador.set("muerto", true)
	_ok("1 con la jugadora caída no guarda (como siempre)", not Partida.guardar_al_cerrar(self))
	jugador.set("muerto", false)

	# 2 · autoguardado por progreso
	await avanzar_s(2.6)      # deja vencer cualquier agrupación pendiente (la flag del portón de Sumicio de más arriba programó una)
	Partida.borrar(0)
	Partida.autoguardados = 0
	Flags.i().poner("pruebacierre.sala.cofre")
	Flags.i().poner("pruebacierre.sala.limpia")
	Flags.i().poner("pruebacierre.sala.contador", 3)
	Flags.i().poner("fraga.viaje.proteccion", 180)
	await avanzar_s(1.0)
	_ok("2 no se guarda al instante: se agrupa unos 2 s", not Partida.existe(0) and Partida.autoguardados == 0)
	await avanzar_s(1.6)
	_ok("2 cofre y sala limpia seguidos dan UN guardado, con motivo «flag»", Partida.existe(0) and Partida.autoguardados == 1 and Partida.ultimo_motivo_auto == "flag", "%d %s" % [Partida.autoguardados, Partida.ultimo_motivo_auto])
	_ok("2 y la ranura lleva esas flags", Flags.i().tiene("pruebacierre.sala.cofre") and (Partida.leer(0)["flags"] as Dictionary).has("pruebacierre.sala.limpia"))
	for k in range(8):
		Flags.i().poner("fraga.viaje.proteccion", 170 - k)       # cambia cada segundo en la Fraga: nunca debe guardar
		await avanzar_s(0.5)
	_ok("2 una flag que cambia sin parar (protección de la Fraga) no autoguarda", Partida.autoguardados == 1, str(Partida.autoguardados))
	Partida.borrar(0)
	Flags.nuevo()
	Partida.AUTOGUARDADO = false      # preparar la ranura 3 con una flag de progreso sin que ESA flag programe nada
	Flags.i().poner("pruebacierre.cargada.cofre")
	Partida.guardar(3, {"mapa_actual": "Bosque_01", "punto": "x"})
	Partida.AUTOGUARDADO = true
	Flags.nuevo()
	Partida.vigilar_misiones()
	Partida.autoguardados = 0
	Partida.cargar(3)       # desde_dic avisa de cada flag puesta: no debe programar nada
	await avanzar_s(3.0)
	_ok("2 cargar una partida (que avisa de cada flag) no dispara un autoguardado", Partida.autoguardados == 0 and not Partida.existe(0), str(Partida.autoguardados))
	Partida.borrar(3)

	# 1 · la salida única, con las dos entradas reales
	Partida.borrar(0)
	var pausa: MenuPausa = lanzador.pausa
	pausa._salir()
	_ok("1 «Salir» de la pausa guarda antes de cerrar", Partida.existe(0) and Partida.ultimo_motivo_auto == "cerrar")
	Partida.borrar(0)
	var log3d: PlayLog3D = PlayLog3D.instancia
	_ok("1 (preparación) PlayLog3D está en el nivel", log3d != null)
	if log3d != null:
		log3d.notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)
		_ok("1 la X de la ventana guarda antes de cerrar", Partida.existe(0) and Partida.ultimo_motivo_auto == "cerrar")
	# 4 · al salir del nivel el cierre automático vuelve (si no, la X no responde en el menú principal).
	# Sin esperas desde que se pide el cierre: `quit()` acaba el proceso en cuanto el fotograma termina.
	var nivel: Node = maqueta
	root.remove_child(nivel)
	_ok("4 al salir del nivel se devuelve el cierre automático (la X vuelve a funcionar en el menú principal)", is_auto_accept_quit())
	nivel.queue_free()


## `f` con el árbol en pausa (como con el menú de pausa abierto). Devuelve lo que devuelva `f`.
func _con_pausa(f: Callable) -> bool:
	paused = true
	var r: bool = bool(f.call())
	paused = false
	return r


func _pos_guardada() -> Vector3:
	var a: Array = Partida.leer(0)["jugadora"]["posicion"]
	return Vector3(float(a[0]), float(a[1]), float(a[2]))
