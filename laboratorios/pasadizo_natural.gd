extends "res://laboratorios/cueva_pintada.gd"
# Comparación sobre la escena de la ruta. Los únicos añadidos son visuales.
const VISTAS := [["Boca",9,49],["Primer umbral",11,46],["Vagoneta",10,43],["Paso estrecho",16,41],["Galería",26,38],["Sala del haz",34,32],["Giro de la galería",42,30],["Dos braseros",46,27],["Desvío de las piedras",42,14],["Cristal dormido",55,19],["Paso de la cuarta puerta",59,18],["Tesoro",63,16],["Calzada final",70,8],["Salida",76,5],["Ramal de la vagoneta",8,30],["Muro hueco",20,27],["Tres braseros",31,24]]
const EJE := [[9,50],[9,48],[10,48],[10,46],[13,46],[13,41],[22,41],[22,40],[25,40],[25,38],[27,38],[27,37],[30,37],[30,32],[37,32],[37,30],[43,30],[43,29],[44,29],[44,27],[48,27],[48,25],[51,25],[51,22],[59,22],[59,16],[61,16],[61,8],[71,8],[76,8],[76,2]]   # 19/12: acaba cruzando la arena del Xigantón hasta la puerta de la salida. 28/12: rodea la roca nueva de la sala del haz (38) y el cofre del muro (64,10)
const PANO := preload("res://laboratorios/piedra_viva_bosque.gd")
const FIRME := """
uniform sampler2D guia_tf : filter_linear, repeat_disable;
uniform float cas_tf;
"""
const TRAZA := """
	vec2 suelo_tf = v_mundo.xz;
	vec2 mapa_tf = suelo_tf/cas_tf;
	float veta_tf = pincel_b(suelo_tf);
	float n_tf = texture(tinta_b,suelo_tf*.063).r-.5;
	vec2 deriva_tf = vec2(n_tf,veta_tf-.5);
	vec3 lectura_tf = texture(guia_tf,(mapa_tf+.17*deriva_tf)/vec2(83.,55.)).rgb;
	float borde_tf = smoothstep(.49,.86,lectura_tf.g);
	float ruta_tf = smoothstep(.14,.83,lectura_tf.r+.16*n_tf);
	float eje_tf = ruta_tf*borde_tf;
	vec3 roca_tf = mix(vec3(.069,.106,.114),vec3(.195,.215,.18),veta_tf);
	float verde_tf = smoothstep(.53,.77,veta_tf+.47*n_tf)*(1.-.94*eje_tf);
	vec3 tierra_tf = mix(mix(col,roca_tf,.56),vec3(.062,.102,.049),verde_tf*.66);
	vec3 camino_tf = mix(tierra_tf,vec3(.115,.087,.054)*(.69+.54*veta_tf),.74);
	float contacto_tf = (.36+.64*smoothstep(.03,.61,d_pared))*(.44+.56*borde_tf);
	ALBEDO = mix(tierra_tf,camino_tf,eje_tf)*contacto_tf;
	EMISSION = (vec3(.016,.029,.032)*(.52+veta_tf)+vec3(.065,.039,.014)*eje_tf*.34)*contacto_tf;
"""
# Abate sólo la parte superior de los muros entre la cámara y la jugadora.
# La base sigue señalando el límite, también cuando se gira la cámara.
const CORTE := """
	vec3 wtf = (MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	// Fracturas coherentes en coordenadas del mundo. El arranque conserva el pie de la pared.
	float erosion = smoothstep(.47,2.38,wtf.y);
	vec2 veta = wtf.xz;
	float lomo = .48*sin(veta.x*.87+veta.y*1.52)+.34*sin(veta.y*2.85-veta.x*1.31)+.17*cos(veta.x*4.08+veta.y*2.19);
	float falla = sin(veta.x*.84-veta.y*.92+wtf.y*.71);
	vec3 desvio = vec3(.19*falla+.12*sin(veta.y*3.+wtf.y),.82*lomo+.19*falla,.23*sin(veta.x*1.54+wtf.y)+.11*lomo);
	desvio *= erosion;
	VERTEX += inverse(mat3(MODEL_MATRIX))*desvio;
	wtf += desvio;
	vec3 ojo_tf = MAIN_CAM_INV_VIEW_MATRIX[3].xyz;
	vec3 atras_tf = MAIN_CAM_INV_VIEW_MATRIX[2].xyz;
	vec2 centro_tf = ojo_tf.xz-atras_tf.xz*(ojo_tf.y-.45)/max(.2,atras_tf.y);
	vec2 z_tf = normalize(atras_tf.xz);
	vec2 rel_tf = wtf.xz-centro_tf;
	float frente_tf = smoothstep(.3,1.52,dot(rel_tf,z_tf));
	float lado_tf = 1.-smoothstep(3.2,6.8,abs(dot(rel_tf,vec2(z_tf.y,-z_tf.x))));
	float bajar_tf = frente_tf*lado_tf*(1.-smoothstep(4.4,8.,length(rel_tf)));
	VERTEX += inverse(mat3(MODEL_MATRIX))*vec3(0.,-.84*bajar_tf*max(0.,wtf.y-.46),0.);
"""
const FISURA := """
	float corteza = w_b.y*.91 + w_b.x*.14 - w_b.z*.19 + .28*pincel_b(w_b.xz*.62);
	float fisura = 1.-smoothstep(.0,.072,abs(fract(corteza)-.5));
	float humedad = smoothstep(.34,.79,pincel_b(vec2(w_b.x+.69*w_b.z,w_b.y*.35)));
	ALBEDO *= (1.-.33*fisura)*mix(vec3(.79,.88,.97),vec3(1.13,1.08,.94),humedad);
	ROUGHNESS = .92-.26*humedad;
"""
const RELIEVE := preload("res://laboratorios/relieve_pasaje.gd")
# 28/12: sin banco de piedra junto a la marca del suelo de la sala del muro, que la tapaba.
const SIN_BANCO := [Vector2i(68,9)]
const PUERTAS := [Vector2i(19,41),Vector2i(39,30),Vector2i(49,25),Vector2i(60,16)]
var lectura := preload("res://laboratorios/lectura_terrafina.gd").new()
var pasos := []
var reflejo := OmniLight3D.new()
var decor := Node3D.new()
var suelo_tf
var mapa := PackedStringArray()
var guia:ImageTexture
var tramo := -1
# Ramales visuales: quedan fuera de la generación de muros del eje.
const VIA := [Vector2i(12,44),Vector2i(11,44),Vector2i(10,44),Vector2i(10,43),Vector2i(10,42)]
var guias := []
var eje := {}
var anclas := []
@export var ruta_principal := false
var lab_listo := false
var boca
var destino_original:String

