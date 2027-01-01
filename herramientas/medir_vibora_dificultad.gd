extends "res://herramientas/escenario_base.gd"
## 26/12/2026 · CUÁNTO CUESTA LA VÍBORA. Una jugadora automática pelea en PtViboraSurco (andando y lanzando como en el juego) y se cuenta lo que pasa.
##   godot --headless --fixed-fps 30 --path . --script res://herramientas/medir_vibora_dificultad.gd -- casos=quieta,flecha_fuego viboras=1,3 semillas=1,2,3
## Casos de movimiento (60 s, sin atacar): quieta · andando · corriendo (recto, de lado) · cambiando (corre y se da la vuelta al fijarse el aviso).
## Casos para matarla (hasta que mueren todas o MAX_S), quieta mientras muerde: flecha_fuego · flecha_agua · flecha_tierra · suelo_fuego (solo muro de fuego) · golpe_f.
## El hechizo sale ESPERA s después del último mordisco (Pablo, 25/12: entre 0,9 y 1,75). Una línea «TABLA|…» por pasada.

const ESCENA: String = "res://escenas/PruebaPtViboraSurco.tscn"
const Vibora = preload("res://escenas/pt_vibora_provisional.gd")
const ESPERA: float = 1.2
const S_MOVIMIENTO: float = 60.0
const MAX_S: float = 240.0
const MOVIMIENTO: Array = ["quieta", "andando", "corriendo", "cambiando"]
const SITIOS: Array = [Vector2(8.5, 8.5), Vector2(7.5, 10.5), Vector2(9.5, 10.5), Vector2(8.5, 5.5), Vector2(6.5, 5.5), Vector2(10.5, 5.5)]

var guion: Node = null
var _ejes: Array = []


func _escenario() -> void:
	var casos: Array = ["quieta", "andando", "corriendo", "cambiando", "flecha_fuego", "flecha_agua", "flecha_tierra", "suelo_fuego", "golpe_f"]
	var numeros: Array = [1]
	var semillas: Array = [1, 2, 3]
	for a: String in OS.get_cmdline_user_args():
		var kv: PackedStringArray = a.split("=")
		if kv.size() != 2:
			continue
		match kv[0]:
			"casos":
				casos = Array(kv[1].split(","))
			"viboras":
				numeros = Array(kv[1].split(",")).map(func(x: String) -> int: return int(x))
			"semillas":
				semillas = Array(kv[1].split(",")).map(func(x: String) -> int: return int(x))
	Flags.nuevo()
	Estado.nuevo()
	Engine.set_meta("lab_sin_raton", true)
	await cargar(ESCENA)
	if lanzador == null:
		return
	await avanzar(5)
	guion = maqueta.get_node("ViboraSurco")
	_poner(SITIOS[0])
	await avanzar(3)
	_ejes = [await _empuje(KEY_W), await _empuje(KEY_D)]
	for n in numeros:
		for caso in casos:
			for semilla in semillas:
				await _pasada(String(caso), int(n), int(semilla))


