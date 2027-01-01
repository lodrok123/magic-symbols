extends SceneTree
## 26/12/2026 · PASO 3 del camino de gestos del Canouro: mete en presentacion/canouro_acciones.res los clips horneados en Blender
## (C34…C36) sin tocar los demás, y comprueba que los antiguos quedan idénticos.
##   tools\Godot_v4.7.2-stable_win64.exe --headless --path . --log-file <ruta absoluta>.log --script res://herramientas/importar_gestos_canouro.gd
## Solo medir el error del camino (sin escribir nada), tras `lanzar.ps1 -Modo ida_vuelta`:
##   ... --script res://herramientas/importar_gestos_canouro.gd -- ida_vuelta
##
## La conversión NO copia rotaciones locales: por cada hueso toma la deformación de piel (pose global · reposo global⁻¹) del GLB, la aplica al
## reposo global del esqueleto del juego y de ahí saca la local. Así dan igual los ejes de hueso que haya puesto Blender.

const BIBLIOTECA := "res://presentacion/canouro_acciones.res"
const CARPETA := "res://output/canouro_gestos"
const FPS := 30.0
const TOPE_MM := 2.0
const TOPE_GRADOS := 0.5
## clip nuevo → clips análogos (de ellos salen las pistas, la interpolación y el bucle; el primero manda)
const ANALOGOS := {
	"C34_Mordisco": ["C03_Zarpazo_I", "C01_Guardia"],
	"C35_Galope_cojo": ["C10_Patrulla"],
	"C36_Apunta_cojo": ["C19_Seguir_objetivo"],
}
## Lo que un hueso SIN pista puede apartarse del reposo antes de avisar (se le crea la pista).
const SIN_PISTA_U := 0.0005              ## unidades del esqueleto
const SIN_PISTA_RAD := 0.004

var _sk: Skeleton3D                      ## el esqueleto del juego (con «Jaw»)
var _escala := 1.0
var _fallos := 0


func _initialize() -> void:
	_hacer.call_deferred()


func _hacer() -> void:
	await process_frame
	load("res://presentacion/canouro_tamano.gd").JEFE = 1.70      # los topes en mm se fijaron al tamaño con que se hacen los gestos (ver exportar_gestos_canouro)
	var actor: Node3D = load("res://presentacion/canouro_actor.gd").new()
	root.add_child(actor)
	actor.call("montar")
	await process_frame
	_sk = actor.get("sk")
	_escala = (actor.get("pj") as Node3D).scale.x
	if OS.get_cmdline_user_args().has("ida_vuelta"):
		_ida_vuelta()
	else:
		_importar()
	quit(1 if _fallos > 0 else 0)


# --- el GLB de Blender ---

func _abrir(ruta: String) -> Dictionary:
	var doc := GLTFDocument.new()
	var est := GLTFState.new()
	if doc.append_from_file(ProjectSettings.globalize_path(ruta), est) != OK:
		printerr("GESTOS: no se puede leer ", ruta)
		_fallos += 1
		return {}
	var escena := doc.generate_scene(est)
	root.add_child(escena)
	var sk: Skeleton3D = escena.find_children("*", "Skeleton3D", true, false)[0]
	var ap: AnimationPlayer = escena.find_children("*", "AnimationPlayer", true, false)[0]
	# del espacio del esqueleto del GLB al del juego (Blender deja el desfase del nodo en la armadura)
	var base := Transform3D.IDENTITY
	var n: Node = sk
	while n != escena:
		base = (n as Node3D).transform * base
		n = n.get_parent()
	return {"sk": sk, "ap": ap, "base": base}


