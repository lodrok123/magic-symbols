extends "res://herramientas/base_prueba.gd"
## Las piezas de Meshy del botín (31/12, hoja `materiales_botin`): cada objeto suelto enseña su pieza y no la esfera, mide 0,4 u de lado mayor, se sigue imantando y cogiendo;
## las plantas del mundo no cambian de modelo y lo que no tiene pieza sigue con la esfera. No guarda partida.
##   godot --headless --path . --script res://herramientas/prueba_botin_modelos.gd

## objeto suelto -> la pieza de arte/piezas que tiene que enseñar
const PIEZAS: Dictionary = {
	"colmillo_goblin": "colmillo_goblin", "pelaje_loberno": "pelaje_loberno", "garra_canouro": "garra_canouro", "jiron_escudo": "jiron_escudo",
	"baba_limo": "baba_limo", "resina": "resina", "ambar": "resina", "corteza": "corteza", "carbon": "carbon", "zanahoria": "zanahoria",
	"baya": "baya_suelta", "esporas": "bejin",
}

var _mundo: Node3D = null


func _initialize() -> void:
	await process_frame
	var filas: PackedStringArray = []
	for _y in range(12):
		filas.append(".".repeat(64))
	Terreno3D.cargar_datos(filas, {})
	_mundo = Node3D.new()
	root.add_child(_mundo)
	root.add_child(Vfx3D.new())
	Estado.nuevo()
	await _sueltos()
	await _plantas()
	await _suelo()
	await _translucidas()
	Terreno3D.olvidar_datos()
	_cerrar_prueba()


func _sueltos() -> void:
	var sensacion: bool = Sensacion3D.ACTIVA
	Sensacion3D.ACTIVA = true
	var j := Jugador3D.new()                       # fuera del árbol: solo se le pregunta dónde está
	var modelos := PIEZAS.merged({"patata": "patata", "polvo_golem": "polvo_golem",
		"lavanda": "lavanda_suelta", "flor_silvestre": "silvestre_suelta"})
	for id in modelos:
		Estado.i().items = {}
		var ruta: String = "res://arte/piezas/%s.tscn" % modelos[id]
		var b: BotinObjeto3D = BotinObjeto3D.soltar(_mundo, null, id, 1, Vector3(8.0, 0.0, 8.0))
		await process_frame
		var modelo: Node3D = b.get_node_or_null("modelo") as Node3D
		var instancia: Node3D = modelo.get_child(0) as Node3D if modelo != null and modelo.get_child_count() > 0 else null
		_ok("1 %s suelta su pieza y no la esfera" % id, b.con_modelo and instancia != null and instancia.scene_file_path == ruta and b.get_node_or_null("esfera") == null,
			instancia.scene_file_path if instancia != null else "sin modelo")
		if instancia == null:
			b.queue_free()
			continue
		var lado: float = BotinObjeto3D._lado_mayor(instancia) * modelo.scale.x
		var s: Vector3 = modelo.scale
		_ok("2 %s mide 0,4 u de lado mayor con escala uniforme" % id, absf(lado - 0.4) < 0.005 and is_equal_approx(s.x, s.y) and is_equal_approx(s.x, s.z), "lado %.3f escala %s" % [lado, s])
		# Ella a 2 u (dentro del imán, fuera del alcance de cogerla a mano): primero tira de la pieza y luego entra en la bolsa.
		j.position = Vector3(b._hasta.x + 2.0, b._hasta.y - BotinObjeto3D.ALTURA, b._hasta.z)
		b.jugador = j
		var imantado: bool = false
		for _i in 600:
			await process_frame
			if not is_instance_valid(b) or b.recogido:
				break
			imantado = imantado or b.imantado
		_ok("3 %s se imanta y se coge" % id, imantado and Estado.i().cuenta(id) == 1, "imantado %s, en la bolsa %d" % [imantado, Estado.i().cuenta(id)])
		await process_frame
	var sin: BotinObjeto3D = BotinObjeto3D.soltar(_mundo, null, "panal", 1, Vector3.ZERO)
	await process_frame
	_ok("4 un objeto sin pieza (panal) sigue con la esfera y su aro", not sin.con_modelo and sin.get_node_or_null("esfera/aro_calidad") != null)
	sin.queue_free()
	var gota: BotinObjeto3D = BotinObjeto3D.soltar(_mundo, null, "gota_veneno", 1, Vector3.ZERO)
	await process_frame
	_ok("4 la gota de veneno no se confunde con la baba: sigue con la esfera", not gota.con_modelo)
	gota.queue_free()
	var muestra: Array = (load("res://laboratorios/muestra_botin.gd") as GDScript).get_script_constant_map()["IDS"]
	_ok("4 la muestra jugable lleva los doce objetos", muestra.size() == PIEZAS.size() and muestra.all(func(id): return PIEZAS.has(id)))
	j.free()
	Sensacion3D.ACTIVA = sensacion
	Estado.i().items = {}


