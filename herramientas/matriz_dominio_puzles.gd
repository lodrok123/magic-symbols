extends "res://herramientas/comprobar_puzles_agua.gd"
## 22/12/2026 · MATRIZ DE DOMINIO DE HECHIZOS. Pregunta que contesta: ¿se puede resolver este puzle usando UN SOLO hechizo, repetido las veces que haga falta?
##
## Para cada plantilla del catálogo y cada RECETA (un sello + 0 a 3 glifos, sin orden, con repetición: «fuego+flecha+rebote+rebote») se monta la plantilla en un mapa
## generado (el montaje y los lanzamientos son los del comprobador: `_caso`, `_golpear`, `Lanzador3D`) y se lanza ESA receta, y solo esa, desde casillas a las que se llega
## andando y hacia cada objeto reactivo del puzle, ronda tras ronda, hasta que se cumple el premio de la plantilla (`; resuelto`: cofre que se puede abrir, reja, puente, contador…)
## o se acaban las casillas. Sale la tabla puzle × receta (sí/no, segundos, lanzamientos) y el resumen por forma de hechizo.
##
##   godot --headless --fixed-fps 30 --path . --script res://herramientas/matriz_dominio_puzles.gd -- <plantilla>… [+opción=valor]…
##   (a mano, por el turno:  python …\turno.py matriz 1800 -- --fixed-fps 30 --script res://herramientas/matriz_dominio_puzles.gd -- contrafuego +etapa=b1)
## Plantillas: ids del catálogo, o `todas` (todas las medibles), o `+archivo=ruta.txt` (un id por línea).
##   +catalogo=carpeta               plantillas de esa carpeta (absoluta o res://) en vez del catálogo del juego: medir una que aún no está montada (ver comprobar_puzles_agua.gd).
## Opciones (todas con `+`):
##   +etapa=cueva|b1|b2|b3|ruinas1   qué sellos y glifos hay en ese punto de la ruta (por defecto cueva: fuego; flecha, haz, muro, raido). Cada etapa suma glifos a la anterior.
##   +elem=fuego,agua                sustituye los sellos de la etapa.      +glifos=flecha,linea_x,…   sustituye los glifos (nombres de página: haz = linea_x, muro = linea_z).
##   +max_glifos=3                   cuántos glifos como mucho por receta (huecos). Con repetición.
##   +tope=240                       segundos de SIMULACIÓN como mucho por puzle (montaje, esperas y lanzamientos). Lo que no cabe sale como «sin probar».
##   +fuentes=6                      casillas de tiro por objetivo (poda: una por cada grupo dirección × distancia).      +alcance=7   distancia máxima de tiro, en casillas.
##   +barrido=30 +fuentes_barrido=6  solo para recetas con REBOTE: además de apuntar a los objetivos, se lanza cada `barrido` grados desde esas casillas (0 = sin barrido).
##   +recetas=a;b                    solo esas recetas (por ejemplo «fuego+flecha;fuego+flecha+rebote+rebote»; «fuego» = el sello solo).
##   +sostenido[=2.5]                las recetas con haz se lanzan también con la tecla mantenida esos segundos (haz largo). Por defecto no.
##   +forzar                         medir aunque la plantilla pida runas que la etapa no tiene.       +etiqueta=nombre   para los archivos de salida (por defecto, la etapa).
## Salida (carpeta `output/matriz_dominio/`): resultados_<etiqueta>.json (acumula entre pasadas), matriz_<etiqueta>.csv (larga), matriz_ancha_<etiqueta>.csv y resumen_<etiqueta>.md.
##
## LO QUE SE PODA (y la salida lo dice): casillas de tiro (una por grupo dirección × distancia, con línea libre de muros y, con fuego, sin agua por medio); recetas con el mismo multiconjunto
## de glifos en distinto orden (se tratan como una); no se lanza a objetos que no son blanco (cofres, contadores, vigías, lógica). El orden de los glifos no se prueba.
## No se mira: tiros a casillas vacías (salvo el barrido del rebote), hechizos con tecla mantenida (salvo +sostenido), cosas que hace el cuerpo de la jugadora (empujar, llevar, andar con el fuego).

const ETAPAS: Dictionary = {
	"cueva": {"elem": ["fuego"], "glifos": ["flecha", "linea_x", "linea_z", "raido"]},
	"b1": {"elem": ["fuego"], "glifos": ["flecha", "linea_x", "linea_z", "raido", "rebote"]},
	"b2": {"elem": ["fuego"], "glifos": ["flecha", "linea_x", "linea_z", "raido", "rebote", "buscar"]},
	"b3": {"elem": ["fuego"], "glifos": ["flecha", "linea_x", "linea_z", "raido", "rebote", "buscar", "suelo"]},
	"ruinas1": {"elem": ["fuego", "agua"], "glifos": ["flecha", "linea_x", "linea_z", "raido", "rebote", "buscar", "suelo"]},
}
const NOMBRE_RUNA: Dictionary = {"linea_x": "haz", "linea_z": "muro"}                       ## nombre de página → nombre de runa del catálogo (`; necesita`)
const FORMA_DE_GLIFO: Dictionary = {"flecha": "flecha", "linea_x": "haz", "linea_z": "muro", "raido": "raido", "suelo": "suelo"}
const NO_ES_BLANCO: Array = ["cofre", "contador", "vigia", "logica", "cerrojo", "secuencia"]
const ALIAS_COND: Dictionary = {"explota": "explotado", "pulsado": "activo", "activado": "activo"}   ## señales de `; resuelto` que en `CONDICIONES` se llaman distinto
const VUELO_MAX_S: float = 2.5                         ## cuánto se espera a que un tiro llegue
const ASIENTO_S: float = 0.6                           ## y cuánto después del último proyectil por si el efecto tarda un poco
const COLA_S: float = 5.0                              ## tras el último lanzamiento, cuánto se sigue mirando por si el efecto es lento (relés, mechas)
const LIMITE_BFS: int = 30000
const DIRS4: Array[Vector2i] = [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]
const CARPETA_SALIDA: String = "res://output/matriz_dominio/"

