extends SceneTree
## GENERADOR: DENSIDAD DE SERIE Y TODOS LOS ENEMIGOS (3/12/2026; Pablo: «que los mapas NUEVOS lleven de forma procedural los recogibles y objetos que dan densidad al
## mapa» y «que estén todos los enemigos nuevos, también en el reparto automático»).
##   godot --headless --path . --script res://herramientas/prueba_generador_densidad.gd
## Solo genera TEXTO (no carga escenas). Salida `OK …` / `FALLO …`, la TABLA DE DENSIDAD y `FALLOS: N`.
## 1 · Un mapa NUEVO con los valores de serie de la herramienta (`parametros_defecto()` + `Generador.extras_mapa_nuevo()`), en los cuatro algoritmos y en «recorrido» ×
##     los estilos cueva, bosque, pantano y ruinas: trae sitios de recolectables, fuentes (salvo en las ruinas, que no tienen tabla), jarrones del bioma y cofres variados;
##     ninguna sala pisable grande se queda sin nada; pasa `Exportador.validar`.
## 2 · La mezcla de enemigos respeta el bioma (cada pieza repartida sale de su fila de ENEMIGOS_POR_BIOMA; en la cueva no hay mouro; en el pantano hay mouro con su
##     mámoa en la misma sala; los limos, solo de fuego, agua o tierra) y el coste total sigue a `enemigos` (el mismo mapa sin `enemigos_bioma` pone tantos goblins como coste).
## 3 · Vigía y cerrojo: toda sala con vigía tiene algo que el vigía cuenta; una sala con jabalí o Compaña no se cierra. Otra tirada de una sala solo cambia sus enemigos.
## 4 · A MANO, cada tipo de la pestaña «Enemigos» (ORDEN_ENEMIGOS) se pone y sale en el texto con su pieza y claves válidas según `Puzle3D.CLAVES` (escenas/puzle.gd),
##     con su icono en la interfaz; la Coca sin agua honda no se pone y lo dice.
## 5 · SALAS MIXTAS (7/12, `guardia_puzles`): de serie 0 (no está en `parametros_defecto()`; los mapas que ya existen salen igual) y 0,7 en un mapa nuevo; una sala de puzle guardada lleva 1-2 enemigos
##     cuerpo a cuerpo a 2 casillas o más de toda pieza de la plantilla, de las puertas y del agua, sin vigía ni cerrojo; los enemigos de las demás salas no cambian; `; mixta si|no|auto` se lee
##     y se valida; las plantillas con barril, trampa, cuerda… se excluyen y los pulsadores no.
## Los mapas que ya existen salen idénticos: eso lo vigila herramientas/prueba_generador_regresion.gd (no se repite aquí).

const Generador = preload("res://herramientas/generador_mapas/generador_mazmorra.gd")
const Exportador = preload("res://herramientas/generador_mapas/exportador_mapa.gd")
const Catalogo = preload("res://herramientas/generador_mapas/catalogo_puzles.gd")
const ALGORITMOS: Array[String] = ["salas", "cueva", "pagina", "bosque", "recorrido"]
const ESTILOS: Array[String] = ["cueva", "bosque", "pantano", "ruinas"]
const SEMILLAS: Array[int] = [11, 23]
## Una sala con al menos tantas casillas de tierra es «grande»: no puede quedarse sin ningún objeto.
const SALA_GRANDE: int = 30
## La receta del recorrido (la «lineal» de prueba_generador_recorrido.gd).
const RECETA: Dictionary = {"nodos": [{"id": "inicio", "tipo": "inicio"}, {"id": "a", "tipo": "libre"}, {"id": "pz", "tipo": "puzle", "plantilla": "braseros_premio"},
	{"id": "pelea", "tipo": "combate"}, {"id": "b", "tipo": "libre", "tam": [8, 7]}, {"id": "tesoro", "tipo": "tesoro"}],
	"uniones": [{"de": "inicio", "a": "a"}, {"de": "a", "a": "pz"}, {"de": "pz", "a": "pelea", "cierre": "cerrojo"}, {"de": "pelea", "a": "b"}, {"de": "b", "a": "tesoro"}]}
## Coste de cada enemigo repartido, por su pieza (el de ENEMIGOS_POR_BIOMA; el limo grande, 2).
const COSTE_PIEZA: Dictionary = {"goblin_escudo": 2, "goblin_coraza": 2, "golem": 3, "verraco": 4, "compana": 3, "mouro": 3, "chaman": 2, "asesino": 2}

var _fallos: int = 0
var _hechas: int = 0
var _claves_puzle: Dictionary = {}


func _initialize() -> void:
	var t0: int = Time.get_ticks_msec()
	_claves_puzle = Puzle3D.CLAVES   # heredada de escenas/puzle/puzle_datos.gd: get_script_constant_map() de puzle.gd ya no la trae
	_serie()
	_densidad_y_bioma()
	_raros()
	_cerrojos_y_tiradas()
	_mixtas()
	_a_mano()
	print("%d comprobaciones en %d ms" % [_hechas, Time.get_ticks_msec() - t0])
	print("FALLOS: %d" % _fallos)
	quit(1 if _fallos > 0 else 0)


func _ok(cond: bool, que: String, detalle: String = "") -> void:
	_hechas += 1
	if cond:
		print("OK " + que)
	else:
		_fallos += 1
		print("FALLO " + que + ("" if detalle == "" else "  [" + detalle + "]"))


