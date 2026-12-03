extends "res://herramientas/escenario_base.gd"
## RECOLECTABLES AL AZAR (1/12/2026, Pablo: «haz que lo recogible sea procedural: cada vez que cargues el mapa que meta aleatoriamente en ciertos lugares los objetos»).
## El generador (parámetro `recolectables`) deja SITIOS CANDIDATOS, una pieza por claro, en `; pieza rec_zona_<sala> zona_recolectables … sitios=…` (ningún claro queda vacío) y el juego sortea el reparto AL CARGAR el nivel
## (mundo/recolectables_azar.gd, montado por Puzle3D con `_montar_recolectables_azar`).
##   godot --headless --fixed-fps 30 --path . --script res://herramientas/prueba_recolectables_azar.gd
## a. El generador es determinista (mismo mapa dos veces, mismos sitios) y apagado == sin directiva.
## b. Ningún sitio en casilla prohibida (muro, agua, junto al inicio, entradas, puertas o piezas, ni en salas de puzle, campamento, cabaña o jefe) ni pegado a otro sitio.
## c. Cargando PruebaBosqueGen01 con semilla forzada 1 y luego 2, repartos DISTINTOS; con la misma semilla dos veces, el MISMO.
## d. Lo repartido: entre `min` y `max`, todo en sitios candidatos, sin dos en una casilla, todo de la tabla del bioma, setas rojas, en matas de 1 a 3.
## e. Son Recolectable3D visibles que se pueden coger (llegan a la mochila) y rebrotan; no tocan flags; no son piezas del mapa (sin id enlazable).
## f. Sin semilla forzada, dos cargas seguidas dan repartos distintos (si coinciden, se repite hasta 3 veces).
## g. Puzle3D sin avisos en todas las cargas.   h. Un mapa viejo con `; pieza rec_N seta …` fijas sigue montándolas.

const Generador = preload("res://herramientas/generador_mapas/generador_mazmorra.gd")
const Exportador = preload("res://herramientas/generador_mapas/exportador_mapa.gd")
const Catalogo = preload("res://herramientas/generador_mapas/catalogo_puzles.gd")
const RecAzar = preload("res://mundo/recolectables_azar.gd")
const NIVEL: String = "BosqueGen01"
const ZONA_TEXTO: String = "res://mundo/datos_nivel/mapas/%s.txt"
const DECORADO_SIN_PIEZA: Array = ["sin pieza seta_amarilla_alta", "sin pieza musgo_suelo", "sin pieza flor_heliconia", "sin pieza seta_amarilla_fina", "sin pieza margarita_amarilla_suelo",
	"sin pieza margarita_blanca_suelo", "sin pieza seta_pradera"]


func _escenario() -> void:
	Catalogo.recargar()
	RecAzar.semilla_forzada = -1
	_generador()
	await _en_el_juego()
	RecAzar.semilla_forzada = -1


# --- utilidades -------------------------------------------------------------------------------------------------------------

func _texto() -> String:
	return FileAccess.get_file_as_string(ZONA_TEXTO % NIVEL)


func _gen(extra: Dictionary = {}, quitar: Array = []) -> Dictionary:
	var texto: String = _texto()
	var par: Dictionary = Exportador.parametros_de(texto)
	for k in quitar:
		par.erase(k)
	par.merge(extra, true)
	return Generador.new().generar(Exportador._tipar(par), Exportador.retoques_de(texto), Exportador.enlaces_de(texto), Exportador.puzles_de(texto), Exportador.movidos_de(texto),
		Exportador.anadidos_de(texto), Exportador.apariciones_de(texto), Exportador.plano_de(texto))       # 3/12: y el plano fijado, si lo guarda


func _sin_cabecera(m: Dictionary) -> String:
	var res: PackedStringArray = PackedStringArray()
	for l in Exportador._sin_fecha(Exportador.texto_mapa(m)).split("\n"):
		if not l.begins_with("; generador "):
			res.append(l)
	return "\n".join(res)


