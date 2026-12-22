class_name Colmena3D
extends Area3D

## COLMENA (F1 de docs/PLAN_BASE_DATOS.md §3.2, 29/10; pieza nueva de Puzle3D: `; pieza <id> colmena <x> <y>`). Una colmena colgada de un árbol. Premia pensar el elemento:
##   · VIENTO  la descuelga: cae el PANAL al suelo (`panal` 1–2, lo dice `reactivos_mapa.tsv`) y la colmena queda vacía. Una sola vez (la flag `<nivel>.colmena.<id>` sobrevive a recargar y guardar).
##   · FUEGO   la quema: una NUBE DE VENENO de 3 s alrededor (si la jugadora está dentro, `Jugador3D.envenenar`) y NADA de panal; también gasta la flag.
## Cualquier otro elemento no hace nada. Una colmena ya usada (flag puesta al montar) nace vacía.
##
## ASPECTO: primitivas (una gota de cera dorada colgando de una rama) hasta que el Pipeline dibuje la pieza `colmena` (docs/DIARIO.md, petición): si existe
## `res://arte/piezas/colmena.tscn` se enseña ella en su lugar. No bloquea su casilla (cuelga de un árbol que sí lo hace).
##
## 13/12 (Pablo, revisión de reactivos: «Lo ideal sería que fuera reaccionable a golpes o viento. Por ejemplo que esté colgado en un árbol y un golpe con
## tierra haga temblar el árbol y tire la colmena con abejas»): como el nido, la colmena cuelga de UN ÁRBOL QUE TRAE CONSIGO (bloquea su casilla; `con_arbol`
## = false, clave `arbol=no` de la pieza, la deja suelta como antes) y la caja de acierto está en el TRONCO, a la altura a la que vuelan los hechizos (antes
## estaba a 1,4 u y las flechas pasaban por debajo: «dice que reacciona y no cambia nada»).
##   · TIERRA  el golpe en el tronco sacude el árbol: el panal se descuelga y cae a la casilla libre del lado del golpe (`reactivos_mapa.tsv`, fila
##             `colmena` / `tierra`) y sale un ENJAMBRE (objetos/enjambre_abejas_3d.gd) que zumba unos segundos y pica a quien se quede cerca.
##   · VIENTO  como antes: cae el panal, sin abejas (la manera limpia).
##   · FUEGO   como antes: arde el panal en el árbol, nube de veneno y nada de panal.
##
## 21/12 (docs/PLAN_INTERACCIONES_POR_FORMA_2026-12-21.md): la forma del FUEGO cuenta. El TOQUE no la quema, la AHÚMA: las abejas se calman y el panal cae entero, sin enjambre ni veneno
## (la manera limpia para quien aún no tiene viento). La flecha, el haz y el muro la queman, como siempre.
##
## Es un reactivo de hechizos como el resto (capa `Lanzador3D.CAPA_REACTIVO`, `on_spell_hit` / `spell_reacts` / `carried_element` / `nivel_altura`).

signal panal_cae
signal arde

const ALTO_COLGADA: float = 1.4          ## u sobre el suelo a la que cuelga (los hechizos vuelan a ~1 u: la esfera de acierto, de 0,7 u de radio, cubre de 0,7 a 2,1)
const RADIO_HIT: float = 0.7
const T_NUBE: float = 3.0                ## s que dura la nube de veneno
const RADIO_NUBE: float = 1.5            ## u alrededor de la colmena donde envenena
const RADIO_NUBE_ARBOL: float = 2.6      ## u con árbol (13/12): cubre el centro de las casillas pegadas al árbol (2,3 u), que es donde se puede estar
const VENENO_DPS: float = 3.0           ## el mismo veneno que la bola del chamán (BolaVeneno3D)
const VENENO_S: float = 3.0
const FLAG_TROZO: String = "colmena"     ## el trozo de en medio de `<nivel>.colmena.<id>`
const COLOR_CERA: Color = Color(0.95, 0.76, 0.3)
const ARBOL: String = "arbol_redondo"    ## el árbol del que cuelga (pieza del decorado), como el del nido
const ALTO_EN_COPA: float = 0.40         ## a qué fracción del alto del árbol cuelga (bajo la copa, para que la cámara la vea)
const FRENTE_EN_COPA: float = 0.30       ## cuánto se adelanta hacia la cámara (+z), en fracción del fondo del árbol
const ESCALA_EN_ARBOL: float = 1.5       ## la colmena, agrandada por igual en los tres ejes: a su tamaño se pierde en un árbol de 4 u
const ALTO_TRONCO: float = 1.0           ## u: centro de la caja de acierto con árbol (por ahí vuelan los hechizos)
const T_CAIDA: float = 0.45              ## s que tarda el panal en llegar al suelo
const ENJAMBRE = preload("res://objetos/enjambre_abejas_3d.gd")

