class_name NombreHechizo
extends RefCounted

## H16 · NOMBRE DE CADA HECHIZO (22/11; PLAN_HECHIZOS, junto a B5). Lo escribe la sesión HECHIZOS.
## El nombre AUTOMÁTICO de una página sale de su receta, no de una tabla de recetas: FORMA + ELEMENTO + UN RASGO, corto (dos o tres palabras más el «de»).
##   · forma: del perfil que ya decide la previsión del casteo (`PrevisionCasteo3D.perfil`): flecha → «Flecha», barrera local → «Escudo», barrera con flecha → «Muro que avanza»,
##     haz → «Chorro», suelo → «Trampa» o «Plataforma», órbita → «Orbes», bloque colocado → «Muro», el resto → «Esfera».
##   · elemento: «de fuego», «de agua», «de tierra»… (el `elemento` del Hechizo).
##   · rasgo: el primero que se cumpla de: copias → «doble»/«triple»; vuelve (ᛃ) → «que vuelve»; pulso ᚱ → «que pulsa»; alcance (2 o más ᛇ; en el haz, su longitud) → «largo»; altura o crecer → «grande».
##     Concuerda en género y número con la forma («Flecha larga», «Orbes que vuelven»).
## Si la jugadora pone el suyo (`Grimorio.renombrar_pagina`), manda el suyo; vacío vuelve al automático.

const LARGO_MAX: int = 18                         ## caracteres que admite un nombre propio
const ALCANCE_UNA_FLECHA: float = 4.0            ## lo que vuela una sola Flecha (casillas): un haz más largo es «largo»

## forma -> [texto, género («m»/«f»), plural]
const FORMAS: Dictionary = {
	"proyectil": ["Flecha", "f", false],
	"proteccion": ["Escudo", "m", false],
	"volumen_movil": ["Muro", "m", false],
	"haz": ["Chorro", "m", false],
	"trampa": ["Trampa", "f", false],
	"plataforma": ["Plataforma", "f", false],
	"piedra": ["Piedra", "f", false],             # 7/12/2026 (Pablo): tierra sola = piedra escudo que levita y te sigue
	"orbita": ["Orbes", "m", true],
	"colocado": ["Muro", "m", false],
	"area": ["Esfera", "f", false],
	"toque": ["Toque", "m", false],               # 12/12: fuego o agua solos (toque básico, 7/12): actúan en la casilla de delante, no son una esfera
}

const ELEMENTOS: Dictionary = {"fuego": "fuego", "agua": "agua", "tierra": "tierra", "viento": "viento", "rayo": "rayo", "hielo": "hielo",
	"magma": "magma", "naturaleza": "naturaleza"}


## El nombre automático de un hechizo ("" si no hay hechizo o no tiene elemento: página vacía).
static func automatico(h: Hechizo) -> String:
	if h == null or h.elemento == "":
		return ""
	var clave: String = forma_de(h)
	var f: Array = FORMAS.get(clave, FORMAS["area"])
	var texto: String = "%s de %s" % [String(f[0]), String(ELEMENTOS.get(h.elemento, h.elemento))]
	var rasgo: String = "que avanza" if clave == "volumen_movil" else rasgo_de(h, String(f[1]), bool(f[2]), clave)
	return texto if rasgo == "" else "%s %s" % [texto, rasgo]


## La forma, con el perfil de la previsión del casteo; el suelo se parte en trampa o plataforma, y la protección colocada (un bloque) es «colocado».
static func forma_de(h: Hechizo) -> String:
	var p: String = PrevisionCasteo3D.perfil(h)
	if h.toque or (h.glifos.is_empty() and Hechizo.es_toque_de(h.elemento, 0)):      # 30/12/2026: el toque con glifos de apoyo también es «Toque de …»
		return "toque"
	if h.muro_geo and not h.viaja and (p == "area" or p == "colocado"):
		return "colocado"                        # 12/12: ᛁ leída como muro con fuego daba «Esfera de fuego»; es un muro
	if p == "suelo":
		return "plataforma" if h.es_plataforma_tierra() or h.elemento == "tierra" or h.elemento == "hielo" else "trampa"
	if p == "colocado" and h.solidez <= 0.0:
		return "area"
	var sg: Vector3 = h.semiejes_glifos          # 23/11: lo que dieron los glifos (el escudo base de la barrera no cuenta: sola sigue siendo «Escudo»)
	if p == "proteccion" and maxf(sg.x, maxf(sg.y, sg.z)) > Sigils.RADIO_BASE_V2 + 0.001:
		return "colocado"                        # barrera con ejes (ᛁ, ᛏ): un muro, no el escudo de la barrera sola
	return p


## El rasgo, concordado. "" si no hay ninguno.
## 12/12 (Pablo: «un sistema que nombre automáticamente los hechizos»): antes era UN rasgo y ni rebote ni buscar ni el haz largo salían; en la demo, 71 recetas de fuego daban
## 7 nombres. Ahora son hasta dos: un ADJETIVO (`adjetivo_de`: doble, larga, ancha, en línea, grande) y una ACCIÓN (`accion_de`: que vuelve, que busca, que rebota, que pulsa).
static func rasgo_de(h: Hechizo, genero: String, plural: bool, forma: String = "") -> String:
	return ("%s %s" % [adjetivo_de(h, genero, plural, forma), accion_de(h, plural, forma)]).strip_edges()


## El adjetivo: el primero que se cumpla de copias, alcance, ancho, línea en el suelo y tamaño.
static func adjetivo_de(h: Hechizo, genero: String, plural: bool, forma: String = "") -> String:
	var largo: String = ("largas" if plural else "larga") if genero == "f" else ("largos" if plural else "largo")
	if h.copias > 1 and forma != "orbita":
		return ("doble" if h.copias == 2 else "triple") + ("s" if plural else "")
	if h.viaja and int(h.glifos.get("flecha", 0)) > 1:      # MS-1065: «larga» es llevar más de una Flecha; el Rebote también suma vuelo y no cuenta
		return largo
	if forma == "haz" and h.alcance_haz > ALCANCE_UNA_FLECHA + 0.001:
		return largo
	if (forma == "trampa" or forma == "plataforma") and h.haz:
		return "en línea"
	if forma == "proyectil" and h.semiejes_glifos.x > Sigils.RADIO_BASE_V2 + 0.001:
		return ("anchas" if plural else "ancha") if genero == "f" else ("anchos" if plural else "ancho")
	if h.semiejes_glifos.y > Sigils.RADIO_BASE_V2 + 0.001 or h.crece > 0.0:       # 23/11: la altura de los glifos (no el alto base del escudo)
		return "grandes" if plural else "grande"
	return ""


## La acción: la primera que se cumpla de volver, buscar, rebotar y pulsar.
static func accion_de(h: Hechizo, plural: bool, forma: String = "") -> String:
	var n: String = "n" if plural else ""
	if h.retorna and forma != "orbita":
		return "que vuelve" + n
	if h.busca > 0.0:
		return "que busca" + n
	if h.rebota and not h.toque:          # 31/12: en el toque el Rebote no hace nada
		return "que rebota" + n
	if h.resuena > 0.0:
		return "que pulsa" + n
	return ""


## Un nombre propio limpio: sin espacios a los lados y con `LARGO_MAX` caracteres como mucho. "" = no hay nombre propio (vuelve el automático).
static func limpiar(texto: String) -> String:
	return texto.strip_edges().substr(0, LARGO_MAX).strip_edges()
