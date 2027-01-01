# Puzle3D, capa 3 de 6: clases internas de PuertaPuzle, VigiaPuzle, CerrojoPuzle y CofrePuzle.
extends "res://escenas/puzle/puzle_bancal.gd"

## Losa que bloquea su casilla hasta que el puzle se cumple (y vuelve a cerrarse si deja de cumplirse). Antes vivía en el laboratorio.
class PuertaPuzle extends Node3D:
	signal cambio(abierta: bool)
	signal atasco(si: bool)                    ## 8/12: se atasca (true) / se desatasca y acaba de cerrarse (false)
	var celda: Vector2i = Vector2i.ZERO
	var abierta: bool = false
	## 8/12 (lámina de tierra 4 «la cuña y la compuerta»; `atasca=si`): con tierra (un escalón, el tramo de tierra + suelo + flecha, un bloque, una roca) en su casilla la reja NO acaba de cerrarse: sube hasta
	## `ALTO_ATASCO` u, se encaja en la cuña y se queda ahí (la casilla sigue libre: se pasa por encima de la cuña) hasta que la tierra desaparece (caduca): entonces acaba de cerrar. Si la jugadora o un enemigo está
	## justo en su casilla al desatascarse, espera a que salga (no se cierra sobre nadie). `abrir` la suelta de la cuña y la vuelve a hundir.
	var atasca: bool = false
	var atascada: bool = false                 ## intentó cerrarse y la tierra la sujeta
	const ALTO_ATASCO: float = 0.55            ## u que asoma la reja sobre su posición abierta cuando se atasca (se ven las puntas de los barrotes junto a la cuña)
	const CADA_ATASCO: float = 0.1             ## s entre dos miradas a ver si la cuña sigue ahí
	var _t_atasco: float = 0.0
	const ANCHO_MARCO: float = 0.78          ## dónde van las jambas, en medias casillas desde el centro (ajustado a ojo en la Cueva)
	## PUERTA CON LLAVE DE VERDAD (23/10, EoW): con `llave` puesta la puerta no la abre una regla, sino la jugadora: hace falta la flag Y estar delante (tocarla o pulsar E).
	const ALCANCE_TOQUE: float = 1.9           ## u del centro de la casilla: ya la toca (media casilla + el cuerpo de la jugadora)
	const ALCANCE_USAR: float = 3.2            ## u: a cuánto vale E (una casilla de margen)
	const CADA_PUERTA: float = 0.1
	const T_AVISO_LLAVE: float = 2.5           ## s entre dos avisos de «hace falta una llave»
	const TXT_SIN_LLAVE: String = "Hace falta una llave"
	var llave: String = ""                     ## flag que hace de llave ("" = puerta normal)
	var gasta: bool = false                    ## quitar la flag al abrir
	var flag_abierto: String = ""              ## flag que recuerda que se abrió
	var intentos_sin_llave: int = 0            ## cuántas veces se ha intentado sin la llave (las pruebas)
	var _mundo: Node = null
	var _t_puerta: float = 0.0
	var _t_aviso: float = 0.0
	var _losa: Node3D = null
	var _y0: float = 0.0

	## Convierte la puerta en una puerta con llave. Con `abierto` ya puesta nace abierta.
	func configurar_llave(p_llave: String, p_gasta: bool, p_abierto: String) -> void:
		llave = p_llave
		gasta = p_gasta
		flag_abierto = p_abierto
		set_process(llave != "")
		if flag_abierto != "":
			Flags.i().flag_cambio.connect(_al_cambiar_flag)
			if Flags.i().tiene(flag_abierto):
				_abrir_ya()

	## 16/12/2026 (fase 0 de PRINCIPIOS_PUZLES, R3 «la lógica se ve»): una puerta SIN llave también puede recordar que se abrió con `abierto=<flag>`.
	## La regla la abre (`abrir`) y la puerta pone la flag; con la flag ya puesta nace abierta. Así no hace falta la pareja
	## `cuando=<pieza>.<señal> hace=flag.poner(x)` + `cuando=flag.x hace=<puerta>.abrir`: la memoria es la propia puerta abierta.
	## Solo para puertas que, una vez abiertas, se quedan así (cerrarla después no quita la flag).
	func recordar(p_abierto: String) -> void:
		configurar_llave("", false, p_abierto)

	func _al_cambiar_flag(nombre: String, valor: Variant) -> void:
		if nombre == flag_abierto and valor != null and not (valor is bool and valor == false) and not abierta:
			_abrir_ya()

	## Abierta sin animación (partida cargada).
	func _abrir_ya() -> void:
		poner(true)
		if _losa != null:
			_losa.position.y = _y0 - 2.1

	## Distancia horizontal de la jugadora al centro de la puerta (INF si no hay jugadora).
	func distancia_jugadora() -> float:
		var j: Node3D = Puzle3D.jugador_nodo(get_tree(), _mundo)
		if j == null:
			return INF
		var d: Vector3 = j.global_position - global_position
		d.y = 0.0
		return d.length()

	## Lo que hace la jugadora al llegar a la puerta (tocarla: `explicito` false; pulsar E: true). Con la llave, se abre; sin ella, avisa.
	## Devuelve true si se abre ahora (o ya estaba abierta).
	func intentar(explicito: bool) -> bool:
		if abierta:
			return true
		if llave == "":
			return false
		if Flags.i().tiene(llave):
			if distancia_jugadora() > (ALCANCE_USAR if explicito else ALCANCE_TOQUE):
				return false
			abrir_con_llave()
			return true
		intentos_sin_llave += 1
		if _t_aviso <= 0.0:
			_t_aviso = T_AVISO_LLAVE
			var lz: Node = get_tree().get_first_node_in_group("spellcaster") if is_inside_tree() else null
			if lz != null and lz.has_method("avisar"):
				lz.call("avisar", TXT_SIN_LLAVE, Color(1.0, 0.75, 0.5))
		return false

	## Abre y, si la puerta lo pide, gasta la llave.
	func abrir_con_llave() -> void:
		Sfx.play(self, "puerta_abre")
		poner(true)
		if gasta and llave != "":
			Flags.i().quitar(llave)
		if flag_abierto != "":
			Flags.i().poner(flag_abierto)
		Puzle3D._logro("puerta_abierta", self)

	## Reja cerrada sobre algo: cada CADA_ATASCO s mira si ya se llevaron lo que había y, sin nadie dentro (jugadora o enemigo), vuelve a bloquear su casilla.
	var _vigilando: bool = false
	var _t_vigila: float = 0.0

	func _vigilar_cierre(delta: float) -> void:
		_t_vigila -= delta
		if _t_vigila > 0.0:
			return
		_t_vigila = CADA_ATASCO
		if abierta:
			_vigilando = false
		elif not Terreno3D.bloqueada(celda) and not _alguien_en_celda():
			Terreno3D.bloquear_celda(celda)
			_vigilando = false

	func _process(delta: float) -> void:
		if _vigilando:
			_vigilar_cierre(delta)
			if not _vigilando and not atascada:
				set_process(llave != "")
		if atascada:
			_t_atasco -= delta
			if _t_atasco <= 0.0:
				_t_atasco = CADA_ATASCO
				if not _hay_tierra_en_celda() and not _alguien_en_celda():
					atascada = false
					atasco.emit(false)
					set_process(llave != "")
					poner(false)                     # la cuña ha caducado: acaba de cerrarse
			return
		_t_aviso -= delta
		_t_puerta -= delta
		if _t_puerta > 0.0 or abierta or llave == "":
			return
		_t_puerta = CADA_PUERTA
		if distancia_jugadora() <= ALCANCE_TOQUE:
			intentar(false)

	func _unhandled_input(ev: InputEvent) -> void:
		if llave == "" or abierta or not (ev is InputEventKey):
			return
		var k: InputEventKey = ev as InputEventKey
		if not k.pressed or k.echo or not k.is_action("interactuar"):
			return
		if distancia_jugadora() <= ALCANCE_USAR and intentar(true):
			get_viewport().set_input_as_handled()

	## `modelo` "llave" (23/10, la Cueva): marco y hoja de verdad en vez de la losa y sin rótulo. Necesita a la maqueta (`mundo._pieza`) o las
	## escenas horneadas de arte/piezas; si no hay ninguna de las dos, queda la losa.
	func _ready() -> void:
		set_process(llave != "")                  # una puerta sin llave no necesita mirar nada cada fotograma

	func preparar(c: Vector2i, modelo: String = "", mundo: Node = null) -> void:
		celda = c
		add_to_group("e_puerta")               # CargarObjeto3D: E abre la puerta con llave antes que coger un jarrón
		_mundo = mundo
		position = Terreno3D.centro_de(c, Terreno3D.alto_suelo)
		Terreno3D.bloquear_celda(c)
		# La puerta tapa el paso: si la pared sigue de norte a sur (paso de este a oeste), se gira 90°.
		var pared_ns: bool = Terreno3D.letra_de(c + Vector2i(0, -1)) == "#" and Terreno3D.letra_de(c + Vector2i(0, 1)) == "#"
		if pared_ns:
			rotation.y = PI * 0.5
		if modelo == "llave" and _poner_modelo(mundo):
			return
		if modelo == "reja":
			_poner_reja()
			return
		if PiezaPuzle3D.usar_modelos and _poner_madera(mundo):
			return
		var losa := MeshInstance3D.new()
		_losa = losa
		var b := BoxMesh.new()
		b.size = Vector3(Terreno3D.casilla * 0.9, 2.2, 0.3)
		losa.mesh = b
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(0.55, 0.36, 0.22)
		losa.material_override = mat
		_y0 = 1.1
		_losa.position = Vector3(0.0, _y0, 0.0)
		add_child(_losa)

	## Marco (dos jambas: el modelo es media, la otra va en espejo) y hoja, que se hunde al abrir como la losa. Devuelve false si no hay modelos.
	func _poner_modelo(mundo: Node) -> bool:
		# 13/12 (Pablo, revisión de reactivos: «hay dos puertas y una de ellas es negra»): `puerta_llave_marco` es el ARCO ENTERO, no media jamba. Se ponían dos,
		# uno a cada lado, y el segundo en espejo (escala X negativa: las caras quedaban del revés y salía negro). Ahora UN arco centrado, con la hoja en su hueco.
		var marco: Node3D = _cargar_pieza("puerta_llave_marco", mundo)
		var hoja: Node3D = _cargar_pieza("puerta_llave_hoja", mundo)
		if marco == null or hoja == null:
			return false
		marco.name = "marco"
		add_child(marco)
		_losa = hoja
		_y0 = 0.0
		add_child(hoja)
		return true

	## 13/12 (Pablo: «falta un asset, hay varias puertas disponibles»): la puerta SIN `modelo` deja de ser una losa marrón. Es el mismo arco de piedra de la puerta con
	## llave y, de hoja, la puerta de tablas con aldabón de la Torre Verde (`puerta_torre_sumicio.glb`), a escala uniforme hasta el alto del hueco. La hoja se hunde al abrir
	## como la losa. false si falta algún modelo (queda la losa de siempre).
	const PUERTA_MADERA: String = "res://arte/meshy/piezas/puerta_torre_sumicio.glb"
	const ALTO_HOJA_MADERA: float = 1.85      ## u: alto de la hoja (el hueco del arco)
	func _poner_madera(mundo: Node) -> bool:
		if not ResourceLoader.exists(PUERTA_MADERA):
			return false
		var marco: Node3D = _cargar_pieza("puerta_llave_marco", mundo)
		var escena: PackedScene = load(PUERTA_MADERA) as PackedScene
		var modelo: Node3D = escena.instantiate() as Node3D if escena != null else null
		if marco == null or modelo == null:
			if marco != null:
				marco.free()
			if modelo != null:
				modelo.free()
			return false
		var caja := AABB()
		var hay: bool = false
		for m in modelo.find_children("*", "MeshInstance3D", true, false):
			var mi: MeshInstance3D = m as MeshInstance3D
			var t: Transform3D = mi.transform
			var p: Node = mi.get_parent()
			while p != null and p != modelo:
				t = (p as Node3D).transform * t
				p = p.get_parent()
			var b: AABB = t * mi.get_aabb()
			caja = b if not hay else caja.merge(b)
			hay = true
		if not hay or caja.size.y < 0.001:
			marco.free()
			modelo.free()
			return false
		var k: float = ALTO_HOJA_MADERA / caja.size.y
		var hoja := Node3D.new()
		hoja.name = "hoja"
		modelo.scale = Vector3.ONE * k
		modelo.position = Vector3(-caja.get_center().x, -caja.position.y, -caja.get_center().z) * k
		hoja.add_child(modelo)
		marco.name = "marco"
		add_child(marco)
		_losa = hoja
		_y0 = 0.0
		add_child(hoja)
		return true

	## 28/10 (Gruta Batida, `modelo=reja`): REJA de barrotes de hierro que DEJA VER lo que hay detrás (un brasero, una cuerda, la marca de un guardián) y sin rótulo.
	## Tapa la casilla igual que la losa (para a la jugadora y a las flechas, que se paran en ella) y se hunde al abrir.
	func _poner_reja() -> void:
		# 3/12/2026 (decisión de Pablo, DIARIO): la REJA modelada que ya existía (PiezaPuzle3D «reja»: marco de piedra con escudo y hoja de barrotes con
		# cerrojo) en vez de los siete barrotes sueltos. La hoja es lo que se hunde al abrir; el marco se queda. Sin modelos, los barrotes de siempre.
		if PiezaPuzle3D.usar_modelos:
			var pieza: PiezaPuzle3D = PiezaPuzle3D.crear("reja")
			var hoja: Node3D = pieza.find_child("hoja", true, false) as Node3D if pieza != null else null
			if hoja != null:
				pieza.sonido = false
				add_child(pieza)
				_losa = hoja
				_y0 = 0.0
				return
			if pieza != null:
				pieza.free()
		var reja := Node3D.new()
		reja.name = "reja"
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(0.16, 0.15, 0.14)
		mat.metallic = 0.7
		mat.roughness = 0.45
		var ancho: float = Terreno3D.casilla * 0.92
		var alto: float = 2.1
		var n_barrotes: int = 7
		for i in range(n_barrotes):
			var b := MeshInstance3D.new()
			var cil := CylinderMesh.new()
			cil.top_radius = 0.035
			cil.bottom_radius = 0.035
			cil.height = alto
			cil.radial_segments = 8
			b.mesh = cil
			b.material_override = mat
			b.position = Vector3(-ancho * 0.5 + ancho * (float(i) + 0.5) / float(n_barrotes), alto * 0.5, 0.0)
			reja.add_child(b)
		for y in [0.25, alto - 0.12]:
			var t := MeshInstance3D.new()
			var caja := BoxMesh.new()
			caja.size = Vector3(ancho, 0.09, 0.09)
			t.mesh = caja
			t.material_override = mat
			t.position = Vector3(0.0, y, 0.0)
			reja.add_child(t)
		_losa = reja
		_y0 = 0.0
		add_child(reja)

	func _cargar_pieza(id: String, mundo: Node) -> Node3D:
		if mundo != null and mundo.has_method("_pieza"):
			var n: Node3D = mundo.call("_pieza", id) as Node3D
			if n != null:
				return n
		var ruta: String = "res://arte/piezas/%s.tscn" % id
		if ResourceLoader.exists(ruta):
			return (load(ruta) as PackedScene).instantiate() as Node3D
		return null

	## 7/12 · Reja COLGADA de un peso (PesoColgante3D): no se hunde, SUBE como un rastrillo a la vez que baja el peso (`altura_colgada`, 0..1).
	var colgada: bool = false

	func altura_colgada(f: float) -> void:
		if _losa != null:
			# 22/12/2026: una reja que recuerda `abierto=<flag>` y está abierta se queda arriba aunque el peso esté en reposo (al volver a montar el nivel bajaba a la vista con la casilla libre)
			var f_hoja: float = 1.0 if (abierta and flag_abierto != "") else clampf(f, 0.0, 1.0)
			_losa.position.y = _y0 + PesoColgante3D.SUBE_REJA * f_hoja

	## ¿Hay tierra en la casilla de la puerta? La del hechizo (escalón, tramo, bloque: `Lanzador3D.hay_tierra_en`) o algo que pesa (una roca, un bloque de piedra: grupo «peso»).
	func _hay_tierra_en_celda() -> bool:
		if not is_inside_tree():
			return false
		for grupo in ["spellcaster", "player"]:
			var lanz: Node = get_tree().get_first_node_in_group(grupo)
			if lanz != null and lanz.has_method("hay_tierra_en"):
				if bool(lanz.call("hay_tierra_en", celda)):
					return true
				break
		for n in get_tree().get_nodes_in_group("peso"):
			if n is Node3D and is_instance_valid(n) and Terreno3D.celda_de((n as Node3D).global_position) == celda:
				return true
		return false

	## ¿Está la jugadora o un enemigo dentro de la casilla de la puerta? Una reja no se cierra sobre nadie.
	func _alguien_en_celda() -> bool:
		var j: Node3D = Puzle3D.jugador_nodo(get_tree(), _mundo)
		if j != null and Terreno3D.celda_de(j.global_position) == celda:
			return true
		for n in get_tree().get_nodes_in_group("combate3d"):
			if n is Combate3D and is_instance_valid(n) and not bool((n as Combate3D).muerto) and Terreno3D.celda_de((n as Combate3D).global_position) == celda:
				return true
		return false

	## Intenta cerrarse con `atasca`: con tierra en su casilla se encaja en la cuña (la casilla sigue libre) y espera a que caduque.
	func _atascar() -> void:
		atascada = true
		_t_atasco = CADA_ATASCO
		set_process(true)
		Sfx.play(self, "puerta_cierra")
		if not colgada and _losa != null:
			var tw: Tween = create_tween()
			tw.tween_property(_losa, "position:y", _y0 - 2.1 + ALTO_ATASCO, 0.35).set_trans(Tween.TRANS_SINE)
		atasco.emit(true)

	func poner(si: bool) -> void:
		if si and atascada:
			# abrir una reja atascada: suelta la cuña y se hunde del todo (sigue «abierta»)
			atascada = false
			atasco.emit(false)
			if not colgada and _losa != null:
				var tw_a: Tween = create_tween()
				tw_a.tween_property(_losa, "position:y", _y0 - 2.1, 0.5).set_trans(Tween.TRANS_SINE)
			return
		if si == abierta:
			return
		if not si and atasca and _hay_tierra_en_celda():
			_atascar()
			return
		# 22/12/2026 (E11): si al cerrar hay algo ocupando la casilla (la roca que calza la reja), cuando salga `BloqueEmpujable3D._acabar_casilla` la libera
		# y la reja, que se ve cerrada, se atraviesa. Se vigila hasta que la casilla quede libre para volver a bloquearla (`_vigilar_cierre`).
		if not si and Terreno3D.bloqueada(celda):
			_vigilando = true
			set_process(true)
		abierta = si
		if si:
			_vigilando = false
		Sfx.play(self, "puerta_abre" if si else "puerta_cierra")     # 13/11 (inventario SFX): antes no sonaba
		if si:
			# 22/12/2026: con una roca dentro la casilla es de la roca, que la libera al salir (soltarla aquí dejaba atravesar la roca y, tras otro cierre, la reja)
			if BloqueEmpujable3D.en(celda) == null:
				Terreno3D.liberar_celda(celda)
		else:
			Terreno3D.bloquear_celda(celda)
		if not colgada:
			var tw: Tween = create_tween()
			tw.tween_property(_losa, "position:y", _y0 - 2.1 if si else _y0, 0.8).set_trans(Tween.TRANS_SINE)
		cambio.emit(si)

	func abrir() -> void:
		poner(true)
		if flag_abierto != "" and abierta and not Flags.i().tiene(flag_abierto):
			Flags.i().poner(flag_abierto)        # 16/12: `abierto=` sin llave (ver `recordar`)

	func cerrar() -> void:
		poner(false)

	func alternar() -> void:
		poner(not abierta)

