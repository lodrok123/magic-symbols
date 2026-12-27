extends SceneTree
## COFRE RARO (27/12; docs/conceptos/cofre_raro): apertura con pestillo, resplandor del fondo y gema.
##   godot --headless --fixed-fps 30 --path . --script res://herramientas/prueba_cofre_raro.gd
## Usa `arte/piezas/cofre_raro.tscn`; si aún no existe, un cofre sintético con el mismo contrato (lo dice con un AVISO).

const RUTA: String = "res://arte/piezas/cofre_raro.tscn"

var _fallos: int = 0
var _sintetico: PackedScene = null


func _ok(nombre: String, bien: bool, info: String = "") -> void:
	print(("OK    " if bien else "FALLO ") + nombre + "  " + info)
	if not bien:
		_fallos += 1


func _initialize() -> void:
	await process_frame
	if not ResourceLoader.exists(RUTA):
		print("AVISO no existe ", RUTA, ": se prueba con un cofre SINTÉTICO")
		_sintetico = _crear_sintetico()

	await _jerarquia()
	await _apertura()
	await _final_y_cierre()
	await _gemas()
	await _gesto()
	await _velos_propios()
	await _cofre_puzle()
	await _otra_exportacion()

	print("FALLOS: %d" % _fallos)
	quit(1 if _fallos > 0 else 0)


func _nuevo() -> Node3D:
	var ps: PackedScene = _sintetico if _sintetico != null else load(RUTA) as PackedScene
	var p := ps.instantiate() as Node3D
	root.add_child(p)
	return p


func _esperar(s: float) -> void:
	await create_timer(s).timeout


func _n(p: Node, nombre: String) -> Node3D:
	return p.find_child(nombre, true, false) as Node3D


func _jerarquia() -> void:
	var p := _nuevo()
	await process_frame
	var cuerpo := _n(p, "cofre_cuerpo")
	var tapa := _n(p, "cofre_tapa")
	var pestillo := _n(p, "cofre_pestillo")
	_ok("A1 cuerpo y tapa hermanos; el pestillo es hijo de la tapa", cuerpo != null and tapa != null and pestillo != null
		and cuerpo.get_parent() == tapa.get_parent() and pestillo.get_parent() == tapa)
	var anim := p.find_children("*", "AnimationPlayer", true, false)
	_ok("A2 un solo AnimationPlayer con los tres clips", anim.size() == 1 and (anim[0] as AnimationPlayer).has_animation("cerrado")
		and (anim[0] as AnimationPlayer).has_animation("pestillo") and (anim[0] as AnimationPlayer).has_animation("abrir"))
	var gema: bool = false
	for mi: MeshInstance3D in p.find_children("*", "MeshInstance3D", true, false):
		for s in range(mi.mesh.get_surface_count()):
			var m: Material = mi.mesh.surface_get_material(s)
			gema = gema or (m != null and m.resource_name == Cofre3D.MATERIAL_GEMA)
	_ok("A3 hay un material «cofre_raro_gema»", gema)
	var c := Cofre3D.en(p)
	_ok("A4 calidad raro, un solo Cofre3D", c != null and c.calidad == "raro" and p.find_children("*", "Cofre3D", true, false).size() == 1,
		c.calidad if c != null else "sin control")
	_ok("A5 raro está entre común y épico y dura más el aviso que el común", Objetos.CALIDADES.keys() == ["comun", "raro", "epico", "legendario"]
		and float(Objetos.CALIDADES["raro"]["aviso_s"]) > float(Objetos.CALIDADES["comun"]["aviso_s"]) and float(Objetos.CALIDADES["raro"]["aviso_s"]) < float(Objetos.CALIDADES["epico"]["aviso_s"]))
	var ningun_raro: bool = true
	for id: String in Objetos.DATOS:
		ningun_raro = ningun_raro and Objetos.calidad(id) != "raro"
	_ok("A6 ningún objeto pasa a ser raro", ningun_raro)
	_ok("A7 nace cerrado y sin brillo", c.estado_nombre() == &"cerrado" and not c.esta_abierto() and _brillo(c) == null)
	p.free()