## Los parámetros de un mapa NUEVO de la herramienta (lo que hace su `_ready`), con algoritmo, estilo y semilla.
func _par(alg: String, estilo: String, semilla: int, extra: Dictionary = {}) -> Dictionary:
	var par: Dictionary = Generador.parametros_defecto()
	par.merge(Generador.extras_mapa_nuevo(), true)
	# 7/12: este banco mide recolectables, fuentes y mezcla de enemigos con la densidad de siempre; el tamaño y los puzles de un nivel nuevo (DENSIDAD_MAPA_NUEVO) se vigilan en `_serie`.
	for k in Generador.DENSIDAD_MAPA_NUEVO:
		var serie: Dictionary = Generador.parametros_defecto()
		if serie.has(k):
			par[k] = serie[k]
		else:
			par.erase(k)
	par.merge({"algoritmo": alg, "estilo": estilo, "semilla": semilla, "nombre": "ZzDensidad", "luz": estilo if Exportador.LUCES.has(estilo) else "cueva"}, true)
	if alg == "recorrido":
		par.merge({"receta": RECETA.duplicate(true), "ancho": 0, "alto": 0, "tamano_auto": true}, true)
	par.merge(extra, true)
	return par


func _gen(par: Dictionary, anadidos: Array = []) -> Dictionary:
	return Generador.new().generar(par.duplicate(true), {}, {}, {}, {}, anadidos)


## Lo que hay en una línea `; pieza id tipo x y clave=valor…`: {id, tipo, c, claves: {clave: valor}} o {} si no es una pieza.
func _pieza(l: String) -> Dictionary:
	var t: PackedStringArray = l.substr(1).strip_edges().split(" ", false)
	if t.size() < 5 or t[0] != "pieza" or not t[3].is_valid_int() or not t[4].is_valid_int():
		return {}
	var claves: Dictionary = {}
	for k in range(5, t.size()):
		var kv: PackedStringArray = t[k].split("=", true, 1)
		claves[kv[0]] = kv[1] if kv.size() > 1 else ""
	return {"id": t[1], "tipo": t[2], "c": Vector2i(t[3].to_int(), t[4].to_int()), "claves": claves}


func _tierra(m: Dictionary, c: Vector2i) -> bool:
	var ch: String = (m["filas"] as PackedStringArray)[c.y][c.x]
	return ch != "#" and ch != "~" and ch != " "


# 1 · Serie ----------------------------------------------------------------------------------------------------------------

func _serie() -> void:
	var ex: Dictionary = Generador.extras_mapa_nuevo()
	var defecto: Dictionary = Generador.parametros_defecto()
	# 7/12: salvo las de DENSIDAD_MAPA_NUEVO (tamaño y contenido de serie de un nivel nuevo), que sí están en `parametros_defecto()` con su valor de siempre: solo las pisa la herramienta.
	var dens: Dictionary = Generador.DENSIDAD_MAPA_NUEVO
	var dentro: Array = ex.keys().filter(func(k) -> bool: return defecto.has(k) and not dens.has(k))
	_ok(dentro.is_empty(), "1 ninguna clave de un mapa nuevo está en `parametros_defecto()` (los mapas que ya existen no cambian)", str(dentro))
	var pisa_mal: Array = dens.keys().filter(func(k) -> bool: return not ex.has(k) or ex[k] != dens[k])
	_ok(pisa_mal.is_empty() and defecto["puzles"] == 0 and is_equal_approx(float(defecto["enemigos"]), 1.0) and int(defecto["ancho"]) == 40, "1 la densidad de un mapa nuevo (DENSIDAD_MAPA_NUEVO) la pone `extras_mapa_nuevo` y los de serie no cambian", str(pisa_mal))
	_ok(int(ex["v"]) == 2 and float(ex["recolectables"]) > 0.0 and float(ex["fuentes_reactivas"]) > 0.0 and bool(ex["jarrones_zona"]) and bool(ex["cofres_variados"]) and bool(ex["enemigos_bioma"]),
		"1 un mapa nuevo lleva v 2 y los cinco encendidos: %s" % str(ex))
	var ui: Script = load("res://herramientas/generador_mapas/generador_mapas_ui.gd")
	var avanzados: Array = ui.get_script_constant_map()["CAMPOS_AVANZADOS"]
	var con_control: Dictionary = {}
	for campo in avanzados:
		if (campo as Dictionary).has("k"):
			con_control[String(campo["k"])] = String((campo as Dictionary).get("a", ""))
	var sin: Array = ex.keys().filter(func(k) -> bool: return k != "v" and not defecto.has(k) and (not con_control.has(k) or String(con_control[k]) == ""))
	_ok(sin.is_empty(), "1 los cinco se ven y se apagan en «Avanzado», con su ayuda", str(sin))
	var fuente: String = FileAccess.get_file_as_string("res://herramientas/generador_mapas/generador_mapas_ui.gd")
	_ok(fuente.contains("_par.merge(Generador.extras_mapa_nuevo(), true)"), "1 la herramienta los mete al crear un mapa nuevo (`_ready`)")


# 1 · 2 · Densidad y bioma -------------------------------------------------------------------------------------------------

