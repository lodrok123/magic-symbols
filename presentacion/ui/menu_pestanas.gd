class_name MenuPestanas
extends CanvasLayer

## EL MENÚ CON PESTAÑAS (24/10, Juego; referencia: el menú de Echoes of Wisdom con Inventario, Grimorio, Síntesis, Mapa, Misiones y Ajustes).
## Se abre con I (en Inventario) o con J (en Misiones); Esc o la misma tecla lo cierra. Q / E (y AvPág / RePág, o el clic) cambian de pestaña: son el L1 / R1 del mando.
## Pausa el mundo mientras está abierto, como la mochila y el diario a los que sustituye (los reanuda al cerrar y en `_exit_tree`).
##
## PESTAÑAS (2/12, revisión de interfaz A): Inventario, Vestuario, Mapa, Misiones y Diario (las estadísticas). Las tres «Próximamente» (Grimorio, Síntesis,
## Ajustes) se quitaron: el grimorio es el libro verde (T), la síntesis el caldero y los ajustes la pausa (Esc). Plan: docs/propuesta_interfaz_2026-12-02/.
## Inventario 2/12: filtros (F), orden (R), solo los huecos que tienes, punto de «nuevo», plaquita «Q» sobre lo equipado, el mismo dibujo en hueco y detalle,
## «Usos conocidos» sacados de las recetas conocidas y, en el detalle, cuántos hay en el cofre mágico.
## LA BOLSA (2/12, tanda 2): la página se reparte en BOLSILLO de pociones (hebillas fijas: Q usa la equipada, R pasa a la siguiente; Enter sobre un frasco del
## zurrón lo cuelga y lo equipa, X lo saca), ZURRÓN (lo demás, con los filtros y el orden) y CORDEL de objetos clave (con silueta si aún no los tienes; no
## ocupan hueco). `pilas()` va en ese orden: hebillas, zurrón, cordel; `hueco(i)` es el hueco de la pila `i` y `zona(i)` dónde está.
##   · Vestuario (12/11, encargo de Pablo): una carta por atuendo (`Atuendos`: el de viaje verde, el uniforme de Monte Sumicio y el del lobo) con su icono
##     (`arte/iconos/<id>.png`), sus prendas y si lo tienes y lo llevas. ←→ (o el ratón) eligen; Enter (o un segundo clic) te lo pone: quita lo puesto y pone
##     sus prendas en la jugadora (`Atuendos.poner`). Los que no tienes salen velados y dicen quién los vende. Enter sobre un atuendo en Inventario hace lo mismo.
##   · Inventario: rejilla de 5 × 4 = 20 huecos (los que aún no tienes, bloqueados) con el marco de la calidad de cada objeto (`MarcoCalidad`), contador,
##     y a la derecha el panel de detalle (icono grande, nombre, tipo y calidad, descripción y «Usos conocidos», de `Objetos.usos`). Elegir: flechas o ratón
##     (pasar por encima elige; un segundo clic o Enter actúa). Enter sobre un consumible lo EQUIPA (Q lo usa fuera del menú); Enter sobre el que ya está
##     equipado cierra el menú y lo usa. Los huecos son los de `BolsaUI.Hueco` y el orden el de `BolsaUI.ordenar` (categoría y nombre): la lógica de la
##     mochila no cambia, solo cambia dónde se mira.
##   · Misiones: la lista y la ficha de `DiarioMisiones` (`montar_en`), con ↑↓ para elegir y Enter para seguir la misión.
## LA BOLSA ANTIGUA (`BolsaUI`, la de forma de saco) ya no se monta en el juego: este menú abre en Inventario y hace su trabajo. La clase se conserva
## porque este menú reutiliza sus huecos y sus utilidades de dibujo, y para su prueba (`prueba_bolsa`).
## Para las pruebas: `abrir(pestana)`, `cerrar()`, `cambiar_pestana(i)`, `mover(dir)`, `accion()`, `detalle()`, `elegido()`, `pestana`, `abierta`.
##
## LA BOLSA Y EL LIBRO (2/12, tanda 3 de la revisión de interfaz; Pablo: «Sí, el libro; vestuario en el libro»). Ya no hay barra de pestañas. El mismo menú tiene
## DOS CARAS: la pestaña Inventario es LA BOLSA (cuero, I la abre y la cierra) y las demás son páginas del LIBRO VERDE (la lámina `grimorio_verde.png`, la misma del
## libro de hechizos), con CINTAS de colores asomando por arriba: Glifos · Misiones · Mapa · Bestiario · Atuendos · Diario. J abre en Misiones y M en Mapa; Q/E pasan
## de página dentro del libro (no salen a la bolsa); la cinta Glifos (o T) cierra estas páginas y abre el libro de hechizos, que lleva las mismas cintas para volver.
## Las páginas no cruzan el lomo: lo de la izquierda acaba en `LOMO_IZQ` y lo de la derecha empieza en `LOMO_DER` (px del cuerpo).
## 2/12 (Pablo: «que para el menú sea el libro; mete los marcapáginas como las secciones»): TODO el menú es el libro. La bolsa ya no es un objeto de cuero aparte
## sino la primera sección, con su cinta «Bolsa»: bolsillo, zurrón y cordel en la página izquierda y el detalle del objeto en la derecha. Q/E recorren todas las
## secciones (la bolsa incluida); I, J y M abren en la suya. Abrir por la bolsa suena a bolsa; por las demás, a libro; pasar de sección, a página.

const ANCHO: float = 860.0
const ALTO: float = 488.0                          ## 2/12 (tanda 3): sin la barra de pestañas el marco es 52 px más bajo
const CUERPO_POS: Vector2 = Vector2(48.0, 104.0)
const LOMO_IZQ: float = 352.0                      ## 2/12 (tanda 3): donde acaba la página izquierda del libro (px del cuerpo)
const LOMO_DER: float = 406.0                      ## y donde empieza la derecha
## La lámina del libro dentro del marco (px del marco): algo mayor que él para que las dos páginas abarquen el cuerpo entero.
const LIBRO_LAMINA: Rect2 = Rect2(-35.0, -8.0, 930.0, 569.0)
const LIBRO_RUTA: String = "res://art/ui/grimorio_verde.png"
const LIBRO_CUERO: Color = Color(0.10, 0.30, 0.16)
## Las cintas del libro: id de pestaña (o «glifos», el libro de hechizos), rótulo y color. En el orden en que asoman.
const CINTAS: Array = [
	{"id": "inventario", "nombre": "Bolsa", "color": Color("8a5a2b")},
	{"id": "glifos", "nombre": "Glifos", "color": Color("8e3b2e")},
	{"id": "misiones", "nombre": "Misiones", "color": Color("c9962b")},
	{"id": "mapa", "nombre": "Mapa", "color": Color("3d6f8e")},
	{"id": "bestiario", "nombre": "Bestiario", "color": Color("6b4426")},
	{"id": "vestuario", "nombre": "Atuendos", "color": Color("7a6a55")},
	{"id": "estadisticas", "nombre": "Diario", "color": Color("5d7a3a")},
]
const CINTA_ANCHO: float = 86.0
const CINTA_SEP: float = 8.0
const CINTA_ASOMA: float = 30.0                    ## lo que sobresale por encima del borde del libro (la elegida, 10 más)
const CUERPO_TAM: Vector2 = Vector2(764.0, 322.0)
const COLUMNAS: int = 8                            ## 2/12 (tanda 2): el zurrón, 8 × 3 = Estado.CAPACIDAD_MAX (24)
const FILAS: int = 3
const TAM_HUECO: float = 39.0                     ## 2/12 (la bolsa en el libro): el zurrón cabe entero en la página izquierda
const SEP_HUECO: float = 4.0
const ANCHO_DETALLE: float = 358.0                 ## = toda la página derecha (CUERPO_TAM.x - LOMO_DER)
const ALTO_CHIPS: float = 30.0                     ## 2/12: la fila de filtros sobre la rejilla del zurrón
## LA BOLSA (2/12, tanda 2 de la revisión de interfaz): la página de Inventario se reparte en tres sitios. Arriba el BOLSILLO DE POCIONES (las hebillas de
## `Estado.bolsillo`: Q usa la equipada, R pasa a la siguiente), en medio el ZURRÓN (todo lo demás, con filtros y orden) y abajo el CORDEL de objetos
## clave (`Objetos.cordel()`, con su silueta si aún no los tienes). Las medidas, en px dentro de la página.
const BOLSILLO_POS: Vector2 = Vector2(0.0, 0.0)
const BOLSILLO_TAM: Vector2 = Vector2(254.0, 78.0)
const BOLSILLO_Y_HEBILLAS: float = 26.0            ## deja sitio al rótulo y a las hebillas doradas
const TAM_HEBILLA: float = 46.0
const SEP_HEBILLA: float = 10.0
const ZURRON_Y: float = 84.0
const CORDEL_Y: float = 262.0
const TAM_CORDEL: float = 32.0
const SEP_CORDEL: float = 9.0
const MAX_CORDEL: int = 6
const ANCHO_IZQ: float = 352.0                     ## la página izquierda (= LOMO_IZQ): bolsillo, zurrón y cordel
const ALPHA_VELO: float = 0.45
const T_ABRIR_S: float = 0.22
const T_CERRAR_S: float = 0.16
const SUBIDA_PX: float = 34.0
const DORADO: Color = Color("c9962b")
const TINTA: Color = Color("4e3a26")
const TINTA_SUAVE: Color = Color(0.31, 0.23, 0.15, 0.62)
const INDICE_INVENTARIO: int = 0                   ## la bolsa
const INDICE_MISIONES: int = 1                     ## de aquí en adelante, páginas del libro verde (2/12, tanda 3)
const INDICE_MAPA: int = 2                         ## 13/11: el mapa que se dibuja andando (PaginaMapa, Cartografia)
const INDICE_BESTIARIO: int = 3                    ## 2/12 (tanda 3): las criaturas que has vencido
const INDICE_VESTUARIO: int = 4                    ## 12/11: los atuendos; 2/12 (tanda 3) es la página «Atuendos» del libro (el id sigue siendo «vestuario»)
const INDICE_ESTADISTICAS: int = 5                 ## 2/11 (A3); 2/12 se llama «Diario» (el id sigue siendo «estadisticas»)

## id, nombre y subtítulo bajo el título. 2/12 (revisión de interfaz A, Pablo eligió «B empezando por A»): fuera las tres pestañas «Próximamente»
## (Grimorio = el libro verde con T, Síntesis = el caldero, Ajustes = la pausa con Esc). 2/12 (tanda 3): la primera es la bolsa; las demás, páginas del libro.
const PESTANAS: Array = [
	{"id": "inventario", "nombre": "La bolsa", "sub": "Lo que llevas encima"},
	{"id": "misiones", "nombre": "Misiones", "sub": "Lo que te han encargado"},
	{"id": "mapa", "nombre": "Mapa", "sub": "Por dónde has pasado"},
	{"id": "bestiario", "nombre": "Bestiario", "sub": "Las criaturas que has vencido"},
	{"id": "vestuario", "nombre": "Atuendos", "sub": "Elige qué te pones"},
	{"id": "estadisticas", "nombre": "Diario", "sub": "Lo que llevas hecho"},
]

## FILTROS DEL INVENTARIO (2/12): id, rótulo y la categoría de `Objetos.categoria` que deja pasar ("" = todas). Se cambian con F o con un clic.
## 2/12 (tanda 2): filtran solo el ZURRÓN (el bolsillo y el cordel están siempre a la vista): «Frascos» = consumibles fuera del bolsillo, pigmentos y lanzables;
## «Otros» = la ropa y lo demás de la categoría clave que no cuelga del cordel.
const FILTROS: Array = [
	{"id": "todo", "nombre": "Todo", "cat": ""},
	{"id": "componentes", "nombre": "Materiales", "cat": "componentes"},
	{"id": "pociones", "nombre": "Frascos", "cat": "pociones"},
	{"id": "clave", "nombre": "Otros", "cat": "clave"},
]
## ORDEN DEL INVENTARIO (2/12): se cambia con R. «tipo» es el de siempre (`BolsaUI.ordenar`).
const ORDENES: Array = [
	{"id": "tipo", "nombre": "tipo"},
	{"id": "nombre", "nombre": "nombre"},
	{"id": "cantidad", "nombre": "cantidad"},
]

## GAMEFEEL M (31/10): sonidos y movimiento de la mochila. Todo lo afinable aquí; `Sensacion3D.ACTIVA = false` apaga los pops, deslizamientos y destellos pero NO los sonidos.
static var DB_NO_PUEDES: float = -14.0          ## Enter sobre un material o un objeto clave
static var DB_PAGINA: float = -14.0             ## cambiar de pestaña
static var T_ANILLO_S: float = 0.08             ## el aro dorado se desliza de un hueco al otro
static var T_PAGINA_S: float = 0.12             ## el contenido de la pestaña entra desde un lado
static var DESPLAZ_PAGINA_PX: float = 12.0
static var T_FUNDIDO_ICONO_S: float = 0.1       ## el icono del detalle funde al cambiar de objeto
static var T_BRILLO_NUEVO_S: float = 0.4        ## el hueco del objeto recién llegado brilla
static var T_ORO_S: float = 0.3                 ## el contador de oro cuenta hacia el valor nuevo
static var POP_ORO: float = 1.2                 ## escala inicial del pop del contador

var abierta: bool = false
var pestana: int = INDICE_INVENTARIO
var filtro: int = 0                                ## 2/12: índice en FILTROS (se recuerda entre aperturas)
var orden: int = 0                                 ## 2/12: índice en ORDENES (se recuerda entre aperturas)
var _vistos: Dictionary = {}                       ## 2/12: id -> true de lo que ya has mirado; lo que llega y no está aquí lleva el punto de «nuevo»
var _vistos_listos: bool = false                   ## al montar, lo que ya llevas no cuenta como nuevo
var _chips: Chips = null
var _anillo: Anillo = null                       ## el aro dorado del hueco elegido (un control aparte por encima de la rejilla)
var _anillo_colocado: bool = false
var _tw_anillo: Tween = null
var _tw_pagina: Tween = null
var _tw_oro: Tween = null
var _oro_valor: int = 0
var _cuentas: Dictionary = {}                    ## id -> cantidad en la mochila tras el último refresco (para ver qué objeto es nuevo)
var _velo: ColorRect
var _marco: Control
var _fondo: Control
var _barra: Control
var _cuerpo: Control
var _pag_inv: Control
var _pag_vest: PaginaVestuario                     ## 12/11: la pestaña Vestuario (atuendos)
var _pag_mis: Control
var _pag_mapa: PaginaMapa                          ## 13/11: la pestaña Mapa
var _pag_est: Control                              ## A3: la pestaña Estadísticas (dos columnas: la partida y este nivel)
var _pag_best: PaginaBestiario                     ## 2/12 (tanda 3): la página del Bestiario
var _col_total: GridContainer
var _col_nivel: GridContainer
var _pie_est: Label
var _rejilla: Control
var _huecos: Array = []                            ## los huecos del ZURRÓN (COLUMNAS × FILAS, creados una vez)
var _bolsillo: Control                             ## 2/12: las hebillas del bolsillo
var _hebillas: Array = []
var _cordel: Control                               ## 2/12: el cordel de objetos clave
var _nudos: Array = []
var _de_pila: Array = []                           ## 2/12: el hueco (hebilla, del zurrón o del cordel) de cada pila de `_pilas`, en el mismo orden
var _aviso_bolsa: String = ""                      ## 2/12: lo que dice el detalle tras un «no puedes» («El bolsillo está lleno…»)
var _fondo_bolsa: Control = null
var _detalle: Control
var _pie_huecos: Label
var _savia: SaviaMenu                             ## 24/11: la gota de savia partida en tres (fragmentos que llevas y los que faltan), arriba a la derecha de la página de inventario
var _tintero: TinteroMenu                         ## 24/11: el tintero de escriba partido en tres, junto a la savia
var _oro: Label
var _sel: int = -1                                 ## índice de pila elegida (0 = la primera), -1 = ninguna
var _pilas: Array = []
var _diario: DiarioMisiones = null
var _tween: Tween = null
var _pausado_por_mi: bool = false
var _consumibles: Consumibles = Consumibles.new() ## solo para equipar (lo que cambia es `Estado`, y el HUD lo oye)


