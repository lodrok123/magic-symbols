extends "res://herramientas/escenario_base.gd"
## 30/12/2026 · LO COMÚN A LOS TRAMOS DEL RECORRIDO REAL DE LA RUTA (I-6 de docs/PLAN_DEMO_ENTREGA_1_2026-12-29.md).
## Cada tramo (`recorrido_ruta_tramoN.gd`) juega con teclas, ratón y hechizos de verdad desde el menú principal y deja un archivo de partida para el siguiente.
##
## Lo que NUNCA se pone a mano: posición, flags, glifos, vida de enemigos, puertas ni puzles.
## ÚNICA EXCEPCIÓN (Pablo, 30/12: «Protegida medimso en playtest»): en los combates la vida de la jugadora está protegida (`_vigilar_vida`). El daño que ella HACE es el real;
## la vida que habría perdido se suma y se imprime.
## La cueva arranca en cámara A, que apunta con retícula y ratón capturado; sin ventana el ratón no se captura y el juego lee el puntero (el mismo camino que con Esc en partida).
## La página del libro se escribe con `place_element`/`place_sigil` (lo que hace el reconocedor al aceptar un trazo; no deja escribir un glifo que no se tenga) y se lanza
## con la tecla 1 y el ratón. El camino no está escrito: se busca por casillas libres y se recalcula.
## Carpetas propias en user://recorrido_ruta/: no se toca user://partidas/ ni user://ajustes.cfg.

const CARPETA_RECORRIDO: String = "user://recorrido_ruta/"
const CARPETA_PARTIDAS: String = "user://recorrido_ruta/partidas/"
const AJUSTES_RECORRIDO: String = "user://recorrido_ruta/ajustes.cfg"
const VIDA_PROTEGIDA: float = 1.0e6
const RADIO_COMBATE_CAS: float = 8.0
const DIRS: Array = [Vector2i.RIGHT, Vector2i.LEFT, Vector2i.UP, Vector2i.DOWN]

var mundo: Node = null
var pz: Puzle3D = null

var _paso: String = "arranque"
var _paso_t0: float = 0.0
var _pasos_hechos: Array = []          ## [nombre, s de juego]
var abortado: bool = false

var _protegida: bool = false
var _vida_real: float = 0.0
var _vida_previa: float = 0.0
var vida_perdida: float = 0.0          ## la que habría perdido en combate
var _muertes: int = 0


# ---------------------------------------------------------------------------------------------------------------------
#  Arranque, menú y partida
# ---------------------------------------------------------------------------------------------------------------------

func preparar_entorno() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(CARPETA_PARTIDAS))
	MenuPausa.RUTA_AJUSTES = AJUSTES_RECORRIDO
	DirAccess.remove_absolute(ProjectSettings.globalize_path(AJUSTES_RECORRIDO))
	Partida.carpeta = CARPETA_PARTIDAS
	Partida.ruta_flags_v1 = CARPETA_PARTIDAS + "flags.json"
	Partida.ruta_misiones_v1 = CARPETA_PARTIDAS + "misiones.json"
	Partida.ranura_actual = 1
	Partida.AUTOGUARDADO_EN_HEADLESS = true          # como en la partida de verdad, pero en la carpeta del recorrido
	Lanzador3D.sustituir_kit = {}
	_borrar_ranuras()
	reloj = Reloj.new()
	reloj.name = "Reloj"
	root.add_child(reloj)
	process_frame.connect(_vigilar_vida)


func _borrar_ranuras() -> void:
	for n in range(Partida.RANURAS_MAX + 1):
		Partida.borrar(n)


func _tecla_menu(k: Key) -> void:
	for pulsada in [true, false]:
		var ev := InputEventKey.new()
		ev.keycode = k
		ev.physical_keycode = k
		ev.pressed = pulsada
		root.push_input(ev)
		await avanzar(1)


