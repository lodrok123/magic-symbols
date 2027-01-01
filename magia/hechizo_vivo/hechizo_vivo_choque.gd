@abstract
# HechizoVivo · choques del proyectil: paredes, barreras y suelo, el último tramo hasta el modelo y el rebote.
extends "res://magia/hechizo_vivo/hechizo_vivo_golpes.gd"

# Funciones que implementa una capa superior (la firma es la misma que la de la original).
@abstract func _choca_mundo() -> bool
@abstract func _normal_de_fin(causa: String, dir_fin: Vector3) -> Vector3

## 22/12/2026 (cuestas): lo que vuela recto sigue el terreno. Guarda sobre el suelo la altura con la que salió: sube con la rampa, se levanta antes de llegar al corte de una terraza de un
## nivel y baja al pasar el borde (como mucho a 45°). Más alto que un nivel, el corte lo para.
const MIRA_TERRENO: float = 1.15             ## u por delante que mira el suelo

var _alto_terreno: float = -1.0

func _seguir_terreno(dt: float) -> void:
	var plano := Vector3(v.x, 0.0, v.z)
	var aqui: float = Terreno3D.suelo_magia(p)
	if _alto_terreno < 0.0:
		_alto_terreno = maxf(p.y - aqui, 0.2)
	var delante: float = Terreno3D.suelo_magia(p + plano.normalized() * MIRA_TERRENO)
	if delante - aqui > Terreno3D.ALTO_NIVEL * 1.2:
		delante = aqui
	p.y = move_toward(p.y, maxf(aqui, delante) + _alto_terreno, plano.length() * dt)

## Mueve el punto `v·dt`. Si entra en una casilla sólida (o toca el suelo), rebota si le quedan rebotes y si no, acaba. Devuelve false si ha acabado.
func _avanzar(dt: float) -> bool:
	_normal_muro = Vector3.ZERO
	_cara_modelo = Vector3.INF
	_normal_golpe = Vector3.ZERO
	_p_previa = p
	if h.gravedad == 0.0 and absf(v.y) < 0.01 and not Terreno3D.terrazas_suelo.is_empty():
		_seguir_terreno(dt)
	var nuevo: Vector3 = p + v * dt
	if _choca_mundo():
		# 24/10 (D-6): el volumen con SOLIDEZ de otro hechizo (muro, barrera) para al proyectil igual que a `trazar` (`_barrera_en`, la misma consulta, no una copia): gasta un rebote si le quedan y, si
		# la solidez refleja (barrera + rebote), se devuelve UNA vez. Nunca la de su propio lanzamiento (`linaje`): la flecha de «barrera + flecha» levanta su muro al pararse y sus hermanas vuelan junto a él.
		if lanz != null and lanz._barrera_en(nuevo, 0, linaje):
			var entrada_barrera := v
			var devuelve: bool = lanz._solidez_refleja_en(nuevo, linaje) and not _reflejado
			if rebotes_usados < h.rebotes or devuelve:
				rebotes_vistos.append([p, "barrera"])
				v.x = -v.x
				v.z = -v.z
				if rebotes_usados < h.rebotes:
					_rebotar(v - entrada_barrera)
				else:
					_reflejado = true
				return true
			_contacto_celdas = [Lanzador3D.celda_de(nuevo)]
			motivo_choque = "barrera"
			_terminar_o_volver("muro")
			return false
		# 6/11 (B3): el escombro del suelo (`EstadosSuelo3D.bloquea_proyectil`) para al proyectil al ENTRAR en su casilla. Solo al entrar (celda distinta de la actual): si no, el que nace encima
		# de un escombro moriria en su primer paso.
		var c_ant: Vector2i = Lanzador3D.celda_de(p)
		var c_esc: Vector2i = Lanzador3D.celda_de(nuevo)
		if c_esc != c_ant and Lanzador3D.en_mapa(c_esc) and Terreno3D.estados != null and Terreno3D.estados.bloquea_proyectil(c_esc):
			_contacto_celdas = [c_esc]
			motivo_choque = "escombro"
			_terminar_o_volver("muro")
			return false
		if _tramo_celda != SIN_TRAMO:
			return _seguir_tramo(nuevo)
		return _paso_mundo(nuevo)
	return _paso_mundo(nuevo)

