# LibroRojo, capa 1 de 10: datos: señales, constantes (medidas de la lámina, colores, familias), static vars y variables de estado.
extends Control

signal escrito(destino: String, simbolo: String)      ## se aceptó un trazo y la tinta empezó a escribirlo (pruebas)

signal rechazado(destino: String, aviso: String)      ## el trazo no se reconoció: se queda en la página izquierda

const PAUSA_GESTO: float = 0.75                ## s sin dibujar que cierran el gesto (como el libro de siempre)

const PAUSA_GESTO_DUDA: float = 1.5            ## 22/12/2026: la pausa cuando lo dibujado puede ser el arranque de otra runa conocida (ver `_pausa_tras_soltar`)

## 21/12/2026 · DIBUJAR CON GUSTO, tanda 1 (Pablo: «ejecuta en secuencia las tres tandas»; docs/PROPUESTA_DIBUJO_SATISFACTORIO_2026-12-21.md). Se quitan esperas, no control.
static var CIERRE_AL_SOLTAR: bool = true       ## al levantar la pluma, si lo dibujado ya es una runa conocida y no puede acabar siendo otra, se escribe sin esperar PAUSA_GESTO

static var SALTO_A_GLIFOS: bool = true         ## tras escribir el sello, el destino pasa solo al primer hueco libre (si ya se conoce algún glifo)

## Tanda 2: la tinta. `TintaViva` pinta el trazo (grosor por velocidad, secado), lo endereza y lo lleva a su hueco, y mueve el sonido de la pluma. El vuelo NO bloquea: se puede dibujar encima.
const TintaViva = preload("res://presentacion/ui/tinta_viva.gd")

## Tanda 3: ver qué hace el hechizo mientras se escribe. `Casillas` calcula y pinta el esquema visto desde arriba; `RunaALaMano` es el vuelo del hechizo a la mano al cerrar.
const Casillas = preload("res://presentacion/ui/casillas_hechizo.gd")

const RunaALaMano = preload("res://presentacion/ui/runa_a_la_mano.gd")

static var ESQUEMA: bool = true                ## la cuadrícula de casillas bajo la rueda

static var RUNA_A_LA_MANO: bool = true

const T_NUEVAS: float = 1.8                    ## s que laten las casillas que acaba de poner el último glifo

static var VUELO: bool = true                  ## false = la escritura trazo a trazo de antes (T_ESCRITURA)

static var T_ENDEREZA: float = 0.12            ## s que tarda el trazo en enderezarse donde se dibujó

static var T_VIAJE: float = 0.25               ## s que tarda en llegar a su hueco

static var K_LETRA: float = 0.65               ## cuánto se endereza la letra que se queda: 0 = tal cual salió de la mano, 1 = los tramos rectos del reconocedor

const T_DESTELLO: float = 0.45                 ## s del aro que se abre al llegar

## Una nota por símbolo (razones de la escala pentatónica mayor sobre `sello_ok`): el sello es la primera y cada glifo de la página sube una.
const NOTAS: Array = [0.90, 1.01, 1.125, 1.35, 1.50, 1.80, 2.02]

## El color con que se enciende cada sello sobre el pergamino (el de siempre de cada elemento, oscurecido para que se lea; el fuego, naranja y rojo, nunca amarillo).
const COLOR_SELLO: Dictionary = {"fuego": Color(0.88, 0.30, 0.08), "agua": Color(0.12, 0.44, 0.84), "tierra": Color(0.60, 0.38, 0.16), "viento": Color(0.22, 0.58, 0.34),
	"rayo": Color(0.78, 0.56, 0.06), "hielo": Color(0.18, 0.60, 0.76), "magma": Color(0.78, 0.18, 0.06), "naturaleza": Color(0.24, 0.52, 0.16)}

const T_ESCRITURA: float = 0.55                ## s que tarda la tinta en escribir un símbolo

const T_HUECO_NUEVO: float = 1.4               ## 26/12: s del latido del hueco de glifo recién ganado, la primera vez que se abre el libro

