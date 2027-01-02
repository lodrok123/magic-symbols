class_name Sintesis
extends RefCounted

const Afinidades = preload("res://nucleo/afinidades.gd")
const Grados = preload("res://nucleo/grados_sintesis.gd")
const ELEMENTALES := ["bomba_resina", "bola_helada", "fruto_chispa"]
const PRODUCTO := {
	"fuego":"bomba_resina", "hielo":"bola_helada", "rayo":"fruto_chispa",
	"agua":"orbe_agua", "tierra":"orbe_tierra", "viento":"orbe_viento",
	"magma":"orbe_magma", "naturaleza":"orbe_naturaleza"
}

## Comparte la salida entre la mesa, la entrega y el registro de partida.
static func resultado(id: String, eleccion: Dictionary) -> String:
	var base := String(BD.receta(id).get("da", ""))
	if id not in Grados.BASES or eleccion.is_empty():
		return base
	var mezcla := afinidad(eleccion)
	var producto := base.get_slice(":",0)
	if id in ELEMENTALES and mezcla.elemento != "":
		producto = PRODUCTO[mezcla.elemento]
	return producto + Grados.SUFIJOS[Grados.grado(mezcla.neto)] + ":" + base.get_slice(":",1)

static func afinidad(eleccion: Dictionary) -> Dictionary:
	return Afinidades.mezclar(eleccion)

## LA SÍNTESIS (F3 de PLAN_BASE_DATOS §4, 29/10, Juego): hacer cosas con lo que llevas en la bolsa. Todo sale de `nucleo/datos/recetas.tsv`; aquí no hay una receta escrita.
##
## UNA RECETA pide `requiere` (una lista `etiqueta>=n`) y, a veces, un `ancla` (un ingrediente obligatorio). La bolsa cumple si, SUMANDO la `potencia` de los objetos que el jugador
## pone sobre la mesa (cada objeto cuenta a CADA una de sus etiquetas), cada etiqueta llega a `n`. El jugador ELIGE qué gastar (`eleccion` = objeto -> unidades); lo que sobra NO se devuelve.
## `oro` lo cobra el alquimista (0 en la hoguera). `da` es `objeto:n` o `mejora:<id>` (sube un nivel con `Mejoras.subir`). `donde` ∈ alquimista, hoguera.
##
## SIN INTERFAZ: la pestaña «Síntesis» es del Pipeline. Este archivo es la API que pinta: `conocidas(donde)` -> qué recetas enseñar; `puede(id, eleccion)` -> la barra de cada
## etiqueta (`falta`) y por qué no; `sugerir(id)` -> el botón «Sugerir»; `hacer(id, eleccion)` -> el botón «Hacer». Las señales viven en la instancia única (`Sintesis.i()`):
## `descubierta(id)`, `hecha(id)`, `aviso(texto)` y `sintesis_abierta(donde)` (la hoguera y el alquimista la emiten, ver `abrir`).
##
## `se_conoce` (qué recetas aparecen en el libro), seis formas: `siempre` · `al tener los ingredientes` · `flag:<nombre>` · `mejora:<id>>=<n>` · `tener:<objeto>` · `al entrar en una
## zona con <estado>`. Una receta que se descubre se apunta en `Partida.recetas_conocidas` y ya no se olvida (viaja con la partida). La última lee `estados_zona`, la lista de
## estados del mundo de la zona donde está la jugadora; el nivel la rellena (F4 la conecta a los estados del mundo).

signal descubierta(id: String)
signal hecha(id: String)
signal aviso(texto: String)
signal sintesis_abierta(donde: String)

static var _inst: Sintesis = null
## Estados del mundo de la zona actual («calor», «frio»...), que rellena el nivel. De momento una variable: F4 la conecta.
static var estados_zona: Array = []
## 2/12 (revisión de interfaz A): la síntesis tira también del COFRE MÁGICO (`Estado.almacen`), no solo de la mochila. Al hacer, gasta primero de la mochila
## y lo que falte del cofre. Era la queja nº 1 de Little Witch in the Woods: guardar algo y no poder cocinarlo. false = solo la mochila (como antes).
static var USA_ALMACEN: bool = true


