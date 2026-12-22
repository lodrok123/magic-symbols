extends Node3D
## 22/12/2026 · LO QUE QUEDA DE UN COFRE REVENTADO (pieza `cofre … fragil=si` alcanzada por una explosión; lo monta `CofrePuzle.recibir_explosion`).
## Solo es dibujo: el cuerpo del propio cofre carbonizado, abierto y algo ladeado, la tapa arrancada y volcada al lado, unas tablas de la caja y ceniza en el suelo. Las piezas no se
## deforman (el cuerpo solo se inclina y se hunde un poco). La casilla sigue cerrada: el cuerpo del cofre sigue ahí.

const ESTADOS = preload("res://presentacion/estados_blender_3d.gd")
const FEEDBACK = preload("res://presentacion/feedback_objeto_3d.gd")
const TABLAS: String = "res://arte/lostcave/blender_interacciones/caja_fragmentos.glb"     ## fuera de git: sin ella, sin tablas
const N_TABLAS: int = 6
const QUEMADO_CUERPO: float = 0.32
const QUEMADO_TAPA: float = 0.24
const T_BRASAS: float = 3.0                ## s que tardan en apagarse las brasas de la madera
const T_TAPA: float = 0.5                  ## s que vuela la tapa
const ALTO_TAPA: float = 0.9               ## u que sube en el arco
const DIST_TAPA: float = 1.05              ## u del centro del cofre al sitio donde cae

var tapa: Node3D = null
var cuerpo: Node3D = null
var _volar: bool = true


## `modelo`: el del cofre (se copian sus dos partes tal como están; el original lo esconde quien llama). `hacia`: a dónde sale despedida la tapa (plano XZ).
func montar(modelo: Node3D, hacia: Vector3, volar: bool = true) -> void:
	name = "CofreRoto"
	_volar = volar
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(Vector2i(roundi(global_position.x * 10.0), roundi(global_position.z * 10.0)))
	cuerpo = _parte(modelo, Cofre3D.NODO_CUERPO, QUEMADO_CUERPO)
	tapa = _parte(modelo, Cofre3D.NODO_TAPA, QUEMADO_TAPA)
	if cuerpo != null:
		cuerpo.rotation = Vector3(deg_to_rad(4.0), 0.0, deg_to_rad(-7.0))
		cuerpo.position.y = -0.03
	if tapa != null:
		_volcar_tapa(hacia, rng, volar)
	var ceniza: Node3D = ESTADOS.cargar("ceniza_restos")
	if ceniza != null:
		add_child(ceniza)
		ceniza.position.y = 0.01
		var h: Vector3 = Pieza3D._caja(ceniza, Transform3D.IDENTITY).size
		ceniza.scale = Vector3.ONE * (1.5 / maxf(maxf(h.x, h.z), 0.01))
	_tablas(rng, volar)
	if volar and get_parent() is Node3D:
		FEEDBACK.rafaga(get_parent() as Node3D, global_position + Vector3.UP * 0.4, "astilla", Color(0.24, 0.15, 0.09), 14, 1.4)


## Copia de una parte del cofre colgada de un pivote en el origen, con su material chamuscado (copia propia).
func _parte(modelo: Node3D, nombre: String, quemado: float) -> Node3D:
	var n: Node3D = modelo.find_child(nombre, true, false) as Node3D if modelo != null else null
	if n == null:
		return null
	var pivote := Node3D.new()
	pivote.name = nombre
	add_child(pivote)
	var copia: Node3D = n.duplicate(0) as Node3D
	pivote.add_child(copia)
	copia.transform = global_transform.affine_inverse() * n.global_transform
	FEEDBACK.quitar_colisiones(copia)
	_quemar(pivote, quemado)
	return pivote


