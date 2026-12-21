extends "res://laboratorios/lab_camara_perspectiva_3d.gd"
## La cámara A conserva giro, puntería y corrección de obstáculos.
var encuadre_salto: Array = []
var _apertura := 0.0
var _centro_salto := Vector3.ZERO
var _dist_salto := 0.0

func _jefe_en_encuadre(base: Vector3, pies: Vector3, dt: float, snap: bool) -> float:
	var normal := super._jefe_en_encuadre(base,pies,dt,snap)
	if cp_modo != Modo.A:
		return normal
	var activo := not encuadre_salto.is_empty()
	var k := 1.0 if snap else 1.0-exp(-dt*7.0)
	if activo:
		var h := Vector3.FORWARD.rotated(Vector3.UP,deg_to_rad(_yaw_vista))
		var el := deg_to_rad(cp_elev)
		var eje := Basis.looking_at(h*cos(el)-Vector3.UP*sin(el),Vector3.UP)
		var ty := tan(deg_to_rad(cp_fov+FOV_COMBATE*_combate_k)*0.5)
		var ventana := get_viewport().get_visible_rect().size
		var tx := ty * ventana.x / ventana.y
		var separacion: Vector3 = encuadre_salto[0]-pies
		var centro := pies.lerp(encuadre_salto[0],0.5-clampf(separacion.dot(h)*0.005,-0.10,0.10))+Vector3.UP*1.12
		if encuadre_salto.size()>4:
			centro=encuadre_salto[0]+Vector3.UP*.85
		var d := maxf(cp_dist*1.28,normal)
		# Límites del campo visual con margen para el HUD y el arco del salto.
		for punto in encuadre_salto + [pies,pies+Vector3.UP*1.6]:
			var p: Vector3 = eje.transposed()*(punto-centro)
			d = maxf(d,p.z+maxf((absf(p.x)+1.55)/(tx*0.86),(absf(p.y)+0.85)/(ty*0.73)))
		# Solo la derrota usa dos puntos. La panorámica mantiene la orientación de A.
		if encuadre_salto.size()==2:
			centro=encuadre_salto[0]+Vector3.UP*.95
			d=cp_dist*1.25
		var seguir := 1.0 if _apertura==0.0 else k
		_centro_salto = _centro_salto.lerp(centro,seguir)
		_dist_salto = lerpf(_dist_salto,d,seguir)
	_apertura = move_toward(_apertura,1.0 if activo else 0.0,dt*(1.9 if activo else 0.92))
	if _apertura<=0.0:
		return normal
	var peso := smoothstep(0.0,1.0,_apertura)
	_base_jefe = _base_jefe.lerp(_centro_salto-horizonte(),peso)
	return lerpf(normal,_dist_salto,peso)

func horizonte() -> Vector3:
	return Vector3.FORWARD.rotated(Vector3.UP,deg_to_rad(_yaw_vista))*_adelanto_encuadre(cp_elev+_elev_extra)
