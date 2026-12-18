extends "res://herramientas/escenario_base.gd"
## MEDIDA de cómo anda la jugadora entre niveles y por las escaleras (11/12/2026). NO arregla nada: solo mide y fotografía.
## Por cada fotograma apunta la posición, el suelo LÓGICO (y_pies + realce_en), el suelo DIBUJADO bajo los pies (rayo vertical contra los
## triángulos de las mallas visibles, hecho con Geometry3D.ray_intersects_triangle), el estado (en_suelo, trepando, vy), el clip de animación
## y, a 0,25 u delante / detrás / izquierda / derecha, si hay algo DIBUJADO por encima de los pies + 0,15 (el cuerpo se mete en algo).
## NECESITA VENTANA (sin ella las mallas pueden no dar sus triángulos). Una escena por ejecución (el estado estático de Terreno3D no se limpia):
##   Godot --path . --resolution 1600x900 --fixed-fps 60 --script res://herramientas/medir_andar_alturas.gd -- escaleras
##   ... -- alturas        ... -- sumicio
## Escribe en docs/capturas/andar_alturas_2026-12-11/: resumen_<escena>.md, csv/<recorrido>.csv y las capturas (juego y perfil de cerca).
## Se registra por fotograma RENDERIZADO (la jugadora se mueve en _process, no en física); con --fixed-fps 60 cada fotograma dura 1/60 s.

const DIR: String = "res://docs/capturas/andar_alturas_2026-12-11"
const RADIO: float = 0.25                 ## radio del cuerpo para las sondas
const UMBRAL_METIDO: float = 0.15         ## geometría dibujada más de esto por encima de los pies = metido
const CUBO: float = 1.0                   ## lado (u) de las celdas del índice de triángulos
const OBJ_POR_ESCENA: int = 2             ## capturas por escena (los peores momentos)
const EXCLUIR: PackedStringArray = ["hierba", "grass", "agua", "water", "particul", "efecto", "fx", "sombra", "shadow", "niebla", "nube", "cielo", "sky",
	"brillo", "glow", "cantos", "guijarro", "decorado", "arteborde", "artefondo", "artecomposiciones", "grimorio", "brazal", "ropa", "jugadora", "raices_secas", "ramas_suelo", "rocas_pequenas", "luz", "light", "mira", "linea", "marcador", "decal", "flecha", "aviso", "contorno"]

var _escena: String = ""
var _w: Vector2 = Vector2.UP              ## hacia dónde empuja W (plano XZ)
var _d: Vector2 = Vector2.RIGHT           ## y D
var _tri: PackedVector3Array = PackedVector3Array()
var _cubo: Dictionary = {}
var _resultados: Array = []
var _info_malla: String = ""
## Casillas cuyo suelo NO se dibuja en esta máquina (el pack Lost Cave no está en el repo: la malla de las escaleras no existe). Sus fotogramas se
## cuentan aparte en «pies−dibujado fuera del bloque».
var _excluir: Array = []


func _c(x: int, y: int) -> Vector2:
	var p: Vector3 = Terreno3D.centro_de(Vector2i(x, y), 0.0)
	return Vector2(p.x, p.z)


func _escenario() -> void:
	var fotos: bool = false
	var volcado: bool = false
	for a in OS.get_cmdline_user_args():
		if String(a) == "fotos":
			fotos = true
		elif String(a) == "volcado":
			volcado = true
		else:
			_escena = String(a)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DIR + "/csv"))
	Engine.set_meta("lab_sin_raton", true)
	var recorridos: Array = []
	match _escena:
		"escaleras":
			await cargar("res://laboratorios/LabCamaraPerspectivaEscaleras3D.tscn", false)
			maqueta.call("fijar_modo", 1, 3)
			await avanzar_s(1.0)
			maqueta.set("_giro_cam", 0.0)
			await _medir_ejes(_c(14, 13))
			recorridos = _recorridos_escaleras()
			_excluir = [Rect2i(11, 10, 2, 2), Rect2i(7, 6, 2, 2)]
		"alturas":
			await cargar("res://laboratorios/lab_alturas/LabAlturasBosque.tscn", false)
			await avanzar_s(2.0)
			await _medir_ejes(_c(10, 10))
			recorridos = _recorridos_alturas()
		"sumicio":
			await cargar("res://escenas/PruebaMonteSumicio.tscn", true)
			await avanzar_s(2.0)
			recorridos = _recorridos_sumicio()
			if not recorridos.is_empty():
				await _medir_ejes((recorridos[0] as Dictionary)["inicio"] as Vector2)
		_:
			print("Falta el argumento: escaleras | alturas | sumicio")
			return
	if volcado:
		_volcar_mm()
		return
	if fotos:
		await _modo_fotos()
		return
	print("ejes medidos: W=%s D=%s · recorridos: %d [%d ms] fps %d" % [_w, _d, recorridos.size(), Time.get_ticks_msec(), Engine.get_frames_per_second()])
	if recorridos.is_empty():
		print("SIN RECORRIDOS (no se pudo montar el escenario)")
		return
	# Primera pasada: medir.
	for r in recorridos:
		var res: Dictionary = await _recorrer(r as Dictionary)
		_resultados.append(res)
		_escribir_csv(res)
		print("== %s: %s" % [res["id"], _linea_resumen(res)])
	var objetivos: Array = _elegir_objetivos()
	var fj: FileAccess = FileAccess.open(DIR + "/objetivos_%s.json" % _escena, FileAccess.WRITE)
	fj.store_string(JSON.stringify(objetivos))
	fj.close()
	_escribir_resumen(objetivos)
	print("Terminado. Resultados en ", ProjectSettings.globalize_path(DIR))


# ---------------------------------------------------------------------------------------------------------------------
#  Recorridos
# ---------------------------------------------------------------------------------------------------------------------

func _rec(id: String, titulo: String, inicio: Vector2, pasos: Array, correr: bool = false, max_s: float = 12.0, reposo: float = 0.6) -> Dictionary:
	return {"id": id, "titulo": titulo, "inicio": inicio, "pasos": pasos, "correr": correr, "max_s": max_s, "reposo": reposo}


func _p(p: Vector2, salto: float = 0.0) -> Dictionary:
	return {"p": p, "salto": salto}


