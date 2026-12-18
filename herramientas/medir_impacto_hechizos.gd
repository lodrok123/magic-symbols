extends "res://herramientas/prueba_colisiones_mapa.gd"
## DÓNDE SE PARA UN PROYECTIL FRENTE A CADA ASSET (13/12/2026, Pablo: «revisión de los colisionados de los hechizos con distintos assets; que el punto de
## colisión sea lógico con lo que se esperaría»). Sin ventana:
##   godot --headless --fixed-fps 30 --path . --script res://herramientas/medir_impacto_hechizos.gd -- PruebaMuestrarioReactivos PruebaBosque02
##
## Qué hace. Carga la escena de verdad y, para cada casilla con algo (bloqueada, o con un reactivo), dispara una flecha desde cada casilla vecina libre
## (N, S, E, O) apuntando al modelo que hay en ella. La flecha es la del juego: un `HechizoVivo` en seco (no cambia nada del nivel) avanzado con el paso de la
## física (1/60 s), el mismo código que `HechizoVivo.prever`. Compara dos cosas:
##   · «se para»: dónde dice la lógica que acaba el proyectil (`p`, lo que recibe el VFX de impacto en `terminado`);
##   · «se ve»: la primera casilla fina (0,1 u) con modelo a la altura del cuerpo que encuentra la recta del disparo (la planta de `prueba_colisiones_mapa`).
## HUECO = distancia entre las dos, descontado el radio del proyectil: > 0 el impacto salta EN EL AIRE antes de tocar el modelo; < 0 lo atraviesa antes de parar.
## Falla (FALLO) el asset cuyo hueco mediano pasa de HUECO_MAX o baja de −DENTRO_MAX. Guarda todos los disparos en user://impacto_hechizos/<mapa>.csv.

const MAPAS_IMPACTO: PackedStringArray = ["PruebaMuestrarioReactivos", "PruebaBosque02", "PruebaCueva"]
const DT: float = 1.0 / 60.0
const HUECO_MAX: float = 0.35            ## u: lo que se tolera entre el borde del proyectil y el modelo al parar (un paso de vuelo a 60 Hz es ≈ 0,3 u)
const DENTRO_MAX: float = 0.35           ## u: lo que se tolera que el centro del proyectil se meta en el modelo antes de parar
const VER_MAX: float = 4.0               ## u: hasta dónde se busca modelo por la recta, desde la casilla de salida
const DIRS: Array = [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]

var _elementos: PackedStringArray = ["fuego"]
var _glifo: String = "flecha"            ## «glifo=linea_x» mide el HAZ: dónde se ve acabar (su punta) frente al modelo


func _escenario() -> void:
	var lista: PackedStringArray = []
	for a in OS.get_cmdline_user_args():
		if String(a).begins_with("elem="):
			_elementos = String(a).trim_prefix("elem=").split(",")
		elif String(a).begins_with("glifo="):
			_glifo = String(a).trim_prefix("glifo=")
		else:
			lista.append(a)
	if lista.is_empty():
		lista = MAPAS_IMPACTO
	for nombre in lista:
		var ruta: String = "res://escenas/%s.tscn" % String(nombre).trim_suffix(".tscn")
		if not ResourceLoader.exists(ruta):
			_ok("existe %s" % ruta, false)
			continue
		await _mapa_impacto(ruta)


func _mapa_impacto(ruta: String) -> void:
	print("")
	print("##### %s" % ruta.get_file())
	_vis.clear()
	_macizo.clear()
	_inst.clear()
	_cache.clear()
	await cargar(ruta, true)
	if maqueta == null or jugador == null:
		return
	var n_esp: int = 0
	while n_esp < 120 and not (Terreno3D.fuente is Terreno3D.FuenteNodos):
		await process_frame
		n_esp += 1
	print("      solidez: %s" % ("por colisión real (FuenteNodos)" if Terreno3D.fuente is Terreno3D.FuenteNodos else "por casillas (FuenteCasillas)"))
	_planta_lotes()
	_planta_mallas(maqueta)
	for el in _elementos:
		_medir(ruta.get_file().get_basename(), String(el))
	maqueta.queue_free()
	maqueta = null
	await avanzar(6)


