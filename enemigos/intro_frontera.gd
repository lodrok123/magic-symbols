extends Node3D
## La secuencia de Terrafina usa el reloj del director de combate.
## La cámara de juego sigue calculando su encuadre durante los seis planos.
const Trazos := preload("res://enemigos/trazos_xiganton.gd")
const IMPACTO := 6.42
const FIN := 10.0
var _c: Combate3D
var _cam := Camera3D.new()
var _juego: Camera3D
var _puerta: Node3D
var _frente: Vector3
var _lado: Vector3
var _t := 0.0
var _salto := 0.0
var _limpio := false
var _ocultos: Array[CanvasLayer] = []
var _sellos: Array[MeshInstance3D] = []
var _hitos: Array[MeshInstance3D] = []
var _fondo: MeshInstance3D
var _brillo: OmniLight3D
var _vinculos: Array[MeshInstance3D] = []
var _foco := OmniLight3D.new()
var _onda := MeshInstance3D.new()
var _capa := CanvasLayer.new()
var _orden := Label.new()
var _bandas: Array[ColorRect] = []
var _titulo := Control.new()
var _omitir := Label.new()
var plano := 1


func preparar(c: Combate3D, puerta: Node3D) -> void:
	_c = c
	_puerta = puerta
	_juego = c.get_viewport().get_camera_3d()
	_frente = ((_c.jugador.global_position-c.global_position)*Vector3(1,0,1)).normalized()
	if _frente.is_zero_approx():
		_frente = Vector3.BACK
	_lado = Vector3.UP.cross(_frente)
	c.mirada = _frente
	c.pj.mirar(_frente,1.0)
	c.monitorable = false
	add_child(_cam)
	_cam.near = 0.08
	_cam.cull_mask = _juego.cull_mask
	_cam.environment = _juego.environment
	_cam.make_current()
	_interfaz()
	_esconder_hud()
	_luz()
	_c.jugador.mirar_hacia(Vector3.LEFT)
	_camara()


func _esconder_hud() -> void:
	for ruta in ["Jugador3D/HudEoW","Lanzador3D/InterfazLanzador","Jugador3D/DirectorSensacion/FlechasAviso","/root/RotuloZona"]:
		var capa := _c.mundo.get_node_or_null(ruta) as CanvasLayer
		if capa != null and capa.visible:
			if not _ocultos.has(capa):
				_ocultos.append(capa)
			capa.hide()


func _luz() -> void:
	add_child(_foco)
	_foco.light_color = Color(0.52,1,0.44)
	_foco.omni_range = 4.2
	_foco.light_energy = 0
	var sol := OmniLight3D.new()
	add_child(sol)
	sol.global_position = _puerta.global_position+Vector3(0,1.75,0.95)
	sol.light_color = Color(1,0.79,0.41)
	_brillo = sol
	sol.light_energy = 3.2
	sol.omni_range = 5.6
	var j := _c._jefe_elem
	if j._luces.is_empty():
		j._luces = j.crear_luces(_c.pj._modelo)
	# El mismo sello en la verja, la puerta y los dos hitos de piedra.
	for i in 4:
		var mi := MeshInstance3D.new()
		var q := QuadMesh.new()
		q.size = Vector2.ONE*(1.16 if i<2 else 1.06)
		mi.mesh = q
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var m := ShaderMaterial.new()
		m.shader = Shader.new()
		m.shader.code = SELLO
		mi.material_override = m
		add_child(mi)
		_sellos.append(mi)
		if i>=2:
			var piedra := MeshInstance3D.new()
			var bloque := CylinderMesh.new()
			bloque.radial_segments = 15
			bloque.rings = 16
			bloque.top_radius = 0.57
			bloque.bottom_radius = 0.72
			bloque.height = 1.7
			piedra.mesh = bloque
			_hitos.append(piedra)
			var mat := ShaderMaterial.new()
			mat.shader = Shader.new()
			mat.shader.code = ROCA
			piedra.material_override = mat
			add_child(piedra)
			piedra.global_position = _c.global_position+_lado*(2.68 if i==2 else -2.68)-_frente*0.52+Vector3.UP*0.77
			piedra.rotation.y = atan2(_frente.x,_frente.z)
			mi.global_position = piedra.global_position+_frente*0.75+Vector3.UP*0.21
			var hilo := MeshInstance3D.new()
			var suelo := PlaneMesh.new()
			suelo.size = Vector2(0.6,2.7)
			hilo.mesh = suelo
			var savia := ShaderMaterial.new()
			savia.shader = Shader.new()
			savia.shader.code = VINCULO
			hilo.material_override = savia
			hilo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(hilo)
			hilo.rotation.y = atan2(_frente.x,_frente.z)+PI*0.5
			hilo.global_position = _c.global_position+_lado*(1.34 if i==2 else -1.34)+Vector3.UP*0.16
			_vinculos.append(hilo)
	# El tiro bajo ve por encima del muro que usa la cámara de juego.
	var fondo := MeshInstance3D.new()
	var boveda := SphereMesh.new()
	boveda.radius = 54.0
	boveda.height = 108.0
	_fondo = fondo
	fondo.mesh = boveda
	fondo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var bruma := ShaderMaterial.new()
	bruma.shader = Shader.new()
	bruma.shader.code = FONDO
	fondo.material_override = bruma
	add_child(fondo)
	fondo.global_position = _c.global_position
	_crear_onda()