func _recorridos_escaleras() -> Array:
	var xb1: float = (_c(11, 10).x + _c(12, 10).x) * 0.5 + 0.05      # eje de la escalera 1 (entre sus dos columnas; +0,05 para no caer justo en la raya)
	var xb2: float = (_c(7, 6).x + _c(8, 6).x) * 0.5 + 0.05
	var r: Array = []
	r.append(_rec("1a_esc1_sube_andando", "Escalera 1 subiendo recta, andando (fila 12 → piso de la fila 9)", Vector2(xb1, _c(11, 12).y), [_p(Vector2(xb1, _c(11, 8).y))]))
	r.append(_rec("1b_esc1_sube_corriendo", "Escalera 1 subiendo recta, corriendo", Vector2(xb1, _c(11, 12).y), [_p(Vector2(xb1, _c(11, 8).y))], true))
	r.append(_rec("2a_esc1_baja_andando", "Escalera 1 bajando recta, andando (piso → fila 13)", Vector2(xb1, _c(11, 8).y), [_p(Vector2(xb1, _c(11, 13).y))]))
	r.append(_rec("2b_esc1_baja_corriendo", "Escalera 1 bajando recta, corriendo", Vector2(xb1, _c(11, 8).y), [_p(Vector2(xb1, _c(11, 13).y))], true))
	r.append(_rec("3a_esc2_sube_andando", "Escalera 2 subiendo (nivel 2 → 4), andando", Vector2(xb2, _c(7, 9).y), [_p(Vector2(xb2, _c(7, 3).y))]))
	r.append(_rec("3b_esc2_sube_corriendo", "Escalera 2 subiendo, corriendo", Vector2(xb2, _c(7, 9).y), [_p(Vector2(xb2, _c(7, 3).y))], true))
	r.append(_rec("4a_lado_fila_baja_este", "Entrar de lado en la fila baja: de (10,11) andando al este hasta (14,11)", _c(10, 11), [_p(_c(14, 11))]))
	r.append(_rec("4b_lado_fila_alta_oeste", "Entrar de lado en la fila alta: de (13,10) andando al oeste hasta (10,10), sin saltar", _c(13, 10), [_p(_c(10, 10))], false, 6.0))
	r.append(_rec("4c_lado_fila_alta_oeste_salto", "Igual que 4b pero saltando antes de entrar", _c(13, 10), [_p(_c(10, 10), 6.2)], false, 6.0))
	r.append(_rec("5a_sale_fila_alta_este", "Salir por el lado desde la fila alta (12,10) al este hasta (15,10) (cae 1 nivel)", _c(12, 10), [_p(_c(15, 10))], false, 6.0))
	r.append(_rec("5b_sale_fila_alta_oeste", "Salir por el lado desde la fila alta (11,10) al oeste hasta (8,10) (cae 1 nivel)", _c(11, 10), [_p(_c(8, 10))], false, 6.0))
	return r


func _recorridos_alturas() -> Array:
	var e: float = _c(8, 5).x + Terreno3D.casilla * 0.5       # cara este del +1 (x)
	var z: float = _c(8, 5).y + Terreno3D.casilla * 0.5       # cara sur del +1 (z)
	var r: Array = []
	r.append(_rec("6a_pared_mas1_sin_salto", "Andar al norte contra la pared del +1 sin saltar (de (7,7) hacia (7,2))", _c(7, 7), [_p(_c(7, 2))], false, 6.0))
	r.append(_rec("6b_pared_mas1_con_salto", "Andar al norte con salto: 0 → +1 → +2", _c(7, 7), [_p(_c(7, 4), 4.2), _p(_c(7, 2), 4.1)], false, 9.0))
	r.append(_rec("6c_borde_mas1_este", "Del +1 al este por el borde: de (6,4) a (11,4) (cae 1)", _c(6, 4), [_p(_c(11, 4))], false, 10.0))
	r.append(_rec("6d_borde_mas2_sur", "Del +2 al sur a nivel 0: de (12,2) a (12,6) (cae 2)", _c(12, 2), [_p(_c(12, 6))], false, 7.0))
	r.append(_rec("6e_esquina_mas1_diagonal", "En el +1, en diagonal hacia la esquina redondeada (8,5) y fuera", _c(6, 4), [_p(Vector2(e - 0.12, z - 0.12)), _p(Vector2(e + 1.3, z + 1.3))], false, 9.0))
	r.append(_rec("6f_esquina_fuera_nivel0", "Por fuera en el nivel 0, a 0,3 u de la cara este y de la cara sur, rodeando la esquina (8,5)", Vector2(e + 0.3, z - 1.6),
		[_p(Vector2(e + 0.3, z + 0.3)), _p(Vector2(e - 1.6, z + 0.3))], false, 9.0))
	return r


## Busca en Terreno3D.rampas una rampa lateral de media planta (4 datos) y una cuña de esquina (6 datos) con el camino despejado.
func _recorridos_sumicio() -> Array:
	var laterales: int = 0
	var cuñas: int = 0
	var lat_c: Array = []
	var esq_c: Array = []
	for c in Terreno3D.rampas:
		for dato in (Terreno3D.rampas[c] as Array):
			var da: Array = dato
			if da.size() == 6:
				cuñas += 1
				esq_c.append(da)
			elif da.size() == 4:
				laterales += 1
				lat_c.append([c, da])
	print("Terreno3D.rampas: %d casillas · %d rampas laterales (4 datos) · %d cuñas de esquina (6 datos)" % [Terreno3D.rampas.size(), laterales, cuñas])
	var r: Array = []
	# Rampa lateral de media planta: desnivel ≈ 0,5175.
	for cd in lat_c:
		var da: Array = (cd as Array)[1]
		var desnivel: float = float(da[3])
		if absf(desnivel - 0.5175) > 0.08:
			continue
		var n: Vector2 = da[0]
		var borde: float = float(da[1])
		var w: float = float(da[2])
		var cc: Vector2i = (cd as Array)[0]
		var pc: Vector3 = Terreno3D.centro_de(cc, 0.0)
		var t: Vector2 = Vector2(-n.y, n.x)
		var lateral: float = Vector2(pc.x, pc.z).dot(t)
		var a: Vector2 = n * (borde + w + 1.0) + t * lateral      # lado bajo
		var b: Vector2 = n * (borde - 1.0) + t * lateral          # lado alto
		if not _despejado(a, b):
			continue
		print("  rampa lateral elegida: casilla %s, n=%s, borde=%.3f, w=%.3f, desnivel=%.4f; de %s a %s" % [str(cc), str(n), borde, w, desnivel, str(a), str(b)])
		r.append(_rec("7a_rampa_sube", "Monte Sumicio: rampa de media planta, subiendo (casilla %s)" % str(cc), a, [_p(b)], false, 8.0))
		r.append(_rec("7b_rampa_baja", "Monte Sumicio: la misma rampa bajando", b, [_p(a)], false, 8.0))
		r.append(_rec("7c_rampa_sube_corriendo", "Monte Sumicio: la misma rampa subiendo, corriendo", a, [_p(b)], true, 8.0))
		break
	# Cuña de esquina saliente: en diagonal hacia la esquina y de vuelta.
	for da2 in esq_c:
		var dd: Array = da2
		var n1: Vector2 = dd[0]
		var n2: Vector2 = dd[1]
		var esq: Vector2 = dd[2]
		var w2: float = float(dd[3])
		var dir: Vector2 = (n1 + n2).normalized()
		var a2: Vector2 = esq + dir * (w2 + 1.1)
		var b2: Vector2 = esq - dir * 1.1
		if not _despejado(a2, b2):
			continue
		print("  cuña elegida: esquina %s, n1=%s n2=%s, w=%.3f, alto_arriba_rel=%.3f, alto_abajo_rel=%.3f; de %s a %s" % [str(esq), str(n1), str(n2), w2, float(dd[4]), float(dd[5]), str(a2), str(b2)])
		r.append(_rec("7d_cuna_sube_diagonal", "Monte Sumicio: esquina saliente con cuña, en diagonal subiendo", a2, [_p(b2)], false, 8.0))
		r.append(_rec("7e_cuna_baja_diagonal", "Monte Sumicio: la misma cuña bajando en diagonal", b2, [_p(a2)], false, 8.0))
		break
	if r.is_empty():
		print("No se encontró ninguna rampa/cuña con el camino despejado.")
	return r