const T_COMBINAR: float = 0.75                 ## s de la transición de un sello a dos sellos combinados (§7: 0,6–0,9)

const T_PRACTICA: float = 1.6                  ## s de la animación de práctica de un símbolo del catálogo (en bucle)

const MIN_DIST_PUNTO: float = 4.0

## 7/12 (gamefeel tanda 2, 3.3): el rechazo del libro suena (`sello_no`, el mismo validado del lanzador) y el trazo destella en rojo y se apaga; la espera de PAUSA_GESTO se ve como un aro que se cierra.
static var SONIDO_RECHAZO: String = "sello_no"        ## "" = rechazo mudo como antes

static var T_FLASH_RECHAZO: float = 0.5               ## s que dura el destello rojo del trazo rechazado

static var COLOR_FLASH_RECHAZO: Color = Color(0.8, 0.12, 0.1, 0.95)   ## rojo del destello (el trazo vuelve después a RECHAZO)

static var ESPERA_VISIBLE: bool = true                ## true = aro que se cierra en la punta del trazo mientras se espera la pausa del gesto

static var RADIO_ESPERA: float = 9.0                  ## px del aro de espera

static var GROSOR_ESPERA: float = 2.0

static var ALFA_ESPERA: float = 0.55

## Rectificador a la escala de la ZONA. Medido el 22/11 (de 45 a 220 px, con temblor de 3 px): tolerancia 1,0 → 268/270 (solo ᛒ suelo falla alguna vez);
## 0,6 → 261–264. El tamaño de forma no cambia nada entre 0,3 y 1,0.
static var ESCALA_RECTIFICADO: float = 1.0     ## × el radio de la zona: tolerancia al temblor

static var ESCALA_FORMA: float = 1.0           ## × el radio de la zona: tamaño de las formas (tramo mínimo y cierre)

const CONDICIONES: Array = [["al_impactar", "al impactar"], ["al_acabar", "al acabar"], ["a_la_vez", "a la vez"]]

## 29/12/2026 · GAMEFEEL DEL LIBRO (lo que faltaba de main; con todos los interruptores apagados el libro es el de antes).
static var RELLENO_INTELIGENTE: bool = true             ## el libro rellena solo en el orden sello → glifos
static var SELLO_SUSTITUYE_DESDE_HUECO: bool = false    ## un sello dibujado en un hueco sustituye al ya escrito
static var LATIDO_DESTINO: bool = true                  ## el borde del destino elegido respira despacio
static var COLOR_ELEMENTO: bool = true                  ## cada sello se escribe con la tinta de su elemento
static var T_BORRADO: float = 0.28                      ## s que tarda en irse un glifo borrado (0 = de golpe)
static var SONIDO_ESCRIBIR: String = "pluma_escribe"    ## suena al escribirse la runa en su sitio
static var SONIDO_FIN_TRAZO: String = ""                ## al soltar el trazo ("" = nada)
static var SONIDO_BORRAR_TRAZO: String = "borrar"       ## al borrar lo dibujado con clic derecho
static var DB_BORRAR_TRAZO: float = -25.0               ## volumen de ese borrado (más bajo que borrar un glifo)

## LA LÁMINA (22/11, la trajo Pablo: «añade este libro»): cuero rojo, esquinas de bronce con rubíes, lomo dorado y dos páginas de pergamino vacías, con transparencia.
## Todo se coloca en COORDENADAS DE LÁMINA (px de la imagen, 1513 × 926), como en las láminas del libro de siempre: para mover algo, se cambian estos números.
## Medido sobre los píxeles (pergamino): izquierda x 97–722, y 53–824 · derecha x 782–1409, y 56–824 · lomo x 722–782. Las de abajo llevan margen para no pisar las
## esquinas redondeadas ni los bordes ondulados.
const LAMINA: String = "res://art/ui/grimorio_rojo.png"

