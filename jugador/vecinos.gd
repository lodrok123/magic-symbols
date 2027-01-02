class_name Vecinos
extends RefCounted

## VECINOS POR PIEZAS (1/1/2027, Pablo: «quiero hacer un sistema modular… que nos permita crear varios personajes juntando las piezas»).
##
## Un vecino no es un modelo: es una FICHA, una lista de piezas elegidas. Con pocas piezas salen muchos vecinos, y una pieza nueva les sirve a todos los
## oficios que la admitan. Todo sale de `nucleo/datos/vecinos.json`; aquí no hay nombres de prendas ni de oficios.
##
##   PIEZA   una prenda de Ropa3D con su RANURA (base, torso, abrigo, tocado: una pieza por ranura) y sus TELAS, las zonas que se pueden teñir.
##   COLOR   un tinte con nombre (granate, pardo…): la misma túnica en cinco colores sin otra textura (Pj3D.tenir_prenda).
##   OFICIO  una receta: qué piezas puede llevar en cada ranura y en qué colores, con pesos. Es lo que hace que una hilandera se lea como hilandera.
##   VECINO  alguien con nombre: un oficio, una semilla y, si hace falta, piezas y colores fijados a mano.
##
## `ficha(oficio, semilla)` sortea; la misma semilla da siempre la misma ficha, así un vecino se guarda como un número. `montar(ficha)` devuelve el Pj3D.
##
## PIEZAS PENDIENTES: una pieza con `"pendiente": true` está pedida pero aún no tiene modelo. Las recetas ya pueden nombrarla; el sorteo la salta. Así el
## json es también la lista de lo que falta por hacer (`pendientes()`, `faltan_en(oficio)`), y el día que llega el modelo basta con quitarle la marca.
##
## Cuerpo, estatura, proporciones, pelo y piel no son piezas: los pone Complexion con la misma semilla.

const RUTA: String = "res://nucleo/datos/vecinos.json"
## Cuerpos que el sorteo no elige (pedidos a mano, `ficha(oficio, semilla, cuerpo)`, sí salen). Vacío desde el 1/1/2027: el varón derivado no convenció a
## Pablo («se nota que está modificada») y estuvo aquí hasta que llegó su cuerpo de Meshy (tools/autorig_habitante_varon.py) con su armario
## (herramientas/rig/pasar_armario.sh). Queda el mecanismo para el próximo cuerpo que se pida.
const CUERPOS_EN_ESPERA: Array = []

static var _datos: Dictionary = {}
static var _leido: bool = false


static func datos() -> Dictionary:
	if not _leido:
		_leido = true
		var txt: String = FileAccess.get_file_as_string(RUTA)
		var d: Variant = JSON.parse_string(txt)
		if d is Dictionary:
			_datos = d
		else:
			push_error("Vecinos: no se puede leer %s" % RUTA)
	return _datos


## Vuelve a leer el json (para la prueba y para herramientas que lo editan).
static func recargar() -> void:
	_leido = false
	_datos = {}


static func ranuras() -> Array:
	return datos().get("ranuras", [])


static func piezas() -> Dictionary:
	return datos().get("piezas", {})


static func oficios() -> Array:
	return (datos().get("oficios", {}) as Dictionary).keys()


static func oficio(id: String) -> Dictionary:
	return (datos().get("oficios", {}) as Dictionary).get(id, {})


static func vecinos() -> Array:
	return (datos().get("vecinos", {}) as Dictionary).keys()


static func pieza(id: String) -> Dictionary:
	return piezas().get(id, {})


## La prenda de Ropa3D con la que se pone la pieza en ese cuerpo; «» si para ese cuerpo no la hay.
## 1/1/2027 (Pablo: un modelo de varón y el de la jugadora, cada uno con su ropa): una prenda está ENCAJADA a un cuerpo, así que la misma pieza
## («chaleco bordado») puede ser un .glb para ella y otro para él. En el json, `prenda` es un id (vale para todos los cuerpos) o {cuerpo: id}.
## Sin esto habría que duplicar la pieza por cuerpo y escribir cada receta de oficio dos veces.
static func prenda_de(id: String, cuerpo: String) -> String:
	var v: Variant = pieza(id).get("prenda", "")
	if v is Dictionary:
		return String((v as Dictionary).get(cuerpo, ""))
	return String(v)


