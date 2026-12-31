extends "res://herramientas/escenario_base.gd"
## 22/12/2026 · EL FINAL DE LA BUILD Y EL OBJETIVO DE GONDEMUNDE (hito 9, bloque «final»). Se escribió antes que el código y se lee con la constante `HiloDemo.FIN_DE_LA_BUILD`: nada de nombres fijos.
##   python turno.py final 900 -- --fixed-fps 30 --script res://herramientas/prueba_final_gondemunde.gd
## 1. Los datos: tres finales con su flag válida y su texto; el de esta build existe; el de Ruinas_01 no nombra la ciénaga.
## 2. El objetivo escrito de Gondemunde (`HiloDemo.texto_gondemunde`, sin motor): cada momento tiene el suyo, en los dos órdenes de las obras, y es idempotente.
## 3. Ruinas_01 montada: la salida de la última reja es el final (sin viajar) solo si la build acaba ahí; se vuelve a Monte Sumicio por `a_sumicio`; se llega por `desde_sumicio`, lejos de ella.
## 4. El final: con la reja cerrada no sale aunque se roce; abierta, sí; no sale dos veces a la vez; se repite; si se queda quieta encima no se vuelve a disparar.
## 5. «Continuar»: lo que se guarda deja a la jugadora en el patio, delante de la reja, y al cargar no se dispara nada.
## 6. LA TIERRA EN LA PLACA DEL UMBRAL (lo que pide el hito): se MIDE si la tierra sola pesa. No suma fallo (es una medida); sí lo es que la receta de siempre (tierra + muro) abra.
## 31/12/2026: la build acaba en Monte Sumicio. Esta prueba sigue mirando el final de Gondemunde entero, puesto con `HiloDemo.fin_de_prueba`; el de Sumicio, andando, está en prueba_sumicio_agua.gd.
## 7. Los otros dos valores de FIN_DE_LA_BUILD, con `HiloDemo.fin_de_prueba`.
## No se comprueba aquí el temporizador de 12 s hasta el menú (en headless no existe): pausa y vuelta al menú, solo leídos en `FinDemo`.

const CARPETA: String = "user://partidas_prueba_final/"          ## las partidas de esta prueba no tocan las de verdad
const CASILLA_UMBRAL: Vector2i = Vector2i(9, 0)
const CASILLA_ANTES: Vector2i = Vector2i(9, 1)
const T_PIEDRA_S: float = 20.0            ## s que se mira la placa tras cada hechizo de tierra

var pz: Node
var obras: Node
var _usadas: Array = []


func _escenario() -> void:
	kit_de_pruebas = true
	Partida.carpeta = CARPETA
	Partida.ruta_flags_v1 = CARPETA + "flags.json"
	Partida.ruta_misiones_v1 = CARPETA + "misiones.json"
	_datos()
	HiloDemo.fin_de_prueba = HiloDemo.FIN_RUINAS01
	_objetivos()
	Flags.nuevo()
	Estado.nuevo()
	Misiones.nuevo()
	await _montar()
	await _salidas_y_entradas()
	await _final()
	await _continuar()
	await _otros_finales()
	await _plantas()
	await _tierra_en_la_placa()
	for n in range(Partida.RANURAS_MAX + 2):
		Partida.borrar(n)


# ---------------------------------------------------------------------------------------------------------------------
#  1 · Los datos
# ---------------------------------------------------------------------------------------------------------------------