var celda: Vector2i = Vector2i.ZERO
var nivel: String = ""
var estado: String = "colgada"           ## colgada · vacia (cayó el panal) · ardiendo · quemada
var colgada: bool = true                 ## condición de Puzle3D: sigue colgando con su panal
var soltado: Array = []                  ## lo que soltó al caer el panal ([{que, n}]; vacío si ardió)
var envenenadas: int = 0                 ## veces que la nube envenenó a la jugadora (las pruebas)
var _visual: Node3D = null
var _nube: NubeVeneno3D = null            ## F4: la nube de verdad (`NubeVeneno3D`), hija de la colmena y llamada «nube_veneno»
var _t_nube: float = 0.0
var _panal: Node3D
var _combustion: Node3D
var _caida: Tween
var vacia_inicial := false                ## El banco ya se saqueó antes de llegar al claro.
var con_arbol: bool = true               ## cuelga de un árbol propio (clave `arbol=no` de la pieza: suelta, como antes del 13/12)
var via_caida: String = ""               ## por qué vía cayó el panal (viento | tierra); "" si no ha caído
var enjambres: int = 0                   ## enjambres que ha soltado (las pruebas)
var _arbol: Node3D = null
var _alto: float = 0.0                   ## u a las que cuelga el modelo sobre el suelo (0 sin árbol: el modelo ya trae su altura)
var _frente: float = 0.0


func preparar(p_celda: Vector2i, p_nivel: String = "") -> void:
	celda = p_celda
	nivel = p_nivel
	position = Terreno3D.centro_de(celda, Terreno3D.y_pies(celda))


## `<nivel>.colmena.<id>` en minúsculas y con «_» donde no valga otra cosa.
static func flag_de(p_nivel: String, id: String) -> String:
	return "%s.%s.%s" % [_limpio(p_nivel), FLAG_TROZO, _limpio(id)]


static func _limpio(t: String) -> String:
	var r: String = ""
	for ch in t.to_lower():
		r += ch if ((ch >= "a" and ch <= "z") or (ch >= "0" and ch <= "9") or ch == "_") else "_"
	return r if r != "" else "x"


func flag() -> String:
	return flag_de(nivel, String(name))


func _ready() -> void:
	monitoring = false
	monitorable = true
	collision_mask = 0
	collision_layer = Lanzador3D.CAPA_REACTIVO
	add_to_group("colmena")
	add_to_group(preload("res://mundo/quimica_entorno_3d.gd").GRUPO)      # 22/12: el fuego del mundo también la quema (`recibir_fuego`)
	add_to_group(HechizoVivo.GRUPO_TOCABLE)      # 21/12: el toque y el muro quieto también la alcanzan
	var forma := CollisionShape3D.new()
	var esfera := SphereShape3D.new()
	esfera.radius = RADIO_HIT
	forma.shape = esfera
	_poner_arbol()
	forma.position = Vector3(0.0, ALTO_TRONCO if _arbol != null else ALTO_COLGADA, 0.0)
	add_child(forma)
	_poner_visual()
	if _arbol != null:
		_visual.position = Vector3(0.0, _alto, _frente)
		_visual.scale = Vector3.ONE * ESCALA_EN_ARBOL
		Terreno3D.bloquear_celda(celda)
	_panal = _visual.get_node_or_null("panal") as Node3D
	if _panal != null:
		_combustion = preload("res://presentacion/combustion_objeto_3d.gd").new()
		add_child(_combustion)
		_combustion.escala_llamas = 0.65
		_combustion.cantidad_focos = 5
		_combustion.copiar_materiales = true
		_combustion.montar(_panal,false)
	if vacia_inicial or (nivel != "" and Flags.i().tiene(flag())):
		_dejar_vacia(false)
	set_process(false)


