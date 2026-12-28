class_name LibroRojo
extends Control

## LIBRO ROJO · LIBRO DE PRUEBA (22/11, sesión HECHIZOS; docs/PROPUESTA_LIBRO_ROJO_Y_TRANSICIONES_2026-11-22.md, §17 y PLAN_HECHIZOS §6.5).
## Pablo: «implementa un libro de prueba para probar». Es un libro SEPARADO: no sustituye a `spellbook.gd` ni toca los libros «bosque» y «avanzado». Se abre con L en
## `laboratorios/LabLibroRojo.tscn` y escribe en las MISMAS páginas del lanzador (`Grimorio`): el reconocimiento (`add_gesture`), el guardado y lo que se lanza con 1/2/3 son
## los de siempre, el mismo `Hechizo`.
##   · Página IZQUIERDA: una sola zona para trazar. Dice qué círculo y qué hueco se rellena, enseña la GUÍA tenue de la familia que se espera y, si se elige un símbolo
##     en el catálogo, su gesto animado para practicar (sin inscribirlo).
##   · Página DERECHA: el conjuro entero. Doble contorno = una manifestación. A: un sello y su corona (3 → 6 huecos). B: dos sellos en el MISMO contorno (la combinación del
##     libro avanzado: `element2`, `CombosSellos`), con su transición de ~0,75 s. C (anidación, H12): principal e hijo con contornos propios y una condición; EDITABLE
##     (sello y glifos del hijo, condición, 6 glifos en total, mover glifos de un círculo a otro), pero el hijo NO se lanza todavía (H12 es para después de la demo).
##   · Elegir un hueco → dibujar a la izquierda → la tinta lo escribe trazo a trazo. Si no se reconoce, el trazo SE QUEDA para corregirlo (clic derecho lo borra).
##   · El trazo se RECTIFICA a la escala de la zona antes de reconocerlo (`GestureRectify`, como el libro de siempre con su círculo): sin eso, una runa dibujada pequeña
##     en esta zona grande se reconocía 12 de 72 veces; rectificada, 72 de 72 (medido el 22/11). Cada intento se apunta en `PlayLog` («libro_rojo_trazo»).
##   · Catálogo en una pestaña (no tapa el conjuro) con la CAPACIDAD a la vista. Orden de los glifos «dibujo» u «huecos» (H4, §17.1). Nombre (H16) y coste (H9).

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
## 8/12/2026 (Pablo: «barrera va a dejar de usarse»): en la demo el catálogo no enseña los glifos que la demo ya no entrega (`Repertoire.GLIFOS_FUERA_DE_DEMO`:
## barrera y altura, interruptor `DEMO_SIN_BARRERA_NI_ALTURA` del 28/11). En el lab (fuera de la demo) se ve todo, porque su código sigue vivo.
## 26/12/2026: lo que no tiene trazo no se enseña en ningún libro (la barrera, desde que el rombo es de Posición: `_con_trazo`).
func familia_catalogo(familia: Array) -> Array:
	var dibujables: Array = _con_trazo(familia)
	if not modo_demo or not Repertoire.DEMO_SIN_BARRERA_NI_ALTURA:
		return dibujables
	return dibujables.filter(func(g: Variant) -> bool: return not Repertoire.GLIFOS_FUERA_DE_DEMO.has(String(g)))


func _con_trazo(familia: Array) -> Array:
	return familia.filter(func(g: Variant) -> bool: return TrazosRectos.tiene_trazo(String(g), FAMILIA_SELLOS.has(String(g))))
const FAMILIA_CONDICIONES: Array = ["al impactar", "al acabar", "a la vez", "al rebotar"]
## Los textos de la ficha (frase, con qué vale, verbo) viven en `FichasGlifo` (23/11): son PROVISIONALES y los decide Pablo. Aquí solo van estos dos envoltorios.
## `ficha_de` devuelve [frase (una sola, la misma de la lámina), con qué vale].
static func ficha_de(id: String) -> Array:
	return [FichasGlifo.frase(id), FichasGlifo.bases(id)]


## El nombre-verbo de una runa (las notas y el catálogo); un id sin ficha se devuelve igual.
static func verbo_de(id: String) -> String:
	return FichasGlifo.verbo(id)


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


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func caster() -> Grimorio:
	return get_tree().get_first_node_in_group("spellcaster") as Grimorio if is_inside_tree() else null


# ---------------------------------------------------------------------------------------------------------------------
#  Abrir y cerrar
# ---------------------------------------------------------------------------------------------------------------------

func abrir() -> void:
	if abierto:
		return
	if en_juego():
		# En un nivel: no se abre con otra pantalla que ya pausa (muerte, victoria, mochila, pausa) ni en combate (el libro es para preparar; ahí se lanza con 1/2/3).
		if get_tree().paused:
			return
		var lz: Node = get_tree().get_first_node_in_group("spellcaster")
		if lz != null and lz.has_method("libro_bloqueado_por_combate") and bool(lz.call("libro_bloqueado_por_combate")):
			return
		Estadisticas.libro_abierto()
	abierto = true
	visible = true
	_libro_previo = Repertoire.libro
	if en_juego() and Flags.i().tiene(CeremoniaCofre3D.FLAG_HUECO_NUEVO):
		Flags.i().quitar(CeremoniaCofre3D.FLAG_HUECO_NUEVO)
		_t_hueco_nuevo = 0.0
	if _pagina_tiene_dos_sellos():
		Repertoire.libro = "avanzado"            # una página combinada guardada se lee como combinada
	get_tree().paused = true
	Sfx.play_ui("libro_abre")
	queue_redraw()


## `lanzar` (30/11, Pablo: «cerrar y lanzar»): en un nivel, cerrar con la tecla del libro lanza la página que se ve, como hacía el libro de siempre. Escape cierra sin lanzar.
func cerrar(lanzar: bool = false) -> void:
	if not abierto:
		return
	_escribir_pendiente()
	var lz: Grimorio = caster() if lanzar and en_juego() else null
	# 22/12/2026 (playtest, primeros minutos): mirar el libro y cerrarlo con T con la página SIN SELLO no es un intento de lanzar: antes sonaba «sello_no» y salía «La página 1 no tiene elemento».
	# Se mira el sello de la página y no su nombre: un sello solo (sin glifos) sí se lanza (toque básico).
	if lz != null and int(_ficha().get("element", Runes.Type.NONE)) == Runes.Type.NONE:
		lz = null
	terminar_renombrar(false)
	if RUNA_A_LA_MANO and en_juego():
		_mandar_runa_a_la_mano()
	abierto = false
	visible = false
	grabando = false                 # cerrar el libro apaga la grabación
	_grab_borrar_armado = false
	_borrar_trazo()
	_trazo = PackedVector2Array()
	_dibujando = false
	_vuelos.clear()                  # lo escrito ya está en la página: el vuelo era solo dibujo
	_destellos.clear()
	TintaViva.parar_pluma(_pluma)
	_pluma = null
	catalogo_abierto = false
	guia_receta = {}
	_prac_dibujando = false
	get_tree().paused = false
	if en_juego():
		Estadisticas.libro_cerrado()
	Sfx.play_ui("libro_cierra")
	if lz != null:
		lz.cast_current()          # ya sin pausa; una página vacía no lanza nada (lo decide el lanzador)


## 22/12/2026: cerrar el libro o pasar de página durante la espera (`PAUSA_GESTO`) tiraba la runa recién dibujada. Con ᚱ, suelo o buscar aprendidas un palo ya no se escribe al soltar
## (puede ser su arranque), así que «fuego, Muro y T» perdía el Muro. Si lo dibujado ya es una runa que la jugadora conoce, se escribe; un garabato se tira, como siempre.
func _escribir_pendiente() -> void:
	if _cuenta <= 0.0 or _dibujando or grabando or _trazo_rechazado or _trazos.is_empty() or not _es_runa_conocida(preparar_trazos(_trazos)):
		return
	_cierre = "cerrar"
	cerrar_gesto()
	_cierre = "pausa"


## ¿Lo monta el lanzador en un nivel (con `accion_abrir`) y no el lab?
func en_juego() -> bool:
	return accion_abrir != ""


# ---------------------------------------------------------------------------------------------------------------------
#  El nombre del hechizo se puede cambiar (12/12, Pablo; cierra el «Falta: renombrar en el libro» de H16)
# ---------------------------------------------------------------------------------------------------------------------
## Pulsar el nombre de la cabecera (página derecha) abre un campo de texto encima. Enter o pulsar fuera lo guarda (`Grimorio.renombrar_pagina`: 18 caracteres); Escape lo deja como
## estaba; VACÍO vuelve al nombre automático (`NombreHechizo`), que se ve de fondo mientras se escribe. Mientras se escribe, las teclas son del campo: ni 1/2/3 ni la del libro ni G.
var _campo_nombre: LineEdit = null
var _rect_nombre: Rect2 = Rect2()              ## dónde está el nombre en pantalla (lo pone `_dibujar_conjuro`, lo mira `_clic`)


func renombrando() -> bool:
	return _campo_nombre != null and is_instance_valid(_campo_nombre) and _campo_nombre.visible


func empezar_renombrar() -> bool:
	var c: Grimorio = caster()
	if c == null or not abierto or catalogo_abierto or ver_anidacion or grabando or _dibujando or renombrando():
		return false
	if c.nombre_pagina(c.page) == "":
		return false                           # una página vacía no tiene qué nombrar
	if _campo_nombre == null or not is_instance_valid(_campo_nombre):
		_campo_nombre = LineEdit.new()
		_campo_nombre.name = "CampoNombre"
		_campo_nombre.theme = TemaInterfaz.tema_pergamino()
		_campo_nombre.alignment = HORIZONTAL_ALIGNMENT_CENTER
		_campo_nombre.max_length = NombreHechizo.LARGO_MAX
		_campo_nombre.context_menu_enabled = false
		_campo_nombre.add_theme_font_size_override("font_size", 22)
		_campo_nombre.add_theme_stylebox_override("normal", TemaInterfaz.caja_papel(Color("fbf5e6"), _c_sel, 2, 8, 8.0))
		_campo_nombre.add_theme_stylebox_override("focus", TemaInterfaz.caja_papel(Color("fbf5e6"), _c_sel, 2, 8, 8.0))
		_campo_nombre.add_theme_color_override("font_color", TINTA)
		_campo_nombre.add_theme_color_override("caret_color", TINTA)
		_campo_nombre.add_theme_color_override("selection_color", Color(_c_sel, 0.3))
		_campo_nombre.add_theme_color_override("font_placeholder_color", Color(TINTA, 0.4))
		_campo_nombre.text_submitted.connect(func(_t: String) -> void: terminar_renombrar(true))
		_campo_nombre.focus_exited.connect(func() -> void: terminar_renombrar(true))
		add_child(_campo_nombre)
	var r: Rect2 = pagina_der()
	var ancho: float = minf(r.size.x - 60.0, 340.0)
	_campo_nombre.position = Vector2(r.get_center().x - ancho * 0.5, r.position.y + 16.0)
	_campo_nombre.size = Vector2(ancho, 40.0)
	_campo_nombre.text = c.nombre_pagina(c.page) if c.nombre_es_propio(c.page) else ""
	var r0: Dictionary = c.resumen_pagina(c.page)
	_campo_nombre.placeholder_text = NombreHechizo.automatico(r0.get("hechizo") as Hechizo) if not r0.is_empty() else ""
	_campo_nombre.visible = true
	_campo_nombre.grab_focus()
	_campo_nombre.caret_column = _campo_nombre.text.length()
	Sfx.play_ui("ui_tick")
	queue_redraw()
	return true


## Cierra el campo. `guardar` false (Escape, cerrar el libro, cambiar de página) deja el nombre como estaba.
func terminar_renombrar(guardar: bool) -> void:
	if not renombrando():
		return
	var texto: String = _campo_nombre.text
	_campo_nombre.visible = false                # antes de soltar el foco: `focus_exited` vuelve a entrar aquí y ya no hace nada
	_campo_nombre.release_focus()
	var c: Grimorio = caster()
	if guardar and c != null:
		var antes: String = c.nombre_pagina(c.page)
		c.renombrar_pagina(c.page, texto)
		if c.nombre_pagina(c.page) != antes:
			Sfx.play_ui("ui_tick")
			if en_juego():
				PlayLog.event("hechizo_renombrado", {"pagina": c.page, "nombre": c.nombre_pagina(c.page), "propio": c.nombre_es_propio(c.page)})
	queue_redraw()


func _input(ev: InputEvent) -> void:
	if ev is InputEventKey and (ev as InputEventKey).pressed and not (ev as InputEventKey).echo:
		var k: Key = (ev as InputEventKey).keycode
		if renombrando():
			if k == KEY_ESCAPE:
				terminar_renombrar(false)        # Escape deja el nombre como estaba y NO cierra el libro
				get_viewport().set_input_as_handled()
			return                               # el resto de teclas son del campo de texto (T, 1/2/3 y G no hacen lo suyo)
		var es_abrir: bool = ev.is_action(accion_abrir) if en_juego() else k == KEY_L
		if es_abrir and not abierto and en_juego() and get_tree().paused:
			return                     # 2/12 (interfaz, tanda 3): con la bolsa o las páginas del libro abiertas, T es de ellas (la cinta Glifos): no se traga aquí
		if es_abrir:
			if abierto:
				cerrar(true)
			else:
				abrir()
			get_viewport().set_input_as_handled()
		elif abierto and k == KEY_ESCAPE:
			cerrar()
			get_viewport().set_input_as_handled()
		elif abierto and not _dibujando and not catalogo_abierto and k == TECLA_GRABAR and grabacion_disponible():
			_alternar_grabacion()
			get_viewport().set_input_as_handled()
		elif abierto and grabando and not _dibujando and _tecla_de_grabacion(ev, k):
			get_viewport().set_input_as_handled()
		elif abierto and not _dibujando and not grabando:
			# 6/12/2026 (Pablo: «con el libro nuevo, el verde, han dejado de funcionar las páginas 1/2/3»): con el libro ABIERTO, 1/2/3 pasan página, como en el
			# libro de siempre (`Spellbook`: «fuera lanza la página 2, dentro te lleva a ella»). Antes solo se podía cambiar con la pestaña del lateral.
			for i in range(3):
				if InputMap.has_action("pagina_%d" % (i + 1)) and ev.is_action("pagina_%d" % (i + 1)):
					if ir_a_pagina(i):
						Sfx.play_ui("pagina")
					get_viewport().set_input_as_handled()
					break


# ---------------------------------------------------------------------------------------------------------------------
#  Grabación de muestras (ver TECLA_GRABAR)
# ---------------------------------------------------------------------------------------------------------------------

## Solo jugando desde el repo y con el interruptor puesto.
static func grabacion_disponible() -> bool:
	return GRABACION_ACTIVA and OS.has_feature("editor")


func _biblioteca() -> GestureLibrary:
	return biblioteca if biblioteca != null else GestureLibrary.get_shared()


## El gesto que se graba ahora.
func grab_gesto() -> String:
	if _grab_indice < 0:
		return ""
	return GestureLibrary.RECORDABLE[_grab_indice]


func _alternar_grabacion() -> void:
	grabando = not grabando
	_grab_borrar_armado = false
	_trazos.clear()
	_trazo = PackedVector2Array()
	_cuenta = 0.0
	_trazo_rechazado = false
	aviso = ""
	if grabando and _grab_indice < 0:
		# Primer glifo del universo de la demo que se pueda grabar: es lo que Pablo necesita grabar con este libro. Después se recuerda el último elegido.
		_grab_indice = 0
		for g in UNIVERSO_DEMO_GLIFOS:
			var i: int = GestureLibrary.RECORDABLE.find(String(g))
			if i >= 0:
				_grab_indice = i
				break
	print("Modo grabación (libro verde): ", "ON" if grabando else "OFF")
	queue_redraw()


## Teclas del modo grabación. Devuelve true si la tecla es suya (se consume, también 1/2/3, que mientras se graba no pasan página).
func _tecla_de_grabacion(ev: InputEvent, k: Key) -> bool:
	if k == KEY_LEFT or k == KEY_RIGHT:
		_grab_indice = posmod(_grab_indice + (1 if k == KEY_RIGHT else -1), GestureLibrary.RECORDABLE.size())
		_grab_borrar_armado = false
		aviso = ""
		queue_redraw()
		return true
	if k == KEY_BACKSPACE:
		_grab_borrar(false)
		return true
	if k == KEY_DELETE:
		_grab_borrar(true)
		return true
	for i in range(3):
		if InputMap.has_action("pagina_%d" % (i + 1)) and ev.is_action("pagina_%d" % (i + 1)):
			return true
	return false


## Como `Spellbook._erase`: Retroceso quita la última muestra; Supr, dos veces seguidas, todas.
func _grab_borrar(todas: bool) -> void:
	var nombre: String = grab_gesto()
	var bib: GestureLibrary = _biblioteca()
	if not todas:
		bib.remove_last_sample(nombre)
		_grab_borrar_armado = false
		aviso = "Borrada la última muestra: quedan %d" % bib.sample_count(nombre)
		print("Borrada la última muestra de '", nombre, "': quedan ", bib.sample_count(nombre))
	elif _grab_borrar_armado:
		bib.clear_gesture(nombre)
		_grab_borrar_armado = false
		aviso = "Borradas TODAS las muestras de «%s»" % nombre
		print("Borradas TODAS las muestras de '", nombre, "'")
	else:
		_grab_borrar_armado = true
		aviso = "Pulsa Supr otra vez para borrar todas las muestras"
		print("Pulsa SUPR otra vez para borrar todas las muestras de '", nombre, "'")
		queue_redraw()
		return
	if guardar_en_disco:
		bib.save()
	queue_redraw()


## Guarda `crudos` (trazos de pantalla, sin rectificar) como muestra del gesto elegido, igual que `Spellbook._record_sample`. Devuelve true si se guardó.
func _grabar_muestra(crudos: Array) -> bool:
	_cuenta = 0.0
	var normalizado: PackedVector2Array = GestureRecognizer.normalize(crudos)
	_trazos.clear()
	_trazo = PackedVector2Array()
	if normalizado.is_empty():
		aviso = "Gesto inválido, no se guarda"
		print("Gesto inválido, no se guarda.")
		return false
	var nombre: String = grab_gesto()
	var bib: GestureLibrary = _biblioteca()
	bib.add_sample(nombre, normalizado, crudos.size())
	if guardar_en_disco:
		bib.save()
	_grab_borrar_armado = false
	aviso = "Guardada muestra %d de «%s»" % [bib.sample_count(nombre), nombre]
	print("Guardada muestra de '", nombre, "': ", bib.sample_count(nombre), " en total")
	PlayLog.event("libro_rojo_muestra", {"gesto": nombre, "total": bib.sample_count(nombre), "trazos": crudos.size()})
	queue_redraw()
	return true


## Pone el libro en la página `i` (0-2) si la jugadora ya la tiene. Lo usan la pestaña del lateral y las teclas 1/2/3. Devuelve false si no se puede.
func ir_a_pagina(i: int) -> bool:
	var c: Grimorio = caster()
	if c == null or i < 0 or i >= mini(Repertoire.pages_available(Grimorio.PAGES), c.pages.size()):
		return false
	terminar_renombrar(false)
	_escribir_pendiente()                      # antes de cambiar: la runa dibujada es de la página que se deja
	c.select_page(i)
	if _pagina_tiene_dos_sellos():
		Repertoire.libro = "avanzado"
	elif Repertoire.libro == "avanzado" and _libro_previo != "avanzado":
		Repertoire.libro = _libro_previo
	elegir_destino("nucleo")
	queue_redraw()
	return true


# ---------------------------------------------------------------------------------------------------------------------
#  Geometría
# ---------------------------------------------------------------------------------------------------------------------

var _tex_lamina: Texture2D = null


func lamina() -> Texture2D:
	var ruta: String = String(ESTILOS[estilo][0])
	if _tex_lamina == null and ResourceLoader.exists(ruta):
		_tex_lamina = load(ruta) as Texture2D
	return _tex_lamina


func hoja_nota() -> Texture2D:
	if _tex_hoja == null and ResourceLoader.exists(HOJA_NOTA):
		_tex_hoja = load(HOJA_NOTA) as Texture2D
	return _tex_hoja


## Una hoja de las notas con el aspecto de las páginas del libro: el PNG del pergamino con su borde, como 9-patch (esquinas y lados fijos, centro estirado).
## `tinte` oscurece (la sombra) o cambia el tono. Sin PNG, el rectángulo plano de antes.
func _hoja(r: Rect2, tinte: Color = Color.WHITE) -> void:
	var tex: Texture2D = hoja_nota()
	if tex == null:
		draw_rect(r, PERGAMINO if tinte == Color.WHITE else tinte)
		return
	var ts: Vector2 = tex.get_size()
	var m: float = minf(HOJA_MARGEN, minf(r.size.x, r.size.y) * 0.5)
	var ms: float = HOJA_MARGEN
	var xs: Array = [0.0, ms, ts.x - ms, ts.x]
	var ys: Array = [0.0, ms, ts.y - ms, ts.y]
	var xd: Array = [r.position.x, r.position.x + m, r.end.x - m, r.end.x]
	var yd: Array = [r.position.y, r.position.y + m, r.end.y - m, r.end.y]
	for j in range(3):
		for i in range(3):
			var dst := Rect2(Vector2(xd[i], yd[j]), Vector2(xd[i + 1] - xd[i], yd[j + 1] - yd[j]))
			if dst.size.x <= 0.0 or dst.size.y <= 0.0:
				continue
			draw_texture_rect_region(tex, dst, Rect2(Vector2(xs[i], ys[j]), Vector2(xs[i + 1] - xs[i], ys[j + 1] - ys[j])), tinte)


