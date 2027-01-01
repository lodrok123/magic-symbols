class_name HiloDemo
extends RefCounted
## 22/12/2026 · EL HILO DE LA DEMO (sale del crítico de historia). Ruta de la primera ronda:
## BosqueProto02 → PuestoLeonardo → CuevaCanouro → PuestoLeonardo → BosqueProto02 → guardias → portón → MonteSumicio → audiencia →
## camino de Gondemunde = FIN de la build (`FIN_DE_LA_BUILD`). Detrás, montado y fuera de esta ronda: Gondemunde (Ruinas_01 y sus casas, prisión y torre) → última reja del patio.
## 31/12/2026 (Pablo: «En el primer estado de playtest quiero acabarla con la vuelta a monte sumicio»): Gondemunde espera a que termine el recorrido de la historia. El pantano y Ruinas 02, aparcados.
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

## --- Gondemunde (22/12/2026) ---
const N_RUINAS01: String = "Ruinas_01"                 ## Gondemunde: calle, barrio, patio y umbral
const N_GOND_CASAS: String = "GondCasas"
const N_GOND_PRISION: String = "GondPrision"
const N_GOND_TORRE: String = "GondTorre"
const N_PANTANO: String = "TransitoPantano"            ## aparcado: solo se alcanza con FIN_DE_LA_BUILD = «TransitoPantano»
const SALIDA_SUMICIO: String = "a_sumicio"             ## Ruinas_01 (extremo sur) → MonteSumicio:desde_gondemunde. Antes `a_canouro`, que mandaba a la sala vieja del Canouro
const SALIDA_TRANSITO: String = "a_transito"           ## Ruinas_01 (última reja del patio) → TransitoPantano:desde_ruinas01; con FIN «Ruinas_01» es el final
const ENTRADA_DESDE_GONDEMUNDE: String = "desde_gondemunde"   ## MonteSumicio: la pone la maqueta de Sumicio (otro bloque)
const ENTRADA_DESDE_SUMICIO: String = "desde_sumicio"         ## Ruinas_01: por donde se llega desde Sumicio
const ENTRADA_PATIO: String = "desde_prision"                 ## Ruinas_01 (10,4), en el patio: la entrada más cercana a la última reja

## --- DÓNDE ACABA LA BUILD (Pablo, 22/12: «el objetivo sigue siendo que acabemos en el pantano si conseguimos implementar gondemunde y ruinas 02»; 11:45: «hasta gondemunde») ---
## Es lo único que cambia entre builds. Tres valores:
##   «Ruinas_01»       (la ronda siguiente) cruzar la última reja del patio, con la tierra ganada, enseña el final (`FinDemo`) y NO viaja al pantano.
##   «MonteSumicio»    (ESTA RONDA, desde el 31/12) el final sale al tomar el camino de Gondemunde en Sumicio y no se entra en Gondemunde.
##   «TransitoPantano» (aparcado) como hasta ahora: la última reja lleva al pantano y el final sale en el borde de la ciénaga.
## Con «Ruinas_01» y «TransitoPantano» el camino de Gondemunde se abre de verdad al tener el agua y Monte Sumicio no enseña ningún final.
const FIN_RUINAS01: String = "Ruinas_01"
const FIN_SUMICIO: String = "MonteSumicio"
const FIN_PANTANO: String = "TransitoPantano"
const FIN_DE_LA_BUILD: String = "MonteSumicio"
## Por final: la flag que deja (nivel.sala.hecho: sobrevive al guardado), el texto del rótulo y, si hay, dónde se deja a la jugadora al guardar para «Continuar» (nivel y casilla).
## Las flags nuevas no existen en partidas anteriores (como pasó con `demo.transito.fin`): una partida vieja no trae el final puesto.
const FIN_FRAGA := "Fraga"
const FINALES: Dictionary = {
	"Fraga": {"flag": "demo.fraga.fin", "texto": "A las puertas de Monte Sumicio.\nGracias por recorrer la Fraga. Puedes volver a explorarla.",
		"nivel": "BosqueProto02", "casilla": Vector2i(82, 5), "entrada": "desde_proto02"},
	"Ruinas_01": {"flag": "demo.ruinas01.fin", "texto": "Has cruzado la última reja de Gondemunde. Gracias por jugar.\nPuedes continuar la partida y seguir explorando.",
		"nivel": "Ruinas_01", "casilla": Vector2i(8, 3), "entrada": "desde_prision"},
	"MonteSumicio": {"flag": "demo.sumicio.fin", "texto": "El camino de Gondemunde se abre ante ti. Gracias por jugar.",
		"nivel": "MonteSumicio", "casilla": Vector2i(-1, -1), "entrada": ""},
	"TransitoPantano": {"flag": "demo.transito.fin", "texto": "Ante ti se abre la ciénaga. Gracias por jugar.",
		"nivel": "TransitoPantano", "casilla": Vector2i(-1, -1), "entrada": ""},
}