## El choque con el mundo de un paso (casillas sólidas, suelo) y el avance. Lo llama `_avanzar` y, cuando el proyectil sale por un hueco de la casilla que cruzaba, `_seguir_tramo`.
func _paso_mundo(nuevo: Vector3) -> bool:
	if _choca_mundo():
		if not Terreno3D.terrazas_suelo.is_empty() and p.y < Terreno3D.suelo_magia(nuevo) - 0.3:      # 22/12: el corte de una terraza que no ha podido subir
			motivo_choque = "terraza"
			_contacto_celdas = [Lanzador3D.celda_de(p)]
			_terminar_o_volver("muro")
			return false
		if _cruzando != SIN_TRAMO and Lanzador3D.celda_de(p) != _cruzando:
			_cruzando = SIN_TRAMO                          # 20/12/2026: ya salió de la casilla de decorado que cruzaba por un hueco
		var c_x: Vector2i = Lanzador3D.celda_de(Vector3(nuevo.x, p.y, p.z))
		var c_z: Vector2i = Lanzador3D.celda_de(Vector3(p.x, p.y, nuevo.z))
		var c_nn: Vector2i = Lanzador3D.celda_de(nuevo)
		var sol_x: bool = c_x != _cruzando and _solida_vuelo(c_x)
		var sol_z: bool = c_z != _cruzando and _solida_vuelo(c_z)
		var sol_n: bool = c_nn != _cruzando and _solida_vuelo(c_nn)
		if CHOQUE_POR_FORMA and not sol_n and not (sol_x and sol_z and c_x != c_z):
			# 20/12/2026 (revisión de colisiones fantasma): el proyectil es un punto que pasa JUNTO a la esquina de una casilla sólida, sin entrar en ella. Antes eso lo paraba
			# (o lo hacía rebotar) en el aire: 297 de 321 choques de esquina del muestrario eran fantasma. Solo cierra la esquina si las DOS casillas de la diagonal son sólidas.
			sol_x = false
			sol_z = false
		if sol_x or sol_z or sol_n:
			var c_n0: Vector2i = Lanzador3D.celda_de(nuevo)
			if CHOQUE_POR_FORMA and sol_n and _afinable(c_n0, true) and not (rebotes_usados < h.rebotes and (celda_cierra_paso(c_n0) or Terreno3D.letra_de(c_n0) == "#") and not _recta_toca(c_n0, p)):
				# (lo que aún rebota y no va a tocar el modelo de una pared «#» o de lo que cierra un paso rebota en el borde de la casilla, como siempre: no se cuela por el hueco
				#  de la pared de la capilla de la laxe; prueba_laxe_rebote, caso 3)
				# 20/12/2026: también lo que REBOTA entra en la casilla y rebota en el modelo (antes, en el borde de la casilla: rebotes en el aire).
				_entrar_tramo(c_n0, [c_n0], nuevo, c_x == c_n0, c_z == c_n0)
				return _seguir_tramo(nuevo)
			# Cara de entrada. Mantener el proyectil en el lado libre para que pueda regresar.
			var entrada_muro := v
			var celda_previa := Terreno3D.celda_de(p)
			if sol_n and c_nn != celda_previa and (c_x == c_nn or c_z == c_nn or not (sol_x or sol_z)):
				var libre := p
				var dentro := nuevo
				for _i in range(10):
					var medio := libre.lerp(dentro, 0.5)
					if Terreno3D.celda_de(medio) == c_nn:
						dentro = medio
					else:
						libre = medio
				var cara := Terreno3D.celda_de(libre) - c_nn
				_normal_muro = Vector3(cara.x, 0, cara.y).normalized()
				recorrido += Vector2(libre.x - p.x, libre.z - p.z).length()
				p = libre
			if rebotes_usados < h.rebotes:
				rebotes_vistos.append([p, _motivo_celda(sol_x, sol_z, sol_n, nuevo)])
				if sol_x or not sol_z:
					v.x = -v.x
				if sol_z or not sol_x:
					v.z = -v.z
				_rebotar(v - entrada_muro)
				return true
			# Un reactivo (pulsador, brasero, tótem…) o un enemigo en la casilla SÓLIDA contra la que choca también recibe el golpe: su casilla bloquea, así que el
			# proyectil nunca llegaría a su radio. Es lo que hacía la flecha de siempre (tocaba lo que había en la casilla donde paraba).
			var solidas: Array = []
			for cs in [[sol_x, Vector3(nuevo.x, p.y, p.z)], [sol_z, Vector3(p.x, p.y, nuevo.z)], [sol_n, nuevo]]:
				if bool(cs[0]) and not solidas.has(Lanzador3D.celda_de(cs[1] as Vector3)):
					solidas.append(Lanzador3D.celda_de(cs[1] as Vector3))
			# 13/12/2026: si lo para UNA casilla cuya forma se conoce, no acaba en su borde: entra y vuela hasta tocar el modelo (`_seguir_tramo`).
			var c_n: Vector2i = Lanzador3D.celda_de(nuevo)
			if sol_n and solidas.size() == 1 and _afinable(c_n):
				_tramo_celda = c_n
				_tramo_celdas = solidas
				_tramo_desde = p
				_tramo_dir = v.normalized()
				_tramo_mirado = false
				_sitio_logico = p
				var c_de: Vector2i = Lanzador3D.celda_de(p)
				_tramo_suelo = Lanzador3D.y_pies(c_de) if Lanzador3D.en_mapa(c_de) and Terreno3D.terrazas_suelo.is_empty() else p.y - 1.0
				return _seguir_tramo(nuevo)
			motivo_choque = _motivo_celda(sol_x, sol_z, sol_n, nuevo)
			_parar_en_muro(solidas, p, v.normalized())
			return false
		var c: Vector2i = Lanzador3D.celda_de(nuevo)
		var suelo_destino := Lanzador3D.y_pies(c) if Lanzador3D.en_mapa(c) else nuevo.y - 1.0
		if Terreno3D.perfil_relieve.is_valid() and Lanzador3D.en_mapa(c):
			suelo_destino = Terreno3D.y_superficie(nuevo)
		var alcanza_relieve := Terreno3D.perfil_relieve.is_valid() and not Terreno3D.es_agua(c)
		if (v.y < 0.0 or alcanza_relieve) and Lanzador3D.en_mapa(c) and nuevo.y < suelo_destino + 0.05:
			# Resolver el cruce en el segmento, sin dejar el impacto un paso por encima del suelo.
			var aire := p
			var tierra := nuevo
			for _i in range(10):
				var medio := aire.lerp(tierra, 0.5)
				var cm := Terreno3D.celda_de(medio)
				if not Terreno3D.en_mapa(cm):
					aire = medio
					continue
				var altura := Terreno3D.y_superficie(medio) if Terreno3D.perfil_relieve.is_valid() else Lanzador3D.y_pies(cm)
				if medio.y < altura + 0.05:
					tierra = medio
				else:
					aire = medio
			recorrido += Vector2(tierra.x - p.x, tierra.z - p.z).length()
			p = tierra
			c = Terreno3D.celda_de(p)
			p.y = Terreno3D.y_superficie(p) if Terreno3D.perfil_relieve.is_valid() else Lanzador3D.y_pies(c)
			if rebotes_usados < h.rebotes:
				var normal := _normal_de_fin("suelo", v.normalized())
				rebotes_vistos.append([p, "suelo"])
				v = v.bounce(normal) if v.dot(normal) < 0.0 else v
				p.y += 0.05
				_rebotar(normal)
				return true
			_contacto_celdas = [c]
			motivo_choque = "suelo"
			_terminar_o_volver("suelo")
			return false
	# El alcance se mide en el SUELO (lo que marca el anillo de casillas): un arco (`impulso_salida`) recorre más en 3D y, contado así, se acababa en el aire.
	recorrido += Vector2(nuevo.x - p.x, nuevo.z - p.z).length()
	p = nuevo
	return true

