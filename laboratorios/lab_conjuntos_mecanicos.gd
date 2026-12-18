extends Node3D
## Banco independiente de montaje. F6: tres conjuntos utilizables sin mapa.
## La botonera llama a las mismas acciones públicas que usarían las reglas.

const Conjunto = preload("res://objetos/mecanismos/conjunto_mecanico_3d.gd")
const Geo = preload("res://objetos/mecanismos/geometria_mecanismos.gd")
var conjuntos: Array = []
var estados: Array = []
var _camara: Camera3D


func _ready() -> void:
	var entorno := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.055, 0.075, 0.09)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.8, 0.86, 0.92)
	e.ambient_light_energy = 0.3
	e.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	entorno.environment = e
	add_child(entorno)
	var sol := DirectionalLight3D.new()
	sol.rotation_degrees = Vector3(-50, -25, 0)
	sol.light_energy = 0.85
	sol.shadow_enabled = true
	add_child(sol)
	_camara = Camera3D.new()
	_camara.projection = Camera3D.PROJECTION_ORTHOGONAL
	_camara.size = 33
	_camara.position = Vector3(7, 14, 24)
	add_child(_camara)
	_camara.look_at(Vector3(-0.3, 1.8, 0))
	_camara.current = true
	var suelo := Geo.material(Color(0.2, 0.235, 0.25))
	Geo.caja(self, Vector3(33, 0.2, 9), Vector3(-0.5, -0.13, 0), suelo)
	for i in range(3):
		var c := Conjunto.new()
		c.name = ["ContrapesoReja", "DepositoCuboReja", "Balanza"][i]
		c.tipo = ["contrapeso", "agua", "balanza"][i]
		c.position.x = [-9.5, 0.0, 9.5][i]
		add_child(c)
		conjuntos.append(c)
		Geo.caja(self, Vector3(9.2, 0.08, 5), Vector3(c.position.x - 0.5, -0.005, 0), Geo.material(Color(0.28, 0.3, 0.3)))
	_montar_ui()


func _montar_ui() -> void:
	var lienzo := CanvasLayer.new()
	add_child(lienzo)
	var margen := MarginContainer.new()
	margen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margen.add_theme_constant_override("margin_left", 24)
	margen.add_theme_constant_override("margin_right", 24)
	margen.add_theme_constant_override("margin_top", 18)
	margen.add_theme_constant_override("margin_bottom", 18)
	margen.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lienzo.add_child(margen)
	var columna := VBoxContainer.new()
	columna.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margen.add_child(columna)
	var titulo := Label.new()
	titulo.text = "CONJUNTOS MECÁNICOS · peso, cuerda y agua"
	titulo.add_theme_font_size_override("font_size", 26)
	columna.add_child(titulo)
	var ayuda := Label.new()
	ayuda.text = "1–3 acercar · 0 vista general · R reiniciar todo · Modelos de ruinas y canal con caudal real"
	columna.add_child(ayuda)
	var espacio := Control.new()
	espacio.size_flags_vertical = Control.SIZE_EXPAND_FILL
	espacio.mouse_filter = Control.MOUSE_FILTER_IGNORE
	columna.add_child(espacio)
	var fila := HBoxContainer.new()
	fila.add_theme_constant_override("separation", 14)
	columna.add_child(fila)
	for i in range(3):
		var panel := PanelContainer.new()
		panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		fila.add_child(panel)
		var v := VBoxContainer.new()
		panel.add_child(v)
		var nombre := Label.new()
		nombre.text = ["1 · Contrapeso y reja", "2 · Depósito, válvula y cubo", "3 · Dos platillos"][i]
		nombre.add_theme_font_size_override("font_size", 20)
		v.add_child(nombre)
		var estado := Label.new()
		estado.custom_minimum_size = Vector2(0, 50)
		v.add_child(estado)
		estados.append(estado)
		var c: Conjunto = conjuntos[i]
		if i == 0:
			_boton(v, "Soltar retención", func(): c.soltar())
		elif i == 1:
			_boton(v, "Abrir / cerrar válvula", func(): c.poner_valvula(not c.circuito.valvula))
			_boton(v, "Abrir / cerrar desagüe", func(): c.poner_desague(not c.circuito.desague))
		else:
			_boton(v, "Carga izquierda: 0 → 3", func(): c.cargar_izquierda((c.carga_izquierda + 1) % 4))
			_boton(v, "Carga derecha: 0 → 3", func(): c.cargar_derecha((c.carga_derecha + 1) % 4))
			_boton(v, "Frenar / soltar balanza", func(): c.sistema.retenido = not c.sistema.retenido)
			for lado in range(2):
				var linea := HBoxContainer.new()
				v.add_child(linea)
				_boton(linea, "Material " + ("izq." if lado == 0 else "der."), c.cambiar_carga.bind(lado))
				_boton(linea, "Mojar", c.humedecer_carga.bind(lado, true))
				_boton(linea, "Secar", c.humedecer_carga.bind(lado, false))
		_boton(v, "Reiniciar conjunto", func(): c.reiniciar())


func _boton(padre: Node, texto: String, accion: Callable) -> void:
	var b := Button.new()
	b.text = texto
	b.pressed.connect(accion)
	padre.add_child(b)


func _process(_delta: float) -> void:
	if estados.size() < 3:
		return
	var a: Node3D = conjuntos[0]
	var b: Node3D = conjuntos[1]
	var c: Node3D = conjuntos[2]
	estados[0].text = "Retención: %s · paso %s\nRecorrido: %.2f m" % ["sujeta" if a.sistema.retenido else "liberada", "abierto" if a.abierto else "cerrado", a.sistema.posicion]
	estados[1].text = "Depósito %.0f %% · cubo %.0f %% · paso %s\nVálvula %s · desagüe %s" % [b.circuito.deposito / b.circuito.volumen_inicial * 100, b.circuito.receptor / b.circuito.capacidad_receptor * 100, "abierto" if b.abierto else "cerrado", "abierta" if b.circuito.valvula else "cerrada", "abierto" if b.circuito.desague else "cerrado"]
	var filas := PackedStringArray()
	for lado in range(2):
		var cantidad: int = c.carga_izquierda if lado == 0 else c.carga_derecha
		filas.append("%s  %d × %s · %d %% · %.3f u" % ["I" if lado == 0 else "D", cantidad, c.lotes[lado].id, roundi(c.lotes[lado].humedad * 100), c.masa_carga(lado)])
	filas.append("%s · Desnivel %.2f m" % ["Frenada" if c.sistema.retenido else ("Equilibrio" if c.alineada else "Sin equilibrar"), 2.0 * c.sistema.posicion - c.sistema.recorrido])
	estados[2].text = "\n".join(filas)


func _unhandled_key_input(event: InputEvent) -> void:
	if not event is InputEventKey or not event.pressed or event.echo:
		return
	if event.keycode == KEY_R:
		for c in conjuntos:
			c.reiniciar()
	elif event.keycode >= KEY_1 and event.keycode <= KEY_3:
		enfocar(int(event.keycode - KEY_1))
	elif event.keycode == KEY_0:
		enfocar(-1)


func enfocar(indice: int) -> void:
	for i in range(conjuntos.size()):
		conjuntos[i].visible = indice < 0 or i == indice
	var centro := Vector3(-0.3, 2.0, 0)
	_camara.size = 33.0
	if indice >= 0 and indice < conjuntos.size():
		centro = conjuntos[indice].position + Vector3(-0.8, 2.3, 0)
		_camara.size = 9.8
	_camara.position = centro + Vector3(5, 10, 22)
	_camara.look_at(centro)
