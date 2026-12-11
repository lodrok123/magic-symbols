extends Control
## GENERADOR DE MAPAS — la herramienta visual (17/11/2026). Se abre con GENERADOR_MAPAS.cmd (raíz del repo; 2/12), que lanza la escena:
##   tools\Godot_v4.7.2-stable_win64.exe --path . res://herramientas/generador_mapas/GeneradorMapas.tscn
## Izquierda, en pestañas: «Mapa» (los parámetros; cada cambio regenera al momento), «Biblioteca» y «Avanzado» (los parámetros
## opcionales que antes solo se podían poner desde scripts). Centro: la vista previa del mapa (rueda = zoom, botón derecho = mover,
## botón izquierdo = elegir, o pintar con el pincel elegido). Derecha: resumen, el INSPECTOR de lo elegido y el texto exacto del .txt que se escribiría.
## 3/12 (PASO 3, «seleccionar y luego actuar»): con el pincel «elegir», un clic en un objeto, una pieza o una puerta lo selecciona; en el suelo de una sala, la
## sala; fuera (o Esc), nada → el nivel. El INSPECTOR (inspector.gd, columna derecha) enseña lo elegido con su origen y sus acciones, y el clic derecho abre
## un menú con EXACTAMENTE esas acciones (una sola tabla: `acciones_de`). Se arrastra lo elegido para moverlo. Desaparecen las pestañas «Enemigos», «Cofres» y
## «Salidas», el desplegable «Mover enemigo», las listas de puzles del plegado de la biblioteca y los pinceles «enlazar» y «mover» (ver la sección «PASO 3»).
## 3/12 (PASO 4, interfaz): retoques menores desde el inspector: claves y sitio de una pieza (`piezas_mano`), quitar lo del generador (`quitados`), premio de
## cualquier cofre (`premios`) y nombre de sala (`nombres_salas`); los pinceles de terreno (camino, losa, hierba, hierba alta) en la barra.
## Abajo: «Otra semilla» (F5), deshacer y rehacer (Ctrl+Z, Ctrl+Y o Ctrl+Mayús+Z), «Exportar a Godot» (escribe mundo/datos_nivel/mapas/<Nombre>.txt y
## escenas/Prueba<Nombre>.tscn) y «Probar en el juego» (exporta y abre el nivel en otra ventana). NADA se escribe en el proyecto hasta pulsar Exportar.
## El generador es `generador_mazmorra.gd` (datos puros) y lo que escribe los archivos, `exportador_mapa.gd`.
## 11/12 (Pablo: «que sea fácil de usar; aglutina acciones»): la barra de abajo queda en nueve controles: forma, ⚄ todo (F5), «⚄ Una parte ▾» (los dados
## por etapa, que salen de la pestaña Mapa), deshacer, rehacer, pincel, «Ver ▾» (contenido, recorrido, vestido, leyenda, texto del .txt, encajar), «Archivo ▾»
## (abrir, exportar, copiar, hornear, regenerar niveles) y «▶ Probar en el juego». «Borrar retoques» es «Volver todo a automático…» del inspector del nivel.
## Con receta, los controles que anula no salen (una nota lo dice). Los avisos que solo cambian de sala salen en una línea (`avisos_agrupados`).
## 3/12 (FASE 1, «que retocar sea barato»): candado del plano en la barra de abajo («Plano libre» / «Plano fijado»; el primer retoque a mano lo fija solo, y
## con él F5 es «Otra tirada de contenido»); dados por etapa bajo CONTENIDO (pestaña Mapa); clic en una sala con el pincel «ninguno» = elegirla y retocarla
## (panel «Sala N» a la derecha; clic derecho sin arrastrar = su menú): otra tirada, otro puzle, dejar vacía, fijar y «Jugar desde aquí»; y «Retoques sin
## sitio» (panel derecho): nada se borra en silencio al cambiar la forma. Los mapas nuevos llevan `v: 2`; los antiguos se pasan con el aviso del panel derecho.
## 3/12 (FASE 3, «plantillas que rinden más»): en el panel de la sala, TRES ALTERNATIVAS con su dibujo (y «Más…»), «Reflejar (este ↔ oeste)» con tres estados y
## «Editar esta plantilla»; en la pestaña Puzles, el rango de DIFICULTAD del reparto, «Editar plantilla…», «Nueva plantilla…» y «Comprobar plantillas»; el EDITOR DE
## PLANTILLAS (editor_plantilla.gd: texto, hallazgos en vivo, vista previa con pinceles, guardar y probar) ocupa la herramienta hasta «Volver al mapa».
## 3/12 (FASE 2, «el recorrido lo dibuja Pablo»): algoritmo «Recorrido (receta)»: dibujas el grafo del nivel (cajas = salas, líneas = pasos con su cierre) en el
## EDITOR DEL RECORRIDO (editor_recorrido.gd, encima de la vista) y el generador pone una sala por caja y la rellena. «Ver recorrido» (abajo) dibuja ese grafo
## sobre cualquier mapa. Los lugares únicos (la cárcel…) se ponen a mano desde la «Biblioteca» en los mapas sin receta. Recetas: generador_mapas/recetas/*.json.
## 3/12 (PASOS 1 y 1b de docs/ANALISIS_GENERADOR_USABILIDAD_2026-12-03.md): un nombre por cosa en todo lo que se lee (sala, puzle, lugar, dado, fijar solo salas, el candado
## es «Forma bloqueada» / «Forma libre», «libre» ya no se dice de las salas: «sala corriente»); el contenido de la pestaña Mapa en grupos con nombres paralelos; los controles que
## la receta (o el estilo) anula, apagados u ocultos con su motivo; el editor del recorrido se cierra solo desde su cabecera. Al dejar el ratón quieto sobre el mapa sale una
## FICHA (qué es, de qué sala, quién lo puso y con qué se enlaza: `describir_en` + `texto_ficha`, lo mismo que dice en corto la línea de abajo); la LEYENDA va detrás del botón
## «?» y solo lista lo que hay en el mapa; los iconos se distinguen por forma (familia) y color (elemento): ver ICONOS e ICONOS_VARIANTES.
## 3/12 (PASO 2, «una sola biblioteca con filtros»): la pestaña «Puzles» es ahora la BIBLIOTECA (biblioteca.gd): buscador, clases y facetas con su recuento y una lista
## virtual de todo lo que se puede poner (puzles, lugares, jefes y campamento, enemigos, cofres y barril, salidas). Con una sala elegida, clic = ponerlo en esa sala;
## sin sala, queda «en la mano» y el siguiente clic en el mapa lo pone (Esc lo suelta); también se arrastra al mapa. Sustituye a los pinceles de puzle, «Añadir un
## puzle», las casillas de runas, «Lugares únicos», «Otro puzle ▾», «Más… ▾», «Añadir enemigo», «Añadir cofre», «Poner barriles», el «Lleva a» de las salidas y el
## desplegable de plantilla de las cajas del editor del recorrido («Elegir…»). El pincel solo lleva herramientas (y los terrenos: camino, losa, hierba, hierba alta).

const Generador = preload("res://herramientas/generador_mapas/generador_mazmorra.gd")
const Biblioteca = preload("res://herramientas/generador_mapas/biblioteca.gd")                 # 3/12 (paso 2)
const Exportador = preload("res://herramientas/generador_mapas/exportador_mapa.gd")
const Catalogo = preload("res://herramientas/generador_mapas/catalogo_puzles.gd")
const EditorRecorrido = preload("res://herramientas/generador_mapas/editor_recorrido.gd")      # 3/12 (fase 2)
const EditorPlantilla = preload("res://herramientas/generador_mapas/editor_plantilla.gd")      # 3/12 (fase 3)
const Comprobador = preload("res://herramientas/generador_mapas/comprobador_plantillas.gd")    # 3/12 (fase 3): lo mismo que herramientas/comprobar_plantillas.gd
const Lotes = preload("res://herramientas/generador_mapas/lotes.gd")                           # 3/12 (fase 4): «Regenerar niveles…»
const Inspector = preload("res://herramientas/generador_mapas/inspector.gd")                   # 3/12 (paso 3): el inspector de la selección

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
	# 5/12 (Pablo): el loberno que salta (pestaña «Enemigos»): aviso rojo, cae sobre ella desde 2,5-6 u.
	"loberno": ["Ø", Color(0.72, 0.36, 0.2), 3, "loberno (salta)"],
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
	"goblin_escudo", "goblin_coraza", "compana", "coca", "dragon_jefe", "loberno"]       # 3/12: los nuevos (los mismos que Generador.TIPOS_ENEMIGO)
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
	{"t": "nota", "r": "Con receta, el tesoro, la llave, los pasos cerrados y las salidas los dice el recorrido: esos controles no salen aquí.", "alg": "recorrido"},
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
	{"k": "puzles", "r": "Puzles repartidos solos", "t": "int", "min": 0, "max": 12, "a": "Cuántos puzles del catálogo reparte el generador solo, en salas corrientes. Para poner uno concreto en una sala: elige la sala y, en la pestaña «Biblioteca»,\nhaz clic en el puzle (o «Elegir puzle…» en el panel de la sala). El catálogo está en herramientas/generador_mapas/catalogo/ (un .txt por puzle)."},
	{"k": "solo_aceptados", "r": "· solo los aceptados", "t": "bool", "a": "Para MAPAS OFICIALES: el generador solo reparte (y usa de activador) los puzles que Pablo ha ACEPTADO en playtest\n(✔ en la «Biblioteca»; `; validacion aceptado` en su .txt). Los demás se pueden poner a mano, pero avisa."},
	{"t": "sub", "r": "PASOS CERRADOS"},
	{"k": "barreras", "r": "Pasos cerrados (barreras)", "t": "int", "min": 0, "max": 8, "a": "Pasos obligados cerrados por una puerta o un puente que abre un activador (un puzle puesto antes del paso), o por un precipicio.\nLa flecha amarilla de la vista une cada activador con lo que abre. Para cambiarlo a mano: elige la puerta o el puente y «Enlazar con otro activador…» (inspector)."},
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
		"a": "La sala grande (6 × 6 o más) más lejana del inicio se vuelve la arena de un enemigo grande, con vigía y un COFRE LEGENDARIO al vencerlo.\nGólem: con dos limos, y la sala se cierra al entrar (si tiene 6 casillas de boca o menos). Elemental: en una sala del bosque, sin cerrojo (zona abierta).\nTambién se pone a mano en una sala concreta: pestaña «Biblioteca», clase «Jefe o campamento»."},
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
		"a": "El kit con que empieza la jugadora en la escena exportada (Lanzador3D.PROGRESIONES).\nSus sellos y glifos son las RUNAS con que se filtran los puzles del catálogo: solo se reparten solos los que se pueden resolver.\nLa «Biblioteca» enseña de serie solo los puzles que se resuelven con este kit («Solo los que se resuelven con el kit»)."},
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
		"a": "Solo con «Una página» y muros finos. Automático: el ancho y el alto salen del número de salas, el «Lado mínimo» y los planos de los puzles puestos a mano (desde la «Biblioteca»), con la misma cuenta\nque los niveles de playtest. Al cambiar de puzle, el mapa se reajusta; «Ancho» y «Alto» se rellenan solos."},
	{"t": "titulo", "r": "AGUA Y CONTENIDO"},
	{"k": "rio_sinuoso", "r": "Río sinuoso (%)", "t": "int", "serie": 0, "min": 0, "max": 100, "paso": 5, "alg": "bosque",
		"a": "Solo con el bosque abierto: meandros cortos en las orillas del río y un ancho que respira entre «ancho − 1» y «ancho + 1». 0 = el río recto de siempre, idéntico casilla a casilla."},
	{"k": "puzles_combate", "r": "Salas de combate del catálogo", "t": "int", "serie": 0, "min": 0, "max": 12,
		"a": "Cuántas plantillas de combate del catálogo (`; tipo combate`) se reparten solas en salas corrientes. «Puzles repartidos solos» (pestaña Mapa) NUNCA las reparte. 0 = ninguna."},
	# 7/12 (salas mixtas): 0 de serie (los mapas que ya existen salen igual); un mapa nuevo empieza en 0,7.
	{"k": "combates_primero", "r": "Combates de plantilla antes que los puzles", "t": "bool", "serie": false,
		"a": "7/12: reparte primero las salas de combate del catálogo (`puzles_combate`), solo en salas de 9 × 8 o más; las que no caben ahí se reparten después como siempre. Un mapa nuevo empieza marcado; los que ya existen no lo guardan."},
	{"k": "enemigo_minimo", "r": "Enemigos mínimos por sala corriente", "t": "int", "serie": 0, "min": 0, "max": 5,
		"a": "7/12: toda sala corriente (ni inicio, salida, tesoro con llave, campamento, cabaña, jefe ni puzle) que saldría sin enemigos lleva al menos tantos, del reparto del bioma. 0 = como antes. Un mapa nuevo empieza en 1."},
	{"k": "guardia_puzles", "r": "Guardia en las salas de puzle (fracción)", "t": "float", "serie": 0.0, "min": 0.0, "max": 1.0, "paso": 0.1,
		"a": "Salas mixtas: la fracción de las salas de puzle corrientes que se pueden guardar y que llevan 1-2 enemigos cuerpo a cuerpo del bioma (2 si hay 30 casillas libres o más), a 2 casillas o más de toda pieza.\nEl puzle no se abre al vencerlos (sin vigía ni cerrojo). No se guardan las plantillas con barril, trampa, vagoneta, cuerda, tinaja frágil, mecanismo o tiempo, ni las de `; mixta no` (`; mixta si` las fuerza). Con v2 y «Enemigos según el bioma», la mezcla sale de la tabla del bioma (goblins, limos de tierra); si no, goblins. 0 = ninguna."},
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
	{"k": "ventaja_escenario", "r": "Ventaja de escenario en las salas de relleno", "t": "bool", "serie": false,
		"a": "Regla R1 (5/12): una sala con enemigos del reparto por bioma (sin plantilla) lleva además UN barril o jarrón en una casilla que no corta el paso, para que la jugadora tenga algo que usar a su favor (de doble filo). Solo con «Enemigos según el bioma».\nUn mapa nuevo empieza marcado. Una receta lo apaga con \"ventaja_escenario\": false en su raíz. Tabla: VENTAJAS_DE_ESCENARIO en catalogo_puzles.gd."},
	# 7/12 (Pablo: «que no sean salas vacías, mete densidad en la generación»): encendido (1,0) en un mapa nuevo; los que ya existen no lo guardan y salen igual.
	{"k": "vestido", "r": "Vestido de ruinas (densidad)", "t": "float", "serie": 0.0, "min": 0.0, "max": 3.0, "paso": 0.25, "estilo": "ruinas",
		"a": "Solo con el estilo «ruinas»: atrezo de la Ciudadela de Gondemunde (el PPTX) según el papel de cada sala. Celdas: lecho de paja, letrina, cuencos, cepos, grilletes y pintadas.\nGuardia: mesa con banquetas, estantes, barriles y ganchos de llaves. Almacén: cajas, barriles y sacos. Patio (la sala corriente más grande): pozo con losas grabadas, árbol joven y hierba.\nTesoro: arcón, velas y monedas. Pasillos: soportes de antorcha, grilletes y losas levantadas por raíces. Salas de puzle: solo lo que va contra el muro.\nLos muebles van pegados al muro, en la media casilla que deja libre el muro fino (no quitan casillas al juego); la mesa, las cajas del centro, el pozo y el árbol sí bloquean la suya.\n1,0 = de serie en un mapa nuevo; 2,0 = el doble; 0 = nada. Código: `_vestir_ruinas` en generador_mazmorra.gd."},
	# 7/12 (tarjeta «la luz marca el objetivo del puzle y los faroles los accesos»): encendido en un mapa nuevo; los que ya existen no lo guardan y salen igual.
	{"k": "luz_objetivo", "r": "Luz sobre el objetivo y faroles en las puertas", "t": "bool", "serie": false, "estilo": "ruinas",
		"a": "Solo en las ruinas con techo de sombra. Cada sala de puzle recibe un boquete en el techo cuyo charco de sol cae sobre su objetivo (el cofre, el mecanismo, la palanca…, por ese orden),\ny cada puerta un farol con luz en el muro, a dos casillas; los demás faroles no dan luz. Hasta 14 luces de farol por mapa. Un mapa nuevo empieza marcado.\nCódigo: `objetivos_puzle` en exportador_mapa.gd y `_vest_faroles_acceso` en generador_mazmorra.gd."},
	{"t": "titulo", "r": "NIVEL"},
	{"k": "titulo_nivel", "r": "Título del rótulo", "t": "texto", "serie": "", "a": "El texto del rótulo que sale la primera vez que se entra al mapa (con «Rótulo al entrar»), en vez del nombre del nivel. Vacío = el nombre del nivel."},
	# 5/12 (Pablo: «Sí, enlázalo»): apagado de serie también en un mapa nuevo; los mapas que existen no lo guardan y no cambian.
	{"k": "aspecto_piloto", "r": "Aspecto del piloto de arte y cámara A (bosque y cueva)", "t": "bool", "serie": false,
		"a": "Con el estilo «cueva» (11/12): la escena sale con el aspecto de la Cueva de Terra Fina (suelo de la prueba 59, luz tenue con antorchas, vestido y hitos del piloto de cueva V5) calculado desde las salas del mapa:\nel generador escribe `tema=…` en la zona de cada sala y las líneas `; atrezo`, `; antorcha` y `; techo` en el propio mapa (`_vestir_cueva`); el guion piloto_cueva_gen.gd saca focos, hitos y recorrido de esos temas. Una sala de la receta puede forzar el tema con \"tema\": \"mina\".\nCon el estilo «bosque». La escena se exporta con el aspecto del piloto de arte V8 (luz de tarde, suelo, hierba, masas de árboles propios y matas de cierre) calculado desde este mapa,\ny arranca con la cámara A (persecución). No pone hitos ni rincones. El mapa se escribe cuadrado (se completa con bosque por el este o el sur): conviene que «Ancho» y «Alto» sean iguales y no pasen de 48.\nLa primera vez que se abre el nivel tarda más (calcula y guarda relieve y suelo). En la vista de la herramienta no cambia nada: se ve al jugar el nivel."},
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
	## 3/12 (paso 3): lo elegido que se puede mover se ARRASTRA (pulsar sobre ello, mover, soltar) o, con «Mover» del inspector, se suelta con el siguiente clic.
	## Solo al soltar se regenera el mapa. (Antes era el pincel «mover».)
	signal soltada(c: Vector2i)
	## Lo que está en la mano de la biblioteca (pincel «poner:…»): un clic, sin arrastre.
	signal clicada(c: Vector2i)
	## 3/12 (fase 1; paso 3): con el pincel «elegir», un clic izquierdo elige lo que hay (objeto, pieza, puerta, sala o nada); un clic derecho SIN arrastrar abre
	## el menú de lo que hay ahí (arrastrando, sigue moviendo la vista).
	signal sala_clicada(c: Vector2i)
	signal menu_sala(c: Vector2i, pos: Vector2)
	## 3/12 (paso 2): una fila de la biblioteca arrastrada y soltada sobre la casilla `c`.
	signal soltada_biblioteca(c: Vector2i, entrada: Dictionary)
	const UMBRAL_CLIC: float = 5.0                    ## píxeles que puede moverse el ratón con el botón derecho pulsado y seguir siendo un clic
	var sala_sel: int = -1                            ## la sala elegida (borde azul)
	var estado_salas: Dictionary = {}                 ## id de sala → {fija: bool, vacia: bool, tirada: int}: el candado, el rayado y el punto de la vista
	var _derecho_de: Vector2 = Vector2.ZERO
	var _derecho_lejos: bool = false
	var resaltada: Vector2i = Vector2i(-1, -1)        ## el extremo elegido mientras se enlaza (anillo cian)
	var arrastre_de: Vector2i = Vector2i(-1, -1)      ## casilla del elemento agarrado ((-1, -1) = ninguno)
	var arrastre_a: Vector2i = Vector2i(-1, -1)       ## casilla bajo el cursor mientras se arrastra
	var suelta_con_clic: bool = false                 ## 3/12 (paso 3): «Mover» del inspector: lo agarrado sigue al ratón y el siguiente clic lo suelta
	var sel_c: Vector2i = Vector2i(-1, -1)            ## 3/12 (paso 3): la casilla de lo elegido (anillo blanco)
	var marcadas: Array = []                          ## 3/12 (paso 3): las casillas que se están eligiendo para una clave de pieza («elegir en el mapa»)

	var mapa: Dictionary = {}
	var escala: float = 16.0
	var origen: Vector2 = Vector2.ZERO
	var pincel: String = ""
	var _moviendo: bool = false
	var _pintando: bool = false
	var _tam: Vector2i = Vector2i.ZERO

	var ver_contenido: bool = true
	## 11/12: la capa del VESTIDO de cueva (casilla «Vestido» del pie): un punto por pieza de atrezo, las antorchas en naranja, lo quitado con una cruz, lo
	## movido con una raya desde su sitio y las casillas «sin vestir» rayadas. Con la capa encendida, un clic en una casilla con vestido elige su vestido.
	var ver_vestido: bool = false
	## 3/12 (fase 2): «Ver recorrido»: {nodos: [{c: Vector2 (casillas), num, nombre, mal, nudo}], aristas: [{a, b, cierre, icono: Vector2, mal}],
	## abre: [{de, a, cierre}]} en casillas ({} = no se dibuja). Lo calcula la herramienta (`_datos_recorrido`).
	var recorrido: Dictionary = {}
	var seleccion: String = ""                     ## id del activador resaltado mientras se enlaza una puerta («Enlazar con otro activador…»)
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

	## 3/12 (paso 2): arrastrar desde la biblioteca y soltar en el mapa (la fila trae `{"biblioteca": entrada}`).
	func _can_drop_data(_pos: Vector2, data: Variant) -> bool:
		return data is Dictionary and (data as Dictionary).has("biblioteca") and not mapa.is_empty()

	func _drop_data(pos: Vector2, data: Variant) -> void:
		soltada_biblioteca.emit(celda_en(pos), (data as Dictionary)["biblioteca"])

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
				# 3/12 (paso 3): pulsar = elegir (quien escucha pone `arrastre_de` si lo elegido se puede mover); soltar en otra casilla = moverlo ahí.
				# Con «Mover» del inspector (`suelta_con_clic`), el clic suelta lo agarrado.
				var cel: Vector2i = celda_en(b.position)
				if b.pressed and suelta_con_clic and arrastre_de.x >= 0:
					arrastre_de = Vector2i(-1, -1)
					suelta_con_clic = false
					soltada.emit(cel)                  # (quien escucha no hace nada si es la misma casilla)
				elif b.pressed:
					arrastre_a = cel
					sala_clicada.emit(cel)
				elif arrastre_de.x >= 0 and not suelta_con_clic:
					arrastre_de = Vector2i(-1, -1)
					soltada.emit(cel)
				queue_redraw()
			elif b.button_index == MOUSE_BUTTON_LEFT and pincel.begins_with("poner"):
				if b.pressed:
					clicada.emit(celda_en(b.position))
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
		if ver_vestido:
			_dibujar_vestido(e)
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
				# El número de la sala, en una chapa oscura que se lea sobre cualquier fondo: es el que dicen la ficha, el inspector de la sala y los desplegables «Llevar… a la sala».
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
		# 3/12 (paso 3): lo elegido (anillo blanco con borde oscuro) y las casillas que se eligen para una clave de pieza.
		if sel_c.x >= 0:
			var ps: Vector2 = origen + (Vector2(sel_c) + Vector2(0.5, 0.5)) * e
			draw_arc(ps, e * 0.72, 0.0, TAU, 32, C_TINTA, 5.0)
			draw_arc(ps, e * 0.72, 0.0, TAU, 32, Color.WHITE, 2.5)
		for mc in marcadas:
			draw_rect(Rect2(origen + Vector2(mc) * e, Vector2(e, e)), Color(0.1, 0.85, 0.95, 0.4))
			draw_rect(Rect2(origen + Vector2(mc) * e, Vector2(e, e)), Color(0.1, 0.85, 0.95), false, 2.0)
		# El elemento agarrado (arrastrado, o con «Mover») y la casilla donde se soltaría.
		if arrastre_de.x >= 0 and (arrastre_a != arrastre_de or suelta_con_clic):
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

	## 11/12: la capa del vestido (ver `ver_vestido`). Varias piezas en una casilla se reparten en un corro pequeño para que se cuenten.
	func _dibujar_vestido(e: float) -> void:
		var par: Dictionary = mapa["parametros"]
		var sin_v: Variant = par.get("sin_vestir", [])
		if sin_v is Array:
			for t in sin_v:
				var xy: PackedStringArray = String(t).split(",")
				if xy.size() != 2:
					continue
				var caja: Rect2 = Rect2(origen + Vector2(xy[0].to_int(), xy[1].to_int()) * e, Vector2(e, e))
				draw_rect(caja, Color(0.35, 0.3, 0.25, 0.35))
				draw_line(caja.position, caja.end, Color(0.2, 0.15, 0.1, 0.8), 1.5)
				draw_rect(caja, Color(0.2, 0.15, 0.1, 0.8), false, 1.5)
		var por_casilla: Dictionary = {}
		for v in mapa.get("vestido", []):
			var c: Vector2i = v["c"]
			if not por_casilla.has(c):
				por_casilla[c] = []
			(por_casilla[c] as Array).append(v)
		var r: float = maxf(1.5, e * 0.11)
		for c in por_casilla:
			var lista: Array = por_casilla[c]
			var cen: Vector2 = origen + (Vector2(c) + Vector2(0.5, 0.5)) * e
			for k in range(lista.size()):
				var v: Dictionary = lista[k]
				var p: Vector2 = cen + (Vector2.from_angle(TAU * k / lista.size()) * e * 0.24 if lista.size() > 1 else Vector2.ZERO)
				if bool(v["quitado"]):
					var d: float = r * 1.3
					draw_line(p + Vector2(-d, -d), p + Vector2(d, d), Color(0.85, 0.2, 0.15, 0.9), 1.5)
					draw_line(p + Vector2(-d, d), p + Vector2(d, -d), Color(0.85, 0.2, 0.15, 0.9), 1.5)
					continue
				var antorcha: bool = String(v["antorcha"]) != ""
				draw_circle(p, (r * 1.6 if antorcha else r) + 1.0, C_TINTA)
				draw_circle(p, r * 1.6 if antorcha else r, Color(1.0, 0.55, 0.15) if antorcha else Color(0.62, 0.78, 0.45))
				if (v["de"] as Vector2i) != c:
					var p0: Vector2 = origen + (Vector2(v["de"]) + Vector2(0.5, 0.5)) * e
					draw_dashed_line(p0, p, Color(0.62, 0.78, 0.45, 0.9), 1.5, 3.0)
					draw_arc(p0, r * 1.4, 0.0, TAU, 12, Color(0.62, 0.78, 0.45, 0.9), 1.0)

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
var _anadidos: Array = []                 ## enemigos y cofres añadidos a mano: [{que, tipo, premio, c}]
## La SALIDA que está en la mano de la biblioteca se pone con estos ajustes de serie (3/12, paso 3: la pestaña «Salidas» ya no existe; una vez puesta, se
## ajusta en el inspector de la salida): a qué nivel lleva ("" = ninguna en la mano), por qué llegada se entra allí, cómo se activa (pisar | usar), cuántas
## casillas ocupa, cómo se llega ("" tal cual | sendero | boca), si lleva marca y cómo se llama la llegada de aquí ("" = automático).
var _sa_nivel: String = ""
var _sa_entrada: String = ""
var _sa_modo: String = "pisar"
var _sa_ancho: int = 1
var _sa_acceso: String = ""
var _sa_marca: bool = true
var _sa_llegada: String = ""
## Llegadas que un nivel crea por código y no están en su .txt (para que salgan en el desplegable).
const LLEGADAS_POR_CODIGO: Dictionary = {"MonteSumicio": ["desde_fraga"]}
var _en_tipo: String = ""                 ## el enemigo en la mano de la biblioteca ("" = ninguno)
var _co_calidad: String = ""              ## el cofre en la mano: su calidad ("" = ninguno)…
var _co_premio: String = ""               ## …y su recompensa (la primera; se cambia luego en el inspector del cofre)
var _ba_activo: bool = false              ## 24/11: el barril de pólvora en la mano
## 3/12 (PASO 3): lo SELECCIONADO. {clase: nivel | sala | objeto | pieza | cierre, sala, c, id (estable: `id_estable` del motor, el id de la pieza o «sala:N»),
## i (su sitio en `_mapa.objetos`), tipo, icono}. No entra en deshacer (como la sala elegida de antes). Tras regenerar se busca otra vez por su id.
var _sel: Dictionary = {"clase": "nivel"}
var _insp: Inspector = null               ## el inspector (columna derecha)
## Lo que se está ELIGIENDO en el mapa con el siguiente clic ({} = nada): {para: enlace (puerta → su activador) | aparicion_cofre (cofre → lo que lo hace
## aparecer) | aparicion_enemigo (enemigo → cofre) | casillas (clave de una pieza: varios clics y «Listo»), …}. Esc lo deja.
var _eligiendo: Dictionary = {}
var _agarrado: Vector2i = Vector2i(-1, -1) ## lo que se está moviendo (arrastre o «Mover»): su casilla
var _acciones_menu: Array = []            ## las acciones del último menú de clic derecho (las mismas que el inspector)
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
var _abrir: PopupMenu = null            ## 11/12: submenú «Abrir mapa generado» del menú «Archivo»
var _menu_archivo: MenuButton = null     ## 11/12: abrir, exportar, copiar texto, hornear, regenerar niveles (antes cinco botones sueltos)
var _menu_ver: MenuButton = null         ## 11/12: lo que se ve: contenido, recorrido, vestido, leyenda, texto del .txt, encajar (antes cuatro casillas y dos botones)
var _btn_dados: MenuButton = null        ## 11/12: «⚄ Una parte»: los dados por etapa (antes catorce botones en la pestaña Mapa)
var _caja_texto: VBoxContainer = null    ## 11/12: el texto del .txt, plegado de serie (menú «Ver»)
var _confirmar: ConfirmationDialog = null
var _tras_confirmar: Callable = Callable()
var _lista_puzles: VBoxContainer = null  ## pestaña «Biblioteca», plegado de abajo: el reparto y los puzles de este mapa (se rehace cada vez que cambia el mapa)
var _biblio: Biblioteca = null           ## 3/12 (paso 2): la biblioteca (pestaña «Biblioteca»)
var _mano: Dictionary = {}               ## 3/12 (paso 2): la entrada de la biblioteca que está «en la mano» ({} = ninguna): el siguiente clic en el mapa la pone
var _destino_caja: String = ""           ## 3/12 (paso 2): la caja del editor del recorrido para la que se elige en la biblioteca ("" = ninguna)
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
var _panel_leyenda: VBoxContainer = null ## 3/12 (paso 1b): la leyenda, plegada (11/12: se abre desde el menú «Ver»)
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
var _aviso_v: HBoxContainer = null        ## «mapa antiguo: un solo dado» + «Pasar a dados por etapa»
var _panel_sala: VBoxContainer = null
var _panel_sin_sitio: VBoxContainer = null
var _menu_sala: PopupMenu = null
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
var _ver_recorrido: bool = false          ## «Recorrido» del menú «Ver»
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
var _btn_elegir_pz: Button = null         ## 3/12 (paso 2): «Elegir puzle…» del panel de sala (abre la biblioteca con «cabe en esta sala»)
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
	if k.keycode == KEY_ESCAPE and (not _mano.is_empty() or _destino_caja != ""):
		_soltar_mano()                            # 3/12 (paso 2): Esc suelta lo que está en la mano (o deja de elegir para una caja)
		accept_event()
	elif k.keycode == KEY_ESCAPE and (not _eligiendo.is_empty() or _vista.suelta_con_clic):
		_dejar_de_elegir("Dejado.")               # 3/12 (paso 3): Esc deja lo que se estaba eligiendo en el mapa o moviendo
		accept_event()
	elif k.keycode == KEY_ESCAPE and String(_sel.get("clase", "nivel")) != "nivel":
		_seleccionar({"clase": "nivel"})          # 3/12 (paso 3): Esc deselecciona: el inspector enseña el nivel
		accept_event()
	elif k.keycode == KEY_F5:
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
	_dejar_de_elegir("")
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
	# 3/12 (paso 4): y los retoques finos (piezas, quitados, premios, nombres de sala), que viven en `_par`.
	return {"casillas": _retoques.size(), "puzles": _puzles.size(), "movidos": _movidos.size(), "anadidos": _anadidos.size(),
		"enlaces": _enlaces.size(), "apariciones": _apariciones.size(), "salas": _ids_con_estado().size(), "sin_sitio": _sin_sitio().size(),
		"piezas": _dic_par("piezas_mano").size(), "quitados": _lista_par("quitados").size(), "premios": _dic_par("premios").size(), "nombres": _dic_par("nombres_salas").size(),
		"vestido": _lista_par("vestido_quitado").size() + _dic_par("vestido_movido").size() + _lista_par("sin_vestir").size()}


