class_name HiloDemo
extends RefCounted
## 22/12/2026 · EL HILO DE LA DEMO (contrato de CONTRATO.md, sale del crítico de historia). Ruta de la primera ronda:
## BosqueProto02 → PuestoLeonardo → CuevaCanouro → PuestoLeonardo → BosqueProto02 → guardias → portón → MonteSumicio → audiencia →
## camino de Gondemunde = FIN de la ronda. Gondemunde y el pantano quedan fuera de esta build.
##
## POR QUÉ UN SOLO SITIO. Cada tramo (puesto, cueva, muralla, Sumicio) llamaba distinto a lo mismo y `Flags.poner` solo exige tres
## trozos con puntos: un nombre mal escrito no da error y la muralla no habría recibido nunca el grimorio. Aquí viven los nombres de flags,
## de niveles, de salidas y de entradas, y los textos de las misiones del hilo. Nadie escribe la cadena suelta: usa `HiloDemo.F_…`.
##
## Todo vive en flags (sobreviven al cambio de nivel y al guardado). Las misiones se DERIVAN de ellas en `sincronizar`, que es
## idempotente y solo lee flags (mismo modelo que `EncargoMarimanta.sincronizar`).

## --- Niveles, salidas y entradas (los tramos los crean con estos nombres exactos) ---
const N_BOSQUE2: String = "BosqueProto02"
const N_PUESTO: String = "PuestoLeonardo"
const N_CUEVA: String = "CuevaCanouro"
const N_SUMICIO: String = "MonteSumicio"
const SALIDA_PUESTO: String = "a_puesto"              ## BosqueProto02 → PuestoLeonardo:desde_fraga y CuevaCanouro → PuestoLeonardo:desde_cueva
const SALIDA_HOGAR: String = "a_hogar"                ## PuestoLeonardo → CuevaCanouro:inicio
const SALIDA_BOSQUE: String = "a_bosque"              ## PuestoLeonardo → BosqueProto02:desde_puesto
const ENTRADA_DESDE_FRAGA: String = "desde_fraga"
const ENTRADA_DESDE_CUEVA: String = "desde_cueva"      ## dentro de la casa, junto al hogar
const ENTRADA_DESDE_PUESTO: String = "desde_puesto"
const ENTRADA_CUEVA: String = "inicio"

## --- Llaves (flag · quién la pone · qué abre) ---
const F_PUESTO: String = "fraga.puesto.abierto"        ## el ritual (ya existe) · el paso del Bosque 02 al puesto
const F_VIGAS: String = "fraga.canouro.vigas"          ## la última hoja y el suceso de las vigas · el hogar (a_hogar)
const F_VISTO: String = "fraga.canouro.visto"          ## la presentación del jefe · saltarse la presentación al volver
const F_FASE: String = "fraga.canouro.fase"            ## al empezar cada fase (guarda el número) · reintentar desde ella
const F_VENCIDO: String = "fraga.canouro.vencido"      ## el jefe llega a cero, ANTES de la animación, con autoguardado · amanecer y restos
const F_GRIMORIO: String = "fraga.leonardo.grimorio"   ## al coger el grimorio · mostrarlo en la muralla
const F_BRAZALETE: String = "fraga.leonardo.brazalete" ## al coger el brazalete (da `brazal_resguardo`) · la guardia
const F_NOTA: String = "fraga.leonardo.nota"           ## al dejar la carta · la salida de la cueva
const F_PERMISO: String = "fraga.muralla.permiso"      ## mostrar el grimorio a los guardias · el portón
const F_GUARDIA_SUMICIO: String = "montesumicio.guardia.paso"   ## hablar con el guardia de Sumicio · la cancela

## Ya existentes en Monte Sumicio (`monte_sumicio_visita.gd`, `EncargoMarimanta`): el hilo solo las LEE.
const F_ADMITIDA: String = "montesumicio.torre.admitida"        ## la audiencia: Marimanta acepta a Mid
const F_ENCARGO: String = "montesumicio.encargo.recibido"

