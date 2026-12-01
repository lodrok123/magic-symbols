extends "res://herramientas/escenario_base.gd"
## 1/12 (Pablo, jefe elemental «SENTADO»): COMPARATIVA de los clips candidatos de Mixamo (arte/meshy/elemental_mixamo_clips.glb, traducidos al elemental por ClipsFamilia.EXTRAS) sobre el elemental
## REAL (1,7×) en la arena, con la cámara guionizada cerca. NECESITA VENTANA:
##   godot --path . --resolution 1280x720 --script res://herramientas/captura_candidatos_sentado.gd -- [clip ... | sentado+levantarse ...]
## · Un nombre de clip: una fila de 4 fotogramas (0 %, 33 %, 66 %, 100 %; los largos, solo los primeros MAX_S s) → docs/capturas/jefe_elemental/sentado_cand_<clip>.png
## · «sentado+levantarse»: una PAREJA: el sentado (bucle, 1 s) y a continuación el levantarse entero (N_FOTOS fotogramas repartidos, con `vel` si se acelera: «A+B@2.0») → sentado_cand_par_<A>__<B>.png
## Sin argumentos: todos los clips del GLB uno a uno.

const MAX_S: float = 6.0
const MEZCLA_PAR: float = 0.5            ## s de mezcla cruzada del sentado al levantarse en las parejas (la de la secuencia: ElementalJefe.SENTADO_MEZCLA_SUBE)
const N_FOTOS: int = 8
var _dir: String = "res://docs/capturas/jefe_elemental"
var _jefe: Combate3D = null


func _recorte() -> Image:
	await RenderingServer.frame_post_draw
	var img: Image = root.get_viewport().get_texture().get_image()
	var rec: Image = img.get_region(Rect2i(360, 60, 560, 600))
	rec.convert(Image.FORMAT_RGBA8)
	rec.resize(224, 240)
	return rec


func _escenario() -> void:
	Flags.nuevo()
	Estado.nuevo()
	await cargar("res://escenas/PruebaPtJefeElemental.tscn", true)
	for n in get_nodes_in_group("combate3d"):
		if (n as Combate3D).elemental and (n as Combate3D)._jefe_elem != null:
			_jefe = n as Combate3D
	if _jefe == null:
		_ok("hay jefe", false)
		return
	var je: ElementalJefe = _jefe._jefe_elem
	je.secuencia.set_process(false)
	je._despertar_pose()
	_jefe.quieto = true
	_jefe.pj.visible = true
	_jefe.respingo = Vector3.ZERO
	(jugador as Jugador3D).vida = 1.0e9
	colocar_jugador(Vector2i(11, 18))
	for cl in root.find_children("*", "CanvasLayer", true, false):
		(cl as CanvasLayer).visible = false
	maqueta.call("camara_guion", _jefe.position + Vector3(0.0, 1.0, 0.0), 6.5, 20.0)
	await avanzar_s(1.0)
	var ap: AnimationPlayer = _jefe.pj.get("_ap") as AnimationPlayer
	var pedidos: Array = []
	for a in OS.get_cmdline_user_args():
		pedidos.append(String(a))
	if pedidos.is_empty():
		for n in ap.get_animation_list():
			if not ["attack", "cast", "die", "hit_fire", "idle", "running", "walking"].has(String(n)) and not String(n).ends_with("__inverso"):
				pedidos.append(String(n))
	for p in pedidos:
		if p.contains("+"):
			await _pareja(ap, p)
		else:
			await _clip(ap, p)
	print("Fotos guardadas en ", ProjectSettings.globalize_path(_dir))


func _pedir(clip: String, bucle: int, vel: float, desde: float = 0.0, hasta: float = 0.0, mezcla: float = 0.15) -> void:
	_jefe._t_anim = 1.0e9
	_jefe.pj.set_velocidad_animacion(1.0, false)
	_jefe.pj.arbol().pedir("idle_cand", clip, {"bucle": bucle, "vel": vel, "reiniciar": true, "desde": desde, "hasta": hasta, "mezcla": mezcla})


func _volver_a_idle() -> void:
	_jefe.pj.arbol().pedir("idle", "idle", {"mezcla": 0.0, "reiniciar": true})


func _clip(ap: AnimationPlayer, clip: String) -> void:
	if not ap.has_animation(clip):
		print("FALTA ", clip)
		return
	var largo: float = ap.get_animation(clip).length
	var dur: float = minf(largo, MAX_S)
	_pedir(clip, Animation.LOOP_NONE, 1.0)
	var fila := Image.create(224 * 4, 240, false, Image.FORMAT_RGBA8)
	for k in 4:
		await avanzar(2) if k == 0 else await avanzar_s(dur / 3.0)
		fila.blit_rect(await _recorte(), Rect2i(0, 0, 224, 240), Vector2i(k * 224, 0))
	fila.save_png(_dir.path_join("sentado_cand_%s.png" % clip))
	print("foto sentado_cand_%s  (%.2f s)" % [clip, largo])
	_volver_a_idle()
	await avanzar_s(0.3)


## «sentado+levantarse[@vel]»: el sentado en bucle 1 s y luego el levantarse entero (más 1 s de idle de pie al final para ver el empalme).
func _pareja(ap: AnimationPlayer, par: String) -> void:
	var vel: float = 1.0
	var desde: float = 0.0
	var hasta: float = 0.0
	if par.contains(":"):                          # «A+B@vel:desde-hasta»: recorte del levantarse (s del clip original)
		desde = float(par.get_slice(":", 1).get_slice("-", 0))
		hasta = float(par.get_slice(":", 1).get_slice("-", 1))
		par = par.get_slice(":", 0)
	if par.contains("@"):
		vel = float(par.get_slice("@", 1))
		par = par.get_slice("@", 0)
	var s: String = par.get_slice("+", 0)
	var l: String = par.get_slice("+", 1)
	if not ap.has_animation(s) or not ap.has_animation(l):
		print("FALTA ", par)
		return
	var dur: float = ((hasta if hasta > 0.0 else ap.get_animation(l).length) - desde) / vel
	var fila := Image.create(224 * (N_FOTOS + 2), 240, false, Image.FORMAT_RGBA8)
	_pedir(s, Animation.LOOP_LINEAR, 1.0)
	await avanzar_s(1.0)
	fila.blit_rect(await _recorte(), Rect2i(0, 0, 224, 240), Vector2i(0, 0))
	_pedir(l, Animation.LOOP_NONE, vel, desde, hasta, MEZCLA_PAR)
	for k in N_FOTOS:
		await avanzar(1) if k == 0 else await avanzar_s(dur / float(N_FOTOS - 1))
		fila.blit_rect(await _recorte(), Rect2i(0, 0, 224, 240), Vector2i((k + 1) * 224, 0))
	_volver_a_idle()
	await avanzar_s(0.6)
	fila.blit_rect(await _recorte(), Rect2i(0, 0, 224, 240), Vector2i((N_FOTOS + 1) * 224, 0))
	var nombre: String = "sentado_cand_par_%s__%s%s%s.png" % [s, l, ("_x%s" % str(vel)) if vel != 1.0 else "", ("_%s-%s" % [str(desde), str(hasta)]) if hasta > 0.0 else ""]
	fila.save_png(_dir.path_join(nombre))
	print("foto %s  (levantarse %.2f s)" % [nombre, dur])