## El libro en pantalla, con la PROPORCIÓN de la lámina (1513 / 926 ≈ 1,63, más ancha que la del libro de siempre): se escala igual en X y en Y, sin deformarse.
func libro_rect() -> Rect2:
	var prop: float = LAMINA_TAM.x / LAMINA_TAM.y
	var x0: float = size.x * NOTAS_ANCHO_K                  # 5.ª vuelta: a la izquierda van las notas del personaje
	var disponible: float = size.x - x0 - size.x * 0.01
	var bw: float = minf(disponible, size.y * 0.94 * prop)
	var bh: float = bw / prop
	return Rect2(Vector2(x0 + (disponible - bw) * 0.5, (size.y - bh) * 0.5), Vector2(bw, bh))


## El rectángulo de las notas: el hueco a la izquierda del libro.
func notas_rect() -> Rect2:
	var b: Rect2 = libro_rect()
	return Rect2(Vector2(size.x * 0.008, b.position.y + b.size.y * 0.04), Vector2(b.position.x - size.x * 0.008 - 4.0, b.size.y * 0.92))


## La hoja de las notas que toca según el destino: núcleo → sellos, hueco → glifos, enlace (condición) → unión.
func tab_notas() -> String:
	if destino == "condicion":
		return "union"
	return "sellos" if familia_esperada() == "sello" else "glifos"


## Lo que el personaje tiene apuntado en una hoja: los símbolos conocidos de esa familia, en el orden de la familia.
## 22/12/2026: los glifos salen agrupados por categoría (`grupos_de_tab`), así que esta lista ya va en ese orden: Forma · Lugar · Viaje · Tiempo · Eco.
func ids_de_tab(tab: String) -> Array:
	var salida: Array = []
	for g in grupos_de_tab(tab):
		salida.append_array(g[1] as Array)
	return salida


## 22/12/2026 (Pablo: «una sola forma por hechizo»; categorías de `Sigils.CATEGORIAS`): lo que se apunta en una hoja, agrupado como [[rótulo, [ids]], …]. Sellos: un solo grupo sin
## rótulo. Glifos: una categoría por grupo, en el orden de la tabla, y sin las categorías donde no se conoce nada; lo que la tabla no clasifica va al final bajo «Otros» (hoy nada: la barrera ya no tiene trazo).
## `completo` = también los que faltan de cada categoría con algo conocido (el catálogo los enseña con candado).
func grupos_de_tab(tab: String, completo: bool = false) -> Array:
	if tab == "sellos":
		var sellos: Array = FAMILIA_SELLOS.filter(func(id: Variant) -> bool: return conocido(String(id)))
		return [["", sellos]] if not sellos.is_empty() else []
	if tab != "glifos":
		return []
	var fuente: Array = familia_catalogo(FAMILIA_FORMA + FAMILIA_POTENCIA)
	var tabla: Array = []
	for c in Sigils.CATEGORIAS:
		tabla.append([String(c["titulo"]), c["glifos"]])
	tabla.append(["Otros", fuente.filter(func(id: Variant) -> bool: return Sigils.categoria_de(String(id)) == "")])
	var salida: Array = []
	for c in tabla:
		var ids: Array = (c[1] as Array).filter(func(id: Variant) -> bool: return fuente.has(String(id)))
		var conocidos: Array = ids.filter(func(id: Variant) -> bool: return conocido(String(id)))
		if conocidos.is_empty():
			continue
		salida.append([String(c[0]), ids if completo else conocidos])
	return salida


## Las hojas de las notas [id, título] en el orden de las pestañas. En la demo no hay hoja «Unión» (no hay reacciones ni anidación).
func hojas_notas() -> Array:
	var salida: Array = [["sellos", "Sellos"]]
	if not modo_demo:
		salida.append(["union", "Unión"])
	salida.append(["glifos", "Glifos"])
	if not Repertoire.recordados.is_empty():
		salida.append(["tuyos", "Tus hechizos"])
	return salida


## Lo que puede llegar a tener el personaje en una hoja: todo el catálogo en el lab; en la demo solo lo que la demo entrega (3 sellos y sus glifos), para que el
## «N por descubrir» no cuente viento, rayo, hielo ni glifos que la demo no da.
func universo_de_tab(tab: String) -> Array:
	var fuente: Array = _con_trazo(FAMILIA_SELLOS if tab == "sellos" else (FAMILIA_FORMA + FAMILIA_POTENCIA if tab == "glifos" else []))
	if not modo_demo:
		return fuente
	var permitidos: Array = UNIVERSO_DEMO_SELLOS if tab == "sellos" else UNIVERSO_DEMO_GLIFOS
	return fuente.filter(func(id: Variant) -> bool: return permitidos.has(String(id)))


func por_descubrir(tab: String) -> int:
	var n: int = 0
	for id in universo_de_tab(tab):
		if not conocido(String(id)):
			n += 1
	return n


## Un rectángulo de la lámina (px de la imagen) en pantalla.
func de_lamina(r: Rect2) -> Rect2:
	var b: Rect2 = libro_rect()
	var k: float = b.size.x / LAMINA_TAM.x
	return Rect2(b.position + r.position * k, r.size * k)


func pagina_izq() -> Rect2:
	return de_lamina(PAGINA_IZQ_LAM)


func pagina_der() -> Rect2:
	return de_lamina(PAGINA_DER_LAM)


func zona_trazado() -> Dictionary:
	var l: Rect2 = pagina_izq()
	return {"centro": l.get_center() + Vector2(0.0, -l.size.y * 0.02), "radio": minf(l.size.x, l.size.y) * 0.33}


func centro_conjuro() -> Vector2:
	var r: Rect2 = pagina_der()
	return r.get_center() + Vector2(0.0, -r.size.y * 0.03)


func radio_conjuro() -> float:
	var r: Rect2 = pagina_der()
	return minf(r.size.x, r.size.y) * 0.32


func pos_hueco(i: int) -> Vector2:
	return centro_conjuro() + Grimorio.dir_corona(i) * radio_conjuro() * 0.70


func radio_hueco() -> float:
	return radio_conjuro() * 0.15


func radio_nucleo() -> float:
	return radio_conjuro() * 0.30


## Dónde va cada alojamiento de sello: uno en el centro (A) o dos lado a lado (B), con la transición `_t_combinar`.
func pos_sellos() -> Array:
	var c: Vector2 = centro_conjuro()
	if not _pagina_tiene_dos_sellos() and _t_combinar < 0.0:
		return [c]
	var k: float = 1.0 if _t_combinar < 0.0 else smoothstep(0.0, 1.0, clampf(_t_combinar / T_COMBINAR, 0.0, 1.0))
	var sep: float = radio_nucleo() * 0.62 * k
	return [c - Vector2(sep, 0.0), c + Vector2(sep, 0.0)]


func pos_marca_combinar() -> Vector2:
	return centro_conjuro() + Vector2(radio_nucleo() * 0.82, -radio_nucleo() * 0.82)


## Anidación: el principal arriba a la izquierda y el hijo abajo a la derecha.
func centro_principal() -> Vector2:
	var r: Rect2 = pagina_der()
	return r.position + Vector2(r.size.x * 0.33, r.size.y * 0.36)


func centro_hijo() -> Vector2:
	var r: Rect2 = pagina_der()
	return r.position + Vector2(r.size.x * 0.68, r.size.y * 0.66)


func radio_anidado() -> float:
	return radio_conjuro() * 0.66


func pos_hueco_anidado(hijo: bool, i: int) -> Vector2:
	return (centro_hijo() if hijo else centro_principal()) + Grimorio.dir_corona(i) * radio_anidado() * 0.70


func pos_condicion() -> Vector2:
	var a: Vector2 = centro_principal()
	var b: Vector2 = centro_hijo()
	return a.lerp(b, 0.5)


# ---------------------------------------------------------------------------------------------------------------------
#  Página (del lanzador)
# ---------------------------------------------------------------------------------------------------------------------

func _ficha() -> Dictionary:
	var c: Grimorio = caster()
	if c == null or c.pages.is_empty():
		return {}
	return c.pages[c.page]


func _pagina_tiene_dos_sellos() -> bool:
	var f: Dictionary = _ficha()
	return not f.is_empty() and int(f.get("element2", Runes.Type.NONE)) != Runes.Type.NONE


## El glifo de cada hueco abierto: [{i, nombre}] con nombre "" si está vacío. Un glifo cuyo sector no es de la corona (una página del libro «bosque») ocupa el primer hueco libre.
func glifos_en_huecos() -> Array:
	var n: int = Grimorio.huecos_abiertos()
	var salida: Array = []
	for i in range(n):
		salida.append({"i": i, "nombre": ""})
	var f: Dictionary = _ficha()
	if f.is_empty():
		return salida
	var sueltos: Array = []
	for comp in (f["components"] as Array):
		var sig: Array = comp["sigils"]
		if sig.is_empty():
			continue
		var puesto: bool = false
		for i in range(n):
			if (comp["direction"] as Vector2).is_equal_approx(Grimorio.dir_corona(i)) and String(salida[i]["nombre"]) == "":
				salida[i]["nombre"] = String(sig[0])
				salida[i]["dir"] = comp["direction"]
				puesto = true
				break
		if not puesto:
			sueltos.append([String(sig[0]), comp["direction"]])
	for s in sueltos:
		for i in range(n):
			if String(salida[i]["nombre"]) == "":
				salida[i]["nombre"] = s[0]
				salida[i]["dir"] = s[1]
				break
	return salida


func n_glifos_principal() -> int:
	var n: int = 0
	for g in glifos_en_huecos():
		if String(g["nombre"]) != "":
			n += 1
	return n


# --- Anidación: el hijo vive en la página (`hijo` = {elemento, glifos[6]}, `condicion`), lo guarda el Grimorio como `nombre` y `elemento2` ---

func hijo() -> Dictionary:
	var f: Dictionary = _ficha()
	if f.is_empty():
		return {}
	if not (f.get("hijo") is Dictionary):
		f["hijo"] = {"elemento": "", "glifos": ["", "", "", "", "", ""]}
	var h: Dictionary = f["hijo"]
	if not (h.get("glifos") is Array) or (h["glifos"] as Array).size() < Grimorio.CORONA_ANGULOS.size():
		var gs: Array = ["", "", "", "", "", ""]
		for k in range(mini((h.get("glifos", []) as Array).size(), gs.size())):
			gs[k] = String(h["glifos"][k])
		h["glifos"] = gs
	return h


func n_glifos_hijo() -> int:
	var n: int = 0
	for g in (hijo().get("glifos", []) as Array):
		if String(g) != "":
			n += 1
	return n


## El tope compartido de la anidación: 6 glifos EN TOTAL entre principal e hijo (los huecos que tenga la página).
func tope_total() -> int:
	return Grimorio.huecos_abiertos()


func n_glifos_total() -> int:
	return n_glifos_principal() + n_glifos_hijo()


func condicion() -> String:
	var f: Dictionary = _ficha()
	return String(f.get("condicion", "al_impactar")) if not f.is_empty() else "al_impactar"


func texto_condicion(id: String = "") -> String:
	var c: String = condicion() if id == "" else id
	for par in CONDICIONES:
		if String(par[0]) == c:
			return String(par[1])
	return c


func siguiente_condicion() -> void:
	var f: Dictionary = _ficha()
	if f.is_empty():
		return
	var i: int = 0
	for k in range(CONDICIONES.size()):
		if String(CONDICIONES[k][0]) == condicion():
			i = k
	f["condicion"] = String(CONDICIONES[(i + 1) % CONDICIONES.size()][0])
	_guardar_pagina()


func _guardar_pagina() -> void:
	var c: Grimorio = caster()
	if c != null:
		c.volcar_paginas()
	queue_redraw()


func _foto_pagina() -> String:
	var f: Dictionary = _ficha()
	return "" if f.is_empty() else "%s|%s|%s" % [str(f["element"]), str(f.get("element2", 0)), str(f["components"])]


func sector_de_destino() -> Vector2:
	if destino.begins_with("hueco:"):
		return Grimorio.dir_corona(int(destino.substr(6)))
	return Vector2.ZERO


func elegir_destino(d: String) -> void:
	if modo_demo and (d == "nucleo2" or d == "condicion" or d.begins_with("hijo_")):
		return                                   # la demo no combina sellos ni anida
	destino = d
	_borrar_trazo()
	queue_redraw()


## Quita lo dibujado y lo que se decía de ello.
func _borrar_trazo() -> void:
	_trazos.clear()
	_trazo_rechazado = false
	_explicacion = {}
	aviso = ""


func es_destino_hijo() -> bool:
	return destino.begins_with("hijo_")


## Lo que se espera dibujar: «sello» en los núcleos, «glifo» en los huecos, «» en la condición (se elige con clic, no se dibuja).
func familia_esperada() -> String:
	if destino == "condicion":
		return ""
	return "glifo" if destino.begins_with("hueco:") or destino.begins_with("hijo_hueco:") else "sello"


## Qué círculo y qué hueco se rellena, para la cabecera de la página izquierda.
func texto_destino() -> String:
	var circulo: String = ""
	if ver_anidacion:
		circulo = "Hijo · " if es_destino_hijo() else "Principal · "
	match destino:
		"nucleo":
			return circulo + "sello"
		"nucleo2":
			return "Segundo sello (se combina)"
		"hijo_nucleo":
			return circulo + "sello"
		"condicion":
			return "Condición: %s (clic en el rombo para cambiarla)" % texto_condicion()
	if destino.begins_with("hijo_hueco:"):
		return circulo + "hueco %d" % (int(destino.substr(11)) + 1)
	if destino.begins_with("hueco:"):
		return circulo + "hueco %d" % (int(destino.substr(6)) + 1)
	return destino


# ---------------------------------------------------------------------------------------------------------------------
#  El gesto: se dibuja a la izquierda, se rectifica a la escala de la zona y se reconoce
# ---------------------------------------------------------------------------------------------------------------------

## El gesto como lo vería el reconocedor: rectificado a la escala de la ZONA (como el libro de siempre con su círculo), si el trazo recto está activo.
func preparar_trazos(trazos: Array) -> Array:
	if not Estado.i().trazo_recto:
		return trazos
	var rz: float = float(zona_trazado()["radio"])
	var salida: Array = []
	for t in GestureRectify.rectificar_gesto(trazos, rz * ESCALA_RECTIFICADO, rz * ESCALA_FORMA):
		if (t as PackedVector2Array).size() >= 2:
			salida.append(t)
	return salida if not salida.is_empty() else trazos


## Cierra el gesto en curso. Devuelve true si se aceptó. Público para las pruebas: `trazos` sustituye a lo dibujado.
func cerrar_gesto(trazos: Array = []) -> bool:
	var c: Grimorio = caster()
	var crudos: Array = trazos if not trazos.is_empty() else _trazos.duplicate()
	if grabando:
		return _grabar_muestra(crudos) if not crudos.is_empty() else false     # grabando no se reconoce ni se escribe: se guarda como muestra
	_cuenta = 0.0
	if c == null or crudos.is_empty() or familia_esperada() == "":
		return false
	var enviar: Array = preparar_trazos(crudos)
	var lectura: Dictionary = _leer(enviar)
	if es_destino_hijo():
		return _cerrar_gesto_hijo(crudos, enviar, lectura)
	# Anidación: el tope es de 6 glifos EN TOTAL entre los dos círculos.
	if ver_anidacion and familia_esperada() == "glifo" and n_glifos_total() >= tope_total():
		return _rechazar(crudos, "Ya hay %d glifos en total: quita o mueve uno" % tope_total(), lectura)
	var combinar: bool = destino == "nucleo2"
	if combinar and modo_demo:
		return false
	var libro_antes: String = Repertoire.libro
	if combinar:
		Repertoire.libro = "avanzado"            # el segundo sello va a `element2`, con la lógica de combinación de siempre
		c.sellos_por_pagina = maxi(c.sellos_por_pagina, 2)     # 22/12/2026: el libro de siempre lo dejaba en 1 (la lámina verde, de serie desde el 10/12, tiene un medallón) y aquí el segundo sello sustituía al primero
	elif destino == "nucleo" and not _pagina_tiene_dos_sellos() and Repertoire.libro == "avanzado" and _libro_previo != "avanzado":
		Repertoire.libro = _libro_previo         # un sello solo: el libro de siempre (no se crea un segundo sello por accidente)
	var antes: String = _foto_pagina()
	var anula_antes: int = c.anulaciones_lineas          # 10/12/2026: regla «Haz o Muro» (el libro borra las líneas de la página y lo dice)
	var fb_antes: int = c.avisos_dados        # 7/12/2026: el contador, no `feedback_until` (dos avisos en el mismo ms dejaban la misma marca y sonaban dos `sello_no`)
	c.tono_acierto = float(NOTAS[mini(0 if familia_esperada() == "sello" else 1 + n_glifos_principal(), NOTAS.size() - 1)])
	c.add_gesture(enviar, sector_de_destino())
	c.tono_acierto = 0.0
	var despues: String = _foto_pagina()
	if c.anulaciones_lineas != anula_antes:
		# La página cambió (se borraron las líneas), pero el trazo nuevo NO entró: se enseña el motivo en el aviso del libro (el sonido de pasar página ya lo dio el lanzador).
		if combinar and not _pagina_tiene_dos_sellos():
			Repertoire.libro = libro_antes
		if orden_por_huecos:
			reordenar_por_huecos()
		return _rechazar(crudos, c.feedback_text, lectura, false)
	if despues == antes:
		if combinar and not _pagina_tiene_dos_sellos():
			Repertoire.libro = libro_antes
		# 7/12 (gamefeel tanda 2, 3.3): el grimorio del lanzador ya suena `sello_no` en cada rechazo que deja un aviso (no reconocido, trazo corto, sello bloqueado, hueco ocupado, página
		# llena…). Si no dejó ninguno, el rechazo era mudo: ahí suena el libro. Así nunca hay dos fallos a la vez.
		var caster_callo: bool = c.avisos_dados == fb_antes
		if caster_callo and not combinar and bool(lectura.get("accepted", false)) and String(lectura["name"]) == _simbolo_en_destino():
			# 21/12: volver a dibujar el sello que ya había no cambia el hechizo, pero no es un error: se queda la letra nueva (antes decía «No reconocido»).
			_aceptar(String(lectura["name"]), lectura, crudos, enviar)
			if destino == "nucleo" and _pasa_a_glifos():
				_siguiente_hueco_libre()
			return true
		return _rechazar(crudos, c.feedback_text if c.feedback_text != "" else "No reconocido: corrígelo o bórralo (clic derecho)", lectura, caster_callo)
	if orden_por_huecos:
		reordenar_por_huecos()
	var simbolo: String = _simbolo_en_destino()
	if combinar:
		_t_combinar = 0.0
		Sfx.play_ui("pagina")
	_aceptar(simbolo, lectura, crudos, enviar)
	if destino.begins_with("hueco:") or (destino == "nucleo" and _pasa_a_glifos()):
		_siguiente_hueco_libre()
	return true


## ¿Tras escribir el sello se sigue con los glifos? Solo si hay alguno que dibujar.
func _pasa_a_glifos() -> bool:
	return SALTO_A_GLIFOS and not ids_de_tab("glifos").is_empty()


## CIERRE AL SOLTAR: ¿lo dibujado ya es una runa que la jugadora conoce y ningún trazo más puede convertirlo en otra de las que conoce? Entonces no hay nada que esperar.
## Si duda (una raya vertical, con ᛒ o ᚨ aprendidas, puede ser el palo de una de ellas; un garabato, que quizá se corrige) se espera la pausa de siempre.
func gesto_terminado() -> bool:
	if not CIERRE_AL_SOLTAR or grabando or _trazos.is_empty() or familia_esperada() == "":
		return false
	var voc: Dictionary = TrazosRectos.ELEMENTOS if familia_esperada() == "sello" else TrazosRectos.SELLOS
	var prep: Array = preparar_trazos(_trazos)
	return not TrazosRectos.puede_completarse(prep, voc, conocidos_de(voc)) and _es_runa_conocida(prep)


