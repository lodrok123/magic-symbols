extends RefCounted
## Copia cinemática para el vuelo en seco. Usa la orden ya tomada, sin ejecutar
## la IA, sortear decisiones, cambiar rutas ni tocar el nodo del enemigo.
var actor: Combate3D
var mundo: Vector3
var _pos: Vector3
var _vel := Vector3.ZERO
var _empuje := Vector3.ZERO
var _patrulla := false
var _meta := Vector3.INF
var _rango := 0.0
var _retrocede := false
var _pausa := 0.0
var _reloj := 0.0
var _limo: LimoVisual3D
var _salto: LobernoSalto
var _origen := Vector3.ZERO
var _espera_salto := 0.0
var _resto_salto := 0.0
var _ruta: Array[Vector2i] = []
var mueve := false


func _init(g: Combate3D) -> void:
	actor = g
	mundo = g.global_position
	_pos = g.position
	_origen = mundo - _pos
	_pausa = g._hitstop
	_empuje = g._empuje
	mueve = _empuje.length() > 0.1
	if g.congelado > 0.0 or g.stun_timer > 0.0 or g.interrupcion > 0.0:
		return
	if g is Limo3D and is_instance_valid(g.cuerpo) and g.cuerpo.en_salto:
		_limo = g.cuerpo
		mueve = true
		return
	if g._salto != null and g._salto.activo():
		_salto = g._salto
		if _salto.fase == LobernoSalto.Fase.DESCANSO:
			return
		if _salto.fase == LobernoSalto.Fase.AGAZAPADO:
			_espera_salto = LobernoSalto.LOBERNO_SALTO_AVISO - _salto._t
		_resto_salto = _salto.largo - _salto.recorrido
		mueve = true
		return
	var tick := Engine.get_physics_frames()
	if g.tick_marcha != tick or g.quieto:
		return
	_vel = g.velocidad_marcha
	_vel.y = 0.0
	mueve = true
	_ruta = g._ruta.duplicate()
	_patrulla = g.tick_patrulla == tick and g._marcha == null and g._jefe_elem == null and _ruta.is_empty()
	if g.cebo_t > 0.0:
		_meta = g.cebo_pos
		_rango = Combate3D.CEBO_LLEGA * Terreno3D.casilla
	elif _patrulla:
		_vel = Vector3.RIGHT * g._direccion * g._v_avance
	elif g.estado == "persigue" and is_instance_valid(g.jugador) and g._marcha == null and g._cv2 == null:
		_meta = g.jugador.position
		_retrocede = g.arquero and g._arq_retrocede
		_rango = g._rango_ataque()
		if g.arquero:
			_rango = Combate3D.ARQUERO_MIN * Combate3D.ARQUERO_HISTERESIS if _retrocede else Combate3D.ARQUERO_ALCANCE
	elif g.estado == "vuelve":
		_meta = g.casa
		_rango = 0.25
	elif g.estado in ["oye","busca"]:
		_meta = g.pista_oido if g.estado == "oye" else g.ultima_pos
		_rango = 0.3


func avanzar(dt: float) -> void:
	if not mueve:
		return
	if _pausa > 0.0:
		_pausa -= dt
		return
	if _empuje.length() > 0.1:
		_paso(_empuje * dt,true)
		_empuje = _empuje.lerp(Vector3.ZERO,clampf(Combate3D.DECAIMIENTO_EMPUJE * dt,0.0,1.0))
	elif _limo != null:
		var u := clampf((_limo._te + _reloj - _limo._salto_prep) / LimoVisual3D.T_AIRE,0.0,1.0)
		var q := _limo._origen + _limo._dir * _limo._salto_dist * _limo.avance_salto(u)
		_pos.x = q.x
		_pos.z = q.z
		mueve = u < 1.0
	elif _salto != null:
		if _reloj >= _espera_salto:
			var tramo := minf(_resto_salto,_salto.largo * dt / maxf(LobernoSalto.LOBERNO_SALTO_VUELO,0.05))
			while tramo > 0.0001:
				var paso := minf(tramo,LobernoSalto.LOBERNO_SALTO_PASO)
				var q := _pos + _salto.dir * paso
				if not actor._puede_estar_desde(_pos,q):
					mueve = false
					break
				_pos = q
				tramo -= paso
				_resto_salto -= paso
			mueve = mueve and _resto_salto > 0.0001
	else:
		_andar(dt)
	var c := Terreno3D.celda_de(_pos)
	var suelo := Terreno3D.y_superficie(_pos) if Terreno3D.perfil_relieve.is_valid() else Terreno3D.y_pies(c)
	_pos.y = suelo if Terreno3D.altura_en(c) > 0 else move_toward(_pos.y,suelo,6.0 * dt)
	_reloj += dt
	mundo = _pos + _origen


func _andar(dt: float) -> void:
	if _vel.is_zero_approx():
		mueve = false
		return
	var destino := _meta
	var i := _ruta.find(Terreno3D.celda_de(_pos))
	var en_ruta := i >= 0 and i+1 < _ruta.size()
	if en_ruta:
		destino = Terreno3D.centro_de(_ruta[i+1])
	if destino != Vector3.INF:
		var d := destino - _pos
		d.y = 0.0
		if not en_ruta and (d.length() >= _rango if _retrocede else d.length() <= _rango):
			mueve = false
			return
		_vel = d.normalized() * _vel.length() * (-1.0 if _retrocede else 1.0)
	var avanza := _paso(_vel * dt,false)
	if _patrulla:
		if not avanza or absf(_pos.x - actor.casa.x) >= Combate3D.DISTANCIA_PATRULLA:
			_vel.x = -_vel.x
	elif not avanza:
		mueve = false


func _paso(paso: Vector3, empujado: bool) -> bool:
	for v: Vector3 in [paso,Vector3(paso.x,0,0),Vector3(0,0,paso.z)]:
		if v.length_squared() < 0.00000001:
			continue
		var q := _pos + v
		if actor._puede_estar_desde(_pos,q,empujado,not _ruta.is_empty()):
			_pos = q
			return true
	return false
