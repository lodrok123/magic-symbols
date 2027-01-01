# Puzle3D, capa 5 de 6: consultas y avisos, circuitos, conexiones y ejecución de reglas (_enlazar, _conectar, _cumple, _ejecutar…).
extends "res://escenas/puzle/puzle_lector.gd"

func pieza(id: String) -> Pieza:
	return _piezas.get(id, null)

func nodo(id: String) -> Node:
	var pz: Pieza = pieza(id)
	return pz.nodo if pz != null and is_instance_valid(pz.nodo) else null

func _avisar(texto: String) -> void:
	avisos.append(texto)
	push_warning("Puzle3D: " + texto)
	aviso_nuevo.emit(texto)
	_pintar_avisos()

func _avisar_pieza(pz: Pieza, msg: String) -> void:
	_avisar("línea %d: pieza «%s» (%s): %s" % [pz.n, pz.id, pz.tipo, msg])

func _pintar_avisos() -> void:
	if not is_inside_tree():
		return
	if _hud == null:
		var capa := CanvasLayer.new()
		capa.layer = 7
		add_child(capa)
		_hud = Label.new()
		capa.add_child(_hud)
		_hud.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
		_hud.grow_vertical = Control.GROW_DIRECTION_BEGIN
		_hud.offset_left = 12.0
		_hud.offset_bottom = -12.0
		_hud.add_theme_font_size_override("font_size", 14)
		_hud.add_theme_color_override("font_color", Color(1.0, 0.75, 0.3))
		_hud.add_theme_color_override("font_outline_color", Color.BLACK)
		_hud.add_theme_constant_override("outline_size", 6)
	var t: String = ""
	for a in avisos:
		t += "AVISO Puzle3D · %s\n" % String(a)
	_hud.text = t

func _contenedor() -> Node:
	if mundo is Object:
		var pr: Variant = (mundo as Object).get("_props")
		if pr is Node:
			return pr
	return mundo as Node

func _hay_agua() -> bool:
	return Terreno3D.agua_sim != null

## ¿La casilla de la pieza es válida? (dentro del mapa, no un muro, con la letra que la maqueta espera, y una casilla de agua si es una
## pieza de agua). Sin mapa montado no se puede mirar y se da por buena.
func _casilla_valida(pz: Pieza, c: Vector2i) -> bool:
	if not Terreno3D.hay_mundo():
		return true
	if not Terreno3D.en_mapa(c):
		_avisar_pieza(pz, "la casilla %s está fuera del mapa" % c)
		return false
	var letra: String = Terreno3D.letra_de(c)
	if pz.tipo in TRAMPAS_PARED and not bool(pz.p.get("exenta", false)):
		# 5/11: la trampa de pared va METIDA en un muro (su x,y es una `#`) y da a la casilla de `mira`, que tiene que ser suelo.
		if letra != "#":
			_avisar_pieza(pz, "la casilla %s es «%s»: una trampa de pared va en una casilla de muro «#» (x y = el muro; `mira` = hacia dónde da)" % [c, letra])
			return false
		var d: Vector2i = TrampaPared3D.DIRS_CELDA.get(String(pz.p.get("mira", "s")), Vector2i(0, 1))
		var delante: String = Terreno3D.letra_de(c + d) if Terreno3D.en_mapa(c + d) else "#"
		if delante == "#" or delante == " ":
			_avisar_pieza(pz, "la trampa de %s da a un muro (la casilla %s es «%s»): `mira` tiene que apuntar a suelo" % [c, c + d, delante])
			return false
		return true
	if letra == " " and (pz.tipo == "ascensor" or pz.tipo == "pasarela_raices"):      # 25/12: las tablas de la pasarela van sobre la sima
		return true                     # 20/12: el ascensor de contrapeso sube desde el fondo de una zanja (su tabla hace de suelo)
	if letra == "#" or letra == " ":
		_avisar_pieza(pz, "la casilla %s es un muro" % c)
		return false
	var esperada: String = String(LETRA_MAQUETA.get(pz.tipo, ""))
	if esperada != "" and letra != esperada:
		_avisar_pieza(pz, "en %s esperaba la letra «%s» (la maqueta pone ahí la pieza) y hay «%s»" % [c, esperada, letra])
		return false
	# 8/12: el molino de vapor (`vapor=si`, lámina de fuego del bosque 10) lo mueve el vapor de su cuenco: va en suelo seco.
	if pz.tipo in NECESITAN_CAUCE and not (pz.tipo == "molino" and bool(pz.p.get("vapor", false))) and not (letra == "c" or letra == "~" or Terreno3D.es_canal(c)):
		_avisar_pieza(pz, "la casilla %s es «%s»: una pieza de agua va sobre un cauce «c», un canal «-»/«L» o un río «~»" % [c, letra])
		return false
	return true

