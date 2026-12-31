extends CanvasLayer
## La animación sigue el reloj de la voz aunque el bosque esté en pausa.
signal salir
const VOCES := {
	"Peaje": preload("res://arte/porton_fraga/peaje.wav"),
	"Saco": preload("res://arte/porton_fraga/saco.wav"),
	"Mano": preload("res://arte/porton_fraga/mano.wav"),
	"Rima": preload("res://arte/porton_fraga/rima.wav"),
	"Puesto": preload("res://arte/porton_fraga/puesto.wav")
}
var turnos: Array
var indice := -1
var toma: Camera3D
var cam_inicial: Transform3D
var lente: float
var cerca: float
var origen: Vector3
var giros := {}
var respuesta: AnimationPlayer
var mid := preload("res://arte/porton_fraga/mid_porton.gd").new()
var saco: Node3D
var esqueleto: Skeleton3D
var palma: int
var plano := ""
var actores := {}
var animadores := {}
var ocultos := []
var voz := AudioStreamPlayer.new()
var pista: AnimationPlayer
var titulo := Label.new()
var texto := Label.new()
var avanzar := Button.new()
var cerrar := Button.new()
var tiempo := 0.0
var activa := false
var latencia := 0.0
## 22/12/2026 · TERCER ESTADO (vuelta del puesto con el grimorio): el texto lo pasa quien juega, no el sonido, y al acabar se sale. Se reutilizan los clips y los
## murmullos que ya hay (Collo solo tiene «Peaje»; Tipi, «Saco», «Mano», «Rima» y «Puesto»); lo que dice Mid va en el texto, que no es un actor.
## Tres líneas como mucho: con más, la caja se salía por abajo y no se leía la última. El cuarto dato es el rótulo cuando no habla solo el actor.
var manual := false
const TURNOS_GRIMORIO := [
	["Collo","Peaje","¿Dónde está nuestro Biosbardo, moura?"],
	["Tipi","Puesto","Mid deja en el suelo el saco vacío, el grimorio y un puño cerrado de azabache, con el pulgar entre los dedos.\nTipi   —   Ese libro es de Leonardo.","Mid y los guardias"],
	["Tipi","Mano","Mid   —   No hay Biosbardos. Hay huesos.\nCollo deja de sonreír.\nTipi   —   Abre, Collo. La Maestre querrá verlo.","Mid y los guardias"]
]

func iniciar(fraga: Node, abierto: bool, rima: String, grimorio := false) -> void:
	layer = 59
	process_mode = Node.PROCESS_MODE_ALWAYS
	turnos = [
		["Collo","Peaje","¿Entrar en Monte Sumicio? Tráenos un Biosbardo."],
		["Tipi","Saco","Es un pájaro azulado del tamaño de una gallina gorda. Toma el saco."],
		["Tipi","Mano","De noche, déjalo junto a la mano roja y recita..."],
		["Tipi","Rima",rima]
	]
	if abierto:
		turnos = [["Tipi","Puesto","¿Qué ha sido ese estruendo en el puesto?"]]
	if grimorio:
		manual = true
		turnos = TURNOS_GRIMORIO.duplicate(true)
	toma = get_viewport().get_camera_3d()
	if toma:
		cam_inicial = toma.transform
		lente = toma.fov
		cerca = toma.near
		toma.near = .035
	add_child(voz)
	voz.bus = &"Interfaz"
	latencia = AudioServer.get_output_latency()
	voz.finished.connect(_sonido_acabado)
	for nombre in ["Tipi","Collo"]:
		var actor := fraga.find_child(nombre,true,false) as Node3D
		actores[nombre] = actor
		animadores[nombre] = actor.find_children("*","AnimationPlayer",true,false)[0]
		_ocultar(actor.get_node("Nombre"))
		giros[nombre] = actor.transform
		actor.rotation.y = PI + (.56 if nombre=="Tipi" else -.28)
	origen = actores.Tipi.global_position.lerp(actores.Collo.global_position,.5)
	if is_instance_valid(fraga.j.pj):
		mid.iniciar(fraga.j,origen)
	esqueleto = actores.Tipi.find_children("*","Skeleton3D",true,false)[0]
	palma = esqueleto.find_bone("mixamorig_RightHand")
	saco = preload("res://arte/porton_fraga/saco.glb").instantiate()
	add_child(saco)
	saco.hide()
	var tela := ShaderMaterial.new()
	tela.shader = preload("res://arte/porton_fraga/guardia.gdshader")
	for m in saco.find_children("*","MeshInstance3D",true,false):
		m.material_override = tela

	_ocultar(fraga.capa)
	_ocultar(fraga.lluvia)
	var magia := get_tree().get_first_node_in_group("spellcaster") as Lanzador3D
	if magia:
		_ocultar(magia.capa_ui)
	for nodo in fraga.mundo.find_children("*","CanvasLayer",true,false):
		if nodo is HudEoW:
			_ocultar(nodo)
	_subtitulos()
	if manual:
		# 22/12/2026: sin «volver»: mostrar el grimorio no se deshace (Escape también lo da por mostrado; lo decide quien escucha `salir`).
		cerrar.hide()
	activa = true
	siguiente()