var m_etapa: String = "cueva"
var m_etiqueta: String = ""
var m_elems: Array = []
var m_glifos: Array = []
var m_max_glifos: int = 3
var m_tope: float = 600.0
var m_fuentes: int = 5
var m_alcance: int = 7
var m_barrido: float = 30.0
var m_fuentes_barrido: int = 6
var m_filtro_recetas: Array = []
var m_sostenido: bool = false
var m_sostener_s: float = 2.5                          ## 22/12/2026: antes 1,5 s, y la balanza de Gondemunde pide unos 2 (el juego deja sostener 3)
var m_forzar: bool = false
var m_n_montaje: int = 0
var m_resultados: Dictionary = {}                       ## cid → entrada (se vuelca a JSON tras cada puzle)
var m_prem_id: String = ""
var m_prem_cond: String = ""
var m_objetivos: Array = []                             ## Vector2i de los blancos
var m_alcanzables: Dictionary = {}                      ## Vector2i → true: casillas a las que se llega andando desde la entrada
var m_cache_fuentes: Dictionary = {}
var m_podado_cand: int = 0
var m_podado_elegidas: int = 0
var m_exito: bool = false
var m_n_lanz: int = 0
var m_t_ini: float = -1.0


func _escenario() -> void:
	_muro_defecto = Hechizo.MURO_POR_GEOMETRIA
	prefijo = "MatDom%d_" % (OS.get_process_id() % 100000)
	_limpiar()
	_barrer_mios()
	var ids: Array = _leer_argumentos()
	var cat: Dictionary = Catalogo.todos()
	var t0: float = Time.get_ticks_msec() * 0.001
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(CARPETA_SALIDA))
	m_resultados = _leer_json(CARPETA_SALIDA + "resultados_%s.json" % m_etiqueta)
	if ids.has("todas"):
		ids = cat.keys()
		ids.sort()
	print("INFO  matriz de dominio · etapa %s · sellos %s · glifos %s · hasta %d por receta · tope %.0f s por puzle · %d plantillas" % [m_etapa, str(m_elems), str(m_glifos), m_max_glifos, m_tope, ids.size()])
	for cid in ids:
		if not cat.has(cid):
			print("AVISO la plantilla «%s» no existe" % cid)
			continue
		await _puzle(String(cid), cat[cid])
		_volcar_salidas()
	_limpiar()
	print("TIEMPO DE PARED: %.0f s" % (Time.get_ticks_msec() * 0.001 - t0))


func _leer_argumentos() -> Array:
	var ids: Array = []
	var etapa: String = "cueva"
	var elem_dado: Array = []
	var glifos_dados: Array = []
	var archivo: String = ""
	for a in _catalogo_aparte(OS.get_cmdline_user_args()):
		if not a.begins_with("+"):
			ids.append(a)
			continue
		var kv: PackedStringArray = a.substr(1).split("=", true, 1)
		var v: String = kv[1] if kv.size() > 1 else ""
		match kv[0]:
			"etapa": etapa = v
			"elem": elem_dado = Array(v.split(",", false))
			"glifos": glifos_dados = Array(v.split(",", false))
			"max_glifos": m_max_glifos = v.to_int()
			"tope": m_tope = v.to_float()
			"fuentes": m_fuentes = v.to_int()
			"alcance": m_alcance = v.to_int()
			"barrido": m_barrido = v.to_float()
			"fuentes_barrido": m_fuentes_barrido = v.to_int()
			"recetas": m_filtro_recetas = Array(v.split(";", false))
			"sostenido":
				m_sostenido = true
				if v != "":
					m_sostener_s = v.to_float()
			"forzar": m_forzar = true
			"archivo": archivo = v
			"etiqueta": m_etiqueta = v
	if not ETAPAS.has(etapa):
		etapa = "cueva"
	m_etapa = etapa
	m_elems = elem_dado if not elem_dado.is_empty() else (ETAPAS[etapa]["elem"] as Array).duplicate()
	m_glifos = glifos_dados if not glifos_dados.is_empty() else (ETAPAS[etapa]["glifos"] as Array).duplicate()
	if m_etiqueta == "":
		m_etiqueta = etapa
	if archivo != "" and FileAccess.file_exists(archivo):
		for l in FileAccess.get_file_as_string(archivo).split("\n", false):
			var s: String = l.strip_edges()
			if s != "" and not s.begins_with("#"):
				ids.append(s)
	return ids