## Abre el menú principal de verdad, baja hasta `id` («nueva», «continuar») y lo acepta. Espera a que el nivel se pueda jugar.
func entrar_desde_menu(id: String) -> bool:
	soltar_proteccion()
	mundo = null
	jugador = null
	lanzador = null
	change_scene_to_file(MenuPausa.RUTA_MENU_PRINCIPAL)
	var t0: int = Time.get_ticks_msec()
	while not (current_scene is MenuPrincipal) and Time.get_ticks_msec() - t0 < 30000:
		await process_frame
	var menu: MenuPrincipal = current_scene as MenuPrincipal
	if menu == null:
		return falla("no se abre el menú principal")
	await avanzar(10)
	while Niveles.entrando and Time.get_ticks_msec() - t0 < 60000:
		await process_frame
	if not menu.ids().has(id):
		return falla("el menú no ofrece «%s»: %s" % [id, str(menu.ids())])
	for _i in 8:
		if menu.id_elegida() == id:
			break
		await _tecla_menu(KEY_DOWN)
	for _i in 2:                                     # «Nueva partida» con partida guardada pide un segundo Enter
		if not is_instance_valid(menu) or menu.destino != "":
			break
		OS.delay_msec(Sfx.VEDA_MS + 20)
		await _tecla_menu(KEY_ENTER)
	return await esperar_nivel()


## Espera a que haya un nivel montado y jugable (lanzador, jugadora, piezas y velo levantado).
func esperar_nivel() -> bool:
	var t0: int = Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 240000:
		await process_frame
		if Niveles.en_curso or Niveles.entrando or current_scene == null or current_scene is MenuPrincipal:
			continue
		var l: Lanzador3D = get_first_node_in_group("spellcaster") as Lanzador3D
		if l == null or l.jugador == null or l.mundo == null or not current_scene.is_ancestor_of(l) and l.mundo != current_scene:
			continue
		if l.mundo.get_node_or_null("Puzles") == null or not bool(l.jugador.call("puede_lanzar")):
			continue
		lanzador = l
		jugador = l.jugador
		mundo = l.mundo
		maqueta = current_scene
		pz = mundo.get_node("Puzles") as Puzle3D
		await avanzar(45)
		return true
	return falla("el nivel no llega a poderse jugar (240 s de pared): escena %s" % str(current_scene))


## Guarda con `Partida.guardar` y deja una copia en `archivo`, para que el tramo siguiente arranque de él.
func guardar_tramo(archivo: String) -> bool:
	soltar_proteccion()
	var extra: Dictionary = Partida.extra_de(mundo, jugador, celda_jugador())
	if not Partida.guardar(1, extra):
		return falla("Partida.guardar no escribe la ranura")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(archivo))
	if DirAccess.copy_absolute(ProjectSettings.globalize_path(Partida.ruta(1)), ProjectSettings.globalize_path(archivo)) != OK:
		return falla("no se puede copiar la partida a %s" % archivo)
	return true


## Arranca desde el archivo que dejó un tramo: queda como única ranura y se entra con «Continuar» del menú.
func arrancar_desde(archivo: String) -> bool:
	if not FileAccess.file_exists(archivo):
		return falla("no existe %s: hay que pasar antes el tramo anterior" % archivo)
	mundo = null
	jugador = null
	lanzador = null
	change_scene_to_file(MenuPausa.RUTA_MENU_PRINCIPAL)          # fuera del nivel antes de tocar las ranuras: que ningún autoguardado las pise
	await avanzar(90)
	_borrar_ranuras()
	DirAccess.copy_absolute(ProjectSettings.globalize_path(archivo), ProjectSettings.globalize_path(Partida.ruta(1)))
	return await entrar_desde_menu("continuar")