func _densidad_y_bioma() -> void:
	var tabla_txt: PackedStringArray = PackedStringArray()
	tabla_txt.append("algoritmo | estilo  | mapas | salas | tierra | /100 casillas de tierra: sitios_rec fuentes jarrones braseros cofres enemigos coste | salas grandes desnudas")
	var tipos_por_bioma: Dictionary = {}           # bioma -> {firma: cuántos}
	var mouros_pantano: int = 0
	var tesoros_variados: int = 0
	var tesoros: int = 0
	for alg in ALGORITMOS:
		for estilo in ESTILOS:
			var acu: Dictionary = {"mapas": 0, "salas": 0, "tierra": 0, "rec": 0, "fte": 0, "jar": 0, "bras": 0, "cof": 0, "enem": 0, "coste": 0, "desnudas": 0}
			var que_base: String = "%s/%s" % [alg, estilo]
			var desnudas_txt: PackedStringArray = PackedStringArray()
			for s in SEMILLAS:
				var par: Dictionary = _par(alg, estilo, s)
				var m: Dictionary = _gen(par)
				var que: String = "%s s%d" % [que_base, s]
				var err: PackedStringArray = Exportador.validar(m)
				_ok(err.is_empty(), "1 %s: pasa la validación del exportador" % que, " | ".join(err))
				var lineas: Array = Array(m["lineas"])
				var txt: String = "\n".join(lineas)
				# Recolectables, fuentes, jarrones y cofres variados.
				var sitios: int = (m["recolectables"] as Array).size()
				var zonas: int = (m["zonas_recolectables"] as Array).size()
				_ok(zonas > 0 and sitios > 0, "1 %s: trae sitios de recolectables (%d en %d salas)" % [que, sitios, zonas])
				var n_fte: int = (m["fuentes"] as Array).size()
				_ok(n_fte > 0, "1 %s: trae fuentes de ingredientes (%d)" % [que, n_fte])      # 7/12 (MS-253 B): también las ruinas (nido y veta)
				var jarrones: int = 0
				var jar_zona: int = 0
				var braseros: int = 0
				var cofres: int = 0
				for l in lineas:
					var pz: Dictionary = _pieza(String(l))
					if pz.is_empty():
						continue
					if String(pz["tipo"]) == "jarron":
						jarrones += 1
						jar_zona += 1 if String((pz["claves"] as Dictionary).get("botin", "")) == "zona" else 0
					elif String(pz["tipo"]) == "cofre":
						cofres += 1
						if String(pz["id"]) == "tesoro":
							tesoros += 1
							tesoros_variados += 1 if String((pz["claves"] as Dictionary).get("da", "")) != "oro:60+pocion:1" else 0
				for o in m["objetos"]:
					braseros += 1 if String(o["tipo"]) == "brasero" else 0
				_ok(jarrones > 0 and jar_zona == jarrones, "1 %s: trae jarrones y todos con el botín del bioma (%d de %d)" % [que, jar_zona, jarrones])
				_ok(String(m["botin_zona"]) != "" and txt.contains(" botin=" + String(m["botin_zona"])) or not txt.contains("; zona "), "1 %s: las zonas declaran el botín del bioma «%s»" % [que, String(m["botin_zona"])])
				_ok(bool((m["parametros"] as Dictionary).get("cofres_variados", false)), "1 %s: con cofres variados" % que)
				# Tierra y salas.
				var tierra: int = 0
				var filas: PackedStringArray = m["filas"]
				for y in range(filas.size()):
					for x in range(filas[y].length()):
						tierra += 1 if _tierra(m, Vector2i(x, y)) else 0
				var enem: int = 0
				for o in m["objetos"]:
					enem += 1 if Generador.TIPOS_ENEMIGO.has(String(o["tipo"])) else 0
				var coste: int = 0
				for sala in m["salas"]:
					coste += int((sala as Dictionary).get("coste", 0))
				# Salas grandes desnudas: sin nada de AMBIENTE (brasero, jarrón, sitio de recolectable, fuente, cofre, barril ni agua de charca); los enemigos no cuentan.
				# Las salas de puzle, campamento, jefe, cabaña o muestrario llevan lo suyo y no se miran.
				var ambiente: Dictionary = {}
				for o in m["objetos"]:
					if ["brasero", "jarron", "recolectable", "fuente", "barril"].has(String(o["tipo"])) or String(o["tipo"]).begins_with("cofre_"):
						ambiente[o["c"]] = true
				for sala in m["salas"]:
					if ["puzle", "campamento", "jefe", "cabana", "grande"].has(String(sala["rol"])):
						continue
					var r: Rect2i = sala["rect"]
					var suyas: int = 0
					var algo: bool = false
					for y in range(r.position.y, r.end.y):
						for x in range(r.position.x, r.end.x):
							var c: Vector2i = Vector2i(x, y)
							if x < 0 or y < 0 or y >= filas.size() or x >= filas[y].length():
								continue
							suyas += 1 if _tierra(m, c) else 0
							algo = algo or ambiente.has(c) or filas[y][x] == "~"
					if suyas >= SALA_GRANDE and not algo:
						acu["desnudas"] = int(acu["desnudas"]) + 1
						desnudas_txt.append("s%d sala %d (%s, %d casillas, rol «%s»)" % [s, int(sala["id"]), str(r), suyas, String(sala["rol"])])
				acu["mapas"] = int(acu["mapas"]) + 1
				acu["salas"] = int(acu["salas"]) + (m["salas"] as Array).size()
				acu["tierra"] = int(acu["tierra"]) + tierra
				acu["rec"] = int(acu["rec"]) + sitios
				acu["fte"] = int(acu["fte"]) + n_fte
				acu["jar"] = int(acu["jar"]) + jarrones
				acu["bras"] = int(acu["bras"]) + braseros
				acu["cof"] = int(acu["cof"]) + cofres
				acu["enem"] = int(acu["enem"]) + enem
				acu["coste"] = int(acu["coste"]) + coste
				# 2 · La mezcla del bioma.
				_bioma(m, que, estilo, tipos_por_bioma)
				if estilo == "pantano":
					mouros_pantano += txt.count(" mouro ")
				# 2 · El coste sigue a `enemigos`: el mismo mapa sin el reparto por bioma pone tantos goblins como coste se ha gastado aquí.
				var sin_bioma: Dictionary = _gen(par.merged({"enemigos_bioma": false}, true))
				var goblins: int = 0
				for sala in sin_bioma["salas"]:
					if String(sala["rol"]) != "campamento":
						goblins += int(sala["enemigos"])
				_ok(coste == goblins, "2 %s: el coste repartido (%d) sigue a `enemigos` (sin el bioma, %d goblins)" % [que, coste, goblins])
			_ok(int(acu["desnudas"]) == 0, "1 %s: ninguna sala de %d casillas de tierra o más se queda sin nada de ambiente" % [que_base, SALA_GRANDE], ", ".join(desnudas_txt))
			var t: float = maxf(1.0, float(acu["tierra"])) / 100.0
			tabla_txt.append("%-9s | %-7s | %5d | %5d | %6d | %10.1f %7.1f %8.1f %8.1f %6.1f %8.1f %5.1f | %d" % [alg, estilo, int(acu["mapas"]), int(acu["salas"]), int(acu["tierra"]),
				float(acu["rec"]) / t, float(acu["fte"]) / t, float(acu["jar"]) / t, float(acu["bras"]) / t, float(acu["cof"]) / t, float(acu["enem"]) / t, float(acu["coste"]) / t, int(acu["desnudas"])])
	_ok(tesoros > 0 and tesoros_variados > 0, "1 los cofres del tesoro eligen premio variado (%d de %d con algo distinto de «oro:60+pocion:1»)" % [tesoros_variados, tesoros])
	_ok(mouros_pantano > 0, "2 en el pantano sale algún mouro (%d en %d mapas)" % [mouros_pantano, ALGORITMOS.size() * SEMILLAS.size()])
	_ok(not tipos_por_bioma.get("cueva", {}).has("mouro"), "2 en la cueva no hay ningún mouro", str(tipos_por_bioma.get("cueva", {})))
	print("\nTABLA DE DENSIDAD (mapas nuevos con los valores de serie de la herramienta; semillas %s)" % str(SEMILLAS))
	for l in tabla_txt:
		print(l)
	print("\nENEMIGOS REPARTIDOS POR BIOMA (todas las semillas y algoritmos)")
	for b in tipos_por_bioma:
		print("%-8s %s" % [b, str(tipos_por_bioma[b])])
	print("")


