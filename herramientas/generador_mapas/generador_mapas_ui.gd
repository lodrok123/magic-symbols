extends Control
## GENERADOR DE MAPAS — la herramienta visual (17/11/2026). Se abre con GENERADOR_MAPAS.cmd (raíz del repo; 2/12), que lanza la escena:
##   tools\Godot_v4.7.2-stable_win64.exe --path . res://herramientas/generador_mapas/GeneradorMapas.tscn
## Izquierda, en pestañas: «Mapa» (los parámetros; cada cambio regenera al momento), «Puzles», «Enemigos», «Cofres», «Salidas» y «Avanzado» (los parámetros
## opcionales que antes solo se podían poner desde scripts). Centro: la vista previa del mapa (rueda = zoom, botón derecho = mover,
## botón izquierdo = pintar con el pincel elegido). Derecha: resumen, validación y el texto exacto del .txt que se escribiría.
## Abajo: «Otra semilla» (F5), deshacer y rehacer (Ctrl+Z, Ctrl+Y o Ctrl+Mayús+Z), «Exportar a Godot» (escribe mundo/datos_nivel/mapas/<Nombre>.txt y
## escenas/Prueba<Nombre>.tscn) y «Probar en el juego» (exporta y abre el nivel en otra ventana). NADA se escribe en el proyecto hasta pulsar Exportar.
## El generador es `generador_mazmorra.gd` (datos puros) y lo que escribe los archivos, `exportador_mapa.gd`.
## 3/12 (FASE 1, «que retocar sea barato»): candado del plano en la barra de abajo («Plano libre» / «Plano fijado»; el primer retoque a mano lo fija solo, y
## con él F5 es «Otra tirada de contenido»); dados por etapa bajo CONTENIDO (pestaña Mapa); clic en una sala con el pincel «ninguno» = elegirla y retocarla
## (panel «Sala N» a la derecha; clic derecho sin arrastrar = su menú): otra tirada, otro puzle, dejar vacía, fijar y «Jugar desde aquí»; y «Retoques sin
## sitio» (panel derecho): nada se borra en silencio al cambiar la forma. Los mapas nuevos llevan `v: 2`; los antiguos se pasan con el aviso del panel derecho.
## 3/12 (FASE 3, «plantillas que rinden más»): en el panel de la sala, TRES ALTERNATIVAS con su dibujo (y «Más…»), «Reflejar (este ↔ oeste)» con tres estados y
## «Editar esta plantilla»; en la pestaña Puzles, el rango de DIFICULTAD del reparto, «Editar plantilla…», «Nueva plantilla…» y «Comprobar plantillas»; el EDITOR DE
## PLANTILLAS (editor_plantilla.gd: texto, hallazgos en vivo, vista previa con pinceles, guardar y probar) ocupa la herramienta hasta «Volver al mapa».
## 3/12 (FASE 2, «el recorrido lo dibuja Pablo»): algoritmo «Recorrido (receta)»: dibujas el grafo del nivel (cajas = salas, líneas = pasos con su cierre) en el
## EDITOR DEL RECORRIDO (editor_recorrido.gd, encima de la vista) y el generador pone una sala por caja y la rellena. «Ver recorrido» (abajo) dibuja ese grafo
## sobre cualquier mapa. Los lugares únicos (la cárcel…) se ponen a mano en la pestaña «Puzles» en los mapas sin receta. Recetas: generador_mapas/recetas/*.json.
## 3/12 (PASOS 1 y 1b de docs/ANALISIS_GENERADOR_USABILIDAD_2026-12-03.md): un nombre por cosa en todo lo que se lee (sala, puzle, lugar, dado, fijar solo salas, el candado
## es «Forma bloqueada» / «Forma libre», «libre» ya no se dice de las salas: «sala corriente»); el contenido de la pestaña Mapa en grupos con nombres paralelos; los controles que
## la receta (o el estilo) anula, apagados u ocultos con su motivo; el editor del recorrido se cierra solo desde su cabecera. Al dejar el ratón quieto sobre el mapa sale una
## FICHA (qué es, de qué sala, quién lo puso y con qué se enlaza: `describir_en` + `texto_ficha`, lo mismo que dice en corto la línea de abajo); la LEYENDA va detrás del botón
## «?» y solo lista lo que hay en el mapa; los iconos se distinguen por forma (familia) y color (elemento): ver ICONOS e ICONOS_VARIANTES.

const Generador = preload("res://herramientas/generador_mapas/generador_mazmorra.gd")
const Exportador = preload("res://herramientas/generador_mapas/exportador_mapa.gd")
const Catalogo = preload("res://herramientas/generador_mapas/catalogo_puzles.gd")
const EditorRecorrido = preload("res://herramientas/generador_mapas/editor_recorrido.gd")      # 3/12 (fase 2)
const EditorPlantilla = preload("res://herramientas/generador_mapas/editor_plantilla.gd")      # 3/12 (fase 3)
const Comprobador = preload("res://herramientas/generador_mapas/comprobador_plantillas.gd")    # 3/12 (fase 3): lo mismo que herramientas/comprobar_plantillas.gd
const Lotes = preload("res://herramientas/generador_mapas/lotes.gd")                           # 3/12 (fase 4): «Regenerar niveles…»

const C_FONDO: Color = Color(0.13, 0.12, 0.11)
const C_PANEL: Color = Color(0.17, 0.16, 0.15)
const C_MURO: Color = Color(0.23, 0.2, 0.19)
const C_SUELO: Color = Color(0.93, 0.89, 0.8)
const C_AGUA: Color = Color(0.45, 0.68, 0.82)
const C_TINTA: Color = Color(0.12, 0.1, 0.09)
const ROLES: Dictionary = {
	"inicio": ["inicio", Color(0.35, 0.75, 0.4)], "tesoro": ["tesoro", Color(0.95, 0.75, 0.2)],
	# 3/12 (paso 1b): «otra salida» era del mismo cian que el icono de la salida: ahora azul (el editor del recorrido usa el mismo, COLOR_TIPO).
	"llave": ["llave", Color(0.65, 0.45, 0.9)], "combate": ["se cierra", Color(0.9, 0.35, 0.3)], "salida": ["otra salida", Color(0.2, 0.42, 0.8)], "puzle": ["puzle del catálogo", Color(0.1, 0.6, 0.55)],
	# 2/12: estas cuatro salas no tenían color propio y se veían como una sala cualquiera.
	"campamento": ["campamento goblin", Color(0.85, 0.45, 0.1)], "jefe": ["arena del jefe", Color(0.8, 0.2, 0.6)],
	"grande": ["sala grande (muestrario)", Color(0.45, 0.55, 0.9)], "cabana": ["cabaña", Color(0.55, 0.38, 0.2)],
}
## tipo de objeto → [letra que se pinta, color, forma, nombre]. 3/12 (paso 1b): la FORMA dice la FAMILIA y el COLOR el ELEMENTO (o el material). Formas (`Vista.dibujar_icono`):
##   0 círculo = goblins y gente · 1 cuadrado = objetos, cofres, puertas y mecanismos · 2 gota = limos · 3 rombo = bestias (jabalí, gatopedro)
##   4 hexágono = enemigos grandes y jefes (gólem, elemental, dragón, Coca) · 5 triángulo = trampas de pared · 6 anillo = espíritus (mouro, Santa Compaña).
## Colores de elemento: fuego (0.9, 0.3, 0.12) · agua (0.2, 0.5, 0.9) · tierra (0.6, 0.45, 0.2) · piedra (0.55, 0.55, 0.6) · madera (0.55, 0.38, 0.22).
## Un quinto valor `true` = lleva costra o coraza: se dibuja con borde doble. Las VARIANTES de un mismo tipo (limo de agua, jabalí con barda de madera…) están en ICONOS_VARIANTES.
## TABLA DE LO QUE CAMBIÓ el 3/12 (choques de letra con el plano, o el mismo color para dos cosas distintas):
##   gólem        «g» gris (= placa; `g` = camino del plano)      → «Gó», hexágono, piedra tostada
##   jabalí       «v» (`v` = hierba alta)                         → «Ja», rombo; gris si la barda es de piedra, marrón si es de madera
##   contador     «#» naranja (`#` = pared; = brasero)           → «Nº», rojo óxido
##   cofre común  «c» (`c` = cauce del editor de plantillas)     → «¢»
##   llegada      «e» verde (= inicio)                            → verde lima
##   puerta con llave violeta (= cofre de la llave)               → violeta oscuro
##   cofre legendario oro (≈ cofre del tesoro)                    → naranja
##   limos: gota; sin teñir verde, fuego rojo, agua azul, tierra ocre; grande «L»; con costra o coraza, borde doble y tono más oscuro
##   goblin con coraza: barro ocre o brasa roja, borde doble · mouro y Santa Compaña: anillo · trampas: triángulo · gólem, elemental, dragón y Coca (azul agua): hexágono
##   papel de sala «otra salida» (= icono de salida) → azul (ROLES); en el editor del recorrido, «lugar» (= «sala grande») → rosa (COLOR_TIPO)
const ICONOS: Dictionary = {
	"inicio": ["S", Color(0.2, 0.65, 0.3), 0, "inicio de la jugadora"], "salida": ["E", Color(0.25, 0.7, 0.8), 1, "salida a otro nivel"],
	"entrada": ["e", Color(0.55, 0.85, 0.3), 0, "llegada desde otro nivel"],
	"puerta": ["P", Color(0.45, 0.3, 0.2), 1, "puerta cerrada (la abre su activador)"], "puente": ["=", Color(0.2, 0.45, 0.7), 1, "puente plegado (lo tiende su activador)"],
	"contador": ["Nº", Color(0.62, 0.2, 0.12), 1, "contador de braseros (activador)"], "placa": ["_", Color(0.5, 0.5, 0.55), 1, "placa de peso (activador)"],
	"bloque": ["B", Color(0.4, 0.38, 0.36), 1, "bloque empujable"], "catalogo": ["?", Color(0.1, 0.5, 0.48), 1, "pieza de un puzle del catálogo"],
	"guerrero": ["W", Color(0.8, 0.25, 0.2), 0, "goblin guerrero"], "arquero": ["A", Color(0.85, 0.45, 0.15), 0, "goblin arquero"],
	"brasero": ["T", Color(0.95, 0.6, 0.15), 0, "brasero"], "jarron": ["j", Color(0.6, 0.5, 0.38), 0, "jarrón"],
	"recolectable": ["r", Color(0.45, 0.72, 0.3), 0, "recolectable: sitio posible (al cargar el nivel se sortea cuáles se ocupan)"],       # 30/11: parámetro `recolectables` (1/12: sitios candidatos, no plantas fijas)
	"fuente": ["f", Color(0.55, 0.38, 0.2), 1, "fuente de ingredientes (árbol, colmena, nido, veta, cristal)"],       # 1/12: parámetro `fuentes_reactivas`
	"cofre_tesoro": ["$", Color(0.9, 0.7, 0.1), 1, "cofre del tesoro"], "cofre_llave": ["K", Color(0.6, 0.4, 0.85), 1, "cofre de la llave"],
	"puerta_llave": ["L", Color(0.38, 0.22, 0.6), 1, "puerta con llave"], "cerrojo": ["X", Color(0.85, 0.3, 0.25), 1, "cerrojo de sala"],
	# Enemigos y cofres añadidos a mano (pestañas «Enemigos» y «Cofres»).
	"limo": ["l", Color(0.3, 0.7, 0.35), 2, "limo"], "golem": ["Gó", Color(0.66, 0.56, 0.4), 4, "gólem de piedra"], "chaman": ["h", Color(0.6, 0.3, 0.7), 0, "chamán"],      # 2/12: «h» (de hechicero): la «c» era también el cofre común
	"mouro": ["m", Color(0.35, 0.6, 0.75), 6, "mouro"], "elemental": ["G", Color(0.15, 0.45, 0.2), 4, "elemental del bosque (jefe)"],
	"cofre_comun": ["¢", Color(0.6, 0.42, 0.22), 1, "cofre común"], "cofre_epico": ["é", Color(0.55, 0.3, 0.8), 1, "cofre épico"],
	"cofre_legendario": ["!", Color(0.95, 0.45, 0.1), 1, "cofre legendario"],
	# 22/11: el campamento goblin (la empalizada `x` se ve como letra del plano).
	"puerta_goblin": ["y", Color(0.75, 0.35, 0.1), 1, "puerta goblin (arde)"], "torre_goblin": ["o", Color(0.55, 0.3, 0.15), 1, "torre goblin (arde)"],
	"tienda_goblin": ["t", Color(0.5, 0.42, 0.3), 1, "tienda goblin"], "estandarte_goblin": ["V", Color(0.7, 0.2, 0.15), 1, "estandarte goblin"],
	# 24/11: el bosque abierto.
	# 24/11 (Pablo): el gatopedro (pestaña «Enemigos») y el barril de pólvora (pestaña «Cofres»).
	"gatopedro": ["p", Color(0.85, 0.55, 0.25), 3, "gatopedro (huye)"], "barril": ["b", Color(0.75, 0.2, 0.1), 1, "barril de pólvora"],
	# 30/11 (Pablo): el jabalí con barda (pestaña «Enemigos»). 3/12: sus dos variantes ya no se dibujan igual (ICONOS_VARIANTES); este es el de una barda desconocida.
	"verraco": ["Ja", Color(0.42, 0.36, 0.3), 3, "jabalí con barda (embiste)"],
	# 1/12 (Pablo): el goblin asesino (pestaña «Enemigos»): casi invisible, lo revelan el fuego y la luz.
	"asesino": ["s", Color(0.2, 0.2, 0.28), 0, "goblin asesino (sigilo)"],
	# 3/12 (Pablo: «que estén todos los enemigos nuevos»): los que faltaban en la pestaña «Enemigos» y en el reparto por bioma. Letras que no usa ningún otro icono ni el plano.
	"goblin_escudo": ["D", Color(0.72, 0.3, 0.25), 0, "goblin con escudo"], "goblin_coraza": ["Q", Color(0.5, 0.44, 0.38), 0, "goblin con coraza (barro o brasa)", true],
	"compana": ["Ñ", Color(0.62, 0.66, 0.78), 6, "Santa Compaña (su camino va en el texto)"], "mamoa": ["M", Color(0.42, 0.46, 0.5), 1, "mámoa del mouro (tápala y no vuelve)"],
	"coca": ["Ç", Color(0.2, 0.5, 0.9), 4, "Coca (jefe del agua)"], "dragon_jefe": ["J", Color(0.75, 0.15, 0.1), 4, "dragón jefe"],
	"trampa_flechas": ["F", Color(0.45, 0.4, 0.3), 5, "trampa de flechas (en el muro)"], "trampa_dragon": ["Y", Color(0.85, 0.35, 0.1), 5, "cabeza de dragón (en el muro)"],
	# 26/11: la cabaña del guardabosques (parámetro `cabana`: la casa, su atrezo y la guardabosques son objetos de este tipo).
	"cabana": ["C", Color(0.6, 0.4, 0.22), 1, "cabaña del guardabosques (casa, atrezo o ella)"],
}
## 3/12 (paso 1b): las VARIANTES de un tipo, que la herramienta saca de la línea `; pieza` de cada objeto (`clave_icono`). Misma forma que su tipo; el color, por elemento o
## material. Las claves son las de Generador.ENEMIGOS (de ahí sale también su nombre). Van aparte porque ICONOS no repite letras (prueba_generador_densidad.gd).
const ICONOS_VARIANTES: Dictionary = {
	"limo_fuego": ["l", Color(0.9, 0.3, 0.12), 2, "limo de fuego"], "limo_agua": ["l", Color(0.2, 0.5, 0.9), 2, "limo de agua"],
	"limo_tierra": ["l", Color(0.6, 0.45, 0.2), 2, "limo de tierra"], "limo_grande": ["L", Color(0.3, 0.7, 0.35), 2, "limo grande"],
	"limo_brasa": ["l", Color(0.7, 0.18, 0.08), 2, "limo de fuego con costra de brasa", true], "limo_barro": ["l", Color(0.45, 0.32, 0.14), 2, "limo de tierra con coraza de barro", true],
	"verraco_piedra": ["Ja", Color(0.55, 0.55, 0.6), 3, "jabalí con barda de piedra"], "verraco_madera": ["Ja", Color(0.55, 0.38, 0.22), 3, "jabalí con barda de madera"],
	"goblin_coraza_barro": ["Q", Color(0.6, 0.45, 0.2), 0, "goblin con coraza de barro", true], "goblin_coraza_brasa": ["Q", Color(0.9, 0.3, 0.12), 0, "goblin con costra de brasa", true],
}
const TIPOS_ENEMIGO: Array[String] = ["guerrero", "arquero", "limo", "golem", "chaman", "mouro", "elemental", "gatopedro", "verraco", "asesino",
	"goblin_escudo", "goblin_coraza", "compana", "coca", "dragon_jefe"]       # 3/12: los nuevos (los mismos que Generador.TIPOS_ENEMIGO)
const TIPOS_COFRE: Array[String] = ["cofre_tesoro", "cofre_llave", "cofre_comun", "cofre_epico", "cofre_legendario"]
## Cambiar uno de estos cambia la forma del mapa: los retoques pintados a mano dejan de tener sentido y se borran.
const CLAVES_FORMA: Array[String] = ["algoritmo", "semilla", "ancho", "alto", "sala_min", "sala_max", "reparto", "densidad_salas", "puertas", "recto", "callejones",
	"ancho_pasillo", "forma", "relleno", "silueta", "metodo", "octavas", "tamano_sala", "suavizados", "region_min", "agua", "n_salas", "lado_min", "lado_max", "simetria", "pasillos", "bucles",
	"claros", "tamano_claro", "ancho_camino", "sinuosidad", "bucles_claros", "apertura", "hierba_alta", "rio", "ancho_rio", "lados_salida", "paso_tierra", "ancho_precipicio"]

## Los campos del panel. t: titulo | opcion | int | float | bool | texto. `alg`: solo se ve con ese algoritmo.
const CAMPOS: Array = [
	{"t": "titulo", "r": "MAPA"},
	# 3/12 (paso 1): «sala» también en el bosque (se dibuja como claro, y solo se dice «claro» para aclararlo).
	{"k": "algoritmo", "r": "Algoritmo", "t": "opcion", "op": [["salas", "Salas y pasillos (donjon)"], ["cueva", "Cueva orgánica (roca o bosque)"], ["pagina", "Una página (sala a sala)"],
		["bosque", "Bosque abierto (salas en claros, con caminos)"], ["recorrido", "Recorrido (receta: lo dibujas tú)"]],
		"a": "Salas y pasillos: rejilla de salas unidas por un laberinto podado.\nCueva: roca natural por autómata celular, con agua.\nUna página: crece desde la entrada pegando salas, con simetría y bucles.\nBosque abierto: salas (claros del bosque) unidas por caminos de tierra entre árboles, con hierba, río, salidas en el borde y paso de tierra. Sin puertas ni cerrojos.\nRecorrido: TÚ dibujas el recorrido (qué salas hay, en qué orden y qué cierra cada paso) en el editor del recorrido;\nel generador pone una sala por caja y la rellena. Se guarda como receta (generador_mapas/recetas/)."},
	{"k": "semilla", "r": "Semilla", "t": "int", "min": 0, "max": 9999999, "a": "La misma semilla con los mismos parámetros da siempre el mismo mapa."},
	{"k": "ancho", "r": "Ancho (casillas)", "t": "int", "min": 12, "max": 120, "a": "Una casilla son 2,3 u del juego. La Cueva mide 27 × 25; el Bosque 02, 40 × 40.\nCon «Recorrido» y «Tamaño automático», no se usa."},
	{"k": "alto", "r": "Alto (casillas)", "t": "int", "min": 12, "max": 120},
	# 3/12 (fase 2): la receta del recorrido (fila hecha a mano en `_fila_receta`) y el tamaño automático. «Lado mínimo» y «Lado máximo» son los de «Una página».
	{"t": "titulo", "r": "RECORRIDO (RECETA)", "alg": "recorrido"},
	{"k": "receta", "r": "Receta", "t": "receta", "alg": "recorrido"},
	{"k": "tamano_auto", "r": "Tamaño automático", "t": "bool", "alg": "recorrido",
		"a": "Marcado: el mapa mide lo que ocupe el recorrido más 2 casillas de roca por lado (ancho y alto no se usan).\nDesmarcado: el recorrido se centra en un mapa de «Ancho» × «Alto» (si no cabe, lo dice)."},
	{"t": "titulo", "r": "SALAS Y PASILLOS", "alg": "salas"},
	{"k": "ancho_pasillo", "r": "Ancho de pasillo", "t": "int", "min": 1, "max": 3, "alg": "salas", "a": "Casillas de ancho de cada pasillo. Las salas crecen en la misma proporción. Con 1, los pasillos son de una sola casilla (difícil para combatir)."},
	{"k": "sala_min", "r": "Sala mínima (huecos)", "t": "int", "min": 1, "max": 8, "alg": "salas", "a": "Lado mínimo de una sala, en huecos de pasillo. Con pasillo de 2, una sala de 3 huecos mide 8 casillas."},
	{"k": "sala_max", "r": "Sala máxima (huecos)", "t": "int", "min": 1, "max": 10, "alg": "salas"},
	{"k": "reparto", "r": "Reparto de salas", "t": "opcion", "op": [["dispersas", "Dispersas"], ["densas", "Densas (llenan el mapa)"]], "alg": "salas"},
	{"k": "densidad_salas", "r": "Cantidad de salas", "t": "float", "min": 0.2, "max": 3.0, "paso": 0.1, "alg": "salas", "a": "1 = lo normal para el tamaño del mapa."},
	{"k": "puertas", "r": "Puertas por sala (%)", "t": "int", "min": 0, "max": 200, "paso": 10, "alg": "salas", "a": "50 = lo normal (según el tamaño de la sala). 0 = una sola puerta por sala."},
	{"k": "recto", "r": "Pasillos rectos (%)", "t": "int", "min": 0, "max": 100, "paso": 5, "alg": "salas", "a": "0 = laberinto retorcido; 100 = pasillos largos y rectos."},
	{"k": "callejones", "r": "Podar callejones (%)", "t": "int", "min": 0, "max": 100, "paso": 5, "alg": "salas", "a": "100 = no queda ningún pasillo sin salida; 0 = se queda el laberinto entero."},
	{"k": "forma", "r": "Forma del mapa", "t": "opcion", "op": [["rectangulo", "Rectángulo"], ["caja", "Caja (hueco central)"], ["cruz", "Cruz"], ["redonda", "Redonda"]], "alg": "salas"},
	{"t": "titulo", "r": "CUEVA ORGÁNICA", "alg": "cueva"},
	{"k": "metodo", "r": "Método", "t": "opcion", "op": [["fractal", "Fractal (ruido en octavas)"], ["automata", "Autómata celular"]], "alg": "cueva",
		"a": "Fractal: salas anchas unidas por gargantas, con el borde recortado a varias escalas.\nAutómata: galerías más enredadas y parejas."},
	{"k": "tamano_sala", "r": "Tamaño de las salas", "t": "float", "min": 4.0, "max": 40.0, "paso": 1.0, "alg": "cueva", "a": "Solo fractal: casillas que mide, más o menos, cada bolsa de la cueva. Pequeño = muchas salitas; grande = pocas y amplias."},
	{"k": "octavas", "r": "Detalle (octavas)", "t": "int", "min": 1, "max": 6, "alg": "cueva", "a": "Solo fractal: 1 = formas lisas y redondas; 5-6 = borde muy recortado, con recovecos."},
	{"k": "relleno", "r": "Roca inicial (%)", "t": "int", "min": 30, "max": 75, "alg": "cueva", "a": "Menos = cueva abierta; más = galerías estrechas. Entre 42 y 48 da las mejores."},
	{"k": "silueta", "r": "Silueta irregular (%)", "t": "int", "min": 0, "max": 100, "paso": 5, "alg": "cueva", "a": "0 = la cueva llena todo el rectángulo. Más = una mancha irregular con brazos y entrantes, como las del Cave Generator."},
	{"k": "suavizados", "r": "Suavizados", "t": "int", "min": 0, "max": 12, "alg": "cueva", "a": "Pasadas del autómata: más = paredes más redondas."},
	{"k": "region_min", "r": "Bolsa mínima (casillas)", "t": "int", "min": 1, "max": 80, "alg": "cueva", "a": "Las bolsas sueltas más pequeñas que esto se tapan; las demás se unen con un túnel."},
	{"k": "agua", "r": "Agua (%)", "t": "int", "min": 0, "max": 40, "alg": "cueva", "a": "Parte del suelo que se inunda (lo más bajo). Si el agua parte la cueva, se abre un vado."},
	{"t": "titulo", "r": "UNA PÁGINA", "alg": "pagina"},
	{"k": "n_salas", "r": "Número de salas", "t": "int", "min": 2, "max": 40, "alg": "pagina", "a": "Pequeña 3-6, mediana 6-12, grande 12-25. Si no caben, avisa."},
	{"k": "lado_min", "r": "Lado mínimo (casillas)", "t": "int", "min": 2, "max": 12, "alg": "pagina,recorrido",
		"a": "El lado más corto de una sala. Con «Recorrido»: el de las cajas sin tamaño a mano (inicio, combate, tesoro, salidas y salas corrientes; 3 como poco)."},
	{"k": "lado_max", "r": "Lado máximo (casillas)", "t": "int", "min": 2, "max": 16, "alg": "pagina,recorrido",
		"a": "El lado más largo de una sala. Con «Recorrido»: el de las cajas sin tamaño a mano."},
	{"k": "simetria", "r": "Grupos simétricos", "t": "bool", "alg": "pagina", "a": "Las salas a los lados del eje de la entrada salen por parejas."},
	{"k": "pasillos", "r": "Pasillos (%)", "t": "int", "min": 0, "max": 90, "paso": 5, "alg": "pagina", "a": "Cuántas de las «salas» nuevas son pasillos largos y estrechos."},
	{"k": "bucles", "r": "Bucles (%)", "t": "int", "min": 0, "max": 100, "paso": 5, "alg": "pagina", "a": "Puertas de más entre salas vecinas, para que no sea un árbol puro."},
	{"t": "titulo", "r": "BOSQUE ABIERTO", "alg": "bosque"},
	{"k": "claros", "r": "Salas de dentro (claros)", "t": "int", "min": 0, "max": 30, "alg": "bosque", "a": "Salas (claros del bosque) además de la del inicio y las de las salidas. Si no caben, avisa (agranda el mapa o achica las salas)."},
	{"k": "tamano_claro", "r": "Tamaño de las salas (claros)", "t": "int", "min": 2, "max": 8, "alg": "bosque", "a": "Radio de cada sala (claro), en casillas (el borde lo mueve un ruido para que no salgan redondos)."},
	{"k": "ancho_camino", "r": "Ancho del camino", "t": "int", "min": 1, "max": 4, "alg": "bosque", "a": "Casillas de ancho de los caminos de tierra (letra g)."},
	{"k": "sinuosidad", "r": "Caminos sinuosos (%)", "t": "int", "min": 0, "max": 100, "paso": 5, "alg": "bosque", "a": "0 = caminos rectos de sala a sala; 100 = muy combados y con serpenteo."},
	{"k": "bucles_claros", "r": "Bucles (%)", "t": "int", "min": 0, "max": 100, "paso": 5, "alg": "bosque", "a": "Caminos de más entre salas cercanas, para que haya rodeos y no un solo recorrido.\nLas salas de las salidas nunca llevan bucles: se llega por un solo camino."},
	{"k": "apertura", "r": "Apertura (%)", "t": "int", "min": 0, "max": 100, "paso": 5, "alg": "bosque", "a": "Cuánta hierba se abre alrededor de caminos y salas, a manchas. 0 = solo caminos entre árboles; 100 = bosque muy abierto."},
	{"k": "hierba_alta", "r": "Hierba alta (%)", "t": "int", "min": 0, "max": 100, "paso": 5, "alg": "bosque", "a": "Parte de la hierba que es alta (letra v: arde y propaga el fuego)."},
	{"k": "rio", "r": "Río", "t": "opcion", "op": [["ns", "De norte a sur"], ["eo", "De este a oeste"], ["no", "Sin río"]], "alg": "bosque",
		"a": "Un río de borde a borde con orillas de hierba. Donde lo cruza un camino queda un vado de piedras (letra R)."},
	{"k": "ancho_rio", "r": "Ancho del río", "t": "int", "min": 1, "max": 4, "alg": "bosque"},
	{"k": "lados_salida", "r": "Lados de las salidas", "t": "texto", "alg": "bosque",
		"a": "Uno por cada salida de «Salidas», en el mismo orden y separados por comas: n, s, e, o (o vacío / - = dentro del bosque).\nLa primera es la del inicio. Ejemplo con 4 salidas: s, o, s, e"},
	{"k": "paso_tierra", "r": "Paso de tierra en la salida nº", "t": "int", "min": 0, "max": 9, "alg": "bosque",
		"a": "0 = ninguno. Con 2, 3…: el camino de esa salida queda cortado por un PRECIPICIO (casillas sin suelo, en negro en la vista)\nque se alarga a los lados hasta que no se puede rodear. Se cruza con el puente de tierra (tierra + suelo + flecha, +1 casilla por línea) lanzado desde el borde.\nLa 1 no vale: es la del inicio."},
	{"k": "cabana", "r": "Cabaña del guardabosques", "t": "opcion", "op": [["no", "Ninguna"], ["prov_house_02", "Casa de madera (Provencal 02)"]], "alg": "bosque",
		"a": "Una casa en la sala corriente más grande, con su atrezo (barriles, carreta, huerto, valla…) y la guardabosques delante. Esa sala queda SIN enemigos ni jarrones.\nSolo el exterior. Para elegir el sitio: «Centro de la cabaña»."},
	{"k": "cabana_en", "r": "Centro de la cabaña (x,y)", "t": "texto", "alg": "bosque", "a": "Vacío = el generador elige la sala y el sitio. Con «x,y» la casa se centra en esa casilla (tiene que ser suelo libre de una sala, con patio delante)."},
	{"k": "rotulos_claros", "r": "Rótulos por sala", "t": "bool", "alg": "bosque", "a": "Una zona con rótulo al entrar en cada sala con papel: la entrada, cada puzle (con su título), el campamento, la cabaña…"},
	{"k": "titulos_claros", "r": "Títulos de salas (id=Título;…)", "t": "texto", "alg": "bosque", "a": "Pone nombre a mano a las salas: «3=El arroyo;5=Los tres fuegos». El id es el número de sala. Va con «Rótulos por sala»."},
	{"t": "titulo", "r": "CONTENIDO"},
	# 3/12 (paso 1): el contenido, en grupos con un subtítulo y nombres paralelos: lo principal («Puzles repartidos solos», «Pasos cerrados (barreras)») y debajo, con «·», lo
	# que lo matiza. Antes eran nombres mezclados («Puzles del catálogo», «Barreras con puzle», «Activador: braseros», «Barrera: puentes»…). Las claves no cambian.
	{"t": "sub", "r": "ENEMIGOS"},
	{"k": "enemigos", "r": "Enemigos (cantidad)", "t": "float", "min": 0.0, "max": 4.0, "paso": 0.1, "a": "0 = ninguno; 1 = un goblin por cada ~22 casillas de sala (más en las lejanas); 5 por sala como mucho.\nCon «Enemigos según el bioma» (Avanzado; de serie en un mapa nuevo) eso es el COSTE: un gólem o un mouro cuentan como tres goblins y un jabalí como cuatro."},
	{"k": "arqueros", "r": "· arqueros entre los goblins (%)", "t": "int", "min": 0, "max": 100, "paso": 5, "a": "Parte de los goblins que son arqueros (letra A) en vez de guerreros (W)."},
	{"k": "salas_cerradas", "r": "· salas que se cierran (%)", "t": "int", "min": 0, "max": 100, "paso": 5, "a": "Salas con enemigos que cierran sus puertas al entrar y se abren al vencer (cerrojo + vigía)."},
	{"t": "sub", "r": "PUZLES"},
	{"k": "puzles", "r": "Puzles repartidos solos", "t": "int", "min": 0, "max": 12, "a": "Cuántos puzles del catálogo reparte el generador solo, en salas corrientes. Para poner uno concreto en una sala: panel de la sala («Otro puzle»),\npestaña «Puzles» o pincel «puzle: …» y clic en la sala. El catálogo está en herramientas/generador_mapas/catalogo/ (un .txt por puzle)."},
	{"k": "solo_aceptados", "r": "· solo los aceptados", "t": "bool", "a": "Para MAPAS OFICIALES: el generador solo reparte (y usa de activador) los puzles que Pablo ha ACEPTADO en playtest\n(✔ en la pestaña Puzles; `; validacion aceptado` en su .txt). Los demás se pueden poner a mano, pero avisa."},
	{"t": "sub", "r": "PASOS CERRADOS"},
	{"k": "barreras", "r": "Pasos cerrados (barreras)", "t": "int", "min": 0, "max": 8, "a": "Pasos obligados cerrados por una puerta o un puente que abre un activador (un puzle puesto antes del paso), o por un precipicio.\nLa flecha amarilla de la vista une cada activador con lo que abre. Con el pincel «enlazar» se cambia a mano."},
	{"k": "b_braseros", "r": "· se abren con braseros", "t": "bool", "a": "Puzles del catálogo que acaban en un contador de braseros (braseros_puerta): al encenderlos, se abre."},
	{"k": "b_placa", "r": "· se abren con placa", "t": "bool", "a": "Puzles del catálogo que acaban en una placa (piedra_pista): un bloque de piedra en una pista cerrada por paredes, que se empuja hasta la placa.\nPara que otro puzle valga de activador, ponle «; barrera si» en su .txt."},
	{"k": "b_puente", "r": "· pueden ser puentes", "t": "bool", "a": "Marcado: algunos pasos cerrados son puentes plegados bajo el agua, que tiende un activador. Desmarcado: no hay.\nEl tipo de cada barrera sale al azar entre los marcados (puerta solo en puertas de sala)."},
	{"k": "b_precipicio", "r": "· pueden ser precipicios", "t": "bool", "a": "Marcado: algunas barreras son un PRECIPICIO (casillas sin suelo, en negro) que se cruza con el puente de tierra\n(tierra + suelo + flecha, +1 casilla por línea) lanzado desde el borde. No lleva activador. Su hondo es «hondo del precipicio» si el paso es un pasillo; en una puerta de sala, 1."},
	{"k": "ancho_precipicio", "r": "· hondo del precipicio (casillas)", "t": "int", "min": 1, "max": 5,
		"a": "Las casillas de vacío que hay que cruzar (paso de tierra del bosque y barreras precipicio en pasillos). El puente (tierra + suelo + flecha) cubre 2 casillas y +1 por cada línea:\ncon 4 hacen falta 2 líneas."},
	{"t": "sub", "r": "SALAS CON PAPEL"},
	{"k": "tesoro", "r": "Sala del tesoro", "t": "bool", "a": "La sala más lejana lleva un cofre (60 de oro y una poción)."},
	{"k": "llave", "r": "· cerrada con llave", "t": "bool", "a": "La sala del tesoro se cierra con una puerta de llave; la llave está en el cofre de otra sala lejana, que aparece al limpiarla."},
	{"k": "campamentos", "r": "Campamentos goblin", "t": "int", "min": 0, "max": 4, "a": "Salas grandes (7 × 6 o más) lejos del inicio que se vuelven campamento goblin: empalizada con puertas que arden,\nfogata, torre, tiendas, estandarte, guardias (y chamán si es grande), vigía y un cofre épico que aparece al limpiarlo."},
	{"k": "sala_jefe", "r": "Sala del jefe", "t": "opcion", "op": [["no", "No"], ["auto", "Según el estilo (cueva: gólem · bosque: elemental)"], ["jefe_golem", "Gólem (cueva)"], ["jefe_elemental", "Elemental del bosque"]],
		"a": "La sala grande (6 × 6 o más) más lejana del inicio se vuelve la arena de un enemigo grande, con vigía y un COFRE LEGENDARIO al vencerlo.\nGólem: con dos limos, y la sala se cierra al entrar (si tiene 6 casillas de boca o menos). Elemental: en una sala del bosque, sin cerrojo (zona abierta).\nTambién se pone a mano en una sala concreta: pestaña «Puzles», «Sala del jefe: …»."},
	{"t": "sub", "r": "DECORADO"},
	{"k": "charcas", "r": "Salas con charca (%)", "t": "int", "min": 0, "max": 100, "paso": 5, "a": "Salas de 5 × 5 o más con una charca de agua honda en medio."},
	{"k": "braseros", "r": "Braseros por sala", "t": "float", "min": 0.0, "max": 4.0, "paso": 0.5, "a": "En los rincones. Nacen apagados: se encienden con fuego."},
	{"k": "jarrones", "r": "Jarrones por sala", "t": "float", "min": 0.0, "max": 6.0, "paso": 0.5, "a": "Contra la pared del fondo. Dan oro (o poción, 1 de cada 5)."},
	{"t": "titulo", "r": "NIVEL"},
	{"k": "nombre", "r": "Nombre del nivel", "t": "texto", "a": "Letras sin acento, cifras y «_». Será mapas/<Nombre>.txt y escenas/Prueba<Nombre>.tscn."},
	{"k": "estilo", "r": "Estilo", "t": "opcion", "op": [["cueva", "Cueva (roca)"], ["bosque", "Bosque (árboles)"], ["pantano", "Pantano (barro)"], ["ruinas", "Ruinas (muros del pack)"]], "a": "Cómo dibuja la maqueta las paredes y el suelo.\nRuinas = el bosque, pero las paredes «#» que tocan una sala son muros finos del pack Stylescape: Ruins (los de más adentro, árboles).\nNecesita el pack generado en esta máquina (ver arte/stylescape/LEEME.md); si no está, sale como el bosque."},
	{"k": "paredes", "r": "Paredes (cueva)", "t": "opcion", "estilo": "cueva", "op": [["kit", "Kit de cueva"], ["lostcave", "Rocas del pack Lost Cave"]], "a": "Con estilo cueva: de qué se hacen las paredes «#».\nLost Cave = rocas del pack Stylized Lost Cave mirando a cada sala, setas y cristalitos junto a la pared.\nNecesita el pack generado en esta máquina (tools\\preparar_lostcave.cmd); si no está, sale el kit."},
	{"k": "luz", "r": "Luz", "t": "opcion", "op": [], "a": "La fila de LuzZona3D.ZONAS que ilumina el nivel."},
	{"k": "kit", "r": "Kit de la jugadora", "t": "opcion", "op": [["pruebas", "Pruebas (todo)"], ["demo", "Demo: fuego, agua, tierra"], ["demo_inicio", "Arranque de la demo: fuego, flecha (sin barrera: 28/11)"], ["proto_bosques", "Proto de los bosques: fuego, agua, flecha, línea, rebote, buscar"],
		["bosque", "Bosque: fuego y flecha"], ["nivel1", "Nivel 1: fuego, flecha, barrera"], ["gruta", "Gruta: fuego y flecha"], ["barrera", "Barrera: fuego, tierra, hielo"], ["todo", "Todo"]],
		"a": "El kit con que empieza la jugadora en la escena exportada (Lanzador3D.PROGRESIONES).\nSus sellos y glifos son las RUNAS con que se filtran los puzles del catálogo: solo se reparten solos los que se pueden resolver.\nEn la pestaña «Puzles» se pueden marcar o desmarcar runas sueltas (lo que la jugadora ya habrá ganado, por ejemplo)."},
	{"k": "rotulo", "r": "Rótulo al entrar", "t": "bool", "a": "Una zona que cubre el mapa y enseña el nombre la primera vez."},
	{"k": "terreno", "r": "Pintar terreno", "t": "bool", "a": "Los pasillos van de tierra pisada y la sala del tesoro, enlosada (en estilo cueva no se enlosa).\nSin esto todo el suelo es igual y no hay juntas entre suelos que enseñar."},
	{"k": "acabado", "r": "Acabado del terreno", "t": "bool", "a": "Orillas del agua como en Bosque 01 (orilla integrada, ribera curva con cantos) y juntas y bordes como en Monte Sumicio\n(más relieve, hierba entremezclada con la tierra y la piedra). En estilo cueva solo las orillas.\nEs el acabado de serie de todos los niveles del juego; sin la casilla, este nivel se exporta sin él."},
	{"k": "decorado", "r": "Decorado con variedad", "t": "bool", "a": "Árboles, arbustos y rocas de los packs (Pure Nature) mezclados con los de siempre, y una capa de riqueza sobre el suelo de hierba:\nhierba corta, flores en corros, trébol, ramas y, de vez en cuando, un resto de ruina. Todo es solo decorado (sin colisión).\nQué piezas y con qué peso: presentacion/tabla_decorado_bioma.gd. Cuánta cantidad: presentacion/riqueza_suelo_3d.gd.\nSin la casilla, la escena se exporta con la variedad apagada (el decorado de siempre)."},
	{"k": "ruinas_completas", "r": "Ruinas completas (suelo y vestido)", "t": "bool", "estilo": "ruinas", "a": "Solo con el estilo «ruinas»: el suelo de las salas y los pasillos se enlosa con losas ROTAS (con la hierba asomando por donde falta losa) y el nivel se\nviste con piezas del pack Stylescape: pilares pegados a los muros, un arco sobre cada puerta y escombros. Todo es aspecto (la colisión y la rejilla no cambian).\nSin la casilla, el estilo ruinas queda como antes (prado con muros finos). Qué y cuánto: presentacion/ruinas_completas_3d.gd. De serie encendida desde el 3/12."},
	{"k": "ruinas_interior", "r": "Ruinas de interior (mazmorra)", "t": "bool", "estilo": "ruinas", "a": "Solo con el estilo «ruinas» (de serie encendida): el nivel es un INTERIOR, no un prado. Todo el suelo es losa (sin hierba, flores ni setas),\nfuera de las salas no hay bosque sino oscuridad y la pared sur de cada sala va cortada para no tapar la fila de al lado. Usa la luz «mazmorra_techada».\nSin la casilla, las ruinas son al aire libre como antes. Qué y cuánto: `ruinas_interior` en presentacion/prueba_test2.gd e `interior` en presentacion/paredes_stylescape.gd."},
	{"k": "techo_ruinas", "r": "Techo con haces de luz", "t": "bool", "estilo": "ruinas", "a": "Solo con las ruinas de interior (de serie encendida, 3/12): un techo que NO se ve y solo da sombra, con boquetes repartidos por\nlas salas por donde entra el sol, y bruma por debajo (haces de luz). Es como la cárcel (CarcelSumicia). Los boquetes salen de la semilla del mapa.\nVa con la luz «mazmorra_techada»: con otra luz la sala queda muy oscura. Qué y cuánto: `boquetes_techo` en exportador_mapa.gd y `_techos_del_mapa` en prueba_test2.gd."},
	{"k": "camara_sala", "r": "Cámara por sala", "t": "bool", "a": "La cámara se frena en el borde de cada sala (no enseña lo que hay detrás de las paredes) y en las salas\npequeñas se acerca poco a poco; al salir a una sala grande vuelve al zoom de antes. En los pasillos solo la frena el borde del mapa.\nCon el algoritmo cueva no hay salas cerradas: se frena solo en el borde del mapa. Las salas que obligan a acercar mucho salen en los avisos."},
	{"k": "salida_a", "r": "Salidas (Nivel:entrada, …)", "t": "texto", "a": "Vacío = sin salida. Cada salida es Nivel:entrada, con el nombre del nivel tal como está en Niveles.ESCENAS (MonteSumicio, Bosque_02, Cueva…).\nVarias, separadas por comas: Bosque_02:boca_cueva, MonteSumicio:inicio\nLa primera va en la sala de inicio; cada una de las demás, en una sala lejana, con su propia llegada (entrada_2, entrada_3…).\nPara dar NOMBRE a la llegada (por donde se entra aquí viniendo de aquel nivel): Nivel:entrada=llegada.\nEjemplo para un Bosque 02 nuevo: MonteSumicio:desde_fraga=desde_sumicio, Cueva:desde_bosque=boca_cueva"},
]

## Parámetros OPCIONALES con valor de serie que NO viven en `parametros_defecto()` (así la línea `; generador {…}` de los mapas ya exportados no cambia): solo entran en `_par` (y por tanto en
## el .txt) cuando se ponen a un valor distinto del de serie ("serie"); al devolverlos a él se quitan. Pestaña «Avanzado» (2/12). Mismos campos que CAMPOS, más "serie".
const CAMPOS_AVANZADOS: Array = [
	{"t": "titulo", "r": "SALAS Y MUROS (salas, página)"},
	{"k": "salas_grandes", "r": "Salas grandes (ancho x alto;…)", "t": "texto", "serie": "", "a": "Salas vacías extra de tamaño fijo (los muestrarios de piezas). Texto: <ancho>x<alto> en casillas, varias separadas por «;». Ejemplo: 32x22;32x23.\nSe tallan donde no pisen otra sala (los pasillos sí se pisan) y salen con papel «grande»: sin enemigos ni tesoro; solo se llenan si les pones un puzle a mano. Si no caben, avisa.\nVacío = ninguna."},
	{"k": "muros_interiores", "r": "Muros interiores", "t": "opcion", "serie": "", "op": [["", "Gruesos (de siempre)"], ["finos", "Finos (tabiques de 1 casilla)"]], "alg": "pagina",
		"a": "Solo con «Una página». Finos: las salas se reparten partiendo el mapa con muros de UNA casilla, sin roca maciza entre ellas, y las puertas son huecos del tabique.\nEl mapa tiene que tener el tamaño justo (mira «Tamaño del mapa»): el reparto llena siempre todo el rectángulo."},
	{"k": "muros_irregulares", "r": "Muros irregulares (%)", "t": "int", "serie": 100, "min": 0, "max": 100, "paso": 5, "alg": "pagina",
		"a": "Solo con muros finos y 5 salas o más: probabilidad de que un corte salga en «molinete» (cuatro salas girando) en vez de en línea recta. 100 = de serie; 0 = solo cortes rectos."},
	{"k": "puertas_sin_tiro", "r": "Puertas sin línea de tiro", "t": "bool", "serie": true, "alg": "pagina",
		"a": "Solo con muros finos. Encendido (de serie): una pasada mueve las puertas que dan a un tiro directo de arqueros o torres, para que no se te echen encima al abrirlas.\nApagado: las puertas quedan donde las puso el reparto."},
	{"k": "tamano", "r": "Tamaño del mapa", "t": "opcion", "serie": "", "op": [["", "A mano (ancho y alto de arriba)"], ["auto", "Automático según las salas y los puzles"]], "alg": "pagina",
		"a": "Solo con «Una página» y muros finos. Automático: el ancho y el alto salen del número de salas, el «Lado mínimo» y los planos de los puzles puestos a mano (pestaña «Puzles»), con la misma cuenta\nque los niveles de playtest. Al cambiar de puzle, el mapa se reajusta; «Ancho» y «Alto» se rellenan solos."},
	{"t": "titulo", "r": "AGUA Y CONTENIDO"},
	{"k": "rio_sinuoso", "r": "Río sinuoso (%)", "t": "int", "serie": 0, "min": 0, "max": 100, "paso": 5, "alg": "bosque",
		"a": "Solo con el bosque abierto: meandros cortos en las orillas del río y un ancho que respira entre «ancho − 1» y «ancho + 1». 0 = el río recto de siempre, idéntico casilla a casilla."},
	{"k": "puzles_combate", "r": "Salas de combate del catálogo", "t": "int", "serie": 0, "min": 0, "max": 12,
		"a": "Cuántas plantillas de combate del catálogo (`; tipo combate`) se reparten solas en salas corrientes. «Puzles repartidos solos» (pestaña Mapa) NUNCA las reparte. 0 = ninguna."},
	{"k": "ancho_puzle", "r": "Ancho forzado de la franja (casillas)", "t": "int", "serie": 0, "min": 0, "max": 80,
		"a": "Solo para plantillas «franja» (`; estira x`): fuerza el ancho al que se estiran, en vez del de la sala. Lo usa el comprobador de puzles de agua. 0 = el ancho de la sala."},
	# 3/12: los cinco de abajo vienen ENCENDIDOS en un mapa nuevo (`Generador.extras_mapa_nuevo()`: los valores de los bosques del 30/11); «serie» es el valor de un mapa
	# antiguo, el que no se guarda en el .txt. Apagados aquí, el mapa nuevo queda como uno antiguo en eso.
	{"k": "recolectables", "r": "Recolectables (densidad)", "t": "float", "serie": 0.0, "min": 0.0, "max": 6.0, "paso": 0.5,
		"a": "Plantas e ingredientes del bioma. 1,0 ≈ 2 sitios por sala. El mapa lleva solo los SITIOS posibles (se ven tenues en la vista); el juego sortea al cargar cuáles se ocupan. 0 = ninguno.\nUn mapa nuevo empieza con 3,0 (como los bosques del 30/11): unas 6 plantas por sala, de 4 a 8 cada vez que se carga."},
	{"k": "fuentes_reactivas", "r": "Fuentes de ingredientes (densidad)", "t": "float", "serie": 0.0, "min": 0.0, "max": 6.0, "paso": 0.5,
		"a": "Grupos de fuentes por sala: árbol, colmena y nido en el bosque (y el pantano); veta y cristal en la cueva; las ruinas no tienen. 1,0 = una por sala.\nCon un kit de demo no sale ninguna que pida hielo, rayo, viento o pulso. 0 = ninguna. Un mapa nuevo empieza con 1,0."},
	{"k": "jarrones_zona", "r": "Jarrones según el bioma", "t": "bool", "serie": false,
		"a": "Los jarrones sueltan lo que dice la tabla del bioma del nivel (botin_tablas.tsv) en vez de oro y alguna poción. Un mapa nuevo empieza marcado."},
	{"k": "cofres_variados", "r": "Cofres con premios variados", "t": "bool", "serie": false,
		"a": "Los cofres comunes y el del tesoro eligen entre varios premios (siempre con oro, sin repetir dos veces seguidas). No toca los épicos ni los legendarios.\nCon un kit de demo, el cofre épico del campamento no da la capa de escarcha. Un mapa nuevo empieza marcado."},
	{"k": "enemigos_bioma", "r": "Enemigos según el bioma", "t": "bool", "serie": false,
		"a": "Solo con dados por etapa (mapas nuevos). Marcado (de serie en un mapa nuevo): cada sala recibe una mezcla del bioma del estilo en vez de solo goblins:\nbosque: goblins (y, más raros, con escudo y con coraza), limos, gólem, jabalí y Santa Compaña (raros, lejos y en salas grandes); cueva: goblins, limos de fuego, agua y tierra, gólem;\npantano: goblins, limos de agua, mouro con su mámoa; ruinas: goblins, asesino, chamán, gólem.\n«Enemigos (cantidad)» sigue diciendo cuántos: un gólem cuenta como tres goblins y un jabalí como cuatro. «· arqueros entre los goblins» vale dentro de los goblins.\nUna sala con jabalí o Compaña no se cierra (el vigía no ve al jabalí y la Compaña se repone). Tabla: ENEMIGOS_POR_BIOMA en generador_mazmorra.gd."},
	{"t": "titulo", "r": "NIVEL"},
	{"k": "titulo_nivel", "r": "Título del rótulo", "t": "texto", "serie": "", "a": "El texto del rótulo que sale la primera vez que se entra al mapa (con «Rótulo al entrar»), en vez del nombre del nivel. Vacío = el nombre del nivel."},
]
## Valores de serie de los dos parámetros de ruinas que tienen casilla en «Mapa» pero no están en `parametros_defecto()` (sin ellos, abrir un mapa que no los guarda fallaba).
## 3/12 (Pablo: «Sí, hazlo», que las ruinas generadas salgan como la cárcel): `ruinas_completas` pasa a encendida de serie (suelo de losas del pack)
## y se añade `techo_ruinas` (techo de sombra con boquetes y bruma). Los mapas viejos que no guardan la clave, al reexportarse, la toman así.
const SERIE_RUINAS: Dictionary = {"ruinas_completas": true, "ruinas_interior": true, "techo_ruinas": true}
## 3/12 (fase 2): `tamano_auto` tampoco está en `parametros_defecto()` (el generador lo lee con `get(…, false)`). Al elegir «Recorrido» se pone a true.
const SERIE_RECORRIDO: Dictionary = {"tamano_auto": false}
const MAX_PASOS_DESHACER: int = 100
## 3/12 (fase 1): los dados por etapa (`semillas` del generador, con `v: 2`). [grupo, rótulo del botón, ayuda: qué cambia y qué no]. Las dependencias se dicen tal cual.
const ETAPAS_DADO: Array = [
	["puzles", "Puzles", "Dado de los PUZLES del catálogo que se reparten solos (y de las salas de combate del catálogo).\nNo cambia la forma, ni los puestos a mano, ni las salas fijadas.\nOjo: las barreras eligen su activador entre los puzles, así que pueden cambiar con ellos."],
	["barreras", "Barreras", "Dado de las BARRERAS (puertas y puentes que abre un activador, y precipicios): dónde van y de qué tipo.\nNo cambia los puzles ni los enemigos.\nUna sala fijada o vacía nunca recibe el activador de una barrera."],
	["campamentos", "Campamentos y jefe", "Dado de qué salas son CAMPAMENTO goblin y cuál es la SALA DEL JEFE.\nNo cambia la forma ni los puzles. Una sala fijada o vacía nunca se vuelve campamento ni arena del jefe."],
	["cofres", "Cofres", "Dado de dónde pone el generador sus COFRES (el del tesoro y el de la llave).\nNo cambia los cofres añadidos a mano ni lo demás."],
	["enemigos", "Enemigos", "Dado de los ENEMIGOS que reparte el generador y de qué salas se cierran al entrar.\nNo cambia puzles, barreras, charcas ni decorado. Los enemigos añadidos a mano se quedan."],
	["charcas", "Charcas", "Dado de las CHARCAS (agua honda en medio de las salas grandes).\nNo cambia los enemigos ni lo demás."],
	["decorado", "Decorado", "Dado del DECORADO: braseros y jarrones.\nNo cambia enemigos, puzles ni cofres."],
]
## 3/12: los retoques que no han encontrado sitio en el plano nuevo se guardan DENTRO de los parámetros con esta clave (el generador no la lee): así viajan en la
## línea `; generador` del .txt al exportar y vuelven al abrirlo, sin tocar el exportador. Solo está en `_par` cuando hay alguno.
const CLAVE_SIN_SITIO: String = "retoques_sin_sitio"
## 3/12: «Jugar desde aquí» exporta una copia temporal con este prefijo (mapas/TmpJugar_<Nombre>.txt y escenas/PruebaTmpJugar_<Nombre>.tscn). «Abrir» no la enseña
## y se borra al volver a usar «Jugar desde aquí» o al cerrar la herramienta.
const PREFIJO_JUGAR: String = "TmpJugar"
const AYUDA_PLANO_FIJADO: String = "La forma está bloqueada: desbloquéala (botón «Forma bloqueada», abajo) para cambiarla.\n\n"


# =====================================================================================================================
#  La vista previa
# =====================================================================================================================

class Vista extends Control:
	signal pintada(c: Vector2i)
	signal sobre(c: Vector2i)
	## Pincel «mover»: se agarra un elemento, se arrastra y se suelta. Solo al soltar se regenera el mapa.
	signal agarrada(c: Vector2i)
	signal soltada(c: Vector2i)
	## Herramientas de las pestañas «Enemigos» y «Cofres» (pincel «poner:…» o «llevar»): un clic, sin arrastre.
	signal clicada(c: Vector2i)
	## 3/12 (fase 1): con el pincel «ninguno», un clic izquierdo elige la sala; un clic derecho SIN arrastrar abre su menú (arrastrando, sigue moviendo la vista).
	signal sala_clicada(c: Vector2i)
	signal menu_sala(c: Vector2i, pos: Vector2)
	const UMBRAL_CLIC: float = 5.0                    ## píxeles que puede moverse el ratón con el botón derecho pulsado y seguir siendo un clic
	var sala_sel: int = -1                            ## la sala elegida (borde azul)
	var estado_salas: Dictionary = {}                 ## id de sala → {fija: bool, vacia: bool, tirada: int}: el candado, el rayado y el punto de la vista
	var _derecho_de: Vector2 = Vector2.ZERO
	var _derecho_lejos: bool = false
	var resaltada: Vector2i = Vector2i(-1, -1)        ## el enemigo elegido para llevarlo a otro sitio
	var arrastre_de: Vector2i = Vector2i(-1, -1)      ## casilla del elemento agarrado ((-1, -1) = ninguno)
	var arrastre_a: Vector2i = Vector2i(-1, -1)       ## casilla bajo el cursor mientras se arrastra

	var mapa: Dictionary = {}
	var escala: float = 16.0
	var origen: Vector2 = Vector2.ZERO
	var pincel: String = ""
	var _moviendo: bool = false
	var _pintando: bool = false
	var _tam: Vector2i = Vector2i.ZERO

	var ver_contenido: bool = true
	## 3/12 (fase 2): «Ver recorrido»: {nodos: [{c: Vector2 (casillas), num, nombre, mal, nudo}], aristas: [{a, b, cierre, icono: Vector2, mal}],
	## abre: [{de, a, cierre}]} en casillas ({} = no se dibuja). Lo calcula la herramienta (`_datos_recorrido`).
	var recorrido: Dictionary = {}
	var seleccion: String = ""                     ## id del activador elegido con el pincel «enlazar»
	var _papel: ColorRect = ColorRect.new()          ## el plano lo pinta un shader (papel_mapa.gdshader) detrás de lo que dibuja `_draw`
	var _material: ShaderMaterial = ShaderMaterial.new()
	var _titulo: SystemFont = SystemFont.new()
	## 3/12 (paso 1b): la clave de icono de cada objeto de `mapa.objetos` (en su orden; la calcula la herramienta con `clave_icono`). Vacía = el tipo de cada uno.
	var iconos_obj: Array = []
	## 3/12 (paso 1b): casilla → texto de la ficha (lo pone la herramienta; sin él, como en la vista previa del editor de plantillas, no sale ficha).
	var describir: Callable = Callable()
	## 3/12 (paso 1b): casilla → lo que la ficha no debe tapar, en píxeles de la vista (la sala entera si lo señalado es una sala). Sin él, la casilla.
	var zona: Callable = Callable()
	var ficha: EditorRecorrido.FichaFlotante = null

	func _init() -> void:
		clip_contents = true
		mouse_filter = Control.MOUSE_FILTER_STOP
		focus_mode = Control.FOCUS_CLICK
		_titulo.font_names = PackedStringArray(["Palatino Linotype", "Book Antiqua", "Georgia", "serif"])
		_material.shader = load("res://herramientas/generador_mapas/papel_mapa.gdshader")
		_papel.material = _material
		_papel.show_behind_parent = true
		_papel.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_papel.set_anchors_preset(Control.PRESET_FULL_RECT)
		add_child(_papel)
		# 3/12 (paso 1b): la ficha junto al cursor. Se aparta de la CASILLA señalada (no solo del cursor), así nunca la tapa.
		ficha = EditorRecorrido.FichaFlotante.new()
		ficha.pedir = func(p: Vector2) -> String: return String(describir.call(celda_en(p))) if describir.is_valid() else ""
		ficha.evitar = func(p: Vector2) -> Rect2: return zona.call(celda_en(p)) if zona.is_valid() else rect_de_celda(celda_en(p))
		add_child(ficha)

	## El rectángulo de una casilla en píxeles de la vista.
	func rect_de_celda(c: Vector2i) -> Rect2:
		return Rect2(origen + Vector2(c) * escala, Vector2(escala, escala))

	## Enseña ya la ficha de una casilla, como si el ratón llevara un rato quieto en su centro (la captura y la prueba). false si no hay nada que contar.
	func mostrar_ficha_en(c: Vector2i) -> bool:
		var p: Vector2 = rect_de_celda(c).get_center()
		ficha.raton(p, c)
		return ficha.mostrar(p)

	## Dónde y cómo pinta el shader: lo que cambia al mover la vista o hacer zoom.
	func _colocar_papel() -> void:
		_material.set_shader_parameter("tam_vista", size)
		_material.set_shader_parameter("origen", origen)
		_material.set_shader_parameter("escala", escala)

	func poner(m: Dictionary) -> void:
		mapa = m
		# El plano, a una textura de un píxel por casilla: R = se pisa, G = agua.
		var filas: PackedStringArray = m["filas"]
		var img: Image = Image.create(int(m["ancho"]), int(m["alto"]), false, Image.FORMAT_RGB8)
		for y in range(int(m["alto"])):
			for x in range(int(m["ancho"])):
				var ch: String = filas[y][x]
				img.set_pixel(x, y, Color(0.0 if ch == "#" else 1.0, 1.0 if ch == "~" else 0.0, 0.0))
		var par: Dictionary = m["parametros"]
		_material.set_shader_parameter("mapa", ImageTexture.create_from_image(img))
		_material.set_shader_parameter("tam", Vector2(int(m["ancho"]), int(m["alto"])))
		_material.set_shader_parameter("modo", 0 if String(par["estilo"]) == "cueva" else 1)
		_material.set_shader_parameter("temblor", 0.22 if ["cueva", "bosque"].has(String(par["algoritmo"])) else 0.07)
		var t: Vector2i = Vector2i(int(m["ancho"]), int(m["alto"]))
		if t != _tam:
			_tam = t
			ajustar()
		ficha.refrescar()                    # 3/12 (paso 1b): el mapa ha cambiado: la ficha vuelve a salir (al rato) con lo de ahora
		queue_redraw()

	## Encaja el mapa entero en la vista.
	func ajustar() -> void:
		if _tam.x <= 0 or size.x < 20.0 or size.y < 20.0:
			return
		# 24/11: con salidas, sitio alrededor para sus flechas (unas 3 casillas) y sus nombres (fuera del mapa).
		var hay_salidas: bool = false
		for o in mapa.get("objetos", []):
			hay_salidas = hay_salidas or String(o["tipo"]) == "salida"
		var marco_cas: float = 6.0 if hay_salidas else 0.0
		var marco_px: Vector2 = Vector2(2.0 * 190.0, 2.0 * 46.0) if hay_salidas else Vector2.ZERO
		escala = clampf(floorf(minf((size.x - 24.0 - marco_px.x) / (_tam.x + marco_cas), (size.y - 96.0 - marco_px.y) / (_tam.y + marco_cas))), 3.0, 48.0)
		origen = ((size - Vector2(_tam) * escala) * 0.5).floor() + Vector2(0, 30)
		queue_redraw()

	func _notification(que: int) -> void:
		if que == NOTIFICATION_RESIZED:
			ajustar()
		elif que == NOTIFICATION_MOUSE_EXIT and ficha != null:
			ficha.fuera()

	func celda_en(pos: Vector2) -> Vector2i:
		return Vector2i(((pos - origen) / escala).floor())

	func _gui_input(ev: InputEvent) -> void:
		if ev is InputEventMouseButton:
			var b: InputEventMouseButton = ev
			ficha.fuera()                         # 3/12 (paso 1b): cualquier botón (o la rueda) quita la ficha
			if b.pressed and (b.button_index == MOUSE_BUTTON_WHEEL_UP or b.button_index == MOUSE_BUTTON_WHEEL_DOWN):
				var antes: Vector2 = (b.position - origen) / escala
				escala = clampf(escala * (1.15 if b.button_index == MOUSE_BUTTON_WHEEL_UP else 1.0 / 1.15), 3.0, 64.0)
				origen = b.position - antes * escala
				queue_redraw()
			elif b.button_index == MOUSE_BUTTON_RIGHT:
				# 3/12: el botón derecho sigue moviendo la vista; si se suelta casi donde se pulsó, es un clic: el menú de la sala.
				_moviendo = b.pressed
				if b.pressed:
					_derecho_de = b.position
					_derecho_lejos = false
				elif not _derecho_lejos:
					menu_sala.emit(celda_en(b.position), b.global_position)
			elif b.button_index == MOUSE_BUTTON_MIDDLE:
				_moviendo = b.pressed
			elif b.button_index == MOUSE_BUTTON_LEFT and pincel == "":
				if b.pressed:
					sala_clicada.emit(celda_en(b.position))
			elif b.button_index == MOUSE_BUTTON_LEFT and (pincel.begins_with("poner") or pincel == "llevar"):
				if b.pressed:
					clicada.emit(celda_en(b.position))
			elif b.button_index == MOUSE_BUTTON_LEFT and pincel == "mover":
				if b.pressed:
					arrastre_a = celda_en(b.position)
					agarrada.emit(arrastre_a)             # quien escucha pone `arrastre_de` si ahí hay algo que se pueda mover
				elif arrastre_de.x >= 0:
					soltada.emit(celda_en(b.position))
					arrastre_de = Vector2i(-1, -1)
				queue_redraw()
			elif b.button_index == MOUSE_BUTTON_LEFT:
				_pintando = b.pressed and pincel != ""
				if _pintando:
					pintada.emit(celda_en(b.position))
		elif ev is InputEventMouseMotion:
			var mm: InputEventMouseMotion = ev
			if _moviendo:
				origen += mm.relative
				_derecho_lejos = _derecho_lejos or mm.position.distance_to(_derecho_de) > UMBRAL_CLIC
				queue_redraw()
			elif arrastre_de.x >= 0:
				arrastre_a = celda_en(mm.position)
				queue_redraw()
			elif _pintando:
				pintada.emit(celda_en(mm.position))
			sobre.emit(celda_en(mm.position))
			# 3/12 (paso 1b): quieto ~250 ms sobre una casilla, su ficha; moviendo la vista, pintando o arrastrando, ninguna.
			if _moviendo or _pintando or arrastre_de.x >= 0:
				ficha.fuera()
			else:
				ficha.raton(mm.position, celda_en(mm.position))

	func _draw() -> void:
		_colocar_papel()
		if mapa.is_empty():
			return
		var filas: PackedStringArray = mapa["filas"]
		var e: float = escala
		var claro: bool = String((mapa["parametros"] as Dictionary)["estilo"]) != "cueva"
		# El nombre del nivel, como el título de un mapa.
		draw_string(_titulo, Vector2(28, 62), String((mapa["parametros"] as Dictionary)["nombre"]).replace("_", " "), HORIZONTAL_ALIGNMENT_LEFT, -1, 44,
			Color(0.8, 0.9, 0.75) if claro else C_TINTA)
		# El terreno pintado: tierra pisada (g) en ocre y losas (R) en gris azulado, por debajo de todo lo demás. En el bosque, además,
		# la hierba corta (,) en verde claro y la alta (v) en verde más fuerte.
		var tonos: Dictionary = {"g": Color(0.55, 0.38, 0.2, 0.22), "R": Color(0.42, 0.46, 0.6, 0.28), ",": Color(0.45, 0.65, 0.3, 0.16), "v": Color(0.3, 0.55, 0.2, 0.34), " ": Color(0.06, 0.05, 0.05, 0.9)}
		for y in range(filas.size()):
			for x in range(filas[y].length()):
				var ct: String = filas[y][x]
				if tonos.has(ct):
					draw_rect(Rect2(origen + Vector2(x, y) * e, Vector2(e, e)), tonos[ct])
				elif ct == "c":
					# 23/11: el cauce del juego (letra `c`, plantillas del catálogo): un azul agua más claro que el del `~`, que se lea como «aquí se llena o se vacía».
					draw_rect(Rect2(origen + Vector2(x, y) * e, Vector2(e, e)), Color(0.45, 0.78, 0.95, 0.75))
		if not ver_contenido:
			_dibujar_recorrido(e, get_theme_default_font())
			return
		# Salas: el papel que hacen (inicio, tesoro, llave, se cierra) y su número.
		var fuente: Font = get_theme_default_font()
		for s in mapa["salas"]:
			var r: Rect2i = s["rect"]
			var rol: String = String(s["rol"])
			if ROLES.has(rol):
				var col: Color = ROLES[rol][1]
				if not ["cueva", "bosque"].has(String((mapa["parametros"] as Dictionary)["algoritmo"])):
					draw_rect(Rect2(origen + Vector2(r.position) * e, Vector2(r.size) * e).grow(-e * 0.2), Color(col, 0.22))
					draw_rect(Rect2(origen + Vector2(r.position) * e, Vector2(r.size) * e).grow(-e * 0.2), Color(col, 0.9), false, 2.0)
				else:
					draw_arc(origen + (Vector2(r.position) + Vector2(r.size) * 0.5) * e, r.size.x * 0.5 * e, 0.0, TAU, 48, Color(col, 0.9), 2.0)
		# Puertas sin pieza: una traviesa marrón.
		for pu in mapa["puertas"]:
			if String(pu["tipo"]) != "paso":
				continue
			var c: Vector2i = pu["c"]
			var horizontal: bool = filas[c.y][c.x - 1] == "#" and filas[c.y][c.x + 1] == "#"
			var centro: Vector2 = origen + (Vector2(c) + Vector2(0.5, 0.5)) * e
			var medio: Vector2 = Vector2(e * 0.5, e * 0.14) if horizontal else Vector2(e * 0.14, e * 0.5)
			draw_rect(Rect2(centro - medio, medio * 2.0), Color(0.5, 0.33, 0.18))
		# Objetos. 3/12 (paso 1b): cada uno con el icono de su familia (forma) y su elemento (color): la variante, si la herramienta la sabe (`iconos_obj`).
		var tam_letra: int = int(clampf(e * 0.62, 7.0, 26.0))
		var objs: Array = mapa["objetos"]
		for i in range(objs.size()):
			var o: Dictionary = objs[i]
			var clave: String = String(iconos_obj[i]) if i < iconos_obj.size() else String(o["tipo"])
			var ic: Array = icono_de(clave)
			# La letra propia (`txt`) solo en las piezas genéricas de un puzle (la letra de su plano); lo que tiene icono propio lleva el suyo.
			var letra: String = String(o.get("txt", ic[0])) if clave == "catalogo" else String(ic[0])
			if String(o.get("txt", "")) == "R":
				ic = ["R", Color(0.85, 0.36, 0.1), 1, "lava"]          # el basalto bajo la lava de un puzle: en naranja, que se lea como río
				letra = "R"
			var oc: Vector2i = o["c"]
			var cen: Vector2 = origen + (Vector2(oc) + Vector2(0.5, 0.5)) * e
			# 1/12: un SITIO candidato de recolectable (el juego sortea cuáles se ocupan al cargar) se dibuja más tenue que una planta fija.
			var tenue: float = 0.4 if bool(o.get("sitio", false)) else 1.0
			dibujar_icono(self, cen, e, ic, letra if e >= 9.0 else "", fuente, tam_letra, tenue)
		_dibujar_salidas(filas, e, fuente)
		if e >= 12.0:
			for s in mapa["salas"]:
				var r2: Rect2i = s["rect"]
				# El número de la sala, en una chapa oscura que se lea sobre cualquier fondo: es el que piden los desplegables de la pestaña «Puzles».
				var num: String = str(int(s["id"]))
				var tam_num: int = maxi(11, int(tam_letra * 0.85))
				var esquina: Vector2 = origen + Vector2(r2.position) * e + Vector2(2, 2)
				var ancho_num: float = fuente.get_string_size(num, HORIZONTAL_ALIGNMENT_LEFT, -1, tam_num).x + 8.0
				draw_rect(Rect2(esquina, Vector2(ancho_num, tam_num + 5.0)), Color(0.08, 0.08, 0.1, 0.78))
				draw_string(fuente, esquina + Vector2(4, tam_num), num, HORIZONTAL_ALIGNMENT_LEFT, -1, tam_num, Color.WHITE)
				if s.has("titulo"):
					draw_string(fuente, esquina + Vector2(ancho_num + 5.0, tam_num), String(s["titulo"]), HORIZONTAL_ALIGNMENT_LEFT, -1, int(tam_letra * 0.75), Color(0, 0, 0, 0.7))
		_dibujar_estado_salas(e, fuente)
		# Elementos movidos a mano: una raya fina desde donde los puso el generador hasta donde están.
		for de_m in (mapa.get("movidos", {}) as Dictionary):
			var a_m: Vector2i = mapa["movidos"][de_m]
			var p0: Vector2 = origen + (Vector2(de_m) + Vector2(0.5, 0.5)) * e
			var p1: Vector2 = origen + (Vector2(a_m) + Vector2(0.5, 0.5)) * e
			draw_dashed_line(p0, p1, Color(0.1, 0.75, 0.85, 0.8), 1.5, 4.0)
			draw_arc(p0, e * 0.22, 0.0, TAU, 16, Color(0.1, 0.75, 0.85, 0.8), 1.5)
		if resaltada.x >= 0:
			draw_arc(origen + (Vector2(resaltada) + Vector2(0.5, 0.5)) * e, e * 0.66, 0.0, TAU, 24, Color(0.1, 0.85, 0.95), 3.0)
		# El elemento agarrado con el pincel «mover» y la casilla donde se soltaría.
		if arrastre_de.x >= 0:
			var q0: Vector2 = origen + (Vector2(arrastre_de) + Vector2(0.5, 0.5)) * e
			var q1: Vector2 = origen + (Vector2(arrastre_a) + Vector2(0.5, 0.5)) * e
			draw_arc(q0, e * 0.62, 0.0, TAU, 24, Color(0.1, 0.85, 0.95), 2.5)
			draw_line(q0, q1, Color(0.1, 0.85, 0.95), 2.0)
			draw_rect(Rect2(origen + Vector2(arrastre_a) * e, Vector2(e, e)), Color(0.1, 0.85, 0.95, 0.35))
			draw_rect(Rect2(origen + Vector2(arrastre_a) * e, Vector2(e, e)), Color(0.1, 0.85, 0.95), false, 2.0)
		# Vínculos: una flecha del activador a lo que abre (amarilla; morada la de la llave, que es fija). Lo que no tiene, en rojo.
		for en in mapa.get("enlaces", []):
			var pa: Vector2 = origen + (Vector2(en["a"]) + Vector2(0.5, 0.5)) * e
			if (en["de"] as Vector2i).x < 0:
				draw_arc(pa, e * 0.8, 0.0, TAU, 32, Color(1.0, 0.2, 0.15), 3.0)
				draw_string(fuente, pa + Vector2(e * 0.7, -e * 0.6), "sin enlazar", HORIZONTAL_ALIGNMENT_LEFT, -1, maxi(tam_letra, 13), Color(1.0, 0.25, 0.2))
				continue
			var pd: Vector2 = origen + (Vector2(en["de"]) + Vector2(0.5, 0.5)) * e
			var cv: Color = Color(0.75, 0.55, 0.95) if bool(en["fijo"]) else Color(1.0, 0.82, 0.2)
			if bool(en.get("aparece", false)):
				cv = Color(0.35, 0.9, 0.45)                # enemigo → cofre que aparece al caer
			var comba: Vector2 = (pd + pa) * 0.5 + (pa - pd).orthogonal() * 0.14
			var pts: PackedVector2Array = PackedVector2Array()
			for i in range(17):
				var t: float = i / 16.0
				pts.append(pd.lerp(comba, t).lerp(comba.lerp(pa, t), t))
			var hacia: Vector2 = (pa - pts[14]).normalized()
			var punta: Vector2 = pa - hacia * e * 0.45
			pts[16] = punta - hacia * e * 0.4
			draw_polyline(pts, C_TINTA, 5.5, true)
			draw_polyline(pts, cv, 2.5, true)
			draw_colored_polygon(PackedVector2Array([punta, punta - hacia * e * 0.55 + hacia.orthogonal() * e * 0.3, punta - hacia * e * 0.55 - hacia.orthogonal() * e * 0.3]), cv)
			draw_circle(pd, e * 0.17, cv)
		if seleccion != "":
			for o in mapa["objetos"]:
				if String(o["id"]) == seleccion:
					draw_arc(origen + (Vector2(o["c"]) + Vector2(0.5, 0.5)) * e, e * 0.62, 0.0, TAU, 32, Color(0.2, 0.9, 1.0), 3.0)
		_dibujar_recorrido(e, fuente)

	## 3/12 (fase 2): «Ver recorrido», encima de todo: una línea entre los centros de las salas unidas (roja si la unión está mal), el icono de su cierre
	## en la puerta, una flecha punteada de lo que abre cada cierre y una chapa con el orden en que se llega a cada sala.
	func _dibujar_recorrido(e: float, fuente: Font) -> void:
		if recorrido.is_empty():
			return
		var k: float = clampf(e * 1.3, 18.0, 34.0)
		for ar in recorrido.get("aristas", []):
			var a: Vector2 = origen + (ar["a"] as Vector2) * e
			var b: Vector2 = origen + (ar["b"] as Vector2) * e
			var col: Color = Color(1.0, 0.3, 0.25) if bool(ar.get("mal", false)) else Color(1.0, 1.0, 1.0, 0.9)
			draw_line(a, b, C_TINTA, 7.0)
			draw_line(a, b, col, 3.5)
		for ab in recorrido.get("abre", []):
			EditorRecorrido._flecha_punteada(self, origen + (ab["de"] as Vector2) * e, origen + (ab["a"] as Vector2) * e,
				EditorRecorrido.COLOR_CIERRE.get(String(ab["cierre"]), Color.WHITE), 1.0)
		for ar in recorrido.get("aristas", []):
			if String(ar.get("cierre", "")) != "":
				EditorRecorrido.dibujar_cierre(self, String(ar["cierre"]), origen + (ar["icono"] as Vector2) * e, k, bool(ar.get("mal", false)))
		for nd in recorrido.get("nodos", []):
			var c: Vector2 = origen + (nd["c"] as Vector2) * e
			if bool(nd.get("nudo", false)):
				draw_circle(c, 5.0, C_TINTA)                  # un cruce de pasillos que une varias salas (mapas sin receta)
				draw_circle(c, 3.5, Color.WHITE)
				continue
			var mal: bool = bool(nd.get("mal", false))
			draw_circle(c, k * 0.62, C_TINTA)
			draw_circle(c, k * 0.54, Color(1.0, 0.45, 0.4) if mal else Color(0.95, 0.85, 0.55))
			var num: int = int(nd.get("num", 0))
			var txt: String = ("%dº" % num) if num > 0 else "·"
			draw_string(fuente, c + Vector2(-k, k * 0.2), txt, HORIZONTAL_ALIGNMENT_CENTER, k * 2.0, int(k * 0.5), C_TINTA)
			var nombre: String = String(nd.get("nombre", ""))
			if nombre != "":
				var tam_n: int = int(clampf(k * 0.45, 10.0, 15.0))
				var w_n: float = fuente.get_string_size(nombre, HORIZONTAL_ALIGNMENT_LEFT, -1, tam_n).x
				var p_n: Vector2 = c + Vector2(-w_n * 0.5, k * 0.62 + tam_n + 2.0)
				draw_rect(Rect2(p_n - Vector2(3, tam_n), Vector2(w_n + 6, tam_n + 5)), Color(0.07, 0.08, 0.09, 0.8))
				draw_string(fuente, p_n, nombre, HORIZONTAL_ALIGNMENT_LEFT, -1, tam_n, Color.WHITE)

	## 3/12 (fase 1): el estado de cada sala a la vista, sin abrir nada. Sala VACÍA: rayado suave en diagonal. FIJADA: un candado dorado en la esquina de
	## arriba a la derecha. Con TIRADA PROPIA (distinta de 0): un punto rosa abajo a la izquierda, con su número si cabe. La sala ELEGIDA: borde azul grueso.
	func _dibujar_estado_salas(e: float, fuente: Font) -> void:
		var redondas: bool = ["cueva", "bosque"].has(String((mapa["parametros"] as Dictionary)["algoritmo"]))
		var k: float = maxf(e, 14.0)                   # tamaño de las marcas: que se vean aunque el mapa esté lejos
		for s in mapa["salas"]:
			var id: int = int(s["id"])
			var r: Rect2i = s["rect"]
			var caja: Rect2 = Rect2(origen + Vector2(r.position) * e, Vector2(r.size) * e)
			var est: Dictionary = estado_salas.get(id, {})
			if bool(est.get("vacia", false)):
				var paso: float = maxf(7.0, e * 0.9)
				var t: float = -caja.size.y
				while t < caja.size.x:
					# El segmento (t, 0) → (t + alto, alto), recortado a la caja.
					var s0: float = maxf(0.0, -t)
					var s1: float = minf(caja.size.y, caja.size.x - t)
					if s1 > s0:
						draw_line(caja.position + Vector2(t + s0, s0), caja.position + Vector2(t + s1, s1), Color(0.12, 0.1, 0.09, 0.32), 1.5)
					t += paso
			if bool(est.get("fija", false)):
				var cuerpo: Rect2 = Rect2(Vector2(caja.end.x - k * 0.95, caja.position.y + k * 0.5), Vector2(k * 0.7, k * 0.5))
				var centro_arco: Vector2 = Vector2(cuerpo.get_center().x, cuerpo.position.y)
				draw_arc(centro_arco, k * 0.22, PI, TAU, 12, C_TINTA, 4.0)
				draw_arc(centro_arco, k * 0.22, PI, TAU, 12, Color(0.95, 0.78, 0.3), 2.0)
				draw_rect(cuerpo.grow(1.5), C_TINTA)
				draw_rect(cuerpo, Color(0.95, 0.78, 0.3))
			var n: int = int(est.get("tirada", 0))
			if n != 0:
				var p: Vector2 = Vector2(caja.position.x + k * 0.5, caja.end.y - k * 0.5)
				draw_circle(p, k * 0.24, C_TINTA)
				draw_circle(p, k * 0.18, Color(0.95, 0.35, 0.75))
				if e >= 12.0:
					draw_string(fuente, p + Vector2(k * 0.3, k * 0.2), str(n), HORIZONTAL_ALIGNMENT_LEFT, -1, maxi(10, int(k * 0.5)), Color(0.95, 0.35, 0.75))
			# 3/12 (fase 3): su plantilla va REFLEJADA (este ↔ oeste): una flecha doble discreta abajo a la derecha.
			var esp: Dictionary = mapa.get("espejos", {}) if mapa.get("espejos", {}) is Dictionary else {}
			if bool(esp.get(id, esp.get(str(id), false))):
				var pe: Vector2 = Vector2(caja.end.x - k * 1.3, caja.end.y - k * 0.25)
				var tam_e: int = maxi(12, int(k * 0.75))
				draw_string(fuente, pe + Vector2(1, 1), "↔", HORIZONTAL_ALIGNMENT_LEFT, -1, tam_e, C_TINTA)
				draw_string(fuente, pe, "↔", HORIZONTAL_ALIGNMENT_LEFT, -1, tam_e, Color(0.35, 0.85, 0.65))
			if id == sala_sel:
				if redondas:
					draw_arc(caja.get_center(), r.size.x * 0.5 * e + 3.0, 0.0, TAU, 48, Color(0.1, 0.9, 1.0), 4.0)
				else:
					draw_rect(caja.grow(2.0), Color(0.1, 0.9, 1.0), false, 4.0)

	## 24/11 (Pablo: «que el mapa refleje las salidas: una flecha, una entrada y salida claras, y su nombre»). Cada salida, en el borde del
	## mapa más cercano: dos flechas juntas, la que SALE (color de salida) y la que ENTRA (color de llegada), y fuera del mapa el nombre del
	## nivel al que lleva; debajo, en pequeño, a qué punto de allí lleva y por qué llegada se entra aquí. Si la salida está dentro del mapa
	## (salas, página), una raya discontinua la une con su flecha.
	func _dibujar_salidas(filas: PackedStringArray, e: float, fuente: Font) -> void:
		var h_m: int = filas.size()
		var w_m: int = filas[0].length() if h_m > 0 else 0
		if w_m == 0:
			return
		# El destino de cada salida (`; pieza <id> salida x y a=Nivel:entrada`).
		var destino: Dictionary = {}
		for l in mapa["lineas"]:
			var t: PackedStringArray = String(l).substr(1).strip_edges().split(" ", false)
			if t.size() >= 5 and t[0] == "pieza" and t[2] == "salida":
				for tok in t:
					if tok.begins_with("a="):
						destino[t[1]] = tok.substr(2)
		# La llegada de la primera salida es el inicio: se llama como pida «Salidas» (`=nombre`) o `inicio`.
		var primera: PackedStringArray = String((mapa["parametros"] as Dictionary).get("salida_a", "")).replace(";", ",").split(",", false)
		var llegada_inicio: String = "inicio"
		if primera.size() > 0 and primera[0].contains("="):
			llegada_inicio = primera[0].split("=", true, 1)[1].strip_edges()
		# Las casillas de cada salida (una salida ancha ocupa varias) y las llegadas.
		var celdas: Dictionary = {}
		var llegadas: Array = []
		for o in mapa["objetos"]:
			match String(o["tipo"]):
				"salida":
					if not celdas.has(String(o["id"])):
						celdas[String(o["id"])] = []
					(celdas[String(o["id"])] as Array).append(o["c"])
				"entrada", "inicio":
					llegadas.append(o)
		var c_sale: Color = ICONOS["salida"][1]
		var c_entra: Color = ICONOS["entrada"][1]
		var tam: int = int(clampf(e * 0.75, 11.0, 24.0))
		var tam_peq: int = maxi(9, int(tam * 0.62))
		for sid in celdas:
			var cs: Array = celdas[sid]
			var c: Vector2 = Vector2.ZERO
			for q in cs:
				c += Vector2(q) + Vector2(0.5, 0.5)
			c /= float(cs.size())
			# El borde más cercano y el punto del borde a la altura de la salida.
			var dist: Array = [c.x, w_m - c.x, c.y, h_m - c.y]
			var lado: int = dist.find(dist.min())
			var fuera: Vector2 = [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN][lado]
			var en_borde: Vector2 = [Vector2(0.0, c.y), Vector2(w_m, c.y), Vector2(c.x, 0.0), Vector2(c.x, h_m)][lado]
			var p_sal: Vector2 = origen + c * e
			var p_borde: Vector2 = origen + en_borde * e
			if p_sal.distance_to(p_borde) > e * 1.6:
				draw_dashed_line(p_sal, p_borde, Color(c_sale, 0.85), 2.0, e * 0.35)
			# Las dos flechas, una junto a otra: sale (hacia fuera) y entra (hacia dentro).
			var lado_f: Vector2 = fuera.orthogonal() * e * 0.36
			var largo: float = e * 2.4
			var a0: Vector2 = p_borde + fuera * e * 0.2
			var a1: Vector2 = p_borde + fuera * largo
			_flecha(a0 + lado_f, a1 + lado_f, c_sale, e)
			_flecha(a1 - lado_f, a0 - lado_f, c_entra, e)
			# El nombre del nivel y, debajo, los dos puntos.
			var dest: String = String(destino.get(sid, "?"))
			var nivel: String = dest.split(":")[0].replace("_", " ")
			var punto_alli: String = dest.split(":")[1] if dest.contains(":") else "inicio"
			var llegada: String = ""
			var mejor: float = INF
			for o in llegadas:
				var dd: float = (Vector2(o["c"]) + Vector2(0.5, 0.5)).distance_to(c)
				if dd < mejor:
					mejor = dd
					llegada = llegada_inicio if String(o["tipo"]) == "inicio" else String(o["id"])
			var sub: String = "sale a «%s» · entra por «%s»" % [punto_alli, llegada]
			var w_nom: float = fuente.get_string_size(nivel, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x
			var w_sub: float = fuente.get_string_size(sub, HORIZONTAL_ALIGNMENT_LEFT, -1, tam_peq).x
			var caja: Vector2 = Vector2(maxf(w_nom, w_sub) + 14.0, tam + tam_peq + 14.0)
			var punta: Vector2 = a1 + fuera * e * 0.35
			var esq: Vector2
			match lado:
				0:
					esq = punta + Vector2(-caja.x, -caja.y * 0.5)
				1:
					esq = punta + Vector2(0.0, -caja.y * 0.5)
				2:
					esq = punta + Vector2(-caja.x * 0.5, -caja.y)
				_:
					esq = punta + Vector2(-caja.x * 0.5, 0.0)
			draw_rect(Rect2(esq, caja), Color(0.07, 0.08, 0.09, 0.88))
			draw_rect(Rect2(esq, caja), Color(c_sale, 0.9), false, 1.5)
			draw_string(fuente, esq + Vector2(7.0, 4.0 + tam), nivel, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, Color.WHITE)
			draw_string(fuente, esq + Vector2(7.0, 8.0 + tam + tam_peq), sub, HORIZONTAL_ALIGNMENT_LEFT, -1, tam_peq, Color(0.8, 0.85, 0.85))


	## Una flecha gruesa de `a` a `b` con borde oscuro (que se lea sobre el bosque y sobre el fondo).
	func _flecha(a: Vector2, b: Vector2, col: Color, e: float) -> void:
		var d: Vector2 = (b - a).normalized()
		var n: Vector2 = d.orthogonal()
		var cuerpo_fin: Vector2 = b - d * e * 0.55
		var grosor: float = maxf(2.5, e * 0.18)
		draw_line(a, cuerpo_fin, C_TINTA, grosor + 3.0)
		draw_line(a, cuerpo_fin, col, grosor)
		var cabeza: PackedVector2Array = PackedVector2Array([b, cuerpo_fin + n * e * 0.32, cuerpo_fin - n * e * 0.32])
		var borde: PackedVector2Array = PackedVector2Array([b + d * 2.0, cuerpo_fin + n * (e * 0.32 + 2.0) - d * 1.5, cuerpo_fin - n * (e * 0.32 + 2.0) - d * 1.5])
		draw_colored_polygon(borde, C_TINTA)
		draw_colored_polygon(cabeza, col)

	## 3/12 (paso 1b): el icono de una clave (tipo o variante): [letra, color, forma, nombre(, costra)].
	static func icono_de(clave: String) -> Array:
		return ICONOS_VARIANTES.get(clave, ICONOS.get(clave, ["?", Color.MAGENTA, 1, clave]))

	## 3/12 (paso 1b): un icono con su FORMA de familia (ver ICONOS), su color, el borde doble si lleva costra y su letra. Lo usan la vista y las muestras
	## de la leyenda. `e` = el lado de la casilla en píxeles; `letra` "" = sin letra.
	static func dibujar_icono(ci: CanvasItem, cen: Vector2, e: float, ic: Array, letra: String, fuente: Font, tam: int, tenue: float = 1.0) -> void:
		var tinta: Color = Color(C_TINTA, tenue)
		var col: Color = Color(ic[1] as Color, tenue)
		var r: float = e * 0.4
		var forma: int = int(ic[2])
		match forma:
			0:
				ci.draw_circle(cen, r, tinta)
				ci.draw_circle(cen, r * 0.85, col)
			6:
				# Espíritu: un anillo (el centro, más claro) para que se lea «hueco».
				ci.draw_circle(cen, r, tinta)
				ci.draw_circle(cen, r * 0.85, col)
				ci.draw_circle(cen, r * 0.45, Color(col.lightened(0.45), tenue))
			_:
				ci.draw_colored_polygon(_puntos_forma(forma, cen, r * (1.12 if forma >= 2 else 1.0)), tinta)
				ci.draw_colored_polygon(_puntos_forma(forma, cen, r * (0.95 if forma >= 2 else 0.85)), col)
		if ic.size() > 4 and bool(ic[4]):
			# Costra o coraza: borde doble.
			ci.draw_arc(cen, r * 1.25, 0.0, TAU, 28, tinta, maxf(2.0, e * 0.1))
			ci.draw_arc(cen, r * 1.25, 0.0, TAU, 28, Color(col.lightened(0.35), tenue), maxf(1.0, e * 0.05))
		if letra != "":
			var t: int = tam if letra.length() == 1 else maxi(6, int(tam * 0.72))
			ci.draw_string(fuente, cen + Vector2(-e * 0.6, t * 0.36), letra, HORIZONTAL_ALIGNMENT_CENTER, e * 1.2, t, Color(Color.WHITE, tenue))

	## Los puntos de una forma de icono (1 cuadrado · 2 gota · 3 rombo · 4 hexágono · 5 triángulo) de «radio» `r`.
	static func _puntos_forma(forma: int, cen: Vector2, r: float) -> PackedVector2Array:
		var p: PackedVector2Array = PackedVector2Array()
		match forma:
			1:
				p = PackedVector2Array([cen + Vector2(-r, -r), cen + Vector2(r, -r), cen + Vector2(r, r), cen + Vector2(-r, r)])
			2:
				# Una gota con la punta arriba: x = sen(t)·sen(t/2), y = −cos(t).
				for k in range(24):
					var t: float = TAU * k / 24.0
					p.append(cen + Vector2(sin(t) * sin(t * 0.5) * r * 1.05, -cos(t) * r + r * 0.08))
			3:
				p = PackedVector2Array([cen + Vector2(0, -r), cen + Vector2(r, 0), cen + Vector2(0, r), cen + Vector2(-r, 0)])
			4:
				for k in range(6):
					p.append(cen + Vector2.from_angle(TAU * k / 6.0) * r)
			_:
				p = PackedVector2Array([cen + Vector2(0, -r), cen + Vector2(r * 0.95, r * 0.75), cen + Vector2(-r * 0.95, r * 0.75)])
		return p


## 3/12 (paso 1b): una muestra de la leyenda: el icono tal como se dibuja en la vista, el color de un papel de sala, el de un terreno o una marca de estado.
class Muestra extends Control:
	var modo: String = "icono"          ## icono | sala | terreno | marca
	var ic: Array = []
	var letra: String = ""
	var color: Color = Color.WHITE

	func _init(m: String, datos: Variant, c: Color = Color.WHITE, l: String = "") -> void:
		modo = m
		ic = datos if datos is Array else []
		color = c
		letra = l
		custom_minimum_size = Vector2(26, 24)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var caja: Rect2 = Rect2(Vector2(3, 2), size - Vector2(6, 4))
		match modo:
			"icono":
				Vista.dibujar_icono(self, size * 0.5, minf(size.x, size.y) * 0.95, ic, String(ic[0]) if letra == "" else letra, get_theme_default_font(), 12)
			"sala":
				draw_rect(caja, Color(color, 0.25))
				draw_rect(caja, color, false, 2.0)
			"terreno":
				draw_rect(caja, C_TINTA)
				draw_rect(caja.grow(-1.5), color)
			_:
				draw_string(get_theme_default_font(), Vector2(0, size.y * 0.75), letra, HORIZONTAL_ALIGNMENT_CENTER, size.x, 16, color)


# =====================================================================================================================
#  La herramienta
# =====================================================================================================================

var _par: Dictionary = Generador.parametros_defecto()
var _retoques: Dictionary = {}
var _puzles: Dictionary = {}              ## puzles del catalogo puestos a mano: sala -> id del puzle
var _apariciones: Array = []              ## cofres que aparecen al caer enemigos: [{cofre, enemigos: []}] (extremos `a<n>` o `x,y`)
var _enl_enemigo: String = ""             ## pincel «enlazar»: el enemigo elegido, a la espera del clic en un cofre
var _anadidos: Array = []                 ## enemigos y cofres añadidos a mano: [{que, tipo, premio, c}]
var _lista_enemigos: VBoxContainer = null
var _lista_cofres: VBoxContainer = null
var _lista_salidas: VBoxContainer = null
var _sa_nivel: String = ""                ## pestaña «Salidas»: a qué nivel lleva ("" = ninguna herramienta puesta)…
var _sa_entrada: String = ""              ## …por cuál de sus llegadas se entra allí…
var _sa_modo: String = "pisar"            ## …cómo se activa (pisar | usar)…
var _sa_ancho: int = 1                    ## …cuántas casillas ocupa…
var _sa_acceso: String = ""               ## …cómo se llega a ella ("" tal cual | sendero | boca)…
var _sa_marca: bool = true               ## …si lleva marca en el suelo…
var _sa_llegada: String = ""              ## …y cómo se llama la llegada de este lado ("" = automático)
## Llegadas que un nivel crea por código y no están en su .txt (para que salgan en el desplegable).
const LLEGADAS_POR_CODIGO: Dictionary = {"MonteSumicio": ["desde_fraga"]}
var _en_tipo: String = ""                 ## pestaña «Enemigos»: el tipo elegido para añadir ("" = ninguno)
var _llevar_c: Vector2i = Vector2i(-1, -1)   ## …y el enemigo del mapa elegido para llevarlo a otro sitio
var _co_calidad: String = ""              ## pestaña «Cofres»: la calidad elegida ("" = ninguna)
var _co_premio: String = ""               ## …y la recompensa (épico y legendario)
var _ba_activo: bool = false              ## pestaña «Cofres» (24/11): poniendo barriles de pólvora
var _movidos: Dictionary = {}             ## elementos movidos a mano: casilla donde lo puso el generador -> casilla donde está
var _enlaces: Dictionary = {}             ## enlaces cambiados a mano: id de barrera -> id de activador ("" = suelta)
var _mapa: Dictionary = {}
var _sucio: bool = true
var _controles: Dictionary = {}          ## clave → control
var _filas: Array = []                   ## [nodo de la fila, algoritmo o ""]
var _vista: Vista = null
var _resumen: RichTextLabel = null
var _texto: TextEdit = null
var _estado: Label = null
var _bajo_cursor: Label = null
var _pincel: OptionButton = null
var _abrir: MenuButton = null
var _confirmar: ConfirmationDialog = null
var _tras_confirmar: Callable = Callable()
var _lista_puzles: VBoxContainer = null  ## el contenido de la pestaña «Puzles» (se rehace cada vez que cambia el mapa)
var _pz_que: String = ""                ## lo elegido en «Añadir»: qué puzle…
var _pz_busca: String = ""              ## 24/11: el texto del buscador de puzles
var _pz_todos: bool = false             ## 24/11: la lista de «Añadir» enseña también los que no se pueden resolver con las runas elegidas (búsqueda a mano)
const SELLOS_TODOS: Array[String] = ["fuego", "agua", "tierra", "viento", "rayo", "hielo"]
var _pz_sala: int = -1                  ## …y en qué sala
var _pid_horno: int = 0                ## el proceso que está horneando (0 = ninguno)
var _nombre_horno: String = ""
var _mono: SystemFont = SystemFont.new()
var _cargando: bool = false
var _avanzados: Dictionary = {}          ## clave → campo de CAMPOS_AVANZADOS (para saber su valor de serie)
var _pestanas: TabContainer = null
var _rotulos: Dictionary = {}            ## clave → rótulo del control (para los diálogos)
var _etiquetas: Dictionary = {}          ## 3/12 (paso 1): clave → la etiqueta de su fila (en gris cuando la receta anula el control)
var _lineas_id: Dictionary = {}          ## 3/12 (paso 1b): las líneas `; pieza` del mapa por id: {pieza, claves, c} (de ahí salen variantes, premios y destinos)
var _iconos_obj: Array = []              ## 3/12 (paso 1b): la clave de icono de cada objeto del mapa (en su orden): la variante si se sabe (`clave_icono`)
var _panel_leyenda: VBoxContainer = null ## 3/12 (paso 1b): la leyenda, plegada detrás del botón «?»
var _btn_leyenda: Button = null
var _confirmar_perder: ConfirmationDialog = null   ## 2/12: «vas a perder retoques»: Seguir / Cancelar
var _tras_perder: Callable = Callable()
var _al_cancelar_perder: Callable = Callable()
var _btn_deshacer: Button = null
var _btn_rehacer: Button = null
# --- deshacer y rehacer (2/12) ---
# Una pila de fotos del estado editable. `_ref` es la foto del último estado «asentado» (tras regenerar, abrir o deshacer): cuando algo cambia y toca regenerar,
# si el estado ya no coincide con `_ref`, `_ref` entra en la pila de deshacer. Así cada cambio del usuario sea por la vía que sea (control, pincel, botón de una pestaña…)
# es un paso, sin tener que avisar en cada sitio. Un trazo de pincel entero es un solo paso (`_trazo_empujado`) y escribir en un campo de texto también (`_clave_texto`).
var _deshacer: Array = []
var _rehacer: Array = []
var _ref: Dictionary = {}
var _trazo_empujado: bool = false
var _clave_texto: String = ""              ## el campo de texto que se está editando (los cambios seguidos en él se funden en un paso)
var _clave_texto_ultima: String = ""
var _t_foto_texto: float = 0.0
# --- fase 1 (3/12): que retocar sea barato ---
var _gen: RefCounted = null               ## el generador del mapa que se ve: para sus consultas (foto_plano, fijar_sala, alternativas_para, casilla_de_entrada…)
var _plano: Dictionary = {}               ## el PLANO FIJADO (`foto_plano()`), que se pasa a `generar`; {} = plano libre (sale de la semilla). Entra en deshacer.
var _reanclar_pendiente: bool = false     ## la próxima regeneración cambia la forma: hay que llevar los retoques de cada sala a la sala nueva del mismo sitio
var _fijado_al_retocar: bool = false      ## el último retoque a mano acaba de fijar el plano: `_decir` lo cuenta
var _sala_sel: int = -1                   ## la sala elegida con el pincel «ninguno» (NO entra en deshacer)
var _btn_candado: Button = null
var _btn_semilla: Button = null
var _dados: Dictionary = {}               ## grupo de `semillas` → [botón de tirar, botón de volver a 0]
var _aviso_v: HBoxContainer = null        ## «mapa antiguo: un solo dado» + «Pasar a dados por etapa»
var _panel_sala: VBoxContainer = null
var _panel_sin_sitio: VBoxContainer = null
var _menu_sala: PopupMenu = null
var _menu_otro: PopupMenu = null
var _menu_sala_id: int = -1
var _ayudas: Dictionary = {}              ## clave → la ayuda de su control (para ponerle delante «el plano está fijado» y quitárselo)
var _jugar_nombre: String = ""            ## la copia temporal de «Jugar desde aquí» que hay en el disco ("" = ninguna)
# 3/12 (fase 2): el recorrido.
var _editor: EditorRecorrido = null       ## el editor del recorrido (encima de la vista; oculto hasta «Editar recorrido»)
var _receta_nombre: String = ""           ## la receta guardada de la que viene la del mapa ("" = ninguna: nueva o la que traía el .txt)
var _receta_aparcada: Dictionary = {}     ## la receta de antes de cambiar a otro algoritmo (vuelve si se elige «Recorrido» otra vez)
var _sel_receta: OptionButton = null
var _resumen_receta: Label = null
var _btn_editar: Button = null
var _dlg_guardar: ConfirmationDialog = null
var _le_guardar: LineEdit = null
var _ver_recorrido: bool = false          ## conmutador «Ver recorrido» de la barra de abajo
var _cb_ver_recorrido: CheckBox = null
# 3/12 (fase 3): plantillas que rinden más.
var _editor_pl: EditorPlantilla = null    ## el editor de plantillas (oculto hasta abrir una)
var _cuerpo: HBoxContainer = null         ## pestañas + vista + panel derecho (se ocultan con el editor abierto)
var _pie: HFlowContainer = null
var _alt_cache: Array = [-1, null, []]    ## [sala, generador, alternativas_detalle]: probar todas las plantillas tarda, se hace una vez por mapa y sala
var _comprobacion: Dictionary = {}        ## lo último de «Comprobar plantillas» (Comprobador.comprobar_catalogo)
var _dlg_comprobar: AcceptDialog = null
var _lista_comprobar: VBoxContainer = null
var _dlg_nueva: ConfirmationDialog = null
var _le_nueva: LineEdit = null
var _btn_mas: MenuButton = null           ## «Más…» del panel de sala
var _sel_espejo: OptionButton = null      ## «Reflejar (este ↔ oeste)» del panel de sala
var _btns_alt: Array = []                 ## los botones de las tres alternativas del panel de sala
# 3/12 (fase 4): «Regenerar niveles…».
var _dlg_regen: AcceptDialog = null
var _regen_lote: OptionButton = null
var _regen_lista: VBoxContainer = null
var _regen_estado: Label = null
var _regen_barra: ProgressBar = null
var _regen_btn_comprobar: Button = null
var _regen_btn_escribir: Button = null
var _regen_confirmar: ConfirmationDialog = null
var _regen_cola: Array = []               ## lo que falta por comprobar: [[nombre, entrada, lote], …] (uno por fotograma: la ventana no se congela)
var _regen_res: Dictionary = {}           ## lo comprobado, como lo da `Lotes.regenerar_todos` (sin mapas)
var _regen_total: int = 0
var _regen_marcados: Dictionary = {}      ## nombre → true: los que se escribirán
var _ultimo_lote: Dictionary = {}         ## (fase 4) lo que dijo el lote del último nivel exportado: {lote, estado, resumen}


func _ready() -> void:
	var v: Window = get_window()
	v.title = "Generador de mapas — Magic Symbols"
	v.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED       # interfaz a píxeles reales (el juego estira la suya)
	v.min_size = Vector2i(1100, 650)
	if DisplayServer.get_name() != "headless":
		v.mode = Window.MODE_MAXIMIZED
	_mono.font_names = PackedStringArray(["Consolas", "Cascadia Mono", "Courier New", "monospace"])
	theme = Theme.new()
	theme.default_font_size = 17 if DisplayServer.screen_get_size().x >= 2200 else 14      # en un monitor de 2560 la letra de serie queda pequeña
	_par["semilla"] = int(Time.get_unix_time_from_system()) % 1000000
	# 3/12: un mapa NUEVO lleva un dado por etapa y por sala (los abiertos con «Abrir» se quedan como estaban) y, desde hoy, la densidad de serie: recolectables,
	# fuentes, jarrones y cofres del bioma y los enemigos por bioma (Pablo: «que los mapas nuevos lleven de forma procedural los recogibles»). Ver `extras_mapa_nuevo`.
	_par.merge(Generador.extras_mapa_nuevo(), true)
	_montar()
	_ref = _foto()
	_regenerar()


func _process(_delta: float) -> void:
	if _vista != null and not _vista._pintando:
		_trazo_empujado = false                       # el trazo del pincel terminó: el siguiente será otro paso de deshacer
	if _sucio:
		_regenerar()
	if _pid_horno > 0 and not OS.is_process_running(_pid_horno):
		_fin_hornear()
	if not _regen_cola.is_empty():
		_regen_paso()                               # 3/12 (fase 4): un nivel por fotograma


## 3/12: al cerrar la herramienta se borra la copia temporal de «Jugar desde aquí» (no debe quedarse en el proyecto).
func _exit_tree() -> void:
	_borrar_temporal_jugar()
	EditorPlantilla.borrar_temporales()          # 3/12 (fase 3): y el nivel temporal de «Probar esta plantilla»


func _unhandled_key_input(ev: InputEvent) -> void:
	var k: InputEventKey = ev as InputEventKey
	if k == null or not k.pressed or k.echo:
		return
	if _editor_pl != null and _editor_pl.visible:
		return                                    # 3/12: con el editor de plantillas abierto, F5 y Ctrl+Z no tocan el mapa de detrás
	if k.keycode == KEY_F5:
		_otra_semilla()
		accept_event()
	elif k.keycode == KEY_Z and (k.ctrl_pressed or k.meta_pressed):
		if k.shift_pressed:
			_rehacer_paso()
		else:
			_deshacer_paso()
		accept_event()
	elif k.keycode == KEY_Y and (k.ctrl_pressed or k.meta_pressed):
		_rehacer_paso()
		accept_event()


# =====================================================================================================================
#  Deshacer y rehacer (2/12)
# =====================================================================================================================

## La foto del estado que el usuario edita: lo que hace falta para volver exactamente a un momento anterior.
func _foto() -> Dictionary:
	# 3/12: el plano fijado también (no se copia: nunca se cambia por dentro, se sustituye entero). Las semillas, tiradas, salas fijas y vacías y los retoques
	# sin sitio viven en `_par`, así que ya entran.
	return {"par": _par.duplicate(true), "retoques": _retoques.duplicate(true), "enlaces": _enlaces.duplicate(true), "puzles": _puzles.duplicate(true),
		"movidos": _movidos.duplicate(true), "anadidos": _anadidos.duplicate(true), "apariciones": _apariciones.duplicate(true), "plano": _plano}


## 3/12: la foto en texto para comparar dos estados. El plano (grande) entra por su `hash`, no escrito entero: comparar fotos se hace en cada regeneración.
func _firma(f: Dictionary) -> String:
	var sin_plano: Dictionary = f.duplicate()
	sin_plano.erase("plano")
	return var_to_str(sin_plano) + "|plano %d" % (f.get("plano", {}) as Dictionary).hash()


## Antes de regenerar: si el estado ya no es el de `_ref`, `_ref` pasa a la pila de deshacer (un paso por cambio; un trazo de pincel entero o una escritura seguida en un campo, uno solo).
func _registrar_paso() -> void:
	if _ref.is_empty() or _firma(_foto()) == _firma(_ref):
		return
	var ahora: float = Time.get_ticks_msec() * 0.001
	var seguido: bool = false
	if _vista != null and _vista._pintando:
		seguido = _trazo_empujado
		_trazo_empujado = true
	elif _clave_texto != "" and _clave_texto == _clave_texto_ultima and ahora - _t_foto_texto < 1.5:
		seguido = true
	if not seguido:
		_deshacer.append(_ref)
		if _deshacer.size() > MAX_PASOS_DESHACER:
			_deshacer.pop_front()
		_rehacer.clear()
	_clave_texto_ultima = _clave_texto
	_t_foto_texto = ahora


func _deshacer_paso() -> void:
	if _sucio:
		_regenerar()
	if _deshacer.is_empty():
		_decir("No hay nada que deshacer.")
		return
	_rehacer.append(_foto())
	_aplicar_foto(_deshacer.pop_back())
	_decir("Deshecho (quedan %d pasos para deshacer, %d para rehacer)." % [_deshacer.size(), _rehacer.size()])


func _rehacer_paso() -> void:
	if _sucio:
		_regenerar()
	if _rehacer.is_empty():
		_decir("No hay nada que rehacer.")
		return
	_deshacer.append(_foto())
	_aplicar_foto(_rehacer.pop_back())
	_decir("Rehecho (quedan %d pasos para deshacer, %d para rehacer)." % [_deshacer.size(), _rehacer.size()])


## Vuelve al estado de una foto y pone los controles del panel a sus valores, sin que eso cuente como un cambio nuevo.
func _aplicar_foto(f: Dictionary) -> void:
	_par = (f["par"] as Dictionary).duplicate(true)
	_retoques = (f["retoques"] as Dictionary).duplicate(true)
	_enlaces = (f["enlaces"] as Dictionary).duplicate(true)
	_puzles = (f["puzles"] as Dictionary).duplicate(true)
	_movidos = (f["movidos"] as Dictionary).duplicate(true)
	_anadidos = (f["anadidos"] as Array).duplicate(true)
	_apariciones = (f["apariciones"] as Array).duplicate(true)
	_plano = f.get("plano", {})
	_reanclar_pendiente = false              # volver a un estado guardado no lleva retoques a ningún sitio: ya estaban donde tocaba
	_ref = _foto()
	_poner_controles()
	_actualizar_candado()
	_enl_enemigo = ""
	_vista.seleccion = ""
	_vista.resaltada = Vector2i(-1, -1)
	_sucio = true
	_actualizar_botones_deshacer()


## Todos los controles del panel al valor que tiene `_par` (o su valor de serie si `_par` no lo guarda).
func _poner_controles() -> void:
	for k in _controles:
		_poner_control(String(k), _valor_par(String(k)))


func _actualizar_botones_deshacer() -> void:
	if _btn_deshacer != null:
		_btn_deshacer.disabled = _deshacer.is_empty()
		_btn_deshacer.tooltip_text = "Deshace el último cambio (Ctrl+Z). Pasos guardados: %d." % _deshacer.size()
	if _btn_rehacer != null:
		_btn_rehacer.disabled = _rehacer.is_empty()
		_btn_rehacer.tooltip_text = "Rehace lo último que deshiciste (Ctrl+Y o Ctrl+Mayús+Z). Pasos guardados: %d." % _rehacer.size()


## El valor de un parámetro tal como lo enseña su control: el de `_par` o, si no lo guarda, el de serie (los opcionales no están en `parametros_defecto()`).
func _valor_par(k: String) -> Variant:
	if _par.has(k):
		return _par[k]
	if _avanzados.has(k):
		return (_avanzados[k] as Dictionary)["serie"]
	if SERIE_RECORRIDO.has(k):
		return SERIE_RECORRIDO[k]
	return SERIE_RUINAS.get(k, null)


# =====================================================================================================================
#  Retoques que se perderían (2/12)
# =====================================================================================================================

## Cuánto trabajo a mano hay. 3/12 (fase 1): ya no se borra nada al cambiar la forma (se lleva al plano nuevo o va a «Retoques sin sitio»); el recuento se
## enseña al soltar el candado del plano. `salas` = salas fijadas, vacías o con tirada propia; `sin_sitio` = los retoques que esperan sitio.
func _recuento_retoques() -> Dictionary:
	return {"casillas": _retoques.size(), "puzles": _puzles.size(), "movidos": _movidos.size(), "anadidos": _anadidos.size(),
		"enlaces": _enlaces.size(), "apariciones": _apariciones.size(), "salas": _ids_con_estado().size(), "sin_sitio": _sin_sitio().size()}


func _pl(n: int, uno: String, varios: String) -> String:
	return "%d %s" % [n, uno if n == 1 else varios]


## «3 casillas pintadas, 2 puzles puestos a mano, 1 objeto movido…»; vacío si no hay nada que perder.
func _texto_recuento() -> String:
	var r: Dictionary = _recuento_retoques()
	var t: PackedStringArray = PackedStringArray()
	if int(r["casillas"]) > 0:
		t.append(_pl(int(r["casillas"]), "casilla pintada", "casillas pintadas"))
	if int(r["puzles"]) > 0:
		t.append(_pl(int(r["puzles"]), "puzle puesto a mano", "puzles puestos a mano"))
	if int(r["movidos"]) > 0:
		t.append(_pl(int(r["movidos"]), "objeto movido", "objetos movidos"))
	if int(r["anadidos"]) > 0:
		t.append(_pl(int(r["anadidos"]), "objeto añadido a mano (enemigo, cofre, barril o salida)", "objetos añadidos a mano (enemigos, cofres, barriles o salidas)"))
	if int(r["enlaces"]) > 0:
		t.append(_pl(int(r["enlaces"]), "enlace de puerta o puente cambiado", "enlaces de puertas o puentes cambiados"))
	if int(r["apariciones"]) > 0:
		t.append(_pl(int(r["apariciones"]), "cofre enlazado a enemigos o puzles", "cofres enlazados a enemigos o puzles"))
	if int(r["salas"]) > 0:
		t.append(_pl(int(r["salas"]), "sala fijada, vacía o con tirada propia", "salas fijadas, vacías o con tirada propia"))
	if int(r["sin_sitio"]) > 0:
		t.append(_pl(int(r["sin_sitio"]), "retoque sin sitio", "retoques sin sitio"))
	return ", ".join(t)


## Enseña el diálogo «Seguir / Cancelar». `seguir` y `cancelar` pueden estar vacíos.
func _pedir_perder(titulo: String, texto: String, seguir: Callable, cancelar: Callable, ok: String = "Seguir") -> void:
	_confirmar_perder.ok_button_text = ok          # 3/12: el mismo diálogo sirve para soltar el plano y para pasar a dados por etapa
	_confirmar_perder.title = titulo
	_confirmar_perder.dialog_text = texto
	_tras_perder = seguir
	_al_cancelar_perder = cancelar
	_confirmar_perder.popup_centered()


func _al_seguir_perder() -> void:
	var c: Callable = _tras_perder
	_tras_perder = Callable()
	_al_cancelar_perder = Callable()
	if c.is_valid():
		c.call()


func _al_cancelar_perdida() -> void:
	var c: Callable = _al_cancelar_perder
	_tras_perder = Callable()
	_al_cancelar_perder = Callable()
	if c.is_valid():
		c.call()


func _montar() -> void:
	var fondo: ColorRect = ColorRect.new()
	fondo.color = C_PANEL
	fondo.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(fondo)
	var margen: MarginContainer = MarginContainer.new()
	margen.set_anchors_preset(Control.PRESET_FULL_RECT)
	for lado in ["left", "right", "top", "bottom"]:
		margen.add_theme_constant_override("margin_" + lado, 8)
	add_child(margen)
	var todo: VBoxContainer = VBoxContainer.new()
	todo.add_theme_constant_override("separation", 8)
	margen.add_child(todo)
	var cuerpo: HBoxContainer = HBoxContainer.new()
	cuerpo.size_flags_vertical = Control.SIZE_EXPAND_FILL
	cuerpo.add_theme_constant_override("separation", 8)
	todo.add_child(cuerpo)
	_cuerpo = cuerpo
	# 3/12 (fase 3): el editor de plantillas, con su propia vista; abierto, ocupa el sitio de `cuerpo` y de la barra de abajo.
	_editor_pl = EditorPlantilla.new()
	_editor_pl.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_editor_pl.visible = false
	_editor_pl.montar(Vista.new(), _mono)
	_editor_pl.guardada.connect(_al_guardar_plantilla)
	_editor_pl.aviso.connect(_decir)
	_editor_pl.cerrar_pedido.connect(_cerrar_editor_plantilla)
	todo.add_child(_editor_pl)
	# --- izquierda: parámetros ---
	# Seis pestañas: «Mapa» (los parámetros de siempre), «Puzles» (añadir, mover y quitar puzles del catálogo sin usar el pincel), «Enemigos», «Cofres», «Salidas»
	# y «Avanzado» (los parámetros opcionales que solo se ponían desde scripts).
	var pestanas: TabContainer = TabContainer.new()
	pestanas.custom_minimum_size = Vector2(500, 0)                # caben las seis pestañas sin flechas de desplazar
	cuerpo.add_child(pestanas)
	var barra: ScrollContainer = ScrollContainer.new()
	barra.name = "Mapa"
	barra.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	pestanas.add_child(barra)
	var barra_pz: ScrollContainer = ScrollContainer.new()
	barra_pz.name = "Puzles"
	barra_pz.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	pestanas.add_child(barra_pz)
	_lista_puzles = VBoxContainer.new()
	_lista_puzles.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_lista_puzles.add_theme_constant_override("separation", 6)
	barra_pz.add_child(_lista_puzles)
	# «Enemigos» y «Cofres»: se elige en la pestaña y se pone con un clic en el mapa.
	_lista_enemigos = _pestana(pestanas, "Enemigos")
	_lista_cofres = _pestana(pestanas, "Cofres")
	_lista_salidas = _pestana(pestanas, "Salidas")
	var lista_av: VBoxContainer = _pestana(pestanas, "Avanzado")
	lista_av.add_theme_constant_override("separation", 3)
	pestanas.tab_changed.connect(func(_i: int) -> void: _herramienta(""))       # al cambiar de pestaña no se queda una herramienta puesta
	var lista: VBoxContainer = VBoxContainer.new()
	lista.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lista.add_theme_constant_override("separation", 3)
	barra.add_child(lista)
	for campo in CAMPOS:
		_fila(lista, campo)
	lista_av.add_child(_rotulo_pz("Parámetros opcionales: solo entran en el .txt cuando los cambias; con el valor de serie no aparecen (así los mapas ya exportados no cambian).", Color(0.75, 0.75, 0.75), 12))
	for campo in CAMPOS_AVANZADOS:
		if campo.has("k"):
			_avanzados[String(campo["k"])] = campo
		_fila(lista_av, campo)
	_pestanas = pestanas
	# --- centro: vista ---
	_vista = Vista.new()
	_vista.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_vista.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_vista.pintada.connect(_al_pintar)
	_vista.clicada.connect(_al_clicar)
	_vista.agarrada.connect(_al_agarrar)
	_vista.soltada.connect(_al_soltar)
	_vista.sobre.connect(_al_pasar)
	_vista.sala_clicada.connect(_al_clicar_sala)
	_vista.menu_sala.connect(_al_menu_sala)
	_vista.describir = func(c: Vector2i) -> String: return texto_ficha(describir_en(c))       # 3/12 (paso 1b): la ficha al pasar el ratón
	_vista.zona = _zona_ficha
	# 3/12 (fase 2): en el centro, el editor del recorrido (arriba, oculto hasta «Editar recorrido») y la vista del mapa debajo: cada cambio del grafo
	# regenera el mapa y se ve al momento.
	var centro: VBoxContainer = VBoxContainer.new()
	centro.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	centro.size_flags_vertical = Control.SIZE_EXPAND_FILL
	cuerpo.add_child(centro)
	_editor = EditorRecorrido.new()
	_editor.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_editor.size_flags_stretch_ratio = 1.5
	_editor.max_pasos = MAX_PASOS_DESHACER
	_editor.visible = false
	_editor.cambiada.connect(_al_cambiar_receta)
	_editor.aviso.connect(_decir)
	_editor.pide_soltar_plano.connect(_pedir_soltar)
	_editor.cerrar_pedido.connect(func() -> void: _mostrar_editor(false))
	centro.add_child(_editor)
	centro.add_child(_vista)
	# --- derecha: resumen y texto ---
	# 3/12: la columna va dentro de un ScrollContainer. Con el panel de sala (tres alternativas) y la leyenda crecida, su alto mínimo pasaba
	# del de la ventana y empujaba la barra de abajo fuera de la pantalla; ahora, si no cabe, la columna se desplaza.
	var der_scroll: ScrollContainer = ScrollContainer.new()
	der_scroll.custom_minimum_size = Vector2(440, 0)
	der_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	der_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	cuerpo.add_child(der_scroll)
	var der: VBoxContainer = VBoxContainer.new()
	der.custom_minimum_size = Vector2(430, 0)
	der.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	der.size_flags_vertical = Control.SIZE_EXPAND_FILL
	der.add_theme_constant_override("separation", 6)
	der_scroll.add_child(der)
	_resumen = RichTextLabel.new()
	_resumen.bbcode_enabled = true
	_resumen.fit_content = true
	_resumen.custom_minimum_size = Vector2(0, 120)
	der.add_child(_resumen)
	# 3/12 (fase 1): el aviso de mapa antiguo (un solo dado), el panel de la sala elegida y los retoques sin sitio, encima de la leyenda.
	_aviso_v = HBoxContainer.new()
	var t_v: Label = _rotulo_pz("Mapa antiguo: un solo dado para todo el contenido. Los dados por etapa y las acciones de sala están apagados.", Color(0.9, 0.78, 0.4), 12)
	t_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_aviso_v.add_child(t_v)
	_boton(_aviso_v, "Pasar a dados por etapa", _pedir_v2, "Da a este mapa un dado por etapa (puzles, barreras, enemigos…) y otro por sala, para poder volver a tirar\nsolo una parte. Antes de hacerlo te explica qué cambia: el reparto del contenido cambia UNA vez.")
	_aviso_v.visible = false
	der.add_child(_aviso_v)
	_panel_sala = VBoxContainer.new()
	_panel_sala.add_theme_constant_override("separation", 4)
	der.add_child(_panel_sala)
	_panel_sin_sitio = VBoxContainer.new()
	_panel_sin_sitio.add_theme_constant_override("separation", 4)
	_panel_sin_sitio.visible = false
	der.add_child(_panel_sin_sitio)
	# 3/12 (paso 1b): la LEYENDA ya no está siempre a la vista (eran 59 entradas fijas): se abre con el botón «?» de la barra de abajo y solo lista lo que hay en
	# el mapa, agrupado (`_refrescar_leyenda`). Para lo de una casilla concreta está la ficha al pasar el ratón.
	_panel_leyenda = VBoxContainer.new()
	_panel_leyenda.add_theme_constant_override("separation", 3)
	_panel_leyenda.visible = false
	der.add_child(_panel_leyenda)
	var rot: Label = Label.new()
	rot.text = "Lo que se escribiría en mapas/<Nombre>.txt:"
	der.add_child(rot)
	_texto = TextEdit.new()
	_texto.editable = false
	_texto.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_texto.custom_minimum_size = Vector2(0, 220)          # 3/12: dentro del ScrollContainer, sin mínimo se quedaría en cero
	_texto.add_theme_font_override("font", _mono)
	_texto.add_theme_font_size_override("font_size", 13)
	der.add_child(_texto)
	# --- abajo: acciones ---
	# 3/12: HFlowContainer y no HBox: con todos los botones la barra no cabía en una ventana de menos de ~2000 px y empujaba la columna
	# derecha fuera de la pantalla. Ahora, si falta sitio, los botones bajan a una segunda fila.
	var pie: HFlowContainer = HFlowContainer.new()
	pie.add_theme_constant_override("h_separation", 8)
	pie.add_theme_constant_override("v_separation", 4)
	todo.add_child(pie)
	_pie = pie
	# 3/12 (fase 1): el candado del plano, bien a la vista, y «Otra semilla», que con el plano fijado pasa a ser «Otra tirada de contenido».
	# 3/12 (paso 1): el candado se llama «Forma bloqueada» / «Forma libre» («fijar» es solo para salas) y el F5 es el dado de TODO (⚄, como los de etapa y sala).
	_btn_candado = _boton(pie, "□ Forma libre", _al_pulsar_candado, "")
	_btn_candado.custom_minimum_size = Vector2(170, 0)
	_btn_semilla = _boton(pie, "⚄ Todo: otro mapa (F5)", _otra_semilla, "")
	_btn_deshacer = _boton(pie, "Deshacer", _deshacer_paso, "")
	_btn_rehacer = _boton(pie, "Rehacer", _rehacer_paso, "")
	_actualizar_botones_deshacer()
	_boton(pie, "Encajar vista", func() -> void: _vista.ajustar(), "Vuelve a ver el mapa entero.")
	var lp: Label = Label.new()
	lp.text = "   Pincel:"
	pie.add_child(lp)
	_pincel = OptionButton.new()
	_llenar_pincel()
	_pincel.tooltip_text = "Con un pincel elegido, el botón izquierdo pinta sobre la vista. El contenido (enemigos, cofres…) se recoloca solo."
	_pincel.item_selected.connect(_al_elegir_pincel)
	pie.add_child(_pincel)
	_boton(pie, "Borrar retoques", _borrar_retoques, "Quita TODOS los retoques a mano: lo pintado, los enlaces cambiados, los puzles puestos a mano, lo movido y lo añadido,\nlas salas fijadas, vacías o con tirada propia y la lista de «Retoques sin sitio». No desbloquea la forma ni toca los dados por etapa.\nSe puede deshacer con Ctrl+Z.")
	var ver: CheckBox = CheckBox.new()
	ver.text = "Contenido"
	ver.button_pressed = true
	ver.tooltip_text = "Desmarcado se ve solo el mapa, sin enemigos, cofres ni salas marcadas."
	ver.toggled.connect(_al_ver_contenido)
	pie.add_child(ver)
	_cb_ver_recorrido = CheckBox.new()
	_cb_ver_recorrido.text = "Ver recorrido"
	_cb_ver_recorrido.tooltip_text = "Dibuja sobre el mapa el RECORRIDO: una línea entre las salas unidas, el icono de cada cierre (candado = llave, puerta = barrera,\ncruz = cerrojo, abismo = precipicio), una flecha punteada de lo que abre cada cierre y el orden en que se llega a cada sala (1º, 2º…).\nCon receta es su grafo; sin receta, el que sale del mapa (pasillos, puertas, llave y barreras que puso el generador; el orden es aproximado)."
	_cb_ver_recorrido.toggled.connect(_al_ver_recorrido)
	pie.add_child(_cb_ver_recorrido)
	# 3/12 (paso 1b): la leyenda, detrás de «?» (se abre en la columna de la derecha, encima del texto del mapa).
	_btn_leyenda = _boton(pie, "?", func() -> void: _mostrar_leyenda(not _panel_leyenda.visible),
		"LEYENDA: qué es cada icono, color y marca, solo de lo que hay en este mapa (salas · enemigos · objetos · cierres · terreno).\nPara una casilla concreta, deja el ratón quieto encima: sale su ficha.")
	_btn_leyenda.toggle_mode = true
	_btn_leyenda.custom_minimum_size = Vector2(34, 0)
	_abrir = MenuButton.new()
	_abrir.text = "Abrir mapa generado ▾"
	_abrir.flat = false
	_abrir.tooltip_text = "Recupera los parámetros (y los retoques) de un mapa que exportó esta herramienta."
	_abrir.about_to_popup.connect(_llenar_abrir)
	_abrir.get_popup().id_pressed.connect(_al_abrir)
	pie.add_child(_abrir)
	_boton(pie, "Copiar texto", _copiar_texto, "Copia el .txt al portapapeles sin escribir nada.")
	_boton(pie, "Exportar a Godot", func() -> void: _exportar(false), "Escribe mapas/<Nombre>.txt y escenas/Prueba<Nombre>.tscn.")
	_boton(pie, "Probar en el juego", func() -> void: _exportar(true), "Exporta y abre el nivel en otra ventana.")
	_boton(pie, "Regenerar niveles…", _abrir_regenerar, "Comprueba TODOS los niveles generados (o los de un lote) con el código de hoy: cuáles quedan igual, cuáles cambiarían y qué,\ny deja elegir cuáles reescribir (con copia de lo anterior). Los retoques de cada .txt mandan. Mientras comprueba, la herramienta sigue funcionando.")
	_boton(pie, "Hornear", _hornear, "Exporta y convierte el nivel en mundo/datos_nivel/Nivel_<Nombre>.tscn, EDITABLE en Godot (mover, girar, borrar y añadir piezas a mano).\nEs lo mismo que pulsar F9 dentro del juego. Es el último paso: con el nivel horneado, la herramienta ya no vuelve a exportar ese nombre.")
	var pie2: HBoxContainer = HBoxContainer.new()
	todo.add_child(pie2)
	_estado = Label.new()
	_estado.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_estado.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	pie2.add_child(_estado)
	_bajo_cursor = Label.new()
	_bajo_cursor.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_bajo_cursor.custom_minimum_size = Vector2(520, 0)
	pie2.add_child(_bajo_cursor)
	_confirmar = ConfirmationDialog.new()
	_confirmar.title = "Exportar"
	_confirmar.ok_button_text = "Sobrescribir"
	_confirmar.cancel_button_text = "Cancelar"
	_confirmar.confirmed.connect(_al_confirmar)
	add_child(_confirmar)
	# 2/12: el aviso de «vas a perder retoques» (otra semilla o cambio de forma del mapa).
	_confirmar_perder = ConfirmationDialog.new()
	_confirmar_perder.ok_button_text = "Seguir"
	_confirmar_perder.cancel_button_text = "Cancelar"
	_confirmar_perder.confirmed.connect(_al_seguir_perder)
	_confirmar_perder.canceled.connect(_al_cancelar_perdida)
	add_child(_confirmar_perder)
	# 3/12: el menú de una sala (clic derecho sin arrastrar) y su submenú «Otro puzle», que se llena al abrirlo (probar las plantillas tarda un poco).
	_menu_sala = PopupMenu.new()
	_menu_sala.id_pressed.connect(_al_elegir_menu_sala)
	add_child(_menu_sala)
	_menu_otro = PopupMenu.new()
	_menu_otro.id_pressed.connect(func(i: int) -> void:
		var cid: Variant = _menu_otro.get_item_metadata(_menu_otro.get_item_index(i))
		if cid != null and String(cid) != "":
			_accion_sala(_menu_sala_id, "puzle", String(cid)))
	_menu_otro.about_to_popup.connect(func() -> void: _llenar_otro_puzle(_menu_otro, _menu_sala_id))
	_menu_sala.add_submenu_node_item("Otro puzle", _menu_otro, 100)
	# 3/12 (fase 2): «Guardar como…» de la receta.
	_dlg_guardar = ConfirmationDialog.new()
	_dlg_guardar.title = "Guardar la receta como…"
	_dlg_guardar.ok_button_text = "Guardar"
	_dlg_guardar.cancel_button_text = "Cancelar"
	var caja_g: VBoxContainer = VBoxContainer.new()
	caja_g.add_child(_rotulo_pz("Nombre de la receta (letras sin acento, cifras y «_»). Se guarda en herramientas/generador_mapas/recetas/<nombre>.json.\nSi ya existe, se sobrescribe.", Color(0.85, 0.85, 0.85), 13))
	_le_guardar = LineEdit.new()
	_le_guardar.custom_minimum_size = Vector2(420, 0)
	_le_guardar.text_submitted.connect(func(_t: String) -> void:
		_dlg_guardar.hide()
		_guardar_receta_como(_le_guardar.text))
	caja_g.add_child(_le_guardar)
	_dlg_guardar.add_child(caja_g)
	_dlg_guardar.confirmed.connect(func() -> void: _guardar_receta_como(_le_guardar.text))
	add_child(_dlg_guardar)
	# 3/12 (fase 3): «Nueva plantilla…» (pide el id) y el resultado de «Comprobar plantillas».
	_dlg_nueva = ConfirmationDialog.new()
	_dlg_nueva.title = "Nueva plantilla"
	_dlg_nueva.ok_button_text = "Crear y editar"
	_dlg_nueva.cancel_button_text = "Cancelar"
	var caja_n: VBoxContainer = VBoxContainer.new()
	caja_n.add_child(_rotulo_pz("Id de la plantilla nueva (letras sin acento, cifras y «_»): será catalogo/<id>.txt.\nSe abre en el editor con una cabecera mínima y un plano de 7 × 7; no se escribe nada hasta «Guardar».", Color(0.85, 0.85, 0.85), 13))
	_le_nueva = LineEdit.new()
	_le_nueva.custom_minimum_size = Vector2(420, 0)
	_le_nueva.text_submitted.connect(func(_t: String) -> void:
		_dlg_nueva.hide()
		_nueva_plantilla(_le_nueva.text))
	caja_n.add_child(_le_nueva)
	_dlg_nueva.add_child(caja_n)
	_dlg_nueva.confirmed.connect(func() -> void: _nueva_plantilla(_le_nueva.text))
	add_child(_dlg_nueva)
	_dlg_comprobar = AcceptDialog.new()
	_dlg_comprobar.title = "Comprobar plantillas"
	_dlg_comprobar.ok_button_text = "Cerrar"
	var scroll_c: ScrollContainer = ScrollContainer.new()
	scroll_c.custom_minimum_size = Vector2(900, 560)
	scroll_c.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_lista_comprobar = VBoxContainer.new()
	_lista_comprobar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll_c.add_child(_lista_comprobar)
	_dlg_comprobar.add_child(scroll_c)
	add_child(_dlg_comprobar)
	_actualizar_candado()
	_decir("Nada se escribe en el proyecto hasta pulsar «Exportar a Godot». Rueda = zoom · botón derecho = mover la vista · clic en una sala (pincel «ninguno») = elegirla; clic derecho = su menú.")


## Rellena el desplegable de pinceles (los fijos, uno por plantilla del catálogo, el campamento, los jefes y «quitar puzle»). Se rehace al recargar el catálogo
## y deja elegido el mismo pincel si sigue existiendo.
func _llenar_pincel() -> void:
	var antes: String = String(_pincel.get_item_metadata(_pincel.selected)) if _pincel.item_count > 0 and _pincel.selected >= 0 else ""
	_pincel.clear()
	for it in [["", "ninguno"], ["#", "# pared"], [".", ". suelo"], ["~", "~ agua"], ["borrar", "goma (quita el retoque)"], ["enlazar", "enlazar (activador → puerta/puente · enemigo o puzle → cofre)"],
			["mover", "mover un elemento (arrastrar)"]]:
		_pincel.add_item(String(it[1]))
		_pincel.set_item_metadata(_pincel.item_count - 1, String(it[0]))
	var cat: Dictionary = Catalogo.todos()
	for cid in cat:
		_pincel.add_item("puzle: " + String(cat[cid]["titulo"]))
		_pincel.set_item_metadata(_pincel.item_count - 1, "cat:" + String(cid))
	_pincel.add_item("puzle: " + Generador.CAMPAMENTO_TITULO)
	_pincel.set_item_metadata(_pincel.item_count - 1, "cat:" + Generador.CAMPAMENTO)
	for jid in Generador.JEFES:
		_pincel.add_item("puzle: " + String(Generador.JEFES[jid]["titulo"]))
		_pincel.set_item_metadata(_pincel.item_count - 1, "cat:" + String(jid))
	_pincel.add_item("quitar puzle de la sala")
	_pincel.set_item_metadata(_pincel.item_count - 1, "cat:")
	var elegido: int = 0
	for i in range(_pincel.item_count):
		if String(_pincel.get_item_metadata(i)) == antes:
			elegido = i
	_pincel.select(elegido)
	if _vista != null:
		_vista.pincel = String(_pincel.get_item_metadata(elegido))


## Botón «Recargar catálogo» (pestaña «Puzles»): vuelve a leer catalogo/*.txt (tras editar una plantilla ya no hace falta cerrar y abrir la herramienta),
## rehace los pinceles y las listas que dependen de él y regenera.
func _recargar_catalogo() -> void:
	Catalogo.recargar()
	var cat: Dictionary = Catalogo.todos()
	if _pz_que != "" and not cat.has(_pz_que) and _pz_que != Generador.CAMPAMENTO and not Generador.JEFES.has(_pz_que):
		_pz_que = ""
	_llenar_pincel()
	_sucio = true
	_decir("Catálogo recargado desde el disco: %d plantillas." % cat.size())


func _al_ver_contenido(si: bool) -> void:
	_vista.ver_contenido = si
	_vista.queue_redraw()


func _borrar_retoques() -> void:
	_retoques.clear()
	_enlaces.clear()
	_puzles.clear()
	_movidos.clear()
	_anadidos.clear()
	_apariciones.clear()
	for k in ["tiradas", "salas_fijas", "salas_vacias", CLAVE_SIN_SITIO, "espejos"]:       # 3/12: también lo de cada sala y lo que esperaba sitio (y el espejo de cada sala)
		_par.erase(k)
	_sucio = true
	_decir("Retoques borrados (la forma y los dados siguen como estaban). Ctrl+Z los recupera.")


func _copiar_texto() -> void:
	DisplayServer.clipboard_set(_texto.text)
	_decir("Texto del mapa copiado al portapapeles.")


func _al_confirmar() -> void:
	if _tras_confirmar.is_valid():
		_tras_confirmar.call()


func _boton(padre: Node, texto: String, al_pulsar: Callable, ayuda: String) -> Button:
	var b: Button = Button.new()
	b.text = texto
	b.tooltip_text = ayuda
	b.pressed.connect(al_pulsar)
	padre.add_child(b)
	return b


func _fila(lista: VBoxContainer, campo: Dictionary) -> void:
	var alg: String = String(campo.get("alg", ""))
	if String(campo["t"]) == "titulo":
		var t: Label = Label.new()
		t.text = String(campo["r"])
		t.add_theme_color_override("font_color", Color(0.95, 0.75, 0.35))
		t.add_theme_font_size_override("font_size", 13)
		var caja: MarginContainer = MarginContainer.new()
		caja.add_theme_constant_override("margin_top", 10)
		caja.add_child(t)
		lista.add_child(caja)
		_filas.append([caja, alg, ""])
		if String(campo["r"]) == "CONTENIDO" and _dados.is_empty():
			_fila_dados(lista)                 # 3/12: los dados por etapa, debajo del título CONTENIDO de la pestaña «Mapa»
		return
	if String(campo["t"]) == "sub":
		# 3/12 (paso 1): subtítulo de un grupo dentro de una sección (CONTENIDO: enemigos, puzles, pasos cerrados…).
		var st: Label = _rotulo_pz(String(campo["r"]), Color(0.78, 0.68, 0.5), 11)
		var caja_s: MarginContainer = MarginContainer.new()
		caja_s.add_theme_constant_override("margin_top", 5)
		caja_s.add_child(st)
		lista.add_child(caja_s)
		_filas.append([caja_s, alg, ""])
		return
	if String(campo["t"]) == "receta":
		_fila_receta(lista, alg)               # 3/12 (fase 2): no es un control de un valor: desplegable de recetas y botones
		return
	var k: String = String(campo["k"])
	var fila: HBoxContainer = HBoxContainer.new()
	fila.tooltip_text = String(campo.get("a", ""))
	var r: Label = Label.new()
	r.text = String(campo["r"])
	r.custom_minimum_size = Vector2(175, 0)
	r.mouse_filter = Control.MOUSE_FILTER_PASS
	fila.add_child(r)
	_etiquetas[k] = r                      # 3/12 (paso 1): para enseñarla apagada cuando la receta anula el control
	var c: Control = null
	_rotulos[k] = String(campo["r"]).trim_prefix("· ")
	# 2/12: el valor inicial sale de `_valor_par`: los parámetros opcionales (`ruinas_*` y los de «Avanzado») no están en `parametros_defecto()` y valen su valor de serie.
	var inicial: Variant = _valor_par(k)
	match String(campo["t"]):
		"opcion":
			var ob: OptionButton = OptionButton.new()
			var ops: Array = campo["op"]
			if k == "luz":
				ops = []
				for l in Exportador.LUCES:
					ops.append([l, l])
			for o in ops:
				ob.add_item(String(o[1]))
				ob.set_item_metadata(ob.item_count - 1, String(o[0]))
				if String(o[0]) == String(inicial):
					ob.select(ob.item_count - 1)
			ob.item_selected.connect(func(i: int) -> void: _cambio(k, String(ob.get_item_metadata(i))))
			c = ob
		"int", "float":
			var sb: SpinBox = SpinBox.new()
			sb.min_value = float(campo["min"])
			sb.max_value = float(campo["max"])
			sb.step = float(campo.get("paso", 1.0)) if String(campo["t"]) == "float" else 1.0
			sb.custom_arrow_step = float(campo.get("paso", 1.0))
			sb.value = float(inicial)
			var entero: bool = String(campo["t"]) == "int"
			sb.value_changed.connect(func(val: float) -> void: _cambio(k, int(val) if entero else val))
			c = sb
		"bool":
			var cb: CheckBox = CheckBox.new()
			cb.button_pressed = bool(inicial)      # (2/12: las ruinas de interior, de serie encendidas; 27/11: `ruinas_completas` es un parámetro opcional que no está en los de serie)
			cb.toggled.connect(func(si: bool) -> void: _cambio(k, si))
			c = cb
		"texto":
			var le: LineEdit = LineEdit.new()
			le.text = String(inicial)
			le.text_changed.connect(func(txt: String) -> void:
				_clave_texto = k                     # (escribir seguido en un campo es un solo paso de deshacer)
				_cambio(k, txt))
			c = le
	c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	c.tooltip_text = fila.tooltip_text
	_ayudas[k] = fila.tooltip_text
	fila.add_child(c)
	lista.add_child(fila)
	_controles[k] = c
	_filas.append([fila, alg, String(campo.get("estilo", ""))])       # 3/12 (paso 1): `estilo` = solo se ve con ese estilo (paredes de cueva, ruinas)


## 3/12: parámetros de la pestaña «Avanzado» que también cambian el PLANO (los lee la función de plano): con el plano fijado se apagan como los de CLAVES_FORMA.
const CLAVES_FORMA_AVANZADAS: Array[String] = ["muros_interiores", "muros_irregulares", "tamano", "rio_sinuoso", "tamano_auto"]      # 3/12 (fase 2): y el tamaño automático del recorrido


func _es_forma(k: String) -> bool:
	return CLAVES_FORMA.has(k) or CLAVES_FORMA_AVANZADAS.has(k)


## Un control del panel ha cambiado. 3/12 (fase 1): ya no se pregunta por los retoques (no se pierden: se llevan al plano nuevo o van a «Retoques sin sitio»).
## Con el plano FIJADO, los controles de forma están apagados; si aun así llega un cambio de forma, se descarta y el control vuelve a su valor.
func _cambio(k: String, valor: Variant) -> void:
	if _cargando:
		return
	if _es_forma(k) and not _plano.is_empty():
		_poner_control(k, _valor_par(k))
		_decir("La forma está bloqueada: desbloquéala (botón «Forma bloqueada», abajo) para cambiar «%s»." % String(_rotulos.get(k, k)))
		return
	_aplicar_cambio(k, valor)


## ¿Este valor es el de serie de un parámetro «Avanzado»? (los números se comparan como números: el JSON de un .txt los devuelve como decimales)
func _es_serie(k: String, valor: Variant) -> bool:
	var serie: Variant = (_avanzados[k] as Dictionary)["serie"]
	if serie is bool or valor is bool:
		return bool(valor) == bool(serie)
	if serie is String:
		return String(valor) == serie
	return is_equal_approx(float(valor), float(serie))


func _aplicar_cambio(k: String, valor: Variant) -> void:
	if _avanzados.has(k) and _es_serie(k, valor):
		_par.erase(k)                  # un parámetro avanzado con su valor de serie no se guarda: el `; generador` del .txt queda como el de siempre
	else:
		_par[k] = valor
	if _es_forma(k):
		_apartar_retoques_de_plano("Ha cambiado «%s»" % String(_rotulos.get(k, k)))       # 3/12: nada se borra (antes se borraba todo)
	if k == "estilo" and Exportador.LUCES.has(String(valor)):
		_poner_control("luz", String(valor))          # la luz sigue al estilo (se puede cambiar después)
		_par["luz"] = String(valor)
	if k == "estilo" and String(valor) == "ruinas" and bool(_par.get("ruinas_interior", true)):
		_poner_control("luz", "mazmorra_techada")          # 2/12: las ruinas de interior, con luz de mazmorra; 3/12: la de la sala techada
		_par["luz"] = "mazmorra_techada"
	if k == "algoritmo":
		_cambio_de_algoritmo(String(valor))
	if k == "algoritmo" and String(valor) == "bosque":
		# El bosque abierto se dibuja con árboles y luz de bosque, y sin salas que se cierren (se puede cambiar después).
		for par_b in [["estilo", "bosque"], ["luz", "bosque"], ["salas_cerradas", 0]]:
			_poner_control(String(par_b[0]), par_b[1])
			_par[String(par_b[0])] = par_b[1]
	_sucio = true


## Parámetro avanzado «Tamaño del mapa = automático» (2/12): ancho y alto salen del número de salas, el lado mínimo y los planos de los puzles puestos a mano,
## con la misma cuenta que `generar_playtest_puzles.gd` (`Generador.tamano_para`). Solo tiene sentido con «Una página» y muros finos.
func _tamano_automatico() -> void:
	if String(_par.get("tamano", "")) != "auto" or String(_par["algoritmo"]) != "pagina" or String(_par.get("muros_interiores", "")) != "finos":
		return
	if not _plano.is_empty():
		return                         # 3/12: con el plano fijado el tamaño no se mueve (cambiaría la forma y el plano dejaría de cuadrar)
	var planos: Array = []
	var cat: Dictionary = Catalogo.todos()
	for sid in _puzles:
		var e: Dictionary = cat.get(String(_puzles[sid]), {})
		if not e.is_empty():
			planos.append(Vector2i(int(e["ancho"]), int(e["alto"])))
	var t: Vector2i = Generador.tamano_para(int(_par["n_salas"]), planos, int(_par["lado_min"]))
	if int(_par["ancho"]) != t.x or int(_par["alto"]) != t.y:
		_par["ancho"] = t.x
		_par["alto"] = t.y
		_poner_control("ancho", t.x)
		_poner_control("alto", t.y)


## Pone un valor en su control sin que el control vuelva a avisar del cambio.
func _poner_control(k: String, valor: Variant) -> void:
	var c: Control = _controles.get(k)
	if c == null or valor == null:
		return
	_cargando = true
	if c is OptionButton:
		for i in range((c as OptionButton).item_count):
			if String((c as OptionButton).get_item_metadata(i)) == String(valor):
				(c as OptionButton).select(i)
	elif c is SpinBox:
		(c as SpinBox).value = float(valor)
	elif c is CheckBox:
		(c as CheckBox).button_pressed = bool(valor)
	elif c is LineEdit:
		(c as LineEdit).text = String(valor)
	_cargando = false


## «Otra semilla» (F5). 3/12 (fase 1): con el plano FIJADO es «Otra tirada de contenido» (sube todas las `semillas`: el plano y los retoques se quedan);
## con el plano libre hace otro mapa y los retoques se llevan al plano nuevo (o van a «Retoques sin sitio»). Ya no pregunta: no se pierde nada.
func _otra_semilla() -> void:
	if not _plano.is_empty():
		_otra_tirada_contenido()
		return
	_hacer_otra_semilla()


func _hacer_otra_semilla() -> void:
	_par["semilla"] = randi() % 1000000
	_poner_control("semilla", _par["semilla"])
	_apartar_retoques_de_plano("Otra semilla")
	_sucio = true


## Con el plano fijado: otra tirada de TODO el contenido (cada grupo de `semillas` sube 1). El plano, lo puesto a mano y las salas fijadas no cambian.
func _otra_tirada_contenido() -> void:
	if not _es_v2():
		_decir("Este mapa es antiguo (un solo dado): para tirar el dado de todo el contenido con la forma bloqueada, pásalo antes a dados por etapa (aviso del panel derecho).")
		return
	var sem: Dictionary = (_par.get("semillas", {}) as Dictionary).duplicate()
	for et in ETAPAS_DADO:
		sem[String(et[0])] = int(sem.get(String(et[0]), 0)) + 1
	_par["semillas"] = sem
	_sucio = true
	_decir("⚄ Dado de todo el contenido: puzles, barreras, campamentos, cofres, enemigos, charcas y decorado vuelven a tirarse. La forma, lo puesto a mano y las salas fijadas se quedan.")


func _es_v2() -> bool:
	return int(_par.get("v", 1)) >= 2


# =====================================================================================================================
#  Fase 1 (3/12): candado del plano, dados por etapa, retoques sin sitio
# =====================================================================================================================

## Botón del candado (barra de abajo): fija el plano o, si ya lo está, pide soltarlo.
func _al_pulsar_candado() -> void:
	if _plano.is_empty():
		if _fijar_plano():
			_decir("Forma bloqueada: el plano ya no cambia. El dado de todo (F5) y los de etapa y sala vuelven a tirar solo el contenido.")
	else:
		_pedir_soltar()


## Fija el plano del mapa que se ve (lo que devuelve `foto_plano()`). false si no había nada que fijar.
func _fijar_plano() -> bool:
	if not _plano.is_empty():
		return false
	if _sucio:
		_regenerar()
	if _gen == null:
		return false
	var f: Dictionary = _gen.foto_plano()
	if f.is_empty():
		return false
	_plano = f
	_sucio = true
	_actualizar_candado()
	return true


## Lo llama cada retoque a mano ANTES de cambiar nada (pintar, poner, mover, enlazar, tocar una sala): el primero fija el plano solo, y `_decir` lo cuenta.
func _fijar_por_retoque() -> void:
	if _plano.is_empty() and _fijar_plano():
		_fijado_al_retocar = true


func _pedir_soltar() -> void:
	var cuantos: String = _texto_recuento()
	if cuantos == "":
		_soltar_plano()
		return
	var n: int = 0
	for v in _recuento_retoques().values():
		n += int(v)
	_pedir_perder("Desbloquear la forma",
		"Hay %d retoques (%s).\n\nAl desbloquear la forma no cambia nada todavía. Pero al cambiar la forma o la semilla, el mapa se rehace y se intentarán llevar al plano nuevo:\n· lo de cada sala (puzles a mano, tiradas, salas fijas o vacías, títulos) pasa a la sala que quede en el mismo sitio;\n· lo pintado, los enlaces y lo movido esperan en «Retoques sin sitio» (panel derecho) para volver a aplicarlo o quitarlo;\n· nada se borra sin que lo digas. Ctrl+Z lo deshace.\n\n¿Desbloquear la forma?" % [n, cuantos],
		_soltar_plano, Callable(), "Desbloquear")


func _soltar_plano() -> void:
	_plano = {}
	_sucio = true
	_actualizar_candado()
	_decir("Forma libre: los parámetros de forma y la semilla vuelven a cambiar el mapa. Los retoques se llevarán al plano nuevo cuando cambies algo.")


## El botón del candado, el de «Otra semilla», los dados, el aviso de mapa antiguo y los controles de forma, según el estado.
func _actualizar_candado() -> void:
	if _btn_candado == null:
		return
	var fijo: bool = not _plano.is_empty()
	_btn_candado.text = "■ Forma bloqueada" if fijo else "□ Forma libre"
	var caja: StyleBoxFlat = StyleBoxFlat.new()
	caja.bg_color = Color(0.62, 0.45, 0.12) if fijo else Color(0.25, 0.24, 0.23)
	caja.border_color = Color(0.95, 0.78, 0.3) if fijo else Color(0.5, 0.5, 0.5)
	caja.set_border_width_all(2)
	caja.set_corner_radius_all(4)
	caja.set_content_margin_all(5)
	for estilo in ["normal", "hover", "pressed", "focus"]:
		_btn_candado.add_theme_stylebox_override(estilo, caja)
	_btn_candado.tooltip_text = ("FORMA BLOQUEADA: las paredes, las salas y sus números ya no cambian (se guarda en el .txt al exportar).\nLos controles de forma están apagados. F5 es el dado de todo el CONTENIDO.\nPúlsalo para DESBLOQUEAR la forma (si hay retoques, te pregunta antes)." if fijo else
		"FORMA LIBRE: la forma sale de la semilla y de los parámetros de forma.\nPúlsalo para BLOQUEAR la forma tal como se ve. El primer retoque a mano (pintar, poner, mover, enlazar o tocar una sala) la bloquea solo.")
	_btn_semilla.text = "⚄ Todo el contenido (F5)" if fijo else "⚄ Todo: otro mapa (F5)"
	_btn_semilla.tooltip_text = ("DADO DE TODO: vuelve a tirar TODO el contenido (puzles, barreras, campamentos, cofres, enemigos, charcas y decorado) sin tocar la forma,\nlo puesto a mano ni las salas fijadas. Para una sola etapa, los dados de la pestaña Mapa; para una sala, el de su panel." if fijo else
		"DADO DE TODO, con la forma libre: otra semilla, es decir, genera otro mapa con los mismos parámetros. Los retoques de cada sala se llevan a la sala del mismo sitio;\nlos que no encajen esperan en «Retoques sin sitio».")
	# 3/12 (paso 1): un control está APAGADO si la forma está bloqueada (los de forma) o si una capa de más fuerza lo anula (la receta: `motivo_anulado`);
	# su ayuda empieza diciendo por qué y su etiqueta se ve en gris. Nunca queda activo un control que no hace nada.
	for k in _controles:
		var c: Control = _controles[k]
		var motivo: String = motivo_anulado(String(k))
		var por_forma: bool = _es_forma(String(k)) and fijo
		var apagado: bool = por_forma or motivo != ""
		if c is SpinBox:
			(c as SpinBox).editable = not apagado
		elif c is LineEdit:
			(c as LineEdit).editable = not apagado
		elif c is BaseButton:
			(c as BaseButton).disabled = apagado
		var delante: String = ("APAGADO: " + motivo + "\n\n") if motivo != "" else ""
		if por_forma:
			delante += AYUDA_PLANO_FIJADO
		c.tooltip_text = delante + String(_ayudas.get(k, ""))
		var et: Label = _etiquetas.get(k)
		if et != null:
			if motivo != "":
				et.add_theme_color_override("font_color", Color(0.55, 0.55, 0.53))
			else:
				et.remove_theme_color_override("font_color")
			et.tooltip_text = c.tooltip_text
	_actualizar_dados()


## 3/12 (paso 1): con receta, estos parámetros de la pestaña Mapa no los lee el motor: lo que hacían lo dicen las cajas y las uniones del recorrido.
const ANULADOS_RECETA: Dictionary = {
	"tesoro": "Con receta, el tesoro lo pone su caja «Tesoro» del recorrido.",
	"llave": "Con receta, la puerta con llave es la unión con cierre «Llave» (y su cofre va en la caja que elijas en «La abre»).",
	"barreras": "Con receta, los pasos cerrados son los cierres «Barrera» y «Precipicio» de las uniones del recorrido.",
	"b_braseros": "Con receta, cada barrera la abre el puzle que elijas en «La abre» de su unión.",
	"b_placa": "Con receta, cada barrera la abre el puzle que elijas en «La abre» de su unión.",
	"b_puente": "Con receta, las barreras son las uniones con cierre «Barrera» (puertas) del recorrido.",
	"b_precipicio": "Con receta, los precipicios son las uniones con cierre «Precipicio» del recorrido.",
	"salida_a": "Con receta, las salidas son las cajas «Salida» (y la de vuelta, «Vuelta a» en la caja «Inicio»).",
}


## Por qué un control no cuenta ahora ("" = sí cuenta). Lo usan `_actualizar_candado` (apagarlo con su ayuda) y la prueba.
func motivo_anulado(k: String) -> String:
	if String(_par.get("algoritmo", "")) != Generador.ALGORITMO_RECORRIDO:
		return ""
	if ANULADOS_RECETA.has(k):
		return String(ANULADOS_RECETA[k])
	if (k == "ancho" or k == "alto") and bool(_valor_par("tamano_auto")):
		return "Con «Tamaño automático» (sección RECORRIDO), el mapa mide lo que ocupe el recorrido: el ancho y el alto no se usan."
	return ""


## Los dados por etapa: debajo del título CONTENIDO de la pestaña «Mapa». Cada uno sube 1 la tirada de su grupo; el «0» (o clic derecho) la devuelve a 0.
func _fila_dados(lista: VBoxContainer) -> void:
	lista.add_child(_rotulo_pz("⚄ Dado de una sola etapa del contenido (la forma no cambia). El número es la tirada; «0» o clic derecho la devuelve a la de serie.", Color(0.75, 0.75, 0.75), 12))
	var rejilla: GridContainer = GridContainer.new()
	rejilla.columns = 2
	for et in ETAPAS_DADO:
		var grupo: String = String(et[0])
		var fila: HBoxContainer = HBoxContainer.new()
		fila.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var b: Button = _boton(fila, "", func() -> void: _tirar_etapa(grupo, false), "")
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.gui_input.connect(func(ev: InputEvent) -> void:
			if ev is InputEventMouseButton and (ev as InputEventMouseButton).button_index == MOUSE_BUTTON_RIGHT and (ev as InputEventMouseButton).pressed:
				_tirar_etapa(grupo, true))
		var cero: Button = _boton(fila, "0", func() -> void: _tirar_etapa(grupo, true), "")
		_dados[grupo] = [b, cero, String(et[1]), String(et[2])]
		rejilla.add_child(fila)
	lista.add_child(rejilla)


func _actualizar_dados() -> void:
	var v2: bool = _es_v2()
	var sem: Dictionary = _par.get("semillas", {}) if _par.get("semillas", {}) is Dictionary else {}
	for grupo in _dados:
		var d: Array = _dados[grupo]
		var n: int = int(sem.get(grupo, 0))
		(d[0] as Button).text = "⚄ %s · tirada %d" % [String(d[2]), n]
		(d[0] as Button).disabled = not v2
		(d[1] as Button).disabled = not v2 or n == 0
		var por_que: String = "" if v2 else "APAGADO: este mapa es antiguo (un solo dado para todo). Pásalo a dados por etapa con el aviso del panel derecho.\n\n"
		(d[0] as Button).tooltip_text = por_que + String(d[3]) + "\n\nClic: tirada siguiente (ahora la %d). Clic derecho: vuelve a la 0." % n
		(d[1] as Button).tooltip_text = por_que + "Vuelve la tirada de «%s» a la de serie (0)." % String(d[2])
	if _aviso_v != null:
		_aviso_v.visible = not v2


## Sube en 1 (o devuelve a 0) la tirada de un grupo de `semillas`.
func _tirar_etapa(grupo: String, a_cero: bool) -> void:
	if not _es_v2():
		_decir("Este mapa es antiguo (un solo dado): pásalo a dados por etapa (aviso del panel derecho) para tirar solo una parte.")
		return
	var sem: Dictionary = (_par.get("semillas", {}) as Dictionary).duplicate()
	var n: int = 0 if a_cero else int(sem.get(grupo, 0)) + 1
	if n == 0:
		sem.erase(grupo)
	else:
		sem[grupo] = n
	if sem.is_empty():
		_par.erase("semillas")
	else:
		_par["semillas"] = sem
	_sucio = true
	_decir(("«%s»: tirada %d." % [grupo, n]) if n > 0 else ("«%s»: de vuelta a la tirada de serie." % grupo))


## Aviso de mapa antiguo → «Pasar a dados por etapa», con confirmación.
func _pedir_v2() -> void:
	_pedir_perder("Pasar a dados por etapa",
		"Este mapa usa un solo dado para todo el contenido: cambiar las charcas recoloca los enemigos, y no se puede volver a tirar una sola parte.\n\nCon dados por etapa, cada parte (puzles, barreras, campamentos, cofres, enemigos, charcas y decorado) y cada sala tiene el suyo.\n\nOJO: al pasar, el reparto del contenido CAMBIA UNA VEZ (otros enemigos, puzles repartidos solos, jarrones…). La forma y lo puesto a mano se quedan.\nSe puede deshacer con Ctrl+Z.\n\n¿Pasar a dados por etapa?",
		func() -> void:
			_par["v"] = 2
			_sucio = true
			_decir("Mapa pasado a dados por etapa: el contenido se ha repartido de nuevo una vez. Ya puedes usar los dados y las acciones de sala."),
		Callable(), "Pasar")


# --- retoques sin sitio (3/12) ---

## La lista de retoques que esperan sitio (vive en `_par`, así entra en deshacer y viaja en el .txt). Cada uno: {tipo, sala (los de una sala), valor, motivo}.
## Tipos: casillas · enlaces · movidos (los de un plano anterior, en bloque) · movido · anadido · aparicion (los que devuelve el generador) · puzle · tirada · fija ·
## vacia · titulo (los de una sala que no ha encontrado pareja en el plano nuevo). Todo en tipos de JSON (las casillas, «x,y»).
func _sin_sitio() -> Array:
	var l: Variant = _par.get(CLAVE_SIN_SITIO, [])
	return l if l is Array else []


func _poner_sin_sitio(l: Array) -> void:
	if l.is_empty():
		_par.erase(CLAVE_SIN_SITIO)
	else:
		_par[CLAVE_SIN_SITIO] = l


static func _xy(c: Vector2i) -> String:
	return "%d,%d" % [c.x, c.y]


static func _de_xy(t: String) -> Vector2i:
	var p: PackedStringArray = t.split(",")
	return Vector2i(p[0].to_int(), p[1].to_int()) if p.size() == 2 else Vector2i(-1, -1)


## Las salas con algo propio: tirada distinta de 0, fijadas o vacías.
func _ids_con_estado() -> Array:
	var ids: Array = []
	for k in (_par.get("tiradas", {}) as Dictionary):
		if int(_par["tiradas"][k]) != 0 and not ids.has(int(k)):
			ids.append(int(k))
	for k in (_par.get("salas_fijas", {}) as Dictionary):
		if not ids.has(int(k)):
			ids.append(int(k))
	for k in (_par.get("salas_vacias", []) as Array):
		if not ids.has(int(k)):
			ids.append(int(k))
	return ids


## La forma va a cambiar (otra semilla, o un parámetro de forma con el plano libre): lo que va por CASILLA (lo pintado, lo movido) y los enlaces de puertas
## no significan nada en el plano nuevo: esperan en «Retoques sin sitio» para volver a aplicarlos o quitarlos. Lo de cada SALA se lleva después
## (`_llevar_retoques`), y lo añadido a mano se queda (el generador lo pone en la casilla válida más cercana).
func _apartar_retoques_de_plano(por_que: String) -> void:
	var sin: Array = _sin_sitio().duplicate(true)
	var n: int = 0
	if not _retoques.is_empty():
		var v: Dictionary = {}
		for c in _retoques:
			v[_xy(c)] = String(_retoques[c])
		sin.append({"tipo": "casillas", "valor": v, "motivo": "pintadas sobre el plano anterior"})
		n += 1
		_retoques.clear()
	if not _enlaces.is_empty():
		sin.append({"tipo": "enlaces", "valor": _enlaces.duplicate(), "motivo": "las puertas y los activadores del plano nuevo pueden ser otros"})
		n += 1
		_enlaces.clear()
	if not _movidos.is_empty():
		var vm: Dictionary = {}
		for de in _movidos:
			vm[_xy(de)] = _xy(_movidos[de])
		sin.append({"tipo": "movidos", "valor": vm, "motivo": "movidos en el plano anterior"})
		n += 1
		_movidos.clear()
	_poner_sin_sitio(sin)
	_reanclar_pendiente = true
	if n > 0:
		_decir("%s: el mapa se rehace. Lo pintado, los enlaces y lo movido esperan en «Retoques sin sitio» (panel derecho); lo de cada sala se lleva a la sala del mismo sitio." % por_que)


## Tras regenerar con otra forma: empareja las salas de antes con las de ahora (`reanclar`, por posición) y lleva a su sala nueva los retoques de cada sala.
## Los que no tienen pareja van a «Retoques sin sitio». true si algo ha cambiado (y hay que volver a generar con los retoques ya en su sitio).
func _llevar_retoques(viejas: Array) -> bool:
	return _llevar_retoques_con(Generador.reanclar(viejas, _mapa["salas"])["pares"])


## 3/12 (fase 2): lo mismo con las parejas ya hechas (sala de antes → sala de ahora). Con receta, la sala i es el nodo i: al borrar o reordenar nodos, las
## parejas salen de los ids de los nodos (`EditorRecorrido.pares_entre`), no de la posición.
func _llevar_retoques_con(pares: Dictionary) -> bool:
	var antes: String = var_to_str([_puzles, _par.get("tiradas"), _par.get("salas_fijas"), _par.get("salas_vacias"), _par.get("titulos_claros"), _apariciones, _sin_sitio()])
	var sin: Array = _sin_sitio().duplicate(true)
	var motivo: String = "en el plano nuevo no hay ninguna sala donde estaba la sala %d"
	# Puzles puestos a mano (sala → plantilla).
	var pz: Dictionary = {}
	for sid in _puzles:
		if pares.has(int(sid)):
			pz[int(pares[int(sid)])] = _puzles[sid]
		else:
			sin.append({"tipo": "puzle", "sala": int(sid), "valor": String(_puzles[sid]), "motivo": motivo % int(sid)})
	_puzles = pz
	# Tiradas y salas fijadas («id» → valor).
	for par_t in [["tiradas", "tirada"], ["salas_fijas", "fija"]]:
		var d: Variant = _par.get(String(par_t[0]), {})
		if not d is Dictionary or (d as Dictionary).is_empty():
			continue
		var nuevo: Dictionary = {}
		for k in d:
			if pares.has(int(k)):
				nuevo[str(int(pares[int(k)]))] = d[k]
			else:
				sin.append({"tipo": String(par_t[1]), "sala": int(k), "valor": d[k], "motivo": motivo % int(k)})
		if nuevo.is_empty():
			_par.erase(String(par_t[0]))
		else:
			_par[String(par_t[0])] = nuevo
	# Salas vacías.
	var vac: Variant = _par.get("salas_vacias", [])
	if vac is Array and not (vac as Array).is_empty():
		var nv: Array = []
		for x in vac:
			if pares.has(int(x)):
				nv.append(int(pares[int(x)]))
			else:
				sin.append({"tipo": "vacia", "sala": int(x), "valor": true, "motivo": motivo % int(x)})
		if nv.is_empty():
			_par.erase("salas_vacias")
		else:
			_par["salas_vacias"] = nv
	# Títulos de claros («3=El arroyo;5=Los tres fuegos»).
	var tit: String = String(_par.get("titulos_claros", ""))
	if tit.strip_edges() != "":
		var partes: PackedStringArray = PackedStringArray()
		for trozo in tit.split(";", false):
			var kv: PackedStringArray = trozo.split("=", true, 1)
			if kv.size() == 2 and kv[0].strip_edges().is_valid_int():
				var id_t: int = kv[0].strip_edges().to_int()
				if pares.has(id_t):
					partes.append("%d=%s" % [int(pares[id_t]), kv[1].strip_edges()])
				else:
					sin.append({"tipo": "titulo", "sala": id_t, "valor": kv[1].strip_edges(), "motivo": motivo % id_t})
			else:
				partes.append(trozo)
		_par["titulos_claros"] = ";".join(partes)
		_poner_control("titulos_claros", _par["titulos_claros"])
	# Cofres que aparecen al resolver el puzle de una sala (`pz<sala>`).
	for ap in _apariciones:
		var quedan: Array = []
		for e in ap["enemigos"]:
			var t: String = String(e)
			if not t.begins_with("pz"):
				quedan.append(t)
			elif pares.has(t.substr(2).to_int()):
				quedan.append("pz%d" % int(pares[t.substr(2).to_int()]))
			else:
				sin.append({"tipo": "aparicion", "valor": {"cofre": String(ap["cofre"]), "extremo": t}, "motivo": motivo % t.substr(2).to_int()})
		ap["enemigos"] = quedan
	_apariciones = _apariciones.filter(func(ap: Dictionary) -> bool: return not (ap["enemigos"] as Array).is_empty())
	_poner_sin_sitio(sin)
	if _sala_sel >= 0:
		_sala_sel = int(pares.get(_sala_sel, -1))
	return antes != var_to_str([_puzles, _par.get("tiradas"), _par.get("salas_fijas"), _par.get("salas_vacias"), _par.get("titulos_claros"), _apariciones, _sin_sitio()])


## Tras regenerar: lo que el generador no ha podido colocar (`huerfanos`: movidos y cofres enlazados) y lo añadido a mano que no ha encontrado casilla pasan a
## «Retoques sin sitio» en vez de perderse (la herramienta se queda con lo que de verdad se hizo). Los puzles a mano que no caben NO se copian: siguen pedidos
## y la lista los enseña aparte (`_puzles_sin_sitio`).
func _recoger_huerfanos(anadidos_pedidos: Array) -> void:
	var sin: Array = _sin_sitio().duplicate(true)
	var vistos: Dictionary = {}
	for h in sin:
		vistos[var_to_str([h.get("tipo"), h.get("valor")])] = true
	var nuevos: Array = []
	for h in _mapa.get("huerfanos", []):
		var e: Dictionary = {}
		match String(h["tipo"]):
			"movido":
				var a: Variant = h.get("a", Vector2i(-1, -1))
				e = {"tipo": "movido", "valor": {"de": String(h["clave"]), "a": _xy(a) if a is Vector2i else String(a)}, "motivo": String(h.get("motivo", ""))}
			"aparicion":
				e = {"tipo": "aparicion", "valor": {"cofre": String(h["clave"]), "extremo": String(h.get("extremo", ""))}, "motivo": String(h.get("motivo", ""))}
		if not e.is_empty():
			nuevos.append(e)
	var indices: Variant = _gen.get("_indice_hecho") if _gen != null else null
	if indices is Array:
		for i in range(mini((indices as Array).size(), anadidos_pedidos.size())):
			if int(indices[i]) < 0:
				var a2: Dictionary = (anadidos_pedidos[i] as Dictionary).duplicate()
				a2["c"] = _xy(a2["c"])
				nuevos.append({"tipo": "anadido", "valor": a2, "motivo": "no hay ninguna casilla válida cerca de donde estaba"})
	for e in nuevos:
		var clave: String = var_to_str([e["tipo"], e["valor"]])
		if not vistos.has(clave):
			vistos[clave] = true
			sin.append(e)
	_poner_sin_sitio(sin)


## Los puzles puestos a mano (o de una sala fijada) que el generador no ha podido poner: siguen pedidos; se enseñan con los retoques sin sitio.
func _puzles_sin_sitio() -> Array:
	var res: Array = []
	if _mapa.is_empty():
		return res
	for h in _mapa.get("huerfanos", []):
		if String(h["tipo"]) == "puzle":
			res.append({"tipo": "puzle_pedido", "sala": String(h["clave"]).to_int(), "valor": String(h.get("puzle", "")), "motivo": String(h.get("motivo", ""))})
	return res


func _titulo_puzle(cid: String) -> String:
	var cat: Dictionary = Catalogo.todos()
	if cat.has(cid):
		return String(cat[cid]["titulo"])
	if cid == Generador.CAMPAMENTO:
		return Generador.CAMPAMENTO_TITULO
	if Generador.JEFES.has(cid):
		return String(Generador.JEFES[cid]["titulo"])
	return cid


## Un retoque sin sitio, dicho para leerlo.
func _desc_sin_sitio(h: Dictionary) -> String:
	var v: Variant = h.get("valor")
	var sala: int = int(h.get("sala", -1))
	var t: String = ""
	match String(h["tipo"]):
		"casillas":
			t = _pl((v as Dictionary).size(), "casilla pintada a mano", "casillas pintadas a mano")
		"enlaces":
			t = _pl((v as Dictionary).size(), "enlace de puerta o puente cambiado a mano", "enlaces de puertas o puentes cambiados a mano")
		"movidos":
			t = _pl((v as Dictionary).size(), "objeto movido a mano", "objetos movidos a mano")
		"movido":
			var de: Vector2i = _de_xy(String(v["de"]))
			var a: Vector2i = _de_xy(String(v["a"]))
			t = "Lo movido de (%d, %d) a (%d, %d)" % [de.x, de.y, a.x, a.y]
		"anadido":
			var c: Vector2i = _de_xy(String(v["c"]))
			var nombre: String = String(v["tipo"])
			if String(v["que"]) == "enemigo" and Generador.ENEMIGOS.has(nombre):
				nombre = String(Generador.ENEMIGOS[nombre]["titulo"])
			elif String(v["que"]) == "cofre" and Generador.COFRES.has(nombre):
				nombre = "cofre " + String(Generador.COFRES[nombre]["titulo"]).to_lower()
			elif String(v["que"]) == "salida":
				nombre = "salida a " + nombre
			t = "%s añadido a mano en (%d, %d)" % [_mayus(nombre), c.x, c.y]
		"aparicion":
			var ex: String = String(v.get("extremo", ""))
			t = "Cofre «%s» que aparecía %s" % [String(v["cofre"]), ("al resolver el puzle de la sala " + ex.substr(2)) if ex.begins_with("pz") else ("al caer un enemigo" if ex != "" else "al caer sus enemigos")]
		"puzle", "puzle_pedido":
			t = "Puzle «%s» de la sala %d" % [_titulo_puzle(String(v)), sala]
		"tirada":
			t = "Tirada %d de la sala %d" % [int(v), sala]
		"fija":
			t = "Sala %d fijada (su contenido congelado)" % sala
		"vacia":
			t = "Sala %d dejada vacía" % sala
		"titulo":
			t = "Título «%s» de la sala %d" % [String(v), sala]
		_:
			t = String(h["tipo"])
	return t + ("\n   " + String(h.get("motivo", "")) if String(h.get("motivo", "")) != "" else "")


func _quitar_sin_sitio(i: int) -> void:
	var sin: Array = _sin_sitio().duplicate(true)
	if i < 0 or i >= sin.size():
		return
	var desc: String = _desc_sin_sitio(sin[i]).split("\n")[0]
	sin.remove_at(i)
	_poner_sin_sitio(sin)
	_sucio = true
	_decir("Quitado de la lista: %s." % desc)


## «Volver a aplicar» (lo que va por casilla o por id) o «Llevar a la sala…» (lo de una sala): el retoque vuelve a su sitio y sale de la lista.
func _recolocar_sin_sitio(i: int, sala: int = -1) -> void:
	var sin: Array = _sin_sitio().duplicate(true)
	if i < 0 or i >= sin.size():
		return
	_fijar_por_retoque()
	var h: Dictionary = sin[i]
	var v: Variant = h.get("valor")
	match String(h["tipo"]):
		"casillas":
			for k in v:
				_retoques[_de_xy(String(k))] = String(v[k])
		"enlaces":
			for k in v:
				_enlaces[String(k)] = String(v[k])
		"movidos":
			for k in v:
				_movidos[_de_xy(String(k))] = _de_xy(String(v[k]))
		"movido":
			_movidos[_de_xy(String(v["de"]))] = _de_xy(String(v["a"]))
		"anadido":
			var a: Dictionary = (v as Dictionary).duplicate()
			a["c"] = _de_xy(String(a["c"]))
			_anadidos.append(a)
		"puzle":
			_puzles[sala] = String(v)
		"tirada":
			var tir: Dictionary = (_par.get("tiradas", {}) as Dictionary).duplicate()
			tir[str(sala)] = int(v)
			_par["tiradas"] = tir
		"fija":
			var fij: Dictionary = (_par.get("salas_fijas", {}) as Dictionary).duplicate()
			fij[str(sala)] = v
			_par["salas_fijas"] = fij
		"vacia":
			var vac: Array = (_par.get("salas_vacias", []) as Array).duplicate()
			if not vac.has(sala):
				vac.append(sala)
			_par["salas_vacias"] = vac
		"titulo":
			_par["titulos_claros"] = (String(_par.get("titulos_claros", "")) + ";%d=%s" % [sala, String(v)]).trim_prefix(";")
			_poner_control("titulos_claros", _par["titulos_claros"])
		_:
			return
	sin.remove_at(i)
	_poner_sin_sitio(sin)
	_sucio = true
	_decir(("Llevado a la sala %d. Si no encaja, volverá a esta lista." % sala) if sala >= 0 else "Vuelto a aplicar. Si algo no encaja, volverá a esta lista o lo dirá el aviso amarillo.")


## Un puzle pedido que no cabe: quitarlo de su sala o llevarlo a otra.
func _mover_puzle_pedido(de: int, a: int) -> void:
	_fijar_por_retoque()
	if _puzles.has(de):
		var cid: String = String(_puzles[de])
		_puzles.erase(de)
		if a >= 0:
			_puzles[a] = cid
	else:
		var fij: Dictionary = (_par.get("salas_fijas", {}) as Dictionary).duplicate()
		if fij.get(str(de)) is Dictionary:
			var f: Dictionary = (fij[str(de)] as Dictionary).duplicate()
			var cid2: String = String(f.get("puzle", ""))
			f.erase("puzle")
			fij[str(de)] = f
			_par["salas_fijas"] = fij
			if a >= 0 and cid2 != "":
				_puzles[a] = cid2
	_sucio = true
	_decir(("Puzle llevado de la sala %d a la sala %d." % [de, a]) if a >= 0 else "Puzle quitado de la sala %d." % de)


## La lista «Retoques sin sitio (N)» del panel derecho (oculta si no hay ninguno).
func _refrescar_sin_sitio() -> void:
	if _panel_sin_sitio == null:
		return
	_vaciar(_panel_sin_sitio)
	var sin: Array = _sin_sitio()
	var pedidos: Array = _puzles_sin_sitio()
	var n: int = sin.size() + pedidos.size()
	_panel_sin_sitio.visible = n > 0
	if n == 0:
		return
	var tit: Label = _rotulo_pz("RETOQUES SIN SITIO (%d)" % n, Color(1.0, 0.6, 0.4), 14)
	tit.tooltip_text = "Retoques que no encajan en el mapa que ves (cambió la forma, o ya no hay nada en su casilla). No se borran solos:\nquítalos, vuelve a aplicarlos o llévalos a otra sala. Se guardan con el mapa al exportar."
	tit.mouse_filter = Control.MOUSE_FILTER_PASS
	_panel_sin_sitio.add_child(tit)
	var lista: VBoxContainer = VBoxContainer.new()
	var marco: ScrollContainer = ScrollContainer.new()
	marco.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	marco.custom_minimum_size = Vector2(0, mini(220, 58 * n))
	marco.add_child(lista)
	lista.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_panel_sin_sitio.add_child(marco)
	var de_sala: Array[String] = ["puzle", "tirada", "fija", "vacia", "titulo"]
	for i in range(sin.size() + pedidos.size()):
		var h: Dictionary = sin[i] if i < sin.size() else pedidos[i - sin.size()]
		var tipo: String = String(h["tipo"])
		var fila: HBoxContainer = HBoxContainer.new()
		var t: Label = _rotulo_pz(_desc_sin_sitio(h), Color(0.92, 0.92, 0.92), 12)
		t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		fila.add_child(t)
		if tipo == "puzle_pedido":
			var sid: int = int(h["sala"])
			var llevar: OptionButton = _desplegable_salas("Llevar a la sala…")
			llevar.tooltip_text = "Pide este puzle en otra sala corriente (y lo quita de la sala %d)." % sid
			llevar.item_selected.connect(func(k: int) -> void: _mover_puzle_pedido(sid, int(llevar.get_item_metadata(k))))
			fila.add_child(llevar)
			_boton(fila, "Quitar", func() -> void: _mover_puzle_pedido(sid, -1), "Deja de pedir este puzle en la sala %d." % sid)
		else:
			var idx: int = i
			if de_sala.has(tipo):
				var llevar2: OptionButton = _desplegable_salas("Llevar a la sala…")
				if tipo != "puzle":
					# (tiradas, fijas, vacías y títulos valen en cualquier sala, también en las que tienen papel)
					llevar2.clear()
					llevar2.add_item("Llevar a la sala…")
					llevar2.set_item_metadata(0, -1)
					for s in _mapa["salas"]:
						llevar2.add_item(_nombre_sala(s))
						llevar2.set_item_metadata(llevar2.item_count - 1, int(s["id"]))
				llevar2.tooltip_text = "Pone este retoque en la sala elegida del mapa que ves (el número es el que lleva pintado)."
				llevar2.item_selected.connect(func(k: int) -> void:
					if int(llevar2.get_item_metadata(k)) >= 0:
						_recolocar_sin_sitio(idx, int(llevar2.get_item_metadata(k))))
				fila.add_child(llevar2)
			elif tipo != "aparicion":
				_boton(fila, "Volver a aplicar", func() -> void: _recolocar_sin_sitio(idx), "Lo vuelve a poner tal cual en este mapa (en las mismas casillas o con los mismos ids).\nSi no encaja, el aviso amarillo lo dice o vuelve a esta lista.")
			_boton(fila, "Quitar", func() -> void: _quitar_sin_sitio(idx), "Lo borra de la lista (Ctrl+Z lo recupera).")
		lista.add_child(fila)


# --- la sala elegida (3/12) ---

func _sala_por_id(id: int) -> Dictionary:
	if _mapa.is_empty():
		return {}
	for s in _mapa["salas"]:
		if int(s["id"]) == id:
			return s
	return {}


## El candado, el rayado y el punto de cada sala, y la sala elegida, para la vista.
func _actualizar_estado_salas() -> void:
	var est: Dictionary = {}
	var tir: Dictionary = _par.get("tiradas", {}) if _par.get("tiradas", {}) is Dictionary else {}
	var fij: Dictionary = _par.get("salas_fijas", {}) if _par.get("salas_fijas", {}) is Dictionary else {}
	var vac: Array = _par.get("salas_vacias", []) if _par.get("salas_vacias", []) is Array else []
	for id in _ids_con_estado():
		est[int(id)] = {"fija": fij.has(str(id)), "vacia": vac.has(id) or vac.has(float(id)), "tirada": int(tir.get(str(id), 0))}
	if _vista != null:
		_vista.estado_salas = est
		_vista.sala_sel = _sala_sel
		_vista.queue_redraw()


func _al_clicar_sala(c: Vector2i) -> void:
	if _sucio:
		_regenerar()
	if _gen == null:
		return
	_sala_sel = _gen.sala_en(c)
	_refrescar_sala()
	_actualizar_estado_salas()
	if _sala_sel >= 0:
		_decir("Sala %d elegida: sus acciones están en el panel derecho (o con clic derecho sobre ella)." % _sala_sel)
	else:
		_decir("Ahí no hay ninguna sala (es pasillo o pared).")


## Clic derecho sin arrastrar: elige la sala y abre su menú, con las mismas acciones que el panel.
func _al_menu_sala(c: Vector2i, pos: Vector2) -> void:
	if _sucio:
		_regenerar()
	if _gen == null:
		return
	var id: int = _gen.sala_en(c)
	if id < 0:
		return
	_sala_sel = id
	_menu_sala_id = id
	_refrescar_sala()
	_actualizar_estado_salas()
	_llenar_menu_sala(id)
	_menu_sala.popup(Rect2i(Vector2i(pos), Vector2i.ZERO))


## Lo que hay en la sala y qué se puede hacer con ella: {papel, puzle, a_mano, tirada, fija, vacia, puede_puzle}.
func _info_sala(id: int) -> Dictionary:
	var s: Dictionary = _sala_por_id(id)
	var rol: String = String(s.get("rol", ""))
	var tir: Dictionary = _par.get("tiradas", {}) if _par.get("tiradas", {}) is Dictionary else {}
	var vac: Array = _par.get("salas_vacias", []) if _par.get("salas_vacias", []) is Array else []
	return {"papel": String(ROLES[rol][0]) if ROLES.has(rol) else "sala corriente", "rol": rol, "puzle": String((_mapa["puzles"] as Dictionary).get(id, "")),
		"a_mano": _puzles.has(id), "tirada": int(tir.get(str(id), 0)), "fija": (_par.get("salas_fijas", {}) as Dictionary).has(str(id)),
		"vacia": vac.has(id) or vac.has(float(id)), "puede_puzle": ["", "puzle", "grande", "campamento", "jefe"].has(rol)}


func _llenar_menu_sala(id: int) -> void:
	var info: Dictionary = _info_sala(id)
	var v2: bool = _es_v2()
	var no_v2: String = "Apagado: este mapa es antiguo (un solo dado). Pásalo a dados por etapa con el aviso del panel derecho."
	_menu_sala.clear()
	_menu_sala.add_separator("Sala %d · %s" % [id, String(info["papel"])])
	_menu_sala.add_item("⚄ Dado de la sala (tirada %d)" % int(info["tirada"]), 1)
	_menu_sala.set_item_tooltip(_menu_sala.item_count - 1, no_v2 if not v2 else "Vuelve a tirar los enemigos, la charca, los braseros y los jarrones de ESTA sala (si es de puzle repartido solo, también su puzle).\nLas demás salas no cambian.")
	_menu_sala.set_item_disabled(_menu_sala.item_count - 1, not v2)
	if int(info["tirada"]) != 0:
		_menu_sala.add_item("Volver a la tirada 0", 2)
		_menu_sala.set_item_disabled(_menu_sala.item_count - 1, not v2)
	_menu_sala.add_submenu_node_item("Otro puzle", _menu_otro, 100)
	_menu_sala.set_item_disabled(_menu_sala.item_count - 1, not bool(info["puede_puzle"]))
	_menu_sala.set_item_tooltip(_menu_sala.item_count - 1, "Elige otra plantilla del catálogo que quepa en esta sala (se pone a mano)." if bool(info["puede_puzle"]) else "Esta sala tiene un papel propio (%s): no lleva puzle." % String(info["papel"]))
	if Catalogo.todos().has(String(info["puzle"])):
		_menu_sala.add_item("Quitar puzle", 3)
		_menu_sala.add_item("Abrir en el editor de plantillas", 7)          # 3/12 (fase 3)
		_menu_sala.set_item_tooltip(_menu_sala.item_count - 1, "Abre «%s» en el editor de plantillas." % String(info["puzle"]))
	_menu_sala.add_item("Volver a llenar" if bool(info["vacia"]) else "Dejar vacía", 4)
	_menu_sala.set_item_disabled(_menu_sala.item_count - 1, not v2)
	_menu_sala.add_item("Soltar sala" if bool(info["fija"]) else "Fijar sala", 5)
	_menu_sala.set_item_disabled(_menu_sala.item_count - 1, not v2)
	_menu_sala.add_item("Jugar desde aquí", 6)
	_menu_sala.set_item_tooltip(_menu_sala.item_count - 1, "Abre el juego con la jugadora en la entrada de esta sala, con una copia temporal del nivel (no toca el nivel exportado).")


func _al_elegir_menu_sala(i: int) -> void:
	var info: Dictionary = _info_sala(_menu_sala_id)
	match i:
		1:
			_accion_sala(_menu_sala_id, "tirada")
		2:
			_accion_sala(_menu_sala_id, "tirada_0")
		3:
			_accion_sala(_menu_sala_id, "quitar_puzle")
		4:
			_accion_sala(_menu_sala_id, "llenar" if bool(info["vacia"]) else "vaciar")
		5:
			_accion_sala(_menu_sala_id, "soltar" if bool(info["fija"]) else "fijar")
		6:
			_jugar_desde(_menu_sala_id)
		7:
			_editar_plantilla(String(info["puzle"]))


## «Otro puzle»: las plantillas que caben en la sala (`alternativas_para`, en su orden de preferencia), sin las que ya usan otras salas.
func _llenar_otro_puzle(menu: PopupMenu, id: int) -> void:
	menu.clear()
	if _sucio:
		_regenerar()
	if _gen == null or id < 0:
		return
	# 3/12 (fase 3): `alternativas_detalle` (las que caben, en el orden en que la sala las prefiere); las tres primeras libres llevan su dibujo, y las que usa
	# otra sala salen al final, apagadas, diciendo cuál.
	var actual: String = String((_mapa["puzles"] as Dictionary).get(id, ""))
	var cat: Dictionary = Catalogo.todos()
	var n_dibujo: int = 0
	var usadas: Array = []
	for d in _alternativas(id):
		if not cat.has(String(d["id"])):
			continue
		if int(d["usada_en"]) >= 0:
			usadas.append(d)
			continue
		menu.add_item(_texto_alternativa(d, String(d["id"]) == actual))
		var i: int = menu.item_count - 1
		menu.set_item_metadata(i, String(d["id"]))
		menu.set_item_tooltip(i, _ayuda_alternativa(d))
		menu.set_item_disabled(i, String(d["id"]) == actual)
		if n_dibujo < 3:
			menu.set_item_icon(i, EditorPlantilla.miniatura(cat[String(d["id"])], bool(d["espejo"]), 40))
			n_dibujo += 1
	for d in usadas:
		menu.add_item("%s   (la usa la sala %d)" % [_texto_alternativa(d, false), int(d["usada_en"])])
		menu.set_item_metadata(menu.item_count - 1, "")
		menu.set_item_tooltip(menu.item_count - 1, _ayuda_alternativa(d) + "\nLo usa la sala %d: un puzle no se repite en el nivel. Quítalo de allí primero si lo quieres aquí." % int(d["usada_en"]))
		menu.set_item_disabled(menu.item_count - 1, true)
	if menu.item_count == 0:
		menu.add_item("(ningún otro puzle cabe en esta sala con estas runas)")
		menu.set_item_disabled(0, true)


## 3/12 (fase 3): las plantillas que se pueden poner en la sala `id` (`alternativas_detalle`), guardadas mientras el mapa sea el mismo (probarlas tarda).
func _alternativas(id: int) -> Array:
	if _gen == null or id < 0:
		return []
	if int(_alt_cache[0]) != id or _alt_cache[1] != _gen:
		_alt_cache = [id, _gen, _gen.alternativas_detalle(id)]
	return _alt_cache[2]


## Las tres que se ofrecen con su dibujo: las tres primeras de `alternativas_para` (las que no usa otra sala), con su detalle.
func _tres_alternativas(id: int) -> Array:
	var res: Array = []
	for d in _alternativas(id):
		if int(d["usada_en"]) < 0 and res.size() < 3:
			res.append(d)
	return res


func _texto_alternativa(d: Dictionary, actual: bool) -> String:
	return "%s %s · %s%s%s" % [String(Catalogo.MARCA_VALIDACION.get(String(d["validacion"]), "○")), String(d["titulo"]),
		("dificultad %d" % int(d["dificultad"])) if int(d["dificultad"]) > 0 else "sin dificultad", " · ↔" if bool(d["espejo"]) else "", "   (la de ahora)" if actual else ""]


func _ayuda_alternativa(d: Dictionary) -> String:
	var nec: String = String(d["necesita_dicho"])
	return "%s · %d × %d casillas · tipo %s · %s\nNecesita: %s · Playtest: %s%s" % [String(d["id"]), int(d["tam"][0]), int(d["tam"][1]), String(d["tipo"]),
		("dificultad %d" % int(d["dificultad"])) if int(d["dificultad"]) > 0 else "sin dificultad", nec if nec != "" else "ninguna runa (empujar)", String(d["validacion"]),
		"\nEn esta sala iría REFLEJADA (este ↔ oeste)." if bool(d["espejo"]) else ""]


## Las acciones de una sala (panel o menú): tirada, tirada_0, puzle (dato = plantilla), quitar_puzle, vaciar, llenar, fijar, soltar. Tocar una sala es un retoque:
## el primero fija el plano.
func _accion_sala(id: int, accion: String, dato: String = "") -> void:
	if id < 0:
		return
	if ["tirada", "tirada_0", "vaciar", "llenar", "fijar", "soltar", "espejo"].has(accion) and not _es_v2():
		_decir("Este mapa es antiguo (un solo dado): pásalo a dados por etapa (aviso del panel derecho) para usar las acciones de sala.")
		return
	_fijar_por_retoque()
	if _sucio:
		_regenerar()
	var tir: Dictionary = (_par.get("tiradas", {}) as Dictionary).duplicate()
	var fij: Dictionary = (_par.get("salas_fijas", {}) as Dictionary).duplicate()
	var vac: Array = (_par.get("salas_vacias", []) as Array).duplicate()
	var dicho: String = ""
	match accion:
		"tirada":
			tir[str(id)] = int(tir.get(str(id), 0)) + 1
			dicho = "Sala %d: tirada %d (otros enemigos, charca y decorado; el resto del mapa no cambia)." % [id, int(tir[str(id)])]
			if fij.has(str(id)):
				dicho += " OJO: la sala está fijada; la tirada no se nota hasta que la sueltes."
		"tirada_0":
			tir.erase(str(id))
			dicho = "Sala %d: de vuelta a su tirada de serie." % id
		"puzle":
			_puzles[id] = dato
			if fij.get(str(id)) is Dictionary:
				var f: Dictionary = (fij[str(id)] as Dictionary).duplicate()
				f.erase("puzle")                 # la plantilla elegida a mano manda sobre la congelada
				fij[str(id)] = f
			dicho = "Sala %d: puzle «%s» puesto a mano. Las demás salas no usarán ese puzle." % [id, _titulo_puzle(dato)]
		"quitar_puzle":
			if _puzles.has(id):
				_puzles.erase(id)
				dicho = "Sala %d: quitado el puzle puesto a mano (el reparto automático puede ponerle otro: «Dejar vacía» para que no)." % id
			elif _gen != null:
				# Uno repartido solo: la sala se fija SIN plantilla, para que el reparto no le ponga otra (lo dice la ayuda).
				var f2: Dictionary = _gen.fijar_sala(id)
				f2.erase("puzle")
				fij[str(id)] = f2
				dicho = "Sala %d: quitado su puzle; la sala queda FIJADA sin puzle para que el reparto no le ponga otro (otra sala corriente puede recibirlo; baja «Puzles repartidos solos» si no lo quieres)." % id
		"vaciar":
			if not vac.has(id):
				vac.append(id)
			dicho = "Sala %d vacía: sin puzle automático, enemigos, charca, braseros ni jarrones (ni campamento, jefe o activador automáticos). Lo puesto a mano se queda." % id
		"llenar":
			vac.erase(id)
			vac.erase(float(id))
			dicho = "Sala %d: vuelve a llenarse como las demás." % id
		"fijar":
			if _gen != null:
				fij[str(id)] = _gen.fijar_sala(id)
				dicho = "Sala %d FIJADA: su contenido ya no cambia con las tiradas globales ni con los dados (candado dorado en el mapa)." % id
		"soltar":
			fij.erase(str(id))
			dicho = "Sala %d suelta: vuelve a cambiar con las tiradas." % id
		"espejo":
			# 3/12 (fase 3): dato = auto | si | no → `espejos[str(id)]` (sin la clave = lo decide el generador).
			var esp: Dictionary = (_par.get("espejos", {}) as Dictionary).duplicate() if _par.get("espejos", {}) is Dictionary else {}
			if dato == "si" or dato == "no":
				esp[str(id)] = dato == "si"
			else:
				esp.erase(str(id))
			if esp.is_empty():
				_par.erase("espejos")
			else:
				_par["espejos"] = esp
			dicho = "Sala %d: %s." % [id, {"si": "su puzle va REFLEJADO (este ↔ oeste)", "no": "su puzle va SIN reflejar"}.get(dato, "el generador decide si su puzle va reflejado")]
	for par_k in [["tiradas", tir], ["salas_fijas", fij]]:
		if (par_k[1] as Dictionary).is_empty():
			_par.erase(String(par_k[0]))
		else:
			_par[String(par_k[0])] = par_k[1]
	if vac.is_empty():
		_par.erase("salas_vacias")
	else:
		_par["salas_vacias"] = vac
	_sucio = true
	_decir(dicho)


## El panel «Sala N» (panel derecho, encima de la leyenda). Sin sala elegida, una línea que dice cómo elegirla.
func _refrescar_sala() -> void:
	if _panel_sala == null:
		return
	_vaciar(_panel_sala)
	var s: Dictionary = _sala_por_id(_sala_sel)
	if s.is_empty():
		_sala_sel = -1
		_panel_sala.add_child(_rotulo_pz("Clic en una sala (pincel «ninguno») para elegirla y retocarla; clic derecho = su menú.", Color(0.7, 0.7, 0.7), 12))
		return
	var id: int = _sala_sel
	var info: Dictionary = _info_sala(id)
	var v2: bool = _es_v2()
	var no_v2: String = "APAGADO: este mapa es antiguo (un solo dado). Pásalo a dados por etapa con el aviso de arriba.\n\n"
	var cab: HBoxContainer = HBoxContainer.new()
	var t: Label = _rotulo_pz("SALA %d · %s" % [id, String(info["papel"]).to_upper()], Color(0.1, 0.9, 1.0), 15)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cab.add_child(t)
	_boton(cab, "✕", func() -> void:
		_sala_sel = -1
		_refrescar_sala()
		_actualizar_estado_salas(), "Deja de elegir esta sala.")
	_panel_sala.add_child(cab)
	var pz: String = String(info["puzle"])
	var linea: String = "Puzle: " + (("%s (%s)" % [_titulo_puzle(pz), "puesto a mano" if bool(info["a_mano"]) else "repartido solo"]) if pz != "" else "ninguno")
	var estado: PackedStringArray = PackedStringArray()
	if bool(info["fija"]):
		estado.append("fijada")
	if bool(info["vacia"]):
		estado.append("vacía")
	if int(info["tirada"]) != 0:
		estado.append("tirada %d" % int(info["tirada"]))
	if not estado.is_empty():
		linea += "  ·  " + ", ".join(estado)
	_panel_sala.add_child(_rotulo_pz(linea, Color(0.92, 0.92, 0.92), 13))
	var f1: HBoxContainer = HBoxContainer.new()
	var b_t: Button = _boton(f1, "⚄ Dado de la sala (%d)" % int(info["tirada"]), func() -> void: _accion_sala(id, "tirada"),
		(no_v2 if not v2 else "") + "Vuelve a tirar los enemigos, la charca, los braseros y los jarrones de ESTA sala (si su puzle lo repartió el generador, también el puzle).\nNo toca las demás salas ni la forma. Clic derecho: vuelve a la tirada 0.")
	b_t.disabled = not v2
	b_t.gui_input.connect(func(ev: InputEvent) -> void:
		if ev is InputEventMouseButton and (ev as InputEventMouseButton).button_index == MOUSE_BUTTON_RIGHT and (ev as InputEventMouseButton).pressed:
			_accion_sala(id, "tirada_0"))
	var otro: MenuButton = MenuButton.new()
	otro.text = "Otro puzle ▾"
	otro.flat = false
	otro.disabled = not bool(info["puede_puzle"])
	otro.tooltip_text = ("Elige otro puzle del catálogo que QUEPA en esta sala (✔ aceptado en playtest · ○ pendiente). Se pone a mano: el reparto no lo usará en otras salas.\nSolo salen los que no usa ya otra sala y se pueden resolver con las runas elegidas."
		if bool(info["puede_puzle"]) else "Esta sala tiene un papel propio (%s): no lleva puzle." % String(info["papel"]))
	otro.about_to_popup.connect(func() -> void: _llenar_otro_puzle(otro.get_popup(), id))
	otro.get_popup().id_pressed.connect(func(k: int) -> void:
		var cid: Variant = otro.get_popup().get_item_metadata(otro.get_popup().get_item_index(k))
		if cid != null and String(cid) != "":
			_accion_sala(id, "puzle", String(cid)))
	f1.add_child(otro)
	if Catalogo.todos().has(pz):
		_boton(f1, "Quitar puzle", func() -> void: _accion_sala(id, "quitar_puzle"),
			"Quita el puzle de esta sala. Si lo puso el generador, la sala queda fijada sin puzle para que no le ponga otro\n(el reparto puede llevarlo a otra sala corriente: baja «Puzles repartidos solos» si no lo quieres).")
	_panel_sala.add_child(f1)
	_seccion_alternativas(id, info)
	var f2: HBoxContainer = HBoxContainer.new()
	var b_v: Button = _boton(f2, "Volver a llenar" if bool(info["vacia"]) else "Dejar vacía", func() -> void: _accion_sala(id, "llenar" if bool(info["vacia"]) else "vaciar"),
		(no_v2 if not v2 else "") + ("Vuelve a llenarla como las demás salas." if bool(info["vacia"]) else
		"La deja SIN puzle automático, enemigos, charca, braseros ni jarrones. Tampoco recibe campamento, jefe ni el activador de una barrera.\nLo que pongas a mano sí se queda."))
	b_v.disabled = not v2
	var b_f: Button = _boton(f2, "Soltar sala" if bool(info["fija"]) else "Fijar sala", func() -> void: _accion_sala(id, "soltar" if bool(info["fija"]) else "fijar"),
		(no_v2 if not v2 else "") + ("La suelta: vuelve a cambiar con las tiradas." if bool(info["fija"]) else
		"Congela esta sala TAL COMO ESTÁ (su puzle, sus enemigos, su charca y su decorado): las tiradas globales y los dados ya no la cambian.\nNo recibe campamento, jefe ni activador automáticos (si ya tenía uno, ese papel pasa a otra sala).\nOjo: lo que pone el PAPEL de la sala (el cofre del tesoro, la llave…) sigue su propio dado, y una barrera nueva junto a ella puede tocarla."))
	b_f.disabled = not v2
	_boton(f2, "Jugar desde aquí", func() -> void: _jugar_desde(id),
		"Abre el juego con la jugadora en la entrada de esta sala (como «Probar en el juego»). Usa una COPIA TEMPORAL del nivel: no toca el nivel exportado.\nLa copia se borra al volver a usar este botón o al cerrar la herramienta.")
	_panel_sala.add_child(f2)


## 3/12 (fase 3): en el panel de la sala, las TRES ALTERNATIVAS con su dibujo (las tres primeras de `alternativas_para`), «Más…» (todas, con las que usa otra
## sala apagadas), «Editar esta plantilla» y «Reflejar (este ↔ oeste)» con sus tres estados.
func _seccion_alternativas(id: int, info: Dictionary) -> void:
	_btns_alt = []
	_btn_mas = null
	_sel_espejo = null
	var cat: Dictionary = Catalogo.todos()
	var pz: String = String(info["puzle"])
	if bool(info["puede_puzle"]):
		_panel_sala.add_child(_rotulo_pz("TRES ALTERNATIVAS PARA ESTA SALA (clic = ponerla)", Color(0.95, 0.75, 0.35), 12))
		var fila: HBoxContainer = HBoxContainer.new()
		var tres: Array = _tres_alternativas(id)
		for d in tres:
			var cid: String = String(d["id"])
			var actual: bool = cid == pz
			var b: Button = Button.new()
			b.icon = EditorPlantilla.miniatura(cat.get(cid, {}), bool(d["espejo"]), 84)
			b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
			b.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
			b.text = "%s %s\n%s%s" % [String(Catalogo.MARCA_VALIDACION.get(String(d["validacion"]), "○")), String(d["titulo"]),
				("dificultad %d" % int(d["dificultad"])) if int(d["dificultad"]) > 0 else "sin dificultad", "\n(la de ahora)" if actual else ""]
			b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			b.custom_minimum_size = Vector2(100, 160)
			b.clip_text = true
			b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			b.add_theme_font_size_override("font_size", 12)
			b.tooltip_text = _ayuda_alternativa(d) + ("\n\nEs la que tiene ahora la sala." if actual else "\n\nClic: la pone en esta sala, a mano (el reparto no la usará en otras salas).\n✔ aceptada en playtest · ✎ con ajustes · ○ sin jugar.")
			b.disabled = actual
			b.pressed.connect(func() -> void: _accion_sala(id, "puzle", cid))
			fila.add_child(b)
			_btns_alt.append(b)
		if tres.is_empty():
			fila.add_child(_rotulo_pz("Ningún puzle cabe en esta sala con estas runas y filtros (runas, bioma, dificultad, «solo aceptados»).", Color(0.75, 0.75, 0.75), 12))
		_panel_sala.add_child(fila)
		var f: HBoxContainer = HBoxContainer.new()
		_btn_mas = MenuButton.new()
		_btn_mas.text = "Más… ▾"
		_btn_mas.flat = false
		_btn_mas.tooltip_text = "Todos los puzles que caben en esta sala, en el orden en que la sala los prefiere, con su validación y su dificultad.\nLos que ya usa otra sala salen al final, apagados (un puzle no se repite en el nivel)."
		var menu_mas: PopupMenu = _btn_mas.get_popup()
		_btn_mas.about_to_popup.connect(func() -> void: _llenar_otro_puzle(menu_mas, id))
		menu_mas.id_pressed.connect(func(k: int) -> void:
			var cid2: Variant = menu_mas.get_item_metadata(menu_mas.get_item_index(k))
			if cid2 != null and String(cid2) != "":
				_accion_sala(id, "puzle", String(cid2)))
		f.add_child(_btn_mas)
		if cat.has(pz):
			_boton(f, "Abrir en el editor de plantillas", func() -> void: _editar_plantilla(pz),
				"Abre «%s» en el EDITOR DE PLANTILLAS: su texto, lo que tiene mal, una vista previa y pinceles para su plano.\nAl guardar, el catálogo se recarga y este mapa se regenera." % pz)
		_panel_sala.add_child(f)
	# Reflejar (este ↔ oeste): automático / sí / no → `espejos`.
	var fe: HBoxContainer = HBoxContainer.new()
	var r_e: Label = _rotulo_pz("Reflejar (este ↔ oeste):", Color(0.92, 0.92, 0.92), 13)
	r_e.autowrap_mode = TextServer.AUTOWRAP_OFF               # (en una fila, un rótulo que parte líneas se queda de una letra de ancho)
	fe.add_child(r_e)
	_sel_espejo = OptionButton.new()
	for it in [["auto", "Automático"], ["si", "Sí, reflejada"], ["no", "No, tal cual"]]:
		_sel_espejo.add_item(String(it[1]))
		_sel_espejo.set_item_metadata(_sel_espejo.item_count - 1, String(it[0]))
	var esp: Dictionary = _par.get("espejos", {}) if _par.get("espejos", {}) is Dictionary else {}
	var ahora: String = "auto" if not esp.has(str(id)) else ("si" if bool(esp[str(id)]) else "no")
	_sel_espejo.select(["auto", "si", "no"].find(ahora))
	var e: Dictionary = cat.get(pz, {})
	var motivo: String = ""
	if not _es_v2():
		motivo = "APAGADO: este mapa es antiguo (un solo dado) y el generador solo refleja con `v: 2`. Pásalo a dados por etapa con el aviso de arriba."
	elif e.is_empty():
		motivo = "APAGADO: esta sala no lleva ningún puzle del catálogo; no hay nada que reflejar."
	elif not Catalogo.se_puede_reflejar(e):
		var mot: PackedStringArray = PackedStringArray(Catalogo.espejo_motivos(e)) if String(e.get("espejo", "auto")) != "no" else PackedStringArray(["su texto dice `; espejo no`"])
		motivo = "APAGADO: «%s» no se puede reflejar: %s." % [String(e["titulo"]), "; ".join(mot)]
	var refl_ahora: bool = bool((_mapa.get("espejos", {}) as Dictionary).get(id, false)) if _mapa.get("espejos", {}) is Dictionary else false
	_sel_espejo.disabled = motivo != ""
	_sel_espejo.tooltip_text = motivo if motivo != "" else ("Si el puzle de esta sala se pone REFLEJADO de este a oeste (un mismo puzle sirve para dos salas).\nAutomático: lo decide el generador (por la puerta de entrada o al azar estable). Sí / No: lo fijas tú.\nAhora va %s. La vista marca con ↔ las salas reflejadas." % ("reflejada" if refl_ahora else "sin reflejar"))
	_sel_espejo.item_selected.connect(func(i: int) -> void: _accion_sala(id, "espejo", String(_sel_espejo.get_item_metadata(i))))
	fe.add_child(_sel_espejo)
	_panel_sala.add_child(fe)


# --- Editor de plantillas y «Comprobar plantillas» (3/12, fase 3) ---

## Abre la plantilla `cid` en el editor (ocupa la herramienta hasta «Volver al mapa»). `linea` > 0: lleva el cursor ahí.
func _editar_plantilla(cid: String, linea: int = 0) -> bool:
	if not Catalogo.todos().has(cid):
		_decir("No hay ninguna plantilla «%s» en el catálogo." % cid)
		return false
	if _editor_pl.visible and _editor_pl.hay_cambios() and _editor_pl.id != cid:
		_decir("El editor tiene cambios sin guardar en «%s»: guárdalos o pulsa «Volver al mapa» antes de abrir otra." % _editor_pl.id)
		return false
	if not _editor_pl.visible or _editor_pl.id != cid:
		_editor_pl.abrir(cid)
	_mostrar_editor_plantilla(true)
	if linea > 0:
		_editor_pl.ir_a_linea(linea)
	_decir("Editando «%s». Los cambios no se escriben hasta «Guardar»; «Volver al mapa» vuelve (pregunta si hay cambios sin guardar)." % cid)
	return true


func _pedir_nueva_plantilla() -> void:
	_le_nueva.text = "nueva_plantilla"
	_dlg_nueva.popup_centered()
	_le_nueva.grab_focus()


func _nueva_plantilla(cid: String) -> bool:
	var mal: String = _editor_pl.empezar_nueva(cid.strip_edges())
	if mal != "":
		_decir("No se crea: " + mal)
		return false
	_mostrar_editor_plantilla(true)
	_decir("Plantilla nueva «%s» en el editor: aún no está en el disco (pulsa «Guardar»)." % cid.strip_edges())
	return true


func _mostrar_editor_plantilla(si: bool) -> void:
	_editor_pl.visible = si
	_cuerpo.visible = not si
	_pie.visible = not si


func _cerrar_editor_plantilla() -> void:
	_mostrar_editor_plantilla(false)
	_decir("De vuelta al mapa.")


## Al guardar una plantilla: el catálogo se recarga (pinceles y listas) y el mapa se regenera.
func _al_guardar_plantilla(_cid: String) -> void:
	_alt_cache = [-1, null, []]
	_recargar_catalogo()
	_comprobacion = {}


## «Comprobar plantillas»: la misma comprobación que herramientas/comprobar_plantillas.gd (Comprobador), con el resumen y los hallazgos por plantilla.
func _comprobar_plantillas() -> Dictionary:
	_comprobacion = Comprobador.new().comprobar_catalogo()
	_alt_cache = [-1, null, []]
	_vaciar(_lista_comprobar)
	var c: Dictionary = _comprobacion["cuenta"]
	_lista_comprobar.add_child(_rotulo_pz("%d plantillas · %d ERROR · %d AVISO · %d NOTA" % [int(_comprobacion["n"]), int(c["ERROR"]), int(c["AVISO"]), int(c["NOTA"])], Color(0.95, 0.75, 0.35), 16))
	_lista_comprobar.add_child(_rotulo_pz("ERROR: el generador o el juego no la pueden usar así · AVISO: vale, pero conviene mirarlo · NOTA: lo que hace falta cruzar para llegar a algo (informativo).\nNo es un resolvedor: no demuestra que el puzle tenga solución. Es lo mismo que herramientas/comprobar_plantillas.gd. «Se reflejan»: %d de %d." % [int(_comprobacion["espejo_n"]), int(_comprobacion["n"])], Color(0.75, 0.75, 0.75), 12))
	var por: Dictionary = {}
	for h in _comprobacion["hallazgos"]:
		var cid: String = String(h["plantilla"])
		if not por.has(cid):
			por[cid] = []
		(por[cid] as Array).append(h)
	var orden: Array = por.keys()
	# Primero las que tienen errores, luego avisos, luego solo notas.
	var peso: Callable = func(cid: String) -> int:
		var p: int = 0
		for h in por[cid]:
			p = maxi(p, {"ERROR": 2, "AVISO": 1}.get(String(h["gravedad"]), 0))
		return p
	orden.sort_custom(func(a: String, b: String) -> bool: return int(peso.call(a)) > int(peso.call(b)) or (int(peso.call(a)) == int(peso.call(b)) and a < b))
	for cid in orden:
		var cab: HBoxContainer = HBoxContainer.new()
		var tit: Label = _rotulo_pz("\n" + String(cid), Color(0.1, 0.9, 1.0), 14)
		tit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cab.add_child(tit)
		_lista_comprobar.add_child(cab)
		for h in por[cid]:
			var f: HBoxContainer = HBoxContainer.new()
			var g: String = String(h["gravedad"])
			var t: Label = _rotulo_pz("%s %s%s" % [{"ERROR": "✖ ERROR", "AVISO": "⚠ AVISO"}.get(g, "· NOTA"), ("línea %d: " % int(h["linea"])) if int(h["linea"]) > 0 else "", String(h["texto"])],
				{"ERROR": Color(1.0, 0.5, 0.45), "AVISO": Color(0.95, 0.8, 0.4)}.get(g, Color(0.75, 0.75, 0.75)), 12)
			t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			f.add_child(t)
			var cid_h: String = String(cid)
			var n_h: int = int(h["linea"])
			_boton(f, "Abrir en el editor", func() -> void:
				_dlg_comprobar.hide()
				_editar_plantilla(cid_h, n_h), "Abre «%s» en el editor de plantillas%s." % [cid_h, (", en la línea %d" % n_h) if n_h > 0 else ""])
			_lista_comprobar.add_child(f)
	if orden.is_empty():
		_lista_comprobar.add_child(_rotulo_pz("✔ Ninguna plantilla tiene nada que decir.", Color(0.6, 0.9, 0.6), 14))
	if DisplayServer.get_name() != "headless":
		_dlg_comprobar.popup_centered()
	_decir("Comprobadas %d plantillas: %d ERROR, %d AVISO, %d NOTA." % [int(_comprobacion["n"]), int(c["ERROR"]), int(c["AVISO"]), int(c["NOTA"])])
	return _comprobacion


# --- «Jugar desde aquí» (3/12) ---

func _nombre_jugar() -> String:
	return (PREFIJO_JUGAR + "_" + String(_par["nombre"])).substr(0, 40)


## Borra las copias temporales de «Jugar desde aquí» (mapa, escena y sus .uid; también las que quedaran de otra vez).
func _borrar_temporal_jugar() -> void:
	for carpeta in [[Exportador.DIR_MAPAS, PREFIJO_JUGAR], [Exportador.DIR_ESCENAS, "Prueba" + PREFIJO_JUGAR]]:
		var d: DirAccess = DirAccess.open(String(carpeta[0]))
		if d == null:
			continue
		for f in d.get_files():
			if f.begins_with(String(carpeta[1])):
				DirAccess.remove_absolute(ProjectSettings.globalize_path(String(carpeta[0]) + f))
	_jugar_nombre = ""


## Escribe la copia temporal con el inicio llevado a la entrada de la sala `id` (mismo plano, mismos retoques, mismas tiradas). No lanza nada.
## {ok, error, nombre, mapa, escena, casilla}.
func _preparar_jugar_desde(id: int) -> Dictionary:
	if _sucio:
		_regenerar()
	_borrar_temporal_jugar()
	if _gen == null:
		return {"ok": false, "error": "No hay mapa."}
	var destino: Vector2i = _gen.casilla_de_entrada(id)
	if destino.x < 0:
		return {"ok": false, "error": "La sala %d no tiene ninguna casilla libre a la que se llegue desde el inicio." % id}
	# El mismo mapa (mismo plano, retoques y tiradas) con otro nombre. El inicio NO se lleva con `movidos`: el generador no lo deja salir de su sala
	# (está «atado»), así que se cambia la S de sitio en el resultado, que es lo que lee el juego (la letra S del plano).
	var par: Dictionary = _par.duplicate(true)
	par["nombre"] = _nombre_jugar()
	var g2: RefCounted = Generador.new()
	var m: Dictionary = g2.generar(par, _retoques, _enlaces, _puzles, _movidos, _anadidos, _apariciones, _gen.foto_plano())
	var ini: Vector2i = m["inicio"]
	var filas: PackedStringArray = (m["filas"] as PackedStringArray).duplicate()
	if ini.x < 0 or filas[ini.y][ini.x] != "S" or filas[destino.y][destino.x] == "#":
		return {"ok": false, "error": "No se ha podido llevar el inicio a la sala %d." % id}
	filas[ini.y] = filas[ini.y].substr(0, ini.x) + "." + filas[ini.y].substr(ini.x + 1)
	filas[destino.y] = filas[destino.y].substr(0, destino.x) + "S" + filas[destino.y].substr(destino.x + 1)
	m["filas"] = filas
	m["inicio"] = destino
	for o in m["objetos"]:
		if String(o["tipo"]) == "inicio":
			o["c"] = destino
	var puesto: Vector2i = destino
	var res: Dictionary = Exportador.exportar(m)
	if not bool(res["ok"]):
		return {"ok": false, "error": String(res["error"])}
	_jugar_nombre = String(par["nombre"])
	return {"ok": true, "error": "", "nombre": _jugar_nombre, "mapa": Exportador.ruta_mapa(_jugar_nombre), "escena": Exportador.ruta_escena(_jugar_nombre), "casilla": puesto}


func _jugar_desde(id: int) -> void:
	var r: Dictionary = _preparar_jugar_desde(id)
	if not bool(r["ok"]):
		_decir("No se puede jugar desde la sala %d: %s" % [id, String(r["error"])])
		return
	var pid: int = OS.create_process(OS.get_executable_path(), ["--path", ProjectSettings.globalize_path("res://"), String(r["escena"])])
	if pid <= 0:
		_decir("Copia temporal escrita, pero no se pudo abrir el juego. Ábrela a mano: " + String(r["escena"]))
		return
	_decir("Jugando desde la sala %d (copia temporal «%s»: el nivel «%s» no se toca; se borra al volver a usarlo o al cerrar la herramienta)." % [id, String(r["nombre"]), String(_par["nombre"])])


func _regenerar() -> void:
	_sucio = false
	_registrar_paso()
	for f in _filas:
		# 3/12 (fase 2): `alg` puede nombrar varios algoritmos («pagina,recorrido»: el lado de las salas vale para los dos).
		# 3/12 (paso 1): y `estilo`, el único estilo con el que el control hace algo (las paredes de la cueva, las dos casillas de ruinas): con otro, oculto.
		(f[0] as Control).visible = (String(f[1]) == "" or String(f[1]).split(",").has(String(_par["algoritmo"]))) and (String(f[2]) == "" or String(f[2]) == String(_par["estilo"]))
	_tamano_automatico()
	var t0: int = Time.get_ticks_usec()
	# 3/12 (fase 1): si cambia la forma con el plano libre, las salas de antes, para llevar sus retoques a las salas nuevas del mismo sitio.
	var viejas: Array = (_mapa["salas"] as Array).duplicate(true) if _reanclar_pendiente and not _mapa.is_empty() else []
	_reanclar_pendiente = false
	var anadidos_pedidos: Array = _anadidos.duplicate(true)
	_gen = Generador.new()
	_mapa = _gen.generar(_par, _retoques, _enlaces, _puzles, _movidos, _anadidos, _apariciones, _plano)
	if not viejas.is_empty() and _llevar_retoques(viejas):
		_gen = Generador.new()                                    # (otra vez, ya con los retoques de cada sala en su sala nueva)
		_mapa = _gen.generar(_par, _retoques, _enlaces, _puzles, _movidos, _anadidos, _apariciones, _plano)
	_recoger_huerfanos(anadidos_pedidos)
	if not _plano.is_empty() and (_mapa["plano"] as Dictionary).is_empty():
		_decir("OJO: la forma bloqueada no cuadra con los parámetros (mira el error de la derecha): el mapa ha salido de la semilla. Desbloquea la forma y vuelve a bloquearla.")
	_apariciones = []                                             # los enlaces enemigo → cofre que siguen valiendo, con los nombres ya al día
	for ap in _mapa["apariciones"]:
		_apariciones.append({"cofre": String(ap["cofre"]), "enemigos": (ap["enemigos"] as Array).duplicate()})
	_movidos = (_mapa["movidos"] as Dictionary).duplicate()       # lo que de verdad se movió (el sitio pedido puede haberse ajustado)
	_anadidos = (_mapa["anadidos"] as Array).duplicate(true)      # y lo que de verdad se añadió, en su casilla final
	_ref = _foto()                                                # el estado asentado (con lo anterior ya normalizado): el siguiente cambio vuelve a esto al deshacer
	_clave_texto = ""
	_actualizar_botones_deshacer()
	var ms: float = (Time.get_ticks_usec() - t0) / 1000.0
	_calcular_iconos()                                            # 3/12 (paso 1b): antes de dibujar (cada objeto con su variante)
	_vista.poner(_mapa)
	_refrescar_puzles()
	_refrescar_enemigos()
	_refrescar_cofres()
	_refrescar_salidas()
	if _sala_por_id(_sala_sel).is_empty():
		_sala_sel = -1
	_refrescar_sala()
	_refrescar_sin_sitio()
	_actualizar_estado_salas()
	_actualizar_candado()
	_refrescar_recorrido()
	_refrescar_leyenda()
	_texto.text = Exportador.texto_mapa(_mapa)
	var st: Dictionary = _mapa["stats"]
	var l: PackedStringArray = PackedStringArray()
	l.append("[b]%s[/b] · %d × %d casillas (%.0f × %.0f u) · semilla %d · %.0f ms" % [String(_par["nombre"]), int(_mapa["ancho"]), int(_mapa["alto"]),
		int(_mapa["ancho"]) * 2.3, int(_mapa["alto"]) * 2.3, int(_par["semilla"]), ms])
	l.append("%d salas · %d puertas · %d enemigos · %d cofres · %d jarrones · %d casillas pisables (%d %% del mapa, %d de agua)" % [int(st["salas"]), int(st["puertas"]),
		int(st["enemigos"]), int(st["cofres"]), int(st["jarrones"]), int(st["suelo"]), int(round(float(st["ocupacion"]) * 100.0)), int(st["agua"])])
	var ts: Dictionary = st.get("tipos_sala", {})
	if not ts.is_empty():
		l.append("Salas por tipo: %d de puzle · %d de combate del catálogo · %d campamentos · %d de jefe" % [int(ts["puzle"]), int(ts["combate"]), int(ts["campamento"]), int(ts["jefe"])])
	if not _retoques.is_empty():
		l.append("%d casillas retocadas a mano." % _retoques.size())
	if not _movidos.is_empty():
		l.append("%d elementos movidos a mano (raya azul: de dónde vienen)." % _movidos.size())
	var errores: PackedStringArray = Exportador.validar(_mapa)
	var mal: String = Exportador.nombre_valido(String(_par["nombre"]))
	if errores.is_empty():
		l.append("[color=#7fd88a]✔ Mapa válido: todo se alcanza desde el inicio y ninguna pieza corta el paso.[/color]")
	for e in errores:
		l.append("[color=#ff7a6b]✖ %s[/color]" % EditorRecorrido.dicho_sin_nodo(String(e), "sala"))      # 3/12 (paso 1): lo que dice el motor, con las palabras de la interfaz
	if mal != "":
		l.append("[color=#ff7a6b]✖ %s[/color]" % mal)
	else:
		var est: Dictionary = Exportador.estado_destino(String(_par["nombre"]))
		if String(est["mapa"]) != "" and not bool(est["mapa_nuestro"]):
			l.append("[color=#e8c56a]● %s es un nivel HECHO A MANO. Al exportar se te pedirá confirmar que lo sustituyes (se guarda copia de todo lo viejo).[/color]" % String(est["mapa"]).get_file())
		elif String(est["horneado"]) != "":
			l.append("[color=#ff7a6b]✖ Existe %s (horneado): este nombre ya no se exporta, para no pisar tus ediciones. Edítalo en Godot o cambia el nombre.[/color]" % String(est["horneado"]).get_file())
		elif String(est["mapa"]) != "":
			l.append("[color=#e8c56a]● %s ya existe (lo generó esta herramienta): exportar lo sobrescribe.[/color]" % String(est["mapa"]).get_file())
	for a in _mapa["avisos"]:
		l.append("[color=#e8c56a]● %s[/color]" % EditorRecorrido.dicho_sin_nodo(String(a), "sala"))
	# Las salidas: bien escritas y a un nivel que el juego conozca.
	var conocidos: Dictionary = load("res://nucleo/niveles.gd").ESCENAS
	for d in String(_par["salida_a"]).replace(";", ",").replace(" ", ",").split(",", false):
		var trozos: PackedStringArray = d.split("=", true, 1)[0].split(":")       # lo de detrás del «=» es el nombre de la llegada de aquí
		if trozos.size() != 2 or trozos[0] == "" or trozos[1] == "":
			l.append("[color=#ff7a6b]✖ Salida «%s» mal escrita: es Nivel:entrada (por ejemplo MonteSumicio:inicio). El juego la ignoraría.[/color]" % d)
		elif not conocidos.has(trozos[0]):
			var parecido: String = ""
			for k in conocidos:
				if String(k).to_lower().replace("_", "") == trozos[0].to_lower().replace("_", ""):
					parecido = " ¿Querías decir «%s»?" % String(k)
			l.append("[color=#e8c56a]● Salida «%s»: el nivel «%s» no está en Niveles.ESCENAS; al pisarla avisará «no lleva a ningún sitio».%s[/color]" % [d, trozos[0], parecido])
	_resumen.text = "\n".join(l)


func _al_pintar(c: Vector2i) -> void:
	if _mapa.is_empty() or c.x < 1 or c.y < 1 or c.x > int(_mapa["ancho"]) - 2 or c.y > int(_mapa["alto"]) - 2:
		return
	var letra: String = _vista.pincel
	if letra.begins_with("cat:"):
		_puzle_en(c, letra.substr(4))
	elif letra == "enlazar":
		_enlazar_en(c)
	elif letra == "borrar":
		if _retoques.has(c):
			_retoques.erase(c)
			_sucio = true
	elif String(_retoques.get(c, "")) != letra:
		_fijar_por_retoque()
		_retoques[c] = letra
		_sucio = true
		if _fijado_al_retocar:
			_decir("Pintado sobre la forma bloqueada.")


## Pincel «puzle: …»: un clic en una sala le pone ese puzle del catálogo (o se lo quita). Si no cabe, el generador ajusta el suelo;
## si ni así, lo dice en el panel de la derecha.
func _puzle_en(c: Vector2i, cid: String) -> void:
	for s in _mapa["salas"]:
		if not (s["rect"] as Rect2i).has_point(c):
			continue
		var sid: int = int(s["id"])
		_fijar_por_retoque()
		if cid == "":
			if _puzles.has(sid):
				_puzles.erase(sid)
				_decir("Puzle quitado de la sala %d." % sid)
				_sucio = true
		elif String(_puzles.get(sid, "")) != cid:
			_puzles[sid] = cid
			_decir("Puzle «%s» pedido para la sala %d. Si no aparece, mira el aviso amarillo del panel de la derecha." % [cid, sid])
			_sucio = true
		return


## Pincel «enlazar»: un clic en un activador (contador, sus braseros, placa o su bloque) lo elige; un clic en una puerta o un puente
## lo enlaza con el elegido. Un clic en una puerta o un puente sin nada elegido lo deja suelto (y el mapa da error hasta enlazarlo).
func _enlazar_en(c: Vector2i) -> void:
	# Enemigo → cofre (18/11): un clic en un enemigo lo elige; un clic en un cofre hace que ese cofre aparezca al caer el enemigo.
	for o in _mapa["objetos"]:
		if (o["c"] as Vector2i) != c:
			continue
		var tipo_o: String = String(o["tipo"])
		if TIPOS_ENEMIGO.has(tipo_o):
			if _vista.resaltada != c:
				_enl_enemigo = _extremo_de(o)
				_vista.seleccion = ""
				_vista.resaltada = c
				_vista.queue_redraw()
				_decir("Enemigo elegido (%s): ahora haz clic en el cofre que debe aparecer cuando caiga." % String(ICONOS[tipo_o][3]))
			return
		if TIPOS_COFRE.has(tipo_o) and _enl_enemigo != "":
			if tipo_o == "cofre_llave":
				_decir("El cofre de la llave no se enlaza: ya aparece al limpiar su sala.")
				return
			var cofre: String = _extremo_de(o)
			_fijar_por_retoque()
			var hecho: bool = false
			for ap in _apariciones:
				if String(ap["cofre"]) == cofre:
					if not (ap["enemigos"] as Array).has(_enl_enemigo):
						(ap["enemigos"] as Array).append(_enl_enemigo)
					hecho = true
			if not hecho:
				_apariciones.append({"cofre": cofre, "enemigos": [_enl_enemigo]})
			_decir("Enlazado: ese cofre aparecerá cuando se cumpla todo lo enlazado (caen sus enemigos y se resuelven sus puzles). Para quitarlo: pestaña «Cofres», «Que aparezca siempre».")
			_enl_enemigo = ""
			_vista.resaltada = Vector2i(-1, -1)
			_sucio = true
			return
	var enlazables: Dictionary = _mapa.get("salas_enlazables", {})
	for o in _mapa["objetos"]:
		if (o["c"] as Vector2i) != c or String(o["id"]) == "":
			continue
		var id: String = String(o["id"])
		var tipo: String = String(o["tipo"])
		# 24/11 · Puzle → cofre: una pieza de un puzle (o de un campamento) lo elige; el siguiente clic en un cofre hace que aparezca al resolverlo.
		var pref_pz: String = id.split("_")[0]
		if enlazables.has(pref_pz) and not TIPOS_COFRE.has(tipo):
			_elegir_puzle_para_cofre(int(enlazables[pref_pz]), c)
		if not (_mapa["activadores"] as Array).has(id) and id.begins_with("cat"):
			# Una pieza cualquiera del puzle (un brasero, el bloque) vale para elegir el activador de su plantilla.
			var prefijo: String = id.split("_")[0] + "_"
			for a in _mapa["activadores"]:
				if String(a).begins_with(prefijo):
					id = String(a)
		if (_mapa["activadores"] as Array).has(id):
			if _vista.seleccion != id:
				_vista.seleccion = id
				_vista.queue_redraw()
				_decir("Activador «%s» elegido: ahora haz clic en la puerta o el puente que debe abrir." % id)
		elif tipo == "puerta" or tipo == "puente":
			if String(_enlaces.get(id, "?")) != _vista.seleccion:
				_fijar_por_retoque()
				_enlaces[id] = _vista.seleccion
				_decir(("«%s» enlazada con «%s»." % [id, _vista.seleccion]) if _vista.seleccion != "" else ("«%s» se queda sin enlace: elige antes un activador y vuelve a hacer clic en ella." % id))
				_vista.seleccion = ""
				_sucio = true
		return
	# Un clic en el suelo de la sala de un puzle o de un campamento (sin pieza debajo) también elige ese puzle para un cofre.
	for s in _mapa["salas"]:
		if (s["rect"] as Rect2i).has_point(c) and enlazables.values().has(int(s["id"])):
			_elegir_puzle_para_cofre(int(s["id"]), c)
			return


## Pincel «enlazar»: deja elegido el puzle (o el campamento) de la sala `sid` para el siguiente clic en un cofre. Usa el mismo camino que
## enemigo → cofre: el extremo `pz<sala>` va en la misma lista y el cofre aparece cuando se cumple todo lo enlazado.
func _elegir_puzle_para_cofre(sid: int, c: Vector2i) -> void:
	_enl_enemigo = "pz%d" % sid
	_vista.resaltada = c
	_vista.queue_redraw()
	var que: String = "el campamento" if String(_mapa["puzles"].get(sid, "")) == "campamento" or _es_campamento(sid) else "el puzle"
	_decir("Elegido %s de la sala %d: ahora haz clic en el cofre que debe aparecer al resolverlo (o en una puerta/puente si es un activador)." % [que, sid])


func _es_campamento(sid: int) -> bool:
	for s in _mapa["salas"]:
		if int(s["id"]) == sid:
			return String(s["rol"]) == "campamento"
	return false


## La línea de abajo a la derecha: lo que hay bajo el cursor, en corto. 3/12 (paso 1b): sale de la misma descripción que la ficha (`describir_en`).
func _al_pasar(c: Vector2i) -> void:
	_bajo_cursor.text = texto_corto(describir_en(c))


func _decir(texto: String) -> void:
	if _fijado_al_retocar:
		# 3/12: el primer retoque a mano acaba de fijar el plano: que se sepa (y cómo soltarlo).
		_fijado_al_retocar = false
		texto = "FORMA BLOQUEADA al retocar a mano (botón «Forma bloqueada», abajo, para desbloquearla). " + texto
	_estado.text = texto


# --- exportar ---

func _exportar(probar: bool) -> void:
	if _sucio:
		_regenerar()
	var nombre: String = String(_par["nombre"])
	var mal: String = Exportador.nombre_valido(nombre)
	if mal != "":
		_decir("No se exporta: " + mal)
		return
	var est: Dictionary = Exportador.estado_destino(nombre)
	if probar and String(est["horneado"]) != "" and String(est["escena"]) != "" and not _es_ajeno(est):
		# Ya horneado: no se exporta (pisaría el .txt del que depende el horneado); se abre tal como está, con las ediciones a mano.
		var pid_h: int = OS.create_process(OS.get_executable_path(), ["--path", ProjectSettings.globalize_path("res://"), String(est["escena"])])
		_decir(("Abriendo el nivel HORNEADO %s (no se exporta: manda el .tscn con tus ediciones)." % String(est["horneado"]).get_file()) if pid_h > 0 else "No se pudo abrir el juego.")
		return
	_confirmar.title = "Exportar"
	_confirmar.ok_button_text = "Sobrescribir"
	if _es_ajeno(est):
		# Un nivel HECHO A MANO con ese nombre (18/11, Pablo: «Sustituir los viejos»): se puede ocupar su sitio, guardando copia de todo.
		var viejo: PackedStringArray = PackedStringArray()
		if String(est["mapa"]) != "" and not bool(est["mapa_nuestro"]):
			viejo.append("· %s  →  se guarda una copia al lado (…_copia_<fecha>_a_mano.txt)" % String(est["mapa"]))
		if String(est["escena"]) != "" and not bool(est["escena_nuestra"]):
			viejo.append("· %s  →  se guarda una copia al lado; la escena nueva NO lleva sus reglas (la parte «Reglas» de la escena: misiones, diálogos, lo que mira por nombre)" % String(est["escena"]))
		if String(est["horneado"]) != "":
			viejo.append("· %s  →  se renombra a …_copia_<fecha>.tscn (el nivel editado a mano en Godot deja de cargarse)" % String(est["horneado"]))
		_confirmar.title = "Sustituir un nivel hecho a mano"
		_confirmar.ok_button_text = "Sustituir"
		_confirmar.dialog_text = "«%s» es un nivel HECHO A MANO. Si sigues, el mapa que estás viendo ocupa su sitio:\n\n%s\n\nNo se borra nada, pero el nivel viejo deja de ser el que carga el juego, y las pruebas escritas para él fallarán.\nLos niveles que viajan a «%s» seguirán llegando si el mapa nuevo tiene llegadas con los mismos nombres\n(en «Salidas»: Nivel:entrada=nombre_de_la_llegada)." % [nombre, "\n".join(viejo), nombre]
		_tras_confirmar = _hacer_exportar.bind(probar, true)
		_confirmar.popup_centered()
		return
	if String(est["mapa"]) != "" and bool(est["mapa_nuestro"]):
		_confirmar.dialog_text = "%s ya existe (lo generó esta herramienta).\n¿Sobrescribirlo con el mapa que estás viendo?\nSi lo habías retocado a mano se guarda antes una copia." % String(est["mapa"]).get_file()
		_tras_confirmar = _hacer_exportar.bind(probar, false)
		_confirmar.popup_centered()
		return
	_hacer_exportar(probar, false)


## ¿Hay con ese nombre un mapa o una escena que NO generó esta herramienta?
func _es_ajeno(est: Dictionary) -> bool:
	return (String(est["mapa"]) != "" and not bool(est["mapa_nuestro"])) or (String(est["escena"]) != "" and not bool(est["escena_nuestra"]))


func _hacer_exportar(probar: bool, sustituir: bool = false) -> void:
	var res: Dictionary = Exportador.exportar(_mapa, sustituir)
	if not bool(res["ok"]):
		_decir("NO exportado: " + String(res["error"]))
		return
	var nombre: String = String(_par["nombre"])
	var txt: String = "Exportado: " + " y ".join(PackedStringArray(res["escritos"]))
	if String(res["copia"]) != "":
		txt += " (copia del anterior: %s)" % String(res["copia"]).get_file()
	if not (res["apartados"] as Array).is_empty():
		var nombres_ap: PackedStringArray = PackedStringArray()
		for ap in res["apartados"]:
			nombres_ap.append(String(ap).get_file())
		txt = "SUSTITUIDO «%s». Lo viejo queda en: %s" % [nombre, ", ".join(nombres_ap)]
	var de_lote: String = _aviso_lote(nombre)         # 3/12 (fase 4): si el nivel es de un lote, si el lote lo pisaría
	if load("res://nucleo/niveles.gd").ESCENAS.has(nombre):
		_decir(txt + "." + de_lote)
	else:
		_decir(txt + ". Para viajar a él desde otro nivel, añade «%s» a Niveles.ESCENAS.%s" % [nombre, de_lote])
	_sucio = true                  # el resumen pasa a decir que el archivo ya existe
	if probar:
		var pid: int = OS.create_process(OS.get_executable_path(), ["--path", ProjectSettings.globalize_path("res://"), Exportador.ruta_escena(nombre)])
		if pid <= 0:
			_decir("Exportado, pero no se pudo abrir el juego. Ábrelo a mano: " + Exportador.ruta_escena(nombre))


# --- pincel «mover» ---

## Lo que se puede mover y está en esa casilla ("" si nada): su nombre para decirlo.
func _movible_en(c: Vector2i) -> String:
	for o in _mapa["objetos"]:
		if (o["c"] as Vector2i) == c and Generador.MOVIBLES.has(String(o["tipo"])) and not String(o["id"]).begins_with("cat") and not o.has("de_salida"):
			return String(ICONOS.get(String(o["tipo"]), ["", null, 0, String(o["tipo"])])[3])
	return ""


func _al_agarrar(c: Vector2i) -> void:
	var que: String = _movible_en(c)
	if que == "":
		_vista.arrastre_de = Vector2i(-1, -1)
		_decir("Ahí no hay nada que se pueda mover. Se mueven enemigos, braseros, jarrones, cofres, el inicio, las salidas y sus llegadas; un puzle entero, en la pestaña «Puzles».")
		return
	_vista.arrastre_de = c
	_decir("Agarrado: %s de (%d, %d). Suéltalo donde lo quieras; si ese sitio no vale, se pone en el válido más cercano." % [que, c.x, c.y])


func _al_soltar(c: Vector2i) -> void:
	_mover_elemento(_vista.arrastre_de, c)


## Lleva lo que hay en `de` a `c` (lo usa el pincel «mover» y «Mover un enemigo del mapa» de la pestaña «Enemigos»).
func _mover_elemento(de: Vector2i, c: Vector2i) -> void:
	if de.x < 0 or c == de:
		return
	_fijar_por_retoque()
	# Algo añadido a mano no es un «movido»: se le cambia la casilla en su propia lista.
	for o in _mapa["objetos"]:
		if (o["c"] as Vector2i) == de and o.has("anadido") and int(o["anadido"]) < _anadidos.size():
			_anadidos[int(o["anadido"])]["c"] = c
			_decir("Movido a (%d, %d). Si ha quedado en otra casilla, lo explica el aviso amarillo de la derecha." % [c.x, c.y])
			_sucio = true
			return
	# Si lo agarrado ya se había movido antes, su movimiento es el mismo: solo cambia el destino.
	var origen_real: Vector2i = de
	for k in _movidos:
		if (_movidos[k] as Vector2i) == de:
			origen_real = k
	if c == origen_real:
		_movidos.erase(origen_real)                    # devuelto a donde lo puso el generador
		_decir("Devuelto a su sitio original (%d, %d)." % [c.x, c.y])
	else:
		_movidos[origen_real] = c
		_decir("Movido a (%d, %d). Si ha quedado en otra casilla o no se ha movido, lo explica el aviso amarillo de la derecha." % [c.x, c.y])
	_sucio = true


# --- pestañas «Enemigos» y «Cofres»: se elige en la pestaña y se pone con un clic en el mapa ---

func _pestana(pestanas: TabContainer, nombre: String) -> VBoxContainer:
	var barra: ScrollContainer = ScrollContainer.new()
	barra.name = nombre
	barra.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	pestanas.add_child(barra)
	var lista: VBoxContainer = VBoxContainer.new()
	lista.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lista.add_theme_constant_override("separation", 6)
	barra.add_child(lista)
	return lista


## Pone la herramienta de una pestaña ("poner:enemigo", "poner:cofre", "llevar") o la quita (""). Con una puesta, el pincel de abajo
## pasa a «ninguno»; al quitarla, vuelve a mandar el pincel de abajo.
func _herramienta(h: String) -> void:
	if _pincel == null:
		return
	if h == "":
		_en_tipo = ""
		_co_calidad = ""
		_ba_activo = false
		_sa_nivel = ""
		_llevar_c = Vector2i(-1, -1)
		_vista.resaltada = Vector2i(-1, -1)
		_vista.pincel = String(_pincel.get_item_metadata(_pincel.selected))
	else:
		_pincel.select(0)
		_vista.pincel = h
	_vista.queue_redraw()
	_refrescar_enemigos.call_deferred()
	_refrescar_cofres.call_deferred()
	_refrescar_salidas.call_deferred()


func _al_elegir_pincel(i: int) -> void:
	_enl_enemigo = ""                                             # un enemigo a medio enlazar no se queda elegido al cambiar de pincel
	_herramienta("")
	_vista.pincel = String(_pincel.get_item_metadata(i))


func _vaciar(lista: VBoxContainer) -> void:
	for h in lista.get_children():
		lista.remove_child(h)
		h.queue_free()


## La primera letra en mayúscula (`capitalize` de Godot pone en mayúscula TODAS las palabras).
func _mayus(s: String) -> String:
	return s.substr(0, 1).to_upper() + s.substr(1)


## En qué sala cae una casilla, para decirlo ("" si en ninguna: un pasillo).
func _sala_de(c: Vector2i) -> String:
	for s in _mapa["salas"]:
		if (s["rect"] as Rect2i).has_point(c):
			return "sala %d" % int(s["id"])
	return "pasillo"


func _refrescar_enemigos() -> void:
	if _lista_enemigos == null or _mapa.is_empty():
		return
	_vaciar(_lista_enemigos)
	_lista_enemigos.add_child(_rotulo_pz("AÑADIR UN ENEMIGO"))
	var que: OptionButton = OptionButton.new()
	que.add_item("(ninguno)")
	que.set_item_metadata(0, "")
	for id in Generador.ORDEN_ENEMIGOS:
		que.add_item(String(Generador.ENEMIGOS[id]["titulo"]))
		que.set_item_metadata(que.item_count - 1, String(id))
		if String(id) == _en_tipo:
			que.select(que.item_count - 1)
	que.item_selected.connect(func(i: int) -> void:
		var elegido: String = String(que.get_item_metadata(i))
		_herramienta("")
		_en_tipo = elegido
		if elegido != "":
			_herramienta("poner:enemigo"))
	_lista_enemigos.add_child(que)
	_lista_enemigos.add_child(_rotulo_pz(("▶ Haz clic en el mapa donde quieras un «%s». Sigue puesto: cada clic añade otro. Para dejarlo, elige «(ninguno)»." % String(Generador.ENEMIGOS[_en_tipo]["titulo"]))
		if _en_tipo != "" else "Elige un enemigo y haz clic en el mapa donde lo quieras. Si la casilla no vale, queda en la válida más cercana.",
		Color(0.4, 0.9, 1.0) if _en_tipo != "" else Color(0.75, 0.75, 0.75), 12))
	# Mover uno de los que ya están (los que repartió el generador y los añadidos).
	# 3/12: solo los que se pueden mover (la Compaña y la Coca repartidas no: su camino y sus pozas; se quitan y se ponen a mano). Los añadidos, todos (se recolocan).
	var enemigos: Array = (_mapa["objetos"] as Array).filter(func(o: Dictionary) -> bool: return TIPOS_ENEMIGO.has(String(o["tipo"])) and (o.has("anadido") or Generador.MOVIBLES.has(String(o["tipo"]))))
	_lista_enemigos.add_child(_rotulo_pz("\nMOVER UN ENEMIGO DEL MAPA (%d)" % enemigos.size()))
	var cual: OptionButton = OptionButton.new()
	cual.add_item("(elige cuál)")
	cual.set_item_metadata(0, Vector2i(-1, -1))
	for o in enemigos:
		var c: Vector2i = o["c"]
		cual.add_item("%s · %s · (%d, %d)%s" % [_mayus(String(ICONOS[String(o["tipo"])][3])), _sala_de(c), c.x, c.y, " · añadido" if o.has("anadido") else ""])
		cual.set_item_metadata(cual.item_count - 1, c)
		if c == _llevar_c:
			cual.select(cual.item_count - 1)
	cual.item_selected.connect(func(i: int) -> void:
		var elegida: Vector2i = cual.get_item_metadata(i)
		_herramienta("")
		_llevar_c = elegida
		if elegida.x >= 0:
			_vista.resaltada = elegida
			_herramienta("llevar"))
	_lista_enemigos.add_child(cual)
	_lista_enemigos.add_child(_rotulo_pz("▶ Está rodeado en azul en el mapa. Haz clic donde lo quieras." if _llevar_c.x >= 0
		else "Elige uno (se rodea en azul en el mapa) y haz clic donde lo quieras. También vale el pincel «mover».",
		Color(0.4, 0.9, 1.0) if _llevar_c.x >= 0 else Color(0.75, 0.75, 0.75), 12))
	# Los añadidos a mano, con «Quitar».
	var n: int = 0
	for a in _anadidos:
		n += 1 if String(a["que"]) == "enemigo" else 0
	_lista_enemigos.add_child(_rotulo_pz("\nAÑADIDOS A MANO (%d)" % n))
	for i in range(_anadidos.size()):
		var a: Dictionary = _anadidos[i]
		if String(a["que"]) != "enemigo":
			continue
		var fila: HBoxContainer = HBoxContainer.new()
		var t: Label = _rotulo_pz("%s · %s · (%d, %d)" % [String(Generador.ENEMIGOS[String(a["tipo"])]["titulo"]), _sala_de(a["c"]), int(a["c"].x), int(a["c"].y)], Color(0.92, 0.92, 0.92), 14)
		t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		fila.add_child(t)
		_boton(fila, "Quitar", _quitar_anadido.bind(i), "Quita este enemigo.")
		_lista_enemigos.add_child(fila)
	if n == 0:
		_lista_enemigos.add_child(_rotulo_pz("Ninguno todavía. Los que reparte el generador se piden en «Enemigos», en la pestaña Mapa.", Color(0.75, 0.75, 0.75), 12))


func _refrescar_cofres() -> void:
	if _lista_cofres == null or _mapa.is_empty():
		return
	_vaciar(_lista_cofres)
	_lista_cofres.add_child(_rotulo_pz("AÑADIR UN COFRE"))
	var cal: OptionButton = OptionButton.new()
	cal.add_item("(elige la calidad)")
	cal.set_item_metadata(0, "")
	for id in Generador.ORDEN_COFRES:
		cal.add_item(String(Generador.COFRES[id]["titulo"]))
		cal.set_item_metadata(cal.item_count - 1, String(id))
		if String(id) == _co_calidad:
			cal.select(cal.item_count - 1)
	cal.item_selected.connect(func(i: int) -> void:
		var elegida: String = String(cal.get_item_metadata(i))
		_herramienta("")
		_co_calidad = elegida
		_co_premio = ""
		if elegida != "":
			if Generador.COFRES[elegida]["premios"] is Dictionary:
				_co_premio = String((Generador.COFRES[elegida]["premios"] as Dictionary).keys()[0])
			_herramienta("poner:cofre"))
	_lista_cofres.add_child(cal)
	if _co_calidad == "comun":
		_lista_cofres.add_child(_rotulo_pz("Recompensa: SE SORTEA (oro, pociones, algún objeto). Para el mismo mapa sale siempre la misma; se ve abajo al ponerlo.", Color(0.92, 0.92, 0.92), 13))
	elif _co_calidad != "":
		_lista_cofres.add_child(_rotulo_pz("Recompensa:", Color(0.92, 0.92, 0.92), 13))
		var pr: OptionButton = OptionButton.new()
		var premios: Dictionary = Generador.COFRES[_co_calidad]["premios"]
		for clave in premios:
			pr.add_item(String(premios[clave]))
			pr.set_item_metadata(pr.item_count - 1, String(clave))
			if String(clave) == _co_premio:
				pr.select(pr.item_count - 1)
		pr.item_selected.connect(func(i: int) -> void: _co_premio = String(pr.get_item_metadata(i)))
		_lista_cofres.add_child(pr)
		if _co_calidad == "legendario":
			_lista_cofres.add_child(_rotulo_pz("Además de lo elegido da siempre 150 de oro y 2 pociones grandes.", Color(0.75, 0.75, 0.75), 12))
	_lista_cofres.add_child(_rotulo_pz(("▶ Haz clic en el mapa donde quieras el cofre %s. Sigue puesto: cada clic añade otro." % String(Generador.COFRES[_co_calidad]["titulo"]).to_lower())
		if _co_calidad != "" else "Elige la calidad y haz clic en el mapa. Un cofre ocupa su casilla: si ahí cortaría el paso, queda en la válida más cercana.",
		Color(0.4, 0.9, 1.0) if _co_calidad != "" else Color(0.75, 0.75, 0.75), 12))
	# Todos los cofres del mapa.
	var cofres: Array = (_mapa["objetos"] as Array).filter(func(o: Dictionary) -> bool: return TIPOS_COFRE.has(String(o["tipo"])))
	_lista_cofres.add_child(_rotulo_pz("\nCOFRES DEL MAPA (%d)" % cofres.size()))
	for o in cofres:
		var c: Vector2i = o["c"]
		var fila: HBoxContainer = HBoxContainer.new()
		var texto: String = "%s · %s · (%d, %d)" % [_mayus(String(ICONOS[String(o["tipo"])][3])), _sala_de(c), c.x, c.y]
		if o.has("anadido") and int(o["anadido"]) < _anadidos.size():
			texto += "\n   da: " + _premio_dicho(_anadidos[int(o["anadido"])])
		elif String(o["tipo"]) == "cofre_tesoro":
			texto += "\n   da: 60 de oro y una poción (lo pone el generador)"
		else:
			texto += "\n   da: la llave del tesoro (lo pone el generador)"
		var atado: Array = _enemigos_de_cofre(o)
		if not atado.is_empty():
			var n_pz: int = atado.filter(func(x) -> bool: return String(x).begins_with("pz")).size()
			var n_en: int = atado.size() - n_pz
			var partes_ap: PackedStringArray = PackedStringArray()
			if n_en > 0:
				partes_ap.append("al caer %s" % ("su enemigo" if n_en == 1 else "sus %d enemigos" % n_en))
			for x in atado:
				if String(x).begins_with("pz"):
					partes_ap.append("al resolver el puzle de la sala %s" % String(x).substr(2))
			texto += "\n   aparece %s (flecha verde)" % " y ".join(partes_ap)
		var t: Label = _rotulo_pz(texto, Color(0.92, 0.92, 0.92), 14)
		t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		fila.add_child(t)
		var botones: VBoxContainer = VBoxContainer.new()
		if o.has("anadido") and int(o["anadido"]) < _anadidos.size():
			# 24/11 (Pablo: «¿es posible editarlo? quiero cambiar este cofre a épico»): calidad y recompensa en su sitio, sin perder lo enlazado
			# (los enlaces nombran el añadido por su número, que no cambia).
			var ia: int = int(o["anadido"])
			var cal_e: OptionButton = OptionButton.new()
			for id in Generador.ORDEN_COFRES:
				cal_e.add_item(String(Generador.COFRES[id]["titulo"]))
				cal_e.set_item_metadata(cal_e.item_count - 1, String(id))
				if String(id) == String(_anadidos[ia]["tipo"]):
					cal_e.select(cal_e.item_count - 1)
			cal_e.tooltip_text = "Cambia la calidad de este cofre (se queda en su sitio y con lo que tenga enlazado)."
			cal_e.item_selected.connect(func(k: int) -> void: _editar_cofre(ia, String(cal_e.get_item_metadata(k)), ""))
			botones.add_child(cal_e)
			var prem_e = Generador.COFRES[String(_anadidos[ia]["tipo"])]["premios"]
			if prem_e is Dictionary:
				var pr_e: OptionButton = OptionButton.new()
				for clave in prem_e:
					pr_e.add_item(String(prem_e[clave]))
					pr_e.set_item_metadata(pr_e.item_count - 1, String(clave))
					if String(clave) == String(_anadidos[ia].get("premio", "")):
						pr_e.select(pr_e.item_count - 1)
				pr_e.tooltip_text = "Cambia la recompensa de este cofre."
				pr_e.item_selected.connect(func(k: int) -> void: _editar_cofre(ia, String(_anadidos[ia]["tipo"]), String(pr_e.get_item_metadata(k))))
				botones.add_child(pr_e)
			_boton(botones, "Quitar", _quitar_anadido.bind(ia), "Quita este cofre.")
		if not atado.is_empty():
			_boton(botones, "Que aparezca siempre", _soltar_cofre.bind(_extremo_de(o)), "Quita el enlace con sus enemigos: el cofre está a la vista desde el principio.")
		fila.add_child(botones)
		_lista_cofres.add_child(fila)
	_lista_cofres.add_child(_rotulo_pz("Para cambiar un cofre de sitio: pincel «mover» (abajo) y arrástralo.\nPara que un cofre APAREZCA AL CAER UN ENEMIGO o AL RESOLVER UN PUZLE (o limpiar un campamento): pincel «enlazar» (abajo), clic en el enemigo o en el puzle\n(una pieza suya o el suelo de su sala) y clic en el cofre. Con varias cosas enlazadas, aparece cuando se cumplen todas.", Color(0.75, 0.75, 0.75), 12))
	# 24/11 (Pablo: «¿cómo añado un barril aquí?»): el barril de pólvora. El fuego lo prende y a los 1,2 s explota: rompe muros agrietados,
	# columnas, jarrones y cajas a 2,6 u (algo más de una casilla: pegado al muro, NO en diagonal) y hiere a la jugadora (20) si está al lado.
	_lista_cofres.add_child(_rotulo_pz("\nBARRIL DE PÓLVORA"))
	var b_bar: Button = _boton(_lista_cofres, "Dejar de poner barriles" if _ba_activo else "Poner barriles", func() -> void:
		var poner: bool = not _ba_activo
		_herramienta("")
		_ba_activo = poner
		if poner:
			_herramienta("poner:barril"), "Clic en el mapa: un barril por clic.")
	b_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_lista_cofres.add_child(_rotulo_pz(("▶ Haz clic donde quieras cada barril. Para romper un muro agrietado, PEGADO a él por un lado (no en diagonal): su explosión llega a algo más de una casilla.")
		if _ba_activo else "Se prende con fuego y explota al poco: rompe muros agrietados y columnas de al lado y hiere a quien esté pegado. Ocupa su casilla.",
		Color(0.4, 0.9, 1.0) if _ba_activo else Color(0.75, 0.75, 0.75), 12))
	for i in range(_anadidos.size()):
		var a: Dictionary = _anadidos[i]
		if String(a["que"]) != "objeto":
			continue
		var fila_b: HBoxContainer = HBoxContainer.new()
		var t_b: Label = _rotulo_pz("Barril · %s · (%d, %d)" % [_sala_de(a["c"]), int(a["c"].x), int(a["c"].y)], Color(0.92, 0.92, 0.92), 14)
		t_b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		fila_b.add_child(t_b)
		_boton(fila_b, "Quitar", _quitar_anadido.bind(i), "Quita este barril.")
		_lista_cofres.add_child(fila_b)


## Las llegadas que tiene un nivel del juego: las `; pieza <nombre> entrada` de su mapa y las que crea por código.
func _llegadas_de(nivel: String) -> Array:
	var res: Array = []
	var ruta: String = HorneadorNivel.ruta_mapa(nivel)
	if ruta != "":
		for linea in FileAccess.get_file_as_string(ruta).split("\n"):
			var t: PackedStringArray = String(linea).strip_edges().substr(1).strip_edges().split(" ", false)
			if String(linea).begins_with(";") and t.size() >= 3 and t[0] == "pieza" and t[2] == "entrada" and not res.has(t[1]):
				res.append(t[1])
	for extra in LLEGADAS_POR_CODIGO.get(nivel, []):
		if not res.has(extra):
			res.append(extra)
	return res


func _fila_campo(lista: VBoxContainer, rotulo: String, control: Control) -> void:
	var fila: HBoxContainer = HBoxContainer.new()
	var r: Label = _rotulo_pz(rotulo, Color(0.92, 0.92, 0.92), 13)
	r.custom_minimum_size = Vector2(130, 0)
	r.autowrap_mode = TextServer.AUTOWRAP_OFF
	fila.add_child(r)
	control.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	fila.add_child(control)
	lista.add_child(fila)


func _refrescar_salidas() -> void:
	if _lista_salidas == null or _mapa.is_empty():
		return
	_vaciar(_lista_salidas)
	_lista_salidas.add_child(_rotulo_pz("AÑADIR UNA SALIDA"))
	var niveles: Array = load("res://nucleo/niveles.gd").ESCENAS.keys()
	niveles.sort()
	var niv: OptionButton = OptionButton.new()
	niv.add_item("(elige el nivel)")
	niv.set_item_metadata(0, "")
	for n in niveles:
		niv.add_item(String(n))
		niv.set_item_metadata(niv.item_count - 1, String(n))
		if String(n) == _sa_nivel:
			niv.select(niv.item_count - 1)
	niv.item_selected.connect(func(i: int) -> void:
		var elegido: String = String(niv.get_item_metadata(i))
		_herramienta("")
		_sa_nivel = elegido
		if elegido != "":
			var hay: Array = _llegadas_de(elegido)
			_sa_entrada = String(hay[0]) if not hay.is_empty() else "inicio"
			_herramienta("poner:salida"))
	_fila_campo(_lista_salidas, "Lleva a", niv)
	if _sa_nivel != "":
		var llegadas: Array = _llegadas_de(_sa_nivel)
		var escrito: LineEdit = LineEdit.new()
		escrito.text = _sa_entrada
		escrito.tooltip_text = "El nombre de la llegada del nivel de destino. Si no existe allí, el juego te deja en su punto de aparición."
		escrito.text_changed.connect(func(t: String) -> void: _sa_entrada = t)
		if not llegadas.is_empty():
			var ent: OptionButton = OptionButton.new()
			for l in llegadas:
				ent.add_item(String(l))
				if String(l) == _sa_entrada:
					ent.select(ent.item_count - 1)
			ent.item_selected.connect(func(i: int) -> void:
				_sa_entrada = ent.get_item_text(i)
				escrito.text = _sa_entrada)
			_fila_campo(_lista_salidas, "Entra allí por", ent)
			_fila_campo(_lista_salidas, "(o escríbela)", escrito)
		else:
			_fila_campo(_lista_salidas, "Entra allí por", escrito)
			_lista_salidas.add_child(_rotulo_pz("No he encontrado llegadas con nombre en el mapa de %s. Si el nombre no existe allí, el juego te deja en su punto de aparición." % _sa_nivel, Color(0.9, 0.78, 0.4), 12))
		var modo: OptionButton = OptionButton.new()
		modo.add_item("al pisarla")
		modo.set_item_metadata(0, "pisar")
		modo.add_item("pulsando E encima")
		modo.set_item_metadata(1, "usar")
		modo.select(1 if _sa_modo == "usar" else 0)
		modo.item_selected.connect(func(i: int) -> void: _sa_modo = String(modo.get_item_metadata(i)))
		_fila_campo(_lista_salidas, "Se activa", modo)
		var ancho: SpinBox = SpinBox.new()
		ancho.min_value = 1
		ancho.max_value = 4
		ancho.value = _sa_ancho
		ancho.tooltip_text = "Casillas seguidas que ocupa: 2 o 3 para una puerta ancha. Van de lado a lado; si no caben, de arriba abajo."
		ancho.value_changed.connect(func(v: float) -> void: _sa_ancho = int(v))
		_fila_campo(_lista_salidas, "Ancho (casillas)", ancho)
		var acc: OptionButton = OptionButton.new()
		for it in [["", "tal cual (solo la marca)"], ["sendero", "con sendero de losas"], ["boca", "boca en la pared de arriba"]]:
			acc.add_item(String(it[1]))
			acc.set_item_metadata(acc.item_count - 1, String(it[0]))
			if String(it[0]) == _sa_acceso:
				acc.select(acc.item_count - 1)
		acc.tooltip_text = "Para que se intuya que por ahí se sale.\n· Sendero: unas casillas de losas (basalto en la cueva) que llegan hasta la salida por el camino que viene del inicio.\n· Boca: excava un hueco de dos casillas hacia arriba en la pared de la sala más cercana al clic; la salida queda al fondo. Ocupa una casilla de ancho.\n  Si cerca no hay pared de arriba con roca detrás, se pone en el suelo con sendero y lo avisa."
		acc.item_selected.connect(func(i: int) -> void: _sa_acceso = String(acc.get_item_metadata(i)))
		_fila_campo(_lista_salidas, "Acceso", acc)
		var marca: CheckBox = CheckBox.new()
		marca.button_pressed = _sa_marca
		marca.text = "se ve en el suelo"
		marca.toggled.connect(func(si: bool) -> void: _sa_marca = si)
		_fila_campo(_lista_salidas, "Marca", marca)
		var lleg: LineEdit = LineEdit.new()
		lleg.text = _sa_llegada
		lleg.placeholder_text = "automático"
		lleg.tooltip_text = "Cómo se llama el punto por el que se entra AQUÍ viniendo de ese nivel. Es lo que otro nivel pone en su salida: <este nivel>:<este nombre>.\nLetras sin acento, cifras y «_». Vacío: llegada_m1, llegada_m2…"
		lleg.text_changed.connect(func(t: String) -> void: _sa_llegada = t)
		_fila_campo(_lista_salidas, "Llegada de aquí", lleg)
		_lista_salidas.add_child(_rotulo_pz("▶ Haz clic en el mapa donde quieras la salida a %s. Sigue puesta: cada clic añade otra." % _sa_nivel, Color(0.4, 0.9, 1.0), 12))
	else:
		_lista_salidas.add_child(_rotulo_pz("Elige a qué nivel lleva y haz clic en el mapa. Al pisarla (o al pulsar E, según elijas) el juego carga ese nivel con un fundido a negro. Junto a cada salida se pone su llegada: por donde se entra aquí viniendo de allí.", Color(0.75, 0.75, 0.75), 12))
	# Todas las salidas del mapa.
	var puestas: Array = []
	for o in _mapa["objetos"]:
		if String(o["tipo"]) == "salida" and not puestas.has(String(o["id"])):
			puestas.append(String(o["id"]))
	_lista_salidas.add_child(_rotulo_pz("\nSALIDAS DEL MAPA (%d)" % puestas.size()))
	for i in range(_anadidos.size()):
		var a: Dictionary = _anadidos[i]
		if String(a["que"]) != "salida":
			continue
		var fila: HBoxContainer = HBoxContainer.new()
		var t: Label = _rotulo_pz("→ %s · %s · (%d, %d)\n   %s%s · %s\n   llegada de aquí: «%s»" % [String(a["tipo"]), _sala_de(a["c"]), int(a["c"].x), int(a["c"].y),
			"al pisarla" if String(a.get("modo", "pisar")) == "pisar" else "pulsando E", "" if int(a.get("ancho", 1)) == 1 else " · %d casillas" % int(a["ancho"]),
			("con marca" if bool(a.get("marca", true)) else "sin marca") + String({"sendero": " · sendero de losas", "boca": " · boca en la pared"}.get(String(a.get("acceso", "")), "")),
			String(a.get("llegada", ""))], Color(0.92, 0.92, 0.92), 14)
		t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		fila.add_child(t)
		_boton(fila, "Quitar", _quitar_anadido.bind(i), "Quita esta salida y su llegada.")
		_lista_salidas.add_child(fila)
	for l in _mapa["lineas"]:
		var tl: PackedStringArray = String(l).substr(1).strip_edges().split(" ", false)
		if tl.size() >= 6 and tl[0] == "pieza" and tl[2] == "salida" and tl[1].begins_with("a_salida_"):
			_lista_salidas.add_child(_rotulo_pz("→ %s · %s · (%s, %s)\n   del campo «Salidas» de la pestaña Mapa (se cambia allí)" % [tl[5].trim_prefix("a="), _sala_de(Vector2i(tl[3].to_int(), tl[4].to_int())), tl[3], tl[4]],
				Color(0.8, 0.8, 0.8), 14))
	if puestas.is_empty():
		_lista_salidas.add_child(_rotulo_pz("Ninguna todavía.", Color(0.75, 0.75, 0.75), 12))
	_lista_salidas.add_child(_rotulo_pz("Para cambiar una salida de sitio: pincel «mover» (abajo) y arrástrala. Para que OTRO nivel pueda venir a este, este nivel tiene que estar en la lista de niveles del juego (nucleo/niveles.gd).", Color(0.75, 0.75, 0.75), 12))


## La recompensa de un cofre añadido, dicha para leerla.
func _premio_dicho(a: Dictionary) -> String:
	var calidad: String = String(a["tipo"])
	var premios = Generador.COFRES[calidad]["premios"]
	if premios is Dictionary and (premios as Dictionary).has(String(a.get("premio", ""))):
		return String(premios[String(a["premio"])]) + (" + 150 de oro y 2 pociones grandes" if calidad == "legendario" else "")
	return String(a.get("da", a.get("premio", "?"))).replace("+", " + ").replace(":", " × ").replace("tabla × cofre_pequeno", "una tirada de la tabla «cofre pequeño»") + " (sorteado)"


func _al_clicar(c: Vector2i) -> void:
	if _mapa.is_empty() or c.x < 1 or c.y < 1 or c.x > int(_mapa["ancho"]) - 2 or c.y > int(_mapa["alto"]) - 2:
		return
	if _vista.pincel.begins_with("poner:"):
		_fijar_por_retoque()                 # 3/12: poner algo a mano es un retoque: el primero fija el plano
	match _vista.pincel:
		"poner:enemigo":
			if _en_tipo != "":
				_anadidos.append({"que": "enemigo", "tipo": _en_tipo, "c": c})
				_decir("%s añadido en (%d, %d). Si ha quedado en otra casilla, lo explica el aviso amarillo de la derecha." % [String(Generador.ENEMIGOS[_en_tipo]["titulo"]), c.x, c.y])
				_sucio = true
		"poner:cofre":
			if _co_calidad != "":
				_anadidos.append({"que": "cofre", "tipo": _co_calidad, "premio": _co_premio, "c": c})
				_decir("Cofre %s añadido en (%d, %d). Si ha quedado en otra casilla, lo explica el aviso amarillo de la derecha." % [String(Generador.COFRES[_co_calidad]["titulo"]).to_lower(), c.x, c.y])
				_sucio = true
		"poner:barril":
			if _ba_activo:
				_anadidos.append({"que": "objeto", "tipo": "barril", "c": c})
				_decir("Barril añadido en (%d, %d). Si ha quedado en otra casilla, lo explica el aviso amarillo de la derecha." % [c.x, c.y])
				_sucio = true
		"poner:salida":
			if _sa_nivel != "" and _sa_entrada.strip_edges() != "":
				var destino: String = "%s:%s" % [_sa_nivel, _sa_entrada.strip_edges()]
				_anadidos.append({"que": "salida", "tipo": destino, "modo": _sa_modo, "ancho": _sa_ancho, "marca": _sa_marca, "llegada": _sa_llegada.strip_edges(), "acceso": _sa_acceso, "c": c})
				_decir("Salida a %s añadida en (%d, %d). Si ha quedado en otra casilla, lo explica el aviso amarillo de la derecha." % [destino, c.x, c.y])
				_sa_llegada = ""                             # el nombre de la llegada es de ESTA salida: la siguiente pide el suyo
				_sucio = true
			else:
				_decir("Falta el nombre de la llegada del nivel de destino.")
		"llevar":
			if _llevar_c.x >= 0:
				_mover_elemento(_llevar_c, c)
				_herramienta("")


## Cómo se nombra un elemento en un enlace enemigo → cofre: `a<n>` si es un añadido a mano; si no, la casilla donde lo puso el
## generador (la de antes de moverlo), para que el enlace no se pierda al mover.
func _extremo_de(o: Dictionary) -> String:
	if o.has("anadido"):
		return "a%d" % int(o["anadido"])
	var c: Vector2i = o["c"]
	for k in _movidos:
		if (_movidos[k] as Vector2i) == c:
			c = k
	return "%d,%d" % [c.x, c.y]


## Los enemigos de los que depende el cofre `o` (vacío si aparece siempre).
func _enemigos_de_cofre(o: Dictionary) -> Array:
	var cofre: String = _extremo_de(o)
	for ap in _apariciones:
		if String(ap["cofre"]) == cofre:
			return ap["enemigos"]
	return []


func _soltar_cofre(cofre: String) -> void:
	_fijar_por_retoque()
	for i in range(_apariciones.size() - 1, -1, -1):
		if String(_apariciones[i]["cofre"]) == cofre:
			_apariciones.remove_at(i)
	_decir("Ese cofre vuelve a estar a la vista desde el principio.")
	_sucio = true


## 24/11: cambia la calidad (y la recompensa) del cofre añadido número `i`, en su sitio. `premio` "" = el primero de la nueva calidad (o se sortea, en el común).
func _editar_cofre(i: int, calidad: String, premio: String) -> void:
	if i < 0 or i >= _anadidos.size() or String(_anadidos[i]["que"]) != "cofre" or not Generador.COFRES.has(calidad):
		return
	_fijar_por_retoque()
	var premios = Generador.COFRES[calidad]["premios"]
	if premio == "" and premios is Dictionary:
		premio = String(_anadidos[i].get("premio", "")) if (premios as Dictionary).has(String(_anadidos[i].get("premio", ""))) else String((premios as Dictionary).keys()[0])
	_anadidos[i]["tipo"] = calidad
	_anadidos[i]["premio"] = premio
	_decir("Cofre de (%d, %d): %s%s." % [int(_anadidos[i]["c"].x), int(_anadidos[i]["c"].y), String(Generador.COFRES[calidad]["titulo"]).to_lower(),
		(" · " + String(premios[premio])) if premios is Dictionary and (premios as Dictionary).has(premio) else " · recompensa sorteada"])
	_sucio = true


func _quitar_anadido(i: int) -> void:
	if i >= 0 and i < _anadidos.size():
		_fijar_por_retoque()
		# Los enlaces enemigo → cofre nombran los añadidos por su número: los que apuntan a este se quitan y los posteriores bajan uno.
		var renombrar: Callable = func(e: String) -> String:
			if e.begins_with("a") and e.substr(1).is_valid_int():
				var n: int = e.substr(1).to_int()
				return "" if n == i else ("a%d" % (n - 1) if n > i else e)
			return e
		for k in range(_apariciones.size() - 1, -1, -1):
			var ap: Dictionary = _apariciones[k]
			ap["cofre"] = renombrar.call(String(ap["cofre"]))
			var quedan: Array = []
			for en in ap["enemigos"]:
				var nuevo: String = renombrar.call(String(en))
				if nuevo != "":
					quedan.append(nuevo)
			ap["enemigos"] = quedan
			if String(ap["cofre"]) == "" or quedan.is_empty():
				_apariciones.remove_at(k)
		_anadidos.remove_at(i)
		_decir("Quitado.")
		_sucio = true


# --- pestaña «Puzles» ---

## Una sala, dicha como se ve en el mapa: su número (el que lleva pintado) y su tamaño.
func _nombre_sala(s: Dictionary) -> String:
	var r: Rect2i = s["rect"]
	return "Sala %d · %d × %d" % [int(s["id"]), r.size.x, r.size.y]


## Un desplegable de salas libres (sin papel: ni inicio, ni tesoro, ni llave, ni otro puzle). `primera` es el texto de la opción vacía.
func _desplegable_salas(primera: String, elegida: int = -1) -> OptionButton:
	var ob: OptionButton = OptionButton.new()
	ob.add_item(primera)
	ob.set_item_metadata(0, -1)
	for s in _mapa["salas"]:
		if String(s["rol"]) == "":
			ob.add_item(_nombre_sala(s))
			ob.set_item_metadata(ob.item_count - 1, int(s["id"]))
			if int(s["id"]) == elegida:
				ob.select(ob.item_count - 1)
	return ob


func _rotulo_pz(texto: String, color: Color = Color(0.95, 0.75, 0.35), tam: int = 13) -> Label:
	var t: Label = Label.new()
	t.text = texto
	t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	t.add_theme_color_override("font_color", color)
	t.add_theme_font_size_override("font_size", tam)
	return t


## Rehace la pestaña con lo que hay en el mapa: el formulario de añadir, los puzles puestos a mano (con «Mover a…» y «Quitar») y los
## que ha repartido el generador solo (con «Mover a…», que lo fija a mano en la sala elegida y descuenta uno de los automáticos).
func _refrescar_puzles() -> void:
	if _lista_puzles == null:
		return
	for h in _lista_puzles.get_children():
		_lista_puzles.remove_child(h)
		h.queue_free()
	var cat: Dictionary = Catalogo.todos()
	var puestos: Dictionary = _mapa["puzles"]
	# 24/11 (Pablo: «filtrar por las runas de la jugadora»): las runas con que se filtran los puzles. Salen del «Kit de la jugadora» (pestaña Mapa)
	# y aquí se marcan o desmarcan sueltas; «Las del kit» vuelve a las del kit.
	var runas: Array = Generador.runas_de(_par)
	_lista_puzles.add_child(_rotulo_pz("RUNAS DE LA JUGADORA (filtran los puzles)"))
	var glifos_todos: Array = []
	for kit in Lanzador3D.PROGRESIONES:
		for gl in (Lanzador3D.PROGRESIONES[kit] as Dictionary).get("glifos", []):
			if not glifos_todos.has(String(gl)):
				glifos_todos.append(String(gl))
	for grupo in [SELLOS_TODOS, glifos_todos]:
		var rejilla: GridContainer = GridContainer.new()
		rejilla.columns = 4
		for r in grupo:
			var cb: CheckBox = CheckBox.new()
			cb.text = String(r)
			cb.button_pressed = runas.has(String(r))
			cb.toggled.connect(func(si: bool) -> void: _cambiar_runa(String(r), si))
			rejilla.add_child(cb)
		_lista_puzles.add_child(rejilla)
	var fila_k: HBoxContainer = HBoxContainer.new()
	var t_k: Label = _rotulo_pz(("Las del kit «%s»." % String(_par.get("kit", "pruebas"))) if String(_par.get("runas", "")) == "" else "Elegidas a mano (no son las del kit).",
		Color(0.75, 0.75, 0.75), 12)
	t_k.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	fila_k.add_child(t_k)
	if String(_par.get("runas", "")) != "":
		_boton(fila_k, "Las del kit", func() -> void:
			_par["runas"] = ""
			_sucio = true, "Vuelve a las runas del kit elegido en la pestaña Mapa.")
	_lista_puzles.add_child(fila_k)
	_boton(_lista_puzles, "Recargar catálogo", _recargar_catalogo, "Vuelve a leer herramientas/generador_mapas/catalogo/*.txt (tras editar una plantilla) y regenera el mapa.")
	# 3/12 (fase 3): las plantillas se editan, se crean y se comprueban sin salir de la herramienta.
	var fila_pl: HBoxContainer = HBoxContainer.new()
	_boton(fila_pl, "Editar plantilla…", func() -> void:
		if _pz_que == "" or not cat.has(_pz_que):
			_decir("Elige primero en «Añadir un puzle» (abajo) el puzle cuya plantilla quieres editar.")
		else:
			_editar_plantilla(_pz_que), "Abre en el EDITOR DE PLANTILLAS la plantilla elegida en «Añadir un puzle» (abajo): su texto, lo que tiene mal, una vista previa\ny pinceles para su plano. También se abre desde el panel de una sala («Abrir en el editor de plantillas»).")
	_boton(fila_pl, "Nueva plantilla…", _pedir_nueva_plantilla, "Crea una plantilla NUEVA: pide su id y la abre en el editor con la cabecera mínima (catalogo, titulo, tipo, validacion) y un plano de 7 × 7.\nNo se escribe nada hasta «Guardar».")
	_boton(fila_pl, "Comprobar plantillas", _comprobar_plantillas, "Comprueba TODO el catálogo como herramientas/comprobar_plantillas.gd (lo mismo, aquí): símbolos, directivas, piezas fuera del plano o sobre pared,\nlíneas que el juego no acepta, a qué no se llega andando, activadores… y enseña el resumen y los hallazgos por plantilla, con «Abrir en el editor».")
	_lista_puzles.add_child(fila_pl)
	# 3/12 (fase 3): el rango de DIFICULTAD del reparto automático (`dificultad`, `solo_con_dificultad`).
	_lista_puzles.add_child(_rotulo_pz("\nDIFICULTAD DEL REPARTO AUTOMÁTICO"))
	var rango: Vector2i = Generador.rango_dificultad(_par.get("dificultad", []))
	var fila_d: HBoxContainer = HBoxContainer.new()
	fila_d.add_child(_rotulo_pz("De", Color(0.92, 0.92, 0.92), 13))
	var d_min: SpinBox = SpinBox.new()
	var d_max: SpinBox = SpinBox.new()
	for sb in [d_min, d_max]:
		(sb as SpinBox).min_value = 1
		(sb as SpinBox).max_value = 5
		(sb as SpinBox).step = 1
	d_min.value = rango.x if rango.x > 0 else 1
	d_max.value = rango.y if rango.y > 0 else 5
	d_min.tooltip_text = "Dificultad MÍNIMA (1 = muy fácil … 5 = muy difícil) de los puzles que el generador reparte SOLO. Los puestos a mano no se filtran."
	d_max.tooltip_text = "Dificultad MÁXIMA de los puzles que el generador reparte solo."
	fila_d.add_child(d_min)
	fila_d.add_child(_rotulo_pz("a", Color(0.92, 0.92, 0.92), 13))
	fila_d.add_child(d_max)
	var solo_d: CheckBox = CheckBox.new()
	solo_d.text = "solo con dificultad"
	solo_d.button_pressed = bool(_par.get("solo_con_dificultad", false))
	solo_d.tooltip_text = "Marcado: el reparto automático deja fuera los puzles que no dicen su dificultad (`; dificultad` en su texto).\nDesmarcado: los que no la dicen pasan siempre."
	fila_d.add_child(solo_d)
	var aplicar_d: Callable = func() -> void: _poner_dificultad(int(d_min.value), int(d_max.value), solo_d.button_pressed)
	d_min.value_changed.connect(func(_v: float) -> void: aplicar_d.call())
	d_max.value_changed.connect(func(_v: float) -> void: aplicar_d.call())
	solo_d.toggled.connect(func(_si: bool) -> void: aplicar_d.call())
	_lista_puzles.add_child(fila_d)
	var n_con: int = 0
	for cid_d in cat:
		n_con += 1 if int(cat[cid_d].get("dificultad", 0)) > 0 else 0
	_lista_puzles.add_child(_rotulo_pz("Solo filtra lo que el generador reparte solo (con `v: 2`). %d de %d puzles dicen su dificultad; los demás pasan siempre, salvo con «solo con dificultad»." % [n_con, cat.size()], Color(0.75, 0.75, 0.75), 12))
	_lista_puzles.add_child(_rotulo_pz("\nAÑADIR UN PUZLE"))
	# Buscador (24/11): filtra por título, id y lo que pide. «Incluir los que no se resuelven» = la búsqueda a mano para lo que pide runas que aún no hay.
	var busca: LineEdit = LineEdit.new()
	busca.placeholder_text = "Buscar (vagoneta, fuego, placa…)"
	busca.text = _pz_busca
	busca.clear_button_enabled = true
	_lista_puzles.add_child(busca)
	var todos_cb: CheckBox = CheckBox.new()
	todos_cb.text = "Incluir los que NO se resuelven con estas runas (⚠)"
	todos_cb.button_pressed = _pz_todos
	_lista_puzles.add_child(todos_cb)
	var que: OptionButton = OptionButton.new()
	var rellenar: Callable = func() -> void:
		que.clear()
		que.add_item("(elige un puzle)")
		que.set_item_metadata(0, "")
		var ids: Array = cat.keys()
		ids.sort()
		var t: String = _pz_busca.strip_edges().to_lower()
		var fuera: int = 0
		for cid in ids:
			var e: Dictionary = cat[cid]
			if Catalogo.es_lugar(e):
				continue                           # 3/12 (fase 2): los lugares únicos tienen su propia sección («LUGARES ÚNICOS», más abajo)
			var vale: bool = Catalogo.se_puede(e, runas)
			if t != "" and not ("%s %s %s %s" % [String(cid), String(e["titulo"]), String(e["pide"]), Catalogo.necesita_dicho(e)]).to_lower().contains(t):
				continue
			if not vale and not _pz_todos:
				fuera += 1
				continue
			var val: String = String(e.get("validacion", "pendiente"))
			que.add_item("%s %s%s%s%s" % [String(Catalogo.MARCA_VALIDACION.get(val, "○")), "" if vale else "⚠ ", "⚔ " if Catalogo.es_combate(e) else "", String(e["titulo"]),      # ⚔ = sala de combate (30/11)
				(" · dif. %d" % int(e.get("dificultad", 0))) if int(e.get("dificultad", 0)) > 0 else ""])                                                                       # 3/12: y su dificultad
			que.set_item_metadata(que.item_count - 1, String(cid))
			var nec: String = Catalogo.necesita_dicho(e)
			que.set_item_tooltip(que.item_count - 1, "%s · tipo «%s» · necesita %s · %d × %d casillas\nPlaytest: %s%s%s" % [String(cid), String(e["tipo"]),
				nec if nec != "" else "ninguna runa (empujar)", int(e["ancho"]), int(e["alto"]), val,
				("\n· " + "\n· ".join(PackedStringArray(e.get("notas", [])))) if not (e.get("notas", []) as Array).is_empty() else "",
				"" if vale else "\n⚠ NO se puede resolver con las runas elegidas: el generador lo pone, pero avisa."])
			if String(cid) == _pz_que:
				que.select(que.item_count - 1)
		# El campamento goblin y las salas del jefe, como un puzle más (salas de enemigos temáticas).
		var extra: Array = [[Generador.CAMPAMENTO, Generador.CAMPAMENTO_TITULO, "Campamento goblin: empalizada con puerta que arde, fogata, torre, tiendas, guardias (y chamán si es grande), vigía y cofre épico al limpiarlo.\nNecesita una sala de %d × %d o más." % [Generador.CAMP_LADO_MIN.x, Generador.CAMP_LADO_MIN.y]]]
		for jid in Generador.JEFES:
			extra.append([String(jid), String(Generador.JEFES[jid]["titulo"]), "Arena de un enemigo grande con vigía y cofre legendario al vencerlo. Sala de %d × %d o más." % [Generador.JEFE_LADO_MIN.x, Generador.JEFE_LADO_MIN.y]])
		for x in extra:
			if t != "" and not String(x[1]).to_lower().contains(t):
				continue
			que.add_item(String(x[1]))
			que.set_item_metadata(que.item_count - 1, String(x[0]))
			que.set_item_tooltip(que.item_count - 1, String(x[2]))
			if _pz_que == String(x[0]):
				que.select(que.item_count - 1)
		if fuera > 0:
			que.add_item("(%d más no se resuelven con estas runas: marca «Incluir…»)" % fuera)
			que.set_item_metadata(que.item_count - 1, "")
			que.set_item_disabled(que.item_count - 1, true)
	rellenar.call()
	busca.text_changed.connect(func(nuevo: String) -> void:
		_pz_busca = nuevo
		rellenar.call())
	todos_cb.toggled.connect(func(si: bool) -> void:
		_pz_todos = si
		rellenar.call())
	que.item_selected.connect(func(i: int) -> void: _pz_que = String(que.get_item_metadata(i)))
	_lista_puzles.add_child(que)
	var fila_a: HBoxContainer = HBoxContainer.new()
	var donde: OptionButton = _desplegable_salas("(elige una sala)", _pz_sala)
	donde.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	donde.item_selected.connect(func(i: int) -> void: _pz_sala = int(donde.get_item_metadata(i)))
	fila_a.add_child(donde)
	_boton(fila_a, "Añadir", _pz_anadir, "Pone el puzle elegido en la sala elegida. Si no cabe, se excava la roca de alrededor; si ni así, lo dice abajo.")
	_lista_puzles.add_child(fila_a)
	_lista_puzles.add_child(_rotulo_pz("El número de cada sala es el que lleva pintado en el mapa. Solo salen las salas corrientes: una sala lleva un puzle como mucho.", Color(0.75, 0.75, 0.75), 12))
	_seccion_lugares(cat)
	# Puestos a mano.
	_lista_puzles.add_child(_rotulo_pz("\nPUESTOS A MANO (%d)" % _puzles.size()))
	var a_mano: Array = _puzles.keys()
	a_mano.sort()
	for sid in a_mano:
		var cid: String = String(_puzles[sid])
		var bien: bool = String(puestos.get(int(sid), "")) == cid
		_lista_puzles.add_child(_fila_puzle(int(sid), cid, true, bien))
	if _puzles.is_empty():
		_lista_puzles.add_child(_rotulo_pz("Ninguno todavía.", Color(0.75, 0.75, 0.75), 12))
	# Repartidos por el generador.
	var solos: Array = []
	for sid in puestos:
		if not _puzles.has(sid):
			solos.append(sid)
	solos.sort()
	_lista_puzles.add_child(_rotulo_pz("\nREPARTIDOS SOLOS (%d)" % solos.size()))
	for sid in solos:
		_lista_puzles.add_child(_fila_puzle(int(sid), String(puestos[sid]), false, true))
	if solos.is_empty():
		_lista_puzles.add_child(_rotulo_pz("Ninguno. Su número se pide en «Puzles repartidos solos», en la pestaña Mapa.", Color(0.75, 0.75, 0.75), 12))


## La fila de un puzle: dónde está, «Mover a…» y «Quitar».
func _fila_puzle(sid: int, cid: String, a_mano: bool, bien: bool) -> Control:
	var cat: Dictionary = Catalogo.todos()
	var caja: VBoxContainer = VBoxContainer.new()
	var titulo: String = String(cat[cid]["titulo"]) if cat.has(cid) else (Generador.CAMPAMENTO_TITULO if cid == Generador.CAMPAMENTO else
		(String(Generador.JEFES[cid]["titulo"]) if Generador.JEFES.has(cid) else cid))
	if cat.has(cid) and not Catalogo.se_puede(cat[cid], Generador.runas_de(_par)):
		titulo = "⚠ " + titulo + " (pide " + Catalogo.necesita_dicho(cat[cid]) + ")"
	if cat.has(cid):
		titulo = String(Catalogo.MARCA_VALIDACION.get(String(cat[cid].get("validacion", "pendiente")), "○")) + " " + titulo
		if int(cat[cid].get("dificultad", 0)) > 0:
			titulo += " · dif. %d" % int(cat[cid]["dificultad"])          # 3/12 (fase 3)
	var sala_txt: String = "Sala %d" % sid
	for s in _mapa["salas"]:
		if int(s["id"]) == sid:
			sala_txt = _nombre_sala(s)
	caja.add_child(_rotulo_pz(("%s — %s" % [sala_txt, titulo]) if bien else ("✖ %s — %s: NO se ha podido poner (mira el aviso amarillo de la derecha)" % [sala_txt, titulo]),
		Color(0.92, 0.92, 0.92) if bien else Color(1.0, 0.48, 0.42), 14))
	var fila: HBoxContainer = HBoxContainer.new()
	var mover: OptionButton = _desplegable_salas("Mover a…")
	mover.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mover.tooltip_text = "Lleva este puzle a otra sala corriente." if a_mano else "Lo lleva a la sala elegida y lo deja puesto a mano (se descuenta uno de «Puzles repartidos solos»)."
	mover.item_selected.connect(func(i: int) -> void: _pz_mover(sid, cid, int(mover.get_item_metadata(i)), a_mano))
	fila.add_child(mover)
	if a_mano:
		_boton(fila, "Quitar", func() -> void: _pz_quitar(sid), "Quita este puzle de su sala.")
	caja.add_child(fila)
	return caja


## 24/11: marca o desmarca una runa suelta. Si el resultado es justo el kit, vuelve a «las del kit» (runas = "").
func _cambiar_runa(r: String, si: bool) -> void:
	var actuales: Array = Generador.runas_de(_par)
	if si and not actuales.has(r):
		actuales.append(r)
	elif not si:
		actuales.erase(r)
	var del_kit: Array = Generador.runas_de({"kit": _par.get("kit", "pruebas"), "runas": ""})
	var iguales: bool = actuales.size() == del_kit.size() and actuales.all(func(x) -> bool: return del_kit.has(x))
	_par["runas"] = "" if iguales else ",".join(PackedStringArray(actuales))
	_sucio = true


## 3/12 (fase 3): el rango de dificultad del reparto automático. De 1 a 5 sin «solo con dificultad» = sin filtro (las claves no se guardan).
func _poner_dificultad(dmin: int, dmax: int, solo: bool) -> void:
	var a: int = clampi(mini(dmin, dmax), 1, 5)
	var b: int = clampi(maxi(dmin, dmax), 1, 5)
	var antes: String = var_to_str([_par.get("dificultad"), _par.get("solo_con_dificultad")])
	if a == 1 and b == 5 and not solo:
		_par.erase("dificultad")
	else:
		_par["dificultad"] = [a, b]
	if solo:
		_par["solo_con_dificultad"] = true
	else:
		_par.erase("solo_con_dificultad")
	if var_to_str([_par.get("dificultad"), _par.get("solo_con_dificultad")]) == antes:
		return
	_sucio = true
	_decir("Reparto automático: %s%s." % ["cualquier dificultad" if a == 1 and b == 5 else "dificultad de %d a %d" % [a, b], ", solo puzles que dicen su dificultad" if solo else ""])


func _pz_anadir() -> void:
	if _pz_que == "" or _pz_sala < 0:
		_decir("Elige primero un puzle y una sala.")
		return
	_fijar_por_retoque()
	_puzles[_pz_sala] = _pz_que
	_decir("Puzle «%s» pedido para la sala %d." % [_pz_que, _pz_sala])
	_pz_sala = -1
	_sucio = true


func _pz_mover(de: int, cid: String, a: int, a_mano: bool) -> void:
	if a < 0 or a == de:
		return
	_fijar_por_retoque()
	if a_mano:
		_puzles.erase(de)
	else:
		# Era de los repartidos solos: pasa a estar puesto a mano y se pide uno menos de los automáticos, para que no salga otro en su lugar.
		_par["puzles"] = maxi(0, int(_par["puzles"]) - 1)
		_poner_control("puzles", _par["puzles"])
	_puzles[a] = cid
	_decir("Puzle «%s» movido de la sala %d a la sala %d." % [cid, de, a])
	_sucio = true


func _pz_quitar(sid: int) -> void:
	if _puzles.has(sid):
		_fijar_por_retoque()
		_puzles.erase(sid)
		_decir("Puzle quitado de la sala %d." % sid)
		_sucio = true


# --- hornear ---

## Botón «Hornear»: exporta el mapa que se ve y lo convierte en `Nivel_<Nombre>.tscn`, el nivel editable en Godot. Lo hace otro proceso
## sin ventana (hornear_generado.gd), que abre el nivel y llama al `hornear()` de la maqueta: lo mismo que F9 dentro del juego.
func _hornear() -> void:
	if _pid_horno > 0:
		_decir("Ya se está horneando «%s»: espera a que acabe." % _nombre_horno)
		return
	if _sucio:
		_regenerar()
	var nombre: String = String(_par["nombre"])
	var mal: String = Exportador.nombre_valido(nombre)
	if mal != "":
		_decir("No se hornea: " + mal)
		return
	var errores: PackedStringArray = Exportador.validar(_mapa)
	if not errores.is_empty():
		_decir("No se hornea: el mapa no pasa la validación (%s)" % errores[0])
		return
	var est: Dictionary = Exportador.estado_destino(nombre)
	if String(est["horneado"]) != "":
		_decir("«%s» ya está horneado: edítalo en Godot (%s). Para hornear otro mapa, cambia el «Nombre del nivel»." % [nombre, String(est["horneado"])])
		return
	var txt: String = "Se exporta «%s» y se convierte en mundo/datos_nivel/Nivel_%s.tscn, editable en Godot.\n\n" % [nombre, nombre]
	txt += "· Es el último paso: con el nivel horneado, esta herramienta ya no vuelve a exportar ese nombre (no pisa tus ediciones).\n"
	txt += "· En el .tscn se editan las paredes y el decorado. El suelo, los enemigos y los puzles siguen saliendo de mapas/%s.txt.\n" % nombre
	_confirmar.title = "Hornear"
	_confirmar.ok_button_text = "Hornear"
	_confirmar.dialog_text = txt
	_tras_confirmar = _hacer_hornear
	_confirmar.popup_centered()


func _hacer_hornear() -> void:
	var res: Dictionary = Exportador.exportar(_mapa)
	if not bool(res["ok"]):
		_decir("NO horneado: " + String(res["error"]))
		return
	_nombre_horno = String(_par["nombre"])
	_pid_horno = OS.create_process(OS.get_executable_path(), ["--headless", "--path", ProjectSettings.globalize_path("res://"),
		"--script", "res://herramientas/generador_mapas/hornear_generado.gd", "--", _nombre_horno])
	if _pid_horno <= 0:
		_pid_horno = 0
		_decir("Exportado, pero no se pudo lanzar el horneado. A mano: abre el nivel con «Probar en el juego» y pulsa F9.")
		return
	_decir("HORNEANDO «%s»… tarda unos segundos (otro proceso abre el nivel sin ventana y lo guarda)." % _nombre_horno)


func _fin_hornear() -> void:
	_pid_horno = 0
	var est: Dictionary = Exportador.estado_destino(_nombre_horno)
	if String(est["horneado"]) != "":
		_decir("Horneado: %s. Ábrelo en el editor de Godot para retocarlo; «Probar en el juego» lo abre ya horneado." % String(est["horneado"]))
	else:
		_decir("El horneado de «%s» no ha dejado el archivo. A mano: «Probar en el juego» y F9 dentro del nivel (el aviso sale en su pantalla)." % _nombre_horno)
	_sucio = true                  # el resumen pasa a decir que ya está horneado


# --- abrir un mapa generado ---

## 2/12: ¿es un mapa temporal o una copia de seguridad? Esos no se ofrecen en «Abrir mapa generado»: los temporales son los de los comprobadores
## (`CatComp<pid>_P<n>`, `CatDemo…`) y las copias las deja el exportador al sobrescribir (`<Nombre>_copia_<fecha>`).
func _es_temporal_o_copia(nombre: String) -> bool:
	return nombre.contains("_copia_") or nombre.begins_with("CatComp") or nombre.begins_with("CatDemo") or nombre.begins_with(PREFIJO_JUGAR) \
		or nombre.begins_with(EditorPlantilla.PREFIJO_PRUEBA) or nombre.begins_with("Tmp")      # 3/12: y los temporales (Tmp…: «Jugar desde aquí», «Probar esta plantilla», pruebas)


## Los mapas que exportó esta herramienta y se pueden abrir: sin copias ni temporales, el más recientemente modificado primero.
func _mapas_abribles() -> PackedStringArray:
	var con_fecha: Array = []
	var d: DirAccess = DirAccess.open(Exportador.DIR_MAPAS)
	if d != null:
		for f in d.get_files():
			if f.ends_with(".txt") and not _es_temporal_o_copia(f.get_basename()) and FileAccess.get_file_as_string(Exportador.DIR_MAPAS + f).contains(Exportador.MARCA):
				con_fecha.append([f.get_basename(), FileAccess.get_modified_time(Exportador.DIR_MAPAS + f)])
	con_fecha.sort_custom(func(a: Array, b: Array) -> bool: return int(a[1]) > int(b[1]) or (int(a[1]) == int(b[1]) and String(a[0]) < String(b[0])))
	var res: PackedStringArray = PackedStringArray()
	for x in con_fecha:
		res.append(String(x[0]))
	return res


## Se llama cada vez que se despliega el menú (`about_to_popup`): así sale lo que se exportó hace un momento.
func _llenar_abrir() -> void:
	var menu: PopupMenu = _abrir.get_popup()
	menu.clear()
	for nombre in _mapas_abribles():
		menu.add_item(nombre)
		menu.set_item_metadata(menu.item_count - 1, nombre)
	if menu.item_count == 0:
		menu.add_item("(todavía no hay ninguno)")
		menu.set_item_disabled(0, true)


func _al_abrir(id: int) -> void:
	var menu: PopupMenu = _abrir.get_popup()
	var i: int = menu.get_item_index(id)
	_abrir_mapa(String(menu.get_item_metadata(i)) if menu.get_item_metadata(i) != null else menu.get_item_text(i))


## Recupera los parámetros y los retoques de un mapa exportado por la herramienta. Devuelve false si no guarda sus parámetros.
func _abrir_mapa(nombre: String) -> bool:
	return _abrir_texto(FileAccess.get_file_as_string(Exportador.ruta_mapa(nombre)), nombre)


## 3/12: abrir desde el TEXTO de un .txt (lo usa `_abrir_mapa`, y la prueba sin escribir nada en el proyecto). Recupera también el plano fijado (`; plano`: el
## candado queda como estaba al exportar) y los retoques sin sitio (dentro de los parámetros, CLAVE_SIN_SITIO).
func _abrir_texto(texto: String, nombre: String) -> bool:
	var par: Dictionary = Exportador._tipar(Exportador.parametros_de(texto))
	if par.is_empty():
		_decir("%s no guarda sus parámetros: no se puede abrir." % nombre)
		return false
	_par = Generador.parametros_defecto()
	_par.merge(par, true)
	for k in _avanzados:
		if _par.has(k):
			var serie: Variant = (_avanzados[k] as Dictionary)["serie"]       # el JSON devuelve los números como decimales: cada uno a su tipo, para que el texto exportado no cambie
			if serie is int:
				_par[k] = int(_par[k])
			elif serie is float:
				_par[k] = float(_par[k])
	_retoques = Exportador.retoques_de(texto)
	_enlaces = Exportador.enlaces_de(texto)
	_puzles = Exportador.puzles_de(texto)
	_movidos = Exportador.movidos_de(texto)
	_anadidos = Exportador.anadidos_de(texto)
	_apariciones = Exportador.apariciones_de(texto)
	if _par.has(CLAVE_SIN_SITIO):
		_par[CLAVE_SIN_SITIO] = Exportador._enteros(_par[CLAVE_SIN_SITIO])      # (el JSON devuelve los números como decimales)
	_plano = Exportador.plano_de(texto)
	_reanclar_pendiente = false
	_sala_sel = -1
	# 3/12 (fase 2): la receta viaja en los parámetros; si es igual a una guardada, el desplegable la nombra. El deshacer del editor empieza de cero.
	_receta_aparcada = {}
	_receta_nombre = _nombre_de_receta(_par.get("receta", {}) if _par.get("receta") is Dictionary else {})
	_editor.poner_receta(_par.get("receta", {}) if _par.get("receta") is Dictionary else {})
	_editor._deshacer.clear()
	_editor._rehacer.clear()
	_poner_controles()
	_actualizar_candado()
	_decir("Abierto %s: mismos parámetros, semilla y retoques con los que se exportó%s%s." % [nombre, " · forma BLOQUEADA" if not _plano.is_empty() else " · forma libre",
		"" if _es_v2() else " · mapa antiguo (un solo dado: mira el aviso de la derecha)"])
	_sucio = true
	return true


# =====================================================================================================================
#  Fase 2 (3/12): el recorrido lo dibuja Pablo
# =====================================================================================================================

## La fila «Receta» de la sección RECORRIDO (pestaña Mapa): desplegable de recetas guardadas, «Nueva», «Guardar receta», «Guardar como…» y «Editar recorrido».
func _fila_receta(lista: VBoxContainer, alg: String) -> void:
	var caja: VBoxContainer = VBoxContainer.new()
	caja.add_theme_constant_override("separation", 4)
	caja.add_child(_rotulo_pz("Dibuja el recorrido en el editor: cajas = salas (inicio, puzle, lugar, combate…), líneas = pasos con su cierre (llave, barrera…).\nEl generador pone una sala por caja, unidas como dicen las líneas, y las rellena.", Color(0.75, 0.75, 0.75), 12))
	var f1: HBoxContainer = HBoxContainer.new()
	var r: Label = Label.new()
	r.text = "Receta"
	r.custom_minimum_size = Vector2(175, 0)
	f1.add_child(r)
	_sel_receta = OptionButton.new()
	_sel_receta.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_sel_receta.tooltip_text = "Las recetas guardadas (herramientas/generador_mapas/recetas/). Elegir una la carga en este mapa (si la forma está bloqueada, desbloquéala antes).\nLa receta del mapa viaja también dentro de su .txt: «Abrir» la recupera aunque no esté guardada aparte."
	_sel_receta.item_selected.connect(func(i: int) -> void:
		var n: String = String(_sel_receta.get_item_metadata(i))
		if n != "":
			_elegir_receta(n))
	f1.add_child(_sel_receta)
	_boton(f1, "Nueva", func() -> void: _poner_receta_desde_fuera(EditorRecorrido.receta_nueva(), ""), "Empieza una receta nueva: un inicio unido a una sala corriente. Ctrl+Z la deshace.")
	caja.add_child(f1)
	var f2: HBoxContainer = HBoxContainer.new()
	_boton(f2, "Guardar receta", _guardar_receta, "Guarda la receta con su nombre (la primera vez pregunta cuál). Así se puede usar en otros mapas.")
	_boton(f2, "Guardar como…", _pedir_guardar_como, "Guarda la receta con otro nombre.")
	# 3/12 (paso 1): un solo camino para cerrar el editor (su cabecera, «Cerrar editor»): este botón solo lo abre (y abierto, se apaga diciendo dónde se cierra).
	_btn_editar = _boton(f2, "Editar recorrido", func() -> void: _mostrar_editor(true), "")
	_btn_editar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	caja.add_child(f2)
	_resumen_receta = _rotulo_pz("", Color(0.75, 0.75, 0.75), 12)
	caja.add_child(_resumen_receta)
	lista.add_child(caja)
	_filas.append([caja, alg, ""])


func _receta_actual() -> Dictionary:
	return _par.get("receta", {}) if _par.get("receta") is Dictionary else {}


static func _receta_igual(a: Dictionary, b: Dictionary) -> bool:
	return JSON.stringify(Exportador._enteros(a), "", true) == JSON.stringify(Exportador._enteros(b), "", true)


## El nombre de la receta guardada que es igual a esta ("" si ninguna).
func _nombre_de_receta(r: Dictionary) -> String:
	if r.is_empty():
		return ""
	for n in Exportador.recetas():
		if _receta_igual(r, Exportador.leer_receta(n)):
			return n
	return ""


## El desplegable de recetas, el resumen y el texto de «Editar recorrido».
func _refrescar_receta_ui() -> void:
	if _sel_receta == null:
		return
	var r: Dictionary = _receta_actual()
	var guardada: bool = _receta_nombre != "" and _receta_igual(r, Exportador.leer_receta(_receta_nombre))
	_sel_receta.clear()
	_sel_receta.add_item("(receta sin guardar)" if _receta_nombre == "" else ("«%s» con cambios sin guardar" % _receta_nombre if not guardada else "(elige una receta)"))
	_sel_receta.set_item_metadata(0, "")
	for n in Exportador.recetas():
		_sel_receta.add_item(n)
		_sel_receta.set_item_metadata(_sel_receta.item_count - 1, n)
		if guardada and n == _receta_nombre:
			_sel_receta.select(_sel_receta.item_count - 1)
	if not guardada:
		_sel_receta.select(0)
	if _resumen_receta != null:
		var v: Dictionary = _editor.validacion()
		var n_err: int = 0
		for x in v["culpables"]["lista"]:
			n_err += 1 if String(x["tipo"]) == "error" else 0
		_resumen_receta.text = "%d cajas · %d uniones · %s" % [(r.get("nodos", []) as Array).size(), (r.get("uniones", []) as Array).size(),
			"✔ receta válida" if n_err == 0 else "✖ %d errores (míralos en el editor)" % n_err]
		_resumen_receta.add_theme_color_override("font_color", Color(0.5, 0.85, 0.55) if n_err == 0 else Color(1.0, 0.5, 0.42))
	if _btn_editar != null:
		_btn_editar.disabled = _editor.visible
		_btn_editar.tooltip_text = ("El editor del recorrido ya está abierto, encima del mapa. Se cierra con «Cerrar editor», en su cabecera." if _editor.visible else
			"Abre el EDITOR DEL RECORRIDO, encima del mapa: cajas que se arrastran, líneas entre ellas, el cierre de cada paso y lo que lo abre.\nSe cierra con «Cerrar editor», en su cabecera.")


func _elegir_receta(nombre: String) -> bool:
	var r: Dictionary = Exportador.leer_receta(nombre)
	if r.is_empty():
		_decir("No se ha podido leer la receta «%s» (%s)." % [nombre, Exportador.ruta_receta(nombre)])
		_refrescar_receta_ui()
		return false
	return _poner_receta_desde_fuera(r, nombre)


## Una receta entera de fuera (una guardada o «Nueva»). Es un cambio de forma: con el plano fijado no se hace.
func _poner_receta_desde_fuera(r: Dictionary, nombre: String) -> bool:
	var vieja: Dictionary = _receta_actual()
	var forma: bool = EditorRecorrido.firma_forma(r) != EditorRecorrido.firma_forma(vieja)
	if forma and not _plano.is_empty():
		_decir("La forma está bloqueada: desbloquéala (botón «Forma bloqueada», abajo) para cambiar de receta.")
		_refrescar_receta_ui()
		return false
	_editor.poner_receta(r, true)
	_receta_nombre = nombre
	_al_cambiar_receta(r.duplicate(true), forma, EditorRecorrido.pares_entre(vieja, r))
	_decir(("Receta «%s» cargada." % nombre) if nombre != "" else "Receta nueva: un inicio y una sala. Añade cajas en el editor del recorrido.")
	return true


func _guardar_receta() -> void:
	if _receta_nombre == "":
		_pedir_guardar_como()
		return
	_guardar_receta_como(_receta_nombre)


func _pedir_guardar_como() -> void:
	_le_guardar.text = _receta_nombre if _receta_nombre != "" else String(_par["nombre"]).to_lower()
	_dlg_guardar.popup_centered()
	_le_guardar.grab_focus()


func _guardar_receta_como(nombre: String) -> bool:
	nombre = nombre.strip_edges()
	var r: Dictionary = _receta_actual()
	if r.is_empty():
		_decir("No hay receta que guardar (elige el algoritmo «Recorrido»).")
		return false
	var mal: String = Exportador.escribir_receta(nombre, r)
	if mal != "":
		_decir("No se ha guardado la receta: " + mal)
		return false
	_receta_nombre = nombre
	_refrescar_receta_ui()
	_decir("Receta guardada en %s." % Exportador.ruta_receta(nombre))
	return true


func _mostrar_editor(si: bool) -> void:
	_editor.visible = si and String(_par["algoritmo"]) == Generador.ALGORITMO_RECORRIDO
	if _editor.visible:
		if not _receta_igual(_editor.receta, _receta_actual()):
			_editor.poner_receta(_receta_actual())
		_editor.encajar.call_deferred()
	_refrescar_receta_ui()
	_vista.ajustar.call_deferred()


## El editor ha cambiado la receta. Si cambia la forma, lo pintado y lo movido esperan en «Retoques sin sitio» (como con cualquier cambio de forma) y lo de
## cada sala sigue a SU NODO (`pares`, por id): con receta, la sala i es el nodo i, así que no se empareja por posición.
func _al_cambiar_receta(r: Dictionary, forma: bool, pares: Dictionary) -> void:
	if forma:
		var n_antes: int = (_receta_actual().get("nodos", []) as Array).size()
		_apartar_retoques_de_plano("Ha cambiado el recorrido")
		_reanclar_pendiente = false
		var identidad: bool = n_antes == (r.get("nodos", []) as Array).size() and pares.size() == n_antes
		for i in pares:
			identidad = identidad and int(i) == int(pares[i])
		if not identidad:
			_llevar_retoques_con(pares)
	_par["receta"] = r
	_sucio = true
	_refrescar_receta_ui()


## Al cambiar de algoritmo: con «Recorrido», la receta (la de antes, si se había cambiado a otro, o una nueva) y el tamaño automático, y se abre el editor.
## Con otro, la receta se aparta (el generador la ignoraría y avisaría) y vuelve si se elige «Recorrido» otra vez.
func _cambio_de_algoritmo(alg: String) -> void:
	_poner_control("algoritmo", alg)              # (por si el cambio no viene del desplegable)
	if alg == Generador.ALGORITMO_RECORRIDO:
		if _receta_actual().is_empty():
			_par["receta"] = _receta_aparcada if not _receta_aparcada.is_empty() else EditorRecorrido.receta_nueva()
		_receta_aparcada = {}
		_par["tamano_auto"] = true
		_poner_control("tamano_auto", true)
		_editor.poner_receta(_receta_actual())
		_mostrar_editor(true)
		_decir("Recorrido: dibuja el recorrido en el editor de arriba (cajas = salas, líneas = pasos con su cierre). Cada cambio rehace el mapa.")
	else:
		if _par.has("receta"):
			_receta_aparcada = _receta_actual()
			_par.erase("receta")
		_par.erase("tamano_auto")
		_poner_control("tamano_auto", false)
		_mostrar_editor(false)


## Tras regenerar: el editor sigue a la receta de `_par` (deshacer de la herramienta, abrir…), con el plano fijado o no, el orden del recorrido y los
## errores al generar; y «Ver recorrido».
func _refrescar_recorrido() -> void:
	var es_rec: bool = String(_par["algoritmo"]) == Generador.ALGORITMO_RECORRIDO
	if _editor != null:
		_editor.plano_fijado = not _plano.is_empty()
		if not es_rec and _editor.visible:
			_editor.visible = false
		if es_rec and not _receta_igual(_receta_actual(), _editor.receta):
			_editor.poner_receta(_receta_actual())
		var errs: PackedStringArray = PackedStringArray()
		if es_rec:
			for e in _mapa.get("errores", PackedStringArray()):
				errs.append(String(e))
		_editor.poner_resultado(_gen.orden_recorrido() if es_rec and _gen != null else [], errs)
	_refrescar_receta_ui()
	_vista.recorrido = _datos_recorrido() if _ver_recorrido else {}
	_vista.queue_redraw()


func _al_ver_recorrido(si: bool) -> void:
	_ver_recorrido = si
	if _cb_ver_recorrido != null and _cb_ver_recorrido.button_pressed != si:
		_cb_ver_recorrido.set_pressed_no_signal(si)
	_vista.recorrido = _datos_recorrido() if si else {}
	_vista.queue_redraw()
	if si:
		_decir("Ver recorrido: líneas entre salas unidas, icono de cada cierre, flecha punteada de lo que lo abre y orden de llegada (1º, 2º…)." +
			("" if String(_par["algoritmo"]) == Generador.ALGORITMO_RECORRIDO else " Sin receta: sale del mapa y el orden es aproximado."))


## Lo que dibuja «Ver recorrido» (ver `Vista.recorrido`). Con receta (y su plano), el grafo de `dependencias()`; si no, el que se deduce del mapa.
func _datos_recorrido() -> Dictionary:
	if _mapa.is_empty():
		return {}
	if _gen != null and String(_par["algoritmo"]) == Generador.ALGORITMO_RECORRIDO:
		var dep: Dictionary = _gen.dependencias()
		for nd in dep.get("nodos", []):
			if (nd["rect"] as Rect2i).size != Vector2i.ZERO:
				return _datos_recorrido_receta(dep)
	return _datos_recorrido_mapa()


func _datos_recorrido_receta(dep: Dictionary) -> Dictionary:
	var num: Dictionary = {}
	for i in range((dep["orden"] as Array).size()):
		num[String(dep["orden"][i])] = i + 1
	var culpa: Dictionary = _editor.validacion()["culpables"]["nodos"]
	var centro: Dictionary = {}
	var nodos: Array = []
	for nd in dep["nodos"]:
		var r: Rect2i = nd["rect"]
		if r.size == Vector2i.ZERO:
			continue
		var id: String = String(nd["id"])
		var c: Vector2 = Vector2(r.position) + Vector2(r.size) * 0.5
		centro[id] = c
		nodos.append({"c": c, "num": int(num.get(id, 0)), "nombre": String(nd["titulo"]) if String(nd["titulo"]) != "" else id, "mal": culpa.has(id)})
	var aristas: Array = []
	var abre: Array = []
	for u in dep["uniones"]:
		var de: String = String(u["de"])
		var a: String = String(u["a"])
		if not centro.has(de) or not centro.has(a):
			continue
		var icono: Vector2 = ((centro[de] as Vector2) + (centro[a] as Vector2)) * 0.5
		if not (u["puertas"] as Array).is_empty():
			icono = Vector2(u["puertas"][0]) + Vector2(0.5, 0.5)
		var cierre: String = String(u["cierre"])
		aristas.append({"a": centro[de], "b": centro[a], "cierre": cierre, "icono": icono, "mal": not bool(u["ok"])})
		if (cierre == "llave" or cierre == "barrera") and centro.has(String(u["abre"])):
			abre.append({"de": centro[String(u["abre"])], "a": icono, "cierre": cierre})
	return {"nodos": nodos, "aristas": aristas, "abre": abre}


## Sin receta: el grafo que se deduce del mapa. Cada pasillo (suelo fuera de las salas, unido) une las salas que toca: si toca dos, una línea entre ellas;
## si toca más, un nudo en su centro con una línea a cada una. Los cierres son las puertas con llave y cerrojo, las barreras (puerta y puente) y los
## precipicios del mapa; el orden es el de llegada sin abrir nada (aproximado). Las flechas del activador a su barrera ya las dibuja la vista.
func _datos_recorrido_mapa() -> Dictionary:
	var filas: PackedStringArray = _mapa["filas"]
	var w: int = int(_mapa["ancho"])
	var h: int = int(_mapa["alto"])
	var de_sala: PackedInt32Array = PackedInt32Array()
	de_sala.resize(w * h)
	de_sala.fill(-1)
	var centro: Dictionary = {}
	for s in _mapa["salas"]:
		var r: Rect2i = s["rect"]
		centro[int(s["id"])] = Vector2(r.position) + Vector2(r.size) * 0.5
		for y in range(maxi(0, r.position.y), mini(h, r.end.y)):
			for x in range(maxi(0, r.position.x), mini(w, r.end.x)):
				if filas[y][x] != "#":
					de_sala[y * w + x] = int(s["id"])
	# Los cierres, por casilla.
	var cierre_en: Dictionary = {}
	for pu in _mapa["puertas"]:
		if String(pu["tipo"]) == "llave" or String(pu["tipo"]) == "cerrojo":
			cierre_en[pu["c"]] = String(pu["tipo"])
	for o in _mapa["objetos"]:
		match String(o["tipo"]):
			"puerta", "puente":
				cierre_en[o["c"]] = "barrera"
			"puerta_llave":
				cierre_en[o["c"]] = "llave"
	var comp: PackedInt32Array = PackedInt32Array()
	comp.resize(w * h)
	comp.fill(-1)
	var vecinos: Dictionary = {}                    # id de sala → {id de sala vecina: true} (salas que se tocan sin pasillo)
	var nodos: Array = []
	var aristas: Array = []
	var nudos: Dictionary = {}                      # índice de nudo → [salas]
	var adj: Dictionary = {}                        # para el orden: sala o nudo («n3») → [vecinos]
	var unir_adj: Callable = func(a: Variant, b: Variant) -> void:
		if not adj.has(a):
			adj[a] = []
		if not adj.has(b):
			adj[b] = []
		if not (adj[a] as Array).has(b):
			(adj[a] as Array).append(b)
			(adj[b] as Array).append(a)
	var n_comp: int = 0
	for i0 in range(w * h):
		var x0: int = i0 % w
		var y0: int = i0 / w
		if filas[y0][x0] == "#":
			continue
		if de_sala[i0] >= 0:
			# Dos salas que se tocan directamente (sin pasillo ni puerta entre medias).
			for d in [Vector2i(1, 0), Vector2i(0, 1)]:
				var q: Vector2i = Vector2i(x0, y0) + d
				if q.x < w and q.y < h and de_sala[q.y * w + q.x] >= 0 and de_sala[q.y * w + q.x] != de_sala[i0]:
					var sa: int = de_sala[i0]
					var sb: int = de_sala[q.y * w + q.x]
					if not vecinos.has(sa):
						vecinos[sa] = {}
					(vecinos[sa] as Dictionary)[sb] = true
			continue
		if comp[i0] >= 0:
			continue
		# Un pasillo nuevo: lo recorre entero y apunta qué salas toca (y por qué casilla) y qué cierres lleva.
		var toca: Dictionary = {}
		var cierres: Array = []
		var suma: Vector2 = Vector2.ZERO
		var n_cel: int = 0
		var cola: Array = [Vector2i(x0, y0)]
		comp[i0] = n_comp
		var q2: int = 0
		while q2 < cola.size():
			var c: Vector2i = cola[q2]
			q2 += 1
			suma += Vector2(c) + Vector2(0.5, 0.5)
			n_cel += 1
			if cierre_en.has(c):
				cierres.append([c, String(cierre_en[c])])
			elif filas[c.y][c.x] == " ":
				cierres.append([c, "precipicio"])
			for d2 in Generador.DIRS:
				var v: Vector2i = c + d2
				if v.x < 0 or v.y < 0 or v.x >= w or v.y >= h or filas[v.y][v.x] == "#":
					continue
				var iv: int = v.y * w + v.x
				if de_sala[iv] >= 0:
					if not toca.has(de_sala[iv]):
						toca[de_sala[iv]] = Vector2(c) + Vector2(0.5, 0.5)
				elif comp[iv] < 0:
					comp[iv] = n_comp
					cola.append(v)
		var ids: Array = toca.keys()
		if ids.size() == 2:
			var cierre2: String = ""
			var icono: Vector2 = ((centro[ids[0]] as Vector2) + (centro[ids[1]] as Vector2)) * 0.5
			# (un precipicio de muchas casillas cuenta una vez; manda la llave, la barrera o el cerrojo si los hay)
			for cr in cierres:
				if cierre2 == "" or cierre2 == "precipicio":
					cierre2 = String(cr[1])
					icono = Vector2(cr[0]) + Vector2(0.5, 0.5)
			aristas.append({"a": centro[ids[0]], "b": centro[ids[1]], "cierre": cierre2, "icono": icono, "mal": false})
			unir_adj.call(ids[0], ids[1])
		elif ids.size() > 2:
			var cn: Vector2 = suma / float(maxi(1, n_cel))
			nodos.append({"c": cn, "nudo": true})
			nudos[n_comp] = ids
			# Cada cierre del pasillo va en la línea de la sala cuya entrada le queda más cerca.
			var cierre_de: Dictionary = {}
			for cr in cierres:
				var mejor: int = -1
				var dm: float = INF
				for sid in ids:
					var dd: float = (toca[sid] as Vector2).distance_to(Vector2(cr[0]))
					if dd < dm:
						dm = dd
						mejor = int(sid)
				if not cierre_de.has(mejor) or String(cierre_de[mejor][1]) == "precipicio":
					cierre_de[mejor] = cr
			for sid in ids:
				var cr2: Variant = cierre_de.get(int(sid))
				aristas.append({"a": cn, "b": centro[sid], "cierre": String(cr2[1]) if cr2 != null else "",
					"icono": (Vector2(cr2[0]) + Vector2(0.5, 0.5)) if cr2 != null else (cn + (centro[sid] as Vector2)) * 0.5, "mal": false})
				unir_adj.call("n%d" % n_comp, sid)
		n_comp += 1
	for sa2 in vecinos:
		for sb2 in vecinos[sa2]:
			if int(sa2) < int(sb2):
				aristas.append({"a": centro[sa2], "b": centro[sb2], "cierre": "", "icono": ((centro[sa2] as Vector2) + (centro[sb2] as Vector2)) * 0.5, "mal": false})
				unir_adj.call(sa2, sb2)
	# El orden: en anchura desde la sala del inicio, sin abrir nada (por eso «aproximado»).
	var ini: int = -1
	var c_ini: Vector2i = _mapa.get("inicio", Vector2i(-1, -1))
	if c_ini.x >= 0 and c_ini.y >= 0 and c_ini.x < w and c_ini.y < h:
		ini = de_sala[c_ini.y * w + c_ini.x]
	for s2 in _mapa["salas"]:
		if ini < 0 and String(s2["rol"]) == "inicio":
			ini = int(s2["id"])
	var num: Dictionary = {}
	if ini >= 0:
		var cola2: Array = [ini]
		var visto: Dictionary = {ini: true}
		var q3: int = 0
		var n: int = 0
		while q3 < cola2.size():
			var x: Variant = cola2[q3]
			q3 += 1
			if x is int:
				n += 1
				num[int(x)] = n
			for y in adj.get(x, []):
				if not visto.has(y):
					visto[y] = true
					cola2.append(y)
	for s3 in _mapa["salas"]:
		var sid3: int = int(s3["id"])
		nodos.append({"c": centro[sid3], "num": int(num.get(sid3, 0)), "nombre": String(s3.get("titulo", "")), "mal": false})
	return {"nodos": nodos, "aristas": aristas, "abre": []}


## Pestaña «Puzles»: los LUGARES ÚNICOS (plantillas `; tipo lugar`), para ponerlos a mano en una sala de un mapa sin receta. Cada uno con su tamaño (resuelto:
## los que toman su plano de un mapa a mano miden 0 × 0 hasta leerlo) y, en el desplegable de salas, aviso de las que se le quedan pequeñas.
func _seccion_lugares(cat: Dictionary) -> void:
	_lista_puzles.add_child(_rotulo_pz("\nLUGARES ÚNICOS"))
	var lugares: Array = []
	for cid in cat:
		if Catalogo.es_lugar(cat[cid]):
			lugares.append(String(cid))
	lugares.sort()
	if String(_par["algoritmo"]) == Generador.ALGORITMO_RECORRIDO:
		_lista_puzles.add_child(_rotulo_pz("Con «Recorrido», los lugares se ponen como cajas «Lugar único» en el editor del recorrido.", Color(0.75, 0.75, 0.75), 12))
		return
	if lugares.is_empty():
		_lista_puzles.add_child(_rotulo_pz("No hay ninguno en el catálogo (lugares con «; tipo lugar» en su texto).", Color(0.75, 0.75, 0.75), 12))
		return
	_lista_puzles.add_child(_rotulo_pz("Sitios hechos a mano (la cárcel…): no se reparten solos ni se repiten. Elige la sala donde va; si se le queda pequeña, se excava la roca de alrededor (y si ni así cabe, lo dice el aviso amarillo de la derecha).", Color(0.75, 0.75, 0.75), 12))
	var puestos_l: Dictionary = {}
	for lp in _mapa.get("lugares", []):
		puestos_l[String(lp["plantilla"])] = int(lp["sala"])
	for cid in lugares:
		var e: Dictionary = cat[cid]
		var tl: Vector2i = _editor.tam_lugar(cid)
		var donde: int = -1
		for sid in _puzles:
			if String(_puzles[sid]) == cid:
				donde = int(sid)
		var marca: String = String(Catalogo.MARCA_VALIDACION.get(String(e.get("validacion", "pendiente")), "○"))
		var estado: String = "sin poner"
		var col: Color = Color(0.92, 0.92, 0.92)
		if donde >= 0:
			if int(puestos_l.get(cid, -1)) == donde:
				estado = "en la sala %d" % donde
			else:
				estado = "✖ pedido en la sala %d, pero NO se ha podido poner (mira el aviso amarillo de la derecha)" % donde
				col = Color(1.0, 0.48, 0.42)
		_lista_puzles.add_child(_rotulo_pz("%s %s · %d × %d casillas — %s" % [marca, String(e["titulo"]), tl.x, tl.y, estado], col, 14))
		var fila: HBoxContainer = HBoxContainer.new()
		var ob: OptionButton = OptionButton.new()
		ob.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		ob.add_item("Poner en la sala…" if donde < 0 else "Llevar a otra sala…")
		ob.set_item_metadata(0, -1)
		for s in _mapa["salas"]:
			if String(s["rol"]) != "" and int(s["id"]) != donde:
				continue
			var r: Rect2i = s["rect"]
			var cabe: bool = r.size.x >= tl.x and r.size.y >= tl.y
			ob.add_item("%s%s" % [_nombre_sala(s), "" if cabe else "  ⚠ pequeña: se excava alrededor"])
			ob.set_item_metadata(ob.item_count - 1, int(s["id"]))
			ob.set_item_tooltip(ob.item_count - 1, ("Cabe: la sala mide %d × %d y el lugar %d × %d." if cabe else
				"La sala mide %d × %d y el lugar %d × %d: se excavará la roca de alrededor (si ni así cabe, no se pone y lo dice).") % [r.size.x, r.size.y, tl.x, tl.y])
		ob.tooltip_text = "Elige la sala donde va este lugar. Solo salen las salas corrientes (y la suya)."
		var cid_l: String = cid
		ob.item_selected.connect(func(i: int) -> void:
			var sala: int = int(ob.get_item_metadata(i))
			if sala >= 0:
				_lugar_poner(cid_l, sala))
		fila.add_child(ob)
		if donde >= 0:
			var sala_q: int = donde
			_boton(fila, "Quitar", func() -> void: _pz_quitar(sala_q), "Quita el lugar de su sala.")
		_lista_puzles.add_child(fila)


## Pone un lugar único en una sala (como un puzle a mano; un lugar no se repite: si ya estaba en otra sala, se lleva).
func _lugar_poner(cid: String, sala: int) -> void:
	_fijar_por_retoque()
	for sid in _puzles.keys():
		if String(_puzles[sid]) == cid:
			_puzles.erase(sid)
	_puzles[sala] = cid
	var tl: Vector2i = _editor.tam_lugar(cid)
	var s: Dictionary = _sala_por_id(sala)
	var r: Rect2i = s.get("rect", Rect2i())
	var aviso_t: String = "" if (r.size.x >= tl.x and r.size.y >= tl.y) else " La sala (%d × %d) es más pequeña que el lugar (%d × %d): se excava alrededor; si no cabe, lo dice el aviso de la derecha." % [r.size.x, r.size.y, tl.x, tl.y]
	_decir("Lugar «%s» pedido en la sala %d.%s" % [cid, sala, aviso_t])
	_sucio = true


# =====================================================================================================================
#  Fase 4 (3/12): «Regenerar niveles…» y los lotes al exportar
# =====================================================================================================================

const ESTADOS_REGEN: Dictionary = {"igual": ["= igual", Color(0.6, 0.85, 0.6)], "cambia": ["≠ cambia", Color(0.95, 0.8, 0.4)], "huerfanos": ["⚠ huérfanos", Color(1.0, 0.6, 0.3)],
	"nuevo": ["+ nuevo", Color(0.5, 0.8, 1.0)], "a_mano": ["✋ hecho a mano", Color(0.75, 0.75, 0.75)], "error": ["✖ error", Color(1.0, 0.45, 0.4)]}
const SE_ESCRIBEN: Array[String] = ["nuevo", "cambia", "huerfanos"]


## Al exportar: si el nivel es de un LOTE, comprueba (sin escribir nada, `exportar_lote` con "escribir": false) qué haría el lote con él. El texto para la barra.
func _aviso_lote(nombre: String) -> String:
	_ultimo_lote = {}
	var b: Dictionary = Lotes.buscar_nivel(nombre)
	if b.is_empty():
		return ""
	var r: Dictionary = Lotes.exportar_lote(String(b["lote"]), {"escribir": false, "solo": nombre})
	var inf: Dictionary = (r["niveles"] as Array)[0] if not (r["niveles"] as Array).is_empty() else {}
	_ultimo_lote = {"lote": String(b["lote"]), "estado": String(inf.get("estado", "error")), "resumen": inf.get("resumen", [])}
	match String(_ultimo_lote["estado"]):
		"igual":
			return " Es del lote «%s»: comprobado, al regenerar el lote tus retoques mandan y lo deja igual." % String(b["lote"])
		"error":
			return " Es del lote «%s», pero no se ha podido comprobar qué haría el lote: %s" % [String(b["lote"]), String(inf.get("error", "?"))]
	return " OJO: es del lote «%s» y regenerar el lote lo CAMBIARÍA (%s): mira «Regenerar niveles…» antes de regenerarlo." % [String(b["lote"]), "; ".join(PackedStringArray(Array(inf.get("resumen", [])).slice(0, 2)))]


func _montar_regenerar() -> void:
	_dlg_regen = AcceptDialog.new()
	_dlg_regen.title = "Regenerar niveles"
	_dlg_regen.ok_button_text = "Cerrar"
	var caja: VBoxContainer = VBoxContainer.new()
	caja.custom_minimum_size = Vector2(1100, 620)
	caja.add_child(_rotulo_pz("Comprueba los niveles generados con el código de hoy SIN ESCRIBIR NADA: «igual» = no cambia; «cambia» = cambiaría (y qué); «huérfanos» = hay retoques que ya no encajan;\n«nuevo» = el lote lo pide y aún no existe; «hecho a mano» = adoptado, no se toca. Los retoques de cada .txt mandan. Marca los que quieras reescribir (queda copia).", Color(0.85, 0.85, 0.85), 12))
	var fila: HBoxContainer = HBoxContainer.new()
	var r_n: Label = _rotulo_pz("Niveles:", Color(0.92, 0.92, 0.92), 13)
	r_n.autowrap_mode = TextServer.AUTOWRAP_OFF
	fila.add_child(r_n)
	_regen_lote = OptionButton.new()
	_regen_lote.tooltip_text = "Todos los niveles generados, o solo los de un lote (herramientas/generador_mapas/lotes/<lote>.json)."
	fila.add_child(_regen_lote)
	_regen_btn_comprobar = _boton(fila, "Comprobar", func() -> void: _regen_empezar(String(_regen_lote.get_item_metadata(_regen_lote.selected))),
		"Vuelve a construir cada nivel en memoria y lo compara con su .txt. No escribe ningún nivel (solo el informe output/regenerar_niveles_<fecha>.md).\nTarda (un nivel por fotograma): puedes seguir usando la herramienta mientras tanto.")
	_regen_barra = ProgressBar.new()
	_regen_barra.custom_minimum_size = Vector2(220, 0)
	_regen_barra.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	fila.add_child(_regen_barra)
	_regen_estado = _rotulo_pz("", Color(0.9, 0.78, 0.4), 13)
	_regen_estado.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	fila.add_child(_regen_estado)
	_regen_btn_escribir = _boton(fila, "Escribir los marcados", _pedir_escribir_marcados, "Reescribe los niveles marcados (antes pide confirmación). Lo anterior queda copiado en output/copias_niveles/<fecha>/.")
	caja.add_child(fila)
	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_regen_lista = VBoxContainer.new()
	_regen_lista.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(_regen_lista)
	caja.add_child(scroll)
	_dlg_regen.add_child(caja)
	add_child(_dlg_regen)
	_regen_confirmar = ConfirmationDialog.new()
	_regen_confirmar.title = "Escribir niveles"
	_regen_confirmar.ok_button_text = "Escribir"
	_regen_confirmar.cancel_button_text = "Cancelar"
	_regen_confirmar.confirmed.connect(_escribir_marcados)
	add_child(_regen_confirmar)


func _abrir_regenerar() -> void:
	if _dlg_regen == null:
		_montar_regenerar()
	var antes: String = String(_regen_lote.get_item_metadata(_regen_lote.selected)) if _regen_lote.item_count > 0 else ""
	_regen_lote.clear()
	_regen_lote.add_item("Todos los niveles generados")
	_regen_lote.set_item_metadata(0, "")
	for l in Lotes.lotes():
		_regen_lote.add_item("Lote «%s»" % l)
		_regen_lote.set_item_metadata(_regen_lote.item_count - 1, l)
		if l == antes:
			_regen_lote.select(_regen_lote.item_count - 1)
	_pintar_regen()
	if DisplayServer.get_name() != "headless":
		_dlg_regen.popup_centered()


## Empieza a comprobar (modo COMPROBAR: no escribe niveles). Los mismos niveles que `Lotes.regenerar_todos` (todos los .txt con la marca del generador, sin copias,
## y los de los lotes que aún no tienen .txt; con `lote`, solo los suyos). `solo`: limita a esos nombres (la prueba). Avanza un nivel por fotograma (`_regen_paso`).
func _regen_empezar(lote: String, solo: Array = []) -> void:
	if _dlg_regen == null:
		_montar_regenerar()
	Catalogo.recargar()
	var de_lote: Dictionary = {}
	for l in Lotes.lotes():
		if lote != "" and l != lote:
			continue
		var lt: Dictionary = Lotes.leer_lote(l)
		for e in lt.get("niveles", []):
			de_lote[String(e["nombre"])] = [e, lt]
	var nombres: Array = []
	if lote != "":
		nombres = de_lote.keys()
	else:
		for f in DirAccess.get_files_at(Exportador.DIR_MAPAS):
			var fs: String = String(f)
			if fs.ends_with(".txt") and not fs.contains("_copia_") and FileAccess.get_file_as_string(Exportador.DIR_MAPAS + fs).contains(Exportador.MARCA):
				nombres.append(fs.get_basename())
		for n in de_lote:
			if not nombres.has(n):
				nombres.append(n)
	if not solo.is_empty():
		nombres = nombres.filter(func(n: String) -> bool: return solo.has(n))
	nombres.sort()
	_regen_cola = []
	for n in nombres:
		_regen_cola.append([n] + (de_lote[n] if de_lote.has(n) else [{"nombre": n, "desde": "mapa"}, {}]))
	_regen_total = _regen_cola.size()
	_regen_res = {"niveles": [], "cuenta": {}, "informe": "", "escritos": [], "errores": [], "escribir": false}
	_regen_marcados = {}
	_pintar_regen()
	_decir("Comprobando %d niveles (sin escribir nada)…" % _regen_total)


## Un nivel de la cola: se construye en memoria con `Lotes.construir` (lo mismo que hace `regenerar_todos`) y se apunta su estado.
func _regen_paso() -> void:
	var x: Array = _regen_cola.pop_front()
	var inf: Dictionary = Lotes.construir(x[1], x[2], {})
	inf["mapa"] = {}                            # no hace falta guardarlo: al escribir se vuelve a construir
	(_regen_res["niveles"] as Array).append(inf)
	_regen_res["cuenta"][inf["estado"]] = int(_regen_res["cuenta"].get(inf["estado"], 0)) + 1
	if _regen_cola.is_empty():
		_regen_res["informe"] = Lotes.escribir_informe(_regen_res)
		_decir("Comprobados %d niveles: %s. Informe: %s" % [_regen_total, _texto_cuenta(_regen_res["cuenta"]), String(_regen_res["informe"])])
	_pintar_regen()


## Comprueba de una vez (sin repartir en fotogramas): lo usa la prueba.
func _regen_comprobar_ya(lote: String, solo: Array = []) -> Dictionary:
	_regen_empezar(lote, solo)
	while not _regen_cola.is_empty():
		_regen_paso()
	return _regen_res


func _texto_cuenta(cuenta: Dictionary) -> String:
	var p: PackedStringArray = PackedStringArray()
	for k in cuenta:
		p.append("%d %s" % [int(cuenta[k]), String(ESTADOS_REGEN.get(k, [k])[0]).substr(2)])
	return ", ".join(p)


func _pintar_regen() -> void:
	if _regen_lista == null:
		return
	_vaciar(_regen_lista)
	var hechos: int = (_regen_res.get("niveles", []) as Array).size()
	_regen_barra.max_value = maxi(1, _regen_total)
	_regen_barra.value = hechos
	_regen_barra.visible = _regen_total > 0
	_regen_btn_comprobar.disabled = not _regen_cola.is_empty()
	_regen_btn_escribir.disabled = not _regen_cola.is_empty() or _regen_marcados.is_empty()
	_regen_btn_escribir.text = "Escribir los marcados (%d)" % _regen_marcados.size()
	if not _regen_cola.is_empty():
		_regen_estado.text = "Comprobando… %d de %d (sin escribir nada)" % [hechos, _regen_total]
	elif _regen_total > 0:
		_regen_estado.text = "%d niveles: %s" % [_regen_total, _texto_cuenta(_regen_res.get("cuenta", {}))]
	else:
		_regen_estado.text = "Pulsa «Comprobar»."
	for inf in _regen_res.get("niveles", []):
		var nombre: String = String(inf["nombre"])
		var est: String = String(inf["estado"])
		var f: HBoxContainer = HBoxContainer.new()
		var cb: CheckBox = CheckBox.new()
		cb.button_pressed = _regen_marcados.has(nombre)
		cb.disabled = not SE_ESCRIBEN.has(est)
		cb.tooltip_text = "Márcalo para reescribirlo con «Escribir los marcados»." if not cb.disabled else "No hay nada que escribir (%s)." % String(ESTADOS_REGEN.get(est, [est])[0])
		cb.toggled.connect(func(si: bool) -> void:
			if si:
				_regen_marcados[nombre] = true
			else:
				_regen_marcados.erase(nombre)
			_regen_btn_escribir.disabled = _regen_marcados.is_empty() or not _regen_cola.is_empty()
			_regen_btn_escribir.text = "Escribir los marcados (%d)" % _regen_marcados.size())
		cb.set_meta("nivel", nombre)
		f.add_child(cb)
		var bn: Button = _boton(f, nombre, func() -> void: _abrir_nivel_regen(nombre), "Abre «%s» en la herramienta (sus parámetros y retoques, como «Abrir mapa generado»)." % nombre)
		bn.flat = true
		bn.custom_minimum_size = Vector2(260, 0)
		bn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		var ce: Array = ESTADOS_REGEN.get(est, [est, Color.WHITE])
		var le: Label = _rotulo_pz(String(ce[0]), ce[1], 13)
		le.custom_minimum_size = Vector2(120, 0)
		f.add_child(le)
		var res: PackedStringArray = PackedStringArray(inf.get("resumen", []))
		if String(inf.get("lote", "")) != "":
			res.insert(0, "lote «%s»" % String(inf["lote"]))
		if est == "error":
			res.append(String(inf.get("error", "")))
		var lr: Label = _rotulo_pz(" · ".join(res), Color(0.85, 0.85, 0.85), 12)
		lr.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		f.add_child(lr)
		_regen_lista.add_child(f)


func _abrir_nivel_regen(nombre: String) -> void:
	if not FileAccess.file_exists(Exportador.ruta_mapa(nombre)):
		_decir("«%s» todavía no tiene .txt (es un nivel nuevo del lote): no hay nada que abrir." % nombre)
		return
	if _abrir_mapa(nombre) and _dlg_regen != null:
		_dlg_regen.hide()


func _pedir_escribir_marcados() -> void:
	if _regen_marcados.is_empty():
		_decir("No hay ningún nivel marcado.")
		return
	_regen_confirmar.dialog_text = "Se reescriben %d nivel%s: %s.\nLo anterior (su .txt y su escena) queda copiado en %s." % [_regen_marcados.size(), "" if _regen_marcados.size() == 1 else "es",
		", ".join(PackedStringArray(_regen_marcados.keys())), Lotes.dir_copias()]
	_regen_confirmar.popup_centered()


## Escribe los marcados: cada uno se vuelve a construir (con lo que haya en disco ahora) y se escribe con `Lotes.escribir_nivel` (copia en output/copias_niveles/).
func _escribir_marcados() -> Dictionary:
	var res: Dictionary = {"escritos": [], "errores": []}
	for nombre in _regen_marcados.keys():
		var b: Dictionary = Lotes.buscar_nivel(String(nombre))
		var inf: Dictionary = Lotes.construir(b["entrada"], Lotes.leer_lote(String(b["lote"])), {}) if not b.is_empty() else Lotes.construir({"nombre": String(nombre), "desde": "mapa"}, {}, {})
		var w: Dictionary = Lotes.escribir_nivel(inf)
		if bool(w["ok"]):
			(res["escritos"] as Array).append_array(w["escritos"])
		else:
			(res["errores"] as Array).append("%s: %s" % [nombre, String(w["error"])])
	_decir("Escritos %d archivos (copia de lo anterior en %s)%s" % [(res["escritos"] as Array).size(), Lotes.dir_copias(),
		"" if (res["errores"] as Array).is_empty() else ". ERRORES: " + "; ".join(PackedStringArray(res["errores"]))])
	_regen_marcados = {}
	_pintar_regen()
	return res


# =====================================================================================================================
#  Paso 1b (3/12): la ficha al pasar el ratón, la leyenda detrás de «?» y los iconos por familia y elemento
#  (docs/ANALISIS_GENERADOR_USABILIDAD_2026-12-03.md, principio 5). `describir_en` es la descripción ESTRUCTURADA de una casilla: la usan la ficha
#  (`texto_ficha`), la línea de abajo (`texto_corto`) y, en el paso 3, el inspector de la selección. Nada de esto cambia el mapa.
# =====================================================================================================================

## Los cierres del mapa (en la ficha y en la leyenda van aparte de los objetos).
const CIERRES_MAPA: Array[String] = ["puerta", "puente", "puerta_llave", "cerrojo"]
## Lo que pone la receta (no el reparto) cuando hay una activa: el tesoro, la llave y su puerta, las barreras de sus uniones, las salidas y llegadas y el inicio.
const RECETA_PONE: Array[String] = ["cofre_tesoro", "cofre_llave", "puerta_llave", "puerta", "puente", "salida", "entrada", "inicio"]
## Letra del plano → [nombre, color de la muestra de la leyenda]. Lo que no está aquí (las letras de los objetos: S, W, T…) es suelo.
const TERRENOS: Dictionary = {
	"#": ["pared", C_MURO], ".": ["suelo", C_SUELO], "~": ["agua honda", C_AGUA], "c": ["cauce (se llena o se vacía)", Color(0.45, 0.78, 0.95)],
	"g": ["camino de tierra", Color(0.66, 0.5, 0.32)], "R": ["losas", Color(0.62, 0.66, 0.78)], ",": ["hierba", Color(0.62, 0.78, 0.45)],
	"v": ["hierba alta (arde)", Color(0.4, 0.62, 0.3)], " ": ["precipicio (sin suelo: se cruza con el puente de tierra)", Color(0.06, 0.05, 0.05)],
}


## Tras regenerar: las líneas `; pieza` por id y la clave de icono de cada objeto (la vista dibuja con ellas).
func _calcular_iconos() -> void:
	_lineas_id = {}
	for l in _mapa.get("lineas", []):
		var t: PackedStringArray = String(l).substr(1).strip_edges().split(" ", false)
		if t.size() >= 5 and t[0] == "pieza":
			var claves: Dictionary = {}
			for k in range(5, t.size()):
				var kv: PackedStringArray = t[k].split("=", true, 1)
				if kv.size() == 2:
					claves[kv[0]] = kv[1]
			_lineas_id[t[1]] = {"pieza": t[2], "claves": claves, "c": Vector2i(t[3].to_int(), t[4].to_int())}
	_iconos_obj = []
	for o in _mapa.get("objetos", []):
		_iconos_obj.append(clave_icono(o))
	if _vista != null:
		_vista.iconos_obj = _iconos_obj


## La clave de icono de un objeto del mapa: su tipo o, si la línea de su pieza lo dice, su VARIANTE (ICONOS_VARIANTES: limo de agua, jabalí con barda de madera…).
func clave_icono(o: Dictionary) -> String:
	var tipo: String = String(o["tipo"])
	var l: Dictionary = _lineas_id.get(String(o.get("id", "")), {})
	if l.is_empty():
		return tipo
	var cl: Dictionary = l["claves"]
	match String(l["pieza"]):
		"limo":
			var cor: String = String(cl.get("coraza", ""))
			if cor == "brasa" or cor == "barro":
				return "limo_" + cor
			if String(cl.get("grande", "")) == "si":
				return "limo_grande"
			if ["fuego", "agua", "tierra"].has(String(cl.get("elemento", ""))):
				return "limo_" + String(cl["elemento"])
		"verraco":
			if ["piedra", "madera"].has(String(cl.get("barda", ""))):
				return "verraco_" + String(cl["barda"])
		"goblin_coraza":
			if ["barro", "brasa"].has(String(cl.get("coraza", ""))):
				return "goblin_coraza_" + String(cl["coraza"])
	return tipo


func _clave_obj(i: int) -> String:
	return String(_iconos_obj[i]) if i < _iconos_obj.size() else String(_mapa["objetos"][i]["tipo"])


func _es_enemigo(clave: String) -> bool:
	return ICONOS_VARIANTES.has(clave) or TIPOS_ENEMIGO.has(clave) or clave.begins_with("trampa_")


## El nombre corto de una clave de icono («Limo de agua», «Goblin con escudo», «Contador de braseros»): sin el paréntesis de los títulos largos.
func _nombre_icono(clave: String) -> String:
	if Generador.ENEMIGOS.has(clave):
		return String(Generador.ENEMIGOS[clave]["titulo"]).split(" (")[0]
	return _mayus(String(Vista.icono_de(clave)[3]).split(" (")[0])


func _minus(s: String) -> String:
	return s.substr(0, 1).to_lower() + s.substr(1)


## La sala de una casilla (-1 = pasillo o fuera de las salas).
func _sala_en(c: Vector2i) -> int:
	if _gen != null:
		return int(_gen.sala_en(c))
	for s in _mapa.get("salas", []):
		if (s["rect"] as Rect2i).has_point(c):
			return int(s["id"])
	return -1


func _de_sala(c: Vector2i) -> String:
	var sid: int = sala_de_casilla(c)
	return ("de la sala %d" % sid) if sid >= 0 else "del pasillo"


## La sala a la que pertenece lo que hay en `c`: la de su puzle si es una pieza (aunque quede en el borde, fuera del rectángulo), o la de la casilla.
func sala_de_casilla(c: Vector2i) -> int:
	for o in _mapa.get("objetos", []):
		if (o["c"] as Vector2i) == c:
			var sid: int = _sala_de_pieza(String(o.get("id", "")))
			if sid >= 0:
				return sid
	return _sala_en(c)


## El prefijo de las piezas que el generador estampó en una sala: el de su puzle (`inst`) o, en la sala del ACTIVADOR de un paso cerrado (que no guarda
## `inst`), «cats<sala>» (así nombra el generador sus piezas). "" = ninguno.
func _inst_de(s: Dictionary) -> String:
	if String(s.get("inst", "")) != "":
		return String(s["inst"])
	return ("cats%d" % int(s["id"])) if bool(s.get("activador", false)) else ""


## La sala de una pieza por su id (-1 si no es pieza de ninguna sala).
func _sala_de_pieza(id: String) -> int:
	if id == "":
		return -1
	for s in _mapa.get("salas", []):
		var iv: String = _inst_de(s)
		if iv != "" and (id == iv or id.begins_with(iv + "_")):
			return int(s["id"])
	return -1


## ¿El mapa que se ve sigue una receta? (con receta, la sala del nodo i es la sala i: ver `_salas_de_receta` del generador)
func _receta_activa() -> bool:
	if _gen == null:
		return false
	var rec: Variant = _gen.get("_rec")
	return rec is Dictionary and bool((rec as Dictionary).get("activa", false))


## La caja de la receta que dio la sala `sid` ({} = ninguna o sin receta).
func _caja_de_sala(sid: int) -> Dictionary:
	if sid < 0 or not _receta_activa():
		return {}
	for nd in (_gen.get("_rec") as Dictionary).get("nodos", []):
		if int((nd as Dictionary).get("i", -1)) == sid:
			return nd
	return {}


## Lo que hay bajo una casilla, por prioridad: objeto o pieza > puerta o cierre > sala > terreno. Campos (siempre todos):
##   c · clase (objeto | cierre | sala | terreno | fuera) · nombre · icono (clave de icono) · sala (-1 = pasillo) · origen (automatico | receta | mano) ·
##   origen_dicho · enlaces (lo que lo une a otra cosa) · detalle (líneas de más) · terreno (lo que es la casilla) · pintada (retocada a mano) ·
##   y de una sala: papel · puzle · validacion (✔ ✎ ○) · fijada · vacia · tirada · reflejada · enemigos.
func describir_en(c: Vector2i) -> Dictionary:
	var d: Dictionary = {"c": c, "clase": "fuera", "nombre": "", "icono": "", "sala": -1, "origen": "", "origen_dicho": "", "enlaces": PackedStringArray(),
		"detalle": PackedStringArray(), "terreno": "", "pintada": false, "papel": "", "puzle": "", "validacion": "", "fijada": false, "vacia": false, "tirada": 0,
		"reflejada": false, "enemigos": 0}
	if _mapa.is_empty() or c.x < 0 or c.y < 0 or c.x >= int(_mapa["ancho"]) or c.y >= int(_mapa["alto"]):
		return d
	var ch: String = (_mapa["filas"] as PackedStringArray)[c.y][c.x]
	d["terreno"] = String((TERRENOS.get(ch, TERRENOS["."]) as Array)[0])
	d["pintada"] = _retoques.has(c)
	d["sala"] = _sala_en(c)
	# 1 · Un objeto (los cierres solo si no hay otra cosa en la casilla).
	var objs: Array = _mapa["objetos"]
	var elegido: int = -1
	var cierre: int = -1
	for i in range(objs.size()):
		if (objs[i]["c"] as Vector2i) != c:
			continue
		if CIERRES_MAPA.has(_clave_obj(i)):
			cierre = i if cierre < 0 else cierre
		elif elegido < 0:
			elegido = i
	if elegido < 0:
		elegido = cierre
	if elegido >= 0:
		_describir_objeto(elegido, d)
		return d
	# 2 · Una puerta sin pieza.
	for pu in _mapa["puertas"]:
		if (pu["c"] as Vector2i) == c:
			d["clase"] = "cierre"
			d["nombre"] = {"paso": "Puerta abierta (un paso entre salas)", "cerrojo": "Puerta que se cierra al entrar (cerrojo)", "llave": "Puerta con llave"}.get(String(pu["tipo"]), "Puerta")
			d["icono"] = "paso"
			d["origen"] = "receta" if _receta_activa() else "automatico"
			d["origen_dicho"] = "receta: una unión del recorrido" if _receta_activa() else "automático"
			return d
	# 3 · Una sala (no en su pared).
	if int(d["sala"]) >= 0 and ch != "#":
		_describir_sala(int(d["sala"]), d)
		return d
	# 4 · El terreno.
	d["clase"] = "terreno"
	d["nombre"] = _mayus(String(d["terreno"]))
	d["origen"] = "mano" if bool(d["pintada"]) else "automatico"
	d["origen_dicho"] = ("pintada a mano (%s)" % String((TERRENOS.get(String(_retoques[c]), ["?"]) as Array)[0])) if bool(d["pintada"]) else "del generador"
	return d


func _describir_objeto(i: int, d: Dictionary) -> void:
	var o: Dictionary = _mapa["objetos"][i]
	var clave: String = _clave_obj(i)
	var c: Vector2i = o["c"]
	var id: String = String(o.get("id", ""))
	var sid: int = int(d["sala"])
	# Una pieza de un puzle es de la sala cuyo `inst` lleva en su id (una placa o un contador pueden quedar en el borde, fuera del rectángulo de la sala).
	if _sala_de_pieza(id) >= 0:
		sid = _sala_de_pieza(id)
		d["sala"] = sid
	var s: Dictionary = _sala_por_id(sid)
	var inst: String = _inst_de(s)
	var de_puzle: bool = inst != "" and (id == inst or id.begins_with(inst + "_"))
	var de_camp: bool = id.begins_with("camp") and String(s.get("rol", "")) == "campamento"
	d["clase"] = "cierre" if CIERRES_MAPA.has(clave) else "objeto"
	d["icono"] = clave
	var nombre: String = _nombre_objeto(o, clave)
	if de_puzle:
		var cid: String = String((_mapa["puzles"] as Dictionary).get(sid, ""))
		var cat: Dictionary = Catalogo.todos()
		var que: String = "Lugar" if cat.has(cid) and Catalogo.es_lugar(cat[cid]) else "Puzle"
		var marca: String = (String(Catalogo.MARCA_VALIDACION.get(String(cat[cid].get("validacion", "pendiente")), "○")) + " ") if cat.has(cid) else ""
		# La sala del activador de un paso cerrado no guarda qué plantilla lleva: se dice qué es.
		var titulo: String = _titulo_puzle(cid) if cid != "" else "el activador de un paso cerrado"
		if _es_enemigo(clave) or clave.begins_with("cofre"):
			(d["detalle"] as PackedStringArray).append("del %s %s«%s»" % [que.to_lower(), marca, titulo])
		else:
			var local: String = id.substr(inst.length() + 1) if id.length() > inst.length() + 1 else ""
			var pieza: String = ("pieza «%s»" % local) if local != "" else ("letra «%s» de su plano" % String(o.get("txt", "?")))
			nombre = "%s: %s%s · %s" % [que, marca, titulo, pieza]
			if clave != "catalogo":
				(d["detalle"] as PackedStringArray).append(_nombre_icono(clave))
	elif de_camp:
		(d["detalle"] as PackedStringArray).append("del campamento goblin")
	d["nombre"] = nombre
	var org: Array = _origen_objeto(o, clave, sid, de_puzle or de_camp)
	d["origen"] = org[0]
	d["origen_dicho"] = org[1]
	d["enlaces"] = _enlaces_de(c, clave, id, sid, inst if de_puzle else "")


## El nombre legible de un objeto: el de su icono (o variante) y, en un cofre, su premio; en una salida, a dónde lleva.
func _nombre_objeto(o: Dictionary, clave: String) -> String:
	var id: String = String(o.get("id", ""))
	var cl: Dictionary = (_lineas_id.get(id, {}) as Dictionary).get("claves", {})
	match clave:
		"cofre_tesoro", "cofre_comun", "cofre_epico", "cofre_legendario":
			var premio: String = _premio_objeto(o, cl)
			return _nombre_icono(clave) + ((" · premio: " + premio) if premio != "" else "")
		"cofre_llave":
			return "Cofre de la llave (la de la puerta del tesoro)"
		"salida":
			return "Salida a " + (String(cl["a"]) if String(cl.get("a", "")) != "" else "otro nivel")
		"entrada":
			return "Llegada «%s» (por aquí se entra viniendo de otro nivel)" % id
		"catalogo":
			return "Pieza «%s»" % String(o.get("txt", "?"))
	return _nombre_icono(clave)


func _premio_objeto(o: Dictionary, cl: Dictionary) -> String:
	if o.has("anadido") and int(o["anadido"]) < _anadidos.size() and String(_anadidos[int(o["anadido"])].get("que", "")) == "cofre":
		var a: Dictionary = _anadidos[int(o["anadido"])]
		var pr_a: Variant = (Generador.COFRES.get(String(a["tipo"]), {}) as Dictionary).get("premios")
		if not (pr_a is Dictionary and (pr_a as Dictionary).has(String(a.get("premio", "")))) and String(a.get("da", "")) != "":
			return _da_dicho(String(a["da"])) + " (sorteado)"          # (un cofre común: lo sorteado, dicho como los demás)
		return _premio_dicho(a)
	var da: String = String(cl.get("da", ""))
	if da == "":
		return ""
	for calidad in Generador.COFRES:
		var pr: Variant = Generador.COFRES[calidad]["premios"]
		if pr is Dictionary and (pr as Dictionary).has(da):
			return String(pr[da])
	return _da_dicho(da)


## «oro:20+pocion:1» → «20 de oro + 1 × pocion».
func _da_dicho(da: String) -> String:
	var partes: PackedStringArray = PackedStringArray()
	for t in da.split("+", false):
		var kv: PackedStringArray = t.split(":")
		var n: String = kv[1] if kv.size() > 1 else ""
		match kv[0]:
			"oro":
				partes.append("%s de oro" % n)
			"tabla":
				partes.append("una tirada de la tabla «%s»" % n.replace("_", " "))
			"glifo":
				partes.append("el glifo «%s»" % n)
			_:
				partes.append(("%s × %s" % [n, kv[0].replace("_", " ")]) if n != "" else kv[0].replace("_", " "))
	return " + ".join(partes)


## Quién puso un objeto: [automatico | receta | mano, dicho]. `de_sala`: es contenido de su sala (pieza de un puzle o de un campamento): manda quien decidió la sala.
func _origen_objeto(o: Dictionary, clave: String, sid: int, de_sala: bool) -> Array:
	var c: Vector2i = o["c"]
	if o.has("anadido"):
		return ["mano", "a mano: añadido"]
	for k in _movidos:
		if (_movidos[k] as Vector2i) == c:
			return ["mano", "a mano: movido (el generador lo puso en (%d, %d))" % [(k as Vector2i).x, (k as Vector2i).y]]
	if de_sala:
		if _puzles.has(sid):
			return ["mano", "a mano: puzle puesto en la sala (pincel, pestaña «Puzles» o panel de la sala)"]
		var caja: Dictionary = _caja_de_sala(sid)
		if ["puzle", "lugar", "jefe", "campamento"].has(String(caja.get("tipo", ""))):
			return ["receta", "receta: caja «%s»%s" % [String(caja["id"]), " (puzle elegido por filtro)" if String(caja["tipo"]) == "puzle" and String(caja.get("plantilla", "")) == "" else ""]]
		if (_par.get("salas_fijas", {}) as Dictionary).has(str(sid)):
			return ["mano", "a mano: sala fijada (su contenido ya no cambia)"]
		return ["automatico", "automático (reparto)"]
	if _receta_activa():
		var caja2: Dictionary = _caja_de_sala(sid)
		if RECETA_PONE.has(clave) or (clave == "cerrojo" and String(caja2.get("tipo", "")) == "combate"):
			return ["receta", "receta: " + (("caja «%s»" % String(caja2["id"])) if not caja2.is_empty() else "una unión del recorrido")]
	return ["automatico", "automático"]


## El nombre corto de lo que hay en una casilla (para los enlaces: «contador de braseros»).
func _nombre_en(c: Vector2i) -> String:
	var objs: Array = _mapa["objetos"]
	for i in range(objs.size()):
		if (objs[i]["c"] as Vector2i) == c:
			var cl: String = _clave_obj(i)
			return _minus("pieza de un puzle" if cl == "catalogo" else _nombre_icono(cl))
	return "algo"


## Lo que une un objeto a otras cosas: lo que lo abre o lo hace aparecer, lo que él abre o hace aparecer, lo que abre su puzle, la tumba del mouro…
func _enlaces_de(c: Vector2i, clave: String, id: String, sid: int, inst: String) -> PackedStringArray:
	var res: PackedStringArray = PackedStringArray()
	var vencer: Dictionary = {}                  # nombre → cuántos (los enemigos de los que depende un cofre)
	var salas_v: Dictionary = {}
	for en in _mapa.get("enlaces", []):
		var de: Vector2i = en["de"]
		var a: Vector2i = en["a"]
		var ap: bool = bool(en.get("aparece", false))
		var pz: bool = bool(en.get("puzle", false))
		var mano: String = " (enlace cambiado a mano)" if _enlaces.has(String(en.get("a_id", ""))) else ""
		if a == c:
			if ap and pz:
				res.append("aparece al resolver: el puzle %s" % _de_sala(de))
			elif ap:
				var nm: String = _nombre_en(de)
				vencer[nm] = int(vencer.get(nm, 0)) + 1
				salas_v[_de_sala(de)] = true
			elif de.x < 0:
				res.append("¡sin enlazar! nada la abre (pincel «enlazar»)")
			else:
				res.append("la abre: %s %s%s" % [_nombre_en(de), _de_sala(de), mano])
		elif de == c:
			if ap:
				res.append("al %s aparece: %s %s" % ["resolverlo" if pz else "vencerlo", _nombre_en(a), _de_sala(a)])
			else:
				res.append("abre: %s %s%s" % [_nombre_en(a), _de_sala(a), mano])
		elif inst != "" and (String(en.get("de_id", "")).begins_with(inst + "_") or (pz and _sala_en(de) == sid)):
			res.append(("al resolver su puzle aparece: %s %s" if ap else "su puzle abre: %s %s") % [_nombre_en(a), _de_sala(a)])
	if not vencer.is_empty():
		var partes: PackedStringArray = PackedStringArray()
		for nm in vencer:
			partes.append(("%d × %s" % [int(vencer[nm]), nm]) if int(vencer[nm]) > 1 else String(nm))
		res.append("aparece al vencer a: %s %s" % [", ".join(partes), " y ".join(PackedStringArray(salas_v.keys()))])
	if clave == "cerrojo":
		res.append("se abre al vencer a los enemigos de su sala")
	var cl: Dictionary = (_lineas_id.get(id, {}) as Dictionary).get("claves", {})
	if cl.has("mamoa") and _lineas_id.has(String(cl["mamoa"])):
		var cm: Vector2i = _lineas_id[String(cl["mamoa"])]["c"]
		res.append("su mámoa (tápala y no vuelve) está en (%d, %d)" % [cm.x, cm.y])
	if clave == "mamoa":
		for oid in _lineas_id:
			if String((_lineas_id[oid]["claves"] as Dictionary).get("mamoa", "")) == id:
				var cmo: Vector2i = _lineas_id[oid]["c"]
				res.append("tumba del mouro de (%d, %d)" % [cmo.x, cmo.y])
	return res


## Lo que la ficha de la casilla `c` no debe tapar: la sala entera si lo que describe es la sala; si no, la casilla.
func _zona_ficha(c: Vector2i) -> Rect2:
	var d: Dictionary = describir_en(c)
	if String(d["clase"]) == "sala":
		var r: Rect2i = _sala_por_id(int(d["sala"]))["rect"]
		return Rect2(_vista.origen + Vector2(r.position) * _vista.escala, Vector2(r.size) * _vista.escala)
	return _vista.rect_de_celda(c)


func _describir_sala(sid: int, d: Dictionary) -> void:
	var s: Dictionary = _sala_por_id(sid)
	var info: Dictionary = _info_sala(sid)
	d["clase"] = "sala"
	d["nombre"] = "Sala %d%s" % [sid, " (claro del bosque)" if String(_par.get("algoritmo", "")) == "bosque" else ""]
	# El título de la sala, si no es el mismo que el de su puzle (el generador les pone a las salas de puzle el título de su puzle).
	if String(s.get("titulo", "")) != "" and String(s["titulo"]) != _titulo_puzle(String(info["puzle"])):
		d["nombre"] = String(d["nombre"]) + " «%s»" % String(s["titulo"])
	d["papel"] = String(info["papel"])
	var pz: String = String(info["puzle"])
	if pz != "":
		var cat: Dictionary = Catalogo.todos()
		d["puzle"] = _titulo_puzle(pz)
		d["validacion"] = String(Catalogo.MARCA_VALIDACION.get(String(cat[pz].get("validacion", "pendiente")), "○")) if cat.has(pz) else ""
	elif bool(s.get("activador", false)):
		d["puzle"] = "el activador de un paso cerrado (lo reparte el dado de barreras)"
	d["fijada"] = bool(info["fija"])
	d["vacia"] = bool(info["vacia"])
	d["tirada"] = int(info["tirada"])
	var esp: Variant = _mapa.get("espejos", {})
	d["reflejada"] = esp is Dictionary and bool((esp as Dictionary).get(sid, false))
	var n: int = 0
	var objs: Array = _mapa["objetos"]
	for i in range(objs.size()):
		if _es_enemigo(_clave_obj(i)) and (s["rect"] as Rect2i).has_point(objs[i]["c"]) and _sala_en(objs[i]["c"]) == sid:
			n += 1
	d["enemigos"] = n
	# Quién la decidió: la receta (su caja) y, encima, lo que se haya hecho a mano.
	var partes: PackedStringArray = PackedStringArray()
	var org: String = "automatico"
	var caja: Dictionary = _caja_de_sala(sid)
	if not caja.is_empty():
		org = "receta"
		partes.append("receta: caja «%s»" % String(caja["id"]))
	var mano: PackedStringArray = PackedStringArray()
	if _puzles.has(sid):
		mano.append("puzle puesto a mano")
	if bool(d["fijada"]):
		mano.append("fijada")
	if bool(d["vacia"]):
		mano.append("dejada vacía")
	if int(d["tirada"]) != 0:
		mano.append("dado propio")
	if _par.get("espejos") is Dictionary and (_par["espejos"] as Dictionary).has(str(sid)):
		mano.append("reflejo elegido")
	if not mano.is_empty():
		org = "mano"
		partes.append("a mano: " + ", ".join(mano))
	if partes.is_empty():
		partes.append("automático")
	d["origen"] = org
	d["origen_dicho"] = "; ".join(partes)


## El texto de la ficha (varias líneas; la última, la casilla, va en gris). "" = nada que contar (fuera del mapa).
func texto_ficha(d: Dictionary) -> String:
	if String(d.get("clase", "fuera")) == "fuera":
		return ""
	var c: Vector2i = d["c"]
	var l: PackedStringArray = PackedStringArray()
	var donde: String = ("sala %d" % int(d["sala"])) if int(d["sala"]) >= 0 else "pasillo"
	match String(d["clase"]):
		"objeto", "cierre":
			l.append(String(d["nombre"]))
			for x in d["detalle"]:
				l.append(String(x))
			l.append("en la %s · puesto: %s" % [donde, String(d["origen_dicho"])] if int(d["sala"]) >= 0 else "en un pasillo · puesto: %s" % String(d["origen_dicho"]))
			for e in d["enlaces"]:
				l.append("→ " + String(e))
		"sala":
			l.append("%s · %s" % [String(d["nombre"]), String(d["papel"])])
			if String(d["puzle"]) != "":
				l.append("puzle: %s%s" % [(String(d["validacion"]) + " ") if String(d["validacion"]) != "" else "", String(d["puzle"])])
			var est: PackedStringArray = PackedStringArray()
			if bool(d["fijada"]):
				est.append("fijada")
			if bool(d["vacia"]):
				est.append("vacía")
			if int(d["tirada"]) != 0:
				est.append("dado propio (tirada %d)" % int(d["tirada"]))
			if bool(d["reflejada"]):
				est.append("reflejada (este ↔ oeste)")
			if not est.is_empty():
				l.append(", ".join(est))
			l.append(_pl(int(d["enemigos"]), "enemigo", "enemigos") if int(d["enemigos"]) > 0 else "sin enemigos")
			l.append("decide: " + String(d["origen_dicho"]))
			if String(d["terreno"]) != "suelo" or bool(d["pintada"]):
				l.append("casilla: %s%s" % [String(d["terreno"]), " (pintada a mano)" if bool(d["pintada"]) else ""])
		"terreno":
			l.append(String(d["nombre"]))
			l.append("en la " + donde if int(d["sala"]) >= 0 else "fuera de las salas")
			l.append(String(d["origen_dicho"]))
	l.append("(%d, %d)" % [c.x, c.y])
	return "\n".join(l)


## Lo mismo en una línea, para la barra de abajo.
func texto_corto(d: Dictionary) -> String:
	if String(d.get("clase", "fuera")) == "fuera":
		return ""
	var c: Vector2i = d["c"]
	var partes: PackedStringArray = PackedStringArray(["(%d, %d)" % [c.x, c.y]])
	match String(d["clase"]):
		"sala":
			partes.append("%s · %s" % [String(d["nombre"]), String(d["papel"])])
			partes.append(String(d["terreno"]))
		"terreno":
			partes.append(String(d["nombre"]))
			partes.append(("sala %d" % int(d["sala"])) if int(d["sala"]) >= 0 else "pasillo")
		_:
			partes.append(String(d["nombre"]))
			partes.append(("sala %d" % int(d["sala"])) if int(d["sala"]) >= 0 else "pasillo")
			partes.append(String(d["origen_dicho"]))
	if bool(d["pintada"]):
		partes.append("pintada a mano")
	return " · ".join(partes)


# --- la leyenda, detrás de «?» ---

func _mostrar_leyenda(si: bool) -> void:
	if _panel_leyenda == null:
		return
	_panel_leyenda.visible = si
	if _btn_leyenda != null:
		_btn_leyenda.set_pressed_no_signal(si)
	_refrescar_leyenda()


## Lo que la leyenda lista: SOLO lo que hay en el mapa que se ve, por grupos (salas · enemigos · objetos · cierres · terreno). Cada entrada:
## {clave, modo (icono | sala | terreno | marca), nombre, y ic o color y letra}. La clave de un objeto es su clave de icono.
func leyenda_presente() -> Dictionary:
	var g: Dictionary = {"salas": [], "enemigos": [], "objetos": [], "cierres": [], "terreno": []}
	if _mapa.is_empty():
		return g
	var vistos: Dictionary = {}
	var corriente: bool = false
	for s in _mapa["salas"]:
		var rol: String = String(s["rol"])
		if not ROLES.has(rol):
			corriente = true
		elif not vistos.has("rol:" + rol):
			vistos["rol:" + rol] = true
			(g["salas"] as Array).append({"clave": "rol:" + rol, "modo": "sala", "color": ROLES[rol][1], "nombre": "sala: " + String(ROLES[rol][0])})
	if corriente:
		(g["salas"] as Array).append({"clave": "rol:", "modo": "sala", "color": Color(0.62, 0.6, 0.56), "nombre": "sala corriente (sin papel)"})
	var est: Dictionary = _vista.estado_salas if _vista != null else {}
	var hay: Dictionary = {}
	for e in est.values():
		hay["fija"] = bool(hay.get("fija", false)) or bool(e.get("fija", false))
		hay["vacia"] = bool(hay.get("vacia", false)) or bool(e.get("vacia", false))
		hay["tirada"] = bool(hay.get("tirada", false)) or int(e.get("tirada", 0)) != 0
	var esp: Variant = _mapa.get("espejos", {})
	hay["espejo"] = esp is Dictionary and (esp as Dictionary).values().has(true)
	for m in [["fija", "■", Color(0.95, 0.78, 0.3), "candado: sala fijada"], ["vacia", "▨", Color(0.55, 0.5, 0.44), "rayado: sala vacía"],
			["tirada", "●", Color(0.95, 0.35, 0.75), "punto: sala con dado propio"], ["espejo", "↔", Color(0.35, 0.85, 0.65), "sala con su puzle reflejado (este ↔ oeste)"]]:
		if bool(hay.get(m[0], false)):
			(g["salas"] as Array).append({"clave": "estado:" + String(m[0]), "modo": "marca", "letra": m[1], "color": m[2], "nombre": m[3]})
	for i in range((_mapa["objetos"] as Array).size()):
		var clave: String = _clave_obj(i)
		if vistos.has(clave):
			continue
		vistos[clave] = true
		var grupo: String = "cierres" if CIERRES_MAPA.has(clave) else ("enemigos" if _es_enemigo(clave) else "objetos")
		(g[grupo] as Array).append({"clave": clave, "modo": "icono", "ic": Vista.icono_de(clave), "nombre": _minus(_nombre_icono(clave))})
	for pu in _mapa["puertas"]:
		if String(pu["tipo"]) == "paso" and not vistos.has("paso"):
			vistos["paso"] = true
			(g["cierres"] as Array).append({"clave": "paso", "modo": "terreno", "color": Color(0.5, 0.33, 0.18), "nombre": "puerta abierta (traviesa marrón)"})
	for en in _mapa.get("enlaces", []):
		var k: String = "enlace:" + ("suelto" if (en["de"] as Vector2i).x < 0 else ("aparece" if bool(en.get("aparece", false)) else ("llave" if bool(en.get("fijo", false)) else "abre")))
		if vistos.has(k):
			continue
		vistos[k] = true
		var dicho: Dictionary = {"enlace:suelto": ["○", Color(1.0, 0.2, 0.15), "círculo rojo: puerta o puente sin enlazar"],
			"enlace:aparece": ["→", Color(0.35, 0.9, 0.45), "flecha verde: lo que hace aparecer un cofre"],
			"enlace:llave": ["→", Color(0.75, 0.55, 0.95), "flecha morada: el cofre de la llave y su puerta"],
			"enlace:abre": ["→", Color(1.0, 0.82, 0.2), "flecha amarilla: el activador y lo que abre"]}
		(g["cierres"] as Array).append({"clave": k, "modo": "marca", "letra": dicho[k][0], "color": dicho[k][1], "nombre": dicho[k][2]})
	if not (_mapa.get("movidos", {}) as Dictionary).is_empty():
		(g["objetos"] as Array).append({"clave": "movido", "modo": "marca", "letra": "┄", "color": Color(0.1, 0.75, 0.85), "nombre": "raya azul: movido a mano (de dónde venía)"})
	var letras: Dictionary = {}
	for f in _mapa["filas"]:
		for ch in String(f):
			letras[ch] = true
	for ch in ["#", ".", "~", "c", "g", "R", ",", "v", " "]:
		if letras.has(ch) or (ch == "." and not letras.is_empty()):
			(g["terreno"] as Array).append({"clave": "terreno:" + ch, "modo": "terreno", "color": TERRENOS[ch][1], "nombre": String(TERRENOS[ch][0])})
	return g


## Rehace el panel de la leyenda (solo si está abierto).
func _refrescar_leyenda() -> void:
	if _panel_leyenda == null:
		return
	_vaciar(_panel_leyenda)
	if not _panel_leyenda.visible:
		return
	var cab: HBoxContainer = HBoxContainer.new()
	var t: Label = _rotulo_pz("LEYENDA · solo lo que hay en este mapa", Color(0.95, 0.75, 0.35), 14)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cab.add_child(t)
	_boton(cab, "✕", func() -> void: _mostrar_leyenda(false), "Cierra la leyenda (vuelve a abrirse con «?», abajo).")
	_panel_leyenda.add_child(cab)
	var g: Dictionary = leyenda_presente()
	var titulos: Dictionary = {"salas": "SALAS", "enemigos": "ENEMIGOS", "objetos": "OBJETOS", "cierres": "CIERRES Y ENLACES", "terreno": "TERRENO"}
	for grupo in ["salas", "enemigos", "objetos", "cierres", "terreno"]:
		var lista: Array = g[grupo]
		if lista.is_empty():
			continue
		_panel_leyenda.add_child(_rotulo_pz(String(titulos[grupo]), Color(0.78, 0.68, 0.5), 11))
		var flujo: HFlowContainer = HFlowContainer.new()
		flujo.add_theme_constant_override("h_separation", 12)
		for e in lista:
			var f: HBoxContainer = HBoxContainer.new()
			f.add_child(Muestra.new(String(e["modo"]), e.get("ic", []), e.get("color", Color.WHITE), String(e.get("letra", ""))))
			var r: Label = _rotulo_pz(String(e["nombre"]), Color(0.9, 0.9, 0.88), 12)
			r.autowrap_mode = TextServer.AUTOWRAP_OFF
			f.add_child(r)
			flujo.add_child(f)
		_panel_leyenda.add_child(flujo)