func _pieza_celda(l: String) -> Array:
	var t: PackedStringArray = l.substr(1).strip_edges().split(" ", false)
	if t.size() >= 5 and t[0] == "pieza" and t[3].is_valid_int() and t[4].is_valid_int():
		return [t[1], t[2], Vector2i(t[3].to_int(), t[4].to_int())]
	return []


func _cheb(a: Vector2i, b: Vector2i) -> int:
	return maxi(absi(a.x - b.x), absi(a.y - b.y))


## [{id, linea, bioma, min, max, rebrota, sitios: [Vector2i]}] de las líneas `rec_zona…` (una por claro, o la `rec_zona` única antigua) de un texto de mapa ([] = no hay).
func _zonas_de(texto: String) -> Array:
	var res: Array = []
	for l in texto.split("\n"):
		var pc: PackedStringArray = String(l).substr(1).strip_edges().split(" ", false)
		if String(l).begins_with("; pieza rec_zona") and pc.size() >= 3 and pc[2] == "zona_recolectables":
			var kv: Dictionary = {}
			for tr in String(l).split(" ", false):
				if tr.contains("="):
					kv[tr.get_slice("=", 0)] = tr.substr(tr.find("=") + 1)
			var sitios: Array = []
			for tr in String(kv.get("sitios", "")).split("+", false):
				sitios.append(Vector2i(tr.get_slice(",", 0).to_int(), tr.get_slice(",", 1).to_int()))
			res.append({"id": pc[1], "linea": String(l), "bioma": String(kv.get("bioma", "")), "min": int(kv.get("min", "0")), "max": int(kv.get("max", "0")), "rebrota": int(kv.get("rebrota", "0")), "sitios": sitios})
	return res


## Todos los sitios de una lista de zonas.
func _sitios_de(zonas: Array) -> Array:
	var res: Array = []
	for z in zonas:
		res.append_array((z as Dictionary)["sitios"])
	return res


# --- a y b · el generador ---------------------------------------------------------------------------------------------------