## El sonido acaba: en las conversaciones de siempre pasa solo al turno siguiente; en la del grimorio se queda leyendo hasta que se pulse.
func _sonido_acabado() -> void:
	if not manual:
		siguiente()
	elif activa and is_instance_valid(pista):
		tiempo = pista.current_animation_length
		_representar(turnos[indice][1])

func _ocultar(nodo: Node) -> void:
	if nodo != null and nodo.visible:
		ocultos.append(nodo)
		nodo.hide()

func _subtitulos() -> void:
	var centro := CenterContainer.new()
	add_child(centro)
	centro.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	centro.anchor_top = .754
	centro.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var caja := PanelContainer.new()
	centro.add_child(caja)
	var fondo := StyleBoxFlat.new()
	fondo.bg_color = Color("102b25f7")
	fondo.border_color = Color("cc9c54")
	fondo.border_width_top = 2
	fondo.set_corner_radius_all(10)
	fondo.set_content_margin_all(11)
	caja.add_theme_stylebox_override("panel",fondo)
	var fila := VBoxContainer.new()
	caja.add_child(fila)
	fila.add_theme_constant_override("separation",7)
	var cabecera := HBoxContainer.new()
	fila.add_child(cabecera)
	cabecera.add_child(titulo)
	titulo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	titulo.add_theme_font_size_override("font_size",23)
	titulo.add_theme_color_override("font_color",Color("ffcf83"))
	cabecera.add_child(avanzar)
	cabecera.add_child(cerrar)
	cerrar.text = "Volver al puesto"
	cerrar.pressed.connect(func(): salir.emit())
	avanzar.pressed.connect(siguiente)
	avanzar.grab_focus()
	fila.add_child(texto)
	texto.custom_minimum_size.x = minf(764,get_viewport().get_visible_rect().size.x-72)
	texto.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	texto.add_theme_font_size_override("font_size",19)
	texto.add_theme_color_override("font_color",Color("fff3dc"))

func _reposo() -> void:
	saco.hide()
	for nombre in animadores:
		var ap: AnimationPlayer = animadores[nombre]
		ap.play("Espera_"+nombre)
		ap.advance(0)
	pista = null
	respuesta = null

func _encuadrar(clip: String, t: float) -> void:
	if not toma: return
	var corte := "grupo"
	match clip:
		"Peaje":
			corte = "grupo"  # La pausa del peaje muestra la risa y el gesto de las gafas.
		"Saco":
			if t >= 3.03: corte = "entrega"
		"Mano":
			if t < 1.26 and not manual: corte = "respuesta"
		"Rima":
			if t >= 3.17 and t < 5.34: corte = "respuesta"
			elif t >= 5.34: corte = "final"
		"Puesto": corte = "final"
	var desde := Vector3(0,1.14,3.26)
	var punto := Vector3(0,.56,.46)
	var fov := 33.5
	match corte:
		"entrega":
			desde = Vector3(-2.40,1.15,2.22)
			punto = Vector3(-.34,.59,.51)
			fov = 34.0
		"respuesta":
			desde = Vector3(0,1.13,-1.42)
			punto = Vector3(0,.704,1.04)
			fov = 26.0
		"final":
			desde = Vector3(.18,1.26,3.43)
			punto = Vector3(-.04,.57,.41)
			fov = 34.0
	if clip=="Rima" and corte=="final":
		desde.z -= .23*smoothstep(5.34,9.87,t)
	toma.global_position = origen + desde
	toma.look_at(origen + punto)
	var aspecto := get_viewport().get_visible_rect().size.aspect()
	toma.fov = rad_to_deg(2*atan(tan(deg_to_rad(fov*.5))*maxf(1,1.68/aspecto)))
	if plano!=corte:
		toma.reset_physics_interpolation()
		plano = corte