func _pasada(caso: String, numero: int, semilla: int) -> void:
	_soltar()
	guion.poner_numero(numero)
	await avanzar_s(10.0)              # sin fuego ni suelo quemado de la anterior
	guion.reiniciar()
	seed(semilla * 7919)
	var azar := RandomNumberGenerator.new()
	azar.seed = semilla * 104729
	var sitio: Vector2 = SITIOS[azar.randi_range(0, 2)] + Vector2(azar.randf_range(-0.6, 0.6), azar.randf_range(-0.4, 0.4))
	_poner(sitio)
	jugador.set("vida", 100.0)
	jugador.lavar_veneno()
	var desde: int = eventos("vibora_surco").size()
	var mata: bool = not MOVIMIENTO.has(caso)
	var ini: float = reloj.t
	var dano: float = 0.0
	var vida: float = 100.0
	var mordiscos: int = 0
	var t_mordisco: float = -1.0
	var lanzado: bool = true
	var lado := Vector3.RIGHT
	var antes_estado: Array = []
	var t_f: float = 0.0
	var t_muro: float = 0.0
	var limite: float = MAX_S if mata else S_MOVIMIENTO
	# Las que están al sol despiertan si se acerca: con tres, se pasea por los dos lados primero.
	if numero > 1:
		for p in [Vector2(5.5, 6.5), Vector2(11.5, 6.5)]:
			_poner(p)
			await avanzar_s(0.6)
		_poner(sitio)
	else:
		_poner(SITIOS[0])          # a tiro de su piedra, para que despierte
		await avanzar_s(0.3)
		_poner(sitio)
	var aviso_de: String = ""
	while reloj.t - ini < limite:
		var vivas: Array = guion.viboras.filter(func(v: Variant) -> bool: return not v.muerta)
		if vivas.is_empty():
			break
		var total: int = 0
		for v in guion.viboras:
			total += v.mordiscos
		if total > mordiscos:
			mordiscos = total
			t_mordisco = reloj.t
			lanzado = false
		var atacante: Node3D = guion.turno
		# Movimiento mientras la que ataca avisa.
		var mueve: bool = false
		if atacante != null and atacante.atacando() and ["andando", "corriendo", "cambiando"].has(caso):
			var clave: String = "%s:%d:%d" % [atacante.name, atacante.mordiscos, atacante.mordisco_n]
			if atacante.estado == Vibora.Estado.ASOMA and clave != aviso_de:
				aviso_de = clave
				lado = Vector3(-atacante.rumbo.z, 0.0, atacante.rumbo.x).normalized()
				var centro: Vector3 = Vector3(8.5 * Terreno3D.casilla, 0.0, 8.0 * Terreno3D.casilla) - jugador.position
				if lado.dot(centro) < 0.0:
					lado = -lado
			mueve = true
			var dir: Vector3 = -lado if (caso == "cambiando" and atacante.fijado) else lado
			_andar_hacia(dir, caso != "andando")
		# Sin nada delante, vuelve a la tierra de partida (si no, persiguiendo acaba en una isla de piedra y ya no la atacan).
		if not mueve and mata and atacante == null and vivas.all(func(v: Variant) -> bool: return v.bajo_tierra()):
			var vuelta := Vector3(sitio.x * Terreno3D.casilla, jugador.position.y, sitio.y * Terreno3D.casilla) - jugador.position
			if vuelta.length() > Terreno3D.casilla:
				mueve = true
				_andar_hacia(vuelta, true)
		if not mueve:
			_soltar()
		# Ataques.
		var fuera: Array = vivas.filter(func(v: Variant) -> bool: return v.estado in [Vibora.Estado.TENDIDA, Vibora.Estado.ARDIENDO])
		if caso.begins_with("flecha_") and not lanzado and reloj.t - t_mordisco >= ESPERA:
			lanzado = true
			var v: Node3D = fuera[0] if not fuera.is_empty() else (atacante if atacante != null else null)
			if v != null:
				var medio: Vector3 = v._origen + v.rumbo * Vibora.LARGO_FRANJA * Terreno3D.casilla * 0.5
				_hechizo(caso.trim_prefix("flecha_"), ["flecha"], medio - jugador.position)
		elif caso == "suelo_fuego" and reloj.t - t_muro > 1.5:
			# Un muro de fuego delante, hacia la que viene por debajo.
			for v in vivas:
				var d: Vector3 = v.position - jugador.position
				var cas: float = Vector2(d.x, d.z).length() / Terreno3D.casilla
				if v.bajo_tierra() and v._t_respeta <= 0.0 and not v.prendiendo() and cas > 1.8 and cas < 4.0:
					t_muro = reloj.t
					_hechizo("fuego", ["linea_z", "linea_z"], d)
					break
		elif caso == "golpe_f":
			# Tras el mordisco va a por ella y golpea mientras esté fuera.
			if not fuera.is_empty() and reloj.t - t_mordisco >= 0.3:
				var cerca: Vector3 = Vector3.ZERO
				var mejor: float = INF
				for p in fuera[0].partes:
					if p.activa and jugador.position.distance_to(p.position) < mejor:
						mejor = jugador.position.distance_to(p.position)
						cerca = p.position
				var d: Vector3 = cerca - jugador.position
				d.y = 0.0
				if d.length() > 0.8 * Terreno3D.casilla:
					_andar_hacia(d, true)
				elif reloj.t - t_f > 0.6 and reloj.t - t_mordisco >= ESPERA * 0.5:
					_soltar()
					t_f = reloj.t
					jugador.set("_mirada", d.normalized())
					(jugador.get("pj") as Node3D).call("mirar", d.normalized(), 0.0)
					_tecla(KEY_F, true)
					await avanzar(3)
					_tecla(KEY_F, false)
		await process_frame
		if jugador.vida < vida:
			dano += vida - jugador.vida
		vida = jugador.vida
		if vida < 45.0:
			jugador.set("vida", 100.0)
			vida = 100.0
	_soltar()
	var registro: Array = eventos("vibora_surco").slice(desde).map(func(e: Dictionary) -> Dictionary: return e.get("datos", e))
	var salidas: int = 0
	var dados: int = 0
	var fallados: int = 0
	var segundos_dados: int = 0
	var ardiendo: int = 0
	var muertas: int = 0
	for d: Dictionary in registro:
		match String(d.get("que", "")):
			"asoma":
				salidas += 1
			"sacada":
				salidas += 1
			"ardiendo":
				salidas += 1
				ardiendo += 1
			"muerde":
				if d["dio"]:
					dados += 1
					segundos_dados += 1 if int(d["numero"]) == 2 else 0
				else:
					fallados += 1
			"muere":
				muertas += 1
	var queda: float = 0.0
	for v in guion.viboras:
		if not v.muerta:
			queda += v.maestra.health
	print("vida que queda %s/%d: %.0f" % [caso, semilla, queda])
	print("TABLA|%s|%d|%d|%d|%d|%d|%.1f|%.1f|%d|%d|%d|%d" % [caso, numero, semilla, muertas, salidas, ardiendo, reloj.t - ini, dano, dados, fallados, segundos_dados, 1 if muertas == numero else 0])


