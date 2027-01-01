class_name Estado
extends RefCounted

## EL ESTADO DE LA PARTIDA que viaja con el jugador: oro, mochila y mejoras.
##
## Es un único objeto compartido (Estado.i()). Quien necesite oro o inventario lo pide
## aquí; quien quiera enterarse de cambios escucha `cambiado`. No dibuja nada.
##
## MOCHILA. Cada hueco guarda una pila de UN solo tipo de objeto, hasta `Objetos.pila(id)` unidades (columna `pila` de objetos.tsv: 20 los ingredientes, 9 los frascos,
## 1 la ropa y las llaves, 999 el oro; 9 si el objeto no está en la tabla). `PILA_MAX` (9) queda solo como el valor de siempre para quien aún la lea (bolsa_ui.gd).
## Empieza con CAPACIDAD_INICIAL huecos y el alquimista la sube hasta CAPACIDAD_MAX.

signal cambiado
signal enemigo_muerto(pos: Vector2, id: String)
signal objeto_conseguido(id: String)

const CAPACIDAD_INICIAL: int = 12       ## 14/11 (playtest de Pablo): +4; con 8 se llenaba y no se podían entregar las hierbas
const CAPACIDAD_MAX: int = 24           ## 12 + 3 mejoras de bolsa × 4
const PILA_MAX: int = 9
const VIDA_BASE: float = 100.0
const CURA_BASE: float = 40.0          ## = la cura de `pocion` en objetos.tsv (antes 35, sin nadie que la leyera)

static var _inst: Estado = null

var oro: int = 0
var capacidad: int = CAPACIDAD_INICIAL
var items: Dictionary = {}        ## id -> cantidad
var mejoras: Dictionary = {}      ## id de mejora -> nivel
var vida_max: float = VIDA_BASE
var cura_pocion: float = CURA_BASE
var vel_extra: float = 0.0
## F3 (29/10): DEF plana de la jugadora que dan las mejoras (`Mejoras`, campo `defensa`). La de la ropa puesta se suma aparte (`Ropa3D.defensa_ids`) en `Jugador3D.defensa_total`.
var defensa: float = 0.0
## Huecos de partida: la bolsa vale `capacidad_base` + lo que dé la mejora `capacidad`. Se guarda el TOTAL (`bolsa.capacidad`) y al cargar se deduce la base,
## de modo que `Mejoras.aplicar_todas()` es idempotente (calcula desde la base, no acumula).
var capacidad_base: int = CAPACIDAD_INICIAL
## 24/10 (HUD estilo Echoes of Wisdom): lo que viaja con la partida del menú y los frascos. `frascos_tinta`: frascos de reserva de tinta llenos (los usa
## `Tinta`; empieza con los de `Tinta.FRASCOS_INICIALES`). `consumible_equipado`: el consumible que gasta Q ("" = ninguno; lo gestiona `Consumibles`).
var frascos_tinta: int = 3          ## = Tinta.FRASCOS_INICIALES (literal para no cruzar las dos clases en un inicializador)
var consumible_equipado: String = ""
## 10/11 (docs/PROPUESTA_CONSUMIBLES.md §2): la RUEDA DE LANZABLES, acceso rápido de HUECOS_RUEDA huecos (uno por dirección; "" = vacío). Lo que va en cada hueco se
## elige en la mochila (`poner_en_rueda`); el hueco recuerda el objeto aunque se acabe. `rueda_elegido` = el hueco que lanza la G. `rueda_vistos`: los lanzables
## que ya se han cogido alguna vez (el primero de cada uno entra solo en un hueco libre; luego, la jugadora manda).
const HUECOS_RUEDA: int = 6
const PILA_PIEZAS: int = 99                 ## 11/11: lo que cabe de una pieza de mejora (no ocupa hueco)
## 11/11: se juntaron las piezas de una mejora y ha subido (`mejora` = id de mejoras.tsv). La UI lo anuncia («¡+20 de vida máxima!»).
signal pieza_completada(objeto: String, mejora: String)
## 2/12 (revisión de interfaz, tanda 2 «la bolsa»): EL BOLSILLO DE POCIONES, HEBILLAS huecos fijos para consumibles ("" = libre). R recorre SOLO lo que va
## en el bolsillo (`Consumibles.disponibles`) y Q usa el equipado. El primero de cada consumible que coges entra solo en una hebilla libre (`bolsillo_vistos`); luego
## manda la jugadora desde la bolsa (`poner_en_bolsillo` / `quitar_de_bolsillo`). La hebilla recuerda su consumible aunque se acabe. Lo del bolsillo sigue
## ocupando sus huecos de la mochila: el bolsillo es dónde va, no sitio extra. `claves_vistas`: los objetos del cordel que has tenido alguna vez (una llave
## gastada sale como «usada», no como silueta). Los tres viajan dentro de la sección `bolsa` de la partida.
const HEBILLAS: int = 4
var bolsillo: Array = ["", "", "", ""]
var bolsillo_vistos: Array = []
var favoritos: Array = []
var usos_morral: Dictionary = {}
var receta_fijada := ""

