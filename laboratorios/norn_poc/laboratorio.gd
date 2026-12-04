extends Node3D
## Banco aislado: F6 en LabNornPoC.tscn. Los botones y los impactos usan
## RuneData/on_spell_hit; no modifica el libro, el jefe o los estados activos.
const Ciclo = preload("res://laboratorios/norn_poc/ciclo_vapor.gd")
const Baba = preload("res://laboratorios/norn_poc/baba_secable.gd")
const Selector = preload("res://laboratorios/norn_poc/selector_jefe.gd")
const Reactivo = preload("res://laboratorios/norn_poc/reactivo.gd")
const Charco = preload("res://laboratorios/norn_poc/malla_charco.gd")
const SH_AGUA = preload("res://laboratorios/norn_poc/agua_superficie.gdshader")
const SH_GAS = preload("res://laboratorios/norn_poc/gas_volumen.gdshader")
const AZUL := Color("329ec5")
const VERDE := Color("8eae54")
const OCRE := Color("a88044")
const MORADO := Color("8964b9")

var ciclo := Ciclo.new()
var baba := Baba.new()
var selector := Selector.new()
var modo: int = 0
var elemento: String = "fuego"
var reloj: float = 0.0
var pausado: bool = false
var camara: Camera3D
var escenario: Node3D
var titulo: Label
var instrucciones: Label
var diagnostico: Label
var mensaje: Label
var acciones: HFlowContainer
var selector_elemento: OptionButton
var reactivos: Dictionary = {}
var visuales: Dictionary = {}
var materiales_animados: Array[ShaderMaterial] = []
var runas: Dictionary = {}
var receptor: AguaSim3D
var canal: AguaSim3D
var agua_comparacion: AguaSim3D
var nube_actual: Node3D
var tiempo_decision: float = 0.0
var ataque_pendiente: String = ""
var preparacion: float = 0.0
var aviso_pos: Vector3 = Vector3.ZERO
var mojada: bool = false
var vida: int = 5
var impactos: int = 0
var ultimo_ataque: String = "Ninguno"
var ultima_puntuacion: Array[Dictionary] = []
var tiempo_taponado: float = 0.0
var tiempo_canal: float = 0.0


func _ready() -> void:
	for par in [["fuego", "fire"], ["viento", "wind"], ["hielo", "ice"], ["tierra", "earth"]]:
		runas[par[0]] = load("res://nucleo/%s_rune.tres" % par[1])
	_mundo()
	_interfaz()
	cambiar_modo(0)


func _mundo() -> void:
	camara = Camera3D.new()
	camara.projection = Camera3D.PROJECTION_ORTHOGONAL
	camara.size = 14.5
	camara.h_offset = 2.4
	add_child(camara)
	camara.look_at_from_position(Vector3(11, 16, 20), Vector3(0, 0, 0))
	var sol := DirectionalLight3D.new()
	sol.rotation_degrees = Vector3(-55, -30, 0)
	sol.shadow_enabled = true
	add_child(sol)
	var mundo := WorldEnvironment.new()
	var ambiente := Environment.new()
	ambiente.background_mode = Environment.BG_COLOR
	ambiente.background_color = Color("111b29")
	ambiente.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	ambiente.ambient_light_color = Color("bccddd")
	ambiente.ambient_light_energy = 0.65
	mundo.environment = ambiente
	add_child(mundo)


func _panel(padre: Node, rect: Rect2) -> PanelContainer:
	var p := PanelContainer.new()
	p.position = rect.position
	p.size = rect.size
	var estilo := StyleBoxFlat.new()
	estilo.bg_color = Color(0.055, 0.085, 0.13, 0.96)
	estilo.set_corner_radius_all(10)
	estilo.content_margin_left = 18
	estilo.content_margin_right = 18
	estilo.content_margin_top = 12
	estilo.content_margin_bottom = 12
	p.add_theme_stylebox_override("panel", estilo)
	padre.add_child(p)
	return p


func _etiqueta(padre: Node, texto: String, tam: int = 18) -> Label:
	var l := Label.new()
	l.text = texto
	l.add_theme_font_size_override("font_size", tam)
	l.add_theme_color_override("font_color", Color("e3edf2"))
	padre.add_child(l)
	return l