# ---- Manos de la jugadora ----

func _poner(c: Vector2) -> void:
	var s: float = Terreno3D.casilla
	var p := Vector3(c.x * s, jugador.position.y, c.y * s)
	(jugador.get("pj") as Node3D).position = p
	jugador.position = p


func _andar_hacia(dir: Vector3, correr: bool) -> void:
	var d := Vector2(dir.x, dir.z).normalized()
	var w: Vector2 = _ejes[0]
	var de: Vector2 = _ejes[1]
	_tecla(KEY_W, d.dot(w) > 0.38)
	_tecla(KEY_S, d.dot(w) < -0.38)
	_tecla(KEY_D, d.dot(de) > 0.38)
	_tecla(KEY_A, d.dot(de) < -0.38)
	if correr:
		Input.action_press("correr")
	else:
		Input.action_release("correr")


func _soltar() -> void:
	for k in [KEY_W, KEY_A, KEY_S, KEY_D]:
		_tecla(k, false)
	Input.action_release("correr")


func _hechizo(elemento: String, glifos: Array, dir: Vector3) -> void:
	lanzador.tinta.actual = lanzador.tinta.maxima
	lanzador.select_page(0)
	lanzador.clear_sequence()
	lanzador.place_element(elemento)
	for g in glifos:
		lanzador.place_sigil(String(g))
	lanzador.cooldown_left[0] = 0.0
	lanzador.lanzar_pagina_ya(0, jugador.position, Vector3(dir.x, 0.0, dir.z).normalized())
