extends SceneTree
## Prueba de la FASE 1 del generador de mapas (2/12/2026, docs/ANALISIS_GENERADOR_2026-12-02.md), sin ventana y sin escribir nada en el repo:
##   godot --headless --path . --script res://herramientas/prueba_generador_fases.gd
## A · Un dado por etapa (`v` = 2): cambiar charcas, jarrones o braseros no mueve enemigos ni puzles; otra tirada de una sala solo cambia esa sala;
##     otra tirada de enemigos no cambia puzles, barreras ni cofres; una sala fijada no cambia con tiradas globales; un puzle a mano no cambia las demás salas;
##     `salas_vacias` deja la sala sin nada.
## B · Plano congelado: `generar(p)` y `generar(p, …, plano = foto_plano())` dan lo mismo en los cuatro algoritmos, con varias semillas, en v1 y v2; también
##     tras pasar el plano por JSON y por el .txt del exportador (ida y vuelta); con el plano congelado la semilla no mueve muros; un plano que no cuadra da error.
## C · `reanclar` (pareja por centro, por solape y huérfano) y la lista `huerfanos`.
## D · `alternativas_para` (todas caben de verdad), `casilla_de_entrada` (pisable, dentro de la sala, alcanzable) y `sala_en`.

const Generador = preload("res://herramientas/generador_mapas/generador_mazmorra.gd")
const Exportador = preload("res://herramientas/generador_mapas/exportador_mapa.gd")
const ENEMIGOS: Array[String] = ["guerrero", "arquero", "limo", "golem", "chaman", "mouro", "elemental", "gatopedro", "verraco", "asesino"]
const COFRES: Array[String] = ["cofre_tesoro", "cofre_llave", "cofre_comun", "cofre_epico", "cofre_legendario"]
## El mapa de las pruebas de A: salas medianas, dos puzles, barreras y charcas.
const BASE_A: Dictionary = {"algoritmo": "salas", "semilla": 5, "ancho": 50, "alto": 44, "sala_min": 3, "sala_max": 5, "v": 2, "puzles": 2, "barreras": 2,
	"charcas": 40, "salas_cerradas": 50, "enemigos": 1.5}

var _fallos: int = 0
var _hechas: int = 0


func _initialize() -> void:
	var t0: int = Time.get_ticks_msec()
	_plano_congelado()
	_plano_que_no_cuadra()
	_dados_por_etapa()
	_sala_fijada()
	_puzle_a_mano()
	_salas_vacias()
	_reanclar()
	_huerfanos()
	_alternativas()
	_casilla_de_entrada()
	_independencia()
	print("%d comprobaciones en %d ms" % [_hechas, Time.get_ticks_msec() - t0])
	print("FALLOS: %d" % _fallos)
	quit(1 if _fallos > 0 else 0)


func _ok(cond: bool, que: String) -> void:
	_hechas += 1
	if cond:
		print("OK " + que)
	else:
		_fallos += 1
		print("FALLO " + que)


func _gen(par: Dictionary, puzles_mano: Dictionary = {}, plano: Dictionary = {}, movidos: Dictionary = {}) -> Array:
	var g: RefCounted = Generador.new()
	var m: Dictionary = g.generar(par.duplicate(true), {}, {}, puzles_mano, movidos, [], [], plano)
	return [g, m]


## El texto del mapa sin la fecha y sin las líneas del plano congelado (para comparar un mapa generado desde la semilla con el mismo desde su plano).
func _texto(m: Dictionary) -> String:
	var l: PackedStringArray = PackedStringArray()
	for linea in Exportador._sin_fecha(Exportador.texto_mapa(m)).split("\n"):
		if not String(linea).begins_with("; plano "):
			l.append(linea)
	return "\n".join(l)


func _cosas(m: Dictionary, tipos: Array) -> Array:
	var res: Array = []
	for o in m["objetos"]:
		if tipos.is_empty() or tipos.has(String(o["tipo"])):
			res.append("%d,%d,%s" % [int(o["c"].x), int(o["c"].y), String(o["tipo"])])
	res.sort()
	return res


func _puzles(m: Dictionary) -> String:
	var ks: Array = (m["puzles"] as Dictionary).keys()
	ks.sort()
	var t: PackedStringArray = PackedStringArray()
	for k in ks:
		t.append("%d>%s" % [int(k), String(m["puzles"][k])])
	return " ".join(t)


## Las barreras: sus piezas y a qué activador quedan enlazadas.
func _barreras(m: Dictionary) -> Array:
	var res: Array = _cosas(m, ["puente", "puerta"])
	for e in m["enlaces"]:
		res.append("%s<%s" % [String(e["a_id"]), String(e["de_id"])])
	res.sort()
	return res


func _sala(m: Dictionary, id: int) -> Dictionary:
	for s in m["salas"]:
		if int(s["id"]) == id:
			return s
	return {}


## Lo que hay en el mapa dentro (o fuera) de un rectángulo: los objetos y las letras del plano.
func _zona(m: Dictionary, r: Rect2i, dentro: bool) -> Array:
	var res: Array = []
	for o in m["objetos"]:
		if r.has_point(o["c"]) == dentro:
			res.append("o %d,%d,%s" % [int(o["c"].x), int(o["c"].y), String(o["tipo"])])
	var filas: PackedStringArray = m["filas"]
	for y in range(filas.size()):
		for x in range(filas[y].length()):
			if r.has_point(Vector2i(x, y)) == dentro:
				res.append("%s" % filas[y][x])
	res.sort()
	return res


func _comparar(a: Array, b: Array) -> bool:
	return a == b


# ---------------------------------------------------------------------------------------------------------------------
# B · Plano congelado