## Lo que tiene que sobrevivir a guardar y «Continuar».
func instantanea() -> Dictionary:
	var fl: Dictionary = Flags.i().a_dic()
	var mias: Dictionary = {}
	for seccion in ["flags", "estados"]:
		for k in (fl.get(seccion, {}) as Dictionary):
			if String(k).begins_with("cueva_terrafina.") or String(k).begins_with("global."):
				mias[String(k)] = str((fl[seccion] as Dictionary)[k])
	var est: Dictionary = Estado.i().a_dic()
	var sellos: Array = Array(Repertoire.active_sigils())
	sellos.sort()
	return {"nivel": String(mundo.get("nivel")), "elementos": str(Repertoire.active_elements()), "glifos": str(sellos), "huecos": Repertoire.max_sigils_per_page,
		"mejora_huecos": Mejoras.nivel("huecos_glifo"), "oro": int(est["bolsa"]["oro"]), "objetos": JSON.stringify(est["bolsa"]["items"], "", true),
		"mejoras": JSON.stringify(est["mejoras"], "", true), "flags": JSON.stringify(mias, "", true)}      # claves ordenadas: el JSON de la partida no guarda el orden de inserción


# ---------------------------------------------------------------------------------------------------------------------
#  Pasos, fallos y diagnóstico
# ---------------------------------------------------------------------------------------------------------------------

func empezar_paso(nombre: String) -> void:
	_paso = nombre
	_paso_t0 = reloj.t
	print("--- PASO: %s (t=%.0f s, casilla %s)" % [nombre, reloj.t, str(celda_jugador()) if is_instance_valid(jugador) else "-"])


func fin_paso(bien: bool, info: String = "") -> bool:
	var s: float = reloj.t - _paso_t0
	_pasos_hechos.append([_paso, s])
	_ok(_paso, bien, "%.1f s de juego%s" % [s, "  " + info if info != "" else ""])
	if not bien:
		diagnostico()
		abortado = true
	return bien


func falla(motivo: String) -> bool:
	_ok("[%s] %s" % [_paso, motivo], false)
	diagnostico()
	abortado = true
	return false


func pieza_de(id: String) -> Variant:
	var p: Variant = pz.pieza(id) if pz != null else null
	if p == null:
		falla("falta la pieza «%s» en el mapa" % id)
	return p


func diagnostico() -> void:
	if not is_instance_valid(jugador):
		print("      DIAG sin jugadora; paso %s" % _paso)
		return
	var c: Vector2i = celda_jugador()
	print("      DIAG paso=%s casilla=%s pos=%s vida=%.0f (real %.0f) muerta=%s bloqueada=%s pausa=%s tinta=%.0f" % [_paso, str(c), str(jugador.position), float(jugador.get("vida")),
		_vida_real if _protegida else float(jugador.get("vida")), str(jugador.get("muerto")), str(jugador.get("bloqueado")), str(paused),
		lanzador.tinta.actual if lanzador != null and lanzador.tinta != null else -1.0])
	for y in range(c.y - 3, c.y + 4):
		var fila: String = ""
		for x in range(c.x - 6, c.x + 7):
			var q := Vector2i(x, y)
			if q == c:
				fila += "J"
			elif not Terreno3D.en_mapa(q) or Terreno3D.letra_de(q) == "#":
				fila += "#"
			elif Terreno3D.es_agua(q):
				fila += "~"
			elif Terreno3D.bloqueada(q):
				fila += "X"
			else:
				fila += "."
		print("      DIAG %3d %s   (x %d..%d)" % [y, fila, c.x - 6, c.x + 6])
	for e in enemigos_vivos():
		if (e as Node3D).global_position.distance_to(jugador.global_position) < 10.0 * Terreno3D.casilla:
			print("      DIAG enemigo %s en %s vida %.0f" % [String(e.get("nombre")), str(Terreno3D.celda_de((e as Node3D).global_position)), float(e.get("health"))])


func resumen_pasos() -> void:
	print("PASOS (segundos de juego):")
	for p in _pasos_hechos:
		print("   %-44s %7.1f" % [p[0], p[1]])