## Segunda pasada: enlaza lo que apunta a otra pieza. Un enlace que no se puede hacer es un aviso, no un fallo.
func _enlazar(pz: Pieza) -> void:
	# 31/12 (MS-1133): `lleno_si=<expr>` + `lleno=<u>` en una cuenca: si se cumple AL MONTAR (la flag de un pozo ya llenado), nace llena y las tablas
	# que flotan en ella, donde les toca. La cuenca no tiene nodo: va antes de la guarda.
	if pz.tipo == "cuenca" and pz.exprs.has("lleno_si") and cumple_expr(pz.exprs["lleno_si"]):
		_llenar_al_montar(pz)
		return
	if not is_instance_valid(pz.nodo):
		return
	match pz.tipo:
		"cofre":
			(pz.nodo as CofrePuzle).arrancar()      # ya están todas las piezas: aparece_si puede mirarlas
		"puente":
			if String(pz.p.get("estilo", "losas")) == "levadizo" and pz.nodo.has_method("enlazar_cuerdas"):
				var a := nodo(String(pz.p.get("cuerda_a", ""))) as Cuerda3D
				var b := nodo(String(pz.p.get("cuerda_b", ""))) as Cuerda3D
				if a == null or b == null or a == b:
					_avisar_pieza(pz, "el puente levadizo necesita dos piezas cuerda distintas en cuerda_a y cuerda_b")
				else:
					pz.nodo.enlazar_cuerdas(a, b)
			# 23/11: `tendido_si` (p. ej. la flag del bancal) cumplida al montar: el puente nace ya tendido, sin animación. Va aquí porque la expresión puede mirar otras piezas.
			if pz.exprs.has("tendido_si") and cumple_expr(pz.exprs["tendido_si"]):
				pz.nodo.call("tender_ya")
		"brasero":
			if not (pz.p.has("rele") or pz.p.has("dura") or pz.p.has("espera")):
				return
			var siguiente: Reactivo3D = null
			if pz.p.has("rele"):
				var ps: Pieza = _piezas.get(pz.p["rele"], null)
				if ps == null or ps.tipo != "brasero" or not is_instance_valid(ps.nodo):
					_avisar_pieza(pz, "rele=%s: no es un brasero que se haya montado" % pz.p["rele"])
				else:
					siguiente = ps.nodo as Reactivo3D
			(pz.nodo as Reactivo3D).configurar_rele(siguiente, float(pz.p.get("espera", Reactivo3D.T_RELE_ESPERA)), float(pz.p.get("dura", Reactivo3D.T_RELE_DURA)))
		"mouro":
			if not pz.p.has("mamoa"):
				return
			var pm: Pieza = _piezas.get(pz.p["mamoa"], null)
			if pm == null or pm.tipo != "mamoa" or not is_instance_valid(pm.nodo):
				_avisar_pieza(pz, "mamoa=%s: no es una pieza mámoa que se haya montado" % pz.p["mamoa"])
			else:
				(pz.nodo as MouroEspectro3D).asignar_mamoa(pm.nodo as Mamoa3D)
		"balsa":
			if not pz.p.has("cofre"):
				return
			var pc2: Pieza = _piezas.get(pz.p["cofre"], null)
			if pc2 == null or pc2.tipo != "cofre" or not is_instance_valid(pc2.nodo):
				_avisar_pieza(pz, "cofre=%s: no es un cofre que se haya montado" % pz.p["cofre"])
			else:
				(pz.nodo as Balsa3D).llevar(pc2.nodo as Node3D)
		"cuerda":
			if not pz.p.has("sostiene") or pz.p.has("tendida"):
				return
			var po: Pieza = _piezas.get(pz.p["sostiene"], null)
			if po == null or not is_instance_valid(po.nodo) or not (po.nodo.has_method("tender") or po.nodo.has_method("cerrar")):
				_avisar_pieza(pz, "sostiene=%s: tiene que ser una compuerta o un puente que se haya montado" % pz.p["sostiene"])
			else:
				(pz.nodo as Cuerda3D).sostiene = po.nodo
		"colgante":
			(pz.nodo as PesoColgante3D).enlazar(self)
			if pz.p.has("molino"):
				var pm: Pieza = _piezas.get(pz.p["molino"], null)
				if pm == null or pm.tipo != "molino" or not is_instance_valid(pm.nodo):
					_avisar_pieza(pz, "molino=%s: no es un molino que se haya montado" % pz.p["molino"])
				else:
					(pz.nodo as PesoColgante3D).enlazar_molino(pm.nodo as Node3D, float(pz.p.get("ayuda", 0.0)))
		"torno":
			(pz.nodo as TornoMarchas3D).enlazar(self)
			var pmt: Pieza = _piezas.get(String(pz.p.get("molino", "")), null)
			if pmt == null or pmt.tipo != "molino" or not is_instance_valid(pmt.nodo):
				_avisar_pieza(pz, "molino=%s: no es un molino que se haya montado" % pz.p.get("molino", ""))
			else:
				(pz.nodo as TornoMarchas3D).enlazar_molino(pmt.nodo as Node3D)
		"tintero":
			# 10/12: la vena que llena (clave `vena=`); arrancar() ya sabe si nace lleno (flag `abierto` puesta).
			var tn: TinteroSavia3D = pz.nodo as TinteroSavia3D
			if pz.p.has("vena"):
				var pv: Pieza = _piezas.get(pz.p["vena"], null)
				if pv == null or pv.tipo != "vena" or not is_instance_valid(pv.nodo):
					_avisar_pieza(pz, "vena=%s: no es una vena que se haya montado" % pz.p["vena"])
				else:
					tn.vena = pv.nodo as VenaSavia3D
			tn.arrancar()