func _ready() -> void:
	layer = 30
	process_mode = Node.PROCESS_MODE_ALWAYS
	_velo = ColorRect.new()
	_velo.color = Color(0, 0, 0, 0)
	_velo.set_anchors_preset(Control.PRESET_FULL_RECT)
	_velo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_velo.visible = false
	add_child(_velo)
	_marco = Control.new()
	_marco.theme = TemaInterfaz.tema()
	_marco.size = Vector2(ANCHO, ALTO)
	_marco.visible = false
	_marco.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_marco)
	_fondo = Fondo.new()
	_fondo.menu = self
	_fondo.size = Vector2(ANCHO, ALTO)
	_marco.add_child(_fondo)
	# 2/12 (tanda 3): en lugar de la barra de pestañas, las cintas del libro (solo se ven en las páginas del libro).
	_barra = Cintas.new()
	_barra.menu = self
	_barra.position = Vector2(LIBRO_LAMINA.position.x, LIBRO_LAMINA.position.y + 6.0 - CINTA_ASOMA - 14.0)
	_barra.size = Vector2(LIBRO_LAMINA.size.x, CINTA_ASOMA + 16.0)
	_marco.add_child(_barra)
	_cuerpo = Control.new()
	_cuerpo.position = CUERPO_POS
	_cuerpo.size = CUERPO_TAM
	_cuerpo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_marco.add_child(_cuerpo)
	_construir_inventario()
	_construir_vestuario()
	_construir_misiones()
	_construir_estadisticas()
	_pag_best = PaginaBestiario.new()
	_pag_best.size = CUERPO_TAM
	_pag_best.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cuerpo.add_child(_pag_best)
	_pag_mapa = PaginaMapa.new()
	_pag_mapa.menu = self
	_pag_mapa.size = CUERPO_TAM
	_pag_mapa.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cuerpo.add_child(_pag_mapa)
	get_viewport().size_changed.connect(_colocar)
	Estado.i().cambiado.connect(_al_cambiar_mochila)
	_tomar_vistos()
	_mostrar_pagina()


## Lo que ya llevas cuando se monta el menú (al cargar el nivel) no es «nuevo»; lo que llegue después, sí, aunque el menú aún no se haya abierto.
func _tomar_vistos() -> void:
	for id in Estado.i().items.keys():
		_vistos[String(id)] = true
	_vistos_listos = true


func _exit_tree() -> void:
	if _tween != null and _tween.is_valid():
		_tween.kill()
	if _pausado_por_mi and is_inside_tree():
		get_tree().paused = false
	var e: Estado = Estado.i()
	if e.cambiado.is_connected(_al_cambiar_mochila):
		e.cambiado.disconnect(_al_cambiar_mochila)
	if _diario != null and is_instance_valid(_diario):
		_diario.free()                              # no está en el árbol: no lo libera nadie más
		_diario = null


## --- Construcción de las páginas ---

func _construir_inventario() -> void:
	_pag_inv = Control.new()
	_pag_inv.size = CUERPO_TAM
	_pag_inv.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cuerpo.add_child(_pag_inv)
	# 2/12 (tanda 2): primero el dibujo de los tres sitios (bolsillo, zurrón, cordel), debajo de todo.
	var fondo_bolsa := FondoBolsa.new()
	fondo_bolsa.menu = self
	fondo_bolsa.size = Vector2(ANCHO_IZQ, CUERPO_TAM.y)
	_pag_inv.add_child(fondo_bolsa)
	_fondo_bolsa = fondo_bolsa
	_bolsillo = Control.new()
	_bolsillo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bolsillo.position = BOLSILLO_POS + Vector2(14.0, BOLSILLO_Y_HEBILLAS)
	_bolsillo.size = Vector2(float(Estado.HEBILLAS) * (TAM_HEBILLA + SEP_HEBILLA), TAM_HEBILLA)
	_pag_inv.add_child(_bolsillo)
	_rejilla = Control.new()
	_rejilla.size = Vector2(float(COLUMNAS) * (TAM_HUECO + SEP_HUECO) - SEP_HUECO, float(FILAS) * (TAM_HUECO + SEP_HUECO) - SEP_HUECO)
	_rejilla.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rejilla.position = Vector2(6.0, ZURRON_Y + ALTO_CHIPS + 6.0)
	_pag_inv.add_child(_rejilla)
	# Encima de la rejilla del zurrón, los filtros (Todo · Materiales · Frascos · Otros) con cuántos hay de cada.
	_chips = Chips.new()
	_chips.menu = self
	_chips.position = Vector2(6.0, ZURRON_Y + 8.0)
	_chips.size = Vector2(_rejilla.size.x, ALTO_CHIPS - 6.0)
	_pag_inv.add_child(_chips)
	_cordel = Control.new()
	_cordel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cordel.position = Vector2(100.0, CORDEL_Y + 5.0)
	_cordel.size = Vector2(ANCHO_IZQ - 100.0, TAM_CORDEL)
	_pag_inv.add_child(_cordel)
	# A la derecha del bolsillo: los huecos que usas y el orden del zurrón, y el oro (moneda + cifra).
	_pie_huecos = BolsaUI._etiqueta(14)
	_pie_huecos.position = Vector2(BOLSILLO_TAM.x + 16.0, 34.0)
	_pag_inv.add_child(_pie_huecos)
	_savia = SaviaMenu.new()
	_savia.name = "SaviaMenu"
	_savia.position = Vector2(CUERPO_TAM.x - _savia.size.x, -84.0)        # 24/11 (Pablo, «de momento en una esquina»): arriba a la derecha, junto al título de la bolsa
	_pag_inv.add_child(_savia)
	_tintero = TinteroMenu.new()                     # 24/11: el tintero de escriba, a la izquierda de la savia
	_tintero.name = "TinteroMenu"
	_tintero.position = Vector2(_savia.position.x - _tintero.size.x - 10.0, _savia.position.y)
	_pag_inv.add_child(_tintero)
	var moneda := BolsaUI.Moneda.new()
	moneda.position = Vector2(BOLSILLO_TAM.x + 16.0, 8.0)
	_pag_inv.add_child(moneda)
	_oro = BolsaUI._etiqueta(20)
	_oro.position = Vector2(BOLSILLO_TAM.x + 54.0, 5.0)
	_oro.tooltip_text = "Oro"
	_pag_inv.add_child(_oro)
	_detalle = Detalle.new()
	_detalle.menu = self
	_detalle.position = Vector2(CUERPO_TAM.x - ANCHO_DETALLE, 0.0)
	_detalle.size = Vector2(ANCHO_DETALLE, CUERPO_TAM.y)
	_pag_inv.add_child(_detalle)


func _construir_vestuario() -> void:
	_pag_vest = PaginaVestuario.new()
	_pag_vest.menu = self
	_pag_vest.size = CUERPO_TAM
	_cuerpo.add_child(_pag_vest)


func _construir_misiones() -> void:
	_pag_mis = Control.new()
	_pag_mis.size = CUERPO_TAM
	_pag_mis.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cuerpo.add_child(_pag_mis)
	_diario = DiarioMisiones.new()
	_diario.montar_en(_pag_mis, CUERPO_TAM)
	# 2/12 (tanda 3): la lista en la página izquierda y la ficha en la derecha; el lomo del libro las separa (ya no hace falta la raya).
	_diario._ficha.position.x = LOMO_DER + 6.0
	_diario._ficha.size.x = CUERPO_TAM.x - LOMO_DER - 6.0


## A3: dos columnas en el tema del pergamino: «Tu partida» (`Estadisticas.total`) y «Este nivel» (`Estadisticas.por_nivel`), y debajo el desglose por tipo de enemigo y elemento.
func _construir_estadisticas() -> void:
	_pag_est = Control.new()
	_pag_est.size = CUERPO_TAM
	_pag_est.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cuerpo.add_child(_pag_est)
	for k in range(2):                              # 2/12 (tanda 3): una columna por página del libro (el lomo las separa)
		var x: float = 6.0 if k == 0 else LOMO_DER + 8.0
		var titulo: Label = BolsaUI._etiqueta(20)
		titulo.text = "Tu partida" if k == 0 else "Este nivel"
		titulo.position = Vector2(x, 0.0)
		_pag_est.add_child(titulo)
		var rejilla := GridContainer.new()
		rejilla.columns = 2
		rejilla.add_theme_constant_override("h_separation", 24)
		rejilla.add_theme_constant_override("v_separation", 8)
		rejilla.position = Vector2(x, 38.0)
		rejilla.custom_minimum_size = Vector2(LOMO_IZQ - 20.0, 0.0)
		_pag_est.add_child(rejilla)
		if k == 0:
			_col_total = rejilla
		else:
			_col_nivel = rejilla
	_pie_est = BolsaUI._etiqueta(14)
	_pie_est.position = Vector2(LOMO_DER + 8.0, CUERPO_TAM.y - 62.0)        # 2/12 (tanda 3): en la página derecha, sin cruzar el lomo
	_pie_est.size = Vector2(CUERPO_TAM.x - LOMO_DER - 14.0, 56.0)
	_pie_est.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_pag_est.add_child(_pie_est)
	_refrescar_estadisticas()


## Las cifras de la pestaña: {"total": [[etiqueta, valor], …], "nivel": […]}. Es lo que se dibuja (y lo que miran las pruebas).
func estadisticas_filas() -> Dictionary:
	var n: Dictionary = Estadisticas.por_nivel.duplicate(true)
	n["segundos"] = Estadisticas.segundos_nivel()
	return {"total": Estadisticas.filas(Estadisticas.a_dic()), "nivel": Estadisticas.filas(n)}


func _refrescar_estadisticas() -> void:
	if _col_total == null:
		return
	var f: Dictionary = estadisticas_filas()
	for par in [[_col_total, f["total"]], [_col_nivel, f["nivel"]]]:
		var rejilla: GridContainer = par[0]
		for h in rejilla.get_children():
			rejilla.remove_child(h)
			h.queue_free()
		for fila in (par[1] as Array):
			var a: Label = BolsaUI._etiqueta(16)
			a.text = String(fila[0])
			a.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			rejilla.add_child(a)
			var b: Label = BolsaUI._etiqueta(16)
			b.text = String(fila[1])
			b.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			rejilla.add_child(b)
	var partes: PackedStringArray = []
	var en: Dictionary = Estadisticas.total["enemigos"]
	if not en.is_empty():
		var l: PackedStringArray = []
		for k in en.keys():
			l.append("%s %d" % [String(k), int(en[k])])
		partes.append("Vencidos: " + ", ".join(l))
	var he: Dictionary = Estadisticas.total["hechizos"]
	if not he.is_empty():
		var l2: PackedStringArray = []
		for k in he.keys():
			l2.append("%s %d" % [String(k), int(he[k])])
		partes.append("Hechizos: " + ", ".join(l2))
	_pie_est.text = "\n".join(partes) if not partes.is_empty() else "Aún no has contado nada: sal a pelear."


## --- Datos (y lo que usan las pruebas) ---

func pestana_id() -> String:
	return String((PESTANAS[pestana] as Dictionary)["id"])


## 2/12: ya no quedan pestañas «Próximamente»; se conserva para las pruebas y por si vuelve alguna a medio hacer.
func funcional(i: int) -> bool:
	return i >= 0 and i < PESTANAS.size()


func filtro_id() -> String:
	return String((FILTROS[filtro] as Dictionary)["id"])


func orden_id() -> String:
	return String((ORDENES[orden] as Dictionary)["id"])


## 2/12 (tanda 2): ¿va `id` al zurrón? Todo lo que llevas menos lo del bolsillo, lo del cordel y las piezas de mejora (que también cuelgan del cordel).
static func va_al_zurron(id: String, e: Estado) -> bool:
	return e.cuenta(id) > 0 and not e.en_bolsillo(id) and not Objetos.va_al_cordel(id) and not Objetos.es_pieza(id)


## Lo que cuelga del cordel: los objetos clave de la tabla (los tengas o no: los que no, en silueta) y luego las piezas de mejora que lleves
## (menos los fragmentos de savia y de tintero, que tienen su gota y su cuenco arriba). Como mucho `MAX_CORDEL`.
static func ids_cordel(e: Estado) -> Array:
	var r: Array = Objetos.cordel()
	for id in e.items.keys():
		var s: String = String(id)
		if Objetos.es_pieza(s) and s != SaviaMenu.FRAGMENTO and s != TinteroMenu.FRAGMENTO and not r.has(s):
			r.append(s)
	return r.slice(0, MAX_CORDEL)


## Huecos de la mochila que ocupa lo del bolsillo (el bolsillo es dónde va, no sitio extra).
static func huecos_bolsillo(e: Estado) -> int:
	var n: int = 0
	for id in e.bolsillo:
		if String(id) != "" and e.cuenta(String(id)) > 0:
			n += int(ceil(float(e.cuenta(String(id))) / float(Objetos.pila(String(id)))))
	return n


## Cuántos objetos distintos de cada filtro hay EN EL ZURRÓN: {todo: n, pociones: n, …}.
func cuentas_filtro() -> Dictionary:
	var r: Dictionary = {}
	for f in FILTROS:
		r[String(f["id"])] = 0
	var e: Estado = Estado.i()
	for id in e.items.keys():
		if not va_al_zurron(String(id), e):
			continue
		r["todo"] = int(r["todo"]) + 1
		var cat: String = Objetos.categoria(String(id))
		if r.has(cat):
			r[cat] = int(r[cat]) + 1
	return r