## Los mapas temporales que dejó una pasada cortada por el tope (más de dos horas).
func _barrer_mios() -> void:
	var limite: int = int(Time.get_unix_time_from_system()) - 2 * 3600
	for carpeta in [Exportador.DIR_MAPAS, Exportador.DIR_ESCENAS]:
		var d: DirAccess = DirAccess.open(carpeta)
		if d == null:
			continue
		for f in d.get_files():
			if f.contains("MatDom") and (f.ends_with(".txt") or f.ends_with(".tscn") or f.ends_with(".uid")) and FileAccess.get_modified_time(carpeta + f) < limite:
				DirAccess.remove_absolute(ProjectSettings.globalize_path(carpeta + f))


# ---------------------------------------------------------------------------------------------------------------------
#  Un puzle
# ---------------------------------------------------------------------------------------------------------------------

func _puzle(cid: String, e: Dictionary) -> void:
	var ent: Dictionary = {"cid": cid, "titulo": String(e["titulo"]), "tipo": String(e["tipo"]), "resuelto": String(e["resuelto"]), "estado": "", "motivo": "", "recetas": {}, "sin_probar": [],
		"podado": {}, "t_sim": 0.0, "ancho": 0, "blancos": 0, "alcanzables": 0}
	m_resultados[cid] = ent
	var runas: Array = m_elems.duplicate()
	for g in m_glifos:
		runas.append(String(NOMBRE_RUNA.get(g, g)))
	if String(e["tipo"]) in ["combate", "lugar"]:
		ent["estado"] = "no_medible"
		ent["motivo"] = "plantilla de %s: el premio no es un objeto reactivo" % String(e["tipo"])
		return
	var res_txt: String = String(e["resuelto"])
	if not res_txt.contains("."):
		ent["estado"] = "no_medible"
		ent["motivo"] = "la plantilla no declara `; resuelto pieza.estado`"
		return
	if not m_forzar and not Catalogo.se_puede(e, runas):
		ent["estado"] = "fuera_de_etapa"
		ent["motivo"] = "pide %s y la etapa %s tiene %s" % [Catalogo.necesita_dicho(e), m_etapa, "+".join(PackedStringArray(runas))]
		return
	var ancho: int = 0
	if String(e["estira"]) == "x" and not (e["anchos"] as Array).is_empty():
		ancho = maxi(int((e["anchos"] as Array)[0]), int(e["ancho_min"]))
	m_n_montaje += 1
	var t_ini_puzle: float = reloj.t if reloj != null else 0.0
	var montado: bool = await _caso(cid, "M%d" % m_n_montaje, "", 0, 0, ancho, e["mapa"])
	ent["ancho"] = _tw
	if not montado or _z == null or not _z.avisos.is_empty() or _o == Vector2i(-1, -1):
		ent["estado"] = "sin_sala"
		ent["motivo"] = _error_caso if _error_caso != "" else "no se pudo fijar dónde cae la plantilla"
		return
	var partes: PackedStringArray = res_txt.split(".")
	m_prem_id = _id_pieza(partes[0])
	m_prem_cond = String(ALIAS_COND.get(partes[1], partes[1]))
	if m_prem_id == "" or _z.pieza(m_prem_id) == null:
		ent["estado"] = "no_medible"
		ent["motivo"] = "el premio «%s» no es una pieza de la plantilla" % res_txt
		return
	var tipo_prem: String = _z.pieza(m_prem_id).tipo
	var especial: bool = tipo_prem == "cofre" and ["abierto", "aparecido"].has(m_prem_cond)
	if not especial and not ((Puzle3D.CONDICIONES.get(tipo_prem, {}) as Dictionary).has(m_prem_cond)):
		ent["estado"] = "no_medible"
		ent["motivo"] = "el premio «%s» (%s) no tiene un estado que se pueda mirar" % [res_txt, tipo_prem]
		return
	await avanzar_s(REPOSO_INICIAL)
	jugador.set("vida", 9999.0)
	if _premio_ok():
		ent["estado"] = "trivial"
		ent["motivo"] = "el premio ya se cumple sin lanzar nada"
		if especial and not _cofre_a_mano():   # a la vista pero en una balsa o tras un foso: verlo no es haberlo resuelto (gs_lavadoiro)
			ent["estado"] = "no_medible"
			ent["motivo"] = "el cofre está a la vista, pero no se llega andando: la matriz no sabe medir cómo se alcanza"
		return
	_preparar_blancos(ent)
	if m_objetivos.is_empty():
		ent["estado"] = "no_medible"
		ent["motivo"] = "la plantilla no tiene ningún objeto reactivo al que tirar"
		return
	ent["estado"] = "medido"
	var huella0: String = _huella()
	var recetas: Array = _recetas()
	for rc in recetas:
		if reloj.t - t_ini_puzle >= m_tope:
			(ent["sin_probar"] as Array).append(String(rc["label"]))
			continue
		var r: Dictionary = await _receta(rc, t_ini_puzle)
		(ent["recetas"] as Dictionary)[String(rc["label"])] = r
		print("   %s · %s · %s" % [cid, String(rc["label"]).rpad(34), ("SÍ %.1f s, %d lanzamientos" % [float(r["t"]), int(r["n"])]) if bool(r["ok"]) else ("no (%d lanzamientos%s)" % [int(r["n"]), (", " + String(r["nota"])) if String(r["nota"]) != "" else ""])])
		# se recarga si el mundo cambió (lo resuelto no se deshace)
		if bool(r["ok"]) or _huella() != huella0:
			if reloj.t - t_ini_puzle < m_tope:
				await _recargar()
	ent["t_sim"] = reloj.t - t_ini_puzle
	ent["podado"] = {"casillas_tiro_candidatas": m_podado_cand, "casillas_tiro_elegidas": m_podado_elegidas, "blancos": m_objetivos.size(), "alcanzables": m_alcanzables.size(),
		"recetas": recetas.size(), "sin_probar": (ent["sin_probar"] as Array).size()}
	ent["t_sim"] = snappedf(float(ent["t_sim"]), 0.1)
	_ok("%s: matriz medida" % cid, true, "%d recetas, %.0f s de simulación, %d sin probar por el tope" % [recetas.size(), float(ent["t_sim"]), (ent["sin_probar"] as Array).size()])