func _abrir_celdas(celdas: Array) -> void:
	for c in celdas:
		Terreno3D.cauces_abiertos[c] = true
		Terreno3D.agua_sim.solidificar_casilla(c as Vector2i, false)

## La rellena la capa de las piezas (puzle_piezas.gd), que es la que sabe dónde está el fondo de cada casilla.
func _llenar_al_montar(_pz: Pieza) -> void:
	pass

## Pone a echar agua un manantial o una tinaja. `args` = [caudal, volumen] (lo que falte sale de la pieza o de Surtidor3D).
func _abrir_cauce(pz: Pieza, args: Array) -> void:
	var sim: AguaSim3D = Terreno3D.agua_sim
	if sim == null:
		return
	var caudal: float
	var volumen: float
	var cauce: Array
	var rampa: bool = true
	if pz.tipo == "tinaja":
		caudal = float(args[0]) if args.size() > 0 else Surtidor3D.CAUDAL_TINAJA
		volumen = float(args[1]) if args.size() > 1 else Surtidor3D.VOL_TINAJA
		cauce = pz.p.get("canal", [])
		if cauce.is_empty():
			_avisar_pieza(pz, "abrir_cauce necesita «canal=<lista>»")
			return
		if bool(pz.p.get("vuelca", false)) and pz.nodo is Reactivo3D and is_instance_valid(pz.nodo):
			# 15/12: la tinaja que vuelca echa el agua solo por las casillas de `canal=` que quedan al lado hacia el que mira.
			var mira: Vector2i = Reactivo3D.LADOS.get((pz.nodo as Reactivo3D).lado, Vector2i.ZERO)
			cauce = cauce.filter(func(cc: Variant) -> bool: return _lado_hacia(pz.celda, cc as Vector2i) == mira)
			if cauce.is_empty():
				return                                  # mira a un lado sin cauce: el agua cae al suelo y no llena nada
	else:
		caudal = float(args[0]) if args.size() > 0 else float(pz.p.get("caudal", 0.5))
		volumen = float(args[1]) if args.size() > 1 else float(pz.p.get("volumen", 0.0))
		rampa = bool(pz.p.get("rampa", true))
		cauce = [pz.celda]
		for c in (pz.p.get("celdas", []) as Array):
			if c != pz.celda:
				cauce.append(c)                         # la primera casilla es la del manantial
	if rampa:
		Mundo3D.abrir_cauce(cauce, caudal, volumen)
	else:
		_abrir_celdas(cauce)
		sim.fuente_en(pz.celda, caudal)
		if volumen > 0.0:
			sim.limitar_fuente(pz.celda, volumen)
	pz.activa = true

