extends RefCounted
## Efectos visuales de la Fraga. La partida conserva toda la lógica de vida y guardado.
const Gesto := preload("res://arte/raposa/gesto_raposa.gd")
const VIGILIA := preload("res://arte/raposa/vigilia.glb")
const CONFIRMACION := preload("res://arte/raposa/guardado.glb")
const PAN := preload("res://arte/raposa/pan_bendito.glb")

static func _clip(padre: Node3D, escena: PackedScene, repetir: bool) -> Node3D:
	var fx := escena.instantiate() as Node3D
	padre.add_child(fx)
	var camara := padre.get_viewport().get_camera_3d()
	if camara:
		var direccion := camara.global_basis.z
		if Vector2(direccion.x,direccion.z).length_squared() > 0.0001:
			fx.global_basis = Basis(Vector3.UP,atan2(direccion.x,direccion.z))
	fx.process_mode = Node.PROCESS_MODE_PAUSABLE
	var reproductor: AnimationPlayer
	var lista := fx.find_children("*","AnimationPlayer",true,false)
	if not lista.is_empty():
		reproductor = lista[0] as AnimationPlayer
	if reproductor:
		for clave in reproductor.get_animation_list():
			if clave == "RESET":
				continue
			var anim := reproductor.get_animation(clave)
			anim.loop_mode = Animation.LOOP_LINEAR if repetir else Animation.LOOP_NONE
			if not repetir:
				reproductor.animation_finished.connect(func(_nombre): fx.queue_free(), CONNECT_ONE_SHOT)
			reproductor.play(clave)
			reproductor.advance(0.0)
			return fx
	push_warning("La Raposa no ha encontrado su animación.")
	if not repetir:
		fx.queue_free()
	return fx

static func _luz(n: Node3D, alto: float, energia: float, alcance: float) -> OmniLight3D:
	var luz := OmniLight3D.new()
	n.add_child(luz)
	luz.position.y = alto
	luz.light_color = Color("ffae56")
	luz.light_energy = energia
	luz.omni_range = alcance
	luz.shadow_enabled = false
	return luz

static func vigilia(punto: Node3D) -> Node3D:
	var fx := _clip(punto,VIGILIA,true)
	_luz(fx,0.44,0.66,1.52)
	return fx

static func confirmar(punto: Node3D) -> Node3D:
	var previo := punto.get_node_or_null("ConfirmacionRaposa")
	if previo:
		punto.remove_child(previo)
		previo.queue_free()
	var fx := _clip(punto,CONFIRMACION,false)
	fx.name = "ConfirmacionRaposa"
	var luz := _luz(fx,0.31,0.0,1.85)
	var pulso := fx.create_tween().set_trans(Tween.TRANS_SINE)
	pulso.tween_property(luz,"light_energy",1.65,0.28)
	pulso.tween_property(luz,"light_energy",0.0,0.86)
	return fx

static func renacer(jugadora: Node3D, altura := 1.0) -> Node3D:
	var fx := _clip(jugadora,PAN,false)
	# El efecto sigue los pies, pero no gira con los cambios de dirección del modelo.
	var cam := jugadora.get_viewport().get_camera_3d()
	var giro := 0.0
	if cam:
		var atras := cam.global_basis.z
		if Vector2(atras.x,atras.z).length_squared() > 0.0001:
			giro += atan2(atras.x,atras.z)
	fx.global_basis = Basis(Vector3.UP,giro).scaled(Vector3.ONE * clampf(altura,0.45,3.0))
	# Eleva el aro sobre las losas del camino y sitúa el destello sobre el esternón.
	fx.position.y = 0.105 * clampf(altura,0.45,3.0)
	var vuelo := fx.find_child("Vuelo*",true,false) as Node3D
	if vuelo:
		var guia := _luz(vuelo,1.8,0.0,1.15)
		guia.position.z = 1.65
		guia.light_color = Color("a6eaff")
		var brillo := fx.create_tween()
		brillo.tween_property(guia,"light_energy",0.58,0.22)
		brillo.tween_interval(0.53)
		brillo.tween_property(guia,"light_energy",0.0,0.52)
	var luz := _luz(fx,0.59,0.0,1.48)
	var pulso := fx.create_tween().set_trans(Tween.TRANS_SINE)
	pulso.tween_interval(1.05)
	pulso.tween_property(luz,"light_energy",2.4,0.29)
	pulso.tween_property(luz,"light_energy",0.0,0.38)
	return fx

static func gesto(j: Jugador3D, fx: Node3D, pan: bool) -> void:
	if not is_instance_valid(j.pj) or fx.is_queued_for_deletion():
		return
	var sk := j.pj._esqueleto()
	if not sk:
		return
	var previo := sk.get_node_or_null("GestoRaposa")
	if previo:
		sk.remove_child(previo)
		previo.queue_free()
	var capa := Gesto.new()
	capa.name = "GestoRaposa"
	sk.add_child(capa)
	capa.iniciar(j,fx,pan)