## ¿Se puede poner ya esta pieza? (existe, no está pendiente y tiene prenda en ropa.json, al menos para un cuerpo)
static func disponible(id: String) -> bool:
	var p: Dictionary = pieza(id)
	if p.is_empty() or bool(p.get("pendiente", false)):
		return false
	var v: Variant = p.get("prenda", "")
	for prenda in ((v as Dictionary).values() if v is Dictionary else [v]):
		if Ropa3D.existe(String(prenda)):
			return true
	return false


## Las piezas pedidas que aún no tienen modelo: la lista de arte por hacer.
static func pendientes() -> Array:
	var res: Array = []
	for id in piezas():
		if bool((piezas()[id] as Dictionary).get("pendiente", false)):
			res.append(id)
	return res


## Las piezas pendientes que nombra la receta de un oficio: lo que le falta para verse como se ha pensado.
static func faltan_en(id_oficio: String) -> Array:
	var res: Array = []
	for r in (oficio(id_oficio).get("piezas", {}) as Dictionary).values():
		for p in (r as Dictionary):
			if String(p) != "" and bool(pieza(String(p)).get("pendiente", false)) and not res.has(p):
				res.append(p)
	return res


## CABEZAS DE RECAMBIO (1/1/2027, Pablo: «generar caras para multiplicar las posibilidades junto al color del pelo»): `cabezas` en el json,
## id -> {nombre, cuerpo, prenda, peso}. Una cabeza es una prenda de ropa.json que apaga la cabeza del cuerpo (`piel_cabeza` y el pelo) y se
## pone en su sitio; su material se llama `piel…`, así que cambia de pelo y de piel con el resto (Pj3D.colorear).
static func cabezas() -> Dictionary:
	return datos().get("cabezas", {})


## ¿Está hecha la cabeza `id` (su prenda existe y tiene modelo)?
static func cabeza_disponible(id: String) -> bool:
	var prenda: String = String((cabezas().get(id, {}) as Dictionary).get("prenda", ""))
	return prenda != "" and Ropa3D.existe(prenda) and ResourceLoader.exists(Ropa3D.CARPETA_MODELOS + String(Ropa3D.datos_de(prenda).get("glb", "")) + ".glb")


## ¿Alguna de estas piezas cubre la cabeza (un tocado, o una capucha: lo que tapa el tocado)? Los sombreros y las capuchas están encajados sobre
## la cabeza del cuerpo: con otra cabeza debajo, su pelo los atravesaría. Quien lleva una se queda con la cabeza del cuerpo.
static func cubre_cabeza(ids: Array) -> bool:
	for id in ids:
		var p: Dictionary = pieza(String(id))
		if String(p.get("ranura", "")) == "tocado" or (p.get("tapa", []) as Array).has("tocado"):
			return true
	return false


## La cabeza que le toca al vecino `semilla` de un oficio: «» = la del cuerpo. Tiene su propio dado: añadir o quitar cabezas no cambia la ropa
## ni los colores de nadie. `cabeza_base` en el json = el peso de quedarse con la del cuerpo.
static func _sortear_cabeza(id_oficio: String, semilla: int, cuerpo: String, ids: Array) -> String:
	if cubre_cabeza(ids):
		return ""
	var dado := RandomNumberGenerator.new()
	dado.seed = hash("cabeza:%s:%d" % [id_oficio, semilla])
	var pesos: Dictionary = {"": float(datos().get("cabeza_base", 1.0))}
	for id in cabezas():
		if String(cabezas()[id].get("cuerpo", "")) == cuerpo and cabeza_disponible(String(id)):
			pesos[id] = float(cabezas()[id].get("peso", 1.0))
	return _sorteo(dado, pesos)