func _apagar_fuente(pz: Pieza) -> void:
	var sim: AguaSim3D = Terreno3D.agua_sim
	if sim == null:
		return
	var c: Vector2i = pz.celda
	if pz.tipo == "tinaja":
		var canal: Array = pz.p.get("canal", [])
		if canal.is_empty():
			_avisar_pieza(pz, "apagar_fuente necesita «canal=<lista>»")
			return
		c = canal[0]
	sim.apagar_fuente(c)
	pz.activa = false
	# 13/11: cerrar el grifo de una tinaja también corta su chorro visible (gotas, arroyo, sonido y charco): antes el agua del canal paraba pero la tinaja seguía vertiendo para siempre.
	if pz.tipo == "tinaja" and pz.nodo is Reactivo3D and is_instance_valid(pz.nodo):
		(pz.nodo as Reactivo3D).dejar_de_verter()

func _helar(pz: Pieza, segundos: float) -> void:
	var sim: AguaSim3D = Terreno3D.agua_sim
	if sim == null:
		return
	var celdas: Array = pz.p.get("celdas", [pz.celda])
	for c in celdas:
		sim.helar_casilla(c as Vector2i, true)
		Terreno3D.poner_helada(c as Vector2i, true)
		_hielos[c] = segundos


# ---------------------------------------------------------------------------------------------------------------------
#  Conectar las reglas
# ---------------------------------------------------------------------------------------------------------------------

func _montar_circuitos() -> void:
	var grupos := {}
	for pz: Pieza in _orden:
		if not pz.nodo is Pulsador3D:
			continue
		if pz.p.get("goblins", false) or pz.p.get("eco", false):
			pz.nodo.acepta_goblins = true
		if pz.p.get("eco", false) and mundo is Node and not mundo.has_node("AudicionSala"):
			var oido := preload("res://enemigos/audicion_sala.gd").new()
			oido.name = "AudicionSala"
			mundo.add_child(oido)
		if not pz.p.has("salida"):
			continue
		var destino := pieza(pz.p.salida)
		if destino == null or not destino.nodo is Compuerta3D:
			_avisar_pieza(pz, "salida necesita el id de una compuerta")
			continue
		if not grupos.has(destino):
			grupos[destino] = {}
		grupos[destino][pz.id] = pz.nodo
	for destino: Pieza in grupos:
		var botones: Dictionary = grupos[destino]
		var minimo := float(destino.p.get("minimo", botones.size()))
		if minimo < 1 or minimo > botones.size() or minimo != floorf(minimo):
			_avisar_pieza(destino, "minimo debe ser un entero entre 1 y el número de pulsadores")
			continue
		var circuito := preload("res://objetos/mecanismos/logica_sala.gd").new(
			botones.keys(), int(minimo), destino.p.get("memoria", false), destino.p.get("demora", 0.0))
		var puerta := destino.nodo as Compuerta3D
		for id in botones:
			circuito.conectar(id, botones[id])
		var aplicar := func(si: bool):
			if si:
				puerta.abrir()
			else:
				puerta.cerrar()
		circuito.cambio.connect(aplicar)
		aplicar.call(circuito.activo)
		_circuitos.append(circuito)