## El `material_overlay` del brillo en la malla del cuerpo del cofre que controla `c` (null = sin brillo).
func _brillo(c: Cofre3D) -> ShaderMaterial:
	return (_n(c.get_parent(), "cofre_cuerpo") as MeshInstance3D).material_overlay as ShaderMaterial


## Cuántas mallas del cofre `p` tienen algún `material_overlay`.
func _overlays(p: Node) -> int:
	var n: int = 0
	for mi: MeshInstance3D in p.find_children("*", "MeshInstance3D", true, false):
		if mi.material_overlay != null:
			n += 1
	return n


## ¿El pestillo de `p` está en la ÚLTIMA clave que le da el clip «abrir»? (si no le da ninguna, vale cualquiera)
func _en_pose_del_clip(p: Node) -> bool:
	var an: Animation = (p.find_children("*", "AnimationPlayer", true, false)[0] as AnimationPlayer).get_animation("abrir")
	var pest := _n(p, "cofre_pestillo")
	for i in range(an.get_track_count()):
		if not String(an.track_get_path(i)).contains("cofre_pestillo"):
			continue
		var v: Variant = an.track_get_key_value(i, an.track_get_key_count(i) - 1)
		match an.track_get_type(i):
			Animation.TYPE_POSITION_3D:
				if not pest.position.is_equal_approx(v):
					return false
			Animation.TYPE_ROTATION_3D:
				if pest.quaternion.angle_to(v) > 0.01:
					return false
			Animation.TYPE_SCALE_3D:
				if not pest.scale.is_equal_approx(v):
					return false
	return true


func _apertura() -> void:
	var p := _nuevo()
	await process_frame
	var c := Cofre3D.en(p)
	var cuerpo := _n(p, "cofre_cuerpo")
	var tapa := _n(p, "cofre_tapa")
	var pestillo := _n(p, "cofre_pestillo")
	var tapa0: Transform3D = tapa.transform
	var pest0: Transform3D = pestillo.transform
	var cuerpo0: Transform3D = cuerpo.global_transform
	var veces: Array = [0, 0]
	c.abriendo.connect(func() -> void: veces[0] += 1)
	c.abierto.connect(func() -> void: veces[1] += 1)
	_ok("B1 abrir() arranca y no dos veces", c.abrir() and not c.abrir())
	var t_pest: int = -1
	var t_tapa: int = -1
	var cuerpo_quieto: bool = true
	var hubo_brillo: bool = false
	var luz_max: float = 0.0
	for i in 75:                       # 2,5 s a 30 fps
		await process_frame
		if t_pest < 0 and not pestillo.transform.is_equal_approx(pest0):
			t_pest = i
		if t_tapa < 0 and not tapa.transform.is_equal_approx(tapa0):
			t_tapa = i
		cuerpo_quieto = cuerpo_quieto and cuerpo.global_transform.is_equal_approx(cuerpo0)
		var b := _brillo(c)
		if b != null and c.estado_nombre() == &"abriendo":
			var v: Variant = b.get_shader_parameter("intensidad")
			luz_max = maxf(luz_max, 0.0 if v == null else float(v))
			hubo_brillo = luz_max > 0.5
	_ok("B2 el pestillo se mueve ANTES que la tapa", t_pest >= 0 and t_tapa > t_pest, "pestillo %d · tapa %d (fotogramas)" % [t_pest, t_tapa])
	_ok("B3 el cuerpo no se mueve ni se deforma (sin squash)", cuerpo_quieto)
	_ok("B4 el brillo existe a mitad de la apertura", hubo_brillo, "intensidad máx %.2f" % luz_max)
	_ok("B5 y al final no queda ningún overlay (ni luces)", _overlays(p) == 0 and c.find_children("*", "Light3D", true, false).is_empty())
	_ok("B6 `abriendo` y `abierto` una sola vez", veces == [1, 1] and c.esta_abierto(), str(veces))
	_ok("B7 sin cubierta plana ni ráfaga de oro", c.find_child("CubiertaApertura*", false, false) == null)
	_ok("B8 abrir() ya abierto no hace nada", not c.abrir() and veces == [1, 1])
	p.free()


