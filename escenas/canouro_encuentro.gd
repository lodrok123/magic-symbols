extends "res://escenas/canouro_fase_1.gd"
## Encuentro completo. El mapa y el kit pertenecen a la prueba, no a la ruta de la demo.
const Impactos = preload("res://presentacion/canouro_impactos.gd")
const DURACION_CAIDA := 3.7
var _fin_t := 0.
var _panorama: Array = []
var _reposo_rotura := 0.
var _garra_final := false
var _freno := Vector3.ZERO
var _fin_freno := Vector3.ZERO
var _paso_caza := 0.
const Camara = preload("res://presentacion/camara_perspectiva_3d.gd")
const Aspecto = preload("res://presentacion/canouro_aspecto.gd")
const PREPARAR_SALTO := 3.6
const IMPULSO_FINAL := 0.75
var aspecto: Aspecto
var actuacion := preload("res://presentacion/canouro_actuacion.gd").new()
var guarida := preload("res://presentacion/canouro_guarida.gd").new()
var _orilla_emboscada := Vector3.ZERO
var _retirando := false
const AVISO_CARGA := 0.55
var trazado := preload("res://presentacion/canouro_carga.gd").new()
var _aviso_carga := false
var _quemado_por_muro := false
# Tiempo desde que el pecho alcanza la barrera. La grupa sigue avanzando.
const CONTACTO := 0.16
const VUELO_GOLPE := 0.31
const RECUPERACION_MURO := 1.066667
const EQUILIBRIO := 1.30
var _toco_suelo := false
var _apoyos := 0
var _base_pasos := Vector3.ZERO
var remolino := preload("res://presentacion/canouro_remolino.gd").new()
var _ultimo_aviso := false
var _cuenta_salto: MeshInstance3D
var _tiempo_absorbe := 0.0
const LUZ_ACECHO := 0.14
var _foco: Node3D
var _contraluz: OmniLight3D
const Tamano = preload("res://presentacion/canouro_tamano.gd")
static var TAMANO_JEFE: float:                    ## × el modelo; el número vive en presentacion/canouro_tamano.gd (lo comparte el actor de escenas)
	get:
		return Tamano.JEFE
	set(v):
		Tamano.JEFE = v
const DISTANCIA_GARRA := 2.05
const UMBRAL_3 := VIDA * 0.35
const CENTRO := Vector2i(9,8)
const ORILLA := [Vector2i(3,12), Vector2i(2,7), Vector2i(4,3), Vector2i(9,1), Vector2i(14,3), Vector2i(16,7), Vector2i(15,12)]
const INTERIOR := [Vector2i(6,6), Vector2i(12,6), Vector2i(12,10), Vector2i(6,10)]
const RANGO_LUZ := 13.0
const DESTELLO := 4.5
const RADIO_CAIDA := 2.4
const RADIO_CARGA := 1.15
const VUELO := 0.82
const FUEGO_MURO := 12.0
const EXP_CAIDA := 5.0
const EXP_MURO := 3.5
const EXP_MOTA := 2.0
const DORADO := Color(1.0,0.68,0.18)
enum Paso {INICIO, RETIRADA, SALTO, PATRULLA, AMAGO, RUGIDO, FIJA, CEGADO, GARRA, CAIDO,
	BARRIDO, ROTURA, DISTANCIA, APUNTA, FIJA_CARGA, CORRE, FRENA, DERRAPE, ATURDIDO, FINAL, TAMBALEO, FURIA, RESUELLO}
# Sólo la escena de prueba circular añade este controlador.
var especiales
var fase := 1
var paso := Paso.INICIO
var t := 0.0
var duracion := 0.0
var exteriores: Array[Reactivo3D] = []
var rotas := {}
var _encendidas := {}
var _ultimo_suelo := Vector3.ZERO
var _aviso: AvisoAtaque3D
var _mensaje := ""
var _desde := Vector3.ZERO
var _hasta := Vector3.ZERO
var _siguiente := Paso.PATRULLA
var _sentido := 1
var _indice := 3
var _reloj := 0.0
var _turno := 0
var _intento := false
var _cola_rotura: Array[Reactivo3D] = []
var _carga := 0
var _segunda := false
var _variante := 0
var _golpeado := false
var _rastro: Array[Dictionary] = []
var _marca_estela := Vector3.ZERO
var _t_respiro := 0.0
var _duracion_luz := 1.0
var _anterior_densidad := -1.0
var _aro_objetivo: MeshInstance3D
var _fin := false
var _mota_equipada := false
var _salpico := false
var _salto_corto := 4.5
var _impulso := 0.0
var _t_aviso := 0.0
var cuenta := {}
# 01/01/2027 · Ganchos de la fase 2 de la ruta (canouro_ruta_especiales.gd). Con estos valores, el combate de siempre.
const TOPE_HUIDA := 6.0               ## s de vuelta andando hacia `huida`; pasados, se posa donde esté
var rugido_automatico := true         ## las vueltas pares rugen
var exp_caida := EXP_CAIDA            ## lo que dura la caída por una antorcha
var huida := -1                       ## antorcha exterior a la que va antes de posarse; -1 = ronda de siempre
var levantandose := false             ## ataca sin haberse levantado aún del suelo

class Bestia extends Guardian:
	signal fuego_absorbido(dir: Vector3)
	var dirigido := false
	var mult_golpe := 1.0        ## 22/12/2026: factor del golpe en curso (lo fija `al_recibir`)
	var al_recibir: Callable     ## 22/12/2026: opcional; recibe el Hechizo y devuelve el factor (canouro_ruta.gd). Vacío en Canouro.tscn

	func _animar() -> void:
		# La biblioteca del encuentro conduce el esqueleto. La IA sigue decidiendo la mirada.
		if not quieto and mirada.length_squared()>0.01:
			pj.mirar(mirada,0.038)
		anim_orden=""

	func bebe_materia(elemento: String) -> bool:
		return elemento == "fuego" and protegido()

	func golpe(h: Hechizo, dir: Vector3) -> void:
		if protegido() and Engine.has_meta("can_lab"):
			if Engine.get_meta("can_lab").impact(self,h,dir):
				return
		if protegido() and h != null and Materia.calienta(Materia.de(h)):
			if health > minimo and not muerto:
				fuego_absorbido.emit(dir)
			return
		# 22/12/2026: gancho de la ruta (CuevaCanouro): quien lo ponga decide cuánto vale ESTE golpe (canouro_ruta.gd, regla APRENDE). Sin gancho no cambia nada.
		if al_recibir.is_valid():
			mult_golpe = float(al_recibir.call(h))
		super.golpe(h,dir)

	func _elemento_letal() -> String:
		# La secuencia de derrota gestiona su propio material.
		return ""

	func _rango_ataque() -> float:
		return DISTANCIA_GARRA

	# El mismo proyectil de la prueba de magia hace 54 puntos con sus pulsos.
	# Conservar el reloj completo para poder encadenar varios impactos.
	const FACTOR_JEFE := 0.20
	func receive_damage(cantidad: float, nivel: int = 0) -> void:
		super.receive_damage(cantidad * FACTOR_JEFE * mult_golpe,nivel)

	func quemadura_muro(puntos: float) -> void:
		super.receive_damage(puntos / _cv2.mult_dano())
	func _ajustar_al_suelo(delta: float) -> void:
		# La altura del arco y la de la orilla las determina el encuentro.
		if not dirigido:
			super._ajustar_al_suelo(delta)
	func push(dir: Vector3, fuerza: float, suelo: bool = false, dano: float = -1.0, debil: bool = false) -> void:
		# Ni las explosiones ni los tics deben echar al jefe al río.
		pass