func _ready() -> void:
	var lugar = get_parent()
	# 22/12/2026: tope de espera: sin el laboratorio de suelo no se monta y no se queda esperando para siempre. Es más largo que el del piloto (90 s) porque
	# este reloj empieza antes (el nivel aún se está montando) y espera también a sus capas: en un equipo lento, rendirse antes dejaría la salida sin montar.
	var t0 := Time.get_ticks_msec()
	while not lugar.v4_listo or lugar._pc_lab==null or not lugar._pc_lab.listo:
		if Time.get_ticks_msec() - t0 > 180000:
			push_warning("PasadizoNatural: el laboratorio de suelo no está listo; el pasadizo no se monta")
			return
		await get_tree().process_frame
	await get_tree().process_frame
	if lugar.cp_modo==2:      # 19/12 (Pablo, tras jugar al Xigantón: «cambia la cámara a la cámara A»): la ruta arranca en A con sus ajustes; estos son los de B
		lugar.cp_elev = 66.
		lugar.cp_dist = 14.5
		lugar.cp_fov = 46.
	var lab = lugar._pc_lab
	mapa = FileAccess.get_file_as_string("res://mundo/datos_nivel/mapas/Cueva_Terrafina.txt").split("\n")
	var img := Image.create(83,55,false,Image.FORMAT_RGB8)
	for i in range(1,EJE.size()):
		var c := Vector2i(EJE[i-1][0],EJE[i-1][1])
		var b := Vector2i(EJE[i][0],EJE[i][1])
		while true:
			assert(mapa[c.y][c.x]!="#")
			eje[c]=true
			if c==b:
				break
			c += (b-c).sign()
	for z in 55:
		for x in 83:
			var c := Vector2i(x,z)
			var v := 1. if eje.has(c) else (.84 if c in VIA else 0.)
			if mapa[z][x]!="#":
				img.set_pixel(x,z,Color(v,1.,0.))
	guia = ImageTexture.create_from_image(img)
	var ruido := FastNoiseLite.new()
	ruido.frequency = .033
	ruido.fractal_octaves = 3
	tinta = ImageTexture.create_from_image(ruido.get_seamless_image(384,384))
	suelo_tf = lab._mat
	var base:Shader = suelo_tf.shader
	assert(base.code.contains("ALBEDO = col;"))
	var sh := Shader.new()
	sh.code = base.code.replace("void fragment()",PIEDRA+FIRME+"\nvoid fragment()").replace("ALBEDO = col;",TRAZA)
	cambio(suelo_tf,"shader",sh)
	var vistos := {}
	var estratos := {}
	for mi in lab._paredes:
		if not is_instance_valid(mi):
			continue
		var m = mi.get_active_material(0)
		if m==null or vistos.has(m) or not m is ShaderMaterial:
			continue
		vistos[m]=true
		var fuente:String = m.shader.code
		if not fuente.contains(" + brillo_extra;"):
			continue
		if not estratos.has(fuente):
			var pared := Shader.new()
			pared.code = fuente.replace("combustion_pos = (MODEL_MATRIX",CORTE+"combustion_pos = (MODEL_MATRIX").replace("void fragment()",PIEDRA+"\nvoid fragment()").replace(" + brillo_extra;"," + brillo_extra;"+MURO+ESTRATOS+FISURA)
			estratos[fuente] = pared
		cambio(m,"shader",estratos[fuente])
	cambio(lugar._env,"ambient_light_color",Color("8fc0ce"))
	cambio(lugar._env,"ambient_light_energy",lugar._env.ambient_light_energy*1.58)
	add_child(decor)
	_construir()
	if ruta_principal:
		_pared_guarida(lab)
	decor.add_child(lectura)
	lectura.montar(get_parent().get_node("Puzles"))
	decor.add_child(reflejo)
	reflejo.light_color = Color("ffe6be")
	reflejo.light_energy = 1.48
	reflejo.omni_range = 5.1
	reflejo.light_specular = .0
	var capa := CanvasLayer.new()
	add_child(capa)
	capa.visible = not ruta_principal
	capa.layer = 95
	capa.add_child(cartel)
	cartel.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	cartel.offset_left = -378
	cartel.offset_right = -12
	cartel.offset_top = 10
	cartel.offset_bottom = 49
	cartel.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cartel.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	var fondo := StyleBoxFlat.new()
	fondo.bg_color = Color("142426e6")
	cartel.add_theme_stylebox_override("normal",fondo)
	boca = preload("res://laboratorios/boca_terrafina.gd").new()
	decor.add_child(boca)
	boca.crear(false)
	destino_original = lugar.get_node("Puzles").nodo("a_salida_2").destino
	if ruta_principal:
		lugar._hud_oculto = true
		if is_instance_valid(lugar._rotulo_pc):
			lugar._rotulo_pc.hide()
		set_process_input(false)
	else:
		Niveles.registrar("Bosque01Prototipo01","res://laboratorios/EntradaBosqueC.tscn")
	poner(1)
	print("TERRA ruta ",eje.size()," paredes ",vistos.size()," cambios ",cambios.size()," anclas ",anclas.size())
	lab_listo = true