func _conectar() -> void:
	_montar_circuitos()
	for r in _reglas:
		var rr: Dictionary = r
		if String(rr["cuando_id"]) == ID_FLAG:
			# Se engancha a la instancia de Flags de ESTE momento (un Flags.nuevo() posterior es otra partida).
			var nombre: String = String(rr["cuando_flag"])
			var regla_f: Dictionary = rr
			Flags.i().flag_cambio.connect(func(nf: String, v: Variant) -> void:
				if nf == nombre and v != null and not (v is bool and v == false):
					_disparar(regla_f))
			# 24/10 (volver de otro nivel): con la flag YA puesta al montar la regla salta una vez (la «recordada»: la puerta que se abrió sigue abierta). Se dispara al final de `iniciar`.
			if Flags.i().tiene(nombre):
				_flags_al_montar.append(regla_f)
			continue
		var fuente: Pieza = _piezas.get(rr["cuando_id"], null)
		if fuente == null or not is_instance_valid(fuente.nodo):
			_avisar("línea %d: puzle «%s»: la pieza «%s» no se pudo montar, la regla no actúa" % [rr["n"], rr["nombre"], rr["cuando_id"]])
			continue
		var info: Array = (SENALES[fuente.tipo] as Dictionary)[rr["senal"]]
		fuente.nodo.connect(String(info[0]), _callable_de(rr, int(info[1]), info[2]))

## El Callable de una regla: una lambda PROPIA por regla. No vale `Callable(self, "_disparar").bind(regla)`: Godot compara las conexiones por el
## Callable BASE y se queda con la primera (medido 16/10: «alcanzado→abrir» y «perdido→cerrar» de un mismo nivel, la segunda no se conectaba y la
## puerta no se cerraba nunca). Una lambda es única, y su aridad es la de la señal (`nargs`); `filtro` (true/false) deja pasar solo ese valor
## del primer argumento (`cambio(abierta)`, `nivel_alcanzado(si)`, `girando(si)`); null = pasa todo.
func _callable_de(regla: Dictionary, nargs: int, filtro: Variant) -> Callable:
	if filtro != null:
		var esperado: bool = bool(filtro)
		return func(valor: bool) -> void:
			if valor == esperado:
				_disparar(regla)
	match nargs:
		0:
			return func() -> void: _disparar(regla)
		1:
			return func(_a: Variant) -> void: _disparar(regla)
		_:
			return func(_a: Variant, _b: Variant) -> void: _disparar(regla)

func _disparar(regla: Dictionary) -> void:
	if not cumple_expr(regla.get("si_expr", []) as Array):
		regla["ignoradas"] = int(regla["ignoradas"]) + 1
		return
	regla["veces"] = int(regla["veces"]) + 1
	for a in (regla["acciones"] as Array):
		_ejecutar(a as Dictionary)

## ¿Se cumple una expresión de `si=`? Vacía = sí. Es O entre grupos e Y dentro de cada grupo.
func cumple_expr(expr: Array) -> bool:
	if expr.is_empty():
		return true
	for g in expr:
		var todos: bool = true
		for t in (g as Array):
			if not _cumple_termino(t as Dictionary):
				todos = false
				break
		if todos:
			return true
	return false

func _cumple_termino(t: Dictionary) -> bool:
	var v: bool = false
	match String(t["tipo"]):
		"pieza":
			v = _cumple(String(t["id"]), String(t["cond"]))
		"flag":
			v = Flags.i().tiene(String(t["nombre"]))
		"tener":
			v = Estado.i().cuenta(String(t["objeto"])) > 0
		"casilla":
			# «agua» no es un estado del suelo: la dice el terreno (Terreno3D.es_agua). El resto, EstadosSuelo3D (B1).
			var c: Vector2i = t["celda"]
			if String(t["estado"]) == "agua":
				v = Terreno3D.es_agua(c)
			elif String(t["estado"]) == "roca":
				v = _roca_enfriada_en(c)       # lava enfriada que aún no ha vuelto a ser lava (Lava3D)
			else:
				v = Terreno3D.estados.tiene(c, String(t["estado"]))
	return v != bool(t["neg"])

## ¿Hay roca de lava enfriada en esa casilla? (`casilla(x,y).roca`). Mira las lavas montadas; false si ninguna la tiene.
func _roca_enfriada_en(c: Vector2i) -> bool:
	for pz in _piezas.values():
		if (pz as Pieza).tipo == "lava" and is_instance_valid((pz as Pieza).nodo) and bool(((pz as Pieza).nodo as Lava3D).es_roca(c)):
			return true
	return false

