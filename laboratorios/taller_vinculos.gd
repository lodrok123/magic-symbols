extends Node3D

const Historia = preload("res://magia/cronica_taller.gd")
var historia: Historia
const Banco = preload("res://objetos/mecanismos/ensamblaje_magico.gd")
const Geo = preload("res://objetos/mecanismos/geometria_mecanismos.gd")
const ENTRADA := Vector3(-1.6,0,-2)
const SALIDA := Vector3(1.6,0,-2)
const PLACA := Vector3(4,0,-2)
const ESTILOS := {Banco.RIGIDA:"ffc665",Banco.BISAGRA:"ff834a",Banco.VINCULO:"6fe8ed",Banco.INVERSION:"ff6c91",Banco.RESONANCIA:"cc9aff",Banco.EQUILIBRIO:"68f497"}
var banco: Banco
var actor := CharacterBody3D.new()
var cam := Camera3D.new()
var puerta := AnimatableBody3D.new()
var circuito := false
var carga := 0.0
var estable := 0.0
var abierta := false
var victoria := false
var ayuda := false
var rotacion := 0
var nombre := Label.new()
var mision := Label.new()
var lectura := Label.new()
var estado := Label.new()
var guia := Label.new()
var lineas := {}
var aros: Array[MeshInstance3D] = []
var numeros: Array[Label3D] = []
var luz_placa := Geo.material(Color.WHITE)
var luz_red := Geo.material(Color.WHITE)
var seleccionado := Geo.material(Color("ffbe51"))
var marcado := Geo.material(Color("7aedff"))
var puntero := Node3D.new()
var gravedad := float(ProjectSettings.get_setting("physics/3d/default_gravity",9.8))

func _caja(n: Node3D,p: Vector3,tam: Vector3,hex: String) -> void:
	Geo.caja(n,tam,p,Geo.material(Color(hex)))

func _solido(n: PhysicsBody3D,p: Vector3,tam: Vector3) -> void:
	var col := CollisionShape3D.new()
	var forma := BoxShape3D.new()
	forma.size = tam
	col.shape = forma
	n.add_child(col)
	col.position = p

func _ready() -> void:
	var mundo := WorldEnvironment.new()
	var ambiente := Environment.new()
	ambiente.background_mode = Environment.BG_COLOR
	ambiente.background_color = Color("132638")
	ambiente.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	ambiente.ambient_light_color = Color("cce3ff")
	ambiente.ambient_light_energy = 0.74
	mundo.environment = ambiente
	add_child(mundo)
	var luz := DirectionalLight3D.new()
	luz.rotation_degrees = Vector3(-53,-32,0)
	luz.shadow_enabled = true
	luz.light_color = Color("ffe6bf")
	add_child(luz)
	add_child(cam)
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.position = Vector3(0,14,13)
	cam.look_at(Vector3(0,0.65,-0.2))
	cam.current = true
	get_viewport().size_changed.connect(_encuadrar)
	_encuadrar()
	_patios()
	_interfaz()
	reiniciar()

func _encuadrar() -> void:
	var tam := get_viewport().get_visible_rect().size
	cam.size = maxf(11.9,17.2*tam.y/maxf(1,tam.x))

