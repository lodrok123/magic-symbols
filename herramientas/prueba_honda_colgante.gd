extends SceneTree
## PRUEBA de la honda del goblin hondero (jugador/honda_colgante_3d.gd): con los clips prestados (golpe, morir, quemarse…) la honda cuelga de la mano.
##   godot --headless --path . --script res://herramientas/prueba_honda_colgante.gd
## Todo se mide en el espacio del esqueleto (Y arriba), con el Pj3D real y la pose que deja su árbol de animación.

const RUTA_GLB: String = "res://arte/modelos/goblin_hondero.glb"
const ROLES: Dictionary = {"idle": "Idle", "walk": "Walking", "run": "Running", "attack": "DisparoHonda", "hit": "kim_golpe",
	"death": "kim_morir", "mano_quemada": "kim_quemarse"}
const PROPIOS: Array = ["Idle", "Walking", "Running", "DisparoHonda"]
const MITAD_GIRO: float = 0.6            ## fracción de DisparoHonda con la honda girando y la piedra dentro
const PASO: float = 0.05                 ## s entre muestras de un clip
const DIR_Y_MAX: float = -0.9            ## con la mano alta, mano → bolsa tiene que apuntar hacia abajo al menos así
const SUELO_TOL: float = -0.02
const SUELO_APOYO: float = 0.03          ## = honda_colgante_3d.SUELO_MIN

var _fallos: int = 0


func _ok(c: bool, m: String) -> void:
	if c:
		print("OK    ", m)
	else:
		_fallos += 1
		print("FALLO ", m)


func _cargar(id: String) -> Pj3D:
	var pj := Pj3D.new()
	root.add_child(pj)
	_ok(pj.cargar(id), "%s carga" % id)
	return pj


func _esqueleto(pj: Pj3D) -> Skeleton3D:
	return pj.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D


func _anim(pj: Pj3D, clip: String) -> Animation:
	return (pj.find_children("*", "AnimationPlayer", true, false)[0] as AnimationPlayer).get_animation(clip)


## Pista de `hueso` del tipo dado en `an`, o -1.
func _pista(an: Animation, hueso: String, tipo: int) -> int:
	for t in an.get_track_count():
		if an.track_get_type(t) == tipo and String(an.track_get_path(t)).get_slice(":", 1) == hueso:
			return t
	return -1


func _cuantas_pistas(an: Animation, hueso: String) -> int:
	var n: int = 0
	for t in an.get_track_count():
		if an.track_get_type(t) == Animation.TYPE_ROTATION_3D and String(an.track_get_path(t)).get_slice(":", 1) == hueso:
			n += 1
	return n


## Clips que no tienen exactamente una pista de giro de honda_mano.
func _mal_contados(pj: Pj3D) -> PackedStringArray:
	var mal: PackedStringArray = []
	for clip in pj.lista_clips():
		var n: int = _cuantas_pistas(_anim(pj, clip), "honda_mano")
		if n != 1:
			mal.append("%s=%d" % [clip, n])
	return mal


## Pistas de cada clip, para ver que colgar otra vez no añade ninguna.
func _totales(pj: Pj3D) -> Dictionary:
	var r: Dictionary = {}
	for clip in pj.lista_clips():
		r[clip] = _anim(pj, clip).get_track_count()
	return r


## Pone el clip en el instante `t` con el AnimationPlayer suelto.
func _poner(ap: AnimationPlayer, clip: String, t: float) -> void:
	ap.play(clip)
	ap.seek(t, true)


## {«hueso:tipo»: claves} de las pistas de la honda en `an`.
func _pistas_honda(an: Animation) -> Dictionary:
	var r: Dictionary = {}
	for t in an.get_track_count():
		var hueso: String = String(an.track_get_path(t)).get_slice(":", 1)
		if not hueso.begins_with("honda_"):
			continue
		var claves: Array = []
		for k in an.track_get_key_count(t):
			claves.append([an.track_get_key_time(t, k), an.track_get_key_value(t, k)])
		r["%s:%d" % [hueso, an.track_get_type(t)]] = claves
	return r