## LA FICHA del vecino `semilla` del oficio `id_oficio`: {oficio, cuerpo, semilla, piezas: {ranura: pieza}, colores: {"pieza.tela": color}, complexion,
## cabeza («» = la del cuerpo)}.
## `cuerpo` «» = lo sortea la receta. La misma semilla da siempre la misma ficha. {} si el oficio no existe o no admite ese cuerpo.
static func ficha(id_oficio: String, semilla: int, cuerpo: String = "") -> Dictionary:
	var receta: Dictionary = oficio(id_oficio)
	if receta.is_empty():
		return {}
	var dado := RandomNumberGenerator.new()
	dado.seed = hash("vecino:%s:%d" % [id_oficio, semilla])
	# El cuerpo se sortea SIEMPRE, aunque venga dado: así pedir el cuerpo a mano no cambia el resto de la ficha.
	var pesos: Dictionary = {}
	for c in (receta.get("cuerpos", {}) as Dictionary):
		if Complexion.CUERPOS.has(c) and not CUERPOS_EN_ESPERA.has(c):
			pesos[c] = receta["cuerpos"][c]
	var sorteado: String = _sorteo(dado, pesos)
	if cuerpo == "":
		cuerpo = sorteado
	if not Complexion.CUERPOS.has(cuerpo):
		return {}
	var f: Dictionary = {"oficio": id_oficio, "cuerpo": cuerpo, "semilla": semilla, "piezas": {}, "colores": {}}
	var tapadas: Array = []
	# Las ranuras se sortean por orden, y cada una gasta su tirada aunque no pueda llevar nada: quitar o añadir una pieza a una ranura no cambia las demás.
	for r in ranuras():
		var opciones: Dictionary = {}
		for p in ((receta.get("piezas", {}) as Dictionary).get(r, {}) as Dictionary):
			if String(p) == "" or (disponible(String(p)) and _admite(String(p), cuerpo) and _casa(String(p), f["piezas"].values())):
				opciones[p] = receta["piezas"][r][p]
		var elegida: String = _sorteo(dado, opciones)
		if elegida == "" or tapadas.has(r):
			continue
		f["piezas"][r] = elegida
		for t in (pieza(elegida).get("tapa", []) as Array):
			tapadas.append(String(t))
	_sortear_colores(f, receta, dado)
	f["cabeza"] = _sortear_cabeza(id_oficio, semilla, cuerpo, f["piezas"].values())
	f["silueta"] = _sortear_silueta(id_oficio, semilla, cuerpo)
	f["complexion"] = Complexion.de(cuerpo, hash("vecino:%s:%d" % [id_oficio, semilla]) & 0x7fffffff)
	_cuerpo_de_la_cabeza(f)
	return f


## Las siluetas que puede sacar el cuerpo `cuerpo` en el sorteo: {personaje: peso}, con «» = la de serie. Vacío si no tiene.
static func siluetas(cuerpo: String) -> Dictionary:
	return (datos().get("siluetas", {}) as Dictionary).get(cuerpo, {})


## LA SILUETA que le toca al vecino `semilla` de un oficio (1/1/2027, Pablo: «varios cuerpos distintos de mujer: más voluptuosa, más gorda...»):
## el personaje con el que se carga, o «» = el de serie de su cuerpo. Tiene su propio dado, como la cabeza.
static func _sortear_silueta(id_oficio: String, semilla: int, cuerpo: String) -> String:
	var pesos: Dictionary = {}
	for p in siluetas(cuerpo):
		if String(p) == "" or _silueta_valida(String(p), cuerpo):
			pesos[String(p)] = float(siluetas(cuerpo)[p])
	if pesos.is_empty():
		return ""
	var dado := RandomNumberGenerator.new()
	dado.seed = hash("silueta:%s:%d" % [id_oficio, semilla])
	return _sorteo(dado, pesos)


