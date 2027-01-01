@abstract
# Jugador3D, capa 4 de 9: veneno y estados de zona: pilas, lavado, defensa e inmunidades, protecciones, aguante (calor/frío) y vendaval.
extends "res://jugador/jugador/jugador_colisiones.gd"

# Funciones que implementa una capa superior (la firma es la misma que la de la original).
@abstract func _morir() -> void

## VENENO (28/10, E2: la bola del chamán): `dps` de daño por segundo durante `segundos`, en pulsos de TICK_VENENO s, sin la invulnerabilidad ni el empuje de un golpe (se queda el más fuerte).
func envenenar(dps: float, segundos: float) -> void:
	if muerto or inmune_a("veneno"):
		return
	_sonar_veneno_entra()
	_veneno_dps = maxf(_veneno_dps if _veneno_t > 0.0 else 0.0, dps)
	_veneno_t = maxf(_veneno_t, segundos)
	_veneno_tick = minf(_veneno_tick, TICK_VENENO) if _veneno_tick > 0.0 else TICK_VENENO

## 6/11 (chamán v2): añade UNA pila de veneno (PILA_VENENO_DPS durante PILA_VENENO_S s, cada pila con su reloj). Con PILA_VENENO_MAX pilas, el golpe nuevo renueva la que menos le queda.
## `envenenar` (nubes, pantano, colmena) NO apila: es veneno de ambiente y se suma aparte. Devuelve las pilas que hay ahora (0 si la protege la ropa o un antídoto).
## 27/12/2026: `duracion` > 0 cambia lo que dura ESTA pila (las del druida goblin duran 30 s); sin ella, PILA_VENENO_S. Al renovar nunca acorta la que ya hubiera.
func envenenar_pila(duracion: float = 0.0) -> int:
	if muerto or inmune_a("veneno"):
		return 0
	_sonar_veneno_entra()
	var s: float = duracion if duracion > 0.0 else PILA_VENENO_S
	if _pilas_veneno.size() < PILA_VENENO_MAX:
		_pilas_veneno.append(s)
	else:
		var peor: int = 0
		for i in range(_pilas_veneno.size()):
			if _pilas_veneno[i] < _pilas_veneno[peor]:
				peor = i
		_pilas_veneno[peor] = maxf(_pilas_veneno[peor], s)
	if _pila_tick <= 0.0:
		_pila_tick = TICK_VENENO
	Combate3D.flotante(mundo, position + Vector3(0, 1.9, 0), "Veneno x%d" % _pilas_veneno.size(), Color(0.55, 0.9, 0.35), 0.8)
	return _pilas_veneno.size()

func pilas_veneno() -> int:
	return _pilas_veneno.size()

func _sonar_veneno_entra() -> void:
	if SONIDO_VENENO_ENTRA != "" and _veneno_t <= 0.0 and _pilas_veneno.is_empty():
		Sfx.play(self, SONIDO_VENENO_ENTRA)

## 2/12/2026: el agua lava el veneno. Quita el de ambiente y las pilas del chamán; true si había algo que quitar (y entonces enseña «Lavado», como mucho una vez por LAVADO_ROTULO_S).
func lavar_veneno() -> bool:
	if not AGUA_LAVA_VENENO or muerto or (_veneno_t <= 0.0 and _pilas_veneno.is_empty()):
		return false
	var pilas_antes: int = _pilas_veneno.size()
	var ambiente_antes: float = maxf(_veneno_t, 0.0)
	_veneno_t = 0.0
	_veneno_dps = 0.0
	_veneno_tick = 0.0
	_pilas_veneno.clear()
	_pila_tick = 0.0
	if SONIDO_VENENO_LAVADO != "":
		Sfx.play(self, SONIDO_VENENO_LAVADO)      # 6/12: P07 B, una vez por limpieza (con veneno que quitar)
	var ahora: float = Time.get_ticks_msec() / 1000.0
	if ahora - _t_ultimo_lavado >= LAVADO_ROTULO_S:
		_t_ultimo_lavado = ahora
		Combate3D.flotante(mundo, position + Vector3(0, 1.9, 0), "Lavado", Color(0.4, 0.65, 1.0), 0.8)
		# 2/12 (segundo playtest): el rótulo flotante quedaba tapado por el muro de agua y en el registro no constaba nada. Aviso arriba, como «Nadas», y evento en el registro.
		if lanz != null:
			lanz.avisar("El agua te lava el veneno", Color(0.6, 0.85, 1.0))
		PlayLog.event("veneno_lavado", {"pilas": pilas_antes, "ambiente_s": snappedf(ambiente_antes, 0.1), "nadando": nadando, "celda": [Terreno3D.celda_de(position).x, Terreno3D.celda_de(position).y]})
	return true