## ¿Estos trazos (ya rectificados) son, tal cual, una runa que la jugadora conoce y que vale en el destino?
func _es_runa_conocida(prep: Array) -> bool:
	if familia_esperada() == "":
		return false
	var es_sello: bool = familia_esperada() == "sello"
	var voc: Dictionary = TrazosRectos.ELEMENTOS if es_sello else TrazosRectos.SELLOS
	if not es_sello and prep.size() == 1 and _es_raya(prep[0]):
		var v: Vector2 = (prep[0] as PackedVector2Array)[prep[0].size() - 1] - (prep[0] as PackedVector2Array)[0]
		if minf(absf(v.x), absf(v.y)) > maxf(absf(v.x), absf(v.y)) * 0.5:
			return false                         # una raya en diagonal no es claramente Haz ni Muro: quizá es el arranque de otra cosa
		return conocido(_lectura_raya(prep[0])) or conocido("linea")
	var r: Dictionary = TrazosRectos.reconocer(prep, voc)
	return bool(r["accepted"]) and conocidos_de(voc).has(String(r["name"]))


## 22/12/2026 (playtest, primeros minutos: «pararse a pensar tras el palo de ᛒ o ᚨ escribe Muro»): la pausa que espera el libro tras soltar. Es la de siempre (`PAUSA_GESTO`) salvo
## cuando lo dibujado PUEDE SER el arranque de otra runa que la jugadora conoce (un palo con suelo o buscar aprendidos): ahí da tiempo a pensar el siguiente trazo (`PAUSA_GESTO_DUDA`).
## No se alarga para todo: haría lento el dibujo, que Pablo ya aceptó rápido. Solo cuentan las runas cuya forma de la GUÍA es de varios trazos: ᚱ se enseña de una vez, y su otra forma
## (palo aparte) no debe hacer esperar 1,5 s a cada Muro de la cueva.
func _pausa_tras_soltar() -> float:
	if _trazos.is_empty() or grabando or familia_esperada() == "":
		return PAUSA_GESTO
	var voc: Dictionary = TrazosRectos.ELEMENTOS if familia_esperada() == "sello" else TrazosRectos.SELLOS
	var de_varios: Array = conocidos_de(voc).filter(func(n: Variant) -> bool: return String(voc[n]).contains("|"))
	return PAUSA_GESTO_DUDA if TrazosRectos.puede_completarse(preparar_trazos(_trazos), voc, de_varios) else PAUSA_GESTO


## Las entradas de un vocabulario de `TrazosRectos` que la jugadora ya tiene.
static func conocidos_de(voc: Dictionary) -> Array:
	return voc.keys().filter(func(n: Variant) -> bool: return conocido(String(n)))


## El hijo de la anidación: no hay página del lanzador para él, así que se reconoce aquí, con el mismo reconocedor (`TrazosRectos`), la raya ᛁ y los mismos filtros
## (runa activa). No se lanza todavía.
func _cerrar_gesto_hijo(crudos: Array, enviar: Array, lectura: Dictionary) -> bool:
	var h: Dictionary = hijo()
	if destino == "hijo_nucleo":
		if not bool(lectura.get("accepted", false)):
			return _rechazar(crudos, "No reconocido · se parece a: %s" % String(lectura.get("name", "?")), lectura)
		var e: String = String(lectura["name"])
		if not Repertoire.element_active(e):
			return _rechazar(crudos, "Aún no conoces el sello de %s" % e, lectura)
		h["elemento"] = e
		_guardar_pagina()
		_aceptar(e, lectura, crudos, enviar)
		if _pasa_a_glifos():
			_siguiente_hueco_libre()
		return true
	var i: int = int(destino.substr(11))
	if String((h["glifos"] as Array)[i]) == "" and n_glifos_total() >= tope_total():
		return _rechazar(crudos, "Ya hay %d glifos en total: quita o mueve uno" % tope_total(), lectura)
	var g: String = ""
	if enviar.size() == 1 and _es_raya(enviar[0]):
		var t: PackedVector2Array = enviar[0]
		var orientacion: String = Sigils.orientacion_linea(t[0], t[t.size() - 1])
		if Repertoire.sigil_active(Sigils.repertorio_de(orientacion)):
			g = orientacion
		elif Repertoire.linea_activa():
			return _rechazar(crudos, Sigils.aviso_linea_desconocida(orientacion), lectura)          # 10/12: se tiene el Haz pero no el Muro, o al revés
	elif bool(lectura.get("accepted", false)) and Repertoire.sigil_active(String(lectura["name"])):
		g = String(lectura["name"])
	if g == "":
		return _rechazar(crudos, "No reconocido · se parece a: %s" % String(lectura.get("name", "?")), lectura)
	(h["glifos"] as Array)[i] = g
	_guardar_pagina()
	_aceptar(g, lectura, crudos, enviar)
	_siguiente_hueco_libre()
	return true


## 10/12/2026: qué glifo de ᛁ es una raya según su orientación en la página: horizontal = «haz», vertical = «muro».
static func _lectura_raya(t: PackedVector2Array) -> String:
	if t.size() < 2:
		return ""
	return "haz" if Sigils.orientacion_linea(t[0], t[t.size() - 1]) == "linea_x" else "muro"


static func _es_raya(t: PackedVector2Array) -> bool:
	if t.size() < 2:
		return false
	var largo: float = 0.0
	for j in range(1, t.size()):
		largo += t[j].distance_to(t[j - 1])
	var punta: float = t[0].distance_to(t[t.size() - 1])
	return punta >= 1.0 and largo / punta <= 1.15


## Lo que el reconocedor de trazos rectos lee del gesto (para el PlayLog y el hijo): contra los sellos o los glifos según el destino.
func _leer(enviar: Array) -> Dictionary:
	var voc: Dictionary = TrazosRectos.ELEMENTOS if familia_esperada() == "sello" else TrazosRectos.SELLOS
	return TrazosRectos.reconocer(enviar, voc)


## La chuleta mínima: los últimos 4 símbolos escritos o practicados (el más reciente primero). Se guarda el id del repertorio (linea_x → linea).
func anotar_reciente(simbolo: String) -> void:
	if simbolo == "":
		return
	var id: String = simbolo if GestureLibrary.ELEMENTS.has(simbolo) else Sigils.repertorio_de(simbolo)
	recientes.erase(id)
	recientes.push_front(id)
	while recientes.size() > 4:
		recientes.pop_back()


## ¿Se tiene ya este símbolo? (sello o glifo activo; `altura` también vale como `levitacion`).
static func conocido(id: String) -> bool:
	if FAMILIA_SELLOS.has(id) or GestureLibrary.ELEMENTS.has(id):
		return Repertoire.element_active(id)
	return Repertoire.sigil_active(id) or (id == "altura" and Repertoire.sigil_active("levitacion"))


func _aceptar(simbolo: String, lectura: Dictionary, crudos: Array = [], enviar: Array = []) -> void:
	anotar_reciente(simbolo)
	_borrar_trazo()
	_apuntar(true, simbolo, lectura)
	if VUELO and not crudos.is_empty():
		_echar_a_volar(simbolo, lectura, crudos, enviar)
	else:
		_empezar_escritura(simbolo)
	escrito.emit(destino, simbolo)
	queue_redraw()


## EL VUELO (tanda 2): el trazo se endereza donde está y va a su hueco, donde se queda como LETRA de la jugadora (`Grimorio.poner_letra`). El hechizo ya está escrito: esto es solo dibujo.
func _echar_a_volar(simbolo: String, lectura: Dictionary, crudos: Array, enviar: Array) -> void:
	var de: Array = []
	var letra_px: Array = []
	for i in range(crudos.size()):
		var a: PackedVector2Array = TintaViva.remuestrear(crudos[i])
		var recto: PackedVector2Array = TintaViva.remuestrear(enviar[i]) if enviar.size() == crudos.size() else a
		var m := PackedVector2Array()
		for k in range(a.size()):
			m.append(a[k].lerp(recto[k], K_LETRA))
		de.append(a)
		letra_px.append(m)
	var letra: Array = TintaViva.normalizar(letra_px)
	for i in range(_vuelos.size() - 1, -1, -1):
		if String(_vuelos[i]["destino"]) == destino:
			_vuelos.remove_at(i)                   # dos veces el mismo hueco: solo vuela lo último
	_vuelos.append({"destino": destino, "simbolo": simbolo, "de": de, "letra_px": letra_px, "letra": letra, "t": 0.0, "perfecto": _es_perfecto(crudos, lectura)})
	var clave: String = clave_letra_de(destino)
	var c: Grimorio = caster()
	if clave != "" and c != null:
		c.poner_letra(clave, simbolo, TintaViva.a_numeros(letra))
	Sfx.play_ui("trazo")


## Un trazo clavado: todos los tramos en su dirección exacta (o, en la raya, a menos de 6° del eje). Se celebra con un brillo más; no da ninguna ventaja.
static func _es_perfecto(crudos: Array, lectura: Dictionary) -> bool:
	if crudos.size() == 1 and _es_raya(crudos[0]):
		var t: PackedVector2Array = crudos[0]
		var v: Vector2 = (t[t.size() - 1] - t[0]).normalized()
		return minf(absf(v.x), absf(v.y)) <= sin(deg_to_rad(6.0))
	return bool(lectura.get("accepted", false)) and int(lectura.get("desviacion", 99)) == 0


## Con qué clave guarda el `Grimorio` la letra de un destino; "" = no se guarda (el hijo de la anidación es una maqueta) o está vacío.
func clave_letra_de(d: String) -> String:
	if d == "nucleo":
		return "sello"
	if d == "nucleo2":
		return "sello2"
	if d.begins_with("hueco:"):
		for g in glifos_en_huecos():
			if int(g["i"]) == int(d.substr(6)) and g.has("dir"):
				return Grimorio.clave_letra(g["dir"])
	return ""


func _letra_de(d: String, simbolo: String) -> Array:
	var c: Grimorio = caster()
	var clave: String = clave_letra_de(d)
	return [] if c == null or clave == "" else TintaViva.de_numeros(c.letra(clave, simbolo))


func tiene_letra(d: String) -> bool:
	return not _letra_de(d, _simbolo_actual_de(d)).is_empty()


## NOTAS EN VIVO: con lo dibujado hasta ahora (también el trazo a medias), qué runas de la hoja pueden salir todavía (`TrazosRectos.puede_completarse`) y cuál
## va ganando (`reconocer`). Se recalcula solo si cambian los trazos. Sin nada dibujado, todas siguen vivas y no hay líder.
func actualizar_candidatos() -> void:
	var trazos: Array = [] if _trazo_rechazado else _trazos.duplicate()       # un intento ya rechazado no cuenta: está tachado en las notas
	if _trazo.size() >= 2:
		trazos.append(_trazo)
	var n: int = 0
	for t in trazos:
		n += (t as PackedVector2Array).size()
	var clave: String = "%s|%d|%d|%s" % [tab_notas(), trazos.size(), n, str(_trazo_rechazado)]
	if clave == _cand_clave:
		return
	_cand_clave = clave
	_cand_vivos.clear()
	_cand_lider = ""
	var ids: Array = ids_de_tab(tab_notas())
	if trazos.is_empty() or tab_notas() == "union":
		for id in ids:
			_cand_vivos[id] = true
		return
	var preparados: Array = preparar_trazos(trazos)
	var es_sello: bool = tab_notas() == "sellos"
	var voc: Dictionary = TrazosRectos.ELEMENTOS if es_sello else TrazosRectos.SELLOS
	for id in ids:
		if id == "linea" or id == "haz" or id == "muro":
			var es_una_raya: bool = preparados.size() == 1 and _es_raya(preparados[0])
			if es_una_raya and id != "linea":
				es_una_raya = _lectura_raya(preparados[0]) == id          # 10/12: el haz vive con una raya horizontal, el muro con una vertical
			_cand_vivos[id] = es_una_raya
			continue
		var t: String = TrazosRectos.texto_guia(String(id), es_sello)
		_cand_vivos[id] = t != "" and puede_ser(preparados, t)
	if not es_sello and preparados.size() == 1 and _es_raya(preparados[0]):
		var lectura_raya: String = _lectura_raya(preparados[0])
		if ids.has(lectura_raya):
			_cand_lider = lectura_raya
			return
		if ids.has("linea"):
			_cand_lider = "linea"
			return
	var r: Dictionary = TrazosRectos.reconocer(preparados, voc)
	if bool(r.get("accepted", false)) and ids.has(String(r["name"])):
		_cand_lider = String(r["name"])


## ¿Puede lo dibujado hasta ahora acabar siendo la runa de `texto`? Cada trazo terminado tiene que caber en un trazo distinto de la plantilla, y el último (quizá
## a medias) en el PRINCIPIO de otro: con la tolerancia del reconocedor, en cualquier sentido y, si la figura es cerrada, empezando por cualquier esquina.
## (`TrazosRectos.puede_completarse` no sirve aquí: mira si faltan trazos enteros, no si un trazo a medias puede acabar bien.)
static func puede_ser(trazos: Array, texto: String) -> bool:
	var leidas: Array = TrazosRectos.secuencias(trazos)
	var plantilla: Array = TrazosRectos.texto_a_gesto(texto)
	if leidas.is_empty() or leidas.size() > plantilla.size():
		return leidas.is_empty()
	return _encaja(leidas, 0, plantilla, [])


static func _encaja(leidas: Array, k: int, plantilla: Array, usados: Array) -> bool:
	if k >= leidas.size():
		return true
	var ultimo: bool = k == leidas.size() - 1
	for j in range(plantilla.size()):
		if usados.has(j):
			continue
		if _prefijo_de(leidas[k], plantilla[j], not ultimo) and _encaja(leidas, k + 1, plantilla, usados + [j]):
			return true
	return false


## ¿La secuencia leída es el principio (o, con `entera`, la totalidad) de `sec`, en algún sentido o giro? Direcciones en pasos de 45°, con la tolerancia del reconocedor.
static func _prefijo_de(leida: Array, sec: Array, entera: bool) -> bool:
	if leida.is_empty():
		return true
	var variantes: Array = []
	for base in [sec, TrazosRectos.invertir(sec)]:
		for g in range((base as Array).size()):
			var rot: Array = (base as Array).slice(g) + (base as Array).slice(0, g)        # una figura cerrada puede empezar por cualquier esquina
			variantes.append(rot)
	for v in variantes:
		if leida.size() > (v as Array).size() or (entera and leida.size() != (v as Array).size()):
			continue
		var bien: bool = true
		for i in range(leida.size()):
			var d: int = absi(int(leida[i]) - int(v[i])) % TrazosRectos.PASOS
			if mini(d, TrazosRectos.PASOS - d) > TrazosRectos.TOLERANCIA:
				bien = false
				break
		if bien:
			return true
	return false


func candidato_vivo(id: String) -> bool:
	return bool(_cand_vivos.get(id, true))


func candidato_lider() -> String:
	return _cand_lider


func _rechazar(crudos: Array, texto: String, lectura: Dictionary, sonar: bool = true) -> bool:
	ultimo_rechazo = {"parece": String(lectura.get("name", "")), "trazos": crudos.duplicate(), "tab": tab_notas()}
	_trazo_rechazado = true
	_trazos = crudos
	aviso = texto
	# «Aún no conoces X» solo se deja tal cual si el trazo ES esa runa; si solo se le parecía, lo útil es a qué runa CONOCIDA se acercaba.
	var explicable: bool = texto.begins_with("No reconocido") or (texto.begins_with("Aún no conoces") and int(lectura.get("desviacion", 0)) > 0)
	_explicacion = _explicar(crudos, lectura) if explicable else {}
	if not _explicacion.is_empty():
		aviso = String(_explicacion["texto"])
	# 7/12 (gamefeel tanda 2, 3.3): antes el rechazo del libro (tope de glifos, hijo, trazo corto…) era mudo. Suena el `sello_no` validado (salvo si el lanzador ya lo ha sonado: `sonar`
	# false) y el trazo destella en rojo (`_draw`), también en los rechazos que ya sonaban.
	if sonar and SONIDO_RECHAZO != "":
		Sfx.play_ui(SONIDO_RECHAZO)
	_t_rechazo = 0.0
	_apuntar(false, "", lectura)
	rechazado.emit(destino, aviso)
	queue_redraw()
	return false


## EL TRAMO MALO (tanda 2): en vez de «se parece a…», cuál de lo dibujado estorba y qué falta, contra la runa CONOCIDA más cercana. {} si está demasiado lejos de todas (un garabato):
## ahí decir «casi» sería mentir. Añade a `TrazosRectos.explicar` el texto del aviso y la guía encajada sobre lo dibujado (`encaje`: escala y desplazamiento).
func _explicar(crudos: Array, lectura: Dictionary) -> Dictionary:
	var es_sello: bool = familia_esperada() == "sello"
	var voc: Dictionary = TrazosRectos.ELEMENTOS if es_sello else TrazosRectos.SELLOS
	var prep: Array = preparar_trazos(crudos)
	var ex: Dictionary = TrazosRectos.explicar(prep, voc, conocidos_de(voc), String(lectura.get("name", "")))
	if ex.is_empty():
		return {}
	var bien: int = 0
	var mal: int = 0
	var sobra: int = 0
	for t in (ex["tramos"] as Array):
		match String(t["estado"]):
			"bien": bien += 1
			"mal": mal += 1
			_: sobra += 1
	var faltan: int = (ex["faltan"] as Array).size()
	if bien == 0 or float(ex["coste"]) >= 2.5 or mal + sobra + faltan == 0:
		return {}
	var que: String = "corrige lo rojo"
	if mal + sobra == 0:
		que = "te falta un tramo" if faltan == 1 else "te faltan %d tramos" % faltan
	elif sobra == 0 and faltan == 0:
		que = "endereza lo rojo"
	elif mal == 0 and faltan == 0:
		que = "te sobra lo rojo"
	ex["texto"] = "Casi «%s»: %s" % [verbo_de(String(ex["nombre"])), que]
	ex["base"] = crudos if prep.size() == crudos.size() else prep
	ex["guia"] = _encajar_guia(ex, TrazosRectos.guia_polilineas(String(voc[ex["nombre"]])))
	return ex


## La runa de la guía a la escala y en el sitio de lo dibujado, usando los tramos que están bien (con uno solo ya se sabe el tamaño y dónde va).
func _encajar_guia(ex: Dictionary, polis: Array) -> Array:
	var suyos: Array = []
	var guia: Array = []
	for t in (ex["tramos"] as Array):
		if String(t["estado"]) != "bien":
			continue
		var tr: PackedVector2Array = _trozo_de(ex["base"][int(t["trazo"])], float(t["desde"]), float(t["hasta"]))
		var linea: PackedVector2Array = polis[int(t["de"][0])]
		var k: int = int(t["de"][1])
		if tr.size() < 2 or k + 1 >= linea.size():
			continue
		suyos.append_array([tr[0], tr[tr.size() - 1]])
		guia.append_array([linea[k + 1], linea[k]] if bool(t["al_reves"]) else [linea[k], linea[k + 1]])
	if suyos.is_empty():
		return []
	var cs := Vector2.ZERO
	var cg := Vector2.ZERO
	for i in range(suyos.size()):
		cs += (suyos[i] as Vector2) / float(suyos.size())
		cg += (guia[i] as Vector2) / float(suyos.size())
	var ds: float = 0.0
	var dg: float = 0.0
	for i in range(suyos.size()):
		ds += (suyos[i] as Vector2).distance_squared_to(cs)
		dg += (guia[i] as Vector2).distance_squared_to(cg)
	var esc: float = sqrt(ds / maxf(dg, 0.0001))
	var res: Array = []
	for l in polis:
		var pts := PackedVector2Array()
		for p in (l as PackedVector2Array):
			pts.append(cs + (p - cg) * esc)
		res.append(pts)
	return res


## Un trozo del trazo por fracciones del recorrido; en un trazo cerrado puede dar la vuelta (`desde` > `hasta`).
static func _trozo_de(pts: PackedVector2Array, desde: float, hasta: float) -> PackedVector2Array:
	if desde <= hasta:
		return TintaViva.trozo(pts, desde, hasta)
	var a: PackedVector2Array = TintaViva.trozo(pts, desde, 1.0)
	a.append_array(TintaViva.trozo(pts, 0.0, hasta))
	return a


func _dibujar_explicacion() -> void:
	if not _trazo_rechazado or _explicacion.is_empty():
		return
	for l in (_explicacion["guia"] as Array):
		draw_polyline(l, Color(_c_acento, 0.22), 2.0, true)                    # la runa entera, muy tenue, donde tocaría
	for t in (_explicacion["tramos"] as Array):
		if String(t["estado"]) != "bien":
			var tr: PackedVector2Array = _trozo_de(_explicacion["base"][int(t["trazo"])], float(t["desde"]), float(t["hasta"]))
			if tr.size() >= 2:
				draw_polyline(tr, COLOR_FLASH_RECHAZO, 5.0, true)                  # además de rojo, más grueso: no depende solo del color
	for f in (_explicacion["faltan"] as Array):
		if int(f[0]) < (_explicacion["guia"] as Array).size():
			var l: PackedVector2Array = _explicacion["guia"][int(f[0])]
			var k: int = int(f[1])
			if k + 1 < l.size():
				TintaViva.punteada(self, PackedVector2Array([l[k], l[k + 1]]), Color(_c_acento, 0.9), 3.0)


