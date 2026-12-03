extends "res://herramientas/escenario_base.gd"
## ACABADO C EN NIVELES DE VERDAD (3/12/2026; Pablo: «Haz C»). NECESITA VENTANA.
##   godot --path . --script res://herramientas/captura_agua_c_niveles.gd -- <carpeta> [bosque_proto|bosque01|cueva_agua|pantano]
## Carga niveles normales del juego (no el de ensayo), pone a la jugadora junto a donde hay más agua y comprueba:
##   1. el agua sale con el acabado C (AguaRender3D.ACABADO_C), en su material y en el de la orilla, sin el especular ancho;
##   2. sin sol (cueva) no hay chispas (c_hay_sol 0) y en el pantano no hay C;
##   3. Alt+V (acabado_c = false) la devuelve a A.
## Fotos C y A de cada nivel.
const NIVELES: Array = [
	["bosque_proto", "res://escenas/PruebaBosqueProto01.tscn", true, 1.0],
	["bosque01", "res://escenas/PruebaBosque01.tscn", true, 1.0],
	["cueva_agua", "res://escenas/PruebaCuevaAgua.tscn", true, 0.0],
	["pantano", "res://escenas/PruebaPantano.tscn", false, -1.0],
]

var _dir: String = ""


func _foto(nombre: String) -> void:
	await avanzar(6)
	root.get_viewport().get_texture().get_image().save_png(_dir.path_join(nombre + ".png"))


## La casilla de tierra pisable con más agua alrededor (radio 3).
func _junto_al_agua() -> Vector2i:
	var mejor := Vector2i(-1, -1)
	var mejor_n: int = 0
	var lado: int = int(maqueta.get("_lado"))
	for y in range(lado):
		for x in range(lado):
			var c := Vector2i(x, y)
			if maqueta.call("_letra", c) == "~" or bool((maqueta.get("_bloqueadas") as Dictionary).has(c)) or String(maqueta.call("_letra", c)) == "#":
				continue
			var n: int = 0
			for dy in range(-3, 4):
				for dx in range(-3, 4):
					var q := c + Vector2i(dx, dy)
					if q.x >= 0 and q.y >= 0 and q.x < lado and q.y < lado and Terreno3D.agua_sim != null and Terreno3D.agua_sim.profundidad_casilla(q) > 0.15:
						n += 1
			if n > mejor_n:
				mejor_n = n
				mejor = c
	return mejor


func _escenario() -> void:
	var a := OS.get_cmdline_user_args()
	_dir = a[0] if a.size() > 0 else ProjectSettings.globalize_path("user://captura_agua_c_niveles")
	DirAccess.make_dir_recursive_absolute(_dir)
	root.get_window().size = Vector2i(1600, 1000)
	# Un nivel por ejecución (-- <carpeta> <nombre>): cargar varios seguidos deja restos del anterior en pantalla. Sin nombre, todos (solo valen las comprobaciones).
	for n in NIVELES:
		if a.size() > 1 and String(n[0]) != a[1]:
			continue
		await cargar(String(n[1]), false)
		await avanzar_s(2.0)
		var r: AguaRender3D = maqueta.get("_agua_render") as AguaRender3D
		if r == null:
			_ok("%s tiene agua" % n[0], false)
			continue
		var m: ShaderMaterial = r.material_agua()
		var orilla: ShaderMaterial = r.get("_material_redondo") as ShaderMaterial
		var quiere_c: bool = bool(n[2])
		var c_mat: float = float(m.get_shader_parameter("c_activo"))
		var c_or: float = float(orilla.get_shader_parameter("c_activo")) if orilla != null else c_mat
		_ok("1 %s: acabado C %s" % [n[0], "encendido" if quiere_c else "apagado (pantano)"], r.acabado_c == quiere_c and (c_mat > 0.5) == quiere_c and (c_or > 0.5) == quiere_c,
				"acabado_c %s · c_activo %.0f / orilla %.0f" % [r.acabado_c, c_mat, c_or])
		if quiere_c:
			_ok("1 %s: sin especular ancho y con micro-normales" % n[0], float(m.get_shader_parameter("filtro_espec")) < 0.01 and m.get_shader_parameter("c_micro_a") != null,
					"filtro_espec %.2f" % float(m.get_shader_parameter("filtro_espec")))
			_ok("2 %s: chispas %s" % [n[0], "sí (hay sol)" if float(n[3]) > 0.5 else "no (sin sol)"], absf(float(m.get_shader_parameter("c_hay_sol")) - float(n[3])) < 0.01,
					"c_hay_sol %.1f" % float(m.get_shader_parameter("c_hay_sol")))
		var c: Vector2i = _junto_al_agua()
		if c.x >= 0:
			colocar_jugador(c)
		await avanzar_s(1.0)
		await _foto("%s_%s" % [n[0], "C" if r.acabado_c else "sinC"])
		if quiere_c:
			r.acabado_c = false
			await avanzar_s(0.3)
			_ok("3 %s: Alt+V la devuelve a A" % n[0], float(m.get_shader_parameter("c_activo")) < 0.5 and absf(float(m.get_shader_parameter("filtro_espec")) - AguaRender3D.FILTRO_ESPECULAR) < 0.01)
			await _foto("%s_A" % n[0])
			r.acabado_c = true