## Recarga la MISMA escena (sin regenerar el mapa) con las flags a cero: lo resuelto vuelve a estar sin resolver.
func _recargar() -> void:
	Flags.nuevo()
	Estado.nuevo()
	var nombre: String = String(_nombres.back())
	if maqueta != null:
		maqueta.queue_free()
		maqueta = null
		await avanzar(8)
	await cargar(Exportador.ruta_escena(nombre), true)
	await avanzar(20)
	_z = maqueta.get_node_or_null("Puzles") as Puzle3D if maqueta != null else null
	lanzador.tinta = null
	await avanzar_s(REPOSO_INICIAL)
	jugador.set("vida", 9999.0)


## Qué se puede apuntar, a qué casillas se llega andando.
func _preparar_blancos(ent: Dictionary) -> void:
	m_objetivos.clear()
	m_cache_fuentes.clear()
	m_podado_cand = 0
	m_podado_elegidas = 0
	var vistos: Dictionary = {}
	var zona_plantilla: Rect2i = Rect2i(_o, Vector2i(_tw, _th)).grow(1)          # solo las piezas de la plantilla: el mapa trae más de otras salas
	for pz in _z.piezas():
		if NO_ES_BLANCO.has(pz.tipo) or not zona_plantilla.has_point(pz.celda):
			continue
		var celdas: Array = []
		if pz.nodos.size() > 1:
			for n in pz.nodos:
				if is_instance_valid(n) and n is Node3D:
					celdas.append(Terreno3D.celda_de((n as Node3D).global_position))
		if celdas.is_empty():
			celdas.append(pz.celda)
		for c in celdas:
			if not vistos.has(c) and zona_plantilla.has_point(c as Vector2i):
				vistos[c] = true
				m_objetivos.append(c)
	# lo que sale de las LETRAS del mapa (braseros T, barriles, hierba…) no es una pieza `; pieza`, sino un Reactivo3D del grupo `reactivo3d`: también es blanco
	var n_letras: int = 0
	for r in get_nodes_in_group(Reactivo3D.GRUPO_REACTIVO):
		if is_instance_valid(r) and r.get("celda") is Vector2i and zona_plantilla.has_point(r.get("celda") as Vector2i) and not vistos.has(r.get("celda")):
			vistos[r.get("celda")] = true
			m_objetivos.append(r.get("celda"))
			n_letras += 1
	var por_tipo: Dictionary = {"(reactivos de letra)": n_letras}
	for pz in _z.piezas():
		if not NO_ES_BLANCO.has(pz.tipo) and zona_plantilla.has_point(pz.celda):
			por_tipo[pz.tipo] = int(por_tipo.get(pz.tipo, 0)) + 1
	print("   blancos: %d casillas · piezas por tipo %s" % [m_objetivos.size(), str(por_tipo)])
	m_alcanzables = _alcanzables()
	var dentro: int = 0
	var rect: Rect2i = Rect2i(_o, Vector2i(_tw, _th)).grow(1)
	for c in m_alcanzables:
		if rect.has_point(c):
			dentro += 1
	if dentro == 0:
		# la entrada no llega a la plantilla andando (puerta cerrada, barrera): se parte de las casillas pisables de la plantilla y se anota
		for y in range(-1, _th + 1):
			for x in range(-1, _tw + 1):
				var c: Vector2i = _c(x, y)
				if _pisa(c):
					m_alcanzables[c] = true
		ent["motivo"] = "la entrada no llega andando a la plantilla: se tomaron como alcanzables todas sus casillas pisables"
	# 22/12/2026 (fallo y arreglo de la sesión de Gondemunde): el generador cierra con una puerta la boca de las salas `; tipo premio` y daba «no» en falso, porque
	# casi no se tiraba. Se suma lo que se anda desde la fila de entrada de la plantilla.
	m_alcanzables.merge(_alcanzables_dentro())
	ent["blancos"] = m_objetivos.size()
	ent["alcanzables"] = m_alcanzables.size()


## Lo que se anda desde la fila de entrada de la plantilla, con la puerta del generador ya pasada.
func _alcanzables_dentro() -> Dictionary:
	var res: Dictionary = {}
	for x in range(_tw):
		var c0: Vector2i = _c(x, _th - 2)
		if _pisa(c0) and not res.has(c0):
			res.merge(_alcanzables(c0))
	return res


func _alcanzables(ini: Vector2i = celda_jugador()) -> Dictionary:
	var vistos: Dictionary = {ini: true}
	var cola: Array = [ini]
	var i: int = 0
	while i < cola.size() and cola.size() < LIMITE_BFS:
		var c: Vector2i = cola[i]
		i += 1
		for d in DIRS4:
			var n: Vector2i = c + d
			if vistos.has(n) or not Terreno3D.en_mapa(n) or not _pisa(n):
				continue
			vistos[n] = true
			cola.append(n)
	return vistos


