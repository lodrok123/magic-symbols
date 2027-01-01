extends "res://herramientas/escenario_base.gd"
## 27/12/2026 · Fotos del nivel PtHechizos: una al llegar a cada prueba y otra con su hechizo principal hecho. CON VENTANA; la carpeta va detrás de `--`:
##   tools\Godot_v4.7.2-stable_win64.exe --path . --script res://herramientas/captura_pt_hechizos.gd -- salida=C:/carpeta
## 30/12/2026: `solo=toque_buscar,toque_rebote` (lo filtra la propia revisión) fotografía solo esas. De las dos salas del toque salen la llegada y dos fotos, a los 0,15 s y a los 0,6 s de lanzar.
## 30/12: las salas del haz que gira (`haz_barre`, `haz_sigue`) se fotografían manteniendo la tecla con fuego y agua, y se miden gases y ms por fotograma.

const ESCENA: String = "res://escenas/PruebaPtHechizos.tscn"
const NORTE := Vector3(0, 0, -1)
const ESTE := Vector3(1, 0, 0)
## Por prueba: [hechizo (0-2), dirección, casilla apuntada o null, segundos hasta la foto]
const PRINCIPAL: Dictionary = {
	"escalera": [0, NORTE, null, 1.5], "cornisa": [0, NORTE, Vector2i(8, 64), 1.5], "libro": [-1, ESTE, null, 1.5], "toque": [2, ESTE, null, 0.8],
	"toque_buscar": [0, NORTE, null, 0.15], "toque_rebote": [1, NORTE, null, 0.15],
	"fila": [0, NORTE, null, 1.2], "pulso": [0, NORTE, null, 1.2], "muro": [1, NORTE, Vector2i(9, 6), 1.5]}
## 30/12: las del chorro que gira no van aquí: se juegan manteniendo la tecla (ver `_giro`). Con `-Ventana`.
const GIRAN: PackedStringArray = ["haz_barre", "haz_sigue"]
const FOTOS_GIRO: PackedFloat32Array = [0.3, 0.6, 0.9, 1.3]
const DOS_FOTOS: PackedStringArray = ["toque_buscar", "toque_rebote"]
## 31/12: las del suelo que avanza, [hechizo (0-2)]: una foto al salir, otra a medio camino y otra ya parado.
const AVANZAN: Dictionary = {"suelo_avanza": 2, "suelo_ola": 0, "suelo_gira": 1, "losa_avanza": 0}

var salida: String = ""


