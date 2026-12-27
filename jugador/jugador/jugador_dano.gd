@abstract
# Jugador3D, capa 5 de 9: vida y daño: estados de personaje, antídotos, raíces, golpes recibidos, empujes, curar, muerte y reaparición.
extends "res://jugador/jugador/jugador_entorno.gd"

# Funciones que implementa una capa superior (la firma es la misma que la de la original).
@abstract func _cancelar_beber() -> void

## ¿Tiene ahora el estado del que protege `estado` (veneno, frio, calor, rayo)? El frío y el calor de zona (el aguante a medias) cuentan también.
func tiene_estado(estado: String) -> bool:
	match estado:
		"veneno":
			return _veneno_t > 0.0 or not _pilas_veneno.is_empty()
		"calor":
			return esta_quemada() or (aguante_activo and aguante < AGUANTE_MAX - 0.01 and _aguante_de_zona("calor"))
		"frio":
			return (_t_est_vel > 0.0 and _nombre_est_vel == "ralentizada") or (aguante_activo and aguante < AGUANTE_MAX - 0.01 and _aguante_de_zona("frio"))
		"rayo":
			return _t_est_vel > 0.0 and _nombre_est_vel == "aturdida"
	return false

## ¿El aguante que baja ahora es el de esa zona? (en una zona con calor el frasco de frescor rellena; la brasa, no).
func _aguante_de_zona(estado: String) -> bool:
	return EstadoZona3D.actual != null and EstadoZona3D.actual.estados_en(Terreno3D.celda_de(position)).has(estado)

## Quita un estado dañino: veneno, frio (la ralentizada del hielo y el aguante del frío), calor (la quemada y el aguante del calor) o rayo (la aturdida).
## true si había algo que quitar. Lo llaman los antídotos (`Consumibles.curar_estado`).
func curar_estado(estado: String) -> bool:
	if not tiene_estado(estado):
		return false
	match estado:
		"veneno":
			_veneno_t = 0.0
			_veneno_dps = 0.0
			_pilas_veneno.clear()               # 6/11: el antídoto quita también las pilas del chamán
		"calor":
			_t_quemada = 0.0
			if _aguante_de_zona("calor"):
				aguante = AGUANTE_MAX
		"frio", "rayo":
			if _nombre_est_vel == String(ESTADO_DE_PROTECCION[estado]):
				_t_est_vel = 0.0
				_x_est_vel = 1.0
				_nombre_est_vel = ""
			if estado == "frio" and _aguante_de_zona("frio"):
				aguante = AGUANTE_MAX
	return true

## 6/11: la sujetan unas raíces `segundos` s (ver `_t_enraizada`). No hace nada si está muerta.
func enraizar(segundos: float) -> void:
	if muerto or segundos <= 0.0:
		return
	if _t_enraizada <= 0.0:
		Combate3D.flotante(mundo, position + Vector3(0, 1.9, 0), "¡Enraizada!", Color(0.75, 0.5, 0.25), 0.9)
	_t_enraizada = maxf(_t_enraizada, segundos)
	_vel_hielo = Vector3.ZERO
	vel_suelo = Vector3.ZERO
	_empuje = Vector3.ZERO

func esta_enraizada() -> bool:
	return _t_enraizada > 0.0 and not muerto

func liberar_raices() -> void:
	_t_enraizada = 0.0

## 5/12: `atraviesa_guardia` = el golpe viene del suelo o es pesado (puñetazo y raíces del elemental, mazazo del gólem, salto del limo, embestida del verraco, explosión, trampas): la GUARDIA no lo para
## (los avisos de esos golpes son morados, `AvisoAtaque3D.marcar_imparable`). La guardia se consulta ANTES que la defensa, la barrera y el bálsamo, con el daño BRUTO.
## 17/12/2026 (métricas de juego): el nombre del enemigo más cercano a `desde` (a menos de 3 u), o «» si no hay (trampa, caída, hechizo propio).
func _quien_golpea(desde: Vector3) -> String:
	if desde == Vector3.ZERO or not is_inside_tree():
		return ""
	var mejor: String = ""
	var dmin: float = 3.0
	for n in get_tree().get_nodes_in_group("combate3d"):
		if not is_instance_valid(n) or not (n is Node3D):
			continue
		var dd: float = Vector2((n as Node3D).global_position.x - desde.x, (n as Node3D).global_position.z - desde.z).length()
		if dd < dmin:
			dmin = dd
			var nom: Variant = n.get("nombre")
			mejor = String(nom) if nom != null else String(n.name)
	return mejor

