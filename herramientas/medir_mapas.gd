extends SceneTree
## MEDIDOR DE MAPAS (04/12/2026). Saca de cada mapa del generador (herramientas/generador_mapas/generador_mazmorra.gd) las MISMAS métricas con que se midieron las
## mazmorras de Zelda (VGLC) y los santuarios de BotW/TotK (docs/REFERENCIAS_PUZLE_COMBATE_2026-12-04.md, §2, §3, §5, §7, §9) y marca cada una como OK / BAJO / ALTO
## frente a un rango de referencia (EXTERIOR si `algoritmo` == "bosque", MAZMORRA en los demás).
##   godot --headless --path . --script res://herramientas/medir_mapas.gd -- [mapas=BosqueGen01,BosqueGen02] [semillas=N] [salida=output/medidor_mapas]
##   · sin `mapas=`: todos los mapas de mundo/datos_nivel/mapas/*.txt con línea `; generador` (menos los `_copia_`).
##   · `detalle`: imprime también cada sala (rol, clase, enemigos, puzle, vecinos).
##   · `semillas=N`: modo «rango expresivo» (Smith y Whitehead 2010): cada mapa se regenera con SUS parámetros y semilla = 1..N (sin retoques, puzles a mano, movidos,
##     añadidos ni apariciones: solo los parámetros) y se da la distribución de cada métrica y el % de semillas dentro del rango.
## Escribe <salida>/medidas.tsv (una fila por mapa, o por mapa y semilla) y <salida>/resumen.md.
## El grafo de salas sale de la CUADRÍCULA (vale para cualquier algoritmo): una casilla es andable si no es muro ('#'), ni agua sin puente ('~'); el precipicio (' ') cuenta
## como andable (el puente de tierra lo cruza) y las puertas/barreras se ignoran para las distancias, como en VGLC. Las salas «grande» (de muestrario) quedan en el grafo
## pero fuera de todos los porcentajes. Lo que se añadió a mano ya va dentro de `objetos` (con la marca `anadido`), así que no se cuenta dos veces.

const Generador = preload("res://herramientas/generador_mapas/generador_mazmorra.gd")
const Exportador = preload("res://herramientas/generador_mapas/exportador_mapa.gd")
const CARPETA_MAPAS: String = "res://mundo/datos_nivel/mapas/"
const SALIDA_DEFECTO: String = "output/medidor_mapas"
const VECINOS_4: Array = [Vector2i(0, -1), Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0)]

## RANGOS DE REFERENCIA: clave de métrica → [mín, máx, fuente]. Los porcentajes van de 0 a 100.
const RANGOS_EXTERIOR: Dictionary = {
	# Santuarios de BotW (120) y TotK (152), recuento de listas completas [medido]: puzle 59 % / 52 %, combate 17 % / 14,5 %. Rango = de uno a otro con el margen del redondeo.
	"pct_puzle_mixta": [50.0, 60.0, "BotW 59 %, TotK 52 % (santuarios de puzle)"],
	"pct_combate_mixta": [14.0, 20.0, "BotW 17 %, TotK 14,5 % (santuarios de combate)"],
}
const RANGOS_MAZMORRA: Dictionary = {
	# VGLC, 38 mazmorras de Zelda NES / A Link to the Past / Link's Awakening [medido], §2.1 y §3 del documento.
	"pct_con_enemigos": [39.0, 62.0, "VGLC: LA 39 %, ALttP 53 %, NES 62 %"],
	"pct_mixta": [20.0, 33.0, "VGLC: 20-33 %"],
	"pct_puzle": [10.0, 23.0, "VGLC solo puzle: 10-23 %"],
	"pct_vacia": [10.0, 14.0, "VGLC vacías/de paso: 10-14 %"],
	"pct_premio": [8.0, 15.0, "VGLC solo premio: 8-15 %"],
	"pct_especial": [7.0, 10.0, "VGLC entrada/jefe/meta: 7-10 %"],
	"pct_camino": [35.0, 50.0, "VGLC camino más corto entrada-meta: 35-50 % de las salas"],
	# VGLC da 3,0-4,3 bucles de media en mazmorras de 25-40 salas; en mapas más pequeños no hay tantos: se usa 2-5 de rango amplio.
	"bucles": [2.0, 5.0, "VGLC 3,0-4,3 (25-40 salas); rango amplio 2-5"],
	"ratio_cerrojo_llave": [1.5, 2.5, "VGLC: ~2 puertas de limpiar sala por cada puerta de llave (7,6-10 frente a 4-5,2)"],
	"pos_jefe": [0.83, 0.97, "VGLC posición del jefe 0,83-0,97"],
}
const RANGOS_COMUNES: Dictionary = {
	"enemigos_por_sala": [1.0, 3.0, "Gutierrez y Schrum 2020: 1-3 enemigos por sala de combate (media)"],
	"pct_arqueros": [25.0, 35.0, "Hades: ~25 % de los tipos del Tártaro son a distancia"],
}