## Las piezas que reparte el bioma (ids `enem_s…`) salen de su fila de ENEMIGOS_POR_BIOMA; el mouro trae su mámoa en la misma sala; los limos, de fuego, agua o tierra.
func _bioma(m: Dictionary, que: String, estilo: String, tipos_por_bioma: Dictionary) -> void:
	var bioma: String = Generador.bioma_enemigos(m["parametros"])
	var permitidas: Dictionary = {}
	for fila in Generador.ENEMIGOS_POR_BIOMA[bioma]:
		var clave: String = String(fila[0])
		if clave == "goblin":
			continue
		var def: Dictionary = Generador.ENEMIGOS[clave]
		permitidas[(String(def["pieza"]) + String(def.get("extra", ""))).strip_edges()] = true
	var mamoas: Dictionary = {}
	var fuera: PackedStringArray = PackedStringArray()
	var limos_malos: PackedStringArray = PackedStringArray()
	var mouro_mal: PackedStringArray = PackedStringArray()
	var cuenta: Dictionary = tipos_por_bioma.get(bioma, {})
	for l in m["lineas"]:
		var pz: Dictionary = _pieza(String(l))
		if not pz.is_empty() and String(pz["tipo"]) == "mamoa":
			mamoas[String(pz["id"])] = pz["c"]
	for l in m["lineas"]:
		var pz: Dictionary = _pieza(String(l))
		if pz.is_empty() or not String(pz["id"]).begins_with("enem_s"):
			continue
		var cl: Dictionary = pz["claves"]
		var firma: String = String(pz["tipo"])
		for k in ["elemento", "grande", "coraza", "barda", "animas"]:
			if cl.has(k):
				firma += " %s=%s" % [k, String(cl[k])]
		if not permitidas.has(firma):
			fuera.append(firma)
		cuenta[firma] = int(cuenta.get(firma, 0)) + 1
		if String(pz["tipo"]) == "limo" and cl.has("elemento") and not ["fuego", "agua", "tierra"].has(String(cl["elemento"])):
			limos_malos.append(String(cl["elemento"]))
		if String(pz["tipo"]) == "mouro":
			var mid: String = String(cl.get("mamoa", ""))
			var sala_m: Rect2i = _rect_de(m, pz["c"])
			if not mamoas.has(mid) or not sala_m.has_point(mamoas[mid]):
				mouro_mal.append("%s en %s" % [String(pz["id"]), str(pz["c"])])
	for y in range((m["filas"] as PackedStringArray).size()):
		var fila_t: String = (m["filas"] as PackedStringArray)[y]
		cuenta["goblin W/A"] = int(cuenta.get("goblin W/A", 0)) + fila_t.count("W") + fila_t.count("A")
	tipos_por_bioma[bioma] = cuenta
	_ok(fuera.is_empty(), "2 %s: todo lo repartido es del bioma «%s»" % [que, bioma], ", ".join(fuera))
	_ok(limos_malos.is_empty(), "2 %s: los limos con elemento son de fuego, agua o tierra" % que, ", ".join(limos_malos))
	_ok(mouro_mal.is_empty(), "2 %s: cada mouro lleva su mámoa (`mamoa=`) en su misma sala" % que, ", ".join(mouro_mal))


## 2 · Los raros (jabalí, Compaña y gólem en el bosque; chamán en las ruinas) salen cuando hay sitio y presupuesto: mapas grandes con más enemigos. Un jabalí no lleva
## nunca cerrojo en su sala.
func _raros() -> void:
	var cuenta: Dictionary = {"verraco": 0, "compana": 0, "golem": 0, "chaman": 0}
	var cerrada_con_jabali: int = 0
	for s in range(1, 7):
		var mb: Dictionary = _gen(_par("bosque", "bosque", s, {"ancho": 84, "alto": 70, "claros": 9, "tamano_claro": 7, "enemigos": 2.5, "salas_cerradas": 100}))
		var mr: Dictionary = _gen(_par("pagina", "ruinas", s, {"ancho": 70, "alto": 60, "n_salas": 12, "lado_max": 11, "enemigos": 3.0}))
		for m in [mb, mr]:
			var txt: String = "\n".join(m["lineas"])
			for o in m["objetos"]:
				if cuenta.has(String(o["tipo"])) and not String(o["id"]).begins_with("camp") and String(o["id"]).begins_with("enem_s"):
					cuenta[String(o["tipo"])] = int(cuenta[String(o["tipo"])]) + 1
				if String(o["tipo"]) == "verraco":
					var r: Rect2i = _rect_de(m, o["c"])
					cerrada_con_jabali += 1 if txt.contains(" sala=%s " % _rect_txt(r)) else 0
			_ok(Exportador.validar(m).is_empty(), "2 mapa grande s%d (%s): pasa la validación" % [s, String(m["parametros"]["estilo"])], " | ".join(Exportador.validar(m)))
	_ok(int(cuenta["verraco"]) > 0 and int(cuenta["golem"]) > 0, "2 en bosques grandes con «enemigos» 2,5 salen jabalíes (%d), gólems (%d) y Compañas (%d)" % [cuenta["verraco"], cuenta["golem"], cuenta["compana"]])
	_ok(int(cuenta["chaman"]) > 0, "2 en ruinas grandes con «enemigos» 3 sale algún chamán (%d)" % cuenta["chaman"])
	_ok(cerrada_con_jabali == 0, "2 ninguna sala con jabalí se cierra, aunque se pida un 100 por ciento de salas cerradas (%d jabalíes en bosques)" % cuenta["verraco"])