## 3/12 (paso 4): un retoque fino de `_par` que es un diccionario (piezas_mano, premios, nombres_salas) o una lista (quitados); vacío si no está.
func _dic_par(k: String) -> Dictionary:
	var v: Variant = _par.get(k, {})
	return v if v is Dictionary else {}


func _lista_par(k: String) -> Array:
	var v: Variant = _par.get(k, [])
	return v if v is Array else []


## Lo pone en `_par` o, si queda vacío, quita la clave (un mapa sin retoques finos no lleva la clave: su texto no cambia).
func _poner_par(k: String, v: Variant) -> void:
	if (v is Dictionary and (v as Dictionary).is_empty()) or (v is Array and (v as Array).is_empty()):
		_par.erase(k)
	else:
		_par[k] = v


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
	if int(r["piezas"]) > 0:
		t.append(_pl(int(r["piezas"]), "pieza de puzle retocada", "piezas de puzle retocadas"))
	if int(r["quitados"]) > 0:
		t.append(_pl(int(r["quitados"]), "objeto del generador quitado", "objetos del generador quitados"))
	if int(r["premios"]) > 0:
		t.append(_pl(int(r["premios"]), "premio de cofre cambiado", "premios de cofre cambiados"))
	if int(r["nombres"]) > 0:
		t.append(_pl(int(r["nombres"]), "sala con nombre", "salas con nombre"))
	if int(r["vestido"]) > 0:
		t.append(_pl(int(r["vestido"]), "retoque del vestido", "retoques del vestido"))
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
	# Tres pestañas: «Mapa» (los parámetros de siempre), «Biblioteca» (3/12, paso 2: todo lo que se puede poner, con filtros) y «Avanzado» (los parámetros
	# opcionales que solo se ponían desde scripts). 3/12 (paso 3): «Enemigos», «Cofres» y «Salidas» ya no están: lo que hay en el mapa se elige y se cambia en
	# el INSPECTOR (columna derecha) o con su menú de clic derecho; añadir es de la biblioteca.
	var pestanas: TabContainer = TabContainer.new()
	pestanas.custom_minimum_size = Vector2(500, 0)
	cuerpo.add_child(pestanas)
	var barra: ScrollContainer = ScrollContainer.new()
	barra.name = "Mapa"
	barra.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	pestanas.add_child(barra)
	# 3/12 (paso 2): la BIBLIOTECA ocupa la pestaña; debajo, plegado, el reparto automático (3/12, paso 3: sin las listas de puzles puestos y repartidos, que ya
	# dicen el inspector de cada sala y el del nivel).
	var pest_bib: VBoxContainer = VBoxContainer.new()
	pest_bib.name = "Biblioteca"
	pest_bib.add_theme_constant_override("separation", 6)
	pestanas.add_child(pest_bib)
	_biblio = Biblioteca.new()
	_biblio.pintor_icono = func(ci: CanvasItem, cen: Vector2, lado: float, clave: String, alt: String) -> void:
		var cl: String = clave if ICONOS_VARIANTES.has(clave) or ICONOS.has(clave) else alt
		var ic: Array = Vista.icono_de(cl)
		Vista.dibujar_icono(ci, cen, lado, ic, String(ic[0]), ci.get_theme_default_font(), 12)
	_biblio.elegida.connect(_al_elegir_biblioteca)
	_biblio.pide_catalogo.connect(_al_pedir_catalogo)
	_biblio.cancelada.connect(_soltar_mano)
	pest_bib.add_child(_biblio)
	var plegado_pz: FoldableContainer = FoldableContainer.new()
	plegado_pz.title = "Reparto automático"
	plegado_pz.folded = true
	var barra_pz: ScrollContainer = ScrollContainer.new()
	barra_pz.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	barra_pz.custom_minimum_size = Vector2(0, 300)
	plegado_pz.add_child(barra_pz)
	pest_bib.add_child(plegado_pz)
	_lista_puzles = VBoxContainer.new()
	_lista_puzles.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_lista_puzles.add_theme_constant_override("separation", 6)
	barra_pz.add_child(_lista_puzles)
	var lista_av: VBoxContainer = _pestana(pestanas, "Avanzado")
	lista_av.add_theme_constant_override("separation", 3)
	# Al cambiar de pestaña no se queda una herramienta puesta (3/12: salvo lo que está en la mano o la caja para la que se elige: sus ajustes pueden estar en otra pestaña).
	pestanas.tab_changed.connect(func(_i: int) -> void:
		if _mano.is_empty() and _destino_caja == "":
			_herramienta(""))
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
	_vista.soltada.connect(_al_soltar)
	_vista.sobre.connect(_al_pasar)
	_vista.sala_clicada.connect(_al_clicar_sala)
	_vista.menu_sala.connect(_al_menu_sala)
	_vista.soltada_biblioteca.connect(_al_soltar_biblioteca)             # 3/12 (paso 2)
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
	_editor.pide_plantilla.connect(_elegir_para_caja)                    # 3/12 (paso 2): «Elegir…» de una caja abre la biblioteca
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
	# 3/12 (paso 3): el INSPECTOR de lo elegido (nada → el nivel), donde antes estaba el panel «Sala N». `_panel_sala` es él (el nombre se queda: lo usan la
	# prueba y la captura de las fases de antes).
	_insp = Inspector.new()
	_insp.pintor_icono = func(ci: CanvasItem, cen: Vector2, lado: float, clave: String) -> void:
		var ic: Array = Vista.icono_de(clave)
		Vista.dibujar_icono(ci, cen, lado, ic, String(ic[0]), ci.get_theme_default_font(), 12)
	der.add_child(_insp)
	_panel_sala = _insp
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
	# 11/12: el texto del .txt ya no ocupa media columna siempre: se enseña desde «Ver ▸ Texto del .txt» (y «Archivo ▸ Copiar texto» lo copia sin verlo).
	_caja_texto = VBoxContainer.new()
	_caja_texto.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_caja_texto.visible = false
	der.add_child(_caja_texto)
	var rot: Label = Label.new()
	rot.text = "Lo que se escribiría en mapas/<Nombre>.txt:"
	_caja_texto.add_child(rot)
	_texto = TextEdit.new()
	_texto.editable = false
	_texto.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_texto.custom_minimum_size = Vector2(0, 220)          # 3/12: dentro del ScrollContainer, sin mínimo se quedaría en cero
	_texto.add_theme_font_override("font", _mono)
	_texto.add_theme_font_size_override("font_size", 13)
	_caja_texto.add_child(_texto)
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
	# 11/12 (Pablo: «evita que haya muchas cosas distintas, aglutina acciones»): la barra pasa de 17 controles a 9. Los dados por etapa (antes 14 botones en la
	# pestaña Mapa) van a «⚄ Una parte ▾»; lo que se ve (contenido, recorrido, vestido, leyenda, texto del .txt, encajar) a «Ver ▾»; abrir, exportar, copiar,
	# hornear y regenerar niveles a «Archivo ▾»; «Borrar retoques» al inspector del nivel, junto a la lista de lo puesto a mano. Fuera de menú solo queda lo de
	# cada momento: la forma, el dado de todo, deshacer, el pincel y «Probar en el juego».
	_btn_dados = MenuButton.new()
	_btn_dados.text = "⚄ Una parte ▾"
	_btn_dados.flat = false
	_btn_dados.about_to_popup.connect(_llenar_menu_dados)
	_btn_dados.get_popup().id_pressed.connect(_al_menu_dados)
	pie.add_child(_btn_dados)
	_btn_deshacer = _boton(pie, "Deshacer", _deshacer_paso, "")
	_btn_rehacer = _boton(pie, "Rehacer", _rehacer_paso, "")
	_actualizar_botones_deshacer()
	var lp: Label = Label.new()
	lp.text = "   Pincel:"
	pie.add_child(lp)
	_pincel = OptionButton.new()
	_llenar_pincel()
	_pincel.tooltip_text = "Con un pincel elegido, el botón izquierdo pinta sobre la vista. El contenido (enemigos, cofres…) se recoloca solo."
	_pincel.item_selected.connect(_al_elegir_pincel)
	pie.add_child(_pincel)
	_menu_ver = MenuButton.new()
	_menu_ver.text = "Ver ▾"
	_menu_ver.flat = false
	_menu_ver.tooltip_text = "Qué se dibuja sobre el mapa y qué paneles se enseñan."
	_menu_ver.about_to_popup.connect(_llenar_menu_ver)
	_menu_ver.get_popup().id_pressed.connect(_al_menu_ver)
	_menu_ver.get_popup().hide_on_checkable_item_selection = false
	pie.add_child(_menu_ver)
	_menu_archivo = MenuButton.new()
	_menu_archivo.text = "Archivo ▾"
	_menu_archivo.flat = false
	_menu_archivo.tooltip_text = "Abrir un mapa, exportarlo, copiar su texto, hornearlo y regenerar todos los niveles."
	var pa: PopupMenu = _menu_archivo.get_popup()
	_abrir = PopupMenu.new()
	_abrir.about_to_popup.connect(_llenar_abrir)
	_abrir.id_pressed.connect(_al_abrir)
	pa.add_submenu_node_item("Abrir mapa generado", _abrir, 0)
	pa.set_item_tooltip(0, "Recupera los parámetros (y los retoques) de un mapa que exportó esta herramienta.")
	pa.add_separator()
	for it in MENU_ARCHIVO:
		pa.add_item(String(it[1]), int(it[0]))
		pa.set_item_tooltip(pa.item_count - 1, String(it[2]))
	pa.id_pressed.connect(_al_menu_archivo)
	pie.add_child(_menu_archivo)
	var probar: Button = _boton(pie, "▶ Probar en el juego", func() -> void: _exportar(true), "Exporta (mapas/<Nombre>.txt y escenas/Prueba<Nombre>.tscn) y abre el nivel en otra ventana.")
	probar.add_theme_color_override("font_color", Color(0.55, 0.9, 0.6))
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
	# 3/12: el menú de una sala (clic derecho sin arrastrar). 3/12 (paso 2): su «Otro puzle» es «Elegir puzle…» (la biblioteca filtrada por «cabe en esta sala»).
	_menu_sala = PopupMenu.new()
	_menu_sala.id_pressed.connect(_al_elegir_menu_sala)
	add_child(_menu_sala)
	_biblio.poner_catalogo(Catalogo.todos(), _niveles_juego())          # 3/12 (paso 2)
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
	_decir("Nada se escribe en el proyecto hasta «▶ Probar en el juego» o «Archivo ▸ Exportar a Godot». Rueda = zoom · botón derecho = mover la vista · clic (pincel «elegir») = elegir lo que hay y verlo en el inspector; clic derecho = su menú; arrastrar lo elegido = moverlo · lo que se pone sale de la «Biblioteca».")


## Los pinceles: SOLO terreno (3/12, paso 2: poner puzles, lugares, jefes, enemigos y cofres es de la biblioteca; paso 3: enlazar y mover son acciones del
## inspector). Elegir (ninguno), pintar pared, suelo y agua, los terrenos pintados a mano del motor (camino, losa, hierba y hierba alta:
## Generador.LETRAS_TERRENO_MANO) y la goma.
const PINCELES: Array = [["", "elegir (clic = ver en el inspector)"], ["#", "# pared"], [".", ". suelo"], ["~", "~ agua"], ["g", "camino (tierra pisada)"], ["R", "losa"],
	[",", "hierba"], ["v", "hierba alta"], ["borrar", "goma (quita el retoque)"]]


