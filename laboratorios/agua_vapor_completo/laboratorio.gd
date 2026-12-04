extends Control
## A/B en World3D separados y con cámaras iguales. F6 en la escena. La
## simulación es compartida en gas/gotas y recibe las mismas órdenes en agua.
const Referencia = preload("res://laboratorios/agua_vapor_completo/agua_referencia.gd")
const Experimental = preload("res://laboratorios/agua_vapor_completo/agua_experimental.gd")
const Vapor = preload("res://laboratorios/agua_vapor_completo/vapor_experimental.gd")
const Arte = preload("res://presentacion/arte_entorno_3d.gd")
const Campo = preload("res://laboratorios/agua_vapor_completo/campo_gas.gd")
const GasVisual = preload("res://laboratorios/agua_vapor_completo/gas_visual.gd")
const Particulas = preload("res://laboratorios/agua_vapor_completo/particulas_liquidas.gd")
const Superficie = preload("res://laboratorios/agua_vapor_completo/superficie_liquida.gd")
const Metaballs = preload("res://laboratorios/agua_vapor_completo/metaballs_referencia.gd")
const LIQUIDO = preload("res://laboratorios/agua_vapor_completo/liquido_volumen.gdshader")
const Paleta = preload("res://presentacion/vfx/toy/agua_paleta.gd")
const MODOS: Array[String] = ["Agua dinámica", "Vapor y contacto", "Nube persistente", "Chorro y gotas", "Conjunto"]

var modo: int = 0
var bancos: Array[Dictionary] = []
var pausado: bool = false
var reloj: float = 0.0
var angulo: float = 0.0
var perspectiva: bool = false
var opcion_agua: int = 2
var opcion_vapor: int = 2
var contacto: bool = true
var muestras: int = 16
var gas: RefCounted
var particulas: RefCounted
var superficie: RefCounted
var ultima_malla: ArrayMesh
var desde_malla: float = 0.0
var desde_vapor: float = 0.0
var desde_gas: float = 0.0
var desde_metrica: float = 0.0
var suelo_agua: bool = false
var punto := Vector3(2.5, 0, 3.5)
var vistas: HBoxContainer
var titulo: Label
var nota: Label
var mensaje: Label
var metricas: Array[Label] = []
var datos_muestras: Array[Dictionary] = []
var ui_agua: OptionButton
var ui_vapor: OptionButton
var ui_muestras: OptionButton
var tipo_agua: Script = Experimental
var tipo_vapor: Script = Vapor
var tipo_campo: Script = Campo
var tipo_gas: Script = GasVisual
var tipo_superficie: Script = Superficie
var shader_liquido: Shader = LIQUIDO


func _ready() -> void:
	_interfaz()
	cambiar_modo(0)


func _boton(padre: Node, texto: String, accion: Callable) -> Button:
	var b := Button.new()
	b.text = texto
	b.add_theme_font_size_override("font_size", 14)
	b.custom_minimum_size.y = 32
	b.pressed.connect(accion)
	padre.add_child(b)
	return b


func _label(padre: Node, texto: String, tam: int = 17) -> Label:
	var l := Label.new()
	l.text = texto
	l.add_theme_font_size_override("font_size", tam)
	padre.add_child(l)
	return l