func _patios() -> void:
	var base := StaticBody3D.new()
	add_child(base)
	_solido(base,Vector3(0,-0.25,-0.5),Vector3(14,0.5,10))
	for x in range(-7,7):
		for z in range(-5,5):
			_caja(self,Vector3(x+0.5,-0.085,z),Vector3(0.978,0.16,0.975),"395461" if (x+z)%2==0 else "374f5c")
	for s in [-1,1]:
		_solido(base,Vector3(7.1*s,3,0),Vector3(0.2,6,12))
		_solido(base,Vector3(4*s,2.9,-4.25),Vector3(6,5.8,0.5))
		_caja(self,Vector3(4*s,0.61,-4.25),Vector3(6,1.22,0.5),"496578")
		_caja(self,Vector3(4*s,1.26,-4.25),Vector3(6,0.1,0.66),"d1b283")
		for x in [1.32,4.0,6.65]:
			_caja(self,Vector3(s*x,1.2,-4.24),Vector3(0.58,2.4,0.73),"64808c")
			_caja(self,Vector3(s*x,2.4,-4.24),Vector3(0.76,0.2,0.88),"e7c68e")
			_caja(self,Vector3(s*x,1.65,-3.85),Vector3(0.09,0.94,0.05),"93f6ed")
		_caja(self,Vector3(7.06*s,0.12,-0.5),Vector3(0.14,0.24,10),"c8a576")
	_solido(base,Vector3(0,3,-5.6),Vector3(14,6,0.2))
	_solido(base,Vector3(0,3,4.6),Vector3(14,6,0.2))
	_caja(self,Vector3(0,0.06,4.52),Vector3(14,0.12,0.14),"d3a66e")
	_caja(self,Vector3(0,2.62,-4.25),Vector3(3.35,0.28,0.76),"d1a26d")
	add_child(puerta)
	puerta.sync_to_physics = false
	puerta.position = Vector3(0,0,-4.25)
	_solido(puerta,Vector3(0,1.2,0),Vector3(2,2.4,0.35))
	for k in range(7):
		_caja(puerta,Vector3(-0.9+0.3*k,1.21,0),Vector3(0.17,2.42,0.26),"f1ab51")
	_caja(puerta,Vector3(0,0.21,0),Vector3(2,0.22,0.32),"9d6442")
	for p: Vector3 in [ENTRADA,SALIDA]:
		Geo.caja(self,Vector3(0.82,0.03,1.24),p,luz_red)
		_caja(self,p+Vector3(0,0.02,0),Vector3(0.61,0.025,0.98),"233648")
	Geo.caja(self,Vector3(1.7,0.03,1.7),PLACA,luz_placa)
	_caja(self,PLACA+Vector3.UP*0.02,Vector3(1.48,0.025,1.48),"344555")
	_etiqueta("A   •   FUENTE",ENTRADA+Vector3(0,0.09,-0.98))
	_etiqueta("B   •   RECEPTOR",SALIDA+Vector3(0,0.09,-0.98))
	_etiqueta("60 kg",PLACA+Vector3(0,0.1,-1.03))
	add_child(actor)
	_solido(actor,Vector3(0,0.62,0),Vector3(0.48,1.24,0.48))
	_caja(actor,Vector3(0,0.52,0),Vector3(0.53,0.8,0.52),"be4942")
	_caja(actor,Vector3(0,1.06,0),Vector3(0.45,0.42,0.45),"342e3c")
	_caja(actor,Vector3(0,1.28,0),Vector3(0.69,0.09,0.69),"fbd483")
	_caja(actor,Vector3(0,1.39,0),Vector3(0.43,0.21,0.43),"ac373e")
	add_child(puntero)
	_caja(puntero,Vector3.ZERO,Vector3(0.14,0.14,0.14),"fff08d")
	puntero.rotation.z = PI/4

func _etiqueta(texto: String,p: Vector3) -> Label3D:
	var l := Label3D.new()
	add_child(l)
	l.text = texto
	l.font_size = 27
	l.pixel_size = 0.009
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.no_depth_test = true
	l.position = p
	return l

