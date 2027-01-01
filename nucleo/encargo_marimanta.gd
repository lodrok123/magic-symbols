class_name EncargoMarimanta
extends RefCounted
## El primer encargo de la Maestre Marimanta (Monte-Sumicio.pptx, «Hacia el bosque» y Nivel I): trabajo de campo en el
## sendero norte de la Fraga (Bosque 02). Lo da Marimanta tras entregar el uniforme; se hace junto a la salida norte de
## Bosque 02 y se cierra hablando otra vez con ella, que le da el tintero (22/12/2026: el cofre legendario ya no es de este encargo, ver abajo).
## 22/12/2026 (Pablo: el agua se gana en Monte Sumicio, tras el Canouro): el cofre legendario de Marimanta da el SELLO DE AGUA (`dar_sello_agua`) y aparece al recoger el uniforme; es obligatorio
## para el camino de Gondemunde. Este encargo pasa a ser OPCIONAL y su premio es el tintero (`dar_tintero`: lo da ella misma al entregarlo; ya no hay cofre para él).
## Todo vive en flags (sobreviven al cambio de nivel y al guardado); la misión del diario se DERIVA de ellas.

const MISION := "sumicio_encargo_campo"
const RECIBIDO := "montesumicio.encargo.recibido"
## 13/11 (Pablo): el hito del sendero se sustituye por cartografiar el 60 % de Bosque 02 (Cartografia).
## 11/12 (MS-362, Pablo: B): la meta baja al 45 % y la planta y el nido van a dos claros del bosque, no junto a la salida norte.
const MAPA := "montesumicio.encargo.mapa"
const PLANTA := "montesumicio.encargo.planta"
const CRIATURA := "montesumicio.encargo.criatura"
const ENTREGADO := "montesumicio.encargo.entregado"
## 22/12/2026: desde hoy esta flag es «el cofre legendario con el sello de agua está abierto» (antes marcaba el cofre del tintero, que conservaba este nombre desde el 20/12).
const COFRE_AGUA := "montesumicio.torre.cofre_agua"
## 22/12/2026: el tintero del trabajo de campo ya está entregado (una sola vez).
const TINTERO := "montesumicio.encargo.tintero"
## Como `global.glifo.<id>` de los cofres: un sello ganado se vuelve a desbloquear al montar cualquier nivel (Puzle3D).
const SELLO_GANADO := "global.sello."
## 31/12/2026: la cuarta página del libro, premio del encargo (con el tintero). Vale en todos los niveles de la ruta desde que se gana.
const CUARTA_PAGINA := "global.pagina.encargo"
const PAGINAS_CON_ENCARGO := 4
## La primera vez que se abre el libro tras ganarla, su pestaña late (`libro_rojo`).
const PAGINA_NUEVA := "global.pagina.encargo.nueva"

const PASOS: Array = [MAPA, PLANTA, CRIATURA]
const TEXTOS_OBJETIVO: Array = [
	"Cartografía el 45 % de Bosque 02 (0 %)",
	"Identifica una planta para el herbario",
	"Registra una criatura en el bestiario",
	"Vuelve a la Torre Verde y habla con Marimanta",
]
## Lo que se lee al anotar cada cosa junto a la salida norte.
const AL_ANOTAR: Array = [
	"El mapa de Bosque 02 ya está cartografiado al 45 %.",
	"Helecho común de la fraga húmeda. Mid lo dibuja y guarda una hoja en el herbario.",
	"Un nido de mirlo entre las raíces. Mid lo registra en el bestiario: canto al alba, huevos azulados.",
]
const SIN_ENCARGO: Array = [
	"Un hito de piedra: «Monte Sumicio, cuesta arriba».",
	"Helechos de la fraga húmeda.",
	"Un nido entre las raíces.",
]


static func recibido() -> bool:
	return Flags.i().tiene(RECIBIDO)


static func pasos_hechos() -> int:
	var n := 0
	for f in PASOS:
		if Flags.i().tiene(String(f)):
			n += 1
	return n


static func listo_para_entregar() -> bool:
	return recibido() and pasos_hechos() == PASOS.size() and not Flags.i().tiene(ENTREGADO)


