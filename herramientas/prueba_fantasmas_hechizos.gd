## Por defecto, ruta actual y ramales. Usar -- prototipos para la lista histórica.
extends "res://herramientas/medir_impacto_hechizos.gd"
## COLISIONES FANTASMA DE LOS HECHIZOS (20/12/2026, Pablo: «revisa el juego en varios casos y detecta colisiones fantasma con los distintos hechizos y formas;
## el objetivo es eliminarlas, por sistema»). Sin ventana:
##   godot --headless --fixed-fps 30 --path . --script res://herramientas/prueba_fantasmas_hechizos.gd                         (los niveles de la ruta)
##   godot --headless --fixed-fps 30 --path . --script res://herramientas/prueba_fantasmas_hechizos.gd -- PruebaBosqueProto02 paso=3
##
## Qué hace. Carga la escena de verdad y, desde muchas casillas libres (una de cada `paso` en cada eje), dispara cada forma de FORMAS en 16 direcciones con el
## código del juego (`HechizoVivo` en seco, el de la previsión; el haz con `HechizoVivo.prever`). Para cada sitio donde el hechizo se PARA o REBOTA contra algo
## mira si allí se ve un modelo A LA ALTURA DEL VUELO (la planta de todas las mallas recortada a la franja que ocupa el proyectil):
##   · FANTASMA: el modelo más cercano está a más de radio + HOLGURA_U. El hechizo choca con aire.
##   · bien: hay modelo junto al punto de choque.
## Los fantasmas salen agrupados por su MOTIVO (`HechizoVivo.motivo_choque`: la clase de casilla o de objeto que lo paró) y por el asset más cercano, para
## arreglar por sistema y no caso a caso. Además cuenta los disparos que ATRAVIESAN un modelo macizo a la altura del vuelo (lo contrario).
## Guarda cada fantasma en user://fantasmas_hechizos/<mapa>.csv.
##
## Falla si quedan fantasmas en un motivo que no sea de los aceptados por diseño (ACEPTADOS).

const MAPAS_RUTA: PackedStringArray = ["PruebaCueva_Terrafina", "PruebaBosque01Prototipo01", "PruebaBosqueProto02", "PruebaMonteSumicio", "PruebaBosqueCabana",
	"PruebaPtCanouroJefe", "PruebaRuinasGondemunde", "PruebaMuestrarioReactivos"]
## [elemento, glifos, rótulo]
const FORMAS: Array = [
	["fuego", ["flecha"], "fuego·flecha"],
	["fuego", ["flecha", "rebote"], "fuego·flecha·rebote"],
	["fuego", ["linea_x"], "fuego·haz"],
	["agua", ["linea_x", "linea_x"], "agua doble haz"],
	["agua", ["flecha"], "agua·flecha"],
	["tierra", ["flecha"], "tierra·flecha"],
]
const DIRECCIONES: int = 16
const HOLGURA_U: float = 0.35           ## u entre el borde del proyectil y el modelo que se tolera al chocar (un paso de vuelo a 60 Hz ≈ 0,3 u)
const BUSCA_U: float = 1.6              ## hasta dónde se busca el modelo más cercano
const MARGEN_FRANJA_U: float = 0.15     ## la franja de lo que se ve: la altura del vuelo ± (radio + esto)
## Motivos que paran por diseño aunque no haya modelo: el borde del mapa (la cámara no lo enseña) y el suelo (se ve siempre).
const ACEPTADOS: PackedStringArray = ["fuera_mapa", "suelo", "tramo_suelo", "alcance", "tiempo", "frenado", "retorno"]

var _paso: int = 2
var _vis_v: Dictionary = {}             ## Vector2i (casilla fina) -> true: modelo en la franja del vuelo
var _franja: Vector2 = Vector2(-1, -1)
var _total_fantasmas: int = 0
var _resumen: Array = []