func _plano_congelado() -> void:
	var casos: Array = []
	for alg in ["salas", "cueva", "pagina", "bosque"]:
		for sem in [3, 11, 29]:
			var par: Dictionary = {"algoritmo": alg, "semilla": sem, "ancho": 36, "alto": 32, "puzles": 2, "barreras": 1}
			if alg == "bosque" and sem == 11:
				par.merge({"salida_a": "A:b,C:d", "paso_tierra": 1, "ancho": 44, "alto": 38})          # el paso de tierra deja estado propio (precipicio)
			if alg == "pagina" and sem == 29:
				par.merge({"muros_interiores": "finos", "salas_grandes": "8x6"})                      # tabiques finos y sala grande tallada aparte
			casos.append(par)
	for par in casos:
		for v in [1, 2]:
			var pv: Dictionary = par.duplicate()
			pv["v"] = v
			var quien: String = "%s semilla %d v%d" % [String(pv["algoritmo"]), int(pv["semilla"]), v]
			var r1: Array = _gen(pv)
			var m1: Dictionary = r1[1]
			var foto: Dictionary = (r1[0] as RefCounted).foto_plano()
			var r2: Array = _gen(pv, {}, foto)
			var m2: Dictionary = r2[1]
			_ok(not foto.is_empty() and (m2["errores"] as PackedStringArray).size() == (m1["errores"] as PackedStringArray).size()
				and _texto(m1) == _texto(m2) and m1["avisos"] == m2["avisos"] and m1["objetos"] == m2["objetos"], "B mismo mapa con el plano congelado: " + quien)
			# Por JSON (como lo guarda la interfaz o el .txt).
			var por_json: Variant = Exportador._enteros(JSON.parse_string(JSON.stringify(foto, "", true, true)))
			var m3: Dictionary = _gen(pv, {}, por_json)[1]
			_ok(_texto(m1) == _texto(m3), "B mismo mapa con el plano pasado por JSON: " + quien)
			# Ida y vuelta por el exportador: el .txt guarda el plano y de él sale el mismo mapa y el mismo texto.
			var txt: String = Exportador.texto_mapa(m2)
			var leido: Dictionary = Exportador.plano_de(txt)
			var m4: Dictionary = Exportador.generar_desde_texto(txt)
			_ok(txt.contains("; plano v1 ") and leido == foto and not m4.is_empty() and Exportador._sin_fecha(Exportador.texto_mapa(m4)) == Exportador._sin_fecha(txt)
				and Exportador._sin_fecha(Exportador._regenerado(txt)) == Exportador._sin_fecha(txt), "B ida y vuelta por el .txt (`; plano`): " + quien)
			if alg_es(pv, "salas") and int(pv["semilla"]) == 3:
				print("   (el plano de %s ocupa %d caracteres en el .txt)" % [quien, _largo_plano(txt)])
	# Con el plano congelado, otra semilla no mueve ningún muro (sin contenido que ponga paredes: ni puzles, ni barreras, ni charcas).
	for alg in ["salas", "cueva", "pagina", "bosque"]:
		var par: Dictionary = {"algoritmo": alg, "semilla": 4, "ancho": 36, "alto": 32, "puzles": 0, "barreras": 0, "charcas": 0, "v": 2}
		var r1: Array = _gen(par)
		var foto: Dictionary = (r1[0] as RefCounted).foto_plano()
		var otra: Dictionary = par.duplicate()
		otra["semilla"] = 999
		var m_otra: Dictionary = _gen(otra, {}, foto)[1]
		var m_libre: Dictionary = _gen(otra)[1]
		_ok(_muros(r1[1]) == _muros(m_otra) and (m_otra["errores"] as PackedStringArray).is_empty(), "B con el plano congelado, otra semilla no mueve muros: " + alg)
		_ok(_muros(m_libre) != _muros(r1[1]), "B (control) sin plano congelado, otra semilla sí cambia el plano: " + alg)
	# La foto de un mapa generado desde un plano es ese plano.
	var rr: Array = _gen({"algoritmo": "salas", "semilla": 8, "ancho": 30, "alto": 26})
	var f0: Dictionary = (rr[0] as RefCounted).foto_plano()
	var rr2: Array = _gen({"algoritmo": "salas", "semilla": 8, "ancho": 30, "alto": 26}, {}, f0)
	_ok((rr2[0] as RefCounted).foto_plano() == f0 and (rr2[1]["plano"] as Dictionary) == f0 and (rr[1]["plano"] as Dictionary).is_empty(),
		"B foto_plano tras generar desde un plano = ese plano; el resultado lleva `plano` solo si se generó desde uno")


func alg_es(par: Dictionary, alg: String) -> bool:
	return String(par["algoritmo"]) == alg


func _largo_plano(txt: String) -> int:
	var n: int = 0
	for l in txt.split("\n"):
		if String(l).begins_with("; plano "):
			n += String(l).length()
	return n


## Dónde hay pared (todo lo demás, igual).
func _muros(m: Dictionary) -> String:
	var t: String = ""
	for f in m["filas"]:
		for i in range(String(f).length()):
			t += "#" if String(f)[i] == "#" else "."
		t += "\n"
	return t


