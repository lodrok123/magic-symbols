extends Node3D

## LABORATORIO DE PROPORCIONES POR RAZA (2/12, Pablo: «estoy analizando cambiar el estilo del juego de un estilo más chibi por un estilo estilizado… por el autorig y
## los problemas que me está dando integrar ropa»; «cada raza tiene una fisionomía determinada», «los goblin como están»).
## Pone en fila a la MISMA jugadora (jugadora_base con el uniforme de Sumicio: túnica + capa-caperuza) con varias proporciones y a un goblin al lado, todos con el
## mismo clip, y los enseña con la cámara del juego (ortográfica, tamaño 6, 45° sobre el suelo: PruebaTest2.ZOOM_INICIAL e INCLINACION) y de cerca.
##
## OJO, ES UNA MAQUETA: las proporciones salen de estirar HUESOS (ProporcionChibi vía `Pj3D.set_proporcion`, más `BrazosLargos` de este archivo para los brazos), no de
## modelos nuevos. Sirve para juzgar silueta, lectura a la distancia del juego y hueco entre brazo y cuerpo; NO para juzgar el acabado: al alargar un hueso la malla y
## la ropa se estiran con él (extremidades más finas, textura estirada) y la ropa está encajada para el cuerpo actual. No escribe nada ni cambia el juego.
##
## Teclas: 1 cámara del juego · 2 de cerca · 3 detalle (solo el modelo nuevo vestido) · G giro (frente / tres cuartos / lado / espalda) · ←/→ clip · Espacio pausa.
## Abrir: laboratorios/LabProporcionesRazas.tscn y F6. Fotos: herramientas/captura_proporciones_razas.gd.

const TAM_CAMARA_JUEGO: float = 6.0          ## PruebaTest2.ZOOM_INICIAL (alto de la ventana en u)
const ELEVACION_JUEGO: float = 45.0          ## 90° − PruebaTest2.INCLINACION (45°)
const TAM_CAMARA_CERCA: float = 3.4
const ELEVACION_CERCA: float = 8.0
const SEPARACION: float = 0.75               ## u entre figuras (de cerca)
const SEPARACION_JUEGO: float = 1.1          ## u entre figuras con la cámara del juego
const PRENDAS: Array = ["tunica", "capucha"]  ## uniforme de Monte Sumicio (1/12: capa y capucha en una pieza)
const ROLES: Array = ["idle", "walk", "run", "roll", "cast"]
const GIROS: Array = [0.0, 40.0, 90.0, 180.0]
const TAM_CAMARA_DETALLE: float = 1.45       ## tecla 3: solo las figuras de FIGURAS_DETALLE, grandes
const FIGURAS_DETALLE: Array = ["NUEVO ROJA", "NUEVO CAMPANA"]      ## 2/12, noche: la roja (hecha para la chibi) sale del detalle; entra la de mangas de campana
const PESO_CABEZA_MIN: float = 0.5