func _final_y_cierre() -> void:
	var a := _nuevo()
	var b := _nuevo()
	await process_frame
	var ca := Cofre3D.en(a)
	var cb := Cofre3D.en(b)
	var tapa0: Transform3D = _n(a, "cofre_tapa").transform
	var pest0: Transform3D = _n(a, "cofre_pestillo").transform
	ca.abrir()
	await _esperar(2.5)
	cb.abrir_ya()
	await process_frame
	_ok("C0 abrir_ya no pone overlay", _overlays(b) == 0)
	_ok("C0b el pestillo de «abierto» es la última clave de «abrir», abriendo y al cargar", _en_pose_del_clip(a) and _en_pose_del_clip(b))
	_ok("C1 abrir_ya deja la misma pose final que abrir", _n(a, "cofre_tapa").transform.is_equal_approx(_n(b, "cofre_tapa").transform)
		and _n(a, "cofre_pestillo").transform.is_equal_approx(_n(b, "cofre_pestillo").transform))
	_ok("C2 cargado abierto: pestillo levantado, tapa abierta y sin brillo", cb.esta_abierto() and _brillo(cb) == null
		and not _n(b, "cofre_pestillo").transform.is_equal_approx(pest0) and not _n(b, "cofre_tapa").transform.is_equal_approx(tapa0))
	cb.cerrar()
	await process_frame
	_ok("C3 cerrar() devuelve pestillo y tapa", _n(b, "cofre_tapa").transform.is_equal_approx(tapa0) and _n(b, "cofre_pestillo").transform.is_equal_approx(pest0))

	# Cerrar a mitad: durante el pestillo y durante la apertura.
	for cuando: float in [0.1, 0.5]:
		var veces: Array = [0]
		var f := func() -> void: veces[0] += 1
		cb.abierto.connect(f)
		cb.abrir()
		await _esperar(cuando)
		_ok("C4a a mitad (%.1f s) %s" % [cuando, "hay overlay" if cuando > 0.3 else "aún sin overlay"], (_overlays(b) > 0) == (cuando > 0.3))
		cb.cerrar()
		await process_frame
		await process_frame
		var restos: int = 0
		for h in cb.get_children():
			if h is GPUParticles3D or h is Light3D:
				restos += 1
		restos += _overlays(b) + b.find_children("BrilloGema", "", true, false).size()
		_ok("C4 cerrar a mitad (%.1f s) no deja restos" % cuando, restos == 0 and _energia_gema(b) <= _energia_gema(a) + 0.001 and cb.estado_nombre() == &"cerrado", "restos %d" % restos)
		await _esperar(1.5)
		_ok("C5 (%.1f s) sigue cerrado y no llega `abierto`" % cuando, veces[0] == 0 and _n(b, "cofre_tapa").transform.is_equal_approx(tapa0)
			and _n(b, "cofre_pestillo").transform.is_equal_approx(pest0))
		cb.abierto.disconnect(f)

	# Interrumpido con el brillo puesto, por cada camino.
	for camino: String in ["abrir_ya", "ocultar"]:
		cb.cerrar()
		cb.abrir()
		await _esperar(0.5)
		cb.call(camino)
		_ok("C5b %s a mitad no deja overlay" % camino, _overlays(b) == 0)
		cb.poner_estado(&"cerrado")

	cb.ocultar()
	_ok("C6 ocultar(): invisible y no se abre", cb.esta_oculto() and not b.visible and not cb.abrir())
	_ok("C7 aparecer() arranca", cb.aparecer())
	await _esperar(1.3)
	_ok("C8 aparece cerrado, con pestillo abajo y sin brillo", cb.estado_nombre() == &"cerrado" and b.visible and _n(b, "cofre_pestillo").transform.is_equal_approx(pest0) and _brillo(cb) == null)
	cb.poner_estado(&"abierto")
	_ok("C9 poner_estado(abierto)", cb.esta_abierto() and not _n(b, "cofre_pestillo").transform.is_equal_approx(pest0))
	cb.poner_estado(&"cerrado")
	_ok("C10 abrir(true) (sin anticipación) también abre, con el pestillo levantado", cb.abrir(true))
	await _esperar(2.0)
	_ok("C11 … y acaba igual que una apertura normal", cb.esta_abierto() and _n(a, "cofre_pestillo").transform.is_equal_approx(_n(b, "cofre_pestillo").transform)
		and _n(a, "cofre_tapa").transform.is_equal_approx(_n(b, "cofre_tapa").transform) and _brillo(cb) == null)
	a.free()
	b.free()