## ¿Se puede estar en toda la línea a-b (casillas sin bloquear, dentro del mapa, sin formas parciales cerca)?
func _despejado(a: Vector2, b: Vector2) -> bool:
	var largo: float = a.distance_to(b)
	var pasos: int = int(ceil(largo / 0.3))
	for i in range(pasos + 1):
		var q: Vector2 = a.lerp(b, float(i) / float(maxi(pasos, 1)))
		for off in [Vector2.ZERO, Vector2(0.5, 0.0), Vector2(-0.5, 0.0), Vector2(0.0, 0.5), Vector2(0.0, -0.5)]:
			var pp: Vector2 = q + (off as Vector2)
			var c: Vector2i = Terreno3D.celda_de(Vector3(pp.x, 0.0, pp.y))
			if not Terreno3D.en_mapa(c) or Terreno3D.bloqueada(c) or Terreno3D.es_parcial(c, true) or Terreno3D.es_agua(c):
				return false
	return true


# ---------------------------------------------------------------------------------------------------------------------
#  Mando
# ---------------------------------------------------------------------------------------------------------------------

func _medir_ejes(libre: Vector2) -> void:
	_colocar_xz(libre)
	await avanzar(10)
	var w: Vector2 = await _empuje(KEY_W)
	var d: Vector2 = await _empuje(KEY_D)
	if w.length() > 0.1 and d.length() > 0.1:
		_w = w
		_d = d
	else:
		print("AVISO no se pudieron medir los ejes de W y D (w=%s d=%s); se supone W al norte y D al este." % [w, d])


## Pone a la jugadora en (x, z) a la altura de sus pies ahí (suelo lógico: y_pies + realce).
func _colocar_xz(p: Vector2) -> void:
	var pos := Vector3(p.x, 0.0, p.y)
	var c: Vector2i = Terreno3D.celda_de(pos)
	pos.y = Terreno3D.y_pies(c) + Terreno3D.realce_en(Vector3(p.x, Terreno3D.y_pies(c), p.y))
	var pj: Node3D = jugador.get("pj") as Node3D
	if pj != null:
		pj.position = pos
	jugador.position = pos
	jugador.set("vy", 0.0)
	jugador.set("en_suelo", true)
	jugador.set("_trepando", false)


func _soltar_teclas() -> void:
	for k in [KEY_W, KEY_A, KEY_S, KEY_D, KEY_SHIFT, KEY_SPACE]:
		_tecla(k, false)


## Anda por los pasos, apuntando cada fotograma. `capturas`: [{i: índice de muestra, nombre: prefijo de archivo}] para la segunda pasada.
func _recorrer(r: Dictionary) -> Dictionary:
	var pasos: Array = r["pasos"]
	_preparar_triangulos(r["inicio"] as Vector2, pasos)
	print("  -> %s: colocando [%d ms] fps %d" % [r["id"], Time.get_ticks_msec(), Engine.get_frames_per_second()])
	_colocar_xz(r["inicio"] as Vector2)
	_soltar_teclas()
	await avanzar(25)                       # que se asiente (cámara incluida)
	_colocar_xz(r["inicio"] as Vector2)
	await avanzar(6)
	var muestras: Array = []
	var wi: int = 0
	var t0: float = reloj.t
	var t_prev: float = t0
	var pos_prev: Vector3 = jugador.position
	var frente: Vector2 = Vector2.ZERO
	var t_llegada: float = -1.0
	var t_salto: float = -10.0
	var saltado: Array = []
	for _i in pasos.size():
		saltado.append(false)
	_tecla(KEY_SHIFT, bool(r["correr"]))
	while true:
		await process_frame
		var t: float = reloj.t - t0
		var dt: float = maxf(reloj.t - t_prev, 0.0001)
		t_prev = reloj.t
		var pos: Vector3 = jugador.position
		var mov := Vector2(pos.x - pos_prev.x, pos.z - pos_prev.z)
		if mov.length() > 0.002:
			frente = mov.normalized()
		elif frente == Vector2.ZERO and wi < pasos.size():
			frente = (((pasos[wi] as Dictionary)["p"] as Vector2) - Vector2(pos.x, pos.z)).normalized()
		pos_prev = pos
		var s: Dictionary = _muestra(muestras.size(), t, dt, frente)
		muestras.append(s)
		if muestras.size() % 120 == 1:
			print("     [%d ms] f%d t=%.2f pos=(%.2f,%.2f,%.2f) wi=%d" % [Time.get_ticks_msec(), muestras.size(), t, pos.x, pos.y, pos.z, wi])
		# Mando.
		if wi < pasos.size():
			var paso: Dictionary = pasos[wi]
			var meta: Vector2 = paso["p"]
			var a: Vector2 = meta - Vector2(pos.x, pos.z)
			if a.length() < 0.2:
				wi += 1
				if wi >= pasos.size():
					t_llegada = t
			else:
				var adel: float = a.dot(_w)
				var lado: float = a.dot(_d)
				_tecla(KEY_W, adel > 0.15 * a.length())
				_tecla(KEY_S, adel < -0.15 * a.length())
				_tecla(KEY_D, lado > 0.15 * a.length())
				_tecla(KEY_A, lado < -0.15 * a.length())
				var sd: float = float(paso["salto"])
				if sd > 0.0 and not bool(saltado[wi]) and a.length() < sd:
					saltado[wi] = true
					t_salto = t
					_tecla(KEY_SPACE, true)
		if t - t_salto > 0.15:
			_tecla(KEY_SPACE, false)
		if wi >= pasos.size():
			for k in [KEY_W, KEY_A, KEY_S, KEY_D]:
				_tecla(k, false)
			if t - t_llegada >= float(r["reposo"]):
				break
		if t >= float(r["max_s"]):
			break
	_soltar_teclas()
	await avanzar(3)
	return _metricas(r, muestras, t_llegada)