## ¿Es `personaje` otra silueta del cuerpo `cuerpo`? Tiene que existir y llevar la MISMA ropa que el de serie (Pj3D.cuerpo_de_ropa).
static func _silueta_valida(personaje: String, cuerpo: String) -> bool:
	var de_serie: String = String((Complexion.CUERPOS.get(cuerpo, {}) as Dictionary).get("personaje", ""))
	return de_serie != "" and Pj3D.CUERPO_DE.has(personaje) and Pj3D.cuerpo_de_ropa(personaje) == Pj3D.cuerpo_de_ropa(de_serie)


## EL CUERPO QUE PIDE LA CABEZA (1/1/2027, Pablo: «un modelo de personaje más obeso para la cara gorda»). Una cabeza puede decir en el json con qué
## personaje va (`"personaje": "habitante_grueso"`): el vecino que la lleva se carga con ese cuerpo en vez del de serie. Tiene que ser un personaje
## con la MISMA ropa que el de serie (Pj3D.cuerpo_de_ropa): el grueso es el varón engordado al cargar (Silueta), con su armario. Así una cara
## gorda no acaba sobre un cuerpo flaco ni al revés, y ni el sorteo de cuerpos ni la ropa ni los colores de nadie cambian por haber gruesos.
## Si la cabeza no pide nada, el vecino lleva la silueta de su ficha (`f["silueta"]`, la del sorteo o la escrita a mano; «» = de serie).
static func _cuerpo_de_la_cabeza(f: Dictionary) -> void:
	var c: Dictionary = f.get("complexion", {})
	if c.is_empty():
		return
	var cuerpo: String = String(f.get("cuerpo", ""))
	var de_serie: String = String((Complexion.CUERPOS.get(cuerpo, {}) as Dictionary).get("personaje", ""))
	var pedido: String = String((cabezas().get(String(f.get("cabeza", "")), {}) as Dictionary).get("personaje", ""))
	if pedido == "" or not _silueta_valida(pedido, cuerpo):
		pedido = String(f.get("silueta", ""))
	c["personaje"] = pedido if pedido != "" and _silueta_valida(pedido, cuerpo) else de_serie


## La ficha de un vecino con nombre: la de su oficio y semilla, con lo que tenga fijado a mano encima. {} si no existe.
static func ficha_de(id_vecino: String) -> Dictionary:
	var v: Dictionary = (datos().get("vecinos", {}) as Dictionary).get(id_vecino, {})
	if v.is_empty():
		return {}
	var f: Dictionary = ficha(String(v.get("oficio", "")), int(v.get("semilla", 0)), String(v.get("cuerpo", "")))
	if f.is_empty():
		return {}
	f["vecino"] = id_vecino
	f["nombre"] = String(v.get("nombre", id_vecino))
	var cambia_pieza: bool = false
	for r in (v.get("piezas", {}) as Dictionary):
		var p: String = String(v["piezas"][r])
		if p == "":
			f["piezas"].erase(r)
		elif disponible(p) and _admite(p, String(f["cuerpo"])):
			f["piezas"][r] = p
		cambia_pieza = true
	if cambia_pieza:
		# Colores de las piezas que ya no lleva, fuera; las nuevas, en su color de origen salvo que el vecino diga otro.
		for clave in (f["colores"] as Dictionary).keys():
			if not (f["piezas"] as Dictionary).values().has(String(clave).get_slice(".", 0)):
				f["colores"].erase(clave)
	for clave in (v.get("colores", {}) as Dictionary):
		f["colores"][clave] = String(v["colores"][clave])
	Complexion.fijar(f["complexion"], String(v.get("pelo", "")), String(v.get("piel", "")))
	# La cabeza escrita a mano manda («» = la del cuerpo); si no dice nada y sus piezas de ahora cubren la cabeza, la del cuerpo.
	if v.has("cabeza"):
		var pedida: String = String(v["cabeza"])
		if pedida == "" or (cabeza_disponible(pedida) and String(cabezas()[pedida].get("cuerpo", "")) == String(f["cuerpo"])):
			f["cabeza"] = pedida
	elif cubre_cabeza(f["piezas"].values()):
		f["cabeza"] = ""
	# La silueta escrita a mano («» = la de serie) manda sobre el sorteo; la que pida su cabeza manda sobre las dos.
	if v.has("silueta"):
		f["silueta"] = String(v["silueta"])
	_cuerpo_de_la_cabeza(f)
	return f