func _cofre_a_mano() -> bool:
	var anda: Dictionary = _alcanzables()
	anda.merge(_alcanzables_dentro())
	var c: Vector2i = _z.pieza(m_prem_id).celda
	for dx in range(-1, 2):
		for dy in range(-1, 2):
			if anda.has(c + Vector2i(dx, dy)):
				return true
	return false


## ¿Se cumple el premio de la plantilla? Un cofre cuenta cuando está a la vista y sin sellar (se confirma con E al declarar el sí).
func _premio_ok() -> bool:
	var pz: Variant = _z.pieza(m_prem_id)
	if pz == null:
		return false
	if pz.tipo == "cofre" and ["abierto", "aparecido"].has(m_prem_cond):
		var cf: Node = pz.nodo
		if cf == null or not is_instance_valid(cf):
			return false
		if bool(cf.get("es_abierto")):
			return true
		if bool(cf.get("es_oculto")):
			return false
		if m_prem_cond == "aparecido":
			return true
		var ab: Array = cf.get("expr_abre") as Array
		return ab.is_empty() or _z.cumple_expr(ab)
	return _z.cumple_expr([[{"tipo": "pieza", "id": m_prem_id, "cond": m_prem_cond, "neg": false}]])


## Una huella del estado de todas las piezas: si no cambia tras una receta, no hace falta recargar.
func _huella() -> String:
	var s: String = ""
	for pz in _z.piezas():
		s += String(pz.id) + ":"
		if pz.nodo == null or not is_instance_valid(pz.nodo):
			s += "x;"
			continue
		var tabla: Dictionary = Puzle3D.CONDICIONES.get(pz.tipo, {})
		for k in tabla.keys():
			s += "1" if _z.cumple_expr([[{"tipo": "pieza", "id": pz.id, "cond": k, "neg": false}]]) else "0"
		s += ";"
	return s


func _vuela_algo() -> bool:
	for n in lanzador.get_children():
		if n is HechizoVivo and bool((n as HechizoVivo).proyectil) and not n.is_queued_for_deletion():
			return true
	return false


# ---------------------------------------------------------------------------------------------------------------------
#  Recetas
# ---------------------------------------------------------------------------------------------------------------------

func _recetas() -> Array:
	var res: Array = []
	for elem in m_elems:
		for k in range(0, m_max_glifos + 1):
			var combos: Array = []
			_combinar(m_glifos, k, 0, [], combos)
			for cb in combos:
				var label: String = String(elem) + "".join(PackedStringArray((cb as Array).map(func(g: Variant) -> String: return "+" + String(g))))
				if not m_filtro_recetas.is_empty() and not m_filtro_recetas.has(label):
					continue
				var formas: Array = []
				for g in cb:
					var f: String = String(FORMA_DE_GLIFO.get(g, ""))
					if f != "" and not formas.has(f):
						formas.append(f)
				var forma: String = "sello_solo" if (cb as Array).is_empty() else ("modificador" if formas.is_empty() else (String(formas[0]) if formas.size() == 1 else "mixta"))
				var toque: bool = formas.is_empty() or (formas.size() == 1 and formas[0] == "suelo")
				res.append({"label": label, "elem": String(elem), "glifos": cb, "forma": forma, "toque": toque, "rebote": (cb as Array).has("rebote"), "haz": (cb as Array).has("linea_x")})
				if m_sostenido and (cb as Array).has("linea_x"):
					var r2: Dictionary = (res.back() as Dictionary).duplicate()
					r2["label"] = label + "~sost"
					r2["sost"] = true
					res.append(r2)
	return res


func _combinar(glifos: Array, k: int, desde: int, actual: Array, res: Array) -> void:
	if actual.size() == k:
		res.append(actual.duplicate())
		return
	for i in range(desde, glifos.size()):
		actual.append(glifos[i])
		_combinar(glifos, k, i, actual, res)
		actual.pop_back()


## Lanza UNA receta, solo esa, en rondas: ronda r = la r-ésima casilla de tiro de cada blanco. Para en cuanto se cumple el premio.
func _receta(rc: Dictionary, t_ini_puzle: float) -> Dictionary:
	var r: Dictionary = {"ok": false, "t": -1.0, "n": 0, "forma": String(rc["forma"]), "nota": ""}
	m_exito = false
	m_n_lanz = 0
	m_t_ini = -1.0
	var omitidos: int = 0
	var no_salen: int = 0
	for ronda in range(m_fuentes):
		for tg in m_objetivos:
			var lista: Array = _fuentes_de(tg as Vector2i, bool(rc["toque"]), String(rc["elem"]) == "fuego")
			if ronda >= lista.size():
				continue
			var q: int = await _tirar(rc, tg as Vector2i, lista[ronda] as Vector2i)
			omitidos += 1 if q == 1 else 0
			no_salen += 1 if q == 2 else 0
			if m_exito or reloj.t - t_ini_puzle >= m_tope:
				break
		if m_exito or reloj.t - t_ini_puzle >= m_tope:
			break
		if m_n_lanz == 0 and no_salen >= 3:
			r["nota"] = "el hechizo no sale (rechazado por el lanzador)"
			break
	# 22/12/2026: el barrido solo tiene sentido si algo viaja y puede rebotar (flecha o haz); un rebote sin proyectil no tira a ningún sitio
	var viaja: bool = (rc["glifos"] as Array).has("flecha") or (rc["glifos"] as Array).has("linea_x")
	if not m_exito and bool(rc["rebote"]) and viaja and m_barrido > 0.0 and reloj.t - t_ini_puzle < m_tope:
		await _barrer(rc, t_ini_puzle)
	if not m_exito and m_n_lanz > 0 and reloj.t - t_ini_puzle < m_tope:
		var cola: float = 0.0
		while cola < COLA_S and not m_exito:
			cola += await avanzar_s(0.1)
			m_exito = _premio_ok()
	if m_exito and not await _confirmar_cofre():
		m_exito = false
		r["nota"] = "el premio aparece pero el cofre no se abre con E"
	r["ok"] = m_exito
	r["n"] = m_n_lanz
	r["t"] = snappedf(reloj.t - m_t_ini, 0.1) if (m_exito and m_t_ini >= 0.0) else -1.0
	if reloj.t - t_ini_puzle >= m_tope and not m_exito:
		r["nota"] = (String(r["nota"]) + " cortada por el tope").strip_edges()
	if omitidos > 0:
		r["nota"] = (String(r["nota"]) + " %d tiros omitidos (agua o casilla no pisable)" % omitidos).strip_edges()
	return r


