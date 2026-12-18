extends Node3D

## Las uniones físicas forman árboles. La resonancia usa una red independiente.
const EstadoMaterial = preload("res://nucleo/materiales/estado_material.gd")
const Red = preload("res://nucleo/materiales/red_ambiental.gd")
const Geo = preload("res://objetos/mecanismos/geometria_mecanismos.gd")
const LIMITE := 165.0
const AGUA = preload("res://nucleo/water_rune.tres")
const HIELO = preload("res://nucleo/ice_rune.tres")
const FUEGO = preload("res://nucleo/fire_rune.tres")
const RAYO = preload("res://nucleo/lightning_rune.tres")
const RIGIDA := "unión"
const BISAGRA := "bisagra"
const RESONANCIA := "resonancia"
const VINCULO := "vínculo"
const INVERSION := "inversión"
const EQUILIBRIO := "equilibrio"
var origenes: Array[Vector3] = []
var red := Red.new()
var cuerpos: Array[RigidBody3D] = []
var formas: Array[BoxShape3D] = []
var superficies: Array[StandardMaterial3D] = []
var uniones := {}
var anclas: Array[int] = []
var mano: Array[int] = []
var elegido := 0
var marca := -1
var energia := 100.0
var mensaje := ""
var foco := Vector3(0,1.3,4)
var ultimo_coste := 0.0
var obstaculos: Array[AABB] = []

func agregar(id: String, volumen: float, tam: Vector3, pos: Vector3) -> int:
	if not tam.is_finite() or not pos.is_finite() or minf(tam.x,minf(tam.y,tam.z))<=0:
		return -1
	var estado := EstadoMaterial.new(id,volumen)
	var indice := red.agregar(estado)
	if indice<0:
		return -1
	var cuerpo := RigidBody3D.new()
	cuerpo.name = "Pieza%d" % (indice+1)
	cuerpo.mass = estado.masa()
	cuerpo.position = pos
	cuerpo.continuous_cd = true
	cuerpo.angular_damp = 2.5
	cuerpo.linear_damp = 0.5
	var forma := BoxShape3D.new()
	forma.size = tam
	var col := CollisionShape3D.new()
	col.shape = forma
	cuerpo.add_child(col)
	var mat := Geo.material(Color(String(Materia.Catalogo.DATOS[id].color)),id=="metal")
	Geo.caja(cuerpo,Vector3.ZERO,tam,mat)
	cuerpos.append(cuerpo)
	origenes.append(pos)
	formas.append(forma)
	superficies.append(mat)
	add_child(cuerpo)
	return indice

func fisica(tipo: String) -> bool:
	return tipo==RIGIDA or tipo==BISAGRA

func grupo(inicio: int) -> Array[int]:
	var lista: Array[int] = [inicio]
	var k := 0
	while k<lista.size():
		var i := lista[k]
		k += 1
		for par: Vector2i in uniones:
			if not fisica(uniones[par].tipo) or (par.x!=i and par.y!=i):
				continue
			var otro := par.y if par.x==i else par.x
			if otro not in lista:
				lista.append(otro)
	return lista

func masa(ids: Array[int]) -> float:
	var total := 0.0
	for i in ids:
		total += red.piezas[i].masa()
	return total

func centro(ids: Array[int]) -> Vector3:
	var suma := Vector3.ZERO
	for i in ids:
		suma += cuerpos[i].position*red.piezas[i].masa()
	return suma/maxf(masa(ids),0.001)

func coste(ids: Array[int]) -> float:
	return 0.8+masa(ids)*(0.018+0.006*centro(ids).distance_to(foco))

func fallo(texto: String) -> bool:
	mensaje = texto
	return false

func seleccionar(i: int) -> bool:
	if not mano.is_empty() or i<0 or i>=cuerpos.size():
		return fallo("Suelta el conjunto antes de cambiar de pieza.")
	elegido = i
	mensaje = "Seleccionada la pieza %d." % (i+1)
	return true

func marcar() -> void:
	marca = -1 if marca==elegido else elegido
	mensaje = "Marca retirada." if marca<0 else "Pieza %d marcada. Selecciona la segunda." % (marca+1)