func _rect_de(m: Dictionary, c: Vector2i) -> Rect2i:
	for s in m["salas"]:
		if (s["rect"] as Rect2i).has_point(c):
			return s["rect"]
	return Rect2i()


# 3 · Vigías, cerrojos y tiradas --------------------------------------------------------------------------------------------

func _cerrojos_y_tiradas() -> void:
	var con_vigia: int = 0
	var sin_cerrar: int = 0
	for estilo in ESTILOS:
		for s in [3, 5, 8]:
			var par: Dictionary = _par("pagina", estilo, s, {"salas_cerradas": 100, "enemigos": 2.5, "n_salas": 12, "ancho": 60, "alto": 52, "lado_max": 11})
			var m: Dictionary = _gen(par)
			var txt: String = "\n".join(m["lineas"])
			for sala in m["salas"]:
				var r: Rect2i = sala["rect"]
				if bool((sala as Dictionary).get("sin_cerrar", false)):
					sin_cerrar += 1
					_ok(not txt.contains(" sala=%s " % _rect_txt(r)) and not txt.contains(" sala=%s\n" % _rect_txt(r)),
						"3 pagina/%s s%d: la sala %d tiene jabalí o Compaña y no se cierra" % [estilo, s, int(sala["id"])])
				if not (sala as Dictionary).has("vigia") or String(sala["rol"]) == "campamento" or String(sala["rol"]) == "jefe":
					continue
				con_vigia += 1
				var cuenta_vigia: int = 0
				for o in m["objetos"]:
					if r.has_point(o["c"]) and Generador.TIPOS_DE_VIGIA.has(String(o["tipo"])):
						cuenta_vigia += 1
				_ok(cuenta_vigia > 0, "3 pagina/%s s%d: la sala %d con vigía tiene %d enemigos que el vigía cuenta" % [estilo, s, int(sala["id"]), cuenta_vigia])
	_ok(con_vigia > 0, "3 se han mirado %d salas con vigía (%d con jabalí o Compaña sin cerrar)" % [con_vigia, sin_cerrar])
	# Otra tirada de UNA sala: los enemigos de las demás no cambian.
	var par_t: Dictionary = _par("pagina", "bosque", 4, {"enemigos": 2.0, "n_salas": 10, "ancho": 56, "alto": 48})
	var m0: Dictionary = _gen(par_t)
	var sala_t: Dictionary = {}
	for sala in m0["salas"]:
		if int((sala as Dictionary).get("coste", 0)) >= 2:
			sala_t = sala
			break
	_ok(not sala_t.is_empty(), "3 hay una sala con enemigos repartidos por bioma para volver a tirar")
	if sala_t.is_empty():
		return
	var m1: Dictionary = _gen(par_t.merged({"tiradas": {str(int(sala_t["id"])): 1}}, true))
	var r_t: Rect2i = sala_t["rect"]
	_ok(_enemigos_fuera(m0, r_t) == _enemigos_fuera(m1, r_t), "3 otra tirada de la sala %d no cambia los enemigos de las demás" % int(sala_t["id"]))
	_ok(_enemigos_dentro(m0, r_t) != _enemigos_dentro(m1, r_t), "3 …y sí los de esa sala")
	var m2: Dictionary = _gen(par_t.merged({"salas_vacias": [int(sala_t["id"])]}, true))
	_ok(_enemigos_dentro(m2, r_t).is_empty(), "3 una sala vacía no recibe enemigos del bioma")


func _rect_txt(r: Rect2i) -> String:
	return "%d,%d..%d,%d" % [r.position.x, r.position.y, r.end.x - 1, r.end.y - 1]


func _enemigos_en(m: Dictionary, r: Rect2i, dentro: bool) -> Array:
	var res: Array = []
	for o in m["objetos"]:
		if Generador.TIPOS_ENEMIGO.has(String(o["tipo"])) and r.has_point(o["c"]) == dentro:
			res.append("%s@%s" % [String(o["tipo"]), str(o["c"])])
	res.sort()
	return res


func _enemigos_fuera(m: Dictionary, r: Rect2i) -> Array:
	return _enemigos_en(m, r, false)


func _enemigos_dentro(m: Dictionary, r: Rect2i) -> Array:
	return _enemigos_en(m, r, true)


# 5 · Salas mixtas --------------------------------------------------------------------------------------------------------

func _par_nuevo(alg: String, estilo: String, semilla: int, extra: Dictionary = {}) -> Dictionary:
	var par: Dictionary = Generador.parametros_defecto()
	par.merge(Generador.extras_mapa_nuevo(), true)
	par.merge({"algoritmo": alg, "estilo": estilo, "semilla": semilla, "nombre": "ZzMixta", "luz": estilo if Exportador.LUCES.has(estilo) else "cueva"}, true)
	par.merge(extra, true)
	return par