func recibir_dano(cantidad: float, desde: Vector3 = Vector3.ZERO, atraviesa_guardia: bool = false) -> void:
	golpe_absorbido_por_barrera = false
	if muerto or _t_inv > 0.0 or cantidad <= 0.0:
		return
	if guardia != null and guardia.golpe(cantidad, desde, atraviesa_guardia):
		# Un único registro por bloqueo cuerpo a cuerpo, también en las perfectas.
		PlayLog.event("guardia_para", {"cantidad":cantidad, "de":_quien_golpea(desde),
			"dano":snappedf(cantidad,0.1), "aguante":snappedf(maxf(guardia.aguante,0.0),0.1), "quien":guardia.ultimo_quien})
		return                                       # la guardia lo ha parado (o lo ha roto: el golpe que la rompe no hace daño)
	cantidad = Dano.tras_defensa(cantidad, defensa_total())   # F3: la misma fórmula que los enemigos, D_final = máx(0,2·D, D − DEF)
	if lanz != null and lanz.absorber_golpe(cantidad, desde):
		golpe_absorbido_por_barrera = true
		Sensacion3D.golpe_bloqueado(self)        # G7: que se lea como un golpe parado, no como nada
		return                                   # la barrera cúpula lo ha parado (6.3)
	if hud_eow != null and hud_eow.consumibles.absorber(cantidad):
		Sensacion3D.golpe_bloqueado(self)        # G7
		return                                   # 24/10: el Bálsamo protector se come el golpe (y se acaba)
	if _t_beber > 0.0:
		_cancelar_beber()                       # 6.7: si te golpean mientras bebes, no curas
	if carga != null:
		carga.al_recibir_golpe()                # 4/11: lo que llevara en brazos se cae y se rompe
	_t_gesto = 0.0                              # un golpe corta el gesto (la animación de golpe lo sustituye)
	_t_pegar = 0.0                              # y el golpe cuerpo a cuerpo que estuviera dándose (si no había salido, no sale)
	vida = maxf(0.0, vida - cantidad)
	var mata: bool = vida <= 0.0
	var tam: int = 2 if mata else Sensacion3D.tamano_golpe(cantidad)     # G7: pequeño, medio o grande
	_t_inv = INVULNERABLE
	_t_sin_combate = 0.0
	_t_golpe = T_GOLPE_GRANDE if tam == 2 else T_GOLPE                    # G7: el grande tambalea más rato
	Combate3D.flotante(mundo, position + Vector3(0, 1.6, 0), str(int(round(cantidad))), Color(1, 0.4, 0.35), float(Sensacion3D.NUMERO_POR_TAMANO[tam]))
	var d: Vector3 = position - desde
	d.y = 0.0
	if desde != Vector3.ZERO and d.length() > 0.01:
		push(d.normalized(), EMPUJE_GOLPE_GRANDE if tam == 2 else EMPUJE_GOLPE)
	destello_golpe()                                  # G7: blanco, rojo y luego el parpadeo de la invulnerabilidad, sin desaparecer
	PlayLog.event("dano_jugador", {"cantidad": cantidad, "vida": vida, "tamano": tam, "de": _quien_golpea(desde)})      # 17/12: métricas, quién la daña
	dano_recibido.emit(cantidad)                      # A3: lo cuenta `Estadisticas` (daño que de verdad entró, tras defensa, barrera y bálsamo)
	vida_cambiada.emit(vida, Estado.i().vida_max)
	if mata:
		Sensacion3D.dano_recibido(self, cantidad, desde, true)     # gamefeel U2: la viñeta y el golpe también en el golpe que mata (G7: como grande), antes del fundido
		_morir()
	else:
		if pj != null:                                    # una jugadora sin modelo (pruebas sin escena) también recibe daño
			pj.animacion_actual = ""
			if tam < 2 and pj.casteo_libro_activo() and pj.reaccion_mid("encaja", T_GOLPE) > 0.0:
				pass                                      # 26/12: con el libro abierto se tambalea sin soltarlo
			elif not (tam == 2 and pj.jugar_golpe_grande()):     # 15/12: el golpe grande tiene su clip (Mixamo_GolpeGrande en el sitio); si no lo hay, el de siempre
				pj.jugar("hit")
		Sensacion3D.dano_recibido(self, cantidad, desde)     # gamefeel: viñeta roja (G7: con dirección), temblor, hitstop y sonido según el tamaño