## DENSIDAD / VISIBILIDAD (Pablo, 04/12: «se camina mucho sin nada en pantalla, no como en Zelda»). Cuánto de lo que hay en el mapa entra en cámara al recorrerlo.
const ZOOM_DEFECTO: float = 6.0            ## tamaño ortogonal de la cámara (presentacion/prueba_test2.gd, ZOOM_INICIAL); se cambia con `zoom=`
const ASPECTO: float = 16.0 / 9.0
const INCLINACION_GRADOS: float = 45.0     ## inclinación de la cámara (presentacion/prueba_test2.gd)
const LADO_CASILLA: float = 2.3            ## unidades por casilla (generador_mazmorra.gd, LADO_CASILLA ~línea 3912)
const VEL_CORRER: float = 3.0              ## u/s (jugador_3d.gd, _vel_correr) → 1,30 casillas/s
const VEL_ANDAR: float = 1.6               ## u/s al paso → 0,70 casillas/s (solo informativo)
## Puntos de interés = objetos y piezas que NO son decorado. Lo que sea escenario puro va aquí (se ve el histograma de tipos al final del resumen para revisarlo).
## Fuera: marcadores (inicio, entrada), huella de la cabaña (`cabana`: 9 casillas por casa; la casa en sí es la pieza `decorado`, que SÍ cuenta como hito), datos sin nodo
## visible (nivel, cuenca, manantial) y el muestrario de assets. Dentro, todo lo demás: enemigos, cofres, jarrones, braseros, barriles, placas, pulsadores, trampas, rocas
## empujables, salidas, NPCs, campamento y las piezas y letras («catalogo») de los puzles. Los árboles, setos, hierba y rótulos no llegan a `objetos` ni a `lineas`.
const DECORACION: Array = ["inicio", "entrada", "cabana", "nivel", "cuenca", "manantial", "muestrario"]
## Rangos de referencia de densidad: aún sin investigar. Mismo formato que los demás ({clave: [mín, máx, fuente]}); las claves de recorrido se aplican a `cam_` y `rec_`.
const REF_DENSIDAD: Dictionary = {
	# VGLC Zelda NES: el 88-93 % de las salas de una mazmorra tiene contenido y no hay pasillos entre salas. Objetivo ≤ 10 %.
	"pct_ciego": [0.0, 20.0, "VGLC Zelda NES: 88-93 % de salas con contenido, sin pasillos (objetivo ≤ 10 %)"],
	# ≈ 2 pantallas de Zelda: cruzar una pantalla NES/ALttP/LA lleva 2-3 s (Link 1,5 px/fotograma, 256×176 px); la nuestra, 3,6 × 2,8 s corriendo.
	"tramo_ciego_max_s": [0.0, 6.0, "≈ 2 pantallas de Zelda (2-3 s por pantalla)"],
	"seg_por_pdi_nuevo": [2.0, 6.0, "estimación: un elemento nuevo por pantalla"],
	# Estimación: las mazmorras de Zelda van de puerta a puerta, sin conectores.
	"pasillo_medio_s": [0.0, 3.0, "estimación: Zelda es de puerta a puerta"],
}
const CLAVES_RECORRIDO: Array = ["pct_ciego", "tramo_ciego_max", "tramo_ciego_max_s", "seg_por_pdi_nuevo", "long", "long_s", "pdi_vistos"]

var zoom: float = ZOOM_DEFECTO
var vista_ancho: float = 0.0
var vista_fondo: float = 0.0
var _hist: Dictionary = {}                 ## tipo de objeto/pieza → {n, objeto, pieza} de todo lo medido

## Columnas de medidas.tsv y orden del resumen. Las listas van unidas con «;».
const COLUMNAS: Array = ["salas", "n_especial", "n_mixta", "n_puzle", "n_combate", "n_premio", "n_vacia",
	"pct_especial", "pct_mixta", "pct_puzle", "pct_combate", "pct_premio", "pct_vacia", "pct_con_enemigos", "pct_puzle_mixta", "pct_combate_mixta",
	"enemigos", "enemigos_por_sala", "enemigos_max_sala", "pct_arqueros",
	"camino_critico", "pct_camino", "bucles", "puertas_llave", "puertas_cerrojo", "ratio_cerrojo_llave", "barreras", "barreras_puerta", "barreras_puente", "precipicios",
	"pos_campamentos", "pos_tesoro", "pos_jefe", "pos_puzles", "curva_tension", "tension_max", "pos_tension_max", "picos_sin_calma", "errores", "avisos",
	"bucles_zonas", "pantalla_ancho_s", "pantalla_fondo_s", "suelo", "pdi", "pdi_por_100", "pdi_por_100_salas", "pdi_por_100_fuera", "pct_suelo_en_salas", "pasillo_medio", "pasillo_medio_s", "pasillo_max", "pasillo_max_s",
	"cam_long", "cam_long_s", "cam_pct_ciego", "cam_tramo_ciego_max", "cam_tramo_ciego_max_s", "cam_tramo_ciego_pantallas", "cam_pdi_vistos", "cam_seg_por_pdi_nuevo",
	"rec_long", "rec_long_s", "rec_pct_ciego", "rec_tramo_ciego_max", "rec_tramo_ciego_max_s", "rec_tramo_ciego_pantallas", "rec_pdi_vistos", "rec_seg_por_pdi_nuevo"]
const ENTEROS: Array = ["salas", "n_especial", "n_mixta", "n_puzle", "n_combate", "n_premio", "n_vacia", "enemigos", "enemigos_max_sala", "camino_critico", "bucles",
	"puertas_llave", "puertas_cerrojo", "barreras", "barreras_puerta", "barreras_puente", "precipicios", "picos_sin_calma", "errores", "avisos",
	"bucles_zonas", "suelo", "pdi", "cam_long", "cam_tramo_ciego_max", "cam_pdi_vistos", "rec_long", "rec_tramo_ciego_max", "rec_pdi_vistos"]
const LISTAS: Array = ["pos_campamentos", "pos_tesoro", "pos_puzles", "curva_tension"]