## Rellena el desplegable de pinceles y deja elegido el mismo pincel si sigue existiendo.
func _llenar_pincel() -> void:
	var antes: String = String(_pincel.get_item_metadata(_pincel.selected)) if _pincel.item_count > 0 and _pincel.selected >= 0 else ""
	_pincel.clear()
	for it in PINCELES:
		_pincel.add_item(String(it[1]))
		_pincel.set_item_metadata(_pincel.item_count - 1, String(it[0]))
	var elegido: int = 0
	for i in range(_pincel.item_count):
		if String(_pincel.get_item_metadata(i)) == antes:
			elegido = i
	_pincel.select(elegido)
	if _vista != null:
		_vista.pincel = String(_pincel.get_item_metadata(elegido))


## «Recargar catálogo» (menú «⋯» de la biblioteca): vuelve a leer catalogo/*.txt (tras editar una plantilla ya no hace falta cerrar y abrir la herramienta),
## rehace la biblioteca y regenera.
func _recargar_catalogo() -> void:
	Catalogo.recargar()
	var cat: Dictionary = Catalogo.todos()
	_alt_cache = [-1, null, []]
	if _biblio != null:
		_biblio.poner_catalogo(cat, _niveles_juego())
	if not _mano.is_empty() and _biblio != null and _biblio.entrada(String(_mano["id"])).is_empty():
		_soltar_mano()                                    # lo que estaba en la mano ya no existe
	_sucio = true
	_decir("Catálogo recargado desde el disco: %d plantillas." % cat.size())


func _al_ver_contenido(si: bool) -> void:
	_vista.ver_contenido = si
	_vista.queue_redraw()


## 11/12: «Archivo ▾» (antes cinco botones en la barra): [id, texto, ayuda]. «Abrir mapa generado» es su submenú (id 0).
const MENU_ARCHIVO: Array = [
	[1, "Exportar a Godot", "Escribe mapas/<Nombre>.txt y escenas/Prueba<Nombre>.tscn (sin abrir el juego; para abrirlo, «▶ Probar en el juego»)."],
	[2, "Copiar texto del .txt", "Copia el .txt al portapapeles sin escribir nada."],
	[3, "Hornear…", "Exporta y convierte el nivel en mundo/datos_nivel/Nivel_<Nombre>.tscn, EDITABLE en Godot (mover, girar, borrar y añadir piezas a mano).\nEs lo mismo que pulsar F9 dentro del juego. Es el último paso: con el nivel horneado, la herramienta ya no vuelve a exportar ese nombre."],
	[4, "Regenerar niveles…", "Comprueba TODOS los niveles generados (o los de un lote) con el código de hoy: cuáles quedan igual, cuáles cambiarían y qué,\ny deja elegir cuáles reescribir (con copia de lo anterior). Los retoques de cada .txt mandan. Mientras comprueba, la herramienta sigue funcionando."],
]


func _al_menu_archivo(id: int) -> void:
	match id:
		1:
			_exportar(false)
		2:
			_copiar_texto()
		3:
			_hornear()
		4:
			_abrir_regenerar()


## 11/12: «Ver ▾» (antes las casillas «Contenido», «Ver recorrido» y «Vestido» y los botones «?» y «Encajar vista», y el texto del .txt siempre abierto).
## Se rehace al desplegarlo: «Vestido» solo sale con un mapa que lo lleva.
enum VerMenu { CONTENIDO, RECORRIDO, VESTIDO, LEYENDA, TEXTO, ENCAJAR }


func _llenar_menu_ver() -> void:
	var m: PopupMenu = _menu_ver.get_popup()
	m.clear()
	m.add_check_item("Contenido (enemigos, cofres, piezas…)", VerMenu.CONTENIDO)
	m.set_item_checked(m.item_count - 1, _vista.ver_contenido)
	m.set_item_tooltip(m.item_count - 1, "Quitado, se ve solo el mapa, sin enemigos, cofres ni salas marcadas.")
	m.add_check_item("Recorrido", VerMenu.RECORRIDO)
	m.set_item_checked(m.item_count - 1, _ver_recorrido)
	m.set_item_tooltip(m.item_count - 1, "Dibuja sobre el mapa el RECORRIDO: una línea entre las salas unidas, el icono de cada cierre (candado = llave, puerta = barrera,\ncruz = cerrojo, abismo = precipicio), una flecha punteada de lo que abre cada cierre y el orden en que se llega a cada sala (1º, 2º…).\nCon receta es su grafo; sin receta, el que sale del mapa (el orden es aproximado).")
	if _hay_capa_vestido():
		m.add_check_item("Vestido (atrezo y antorchas)", VerMenu.VESTIDO)
		m.set_item_checked(m.item_count - 1, _vista.ver_vestido)
		m.set_item_tooltip(m.item_count - 1, "Enseña el VESTIDO de la cueva: un punto verde por pieza de atrezo, uno naranja por antorcha, una cruz roja en lo quitado, una raya en lo movido\ny las casillas «sin vestir» rayadas. Con la capa puesta, un clic en una casilla con vestido la elige: en el inspector, sus piezas una a una\n(quitar o volver a poner), «Mover…» (también se arrastra), «Quitar el vestido de esta casilla» y «No vestir esta casilla».\nLos retoques se guardan en el mapa y sobreviven a regenerar mientras no cambie la sala. Sin la capa, los clics eligen salas y objetos como siempre.")
	m.add_separator()
	m.add_check_item("Leyenda", VerMenu.LEYENDA)
	m.set_item_checked(m.item_count - 1, _panel_leyenda.visible)
	m.set_item_tooltip(m.item_count - 1, "Qué es cada icono, color y marca, solo de lo que hay en este mapa. Para una casilla concreta, deja el ratón quieto encima: sale su ficha.")
	m.add_check_item("Texto del .txt", VerMenu.TEXTO)
	m.set_item_checked(m.item_count - 1, _caja_texto.visible)
	m.set_item_tooltip(m.item_count - 1, "El texto que se escribiría en mapas/<Nombre>.txt, en la columna de la derecha.")
	m.add_separator()
	m.add_item("Encajar vista (ver el mapa entero)", VerMenu.ENCAJAR)


func _al_menu_ver(id: int) -> void:
	match id:
		VerMenu.CONTENIDO:
			_al_ver_contenido(not _vista.ver_contenido)
		VerMenu.RECORRIDO:
			_al_ver_recorrido(not _ver_recorrido)
		VerMenu.VESTIDO:
			_al_ver_vestido(not _vista.ver_vestido)
		VerMenu.LEYENDA:
			_mostrar_leyenda(not _panel_leyenda.visible)
		VerMenu.TEXTO:
			_caja_texto.visible = not _caja_texto.visible
		VerMenu.ENCAJAR:
			_vista.ajustar()
	if _menu_ver.get_popup().visible:
		_llenar_menu_ver()                                # (el menú sigue abierto al marcar: que enseñe lo de ahora)


## ¿El mapa lleva vestido de cueva (o casillas «sin vestir»)? Solo entonces sale «Vestido» en «Ver».
func _hay_capa_vestido() -> bool:
	return not (_mapa.get("vestido", []) as Array).is_empty() or not _lista_par("sin_vestir").is_empty()


func _al_ver_vestido(si: bool) -> void:
	_vista.ver_vestido = si
	if not si and String(_sel.get("clase", "")) == "vestido":
		_seleccionar({"clase": "nivel"})
	_vista.queue_redraw()
	if si:
		_decir("Vestido a la vista: %d piezas. Clic en una casilla con puntos para retocar su vestido." % (_mapa.get("vestido", []) as Array).size())


## 3/12 (paso 3): «Borrar retoques» es la única acción destructiva global: antes de hacerlo pregunta, con el recuento de lo que se va.
func _pedir_borrar_retoques() -> void:
	var cuantos: String = _texto_recuento()
	if cuantos == "":
		_decir("No hay retoques a mano que borrar.")
		return
	_pedir_perder("Volver todo a automático", "Se borrarán TODOS los retoques a mano: %s.\n\nLa forma y los dados no cambian. Ctrl+Z lo deshace.\n\n¿Borrarlos?" % cuantos,
		_borrar_retoques, Callable(), "Borrar")