func _caja(i: int,t: Transform3D) -> AABB:
	var tam := formas[i].size
	return t*AABB(-tam*0.5,tam)

func _contacto(a: int,b: int) -> bool:
	var ca := _caja(a,cuerpos[a].transform)
	var cb := _caja(b,cuerpos[b].transform)
	return ca.grow(0.09).intersects(cb)

func _montar(par: Vector2i) -> void:
	var datos: Dictionary = uniones[par]
	if not fisica(datos.tipo) or is_instance_valid(datos.nodo):
		return
	var a := cuerpos[par.x]
	var b := cuerpos[par.y]
	var n: Joint3D
	if datos.tipo==BISAGRA:
		var eje := HingeJoint3D.new()
		# La referencia original viaja con A. Recrear el nodo no debe
		# conceder otros 60 grados desde la postura recuperada.
		var marco: Basis = a.basis*datos.base
		var actual: Basis = b.basis*datos.reposo.inverse()
		var angulo := marco.x.signed_angle_to(actual.x,marco.z)
		eje.set_param(HingeJoint3D.PARAM_LIMIT_LOWER,-PI/3-angulo)
		eje.set_param(HingeJoint3D.PARAM_LIMIT_UPPER,PI/3-angulo)
		eje.set_flag(HingeJoint3D.FLAG_USE_LIMIT,true)
		n = eje
	else:
		var fija := Generic6DOFJoint3D.new()
		for bandera in [Generic6DOFJoint3D.FLAG_ENABLE_LINEAR_LIMIT,Generic6DOFJoint3D.FLAG_ENABLE_ANGULAR_LIMIT]:
			fija.set_flag_x(bandera,true)
			fija.set_flag_y(bandera,true)
			fija.set_flag_z(bandera,true)
		for parametro in [Generic6DOFJoint3D.PARAM_LINEAR_LOWER_LIMIT,Generic6DOFJoint3D.PARAM_LINEAR_UPPER_LIMIT,Generic6DOFJoint3D.PARAM_ANGULAR_LOWER_LIMIT,Generic6DOFJoint3D.PARAM_ANGULAR_UPPER_LIMIT]:
			fija.set_param_x(parametro,0)
			fija.set_param_y(parametro,0)
			fija.set_param_z(parametro,0)
		n = fija
	n.exclude_nodes_from_collision = true
	add_child(n)
	n.transform = a.transform*Transform3D(datos.base,datos.pivote)
	n.node_a = n.get_path_to(a)
	n.node_b = n.get_path_to(b)
	datos.nodo = n

func _desmontar(par: Vector2i) -> void:
	var datos: Dictionary = uniones[par]
	if is_instance_valid(datos.nodo):
		datos.nodo.free()
		datos.nodo = null

func unir(tipo: String) -> bool:
	if not mano.is_empty():
		return fallo("Suelta antes de enlazar.")
	if marca<0 or marca==elegido or marca>=cuerpos.size():
		return fallo("Marca una pieza con B y selecciona otra.")
	var par := Vector2i(mini(elegido,marca),maxi(elegido,marca))
	if uniones.has(par) or tipo not in [RIGIDA,BISAGRA,RESONANCIA,VINCULO,INVERSION,EQUILIBRIO]:
		return fallo("La pareja ya está enlazada o el símbolo no existe.")
	if fisica(tipo):
		if elegido in grupo(marca):
			return fallo("La unión cerraría un ciclo rígido.")
		if not _contacto(elegido,marca):
			return fallo("Acerca las caras de las dos piezas.")
		for i in grupo(elegido)+grupo(marca):
			if i in anclas:
				return fallo("Libera el anclaje antes de montar.")
	var a := cuerpos[par.x]
	var b := cuerpos[par.y]
	var contacto := (_caja(par.x,a.transform).get_center()+_caja(par.y,b.transform).get_center())*0.5
	if fisica(tipo):
		var ca := _caja(par.x,a.transform)
		var cb := _caja(par.y,b.transform)
		contacto = (ca.end.min(cb.end)+ca.position.max(cb.position))*0.5
	uniones[par] = {"tipo":tipo,"a0":a.position,"b0":b.position,"nodo":null,"base":a.basis.inverse(),"reposo":b.basis,"pivote":a.transform.affine_inverse()*contacto}
	_montar(par)
	if fisica(tipo) or tipo==RESONANCIA:
		red.conectar(par.x,par.y)
		red.resolver_corriente()
	mensaje = "%s entre %d y %d." % [tipo.capitalize(),par.x+1,par.y+1]
	marca = -1
	return true