# ---------------------------------------------------------------------------------------------------------------------
#  Muestra de un fotograma
# ---------------------------------------------------------------------------------------------------------------------

func _muestra(i: int, t: float, dt: float, frente: Vector2) -> Dictionary:
	var pos: Vector3 = jugador.position
	var c: Vector2i = Terreno3D.celda_de(pos)
	var pj: Node = jugador.get("pj") as Node
	var rol: String = ""
	var clip: String = ""
	if pj != null:
		rol = String(pj.get("animacion_actual"))
		clip = String(pj.call("_buscar_clip", rol)) if rol != "" else ""      # el clip que el árbol de animación reproduce para ese rol
	var s: Dictionary = {
		"i": i, "t": t, "dt": dt, "x": pos.x, "z": pos.z, "cx": c.x, "cy": c.y, "nivel": Terreno3D.altura_en(c), "y": pos.y,
		"suelo_logico": Terreno3D.y_pies(c) + Terreno3D.realce_en(pos),
		"en_suelo": bool(jugador.get("en_suelo")), "trepando": bool(jugador.get("_trepando")), "vy": float(jugador.get("vy")),
		"rol": rol, "clip": clip,
	}
	s["dibujado"] = _suelo_dibujado(pos.x, pos.z, pos.y + 2.5)
	# Sondas a RADIO del centro: delante, detrás, izquierda, derecha (según hacia dónde mira/avanza).
	var f: Vector2 = frente if frente != Vector2.ZERO else Vector2.UP
	var izq: Vector2 = Vector2(f.y, -f.x)
	var nombres: Array = ["delante", "detras", "izq", "der"]
	var dirs: Array = [f, -f, izq, -izq]
	var peor: float = -999.0
	var peor_n: String = ""
	for k in 4:
		var q: Vector2 = Vector2(pos.x, pos.z) + (dirs[k] as Vector2) * RADIO
		var h: float = _suelo_dibujado(q.x, q.y, pos.y + 3.0)
		var alto: float = h - pos.y if not is_nan(h) else -999.0
		if alto > peor:
			peor = alto
			peor_n = String(nombres[k])
	s["fx"] = f.x
	s["fz"] = f.y
	s["metido"] = peor
	s["sonda"] = peor_n
	return s


## Altura del suelo dibujado en (x, z): el primer triángulo que toca un rayo vertical bajando desde y_orig. NAN si no hay ninguno.
func _suelo_dibujado(x: float, z: float, y_orig: float) -> float:
	var lista: Variant = _cubo.get(Vector2i(floori(x / CUBO), floori(z / CUBO)))
	if lista == null:
		return NAN
	var o := Vector3(x, y_orig, z)
	var mejor: float = -INF
	for tid in (lista as PackedInt32Array):
		var k: int = int(tid) * 3
		var hit: Variant = Geometry3D.ray_intersects_triangle(o, Vector3.DOWN, _tri[k], _tri[k + 1], _tri[k + 2])
		if hit != null:
			mejor = maxf(mejor, (hit as Vector3).y)
	return mejor if mejor > -INF else NAN


# ---------------------------------------------------------------------------------------------------------------------
#  Triángulos de lo dibujado
# ---------------------------------------------------------------------------------------------------------------------