func _generador() -> void:
	var a: Dictionary = _gen()
	var b: Dictionary = _gen()
	_ok("a el generador es determinista: dos mapas con la misma semilla, el mismo texto y los mismos sitios", _sin_cabecera(a) == _sin_cabecera(b) and str(a["recolectables"]) == str(b["recolectables"]))
	var zonas: Array = _zonas_de(Exportador.texto_mapa(a))
	var sitios_todos: Array = _sitios_de(zonas)
	_ok("a BosqueGen01 lleva %d zonas (una por claro) con %d sitios en total" % [zonas.size(), sitios_todos.size()], zonas.size() >= 2 and sitios_todos.size() >= 20)
	_comprobar_zonas_por_sala(a, zonas)
	# (sin `fuentes_reactivas`, que BosqueGen01 lleva encendido en disco y evita los sitios: otra cosa que se reparte después)
	var sin_fuentes: Dictionary = _gen({}, ["fuentes_reactivas"])
	var apagado: Dictionary = _gen({"recolectables": 0.0}, ["fuentes_reactivas"])
	var ausente: Dictionary = _gen({}, ["recolectables", "fuentes_reactivas"])
	_ok("a apagado (0) == sin el parámetro: mismo texto salvo la cabecera, sin ninguna `rec_` ni sitios", _sin_cabecera(apagado) == _sin_cabecera(ausente) and not Exportador.texto_mapa(apagado).contains("rec_")
		and (apagado["recolectables"] as Array).is_empty() and (apagado["zonas_recolectables"] as Array).is_empty())
	var sin_zonas: String = _sin_cabecera(sin_fuentes)
	for lz in _lineas_zona(sin_fuentes):
		sin_zonas = sin_zonas.replace(lz + "\n", "")
	_ok("a encendido solo añade las líneas `rec_zona_<sala>` (el plano y el resto de líneas, igual que apagado)", str(sin_fuentes["filas"]) == str(apagado["filas"]) and sin_zonas == _sin_cabecera(apagado))
	var otra: Dictionary = _gen({"semilla": 2})
	_ok("a otra semilla de mapa da otros sitios", str(otra["recolectables"]) != str(a["recolectables"]))
	# b. casillas prohibidas
	var filas: Array = a["filas"]
	var inicio: Vector2i = a["inicio"]
	var otras: Array = []
	var fuentes: Array = []
	var cercanas: Array = []
	for l in a["lineas"]:
		var pc: Array = _pieza_celda(String(l))
		if pc.is_empty() or String(pc[0]).begins_with("rec_"):
			continue
		if String(pc[0]).begins_with("fte_"):
			fuentes.append(pc[2])                      # las fuentes se reparten DESPUÉS de los sitios: solo exigen no pisar un sitio (pueden quedar al lado)
			continue
		otras.append(pc)
		if String(pc[1]) == "entrada" or String(pc[1]) == "salida":
			cercanas.append(pc[2])
	var malas: PackedStringArray = PackedStringArray()
	var sitios: Array = sitios_todos
	for c in sitios:
		var ch: String = String(filas[c.y])[c.x]
		if ch == "#" or ch == "~" or ch == " ":
			malas.append("%s sobre «%s»" % [str(c), ch])
		if absi(c.x - inicio.x) + absi(c.y - inicio.y) < 4:
			malas.append("%s junto al inicio" % str(c))
		for e in cercanas:
			if _cheb(c, e) <= 3:
				malas.append("%s junto a una entrada/salida" % str(c))
		for pu in (a["puertas"] as Array):
			if _cheb(c, pu["c"]) <= 2:
				malas.append("%s junto a una puerta" % str(c))
		for o in otras:
			if _cheb(c, o[2]) <= 1:
				malas.append("%s pegado a la pieza %s" % [str(c), str(o[0])])
		for s in (a["salas"] as Array):
			var rol: String = String(s["rol"])
			if (rol == "puzle" or rol == "campamento" or rol == "cabana" or rol == "jefe") and (s["rect"] as Rect2i).has_point(c):
				malas.append("%s dentro de la sala %d (%s)" % [str(c), int(s["id"]), rol])
		if fuentes.has(c):
			malas.append("%s es también una fuente" % str(c))
		for q in sitios:
			if q != c and _cheb(c, q) < 2:
				malas.append("%s pegado a otro sitio %s" % [str(c), str(q)])
	_ok("b ningún sitio en casilla prohibida (muro, agua, inicio, entradas, puertas, piezas, salas de puzle/campamento/cabaña/jefe) ni pegado a otro", malas.is_empty(), "\n".join(malas.slice(0, 5)))
	_ok("b la validación del exportador pasa", Exportador.validar(a).is_empty(), "\n".join(Exportador.validar(a)))


func _lineas_zona(m: Dictionary) -> Array:
	var res: Array = []
	for l in Exportador._sin_fecha(Exportador.texto_mapa(m)).split("\n"):
		if l.begins_with("; pieza rec_zona"):
			res.append(l)
	return res


## Reparto por claro: cada sala elegible con sitios tiene SU pieza `rec_zona_<id>` (con exactamente sus sitios, dentro de su rectángulo), min >= 1 y min <= max <= sitios; sin sitios, sin pieza.
func _comprobar_zonas_por_sala(m: Dictionary, zonas: Array) -> void:
	var por_id: Dictionary = {}
	for z in zonas:
		por_id[String((z as Dictionary)["id"])] = z
	var salas_con_sitios: Dictionary = {}
	for h in (m["recolectables"] as Array):
		var s: int = int((h as Dictionary)["sala"])
		if not salas_con_sitios.has(s):
			salas_con_sitios[s] = []
		(salas_con_sitios[s] as Array).append((h as Dictionary)["c"])
	var mal: PackedStringArray = PackedStringArray()
	for sala in salas_con_sitios:
		var z: Variant = por_id.get("rec_zona_%d" % sala)
		if z == null:
			mal.append("sala %d con sitios y sin pieza" % sala)
			continue
		var propios: Array = (salas_con_sitios[sala] as Array).duplicate()
		var de_pieza: Array = (z as Dictionary)["sitios"].duplicate()
		propios.sort()
		de_pieza.sort()
		if str(propios) != str(de_pieza):
			mal.append("sala %d: los sitios de la pieza no son los de la sala" % sala)
		var n: int = propios.size()
		if int((z as Dictionary)["min"]) < 1 or int((z as Dictionary)["min"]) > int((z as Dictionary)["max"]) or int((z as Dictionary)["max"]) > n:
			mal.append("sala %d: min %d max %d con %d sitios" % [sala, int((z as Dictionary)["min"]), int((z as Dictionary)["max"]), n])
		for sa in (m["salas"] as Array):
			if int(sa["id"]) == sala:
				for c in propios:
					if not (sa["rect"] as Rect2i).has_point(c):
						mal.append("sala %d: sitio %s fuera de la sala" % [sala, str(c)])
	for id in por_id:
		var sala_id: int = String(id).trim_prefix("rec_zona_").to_int()
		if not salas_con_sitios.has(sala_id):
			mal.append("pieza %s de una sala sin sitios" % id)
	_ok("a cada sala elegible con sitios tiene SU pieza `rec_zona_<id>` (sus sitios, min >= 1, min <= max <= sitios) y ninguna pieza sin sitios (%d claros)" % salas_con_sitios.size(),
		mal.is_empty() and salas_con_sitios.size() == zonas.size() and zonas.size() >= 2, "\n".join(mal.slice(0, 5)))