func _crear_onda() -> void:
	var plano_suelo := PlaneMesh.new()
	plano_suelo.size = Vector2.ONE*15.0
	_onda.mesh = plano_suelo
	_onda.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var m := ShaderMaterial.new()
	m.shader = Shader.new()
	m.shader.code = ONDA
	_onda.material_override = m
	add_child(_onda)
	_onda.global_position = _c.global_position+_frente*1.72+Vector3.UP*0.14
	_onda.hide()


func _pulso() -> void:
	var j := _c._jefe_elem
	var k := smoothstep(1.38,2.4,_t)
	var energia := k*(1.0-smoothstep(2.62,4.4,_t))
	var pecho: Variant = _c.pj.hueso_ahora("mixamorig_Spine2")
	if pecho is Transform3D:
		_foco.global_position = pecho.origin+_frente*1.14
	_foco.light_energy = energia*(1.08+0.38*sin(_t*15.0))
	j.poner_luces(j._luces,energia)
	if is_instance_valid(j.corteza):
		j.corteza._piel.set_shader_parameter("orden_moura",_t if _t<4.4 else -1.0)
	_sellos[0].global_position = j.secuencia.boca_principal+Vector3(1.16,1.02,0)
	_sellos[1].global_position = _puerta.global_position+Vector3(0,1.35,0.6)
	for i in 4:
		var sello := _sellos[i]
		var inicio := 0.15 if i==0 else (1.29 if i>1 else 4.6)
		var fin := 1.36 if i==0 else (4.8 if i>1 else 7.07)
		var fuerza := smoothstep(inicio,inicio+0.35,_t)*(1.0-smoothstep(fin-0.44,fin,_t))
		sello.visible = fuerza>0.001
		if sello.visible:
			sello.look_at(_cam.global_position,Vector3.UP,true)
			sello.material_override.set_shader_parameter("fuerza",fuerza)
	_fondo.material_override.set_shader_parameter("salida",smoothstep(8.65,9.95,_t))
	_brillo.light_energy = 3.2*(1.0-smoothstep(8.5,9.95,_t))
	for i in 2:
		_hitos[i].global_position.y = _c.global_position.y+0.77-1.94*smoothstep(6.43,7.0,_t)
		_vinculos[i].material_override.set_shader_parameter("t",_t)
	_onda.visible = _t>=IMPACTO and _t<IMPACTO+0.92
	if _onda.visible:
		_onda.material_override.set_shader_parameter("avance",(_t-IMPACTO)/0.92)


func _mirar(ojo: Vector3, foco: Vector3, grados: float) -> void:
	_cam.fov = grados
	_cam.global_position = ojo
	_cam.look_at(foco)


