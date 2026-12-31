extends Node3D
## Mecanismos de las ruinas: pinchos de presión, mazo pendular, prensa vertical y roca rodante.
## Aviso -> golpe -> recuperación, sin azar. Desde el 2/12/2026 son una PIEZA del puzle
## (`; pieza m mecanismo x y tipo=pendulo dir=e cada=2.4 desfase=0 largo=2`) y trabajan
## con el resto del mundo por las vías que ya existen, sin mirar recetas ni glifos:
##   · lo SÓLIDO con peso (roca, bloque, vagoneta, la tierra del hechizo) en su recorrido lo ATASCA;
##   · su golpe hiere a la jugadora y a los enemigos (los pinchos también saltan con un enemigo encima);
##   · su golpe ROMPE lo `explosionable` de las casillas que barre (muro agrietado, jarrones, cajas),
##     RASGA las cuerdas (se queman y caen) y la prensa prende la mecha de un barril;
##   · la prensa, mientras está abajo, PESA 2: pisa la placa que tenga debajo.
## El agua no apaga mecanismos de piedra.

signal golpea
signal atasco_cambio(atascada: bool)

const AVISO: float = 0.9
const GOLPE: float = 0.65
const DESCANSO: float = 2.4
const PESO_PRENSA: int = 2

# ---- Prensa legible (7/12/2026) ----
# Playtest de Pablo del 6/12, sala «Brasero, pila y prensa»: «falta un movimiento más sutil y anticipación». Antes el bloque
# saltaba de arriba a abajo en un solo fotograma al empezar el golpe y el aviso del suelo pasaba de amarillo a rojo con el
# bloque YA abajo. Ahora: el bloque sube un poco, tiembla y cruje (aviso), baja acelerando (últimos segundos del aviso, sin
# daño), golpea (daño solo al impacto) y sube despacio (recuperación). Todo se ajusta con estas constantes (s, u).
## Duración MÍNIMA del aviso de la prensa (s). Sin tocar `cada`/`dura` (módulo del generador): con cada=0.2 dura=2.2 el aviso
## de 0,9 s no daba para ver anticipación y bajada; este mínimo lo alarga solo en la prensa.
const PRENSA_AVISO_MIN: float = 1.4
## Altura del bloque arriba (reposo), abajo (golpe) y cuánto sube de más antes de caer (anticipación).
const PRENSA_ARRIBA: float = 2.9
const PRENSA_ABAJO: float = 0.45
const PRENSA_SUBE_ANTES: float = 0.2
## s que tarda en subir ese poco al empezar el aviso.
const PRENSA_SUBE_T: float = 0.25
## Amplitud (u) y frecuencia (rad/s) del temblor previo a la caída; la amplitud crece hasta el final de la espera.
const PRENSA_TIEMBLA: float = 0.035
const PRENSA_TIEMBLA_FREC: float = 58.0
## s de la bajada (últimos del aviso). Aceleración cuadrática: lenta al principio, rápida al llegar.
const PRENSA_BAJADA: float = 0.3
## Tras el impacto: rebote del bloque (u, s) y temblor que se apaga (u, s).
const PRENSA_REBOTE: float = 0.07
const PRENSA_REBOTE_T: float = 0.16
const PRENSA_SACUDIDA: float = 0.05
const PRENSA_SACUDIDA_T: float = 0.3
## s tras el contacto en que el golpe hiere. 999 = toda la fase de golpe, como siempre: el bloque apoyado sigue hiriendo a quien entre, porque
## las salas con prensa («Ventana de la prensa», rd_prensa_placa…) cuentan con que la casilla está vedada mientras está abajo. Con 0,15 solo
## heriría el impacto (probado el 7/12; cambia esos puzles, así que no se activa sin que Pablo lo decida).
const PRENSA_VENTANA_IMPACTO: float = 999.0
## Subida del bloque en la recuperación (s); es la recuperación de siempre.
const RECUPERACION: float = 0.65
## Aviso del suelo de la prensa: tamaño inicial (fracción) que crece hasta 1 y color final del aviso (antes del rojo del golpe).
const PRENSA_AVISO_ESCALA_INI: float = 0.5
const PRENSA_AVISO_COLOR_FIN: Color = Color(0.95, 0.45, 0.12)
const ROCA_RODANTE: String = "res://arte/piezas/roca_est_0.tscn"
const DIAMETRO_ROCA: float = 1.3
const DANO: Dictionary = {"pinchos": 12.0, "pendulo": 18.0, "prensa": 22.0, "roca": 16.0}
const DIRS: Dictionary = {"n": Vector2i(0, -1), "s": Vector2i(0, 1), "e": Vector2i(1, 0), "o": Vector2i(-1, 0)}
var tipo: String = "pinchos"
var celda: Vector2i
var jugador: Node3D
var fase: String = "reposo"
var tiempo: float = 0.0
var impactos: int = 0
var golpes: Dictionary = {}
var habilitada: bool = true
var dir: Vector2i = Vector2i(1, 0)
var largo: int = 2
var descanso: float = DESCANSO
## Prensa y pinchos: cuánto se quedan abajo (`dura`). La prensa pesa todo ese rato.
var abajo: float = GOLPE
var peso_valor: int = PESO_PRENSA
## Condiciones del puzle (`atascada` | `libre`, `activa` | `apagada`).
var atascada_ya: bool = false
var activa: bool = true
## 7/12: condición `golpeando` (la prensa abajo, el mazo barriendo…). Las pruebas «sin proteger hiere» esperan a esto para cruzar:
## desde que la prensa avisa más rato y no hiere en el aviso, cruzar a ciegas podía caer en el hueco.
var golpeando: bool:
	get: return fase == "golpe"