## Vida que queda tras `d` de veneno: sin VENENO_PUEDE_MATAR no baja de 1 (si ya estaba por debajo, no la toca).
func _vida_tras_veneno(d: float) -> float:
	if VENENO_PUEDE_MATAR:
		return maxf(0.0, vida - d)
	return minf(vida, maxf(1.0, vida - d))

## Un paso de las pilas: cada TICK_VENENO s, pilas × PILA_VENENO_DPS × TICK_VENENO de daño; después gastan su reloj y las que llegan a 0 se van.
func _veneno_pilas_paso(delta: float) -> void:
	if _pilas_veneno.is_empty() or muerto:
		return
	_pila_tick -= delta
	if _pila_tick <= 0.0:
		_pila_tick = TICK_VENENO
		var d: float = float(_pilas_veneno.size()) * PILA_VENENO_DPS * TICK_VENENO
		vida = _vida_tras_veneno(d)
		Combate3D.flotante(mundo, position + Vector3(0, 1.6, 0), str(int(ceil(d))), Color(0.55, 0.9, 0.35), 0.8)
		vida_cambiada.emit(vida, Estado.i().vida_max)
		if vida <= 0.0:
			_morir()
			return
	for i in range(_pilas_veneno.size() - 1, -1, -1):
		_pilas_veneno[i] -= delta
		if _pilas_veneno[i] <= 0.0:
			_pilas_veneno.remove_at(i)

## F3 (29/10): la DEF de la jugadora = la de las mejoras (`Estado.defensa`) + la de la ropa puesta (`Ropa3D`, `efecto.defensa`).
func defensa_total() -> float:
	return Estado.i().defensa + (float(pj.defensa_ropa()) if pj != null else 0.0)

## ¿Eres inmune a `estado` («veneno», «calor», «frio»)? Por la ropa puesta o por un consumible activo (`Consumibles.protegido`). F4 lo lee para el frío, el calor y el veneno.
func inmune_a(estado: String) -> bool:
	return (pj != null and pj.inmune_a(estado)) or Consumibles.protegido(estado)

## F4 (29/10): ¿estás protegida de `estado` ahora mismo? Escalera de la tabla: un CONSUMIBLE activo (`Consumibles.resiste`: frescor, abrigo, antídoto), una PRENDA (`inmune_a`) o lo que dice la tabla
## de ese estado: calor → estar MOJADA (la casilla `mojada` bajo tus pies) o pisar agua; frío → un brasero o fogata ENCENDIDOS a ≤ `brasero_casillas` (2) casillas (se cachea medio segundo).
func protegida(estado: String) -> bool:
	if inmune_a(estado) or Consumibles.resiste(estado):
		return true
	match estado:
		"calor":
			return esta_mojada() or nadando or Terreno3D.es_agua(Terreno3D.celda_de(position))
		"frio":
			return brasero_cerca()
	return false

## ¿Hay una casilla mojada bajo ti? (no existe un estado de personaje «mojada» para la jugadora: es el del suelo que pisa.)
func esta_mojada() -> bool:
	return Terreno3D.estados.tiene(Terreno3D.celda_de(position), EstadosSuelo3D.MOJADA)

## 2/12/2026 (playtest de Pablo: «no he conseguido quitarme el veneno pisando agua»): ¿pisas AGUA de verdad? El agua de los hechizos (muro, flecha) y los charcos
## viven en la simulación (`AguaSim3D`) y no ponen el estado `mojada` de la casilla, así que `esta_mojada()` no los veía. Cuenta el agua que se pisa (`es_agua`) y la
## casilla que la simulación da por mojada (tiene agua o la tuvo hace poco). El hielo no cuenta.
func pisa_agua() -> bool:
	var c: Vector2i = Terreno3D.celda_de(position)
	if Terreno3D.es_agua(c):
		return true
	# 10/12: un puente «b» se pisa seco aunque el río pase por debajo (`Terreno3D.agua_bajo_puentes`): no lava ni moja.
	if Terreno3D.agua_sim != null and not Terreno3D.hielo_fisico(c) and Terreno3D.letra_de(c) != "b" and Terreno3D.agua_sim.casilla_mojada(c):
		return true
	return lanz != null and lanz.muro_de_agua_junto_a(c)      # el muro de agua es agua de pie: tocarlo (estar en su casilla o pegada a él) también moja