func separar() -> void:
	if not mano.is_empty():
		soltar()
	for par: Vector2i in uniones.keys():
		if par.x!=elegido and par.y!=elegido:
			continue
		if marca>=0 and marca!=elegido and par.x!=marca and par.y!=marca:
			continue
		_desmontar(par)
		red.conectar(par.x,par.y,false)
		uniones.erase(par)
		cuerpos[par.x].sleeping = false
		cuerpos[par.y].sleeping = false
	marca = -1
	red.resolver_corriente()
	mensaje = "Enlaces de la selección retirados."

func anclar() -> bool:
	if not mano.is_empty():
		soltar()
	var c := cuerpos[elegido]
	if elegido in anclas:
		anclas.erase(elegido)
		c.freeze = false
		c.sleeping = false
		mensaje = "Anclaje liberado."
	else:
		for i in grupo(elegido):
			if i in anclas:
				return fallo("El conjunto ya tiene un anclaje.")
		anclas.append(elegido)
		c.linear_velocity = Vector3.ZERO
		c.angular_velocity = Vector3.ZERO
		c.freeze = true
		mensaje = "Pieza fijada al mundo."
	return true

func agarrar() -> bool:
	if not mano.is_empty():
		return false
	var ids := grupo(elegido)
	for i in ids:
		if i in anclas:
			return fallo("El conjunto está anclado.")
	if masa(ids)>LIMITE or energia<5:
		return fallo("Superas 165 kg o falta energía.")
	mano = ids
	for par: Vector2i in uniones:
		if par.x in mano:
			_desmontar(par)
	for i in mano:
		var c := cuerpos[i]
		c.linear_velocity = Vector3.ZERO
		c.angular_velocity = Vector3.ZERO
		c.freeze = true
	mensaje = "En suspensión. Q sube, E baja y F suelta."
	return true

func soltar() -> void:
	for i in mano:
		cuerpos[i].freeze = false
		cuerpos[i].sleeping = false
	for par: Vector2i in uniones:
		if par.x in mano:
			_montar(par)
	mano.clear()
	mensaje = "Conjunto liberado."

func mover(delta: Vector3, eje: Vector3 = Vector3.ZERO, angulo: float = 0.0) -> bool:
	if mano.is_empty() or not delta.is_finite() or not eje.is_finite() or not is_finite(angulo):
		return false
	if angulo!=0 and eje.is_zero_approx():
		return false
	var centro_giro := centro(mano)
	var pasos := maxi(1,ceili(maxf(delta.length()/0.08,absf(angulo)/0.045)))
	if pasos>256:
		return false
	var destinos := {}
	for k in range(1,pasos+1):
		var f := float(k)/pasos
		var giro := Basis.IDENTITY if angulo==0 else Basis(eje.normalized(),angulo*f)
		for i in mano:
			var c := cuerpos[i]
			var t := Transform3D((giro*c.basis).orthonormalized(),centro_giro+giro*(c.position-centro_giro)+delta*f)
			var caja := _caja(i,t).grow(-0.012)
			if caja.position.y< -0.02 or caja.end.y>5.5 or caja.position.x< -7 or caja.end.x>7 or caja.position.z< -4.5 or caja.end.z>4.5:
				return fallo("Límite del taller. Eleva la pieza antes de girar.")
			for limite in obstaculos:
				if caja.intersects(limite):
					return fallo("Trayecto ocupado.")
			for j in range(cuerpos.size()):
				if j not in mano and caja.intersects(_caja(j,cuerpos[j].transform).grow(-0.012)):
					return fallo("Hay otra pieza en el recorrido.")
			destinos[i] = t
	var gasto := coste(mano)*(delta.length()*0.14+absf(angulo)*0.18)
	if gasto>energia:
		return fallo("Energía insuficiente.")
	energia -= gasto
	for i in mano:
		cuerpos[i].transform = destinos[i]
	mensaje = "En suspensión. F para soltar."
	return true