## Poses globales (en el espacio del esqueleto del juego) de todos sus huesos, en el instante `t` de un clip del GLB.
func _globales_glb(glb: Dictionary, anim: Animation, t: float) -> Array[Transform3D]:
	var sk: Skeleton3D = glb.sk
	sk.reset_bone_poses()
	for p in anim.get_track_count():
		var i := sk.find_bone(String(anim.track_get_path(p).get_concatenated_subnames()))  # ya con el nombre del GLB
		if i < 0:
			continue
		match anim.track_get_type(p):
			Animation.TYPE_POSITION_3D:
				sk.set_bone_pose_position(i, anim.position_track_interpolate(p, t))
			Animation.TYPE_ROTATION_3D:
				sk.set_bone_pose_rotation(i, anim.rotation_track_interpolate(p, t))
			Animation.TYPE_SCALE_3D:
				sk.set_bone_pose_scale(i, anim.scale_track_interpolate(p, t))
	var propias := _locales_a_globales(sk)
	var base: Transform3D = glb.base
	var r: Array[Transform3D] = []
	for i in _sk.get_bone_count():
		var j := sk.find_bone(_sk.get_bone_name(i).replace(".", "_"))       # el importador de Godot cambia «.» por «_»
		if j < 0:
			printerr("GESTOS: al GLB le falta el hueso ", _sk.get_bone_name(i))
			_fallos += 1
			r.append(_sk.get_bone_global_rest(i))
			continue
		var piel := base * propias[j] * sk.get_bone_global_rest(j).affine_inverse() * base.affine_inverse()
		r.append(piel * _sk.get_bone_global_rest(i))
	return r


static func _locales_a_globales(sk: Skeleton3D) -> Array[Transform3D]:
	var r: Array[Transform3D] = []
	r.resize(sk.get_bone_count())
	var hecho := {}
	while hecho.size() < sk.get_bone_count():
		for i in sk.get_bone_count():
			if hecho.has(i):
				continue
			var padre := sk.get_bone_parent(i)
			if padre >= 0 and not hecho.has(padre):
				continue
			var local := Transform3D(Basis(sk.get_bone_pose_rotation(i).normalized()).scaled_local(sk.get_bone_pose_scale(i)), sk.get_bone_pose_position(i))
			r[i] = local if padre < 0 else r[padre] * local
			hecho[i] = true
	return r


## Poses globales de un clip de la biblioteca del juego en el instante `t`.
func _globales_lib(anim: Animation, t: float) -> Array[Transform3D]:
	_sk.reset_bone_poses()
	for p in anim.get_track_count():
		var i := _sk.find_bone(String(anim.track_get_path(p).get_concatenated_subnames()))
		if i < 0:
			continue
		match anim.track_get_type(p):
			Animation.TYPE_POSITION_3D:
				_sk.set_bone_pose_position(i, anim.position_track_interpolate(p, t))
			Animation.TYPE_ROTATION_3D:
				_sk.set_bone_pose_rotation(i, anim.rotation_track_interpolate(p, t))
			Animation.TYPE_SCALE_3D:
				_sk.set_bone_pose_scale(i, anim.scale_track_interpolate(p, t))
	return _locales_a_globales(_sk)


# --- prueba de ida y vuelta ---