## El `Hechizo` de «elemento + flecha» tal como lo construye el libro (sin lanzarlo).
func _hechizo_flecha(elemento: String) -> Hechizo:
	lanzador.select_page(0)
	lanzador.clear_sequence()
	lanzador.place_element(elemento)
	lanzador.place_sigil(_glifo)
	lanzador.cooldown_left[0] = 0.0
	lanzador.cast_page(0)
	if not lanzador.modo_lanzar:
		return null
	var datos: Dictionary = lanzador._preparado
	lanzador._salir_modo(true)
	lanzador._preparado = {}
	return lanzador.hechizo_de(datos)


## Un disparo en seco con el paso de la física. {p, causa, radio, golpes}.
func _disparo(h: Hechizo, origen: Vector3, dir: Vector3) -> Dictionary:
	var v := HechizoVivo.new()
	v.lanz = lanzador
	v.h = h
	v.g = h.geo()
	v.elemento = h.elemento
	v.estado = h.estado_materia if HechizoVivo.MATERIA_V2.has(h.estado_materia) else HechizoVivo.ESTADO_RESERVA_V2
	v.data = h.fuente
	v.seco = true
	v.prevision = {"golpes": [], "suelo": [], "fin": Vector3.INF, "causa": "", "rebotes": 0, "cruces": []}
	v.linaje = HechizoVivo.Linaje.new()
	v._iniciar_proyectil(origen, dir, Vector3.ZERO)
	var y0: float = v.p.y
	var pasos: int = 0
	while v.activo and not v.volviendo and pasos < 900:
		v.paso(DT)
		pasos += 1
	var res: Dictionary = {"p": v.p, "causa": String(v.prevision["causa"]), "radio": v._radio_u, "y0": y0,
		"golpes": (v.prevision["golpes"] as Array).size(), "sitio": v.prevision["fin"]}
	v.free()
	return res


## Centro (en planta) del modelo que se ve dentro de la casilla `c`; el centro de la casilla si no se ve nada.
func _centro_modelo(c: Vector2i) -> Vector3:
	var cas: float = Terreno3D.casilla
	var k0: Vector2i = _fina(Vector3(c.x * cas, 0.0, c.y * cas))
	var k1: Vector2i = _fina(Vector3((c.x + 1) * cas - 0.001, 0.0, (c.y + 1) * cas - 0.001))
	var suma := Vector2.ZERO
	var n: int = 0
	for z in range(k0.y, k1.y + 1):
		for x in range(k0.x, k1.x + 1):
			if _vis.has(Vector2i(x, z)):
				suma += Vector2((x + 0.5) * CELDA, (z + 0.5) * CELDA)
				n += 1
	if n == 0:
		return Terreno3D.centro_de(c, 0.0)
	return Vector3(suma.x / n, 0.0, suma.y / n)


## Cuánto llena el modelo su casilla (0..1).
func _llenado(c: Vector2i) -> float:
	var cas: float = Terreno3D.casilla
	var k0: Vector2i = _fina(Vector3(c.x * cas, 0.0, c.y * cas))
	var k1: Vector2i = _fina(Vector3((c.x + 1) * cas - 0.001, 0.0, (c.y + 1) * cas - 0.001))
	var n: int = 0
	var total: int = 0
	for z in range(k0.y, k1.y + 1):
		for x in range(k0.x, k1.x + 1):
			total += 1
			if _vis.has(Vector2i(x, z)):
				n += 1
	return float(n) / float(maxi(total, 1))


## Distancia por la recta (desde `o`, dirección `d` en planta) al primer modelo que se ve más allá de `desde_m`. INF si no hay en VER_MAX.
## Solo cuenta el modelo que está DENTRO de la casilla `c` (la del blanco): la hierba o las flores de la casilla de disparo no son lo que se apunta.
func _primer_modelo(o: Vector3, d: Vector3, c: Vector2i) -> float:
	var s: float = 0.0
	while s < VER_MAX + Terreno3D.casilla * 2.0:
		var q: Vector3 = o + d * s
		if Terreno3D.celda_de(q) == c and _vis.has(_fina(q)):
			return s
		s += 0.02
	return INF