func _equipar_jefe(pj: Pj3D, jug: Jugador3D) -> Combate3D:
	var b := Bestia.new()
	b.set_meta("espera_retirada",DURACION_CAIDA+.38)
	b.minimo = LIMITE
	# Antes de equipar para que el esqueleto, los ojos, la niebla y la cápsula compartan escala.
	pj.set_escala(pj.scale.y * TAMANO_JEFE)
	pj.position = _pos(Vector2i(9,5))
	return Combate3D.equipar(pj, _m, jug, jug.lanz, b)

func _pos(c: Vector2i) -> Vector3:
	return Terreno3D.centro_de(c, Terreno3D.y_pies(c))

func _vestir_cueva() -> void:
	# Los cristales señalan la profundidad de las paredes. Solo las antorchas disipan el velo.
	var mineral := StandardMaterial3D.new()
	mineral.albedo_color = Color("4164a2")
	mineral.roughness = 0.32
	mineral.emission_enabled = true
	mineral.emission = Color("33619c")
	mineral.emission_energy_multiplier = 0.22
	var borde := [Vector2i(1,11),Vector2i(1,5),Vector2i(5,1),Vector2i(12,1),
		Vector2i(16,3),Vector2i(17,9),Vector2i(13,14),Vector2i(5,14)]
	for i in borde.size():
		var p := _pos(borde[i])
		var rebote := OmniLight3D.new()
		rebote.light_color = Color("649cfa") if i%2 else Color("6979ff")
		rebote.omni_range = 8.0
		rebote.omni_attenuation = 0.68
		rebote.light_energy = 1.65
		rebote.light_specular = 0.28
		_m.add_child(rebote)
		rebote.global_position = p + Vector3.UP*2.35
		var ruta := "res://arte/lostcave/mallas_res/lost_crystal_blue_%s.res" % ("b" if i%2 else "a")
		if ResourceLoader.exists(ruta):
			var cristal := MeshInstance3D.new()
			cristal.mesh = load(ruta)
			cristal.material_override = mineral
			cristal.scale = Vector3.ONE * (1.28 if i%2 else 0.88)
			cristal.rotation.y = 1.9*i
			_m.add_child(cristal)
			cristal.global_position = p
	var env := _m.get("_env") as Environment
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("04050c")
	env.fog_sky_affect = 0.0
	env.fog_enabled = true
	env.fog_light_color = Color("344872")
	env.fog_density = 0.005
	env.fog_light_energy = 0.38
	# La barra superior ya informa de la vida. Evitar que la barra pequeña revele la posición.
	# 22/12/2026: sin jefe (la cueva con el Canouro ya vencido, canouro_ruta.gd) solo se viste la cueva.
	if jefe != null:
		for pieza in [jefe._barra_fondo,jefe._barra_vida,jefe._barra_perdida,jefe._marca_debil]:
			if pieza is VisualInstance3D:
				pieza.layers = 0

func _despertar() -> void:
	# La presentación da paso a la IA cuando vuelve la cámara A.
	despierto=false

func _clip(clip: String, bloqueo: float, _vel: float=1., _bucle: bool=false) -> bool:
	if clip==CLIP_ZARPAZO:
		actuacion.atacar_cerca(AVISO/0.53,_garra_final)
	elif clip==CLIP_DESLUMBRADO and fase==1:
		actuacion.gesto(6,maxf(0.5,bloqueo))
	else:
		return false
	return true

func _preparar() -> void:
	super._preparar()
	_hud.position.y=137
	_m.add_child(remolino)
	_m.add_child(trazado)
	_jug.lanz.set_meta("flechas_sobre_rio",true)
	distancia_garra = DISTANCIA_GARRA
	alcance_garra = Tamano.de_antes(2.50)                   # el morro del mordisco llega a 2,38 u a ×1,7 y a 2,66 a ×1,9
	ancho_garra = 1.20
	var capsula := jefe._col.shape as CapsuleShape3D
	capsula.radius = minf(0.88,jefe.altura * 0.5)
	jefe._col.position.y = capsula.height * 0.5
	_ultimo_suelo = _jug.position
	# Deshacer el encuadre cenital heredado del primer prototipo. A conserva el giro y la rueda.
	_m.set("cp_cielo",false)
	_m.call("fijar_modo",Camara.Modo.A,Camara.PRESET_A_ENTRADA)
	_vestir_cueva()
	_foco = Node3D.new()
	_m.add_child(_foco)
	_foco.global_position = _jug.global_position
	_m.call("camara_tambien_ver",_foco)
	_contraluz = OmniLight3D.new()
	_contraluz.light_color = Color("9c90ff")
	_contraluz.light_energy = 0.32
	_contraluz.omni_range = 4.1
	_contraluz.position = Vector3.UP*2.15
	jefe.pj.add_child(_contraluz)
	aspecto = Aspecto.new()
	_m.add_child(aspecto)
	aspecto.montar(jefe,_marcas)
	actuacion.montar(jefe)
	_m.add_child(guarida)
	guarida.preparar(self)
	(jefe as Bestia).fuego_absorbido.connect(_absorber_fuego)
	for c in ORILLA:
		for r in antorchas:
			if r.celda == c:
				exteriores.append(r)
				r.apagar_llama()
				halos[r].visible = false
				break
	for r in exteriores:
		antorchas.erase(r)
	assert(exteriores.size() == 7 and antorchas.size() == 4)


	_llenar_libro()
	_aro_objetivo = MeshInstance3D.new()
	var aro := TorusMesh.new()
	aro.inner_radius = 1.16
	aro.outer_radius = 1.30
	_aro_objetivo.mesh = aro
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(1.0,0.95,0.43)
	_aro_objetivo.material_override = mat
	_aro_objetivo.visible = false
	_m.add_child(_aro_objetivo)
	_cuenta_salto = _aro_objetivo.duplicate() as MeshInstance3D
	_cuenta_salto.material_override = mat.duplicate()
	_cuenta_salto.visible = false
	_m.add_child(_cuenta_salto)

## Dejar preparado el libro local, sin sustituir las páginas que ya tengan magia. 22/12/2026: separado de `_preparar` para que la cueva de la ruta (canouro_ruta.gd)
## lo deje vacío: allí se pelea con el libro de quien juega y nadie le escribe las respuestas.
func _llenar_libro() -> void:
	var l := _jug.lanz
	for i in mini(3, l.pages.size()):
		if l.pages[i].element != 0:
			continue
		l.select_page(i)
		l.place_element("fuego")
		for k in [2,3,3][i]:
			l.place_sigil(["flecha","linea_z","linea_x"][i])
	l.select_page(0)

func _absorber_fuego(dir: Vector3) -> void:
	if _fin or _tiempo_absorbe > 0.0 or paso in [Paso.BARRIDO,Paso.ROTURA,Paso.DERRAPE]:
		return
	_tiempo_absorbe = 0.38
	aspecto.absorber(dir)
	Impactos.velo(_m,jefe.global_position+Vector3.UP*Tamano.de_antes(1.03),aspecto.frente,true)
	_evento("absorcion")
	if fase==1 and jefe._ataque<=0.:actuacion.gesto(5,.67)

func _postura(dt: float) -> void:
	_tiempo_absorbe = maxf(0.0,_tiempo_absorbe-dt)
	var tension := 0.0
	var cansancio := 0.22 if fase==3 else 0.0
	var aire := 0.0
	if paso == Paso.APUNTA:
		tension = lerpf(0.20,0.64,1.-t/duracion)
	elif paso == Paso.FIJA_CARGA:
		tension = lerpf(0.64,1.,1.-t/duracion)
	elif paso == Paso.DERRAPE:
		aire = 0.0
		cansancio = 1.-t/duracion
	elif paso == Paso.FIJA:
		tension = 0.3 + 0.7 * smoothstep(0.0,1.0,1.0-t/duracion)
	elif paso == Paso.GARRA:
		tension = smoothstep(0.28,0.85,t)
	elif paso == Paso.AMAGO:
		tension = 0.55
	elif paso == Paso.SALTO:
		aire = sin(PI*t/VUELO)
	elif paso==Paso.TAMBALEO:
		cansancio = smoothstep(0.,0.55,t)
	elif paso in [Paso.CAIDO,Paso.ATURDIDO,Paso.FRENA] and not levantandose:
		cansancio = 1.0
	elif paso == Paso.PATRULLA:
		tension = 0.36
	var orgullo := 1.0 if fase==1 and not jefe._cv2.expuesto() else 0.0
	aspecto.actualizar(dt,tension,cansancio,aire,orgullo,fase)