## Cuántas unidades de `id` hay para sintetizar: mochila + (si `USA_ALMACEN`) cofre mágico.
static func usa_cofre(receta: String) -> bool:
	return USA_ALMACEN and (receta == "" or BD.receta(receta).get("tipo") != "comida")


static func disponible(id: String, e: Estado = null, receta: String = "") -> int:
	var est: Estado = e if e != null else Estado.i()
	return est.cuenta(id) + (est.en_almacen(id) if usa_cofre(receta) else 0)


## El nombre de una receta para mostrarlo («Trago de savia»); el id si la tabla no trae nombre.
static func nombre_receta(id: String) -> String:
	return String(BD.receta(id).get("nombre", id))


## Las recetas YA CONOCIDAS en las que entra `id` (como ancla o porque aporta a una etiqueta que piden), sin descubrir ninguna nueva. Para «Usos conocidos».
static func recetas_que_usan(id: String) -> Array:
	var res: Array = []
	var ets: Array = Objetos.etiquetas(id)
	for rid in BD.recetas():
		var r: Dictionary = BD.recetas()[rid]
		var conocida: bool = String(r.get("se_conoce", "siempre")) == "siempre" or Partida.recetas_conocidas.has(String(rid))
		if not conocida:
			continue
		var usa: bool = ancla(String(rid)) == id
		if not usa and Objetos.potencia(id) > 0:
			var req: Dictionary = requisitos(String(rid))
			for et in ets:
				if req.has(String(et)):
					usa = true
					break
		if usa:
			res.append(String(rid))
	return res


static func i() -> Sintesis:
	if _inst == null:
		_inst = Sintesis.new()
	return _inst


## Abre la síntesis en `donde` ("hoguera" o "alquimista"): avisa a quien la pinte. Sin interfaz, no pasa nada más.
static func abrir(donde: String) -> void:
	PlayLog.event("sintesis_abierta", {"taller": donde})
	i().sintesis_abierta.emit(donde)


## --- Lectura de la receta ---

## `requiere` de la receta como etiqueta -> n (`["vital>=3", "agua>=2"]` -> {vital: 3, agua: 2}).
static func requisitos(id: String) -> Dictionary:
	var r: Dictionary = {}
	for t in (BD.receta(id).get("requiere", []) as Array):
		var par: PackedStringArray = String(t).split(">=")
		if par.size() == 2:
			r[par[0].strip_edges()] = par[1].strip_edges().to_int()
	return r


static func ancla(id: String) -> String:
	return String(BD.receta(id).get("ancla", ""))


## Lo que suman las unidades elegidas a cada etiqueta: potencia × unidades, para CADA etiqueta del objeto.
static func totales(eleccion: Dictionary) -> Dictionary:
	var t: Dictionary = {}
	for obj in eleccion:
		var n: int = int(eleccion[obj])
		if n <= 0:
			continue
		for et in Objetos.etiquetas(String(obj)):
			t[String(et)] = int(t.get(String(et), 0)) + Objetos.potencia(String(obj)) * n
	return t


## --- Qué recetas se enseñan ---

## Las recetas conocidas (en el orden de la tabla), opcionalmente solo las de `donde`. Descubrir una (su `se_conoce` se cumple por primera vez) la apunta para siempre.
static func conocidas(donde: String = "") -> Array[String]:
	var res: Array[String] = []
	for id in BD.recetas():
		var r: Dictionary = BD.recetas()[id]
		if donde != "" and not (r.get("donde", []) as Array).has(donde):
			continue
		if es_conocida(String(id)):
			res.append(String(id))
	return res


## ¿Se conoce `id`? Mira primero lo ya descubierto y, si no, evalúa su `se_conoce` (y, si se cumple, lo descubre: apunta y avisa).
static func es_conocida(id: String) -> bool:
	var r: Dictionary = BD.receta(id)
	if r.is_empty():
		return false
	var cond: String = String(r.get("se_conoce", "siempre"))
	if cond == "siempre":
		return true
	if Partida.recetas_conocidas.has(id):
		return true
	if not cumple_se_conoce(id, cond):
		return false
	Partida.recetas_conocidas.append(id)
	i().descubierta.emit(id)
	return true