## --- Misiones ---
const M_REFUGIO: String = "fraga_refugio"           ## la define `fraga_cailiag.gd`; el hilo le añade el segundo objetivo
const M_GRIMORIO: String = "leonardo_grimorio"
const M_CAMINO: String = "camino_gondemunde"

const TXT_REFUGIO: String = "Busca refugio junto a la torre del guardabosques, al noroeste."   ## el de `fraga_cailiag.gd`
## Segundo objetivo de fraga_refugio (crítico de historia): sin él, al entrar en la casa no queda nada que hacer y es donde más
## fácil es abandonar. Tras las vigas cambia a «Baja por el hogar».
const TXT_AVERIGUA: String = "Averigua qué le pasó al guardabosques."
const TXT_HOGAR: String = "Baja por el hogar."

const GRIMORIO_TITULO: String = "El grimorio de Leonardo"
const GRIMORIO_TEXTO: String = "El último guardabosques sabía lo que había en la cueva. En Monte Sumicio también lo sabían."
const GRIMORIO_OBJ: Array = [
	"Enseña el grimorio a Tipi y Collo, en la muralla de Monte Sumicio.",
	"Entrega el grimorio a la Maestre Marimanta, en la Torre Verde.",
]
const CAMINO_TITULO: String = "La ciudad caída"
const CAMINO_TEXTO: String = "Marimanta quiere que Mid aprenda la Historia donde ocurrió."
const CAMINO_OBJ: String = "Toma el camino de Gondemunde, al este de la cancela de Monte Sumicio."
## El camino se da por tomado al llegar a estos niveles (fuera de esta build; no hace daño dejarlo).
const NIVELES_CAMINO_HECHO: PackedStringArray = ["Ruinas_01", "TransitoPantano"]

## Niveles donde el nodo `HiloDemoNivel` sincroniza aunque aún no estén en `Niveles.RUTA_DEMO` (los dos nuevos no entran hasta el bloque de cierre).
const NIVELES: PackedStringArray = ["BosqueProto02", "PuestoLeonardo", "CuevaCanouro", "MonteSumicio"]

## Flecha del borde de pantalla: nivel → misión → índice de objetivo (-1 = la misión entera) → casilla del mapa.
## Solo lo que está medido en el mapa; los niveles nuevos (puesto, cueva) y la Torre Verde se rellenan cuando existan sus mapas.
## BosqueProto02: los guardias (82,6) y la salida del portón (82,3).
const PUNTOS: Dictionary = {
	"BosqueProto02": {"leonardo_grimorio": {0: Vector2i(82, 6), 1: Vector2i(82, 3)}},
}


static func _tiene(f: String) -> bool:
	return Flags.i().tiene(f)


## ¿Ha bajado ya al hogar (hay algo de la cueva puesto)? Lo usa fraga_refugio para dar por hecho «busca refugio».
static func _paso_por_casa() -> bool:
	return _tiene(F_VIGAS) or _tiene(F_VISTO) or _tiene(F_FASE) or _tiene(F_VENCIDO)


## Pone las misiones al día con las flags. Idempotente: se llama cada sondeo y no depende de lo que se leyó antes.
static func sincronizar(nivel: String) -> void:
	var mi: Misiones = Misiones.i()
	_refugio(mi, nivel)
	_grimorio(mi)
	_camino(mi, nivel)