func _plano_que_no_cuadra() -> void:
	var par: Dictionary = {"algoritmo": "salas", "semilla": 2, "ancho": 30, "alto": 26}
	var foto: Dictionary = (_gen(par)[0] as RefCounted).foto_plano()
	var otro: Dictionary = par.duplicate()
	otro["ancho"] = 34
	var m: Dictionary = _gen(otro, {}, foto)[1]
	var libre: Dictionary = _gen(otro)[1]
	_ok("\n".join(m["errores"]).contains("El plano congelado mide 30 × 26") and m["filas"] == libre["filas"],
		"B un plano congelado de otro tamaño: error claro en `errores` y el plano sale de la semilla")
	var otro2: Dictionary = par.duplicate()
	otro2["algoritmo"] = "cueva"
	var m2: Dictionary = _gen(otro2, {}, foto)[1]
	_ok("\n".join(m2["errores"]).contains("es del algoritmo «salas»"), "B un plano congelado de otro algoritmo: error claro")


# ---------------------------------------------------------------------------------------------------------------------
# A · Un dado por etapa

func _dados_por_etapa() -> void:
	_dados_en(BASE_A, true)
	_dados_en({"algoritmo": "salas", "semilla": 17, "ancho": 50, "alto": 44, "sala_min": 3, "sala_max": 5, "v": 2, "puzles": 3, "barreras": 2, "charcas": 40, "enemigos": 1.5}, false)
	_dados_en({"algoritmo": "pagina", "semilla": 21, "ancho": 50, "alto": 44, "n_salas": 12, "lado_min": 5, "lado_max": 9, "v": 2, "puzles": 2, "barreras": 2, "charcas": 40, "enemigos": 1.5}, false)
	_dados_en({"algoritmo": "cueva", "semilla": 8, "ancho": 50, "alto": 44, "v": 2, "puzles": 2, "barreras": 1, "enemigos": 1.5}, false)


func _dados_en(par_base: Dictionary, con_control: bool) -> void:
	var rb: Array = _gen(par_base)
	var base: Dictionary = rb[1]
	var foto: Dictionary = (rb[0] as RefCounted).foto_plano()
	var quien: String = "%s %d" % [String(par_base["algoritmo"]), int(par_base["semilla"])]
	print("   (mapa %s: puzles %s, %d enemigos, %d piezas de barrera)" % [quien, _puzles(base), _cosas(base, ENEMIGOS).size(), _barreras(base).size()])
	_ok(not _cosas(base, ENEMIGOS).is_empty() and not (base["puzles"] as Dictionary).is_empty(), "A el mapa %s tiene enemigos y puzles" % quien)
	# (1) charcas, jarrones y braseros no mueven enemigos ni cambian qué puzle hay en cada sala.
	for cambio in [{"charcas": 0}, {"charcas": 100}, {"jarrones": 0.0}, {"jarrones": 3.0}, {"braseros": 0.0}, {"braseros": 3.0}]:
		var par: Dictionary = par_base.duplicate()
		par.merge(cambio, true)
		var m: Dictionary = _gen(par, {}, foto)[1]
		_ok(_cosas(m, ENEMIGOS) == _cosas(base, ENEMIGOS) and _puzles(m) == _puzles(base), "A(1) %s: %s no mueve enemigos ni puzles" % [quien, str(cambio)])
	if con_control:
		# Control: con v1, subir las charcas sí recolocaba a los goblins (lo que se arregla).
		var v1: Dictionary = par_base.duplicate()
		v1["v"] = 1
		var v1b: Dictionary = v1.duplicate()
		v1b["charcas"] = 100
		_ok(_cosas(_gen(v1)[1], ENEMIGOS) != _cosas(_gen(v1b)[1], ENEMIGOS), "A(1) (control) con v1, subir las charcas sí mueve los enemigos")
	# (2) otra tirada de una sala solo cambia esa sala. Una sala con enemigos, sin puzle y sin puertas compartidas con otra sala (un cerrojo en
	# una puerta compartida decide el de la vecina: dependencia conocida, ver el comentario de `_poblar`). Si el mapa no tiene ninguna, se dice y se salta.
	var x: int = _sala_aislada_con_enemigos(base)
	if x < 0:
		print("   (mapa %s: ninguna sala con enemigos y sin puertas compartidas; A(2) no se prueba aquí)" % quien)
	else:
		var r: Rect2i = (_sala(base, x)["rect"] as Rect2i).grow(1)
		var algo_cambia: bool = false
		for n in range(1, 6):
			var par: Dictionary = par_base.duplicate(true)
			par["tiradas"] = {str(x): n}
			var m: Dictionary = _gen(par, {}, foto)[1]
			_ok(_zona(m, r, false) == _zona(base, r, false), "A(2) tiradas[%d] = %d no cambia nada fuera de la sala" % [x, n])
			algo_cambia = algo_cambia or _zona(m, r, true) != _zona(base, r, true)
		_ok(algo_cambia, "A(2) y dentro de la sala %d sí cambia algo en alguna de las 5 tiradas" % x)
	# (3) otra tirada de enemigos no cambia puzles, barreras ni cofres.
	var pe: Dictionary = par_base.duplicate(true)
	pe["semillas"] = {"enemigos": 1}
	var me: Dictionary = _gen(pe, {}, foto)[1]
	_ok(_puzles(me) == _puzles(base) and _barreras(me) == _barreras(base) and _cosas(me, COFRES) == _cosas(base, COFRES), "A(3) semillas.enemigos + 1 no cambia puzles, barreras ni cofres")
	_ok(_cosas(me, ENEMIGOS) != _cosas(base, ENEMIGOS), "A(3) y sí cambia los enemigos")
	var pp: Dictionary = par_base.duplicate(true)
	pp["semillas"] = {"decorado": 1, "charcas": 1}
	var md: Dictionary = _gen(pp, {}, foto)[1]
	_ok(_puzles(md) == _puzles(base) and _barreras(md) == _barreras(base) and _cosas(md, ENEMIGOS) == _cosas(base, ENEMIGOS), "A(3) otra tirada de decorado y charcas no cambia puzles, barreras ni enemigos")