func _dentro(p: Vector3) -> bool:
	var c := Terreno3D.celda_de(p)
	var d := c - CENTRO
	return Vector2(d.x / 5.5,d.y / 4.6).length() <= 1.0 and not Terreno3D.es_agua(c)

func _seguro(p: Vector3) -> Vector3:
	var centro := _pos(CENTRO)
	p.y = centro.y
	for k in 40:
		if _dentro(p) and not INTERIOR.has(Terreno3D.celda_de(p)):
			return p
		p = p.move_toward(centro,0.5)
	return centro

func _evento(nombre: String) -> void:
	cuenta[nombre] = int(cuenta.get(nombre,0)) + 1
	if especiales: especiales.evento_arena(nombre)
	PlayLog.event("canouro", {"fase":fase,"accion":nombre})

func _estado(nuevo: Paso, segundos: float, pista := "") -> void:
	_cuenta_salto.visible = false
	_aro_objetivo.scale = Vector3.ONE
	paso = nuevo
	duracion = segundos
	t = segundos
	_mensaje = pista
	jefe.moviendo = 0
	_aro_objetivo.visible = false

func _mirar(p: Vector3) -> void:
	var dir := p - jefe.position
	dir.y = 0
	if dir.length_squared() > 0.001:
		jefe.mirada = dir.normalized()

func _avanzar(p: Vector3, v: float, dt: float) -> bool:
	_mirar(p)
	jefe.moviendo = 2
	jefe._v_avance = v
	jefe.position = jefe.position.move_toward(p, v * dt)
	return jefe.position.distance_to(p) < 0.03

func _cancelar() -> void:
	jefe._cancelar_ataque()
	_doble = false
	if is_instance_valid(_aviso):
		_aviso.cancelar()
	_aviso = null
	_aro_objetivo.visible = false
	_cuenta_salto.visible = false

func _velo() -> void:
	jefe._cv2.niebla_estado = CanouroV2.Niebla.PUESTA
	jefe._cv2._t_niebla = 0.0
	jefe._niebla.rebrotar(0.35)
	jefe.quemando = 0.0
	jefe.interrupcion = 0.0
	jefe.stun_timer = 0.0
	jefe.anim_orden = ""
	jefe._t_anim = 0.0

func _exponer(seg: float) -> void:
	_cancelar()
	jefe._cv2.disipar()
	jefe._cv2._t_niebla = seg
	_duracion_luz = seg

	_flash(jefe.position,Color(0.66,0.85,1.0))

func _flash(p: Vector3, color := DORADO) -> void:
	var luz := OmniLight3D.new()
	luz.light_color = color
	luz.omni_range = 6.0
	luz.light_energy = 7.0
	_m.add_child(luz)
	luz.global_position = p + Vector3.UP * 1.6
	var tw := luz.create_tween()
	tw.tween_property(luz,"light_energy",0.0,0.48)
	tw.tween_callback(luz.queue_free)
	VfxPuzle3D.chispas(_m,p + Vector3.UP * 0.8,false,1.3)

func _oleada() -> void:
	Sfx3D.play(jefe,"jefe_rugido")
	var aro := MeshInstance3D.new()
	var m := TorusMesh.new()
	m.inner_radius = 0.9
	m.outer_radius = 1.0
	aro.mesh = m
	var mat := StandardMaterial3D.new()
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(0.57,0.38,0.89,0.62)
	aro.material_override = mat
	_m.add_child(aro)
	aro.global_position = jefe.position + Vector3.UP * 0.15
	var tw := aro.create_tween().set_parallel()
	tw.tween_property(aro,"scale",Vector3(16,2,16),1.0)
	tw.tween_property(mat,"albedo_color:a",0.0,1.0)
	tw.chain().tween_callback(aro.queue_free)

func _physics_process(dt: float) -> void:
	if _fin:
		_cerrar_derrota(dt)
		return
	if not is_instance_valid(_jug) and not terminada:
		super._physics_process(dt)
		return
	if not is_instance_valid(jefe) or jefe.muerto or _jug.muerto:
		_final()
		return
	if guarida.entrada and guarida.avanzar(self,dt):
		return
	# Limitar el desplazamiento del foco cuando el animal se aleja a la otra orilla.
	var atras := Vector3.BACK.rotated(Vector3.UP,deg_to_rad(_m.get("_yaw_vista")))
	var hacia := jefe.global_position - _jug.global_position
	var margen := smoothstep(0.0,5.0,hacia.dot(atras))
	_foco.global_position = _jug.global_position + hacia.limit_length(8.0) + atras * margen * 3.8
	var preparado := paso==Paso.FIJA
	var vuelo := paso==Paso.SALTO and _siguiente in [Paso.GARRA,Paso.CAIDO]
	var anticipa := paso==Paso.PATRULLA and _aro_objetivo.visible and _reloj > 1.6
	if not _panorama.is_empty():
		_m.set("encuadre_salto",_panorama)
	elif fase==2 and paso in [Paso.PATRULLA,Paso.AMAGO,Paso.RUGIDO] and not anticipa:
		var guia:=jefe.global_position
		_m.set("encuadre_salto",[guia,guia+Vector3.UP*3.4,guia+jefe.mirada*1.8])
	elif fase==2 and (preparado or anticipa or vuelo or _retirando):
		var origen := _orilla_emboscada if _retirando else (_desde if vuelo else jefe.position)
		_m.set("encuadre_salto",[origen,origen+Vector3.UP*3.1,exteriores[_indice].global_position,origen.lerp(_jug.position,0.5)+Vector3.UP*5.2])
	else:
		_m.set("encuadre_salto",[])
	remolino.mover(dt,jefe.global_position,1.0-t/PREPARAR_SALTO if preparado else -1.0)
	_postura(dt)
	# La retirada deja un borde frío. Al caer la guardia, la luz cálida baja hasta las patas.
	var vulnerable: bool = jefe._cv2.expuesto()
	var tono := Color("9c90ff") if fase == 1 else (Color("78c4ff") if fase == 2 else Color("ea8565"))
	var mezcla := 1.0-exp(-12.0*dt)
	_contraluz.light_color = _contraluz.light_color.lerp(Color("ffdc91") if vulnerable else tono,mezcla)
	_contraluz.position.y = lerpf(_contraluz.position.y,0.76 if vulnerable else (2.65 if preparado else 2.15),mezcla)
	_contraluz.light_energy = 0.85 if jefe._cv2.expuesto() else (2.3 if preparado else 1.18 if fase == 2 else 0.46)
	if not _panorama.is_empty():
		_contraluz.light_energy=4.2
		for mat in aspecto.pieles: mat.set_shader_parameter("orilla",1.65)
	if _dentro(_jug.position):
		_ultimo_suelo = _jug.position
	else:
		_jug.position = _ultimo_suelo
		_jug.pj.position = _ultimo_suelo
	_t_aviso = maxf(0.0,_t_aviso-dt)
	if fase == 1 and jefe.health > LIMITE + 0.001:
		_salto_corto -= dt
		if _impulso > 0.0:
			_impulso = maxf(0.0,_impulso-dt)
			jefe._salto_y = 0.0
		for r in exteriores:
			if r.is_lit:
				r.apagar_llama()
		super._physics_process(dt)
		if _tiempo_absorbe>0. and not jefe._cv2.expuesto():
			_hud.text="I. Arrogancia   ·   La niebla devora el fuego"
		if en_luz:
			Impactos.velo(_m,jefe.position+Vector3.UP*Tamano.de_antes(1.0),jefe.mirada,false)
			_flash(jefe.position,Color("d4afff"))
		if especiales and especiales.turno(dt):
			return
		actuacion.combatir(self,"INICIO","",dt)
		return
	if fase == 1:
		_acecho()
	elif fase == 2 and jefe.health <= UMBRAL_3 + 0.001:
		_furia()
	t = maxf(0.0,t - dt)
	_luces(dt)
	_motas(dt)
	_estela(dt)
	if especiales and especiales.turno(dt):
		_presentar(dt)
		return
	if paso == Paso.SALTO:
		_volar()
	elif fase == 2:
		_patrullar(dt)
	else:
		_embestir(dt)
	if not jefe.muerto:
		if fase==3:
			_senalar_carga()
		actuacion.combatir(self,Paso.keys()[paso],Paso.keys()[_siguiente],dt)
		if (paso==Paso.DERRAPE and actuacion.actual==25) or (paso==Paso.ATURDIDO and _quemado_por_muro and actuacion.actual==26):
			_pasos_laterales()
		_presentar(dt)