func _camara() -> void:
	var base := _c.global_position
	var puerta := _c._jefe_elem.secuencia.boca_principal
	var u := Vector3.UP
	var f := _frente
	var x := _lado
	if _t<1.3:
		var k := smoothstep(0,1.3,_t)
		var ojo := puerta+Vector3(11.25-k*0.6,4.35,5.55-k*0.62)
		var hasta_sello := (puerta+u*1.35-ojo).normalized()
		var hasta_pies := (_c.jugador.global_position-ojo).normalized()
		var eje := hasta_sello.slerp(hasta_pies,0.57)
		_mirar(ojo,ojo+eje,40)
	elif _t<3.0:
		var k := smoothstep(1.3,3.0,_t)
		_mirar(base+f*(8.0-3.25*k)+u*(2.5-1.1*k)+x*(0.6-k*0.6),base+u*1.27-f*0.52,34.0-7.0*k)
	elif _t<5.5:
		var k := smoothstep(3,5.5,_t)
		_mirar(base+f*7.7+x*(3.25-2.0*k)+u*(1.35+0.83*k),base+u*(1.12+0.62*k),35)
	elif _t<7.0:
		var k := smoothstep(5.5,6.53,_t)
		var golpe := maxf(0.0,1.0-abs(_t-IMPACTO)*2.8)
		_mirar(base+f*(11.25+1.16*k)+u*(2.02+1.45*k)+x*0.47,base+u*(2.46-1.21*k+golpe*0.11*sin(_t*72))+f*1.2,35)
	else:
		var foco := base+u*2.04-x*1.53
		_mirar(base+f*9.97-x*2.1+u*2.66,foco,33)
		if _t>=8.5:
			var k := smoothstep(8.5,FIN,_t)
			_cam.global_transform = _cam.global_transform.interpolate_with(_juego.global_transform,k)
			_cam.fov = lerpf(_cam.fov,_juego.fov,k)


## Esta segunda verja es visual. La puerta de la ruta sigue teniendo
## su propio puzle y el director retira las ramas al morir el defensor.
func _sellar_salida(instantaneo: bool) -> void:
	var j := _c._jefe_elem
	var madera := ShaderMaterial.new()
	madera.shader = Shader.new()
	madera.shader.code = "shader_type spatial;\n"+TiranteEnredadera3D.MADERA+"""
	void fragment(){
		vec3 nm;
		vec3 piel = vetas(UV*vec2(1.0,2.0),nm);
		NORMAL_MAP=nm;
		ALBEDO=piel;
		EMISSION=piel*0.19;
		ROUGHNESS=0.93;
	}"""
	TiranteEnredadera3D.vestir_madera(madera)
	var grupo := Node3D.new()
	grupo.name = "SelloMouros"
	_c.mundo.add_child(grupo)
	j.secuencia.raices_verja.append(grupo)
	grupo.global_position = _puerta.global_position+Vector3.BACK*0.42
	for n in 6:
		var tallo := CylinderMesh.new()
		tallo.bottom_radius = 0.097 if n<4 else 0.06
		tallo.top_radius = 0.028
		tallo.radial_segments = 14
		tallo.rings = 27
		var m := MeshInstance3D.new()
		var signo := 1.0 if n%2==0 else -1.0
		var arrays := tallo.get_mesh_arrays()
		var puntos: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var normales: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
		var giro := Basis(Vector3.BACK,signo*(0.62 if n<2 else 0.29))
		for i in puntos.size():
			var p := puntos[i]
			var k := 0.5+p.y/tallo.height
			p.y = 0.0
			p = giro*p
			p.x += signo*(0.85-k*(1.68 if n<2 else 0.42+0.12*n)+0.085*sin(k*9.0+n))
			p.y += k*(2.25 if n<4 else 1.65)
			p.z += 0.085*sin(k*11+n*2.7)+n*0.024
			puntos[i] = p
			normales[i] = giro*normales[i]
		arrays[Mesh.ARRAY_VERTEX] = puntos
		arrays[Mesh.ARRAY_NORMAL] = normales
		var malla := ArrayMesh.new()
		malla.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
		m.mesh = malla
		m.material_override = madera
		grupo.add_child(m)
		if not instantaneo:
			m.scale.y = 0.005
			m.create_tween().tween_property(m,"scale:y",1.0,0.38).set_delay(0.04*n).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