var _apagada_t: float = 0.0
var _afectados: Dictionary = {}
var _avance_roca: int = 0
var cabeza: Node3D
var brazo: Node3D
var aviso_malla: MeshInstance3D
var material_aviso: StandardMaterial3D
var rotulo: Label3D
var barrido: float = 1.0
## 25/12/2026: el mazo ya no pinta un rectángulo amarillo: barre un surco roído, que se calienta apenas y echa polvo mientras avisa.
const SURCO: String = "res://arte/gondemunde/go_surco_mazo.glb"
const SURCO_CENTRO_X: float = 0.12       ## u: el modelo no está centrado en su origen
const SURCO_TINTE: Color = Color(1.0, 0.5, 0.15)
const MAZO_ATRAS: float = 0.2            ## rad que se echa atrás de más durante el aviso
var _surco_mat: StandardMaterial3D = null
var _polvo: CPUParticles3D = null

func preparar(p_tipo: String, p_celda: Vector2i, p_jugador: Node3D, opciones: Dictionary = {}) -> void:
	tipo = p_tipo
	celda = p_celda
	jugador = p_jugador
	dir = DIRS.get(String(opciones.get("dir", "e")), Vector2i(1, 0))
	largo = clampi(int(opciones.get("largo", 2)), 1, 8)
	descanso = maxf(0.3, float(opciones.get("cada", DESCANSO)))
	abajo = maxf(0.2, float(opciones.get("dura", GOLPE)))
	position = Terreno3D.centro_de(celda, Terreno3D.y_pies(celda) if Terreno3D.hay_mundo() else Terreno3D.alto_suelo)
	# El dibujo va en +X local: se gira hacia `dir` (n = -Z).
	rotation.y = atan2(-float(dir.y), float(dir.x))
	tiempo = maxf(0.0, float(opciones.get("desfase", 0.0)))

func _ready() -> void:
	_dibujar()
	if tipo != "pinchos" and fase == "reposo" and tiempo <= 0.0: fase = "aviso"

func _process(delta: float) -> void:
	actualizar(delta)
	_animar()

func dir3() -> Vector3:
	return Vector3(float(dir.x), 0.0, float(dir.y))