# --- c a h · en el juego ----------------------------------------------------------------------------------------------------

## Carga PruebaBosqueGen01 con la semilla forzada `semilla` (-1 = azar) y devuelve el reparto [{celda, tipo, nodo}] (la maqueta queda en `maqueta`).
func _cargar_nivel(semilla: int) -> Array:
	RecAzar.semilla_forzada = semilla
	await cargar(Exportador.ruta_escena(NIVEL), true)
	RecAzar.semilla_forzada = -1
	if maqueta == null:
		return []
	var pz: Puzle3D = maqueta.get_node_or_null("Puzles") as Puzle3D
	var avisos: Array = pz.avisos if pz != null else ["sin Puzle3D"]
	_ok("g Puzle3D sin avisos (semilla %d)" % semilla, avisos.is_empty(), str(avisos.slice(0, 4)))
	return pz.reparto_azar() if pz != null else []


func _descargar() -> void:
	if maqueta != null:
		maqueta.get_parent().remove_child(maqueta)
		maqueta.queue_free()
		maqueta = null
	await avanzar(5)


## El reparto de una carga como texto comparable: casilla y planta, ordenado.
func _firma(rep: Array) -> String:
	var l: PackedStringArray = PackedStringArray()
	for r in rep:
		l.append("%d,%d:%s" % [(r["celda"] as Vector2i).x, (r["celda"] as Vector2i).y, r["tipo"]])
	l.sort()
	return "|".join(l)