## C3 · VIGÍA: vigila a los enemigos cuya casilla de partida está en `de` y avisa cuando han caído todos. «Caído» = `muerto` (por daño o hundido: A3 los
## marca igual) o ya liberado. Se fija en `Combate3D.muerto` y no en la señal de muerte porque es lo único que no se pierde: el vigía puede montarse
## después de que alguien muera, y `Estado.enemigo_muerto` solo dice dónde, no cuál. Los enemigos se buscan en los grupos «combate3d» (vivos) y «goblins»
## (siguen ahí ~1,4 s tras morir), cada CADA_LOGICA s, hasta el momento de cumplirse: así también entran los que nazcan algo más tarde.
class VigiaPuzle extends Node:
	signal todos_derrotados
	signal aviso(texto: String)
	signal repuesto(viejo: Variant, nuevo: Node)  ## 28/12: el relevo ha vuelto a crear a un enemigo (el puzle cambia el `pz.nodo`)
	var de: Array = []
	var flag: String = ""
	var completo: bool = false
	var vistos: Array = []                       ## los Combate3D que vigila
	var puesto: bool = false                     ## 27/10: sus ARQUEROS son de puesto (`Combate3D.fijo`): no persiguen, baten desde donde nacen
	## 8/12 (carga_y_tirador; Pablo: «los guerreros tienen que ser una amenaza inmediata y el arquero una amenaza incipiente»): `carga=si` → en cuanto la jugadora pisa
	## una casilla de `de`, todos sus enemigos la ven a la vez (sin esperar a tenerla a RADIO_DETECCION) y van a por ella; los arqueros que no son de puesto también, así
	## que se acercan hasta su alcance (los de puesto siguen siendo torretas).
	var carga: bool = false
	var _cargado: bool = false
	## 11/12 (MS-341, Pablo: «los enemigos deben ser visibles para fomentar la preparación salvo casos especiales (emboscadas o jefes)»): `sale` (de serie SÍ;
	## `sale=no` para emboscadas) → cuando la jugadora llega a la puerta (a SALE_PUERTA casillas o menos de `de`), sus enemigos salen hasta un punto a la vista
	## delante de ella (SALE_DIST u; SALE_DIST_ARQUERO para los arqueros), se plantan un momento (Combate3D.SALE_PAUSA) y luego pelean. No salen: los jefes,
	## los arqueros de puesto, los `quieto`, el asesino oculto y los que ya la persiguen.
	const SALE_PUERTA: int = 1
	const SALE_RADIO: float = 21.0               ## u (unas 9 casillas: lo que mide de fondo una sala grande desde su puerta): un enemigo suyo la tiene en línea libre a esta distancia → salen todos
	const SALE_DIST: float = 3.4
	const SALE_DIST_ARQUERO: float = 4.6
	var sale: bool = true
	var _salido: bool = false
	var debil: String = ""                       ## 6/11 (bloque A2): "" = no toca la debilidad del enemigo (la del nivel); si no, `Combate3D.fijar_debilidad`
	var resiste: String = ""
	var _t: float = 0.0
	var _t_sin: float = 0.0
	var _avisado: bool = false
	## G1 de PLAN_COMBATE (22/11, morir y reintentar): la receta de cada enemigo tal como estaba antes de empezar la pelea, y el nodo del que salió (para cambiar `pz.nodo`).
	var recetas: Array = []
	var originales: Array = []
	var empezado: bool = false                   ## algún enemigo suyo ya está herido, muerto o persiguiendo: el encuentro ha empezado
	var reinicios: int = 0
	## 28/12 («El cebo»): `relevo=<flag>`. Sus enemigos son el MEDIO para resolver la sala, no el objetivo: hasta que la flag esté puesta el encuentro no se da por
	## acabado. La carga se rearma cuando ella sale y ellos vuelven a su sitio, y si mueren todos llega otro igual (sin premio, para que no se pueda ordeñar).
	const RELEVO_S: float = 4.0                  ## s desde que cae el último hasta que puede llegar el relevo
	## Playtest de Pablo: viéndola, el guerrero casi no avanza y no llegaba al fuego. Corre (`va_corriendo`), pero desde el primer instante no da tiempo a dejarlo: al verla se
	## planta con su «!» y arranca a los PLANTADO_S s, o antes si ella sale de `de`, se le acerca a PLANTADO_CERCA casillas o le pega.
	const PLANTADO_S: float = 5.0
	const PLANTADO_CERCA: float = 2.5
	var relevo: String = ""
	var relevos: int = 0
	var mundo: Variant = null                    ## donde se vuelven a crear
	var _t_relevo: float = 0.0
	var _premio_dado: bool = false               ## ya cayó alguno: lo que se reponga no vuelve a soltar nada

	func preparar(p_de: Array, p_flag: String) -> void:
		de = p_de
		flag = p_flag
		# Partida cargada con la sala ya limpia: nace cumplido (sin emitir: la sala no se vuelve a cerrar ni a abrir).
		if (flag != "" and Flags.i().tiene(flag)) or _relevado():
			completo = true

	## La flag del relevo está puesta: la sala ya está resuelta y no hacen falta más.
	func _relevado() -> bool:
		return relevo != "" and Flags.i().tiene(relevo)

	## Sala ya limpia al montar (la flag del vigía está puesta: se volvió de otro nivel o se cargó una partida): sus enemigos NO aparecen. Quita de la escena a los Combate3D cuya
	## casilla de partida está en `de`, con su modelo. Los de fuera de la sala (los sueltos del exterior) vuelven como siempre. Devuelve cuántos quitó.
	func retirar_enemigos() -> int:
		var quitados: int = 0
		var mundo_v: Variant = null
		for grupo in ["combate3d", "goblins"]:
			for n in get_tree().get_nodes_in_group(grupo):
				if not (n is Combate3D) or not is_instance_valid(n) or not de.has(Terreno3D.celda_de((n as Combate3D).casa)):
					continue
				var c: Combate3D = n as Combate3D
				if c.mundo != null:
					mundo_v = c.mundo.get("_goblins")
					if mundo_v is Array:
						(mundo_v as Array).erase(c.pj)
				c.remove_from_group("combate3d")
				c.remove_from_group("goblins")
				if c.pj != null and is_instance_valid(c.pj):
					c.pj.queue_free()
				c.queue_free()
				quitados += 1
		return quitados

	## G1: la jugadora reapareció. Si el encuentro empezó y no está resuelto, quita a todos sus enemigos (vivos, muertos o nacidos después, como los hijos del limo) y los vuelve
	## a crear sanos en su casilla de partida desde la receta. Devuelve {viejo → nuevo} para que el puzle cambie sus `pz.nodo`. {} si no tocaba.
	func reiniciar(p_mundo: Node3D, p_jugador: Jugador3D, p_lanz: Lanzador3D) -> Dictionary:
		if completo or _relevado() or not empezado or recetas.is_empty():
			return {}
		_apuntar_caidos()
		var cambios: Dictionary = _recrear_todos(p_mundo, p_jugador, p_lanz)
		reinicios += 1
		PlayLog.event("encuentro_reiniciado", {"vigia": String(name), "repuestos": cambios.size()})
		return cambios

	## Quita a todos sus enemigos y los vuelve a crear sanos desde las recetas. Devuelve {viejo → nuevo}. Lo usan el reintento (G1) y el relevo (28/12).
	func _recrear_todos(p_mundo: Node3D, p_jugador: Jugador3D, p_lanz: Lanzador3D) -> Dictionary:
		var cambios: Dictionary = {}
		for e in vistos:
			if is_instance_valid(e) and not originales.has(e):
				(e as Combate3D).retirar()
		for i in range(recetas.size()):
			var viejo: Variant = originales[i]
			if is_instance_valid(viejo):
				(viejo as Combate3D).retirar()
			var nuevo: Combate3D = Combate3D.recrear(recetas[i] as Dictionary, p_mundo, p_jugador, p_lanz)
			if nuevo != null:
				if (recetas[i] as Dictionary).has("puestos_hondero"):
					(load("res://enemigos/hondero_ia.gd") as GDScript).call("poner", nuevo, recetas[i]["puestos_hondero"])
				if relevo != "" and _premio_dado:
					_sin_premio(nuevo)
				cambios[viejo] = nuevo
		vistos.clear()
		recetas.clear()
		originales.clear()
		empezado = false
		_salido = false                              # 11/12: al volver a entrar, salen otra vez a la vista
		_cargado = false                             # 28/12: y la carga vuelve a estar lista
		_t_relevo = 0.0
		_t = 0.0                                     # que el siguiente fotograma los vuelva a ver (y a guardar su receta)
		return cambios

	## Ni oro, ni materiales (`cuota_botin` 0 los descarta todos), ni tinta, ni vida.
	func _sin_premio(c: Combate3D) -> void:
		c.premia_tinta = false
		c.suelta_recogibles = false
		c.oro = 0
		c.cuota_botin = 0.0

	func _apuntar_caidos() -> void:
		for e in vistos:
			if not is_instance_valid(e) or bool((e as Object).get("muerto")):
				_premio_dado = true

	func _jugadora() -> Jugador3D:
		var lz: Lanzador3D = get_tree().get_first_node_in_group("spellcaster") as Lanzador3D
		return lz.jugador as Jugador3D if lz != null else null

	## 28/12: ella está fuera y todos los suyos vivos están tranquilos en su sitio → vuelven a estar listos para lanzarse.
	func _comprobar_rearme() -> void:
		var j: Jugador3D = _jugadora()
		if j == null or j.muerto or de.has(Terreno3D.celda_de(j.global_position)):
			return
		var vivos: Array = []
		for e in vistos:
			if is_instance_valid(e) and not (e as Combate3D).muerto:
				if (e as Combate3D).objetivo != null or (e as Combate3D).estado != "patrulla":
					return
				vivos.append(e)
		if vivos.is_empty():
			return
		for e in vivos:
			(e as Combate3D).acosa = false           # como antes de la primera carga; `_comprobar_carga` se lo vuelve a poner
		_cargado = false
		PlayLog.event("vigia_rearme", {"vigia": String(name), "listos": vivos.size()})

	## En `de`, o pegada a su borde (hasta media casilla): arrimada a la pared del pasillo, sus pies caen en la casilla del muro, y eso no es irse.
	func _ronda(p: Vector3) -> bool:
		for c in de:
			var d: Vector3 = p - Terreno3D.centro_de(c)
			if maxf(absf(d.x), absf(d.z)) <= Terreno3D.casilla:
				return true
		return false
	func _soltar_plantados() -> void:
		var j: Jugador3D = _jugadora()
		for e in vistos:
			if j == null or not is_instance_valid(e) or (e as Combate3D).plantado <= 0.0:
				continue
			var c: Combate3D = e as Combate3D
			if not _ronda(j.global_position) or c.health < c.vida_max - 0.01 or c._dist(j.position) <= PLANTADO_CERCA * Terreno3D.casilla:
				c.plantado = 0.001                       # acaba en su próximo fotograma

	## 28/12: han caído todos y la sala sigue sin resolver. Pasados RELEVO_S, y sin que ella esté en `de` ni vea el sitio donde nacen, llegan otros iguales.
	func _comprobar_relevo() -> void:
		var j: Jugador3D = _jugadora()
		if _t_relevo < RELEVO_S or recetas.is_empty() or mundo == null or j == null or j.muerto or de.has(Terreno3D.celda_de(j.global_position)):
			return
		for r in recetas:
			if Terreno3D.linea_libre(j.global_position, (r as Dictionary)["casa"] as Vector3):
				return
		var lz: Lanzador3D = get_tree().get_first_node_in_group("spellcaster") as Lanzador3D
		var cambios: Dictionary = _recrear_todos(mundo as Node3D, j, lz)
		for viejo in cambios:
			repuesto.emit(viejo, cambios[viejo])
		relevos += 1
		PlayLog.event("vigia_relevo", {"vigia": String(name), "repuestos": cambios.size(), "n": relevos})

	func restantes() -> int:
		var n: int = 0
		for e in vistos:
			if is_instance_valid(e) and not bool((e as Object).get("muerto")):
				n += 1
		return n

	func _process(delta: float) -> void:
		if completo:
			return
		if _relevado():
			completo = true                          # 28/12: resuelta la sala, ni más relevos ni avisos de sala limpia
			return
		if relevo != "" and not vistos.is_empty() and restantes() == 0:
			_t_relevo += delta
		else:
			_t_relevo = 0.0
		_t_sin += delta
		_t -= delta
		if _t > 0.0:
			return
		_t = CADA_LOGICA
		_escanear()
		if relevo != "":
			_soltar_plantados()
		if sale and not _salido:
			_comprobar_sale()
		if carga:
			if relevo != "" and _cargado:
				_comprobar_rearme()
			_comprobar_carga()
		if not empezado:
			for e in vistos:
				if not is_instance_valid(e) or bool((e as Combate3D).muerto) or (e as Combate3D).health < (e as Combate3D).vida_max - 0.01 or (e as Combate3D).objetivo != null:
					empezado = true
					break
		if vistos.is_empty():
			# Sin enemigos que casen no se da por limpio (una sala vacía por error abriría todo): se avisa una vez.
			if not _avisado and _t_sin >= T_VIGIA_SIN_ENEMIGOS:
				_avisado = true
				aviso.emit("vigía «%s»: ningún enemigo nace en las %d casillas de de= (usa la casilla de PARTIDA del enemigo)" % [name, de.size()])
			return
		if relevo != "":
			_apuntar_caidos()
			if restantes() == 0:
				_comprobar_relevo()
			return
		if restantes() == 0:
			completo = true
			# El logro va ANTES de poner la flag: la flag abre el cerrojo (`hasta=`) y hace aparecer el cofre, y la respuesta debe llegar en su orden
			# (sala despejada → puerta → cofre), no al revés.
			Puzle3D._logro("sala_limpia", (vistos.back() as Node) if is_instance_valid(vistos.back()) else self)   # el punto: el último enemigo caído
			if flag != "":
				Flags.i().poner(flag)
			todos_derrotados.emit()

	func _comprobar_carga() -> void:
		var j: Node3D = null
		for e in vistos:
			if is_instance_valid(e) and (e as Combate3D).jugador != null:
				j = (e as Combate3D).jugador as Node3D
				break
		if j == null or not is_instance_valid(j) or not de.has(Terreno3D.celda_de(j.global_position)):
			return
		if _cargado:
			# Mientras ella siga en la sala, el arquero que acosa (nace lejos y anda despacio) sigue yendo a donde está ella, hasta tenerla a la vista.
			# Solo los arqueros: a los de cuerpo a cuerpo no se les renueva, para que el humo y el vapor sigan despistándolos como siempre.
			for e in vistos:
				if not is_instance_valid(e):
					continue                                  # 22/12/2026: un enemigo ya liberado no admite el molde (error «cast a freed object»)
				var a: Combate3D = e as Combate3D
				if is_instance_valid(a) and not a.muerto and a.acosa and a.arquero and a.estado != "persigue":
					if a.objetivo == null:
						a.objetivo = a.jugador
					a.ultima_pos = j.position
					a.investiga = maxf(a.investiga, 1.0)
					a.estado = "busca"
			return
		_cargado = true
		var n: int = 0
		for e in vistos:
			if not is_instance_valid(e):
				continue                                      # 22/12/2026: ver arriba
			var c: Combate3D = e as Combate3D
			if is_instance_valid(c) and not c.muerto and c.objetivo == null and not (c.arquero and c.fijo):
				c.objetivo = c.jugador
				c.ultima_pos = j.position
				c.vista_perdida = 0.0
				c.estado = "persigue"
				c.acosa = true                           # no se rinde por distancia (el arquero nace lejos)
				c.investiga = maxf(c.investiga, 6.0)     # y va a buscarla a donde la vio hasta tenerla a la vista
				if relevo != "" and c.health >= c.vida_max - 0.01:
					c.plantado = PLANTADO_S              # lo cuenta y lo acaba `Combate3D._salir`
					c.flotante(c.mundo, c.position + Vector3(0, c.altura + Combate3D.ALTO_BARRA_EXTRA, 0), "!", Color(1, 0.85, 0.2))
					Sfx3D.play(c, c.snd_alerta)
				n += 1
		PlayLog.event("vigia_carga", {"vigia": String(name), "cargan": n})

	func _comprobar_sale() -> void:
		var j: Node3D = null
		for e in vistos:
			if is_instance_valid(e) and (e as Combate3D).jugador != null:
				j = (e as Combate3D).jugador as Node3D
				break
		if j == null or not is_instance_valid(j):
			return
		# Se dispara cuando ella llega junto a la zona de partida, o cuando cualquiera de ellos la tiene en línea libre a SALE_RADIO u o menos (que es lo
		# que pasa al cruzar la puerta: `de` es solo donde nacen, la sala es más grande y ella aún no los ve en pantalla).
		var cj: Vector2i = Terreno3D.celda_de(j.global_position)
		var cerca: bool = false
		for dx in range(-SALE_PUERTA, SALE_PUERTA + 1):
			for dy in range(-SALE_PUERTA, SALE_PUERTA + 1):
				if de.has(cj + Vector2i(dx, dy)):
					cerca = true
		if not cerca:
			for e in vistos:
				if is_instance_valid(e) and not (e as Combate3D).muerto and (e as Combate3D)._ve(SALE_RADIO):
					cerca = true
					break
		if not cerca:
			return
		_salido = true
		var n: int = 0
		for e in vistos:
			if not is_instance_valid(e):
				continue                                      # 22/12/2026: ver `_comprobar_carga`
			var c: Combate3D = e as Combate3D
			# 29/12: el hondero tampoco sale: «salir» lo sacaría de detrás de su cobertura.
			if not is_instance_valid(c) or c.muerto or c.objetivo != null or c.quieto or (c.arquero and c.fijo) or c.saliendo or c.has_node("HonderoIA"):
				continue
			if c._jefe_elem != null or (c.pj != null and String(c.pj.id).contains("jefe")):
				continue                                  # los jefes tienen su propia presentación
			if c._sigilo != null and c._sigilo.oculto():
				continue                                  # el asesino oculto es una emboscada por diseño
			var desde: Vector3 = j.global_position
			var hacia: Vector3 = c.global_position - desde
			hacia.y = 0.0
			var dist: float = SALE_DIST_ARQUERO if c.arquero else SALE_DIST
			if hacia.length() <= dist:
				continue                                  # ya está a la vista: no hace falta que salga
			var a: Vector3 = desde + hacia.normalized() * dist
			# Si el sitio no se pisa (muro, agua), lo busca más atrás, hacia donde está él.
			var paso: float = 0.0
			while paso < hacia.length() - dist and not Caminos3D.transitable(Terreno3D.celda_de(a)):
				paso += 0.5
				a = desde + hacia.normalized() * (dist + paso)
			a.y = c.global_position.y
			if c.get_script() == Combate3D:
				c.salir_al_encuentro(a)
			else:
				# Limo, gólem, chamán, verraco…: llevan su propia IA y no pasan por la de salir. Se despiertan como con `carga`: van hacia ella con la suya.
				c.objetivo = c.jugador
				c.ultima_pos = j.position
				c.vista_perdida = 0.0
				c.estado = "persigue"
				c.acosa = true
				c.investiga = maxf(c.investiga, 6.0)
			n += 1
		PlayLog.event("vigia_sale", {"vigia": String(name), "salen": n})

	func _escanear() -> void:
		for grupo in ["combate3d", "goblins"]:
			for n in get_tree().get_nodes_in_group(grupo):
				if n is Combate3D and not vistos.has(n) and de.has(Terreno3D.celda_de((n as Combate3D).casa)):
					vistos.append(n)
					if relevo != "":
						(n as Combate3D).va_corriendo = true
					if not empezado and not bool((n as Combate3D).muerto):
						var rc: Dictionary = (n as Combate3D).receta()      # G1: los que ya estaban antes de la pelea son los que se reponen al reintentar
						if not rc.is_empty():
							if (n as Node).has_node("HonderoIA"):      # 29/12: la IA del hondero no va en la receta del Combate3D: sin esto volvería como un goblin cualquiera
								rc["puestos_hondero"] = (n as Node).get_node("HonderoIA").get("puestos").duplicate()
							recetas.append(rc)
							originales.append(n)
					if puesto and (n as Combate3D).arquero:
						(n as Combate3D).fijo = true
					if debil != "" or resiste != "":
						(n as Combate3D).fijar_debilidad(debil if debil != "" else (n as Combate3D).debil, resiste if resiste != "" else (n as Combate3D).resiste)