## Las figuras, de izquierda a derecha. Sin «cabeza», el personaje va como en el juego (Pj3D.PROPORCIONES). cabeza/piernas/torso/hombros: ver proporcion_chibi.gd;
## brazos: largo de brazo y antebrazo (BrazosLargos). «alto» en u de juego (PruebaTest2.ALTO_PJ: jugadora 1,0; goblin 0,85). CAMBIAR AQUÍ para probar otras.
const VARIANTES: Array = [
	{"nombre": "ACTUAL", "id": "jugadora_base", "alto": 1.0},
	{"nombre": "INTERMEDIA", "id": "jugadora_base", "alto": 1.0, "cabeza": 0.66, "piernas": 1.35, "torso": 1.05, "brazos": 1.25},
	# 2/12: el MODELO DE VERDAD con la proporción intermedia (Meshy «Coral Sprite», decimado por zonas y riggeado con tools/autorig_jugadora_intermedia.py).
	# Cuerpo base descalzo, todavía sin ropa por piezas.
	{"nombre": "MODELO NUEVO", "id": "jugadora_intermedia", "alto": 1.0},
	# «prendas»: ids de Ropa3D que se le ponen a la figura. 2/12: la túnica y la capucha de HOY (encajadas para jugadora_base) puestas tal cual sobre el
	# cuerpo nuevo NO se ven (Ropa3D las da por puestas, pero están hechas para otro cuerpo y otra escala): la ropa del cuerpo nuevo hay que encajarla para él.
	# Sí valen las prendas ENCAJADAS PARA ÉL (herramientas/rig/ropa_intermedia_*.json): el pantalón del 19/11 y la capa-caperuza roja del 1/12, de prueba.
	# (`pantalon_int` sigue en ropa.json para probarlo.) 2/12, tarde: el CONJUNTO BASE nuevo (camisa, pantalón y botas en una pieza, hecho ya para este cuerpo)
	# y, encima, la capa-caperuza.
	# 2/12, noche (Pablo: «esto sería el conjunto base de la jugadora. Con la capucha verde»): sobre el conjunto, la túnica verde y la capucha verde; y la
	# misma con la capa-caperuza roja en lugar de la capucha verde. Todo se rehace con tools\encajar_ropa_intermedia.ps1.
	# «postura»: las rodillas estiradas 11°, como jugadora_base (Pj3D.POSTURA_JB_RODILLAS): los clips vienen de la elfa chibi, que en reposo las dobla.
	{"nombre": "NUEVO VERDE", "id": "jugadora_intermedia", "alto": 1.0, "prendas": ["conjunto_int", "tunica_verde_int", "capucha_verde_int"],
		"postura": [0.0, 0.0, 0.0, 0.0, 11.0, 0.0, 0.0]},
	{"nombre": "NUEVO ROJA", "id": "jugadora_intermedia", "alto": 1.0, "prendas": ["conjunto_int", "chaleco_rojo_int", "capa_roja_v2_int"],      # 3/12: la skin roja nueva (chaleco con zurrón y capa con esclavina; desde la tarde, la capa nueva de capucha redonda); antes, la capa de la chibi
		"postura": [0.0, 0.0, 0.0, 0.0, 11.0, 0.0, 0.0]},
	# 2/12, noche: prueba del método con la túnica antigua de mangas anchas y su capelina (otra skin si funciona).
	{"nombre": "NUEVO CAMPANA", "id": "jugadora_intermedia", "alto": 1.0, "prendas": ["conjunto_int", "tunica_campana_int", "capelina_campana_int"],
		"postura": [0.0, 0.0, 0.0, 0.0, 11.0, 0.0, 0.0]},
	{"nombre": "ESTILIZADA", "id": "jugadora_base", "alto": 1.0, "cabeza": 0.55, "piernas": 1.7, "torso": 1.12, "brazos": 1.45},
	{"nombre": "EST. ALTA", "id": "jugadora_base", "alto": 1.2, "cabeza": 0.55, "piernas": 1.7, "torso": 1.12, "brazos": 1.45},
	{"nombre": "GOBLIN", "id": "goblin_warrior_chibi", "alto": 0.85},
]


## Alarga brazo y antebrazo: la posición local de ForeArm (largo del brazo) y de Hand (largo del antebrazo), desde el reposo, después de la animación.
class BrazosLargos extends SkeletonModifier3D:
	var k: float = 1.0
	var _huesos: PackedInt32Array = PackedInt32Array()

	func preparar() -> void:
		var sk: Skeleton3D = get_skeleton()
		_huesos.clear()
		if sk == null:
			return
		for i in range(sk.get_bone_count()):
			var n: String = sk.get_bone_name(i)
			for fin in ["LeftForeArm", "RightForeArm", "LeftHand", "RightHand"]:
				if n.ends_with(fin):
					_huesos.append(i)

	func _process_modification() -> void:
		var sk: Skeleton3D = get_skeleton()
		if sk == null:
			return
		for b in _huesos:
			sk.set_bone_pose_position(b, sk.get_bone_rest(b).origin * k)


var figuras: Array = []          ## [{pj: Pj3D, nombre, alto, cabezas: float, etiqueta: Label}]
var _cam: Camera3D = null
var _vista: String = "juego"
var _rol: int = 0
var _giro: int = 0
var _pausa: bool = false
var _ayuda: Label = null