func _initialize() -> void:
	var nombres: Array = []
	var n_semillas: int = 0
	var salida: String = SALIDA_DEFECTO
	for a in OS.get_cmdline_user_args():
		if a.begins_with("mapas="):
			for n in a.substr(6).split(",", false):
				nombres.append(String(n).strip_edges())
		elif a.begins_with("semillas="):
			n_semillas = maxi(0, a.substr(9).to_int())
		elif a.begins_with("zoom="):
			zoom = maxf(0.5, a.substr(5).to_float())
		elif a.begins_with("salida="):
			salida = a.substr(7)
	vista_ancho = zoom * ASPECTO / LADO_CASILLA
	vista_fondo = zoom / sin(deg_to_rad(INCLINACION_GRADOS)) / LADO_CASILLA
	if nombres.is_empty():
		nombres = _mapas_con_generador()
	print("Medidor de mapas: %d mapas%s; zoom %.1f → vista %.2f × %.2f casillas, correr %.2f casillas/s" % [nombres.size(), (", %d semillas por mapa" % n_semillas) if n_semillas > 0 else "", zoom, vista_ancho, vista_fondo, VEL_CORRER / LADO_CASILLA])
	var filas_tsv: Array = []         # cada una: {mapa, semilla, medidas}
	var md: PackedStringArray = PackedStringArray()
	md.append("# Medidor de mapas\n")
	md.append("Generado por `herramientas/medir_mapas.gd` (%s). Rangos: ver las constantes del script (VGLC, BotW/TotK, Hades, Gutierrez y Schrum).\n" % Time.get_datetime_string_from_system())
	for nombre in nombres:
		var texto: String = FileAccess.get_file_as_string(Exportador.ruta_mapa(nombre))
		if texto == "":
			print("  [!] %s: no existe el mapa" % nombre)
			md.append("## %s\n\nNo existe el mapa.\n" % nombre)
			continue
		var par: Dictionary = Exportador._tipar(Exportador.parametros_de(texto))
		if par.is_empty():
			print("  [!] %s: sin línea `; generador`" % nombre)
			md.append("## %s\n\nSin línea `; generador`.\n" % nombre)
			continue
		var conjunto: String = "EXTERIOR" if String(par.get("algoritmo", "")) == "bosque" else "MAZMORRA"
		if n_semillas <= 0:
			var gen: RefCounted = Generador.new()
			var m: Dictionary = gen.generar(par, Exportador.retoques_de(texto), Exportador.enlaces_de(texto), Exportador.puzles_de(texto), Exportador.movidos_de(texto),
				Exportador.anadidos_de(texto), Exportador.apariciones_de(texto))
			var med: Dictionary = medir(m, gen)
			filas_tsv.append({"mapa": nombre, "semilla": int(par.get("semilla", 0)), "conjunto": conjunto, "medidas": med})
			var t: String = _tabla_mapa(nombre, conjunto, med, par)
			if OS.get_cmdline_user_args().has("detalle"):
				print("  detalle de %s (inicio %s):
%s" % [nombre, str(m["inicio"]), String(med["_detalle"])])
			print(t)
			md.append(t)
		else:
			var todas: Array = []
			for s in range(1, n_semillas + 1):
				var p2: Dictionary = par.duplicate()
				p2["semilla"] = s
				var gen2: RefCounted = Generador.new()
				var m2: Dictionary = gen2.generar(p2)
				var med2: Dictionary = medir(m2, gen2)
				todas.append(med2)
				filas_tsv.append({"mapa": nombre, "semilla": s, "conjunto": conjunto, "medidas": med2})
			var t2: String = _tabla_distribucion(nombre, conjunto, todas, par)
			print(t2)
			md.append(t2)
	var h: String = _texto_histograma()
	print(h)
	md.append(h)
	var dir_abs: String = ProjectSettings.globalize_path("res://" + salida) if not salida.is_absolute_path() else salida
	DirAccess.make_dir_recursive_absolute(dir_abs)
	_escribir(dir_abs.path_join("medidas.tsv"), _tsv(filas_tsv))
	_escribir(dir_abs.path_join("resumen.md"), "\n".join(md))
	print("Escrito %s (medidas.tsv y resumen.md)" % dir_abs)
	quit()


func _escribir(ruta: String, texto: String) -> void:
	var f: FileAccess = FileAccess.open(ruta, FileAccess.WRITE)
	if f == null:
		push_error("No se puede escribir " + ruta)
		return
	f.store_string(texto)
	f.close()


## Los mapas con línea `; generador`, sin las copias de seguridad.
func _mapas_con_generador() -> Array:
	var res: Array = []
	var d: DirAccess = DirAccess.open(CARPETA_MAPAS)
	if d == null:
		return res
	var ficheros: Array = Array(d.get_files())
	ficheros.sort()
	for f in ficheros:
		var nombre: String = String(f)
		if not nombre.ends_with(".txt") or nombre.contains("_copia_"):
			continue
		var texto: String = FileAccess.get_file_as_string(CARPETA_MAPAS + nombre)
		for l in texto.split("\n"):
			if String(l).begins_with("; generador "):
				res.append(nombre.get_basename())
				break
	return res


# ---------------------------------------------------------------------------------------------------------------------
#  Medición de un mapa
# ---------------------------------------------------------------------------------------------------------------------

func _es_enemigo(tipo: String) -> bool:
	return Generador.ENEMIGOS.has(tipo) or Generador.TIPOS_ENEMIGO.has(tipo)


func _pct(n: int, total: int) -> float:
	return 100.0 * n / float(total) if total > 0 else 0.0


## `m` = el resultado de generar(); `gen` = la instancia (para el detalle de las barreras). Devuelve clave → valor (null si no aplica).
func medir(m: Dictionary, gen: RefCounted) -> Dictionary:
	var r: Dictionary = {}
	var filas: PackedStringArray = m["filas"]
	var cruz: Dictionary = {}
	for c in m["cruzables"]:
		cruz[c] = true
	var salas: Array = m["salas"]
	salas = salas.duplicate()
	salas.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["id"]) < int(b["id"]))
	var por_id: Dictionary = {}
	var sala_de: Dictionary = {}                  # casilla andable → id de sala (gana el id menor)
	var celdas_de: Dictionary = {}                # id → casillas
	for s in salas:
		por_id[int(s["id"])] = s
		celdas_de[int(s["id"])] = []
		var rc: Rect2i = s["rect"]
		for y in range(rc.position.y, rc.end.y):
			for x in range(rc.position.x, rc.end.x):
				var c: Vector2i = Vector2i(x, y)
				if _andable(filas, cruz, c) and not sala_de.has(c):
					sala_de[c] = int(s["id"])
					celdas_de[int(s["id"])].append(c)
	# Grafo
	var vecinos: Dictionary = {}
	var tramos: Dictionary = {}                   # pareja de salas vecinas → casillas fuera de ambas por el camino más corto sin pisar otra sala
	for s in salas:
		vecinos[int(s["id"])] = {}
	for s in salas:
		var a: int = int(s["id"])
		var visto: Dictionary = {}               # casilla → casillas sin sala recorridas hasta ella
		var cola: Array = []
		for c in celdas_de[a]:
			visto[c] = 0
			cola.append(c)
		var k: int = 0
		while k < cola.size():
			var c: Vector2i = cola[k]
			k += 1
			for d in VECINOS_4:
				var n: Vector2i = c + d
				if visto.has(n) or not _andable(filas, cruz, n):
					continue
				var rs: int = int(sala_de.get(n, -1))
				if rs == a:
					continue
				if rs >= 0:
					(vecinos[a] as Dictionary)[rs] = true
					(vecinos[rs] as Dictionary)[a] = true
					var kp: int = mini(a, rs) * 100000 + maxi(a, rs)
					tramos[kp] = mini(int(tramos.get(kp, 1 << 30)), int(visto[c]))
					continue
				visto[n] = int(visto[c]) + 1
				cola.append(n)
	r["bucles"] = _agujeros(filas, cruz, salas) if not salas.is_empty() else null
	r["bucles_zonas"] = _bucles_zonas(filas, cruz, salas, sala_de) if not salas.is_empty() else null
	# Enemigos por sala
	var enem: Dictionary = {}               # id → n
	var arq: Dictionary = {}
	for s in salas:
		enem[int(s["id"])] = 0
		arq[int(s["id"])] = 0
	for o in m["objetos"]:
		var tipo: String = String(o["tipo"])
		if not _es_enemigo(tipo):
			continue
		var c: Vector2i = o["c"]
		var sid: int = int(sala_de.get(c, -1))
		if sid < 0:
			for s in salas:
				if (s["rect"] as Rect2i).has_point(c):
					sid = int(s["id"])
					break
		if sid >= 0:
			enem[sid] += 1
			if tipo == "arquero":
				arq[sid] += 1
	# Clases
	var puzles: Dictionary = m["puzles"]
	var n_cl: Dictionary = {"especial": 0, "mixta": 0, "puzle": 0, "combate": 0, "premio": 0, "vacia": 0}
	var clase_de: Dictionary = {}
	var n_salas: int = 0
	var tot_enem: int = 0
	var tot_arq: int = 0
	var con_enem: int = 0
	var max_enem: int = 0
	for s in salas:
		var id: int = int(s["id"])
		var rol: String = String(s["rol"])
		if rol == "grande":
			continue
		n_salas += 1
		var hay_puzle: bool = puzles.has(id) and String(puzles[id]) != Generador.CAMPAMENTO and not Generador.JEFES.has(String(puzles[id]))
		var ne: int = int(enem[id])
		var cl: String
		if ["inicio", "salida", "jefe", "cabana"].has(rol):
			cl = "especial"
		elif hay_puzle and ne > 0:
			cl = "mixta"
		elif hay_puzle:
			cl = "puzle"
		elif ne > 0 or rol == "campamento" or (puzles.has(id) and String(puzles[id]) == Generador.CAMPAMENTO):
			cl = "combate"
		elif ["tesoro", "llave"].has(rol):
			cl = "premio"
		else:
			cl = "vacia"
		clase_de[id] = cl
		n_cl[cl] += 1
		if ne > 0:
			con_enem += 1
			tot_enem += ne
			tot_arq += int(arq[id])
			max_enem = maxi(max_enem, ne)
	var det: PackedStringArray = PackedStringArray()
	for s in salas:
		var idd: int = int(s["id"])
		det.append("    sala %d rol=%s clase=%s enemigos=%d (arqueros %d) puzle=%s rect=%s vecinos=%s" % [idd, String(s["rol"]), String(clase_de.get(idd, "grande")), int(enem[idd]), int(arq[idd]),
			String(puzles.get(idd, "-")), str(s["rect"]), str((vecinos[idd] as Dictionary).keys())])
	r["_detalle"] = "