func _preparar_triangulos(inicio: Vector2, pasos: Array) -> void:
	_tri = PackedVector3Array()
	_cubo.clear()
	var lo: Vector2 = inicio
	var hi: Vector2 = inicio
	for p in pasos:
		var q: Vector2 = (p as Dictionary)["p"]
		lo = Vector2(minf(lo.x, q.x), minf(lo.y, q.y))
		hi = Vector2(maxf(hi.x, q.x), maxf(hi.y, q.y))
	var region := Rect2(lo - Vector2(6.0, 6.0), (hi - lo) + Vector2(12.0, 12.0))
	var usadas: int = 0
	var excl: Dictionary = {}
	var nombres: Dictionary = {}
	for n in maqueta.find_children("*", "MeshInstance3D", true, false):
		var mi: MeshInstance3D = n as MeshInstance3D
		if mi.mesh == null or not mi.is_visible_in_tree():
			continue
		if mi.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY:
			continue
		var motivo: String = _motivo_exclusion(mi)
		if motivo != "":
			excl[motivo] = int(excl.get(motivo, 0)) + 1
			continue
		var caja: AABB = mi.global_transform * mi.get_aabb()
		if caja.size.x > 150.0 or caja.size.z > 150.0 or caja.size.y > 60.0:
			excl["enorme"] = int(excl.get("enorme", 0)) + 1
			continue
		if not region.intersects(Rect2(Vector2(caja.position.x, caja.position.z), Vector2(caja.size.x, caja.size.z))):
			continue
		var antes: int = _tri.size()
		_anadir_malla(mi.mesh, mi.global_transform)
		if _tri.size() > antes:
			usadas += 1
			var nom: String = String(mi.name).rstrip("0123456789@_")
			nombres[nom] = int(nombres.get(nom, 0)) + (_tri.size() - antes) / 3
	# Suelo hecho con MultiMesh: sin ventana el MultiMesh no guarda sus transformaciones, así que `volcado` (con ventana) las deja en un JSON.
	var cache: Array = _leer_cache_mm()
	for e in cache:
		var ed: Dictionary = e
		var caras_c: PackedVector3Array = PackedVector3Array()
		var fl: Array = ed["caras"]
		for q in range(0, fl.size() - 2, 3):
			caras_c.append(Vector3(float(fl[q]), float(fl[q + 1]), float(fl[q + 2])))
		var antes3: int = _tri.size()
		for xa in (ed["xf"] as Array):
			var xl: Array = xa
			var xf3 := Transform3D(Basis(Vector3(float(xl[0]), float(xl[1]), float(xl[2])), Vector3(float(xl[3]), float(xl[4]), float(xl[5])), Vector3(float(xl[6]), float(xl[7]), float(xl[8]))),
				Vector3(float(xl[9]), float(xl[10]), float(xl[11])))
			if not region.grow(3.0).has_point(Vector2(xf3.origin.x, xf3.origin.z)):
				continue
			_anadir_caras(caras_c, xf3)
		if _tri.size() > antes3:
			usadas += 1
			nombres["MMcache:" + String(ed["nombre"])] = (_tri.size() - antes3) / 3
	# (sin caché: los MultiMesh vivos) (el lab de escaleras dibuja el nivel 0 así: una caja de casilla por instancia).
	for n2 in (maqueta.find_children("*", "MultiMeshInstance3D", true, false) if cache.is_empty() else []):
		var mmi: MultiMeshInstance3D = n2 as MultiMeshInstance3D
		if mmi.multimesh == null or mmi.multimesh.mesh == null or not mmi.is_visible_in_tree():
			continue
		var motivo2: String = _motivo_exclusion(mmi)
		if motivo2 != "":
			excl[motivo2] = int(excl.get(motivo2, 0)) + 1
			continue
		var mm: MultiMesh = mmi.multimesh
		var caras: PackedVector3Array = mm.mesh.get_faces()
		var tam: AABB = mm.mesh.get_aabb()
		var antes2: int = _tri.size()
		for ii in mm.instance_count:
			var xf2: Transform3D = mmi.global_transform * mm.get_instance_transform(ii)
			var o: Vector3 = xf2.origin
			if not region.grow(maxf(tam.size.x, tam.size.z) * 1.5).has_point(Vector2(o.x, o.z)):
				continue
			_anadir_caras(caras, xf2)
		if _tri.size() > antes2:
			usadas += 1
			nombres["MM:" + String(mmi.name)] = (_tri.size() - antes2) / 3
	for g in maqueta.find_children("*", "GridMap", true, false):
		var gm: GridMap = g as GridMap
		if gm.mesh_library == null or not gm.is_visible_in_tree():
			continue
		for cel in gm.get_used_cells():
			var loc: Vector3 = gm.map_to_local(cel)
			var mundo_p: Vector3 = gm.to_global(loc)
			if not region.grow(Terreno3D.casilla).has_point(Vector2(mundo_p.x, mundo_p.z)):
				continue
			var item: int = gm.get_cell_item(cel)
			var m: Mesh = gm.mesh_library.get_item_mesh(item)
			if m == null:
				continue
			var xf: Transform3D = gm.global_transform * Transform3D(gm.get_cell_item_basis(cel), loc) * gm.mesh_library.get_item_mesh_transform(item)
			_anadir_malla(m, xf)
		nombres["GridMap:" + String(gm.name)] = _tri.size() / 3
	_info_malla = "triángulos %d en %d mallas (excluidas: %s)" % [_tri.size() / 3, usadas, str(excl)]
	print("  [%s] región %s · %s" % [_escena, str(region), _info_malla])
	print("  mallas incluidas (nombre: triángulos): ", str(nombres))


func _leer_cache_mm() -> Array:
	var f: FileAccess = FileAccess.open(DIR + "/mm_%s.json" % _escena, FileAccess.READ)
	if f == null:
		return []
	var r: Variant = JSON.parse_string(f.get_as_text())
	f.close()
	return r as Array if r is Array else []


## Con ventana: guarda las instancias (transformación global) de los MultiMesh que cuentan como suelo/obra (no hierba, decorado, sombras…).
func _volcar_mm() -> void:
	var salida: Array = []
	for n in maqueta.find_children("*", "MultiMeshInstance3D", true, false):
		var mmi: MultiMeshInstance3D = n as MultiMeshInstance3D
		if mmi.multimesh == null or mmi.multimesh.mesh == null or not mmi.is_visible_in_tree() or _motivo_exclusion(mmi) != "":
			continue
		var mm: MultiMesh = mmi.multimesh
		var caras: PackedVector3Array = mm.mesh.get_faces()
		if caras.size() / 3 > 12 and not String(mmi.name).to_lower().contains("lecho"):
			print("  (MultiMesh %s omitido: %d triángulos por instancia, adorno, no suelo)" % [mmi.name, caras.size() / 3])
			continue
		var fl: Array = []
		for v in caras:
			fl.append_array([snappedf(v.x, 0.00001), snappedf(v.y, 0.00001), snappedf(v.z, 0.00001)])
		var xfs: Array = []
		for i in mm.instance_count:
			var t: Transform3D = mmi.global_transform * mm.get_instance_transform(i)
			xfs.append([t.basis.x.x, t.basis.x.y, t.basis.x.z, t.basis.y.x, t.basis.y.y, t.basis.y.z, t.basis.z.x, t.basis.z.y, t.basis.z.z, t.origin.x, t.origin.y, t.origin.z])
		salida.append({"nombre": String(mmi.name), "caras": fl, "xf": xfs})
		print("  volcado MultiMesh %s: %d instancias, %d triángulos por instancia, 1ª origen %s" % [mmi.name, mm.instance_count, caras.size() / 3, str((xfs[0] as Array).slice(9)) if not xfs.is_empty() else "-"])
	var f: FileAccess = FileAccess.open(DIR + "/mm_%s.json" % _escena, FileAccess.WRITE)
	f.store_string(JSON.stringify(salida))
	f.close()
	print("Terminado (volcado de MultiMesh).")


func _motivo_exclusion(mi: Node3D) -> String:
	var pj: Node = jugador.get("pj") as Node if jugador != null else null
	if jugador != null and (jugador.is_ancestor_of(mi) or (pj != null and pj.is_ancestor_of(mi))):
		return "jugadora"
	var ruta: String = String(maqueta.get_path_to(mi)).to_lower()
	for pal in EXCLUIR:
		if ruta.contains(String(pal)):
			return "nombre:" + String(pal)
	var n: Node = mi
	while n != null and n != maqueta:
		if n is CharacterBody3D or n.is_in_group("enemigo") or n.is_in_group("enemigos") or n is Jugador3D:
			return "personaje"
		n = n.get_parent()
	return ""