func _ready() -> void:
	if Estado.i() == null:
		Estado.nuevo()
	_montar_escena()
	var capa := CanvasLayer.new()
	add_child(capa)
	var x0: float = -SEPARACION * float(VARIANTES.size() - 1) * 0.5
	for i in range(VARIANTES.size()):
		var f: Dictionary = _montar_figura(VARIANTES[i] as Dictionary, x0 + SEPARACION * float(i))
		if f.is_empty():
			continue
		var et := Label.new()
		et.add_theme_font_size_override("font_size", 13)
		et.add_theme_color_override("font_outline_color", Color.BLACK)
		et.add_theme_constant_override("outline_size", 4)
		et.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		et.text = "%s\n%s" % [f["nombre"], ("%.1f cabezas" % float(f["cabezas"])) if float(f["cabezas"]) > 0.0 else ""]
		capa.add_child(et)
		f["etiqueta"] = et
		figuras.append(f)
		print("FIGURA %s: alto %.2f u, %.2f cabezas" % [f["nombre"], float(f["alto"]), float(f["cabezas"])])
	_ayuda = Label.new()
	_ayuda.position = Vector2(10, 8)
	_ayuda.add_theme_font_size_override("font_size", 12)
	_ayuda.add_theme_color_override("font_outline_color", Color.BLACK)
	_ayuda.add_theme_constant_override("outline_size", 4)
	capa.add_child(_ayuda)
	poner_vista("juego")
	poner_rol("idle")


func _montar_escena() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.81, 0.91, 0.94)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.95, 0.94, 1.0)
	env.ambient_light_energy = 0.7
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var sol := DirectionalLight3D.new()
	sol.rotation_degrees = Vector3(-55.0, 25.0, 0.0)      # el sol de PruebaTest2
	sol.light_color = Color(1.0, 0.96, 0.88)
	sol.light_energy = 1.1
	sol.shadow_enabled = true
	add_child(sol)
	var suelo := MeshInstance3D.new()
	var pl := PlaneMesh.new()
	pl.size = Vector2(40, 40)
	suelo.mesh = pl
	var sm := StandardMaterial3D.new()
	sm.albedo_color = Color(0.55, 0.68, 0.45)
	sm.roughness = 1.0
	suelo.material_override = sm
	add_child(suelo)
	_cam = Camera3D.new()
	_cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	add_child(_cam)
	_cam.current = true


func _montar_figura(v: Dictionary, x: float) -> Dictionary:
	var id: String = String(v["id"])
	var pj := Pj3D.new()
	add_child(pj)
	if not pj.cargar(id):
		push_warning("LabProporcionesRazas: no se pudo cargar " + id)
		pj.queue_free()
		return {}
	pj.position = Vector3(x, 0.0, 0.0)
	# 3/12: el personaje viene vestido de serie (Pj3D.ROPA_POR_DEFECTO; la jugadora nueva, con la túnica de campana): se le quita para que cada figura lleve
	# solo lo que dice su fila. La ropa fija (el conjunto de la jugadora nueva) no se quita.
	for r in pj.ropa_puesta():
		pj.quitar_ropa(r)
	if id == "jugadora_base":
		for p in PRENDAS:
			pj.poner_ropa(String(p))
	# «postura»: [cabeza, cuello, columna, brazos, rodillas, pies, pelvis] en grados (Pj3D.set_postura), para probar aquí lo que luego iría a Pj3D.POSTURAS.
	if v.has("postura"):
		var q: Array = v["postura"]
		pj.set_postura(float(q[0]), float(q[1]), float(q[2]), float(q[3]), float(q[4]), float(q[5]), float(q[6]))
	for p in (v.get("prendas", []) as Array):
		print("PRENDA %s sobre %s: %s" % [p, id, "puesta" if pj.poner_ropa(String(p)) else "NO se pudo poner"])
	pj.set_alto(float(v["alto"]))
	var cabeza: float = float((Pj3D.PROPORCIONES.get(id, [1.0]) as Array)[0])
	if v.has("cabeza") and pj.proporcion != null:
		cabeza = float(v["cabeza"])
		pj.set_proporcion(cabeza, float(v.get("piernas", 1.0)), float(v.get("torso", 1.0)), float(v.get("hombros", -1.0)))
	if v.has("brazos"):
		var sks: Array[Node] = pj.find_children("*", "Skeleton3D", true, false)
		if not sks.is_empty():
			var bl := BrazosLargos.new()
			bl.name = "BrazosLargos"
			bl.k = float(v["brazos"])
			sks[0].add_child(bl)
			bl.preparar()
	if pj._arbol != null:
		pj._arbol.active = false          # el laboratorio lleva el clip a mano (como LabJugadora3D)
	if pj._ap != null:
		pj._ap.active = true
	return {"pj": pj, "nombre": String(v["nombre"]), "alto": float(v["alto"]), "cabezas": _alturas_de_cabeza(pj, cabeza)}


