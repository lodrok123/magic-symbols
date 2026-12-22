extends SceneTree
## CONSTANTES HEREDADAS DE LA MAQUETA (22/12/2026) sin ventana:
##   godot --headless --path . --script res://herramientas/prueba_constantes_guion.gd
## La maqueta (presentacion/prueba_test2.gd) es una cadena de capas (presentacion/maqueta/*.gd): `get_script_constant_map()` y `source_code` del script final
## ya no traen sus constantes ni su código, solo lo suyo, y los lectores con `.get(clave, valor_por_defecto)` se quedaban EN SILENCIO con el valor por defecto.
## Fija que `ConstantesGuion` las encuentra en la maqueta y en un nivel que hereda de ella, que la jugadora recibe VEL_ANDAR y VEL_CORRER de la maqueta
## (`Jugador3D.montar`), que el código de las capas sigue siendo legible como texto y que `get_script_property_list` ve los `@export` de las capas.

const MAQUETA: String = "res://presentacion/prueba_test2.gd"
const DERIVADA: String = "res://laboratorios/agua_efecto_referencia/nivel_jugable.gd"

var _fallos: int = 0


func _ok(nombre: String, bien: bool, info: String = "") -> void:
	print(("OK    " if bien else "FALLO ") + nombre + "  " + info)
	if not bien:
		_fallos += 1


func _initialize() -> void:
	var maq: GDScript = load(MAQUETA) as GDScript
	_ok("0 la maqueta carga", maq != null)
	if maq == null:
		print("FALLOS: %d" % _fallos)
		quit(1)
		return
	# 1 · constantes repartidas por las capas
	var k: Dictionary = ConstantesGuion.de(maq)
	_ok("1 VEL_ANDAR = 1,6 y VEL_CORRER = 3,0", is_equal_approx(float(k.get("VEL_ANDAR", -1.0)), 1.6) and is_equal_approx(float(k.get("VEL_CORRER", -1.0)), 3.0), str(k.get("VEL_ANDAR")) + " / " + str(k.get("VEL_CORRER")))
	_ok("2 S, ALTO y ALTO_AGUA", is_equal_approx(float(k.get("S", 0.0)), 2.3) and is_equal_approx(float(k.get("ALTO", 0.0)), 2.3 * 0.45) and is_equal_approx(float(k.get("ALTO_AGUA", 0.0)), 2.3 * 0.45 - 0.04))
	_ok("3 las tablas MEDIDA, MEDIDA_ANCHO y OSCURECER_SUELO", k.get("MEDIDA") is Dictionary and k.get("MEDIDA_ANCHO") is Dictionary and k.has("OSCURECER_SUELO") and k.has("ALTO_PJ") and k.has("PJ_JUGADOR"))
	_ok("4 los dos shaders (CODIGO_SUELO, CODIGO_AGUA) están en alguna capa", String(k.get("CODIGO_SUELO", "")).contains("shader_type") and String(k.get("CODIGO_AGUA", "")).contains("shader_type"))
	_ok("1b la trampa sigue ahí: get_script_constant_map() del script final NO trae VEL_ANDAR (por eso hace falta ConstantesGuion)", not maq.get_script_constant_map().has("VEL_ANDAR") and k.has("VEL_ANDAR"))
	# 2 · un nivel que hereda de la maqueta
	var der: GDScript = load(DERIVADA) as GDScript
	_ok("5 el nivel derivado carga y su base es la maqueta o una subclase de ella", der != null and _hereda_de(der, maq))
	if der != null:
		var kd: Dictionary = ConstantesGuion.de(der)
		_ok("6 el nivel derivado encuentra las constantes heredadas", kd.has("VEL_ANDAR") and kd.has("S") and kd.has("ALTO_AGUA") and kd.get("S") == k.get("S"))
	# 3 · el texto de las capas
	var texto: String = ConstantesGuion.fuente(maq)
	_ok("7 `fuente` reúne el código de las capas (shader del suelo con t_escombro y el avance del estado)", texto.contains("t_escombro") and texto.contains("estado_extra") and texto.contains("func _avanzar_estado(") and texto.contains("func _process("))
	# 4 · los @export de las capas aparecen en la lista de propiedades del script
	var nombres: Dictionary = {}
	var s: Script = maq
	while s != null:
		for p in s.get_script_property_list():
			nombres[String(p["name"])] = true
		s = s.get_base_script()
	_ok("8 las propiedades de las capas (estilo, agua_fisica, nivel, kit, zona_luz, cauce_profundo)", nombres.has("estilo") and nombres.has("agua_fisica") and nombres.has("nivel") and nombres.has("kit") and nombres.has("zona_luz") and nombres.has("cauce_profundo"))
	# 5 · la jugadora recibe la velocidad de la maqueta (este era el lector que se rompía EN SILENCIO: andaba a 1,6 por casualidad del valor por defecto)
	var sub: GDScript = GDScript.new()   # un nivel mínimo que hereda de la maqueta sin montar nada (_ready y _process vacíos)
	sub.source_code = "extends \"res://presentacion/prueba_test2.gd\"\nfunc _ready() -> void:\n\tpass\nfunc _process(_d: float) -> void:\n\tpass\n"
	sub.reload()
	var mundo: Node3D = sub.new() as Node3D
	mundo.set("_mapa", _mapa_vacio())   # un mapa vacío de hierba, para que la simulación del agua no lea fuera de rango
	mundo.set("_ancho", 40)
	mundo.set("_alto", 40)
	root.add_child(mundo)
	await process_frame
	var modelo: Pj3D = Pj3D.new()
	modelo.id = "prueba"
	mundo.set("_jugador", modelo)
	var j: Jugador3D = Jugador3D.montar(mundo)
	_ok("9 Jugador3D.montar monta a la jugadora", j != null)
	if j != null:
		_ok("10 la jugadora anda a VEL_ANDAR y corre a VEL_CORRER de la maqueta", is_equal_approx(float(j.get("_vel_andar")), float(k["VEL_ANDAR"])) and is_equal_approx(float(j.get("_vel_correr")), float(k["VEL_CORRER"])), str(j.get("_vel_andar")) + " / " + str(j.get("_vel_correr")))
	_ok("11 `Terreno3D.configurar` leyó S y ALTO de la maqueta", is_equal_approx(Terreno3D.casilla, float(k["S"])) and is_equal_approx(Terreno3D.alto_suelo, float(k["ALTO"])), str(Terreno3D.casilla) + " / " + str(Terreno3D.alto_suelo))
	# 6 · una constante estática de una capa se puede fijar desde el script final (captura_materiales_compartidos lo hace)
	var antes: Variant = maq.get("COMPARTIR_MATERIALES_PIEZA")
	maq.set("COMPARTIR_MATERIALES_PIEZA", not bool(antes))
	_ok("12 `COMPARTIR_MATERIALES_PIEZA` (static var de una capa) se cambia desde el script final", maq.get("COMPARTIR_MATERIALES_PIEZA") == (not bool(antes)), str(antes) + " → " + str(maq.get("COMPARTIR_MATERIALES_PIEZA")))
	maq.set("COMPARTIR_MATERIALES_PIEZA", antes)
	if is_instance_valid(mundo):
		mundo.free()
	print("FALLOS: %d" % _fallos)
	quit(1 if _fallos > 0 else 0)


func _mapa_vacio() -> PackedStringArray:
	var m: PackedStringArray = []
	for i in 40:
		m.append(".".repeat(40))
	return m


func _hereda_de(guion: Script, objetivo: Script) -> bool:
	var s: Script = guion
	while s != null:
		if s == objetivo:
			return true
		s = s.get_base_script()
	return false