func _ida_vuelta() -> void:
	var glb := _abrir(CARPETA + "/canouro_ida_vuelta.glb")
	if glb.is_empty():
		return
	var lib: AnimationLibrary = load(BIBLIOTECA)
	var peor_mm := 0.0
	var peor_g := 0.0
	var clips := 0
	for nombre in lib.get_animation_list():
		if ANALOGOS.has(String(nombre)):
			continue
		if not (glb.ap as AnimationPlayer).has_animation(nombre):
			printerr("IDA: falta ", nombre)
			_fallos += 1
			continue
		var orig := lib.get_animation(nombre)
		var vuelta: Animation = (glb.ap as AnimationPlayer).get_animation(nombre)
		var mm := 0.0
		var grados := 0.0
		var donde_mm := ""
		var donde_g := ""
		var n := roundi(orig.length * FPS)
		for k in n + 1:                                          # cada fotograma y cada medio fotograma
			for medio: float in [0.0, 0.5]:
				var t := minf((k + medio) / FPS, orig.length)
				var a := _globales_lib(orig, t)
				var b := _globales_glb(glb, vuelta, t)
				for i in _sk.get_bone_count():
					var d := a[i].origin.distance_to(b[i].origin) * _escala * 1000.0
					var g := rad_to_deg(a[i].basis.get_rotation_quaternion().angle_to(b[i].basis.get_rotation_quaternion()))
					if d > mm:
						mm = d
						donde_mm = "%s @%.3f" % [_sk.get_bone_name(i), t]
					if g > grados:
						grados = g
						donde_g = "%s @%.3f" % [_sk.get_bone_name(i), t]
		var mal := mm >= TOPE_MM or grados >= TOPE_GRADOS
		if mal:
			_fallos += 1
		clips += 1
		peor_mm = maxf(peor_mm, mm)
		peor_g = maxf(peor_g, grados)
		print("IDA %s %-22s  %.3f mm (%s)  %.3f° (%s)" % ["MAL" if mal else "bien", nombre, mm, donde_mm, grados, donde_g])
	print("IDA Y VUELTA: %d clips, error máximo %.3f mm y %.3f° (tope %.1f mm y %.1f°), %d fuera" % [clips, peor_mm, peor_g, TOPE_MM, TOPE_GRADOS, _fallos])


# --- importar ---

func _importar() -> void:
	var glb := _abrir(CARPETA + "/canouro_horneado.glb")
	if glb.is_empty():
		return
	var lib: AnimationLibrary = load(BIBLIOTECA)
	var antes := _huellas(lib)
	for nombre: String in ANALOGOS:
		if not (glb.ap as AnimationPlayer).has_animation(nombre):
			printerr("GESTOS: el GLB no trae ", nombre)
			_fallos += 1
			return
		var nueva := _convertir(glb, nombre, lib)
		if lib.has_animation(nombre):
			lib.remove_animation(nombre)
		lib.add_animation(nombre, nueva)
	var e := ResourceSaver.save(lib, BIBLIOTECA, ResourceSaver.FLAG_COMPRESS)
	print("GESTOS: guardada la biblioteca, error ", e)
	if e != OK:
		_fallos += 1
		return
	var releida: AnimationLibrary = ResourceLoader.load(BIBLIOTECA, "", ResourceLoader.CACHE_MODE_IGNORE_DEEP)
	var despues := _huellas(releida)
	var iguales := 0
	for nombre: String in antes:
		if despues.get(nombre, "") == antes[nombre]:
			iguales += 1
		else:
			printerr("GESTOS: HA CAMBIADO ", nombre)
			_fallos += 1
	print("GESTOS: clips antiguos intactos tras guardar y releer: %d de %d · la biblioteca tiene %d" % [iguales, antes.size(), releida.get_animation_list().size()])


## Todo lo que define cada clip antiguo (longitud, bucle, pistas, tipos, interpolación y claves), en un resumen.
func _huellas(lib: AnimationLibrary) -> Dictionary:
	var r := {}
	for nombre in lib.get_animation_list():
		if ANALOGOS.has(String(nombre)):
			continue
		var a := lib.get_animation(nombre)
		var datos: Array = [a.length, a.loop_mode, a.step, a.get_track_count()]
		for p in a.get_track_count():
			datos.append_array([String(a.track_get_path(p)), a.track_get_type(p), a.track_get_interpolation_type(p), a.track_get_interpolation_loop_wrap(p),
				a.track_is_enabled(p), a.track_get_key_count(p)])
			for k in a.track_get_key_count(p):
				datos.append_array([a.track_get_key_time(p, k), a.track_get_key_value(p, k), a.track_get_key_transition(p, k)])
		r[String(nombre)] = var_to_bytes(datos).hex_encode().sha256_text()
	return r