## ¿Acaba esta build en ese final? (las salidas y las pruebas lo preguntan con la constante, nunca con un nombre fijo).
static func acaba_en(fin: String) -> bool:
	if fin_de_prueba != "":
		return fin_de_prueba == fin
	var corta := OS.has_feature("fraga") or OS.get_cmdline_user_args().has("--fraga")
	return (FIN_FRAGA if corta else FIN_DE_LA_BUILD) == fin


## 22/12/2026: SOLO PARA LAS PRUEBAS. Con algo, `acaba_en` contesta por este final y no por el de la build: así se prueban los tres sin editar la constante. En el juego nadie lo toca.
static var fin_de_prueba: String = ""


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
const F_GUARDIA_SUMICIO: String = "montesumicio.guardia.paso"   ## hablar con Tipi y Collo en Sumicio · la cancela

## Ya existentes en Monte Sumicio (`monte_sumicio_visita.gd`, `EncargoMarimanta`): el hilo solo las LEE.
const F_ADMITIDA: String = "montesumicio.torre.admitida"        ## la audiencia: Marimanta acepta a Mid
const F_ENCARGO: String = "montesumicio.encargo.recibido"

## --- Misiones ---
const M_REFUGIO: String = "fraga_refugio"           ## la define `fraga_cailiag.gd`; el hilo le añade el segundo objetivo
const M_GRIMORIO: String = "leonardo_grimorio"
const M_CAMINO: String = "camino_gondemunde"

const TXT_REFUGIO: String = "Busca refugio en la casa del guardabosques, junto a la torre."   ## 22/12/2026: en PuestoLeonardo la casa está al norte y se entra en ella (el de `fraga_cailiag.gd` es del Bosque 03 viejo)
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
## El camino se da por tomado al llegar a estos niveles (22/12: Gondemunde ya es de esta build).
const NIVELES_CAMINO_HECHO: PackedStringArray = ["Ruinas_01", "TransitoPantano"]

## 22/12/2026 · «Las ruinas de Gondemunde»: un OBJETIVO ESCRITO EN CADA MOMENTO dentro de la ciudad (antes no había ninguno). Una sola misión con un solo objetivo cuyo texto se DERIVA
## de las flags que ya existen (nada nuevo que guardar) y dice qué buscar ahora, no cómo resolverlo. Sin textos de historia: los eventos esperan al segundo storyboard de Pablo.
const M_GONDEMUNDE: String = "gondemunde_torre"
const GONDEMUNDE_TITULO: String = "Ruinas de Gondemunde"
const GONDEMUNDE_NIVELES: PackedStringArray = ["Ruinas_01", "GondCasas", "GondPrision", "GondTorre"]
## Flags que ya ponen otros: las tres obras de la ciudad (`gondemunde_obras.gd`), el aljibe de la prisión, el sello de tierra (el cofre de la cima) y la última reja.
const FLAG_OBRA_MOLINO: String = "ruinas01.obras.molino"
const FLAG_OBRA_POZO: String = "ruinas01.obras.pozo"
const FLAG_OBRA_ANTORCHAS: String = "ruinas01.obras.antorchas"
const FLAG_ALJIBE_LLENO: String = "gondprision.aljibe.lleno"
const FLAG_SELLO_TIERRA: String = "global.sello.tierra"
const FLAG_UMBRAL_ABIERTO: String = "ruinas01.umbral.abierto"
## El texto de cada momento, de más al principio a más al final. `%d` = obras hechas; `%s` = «Faltan el molino, el pozo…» (22/12: sin nombrarlos, quien llega ve una puerta con tres cerrojos
## y nada le dice que se abren en otra parte de la ciudad).
const TXT_G_CERROJOS: String = "Abre los tres cerrojos de la puerta de la torre (%d/3). %s."
const TXT_G_SITIOS: PackedStringArray = ["el molino", "el pozo", "las antorchas de la cárcel"]
const TXT_G_CASA: String = "Abre el cofre de la casa o vuelve a la calle."
const TXT_G_PRISION: String = "Llena el aljibe de la prisión."
const TXT_G_SAL_PRISION: String = "El aljibe está lleno. Sal de la prisión."
const TXT_G_CIMA: String = "Sube a la cima de la torre."
const TXT_G_BAJA: String = "Baja de la torre y vuelve al patio."
const TXT_G_REJA: String = "Abre la última reja del patio."
const TXT_G_CRUZA: String = "Cruza la última reja del patio."
## La flecha del borde, solo en Ruinas_01: el pie de la torre (entrada `desde_torre`) y, con la tierra, la última reja del patio.
const CASILLA_TORRE: Vector2i = Vector2i(5, 18)
const CASILLA_PATIO: Vector2i = Vector2i(9, 2)          ## entre el pozo y la última reja: dentro del patio la flecha se quita (la reja ya se ve) y no pisa el panel de la misión

## Niveles donde el nodo `HiloDemoNivel` sincroniza (los del hilo).
const NIVELES: PackedStringArray = ["BosqueProto02", "PuestoLeonardo", "CuevaCanouro", "MonteSumicio", "Ruinas_01", "GondCasas", "GondPrision", "GondTorre"]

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
	_gondemunde(mi, nivel)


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