func _datos() -> void:
	_ok("1.0 la build acaba en uno de los tres finales", HiloDemo.FINALES.has(HiloDemo.FIN_DE_LA_BUILD), HiloDemo.FIN_DE_LA_BUILD)
	_ok("1.0b esta entrega acaba en MonteSumicio", HiloDemo.FIN_DE_LA_BUILD == "MonteSumicio", HiloDemo.FIN_DE_LA_BUILD)
	var flags: Array = []
	for k in HiloDemo.FINALES:
		var d: Dictionary = HiloDemo.FINALES[k]
		_ok("1.1 el final «%s» tiene flag válida y texto" % k, Flags.nombre_valido(String(d["flag"])) and String(d["texto"]) != "", String(d["flag"]))
		_ok("1.2 su flag no se repite", not flags.has(d["flag"]))
		flags.append(d["flag"])
	_ok("1.3 el texto de Ruinas_01 no habla de la ciénaga", not String(HiloDemo.FINALES["Ruinas_01"]["texto"]).to_lower().contains("ciénaga"))
	_ok("1.4 el del pantano sigue siendo el de siempre", String(HiloDemo.FINALES["TransitoPantano"]["flag"]) == FinDemo.F_FIN and String(HiloDemo.FINALES["TransitoPantano"]["texto"]) == FinDemo.TEXTO)
	var c: Vector2i = HiloDemo.FINALES["Ruinas_01"]["casilla"]
	_ok("1.5 «Continuar» deja a la jugadora en el patio, delante de la reja y no encima de ella", c.y > CASILLA_UMBRAL.y + 1 and c.x >= 8 and c.x <= 10, str(c))
	for k2 in ["Ruinas_01", "GondCasas", "GondPrision", "GondTorre"]:
		_ok("1.6 el hilo sincroniza en %s" % k2, HiloDemo.NIVELES.has(k2))
	_ok("1.7 no queda ningún comentario que diga que Gondemunde queda fuera", not FileAccess.get_file_as_string("res://nucleo/hilo_demo.gd").contains("quedan fuera de esta build") and not FileAccess.get_file_as_string("res://nucleo/hilo_demo.gd").contains("fuera de esta build"))


# ---------------------------------------------------------------------------------------------------------------------
#  2 · El objetivo escrito
# ---------------------------------------------------------------------------------------------------------------------

## El texto de la puerta de la torre con esos sitios por hacer.
func _cerrojos(hechas: int, faltan: String) -> String:
	return HiloDemo.TXT_G_CERROJOS % [hechas, faltan]