## Cada intento a `PlayLog` («libro_rojo_trazo»): qué se esperaba, qué se leyó, si entró, la desviación y la secuencia, para que Pablo diga cuáles fallan.
func _apuntar(aceptado: bool, simbolo: String, lectura: Dictionary) -> void:
	ultimo_intento = {"destino": destino, "espera": familia_esperada(), "aceptado": aceptado, "escrito": simbolo,
		"leido": String(lectura.get("name", "")), "rival": String(lectura.get("second_name", "")),
		"desviacion": lectura.get("desviacion", -1), "secuencia": String(lectura.get("secuencia", "")), "aviso": aviso, "cierre": _cierre}
	PlayLog.event("libro_rojo_trazo", ultimo_intento)


## Lo que ahora hay escrito en el destino: el nombre del elemento (núcleos) o del glifo (hueco).
func _simbolo_en_destino() -> String:
	var c: Grimorio = caster()
	var f: Dictionary = _ficha()
	if c == null or f.is_empty():
		return ""
	if destino == "nucleo":
		return c._gesture_name_of(f["element"])
	if destino == "nucleo2":
		return c._gesture_name_of(f["element2"])
	var i: int = int(destino.substr(6))
	for g in glifos_en_huecos():
		if int(g["i"]) == i:
			return String(g["nombre"])
	return ""


func _siguiente_hueco_libre() -> void:
	if es_destino_hijo():
		var gs: Array = hijo()["glifos"]
		for k in range(Grimorio.huecos_abiertos()):
			if String(gs[k]) == "":
				destino = "hijo_hueco:%d" % k
				return
		return
	for g in glifos_en_huecos():
		if String(g["nombre"]) == "":
			destino = "hueco:%d" % int(g["i"])
			return


## §17.1 · ORDEN DE LOS HUECOS: los glifos de la página pasan al orden de la corona (de arriba en el sentido del reloj). Lo que se lanza lee ese orden (ráfaga, disparador).
func reordenar_por_huecos() -> void:
	var c: Grimorio = caster()
	var f: Dictionary = _ficha()
	if c == null or f.is_empty():
		return
	var comps: Array = f["components"]
	comps.sort_custom(func(a, b) -> bool: return _indice_corona(a["direction"]) < _indice_corona(b["direction"]))
	c.resumen_pagina(c.page)                    # la clave cambió: rehace el Hechizo y guarda la página


static func _indice_corona(dir: Vector2) -> int:
	for i in range(Grimorio.CORONA_ANGULOS.size()):
		if dir.is_equal_approx(Grimorio.dir_corona(i)):
			return i
	return 99


func cambiar_orden(por_huecos: bool) -> void:
	orden_por_huecos = por_huecos
	if por_huecos:
		reordenar_por_huecos()
	queue_redraw()


## Deja la página con un solo sello (quita el segundo y vuelve al libro de antes).
func separar_sellos() -> void:
	var f: Dictionary = _ficha()
	if f.is_empty():
		return
	f["element2"] = Runes.Type.NONE
	f["element2_q"] = 1.0
	Repertoire.libro = _libro_previo if _libro_previo != "avanzado" else "bosque"
	_t_combinar = -1.0
	var c: Grimorio = caster()
	if c != null:
		c.resumen_pagina(c.page)
	if destino == "nucleo2":
		destino = "nucleo"
	queue_redraw()


## §10 · MOVER un glifo de un círculo a otro (anidación): el del hueco elegido pasa al primer hueco libre del otro círculo. El total no cambia.
## Devuelve true si se movió.
func mover_glifo_al_otro_circulo() -> bool:
	var c: Grimorio = caster()
	if c == null or not ver_anidacion:
		return false
	var h: Dictionary = hijo()
	var gs: Array = h["glifos"]
	if destino.begins_with("hueco:"):
		var i: int = int(destino.substr(6))
		var nombre: String = ""
		for g in glifos_en_huecos():
			if int(g["i"]) == i:
				nombre = String(g["nombre"])
		if nombre == "":
			return false
		for k in range(Grimorio.huecos_abiertos()):
			if String(gs[k]) == "":
				c.quitar_glifo_hueco(i)
				gs[k] = nombre
				destino = "hijo_hueco:%d" % k
				_guardar_pagina()
				return true
		return false
	if destino.begins_with("hijo_hueco:"):
		var k2: int = int(destino.substr(11))
		var nombre2: String = String(gs[k2])
		if nombre2 == "":
			return false
		for g in glifos_en_huecos():
			if String(g["nombre"]) == "":
				var antes: String = _foto_pagina()
				c.add_sigil(Grimorio.dir_corona(int(g["i"])), nombre2)
				if _foto_pagina() == antes:
					return false
				gs[k2] = ""
				destino = "hueco:%d" % int(g["i"])
				_guardar_pagina()
				return true
	return false


# ---------------------------------------------------------------------------------------------------------------------
#  Tinta: el símbolo se escribe trazo a trazo
# ---------------------------------------------------------------------------------------------------------------------

## Polilíneas (en [-0,5, 0,5]²) de un símbolo: la GUÍA de `TrazosRectos` (la misma del libro de siempre), centrada en el origen. [] si no tiene trazo.
static func polilineas(nombre: String) -> Array:
	var texto: String = TrazosRectos.texto_guia(nombre, GestureLibrary.ELEMENTS.has(nombre))
	if texto == "":
		texto = "R" if nombre == "linea_x" else ("D" if nombre == "linea_z" else "")
	if texto == "":
		return []
	var salida: Array = []
	for linea in TrazosRectos.guia_polilineas(texto):
		var n := PackedVector2Array()
		for q in (linea as PackedVector2Array):
			n.append(q - Vector2(0.5, 0.5))
		salida.append(n)
	return salida


func _textura_de(nombre: String) -> Texture2D:
	var c: Grimorio = caster()
	if c != null and GestureLibrary.ELEMENTS.has(nombre):
		var tipo: Variant = Grimorio.GESTURE_TO_RUNE.get(nombre)
		var rd: RuneData = c.rune_database.get(tipo) as RuneData if tipo != null else null
		return rd.glyph if rd != null else null
	return Sigils.GLYPHS.get(Sigils.repertorio_de(nombre)) as Texture2D


func _pos_y_radio_de(d: String) -> Array:
	if d == "nucleo" or d == "nucleo2":
		if ver_anidacion:
			return [centro_principal(), radio_anidado() * 0.38]
		var ps: Array = pos_sellos()
		var idx: int = 1 if d == "nucleo2" and ps.size() > 1 else 0
		return [ps[idx], radio_nucleo() * (0.62 if ps.size() > 1 else 1.0)]        # 21/12: 1.0 = el radio del alojamiento (era 0.85 y el símbolo daba un salto al acabar de escribirse)
	if d == "hijo_nucleo":
		return [centro_hijo(), radio_anidado() * 0.38]
	if d.begins_with("hijo_hueco:"):
		return [pos_hueco_anidado(true, int(d.substr(11))), radio_anidado() * 0.16]
	if ver_anidacion:
		return [pos_hueco_anidado(false, int(d.substr(6))), radio_anidado() * 0.16]
	return [pos_hueco(int(d.substr(6))), radio_hueco()]


func _empezar_escritura(simbolo: String) -> void:
	_escritura = {"destino": destino, "simbolo": simbolo, "polis": polilineas(simbolo), "t": 0.0}
	Sfx.play_ui("trazo")


func escribiendo() -> bool:
	return not _escritura.is_empty() or not _vuelos.is_empty()


## ¿Hay algo camino de este destino? Mientras, el hueco no pinta aún su símbolo.
func _volando_a(d: String) -> bool:
	for v in _vuelos:
		if String(v["destino"]) == d:
			return true
	return false


## Un paso de lo que vive con el reloj del libro: la velocidad de la pluma (grosor y sonido), los vuelos, los destellos y la corona que se enciende.
func _avanzar_tinta(delta: float) -> void:
	_reloj += delta
	if _dibujando and delta > 0.0:
		_pluma_vel = lerpf(_pluma_vel, _pluma_pos.distance_to(_pluma_pos_prev) / delta, 0.5)
		_pluma_pos_prev = _pluma_pos
		_pluma = TintaViva.sonar_pluma(self, _pluma, _pluma_vel, delta)
	elif _pluma != null:
		TintaViva.parar_pluma(_pluma)
		_pluma = null
	var c: Grimorio = caster()
	if c != null and c.page != _pagina_tinta:
		_pagina_tinta = c.page                     # otra página: lo que volaba era de la anterior
		_vuelos.clear()
		_destellos.clear()
	for i in range(_vuelos.size() - 1, -1, -1):
		var v: Dictionary = _vuelos[i]
		if _simbolo_actual_de(String(v["destino"])) != String(v["simbolo"]):
			_vuelos.remove_at(i)                   # se borró (o se cambió) mientras iba de camino
			continue
		v["t"] = float(v["t"]) + delta
		if float(v["t"]) >= T_ENDEREZA + T_VIAJE:
			_destellos.append({"destino": v["destino"], "t": 0.0, "perfecto": v["perfecto"]})
			_vuelos.remove_at(i)
	for i in range(_destellos.size() - 1, -1, -1):
		_destellos[i]["t"] = float(_destellos[i]["t"]) + delta
		if float(_destellos[i]["t"]) >= T_DESTELLO:
			_destellos.remove_at(i)
	var llenos: float = 0.0
	if color_de_pagina() != TINTA:
		llenos = float(n_glifos_principal()) / maxf(float(Grimorio.huecos_abiertos()), 1.0)
	_corona = move_toward(_corona, llenos, delta * 2.5)


## El color del elemento de la página (el derivado, si hay dos sellos que reaccionan); TINTA si no tiene sello.
func color_de_pagina() -> Color:
	var c: Grimorio = caster()
	var f: Dictionary = _ficha()
	if c == null or f.is_empty():
		return TINTA
	var rune: RuneData = c.rune_de_ficha(f)["rune"]
	return COLOR_SELLO.get(Objetos.elemento_de(rune), TINTA) if rune != null else TINTA


func _process(delta: float) -> void:
	if not abierto:
		return
	_avanzar_tinta(delta)
	if _cuenta > 0.0:
		_cuenta -= delta
		if _cuenta <= 0.0 and not _dibujando and not _trazos.is_empty() and not _trazo_rechazado:
			cerrar_gesto()
	if _t_rechazo >= 0.0:
		_t_rechazo += delta
		if _t_rechazo >= T_FLASH_RECHAZO:
			_t_rechazo = -1.0
	if not _escritura.is_empty():
		_escritura["t"] = float(_escritura["t"]) + delta
		if float(_escritura["t"]) >= T_ESCRITURA:
			_escritura = {}
	if _t_hueco_nuevo >= 0.0:
		_t_hueco_nuevo += delta
		if _t_hueco_nuevo >= T_HUECO_NUEVO:
			_t_hueco_nuevo = -1.0
	if _t_combinar >= 0.0:
		_t_combinar += delta
		if _t_combinar >= T_COMBINAR + 0.35:
			_t_combinar = -1.0
	_t_practica = fmod(_t_practica + delta, T_PRACTICA + 0.5)
	if _prac_cuenta > 0.0:
		_prac_cuenta -= delta
		if _prac_cuenta <= 0.0 and not _prac_dibujando and not _prac_trazos.is_empty():
			evaluar_practica()
	queue_redraw()


# ---------------------------------------------------------------------------------------------------------------------
#  Ratón
# ---------------------------------------------------------------------------------------------------------------------

func _gui_input(ev: InputEvent) -> void:
	if not abierto:
		return
	if renombrando():
		if ev is InputEventMouseButton and (ev as InputEventMouseButton).pressed:
			terminar_renombrar(true)             # pulsar fuera del campo guarda el nombre (ese clic no hace nada más)
			accept_event()
		return
	if catalogo_abierto:
		_gui_cuaderno(ev)
		return
	if ev is InputEventMouseButton:
		var mb: InputEventMouseButton = ev
		if mb.button_index == MOUSE_BUTTON_LEFT and mb.pressed:
			if _clic(mb.position):
				accept_event()
				return
			# 21/12/2026 (tanda 1): se dibuja en TODA la página izquierda, no solo dentro del círculo guía: empezar un palo por fuera del aro ya no se pierde.
			if not catalogo_abierto and (familia_esperada() != "" or grabando) and pagina_izq().has_point(mb.position):
				if _trazo_rechazado:
					_borrar_trazo()                  # empezar a dibujar tras un rechazo: se corrige desde cero
				if _trazos.is_empty():
					_tintas.clear()
				_dibujando = true
				_trazo = PackedVector2Array([mb.position])
				_pluma_pos = mb.position
				_pluma_pos_prev = mb.position
				_pluma_vel = 0.0
				_tinta = TintaViva.new()
				_tinta.punto(0.0, _reloj)
			accept_event()
		elif mb.button_index == MOUSE_BUTTON_LEFT and not mb.pressed and _dibujando:
			_dibujando = false
			if _trazo.size() >= 2:
				_trazos.append(_trazo)
				if _tinta != null:
					_tinta.levantar()
				_tintas.append(_tinta)
				_trazo = PackedVector2Array()
				if gesto_terminado():
					_cierre = "soltar"
					cerrar_gesto()                   # la espera era para saber si faltaba un trazo: aquí ya no puede faltar
					_cierre = "pausa"
				else:
					_pausa_gesto = _pausa_tras_soltar()
					_cuenta = _pausa_gesto
					Sfx.play_ui("trazo")
			_trazo = PackedVector2Array()
			accept_event()
		elif mb.button_index == MOUSE_BUTTON_RIGHT and mb.pressed:
			_clic_derecho(mb.position)
			accept_event()
	elif ev is InputEventMouseMotion and not _dibujando:
		_raton = (ev as InputEventMouseMotion).position
	elif ev is InputEventMouseMotion and _dibujando:
		var p: Vector2 = (ev as InputEventMouseMotion).position
		_pluma_pos = p
		if _trazo.is_empty() or _trazo[_trazo.size() - 1].distance_to(p) >= MIN_DIST_PUNTO:
			_trazo.append(p)
			if _tinta != null:
				_tinta.punto(_pluma_vel, _reloj)
		accept_event()


## LAS CINTAS (2/12, interfaz tanda 3): en un nivel, el libro de hechizos es la página «Glifos» del libro verde y asoman por arriba las cintas de las demás
## (Misiones, Mapa, Bestiario, Atuendos, Diario; las dibuja y las coloca `MenuPestanas`). Pulsar una cierra el libro SIN lanzar y abre esa página.
## EN COMBATE (2/12, Pablo: «en combate eso no aparece; solo estaría glifos y las chuletas»): sin cintas, y I/J/M no sacan del libro (ver `MenuPestanas._cerrar_libro_nuevo`).
func _con_cintas() -> bool:
	return en_juego() and _menu_paginas() != null and not en_combate()


## ¿Hay enemigos persiguiendo a la jugadora? (`Sensacion3D.enemigos_en_combate`, el mismo criterio que decide si el libro se abre en combate).
func en_combate() -> bool:
	var lz: Node = caster()
	var j: Variant = lz.get("jugador") if lz != null else null
	return j is Node3D and is_instance_valid(j) and not Sensacion3D.enemigos_en_combate(j as Node3D).is_empty()


func _menu_paginas() -> Node:
	var lz: Node = caster()
	return lz.get("menu") as Node if lz != null and lz.get("menu") != null else null


## Las cintas a la escala del libro en pantalla (la lámina mide 1513 px; en el menú, 930).
func _k_cintas() -> float:
	return libro_rect().size.x / MenuPestanas.LIBRO_LAMINA.size.x


func _clic_cinta(p: Vector2) -> bool:
	if not _con_cintas():
		return false
	var b: Rect2 = libro_rect()
	var id: String = MenuPestanas.cinta_en(p, b.get_center().x, b.position.y + 6.0 * _k_cintas(), "glifos", _k_cintas())
	if id == "" or id == "glifos":
		return id == "glifos"
	var menu: Node = _menu_paginas()
	cerrar(false)
	menu.call("abrir", MenuPestanas.indice_de(id))
	return true


## Botones, pestañas y alojamientos. Devuelve true si el clic era de alguno.
func _clic(p: Vector2) -> bool:
	if _clic_cinta(p):
		return true
	for nombre in _botones:
		if (_botones[nombre] as Rect2).has_point(p):
			_pulsar(String(nombre))
			return true
	if not ver_anidacion and _rect_nombre.has_point(p):
		empezar_renombrar()
		return true
	if ver_anidacion:
		return _clic_anidacion(p)
	if _pagina_tiene_dos_sellos():
		var ps: Array = pos_sellos()
		for k in range(ps.size()):
			if p.distance_to(ps[k]) <= radio_nucleo() * 0.62:
				elegir_destino("nucleo" if k == 0 else "nucleo2")
				return true
	elif p.distance_to(centro_conjuro()) <= radio_nucleo():
		elegir_destino("nucleo")
		return true
	if not modo_demo and not _pagina_tiene_dos_sellos() and int(_ficha().get("element", Runes.Type.NONE)) != Runes.Type.NONE and p.distance_to(pos_marca_combinar()) <= radio_conjuro() * 0.09:
		elegir_destino("nucleo2")
		return true
	for g in glifos_en_huecos():
		if p.distance_to(pos_hueco(int(g["i"]))) <= radio_hueco() * 1.15:
			elegir_destino("hueco:%d" % int(g["i"]))
			return true
	return false


func _clic_anidacion(p: Vector2) -> bool:
	var rn: float = radio_anidado() * 0.38
	if p.distance_to(centro_principal()) <= rn:
		elegir_destino("nucleo")
		return true
	if p.distance_to(centro_hijo()) <= rn:
		elegir_destino("hijo_nucleo")
		return true
	if p.distance_to(pos_condicion()) <= 22.0:
		elegir_destino("condicion")
		siguiente_condicion()
		return true
	var rh: float = radio_anidado() * 0.16 * 1.2
	for i in range(Grimorio.huecos_abiertos()):
		if p.distance_to(pos_hueco_anidado(false, i)) <= rh:
			elegir_destino("hueco:%d" % i)
			return true
		if p.distance_to(pos_hueco_anidado(true, i)) <= rh:
			elegir_destino("hijo_hueco:%d" % i)
			return true
	return false


func _clic_derecho(p: Vector2) -> void:
	if pagina_izq().has_point(p):
		_borrar_trazo()
		_cuenta = 0.0
		queue_redraw()
		return
	var c: Grimorio = caster()
	if c == null:
		return
	if ver_anidacion:
		var rh: float = radio_anidado() * 0.16 * 1.2
		for i in range(Grimorio.huecos_abiertos()):
			if p.distance_to(pos_hueco_anidado(false, i)) <= rh:
				c.quitar_glifo_hueco(i)
				queue_redraw()
				return
			if p.distance_to(pos_hueco_anidado(true, i)) <= rh:
				(hijo()["glifos"] as Array)[i] = ""
				_guardar_pagina()
				return
		if p.distance_to(centro_hijo()) <= radio_anidado() * 0.38:
			hijo()["elemento"] = ""
			_guardar_pagina()
		return
	for g in glifos_en_huecos():
		if p.distance_to(pos_hueco(int(g["i"]))) <= radio_hueco() * 1.15:
			c.quitar_glifo_hueco(int(g["i"]))
			queue_redraw()
			return
	if _pagina_tiene_dos_sellos() and (pos_sellos()[1] as Vector2).distance_to(p) <= radio_nucleo() * 0.62:
		separar_sellos()


func _pulsar(nombre: String) -> void:
	var c: Grimorio = caster()
	match nombre:
		"catalogo":
			if catalogo_abierto:
				catalogo_abierto = false
			else:
				abrir_cuaderno("", tab_notas())
		"cerrar_cuaderno":
			catalogo_abierto = false
		"orden":
			cambiar_orden(not orden_por_huecos)
		"anidacion":
			if modo_demo:
				return                           # prototipo que la demo no tiene (ni se lanza)
			ver_anidacion = not ver_anidacion
			elegir_destino("nucleo")
		"vaciar":
			if c != null:
				c.clear_sequence()
				if _pagina_tiene_dos_sellos():
					separar_sellos()
				var f: Dictionary = _ficha()
				f.erase("hijo")
				f.erase("condicion")
				_guardar_pagina()
			elegir_destino("nucleo")
		"separar":
			separar_sellos()
		"mover":
			if not mover_glifo_al_otro_circulo():
				aviso = "Elige un glifo escrito; en el otro círculo tiene que haber un hueco libre"
		"sin_practica":
			practica = ""
		_:
			if nombre.begins_with("pagina:") and c != null:
				ir_a_pagina(int(nombre.substr(7)))
			elif nombre.begins_with("practica:"):
				practicar(nombre.substr(9))
			elif nombre.begins_with("cat:"):
				sel_catalogo = nombre.substr(4)            # elige la ficha (no inscribe ni cierra)
				_prac_trazos.clear()
				prac_resultado = ""
				_t_practica = 0.0
			elif nombre.begins_with("receta:"):
				sel_receta = int(nombre.substr(7))
			elif nombre == "guia_receta":
				poner_guia(sel_receta)
			elif nombre == "sin_guia":
				guia_receta = {}
			elif nombre.begins_with("tabc:"):
				if catalogo_abierto:
					cuaderno_tab = nombre.substr(5)
				else:
					abrir_cuaderno("", nombre.substr(5))
			elif nombre.begins_with("nota:"):
				abrir_cuaderno(nombre.substr(5))
			elif nombre == "practicar_sel" and conocido(sel_catalogo):
				practicar(sel_catalogo)
	queue_redraw()


