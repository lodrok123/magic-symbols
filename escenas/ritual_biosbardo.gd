extends RefCounted
const Arte = preload("res://escenas/fraga_arte.gd")

static func _saco(mano: Node3D) -> Node3D:
	var saco := Node3D.new()
	mano.add_child(saco)
	saco.position = Vector3(-1.16,.04,1.08)
	Arte.parte(saco,"bola",Vector3(0,.29,0),Vector3(.84,1.24,.75),"ae8150")
	Arte.parte(saco,"bola",Vector3(0,.56,0),Vector3(.7,.47,.66),"d8af70")
	Arte.parte(saco,"bola",Vector3(0,.67,0),Vector3(.57,.07,.53),"251811")
	Arte.parte(saco,"bola",Vector3(0,.45,0),Vector3(.77,.15,.74),"704324")
	return saco

static func _romper(mano: Node3D, animar: bool) -> Tween:
	for pieza in mano.get_children():
		if pieza is MeshInstance3D: pieza.hide()
	var vuelo: Tween
	if animar:
		vuelo = mano.create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS).set_parallel()
	for i in 10:
		var col := i % 5
		var lado := -1 if col < 2 or i == 2 else 1
		var largo := 1.36 + .23 * (col % 3)
		var alto := i >= 5
		var tabla := Arte.parte(mano,"caja",Vector3((col-2)*.57,3.7-largo*.5 if alto else largo*.5,.21),Vector3(.53,largo,.18),"966642" if alto else "785037")
		var pos := Vector3(lado*(1.47+.22*(i%3)),.14+.065*(i%4),.28+.47*(i%5))
		var giro := Vector3(1.48,lado*(.45+.22*(i%4)),.04)
		if animar:
			var t := .38+.055*i
			vuelo.tween_property(tabla,"position",pos,t).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
			vuelo.tween_property(tabla,"rotation",giro,t)
		else:
			tabla.position = pos
			tabla.rotation = giro
	return vuelo

static func restos(mano: Node3D) -> void:
	_saco(mano)
	_romper(mano,false)

static func _fundir(velo: ColorRect, alfa: float) -> void:
	var t := velo.create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	t.tween_property(velo,"modulate:a",alfa,.42)
	await t.finished

static func representar(mano: Node3D,mundo: Node3D,pista: Label,rima: String) -> void:
	var arbol := mano.get_tree()
	var anterior := mano.get_viewport().get_camera_3d()
	var velo := ColorRect.new()
	velo.color = Color.BLACK
	velo.modulate.a = 0
	pista.get_parent().add_child(velo)
	velo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	await _fundir(velo,1)
	if not CicloDia3D.es_noche():
		CicloDia3D.HORA = 22.0
		var ciclo := mundo.get_node_or_null("CicloDia3D")
		if ciclo: ciclo.call("aplicar")
	var cam := Camera3D.new()
	mano.add_child(cam)
	cam.position = Vector3(2.2,3.3,5.7)
	cam.look_at(mano.global_position + Vector3.UP*1.48)
	cam.make_current()
	var luz := OmniLight3D.new()
	mano.add_child(luz)
	luz.position = Vector3(-1,2.7,2.4)
	luz.light_color = Color("bedcff")
	luz.omni_range = 6
	luz.light_energy = 2.4
	await _fundir(velo,0)
	var saco := _saco(mano)
	var caer := mano.create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	caer.tween_property(saco,"position:y",.04,.46).from(.98).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	await caer.finished
	for verso in rima.split(". ",false):
		pista.text = verso.trim_suffix(".") + "."
		await arbol.create_timer(maxf(2.6,verso.length()*.078),true).timeout
	pista.text = ""
	await arbol.create_timer(.74,true).timeout
	Sfx.play(mano,"tronco_cruje")
	await arbol.create_timer(.81,true).timeout
	Sfx.play(mano,"escudo_roto")
	await _romper(mano,true).finished
	pista.text = "Mid   —   ¿Ese ruido lo ha hecho un pajarito?"
	await arbol.create_timer(2.6,true).timeout
	await _fundir(velo,1)
	pista.text = ""
	if is_instance_valid(anterior): anterior.make_current()
	cam.queue_free()
	luz.queue_free()
	await _fundir(velo,0)
	velo.queue_free()