func _objetivos() -> void:
	# Prisión primero: el pozo, luego antorchas y molino.
	Flags.nuevo()
	var mi: Misiones = Misiones.nuevo()
	HiloDemo.sincronizar("MonteSumicio")
	_ok("2.0 en Monte Sumicio no hay misión de Gondemunde", not mi.existe(HiloDemo.M_GONDEMUNDE))
	HiloDemo.sincronizar("Ruinas_01")
	_ok("2.1 al pisar Gondemunde nace, activa y seguida", mi.estado(HiloDemo.M_GONDEMUNDE) == "activa" and mi.seguida_id() == HiloDemo.M_GONDEMUNDE)
	_ok("2.2 al llegar: abrir la puerta de la torre, 0/3", mi.objetivo_actual(HiloDemo.M_GONDEMUNDE) == _cerrojos(0, "Faltan el molino, el pozo y las antorchas de la cárcel"), mi.objetivo_actual(HiloDemo.M_GONDEMUNDE))
	_ok("2.2b llegar sin la misión del camino no la crea para cerrarla al instante", not mi.existe(HiloDemo.M_CAMINO))
	var antes: Dictionary = mi.get_mision(HiloDemo.M_GONDEMUNDE)
	HiloDemo.sincronizar("Ruinas_01")
	HiloDemo.sincronizar("GondCasas")
	_ok("2.3 sincronizar no la duplica ni la reabre (una sola misión, un solo objetivo)", (mi.get_mision(HiloDemo.M_GONDEMUNDE)["objetivos"] as Array).size() == 1 and mi.ids().count(HiloDemo.M_GONDEMUNDE) == 1, str(antes == mi.get_mision(HiloDemo.M_GONDEMUNDE)))
	HiloDemo.sincronizar("GondCasas")
	_ok("2.4 en una casa: el cofre o la calle", mi.objetivo_actual(HiloDemo.M_GONDEMUNDE) == HiloDemo.TXT_G_CASA, mi.objetivo_actual(HiloDemo.M_GONDEMUNDE))
	HiloDemo.sincronizar("GondPrision")
	_ok("2.5 en la prisión con el aljibe vacío: llenarlo", mi.objetivo_actual(HiloDemo.M_GONDEMUNDE) == HiloDemo.TXT_G_PRISION, mi.objetivo_actual(HiloDemo.M_GONDEMUNDE))
	Flags.i().poner(HiloDemo.FLAG_ALJIBE_LLENO)
	HiloDemo.sincronizar("GondPrision")
	_ok("2.6 con el aljibe lleno: salir y seguir con la torre", mi.objetivo_actual(HiloDemo.M_GONDEMUNDE) == HiloDemo.TXT_G_SAL_PRISION, mi.objetivo_actual(HiloDemo.M_GONDEMUNDE))
	Flags.i().poner(HiloDemo.FLAG_OBRA_POZO)
	HiloDemo.sincronizar("Ruinas_01")
	_ok("2.7 una obra: 1/3", mi.objetivo_actual(HiloDemo.M_GONDEMUNDE) == _cerrojos(1, "Faltan el molino y las antorchas de la cárcel"), mi.objetivo_actual(HiloDemo.M_GONDEMUNDE))
	Flags.i().poner(HiloDemo.FLAG_OBRA_ANTORCHAS)
	HiloDemo.sincronizar("Ruinas_01")
	_ok("2.8 dos obras: 2/3", mi.objetivo_actual(HiloDemo.M_GONDEMUNDE) == _cerrojos(2, "Falta el molino"), mi.objetivo_actual(HiloDemo.M_GONDEMUNDE))
	Flags.i().poner(HiloDemo.FLAG_OBRA_MOLINO)
	HiloDemo.sincronizar("Ruinas_01")
	_ok("2.9 las tres: subir a la cima", mi.objetivo_actual(HiloDemo.M_GONDEMUNDE) == HiloDemo.TXT_G_CIMA, mi.objetivo_actual(HiloDemo.M_GONDEMUNDE))
	HiloDemo.sincronizar("GondTorre")
	_ok("2.10 dentro de la torre, lo mismo", mi.objetivo_actual(HiloDemo.M_GONDEMUNDE) == HiloDemo.TXT_G_CIMA)
	Flags.i().poner(HiloDemo.FLAG_SELLO_TIERRA)
	HiloDemo.sincronizar("GondTorre")
	_ok("2.11 con la tierra, en la torre: bajar", mi.objetivo_actual(HiloDemo.M_GONDEMUNDE) == HiloDemo.TXT_G_BAJA, mi.objetivo_actual(HiloDemo.M_GONDEMUNDE))
	HiloDemo.sincronizar("Ruinas_01")
	_ok("2.12 con la tierra, en la calle: la última reja", mi.objetivo_actual(HiloDemo.M_GONDEMUNDE) == HiloDemo.TXT_G_REJA, mi.objetivo_actual(HiloDemo.M_GONDEMUNDE))
	Flags.i().poner(HiloDemo.FLAG_UMBRAL_ABIERTO)
	HiloDemo.sincronizar("Ruinas_01")
	_ok("2.13 con la reja abierta: cruzarla", mi.objetivo_actual(HiloDemo.M_GONDEMUNDE) == HiloDemo.TXT_G_CRUZA, mi.objetivo_actual(HiloDemo.M_GONDEMUNDE))
	_ok("2.14 el final de Ruinas_01 aún no está puesto: la misión sigue abierta", mi.estado(HiloDemo.M_GONDEMUNDE) == "activa")
	Flags.i().poner(String(HiloDemo.FINALES["Ruinas_01"]["flag"]))
	HiloDemo.sincronizar("Ruinas_01")
	_ok("2.15 con el final puesto, la misión se completa", mi.estado(HiloDemo.M_GONDEMUNDE) == "completa")
	Flags.nuevo()
	HiloDemo.sincronizar("Ruinas_01")
	_ok("2.16 una misión completa no se reabre aunque se sincronice con otras flags", mi.estado(HiloDemo.M_GONDEMUNDE) == "completa")
	# El otro orden de las obras (molino primero) llega al mismo texto con la misma cuenta.
	Flags.nuevo()
	mi = Misiones.nuevo()
	Flags.i().poner(HiloDemo.FLAG_OBRA_MOLINO)
	HiloDemo.sincronizar("Ruinas_01")
	_ok("2.17 molino primero: 1/3", mi.objetivo_actual(HiloDemo.M_GONDEMUNDE) == _cerrojos(1, "Faltan el pozo y las antorchas de la cárcel"))
	Flags.i().poner(HiloDemo.FLAG_OBRA_ANTORCHAS)
	Flags.i().poner(HiloDemo.FLAG_OBRA_POZO)
	HiloDemo.sincronizar("Ruinas_01")
	_ok("2.18 molino, antorchas y pozo: la cima", mi.objetivo_actual(HiloDemo.M_GONDEMUNDE) == HiloDemo.TXT_G_CIMA)
	# Tras guardar y cargar, la misma flag da el mismo texto (todo se deriva de flags).
	var guardada: Dictionary = mi.a_dic()
	var mi2: Misiones = Misiones.nuevo()
	mi2.desde_dic(guardada)
	HiloDemo.sincronizar("Ruinas_01")
	_ok("2.19 al cargar, la misión sigue y dice lo mismo", mi2.estado(HiloDemo.M_GONDEMUNDE) == "activa" and mi2.objetivo_actual(HiloDemo.M_GONDEMUNDE) == HiloDemo.TXT_G_CIMA, mi2.objetivo_actual(HiloDemo.M_GONDEMUNDE))