## Ayuda al dibujo: enseña animado el gesto de `nombre` en la zona de trazado, para practicar. No lo inscribe.
func practicar(nombre: String) -> void:
	practica = nombre
	practica_es_elemento = GestureLibrary.ELEMENTS.has(nombre)
	_t_practica = 0.0
	catalogo_abierto = false
	anotar_reciente(nombre)
	queue_redraw()


# ---------------------------------------------------------------------------------------------------------------------
#  Dibujo
# ---------------------------------------------------------------------------------------------------------------------

func _draw() -> void:
	if not abierto:
		return
	_sobre = _bajo_el_raton()                    # antes de vaciar los botones: las notas se pintan (y se apuntan) después que el esquema que las lee
	_botones.clear()
	_rect_nombre = Rect2()
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.0, 0.0, 0.0, 0.55))
	var b: Rect2 = libro_rect()
	var tex: Texture2D = lamina()
	if tex != null:
		# Sombra suave bajo el libro (la lámina no la trae): capas que se abren hacia abajo y se desvanecen.
		var k: float = b.size.x / LAMINA_TAM.x
		var cuerpo: Rect2 = Rect2(b.position + Vector2(30.0, 20.0) * k, b.size - Vector2(60.0, 30.0) * k)
		for i in range(SOMBRA_CAPAS):
			var abre: float = float(i + 1) * 5.0
			draw_rect(Rect2(cuerpo.position + Vector2(-abre, abre * 0.6 + 6.0), cuerpo.size + Vector2(abre * 2.0, abre * 0.8)), Color(0.0, 0.0, 0.0, 0.07))
		if _con_cintas():
			MenuPestanas.dibujar_cintas(self, b.get_center().x, b.position.y + 6.0 * _k_cintas(), "glifos", _k_cintas())     # 2/12 (tanda 3): las mismas cintas que las páginas del libro
		draw_texture_rect(tex, b, false)
	else:
		# Sin lámina: la tapa de cuero dibujada por código (la 1.ª vuelta).
		draw_rect(b.grow(10.0), CUERO)
		draw_rect(b.grow(10.0), CUERO_CLARO, false, 3.0)
		for esquina in [b.position, Vector2(b.end.x, b.position.y), b.end, Vector2(b.position.x, b.end.y)]:
			draw_circle(esquina, 9.0, BRONCE)
			draw_circle(esquina, 5.0, _c_acento)
		for pag in [pagina_izq(), pagina_der()]:
			draw_rect((pag as Rect2).grow(6.0), PERGAMINO_SOMBRA)
			draw_rect(pag, PERGAMINO)
	_dibujar_pestanas_pagina()
	_dibujar_trazado()
	if ver_anidacion:
		_dibujar_anidacion()
	else:
		_dibujar_conjuro()
	_dibujar_pestana_catalogo()
	_dibujar_botones()
	_dibujar_notas()                         # 5.ª vuelta: las notas del personaje, a la izquierda del libro
	if catalogo_abierto:
		_dibujar_cuaderno()                  # el cuaderno de runas, a doble página encima
	_dibujar_pie_teclas()


func texto_pie() -> String:
	return "%s cierra y lanza · Esc cierra" % Controles.texto_teclas(accion_abrir).get_slice(" / ", 0)


## 22/12/2026 (playtest, primeros minutos: «T cierra el libro Y lanza; nada lo dice»): una línea al pie del libro, fuera de él, con la tecla REAL del libro (la primera: en la Fraga la H la
## captura el Cuaderno). Solo en un nivel; en el laboratorio el libro se abre con L y no lanza.
func _dibujar_pie_teclas() -> void:
	if not en_juego():
		return
	var der: Rect2 = pagina_der()               # bajo la página derecha: en el centro caía encima del hueco «3» del HUD, que asoma por debajo del libro
	_texto(Vector2(der.get_center().x, minf(libro_rect().end.y + 20.0, size.y - 6.0)), texto_pie(), 14, Color(PERGAMINO, 0.85), true, der.size.x)


## Texto centrado (o no) que NUNCA se sale de `ancho_max`: baja el tamaño hasta que cabe (con un suelo de 11 px).
func _texto(pos: Vector2, t: String, tam: int, col: Color = TINTA, centrado: bool = true, ancho_max: float = -1.0) -> void:
	var f: Font = TemaInterfaz.fuente()
	var tam_real: int = tam
	if ancho_max > 0.0:
		while tam_real > 11 and f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, tam_real).x > ancho_max:
			tam_real -= 1
	var ancho: float = f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, tam_real).x
	draw_string(f, pos - Vector2(ancho * 0.5 if centrado else 0.0, 0.0), t, HORIZONTAL_ALIGNMENT_LEFT, ancho_max if ancho_max > 0.0 else -1.0, tam_real, col)


func _doble_contorno(c: Vector2, r: float, col: Color = TINTA, grosor: float = 2.0) -> void:
	draw_arc(c, r, 0.0, TAU, 96, col, grosor, true)
	draw_arc(c, r * 0.93, 0.0, TAU, 96, col, grosor * 0.6, true)


func _boton(nombre: String, r: Rect2, texto: String, activo: bool = false) -> void:
	_botones[nombre] = r
	draw_rect(r, Color(PERGAMINO_SOMBRA, 0.9) if not activo else Color(_c_acento, 0.2))
	draw_rect(r, _c_sel if activo else Color(TINTA, 0.5), false, 1.5)
	_texto(Vector2(r.get_center().x, r.get_center().y + 6.0), texto, 15, TINTA, true, r.size.x - 8.0)


## Las páginas 1/2/3 en la PESTAÑA ROJA del lateral izquierdo de la lámina (sin tapar las esquinas de bronce): una sobre otra.
func _dibujar_pestanas_pagina() -> void:
	var c: Grimorio = caster()
	if c == null:
		return
	var tab: Rect2 = de_lamina(PESTANA_IZQ_LAM)
	var total: int = Repertoire.pages_available(Grimorio.PAGES)
	var alto: float = minf(tab.size.y / float(maxi(total, 1)), 30.0)
	var y0: float = tab.get_center().y - alto * float(total) * 0.5
	var ancho: float = maxf(tab.size.x * 0.9, 26.0)
	for i in range(total):
		var r := Rect2(Vector2(tab.get_center().x - ancho * 0.5, y0 + float(i) * alto), Vector2(ancho, alto - 3.0))
		_boton_pestana("pagina:%d" % i, r, str(i + 1), i == c.page)


## Una pestaña sobre el cuero: tinta clara, sin la caja de pergamino de los botones de prueba.
func _boton_pestana(nombre: String, r: Rect2, texto: String, activo: bool) -> void:
	_botones[nombre] = r
	draw_rect(r, Color(0.98, 0.9, 0.75, 0.30) if activo else Color(0.0, 0.0, 0.0, 0.18))
	if activo:
		draw_rect(r, Color(1.0, 0.92, 0.7, 0.9), false, 1.5)
	_texto(Vector2(r.get_center().x, r.get_center().y + 5.0), texto, 14, Color(1.0, 0.94, 0.82) if activo else Color(1.0, 0.94, 0.82, 0.7), true, r.size.x - 2.0)


func _dibujar_trazado() -> void:
	var l: Rect2 = pagina_izq()
	var z: Dictionary = zona_trazado()
	var cz: Vector2 = z["centro"]
	var rz: float = z["radio"]
	# Una sola guía muy tenue: sin marco grueso.
	draw_arc(cz, rz, 0.0, TAU, 96, TINTA_GUIA, 1.5, true)
	draw_line(cz - Vector2(rz, 0.0), cz + Vector2(rz, 0.0), Color(TINTA_GUIA, 0.10), 1.0)
	draw_line(cz - Vector2(0.0, rz), cz + Vector2(0.0, rz), Color(TINTA_GUIA, 0.10), 1.0)
	var fam: String = familia_esperada()
	var titulo: String = texto_destino() if fam == "" else "%s · dibuja un %s" % [texto_destino(), fam]
	if grabando:
		_dibujar_cartel_grabacion(l)
	else:
		_texto(Vector2(l.get_center().x, l.position.y + 40.0), titulo, 18, TINTA, true, l.size.x - 40.0)
	# AYUDA AL DIBUJO: el gesto de práctica (del catálogo), animado; si no, el del símbolo que ya hay en el destino, tenue.
	var guia: String = ""
	var guia_elem: bool = false
	if grabando:
		pass                                    # grabando no hay guía: se graba como sale de la mano
	elif practica != "":
		guia = practica
		guia_elem = practica_es_elemento
	else:
		var actual: String = _simbolo_actual_de(destino)
		if actual != "":
			guia = Sigils.repertorio_de(actual) if not GestureLibrary.ELEMENTS.has(actual) else actual
			guia_elem = GestureLibrary.ELEMENTS.has(actual)
		elif simbolo_de_guia(destino) != "" and _trazos.is_empty() and not _dibujando:
			# La letra que ella hizo la otra vez, punteada: qué toca aquí y cómo lo escribió.
			for l_g in _trazos_de_guia(destino):
				var pg := PackedVector2Array()
				for q in (l_g as PackedVector2Array):
					pg.append(cz + q * rz * 1.3)
				TintaViva.punteada(self, pg, Color(TINTA, 0.40), 2.2)
	if guia != "":
		var texto_g: String = TrazosRectos.texto_guia(guia, guia_elem)
		if texto_g != "":
			var caja := Rect2(cz - Vector2(rz, rz) * 0.8, Vector2(rz, rz) * 1.6)
			if practica != "":
				_guia_animada(texto_g, caja, clampf(_t_practica / T_PRACTICA, 0.0, 1.0))
				_texto(Vector2(cz.x, cz.y - rz - 6.0), "Practica: %s" % _nombre_simbolo(practica), 14, Color(TINTA, 0.6), true, l.size.x - 40.0)
			else:
				TrazosRectos.dibujar_guia(self, texto_g, caja, Color(TINTA, 0.10), 2.0)
	# La chuleta MÍNIMA: solo los últimos símbolos de la familia esperada que se han escrito o practicado (la referencia completa está en la hoja de catálogo).
	# (5.ª vuelta: la chuleta va en las notas del personaje, fuera del libro; la zona de trazado queda limpia.)
	var col: Color = TINTA_GRABANDO if grabando else (RECHAZO if _trazo_rechazado else TINTA)
	var grosor: float = 3.0
	if _trazo_rechazado and _t_rechazo >= 0.0:
		# 7/12 (gamefeel tanda 2, 3.3): el trazo rechazado nace rojo y algo más grueso y se apaga hasta su color tachado.
		var f: float = clampf(_t_rechazo / maxf(T_FLASH_RECHAZO, 0.01), 0.0, 1.0)
		col = COLOR_FLASH_RECHAZO.lerp(RECHAZO, f * f)
		grosor = lerpf(5.0, 3.0, f)
	# Tanda 2: la tinta fresca nace con un punto del color del libro y se seca a la de siempre.
	var humeda: Color = col if grabando or _trazo_rechazado else col.lerp(_c_acento, 0.55)
	for i in range(_trazos.size()):
		TintaViva.dibujar(self, _trazos[i], _tintas[i] if i < _tintas.size() else null, _reloj, col, humeda, grosor, grosor / 3.0)
	if not _trazo.is_empty() and _dibujando:
		TintaViva.dibujar(self, _trazo, _tinta, _reloj, col, humeda, 3.0)
		draw_line(_trazo[_trazo.size() - 1], _pluma_pos, humeda, 3.0, true)       # hasta la punta: el último punto guardado puede ir 4 px por detrás
	_dibujar_explicacion()
	# 7/12 (gamefeel tanda 2, 3.3): la espera de PAUSA_GESTO antes de reconocer se ve: un aro fino que se cierra en la punta del último trazo.
	if ESPERA_VISIBLE and _cuenta > 0.0 and not _dibujando and not _trazo_rechazado and not _trazos.is_empty():
		var ult: PackedVector2Array = _trazos[_trazos.size() - 1]
		if ult.size() >= 1:
			var avance: float = clampf(1.0 - _cuenta / _pausa_gesto, 0.0, 1.0)
			draw_arc(ult[ult.size() - 1], RADIO_ESPERA, -PI * 0.5, -PI * 0.5 + TAU * avance, 24, Color(TINTA, ALFA_ESPERA), GROSOR_ESPERA, true)
	# El aviso, justo bajo la zona y siempre por encima de los botones de prueba.
	var y_aviso: float = minf(cz.y + rz + 24.0, l.end.y - 56.0)
	if aviso != "":
		_texto(Vector2(l.get_center().x, y_aviso), aviso, 16, RUBI, true, l.size.x - 40.0)
	elif _cuenta > 0.0 and not _trazos.is_empty():
		_texto(Vector2(l.get_center().x, y_aviso), "…", 18)


## El cartel del modo grabación en la página izquierda: qué gesto se graba, cuántas muestras lleva y las teclas.
func _dibujar_cartel_grabacion(l: Rect2) -> void:
	var nombre: String = grab_gesto()
	var runa: String = String((GestureLibrary.BIBLIA.get(nombre, {}) as Dictionary).get("futhark", ""))
	var n: int = _biblioteca().sample_count(nombre)
	var x: float = l.get_center().x
	_texto(Vector2(x, l.position.y + 36.0), "GRABANDO %s %s — %d %s" % [runa, nombre, n, "muestra" if n == 1 else "muestras"], 18, TINTA_GRABANDO, true, l.size.x - 40.0)
	_texto(Vector2(x, l.position.y + 58.0), "← → cambia · Retroceso borra la última · Supr×2 borra todas · G sale", 13, Color(TINTA_GRABANDO, 0.9), true, l.size.x - 40.0)


func _simbolo_actual_de(d: String) -> String:
	var c: Grimorio = caster()
	var f: Dictionary = _ficha()
	if c == null or f.is_empty():
		return ""
	match d:
		"nucleo":
			return c._gesture_name_of(f["element"])
		"nucleo2":
			return c._gesture_name_of(f["element2"])
		"hijo_nucleo":
			return String(hijo().get("elemento", ""))
	if d.begins_with("hijo_hueco:"):
		return String((hijo()["glifos"] as Array)[int(d.substr(11))])
	if d.begins_with("hueco:"):
		var i: int = int(d.substr(6))
		for g in glifos_en_huecos():
			if int(g["i"]) == i:
				return String(g["nombre"])
	return ""


func _nombre_simbolo(n: String) -> String:
	return n.capitalize() if GestureLibrary.ELEMENTS.has(n) else Sigils.nombre_visible(n)


## La guía de un gesto dibujándose (práctica): cada trazo con su punto de inicio y la punta que avanza.
func _guia_animada(texto: String, caja: Rect2, k: float) -> void:
	var lado: float = minf(caja.size.x, caja.size.y) * 0.78
	var origen: Vector2 = caja.get_center() - Vector2(lado, lado) * 0.5
	var lineas: Array = TrazosRectos.guia_polilineas(texto)
	var total: float = 0.0
	for linea in lineas:
		for j in range(1, (linea as PackedVector2Array).size()):
			total += (linea[j] - linea[j - 1]).length()
	var hasta: float = total * k
	TrazosRectos.dibujar_guia(self, texto, caja, Color(TINTA, 0.10), 2.0)
	for linea in lineas:
		var l: PackedVector2Array = linea
		var pts := PackedVector2Array([origen + l[0] * lado])
		draw_circle(pts[0], 4.0, Color(_c_acento, 0.6))
		for j in range(1, l.size()):
			if hasta <= 0.0:
				break
			var seg: float = (l[j] - l[j - 1]).length()
			pts.append(origen + l[j - 1].lerp(l[j], clampf(hasta / seg, 0.0, 1.0)) * lado)
			hasta -= seg
		if pts.size() >= 2:
			draw_polyline(pts, Color(_c_acento, 0.55), 3.0, true)
			draw_circle(pts[pts.size() - 1], 4.5, Color(_c_acento, 0.8))
		if hasta <= 0.0:
			break


## Los recientes de la familia `fam` (como mucho 4), en pequeño; si no hay ninguno, un recordatorio de dónde está la hoja de catálogo.
func _dibujar_recientes(fam: String, caja: Rect2) -> void:
	var lista: Array = []
	for id in recientes:
		if (fam == "sello") == FAMILIA_SELLOS.has(String(id)) and TrazosRectos.texto_guia(String(id), fam == "sello") != "":
			lista.append(String(id))
	if lista.is_empty():
		_texto(Vector2(caja.get_center().x, caja.get_center().y + 5.0), "Todas las runas: catálogo (cierre derecho)", 12, Color(TINTA, 0.40), true, caja.size.x)
		return
	var paso: float = minf(caja.size.x / 4.0, 52.0)
	var x0: float = caja.get_center().x - paso * float(lista.size()) * 0.5
	for k in range(lista.size()):
		var celda := Rect2(Vector2(x0 + paso * float(k), caja.position.y), Vector2(paso, caja.size.y))
		TrazosRectos.dibujar_guia(self, TrazosRectos.texto_guia(String(lista[k]), fam == "sello"), celda, Color(TINTA, 0.40), 1.3)


func _dibujar_chuleta(fam: String, caja: Rect2) -> void:
	var lista: PackedStringArray = Repertoire.active_elements() if fam == "sello" else Repertoire.active_sigils()
	var n: int = 0
	for nombre in lista:
		if TrazosRectos.texto_guia(nombre, fam == "sello") != "":
			n += 1
	if n == 0:
		return
	var paso: float = minf(caja.size.x / float(n), 44.0)
	var x0: float = caja.get_center().x - paso * float(n) * 0.5
	var k: int = 0
	for nombre in lista:
		var t: String = TrazosRectos.texto_guia(nombre, fam == "sello")
		if t == "":
			continue
		TrazosRectos.dibujar_guia(self, t, Rect2(Vector2(x0 + paso * float(k), caja.position.y), Vector2(paso, caja.size.y)), Color(TINTA, 0.35), 1.2)
		k += 1