func _interfaz() -> void:
	var fondo := ColorRect.new()
	fondo.color = Color("111b27")
	fondo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	fondo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(fondo)
	var margen := MarginContainer.new()
	margen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for lado in ["left", "right", "top", "bottom"]: margen.add_theme_constant_override("margin_" + lado, 14)
	add_child(margen)
	var columna := VBoxContainer.new()
	columna.add_theme_constant_override("separation", 8)
	margen.add_child(columna)
	titulo = _label(columna, "Agua y vapor / comparación completa", 25)
	var navegacion := HFlowContainer.new()
	columna.add_child(navegacion)
	for i in range(MODOS.size()): _boton(navegacion, "%d · %s" % [i + 1, MODOS[i]], cambiar_modo.bind(i))
	_boton(navegacion, "Reiniciar", reiniciar)
	_boton(navegacion, "Pausa", func(): pausado = not pausado)
	_boton(navegacion, "Girar 90°", _girar)
	_boton(navegacion, "Ortogonal / perspectiva", _proyeccion)
	if get_script().resource_path=="res://laboratorios/agua_vapor_completo/laboratorio.gd":
		_boton(navegacion,"Base integrada y materiales",func(): get_tree().change_scene_to_file("res://laboratorios/LabElementosIntegrados.tscn"))
	var ajustes := HFlowContainer.new()
	columna.add_child(ajustes)
	_label(ajustes, "Ensayo:", 14)
	ui_agua = OptionButton.new()
	for t in ["Agua actual", "Optimización / misma forma", "Optimización + orilla dinámica"]: ui_agua.add_item(t)
	ui_agua.select(2)
	ui_agua.item_selected.connect(func(i: int): opcion_agua = i; reiniciar())
	ajustes.add_child(ui_agua)
	ui_vapor = OptionButton.new()
	for t in ["Vapor / hoja", "Vapor / procedural", "Vapor / combinación ajustada"]: ui_vapor.add_item(t)
	ui_vapor.select(2)
	ui_vapor.item_selected.connect(func(i: int): opcion_vapor = i; reiniciar())
	ajustes.add_child(ui_vapor)
	var casilla := CheckButton.new()
	casilla.text = "Contacto suave"
	casilla.button_pressed = true
	casilla.toggled.connect(func(v: bool): contacto = v; reiniciar())
	ajustes.add_child(casilla)
	ui_muestras = OptionButton.new()
	for n in [8, 12, 16, 32]: ui_muestras.add_item("Gas / %d muestras" % n)
	ui_muestras.select(2)
	ui_muestras.item_selected.connect(func(i: int): muestras = [8,12,16,32][i]; _ajustar_gas())
	ajustes.add_child(ui_muestras)
	var acciones := HFlowContainer.new()
	columna.add_child(acciones)
	for par in [["Añadir agua", "agua"], ["Evaporar / vapor", "calor"], ["Helar", "hielo"], ["Deshelar", "deshielo"], ["Poner / quitar presa", "presa"], ["Bocanada", "vapor"], ["Fuente sí / no", "fuente"]]:
		_boton(acciones, par[0], accion.bind(par[1]))
	_boton(acciones, "Viento inverso", func(): gas.viento.x = -gas.viento.x)
	_boton(acciones, "Normales", _normales)
	_boton(acciones, "Exportar medidas", exportar)
	nota = _label(columna, "", 15)
	nota.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vistas = HBoxContainer.new()
	vistas.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vistas.add_theme_constant_override("separation", 12)
	columna.add_child(vistas)
	mensaje = _label(columna, "", 14)
	mensaje.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART


func reiniciar() -> void:
	cambiar_modo(modo)