## 23/12/2026: el objetivo también cambia en las tres plantas MONTADAS (casas y prisión se quedaban con el texto de la calle: el nodo del hilo solo estaba en la torre).
func _plantas() -> void:
	Flags.nuevo()
	Estado.nuevo()
	Misiones.nuevo()
	for par in [["GondCasas", HiloDemo.TXT_G_CASA], ["GondPrision", HiloDemo.TXT_G_PRISION], ["GondTorre", HiloDemo.TXT_G_CIMA]]:
		if par[0] == "GondTorre":
			for f in [HiloDemo.FLAG_OBRA_MOLINO, HiloDemo.FLAG_OBRA_POZO, HiloDemo.FLAG_OBRA_ANTORCHAS]:
				Flags.i().poner(f)
		if is_instance_valid(maqueta):
			maqueta.queue_free()
			await avanzar(10)
		await cargar(Niveles.escena_de(par[0]), false)
		current_scene = maqueta
		_ok("8.1 en %s el objetivo es el suyo y sin flecha" % par[0], await _esperar(func(): return Misiones.i().objetivo_actual(HiloDemo.M_GONDEMUNDE) == par[1], 5.0) and Misiones.i().punto_objetivo(HiloDemo.M_GONDEMUNDE) == null, Misiones.i().objetivo_actual(HiloDemo.M_GONDEMUNDE))


# ---------------------------------------------------------------------------------------------------------------------
#  3 · Ruinas_01 montada
# ---------------------------------------------------------------------------------------------------------------------

func _montar() -> void:
	await cargar(Niveles.escena_de("Ruinas_01"), false)
	current_scene = maqueta
	for e in get_nodes_in_group("combate3d"):
		e.queue_free()
	pz = maqueta.get_node_or_null("Puzles")
	obras = maqueta.get_node_or_null("ObrasGondemunde")
	_ok("3.0 el nivel tiene Puzles y obras", pz != null and obras != null)
	var n: int = 0
	while n < 600 and not bool(obras.get("listo")):
		await process_frame
		n += 1
	await avanzar(20)


func _salida(nombre: String) -> Node:
	for s in get_nodes_in_group("salida_nivel"):
		if is_instance_valid(s) and String(s.name) == nombre and maqueta.is_ancestor_of(s):
			return s
	return null