## El material que se está dibujando en la gema de `p`.
func _material_gema(p: Node) -> Material:
	for mi: MeshInstance3D in p.find_children("*", "MeshInstance3D", true, false):
		for s in range(mi.mesh.get_surface_count()):
			var m: Material = mi.mesh.surface_get_material(s)
			if m != null and m.resource_name == Cofre3D.MATERIAL_GEMA:
				return mi.material_override if mi.material_override != null else mi.get_active_material(s)
	return null


func _energia_gema(p: Node) -> float:
	var m: Material = _material_gema(p)
	if m is StandardMaterial3D:
		return (m as StandardMaterial3D).emission_energy_multiplier if (m as StandardMaterial3D).emission_enabled else 0.0
	if m is ShaderMaterial:
		var e: Variant = (m as ShaderMaterial).get_shader_parameter("emision_energia")
		return 0.0 if e == null else float(e)
	return 0.0


func _gemas() -> void:
	for comun_shader: bool in [false, true]:
		var a := _nuevo()
		var b := _nuevo()
		await process_frame
		if comun_shader:
			Ocluso3D.preparar()
			Ocluso3D.convertir_nodo(a)
			Ocluso3D.convertir_nodo(b)
		var tipo: String = "ShaderMaterial (Ocluso3D)" if comun_shader else "material del GLB"
		var ca := Cofre3D.en(a)
		var reposo_a: float = _energia_gema(a)
		var reposo_b: float = _energia_gema(b)
		ca.abrir()
		var pico: float = 0.0
		var otro: float = 0.0
		for i in 20:
			await process_frame
			pico = maxf(pico, _energia_gema(a))
			otro = maxf(otro, _energia_gema(b))
		_ok("D1 la gema destella · " + tipo, pico > reposo_a + Cofre3D.GEMA_ENERGIA_DESTELLO * 0.9, "reposo %.2f · pico %.2f" % [reposo_a, pico])
		_ok("D2 el otro cofre no destella ni comparte material · " + tipo, is_equal_approx(otro, reposo_b) and _material_gema(a) != _material_gema(b))
		await _esperar(1.5)
		_ok("D3 la gema vuelve a su reposo · " + tipo, absf(_energia_gema(a) - reposo_a) < 0.01, "%.3f" % _energia_gema(a))
		a.free()
		b.free()


func _velos_propios() -> void:
	var a := _nuevo()
	var b := _nuevo()
	await process_frame
	var ca := Cofre3D.en(a)
	var cb := Cofre3D.en(b)
	ca.abrir()
	cb.abrir()
	await _esperar(0.5)
	_ok("D4 cada cofre pinta con su propio overlay", _brillo(ca) != null and _brillo(cb) != null and _brillo(ca) != _brillo(cb))
	ca.cerrar()
	_ok("D5 cerrar uno no apaga el del otro", _overlays(a) == 0 and _brillo(cb) != null)
	await _esperar(2.0)
	_ok("D6 el otro se apaga solo", _overlays(b) == 0)
	a.free()
	b.free()


func _gesto() -> void:
	var guion := GDScript.new()
	guion.source_code = "extends Node3D\nvar jugador: Node3D\n"
	guion.reload()
	var guion_j := GDScript.new()
	guion_j.source_code = "extends Node3D\nfunc gesto(_rol: String, _vel: float) -> float:\n\treturn 1.37\n"
	guion_j.reload()
	var lanz := Node3D.new()
	lanz.set_script(guion)
	var j := Node3D.new()
	j.set_script(guion_j)
	lanz.set("jugador", j)
	lanz.add_child(j)
	lanz.add_to_group("spellcaster")
	root.add_child(lanz)
	var p := _nuevo()
	await process_frame
	var c := Cofre3D.en(p)
	var espera: float = c._agachar_jugadora()
	_ok("E1 la mano llega cuando salta el pestillo", is_equal_approx(espera, Pj3D.instante_clip(Cofre3D.GESTO_COFRE) / Cofre3D.VEL_COFRE), "espera %.2f s" % espera)
	var comun := (load("res://arte/piezas/cofre.tscn") as PackedScene).instantiate() as Node3D
	root.add_child(comun)
	await process_frame
	var espera_c: float = Cofre3D.en(comun)._agachar_jugadora()
	_ok("E2 el común, como siempre (la mano llega cuando gira la tapa)", is_equal_approx(espera_c, maxf(Pj3D.instante_clip(Cofre3D.GESTO_COFRE) - Cofre3D.T_ANTICIPA, 0.0)), "espera %.2f s" % espera_c)
	p.free()
	comun.free()
	lanz.free()


