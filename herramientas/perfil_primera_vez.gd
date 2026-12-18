extends "res://herramientas/escenario_base.gd"
## 16/12/2026 · TIRONES DE «PRIMERA VEZ» (Pablo: «hay pequeños tirones de vez en cuando»). Un efecto que se prepara al usarse por primera vez
## (compilar su shader, cargar su textura) da un fotograma largo esa vez y ninguno después. Esta herramienta lanza cada hechizo del kit del nivel
## DOS veces y compara el peor fotograma tras la primera con el de la segunda; después anda un tramo y espera a que caduquen los estados del
## suelo, apuntando cada fotograma largo. CON VENTANA.
##   godot --path . --fixed-fps 60 --resolution 1600x900 -s res://herramientas/perfil_primera_vez.gd -- <escena.tscn> [x y de la casilla] [dx dz]
## Líneas `@@HECHIZO` (una por hechizo), `@@LARGO` (fotogramas sueltos de más de LARGO_MS fuera de los lanzamientos) y `@@RESUMEN`.

const LARGO_MS: float = 20.0
const TRAS_LANZAR_S: float = 2.5

var _t_ult: int = 0


func _peor_durante(segundos: float) -> float:
	var peor: float = 0.0
	var fin: int = Time.get_ticks_msec() + int(segundos * 1000.0)
	_t_ult = Time.get_ticks_usec()
	while Time.get_ticks_msec() < fin:
		await process_frame
		var ahora: int = Time.get_ticks_usec()
		peor = maxf(peor, float(ahora - _t_ult) / 1000.0)
		_t_ult = ahora
	return peor


func _escenario() -> void:
	Engine.set_meta("lab_sin_raton", true)
	kit_de_pruebas = false
	var a: PackedStringArray = OS.get_cmdline_user_args()
	root.size = Vector2i(1600, 900)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	await cargar(a[0] if a.size() > 0 else "res://escenas/PruebaDemoNovedades.tscn", false, 4800)
	if maqueta == null:
		return
	jugador.set("vida", 9999.0)
	if a.size() >= 3:
		colocar_jugador(Vector2i(int(a[1]), int(a[2])))
	var dir := Vector3(float(a[3]) if a.size() >= 5 else -1.0, 0.0, float(a[4]) if a.size() >= 5 else 0.0).normalized()
	await avanzar(300)
	var reposo: float = await _peor_durante(3.0)
	print("@@REPOSO peor fotograma en 3 s sin hacer nada: %.1f ms" % reposo)
	var lanz: Node = root.find_child("Lanzador3D", true, false)
	var kit: Dictionary = {}
	if lanz != null and lanz.get("KITS") is Dictionary:
		kit = (lanz.get("KITS") as Dictionary).get(String(maqueta.get("kit")), {})
	var sellos: Array = kit.get("sellos", ["fuego", "agua", "tierra"])
	var glifos: Array = [[]]
	for g in kit.get("glifos", ["flecha", "haz", "muro", "barrera", "altura", "raido", "suelo"]):
		glifos.append([g])
	var malos: int = 0
	var no_salieron: int = 0
	for s in sellos:
		for g in glifos:
			var peores: Array = []
			var salio: bool = true
			for vez in 2:
				if lanz != null and lanz.get("tinta") != null:
					lanz.get("tinta").call("rellenar")
				_t_ult = Time.get_ticks_usec()
				salio = lanzar(String(s), g, dir) and salio
				peores.append(await _peor_durante(TRAS_LANZAR_S))
			if not salio:
				no_salieron += 1
			var primera_vez: bool = float(peores[0]) >= LARGO_MS and float(peores[0]) > float(peores[1]) * 1.6
			if primera_vez:
				malos += 1
			print("@@HECHIZO %s + %s · 1ª %.1f ms · 2ª %.1f ms%s%s" % [s, "solo" if g.is_empty() else String(g[0]), peores[0], peores[1],
				"  ← TIRÓN DE PRIMERA VEZ" if primera_vez else ("  ← largo las dos veces" if float(peores[1]) >= LARGO_MS else ""), "" if salio else "  (no salió)"])
	# Después: los estados del suelo caducan (mojado, quemado, escombro…) y sueltan sus efectos. 30 s apuntando cada fotograma largo.
	var largos: int = 0
	var t0: int = Time.get_ticks_msec()
	_t_ult = Time.get_ticks_usec()
	while Time.get_ticks_msec() - t0 < 30000:
		await process_frame
		var ahora: int = Time.get_ticks_usec()
		var ms: float = float(ahora - _t_ult) / 1000.0
		_t_ult = ahora
		if ms >= LARGO_MS:
			largos += 1
			print("@@LARGO a los %.1f s de acabar · %.1f ms" % [float(Time.get_ticks_msec() - t0) / 1000.0, ms])
	print("@@RESUMEN %d hechizos con tirón de primera vez · %d fotogramas largos en los 30 s de después · %d hechizos que no salieron" % [malos, largos, no_salieron])