func registrar_uso(id: String) -> void:
	usos_morral[id] = int(usos_morral.get(id, 0)) + 1

var claves_vistas: Array = []
var rueda: Array = ["", "", "", "", "", ""]
var rueda_elegido: int = 0
var rueda_vistos: Array = []
## 11/11: lo comprado en cada tienda ("tienda/objeto" -> unidades), para las existencias limitadas de `tiendas.tsv` (ver `Tiendas`). Viaja con la partida.
var tiendas_compras: Dictionary = {}
var bosque_retorno_cueva: String = "" ## Bosque desde el que se entró en Cueva.
## ASISTENCIA AL TRAZO (Fase 14.4): 0 = dibujar como siempre (no se calcula nada); 1 = ayuda máxima. La guía fantasma y el imán del
## trazo (tope 0,6 de fuerza) escalan con esto. Empieza en 0,5: ayuda sin quitarle protagonismo a la mano. Es una opción del jugador,
## no una mejora: no se pierde ni se compra.
var asistencia: float = 0.5
## TRAZO RECTO (Fase 14.4, 16/10): lo dibujado se convierte en tramos rectos en las ocho direcciones del compás (GestureRectify), y
## eso es lo que se ve, se reconoce y se graba. Sin rejilla: solo se corrigen las direcciones. `false` = trazo libre, como antes.
var trazo_recto: bool = true
## LANZAMIENTO INTELIGENTE (27/10, A1): `true` = pulsar 1/2/3 lanza al instante hacia el ratón, sin indicador. `false` = mantener la tecla enseña el indicador y soltar lanza. Opción del jugador; la lee `Lanzador3D`.
var lanzamiento_inteligente: bool = false


static func i() -> Estado:
	if _inst == null:
		_inst = Estado.new()
	return _inst


## Partida nueva: borra todo (se llama al abrir un nivel).
static func nuevo() -> Estado:
	_inst = Estado.new()
	return _inst


# Orden físico del brazal, compartido con la selección 1–4.
const GEMAS := ["gema_resina", "gema_baba", "gema_humo", "gema_rocio"]
# 27/12/2026 (reparto de cofres): el cofre de la ruta que da cada gema. Al cargar, un cofre de esta lista ya abierto devuelve su gema (`Partida`), así que aquí
# solo pueden estar los que la dan en su `da=`. La de humo no la da ningún cofre de la ruta (""). Los cofres viejos (Bosque 01, etc.) ya no dan gema.
const COFRES_GEMAS := ["gondprision.gs_ronda.cofre", "gondladera.cats5.cofre", "", "gondprision.gs_caneria.cofre"]
const PISTAS_GEMAS := ["Prisión Moura · Las bocas de fuego", "Ladera · El montacargas", "Todavía no se encuentra", "Prisión Moura · La cañería enterrada"]

func engarzada(i: int) -> bool:
	return i>=0 and i<GEMAS.size() and cuenta(GEMAS[i])>0


func cuenta(id: String) -> int:
	return int(items.get(id, 0))