## C3 · CERROJO: las puertas de una sala. Nacen abiertas; se cierran cuando el jugador entra en `sala` y se abren con `abrir` (definitivo: no
## vuelven a cerrarse) o cuando se pone la flag `hasta`. Cada puerta es una PuertaPuzle (bloquea su casilla con Terreno3D.bloquear_celda).
class CerrojoPuzle extends Node3D:
	signal cambio(cerrado: bool)
	var celdas: Array = []
	var sala: Array = []
	var hasta: String = ""
	var mundo: Variant = null
	var cerrado: bool = false
	var vencido: bool = false                    ## ya se abrió "para siempre": entrar en la sala no lo cierra
	var _puertas: Array = []
	var _t: float = 0.0
	var _t_abrir: float = 0.0                    ## 22/12: s reales que faltan para abrir, mientras suena la melodía de sala resuelta (0 = nada pendiente)

	func preparar(p_celdas: Array, p_sala: Array, p_hasta: String, p_mundo: Variant) -> void:
		celdas = p_celdas
		sala = p_sala
		hasta = p_hasta
		mundo = p_mundo
		for c in celdas:
			var pu := PuertaPuzle.new()
			pu.name = "puerta_%d_%d" % [(c as Vector2i).x, (c as Vector2i).y]
			add_child(pu)
			pu.preparar(c as Vector2i)
			pu.poner(true)                       # nace abierta (preparar la deja cerrada y bloqueada)
			pu._losa.position.y = pu._y0 - 2.1   # y ya hundida, sin esperar al tween
			_puertas.append(pu)
		if hasta != "":
			vencido = Flags.i().tiene(hasta)
			Flags.i().flag_cambio.connect(_al_cambiar_flag)

	func _al_cambiar_flag(nombre: String, valor: Variant) -> void:
		if nombre == hasta and valor != null and not (valor is bool and valor == false):
			abrir()

	## Abre para siempre (la regla `cuando=vigia.todos_derrotados hace=cerrojo.abrir`). Si nunca llegó a cerrarse, queda "ya vencido" y no cierra.
	## 22/12: si la sala se acaba de resolver, la reja espera a que la melodía resuelva (`Logros3D.ESPERA_REJA`). Lo que se guarda (la flag, `vencido`) no espera.
	func abrir() -> void:
		vencido = true
		if _t_abrir > 0.0:
			return
		if cerrado:
			_t_abrir = Logros3D.espera_reja()
		if _t_abrir <= 0.0:
			_poner(true)

	## G1 (22/11): la jugadora reapareció fuera. Si la sala no está vencida y estaba cerrada, se abre (y se volverá a cerrar al entrar). Devuelve si la abrió.
	func reiniciar() -> bool:
		if vencido or not cerrado:
			return false
		cerrado = false                              # sin `_poner`: no es un logro, no debe sonar a «puerta abierta»
		for pu in _puertas:
			(pu as PuertaPuzle).poner(true)
		cambio.emit(false)
		_t = 0.5                                     # margen: el modelo de la jugadora puede seguir un fotograma donde murió (dentro de la sala) y la puerta se volvía a cerrar
		return true

	## Cierra a mano (la acción `cerrar`: una sala sin `sala=`, o volver a cerrar). Con la flag `hasta` puesta no cierra.
	func cerrar() -> void:
		if hasta != "" and Flags.i().tiene(hasta):
			return
		vencido = false
		_t_abrir = 0.0
		_poner(false)

	func _poner(abiertas: bool) -> void:
		if cerrado == (not abiertas):
			return
		cerrado = not abiertas
		for pu in _puertas:
			(pu as PuertaPuzle).poner(abiertas)
		if abiertas:
			Puzle3D._logro("puerta_abierta", _puertas[0] as Node if not _puertas.is_empty() else self)
		cambio.emit(cerrado)

	func _process(delta: float) -> void:
		if _t_abrir > 0.0:
			_t_abrir -= delta / maxf(Engine.time_scale, 0.05)
			if _t_abrir <= 0.0:
				_t_abrir = 0.0
				_poner(true)
		_t -= delta
		if _t > 0.0:
			return
		_t = CADA_LOGICA
		if vencido or cerrado or sala.is_empty():
			return
		var j: Node3D = Puzle3D.jugador_nodo(get_tree(), mundo)
		if j == null:
			return
		var c: Vector2i = Terreno3D.celda_de(j.global_position)
		# Pisar la propia puerta no cuenta como entrar (cerrarla encima del jugador lo dejaría atrapado dentro de la losa).
		if sala.has(c) and not celdas.has(c) and _enemigos_fuera().is_empty():
			_poner(false)

	## 17/12 (playtest del Bosque 01, «no he podido pasar la sala de los goblins»): los de la sala salen al encuentro (VigiaPuzle `sale`) y pueden estar
	## en el pasillo cuando ella entra. Si la puerta se cierra entonces, el que quedó fuera no vuelve a casa, el vigía nunca da la sala por limpia y
	## la sala queda cerrada para siempre. Por eso no se cierra mientras quede FUERA alguno vivo que nació dentro: se cierra cuando vuelva (o la siga).
	func _enemigos_fuera() -> Array:
		var fuera: Array = []
		for grupo in ["combate3d", "goblins"]:
			for n in get_tree().get_nodes_in_group(grupo):
				if not (n is Combate3D) or fuera.has(n) or bool((n as Combate3D).muerto):
					continue
				var e: Combate3D = n as Combate3D
				if sala.has(Terreno3D.celda_de(e.casa)) and not sala.has(Terreno3D.celda_de(e.global_position)):
					fuera.append(e)
		return fuera