func _rotulo_de(c: Vector2i) -> String:
	var mejor: String = ""
	var mejor_d: float = INF
	var centro: Vector3 = Terreno3D.centro_de(c, 0.0)
	for dz in range(-1, 2):
		for dx in range(-1, 2):
			for it in (_inst.get(c + Vector2i(dx, dz), []) as Array):
				var p: Vector3 = (it as Array)[1]
				var dd: float = Vector2(p.x - centro.x, p.z - centro.z).length() + (0.0 if (dx == 0 and dz == 0) else 5.0)
				if dd < mejor_d:
					mejor_d = dd
					mejor = String((it as Array)[0])
	var l: String = Terreno3D.letra_de(c)
	if l == "#":
		return "pared # (%s)" % (mejor if mejor_d < 5.0 else "sin modelo")
	return mejor if mejor_d < 5.0 else "(sin modelo) letra «%s»" % l


func _medir(mapa: String, elemento: String) -> void:
	var h: Hechizo = _hechizo_flecha(elemento)
	if h == null or not (h.proyectil or h.haz):
		_ok("%s: «%s + flecha» es un proyectil" % [mapa, elemento], false)
		return
	var lado: int = int(maqueta.get("_lado"))
	var cas: float = Terreno3D.casilla
	var con_reactivo: Dictionary = {}
	for n in get_nodes_in_group("reactivo3d"):
		if n is Node3D and not HechizoVivo.fuera_de_juego(n):
			con_reactivo[Terreno3D.celda_de((n as Node3D).global_position)] = n
	var filas: Array = []
	var por_asset: Dictionary = {}
	for y in range(lado):
		for x in range(lado):
			var c := Vector2i(x, y)
			if not Terreno3D.en_mapa(c) or Terreno3D.es_vacio(c):
				continue
			var solida: bool = Terreno3D.celda_solida(c, 0)
			if not solida and not con_reactivo.has(c):
				continue
			var rot: String = _rotulo_de(c)
			if con_reactivo.has(c) and not rot.begins_with("reactivo:"):
				var r3: Node = con_reactivo[c]
				rot = "reactivo:" + String(r3.get("tipo")) if r3 is Reactivo3D else String((r3.get_script() as Script).get_global_name())
			var blanco: Vector3 = _centro_modelo(c)
			for dv in DIRS:
				var d2: Vector2i = dv
				var c1: Vector2i = c - d2
				if not Terreno3D.en_mapa(c1) or Terreno3D.celda_solida(c1, 0) or con_reactivo.has(c1) or Terreno3D.es_agua(c1) \
						or Terreno3D.altura_en(c1) != Terreno3D.altura_en(c) and not solida:
					continue
				var c2: Vector2i = c1 - d2
				var c0: Vector2i = c2 if (Terreno3D.en_mapa(c2) and not Terreno3D.celda_solida(c2, 0) and not con_reactivo.has(c2) \
						and Terreno3D.altura_en(c2) == Terreno3D.altura_en(c1)) else c1
				var origen: Vector3 = Terreno3D.centro_de(c0, Terreno3D.y_pies(c0))
				var dir := Vector3(blanco.x - origen.x, 0.0, blanco.z - origen.z).normalized()
				var r: Dictionary = {}
				if h.haz:
					var pv: Dictionary = HechizoVivo.prever(h, lanzador, origen, dir)
					var cam: Array = pv.get("caminos", [])
					if cam.is_empty() or (cam[0] as PackedVector3Array).size() < 2:
						continue
					var punta: Vector3 = (cam[0] as PackedVector3Array)[1]
					if Vector2(punta.x - origen.x, punta.z - origen.z).length() >= h.alcance_haz * cas - 0.2:
						continue                                # no se paró contra nada: acabó su alcance
					r = {"p": punta, "causa": "haz", "radio": 0.0, "y0": Terreno3D.y_pies(c0), "golpes": (pv.get("golpes", []) as Array).size()}
				else:
					r = _disparo(h, origen, dir)
				var p: Vector3 = r["p"]
				var s_para: float = Vector2(p.x - origen.x, p.z - origen.z).length()
				var s_ve: float = _primer_modelo(origen, dir, c)
				var hueco: float = INF if s_ve == INF else s_ve - s_para - float(r["radio"])
				var fila: Dictionary = {"asset": rot, "celda": c, "dir": d2, "causa": r["causa"], "para": s_para, "ve": s_ve, "hueco": hueco,
					"radio": r["radio"], "solida": solida, "llena": _llenado(c), "y": float(r["y0"]) - Terreno3D.y_pies(c0), "golpes": r["golpes"]}
				filas.append(fila)
				if not por_asset.has(rot):
					por_asset[rot] = []
				(por_asset[rot] as Array).append(fila)
	_volcar_csv(mapa, elemento, filas)
	print("")
	print("      %s · %s + %s · %d disparos a %d assets (radio del proyectil %.2f u, vuela a %.2f u del suelo, %.2f u por paso)" % [mapa, elemento, _glifo, filas.size(),
		por_asset.size(), float(filas[0]["radio"]) if not filas.is_empty() else 0.0, float(filas[0]["y"]) if not filas.is_empty() else 0.0, h.velocidad * cas * DT])
	print("      %-44s %4s  %7s %7s %7s  %5s  %s" % ["asset", "n", "mediana", "mín", "máx", "llena", "causas"])
	var nombres: Array = por_asset.keys()
	nombres.sort_custom(func(a, b): return _mediana(por_asset[a]) > _mediana(por_asset[b]))
	for nombre in nombres:
		var fs: Array = por_asset[nombre]
		var hs: Array = []
		var causas: Dictionary = {}
		var llena: float = 0.0
		for f in fs:
			causas[f["causa"]] = int(causas.get(f["causa"], 0)) + 1
			llena += float(f["llena"])
			if float(f["hueco"]) != INF:
				hs.append(float(f["hueco"]))
		hs.sort()
		var med: float = _mediana(fs)
		var txt: String = "      %-44s %4d  %7s %7s %7s  %4d%%  %s" % [String(nombre).left(44), fs.size(), _u(med), _u(hs[0] if not hs.is_empty() else INF),
			_u(hs[hs.size() - 1] if not hs.is_empty() else INF), int(round(100.0 * llena / fs.size())), str(causas)]
		print(txt)
		if med != INF and String(nombre).begins_with("pared #"):
			if med > HUECO_MAX or med < -DENTRO_MAX:
				_aviso("%s · %s: pared de terreno, hueco mediano %s" % [mapa, nombre, _u(med)])
		elif med != INF:
			_ok("%s · %s · %s: el impacto queda junto al modelo (hueco mediano %s)" % [mapa, elemento, nombre, _u(med)], med <= HUECO_MAX and med >= -DENTRO_MAX)


