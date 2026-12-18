extends Node3D

const Banco = preload("res://objetos/mecanismos/viaducto.gd")
const Geo = preload("res://objetos/mecanismos/geometria_mecanismos.gd")
const TECLAS := [KEY_1,KEY_2,KEY_3,KEY_4,KEY_5,KEY_6,KEY_7,KEY_8,KEY_9,KEY_A,KEY_D,KEY_T,KEY_P,KEY_R]
const BOTONES := ["1  Apoyo","2  Carga +","3  Fuego pilar","4  Hielo cable","5  Agua tablero","6  Impacto","7  Soltar cable","8  Retirar pilar","9  Apagar","A  Izquierda","D  Derecha","T  Tramo","P  Pausa","R  Reparar"]
const LADOS := ["Izquierdo","Central","Derecho"]
var banco := Banco.new()
var pausa := false
var vigas: Array[Node3D] = []
var columnas: Array[MeshInstance3D] = []
var cuerdas: Array[MeshInstance3D] = []
var tintes: Array[StandardMaterial3D] = []
var cajas: Array[MeshInstance3D] = []
var marca: MeshInstance3D
var datos := Label.new()
var lectura := Label.new()

func _ready() -> void:
	var mundo := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("122836")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("c2d4ef")
	env.ambient_light_energy = 0.8
	mundo.environment = env
	add_child(mundo)
	var luz := DirectionalLight3D.new()
	luz.rotation_degrees = Vector3(-47,-32,0)
	luz.shadow_enabled = true
	add_child(luz)
	var cam := Camera3D.new()
	add_child(cam)
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.position = Vector3(3.2,7,21)
	cam.look_at(Vector3(0,-0.5,0))
	cam.current = true
	var ajustar := func():
		var tam := get_viewport().get_visible_rect().size
		cam.size = maxf(13.5,16*tam.y/maxf(1,tam.x))
	get_viewport().size_changed.connect(ajustar)
	ajustar.call()
	var roca := Geo.material(Color("415969"))
	var hierro := Geo.material(Color("283744"))
	var oro := Geo.material(Color("ffb849"))
	Geo.caja(self,Vector3(19,0.3,7),Vector3(0,-3.65,0),Geo.material(Color("207187")))
	for i in range(13):
		var altura := 1.5+1.9*absf(sin(i*1.9))
		Geo.caja(self,Vector3(1.55,altura,1.3),Vector3(-9+i*1.5,-3.6+altura/2,-3.5),roca)
	for signo in [-1,1]:
		Geo.caja(self,Vector3(3,3.55,3.6),Vector3(signo*6.6,-1.7,0),roca)
		Geo.caja(self,Vector3(3,0.16,3.7),Vector3(signo*6.6,0.08,0),hierro)
	for i in range(3):
		var x := (i-1)*Banco.LARGO
		Geo.caja(self,Vector3(0.24,6.6,0.24),Vector3(x,-0.3,-1.6),hierro)
		Geo.caja(self,Vector3(0.35,0.24,3),Vector3(x,3,-0.25),hierro)
		columnas.append(Geo.caja(self,Vector3(0.48,1,1.6),Vector3(x,-1.8,0),Geo.material(Color.WHITE)))
		cuerdas.append(Geo.caja(self,Vector3(0.066,1,0.066),Vector3(x,1.5,1.05),Geo.material(Color.WHITE)))
	marca = Geo.caja(self,Vector3(0.95,0.16,0.95),Vector3.ZERO,oro)
	for i in range(2):
		var tramo := Node3D.new()
		add_child(tramo)
		vigas.append(tramo)
		tintes.append(Geo.material(Color.WHITE))
		for k in range(12):
			Geo.caja(tramo,Vector3(0.39,0.18,2.4),Vector3((k-5.5)*Banco.LARGO/12,0,0),tintes[i])
		for z in [-0.85,0.85]:
			Geo.caja(tramo,Vector3(4.98,0.15,0.16),Vector3(0,-0.14,z),hierro)
	for i in range(6):
		cajas.append(Geo.caja(self,Vector3(0.72,0.55,0.76),Vector3.ZERO,oro))
	_interfaz()
	_dibujar()