## 30/11 (Pablo: «el libro rojo en los niveles demo debería ser el verde»): dos estilos con la MISMA lámina recoloreada (herramientas/generar_libro_verde.py: mismo tamaño,
## las coordenadas valen). El rojo es el del lab; el verde, el de los niveles con kit de demo (`Lanzador3D.PROGRESIONES[…]["libro_ui"]`). {estilo: [lámina, acento, selección]}.
const ESTILOS: Dictionary = {
	"rojo": ["res://art/ui/grimorio_rojo.png", Color(0.70, 0.08, 0.12), Color(0.70, 0.08, 0.12, 0.85)],
	"verde": ["res://art/ui/grimorio_verde.png", Color(0.10, 0.42, 0.20), Color(0.10, 0.42, 0.20, 0.85)],
}

## La hoja de las notas (chuleta): PNG generado por `herramientas/generar_libro_verde.py` con un trozo del pergamino de la lámina y el borde de página (irregular, dorado,
## con filo oscuro). Se pinta como 9-patch con este margen (px del PNG).
const HOJA_NOTA: String = "res://art/ui/hoja_nota.png"

const HOJA_MARGEN: float = 30.0

const LAMINA_TAM: Vector2 = Vector2(1513.0, 926.0)

const PAGINA_IZQ_LAM: Rect2 = Rect2(115.0, 75.0, 590.0, 730.0)

const PAGINA_DER_LAM: Rect2 = Rect2(800.0, 75.0, 590.0, 730.0)

const PESTANA_IZQ_LAM: Rect2 = Rect2(0.0, 365.0, 75.0, 135.0)       ## la pestaña roja del lateral izquierdo: el selector de páginas 1/2/3

const CIERRE_DER_LAM: Rect2 = Rect2(1405.0, 340.0, 108.0, 200.0)    ## el cierre del lateral derecho: abre el catálogo

const SOMBRA_CAPAS: int = 6                                          ## la sombra suave bajo el libro (la lámina no la trae)

## LA HOJA DE CATÁLOGO (22/11, Pablo: «vamos a probar así»; inspirada en el libro de runas de Mystralia, adaptada). Se pasa sobre la página IZQUIERDA (el conjuro
## sigue a la vista). Familias en huecos FIJOS, con candado lo que aún no se tiene (se ve cuánto falta): los sellos aparte (como sus gemas) y los glifos por lo que
## HACEN en nuestras reglas (P9, B9a): FORMA (cómo se mueve o crece; no sube el daño) y POTENCIA (lo que sube el daño). Las CONDICIONES (los dos círculos, H12/H15)
## salen bloqueadas: se ve que hay más. Abajo, la FICHA del elegido (H8): nombre, una frase, con qué vale y su trazo animado, con «Practicar».
## Consulta y práctica, nunca inscripción: aquí se dibuja.
const FAMILIA_SELLOS: Array = ["fuego", "agua", "tierra", "viento", "rayo", "hielo"]

const FAMILIA_FORMA: Array = ["flecha", "haz", "muro", "altura", "pulso", "permanencia", "rebote", "buscar", "repeticion", "retorno", "posicion"]      # 26/12/2026: + posicion (ya tiene runa: el rombo)

const FAMILIA_POTENCIA: Array = ["barrera", "raido", "perforar", "suelo", "retardo"]

## LAS NOTAS DEL PERSONAJE (5.ª vuelta, 22/11, boceto de Pablo): hojas sueltas a la IZQUIERDA del libro (fuera de él: no tapan ni el trazado ni el conjuro), con las
## pestañas Sellos · Unión · Glifos. Son «inteligentes»: la hoja de delante es la del destino elegido (núcleo → Sellos, hueco → Glifos, enlace → Unión) y solo apunta
## lo que el personaje CONOCE (y «N por descubrir» al pie). Mientras se dibuja, se apagan las runas que ya no pueden salir y se marca la que va ganando (✓); el último
## intento fallido queda TACHADO junto a la runa que parecía. Un clic en una nota abre el CUADERNO (la página extendida) en esa runa.
## Los nombres son VERBOS de lo que hace cada runa (el boceto de Pablo), no el nombre del hechizo: los hechizos guardados se BAUTIZAN (H16).
const UNION: Array = [["al impactar", "El segundo círculo nace donde choca el primero."], ["al acabar", "Nace cuando el primero se acaba."],
	["a la vez", "Salen los dos casi juntos (≈ 0,17 s)."], ["combinar", "Dos sellos en el mismo núcleo: un solo hechizo (magma, naturaleza…)."]]