func _boton(padre: Node, texto: String, accion: Callable) -> Button:
	var b := Button.new()
	b.text = texto
	b.custom_minimum_size = Vector2(0, 38)
	b.add_theme_font_size_override("font_size", 16)
	b.pressed.connect(accion)
	padre.add_child(b)
	return b


func _interfaz() -> void:
	var capa := CanvasLayer.new()
	add_child(capa)
	var base := Control.new()
	base.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	base.mouse_filter = Control.MOUSE_FILTER_IGNORE
	capa.add_child(base)
	var cabecera := _panel(base, Rect2(16, 14, 1100, 118))
	cabecera.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	cabecera.offset_left = 16
	cabecera.offset_right = -16
	cabecera.offset_top = 14
	cabecera.offset_bottom = 138
	var columna := VBoxContainer.new()
	cabecera.add_child(columna)
	titulo = _etiqueta(columna, "NORN / BANCO DE IDEAS", 25)
	var navegacion := HBoxContainer.new()
	navegacion.add_theme_constant_override("separation", 8)
	columna.add_child(navegacion)
	for i in range(4):
		_boton(navegacion, ["1 · Vapor", "2 · Baba", "3 · Jefe", "4 · Mallas y shaders"][i], cambiar_modo.bind(i))
	_boton(navegacion, "Reiniciar", reiniciar)
	_boton(navegacion, "Pausa", _pausa)
	selector_elemento = OptionButton.new()
	for nombre in ["Fuego", "Viento", "Hielo", "Tierra"]:
		selector_elemento.add_item(nombre)
	selector_elemento.item_selected.connect(func(i: int): elemento = ["fuego", "viento", "hielo", "tierra"][i])
	navegacion.add_child(selector_elemento)
	var lateral := _panel(base, Rect2(0, 155, 330, 470))
	lateral.set_anchors_and_offsets_preset(Control.PRESET_RIGHT_WIDE)
	lateral.offset_left = -342
	lateral.offset_right = -16
	lateral.offset_top = 155
	lateral.offset_bottom = -205
	var desplazamiento := ScrollContainer.new()
	desplazamiento.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	lateral.add_child(desplazamiento)
	var detalles := VBoxContainer.new()
	detalles.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	desplazamiento.add_child(detalles)
	_etiqueta(detalles, "ESTADO DE LA PRUEBA", 17)
	diagnostico = _etiqueta(detalles, "", 16)
	diagnostico.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	diagnostico.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var pie := _panel(base, Rect2(16, 650, 1100, 174))
	pie.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	pie.offset_left = 16
	pie.offset_right = -16
	pie.offset_top = -190
	pie.offset_bottom = -14
	var pie_columna := VBoxContainer.new()
	pie.add_child(pie_columna)
	instrucciones = _etiqueta(pie_columna, "", 17)
	instrucciones.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	acciones = HFlowContainer.new()
	pie_columna.add_child(acciones)
	mensaje = _etiqueta(pie_columna, "", 17)
	mensaje.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	mensaje.add_theme_color_override("font_color", Color("a9e3bc"))


func _pausa() -> void:
	pausado = not pausado
	mensaje.text = "Tiempo detenido. Puedes comparar el aspecto." if pausado else "Tiempo en marcha."


func reiniciar() -> void:
	cambiar_modo(modo)


func cambiar_modo(nuevo: int) -> void:
	modo = nuevo
	if escenario != null:
		escenario.visible = false
		escenario.queue_free()
	escenario = Node3D.new()
	add_child(escenario)
	for hijo in acciones.get_children():
		hijo.free()
	reactivos.clear()
	visuales.clear()
	materiales_animados.clear()
	nube_actual = null
	ciclo = Ciclo.new()
	baba = Baba.new()
	selector = Selector.new()
	reloj = 0.0
	pausado = false
	vida = 5
	impactos = 0
	mojada = false
	ataque_pendiente = ""
	tiempo_decision = 0.0
	tiempo_taponado = 0.0
	tiempo_canal = 0.0
	ultima_puntuacion.clear()
	ultimo_ataque = "Ninguno"
	mensaje.text = "Prueba aislada. R reinicia; 1–4 cambia de estación."
	_caja(Vector3(0, -0.3, 0), Vector3(21, 0.5, 12), Color("283947"))
	match modo:
		0: _vapor()
		1: _baba()
		2: _jefe()
		3: _comparacion()
	_refrescar()