func _initialize() -> void:
	await process_frame
	var pj: Pj3D = _cargar("goblin_hondero")
	await process_frame
	var sk: Skeleton3D = _esqueleto(pj)

	# 1 · roles
	for rol in ROLES:
		_ok(pj.clip_de(rol) == ROLES[rol], "1 rol %s -> «%s» (esperado «%s»)" % [rol, pj.clip_de(rol), ROLES[rol]])

	# Todos los clips tienen una sola pista de giro de honda_mano: horneada en los prestados y de una sola clave (reposo) en los propios, que la llevan rígida.
	_ok(_mal_contados(pj).is_empty(), "cada clip tiene una sola pista de honda_mano %s" % [_mal_contados(pj)])

	var largo: float = preload("res://jugador/honda_colgante_3d.gd").largo(sk)
	print("      la honda cuelga %.3f por debajo de honda_mano en reposo" % largo)

	# 2 y 3 · la honda en los clips prestados. Se parte de DisparoHonda para que no queden poses suyas puestas en la cuerda.
	for rol in ["hit", "mano_quemada", "death"]:
		pj.pose_fija("attack", 0.9)
		await process_frame
		var an: Animation = _anim(pj, pj.clip_de(rol))
		var peor_dir: float = -1.0
		var altas: int = 0
		var exceso: float = INF                # lo que sobra hasta el tope del suelo en la peor muestra (negativo = lo pasa)
		var mano_peor: float = 0.0
		var muestras: int = 0
		var arriba: int = 0
		var minimo: float = INF
		var mano_min: float = INF
		var t: float = 0.0
		while true:
			pj.pose_fija(rol, t)
			await process_frame
			var mano: Vector3 = sk.get_bone_global_pose(sk.find_bone("honda_mano")).origin
			var bolsa: Vector3 = sk.get_bone_global_pose(sk.find_bone("honda_bolsa")).origin
			muestras += 1
			mano_min = minf(mano_min, mano.y)
			if mano.y - largo >= SUELO_APOYO:
				altas += 1
				# El centro de la bolsa: `honda_bolsa` es su borde y en reposo ya está a 28° de la vertical.
				var centro: Vector3 = (bolsa + sk.get_bone_global_pose(sk.find_bone("honda_c1")).origin) * 0.5
				peor_dir = maxf(peor_dir, (centro - mano).normalized().y)
				if centro.y >= mano.y:
					arriba += 1
			var bajo: float = INF
			for b in sk.get_bone_count():
				if sk.get_bone_name(b).begins_with("honda_"):
					bajo = minf(bajo, sk.get_bone_global_pose(b).origin.y)
			minimo = minf(minimo, bajo)
			# Si la mano del clip ya está bajo el suelo, la honda no puede bajar más que ella (con el mismo margen).
			var sobra: float = bajo - (minf(mano.y, 0.0) + SUELO_TOL)
			if sobra < exceso:
				exceso = sobra
				mano_peor = mano.y
			if t >= an.length - 0.001:
				break
			t = minf(t + PASO, an.length - 0.0005)
		print("      %s: %d muestras, %d con la mano alta, mano mínima y=%.3f, honda mínima y=%.3f, peor dirección y=%.3f" % [
			pj.clip_de(rol), muestras, altas, mano_min, minimo, peor_dir])
		if rol != "death":
			_ok(altas > 0 and arriba == 0 and peor_dir < DIR_Y_MAX,
				"2 %s: con la mano alta la bolsa cuelga por debajo (peor y=%.3f, tope %.1f)" % [pj.clip_de(rol), peor_dir, DIR_Y_MAX])
		else:
			_ok(exceso >= 0.0, "3 %s: la honda no baja más que el suelo o la mano (honda mínima y=%.3f, mano mínima y=%.3f; en la peor muestra sobran %.3f con la mano en y=%.3f)" % [
				pj.clip_de(rol), minimo, mano_min, exceso, mano_peor])

	# 4 · los clips propios son los del GLB (cargado aparte, sin la caché de recursos)
	var limpio: Node = (ResourceLoader.load(RUTA_GLB, "", ResourceLoader.CACHE_MODE_IGNORE_DEEP) as PackedScene).instantiate()
	var ap_l: AnimationPlayer = limpio.find_children("*", "AnimationPlayer", true, false)[0] as AnimationPlayer
	for clip in PROPIOS:
		var a: Animation = ap_l.get_animation(clip)
		var b2: Animation = _anim(pj, clip)
		var del_glb: Dictionary = _pistas_honda(a)
		var del_pj: Dictionary = _pistas_honda(b2)
		var cambiadas: PackedStringArray = []
		var anadidas_mal: PackedStringArray = []
		for k in del_glb:
			if not del_pj.has(k) or del_pj[k] != del_glb[k]:
				cambiadas.append(k)
		for k in del_pj:
			if not del_glb.has(k) and (del_pj[k] as Array).size() != 1:
				anadidas_mal.append(k)
		_ok(a != b2 and not del_glb.is_empty() and cambiadas.is_empty() and anadidas_mal.is_empty(),
			"4 %s: las %d pistas de honda del GLB no cambian %s; las %d añadidas son de una clave %s" % [clip, del_glb.size(), cambiadas, del_pj.size() - del_glb.size(), anadidas_mal])
	limpio.free()

	# 5 · otro goblin no gana nada
	var otro: Pj3D = _cargar("goblin_archer_chibi")
	var con_honda: PackedStringArray = []
	for clip in otro.lista_clips():
		var an_o: Animation = _anim(otro, clip)
		for tr in an_o.get_track_count():
			if String(an_o.track_get_path(tr)).contains("honda"):
				con_honda.append(clip)
				break
	_ok(otro.lista_clips().size() > 0 and con_honda.is_empty(), "5 goblin_archer_chibi sin pistas de honda %s" % [con_honda])

	# 6 · la piedra y el instante del disparo (en fracciones de la duración: el clip puede cambiar)
	var disparo: Animation = _anim(pj, "DisparoHonda")
	var te: int = _pista(disparo, "honda_piedra", Animation.TYPE_SCALE_3D)
	_ok(te >= 0, "6 DisparoHonda escala la piedra")
	if te >= 0:
		var en_giro: float = disparo.scale_track_interpolate(te, MITAD_GIRO * disparo.length).x
		_ok(absf(en_giro - 1.0) < 0.05, "6 en mitad del giro (%.2f del clip de %.2f s) la piedra está: escala %.3f" % [MITAD_GIRO, disparo.length, en_giro])
		var suelta: float = -1.0             # primera fracción, pasada la mitad del giro, en la que la piedra ya no está
		for k in range(int(MITAD_GIRO * 1000.0), 1001):
			if disparo.scale_track_interpolate(te, k / 1000.0 * disparo.length).x < 0.5:
				suelta = k / 1000.0
				break
		_ok(absf(suelta - pj.momento_golpe("attack")) < 0.02,
			"6 la piedra sale en la fracción %.3f y momento_golpe(attack) = %.3f" % [suelta, pj.momento_golpe("attack")])
	for clip in pj.lista_clips():
		if PROPIOS.has(clip):
			continue
		var an_p: Animation = _anim(pj, clip)
		var tp: int = _pista(an_p, "honda_piedra", Animation.TYPE_SCALE_3D)
		var mayor: float = INF
		if tp >= 0:
			mayor = 0.0
			for k in an_p.track_get_key_count(tp):
				mayor = maxf(mayor, (an_p.track_get_key_value(tp, k) as Vector3).x)
		_ok(mayor < 0.01, "6 %s: la honda va vacía (escala de la piedra %.3f)" % [clip, mayor])

	# 7 · con el árbol apagado (laboratorios, capturas) un clip no hereda la honda del anterior
	var ap: AnimationPlayer = pj.find_children("*", "AnimationPlayer", true, false)[0] as AnimationPlayer
	pj.arbol().active = false
	ap.active = true                 # montar el árbol lo deja apagado; los laboratorios lo encienden así
	var mano_i: int = sk.find_bone("honda_mano")
	var piedra_i: int = sk.find_bone("honda_piedra")
	var q_reposo: Quaternion = sk.get_bone_rest(mano_i).basis.get_rotation_quaternion()
	_poner(ap, "kim_morir", ap.get_animation("kim_morir").length * 0.9)
	var antes: float = rad_to_deg(sk.get_bone_pose_rotation(mano_i).angle_to(q_reposo))
	_poner(ap, "Running", 0.2)
	var despues: float = rad_to_deg(sk.get_bone_pose_rotation(mano_i).angle_to(q_reposo))
	_ok(antes > 5.0 and despues < 0.5 and sk.get_bone_pose_position(mano_i).is_equal_approx(sk.get_bone_rest(mano_i).origin),
		"7 kim_morir (honda_mano a %.1f° del reposo) y luego Running: a %.1f°" % [antes, despues])
	_poner(ap, "DisparoHonda", MITAD_GIRO * ap.get_animation("DisparoHonda").length)
	var en_disparo: float = sk.get_bone_pose_scale(piedra_i).x
	_poner(ap, "kim_golpe", 0.2)
	var tras_golpe: float = sk.get_bone_pose_scale(piedra_i).x
	_ok(absf(en_disparo - 1.0) < 0.05 and tras_golpe < 0.01,
		"7 DisparoHonda en mitad del giro (piedra %.3f) y luego kim_golpe: piedra %.3f" % [en_disparo, tras_golpe])

	# Colgar otra vez no añade nada (al final: así lo de arriba mide solo lo que hace Pj3D).
	var totales: Dictionary = _totales(pj)
	preload("res://jugador/honda_colgante_3d.gd").colgar(ap, sk)
	var otro_pj: Pj3D = _cargar("goblin_hondero")
	_ok(_totales(pj) == totales and _totales(otro_pj) == totales and _mal_contados(otro_pj).is_empty(),
		"llamarlo dos veces (y cargar otro hondero) no añade pistas")

	print("RESULTADO honda_colgante · FALLOS: %d" % _fallos)
	quit(1 if _fallos > 0 else 0)