func _cofre_puzle() -> void:
	Estado.nuevo()
	Flags.nuevo()
	var mundo := Node3D.new()
	root.add_child(mundo)
	var tesoro := Puzle3D.CofrePuzle.new()
	mundo.add_child(tesoro)
	tesoro.modelo = (_sintetico if _sintetico != null else load(RUTA) as PackedScene).instantiate() as Node3D
	tesoro.add_child(tesoro.modelo)
	tesoro.ctrl = Cofre3D.en(tesoro.modelo)
	tesoro.calidad = "raro"
	tesoro.flag_abierto = "prueba.cofre.raro"
	tesoro.da = [{"que": "oro", "n": 3}]
	await process_frame
	tesoro._poner_estado("cerrado")
	_ok("F1 CofrePuzle raro: sin columna de luz", tesoro.columna == null)
	_ok("F2 abre una vez, sin secuencia de ceremonia", tesoro.abrir() and not tesoro.abrir() and tesoro.secuencia == null)
	await _esperar(2.5)
	_ok("F3 da su botín una vez y pone la flag", tesoro.es_abierto and Estado.i().oro == 3 and Flags.i().tiene(tesoro.flag_abierto), "oro %d" % Estado.i().oro)
	_ok("F4 y no repite", not tesoro.abrir() and Estado.i().oro == 3 and tesoro.columna == null)
	_ok("F5 `modelo=raro` apunta a su escena", Puzle3D.ESCENAS_COFRE_CUEVA.get("raro", "") == RUTA)
	mundo.free()


## El mismo cofre exportado de otra manera: «pestillo» con una pista constante de la tapa (remove_immutable_tracks) y «abrir» sin la del pestillo.
func _otra_exportacion() -> void:
	_sintetico = _crear_sintetico(true)
	var a := _nuevo()
	var b := _nuevo()
	await process_frame
	var ca := Cofre3D.en(a)
	var cb := Cofre3D.en(b)
	var tapa0: Transform3D = _n(a, "cofre_tapa").transform
	var pest0: Transform3D = _n(a, "cofre_pestillo").transform
	ca.abrir()
	await _esperar(2.5)
	cb.abrir(true)
	await _esperar(2.0)
	_ok("G1 con pistas de más o de menos: abre, pestillo levantado y tapa abierta", not _n(a, "cofre_tapa").transform.is_equal_approx(tapa0)
		and not _n(a, "cofre_pestillo").transform.is_equal_approx(pest0) and _n(a, "cofre_pestillo").transform.is_equal_approx(_n(b, "cofre_pestillo").transform)
		and _n(a, "cofre_tapa").transform.is_equal_approx(_n(b, "cofre_tapa").transform))
	ca.cerrar()
	cb.cerrar()
	cb.abrir_ya()
	await process_frame
	_ok("G2 … cerrar() y abrir_ya() también", _n(a, "cofre_tapa").transform.is_equal_approx(tapa0) and _n(a, "cofre_pestillo").transform.is_equal_approx(pest0)
		and not _n(b, "cofre_pestillo").transform.is_equal_approx(pest0))
	a.free()
	b.free()

	# «pestillo» levanta a -60° y «abrir» lo deja en otra pose (-95°): manda «abrir».
	_sintetico = _crear_sintetico(false, -95.0)
	var c1 := _nuevo()
	var c2 := _nuevo()
	await process_frame
	Cofre3D.en(c1).abrir()
	await _esperar(2.5)
	Cofre3D.en(c2).abrir_ya()
	await process_frame
	_ok("G3 la pose final del pestillo es la de «abrir», no la levantada (abriendo y con abrir_ya)", _en_pose_del_clip(c1) and _en_pose_del_clip(c2)
		and _n(c1, "cofre_pestillo").quaternion.angle_to(Quaternion(Vector3.RIGHT, deg_to_rad(-95.0))) < 0.01)
	c1.free()
	c2.free()