".join(det)
	r["salas"] = n_salas
	for k in n_cl:
		r["n_" + k] = n_cl[k]
		r["pct_" + k] = _pct(n_cl[k], n_salas)
	r["pct_con_enemigos"] = _pct(int(n_cl["combate"]) + int(n_cl["mixta"]), n_salas)
	r["pct_puzle_mixta"] = _pct(int(n_cl["puzle"]) + int(n_cl["mixta"]), n_salas)
	r["pct_combate_mixta"] = r["pct_con_enemigos"]
	r["enemigos"] = tot_enem
	r["enemigos_por_sala"] = tot_enem / float(con_enem) if con_enem > 0 else null
	r["enemigos_max_sala"] = max_enem
	r["pct_arqueros"] = _pct(tot_arq, tot_enem) if tot_enem > 0 else null
	# Salas de inicio / meta
	var ini: int = -1
	var ci: Vector2i = m["inicio"]
	if sala_de.has(ci):
		ini = int(sala_de[ci])
	else:
		for s in salas:
			if String(s["rol"]) == "inicio":
				ini = int(s["id"])
				break
	var dist: Dictionary = {}
	var previo: Dictionary = {}
	if ini >= 0:
		dist[ini] = 0
		var cola2: Array = [ini]
		var k2: int = 0
		while k2 < cola2.size():
			var u2: int = cola2[k2]
			k2 += 1
			var vs: Array = (vecinos[u2] as Dictionary).keys()
			vs.sort()
			for v in vs:
				if not dist.has(v):
					dist[v] = int(dist[u2]) + 1
					previo[v] = u2
					cola2.append(v)
	var meta: int = -1
	for rol_meta in ["jefe", "salida"]:
		var mejor_d: int = -1
		for s in salas:
			var id3: int = int(s["id"])
			if String(s["rol"]) == rol_meta and dist.has(id3) and int(dist[id3]) > mejor_d:
				mejor_d = int(dist[id3])
				meta = id3
		if meta >= 0:
			break
	if meta < 0:
		var mejor_d2: int = -1
		for s in salas:
			var id4: int = int(s["id"])
			if String(s["rol"]) != "grande" and dist.has(id4) and int(dist[id4]) > mejor_d2:
				mejor_d2 = int(dist[id4])
				meta = id4
	var camino: Array = []
	if meta >= 0 and ini >= 0:
		var u3: int = meta
		camino.append(u3)
		while u3 != ini:
			u3 = int(previo[u3])
			camino.append(u3)
		camino.reverse()
	r["camino_critico"] = camino.size() if not camino.is_empty() else null
	r["pct_camino"] = _pct(camino.size(), n_salas) if not camino.is_empty() else null
	# Puertas y barreras
	var pl: int = 0
	var pc: int = 0
	for p in m["puertas"]:
		match String(p["tipo"]):
			"llave":
				pl += 1
			"cerrojo":
				pc += 1
	r["puertas_llave"] = pl
	r["puertas_cerrojo"] = pc
	r["ratio_cerrojo_llave"] = pc / float(pl) if pl > 0 else null
	r["barreras"] = int(m["barreras"])
	var bp: int = 0
	var bpu: int = 0
	for b in gen.get("_barreras"):
		if String(b["tipo"]) == "puerta":
			bp += 1
		else:
			bpu += 1
	r["barreras_puerta"] = bp
	r["barreras_puente"] = bpu
	r["precipicios"] = (m["barreras_precipicio"] as Array).size()
	# Posiciones a lo largo del camino
	var d_meta: int = int(dist[meta]) if meta >= 0 and dist.has(meta) else 0
	var camp: Array = []
	var tes: Array = []
	var pzs: Array = []
	var pos_jefe: Variant = null
	for s in salas:
		var id5: int = int(s["id"])
		if not dist.has(id5) or String(s["rol"]) == "grande":
			continue
		var pos: float = int(dist[id5]) / float(d_meta) if d_meta > 0 else 0.0
		var rol5: String = String(s["rol"])
		if rol5 == "campamento" or (puzles.has(id5) and String(puzles[id5]) == Generador.CAMPAMENTO):
			camp.append(pos)
		if rol5 == "tesoro":
			tes.append(pos)
		if rol5 == "jefe" and pos_jefe == null:
			pos_jefe = pos
		if puzles.has(id5) and String(puzles[id5]) != Generador.CAMPAMENTO and not Generador.JEFES.has(String(puzles[id5])):
			pzs.append(pos)
	r["pos_campamentos"] = camp
	r["pos_tesoro"] = tes
	r["pos_jefe"] = pos_jefe
	r["pos_puzles"] = pzs
	# Curva de tensión (Sonancia): +1 sala con enemigos, −0,5 sin ellos, mínimo 0, empieza en 0.
	var curva: Array = []
	var t: float = 0.0
	var pares: int = 0
	for i in range(camino.size()):
		var id6: int = int(camino[i])
		if i > 0:
			t = t + 1.0 if int(enem.get(id6, 0)) > 0 else maxf(0.0, t - 0.5)
			if int(enem.get(id6, 0)) > 0 and int(enem.get(int(camino[i - 1]), 0)) > 0:
				pares += 1
		curva.append(t)
	r["curva_tension"] = curva
	if curva.is_empty():
		r["tension_max"] = null
		r["pos_tension_max"] = null
	else:
		var mx: float = 0.0
		var im: int = 0
		for i in range(curva.size()):
			if float(curva[i]) > mx:
				mx = float(curva[i])
				im = i
		r["tension_max"] = mx
		r["pos_tension_max"] = im / float(curva.size() - 1) if curva.size() > 1 else 0.0
	r["picos_sin_calma"] = pares
	r["errores"] = (m["errores"] as PackedStringArray).size()
	r["avisos"] = (m["avisos"] as Array).size()
	_densidad(m, r, filas, cruz, salas, sala_de, celdas_de, tramos, ini, meta)
	return r