# El saque de muñeca del clip Saco se completa antes de que baje el brazo.
const SUELTA := 4.03
const RECEPCION := 4.51
var origen_saco := Vector3.ZERO
var llegada_saco := Vector3.ZERO

func _agarre() -> Vector3:
	var mano := esqueleto.global_transform * esqueleto.get_bone_global_pose(palma)
	return mano * Vector3(0,.055,0)

func _preparar_lanzamiento() -> void:
	if palma < 0 or not is_instance_valid(mid.mid): return
	# Muestrear los dos extremos una vez, también si se salta un fotograma.
	pista.seek(SUELTA,true)
	origen_saco = _agarre()
	mid.actuar("Saco",RECEPCION)
	llegada_saco = mid.palma() + Vector3.UP*.09

func _entregar(t: float) -> void:
	if palma < 0 or not is_instance_valid(mid.mid) or t<3.12 or t>5.28:
		saco.hide()
		return
	saco.show()
	var u := clampf((t-SUELTA)/(RECEPCION-SUELTA),0,1)
	if t<SUELTA:
		saco.global_position = _agarre()
	elif t<RECEPCION:
		var altura := 4.9*(t-SUELTA)*(RECEPCION-t)
		saco.global_position = origen_saco.lerp(llegada_saco,u) + Vector3.UP*altura
	else:
		saco.global_position = mid.palma() + Vector3.UP*.09
	var balanceo := sin(PI*u)
	var frenada := sin(PI*clampf((t-RECEPCION)/.24,0,1))
	saco.rotation = Vector3(.38*balanceo-.13*frenada,-.61+1.3*u,.13*frenada-.41*balanceo)
	saco.scale = Vector3.ONE*.88*maxf(.001,smoothstep(3.12,3.28,t)*(1-smoothstep(5.06,5.28,t)))

func _representar(clip: String) -> void:
	for ap: AnimationPlayer in [pista,respuesta]:
		ap.seek(minf(tiempo,ap.current_animation_length),true)
	mid.actuar(clip,tiempo)
	if clip=="Saco": _entregar(tiempo)
	_encuadrar(clip,tiempo)

func siguiente() -> void:
	if not activa: return
	voz.stop()
	_reposo()
	indice += 1
	if indice == turnos.size():
		if turnos.size() == 1 or manual:
			salir.emit()
			return
		indice = -1
		titulo.text = "El peaje del Biosbardo"
		avanzar.text = "Repetir"
		tiempo = 0.0
		_encuadrar("",0.0)
		return
	var turno: Array = turnos[indice]
	titulo.text = turno[3] if turno.size()>3 else turno[0]
	texto.text = turno[2]
	avanzar.text = "Siguiente" if indice+1 < turnos.size() else ("Cruzar la muralla" if manual else "Terminar")
	pista = animadores[turno[0]]
	pista.play(turno[1])
	pista.pause()
	if turno[1]=="Saco": _preparar_lanzamiento()
	respuesta = animadores["Tipi" if turno[0]=="Collo" else "Collo"]
	var escucha: String = "Escucha_Huesos" if manual and turno[1] == "Mano" else "Escucha_" + turno[1]
	respuesta.play(escucha)
	respuesta.pause()
	voz.stream = VOCES[turno[1]]
	tiempo = 0.0
	_representar(turno[1])
	voz.play()

func _process(_delta: float) -> void:
	if not activa: return
	if is_instance_valid(pista):
		if manual and not voz.playing: return
		tiempo = maxf(tiempo,voz.get_playback_position()+AudioServer.get_time_since_last_mix()-latencia)
		_representar(turnos[indice][1])
	else:
		tiempo += _delta
		mid.actuar("",tiempo)
		for ap: AnimationPlayer in animadores.values():
			if not ap.can_process(): ap.advance(_delta)

func _input(evento: InputEvent) -> void:
	if activa and evento.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		salir.emit()

func terminar() -> void:
	if not activa: return
	activa = false
	voz.stop()
	_reposo()
	mid.restaurar()
	for nombre in actores:
		actores[nombre].transform = giros[nombre]
	if is_instance_valid(toma):
		toma.transform = cam_inicial
		toma.fov = lente
		toma.near = cerca
		toma.reset_physics_interpolation()
	for n in ocultos:
		if is_instance_valid(n): n.show()
	hide()
	queue_free()