## Define la misión (si ya se recibió) y la pone al día con las flags. Idempotente: se puede llamar cada sondeo.
static func sincronizar() -> void:
	var mi := Misiones.i()
	if not recibido():
		return
	if not mi.existe(MISION):
		mi.definir({"id": MISION, "titulo": "Trabajo de campo", "tipo": "secundaria",      # 22/12/2026: opcional; su premio es el tintero
			"texto": "(Opcional. Premio: el tintero de un escriba y una página más en el libro.) Para el Nivel I, Mid debe completar el bestiario y el herbario del grimorio y cartografiar la Fraga de Cailiag. Marimanta le pide empezar por el sendero norte, junto a la subida a Monte Sumicio.",
			"origen": "Maestre Marimanta", "objetivos": TEXTOS_OBJETIVO})
		mi.activar(MISION)
	var pc := Cartografia.porcentaje_de(Cartografia.NIVEL_ENCARGO)
	if pc >= Cartografia.META:
		Flags.i().poner(MAPA)
	mi.objetivo_texto(MISION, 0, "Cartografía el %d %% de Bosque 02 (%d %%)" % [Cartografia.META, mini(pc, 100)])
	for i in range(PASOS.size()):
		if Flags.i().tiene(String(PASOS[i])):
			mi.objetivo_hecho(MISION, i)
	if Flags.i().tiene(ENTREGADO):
		mi.completar(MISION)


## Anota el paso `i` (0 hito, 1 planta, 2 criatura). Devuelve el texto que hay que enseñar.
static func anotar(i: int) -> String:
	if not recibido():
		return String(SIN_ENCARGO[i])
	var f := String(PASOS[i])
	if Flags.i().tiene(f):
		return "Ya está anotado en el grimorio."
	Flags.i().poner(f)
	sincronizar()
	var texto := String(AL_ANOTAR[i])
	if pasos_hechos() == PASOS.size():
		texto += " Encargo listo: vuelve a la Torre Verde."
	return texto


## El sello de agua del cofre legendario: se desbloquea ya y queda apuntado para los demás niveles.
static func dar_sello_agua() -> void:
	Flags.i().poner(SELLO_GANADO + "agua")
	Repertoire.unlock_element("agua")


## ¿Tiene ya el sello de agua? (la flag que abre el camino de Gondemunde; la misma que rearma `rearmar_sellos`).
static func tiene_agua() -> bool:
	return Flags.i().tiene(SELLO_GANADO + "agua")


## El tintero del trabajo de campo (+tinta máxima). Una sola vez: devuelve false si ya se dio. `subio` (por referencia, en el diccionario) dice si la mejora subió o ya estaba al máximo.
static func dar_tintero() -> Dictionary:
	if Flags.i().tiene(TINTERO):
		return {"dado": false, "subio": false}
	Flags.i().poner(TINTERO)
	return {"dado": true, "subio": Mejoras.subir(Tinta.MEJORA_TINTERO)}


## ¿Tiene la cuarta página? Quien entregó el encargo antes del 31/12 (sin la flag propia) también.
static func tiene_pagina() -> bool:
	return Flags.i().tiene(CUARTA_PAGINA) or Flags.i().tiene(ENTREGADO)


## La cuarta página, en el acto y sin cambiar de nivel. Una sola vez: devuelve false si ya se dio.
static func dar_pagina() -> bool:
	if Flags.i().tiene(CUARTA_PAGINA):
		return false
	Flags.i().poner(CUARTA_PAGINA)
	Flags.i().poner(PAGINA_NUEVA)
	Repertoire.max_pages = maxi(Repertoire.max_pages, PAGINAS_CON_ENCARGO)
	if Repertoire.tope_paginas > 0:
		Repertoire.tope_paginas = Repertoire.max_pages        # en la ruta las páginas las decide la ruta (y este premio)
	return true


## Las páginas que ella se ha ganado por encima de las del nivel, en la ruta: la del encargo y una cuarta que ya tenga escrita (al volver a un nivel anterior no desaparece).
## Se llama al montar el nivel (`Lanzador3D.aplicar_progresion`) y otra vez al cargar partida, que llega DESPUÉS (`Partida.cargar`). Fuera de la ruta (`tope_paginas` 0) no toca nada.
static func sumar_paginas_ganadas() -> void:
	if Repertoire.tope_paginas <= 0:
		return
	var n: int = Repertoire.max_pages
	if Repertoire.paginas.size() > n:
		n = mini(Repertoire.paginas.size(), PAGINAS_CON_ENCARGO)
	if tiene_pagina():
		n = maxi(n, PAGINAS_CON_ENCARGO)
	Repertoire.max_pages = n
	Repertoire.tope_paginas = n


static func rearmar_sellos() -> void:
	for nombre in Flags.i().nombres(SELLO_GANADO):
		Repertoire.unlock_element(String(nombre).trim_prefix(SELLO_GANADO))