func actualizar(delta: float) -> void:
	if not habilitada:
		return
	if _apagada_t > 0.0:
		_apagada_t -= delta
		if _apagada_t <= 0.0: encender()
		return
	if not activa:
		return
	if not is_instance_valid(jugador) and is_inside_tree():
		# Como pieza del puzle no recibe a la jugadora: la busca en el lanzador, como las placas.
		var lanz: Node = get_tree().get_first_node_in_group("spellcaster")
		if lanz != null and lanz.get("jugador") != null: jugador = lanz.get("jugador") as Node3D
	var con_peso: bool = hay_peso()
	if con_peso != atascada_ya:
		atascada_ya = con_peso
		atasco_cambio.emit(con_peso)
	if con_peso:
		_salir_de_golpe()
		fase = "atascada"
		tiempo = 0
		return
	if fase == "atascada":
		fase = "reposo"
		tiempo = 0
	tiempo += delta
	match fase:
		"reposo":
			if (tipo == "pinchos" and _alguien_encima()) or (tipo != "pinchos" and tiempo >= descanso):
				fase = "aviso"
				tiempo = 0
				_baja_sonada = false
				if tipo == "pinchos": Sfx.play(self, "pinchos_aviso")      # 6/12 revisión SFX H01: un clic al entrar en aviso
		"aviso":
			# 6/12 revisión SFX H02: la cabeza de la prensa cae de golpe al empezar «golpe» (no hay animación de bajada); el
			# descenso suena justo antes, para que el golpe caiga al final de su sonido. Una vez por ciclo.
			if tipo == "prensa" and not _baja_sonada and tiempo >= duracion_aviso() - PRENSA_BAJA_ANTES:
				_baja_sonada = true
				Sfx.play(self, "prensa_baja")
			if tiempo >= duracion_aviso():
				fase = "golpe"
				tiempo = 0
				barrido *= -1.0
				golpes.clear()
				_afectados.clear()
				_avance_roca = 0
				if tipo == "prensa": add_to_group("peso")
				_sonar_inicio_golpe()
				golpea.emit()
		"golpe":
			var punto: Vector3 = punto_peligro()
			if tipo == "roca":
				_rueda_segun_velocidad(punto, delta)
				# La roca avanza casilla a casilla; lo que la para (muro, roca, jarrón) recibe el golpe.
				var paso: int = clampi(int(tiempo / duracion_golpe() * float(largo) + 0.5), 0, largo)
				while _avance_roca < paso:
					_avance_roca += 1
					var c: Vector2i = celda + dir * _avance_roca
					if (Terreno3D.hay_mundo() and Terreno3D.bloqueada(c)) or _hay_rompible(c):
						_afectar(c, punto)
						Sfx.play(self, "roca_choca")      # 6/12 revisión SFX H04: un golpe al chocar, uno por golpe (se sale de la fase aquí mismo)
						_salir_de_golpe()
						fase = "recuperacion"
						tiempo = 0
						return
			else:
				for c in celdas_golpe(): _afectar(c, punto)
			# 7/12: la prensa no hiere durante el aviso (no llega aquí); en el golpe, durante PRENSA_VENTANA_IMPACTO (de serie, toda la fase).
			var hiere: bool = tipo != "prensa" or tiempo <= PRENSA_VENTANA_IMPACTO
			if hiere: _golpear(jugador, punto)
			if hiere and is_inside_tree():
				for enemigo in get_tree().get_nodes_in_group("combate3d"):
					if enemigo is Combate3D and not enemigo.muerto and enemigo.pj != null and _cerca(enemigo.pj, punto, 0.55):
						if not golpes.has(enemigo.get_instance_id()):
							golpes[enemigo.get_instance_id()] = true
							enemigo.receive_damage(DANO[tipo])
			if tiempo >= duracion_golpe():
				_salir_de_golpe()
				fase = "recuperacion"
				tiempo = 0
		"recuperacion":
			if tiempo >= RECUPERACION:
				fase = "reposo"
				tiempo = 0

func _salir_de_golpe() -> void:
	if is_in_group("peso"): remove_from_group("peso")
	_parar_rueda()


# ---- Sonido (6/12/2026, revisión SFX: casos H01-H04) ----
## s antes del golpe a los que suena la bajada de la prensa (dura 0,5 s: el golpe llega al acabar).
const PRENSA_BAJA_ANTES: float = 0.5
## Casillas/s de la roca a las que el bucle de rodadura suena a tono 1 y a su volumen de catálogo (hoy rueda a 1 casilla/s).
const ROCA_V_REF: float = 1.0
var _baja_sonada: bool = false
var _rueda: AudioStreamPlayer3D = null
var _rueda_pos: Vector3 = Vector3.INF
var _rueda_db: float = 0.0


## Lo que suena al empezar la fase «golpe»: pinchos fuera, prensa que contacta (su cabeza está abajo desde este fotograma),
## mazo que arranca (aviso: solo cuando inicia el movimiento, nota de Pablo en H03) y la rodadura de la roca.
func _sonar_inicio_golpe() -> void:
	match tipo:
		"pinchos": Sfx.play(self, "pinchos_salida")
		"prensa": Sfx.play(self, "prensa_golpe")
		"pendulo": Sfx.play(self, "mazo_inicia")
		"roca":
			_parar_rueda()
			_rueda = Sfx3D.ambiente(self, "roca_rueda")
			_rueda_pos = Vector3.INF
			if _rueda != null:
				_rueda_db = _rueda.volume_db
				_rueda.volume_db = _rueda_db - 18.0        # arranca casi en silencio; sube con la velocidad


## Tono y volumen del bucle de rodadura según la velocidad real de la roca (u/s), medida entre fotogramas.
func _rueda_segun_velocidad(punto: Vector3, delta: float) -> void:
	if _rueda == null or not is_instance_valid(_rueda):
		return
	if _rueda_pos != Vector3.INF and delta > 0.0:
		var k: float = clampf(punto.distance_to(_rueda_pos) / delta / (ROCA_V_REF * Terreno3D.casilla), 0.0, 1.3)
		_rueda.pitch_scale = lerpf(0.7, 1.0, minf(k, 1.0)) + maxf(k - 1.0, 0.0) * 0.5
		_rueda.volume_db = _rueda_db + linear_to_db(maxf(k, 0.05))
	_rueda_pos = punto


