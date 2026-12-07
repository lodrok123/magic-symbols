class_name CombustionObjeto3D
extends Node3D
## Solo presentación. El dueño conserva sus relojes, colisión, contagio y botín.
## Los puntos se guardan en el espacio del dueño: mover/girar una pieza no deja fuego atrás.
const HUMO = preload("res://presentacion/vfx/toy/humo_toy.gd")
const SH_LLAMA = preload("res://presentacion/llama_superficie.gdshader")
var tela: bool = false
var restos_madera: bool = false
var escala_llamas: float = 1.0
var cantidad_focos: int = 8
var copiar_materiales: bool = false
var solo_fibra: bool = false
var progreso: float = 0.0
var calor: float = 0.0
var humedad: float = 0.0
var ardiendo: bool = false
var origen: Vector3
var radio: float = 1.0
var materiales: Array[ShaderMaterial] = []
var puntos: Array[Vector3] = []
var focos: Array[Node3D] = []
var _inicio: float = 0.0
var _tiempo: float = 0.0
var _humo_reloj: float = 0.0
var _humo: Node3D
var _luz: OmniLight3D
var _caja: AABB
## 7/12 (MS-320): una mata (seto) al consumirse deja un resto breve de ceniza con brasas en el suelo, en vez de no dejar nada.
var restos_ceniza: bool = false
var _consumiendo: bool = false
const T_RESCOLDO: float = 0.6          ## s que tardan en apagarse las brasas del carbón mientras la pieza se deshace
const T_RESTO_CENIZA: float = 2.6      ## s que dura el montoncito de ceniza antes de hundirse en el suelo

func montar(visual: Node3D, es_tela: bool, es_madera: bool = false) -> void:
	tela = es_tela
	restos_madera = es_madera
	Ocluso3D.preparar()
	var vertices: Array[Vector3] = []
	for n in visual.find_children("*","MeshInstance3D",true,false):
		if n is MeshInstance3D: _recoger(n,vertices)
	if visual is MeshInstance3D: _recoger(visual,vertices)
	if vertices.is_empty(): return
	_caja = AABB(vertices[0],Vector3.ZERO)
	for v in vertices: _caja = _caja.expand(v)
	# Distribución determinista sobre geometría real; elegir luego los más próximos al frente.
	for i in 48: puntos.append(vertices[mini(vertices.size()-1,int(float(i)*vertices.size()/48.0))])
	set_process(false)

func _montar_efectos() -> void:
	# Las piezas sanas no reservan quads, humo ni luces. Se crean al primer fuego.
	if _luz != null: return
	for i in cantidad_focos:
		var foco := Node3D.new()
		add_child(foco)
		for giro in [0.0,PI*0.5]:
			var mi := MeshInstance3D.new()
			var quad := QuadMesh.new()
			quad.size = Vector2.ONE
			mi.mesh = quad
			mi.position.y = 0.5
			mi.rotation.y = giro
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			var mat := ShaderMaterial.new()
			mat.shader = SH_LLAMA
			mat.set_shader_parameter("semilla",float(i)*2.37)
			mi.material_override = mat
			foco.add_child(mi)
		foco.visible = false
		focos.append(foco)
	_humo = HUMO.new()
	add_child(_humo)
	_humo.montar(14,{"mundo":false,"claro":Color(0.30,0.29,0.28),"sombra":Color(0.14,0.13,0.13),"viejo":Color(0.28,0.27,0.26),"tam_ini":0.09,"tam_fin":0.30,"vida":1.2,"deriva":Vector3(0.10,0.6,0),"opacidad":0.45})
	_luz = OmniLight3D.new()
	_luz.light_color = Color(1.0,0.33,0.065)
	_luz.omni_range = maxf(1.2,_caja.size.length()*1.8)
	_luz.shadow_enabled = false
	_luz.light_energy = 0.0
	add_child(_luz)
	set_process(true)