## F (o un clic en un filtro): cambia el filtro. `i` < 0 = el siguiente.
func cambiar_filtro(i: int = -1) -> void:
	var n: int = FILTROS.size()
	var nuevo: int = (filtro + 1) % n if i < 0 else clampi(i, 0, n - 1)
	if nuevo == filtro:
		return
	filtro = nuevo
	_sel = -1
	_refrescar(false)
	if abierta:
		Sfx.play_ui("ui_tick")
	if _chips != null:
		_chips.queue_redraw()


## R: cambia el orden (tipo → nombre → cantidad).
func cambiar_orden() -> void:
	orden = (orden + 1) % ORDENES.size()
	_refrescar(false)
	if abierta:
		Sfx.play_ui("ui_tick")


## ¿Lleva el punto de «nuevo» el objeto `id`? (llegó y aún no lo has elegido).
func es_nuevo(id: String) -> bool:
	return _vistos_listos and not _vistos.has(id)


## ¿Hay algo nuevo sin mirar? (el punto de la pestaña Inventario).
func hay_nuevo() -> bool:
	for id in Estado.i().items.keys():
		if es_nuevo(String(id)):
			return true
	return false


## Las pilas del ZURRÓN en el orden y con el filtro de ahora.
func _pilas_filtradas() -> Array:
	var e: Estado = Estado.i()
	var cat: String = String((FILTROS[filtro] as Dictionary)["cat"])
	var items: Dictionary = {}
	for id in e.items.keys():
		if not va_al_zurron(String(id), e):
			continue
		if cat == "" or Objetos.categoria(String(id)) == cat:
			items[id] = e.items[id]
	var p: Array = BolsaUI.ordenar(items)
	match orden_id():
		"nombre":
			p.sort_custom(func(a: Array, b: Array) -> bool:
				var na: String = Objetos.nombre(String(a[0]))
				var nb: String = Objetos.nombre(String(b[0]))
				return na < nb if na != nb else int(a[1]) > int(b[1]))
		"cantidad":
			p.sort_custom(func(a: Array, b: Array) -> bool:
				if int(a[1]) != int(b[1]):
					return int(a[1]) > int(b[1])
				return Objetos.nombre(String(a[0])) < Objetos.nombre(String(b[0])))
	return p


## Vestuario (12/11): el atuendo elegido en la pestaña ("" si no hay).
func atuendo_elegido() -> String:
	return _pag_vest.id_elegido() if _pag_vest != null else ""


## Vestuario (12/11): se pone el atuendo `id` en la jugadora del árbol (Atuendos.poner: quita lo puesto y pone sus prendas). false (y «no puedes») si no se
## tiene, no hay jugadora o alguna prenda no carga.
func ponerse_atuendo(id: String) -> bool:
	var pj: Node = Atuendos.pj_de(get_tree()) if is_inside_tree() else null
	if pj == null or not Atuendos.tiene(id) or not Atuendos.poner(pj, id):
		Sfx.play_ui("no_puedes_ui", DB_NO_PUEDES)
		if _pag_vest != null:
			_pag_vest.queue_redraw()
		return false
	Sfx.play_ui("ui_equipar")
	if _pag_vest != null:
		_pag_vest.queue_redraw()
	return true


## Las pilas de la mochila en el orden del menú: [[id, cantidad], ...].
func pilas() -> Array:
	return _pilas


func elegido() -> int:
	return _sel


## El hueco que enseña la pila `i` de `pilas()`: una hebilla del bolsillo, un hueco del zurrón o un nudo del cordel (2/12).
func hueco(i: int) -> BolsaUI.Hueco:
	return _de_pila[i] as BolsaUI.Hueco if i >= 0 and i < _de_pila.size() else null


## Dónde está la pila `i`: "bolsillo", "zurron" o "cordel" ("" si no hay).
func zona(i: int) -> String:
	var h: BolsaUI.Hueco = hueco(i)
	if h == null:
		return ""
	if _hebillas.has(h):
		return "bolsillo"
	return "cordel" if _nudos.has(h) else "zurron"


## Todos los huecos de la página (hebillas, zurrón y cordel).
func _todos_huecos() -> Array:
	return _hebillas + _huecos + _nudos


## La esquina del hueco `h` dentro de la página de inventario (sus padres cuelgan directamente de ella).
static func pos_en_pagina(h: Control) -> Vector2:
	return h.position + (h.get_parent() as Control).position


## Lo que enseña el panel de detalle del objeto elegido: {id, nombre, calidad, tipo, desc, usos, cantidad, equipado}. {} si no hay ninguno.
func detalle() -> Dictionary:
	if _sel < 0 or _sel >= _pilas.size():
		return {}
	var id: String = String(_pilas[_sel][0])
	var cal: String = MarcoCalidad.normalizar(BolsaUI.calidad_de(id))
	return {"id": id, "nombre": Objetos.nombre(id), "calidad": cal, "tipo": tipo_texto(id), "desc": Objetos.descripcion(id), "usos": usos_de(id),
		"cantidad": Estado.i().cuenta(id), "equipado": Objetos.es_consumible(id) and _consumibles.equipado() == id,
		"en_cofre": Estado.i().en_almacen(id), "zona": zona(_sel), "aviso": _aviso_bolsa}


## «Usos conocidos» de verdad (2/12): las frases de la tabla que no prometen algo «próximamente», más las recetas YA CONOCIDAS en las que entra
## (`Sintesis.recetas_que_usan`, sin descubrir ninguna). Antes las bayas decían «Ingrediente de síntesis (próximamente)» con la síntesis ya hecha.
static func usos_de(id: String) -> Array:
	var r: Array = []
	for u in Objetos.usos(id):
		if not String(u).to_lower().contains("próximamente"):
			r.append(String(u))
	var recetas: Array = Sintesis.recetas_que_usan(id)
	if not recetas.is_empty():
		var nombres: PackedStringArray = []
		for rid in recetas:
			nombres.append(Sintesis.nombre_receta(String(rid)))
		r.append("Entra en: " + ", ".join(nombres))
	return r


## «Material común», «Consumible», «Objeto clave»… (como el «Material común» de la referencia).
static func tipo_texto(id: String) -> String:
	var cal: String = MarcoCalidad.normalizar(BolsaUI.calidad_de(id))
	var nombre_cal: String = String((Objetos.CALIDADES[cal] as Dictionary)["nombre"]).to_lower()
	match Objetos.categoria(id):
		"pociones":
			return "Consumible" if cal == Objetos.CALIDAD_COMUN else "Consumible %s" % nombre_cal
		"clave":
			return "Objeto clave"
	return "Material %s" % nombre_cal


## Un color para el texto de calidad que se lea sobre pergamino.
static func color_tipo(cal: String) -> Color:
	match MarcoCalidad.normalizar(cal):
		Objetos.CALIDAD_EPICO:
			return Color(0.45, 0.18, 0.74)
		Objetos.CALIDAD_LEGENDARIO:
			return Color(0.66, 0.42, 0.04)
	return TINTA_SUAVE


func pista() -> String:
	match pestana:
		INDICE_INVENTARIO:
			return TemaInterfaz.pie([["Q/E", "página"], ["↑↓←→", "elegir"], ["Enter", "equipar"], ["X", "sacar"], ["F", "filtrar"], ["R", "ordenar"], ["I / Esc", "cerrar"]])
		INDICE_VESTUARIO:
			return TemaInterfaz.pie([["Q/E", "página"], ["←→", "elegir"], ["Enter", "ponerse"], ["T", "glifos"], ["Esc", "cerrar"]])
		INDICE_MISIONES:
			return TemaInterfaz.pie([["Q/E", "página"], ["↑↓", "elegir"], ["Enter", "seguir"], ["T", "glifos"], ["J / Esc", "cerrar"]])
		INDICE_MAPA:
			return TemaInterfaz.pie([["Q/E", "página"], ["T", "glifos"], ["M / Esc", "cerrar"]])
	return TemaInterfaz.pie([["Q/E", "página"], ["T", "glifos"], ["Esc", "cerrar"]])


## 2/12 (tanda 3): ¿la pestaña `i` (por defecto la de ahora) es una página del libro verde? Desde que el menú entero es el libro (Pablo, 2/12), todas lo son;
## se conserva por si vuelve una sección que no lo sea.
func es_libro(_i: int = -1) -> bool:
	return true


## El índice de la pestaña con ese id (-1 si no hay).
static func indice_de(id: String) -> int:
	for i in range(PESTANAS.size()):
		if String((PESTANAS[i] as Dictionary)["id"]) == id:
			return i
	return -1


## LA CINTA GLIFOS (o T con el libro abierto): cierra estas páginas y abre el libro de hechizos del nivel (el nuevo, `LibroRojo`, si lo hay; si no, el de siempre).
## false si no hay lanzador (las pruebas sueltas) o el libro no se abre (en combate, por ejemplo: lo avisa él).
func ir_a_glifos() -> bool:
	if not is_inside_tree():
		return false
	var lz: Node = get_tree().get_first_node_in_group("spellcaster")
	if lz == null:
		return false
	cerrar()
	if lz.has_method("tiene_libro_nuevo") and bool(lz.call("tiene_libro_nuevo")):
		var nuevo: Node = lz.get("libro_rojo")
		nuevo.call("abrir")
		return bool(nuevo.get("abierto"))
	var viejo: Node = lz.get("libro")
	if viejo != null and viejo.has_method("_open"):
		viejo.call("_open")
		return bool(viejo.get("is_open"))
	return false


## LAS CINTAS (2/12, tanda 3): dónde asoma cada una por encima del borde superior del libro, centradas en `centro_x`, a escala `k`. [{id, nombre, color, rect}];
## `rect` es la parte que se VE (y se pulsa), de `CINTA_ASOMA` de alto; la elegida asoma 10 px más.
static func rects_cintas(centro_x: float, y_borde: float, actual: String, k: float = 1.0) -> Array:
	var total: float = float(CINTAS.size()) * CINTA_ANCHO * k + float(CINTAS.size() - 1) * CINTA_SEP * k
	var x: float = centro_x - total * 0.5
	var r: Array = []
	for c in CINTAS:
		var alto: float = (CINTA_ASOMA + (10.0 if String(c["id"]) == actual else 0.0)) * k
		r.append({"id": String(c["id"]), "nombre": String(c["nombre"]), "color": c["color"], "rect": Rect2(Vector2(x, y_borde - alto), Vector2(CINTA_ANCHO * k, alto))})
		x += (CINTA_ANCHO + CINTA_SEP) * k
	return r


## Dibuja las cintas en `c` (antes que la lámina del libro, que tapa su arranque): una tira de tela con la punta en cola de golondrina y su rótulo.
static func dibujar_cintas(c: CanvasItem, centro_x: float, y_borde: float, actual: String, k: float = 1.0) -> void:
	var f: Font = TemaInterfaz.fuente()
	for d in rects_cintas(centro_x, y_borde, actual, k):
		var r: Rect2 = d["rect"]
		var col: Color = d["color"]
		var elegida: bool = String(d["id"]) == actual
		if not elegida:
			col = col.darkened(0.18)
		var muesca: float = 7.0 * k
		var abajo: float = r.end.y + 26.0 * k            # la cinta sigue por debajo del borde (la tapa la lámina)
		var poli := PackedVector2Array([Vector2(r.position.x, r.position.y), Vector2(r.position.x + r.size.x * 0.5, r.position.y + muesca),
			Vector2(r.end.x, r.position.y), Vector2(r.end.x, abajo), Vector2(r.position.x, abajo)])
		c.draw_colored_polygon(poli, col)
		c.draw_polyline(poli + PackedVector2Array([poli[0]]), col.darkened(0.35), 1.5 * k, true)
		if elegida:
			c.draw_line(Vector2(r.position.x + 4.0 * k, r.position.y + muesca + 3.0 * k), Vector2(r.position.x + 4.0 * k, abajo), Color(1, 1, 1, 0.35), 2.0 * k)
		c.draw_string(f, Vector2(r.position.x, r.end.y - 7.0 * k), String(d["nombre"]), HORIZONTAL_ALIGNMENT_CENTER, r.size.x, int(round(13.0 * k)),
			Color(1.0, 0.96, 0.86) if elegida else Color(1.0, 0.94, 0.82, 0.85))


## La cinta bajo el punto `p` ("" si ninguna).
static func cinta_en(p: Vector2, centro_x: float, y_borde: float, actual: String, k: float = 1.0) -> String:
	for d in rects_cintas(centro_x, y_borde, actual, k):
		if (d["rect"] as Rect2).has_point(p):
			return String(d["id"])
	return ""


## Una cinta pulsada: «glifos» va al libro de hechizos; las demás, a su página.
func elegir_cinta(id: String) -> void:
	if id == "glifos":
		ir_a_glifos()
	elif indice_de(id) >= 0:
		if abierta:
			cambiar_pestana(indice_de(id))
		else:
			abrir(indice_de(id))


## Con el libro de hechizos NUEVO abierto (pausa el árbol), I, J o M lo cierran sin lanzar para abrir aquí. true si lo cerró.
func _cerrar_libro_nuevo() -> bool:
	if not is_inside_tree():
		return false
	var lz: Node = get_tree().get_first_node_in_group("spellcaster")
	if lz == null or not lz.has_method("libro_nuevo_abierto") or not bool(lz.call("libro_nuevo_abierto")):
		return false
	var libro: Node = lz.get("libro_rojo")
	if libro.has_method("en_combate") and bool(libro.call("en_combate")):
		return false                                # 2/12 (Pablo): en combate el libro es solo glifos y chuletas; de ahí no se sale a otras secciones
	libro.call("cerrar", false)
	return true


## --- Abrir, cerrar, cambiar de pestaña ---

func alternar() -> void:
	if abierta:
		cerrar()
	else:
		abrir()


func abrir(p_pestana: int = INDICE_INVENTARIO) -> void:
	if abierta:
		cambiar_pestana(p_pestana)
		return
	if is_inside_tree() and get_tree().paused and not _cerrar_libro_nuevo():
		return                                      # con otra pantalla que ya pausa (un cofre, la muerte) no se abre encima; el libro de hechizos nuevo se cierra y deja paso
	if _libro_abierto():
		return                                      # M6: el libro no pausa (solo ralentiza el tiempo): con él abierto tampoco se abre la mochila encima
	abierta = true
	pestana = clampi(p_pestana, 0, PESTANAS.size() - 1)
	_refrescar(false)                               # al abrir no se anima nada (ni «objeto nuevo» por lo que llegó con el menú cerrado)
	_mostrar_pagina()
	if is_inside_tree():
		get_tree().paused = true
		_pausado_por_mi = true
		Sfx.play_ui("bolsa" if pestana == INDICE_INVENTARIO else "libro_abre")      # M1: abrir por la bolsa suena a bolsa; por las demás secciones, a libro
	_animar(true)
	var h: BolsaUI.Hueco = hueco(_sel) if pestana == INDICE_INVENTARIO else null
	if h != null and h.id != "":
		h.pop()                                     # M1: el hueco elegido entra con un pop


func cerrar() -> void:
	if not abierta:
		return
	var era_libro: bool = pestana != INDICE_INVENTARIO
	abierta = false
	if _pausado_por_mi and is_inside_tree():
		get_tree().paused = false
	_pausado_por_mi = false
	if is_inside_tree():
		if era_libro:
			Sfx.play_ui("libro_cierra")
		else:
			Sfx.play_ui("bolsa", INF, 0.85)
	_animar(false)