## Apaga la rodadura con fundido (Sfx3D.parar): al chocar, al acabar el recorrido, al atascarse o al apagarse.
func _parar_rueda() -> void:
	if _rueda != null:
		Sfx3D.parar(_rueda)
		_rueda = null

## Segundos de aviso: los de siempre, y en la prensa al menos PRENSA_AVISO_MIN (7/12, legibilidad).
func duracion_aviso() -> float:
	return maxf(AVISO, PRENSA_AVISO_MIN) if tipo == "prensa" else AVISO

## Altura del bloque de la prensa y desplazamiento lateral (temblor) según la fase y el tiempo. Función pura de fase/tiempo.
func prensa_pose() -> Vector3:
	match fase:
		"aviso":
			var a: float = duracion_aviso()
			var t_caida: float = a - PRENSA_BAJADA
			var tope: float = PRENSA_ARRIBA + PRENSA_SUBE_ANTES
			if tiempo < PRENSA_SUBE_T:
				var u: float = clampf(tiempo / PRENSA_SUBE_T, 0.0, 1.0)
				return Vector3(0.0, PRENSA_ARRIBA + PRENSA_SUBE_ANTES * (1.0 - (1.0 - u) * (1.0 - u)), 0.0)
			if tiempo < t_caida:
				var k: float = clampf((tiempo - PRENSA_SUBE_T) / maxf(t_caida - PRENSA_SUBE_T, 0.01), 0.0, 1.0)
				var amp: float = PRENSA_TIEMBLA * k
				return Vector3(sin(tiempo * PRENSA_TIEMBLA_FREC) * amp, tope, sin(tiempo * PRENSA_TIEMBLA_FREC * 0.83 + 1.7) * amp)
			var c: float = clampf((tiempo - t_caida) / PRENSA_BAJADA, 0.0, 1.0)
			return Vector3(0.0, lerpf(tope, PRENSA_ABAJO, c * c), 0.0)
		"golpe":
			var rebote: float = PRENSA_REBOTE * sin(clampf(tiempo / PRENSA_REBOTE_T, 0.0, 1.0) * PI)
			var sac: float = PRENSA_SACUDIDA * clampf(1.0 - tiempo / PRENSA_SACUDIDA_T, 0.0, 1.0)
			return Vector3(sin(tiempo * 70.0) * sac, PRENSA_ABAJO + rebote, cos(tiempo * 63.0) * sac)
		"recuperacion":
			var s: float = clampf(tiempo / RECUPERACION, 0.0, 1.0)
			return Vector3(0.0, lerpf(PRENSA_ABAJO, PRENSA_ARRIBA, s * s * (3.0 - 2.0 * s)), 0.0)
	return Vector3(0.0, PRENSA_ARRIBA, 0.0)

func duracion_golpe() -> float:
	return float(largo) if tipo == "roca" else (1.4 if tipo == "pendulo" else abajo)

## Las casillas que barre el golpe (las de la roca, las de su recorrido).
func celdas_golpe() -> Array:
	match tipo:
		"pendulo": return [celda - dir, celda, celda + dir]
		"roca":
			var r: Array = []
			for i in range(1, largo + 1): r.append(celda + dir * i)
			return r
	return [celda]

func punto_peligro() -> Vector3:
	if tipo == "roca": return global_position + dir3() * clampf(tiempo / duracion_golpe(), 0, 1) * Terreno3D.casilla * float(largo)
	if tipo == "pendulo": return global_position + dir3() * sin((clampf(tiempo / 1.4, 0, 1) - 0.5) * PI) * Terreno3D.casilla * 0.9 * barrido
	return global_position

## Lo que atasca: algo con peso en su casilla (o, el mazo, a sus lados; la roca, en su recorrido).
func hay_peso() -> bool:
	if not is_inside_tree(): return false
	var vigiladas: Array = celdas_golpe() if tipo != "prensa" and tipo != "pinchos" else [celda]
	if tipo == "pendulo": vigiladas = [celda - dir, celda, celda + dir]
	for peso in get_tree().get_nodes_in_group("peso"):
		if peso == self or not (peso is Node3D): continue
		if Terreno3D.celda_de((peso as Node3D).global_position) in vigiladas:
			return true
	# 6/12/2026 (Pablo: «toda tierra que esté en esa casilla hará de peso»; playtest: «que suelo + tierra bloquee los pinchos»): también atasca la tierra de un hechizo que no es un nodo «peso»
	# (la capa de tierra + suelo, el muro, las púas mientras están fuera). La misma pregunta que hace la placa de peso.
	for grupo in ["spellcaster", "player"]:
		for n in get_tree().get_nodes_in_group(grupo):
			if n != null and n.has_method("hay_tierra_en"):
				for c in vigiladas:
					if bool(n.call("hay_tierra_en", c)):
						return true
				return false
	return false

