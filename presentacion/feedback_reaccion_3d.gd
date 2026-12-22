class_name FeedbackReaccion3D
extends RefCounted

## E2 (6/11/2026, docs/PROPUESTAS_COMBATE_2026-11-06.md bloque E): la reacción tiene SU PROPIO destello y SU PROPIO sonido, aparte de los del golpe.
## Fallo que evita: cuando saltaba «congela» o «electrocuta» sobre un enemigo, lo único que se oía y veía era lo mismo que un golpe cualquiera (la reacción, que es la recompensa
## clave del combate, no se distinguía de un golpe flojo).
## Escucha `Mundo3D.reaccion(nombre, punto, nodo)` (la misma señal que `ReaccionesVfx3D` y `TintaReaccion`; se engancha desde `ReaccionesVfx3D.conectar`, así que donde esté
## el efecto de la reacción está también este). Por cada reacción sobre un ENEMIGO pinta un anillo y un disco de destello en el suelo, del color de la previsión
## (`PrevisionReaccion3D.ESTILO`, para que lo que se vio antes de soltar el hechizo sea lo que se ve al saltar) y, en las reacciones fuertes, suena un tintineo con un tono por familia.
## NO toca el rótulo de texto: ese vive en `Combate3D._numero` (archivo ajeno a este encargo). Ver el informe: ahí habría que usar `color_de(aviso)` y una escala mayor.

static var ACTIVO: bool = true                 ## false = ni anillo ni sonido (los avisos de las reacciones siguen su camino)
static var RADIO_ANILLO: float = 0.45          ## u: radio del anillo al nacer (× el peso de la familia); crece hasta ESCALA_FIN veces
static var ESCALA_FIN: float = 1.9
static var T_ANILLO: float = 0.38              ## s que tarda el anillo en abrirse y apagarse
static var ALFA_ANILLO: float = 0.95
static var ALFA_DESTELLO: float = 0.55         ## opacidad del disco que parpadea en el centro
static var T_DESTELLO: float = 0.14            ## s que dura ese disco
static var ALTO_SUELO: float = 0.09            ## u sobre los pies: lo justo para que no se funda con el suelo
static var SONIDO: String = "reaccion_tono"    ## 22/12: toque propio (kalimba); antes reutilizaba `ping_debil`, que Pablo había retirado (R01). El tono cambia por familia (FAMILIAS)

## aviso de `Mundo3D.REACCIONES` -> [clave de PrevisionReaccion3D.ESTILO, peso del anillo, tono del tintineo (0 = sin sonido: la reacción es frecuente y suave)].
const FAMILIAS: Dictionary = {
	"prendido":      ["prende", 1.0, 0.85],
	"apagado_agua":  ["apaga", 1.0, 1.0],
	"consumido":     ["arde", 0.8, 0.0],
	"mojado":        ["moja", 0.8, 0.0],
	"secado":        ["seca", 0.8, 0.0],
	"congelado":     ["congela", 1.25, 1.55],
	"derretido":     ["derrite", 1.0, 1.15],
	"electrocutado": ["electrocuta", 1.25, 1.3],
	"hundido":       ["hunde", 1.25, 0.7],
	"aturdido":      ["aturde", 1.0, 1.1],
	"empujado":      ["empuja", 0.8, 0.0],
	"roto":          ["rompe_x2", 1.35, 1.7],      # 6/11 bloque B: el remate suena más agudo que el congelado (1,55)
	"llamarada":     ["llamarada", 1.25, 0.9],
	"cegado":        ["ciega", 0.9, 0.0],
	"enraizado":     ["enraiza", 1.1, 0.8],        # 6/11 R3: tono grave, de raíz que agarra (la clave «enraiza» debe existir en PrevisionReaccion3D.ESTILO)
}

## Lo último que se hizo, para las pruebas: {aviso, estilo, color, tono, anillo}.
static var ultimo: Dictionary = {}
static var cuenta: int = 0
static var _fx: Node3D = null


## Se engancha a `reaccion` de `mundo` (idempotente). Devuelve false si no tiene la señal.
static func conectar(mundo: Object, padre_fx: Node3D) -> bool:
	if mundo == null or not mundo.has_signal("reaccion"):
		return false
	_fx = padre_fx
	var f := Callable(FeedbackReaccion3D, "_al_reaccionar")
	if not mundo.is_connected("reaccion", f):
		mundo.connect("reaccion", f)
	return true


static func _al_reaccionar(nombre: String, punto: Vector3, nodo: Node = null) -> void:
	reaccion(nombre, punto, nodo, _fx)