func _en_el_juego() -> void:
	Flags.nuevo()
	Estado.nuevo()
	var zona: Array = _zonas_de(_texto())
	var sitios: Array = _sitios_de(zona)
	var suma_max: int = 0
	for z in zona:
		suma_max += int((z as Dictionary)["max"])
	_ok("c el mapa de disco trae %d zonas (una por claro) con sus sitios (%d, entre todas hasta %d plantas)" % [zona.size(), sitios.size(), suma_max], zona.size() >= 2 and sitios.size() > suma_max)
	# c · semilla 1, semilla 2, semilla 1 otra vez.
	var r1: Array = await _cargar_nivel(1)
	if maqueta == null:
		return
	_revisar_reparto("semilla 1", r1, zona)
	await _comprobar_cogerse()
	await _comprobar_mapa_viejo(sitios)
	await _comprobar_diez_cargas(zona)
	await _comprobar_zona_unica_antigua(zona)
	await _descargar()
	var r2: Array = await _cargar_nivel(2)
	_revisar_reparto("semilla 2", r2, zona)
	await _descargar()
	var r1b: Array = await _cargar_nivel(1)
	_revisar_reparto("semilla 1 (otra vez)", r1b, zona)
	await _descargar()
	RecAzar.semilla_forzada = 1
	var d0: int = RecAzar.nuevo_dado(String((zona[0] as Dictionary)["id"])).seed
	var d1: int = RecAzar.nuevo_dado(String((zona[1] as Dictionary)["id"])).seed
	var d0b: int = RecAzar.nuevo_dado(String((zona[0] as Dictionary)["id"])).seed
	RecAzar.semilla_forzada = -1
	_ok("c con semilla forzada cada zona tiene su dado: reproducible por zona y distinto entre zonas", d0 == d0b and d0 != d1)
	_ok("c semilla 1 y semilla 2 dan repartos DISTINTOS (%d y %d plantas)" % [r1.size(), r2.size()], _firma(r1) != _firma(r2))
	_ok("c la misma semilla dos veces da el MISMO reparto", _firma(r1) == _firma(r1b) and r1.size() > 0)
	_ok("c `RecolectablesAzar.ultimo_reparto` es lo repartido en la última carga (consulta)", RecAzar.ultimo_reparto.size() == r1b.size() and not RecAzar.ultimo_reparto.is_empty())
	# f · sin semilla forzada, dos cargas seguidas distintas (hasta 3 intentos: una coincidencia es posible, aunque muy improbable).
	var distintas: bool = false
	var intentos: int = 0
	var anterior: Array = await _cargar_nivel(-1)
	var sorteos: PackedStringArray = PackedStringArray([str(anterior.size())])
	while not distintas and intentos < 3:
		await _descargar()
		var siguiente: Array = await _cargar_nivel(-1)
		sorteos.append(str(siguiente.size()))
		distintas = _firma(anterior) != _firma(siguiente)
		anterior = siguiente
		intentos += 1
	_ok("f sin semilla forzada, dos cargas seguidas dan repartos distintos (%d intento(s); plantas por carga: %s)" % [intentos, ", ".join(sorteos)], distintas)
	await _descargar()