func _salidas_y_entradas() -> void:
	var sa: Node = _salida(HiloDemo.SALIDA_TRANSITO)
	_ok("3.1 existe la salida de la última reja y conserva su destino (el pantano, aparcado)", sa != null and String(sa.get("destino")) == "TransitoPantano:desde_ruinas01", String(sa.get("destino")) if sa else "")
	if sa != null:
		var es_final: bool = sa.get_script() == FinDemo.FinSalida
		_ok("3.2 es el final SOLO si la build acaba en Ruinas_01", es_final == HiloDemo.acaba_en(HiloDemo.FIN_RUINAS01), "final=%s" % str(es_final))
		_ok("3.3 la pieza del puzle apunta al nodo nuevo", (pz as Puzle3D).nodo(HiloDemo.SALIDA_TRANSITO) == sa)
		_ok("3.3b sus casillas son las tres de la reja", (sa.get("celdas") as Array) == [Vector2i(8, 0), Vector2i(9, 0), Vector2i(10, 0)], str(sa.get("celdas")))
		sa.connect("usada", func(d: String): _usadas.append(d))
	var su: Node = _salida(HiloDemo.SALIDA_SUMICIO)
	_ok("3.4 por el sur se vuelve a Monte Sumicio (desde_gondemunde)", su != null and String(su.get("destino")) == "MonteSumicio:" + HiloDemo.ENTRADA_DESDE_GONDEMUNDE, String(su.get("destino")) if su else "")
	_ok("3.5 ya no hay salida a la sala vieja del Canouro", _salida("a_canouro") == null)
	var e: Node = Niveles._entrada(self, HiloDemo.ENTRADA_DESDE_SUMICIO)
	_ok("3.6 hay entrada desde_sumicio, libre y a 3 casillas de la salida del sur", e != null and not Terreno3D.bloqueada(e.get("celda")) and absi(int(e.get("celda").y) - 29) >= 3, str(e.get("celda")) if e else "")
	_ok("3.7 sigue la entrada desde_canouro (partidas guardadas allí)", Niveles._entrada(self, "desde_canouro") != null)
	if su != null and e != null:
		colocar_jugador(e.get("celda"))
		await avanzar_s(2.0)
		_ok("3.8 al llegar desde Sumicio no se viaja", int(su.get("veces")) == 0 and not Niveles.en_curso)
		await avanzar_s(1.0)
	_ok("3.9 el nodo del hilo está en el nivel y la misión de Gondemunde nace", maqueta.get_node_or_null("HiloDemoNivel") != null and await _esperar(func(): return Misiones.i().existe(HiloDemo.M_GONDEMUNDE), 3.0))
	_ok("3.10b la flecha del borde lleva a la puerta de la torre", await _esperar(func(): return _celda_del_punto() == HiloDemo.CASILLA_TORRE, 2.0), str(_celda_del_punto()))
	Flags.i().poner(HiloDemo.FLAG_SELLO_TIERRA)
	_ok("3.10c con la tierra, a la última reja", await _esperar(func(): return _celda_del_punto() == HiloDemo.CASILLA_PATIO, 2.0), str(_celda_del_punto()))
	Flags.i().quitar(HiloDemo.FLAG_SELLO_TIERRA)
	await avanzar_s(1.0)
	_ok("3.10 su objetivo es el de llegar", Misiones.i().objetivo_actual(HiloDemo.M_GONDEMUNDE) == _cerrojos(0, "Faltan el molino, el pozo y las antorchas de la cárcel"), Misiones.i().objetivo_actual(HiloDemo.M_GONDEMUNDE))


func _celda_del_punto() -> Vector2i:
	var p: Variant = Misiones.i().punto_objetivo(HiloDemo.M_GONDEMUNDE)
	return Terreno3D.celda_de(p as Vector3) if p is Vector3 else Vector2i(-1, -1)


func _esperar(cond: Callable, max_s: float) -> bool:
	var t0: float = reloj.t
	while reloj.t - t0 < max_s:
		if bool(cond.call()):
			return true
		await process_frame
	return bool(cond.call())


# ---------------------------------------------------------------------------------------------------------------------
#  4 · El final
# ---------------------------------------------------------------------------------------------------------------------

func _ir_a(c: Vector2i, s: float = 1.5) -> void:
	colocar_jugador(c)
	await avanzar_s(s)