func _sala_aislada_con_enemigos(m: Dictionary) -> int:
	for s in m["salas"]:
		var id: int = int(s["id"])
		if int(s["enemigos"]) == 0 or (m["puzles"] as Dictionary).has(id) or s.has("activador"):
			continue
		var compartida: bool = false
		for pu in m["puertas"]:
			if (pu["salas"] as Array).has(id) and (pu["salas"] as Array).size() > 1:
				compartida = true
		if not compartida:
			return id
	return -1


func _sala_fijada() -> void:
	var rb: Array = _gen(BASE_A)
	var gb: RefCounted = rb[0]
	var base: Dictionary = rb[1]
	var foto: Dictionary = gb.foto_plano()
	# Una sala de combate (con enemigos) y una de puzle, fijadas tal como están.
	var f_enem: int = -1
	var f_pz: int = -1
	for s in base["salas"]:
		var id: int = int(s["id"])
		if f_enem < 0 and int(s["enemigos"]) > 0 and not (base["puzles"] as Dictionary).has(id) and not s.has("activador"):
			f_enem = id
		if f_pz < 0 and (base["puzles"] as Dictionary).has(id):
			f_pz = id
	_ok(f_enem >= 0 and f_pz >= 0, "A(4) hay sala de enemigos (%d) y de puzle (%d) que fijar" % [f_enem, f_pz])
	if f_enem < 0 or f_pz < 0:
		return
	var fijas: Dictionary = {str(f_enem): gb.fijar_sala(f_enem), str(f_pz): gb.fijar_sala(f_pz)}
	_ok(String((fijas[str(f_pz)] as Dictionary).get("puzle", "")) == String(base["puzles"][f_pz]), "A(4) fijar_sala guarda la plantilla de la sala de puzle")
	var re: Rect2i = (_sala(base, f_enem)["rect"] as Rect2i)
	var rp: Rect2i = (_sala(base, f_pz)["rect"] as Rect2i)
	var par: Dictionary = BASE_A.duplicate(true)
	par["salas_fijas"] = fijas
	var mf: Dictionary = _gen(par, {}, foto)[1]
	_ok(_zona(mf, re, true) == _zona(base, re, true) and _zona(mf, rp, true) == _zona(base, rp, true), "A(4) fijarlas no las cambia")
	# Por el .txt (la línea `; generador` guarda las semillas como números de JSON).
	var par_txt: Dictionary = Exportador._tipar(Exportador.parametros_de(Exportador.texto_mapa(mf)))
	_ok(par_txt["salas_fijas"] == fijas, "A(4) `salas_fijas` sale igual del .txt")
	for tirada in [{"enemigos": 1}, {"enemigos": 2, "decorado": 1, "charcas": 1}, {"puzles": 1}, {"puzles": 3, "enemigos": 5, "cofres": 1, "campamentos": 1}]:
		var pt: Dictionary = par.duplicate(true)
		pt["semillas"] = tirada
		var mt: Dictionary = _gen(pt, {}, foto)[1]
		_ok(_zona(mt, re, true) == _zona(base, re, true), "A(4) la sala fijada %d no cambia con semillas %s" % [f_enem, str(tirada)])
		_ok(String((mt["puzles"] as Dictionary).get(f_pz, "")) == String(base["puzles"][f_pz]), "A(4) la sala de puzle fijada %d conserva su plantilla con semillas %s" % [f_pz, str(tirada)])
	var pt2: Dictionary = par.duplicate(true)
	pt2["tiradas"] = {str(f_enem): 3}
	_ok(_zona(_gen(pt2, {}, foto)[1], re, true) == _zona(base, re, true), "A(4) ni con una tirada propia (la sala fijada la ignora)")


func _puzle_a_mano() -> void:
	# Sin barreras: los activadores de barrera son plantillas y se sitúan según los puzles (dependencia conocida).
	var par: Dictionary = BASE_A.duplicate(true)
	par["barreras"] = 0
	var rb: Array = _gen(par)
	var gb: RefCounted = rb[0]
	var base: Dictionary = rb[1]
	var foto: Dictionary = gb.foto_plano()
	var h: int = -1
	for s in base["salas"]:
		if String(s["rol"]) in ["", "combate"] and not (base["puzles"] as Dictionary).has(int(s["id"])):
			h = int(s["id"])
			break
	_ok(h >= 0, "A(5) hay una sala libre donde poner un puzle a mano (%d)" % h)
	if h < 0:
		return
	var usadas: Array = (base["puzles"] as Dictionary).values()
	var cid: String = ""
	for c in gb.alternativas_para(h):
		if not usadas.has(c):
			cid = String(c)
			break
	_ok(cid != "", "A(5) hay una plantilla que cabe en la sala %d y no usa otra sala (%s)" % [h, cid])
	if cid == "":
		return
	var m: Dictionary = _gen(par, {h: cid}, foto)[1]
	var r: Rect2i = (_sala(base, h)["rect"] as Rect2i).grow(1)
	var r2: Rect2i = (_sala(m, h)["rect"] as Rect2i).grow(1)         # la plantilla puede agrandar la sala
	var fuera_base: Array = _cosas(base, ENEMIGOS).filter(func(t: String) -> bool: return not r2.has_point(_casilla(t)) and not r.has_point(_casilla(t)))
	var fuera_m: Array = _cosas(m, ENEMIGOS).filter(func(t: String) -> bool: return not r2.has_point(_casilla(t)) and not r.has_point(_casilla(t)))
	var otros_base: Dictionary = (base["puzles"] as Dictionary).duplicate()
	var otros_m: Dictionary = (m["puzles"] as Dictionary).duplicate()
	otros_m.erase(h)
	_ok(String(m["puzles"].get(h, "")) == cid and otros_m == otros_base and fuera_m == fuera_base,
		"A(5) un puzle a mano en la sala %d no cambia los puzles ni los enemigos de las demás salas" % h)


