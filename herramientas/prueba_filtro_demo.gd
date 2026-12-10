extends "res://herramientas/prueba_ejecucion_combinaciones.gd"
## Primer filtro del UNIVERSO_DEMO del libro verde. No cambia reglas del juego.
## --headless --fixed-fps 30 --script res://herramientas/prueba_filtro_demo.gd
## -- --corto limita a dos huecos para verificar el propio banco.
## Construcción exhaustiva y lanzamiento por la fachada, en un mundo aislado
## nuevo por receta. El ciclo retardado y las interacciones reales se prueban aparte.

const CARPETA_FILTRO: String = "res://output/filtro_combinaciones_demo_2026-12-01"
const RUNAS_FILTRO: Dictionary = {"fuego": "fire", "agua": "water", "tierra": "earth"}
var filas_filtro: Array = []
var incidencias_filtro: Array = []
var comprobaciones_filtro: int = 0
var kits_filtro: Dictionary = {}
var glifos_filtro: Array = []
var resumen_filtro: Dictionary = {}


func verificar_filtro(condicion: bool, criterio: String, id: String) -> void:
	comprobaciones_filtro += 1
	if not condicion:
		_fallos += 1
		incidencias_filtro.append({"id": id, "criterio": criterio})
		if _fallos <= 40:
			print("FALLO %s: %s" % [id, criterio])


func iguales_filtro(a: Variant, b: Variant) -> bool:
	if (a is float or a is int) and (b is float or b is int):
		return absf(float(a) - float(b)) < 0.00001
	if a is Dictionary and b is Dictionary:
		if a.size() != b.size():
			return false
		for k in a:
			if not b.has(k) or not iguales_filtro(a[k], b[k]):
				return false
		return true
	if a is Array and b is Array:
		if a.size() != b.size():
			return false
		for i in range(a.size()):
			if not iguales_filtro(a[i], b[i]):
				return false
		return true
	return a == b


func finito_filtro(a: Variant) -> bool:
	if a is float:
		return not is_nan(a) and not is_inf(a)
	if a is Dictionary:
		for v in a.values():
			if not finito_filtro(v):
				return false
	if a is Array:
		for v in a:
			if not finito_filtro(v):
				return false
	return true


func _initialize() -> void:
	await process_frame
	Flags.nuevo()
	Estado.nuevo()
	for kit in Repertoire.KITS_DE_DEMO:
		Lanzador3D.aplicar_progresion(kit)
		kits_filtro[kit] = {"sellos": Array(Repertoire.active_elements()), "glifos": Array(Repertoire.active_sigils()), "huecos": Grimorio.huecos_abiertos(), "capacidad": [Repertoire.max_elementos, Repertoire.max_glifos]}
		verificar_filtro(not Repertoire.sigil_active("barrera") and not Repertoire.sigil_active("altura"), "el kit excluye barrera y altura", kit)
	# 10/12/2026: ᛁ se partió en dos glifos del repertorio, `haz` (= linea_x) y `muro` (= linea_z): en las páginas van con el nombre de su orientación.
	for id in LibroRojo.UNIVERSO_DEMO_GLIFOS:
		if id == "haz":
			glifos_filtro.append("linea_x")
		elif id == "muro":
			glifos_filtro.append("linea_z")
		else:
			glifos_filtro.append(id)
	verificar_filtro(glifos_filtro.size() == 7, "seis familias y siete variantes", "universo")
	var tope: int = 2 if OS.get_cmdline_user_args().has("--corto") else Hechizo.MAX_GLIFOS
	var combos: Array = []
	_generar(glifos_filtro, tope, 0, [], combos)
	var esperadas: int = 1
	for k in range(1, tope + 1):
		esperadas = int(roundf(float(esperadas) * float(glifos_filtro.size() + k) / float(k)))
	verificar_filtro(combos.size() == esperadas, "recuento exhaustivo de multiconjuntos", "universo")
	var t0: int = Time.get_ticks_msec()
	var numero: int = 0
	for combo in combos:
		for elemento in LibroRojo.UNIVERSO_DEMO_SELLOS:
			numero += 1
			var id: String = "FD-%04d" % numero
			var rune: RuneData = load("res://nucleo/%s_rune.tres" % RUNAS_FILTRO[elemento])
			var fila: Dictionary = construir_filtro(id, elemento, rune, combo)
			await ejecutar_filtro(fila, rune, combo)
			filas_filtro.append(fila)
		if numero % 300 == 0:
			print("PROGRESO: %d recetas, %d fallos" % [numero, _fallos])
	verificar_filtro(numero == esperadas * 3, "cada combinación se revisa con los tres elementos", "universo")
	for nodo in [_l, _jug, _m]:
		if is_instance_valid(nodo):
			nodo.queue_free()
	await process_frame
	resumen_filtro = {"recetas": numero, "combinaciones_por_elemento": combos.size(), "tope_glifos": tope, "comprobaciones": comprobaciones_filtro, "fallos": _fallos, "segundos": (Time.get_ticks_msec() - t0) * 0.001, "kits": kits_filtro, "glifos": glifos_filtro}
	DirAccess.make_dir_recursive_absolute(CARPETA_FILTRO)
	var f := FileAccess.open(CARPETA_FILTRO + ("/matriz_corta.json" if tope == 2 else "/matriz.json"), FileAccess.WRITE)
	if f == null:
		verificar_filtro(false, "se escribe el informe JSON", "salida")
	else:
		f.store_string(JSON.stringify({"resumen": resumen_filtro, "incidencias": incidencias_filtro, "recetas": filas_filtro}, "\t"))
		f.close()
	print("RESUMEN: " + JSON.stringify(resumen_filtro))
	print("FALLOS: %d" % _fallos)
	quit(1 if _fallos > 0 else 0)