func _convertir(glb: Dictionary, nombre: String, lib: AnimationLibrary) -> Animation:
	var analogo := lib.get_animation(ANALOGOS[nombre][0])
	var origen: Animation = (glb.ap as AnimationPlayer).get_animation(nombre)
	# pistas: la unión de las de los análogos, en su orden
	var pistas: Array = []          # [ruta, tipo, interpolación]
	var vistas := {}
	for otro: String in ANALOGOS[nombre]:
		var a := lib.get_animation(otro)
		for p in a.get_track_count():
			var clave := "%s|%d" % [a.track_get_path(p), a.track_get_type(p)]
			if not vistas.has(clave):
				vistas[clave] = true
				pistas.append([a.track_get_path(p), a.track_get_type(p), a.track_get_interpolation_type(p)])
	var largo := analogo.length
	if nombre == "C34_Mordisco":
		largo = 1.0
	var n := roundi(largo * FPS)
	var locales: Array = []          # fotograma → hueso → Transform3D
	for k in n + 1:
		var g := _globales_glb(glb, origen, minf(k / FPS, origen.length))
		var l: Array[Transform3D] = []
		for i in _sk.get_bone_count():
			var padre := _sk.get_bone_parent(i)
			l.append(g[i] if padre < 0 else g[padre].affine_inverse() * g[i])
		locales.append(l)
	# pistas que hagan falta además: huesos que se mueven y el análogo no anima
	for i in _sk.get_bone_count():
		var ruta := NodePath(".:" + _sk.get_bone_name(i))
		var reposo := _sk.get_bone_rest(i)
		var mueve_p := false
		var mueve_r := false
		for k in n + 1:
			var x: Transform3D = locales[k][i]
			mueve_p = mueve_p or x.origin.distance_to(reposo.origin) > SIN_PISTA_U
			mueve_r = mueve_r or x.basis.get_rotation_quaternion().angle_to(reposo.basis.get_rotation_quaternion()) > SIN_PISTA_RAD
		for par in [[mueve_p, Animation.TYPE_POSITION_3D], [mueve_r, Animation.TYPE_ROTATION_3D]]:
			var clave := "%s|%d" % [ruta, par[1]]
			if par[0] and not vistas.has(clave):
				vistas[clave] = true
				pistas.append([ruta, par[1], Animation.INTERPOLATION_LINEAR])
				print("GESTOS %s: pista añadida %s %s" % [nombre, _sk.get_bone_name(i), "posición" if par[1] == Animation.TYPE_POSITION_3D else "giro"])
	var r := Animation.new()
	r.length = largo
	r.step = analogo.step
	r.loop_mode = Animation.LOOP_NONE if nombre == "C34_Mordisco" else analogo.loop_mode
	for pista: Array in pistas:
		var i := _sk.find_bone(String((pista[0] as NodePath).get_concatenated_subnames()))
		var p := r.add_track(pista[1])
		r.track_set_path(p, pista[0])
		var previo := Quaternion.IDENTITY
		var valores: Array = []
		for k in n + 1:
			var x: Transform3D = locales[k][i]
			if pista[1] == Animation.TYPE_POSITION_3D:
				valores.append(x.origin)
			elif pista[1] == Animation.TYPE_SCALE_3D:
				valores.append(x.basis.get_scale())
			else:
				var q := x.basis.get_rotation_quaternion()
				if k > 0 and q.dot(previo) < 0.0:
					q = -q
				previo = q
				valores.append(q)
		var constante := valores.all(func(v: Variant) -> bool: return v.is_equal_approx(valores[0]))
		# «al más próximo» solo vale si el valor no cambia; si cambia, recta
		r.track_set_interpolation_type(p, pista[2] if constante or pista[2] != Animation.INTERPOLATION_NEAREST else Animation.INTERPOLATION_LINEAR)
		for k in n + 1:
			var t := minf(k / FPS, largo)
			match pista[1]:
				Animation.TYPE_POSITION_3D: r.position_track_insert_key(p, t, valores[k])
				Animation.TYPE_SCALE_3D: r.scale_track_insert_key(p, t, valores[k])
				_: r.rotation_track_insert_key(p, t, valores[k])
	print("GESTOS %s: %.2f s, %d pistas, %d claves, bucle %d" % [nombre, r.length, r.get_track_count(), n + 1, r.loop_mode])
	return r