func _casilla(t: String) -> Vector2i:
	var p: PackedStringArray = t.split(",")
	return Vector2i(p[0].to_int(), p[1].to_int())


func _salas_vacias() -> void:
	var rb: Array = _gen(BASE_A)
	var base: Dictionary = rb[1]
	var foto: Dictionary = (rb[0] as RefCounted).foto_plano()
	var ids: Array = []
	for s in base["salas"]:
		if int(s["enemigos"]) > 0 or (base["puzles"] as Dictionary).has(int(s["id"])):
			if not s.has("activador") or (base["puzles"] as Dictionary).has(int(s["id"])):
				ids.append(int(s["id"]))
	var par: Dictionary = BASE_A.duplicate(true)
	par["barreras"] = 0
	par["salas_vacias"] = ids
	var m: Dictionary = _gen(par, {}, foto)[1]
	var mal: Array = []
	for id in ids:
		var s: Dictionary = _sala(m, id)
		var rr: Rect2i = s["rect"]
		if (m["puzles"] as Dictionary).has(id):
			mal.append("%d con puzle" % id)
		for o in m["objetos"]:
			if rr.has_point(o["c"]) and String(o["tipo"]) in ["guerrero", "arquero", "jarron", "brasero"]:
				mal.append("%d con %s" % [id, String(o["tipo"])])
	_ok(not ids.is_empty() and mal.is_empty(), "A `salas_vacias` %s: sin puzle, enemigos, braseros ni jarrones %s" % [str(ids), str(mal)])


# ---------------------------------------------------------------------------------------------------------------------
# C · Identidad de las salas

func _reanclar() -> void:
	var viejas: Array = [{"id": 0, "rect": Rect2i(0, 0, 10, 10)}, {"id": 1, "rect": Rect2i(20, 0, 7, 6)}, {"id": 2, "rect": Rect2i(40, 40, 4, 4)},
		{"id": 3, "rect": [50, 0, 6, 6]}, {"id": 4, "rect": Rect2i(60, 0, 4, 4), "viva": false}]
	var nuevas: Array = [{"id": 7, "rect": Rect2i(24, 0, 6, 6)}, {"id": 5, "rect": Rect2i(1, 1, 9, 9)}, {"id": 9, "rect": Rect2i(53, 0, 6, 6)}, {"id": 8, "rect": Rect2i(2, 2, 3, 3)}]
	var r: Dictionary = Generador.reanclar(viejas, nuevas)
	_ok(int(r["pares"].get(0, -1)) == 5, "C reanclar: la que contiene el centro (0 → 5, no 8)")
	_ok(int(r["pares"].get(1, -1)) == 7, "C reanclar: por solape sin contener el centro (1 → 7)")
	_ok((r["huerfanos"] as Array).has(2) and not (r["pares"] as Dictionary).has(2), "C reanclar: sin pareja = huérfana (2)")
	_ok(int(r["pares"].get(3, -1)) == 9, "C reanclar: `rect` como [x, y, ancho, alto] (3 → 9, la contiene)")
	_ok(not (r["pares"] as Dictionary).has(4) and not (r["huerfanos"] as Array).has(4), "C reanclar: se salta las salas no vivas")
	# Un mapa contra sí mismo: cada sala con la suya. Y contra el mismo plano con otra semilla de forma: todas emparejadas sin repetir.
	var m: Dictionary = _gen({"algoritmo": "pagina", "semilla": 6, "ancho": 40, "alto": 36})[1]
	var mismo: Dictionary = Generador.reanclar(m["salas"], m["salas"])
	var bien: bool = (mismo["huerfanos"] as Array).is_empty()
	for s in m["salas"]:
		bien = bien and int(mismo["pares"].get(int(s["id"]), -1)) == int(s["id"])
	_ok(bien, "C reanclar un mapa consigo mismo: cada sala con la suya")
	var m2: Dictionary = _gen({"algoritmo": "pagina", "semilla": 6, "ancho": 40, "alto": 36, "lado_max": 7})[1]
	var otra: Dictionary = Generador.reanclar(m["salas"], m2["salas"])
	var destinos: Array = (otra["pares"] as Dictionary).values()
	var sin_repetir: bool = true
	for d in destinos:
		sin_repetir = sin_repetir and destinos.count(d) == 1
	_ok(sin_repetir and (otra["pares"] as Dictionary).size() + (otra["huerfanos"] as Array).size() == (m["salas"] as Array).size(),
		"C reanclar con el plano cambiado: %d parejas sin repetir sala nueva y %d huérfanas" % [(otra["pares"] as Dictionary).size(), (otra["huerfanos"] as Array).size()])


func _huerfanos() -> void:
	var rb: Array = _gen(BASE_A, {999: "braseros_premio"}, {}, {Vector2i(1, 1): Vector2i(5, 5)})
	var hs: Array = (rb[0] as RefCounted).huerfanos
	var pz: bool = false
	var mv: bool = false
	for h in hs:
		pz = pz or (String(h["tipo"]) == "puzle" and String(h["clave"]) == "999")
		mv = mv or (String(h["tipo"]) == "movido" and String(h["clave"]) == "1,1")
	_ok(pz and mv and (rb[1]["huerfanos"] as Array) == hs, "C los retoques que no encajan quedan en `huerfanos` (puzle en sala 999, movido desde 1,1): %s" % str(hs))