## EL PERSONAJE de una ficha: Pj3D cargado, con su complexión, vestido y teñido. Quien llama lo añade al árbol y lo coloca. null si la ficha no vale.
static func montar(f: Dictionary, alto_base: float = 1.0) -> Pj3D:
	var c: Dictionary = f.get("complexion", {})
	if c.is_empty():
		return null
	var pj := Pj3D.new()
	if not pj.cargar(String(c["personaje"])):
		pj.free()
		return null
	Complexion.aplicar(pj, c, alto_base)
	vestir(pj, f)
	pj.set_meta("ficha", f)
	return pj


## Viste a `pj` con las piezas y los colores de la ficha (quita antes lo que llevara). Devuelve las prendas puestas.
static func vestir(pj: Pj3D, f: Dictionary) -> Array:
	for p in pj.ropa_puesta().duplicate():
		pj.quitar_ropa(String(p))
	var puestas: Array = []
	for r in ranuras():
		var id: String = String((f.get("piezas", {}) as Dictionary).get(r, ""))
		if id == "" or not disponible(id):
			continue
		var prenda: String = prenda_de(id, String(f.get("cuerpo", "")))
		if prenda == "" or not pj.poner_ropa(prenda):
			continue
		puestas.append(prenda)
		pj.tenir_prenda(prenda, telas_de(id, f.get("colores", {})))
	var cabeza: String = String(f.get("cabeza", ""))
	if cabeza != "" and cabeza_disponible(cabeza) and pj.poner_ropa(String(cabezas()[cabeza]["prenda"])):
		puestas.append(String(cabezas()[cabeza]["prenda"]))
	return puestas


## Las ventanas de tinte de la pieza `id` con los colores de una ficha, como las pide Pj3D.tenir_prenda. Vacío si va en su color de origen.
static func telas_de(id: String, colores: Dictionary) -> Array:
	var res: Array = []
	var tabla: Dictionary = datos().get("colores", {})
	for nombre in (pieza(id).get("telas", {}) as Dictionary):
		var color: String = String(colores.get("%s.%s" % [id, nombre], ""))
		if color == "" or not tabla.has(color):
			continue
		var tela: Dictionary = pieza(id)["telas"][nombre]
		var c: Array = tabla[color]
		res.append({"tono": tela["tono"], "ancho": tela["ancho"], "valor": tela.get("valor", [0.0, 1.0]),
			"giro": float(c[0]) - float(tela["tono"]), "sat": float(c[1]), "val": float(c[2]) * float(tela.get("luz", 1.0))})
	return res


## La ficha en una línea, para láminas y registros: «hilandera 7 · mujer · torso: tunica_corta (granate) · …».
static func texto(f: Dictionary) -> String:
	if f.is_empty():
		return ""
	var partes: Array = ["%s %d" % [String(f.get("nombre", f["oficio"])), int(f["semilla"])], String(f["cuerpo"])]
	var personaje: String = String((f.get("complexion", {}) as Dictionary).get("personaje", ""))
	if personaje != "" and personaje != String((Complexion.CUERPOS.get(String(f["cuerpo"]), {}) as Dictionary).get("personaje", "")):
		partes[1] = "%s (%s)" % [partes[1], personaje.trim_prefix("habitante_").trim_prefix(String(f["cuerpo"]) + "_")]
	for r in ranuras():
		var id: String = String((f["piezas"] as Dictionary).get(r, ""))
		if id == "":
			continue
		var tintes: Array = []
		for clave in (f["colores"] as Dictionary):
			if String(clave).get_slice(".", 0) == id and String(f["colores"][clave]) != "":
				tintes.append(String(f["colores"][clave]))
		partes.append("%s: %s%s" % [r, id, "" if tintes.is_empty() else " (%s)" % ", ".join(tintes)])
	if String(f.get("cabeza", "")) != "":
		partes.append("cabeza: %s" % f["cabeza"])
	var c: Dictionary = f.get("complexion", {})
	if not c.is_empty():
		partes.append("pelo %s, piel %s" % [c["pelo"], c["piel"]])
	return " · ".join(partes)