func _borrar_retoques() -> void:
	_retoques.clear()
	_enlaces.clear()
	_puzles.clear()
	_movidos.clear()
	_anadidos.clear()
	_apariciones.clear()
	# 3/12: también lo de cada sala y lo que esperaba sitio (y el espejo de cada sala); paso 4: y los retoques finos (piezas, quitados, premios, nombres).
	for k in ["tiradas", "salas_fijas", "salas_vacias", CLAVE_SIN_SITIO, "espejos", "piezas_mano", "quitados", "premios", "nombres_salas"] + Array(Generador.VESTIDO_RETOQUES):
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
		return                                 # (11/12: los dados por etapa ya no van aquí: «⚄ Una parte ▾» de la barra de abajo)
	if String(campo["t"]) == "nota":
		# 11/12: una línea de explicación (con receta: qué controles no salen porque los decide el recorrido).
		var nota: Label = _rotulo_pz(String(campo["r"]), Color(0.7, 0.7, 0.68), 12)
		lista.add_child(nota)
		_filas.append([nota, alg, ""])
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
	_btn_semilla.tooltip_text = ("DADO DE TODO: vuelve a tirar TODO el contenido (puzles, barreras, campamentos, cofres, enemigos, charcas y decorado) sin tocar la forma,\nlo puesto a mano ni las salas fijadas. Para una sola etapa, «⚄ Una parte ▾»; para una sala, «⚄ Dado de la sala» en su inspector." if fijo else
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
		if motivo != "" and c.get_parent() is Control:
			(c.get_parent() as Control).visible = false        # 11/12: lo que la receta anula no sale (lo dice una nota de la sección RECORRIDO)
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


## 11/12: los dados por etapa, en el menú «⚄ Una parte ▾» de la barra de abajo (antes, 7 botones con su «0» en la pestaña Mapa). Se rehace al desplegarlo:
## una entrada por etapa (clic = tirada siguiente), otra para devolver a la de serie cada etapa que no esté en 0, y «Todas a la de serie».
const ID_DADOS_A_CERO: int = 100
const ID_DADOS_TODAS: int = 200


func _llenar_menu_dados() -> void:
	var m: PopupMenu = _btn_dados.get_popup()
	m.clear()
	var v2: bool = _es_v2()
	var sem: Dictionary = _par.get("semillas", {}) if _par.get("semillas", {}) is Dictionary else {}
	for i in range(ETAPAS_DADO.size()):
		var et: Array = ETAPAS_DADO[i]
		var n: int = int(sem.get(String(et[0]), 0))
		m.add_item("⚄ %s · tirada %d" % [String(et[1]), n], i)
		m.set_item_tooltip(m.item_count - 1, String(et[2]) + "\n\nClic: tirada siguiente (ahora la %d)." % n)
		m.set_item_disabled(m.item_count - 1, not v2)
	var en_uso: Array = ETAPAS_DADO.filter(func(et: Array) -> bool: return int(sem.get(String(et[0]), 0)) != 0)
	if not en_uso.is_empty():
		m.add_separator()
		for i in range(ETAPAS_DADO.size()):
			if int(sem.get(String(ETAPAS_DADO[i][0]), 0)) != 0:
				m.add_item("↺ %s a la tirada de serie" % String(ETAPAS_DADO[i][1]), ID_DADOS_A_CERO + i)
		if en_uso.size() > 1:
			m.add_item("↺ Todas a la tirada de serie", ID_DADOS_TODAS)


func _al_menu_dados(id: int) -> void:
	if id == ID_DADOS_TODAS:
		for et in ETAPAS_DADO:
			_tirar_etapa(String(et[0]), true)
		_decir("Todas las etapas, de vuelta a la tirada de serie.")
	elif id >= ID_DADOS_A_CERO:
		_tirar_etapa(String(ETAPAS_DADO[id - ID_DADOS_A_CERO][0]), true)
	else:
		_tirar_etapa(String(ETAPAS_DADO[id][0]), false)


func _actualizar_dados() -> void:
	var v2: bool = _es_v2()
	if _btn_dados != null:
		_btn_dados.disabled = not v2
		var sem: Dictionary = _par.get("semillas", {}) if _par.get("semillas", {}) is Dictionary else {}
		var tocadas: int = ETAPAS_DADO.filter(func(et: Array) -> bool: return int(sem.get(String(et[0]), 0)) != 0).size()
		_btn_dados.text = "⚄ Una parte ▾" if tocadas == 0 else "⚄ Una parte (%d) ▾" % tocadas
		_btn_dados.tooltip_text = ("APAGADO: este mapa es antiguo (un solo dado para todo). Pásalo a dados por etapa con el aviso del panel derecho." if not v2 else
			"Vuelve a tirar SOLO UNA ETAPA del contenido (puzles, barreras, campamentos y jefe, cofres, enemigos, charcas o decorado), sin tocar la forma ni lo demás.\nPara todo el contenido, el botón de al lado (F5); para una sala, «⚄ Dado de la sala» en su inspector.")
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
	var antes: String = var_to_str([_puzles, _par.get("tiradas"), _par.get("salas_fijas"), _par.get("salas_vacias"), _par.get("titulos_claros"), _apariciones, _sin_sitio(), _par.get("nombres_salas")])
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
	# 3/12 (paso 4): los nombres de sala del inspector (`nombres_salas`), igual que los títulos.
	var ns: Dictionary = _dic_par("nombres_salas")
	if not ns.is_empty():
		var ns2: Dictionary = {}
		for k in ns:
			if String(k).is_valid_int() and pares.has(String(k).to_int()):
				ns2[str(int(pares[String(k).to_int()]))] = ns[k]
			elif String(ns[k]) != "":
				sin.append({"tipo": "nombre", "sala": String(k).to_int(), "valor": String(ns[k]), "motivo": motivo % String(k).to_int()})
		_poner_par("nombres_salas", ns2)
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
	return antes != var_to_str([_puzles, _par.get("tiradas"), _par.get("salas_fijas"), _par.get("salas_vacias"), _par.get("titulos_claros"), _apariciones, _sin_sitio(), _par.get("nombres_salas")])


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
			# 3/12 (paso 4): los retoques finos que no encajan salen de lo pedido (como un movido que no encaja) y esperan en la lista con su motivo.
			"quitado":
				var qu: Array = _lista_par("quitados").duplicate()
				qu.erase(String(h["clave"]))
				_poner_par("quitados", qu)
				e = {"tipo": "quitado", "valor": String(h["clave"]), "motivo": String(h.get("motivo", ""))}
			"premio":
				var pr: Dictionary = _dic_par("premios").duplicate()
				pr.erase(String(h["clave"]))
				_poner_par("premios", pr)
				e = {"tipo": "premio", "valor": {"cofre": String(h["clave"]), "premio": String(h.get("premio", ""))}, "motivo": String(h.get("motivo", ""))}
			"pieza":
				var pm: Dictionary = _dic_par("piezas_mano").duplicate(true)
				pm.erase(String(h["clave"]))
				_poner_par("piezas_mano", pm)
				e = {"tipo": "pieza", "valor": {"id": String(h["clave"]), "pedido": h.get("pedido", {})}, "motivo": String(h.get("motivo", ""))}
			"pincel":
				_retoques.erase(_de_xy(String(h["clave"])))
				e = {"tipo": "pincel", "valor": {"c": String(h["clave"]), "letra": String(h.get("letra", ""))}, "motivo": String(h.get("motivo", ""))}
			"nombre":
				var ns: Dictionary = _dic_par("nombres_salas").duplicate()
				ns.erase(String(h["clave"]))
				_poner_par("nombres_salas", ns)
				e = {"tipo": "nombre", "sala": String(h["clave"]).to_int(), "valor": String(h.get("nombre", "")), "motivo": String(h.get("motivo", ""))}
			# 11/12: un retoque del vestido (quitar o mover una pieza) que no se puede aplicar: sale de lo pedido y espera en la lista con su motivo.
			"vestido":
				var idv: String = String(h["clave"])
				if String(h.get("que", "")) == "quitar":
					var vq: Array = _lista_par("vestido_quitado").duplicate()
					vq.erase(idv)
					_poner_par("vestido_quitado", vq)
				else:
					var vm: Dictionary = _dic_par("vestido_movido").duplicate()
					vm.erase(idv)
					_poner_par("vestido_movido", vm)
				var av: Variant = h.get("a", Vector2i(-1, -1))
				e = {"tipo": "vestido", "valor": {"id": idv, "que": String(h.get("que", "")), "a": _xy(av) if av is Vector2i else ""}, "motivo": String(h.get("motivo", ""))}
		if not e.is_empty():
			if ["quitado", "premio", "pieza", "pincel", "nombre", "vestido"].has(String(e["tipo"])):
				_sucio = true              # (lo pedido ha cambiado: una vuelta más para que el texto del mapa lo diga; la siguiente ya no tiene huérfanos de estos)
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
		# 3/12 (paso 4): los retoques finos.
		"nombre":
			t = "Nombre «%s» de la sala %d" % [String(v), sala]
		"quitado":
			var dq: PackedStringArray = String(v).split(":", true, 1)
			var cq: Vector2i = _de_xy(dq[0])
			t = "%s quitado de (%d, %d)" % [_mayus(_nombre_tipo(dq[1] if dq.size() > 1 else "?")), cq.x, cq.y]
		"premio":
			t = "Premio «%s» del cofre «%s»" % [_da_dicho(String(v["premio"])), String(v["cofre"])]
		"pieza":
			var ped: Dictionary = v.get("pedido", {}) if v.get("pedido", {}) is Dictionary else {}
			var que: PackedStringArray = PackedStringArray()
			if ped.has("en"):
				que.append("movida a (%d, %d)" % [int(ped["en"][0]), int(ped["en"][1])])
			for k in (ped.get("claves", {}) as Dictionary):
				que.append("%s=%s" % [String(k), String(ped["claves"][k])])
			t = "Pieza «%s» retocada (%s)" % [String(v["id"]), ", ".join(que)]
		"pincel":
			var cp: Vector2i = _de_xy(String(v["c"]))
			t = "%s pintado a mano en (%d, %d)" % [_mayus(String((TERRENOS.get(String(v["letra"]), ["terreno"]) as Array)[0])), cp.x, cp.y]
		"vestido":
			t = ("Pieza del vestido «%s» quitada" if String(v["que"]) == "quitar" else "Pieza del vestido «%s» movida a (" + String(v["a"]).replace(",", ", ") + ")") % _nombre_vestido(String(v["id"]))
		_:
			t = String(h["tipo"])
	return t + ("\n   " + _dicho_ui(String(h.get("motivo", ""))) if String(h.get("motivo", "")) != "" else "")


## 3/12 (paso 3): lo que dice el motor, con los nombres de la interfaz de hoy (el pincel «enlazar» y el «mover» ya no existen: son acciones del inspector).
static func _dicho_ui(t: String) -> String:
	return t.replace("(pincel «enlazar»)", "(«Que aparezca siempre» en el inspector del cofre)").replace("se mueve con «mover»", "se mueve arrastrándolo")


## El nombre de un tipo de objeto de la vista («guerrero» → «goblin guerrero»).
func _nombre_tipo(tipo: String) -> String:
	return _minus(_nombre_icono(tipo))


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
		# 3/12 (paso 4): los retoques finos vuelven a lo pedido (si siguen sin encajar, vuelven a esta lista).
		"nombre":
			var ns: Dictionary = _dic_par("nombres_salas").duplicate()
			ns[str(sala if sala >= 0 else int(h.get("sala", -1)))] = String(v)
			_poner_par("nombres_salas", ns)
		"quitado":
			var qu: Array = _lista_par("quitados").duplicate()
			if not qu.has(String(v)):
				qu.append(String(v))
			_poner_par("quitados", qu)
		"premio":
			var pr: Dictionary = _dic_par("premios").duplicate()
			pr[String(v["cofre"])] = String(v["premio"])
			_poner_par("premios", pr)
		"pieza":
			var pm: Dictionary = _dic_par("piezas_mano").duplicate(true)
			pm[String(v["id"])] = (v.get("pedido", {}) as Dictionary).duplicate(true)
			_poner_par("piezas_mano", pm)
		"pincel":
			_retoques[_de_xy(String(v["c"]))] = String(v["letra"])
		"vestido":
			if String(v["que"]) == "quitar":
				var vq: Array = _lista_par("vestido_quitado").duplicate()
				if not vq.has(String(v["id"])):
					vq.append(String(v["id"]))
				_poner_par("vestido_quitado", vq)
			else:
				var vm: Dictionary = _dic_par("vestido_movido").duplicate()
				var av: Vector2i = _de_xy(String(v["a"]))
				vm[String(v["id"])] = [av.x, av.y]
				_poner_par("vestido_movido", vm)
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
	var de_sala: Array[String] = ["puzle", "tirada", "fija", "vacia", "titulo", "nombre"]       # 3/12 (paso 4): y el nombre de sala del inspector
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


## 3/12 (paso 3): el clic izquierdo con el pincel «elegir». Si se está eligiendo algo en el mapa (un activador, un cofre, casillas), el clic es para eso;
## si no, elige lo que hay (`_seleccion_en`) y, si se puede mover, lo deja agarrado: soltarlo en otra casilla lo mueve.
func _al_clicar_sala(c: Vector2i) -> void:
	if _sucio:
		_regenerar()
	if _gen == null:
		return
	if not _eligiendo.is_empty():
		_clic_eligiendo(c)
		return
	_seleccionar(_seleccion_en(c))
	var clase: String = String(_sel["clase"])
	if _se_mueve(_sel):
		_agarrar(c, false)
	match clase:
		"sala":
			_decir("Sala %d elegida: sus acciones están en el inspector (derecha) o con clic derecho sobre ella." % _sala_sel)
		"nivel":
			_decir("Nada elegido: el inspector enseña el nivel.")
		_:
			_decir("Elegido: %s. Sus acciones están en el inspector (o con clic derecho)%s." % [_minus(String(_sel.get("nombre", ""))), "; arrástralo para moverlo" if _se_mueve(_sel) else ""])


## Clic derecho sin arrastrar: elige lo que hay ahí y abre su menú, con las MISMAS acciones que el inspector (`acciones_de`).
func _al_menu_sala(c: Vector2i, pos: Vector2) -> void:
	if _sucio:
		_regenerar()
	if _gen == null:
		return
	if not _eligiendo.is_empty():
		_dejar_de_elegir("Dejado.")
	_seleccionar(_seleccion_en(c))
	_menu_sala_id = _sala_sel if String(_sel["clase"]) == "sala" else -1
	_llenar_menu_sala(_sala_sel)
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


## 3/12 (paso 3): el menú de clic derecho de lo elegido: un título y EXACTAMENTE las acciones del inspector (`acciones_de`, la misma tabla), en el mismo orden.
## (`id` se queda por compatibilidad: es la sala elegida, o -1.)
func _llenar_menu_sala(_id: int = -1) -> void:
	_acciones_menu = acciones_de(_sel)
	_menu_sala.clear()
	_menu_sala.add_separator(_titulo_sel(_sel))
	for i in range(_acciones_menu.size()):
		var a: Dictionary = _acciones_menu[i]
		_menu_sala.add_item(String(a["texto"]), i)
		_menu_sala.set_item_metadata(_menu_sala.item_count - 1, String(a["id"]))
		_menu_sala.set_item_tooltip(_menu_sala.item_count - 1, String(a.get("ayuda", "")))
		_menu_sala.set_item_disabled(_menu_sala.item_count - 1, bool(a.get("apagado", false)))


func _al_elegir_menu_sala(i: int) -> void:
	if i >= 0 and i < _acciones_menu.size() and not bool(_acciones_menu[i].get("apagado", false)):
		(_acciones_menu[i]["hacer"] as Callable).call()


## Los ids de las acciones del menú tal como está ahora (para comparar con el inspector).
func ids_menu() -> Array:
	var r: Array = []
	for i in _menu_sala.item_count:
		if not _menu_sala.is_item_separator(i):
			r.append(String(_menu_sala.get_item_metadata(i)))
	r.sort()
	return r


## 3/12 (fase 3): las plantillas que se pueden poner en la sala `id` (`alternativas_detalle`), guardadas mientras el mapa sea el mismo (probarlas tarda).
func _alternativas(id: int) -> Array:
	if _gen == null or id < 0:
		return []
	if int(_alt_cache[0]) != id or _alt_cache[1] != _gen:
		_alt_cache = [id, _gen, _gen.alternativas_detalle(id)]
	return _alt_cache[2]


## Las tres que se ofrecen con su dibujo. 3/12 (paso 2): son las tres primeras de la vista «puzle + cabe en esta sala» de la biblioteca (`primeros_de_sala`: la
## misma lista y la misma función de orden que «Elegir puzle…»), con su detalle de `alternativas_detalle`.
func _tres_alternativas(id: int) -> Array:
	if _biblio == null or _biblio.sala != id:
		_contexto_biblioteca(id)
	var por_id: Dictionary = {}
	for d in _alternativas(id):
		por_id[String(d["id"])] = d
	var res: Array = []
	for en in _biblio.primeros_de_sala(3):
		if por_id.has(String(en["id"])):
			res.append(por_id[String(en["id"])])
	return res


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


## 3/12 (paso 3): rehace el INSPECTOR con lo elegido (el nombre viene del panel «Sala N» de antes, que ahora es una de sus vistas). `_sala_sel` manda para
## las salas (lo ponen también «Elegir puzle…» y la prueba): si dice una sala, lo elegido es esa sala; si dice -1 y lo elegido era una sala, el nivel.
func _refrescar_sala() -> void:
	if _insp == null:
		return
	_insp.limpiar()
	_btn_elegir_pz = null
	_btns_alt = []
	_sel_espejo = null
	if _sala_sel >= 0 and _sala_por_id(_sala_sel).is_empty():
		_sala_sel = -1
	if _sala_sel >= 0 and (String(_sel.get("clase", "")) != "sala" or int(_sel.get("sala", -1)) != _sala_sel):
		_sel = {"clase": "sala", "sala": _sala_sel, "id": "sala:%d" % _sala_sel, "c": Vector2i(-1, -1)}
	elif _sala_sel < 0 and String(_sel.get("clase", "")) == "sala":
		_sel = {"clase": "nivel"}
	_contexto_biblioteca(_sala_sel)                  # 3/12 (paso 2): la biblioteca, con «cabe en esta sala» y el orden de la sala (o sin sala)
	if _vista != null:
		_vista.sel_c = _sel.get("c", Vector2i(-1, -1)) if ["objeto", "pieza", "cierre", "vestido"].has(String(_sel["clase"])) else Vector2i(-1, -1)
		_vista.queue_redraw()
	if _mapa.is_empty():
		return
	match String(_sel["clase"]):
		"sala":
			_insp_sala(_sala_sel)
		"objeto", "pieza", "cierre":
			_insp_objeto()
		"vestido":
			_insp_vestido()
		_:
			_insp_nivel()
	if not _eligiendo.is_empty():
		_insp_eligiendo()


## El inspector de una SALA: lo que hacía el panel «Sala N» (papel, puzle con sus tres alternativas y «Elegir puzle…», dado, reflejar, vaciar, fijar, jugar),
## más su NOMBRE (`nombres_salas`), «Llevar el puzle a…» y lo que hay dentro, agrupado y clicable.
func _insp_sala(id: int) -> void:
	var info: Dictionary = _info_sala(id)
	var volver: Callable = _volver_de(_sel)
	_insp.cabecera("", "SALA %d · %s" % [id, String(info["papel"]).to_upper()], _origen_sel(_sel), volver, _ayuda_volver(_sel), func() -> void: _seleccionar({"clase": "nivel"}))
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
	_insp.texto(linea)
	# El nombre (sale como rótulo al entrar en la sala si el mapa lleva rótulo). Se guarda al pulsar Intro o al salir del campo, no a cada letra.
	var fn: HBoxContainer = HBoxContainer.new()
	var rn: Label = _insp.texto("Nombre:", Color(0.92, 0.92, 0.92), 13, fn)
	rn.autowrap_mode = TextServer.AUTOWRAP_OFF
	var le: LineEdit = LineEdit.new()
	var nombres: Dictionary = _gen.nombres_de_salas() if _gen != null else {}
	le.text = String(nombres.get(id, ""))
	le.placeholder_text = "sin nombre"
	le.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	le.tooltip_text = "El nombre de esta sala: sale como rótulo al entrar en ella si el mapa lleva «Rótulo al entrar» (o «Rótulos por sala» en el bosque).\nSe guarda al pulsar Intro o al salir del campo. Vacío = sin nombre."
	var guardar: Callable = func() -> void:
		if le.text.strip_edges() != String(nombres.get(id, "")):
			_nombrar_sala(id, le.text)
	le.text_submitted.connect(func(_t: String) -> void: guardar.call())
	le.focus_exited.connect(guardar)
	fn.add_child(le)
	_insp.add_child(fn)
	_insp.acciones(acciones_de(_sel))
	_btn_elegir_pz = _insp.botones_accion.get("elegir_puzle")
	_seccion_alternativas(id, info)
	# «Llevar el puzle a…» (antes «Mover a…» del plegado de la biblioteca).
	if pz != "":
		var fm: HBoxContainer = HBoxContainer.new()
		var mover: OptionButton = _desplegable_salas("Llevar el puzle a la sala…")
		mover.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		mover.tooltip_text = "Lleva este puzle a otra sala corriente y lo deja puesto a mano allí%s." % ("" if bool(info["a_mano"]) else " (se pide uno menos de «Puzles repartidos solos», para que no salga otro en su lugar)")
		var a_mano: bool = bool(info["a_mano"])
		mover.item_selected.connect(func(i: int) -> void: _pz_mover(id, pz, int(mover.get_item_metadata(i)), a_mano))
		fm.add_child(mover)
		_insp.add_child(fm)
	_insp.contenido(_contenido_sala(id))


## 3/12 (fase 3): en el panel de la sala, las TRES ALTERNATIVAS con su dibujo (3/12, paso 2: las tres primeras de la biblioteca para esta sala; el resto, con
## «Elegir puzle…»), «Abrir en el editor de plantillas» y «Reflejar (este ↔ oeste)» con sus tres estados.
func _seccion_alternativas(id: int, info: Dictionary) -> void:
	_btns_alt = []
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



## 11/12: los avisos que solo cambian en la sala («Sala de 5×2 en 16,81: la cámara tendrá que…», uno por sala) salen en UNA línea con todas las salas:
## «8 salas (5×2 en 16,81 · 4×2 en 33,59 · …): la cámara tendrá que…». Los demás, tal cual y en su orden.
static func avisos_agrupados(avisos: Array) -> PackedStringArray:
	var re: RegEx = RegEx.create_from_string("^Sala de (\\d+×\\d+ en \\d+,\\d+): (.*)$")
	var grupos: Dictionary = {}                       # resto → [salas]
	var orden: Array = []                             # el texto suelto, o ["grupo", resto] en el sitio del primero
	for a in avisos:
		var m: RegExMatch = re.search(String(a))
		if m == null:
			orden.append(String(a))
			continue
		var resto: String = m.get_string(2)
		if not grupos.has(resto):
			grupos[resto] = []
			orden.append(["grupo", resto])
		(grupos[resto] as Array).append(m.get_string(1))
	var r: PackedStringArray = PackedStringArray()
	for o in orden:
		if o is String:
			r.append(o)
			continue
		var salas: Array = grupos[o[1]]
		if salas.size() == 1:
			r.append("Sala de %s: %s" % [salas[0], o[1]])
		else:
			var resto2: String = String(o[1]).replace("Agrándala o júntala con otra.", "Agrándalas o júntalas con otras.")
			r.append("%d salas (%s): %s" % [salas.size(), " · ".join(PackedStringArray(salas)), resto2])
	return r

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
	if _vista.ver_vestido and not _hay_capa_vestido():
		_vista.ver_vestido = false                                # (un mapa sin vestido: la capa se quita sola)
	_vista.poner(_mapa)
	_refrescar_puzles()
	if _sala_por_id(_sala_sel).is_empty():
		_sala_sel = -1
	_resolver_sel()                                               # 3/12 (paso 3): lo elegido, buscado otra vez por su id en el mapa nuevo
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
	for a in avisos_agrupados(_mapa["avisos"]):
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
	if letra == "borrar":
		if _retoques.has(c):
			_retoques.erase(c)
			_sucio = true
	elif String(_retoques.get(c, "")) != letra:
		_fijar_por_retoque()
		_retoques[c] = letra
		_sucio = true
		if _fijado_al_retocar:
			_decir("Pintado sobre la forma bloqueada.")


## 3/12 (paso 3; antes del pincel «enlazar»): el ACTIVADOR que hay en `c`: el activador mismo o, si es otra pieza de su puzle (un brasero, el bloque), el de
## su plantilla. "" si ahí no hay ninguno.
func _activador_en(c: Vector2i) -> String:
	for o in _mapa["objetos"]:
		if (o["c"] as Vector2i) != c or String(o["id"]) == "":
			continue
		var id: String = String(o["id"])
		if (_mapa["activadores"] as Array).has(id):
			return id
		if id.begins_with("cat"):
			var prefijo: String = id.split("_")[0] + "_"
			for a in _mapa["activadores"]:
				if String(a).begins_with(prefijo):
					return String(a)
	return ""


## Lo que puede hacer aparecer un cofre y está en `c`: un enemigo (su extremo: `a<n>` o la casilla donde lo puso el generador) o el puzle o el campamento de
## una sala enlazable (`pz<sala>`: una pieza suya o el suelo de su sala). "" si nada.
func _extremo_aparicion_en(c: Vector2i) -> String:
	var enlazables: Dictionary = _mapa.get("salas_enlazables", {})
	for o in _mapa["objetos"]:
		if (o["c"] as Vector2i) != c:
			continue
		if TIPOS_ENEMIGO.has(String(o["tipo"])):
			return _extremo_de(o)
		var pref: String = String(o["id"]).split("_")[0]
		if enlazables.has(pref) and not TIPOS_COFRE.has(String(o["tipo"])):
			return "pz%d" % int(enlazables[pref])
	for s in _mapa["salas"]:
		if (s["rect"] as Rect2i).has_point(c) and enlazables.values().has(int(s["id"])):
			return "pz%d" % int(s["id"])
	return ""


## Enlaza un cofre (su extremo) con lo que lo hace aparecer (un enemigo o `pz<sala>`): aparece cuando se cumple todo lo enlazado.
func _enlazar_aparicion(cofre: String, extremo: String) -> void:
	_fijar_por_retoque()
	var hecho: bool = false
	for ap in _apariciones:
		if String(ap["cofre"]) == cofre:
			if not (ap["enemigos"] as Array).has(extremo):
				(ap["enemigos"] as Array).append(extremo)
			hecho = true
	if not hecho:
		_apariciones.append({"cofre": cofre, "enemigos": [extremo]})
	_sucio = true
	_decir("Enlazado: ese cofre aparecerá cuando se cumpla todo lo enlazado (caen sus enemigos y se resuelven sus puzles). Para quitarlo: «Que aparezca siempre» en el inspector del cofre.")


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


# --- mover lo elegido (3/12, paso 3: antes, el pincel «mover») ---

## Lo que se puede mover y está en esa casilla ("" si nada): su nombre para decirlo. (Las piezas de un puzle se mueven con `piezas_mano`: ver `_se_mueve`.)
func _movible_en(c: Vector2i) -> String:
	for o in _mapa["objetos"]:
		if (o["c"] as Vector2i) == c and Generador.MOVIBLES.has(String(o["tipo"])) and not String(o["id"]).begins_with("cat") and not o.has("de_salida"):
			return String(ICONOS.get(String(o["tipo"]), ["", null, 0, String(o["tipo"])])[3])
	return ""


## Deja agarrado lo elegido, que está en `c`. `con_clic`: «Mover» del inspector (sigue al ratón y el siguiente clic lo suelta); si no, es un arrastre.
func _agarrar(c: Vector2i, con_clic: bool) -> void:
	_agarrado = c
	_vista.arrastre_de = c
	_vista.arrastre_a = c
	_vista.suelta_con_clic = con_clic
	_vista.queue_redraw()
	if con_clic:
		_decir("Moviendo %s: haz clic donde lo quieras (Esc lo deja donde está)%s." % [_minus(String(_sel.get("nombre", "eso"))),
			" — una pieza solo se mueve dentro de su sala" if String(_sel["clase"]) == "pieza" else "; si ese sitio no vale, se pone en el válido más cercano"])


## Se ha soltado lo agarrado en `c`: una pieza de puzle va por `piezas_mano` (dentro de su sala, validado por el motor); lo demás, como siempre (`_mover_elemento`).
func _al_soltar(c: Vector2i) -> void:
	var de: Vector2i = _agarrado
	_agarrado = Vector2i(-1, -1)
	if de.x < 0 or c == de:
		return
	if String(_sel.get("clase", "")) == "pieza" and _sel.get("c", Vector2i(-1, -1)) == de:
		_mover_pieza(String(_sel["id"]), c)
	elif String(_sel.get("clase", "")) == "vestido" and _sel.get("c", Vector2i(-1, -1)) == de:
		_mover_vestido(de, c)
	else:
		_mover_elemento(de, c)


## Lleva lo que hay en `de` a `c` (lo usan el arrastre de lo elegido y «Mover» del inspector).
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


## Pone lo que está en la mano de la biblioteca ("poner:enemigo", "poner:cofre", "poner:barril", "poner:salida", "poner:catalogo") o lo quita ("").
## Con algo en la mano, el pincel de abajo pasa a «elegir»; al quitarlo, vuelve a mandar el pincel de abajo.
func _herramienta(h: String) -> void:
	if _pincel == null:
		return
	if h == "":
		_en_tipo = ""
		_co_calidad = ""
		_ba_activo = false
		_sa_nivel = ""
		_mano = {}                                    # 3/12 (paso 2): lo de la mano se suelta con cualquier otra herramienta
		if _biblio != null and _destino_caja == "":
			_biblio.quitar_aviso()
		_vista.pincel = String(_pincel.get_item_metadata(_pincel.selected))
	else:
		_pincel.select(0)
		_vista.pincel = h
	_vista.queue_redraw()


func _al_elegir_pincel(i: int) -> void:
	_dejar_de_elegir("")                                          # lo que se estaba eligiendo en el mapa no se queda a medias al cambiar de pincel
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
	var puesto: bool = false                 # (poner algo a mano es un retoque: el primero fija el plano; lo hacen `_anadir_*` y `_accion_sala`)
	match _vista.pincel:
		"poner:enemigo":
			if _en_tipo != "":
				puesto = _anadir_enemigo(_en_tipo, c)
		"poner:cofre":
			if _co_calidad != "":
				puesto = _anadir_cofre(_co_calidad, _co_premio, c)
		"poner:barril":
			if _ba_activo:
				puesto = _anadir_barril(c)
		"poner:salida":
			puesto = _anadir_salida(_sa_nivel, _sa_entrada, c)
		"poner:catalogo":
			# 3/12 (paso 2): un puzle, un lugar o un jefe de la biblioteca, en la mano: va en la sala del clic.
			var sid: int = _gen.sala_en(c) if _gen != null else -1
			if sid < 0:
				_decir("Ahí no hay ninguna sala (es pasillo o pared): «%s» va en una sala. Esc lo suelta." % String(_mano.get("titulo", "")))
			else:
				puesto = _poner_entrada_en_sala(_mano, sid)
	if puesto and not _mano.is_empty():
		_biblio.anotar_reciente(String(_mano["id"]))


## 3/12 (paso 2): lo que antes hacían las pestañas «Enemigos», «Cofres» y «Salidas» (paso 3: ya no existen) al hacer clic en el mapa, para que la biblioteca (clic
## con sala, en la mano o arrastrando) ponga lo mismo por el mismo camino. Devuelven si se ha pedido (el generador lo recoloca en la casilla válida más cercana si hace falta).
func _anadir_enemigo(tipo: String, c: Vector2i) -> bool:
	_fijar_por_retoque()
	_anadidos.append({"que": "enemigo", "tipo": tipo, "c": c})
	_decir("%s añadido en (%d, %d). Si ha quedado en otra casilla, lo explica el aviso amarillo de la derecha." % [String(Generador.ENEMIGOS[tipo]["titulo"]), c.x, c.y])
	_sucio = true
	return true


func _anadir_cofre(calidad: String, premio: String, c: Vector2i) -> bool:
	_fijar_por_retoque()
	_anadidos.append({"que": "cofre", "tipo": calidad, "premio": premio, "c": c})
	_decir("Cofre %s añadido en (%d, %d). Si ha quedado en otra casilla, lo explica el aviso amarillo de la derecha." % [String(Generador.COFRES[calidad]["titulo"]).to_lower(), c.x, c.y])
	_sucio = true
	return true


func _anadir_barril(c: Vector2i) -> bool:
	_fijar_por_retoque()
	_anadidos.append({"que": "objeto", "tipo": "barril", "c": c})
	_decir("Barril añadido en (%d, %d). Si ha quedado en otra casilla, lo explica el aviso amarillo de la derecha." % [c.x, c.y])
	_sucio = true
	return true


func _anadir_salida(nivel: String, entrada: String, c: Vector2i) -> bool:
	if nivel == "" or entrada.strip_edges() == "":
		_decir("Falta el nombre de la llegada del nivel de destino.")
		return false
	_fijar_por_retoque()
	var destino: String = "%s:%s" % [nivel, entrada.strip_edges()]
	_anadidos.append({"que": "salida", "tipo": destino, "modo": _sa_modo, "ancho": _sa_ancho, "marca": _sa_marca, "llegada": _sa_llegada.strip_edges(), "acceso": _sa_acceso, "c": c})
	_decir("Salida a %s añadida en (%d, %d). Si ha quedado en otra casilla, lo explica el aviso amarillo de la derecha." % [destino, c.x, c.y])
	_sa_llegada = ""                             # el nombre de la llegada es de ESTA salida: la siguiente pide el suyo
	_sucio = true
	return true


# =====================================================================================================================
#  3/12 · PASO 2: la biblioteca (biblioteca.gd) y lo que se hace con lo elegido
# =====================================================================================================================

## Los niveles del juego (una salida por nivel en la biblioteca).
func _niveles_juego() -> Array:
	var n: Array = load("res://nucleo/niveles.gd").ESCENAS.keys()
	n.sort()
	return n


## El contexto de la biblioteca: las runas del kit y, con sala, su tamaño, si admite puzle y sus `alternativas_detalle` (el orden de la sala).
func _contexto_biblioteca(id: int) -> void:
	if _biblio == null:
		return
	var runas: Array = Generador.runas_de(_par)
	var s: Dictionary = _sala_por_id(id) if id >= 0 else {}
	if s.is_empty():
		_biblio.poner_contexto(runas, -1)
		return
	var info: Dictionary = _info_sala(id)
	var r: Rect2i = s["rect"]
	_biblio.poner_contexto(runas, id, r.size, bool(info["puede_puzle"]), _alternativas(id) if bool(info["puede_puzle"]) else [])


## Clic en una fila de la biblioteca: para una caja del editor del recorrido, su plantilla; con una sala elegida, ponerlo en ella; sin sala, a la mano.
func _al_elegir_biblioteca(en: Dictionary) -> void:
	if _destino_caja != "":
		_poner_en_caja(en)
		return
	if _sala_sel >= 0 and not _sala_por_id(_sala_sel).is_empty():
		if _poner_entrada_en_sala(en, _sala_sel):
			_biblio.anotar_reciente(String(en["id"]))
		return
	_tomar_en_mano(en)


## Pone una entrada en la sala `sid`: un puzle o un jefe, como «Otro puzle» (`_accion_sala`); un lugar, con `_lugar_poner`; un enemigo, un cofre, un barril o una
## salida, en el centro de la sala (el generador lo lleva a la casilla válida más cercana).
func _poner_entrada_en_sala(en: Dictionary, sid: int) -> bool:
	var s: Dictionary = _sala_por_id(sid)
	if s.is_empty():
		return false
	var id: String = String(en["id"])
	match String(en["clase"]):
		"puzle", "jefe", "lugar":
			var info: Dictionary = _info_sala(sid)
			var es_lugar: bool = String(en["clase"]) == "lugar"
			if not es_lugar and not bool(info["puede_puzle"]):
				_decir("La sala %d tiene un papel propio (%s): no lleva puzle." % [sid, String(info["papel"])])
				return false
			if es_lugar:
				if String(info["rol"]) != "" and String(info["puzle"]) != id:
					_decir("La sala %d tiene un papel propio (%s): un lugar va en una sala corriente." % [sid, String(info["papel"])])
					return false
				_lugar_poner(id, sid)
			else:
				_accion_sala(sid, "puzle", id)
			return true
	var c: Vector2i = (s["rect"] as Rect2i).get_center()
	return _anadir_de_biblioteca(en, c)


## Un enemigo, un cofre, un barril o una salida de la biblioteca en la casilla `c`.
func _anadir_de_biblioteca(en: Dictionary, c: Vector2i) -> bool:
	match String(en["clase"]):
		"enemigo":
			return _anadir_enemigo(String(en["id"]), c)
		"objeto":
			if String(en["id"]) == "barril":
				return _anadir_barril(c)
			var cal: String = String(en["calidad"])
			var premios: Variant = Generador.COFRES[cal]["premios"]
			var premio: String = _co_premio if cal == _co_calidad and _co_premio != "" else (String((premios as Dictionary).keys()[0]) if premios is Dictionary else "")
			return _anadir_cofre(cal, premio, c)
		"salida":
			var nivel: String = String(en["nivel"])
			var hay: Array = _llegadas_de(nivel)
			var entrada: String = _sa_entrada if nivel == _sa_nivel and _sa_entrada.strip_edges() != "" else (String(hay[0]) if not hay.is_empty() else "inicio")
			return _anadir_salida(nivel, entrada, c)
	return false


## Sin sala elegida: la entrada queda «en la mano»; el siguiente clic en el mapa la pone (como los pinceles de poner de antes) y sigue en la mano hasta Esc.
func _tomar_en_mano(en: Dictionary) -> void:
	_herramienta("")
	match String(en["clase"]):
		"enemigo":
			_en_tipo = String(en["id"])
			_herramienta("poner:enemigo")
		"objeto":
			if String(en["id"]) == "barril":
				_ba_activo = true
				_herramienta("poner:barril")
			else:
				_co_calidad = String(en["calidad"])
				var premios: Variant = Generador.COFRES[_co_calidad]["premios"]
				_co_premio = String((premios as Dictionary).keys()[0]) if premios is Dictionary else ""
				_herramienta("poner:cofre")
		"salida":
			_sa_nivel = String(en["nivel"])
			var hay: Array = _llegadas_de(_sa_nivel)
			_sa_entrada = String(hay[0]) if not hay.is_empty() else "inicio"
			_herramienta("poner:salida")
		_:
			_herramienta("poner:catalogo")
	_mano = en
	_biblio.mostrar_aviso("En la mano: %s. Clic en el mapa = ponerlo%s; Esc = soltarlo." % [String(en["titulo"]),
		" en esa sala" if ["puzle", "lugar", "jefe"].has(String(en["clase"])) else " ahí (sigue en la mano para poner otro)"])
	_biblio.marcar_mano(String(en["id"]))
	_decir("«%s» en la mano: haz clic en el mapa para ponerlo. Esc lo suelta." % String(en["titulo"]))


func _soltar_mano() -> void:
	if _destino_caja != "":
		_destino_caja = ""
		_biblio.quitar_aviso()
		_decir("Ya no se elige para la caja.")
		return
	var habia: bool = not _mano.is_empty()
	_herramienta("")
	if habia:
		_decir("Soltado: ya no hay nada en la mano.")


## Arrastrar una fila al mapa: un puzle, un lugar o un jefe van a la sala donde se suelta; lo demás, a esa casilla.
func _al_soltar_biblioteca(c: Vector2i, en: Dictionary) -> void:
	if _sucio:
		_regenerar()
	if _mapa.is_empty() or c.x < 1 or c.y < 1 or c.x > int(_mapa["ancho"]) - 2 or c.y > int(_mapa["alto"]) - 2:
		return
	var hecho: bool = false
	if ["puzle", "lugar", "jefe"].has(String(en["clase"])):
		var sid: int = _gen.sala_en(c) if _gen != null else -1
		if sid < 0:
			_decir("Ahí no hay ninguna sala: «%s» va en una sala." % String(en["titulo"]))
			return
		hecho = _poner_entrada_en_sala(en, sid)
	else:
		hecho = _anadir_de_biblioteca(en, c)
	if hecho:
		_biblio.anotar_reciente(String(en["id"]))


## «Elegir puzle…» (panel o menú de la sala): la pestaña Biblioteca, solo puzles que caben en esa sala, en su orden.
func _elegir_puzle_para(id: int) -> void:
	if _sala_sel != id:
		_sala_sel = id
		_refrescar_sala()
		_actualizar_estado_salas()
	_contexto_biblioteca(id)
	_biblio.elegir_para_sala()
	_ir_a_biblioteca()
	_decir("Biblioteca: los puzles que caben en la sala %d, en el orden en que la sala los prefiere. Clic en uno = ponerlo aquí." % id)


func _ir_a_biblioteca() -> void:
	for i in _pestanas.get_tab_count():
		if _pestanas.get_tab_control(i) == _biblio.get_parent():
			_pestanas.current_tab = i


## «Elegir…» de una caja del editor del recorrido (puzle, lugar o jefe): la biblioteca, con la clase de la caja; el clic le pone la plantilla.
func _elegir_para_caja(id_caja: String, tipo: String) -> void:
	_herramienta("")
	_destino_caja = id_caja
	_biblio.elegir_para("Eligiendo %s para la caja «%s» del recorrido: clic en uno." % [{"lugar": "el lugar", "jefe": "el jefe"}.get(tipo, "el puzle"), id_caja],
		{"lugar": "lugar", "jefe": "jefe"}.get(tipo, "puzle"))
	_ir_a_biblioteca()


func _poner_en_caja(en: Dictionary) -> void:
	var caja: String = _destino_caja
	var tipo: String = String(_editor.nodo(caja).get("tipo", ""))
	var quiere: String = {"lugar": "lugar", "jefe": "jefe"}.get(tipo, "puzle")
	if String(en["clase"]) != quiere or (quiere == "jefe" and not Generador.JEFES.has(String(en["id"]))):
		_decir("La caja «%s» es de tipo «%s»: elige %s." % [caja, tipo, {"lugar": "un lugar", "jefe": "un jefe (el campamento es su propio tipo de caja)"}.get(quiere, "un puzle")])
		return
	_destino_caja = ""
	_biblio.quitar_aviso()
	if _editor.cambiar_nodo(caja, "plantilla", String(en["id"])):
		_biblio.anotar_reciente(String(en["id"]))
		_decir("Caja «%s»: %s." % [caja, String(en["titulo"])])


## «⋯» de la biblioteca: las acciones del catálogo.
func _al_pedir_catalogo(que: String, en: Dictionary) -> void:
	match que:
		"recargar":
			_recargar_catalogo()
		"nueva":
			_pedir_nueva_plantilla()
		"comprobar":
			_comprobar_plantillas()
		"editar":
			_editar_plantilla(String(en.get("id", "")))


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


# --- pestaña «Biblioteca», plegado de abajo: el reparto y los puzles de este mapa ---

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


## Rehace el plegado «Reparto automático» de la pestaña «Biblioteca»: el rango de dificultad del reparto automático y las runas (si no son las del kit).
## 3/12 (paso 2): poner un puzle o un lugar, las casillas de runas, «Lugares únicos» y las acciones del catálogo son de la biblioteca (y de su menú «⋯»).
## 3/12 (paso 3): las listas «Puestos a mano» y «Repartidos solos» con «Mover a…» ya no están: cada sala dice su puzle en su inspector («Llevar el puzle a la
## sala…») y el inspector del nivel lista todo lo puesto a mano, con filtro.
func _refrescar_puzles() -> void:
	if _lista_puzles == null:
		return
	for h in _lista_puzles.get_children():
		_lista_puzles.remove_child(h)
		h.queue_free()
	var cat: Dictionary = Catalogo.todos()
	# Las runas: las del kit (pestaña Mapa). Un mapa antiguo con runas elegidas a mano lo dice y deja volver a las del kit.
	if String(_par.get("runas", "")) != "":
		var fila_k: HBoxContainer = HBoxContainer.new()
		var t_k: Label = _rotulo_pz("Runas elegidas a mano (no son las del kit): %s." % String(_par["runas"]), Color(0.9, 0.78, 0.4), 12)
		t_k.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		fila_k.add_child(t_k)
		_boton(fila_k, "Las del kit", func() -> void:
			_par["runas"] = ""
			_sucio = true, "Vuelve a las runas del kit elegido en la pestaña Mapa.")
		_lista_puzles.add_child(fila_k)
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
	var menu: PopupMenu = _abrir
	menu.clear()
	for nombre in _mapas_abribles():
		menu.add_item(nombre)
		menu.set_item_metadata(menu.item_count - 1, nombre)
	if menu.item_count == 0:
		menu.add_item("(todavía no hay ninguno)")
		menu.set_item_disabled(0, true)


func _al_abrir(id: int) -> void:
	var menu: PopupMenu = _abrir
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
			return ["mano", "a mano: puzle puesto en la sala (desde la biblioteca o el panel de la sala)"]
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
				res.append("¡sin enlazar! nada la abre («Enlazar con otro activador…» en su inspector)")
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
	# 11/12: con la capa «Vestido», lo que lleva la casilla.
	if _vista != null and _vista.ver_vestido:
		var nombres: PackedStringArray = PackedStringArray()
		for v in _vestido_en(c):
			if not bool(v["quitado"]):
				nombres.append(_nombre_vestido(String(v["id"])))
		if not nombres.is_empty():
			l.append("vestido: " + ", ".join(nombres))
		var rv: PackedStringArray = _retoques_vestido_en(c)
		if not rv.is_empty():
			l.append("vestido a mano: " + ", ".join(rv))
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
	_boton(cab, "✕", func() -> void: _mostrar_leyenda(false), "Cierra la leyenda (vuelve a abrirse con «Ver ▸ Leyenda», abajo).")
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


# =====================================================================================================================
#  3/12 · PASO 3 (docs/ANALISIS_GENERADOR_USABILIDAD_2026-12-03.md): SELECCIONAR Y LUEGO ACTUAR
#  Con el pincel «elegir», un clic elige lo que hay (`_seleccion_en`: un objeto, una pieza de un puzle o un cierre; si no, la sala de ese suelo; si no, nada =
#  el nivel). El INSPECTOR (inspector.gd) lo enseña: cabecera con icono, nombre (el de la ficha, `describir_en`) y ORIGEN (`origen_de` del motor, con la caja
#  de la receta si la hay) y «Volver a automático» si un retoque tuyo lo cambió; sus ACCIONES (`acciones_de`: la MISMA tabla alimenta el menú de clic
#  derecho); lo suyo (premio de un cofre, ajustes de una salida, variante de un enemigo añadido, claves de una pieza, nombre de una sala…) y sus ENLACES,
#  filas que llevan a lo que hay al otro lado. Lo que antes vivía en las pestañas «Enemigos», «Cofres» y «Salidas», en el desplegable «Mover enemigo», en las
#  listas de puzles de la biblioteca y en los pinceles «enlazar» y «mover» está aquí:
#    · mover cualquier cosa: arrastrarla, o «Mover…» (el siguiente clic la suelta) · quitar: «Quitar» (lo añadido) o `quitados` (lo del generador)
#    · premio de un cofre: el suyo (añadido) o `premios` (del generador) · ajustes de una salida añadida: su inspector
#    · enlazar una puerta: «Enlazar con otro activador…» · cofre que aparece: «Que aparezca al vencer o resolver…» / «Que aparezca siempre»
#    · puzles de cada sala: su inspector («Llevar el puzle a la sala…») · todo lo puesto a mano: el inspector del NIVEL, en una lista con filtro.
#  PASO 4 (interfaz): pieza de un puzle → formulario desde su esquema (`claves_de_pieza`; se valida con `validar_clave` y el motivo del rechazo sale junto al
#  campo) y «Mover» dentro de su sala → `piezas_mano`. Lo que el motor rechaza al regenerar (deja el mapa partido, la pieza no está…) NO se queda: se deshace
#  solo y se dice por qué (`_probar_retoque`). Todo entra en deshacer (vive en `_par`, `_movidos`, `_anadidos`, `_enlaces` o `_apariciones`).
#  Prueba: herramientas/prueba_generador_ui.gd (`_paso3`). Captura: herramientas/captura_generador_inspector.gd.
# =====================================================================================================================

## El índice en `_mapa.objetos` de lo que se elige en `c`: la misma prioridad que la ficha (un objeto antes que un cierre). -1 si no hay nada.
func _objeto_en(c: Vector2i) -> int:
	var objs: Array = _mapa.get("objetos", [])
	var cierre: int = -1
	for i in range(objs.size()):
		if (objs[i]["c"] as Vector2i) != c:
			continue
		if CIERRES_MAPA.has(_clave_obj(i)):
			cierre = i if cierre < 0 else cierre
		else:
			return i
	return cierre


## Lo que elige un clic en `c`.
func _seleccion_en(c: Vector2i) -> Dictionary:
	if _mapa.is_empty() or _gen == null:
		return {"clase": "nivel"}
	var i: int = _objeto_en(c)
	if i >= 0:
		return _sel_de_objeto(i)
	if _vista != null and _vista.ver_vestido and _hay_vestido_en(c):
		return _sel_vestido(c)
	var d: Dictionary = describir_en(c)
	if String(d["clase"]) == "sala":
		return {"clase": "sala", "sala": int(d["sala"]), "id": "sala:%d" % int(d["sala"]), "c": Vector2i(-1, -1)}
	return {"clase": "nivel"}


## La selección de un objeto del mapa: «pieza» si es una pieza de un puzle o de un lugar que se puede retocar (`claves_de_pieza(…).retocable`), «cierre» si es una
## puerta, un puente, una puerta con llave o un cerrojo, y si no «objeto». `id` = el id de la pieza (pieza) o el id estable del motor (lo demás).
func _sel_de_objeto(i: int) -> Dictionary:
	var o: Dictionary = _mapa["objetos"][i]
	var clave: String = _clave_obj(i)
	var id_o: String = String(o.get("id", ""))
	var clase: String = "objeto"
	if CIERRES_MAPA.has(clave):
		clase = "cierre"
	elif id_o.begins_with("cat") and bool((_gen.claves_de_pieza(id_o) as Dictionary).get("retocable", false)):
		clase = "pieza"
	var d: Dictionary = describir_en(o["c"])
	return {"clase": clase, "i": i, "c": o["c"], "tipo": String(o["tipo"]), "icono": clave, "pieza": id_o, "sala": int(d["sala"]), "nombre": String(d["nombre"]),
		"id": id_o if clase == "pieza" else String(_gen.id_estable(o))}


## Elige `sel` (nivel, sala, objeto, pieza o cierre) y rehace el inspector.
func _seleccionar(sel: Dictionary) -> void:
	_sel = sel
	_sala_sel = int(sel.get("sala", -1)) if String(sel.get("clase", "nivel")) == "sala" else -1
	_rechazo = {}
	_refrescar_sala()
	_actualizar_estado_salas()


## Elige lo que hay en la casilla `c` (las filas de enlaces y de contenido llevan aquí).
func _seleccionar_casilla(c: Vector2i) -> void:
	_seleccionar(_seleccion_en(c))


## Tras regenerar: lo elegido se busca otra vez por su id (una pieza por su id de pieza, lo demás por el id estable del motor: la casilla donde lo puso el
## generador, que no cambia al moverlo). Si ya no está (se quitó, cambió el contenido…), queda elegido el nivel. Las salas las resuelve `_sala_sel`.
func _resolver_sel() -> void:
	var clase: String = String(_sel.get("clase", "nivel"))
	if not ["objeto", "pieza", "cierre"].has(clase) or _gen == null:
		return
	var objs: Array = _mapa["objetos"]
	for i in range(objs.size()):
		var o: Dictionary = objs[i]
		var igual: bool = String(o.get("id", "")) == String(_sel["id"]) if clase == "pieza" else String(_gen.id_estable(o)) == String(_sel["id"])
		if igual:
			_sel = _sel_de_objeto(i)
			return
	_sel = {"clase": "nivel"}


## ¿Lo elegido se puede mover? Lo añadido a mano, lo que el motor deja mover (Generador.MOVIBLES, sin piezas de puzle ni lo de una salida) y las piezas
## de un puzle (dentro de su sala, con `piezas_mano`).
func _se_mueve(sel: Dictionary) -> bool:
	match String(sel.get("clase", "nivel")):
		"pieza":
			return true
		"objeto":
			var o: Dictionary = _mapa["objetos"][int(sel["i"])]
			return o.has("anadido") or (Generador.MOVIBLES.has(String(o["tipo"])) and not String(o.get("id", "")).begins_with("cat") and not o.has("de_salida"))
		"vestido":
			return not _vestido_movible(sel["c"]).is_empty()
	return false


## El título de lo elegido (para el menú de clic derecho).
func _titulo_sel(sel: Dictionary) -> String:
	match String(sel.get("clase", "nivel")):
		"nivel":
			return "Nivel «%s»" % String(_par.get("nombre", ""))
		"sala":
			return "Sala %d · %s" % [int(sel["sala"]), String(_info_sala(int(sel["sala"]))["papel"])]
	return String(sel.get("nombre", ""))


func _ir_a_pestana(nombre: String) -> void:
	for i in _pestanas.get_tab_count():
		if _pestanas.get_tab_control(i).name == nombre:
			_pestanas.current_tab = i


# --- la tabla de acciones (inspector y menú de clic derecho) ---

func _accion(id: String, texto: String, ayuda: String, hacer: Callable, apagado: bool = false) -> Dictionary:
	return {"id": id, "texto": texto, "ayuda": ayuda, "hacer": hacer, "apagado": apagado}


## LA tabla de acciones de lo elegido: [{id, texto, ayuda, apagado, hacer}]. La usan el inspector (botones; «volver_auto» va en su cabecera) y el menú de clic
## derecho (`_llenar_menu_sala`): las mismas, en el mismo orden. Lo que es un DATO de lo elegido (premio, nombre, claves, ajustes de una salida, reflejar, las
## tres alternativas) no es una acción: solo está en el inspector.
func acciones_de(sel: Dictionary) -> Array:
	var r: Array = []
	var clase: String = String(sel.get("clase", "nivel"))
	match clase:
		"nivel":
			r.append(_accion("ver_mapa", "Parámetros del nivel (pestaña Mapa)", "Lleva a la pestaña Mapa: nombre, estilo, kit, rótulo, salidas, contenido… del nivel.", func() -> void: _ir_a_pestana("Mapa")))
			# 11/12: «Borrar retoques» deja la barra de abajo y viene aquí, encima de la lista de todo lo puesto a mano (es el «volver a automático» del nivel).
			var cuantos: String = _texto_recuento()
			r.append(_accion("borrar_retoques", "Volver todo a automático…", ("Quita TODOS los retoques a mano: %s.\n" % cuantos if cuantos != "" else "No hay retoques a mano.\n") +
				"No desbloquea la forma ni toca los dados por etapa. Antes pregunta, con el recuento. Ctrl+Z lo deshace.", _pedir_borrar_retoques, cuantos == ""))
		"sala":
			r.append_array(_acciones_sala(int(sel["sala"])))
		"vestido":
			r.append_array(_acciones_vestido(sel))
		_:
			r.append_array(_acciones_objeto(sel))
	var volver: Callable = _volver_de(sel)
	if volver.is_valid():
		r.append(_accion("volver_auto", "Volver a automático", _ayuda_volver(sel), volver))
	return r


func _acciones_sala(id: int) -> Array:
	var info: Dictionary = _info_sala(id)
	var v2: bool = _es_v2()
	var no_v2: String = "APAGADO: este mapa es antiguo (un solo dado). Pásalo a dados por etapa con el aviso de arriba.\n\n"
	var r: Array = []
	r.append(_accion("dado", "⚄ Dado de la sala (tirada %d)" % int(info["tirada"]), (no_v2 if not v2 else "") + "Vuelve a tirar los enemigos, la charca, los braseros y los jarrones de ESTA sala (si su puzle lo repartió el generador, también el puzle).\nNo toca las demás salas ni la forma.",
		func() -> void: _accion_sala(id, "tirada"), not v2))
	if int(info["tirada"]) != 0:
		r.append(_accion("tirada_0", "Volver a la tirada 0", "La sala vuelve a su tirada de serie.", func() -> void: _accion_sala(id, "tirada_0"), not v2))
	r.append(_accion("elegir_puzle", "Elegir puzle…", "Abre la BIBLIOTECA con los puzles que caben en esta sala, en el orden en que la sala los prefiere (las tres de abajo son sus tres primeros).\nLos que usa otra sala salen detrás, marcados. Clic en uno = ponerlo aquí, a mano (el reparto no lo usará en otras salas)."
		if bool(info["puede_puzle"]) else "Esta sala tiene un papel propio (%s): no lleva puzle." % String(info["papel"]), func() -> void: _elegir_puzle_para(id), not bool(info["puede_puzle"])))
	var pz: String = String(info["puzle"])
	if Catalogo.todos().has(pz):
		r.append(_accion("quitar_puzle", "Quitar puzle", "Quita el puzle de esta sala. Si lo puso el generador, la sala queda fijada sin puzle para que no le ponga otro\n(el reparto puede llevarlo a otra sala corriente: baja «Puzles repartidos solos» si no lo quieres).",
			func() -> void: _accion_sala(id, "quitar_puzle")))
		r.append(_accion("editar_plantilla", "Abrir en el editor de plantillas", "Abre «%s» en el EDITOR DE PLANTILLAS: su texto, lo que tiene mal, una vista previa y pinceles para su plano.\nAl guardar, el catálogo se recarga y este mapa se regenera." % pz,
			func() -> void: _editar_plantilla(pz)))
	r.append(_accion("vaciar", "Volver a llenar" if bool(info["vacia"]) else "Dejar vacía", (no_v2 if not v2 else "") + ("Vuelve a llenarla como las demás salas." if bool(info["vacia"]) else
		"La deja SIN puzle automático, enemigos, charca, braseros ni jarrones. Tampoco recibe campamento, jefe ni el activador de una barrera.\nLo que pongas a mano sí se queda."),
		func() -> void: _accion_sala(id, "llenar" if bool(info["vacia"]) else "vaciar"), not v2))
	r.append(_accion("fijar", "Soltar sala" if bool(info["fija"]) else "Fijar sala", (no_v2 if not v2 else "") + ("La suelta: vuelve a cambiar con las tiradas." if bool(info["fija"]) else
		"Congela esta sala TAL COMO ESTÁ (su puzle, sus enemigos, su charca y su decorado): las tiradas globales y los dados ya no la cambian.\nNo recibe campamento, jefe ni activador automáticos (si ya tenía uno, ese papel pasa a otra sala).\nOjo: lo que pone el PAPEL de la sala (el cofre del tesoro, la llave…) sigue su propio dado, y una barrera nueva junto a ella puede tocarla."),
		func() -> void: _accion_sala(id, "soltar" if bool(info["fija"]) else "fijar"), not v2))
	r.append(_accion("jugar", "Jugar desde aquí", "Abre el juego con la jugadora en la entrada de esta sala (como «Probar en el juego»). Usa una COPIA TEMPORAL del nivel: no toca el nivel exportado.\nLa copia se borra al volver a usar este botón o al cerrar la herramienta.",
		func() -> void: _jugar_desde(id)))
	return r


func _acciones_objeto(sel: Dictionary) -> Array:
	var r: Array = []
	var clase: String = String(sel["clase"])
	var o: Dictionary = _mapa["objetos"][int(sel["i"])]
	var c: Vector2i = sel["c"]
	var tipo: String = String(o["tipo"])
	if _se_mueve(sel):
		r.append(_accion("mover", "Mover…", ("Sigue al ratón: haz clic en otra casilla DE SU SALA para dejarla ahí (Esc lo deja). También se arrastra.\nSe guarda como retoque de la pieza (`piezas_mano`); si el puzle deja de poder resolverse, no se mueve y se dice por qué."
			if clase == "pieza" else "Sigue al ratón: haz clic donde lo quieras (Esc lo deja). También se arrastra. Si ese sitio no vale, se pone en el válido más cercano."), func() -> void: _agarrar(c, true)))
	if clase == "objeto":
		var no: String = _motivo_no_quitar(o)
		r.append(_accion("quitar", "Quitar", no if no != "" else ("Quita esto que añadiste a mano." if o.has("anadido") else "Quita esto que puso el generador (retoque `quitados`: sobrevive a regenerar; «Volver a automático» del nivel lo devuelve)."),
			func() -> void: _quitar_elegido(), no != ""))
	if TIPOS_COFRE.has(tipo) and tipo != "cofre_llave":
		r.append(_accion("aparecer", "Que aparezca al vencer o resolver…", "Haz clic después en un ENEMIGO o en el PUZLE de una sala (una pieza suya o su suelo): el cofre estará oculto hasta que caiga o se resuelva.\nCon varias cosas enlazadas, aparece cuando se cumplen todas.",
			func() -> void: _empezar_eligiendo({"para": "aparicion_cofre", "cofre": _extremo_de(o)}, "Ahora haz clic en el enemigo o en el puzle (una pieza o el suelo de su sala) que debe hacer aparecer este cofre. Esc lo deja.")))
		if not _enemigos_de_cofre(o).is_empty():
			r.append(_accion("aparecer_siempre", "Que aparezca siempre", "Quita el enlace con sus enemigos y puzles: el cofre está a la vista desde el principio.", func() -> void: _soltar_cofre(_extremo_de(o))))
	if TIPOS_ENEMIGO.has(tipo):
		r.append(_accion("cofre_al_vencer", "Que al vencerlo aparezca un cofre…", "Haz clic después en un COFRE: estará oculto hasta que caiga este enemigo.",
			func() -> void: _empezar_eligiendo({"para": "aparicion_enemigo", "enemigo": _extremo_de(o)}, "Ahora haz clic en el cofre que debe aparecer cuando caiga este enemigo. Esc lo deja.")))
	if clase == "cierre" and (tipo == "puerta" or tipo == "puente"):
		r.append(_accion("enlazar", "Enlazar con otro activador…", "Haz clic después en el ACTIVADOR que debe abrirla (un contador, una placa, un brasero o cualquier pieza de su puzle).\nEl enlace queda a mano (`; enlaces`): «Volver a automático» lo devuelve al del generador.",
			func() -> void: _empezar_eligiendo({"para": "enlace", "puerta": String(o.get("id", ""))}, "Ahora haz clic en el activador (o una pieza de su puzle) que debe abrir «%s». Esc lo deja." % String(o.get("id", "")))))
	if clase == "pieza":
		var cid: String = String((_mapa["puzles"] as Dictionary).get(int(sel["sala"]), ""))
		if Catalogo.todos().has(cid):
			r.append(_accion("editar_plantilla", "Abrir su plantilla en el editor", "Abre «%s» (la plantilla de esta pieza) en el editor de plantillas: lo que cambies allí vale para todos los mapas que la usen.\nEl formulario de aquí cambia solo ESTE mapa." % cid,
				func() -> void: _editar_plantilla(cid)))
	if int(sel.get("sala", -1)) >= 0:
		var sid: int = int(sel["sala"])
		r.append(_accion("ver_sala", "Ver su sala (%d)" % sid, "Elige la sala %d: su puzle, sus acciones y lo que hay dentro." % sid, func() -> void: _seleccionar({"clase": "sala", "sala": sid, "id": "sala:%d" % sid, "c": Vector2i(-1, -1)})))
	return r


## Por qué no se puede quitar un objeto ("" = sí se puede). Lo mismo que comprueba el motor antes de quitar, para apagar el botón con su motivo.
func _motivo_no_quitar(o: Dictionary) -> String:
	if o.has("anadido"):
		return ""
	var tipo: String = String(o["tipo"])
	if String(o.get("id", "")).begins_with("cat"):
		return "Es parte de un puzle: se quita quitando el puzle de su sala (o se cambia con su formulario)."
	if not Generador.QUITABLES.has(tipo):
		return "«%s» no se quita: solo se quitan enemigos, jarrones, braseros, recolectables, fuentes y cofres comunes que puso el generador (lo demás lo pone el papel de una sala o la receta)." % _nombre_tipo(tipo)
	var s: Dictionary = _sala_por_id(_sala_en(o["c"]))
	if String(o.get("id", "")).begins_with("camp") or String(o.get("id", "")).begins_with("jefe") or ["campamento", "jefe"].has(String(s.get("rol", ""))):
		return "Es parte de un campamento o de la sala del jefe: esas salas van enteras (se vacía la sala o se cambia su papel)."
	return ""


# --- 11/12: el VESTIDO de la cueva (capa «Vestido»; retoques `vestido_quitado`, `vestido_movido` y `sin_vestir`, ver VESTIDO_RETOQUES del motor) ---

## Las piezas del vestido que están ahora en `c` (las quitadas se quedan en su casilla, con su cruz).
func _vestido_en(c: Vector2i) -> Array:
	var r: Array = []
	for v in _mapa.get("vestido", []):
		if (v["c"] as Vector2i) == c:
			r.append(v)
	return r


func _hay_vestido_en(c: Vector2i) -> bool:
	return not _vestido_en(c).is_empty() or _lista_par("sin_vestir").has(_xy(c))


## Las piezas de `c` que se pueden mover: las que están puestas, menos las antorchas de pared (van pegadas a su pared).
func _vestido_movible(c: Vector2i) -> Array:
	return _vestido_en(c).filter(func(v: Dictionary) -> bool: return not bool(v["quitado"]) and String(v["antorcha"]) != "pared")


## Enciende la capa del vestido y elige el de la casilla `c` (desde la lista de lo puesto a mano).
func _ver_vestido_en(c: Vector2i) -> void:
	if not _vista.ver_vestido:
		_al_ver_vestido(true)
	_seleccionar(_sel_vestido(c))


func _sel_vestido(c: Vector2i) -> Dictionary:
	return {"clase": "vestido", "c": c, "id": "vestido:" + _xy(c), "sala": _sala_en(c), "nombre": "Vestido de la casilla (%d, %d)" % [c.x, c.y]}


## «3,4:lost_smallroot_a#1» → «smallroot a» (la pieza, sin el prefijo de su pack).
static func _nombre_vestido(id: String) -> String:
	var pid: String = id.get_slice(":", 1).get_slice("#", 0)
	match pid:
		"antorcha_pared":
			return "antorcha de pared"
		"antorcha_pie":
			return "antorcha de pie"
	for pre in ["lost_", "pn_fantasyforest_", "pn_mountains_", "pn_islands_", "shd_", "fe_", "ss_"]:
		if pid.begins_with(pre):
			pid = pid.substr(pre.length())
			break
	return pid.replace("_", " ")


## Lo hecho a mano en el vestido de la casilla `c`, dicho en corto (lo quitado y lo movido que está o estaba en ella, y si va sin vestir).
func _retoques_vestido_en(c: Vector2i) -> PackedStringArray:
	var r: PackedStringArray = PackedStringArray()
	var q: Array = _lista_par("vestido_quitado")
	var m: Dictionary = _dic_par("vestido_movido")
	var nq: int = 0
	var nm: int = 0
	for v in _mapa.get("vestido", []):
		var id: String = String(v["id"])
		if (v["c"] as Vector2i) == c and q.has(id):
			nq += 1
		if m.has(id) and ((v["c"] as Vector2i) == c or (v["de"] as Vector2i) == c):
			nm += 1
	if nq > 0:
		r.append(_pl(nq, "pieza quitada", "piezas quitadas"))
	if nm > 0:
		r.append(_pl(nm, "pieza movida", "piezas movidas"))
	if _lista_par("sin_vestir").has(_xy(c)):
		r.append("sin vestir")
	return r


func _acciones_vestido(sel: Dictionary) -> Array:
	var c: Vector2i = sel["c"]
	var r: Array = []
	var puestas: Array = _vestido_en(c).filter(func(v: Dictionary) -> bool: return not bool(v["quitado"]))
	var hay_pared: bool = puestas.any(func(v: Dictionary) -> bool: return String(v["antorcha"]) == "pared")
	r.append(_accion("mover", "Mover…", ("Lleva las piezas de esta casilla a otra de SUELO LIBRE: siguen al ratón y el siguiente clic las deja (Esc lo deja). También se arrastra.\n" +
		("La antorcha de pared se queda: va pegada a su pared.\n" if hay_pared else "") + "Se guarda en el mapa (`vestido_movido`) y sobrevive a regenerar mientras no cambie lo que la rodea.")
		if not _vestido_movible(c).is_empty() else "No hay nada que mover aquí (lo quitado no se mueve y una antorcha de pared va pegada a su pared).", func() -> void: _agarrar(c, true), _vestido_movible(c).is_empty()))
	var ids: Array = puestas.map(func(v: Dictionary) -> String: return String(v["id"]))
	r.append(_accion("quitar_vestido", "Quitar el vestido de esta casilla", ("Quita sus %s (retoque `vestido_quitado`). Cada una se puede volver a poner desde la lista de abajo." % _pl(ids.size(), "pieza", "piezas"))
		if not ids.is_empty() else "No queda nada puesto en esta casilla.", func() -> void: _quitar_vestido(ids), ids.is_empty()))
	var sin: bool = _lista_par("sin_vestir").has(_xy(c))
	r.append(_accion("sin_vestir", "Volver a vestir esta casilla" if sin else "No vestir esta casilla",
		"La casilla vuelve a recibir el vestido que le toque." if sin else
		"Esta casilla no lleva vestido NUNCA, aunque cambie la tirada (retoque `sin_vestir`): para dejar libre un paso, un rincón o la vista de un puzle.\nA diferencia de «Quitar», no depende de qué piezas salgan. No cambia nada más del vestido.",
		func() -> void: _poner_sin_vestir(c, not sin)))
	if int(sel.get("sala", -1)) >= 0:
		var sid: int = int(sel["sala"])
		r.append(_accion("ver_sala", "Ver su sala (%d)" % sid, "Elige la sala %d." % sid, func() -> void: _seleccionar({"clase": "sala", "sala": sid, "id": "sala:%d" % sid, "c": Vector2i(-1, -1)})))
	return r


## El inspector del vestido de una casilla: sus piezas una a una (quitar o volver a poner) y las acciones.
func _insp_vestido() -> void:
	var c: Vector2i = _sel["c"]
	_insp.cabecera("", String(_sel["nombre"]), _origen_sel(_sel), _volver_de(_sel), _ayuda_volver(_sel), func() -> void: _seleccionar({"clase": "nivel"}))
	var sid: int = int(_sel.get("sala", -1))
	_insp.texto("%s · (%d, %d)" % [("Sala %d" % sid) if sid >= 0 else "Pasillo", c.x, c.y], Color(0.75, 0.75, 0.75), 12)
	if _lista_par("sin_vestir").has(_xy(c)):
		_insp.texto("Casilla SIN VESTIR: el generador no deja nada aquí (aunque cambie la tirada).", Color(0.95, 0.85, 0.6), 12)
	_insp.acciones(acciones_de(_sel))
	var filas: Array = []
	var m: Dictionary = _dic_par("vestido_movido")
	for v in _vestido_en(c):
		var id: String = String(v["id"])
		var de: Vector2i = v["de"]
		var txt: String = _mayus(_nombre_vestido(id)) + (" · traída de (%d, %d)" % [de.x, de.y] if de != c else "")
		if bool(v["quitado"]):
			filas.append({"grupo": "Quitadas", "texto": txt, "ir": Callable(), "boton": "Volver a poner", "hacer": _volver_a_poner_vestido.bind(id), "ayuda": "Vuelve a estar como la puso el generador."})
		elif m.has(id):
			filas.append({"grupo": "Movidas aquí", "texto": txt, "ir": Callable(), "boton": "Devolver", "hacer": _devolver_vestido.bind(id), "ayuda": "Vuelve a su casilla (%d, %d)." % [de.x, de.y]})
		else:
			filas.append({"grupo": "Puestas", "texto": txt, "ir": Callable(), "boton": "Quitar", "hacer": _quitar_vestido.bind([id]), "ayuda": "Quita solo esta pieza (retoque `vestido_quitado`)."})
	for v in _mapa.get("vestido", []):
		if (v["de"] as Vector2i) == c and (v["c"] as Vector2i) != c:
			var cv: Vector2i = v["c"]
			filas.append({"grupo": "Movidas a otra casilla", "texto": "%s · ahora en (%d, %d)" % [_mayus(_nombre_vestido(String(v["id"]))), cv.x, cv.y], "ir": _seleccionar.bind(_sel_vestido(cv)),
				"boton": "Devolver", "hacer": _devolver_vestido.bind(String(v["id"])), "ayuda": "La devuelve a esta casilla."})
	_insp.lista_filtrable(filas, "PIEZAS DEL VESTIDO")


func _quitar_vestido(ids: Array) -> void:
	if ids.is_empty():
		return
	_fijar_por_retoque()                               # como cualquier retoque con casillas: la forma queda bloqueada
	var q: Array = _lista_par("vestido_quitado").duplicate()
	for id in ids:
		if not q.has(String(id)):
			q.append(String(id))
	_poner_par("vestido_quitado", q)
	_sucio = true
	_decir("Quitado del vestido: %s. Ctrl+Z lo deshace; «Volver a poner» en el inspector lo devuelve." % ", ".join(PackedStringArray(ids.map(func(i: Variant) -> String: return _nombre_vestido(String(i))))))


func _volver_a_poner_vestido(id: String) -> void:
	var q: Array = _lista_par("vestido_quitado").duplicate()
	q.erase(id)
	_poner_par("vestido_quitado", q)
	_sucio = true
	_decir("Vuelve a estar: %s." % _nombre_vestido(id))


func _devolver_vestido(id: String) -> void:
	var m: Dictionary = _dic_par("vestido_movido").duplicate()
	m.erase(id)
	_poner_par("vestido_movido", m)
	_sucio = true
	_decir("Devuelta a su sitio: %s." % _nombre_vestido(id))


## Lleva las piezas movibles de `de` a `c`. Si el motor no las deja ahí (no es suelo libre…), no se mueve nada y se dice por qué.
func _mover_vestido(de: Vector2i, c: Vector2i) -> void:
	var lista: Array = _vestido_movible(de)
	if lista.is_empty() or c == de:
		return
	var m: Dictionary = _dic_par("vestido_movido").duplicate()
	for v in lista:
		if (v["de"] as Vector2i) == c:
			m.erase(String(v["id"]))                   # vuelve a donde la puso el generador
		else:
			m[String(v["id"])] = [c.x, c.y]
	var primera: String = String(lista[0]["id"])
	var motivo: String = _probar_retoque(func() -> void: _poner_par("vestido_movido", m), "vestido", primera)
	if motivo != "":
		_decir("No se mueve el vestido: %s" % motivo)
		return
	_seleccionar(_sel_vestido(c))
	_decir("Vestido movido de (%d, %d) a (%d, %d): %s. Ctrl+Z lo deshace." % [de.x, de.y, c.x, c.y, _pl(lista.size(), "pieza", "piezas")])


func _poner_sin_vestir(c: Vector2i, si: bool) -> void:
	var l: Array = _lista_par("sin_vestir").duplicate()
	if si:
		_fijar_por_retoque()
		if not l.has(_xy(c)):
			l.append(_xy(c))
		# Lo quitado o movido DESDE esta casilla ya no hace falta (no habrá piezas suyas): fuera de lo pedido, para que no quede como «sin sitio».
		var q: Array = _lista_par("vestido_quitado").duplicate()
		var m: Dictionary = _dic_par("vestido_movido").duplicate()
		for v in _mapa.get("vestido", []):
			if (v["de"] as Vector2i) == c:
				q.erase(String(v["id"]))
				m.erase(String(v["id"]))
		_poner_par("vestido_quitado", q)
		_poner_par("vestido_movido", m)
	else:
		l.erase(_xy(c))
	_poner_par("sin_vestir", l)
	_sucio = true
	_decir(("Casilla (%d, %d) sin vestir." if si else "La casilla (%d, %d) vuelve a vestirse.") % [c.x, c.y] + " Ctrl+Z lo deshace.")


## «Volver a automático» del vestido de una casilla: fuera lo quitado y lo movido que está (o estaba) en ella, y el «sin vestir».
func _volver_vestido(c: Vector2i) -> void:
	var q: Array = _lista_par("vestido_quitado").duplicate()
	var m: Dictionary = _dic_par("vestido_movido").duplicate()
	for v in _mapa.get("vestido", []):
		if (v["c"] as Vector2i) == c:
			q.erase(String(v["id"]))
		if (v["c"] as Vector2i) == c or (v["de"] as Vector2i) == c:
			m.erase(String(v["id"]))
	_poner_par("vestido_quitado", q)
	_poner_par("vestido_movido", m)
	var l: Array = _lista_par("sin_vestir").duplicate()
	l.erase(_xy(c))
	_poner_par("sin_vestir", l)
	_sucio = true
	_decir("El vestido de (%d, %d) vuelve a ser automático. Ctrl+Z lo deshace." % [c.x, c.y])


# --- origen y «Volver a automático» ---

## El chip de origen de lo elegido: lo que dice el motor (`origen_de`: automático, receta o «a mano: …») con la caja de la receta si es de una.
func _origen_sel(sel: Dictionary) -> String:
	if _gen == null:
		return ""
	match String(sel.get("clase", "nivel")):
		"nivel":
			return ""
		"vestido":
			var rv: PackedStringArray = _retoques_vestido_en(sel["c"])
			return ("a mano: " + ", ".join(rv)) if not rv.is_empty() else "automático (vestido de cueva)"
		"sala":
			# Lo que dice el motor (`origen_de("sala:N")`), con todo lo hecho a mano en la sala (el motor no sabe del dado propio ni del reflejo) y su caja.
			var sid: int = int(sel["sala"])
			var caja: Dictionary = _caja_de_sala(sid)
			var mano: PackedStringArray = _retoques_de_sala(sid)
			if not mano.is_empty():
				return "a mano: " + ", ".join(mano) + ("" if caja.is_empty() else " (receta: caja «%s»)" % String(caja["id"]))
			if not caja.is_empty() and not ["libre", "pasillo"].has(String(caja.get("tipo", ""))):
				return "receta: caja «%s»" % String(caja["id"])
			return String(_gen.origen_de("sala:%d" % sid))
	var o2: String = String(_gen.origen_de(String(sel["id"])))
	if String(sel["clase"]) == "cierre" and _enlaces.has(String(sel.get("pieza", ""))):
		o2 = "a mano: enlace cambiado"
	elif not o2.begins_with("a mano: movido") and (_gen.get("premios_hechos") as Dictionary).has(String(sel.get("pieza", ""))):
		o2 = "a mano: premio"                     # (el motor guarda el premio por el id de pieza del cofre, no por su id estable)
	if o2 == "receta":
		var d: Dictionary = describir_en(sel["c"])
		if String(d["origen_dicho"]).begins_with("receta"):
			o2 = String(d["origen_dicho"])
	return o2


## Lo que quita «Volver a automático» de lo elegido (Callable vacío = nada que quitar): el movido y el premio de un objeto, el retoque de una pieza, el enlace
## cambiado de una puerta, y lo hecho a mano en una sala (puzle puesto, fijada, vacía, dado propio, reflejo y nombre).
func _volver_de(sel: Dictionary) -> Callable:
	match String(sel.get("clase", "nivel")):
		"vestido":
			return _volver_vestido.bind(sel["c"] as Vector2i) if not _retoques_vestido_en(sel["c"]).is_empty() else Callable()
		"sala":
			return _volver_sala.bind(int(sel["sala"])) if not _retoques_de_sala(int(sel["sala"])).is_empty() else Callable()
		"pieza":
			return _volver_pieza.bind(String(sel["id"])) if _dic_par("piezas_mano").has(String(sel["id"])) else Callable()
		"cierre":
			return _volver_enlace.bind(String(sel["pieza"])) if _enlaces.has(String(sel["pieza"])) else Callable()
		"objeto":
			var o: Dictionary = _mapa["objetos"][int(sel["i"])]
			if o.has("anadido"):
				return Callable()
			if _origen_movido(sel["c"]).x >= 0 or _dic_par("premios").has(String(o.get("id", ""))):
				return _volver_objeto.bind(sel["c"], String(o.get("id", "")))
	return Callable()


func _ayuda_volver(sel: Dictionary) -> String:
	match String(sel.get("clase", "nivel")):
		"vestido":
			return "Quita los retoques del vestido de esta casilla (%s): vuelve a como lo pone el generador. Ctrl+Z lo deshace." % ", ".join(_retoques_vestido_en(sel["c"]))
		"sala":
			return "Quita lo hecho a mano en esta sala (%s): vuelve a ser como la pone el generador (o la receta). Ctrl+Z lo deshace." % ", ".join(_retoques_de_sala(int(sel["sala"])))
		"pieza":
			return "Quita el retoque de esta pieza (su sitio y sus claves): vuelve a como la trae la plantilla. Ctrl+Z lo deshace."
		"cierre":
			return "Quita el enlace cambiado a mano: la abre el activador que eligió el generador. Ctrl+Z lo deshace."
	return "Lo devuelve a como lo puso el generador (su sitio y su premio). Ctrl+Z lo deshace."


## Lo hecho a mano en una sala, dicho en corto.
func _retoques_de_sala(sid: int) -> PackedStringArray:
	var r: PackedStringArray = PackedStringArray()
	if _puzles.has(sid):
		r.append("puzle puesto a mano")
	if (_par.get("salas_fijas", {}) as Dictionary).has(str(sid)):
		r.append("fijada")
	var vac: Array = _lista_par("salas_vacias")
	if vac.has(sid) or vac.has(float(sid)):
		r.append("vacía")
	if int((_par.get("tiradas", {}) as Dictionary).get(str(sid), 0)) != 0:
		r.append("dado propio")
	if _dic_par("espejos").has(str(sid)):
		r.append("reflejo elegido")
	if _dic_par("nombres_salas").has(str(sid)):
		r.append("nombre")
	return r


func _volver_sala(sid: int) -> void:
	_puzles.erase(sid)
	for k in ["salas_fijas", "tiradas", "espejos", "nombres_salas"]:
		var d: Dictionary = _dic_par(k).duplicate()
		d.erase(str(sid))
		_poner_par(k, d)
	var vac: Array = _lista_par("salas_vacias").duplicate()
	vac.erase(sid)
	vac.erase(float(sid))
	_poner_par("salas_vacias", vac)
	_sucio = true
	_decir("Sala %d: vuelve a ser automática (sin puzle a mano, sin fijar, sin vaciar, sin dado propio, sin reflejo elegido y sin nombre). Ctrl+Z lo deshace." % sid)


func _volver_pieza(id: String) -> void:
	var pm: Dictionary = _dic_par("piezas_mano").duplicate(true)
	pm.erase(id)
	_poner_par("piezas_mano", pm)
	_rechazo = {}
	_sucio = true
	_decir("Pieza «%s»: vuelve a como la trae su plantilla. Ctrl+Z lo deshace." % id)


func _volver_enlace(id: String) -> void:
	_enlaces.erase(id)
	_sucio = true
	_decir("«%s»: la abre otra vez el activador que eligió el generador. Ctrl+Z lo deshace." % id)


func _volver_objeto(c: Vector2i, id: String) -> void:
	var de: Vector2i = _origen_movido(c)
	if de.x >= 0:
		_movidos.erase(de)
	var pr: Dictionary = _dic_par("premios").duplicate()
	pr.erase(id)
	_poner_par("premios", pr)
	_sucio = true
	_decir("Vuelve a como lo puso el generador. Ctrl+Z lo deshace.")


## La casilla donde lo puso el generador, si lo que hay en `c` está movido a mano ((-1, -1) si no).
func _origen_movido(c: Vector2i) -> Vector2i:
	for k in _movidos:
		if (_movidos[k] as Vector2i) == c:
			return k
	return Vector2i(-1, -1)


# --- los retoques del paso 4 ---

var _rechazo: Dictionary = {}             ## el último retoque de pieza rechazado: {id, clave, motivo} (sale en rojo junto a su campo al rehacer el inspector)


## Aplica un retoque fino y regenera YA. Si el motor no lo aplica (va a `huerfanos` con tipo `tipo` y clave `clave`), lo DESHACE sin dejar paso de deshacer
## y devuelve el motivo; si se aplica, "" (y queda un paso de deshacer, como cualquier cambio).
func _probar_retoque(cambio: Callable, tipo: String, clave: String) -> String:
	if _sucio:
		_regenerar()
	var antes: Dictionary = _foto()
	var n_deshacer: int = _deshacer.size()
	var rehacer: Array = _rehacer.duplicate()
	_fijar_por_retoque()
	cambio.call()
	_regenerar()
	var motivo: String = ""
	for h in _mapa.get("huerfanos", []):
		if String(h["tipo"]) == tipo and String(h["clave"]) == clave:
			motivo = String(h.get("motivo", "?"))
	if motivo == "":
		return ""
	var sel: Dictionary = _sel.duplicate()
	_aplicar_foto(antes)
	_deshacer.resize(n_deshacer)
	_rehacer = rehacer
	_fijado_al_retocar = false
	_sel = sel
	_regenerar()
	_actualizar_botones_deshacer()
	return _dicho_ui(motivo)


## Quita lo elegido: lo añadido a mano sale de su lista; lo del generador va a `quitados` (si el motor lo rechaza, no se quita y se dice por qué).
func _quitar_elegido() -> void:
	var o: Dictionary = _mapa["objetos"][int(_sel["i"])]
	var nombre: String = String(_sel.get("nombre", ""))
	if o.has("anadido"):
		_quitar_anadido(int(o["anadido"]))
		_seleccionar({"clase": "nivel"})
		return
	var id: String = String(_sel["id"])
	var qu: Array = _lista_par("quitados").duplicate()
	if not qu.has(id):
		qu.append(id)
	var motivo: String = _probar_retoque(func() -> void: _poner_par("quitados", qu), "quitado", id)
	if motivo != "":
		_decir("No se quita «%s»: %s" % [nombre, motivo])
		return
	_seleccionar({"clase": "nivel"})
	_decir("Quitado: %s (retoque «quitados»; en el inspector del nivel, «Volver a poner» lo devuelve). Ctrl+Z lo deshace." % nombre)


## Devuelve algo quitado del generador.
func _volver_a_poner(id: String) -> void:
	var qu: Array = _lista_par("quitados").duplicate()
	qu.erase(id)
	_poner_par("quitados", qu)
	_sucio = true
	_decir("Vuelve a estar lo que puso el generador en %s." % id.split(":")[0])


## El premio de un cofre que puso el generador (`premios`; "" = el de serie). Si el motor lo rechaza, no se cambia y se dice por qué.
func _poner_premio(id: String, premio: String) -> void:
	var pr: Dictionary = _dic_par("premios").duplicate()
	if premio == "":
		pr.erase(id)
	else:
		pr[id] = premio
	var motivo: String = _probar_retoque(func() -> void: _poner_par("premios", pr), "premio", id)
	if motivo != "":
		_decir("El premio no cambia: %s" % motivo)
	else:
		_decir(("Cofre «%s»: premio %s." % [id, _da_dicho(premio)]) if premio != "" else "Cofre «%s»: vuelve a su premio de serie." % id)


## Cambia (o quita, con "") una clave de una pieza de puzle: se valida con la tabla de escenas/puzle.gd y, al regenerar, con el motor (conexión, solución).
## Devuelve "" o el motivo del rechazo (que el inspector enseña junto al campo).
func _cambiar_clave(id: String, tipo: String, k: String, v: String) -> String:
	var mal: String = Generador.validar_clave(tipo, k, v) if v != "" else ""
	if mal == "":
		var pm: Dictionary = _dic_par("piezas_mano").duplicate(true)
		var e: Dictionary = (pm.get(id, {}) as Dictionary).duplicate(true)
		var cl: Dictionary = (e.get("claves", {}) as Dictionary).duplicate()
		cl[k] = v
		e["claves"] = cl
		pm[id] = e
		mal = _probar_retoque(func() -> void: _poner_par("piezas_mano", pm), "pieza", id)
	if mal != "":
		_rechazo = {"id": id, "clave": k, "motivo": mal}
		_decir("No se cambia «%s» de la pieza «%s»: %s" % [k, id, mal])
		_refrescar_sala()
		return mal
	_rechazo = {}
	_decir("Pieza «%s»: %s=%s (retoque de pieza; «↺» o «Volver a automático» lo quitan)." % [id, k, v if v != "" else "(de la plantilla)"])
	return ""


## «↺» de un campo: la clave vuelve a lo que dice la plantilla.
func _restaurar_clave(id: String, k: String) -> void:
	var pm: Dictionary = _dic_par("piezas_mano").duplicate(true)
	var e: Dictionary = (pm.get(id, {}) as Dictionary).duplicate(true)
	var cl: Dictionary = (e.get("claves", {}) as Dictionary).duplicate()
	cl.erase(k)
	if cl.is_empty():
		e.erase("claves")
	else:
		e["claves"] = cl
	if e.is_empty():
		pm.erase(id)
	else:
		pm[id] = e
	_poner_par("piezas_mano", pm)
	_rechazo = {}
	_sucio = true
	_decir("Pieza «%s»: «%s» vuelve a lo que dice la plantilla." % [id, k])


## Mueve una pieza de puzle a `c` (dentro de su sala): retoque `piezas_mano[id].en`. Devolverla a su sitio de la plantilla quita el retoque de sitio.
func _mover_pieza(id: String, c: Vector2i) -> void:
	var pm: Dictionary = _dic_par("piezas_mano").duplicate(true)
	var e: Dictionary = (pm.get(id, {}) as Dictionary).duplicate(true)
	var hecho: Dictionary = (_gen.get("piezas_hechas") as Dictionary).get(id, {})
	var de: Vector2i = hecho.get("de", Vector2i(-1, -1)) if not hecho.is_empty() else (_gen.claves_de_pieza(id) as Dictionary).get("en", Vector2i(-1, -1))
	if c == de:
		e.erase("en")
	else:
		e["en"] = [c.x, c.y]
	if e.is_empty():
		pm.erase(id)
	else:
		pm[id] = e
	var motivo: String = _probar_retoque(func() -> void: _poner_par("piezas_mano", pm), "pieza", id)
	if motivo != "":
		_rechazo = {"id": id, "clave": "", "motivo": motivo}
		_decir("La pieza «%s» no se mueve a (%d, %d): %s" % [id, c.x, c.y, motivo])
		_refrescar_sala()
	else:
		_rechazo = {}
		_decir(("Pieza «%s» movida a (%d, %d) (retoque de pieza)." % [id, c.x, c.y]) if c != de else "Pieza «%s» devuelta a su sitio de la plantilla." % id)


## El nombre de una sala (`nombres_salas`): "" lo quita (y si el mapa viejo la nombraba en «Títulos de salas», queda "" para que no salga).
func _nombrar_sala(sid: int, texto: String) -> void:
	_fijar_por_retoque()
	var ns: Dictionary = _dic_par("nombres_salas").duplicate()
	var t: String = texto.strip_edges()
	var en_titulos: bool = false
	for par_t in String(_par.get("titulos_claros", "")).split(";", false):
		en_titulos = en_titulos or par_t.split("=")[0].strip_edges() == str(sid)
	if t == "" and not en_titulos:
		ns.erase(str(sid))
	else:
		ns[str(sid)] = t
	_poner_par("nombres_salas", ns)
	_sucio = true
	_decir(("Sala %d: se llama «%s»%s." % [sid, t, "" if bool(_par.get("rotulo", false)) or bool(_par.get("rotulos_claros", false)) else " (para que salga al entrar, marca «Rótulo al entrar» en la pestaña Mapa)"]) if t != "" else "Sala %d: sin nombre." % sid)


## Cambia un dato de algo añadido a mano (la variante de un enemigo, la calidad de un cofre, los ajustes de una salida…) en su sitio, sin perder sus enlaces.
func _editar_anadido(i: int, k: String, v: Variant) -> void:
	if i < 0 or i >= _anadidos.size() or var_to_str(_anadidos[i].get(k)) == var_to_str(v):
		return
	_fijar_por_retoque()
	_anadidos[i][k] = v
	_sucio = true
	_decir("Cambiado: %s." % k)


# --- elegir en el mapa (enlaces, cofres que aparecen, casillas de una clave) ---

func _empezar_eligiendo(que: Dictionary, dicho: String) -> void:
	_eligiendo = que
	_vista.suelta_con_clic = false
	_vista.arrastre_de = Vector2i(-1, -1)
	if String(que["para"]) == "casillas":
		_vista.marcadas = (que["celdas"] as Array).duplicate()
	_vista.queue_redraw()
	_refrescar_sala()
	_decir(dicho)


## Deja de elegir en el mapa y suelta lo que se movía con «Mover».
func _dejar_de_elegir(dicho: String) -> void:
	var habia: bool = not _eligiendo.is_empty()
	_eligiendo = {}
	_agarrado = Vector2i(-1, -1)
	if _vista != null:
		_vista.marcadas = []
		_vista.arrastre_de = Vector2i(-1, -1)
		_vista.suelta_con_clic = false
		_vista.resaltada = Vector2i(-1, -1)
		_vista.seleccion = ""
		_vista.queue_redraw()
	if habia and _insp != null and not _mapa.is_empty():
		_refrescar_sala()
	if dicho != "":
		_decir(dicho)


## El clic en el mapa mientras se elige algo.
func _clic_eligiendo(c: Vector2i) -> void:
	var e: Dictionary = _eligiendo
	match String(e["para"]):
		"enlace":
			var act: String = _activador_en(c)
			if act == "":
				_decir("Ahí no hay ningún activador (ni pieza de un puzle con activador). Haz clic en otro sitio o Esc para dejarlo.")
				return
			_fijar_por_retoque()
			_enlaces[String(e["puerta"])] = act
			_dejar_de_elegir("«%s» enlazada con «%s» (enlace a mano)." % [String(e["puerta"]), act])
			_sucio = true
		"aparicion_cofre":
			var ex: String = _extremo_aparicion_en(c)
			if ex == "":
				_decir("Ahí no hay ningún enemigo ni el puzle de una sala. Haz clic en otro sitio o Esc para dejarlo.")
				return
			_dejar_de_elegir("")
			_enlazar_aparicion(String(e["cofre"]), ex)
		"aparicion_enemigo":
			var cofre: String = ""
			for o in _mapa["objetos"]:
				if (o["c"] as Vector2i) == c and TIPOS_COFRE.has(String(o["tipo"])) and String(o["tipo"]) != "cofre_llave":
					cofre = _extremo_de(o)
			if cofre == "":
				_decir("Ahí no hay ningún cofre (el de la llave no vale: ya aparece al limpiar su sala). Haz clic en otro sitio o Esc para dejarlo.")
				return
			_dejar_de_elegir("")
			_enlazar_aparicion(cofre, String(e["enemigo"]))
		"casillas":
			var cs: Array = e["celdas"]
			if cs.has(c):
				cs.erase(c)
			else:
				cs.append(c)
			_vista.marcadas = cs.duplicate()
			_vista.queue_redraw()
			_refrescar_sala()


## «elegir en el mapa» de una clave de casillas: empieza con las casillas que tiene ahora.
func _empezar_casillas(id: String, k: String) -> void:
	var info: Dictionary = _gen.claves_de_pieza(id)
	var celdas: Array = Generador._celdas_txt(String((info.get("claves", {}) as Dictionary).get(k, "")))
	_empezar_eligiendo({"para": "casillas", "pieza": id, "tipo": String(info.get("tipo", "")), "clave": k, "celdas": celdas},
		"Clic en las casillas de «%s» para marcarlas o desmarcarlas; luego «Listo» en el inspector (Esc lo deja)." % k)


## El cartel de lo que se está eligiendo, arriba del inspector (con «Listo» y «Dejar» para las casillas).
func _insp_eligiendo() -> void:
	var caja: VBoxContainer = VBoxContainer.new()
	var t: String = {"enlace": "ELIGIENDO EL ACTIVADOR: clic en él (o en una pieza de su puzle).", "aparicion_cofre": "ELIGIENDO lo que hará aparecer el cofre: clic en un enemigo o en un puzle.",
		"aparicion_enemigo": "ELIGIENDO el cofre que aparecerá al vencerlo: clic en él.", "casillas": "ELIGIENDO CASILLAS de «%s»: %d marcadas." % [String(_eligiendo.get("clave", "")), (_eligiendo.get("celdas", []) as Array).size()]}.get(String(_eligiendo["para"]), "")
	caja.add_child(_rotulo_pz(t, Color(0.4, 0.9, 1.0), 13))
	var f: HBoxContainer = HBoxContainer.new()
	if String(_eligiendo["para"]) == "casillas":
		var e: Dictionary = _eligiendo
		_boton(f, "Listo", func() -> void:
			var txt: PackedStringArray = PackedStringArray()
			for c in e["celdas"]:
				txt.append(_xy(c))
			_dejar_de_elegir("")
			_cambiar_clave(String(e["pieza"]), String(e["tipo"]), String(e["clave"]), "+".join(txt)), "Guarda esas casillas en la clave (se valida como cualquier otro cambio).")
	_boton(f, "Dejar (Esc)", func() -> void: _dejar_de_elegir("Dejado."), "Deja de elegir en el mapa.")
	caja.add_child(f)
	_insp.add_child(caja)
	_insp.move_child(caja, 0)


# --- lo que enseña el inspector, por clase ---

## El inspector de un objeto, una pieza o un cierre.
func _insp_objeto() -> void:
	var sel: Dictionary = _sel
	var o: Dictionary = _mapa["objetos"][int(sel["i"])]
	var c: Vector2i = o["c"]
	var d: Dictionary = describir_en(c)
	var icono: String = String(sel["icono"]) if ICONOS.has(String(sel["icono"])) or ICONOS_VARIANTES.has(String(sel["icono"])) else ""
	_insp.cabecera(icono, String(d["nombre"]), _origen_sel(sel), _volver_de(sel), _ayuda_volver(sel), func() -> void: _seleccionar({"clase": "nivel"}))
	var donde: String = ("sala %d" % int(d["sala"])) if int(d["sala"]) >= 0 else "pasillo"
	var det: PackedStringArray = PackedStringArray(d["detalle"])
	_insp.texto("%s · (%d, %d)%s" % [_mayus(donde), c.x, c.y, (" · " + " · ".join(det)) if not det.is_empty() else ""], Color(0.75, 0.75, 0.75), 12)
	_insp.acciones(acciones_de(sel))
	var tipo: String = String(o["tipo"])
	match String(sel["clase"]):
		"pieza":
			_insp_pieza(String(sel["id"]))
		"objeto":
			if TIPOS_COFRE.has(tipo):
				_insp_premio(o)
			elif tipo == "salida":
				_insp_salida(o)
			elif TIPOS_ENEMIGO.has(tipo):
				_insp_variante(o)
	_insp.enlaces(_filas_enlace(sel))


func _insp_pieza(id: String) -> void:
	var info: Dictionary = _gen.claves_de_pieza(id)
	var ped: Dictionary = _dic_par("piezas_mano").get(id, {})
	var hecho: Dictionary = (_gen.get("piezas_hechas") as Dictionary).get(id, {})
	if ped.has("en") and not hecho.is_empty():
		_insp.texto("Movida a mano: la plantilla la pone en (%d, %d)." % [(hecho["de"] as Vector2i).x, (hecho["de"] as Vector2i).y], Color(0.95, 0.85, 0.6), 12)
	_insp.formulario(info, ped.get("claves", {}), func(k: String, v: String) -> String: return _cambiar_clave(id, String(info["tipo"]), k, v),
		func(k: String) -> void: _restaurar_clave(id, k), func(k: String) -> void: _empezar_casillas(id, k))
	if String(_rechazo.get("id", "")) == id:
		var k: String = String(_rechazo["clave"])
		if _insp.campos.has(k):
			var m: Label = _insp.campos[k]["motivo"]
			m.text = "✖ " + String(_rechazo["motivo"])
			m.visible = true
		else:
			_insp.texto("✖ " + String(_rechazo["motivo"]), Inspector.C_MAL, 12)


## El premio de un cofre: el de uno añadido (calidad y premio, como la pestaña «Cofres» de antes) o el de uno del generador (`premios_posibles` → `premios`).
func _insp_premio(o: Dictionary) -> void:
	var caja: VBoxContainer = _insp.seccion("PREMIO")
	var cl: Dictionary = (_lineas_id.get(String(o.get("id", "")), {}) as Dictionary).get("claves", {})
	var ahora: String = _premio_objeto(o, cl)
	if o.has("anadido") and int(o["anadido"]) < _anadidos.size():
		var ia: int = int(o["anadido"])
		var cal_e: OptionButton = OptionButton.new()
		for id in Generador.ORDEN_COFRES:
			cal_e.add_item(String(Generador.COFRES[id]["titulo"]))
			cal_e.set_item_metadata(cal_e.item_count - 1, String(id))
			if String(id) == String(_anadidos[ia]["tipo"]):
				cal_e.select(cal_e.item_count - 1)
		cal_e.tooltip_text = "Cambia la calidad de este cofre (se queda en su sitio y con lo que tenga enlazado)."
		cal_e.item_selected.connect(func(k: int) -> void: _editar_cofre(ia, String(cal_e.get_item_metadata(k)), ""))
		_fila_campo(caja, "Calidad", cal_e)
		var prem_e: Variant = Generador.COFRES[String(_anadidos[ia]["tipo"])]["premios"]
		if prem_e is Dictionary:
			var pr_e: OptionButton = OptionButton.new()
			for clave in prem_e:
				pr_e.add_item(String(prem_e[clave]))
				pr_e.set_item_metadata(pr_e.item_count - 1, String(clave))
				if String(clave) == String(_anadidos[ia].get("premio", "")):
					pr_e.select(pr_e.item_count - 1)
			pr_e.tooltip_text = "Cambia la recompensa de este cofre."
			pr_e.item_selected.connect(func(k: int) -> void: _editar_cofre(ia, String(_anadidos[ia]["tipo"]), String(pr_e.get_item_metadata(k))))
			_fila_campo(caja, "Premio", pr_e)
		else:
			_insp.texto("Premio: SE SORTEA (oro, pociones, algún objeto). Ahora: %s." % ahora, Color(0.85, 0.85, 0.85), 12, caja)
		return
	var id_c: String = String(o.get("id", ""))
	var posibles: Array = _gen.premios_posibles(id_c) if id_c != "" else []
	if posibles.is_empty():
		_insp.texto("Da: %s. %s" % [ahora if ahora != "" else "?", "La llave del tesoro no se cambia." if String(o["tipo"]) == "cofre_llave" else "El premio de este cofre no se cambia desde aquí."], Color(0.85, 0.85, 0.85), 12, caja)
		return
	var ob: OptionButton = OptionButton.new()
	var puesto: String = String(_dic_par("premios").get(id_c, ""))
	ob.add_item("(el de serie)")
	ob.set_item_metadata(0, "")
	for p in posibles:
		var premio: String = String(p["premio"])
		ob.add_item(String(p["titulo"]) if String(p["titulo"]) != premio.replace("+", " y ").replace(":", " ×") else _da_dicho(premio))
		ob.set_item_metadata(ob.item_count - 1, premio)
		if premio == puesto:
			ob.select(ob.item_count - 1)
	ob.tooltip_text = "El premio de este cofre (retoque `premios`: sobrevive a regenerar). «(el de serie)» = el que pone el generador. Ahora da: %s." % ahora
	ob.item_selected.connect(func(k: int) -> void: _poner_premio(id_c, String(ob.get_item_metadata(k))))
	_fila_campo(caja, "Premio", ob)
	_insp.texto("Ahora da: %s." % ahora, Color(0.75, 0.75, 0.75), 12, caja)


## Los ajustes de una salida añadida (lo que antes se elegía en la pestaña «Salidas» antes de ponerla). Una salida del campo «Salidas» se cambia allí.
func _insp_salida(o: Dictionary) -> void:
	var caja: VBoxContainer = _insp.seccion("SALIDA")
	if not o.has("anadido") or int(o["anadido"]) >= _anadidos.size():
		_insp.texto("Sale del campo «Salidas (Nivel:entrada, …)» de la pestaña Mapa: se cambia allí.", Color(0.8, 0.8, 0.8), 12, caja)
		return
	var ia: int = int(o["anadido"])
	var a: Dictionary = _anadidos[ia]
	var destino: PackedStringArray = String(a["tipo"]).split(":", true, 1)
	var nivel: String = destino[0]
	var entrada: String = destino[1] if destino.size() > 1 else ""
	var niv: OptionButton = OptionButton.new()
	var niveles: Array = _niveles_juego()
	if not niveles.has(nivel):
		niveles.push_front(nivel)
	for n in niveles:
		niv.add_item(String(n))
		if String(n) == nivel:
			niv.select(niv.item_count - 1)
	niv.tooltip_text = "El nivel al que lleva (Niveles.ESCENAS). Al cambiarlo, entra por su primera llegada."
	niv.item_selected.connect(func(k: int) -> void:
		var nuevo: String = niv.get_item_text(k)
		var hay: Array = _llegadas_de(nuevo)
		_editar_anadido(ia, "tipo", "%s:%s" % [nuevo, String(hay[0]) if not hay.is_empty() else "inicio"]))
	_fila_campo(caja, "Lleva a", niv)
	var llegadas: Array = _llegadas_de(nivel)
	if not llegadas.is_empty():
		var ent: OptionButton = OptionButton.new()
		for l in llegadas:
			ent.add_item(String(l))
			if String(l) == entrada:
				ent.select(ent.item_count - 1)
		ent.item_selected.connect(func(k: int) -> void: _editar_anadido(ia, "tipo", "%s:%s" % [nivel, ent.get_item_text(k)]))
		_fila_campo(caja, "Entra allí por", ent)
	var escrito: LineEdit = LineEdit.new()
	escrito.text = entrada
	escrito.tooltip_text = "El nombre de la llegada del nivel de destino. Si no existe allí, el juego te deja en su punto de aparición. Se guarda con Intro o al salir del campo."
	var guardar_e: Callable = func() -> void:
		if escrito.text.strip_edges() != "" and escrito.text.strip_edges() != entrada:
			_editar_anadido(ia, "tipo", "%s:%s" % [nivel, escrito.text.strip_edges()])
	escrito.text_submitted.connect(func(_t: String) -> void: guardar_e.call())
	escrito.focus_exited.connect(guardar_e)
	_fila_campo(caja, "(o escríbela)" if not llegadas.is_empty() else "Entra allí por", escrito)
	var modo: OptionButton = OptionButton.new()
	for it in [["pisar", "al pisarla"], ["usar", "pulsando E encima"]]:
		modo.add_item(String(it[1]))
		modo.set_item_metadata(modo.item_count - 1, String(it[0]))
		if String(it[0]) == String(a.get("modo", "pisar")):
			modo.select(modo.item_count - 1)
	modo.item_selected.connect(func(k: int) -> void: _editar_anadido(ia, "modo", String(modo.get_item_metadata(k))))
	_fila_campo(caja, "Se activa", modo)
	var ancho: SpinBox = SpinBox.new()
	ancho.min_value = 1
	ancho.max_value = 4
	ancho.value = int(a.get("ancho", 1))
	ancho.tooltip_text = "Casillas seguidas que ocupa: 2 o 3 para una puerta ancha. Van de lado a lado; si no caben, de arriba abajo."
	ancho.value_changed.connect(func(v: float) -> void: _editar_anadido(ia, "ancho", int(v)))
	_fila_campo(caja, "Ancho (casillas)", ancho)
	var acc: OptionButton = OptionButton.new()
	for it in [["", "tal cual (solo la marca)"], ["sendero", "con sendero de losas"], ["boca", "boca en la pared de arriba"]]:
		acc.add_item(String(it[1]))
		acc.set_item_metadata(acc.item_count - 1, String(it[0]))
		if String(it[0]) == String(a.get("acceso", "")):
			acc.select(acc.item_count - 1)
	acc.tooltip_text = "Para que se intuya que por ahí se sale.\n· Sendero: unas casillas de losas que llegan hasta la salida por el camino que viene del inicio.\n· Boca: excava un hueco de dos casillas hacia arriba en la pared de la sala más cercana; la salida queda al fondo."
	acc.item_selected.connect(func(k: int) -> void: _editar_anadido(ia, "acceso", String(acc.get_item_metadata(k))))
	_fila_campo(caja, "Acceso", acc)
	var marca: CheckBox = CheckBox.new()
	marca.button_pressed = bool(a.get("marca", true))
	marca.text = "se ve en el suelo"
	marca.toggled.connect(func(si: bool) -> void: _editar_anadido(ia, "marca", si))
	_fila_campo(caja, "Marca", marca)
	var lleg: LineEdit = LineEdit.new()
	lleg.text = String(a.get("llegada", ""))
	lleg.placeholder_text = "automático"
	lleg.tooltip_text = "Cómo se llama el punto por el que se entra AQUÍ viniendo de ese nivel (lo que otro nivel pone en su salida: <este nivel>:<este nombre>).\nLetras sin acento, cifras y «_». Vacío: llegada_m1, llegada_m2… Se guarda con Intro o al salir del campo."
	var guardar_l: Callable = func() -> void:
		if lleg.text.strip_edges() != String(a.get("llegada", "")):
			_editar_anadido(ia, "llegada", lleg.text.strip_edges())
	lleg.text_submitted.connect(func(_t: String) -> void: guardar_l.call())
	lleg.focus_exited.connect(guardar_l)
	_fila_campo(caja, "Llegada de aquí", lleg)


## La variante de un enemigo: la de uno añadido se cambia (las de su misma pieza: limo de fuego, de agua…); la de uno del generador no (el motor no la
## acepta como retoque: se quita y se pone el que se quiera desde la biblioteca).
func _insp_variante(o: Dictionary) -> void:
	if not o.has("anadido") or int(o["anadido"]) >= _anadidos.size():
		_insp.texto("Variante (elemento, barda, coraza…): la de un enemigo del generador no se cambia aquí (el motor no la acepta como retoque). Quítalo y añade el que quieras desde la biblioteca.", Color(0.7, 0.7, 0.7), 12)
		return
	var ia: int = int(o["anadido"])
	var tipo: String = String(_anadidos[ia]["tipo"])
	var familia: String = _familia_enemigo(tipo)
	var ob: OptionButton = OptionButton.new()
	for t in Generador.ORDEN_ENEMIGOS:
		if _familia_enemigo(String(t)) == familia:
			ob.add_item(String(Generador.ENEMIGOS[t]["titulo"]))
			ob.set_item_metadata(ob.item_count - 1, String(t))
			if String(t) == tipo:
				ob.select(ob.item_count - 1)
	if ob.item_count < 2:
		ob.queue_free()
		return
	ob.tooltip_text = "La variante de este enemigo (se queda en su sitio y con lo que tenga enlazado)."
	ob.item_selected.connect(func(k: int) -> void: _editar_anadido(ia, "tipo", String(ob.get_item_metadata(k))))
	_fila_campo(_insp.seccion("VARIANTE"), "Variante", ob)


## La familia de un enemigo para sus variantes: su pieza (limo, verraco, goblin_coraza…) o «goblin» para los de letra (guerrero, arquero).
func _familia_enemigo(tipo: String) -> String:
	var e: Dictionary = Generador.ENEMIGOS.get(tipo, {})
	if e.has("pieza"):
		return String(e["pieza"])
	return "goblin" if ["guerrero", "arquero"].has(tipo) else tipo


## La casilla de algo nombrado por un id (de pieza, `x,y:tipo`, `a<n>` o `inst@x,y`); (-1, -1) si no está en el mapa.
func _casilla_de_id(id: String) -> Vector2i:
	if _lineas_id.has(id):
		return _lineas_id[id]["c"]
	if id.contains("@"):
		return _de_xy(id.get_slice("@", 1))
	if id.begins_with("a") and id.substr(1).is_valid_int():
		for o in _mapa["objetos"]:
			if int(o.get("anadido", -1)) == id.substr(1).to_int():
				return o["c"]
	var dt: PackedStringArray = id.split(":", true, 1)
	if dt.size() == 2 and _de_xy(dt[0]).x >= 0:
		var de: Vector2i = _de_xy(dt[0])
		return (_gen.get("movidos_hechos") as Dictionary).get(de, de)
	for o in _mapa["objetos"]:
		if String(o.get("id", "")) == id:
			return o["c"]
	return Vector2i(-1, -1)


func _fila_ir(texto: String, c: Vector2i) -> Dictionary:
	return {"texto": "%s (%d, %d)" % [texto, c.x, c.y], "ir": func() -> void: _seleccionar_casilla(c)}       # (la casilla: dos placas de la misma sala no se confunden)


## Los ENLACES de lo elegido, como filas clicables: los de la vista (activador → puerta, enemigo o puzle → cofre) y los del motor (`enlaces_de`: reglas,
## condiciones de las piezas y vigías).
func _filas_enlace(sel: Dictionary) -> Array:
	var c: Vector2i = sel["c"]
	var res: Array = []
	var vistos: Dictionary = {c: true}
	for en in _mapa.get("enlaces", []):
		var de: Vector2i = en["de"]
		var a: Vector2i = en["a"]
		var ap: bool = bool(en.get("aparece", false))
		var pz: bool = bool(en.get("puzle", false))
		if a == c:
			if de.x < 0:
				res.append({"texto": "¡sin enlazar! nada la abre: «Enlazar con otro activador…»"})
			elif not vistos.has(de):
				vistos[de] = true
				res.append(_fila_ir("%s: %s %s" % ["aparece al resolver" if pz else ("aparece al vencer a" if ap else "la abre"), _nombre_en(de), _de_sala(de)], de))
		elif de == c and not vistos.has(a):
			vistos[a] = true
			res.append(_fila_ir("%s: %s %s" % [("al resolverlo aparece" if pz else "al vencerlo aparece") if ap else "abre", _nombre_en(a), _de_sala(a)], a))
	if _gen != null:
		for r in _gen.enlaces_de(String(sel["id"])):
			var cc: Vector2i = _casilla_de_id(String(r["otro"]))
			if cc.x < 0 or vistos.has(cc):
				continue
			vistos[cc] = true
			var verbo: String = ({"abre": "abre", "aparece": "hace aparecer", "cuenta": "lo vigila"} if String(r["sentido"]) == "sale" else
				{"abre": "la abre", "aparece": "aparece al resolver o vencer", "cuenta": "cuenta a"}).get(String(r["tipo"]), String(r["tipo"]))
			res.append(_fila_ir("%s: %s %s" % [verbo, _nombre_en(cc), _de_sala(cc)], cc))
	return res


## Lo que hay en una sala, agrupado por nombre (las piezas de su puzle, juntas), para el inspector de la sala: [{nombre, items: [{ayuda, ir}]}].
func _contenido_sala(sid: int) -> Array:
	var grupos: Dictionary = {}
	var orden: Array = []
	var objs: Array = _mapa["objetos"]
	var s: Dictionary = _sala_por_id(sid)
	var inst: String = _inst_de(s)
	for i in range(objs.size()):
		var o: Dictionary = objs[i]
		var id: String = String(o.get("id", ""))
		var de_puzle: bool = inst != "" and (id == inst or id.begins_with(inst + "_"))
		var en_sala: int = _sala_de_pieza(id)
		if en_sala < 0:
			en_sala = _sala_en(o["c"])
		if en_sala != sid:
			continue
		var clave: String = _clave_obj(i)
		var nombre: String = ("Piezas del puzle «%s»" % _titulo_puzle(String((_mapa["puzles"] as Dictionary).get(sid, ""))) if (_mapa["puzles"] as Dictionary).has(sid) else "Piezas del activador") if de_puzle and not _es_enemigo(clave) else _nombre_icono(clave)
		if not grupos.has(nombre):
			grupos[nombre] = []
			orden.append(nombre)
		var c: Vector2i = o["c"]
		var idx: int = i
		(grupos[nombre] as Array).append({"ayuda": "%s en (%d, %d)" % [_nombre_icono(clave), c.x, c.y], "ir": func() -> void: _seleccionar(_sel_de_objeto(idx))})
	var res: Array = []
	for n in orden:
		res.append({"nombre": n, "items": grupos[n]})
	return res


## El inspector del NIVEL (nada elegido): un resumen corto (lo demás está en la pestaña Mapa, a un clic) y TODO LO PUESTO A MANO, en una lista con filtro.
func _insp_nivel() -> void:
	_insp.cabecera("", "NIVEL «%s»" % String(_par.get("nombre", "")).replace("_", " "), "", Callable(), "", Callable())
	var st: Dictionary = _mapa.get("stats", {})
	var kit: String = String(_par.get("kit", ""))
	for campo in CAMPOS:
		if String(campo.get("k", "")) == "kit":
			for op in campo["op"]:
				if String(op[0]) == kit:
					kit = String(op[1])
	_insp.texto("%d salas · %d enemigos · %d cofres · kit: %s" % [int(st.get("salas", 0)), int(st.get("enemigos", 0)), int(st.get("cofres", 0)), kit])
	var rot: String = ("Rótulo al entrar: «%s»" % (String(_par.get("titulo_nivel", "")) if String(_par.get("titulo_nivel", "")) != "" else String(_par.get("nombre", "")).replace("_", " "))) if bool(_par.get("rotulo", false)) else "Sin rótulo al entrar"
	var nombres: Dictionary = _gen.nombres_de_salas() if _gen != null else {}
	var ns: PackedStringArray = PackedStringArray()
	var ids: Array = nombres.keys()
	ids.sort()
	for k in ids:
		ns.append("%d «%s»" % [int(k), String(nombres[k])])
	_insp.texto(rot + (" · salas con nombre: " + ", ".join(ns) if not ns.is_empty() else " · ninguna sala con nombre"), Color(0.85, 0.85, 0.85), 12)
	_insp.texto("Clic en una sala, un objeto, una pieza o una puerta para verlo aquí (clic derecho: su menú). Esc vuelve aquí.", Color(0.65, 0.65, 0.65), 12)
	_insp.acciones(acciones_de(_sel))
	_insp.lista_filtrable(_filas_a_mano(), "LO PUESTO A MANO")


## Todo lo puesto o cambiado a mano, para la lista del inspector del nivel: [{grupo, texto, ir, boton, hacer, ayuda}].
func _filas_a_mano() -> Array:
	var r: Array = []
	var ir_sala: Callable = func(sid: int) -> Callable:
		return func() -> void: _seleccionar({"clase": "sala", "sala": sid, "id": "sala:%d" % sid, "c": Vector2i(-1, -1)})
	var salas: Dictionary = {}
	for sid in _puzles:
		salas[int(sid)] = true
	for k in ["salas_fijas", "tiradas", "espejos", "nombres_salas"]:
		for sid in _dic_par(k):
			if String(sid).is_valid_int():
				salas[String(sid).to_int()] = true
	for sid in _lista_par("salas_vacias"):
		salas[int(sid)] = true
	var ids: Array = salas.keys()
	ids.sort()
	for sid in ids:
		var que: PackedStringArray = _retoques_de_sala(int(sid))
		if que.is_empty():
			continue
		var txt: String = "Sala %d: %s" % [int(sid), ", ".join(que)]
		if _puzles.has(sid):
			txt += " («%s»)" % _titulo_puzle(String(_puzles[sid]))
		r.append({"grupo": "Salas", "texto": txt, "ir": ir_sala.call(int(sid)) if not _sala_por_id(int(sid)).is_empty() else Callable(),
			"boton": "Volver a automático", "hacer": _volver_sala.bind(int(sid)), "ayuda": "Quita todo lo hecho a mano en esta sala."})
	for i in range(_anadidos.size()):
		var a: Dictionary = _anadidos[i]
		var c: Vector2i = _casilla_de_id("a%d" % i)
		var nombre: String = String(a["tipo"])
		match String(a["que"]):
			"enemigo":
				nombre = String(Generador.ENEMIGOS.get(nombre, {"titulo": nombre})["titulo"]).split(" (")[0]
			"cofre":
				nombre = "Cofre " + String(Generador.COFRES.get(nombre, {"titulo": nombre})["titulo"]).to_lower()
			"salida":
				nombre = "Salida a " + nombre
			_:
				nombre = _mayus(nombre)
		r.append({"grupo": "Añadidos", "texto": "%s · %s" % [nombre, _sala_de(c) if c.x >= 0 else "sin sitio"], "ir": _seleccionar_casilla.bind(c) if c.x >= 0 else Callable(),
			"boton": "Quitar", "hacer": _quitar_anadido.bind(i), "ayuda": "Lo quita del mapa."})
	for de in _movidos:
		var a2: Vector2i = _movidos[de]
		r.append({"grupo": "Movidos", "texto": "%s movido de (%d, %d) a (%d, %d)" % [_mayus(_nombre_en(a2)), (de as Vector2i).x, (de as Vector2i).y, a2.x, a2.y], "ir": _seleccionar_casilla.bind(a2),
			"boton": "Volver a automático", "hacer": _volver_objeto.bind(a2, ""), "ayuda": "Lo devuelve a donde lo puso el generador."})
	# 11/12: el vestido de la cueva, casilla a casilla (lo quitado, lo movido y lo «sin vestir»).
	var casillas_v: Dictionary = {}
	for v in _mapa.get("vestido", []):
		var idv: String = String(v["id"])
		if _lista_par("vestido_quitado").has(idv) or _dic_par("vestido_movido").has(idv):
			casillas_v[v["c"]] = true
	for t in _lista_par("sin_vestir"):
		casillas_v[_de_xy(String(t))] = true
	for cv in casillas_v:
		r.append({"grupo": "Vestido", "texto": "Casilla (%d, %d): %s" % [(cv as Vector2i).x, (cv as Vector2i).y, ", ".join(_retoques_vestido_en(cv))],
			"ir": func() -> void: _ver_vestido_en(cv), "boton": "Volver a automático", "hacer": _volver_vestido.bind(cv), "ayuda": "El vestido de esa casilla vuelve a como lo pone el generador."})
	for id in _lista_par("quitados"):
		var dq: PackedStringArray = String(id).split(":", true, 1)
		r.append({"grupo": "Quitados", "texto": "%s quitado de (%s)" % [_mayus(_nombre_tipo(dq[1] if dq.size() > 1 else "?")), dq[0].replace(",", ", ")], "ir": Callable(),
			"boton": "Volver a poner", "hacer": _volver_a_poner.bind(String(id)), "ayuda": "Lo devuelve: vuelve a estar lo que puso el generador."})
	var pr: Dictionary = _dic_par("premios")
	for id in pr:
		var cp: Vector2i = _casilla_de_id(String(id))
		r.append({"grupo": "Premios", "texto": "Cofre «%s»: %s" % [String(id), _da_dicho(String(pr[id]))], "ir": _seleccionar_casilla.bind(cp) if cp.x >= 0 else Callable(),
			"boton": "Volver a automático", "hacer": _poner_premio.bind(String(id), ""), "ayuda": "Vuelve a su premio de serie."})
	var pm: Dictionary = _dic_par("piezas_mano")
	for id in pm:
		var cz: Vector2i = _casilla_de_id(String(id))
		var e: Dictionary = pm[id] if pm[id] is Dictionary else {}
		var que2: PackedStringArray = PackedStringArray()
		if e.has("en"):
			que2.append("movida")
		for k in (e.get("claves", {}) as Dictionary):
			que2.append("%s=%s" % [String(k), String(e["claves"][k])])
		r.append({"grupo": "Piezas", "texto": "Pieza «%s»: %s" % [String(id), ", ".join(que2)], "ir": _seleccionar_casilla.bind(cz) if cz.x >= 0 else Callable(),
			"boton": "Volver a automático", "hacer": _volver_pieza.bind(String(id)), "ayuda": "Vuelve a como la trae su plantilla."})
	for id in _enlaces:
		var ce: Vector2i = _casilla_de_id(String(id))
		r.append({"grupo": "Enlaces", "texto": "«%s» la abre «%s»" % [String(id), String(_enlaces[id])] if String(_enlaces[id]) != "" else "«%s» sin enlazar" % String(id),
			"ir": _seleccionar_casilla.bind(ce) if ce.x >= 0 else Callable(), "boton": "Volver a automático", "hacer": _volver_enlace.bind(String(id)), "ayuda": "La abre otra vez el activador del generador."})
	for ap in _apariciones:
		var cc: Vector2i = _casilla_de_id(String(ap["cofre"])) if String(ap["cofre"]).begins_with("a") else _de_xy(String(ap["cofre"]))
		if not String(ap["cofre"]).begins_with("a") and cc.x >= 0:
			cc = (_gen.get("movidos_hechos") as Dictionary).get(cc, cc) if _gen != null else cc
		r.append({"grupo": "Enlaces", "texto": "Cofre de (%d, %d) aparece al cumplirse %s" % [cc.x, cc.y, _pl((ap["enemigos"] as Array).size(), "cosa", "cosas")],
			"ir": _seleccionar_casilla.bind(cc) if cc.x >= 0 else Callable(), "boton": "Que aparezca siempre", "hacer": _soltar_cofre.bind(String(ap["cofre"])), "ayuda": "Quita el enlace: el cofre está a la vista desde el principio."})
	if not _retoques.is_empty():
		r.append({"grupo": "Terreno", "texto": _pl(_retoques.size(), "casilla pintada a mano (la goma del pincel las quita)", "casillas pintadas a mano (la goma del pincel las quita)"), "ir": Callable()})
	return r