func _anadir_malla(m: Mesh, xf: Transform3D) -> void:
	_anadir_caras(m.get_faces(), xf)


func _anadir_caras(f: PackedVector3Array, xf: Transform3D) -> void:
	var base: int = _tri.size() / 3
	for i in range(0, f.size() - 2, 3):
		var a: Vector3 = xf * f[i]
		var b: Vector3 = xf * f[i + 1]
		var c: Vector3 = xf * f[i + 2]
		_tri.append(a)
		_tri.append(b)
		_tri.append(c)
		var tid: int = base + i / 3
		var x0: int = floori(minf(a.x, minf(b.x, c.x)) / CUBO)
		var x1: int = floori(maxf(a.x, maxf(b.x, c.x)) / CUBO)
		var z0: int = floori(minf(a.z, minf(b.z, c.z)) / CUBO)
		var z1: int = floori(maxf(a.z, maxf(b.z, c.z)) / CUBO)
		if (x1 - x0 + 1) * (z1 - z0 + 1) > 6000:
			continue
		for cx in range(x0, x1 + 1):
			for cz in range(z0, z1 + 1):
				var k := Vector2i(cx, cz)
				var lista: PackedInt32Array = _cubo.get(k, PackedInt32Array())
				lista.append(tid)
				_cubo[k] = lista


# ---------------------------------------------------------------------------------------------------------------------
#  Métricas
# ---------------------------------------------------------------------------------------------------------------------

func _metricas(r: Dictionary, m: Array, t_llegada: float) -> Dictionary:
	var res: Dictionary = {"id": r["id"], "titulo": r["titulo"], "muestras": m, "n": m.size()}
	var flot: float = -INF
	var hund: float = INF
	var i_flot: int = -1
	var i_hund: int = -1
	var dif_max: float = -INF
	var dif_min: float = INF
	var dy_suelo: float = 0.0
	var i_dy: int = -1
	var dy_todo: float = 0.0
	var i_dy_todo: int = -1
	var vs: float = 0.0
	var i_vs: int = -1
	var t_trep: float = 0.0
	var clips_trep: Dictionary = {}
	var clips_aire: Dictionary = {}
	var t_aire: float = 0.0
	var n_aire: int = 0
	var n_metido: int = 0
	var metido_max: float = 0.0
	var i_metido: int = -1
	var sin_dibujo: int = 0
	var flot_f: float = -INF
	var i_flot_f: int = -1
	var i_hund_f: int = -1
	var hund_f: float = INF
	var y_min: float = INF
	var y_max: float = -INF
	for k in m.size():
		var s: Dictionary = m[k]
		y_min = minf(y_min, float(s["y"]))
		y_max = maxf(y_max, float(s["y"]))
		var en_suelo: bool = bool(s["en_suelo"])
		var dib: float = float(s["dibujado"])
		if en_suelo:
			if is_nan(dib):
				sin_dibujo += 1
			else:
				var d: float = float(s["y"]) - dib
				if d > flot:
					flot = d
					i_flot = k
				if d < hund:
					hund = d
					i_hund = k
				var fuera: bool = true
				for rc in _excluir:
					if (rc as Rect2i).has_point(Vector2i(int(s["cx"]), int(s["cy"]))):
						fuera = false
				if fuera:
					if d > flot_f:
						flot_f = d
						i_flot_f = k
					if d < hund_f:
						hund_f = d
						i_hund_f = k
				var dl: float = float(s["suelo_logico"]) - dib
				dif_max = maxf(dif_max, dl)
				dif_min = minf(dif_min, dl)
		if bool(s["trepando"]):
			t_trep += float(s["dt"])
			var kc: String = "%s|%s" % [s["rol"], s["clip"]]
			clips_trep[kc] = int(clips_trep.get(kc, 0)) + 1
		if not en_suelo:
			n_aire += 1
			t_aire += float(s["dt"])
			var kc2: String = "%s|%s" % [s["rol"], s["clip"]]
			clips_aire[kc2] = int(clips_aire.get(kc2, 0)) + 1
		if float(s["metido"]) > UMBRAL_METIDO:
			n_metido += 1
			if float(s["metido"]) > metido_max:
				metido_max = float(s["metido"])
				i_metido = k
		if k > 0:
			var p: Dictionary = m[k - 1]
			var dy: float = absf(float(s["y"]) - float(p["y"]))
			if dy > dy_todo:
				dy_todo = dy
				i_dy_todo = k
			if en_suelo and bool(p["en_suelo"]):
				if dy > dy_suelo:
					dy_suelo = dy
					i_dy = k
				var v: float = dy / maxf(float(s["dt"]), 0.0001)
				if v > vs:
					vs = v
					i_vs = k
	var ult: Dictionary = m[m.size() - 1] if not m.is_empty() else {}
	res["flot"] = flot if flot > -INF else NAN
	res["i_flot"] = i_flot
	res["hund"] = hund if hund < INF else NAN
	res["i_hund"] = i_hund
	res["dif_max"] = dif_max if dif_max > -INF else NAN
	res["dif_min"] = dif_min if dif_min < INF else NAN
	res["flot_f"] = flot_f if flot_f > -INF else NAN
	res["hund_f"] = hund_f if hund_f < INF else NAN
	res["i_flot_f"] = i_flot_f
	res["i_hund_f"] = i_hund_f
	res["dy_suelo"] = dy_suelo
	res["i_dy"] = i_dy
	res["dy_todo"] = dy_todo
	res["i_dy_todo"] = i_dy_todo
	res["vs"] = vs
	res["i_vs"] = i_vs
	res["t_trep"] = t_trep
	res["clips_trep"] = clips_trep
	res["clips_aire"] = clips_aire
	res["t_aire"] = t_aire
	res["n_aire"] = n_aire
	res["n_metido"] = n_metido
	res["metido_max"] = metido_max
	res["i_metido"] = i_metido
	res["sin_dibujo"] = sin_dibujo
	res["y_min"] = y_min
	res["y_max"] = y_max
	res["llego"] = t_llegada >= 0.0
	res["t_llegada"] = t_llegada
	res["pos_final"] = Vector3(float(ult.get("x", 0.0)), float(ult.get("y", 0.0)), float(ult.get("z", 0.0)))
	res["celda_final"] = Vector2i(int(ult.get("cx", 0)), int(ult.get("cy", 0)))
	res["nivel_final"] = int(ult.get("nivel", 0))
	return res