## «Alturas de cabeza» = alto total / alto de la cabeza (de la barbilla a la coronilla, SIN capucha). Mismo método que LabJugadora3D: los vértices del cuerpo con
## peso en el hueso Head. En la jugadora, solo la superficie «cabeza» del cuerpo; en los demás modelos, todas sus mallas. 0 si no se puede medir.
func _alturas_de_cabeza(pj: Pj3D, cabeza: float) -> float:
	var sks: Array[Node] = pj.find_children("*", "Skeleton3D", true, false)
	if sks.is_empty():
		return 0.0
	var sk: Skeleton3D = sks[0] as Skeleton3D
	var esc: float = (pj._modelo.global_transform.affine_inverse() * sk.global_transform).basis.get_scale().y
	var rango := Vector2(INF, -INF)
	var cuerpo: MeshInstance3D = Ropa3D.cuerpo(pj)
	if cuerpo != null:
		rango = _rango_cabeza([cuerpo], true)
	if rango.x == INF:
		rango = _rango_cabeza(pj._modelo.find_children("*", "MeshInstance3D", true, false), false)
	if rango.x == INF:
		return 0.0
	var alto_cabeza: float = (rango.y - rango.x) * esc * cabeza
	return pj.alto_modelo() / alto_cabeza if alto_cabeza > 0.0001 else 0.0


## (mínimo, máximo) en Y de los vértices de `mallas` con peso en el hueso Head; (INF, −INF) si no hay ninguno.
func _rango_cabeza(mallas: Array, solo_cabeza: bool) -> Vector2:
	var minimo: float = INF
	var maximo: float = -INF
	for m in mallas:
		var mi: MeshInstance3D = m as MeshInstance3D
		if mi == null or mi.mesh == null or mi.skin == null:
			continue
		for s in range(mi.mesh.get_surface_count()):
			if solo_cabeza and mi.mesh.surface_get_name(s) != "cabeza":
				continue
			var arr: Array = mi.mesh.surface_get_arrays(s)
			if arr[Mesh.ARRAY_BONES] == null or arr[Mesh.ARRAY_WEIGHTS] == null:
				continue
			var huesos: PackedInt32Array = arr[Mesh.ARRAY_BONES]
			var pesos: PackedFloat32Array = arr[Mesh.ARRAY_WEIGHTS]
			var verts: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			var por: int = huesos.size() / maxi(verts.size(), 1)
			for vi in range(verts.size()):
				var w: float = 0.0
				for k in range(por):
					if String(mi.skin.get_bind_name(huesos[vi * por + k])).ends_with("Head"):
						w += pesos[vi * por + k]
				if w >= PESO_CABEZA_MIN:
					minimo = minf(minimo, verts[vi].y)
					maximo = maxf(maximo, verts[vi].y)
	return Vector2(minimo, maximo)


# ---------- lo que se ve ----------

## «juego» (la cámara de PruebaTest2) o «cerca».
func poner_vista(nombre: String) -> void:
	_vista = nombre
	var juego: bool = nombre == "juego"
	var e: float = deg_to_rad(ELEVACION_JUEGO if juego else ELEVACION_CERCA)
	var dir := -Vector3(0.0, sin(e), cos(e))
	var foco := Vector3(0.0, 0.5 if juego else 0.62, 0.0)
	_cam.size = TAM_CAMARA_JUEGO if juego else TAM_CAMARA_CERCA
	_cam.transform = Transform3D(Basis.looking_at(dir, Vector3.UP), foco - dir * 40.0)
	if nombre == "detalle":
		_cam.size = TAM_CAMARA_DETALLE
	# En la vista del juego las figuras se separan más: a esa distancia los rótulos se pisaban. Solo cuentan las visibles (ver `solo`).
	var sep: float = SEPARACION_JUEGO if juego else SEPARACION
	var visibles: Array = figuras.filter(func(f): return (f["pj"] as Pj3D).visible)
	for i in range(visibles.size()):
		(visibles[i]["pj"] as Pj3D).position.x = sep * (float(i) - float(visibles.size() - 1) * 0.5)
	_refrescar_ayuda()