## El árbol del que cuelga (como `Nido3D._poner_arbol`). Sin la pieza o sin su modelo, la colmena se queda como antes.
func _poner_arbol() -> void:
	if not con_arbol:
		return
	_arbol = Pieza3D.crear_visual(ARBOL)
	if _arbol == null:
		return
	_arbol.name = "arbol"
	add_child(_arbol)
	var caja: AABB = Pieza3D._caja(_arbol, Transform3D.IDENTITY)
	if caja.size.y > 0.5:
		_alto = caja.position.y + caja.size.y * ALTO_EN_COPA
		_frente = caja.size.z * FRENTE_EN_COPA
	else:
		_arbol.queue_free()
		_arbol = null


func _poner_visual() -> void:
	var ruta: String = "res://arte/piezas/colmena.tscn"
	if ResourceLoader.exists(ruta):
		var n: Node3D = (load(ruta) as PackedScene).instantiate() as Node3D
		if n != null:
			n.name = "modelo"
			add_child(n)
			_visual = preload("res://presentacion/partes_colmena_3d.gd").crear(n)
			_visual.name = "modelo"
			add_child(_visual)
			n.free()
			return
	var raiz := Node3D.new()
	raiz.name = "modelo"
	var rama := MeshInstance3D.new()
	var cil := CylinderMesh.new()
	cil.top_radius = 0.04
	cil.bottom_radius = 0.05
	cil.height = 0.5
	var mrama := StandardMaterial3D.new()
	mrama.albedo_color = Color(0.36, 0.25, 0.16)
	cil.material = mrama
	rama.mesh = cil
	rama.position = Vector3(0.0, ALTO_COLGADA + 0.45, 0.0)
	raiz.add_child(rama)
	var cuerpo := MeshInstance3D.new()
	cuerpo.name = "panal"
	var es := SphereMesh.new()
	es.radius = 0.28
	es.height = 0.62
	es.radial_segments = 10
	es.rings = 6
	var m := StandardMaterial3D.new()
	m.albedo_color = COLOR_CERA
	m.roughness = 0.6
	es.material = m
	cuerpo.mesh = es
	cuerpo.position = Vector3(0.0, ALTO_COLGADA, 0.0)
	raiz.add_child(cuerpo)
	add_child(raiz)
	_visual = raiz


## --- Contrato con los hechizos ---

## 13/11 (tarea 11): por propiedades (`Materia.via`): el aire (sopla) la descuelga, el calor la quema. Magma y naturaleza no cuentan (siguen sin hacerle nada).
func on_spell_hit(rune_data: RuneData, direccion: Vector3 = Vector3.ZERO, hechizo: Hechizo = null) -> void:
	if rune_data == null:
		return
	match Materia.via(Materia.de(hechizo if hechizo != null else rune_data)):
		"viento":
			caer_panal("viento", direccion)
		"tierra":
			if _arbol != null:
				caer_panal("tierra", direccion)
		"fuego":
			if Lanzador3D.gesto_del_golpe(hechizo) == "toque":
				ahumar(direccion)
			else:
				arder(Lanzador3D.ultimo_impacto)


func spell_reacts(rune_data: RuneData, _direccion: Vector3 = Vector3.ZERO, hechizo: Hechizo = null) -> bool:
	return reaccion_a(rune_data, hechizo) != ""


## 21/12: qué le haría este hechizo, con el nombre que enseña la previsión. "" = nada.
func reaccion_a(rune_data: RuneData, hechizo: Hechizo = null) -> String:
	if rune_data == null or estado != "colgada":
		return ""
	var e: String = Materia.via(Materia.de(hechizo if hechizo != null else rune_data))
	if e == "fuego":
		return "ahuma" if Lanzador3D.gesto_del_golpe(hechizo) == "toque" else "arde"
	return "activa" if e == "viento" or (e == "tierra" and _arbol != null) else ""