# C25 y C26 comparten una trayectoria de 30 fps. El cambio de estado cae en el fotograma 32.
func _pasos_laterales() -> void:
	var sk := jefe.pj._esqueleto()
	var f := actuacion.current_animation_position*30.+(20. if actuacion.actual==26 else -12.)
	if actuacion.actual==25:
		_base_pasos=jefe.global_position
	var x := .112*smoothstep(2.,15.,f)+.077*smoothstep(15.,32.,f)
	var destino := _base_pasos+sk.global_basis.x*x
	if _dentro(destino):
		jefe.global_position=destino
	while _apoyos<2 and f>=[12.,27.][_apoyos]:
		var pata := sk.find_bone("FrontLowerLeg.L" if _apoyos==0 else "FrontLowerLeg.R")
		var p := sk.to_global(sk.get_bone_global_pose(pata).origin)
		p.y=jefe.global_position.y
		VfxPuzle3D.polvo(_m,p,.34 if _apoyos==0 else .25)
		_apoyos+=1
		_evento("paso_lateral")

func _perseguir(dt: float, vel: float) -> bool:
	if especiales and especiales.action != "": return true
	if not _jug.muerto and _salto_corto <= 0.0 and _plano(jefe.position,_jug.position) > 7.0 and not jefe._cv2.expuesto():
		_impulso = 0.46
		_salto_corto = 7.0

		_evento("salto_corto")
	_paso_caza+=dt
	if _tiempo_absorbe>.04 and not jefe._cv2.expuesto() and jefe._ataque<=0.:
		jefe.moviendo=0
		_mirar(_jug.position)
		return true
	var ritmo:=.98+.15*sin(_paso_caza*4.4)+.14*(1.-smoothstep(2.2,5.,_plano(jefe.position,_jug.position)))
	return super._perseguir(dt,vel * (1.9 if _impulso > 0.0 else ritmo))

func _zarpazo() -> void:
	super._zarpazo()
	if is_instance_valid(jefe._aviso) and not actuacion.mordiendo:
		Impactos.garras(jefe._aviso,jefe.position,_frente,alcance_garra,ancho_garra,AVISO)

func _impacto() -> void:
	if not jefe.muerto and not terminada and not actuacion.mordiendo:
		VfxCanouro3D.zarpazo(_m,jefe.position+_frente*Tamano.de_antes(1.65)+Vector3.UP*Tamano.de_antes(1.15),_frente,Tamano.de_antes(1.5),0.32)
	super._impacto()

func _final() -> void:
	_fin = true
	_panorama.clear()
	if is_instance_valid(actuacion) and not _jug.muerto:
		actuacion.tocar(29,DURACION_CAIDA,.13)
		_foco.global_position=jefe.global_position
	else:
		_m.call("camara_dejar_de_ver",_foco)
	_m.set("encuadre_salto",[])
	remolino.hide()
	trazado.hide()
	_quemado_por_muro = false
	terminada = true
	paso = Paso.FINAL
	if is_instance_valid(jefe):
		_cancelar()
		jefe.quieto = true
		jefe._salto_y = 0.0
		if is_instance_valid(jefe._niebla):
			jefe._niebla.apagar()
	_segunda = false
	for tr in _rastro:
		if is_instance_valid(tr.nodo):
			tr.nodo.queue_free()
	_rastro.clear()
	if _jug.muerto: aspecto.acabar()
	presentacion.ocultar_barra()
	_hud.text = "" if not _jug.muerto else "El Canouro te ha vencido."
	_evento("fin")

func _cerrar_derrota(dt: float) -> void:
	if _jug.muerto or _fin_t>=4.:
		return
	_fin_t+=dt
	if is_instance_valid(actuacion) and actuacion.actual==29:
		actuacion.mover(dt)
		var p:=jefe.global_position
		_m.set("encuadre_salto",[p,p+Vector3.UP*2.35])
		if _fin_t>=.26 and _fin_t-dt<.26:
			Impactos.velo(_m,p+Vector3.UP*Tamano.de_antes(1.0),jefe.mirada,true)
		if _fin_t>=1.13 and _fin_t-dt<1.13:
			Impactos.velo(_m,p+Vector3.UP*Tamano.de_antes(1.0),jefe.mirada,false)
		if _fin_t>=2.55 and _fin_t-dt<2.55:
			VfxPuzle3D.polvo(_m,p,.86)
			_hud.text="El Canouro ha caído."
		for mat in aspecto.pieles:
			mat.set_shader_parameter("velo",.83*smoothstep(0.,.86,_fin_t)*(1.-smoothstep(.86,1.37,_fin_t)))
			mat.set_shader_parameter("fuego",0.)
			mat.set_shader_parameter("apagado",smoothstep(2.36,3.55,_fin_t))
		_contraluz.light_energy=1.6*(1.-smoothstep(2.45,3.6,_fin_t))
	if _fin_t>=4.:
		_m.set("encuadre_salto",[])
		_m.call("camara_dejar_de_ver",_foco)
		aspecto.acabar()
		_evento("fin_derrota")

func _presentar(dt: float) -> void:
	presentacion.fijar_vida(jefe.health / VIDA)
	var cv := jefe._cv2
	var titulo := "II. Acecho" if fase == 2 else "III. Desesperación"
	var msg := _mensaje
	if _tiempo_absorbe > 0.0 and paso not in [Paso.FIJA,Paso.APUNTA,Paso.FIJA_CARGA,Paso.CORRE,Paso.DERRAPE]:
		msg = "El velo absorbe el fuego"
	if cv.expuesto():
		msg = ("¡Quemado!   ·   Ataca con fuego   %.1f s" if _quemado_por_muro else "Sin velo   ·   Ataca con fuego   %.1f s") % cv._t_niebla
	if _quemado_por_muro and cv.expuesto() and t<1.10:
		msg = "En guardia · Aún vulnerable   %.1f s" % cv._t_niebla
	if fase == 3 and not sueltos.is_empty():
		var cantidad := Estado.i().cuenta(OBJETO_MOTE)
		if cantidad > 0 and not _mota_equipada:
			var hueco := Estado.i().rueda.find(OBJETO_MOTE)
			if hueco >= 0:
				Estado.i().elegir_hueco(hueco)
				_mota_equipada = true
		msg += "    G · Motas %d" % cantidad
	_hud.text = titulo + "   ·   " + msg
	var fr := clampf(cv._t_niebla / _duracion_luz,0.0,1.0) if cv.expuesto() else 0.0
	for mat in _marcas:
		mat.set_shader_parameter("restante",fr)
	var velo := jefe._niebla
	var densidad := velo.densidad * (0.50 if fase == 2 else 0.19)
	if paso == Paso.AMAGO:
		densidad = velo.densidad * 0.87
	elif paso == Paso.APUNTA:
		densidad = velo.densidad * lerpf(0.19,0.55,1.0-t/duracion)
	elif paso == Paso.FIJA_CARGA:
		densidad = velo.densidad * 0.55
	for em in velo.emisores:
		em.amount_ratio = densidad
	for capa in velo.capas:
		capa.visible = densidad > 0.01 and fase == 2
	if fase == 3 and _anterior_densidad != velo.densidad:
		for k in velo.cuerpo.size():
			velo.cuerpo[k].material_override = velo._override_antes[k]
	_anterior_densidad = velo.densidad
	_t_respiro -= dt
	if _t_respiro <= 0.0 and fase == 3 and paso not in [Paso.ATURDIDO,Paso.TAMBALEO]:
		_t_respiro = 1.1 + 1.5 * jefe.health / UMBRAL_3
		Sfx3D.play(jefe,"verraco_carga",-17.0,1.15)
		VfxReaccion3D.ceniza(_m,jefe.position + Vector3.UP * Tamano.de_antes(0.7),0.58)