## Barrido del REBOTE: desde las casillas más cercanas a los blancos, un tiro cada `m_barrido` grados.
func _barrer(rc: Dictionary, t_ini_puzle: float) -> void:
	var cand: Array = []
	var rect: Rect2i = Rect2i(_o, Vector2i(_tw, _th)).grow(1)
	for c in m_alcanzables:
		if rect.has_point(c):
			cand.append(c)
	cand.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return _dist_blancos(a) < _dist_blancos(b))
	var n_fuentes: int = mini(m_fuentes_barrido, cand.size())
	var ang: float = 0.0
	for k in range(n_fuentes):
		var src: Vector2i = cand[k]
		ang = 0.0
		while ang < 360.0 - 0.001:
			var d: Vector2 = Vector2(cos(deg_to_rad(ang)), sin(deg_to_rad(ang)))
			var meta: Vector2i = src + Vector2i(roundi(d.x * 8.0), roundi(d.y * 8.0))
			if Terreno3D.en_mapa(meta) and meta != src:
				await _tirar(rc, meta, src)
			if m_exito or reloj.t - t_ini_puzle >= m_tope:
				return
			ang += m_barrido


func _dist_blancos(c: Vector2i) -> float:
	var mejor: float = INF
	for t in m_objetivos:
		mejor = minf(mejor, Vector2(c - (t as Vector2i)).length())
	return mejor


## 0 = salió el tiro, 1 = omitido (agua en medio, casilla no pisable), 2 = el hechizo no sale.
func _tirar(rc: Dictionary, objetivo: Vector2i, desde: Vector2i) -> int:
	var g: Dictionary = {"elem": String(rc["elem"]), "glifos": rc["glifos"], "fijo": true, "desde": desde, "celda": objetivo, "txt": "%s → %s" % [str(desde), str(objetivo)]}
	if rc.get("sost", false):
		g["sostener"] = m_sostener_s
	if m_t_ini < 0.0:
		m_t_ini = reloj.t
	var err: String = await _golpear(g)
	if err != "":
		return 1 if (err.begins_with("ERROR DE DISEÑO") or err.contains("no se pisa") or err.contains("no hay ninguna casilla")) else 2
	m_n_lanz += 1
	if await _mirar():
		m_exito = true
	return 0


func _mirar() -> bool:
	var t: float = 0.0
	while t < VUELO_MAX_S:
		t += await avanzar_s(0.1)
		if _premio_ok():
			return true
		if t >= 0.4 and not _vuela_algo():
			break
	var extra: float = 0.0
	while extra < ASIENTO_S:
		extra += await avanzar_s(0.1)
		if _premio_ok():
			return true
	return false


func _confirmar_cofre() -> bool:
	var pz: Variant = _z.pieza(m_prem_id)
	if pz == null or pz.tipo != "cofre" or m_prem_cond != "abierto":
		return true
	var cofre: Node = pz.nodo
	if bool(cofre.get("es_abierto")):
		return true
	var pc: Vector3 = (cofre as Node3D).global_position
	var zona: Array = []
	var cc: Vector2i = Terreno3D.celda_de(pc)
	for yy in range(cc.y - 3, cc.y + 4):
		for xx in range(cc.x - 3, cc.x + 4):
			zona.append(Vector2i(xx, yy))
	var junto: Vector2i = _mas_cerca(pc, zona)["c"] as Vector2i
	if junto == Vector2i(-1, -1):
		return false
	colocar_jugador(junto)
	await avanzar_s(0.3)
	return await _pulsar_e_cofre(cofre, 3.0)


# ---------------------------------------------------------------------------------------------------------------------
#  Casillas de tiro (con poda)
# ---------------------------------------------------------------------------------------------------------------------

func _linea_libre(a: Vector2i, b: Vector2i) -> bool:
	var pasos: int = maxi(absi(b.x - a.x), absi(b.y - a.y))
	for k in range(1, pasos):
		var c: Vector2i = Vector2i(roundi(a.x + (b.x - a.x) * float(k) / pasos), roundi(a.y + (b.y - a.y) * float(k) / pasos))
		if Terreno3D.celda_solida(c, 0):
			return false
	return true