## ¿Está abierto el libro de hechizos? (lo dice el lanzador; sin él, por ejemplo en las pruebas sueltas, no).
func _libro_abierto() -> bool:
	if not is_inside_tree():
		return false
	var lanz: Node = get_tree().get_first_node_in_group("spellcaster")
	return lanz != null and lanz.has_method("libro_abierto") and bool(lanz.call("libro_abierto"))


func cambiar_pestana(i: int) -> void:
	var n: int = PESTANAS.size()
	var antes: int = pestana
	pestana = ((i % n) + n) % n
	_mostrar_pagina()
	if pestana != antes and abierta and is_inside_tree():
		Sfx.play_ui("pagina", DB_PAGINA)            # M2 (2/12: la bolsa también es una sección del libro: siempre es pasar de página)
		_entrada_pagina(1.0 if pestana > antes else -1.0)


## M2: el contenido de la pestaña nueva entra desde `DESPLAZ_PAGINA_PX` px al lado de donde viene (`dir` > 0: llega por la derecha).
func _entrada_pagina(dir: float) -> void:
	if _tw_pagina != null and _tw_pagina.is_valid():
		_tw_pagina.kill()
	_cuerpo.position = CUERPO_POS
	_cuerpo.modulate.a = 1.0
	if not Sensacion3D.ACTIVA:
		return
	_cuerpo.position.x = CUERPO_POS.x + DESPLAZ_PAGINA_PX * dir
	_cuerpo.modulate.a = 0.4
	_tw_pagina = create_tween().set_ignore_time_scale(true).set_pause_mode(Tween.TWEEN_PAUSE_PROCESS).set_parallel(true)
	_tw_pagina.tween_property(_cuerpo, "position:x", CUERPO_POS.x, T_PAGINA_S).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_tw_pagina.tween_property(_cuerpo, "modulate:a", 1.0, T_PAGINA_S)


## Q/E: la sección anterior o siguiente del libro, dando la vuelta (2/12: la bolsa también es una sección).
func siguiente_pestana(paso: int) -> void:
	cambiar_pestana(posmod(pestana + paso, PESTANAS.size()))


func _mostrar_pagina() -> void:
	if _pag_inv == null:
		return
	_pag_inv.visible = pestana == INDICE_INVENTARIO
	if _pag_vest != null:
		_pag_vest.visible = pestana == INDICE_VESTUARIO
		if _pag_vest.visible:
			_pag_vest.queue_redraw()
	_pag_mis.visible = pestana == INDICE_MISIONES
	if _pag_mapa != null:
		_pag_mapa.visible = pestana == INDICE_MAPA
		if _pag_mapa.visible:
			_pag_mapa.queue_redraw()
	if _pag_est != null:
		_pag_est.visible = pestana == INDICE_ESTADISTICAS
		if _pag_est.visible:
			_refrescar_estadisticas()
	if _pag_best != null:
		_pag_best.visible = pestana == INDICE_BESTIARIO
		if _pag_best.visible:
			_pag_best.queue_redraw()
	_barra.visible = es_libro()
	_fondo.queue_redraw()
	_barra.queue_redraw()


func _colocar() -> Vector2:
	if _marco == null:
		return Vector2.ZERO
	var vista: Vector2 = get_viewport().get_visible_rect().size
	var escala: float = minf(1.0, minf((vista.x - 16.0) / ANCHO, (vista.y - 16.0) / ALTO))
	_marco.scale = Vector2(escala, escala)
	_marco.pivot_offset = Vector2.ZERO
	var reposo: Vector2 = ((vista - Vector2(ANCHO, ALTO) * escala) * 0.5).round()
	if abierta and (_tween == null or not _tween.is_running()):
		_marco.position = reposo
	return reposo


func _animar(abre: bool) -> void:
	if _tween != null and _tween.is_valid():
		_tween.kill()
	var reposo: Vector2 = _colocar()
	_tween = create_tween().set_ignore_time_scale(true).set_pause_mode(Tween.TWEEN_PAUSE_PROCESS).set_parallel(true)
	if abre:
		_marco.visible = true
		_velo.visible = true
		_velo.mouse_filter = Control.MOUSE_FILTER_STOP
		_marco.mouse_filter = Control.MOUSE_FILTER_PASS
		_marco.position = reposo + Vector2(0.0, SUBIDA_PX)
		_marco.modulate.a = 0.0
		_velo.color.a = 0.0
		_tween.tween_property(_marco, "position", reposo, T_ABRIR_S).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		_tween.tween_property(_marco, "modulate:a", 1.0, T_ABRIR_S * 0.7)
		_tween.tween_property(_velo, "color:a", ALPHA_VELO, T_ABRIR_S)
	else:
		_velo.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_tween.tween_property(_marco, "position", reposo + Vector2(0.0, SUBIDA_PX), T_CERRAR_S).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
		_tween.tween_property(_marco, "modulate:a", 0.0, T_CERRAR_S)
		_tween.tween_property(_velo, "color:a", 0.0, T_CERRAR_S)
		_tween.chain().tween_callback(_ocultar)


func _ocultar() -> void:
	if abierta:
		return
	_marco.visible = false
	_velo.visible = false


## --- Teclado ---

func _input(event: InputEvent) -> void:
	var k := event as InputEventKey
	if k == null or not k.pressed or k.echo or k.alt_pressed or k.ctrl_pressed or k.meta_pressed:
		return
	if k.is_action("mochila"):
		get_viewport().set_input_as_handled()
		if abierta and pestana != INDICE_INVENTARIO:
			cambiar_pestana(INDICE_INVENTARIO)
		else:
			alternar()
	elif k.is_action("misiones") or k.is_action("mapa"):
		# J abre el libro en Misiones y M en Mapa (2/12, tanda 3); otra vez la misma tecla en su página, cierra.
		get_viewport().set_input_as_handled()
		var destino: int = INDICE_MISIONES if k.is_action("misiones") else INDICE_MAPA
		if abierta and pestana != destino:
			cambiar_pestana(destino)
		elif abierta:
			cerrar()
		else:
			abrir(destino)
	elif not abierta:
		return
	elif k.is_action("libro"):
		get_viewport().set_input_as_handled()       # 2/12 (tanda 3): T con la bolsa o el libro abierto va a los glifos (el libro de hechizos)
		ir_a_glifos()
	elif k.is_action("pausa"):
		get_viewport().set_input_as_handled()
		cerrar()
	elif k.is_action("pestana_anterior") or k.keycode == KEY_PAGEUP:
		get_viewport().set_input_as_handled()
		siguiente_pestana(-1)
	elif k.is_action("pestana_siguiente") or k.keycode == KEY_PAGEDOWN:
		get_viewport().set_input_as_handled()
		siguiente_pestana(1)
	elif k.keycode == KEY_UP:
		get_viewport().set_input_as_handled()
		mover(Vector2.UP)
	elif k.keycode == KEY_DOWN:
		get_viewport().set_input_as_handled()
		mover(Vector2.DOWN)
	elif k.keycode == KEY_LEFT:
		get_viewport().set_input_as_handled()
		mover(Vector2.LEFT)
	elif k.keycode == KEY_RIGHT:
		get_viewport().set_input_as_handled()
		mover(Vector2.RIGHT)
	elif k.keycode == KEY_ENTER or k.keycode == KEY_KP_ENTER or k.keycode == KEY_SPACE:
		get_viewport().set_input_as_handled()
		accion()
	elif pestana == INDICE_INVENTARIO and k.keycode == KEY_F:
		get_viewport().set_input_as_handled()
		cambiar_filtro()
	elif pestana == INDICE_INVENTARIO and k.keycode == KEY_R:
		get_viewport().set_input_as_handled()
		cambiar_orden()
	elif pestana == INDICE_INVENTARIO and (k.keycode == KEY_X or k.keycode == KEY_DELETE or k.keycode == KEY_BACKSPACE):
		get_viewport().set_input_as_handled()
		sacar_del_bolsillo()


## Flechas: en Inventario mueven la elección entre los objetos que hay (hebillas, zurrón y cordel: al más cercano en esa dirección, en un cono de ±60°;
## en el borde no se mueve); en Misiones ↑↓ cambian de misión.
func mover(dir: Vector2) -> void:
	if pestana == INDICE_VESTUARIO:
		if dir.x != 0.0 and _pag_vest != null:
			_pag_vest.mover(1 if dir.x > 0.0 else -1)
		return
	if pestana == INDICE_MISIONES:
		if dir.y != 0.0 and _diario != null:
			_diario.mover(1 if dir.y > 0.0 else -1)
		return
	if pestana != INDICE_INVENTARIO or _pilas.is_empty():
		return
	if _sel < 0:
		_elegir(0)
		return
	var desde: Control = hueco(_sel)
	if desde == null:
		return
	var a: Vector2 = pos_en_pagina(desde) + desde.size * 0.5
	var d: Vector2 = dir.normalized()
	var destino: int = _sel
	var mejor: float = INF
	for j in range(_de_pila.size()):
		if j == _sel:
			continue
		var h: Control = _de_pila[j]
		var v: Vector2 = pos_en_pagina(h) + h.size * 0.5 - a
		var largo: float = v.length()
		if largo < 0.001 or v.normalized().dot(d) < 0.5:
			continue
		var coste: float = largo + 1.5 * absf(v.cross(d))
		if coste < mejor:
			mejor = coste
			destino = j
	_elegir(destino)


## Enter / Espacio / segundo clic: en Inventario, equipa el consumible elegido (o, si ya es el equipado, cierra el menú y lo usa); en Misiones sigue la misión.
func accion() -> void:
	if pestana == INDICE_VESTUARIO:
		if _pag_vest != null:
			_pag_vest.ponerse()
		return
	if pestana == INDICE_MISIONES:
		if _diario != null:
			_diario.alternar_seguida()
		return
	var d: Dictionary = detalle()
	if d.is_empty():
		return
	_aviso_bolsa = ""
	if Objetos.es_consumible(String(d["id"])) and String(d["zona"]) == "zurron":
		# 2/12 (tanda 2): un consumible del zurrón va al bolsillo (a la primera hebilla libre) y se equipa. Con el bolsillo lleno, «no puedes».
		al_bolsillo(String(d["id"]))
		return
	if Atuendos.es_atuendo(String(d["id"])):
		# 12/11: un atuendo de la mochila se pone desde aquí también (lo mismo que en Vestuario).
		if ponerse_atuendo(String(d["id"])):
			var ha: BolsaUI.Hueco = hueco(_sel)
			if ha != null:
				ha.pop()
		return
	if not Objetos.es_consumible(String(d["id"])):
		# M3: un material o un objeto clave no se equipa: «no puedes» y el hueco tiembla.
		Sfx.play_ui("no_puedes_ui", DB_NO_PUEDES)
		var hm: BolsaUI.Hueco = hueco(_sel)
		if hm != null:
			hm.temblar()
		return
	var hud: Node = get_tree().get_first_node_in_group("hud_eow") if is_inside_tree() else null
	if bool(d["equipado"]):
		cerrar()
		if hud != null and hud.has_method("usar_equipado"):
			hud.call_deferred("usar_equipado")      # con el árbol ya reanudado (el menú pausaba)
	else:
		if _consumibles.equipar(String(d["id"])):   # (esto emite Estado.cambiado: el refresco actualiza los mismos huecos, no los recrea)
			Sfx.play_ui("ui_equipar")
			var he: BolsaUI.Hueco = hueco(_sel)
			if he != null:
				he.pop()
			if hud != null and hud.has_method("destello_equipado"):
				hud.call("destello_equipado")


## 2/12 (tanda 2): mete el consumible `id` en la primera hebilla libre del bolsillo y lo equipa (Q lo usará). false (con «no puedes», el hueco tiembla y el detalle
## dice por qué) si el bolsillo está lleno o no es un consumible.
func al_bolsillo(id: String) -> bool:
	var e: Estado = Estado.i()
	if not Objetos.es_consumible(id) or (not e.en_bolsillo(id) and not e.bolsillo.has("")):
		_aviso_bolsa = "El bolsillo está lleno: saca uno con [X]" if Objetos.es_consumible(id) else ""
		Sfx.play_ui("no_puedes_ui", DB_NO_PUEDES)
		var hm: BolsaUI.Hueco = hueco(_sel)
		if hm != null:
			hm.temblar()
		if _detalle != null:
			_detalle.mostrar(detalle())
		return false
	e.poner_en_bolsillo(id)                         # (emite Estado.cambiado: el refresco lo pasa a su hebilla y la elección lo sigue)
	_consumibles.equipar(id)
	Sfx.play_ui("ui_equipar")
	for k in range(_pilas.size()):
		if String(_pilas[k][0]) == id and zona(k) == "bolsillo":
			_elegir(k, false)
			hueco(k).pop()
			break
	var hud: Node = get_tree().get_first_node_in_group("hud_eow") if is_inside_tree() else null
	if hud != null and hud.has_method("destello_equipado"):
		hud.call("destello_equipado")
	return true


## 2/12 (tanda 2): X (o Supr) saca del bolsillo el consumible elegido: su hebilla queda libre y él vuelve al zurrón (sigue en la mochila). Si era el equipado,
## Q pasa al siguiente del bolsillo. Fuera del bolsillo, «no puedes».
func sacar_del_bolsillo() -> bool:
	var d: Dictionary = detalle()
	if d.is_empty() or String(d["zona"]) != "bolsillo":
		Sfx.play_ui("no_puedes_ui", DB_NO_PUEDES)
		var hm: BolsaUI.Hueco = hueco(_sel)
		if hm != null:
			hm.temblar()
		return false
	var id: String = String(d["id"])
	_aviso_bolsa = ""
	Estado.i().quitar_de_bolsillo(id)
	if _consumibles.equipado() == id:
		var disp: Array = _consumibles.disponibles()
		if not disp.is_empty() and Estado.i().en_bolsillo(String(disp[0])):
			_consumibles.equipar(String(disp[0]))
	Sfx.play_ui("bolsa", -16.0, 1.2)                # un roce de tela, más bajo y agudo que abrir la bolsa
	return true


## --- Inventario ---

func _al_cambiar_mochila() -> void:
	if abierta:
		_refrescar()