func _dibujar_conjuro() -> void:
	var c: Grimorio = caster()
	if c == null:
		return
	var r: Rect2 = pagina_der()
	var cc: Vector2 = centro_conjuro()
	var rc: float = radio_conjuro()
	# Cabecera: el nombre del hechizo (H16).
	var nombre: String = String(c.call("nombre_pagina", c.page)) if c.has_method("nombre_pagina") else ""
	if renombrando():
		_texto(Vector2(r.get_center().x, r.position.y + 72.0), "Enter: guardar · Esc: cancelar · vacío: nombre automático", 11, Color(TINTA, 0.6), true, r.size.x - 40.0)
	else:
		_texto(Vector2(r.get_center().x, r.position.y + 44.0), nombre if nombre != "" else "Página %d vacía" % (c.page + 1), 22, TINTA, true, r.size.x - 60.0)
		if nombre != "":
			# 12/12: el nombre se pulsa para cambiarlo. Un lápiz pequeño a su derecha lo dice; si el nombre es de la jugadora, el lápiz va en el color del libro.
			var ancho_n: float = minf(TemaInterfaz.fuente().get_string_size(nombre, HORIZONTAL_ALIGNMENT_LEFT, -1, 22).x, r.size.x - 60.0)
			_rect_nombre = Rect2(Vector2(r.get_center().x - ancho_n * 0.5 - 10.0, r.position.y + 18.0), Vector2(ancho_n + 44.0, 36.0))
			var lp: Vector2 = Vector2(r.get_center().x + ancho_n * 0.5 + 12.0, r.position.y + 42.0)
			var col_l: Color = _c_sel if c.nombre_es_propio(c.page) else Color(TINTA, 0.45)
			draw_line(lp, lp + Vector2(11.0, -11.0), col_l, 2.4, true)
			draw_line(lp + Vector2(-3.0, 3.0), lp, col_l, 1.2, true)
			draw_line(lp + Vector2(-4.0, 6.0), lp + Vector2(8.0, 6.0), Color(col_l, col_l.a * 0.6), 1.0)
	# El doble contorno: una manifestación. Pulso al acabar de combinar.
	var pulso: float = 0.0
	if _t_combinar >= T_COMBINAR:
		pulso = 1.0 - clampf((_t_combinar - T_COMBINAR) / 0.35, 0.0, 1.0)
	_doble_contorno(cc, rc, Color(TINTA.lerp(_c_acento, pulso), 1.0), 2.0 + 2.0 * pulso)
	if _corona > 0.001:
		# Tanda 2: el contorno se enciende con el color del elemento, un trozo por hueco lleno.
		var col_p: Color = color_de_pagina()
		draw_arc(cc, rc * 0.965, -PI * 0.5, -PI * 0.5 + TAU * _corona, 96, Color(col_p, 0.30), rc * 0.075, true)
		draw_arc(cc, rc, -PI * 0.5, -PI * 0.5 + TAU * _corona, 96, col_p, 2.6, true)
	# Los huecos de la corona (los abiertos).
	for g in glifos_en_huecos():
		var i: int = int(g["i"])
		_hueco(pos_hueco(i), radio_hueco(), "hueco:%d" % i, String(g["nombre"]))
		if orden_por_huecos:
			_texto(pos_hueco(i) + Vector2(radio_hueco() * 0.95, -radio_hueco() * 0.75), str(i + 1), 12, Color(TINTA, 0.55))
	if _t_hueco_nuevo >= 0.0 and Grimorio.huecos_abiertos() > 0:
		var kh: float = _t_hueco_nuevo / T_HUECO_NUEVO          # un latido: el aro de oro se abre y se apaga
		var ph: Vector2 = pos_hueco(Grimorio.huecos_abiertos() - 1)
		draw_circle(ph, radio_hueco(), Color(HuecoGrimorio.ORO_CLARO, 0.75 * sin(kh * PI)))
		draw_arc(ph, radio_hueco() * lerpf(1.0, 1.9, ease(kh, 0.5)), 0.0, TAU, 48, Color(HuecoGrimorio.ORO, 1.0 - kh), 4.0, true)
	# El núcleo: uno o dos alojamientos de sello.
	var f: Dictionary = _ficha()
	var ps: Array = pos_sellos()
	if ps.size() == 1:
		var e1: String = c._gesture_name_of(f["element"]) if not f.is_empty() else ""
		_alojamiento(cc, radio_nucleo(), "nucleo", e1)
		if e1 != "" and not modo_demo:
			# La marca para combinar un segundo sello (estructura B).
			var mc: Vector2 = pos_marca_combinar()
			var selc: bool = destino == "nucleo2"
			draw_circle(mc, rc * 0.075, PERGAMINO)
			draw_arc(mc, rc * 0.075, 0.0, TAU, 32, _c_sel if selc else Color(TINTA, 0.6), 1.6, true)
			draw_line(mc - Vector2(rc * 0.04, 0.0), mc + Vector2(rc * 0.04, 0.0), Color(TINTA, 0.7), 1.6)
			draw_line(mc - Vector2(0.0, rc * 0.04), mc + Vector2(0.0, rc * 0.04), Color(TINTA, 0.7), 1.6)
	else:
		# Estructura B: dos alojamientos en el MISMO contorno y una conexión interior sencilla.
		var rn: float = radio_nucleo() * 0.62
		draw_line(ps[0] + Vector2(rn, 0.0), ps[1] - Vector2(rn, 0.0), TINTA, 1.6)
		for k in range(2):
			var dk: String = "nucleo" if k == 0 else "nucleo2"
			var ek: String = c._gesture_name_of(f["element"] if k == 0 else f["element2"]) if not f.is_empty() else ""
			_alojamiento(ps[k], rn, dk, ek)
		var par: Dictionary = c.rune_de_ficha(f) if not f.is_empty() else {}
		if String(par.get("estado", "")) == CombosSellos.SE_ANULAN:
			var rx: float = rc * 0.18
			draw_line(cc + Vector2(-rx, -rx), cc + Vector2(rx, rx), RUBI, 3.0, true)       # se anulan: la cruz, como en el HUD
			draw_line(cc + Vector2(-rx, rx), cc + Vector2(rx, -rx), RUBI, 3.0, true)
		if String(par.get("nombre", "")) != "":
			_texto(Vector2(cc.x, cc.y + radio_nucleo() + 26.0), String(par["nombre"]), 16, Color(TINTA, 0.8))
	_dibujar_escritura()
	_dibujar_vuelos()
	if ESQUEMA:
		_dibujar_esquema(r, cc.y + rc)
	else:
		_dibujar_coste(Vector2(r.get_center().x, cc.y + rc + 40.0), r.size.x * 0.55)


func _hueco(p: Vector2, radio: float, d: String, nombre: String) -> void:
	var sel: bool = destino == d
	draw_circle(p, radio, Color(PERGAMINO_SOMBRA, 0.35))
	_encender(p, radio, d, nombre, color_de_pagina())
	draw_arc(p, radio, 0.0, TAU, 48, _c_sel if sel else Color(TINTA, 0.45), 2.5 if sel else 1.2, true)
	if sel:
		draw_arc(p, radio * 1.18, 0.0, TAU, 48, Color(_c_sel, 0.5), 1.2, true)       # doble borde: no depende solo del color
	if nombre != "":
		_simbolo(nombre, p, radio * 0.62, d)
	else:
		_dibujar_guia_en(d, p, radio * 0.62)


func _alojamiento(p: Vector2, radio: float, d: String, nombre: String) -> void:
	var sel: bool = destino == d
	draw_circle(p, radio, Color(PERGAMINO_SOMBRA, 0.4))
	_encender(p, radio, d, nombre, COLOR_SELLO.get(nombre, TINTA))
	draw_arc(p, radio, 0.0, TAU, 64, _c_sel if sel else TINTA, 2.5 if sel else 1.6, true)
	if sel:
		draw_arc(p, radio * 1.1, 0.0, TAU, 64, Color(_c_sel, 0.5), 1.2, true)
	if nombre != "":
		_simbolo(nombre, p, radio * 0.62, d)
	else:
		_dibujar_guia_en(d, p, radio * 0.62)


## Un símbolo ya escrito (o escribiéndose): mientras la tinta lo escribe, sus trazos a medias; después, la runa de la lámina.
func _simbolo(nombre: String, p: Vector2, radio: float, d: String) -> void:
	if not _escritura.is_empty() and String(_escritura["destino"]) == d:
		return                                   # lo pinta `_dibujar_escritura`
	if _volando_a(d):
		return                                   # lo pinta `_dibujar_vuelos`
	var letra: Array = _letra_de(d, nombre)
	if not letra.is_empty():
		for l in letra:
			var pl := PackedVector2Array()
			for q in (l as PackedVector2Array):
				pl.append(p + q * _lado_letra(radio))
			draw_polyline(pl, TINTA, clampf(radio * 0.16, 2.2, 5.0), true)
		return
	var tex: Texture2D = _textura_de(nombre)
	if tex != null:
		var lado := Vector2.ONE * radio * 2.0
		draw_texture_rect(tex, Rect2(p - lado * 0.5, lado), false, TINTA)
		return
	for poli in polilineas(nombre):
		var pts := PackedVector2Array()
		for q in poli:
			pts.append(p + (q as Vector2) * radio * 1.6)
		draw_polyline(pts, TINTA, 3.0, true)


## Lado (px) de la letra de la jugadora en un hueco cuyo símbolo tiene este radio (algo menos que la runa de imprenta: los trazos llegan hasta el borde de su caja).
func _lado_letra(radio: float) -> float:
	return radio * 1.7


## Un hueco escrito se enciende con el color del elemento (fondo suave y aro), y destella al llegar su trazo. Un trazo clavado lleva además unos rayos cortos.
func _encender(p: Vector2, radio: float, d: String, nombre: String, col: Color) -> void:
	if nombre == "" or col == TINTA or _volando_a(d):
		return
	draw_circle(p, radio * 0.97, Color(col, 0.16))
	draw_arc(p, radio * 0.90, 0.0, TAU, 48, Color(col, 0.75), 2.0, true)
	for e in _destellos:
		if String(e["destino"]) != d:
			continue
		var k: float = clampf(float(e["t"]) / T_DESTELLO, 0.0, 1.0)
		var sale: float = 1.0 - (1.0 - k) * (1.0 - k)
		draw_circle(p, radio, Color(col, 0.45 * (1.0 - k)))
		draw_arc(p, radio * lerpf(1.0, 1.7, sale), 0.0, TAU, 48, Color(col, 0.9 * (1.0 - k)), lerpf(4.0, 1.0, k), true)
		if bool(e["perfecto"]):
			for r in range(8):
				var u: Vector2 = Vector2.RIGHT.rotated(TAU * (float(r) + 0.5) / 8.0)
				draw_line(p + u * radio * lerpf(1.15, 1.75, sale), p + u * radio * lerpf(1.35, 2.05, sale), Color(col.lightened(0.15), 1.0 - k), 2.4, true)


func _dibujar_vuelos() -> void:
	for v in _vuelos:
		var pr: Array = _pos_y_radio_de(String(v["destino"]))
		var lado: float = _lado_letra(float(pr[1]) * 0.62)
		var t: float = float(v["t"])
		var ke: float = smoothstep(0.0, 1.0, clampf(t / maxf(T_ENDEREZA, 0.01), 0.0, 1.0))
		var kv: float = clampf((t - T_ENDEREZA) / maxf(T_VIAJE, 0.01), 0.0, 1.0)
		kv = kv * kv * (3.0 - 2.0 * kv)
		var col: Color = COLOR_SELLO.get(String(v["simbolo"]), color_de_pagina())
		for i in range((v["de"] as Array).size()):
			var de: PackedVector2Array = v["de"][i]
			var en: PackedVector2Array = v["letra_px"][i]
			var fin: PackedVector2Array = v["letra"][i]
			var pts := PackedVector2Array()
			for k in range(de.size()):
				pts.append(de[k].lerp(en[k], ke).lerp((pr[0] as Vector2) + fin[k] * lado, kv))
			draw_polyline(pts, Color(col, 0.35 * sin(PI * clampf(t / (T_ENDEREZA + T_VIAJE), 0.0, 1.0))), 9.0, true)
			draw_polyline(pts, TINTA_HUMEDA.lerp(col, 0.35 * ke), lerpf(3.4, 2.6, kv), true)


func _dibujar_escritura() -> void:
	if _escritura.is_empty():
		return
	var pr: Array = _pos_y_radio_de(String(_escritura["destino"]))
	var p: Vector2 = pr[0]
	var radio: float = float(pr[1]) * 0.62
	var polis: Array = _escritura["polis"]
	var k: float = clampf(float(_escritura["t"]) / T_ESCRITURA, 0.0, 1.0)
	if polis.is_empty():
		var tex: Texture2D = _textura_de(String(_escritura["simbolo"]))
		if tex != null:
			var lado := Vector2.ONE * radio * 2.0
			draw_texture_rect(tex, Rect2(p - lado * 0.5, lado), false, Color(TINTA, k))
		return
	var total: float = 0.0
	for poli in polis:
		for j in range(1, (poli as PackedVector2Array).size()):
			total += (poli[j] - poli[j - 1]).length()
	var hasta: float = total * k
	var punta: Vector2 = p
	for poli in polis:
		var pts := PackedVector2Array([p + (poli[0] as Vector2) * radio * 1.6])
		for j in range(1, (poli as PackedVector2Array).size()):
			var seg: float = (poli[j] - poli[j - 1]).length()
			if hasta <= 0.0:
				break
			var q: Vector2 = poli[j - 1].lerp(poli[j], clampf(hasta / seg, 0.0, 1.0))
			pts.append(p + q * radio * 1.6)
			punta = pts[pts.size() - 1]
			hasta -= seg
		if pts.size() >= 2:
			draw_polyline(pts, TINTA_HUMEDA, 3.4, true)
		if hasta <= 0.0:
			break
	if k < 1.0:
		draw_circle(punta, 4.0, TINTA_HUMEDA)     # la punta de tinta: una pequeña acumulación oscura que avanza


# ---------------------------------------------------------------------------------------------------------------------
#  Tanda 3 (21/12/2026): ver qué hace mientras se escribe
# ---------------------------------------------------------------------------------------------------------------------

## QUÉ CAMBIARÍA, sin tocar la página. `clave`: «nota:<runa>» = la página con esa runa escrita en el destino (o en el primer hueco libre); «hueco:<i>» = lo que pone el glifo que ya hay ahí
## (la página sin él → con él). {base, h: Hechizo, r_base, r: casillas, nuevas, perdidas, tinta_base, tinta, texto, titulo}; {aviso, titulo} si el libro no lo admitiría; {} si no hay nada
## que enseñar. Es una consulta: el gesto se sigue dibujando.
func vista_previa(clave: String) -> Dictionary:
	var c: Grimorio = caster()
	var f: Dictionary = _ficha()
	if c == null or f.is_empty() or ver_anidacion or clave == "":
		return {}
	var k: String = "%s|%s|%d|%s|%s" % [clave, destino, c.page, _foto_pagina(), str(orden_por_huecos)]
	if k == _vp_clave:
		return _vp
	_vp_clave = k
	_vp = _calcular_vista_previa(c, f, clave)
	return _vp


func _calcular_vista_previa(c: Grimorio, f: Dictionary, clave: String) -> Dictionary:
	var con: Dictionary = {"element": f["element"], "element_q": f.get("element_q", 1.0), "element2": f.get("element2", Runes.Type.NONE), "element2_q": f.get("element2_q", 1.0),
		"origen_explicito": f.get("origen_explicito", false), "components": (f["components"] as Array).duplicate(true)}
	var sin: Dictionary = con.duplicate(true)
	var titulo: String = ""
	if clave.begins_with("nota:"):
		var id: String = clave.substr(5)
		if not conocido(id):
			return {}
		titulo = "Con «%s»" % verbo_de(id)
		if GestureLibrary.ELEMENTS.has(id):
			if destino != "nucleo" or _pagina_tiene_dos_sellos():
				return {}
			con["element"] = Grimorio.GESTURE_TO_RUNE.get(id, Runes.Type.NONE)
		else:
			var glifo: String = String({"haz": "linea_x", "muro": "linea_z"}.get(id, id))
			var hueco: int = _hueco_para_probar()
			if hueco < 0:
				return {"titulo": titulo, "aviso": "la página está llena"}
			for comp in (con["components"] as Array):
				for s in (comp["sigils"] as Array):
					if Sigils.formas_chocan(String(s), glifo):          # 22/12/2026: «una sola forma por hechizo» (tabla de categorías), no solo haz contra muro
						return {"titulo": titulo, "aviso": Sigils.AVISO_LINEAS_SIN_MEZCLA}
			(con["components"] as Array).append({"direction": Grimorio.dir_corona(hueco), "sigils": [glifo], "quality": [1.0]})
			if orden_por_huecos:
				(con["components"] as Array).sort_custom(func(a, b) -> bool: return _indice_corona(a["direction"]) < _indice_corona(b["direction"]))
	elif clave.begins_with("hueco:"):
		var dir: Variant = null
		for g in glifos_en_huecos():
			if int(g["i"]) == int(clave.substr(6)) and g.has("dir"):
				dir = g["dir"]
				titulo = "«%s» pone" % verbo_de(Sigils.repertorio_de(String(g["nombre"])) if not String(g["nombre"]).begins_with("linea_") else ("haz" if String(g["nombre"]) == "linea_x" else "muro"))
		if dir == null:
			return {}
		sin["components"] = (sin["components"] as Array).filter(func(comp: Variant) -> bool: return not (comp["direction"] as Vector2).is_equal_approx(dir))
	else:
		return {}
	var a: Dictionary = _hechizo_de(c, sin)
	var b: Dictionary = _hechizo_de(c, con)
	if b["h"] == null:
		return {}
	var h: Hechizo = b["h"]
	var base: Hechizo = a["h"]
	var r: Dictionary = Casillas.calcular(h)
	var r_base: Dictionary = Casillas.calcular(base)
	var frases: PackedStringArray = PackedStringArray()
	for x in String(r["nota"]).split(" · ", false):            # lo que el esquema no puede dibujar y este glifo trae («rebota 1 vez», «persigue») va lo primero
		if not String(r_base["nota"]).split(" · ", false).has(x):
			frases.append(x)
	if base != null and not h.toque and int(con["element"]) == int(sin["element"]):
		# Como en el resumen del Grimorio: el toque básico no es «el hechizo sin el glifo»; se compara con la receta base.
		var desde: Hechizo = Lanzador3D.Receta3D.new(Vector2.RIGHT).hechizo(b["rune"]) if base.toque else base
		for x in Hechizo.frases_cambio(h.diferencia(desde)):
			# Las que no tienen frase propia salen como «campo: 0 → 1,74»: eso es para el registro, no para la jugadora.
			if not bool(x["numerico"]) and not String(x["texto"]).contains(": "):
				frases.append(String(x["texto"]).replace("+1 m de", "+1 casilla de").replace(" m de", " casillas de"))
	return {"titulo": titulo, "h": h, "base": base, "r": r, "r_base": r_base, "nuevas": Casillas.nuevas(r, r_base), "perdidas": Casillas.nuevas(r_base, r),
		"tinta": b["tinta"], "tinta_base": a["tinta"], "texto": " · ".join(frases), "color": COLOR_SELLO.get(Objetos.elemento_de(b["rune"]), TINTA) if b["rune"] != null else TINTA}


func _hechizo_de(c: Grimorio, ficha: Dictionary) -> Dictionary:
	var rune: RuneData = c.rune_de_ficha(ficha)["rune"]
	var t: Tinta = c.get("tinta") as Tinta
	var h: Hechizo = Lanzador3D.receta_de_ficha(ficha, rune, t)["hechizo"]
	return {"h": h, "rune": rune, "tinta": Lanzador3D.tinta_prevista(h, rune, t) if h != null and rune != null else 0.0}


## El hueco en que caería un glifo nuevo: el del destino si está libre; si no, el primero libre; -1 si no queda ninguno.
func _hueco_para_probar() -> int:
	var primero: int = -1
	for g in glifos_en_huecos():
		if String(g["nombre"]) == "":
			if destino == "hueco:%d" % int(g["i"]):
				return int(g["i"])
			if primero < 0:
				primero = int(g["i"])
	return primero


## Lo que hay bajo el ratón que tenga vista previa: una nota de la izquierda o un hueco escrito.
func _bajo_el_raton() -> String:
	if _dibujando or catalogo_abierto or grabando or renombrando():
		return ""
	for b in _botones:
		if String(b).begins_with("nota:") and (_botones[b] as Rect2).has_point(_raton):
			return String(b)
	for g in glifos_en_huecos():
		if String(g["nombre"]) != "" and _raton.distance_to(pos_hueco(int(g["i"]))) <= radio_hueco() * 1.15:
			return "hueco:%d" % int(g["i"])
	return ""


## El esquema de la página, con las casillas que acaba de poner lo último escrito. Solo se rehace al cambiar la página.
func _casillas_de_pagina(res: Dictionary) -> Dictionary:
	var c: Grimorio = caster()
	var clave: String = String(res.get("clave", ""))
	if String(_cas.get("clave", "?")) != clave or int(_cas.get("pagina", -1)) != c.page:
		var r: Dictionary = Casillas.calcular(res.get("hechizo") as Hechizo)
		var nuevas: Dictionary = Casillas.nuevas(r, _cas["r"]) if int(_cas.get("pagina", -1)) == c.page else {}
		_cas = {"clave": clave, "pagina": c.page, "r": r, "nuevas": nuevas, "t": _reloj}
	return _cas


## Bajo la rueda: a la izquierda, las casillas que toca el hechizo vistas desde arriba; a la derecha, la tinta y lo que hace en palabras. Con el ratón sobre una nota o sobre un hueco
## escrito enseña ESE cambio (marco grueso = casillas que pone; raya = las que dejaría de tocar).
func _dibujar_esquema(r: Rect2, y_rueda: float) -> void:
	var c: Grimorio = caster()
	var res: Dictionary = c.resumen_pagina(c.page)
	var prev: Dictionary = vista_previa(_sobre)
	var con_prev: bool = prev.has("r")
	if res.is_empty() or (bool(res.get("vacia", true)) and prev.is_empty()):
		return
	var cas: Dictionary = _casillas_de_pagina(res)
	var y0: float = y_rueda + 14.0
	var caja := Rect2(Vector2(r.position.x + 22.0, y0), Vector2((r.size.x - 44.0) * 0.54, r.end.y - 34.0 - y0))
	var ver: Dictionary = prev["r"] if con_prev else cas["r"]
	var late: float = 0.5 + 0.5 * sin(_reloj * 7.0)
	if not (ver["golpe"] as Dictionary).is_empty():
		var resaltar: Dictionary = {}
		if con_prev:
			resaltar = prev["nuevas"]
		elif _reloj - float(cas["t"]) < T_NUEVAS:
			resaltar = cas["nuevas"]
		var lejos: Vector2i = Casillas.extension(ver)
		var filas: int = 7 if lejos.y >= 3 else 5
		Casillas.dibujar(self, caja, ver, prev["color"] if con_prev else color_de_pagina(), TINTA, resaltar, late, prev["perdidas"] if con_prev else {}, filas, clampi(lejos.x + 3, 10, 14))
	var x: float = caja.end.x + 12.0
	var ancho: float = r.end.x - 22.0 - x
	_dibujar_coste(Vector2(x + ancho * 0.5, y0 + 4.0), ancho, float(prev["tinta"]) if con_prev else -1.0)
	var lineas: PackedStringArray = PackedStringArray()
	if not prev.is_empty():
		lineas.append(String(prev["titulo"]) + (":" if con_prev and String(prev["texto"]) != "" else ""))
		if prev.has("aviso"):
			lineas.append(String(prev["aviso"]))
		elif String(prev["texto"]) != "":
			lineas.append_array(String(prev["texto"]).split(" · ").slice(0, 2))
		elif String(prev["r"]["nota"]) != "":
			lineas.append(String(prev["r"]["nota"]))
	elif String(ver["nota"]) != "":
		lineas.append_array(String(ver["nota"]).split(" · ").slice(0, 3))
	var y: float = y0 + 52.0
	for l in lineas:
		if y > caja.end.y + 6.0:
			break
		_texto(Vector2(x, y), l, 13, TINTA if y < y0 + 60.0 and not prev.is_empty() else Color(TINTA, 0.8), false, ancho)
		y += 16.0


