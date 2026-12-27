@abstract
# Jugador3D, capa 6 de 9: lanzamiento de hechizos y sus bloqueos: si puede lanzar, apuntar, clip de lanzar y cast point, haz sostenido, cola cancelable y cierre del libro.
extends "res://jugador/jugador/jugador_dano.gd"

## C4: en el tiempo bruja se puede lanzar aunque aún esté rodando (lanzar corta la voltereta: `apuntar_en_marcha`, `bloquear`).
## Gamefeel (28/10): la congela `t` s (no se acorta si ya lo estaba más). Lo piden `Combate3D` (hitstop compartido de sus golpes) y `Sensacion3D.dano_recibido`.
func hitstop(t: float) -> void:
	if t > _t_hitstop and not muerto:
		_t_hitstop = t

## Gamefeel (28/10): ¿no puede lanzar solo por algo que acaba enseguida (rueda, golpea, encaja un golpe, el clip de lanzar)? Entonces `Lanzador3D` guarda la tecla de página
## un momento en vez de negarla.
func ocupada_un_momento() -> bool:
	return not muerto and (_t_roll > 0.0 or _t_pegar > 0.0 or _t_golpe > 0.0 or _lanzando or _t_hitstop > 0.0)

## 6/12 (tanda 1): ¿está en la COLA del lanzamiento, con el hechizo ya fuera y solo el remate del clip por delante? Entonces rodar, la guardia y andar la cortan.
func recuperando_lanzar() -> bool:
	return LIBRE_TRAS_LANZAR and _lanzando and _disparo_confirmado and not _lanzar_sostenido and not muerto and (lanz == null or (not lanz.conjurando and not lanz.modo_lanzar))

## 6/12 (tanda 1, decisión de Pablo): ¿hay un conjuro en marcha (hechizo aún sin salir) que la voltereta puede cancelar? (`Lanzador3D.cancelar_conjuro` devuelve tinta y recarga).
func conjuro_cancelable() -> bool:
	return Lanzador3D.CANCELA_CONJURO and _lanzando and not _lanzar_sostenido and not muerto and lanz != null and lanz.conjurando

## 6/12 (tanda 1): corta el clip de lanzar (lo mismo que hace `_process` cuando el clip acaba solo).
## 9/12: cierra el libro como el fin natural (clac + polvo de tinta). `motivo`: «movimiento» | «pagina» | «voltereta» | «guardia».
func cortar_lanzar(motivo: String = "") -> void:
	if not _lanzando:
		return
	PlayLog.event("cast_cancelado", {"motivo": motivo, "desde_disparo": snappedf(_t_cola_lanzar, 0.01), "t_restante": snappedf(_t_lanzar, 0.01)})
	_t_lanzar = 0.0
	_lanzando = false
	_lanzar_sostenido = false
	_cerrar_libro_cast()

## 10/12/2026 · HAZ SOSTENIDO (`Lanzador3D._avanzar_haz_sostenido`): por qué NO se puede seguir sosteniendo el haz. «» = se puede; «golpe» = la han herido; «bloqueo» = cualquier otra cosa que hoy impide lanzar
## (muerta, guardia, aturdida, voltereta, nadando, en el aire, bebiendo o pegando). Andar y rodar ya los impide el propio gesto sostenido (`_lanzando` + `_lanzar_sostenido`).
func motivo_corte_haz() -> String:
	if muerto:
		return "bloqueo"
	if _t_golpe > 0.0:
		return "golpe"
	if guardia_alzada() or esta_aturdida() or nadando or not en_suelo or _t_roll > 0.0 or _t_beber > 0.0 or _t_pegar > 0.0 or _t_gesto > 0.0:
		return "bloqueo"
	return ""

## 10/12 · HAZ SOSTENIDO: cada fotograma que se sostiene. La jugadora sigue con la mano al frente: quieta (`_lanzando` + gesto sostenido: no anda ni rueda) y con el gesto del haz congelado.
func mantener_haz_sostenido(dt: float) -> void:
	_lanzando = true
	_lanzar_sostenido = true
	_t_lanzar = maxf(_t_lanzar, 0.3)
	_t_cola_lanzar = 0.0
	pj.mantener_gesto_haz(dt)

## 10/12 · HAZ SOSTENIDO: al soltar o cortarse, el gesto aguanta lo que se sigue viendo el haz y se acaba solo.
func soltar_haz_sostenido(resto_s: float) -> void:
	_t_lanzar = maxf(_t_lanzar, resto_s)