func _mixtas() -> void:
	var defecto: Dictionary = Generador.parametros_defecto()
	_ok(not defecto.has("guardia_puzles") and is_equal_approx(float(Generador.DENSIDAD_MAPA_NUEVO["guardia_puzles"]), 0.7) and int(Generador.DENSIDAD_MAPA_NUEVO["puzles_combate"]) == 3,
		"5 `guardia_puzles` no está en los de serie y un mapa nuevo la trae a 0,7 (con 3 salas de combate de plantilla)")
	# Lectura y validación de `; mixta`
	_ok(String(Catalogo.leer_texto("; mixta no\n#", "x")["mixta"]) == "no" and String(Catalogo.leer_texto("; mixta si\n#", "x")["mixta"]) == "si" and String(Catalogo.leer_texto("#", "x")["mixta"]) == "auto"
		and String(Catalogo.leer_texto("; mixta quizas\n#", "x")["mixta"]) == "auto", "5 `; mixta` se lee (si, no; sin la línea, auto)")
	var hall: Array = Catalogo.analizar_texto("; catalogo x\n; mixta quizas\n#.#\n")["hallazgos"]
	_ok(hall.any(func(h: Dictionary) -> bool: return String(h["texto"]).contains("mixta")), "5 `; mixta quizas` es un error del analizador", str(hall))
	# Qué plantillas se excluyen
	var g: RefCounted = Generador.new()
	var con: Callable = func(lineas: Array) -> bool: return g._plantilla_sin_guardia({"id": "t", "lineas": lineas, "lineas_cueva": []})
	_ok(con.call(["; pieza b barril 1 1"]) and con.call(["; pieza t trampa_dragon 1 1"]) and con.call(["; pieza v vagoneta 1 1"]) and con.call(["; pieza c cuerda 1 1"])
		and con.call(["; pieza j tinaja_fragil 1 1"]) and con.call(["; pieza m mecanismo 1 1 tipo=prensa"]) and con.call(["; pieza br brasero 1 1 dura=3"]) and con.call(["; pieza f fuga compuerta 1 1"]),
		"5 se excluyen las plantillas con barril, trampa, vagoneta, cuerda, tinaja frágil, mecanismo o tiempo")
	_ok(not con.call(["; pieza p pulsador 1 1 modo=presencia", "; pieza c cofre 2 2", "; pieza r roca_empujable 3 3"]), "5 un pulsador no excluye (ningún enemigo pisa una placa)")
	# Mapas nuevos: reglas de la guardia
	var guardadas: int = 0
	var sin_guardia_ok: bool = true
	for alg in ["salas", "cueva", "bosque", "pagina"]:
		var estilo: String = "ruinas" if alg == "salas" or alg == "pagina" else alg
		for sem in [11, 23, 37, 51]:
			var par: Dictionary = _par_nuevo(alg, estilo, sem)
			var m: Dictionary = _gen(par)
			var m0: Dictionary = _gen(par.merged({"guardia_puzles": 0.0}, true))
			var sin_clave: Dictionary = par.duplicate(true)
			sin_clave.erase("guardia_puzles")
			sin_guardia_ok = sin_guardia_ok and "\n".join(_gen(sin_clave)["lineas"]) == "\n".join(m0["lineas"]) and (_gen(sin_clave)["filas"] as PackedStringArray) == (m0["filas"] as PackedStringArray)
			var txt: String = "\n".join(m["lineas"])
			for sala in m["salas"]:
				if not bool((sala as Dictionary).get("mixta", false)):
					continue
				guardadas += 1
				var r: Rect2i = sala["rect"]
				var sid: int = int(sala["id"])
				var etq: String = "5 %s s%d sala %d" % [alg, sem, sid]
				var enem: Array = []
				for o in m["objetos"]:
					if Generador.TIPOS_ENEMIGO.has(String(o["tipo"])) and r.has_point(o["c"]):
						enem.append(o)
				_ok(enem.size() >= 1 and enem.size() <= 2, "%s guardada: 1-2 enemigos (%d)" % [etq, enem.size()])
				_ok(enem.all(func(o: Dictionary) -> bool: return String(o["tipo"]) != "arquero" and String(o["tipo"]) != "chaman" and String(o["tipo"]) != "golem"), "%s: sin arqueros ni enemigos de otro tipo que los de la guardia" % etq)
				_ok(not txt.contains("pieza vigia_%d " % sid) and not txt.contains("pieza cerrojo_%d " % sid), "%s: sin vigía ni cerrojo (el puzle no se abre matándolos)" % etq)
				# a 2 casillas o más de toda pieza de la plantilla (lo que nombran sus líneas) y del agua, y no en el borde de una puerta
				var cerca: bool = false
				var en_agua: bool = false
				for o in enem:
					var c: Vector2i = o["c"]
					en_agua = en_agua or (m["filas"] as PackedStringArray)[c.y][c.x] == "~"
					for l in m["lineas"]:
						if not String(l).contains("cats%d_" % sid) and not String(l).contains("cats%db_" % sid):
							continue
						var pz: Dictionary = _pieza(String(l))
						if not pz.is_empty() and maxi(absi(pz["c"].x - c.x), absi(pz["c"].y - c.y)) < 2:
							cerca = true
				_ok(not cerca and not en_agua, "%s: los guardias a 2 casillas o más de las piezas, y no en el agua" % etq)
			# los enemigos de las demás salas no cambian con la guardia
			for sala in m["salas"]:
				if bool((sala as Dictionary).get("mixta", false)):
					continue
				var rr: Rect2i = sala["rect"]
				sin_guardia_ok = sin_guardia_ok and _enemigos_dentro(m, rr) == _enemigos_dentro(m0, rr)
	_ok(sin_guardia_ok, "5 sin `guardia_puzles` (o a 0) el mapa sale idéntico, y con ella solo cambian las salas guardadas")
	_ok(guardadas >= 8, "5 en 16 mapas nuevos hay salas de puzle guardadas (%d)" % guardadas)