func reiniciar() -> void:
	for m in lineas.values():
		m.free()
	lineas.clear()
	for l in numeros:
		l.free()
	numeros.clear()
	aros.clear()
	if is_instance_valid(banco):
		banco.free()
	banco = Banco.new()
	add_child(banco)
	banco.agregar("metal",0.004,Vector3(1.98,0.5,0.8),Vector3(-1,0.25,2))
	banco.agregar("metal",0.004,Vector3(1.98,0.5,0.8),Vector3(1,0.25,2))
	banco.agregar("piedra",0.025,Vector3.ONE,Vector3(4,0.5,2))
	banco.agregar("madera",0.04,Vector3(0.98,1,1),Vector3(-5,0.5,2))
	banco.agregar("madera",0.04,Vector3(0.98,1,1),Vector3(-4,0.5,2))
	banco.agregar("madera",0.06,Vector3(2.98,0.36,1.36),Vector3(-4.5,0.18,-1.5))
	banco.agregar("cristal",0.01,Vector3(0.78,0.8,0.78),Vector3(5.5,0.4,0))
	for i in range(banco.cuerpos.size()):
		var tam := banco.formas[i].size
		var m := Geo.caja(banco.cuerpos[i],Vector3(tam.x+0.018,0.055,tam.z+0.018),Vector3(0,tam.y*0.26,0),seleccionado)
		aros.append(m)
		numeros.append(_etiqueta(str(i+1),Vector3.ZERO))
	actor.position = Vector3(0,0.04,3.8)
	actor.velocity = Vector3.ZERO
	puerta.position.y = 0
	estable = 0
	carga = 0
	circuito = false
	victoria = false
	abierta = false
	rotacion = 0
	banco.mensaje = "Marca la pieza 1 con B, elige la 2 con Tab y únelas con J."
	_limites()
	historia = Historia.new()
	historia.registrar(self,0.0)
	_dibujar()

func _limites() -> void:
	banco.foco = actor.position+Vector3.UP
	banco.obstaculos = [AABB(Vector3(-7,-0.1,-5),Vector3(14,6,1)),AABB(actor.position-Vector3(0.26,0,0.26),Vector3(0.52,1.34,0.52))]

func _pisa(i: int,p: Vector3) -> bool:
	var c := banco.cuerpos[i]
	if c.freeze or c.linear_velocity.length()>0.25:
		return false
	var q := c.to_local(p+Vector3.UP*0.06)
	var mitad := banco.formas[i].size*0.5
	return absf(q.x)<=mitad.x and absf(q.z)<=mitad.z and absf(q.y)<=mitad.y

func _mecanismos(dt: float) -> void:
	carga = 0
	circuito = false
	var fuente := -1
	var receptor := -1
	var apoyadas: Array[int] = []
	for i in range(banco.cuerpos.size()):
		if _pisa(i,ENTRADA) and i in banco.red.fuentes and banco.red.piezas[i].electrificada:
			fuente = i
		if _pisa(i,SALIDA) and banco.red.piezas[i].electrificada:
			receptor = i
		if _pisa(i,PLACA):
			apoyadas.append(i)
	var k := 0
	while k<apoyadas.size():
		var base := banco._caja(apoyadas[k],banco.cuerpos[apoyadas[k]].transform)
		for i in range(banco.cuerpos.size()):
			if i in apoyadas or banco.cuerpos[i].freeze or banco.cuerpos[i].linear_velocity.length()>0.25:
				continue
			var encima := banco._caja(i,banco.cuerpos[i].transform)
			if absf(encima.position.y-base.end.y)<0.04 and encima.intersects(base.grow(0.025)) and absf(encima.get_center().x-PLACA.x)<0.85 and absf(encima.get_center().z-PLACA.z)<0.85:
				apoyadas.append(i)
		k += 1
	carga = banco.masa(apoyadas)
	if fuente>=0 and receptor>=0 and fuente!=receptor:
		var red: Array[int] = [fuente]
		var j := 0
		while j<red.size():
			for par in banco.red.enlaces:
				if par.x!=red[j] and par.y!=red[j]:
					continue
				var vecino := par.y if par.x==red[j] else par.x
				if vecino not in red and banco.red.piezas[vecino].conductor():
					red.append(vecino)
			j += 1
		circuito = receptor in red
	estable = minf(1.0,estable+dt) if carga>=60 and circuito else 0.0
	if estable>=1:
		abierta = true
	if abierta:
		puerta.position.y = move_toward(puerta.position.y,2.5,dt*2.7)
		if actor.position.z < -4.65 and absf(actor.position.x)<0.92:
			victoria = true