## d · lo repartido por una carga.
func _revisar_reparto(titulo: String, rep: Array, zonas: Array) -> void:
	var sitios: Array = _sitios_de(zonas)
	var tabla: Array = RecAzar.tipos(String((zonas[0] as Dictionary).get("bioma", "bosque")))
	var n: int = rep.size()
	var suma_min: int = 0
	var suma_max: int = 0
	var fuera_rango: PackedStringArray = PackedStringArray()
	var zona_mal: PackedStringArray = PackedStringArray()
	for z in zonas:
		suma_min += int((z as Dictionary)["min"])
		suma_max += int((z as Dictionary)["max"])
		var cuantas: int = 0
		for r in rep:
			if String(r["zona"]) == String((z as Dictionary)["id"]):
				cuantas += 1
				if not ((z as Dictionary)["sitios"] as Array).has(r["celda"]):
					zona_mal.append("%s fuera de su zona %s" % [str(r["celda"]), String((z as Dictionary)["id"])])
		if cuantas < int((z as Dictionary)["min"]) or cuantas > int((z as Dictionary)["max"]):
			fuera_rango.append("%s: %d (min %d, max %d)" % [String((z as Dictionary)["id"]), cuantas, int((z as Dictionary)["min"]), int((z as Dictionary)["max"])])
	_ok("d %s: %d plantas; cada zona entre su min y su max" % [titulo, n], fuera_rango.is_empty() and n >= suma_min and n <= suma_max, ", ".join(fuera_rango))
	_ok("d %s: cada planta está en un sitio de la zona de la que salió" % titulo, zona_mal.is_empty(), ", ".join(zona_mal.slice(0, 3)))
	var fuera: PackedStringArray = PackedStringArray()
	var celdas: Dictionary = {}
	var repetidas: PackedStringArray = PackedStringArray()
	var no_tabla: PackedStringArray = PackedStringArray()
	var setas_mal: PackedStringArray = PackedStringArray()
	var no_nodo: PackedStringArray = PackedStringArray()
	var mapa_tipo: Dictionary = {}
	for r in rep:
		var c: Vector2i = r["celda"]
		if not sitios.has(c):
			fuera.append(str(c))
		if celdas.has(c):
			repetidas.append(str(c))
		celdas[c] = true
		mapa_tipo[c] = String(r["tipo"])
		if not tabla.has(String(r["tipo"])):
			no_tabla.append(String(r["tipo"]))
		var nodo: Recolectable3D = r["nodo"] as Recolectable3D
		if nodo == null:
			no_nodo.append(str(c))
		elif String(r["tipo"]) == "seta" and nodo.variante != "roja":
			setas_mal.append("%s: %s" % [str(c), nodo.variante])
	_ok("d %s: todos en sitios candidatos y ninguno repetido en una casilla" % titulo, fuera.is_empty() and repetidas.is_empty(), "fuera: %s · repetidas: %s" % [", ".join(fuera.slice(0, 3)), ", ".join(repetidas.slice(0, 3))])
	_ok("d %s: todas las plantas son de la tabla del bioma" % titulo, no_tabla.is_empty(), ", ".join(no_tabla))
	_ok("d %s: todas son nodos Recolectable3D y las setas, rojas" % titulo, no_nodo.is_empty() and setas_mal.is_empty(), ", ".join(no_nodo) + " " + ", ".join(setas_mal))
	# Matas: componentes de sitios vecinos (Chebyshev <= RADIO_VECINO) del mismo tipo no pasan de GRUPO_MAX por mata sorteada; aquí, que ninguna planta está sola con un tipo imposible: el tope se mide
	# por componentes del MISMO tipo a distancia <= RADIO_VECINO (dos matas del mismo tipo pueden tocarse por azar, así que solo se exige que existan matas de 2 o 3 y ninguna de más de 2 × GRUPO_MAX).
	var visto: Dictionary = {}
	var mayor: int = 0
	var con_mata: int = 0
	for c in celdas:
		if visto.has(c):
			continue
		var comp: Array = [c]
		visto[c] = true
		var k: int = 0
		while k < comp.size():
			for q in celdas:
				if not visto.has(q) and mapa_tipo[q] == mapa_tipo[c] and _cheb(comp[k], q) <= RecAzar.RADIO_VECINO:
					visto[q] = true
					comp.append(q)
			k += 1
		mayor = maxi(mayor, comp.size())
		con_mata += 1 if comp.size() >= 2 else 0
	_ok("d %s: salen matas de 2 o 3 plantas del mismo tipo (%d matas, la mayor de %d)" % [titulo, con_mata, mayor], con_mata >= 1 and mayor <= 2 * RecAzar.GRUPO_MAX)