## Color de la reacción `aviso` (el de la previsión). Blanco si no se conoce.
static func color_de(aviso: String) -> Color:
	if not FAMILIAS.has(aviso):
		return Color.WHITE
	return PrevisionReaccion3D._color(String((FAMILIAS[aviso] as Array)[0]))


## Hace el feedback de la reacción `aviso` sobre `nodo`. Solo para enemigos (las piezas ya tienen su efecto). Devuelve lo hecho ({} si nada).
static func reaccion(aviso: String, punto: Vector3, nodo: Node, padre_fx: Node3D = null) -> Dictionary:
	if not ACTIVO or not FAMILIAS.has(aviso) or not (nodo is Combate3D) or not is_instance_valid(nodo):
		return {}
	var fam: Array = FAMILIAS[aviso]
	var col: Color = color_de(aviso)
	var tono: float = float(fam[2])
	var hecho: Dictionary = {"aviso": aviso, "estilo": String(fam[0]), "color": col, "tono": tono, "anillo": float(fam[1]) * RADIO_ANILLO}
	ultimo = hecho
	cuenta += 1
	var c: Node3D = nodo as Node3D
	if c.is_inside_tree():
		if tono > 0.0:
			Sfx.play(c, SONIDO, tono)
		var padre: Node3D = padre_fx if padre_fx != null and is_instance_valid(padre_fx) and padre_fx.is_inside_tree() else (c.get_parent() as Node3D)
		if padre != null and padre.is_inside_tree():
			_dibujar(padre, Vector3(c.global_position.x, c.global_position.y + ALTO_SUELO, c.global_position.z), col, float(hecho["anillo"]))
	return hecho


static func _dibujar(padre: Node3D, pos: Vector3, col: Color, radio: float) -> void:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.no_depth_test = true                                   # se ve aunque el cuerpo del enemigo lo tape un poco
	m.albedo_color = Color(col, ALFA_ANILLO)
	var t := TorusMesh.new()
	t.inner_radius = radio - 0.06
	t.outer_radius = radio
	t.rings = 32
	t.ring_segments = 4
	t.material = m
	var anillo := MeshInstance3D.new()
	anillo.mesh = t
	anillo.scale = Vector3(1.0, 0.05, 1.0)
	anillo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	padre.add_child(anillo)
	anillo.global_position = pos
	var tw: Tween = anillo.create_tween()
	tw.set_parallel(true)
	tw.tween_property(anillo, "scale", Vector3(ESCALA_FIN, 0.05, ESCALA_FIN), T_ANILLO).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(m, "albedo_color:a", 0.0, T_ANILLO).set_ease(Tween.EASE_IN)
	tw.chain().tween_callback(anillo.queue_free)
	var md := StandardMaterial3D.new()
	md.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	md.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	md.no_depth_test = true
	md.albedo_color = Color(col.lerp(Color.WHITE, 0.4), ALFA_DESTELLO)
	var d := CylinderMesh.new()
	d.top_radius = radio * 0.9
	d.bottom_radius = radio * 0.9
	d.height = 0.02
	d.material = md
	var disco := MeshInstance3D.new()
	disco.mesh = d
	disco.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	padre.add_child(disco)
	disco.global_position = pos
	var tw2: Tween = disco.create_tween()
	tw2.tween_property(md, "albedo_color:a", 0.0, T_DESTELLO).set_ease(Tween.EASE_OUT)
	tw2.tween_callback(disco.queue_free)


## Una lámina por reacción. La resistencia es un instante y el mareo usa el reloj del enemigo.
static func _lamina(dueno: Node3D, nombre: String, tam: Vector2, shader: Shader = preload("res://presentacion/vfx/shaders/respuesta_golpe.gdshader")) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = nombre
	mi.mesh = QuadMesh.new()
	mi.scale = Vector3(tam.x, tam.y, 1.0)
	mi.extra_cull_margin = tam.x
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat := ShaderMaterial.new()
	mat.shader = shader
	mat.set_shader_parameter("edad", 0.0)
	mat.render_priority = 6
	mi.material_override = mat
	dueno.add_child(mi)
	return mi


static func resistir(dueno: Node3D, altura: float, direccion: Vector3) -> void:
	if not dueno.is_inside_tree():
		return
	var previo := dueno.get_node_or_null("GolpeResistido")
	if previo != null:
		previo.free()
	var mi := _lamina(dueno, "GolpeResistido", Vector2.ONE * clampf(altura*1.95, 1.4, 3.2))
	mi.position.y = altura*0.52
	var mat := mi.material_override as ShaderMaterial
	mat.set_shader_parameter("origen", -direccion.normalized() if direccion.length_squared() > 0.0001 else Vector3.RIGHT)
	var tw := mi.create_tween()
	tw.tween_property(mat, "shader_parameter/edad", 0.46, 0.46)
	tw.tween_callback(mi.queue_free)