func _mediana(fs: Array) -> float:
	var hs: Array = []
	for f in fs:
		if float(f["hueco"]) != INF:
			hs.append(float(f["hueco"]))
	if hs.is_empty():
		return INF
	hs.sort()
	return float(hs[hs.size() / 2])


func _u(x: float) -> String:
	return "  —" if x == INF else "%+.2f" % x


func _volcar_csv(mapa: String, elemento: String, filas: Array) -> void:
	DirAccess.make_dir_recursive_absolute("user://impacto_hechizos")
	var ruta: String = "user://impacto_hechizos/%s_%s_%s.csv" % [mapa, elemento, _glifo]
	var fa: FileAccess = FileAccess.open(ruta, FileAccess.WRITE)
	if fa == null:
		return
	fa.store_line("asset;cx;cy;dx;dy;causa;se_para;se_ve;hueco;radio;solida;llena;golpes")
	for f in filas:
		fa.store_line("%s;%d;%d;%d;%d;%s;%.3f;%.3f;%.3f;%.3f;%s;%.2f;%d" % [f["asset"], (f["celda"] as Vector2i).x, (f["celda"] as Vector2i).y, (f["dir"] as Vector2i).x,
			(f["dir"] as Vector2i).y, f["causa"], f["para"], f["ve"] if f["ve"] != INF else -1.0, f["hueco"] if f["hueco"] != INF else 99.0, f["radio"],
			"si" if f["solida"] else "no", f["llena"], f["golpes"]])
	fa.close()
	print("      disparos: %s" % ProjectSettings.globalize_path(ruta))