func _alguien_encima() -> bool:
	if _cerca(jugador, global_position, 0.6): return true
	if not is_inside_tree(): return false
	for enemigo in get_tree().get_nodes_in_group("combate3d"):
		if enemigo is Combate3D and not enemigo.muerto and enemigo.pj != null and _cerca(enemigo.pj, global_position, 0.6):
			return true
	return false

## Una vez por golpe y casilla: rompe lo explosionable, rasga cuerdas y la prensa prende barriles.
func _afectar(c: Vector2i, punto: Vector3) -> void:
	if _afectados.has(c) or not is_inside_tree(): return
	_afectados[c] = true
	for n in get_tree().get_nodes_in_group("explosionable"):
		if n is Node3D and is_instance_valid(n) and _celda_de(n) == c and n.has_method("recibir_explosion"):
			if n is MuroAgrietado3D:
				(n as MuroAgrietado3D).causa_externa = {"por": "trampa", "forma": tipo, "causante_id": "" if str(name).begins_with("@") else str(name)}
			n.call("recibir_explosion", punto)
	for n in get_tree().get_nodes_in_group(Reactivo3D.GRUPO_ARDE):
		if n is Cuerda3D and is_instance_valid(n) and (n as Cuerda3D).celda == c:
			(n as Cuerda3D).quemar()
	if tipo == "prensa":
		for n in get_tree().get_nodes_in_group("barriles_polvora"):
			if n is Node3D and is_instance_valid(n) and _celda_de(n) == c and n.has_method("encender"):
				n.call("encender")

## Algo que la roca rompe al chocar (muro agrietado entero, jarrón, caja): la para aunque la casilla no conste como bloqueada.
func _hay_rompible(c: Vector2i) -> bool:
	if not is_inside_tree(): return false
	for n in get_tree().get_nodes_in_group("explosionable"):
		if n is Node3D and is_instance_valid(n) and _celda_de(n) == c and not bool(n.get("roto_ya")):
			return true
	return false


func _celda_de(n: Node) -> Vector2i:
	var c: Variant = n.get("celda")
	if c is Vector2i: return c
	return Terreno3D.celda_de((n as Node3D).global_position)

func _cerca(actor: Node3D, punto: Vector3, radio: float) -> bool:
	if not is_instance_valid(actor): return false
	var cuerpo: Node3D = actor.get("pj") as Node3D if actor.get("pj") != null else actor
	var d: Vector3 = cuerpo.global_position - punto
	return absf(d.y) < 1.3 and Vector2(d.x, d.z).length() < Terreno3D.casilla * radio

func _golpear(actor: Node3D, punto: Vector3) -> void:
	if not _cerca(actor, punto, 0.55) or golpes.has(actor.get_instance_id()): return
	golpes[actor.get_instance_id()] = true
	if actor.has_method("recibir_dano"):
		actor.recibir_dano(DANO[tipo], punto + Vector3(0, 1, -0.5), true)      # 5/12: pinchos, prensa y péndulo atraviesan la guardia
		impactos += 1

## Acciones del puzle: `apagar(s)` (sin s, hasta `encender`) y `encender`.
func apagar(segundos: float = 0.0) -> void:
	activa = false
	_salir_de_golpe()
	fase = "reposo"
	tiempo = 0
	_apagada_t = segundos

func encender() -> void:
	activa = true
	_apagada_t = 0.0

func _pieza(malla: Mesh, pos: Vector3, color: Color, padre: Node3D = null) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = malla
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 0.85
	mi.material_override = mat
	mi.position = pos
	(padre if padre != null else self).add_child(mi)
	return mi

func _caja(tam: Vector3, pos: Vector3, padre: Node3D = null) -> MeshInstance3D:
	var m := BoxMesh.new()
	m.size = tam
	return _pieza(m, pos, Color(0.37, 0.34, 0.3), padre)

## 3/12/2026 (Pablo: «Sí, móntalas»): MODELOS de las trampas, de los sets de Meshy arreglados según sus conceptos (arte/meshy/trampas/,
## LEEME.md). Pinchos = la placa de 9 agujeros con un pincho en cada uno; prensa = dos pilares con guía y el bloque de orejetas que baja
## entre ellos; mazo = el poste con brazo, el mango de horquilla colgado de su pasador y el bloque de encaje como cabeza. Escala UNIFORME
## (regla de Pablo). Si falta un GLB, las cajas y conos de antes.
const MODELO: String = "res://arte/meshy/trampas/piezas/%s.glb"
const PINCHO_ALTO: float = 0.55         ## u que asoma un pincho entero
const PRENSA_ALTO_PILAR: float = 3.5
const PRENSA_ANCHO: float = 1.6         ## u del bloque de la prensa, con sus orejetas
const MAZO_PASADOR: float = 3.4         ## altura del eje del mazo (la de `brazo`)
const MAZO_MANGO: float = 2.45
const MAZO_CABEZA: float = 1.05
var _con_modelo: bool = false
var _alto_placa: float = 0.0