func _recoger(mi: MeshInstance3D, vertices: Array[Vector3]) -> void:
	if mi.mesh == null: return
	# La telaraña antigua tenía dos mallas alternativas: ahora se quema solo la sana.
	if tela and mi.name == "ardiendo":
		mi.visible = false
		return
	var tf: Transform3D = global_transform.affine_inverse() * mi.global_transform
	var caras: PackedVector3Array = mi.mesh.get_faces()
	for i in range(0,caras.size(),maxi(1,caras.size()/192)): vertices.append(tf*caras[i])
	var originales: Array[Material] = []
	for s in mi.mesh.get_surface_count(): originales.append(mi.get_active_material(s))
	# material_override tiene prioridad sobre TODAS las superficies. Si se deja,
	# el frente se actualiza pero Godot sigue dibujando el material anterior.
	mi.material_override = null
	for s in mi.mesh.get_surface_count():
		var original: Material = originales[s]
		if original is StandardMaterial3D:
			var copia: StandardMaterial3D = original.duplicate()
			if copia.transparency == BaseMaterial3D.TRANSPARENCY_ALPHA:
				copia.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
				copia.alpha_scissor_threshold = 0.25
			original = Ocluso3D.convertir(copia)
		if not Ocluso3D.es_comun(original):
			mi.set_surface_override_material(s,original)
			continue
		# Reactivo3D ya creó una copia propia. Conservarla permite que su disolución
		# final siga actuando en el mismo material que está dibujando la pieza.
		var mat: ShaderMaterial = original
		# Fuera de Reactivo3D (cuerda/colmena) también pueden llegar materiales
		# comunes compartidos. Cada componente necesita su propia carbonización.
		if copiar_materiales: mat = mat.duplicate()
		mi.set_surface_override_material(s,mat)
		materiales.append(mat)

func prender(desde: Vector3 = Vector3.INF) -> void:
	if puntos.is_empty(): return
	_montar_efectos()
	set_process(true)
	ardiendo = true
	_inicio = progreso
	if progreso <= 0.0:
		origen = to_local(desde) if desde.is_finite() else _caja.get_center() - Vector3(0,_caja.size.y*0.25,0)
		# Un impacto ligeramente fuera de la malla no debe retrasar toda la combustión.
		origen = origen.clamp(_caja.position,_caja.end)
		radio = 0.01
		for p in puntos: radio = maxf(radio,p.distance_to(origen))
	calor = 1.0
	humedad = 0.0
	actualizar(0.0)

func punto_frontal() -> Vector3:
	return to_global(_caja.get_center()+Vector3(0,0,_caja.size.z*0.5))

func carbonizar() -> void:
	progreso = 1.0
	calor = 0.0
	_aplicar()

func estado_carbonizacion() -> Dictionary:
	return {"version":1,"progreso":progreso,"origen":[origen.x,origen.y,origen.z],"radio":radio}

func restaurar_carbonizacion(datos: Dictionary) -> bool:
	var centro: Variant=datos.get("origen",null)
	var version: Variant=datos.get("version",0)
	if not (version is int or version is float) or int(version)!=1: return false
	if not centro is Array or centro.size()!=3: return false
	for valor in centro:
		if not (valor is float or valor is int) or not is_finite(float(valor)): return false
	var p: Variant=datos.get("progreso",null)
	var r: Variant=datos.get("radio",null)
	if not (p is float or p is int) or not (r is float or r is int): return false
	if not is_finite(float(p)) or not is_finite(float(r)) or float(r)<=0.0: return false
	progreso=clampf(float(p),0.0,1.0)
	origen=Vector3(float(centro[0]),float(centro[1]),float(centro[2]))
	radio=float(r)
	_inicio=progreso
	ardiendo=false; calor=0.0; humedad=0.0
	_aplicar()
	return true

func actualizar(fraccion: float) -> void:
	progreso = maxf(progreso,lerpf(_inicio,1.0,clampf(fraccion,0.0,1.0)))
	_aplicar()

func apagar() -> void:
	ardiendo = false
	humedad = 1.0
	calor = 0.0
	_aplicar()
	for f in focos: f.visible = false
	if _humo != null:
		for i in 5: _humo.emitir(origen+Vector3.UP*0.12,Vector3((i-2)*0.06,0.5,0),0.8,1.3)

## 7/12: vuelve a la pieza sana, sin chamuscado (la raíz que rebrota de `Reactivo3D._rebrotar`).
func reiniciar() -> void:
	ardiendo = false
	calor = 0.0
	humedad = 0.0
	progreso = 0.0
	_inicio = 0.0
	_consumiendo = false
	_aplicar()
	for f in focos: f.visible = false

func consumir() -> void:
	ardiendo = false
	# 7/12 (MS-320): mientras se deshace le queda calor: las brasas del carbón siguen latiendo y se apagan en T_RESCOLDO s.
	calor = 1.0 if _luz != null and not materiales.is_empty() and not tela else 0.0
	_consumiendo = calor > 0.0
	progreso = 1.0
	_aplicar()
	for f in focos: f.visible = false
	if restos_madera: _dejar_tablas()
	elif restos_ceniza: _dejar_ceniza()
	if is_instance_valid(_humo):
		# El dueño desaparece al acabar su disolución; el humo tiene su propia cola.
		var cola: Node3D = _humo
		cola.reparent(get_tree().root,true)
		get_tree().create_timer(1.4).timeout.connect(cola.queue_free)
		_humo = null