# La guarida es un solo relieve indexado. El borde de altura cero se calcula
# contra el plano, incluidos el cuello de la salida y el corredor occidental.
const ARENA_MURO := Rect2i(69, 0, 14, 15)
const MUESTRAS_MURO := 7


func _distancia_suelo(p: Vector2) -> float:
	var c := Vector2i(p.floor())
	var d2 := 4.0
	for z in range(maxi(0, c.y - 2), c.y + 3):
		for x in range(c.x - 2, mini(83, c.x + 3)):
			if mapa[z][x] == "#":
				continue
			var delta := (p - Vector2(x + 0.5, z + 0.5)).abs() - Vector2.ONE * 0.5
			d2 = minf(d2, delta.max(Vector2.ZERO).length_squared())
	return sqrt(d2)


func _pared_guarida(lab: Node) -> void:
	var paso := Terreno3D.casilla
	var region := Rect2(ARENA_MURO)
	# Retirar la doble hilera, incluidas las piezas desplazadas media casilla.
	for mi in lab._paredes:
		if not is_instance_valid(mi):
			continue
		var pieza: Node = mi
		while pieza.get_parent() != null and pieza.scene_file_path.is_empty():
			pieza = pieza.get_parent()
		if pieza is Node3D:
			var centro: Vector3 = pieza.global_position
			if region.has_point(Vector2(centro.x, centro.z) / paso):
				cambio(mi, "visible", false)
	# Las gradas del piloto son lotes que abarcan toda la cueva.
	for lote in get_parent().find_children("*", "MultiMeshInstance3D", true, false):
		if not lote.get_layer_mask_value(5) or lote.multimesh == null:
			continue
		var mm: MultiMesh = lote.multimesh
		var conservar: Array[Transform3D] = []
		for i in mm.instance_count:
			var xf := mm.get_instance_transform(i)
			var pos: Vector3 = lote.global_transform * xf.origin
			if not region.has_point(Vector2(pos.x, pos.z) / paso):
				conservar.append(xf)
		if conservar.size() < mm.instance_count:
			var copia := MultiMesh.new()
			copia.transform_format = MultiMesh.TRANSFORM_3D
			copia.mesh = mm.mesh
			copia.instance_count = conservar.size()
			for i in conservar.size():
				copia.set_instance_transform(i, conservar[i])
			cambio(lote, "multimesh", copia)

	var roca := FastNoiseLite.new()
	roca.seed = 7331
	roca.frequency = 0.59
	roca.fractal_octaves = 3
	var tam := ARENA_MURO.size * MUESTRAS_MURO
	var vertices := PackedVector3Array()
	var indices := PackedInt32Array()
	var ancho := tam.x + 1
	for z in range(tam.y + 1):
		for x in range(ancho):
			var q := Vector2(ARENA_MURO.position) + Vector2(x, z) / MUESTRAS_MURO
			var d := _distancia_suelo(q)
			var p := q * paso
			var veta := roca.get_noise_2dv(p)
			var masa := roca.get_noise_2dv(p * 0.35)
			var altura := lerpf(4.7, 1.65, smoothstep(5.5, 12.0, q.y)) + 1.3 * masa + 0.58 * veta
			var ladera := smoothstep(0.0, 0.56 + 0.18 * veta, d)
			var h := altura * (0.77 * ladera + 0.23 * smoothstep(0.48, 1.55, d))
			var borde := minf(minf(x, tam.x - x), minf(z, tam.y - z))
			h *= smoothstep(0.0, 2.0, borde)
			vertices.append(Vector3(p.x, Terreno3D.alto_suelo - 0.14 + h, p.y))
			if x == 0 or z == 0:
				continue
			var a := vertices.size() - ancho - 2
			var b := a + 1
			var c := a + ancho
			var e := c + 1
			if maxf(maxf(vertices[a].y,vertices[b].y),maxf(vertices[c].y,vertices[e].y)) < Terreno3D.alto_suelo:
				continue
			if absf(vertices[a].y - vertices[e].y) < absf(vertices[b].y - vertices[c].y):
				indices.append_array(PackedInt32Array([a,b,e, a,e,c]))
			else:
				indices.append_array(PackedInt32Array([a,b,c, b,e,c]))
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for v in vertices:
		st.add_vertex(v)
	for i in indices:
		st.add_index(i)
	st.generate_normals()
	var pared := MeshInstance3D.new()
	pared.name = "ParedContinuaXiganton"
	pared.mesh = st.commit()
	pared.set_layer_mask_value(5, true)
	var mat := ShaderMaterial.new()
	mat.shader = Shader.new()
	mat.shader.code = """shader_type spatial;
		varying vec3 combustion_pos;
		void vertex(){
		""" + CORTE + """
			combustion_pos = (MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
		}
		""" + PIEDRA + """
		void fragment(){
			vec4 a = vec4(.19,.185,.16,1.);
		""" + MURO + ESTRATOS + FISURA + FONDO + """
		}
		"""
	mat.set_shader_parameter("tinta_b", tinta)
	pared.material_override = mat
	decor.add_child(pared)