func _en(res: Dictionary, k: String) -> String:
	var i: int = int(res[k])
	if i < 0:
		return "-"
	var s: Dictionary = (res["muestras"] as Array)[i]
	return "t=%.2f (%d,%d)" % [float(s["t"]), int(s["cx"]), int(s["cy"])]


func _fmt(v: float) -> String:
	return "n/d" if is_nan(v) else "%+.3f" % v


func _clips(d: Dictionary) -> String:
	if d.is_empty():
		return "-"
	var partes: PackedStringArray = []
	for k in d:
		partes.append("%s×%d" % [k, int(d[k])])
	return ", ".join(partes)


func _linea_resumen(res: Dictionary) -> String:
	return "llegó=%s (%.2f s) · pies−dibujado: máx %s %s, mín %s %s · Δy máx/fotograma en suelo %.3f %s · vy máx en suelo %.2f u/s · trepando %.2f s [%s] · aire %d f [%s] · metido %d f, máx %.3f %s · pos final %s celda %s" % [
		str(res["llego"]), float(res["t_llegada"]), _fmt(float(res["flot"])), _en(res, "i_flot"), _fmt(float(res["hund"])), _en(res, "i_hund"),
		float(res["dy_suelo"]), _en(res, "i_dy"), float(res["vs"]), float(res["t_trep"]), _clips(res["clips_trep"] as Dictionary), int(res["n_aire"]),
		_clips(res["clips_aire"] as Dictionary), int(res["n_metido"]), float(res["metido_max"]), _en(res, "i_metido"), str(res["pos_final"]), str(res["celda_final"])]


# ---------------------------------------------------------------------------------------------------------------------
#  Fotos
# ---------------------------------------------------------------------------------------------------------------------

## Elige los peores momentos de la escena (uno por tipo, los de más bulto primero) para repetirlos con foto.
func _elegir_objetivos() -> Array:
	var cand: Array = []
	for res in _resultados:
		var rr: Dictionary = res
		# Se eligen los valores «fuera del bloque» (sin escalera dibujada): dentro de él «flotando» es solo que la malla no existe.
		if not is_nan(float(rr["flot_f"])) and float(rr["flot_f"]) > 0.08:
			cand.append({"tipo": "flotando", "sev": float(rr["flot_f"]), "rid": rr["id"], "i": rr["i_flot_f"]})
		if not is_nan(float(rr["hund_f"])) and float(rr["hund_f"]) < -0.08:
			cand.append({"tipo": "hundido", "sev": -float(rr["hund_f"]), "rid": rr["id"], "i": rr["i_hund_f"]})
		if float(rr["metido_max"]) > UMBRAL_METIDO:
			cand.append({"tipo": "metido", "sev": float(rr["metido_max"]), "rid": rr["id"], "i": rr["i_metido"]})
		if float(rr["dy_suelo"]) > 0.12:
			cand.append({"tipo": "salto_y", "sev": float(rr["dy_suelo"]), "rid": rr["id"], "i": rr["i_dy"]})
	cand.sort_custom(func(a, b): return float(a["sev"]) > float(b["sev"]))
	var elegidos: Array = []
	var tipos: Dictionary = {}
	for c in cand:                         # primero uno de cada tipo
		var cd: Dictionary = c
		if tipos.has(cd["tipo"]) or elegidos.size() >= OBJ_POR_ESCENA:
			continue
		tipos[cd["tipo"]] = true
		elegidos.append(cd)
	var tope: int = OBJ_POR_ESCENA + (1 if _escena == "alturas" else 0)
	var rids: Dictionary = {}
	for e in elegidos:
		rids[(e as Dictionary)["rid"]] = true
	for c in cand:                         # luego, de recorridos distintos
		var cd2: Dictionary = c
		if elegidos.size() >= tope:
			break
		if not rids.has(cd2["rid"]):
			rids[cd2["rid"]] = true
			elegidos.append(cd2)
	for o in elegidos:
		var od: Dictionary = o
		od["nombre"] = "%s/%s_%s_i%d" % [DIR, _escena, od["tipo"], int(od["i"])]
		var rr: Dictionary = {}
		for res in _resultados:
			if (res as Dictionary)["id"] == od["rid"]:
				rr = res
		var sm: Dictionary = (rr["muestras"] as Array)[int(od["i"])]
		od["x"] = sm["x"]
		od["y"] = sm["y"]
		od["z"] = sm["z"]
		od["rol"] = sm["rol"]
		od["en_suelo"] = sm["en_suelo"]
		od["frente"] = [sm["fx"], sm["fz"]]
	return elegidos


## Modo fotos (con ventana; en esta máquina la escena va a ~2 fotogramas/s, así que no se repite el recorrido: se coloca a la jugadora, quieta,
## donde estaba en el fotograma medido —posición, altura y clip— y se fotografía).
func _modo_fotos() -> void:
	var fa: FileAccess = FileAccess.open(DIR + "/objetivos_%s.json" % _escena, FileAccess.READ)
	if fa == null:
		print("No hay objetivos_%s.json (primero la medición)." % _escena)
		return
	var objetivos: Array = JSON.parse_string(fa.get_as_text())
	fa.close()
	for o in objetivos:
		var od: Dictionary = o
		await _capturar(od)
	print("Terminado (fotos).")