func _final() -> void:
	if not HiloDemo.acaba_en(HiloDemo.FIN_RUINAS01):
		print("   (la build no acaba en Ruinas_01: se salta la parte 4 y la 5)")
		return
	var sa: Node = _salida(HiloDemo.SALIDA_TRANSITO)
	var viajes0: int = Niveles.viajes.size()
	# Con la reja cerrada, rozar los barrotes (la casilla de la reja) no es cruzar.
	await _ir_a(CASILLA_ANTES)
	await _ir_a(CASILLA_UMBRAL)
	_ok("4.1 con la reja cerrada no sale el final aunque se pise su casilla", not FinDemo.en_marcha and not FinDemo.terminada(HiloDemo.FIN_RUINAS01) and int(sa.get("veces")) == 0, "veces %d" % int(sa.get("veces")))
	# 22/12/2026: se sale de la reja ANTES de abrirla (en el juego no se puede estar dentro de una reja cerrada); si no, abrirla con la jugadora encima es otro caso, no el de cruzar.
	await _ir_a(CASILLA_ANTES)
	for k in [1, 2, 3]:
		pz.nodo("rj_u%d" % k).call("abrir")
	await avanzar_s(1.0)
	_ok("4.2 abierta, antes de cruzar todavía no hay final", not FinDemo.en_marcha)
	await _ir_a(CASILLA_UMBRAL)
	_ok("4.3 al cruzar la última reja sale el final de Ruinas_01", FinDemo.en_marcha and FinDemo.fin_actual == HiloDemo.FIN_RUINAS01 and FinDemo.terminada(HiloDemo.FIN_RUINAS01))
	_ok("4.3b el rótulo va por debajo del menú de pausa", FinDemo.rotulo != null and (FinDemo.rotulo.get_parent().get_parent() as CanvasLayer).layer < (lanzador.get("pausa") as CanvasLayer).layer)
	_ok("4.4 con su rótulo", FinDemo.rotulo != null and FinDemo.rotulo.text == FinDemo.TITULO)
	_ok("4.5 y NO se viaja (ni al pantano ni a ningún sitio)", Niveles.viajes.size() == viajes0 and not Niveles.en_curso and _usadas == ["fin:Ruinas_01"], str(_usadas))
	_ok("4.6 la flag es la de este final y no la del pantano", Flags.i().tiene(String(HiloDemo.FINALES["Ruinas_01"]["flag"])) and not Flags.i().tiene(FinDemo.F_FIN))
	var donde: Dictionary = FinDemo._guardar
	var c0: Vector2i = HiloDemo.FINALES["Ruinas_01"]["casilla"]
	_ok("4.7 lo que se guardará deja a la jugadora en el patio, no en la salida", donde.has("posicion") and Terreno3D.celda_de(donde["posicion"]) == c0 and String(donde.get("entrada", "")) == "desde_prision", str(donde))
	# No sale otro encima.
	await _ir_a(CASILLA_ANTES)
	await _ir_a(CASILLA_UMBRAL)
	_ok("4.8 con un final en pantalla, cruzar otra vez no pone otro encima", FinDemo.en_marcha and _usadas == ["fin:Ruinas_01"], str(_usadas))
	# Se repite: al quitarse el rótulo (salir del nivel, volver al menú…) queda libre.
	FinDemo._quitar_rotulo(self)
	_ok("4.9 al quitar el rótulo el final queda libre", not FinDemo.en_marcha and FinDemo.rotulo == null)
	await avanzar_s(2.5)
	_ok("4.10 quieta encima de la reja no se dispara sola otra vez", not FinDemo.en_marcha)
	await _ir_a(CASILLA_ANTES)
	await _ir_a(CASILLA_UMBRAL)
	_ok("4.11 saliendo y cruzando de nuevo, el final se repite", FinDemo.en_marcha and _usadas == ["fin:Ruinas_01", "fin:Ruinas_01"], str(_usadas))
	await avanzar_s(1.0)
	_ok("4.12 la misión de Gondemunde se cierra con el final", await _esperar(func(): return Misiones.i().estado(HiloDemo.M_GONDEMUNDE) == "completa", 3.0), Misiones.i().estado(HiloDemo.M_GONDEMUNDE))
	# Respeta la pausa: el temporizador del menú no cuenta con el juego pausado (solo leído; en headless no hay temporizador).
	_ok("4.13 el temporizador de vuelta al menú no es `process_always` (leído en fin_demo.gd)", FileAccess.get_file_as_string("res://nucleo/fin_demo.gd").contains("create_timer(T_A_MENU, false)"))


# ---------------------------------------------------------------------------------------------------------------------
#  5 · Continuar
# ---------------------------------------------------------------------------------------------------------------------