func construir_filtro(id: String, elemento: String, rune: RuneData, combo: Array) -> Dictionary:
	var c: Dictionary = _contadores(combo)
	var h: Hechizo = Hechizo.construir(rune, c, 1.0, false, combo)
	verificar_filtro(h != null, "construye", id)
	if h == null:
		return {"id": id, "elemento": elemento, "glifos": combo, "nulo": true}
	for calidad in [0.6, 1.0]:
		var q: Hechizo = Hechizo.construir(rune, c, calidad, false, combo)
		var d: Dictionary = q.a_diccionario()
		verificar_filtro(finito_filtro(d), "números finitos a calidad %.1f" % calidad, id)
		verificar_filtro(q.coste_tinta >= 0.0 and q.coste_tinta <= Tinta.MAXIMA, "tinta dentro de límites a calidad %.1f" % calidad, id)
		verificar_filtro(q.recarga >= 0.0 and (combo.is_empty() or q.recarga > 0.0), "recarga válida", id)
		verificar_filtro(q.persiste + q.permanencia <= Hechizo.LIM_VIDA_S + 0.00001 and q.copias == 1, "vida acotada y sin copias espontáneas", id)
		d.erase("origen")
		var copiada: Dictionary = q.copiar().a_diccionario()
		copiada.erase("origen")
		verificar_filtro(iguales_filtro(d, copiada), "copiar conserva el hechizo", id)
		var derivada: Dictionary = q.copiar().con({}).a_diccionario()
		derivada.erase("origen")
		verificar_filtro(iguales_filtro(d, derivada), "rederivar no altera el hechizo", id)
	var receta := Lanzador3D.Receta3D.new()
	for g in combo:
		receta.apply(g)
	var del_libro: Hechizo = receta.hechizo(rune)
	verificar_filtro(is_equal_approx(del_libro.coste_tinta, h.coste_tinta) and is_equal_approx(del_libro.recarga, h.recarga) and del_libro.forma == h.forma, "libro y construcción coinciden", id)
	var inversa: Array = combo.duplicate()
	inversa.reverse()
	var hi: Hechizo = Hechizo.construir(rune, c, 1.0, false, inversa)
	verificar_filtro(iguales_filtro(h.a_diccionario(), hi.a_diccionario()), "invertir orden conserva resultado en glifos de demo", id)
	var dudas: Array = []
	if h.suelo and combo.size() > 1:
		dudas.append("suelo_prioriza_otros_glifos")
	if h.busca > 0.0 and not h.proyectil:
		dudas.append("buscar_sin_proyectil")
	if h.rebotes > 0 and not h.viaja and not h.haz:
		dudas.append("rebote_sin_viaje")
	if int(c.get("rebote", 0)) > 3 or int(c.get("buscar", 0)) > 3 or int(c.get("raido", 0)) > 3:
		dudas.append("repeticiones_sobre_tope")
	return {"id": id, "elemento": elemento, "glifos": combo.duplicate(), "n_glifos": combo.size(), "figura": h.figura(), "rama": "suelo" if h.suelo else _rama_de(h), "tinta": h.coste_tinta, "recarga": h.recarga, "dano": h.dano, "duracion": h.persiste + h.permanencia, "alcance": h.distancia_max, "alcance_haz": h.alcance_haz, "solidez": h.solidez, "rebotes": h.rebotes, "busca": h.busca, "resuena": h.resuena, "dudas": dudas, "pagina_admite": not combo.is_empty() or elemento == "tierra" or Hechizo.es_toque_de(elemento, combo.size())}      # 7/12/2026 (Pablo, D02): fuego y agua sin glifos = toque básico