## M3: los 20 huecos se crean UNA vez (`_crear_huecos`) y aquí solo se les cambia el objeto, la cantidad y el bloqueo: así un hueco puede animarse (pop, brillo, temblor)
## sin que el siguiente refresco lo destruya. `animar` = false al abrir el menú (nada de lo que llegó con él cerrado cuenta como nuevo).
func _refrescar(animar: bool = true) -> void:
	if _rejilla == null:
		return
	var e: Estado = Estado.i()
	_poner_oro(e.oro, animar)
	_pie_huecos.text = "%d/%d huecos\norden: %s" % [e.huecos_usados(), e.capacidad, String((ORDENES[orden] as Dictionary)["nombre"])]
	if not _vistos_listos:
		_tomar_vistos()
	if _savia != null:
		_savia.poner(e.cuenta(SaviaMenu.FRAGMENTO), Mejoras.nivel("vida_max", e), Mejoras.tope("vida_max"), animar)
	if _tintero != null:
		_tintero.poner(e.cuenta(TinteroMenu.FRAGMENTO), Mejoras.nivel(TinteroMenu.MEJORA, e), Mejoras.tope(TinteroMenu.MEJORA), animar)
	var id_elegido: String = String(_pilas[_sel][0]) if _sel >= 0 and _sel < _pilas.size() else ""
	var zona_elegida: String = zona(_sel)
	if _huecos.is_empty():
		_crear_huecos()
	var equipado: String = _consumibles.equipado()
	_pilas = []
	_de_pila = []
	# 2/12 (tanda 2) · EL BOLSILLO: cada hebilla con su consumible (aunque se haya acabado: la hebilla lo recuerda, velado y sin cifra).
	for k in range(_hebillas.size()):
		var hb: BolsaUI.Hueco = _hebillas[k]
		hb.id = String(e.bolsillo[k]) if k < e.bolsillo.size() else ""
		hb.cantidad = e.cuenta(hb.id) if hb.id != "" else 0
		hb.cura = hb.id != "" and Objetos.cura(hb.id)
		hb.self_modulate = Color(1, 1, 1, 0.45) if hb.id != "" and hb.cantidad <= 0 else Color.WHITE
		hb.tooltip_text = "" if hb.id != "" else "Hebilla libre: Enter sobre un frasco del zurrón lo cuelga aquí"
		_poner_en_lista(hb, hb.cantidad)
	# EL ZURRÓN: solo se ven los huecos que quedan tras el bolsillo (2/12: los bloqueados no se enseñan).
	var del_zurron: Array = _pilas_filtradas()
	var visibles: int = clampi(maxi(e.capacidad - huecos_bolsillo(e), del_zurron.size()), 0, _huecos.size())
	for i in range(_huecos.size()):
		var h: BolsaUI.Hueco = _huecos[i]
		h.bloqueado = i >= visibles
		h.visible = not h.bloqueado
		if i < del_zurron.size() and not h.bloqueado:
			h.id = String(del_zurron[i][0])
			h.cantidad = int(del_zurron[i][1])
			h.cura = Objetos.cura(h.id)
		else:
			h.id = ""
			h.cantidad = 0
			h.cura = false
		h.tooltip_text = ""
		_poner_en_lista(h, h.cantidad)
	# EL CORDEL: lo que tienes, en color; lo que ya usaste, velado; lo que nunca has tenido, en silueta (ni se elige ni dice qué es).
	var cordel: Array = ids_cordel(e)
	for k in range(_nudos.size()):
		var hn: BolsaUI.Hueco = _nudos[k]
		hn.visible = k < cordel.size()
		hn.id = String(cordel[k]) if k < cordel.size() else ""
		hn.cantidad = e.cuenta(hn.id) if hn.id != "" else 0
		hn.cura = false
		var tiene: bool = hn.cantidad > 0
		hn.silueta = hn.id != "" and not tiene and not e.claves_vistas.has(hn.id)
		if hn.id == "" or tiene:
			hn.self_modulate = Color.WHITE
			hn.tooltip_text = ""
		elif e.claves_vistas.has(hn.id):
			hn.self_modulate = Color(1, 1, 1, 0.35)
			hn.tooltip_text = "%s · ya la usaste" % Objetos.nombre(hn.id)
		else:
			hn.self_modulate = Color(0.2, 0.14, 0.08, 0.5)          # silueta: el dibujo en tinta muy oscura y medio transparente
			hn.tooltip_text = "Aún no lo tienes"
		if tiene and hn.cantidad == 1:
			hn.cantidad = 0                               # una llave sola no lleva cifra
		if tiene:
			_poner_en_lista(hn, e.cuenta(hn.id))
		else:
			hn.indice = -1
			hn.nuevo = false
			hn.marca = ""
			hn.refrescar_datos()
	for h in _todos_huecos():
		var hh: BolsaUI.Hueco = h
		var elegible: bool = hh.indice >= 0 and hh.id != ""
		hh.nuevo = elegible and es_nuevo(hh.id)
		hh.marca = "Q" if elegible and hh.id == equipado and Objetos.es_consumible(hh.id) else ""
		hh.refrescar_datos()
	if _chips != null:
		_chips.queue_redraw()
	if _barra != null:
		_barra.queue_redraw()
	if _fondo_bolsa != null:
		_fondo_bolsa.queue_redraw()
	# La elección sigue en su objeto si aún está (en su misma zona si puede ser: al pasar al bolsillo, lo sigue allí); si no, en el primero (o en ninguno).
	var nuevo: int = -1
	if id_elegido != "":
		for i in range(_pilas.size()):
			if String(_pilas[i][0]) == id_elegido and (nuevo < 0 or zona(i) == zona_elegida):
				nuevo = i
	if nuevo < 0 and not _pilas.is_empty():
		nuevo = clampi(_sel, 0, _pilas.size() - 1) if _sel >= 0 else 0
	if not animar:
		_anillo_colocado = false                        # al abrir el aro aparece donde toca, sin deslizarse desde donde se quedó
	_elegir(nuevo, false)
	# M5: el objeto que ha llegado con el menú abierto (id nuevo o más cantidad que antes) hace pop y brilla en su hueco.
	if animar:
		for id in e.items.keys():
			if int(e.items[id]) > int(_cuentas.get(id, 0)):
				for i in range(_pilas.size() - 1, -1, -1):
					if String(_pilas[i][0]) == String(id):
						hueco(i).pop()
						hueco(i).brillar(T_BRILLO_NUEVO_S)
						break
	_cuentas = e.items.duplicate()


## 2/12: apunta el hueco `h` (si tiene objeto) como la pila siguiente de `_pilas`; si no, lo deja sin índice (ni se elige ni responde al ratón).
func _poner_en_lista(h: BolsaUI.Hueco, cantidad: int) -> void:
	if h.id == "":
		h.indice = -1
		return
	h.indice = _pilas.size()
	_pilas.append([h.id, cantidad])
	_de_pila.append(h)


## Un hueco que avisa al menú por su ÍNDICE DE PILA de ahora (`indice`, que cambia en cada refresco): -1 = no se elige.
func _nuevo_hueco(tam: float, padre: Control, pos: Vector2) -> BolsaUI.Hueco:
	var h := BolsaUI.Hueco.new()
	h.tam = tam
	h.indice = -1
	h.sin_aro = true
	h.pulsado = func(_id: String) -> void:
		if h.indice >= 0:
			_clic(h.indice)
	h.al_pasar = func(i: int) -> void:
		if i >= 0:
			_elegir(i)
	h.size = Vector2(tam, tam)
	h.position = pos
	padre.add_child(h)
	return h


## Las hebillas del bolsillo, los 24 huecos del zurrón, los nudos del cordel y el aro dorado que se desliza por encima de todos (M2). Se crean UNA vez.
func _crear_huecos() -> void:
	for k in range(Estado.HEBILLAS):
		_hebillas.append(_nuevo_hueco(TAM_HEBILLA, _bolsillo, Vector2(float(k) * (TAM_HEBILLA + SEP_HEBILLA), 0.0)))
	for i in range(COLUMNAS * FILAS):
		_huecos.append(_nuevo_hueco(TAM_HUECO, _rejilla, Vector2(float(i % COLUMNAS), float(i / COLUMNAS)) * (TAM_HUECO + SEP_HUECO)))
	for k in range(MAX_CORDEL):
		_nudos.append(_nuevo_hueco(TAM_CORDEL, _cordel, Vector2(float(k) * (TAM_CORDEL + SEP_CORDEL), 0.0)))
	_anillo = Anillo.new()
	_anillo.size = Vector2(TAM_HUECO, TAM_HUECO)
	_anillo.visible = false
	_pag_inv.add_child(_anillo)                         # después de las tres zonas: se pinta por encima de los huecos


## M5: el contador de oro cuenta hacia el valor nuevo en `T_ORO_S` s y hace pop; `moneda` al subir (el sonido suena aunque la sensación esté apagada).
func _poner_oro(valor: int, animar: bool) -> void:
	if _tw_oro != null and _tw_oro.is_valid():
		_tw_oro.kill()
	var desde: int = _oro_valor
	_oro_valor = valor
	if not animar or valor == desde:
		_oro.text = str(valor)
		return
	if valor > desde:
		Sfx.play_ui("moneda")
	if not Sensacion3D.ACTIVA:
		_oro.text = str(valor)
		return
	_oro.pivot_offset = _oro.size * 0.5
	_oro.scale = Vector2.ONE * POP_ORO
	_tw_oro = create_tween().set_ignore_time_scale(true).set_pause_mode(Tween.TWEEN_PAUSE_PROCESS).set_parallel(true)
	_tw_oro.tween_method(func(v: float) -> void: _oro.text = str(int(round(v))), float(desde), float(valor), T_ORO_S)
	_tw_oro.tween_property(_oro, "scale", Vector2.ONE, T_ORO_S).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_tw_oro.chain().tween_callback(func() -> void: _oro.text = str(valor))


func _clic(i: int) -> void:
	if i == _sel:
		accion()
	else:
		_elegir(i)


## Elige el hueco `i` (flechas, ratón o refresco). `sonar` = false cuando lo hace el refresco: el tic es solo para cuando el jugador cambia de hueco (M2).
func _elegir(i: int, sonar: bool = true) -> void:
	if i >= _pilas.size():
		i = _sel
	var cambia: bool = i != _sel
	_sel = i
	if cambia:
		_aviso_bolsa = ""
	var elegido_h: BolsaUI.Hueco = hueco(_sel)
	for o in _todos_huecos():
		var h: BolsaUI.Hueco = o
		var ahora: bool = h == elegido_h and h.id != ""
		if h.elegido != ahora:
			h.elegido = ahora
			h.queue_redraw()
	_mover_anillo()
	if cambia and sonar and abierta:
		Sfx.play_ui("ui_tick")
	if sonar and abierta:
		_marcar_visto(_sel)
	if _detalle != null:
		_detalle.mostrar(detalle())


## 2/12: elegir un objeto a propósito (flechas, ratón) le quita el punto de «nuevo», a él y a sus otras pilas.
func _marcar_visto(i: int) -> void:
	var h: BolsaUI.Hueco = hueco(i)
	if h == null or h.id == "" or _vistos.has(h.id):
		return
	_vistos[h.id] = true
	for o in _todos_huecos():
		var ho: BolsaUI.Hueco = o
		if ho.id == h.id and ho.nuevo:
			ho.nuevo = false
			ho.queue_redraw()
	if _barra != null:
		_barra.queue_redraw()


## El aro dorado va al hueco elegido: se desliza en `T_ANILLO_S` s desde donde estaba (de golpe la primera vez, o con la sensación apagada).
func _mover_anillo() -> void:
	if _anillo == null:
		return
	var h: BolsaUI.Hueco = hueco(_sel)
	var ver: bool = h != null and h.id != ""
	if _tw_anillo != null and _tw_anillo.is_valid():
		_tw_anillo.kill()
	_anillo.visible = ver
	if not ver:
		_anillo_colocado = false
		return
	var destino: Vector2 = pos_en_pagina(h)            # 2/12: el aro vive en la página y salta entre hebillas, zurrón y cordel (de tamaños distintos)
	if _anillo_colocado and Sensacion3D.ACTIVA and not _anillo.position.is_equal_approx(destino):
		_tw_anillo = create_tween().set_ignore_time_scale(true).set_pause_mode(Tween.TWEEN_PAUSE_PROCESS).set_parallel(true)
		_tw_anillo.tween_property(_anillo, "position", destino, T_ANILLO_S).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		_tw_anillo.tween_property(_anillo, "size", h.size, T_ANILLO_S).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	else:
		_anillo.position = destino
		_anillo.size = h.size
	_anillo_colocado = true


## --- Piezas de dibujo ---

## El aro dorado del hueco elegido (M2): un control suelto sobre la rejilla, para poder deslizarlo de un hueco al siguiente.
class Anillo extends Control:
	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		resized.connect(queue_redraw)

	func _draw() -> void:
		var r := Rect2(Vector2.ZERO, size)
		draw_polyline(BolsaUI.camino(r.grow(-0.5), clampf(size.x * 0.14, 5.0, 10.0)), BolsaUI.COLOR_ELEGIDO, 3.0, true)