## «La ciudad caída»: el camino a Gondemunde. Se da por hecha al pisar Gondemunde, donde la sigue «Ruinas de Gondemunde».
static func _camino(mi: Misiones, nivel: String) -> void:
	if not _tiene(F_ENCARGO):
		return
	if not mi.existe(M_CAMINO):
		if NIVELES_CAMINO_HECHO.has(nivel):
			return                             # ya se está allí: crearla para cerrarla al instante solo daba un aviso de «misión cumplida» de algo que nadie había pedido
		mi.definir({"id": M_CAMINO, "titulo": CAMINO_TITULO, "tipo": "principal", "texto": CAMINO_TEXTO,
			"origen": "Maestre Marimanta", "objetivos": [CAMINO_OBJ]})
		mi.activar(M_CAMINO)
		mi.seguir(M_CAMINO)
	if NIVELES_CAMINO_HECHO.has(nivel):
		mi.objetivo_hecho(M_CAMINO, 0)


## «Ruinas de Gondemunde»: nace al pisar la ciudad (o sus casas, prisión y torre), se sigue una sola vez, y su único objetivo cambia de texto con las flags. Se cierra con el final
## de la build (la flag de `FINALES`), o al llegar al pantano si la build acaba allí. Una vez completa no se reabre: «Continuar» tras el final no la devuelve.
static func _gondemunde(mi: Misiones, nivel: String) -> void:
	if not GONDEMUNDE_NIVELES.has(nivel):
		return
	if not mi.existe(M_GONDEMUNDE):
		mi.definir({"id": M_GONDEMUNDE, "titulo": GONDEMUNDE_TITULO, "tipo": "principal", "texto": "", "objetivos": [texto_gondemunde(nivel)]})
		mi.activar(M_GONDEMUNDE)
		mi.seguir(M_GONDEMUNDE)                # una sola vez, al crearla: luego manda lo que elija quien juega
	if mi.estado(M_GONDEMUNDE) != "activa":
		return
	if _tiene(String((FINALES[FIN_RUINAS01] as Dictionary)["flag"])):
		mi.objetivo_hecho(M_GONDEMUNDE, 0)
		return
	mi.objetivo_texto(M_GONDEMUNDE, 0, texto_gondemunde(nivel))


## Los sitios de la ciudad que faltan (`TXT_G_SITIOS`; cada uno es un cerrojo de la puerta de la torre). El pozo cuenta desde que se llena el aljibe de la prisión: su flag la pone la
## ciudad al volver a ella, y dentro de la prisión ya está hecho.
static func obras_que_faltan() -> PackedStringArray:
	var faltan: PackedStringArray = []
	if not _tiene(FLAG_OBRA_MOLINO):
		faltan.append(TXT_G_SITIOS[0])
	if not _tiene(FLAG_OBRA_POZO) and not _tiene(FLAG_ALJIBE_LLENO):
		faltan.append(TXT_G_SITIOS[1])
	if not _tiene(FLAG_OBRA_ANTORCHAS):
		faltan.append(TXT_G_SITIOS[2])
	return faltan


static func _lista(cosas: PackedStringArray) -> String:
	if cosas.size() < 2:
		return "Falta " + "".join(cosas)
	return "Faltan " + ", ".join(cosas.slice(0, -1)) + " y " + cosas[-1]


## Qué buscar ahora en Gondemunde, según las flags y el sitio donde se está (`nivel`). De la última reja hacia atrás: la primera que se cumple manda.
static func texto_gondemunde(nivel: String) -> String:
	var faltan: PackedStringArray = obras_que_faltan()
	if _tiene(FLAG_UMBRAL_ABIERTO):
		return TXT_G_CRUZA
	if _tiene(FLAG_SELLO_TIERRA):
		return TXT_G_BAJA if nivel == N_GOND_TORRE else TXT_G_REJA
	if faltan.is_empty():
		return TXT_G_CIMA
	if nivel == N_GOND_CASAS:
		return TXT_G_CASA
	if nivel == N_GOND_PRISION:
		return TXT_G_PRISION if faltan.has(TXT_G_SITIOS[1]) else TXT_G_SAL_PRISION
	return TXT_G_CERROJOS % [TXT_G_SITIOS.size() - faltan.size(), _lista(faltan)]


## La flecha del borde de pantalla según el nivel (`PUNTOS`). En cualquier otro nivel no se fija nada.
## Las casillas se pasan a mundo con `Terreno3D.centro_de(c, Terreno3D.y_pies(c))`: hace falta el terreno montado.
static func puntos(nivel: String) -> void:
	# 22/12/2026: en Gondemunde la flecha va a la puerta de la torre, que es lo que dice el texto, y a la última reja en cuanto hay tierra. En sus casas, prisión y torre se quita:
	# las casillas de la calle no valen en otro mapa.
	if GONDEMUNDE_NIVELES.has(nivel) and Misiones.i().existe(M_GONDEMUNDE):
		var g: Vector2i = CASILLA_PATIO if _tiene(FLAG_SELLO_TIERRA) else CASILLA_TORRE
		Misiones.i().fijar_punto(M_GONDEMUNDE, Terreno3D.centro_de(g, Terreno3D.y_pies(g)) if nivel == N_RUINAS01 else null)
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