## Cofre de cajas con el contrato del GLB: raíz > cuerpo + tapa (bisagra atrás) > pestillo; clips cerrado, pestillo y abrir.
func _crear_sintetico(pistas_raras: bool = false, pestillo_final: float = -60.0) -> PackedScene:
	var raiz := Node3D.new()
	raiz.name = "cofre_raro"
	raiz.set_meta("id", "cofre_raro")
	var asa := Node3D.new()
	asa.name = "modelo"
	raiz.add_child(asa)
	var cuerpo := _caja_malla("cofre_cuerpo", Vector3(0.95, 0.34, 0.5), Vector3(0.0, 0.17, 0.0), "cofre_raro")
	asa.add_child(cuerpo)
	var tapa := Node3D.new()
	tapa.name = "cofre_tapa"
	tapa.position = Vector3(0.0, 0.34, -0.25)
	asa.add_child(tapa)
	tapa.add_child(_caja_malla("tapa_malla", Vector3(0.95, 0.18, 0.5), Vector3(0.0, 0.09, 0.25), "cofre_raro"))
	var pestillo := _caja_malla("cofre_pestillo", Vector3(0.14, 0.14, 0.03), Vector3(0.0, 0.0, 0.53), "cofre_raro")
	tapa.add_child(pestillo)
	var gema := _caja_malla("gema", Vector3(0.06, 0.1, 0.03), Vector3(0.0, 0.22, 0.27), Cofre3D.MATERIAL_GEMA)
	var mg := (gema.mesh as BoxMesh).material as StandardMaterial3D
	mg.emission_enabled = true
	mg.emission = Color(0.28, 0.64, 0.9)
	mg.emission_energy_multiplier = 0.5
	cuerpo.add_child(gema)
	gema.position = Vector3(0.0, 0.05, 0.27)

	var anim := AnimationPlayer.new()
	anim.name = "AnimationPlayer"
	asa.add_child(anim)
	var lib := AnimationLibrary.new()
	lib.add_animation("cerrado", _clip(0.1, [["cofre_tapa", 0.0, 0.0], ["cofre_tapa/cofre_pestillo", 0.0, 0.0]]))
	var p_pestillo: Array = [["cofre_tapa/cofre_pestillo", 0.0, -60.0]]
	var p_abrir: Array = [["cofre_tapa", 0.0, -100.0], ["cofre_tapa/cofre_pestillo", -60.0, pestillo_final]]
	if pistas_raras:
		p_pestillo.append(["cofre_tapa", 0.0, 0.0])
		p_abrir.pop_back()
	lib.add_animation("pestillo", _clip(0.25, p_pestillo))
	lib.add_animation("abrir", _clip(0.55, p_abrir))
	anim.add_animation_library("", lib)
	var ctrl := Cofre3D.new()
	ctrl.name = "Cofre3D"
	raiz.add_child(ctrl)
	_duenos(raiz, raiz)
	var ps := PackedScene.new()
	ps.pack(raiz)
	raiz.free()
	return ps


func _duenos(n: Node, raiz: Node) -> void:
	for h in n.get_children():
		h.owner = raiz
		_duenos(h, raiz)


func _caja_malla(nombre: String, tam: Vector3, pos: Vector3, material: String) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = nombre
	var m := BoxMesh.new()
	m.size = tam
	var mat := StandardMaterial3D.new()
	mat.resource_name = material
	m.material = mat
	mi.mesh = m
	# El cuerpo, con el origen en la base (como en el GLB); la malla va centrada en `pos`.
	mi.position = pos
	return mi


func _clip(largo: float, pistas: Array) -> Animation:
	var a := Animation.new()
	a.length = largo
	for p in pistas:
		var i: int = a.add_track(Animation.TYPE_ROTATION_3D)
		a.track_set_path(i, NodePath(String(p[0])))
		a.rotation_track_insert_key(i, 0.0, Quaternion(Vector3.RIGHT, deg_to_rad(float(p[1]))))
		a.rotation_track_insert_key(i, largo, Quaternion(Vector3.RIGHT, deg_to_rad(float(p[2]))))
	return a