func lleva_carga() -> bool:                    ## 4/11: con un objeto en las manos no se corre, salta, rueda, golpea ni lanza hechizos
	return carga != null and carga.ocupa_manos()

## 5/12 (guardia): ¿tiene la guardia levantada? (con ella no se lanza, golpea, corre, salta ni bebe).
func guardia_alzada() -> bool:
	return guardia != null and guardia.levantada

## 5/12 (guardia): ¿está ATURDIDA (le han roto la guardia)? Sin moverse, sin lanzar, sin rodar, sin guardia; vulnerable.
func esta_aturdida() -> bool:
	return guardia != null and guardia.t_aturdida > 0.0 and not muerto

func puede_lanzar() -> bool:
	return not muerto and not guardia_alzada() and not esta_aturdida() and not lleva_carga() and not nadando and en_suelo and mundo.get("_velo") == null and (_t_roll <= 0.0 or TiempoBruja.activa()) and _t_beber <= 0.0 and _t_gesto <= 0.0 and _t_pegar <= 0.0 \
			and not SomnolenciaMid.impide_lanzar(self)

func bloquear(b: bool) -> void:
	bloqueado = b
	_empuje = Vector3.ZERO
	if b:
		_t_roll = 0.0                             # C4: apuntar en el tiempo bruja corta la voltereta

func apuntar_en_marcha(b: bool) -> void:
	apuntando_rapido = b
	if b:
		_t_roll = 0.0                             # C4: apuntar en el tiempo bruja corta la voltereta

func apuntar_lanzar(elemento: String, _forma: String, ralentizado: float, conjuro_ual: bool = false, punto: String = "") -> void:
	# 6.2: mientras se apunta se SOSTIENE readandwrite en bucle (una forma vacía no está en ANIM_CAST: Pj3D usa "leer") y
	# las motas del elemento en la mano. El clip de la forma (`cast`) sale solo al soltar (lanzar_clip).
	_conjuro_ual = conjuro_ual
	if conjuro_ual:
		pj.apuntar_conjuro()
	else:
		pj.apuntar(punto, elemento)                # 6.11: libro en las manos + readandwrite sostenido (9/12: con el libro, el gesto de la variante de `punto`)
	pj.set_velocidad_animacion(1.0 / maxf(ralentizado, 0.1))

## 9/12 (cast fase A): `Lanzador3D._disparar` avisa de que el hechizo acaba de salir: desde aquí cuenta la ventana de la cola (`_t_cola_lanzar`).
func marcar_disparo() -> void:
	if not _lanzando or _disparo_confirmado:
		return
	_disparo_confirmado = true
	_t_cola_lanzar = 0.0
	hito_cast.emit(accion_cast, "disparo", 0.0)

func _avanzar_cola(delta: float) -> void:
	if not recuperando_lanzar():
		_t_cola_lanzar = 0.0
		return
	var previa := _t_cola_lanzar
	_t_cola_lanzar += delta
	# Seis ticks a 60 Hz pueden quedar unas ulp por debajo de 0,10.
	if previa < T_COLA_LANZAR and _t_cola_lanzar >= T_COLA_LANZAR - 0.0000001:
		_t_cola_lanzar = maxf(_t_cola_lanzar, T_COLA_LANZAR)
		hito_cast.emit(accion_cast, "permiso", _t_cola_lanzar)

## ¿Se puede cortar ya la cola andando o con otra página? (hechizo fuera, no es un gesto sostenido y han pasado T_COLA_LANZAR s de juego.)
func puede_cancelar_cast() -> bool:
	return recuperando_lanzar() and _t_cola_lanzar >= T_COLA_LANZAR

## `Lanzador3D.pulsar_pagina` lo llama cuando una página nueva va a entrar a apuntar: si el lanzamiento anterior ya se puede cortar, se corta (y la pulsación no se pierde: el lanzador sigue).
## Devuelve true si cortó.
func pulsacion_lanzar() -> bool:
	if puede_cancelar_cast():
		cortar_lanzar("pagina")
		return true
	return false

## 9/12 (cast fase A): el cierre del libro tras un lanzamiento REAL (fin natural o cortado; no al cancelar el apuntado sin lanzar): vuelve al cinto, suena el «clac» y sale el polvo de tinta.
func _cerrar_libro_cast() -> void:
	var cola_final := _t_cola_lanzar
	_disparo_confirmado = false
	_t_cola_lanzar = 0.0
	var pos: Vector3 = global_position + Vector3(0.0, 0.9, 0.0)
	if lanz != null and lanz.has_method("pos_libro"):
		pos = lanz.call("pos_libro") as Vector3
	pj.soltar_lanzar(true)                  # quita las motas, devuelve el libro al cinto y vuelve a idle
	hito_cast.emit(accion_cast, "cierre", cola_final)
	if is_inside_tree():
		Sfx.play_en(self, "libro_cierra", pos)
		TintaConjuro3D.polvo(mundo if mundo != null else self, pos)

