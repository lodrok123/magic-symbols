extends "res://herramientas/escenario_base.gd"
## REVISIÓN DE ANIMACIONES del canouro jefe (13/12/2026). No afirma nada: INFORMA.
##   1. Los clips que trae el modelo (arte/modelos/canouro_jefe.glb) y lo que duran.
##   2. A qué clip va cada rol de animación del juego (Pj3D.SINONIMOS) en este modelo; «—» = no hay clip.
##   3. Qué clips se llegan a VER en una pelea simulada: acecho, embestida y mordisco, golpe recibido, velo quitado, aturdido y muerte.
##   godot --headless --fixed-fps 30 --path . --script res://herramientas/revision_anim_canouro_jefe.gd

const NIVEL: String = "res://escenas/PruebaPtCanouroJefe.tscn"

var _jefe: Combate3D = null
var _vistos: Dictionary = {}       ## "momento" → {clip: fotogramas}
var _momento: String = ""


func _escenario() -> void:
	await cargar(NIVEL, false)
	if maqueta == null:
		return
	var g: Node = maqueta.get_node_or_null("CanouroJefe")
	await avanzar(20)
	_jefe = g.get("jefe") as Combate3D
	if _jefe == null:
		print("SIN JEFE")
		return
	var pj: Pj3D = _jefe.pj
	print("== 1. CLIPS DEL MODELO")
	var usados: Dictionary = {}
	var clips: PackedStringArray = pj.lista_clips()
	for c in pj.lista_clips():
		print("CLIP  %-22s %.2f s" % [c, pj._ap.get_animation(c).length])
	print("== 2. ROLES DEL JUEGO")
	var roles: Array = Pj3D.SINONIMOS.keys()
	for extra in ["empujado", "levantarse", "expuesto", "aturdido", "cast"]:
		if not roles.has(extra):
			roles.append(extra)
	for r in roles:
		var c: String = pj.clip_de(String(r))
		if c != "":
			usados[c] = true
		print("ROL   %-16s %s" % [r, c if c != "" else "—"])
	var perfil: Dictionary = MarchaCuadrupedo3D.PERFILES["canouro_jefe"]
	for k in ["clip_trote", "clip_correr", "clip_acecho"]:
		usados[String(perfil[k])] = true
		print("MARCHA %-15s %s" % [k, perfil[k]])
	print("== 3. PELEA SIMULADA")
	var j: Jugador3D = jugador as Jugador3D
	j.vida = 100000.0
	await _mirar("antes de verte (en la entrada)", 2.0)
	colocar_jugador(Vector2i(6, 4))      # a 2 casillas (4,6 u): dentro de su radio de detección (5,75 u); desde la entrada no la ve
	await _mirar("entrada (te ve)", 1.6)
	await _mirar("acecho y ataque (a oscuras)", 25.0)
	_jefe._cv2.mordiscos_parados += 1
	_jefe._cv2._rebotar(j)                # como si la burbuja le parase el mordisco (antes de quemarlo: ardiendo, cada tic de fuego le pone el gesto de golpe)
	await _mirar("aturdido (rebote en la burbuja)", 2.0)
	var hf: Hechizo = Hechizo.construir(load("res://nucleo/fire_rune.tres") as RuneData, {"flecha": 1}, 1.0)
	for r in (maqueta.get("_reactivos") as Array):
		if r.tipo == "brasero":
			r.encender_llama()
	for r in (maqueta.get("_reactivos") as Array):
		if r.tipo == "brasero":
			_jefe.position = (r as Node3D).global_position + Vector3(1.6, 0.0, 0.0)      # dentro de la luz de una antorcha
			break
	await _mirar("pierde el velo (junto a una antorcha)", 1.5)
	await _mirar("sin velo (antorchas encendidas)", 12.0)
	_jefe.golpe(hf, Vector3.RIGHT)        # los golpes de fuego, al final: ardiendo, cada tic le pone el gesto de golpe y tapa lo demás
	await _mirar("golpe recibido sin velo", 1.5)
	_jefe.health = 1.0
	_jefe.golpe(hf, Vector3.RIGHT)
	await _mirar("muerte", 4.0)
	for m in _vistos:
		var d: Dictionary = _vistos[m]
		var partes: Array = []
		for c in d:
			usados[String(c).get_slice(" ", 0)] = true
			partes.append("%s ×%d" % [c, d[c]])
		print("VISTO %-34s %s" % [m, ", ".join(partes)])
	print("PEDIDOS POR EL GUION DEL JEFE  %s" % str(g.get("clips_jefe")))
	print("== 4. CLIPS DEL MODELO QUE NO SE USAN")
	for c in clips:
		if not usados.has(c):
			print("SIN USO  %s" % c)


func _mirar(momento: String, s: float) -> void:
	_momento = momento
	_vistos[momento] = {}
	var t: float = 0.0
	while t < s:
		t += await avanzar_s(0.1)
		if not is_instance_valid(_jefe) or not is_instance_valid(_jefe.pj):
			(_vistos[momento] as Dictionary)["(nodo liberado)"] = 1
			return
		var clave: String = "%s [%s/%s]" % [_jefe.pj.clip_actual(), _jefe.pj.animacion_actual, _jefe.estado]
		(_vistos[momento] as Dictionary)[clave] = int((_vistos[momento] as Dictionary).get(clave, 0)) + 1