func avanzar(delta: float) -> bool:
	var antes := _t
	_t += delta
	var j := _c._jefe_elem
	var s := j.secuencia
	_salto = _salto+delta if Input.is_key_pressed(KEY_ENTER) else 0.0
	if _salto>0.54:
		if antes<IMPACTO:
			_sellar_salida(true)
		j._despertar_pose()
		_c.jugador.mirar_hacia(-_frente)
		j._pedir_tramo(j.GUION[1])
		j._presentado = true
		return true
	_esconder_hud()
	if antes<1.3 and _t>=1.3:
		plano = 2
		_c.jugador.mirar_hacia(-_frente)
		_c.pj.arbol().pedir("idle_despierto","Elem_SentadoDespierto",{"bucle":Animation.LOOP_LINEAR,"mezcla":1.02})
	if antes<3 and _t>=3:
		plano = 3
		s.fase = SecuenciaJefe.Fase.APARICION
		s.duracion_aparicion = 2.5
		j._despertar_pose()
		j._pedir_tramo([0.0,"idle_incorpora","Elem_Despertar",0.0,2.55,1.17,0.14,Animation.LOOP_NONE])
	for apoyo in j.GUION_APOYOS:
		var t := 3.0+float(apoyo[0])/1.17
		if antes<t and _t>=t:
			j._marcar_apoyo(float(apoyo[1])*1.55,apoyo[2],apoyo[3])
			if t<3.8:
				Trazos.saltar(self,_c.global_position+_frente*0.56+_lado*0.87)
	if antes<5.18 and _t>=5.18:
		j._pedir_tramo([0.0,"idle_golpe_frontera","Elem_GolpeFrontera",0.0,0.0,1.32,0.08,Animation.LOOP_NONE])
	if antes<5.5 and _t>=5.5:
		plano = 4
		s.fase = SecuenciaJefe.Fase.PRIMER_PLANO
		s.duracion_primer_plano = 1.5
	if antes<IMPACTO and _t>=IMPACTO:
		_sellar_salida(false)
		j._marcar_apoyo(1.7,"dos",-1.0)
		Sensacion3D.temblor_cuerpo_grande(_c,0.26)
		for lado: int in [-1,1]:
			var p := _c.global_position+_frente*1.72+_lado*1.28*lado
			Trazos.saltar(self,p)
			Trazos.saltar(self,p+Vector3.UP*0.28,true)
	if antes<7.0 and _t>=7.0:
		plano = 5
		s.fase = SecuenciaJefe.Fase.ROTULO
		j._pedir_tramo(j.GUION[1])
		j.seq_rotulo(0.2,1.0,0.3)
		j.presentacion._rotulo.hide()
	if antes<8.5 and _t>=8.5:
		plano = 6
		s.fase = SecuenciaJefe.Fase.APERTURA
		j._a_camara(true)
		_c.pj.set_meta("distancia_minima_encuadre",maxf(12.5,_c.global_position.distance_to(_c.jugador.global_position)*1.31))
	_camara()
	_pulso()
	_rotulos()
	return _t>=FIN


func restaurar() -> void:
	if _limpio:
		return
	_limpio = true
	for capa in _ocultos:
		if is_instance_valid(capa):
			capa.show()
	if is_instance_valid(_juego) and _juego.is_inside_tree():
		_juego.make_current()
	if is_instance_valid(_c) and _c._jefe_elem!=null:
		var j := _c._jefe_elem
		j.poner_luces(j._luces,0.0)
		if is_instance_valid(j.corteza):
			j.corteza._piel.set_shader_parameter("orden_moura",-1.0)
		if is_instance_valid(j.presentacion):
			if j.presentacion.titulo_visible:
				j.presentacion._tween.kill()
				j.presentacion._fin_titulo()
			j.presentacion._rotulo.modulate.a = 0.0
			j.presentacion._rotulo.show()


func _exit_tree() -> void:
	restaurar()