## Lo que la demo puede llegar a dar (`Lanzador3D.PROGRESIONES` demo/proto_bosques, sin los glifos de `Repertoire.GLIFOS_FUERA_DE_DEMO`): para el «por descubrir» de las notas.
const UNIVERSO_DEMO_SELLOS: Array = ["fuego", "agua", "tierra"]

const UNIVERSO_DEMO_GLIFOS: Array = ["flecha", "haz", "muro", "rebote", "buscar", "raido", "suelo"]

const NOTAS_ANCHO_K: float = 0.205             ## parte del ancho de pantalla para las notas (el libro se aparta a la derecha)

const T_PRACTICA_CUADERNO: float = 0.75        ## pausa que cierra el gesto en el recuadro de práctica del cuaderno

const CUERO: Color = Color(0.42, 0.06, 0.07)

const CUERO_CLARO: Color = Color(0.58, 0.12, 0.11)

const PERGAMINO: Color = Color(0.96, 0.91, 0.79)

const PERGAMINO_SOMBRA: Color = Color(0.86, 0.79, 0.64)

const TINTA: Color = Color(0.17, 0.10, 0.07)

const TINTA_GUIA: Color = Color(0.17, 0.10, 0.07, 0.22)

const TINTA_HUMEDA: Color = Color(0.08, 0.04, 0.03)

const BRONCE: Color = Color(0.72, 0.52, 0.25)

const RUBI: Color = Color(0.70, 0.08, 0.12)

const SELECCION: Color = Color(0.70, 0.08, 0.12, 0.85)

const RECHAZO: Color = Color(0.55, 0.45, 0.40, 0.9)

## MODO GRABACIÓN de muestras de gestos (8/12/2026, Pablo: «con el libro verde no puedo grabar»). Como la tecla G del libro de siempre (`Spellbook`):
## con el libro ABIERTO, G enciende/apaga la grabación; ← / → recorren `GestureLibrary.RECORDABLE` (con vuelta); lo que se dibuja NO se reconoce ni se escribe en la página:
## al cerrarse el gesto (PAUSA_GESTO) se guarda como muestra del gesto elegido (`GestureRecognizer.normalize` de los trazos CRUDOS, sin rectificar, como el libro de siempre);
## Retroceso borra la última muestra del gesto elegido y Supr dos veces seguidas las borra todas. Mientras se graba, 1/2/3 NO pasan página (no hacen nada: así un dedo
## despistado no cambia la página). Al cerrar el libro la grabación se apaga. Solo existe jugando desde el repo (`OS.has_feature("editor")`): en un build exportado no se
## puede escribir en res://. Pablo puede apagarlo del todo con `GRABACION_ACTIVA = false`.
const GRABACION_ACTIVA: bool = true

const TECLA_GRABAR: Key = KEY_G

const TINTA_GRABANDO: Color = Color(0.78, 0.28, 0.10)       ## el RECORD_INK del libro de siempre: el trazo grabado se ve distinto del de escribir

## Estilo del libro: "rojo" (el del lab) o "verde" (los niveles de demo). Cambia la lámina y los colores de acento (selección, guías, ✓).
var estilo: String = "rojo":
	set(v):
		estilo = v if ESTILOS.has(v) else "rojo"
		_tex_lamina = null
		_c_acento = ESTILOS[estilo][1]
		_c_sel = ESTILOS[estilo][2]
		queue_redraw()

## MODO DEMO (30/11): la demo solo tiene fuego, agua y tierra, SIN reacciones ni anidación. Con `true` no hay botón «Anidar» ni anidación, no se combinan dos sellos
## (ni la marca «+» ni el destino `nucleo2`) y las notas no llevan la hoja «Unión». El lab lo deja en `false` y lo enseña todo.
var modo_demo: bool = false