## Cuántos atuendos distintos (piezas × colores, sin contar el cuerpo ni la complexión) puede dar hoy la receta de un oficio, con las piezas que ya existen.
static func atuendos_posibles(id_oficio: String) -> int:
	var receta: Dictionary = oficio(id_oficio)
	var total: int = 0
	var combos: Array = [{"piezas": [], "tapadas": []}]
	for r in ranuras():
		var nuevas: Array = []
		for combo in combos:
			var opciones: Array = []
			for p in ((receta.get("piezas", {}) as Dictionary).get(r, {}) as Dictionary):
				if String(p) == "" or (disponible(String(p)) and _casa(String(p), combo["piezas"])):
					opciones.append(String(p))
			if opciones.is_empty() or (combo["tapadas"] as Array).has(r):
				opciones = [""]
			for p in opciones:
				var n: Dictionary = {"piezas": (combo["piezas"] as Array).duplicate(), "tapadas": (combo["tapadas"] as Array).duplicate()}
				if p != "":
					n["piezas"].append(p)
					n["tapadas"].append_array(pieza(p).get("tapa", []))
				nuevas.append(n)
		combos = nuevas
	for combo in combos:
		var n: int = 1
		for p in combo["piezas"]:
			for tela in (pieza(String(p)).get("telas", {}) as Dictionary):
				n *= maxi(1, _colores_de(receta, String(p), String(tela)).size())
		total += n
	return total