# 4 · A mano -----------------------------------------------------------------------------------------------------------------

func _a_mano() -> void:
	var ui: Script = load("res://herramientas/generador_mapas/generador_mapas_ui.gd")
	var iconos: Dictionary = ui.get_script_constant_map()["ICONOS"]
	var tipos_ui: Array = ui.get_script_constant_map()["TIPOS_ENEMIGO"]
	# Letras de icono: ninguna repetida.
	var vistas: Dictionary = {}
	var repes: PackedStringArray = PackedStringArray()
	for t in iconos:
		var le: String = String(iconos[t][0])
		if vistas.has(le):
			repes.append("%s = %s («%s»)" % [t, vistas[le], le])
		vistas[le] = t
	_ok(repes.is_empty(), "4 ningún icono de la vista repite letra", ", ".join(repes))
	_ok(iconos.has("mamoa"), "4 la mámoa tiene icono (y entrada en la leyenda)")
	var faltan_tipos: Array = Generador.TIPOS_ENEMIGO.filter(func(t) -> bool: return not tipos_ui.has(t))
	_ok(faltan_tipos.is_empty(), "4 la interfaz conoce los mismos tipos de enemigo que el generador", str(faltan_tipos))
	# El mapa de base: una cueva con agua (para la Coca) y salas grandes.
	var par: Dictionary = _par("cueva", "cueva", 5, {"agua": 22, "ancho": 56, "alto": 46, "enemigos": 0.0, "barreras": 0, "puzles": 0, "enemigos_bioma": false})
	var g: RefCounted = Generador.new()
	var base: Dictionary = g.generar(par.duplicate(true))
	var grande: Dictionary = {}
	var mas: int = 0
	for sala in base["salas"]:
		var n: int = 0
		var r: Rect2i = sala["rect"]
		for y in range(r.position.y, r.end.y):
			for x in range(r.position.x, r.end.x):
				n += 1 if (base["filas"] as PackedStringArray)[y][x] == "." else 0
		if n > mas and String(sala["rol"]) == "":
			mas = n
			grande = sala
	_ok(not grande.is_empty() and mas >= 40, "4 el mapa de base tiene una sala grande sin papel (%d casillas)" % mas)
	if grande.is_empty():
		return
	var centro: Vector2i = _suelo_cerca(base, (grande["rect"] as Rect2i).get_center())
	# Para las trampas: la casilla de tierra con muro al norte (dentro del borde) más cercana al centro de la sala grande.
	var junto_muro: Vector2i = Vector2i(-1, -1)
	var dj: int = 1 << 30
	for y in range(2, (base["filas"] as PackedStringArray).size() - 1):
		for x in range(1, (base["filas"] as PackedStringArray)[y].length() - 1):
			if _tierra(base, Vector2i(x, y)) and (base["filas"] as PackedStringArray)[y - 1][x] == "#" and (Vector2i(x, y) - centro).length_squared() < dj:
				dj = (Vector2i(x, y) - centro).length_squared()
				junto_muro = Vector2i(x, y)
	var agua: Vector2i = Vector2i(-1, -1)
	var filas_b: PackedStringArray = base["filas"]
	for y in range(filas_b.size()):
		for x in range(filas_b[y].length()):
			if agua.x < 0 and filas_b[y][x] == "~" and not (g.call("_pozas_coca", Vector2i(x, y)) as Dictionary).is_empty():
				agua = Vector2i(x, y)
	_ok(agua.x >= 0, "4 el mapa de base tiene agua honda con orilla para la Coca (%s)" % str(agua))
	for tipo in Generador.ORDEN_ENEMIGOS:
		var def: Dictionary = Generador.ENEMIGOS[tipo]
		var donde: Vector2i = centro
		if bool(def.get("pared", false)):
			donde = junto_muro
		elif tipo == "coca":
			donde = agua
		var m: Dictionary = _gen(par, [{"que": "enemigo", "tipo": tipo, "c": donde}])
		var que: String = "4 a mano «%s»" % tipo
		var hechos: Array = m["anadidos"]
		_ok(hechos.size() == 1, que + ": se pone", " | ".join(PackedStringArray(m["avisos"])))
		if hechos.size() != 1:
			continue
		var c: Vector2i = hechos[0]["c"]
		_ok(iconos.has(String(def["icono"])), que + ": su icono «%s» está en la interfaz" % String(def["icono"]))
		var hay_obj: bool = false
		for o in m["objetos"]:
			hay_obj = hay_obj or ((o["c"] as Vector2i) == c and String(o["tipo"]) == String(def["icono"]) and o.has("anadido"))
		_ok(hay_obj, que + ": se dibuja con su icono y su marca de añadido")
		var err: PackedStringArray = Exportador.validar(m)
		_ok(err.is_empty(), que + ": el mapa pasa la validación", " | ".join(err))
		if def.has("letra"):
			_ok((m["filas"] as PackedStringArray)[c.y][c.x] == String(def["letra"]), que + ": lleva su letra «%s» en el plano" % String(def["letra"]))
			continue
		var linea: Dictionary = {}
		var ids: Dictionary = {}
		for l in m["lineas"]:
			var pz: Dictionary = _pieza(String(l))
			if pz.is_empty():
				continue
			ids[String(pz["id"])] = pz
			if String(pz["id"]) == "enemigo_m1":
				linea = pz
		_ok(not linea.is_empty() and String(linea["tipo"]) == String(def["pieza"]) and (linea["c"] as Vector2i) == c,
			que + ": sale `; pieza enemigo_m1 %s %d %d`" % [String(def["pieza"]), c.x, c.y])
		if linea.is_empty():
			continue
		var malas: PackedStringArray = _claves_malas(linea, ids, m)
		_ok(malas.is_empty(), que + ": sus claves son válidas según Puzle3D.CLAVES[%s]: %s" % [String(def["pieza"]), str(linea["claves"])], ", ".join(malas))
		var cl: Dictionary = linea["claves"]
		match tipo:
			"mouro":
				_ok(cl.has("mamoa") and ids.has(String(cl["mamoa"])) and String(ids[String(cl["mamoa"])]["tipo"]) == "mamoa", que + ": con su mámoa al lado")
			"compana":
				var camino: Array = _celdas(String(cl.get("camino", "")))
				_ok(camino.size() >= 2 and camino[0] == c and _camino_pisable(m, camino), que + ": con su camino (%d esquinas) por suelo, en tramos rectos" % camino.size())
			"coca":
				var pozas: Array = _celdas(String(cl.get("pozas", "")))
				var bajio: Array = _celdas(String(cl.get("bajio", "")))
				var bien: bool = (m["filas"] as PackedStringArray)[c.y][c.x] == "~" and pozas.size() >= 3 and bajio.size() == 1
				for q in pozas + bajio:
					bien = bien and (m["filas"] as PackedStringArray)[(q as Vector2i).y][(q as Vector2i).x] == "~"
				_ok(bien, que + ": en agua honda, con 3 pozas y su bajío en el agua")
			"trampa_flechas", "trampa_dragon":
				var d: Vector2i = {"n": Vector2i(0, -1), "e": Vector2i(1, 0), "s": Vector2i(0, 1), "o": Vector2i(-1, 0)}.get(String(cl.get("mira", "")), Vector2i.ZERO)
				_ok((m["filas"] as PackedStringArray)[c.y][c.x] == "#" and d != Vector2i.ZERO and _tierra(m, c + d), que + ": metida en un muro, mirando al suelo (mira=%s)" % String(cl.get("mira", "")))
	# La Coca sin agua honda no se pone y lo dice (salas sin charcas ni barreras: no hay ni una casilla de agua).
	var sin_agua: Dictionary = _gen(_par("salas", "cueva", 7, {"charcas": 0, "barreras": 0, "enemigos": 0.0}), [{"que": "enemigo", "tipo": "coca", "c": Vector2i(20, 17)}])
	var hay_agua: bool = "".join(sin_agua["filas"]).contains("~")
	_ok(not hay_agua and (sin_agua["anadidos"] as Array).is_empty() and " ".join(PackedStringArray(sin_agua["avisos"])).contains("AGUA HONDA"),
		"4 la Coca en un mapa sin agua no se pone y avisa de que necesita agua honda", ("hay agua; " if hay_agua else "") + " | ".join(PackedStringArray(sin_agua["avisos"])))