func _continuar() -> void:
	if not HiloDemo.acaba_en(HiloDemo.FIN_RUINAS01):
		return
	FinDemo._quitar_rotulo(self)
	# El guardado de verdad (el de la ranura «auto»), como en una partida: misión abierta, la reja recién abierta y el final por primera vez. Lo que se lee es lo que quedaría al cerrar la ventana.
	Flags.i().quitar(String(HiloDemo.FINALES["Ruinas_01"]["flag"]))
	Flags.i().quitar(HiloDemo.FLAG_UMBRAL_ABIERTO)
	Misiones.nuevo()
	Partida.vigilar_misiones()
	HiloDemo.sincronizar("Ruinas_01")
	Partida.AUTOGUARDADO_EN_HEADLESS = true
	await _ir_a(CASILLA_ANTES)
	Flags.i().poner(HiloDemo.FLAG_UMBRAL_ABIERTO)             # programa el autoguardado de la reja, que vence con el final ya en pantalla
	await _ir_a(CASILLA_UMBRAL, 0.5)
	_ok("5.0 al cruzar se guarda «para continuar» en el patio", FinDemo.en_marcha and _celda_guardada() == HiloDemo.FINALES["Ruinas_01"]["casilla"], str(_celda_guardada()))
	await avanzar_s(4.0)
	_ok("5.0b y no lo pisan ni la misión que se cierra ni la flag de la reja", _celda_guardada() == HiloDemo.FINALES["Ruinas_01"]["casilla"], str(_celda_guardada()))
	Partida.guardar_al_cerrar(self)
	_ok("5.0c ni cerrar la ventana con el rótulo puesto", _celda_guardada() == HiloDemo.FINALES["Ruinas_01"]["casilla"], str(_celda_guardada()))
	FinDemo._quitar_rotulo(self)
	_ok("5.0d al acabar, el autoguardado vuelve", Partida.AUTOGUARDADO)
	Partida.AUTOGUARDADO_EN_HEADLESS = false
	maqueta.queue_free()
	await avanzar(10)
	FinDemo._quitar_rotulo(self)
	Partida.preparar_carga(Partida.RANURA_AUTO)
	await _montar()
	await avanzar_s(1.0)
	var j: Vector2i = celda_jugador()
	_ok("5.1 «Continuar» devuelve a la jugadora al patio, delante de la reja", j == HiloDemo.FINALES["Ruinas_01"]["casilla"], str(j))
	_ok("5.1b y no dentro del pozo ni de otra cosa sólida (22/12: caía en el pozo)", not Terreno3D.bloqueada(j), str(j))
	_ok("5.2 dentro del mapa y con la reja abierta detrás", Terreno3D.en_mapa(j) and not Terreno3D.bloqueada(CASILLA_UMBRAL))
	_ok("5.3 la partida sigue con el final puesto", Flags.i().tiene(String(HiloDemo.FINALES["Ruinas_01"]["flag"])))
	var sa: Node = _salida(HiloDemo.SALIDA_TRANSITO)
	await avanzar_s(3.0)
	_ok("5.4 la salida no se dispara sola al continuar", sa != null and int(sa.get("veces")) == 0 and not FinDemo.en_marcha)
	_usadas.clear()
	sa.connect("usada", func(d: String): _usadas.append(d))
	await _ir_a(CASILLA_UMBRAL)
	_ok("5.5 y cruzando otra vez se ve el final por segunda vez", FinDemo.en_marcha and _usadas == ["fin:Ruinas_01"], str(_usadas))
	FinDemo._quitar_rotulo(self)


func _celda_guardada() -> Vector2i:
	var p: Array = (Partida.leer(Partida.RANURA_AUTO).get("jugadora", {}) as Dictionary).get("posicion", []) as Array
	return Terreno3D.celda_de(Vector3(float(p[0]), float(p[1]), float(p[2]))) if p.size() >= 3 else Vector2i(-1, -1)


# ---------------------------------------------------------------------------------------------------------------------
#  7 · Los otros dos finales (sin tocar la constante: `HiloDemo.fin_de_prueba`)
# ---------------------------------------------------------------------------------------------------------------------

func _otros_finales() -> void:
	# «TransitoPantano»: la última reja sigue siendo la salida del mapa.
	HiloDemo.fin_de_prueba = HiloDemo.FIN_PANTANO
	await _nivel_limpio()
	var sa: Node = _salida(HiloDemo.SALIDA_TRANSITO)
	_ok("7.1 con el final en el pantano, la última reja es la salida de siempre (viaja)", sa != null and sa.get_script() != FinDemo.FinSalida and String(sa.get("destino")) == "TransitoPantano:desde_ruinas01")
	# «MonteSumicio»: el mismo cambio de salida que hará Sumicio con su camino, aquí con una salida suelta en la calle.
	HiloDemo.fin_de_prueba = HiloDemo.FIN_SUMICIO
	_ok("7.2 con el final en Sumicio, la última reja tampoco se toca", FinDemo.sustituir_salida(sa, HiloDemo.FIN_RUINAS01) == sa)
	var camino := SalidaNivel3D.new()
	camino.name = "a_gondemunde"
	camino.preparar([Vector2i(9, 20)], "Ruinas_01:desde_sumicio", SalidaNivel3D.MODO_PISAR, true, maqueta)
	maqueta.add_child(camino)
	var fin: Node = FinDemo.sustituir_salida(camino, HiloDemo.FIN_SUMICIO)
	await _ir_a(Vector2i(9, 23))
	await _ir_a(Vector2i(9, 20))
	_ok("7.3 tomar el camino enseña el final de Sumicio, con su flag, y no viaja", fin != camino and FinDemo.fin_actual == HiloDemo.FIN_SUMICIO and FinDemo.terminada(HiloDemo.FIN_SUMICIO)
		and not FinDemo.terminada(HiloDemo.FIN_RUINAS01) and not Niveles.en_curso)
	FinDemo._quitar_rotulo(self)
	HiloDemo.fin_de_prueba = HiloDemo.FIN_RUINAS01