static func modelo(nombre: String) -> Node3D:
	var ruta: String = MODELO % nombre
	if not ResourceLoader.exists(ruta):
		return null
	var n: Node3D = (load(ruta) as PackedScene).instantiate() as Node3D
	for h in n.find_children("*", "CollisionObject3D", true, false):
		h.queue_free()
	return n


## Escala uniforme para que la pieza mida `alto` de alto (base en y = 0, centrada en XZ). Devuelve su caja ya escalada.
static func a_altura(n: Node3D, alto: float) -> AABB:
	var c: AABB = Pulsador3D.aabb_de(n)
	var k: float = alto / maxf(c.size.y, 0.001)
	n.scale = Vector3.ONE * k
	n.position = Vector3(-c.get_center().x * k, -c.position.y * k, -c.get_center().z * k)
	return AABB(c.position * k, c.size * k)


## Los modelos de las trampas; false si falta alguno (se dibujan las primitivas).
func _dibujar_modelo() -> bool:
	match tipo:
		"pinchos":
			var placa_m: Node3D = modelo("placa_pinchos")
			if placa_m == null or not ResourceLoader.exists(MODELO % "pincho"):
				return false
			add_child(placa_m)
			_alto_placa = Pulsador3D.encajar(placa_m, Terreno3D.casilla * 0.82)
			var paso: float = Terreno3D.casilla * 0.82 * 0.29          # los agujeros de la placa van a 0,29 de su lado (scripts/arreglar_trampas.py)
			for i in [-1, 0, 1]:
				for j in [-1, 0, 1]:
					var p: Node3D = Node3D.new()
					p.position = Vector3(float(i) * paso, 0.0, float(j) * paso)
					cabeza.add_child(p)
					var m: Node3D = modelo("pincho")
					p.add_child(m)
					a_altura(m, PINCHO_ALTO)
			return true
		"prensa":
			var bloque: Node3D = modelo("bloque_prensa")
			if bloque == null or not ResourceLoader.exists(MODELO % "pilar_guia"):
				return false
			var hueco := Node3D.new()
			cabeza.add_child(hueco)
			hueco.add_child(bloque)
			var cb: float = Pulsador3D.encajar(bloque, PRENSA_ANCHO)
			hueco.position.y = -cb * 0.5          # el centro del bloque en el origen de `cabeza` (como la caja de antes)
			for lado in [-1.0, 1.0]:
				var soporte := Node3D.new()
				add_child(soporte)
				var pil: Node3D = modelo("pilar_guia")
				soporte.add_child(pil)
				var c: AABB = a_altura(pil, PRENSA_ALTO_PILAR)
				# la guía del pilar mira a +Z del modelo: se gira hacia el bloque
				soporte.rotation.y = deg_to_rad(90.0) if lado < 0.0 else deg_to_rad(-90.0)
				soporte.position.x = lado * (PRENSA_ANCHO * 0.5 + c.size.z * 0.5 - 0.1)
			return true
		"pendulo":
			var mango: Node3D = modelo("mango_horquilla")
			var soporte_m: Node3D = modelo("poste_brazo")
			if mango == null or soporte_m == null or not ResourceLoader.exists(MODELO % "bloque_encaje"):
				return false
			# el poste con su brazo: el brazo (que en el modelo apunta a +X) se gira hacia +Z y su PASADOR queda en el eje del mazo
			var sop := Node3D.new()
			add_child(sop)
			sop.add_child(soporte_m)
			var cs: AABB = Pulsador3D.aabb_de(soporte_m)
			var k: float = MAZO_PASADOR / (cs.size.y * 0.89)          # el pasador está a ~0,89 del alto del poste
			soporte_m.scale = Vector3.ONE * k
			soporte_m.position = -cs.position * k
			var pasador := Vector3(cs.size.x * k - 0.12, MAZO_PASADOR, cs.size.z * k * 0.5)
			sop.rotation.y = deg_to_rad(-90.0)
			sop.position = -(sop.basis * pasador) + Vector3(0, MAZO_PASADOR, 0)
			# el mango cuelga del pasador (la horquilla arriba) y la cabeza encaja en su punta
			var eje := Node3D.new()
			eje.rotation.y = deg_to_rad(-90.0)
			brazo.add_child(eje)
			eje.add_child(mango)
			a_altura(mango, MAZO_MANGO)
			mango.position.y -= MAZO_MANGO
			var cabeza_m: Node3D = modelo("bloque_encaje")
			eje.add_child(cabeza_m)
			var ch: float = Pulsador3D.encajar(cabeza_m, MAZO_CABEZA)
			cabeza_m.position.y -= MAZO_MANGO + ch - 0.18
			return true
	return false