func _suelo_cerca(m: Dictionary, c: Vector2i) -> Vector2i:
	var filas: PackedStringArray = m["filas"]
	for radio in range(0, 8):
		for dy in range(-radio, radio + 1):
			for dx in range(-radio, radio + 1):
				var v: Vector2i = c + Vector2i(dx, dy)
				if v.y >= 1 and v.y < filas.size() - 1 and v.x >= 1 and v.x < filas[v.y].length() - 1 and filas[v.y][v.x] == ".":
					return v
	return c


func _celdas(txt: String) -> Array:
	var res: Array = []
	for t in txt.split("+", false):
		if t.contains(".."):
			var ab: PackedStringArray = t.split("..")
			var a: Array = _celdas(ab[0])
			var b: Array = _celdas(ab[1])
			if a.size() == 1 and b.size() == 1:
				for y in range((a[0] as Vector2i).y, (b[0] as Vector2i).y + 1):
					for x in range((a[0] as Vector2i).x, (b[0] as Vector2i).x + 1):
						res.append(Vector2i(x, y))
			continue
		var xy: PackedStringArray = t.split(",")
		if xy.size() == 2 and xy[0].is_valid_int() and xy[1].is_valid_int():
			res.append(Vector2i(xy[0].to_int(), xy[1].to_int()))
	return res


func _camino_pisable(m: Dictionary, camino: Array) -> bool:
	for i in range(camino.size()):
		var a: Vector2i = camino[i]
		var b: Vector2i = camino[(i + 1) % camino.size()]
		if a.x != b.x and a.y != b.y:
			return false
		var paso: Vector2i = Vector2i(signi(b.x - a.x), signi(b.y - a.y))
		var c: Vector2i = a
		while c != b:
			if not _tierra(m, c):
				return false
			c += paso
		if not _tierra(m, b):
			return false
	return true


## Las claves de una pieza que no casan con `Puzle3D.CLAVES[tipo]`: clave desconocida o valor que no es de su clase (s:…, b, f, id, celdas).
func _claves_malas(pz: Dictionary, ids: Dictionary, m: Dictionary) -> PackedStringArray:
	var malas: PackedStringArray = PackedStringArray()
	var tabla: Dictionary = _claves_puzle.get(String(pz["tipo"]), {})
	if not _claves_puzle.has(String(pz["tipo"])):
		malas.append("el tipo «%s» no está en Puzle3D.CLAVES" % String(pz["tipo"]))
		return malas
	for k in (pz["claves"] as Dictionary):
		var v: String = String(pz["claves"][k])
		if not tabla.has(k):
			malas.append("%s (no es clave de %s)" % [k, String(pz["tipo"])])
			continue
		var clase: String = String(tabla[k])
		var bien: bool = true
		if clase.begins_with("s:"):
			bien = clase.substr(2).split("|").has(v)
		elif clase == "b":
			bien = v == "si" or v == "no"
		elif clase == "f":
			bien = v.is_valid_float()
		elif clase == "id":
			bien = ids.has(v)
		elif clase == "celdas":
			bien = not _celdas(v).is_empty()
			for c in _celdas(v):
				bien = bien and (c as Vector2i).y >= 0 and (c as Vector2i).y < (m["filas"] as PackedStringArray).size()
		if not bien:
			malas.append("%s=%s (pide %s)" % [k, v, clase])
	return malas