func _material(color: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = 0.65
	return m


func _caja(pos: Vector3, tam: Vector3, color: Color) -> MeshInstance3D:
	var nodo := MeshInstance3D.new()
	var malla := BoxMesh.new()
	malla.size = tam
	nodo.mesh = malla
	nodo.material_override = _material(color)
	nodo.position = pos
	escenario.add_child(nodo)
	return nodo


func _esfera(pos: Vector3, radio: float, color: Color) -> MeshInstance3D:
	var nodo := MeshInstance3D.new()
	var malla := SphereMesh.new()
	malla.radius = radio
	malla.height = radio * 2.0
	nodo.mesh = malla
	nodo.material_override = _material(color)
	nodo.position = pos
	escenario.add_child(nodo)
	return nodo


func _rotulo(texto: String, pos: Vector3) -> void:
	var l := Label3D.new()
	l.text = texto
	l.position = pos
	l.font_size = 34
	l.pixel_size = 0.006
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.no_depth_test = false
	escenario.add_child(l)


func _reactivo(tipo: String, pos: Vector3, tam: Vector3) -> void:
	var cuerpo := Reactivo.new()
	cuerpo.tipo = tipo
	cuerpo.laboratorio = self
	cuerpo.position = pos
	var colision := CollisionShape3D.new()
	var forma := BoxShape3D.new()
	forma.size = tam
	colision.shape = forma
	cuerpo.add_child(colision)
	escenario.add_child(cuerpo)
	reactivos[tipo] = cuerpo


func _nube(pos: Vector3) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	var malla := BoxMesh.new()
	malla.size = Vector3.ONE
	n.mesh = malla
	n.position = pos
	n.scale = Vector3(2.8, 2.0, 2.4)
	var m := ShaderMaterial.new()
	m.shader = SH_GAS
	n.material_override = m
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	materiales_animados.append(m)
	escenario.add_child(n)
	return n


func _vapor() -> void:
	titulo.text = "01 / Transportar agua como vapor"
	instrucciones.text = "Calienta la poza, sopla por el conducto y enfría la nube del receptor. Objetivo: 6 unidades. El selector de elemento también permite lanzar pulsando sobre los objetos."
	for x in [-4.0, 4.0]:
		_caja(Vector3(x, 0.15, 0), Vector3(2.8, 0.3, 2.8), Color("879b9b"))
		for lado in [-1.0, 1.0]:
			_caja(Vector3(x + lado * 1.3, 0.75, 0), Vector3(0.18, 1.2, 2.8), Color("708786"))
	_caja(Vector3(0, 0.9, 0), Vector3(0.4, 1.8, 5), Color("5a6b75"))
	visuales["compuerta"] = _caja(Vector3(0, 2.4, 0), Vector3(0.4, 1.2, 1.5), OCRE)
	_caja(Vector3(0, 3.1, 0), Vector3(3.0, 0.2, 1.7), Color("778a92"))
	visuales["origen"] = _caja(Vector3(-4, 0.6, 0), Vector3(2.3, 0.4, 2.3), AZUL)
	visuales["destino"] = _caja(Vector3(4, 0.6, 0), Vector3(2.3, 0.4, 2.3), AZUL)
	visuales["nube_origen"] = _nube(Vector3(-3.3, 2.2, 0))
	visuales["nube_destino"] = _nube(Vector3(3.3, 2.2, 0))
	_reactivo("poza", Vector3(-4, 0.8, 0), Vector3(2.5, 1.4, 2.5))
	_reactivo("conducto", Vector3(0, 2.4, 0), Vector3(2.5, 1.8, 2.5))
	_reactivo("receptor", Vector3(4, 1.4, 0), Vector3(2.5, 2.5, 2.5))
	_rotulo("POZA / CALOR", Vector3(-4, 0.3, 2.5))
	_rotulo("CONDUCTO / VIENTO", Vector3(0, 3.7, 0))
	_rotulo("RECEPTOR / FRÍO", Vector3(4, 0.3, 2.5))
	receptor = AguaSim3D.new()
	receptor.configurar(3, 3, 1, 1.0, func(_c: Vector2i) -> float: return 0.0, func(c: Vector2i) -> bool: return c != Vector2i(1, 1))
	_boton(acciones, "Calor en poza", lanzar.bind("poza", "fuego"))
	_boton(acciones, "Viento en conducto", lanzar.bind("conducto", "viento"))
	_boton(acciones, "Frío en receptor", lanzar.bind("receptor", "hielo"))
	_boton(acciones, "Abrir / cerrar conducto", func(): ciclo.conducto_abierto = not ciclo.conducto_abierto; _refrescar())


func _baba() -> void:
	titulo.text = "02 / Endurecer baba para detener un canal"
	instrucciones.text = "El canal usa AguaSim3D. Calienta la baba para crear un tapón sólido. El agua que ya cruzó permanece al otro lado; un golpe de tierra rompe el tapón y reabre el paso."
	canal = AguaSim3D.new()
	canal.configurar(9, 3, 1, 1.0, func(_c: Vector2i) -> float: return 0.0, func(c: Vector2i) -> bool: return c.y != 1 or c.x == 0 or c.x == 8)
	canal.fijar_nivel(Vector2i(1, 1), 0.65)
	for i in range(1, 8):
		var x: float = float(i) - 4.0
		for z in [-0.65, 0.65]:
			_caja(Vector3(x, 0.35, z), Vector3(1.0, 0.7, 0.2), Color("617681"))
		visuales["agua_%d" % i] = _caja(Vector3(x, 0.1, 0), Vector3(0.96, 0.1, 1.0), AZUL)
	visuales["baba"] = _caja(Vector3(0, 0.22, 0), Vector3(0.86, 0.25, 0.98), VERDE)
	_reactivo("baba", Vector3(0, 0.8, 0), Vector3(1.1, 1.6, 1.1))
	# La colisión del tapón se crea desactivada y se enciende al confirmar el secado.
	var col := CollisionShape3D.new()
	var forma := BoxShape3D.new()
	forma.size = Vector3(1, 1.3, 1)
	col.shape = forma
	col.disabled = true
	var solido := StaticBody3D.new()
	solido.position = Vector3(0, 0.65, 0)
	solido.collision_layer = 2
	solido.add_child(col)
	escenario.add_child(solido)
	visuales["colision_tapon"] = col
	_rotulo("ENTRADA", Vector3(-3, 1.4, 0))
	_rotulo("BABA SECABLE", Vector3(0, 2.0, 0))
	_rotulo("SALIDA", Vector3(3, 1.4, 0))
	_boton(acciones, "Calentar baba", lanzar.bind("baba", "fuego"))
	_boton(acciones, "Golpe de tierra", lanzar.bind("baba", "tierra"))
	_boton(acciones, "Probar frío", lanzar.bind("baba", "hielo"))


func _jefe() -> void:
	titulo.text = "03 / Un jefe que valora sus ataques"
	instrucciones.text = "Mueve la figura azul con WASD y esquiva las marcas naranjas. M cambia mojada/seca. El aviso fija tu posición y deja 1,2 s para salir de la zona."
	_caja(Vector3(0, -0.01, 0), Vector3(15, 0.1, 9), Color("354554"))
	visuales["jefe"] = _esfera(Vector3(-3, 1, 0), 0.85, MORADO)
	visuales["jugadora"] = _esfera(Vector3(3, 0.5, 0), 0.42, AZUL)
	visuales["aviso"] = _caja(Vector3(3, 0.08, 0), Vector3(2.0, 0.08, 2.0), Color("e19a48"))
	visuales["aviso"].visible = false
	_rotulo("JEFE", Vector3(-3, 2.3, 0))
	_boton(acciones, "Alternar mojada / seca (M)", _mojar)
	_boton(acciones, "Colocar cerca", func(): visuales["jugadora"].position = Vector3(-1, 0.5, 0))
	_boton(acciones, "Colocar lejos", func(): visuales["jugadora"].position = Vector3(5, 0.5, 0))


func _mojar() -> void:
	mojada = not mojada
	_refrescar()


func _comparacion() -> void:
	titulo.text = "04 / Agua y gas en Godot"
	instrucciones.text = "Izquierda: agua y nube actuales. Derecha: ensayos de superficie redondeada y gas de 16 muestras. Geometrías distintas: esta vista permite juzgar el aspecto, no comparar rendimiento."
	agua_comparacion = AguaSim3D.new()
	agua_comparacion.configurar(4, 4, 2, 1.0, func(_c: Vector2i) -> float: return 0.0, func(c: Vector2i) -> bool: return c.x == 0 or c.x == 3 or c.y == 0 or c.y == 3)
	for c in [Vector2i(1, 1), Vector2i(2, 1), Vector2i(1, 2), Vector2i(2, 2)]:
		agua_comparacion.llenar_casilla(c, 0.38)
	var actual := AguaRender3D.new()
	escenario.add_child(actual)
	actual.enlazar(agua_comparacion)
	actual.position = Vector3(-6, 0, -3)
	var nueva := MeshInstance3D.new()
	nueva.mesh = Charco.crear()
	nueva.position = Vector3(3, 0, -1)
	var m := ShaderMaterial.new()
	m.shader = SH_AGUA
	nueva.material_override = m
	escenario.add_child(nueva)
	materiales_animados.append(m)
	visuales["material_agua"] = m
	_rotulo("ACTUAL / AGUA DE LA REJILLA", Vector3(-4, 0.5, -3.2))
	_rotulo("ENSAYO / CONTORNO REDONDEADO", Vector3(3, 0.5, -3.2))
	nube_actual = NubeVenenoVfx.new()
	escenario.add_child(nube_actual)
	nube_actual.position = Vector3(-4, 1.0, 3)
	nube_actual.montar(1.25)
	var gas := _nube(Vector3(3, 1.0, 3))
	(gas.material_override as ShaderMaterial).set_shader_parameter("color_gas", Color("6faa43"))
	_caja(Vector3(-4, 0.65, 2.7), Vector3(0.22, 1.3, 1.7), OCRE)
	_caja(Vector3(3, 0.65, 2.7), Vector3(0.22, 1.3, 1.7), OCRE)
	_rotulo("ACTUAL / BOCANADAS", Vector3(-4, 0.2, 5.2))
	_rotulo("ENSAYO / VOLUMEN", Vector3(3, 0.2, 5.2))
	_boton(acciones, "Ver normales del ensayo", func(): m.set_shader_parameter("mostrar_normales", not bool(m.get_shader_parameter("mostrar_normales"))))
	_boton(acciones, "Normal corregida sí / no", func(): m.set_shader_parameter("corregir_normal", not bool(m.get_shader_parameter("corregir_normal"))))
	_boton(acciones, "Pausar ensayo", _pausa)
	_boton(acciones, "Abrir comparación completa", func(): get_tree().change_scene_to_file("res://laboratorios/LabAguaVaporCompleto.tscn"))


func lanzar(objetivo: String, sello: String) -> void:
	if reactivos.has(objetivo) and runas.has(sello):
		reactivos[objetivo].on_spell_hit(runas[sello], Vector3.RIGHT)


func golpear(objetivo: String, runa: RuneData) -> void:
	var n: int = 0
	if modo == 0:
		if objetivo == "poza" and runa.tags.has("calor"):
			n = ciclo.evaporar()
			mensaje.text = "Evaporadas %d unidades. El calor no crea material nuevo." % n
		elif objetivo == "conducto" and runa.tags.has("viento"):
			n = ciclo.soplar()
			mensaje.text = "Transportadas %d unidades de vapor." % n if ciclo.conducto_abierto else "La compuerta está cerrada: el vapor permanece en origen."
		elif objetivo == "receptor" and runa.tags.has("frio"):
			n = ciclo.condensar()
			receptor.anadir(Vector3(1.5, 0, 1.5), float(n) * 0.1)
			mensaje.text = "Condensadas %d unidades. El sobrante permanece como vapor." % n
		else:
			mensaje.text = "Ese elemento no cambia este objeto en la prueba."
	elif modo == 1 and objetivo == "baba":
		if runa.tags.has("calor"):
			var cambio: bool = baba.secar()
			mensaje.text = "Costra sólida: el canal queda bloqueado." if cambio else "La baba ya está seca: no se fabrica otra costra."
		elif runa.tags.has("tierra"):
			mensaje.text = "La costra se rompe; el agua vuelve a circular." if baba.romper() else "Todavía no hay costra sólida que romper."
		else:
			mensaje.text = "Solo el calor seca esta receta provisional. El frío no crea un tapón."
		canal.solidificar_casilla(Vector2i(4, 1), baba.bloquea())
		(visuales["colision_tapon"] as CollisionShape3D).set_deferred("disabled", not baba.bloquea())
	_refrescar()


func _unhandled_input(evento: InputEvent) -> void:
	if evento is InputEventKey and evento.pressed and not evento.echo:
		if evento.keycode >= KEY_1 and evento.keycode <= KEY_4:
			cambiar_modo(evento.keycode - KEY_1)
		elif evento.keycode == KEY_R:
			reiniciar()
		elif evento.keycode == KEY_M and modo == 2:
			_mojar()
	if evento is InputEventMouseButton and evento.pressed and evento.button_index == MOUSE_BUTTON_LEFT:
		var desde: Vector3 = camara.project_ray_origin(evento.position)
		var hasta: Vector3 = desde + camara.project_ray_normal(evento.position) * 100.0
		var consulta := PhysicsRayQueryParameters3D.create(desde, hasta, 1)
		var golpe: Dictionary = get_world_3d().direct_space_state.intersect_ray(consulta)
		if not golpe.is_empty() and golpe["collider"].has_method("on_spell_hit"):
			golpe["collider"].on_spell_hit(runas[elemento], (hasta - desde).normalized())


func _process(delta: float) -> void:
	if pausado:
		return
	# El laboratorio no intenta recuperar minutos de simulación al volver de otra app.
	var dt: float = minf(delta, 0.05)
	reloj += dt
	for m in materiales_animados:
		m.set_shader_parameter("reloj", reloj)
	if modo == 1:
		canal.paso(dt)
		tiempo_canal += dt
		tiempo_taponado = tiempo_taponado + dt if baba.bloquea() else 0.0
	elif modo == 2:
		_paso_jefe(dt)
	elif modo == 3 and nube_actual != null:
		nube_actual.avanzar(dt, nube_actual.global_position, reloj, 60.0, 60.0, true, false)
	_refrescar()


func _paso_jefe(dt: float) -> void:
	if vida <= 0:
		return
	var jugadora: MeshInstance3D = visuales["jugadora"]
	var movimiento := Vector3(float(Input.is_physical_key_pressed(KEY_D)) - float(Input.is_physical_key_pressed(KEY_A)), 0, float(Input.is_physical_key_pressed(KEY_S)) - float(Input.is_physical_key_pressed(KEY_W)))
	jugadora.position += movimiento.normalized() * 4.0 * dt
	jugadora.position.x = clampf(jugadora.position.x, -6.5, 6.5)
	jugadora.position.z = clampf(jugadora.position.z, -3.5, 3.5)
	selector.avanzar(dt)
	if not ataque_pendiente.is_empty():
		preparacion -= dt
		if preparacion <= 0.0:
			var p: Vector3 = jugadora.position
			if Vector2(p.x - aviso_pos.x, p.z - aviso_pos.z).length() < 1.4:
				vida -= 1
				impactos += 1
				mensaje.text = "Impacto de %s. Sal de la marca antes de que termine el aviso." % ataque_pendiente
			else:
				mensaje.text = "Esquivado: %s." % ataque_pendiente
			ataque_pendiente = ""
			visuales["aviso"].visible = false
			tiempo_decision = 0.8
		return
	tiempo_decision -= dt
	if tiempo_decision > 0.0:
		return
	var distancia: float = jugadora.position.distance_to(visuales["jefe"].position)
	ultima_puntuacion = selector.evaluar(distancia, mojada)
	ataque_pendiente = selector.elegir(distancia, mojada)
	if ataque_pendiente.is_empty():
		tiempo_decision = 0.15
		return
	selector.registrar(ataque_pendiente)
	ultimo_ataque = ataque_pendiente
	preparacion = 1.2
	aviso_pos = jugadora.position
	visuales["aviso"].position = Vector3(aviso_pos.x, 0.08, aviso_pos.z)
	visuales["aviso"].visible = true


func _refrescar() -> void:
	if modo == 0:
		visuales["origen"].visible = ciclo.agua_origen > 0
		visuales["origen"].scale.y = maxf(0.02, float(ciclo.agua_origen) / 8.0)
		visuales["destino"].visible = ciclo.agua_destino > 0
		visuales["destino"].scale.y = maxf(0.02, receptor.profundidad_casilla(Vector2i(1, 1)) * 2.0)
		for par in [["nube_origen", ciclo.vapor_origen], ["nube_destino", ciclo.vapor_destino]]:
			var nodo: MeshInstance3D = visuales[par[0]]
			nodo.visible = int(par[1]) > 0
			(nodo.material_override as ShaderMaterial).set_shader_parameter("cantidad", float(par[1]) / 3.0)
		visuales["compuerta"].visible = not ciclo.conducto_abierto
		diagnostico.text = "AGUA → VAPOR → AGUA\n\nPoza: %d\nVapor en origen: %d\nVapor en receptor: %d\nAgua recogida: %d / 6\nBalance: %d / 8 unidades\n\nConducto: %s\nAguaSim3D: %.2f u³\n\n%s" % [ciclo.agua_origen, ciclo.vapor_origen, ciclo.vapor_destino, ciclo.agua_destino, ciclo.total(), "abierto" if ciclo.conducto_abierto else "cerrado", receptor.volumen_total(), "OBJETIVO COMPLETADO" if ciclo.resuelto() else "El frío sin vapor no crea agua."]
	elif modo == 1:
		var bloque: bool = baba.bloquea()
		var mancha: MeshInstance3D = visuales["baba"]
		mancha.visible = baba.humeda > 0 or bloque
		mancha.scale.y = 5.0 if bloque else 1.0
		mancha.position.y = 0.65 if bloque else 0.22
		(mancha.material_override as StandardMaterial3D).albedo_color = OCRE if bloque else VERDE
		for i in range(1, 8):
			var agua: MeshInstance3D = visuales["agua_%d" % i]
			var profundidad: float = canal.profundidad_casilla(Vector2i(i, 1))
			agua.visible = profundidad > 0.005
			agua.scale.y = maxf(0.01, profundidad * 10.0)
			agua.position.y = profundidad * 0.5
		var flujo: float = absf(canal.caudal[(1 * 9 + 4) * 4 + 1])
		diagnostico.text = "BABA → COSTRA + VAPOR\n\nHúmeda: %d | Sólido: %d\nVapor: %d | Escombro: %d\nBalance: %d / 4 unidades\n\nTapón: %s\nCaudal tras tapón: %.3f u³/s\nAgua en salida: %.2f u\n\n%s" % [baba.humeda, baba.residuo, baba.vapor, baba.escombro, baba.total(), "sólido" if bloque else "abierto", flujo, canal.profundidad_casilla(Vector2i(7, 1)), "TAPÓN MANTENIDO 3 s" if tiempo_taponado >= 3.0 else "Observa los niveles a cada lado."]
	elif modo == 2:
		var distancia: float = visuales["jugadora"].position.distance_to(visuales["jefe"].position)
		var texto: String = "Distancia: %.1f u\nJugadora: %s\nVida: %d / 5\nÚltimo: %s\nAviso: %.1f s\n\nPUNTOS AHORA\n" % [distancia, "mojada" if mojada else "seca", vida, ultimo_ataque, maxf(0.0, preparacion) if not ataque_pendiente.is_empty() else 0.0]
		for fila in selector.evaluar(distancia, mojada):
			texto += "%s: %.1f | CD %.1f\n" % [fila["nombre"], fila["puntos"], fila["recarga"]]
		texto += "\nCerca: barrido. Lejos: proyectil.\nMojada: descarga.\nRepetir resta puntos.\n" + ("TERMINADO · R reinicia" if vida <= 0 else "La marca no persigue a la jugadora.")
		diagnostico.text = texto
		(visuales["jugadora"].material_override as StandardMaterial3D).albedo_color = Color("62d8eb") if mojada else AZUL
	elif modo == 3:
		diagnostico.text = "AGUA\nActual: AguaRender3D\nEnsayo: parche con faldón\n64 sectores × 12 anillos\nOnda y normal analítica\n\nGAS\nActual: NubeVenenoVfx\nEnsayo: 16 muestras/rayo\nCorte por profundidad\n\nEl charco derecho es estático.\nLa nube derecha es analítica.\nNo hay simulador de gas 3D."


func preparar_captura(indice: int) -> void:
	# La captura usa las mismas entradas que los botones; no inyecta estados resueltos.
	cambiar_modo(indice)
	if indice == 0:
		for i in range(3):
			lanzar("poza", "fuego")
			lanzar("conducto", "viento")
		lanzar("receptor", "hielo")
	elif indice == 1:
		lanzar("baba", "fuego")
		for i in range(100):
			canal.paso(1.0 / 30.0)
	elif indice == 2:
		_mojar()
	_refrescar()