func _dibujar() -> void:
	var placa := BoxMesh.new()
	var largo_aviso: float = float(largo + 1) if tipo == "roca" else (3.0 if tipo == "pendulo" else 0.85)
	placa.size = Vector3(Terreno3D.casilla * largo_aviso, 0.035, Terreno3D.casilla * 0.8)
	aviso_malla = _pieza(placa, Vector3(Terreno3D.casilla * float(largo) * 0.5 if tipo == "roca" else 0.0, 0.06, 0), Color(0.4, 0.32, 0.15))
	material_aviso = aviso_malla.material_override as StandardMaterial3D
	material_aviso.emission_enabled = true
	cabeza = Node3D.new()
	add_child(cabeza)
	if tipo == "pendulo":
		_montar_surco()
		brazo = Node3D.new()
		brazo.position.y = MAZO_PASADOR
		add_child(brazo)
	_con_modelo = _dibujar_modelo()
	if _con_modelo:
		pass
	elif tipo == "pendulo":
		_caja(Vector3(0.14, 2.8, 0.14), Vector3(0, -1.4, 0), brazo)
		_caja(Vector3(1.0, 0.65, 0.85), Vector3(0, -2.85, 0), brazo)
		_caja(Vector3(2.4, 0.2, 0.3), Vector3(0, 3.45, 0))
	else:
		_dibujar_primitivas()
	_rotulo_y_animar()


## El surco a lo largo del vaivén (eje X local, como la placa de aviso). Sin el modelo, se queda la placa de antes.
func _montar_surco() -> void:
	if not ResourceLoader.exists(SURCO):
		return
	aviso_malla.visible = false
	var surco: Node3D = (load(SURCO) as PackedScene).instantiate() as Node3D
	surco.name = "Surco"
	surco.position = Vector3(SURCO_CENTRO_X, 0.0, 0.0)
	add_child(surco)
	_surco_mat = StandardMaterial3D.new()
	_surco_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_surco_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_surco_mat.albedo_color = Color(SURCO_TINTE, 0.0)
	var mallas: Array = surco.find_children("*", "MeshInstance3D", true, false)
	if surco is MeshInstance3D:
		mallas.append(surco)
	for n in mallas:
		(n as MeshInstance3D).material_overlay = _surco_mat
	_polvo = CPUParticles3D.new()
	_polvo.name = "Polvo"
	_polvo.emitting = false
	_polvo.amount = 36
	_polvo.lifetime = 0.55
	_polvo.local_coords = true
	_polvo.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_polvo.emission_box_extents = Vector3(Terreno3D.casilla * 1.3, 0.02, 0.45)
	_polvo.direction = Vector3.UP
	_polvo.spread = 30.0
	_polvo.initial_velocity_min = 0.25
	_polvo.initial_velocity_max = 0.7
	_polvo.gravity = Vector3(0.0, -1.2, 0.0)
	var mota := SphereMesh.new()
	mota.radius = 0.045
	mota.height = 0.09
	mota.radial_segments = 6
	mota.rings = 3
	var tierra := StandardMaterial3D.new()
	tierra.albedo_color = Color(0.62, 0.56, 0.47, 0.75)
	tierra.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mota.material = tierra
	_polvo.mesh = mota
	_polvo.position.y = 0.12
	add_child(_polvo)


func _dibujar_primitivas() -> void:
	match tipo:
		"pinchos":
			for x in [-0.42, 0.0, 0.42]:
				for z in [-0.42, 0.0, 0.42]:
					var punta := CylinderMesh.new()
					punta.top_radius = 0
					punta.bottom_radius = 0.14
					punta.height = 0.8
					_pieza(punta, Vector3(x, 0.4, z), Color(0.34, 0.4, 0.43), cabeza)
		"prensa":
			_caja(Vector3(1.5, 0.65, 1.5), Vector3.ZERO, cabeza)
			for x in [-1.0, 1.0]: _caja(Vector3(0.17, 3.5, 0.17), Vector3(x, 1.75, 0))
		"roca":
			# 2/12 (docs/ANALISIS_PLACEHOLDERS_RUINAS_2026-12-02.html): la roca estilizada `roca_est_0`, casi esférica, con el pivote en su
			# centro para que gire sobre sí misma; sin ella, la esfera de antes.
			if ResourceLoader.exists(ROCA_RODANTE):
				var modelo: Node3D = (load(ROCA_RODANTE) as PackedScene).instantiate() as Node3D
				for h in modelo.find_children("*", "CollisionObject3D", true, false):
					h.queue_free()          # solo dibujo: la trampa no bloquea
				cabeza.add_child(modelo)
				var alto: float = Pulsador3D.encajar(modelo, DIAMETRO_ROCA)
				modelo.position.y -= alto * 0.5
			else:
				var roca := SphereMesh.new()
				roca.radius = DIAMETRO_ROCA * 0.5
				roca.height = DIAMETRO_ROCA
				_pieza(roca, Vector3.ZERO, Color(0.44, 0.39, 0.32), cabeza)