## Las recetas que enseña la flag `flag` (`se_conoce = flag:<flag>`), en el orden de la tabla.
static func recetas_de_flag(flag: String) -> Array[String]:
	var res: Array[String] = []
	if flag == "":
		return res
	for id in BD.recetas():
		var cond: String = String((BD.recetas()[id] as Dictionary).get("se_conoce", ""))
		if cond.begins_with("flag:") and cond.substr(5).strip_edges() == flag:
			res.append(String(id))
	return res


## Apunta YA las recetas de `flag` (27/12/2026: el cofre enseña su receta al abrirse, sin esperar a que se abra el taller) y devuelve solo las NUEVAS.
## No mira la flag: quien llama sabe que la va a poner (el cofre da el botín y avisa justo antes de ponerla).
static func aprender_de_flag(flag: String) -> Array[String]:
	var nuevas: Array[String] = []
	for id in recetas_de_flag(flag):
		if Partida.recetas_conocidas.has(id):
			continue
		Partida.recetas_conocidas.append(id)
		i().descubierta.emit(id)
		nuevas.append(id)
	return nuevas


## Evalúa una condición de `se_conoce` SIN apuntar nada. Una condición que no se entiende no se cumple (y avisa por consola: sería una errata de la tabla).
static func cumple_se_conoce(id: String, cond: String) -> bool:
	if cond == "siempre":
		return true
	if cond == "al tener los ingredientes":
		var sug: Dictionary = sugerir(id)
		var p: Dictionary = puede(id, sug)
		return (p["falta"] as Dictionary).is_empty() and String(p["ancla_falta"]) == ""
	if cond.begins_with("flag:"):
		return Flags.i().tiene(cond.substr(5).strip_edges())
	if cond.begins_with("mejora:"):
		var par: PackedStringArray = cond.substr(7).split(">=")
		return par.size() == 2 and Mejoras.nivel(par[0].strip_edges()) >= par[1].strip_edges().to_int()
	if cond.begins_with("tener:"):
		return Estado.i().cuenta(cond.substr(6).strip_edges()) > 0
	if cond.begins_with("al entrar en una zona con "):
		return estados_zona.has(cond.substr(26).strip_edges())
	push_warning("Sintesis: no entiendo se_conoce «%s» de la receta %s" % [cond, id])
	return false


## --- ¿Se puede? ---

## ¿Se puede hacer `id` con `eleccion` (objeto -> unidades) en `donde` ("" = no se mira el sitio)? Devuelve
## `{ok, falta: etiqueta -> lo que le falta, oro_falta, ancla_falta (id o ""), no_hay: objeto -> lo que sobra de la elección sobre lo que llevas, motivo}`.
## `motivo` ("" si ok) es lo primero que se le diría al jugador: «receta», «lugar», «tope», «ancla», «falta», «bolsa», «oro».
static func puede(id: String, eleccion: Dictionary, donde: String = "") -> Dictionary:
	var res: Dictionary = {"ok": false, "falta": {}, "oro_falta": 0, "ancla_falta": "", "no_hay": {}, "motivo": ""}
	var r: Dictionary = BD.receta(id)
	if r.is_empty():
		res["motivo"] = "receta"
		return res
	var e: Estado = Estado.i()
	var condicion := String(r.get("se_conoce",""))
	if condicion.begins_with("tener:gema_") and not cumple_se_conoce(id,condicion):
		res["motivo"] = "gema"
		return res
	var tot: Dictionary = totales(eleccion)
	var req: Dictionary = requisitos(id)
	for et in req:
		var f: int = int(req[et]) - int(tot.get(et, 0))
		if f > 0:
			(res["falta"] as Dictionary)[et] = f
	var anc: String = ancla(id)
	if anc != "" and (int(eleccion.get(anc, 0)) <= 0 or disponible(anc, e, id) <= 0):
		res["ancla_falta"] = anc
	res["oro_falta"] = maxi(0, int(r.get("oro", 0)) - e.oro)
	for obj in eleccion:
		var sobra: int = int(eleccion[obj]) - disponible(String(obj), e, id)
		if sobra > 0:
			(res["no_hay"] as Dictionary)[String(obj)] = sobra
	var motivo: String = ""
	if donde != "" and not (r.get("donde", []) as Array).has(donde):
		motivo = "lugar"
	elif _al_tope(r):
		motivo = "tope"
	elif String(res["ancla_falta"]) != "":
		motivo = "ancla"
	elif not (res["falta"] as Dictionary).is_empty():
		motivo = "falta"
	elif not (res["no_hay"] as Dictionary).is_empty():
		motivo = "bolsa"
	elif int(res["oro_falta"]) > 0:
		motivo = "oro"
	res["motivo"] = motivo
	res["ok"] = motivo == ""
	return res