## Puntos de interés del mapa: casilla → tipo. `objetos` ya incluye lo añadido a mano; las piezas de `lineas` (`; pieza <id> <tipo> x y …`) se suman (sin repetir casilla).
func _puntos_de_interes(m: Dictionary) -> Dictionary:
	var pdi: Dictionary = {}
	for o in m["objetos"]:
		var tipo: String = String(o["tipo"])
		_contar_tipo(tipo, true)
		if not DECORACION.has(tipo):
			pdi[o["c"]] = tipo
	for l in m["lineas"]:
		var t: PackedStringArray = String(l).substr(1).strip_edges().split(" ", false)
		if t.size() >= 5 and t[0] == "pieza" and t[3].is_valid_int() and t[4].is_valid_int():
			_contar_tipo(t[2], false)
			var c: Vector2i = Vector2i(t[3].to_int(), t[4].to_int())
			if not DECORACION.has(t[2]) and not pdi.has(c):
				pdi[c] = t[2]
	return pdi


func _contar_tipo(tipo: String, objeto: bool) -> void:
	if not _hist.has(tipo):
		_hist[tipo] = {"objeto": 0, "pieza": 0}
	_hist[tipo]["objeto" if objeto else "pieza"] += 1


## BFS por casillas andables desde `desde`: casilla → anterior.
func _bfs_celdas(filas: PackedStringArray, cruz: Dictionary, desde: Vector2i, con_dist: bool = false) -> Dictionary:
	var previo: Dictionary = {desde: desde}
	var dist: Dictionary = {desde: 0}
	var cola: Array = [desde]
	var k: int = 0
	while k < cola.size():
		var c: Vector2i = cola[k]
		k += 1
		for d in VECINOS_4:
			var n: Vector2i = c + d
			if not previo.has(n) and _andable(filas, cruz, n):
				previo[n] = c
				dist[n] = int(dist[c]) + 1
				cola.append(n)
	return {"previo": previo, "dist": dist} if con_dist else previo


func _camino_a(previo: Dictionary, desde: Vector2i, hasta: Vector2i) -> Array:
	var ruta: Array = [hasta]
	var c: Vector2i = hasta
	while c != desde:
		c = previo[c]
		ruta.append(c)
	ruta.reverse()
	return ruta