func _escenario() -> void:
	var lista: PackedStringArray = []
	for a in OS.get_cmdline_user_args():
		if String(a) == "antes":
			HechizoVivo.CHOQUE_POR_FORMA = false
			HechizoVivo.GOLPE_EN_MODELO = false
			print("      ANTES: sin choque por forma ni golpe en el modelo")
		elif String(a).begins_with("paso="):
			_paso = maxi(1, int(String(a).trim_prefix("paso=")))
		else:
			lista.append(a)
	if lista.is_empty():
		lista = Niveles.escenas_validacion()
	elif lista.size() == 1 and lista[0] == "prototipos":
		lista = MAPAS_RUTA
	for nombre in lista:
		var ruta: String = String(nombre) if String(nombre).begins_with("res://") else "res://escenas/%s.tscn" % String(nombre).trim_suffix(".tscn")
		if not ResourceLoader.exists(ruta):
			_ok("existe %s" % ruta, false)
			continue
		await _mapa_fantasmas(ruta)
	print("")
	print("##### RESUMEN")
	for r in _resumen:
		print("      " + String(r))
	print("      fantasmas en total: %d" % _total_fantasmas)


func _mapa_fantasmas(ruta: String) -> void:
	print("")
	print("##### %s" % ruta.get_file())
	_vis.clear()
	_macizo.clear()
	_inst.clear()
	_cache.clear()
	_vis_v = {}
	_plantas.clear()
	_franja = Vector2(-1, -1)
	await cargar(ruta, true)
	if maqueta == null or jugador == null or lanzador == null:
		_aviso("%s no carga (o no tiene lanzador)" % ruta)
		if maqueta != null:
			maqueta.queue_free()
			maqueta = null
			await avanzar(6)
		return
	var n_esp: int = 0
	while n_esp < 120 and not (Terreno3D.fuente is Terreno3D.FuenteNodos):
		await process_frame
		n_esp += 1
	print("      solidez: %s" % ("por colisión real (FuenteNodos)" if Terreno3D.fuente is Terreno3D.FuenteNodos else "por casillas (FuenteCasillas)"))
	_planta_lotes()
	_planta_mallas(maqueta)
	# Los enemigos no son decorado: fuera, para que no tapen lo que se mide.
	for e in get_nodes_in_group("combate3d"):
		if e is Node and not (e as Node).is_queued_for_deletion():
			(e as Node).queue_free()
	await avanzar(2)
	var mapa: String = ruta.get_file().get_basename()
	var filas: Array = []
	for f in FORMAS:
		var h: Hechizo = _hechizo_de(String(f[0]), f[1] as Array)
		if h == null or not (h.proyectil or h.haz):
			_aviso("%s: no se puede hacer «%s»" % [mapa, f[2]])
			continue
		filas.append_array(_medir_forma(mapa, h, String(f[2])))
	_volcar_fantasmas(mapa, filas)
	maqueta.queue_free()
	maqueta = null
	await avanzar(6)


func _hechizo_de(elemento: String, glifos: Array) -> Hechizo:
	lanzador.select_page(0)
	lanzador.clear_sequence()
	lanzador.place_element(elemento)
	for g in glifos:
		lanzador.place_sigil(String(g))
	lanzador.cooldown_left[0] = 0.0
	lanzador.cast_page(0)
	if not lanzador.modo_lanzar:
		return null
	var datos: Dictionary = lanzador._preparado
	lanzador._salir_modo(true)
	lanzador._preparado = {}
	return lanzador.hechizo_de(datos)


## La planta de lo que se ve entre las alturas ABSOLUTAS y0 e y1 (lotes y mallas sueltas). Se guarda por franja: un nivel con suelos a varias alturas tiene varias.
var _plantas: Dictionary = {}

