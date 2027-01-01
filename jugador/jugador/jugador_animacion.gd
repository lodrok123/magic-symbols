# Jugador3D, capa 9 de 9: animación de cada fotograma: reacciones, salto y aterrizaje, clips de marcha y cadencia del andar.
extends "res://jugador/jugador/jugador_movimiento.gd"

func reaccionar(cual: String) -> void:
	if pj == null or not is_instance_valid(pj) or animacion_externa or nadando or not en_suelo or _mov_antes != Vector3.ZERO:
		return
	_t_reaccion = pj.reaccion_mid(cual)

func _animar(mov: Vector3, correr: bool, avance_pie: Vector3 = Vector3.ZERO, delta: float = 0.0) -> void:
	_n_animar += 1
	if animacion_externa:
		return
	if _t_roll > 0.0 or _t_beber > 0.0 or _t_gesto > 0.0 or _t_pegar > 0.0:
		return                                         # el clip de voltereta / beber / gesto ya está sonando
	if esta_aturdida():
		# 5/12: guardia rota: el clip `hit` que puso `Guardia.romper`. 16/12 (Kimodo): pasado el golpe, se tambalea aturdida en bucle (rol `aturdido`, si lo tiene).
		if guardia.t_aturdida < Guardia.ATURDIDA_S - ATURDIDA_GOLPE_S and pj.duracion("aturdido") > 0.0:
			pj.jugar("aturdido")
		return
	if _t_reaccion > 0.0:
		_t_reaccion = maxf(0.0, _t_reaccion - delta) if mov == Vector3.ZERO and en_suelo and pj.animacion_actual.begins_with("mid_") else 0.0
		if _t_reaccion > 0.0:
			return
	if carga != null and carga.animar(mov):
		return                                         # 4/11: cargando un objeto (andar a su ritmo, idle al lanzar o soltar)
	if apuntando_rapido and _t_lanzar <= 0.0 and _t_golpe <= 0.0 and lanz != null and lanz.modo_lanzar and not nadando and en_suelo:
		# A1: apuntando con 1/2/3 pulsada. Quieta: la pose de apuntar (libro en las manos); andando: el clip de andar (la mirada ya la lleva el Lanzador hacia el ratón). `jugar` no reinicia el clip que ya suena.
		# Andando el clip sigue el ritmo del mundo (a `TIEMPO_PAGINA` los pies no patinan); quieta la pose va a velocidad normal, como en `apuntar_lanzar`.
		pj.set_velocidad_animacion(1.0 if mov != Vector3.ZERO else 1.0 / maxf(Engine.time_scale, 0.1))
		if mov != Vector3.ZERO:
			pj.apuntar_andando(avance_pie, vel_suelo.length())
		elif _conjuro_ual:
			pj.apuntar_conjuro()                       # 25/11: quieta, el conjuro (entrar → mantener); no lo reinicia si ya suena
		else:
			pj.jugar(pj.rol_apuntar())                  # 9/12: con el libro, el conjuro de mantener; si no, leer
		return
	if _t_lanzar > 0.0 or _t_golpe > 0.0 or (lanz != null and lanz.modo_lanzar):
		return
	if nadando:
		_t_aire = 0.0
		_despego_saltando = false
		_t_aterrizaje = -1.0
		pj.jugar("swim")                               # swim_forward (rol "swim" de Pj3D); si no existe, walk
		if pj.animacion_actual != "swim":
			pj.jugar("walk")
		pj.set_velocidad_animacion(1.0 if mov != Vector3.ZERO else 0.4)
		return
	pj.set_velocidad_animacion(1.0)
	if _animar_salto(mov, delta):
		return                                         # 18/12: despegue, en el aire o aterrizando
	if _marcha_paso(mov, delta):
		_marcha_n = _n_animar
		return                                         # 15/12: manda un clip de frenada, media vuelta o arranque
	if mov == Vector3.ZERO:
		pj.jugar("idle")
	elif empujando and pj.duracion("empujar") > 0.0:
		pj.jugar("empujar")                            # empujando algo: el clip de empujar andando (bucle, sin avance)
		pj.set_velocidad_animacion(_vel_clip_empuje)    # 28/10: lento mientras carga, proporcional a lo que avanza el bloque después (sin patinar)
	else:
		pj.jugar("run" if correr else "walk")
		pj.set_velocidad_animacion(cadencia_marcha(vel_suelo.length(), _vel_correr if correr else _vel_andar))