func _densidad(m: Dictionary, r: Dictionary, filas: PackedStringArray, cruz: Dictionary, salas: Array, sala_de: Dictionary, celdas_de: Dictionary, tramos: Dictionary, ini: int, meta: int) -> void:
	var pdi: Dictionary = _puntos_de_interes(m)
	var suelo: int = 0
	for y in range(filas.size()):
		for x in range(filas[y].length()):
			if _andable(filas, cruz, Vector2i(x, y)):
				suelo += 1
	var en_salas: int = sala_de.size()
	var pdi_salas: int = 0
	var pdi_por_sala: Dictionary = {}
	for c in pdi:
		if sala_de.has(c):
			pdi_salas += 1
			pdi_por_sala[sala_de[c]] = int(pdi_por_sala.get(sala_de[c], 0)) + 1
		else:
			for s in salas:
				if (s["rect"] as Rect2i).has_point(c):
					pdi_salas += 1
					pdi_por_sala[int(s["id"])] = int(pdi_por_sala.get(int(s["id"]), 0)) + 1
					break
	r["pantalla_ancho_s"] = vista_ancho / (VEL_CORRER / LADO_CASILLA)          # segundos que se tarda en cruzar la vista corriendo
	r["pantalla_fondo_s"] = vista_fondo / (VEL_CORRER / LADO_CASILLA)
	r["suelo"] = suelo
	r["pdi"] = pdi.size()
	r["pdi_por_100"] = 100.0 * pdi.size() / float(maxi(1, suelo))
	r["pdi_por_100_salas"] = 100.0 * pdi_salas / float(maxi(1, en_salas))
	r["pdi_por_100_fuera"] = 100.0 * (pdi.size() - pdi_salas) / float(maxi(1, suelo - en_salas))
	r["pct_suelo_en_salas"] = _pct(en_salas, suelo)
	var vel: float = VEL_CORRER / LADO_CASILLA
	if tramos.is_empty():
		r["pasillo_medio"] = null
		r["pasillo_medio_s"] = null
		r["pasillo_max"] = null
		r["pasillo_max_s"] = null
	else:
		var suma: float = 0.0
		var mx: int = 0
		for k in tramos:
			suma += int(tramos[k])
			mx = maxi(mx, int(tramos[k]))
		r["pasillo_medio"] = suma / tramos.size()
		r["pasillo_medio_s"] = suma / tramos.size() / vel
		r["pasillo_max"] = mx
		r["pasillo_max_s"] = mx / vel
	# Tabla por sala
	var tabla: Array = []
	for s in salas:
		var id: int = int(s["id"])
		var n_c: int = (celdas_de[id] as Array).size()
		tabla.append({"id": id, "rol": String(s["rol"]), "pdi": int(pdi_por_sala.get(id, 0)), "celdas": n_c, "por_100": 100.0 * int(pdi_por_sala.get(id, 0)) / float(maxi(1, n_c)),
			"pantallas": n_c / (vista_ancho * vista_fondo)})
	r["_tabla_salas"] = tabla
	# Recorridos
	var ci: Vector2i = m["inicio"]
	var cam: Array = []
	var rec: Array = []
	if _andable(filas, cruz, ci):
		var previo: Dictionary = _bfs_celdas(filas, cruz, ci)
		if meta >= 0:
			var mejor: Vector2i = Vector2i(-1, -1)
			var md: int = 1 << 30
			for c in celdas_de[meta]:
				if previo.has(c):
					var l: int = _camino_a(previo, ci, c).size()
					if l < md:
						md = l
						mejor = c
			if mejor.x >= 0:
				cam = _camino_a(previo, ci, mejor)
		# Recorrido: vecino más cercano por todas las salas (menos «grande»), en distancia de casillas.
		var pend: Array = []
		for s in salas:
			if String(s["rol"]) != "grande" and int(s["id"]) != ini:
				pend.append(int(s["id"]))
		var aqui: Vector2i = ci
		rec.append(ci)
		var salas_vistas: Dictionary = {ini: true}
		while not pend.is_empty():
			var pv: Dictionary = _bfs_celdas(filas, cruz, aqui, true)
			var dist: Dictionary = pv["dist"]
			var mejor_id: int = -1
			var mejor_c: Vector2i = Vector2i(-1, -1)
			var mejor_l: int = 1 << 30
			for sid in pend:
				for c in celdas_de[sid]:
					if dist.has(c) and int(dist[c]) < mejor_l:
						mejor_l = int(dist[c])
						mejor_c = c
						mejor_id = sid
			if mejor_id < 0:
				break                      # el resto no se alcanza
			var tramo: Array = _camino_a(pv["previo"], aqui, mejor_c)
			rec.append_array(tramo.slice(1))
			aqui = mejor_c
			pend.erase(mejor_id)
			for sid in pend.duplicate():       # las salas que se cruzan de camino también quedan visitadas
				for c in tramo:
					if sala_de.get(c, -1) == sid:
						pend.erase(sid)
						break
	_simular(r, "cam_", cam, pdi, vel)
	_simular(r, "rec_", rec, pdi, vel)


## Recorre `ruta` (una casilla por paso) con la vista centrada en la jugadora.
func _simular(r: Dictionary, pre: String, ruta: Array, pdi: Dictionary, vel: float) -> void:
	var claves: Array = ["long", "long_s", "pct_ciego", "tramo_ciego_max", "tramo_ciego_max_s", "tramo_ciego_pantallas", "pdi_vistos", "seg_por_pdi_nuevo"]
	if ruta.is_empty():
		for k in claves:
			r[pre + k] = null
		return
	var vistos: Dictionary = {}
	var ciegos: int = 0
	var racha: int = 0
	var racha_max: int = 0
	var mx: float = vista_ancho * 0.5
	var my: float = vista_fondo * 0.5
	for c in ruta:
		var cx: float = c.x + 0.5
		var cy: float = c.y + 0.5
		var visto_ahora: bool = false
		for y in range(int(floor(cy - my)), int(floor(cy + my)) + 1):
			for x in range(int(floor(cx - mx)), int(floor(cx + mx)) + 1):
				var q: Vector2i = Vector2i(x, y)
				if pdi.has(q) and absf(x + 0.5 - cx) <= mx and absf(y + 0.5 - cy) <= my:
					visto_ahora = true
					vistos[q] = true
		if visto_ahora:
			racha = 0
		else:
			ciegos += 1
			racha += 1
			racha_max = maxi(racha_max, racha)
	r[pre + "long"] = ruta.size() - 1
	r[pre + "long_s"] = (ruta.size() - 1) / vel
	r[pre + "pct_ciego"] = _pct(ciegos, ruta.size())
	r[pre + "tramo_ciego_max"] = racha_max
	r[pre + "tramo_ciego_max_s"] = racha_max / vel
	r[pre + "tramo_ciego_pantallas"] = racha_max / ((vista_ancho + vista_fondo) * 0.5)      # casillas / lado medio de la vista
	r[pre + "pdi_vistos"] = vistos.size()
	r[pre + "seg_por_pdi_nuevo"] = ((ruta.size() - 1) / vel) / vistos.size() if vistos.size() > 0 else null