func _luz_cueva(intensidad: float) -> void:
	var farol := _m.get_node("LuzPortatilCueva")
	farol.ambiente_oscuro = intensidad
	farol.sol_oscuro = intensidad * 0.5
	farol._aplicar_vista()

func _acecho() -> void:
	fase = 2
	_luz_cueva(LUZ_ACECHO)
	jefe._salto_y = 0.0
	var b := jefe as Bestia
	b.dirigido = true
	b.minimo = UMBRAL_3
	jefe.ia_propia = func(_dt: float, _vel: float) -> bool: return true
	_cancelar()
	_velo()
	_oleada()
	for r in antorchas:
		r.apagar_llama()
		r.papeles = PackedStringArray(["-fuente_fuego"])
		halos[r].visible = false
	agotadas.clear()


	_estado(Paso.RETIRADA,1.1,"El Canouro huye a la otra orilla")
	_mirar(_jug.position)

	_evento("acecho")

func _luces(dt: float) -> void:
	_rescoldos()
	for r in antorchas:
		if r.is_lit:
			r.apagar_llama()
		r.get_node("Rescoldo").visible = false
	for r in exteriores:
		if not r.is_lit:
			_encendidas.erase(r)
		elif fase != 2 or paso == Paso.RETIRADA:
			r.apagar_llama()
		elif not _encendidas.has(r):
			if _plano(r.global_position,_jug.position) > RANGO_LUZ:
				r.apagar_llama()
				if _t_aviso <= 0.0:
					_jug.lanz.avisar("Acércate a la orilla",DORADO)
					_t_aviso = 1.5
			else:
				_encendidas[r] = 3.2
				_flash(r.global_position)
				_destello(r)
		else:
			_encendidas[r] -= dt
			if _encendidas[r] <= 0.0:
				r.apagar_llama()
				_encendidas.erase(r)
		halos[r].visible = r.is_lit
		r.get_node("Rescoldo").visible = not r.is_lit and not rotas.has(r)
	for r in rotas:
		r.visible = false
		r.get_node("Rescoldo").visible = false

func _destello(r: Reactivo3D) -> void:
	if _plano(r.global_position,jefe.position) > DESTELLO:
		return
	if paso == Paso.FIJA:
		_cancelar()
		jefe._niebla.disipar(0.25)
		_evento("salto_cegado")
		_saltar(_seguro(jefe.position.lerp(_pos(CENTRO),0.56)),Paso.CAIDO)
	elif paso in [Paso.PATRULLA,Paso.AMAGO,Paso.RUGIDO] or levantandose:
		_exponer(2.6)
		_estado(Paso.CEGADO,2.6)
		_evento("cegado_exterior")

func _puesto(i: int) -> Vector3:
	# La bestia se prepara a un lado de la llama, sin tapar la línea de tiro.
	var radial := (_pos(ORILLA[i]) - _pos(CENTRO)).normalized()
	return _pos(ORILLA[i]) + radial.cross(Vector3.UP) * 2.15

func _cercana(p: Vector3) -> int:
	var mejor := 0
	for i in exteriores.size():
		if _plano(p,_puesto(i)) < _plano(p,_puesto(mejor)):
			mejor = i
	return mejor

func _saltar(destino: Vector3, al_caer: Paso) -> void:
	_desde = jefe.position
	_hasta = destino
	_siguiente = al_caer
	_estado(Paso.SALTO,VUELO,"¡Cegado!" if al_caer == Paso.CAIDO else "Salto")
	_mirar(destino)
	jefe.pj.mirar(jefe.mirada,0.10)

	_salpico = false

func _volar() -> void:
	var k := 1.0 - t / VUELO
	jefe.position = _desde.lerp(_hasta,k)
	jefe._salto_y = (clampf(_plano(_desde,_hasta)*0.20,1.75,4.0)-jefe.pj.scale.y*(0.24 if _siguiente in [Paso.GARRA,Paso.CAIDO] else 0.18)) * 4.0 * k * (1.0-k)
	if not _salpico and Terreno3D.es_agua(Terreno3D.celda_de(jefe.position)):
		_salpico = true
		VfxPuzle3D.salpicadura(_m,jefe.position,1.65)
		Sfx.play(self,"chapoteo")
	if t > 0.0:
		return
	jefe._salto_y = 0.0
	VfxPuzle3D.polvo(_m,_hasta,0.85)
	match _siguiente:
		Paso.PATRULLA:
			_nueva_vuelta()
		Paso.CAIDO:
			_exponer(exp_caida)
			_estado(Paso.CAIDO,exp_caida)

			_evento("caida")
		Paso.GARRA:
			if _plano(jefe.position,_jug.position) <= RADIO_CAIDA:
				_jug.recibir_dano(14.0,jefe.position)
			_estado(Paso.GARRA,0.85,"Impacto")
			_orilla_emboscada = _desde
			_retirando = true
			remolino.estallar(jefe.global_position)
			Sfx3D.play(jefe,"escudo_golpe",-2.0,0.68)

			_evento("golpe_suelo")
			_evento("emboscada")
		Paso.BARRIDO:
			_barrer()
		Paso.ROTURA:
			_estado(Paso.ROTURA,0.0,"Las antorchas liberan motas de luz")

func _nueva_vuelta() -> void:
	_retirando = false
	_velo()
	_turno += 1
	_reloj = 0.0
	_intento = false
	huida = -1
	if especiales: especiales.al_empezar_vuelta()
	_elegir_rumbo()
	_seguir()

func _seguir() -> void:
	_estado(Paso.PATRULLA,0.0,"Acércate al río y dispara a la antorcha cuando fije el salto")

func _toca_posarse() -> bool:
	return _reloj >= 2.85 and (huida < 0 or _indice == huida)

func _elegir_rumbo() -> void:
	if huida >= 0:
		if _indice != huida:
			_sentido = signi(huida-_indice)
			_indice += _sentido
		return
	if _indice <= 0:
		_sentido = 1
	if _indice >= exteriores.size()-1:
		_sentido = -1
	_indice += _sentido