func _rotulo_y_animar() -> void:
	rotulo = Label3D.new()
	rotulo.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	rotulo.font_size = 24
	rotulo.pixel_size = 0.006
	rotulo.position.y = 2.0 if tipo == "pinchos" or tipo == "roca" else 3.8
	rotulo.visible = false          # 25/12/2026: el aviso lo da la propia máquina, no un letrero (el texto se sigue poniendo)
	add_child(rotulo)
	_animar()

func _animar() -> void:
	if material_aviso == null: return
	var golpe: bool = fase == "golpe"
	var color := Color(0.3, 0.55, 0.38) if fase == "atascada" else (Color(0.95, 0.25, 0.1) if golpe else Color(0.82, 0.63, 0.25))
	if not activa: color = Color(0.25, 0.25, 0.25)
	material_aviso.emission = color
	material_aviso.emission_energy_multiplier = 0.15 if fase == "reposo" else (0.4 + absf(sin(tiempo * 12.0)) if fase == "aviso" else 0.8)
	if tipo == "prensa": _animar_aviso_prensa()
	rotulo.text = tipo.to_upper() + (" · ATASCADA" if fase == "atascada" else (" · ¡AVISO!" if fase == "aviso" else (" · PARADA" if not activa else "")))
	var hacia: float = (punto_peligro() - global_position).dot(dir3())
	match tipo:
		"pinchos":
			if _con_modelo:
				# los pinchos SUBEN por los agujeros (no se estiran): escondidos bajo la placa, las puntas asoman en el aviso, enteros en el golpe
				cabeza.position.y = _alto_placa - 0.04 if golpe else (_alto_placa - PINCHO_ALTO + 0.14 if fase == "aviso" else _alto_placa - PINCHO_ALTO - 0.03)
			else:
				cabeza.scale.y = 1.0 if golpe else 0.04
		"prensa": cabeza.position = prensa_pose()
		"pendulo": _animar_mazo(golpe, hacia)
		"roca":
			cabeza.position = Vector3(hacia, 0.65, 0) if golpe else Vector3(0, 0.65, 0)
			cabeza.rotation.z = -tiempo * 4.0 if golpe else 0.0


## 25/12/2026: en el aviso el mazo se echa atrás y vuelve (acaba donde estaba, sin salto al golpear), mientras el surco suelta polvo y se calienta apenas.
func _animar_mazo(golpe: bool, hacia: float) -> void:
	var avisa: bool = fase == "aviso" and activa
	var u: float = clampf(tiempo / duracion_aviso(), 0.0, 1.0) if avisa else 0.0
	brazo.rotation.z = asin(clampf(hacia / 2.85, -0.95, 0.95)) if golpe else barrido * (1.15 + MAZO_ATRAS * sin(u * PI))
	if _surco_mat != null:
		_surco_mat.albedo_color.a = (0.05 + 0.12 * u) if avisa else 0.0
	if _polvo != null:
		_polvo.emitting = avisa


## 7/12: el aviso del suelo de la prensa CRECE y se calienta (ámbar -> naranja) mientras se acerca la caída, con parpadeo cada vez más
## rápido; el rojo queda para el golpe. Fuera del aviso vuelve a su tamaño pequeño de reposo (suave en la recuperación).
func _animar_aviso_prensa() -> void:
	var u: float = 0.0
	match fase:
		"aviso": u = clampf(tiempo / duracion_aviso(), 0.0, 1.0)
		"golpe": u = 1.0
		"recuperacion": u = 1.0 - clampf(tiempo / RECUPERACION, 0.0, 1.0)
	var esc: float = lerpf(PRENSA_AVISO_ESCALA_INI, 1.0, u)
	aviso_malla.scale = Vector3(esc, 1.0, esc)
	if fase == "aviso" and activa:
		material_aviso.emission = Color(0.82, 0.63, 0.25).lerp(PRENSA_AVISO_COLOR_FIN, u)
		material_aviso.emission_energy_multiplier = 0.4 + u * 1.0 + absf(sin(tiempo * (8.0 + 14.0 * u))) * (0.3 + 0.7 * u)