# ---------------------------------------------------------------------------------------------------------------------
#  Vida protegida en combate
# ---------------------------------------------------------------------------------------------------------------------

func enemigos_vivos() -> Array:
	var r: Array = []
	for e in get_nodes_in_group("combate3d"):
		if is_instance_valid(e) and e is Combate3D and not (e as Combate3D).muerto and not (e as Node).is_queued_for_deletion():
			r.append(e)
	return r


func _hay_combate() -> bool:
	for e in enemigos_vivos():
		if e is Gatopedro3D or bool(e.get("quieto")):
			continue
		if (e as Node3D).global_position.distance_to(jugador.global_position) <= RADIO_COMBATE_CAS * Terreno3D.casilla:
			return true
	return false


func _vigilar_vida() -> void:
	if not is_instance_valid(jugador) or mundo == null or not is_instance_valid(mundo):
		_protegida = false
		return
	if bool(jugador.get("muerto")):
		_muertes += 1
		return
	var vida: float = float(jugador.get("vida"))
	if _protegida:
		if vida < _vida_previa:
			vida_perdida += _vida_previa - vida
		_vida_previa = vida
		if not _hay_combate():
			soltar_proteccion()
	elif _hay_combate():
		_protegida = true
		_vida_real = vida
		_vida_previa = VIDA_PROTEGIDA
		jugador.set("vida", VIDA_PROTEGIDA)


func soltar_proteccion() -> void:
	if _protegida and is_instance_valid(jugador):
		jugador.set("vida", _vida_real)
	_protegida = false


# ---------------------------------------------------------------------------------------------------------------------
#  Andar
# ---------------------------------------------------------------------------------------------------------------------

func centro(c: Vector2i) -> Vector3:
	return Terreno3D.centro_de(c, Terreno3D.y_pies(c))


func libre(c: Vector2i) -> bool:
	return Terreno3D.en_mapa(c) and Terreno3D.letra_de(c) != "#" and not Terreno3D.bloqueada(c) and not Terreno3D.es_agua(c)


## Camino (casillas, sin la de salida) a la casilla más cercana que cumpla `meta`. [] si ya se cumple; null si no hay.
func camino(meta: Callable, evitar: Dictionary = {}) -> Variant:
	var ini: Vector2i = celda_jugador()
	var de: Dictionary = {ini: ini}
	var cola: Array = [ini]
	var i: int = 0
	while i < cola.size():
		var c: Vector2i = cola[i]
		i += 1
		if bool(meta.call(c)):
			var r: Array = []
			while c != ini:
				r.push_front(c)
				c = de[c]
			return r
		for d in DIRS:
			var q: Vector2i = c + (d as Vector2i)
			if not de.has(q) and libre(q) and not evitar.has(q):
				de[q] = c
				cola.append(q)
	return null


func teclas_hacia(dir: Vector3, correr: bool) -> void:
	var g: float = float(jugador.call("_giro_camara"))
	var e: Vector3 = dir.rotated(Vector3.UP, -deg_to_rad(g)).normalized()
	_tecla(KEY_D, e.x > 0.38)
	_tecla(KEY_A, e.x < -0.38)
	_tecla(KEY_S, e.z > 0.38)
	_tecla(KEY_W, e.z < -0.38)
	_tecla(KEY_SHIFT, correr)


func parar() -> void:
	for k in [KEY_W, KEY_A, KEY_S, KEY_D, KEY_SHIFT]:
		_tecla(k, false)


func pulsar_e() -> void:
	_tecla(KEY_E, true)
	await avanzar(2)
	_tecla(KEY_E, false)
	await avanzar(2)


## ¿La tiene parada una ceremonia, un cartel o una secuencia?
func sin_control() -> bool:
	return paused or bool(jugador.get("bloqueado"))