## Lo de siempre al chocar con casillas sólidas: golpea a los reactivos y enemigos de esas casillas y a lo que hay dentro, y acaba («muro»). `desde` y `dir` son el punto y el rumbo con que
## llegó al BORDE (con último tramo, los de la entrada: lo que recibe el golpe no cambia).
func _parar_en_muro(celdas: Array, desde: Vector3, dir: Vector3) -> void:
	_dar_aplazados()
	if not activo:
		return
	_parando = true                                    # ya está parando: lo que toque ahora se golpea, no se aplaza
	_golpear_celdas(celdas)
	if CHOQUE_POR_FORMA:
		_solo_en_celdas = celdas                     # 20/12/2026: solo lo que está DENTRO de las casillas que lo pararon, no lo de detrás cuya área asoma
	_golpes_areas(desde, desde + dir * Terreno3D.casilla * 1.05)         # lo que hay DENTRO de la casilla sólida (un pulsador, una antorcha…)
	_solo_en_celdas = []
	_contacto_celdas = celdas.duplicate()
	_terminar_o_volver("muro")

## 20/12/2026 · Para la revisión de colisiones fantasma: qué clase de casilla lo paró o lo hizo rebotar.
func _motivo_celda(sol_x: bool, sol_z: bool, sol_n: bool, nuevo: Vector3) -> String:
	var c: Vector2i = Lanzador3D.celda_de(nuevo)
	if not sol_n:
		return "esquina"
	if sol_x and sol_z and Lanzador3D.celda_de(Vector3(nuevo.x, p.y, p.z)) != Lanzador3D.celda_de(Vector3(p.x, p.y, nuevo.z)):
		return "esquina"
	if not Terreno3D.en_mapa(c):
		return "fuera_mapa"
	if Terreno3D.cubre_hielo(c):
		return "hielo"
	if not Terreno3D.bloqueada(c):
		return "altura"
	if Terreno3D.letra_de(c) == "#" and not forma_conocida(c):
		return "pared_terreno"
	if not forma_conocida(c):
		return "casilla_sin_forma"
	if Terreno3D.altura_magia(c) >= 1:
		return "casilla_alta"
	if h.retorna or volviendo or rebotes_usados < h.rebotes:
		return "casilla_rebota"
	return "casilla"