## Las casillas de tiro hacia `t`, ya podadas: una por grupo (octante × distancia 1 / 2-3 / 4+), y primero las de distancia media. `toque`: solo las contiguas.
func _fuentes_de(t: Vector2i, toque: bool, fuego: bool) -> Array:
	var clave: String = "%d,%d,%s,%s" % [t.x, t.y, str(toque), str(fuego)]
	if m_cache_fuentes.has(clave):
		return m_cache_fuentes[clave]
	var grupos: Dictionary = {}
	var cuantas: int = 0
	var radio: int = 1 if toque else m_alcance
	for dy in range(-radio, radio + 1):
		for dx in range(-radio, radio + 1):
			var c: Vector2i = t + Vector2i(dx, dy)
			if c == t or not m_alcanzables.has(c) or not _linea_libre(c, t):
				continue
			if fuego and not _agua_entre(c, t).is_empty():
				continue
			cuantas += 1
			var d: int = maxi(absi(dx), absi(dy))
			var cubo: int = 0 if d <= 1 else (1 if d <= 3 else 2)
			var oct: int = posmod(roundi(atan2(float(-dy), float(-dx)) / (PI / 4.0)), 8)
			var k: String = "%d_%d" % [cubo, oct]
			var ideal: int = 1 if cubo == 0 else (2 if cubo == 1 else 5)
			if not grupos.has(k) or absi(d - ideal) < int((grupos[k] as Dictionary)["desv"]):
				grupos[k] = {"c": c, "desv": absi(d - ideal), "cubo": cubo, "oct": oct}
	var orden: Array = grupos.values()
	var prio: Array = [1, 2, 0]
	orden.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var pa: int = prio.find(int(a["cubo"]))
		var pb: int = prio.find(int(b["cubo"]))
		if pa != pb:
			return pa < pb
		return int(a["oct"]) < int(b["oct"]))
	var res: Array = []
	for g in orden:
		if res.size() >= m_fuentes:
			break
		res.append(g["c"])
	m_podado_cand += cuantas
	m_podado_elegidas += res.size()
	m_cache_fuentes[clave] = res
	return res


# ---------------------------------------------------------------------------------------------------------------------
#  Salidas
# ---------------------------------------------------------------------------------------------------------------------

func _leer_json(ruta: String) -> Dictionary:
	if not FileAccess.file_exists(ruta):
		return {}
	var v: Variant = JSON.parse_string(FileAccess.get_file_as_string(ruta))
	return v as Dictionary if v is Dictionary else {}


func _escribir(ruta: String, texto: String) -> void:
	var f: FileAccess = FileAccess.open(ruta, FileAccess.WRITE)
	if f == null:
		print("AVISO no se puede escribir %s" % ruta)
		return
	f.store_string(texto)
	f.close()


func _celda_txt(r: Dictionary) -> String:
	return ("sí %.1fs/%d" % [float(r["t"]), int(r["n"])]) if bool(r["ok"]) else "no"


func _volcar_salidas() -> void:
	_escribir(CARPETA_SALIDA + "resultados_%s.json" % m_etiqueta, JSON.stringify(m_resultados, "\t"))
	var cids: Array = m_resultados.keys()
	cids.sort()
	var largas: PackedStringArray = PackedStringArray(["puzle,estado,receta,forma,resuelve,segundos,lanzamientos,nota"])
	var etiquetas: Array = []
	for cid in cids:
		var ent: Dictionary = m_resultados[cid]
		var rs: Dictionary = ent["recetas"]
		for lab in rs.keys():
			var r: Dictionary = rs[lab]
			if not etiquetas.has(lab):
				etiquetas.append(lab)
			largas.append("%s,%s,%s,%s,%s,%s,%d,%s" % [cid, ent["estado"], lab, r["forma"], "si" if bool(r["ok"]) else "no", ("%.1f" % float(r["t"])) if bool(r["ok"]) else "", int(r["n"]), String(r["nota"]).replace(",", ";")])
		for lab in (ent["sin_probar"] as Array):
			largas.append("%s,%s,%s,,sin_probar,,0,tope de tiempo" % [cid, ent["estado"], lab])
	_escribir(CARPETA_SALIDA + "matriz_%s.csv" % m_etiqueta, "\n".join(largas) + "\n")
	etiquetas.sort_custom(func(a: String, b: String) -> bool: return a.count("+") < b.count("+") or (a.count("+") == b.count("+") and a < b))
	var ancha: PackedStringArray = PackedStringArray(["puzle,estado," + ",".join(PackedStringArray(etiquetas))])
	for cid in cids:
		var ent: Dictionary = m_resultados[cid]
		var fila: String = "%s,%s" % [cid, ent["estado"]]
		for lab in etiquetas:
			var rs2: Dictionary = ent["recetas"]
			fila += "," + (_celda_txt(rs2[lab]) if rs2.has(lab) else ("sin_probar" if (ent["sin_probar"] as Array).has(lab) else ""))
		ancha.append(fila)
	_escribir(CARPETA_SALIDA + "matriz_ancha_%s.csv" % m_etiqueta, "\n".join(ancha) + "\n")
	_escribir(CARPETA_SALIDA + "resumen_%s.md" % m_etiqueta, _resumen_md(cids, etiquetas))