## 21/12: el toque de fuego echa humo, las abejas se duermen y el panal cae entero (el botín del viento).
func ahumar(direccion: Vector3 = Vector3.ZERO) -> void:
	if estado != "colgada":
		return
	if is_inside_tree():
		JarronCargado.nube_humo(get_tree(), global_position + Vector3(0.0, _alto * 0.5, _frente), 0.7, 0.9)
	caer_panal("humo", direccion)
	PlayLog.event("variante_forma", {"objeto": "colmena", "gesto": "toque", "efecto": "ahuma"})


## 22/12 · Química del entorno: el incendio, la explosión o el gas ardiendo la queman como la flecha de fuego (nube de veneno y nada de panal).
func recibir_fuego(desde: Vector3, _causa: String) -> bool:
	return arder(desde)


func carried_element() -> RuneData:
	return null


func nivel_altura() -> int:
	return 1


## --- Las dos reacciones ---

func _punto_suelo() -> Vector3:
	return Terreno3D.centro_de(celda, Terreno3D.y_pies(celda))


## VIENTO o TIERRA: se descuelga el panal. Devuelve lo que cayó ([] si ya no colgaba). Con árbol cae a la casilla libre del lado desde el que llegó el
## golpe (`direccion` = hacia dónde iba el hechizo); con `via` "tierra" el árbol tiembla y sale además el enjambre.
func caer_panal(via: String = "viento", direccion: Vector3 = Vector3.ZERO) -> Array:
	if estado != "colgada":
		return []
	var fila: Dictionary = Botin.fila_reactivo("colmena", via)
	if fila.is_empty():
		fila = Botin.fila_reactivo("colmena", "viento")
	soltado = Botin.desde_texto(String(fila.get("botin", "panal:1-2")))
	via_caida = via
	Sfx.play(self, "panal_cae")      # 6/12 revisión SFX H15: un desprendimiento seco al caer (solo con viento; recargar no pasa por aquí)
	var cae: Vector2i = casilla_de_caida(direccion) if _arbol != null else celda
	var suelo: Vector3 = Terreno3D.centro_de(cae, Terreno3D.y_pies(cae))
	_dejar_vacia(true, suelo)
	if nivel != "":
		Flags.i().poner(flag(), "caida")
	if _arbol != null and is_inside_tree():
		preload("res://presentacion/feedback_objeto_3d.gd").sacudir(_arbol, 0.06 if via == "tierra" else 0.03)
	var padre: Node3D = get_parent() as Node3D
	if padre != null:
		Botin.soltar(padre, suelo, soltado)
		if via == "tierra" and padre.is_inside_tree():
			# El enjambre sale de donde colgaba el panal y baja hacia donde cayó.
			var e: Node3D = ENJAMBRE.soltar(padre, suelo)
			if e != null:
				enjambres += 1
	panal_cae.emit()
	return soltado


## Dónde cae el panal: el árbol ocupa su casilla, así que cae a la vecina libre del lado desde el que llegó el golpe; si no, a la primera vecina libre; si no
## hay ninguna, a la suya (la misma regla que `Nido3D.casilla_de_caida`).
func casilla_de_caida(direccion: Vector3 = Vector3.ZERO) -> Vector2i:
	var orden: Array = []
	if absf(direccion.x) > 0.01 or absf(direccion.z) > 0.01:
		orden.append(Vector2i(-signi(roundi(direccion.x)), 0) if absf(direccion.x) >= absf(direccion.z) else Vector2i(0, -signi(roundi(direccion.z))))
	for d in [Vector2i(0, 1), Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, -1)]:
		if not orden.has(d):
			orden.append(d)
	for d in orden:
		var c: Vector2i = celda + d
		if d != Vector2i.ZERO and Terreno3D.en_mapa(c) and not Terreno3D.bloqueada(c) and not Terreno3D.es_agua(c) and not Terreno3D.es_vacio(c):
			return c
	return celda