func _foto(nombre: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_viewport().get_texture().get_image().save_png(salida.path_join(nombre + ".png"))
	print("OK    foto " + nombre)


func _escenario() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("salida="):
			salida = a.trim_prefix("salida=")
	if salida == "":
		_ok("falta -- salida=<carpeta>", false)
		return
	DirAccess.make_dir_recursive_absolute(salida)
	Flags.nuevo()
	Estado.nuevo()
	Engine.set_meta("lab_sin_raton", true)
	root.get_window().size = Vector2i(1600, 900)
	var guion: GDScript = load("res://escenas/revision_hechizos.gd")
	guion.set("ruta_de_prueba", "user://captura_pt_hechizos.json")
	await cargar(ESCENA)
	var rev: Node = maqueta.get_node_or_null("RevisionHechizos") if maqueta != null else null
	if rev == null:
		return
	while not rev._listo:
		await process_frame
	for i in rev.piezas.size():
		rev.ir_a(i)
		await avanzar_s(2.0)
		var id: String = String(rev.piezas[i]["id"])
		var n_foto: int = i + 1
		if GIRAN.has(id):
			await _giro(rev, i, id, "%d_%s" % [n_foto, id])
			continue
		if AVANZAN.has(id):
			rev.piezas[i]["demo_sitio"] = [null, NORTE]
			_ok("hechizo de %s" % id, rev.demostrar("receta:%d" % int(AVANZAN[id])))
			var t0: float = reloj.t
			for f in [["1_sale", 0.35], ["2_medio", 1.1], ["3_parado", 3.2]]:
				await avanzar_s(maxf(float(f[1]) - (reloj.t - t0), 0.0))
				await _foto("%d_%s_%s" % [n_foto, id, f[0]])
			lanzador.retirar_avances()
			for s in lanzador.suelos_vivos():
				(s as GlifoSuelo).retirar("foto")
			continue
		await _foto("%d_%s_llegada" % [n_foto, id])
		var p: Array = PRINCIPAL[id]
		if int(p[0]) < 0:
			_tecla(KEY_H, true)
			await process_frame
			_tecla(KEY_H, false)
			for k in 60:
				await process_frame
			await _foto("%d_%s_libro" % [n_foto, id])
			_tecla(KEY_H, true)
			await process_frame
			_tecla(KEY_H, false)
			for k in 30:
				await process_frame
			continue
		rev.piezas[i]["demo_sitio"] = [p[2], (p[1] as Vector3).normalized()]
		_ok("hechizo de %s" % id, rev.demostrar("receta:%d" % int(p[0])))
		await avanzar_s(float(p[3]))
		if DOS_FOTOS.has(id):
			await _foto("%d_%s_015" % [n_foto, id])
			await avanzar_s(0.45)
			await _foto("%d_%s_060" % [n_foto, id])
			if id == "toque_buscar":          # 31/12: la bola esperando, lejos del goblin y del brasero (con fuego y con agua)
				var aparte: Vector2i = lanzador.celda_de(jugador.position) + Vector2i(0, 2)
				for r in [[0, "fuego"], [2, "agua"]]:
					await avanzar_s(3.5)
					colocar_jugador(aparte)
					rev.piezas[i]["demo_sitio"] = [null, -NORTE]
					_ok("hechizo de espera con %s" % r[1], rev.demostrar("receta:%d" % int(r[0])))
					await avanzar_s(1.0)
					await _foto("%d_%s_espera_%s" % [n_foto, id, r[1]])
		else:
			await _foto("%d_%s_hecho" % [n_foto, id])
		if id == "fila" or id == "pulso":
			if id == "pulso":
				colocar_jugador(Vector2i(9, 23))
			var n: int = lanzador.suelos_vivos().size()
			var t: float = 0.0
			while t < 14.0 and lanzador.suelos_vivos().filter(func(s: GlifoSuelo) -> bool: return not s.disparada).size() >= n:
				await process_frame
				t += 1.0 / 30.0
			await avanzar_s(0.25)
			await _foto("%d_%s_pisada" % [n_foto, id])
		for s in lanzador.suelos_vivos():
			(s as GlifoSuelo).retirar("foto")


## La cámara A apunta con su retícula y aquí no se captura el ratón: se gira la cámara hacia `meta`, que es lo que haría el ratón.
func _mirar_a(meta: Vector3) -> void:
	var d: Vector3 = meta - jugador.position
	maqueta.set("_giro_cam", fposmod(-rad_to_deg(atan2(d.x, -d.z)), 360.0))


func _gases() -> HazGasJuego:
	for n in root.find_children("*", "", true, false):
		if n is HazGasJuego:
			return n as HazGasJuego
	return null


func _cuenta_gases() -> Vector3i:
	var g: HazGasJuego = _gases()
	return Vector3i(g.creados, g.reusados, g.rechazados) if g != null else Vector3i.ZERO


## Las boquillas vivas (`HazAdornosToy`): a cuánto quedan de la base del gas que gira, y qué edad y duración tienen.
func _boquillas() -> void:
	var g: HazGasJuego = _gases()
	if g == null or g.gases().is_empty():
		return
	var gas: HazGas = g.gases().back()
	var base: Vector3 = gas.to_global(gas.params.nozzle)
	var res: PackedStringArray = []
	for n in root.find_children("*", "", true, false):
		var receta: Variant = n.get("receta")          # por la receta: Godot renombra los nodos hermanos repetidos
		if receta is Dictionary and String((receta as Dictionary).get("id", "")).begins_with("haz_boquilla"):
			var p: Vector3 = (n as Node3D).global_position
			res.append("%.2f u (edad %.2f de %.2f s)" % [Vector2(p.x - base.x, p.z - base.z).length(), float(n.get("_t")), float(n.call("duracion"))])
	var yo: Vector3 = jugador.position
	print("MEDIDA base del chorro a %.2f u de ella · %d boquillas, a la base: %s" % [Vector2(base.x - yo.x, base.z - yo.z).length(), res.size(), ", ".join(res)])


## Fuego (1) y agua (2) manteniendo la tecla. En `haz_barre` el ratón barre de delante a la derecha; en `haz_sigue` va detrás del goblin.
## Dos pasadas: una con fotos a los `FOTOS_GIRO` s de empezar a girar, y otra sin fotos que mide lo que tarda cada fotograma, quieto y girando.
func _giro(rev: Node, i: int, id: String, prefijo: String) -> void:
	var goblin: String = "haz_barre_a" if id == "haz_barre" else "haz_sigue_goblin"
	for k in 2:
		var elem: String = ["fuego", "agua"][k]
		for con_fotos in [true, false]:
			rev.ir_a(i)
			await avanzar_s(3.0)          # que se apaguen los chorros de antes
			var g: Combate3D = rev._nodo_pieza(goblin)
			_mirar_a(g.position)
			await avanzar_s(1.0)          # la cámara llega suavizada
			var antes: Vector3i = _cuenta_gases()
			_tecla([KEY_1, KEY_2][k], true)
			await avanzar_s(0.6)
			var yo: Vector3 = jugador.position
			var quieto: Array = []
			if not con_fotos:
				quieto = await _medir(0.8, Callable())
			var mover: Callable = func(t: float) -> void:
				if id == "haz_barre":
					_mirar_a(yo + Vector3(0.0, 0.0, -2.0 * Terreno3D.casilla).rotated(Vector3.UP, -deg_to_rad(minf(90.0 * t, 90.0))))
				else:
					_mirar_a(g.position)
			if con_fotos:
				var t0: float = reloj.t
				var siguiente: int = 0
				while siguiente < FOTOS_GIRO.size():
					mover.call(reloj.t - t0)
					await process_frame
					if reloj.t - t0 >= FOTOS_GIRO[siguiente]:
						await _foto("%s_%s_%02d" % [prefijo, elem, roundi(FOTOS_GIRO[siguiente] * 10.0)])
						_boquillas()
						var d: Vector3 = lanzador._haz_sost.get("dir", Vector3.ZERO)
						var m: Vector3 = jugador.call("mirada")
						print("      rumbo del chorro %.0f°, mirada %.0f°" % [rad_to_deg(atan2(d.x, -d.z)), rad_to_deg(atan2(m.x, -m.z))])
						siguiente += 1
			else:
				var girando: Array = await _medir(1.0, mover)
				print("MEDIDA %s %s fotograma quieto: media %.2f ms, p95 %.2f, peor %.2f (%d) · girando: media %.2f ms, p95 %.2f, peor %.2f (%d)" % ([id, elem] + quieto + girando))
			_tecla([KEY_1, KEY_2][k], false)
			await avanzar(3)
			var luego: Vector3i = _cuenta_gases() - antes
			print("MEDIDA %s %s gases (%s): creados %d, reusados %d, rechazados %d" % [id, elem, "con fotos" if con_fotos else "midiendo", luego.x, luego.y, luego.z])


## Durante `segundos`, los ms de reloj de cada fotograma: [media, percentil 95, peor, cuántos]. `mover` recibe el tiempo transcurrido.
func _medir(segundos: float, mover: Callable) -> Array:
	var ms: Array = []
	var t0: float = reloj.t
	var u: int = Time.get_ticks_usec()
	while reloj.t - t0 < segundos:
		if mover.is_valid():
			mover.call(reloj.t - t0)
		await process_frame
		var ahora_u: int = Time.get_ticks_usec()
		ms.append(float(ahora_u - u) / 1000.0)
		u = ahora_u
	ms.sort()
	var suma: float = 0.0
	for v in ms:
		suma += v
	return [suma / ms.size(), ms[int(ms.size() * 0.95)], ms.back(), ms.size()]