## Acción de entrada (p. ej. «libro», la T) que abre y cierra el libro cuando lo monta el `Lanzador3D` en un nivel. Con "" (el lab) es la tecla L, como siempre.
## En juego, además, no se abre en combate ni encima de otra pantalla que ya pausa, y cuenta en `Estadisticas` como el libro de siempre.
var accion_abrir: String = ""

var _c_acento: Color = ESTILOS["rojo"][1]

var _c_sel: Color = ESTILOS["rojo"][2]

var _tex_hoja: Texture2D = null

var abierto: bool = false

## Destinos: "nucleo", "nucleo2" (el segundo sello: combinar), "hueco:<i>"; en la anidación, además, "hijo_nucleo", "hijo_hueco:<i>" y "condicion".
var destino: String = "nucleo"

var orden_por_huecos: bool = false             ## false = orden de dibujo (hoy) · true = orden de la corona

var catalogo_abierto: bool = false

var ver_anidacion: bool = false                ## estructura C (editable, no se lanza)

var aviso: String = ""

var practica: String = ""                      ## símbolo elegido en el catálogo para practicar ("" = ninguno)

var practica_es_elemento: bool = false

var grabando: bool = false                     ## modo grabación de muestras (ver TECLA_GRABAR)

var _grab_indice: int = -1                     ## posición en GestureLibrary.RECORDABLE del gesto que se graba (-1 = aún sin elegir: al encender, el primer glifo de la demo, «flecha»; después se recuerda)

var _grab_borrar_armado: bool = false          ## Supr pulsado una vez: la segunda borra todas las muestras

var biblioteca: GestureLibrary = null          ## null = la compartida de siempre; las pruebas ponen una propia

var guardar_en_disco: bool = true              ## false = no escribe `gesture_library.tres` (las pruebas)

var _trazos: Array = []                        ## [PackedVector2Array] del gesto en curso (pantalla)

var _trazo: PackedVector2Array = PackedVector2Array()

var _dibujando: bool = false

var _cuenta: float = 0.0

var _pausa_gesto: float = PAUSA_GESTO          ## 22/12/2026: la pausa con la que arrancó la cuenta de arriba (la del aro de espera)

var _cierre: String = "pausa"                  ## cómo se cerró el último gesto («soltar», «pausa» o «cerrar»: al cerrar el libro o pasar de página): se apunta en PlayLog para medir cuánta espera se ha quitado

var _trazo_rechazado: bool = false

var _t_rechazo: float = -1.0                   ## 7/12: s desde que se rechazó el trazo (destello rojo); -1 = ninguno

var _escritura: Dictionary = {}                ## {destino, simbolo, polis, t}

var _t_pagina_nueva: float = -1.0              ## igual, para la pestaña de la página ganada (`EncargoMarimanta.PAGINA_NUEVA`)
var _t_hueco_nuevo: float = -1.0               ## 0..T_HUECO_NUEVO mientras late el hueco nuevo (`CeremoniaCofre3D.FLAG_HUECO_NUEVO`)

## 21/12/2026, tanda 2.
var _reloj: float = 0.0                        ## s con el libro abierto (la edad de la tinta)

var _tintas: Array = []                        ## una `TintaViva` por trazo de `_trazos` (grosor y edad de cada punto); si no cuadra, el trazo se pinta liso

var _tinta: RefCounted = null                  ## la del trazo en curso

var _vuelos: Array = []                        ## [{destino, simbolo, de, letra_px, letra, t, perfecto}]: trazos aceptados camino de su hueco

var _destellos: Array = []                     ## [{destino, t, perfecto}]: los que acaban de llegar

var _pagina_tinta: int = -1                    ## de qué página son los vuelos y los destellos

var _corona: float = 0.0                       ## parte encendida del contorno (sigue a los huecos llenos)

var _explicacion: Dictionary = {}              ## por qué no entró el último trazo (`TrazosRectos.explicar`), con su guía encajada encima

var _raton: Vector2 = Vector2(-1.0, -1.0)      ## tanda 3: dónde está el ratón (sin dibujar), para enseñar qué haría la nota o el hueco de debajo