func _cumple(id: String, cond: String) -> bool:
	var pz: Pieza = _piezas.get(id, null)
	if pz != null and pz.tipo == "seto" and cond == "consumido":
		return pz.has_meta("consumido")          # 7/12: el seto se libera al consumirse; lo apunta la señal `consumido` (ver `_crear`, «seto»)
	if pz == null or not is_instance_valid(pz.nodo):
		return false
	if pz.tipo in ["goblin", "hondero"] and pz.nodo is Combate3D:
		return _estado_goblin(pz.nodo as Combate3D, cond)
	var c: Array = (CONDICIONES[pz.tipo] as Dictionary)[cond]
	var valor: Variant = pz.nodo.get(String(c[0]))      # 25/12: `crujiendo` / `soga_entera` solo las tienen algunas compuertas
	return valor != null and bool(valor) == bool(c[1])

## 8/12: el estado de un `goblin` (pieza plana): `ardiendo` (su quemadura sigue), `apagado` (vivo y ya no arde), `ciego` (el vapor del agua sobre quien ardía: `Combate3D.cegado`) o `derrotado`.
func _estado_goblin(g: Combate3D, cond: String) -> bool:
	match cond:
		"ardiendo":
			return g.esta_ardiendo()
		"apagado":
			return not g.muerto and not g.esta_ardiendo()
		"ciego":
			return g.cegado > 0.0 and not g.muerto
		"derrotado":
			return bool(g.muerto)
	return false

## 28/12 (playtest de El cebo): una puerta con `resuelve=<flag>` puede volver a cerrarse, así que abrirse no es haber resuelto. Hasta que la flag esté puesta solo suena «vas bien»; con ella,
## el logro sale una vez, detrás del rótulo del cofre (que suele poner la flag y lo taparía).
func _logro_provisional(pz: Pieza, nd: Node, estaba_cerrada: bool) -> void:
	if not Flags.i().tiene(String(pz.p["resuelve"])):
		if estaba_cerrada and bool(nd.get("abierta")):
			_logro("paso_puzle", nd)
		return
	if nd.has_meta("logro_dado") or silencio_logros or not _flags_al_montar.is_empty() or not is_inside_tree():      # ni al volver al nivel con la sala ya resuelta
		return
	nd.set_meta("logro_dado", true)
	get_tree().create_timer(float(Logros3D.TABLA["cofre_abierto"]["texto_dura"]), false).timeout.connect(func() -> void:
		if is_instance_valid(nd):
			_logro("puzle_resuelto", nd))