func cambiar_modo(valor: int) -> void:
	modo = valor
	ui_agua.select(opcion_agua)
	ui_vapor.select(opcion_vapor)
	for hijo in vistas.get_children(): hijo.free()
	bancos.clear()
	metricas.clear()
	datos_muestras.clear()
	reloj = 0.0
	pausado = false
	desde_malla = 0.0
	desde_gas = 0.0
	desde_vapor = 1.5
	suelo_agua = false
	gas = tipo_campo.new()
	gas.configurar(Vector3i(18,12,16), 0.35, Vector3(0,0,0.5))
	for y in range(7):
		for z in range(4,12): gas.bloquear(Vector3i(9,y,z), true)
	particulas = Particulas.new()
	superficie = tipo_superficie.new()
	ultima_malla = null
	titulo.text = "Agua y vapor / " + MODOS[modo]
	nota.text = ["Misma simulación en ambos lados. Pulsa sobre el agua para elegir punto; prueba añadir, evaporar, helar y colocar una presa.", "Izquierda: hoja + HumoRegla actuales. Derecha: variante elegida con fundido de contacto opcional. Prueba junto a la pared.", "Misma fuente de vapor junto a una pared. Derecha: densidad 3D con viento, difusión e inventario; izquierda: emisor persistente actual.", "Las mismas posiciones y radios de gotas alimentan ambos dibujos: compositor 2D actual frente a superficie iso 3D.", "Agua, chorro, vapor de evaporación y nube juntos. Los impactos de las gotas añaden el mismo volumen al agua de ambos lados."][modo]
	for i in range(2):
		var columna := VBoxContainer.new()
		columna.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		vistas.add_child(columna)
		_label(columna, "ACTUAL" if i == 0 else "ENSAYO COMPLETO", 19)
		var contenedor := SubViewportContainer.new()
		contenedor.stretch = true
		contenedor.size_flags_vertical = Control.SIZE_EXPAND_FILL
		contenedor.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		contenedor.custom_minimum_size = Vector2(280, 220)
		columna.add_child(contenedor)
		var vp := SubViewport.new()
		vp.world_3d = World3D.new()
		vp.size = Vector2i(640, 480)
		vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		vp.msaa_3d = Viewport.MSAA_2X
		contenedor.add_child(vp)
		RenderingServer.viewport_set_measure_render_time(vp.get_viewport_rid(), true)
		var raiz := Node3D.new()
		vp.add_child(raiz)
		var cam := Camera3D.new()
		raiz.add_child(cam)
		var b: Dictionary = {"viewport": vp, "raiz": raiz, "camara": cam, "indice": i, "sim": null, "agua": null, "gas": null, "vapor": null, "metaballs": null, "chorro": null, "nube": null, "humos": [], "cpu": 0, "muestras": 0, "gpu_total": 0.0, "gpu_n": 0}
		bancos.append(b)
		_escenario(b)
		contenedor.gui_input.connect(_pulsar_vista.bind(i))
		var l := _label(columna, "Preparando medidas…", 14)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size.y = 80
		metricas.append(l)
	_actualizar_camaras()
	_ajustar_gas()
	mensaje.text = "1–5 cambia de prueba · R reinicia · Espacio pausa. Las medidas CPU de script y GPU de viewport son conceptos distintos."