func _dejar_tablas() -> void:
	var restos := Node3D.new()
	restos.name = "RestosCombustion"
	get_tree().root.add_child(restos)
	restos.global_transform = global_transform
	var ceniza: Node3D = preload("res://presentacion/estados_blender_3d.gd").cargar("ceniza_restos")
	if ceniza != null:
		restos.add_child(ceniza)
		ceniza.position = _caja.get_center()*Vector3(1,0,1)
		ceniza.position.y=0.08
		ceniza.create_tween().tween_property(ceniza,"position:y",0.0,0.45)
		ceniza.scale *= maxf(1.0,_caja.size.x)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.065,0.045,0.032)
	mat.roughness = 1.0
	for i in 6:
		var tabla := MeshInstance3D.new()
		var caja := BoxMesh.new()
		caja.size = Vector3(maxf(0.035,_caja.size.x*(0.10+0.025*(i%3))),0.035,maxf(0.12,_caja.size.y*(0.48+0.08*(i%4))))
		tabla.mesh = caja
		tabla.material_override = mat
		restos.add_child(tabla)
		var angulo: float = float(i)*2.399963
		tabla.position = Vector3(sin(angulo)*0.15,0.2,cos(angulo)*0.15)+_caja.get_center()*Vector3(1,0,1)
		tabla.rotation = Vector3(0.7,angulo,0.25)
		var destino: Vector3 = tabla.position+Vector3(sin(angulo)*0.18,-0.17,cos(angulo)*0.18)
		var tw := tabla.create_tween().set_parallel(true)
		tw.tween_property(tabla,"position",destino,0.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw.tween_property(tabla,"rotation",Vector3(0,angulo+float(i)*0.83,0),0.45)
	var fin := restos.create_tween()
	fin.tween_interval(3.0)
	fin.tween_property(restos,"scale",Vector3.ONE*0.001,0.7)
	fin.tween_callback(restos.queue_free)

## 7/12 (MS-320): resto breve de una mata quemada: montoncito de ceniza parda, unas ramitas carbonizadas caídas y brasas rojas y naranjas
## que laten y se apagan; a los T_RESTO_CENIZA s se hunde en el suelo y se libera. Solo presentación: sin colisión ni botín.
func _dejar_ceniza() -> void:
	if not is_inside_tree(): return
	var restos := Node3D.new()
	restos.name = "RestosCeniza"
	get_tree().root.add_child(restos)
	restos.global_transform = global_transform
	var centro: Vector3 = _caja.get_center()*Vector3(1,0,1)
	var ancho: float = clampf(maxf(_caja.size.x,_caja.size.z),0.4,2.0)
	var ceniza: Node3D = preload("res://presentacion/estados_blender_3d.gd").cargar("ceniza_restos")
	if ceniza != null:
		restos.add_child(ceniza)
		ceniza.position = centro+Vector3.UP*0.05
		var huella: Vector3 = Pieza3D._caja(ceniza,Transform3D.IDENTITY).size
		ceniza.scale = Vector3.ONE*clampf(ancho*0.6/maxf(maxf(huella.x,huella.z),0.01),0.3,3.0)
		ceniza.create_tween().tween_property(ceniza,"position:y",0.0,0.35)
		# La ceniza del glb es gris claro con un punto rosado: aquí, más oscura y parda (ceniza de mata, no piedras).
		for n in ceniza.find_children("*","MeshInstance3D",true,false):
			var mi: MeshInstance3D = n as MeshInstance3D
			if mi.mesh == null: continue
			for s in mi.mesh.get_surface_count():
				var m: Material = mi.get_active_material(s)
				if m is StandardMaterial3D:
					var copia: StandardMaterial3D = m.duplicate()
					copia.albedo_color = copia.albedo_color*Color(0.55,0.5,0.46)
					mi.set_surface_override_material(s,copia)
	var carbon := StandardMaterial3D.new()
	carbon.albedo_color = Color(0.20,0.12,0.075)
	carbon.roughness = 1.0
	for i in 5:
		var rama := MeshInstance3D.new()
		var caja := BoxMesh.new()
		caja.size = Vector3(0.045,0.04,ancho*(0.11+0.04*(i%3)))
		rama.mesh = caja
		rama.material_override = carbon
		rama.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		restos.add_child(rama)
		var angulo: float = float(i)*2.399963
		rama.position = centro+Vector3(sin(angulo)*ancho*0.16,0.16,cos(angulo)*ancho*0.16)
		rama.rotation = Vector3(0.6,angulo,0.2)
		var tw := rama.create_tween().set_parallel(true)
		tw.tween_property(rama,"position",centro+Vector3(sin(angulo)*ancho*0.2,0.03,cos(angulo)*ancho*0.2),0.35).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw.tween_property(rama,"rotation",Vector3(0,angulo+0.5,0),0.35)
	# Brasas: rojo y naranja (nunca amarillo, gusto de Pablo), cada una con su latido y apagándose antes que la ceniza.
	for i in 7:
		var brasa := MeshInstance3D.new()
		var esfera := SphereMesh.new()
		esfera.radius = 0.03+0.01*float(i%3)
		esfera.height = esfera.radius*1.4
		esfera.radial_segments = 8
		esfera.rings = 4
		brasa.mesh = esfera
		brasa.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var mb := StandardMaterial3D.new()
		mb.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		var col: Color = Color(1.0,0.16,0.03) if i%2 == 0 else Color(1.0,0.36,0.06)
		mb.albedo_color = col
		brasa.material_override = mb
		restos.add_child(brasa)
		var angulo: float = float(i)*2.399963+0.7
		var r: float = ancho*(0.06+0.035*float(i))
		brasa.position = centro+Vector3(sin(angulo)*r,0.08,cos(angulo)*r)
		var oscuro: Color = col.darkened(0.55)
		var late := brasa.create_tween()
		late.set_loops(4+i%3)
		late.tween_property(mb,"albedo_color",oscuro,0.28+0.07*float(i%4))
		late.tween_property(mb,"albedo_color",col,0.28+0.07*float(i%4))
		var fin_b := brasa.create_tween()
		fin_b.tween_interval(T_RESTO_CENIZA*(0.55+0.06*float(i%4)))
		fin_b.tween_property(brasa,"scale",Vector3.ONE*0.001,0.5)
	var luz := OmniLight3D.new()
	luz.light_color = Color(1.0,0.30,0.06)
	luz.omni_range = ancho*1.2
	luz.light_energy = 0.45
	luz.shadow_enabled = false
	luz.position = centro+Vector3.UP*0.25
	restos.add_child(luz)
	luz.create_tween().tween_property(luz,"light_energy",0.0,T_RESTO_CENIZA*0.8)
	var fin := restos.create_tween()
	fin.tween_interval(T_RESTO_CENIZA)
	fin.tween_property(restos,"position:y",restos.position.y-0.12,0.8)
	fin.parallel().tween_property(restos,"scale",restos.scale*Vector3(1.0,0.05,1.0),0.8)
	fin.tween_callback(restos.queue_free)

func _aplicar() -> void:
	for mat in materiales:
		mat.set_shader_parameter("combustion_activa",1.0)
		mat.set_shader_parameter("combustion_origen",origen)
		mat.set_shader_parameter("combustion_espacio",global_transform.affine_inverse())
		mat.set_shader_parameter("combustion_radio",radio)
		mat.set_shader_parameter("combustion_progreso",progreso)
		mat.set_shader_parameter("combustion_calor",calor)
		mat.set_shader_parameter("combustion_tela",1.0 if tela else 0.0)
		mat.set_shader_parameter("combustion_fibra",1.0 if solo_fibra else 0.0)
		mat.set_shader_parameter("combustion_humedad",humedad)

func _process(delta: float) -> void:
	_tiempo += delta
	if _luz == null: return
	_luz.light_energy = (0.28 if tela else 0.65)*calor*(0.88+0.12*sin(_tiempo*15.0))
	_luz.position = origen+Vector3.UP*0.20
	if not ardiendo:
		humedad = maxf(0.0,humedad-delta/8.0)
		if _consumiendo:
			calor = maxf(0.0,calor-delta/T_RESCOLDO)
			_consumiendo = calor > 0.0
		_aplicar()
		return
	_aplicar()
	var ordenados: Array[Vector3] = puntos.duplicate()
	var distancia: float = progreso*1.14*radio
	ordenados.sort_custom(func(a: Vector3,b: Vector3) -> bool: return absf(a.distance_to(origen)-distancia)<absf(b.distance_to(origen)-distancia))
	for i in focos.size():
		var p: Vector3 = ordenados[mini(i*2,ordenados.size()-1)]
		var frente: float = p.distance_to(origen)/radio
		var fuerza: float = 1.0-smoothstep(0.06,0.27,absf(frente-progreso*1.14))
		if not tela: fuerza = maxf(fuerza,0.28 if frente < progreso else 0.0)
		var tam: float = (0.18 if tela else 0.42)*escala_llamas*(0.75+0.25*sin(_tiempo*12.0+i))*fuerza
		focos[i].visible = tam>0.02
		focos[i].position = p
		focos[i].scale = Vector3(tam*0.65,tam, tam*0.65)
	_humo_reloj -= delta
	if _humo_reloj <= 0.0:
		_humo_reloj = 0.32 if tela else 0.16
		_humo.emitir(ordenados[0]+Vector3.UP*0.10,Vector3(0.04,0.35,0),1.0,0.65 if tela else 1.0)