func _planta_franja(y0: float, y1: float) -> void:
	var fr := Vector2(snappedf(y0, 0.05), snappedf(y1, 0.05))
	if fr == _franja:
		return
	_franja = fr
	if _plantas.has(fr):
		_vis_v = _plantas[fr]
		return
	_vis_v = {}
	_plantas[fr] = _vis_v
	var lotes: Variant = maqueta.get("_lotes")
	var cache: Dictionary = {}
	if lotes is Dictionary:
		for id in (lotes as Dictionary):
			var sid: String = String(id)
			var base: PackedVector3Array = _tris_id.get(sid, PackedVector3Array())
			if base.is_empty():
				continue
			for t in ((lotes as Dictionary)[id] as Array):
				var tr: Transform3D = t
				var esc: float = snappedf(tr.basis.get_scale().x, 0.02)
				var oy: float = snappedf(tr.origin.y, 0.05)
				var clave: String = "%s|%.2f|%.2f" % [sid, esc, oy]
				if not cache.has(clave):
					var tris := PackedVector3Array()
					for v in base:
						tris.append(v * esc)
					cache[clave] = _rellenar(_cubiertas(tris, fr.x - oy, fr.y - oy)).keys()
				var giro: Basis = tr.basis.orthonormalized()
				for k in (cache[clave] as Array):
					_vis_v[_fina(tr.origin + giro * Vector3(((k as Vector2i).x + 0.5) * CELDA, 0.0, ((k as Vector2i).y + 0.5) * CELDA))] = true
	_franja_mallas(maqueta, fr)


func _franja_mallas(n: Node, fr: Vector2) -> void:
	if n == jugador or n == jugador.get("pj") or n is Combate3D:
		return
	if n is Pj3D and not (maqueta.get("_npcs_contorno") as Array).has(n):
		return
	if n is MeshInstance3D and (n as MeshInstance3D).mesh != null and (n as MeshInstance3D).is_visible_in_tree():
		var mi: MeshInstance3D = n as MeshInstance3D
		var gt: Transform3D = mi.global_transform
		var caja: AABB = gt * mi.mesh.get_aabb()
		var c: Vector2i = Terreno3D.celda_de(caja.get_center())
		if Terreno3D.en_mapa(c) and caja.size.x <= LADO_MAX_MALLA and caja.size.z <= LADO_MAX_MALLA:
			if caja.position.y + caja.size.y > fr.x and caja.position.y < fr.y:
				var tris := PackedVector3Array()
				for v in mi.mesh.get_faces():
					tris.append(gt * v)
				for k in _rellenar(_cubiertas(tris, fr.x, fr.y)):
					_vis_v[k] = true
	for h2 in n.get_children():
		_franja_mallas(h2, fr)


## Distancia en planta al modelo más cercano de la franja del vuelo (INF si no hay en BUSCA_U).
func _dist_vuelo(p: Vector3) -> float:
	var k0: Vector2i = _fina(p)
	var r: int = int(ceil(BUSCA_U / CELDA))
	var mejor: float = INF
	for dz in range(-r, r + 1):
		for dx in range(-r, r + 1):
			var k := k0 + Vector2i(dx, dz)
			if _vis_v.has(k):
				var d: float = Vector2((k.x + 0.5) * CELDA - p.x, (k.y + 0.5) * CELDA - p.z).length()
				mejor = minf(mejor, d)
	return mejor


## ¿Está el punto bien dentro (≥ 0,2 u) de un modelo de la franja?
func _dentro_vuelo(p: Vector3) -> bool:
	var k0: Vector2i = _fina(p)
	for dz in range(-2, 3):
		for dx in range(-2, 3):
			if not _vis_v.has(k0 + Vector2i(dx, dz)):
				return false
	return true


## Un disparo en seco: {p, causa, motivo, radio, rebotes: [[punto, motivo]], atraviesa: punto o INF}.
func _disparo_v(h: Hechizo, origen: Vector3, dir: Vector3) -> Dictionary:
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
	var atraviesa: Vector3 = Vector3.INF
	while v.activo and not v.volviendo and pasos < 900:
		var antes: Vector3 = v.p
		v.paso(DT)
		pasos += 1
		if atraviesa == Vector3.INF and v.activo:
			var tramo: float = antes.distance_to(v.p)
			var k: int = maxi(1, int(ceil(tramo / 0.1)))
			for i in range(1, k + 1):
				var q: Vector3 = antes.lerp(v.p, float(i) / k)
				if _dentro_vuelo(q):
					atraviesa = q
					break
	var causa: String = String(v.prevision["causa"])
	var res: Dictionary = {"p": v.p, "causa": causa, "motivo": v.motivo_choque if v.motivo_choque != "" else causa, "radio": v._radio_u, "y0": y0,
		"rebotes": v.rebotes_vistos.duplicate(), "atraviesa": atraviesa}
	v.free()
	return res