func _interfaz() -> void:
	add_child(_capa)
	_capa.layer = 22
	for i in 2:
		var b := ColorRect.new()
		b.color = Color(0.01,0.016,0.02)
		b.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_capa.add_child(b)
		_bandas.append(b)
	_capa.add_child(_titulo)
	_titulo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_titulo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_titulo.draw.connect(_dibujar_titulo)
	_capa.add_child(_orden)
	_capa.add_child(_omitir)
	_orden.text = "Por orden de los mouros, nadie sale de la ciudad."
	_omitir.text = "Mantén Intro para omitir"
	for l in [_orden,_omitir]:
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.add_theme_color_override("font_color",Color(1.0,0.91,0.69))
		l.add_theme_color_override("font_outline_color",Color(0,0,0,0.9))
		l.add_theme_constant_override("outline_size",5)
	_rotulos()


func _rotulos() -> void:
	var tam := get_viewport().get_visible_rect().size
	var k := 1.0-smoothstep(8.5,9.82,_t)
	var h := tam.y*0.058*k
	for i in 2:
		_bandas[i].size = Vector2(tam.x,h)
		_bandas[i].position.y = i*(tam.y-h)
	_orden.add_theme_font_size_override("font_size",int(tam.y*0.035))
	_orden.size = Vector2(tam.x,0)
	_orden.position.y = tam.y*0.857
	_orden.modulate.a = smoothstep(0.0,0.28,_t)*(1.0-smoothstep(2.6,3.0,_t))
	_omitir.add_theme_font_size_override("font_size",int(tam.y*0.023))
	_omitir.size = Vector2(tam.x*0.3,0)
	_omitir.position = Vector2(tam.x*0.70,tam.y*0.950)
	_omitir.modulate.a = (0.62+0.38*smoothstep(0,0.54,_salto))*k
	_titulo.visible = plano==5
	if _titulo.visible:
		_titulo.modulate.a = smoothstep(7.0,7.23,_t)*(1.0-smoothstep(8.19,8.5,_t))
		_titulo.queue_redraw()


func _dibujar_titulo() -> void:
	var d := _titulo.size
	var centro := Vector2(d.x*0.24,d.y*0.50)
	var oro := Color(0.97,0.78,0.39)
	var tinta := Color(1.0,0.91,0.70)
	var j := _c._jefe_elem
	var fuente := j.presentacion._nombre.get_theme_font("font")
	var extremo := d.x*0.67
	var sombra := Color(0.008,0.042,0.062,0.92)
	var claro := Color(sombra,0.0)
	_titulo.draw_polygon(PackedVector2Array([Vector2.ZERO,Vector2(extremo,0),Vector2(extremo,d.y),Vector2(0,d.y)]),PackedColorArray([sombra,claro,claro,sombra]))
	for i in 2:
		var texto := j.nombre_jefe.to_upper() if i==0 else j.epiteto
		var tam := int(minf(d.x*0.055,d.y*0.088)*(1.0 if i==0 else 0.44))
		var pos := Vector2(0,centro.y+d.y*(0.0 if i==0 else 0.057))
		_titulo.draw_string_outline(fuente,pos,texto,HORIZONTAL_ALIGNMENT_CENTER,centro.x*2,tam,4,Color(0,0,0,0.8))
		_titulo.draw_string(fuente,pos,texto,HORIZONTAL_ALIGNMENT_CENTER,centro.x*2,tam,tinta)
	var o := centro+Vector2.DOWN*d.y*0.105
	for lado: int in [-1,1]:
		var v := Vector2.RIGHT*lado*d.x*0.012
		var y := Vector2.DOWN*d.y*0.018
		_titulo.draw_colored_polygon(PackedVector2Array([o-y,o+v*0.62,o+y]),oro)
		var prev := o+v
		var k := smoothstep(7,7.55,_t)
		for i in 24:
			var u := (i+1)/24.0*k
			var p := o+v*(1+u*10)+y*0.36*sin(u*5.7)
			_titulo.draw_line(prev,p,oro,1.8,true)
			if i in [6,12,17]:
				var s := -1.0 if i==12 else 1.0
				_titulo.draw_colored_polygon(PackedVector2Array([p,p+v*k*0.66+y*s*0.58*k,p+v*1.63*k+y*s*0.74*k,p+v*k]),oro)
			prev = p