func iman(repeler: bool) -> bool:
	if not mano.is_empty() or elegido in anclas or energia<4:
		return false
	var c := cuerpos[elegido]
	var d := foco-c.position
	var fuerza := red.piezas[elegido].fuerza_magnetica(d.length(),-1 if repeler else 1)
	if is_zero_approx(fuerza):
		return fallo("El imán requiere metal.")
	c.apply_central_impulse(d.normalized()*fuerza*4.0)
	energia -= 4
	mensaje = "Repulsión magnética." if repeler else "Atracción magnética."
	return true

func retornar() -> bool:
	if mano.is_empty():
		return fallo("Levanta la pieza antes del retorno.")
	return mover(origenes[elegido]-cuerpos[elegido].position)

func fuerza_equilibrio(a: RigidBody3D,b: RigidBody3D) -> float:
	var reducida := a.mass*b.mass/(a.mass+b.mass)
	var correccion := 24*(b.position.y-a.position.y)+6*(b.linear_velocity.y-a.linear_velocity.y)
	return reducida*clampf(correccion,-40,40)

func elemento(runa: RuneData) -> void:
	var p := red.piezas[elegido]
	if runa==RAYO:
		if elegido in red.fuentes:
			red.fuentes.erase(elegido)
		elif p.conductor():
			red.fuentes.append(elegido)
		else:
			mensaje = "La pieza seca no conduce."
			return
	else:
		if runa==FUEGO and p.id=="cristal":
			p.temperatura = 105
		else:
			p.aplicar(runa)
			if runa==FUEGO:
				p.temperatura = 180 if p.ardiendo else 90
			elif runa==HIELO:
				p.temperatura = -18
			else:
				p.temperatura = 18
	cuerpos[elegido].mass = p.masa()
	red.resolver_corriente()
	mensaje = "Estado actualizado."

func avanzar(dt: float) -> void:
	if dt<=0 or not is_finite(dt):
		return
	if mano.is_empty():
		energia = minf(100,energia+9*dt)
		ultimo_coste = 0
	else:
		ultimo_coste = coste(mano)
		energia = maxf(0,energia-ultimo_coste*dt)
		if energia<=0 or masa(mano)>LIMITE:
			soltar()
			mensaje = "Se agotó la energía o se superó la carga."
	for i in range(cuerpos.size()):
		red.piezas[i].posicion_ambiente = cuerpos[i].position
	red.avanzar(dt)
	actualizar_materiales()
	_transmitir(dt)

func actualizar_materiales() -> void:
	for i in range(cuerpos.size()):
		var p := red.piezas[i]
		if not is_equal_approx(cuerpos[i].mass,p.masa()):
			cuerpos[i].mass = p.masa()
		var base := Color(String(Materia.Catalogo.DATOS[p.id].color))
		superficies[i].albedo_color = Color("7dfaff") if p.helado else base.lerp(Color("184e91"),p.humedad*0.65).lerp(Color("ff5927"),clampf((p.temperatura-45)/130,0,1))
		superficies[i].emission_enabled = p.electrificada
		superficies[i].emission = Color("ffd333")

func _transmitir(dt: float) -> void:
	for par: Vector2i in uniones:
		var dato: Dictionary = uniones[par]
		if dato.tipo not in [VINCULO,INVERSION,EQUILIBRIO]:
			continue
		var a := cuerpos[par.x]
		var b := cuerpos[par.y]
		if dato.tipo==EQUILIBRIO:
			var j := Vector3.UP*fuerza_equilibrio(a,b)*dt
			if not a.freeze:
				a.apply_central_impulse(j)
			if not b.freeze:
				b.apply_central_impulse(-j)
			continue
		var signo := 1.0 if dato.tipo==VINCULO else -1.0
		var error: Vector3 = (b.position-dato.b0)-signo*(a.position-dato.a0)
		var impulso := (error*32.0+(b.linear_velocity-signo*a.linear_velocity)*7.0).limit_length(45)*dt
		if not a.freeze:
			a.apply_central_impulse(impulso*signo*a.mass)
		if not b.freeze:
			b.apply_central_impulse(-impulso*b.mass)