func _medir_forma(mapa: String, h: Hechizo, rotulo: String) -> Array:
	var lado: int = int(maqueta.get("_lado"))
	var cas: float = Terreno3D.casilla
	var origenes: Array = []
	for y in range(0, lado, _paso):
		for x in range(0, lado, _paso):
			var c := Vector2i(x, y)
			if not Terreno3D.en_mapa(c) or Terreno3D.es_vacio(c) or Terreno3D.es_agua(c) or Terreno3D.celda_solida(c, 0) or Terreno3D.bloqueada(c) or _sala_oculta(c):
				continue
			origenes.append(c)
	if origenes.is_empty():
		return []
	# La franja del vuelo: la altura a la que sale y su radio (un disparo de prueba).
	var c_prueba: Vector2i = origenes[0]
	var prueba: Dictionary = _disparo_v(h, Terreno3D.centro_de(c_prueba, Terreno3D.y_pies(c_prueba)), Vector3.RIGHT) if not h.haz else {}
	var alto: float = (float(prueba["y0"]) - Terreno3D.y_pies(c_prueba)) if not prueba.is_empty() else (h.altura_salida + h.elevacion) * cas
	var radio: float = float(prueba.get("radio", 0.0))
	origenes.sort_custom(func(a, b): return Terreno3D.y_pies(a) < Terreno3D.y_pies(b))
	var filas: Array = []
	var por_motivo: Dictionary = {}               ## motivo -> {n, fantasmas, assets: {asset: n}, ejemplo}
	var disparos: int = 0
	var choques: int = 0
	var atraviesan: Dictionary = {}
	var terreno_n: Dictionary = {}                ## choques que paró el propio terreno (borde del mundo, relieve): no son fantasmas, se cuentan aparte
	for c0 in origenes:
		var origen: Vector3 = Terreno3D.centro_de(c0 as Vector2i, Terreno3D.y_pies(c0 as Vector2i))
		var y_vuelo: float = origen.y + alto
		_planta_franja(maxf(y_vuelo - radio - MARGEN_FRANJA_U, origen.y + 0.12), y_vuelo + radio + MARGEN_FRANJA_U)
		for k in range(DIRECCIONES):
			var ang: float = TAU * float(k) / DIRECCIONES + 0.07     # un poco girado: que ninguna dirección vaya justo por la raya entre casillas
			var dir := Vector3(cos(ang), 0.0, sin(ang))
			disparos += 1
			var puntos: Array = []                 ## [punto, motivo, tipo]
			if h.haz:
				var pv: Dictionary = HechizoVivo.prever(h, lanzador, origen, dir)
				var cam: Array = pv.get("caminos", [])
				if cam.is_empty() or (cam[0] as PackedVector3Array).size() < 2:
					continue
				var punta: Vector3 = (cam[0] as PackedVector3Array)[1]
				if Vector2(punta.x - origen.x, punta.z - origen.z).length() < h.alcance_haz * cas - 0.25:
					puntos.append([Vector3(punta.x, origen.y + alto, punta.z), _motivo_haz(punta, dir), "para"])
			else:
				var r: Dictionary = _disparo_v(h, origen, dir)
				for rb in (r["rebotes"] as Array):
					puntos.append([rb[0], String(rb[1]), "rebota"])
				if not ACEPTADOS.has(String(r["causa"])):
					puntos.append([r["p"], String(r["motivo"]), "para"])
				if r["atraviesa"] != Vector3.INF:
					var nom: String = _cerca_de(r["atraviesa"])
					atraviesan[nom] = int(atraviesan.get(nom, 0)) + 1
			for pt in puntos:
				var motivo: String = String(pt[1])
				if ACEPTADOS.has(motivo) or motivo.begins_with("golpe_radio:") and _es_enemigo(motivo):
					continue
				choques += 1
				var q: Vector3 = pt[0]
				var d: float = _dist_vuelo(q)
				var fantasma: bool = d > radio + HOLGURA_U
				if fantasma:
					var terreno: String = _terreno_cerca(q, radio + HOLGURA_U + 0.1)
					if terreno != "":
						fantasma = false                       # lo para el propio terreno (el límite del mundo o un escalón del relieve), que no es una pieza con modelo
						terreno_n[terreno] = int(terreno_n.get(terreno, 0)) + 1
				if fantasma and _dist_modelo(q, BUSCA_U, 0.0) <= radio + HOLGURA_U:
					motivo = "(objeto fuera de la franja) " + motivo      # hay modelo ahí, pero no a la altura del vuelo: un objeto bajo o una copa alta
				var clave: String = motivo.get_slice(":", 0) + ("" if not motivo.contains(":") else ":" + motivo.get_slice(":", 1)) + (" (rebote)" if pt[2] == "rebota" else "")
				if not por_motivo.has(clave):
					por_motivo[clave] = {"n": 0, "fantasmas": 0, "assets": {}, "ejemplo": ""}
				var m: Dictionary = por_motivo[clave]
				m["n"] = int(m["n"]) + 1
				if fantasma:
					m["fantasmas"] = int(m["fantasmas"]) + 1
					var asset: String = _cerca_de(q)
					(m["assets"] as Dictionary)[asset] = int((m["assets"] as Dictionary).get(asset, 0)) + 1
					var cq: Vector2i = Terreno3D.celda_de(q)
					if String(m["ejemplo"]) == "":
						m["ejemplo"] = "desde (%d,%d) hacia %d° → (%.1f, %.1f) casilla (%d,%d) «%s»" % [(c0 as Vector2i).x, (c0 as Vector2i).y, int(rad_to_deg(ang)), q.x, q.z, cq.x, cq.y, Terreno3D.letra_de(cq)]
					filas.append([rotulo, clave, (c0 as Vector2i).x, (c0 as Vector2i).y, int(rad_to_deg(ang)), q.x, q.z, cq.x, cq.y, d, asset])
	var n_f: int = 0
	for m in por_motivo.values():
		n_f += int((m as Dictionary)["fantasmas"])
	_total_fantasmas += n_f
	print("")
	print("      %s · %s: %d disparos, %d choques contra algo, %d FANTASMA (%.0f %%) · vuela a %.2f u, radio %.2f u" % [mapa, rotulo, disparos, choques, n_f,
		100.0 * n_f / maxf(choques, 1), alto, radio])
	_resumen.append("%-28s %-22s choques %5d  fantasmas %5d (%3.0f %%)" % [mapa, rotulo, choques, n_f, 100.0 * n_f / maxf(choques, 1)])
	if not terreno_n.is_empty():
		print("      aparte, los que paró el terreno y no cuentan como fantasma: %s" % str(terreno_n))
	var claves: Array = por_motivo.keys()
	claves.sort_custom(func(a, b): return int(por_motivo[a]["fantasmas"]) > int(por_motivo[b]["fantasmas"]))
	for cl in claves:
		var m: Dictionary = por_motivo[cl]
		var assets: Array = (m["assets"] as Dictionary).keys()
		assets.sort_custom(func(a, b): return int(m["assets"][a]) > int(m["assets"][b]))
		var top: PackedStringArray = []
		for a in assets.slice(0, 5):
			top.append("%s ×%d" % [a, int(m["assets"][a])])
		print("        %-40s %5d choques  %5d fantasma  %s" % [String(cl).left(40), int(m["n"]), int(m["fantasmas"]), ", ".join(top)])
		if String(m["ejemplo"]) != "":
			print("            ej.: %s" % m["ejemplo"])
		if int(m["fantasmas"]) > 0:
			_ok("%s · %s · %s: sin choques con aire" % [mapa, rotulo, cl], false, "%d de %d" % [int(m["fantasmas"]), int(m["n"])])
	if not atraviesan.is_empty():
		var noms: Array = atraviesan.keys()
		noms.sort_custom(func(a, b): return int(atraviesan[a]) > int(atraviesan[b]))
		var txt: PackedStringArray = []
		for a in noms.slice(0, 8):
			txt.append("%s ×%d" % [a, int(atraviesan[a])])
		print("        atraviesa un modelo macizo (no es fantasma; para mirar): %s" % ", ".join(txt))
	return filas