## FUEGO: arde. Nube de veneno T_NUBE s y nada de panal.
func arder(desde: Vector3 = Vector3.INF) -> bool:
	if estado != "colgada":
		return false
	estado = "ardiendo"
	colgada = false
	soltado = []
	if nivel != "":
		Flags.i().poner(flag(), "quemada")
	_t_nube = T_NUBE
	_poner_nube()
	if _combustion != null:
		_combustion.prender(desde if desde.is_finite() else _combustion.punto_frontal())
	Mundo3D.avisar_reaccion(Mundo3D.R_PRENDIDO, global_position if is_inside_tree() else position, self)
	arde.emit()
	set_process(true)
	return true


func _dejar_vacia(con_efecto: bool, suelo: Vector3 = Vector3.INF) -> void:
	estado = "vacia"
	colgada = false
	if _panal == null: return
	if not con_efecto or not is_inside_tree():
		_panal.visible = false
		return
	# Misma pose final que al recargar; el movimiento solo presenta la caída.
	_caida = create_tween().set_parallel(true)
	if _arbol != null and suelo.is_finite():
		# Con árbol cae de verdad: desde la copa hasta el suelo de la casilla donde aparece el botín.
		var destino: Vector3 = suelo - global_position - Vector3(0.0, _alto, _frente) + Vector3(0.0, 0.1, 0.0)
		destino /= ESCALA_EN_ARBOL
		_caida.tween_property(_panal,"position:y",destino.y,T_CAIDA).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		_caida.tween_property(_panal,"position:x",destino.x,T_CAIDA)
		_caida.tween_property(_panal,"position:z",destino.z,T_CAIDA)
		_caida.tween_property(_panal,"rotation:z",1.1,T_CAIDA)
		_caida.chain().tween_callback(func() -> void:
			var padre: Node3D = get_parent() as Node3D
			if padre != null:
				VfxPuzle3D.polvo(padre, suelo + Vector3(0.0, 0.1, 0.0), 0.7)
				preload("res://presentacion/feedback_objeto_3d.gd").rafaga(padre, suelo + Vector3(0.0, 0.25, 0.0), "astilla", COLOR_CERA, 6))
		_caida.chain().tween_property(_panal,"scale",Vector3.ONE*0.01,0.25)
	else:
		_caida.tween_property(_panal,"position:y",_panal.position.y-0.55,0.35).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		_caida.tween_property(_panal,"rotation:z",0.35,0.35)
	_caida.chain().tween_callback(func() -> void:
		_panal.visible = false
		_panal.position = Vector3.ZERO
		_panal.rotation = Vector3.ZERO
		_panal.scale = Vector3.ONE)


## F4 (29/10): la nube provisional de F1 (una esfera y un radio comprobado aquí) es ahora una `NubeVeneno3D` real: envenena con los números de la tabla, el viento la empuja y la dispersa, y se guarda en la partida.
## Dura `T_NUBE` s (lo que cuenta `_t_nube`) y cubre `RADIO_NUBE` u alrededor de la colmena.
func _poner_nube() -> void:
	# 13/12: con árbol la casilla es suya y nadie puede estar a menos de ~1,5 u del tronco: la nube llega hasta el centro de las casillas vecinas.
	_nube = NubeVeneno3D.crear(self, global_position if is_inside_tree() else position, T_NUBE, (RADIO_NUBE_ARBOL if _arbol != null else RADIO_NUBE) / Terreno3D.casilla)
	_nube.name = "nube_veneno"
	if get_parent() is Node3D and is_inside_tree():
		VfxPuzle3D.vapor(get_parent() as Node3D, global_position + Vector3(0.0, (_alto if _arbol != null else ALTO_COLGADA * 0.5), _frente), 1.4)



func _process(delta: float) -> void:
	if estado != "ardiendo":
		set_process(false)
		return
	_t_nube -= delta
	if _combustion != null:
		_combustion.actualizar(clampf((T_NUBE-_t_nube)/0.9,0.0,1.0))
		if T_NUBE-_t_nube >= 0.9 and _panal.visible:
			_panal.visible = false
			_combustion.consumir()
	if _nube != null and is_instance_valid(_nube):
		envenenadas = _nube.envenenadas
	if _t_nube <= 0.0:
		estado = "quemada"
		if _nube != null and is_instance_valid(_nube):
			_nube.retirar()
		_nube = null
		set_process(false)