## Lo que está mal en el json (vacío = todo bien). Lo pasa `herramientas/prueba_vecinos.gd`: un nombre mal escrito en una receta no da error al jugar,
## solo un vecino al que le falta una prenda.
static func errores() -> Array:
	var res: Array = []
	var d: Dictionary = datos()
	if d.is_empty():
		return ["no se puede leer %s" % RUTA]
	var tabla: Dictionary = d.get("colores", {})
	for id in piezas():
		var p: Dictionary = piezas()[id]
		if not ranuras().has(String(p.get("ranura", ""))):
			res.append("pieza %s: ranura «%s» desconocida" % [id, p.get("ranura", "")])
		for t in (p.get("tapa", []) as Array):
			if not ranuras().has(String(t)):
				res.append("pieza %s: tapa una ranura desconocida «%s»" % [id, t])
		if bool(p.get("pendiente", false)):
			continue
		var v: Variant = p.get("prenda", "")
		if v is Dictionary:
			for cuerpo in (v as Dictionary):
				if not Complexion.CUERPOS.has(cuerpo):
					res.append("pieza %s: prenda para un cuerpo desconocido «%s»" % [id, cuerpo])
		for prenda in ((v as Dictionary).values() if v is Dictionary else [v]):
			if not Ropa3D.existe(String(prenda)):
				res.append("pieza %s: su prenda «%s» no está en ropa.json" % [id, prenda])
			elif not ResourceLoader.exists(Ropa3D.CARPETA_MODELOS + String(Ropa3D.datos_de(String(prenda)).get("glb", "")) + ".glb"):
				res.append("pieza %s: falta el .glb de «%s»" % [id, prenda])
		for cuerpo in (p.get("cuerpos", []) as Array):
			if not Complexion.CUERPOS.has(cuerpo):
				res.append("pieza %s: cuerpo desconocido «%s»" % [id, cuerpo])
		for otra in (p.get("no_con", []) as Array):
			if not piezas().has(otra):
				res.append("pieza %s: no casa con una pieza desconocida «%s»" % [id, otra])
	for id in cabezas():
		var cab: Dictionary = cabezas()[id]
		if not Complexion.CUERPOS.has(String(cab.get("cuerpo", ""))):
			res.append("cabeza %s: cuerpo desconocido «%s»" % [id, cab.get("cuerpo", "")])
		if not cabeza_disponible(String(id)):
			res.append("cabeza %s: su prenda «%s» no está en ropa.json o le falta el .glb" % [id, cab.get("prenda", "")])
		elif String(Ropa3D.datos_de(String(cab["prenda"])).get("cuerpo", "")) != Pj3D.cuerpo_de_ropa(String((Complexion.CUERPOS.get(String(cab.get("cuerpo", "")), {}) as Dictionary).get("personaje", ""))):
			res.append("cabeza %s: su prenda «%s» es de otro cuerpo" % [id, cab["prenda"]])
		if cab.has("personaje") and (not Pj3D.CUERPO_DE.has(String(cab["personaje"]))
				or Pj3D.cuerpo_de_ropa(String(cab["personaje"])) != Pj3D.cuerpo_de_ropa(String((Complexion.CUERPOS.get(String(cab.get("cuerpo", "")), {}) as Dictionary).get("personaje", "")))):
			res.append("cabeza %s: el personaje «%s» no existe o no lleva la ropa de su cuerpo" % [id, cab["personaje"]])
	for cuerpo in (datos().get("siluetas", {}) as Dictionary):
		if not Complexion.CUERPOS.has(cuerpo):
			res.append("siluetas: cuerpo desconocido «%s»" % cuerpo)
			continue
		for p in siluetas(String(cuerpo)):
			if String(p) != "" and not _silueta_valida(String(p), String(cuerpo)):
				res.append("siluetas de %s: el personaje «%s» no existe o no lleva la ropa de su cuerpo" % [cuerpo, p])
	for id in oficios():
		var receta: Dictionary = oficio(id)
		var algun_cuerpo: bool = false
		for c in (receta.get("cuerpos", {}) as Dictionary):
			if not Complexion.CUERPOS.has(c):
				res.append("oficio %s: cuerpo desconocido «%s»" % [id, c])
			elif float(receta["cuerpos"][c]) > 0.0 and not CUERPOS_EN_ESPERA.has(c):
				algun_cuerpo = true
		if not algun_cuerpo:
			res.append("oficio %s: ningún cuerpo que se pueda sortear" % id)
		for r in (receta.get("piezas", {}) as Dictionary):
			if not ranuras().has(r):
				res.append("oficio %s: ranura desconocida «%s»" % [id, r])
			for p in (receta["piezas"][r] as Dictionary):
				if String(p) == "":
					continue
				if pieza(String(p)).is_empty():
					res.append("oficio %s: pieza desconocida «%s»" % [id, p])
				elif String(pieza(String(p)).get("ranura", "")) != String(r):
					res.append("oficio %s: «%s» va en %s, no en %s" % [id, p, pieza(String(p)).get("ranura", ""), r])
		for clave in (receta.get("colores", {}) as Dictionary):
			res.append_array(_errores_de_clave("oficio %s" % id, String(clave), (receta["colores"][clave] as Dictionary).keys(), tabla))
	for id in vecinos():
		var v: Dictionary = d["vecinos"][id]
		if oficio(String(v.get("oficio", ""))).is_empty():
			res.append("vecino %s: oficio desconocido «%s»" % [id, v.get("oficio", "")])
		if String(v.get("cuerpo", "")) != "" and not Complexion.CUERPOS.has(String(v["cuerpo"])):
			res.append("vecino %s: cuerpo desconocido «%s»" % [id, v["cuerpo"]])
		for r in (v.get("piezas", {}) as Dictionary):
			var p: String = String(v["piezas"][r])
			if not ranuras().has(r):
				res.append("vecino %s: ranura desconocida «%s»" % [id, r])
			elif p != "" and String(pieza(p).get("ranura", "")) != String(r):
				res.append("vecino %s: «%s» no es una pieza de %s" % [id, p, r])
		for clave in (v.get("colores", {}) as Dictionary):
			res.append_array(_errores_de_clave("vecino %s" % id, String(clave), [v["colores"][clave]], tabla))
		if String(v.get("cabeza", "")) != "" and not cabezas().has(String(v["cabeza"])):
			res.append("vecino %s: cabeza desconocida «%s»" % [id, v["cabeza"]])
		if String(v.get("silueta", "")) != "" and not _silueta_valida(String(v["silueta"]), String(v.get("cuerpo", ""))):
			res.append("vecino %s: la silueta «%s» no existe o no es de su cuerpo" % [id, v["silueta"]])
		if not Complexion.fijar({}, String(v.get("pelo", "")), String(v.get("piel", ""))):
			res.append("vecino %s: pelo «%s» o piel «%s» desconocidos" % [id, v.get("pelo", ""), v.get("piel", "")])
	return res