## Madera chamuscada con el quemado del material común; las brasas del frente se apagan solas (si no, brillarían para siempre).
func _quemar(n: Node3D, v: float) -> void:
	for m: ShaderMaterial in Ocluso3D.convertir_nodo(n):
		Ocluso3D.poner_quemado(m, v)
		if not _volar:
			m.set_shader_parameter("brasa_energia", 0.0)
			continue
		var tw := create_tween()
		tw.tween_method(func(e: float) -> void: m.set_shader_parameter("brasa_energia", e), Ocluso3D.QUEMADO_BRASA_ENERGIA * 0.5, 0.0, T_BRASAS)


## La tapa, boca arriba en el suelo a DIST_TAPA. El giro se hace alrededor de su centro; la altura final sale de su caja ya girada (apoyada, sin hundirla).
func _volcar_tapa(hacia: Vector3, rng: RandomNumberGenerator, volar: bool) -> void:
	var c: Vector3 = Pieza3D._caja(tapa, Transform3D.IDENTITY).get_center()
	for h in tapa.get_children():
		if h is Node3D:
			(h as Node3D).position -= c
	tapa.position = c
	var giro := Vector3(PI + 0.12, rng.randf_range(0.5, 1.1), 0.1)
	var base := Transform3D(Basis.from_euler(giro), Vector3.ZERO)
	var bajo: float = INF
	for mi: MeshInstance3D in tapa.find_children("*", "MeshInstance3D", true, false):
		var t: Transform3D = base * (tapa.global_transform.affine_inverse() * mi.global_transform)
		for v in mi.mesh.get_faces():
			bajo = minf(bajo, (t * v).y)
	var d: Vector3 = Vector3(hacia.x, 0.0, hacia.z).normalized() if Vector2(hacia.x, hacia.z).length() > 0.01 else Vector3(0.0, 0.0, 1.0)
	var fin: Vector3 = d * DIST_TAPA + Vector3(0.0, -bajo if bajo < INF else 0.1, 0.0)
	if not volar:
		tapa.position = fin
		tapa.rotation = giro
		return
	var t0: Node3D = tapa
	var tw := create_tween()
	tw.tween_method(func(k: float) -> void:
		t0.position = c.lerp(fin, k) + Vector3.UP * ALTO_TAPA * 4.0 * k * (1.0 - k)
		t0.rotation = giro * k, 0.0, 1.0, T_TAPA)


func _tablas(rng: RandomNumberGenerator, volar: bool) -> void:
	if not ResourceLoader.exists(TABLAS):
		return
	var conjunto := (load(TABLAS) as PackedScene).instantiate() as Node3D
	add_child(conjunto)
	var i: int = 0
	for p: MeshInstance3D in conjunto.find_children("*", "MeshInstance3D", true, false):
		if i >= N_TABLAS:
			break
		var pivote := Node3D.new()
		add_child(pivote)
		p.reparent(pivote, true)
		p.position = Vector3.ZERO
		_quemar(pivote, rng.randf_range(0.12, 0.4))
		var giro := Vector3(rng.randf_range(-0.25, 0.25), rng.randf() * TAU, rng.randf_range(-0.25, 0.25))
		var base := Transform3D(Basis.from_euler(giro), Vector3.ZERO) * p.transform
		var ang: float = TAU * float(i) / float(N_TABLAS) + rng.randf_range(-0.3, 0.3)
		var fin := Vector3(cos(ang), 0.0, sin(ang)) * rng.randf_range(0.6, 0.95)
		fin.y = 0.01 - (base * p.mesh.get_aabb()).position.y
		i += 1
		if not volar:
			pivote.position = fin
			pivote.rotation = giro
			continue
		var tw := pivote.create_tween()
		tw.tween_method(func(k: float) -> void:
			pivote.position = Vector3(0.0, 0.35, 0.0).lerp(fin, k) + Vector3.UP * 0.6 * 4.0 * k * (1.0 - k)
			pivote.rotation = giro * k, 0.0, 1.0, 0.45)
	conjunto.queue_free()