func _physics_process(dt: float) -> void:
	if historia.activa:
		historia.avanzar(self,dt)
		_dibujar()
		return
	var d := Vector3(Input.get_axis("ui_left","ui_right"),0,Input.get_axis("ui_up","ui_down")).limit_length(1)
	actor.velocity.x = d.x*4
	actor.velocity.z = d.z*4
	actor.velocity.y -= gravedad*dt
	if actor.is_on_floor() and Input.is_key_pressed(KEY_SPACE):
		actor.velocity.y = 5.2
	actor.move_and_slide()
	_limites()
	banco.avanzar(dt)
	_mecanismos(dt)
	historia.registrar(self,dt)
	_dibujar()

func _unhandled_input(ev: InputEvent) -> void:
	if not historia.activa and ev is InputEventMouseButton and ev.pressed and ev.button_index==MOUSE_BUTTON_LEFT:
		var mejor := 60.0
		var indice := -1
		for i in range(banco.cuerpos.size()):
			var d := cam.unproject_position(banco.cuerpos[i].global_position).distance_to(ev.position)
			if d<mejor:
				indice = i
				mejor = d
		if indice>=0:
			banco.seleccionar(indice)
	if ev is InputEventKey and ev.pressed:
		if ev.echo and ev.keycode not in [KEY_W,KEY_A,KEY_S,KEY_D,KEY_Q,KEY_E]:
			return
		tecla(ev.keycode,ev.shift_pressed)

func tecla(k: int,fino: bool = false) -> void:
	if historia.activa:
		match k:
			KEY_BACKSPACE, KEY_ENTER: historia.finalizar(self,true)
			KEY_ESCAPE: historia.finalizar(self,false)
			KEY_P: historia.pausa = not historia.pausa
			KEY_COMMA: historia.paso(self,-1)
			KEY_PERIOD: historia.paso(self,1)
		_dibujar()
		return
	var paso := 0.1 if fino else 0.5
	match k:
		KEY_BACKSPACE: historia.iniciar(self)
		KEY_TAB: banco.seleccionar((banco.elegido+1)%banco.cuerpos.size())
		KEY_F:
			if banco.mano.is_empty():
				banco.agarrar()
			else:
				banco.soltar()
		KEY_W: banco.mover(Vector3.FORWARD*paso)
		KEY_S: banco.mover(Vector3.BACK*paso)
		KEY_A: banco.mover(Vector3.LEFT*paso)
		KEY_D: banco.mover(Vector3.RIGHT*paso)
		KEY_Q: banco.mover(Vector3.UP*paso)
		KEY_E: banco.mover(Vector3.DOWN*paso)
		KEY_G: rotacion = (rotacion+1)%3
		KEY_Z,KEY_C: banco.mover(Vector3.ZERO,[Vector3.UP,Vector3.RIGHT,Vector3.BACK][rotacion],(PI/12 if fino else PI/2)*(1 if k==KEY_C else -1))
		KEY_B: banco.marcar()
		KEY_J: banco.unir(Banco.RIGIDA)
		KEY_K: banco.unir(Banco.BISAGRA)
		KEY_L: banco.unir(Banco.VINCULO)
		KEY_Y: banco.unir(Banco.INVERSION)
		KEY_U: banco.unir(Banco.RESONANCIA)
		KEY_O: banco.unir(Banco.EQUILIBRIO)
		KEY_V: banco.retornar()
		KEY_X: banco.separar()
		KEY_T: banco.anclar()
		KEY_M,KEY_N: banco.iman(k==KEY_N)
		KEY_1,KEY_2,KEY_3,KEY_4: banco.elemento([Banco.AGUA,Banco.HIELO,Banco.FUEGO,Banco.RAYO][k-KEY_1])
		KEY_H: ayuda = not ayuda
		KEY_R: reiniciar()
	_dibujar()

func _interfaz() -> void:
	var capa := CanvasLayer.new()
	add_child(capa)
	var col := VBoxContainer.new()
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	capa.add_child(col)
	col.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	col.offset_left = 18
	col.offset_right = -18
	col.offset_top = 12
	col.offset_bottom = -12
	for l: Label in [nombre,mision,lectura,estado,guia]:
		if l==lectura:
			var espacio := Control.new()
			espacio.mouse_filter = Control.MOUSE_FILTER_IGNORE
			espacio.size_flags_vertical = Control.SIZE_EXPAND_FILL
			col.add_child(espacio)
		col.add_child(l)
		l.add_theme_font_size_override("font_size",22 if l==nombre else 16)
		l.add_theme_color_override("font_outline_color",Color("122435"))
		l.add_theme_constant_override("outline_size",5)
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	nombre.modulate = Color("ffcb73")
	estado.modulate = Color("92f1da")

