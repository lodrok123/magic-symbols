extends Node3D

const Juego = preload("res://laboratorios/valle/partida.gd")
const Paisaje = preload("res://laboratorios/valle/paisaje.gd")
const ORO := Color("ffd384")
const NIEVE := Color("ebf6f7")
const MENTA := Color("89ffd5")
const TECLAS := [KEY_1,KEY_2,KEY_3,KEY_4,KEY_5,KEY_6,KEY_7]
var partida := Juego.new()
var mundo := Paisaje.new()
var cam := Camera3D.new()
var pistas := true
var capa := CanvasLayer.new()
var objetivo := Label.new()
var reloj := Label.new()
var pista := Label.new()
var accion := Label.new()
var premio := Label.new()
var carteles: Array[Label] = []
var controles := HFlowContainer.new()
var resumen: PanelContainer

func _ready() -> void:
	add_child(mundo)
	add_child(cam)
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.position = Vector3(0,23,17)
	cam.look_at(Vector3(0,0,-0.36))
	cam.current = true
	_interfaz()
	get_viewport().size_changed.connect(_encuadrar)
	_encuadrar()
	pintar(Vector2.ZERO)

func _encuadrar() -> void:
	var tam := get_viewport().get_visible_rect().size
	cam.size = maxf(17.8,26.8*tam.y/maxf(tam.x,1))
	for i in range(carteles.size()):
		var p := cam.unproject_position(Vector3(Juego.X[i],0.1,2.88))
		carteles[i].position = p-Vector2(70,0)
		carteles[i].visible = tam.x>970

func _estilo(color: Color) -> StyleBoxFlat:
	var fondo := StyleBoxFlat.new()
	fondo.bg_color = color
	fondo.set_corner_radius_all(8)
	fondo.content_margin_left = 15
	fondo.content_margin_right = 15
	fondo.content_margin_top = 8
	fondo.content_margin_bottom = 8
	return fondo

func _texto(padre: Node,n: Label,tam: int,color: Color) -> void:
	padre.add_child(n)
	n.add_theme_font_size_override("font_size",tam)
	n.add_theme_color_override("font_color",color)
	n.add_theme_color_override("font_outline_color",Color("17222d"))
	n.add_theme_constant_override("outline_size",4)

func _panel(padre: Node) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel",_estilo(Color("102335ed")))
	padre.add_child(p)
	return p

func _interfaz() -> void:
	add_child(capa)
	for i in range(6):
		var n := Label.new()
		_texto(capa,n,14,NIEVE)
		n.custom_minimum_size.x = 140
		n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		n.text = Juego.NOMBRES[i]
		carteles.append(n)
	var marco := VBoxContainer.new()
	capa.add_child(marco)
	marco.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	marco.offset_left = 18
	marco.offset_right = -18
	marco.offset_top = 12
	marco.offset_bottom = -12
	var fila := HBoxContainer.new()
	marco.add_child(fila)
	var cabecera := VBoxContainer.new()
	_panel(fila).add_child(cabecera)
	var nombre := Label.new()
	_texto(cabecera,nombre,15,ORO)
	nombre.text = "EL VALLE DE LOS ELEMENTOS"
	_texto(cabecera,objetivo,19,NIEVE)
	var espacio := Control.new()
	espacio.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	fila.add_child(espacio)
	_texto(_panel(fila),reloj,16,NIEVE)
	var hueco := Control.new()
	hueco.size_flags_vertical = Control.SIZE_EXPAND_FILL
	marco.add_child(hueco)
	var pie := VBoxContainer.new()
	_panel(marco).add_child(pie)
	_texto(pie,accion,18,ORO)
	_texto(pie,pista,16,NIEVE)
	pie.add_child(controles)
	var nombres := ["1  Agua","2  Tierra","3  Fuego","4  Hielo","5  Viento","6  Rayo","7  Naturaleza","E  Acción","H  Pistas","P  Pausa","R  Reinicio"]
	for i in range(nombres.size()):
		var boton := Button.new()
		boton.text = nombres[i]
		boton.focus_mode = Control.FOCUS_NONE
		boton.pressed.connect(usar.bind(i))
		controles.add_child(boton)
	var centro := CenterContainer.new()
	capa.add_child(centro)
	centro.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	centro.mouse_filter = Control.MOUSE_FILTER_IGNORE
	resumen = _panel(centro)
	_texto(resumen,premio,22,MENTA)
	premio.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