## EL HECHIZO SALE DEL LIBRO Y VA A LA MANO al cerrar: el sello y los glifos, con la letra de la jugadora. No pausa ni bloquea; una página sin sello no manda nada.
func _mandar_runa_a_la_mano() -> void:
	var f: Dictionary = _ficha()
	var lz: Grimorio = caster()
	if f.is_empty() or lz == null or get_parent() == null or ver_anidacion or color_de_pagina() == TINTA:
		return
	var cc: Vector2 = centro_conjuro()
	var piezas: Array = []
	var destinos: Array = ["nucleo", "nucleo2"] if _pagina_tiene_dos_sellos() else ["nucleo"]
	for g in glifos_en_huecos():
		destinos.append("hueco:%d" % int(g["i"]))
	for d in destinos:
		var s: String = _simbolo_actual_de(String(d))
		if s == "":
			continue
		var pr: Array = _pos_y_radio_de(String(d))
		piezas.append({"pos": (pr[0] as Vector2) - cc, "radio": float(pr[1]) * 0.62, "trazos": _letra_de(String(d), s), "tex": _textura_de(s)})
	var vieja: Node = get_parent().get_node_or_null("RunaALaMano")
	if vieja != null:
		vieja.free()
	var v: Control = RunaALaMano.new()
	v.name = "RunaALaMano"
	v.lanzador = lz
	v.piezas = piezas
	v.desde = cc
	v.color = color_de_pagina()
	get_parent().add_child(v)


## `previsto` ≥ 0: la tinta que costaría con lo que se está mirando (tanda 3): se pinta el tramo de más y el texto pasa a «tinta 8 → 18».
func _dibujar_coste(centro: Vector2, ancho: float, previsto: float = -1.0) -> void:
	var c: Grimorio = caster()
	if c == null:
		return
	var res: Dictionary = c.resumen_pagina(c.page)
	if res.is_empty() or (bool(res.get("vacia", true)) and previsto < 0.0):
		return
	var coste: float = float(res.get("tinta_prevista", 0.0))
	var t: Tinta = c.get("tinta") as Tinta
	var hay: float = t.actual if t != null else Tinta.MAXIMA_INICIAL
	var tope: float = maxf(Tinta.MAXIMA_INICIAL, hay)
	var r := Rect2(centro - Vector2(ancho * 0.5, 0.0), Vector2(ancho, 10.0))
	draw_rect(r, Color(TINTA, 0.10))
	draw_rect(Rect2(r.position, Vector2(ancho * clampf(coste / tope, 0.0, 1.0), r.size.y)), Color(RUBI, 0.75) if coste > hay else Color(TINTA, 0.65))
	draw_line(Vector2(r.position.x + ancho * clampf(hay / tope, 0.0, 1.0), r.position.y - 3.0), Vector2(r.position.x + ancho * clampf(hay / tope, 0.0, 1.0), r.end.y + 3.0), _c_acento, 2.0)
	if previsto >= 0.0 and int(ceil(previsto)) != int(ceil(coste)):
		var xa: float = r.position.x + ancho * clampf(minf(coste, previsto) / tope, 0.0, 1.0)
		var xb: float = r.position.x + ancho * clampf(maxf(coste, previsto) / tope, 0.0, 1.0)
		draw_rect(Rect2(Vector2(xa, r.position.y), Vector2(xb - xa, r.size.y)), Color(RUBI if previsto > hay else _c_acento, 0.55))
		_texto(Vector2(centro.x, r.end.y + 20.0), "tinta %d → %d de %d" % [int(ceil(coste)), int(ceil(previsto)), int(hay)], 14, RUBI if previsto > hay else TINTA, true, ancho)
		return
	_texto(Vector2(centro.x, r.end.y + 20.0), "tinta %d de %d" % [int(ceil(coste)), int(hay)], 14, Color(TINTA, 0.8), true, ancho)


## El catálogo se abre con el CIERRE del lateral derecho de la lámina. La capacidad se ve siempre, en pequeño, al pie de la página derecha.
## LAS NOTAS DEL PERSONAJE, a la izquierda del libro: tres hojas apiladas (Sellos · Unión · Glifos) y delante la del destino elegido.
func _dibujar_notas() -> void:
	var r: Rect2 = notas_rect()
	if r.size.x < 80.0:
		return
	actualizar_candidatos()
	var tabs: Array = hojas_notas()
	var delante: String = tab_notas()
	# Las hojas de detrás asoman arriba con su pestaña (clic = abre el cuaderno por esa pestaña). Las hojas llevan el aspecto de las páginas del libro (`_hoja`).
	var k: int = 0
	for t in tabs:
		if String(t[0]) == delante:
			continue
		var hoja := Rect2(r.position + Vector2(6.0 + float(k) * 14.0, float(k) * 30.0), Vector2(r.size.x - 20.0, 60.0))
		_hoja(hoja, Color(0.86, 0.80, 0.68))
		_texto(Vector2(hoja.position.x + 20.0, hoja.position.y + 24.0), String(t[1]), 15, Color(TINTA, 0.75), false, hoja.size.x - 40.0)
		_botones["tabc:%s" % String(t[0])] = Rect2(hoja.position, Vector2(hoja.size.x, 28.0))
		k += 1
	# La hoja de delante: tapa a las de detrás (su sombra recortada con su propio borde irregular).
	var f := Rect2(r.position + Vector2(0.0, 62.0), r.size - Vector2(0.0, 62.0))
	_hoja(Rect2(f.position + Vector2(3.0, 4.0), f.size), Color(0.0, 0.0, 0.0, 0.30))
	_hoja(f)
	var titulo: String = {"sellos": "Sellos", "union": "Unión", "glifos": "Glifos"}[delante]
	var x_in: float = f.position.x + 22.0
	_texto(Vector2(f.get_center().x, f.position.y + 42.0), titulo, 24, TINTA, true, f.size.x - 50.0)
	draw_line(Vector2(x_in, f.position.y + 52.0), Vector2(f.end.x - 22.0, f.position.y + 52.0), Color(TINTA, 0.5), 1.0)
	var y: float = f.position.y + 62.0
	if delante == "union":
		for u in UNION:
			_texto(Vector2(x_in, y + 14.0), String(u[0]), 16, TINTA, false, f.size.x - 48.0)
			_texto(Vector2(x_in, y + 32.0), String(u[1]), 11, Color(TINTA, 0.65), false, f.size.x - 48.0)
			y += 48.0
		return
	# 22/12/2026: los glifos van agrupados por categoría, cada una con su rótulo (`grupos_de_tab`); las categorías sin nada conocido no salen.
	var grupos: Array = grupos_de_tab(delante)
	var alto: float = clampf((f.end.y - 40.0 - y) / maxf(_filas_de(grupos), 1.0), 20.0, 40.0)
	for grupo in grupos:
		if String(grupo[0]) != "":
			y = _rotulo_grupo(String(grupo[0]), x_in, f.end.x - 22.0, y, alto)
		for id in (grupo[1] as Array):
			var vivo: bool = candidato_vivo(String(id))
			var lider: bool = candidato_lider() == String(id)
			var col: Color = Color(TINTA, 1.0 if vivo else 0.22)
			var caja := Rect2(Vector2(x_in - 4.0, y + 2.0), Vector2(alto - 4.0, alto - 4.0))
			var t: String = TrazosRectos.texto_guia(String(id), delante == "sellos")
			if t != "":
				TrazosRectos.dibujar_guia(self, t, caja, col, 1.4)          # con el punto de inicio y la flecha: cómo se dibuja
			_texto(Vector2(caja.end.x + 8.0, y + alto * 0.5 + 5.0), verbo_de(id), 15, col, false, f.size.x - alto - 74.0)
			if lider:
				_texto(Vector2(f.end.x - 34.0, y + alto * 0.5 + 6.0), "✓", 18, _c_acento)
				draw_line(Vector2(caja.end.x + 8.0, y + alto - 4.0), Vector2(f.end.x - 40.0, y + alto - 4.0), Color(_c_acento, 0.6), 1.2)
			# El último intento fallido, TACHADO junto a la runa que parecía.
			if ultimo_rechazo.get("tab", "") == delante and String(ultimo_rechazo.get("parece", "")) == String(id):
				_tachon(Rect2(Vector2(f.end.x - alto - 22.0, y + 2.0), Vector2(alto - 6.0, alto - 6.0)), ultimo_rechazo.get("trazos", []))
			_botones["nota:%s" % String(id)] = Rect2(Vector2(f.position.x + 12.0, y), Vector2(f.size.x - 24.0, alto))
			y += alto
	var faltan: int = por_descubrir(delante)
	if faltan > 0:
		_texto(Vector2(f.get_center().x, f.end.y - 22.0), "%d por descubrir" % faltan, 12, Color(TINTA, 0.55), true, f.size.x - 50.0)


## 22/12/2026: el rótulo de una categoría ocupa esta parte de una fila de runa.
const ROTULO_FILA_K: float = 0.55
## 22/12/2026: alto (px) que el catálogo reserva como mínimo para la ficha de abajo; sin él, se omiten las condiciones bloqueadas.
const ALTO_MIN_FICHA: float = 120.0


## Cuántas filas de runa «cuestan» estos grupos (cada runa una, cada rótulo `ROTULO_FILA_K`): para repartir el alto de la hoja.
func _filas_de(grupos: Array) -> float:
	var n: float = 0.0
	for g in grupos:
		n += float((g[1] as Array).size()) + (ROTULO_FILA_K if String(g[0]) != "" else 0.0)
	return n


## El rótulo de una categoría (Forma, Lugar…) con una línea fina debajo; devuelve la `y` de debajo. `alto` es el de una fila de runa.
func _rotulo_grupo(titulo: String, x0: float, x1: float, y: float, alto: float) -> float:
	var h: float = alto * ROTULO_FILA_K
	_texto(Vector2(x0, y + h - 5.0), titulo.to_upper(), 12, Color(TINTA, 0.6), false, x1 - x0)
	draw_line(Vector2(x0, y + h - 1.0), Vector2(x1, y + h - 1.0), Color(TINTA, 0.22), 1.0)
	return y + h


## Un trazo en miniatura dentro de `caja`, tachado con una X: el intento que no se reconoció.
func _tachon(caja: Rect2, trazos: Array) -> void:
	var todo := Rect2()
	var primero: bool = true
	for t in trazos:
		for p in (t as PackedVector2Array):
			todo = Rect2(p, Vector2.ZERO) if primero else todo.expand(p)
			primero = false
	if primero:
		return
	var lado: float = maxf(todo.size.x, todo.size.y)
	if lado < 0.001:
		return
	for t in trazos:
		var pts := PackedVector2Array()
		for p in (t as PackedVector2Array):
			pts.append(caja.position + (p - todo.position) / lado * caja.size.x)
		if pts.size() >= 2:
			draw_polyline(pts, Color(TINTA, 0.45), 1.2, true)
	draw_line(caja.position, caja.end, Color(RUBI, 0.6), 1.4)
	draw_line(Vector2(caja.end.x, caja.position.y), Vector2(caja.position.x, caja.end.y), Color(RUBI, 0.6), 1.4)


## EL CUADERNO: la página extendida de runas, a doble página sobre el libro (mientras se consulta no se compone). Índice a la izquierda, por pestañas, y a la derecha
## la runa elegida: su verbo, cómo se dibuja (animado, con el punto de inicio y el sentido), cuántos trazos, una frase, con qué vale, y un RECUADRO DE PRÁCTICA:
## se dibuja ahí y el reconocedor contesta sin tocar el conjuro.
func cuaderno_rect() -> Rect2:
	return libro_rect().grow(-libro_rect().size.y * 0.03)


func caja_practica() -> Rect2:
	var c: Rect2 = cuaderno_rect()
	var mitad: float = c.size.x * 0.5
	var lado: float = minf(c.size.y * 0.40, mitad * 0.55)
	return Rect2(Vector2(c.position.x + mitad + mitad * 0.5 - lado * 0.5, c.end.y - lado - 30.0), Vector2(lado, lado))


func _dibujar_cuaderno() -> void:
	var c: Rect2 = cuaderno_rect()
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.0, 0.0, 0.0, 0.35))
	draw_rect(c.grow(4.0), Color(0.0, 0.0, 0.0, 0.25))
	draw_rect(c, PERGAMINO)
	draw_rect(c, Color(TINTA, 0.35), false, 1.5)
	var mitad: float = c.size.x * 0.5
	draw_line(Vector2(c.position.x + mitad, c.position.y + 12.0), Vector2(c.position.x + mitad, c.end.y - 12.0), Color(TINTA, 0.25), 1.0)
	_texto(Vector2(c.position.x + mitad * 0.5, c.position.y + 36.0), "Cuaderno de runas", 22, TINTA, true, mitad - 30.0)
	_texto(Vector2(c.position.x + mitad * 0.5, c.position.y + 56.0), texto_capacidad(), 12, Color(TINTA, 0.55), true, mitad - 30.0)
	# Pestañas.
	var tabs: Array = hojas_notas()
	for k in range(tabs.size()):
		var rr := Rect2(Vector2(c.position.x + 20.0 + float(k) * ((mitad - 40.0) / float(tabs.size())), c.position.y + 66.0), Vector2((mitad - 40.0) / float(tabs.size()) - 6.0, 26.0))
		_boton("tabc:%s" % String(tabs[k][0]), rr, String(tabs[k][1]), cuaderno_tab == String(tabs[k][0]))
	_boton("cerrar_cuaderno", Rect2(Vector2(c.end.x - 110.0, c.position.y + 14.0), Vector2(96.0, 26.0)), "Cerrar")
	# Índice.
	var y: float = c.position.y + 104.0
	if cuaderno_tab == "union":
		for u in UNION:
			_texto(Vector2(c.position.x + 24.0, y + 16.0), String(u[0]), 16, TINTA, false, mitad - 40.0)
			_texto(Vector2(c.position.x + 24.0, y + 34.0), String(u[1]), 12, Color(TINTA, 0.65), false, mitad - 40.0)
			y += 52.0
		_texto(Vector2(c.position.x + mitad * 1.5, c.get_center().y), "La unión se escribe en el conjuro, no se dibuja.", 14, Color(TINTA, 0.6), true, mitad - 40.0)
		return
	if cuaderno_tab == "tuyos":
		_dibujar_recordados(c, y)
		return
	var ids: Array = ids_de_tab(cuaderno_tab)
	var grupos: Array = grupos_de_tab(cuaderno_tab)         # 22/12/2026: los glifos, por categoría y con su rótulo
	var alto: float = clampf((c.end.y - 40.0 - y) / maxf(_filas_de(grupos), 1.0), 22.0, 40.0)
	for grupo in grupos:
		if String(grupo[0]) != "":
			y = _rotulo_grupo(String(grupo[0]), c.position.x + 24.0, c.position.x + mitad - 20.0, y, alto)
		for id in (grupo[1] as Array):
			var sel: bool = sel_catalogo == String(id)
			var caja := Rect2(Vector2(c.position.x + 24.0, y + 2.0), Vector2(alto - 4.0, alto - 4.0))
			if sel:
				draw_rect(Rect2(Vector2(c.position.x + 16.0, y), Vector2(mitad - 32.0, alto)), Color(_c_acento, 0.10))
			TrazosRectos.dibujar_guia(self, TrazosRectos.texto_guia(String(id), cuaderno_tab == "sellos"), caja, TINTA, 1.3)
			_texto(Vector2(caja.end.x + 10.0, y + alto * 0.5 + 5.0), verbo_de(id), 15, TINTA, false, mitad - alto - 60.0)
			_botones["cat:%s" % String(id)] = Rect2(Vector2(c.position.x + 16.0, y), Vector2(mitad - 32.0, alto))
			y += alto
	var faltan: int = por_descubrir(cuaderno_tab)
	if faltan > 0:
		_texto(Vector2(c.position.x + mitad * 0.5, c.end.y - 16.0), "%d por descubrir" % faltan, 12, Color(TINTA, 0.5), true, mitad - 30.0)
	# La runa elegida.
	if not conocido(sel_catalogo) or not ids.has(sel_catalogo):
		if not ids.is_empty():
			sel_catalogo = String(ids[0])
		else:
			return
	var x: float = c.position.x + mitad + 24.0
	var es_sello: bool = cuaderno_tab == "sellos"
	var t: String = TrazosRectos.texto_guia(sel_catalogo, es_sello)
	_texto(Vector2(x, c.position.y + 44.0), verbo_de(sel_catalogo), 26, TINTA, false, mitad - 140.0)
	var futhark: String = String((GestureLibrary.BIBLIA.get(sel_catalogo, {}) as Dictionary).get("futhark", ""))
	var n_trazos: int = 1 if t == "" else t.split("|").size()
	_texto(Vector2(x, c.position.y + 68.0), "%s · %d %s" % [futhark if futhark != "" else _nombre_simbolo(sel_catalogo), n_trazos, "trazo" if n_trazos == 1 else "trazos"], 13, Color(TINTA, 0.6), false, mitad - 40.0)
	var lado: float = minf(c.size.y * 0.30, mitad * 0.42)
	if t != "":
		_guia_animada(t, Rect2(Vector2(x, c.position.y + 82.0), Vector2(lado, lado)), clampf(_t_practica / T_PRACTICA, 0.0, 1.0))
	var fi: Array = ficha_de(sel_catalogo)
	var xt: float = x + lado + 16.0
	_texto(Vector2(xt, c.position.y + 104.0), String(fi[0]), 14, TINTA, false, c.end.x - xt - 20.0)
	if String(fi[1]) != "":
		_texto(Vector2(xt, c.position.y + 126.0), "Vale con: %s" % String(fi[1]), 12, Color(TINTA, 0.65), false, c.end.x - xt - 20.0)
	_boton("practicar_sel", Rect2(Vector2(xt, c.position.y + 142.0), Vector2(150.0, 26.0)), "▶ Practicar en el libro")
	# El recuadro de práctica.
	var p: Rect2 = caja_practica()
	draw_rect(p, Color(PERGAMINO_SOMBRA, 0.35))
	draw_rect(p, Color(TINTA, 0.35), false, 1.0)
	_texto(Vector2(p.get_center().x, p.position.y - 8.0), "Practica aquí: dibuja «%s»" % verbo_de(sel_catalogo), 13, Color(TINTA, 0.7), true, p.size.x + 80.0)
	for tr in _prac_trazos:
		if (tr as PackedVector2Array).size() >= 2:
			draw_polyline(tr, TINTA, 3.0, true)
	if _prac_trazo.size() >= 2:
		draw_polyline(_prac_trazo, TINTA, 3.0, true)
	if prac_resultado != "":
		_texto(Vector2(p.get_center().x, p.end.y + 20.0), prac_resultado, 15, Color(0.15, 0.45, 0.15) if prac_ok else RUBI, true, p.size.x + 120.0)


## Cierra el gesto del recuadro de práctica: lo rectifica a la escala del recuadro y lo reconoce contra la familia de la pestaña. No toca el conjuro.
## Público para las pruebas (`trazos` sustituye a lo dibujado). Devuelve true si salió la runa que se practica.
func evaluar_practica(trazos: Array = []) -> bool:
	var crudos: Array = trazos if not trazos.is_empty() else _prac_trazos.duplicate()
	_prac_cuenta = 0.0
	if crudos.is_empty():
		return false
	var rz: float = caja_practica().size.x * 0.5
	var prep: Array = GestureRectify.rectificar_gesto(crudos, rz * ESCALA_RECTIFICADO, rz * ESCALA_FORMA) if Estado.i().trazo_recto else crudos
	var leido: String = ""
	var es_sello: bool = cuaderno_tab == "sellos"
	if not es_sello and prep.size() == 1 and _es_raya(prep[0]):
		leido = _lectura_raya(prep[0]) if sel_catalogo == "haz" or sel_catalogo == "muro" else "linea"          # 10/12: practicar Haz o Muro cuenta la orientación del trazo
	else:
		var r: Dictionary = TrazosRectos.reconocer(prep, TrazosRectos.ELEMENTOS if es_sello else TrazosRectos.SELLOS)
		if bool(r.get("accepted", false)):
			leido = String(r["name"])
		else:
			leido = "?" + String(r.get("name", ""))
	prac_ok = leido == sel_catalogo
	if prac_ok:
		prac_resultado = "¡Bien! Eso es «%s»." % verbo_de(leido)
	elif leido.begins_with("?"):
		prac_resultado = "No lo reconozco (se parece a «%s»)." % verbo_de(leido.substr(1))
	else:
		prac_resultado = "Eso es «%s», no «%s»." % [verbo_de(leido), verbo_de(sel_catalogo)]
	PlayLog.event("libro_rojo_practica", {"practica": sel_catalogo, "leido": leido, "ok": prac_ok})
	_prac_trazos.clear()
	queue_redraw()
	return prac_ok