const FONDO := """
shader_type spatial;
render_mode unshaded, cull_front;
uniform float salida=0.0;
varying vec3 p;
void vertex(){p = normalize(VERTEX);}
void fragment(){
	float pliegue = sin(p.x*48.0+p.z*25.0+sin(p.z*58.0+p.y*8.0)*2.0);
	float luz = 1.0-smoothstep(0.09,0.68,p.y+0.055*pliegue);
	ALBEDO = vec3(0.003,0.009,0.015)+vec3(0.018,0.048,0.075)*luz*(0.85+0.15*pliegue);
	ALBEDO=mix(ALBEDO,vec3(0.003,0.002,0.002),salida);
}
"""
const ROCA := """
shader_type spatial;
varying vec3 p;
void vertex(){
	vec3 q=VERTEX;
	float relieve = sin(q.y*13.0+q.x*18.0)*cos(q.z*5.0+q.y*7.0);
	q.xz *= 0.97+relieve*0.051;
	q.y += smoothstep(0.46,0.85,q.y)*(0.12+0.32*q.x+0.095*relieve);
	p=q;
	VERTEX=q;
}
void fragment(){
	float veta = sin(p.y*18.0+sin(p.x*13.0+p.z*8.0)*2.0+sin(p.x*34.0+p.y*11.0));
	float grano = fract(sin(dot(floor(p*110.0),vec3(43.1,82.51,67.0)))*4791.0);
	vec3 roca = mix(vec3(0.044,0.081,0.11),vec3(0.074,0.139,0.153),veta*0.5+0.5);
	roca=mix(roca,vec3(0.095,0.145,0.035),smoothstep(0.59,0.85,p.y+0.12*veta));
	roca *= 0.74+0.41*grano;
	ALBEDO=roca;
	EMISSION=roca*0.24;
	ROUGHNESS=0.94;
}
"""
const VINCULO := """
shader_type spatial;
render_mode unshaded,cull_disabled,blend_add,depth_draw_never;
uniform float t;
void fragment(){
	float k = abs(UV.y-0.5);
	float d = abs(UV.x-0.5+0.09*sin(22.0*UV.y)+0.04*sin(58.0*UV.y));
	ALBEDO = vec3(0.49,1.0,0.082);
	ALPHA = exp(-12.0*d)*smoothstep(1.35,1.65,t)*(1.0-smoothstep(2.3,2.8,t))*(0.48+0.52*sin(t*16.0-k*38.0));
}
"""
const SELLO := """
shader_type spatial;
render_mode unshaded,blend_add,cull_disabled,depth_draw_never;
uniform float fuerza=0.0;
void fragment(){
	vec2 p = (UV-0.5)*2.0;
	float r=length(p);
	float a=atan(p.y,p.x);
	float aro=min(abs(r-0.88),abs(r-0.78));
	float marcas=max(abs(r-0.83)-0.055,0.92-cos(a*24.0));
	float rombo=abs(abs(p.x)*1.5+abs(p.y)-0.39);
	float nudo=abs(r-0.56-0.109*cos(a*3.0+0.48));
	nudo=min(nudo,abs(r-0.57+0.10*cos(a*3.0+0.48)));
	float d=min(min(aro,marcas),min(rombo,nudo));
	ALBEDO=vec3(0.56,0.99,0.26)*(0.31+1.2*exp(-abs(d)*64.0));
	ALPHA=fuerza*(1.0-smoothstep(0.006,0.039,d));
}
"""
const ONDA := """
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled,depth_draw_never;
uniform float avance=0.0;
void fragment(){
	vec2 p=UV*2.0-1.0;
	float r=length(p);
	float a=atan(p.x,p.y);
	float d=abs(r-pow(avance,0.62)*0.94+0.009*sin(a*22.0));
	float grieta=abs(sin(a*6.0+sin(54.0*r+a*3.0)*0.22+sin(r*25.0+a*4.0)*0.43));
	float veta=(1.0-smoothstep(0.01,0.037,grieta*r))*smoothstep(0.0,0.17,r)*(1.0-smoothstep(0.29,0.67,r));
	ALBEDO=mix(vec3(1.2,0.6,0.12),vec3(0.63,1.05,0.12),veta);
	ALPHA=(exp(-d*31.0)+veta)*(1.0-smoothstep(0.46,1.0,avance));
}
"""