func huecos_usados() -> int:
	var n: int = 0
	for id in items:
		if Objetos.es_pieza(String(id)) or Objetos.va_al_cordel(String(id)):
			continue                          # 11/11: las piezas de mejora no ocupan hueco (como las llaves de Zelda); 2/12: los objetos clave del cordel, tampoco
		n += int(ceil(float(items[id]) / float(Objetos.pila(String(id)))))
	return n


## Cuántas unidades de `id` caben todavía: los huecos libres a la pila de ESE objeto, más lo que le falta a su última pila para llenarse.
func sitio_para(id: String) -> int:
	if id in GEMAS:
		return 0 if cuenta(id)>0 else 1
	if Objetos.es_pieza(id) or Objetos.va_al_cordel(id):
		return PILA_PIEZAS                    # 11/11: una pieza de mejora siempre cabe; 2/12: un objeto clave, también
	var pila: int = Objetos.pila(id)
	var libres: int = capacidad - huecos_usados()
	var actual: int = cuenta(id)
	var resto_pila: int = (pila - actual % pila) % pila
	return libres * pila + resto_pila


## Mete `n` unidades; devuelve cuántas entraron de verdad.
func agregar(id: String, n: int = 1) -> int:
	var cabe: int = mini(n, sitio_para(id))
	if cabe <= 0:
		return 0
	items[id] = cuenta(id) + cabe
	_rueda_al_coger(id)
	_bolsillo_al_coger(id)
	objeto_conseguido.emit(id)
	_pieza_al_coger(id)
	cambiado.emit()
	return cabe


func quitar(id: String, n: int = 1) -> bool:
	if id in GEMAS:
		return false
	if cuenta(id) < n:
		return false
	var resto: int = cuenta(id) - n
	if resto <= 0:
		items.erase(id)
	else:
		items[id] = resto
	cambiado.emit()
	return true


## --- EL COFRE MÁGICO (14/11, playtest de Pablo): un almacén compartido por todos los cofres mágicos del mundo, mucho más grande que la mochila. ---
## Guarda pilas como la mochila (huecos de `Objetos.pila`). Viaja con la partida (`a_dic` → «almacen»). Lo dibuja AlmacenUI.
const ALMACEN_HUECOS: int = 50
var almacen: Dictionary = {}       ## id -> cantidad


func en_almacen(id: String) -> int:
	return int(almacen.get(id, 0))


func almacen_huecos_usados() -> int:
	var n: int = 0
	for id in almacen:
		n += int(ceil(float(almacen[id]) / float(Objetos.pila(String(id)))))
	return n


func sitio_en_almacen(id: String) -> int:
	var pila: int = Objetos.pila(id)
	var resto_pila: int = (pila - en_almacen(id) % pila) % pila
	return (ALMACEN_HUECOS - almacen_huecos_usados()) * pila + resto_pila


## Pasa `n` de la mochila al cofre mágico; devuelve cuántas pasaron.
func guardar_en_almacen(id: String, n: int) -> int:
	if id in GEMAS:
		return 0
	var k: int = mini(mini(n, cuenta(id)), sitio_en_almacen(id))
	if k <= 0:
		return 0
	quitar(id, k)
	almacen[id] = en_almacen(id) + k
	cambiado.emit()
	return k


## Pasa `n` del cofre mágico a la mochila; devuelve cuántas pasaron (sin el aviso de «objeto conseguido»: ya era suyo).
func sacar_de_almacen(id: String, n: int) -> int:
	var k: int = mini(mini(n, en_almacen(id)), sitio_para(id))
	if k <= 0:
		return 0
	items[id] = cuenta(id) + k
	var resto: int = en_almacen(id) - k
	if resto <= 0:
		almacen.erase(id)
	else:
		almacen[id] = resto
	_bolsillo_al_coger(id)
	cambiado.emit()
	return k


func dar_oro(n: int) -> void:
	oro += n
	cambiado.emit()


func gastar_oro(n: int) -> bool:
	if oro < n:
		return false
	oro -= n
	cambiado.emit()
	return true


func nivel(mejora: String) -> int:
	return int(mejoras.get(mejora, 0))