## LA PÁGINA DEL VESTUARIO (12/11): una carta por atuendo (`Atuendos.ids`, en el orden de la tabla), centradas. Cada carta: el icono grande del atuendo
## (`arte/iconos/<id>.png` por `Objetos.dibujar`; velado si no se tiene), el nombre, sus prendas (los nombres de ropa.json) y, abajo, «Puesto» (verde),
## «Lo tienes» o «No lo tienes · lo vende la librera». La elegida va en ámbar, como las filas de la tienda. Un clic elige; otro sobre la elegida, se lo pone.
class PaginaVestuario extends Control:
	const CARTA: Vector2 = Vector2(164.0, 300.0)       ## 2/12 (tanda 3): más estrechas, para que quepan dos en una página del libro
	const SEP: float = 16.0
	const LADO_IMAGEN: float = 136.0
	const RADIO_ICONO: float = 46.0
	const AMBAR: Color = Color("f2c97a")
	const AMBAR_BORDE: Color = Color("c9963f")
	const FILA: Color = Color("f6eedb")
	const VERDE: Color = Color("4f7a34")
	var menu: MenuPestanas
	var sel: int = 0

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_STOP

	func ids() -> Array:
		return Atuendos.ids()

	func id_elegido() -> String:
		var l: Array = ids()
		return String(l[sel]) if sel >= 0 and sel < l.size() else ""

	func mover(d: int) -> void:
		var n: int = ids().size()
		if n == 0:
			return
		var nuevo: int = clampi(sel + d, 0, n - 1)
		if nuevo != sel:
			sel = nuevo
			Sfx.play_ui("ui_tick")
			queue_redraw()

	func ponerse() -> bool:
		return menu.ponerse_atuendo(id_elegido()) if menu != null else false

	## 2/12 (tanda 3): la mitad (redondeando hacia arriba) en la página izquierda y el resto en la derecha, centradas en su página: ninguna cruza el lomo.
	func rect_carta(i: int, n: int) -> Rect2:
		var en_izq: int = int(ceil(float(n) * 0.5))
		var izq: bool = i < en_izq
		var k: int = i if izq else i - en_izq
		var cuantas: int = en_izq if izq else n - en_izq
		var x_pag: float = 0.0 if izq else MenuPestanas.LOMO_DER
		var ancho_pag: float = MenuPestanas.LOMO_IZQ if izq else size.x - MenuPestanas.LOMO_DER
		var ancho: float = float(cuantas) * CARTA.x + float(cuantas - 1) * SEP
		return Rect2(Vector2(x_pag + (ancho_pag - ancho) * 0.5 + float(k) * (CARTA.x + SEP), (size.y - CARTA.y) * 0.5), CARTA)

	func _gui_input(ev: InputEvent) -> void:
		var mb := ev as InputEventMouseButton
		if mb == null or not mb.pressed or mb.button_index != MOUSE_BUTTON_LEFT:
			return
		var l: Array = ids()
		for i in l.size():
			if rect_carta(i, l.size()).has_point(mb.position):
				accept_event()
				if i == sel:
					ponerse()
				else:
					sel = i
					Sfx.play_ui("ui_tick")
					queue_redraw()
				return

	func _draw() -> void:
		var f: Font = TemaInterfaz.fuente()
		var l: Array = ids()
		if l.is_empty():
			draw_string(f, Vector2(0.0, 40.0), "No hay atuendos", HORIZONTAL_ALIGNMENT_CENTER, size.x, 17, MenuPestanas.TINTA_SUAVE)
			return
		var pj: Node = Atuendos.pj_de(get_tree()) if is_inside_tree() else null
		var puesto: String = Atuendos.puesto(pj)
		for i in l.size():
			var id: String = String(l[i])
			var r: Rect2 = rect_carta(i, l.size())
			var tiene: bool = Atuendos.tiene(id)
			var es_sel: bool = i == sel
			BolsaUI._caja(AMBAR if es_sel else FILA, AMBAR_BORDE if es_sel else BolsaUI.LINEA, 2 if es_sel else 1, 12).draw(get_canvas_item(), r)
			var cx: float = r.position.x + r.size.x * 0.5
			var imagen: Texture2D = Objetos.icono(id, 160.0)       # la jugadora vestida, sin el aro de calidad (es una imagen, no un icono)
			if imagen != null:
				draw_texture_rect(imagen, Rect2(Vector2(cx - LADO_IMAGEN * 0.5, r.position.y + 12.0), Vector2(LADO_IMAGEN, LADO_IMAGEN)), false)
			else:
				Objetos.dibujar(self, id, Vector2(cx, r.position.y + 80.0), RADIO_ICONO)
			if not tiene:
				# velado: no se tiene
				draw_rect(Rect2(r.position + Vector2(6.0, 6.0), Vector2(r.size.x - 12.0, LADO_IMAGEN + 12.0)), Color(FILA, 0.62), true)
			var cuerpo_nombre: int = 16                    # 2/12 (tanda 3): baja de tamaño hasta que el nombre cabe en la carta estrecha
			while cuerpo_nombre > 11 and f.get_string_size(Objetos.nombre(id), HORIZONTAL_ALIGNMENT_LEFT, -1, cuerpo_nombre).x > r.size.x - 10.0:
				cuerpo_nombre -= 1
			draw_string(f, Vector2(r.position.x, r.position.y + 174.0), Objetos.nombre(id), HORIZONTAL_ALIGNMENT_CENTER, r.size.x, cuerpo_nombre, MenuPestanas.TINTA)
			var y: float = r.position.y + 196.0
			for p in Atuendos.prendas(id):
				var nombre: String = String(Ropa3D.datos_de(String(p)).get("nombre", p))
				draw_string(f, Vector2(r.position.x + 12.0, y), "· " + nombre, HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 24.0, 12, MenuPestanas.TINTA_SUAVE)
				y += 16.0
			var estado: String
			var debajo: String = ""                       # 2/12 (tanda 3): en la carta estrecha, quién lo vende va en una segunda línea
			var col: Color
			if id == puesto:
				estado = "Puesto"
				col = VERDE
			elif tiene:
				estado = "Lo tienes"
				col = MenuPestanas.TINTA
			else:
				var v: String = Atuendos.vendedor(id)
				estado = "No lo tienes"
				debajo = "Lo vende la %s" % String(TiendaUI.NOMBRES.get(v, v)).to_lower() if v != "" else ""
				col = MenuPestanas.TINTA_SUAVE
			draw_string(f, Vector2(r.position.x, r.end.y - (30.0 if debajo != "" else 14.0)), estado, HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 14, col)
			if debajo != "":
				draw_string(f, Vector2(r.position.x, r.end.y - 12.0), debajo, HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 12, col)


## EL BESTIARIO (2/12, tanda 3): una página nueva del libro con las criaturas que has vencido (`Estadisticas.total["enemigos"]`: nombre → cuántas), de la que más a la
## que menos. Seis por página (izquierda y derecha); si hay más, «y N más». Cada fila: un medallón con la inicial, el nombre y cuántas has vencido. Aún sin
## dibujos ni textos de cada criatura: solo lo que el juego ya cuenta.
class PaginaBestiario extends Control:
	const POR_PAGINA: int = 6
	const ALTO_FILA: float = 50.0

	## [[nombre, vencidos], …], de más a menos (y por nombre si empatan).
	static func filas() -> Array:
		var en: Dictionary = Estadisticas.total.get("enemigos", {}) if Estadisticas.total.get("enemigos", {}) is Dictionary else {}
		var r: Array = []
		for k in en.keys():
			if int(en[k]) > 0:
				r.append([String(k), int(en[k])])
		r.sort_custom(func(a: Array, b: Array) -> bool: return int(a[1]) > int(b[1]) if int(a[1]) != int(b[1]) else String(a[0]) < String(b[0]))
		return r

	func _draw() -> void:
		var f: Font = TemaInterfaz.fuente()
		var l: Array = filas()
		if l.is_empty():
			draw_string(f, Vector2(0.0, size.y * 0.45), "Aún no has vencido a ninguna criatura.", HORIZONTAL_ALIGNMENT_CENTER, MenuPestanas.LOMO_IZQ, 16, MenuPestanas.TINTA_SUAVE)
			draw_string(f, Vector2(MenuPestanas.LOMO_DER, size.y * 0.45), "Las que venzas quedarán apuntadas aquí.", HORIZONTAL_ALIGNMENT_CENTER, size.x - MenuPestanas.LOMO_DER, 14, MenuPestanas.TINTA_SUAVE)
			return
		for i in range(mini(l.size(), POR_PAGINA * 2)):
			var izq: bool = i < POR_PAGINA
			var x0: float = 8.0 if izq else MenuPestanas.LOMO_DER + 8.0
			var ancho: float = (MenuPestanas.LOMO_IZQ if izq else size.x - MenuPestanas.LOMO_DER) - 16.0
			var y: float = 6.0 + float(i % POR_PAGINA) * ALTO_FILA
			var nombre: String = String(l[i][0])
			var c := Vector2(x0 + 20.0, y + ALTO_FILA * 0.5)
			var tono: Color = Color.from_hsv(float(absi(hash(nombre)) % 360) / 360.0, 0.35, 0.55)
			draw_circle(c, 18.0, tono)
			draw_arc(c, 18.0, 0.0, TAU, 32, MenuPestanas.TINTA, 1.5, true)
			draw_string(f, Vector2(c.x - 18.0, c.y + 7.0), nombre.substr(0, 1).to_upper(), HORIZONTAL_ALIGNMENT_CENTER, 36.0, 19, BolsaUI.PERGAMINO_CLARO)
			draw_string(f, Vector2(x0 + 48.0, c.y + 6.0), nombre, HORIZONTAL_ALIGNMENT_LEFT, ancho - 150.0, 17, MenuPestanas.TINTA)
			draw_string(f, Vector2(x0, c.y + 6.0), "vencidos: %d" % int(l[i][1]), HORIZONTAL_ALIGNMENT_RIGHT, ancho, 14, MenuPestanas.TINTA_SUAVE)
			draw_line(Vector2(x0 + 48.0, y + ALTO_FILA - 2.0), Vector2(x0 + ancho, y + ALTO_FILA - 2.0), Color(BolsaUI.LINEA, 0.35), 1.0)
		if l.size() > POR_PAGINA * 2:
			draw_string(f, Vector2(MenuPestanas.LOMO_DER, size.y - 4.0), "y %d más" % (l.size() - POR_PAGINA * 2), HORIZONTAL_ALIGNMENT_CENTER, size.x - MenuPestanas.LOMO_DER, 13, MenuPestanas.TINTA_SUAVE)