func _material(color: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = 0.8
	return m


func _caja(raiz: Node3D, pos: Vector3, tam: Vector3, color: Color) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	var m := BoxMesh.new()
	m.size = tam
	n.mesh = m
	n.material_override = _material(color)
	n.position = pos
	raiz.add_child(n)
	return n


func _escenario(b: Dictionary) -> void:
	var raiz: Node3D = b.raiz
	var mundo := WorldEnvironment.new()
	var ambiente := Environment.new()
	ambiente.background_mode = Environment.BG_COLOR
	ambiente.background_color = Color("263741")
	ambiente.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	ambiente.ambient_light_color = Color("b9c9d2")
	ambiente.ambient_light_energy = 0.45
	mundo.environment = ambiente
	raiz.add_child(mundo)
	var sol := DirectionalLight3D.new()
	sol.rotation_degrees = Vector3(-55,-35,0)
	sol.shadow_enabled = true
	raiz.add_child(sol)
	_caja(raiz,Vector3(4,-0.17,3.5),Vector3(10,0.3,9),Color("a0a18b"))
	if modo in [0,4]:
		var sim := AguaSim3D.new()
		sim.configurar(9,8,1,1.0,func(_c:Vector2i)->float:return 0.0,func(c:Vector2i)->bool:return c.x==0 or c.y==0 or c.x==8 or c.y==7 or c==Vector2i(5,2) or c==Vector2i(5,4))
		for c in [Vector2i(2,2),Vector2i(3,2),Vector2i(2,3),Vector2i(3,3),Vector2i(2,4),Vector2i(3,4)]: sim.llenar_casilla(c,0.45)
		var agua: Node3D
		if b.indice==0 or opcion_agua==0:
			agua=Referencia.new()
		else:
			agua=tipo_agua.new()
			agua.redondear=opcion_agua==2
		raiz.add_child(agua)
		agua.enlazar(sim)
		agua.set_process(false)
		b.sim=sim
		b.agua=agua
		for c in [Vector2i(5,2),Vector2i(5,4)]: _caja(raiz,Vector3(c.x+0.5,0.65,c.y+0.5),Vector3(1,1.3,1),Color("707975"))
		b.presa=_caja(raiz,Vector3(5.5,0.65,3.5),Vector3(1,1.3,1),Color("b28c56"))
		b.presa.visible=false
		b.marcador=_caja(raiz,Vector3(punto.x,0.04,punto.z),Vector3(0.25,0.08,0.25),Color("cda64a"))
	if modo in [1,2,4]:
		_caja(raiz,Vector3(3.35,1.0,3.25),Vector3(0.23,2,2.8),Color("827668"))
		if b.indice==1:
			var vapor=tipo_vapor.new()
			vapor.variante=opcion_vapor
			vapor.contacto=contacto
			raiz.add_child(vapor)
			vapor.set_process(false) # el reloj A/B llama avanzar_humos una sola vez.
			b.vapor=vapor
		if modo in [2,4]:
			if b.indice==0:
				Arte.vapor_emisor(raiz,Vector3(2.7,0.2,3.1),1.3,true,0.5,false)
			else:
				var nube=tipo_gas.new()
				raiz.add_child(nube)
				nube.enlazar(gas)
				nube.material.set_shader_parameter("color_gas",Arte.VAPOR_TINTE)
				b.gas=nube
	if modo in [3,4]:
		_caja(raiz,Vector3(1.0,3.3,1.8),Vector3(0.45,0.45,0.5),Color("687e84"))
		_caja(raiz,Vector3(2.0,1.0,2.25),Vector3(0.2,2,1.4),Color("8c8070"))
		if b.indice==0:
			var gotas:=Metaballs.new()
			gotas.camara=b.camara
			gotas.color_agua=Paleta.SOMERO
			gotas.color_borde=Paleta.ESPUMA
			raiz.add_child(gotas)
			gotas.set_process(false)
			b.metaballs=gotas
		else:
			var chorro:=MeshInstance3D.new()
			var mat: ShaderMaterial = preload("res://presentacion/elementos/recursos_elementales.gd").liquido(shader_liquido)
			chorro.material_override=mat
			chorro.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			raiz.add_child(chorro)
			b.chorro=chorro


func _actualizar_camaras()->void:
	var centro:=Vector3(4,0.4,3.4)
	if modo in [1,2]:centro=Vector3(3.0,1.1,3.1)
	if modo==3:centro=Vector3(2.0,1.4,1.8)
	var radio:float=11.0 if modo in [0,4] else 7.5
	for b in bancos:
		var cam:Camera3D=b.camara
		cam.projection=Camera3D.PROJECTION_PERSPECTIVE if perspectiva else Camera3D.PROJECTION_ORTHOGONAL
		cam.size=10.4 if modo in [0,4] else 6.5
		cam.fov=45
		cam.look_at_from_position(centro+Vector3(sin(angulo+0.55)*radio,radio*0.95,cos(angulo+0.55)*radio),centro)
		if b.gas!=null:b.gas.material.set_shader_parameter("ortografica",not perspectiva)


func _girar()->void:
	angulo+=PI*0.5
	_actualizar_camaras()


func _proyeccion()->void:
	perspectiva=not perspectiva
	_actualizar_camaras()


func _ajustar_gas()->void:
	for b in bancos:
		if b.gas!=null:b.gas.material.set_shader_parameter("muestras",muestras)


func _normales()->void:
	for b in bancos:
		var vp:SubViewport=b.viewport
		vp.debug_draw=Viewport.DEBUG_DRAW_NORMAL_BUFFER if vp.debug_draw==Viewport.DEBUG_DRAW_DISABLED else Viewport.DEBUG_DRAW_DISABLED


func accion(tipo:String)->void:
	for b in bancos:
		if b.sim!=null:
			match tipo:
				"agua":b.sim.anadir(punto,2.0,0.8)
				"calor":
					var cantidad:float=b.sim.quitar(punto,1.0,0.9)
					if b.indice==1:gas.anadir(punto+Vector3(0,0.3,0),cantidad*20.0)
				"hielo":b.sim.helar(punto,1.0)
				"deshielo":b.sim.derretir(punto,1.2)
				"presa":
					b.presa.visible=not b.presa.visible
					b.sim.solidificar_casilla(Vector2i(5,3),b.presa.visible)
	if tipo in ["calor","vapor"]:_emitir_vapor(punto+Vector3(0,0.25,0) if modo in [0,4] else Vector3(3.55,0.2,3.1))
	if tipo=="fuente":particulas.emitiendo=not particulas.emitiendo
	mensaje.text="Acción: %s · punto %.1f, %.1f. R reinicia; puedes cambiar de cámara para revisar los volúmenes."%[tipo,punto.x,punto.z]


func _emitir_vapor(pos:Vector3)->void:
	for b in bancos:
		if b.indice==0:
			Arte.vapor_emisor(b.raiz,pos,1.0,false,0.4,false)
			var humo: HumoRegla = HumoRegla.enganchar_vapor(b.raiz,pos,1.0)
			if humo!=null:
				humo._mi.material_override=HumoRegla.material_de(HumoRegla.Materia.VAPOR)
				humo.set_process(false)
				b.humos.append(humo)
		elif b.vapor!=null:b.vapor.emitir(pos)


func _pulsar_vista(evento:InputEvent,indice:int)->void:
	if not(evento is InputEventMouseButton) or not evento.pressed or evento.button_index!=MOUSE_BUTTON_LEFT:return
	var cam:Camera3D=bancos[indice].camara
	var inicio:Vector3=cam.project_ray_origin(evento.position)
	var direccion:Vector3=cam.project_ray_normal(evento.position)
	if absf(direccion.y)<0.001:return
	var t:float=-inicio.y/direccion.y
	if t>0.0:
		punto=inicio+direccion*t
		for b in bancos:
			if b.has("marcador"):b.marcador.position=Vector3(punto.x,0.04,punto.z)


func _unhandled_input(evento:InputEvent)->void:
	if evento is InputEventKey and evento.pressed and not evento.echo:
		if evento.keycode>=KEY_1 and evento.keycode<=KEY_5:cambiar_modo(evento.keycode-KEY_1)
		elif evento.keycode==KEY_R:reiniciar()
		elif evento.keycode==KEY_SPACE:pausado=not pausado


func _process(delta:float)->void:
	if bancos.is_empty() or pausado:return
	var dt:float=minf(delta,0.05)
	reloj+=dt
	var coste_gas:int=0
	var coste_superficie:int=0
	if modo in [2,4]:
		var inicio_gas:int=Time.get_ticks_usec()
		desde_gas+=dt
		if desde_gas>=0.1:
			gas.anadir(Vector3(2.7,0.5,3.1),2.5)
			desde_gas=0.0
		gas.paso(dt)
		coste_gas=Time.get_ticks_usec()-inicio_gas
	if modo in [1,4]:
		desde_vapor+=dt
		if desde_vapor>2.0:
			_emitir_vapor(Vector3(3.55,0.1,3.1))
			desde_vapor=0.0
	if modo in [3,4]:
		particulas.paso(dt)
		desde_malla+=dt
		if desde_malla>=0.1:
			ultima_malla=superficie.construir(particulas.posiciones,particulas.radio)
			coste_superficie=superficie.cpu_us
			desde_malla=0.0
	for b in bancos:
		var inicio:int=Time.get_ticks_usec()
		for i in range(b.humos.size()-1,-1,-1):
			if not is_instance_valid(b.humos[i]):b.humos.remove_at(i)
			else:b.humos[i].avanzar(dt)
		if b.vapor!=null:b.vapor.avanzar_humos(dt)
		if b.sim!=null:
			if modo==4:
				for pos in particulas.impactos:b.sim.anadir(pos,0.025,0.35)
			b.sim.paso(dt)
			b.agua._process(dt)
		if b.gas!=null:b.gas.actualizar(dt)
		if b.metaballs!=null:
			b.metaballs.poner(particulas.posiciones,particulas.radio)
			b.metaballs.actualizar_banco()
		if b.chorro!=null and ultima_malla!=null:b.chorro.mesh=ultima_malla if ultima_malla.get_surface_count()>0 else null
		b.cpu+=Time.get_ticks_usec()-inicio
		if b.indice==1:b.cpu+=coste_gas+coste_superficie
		b.muestras+=1
		if reloj>2.0:
			var gpu:float=RenderingServer.viewport_get_measured_render_time_gpu(b.viewport.get_viewport_rid())
			if b.metaballs!=null:gpu+=RenderingServer.viewport_get_measured_render_time_gpu(b.metaballs.viewport_densidad().get_viewport_rid())
			if gpu>0.0:b.gpu_total+=gpu;b.gpu_n+=1
	desde_metrica+=dt
	if desde_metrica>0.5:
		_medir()
		desde_metrica=0.0


func _medir()->void:
	for i in range(bancos.size()):
		var b:Dictionary=bancos[i]
		var texto:String="CPU de actualización: %.2f ms/fotograma"%(float(b.cpu)/maxi(1,b.muestras)/1000.0)
		texto+=" · GPU: %.2f ms"%(b.gpu_total/b.gpu_n) if b.gpu_n>0 else " · GPU: sin muestra válida"
		if b.agua!=null:
			texto+="\nAgua %.3f u³ · subidas %d · %.2f MiB · %d %s"%[b.sim.volumen_total(),b.agua.subidas,b.agua.bytes_subidos/1048576.0,b.agua.reconstrucciones,"regiones" if b.indice==1 and opcion_agua!=0 else "mallas completas"]
		if modo in [3,4]:texto+="\nGotas: %d · superficie: %d triángulos · CPU malla %.2f ms"%[particulas.posiciones.size(),superficie.triangulos,superficie.cpu_us/1000.0]
		if b.gas!=null:texto+="\nGas: %.1f unidades · subidas 3D: %d"%[gas.total(),b.gas.subidas]
		metricas[i].text=texto
	var fila:Dictionary={"t":reloj,"modo":modo,"particulas":particulas.posiciones.size(),"triangulos":superficie.triangulos,"cpu_malla_us":superficie.cpu_us,"truncada":superficie.truncada,"lados":[]}
	for b in bancos:
		fila.lados.append({"indice":b.indice,"cpu_script_us_por_fotograma":float(b.cpu)/maxi(1,b.muestras),"gpu_ms":b.gpu_total/b.gpu_n if b.gpu_n>0 else null,"agua":b.sim.volumen_total() if b.sim!=null else null,"subidas_agua":b.agua.subidas if b.agua!=null else 0,"bytes_agua":b.agua.bytes_subidos if b.agua!=null else 0,"reconstrucciones":b.agua.reconstrucciones if b.agua!=null else 0})
	datos_muestras.append(fila)
	if datos_muestras.size()>240:datos_muestras.pop_front()


func exportar()->void:
	var dir:String="res://output/agua_vapor_completo_2026-12-02"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(dir))
	var f:=FileAccess.open(dir+"/medidas_manuales.json",FileAccess.WRITE)
	if f!=null:
		f.store_string(JSON.stringify({"modo":MODOS[modo],"agua":opcion_agua,"vapor":opcion_vapor,"contacto":contacto,"muestras_gas":muestras,"perspectiva":perspectiva,"datos":datos_muestras},"\t"))
		mensaje.text="Medidas guardadas en output/agua_vapor_completo_2026-12-02/medidas_manuales.json"