## 13/12/2026 · ¿Puede este proyectil volar su último tramo dentro de la casilla sólida `c`? Solo si lo que la cierra es un objeto de forma conocida (no un bloque de tierra, una cornisa ni un
## hielo gordo: esos llenan la casilla) y el proyectil no vuelve. `con_rebote` (20/12/2026, CHOQUE_POR_FORMA): lo que rebota también entra, y rebota en el modelo.
func _afinable(c: Vector2i, con_rebote: bool = false) -> bool:
	if not AFINAR_IMPACTO or h.retorna or volviendo or Terreno3D.fuente == null:
		return false
	if rebotes_usados < h.rebotes and not con_rebote:
		return false
	for b in _vias:
		if _vias[b].bloquea and Lanzador3D.celda_de(_vias[b].mundo) == c:
			return forma_conocida(b.celda)
	return Terreno3D.bloqueada(c) and Terreno3D.altura_magia(c) < 1 and not Terreno3D.cubre_hielo(c) and forma_conocida(c)

## ¿Toca el proyectil, con su centro en `q`, la forma de lo que ocupa la casilla `c`?
func _toca_modelo(c: Vector2i, q: Vector3) -> bool:
	var d := Vector3(v.x, 0.0, v.z)
	if d.length() > 0.001:
		q += d.normalized() * maxf(_radio_u - MARGEN_FORMA_U, 0.0)
	# La huella que conoce Terreno3D está en el presente. Trasladar la
	# consulta a esa huella en vez de mover al farol durante el apuntado.
	for b in _vias:
		if _vias[b].bloquea and Lanzador3D.celda_de(_vias[b].mundo) == c:
			return toca_forma(b.celda, q + (b.global_position - _vias[b].mundo))
	return toca_forma(c, q)

## 20/12/2026 · Entra en la casilla sólida `c` (de forma conocida) para volar dentro hasta tocar su modelo. `por_x` / `por_z`: entra por una cara perpendicular a X / a Z (la que se refleja si rebota).
func _entrar_tramo(c: Vector2i, celdas: Array, _nuevo: Vector3, por_x: bool, por_z: bool) -> void:
	_tramo_celda = c
	_tramo_celdas = celdas
	_tramo_desde = p
	_tramo_dir = v.normalized()
	_tramo_mirado = false
	_tramo_por_x = por_x
	_tramo_por_z = por_z
	_sitio_logico = p
	var c_de: Vector2i = Lanzador3D.celda_de(p)
	_tramo_suelo = Lanzador3D.y_pies(c_de) if Lanzador3D.en_mapa(c_de) and Terreno3D.terrazas_suelo.is_empty() else p.y - 1.0