## e · se pueden coger, llegan a la mochila, rebrotan y no tocan flags ni son piezas del mapa. Sobre la carga actual (maqueta).
func _comprobar_cogerse() -> void:
	var pz: Puzle3D = maqueta.get_node_or_null("Puzles") as Puzle3D
	var rep: Array = pz.reparto_azar()
	var visibles: int = 0
	for r in rep:
		if (r["nodo"] as Recolectable3D).visible_en_mundo():
			visibles += 1
	_ok("e todas se ven (tienen su modelo: %d de %d)" % [visibles, rep.size()], visibles == rep.size() and rep.size() > 0)
	var nombrados: int = 0
	var piezas_mapa: int = 0
	for i in range(rep.size()):
		var nodo: Node = rep[i]["nodo"]
		if str(nodo.name).begins_with(RecAzar.PREFIJO_ID) and maqueta.find_child(str(nodo.name), true, false) == nodo:
			nombrados += 1
		if pz.pieza(str(nodo.name)) != null:
			piezas_mapa += 1
	_ok("e se llaman `rec_azar_N` y NO son piezas del mapa (no se pueden enlazar en reglas)", nombrados == rep.size() and piezas_mapa == 0, "%d nombradas, %d registradas" % [nombrados, piezas_mapa])
	var nombres: Dictionary = {}
	for r in rep:
		nombres[str((r["nodo"] as Node).name)] = true
	_ok("e los nombres `rec_azar_N` son únicos en todo el nivel (%d plantas de %d zonas)" % [rep.size(), _zonas_de(_texto()).size()], nombres.size() == rep.size())
	var acumulado: bool = RecAzar.ultimo_reparto.size() == rep.size()
	for r in RecAzar.ultimo_reparto:
		acumulado = acumulado and String(r.get("zona", "")).begins_with("rec_zona_")
	_ok("e `ultimo_reparto` acumula todas las zonas y dice de cuál salió cada planta", acumulado)
	var flags_antes: String = str(Flags.i().nombres(""))
	var por_tipo: Dictionary = {}
	for r in rep:
		if not por_tipo.has(r["tipo"]):
			por_tipo[r["tipo"]] = r["nodo"]
	for tipo in por_tipo:
		var nodo: Recolectable3D = por_tipo[tipo]
		var objeto: String = nodo.objeto
		var antes: int = Estado.i().cuenta(objeto)
		_ok("e `rebrota=90` llega a «%s»" % tipo, is_equal_approx(nodo.rebrota, 90.0))
		var ok_coger: bool = nodo.recoger()
		_ok("e coger «%s» (%s) lo mete en la mochila" % [tipo, objeto], ok_coger and Estado.i().cuenta(objeto) == antes + 1 and nodo.recogido_ya and not nodo.visible_en_mundo(), str(Estado.i().cuenta(objeto)))
	_ok("e coger no escribe ninguna flag (nada que persista por id)", str(Flags.i().nombres("")) == flags_antes)
	# Rebrotar: con 1 s en vez de 90 (el mecanismo es el mismo) vuelve a estar ahí, sin recoger.
	var uno: Recolectable3D = por_tipo[por_tipo.keys()[0]]
	uno.recogido_ya = false
	uno.rebrota = 1.0
	uno.recoger()
	_ok("e cogida una, ya no está", uno.recogido_ya)
	await avanzar_s(1.6)
	_ok("e rebrota en su sitio (vuelve a verse y a poder cogerse)", not uno.recogido_ya and uno.visible_en_mundo() and uno.recoger())


## Monta las zonas `lineas` (texto de mapa) en un Puzle3D aparte sobre la maqueta actual, con la semilla forzada `semilla`; devuelve [reparto_azar, avisos] y libera el Puzle3D.
func _montar_zonas_aparte(lineas: Array, semilla: int) -> Array:
	RecAzar.semilla_forzada = semilla
	var z2: Puzle3D = Puzle3D.new()
	maqueta.add_child(z2)
	z2.iniciar(maqueta, NIVEL, "\n".join(PackedStringArray(lineas)) + "\n")
	RecAzar.semilla_forzada = -1
	var rep: Array = []
	var avisos: Array = z2.avisos.duplicate()
	for r in z2.reparto_azar():
		var nodo: Node = r["nodo"]
		rep.append({"celda": r["celda"], "tipo": r["tipo"], "zona": r["zona"], "nombre": str(nodo.name)})   # sin el nodo: se libera enseguida
		nodo.queue_free()
	z2.queue_free()
	await avanzar(2)
	return [rep, avisos]