func _patrullar(dt: float) -> void:
	match paso:
		Paso.RETIRADA:
			if t <= 0.0:
				_indice = _cercana(jefe.position)
				_saltar(_puesto(_indice),Paso.PATRULLA)
		Paso.PATRULLA:
			_reloj += dt
			if not _intento and _reloj >= 1.35:
				_intento = true
				if rugido_automatico and _turno % 2 == 0:
					_estado(Paso.RUGIDO,0.85,"El rugido apagará las llamas")
					_oleada()
				else:
					_estado(Paso.AMAGO,0.62,"El Canouro se agazapa…")

				return
			if huida >= 0 and _reloj >= TOPE_HUIDA:
				huida = -1
				_indice = _cercana(jefe.position)
			var destino := _puesto(_indice)
			if exteriores[_indice].is_lit and _plano(jefe.position,destino) < 5.2:
				huida = -1
				_sentido *= -1
				_elegir_rumbo()
				_aro_objetivo.visible = false
				_evento("desvio")
				return
			if _reloj > 1.6 and _reloj + _plano(jefe.position,destino)/7.8 >= 2.85 and (huida < 0 or _indice == huida):
				_aro_objetivo.global_position = exteriores[_indice].global_position + Vector3.UP*0.1
				_aro_objetivo.visible = true
				_aro_objetivo.material_override.albedo_color = Color(0.52,0.68,0.95)
				_mensaje = "Sigue el aro azul. Espera al destello dorado."
			if _avanzar(destino,7.8+1.36*sin(_reloj*4.2),dt):
				if _toca_posarse():
					_preparar_salto()
				else:
					_elegir_rumbo()
					if huida >= 0 and _indice == huida and _plano(jefe.position,_puesto(huida)) < 0.03:
						jefe.moviendo = 0
		Paso.RUGIDO, Paso.AMAGO:
			_mirar(_jug.position)
			if t <= 0.0:
				if paso == Paso.RUGIDO:
					for r in exteriores:
						r.apagar_llama()
				_seguir()
		Paso.CEGADO:
			if t <= 0.0:
				_velo()
				_sentido *= -1
				_indice = _cercana(jefe.position)
				huida = -1
				if especiales: especiales.al_empezar_vuelta()
				_elegir_rumbo()
				_seguir()
		Paso.FIJA:
			_anticipar_salto(dt)
			if t <= 0.0:
				_saltar(_hasta,Paso.GARRA)
		Paso.GARRA, Paso.CAIDO:
			if t <= 0.0:
				_velo()
				if paso == Paso.CAIDO and especiales and especiales.al_levantarse():
					return
				_saltar(_puesto(_indice),Paso.PATRULLA)

func _indicar_alcance() -> void:
	var lejos := _plano(exteriores[_indice].global_position,_jug.position) > RANGO_LUZ
	_mensaje = "Fuera de alcance · Acércate o esquiva" if lejos else "¡Dispara a la antorcha marcada!"
	_aro_objetivo.material_override.albedo_color = Color(1.0,0.38,0.24) if lejos else Color(1.0,0.95,0.43)

func _anticipar_salto(dt: float) -> void:
	_indicar_alcance()
	# El giro acompaña al cuello y mantiene el rumbo que se anunció al fijar la caída.
	jefe.pj.mirar(jefe.mirada,dt*0.78)
	var fr := clampf(t/PREPARAR_SALTO,0.0,1.0)
	var rojo := t <= IMPULSO_FINAL
	var pulso := 0.5+0.5*cos(t*TAU*(3.0 if rojo else 1.35))
	_aro_objetivo.scale = Vector3.ONE*(1.0+pulso*0.13)
	_cuenta_salto.scale = Vector3.ONE*(RADIO_CAIDA/1.30)*(0.12+0.88*fr)
	_cuenta_salto.material_override.albedo_color = Color(1.0,0.21,0.045) if rojo else Color(1.0,0.77,0.31)
	if rojo:
		_mensaje = "¡Va a saltar!   ·   Esquiva la caída"
		if not _ultimo_aviso:
			_ultimo_aviso = true
			VfxPuzle3D.polvo(_m,jefe.position-jefe.mirada*Tamano.de_antes(0.68),0.82)
			Sfx3D.play(jefe,"jefe_rugido",-3.0,1.12)
			_evento("impulso")
	else:
		_mensaje += "    %.1f s" % t

func _preparar_salto() -> void:
	_ultimo_aviso = false
	_estado(Paso.FIJA,PREPARAR_SALTO,"¡Dispara a la antorcha marcada!")
	_indicar_alcance()
	_hasta = _seguro(_jug.position)
	_mirar(_hasta)
	_cuenta_salto.global_position = _hasta+Vector3.UP*0.09
	_cuenta_salto.visible = true

	_aro_objetivo.global_position = exteriores[_indice].global_position + Vector3.UP * 0.12
	_aro_objetivo.visible = true
	_aviso = AvisoAtaque3D.circulo(_m,_hasta,RADIO_CAIDA,t+VUELO,jefe)
	Sfx3D.play(jefe,"verraco_carga")
	_evento("fija")

func _furia() -> void:
	fase = 3
	_cancelar()
	_velo()
	_estado(Paso.FURIA,1.34,"El Canouro se vuelve contra la luz")
	_panorama=[_pos(CENTRO)]
	for r in exteriores:
		_panorama.append(r.global_position+Vector3.UP*1.6)
		_panorama.append(r.global_position)
	_mirar(_jug.position)
	_evento("furia")

func _iniciar_barrido() -> void:
	_indice = _cercana(jefe.position)
	# Comenzar por el extremo más próximo y recorrer una vez la U entera.
	_indice = 0 if _indice <= 3 else 6
	_sentido = 1 if _indice == 0 else -1
	_saltar(_puesto(_indice),Paso.BARRIDO)

func _barrer() -> void:
	_estado(Paso.BARRIDO,0.0,"El Canouro rompe las antorchas")
	_cola_rotura.assign(exteriores)
	if _sentido < 0:
		_cola_rotura.reverse()

func _romper(r: Reactivo3D) -> void:
	actuacion.gesto(18,.38)
	_reposo_rotura=.145
	Impactos.brasas(_m,r.global_position,jefe.mirada)
	r.apagar_llama()
	rotas[r] = true
	r.papeles = PackedStringArray(["-fuente_fuego"])
	r.remove_from_group("reactivo3d")
	r.visible = false
	halos[r].visible = false
	for cuerpo in r.find_children("*","CollisionShape3D",true,false):
		cuerpo.set_deferred("disabled",true)
	r.collision_layer = 0
	r.collision_mask = 0
	VfxPuzle3D.polvo(_m,r.global_position,1.5)
	Sfx3D.play(r,"escudo_golpe")
	_flash(r.global_position)
	_evento("rotura")
	_luz_cueva(lerpf(LUZ_ACECHO,0.085,rotas.size()/11.0))
	# Fragmentos de carbón, sin colisión, marcan dónde vuelven a salir las motas.
	for k in 4:
		var escombro := MeshInstance3D.new()
		var piedra := BoxMesh.new()
		piedra.size = Vector3(0.32,0.19,0.42)
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color("443441")
		escombro.mesh = piedra
		escombro.material_override = mat
		_m.add_child(escombro)
		escombro.global_position = r.global_position + Vector3.RIGHT.rotated(Vector3.UP,k*1.57) * 0.4
		escombro.rotation = Vector3(0.2,k*1.2,0.4)
	if antorchas.has(r):
		sueltos.append({"celda":r.celda,"nodo":_poner_mote(r.celda),"t":0.0})

func _destruir(dt: float) -> void:
	var r := _cola_rotura.front() as Reactivo3D
	if _reposo_rotura>0.:
		_reposo_rotura-=dt
		return
	if not _avanzar(r.global_position,15.4,dt):
		return
	_romper(r)
	_cola_rotura.pop_front()
	if not _cola_rotura.is_empty():
		return
	if paso == Paso.BARRIDO:
		for c in INTERIOR:
			for interior in antorchas:
				if interior.celda == c:
					_cola_rotura.append(interior)
		# Empezar por la esquina cercana, sin cruzar el claro en diagonal.
		if _sentido > 0:
			_cola_rotura.reverse()
			_cola_rotura.push_back(_cola_rotura.pop_front())
		else:
			_cola_rotura.push_front(_cola_rotura.pop_back())
		_saltar(_cola_rotura[0].global_position,Paso.ROTURA)
	else:


		_panorama.clear()
		_estado(Paso.RESUELLO,.95,"Recoge las motas de luz")
		_mirar(_jug.position)