## Deja a la vista solo las figuras con esos nombres (vacío = todas) y las recoloca. Tecla 3: las dos del modelo nuevo vestido, de cerca.
func solo(nombres: Array) -> void:
	for f in figuras:
		var ver: bool = nombres.is_empty() or nombres.has(String(f["nombre"]))
		(f["pj"] as Pj3D).visible = ver
		if f.get("etiqueta") != null:
			(f["etiqueta"] as Label).visible = ver
	poner_vista(_vista)


## Todas las figuras con el clip del rol `rol` en bucle (la que no lo tenga se queda en idle).
func poner_rol(rol: String) -> void:
	_rol = maxi(0, ROLES.find(rol))
	for f in figuras:
		var pj: Pj3D = f["pj"] as Pj3D
		var clip: String = _clip(pj, rol)
		if clip != "":
			pj._ap.play(clip)
			pj._ap.speed_scale = 0.0 if _pausa else 1.0
	_refrescar_ayuda()


## Para las fotos: el clip del rol parado en la fracción `frac` (0–1) de su duración.
func poner_fraccion(rol: String, frac: float) -> void:
	poner_rol(rol)
	for f in figuras:
		var pj: Pj3D = f["pj"] as Pj3D
		var clip: String = _clip(pj, rol)
		if clip != "":
			pj._ap.seek(pj._ap.get_animation(clip).length * frac, true)
			pj._ap.pause()


func poner_giro(grados: float) -> void:
	for f in figuras:
		(f["pj"] as Pj3D).rotation_degrees.y = grados
	_refrescar_ayuda()


func _clip(pj: Pj3D, rol: String) -> String:
	if pj._ap == null:
		return ""
	var clip: String = pj.clip_de(rol)
	if clip == "" or not pj._ap.has_animation(clip):
		clip = pj.clip_de("idle")
	return clip if pj._ap.has_animation(clip) else ""


func _refrescar_ayuda() -> void:
	if _ayuda == null:
		return
	_ayuda.text = "PROPORCIONES POR RAZA (maqueta: huesos estirados, no modelos nuevos)   cámara: %s   clip: %s\n1 juego · 2 cerca · 3 detalle · G giro · ←/→ clip · Espacio pausa" % [
		"del juego (tamaño 6, 45°)" if _vista == "juego" else "de cerca", String(ROLES[_rol])]


func _process(_delta: float) -> void:
	for f in figuras:
		var pj: Pj3D = f["pj"] as Pj3D
		var et: Label = f.get("etiqueta") as Label
		if et == null:
			continue
		var p: Vector2 = _cam.unproject_position(pj.global_position + Vector3(0.0, -0.08, 0.0))
		et.position = p - Vector2(et.size.x * 0.5, -4.0)


func _unhandled_key_input(ev: InputEvent) -> void:
	var k := ev as InputEventKey
	if k == null or not k.pressed or k.echo:
		return
	match k.keycode:
		KEY_1:
			solo([])
			poner_vista("juego")
		KEY_2:
			solo([])
			poner_vista("cerca")
		KEY_3:
			solo(FIGURAS_DETALLE)
			poner_vista("detalle")
		KEY_G:
			_giro = (_giro + 1) % GIROS.size()
			poner_giro(float(GIROS[_giro]))
		KEY_RIGHT:
			poner_rol(String(ROLES[(_rol + 1) % ROLES.size()]))
		KEY_LEFT:
			poner_rol(String(ROLES[(_rol + ROLES.size() - 1) % ROLES.size()]))
		KEY_SPACE:
			_pausa = not _pausa
			for f in figuras:
				(f["pj"] as Pj3D)._ap.speed_scale = 0.0 if _pausa else 1.0