func _ejecutar(a: Dictionary) -> void:
	if String(a["id"]) == ID_FLAG:
		if String(a["accion"]) == "poner":
			Flags.i().poner(String(a["nombre"]))
		else:
			Flags.i().quitar(String(a["nombre"]))
		return
	if String(a["id"]) == ID_ZONA:
		var ez: EstadoZona3D = EstadoZona3D.actual
		if ez == null or not is_instance_valid(ez):
			push_warning("Puzle3D: zona.%s(%s) sin EstadoZona3D en el nivel" % [a["accion"], a["estado"]])
			return
		if String(a["accion"]) == "poner":
			ez.poner(String(a["estado"]), float((a["args"] as Array)[0]) if (a["args"] as Array).size() > 0 else 0.0)
		else:
			ez.quitar(String(a["estado"]))
		return
	var pz: Pieza = _piezas.get(a["id"], null)
	if pz == null:
		return
	var args: Array = a["args"]
	var nd: Node = pz.nodo if is_instance_valid(pz.nodo) else null
	match String(a["accion"]):
		"abollar":
			if nd != null: nd.call("abollar")
		"poner_calor":
			if nd != null: nd.call("poner_calor",float(args[0]) if not args.is_empty() else 0.0)
		"pulsar":
			if nd != null:
				nd.call("pulsar")
		"reiniciar":
			if nd != null:
				nd.call("reiniciar")      # 16/12: Logica3D
		"abrir":
			if nd != null:
				var estaba_cerrada: bool = (pz.tipo == "compuerta" or pz.tipo == "puerta") and not bool(nd.get("abierta"))
				nd.call("abrir")
				# Respuesta positiva: una regla que ABRE una compuerta/puerta que estaba cerrada = puzle resuelto (abrir una ya abierta no cuenta).
				if String(pz.p.get("resuelve", "")) != "":
					_logro_provisional(pz, nd, estaba_cerrada)
				elif estaba_cerrada and bool(nd.get("abierta")):
					_logro("puzle_resuelto", nd)
		"cerrar":
			if nd != null:
				nd.call("cerrar")
		"aparecer":
			if nd != null:
				nd.call("aparecer")
		"latir":
			if nd != null:
				nd.call("latir")
		"tender":
			if nd != null:
				nd.call("tender")
		"tapar":
			if nd != null:
				nd.call("tapar_a_mano")
		"destapar":
			if nd != null:
				nd.call("destapar_a_mano")
		"levantar":
			if nd != null:
				nd.call("levantar")
		"girar":
			if nd != null:
				nd.call("girar")
		"rodar":
			if nd != null:
				nd.call("rodar")
		"cambiar":
			if nd != null:
				nd.call("cambiar")
		"activar":
			if nd != null:
				nd.call("activar")
		"pulso":
			# La fuente eléctrica suelta un pulso de rayo por el agua (y las vetas que la toquen). Alcance = el argumento o el de siempre.
			if nd != null:
				Pulso3D.emitir(_contenedor(), [pz.celda], "rayo", int(args[0]) if args.size() > 0 else Pulso3D.ALCANCE_DEFECTO, nd)
		"alternar":
			if nd != null:
				var estaba_cerrada_a: bool = (pz.tipo == "compuerta" or pz.tipo == "puerta") and not bool(nd.get("abierta"))
				nd.call("alternar")
				if estaba_cerrada_a and bool(nd.get("abierta")):
					_logro("puzle_resuelto", nd)
		"encender":
			if nd != null:
				if pz.tipo == "brasero":
					nd.call("encender_llama")
				elif pz.tipo == "seto":
					nd.call("ignite")
				else:
					nd.call("encender")
		"apagar":
			if nd != null:
				if pz.tipo in TRAMPAS_PARED or pz.tipo == "respiradero" or pz.tipo == "mecanismo":
					nd.call("apagar", float(args[0]) if args.size() > 0 else 0.0)        # `apagar(s)`: s segundos; sin argumento, hasta `encender`
				else:
					nd.call("apagar_llama" if pz.tipo == "brasero" else "apagar")
		"quemar":
			if nd != null:
				nd.call("quemar")
		"romper":
			if nd != null:
				nd.call("romper")
		"calentar":
			if nd != null:
				nd.call("calentar")
		"fijar":
			if nd != null and nd.has_method("fijar"):
				nd.call("fijar")      # 25/12: la lengua
		"limpiar":
			if nd != null:
				nd.call("limpiar")
		"soltar", "llenar":
			if nd != null:
				nd.call(String(a["accion"]))         # 7/12: pesos colgando (PesoColgante3D)
		"verter", "vaciar", "unir", "cortar", "regar":
			if nd != null and nd.has_method(String(a["accion"])):
				nd.call(String(a["accion"]))         # 15/12: plan de reactividad (cubo por dosis, cable de rayo, brote)
		"usar":
			if nd != null:
				nd.call("usar")
		"enfriar":
			if nd != null:
				nd.call("enfriar_en", pz.celda)
		"recoger":
			if nd != null:
				nd.call("recoger")
		"mojar":
			if nd == null:
				return
			if pz.tipo == "tinaja":
				nd.call("on_spell_hit", runa(["agua", "humedo"]), Vector3.ZERO)
			else:
				nd.call("mojar")
		"secar":
			if nd != null:
				nd.call("secar")
		"abrir_cauce":
			_abrir_cauce(pz, args)
		"apagar_fuente":
			_apagar_fuente(pz)
		"helar":
			_helar(pz, float(args[0]) if args.size() > 0 else AguaSim3D.DURA_HIELO)