func _resumen_md(cids: Array, etiquetas: Array) -> String:
	var md: PackedStringArray = PackedStringArray()
	md.append("# Matriz de dominio · %s" % m_etiqueta)
	md.append("")
	md.append("Etapa `%s`. Sellos %s. Glifos %s, hasta %d por receta. Tope %.0f s de simulación por puzle. Pregunta: ¿se resuelve con UN solo hechizo repetido? Generado el %s." % [m_etapa, str(m_elems), str(m_glifos), m_max_glifos, m_tope, Time.get_datetime_string_from_system()])
	md.append("")
	var medidos: Array = []
	var otros: Array = []
	for cid in cids:
		(medidos if String((m_resultados[cid] as Dictionary)["estado"]) == "medido" else otros).append(cid)
	# por forma pura
	var por_forma: Dictionary = {}                      # forma → {cid → true}
	var por_receta: Dictionary = {}                     # receta → [cid]
	var sin_solucion: Array = []
	var una_sola_forma: Array = []
	var dominantes: Array = []                          # puzles que resuelve cada forma pura Y que no resuelve nadie más con otra forma
	for cid in medidos:
		var rs: Dictionary = (m_resultados[cid] as Dictionary)["recetas"]
		var formas: Dictionary = {}
		for lab in rs.keys():
			var r: Dictionary = rs[lab]
			if bool(r["ok"]):
				formas[String(r["forma"])] = true
				if not por_receta.has(lab):
					por_receta[lab] = []
				(por_receta[lab] as Array).append(cid)
				if not por_forma.has(r["forma"]):
					por_forma[r["forma"]] = {}
				(por_forma[r["forma"]] as Dictionary)[cid] = true
		if formas.is_empty():
			sin_solucion.append(cid)
		elif formas.size() == 1:
			una_sola_forma.append("%s (%s)" % [cid, str(formas.keys()[0])])
	md.append("## Por forma de hechizo (puzles que resuelve ella sola, de %d medidos)" % medidos.size())
	md.append("")
	md.append("| Forma | Puzles resueltos | Parte |")
	md.append("|---|---|---|")
	var nombres: Array = por_forma.keys()
	nombres.sort_custom(func(a: String, b: String) -> bool: return (por_forma[a] as Dictionary).size() > (por_forma[b] as Dictionary).size())
	for f in nombres:
		var n: int = (por_forma[f] as Dictionary).size()
		md.append("| %s | %d | %.0f %% |" % [f, n, 100.0 * n / maxf(1.0, medidos.size())])
	md.append("")
	md.append("«mixta» = recetas con dos formas (flecha + haz…). «modificador» = solo rebote/buscar sin forma. «sello_solo» = sin glifos.")
	md.append("")
	md.append("## Recetas que resuelven algo (puzles que resuelve cada una)")
	md.append("")
	var recs: Array = por_receta.keys()
	recs.sort_custom(func(a: String, b: String) -> bool: return (por_receta[a] as Array).size() > (por_receta[b] as Array).size())
	for lab in recs:
		md.append("- `%s`: %d · %s" % [lab, (por_receta[lab] as Array).size(), ", ".join(PackedStringArray(por_receta[lab]))])
	md.append("")
	md.append("## Puzles medidos")
	md.append("")
	md.append("| Puzle | Resuelven | Formas | Mejor (s / lanzamientos) |")
	md.append("|---|---|---|---|")
	for cid in medidos:
		var ent: Dictionary = m_resultados[cid]
		var rs3: Dictionary = ent["recetas"]
		var si: Array = []
		var formas3: Dictionary = {}
		var mejor: String = "—"
		var mejor_t: float = INF
		for lab in rs3.keys():
			var r3: Dictionary = rs3[lab]
			if bool(r3["ok"]):
				si.append(lab)
				formas3[String(r3["forma"])] = true
				if float(r3["t"]) < mejor_t:
					mejor_t = float(r3["t"])
					mejor = "%s %.1f s / %d" % [lab, float(r3["t"]), int(r3["n"])]
		md.append("| `%s` | %d de %d | %s | %s |" % [cid, si.size(), rs3.size(), ", ".join(PackedStringArray(formas3.keys())) if not si.is_empty() else "ninguna", mejor])
	md.append("")
	md.append("Sin solución con un solo hechizo (%d): %s" % [sin_solucion.size(), ", ".join(PackedStringArray(sin_solucion)) if not sin_solucion.is_empty() else "—"])
	md.append("")
	md.append("Resueltos por una sola forma (%d): %s" % [una_sola_forma.size(), "; ".join(PackedStringArray(una_sola_forma)) if not una_sola_forma.is_empty() else "—"])
	md.append("")
	md.append("## No medidos")
	md.append("")
	for cid in otros:
		var e2: Dictionary = m_resultados[cid]
		md.append("- `%s` · %s · %s" % [cid, e2["estado"], e2["motivo"]])
	md.append("")
	md.append("## Lo que se podó")
	md.append("")
	for cid in medidos:
		var e3: Dictionary = m_resultados[cid]
		var p: Dictionary = e3["podado"]
		if p.is_empty():
			continue
		md.append("- `%s`: %d blancos, %d casillas alcanzables andando; casillas de tiro candidatas %d → %d probadas (una por dirección × distancia, línea libre); %d recetas, %d sin probar por el tope; %.0f s de simulación. %s" % [cid, int(p["blancos"]), int(p["alcanzables"]), int(p["casillas_tiro_candidatas"]), int(p["casillas_tiro_elegidas"]), int(p["recetas"]), int(p["sin_probar"]), float(e3["t_sim"]), String(e3["motivo"])])
	md.append("")
	return "\n".join(md)