## Compatibilidad: sube la bolsa `n` huecos. Pasa por `Mejoras.subir("capacidad", self)` (cada nivel da `por_nivel` = 4 huecos; se suben los niveles que hagan falta para
## cubrir `n`). Si la mejora ya está en su tope, no hace nada.
func subir_capacidad(n: int) -> void:
	var por: int = maxi(1, int(BD.mejora("capacidad").get("por_nivel", 4)))
	for _i in range(maxi(1, int(ceil(float(n) / float(por))))):
		Mejoras.subir("capacidad", self)


## --- Guardado (F2 de PLAN_BASE_DATOS, 29/10) ---
## `Partida` pide `a_dic()` y reparte cada trozo en su sección del archivo: `bolsa` (oro, capacidad, items), `mejoras`, y, dentro de `jugadora`,
## `consumible_equipado`, `bosque_retorno_cueva` y `opciones`. Lo derivado de las mejoras (`vida_max`, `cura_pocion`, `defensa`, `vel_extra`) NO se guarda: `Mejoras.aplicar_todas()` lo recalcula
## desde `mejoras` al cargar (F3). Los frascos de tinta viajan en la sección `tinta` (`Tinta.a_dic`), que a su vez los deja en `frascos_tinta`.
func a_dic() -> Dictionary:
	return {
		"bolsa": {"oro": oro, "capacidad": capacidad, "items": items.duplicate(),
			"favoritos": favoritos.duplicate(), "usos_morral": usos_morral.duplicate(), "receta_fijada": receta_fijada,
			"bolsillo": bolsillo.duplicate(), "bolsillo_vistos": bolsillo_vistos.duplicate(), "claves_vistas": claves_vistas.duplicate()},
		"mejoras": mejoras.duplicate(),
		"consumible_equipado": consumible_equipado,
		"rueda": {"huecos": rueda.duplicate(), "elegido": rueda_elegido, "vistos": rueda_vistos.duplicate()},
		"tiendas": tiendas_compras.duplicate(),
		"almacen": almacen.duplicate(),
		"bosque_retorno_cueva": bosque_retorno_cueva,
		"opciones": {"asistencia": asistencia, "trazo_recto": trazo_recto, "lanzamiento_inteligente": lanzamiento_inteligente},
	}


## Sustituye lo guardado. Una clave que falte vuelve a su valor de partida nueva. JSON da los números como float: aquí vuelven a entero.
func desde_dic(d: Dictionary) -> void:
	var b: Dictionary = d.get("bolsa", {}) if d.get("bolsa", {}) is Dictionary else {}
	oro = maxi(0, int(b.get("oro", 0)))
	capacidad = clampi(int(b.get("capacidad", CAPACIDAD_INICIAL)), 1, CAPACIDAD_MAX)
	capacidad_base = capacidad          # se corrige abajo, cuando ya se conocen las mejoras
	items = {}
	var it: Dictionary = b.get("items", {}) if b.get("items", {}) is Dictionary else {}
	for id in it:
		var n: int = int(it[id])
		if n > 0:
			items[String(id)] = n
	mejoras = {}
	var mj: Dictionary = d.get("mejoras", {}) if d.get("mejoras", {}) is Dictionary else {}
	for id in mj:
		mejoras[String(id)] = int(mj[id])
	consumible_equipado = String(d.get("consumible_equipado", ""))
	favoritos = b.favoritos.duplicate() if b.get("favoritos") is Array else []
	usos_morral = {}
	if b.get("usos_morral") is Dictionary:
		for id in b.usos_morral:
			var n: Variant = b.usos_morral[id]
			if n is float or n is int:
				usos_morral[id] = maxi(0,int(n))
	receta_fijada = String(b.get("receta_fijada", ""))
	_bolsillo_desde(b)
	var r: Dictionary = d.get("rueda", {}) if d.get("rueda", {}) is Dictionary else {}
	rueda = []
	var huecos: Array = r.get("huecos", []) if r.get("huecos", []) is Array else []
	for k in range(HUECOS_RUEDA):
		rueda.append(String(huecos[k]) if k < huecos.size() else "")
	rueda_elegido = clampi(int(r.get("elegido", 0)), 0, HUECOS_RUEDA - 1)
	tiendas_compras = {}
	var tc: Dictionary = d.get("tiendas", {}) if d.get("tiendas", {}) is Dictionary else {}
	for k in tc:
		tiendas_compras[String(k)] = int(tc[k])
	rueda_vistos = []
	for v in (r.get("vistos", []) if r.get("vistos", []) is Array else []):
		rueda_vistos.append(String(v))
	bosque_retorno_cueva = String(d.get("bosque_retorno_cueva", ""))
	almacen = {}
	var al: Dictionary = d.get("almacen", {}) if d.get("almacen", {}) is Dictionary else {}
	for k in al:
		if int(al[k]) > 0:
			almacen[String(k)] = int(al[k])
	var o: Dictionary = d.get("opciones", {}) if d.get("opciones", {}) is Dictionary else {}
	asistencia = clampf(float(o.get("asistencia", 0.5)), 0.0, 1.0)
	trazo_recto = bool(o.get("trazo_recto", true))
	lanzamiento_inteligente = bool(o.get("lanzamiento_inteligente", false))
	# 14/11: una partida de cuando la bolsa empezaba con 8 huecos sube a los 12 de ahora.
	capacidad_base = clampi(maxi(capacidad - int(Mejoras.valor("capacidad", self)), CAPACIDAD_INICIAL), 1, CAPACIDAD_MAX)
	Mejoras.aplicar_todas(self, false)           # vida máxima, cura, defensa, velocidad, bolsa, frascos y libro salen de las mejoras
	# 24/11: los trozos de corazón (4 por mejora) pasan a fragmentos de savia (3 por mejora). Si con el cambio ya hay 3, la mejora sube al cargar.
	for dic in [items, almacen]:
		if dic.has("trozo_corazon"):
			dic["fragmento_savia"] = int(dic.get("fragmento_savia", 0)) + int(dic["trozo_corazon"])
			dic.erase("trozo_corazon")
	_pieza_al_coger("fragmento_savia")
	cambiado.emit()