## LA BOLSA (2/12, tanda 2): el dibujo de los tres sitios de la página de Inventario, por debajo de sus huecos.
##   · el BOLSILLO: un bolsillo de cuero cosido (abajo redondeado), con una hebilla dorada encima de cada hueco y su rótulo «Bolsillo · Q usa · R cambia»;
##   · el ZURRÓN: una caja de pergamino con su rótulo sobre el borde;
##   · el CORDEL: «Objetos clave» y una cuerda que cuelga un poco, con un nudo encima de cada objeto.
class FondoBolsa extends Control:
	var menu: MenuPestanas

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var f: Font = TemaInterfaz.fuente()
		# Bolsillo
		var rb := Rect2(MenuPestanas.BOLSILLO_POS, MenuPestanas.BOLSILLO_TAM)
		var bols := BolsaUI._caja(Color(BolsaUI.SOLAPA, 0.55), BolsaUI.CUERO, 2, 10)
		bols.corner_radius_bottom_left = 22
		bols.corner_radius_bottom_right = 22
		bols.draw(get_canvas_item(), rb)
		BolsaUI.discontinuo(self, BolsaUI.camino(rb.grow(-5.0), 9.0), Color(BolsaUI.CUERO, 0.55), 1.5, 5.0, 4.0)
		draw_string(f, Vector2(rb.position.x + 14.0, rb.position.y + 16.0), "Bolsillo", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, MenuPestanas.TINTA)
		draw_string(f, Vector2(rb.position.x + 74.0, rb.position.y + 16.0), "Q usa · R cambia", HORIZONTAL_ALIGNMENT_LEFT, rb.size.x - 84.0, 12, MenuPestanas.TINTA_SUAVE)
		# Zurrón
		var rz := Rect2(Vector2(0.0, MenuPestanas.ZURRON_Y), Vector2(menu._rejilla.size.x + 12.0, MenuPestanas.CORDEL_Y - MenuPestanas.ZURRON_Y - 8.0)) if menu != null \
			else Rect2(Vector2(0.0, MenuPestanas.ZURRON_Y), Vector2(size.x, 190.0))
		BolsaUI._caja(Color(BolsaUI.PERGAMINO_CLARO, 0.7), Color(BolsaUI.LINEA, 0.8), 1, 10).draw(get_canvas_item(), rz)
		var rotulo: String = "Zurrón"
		var ancho_r: float = f.get_string_size(rotulo, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x
		draw_rect(Rect2(Vector2(rz.end.x - ancho_r - 22.0, rz.position.y - 7.0), Vector2(ancho_r + 12.0, 14.0)), BolsaUI.PERGAMINO, true)
		draw_string(f, Vector2(rz.end.x - ancho_r - 16.0, rz.position.y + 4.0), rotulo, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, MenuPestanas.TINTA_SUAVE)
		# Cordel
		var y0: float = MenuPestanas.CORDEL_Y
		draw_string(f, Vector2(2.0, y0 + 20.0), "Objetos clave", HORIZONTAL_ALIGNMENT_LEFT, 104.0, 13, MenuPestanas.TINTA)
		var x0: float = 100.0
		var x1: float = size.x - 4.0
		var cuerda := PackedVector2Array()
		for k in range(17):
			var t: float = float(k) / 16.0
			cuerda.append(Vector2(lerpf(x0, x1, t), y0 + 3.0 + 5.0 * sin(t * PI)))
		draw_polyline(cuerda, BolsaUI.CUERO, 2.0, true)
		if menu == null:
			return
		for h in menu._nudos:
			var hn: Control = h
			if not hn.visible:
				continue
			var cx: float = MenuPestanas.pos_en_pagina(hn).x + hn.size.x * 0.5
			var t2: float = clampf((cx - x0) / (x1 - x0), 0.0, 1.0)
			var yc: float = y0 + 3.0 + 5.0 * sin(t2 * PI)
			draw_line(Vector2(cx, yc), Vector2(cx, MenuPestanas.pos_en_pagina(hn).y), BolsaUI.CUERO, 1.5, true)
			draw_circle(Vector2(cx, yc), 2.6, BolsaUI.CUERO_SOMBRA)
		# Una hebilla dorada encima de cada hueco del bolsillo.
		for h in menu._hebillas:
			var hb: Control = h
			var p: Vector2 = MenuPestanas.pos_en_pagina(hb)
			var r := Rect2(Vector2(p.x + hb.size.x * 0.5 - 9.0, p.y - 6.0), Vector2(18.0, 9.0))
			draw_rect(r, BolsaUI.HEBILLA, false, 2.0)
			draw_line(Vector2(r.position.x + 9.0, r.position.y), Vector2(r.position.x + 9.0, r.end.y), BolsaUI.CUERO_SOMBRA, 1.5)


## El marco del menú: cuero con costura, interior de pergamino, y el título de la pestaña.
class Fondo extends Control:
	var menu: MenuPestanas

	var _tex_libro: Texture2D = null

	func _draw() -> void:
		var r := Rect2(Vector2.ZERO, size)
		if menu != null and menu.es_libro():
			_dibujar_libro()
		else:
			BolsaUI._caja(BolsaUI.CUERO, BolsaUI.CUERO_SOMBRA, 3, 24).draw(get_canvas_item(), r)
			BolsaUI._caja(BolsaUI.PERGAMINO, BolsaUI.LINEA, 2, 14).draw(get_canvas_item(), r.grow(-20.0))
			BolsaUI.discontinuo(self, BolsaUI.camino(r.grow(-8.0), 18.0), BolsaUI.COSTURA, 2.0, 7.0, 5.0)
		if menu == null:
			return
		var f: Font = TemaInterfaz.fuente()
		var p: Dictionary = MenuPestanas.PESTANAS[menu.pestana]
		draw_string(f, Vector2(48.0, 62.0), String(p["nombre"]), HORIZONTAL_ALIGNMENT_LEFT, size.x - 96.0, 30, MenuPestanas.TINTA)
		draw_string(f, Vector2(50.0, 80.0), String(p["sub"]), HORIZONTAL_ALIGNMENT_LEFT, size.x - 96.0, 14, MenuPestanas.TINTA_SUAVE)
		if not menu.es_libro():
			draw_string(f, Vector2(0.0, size.y - 34.0), menu.pista(), HORIZONTAL_ALIGNMENT_CENTER, size.x, 13, MenuPestanas.TINTA_SUAVE)
			return
		# 2/12 (tanda 3): en el libro, las teclas van al pie de la página derecha (sin cruzar el lomo), en las líneas que hagan falta.
		var x0: float = MenuPestanas.CUERPO_POS.x + MenuPestanas.LOMO_DER
		var ancho: float = MenuPestanas.CUERPO_TAM.x - MenuPestanas.LOMO_DER
		var lineas: PackedStringArray = [""]
		for parte in menu.pista().split("   "):
			var prueba: String = parte if lineas[-1] == "" else lineas[-1] + "   " + parte
			if lineas[-1] != "" and f.get_string_size(prueba, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x > ancho:
				lineas.append(parte)
			else:
				lineas[lineas.size() - 1] = prueba
		var y: float = size.y - 22.0 - 16.0 * float(lineas.size() - 1)
		for l in lineas:
			draw_string(f, Vector2(x0, y), l, HORIZONTAL_ALIGNMENT_CENTER, ancho, 12, MenuPestanas.TINTA_SUAVE)
			y += 16.0

	## 2/12 (tanda 3): las páginas del libro verde. Primero las cintas (la lámina tapa su arranque) y luego la lámina del libro de hechizos (`grimorio_verde.png`);
	## sin ella, una tapa verde con dos páginas dibujadas.
	func _dibujar_libro() -> void:
		var lam: Rect2 = MenuPestanas.LIBRO_LAMINA
		MenuPestanas.dibujar_cintas(self, lam.get_center().x, lam.position.y + 6.0, menu.pestana_id())
		if _tex_libro == null and ResourceLoader.exists(MenuPestanas.LIBRO_RUTA):
			_tex_libro = load(MenuPestanas.LIBRO_RUTA) as Texture2D
		if _tex_libro != null:
			draw_texture_rect(_tex_libro, lam, false)
			return
		BolsaUI._caja(MenuPestanas.LIBRO_CUERO, MenuPestanas.LIBRO_CUERO.darkened(0.3), 3, 18).draw(get_canvas_item(), lam)
		var izq := Rect2(Vector2(lam.position.x + 70.0, lam.position.y + 46.0), Vector2(MenuPestanas.CUERPO_POS.x + MenuPestanas.LOMO_IZQ + 6.0 - lam.position.x - 70.0, 449.0))
		var der := Rect2(Vector2(MenuPestanas.CUERPO_POS.x + MenuPestanas.LOMO_DER - 6.0, izq.position.y), Vector2(lam.end.x - 70.0 - (MenuPestanas.CUERPO_POS.x + MenuPestanas.LOMO_DER - 6.0), 449.0))
		for p in [izq, der]:
			draw_rect(p, BolsaUI.PERGAMINO)


## LAS CINTAS DEL LIBRO (2/12, tanda 3): solo recibe los clics (las dibuja `Fondo`, por debajo de la lámina). Cubre la franja por encima del borde del libro.
class Cintas extends Control:
	var menu: MenuPestanas

	## El borde superior del libro y el centro de las cintas, en coordenadas de este control.
	func _borde() -> float:
		return MenuPestanas.LIBRO_LAMINA.position.y + 6.0 - position.y

	func _centro() -> float:
		return MenuPestanas.LIBRO_LAMINA.get_center().x - position.x

	func _gui_input(event: InputEvent) -> void:
		var mb := event as InputEventMouseButton
		if mb == null or not mb.pressed or mb.button_index != MOUSE_BUTTON_LEFT or menu == null:
			return
		var id: String = MenuPestanas.cinta_en(mb.position, _centro(), _borde(), menu.pestana_id())
		if id != "":
			accept_event()
			menu.elegir_cinta(id)


## El panel de detalle del Inventario: icono grande con marco, nombre, tipo y calidad, descripción y «Usos conocidos».
class Detalle extends Control:
	const LADO_ICONO_PX: float = 72.0                ## 2/12 (tanda 2): el panel es más estrecho (302 px); todo sube un poco para que quepan los usos
	const Y_LINEA_MIN: float = 182.0
	var menu: MenuPestanas
	var _icono: Control
	var _nombre: Label
	var _tipo: Label
	var _desc: Label
	var _titulo_usos: Label
	var _usos: Label
	var _pista: Label
	var _vacio: Label
	var _id_mostrado: String = ""
	var _tw_icono: Tween = null
	var _y_linea: float = 214.0                  ## B4: dónde cae la línea sobre «Usos conocidos» (baja si la descripción ocupa más de dos líneas)

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		var ancho: float = size.x - 36.0
		_icono = IconoGrande.new()
		_icono.size = Vector2(LADO_ICONO_PX, LADO_ICONO_PX)
		_icono.position = Vector2((size.x - LADO_ICONO_PX) * 0.5, 10.0)
		add_child(_icono)
		_nombre = _texto(ancho, 22, 86.0)
		_nombre.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_tipo = _texto(ancho, 13, 114.0)
		_tipo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_desc = _texto(ancho, 14, 138.0)
		_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_titulo_usos = _texto(ancho, 14, 190.0)
		_titulo_usos.text = "Usos conocidos"
		_usos = _texto(ancho, 13, 212.0)
		_usos.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_pista = _texto(ancho, 13, size.y - 26.0)
		_pista.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_vacio = _texto(ancho, 16, size.y * 0.5 - 20.0)
		_vacio.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_vacio.text = "Tu mochila está vacía.\nRecoge materiales por el mundo."
		_vacio.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		mostrar(menu.detalle() if menu != null else {})

	func _texto(ancho: float, cuerpo: int, y: float) -> Label:
		var l: Label = BolsaUI._etiqueta(cuerpo)
		l.position = Vector2(18.0, y)
		l.size = Vector2(ancho, 24.0)
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(l)
		return l

	func mostrar(d: Dictionary) -> void:
		if _icono == null:
			return
		var hay: bool = not d.is_empty()
		for n in [_icono, _nombre, _tipo, _desc, _titulo_usos, _usos, _pista]:
			(n as CanvasItem).visible = hay
		_vacio.visible = not hay
		queue_redraw()
		if not hay:
			_id_mostrado = ""
			return
		if String(d["id"]) != _id_mostrado:
			_id_mostrado = String(d["id"])
			if _tw_icono != null and _tw_icono.is_valid():
				_tw_icono.kill()
			_icono.modulate.a = 1.0
			if Sensacion3D.ACTIVA and is_inside_tree() and menu != null and menu.abierta:
				_icono.modulate.a = 0.0                # M2: el icono del detalle funde al cambiar de objeto
				_tw_icono = create_tween().set_ignore_time_scale(true).set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
				_tw_icono.tween_property(_icono, "modulate:a", 1.0, MenuPestanas.T_FUNDIDO_ICONO_S)
		_icono.set("id", String(d["id"]))
		_icono.set("calidad", String(d["calidad"]))
		_icono.queue_redraw()
		_nombre.text = String(d["nombre"])
		_tipo.text = String(d["tipo"]) + ("  ·  Equipado" if bool(d["equipado"]) else "")
		_tipo.add_theme_color_override("font_color", MenuPestanas.color_tipo(String(d["calidad"])))
		_desc.text = String(d["desc"])
		_desc.size.y = 24.0
		# B4: las descripciones nuevas son de 1-2 frases y ocupan más de una línea: «Usos conocidos» y su línea bajan lo que haga falta.
		var alto_desc: float = maxf(_desc.get_minimum_size().y, 24.0)
		_y_linea = maxf(Y_LINEA_MIN, _desc.position.y + alto_desc + 8.0)
		_titulo_usos.position.y = _y_linea + 6.0
		_usos.position.y = _y_linea + 27.0
		var usos: Array = d["usos"]
		if usos.is_empty():
			_usos.text = "Aún no se le conoce ningún uso."
			_usos.add_theme_color_override("font_color", MenuPestanas.TINTA_SUAVE)
		else:
			var lineas: PackedStringArray = []
			for u in usos:
				lineas.append("◆  " + String(u))
			_usos.text = "\n".join(lineas)
			_usos.add_theme_color_override("font_color", MenuPestanas.TINTA)
		_usos.size.y = 24.0
		var partes: PackedStringArray = []
		if String(d.get("aviso", "")) != "":
			partes.append(String(d["aviso"]))                 # 2/12: por qué no se pudo («El bolsillo está lleno…»)
		elif Objetos.es_consumible(String(d["id"])):
			match String(d.get("zona", "")):
				"zurron":
					partes.append("[Enter] al bolsillo (Q y R)")
				_:
					partes.append("Q lo usa  ·  [Enter] usar ahora" if bool(d["equipado"]) else "[Enter] equipar  ·  [X] sacar")
		elif String(d.get("zona", "")) == "cordel":
			partes.append("Objeto clave: no ocupa hueco")
		if int(d.get("en_cofre", 0)) > 0:
			partes.append("En el cofre mágico: %d más" % int(d["en_cofre"]))          # 2/12: la síntesis también tira del cofre
		_pista.text = "\n".join(partes)
		_pista.position.y = size.y - 26.0 - 18.0 * float(partes.size() - 1) if not partes.is_empty() else size.y - 26.0

	func _draw() -> void:
		BolsaUI._caja(BolsaUI.PERGAMINO_CLARO, BolsaUI.LINEA, 2, 12).draw(get_canvas_item(), Rect2(Vector2.ZERO, size))
		if _icono != null and _icono.visible:
			draw_line(Vector2(24.0, _y_linea), Vector2(size.x - 24.0, _y_linea), Color(BolsaUI.LINEA, 0.55), 1.5)


## LA SAVIA DE GIAMONIOS EN EL INVENTARIO (24/11, petición de Pablo: «como el corazón por piezas de Zelda»). Una gota partida en sus TRES FRAGMENTOS (I arriba a la
## izquierda, II arriba a la derecha con la punta, III abajo): los que llevas, en rojo savia; los que faltan, en silueta pálida. Al lado, «Savia 2/3» y «Te falta 1».
## Con todas las savias reunidas (tope de `vida_max`) la gota está entera con su veta y dice «Vida al máximo». Si llega un fragmento con el menú abierto, la gota hace pop.
class SaviaMenu extends Control:
	const FRAGMENTO: String = "fragmento_savia"
	const POR_SAVIA: int = 3
	const R_GOTA_PX: float = 25.0
	const T_POP_S: float = 0.35
	const SAVIA: Color = Color("a3242e")
	const HUECO: Color = Color(0.31, 0.23, 0.15, 0.16)           ## silueta del fragmento que falta (tinta muy suave sobre el pergamino)
	var fragmentos: int = 0
	var savias: int = 0
	var tope: int = 5
	var pop: float = 0.0:                           ## 1 → 0 tras llegar un fragmento con el menú abierto
		set(v):
			pop = v
			queue_redraw()
	var _tw: Tween = null

	func _init() -> void:
		size = Vector2(170.0, 62.0)
		custom_minimum_size = size
		mouse_filter = Control.MOUSE_FILTER_STOP                      # para el tooltip
		_tooltip()

	func poner(p_fragmentos: int, p_savias: int, p_tope: int, animar: bool = false) -> void:
		var f: int = clampi(p_fragmentos, 0, POR_SAVIA)
		var crece: bool = f > fragmentos or p_savias > savias
		if f == fragmentos and p_savias == savias and p_tope == tope:
			return
		fragmentos = f
		savias = p_savias
		tope = maxi(p_tope, 1)
		_tooltip()
		queue_redraw()
		if animar and crece and Sensacion3D.ACTIVA and is_inside_tree():
			if _tw != null and _tw.is_valid():
				_tw.kill()
			pop = 1.0
			_tw = create_tween().set_ignore_time_scale(true).set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
			_tw.tween_property(self, "pop", 0.0, T_POP_S)

	func completa() -> bool:
		return savias >= tope

	## Cuántos fragmentos faltan para la próxima savia (0 si ya están todas).
	func faltan() -> int:
		return 0 if completa() else POR_SAVIA - fragmentos

	func texto() -> String:
		return "Savia %d/%d" % [POR_SAVIA if completa() else fragmentos, POR_SAVIA]

	func subtexto() -> String:
		if completa():
			return "Vida al máximo"
		var n: int = faltan()
		return "Te falta %d" % n if n == 1 else "Te faltan %d" % n

	func _tooltip() -> void:
		tooltip_text = "Fragmentos de savia de Giamonios: reúne tres y tu vida máxima sube 20.\nSavias reunidas: %d de %d." % [savias, tope]

	## Las tres piezas de la gota (polígonos), en el orden en que se llenan: I, II, III.
	func _piezas(c: Vector2, r: float) -> Array:
		var pts: PackedVector2Array = Objetos.gota_puntos(c, r)
		var gota: PackedVector2Array = pts.slice(0, pts.size() - 1)
		var y_corte: float = c.y + r * 0.18                  # la grieta de abajo, un poco inclinada
		var x_corte: float = c.x + r * 0.06                  # la de arriba, que separa I de II
		var g: float = r * 3.0
		var arriba_izq := PackedVector2Array([Vector2(c.x - g, c.y - g), Vector2(x_corte + r * 0.12, c.y - g), Vector2(x_corte - r * 0.06, y_corte - r * 0.04), Vector2(c.x - g, y_corte + r * 0.1)])
		var arriba_der := PackedVector2Array([Vector2(x_corte + r * 0.12, c.y - g), Vector2(c.x + g, c.y - g), Vector2(c.x + g, y_corte - r * 0.14), Vector2(x_corte - r * 0.06, y_corte - r * 0.04)])
		var abajo := PackedVector2Array([Vector2(c.x - g, y_corte + r * 0.1), Vector2(x_corte - r * 0.06, y_corte - r * 0.04), Vector2(c.x + g, y_corte - r * 0.14), Vector2(c.x + g, c.y + g), Vector2(c.x - g, c.y + g)])
		var res: Array = []
		for zona in [arriba_izq, arriba_der, abajo]:
			res.append(Geometry2D.intersect_polygons(gota, zona))
		return res

	func _draw() -> void:
		var r: float = R_GOTA_PX * (1.0 + 0.15 * sin(pop * PI))
		var c := Vector2(R_GOTA_PX + 4.0, size.y * 0.5 + 1.0)
		var pts: PackedVector2Array = Objetos.gota_puntos(c, r)
		var gota: PackedVector2Array = pts.slice(0, pts.size() - 1)
		var llenas: int = POR_SAVIA if completa() else fragmentos
		var piezas: Array = _piezas(c, r) if not completa() else []
		if completa():
			draw_colored_polygon(gota, SAVIA)          # entera: sin grietas
		for i in range(piezas.size()):
			var col: Color = SAVIA if i < llenas else HUECO
			for poli in (piezas[i] as Array):
				draw_colored_polygon(poli, col)
				if i < llenas:
					draw_polyline(poli + PackedVector2Array([poli[0]]), SAVIA.darkened(0.45), 1.2, true)
				else:
					draw_polyline(poli + PackedVector2Array([poli[0]]), Color(MenuPestanas.TINTA, 0.45), 1.0, true)
		draw_polyline(pts, Color(MenuPestanas.TINTA, 0.8), 1.6, true)
		if completa():
			Objetos.gota_detalle(self, c, r, true)
		else:
			Objetos.gota_brote(self, c, r)
			if llenas > 0:
				draw_circle(c + Vector2(-r * 0.32, -r * 0.18), r * 0.11, Color(1, 1, 1, 0.45))
		if pop > 0.0:
			draw_colored_polygon(gota, Color(1.0, 0.95, 0.75, 0.5 * pop))
		var f: Font = TemaInterfaz.fuente()
		var x: float = c.x + r + 12.0
		draw_string(f, Vector2(x, 28.0), texto(), HORIZONTAL_ALIGNMENT_LEFT, size.x - x, 17, MenuPestanas.TINTA)
		draw_string(f, Vector2(x, 47.0), subtexto(), HORIZONTAL_ALIGNMENT_LEFT, size.x - x, 13, MenuPestanas.TINTA_SUAVE)


## EL TINTERO DE ESCRIBA EN EL INVENTARIO (24/11, lámina de Pablo «Tres cofres · Tres fragmentos · Una mejora de tinta»). La pareja de `SaviaMenu`: el
## cuenco partido en sus TRES FRAGMENTOS (tres sectores de 120°): los que llevas, en piedra clara; los que faltan, en silueta pálida; «Tintero 1/3» y
## «Te faltan 2». Entero, con su veta de tinta azul y un halo: «Tinta al máximo» cuando ya están los cuatro. Si llega un fragmento con el menú abierto, pop.
class TinteroMenu extends Control:
	const FRAGMENTO: String = "fragmento_tintero"
	const MEJORA: String = "tinta_tintero"
	const POR_TINTERO: int = 3
	const R_PX: float = 23.0
	const T_POP_S: float = 0.35
	const TINTA: Color = Color("2f6fe0")
	const HUECO: Color = Color(0.31, 0.23, 0.15, 0.16)
	var fragmentos: int = 0
	var tinteros: int = 0
	var tope: int = 4
	var pop: float = 0.0:
		set(v):
			pop = v
			queue_redraw()
	var _tw: Tween = null

	func _init() -> void:
		size = Vector2(170.0, 62.0)
		custom_minimum_size = size
		mouse_filter = Control.MOUSE_FILTER_STOP
		_tooltip()

	func poner(p_fragmentos: int, p_tinteros: int, p_tope: int, animar: bool = false) -> void:
		var f: int = clampi(p_fragmentos, 0, POR_TINTERO)
		var crece: bool = f > fragmentos or p_tinteros > tinteros
		if f == fragmentos and p_tinteros == tinteros and p_tope == tope:
			return
		fragmentos = f
		tinteros = p_tinteros
		tope = maxi(p_tope, 1)
		_tooltip()
		queue_redraw()
		if animar and crece and Sensacion3D.ACTIVA and is_inside_tree():
			if _tw != null and _tw.is_valid():
				_tw.kill()
			pop = 1.0
			_tw = create_tween().set_ignore_time_scale(true).set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
			_tw.tween_property(self, "pop", 0.0, T_POP_S)

	func completo() -> bool:
		return tinteros >= tope

	func faltan() -> int:
		return 0 if completo() else POR_TINTERO - fragmentos

	func texto() -> String:
		return "Tintero %d/%d" % [POR_TINTERO if completo() else fragmentos, POR_TINTERO]

	func subtexto() -> String:
		if completo():
			return "Tinta al máximo"
		var n: int = faltan()
		return "Te falta %d" % n if n == 1 else "Te faltan %d" % n

	func _tooltip() -> void:
		tooltip_text = "Fragmentos del tintero de escriba: reúne tres y tu tinta máxima sube %d.\nTinteros reunidos: %d de %d." % [int(Tinta.por_tintero()), tinteros, tope]

	## Un sector del cuenco (de `a0` a `a1`, en radianes) como polígono.
	func _sector(c: Vector2, r: float, a0: float, a1: float) -> PackedVector2Array:
		var pts := PackedVector2Array([c])
		for k in range(13):
			var a: float = lerpf(a0, a1, float(k) / 12.0)
			pts.append(c + Vector2(cos(a), sin(a)) * r)
		return pts

	func _draw() -> void:
		var r: float = R_PX * (1.0 + 0.15 * sin(pop * PI))
		var c := Vector2(R_PX + 6.0, size.y * 0.5 + 1.0)
		var llenos: int = POR_TINTERO if completo() else fragmentos
		if completo():
			draw_circle(c, r * 1.18, Color(TINTA, 0.18))                  # halo del tintero entero
			Objetos.cuenco(self, c, r, TINTA)
		else:
			# I arriba a la izquierda, II arriba a la derecha, III abajo (en el orden en que se llenan).
			var cortes: Array = [[PI * 5.0 / 6.0, PI * 3.0 / 2.0], [-PI / 2.0, PI / 6.0], [PI / 6.0, PI * 5.0 / 6.0]]
			for i in range(POR_TINTERO):
				var poli: PackedVector2Array = _sector(c, r, float(cortes[i][0]), float(cortes[i][1]))
				var col: Color = Objetos.PIEDRA_TINTERO if i < llenos else HUECO
				draw_colored_polygon(poli, col)
				draw_polyline(poli + PackedVector2Array([poli[0]]), Objetos.PIEDRA_TINTERO.darkened(0.45) if i < llenos else Color(MenuPestanas.TINTA, 0.45), 1.2 if i < llenos else 1.0, true)
			# Cada fragmento que llevas trae su tramo de veta (una rama hacia el centro de su sector); el hueco, sin veta.
			for i in range(llenos):
				var am: float = (float(cortes[i][0]) + float(cortes[i][1])) * 0.5
				var dir: Vector2 = Vector2(cos(am), sin(am))
				var g: float = maxf(1.5, r * 0.12)
				draw_line(c + dir * r * 0.12, c + dir * r * 0.62, TINTA, g, true)
				draw_line(c + dir * r * 0.4, c + dir.rotated(0.5) * r * 0.72, TINTA, g * 0.7, true)
				draw_line(c + dir * r * 0.4, c + dir.rotated(-0.5) * r * 0.72, TINTA, g * 0.7, true)
		draw_arc(c, r, 0.0, TAU, 32, Color(MenuPestanas.TINTA, 0.8), 1.6, true)
		if pop > 0.0:
			draw_circle(c, r, Color(0.8, 0.9, 1.0, 0.5 * pop))
		var f: Font = TemaInterfaz.fuente()
		var x: float = c.x + r + 12.0
		draw_string(f, Vector2(x, 28.0), texto(), HORIZONTAL_ALIGNMENT_LEFT, size.x - x, 17, MenuPestanas.TINTA)
		draw_string(f, Vector2(x, 47.0), subtexto(), HORIZONTAL_ALIGNMENT_LEFT, size.x - x, 13, MenuPestanas.TINTA_SUAVE)


## El icono del objeto en grande: placa de pergamino, el MISMO dibujo que en su hueco (`BolsaUI.dibujar_objeto`) y el marco de su calidad (y el brillo de épico y legendario).
## 2/12: antes la placa era oscura y el dibujo el de código, distinto del hueco (las bayas: racimo en el hueco, tres círculos aquí).
class IconoGrande extends Control:
	var id: String = ""
	var calidad: String = Objetos.CALIDAD_COMUN

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _process(_delta: float) -> void:
		if MarcoCalidad.anima(calidad) and visible:
			queue_redraw()

	func _draw() -> void:
		if id == "":
			return
		var r := Rect2(Vector2.ZERO, size)
		var placa := StyleBoxFlat.new()
		placa.bg_color = BolsaUI.PERGAMINO_SOMBRA
		placa.border_color = BolsaUI.LINEA
		placa.set_border_width_all(2)
		placa.set_corner_radius_all(int(MarcoCalidad.RADIO_PX) + 2)
		placa.anti_aliasing = true
		placa.draw(get_canvas_item(), r.grow(-MarcoCalidad.INSET))
		BolsaUI.dibujar_objeto(self, id, size * 0.5 + Vector2(0.0, -2.0), size.x)
		MarcoCalidad.dibujar(self, r, calidad)


## LOS FILTROS DEL INVENTARIO (2/12): una píldora por filtro con cuántos objetos distintos hay; la elegida en tinta. Un clic elige; F pasa a la siguiente.
class Chips extends Control:
	const ALTO_PX: float = 24.0
	const SEP_PX: float = 6.0
	var menu: MenuPestanas

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_STOP

	func _rects() -> Array:
		var f: Font = TemaInterfaz.fuente()
		var cuentas: Dictionary = menu.cuentas_filtro() if menu != null else {}
		var x: float = 0.0
		var r: Array = []
		for i in MenuPestanas.FILTROS.size():
			var d: Dictionary = MenuPestanas.FILTROS[i]
			var texto: String = String(d["nombre"]) + ("  %d" % int(cuentas.get(String(d["id"]), 0)) if i > 0 else "")
			var ancho: float = f.get_string_size(texto, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x + 22.0
			r.append({"rect": Rect2(Vector2(x, 0.0), Vector2(ancho, ALTO_PX)), "texto": texto})
			x += ancho + SEP_PX
		return r

	func _draw() -> void:
		if menu == null:
			return
		var f: Font = TemaInterfaz.fuente()
		var rs: Array = _rects()
		for i in rs.size():
			var rr: Rect2 = rs[i]["rect"]
			var on: bool = i == menu.filtro
			BolsaUI._caja(MenuPestanas.TINTA if on else BolsaUI.PERGAMINO_CLARO, MenuPestanas.TINTA if on else BolsaUI.LINEA, 1, 12).draw(get_canvas_item(), rr)
			draw_string(f, Vector2(rr.position.x, rr.position.y + 17.0), String(rs[i]["texto"]), HORIZONTAL_ALIGNMENT_CENTER, rr.size.x, 13,
				BolsaUI.PERGAMINO_CLARO if on else MenuPestanas.TINTA)

	func _gui_input(ev: InputEvent) -> void:
		var mb := ev as InputEventMouseButton
		if mb == null or not mb.pressed or mb.button_index != MOUSE_BUTTON_LEFT or menu == null:
			return
		var rs: Array = _rects()
		for i in rs.size():
			if (rs[i]["rect"] as Rect2).has_point(mb.position):
				accept_event()
				menu.cambiar_filtro(i)
				return


## Icono de pestaña dibujado en código (`tipo` = id de la pestaña), centrado en `p`, de radio `r`. `fondo` es el color del papel (para los huecos del dibujo).
static func icono(c: CanvasItem, tipo: String, p: Vector2, r: float, col: Color, fondo: Color) -> void:
	match tipo:
		"inventario":
			c.draw_circle(p + Vector2(0.0, r * 0.25), r * 0.78, col)
			c.draw_rect(Rect2(p + Vector2(-r * 0.3, -r * 0.8), Vector2(r * 0.6, r * 0.5)), col)
			c.draw_line(p + Vector2(-r * 0.45, -r * 0.5), p + Vector2(r * 0.45, -r * 0.5), fondo, maxf(1.0, r * 0.14), true)
			c.draw_arc(p + Vector2(0.0, r * 0.3), r * 0.36, PI * 0.15, PI * 0.85, 8, fondo, maxf(1.0, r * 0.14), true)
		"grimorio":
			var izq := PackedVector2Array([p + Vector2(-r, -r * 0.55), p + Vector2(-r * 0.06, -r * 0.3), p + Vector2(-r * 0.06, r * 0.75), p + Vector2(-r, r * 0.5)])
			var der := PackedVector2Array([p + Vector2(r, -r * 0.55), p + Vector2(r * 0.06, -r * 0.3), p + Vector2(r * 0.06, r * 0.75), p + Vector2(r, r * 0.5)])
			c.draw_colored_polygon(izq, col)
			c.draw_colored_polygon(der, col)
			for k in range(3):
				var yy: float = -r * 0.05 + float(k) * r * 0.26
				c.draw_line(p + Vector2(-r * 0.78, yy - r * 0.08), p + Vector2(-r * 0.3, yy + r * 0.04), fondo, maxf(1.0, r * 0.1), true)
				c.draw_line(p + Vector2(r * 0.78, yy - r * 0.08), p + Vector2(r * 0.3, yy + r * 0.04), fondo, maxf(1.0, r * 0.1), true)
		"sintesis":
			var matraz := PackedVector2Array([p + Vector2(-r * 0.22, -r * 0.85), p + Vector2(r * 0.22, -r * 0.85), p + Vector2(r * 0.22, -r * 0.2),
				p + Vector2(r * 0.85, r * 0.75), p + Vector2(-r * 0.85, r * 0.75), p + Vector2(-r * 0.22, -r * 0.2)])
			c.draw_colored_polygon(matraz, col)
			c.draw_line(p + Vector2(-r * 0.4, r * 0.2), p + Vector2(r * 0.4, r * 0.2), fondo, maxf(1.0, r * 0.12), true)
			c.draw_circle(p + Vector2(-r * 0.12, r * 0.45), r * 0.1, fondo)
			c.draw_circle(p + Vector2(r * 0.22, r * 0.38), r * 0.07, fondo)
		"mapa":
			var hoja := PackedVector2Array([p + Vector2(-r, -r * 0.6), p + Vector2(-r * 0.33, -r * 0.4), p + Vector2(r * 0.33, -r * 0.6), p + Vector2(r, -r * 0.4),
				p + Vector2(r, r * 0.6), p + Vector2(r * 0.33, r * 0.4), p + Vector2(-r * 0.33, r * 0.6), p + Vector2(-r, r * 0.4)])
			c.draw_colored_polygon(hoja, col)
			c.draw_line(p + Vector2(-r * 0.33, -r * 0.4), p + Vector2(-r * 0.33, r * 0.6), fondo, maxf(1.0, r * 0.1), true)
			c.draw_line(p + Vector2(r * 0.33, -r * 0.6), p + Vector2(r * 0.33, r * 0.4), fondo, maxf(1.0, r * 0.1), true)
			c.draw_circle(p + Vector2(r * 0.6, -r * 0.05), r * 0.14, fondo)
		"misiones":
			c.draw_rect(Rect2(p + Vector2(-r * 0.65, -r * 0.9), Vector2(r * 1.3, r * 1.8)), col)
			for k in range(3):
				c.draw_line(p + Vector2(-r * 0.4, -r * 0.45 + float(k) * r * 0.45), p + Vector2(r * 0.4, -r * 0.45 + float(k) * r * 0.45), fondo, maxf(1.0, r * 0.12), true)
			c.draw_colored_polygon(PackedVector2Array([p + Vector2(r * 0.3, -r * 0.9), p + Vector2(r * 0.65, -r * 0.55), p + Vector2(r * 0.3, -r * 0.55)]), fondo)
		"estadisticas":
			for k in range(3):                       # tres barras de alturas distintas sobre una línea base
				var alto: float = r * (0.7 + 0.55 * float(k))
				c.draw_rect(Rect2(p + Vector2(-r * 0.85 + float(k) * r * 0.62, r * 0.8 - alto), Vector2(r * 0.46, alto)), col)
			c.draw_line(p + Vector2(-r, r * 0.85), p + Vector2(r, r * 0.85), col, maxf(1.0, r * 0.14), true)
		"ajustes":
			var dientes := PackedVector2Array()
			for k in range(16):
				var a: float = TAU * float(k) / 16.0
				var rr: float = r if (k / 2) % 2 == 0 else r * 0.74
				dientes.append(p + Vector2(cos(a), sin(a)) * rr)
			c.draw_colored_polygon(dientes, col)
			c.draw_circle(p, r * 0.34, fondo)