# ---------------------------------------------------------------------------------------------------------------------
# D · Consultas para la interfaz

func _alternativas() -> void:
	for par in [BASE_A, {"algoritmo": "pagina", "semilla": 12, "ancho": 44, "alto": 40, "n_salas": 8, "lado_min": 6, "lado_max": 10, "puzles": 1, "v": 2}]:
		var rb: Array = _gen(par)
		var gb: RefCounted = rb[0]
		var base: Dictionary = rb[1]
		var probadas: int = 0
		for s in base["salas"]:
			var id: int = int(s["id"])
			if probadas >= 2:
				break
			if String(s["rol"]) == "inicio":
				_ok(gb.alternativas_para(id).is_empty(), "D alternativas_para la sala del inicio: ninguna")
				continue
			if not String(s["rol"]) in ["", "combate", "puzle"] or s.has("jefe_mano") or s.has("camp_mano"):
				continue
			var alts: Array = gb.alternativas_para(id)
			if alts.is_empty():
				continue
			probadas += 1
			var mal: Array = []
			for cid in alts.slice(0, 5):
				var m: Dictionary = _gen(par, {id: cid})[1]
				var dice_no: bool = "\n".join(m["avisos"]).contains("no se ha podido poner en la sala %d" % id)
				if dice_no or String((m["puzles"] as Dictionary).get(id, "")) != String(cid):
					mal.append(cid)
			_ok(mal.is_empty(), "D alternativas_para(%d) en %s: %d plantillas; las 5 primeras caben de verdad puestas a mano %s" % [id, String(par["algoritmo"]), alts.size(), str(mal)])
			_ok(gb.alternativas_para(id) == alts, "D alternativas_para(%d) no toca el mapa (sale igual dos veces)" % id)
		_ok(probadas > 0, "D alternativas_para: alguna sala del mapa %s admite plantillas" % String(par["algoritmo"]))


func _casilla_de_entrada() -> void:
	for par in [BASE_A, {"algoritmo": "cueva", "semilla": 3, "ancho": 40, "alto": 34, "v": 2}, {"algoritmo": "bosque", "semilla": 3, "ancho": 40, "alto": 34},
			{"algoritmo": "pagina", "semilla": 9, "ancho": 40, "alto": 34, "puzles": 2}]:
		var rb: Array = _gen(par)
		var gb: RefCounted = rb[0]
		var m: Dictionary = rb[1]
		var dist: PackedInt32Array = gb._distancias(m["inicio"])
		var w: int = int(m["ancho"])
		var mal: Array = []
		var n: int = 0
		for s in m["salas"]:
			var id: int = int(s["id"])
			var c: Vector2i = gb.casilla_de_entrada(id)
			if c.x < 0:
				mal.append("%d sin casilla" % id)
				continue
			n += 1
			var fila: String = (m["filas"] as PackedStringArray)[c.y]
			var pisable: bool = gb._tipo(c) == Generador.SUELO and not gb._ocupada.has(c) and not "#~ SWATG".contains(fila[c.x])
			# 12/12 (MS-541): si la plantilla ocupa la sala entera, vale la casilla de DELANTE de una de sus puertas (fuera de la sala).
			var llena: bool = (gb._celdas_sala(s) as Array).all(func(q: Vector2i) -> bool: return gb._ocupada.has(q) or gb._bloqueos.has(q))
			var ante_puerta: bool = gb._puertas_de(id).any(func(pu: Dictionary) -> bool: return absi((pu["c"] as Vector2i).x - c.x) + absi((pu["c"] as Vector2i).y - c.y) == 1)
			var dentro: bool = (s["rect"] as Rect2i).has_point(c) and gb.sala_en(c) >= 0
			if not pisable or dist[c.y * w + c.x] < 0 or not (dentro or (llena and ante_puerta)):
				mal.append("%d en %s (%s)" % [id, str(c), fila[c.x]])
		_ok(n > 0 and mal.is_empty(), "D casilla_de_entrada en las %d salas de %s: pisable, libre, dentro de la sala y alcanzable %s" % [n, String(par["algoritmo"]), str(mal)])
	var m0: Dictionary = _gen(BASE_A)[1]
	var gb0: RefCounted = Generador.new()
	gb0.generar(BASE_A.duplicate(true))
	_ok(gb0.sala_en(Vector2i(0, 0)) == -1 and gb0.casilla_de_entrada(999) == Vector2i(-1, -1), "D sala_en fuera de toda sala = -1; casilla_de_entrada de una sala que no existe = (-1, -1)")
	var s0: Dictionary = m0["salas"][0]
	_ok(gb0.sala_en((s0["rect"] as Rect2i).get_center()) >= 0, "D sala_en del centro de una sala la encuentra")


# ---------------------------------------------------------------------------------------------------------------------
# E · Independencia (3/12, fallos que encontró la interfaz de la fase 1): (1) una sala fijada no cambia con `semillas.barreras` ni `semillas.puzles`;
# (2) las charcas no se mueven con `semillas.enemigos`; (3) `tiradas` de una sala no cambia los cerrojos de otras; (4) `fijar_sala` también congela los
# recolectables y el cofre del tesoro; (5) `inicio_en` pone la S donde se pide sin cambiar nada más.