## 22/12/2026 · ¿Pararon al hechizo, que acaba en `q`, el borde del mundo o el relieve y no un objeto? Mira las casillas de alrededor: una que no está en el mapa o es vacío («borde del
## mundo»: donde acaba lo pintado, que la jugadora tampoco cruza) o con `altura_en ≥ 1` y sin cuerpo («relieve del terreno»: un escalón o acantilado, que es el propio suelo y no
## una pieza) a `margen` o menos de `q`. Solo cuentan las casillas libres de cuerpos: lo que bloquea un objeto lo mide el resto de la prueba.
func _terreno_cerca(q: Vector3, margen: float) -> String:
	var cq: Vector2i = Terreno3D.celda_de(q)
	var med: float = Terreno3D.casilla * 0.5
	var mejor: String = ""
	for dz in range(-1, 2):
		for dx in range(-1, 2):
			if dx == 0 and dz == 0:
				continue
			var n: Vector2i = cq + Vector2i(dx, dz)
			var tipo: String = ""
			if not Terreno3D.en_mapa(n) or Terreno3D.es_vacio(n):
				tipo = "borde del mundo"
			elif Terreno3D.altura_en(n) >= 1 and not Terreno3D.bloqueada(n):
				tipo = "relieve del terreno"
			if tipo == "":
				continue
			var cen: Vector3 = Terreno3D.centro_de(n, 0.0)
			var ex: float = maxf(absf(q.x - cen.x) - med, 0.0)
			var ez: float = maxf(absf(q.z - cen.z) - med, 0.0)
			if Vector2(ex, ez).length() <= margen:
				if tipo == "borde del mundo":
					return tipo
				mejor = tipo
	return mejor