## Sale del modo apuntar (al soltar o al cancelar): vuelve a idle. Si se soltó, lanzar_clip vuelve a poner el clip.
## `lanzando` true = se sale del apuntado PARA LANZAR: el libro se queda en la mano (T-CP1: no vuelve al cinto hasta que acabe el lanzamiento).
func terminar_apuntar(lanzando: bool = false) -> void:
	_disparo_confirmado = false
	_conjuro_ual = false                           # al lanzar, `lanzar_clip` recibe el suyo
	pj.set_velocidad_animacion(1.0)
	pj.soltar_lanzar(not lanzando)
	_lanzando = false
	_t_cola_lanzar = 0.0

func mirar_hacia(dir: Vector3) -> void:
	var d := Vector3(dir.x, 0.0, dir.z)
	if d.length() < 0.001:
		return
	_mirada = d.normalized()
	pj.mirar(_mirada, 0.08)

func mirada() -> Vector3:
	return _mirada

## Al soltar: el clip de la forma (Pj3D.ANIM_CAST, o readandwrite) y las motas, lo que dure el clip (entre 0,5 y 1,4 s).
## T-CP1: con `punto` (id de CastPoints) el clip es el del cast point (recortado, a su velocidad, con el libro en la mano que toca) y `_t_lanzar` dura
## lo que dura ese recorte; el disparo lo espera `Lanzador3D` mirando `fraccion_cast()`.
func lanzar_clip(elemento: String, forma: String, punto: String = "", sostener: float = -1.0, conjuro_ual: bool = false) -> void:
	accion_cast += 1
	_disparo_confirmado = false
	hito_cast.emit(accion_cast, "preparacion", 0.0)
	pj.mirar(_mirada, 1.0)
	_conjuro_ual = false
	_lanzar_sostenido = sostener >= 0.0           # 6/12: un haz sostiene el gesto; su cola no se corta
	_t_cola_lanzar = 0.0
	if conjuro_ual and pj.tiene_conjuro_ual():
		# 25/11 (flecha + fuego): soltar y salir del conjuro UAL; vuelve a idle al acabar (soltar_lanzar), como los casts de siempre.
		_t_lanzar = clampf(pj.lanzar_conjuro(elemento), 0.4, 2.5)
		_lanzando = true
		PlayLog.event("cast_clip", {"forma": forma, "clip": "conjuro_ual", "duracion": snappedf(_t_lanzar, 0.01)})
		return
	var d_punto: float = pj.lanzar(forma, elemento, punto, sostener)      # pone las motas del elemento y el clip de la forma (en bucle)
	if pj.cast_activo():
		_t_lanzar = clampf(d_punto, 0.4, 4.0 if sostener < 0.0 else T_LANZAR_SOSTENIDO_MAX)       # 19/11: un haz sostiene el gesto lo que dura (y la jugadora no se mueve mientras)
		_lanzando = true
		return
	# 6.2: el clip de la forma se reproduce UNA vez entera y el jugador espera a que acabe antes de volver a idle.
	var rol: String = String(Pj3D.ANIM_CAST.get(forma, "leer"))
	if pj.duracion(rol) <= 0.0:
		rol = "leer"
	pj.animacion_actual = ""
	pj.jugar(rol, true)
	var dur: float = pj.duracion(rol)
	_t_lanzar = clampf(dur if dur > 0.0 else T_LANZAR, 0.4, 2.5)
	_lanzando = true
	PlayLog.event("cast_clip", {"forma": forma, "clip": rol, "duracion": snappedf(_t_lanzar, 0.01)})

## T-CP1: cómo va el clip del cast point (0 en el recorte de inicio, 1 en el de fin; -1 si no hay), lo que tarda en llegar a su instante y dónde nace el hechizo.
func fraccion_cast() -> float:
	return pj.fraccion_clip()

func tiempo_instante_cast() -> float:
	return pj.tiempo_instante()

func punto_cast() -> String:
	return pj.punto_activo()

func posicion_punto_cast(origen: String, dir: Vector3) -> Vector3:
	return pj.posicion_punto(origen, dir)