const MAPAS_E: Array = [
	{"algoritmo": "salas", "semilla": 5, "ancho": 50, "alto": 44, "sala_min": 3, "sala_max": 5, "v": 2, "puzles": 2, "barreras": 2, "charcas": 40, "salas_cerradas": 50, "enemigos": 1.5, "recolectables": 1.0},
	{"algoritmo": "salas", "semilla": 17, "ancho": 50, "alto": 44, "sala_min": 3, "sala_max": 5, "v": 2, "puzles": 3, "barreras": 2, "charcas": 60, "salas_cerradas": 70, "enemigos": 1.5, "recolectables": 1.0},
	{"algoritmo": "pagina", "semilla": 21, "ancho": 50, "alto": 44, "n_salas": 12, "lado_min": 5, "lado_max": 9, "v": 2, "puzles": 2, "barreras": 2, "charcas": 60, "salas_cerradas": 70, "enemigos": 1.5, "recolectables": 1.0},
]


func _agua(m: Dictionary) -> Array:
	var res: Array = []
	var filas: PackedStringArray = m["filas"]
	for y in range(filas.size()):
		for x in range(filas[y].length()):
			if filas[y][x] == "~":
				res.append(Vector2i(x, y))
	return res


func _independencia() -> void:
	for par_base in MAPAS_E:
		var rb: Array = _gen(par_base)
		var gb: RefCounted = rb[0]
		var base: Dictionary = rb[1]
		var foto: Dictionary = gb.foto_plano()
		var quien: String = "%s %d" % [String(par_base["algoritmo"]), int(par_base["semilla"])]
		# (1) y (4): cada sala sin papel de mapa (enemigos, puzle, tesoro…), fijada: nada cambia dentro de su rectángulo con otras tiradas de barreras o puzles.
		var fijas: Dictionary = {}
		for s in base["salas"]:
			if String(s["rol"]) != "inicio":
				fijas[str(int(s["id"]))] = gb.fijar_sala(int(s["id"]))
		var pf: Dictionary = par_base.duplicate(true)
		pf["salas_fijas"] = fijas
		var mf: Dictionary = _gen(pf, {}, foto)[1]
		var mal1: Array = []
		for tirada in [{"barreras": 1}, {"barreras": 2}, {"barreras": 3}, {"puzles": 1}, {"puzles": 2}, {"cofres": 1}, {"enemigos": 1, "charcas": 1, "decorado": 1}]:
			var pt: Dictionary = pf.duplicate(true)
			pt["semillas"] = tirada
			var mt: Dictionary = _gen(pt, {}, foto)[1]
			for s in mf["salas"]:
				if not fijas.has(str(int(s["id"]))):
					continue
				var r: Rect2i = s["rect"]
				if _zona(mt, r, true) != _zona(mf, r, true):
					var za: Array = _zona(mf, r, true).filter(func(x: String) -> bool: return x.begins_with("o "))
					var zb: Array = _zona(mt, r, true).filter(func(x: String) -> bool: return x.begins_with("o "))
					mal1.append("sala %d con %s (antes %s, ahora %s)" % [int(s["id"]), str(tirada), str(za.filter(func(x): return not zb.has(x))), str(zb.filter(func(x): return not za.has(x)))])
		_ok(mal1.is_empty(), "E(1)(4) %s: con todas las salas fijadas, ninguna tirada global cambia nada dentro de ellas (recolectables y tesoro incluidos) %s" % [quien, str(mal1.slice(0, 6))])
		# (2) las charcas no se mueven con otra tirada de enemigos.
		var pe: Dictionary = par_base.duplicate(true)
		pe["semillas"] = {"enemigos": 1}
		var me: Dictionary = _gen(pe, {}, foto)[1]
		var agua_b: Array = gb._agua_charcas() if gb.has_method("_agua_charcas") else _agua(base)
		var ge: RefCounted = Generador.new()
		ge.generar(pe.duplicate(true), {}, {}, {}, {}, [], [], foto)
		var agua_e: Array = ge._agua_charcas() if ge.has_method("_agua_charcas") else _agua(me)
		_ok(agua_b == agua_e and _cosas(me, ENEMIGOS) != _cosas(base, ENEMIGOS), "E(2) %s: semillas.enemigos + 1 mueve los enemigos y no el agua de las charcas (%d casillas)" % [quien, agua_b.size()])
		# (3) otra tirada de una sala no cambia los cerrojos de las demás.
		var cerr_b: Array = _cosas(base, ["cerrojo"])
		var mal3: Array = []
		for s in base["salas"]:
			var id: int = int(s["id"])
			if int(s["enemigos"]) == 0:
				continue
			var r3: Rect2i = (s["rect"] as Rect2i).grow(1)
			for n in [1, 2, 3]:
				var p3: Dictionary = par_base.duplicate(true)
				p3["tiradas"] = {str(id): n}
				var m3: Dictionary = _gen(p3, {}, foto)[1]
				var fuera_b: Array = cerr_b.filter(func(t: String) -> bool: return not r3.has_point(_casilla(t)))
				var fuera_3: Array = _cosas(m3, ["cerrojo"]).filter(func(t: String) -> bool: return not r3.has_point(_casilla(t)))
				if fuera_b != fuera_3:
					mal3.append("tiradas[%d]=%d (antes %s, ahora %s; puzles %s → %s; barreras %s → %s)" % [id, n, str(fuera_b.filter(func(x): return not fuera_3.has(x))), str(fuera_3.filter(func(x): return not fuera_b.has(x))),
						_puzles(base), _puzles(m3), str(_barreras(base)), str(_barreras(m3))])
		_ok(mal3.is_empty(), "E(3) %s: otra tirada de una sala no cambia los cerrojos de puertas que no son suyas %s" % [quien, str(mal3.slice(0, 6))])
	# (5) `inicio_en`: la S donde se pide y nada más cambia.
	var rb5: Array = _gen(BASE_A)
	var base5: Dictionary = rb5[1]
	var foto5: Dictionary = (rb5[0] as RefCounted).foto_plano()
	var destino: Vector2i = Vector2i(-1, -1)
	for s in base5["salas"]:
		if String(s["rol"]) != "inicio" and destino.x < 0:
			destino = (rb5[0] as RefCounted).casilla_de_entrada(int(s["id"]))
	var p5: Dictionary = BASE_A.duplicate(true)
	p5["inicio_en"] = [destino.x, destino.y]
	var m5: Dictionary = _gen(p5, {}, foto5)[1]
	var filas_b: PackedStringArray = base5["filas"]
	var filas_5: PackedStringArray = m5["filas"]
	var solo_s: bool = filas_5[destino.y][destino.x] == "S" and (m5["inicio"] as Vector2i) == destino
	var otras: int = 0
	for y in range(filas_b.size()):
		for x in range(filas_b[y].length()):
			if filas_b[y][x] != filas_5[y][x] and Vector2i(x, y) != destino and Vector2i(x, y) != (base5["inicio"] as Vector2i):
				otras += 1
	var lineas_b: Array = Array(base5["lineas"]).filter(func(l: String) -> bool: return not l.begins_with("; pieza inicio "))
	var lineas_5: Array = Array(m5["lineas"]).filter(func(l: String) -> bool: return not l.begins_with("; pieza inicio "))
	_ok(solo_s and otras == 0 and lineas_b == lineas_5 and Exportador.validar(m5).is_empty(),
		"E(5) inicio_en %s: la S va ahí, el resto del plano y las líneas no cambian y el mapa vale (%d casillas distintas)" % [str(destino), otras])
	var p6: Dictionary = BASE_A.duplicate(true)
	p6["inicio_en"] = [0, 0]
	var m6: Dictionary = _gen(p6, {}, foto5)[1]
	_ok((m6["inicio"] as Vector2i) == (base5["inicio"] as Vector2i) and "\n".join(m6["avisos"]).contains("inicio_en"), "E(5) inicio_en en una pared: se queda donde estaba y se avisa")
	_fijar_con_barrera()


