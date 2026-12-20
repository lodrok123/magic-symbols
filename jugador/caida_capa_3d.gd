extends CapaMuelles3D
## Tres paños sobre la cadera. Las piezas cortas pivotan desde el pecho.
## Cada prenda usa una copia de la piel y conserva intacto su GLB.
var _panos := PackedInt32Array()
var _larga := false
var _retrato := false
var _ultimo := Transform3D.IDENTITY
var _fase := 0.0
var _inclinacion := Vector3.ZERO
var _vel_tela := Vector3.ZERO
var _base := Basis.IDENTITY
var _padre := -1

func montar(sk: Skeleton3D, mi: MeshInstance3D, larga: bool) -> void:
	_larga = larga
	_retrato = sk.has_meta("inspeccion_equipo")
	var piel := mi.skin.duplicate() as Skin
	var pecho := Equipo3D._hueso(sk,"Spine2")
	_padre = Equipo3D._hueso(sk,"Hips") if larga else pecho
	var columna := -1
	var ancla := -1
	for i in piel.get_bind_count():
		var h := sk.find_bone(piel.get_bind_name(i)) if piel.get_bind_name(i) != &"" else piel.get_bind_bone(i)
		if h == pecho:
			columna = i
		if h == _padre:
			ancla = i
	if ancla < 0 or columna < 0:
		push_error("La capa necesita los enlaces de pelvis y pecho")
		return
	var enlace := piel.get_bind_pose(ancla)
	_base = enlace.basis.orthonormalized()
	var inicio := piel.get_bind_count()
	for i in 3:
		var nombre := "vuelo_%s_%d" % ["largo" if larga else "corto",i]
		var h := sk.find_bone(nombre)
		if h < 0:
			h = sk.add_bone(nombre)
			sk.set_bone_parent(h,_padre)
			sk.set_bone_rest(h,Transform3D.IDENTITY)
		sk.reset_bone_pose(h)
		_panos.append(h)
		piel.add_named_bind(nombre,enlace)
	var m := ArrayMesh.new()
	var a := mi.mesh.surface_get_arrays(0)
	var pos: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var huesos: PackedInt32Array = a[Mesh.ARRAY_BONES]
	var pesos: PackedFloat32Array = a[Mesh.ARRAY_WEIGHTS]
	var paso := int(huesos.size()/pos.size())
	for i in pos.size():
		var p := pos[i]
		# La campana cae al soltar las manos. Conservar el hueco del grimorio.
		if larga:
			var caida := 1.0-smoothstep(0.58,1.04,p.y)
			var borde := caida*smoothstep(0.10,0.38,absf(p.x))
			pos[i].x *= 1.0-0.18*borde
			pos[i].y -= 0.043*borde
			pos[i].z -= 0.034*caida
		if _retrato:
			# Retirar el borde del lado del brazal de la trayectoria de la mano.
			# El broche, la costura del cuello y la capucha mantienen el encaje.
			var lateral := smoothstep(0.025,0.18,p.x)
			var frontal := smoothstep(-0.15,0.11,p.z)
			var libre := 1.0-smoothstep(1.055,1.23,p.y)
			var hombro := smoothstep(0.90,1.055,p.y)*(1.0-smoothstep(1.055,1.24,p.y))
			if larga:
				pos[i].z -= frontal*libre*(0.038+0.054*lateral)
				pos[i].x += lateral*frontal*libre*0.030
				pos[i].y += lateral*(0.5+0.5*frontal)*hombro*0.051
			else:
				pos[i].y += lateral*frontal*libre*0.055
		var f := i*paso
		if p.y >= 1.26:
			continue
		var lado := smoothstep(0.035,0.28 if larga else 0.20,absf(p.x))
		var vuelo := 1.0-smoothstep(0.83,1.18,p.y) if larga else 1.0-smoothstep(1.11,1.19,p.y)
		# La transición superior conserva la influencia de la capucha y hombros.
		var original := smoothstep(1.18 if larga else 1.19,1.26,p.y)
		if original > 0.0:
			# Fundir con todos los pesos originales en el cuello, sin saltos entre huesos.
			var minimo := f
			for j in paso:
				if pesos[f+j] < pesos[minimo]:
					minimo = f+j
			var total := 1.0-pesos[minimo]
			for j in paso:
				pesos[f+j] *= original/maxf(total,0.001)
			huesos[minimo] = columna
			pesos[minimo] = 1.0-original
			continue
		for j in paso:
			pesos[f+j] = 0.0
		huesos[f] = columna
		huesos[f+1] = inicio+1
		huesos[f+2] = inicio+(2 if p.x>0 else 0)
		pesos[f] = 1.0-vuelo
		pesos[f+1] = vuelo*(1.0-lado)
		pesos[f+2] = vuelo*lado
	a[Mesh.ARRAY_VERTEX] = pos
	a[Mesh.ARRAY_BONES] = huesos
	a[Mesh.ARRAY_WEIGHTS] = pesos
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a,[],{},Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS if paso==8 else 0)
	m.surface_set_material(0,mi.mesh.surface_get_material(0))
	m.surface_set_name(0,mi.mesh.surface_get_name(0))
	mi.skin = piel
	mi.mesh = m
	reset()

func _process_modification_with_delta(delta: float) -> void:
	var sk := get_skeleton()
	if sk == null or _panos.size()!=3 or delta<=0:
		return
	var actual := sk.global_transform.orthonormalized()
	var avance := actual.origin-_ultimo.origin
	if _reiniciar or avance.length()>0.55 or delta>0.15:
		_ultimo = actual
		avance = Vector3.ZERO
		_vel_tela = Vector3.ZERO
		_inclinacion = Vector3.ZERO
		_reiniciar = false
	var giro := _ultimo.basis.z.signed_angle_to(actual.basis.z,Vector3.UP)/delta
	_ultimo = actual
	var local := actual.basis.inverse()*avance/delta
	var dt := minf(0.05,delta)
	var rapidez := clampf(local.length()*0.32,0,1)
	_fase = fmod(_fase+dt*(2.1+rapidez*6.0),TAU)
	var meta := Vector3(0.035+0.32*rapidez+0.018*sin(_fase),-clampf(giro*0.077,-0.29,0.29),-clampf(local.x*0.07,-0.19,0.19)+0.02*sin(_fase*0.7))
	if _retrato:
		# Girar la figura en el visor no equivale a cambiar de dirección corriendo.
		meta.y = clampf(meta.y*0.32,-0.075,0.075)
		meta.z *= 0.55
	if not _larga:
		meta *= 0.38
	var omega := 9.5 if _larga else 15.0
	var pasos := ceili(dt*120.0)
	var h := dt/pasos
	for j in pasos:
		_vel_tela += ((meta-_inclinacion)*omega*omega-_vel_tela*1.65*omega)*h
		_inclinacion += _vel_tela*h
	for i in 3:
		var lado := float(i-1)
		var a := _inclinacion
		a.x += lado*a.y*0.23 + (0.012+0.04*rapidez)*sin(_fase+lado)
		a.z += lado*(0.012+absf(a.y)*0.17) if _larga else lado*0.015
		var rot := _base*Basis.from_euler(a)*_base.inverse()
		sk.set_bone_pose_rotation(_panos[i],rot.get_rotation_quaternion())