## 18/12/2026: el salto (clips de UAL, roles salto_inicio / salto_aire / salto_caer de Pj3D). Devuelve true si este fotograma manda uno de ellos.
##   · Saltando con Espacio: el despegue una vez (Jump_Start a ×1,5, 0,89 s) y, si sigue en el aire, el bucle de Jump.
##   · Cayendo de un borde sin saltar: el bucle de Jump pasados T_AIRE_CAIDA s (bajar un bordillo no cambia de clip).
##   · Al tocar suelo tras un salto o una caída larga: el aterrizaje (Jump_Land recortado a 0,8 s, a ×1,6: 0,5 s); quieta entero, moviéndose solo T_ATERRIZAR_ANDANDO s.
## Un modelo sin estos clips sigue como antes: en el aire se queda con la pose que tenía.
func _animar_salto(mov: Vector3, delta: float) -> bool:
	if pj.duracion("salto_aire") <= 0.0:
		_t_aterrizaje = -1.0
		return not en_suelo
	if not en_suelo:
		_t_aterrizaje = -1.0
		_t_aire += delta
		if _despego_saltando and _t_aire < pj.duracion("salto_inicio"):
			pj.jugar("salto_inicio", true)
			return true
		if _despego_saltando or _t_aire >= T_AIRE_CAIDA:
			pj.jugar("salto_aire")
			return true
		return true                                    # primeras décimas de una caída: se queda con la pose que tenía
	if _t_aire > 0.0:
		if _despego_saltando or _t_aire >= T_AIRE_CAIDA:
			_t_aterrizaje = 0.0                        # acaba de tocar suelo
			_t_cae_corre = -1.0
		_t_aire = 0.0
		_despego_saltando = false
	if _t_aterrizaje < 0.0:
		return false
	_t_aterrizaje += delta
	if _t_cae_corre < 0.0:
		_t_cae_corre = pj.reaccion_mid("cae_corre") if mov != Vector3.ZERO and vel_suelo.length() > (_vel_andar + _vel_correr) * 0.5 else 0.0
	if _t_cae_corre > 0.0 and pj.animacion_actual == "mid_cae_corre" and mov != Vector3.ZERO:
		if _t_aterrizaje < _t_cae_corre:
			return true
		_t_aterrizaje = -1.0
		return false
	var tope: float = pj.duracion("salto_caer") if mov == Vector3.ZERO else T_ATERRIZAR_ANDANDO
	if _t_aterrizaje >= tope:
		_t_aterrizaje = -1.0
		return false
	pj.jugar("salto_caer", true)
	return true

## 15/12/2026: los clips de marcha (ver MARCHA_FRENADAS). Devuelve true si este fotograma manda uno de ellos (y entonces no se pide idle / andar / correr).
func _marcha_paso(mov: Vector3, delta: float) -> bool:
	var hay: bool = mov != Vector3.ZERO
	var habia: bool = _mov_antes != Vector3.ZERO
	var pivote: String = _marcha_va_a_pivotar(mov)
	_mov_antes = mov
	var gira: bool = hay and not MARCHA_VUELTA_CURVA and _marcha_va_a_girar(mov)
	if hay:
		_dir_marcha = mov
	var v: float = vel_suelo.length()
	_v_reciente = maxf(v, _v_reciente - 4.0 * delta)
	if pj == null or pj.id != "jugadora_intermedia" or not Pj3D.clips_marcha or empujando or Terreno3D.sobre_hielo(position):
		_marcha_tipo = ""
		return false
	var medio: float = (_vel_andar + _vel_correr) * 0.5
	if _marcha_tipo != "":
		if _marcha_n != _n_animar - 1:
			_marcha_tipo = ""                          # otro clip (voltereta, lanzar…) lo interrumpió
		else:
			_marcha_t += delta
			var fin: bool = _marcha_t >= _marcha_dur
			if _marcha_tipo.begins_with("frenar"):
				if not hay and not fin:
					return true
			elif _marcha_tipo.begins_with("arrancar"):
				if hay and not fin:
					return true
			elif hay:
				if not fin:
					_marcha_rumbo(mov)
					return true
				pj.poner_rumbo(atan2(mov.x, mov.z))
			_marcha_tipo = ""
	var tipo: String = ""
	if gira:
		tipo = "vuelta_correr" if _v_reciente > medio else "vuelta_andar"
	elif hay and pivote != "":
		tipo = pivote
	elif not hay and habia and MARCHA_FRENADAS and _v_reciente > 0.5 * _vel_andar:
		tipo = "frenar_correr" if _v_reciente > medio else "frenar_andar"
	elif hay and not habia and MARCHA_ARRANQUES and _v_reciente < 0.5 * _vel_andar:
		tipo = "arrancar_correr" if corriendo else "arrancar_andar"
	if tipo == "":
		return false
	var dur: float = pj.jugar_marcha(tipo)
	if dur <= 0.0:
		return false
	_marcha_tipo = tipo
	_marcha_t = 0.0
	_marcha_dur = dur
	if tipo.begins_with("vuelta"):
		_marcha_yaw0 = _rumbo_antes
		_v_reciente = 0.0                              # la vuelta ya está en marcha: no encadena otra hasta volver a coger velocidad
		_marcha_rumbo(mov)
	return true

## El rumbo del cuerpo durante la media vuelta: el de partida más lo que lleva girado el clip, a escala para acabar mirando hacia `mov` (gira siempre hacia el
## lado del clip, que no está espejado).
func _marcha_rumbo(mov: Vector3) -> void:
	var total: float = pj.giro_marcha(_marcha_tipo, 1.0)
	if absf(total) < 0.01:
		return
	var falta: float = angle_difference(_marcha_yaw0, atan2(mov.x, mov.z))
	if signf(falta) != signf(total) and absf(falta) > 0.01:
		falta -= TAU * signf(falta)
	pj.poner_rumbo(_marcha_yaw0 + pj.giro_marcha(_marcha_tipo, _marcha_t / maxf(_marcha_dur, 0.001)) * (falta / total))

## 15/12/2026: a cuántas veces su velocidad va el clip de andar o correr cuando el cuerpo se mueve a `v` u/s y el clip está hecho para `nominal` u/s.
## Estática para medirla sin escena.
static func cadencia_marcha(v: float, nominal: float) -> float:
	if not CADENCIA_POR_VELOCIDAD or nominal <= 0.0:
		return 1.0
	return clampf(v / nominal, CADENCIA_MIN, CADENCIA_MAX)