func _poner_mote(c: Vector2i) -> BotinObjeto3D:
	var n:=super._poner_mote(c)
	if is_instance_valid(n): Impactos.mota(n)
	return n

func _motas(dt: float) -> void:
	for s in sueltos:
		if not is_instance_valid(s.nodo):
			s.t += dt
			if s.t >= 9.0:
				s.nodo = _poner_mote(s.celda)
				s.t = 0.0
	for i in range(motes.size()-1,-1,-1):
		var m: Dictionary = motes[i]
		m.t -= dt
		if m.t <= 0.0:
			motes.remove_at(i)
		elif fase == 3 and paso in [Paso.DISTANCIA,Paso.APUNTA,Paso.FIJA_CARGA,Paso.CORRE,Paso.FRENA] and _plano(jefe.position,m.p) <= RADIO_MOTE:
			motes.remove_at(i)
			if is_instance_valid(m.get("obj")):
				m.obj.queue_free()
			_segunda = false
			_exponer(EXP_MOTA)
			Impactos.velo(_m,jefe.position+Vector3.UP*Tamano.de_antes(1.0),jefe.mirada,false)
			_flash(jefe.position+Vector3.UP,Color("fff1a6"))
			_estado(Paso.ATURDIDO,EXP_MOTA)
			_evento("mota")

func _al_caer_mote(_res: Dictionary, l: Lanzable3D) -> void:
	motes.append({"p":l.hasta,"t":MOTE_S,"obj":l})
	_vestir_mote.call_deferred(l)

func _alejar() -> void:
	_quemado_por_muro = false
	_velo()
	_segunda = false
	_carga += 1
	_variante = 3 if jefe.health <= VIDA * 0.14 else (_carga-1) % 3
	var lejos := jefe.position - _jug.position
	if lejos.length() < 0.2:
		lejos = Vector3.FORWARD
	_hasta = _seguro(_jug.position + lejos.normalized()*9.0)
	if _plano(_hasta,_jug.position) < 6.0:
		_hasta = _seguro(_jug.position - lejos.normalized()*10.0)
	_estado(Paso.DISTANCIA,2.4,"Recoge motas en los restos o prepara el muro")

func _mostrar_quemadura() -> void:
	var cae := paso==Paso.DERRAPE
	var herido := paso==Paso.ATURDIDO and _quemado_por_muro
	var k := 1.-t/duracion if cae else 0.
	var seg := duracion-t if cae else 0.
	if cae or herido:
		var intensidad := lerpf(0.19,0.69,smoothstep(0.05,0.40,seg)) if cae else (0.50+0.50*t/EXP_MURO)*smoothstep(0.,0.62,t)
		trazado.arder(jefe.global_position,_frente,aspecto.pose.lomo if aspecto.pose!=null else PackedVector3Array(),intensidad)
	elif trazado.rescoldo.light_energy>0.:
		trazado.arder(jefe.global_position,_frente,PackedVector3Array(),0.)

func _senalar_carga() -> void:
	_mostrar_quemadura()
	if paso == Paso.APUNTA:
		trazado.marcar(jefe.position,_fin_carga(jefe.position,jefe.mirada),RADIO_CARGA,false,1.-t/duracion,0.)
		_contraluz.light_energy = 1.4
	elif paso == Paso.FIJA_CARGA:
		var pulso := smoothstep(0.,AVISO_CARGA,AVISO_CARGA-t)
		trazado.marcar(_desde,_hasta,RADIO_CARGA,true,1.-t/duracion,pulso)
		_contraluz.light_energy = 2.+pulso*5.
		_mensaje = "¡Esquiva de lado!" if t<=AVISO_CARGA else "Rumbo fijo · Levanta el muro   %.1f s" % t
		if not _aviso_carga and t<=AVISO_CARGA:
			_aviso_carga = true
			_evento("aviso_carga")
			Sfx3D.play(jefe,"verraco_carga",-3.0,1.3)
			VfxPuzle3D.polvo(_m,_desde-_frente*Tamano.de_antes(0.85),0.75)
	else:
		trazado.guia.hide()

func _apuntar() -> void:
	_estado(Paso.APUNTA,0.9 if _segunda else 1.4,"¡Segunda carga!" if _segunda else "Te sigue · Prepara el muro")

	Sfx3D.play(jefe,"verraco_carga")
	VfxPuzle3D.polvo(_m,jefe.position,0.85)

func _fin_carga(origen: Vector3,dir: Vector3) -> Vector3:
	var fin := origen
	for k in 120:
		var p := fin + dir*0.2
		if not _dentro(p):
			break
		fin = p
		if _variante == 2 and _plano(fin,_jug.position)<0.9:
			break
	return fin

func _fijar() -> void:
	_mirar(_jug.position)
	_frente = jefe.mirada
	_desde = jefe.position
	_hasta = _fin_carga(_desde,_frente)
	_aviso_carga = false
	_estado(Paso.FIJA_CARGA,1.8 if not _segunda else 1.1,"¡Muro de fuego y esquiva lateral!")
	_aviso = AvisoAtaque3D.rectangulo(_m,_desde,_frente,maxf(0.1,_plano(_hasta,_desde)),RADIO_CARGA,t,jefe,0.0)

	_evento("rumbo_fijo")

func _muros() -> Dictionary:
	# La misma identificación de muros vivos que en ElementalJefe. Excluir braseros y suelo ardiendo.
	var celdas := {}
	for z in _jug.lanz._zonas_v2:
		if is_instance_valid(z) and not z.is_queued_for_deletion() and z.elemento == "fuego" and z.get_meta("muro_geo",false) and z.vida > 0.0 and not z.ajena:
			celdas.merge(z.celdas)
	for s in _jug.lanz._solideces_v2:
		if is_instance_valid(s) and not s.is_queued_for_deletion() and s.elemento == "fuego" and not s.retraida():
			celdas.merge(s.celdas)
	return celdas