## C3 · COFRE: la LÓGICA del cofre (cuándo existe, cuándo se abre, qué se recuerda); el dibujo y la animación son de Cofre3D (Pipeline), al que solo se le
## PIDEN estados (ocultar / aparecer / abrir / poner_estado). Estados: oculto → cerrado → abierto. `ctrl` es un objeto con esa API (el Cofre3D real, o uno
## falso en una prueba). Sin modelo o sin tapa que animar (arte sin importar) el cofre funciona igual, solo que sin dibujo.
class CofrePuzle extends Node3D:
	const SelloCera = preload("res://objetos/sello_cera_3d.gd")
	var cera: SelloCera
	var papel: Habla3D
	var _nota: Dictionary = {}
	signal aparecido
	signal abierto
	signal reventado
	var fragil: bool = false                     ## fragil=si (22/12): una explosión que lo alcance lo revienta y se pierde lo que tenía
	var es_roto: bool = false
	var restos: Node3D = null                    ## lo que queda de él (objetos/cofre_roto_3d.gd)
	var celda: Vector2i = Vector2i.ZERO
	var sella_paso: bool = false                 ## 17/12: un cofre no cierra pasos; la jugadora choca solo con su modelo (FuenteSolidez._cierra_paso)
	var expr: Array = []                         ## aparece_si= (vacío = siempre)
	var expr_abre: Array = []                    ## abre_si= (vacío = siempre): mientras no se cumpla el cofre está SELLADO (se ve, pero E avisa y no lo abre). PLAN_PULSO_RESONANTE §8
	var da: Array = []                           ## da= ([{que, n}] o {tabla}): el botín que da al abrirse
	var gasta: bool = false                      ## gasta=si: al abrirse quita 1 de cada objeto `tener.` de su `abre_si` (la llave de la bolsa)
	var gastado: Array = []                      ## lo que gastó de verdad (las pruebas)
	var _gastado_ya: bool = false
	var _contenido_preparado: Array = []
	var _contenido_listo: bool = false
	var botin_dado: Array = []                   ## lo que dio de verdad al abrirse (las pruebas)
	var glifo: String = ""                       ## glifo= (id del libro): abrirlo da ese glifo con la secuencia del cofre legendario (SecuenciaCofreLegendario3D)
	var secuencia: SecuenciaCofreLegendario3D = null
	var sello: String = ""                       ## sello= (22/11): abrirlo da ese elemento (flag `global.sello.<id>`, la misma que rearma `EncargoMarimanta.rearmar_sellos`)
	var reto: String = ""                        ## reto= (23/11, H6): la flag que resuelve la sala con el glifo que da este cofre; la pista de uso (`PistaGlifo`) se va al ponerse. Sin ella, al primer lanzamiento con el glifo
	var reto_en: Variant = null                  ## reto_en=x,z (23/11, H6): la casilla donde el suelo enseña el marcador suave de la runa (desde dónde usarla)
	var calidad: String = ""                     ## `modelo=epico|legendario` (24/10, PLAN_PULSO_RESONANTE §7): el cofre sin abrir echa una COLUMNA DE LUZ de ese color y al abrirse suelta motas de él (VfxCalidad3D)
	var columna: Node3D = null                   ## la columna de luz mientras el cofre está cerrado
	var flag_abierto: String = ""
	var puzle: Variant = null                    ## el Puzle3D que sabe evaluar la expresión
	var mundo: Variant = null
	var modelo: Node3D = null
	var ctrl: Object = null
	var es_oculto: bool = true
	var es_cerrado: bool = false
	var es_abierto: bool = false
	var iniciado: bool = false
	var _abriendo: bool = false
	var _cuerpo: CollisionObject3D = null
	var _capa0: int = 0
	var _bloqueada: bool = false
	var _t: float = 0.0

	func preparar(p_celda: Vector2i, p_expr: Array, p_flag: String, p_puzle: Variant, p_mundo: Variant, escena: String, p_abre_si: Array = [], p_glifo: String = "") -> void:
		celda = p_celda
		add_to_group("e_cofre")                # CargarObjeto3D: E abre el cofre antes que coger un jarrón
		expr = p_expr
		expr_abre = p_abre_si
		glifo = p_glifo
		flag_abierto = p_flag
		puzle = p_puzle
		mundo = p_mundo
		position = Terreno3D.centro_de(celda, Terreno3D.y_pies(celda))
		if escena != "" and ResourceLoader.exists(escena):
			modelo = (load(escena) as PackedScene).instantiate() as Node3D
			add_child(modelo)
			ctrl = Cofre3D.en(modelo)            # null si el modelo no trae tapa: funciona sin dibujo
			_cuerpo = modelo.get_node_or_null("cuerpo") as CollisionObject3D
			if _cuerpo != null:
				_capa0 = _cuerpo.collision_layer
		_poner_estado("oculto")                  # sin parpadeo: hasta `arrancar` (con todas las piezas montadas) no se sabe cuál toca

	func configurar_sello(p: Dictionary) -> void:
		if p.has("cera"):
			cera = SelloCera.new()
			cera.name = "Cera"
			cera.preparar(float(p.cera), flag_abierto + ".cera", modelo)
			add_child(cera)
		if p.has("papel"):
			_nota = {"texto": p.papel, "titulo": p.get("titulo", ""), "flag": p.get("lectura", "")}

	func _mostrar_papel() -> void:
		if _nota.is_empty() or papel != null:
			return
		papel = Habla3D.new()
		papel.name = "Papel"
		papel.en_cofre = true
		papel.preparar("nota", celda, _nota)
		papel.position = Vector3(0, 0.62, 0.15)
		add_child(papel)

	## Segunda pasada: ya están todas las piezas, así que `aparece_si` se puede evaluar. Una partida cargada manda: `abierto` puesta = nace abierto.
	func arrancar() -> void:
		iniciado = true
		if flag_abierto != "" and Flags.i().tiene(flag_abierto):
			_poner_estado("abierto")
			if glifo != "":
				Repertoire.unlock_sigil(glifo)       # partida cargada: el glifo que dio este cofre ya es tuyo
			if sello != "":
				Repertoire.unlock_element(sello)     # y el sello, igual
		elif expr.is_empty() or bool(puzle.call("cumple_expr", expr)):
			_poner_estado("cerrado")             # ya se cumplía al montar: sin efecto de aparición
		Flags.i().flag_cambio.connect(_al_cambiar_flag)

	## 22/12 (`fragil=si`): lo llama quien explota cerca (Barril3D, grupo «explosionable»). Cerrado y a la vista: revienta, no da nada y no vuelve a abrirse en esta visita (al recargar el
	## nivel vuelve entero, con su barril). Abriéndose o ya abierto, el premio ya es de la jugadora: no le pasa nada.
	func recibir_explosion(punto: Vector3) -> void:
		if not fragil or not es_cerrado or _abriendo:
			return
		es_cerrado = false
		es_roto = true
		remove_from_group("e_cofre")
		remove_from_group("explosionable")
		_columna_actualizar()
		if modelo != null and is_inside_tree():
			restos = (load("res://objetos/cofre_roto_3d.gd") as GDScript).new() as Node3D
			add_child(restos)
			restos.call("montar", modelo, _hacia_libre(global_position - punto))
			modelo.visible = false               # el cuerpo de choque sigue: queda el cofre roto en su casilla
		Sfx.play(self, "derrumbe", 1.25)
		var lz: Node = get_tree().get_first_node_in_group("spellcaster") if is_inside_tree() else null
		if lz != null and lz.has_method("avisar"):
			lz.call("avisar", "El cofre ha reventado: se ha perdido lo que guardaba", Color(1.0, 0.72, 0.5))
		reventado.emit()

	## La tapa cae hacia la casilla libre que más se aleje de la explosión (nunca dentro de una pared).
	func _hacia_libre(lejos: Vector3) -> Vector3:
		var mejor := Vector3(0.0, 0.0, 1.0)
		var nota: float = -INF
		for d: Vector2i in [Vector2i(0, 1), Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, -1)]:
			var c: Vector2i = celda + d
			if not Terreno3D.en_mapa(c) or Terreno3D.bloqueada(c):
				continue
			var v := Vector3(d.x, 0.0, d.y)
			var n: float = v.dot(lejos.normalized())
			if n > nota:
				nota = n
				mejor = v
		return mejor

	func _al_cambiar_flag(nombre: String, valor: Variant) -> void:
		var puesta: bool = valor != null and not (valor is bool and valor == false)
		if cera != null and nombre == cera.bandera:
			cera.actualizar(not es_oculto, es_abierto)
			return
		if nombre == flag_abierto and puesta and not es_abierto and not es_roto:
			_poner_estado("abierto")             # la partida se cargó DESPUÉS de montar el nivel
		else:
			_revisar()

	## De golpe y sin efecto (montar, cargar partida). `e`: oculto | cerrado | abierto.
	func _poner_estado(e: String) -> void:
		es_oculto = e == "oculto"
		es_cerrado = e == "cerrado"
		es_abierto = e == "abierto"
		_abriendo = false
		if ctrl != null:
			ctrl.call("poner_estado", StringName(e))
		if modelo != null:
			modelo.visible = not es_oculto       # Cofre3D.ocultar() no hace nada sin tapa: se asegura aquí
		_colision(not es_oculto)
		if cera != null:
			cera.actualizar(not es_oculto, es_abierto)
		if es_abierto:
			_mostrar_papel()
		_columna_actualizar()

	## Colisión del jugador (la casilla) y del cuerpo del modelo: solo existen mientras el cofre existe.
	func _colision(activa: bool) -> void:
		if activa and not _bloqueada:
			Terreno3D.bloquear_celda(celda)
			_bloqueada = true
		elif not activa and _bloqueada:
			Terreno3D.liberar_celda(celda)
			_bloqueada = false
		if _cuerpo != null:
			_cuerpo.collision_layer = _capa0 if activa else 0

	## La columna de luz de la calidad (solo épico y legendario; el raro, 27/12, no lleva): encendida mientras el cofre está cerrado y se ve; se apaga al abrirse.
	func _columna_actualizar() -> void:
		if calidad == "" or calidad == Objetos.CALIDAD_RARO or not Objetos.CALIDADES.has(calidad):
			return
		var debe: bool = es_cerrado and modelo != null and is_inside_tree()
		if debe and columna == null:
			if calidad == "legendario" and BrilloTapa3D.BRILLO_TAPA_LEGENDARIO:
				columna = BrilloTapa3D.crear(ctrl, Objetos.CALIDADES[calidad]["color"])      # 7.º encargo: brillo en el contorno de la tapa en vez de la columna (misma condición de `debe`)
			if columna == null:
				columna = VfxCalidad3D.columna_luz(self, Objetos.CALIDADES[calidad]["color"])
		elif not debe and columna != null:
			VfxCalidad3D.apagar(columna)
			columna = null

	func _columna_actualizar_ceremonia() -> void:
		if columna != null:
			VfxCalidad3D.apagar(columna)
			columna = null

	func _revisar() -> void:
		if iniciado and es_oculto and puzle != null and bool(puzle.call("cumple_expr", expr)):
			aparecer()

	## oculto → cerrado, con el efecto de Cofre3D. false si no estaba oculto.
	func aparecer() -> bool:
		if not es_oculto:
			return false
		es_oculto = false
		es_cerrado = true
		_colision(true)
		if cera != null:
			cera.actualizar(true, false)
		# 30/11 (Pablo: «cuando aparezca un cofre la cámara se mueve momentáneamente al cofre», como Link's Awakening): el estado lógico cambia YA (la colisión, la señal, las pruebas), pero el
		# EFECTO (pop del modelo, destello, columna de luz, logro «cofre_aparece» con su aviso) lo hace `ViajeCamaraCofre` cuando la cámara ya ha llegado, o al instante si el cofre está a la vista,
		# lejísimos, el viaje está apagado o no hay cámara (pruebas con un mundo falso). Un solo punto para todos los cofres del motor de puzles. Ver presentacion/viaje_camara_cofre.gd.
		ViajeCamaraCofre.aparecer_con_aviso(mundo, self, _efecto_aparecer)
		aparecido.emit()
		return true

	## El efecto de aparición (lo que `aparecer` hacía de golpe): modelo visible, `Cofre3D.aparecer`, columna de luz y el logro con su aviso. No hace nada si el cofre ya no está «cerrado»
	## (se abrió, se ocultó o se cargó una partida mientras la cámara viajaba).
	func _efecto_aparecer() -> void:
		if not es_cerrado or es_abierto:
			return
		if modelo != null:
			modelo.visible = true
		if ctrl != null:
			ctrl.call("aparecer")
		_columna_actualizar()
		Puzle3D._logro("cofre_aparece", self)

	## Abre el cofre (E del jugador o la acción `abrir`). La flag se pone cuando TERMINA de abrirse (la señal `abierto` de Cofre3D).
	func abrir() -> bool:
		if not es_cerrado or _abriendo:
			return false
		if not sellado_cumplido() or not _cabe_premio():
			return false
		if (glifo != "" or calidad in ["epico", "legendario"]) and ctrl != null:
			# El cofre que da un glifo: lo abre la secuencia (cámara, luz, tapa, glifo, libro). Ella llama a `Cofre3D.abrir` a su hora.
			if StringName(ctrl.call("estado_nombre")) != &"cerrado":
				return false
			_abriendo = true
			secuencia = SecuenciaCofreLegendario3D.new()
			secuencia.name = "Secuencia"
			_preparar_contenido()
			if not _contenido_preparado.is_empty():
				secuencia.objeto_presentado = str(_contenido_preparado[0].get("que", "oro"))
			if glifo == "" and _contenido_preparado.any(func(it: Dictionary) -> bool: return str(it.get("que", "")) == "engarce_glifo"):
				# 26/12 (Pablo: el tercer hueco es la recompensa del Elemental): si el engarce abre un hueco nuevo, la ceremonia enseña ESO y lo demás se anuncia al acabar.
				secuencia.hueco = Mejoras.hueco_del_siguiente_engarce()
			for premio in _contenido_preparado:
				var indice := Estado.GEMAS.find(premio.get("que",""))
				if indice>=0 and not Estado.i().engarzada(indice):
					secuencia.gema = indice
					break
			secuencia.calidad = calidad if calidad != "" else "legendario"
			secuencia.reto = reto
			secuencia.reto_en = reto_en
			secuencia.recompensa_lista.connect(_al_abrirse, CONNECT_ONE_SHOT)
			add_child(secuencia)
			if not secuencia.iniciar(self, ctrl, mundo, glifo):
				_abriendo = false
				secuencia.queue_free()
				secuencia = null
				return false
			_gastar()
			_columna_actualizar_ceremonia()
			return true
		if ctrl == null:
			_gastar()
			_al_abrirse()
			return true
		if not bool(ctrl.call("abrir")):
			return false                          # aún apareciendo: el jugador volverá a pulsar
		_abriendo = true
		ctrl.connect("abierto", _al_abrirse, CONNECT_ONE_SHOT)
		_gastar()
		return true

	## `gasta=si`: quita de la bolsa 1 de cada objeto `tener.<objeto>` del grupo de `abre_si` que se cumple (la llave). Una sola vez.
	func _gastar() -> void:
		if not gasta or _gastado_ya:
			return
		_gastado_ya = true
		for g in expr_abre:
			if puzle != null and not bool(puzle.call("cumple_expr", [g])):
				continue
			for t in (g as Array):
				if String((t as Dictionary)["tipo"]) == "tener" and not bool((t as Dictionary)["neg"]):
					var ob: String = String((t as Dictionary)["objeto"])
					if Estado.i().quitar(ob, 1):
						gastado.append(ob)
			return

	## ¿Se cumple `abre_si`? (vacío = sí).
	func sellado_cumplido() -> bool:
		if cera != null and not cera.fundida:
			return false
		return expr_abre.is_empty() or puzle == null or bool(puzle.call("cumple_expr", expr_abre))

	## El arcón de cera con un premio fijo sigue disponible si no cabe en la bolsa.
	func _cabe_premio() -> bool:
		if cera == null or da.size() != 1 or da[0].has("tabla"):
			return true
		var id := String(da[0].que)
		if id == "oro" or Estado.i().sitio_para(id) >= int(da[0].n):
			return true
		var lz := get_tree().get_first_node_in_group("spellcaster")
		if lz != null and lz.has_method("avisar"):
			lz.call("avisar", "Haz sitio en la mochila para recoger el premio.", Color("ffdb83"))
		return false

	## `da=`: el botín del cofre, UNA vez, al acabar de abrirse (un cofre que nace ya abierto no vuelve a dar). Oro y lo que quepa en la mochila (lo que no cabe se queda y se avisa).
	## Devuelve lo que entró: [{que, n}].
	func _preparar_contenido() -> void:
		if _contenido_listo:
			return
		_contenido_listo = true
		for it0 in da:
			if (it0 as Dictionary).has("tabla"):
				_contenido_preparado.append_array(Botin.tirar(String(it0["tabla"])))
			else:
				_contenido_preparado.append(it0)

	func dar_botin() -> Array:
		var dado: Array = []
		var texto: PackedStringArray = []
		var sin_sitio: bool = false
		var color: Color = Color(1.0, 0.9, 0.6)
		var mejor: float = -1.0
		_preparar_contenido()
		var items: Array = _contenido_preparado
		for it in items:
			var que: String = String((it as Dictionary)["que"])
			var n: int = int((it as Dictionary)["n"])
			if que == "oro":
				Estado.i().dar_oro(n)
				Sfx.play_ui("moneda")                        # gamefeel U4
				dado.append({"que": que, "n": n})
				texto.append("%d de oro" % n)
				continue
			var entra: int = Estado.i().agregar(que, n)
			if entra > 0:
				dado.append({"que": que, "n": entra})
				texto.append("%d × %s" % [entra, Objetos.nombre(que)])
				var rareza: float = float(Objetos.CALIDADES.keys().find(Objetos.calidad(que)))
				if rareza > mejor:
					mejor = rareza
					color = Objetos.color_calidad(que).lightened(0.6)
			if entra < n:
				sin_sitio = true
		# 27/12/2026: la receta que enseña este cofre (`se_conoce = flag:<su flag>` en recetas.tsv) se aprende al abrirlo y va en el MISMO aviso, para que uno no tape al otro.
		var nombres: PackedStringArray = []
		for rid in Sintesis.aprender_de_flag(flag_abierto):
			nombres.append(Sintesis.nombre_receta(rid))
		if (not da.is_empty() or not nombres.is_empty()) and (_hueco_nuevo() == 0 or sin_sitio or not nombres.is_empty()):      # 26/12: lo que da el cofre del hueco lo anuncia su ceremonia
			var lz: Node = get_tree().get_first_node_in_group("spellcaster") if is_inside_tree() else null
			if lz != null and lz.has_method("avisar"):
				var aviso: String = "Cofre abierto: %s%s" % [", ".join(texto) if not texto.is_empty() else "vacío", " (la mochila está llena: lo demás se queda aquí)" if sin_sitio else ""]
				if not nombres.is_empty():
					aviso += "\n%s: %s" % ["Receta nueva" if nombres.size() == 1 else "Recetas nuevas", ", ".join(nombres)]
				lz.call("avisar", aviso, color)
		return dado

	## `sello=`: apunta el sello como ganado (vale para los demás niveles) y lo desbloquea ya. Avisa solo si era nuevo.
	func _dar_sello() -> void:
		if sello == "":
			return
		Flags.i().poner(EncargoMarimanta.SELLO_GANADO + sello)
		if Repertoire.unlock_element(sello):
			var lz: Node = get_tree().get_first_node_in_group("spellcaster") if is_inside_tree() else null
			if lz != null and lz.has_method("avisar"):
				lz.call("avisar", "Sello de %s conseguido: ya puedes dibujarlo." % sello, Color(1.0, 0.9, 0.6))
			LaminaGlifo.mostrar(self, sello, true, true)          # 23/11: la ficha del sello nuevo (pausa y se cierra con E/clic)

	## El hueco del grimorio que está enseñando la ceremonia de este cofre (0 = ninguno).
	func _hueco_nuevo() -> int:
		return secuencia.hueco if is_instance_valid(secuencia) else 0

	func _al_abrirse() -> void:
		# La mochila puede llenarse mientras se mueve la tapa.
		if not _cabe_premio():
			_poner_estado("cerrado")
			return
		_abriendo = false
		es_cerrado = false
		es_abierto = true                         # antes de poner la flag: su aviso no debe tomarse por una carga de partida
		_columna_actualizar()                     # apaga la columna de luz
		if calidad != "" and calidad != Objetos.CALIDAD_RARO and Objetos.CALIDADES.has(calidad) and get_parent() is Node3D and is_inside_tree():      # el raro lleva sus motas cian (Cofre3D)
			VfxCalidad3D.motas(get_parent() as Node3D, global_position + Vector3(0.0, 1.0, 0.0), Objetos.CALIDADES[calidad]["color"], MOTAS_APERTURA, 1.4, 0.1, 2.0, 0.5)
		_mostrar_papel()
		botin_dado = dar_botin()
		_dar_sello()
		if flag_abierto != "":
			Flags.i().poner(flag_abierto)
		if _hueco_nuevo() > 0:
			# 26/12: la ceremonia ha enseñado el hueco; lo demás del cofre (la savia, el oro) lo anuncia ella al cerrarse.
			var resto: PackedStringArray = []
			for it in botin_dado:
				if str(it["que"]) == "engarce_glifo":
					continue
				resto.append("%d de oro" % int(it["n"]) if str(it["que"]) == "oro" else AvisoObjeto.texto(str(it["que"]), int(it["n"])))
				if secuencia.tras_hueco_icono == "" and str(it["que"]) != "oro":
					secuencia.tras_hueco_icono = str(it["que"])
			secuencia.tras_hueco = " · ".join(resto)
		elif glifo == "":
			Puzle3D._logro("cofre_abierto", self)     # el cofre que da un glifo lleva su propio aviso dorado (la secuencia): el rótulo de siempre taparía el primer plano
		abierto.emit()

	func _process(delta: float) -> void:
		_t -= delta
		if _t > 0.0:
			return
		_t = CADA_COFRE
		_revisar()

	func _unhandled_input(ev: InputEvent) -> void:
		if not (ev is InputEventKey) or not es_cerrado or _abriendo:
			return
		var k: InputEventKey = ev as InputEventKey
		if not k.pressed or k.echo or not k.is_action("interactuar"):
			return
		var j: Node3D = Puzle3D.jugador_nodo(get_tree(), mundo)
		if j == null:
			return
		var d: Vector3 = j.global_position - global_position
		d.y = 0.0
		if d.length() > ALCANCE_COFRE:
			return
		if not sellado_cumplido():
			# Sellado: se ve pero no se abre. El aviso dice que algo tiene que despertarlo (el receptor y el pulso, PLAN §8).
			var lz: Node = get_tree().get_first_node_in_group("spellcaster")
			if lz != null and lz.has_method("avisar"):
				var texto := TXT_COFRE_SELLADO
				if cera != null and not cera.fundida:
					texto = "Cera. Lanza un haz de fuego y vuelve a mantener pulsada la misma tecla."
				lz.call("avisar", texto, Color(0.7, 0.85, 1.0))
			get_viewport().set_input_as_handled()
			return
		if abrir():
			get_viewport().set_input_as_handled()