## Anda con las teclas hasta una casilla que cumpla `meta`. `tope` en s de juego. `parcial` = se llama a trozos (combate): no llegar no es un fallo.
## Devuelve true si llegó (o si el nivel cambió por el camino).
func ir(meta: Callable, que: String, tope: float = 90.0, parcial: bool = false) -> bool:
	var t0: float = reloj.t
	var evitar: Dictionary = {}
	var ultima: Vector3 = jugador.position
	var t_ultima: float = reloj.t
	var t_e: float = reloj.t
	var t_ruta: float = -1.0
	var ruta: Array = []
	while reloj.t - t0 < tope:
		if Niveles.en_curso or not is_instance_valid(jugador):
			parar()
			return true
		if bool(jugador.get("muerto")):
			parar()
			return false if parcial else falla("ha muerto camino de %s" % que)
		if sin_control():
			parar()
			if reloj.t - t_e > 0.8 or paused:
				t_e = reloj.t
				await pulsar_e()
			else:
				await process_frame
			t_ultima = reloj.t
			continue
		if t_ruta < 0.0 or reloj.t - t_ruta > 0.4:
			t_ruta = reloj.t
			var r: Variant = camino(meta, evitar)
			if r == null and not evitar.is_empty():
				evitar.clear()
				r = camino(meta, evitar)
			if r == null:
				parar()
				return false if parcial else falla("no hay camino libre hasta %s" % que)
			ruta = r
		var c: Vector2i = celda_jugador()
		if not ruta.is_empty() and ruta.has(c):
			ruta = ruta.slice(ruta.find(c) + 1)
		var objetivo: Vector2i = ruta[0] if not ruta.is_empty() else c
		var resta: Vector3 = centro(objetivo) - jugador.position
		resta.y = 0.0
		if ruta.is_empty() and resta.length() < 0.2 * Terreno3D.casilla:
			parar()
			await avanzar(4)
			return true
		teclas_hacia(resta, ruta.size() > 3)
		await process_frame
		if not is_instance_valid(jugador):
			parar()
			return true
		if jugador.position.distance_to(ultima) > 0.25 * Terreno3D.casilla:
			ultima = jugador.position
			t_ultima = reloj.t
		elif reloj.t - t_ultima > 1.2:
			t_ultima = reloj.t
			parar()
			if not await combatir_estorbo():
				if not ruta.is_empty():
					print("      atascada en %s hacia %s: se rodea" % [str(celda_jugador()), str(ruta[0])])
					evitar[ruta[0]] = true
			t_ruta = -1.0
		var cerca: Combate3D = _hostil_encima()
		if cerca != null and not parcial:
			parar()
			await atacar(cerca, 6.0)
			t_ruta = -1.0
			t_ultima = reloj.t
	parar()
	return false if parcial else falla("tope de %.0f s andando hasta %s" % [tope, que])


func ir_a_celda(c: Vector2i, que: String, tope: float = 90.0) -> bool:
	return await ir(func(q: Vector2i) -> bool: return q == c, "%s %s" % [que, str(c)], tope)


func junto_a(c: Vector2i) -> Callable:
	return func(q: Vector2i) -> bool: return absi(q.x - c.x) + absi(q.y - c.y) == 1 and libre(q)


## Casillas desde las que se ve `obj` (un punto del mundo) a una distancia entre `a` y `b` casillas.
func a_tiro(obj: Vector3, a: float, b: float) -> Callable:
	var co: Vector2i = Terreno3D.celda_de(obj)
	return func(q: Vector2i) -> bool:
		var p: Vector3 = centro(q)
		var d: float = Vector2(p.x - obj.x, p.z - obj.z).length() / Terreno3D.casilla
		return d >= a and d <= b and Terreno3D.linea_libre(p, obj, {co: true})


# ---------------------------------------------------------------------------------------------------------------------
#  Magia y combate
# ---------------------------------------------------------------------------------------------------------------------