func poner(v:int) -> void:
	modo = v
	if not ruta_principal:
		get_parent().get_node("Puzles").nodo("a_salida_2").destino = "Bosque01Prototipo01:inicio" if v==1 else destino_original
	for c in cambios:
		if is_instance_valid(c[0]):
			c[0].set(c[1],c[3] if v==1 else c[2])
			if v==1 and c[1]=="shader":
				c[0].set_shader_parameter("tinta_b",tinta)
	if v==1:
		suelo_tf.set_shader_parameter("guia_tf",guia)
		suelo_tf.set_shader_parameter("cas_tf",Terreno3D.casilla)
	decor.visible = v==1
	cartel.text = ("C · Pasadizo" if v==1 else "Cueva actual")+"    F6 cambiar    AvPág recorrer"

func visitar(i:int) -> void:
	tramo = i%VISTAS.size()
	var v:Array = VISTAS[tramo]
	var c := Vector2i(v[1],v[2])
	var p := Terreno3D.centro_de(c,Terreno3D.y_pies(c))
	get_tree().get_first_node_in_group("spellcaster").jugador.position = p
	get_parent()._jugador.position = p
	get_parent()._camara_salto = true

func _input(e:InputEvent) -> void:
	if not lab_listo or not e is InputEventKey or not e.pressed or e.echo:
		return
	if e.keycode==KEY_F6:
		poner(1-modo)
	elif e.keycode==KEY_PAGEDOWN:
		visitar(tramo+1)
	elif e.keycode==KEY_U:
		cartel.visible = not cartel.visible
	else:
		return
	get_viewport().set_input_as_handled()