func usar(i: int) -> void:
	match i:
		7: partida.interactuar()
		8: pistas = not pistas
		9:
			if not partida.victoria:
				partida.pausa = not partida.pausa
		10:
			partida = Juego.new()
			mundo.instante = -10
		_:
			if i>=0 and i<Juego.RUNAS.size():
				mundo.destello(partida,i)
				partida.lanzar(i)
	pintar(Vector2.ZERO)

func _unhandled_key_input(ev: InputEvent) -> void:
	if not ev is InputEventKey or not ev.pressed or ev.echo:
		return
	match ev.keycode:
		KEY_E: usar(7)
		KEY_H: usar(8)
		KEY_P: usar(9)
		KEY_R: usar(10)
		_:
			var i := TECLAS.find(ev.keycode)
			if i>=0:
				usar(i)

func _physics_process(dt: float) -> void:
	if partida.pausa or partida.victoria:
		return
	var dir := Vector2.ZERO
	if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP):
		dir.y -= 1
	if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN):
		dir.y += 1
	if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT):
		dir.x -= 1
	if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT):
		dir.x += 1
	partida.avanzar(dt,dir)
	pintar(dir)

func pintar(dir: Vector2) -> void:
	var b := partida
	mundo.pintar(b,dir)
	var i := b.cercano()
	objetivo.text = "Regresa al círculo dorado y pulsa E" if b.cristal else "Recoge el cristal de las ruinas con E"
	reloj.text = "%02d:%02d    ·    Rescates  %d\nWASD o flechas para moverte" % [floori(b.tiempo/60),int(b.tiempo)%60,b.rescates]
	for k in range(carteles.size()):
		carteles[k].modulate = MENTA if b.abierto(k) else (ORO if k==i else NIEVE)
	var objetivo_cerca := b.pos.distance_to(Juego.SALIDA if b.cristal else Juego.ALTAR)<=1.05
	accion.text = "Busca una marca junto al río. El verde indica un paso abierto."
	pista.text = "Cruza por donde prefieras. Puedes regresar por un camino distinto."
	if i>=0:
		accion.text = Juego.NOMBRES[i]+"    ·    "+("Paso abierto" if b.abierto(i) else "Paso cerrado")
		if i==0 and b.abierto(0):
			accion.text += "    %.1f s" % b.suelo.queda(Vector2i(0,1),"helada")
		if i==3 and b.oculto():
			accion.text += "    %.1f s" % maxf(b.suelo.queda(Juego.GUARDIA,"vapor"),b.suelo.queda(Juego.GUARDIA,"ventisca"))
		pista.text = Juego.PISTAS[i] if pistas and not b.abierto(i) else ("Cruza hacia el norte." if b.lado==1 else "Cruza hacia el sur.")
		if not pistas and not b.abierto(i):
			pista.text = "Pulsa H para mostrar una pista."
	if b.duracion>0:
		accion.text = b.aviso
	if b.alerta>0:
		accion.text = "¡Te están viendo!    %d %%" % roundi(b.alerta*100)
	if objetivo_cerca:
		accion.text = "E   ·   Salir del valle" if b.cristal else "E   ·   Tomar el cristal"
	resumen.visible = b.victoria or b.pausa
	if b.victoria:
		objetivo.text = "Cristal a salvo"
		premio.text = "CRISTAL A SALVO\n\nIda   ·   %s\nVuelta   ·   %s\n%.1f s    /    %d rescates\n\nR   ·   Otra expedición" % [b.ruta_entrada,b.ruta_salida,b.tiempo,b.rescates]
	elif b.pausa:
		premio.text = "PAUSA\nP   ·   Continuar"