## fraga_refugio con dos objetivos. Si `fraga_cailiag.gd` la definió con uno solo (o ya se cerró), se redefine conservando lo hecho.
static func _refugio(mi: Misiones, nivel: String) -> void:
	if not mi.existe(M_REFUGIO):
		# Nadie la definió (se entra al puesto sin pasar por el Bosque 03 viejo): solo se crea dentro del puesto y con el ritual hecho.
		if nivel != N_PUESTO or not _tiene(F_PUESTO):
			return
		mi.definir({"id": M_REFUGIO, "titulo": "El puesto abandonado", "tipo": "principal", "texto": "La humedad cala hasta los huesos.",
			"objetivos": [TXT_REFUGIO, TXT_AVERIGUA]})
		mi.activar(M_REFUGIO)
		mi.seguir(M_REFUGIO)
	var m: Dictionary = mi.get_mision(M_REFUGIO)
	var objs: Array = m["objetivos"]
	if objs.size() < 2:
		var estado: String = String(m["estado"])
		# Una misión ya completa solo se reabre si todavía falta el grimorio: con él ya no hay nada que averiguar.
		if estado == "completa" and _tiene(F_GRIMORIO):
			return
		var hecho0: bool = bool(objs[0]["hecho"]) if objs.size() > 0 else false
		var texto0: String = String(objs[0]["texto"]) if objs.size() > 0 else TXT_REFUGIO
		var reabre: bool = estado == "completa"
		mi.definir({"id": M_REFUGIO, "titulo": m["titulo"], "tipo": m["tipo"], "texto": m["texto"], "origen": m["origen"],
			"estado": "activa" if reabre else estado,
			"objetivos": [{"texto": texto0, "hecho": hecho0}, {"texto": TXT_AVERIGUA, "hecho": false}]})
		if reabre:
			mi.seguir(M_REFUGIO)
	if mi.estado(M_REFUGIO) == "completa":
		return
	if _paso_por_casa():
		mi.objetivo_hecho(M_REFUGIO, 0)
	mi.objetivo_texto(M_REFUGIO, 1, TXT_HOGAR if _tiene(F_VIGAS) else TXT_AVERIGUA)
	if _tiene(F_GRIMORIO):
		mi.objetivo_hecho(M_REFUGIO, 0)
		mi.objetivo_hecho(M_REFUGIO, 1)       # el último objetivo la cierra sola (auto_completa)


## «El grimorio de Leonardo»: nace al coger el grimorio y se cierra en la audiencia. Una partida admitida SIN grimorio no la crea.
static func _grimorio(mi: Misiones) -> void:
	if not _tiene(F_GRIMORIO):
		return
	if not mi.existe(M_GRIMORIO):
		mi.definir({"id": M_GRIMORIO, "titulo": GRIMORIO_TITULO, "tipo": "principal", "texto": GRIMORIO_TEXTO,
			"origen": "Leonardo, guardabosques", "objetivos": GRIMORIO_OBJ})
		mi.activar(M_GRIMORIO)
		mi.seguir(M_GRIMORIO)                  # una sola vez, al crearla: luego manda lo que elija quien juega
	if _tiene(F_PERMISO) or _tiene(F_ADMITIDA):
		mi.objetivo_hecho(M_GRIMORIO, 0)
	if _tiene(F_ADMITIDA):
		mi.objetivo_hecho(M_GRIMORIO, 1)


## «La ciudad caída»: el último paso de la ronda. Se da por hecha al pisar Gondemunde (fuera de esta build).
static func _camino(mi: Misiones, nivel: String) -> void:
	if not _tiene(F_ENCARGO):
		return
	if not mi.existe(M_CAMINO):
		mi.definir({"id": M_CAMINO, "titulo": CAMINO_TITULO, "tipo": "principal", "texto": CAMINO_TEXTO,
			"origen": "Maestre Marimanta", "objetivos": [CAMINO_OBJ]})
		mi.activar(M_CAMINO)
		mi.seguir(M_CAMINO)
	if NIVELES_CAMINO_HECHO.has(nivel):
		mi.objetivo_hecho(M_CAMINO, 0)


## La flecha del borde de pantalla según el nivel (`PUNTOS`). En cualquier otro nivel no se fija nada.
## Las casillas se pasan a mundo con `Terreno3D.centro_de(c, Terreno3D.y_pies(c))`: hace falta el terreno montado.
static func puntos(nivel: String) -> void:
	if not PUNTOS.has(nivel):
		return
	var mi: Misiones = Misiones.i()
	var por_mision: Dictionary = PUNTOS[nivel]
	for id in por_mision:
		if not mi.existe(String(id)):
			continue
		var por_obj: Dictionary = por_mision[id]
		for k in por_obj:
			var c: Vector2i = por_obj[k]
			mi.fijar_punto(String(id), Terreno3D.centro_de(c, Terreno3D.y_pies(c)), int(k))