## La regla de `cruza_pared` para el último tramo del proyectil: entra donde empezó el tramo y sale por donde lo lleva su recta desde `q`.
func _cruza_pared_desde(c: Vector2i, q: Vector3) -> bool:
	if Terreno3D.letra_de(c) != "#":
		return true
	var d := Vector3(v.x, 0.0, v.z)
	if d.length() < 0.001:
		return false
	d = d.normalized()
	var s: float = 0.0
	while s < Terreno3D.casilla * 2.0:
		var pt: Vector3 = q + d * s
		var cq: Vector2i = Lanzador3D.celda_de(pt)
		if cq != c:
			var cuerda: float = Vector2(pt.x - _tramo_desde.x, pt.z - _tramo_desde.z).length()
			return cruza_pared(c, Lanzador3D.celda_de(_tramo_desde), cq, cuerda)
		s += 0.05
	return false

## Sale del último tramo sin tocar el modelo: sigue volando (cruza la casilla por su hueco). Los golpes aplazados de esa casilla no se dan: no tocó a nadie.
func _cruzar_hueco() -> void:
	_cruzando = _tramo_celda
	_tramo_celda = SIN_TRAMO
	_sitio_logico = Vector3.INF
	_aplazados = {}

## Un paso del último tramo. Acaba (devuelve false) al tocar el modelo, al ir a salir de la casilla, al llegar al suelo o, si su recta no toca el modelo, al pasar junto al centro de la casilla.
## 20/12/2026 (CHOQUE_POR_FORMA): al tocar el modelo, lo que rebota rebota AHÍ; y si la recta no toca el modelo y la casilla no cierra un paso de puzle, sigue volando por el hueco.
func _seguir_tramo(nuevo: Vector3) -> bool:
	var c: Vector2i = _tramo_celda
	var llega: bool = false
	var cruza: bool = CHOQUE_POR_FORMA and not celda_cierra_paso(c) and _cruza_pared_desde(c, nuevo)
	if nuevo.y < _tramo_suelo + 0.05:
		motivo_choque = "tramo_suelo"
		llega = true                                   # no se hunde en el suelo: acaba donde está
	elif Lanzador3D.celda_de(nuevo) != c:
		if cruza:
			_cruzar_hueco()                            # sale por el otro lado sin haber tocado nada
			return _paso_mundo(nuevo)
		motivo_choque = "tramo_sale"
		llega = true                                   # nunca sale de la casilla que lo paró: acaba donde está
	elif _toca_modelo(c, nuevo):
		var a: Vector3 = p
		var b: Vector3 = nuevo
		for _i in range(3):                            # afina el punto de contacto dentro del paso (un paso rápido mide 0,3 u)
			var m: Vector3 = a.lerp(b, 0.5)
			if _toca_modelo(c, m):
				b = m
			else:
				a = m
		if CHOQUE_POR_FORMA and _vias.is_empty() and not celda_cierra_paso(c):
			var centro := Vector2(b.x, b.z)
			var frente := centro + Vector2(v.x, v.z).normalized() * maxf(_radio_u - MARGEN_FORMA_U, 0.0)
			var cara := FormasHechizo.superficie(c, frente, MARGEN_FORMA_U)
			if not cara.is_equal_approx(frente) and (cara - centro).dot(Vector2(v.x, v.z)) >= 0.0:
				_cara_modelo = Vector3(cara.x, b.y, cara.y)
				_normal_muro = (b - _cara_modelo).normalized()
		if CHOQUE_POR_FORMA and rebotes_usados < h.rebotes:
			recorrido += Vector2(a.x - p.x, a.z - p.z).length()
			p = a
			var entrada_modelo := v
			rebotes_vistos.append([_cara_modelo if _cara_modelo != Vector3.INF else p, "modelo"])
			if _tramo_por_x or not _tramo_por_z:
				v.x = -v.x
			if _tramo_por_z or not _tramo_por_x:
				v.z = -v.z
			_cruzando = c                              # sale de la casilla por donde entró sin volver a chocar con ella
			_tramo_celda = SIN_TRAMO
			_sitio_logico = Vector3.INF
			_aplazados = {}                            # rebotar no golpea lo que hay dentro, como el rebote de siempre
			_rebotar(v - entrada_modelo)
			return true
		nuevo = b
		llega = true
		motivo_choque = "modelo"
	elif not _tramo_mirado:
		var centro: Vector3 = Terreno3D.centro_de(c, 0.0)
		if Vector2(centro.x - nuevo.x, centro.z - nuevo.z).dot(Vector2(v.x, v.z)) <= 0.0:
			_tramo_mirado = true                       # ya se aleja del centro sin haber tocado: si su recta no toca el modelo más adelante, acaba aquí, junto a él
			llega = not _tocara(c, nuevo)
			if llega and cruza:
				_cruzar_hueco()                        # su recta no toca el modelo: sigue por el hueco
				recorrido += Vector2(nuevo.x - p.x, nuevo.z - p.z).length()
				p = nuevo
				return true
			if llega:
				motivo_choque = "tramo_pasa_junto"
	if not llega or Lanzador3D.celda_de(nuevo) == c:
		recorrido += Vector2(nuevo.x - p.x, nuevo.z - p.z).length()
		p = nuevo
	if not llega:
		return true
	if is_inside_tree():
		global_position = p
	_tramo_celda = SIN_TRAMO
	_parar_en_muro(_tramo_celdas, _tramo_desde, _tramo_dir)
	return false