var _sobre: String = ""                        ## lo que hay bajo el ratón con vista previa («nota:<runa>», «hueco:<i>» o nada)

var _vp_clave: String = ""                     ## caché de `vista_previa`: solo se construye el hechizo hipotético cuando cambia algo

var _vp: Dictionary = {}

var _cas: Dictionary = {}                      ## el esquema de la página: {clave, pagina, r, nuevas, t}

var _pluma: AudioStreamPlayer = null

var _pluma_pos: Vector2 = Vector2.ZERO

var _pluma_pos_prev: Vector2 = Vector2.ZERO

var _pluma_vel: float = 0.0                    ## px/s, suavizada

var _t_combinar: float = -1.0                  ## 0..T_COMBINAR mientras se separan los dos alojamientos

var _t_practica: float = 0.0

var _libro_previo: String = ""                 ## el `Repertoire.libro` de antes de combinar (se devuelve al separar o al cerrar)

var _botones: Dictionary = {}                  ## nombre -> Rect2 (los pinta `_draw` y los mira `_gui_input`)

var ultimo_intento: Dictionary = {}            ## lo último apuntado en PlayLog (pruebas)

var sel_catalogo: String = "flecha"            ## el símbolo cuya ficha se enseña en la hoja de catálogo

var recientes: Array = []                      ## los últimos símbolos escritos o practicados (la chuleta mínima de la zona de trazado), como mucho 4

## 5.ª vuelta: el cuaderno (la página extendida; se abre con `catalogo_abierto`) y las notas.
var cuaderno_tab: String = "glifos"            ## "sellos", "union" o "glifos"

var ultimo_rechazo: Dictionary = {}            ## {parece, trazos}: el último trazo no reconocido, que las notas enseñan tachado

var prac_resultado: String = ""                ## lo que dijo el reconocedor en el recuadro de práctica del cuaderno

var prac_ok: bool = false

var _prac_trazos: Array = []

var _prac_trazo: PackedVector2Array = PackedVector2Array()

var _prac_dibujando: bool = false

var _prac_cuenta: float = 0.0

## 22/12/2026: «TUS HECHIZOS» (`Repertoire.recordados`): la receta elegida en el cuaderno y la que se tiene de guía en la página (sus runas, tenues, en los huecos que faltan). {} = ninguna.
var sel_receta: int = 0

var guia_receta: Dictionary = {}

var _cand_clave: String = ""                   ## caché de las notas en vivo: qué trazos se miraron la última vez

var _cand_vivos: Dictionary = {}               ## id -> true si aún puede salir con lo dibujado

var _cand_lider: String = ""

var _borrado: Dictionary = {}                  ## {destino, nombre, letra, t}: el glifo que se está yendo

var _tinte: Color = TINTA                      ## el color de lo que se dibuja ahora (va hacia el del sello que se reconoce)

var desviado_de: String = ""                   ## si el último gesto fue a otro sitio que el elegido (relleno inteligente), el que estaba elegido

# ---------------------------------------------------------------------------------------------------------------------
#  El nombre del hechizo se puede cambiar (12/12, Pablo; cierra el «Falta: renombrar en el libro» de H16)
# ---------------------------------------------------------------------------------------------------------------------
## Pulsar el nombre de la cabecera (página derecha) abre un campo de texto encima. Enter o pulsar fuera lo guarda (`Grimorio.renombrar_pagina`: 18 caracteres); Escape lo deja como
## estaba; VACÍO vuelve al nombre automático (`NombreHechizo`), que se ve de fondo mientras se escribe. Mientras se escribe, las teclas son del campo: ni 1/2/3 ni la del libro ni G.
var _campo_nombre: LineEdit = null

var _rect_nombre: Rect2 = Rect2()              ## dónde está el nombre en pantalla (lo pone `_dibujar_conjuro`, lo mira `_clic`)

var _tex_lamina: Texture2D = null

## 22/12/2026: el rótulo de una categoría ocupa esta parte de una fila de runa.
const ROTULO_FILA_K: float = 0.55