func ejecutar_filtro(fila: Dictionary, rune: RuneData, combo: Array) -> void:
	if fila.get("nulo", false):
		return
	_montar()
	# El fixture viejo colocaba la jugadora lejos del origen de lanzamiento.
	_jug.position = Terreno3D.centro_de(ORIGEN_C, 0.0)
	_jug.set_physics_process(false)
	_l.set_process(false)
	var h: Hechizo = Hechizo.construir(rune, _contadores(combo), 1.0, false, combo)
	var origen: Vector3 = _origen_de(h)
	var receta := Lanzador3D.Receta3D.new()
	for g in combo:
		receta.apply(g)
	var datos: Dictionary = {"hechizo": h, "receta": receta, "rune": rune}
	var rechazo: String = _l.rechazo_de_construccion(datos, origen, Vector3.RIGHT)
	fila["rechazo_entorno"] = rechazo
	if not rechazo.is_empty():
		fila["ejecucion"] = "rechazado_por_entorno"
		fila["dudas"].append("rechazo_en_llano")
		await process_frame
		return
	# Aquí el hechizo se construye a pelo (`Hechizo.construir`), sin pasar por el libro: un sello desnudo sale como el volumen pequeño en la mano de siempre. El libro
	# (desde el 7/12/2026, D02) lo convierte en TOQUE BÁSICO en `Lanzador3D.receta_de_ficha`: eso lo mira prueba_toque_basico.gd.
	var previsto: Dictionary = {} if h.suelo else HechizoVivo.prever(h, _l, origen, Vector3.RIGHT)
	var n: int = _l.lanzar_hechizo(h, origen, Vector3.RIGHT)
	fila["manifestaciones"] = n
	verificar_filtro(n > 0, "el lanzamiento admitido produce manifestaciones", fila["id"])
	var vivos: Array = _vivos()
	verificar_filtro(vivos.size() <= 1, "sin HechizoVivo duplicado al nacer", fila["id"])
	for v in vivos:
		v.manual = true
		v.set_physics_process(false)
		v.set_process(false)
	var fines: Array = []
	for v in vivos:
		if h.proyectil:
			var pasos: int = 0
			while v.activo and pasos < MAX_PASOS:
				v.paso(DT)
				pasos += 1
			verificar_filtro(not v.activo, "el proyectil termina en menos de 50 s simulados", fila["id"])
			verificar_filtro(finito_filtro([v.p.x, v.p.y, v.p.z]), "posición final finita", fila["id"])
			fines.append({"motivo": v.motivo_fin, "recorrido": v.recorrido / Terreno3D.casilla, "rebotes": v.rebotes_usados})
			if not previsto["fines"].is_empty():
				verificar_filtro(v.p.distance_to(previsto["fines"][0]) < Terreno3D.casilla * 0.1, "previsión y ejecución coinciden en destino", fila["id"])
			if v.motivo_fin == "suelo" and v.recorrido / Terreno3D.casilla < h.distancia_max * 0.8:
				fila["dudas"].append("caida_antes_del_alcance")
	fila["fines"] = fines
	fila["pulsos_inmediatos"] = _pulsos_de(vivos)
	fila["ejecucion"] = "lanzamiento_y_vuelo"
	# No sustituye una espera real hasta extinción: las tandas diferidas y el
	# suelo se validan en los escenarios específicos, con el árbol avanzando.
	for v in vivos:
		if is_instance_valid(v) and not v.is_queued_for_deletion():
			v.queue_free()
	await process_frame