## Las escenas de arte/piezas que hay colgando de `n`, por el nombre de su archivo.
func _escenas(n: Node) -> PackedStringArray:
	var r: PackedStringArray = []
	if n.scene_file_path != "":
		r.append(n.scene_file_path.get_file().get_basename())
	for h in n.get_children():
		r.append_array(_escenas(h))
	return r


func _plantas() -> void:
	# planta -> [el modelo que dice `_id_visual`, las piezas sueltas que no puede llevar]
	var casos: Dictionary = {"bayas": ["arbusto_bayas", "baya_suelta"], "bejin": ["setas_amarillas", "bejin"], "tronco_resina": ["tronco_resina", "resina"], "ramas": ["ramas_suelo", "corteza"]}
	var x: int = 2
	for planta in casos:
		var r := Recolectable3D.new()
		r.preparar(Vector2i(x, 6), "", 0.0, null, planta)
		_mundo.add_child(r)
		await process_frame
		var dentro: PackedStringArray = _escenas(r)
		_ok("5 la planta %s del mundo conserva su modelo" % planta, r._id_visual() == casos[planta][0] and not dentro.has(casos[planta][1]), "%s %s" % [r._id_visual(), dentro])
		r.queue_free()
		x += 3


func _suelo() -> void:
	var casos := [
		["lavanda", "bosque", "mata_lavanda"], ["flor_silvestre", "bosque", "mata_silvestre"],
		["rebusca", "bosque", "hojarasca_rebusca"], ["rebusca", "ruinas", "cascote_rebusca"]]
	var semilla := RecolectablesAzar.semilla_forzada
	RecolectablesAzar.semilla_forzada = 170
	for i in casos.size():
		var caso: Array = casos[i]
		var r := Recolectable3D.new()
		r.bioma = caso[1]
		r.preparar(Vector2i(i + 2, 5), "", 1.0, null, caso[0])
		_mundo.add_child(r)
		await process_frame
		var id: String = caso[2]
		_ok("Suelo · %s sin cuerpos añadidos" % id, _escenas(r).has(id) and r._visual.find_children("*", "PhysicsBody3D", true, false).is_empty())
		var objeto := r.objeto
		var cantidad := r.cantidad
		Estado.i().items = {}
		_ok("Suelo · %s se recoge una sola vez" % id, r.recoger() and not r.visible_en_mundo() and not r.recoger() and Estado.i().items.get(objeto, 0) == cantidad)
		r._process(1.1)
		await process_frame
		_ok("Suelo · %s rebrota sin duplicarse" % id, r.visible_en_mundo() and _escenas(r).count(id) == 1)
		r.queue_free()
	RecolectablesAzar.semilla_forzada = semilla
	Estado.i().items = {}


func _translucidas() -> void:
	for id in ["baba_limo", "resina", "colmillo_goblin"]:
		var n: Node3D = (load("res://arte/piezas/%s.tscn" % id) as PackedScene).instantiate() as Node3D
		var alfa: bool = false
		for mi in n.find_children("*", "MeshInstance3D", true, false):
			var m: BaseMaterial3D = (mi as MeshInstance3D).get_active_material(0) as BaseMaterial3D
			alfa = m != null and m.transparency == BaseMaterial3D.TRANSPARENCY_ALPHA and m.albedo_color.a >= 0.8 and m.albedo_color.a <= 0.9 and m.backlight_enabled
		_ok("6 %s %s translúcida" % [id, "es" if id != "colmillo_goblin" else "no es"], alfa == (id != "colmillo_goblin"))
		n.free()