## La receta sube una mejora que ya está en su tope.
static func _al_tope(r: Dictionary) -> bool:
	var da: String = String(r.get("da", ""))
	return da.begins_with("mejora:") and Mejoras.al_tope(da.substr(7))


## --- Sugerir ---

## Rellena la elección sola con lo MÁS BARATO de la bolsa: primero el ancla (una unidad), luego los objetos que suben alguna etiqueta pendiente, de menos a más potencia, y de
## uno en uno mientras sigan sirviendo. NUNCA gasta un épico o legendario salvo que sea el ancla. Devuelve una elección que `puede` acepta, o, si la bolsa no da, la mejor parcial.
static func sugerir(id: String) -> Dictionary:
	var eleccion: Dictionary = {}
	var r: Dictionary = BD.receta(id)
	if r.is_empty():
		return eleccion
	var e: Estado = Estado.i()
	var req: Dictionary = requisitos(id)
	var anc: String = ancla(id)
	if anc != "" and disponible(anc, e, id) > 0:
		eleccion[anc] = 1
	var cand: Array = []
	var ids: Array = e.items.keys()
	if usa_cofre(id):
		for k in e.almacen.keys():
			if not ids.has(k):
				ids.append(k)
	for obj in ids:
		var o: String = String(obj)
		if Objetos.calidad(o) != Objetos.CALIDAD_COMUN and o != anc:
			continue                                              # los épicos y legendarios se gastan a propósito, no por sugerencia
		var sirve: bool = false
		for et in Objetos.etiquetas(o):
			if req.has(String(et)):
				sirve = true
		if sirve and Objetos.potencia(o) > 0:
			cand.append(o)
	cand.sort_custom(func(a: String, b: String) -> bool:
		var pa: int = Objetos.potencia(a)
		var pb: int = Objetos.potencia(b)
		return pa < pb or (pa == pb and a < b))
	for o in cand:
		while disponible(o, e, id) > int(eleccion.get(o, 0)) and _sirve_aun(o, req, eleccion):
			eleccion[o] = int(eleccion.get(o, 0)) + 1
	return eleccion


## ¿Una unidad más de `o` sube alguna etiqueta que todavía no llega a lo que pide la receta?
static func _sirve_aun(o: String, req: Dictionary, eleccion: Dictionary) -> bool:
	var tot: Dictionary = totales(eleccion)
	for et in Objetos.etiquetas(o):
		if req.has(String(et)) and int(tot.get(String(et), 0)) < int(req[String(et)]):
			return true
	return false


## --- Hacer ---