## --- Rueda de lanzables (10/11) ---

## Pone `id` en el hueco `hueco` (0..HUECOS_RUEDA-1). Un objeto solo está en un hueco: si ya estaba en otro, sale de él; si el hueco estaba ocupado, los dos
## cambian de sitio. false si `id` no es un lanzable o el hueco no existe.
## --- El bolsillo de pociones (2/12, tanda 2 «la bolsa») ---

## Lee el bolsillo de la sección `bolsa`. Una partida de antes no lo trae: se llena con los consumibles que ya llevas (el equipado primero), como si los
## hubieras cogido ahora. También apunta en el cordel lo que ya llevabas.
func _bolsillo_desde(b: Dictionary) -> void:
	bolsillo = []
	var h: Array = b.get("bolsillo", []) if b.get("bolsillo", []) is Array else []
	for k in range(HEBILLAS):
		var id: String = String(h[k]) if k < h.size() else ""
		bolsillo.append(id if Objetos.es_consumible(id) else "")
	bolsillo_vistos = []
	for v in (b.get("bolsillo_vistos", []) if b.get("bolsillo_vistos", []) is Array else []):
		bolsillo_vistos.append(String(v))
	claves_vistas = []
	for v in (b.get("claves_vistas", []) if b.get("claves_vistas", []) is Array else []):
		claves_vistas.append(String(v))
	for id in items.keys():
		if Objetos.va_al_cordel(String(id)) and not claves_vistas.has(String(id)):
			claves_vistas.append(String(id))
	if not b.has("bolsillo"):
		if Objetos.es_consumible(consumible_equipado) and cuenta(consumible_equipado) > 0:
			_bolsillo_al_coger(consumible_equipado)
		for id in Objetos.CONSUMIBLES:
			if cuenta(String(id)) > 0:
				_bolsillo_al_coger(String(id))


## El primero de cada consumible entra solo en una hebilla libre; un objeto del cordel queda apuntado como «visto».
func _bolsillo_al_coger(id: String) -> void:
	if Objetos.va_al_cordel(id) and not claves_vistas.has(id):
		claves_vistas.append(id)
	if not Objetos.es_consumible(id) or bolsillo_vistos.has(id):
		return
	bolsillo_vistos.append(id)
	if bolsillo.has(id):
		return
	var libre: int = bolsillo.find("")
	if libre >= 0:
		bolsillo[libre] = id