## 6/11 (bloque B7): daño que no es un golpe (llama propia, suelo electrificado, quemada). Devuelve lo que de verdad quitó (0 si la invulnerabilidad lo paró, está muerta o no le quedaba vida que
## quitar). Pasa por la defensa, la invulnerabilidad (`_t_inv`: una voltereta atraviesa la llama), la viñeta y el HUD; NO empuja, NO corta el gesto ni el golpe en curso y NO da hitstop.
func dano_ambiental(cantidad: float, elemento: String = "") -> float:
	if muerto or _t_inv > 0.0 or cantidad <= 0.0:
		return 0.0
	if PROTECCION_DE_ELEMENTO.has(elemento) and inmune_a(String(PROTECCION_DE_ELEMENTO[elemento])):
		return 0.0                              # 10/11: la llama propia o el suelo electrificado no dañan con su protección puesta
	cantidad = Dano.tras_defensa(cantidad, defensa_total())
	var antes: float = vida
	vida = maxf(0.0, vida - cantidad) if AMBIENTAL_PUEDE_MATAR else minf(vida, maxf(1.0, vida - cantidad))
	var quitado: float = antes - vida
	if quitado <= 0.0:
		return 0.0
	_t_sin_combate = 0.0
	Combate3D.flotante(mundo, position + Vector3(0, 1.6, 0), str(int(round(quitado))), COLOR_AMBIENTAL.get(elemento, Color(1, 0.4, 0.35)), 0.8)
	dano_recibido.emit(quitado)
	vida_cambiada.emit(vida, Estado.i().vida_max)
	if Sensacion3D.ACTIVA and is_inside_tree():
		Sensacion3D._vineta(self, VINETA_AMBIENTAL)
		destello_color(COLOR_AMBIENTAL.get(elemento, COLOR_GOLPE), 0.15, ENERGIA_GOLPE * 0.6)     # G7: un tic de quemadura también se ve en el cuerpo (sin hitstop ni empujón)
	if vida <= 0.0:
		_morir()
	return quitado

## 6/11 (D3 del limo): `elemento` le deja un estado `segundos` s. Devuelve su nombre («mojada», «ralentizada», «quemada», «aturdida») o «» si ese elemento no deja ninguno (tierra, viento).
func aplicar_estado(elemento: String, segundos: float) -> String:
	if muerto or segundos <= 0.0:
		return ""
	if PROTECCION_DE_ELEMENTO.has(elemento) and inmune_a(String(PROTECCION_DE_ELEMENTO[elemento])):
		return ""                               # 10/11: un antídoto o un elixir activo (o la ropa) lo para
	var nombre: String = ""
	var x: float = 1.0
	var dur: float = segundos
	match elemento:
		"agua":
			nombre = "mojada"
			x = MOJADA_X
			_t_quemada = 0.0                    # el agua apaga la quemada
			lavar_veneno()                      # 2/12: y lava el veneno
		"hielo":
			nombre = "ralentizada"
			x = HIELO_X
		"rayo":
			nombre = "aturdida"
			x = RAYO_X
			dur = minf(segundos, RAYO_ATURDE_S)
		"fuego":
			nombre = "quemada"
			if _t_quemada <= 0.0:
				_tick_quemada = QUEMADA_TICK
			_t_quemada = maxf(_t_quemada, segundos)
		_:
			return ""
	if x < 1.0:
		if _t_est_vel <= 0.0 or x <= _x_est_vel:
			_x_est_vel = x                      # se queda el estado más lento que esté activo
			_nombre_est_vel = nombre
		_t_est_vel = maxf(_t_est_vel, dur)
	Combate3D.flotante(mundo, position + Vector3(0, 1.9, 0), nombre.capitalize(), COLOR_AMBIENTAL.get(elemento, Color(0.8, 0.9, 1.0)), 0.9)
	return nombre

func esta_quemada() -> bool:
	return _t_quemada > 0.0 and not muerto

## Multiplicador de velocidad de los estados de `aplicar_estado` (1 = sin estado).
func mult_velocidad_estado() -> float:
	# 6/11 (B3): el escombro de su casilla la frena (`EstadosSuelo3D.factor_velocidad`). Aqui y no en cada estado de movimiento: es el unico multiplicador que ya entra en `vel`.
	var suelo: float = Terreno3D.estados.factor_velocidad(Terreno3D.celda_de(position)) if Terreno3D.estados != null else 1.0
	return (_x_est_vel if _t_est_vel > 0.0 else 1.0) * suelo * SomnolenciaMid.mult_vel(self)      # 27/12: el goteo del Gatipedro

## 6/11 (B7): pisar una casilla ELECTRIFICADA te descarga cada `ELECTRIFICADA_TICK` s: `aplicar_estado("rayo")` (aturdida corta) + daño ambiental. En el aire o nadando no (no tocas el suelo).
func _suelo_electrico(delta: float) -> void:
	if muerto or not en_suelo or nadando or Terreno3D.estados == null:
		_tick_electrica = 0.0
		return
	if not Terreno3D.estados.tiene(Terreno3D.celda_de(position), EstadosSuelo3D.ELECTRIFICADA):
		_tick_electrica = 0.0
		return
	_tick_electrica -= delta
	if _tick_electrica <= 0.0:
		_tick_electrica = ELECTRIFICADA_TICK
		aplicar_estado("rayo", RAYO_ATURDE_S)
		dano_ambiental(ELECTRIFICADA_DANO, "rayo")