static func mareo(dueno: Node3D, mi: MeshInstance3D, alto: float, restante: float, delta: float) -> MeshInstance3D:
	if restante <= 0.0:
		if is_instance_valid(mi):
			mi.visible = false
			mi.queue_free()
		return null
	if not is_instance_valid(mi):
		mi = _lamina(dueno, "Mareo", Vector2(1.0,0.51)*clampf(alto*0.90,0.86,1.50))
		(mi.material_override as ShaderMaterial).set_shader_parameter("aturdido", true)
	mi.position.y = alto
	var mat := mi.material_override as ShaderMaterial
	var edad := float(mat.get_shader_parameter("edad")) + delta
	mat.set_shader_parameter("edad", edad)
	mat.set_shader_parameter("fuerza", smoothstep(0.0,0.08,edad)*smoothstep(0.0,0.14,restante))
	return mi


enum Impacto { DEBIL, BLOQUEO, HIELO, COSTRA }

## Fijo en el punto de contacto aunque el golpe desplace al enemigo.
static func impacto(dueno: Node3D, tipo: Impacto, altura: float, frente: Vector3 = Vector3.RIGHT) -> void:
	if not dueno.is_inside_tree():
		return
	var bloqueo := tipo == Impacto.BLOQUEO
	var tam := clampf(altura, 0.8, 1.65) * (1.55 if bloqueo else (2.05 if tipo == Impacto.DEBIL else 2.65))
	var mi := _lamina(dueno, "Impacto", Vector2.ONE * tam, preload("res://presentacion/vfx/shaders/impacto_combate.gdshader"))
	mi.top_level = true
	mi.scale = Vector3(tam, tam, 1.0)
	mi.global_position = dueno.global_position + Vector3.UP * (0.0 if bloqueo else altura * 0.52)
	var mat := mi.material_override as ShaderMaterial
	mat.set_shader_parameter("tipo", tipo)
	mat.set_shader_parameter("frente", frente)
	var tw := mi.create_tween()
	tw.tween_property(mat, "shader_parameter/edad", 1.0, 0.58 if tipo >= Impacto.HIELO else 0.4)
	tw.tween_callback(mi.queue_free)


## Une los dos puntos que resolvió el golpe. La caída o el empuje posterior no arrastran el arco.
static func salto(desde: Combate3D, hasta: Combate3D, fuego: bool) -> void:
	if not desde.is_inside_tree() or not hasta.is_inside_tree():
		return
	var a := desde.global_position + Vector3.UP * desde.altura * 0.56
	var b := hasta.global_position + Vector3.UP * hasta.altura * 0.56
	var mi := _lamina(desde, "SaltoElemental", Vector2.ONE, preload("res://presentacion/vfx/shaders/salto_elemental.gdshader"))
	mi.top_level = true
	mi.global_position = a
	mi.extra_cull_margin = a.distance_to(b) + 1.0
	var mat := mi.material_override as ShaderMaterial
	mat.set_shader_parameter("trayecto", b-a)
	mat.set_shader_parameter("fuego", fuego)
	var tw := mi.create_tween()
	tw.tween_property(mat, "shader_parameter/edad", 1.0, 0.46 if fuego else 0.34)
	tw.tween_callback(mi.queue_free)


## El secado ya produce una bocanada central. Los chorros radiales dejan libre la silueta.
static func vapor_caliente(dueno: Node3D, altura: float) -> void:
	if not dueno.is_inside_tree():
		return
	var humo := VfxReaccion3D.HumoToy.new()
	humo.name = "VaporCaliente"
	dueno.add_child(humo)
	humo.top_level = true
	humo.global_position = dueno.global_position + Vector3.UP * 0.12
	var k := clampf(altura, 0.85, 1.5)
	humo.montar(10, {"mundo": false, "vida": 0.88, "tam_ini": 0.22*k, "tam_fin": 0.72*k})
	for i in 10:
		var radial := Vector3.RIGHT.rotated(Vector3.UP, float(i)*TAU/10.0)
		humo.emitir(radial*0.24*k, (radial*0.72 + Vector3.UP*(1.15 if i%2 else 1.8))*k)
	humo.create_tween().tween_interval(1.2).finished.connect(humo.queue_free)