## Pone `id` en la hebilla `hebilla` (-1 = la primera libre). Si ya estaba en otra, se cambian de sitio. false si no es un consumible o no hay hebilla libre.
func poner_en_bolsillo(id: String, hebilla: int = -1) -> bool:
	if not Objetos.es_consumible(id):
		return false
	var antes: int = bolsillo.find(id)
	if hebilla < 0:
		if antes >= 0:
			return true
		hebilla = bolsillo.find("")
	if hebilla < 0 or hebilla >= HEBILLAS:
		return false
	var habia: String = String(bolsillo[hebilla])
	bolsillo[hebilla] = id
	if antes >= 0 and antes != hebilla:
		bolsillo[antes] = habia
	if not bolsillo_vistos.has(id):
		bolsillo_vistos.append(id)
	cambiado.emit()
	return true


## Saca `id` del bolsillo (su hebilla queda libre; las unidades siguen en la mochila). false si no estaba.
func quitar_de_bolsillo(id: String) -> bool:
	var k: int = bolsillo.find(id)
	if k < 0:
		return false
	bolsillo[k] = ""
	cambiado.emit()
	return true


func en_bolsillo(id: String) -> bool:
	return id != "" and bolsillo.has(id)


func poner_en_rueda(id: String, hueco: int) -> bool:
	if not Objetos.es_lanzable(id) or hueco < 0 or hueco >= HUECOS_RUEDA:
		return false
	var antes: int = rueda.find(id)
	var habia: String = String(rueda[hueco])
	rueda[hueco] = id
	if antes >= 0 and antes != hueco:
		rueda[antes] = habia
	if not rueda_vistos.has(id):
		rueda_vistos.append(id)
	cambiado.emit()
	return true


## Quita `id` de la rueda (su hueco queda vacío). false si no estaba.
func quitar_de_rueda(id: String) -> bool:
	var k: int = rueda.find(id)
	if k < 0:
		return false
	rueda[k] = ""
	cambiado.emit()
	return true


## El lanzable del hueco elegido ("" si está vacío).
func lanzable_elegido() -> String:
	return String(rueda[clampi(rueda_elegido, 0, HUECOS_RUEDA - 1)])


func elegir_hueco(hueco: int) -> void:
	rueda_elegido = clampi(hueco, 0, HUECOS_RUEDA - 1)
	cambiado.emit()


## La primera vez que se coge un lanzable entra solo en el primer hueco libre (y, si el elegido estaba vacío, pasa a ser el elegido).
func _rueda_al_coger(id: String) -> void:
	if not Objetos.es_lanzable(id) or rueda_vistos.has(id):
		return
	rueda_vistos.append(id)
	if rueda.has(id):
		return
	var libre: int = rueda.find("")
	if libre < 0:
		return
	rueda[libre] = id
	if lanzable_elegido() == "":
		rueda_elegido = libre


## --- Piezas de mejora (11/11, docs/REVISION_OBJETOS_SINTESIS.md §6, tabla de Pablo) ---
## Al coger una pieza (`uso = pieza`), si ya hay las que pide su efecto (`piezas`: 3 fragmentos de savia; 1 frasco, engarce u hoja) se gastan y sube su mejora
## (`Mejoras.subir`). Con la mejora en su tope las piezas se quedan en la mochila (no se pierden, pero ya no suben nada). No pasa por el alquimista.
func _pieza_al_coger(id: String) -> void:
	if not Objetos.es_pieza(id):
		return
	var ef: Dictionary = Objetos.efecto(id)
	var mejora: String = String(ef.get("mejora", ""))
	var piezas: int = maxi(1, int(ef.get("piezas", 1)))
	while mejora != "" and cuenta(id) >= piezas and not Mejoras.al_tope(mejora, self):
		quitar(id, piezas)
		if not Mejoras.subir(mejora, self):
			agregar(id, piezas)
			return
		PlayLog.event("pieza_mejora", {"objeto": id, "mejora": mejora, "nivel": nivel(mejora)})
		pieza_completada.emit(id, mejora)