## Hace la receta si `puede`: quita de la bolsa EXACTAMENTE lo elegido (lo que sobra de potencia no se devuelve), cobra el oro y da lo que diga `da`. Si lo que da no cabe en la
## bolsa NO se hace nada (no se destruyen ingredientes sin dar algo): se avisa y todo queda como estaba.
static func hacer(id: String, eleccion: Dictionary, donde: String = "", comer_al_preparar: Callable = Callable()) -> bool:
	if comer_al_preparar.is_valid() and (donde != "cocina" or BD.receta(id).get("tipo") != "comida"):
		return false
	var p: Dictionary = puede(id, eleccion, donde)
	if not bool(p["ok"]):
		i().aviso.emit(_texto_motivo(String(p["motivo"])))
		return false
	var r: Dictionary = BD.receta(id)
	var e: Estado = Estado.i()
	var antes: Dictionary = e.items.duplicate()
	var antes_cofre: Dictionary = e.almacen.duplicate()
	for obj in eleccion:
		var n_obj: int = int(eleccion[obj])
		if n_obj <= 0:
			continue
		# 2/12: primero de la mochila; lo que falte, del cofre mágico.
		var de_mochila: int = mini(n_obj, e.cuenta(String(obj)))
		if de_mochila > 0:
			e.quitar(String(obj), de_mochila)
		var de_cofre: int = n_obj - de_mochila
		if de_cofre > 0:
			var resto: int = e.en_almacen(String(obj)) - de_cofre
			if resto > 0:
				e.almacen[String(obj)] = resto
			else:
				e.almacen.erase(String(obj))
	var da := resultado(id, eleccion)
	var dado: bool = false
	if comer_al_preparar.is_valid():
		# No hace falta un hueco libre para el plato que se come al momento.
		comer_al_preparar.call(float(Objetos.efecto(da.get_slice(":", 0))["cura"]))
		dado = true
	elif da.begins_with("mejora:"):
		dado = Mejoras.subir(da.substr(7))
	else:
		var par: PackedStringArray = da.split(":")
		var obj: String = par[0]
		var n: int = par[1].to_int() if par.size() > 1 else 1
		dado = obj != "" and e.sitio_para(obj) >= n and e.agregar(obj, n) >= n
		if not dado:
			i().aviso.emit("No te cabe en la mochila")
	if not dado:
		e.items = antes                                          # nada se pierde
		e.almacen = antes_cofre
		e.cambiado.emit()
		return false
	if int(r.get("oro", 0)) > 0:
		e.gastar_oro(int(r["oro"]))
	PlayLog.event("sintesis_hecha", {"receta": id, "taller": donde, "ingredientes": eleccion,
		"resultado": da, "coste": int(r.get("oro", 0))})
	for obj in eleccion:
		if int(eleccion[obj]) > 0:
			e.registrar_uso(obj)
	if e.receta_fijada == id:
		e.receta_fijada = ""
	i().hecha.emit(id)
	return true


static func _texto_motivo(motivo: String) -> String:
	match motivo:
		"gema":
			return "Falta la gema legendaria del brazal"
		"lugar":
			return "Aquí no se hace eso"
		"tope":
			return "Ya no puede mejorar más"
		"ancla":
			return "Falta el ingrediente base"
		"falta":
			return "Faltan ingredientes"
		"bolsa":
			return "No llevas eso"
		"oro":
			return "No te llega el oro"
	return "No se puede"


## --- Pigmentos como objetos ---

## Un objeto de uso «pigmento» (`efecto.pigmento = <id de Tinta.PIGMENTOS>`) se CARGA en la tinta: gasta UNA unidad y el siguiente hechizo de su elemento sale ×1,5 (10/11).
## Solo uno cargado: si había otro, su frasco vuelve a la mochila. Si ya está cargado ese mismo, no hace nada (false).
## `tinta` = la de la jugadora (por defecto `Partida.tinta`). false si no es un pigmento, el id no existe en `Tinta.PIGMENTOS`, no hay tinta o no lo llevas.
static func aplicar_pigmento(objeto: String, tinta: Tinta = null, e: Estado = null) -> bool:
	var est: Estado = e if e != null else Estado.i()
	var t: Tinta = tinta if tinta != null else Partida.tinta
	if t == null or String(BD.objeto(objeto).get("uso", "")) != "pigmento" or est.cuenta(objeto) <= 0:
		return false
	var pig: String = String(Objetos.efecto(objeto).get("pigmento", ""))
	if not Tinta.PIGMENTOS.has(pig):
		push_warning("Sintesis: el objeto %s pide el pigmento «%s», que no existe en Tinta.PIGMENTOS" % [objeto, pig])
		return false
	var anterior: String = t.pigmento if t.pigmento_cargado() else ""
	if anterior == pig:
		return false                          # 10/11: ya está cargado ese: no se gasta otro
	if not t.activar_pigmento(pig):
		return false
	est.quitar(objeto)
	est.registrar_uso(objeto)
	if anterior != "":
		var frasco: String = objeto_de_pigmento(anterior)
		if frasco != "":
			est.agregar(frasco, 1)            # 10/11: solo uno cargado; el anterior vuelve a la mochila (no se pierde)
	return true


## El objeto de la tabla cuyo efecto es `pigmento=<id>` ("" si ninguno).
static func objeto_de_pigmento(id: String) -> String:
	for o in Objetos.DATOS:
		if String(Objetos.efecto(String(o)).get("pigmento", "")) == id:
			return String(o)
	return ""