func _dibujar() -> void:
	var b := banco
	var i := b.elegido
	var grupo := b.grupo(i)
	var p := b.red.piezas[i]
	for k in range(b.cuerpos.size()):
		aros[k].visible = k in grupo or k==b.marca
		aros[k].material_override = marcado if k==b.marca else seleccionado
		var caja := b._caja(k,b.cuerpos[k].transform)
		numeros[k].position = Vector3(caja.get_center().x,caja.end.y+0.26,caja.get_center().z)
		numeros[k].text = str(k+1)+("  ⚡" if b.red.piezas[k].electrificada else "")+("  •" if k in b.anclas else "")
	puntero.position = b.centro(grupo)
	puntero.position.y = maxf(puntero.position.y,b._caja(i,b.cuerpos[i].transform).end.y)+0.085
	for par in lineas.keys():
		if not b.uniones.has(par) or lineas[par].get_meta("tipo")!=b.uniones[par].tipo:
			lineas[par].free()
			lineas.erase(par)
	for par: Vector2i in b.uniones:
		var a := b.cuerpos[par.x].position+Vector3.UP*0.52
		var fin := b.cuerpos[par.y].position+Vector3.UP*0.52
		if not lineas.has(par):
			lineas[par] = Geo.tubo(self,a,fin,0.035,Geo.material(Color(String(ESTILOS[b.uniones[par].tipo]))))
			lineas[par].set_meta("tipo",b.uniones[par].tipo)
		Geo.colocar_tubo(lineas[par],a,fin)
	luz_placa.albedo_color = Color("58f8be") if carga>=60 else Color("ff9c43")
	luz_red.albedo_color = Color("58f8be") if circuito else Color("ebac44")
	nombre.text = "TALLER DE VÍNCULOS    /    %s    ·    %.1f kg de 60    ·    Energía %.0f %%" % ["Circuito activo" if circuito else "Circuito abierto",carga,b.energia]
	mision.text = "Conecta A y B con las barras, activa A con 4 y coloca 60 kg en la placa."
	if abierta:
		mision.text = "Puerta abierta. Cruza con las flechas." if not victoria else "SANTUARIO ABIERTO    ·    R para repetir"
	lectura.text = "Pieza %d   %s   ·   %.1f kg en el conjunto   ·   %.1f °C   ·   Humedad %.0f %%   ·   Eje %s   ·   %.1f energía/s" % [i+1,p.id,b.masa(grupo),p.temperatura,p.humedad*100,["Y","X","Z"][rotacion],b.ultimo_coste]
	if historia.activa:
		estado.text = "REBOBINADO   ·   %s   ·   −%.2f s   ·   %d enlaces   ·   Activación %.2f s" % ["Pausa" if historia.pausa else "×2",historia.origen-historia.cursor,b.uniones.size(),estable]
		guia.text = "P  Pausa / seguir    Coma y punto  Paso atrás / adelante    Intro  Continuar desde aquí    Esc  Cancelar"
		return
	estado.text = "Retroceso  Rebobinar %.1f s    ·    " % (historia.tiempo-float(historia.cuadros[0].t))+b.mensaje
	guia.text = "Tab o clic  Selección    F  Agarrar / soltar    WASD  Mover    Q/E  Altura    G  Eje    Z/C  Girar    H  Ayuda    R  Reinicio"
	if ayuda:
		guia.text = "B marca la primera. Elige otra y usa J unión, K bisagra, U resonancia, L vínculo, Y inversión u O equilibrio.\nX separa   T ancla   V retorna   M/N atrae o repele   1 agua   2 hielo   3 fuego   4 rayo   Flechas caminar   Espacio saltar   H volver."