# ---------------------------------------------------------------------------------------------------------------------
#  6 · La tierra en la placa del umbral (MEDIDA)
# ---------------------------------------------------------------------------------------------------------------------

## Como `prueba_ruinas01_recorrido._golpe`: lo sólido sin flecha (tierra) nace en el punto apuntado.
func _golpe(elemento: String, glifos: Array, objetivo: Vector2i, desde: Vector2i) -> bool:
	colocar_jugador(desde)
	var hacia: Vector3 = Terreno3D.centro_de(objetivo, 0.0) - Terreno3D.centro_de(desde, 0.0)
	hacia = Vector3(hacia.x, 0.0, hacia.z).normalized()
	jugador.call("mirar_hacia", hacia)
	await avanzar_s(0.5)
	lanzador.select_page(0)
	lanzador.clear_sequence()
	lanzador.place_element(elemento)
	for g in glifos:
		lanzador.place_sigil(String(g))
	lanzador.cooldown_left[0] = 0.0
	var origen: Vector2i = desde if glifos.has("flecha") else objetivo
	var salio: bool = lanzador.lanzar_pagina_ya(0, Terreno3D.centro_de(origen, Terreno3D.y_pies(origen)), hacia)
	await avanzar_s(1.0)
	return salio


func _nivel_limpio() -> void:
	if is_instance_valid(maqueta):
		maqueta.queue_free()
		await avanzar(10)
	FinDemo._quitar_rotulo(self)
	Flags.nuevo()
	Estado.nuevo()
	Misiones.nuevo()
	await _montar()


func _tierra_en_la_placa() -> void:
	var abre_linea: bool = false
	var recetas: Array = [["solo tierra", []], ["tierra + suelo", ["suelo"]], ["tierra + flecha", ["flecha"]], ["tierra + haz", ["linea_x"]], ["tierra + muro", ["linea_z"]]]
	for r in recetas:
		# Un nivel limpio por receta: reja cerrada, sin flags, sin tierra de la receta anterior.
		await _nivel_limpio()
		var placa: Node = pz.nodo("peso")
		var rj: Node = pz.nodo("rj_u2")
		_ok("6.0 (%s) la placa del umbral existe y las rejas están cerradas" % r[0], placa != null and rj != null and not bool(rj.get("abierta")))
		if placa == null:
			continue
		for g in ["suelo", "flecha", "haz", "muro"]:
			Repertoire.unlock_sigil(g)
		Repertoire.unlock_element("tierra")      # el libro de la ruta la tiene al bajar de la torre; en esta prueba se da a mano
		var cp: Vector2i = placa.get("celda")
		var desde: Vector2i = Vector2i(cp.x, cp.y + 1)
		var salio: bool = await _golpe("tierra", r[1], cp, desde)
		var peso_visto: int = 0
		var abrio: bool = false
		var t0: float = reloj.t
		while reloj.t - t0 < T_PIEDRA_S:          # la piedra de tierra sola flota y no cae hasta que se le acaba el tiempo
			peso_visto = maxi(peso_visto, int(placa.call("peso_en_casilla")))
			if bool(rj.get("abierta")):
				abrio = true
				break
			await process_frame
		print("   MEDIDA %s: sale=%s · peso máximo en la placa=%d (pide %s) · abre las rejas=%s" % [r[0], str(salio), peso_visto, str(placa.get("peso_min")), str(abrio)])
		if r[0] == "tierra + muro":
			abre_linea = abrio
	_ok("6.1 la receta de siempre (tierra + muro) abre el umbral", abre_linea)