## E(6) (3/12, fallo que encontró la prueba de la interfaz): FIJAR una sala que toca una barrera (el puente 11,5 del claro 2 del bosque 8) no puede quitársela,
## y después ningún dado la cambia. Antes, las barreras de la tirada no podían tocar una sala fijada y la de la sala desaparecía al fijarla.
func _fijar_con_barrera() -> void:
	var mapas: Array = [{"algoritmo": "bosque", "semilla": 8, "ancho": 40, "alto": 40, "claros": 5, "v": 2, "kit": "pruebas", "estilo": "bosque", "barreras": 2,
		"puzles": 2, "b_precipicio": true, "rio": "ns", "agua": 8, "hierba_alta": 15}]
	mapas.append_array(MAPAS_E)
	var probadas: int = 0
	var mal: Array = []
	for par_base in mapas:
		var rb: Array = _gen(par_base)
		var gb: RefCounted = rb[0]
		var base: Dictionary = rb[1]
		var foto: Dictionary = gb.foto_plano()
		var barreras: Array = _cosas(base, ["puente", "puerta"])
		for s in base["salas"]:
			var r: Rect2i = s["rect"]
			# (las salas con papel de mapa, como el activador de una barrera, lo pierden al fijarse: `_reservada`; como en la interfaz, solo las demás)
			if not ["", "puzle", "combate"].has(String(s["rol"])) or s.has("activador") or barreras.filter(func(t: String) -> bool: return r.grow(1).has_point(_casilla(t))).is_empty():
				continue
			probadas += 1
			var pf: Dictionary = par_base.duplicate(true)
			pf["salas_fijas"] = {str(int(s["id"])): gb.fijar_sala(int(s["id"]))}
			var mf: Dictionary = _gen(pf, {}, foto)[1]
			var ba: Array = _cosas(base, ["puente", "puerta"]).filter(func(t: String) -> bool: return r.grow(1).has_point(_casilla(t)))
			var bf: Array = _cosas(mf, ["puente", "puerta"]).filter(func(t: String) -> bool: return r.grow(1).has_point(_casilla(t)))
			if ba != bf:
				mal.append("%s %d sala %d: al fijarla, barreras %s → %s" % [String(par_base["algoritmo"]), int(par_base["semilla"]), int(s["id"]), str(ba), str(bf)])
			# (y, ya fijada, ninguna tirada cambia nada dentro: lo que hay justo fuera de la sala puede vedar un sitio de recolectable al fijarla, no después)
			var za: Array = _zona(mf, r, true).filter(func(x: String) -> bool: return x.begins_with("o "))
			for tirada in [{"campamentos": 1}, {"cofres": 1, "enemigos": 1}, {"charcas": 1, "decorado": 1}, {"barreras": 1}, {"puzles": 1}]:
				var pt: Dictionary = pf.duplicate(true)
				pt["semillas"] = tirada
				var mt: Dictionary = _gen(pt, {}, foto)[1]
				var zb: Array = _zona(mt, r, true).filter(func(x: String) -> bool: return x.begins_with("o "))
				if za != zb:
					mal.append("%s %d sala %d con %s: falta %s, sobra %s" % [String(par_base["algoritmo"]), int(par_base["semilla"]), int(s["id"]), str(tirada),
						str(za.filter(func(x): return not zb.has(x))), str(zb.filter(func(x): return not za.has(x)))])
	_ok(probadas > 0 and mal.is_empty(), "E(6) fijar una sala con barrera no se la quita y ningún dado se la cambia (%d salas con barrera) %s" % [probadas, str(mal.slice(0, 6))])