static func _errores_de_clave(quien: String, clave: String, colores: Array, tabla: Dictionary) -> Array:
	var res: Array = []
	var p: Dictionary = pieza(clave.get_slice(".", 0))
	if p.is_empty() or clave.get_slice_count(".") != 2:
		return ["%s: color para «%s», que no es pieza.tela" % [quien, clave]]
	if not bool(p.get("pendiente", false)) and not (p.get("telas", {}) as Dictionary).has(clave.get_slice(".", 1)):
		res.append("%s: «%s» no tiene la tela «%s»" % [quien, clave.get_slice(".", 0), clave.get_slice(".", 1)])
	for c in colores:
		if String(c) != "" and not tabla.has(String(c)):
			res.append("%s: color desconocido «%s» en %s" % [quien, c, clave])
	return res


## ¿Se puede llevar `id` con las piezas ya elegidas? `no_con` en el json: piezas de OTRA ranura con las que no casa.
## 1/1/2027: el mandil es un tubo estrecho hasta la rodilla y la falda larga una campana; puestos a la vez, el mandil asomaba a rayas por dentro de la
## falda (lámina de reparto). No es cosa de ranuras (una falda sí va con un corpiño o una túnica), así que se dice pieza a pieza.
static func _casa(id: String, puestas: Array) -> bool:
	for otra in puestas:
		if (pieza(id).get("no_con", []) as Array).has(otra) or (pieza(String(otra)).get("no_con", []) as Array).has(id):
			return false
	return true


static func _admite(id: String, cuerpo: String) -> bool:
	var cuerpos: Array = pieza(id).get("cuerpos", [])
	return (cuerpos.is_empty() or cuerpos.has(cuerpo)) and Ropa3D.existe(prenda_de(id, cuerpo))


static func _colores_de(receta: Dictionary, id: String, tela: String) -> Dictionary:
	return (receta.get("colores", {}) as Dictionary).get("%s.%s" % [id, tela], {})


## Un color por tela de cada pieza de la ficha, de los que la receta admite para ella; sin receta para esa tela, su color de origen.
static func _sortear_colores(f: Dictionary, receta: Dictionary, dado: RandomNumberGenerator) -> void:
	for r in ranuras():
		var id: String = String((f["piezas"] as Dictionary).get(r, ""))
		if id == "":
			continue
		for tela in (pieza(id).get("telas", {}) as Dictionary):
			var opciones: Dictionary = _colores_de(receta, id, String(tela))
			if not opciones.is_empty():
				f["colores"]["%s.%s" % [id, tela]] = _sorteo(dado, opciones)


## Una clave del diccionario {opción: peso}, por peso. Gasta SIEMPRE una tirada (aunque no haya opciones) y recorre las claves ordenadas: el resultado no
## depende del orden en que estén escritas en el json.
static func _sorteo(dado: RandomNumberGenerator, pesos: Dictionary) -> String:
	var r: float = dado.randf()
	var claves: Array = pesos.keys()
	claves.sort()
	var total: float = 0.0
	for k in claves:
		total += maxf(0.0, float(pesos[k]))
	if total <= 0.0:
		return ""
	r *= total
	for k in claves:
		r -= maxf(0.0, float(pesos[k]))
		if r <= 0.0:
			return String(k)
	return String(claves[claves.size() - 1])