func accion(i: int) -> void:
	var b := banco
	var a := b.apoyo
	match i:
		0: b.apoyo = (a+1)%3
		1: b.carga = (b.carga+1)%7
		2: b.pilares[a].material.aplicar(Banco.FUEGO)
		3: b.cables[a].material.aplicar(Banco.HIELO)
		4: b.tableros[b.tramo].aplicar(Banco.AGUA)
		5: b.pilares[a].impacto(240)
		6: b.cables[a].romper("retirado")
		7: b.pilares[a].romper("retirado")
		8: b.pilares[a].material.aplicar(Banco.AGUA)
		9: b.mover(b.posicion-0.1)
		10: b.mover(b.posicion+0.1)
		11: b.tramo = 1-b.tramo
		12: pausa = not pausa
		13:
			b.reparar()
			pausa = false
	b.repartir()
	_dibujar()

func _unhandled_key_input(ev: InputEvent) -> void:
	if ev is InputEventKey and ev.pressed and not ev.echo:
		var i := TECLAS.find(ev.keycode)
		if i>=0:
			accion(i)

func _physics_process(dt: float) -> void:
	if not pausa:
		banco.avanzar(dt)
		_dibujar()

func _estado(e: Banco.Elemento) -> String:
	if e.roto:
		return "roto · "+e.causa
	return "%.0f / %.0f N  ·  daño %d %%" % [e.tension,e.limite(),roundi(100*e.desgaste)]

func _dibujar() -> void:
	var b := banco
	for i in range(3):
		var p := b.pilares[i]
		var c := b.cables[i]
		columnas[i].visible = not p.roto
		cuerdas[i].visible = not c.roto
		columnas[i].scale.y = 3.3-b.descenso[i]
		columnas[i].position.y = -3.5+columnas[i].scale.y/2
		cuerdas[i].scale.y = 3+b.descenso[i]
		cuerdas[i].position.y = 3-cuerdas[i].scale.y/2
		var m := columnas[i].material_override as StandardMaterial3D
		m.albedo_color = Color("ff5828") if p.material.ardiendo else Color("c88750").darkened(p.quemado*0.8)
		var cordon := cuerdas[i].material_override as StandardMaterial3D
		cordon.albedo_color = Color("68ddff") if c.material.helado else Color("f6ce89")
	marca.position = Vector3((b.apoyo-1)*Banco.LARGO,3.35,0)
	for i in range(2):
		vigas[i].position = b.centro(i)
		vigas[i].rotation.z = b.angulo(i)
		tintes[i].albedo_color = Color("bb8254").lerp(Color("287ba4"),b.tableros[i].humedad)
	for i in range(6):
		cajas[i].visible = i<b.carga
		var local := Vector3((b.posicion-0.5)*Banco.LARGO,0.38+floori(i/2.0)*0.58,0 if b.carga==1 else (i%2-0.5)*0.85)
		cajas[i].position = vigas[b.tramo].transform*local
		cajas[i].rotation.z = b.angulo(b.tramo)
	datos.text = "Apoyo %s   ·   Tramo %d   ·   %d cajas   ·   %.0f kg en el tramo   ·   %.1f°    %s" % [LADOS[b.apoyo],b.tramo+1,b.carga,b.peso(b.tramo)/Banco.G,rad_to_deg(b.angulo(b.tramo)),"PAUSA" if pausa else ""]
	lectura.text = "Pilar   "+_estado(b.pilares[b.apoyo])+"     •     Cable   "+_estado(b.cables[b.apoyo])+"\n"
	lectura.text += "Tramo 1   %s      Tramo 2   %s      ·      R conserva las cajas y repara los apoyos" % ["CAÍDO" if b.caido[0] else "en pie","CAÍDO" if b.caido[1] else "en pie"]

func _interfaz() -> void:
	var capa := CanvasLayer.new()
	add_child(capa)
	var panel := VBoxContainer.new()
	capa.add_child(panel)
	panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	panel.offset_left = 22
	panel.offset_right = -22
	panel.offset_top = 16
	panel.offset_bottom = -16
	var titulo := Label.new()
	titulo.text = "EL VIADUCTO    /    Cargas y resistencia"
	titulo.add_theme_font_size_override("font_size",24)
	titulo.modulate = Color("ffc779")
	panel.add_child(titulo)
	panel.add_child(datos)
	var espacio := Control.new()
	espacio.size_flags_vertical = Control.SIZE_EXPAND_FILL
	panel.add_child(espacio)
	panel.add_child(lectura)
	var fila := HFlowContainer.new()
	panel.add_child(fila)
	for i in range(BOTONES.size()):
		var boton := Button.new()
		boton.text = BOTONES[i]
		boton.focus_mode = Control.FOCUS_NONE
		boton.pressed.connect(accion.bind(i))
		fila.add_child(boton)