func _gui_cuaderno(ev: InputEvent) -> void:
	if ev is InputEventMouseButton:
		var mb: InputEventMouseButton = ev
		if mb.button_index == MOUSE_BUTTON_LEFT and mb.pressed:
			for nombre in _botones:
				if (_botones[nombre] as Rect2).has_point(mb.position) and (String(nombre).begins_with("cat:") or String(nombre).begins_with("tabc:") or String(nombre).begins_with("receta:") or nombre == "guia_receta" or nombre == "cerrar_cuaderno" or nombre == "practicar_sel" or nombre == "catalogo"):
					_pulsar(String(nombre))
					return
			if caja_practica().has_point(mb.position) and cuaderno_tab != "union" and cuaderno_tab != "tuyos":
				if not prac_resultado.is_empty() and _prac_trazos.is_empty():
					prac_resultado = ""
				_prac_dibujando = true
				_prac_trazo = PackedVector2Array([mb.position])
		elif mb.button_index == MOUSE_BUTTON_LEFT and not mb.pressed and _prac_dibujando:
			_prac_dibujando = false
			if _prac_trazo.size() >= 2:
				_prac_trazos.append(_prac_trazo)
				_prac_cuenta = T_PRACTICA_CUADERNO
			_prac_trazo = PackedVector2Array()
		elif mb.button_index == MOUSE_BUTTON_RIGHT and mb.pressed:
			_prac_trazos.clear()
			prac_resultado = ""
	elif ev is InputEventMouseMotion and _prac_dibujando:
		var p: Vector2 = (ev as InputEventMouseMotion).position
		if _prac_trazo.is_empty() or _prac_trazo[_prac_trazo.size() - 1].distance_to(p) >= MIN_DIST_PUNTO:
			_prac_trazo.append(p)
	accept_event()
	queue_redraw()


# ---------------------------------------------------------------------------------------------------------------------
#  El libro recuerda tus hechizos (22/12/2026)
# ---------------------------------------------------------------------------------------------------------------------
## Lo que ya ha lanzado, con su nombre y su letra. NO es una lista de la que elegir para escribirlo de golpe: «Tenerlo de guía» deja sus runas tenues en los huecos y hay que volver a dibujarlas.

func _dibujar_recordados(c: Rect2, y0: float) -> void:
	var lista: Array = Repertoire.recordados
	if lista.is_empty():
		return
	sel_receta = clampi(sel_receta, 0, lista.size() - 1)
	var mitad: float = c.size.x * 0.5
	var y: float = y0
	var alto: float = clampf((c.end.y - 30.0 - y) / float(lista.size()), 24.0, 44.0)
	for i in range(lista.size()):
		var e: Dictionary = lista[i]
		var fila := Rect2(Vector2(c.position.x + 16.0, y), Vector2(mitad - 32.0, alto))
		if i == sel_receta:
			draw_rect(fila, Color(_c_acento, 0.10))
		_dibujar_receta(e, Vector2(fila.position.x + alto * 0.5 + 4.0, y + alto * 0.5), alto * 0.46, 1.2)
		_texto(Vector2(fila.position.x + alto + 16.0, y + alto * 0.5 + 5.0), String(e["nombre"]), 15, TINTA, false, fila.size.x - alto - 24.0)
		_botones["receta:%d" % i] = fila
		y += alto
	var r: Dictionary = lista[sel_receta]
	var cx: float = c.position.x + mitad * 1.5
	_texto(Vector2(cx, c.position.y + 74.0), String(r["nombre"]), 24, TINTA, true, mitad - 50.0)
	var radio: float = minf(c.size.y * 0.27, mitad * 0.34)
	var centro := Vector2(cx, c.position.y + 98.0 + radio)
	_dibujar_receta(r, centro, radio, 3.4)
	var pasos: PackedStringArray = PackedStringArray([_nombre_simbolo(String(r["elemento"]))])
	for g in (r["glifos"] as Array):
		pasos.append(verbo_de(Sigils.repertorio_de(String(g))))
	_texto(Vector2(cx, centro.y + radio + 30.0), " · ".join(pasos), 15, Color(TINTA, 0.75), true, mitad - 50.0)
	_boton("guia_receta", Rect2(Vector2(cx - 105.0, centro.y + radio + 48.0), Vector2(210.0, 30.0)), "Tenerlo de guía al dibujar")


## La página entera en pequeño: su círculo, el sello en el centro y los glifos en su hueco, con la letra de la jugadora.
func _dibujar_receta(e: Dictionary, centro: Vector2, radio: float, grosor: float) -> void:
	draw_circle(centro, radio, Color(COLOR_SELLO.get(String(e["elemento"]), TINTA), 0.14))
	draw_arc(centro, radio, 0.0, TAU, 64, Color(TINTA, 0.45), maxf(grosor * 0.45, 1.0), true)
	for linea in RunasTinta3D.componer(RunasTinta3D.de_receta(e)):
		var pts := PackedVector2Array()
		for q in (linea as PackedVector2Array):
			pts.append(centro + Vector2(q.x, -q.y) * radio * 0.94)
		draw_polyline(pts, TINTA, grosor, true)


## Pone la receta `i` de guía y el destino en lo primero que falta. Solo enseña: la página no cambia.
func poner_guia(i: int) -> void:
	if i < 0 or i >= Repertoire.recordados.size():
		return
	guia_receta = (Repertoire.recordados[i] as Dictionary).duplicate(true)
	catalogo_abierto = false
	practica = ""
	for d in _destinos_de_guia():
		if _simbolo_actual_de(d) == "":
			elegir_destino(d)
			break
	queue_redraw()


func _destinos_de_guia() -> Array:
	var salida: Array = ["nucleo"]
	for k in range(mini((guia_receta.get("glifos", []) as Array).size(), Grimorio.huecos_abiertos())):
		salida.append("hueco:%d" % k)
	return salida


## La runa que la guía pide en un destino VACÍO; "" = ninguna.
func simbolo_de_guia(d: String) -> String:
	if guia_receta.is_empty() or _simbolo_actual_de(d) != "":
		return ""
	if d == "nucleo":
		return String(guia_receta["elemento"])
	var gl: Array = guia_receta["glifos"]
	var k: int = int(d.substr(6)) if d.begins_with("hueco:") else -1
	return String(gl[k]) if k >= 0 and k < gl.size() else ""


func _trazos_de_guia(d: String) -> Array:
	var runas: Array = RunasTinta3D.de_receta(guia_receta)
	var k: int = 0 if d == "nucleo" else int(d.substr(6)) + 1
	return runas[k]["t"] if k < runas.size() else []


func _dibujar_guia_en(d: String, p: Vector2, radio: float) -> void:
	if simbolo_de_guia(d) == "":
		return
	for linea in _trazos_de_guia(d):
		var pts := PackedVector2Array()
		for q in (linea as PackedVector2Array):
			pts.append(p + q * _lado_letra(radio))
		draw_polyline(pts, Color(TINTA, 0.22), 2.0, true)


## Abre el cuaderno en una runa (o en su pestaña).
func abrir_cuaderno(id: String = "", tab: String = "") -> void:
	catalogo_abierto = true
	if id != "":
		sel_catalogo = id
		cuaderno_tab = "sellos" if FAMILIA_SELLOS.has(id) else "glifos"
	elif tab != "":
		cuaderno_tab = "glifos" if (modo_demo and tab == "union") else tab
	_prac_trazos.clear()
	prac_resultado = ""
	_t_practica = 0.0
	queue_redraw()


func _dibujar_pestana_catalogo() -> void:
	var cierre: Rect2 = de_lamina(CIERRE_DER_LAM)
	_botones["catalogo"] = cierre
	if catalogo_abierto:
		draw_arc(cierre.get_center(), minf(cierre.size.x, cierre.size.y) * 0.32, 0.0, TAU, 32, Color(1.0, 0.92, 0.7, 0.9), 2.0, true)
	var r: Rect2 = pagina_der()
	_texto(Vector2(r.get_center().x, r.end.y - 14.0), "Catálogo (cierre derecho) · %s" % texto_capacidad(), 13, Color(TINTA, 0.65), true, r.size.x - 30.0)


func texto_capacidad() -> String:
	var cap_s: String = str(Repertoire.max_elementos) if Repertoire.max_elementos > 0 else "∞"
	var cap_g: String = str(Repertoire.max_glifos) if Repertoire.max_glifos > 0 else "∞"
	return "sellos %d/%s · glifos %d/%s" % [Repertoire.active_elements().size(), cap_s, Repertoire.active_sigils().size(), cap_g]


## LA HOJA DE CATÁLOGO, sobre la página izquierda (ver FAMILIA_* y FICHAS): sellos aparte, FORMA, POTENCIA y CONDICIONES (bloqueadas), en huecos fijos con candado
## lo que aún no se tiene, y la FICHA del elegido al pie, con su trazo animado y «Practicar». Clic en un símbolo = su ficha; «Practicar» = su gesto en la zona de trazado.
func _dibujar_catalogo() -> void:
	var l: Rect2 = pagina_izq()
	var x0: float = l.position.x + 18.0
	var ancho: float = l.size.x - 36.0
	var y: float = l.position.y + 26.0
	_texto(Vector2(l.get_center().x, y), "Catálogo · %s" % texto_capacidad(), 16, TINTA, true, ancho)
	y += 16.0
	var r: float = clampf(ancho / 9.0 * 0.40, 12.0, 20.0)        # radio de un hueco: caben 9 en una fila
	var paso: float = ancho / 9.0
	y = _fila_familia("SELLOS", "", FAMILIA_SELLOS, x0, y, paso, r)
	# 22/12/2026: los glifos por categoría (Forma · Lugar · Viaje · Tiempo · Eco), solo las que ya tienen algo conocido; lo que falta de ellas sale con candado.
	for grupo in grupos_de_tab("glifos", true):
		y = _fila_familia(String(grupo[0]).to_upper(), "", grupo[1] as Array, x0, y, paso, r)
	# Condiciones: la página de dos círculos (H12, H15), aún bloqueadas. Si con tantas categorías no quedaría sitio para la ficha, se omiten.
	var alto_condiciones: float = 20.0 + 22.0 + 12.0
	if l.end.y - 14.0 - y - alto_condiciones >= ALTO_MIN_FICHA:
		_texto(Vector2(x0, y + 12.0), "CONDICIONES · dos círculos", 13, TINTA, false, ancho)
		var cx: float = x0
		var ch: float = 22.0
		for cnd in FAMILIA_CONDICIONES:
			var w: float = (ancho - 12.0) / float(FAMILIA_CONDICIONES.size())
			var rr := Rect2(Vector2(cx, y + 20.0), Vector2(w - 4.0, ch))
			draw_rect(rr, Color(TINTA, 0.06))
			draw_rect(rr, Color(TINTA, 0.25), false, 1.0)
			_candado(Vector2(rr.position.x + 10.0, rr.get_center().y), 4.0)
			_texto(Vector2(rr.get_center().x + 6.0, rr.get_center().y + 5.0), String(cnd), 11, Color(TINTA, 0.45), true, rr.size.x - 20.0)
			cx += w
		y += alto_condiciones
	# La ficha del elegido, fija al pie (no flota: no tapa nada).
	_dibujar_ficha(Rect2(Vector2(x0, y), Vector2(ancho, l.end.y - 14.0 - y)))


## Una familia: su rótulo y sus huecos fijos (hasta 9 por fila). Lo conocido con su runa (clic = ficha); lo que falta, con candado. Devuelve la y de debajo.
func _fila_familia(titulo: String, nota: String, ids: Array, x0: float, y: float, paso: float, r: float) -> float:
	_texto(Vector2(x0, y + 12.0), titulo + ("" if nota == "" else "  · " + nota), 13, TINTA, false, paso * 9.0)
	var cy: float = y + 22.0 + r
	for k in range(ids.size()):
		var id: String = String(ids[k])
		var p := Vector2(x0 + paso * (float(k) + 0.5), cy)
		var sel: bool = sel_catalogo == id
		var tiene: bool = conocido(id)
		draw_circle(p, r, Color(PERGAMINO_SOMBRA, 0.35) if tiene else Color(TINTA, 0.06))
		draw_arc(p, r, 0.0, TAU, 32, _c_sel if sel else Color(TINTA, 0.40 if tiene else 0.20), 2.0 if sel else 1.0, true)
		_botones["cat:%s" % id] = Rect2(p - Vector2(r, r), Vector2(r, r) * 2.0)
		if tiene:
			var tex: Texture2D = _textura_de(id)
			if tex != null:
				draw_texture_rect(tex, Rect2(p - Vector2(r, r) * 0.68, Vector2(r, r) * 1.36), false, TINTA)
			else:
				var t: String = TrazosRectos.texto_guia(id, FAMILIA_SELLOS.has(id))
				if t != "":
					TrazosRectos.dibujar_guia(self, t, Rect2(p - Vector2(r, r) * 0.8, Vector2(r, r) * 1.6), TINTA, 1.4)
		else:
			_candado(p, r * 0.45)
	return cy + r + 8.0


func _candado(p: Vector2, s: float) -> void:
	var col := Color(TINTA, 0.35)
	draw_rect(Rect2(p + Vector2(-s, -s * 0.1), Vector2(s * 2.0, s * 1.3)), col)
	draw_arc(p + Vector2(0.0, -s * 0.1), s * 0.65, PI, TAU, 12, col, 1.6, true)


## La ficha (H8): nombre, una frase, con qué vale y el trazo animado; «Practicar» lo lleva a la zona de trazado. Lo que aún no se tiene, bloqueado.
func _dibujar_ficha(caja: Rect2) -> void:
	if caja.size.y < 40.0:
		return
	draw_rect(caja, Color(PERGAMINO_SOMBRA, 0.30))
	draw_rect(caja, Color(TINTA, 0.30), false, 1.0)
	var id: String = sel_catalogo
	var tiene: bool = conocido(id)
	var lado: float = minf(caja.size.y - 16.0, caja.size.x * 0.32)
	var caja_trazo := Rect2(Vector2(caja.end.x - lado - 8.0, caja.position.y + 8.0), Vector2(lado, lado))
	var ancho_txt: float = caja.size.x - lado - 28.0
	var x: float = caja.position.x + 10.0
	var nombre: String = _nombre_simbolo(id)
	var futhark: String = String(GestureLibrary.BIBLIA.get(id, {}).get("futhark", "")) if GestureLibrary.BIBLIA.has(id) else ""
	_texto(Vector2(x, caja.position.y + 22.0), ("%s %s" % [futhark, nombre]).strip_edges() + ("" if tiene else "  · bloqueado"), 16, TINTA, false, ancho_txt)
	var f: Array = ficha_de(id)
	_texto(Vector2(x, caja.position.y + 44.0), String(f[0]) if tiene else "Aún no lo tienes.", 13, Color(TINTA, 0.85), false, ancho_txt)
	if tiene and String(f[1]) != "":
		_texto(Vector2(x, caja.position.y + 64.0), "Vale con: %s" % String(f[1]), 12, Color(TINTA, 0.65), false, ancho_txt)
	var t: String = TrazosRectos.texto_guia(id, FAMILIA_SELLOS.has(id))
	if tiene and t != "":
		_guia_animada(t, caja_trazo, clampf(_t_practica / T_PRACTICA, 0.0, 1.0))
		_boton("practicar_sel", Rect2(Vector2(x, caja.end.y - 34.0), Vector2(110.0, 26.0)), "▶ Practicar")


## Estructura C (anidación, H12): principal arriba a la izquierda, hijo abajo a la derecha, cada uno con su doble contorno, y un enlace con la condición y su dirección.
## EDITABLE (sellos, glifos, condición, mover glifos; 6 glifos en total), pero NO se lanza todavía.
func _dibujar_anidacion() -> void:
	var c: Grimorio = caster()
	var r: Rect2 = pagina_der()
	var rc: float = radio_anidado()
	var p1: Vector2 = centro_principal()
	var p2: Vector2 = centro_hijo()
	_texto(Vector2(r.get_center().x, r.position.y + 44.0), "Anidación · %d/%d glifos en total (no se lanza aún)" % [n_glifos_total(), tope_total()], 18, TINTA, true, r.size.x - 40.0)
	_doble_contorno(p1, rc)
	_doble_contorno(p2, rc)
	# El enlace (sin envolvente común) con su condición y una marca de dirección.
	var a: Vector2 = p1 + (p2 - p1).normalized() * rc
	var bfin: Vector2 = p2 - (p2 - p1).normalized() * rc
	draw_line(a, bfin, TINTA, 2.0, true)
	var m: Vector2 = pos_condicion()
	var selc: bool = destino == "condicion"
	var rombo := PackedVector2Array([m + Vector2(0, -16), m + Vector2(16, 0), m + Vector2(0, 16), m + Vector2(-16, 0), m + Vector2(0, -16)])
	draw_colored_polygon(rombo, PERGAMINO)
	draw_polyline(rombo, _c_sel if selc else TINTA, 2.5 if selc else 2.0, true)
	draw_circle(m, 4.0, TINTA)
	var flecha: Vector2 = a.lerp(bfin, 0.80)
	var d: Vector2 = (bfin - a).normalized()
	var lado: Vector2 = Vector2(-d.y, d.x)
	draw_line(flecha, flecha - d * 10.0 + lado * 6.0, TINTA, 2.0, true)
	draw_line(flecha, flecha - d * 10.0 - lado * 6.0, TINTA, 2.0, true)
	_texto(m + Vector2(30.0, -10.0), texto_condicion(), 14, TINTA, false)
	if c == null:
		return
	var f: Dictionary = _ficha()
	# Principal: lo que hay en la página del lanzador.
	_alojamiento(p1, rc * 0.38, "nucleo", c._gesture_name_of(f["element"]) if not f.is_empty() else "")
	var gs: Array = glifos_en_huecos()
	for g in gs:
		_hueco(pos_hueco_anidado(false, int(g["i"])), rc * 0.16, "hueco:%d" % int(g["i"]), String(g["nombre"]))
	# Hijo: su sello y sus glifos (en la página, `hijo`).
	var h: Dictionary = hijo()
	_alojamiento(p2, rc * 0.38, "hijo_nucleo", String(h.get("elemento", "")))
	for k in range(Grimorio.huecos_abiertos()):
		_hueco(pos_hueco_anidado(true, k), rc * 0.16, "hijo_hueco:%d" % k, String((h["glifos"] as Array)[k]))
	_dibujar_escritura()
	_dibujar_vuelos()


func _dibujar_botones() -> void:
	if catalogo_abierto:
		return                                   # el catálogo usa toda la página izquierda (sus filas de abajo quedaban bajo los botones)
	var l: Rect2 = pagina_izq()
	var y: float = l.end.y - 46.0
	var x: float = l.position.x + 18.0
	var w: float = (l.size.x - 36.0 - 30.0) / 4.0
	# Etiquetas cortas: con las notas a la izquierda el libro es más estrecho y las largas se cortaban («Orden: dibuj»).
	_boton("orden", Rect2(Vector2(x, y), Vector2(w, 32.0)), "Huecos" if orden_por_huecos else "Dibujo", orden_por_huecos)
	if not modo_demo:
		_boton("anidacion", Rect2(Vector2(x + (w + 10.0), y), Vector2(w, 32.0)), "Anidar", ver_anidacion)
	_boton("vaciar", Rect2(Vector2(x + (w + 10.0) * (1.0 if modo_demo else 2.0), y), Vector2(w, 32.0)), "Vaciar")
	if ver_anidacion:
		_boton("mover", Rect2(Vector2(x + (w + 10.0) * 3.0, y), Vector2(w, 32.0)), "Mover")
	elif _pagina_tiene_dos_sellos():
		_boton("separar", Rect2(Vector2(x + (w + 10.0) * 3.0, y), Vector2(w, 32.0)), "Separar")
	_texto(Vector2(x, y - 6.0), "Orden de los glifos:", 11, Color(TINTA, 0.55), false, w * 2.0)
	if not guia_receta.is_empty():
		_boton("sin_guia", Rect2(Vector2(l.position.x + 20.0, l.position.y + 56.0), Vector2(110.0, 28.0)), "Quitar guía")
	if practica != "":
		_boton("sin_practica", Rect2(Vector2(l.end.x - 140.0, l.position.y + 56.0), Vector2(120.0, 28.0)), "Quitar práctica")