## ¿Hay un brasero o una fogata encendidos a ≤ 2 casillas? Cacheado `EstadoZona3D.PERIODO_BRASERO` s (recorre los reactivos); `refrescar_brasero()` fuerza la consulta (pruebas).
func brasero_cerca() -> bool:
	if _t_brasero <= 0.0:
		refrescar_brasero()
	return _brasero_cerca

func refrescar_brasero() -> void:
	_t_brasero = EstadoZona3D.PERIODO_BRASERO
	if not is_inside_tree():
		_brasero_cerca = false
		return
	_brasero_cerca = EstadoZona3D.brasero_cerca(get_tree(), position, maxf(float(BD.estado_mundo("frio").get("brasero_casillas", 2)), 0.0))

## F4: un paso del aguante con los estados de la zona de ahora (ver `AGUANTE_MAX`). `zona` = los estados de tu casilla.
func _actualizar_aguante(delta: float, zona: Array) -> void:
	_t_brasero = maxf(0.0, _t_brasero - delta)
	if zona.is_empty() and aguante >= AGUANTE_MAX:
		if aguante_activo:
			aguante_activo = false
			aguante_cambio.emit(aguante, false)
		return
	var prot: Dictionary = {}
	for e in ["calor", "frio"]:
		prot[e] = zona.has(e) and protegida(e)
	var r: Dictionary = EstadoZona3D.paso_aguante(aguante, delta, zona, prot, esta_mojada() or nadando)
	if float(r["valor"]) > aguante and has_meta("fraga_frio"):
		aguante = lerpf(aguante, float(r["valor"]), 0.65)
	else:
		aguante = float(r["valor"])
	var activo: bool = bool(r["en_zona"]) or aguante < AGUANTE_MAX
	if float(r["dano"]) > 0.0 and not muerto:
		_acum_dano_aguante += float(r["dano"])
		_t_dano_aguante += delta
		if _t_dano_aguante >= TICK_AGUANTE:
			_t_dano_aguante = 0.0
			var d: float = _acum_dano_aguante
			_acum_dano_aguante = 0.0
			vida = maxf(0.0, vida - d)
			Combate3D.flotante(mundo, position + Vector3(0, 1.6, 0), str(int(ceil(d))), Color(1.0, 0.6, 0.3), 0.8)
			vida_cambiada.emit(vida, Estado.i().vida_max)
			if vida <= 0.0:
				_morir()
	else:
		_t_dano_aguante = 0.0
		_acum_dano_aguante = 0.0
	if absf(aguante - _aguante_emitido) >= 0.1 or activo != aguante_activo:
		_aguante_emitido = aguante
		aguante_activo = activo
		aguante_cambio.emit(aguante, activo)

## F4: una zona FIJA con `estado=veneno` (el pantano) envenena como una nube mientras estás dentro (`dano_s` de vida por segundo y `sigue_s` s después), salvo que estés protegida. Las nubes
## envenenan por su cuenta (`NubeVeneno3D`, con su propio radio), así que aquí solo cuentan los estados FIJOS de la casilla.
func _veneno_de_zona(zona: Array) -> void:
	if not zona.has("veneno") or muerto or EstadoZona3D.actual == null:
		return
	if not EstadoZona3D.actual.fijos_en(Terreno3D.celda_de(position)).has("veneno") or protegida("veneno"):
		return
	var fila: Dictionary = BD.estado_mundo("veneno")
	envenenar(float(fila.get("dano_s", 2)), float(fila.get("sigue_s", 3)))

## F4: lo que empuja el vendaval este fotograma (u). Cero si no sopla, si estás nadando o en el aire, o si TRAS UN MURO: la casilla de donde viene el viento está bloqueada o es un bloque de tierra más alto.
func _viento_paso(delta: float, zona: Array) -> Vector3:
	if not zona.has("vendaval") or nadando or not en_suelo or EstadoZona3D.actual == null:
		return Vector3.ZERO
	var c: Vector2i = Terreno3D.celda_de(position)
	var dir: Vector2i = EstadoZona3D.actual.direccion_viento(c)
	if dir == Vector2i.ZERO:
		return Vector3.ZERO
	var contra: Vector2i = c - dir
	if Terreno3D.bloqueada(contra) or Terreno3D.altura_en(contra) > Terreno3D.altura_en(c):
		return Vector3.ZERO
	return EstadoZona3D.actual.viento_en(c) * delta