func _capturar(od: Dictionary) -> void:
	var pos := Vector3(float(od["x"]), float(od["y"]), float(od["z"]))
	var pj: Node3D = jugador.get("pj") as Node3D
	jugador.position = pos
	if pj != null:
		pj.position = pos
	jugador.set("vy", 0.0)
	jugador.set("en_suelo", true)
	if pj != null and String(od["rol"]) != "":
		pj.call("jugar", String(od["rol"]))
	await avanzar(2)
	jugador.set_process(false)                # quieta: no corrige la altura ni se mueve
	if pj != null:
		pj.position = pos
	jugador.position = pos
	await avanzar_s(8.0)                      # la cámara del juego la alcanza
	var cam_j: Camera3D = root.get_viewport().get_camera_3d()
	await RenderingServer.frame_post_draw
	var img: Image = root.get_viewport().get_texture().get_image()
	var prefijo: String = String(od["nombre"])
	img.save_png(ProjectSettings.globalize_path(prefijo + "_juego.png"))
	var fr: Array = od["frente"]
	var f := Vector2(float(fr[0]), float(fr[1]))
	var lado := Vector3(f.y, 0.0, -f.x)
	var cam := Camera3D.new()
	cam.fov = 45.0
	cam.near = 0.05
	cam.far = 60.0
	maqueta.add_child(cam)
	cam.global_position = pos + lado * 2.5 + Vector3(0.0, 0.5, 0.0)
	cam.look_at(pos + Vector3(0.0, 0.5, 0.0), Vector3.UP)
	cam.current = true
	await avanzar(3)
	await RenderingServer.frame_post_draw
	var img2: Image = root.get_viewport().get_texture().get_image()
	img2.save_png(ProjectSettings.globalize_path(prefijo + "_perfil.png"))
	cam.queue_free()
	if cam_j != null and is_instance_valid(cam_j):
		cam_j.current = true
	jugador.set_process(true)
	print("   foto %s (%s, pos %.2f %.2f %.2f)" % [prefijo.get_file(), od["tipo"], pos.x, pos.y, pos.z])


# ---------------------------------------------------------------------------------------------------------------------
#  Salida
# ---------------------------------------------------------------------------------------------------------------------

func _escribir_csv(res: Dictionary) -> void:
	var fa: FileAccess = FileAccess.open(DIR + "/csv/%s_%s.csv" % [_escena, res["id"]], FileAccess.WRITE)
	if fa == null:
		return
	fa.store_line("i,t,dt,x,z,celda_x,celda_y,nivel,y,suelo_logico,dibujado,pies_menos_dibujado,en_suelo,trepando,vy,rol,clip,metido_max,sonda")
	for s in (res["muestras"] as Array):
		var d: Dictionary = s
		var dib: float = float(d["dibujado"])
		fa.store_line("%d,%.4f,%.4f,%.3f,%.3f,%d,%d,%d,%.4f,%.4f,%s,%s,%d,%d,%.3f,%s,%s,%s,%s" % [
			int(d["i"]), float(d["t"]), float(d["dt"]), float(d["x"]), float(d["z"]), int(d["cx"]), int(d["cy"]), int(d["nivel"]), float(d["y"]),
			float(d["suelo_logico"]), "" if is_nan(dib) else "%.4f" % dib, "" if is_nan(dib) else "%.4f" % (float(d["y"]) - dib),
			1 if bool(d["en_suelo"]) else 0, 1 if bool(d["trepando"]) else 0, float(d["vy"]), d["rol"], d["clip"],
			"" if float(d["metido"]) < -900.0 else "%.4f" % float(d["metido"]), d["sonda"]])
	fa.close()


func _escribir_resumen(objetivos: Array) -> void:
	var fa: FileAccess = FileAccess.open(DIR + "/resumen_%s.md" % _escena, FileAccess.WRITE)
	if fa == null:
		return
	fa.store_line("## Escena: %s" % _escena)
	fa.store_line("")
	fa.store_line("Ejes medidos: W=%s D=%s. Índice de triángulos del último recorrido: %s." % [str(_w), str(_d), _info_malla])
	fa.store_line("")
	fa.store_line("| recorrido | llegó (s) | pies−dibujado máx (flota) | pies−dibujado mín (hundido) | Δy máx/fot. en suelo | vy máx en suelo (u/s) | trepando (s) / clips | aire (fot.) / clips | metido (fot. / máx u) | pos final (celda, nivel) |")
	fa.store_line("|---|---|---|---|---|---|---|---|---|---|")
	for res in _resultados:
		var r: Dictionary = res
		fa.store_line("| %s | %s (%.2f) | %s %s | %s %s | %.3f %s | %.2f | %.2f s / %s | %d / %s | %d / %.3f %s | (%.2f, %.2f, %.2f) %s n%d |" % [
			r["id"], "sí" if bool(r["llego"]) else "NO", float(r["t_llegada"]), _fmt(float(r["flot"])), _en(r, "i_flot"), _fmt(float(r["hund"])), _en(r, "i_hund"),
			float(r["dy_suelo"]), _en(r, "i_dy"), float(r["vs"]), float(r["t_trep"]), _clips(r["clips_trep"] as Dictionary), int(r["n_aire"]),
			_clips(r["clips_aire"] as Dictionary), int(r["n_metido"]), float(r["metido_max"]), _en(r, "i_metido"),
			(r["pos_final"] as Vector3).x, (r["pos_final"] as Vector3).y, (r["pos_final"] as Vector3).z, str(r["celda_final"]), int(r["nivel_final"])])
	fa.store_line("")
	fa.store_line("Otros datos por recorrido: suelo lógico − dibujado (en suelo), máx / mín; mayor Δy por fotograma contando aire; y mín/máx; fotogramas sin triángulo bajo los pies.")
	fa.store_line("")
	fa.store_line("| recorrido | lógico−dibujado máx | lógico−dibujado mín | Δy máx/fot. (con aire) | y mín … máx | fotogramas sin dibujo | fotogramas | pies−dibujado fuera del bloque |")
	fa.store_line("|---|---|---|---|---|---|---|---|")
	for res in _resultados:
		var r2: Dictionary = res
		fa.store_line("| %s | %s | %s | %.3f %s | %.3f … %.3f | %d | %d | fuera del bloque (sin escalera dibujada): máx %s, mín %s |" % [r2["id"], _fmt(float(r2["dif_max"])), _fmt(float(r2["dif_min"])), float(r2["dy_todo"]), _en(r2, "i_dy_todo"),
			float(r2["y_min"]), float(r2["y_max"]), int(r2["sin_dibujo"]), int(r2["n"]), _fmt(float(r2["flot_f"])), _fmt(float(r2["hund_f"]))])
	fa.store_line("")
	fa.store_line("Capturas de los peores momentos (juego = cámara del juego; perfil = cámara propia a 2,5 u de lado):")
	for o in objetivos:
		var od: Dictionary = o
		fa.store_line("- %s en %s (fotograma %d, valor %.3f): `%s_juego.png`, `%s_perfil.png`" % [od["tipo"], od["rid"], int(od["i"]), float(od["sev"]),
			String(od["nombre"]).get_file(), String(od["nombre"]).get_file()])
	fa.store_line("")
	for res in _resultados:
		fa.store_line("- **%s**: %s" % [(res as Dictionary)["id"], (res as Dictionary)["titulo"]])
	fa.close()