func _texto_histograma() -> String:
	var tipos: Array = _hist.keys()
	tipos.sort_custom(func(a: String, b: String) -> bool: return int(_hist[a]["objeto"]) + int(_hist[a]["pieza"]) > int(_hist[b]["objeto"]) + int(_hist[b]["pieza"]))
	var s: PackedStringArray = PackedStringArray()
	s.append("## Tipos de objeto / pieza encontrados (todo lo medido)\n")
	s.append("«PdI» = cuenta como punto de interés; «decorado» = en la constante DECORACION.\n")
	s.append("| tipo | en objetos | en piezas | clasificación |")
	s.append("|---|---|---|---|")
	for t in tipos:
		s.append("| %s | %d | %d | %s |" % [t, int(_hist[t]["objeto"]), int(_hist[t]["pieza"]), "decorado" if DECORACION.has(t) else "PdI"])
	s.append("")
	return "\n".join(s)


## BUCLES = agujeros por los que se puede dar la vuelta: componentes (8-conexos) de casillas NO andables (muro, agua sin puente) que no tocan el borde del mapa, tienen
## al menos 4 casillas y no están enteras dentro de un rectángulo de sala (un árbol o un brasero dentro de un claro no es un bucle).
func _agujeros(filas: PackedStringArray, cruz: Dictionary, salas: Array) -> int:
	var visto: Dictionary = {}
	var n: int = 0
	var alto: int = filas.size()
	for y in range(alto):
		for x in range(filas[y].length()):
			var c0: Vector2i = Vector2i(x, y)
			if visto.has(c0) or _andable(filas, cruz, c0):
				continue
			var cola: Array = [c0]
			visto[c0] = true
			var k: int = 0
			var toca_borde: bool = false
			var todo_en_sala: bool = true
			while k < cola.size():
				var c: Vector2i = cola[k]
				k += 1
				if c.x <= 0 or c.y <= 0 or c.y >= alto - 1 or c.x >= filas[c.y].length() - 1:
					toca_borde = true
				if todo_en_sala:
					var dentro: bool = false
					for sl in salas:
						if (sl["rect"] as Rect2i).has_point(c):
							dentro = true
							break
					todo_en_sala = dentro
				for dy in range(-1, 2):
					for dx in range(-1, 2):
						var v: Vector2i = c + Vector2i(dx, dy)
						if (dx != 0 or dy != 0) and not visto.has(v) and v.y >= 0 and v.y < alto and v.x >= 0 and v.x < filas[v.y].length() and not _andable(filas, cruz, v):
							visto[v] = true
							cola.append(v)
			if not toca_borde and not todo_en_sala and cola.size() >= 4:
				n += 1
	return n


## E − V + C del grafo de salas y «zonas de paso» (componentes 4-conexos de casillas andables sin sala): un cruce entre 3 salas es un nodo, no un triángulo.
## En cuevas y bosques abiertos una sola zona suele tocar casi todas las salas y este valor se queda cerca de 0: por eso `bucles` usa los agujeros.
func _bucles_zonas(filas: PackedStringArray, cruz: Dictionary, salas: Array, sala_de: Dictionary) -> int:
	var zona_de: Dictionary = {}
	var n_zonas: int = 0
	for y in range(filas.size()):
		for x in range(filas[y].length()):
			var c0: Vector2i = Vector2i(x, y)
			if zona_de.has(c0) or sala_de.has(c0) or not _andable(filas, cruz, c0):
				continue
			var cola: Array = [c0]
			zona_de[c0] = n_zonas
			var k: int = 0
			while k < cola.size():
				var c: Vector2i = cola[k]
				k += 1
				for d in VECINOS_4:
					var v: Vector2i = c + d
					if not zona_de.has(v) and not sala_de.has(v) and _andable(filas, cruz, v):
						zona_de[v] = n_zonas
						cola.append(v)
			n_zonas += 1
	var aristas: Dictionary = {}
	for c in sala_de:
		for d in VECINOS_4:
			var v: Vector2i = c + d
			if sala_de.has(v) and int(sala_de[v]) != int(sala_de[c]):
				aristas["r%d_r%d" % [mini(int(sala_de[c]), int(sala_de[v])), maxi(int(sala_de[c]), int(sala_de[v]))]] = true
			elif zona_de.has(v):
				aristas["r%d_z%d" % [int(sala_de[c]), int(zona_de[v])]] = true
	# componentes conexas del grafo (union-find simple)
	var padre: Dictionary = {}
	for sl in salas:
		padre["r%d" % int(sl["id"])] = "r%d" % int(sl["id"])
	for z in range(n_zonas):
		padre["z%d" % z] = "z%d" % z
	for e in aristas:
		var par: PackedStringArray = String(e).split("_")
		var ra: String = _raiz(padre, par[0])
		var rb: String = _raiz(padre, par[1])
		if ra != rb:
			padre[ra] = rb
	var comps: int = 0
	for k in padre:
		if padre[k] == k:
			comps += 1
	return aristas.size() - padre.size() + comps


func _raiz(padre: Dictionary, k: String) -> String:
	while padre[k] != k:
		k = padre[k]
	return k


func _andable(filas: PackedStringArray, cruz: Dictionary, c: Vector2i) -> bool:
	if c.y < 0 or c.y >= filas.size() or c.x < 0 or c.x >= filas[c.y].length():
		return false
	var ch: String = filas[c.y][c.x]
	if ch == "#":
		return false
	if ch == "~":
		return cruz.has(c)
	return true