## 10 cargas con semillas distintas: en NINGUNA queda un claro sin plantas y cada zona respeta su min/max (con sitios solo de su zona, nombres únicos en la carga).
func _comprobar_diez_cargas(zonas: Array) -> void:
	var lineas: Array = []
	for z in zonas:
		lineas.append((z as Dictionary)["linea"])
	var vacios: PackedStringArray = PackedStringArray()
	var fuera: PackedStringArray = PackedStringArray()
	var sucias: PackedStringArray = PackedStringArray()
	var firmas: Dictionary = {}
	for k in range(10):
		var semilla: int = 100 + 7 * k
		var res: Array = await _montar_zonas_aparte(lineas, semilla)
		var rep: Array = res[0]
		if not (res[1] as Array).is_empty():
			sucias.append("semilla %d: %s" % [semilla, str(res[1])])
		firmas[_firma(rep)] = true
		var nombres: Dictionary = {}
		for r in rep:
			nombres[String(r["nombre"])] = true
		if nombres.size() != rep.size():
			fuera.append("semilla %d: nombres repetidos" % semilla)
		for z in zonas:
			var cuantas: int = 0
			for r in rep:
				if String(r["zona"]) == String((z as Dictionary)["id"]):
					cuantas += 1
					if not ((z as Dictionary)["sitios"] as Array).has(r["celda"]):
						fuera.append("semilla %d: %s fuera de %s" % [semilla, str(r["celda"]), String((z as Dictionary)["id"])])
			if cuantas == 0:
				vacios.append("semilla %d: %s sin plantas" % [semilla, String((z as Dictionary)["id"])])
			if cuantas < int((z as Dictionary)["min"]) or cuantas > int((z as Dictionary)["max"]):
				fuera.append("semilla %d: %s con %d (min %d, max %d)" % [semilla, String((z as Dictionary)["id"]), cuantas, int((z as Dictionary)["min"]), int((z as Dictionary)["max"])])
	_ok("d 10 cargas con semillas distintas: NINGÚN claro queda sin plantas (%d zonas)" % zonas.size(), vacios.is_empty(), "\n".join(vacios.slice(0, 4)))
	_ok("d 10 cargas: cada zona respeta su min/max, sus sitios y nombres únicos, sin avisos", fuera.is_empty() and sucias.is_empty(), "\n".join(fuera.slice(0, 4)) + "\n".join(sucias.slice(0, 2)))
	_ok("d 10 cargas con semillas distintas dan repartos distintos (%d distintos)" % firmas.size(), firmas.size() >= 9)


## Compatibilidad: un mapa antiguo con UNA sola `rec_zona` para todo el mapa sigue montando (entre su min y su max, todo en sus sitios, sin avisos).
func _comprobar_zona_unica_antigua(zonas: Array) -> void:
	var sitios: Array = _sitios_de(zonas)
	var trozos: PackedStringArray = PackedStringArray()
	for c in sitios:
		trozos.append("%d,%d" % [(c as Vector2i).x, (c as Vector2i).y])
	var linea: String = "; pieza rec_zona zona_recolectables %d %d bioma=bosque min=17 max=31 rebrota=90 sitios=%s" % [sitios[0].x, sitios[0].y, "+".join(trozos)]
	var res: Array = await _montar_zonas_aparte([linea], 5)
	var rep: Array = res[0]
	var fuera: int = 0
	for r in rep:
		fuera += 0 if sitios.has(r["celda"]) else 1
	_ok("h la `rec_zona` única antigua sigue montando (%d plantas, entre 17 y 31, todas en sus sitios, sin avisos)" % rep.size(), rep.size() >= 17 and rep.size() <= 31 and fuera == 0 and (res[1] as Array).is_empty(), str(res[1]))


## h · un mapa viejo con `; pieza rec_N …` fijas sigue montándolas (Puzle3D aparte, sobre la maqueta actual, con un texto en memoria).
func _comprobar_mapa_viejo(sitios: Array) -> void:
	if sitios.size() < 2:
		return
	var texto: String = "; pieza rec_1 seta %d %d variante=roja rebrota=90\n; pieza rec_2 flor %d %d rebrota=90\n" % [sitios[0].x, sitios[0].y, sitios[1].x, sitios[1].y]
	var z2: Puzle3D = Puzle3D.new()
	maqueta.add_child(z2)
	z2.iniciar(maqueta, NIVEL, texto)
	var n1: Variant = z2.nodo("rec_1")
	var n2: Variant = z2.nodo("rec_2")
	_ok("h un mapa viejo con `rec_N` fijas sin avisos y sin reparto al azar", z2.avisos.is_empty() and z2.reparto_azar().is_empty(), str(z2.avisos))
	_ok("h las fijas siguen siendo Recolectable3D (seta roja y flor) con su id y su rebrota", n1 is Recolectable3D and n2 is Recolectable3D and (n1 as Recolectable3D).planta == "seta" and (n1 as Recolectable3D).variante == "roja"
		and (n2 as Recolectable3D).planta == "flor" and is_equal_approx((n1 as Recolectable3D).rebrota, 90.0) and (n1 as Recolectable3D).visible_en_mundo())
	for q in [n1, n2]:
		if q is Node:
			(q as Node).queue_free()
	z2.queue_free()