func _construir() -> void:
	var margenes := {}
	var piso := RELIEVE.new()
	decor.add_child(piso)
	var trazado := eje.duplicate()
	for c in VIA:
		assert(mapa[c.y][c.x]==".")
		trazado[c]=true
	piso.calzada(trazado)
	# El ámbar de la vía cede protagonismo al abrir la puerta. (21/12: el azul del cristal se fue con su puzle.)
	for f in [[12,44,0,2.4],[10,43,0,1.7]]:
		var luz := OmniLight3D.new()
		decor.add_child(luz)
		luz.position=Terreno3D.centro_de(Vector2i(f[0],f[1]),Terreno3D.alto_suelo+1.86)
		luz.light_color=Color("ffb559")
		luz.light_energy=f[3]
		luz.light_specular=.05
		luz.omni_range=4.52
		guias.append([luz,PUERTAS[f[2]],f[3]])
	for c in PUERTAS:
		for lado in [-1,1]:
			var b:Vector2i = c+Vector2i(0,lado)
			assert(mapa[b.y][b.x]=="#")
			var marco := RELIEVE.new()
			decor.add_child(marco)
			marco.position = Terreno3D.centro_de(c,Terreno3D.alto_suelo)+Vector3.BACK*lado*(Terreno3D.casilla*.5+.61)
			marco.rotation.y = PI if lado==1 else 0.
			marco.jamba(b.y*71+b.x,lado)
			margenes[b]=true
			anclas.append([marco,b])
		# La hoja conserva su animación y su colisión. El arco entero ocultaría
		# la hoja desde arriba, por eso en C sólo quedan los arranques de piedra.
		var puerta = get_parent().get_node("Puzles").nodo("puerta_"+str(PUERTAS.find(c)+1))
		var dintel = puerta.get_node_or_null("marco") if puerta!=null else null      # 21/12: en (39,30) y (60,16) ya no hay hoja, solo el paso
		if dintel!=null:
			cambio(dintel,"visible",false)
		var luz := OmniLight3D.new()
		decor.add_child(luz)
		luz.position = Terreno3D.centro_de(c,Terreno3D.alto_suelo+1.39)+Vector3.RIGHT*.66
		luz.light_color = Color("ffe6af")
		luz.omni_range = 4.12
		luz.light_energy = 0.
		luz.light_specular = .0
		pasos.append([c,luz])
		var halo := OmniLight3D.new()
		decor.add_child(halo)
		halo.position = Terreno3D.centro_de(c,Terreno3D.alto_suelo+2.7)+Vector3.LEFT*1.32
		halo.light_color = Color("ffc483")
		halo.light_energy = 1.19
		halo.omni_range = 4.65
	print("PIEDRA ",piso.losas," losas y ",anclas.size()," jambas")
	for c in eje:
		for d in [Vector2i.LEFT,Vector2i.RIGHT,Vector2i.UP,Vector2i.DOWN]:
			var b:Vector2i = c+d
			if mapa[b.y][b.x]!="#" or b in SIN_BANCO or margenes.has(b) or (ruta_principal and ARENA_MURO.has_point(b)):
				continue
			var semilla:int = b.y*89+b.x
			var puerta:bool = mapa[c.y][c.x]=="g"
			if not puerta and semilla%5 in [0,2]:
				continue
			var p := PANO.new()
			decor.add_child(p)
			margenes[b]=true
			var cara := Vector3(-d.x,0,-d.y)
			p.position = Terreno3D.centro_de(b,Terreno3D.y_pies(c))+cara*(Terreno3D.casilla*.5-.55)
			p.rotation.y = atan2(cara.x,cara.z)
			p.banco(([5,3] if semilla%2==0 else [2,5]) if puerta else ([1,2] if semilla%3==0 else [1,1]),semilla)
			anclas.append([p,b])
	for f in [[11,46],[15,41],[18,41],[23,40],[25,39],[27,38],[29,37],[30,33],[37,31],[43,29],[48,26],[51,22],[58,22],[59,16],[61,12],[68,8],[73,8],[76,7]]:
		var c := Vector2i(f[0],f[1])
		var l := OmniLight3D.new()
		decor.add_child(l)
		l.position = Terreno3D.centro_de(c,Terreno3D.y_pies(c)+1.85)
		l.light_color = Color("ffd192")
		l.omni_range = 4.65
		l.light_energy = 1.82
		l.light_specular = .0