func _raton(mundo_p: Vector3) -> void:
	var p: Vector2 = lanzador.camara.unproject_position(Vector3(mundo_p.x, float(jugador.call("y_pies_actual")), mundo_p.z))
	var ev := InputEventMouseMotion.new()
	ev.position = root.get_final_transform() * p
	ev.global_position = ev.position
	Input.parse_input_event(ev)


## Escribe la página 1 (fuego + `glifos`) y la lanza con la tecla 1 apuntando con el ratón a `objetivo`. true si el hechizo salió (se cobra la recarga).
func lanzar_real(glifos: Array, objetivo: Vector3) -> bool:
	for g in glifos:
		if not Repertoire.sigil_active(Sigils.repertorio_de(String(g))):
			return false
	var t0: float = reloj.t
	while (not bool(jugador.call("puede_lanzar")) or float(lanzador.cooldown_left[0]) > 0.0) and reloj.t - t0 < 6.0:
		await process_frame
	lanzador.select_page(0)
	lanzador.clear_sequence()
	lanzador.place_element("fuego")
	for g in glifos:
		lanzador.place_sigil(String(g))
	if lanzador.sigils_used() != glifos.size():
		return false
	_raton(objetivo)
	await avanzar(2)
	_tecla(KEY_1, true)
	await avanzar(3)
	_raton(objetivo)
	await avanzar(1)
	var apunta: Vector3 = lanzador._direccion_actual()
	var quiere: Vector3 = Vector3(objetivo.x - jugador.position.x, 0, objetivo.z - jugador.position.z).normalized()
	if quiere.length() > 0.5 and apunta.dot(quiere) < 0.98:
		print("      AVISO el ratón no apunta donde se pide: apunta %s quiere %s" % [str(apunta), str(quiere)])
	_tecla(KEY_1, false)
	t0 = reloj.t
	while reloj.t - t0 < 1.5:
		if float(lanzador.cooldown_left[0]) > 0.0:
			await avanzar(6)
			return true
		await process_frame
	return false


func _hostil_encima() -> Combate3D:
	for e in enemigos_vivos():
		if e is Gatopedro3D or bool(e.get("quieto")) or e.get("_jefe_elem") != null:
			continue
		if (e as Node3D).global_position.distance_to(jugador.global_position) <= 1.6 * Terreno3D.casilla:
			return e
	return null


## Atascada: si el estorbo es un enemigo, se le ataca. false si no había ninguno cerca.
func combatir_estorbo() -> bool:
	for e in enemigos_vivos():
		if e.get("_jefe_elem") == null and (e as Node3D).global_position.distance_to(jugador.global_position) <= 2.0 * Terreno3D.casilla:
			print("      estorba %s en %s" % [String(e.get("nombre")), str(Terreno3D.celda_de((e as Node3D).global_position))])
			await atacar(e, 8.0)
			return true
	return false


## Ataque genérico a un enemigo que no es jefe: flecha de fuego (o el golpe F si no sale), hasta que caiga, se aleje o pasen `tope` s.
func atacar(e: Combate3D, tope: float) -> void:
	var t0: float = reloj.t
	while is_instance_valid(e) and not e.muerto and reloj.t - t0 < tope and not bool(jugador.get("muerto")):
		if e.global_position.distance_to(jugador.global_position) > 4.0 * Terreno3D.casilla:
			return
		if sin_control():
			await pulsar_e()
			continue
		if not await lanzar_real(["flecha"], e.global_position):
			teclas_hacia(e.global_position - jugador.position, false)
			await avanzar(2)
			parar()
			_tecla(KEY_F, true)
			await avanzar(2)
			_tecla(KEY_F, false)
			await avanzar(10)


## Pulsa E junto a un cofre o tintero y atiende su ceremonia hasta que `hecho` sea cierto.
func usar_con_e(hecho: Callable, tope: float = 60.0) -> bool:
	var t0: float = reloj.t
	while reloj.t - t0 < tope:
		if bool(hecho.call()):
			await avanzar(15)
			return true
		await pulsar_e()
		await avanzar(8)
	return false