func _es_enemigo(motivo: String) -> bool:
	var nom: String = motivo.get_slice(":", 1)
	return ClassDB.class_exists(nom) == false and (nom.contains("Goblin") or nom.contains("Combate") or nom.contains("Enemigo") or nom.contains("Jabali") or nom.contains("Canouro"))


## Qué paró al haz: la casilla que hay justo después de su punta.
func _motivo_haz(punta: Vector3, dir: Vector3) -> String:
	var c: Vector2i = Terreno3D.celda_de(punta)
	var s: float = 0.0
	while Terreno3D.celda_de(punta + dir * s) == c and s < Terreno3D.casilla:
		s += 0.05
	var cn: Vector2i = Terreno3D.celda_de(punta + dir * s)
	var c_sol: Vector2i = cn if Terreno3D.celda_solida(cn, 0) else c
	if not Terreno3D.en_mapa(c_sol):
		return "fuera_mapa"
	if not Terreno3D.celda_solida(c_sol, 0):
		return "haz_objeto"
	if Terreno3D.cubre_hielo(c_sol):
		return "haz_hielo"
	if not Terreno3D.bloqueada(c_sol):
		return "haz_altura"
	if Terreno3D.letra_de(c_sol) == "#" and not HechizoVivo.forma_conocida(c_sol):
		return "haz_pared_terreno"
	if not HechizoVivo.forma_conocida(c_sol):
		return "haz_casilla_sin_forma"
	return "haz_casilla"


func _volcar_fantasmas(mapa: String, filas: Array) -> void:
	DirAccess.make_dir_recursive_absolute("user://fantasmas_hechizos")
	var ruta: String = "user://fantasmas_hechizos/%s.csv" % mapa
	var fa: FileAccess = FileAccess.open(ruta, FileAccess.WRITE)
	if fa == null:
		return
	fa.store_line("forma;motivo;desde_x;desde_y;angulo;x;z;cx;cy;dist_modelo;asset")
	for f in filas:
		fa.store_line("%s;%s;%d;%d;%d;%.2f;%.2f;%d;%d;%.2f;%s" % f)
	fa.close()
	print("      fantasmas: %s" % ProjectSettings.globalize_path(ruta))