func _process(_dt:float) -> void:
	if not lab_listo:
		return
	var lugar = get_parent()
	if not is_instance_valid(lugar._jugador):
		return
	var pj:Vector3 = lugar._jugador.global_position
	if lugar.cp_modo==2:
		var cam:Camera3D = lugar._camara
		var centro := pj
		if modo==1:
			# Al acercarse, el encuadre incluye el destino de la vía.
			var cel := Vector2(pj.x,pj.z)/Terreno3D.casilla-Vector2(.5,.5)
			var via := (1.-smoothstep(.62,2.1,absf(cel.x-10.)))*(1.-smoothstep(2.15,3.55,absf(cel.y-41.)))
			centro.z -= clampf(cel.y-41.,-.6,1.94)*via*Terreno3D.casilla
		# 19/12: durante la presentación de un jefe (guion) o con el jefe en pantalla, manda el encuadre de la cámara (lab_camara_perspectiva_3d `_jefe_en_encuadre`).
		var dist_cam:float = lugar.cp_dist
		if maxf(float(lugar.get("_k_guion")), float(lugar.get("_k_tambien"))) > 0.:
			var bj:Vector3 = lugar._base_jefe
			centro = Vector3(bj.x, pj.y, bj.z)
			dist_cam = lugar._dist_jefe
		cam.global_position = centro + Vector3.UP*.45 + cam.global_basis.z*dist_cam
	if modo!=1:
		return
	boca.actualizar(pj,lugar._camara)
	lectura.actualizar(_dt)
	for g in guias:
		var luz_guia:OmniLight3D=g[0]
		var nivel:float=g[2] if Terreno3D.bloqueada(g[1]) else .46
		luz_guia.light_energy=move_toward(luz_guia.light_energy,nivel,_dt*1.35)
	for paso in pasos:
		var luz:OmniLight3D = paso[1]
		luz.light_energy = move_toward(luz.light_energy,0. if Terreno3D.bloqueada(paso[0]) else 3.42,_dt*5.2)
	reflejo.global_position = pj + Vector3.UP*2.41
	for a in anclas:
		var rel:Vector3 = a[0].position-pj
		a[0].visible = rel.length()<38.
		var delante:float = rel.dot(lugar._camara.global_basis.z)
		var lado := absf(rel.dot(lugar._camara.global_basis.x))
		a[0].scale.y = 1.-.72*smoothstep(.15,.55,delante)*(1.-smoothstep(1.1,2.4,lado))*(1.-smoothstep(2.5,4.,rel.length()))