func _embestir(dt: float) -> void:
	match paso:
		Paso.FURIA:
			if t<=.93 and t+dt>.93:
				_oleada()
				Impactos.velo(_m,jefe.position+Vector3.UP*Tamano.de_antes(1.0),jefe.mirada,false)
			if t<=0.: _iniciar_barrido()
		Paso.RESUELLO:
			_mirar(_jug.position)
			if t<=0.:
				(jefe as Bestia).minimo=0.
				_alejar()
		Paso.BARRIDO,Paso.ROTURA:
			_destruir(dt)
		Paso.DISTANCIA:
			if _avanzar(_hasta,7.0,dt) or t <= 0.0:
				if _plano(jefe.position,_jug.position) < 5.0 and t > 0.5:
					var opuesto := (_pos(CENTRO) - _jug.position).normalized()
					if opuesto.length() < 0.1:
						opuesto = Vector3.FORWARD
					_hasta = _seguro(_jug.position + opuesto*9.0)
				else:
					_apuntar()
		Paso.APUNTA:
			_mirar(_jug.position)
			jefe.pj.mirar(jefe.mirada,dt)
			if t <= 0.0:
				_fijar()
		Paso.FIJA_CARGA:
			jefe.pj.mirar(_frente,dt)
			if t <= 0.0:
				_golpeado = false
				_marca_estela = jefe.position
				_estado(Paso.CORRE,2.0,"¡Esquiva!")
				_evento("carga_%d" % _variante)
		Paso.CORRE:
			_correr(dt)
		Paso.FRENA:
			if not _garra_final:
				var freno:=clampf((duracion-t)/.52,0.,1.)
				jefe.position=_freno.lerp(_fin_freno,1.-pow(1.-freno,3.))
				if _variante==1 and not _segunda and not _golpeado:
					var v:=_jug.position-jefe.position
					v.y=0.
					if v.length_squared()>.01:
						jefe.mirada=_frente.rotated(Vector3.UP,_frente.signed_angle_to(v.normalized(),Vector3.UP)*smoothstep(.2,1.,freno)*.72)
			if t <= 0.0:
				if _variante == 1 and not _segunda and not _golpeado:
					_segunda = true
					_apuntar()
					_evento("doble")
				else:
					_alejar()
		Paso.DERRAPE:
			var fr := 1.-t/duracion
			var seg := duracion-t
			var aire := clampf((seg-CONTACTO)/VUELO_GOLPE,0.,1.)
			var patina := clampf((seg-CONTACTO-VUELO_GOLPE)/.15,0.,1.)
			# Vuelo casi uniforme. La fricción entra al apoyar las patas delanteras.
			var avance := 0.12*smoothstep(0.,0.075,seg)*(1.-smoothstep(CONTACTO,0.28,seg))
			jefe.position = _desde.lerp(_hasta,0.84*aire*(1.18-0.18*aire)+0.16*(1.-pow(1.-patina,2.)))
			if _dentro(jefe.position+_frente*avance):
				jefe.position += _frente*avance
			if not _toco_suelo and aire>=1.:
				_toco_suelo = true
				_evento("apoyo_delantero")
				VfxPuzle3D.polvo(_m,jefe.position+_frente*Tamano.de_antes(0.64),0.48)
				Sfx3D.play(jefe,"escudo_golpe",-10.,0.85)
			for mat in aspecto.pieles:
				mat.set_shader_parameter("velo",1.-smoothstep(0.56,RECUPERACION_MURO,seg))
				mat.set_shader_parameter("impacto",jefe.position+Vector3.UP*Tamano.de_antes(lerpf(1.25,0.91,aire))+_frente*Tamano.de_antes(.54))
				var punzada := pow(sin(PI*clampf((seg-.035)/.23,0.,1.)),2.)+0.71*pow(sin(PI*clampf((seg-.30)/.26,0.,1.)),2.)
				mat.set_shader_parameter("fuego",0.17*sin(PI*fr)+0.56*punzada)
			if t <= 0.0:
				_base_pasos=jefe.global_position
				_quemado_por_muro = true
				_exponer(EXP_MURO)
				_estado(Paso.ATURDIDO,EXP_MURO)

				_evento("muro")
				(jefe as Bestia).quemadura_muro(FUEGO_MURO)
		Paso.ATURDIDO:
			if t <= 0.0:
				if _quemado_por_muro:
					_quemado_por_muro = false
					_velo()
					_estado(Paso.TAMBALEO,EQUILIBRIO,"Se tambalea · Prepara el muro")

					_evento("tambaleo")
				else:
					_alejar()
		Paso.TAMBALEO:
			_contraluz.light_energy = 1.7
			if t<=0.0:
				_alejar()

func _choca_muro() -> bool:
	var choque := false
	var celda := Terreno3D.celda_de(jefe.position)
	for zona in _jug.lanz._zonas_v2:
		if not is_instance_valid(zona) or zona.is_queued_for_deletion() or zona.ajena or zona.vida<=0. or zona.elemento!="fuego" or not zona.get_meta("muro_geo",false):
			continue
		if not zona.toca_muro(jefe.position+_frente*Tamano.de_antes(1.41),0.42,jefe.altura):
			continue
		zona.vida = 0.
		choque = true
		# La representación del hechizo tiene su propio reloj. Retirar solo la pared alcanzada.
		if zona.muro!=null:
			for efecto in _jug.lanz.mundo.get_children():
				if efecto is FuegoToy and efecto.figura==FuegoToy.Figura.MURO and _plano(efecto.global_position,zona.muro.centro)<0.35:
					# El velo ya genera humo en el impacto. Evitar la segunda columna del muro.
					var humo := efecto.find_child("HumoFinal",true,false)
					if humo!=null:
						humo.name = "HumoAbsorbido"
					var cede := efecto.create_tween()
					cede.tween_property(efecto,"scale:y",0.30,0.17).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
					efecto.morir()
	for solido in _jug.lanz._solideces_v2:
		if is_instance_valid(solido) and not solido.is_queued_for_deletion() and solido.elemento=="fuego" and not solido.retraida() and solido.celdas.has(celda):
			solido.golpe(solido.aguante)
			choque = true
	return choque

func _correr(dt: float) -> void:
	var vel := 16.0 if _variante == 3 else 13.0
	vel *= lerpf(0.52,1.0,smoothstep(0.,0.22,duracion-t))
	var n := maxi(1,ceili(vel*dt/0.28))
	for k in n:
		var llegado := _avanzar(_hasta,vel,dt/n)
		if _plano(jefe.position,_desde) >= 1.0 and _choca_muro():
			# El impulso del muro lo devuelve por tierra firme con una ligera desviación lateral.
			_desde = jefe.position
			_hasta = _desde
			var expulsion := (-_frente+Vector3.UP.cross(_frente)*0.33).normalized()
			for i in 16:
				var p := _hasta+expulsion*0.116
				if not _dentro(p):
					break
				_hasta = p
			_apoyos=0
			_toco_suelo = false
			_estado(Paso.DERRAPE,RECUPERACION_MURO,"¡El muro rompe el velo!")
			_tiempo_absorbe = 0.0
			_evento("impacto_muro")

			var contacto := _desde+_frente*Tamano.de_antes(1.70)
			trazado.estallar(contacto,_frente)
			Sfx3D.play(jefe,"escudo_golpe",-1.,0.74)
			jefe._niebla.disipar(0.43)
			_flash(contacto,Color("ff7826"))
			_segunda = false
			return
		if not _golpeado and _plano(jefe.position,_jug.position) <= RADIO_CARGA:
			_golpeado = true
			_jug.recibir_dano(21.0 if _variante == 3 else 16.0,jefe.position)
		if _variante == 3 and _plano(jefe.position,_marca_estela) >= 1.1:
			_marca_estela = jefe.position
			var em := NieblaCanouro3D.crear_emisor(1.25,18)
			em.draw_pass_1.material = aspecto.vapor
			_m.add_child(em)
			em.global_position = jefe.position + Vector3.UP*0.15
			Impactos.estela(em,_frente)
			_rastro.append({"nodo":em,"t":2.4,"activo":true})
			if especiales: especiales.estela(_rastro.back())
		if llegado or t <= 0.0:
			VfxPuzle3D.polvo(_m,jefe.position,1.2)
			_garra_final=false
			_freno=jefe.position
			_fin_freno=_freno
			for i in 6:
				var punto:=_fin_freno+_frente*.14
				if not _dentro(punto): break
				_fin_freno=punto
			_estado(Paso.FRENA,0.68,"¡Va a girar!" if _variante==1 and not _segunda and not _golpeado else "El Canouro recupera el equilibrio")
			if _variante == 2 and _plano(jefe.position,_jug.position) < alcance_garra:
				_mirar(_jug.position)
				_garra_final=true
				_zarpazo()
				_mensaje="¡Mordisco! Esquiva de lado" if actuacion.mordiendo else "¡Zarpazo! Esquiva de lado"
				t = AVISO + 0.5
				duracion=t
				_evento("garra_final")
			return

func _estela(dt: float) -> void:
	for i in range(_rastro.size()-1,-1,-1):
		var tr: Dictionary = _rastro[i]
		tr.t -= dt
		if tr.t <= 0.0:
			tr.nodo.queue_free()
			_rastro.remove_at(i)
		elif tr.activo and tr.t < 2.0 and _plano(_jug.position,tr.nodo.global_position) < 0.78:
			_jug.recibir_dano(4.0,tr.nodo.global_position)
			tr.activo = false