## 20/12/2026 · ¿Toca el modelo de `c` la recta del proyectil desde `desde` (fuera de la casilla), entre que entra en ella y que sale?
func _recta_toca(c: Vector2i, desde: Vector3) -> bool:
	var d := Vector3(v.x, 0.0, v.z)
	if d.length() < 0.001:
		return false
	d = d.normalized()
	var s: float = 0.0
	var dentro: bool = false
	while s < Terreno3D.casilla * 3.0:
		var q: Vector3 = desde + d * s
		if Lanzador3D.celda_de(q) == c:
			dentro = true
			if _toca_modelo(c, q):
				return true
		elif dentro:
			return false
		s += 0.08
	return false

## ¿Toca el modelo de `c` la recta del proyectil desde `desde` antes de salir de la casilla?
func _tocara(c: Vector2i, desde: Vector3) -> bool:
	var d := Vector3(v.x, 0.0, v.z)
	if d.length() < 0.001:
		return false
	d = d.normalized()
	var s: float = 0.1
	while s < Terreno3D.casilla * 1.5:
		var q: Vector3 = desde + d * s
		if Lanzador3D.celda_de(q) != c:
			return false
		if _toca_modelo(c, q):
			return true
		s += 0.1
	return false

var _normal_muro := Vector3.ZERO

var _cara_modelo := Vector3.INF

func _rebotar(normal: Vector3 = Vector3.ZERO) -> void:
	if not seco and Engine.has_meta("can_lab"): Engine.get_meta("can_lab").event("rebote", {"p": [p.x,p.z], "glifos": h.glifos})
	_sonar_impacto_vuelo("golpe")
	rebotes_usados += 1
	if REBOTE_RENUEVA_ALCANCE:
		# 17/12/2026 (Pablo: «rebote suma alcance, es como si volviera a lanzarse»): desde el rebote vuelve a tener su alcance entero (también en la previsión).
		_max_recorrido = recorrido + (h.distancia_max if h.distancia_max > 0.0 else Hechizo.LIM_DISTANCIA) * Terreno3D.casilla
	if seco:
		prevision["rebotes"] = int(prevision.get("rebotes", 0)) + 1
		return                                         # `al_rebotar` son acciones (hijos, sonidos): en seco no
	rebotado.emit(_cara_modelo if _cara_modelo != Vector3.INF else p, normal.normalized() if not normal.is_zero_approx() else v.normalized())
	disparar_evento("al_rebotar", p, v.normalized())