static func ceguera(dueno: Node3D, mi: MeshInstance3D, altura: float, salto_y: float, restante: float, delta: float) -> MeshInstance3D:
	if restante <= 0.0:
		if is_instance_valid(mi):
			mi.hide()
			mi.queue_free()
		return null
	if not is_instance_valid(mi):
		mi = _lamina(dueno, "VeloOjos", Vector2(1.28, 0.59)*clampf(altura, 0.84, 1.6), preload("res://presentacion/vfx/shaders/velo_ojos.gdshader"))
	mi.position.y = altura*0.87 + salto_y
	var mat := mi.material_override as ShaderMaterial
	var edad := float(mat.get_shader_parameter("edad")) + delta
	mat.set_shader_parameter("edad", edad)
	mat.set_shader_parameter("fuerza", smoothstep(0.0,0.12,edad)*smoothstep(0.0,0.23,restante))
	return mi


enum Rastro { VENENO, PATINA, LAVADO, ASCUAS, CHOQUE }

static func _retirar(mi: GeometryInstance3D) -> void:
	if is_instance_valid(mi):
		mi.hide()
		mi.queue_free()


static func _avanzar(mi: GeometryInstance3D, restante: float, delta: float) -> void:
	var mat := mi.material_override as ShaderMaterial
	var edad := float(mat.get_shader_parameter("edad")) + delta
	mat.set_shader_parameter("edad", edad)
	mat.set_shader_parameter("fuerza", smoothstep(0.0, 0.13, restante))


static func atadura(c: Combate3D, mi: MultiMeshInstance3D, restante: float, delta: float) -> MultiMeshInstance3D:
	if restante <= 0.0:
		_retirar(mi)
		return null
	if not is_instance_valid(mi):
		var tallo := CylinderMesh.new()
		tallo.radial_segments = 7
		tallo.rings = 16
		tallo.height = 1.0
		var m := MultiMesh.new()
		m.transform_format = MultiMesh.TRANSFORM_3D
		m.mesh = tallo
		m.instance_count = 7
		for i in m.instance_count:
			m.set_instance_transform(i, Transform3D.IDENTITY)
		mi = MultiMeshInstance3D.new()
		mi.multimesh = m
		mi.name = "Atadura"
		mi.extra_cull_margin = 1.0
		mi.scale = Vector3.ONE * clampf(c.altura, 0.8, 2.0)
		var mat := ShaderMaterial.new()
		mat.shader = preload("res://presentacion/vfx/shaders/atadura.gdshader")
		mat.set_shader_parameter("carbon", 0.0)
		mat.set_shader_parameter("edad", 0.0)
		mi.material_override = mat
		c.add_child(mi)
	_avanzar(mi, restante, delta)
	return mi


static func carbonizar(mi: MultiMeshInstance3D) -> void:
	if not is_instance_valid(mi):
		return
	mi.top_level = true
	var tw := mi.create_tween()
	tw.tween_property(mi.material_override, "shader_parameter/carbon", 1.0, 0.32)
	tw.tween_callback(mi.queue_free)


static func rastro(c: Combate3D, mi: MeshInstance3D, tipo: Rastro, restante: float, delta: float, dir: Vector3 = Vector3.RIGHT) -> MeshInstance3D:
	if restante <= 0.0:
		_retirar(mi)
		return null
	if not is_instance_valid(mi):
		mi = _lamina(c, "Rastro", Vector2.ONE * clampf(c.altura, 0.84, 1.75) * 2.2, preload("res://presentacion/vfx/shaders/rastro_estado.gdshader"))
		var mat := mi.material_override as ShaderMaterial
		mat.set_shader_parameter("tipo", tipo)
		mat.set_shader_parameter("direccion", dir)
	mi.position.y = c.altura * 0.53 if tipo == Rastro.VENENO else 0.06
	_avanzar(mi, restante, delta)
	return mi


static func rafaga(c: Combate3D, tipo: Rastro, dir: Vector3 = Vector3.RIGHT) -> void:
	if not c.is_inside_tree():
		return
	var mi := rastro(c, null, tipo, 1.0, 0.0, dir)
	mi.top_level = true
	var altura := clampf(c.altura, 0.8, 1.75)
	mi.global_position = c.global_position + Vector3.UP * altura * (0.18 if tipo == Rastro.ASCUAS else 0.5)
	if tipo == Rastro.CHOQUE:
		mi.global_position += dir * altura * 0.37
	var tw := mi.create_tween()
	tw.tween_property(mi.material_override, "shader_parameter/edad", 1.0, 0.55)
	tw.tween_callback(mi.queue_free)