func _estados_paso(delta: float) -> void:
	_t_est_vel = maxf(0.0, _t_est_vel - delta)
	_suelo_electrico(delta)
	if _t_quemada > 0.0 and not muerto:
		_t_quemada = maxf(0.0, _t_quemada - delta)
		_tick_quemada -= delta
		if _tick_quemada <= 0.0:
			_tick_quemada = QUEMADA_TICK
			dano_ambiental(QUEMADA_DANO, "fuego")

func curar(cantidad: float) -> void:
	vida = minf(Estado.i().vida_max, vida + cantidad)
	vida_cambiada.emit(vida, Estado.i().vida_max)

## Contrato push: viento y atracción (y los golpes de los goblins) empujan a quien lo implemente.
## `fuerza` llega en unidades del 2D (2600 el viento): se baja a metros por segundo del 3D.
func push(direccion: Vector3, fuerza: float) -> void:
	var d := Vector3(direccion.x, 0.0, direccion.z)
	if d.length() < 0.01 or muerto:
		return
	var f: float = fuerza * 0.0036 if fuerza > 100.0 else fuerza
	_empuje += d.normalized() * f
	if f >= Sensacion3D.EMPUJE_POLVO_JUGADORA and en_suelo and not nadando:
		Sensacion3D.polvo(mundo, position, Sensacion3D.POLVO_EMPUJE)       # gamefeel lote 2

func _morir() -> void:
	if has_meta("fraga_pan") and get_meta("fraga_pan").call():
		return
	_muerte_definitiva()

func _muerte_definitiva() -> void:
	TiempoBruja.terminar(lanz)
	_t_roll = 0.0
	_t_pegar = 0.0
	_t_beber = 0.0
	_t_gesto = 0.0
	_t_enraizada = 0.0
	_t_est_vel = 0.0
	_t_quemada = 0.0                     # morir quita los estados de `aplicar_estado`: no reaparece ardiendo
	SomnolenciaMid.reiniciar_de(self)    # 27/12: ni adormilada
	if guardia != null:
		guardia.reiniciar()              # 5/12: ni guardia levantada ni aturdida, y con el aguante lleno
	muerto = true
	nadando = false
	_lanzando = false
	vel_suelo = Vector3.ZERO
	pj.soltar_lanzar()
	_t_muerte = TIEMPO_REAPARECER
	if lanz != null and lanz.modo_lanzar:
		lanz.call("_cancelar_modo")
	Jugador3D.una_vez(pj, "death")
	PlayLog.event("muerte", {"celda": [Terreno3D.celda_de(position).x, Terreno3D.celda_de(position).y]})
	murio.emit()
	if pantalla_muerte != null and is_instance_valid(pantalla_muerte):
		_t_muerte = 1.0e9                         # reaparece cuando la pantalla de muerte termina su secuencia
		pantalla_muerte.mostrar(self)
	elif lanz != null:
		lanz.avisar("Has caído", Color(1, 0.5, 0.45))

func reaparecer() -> void:
	vel_suelo = Vector3.ZERO
	muerto = false
	nadando = false
	vida = Estado.i().vida_max
	aguante = AGUANTE_MAX
	tinta.rellenar()                         # al reaparecer, tinta llena
	position = puntos_inicio
	vy = 0.0
	en_suelo = true
	_empuje = Vector3.ZERO
	_t_inv = 1.2
	pj.animacion_actual = ""
	pj.jugar("idle")
	PlayLog.event("reaparece")
	Sfx.play_ui("reaparecer")                         # gamefeel U2: un tono suave de vuelta
	Sensacion3D.reaparece(self)                       # y una viñeta clara que se abre (0,6 s)
	vida_cambiada.emit(vida, Estado.i().vida_max)
	reaparecio.emit()
	if lanz != null:
		lanz.avisar("Reapareces", Color(0.7, 1, 0.8))

## Reproduce un clip UNA vez y lo deja en su último fotograma (muerte, golpe final). A1: lo hace el árbol de animación (estado sin bucle, que se queda
## en el último fotograma); antes se dejaba el clip en bucle y un temporizador pausaba el AnimationPlayer justo antes de que acabara.
static func una_vez(pj_: Pj3D, nombre: String) -> void:
	pj_.animacion_actual = ""
	pj_.jugar(nombre, true)


## =====================================================================================================
##  Movimiento por niveles
## =====================================================================================================