# ---------------------------------------------------------------------------------------------------------------------
#  Rangos y formato
# ---------------------------------------------------------------------------------------------------------------------

func _rangos(conjunto: String) -> Dictionary:
	var res: Dictionary = (RANGOS_EXTERIOR if conjunto == "EXTERIOR" else RANGOS_MAZMORRA).duplicate()
	res.merge(RANGOS_COMUNES)
	for k in REF_DENSIDAD:
		res[k] = REF_DENSIDAD[k]
		if CLAVES_RECORRIDO.has(k):
			res["cam_" + k] = REF_DENSIDAD[k]
			res["rec_" + k] = REF_DENSIDAD[k]
	return res


func _estado(rango: Variant, valor: Variant) -> String:
	if rango == null:
		return "—"
	if valor == null:
		return "n/d"
	var v: float = float(valor)
	if v < float((rango as Array)[0]) - 0.0001:
		return "BAJO"
	if v > float((rango as Array)[1]) + 0.0001:
		return "ALTO"
	return "OK"


func _f(v: Variant, clave: String = "") -> String:
	if v == null:
		return "n/d"
	if v is Array:
		var partes: PackedStringArray = PackedStringArray()
		for x in v:
			partes.append(String.num(float(x), 2))
		return ";".join(partes)
	if ENTEROS.has(clave):
		return str(int(v))
	if v is float:
		return String.num(v, 2)
	return str(v)


func _txt_rango(rango: Variant) -> String:
	return "—" if rango == null else "%s – %s" % [String.num(float((rango as Array)[0]), 2), String.num(float((rango as Array)[1]), 2)]


func _tabla_mapa(nombre: String, conjunto: String, med: Dictionary, par: Dictionary) -> String:
	var rangos: Dictionary = _rangos(conjunto)
	var s: PackedStringArray = PackedStringArray()
	s.append("## %s\n" % nombre)
	s.append("Algoritmo `%s`, estilo `%s`, semilla %s. Referencia: **%s**.\n" % [par.get("algoritmo", ""), par.get("estilo", ""), str(par.get("semilla", "")), conjunto])
	s.append("| métrica | valor | rango | estado |")
	s.append("|---|---|---|---|")
	for c in COLUMNAS:
		var rg: Variant = rangos.get(c, null)
		s.append("| %s | %s | %s | %s |" % [c, _f(med.get(c), c), _txt_rango(rg), _estado(rg, med.get(c))])
	s.append("")
	s.append("Vista: %.2f × %.2f casillas (zoom %.1f). Salas, con sus puntos de interés (PdI):\n" % [vista_ancho, vista_fondo, zoom])
	s.append("| sala | rol | PdI | casillas | PdI por 100 | pantallas |")
	s.append("|---|---|---|---|---|---|")
	for f in med.get("_tabla_salas", []):
		s.append("| %d | %s | %d | %d | %s | %s |" % [f["id"], f["rol"], f["pdi"], f["celdas"], String.num(f["por_100"], 1), String.num(f["pantallas"], 1)])
	s.append("")
	return "\n".join(s)


func _percentil(orden: Array, q: float) -> float:
	if orden.is_empty():
		return 0.0
	var pos: float = q * (orden.size() - 1)
	var i: int = int(floor(pos))
	var j: int = mini(i + 1, orden.size() - 1)
	return lerpf(float(orden[i]), float(orden[j]), pos - i)


func _tabla_distribucion(nombre: String, conjunto: String, todas: Array, par: Dictionary) -> String:
	var rangos: Dictionary = _rangos(conjunto)
	var s: PackedStringArray = PackedStringArray()
	var con_err: int = 0
	for med in todas:
		if int(med["errores"]) > 0:
			con_err += 1
	s.append("## %s (rango expresivo, %d semillas)\n" % [nombre, todas.size()])
	s.append("Algoritmo `%s`, estilo `%s`, solo parámetros (sin retoques ni puzles a mano). Referencia: **%s**. Semillas con errores del generador: %d de %d.\n" % [par.get("algoritmo", ""), par.get("estilo", ""), conjunto, con_err, todas.size()])
	s.append("| métrica | n | mín | p10 | mediana | p90 | máx | rango | % semillas en rango |")
	s.append("|---|---|---|---|---|---|---|---|---|")
	for c in COLUMNAS:
		if LISTAS.has(c):
			continue
		var vals: Array = []
		for med in todas:
			if med.get(c) != null:
				vals.append(float(med[c]))
		vals.sort()
		var rg: Variant = rangos.get(c, null)
		var dentro: String = "—"
		if rg != null:
			var n_ok: int = 0
			for v in vals:
				if _estado(rg, v) == "OK":
					n_ok += 1
			dentro = "%.0f %%" % _pct(n_ok, vals.size()) if not vals.is_empty() else "n/d"
		if vals.is_empty():
			s.append("| %s | 0 | n/d | n/d | n/d | n/d | n/d | %s | %s |" % [c, _txt_rango(rg), dentro])
		else:
			s.append("| %s | %d | %s | %s | %s | %s | %s | %s | %s |" % [c, vals.size(), _f(vals[0], c), _f(_percentil(vals, 0.1), c), _f(_percentil(vals, 0.5), c),
				_f(_percentil(vals, 0.9), c), _f(vals[vals.size() - 1], c), _txt_rango(rg), dentro])
	s.append("")
	return "\n".join(s)


func _tsv(filas: Array) -> String:
	var l: PackedStringArray = PackedStringArray()
	var cab: PackedStringArray = PackedStringArray(["mapa", "semilla", "conjunto"])
	for c in COLUMNAS:
		cab.append(c)
	l.append("\t".join(cab))
	for f in filas:
		var cols: PackedStringArray = PackedStringArray([String(f["mapa"]), str(f["semilla"]), String(f["conjunto"])])
		for c in COLUMNAS:
			cols.append(_f((f["medidas"] as Dictionary).get(c), c))
		l.append("\t".join(cols))
	return "\n".join(l) + "\n"
