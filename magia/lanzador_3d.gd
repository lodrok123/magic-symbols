class_name Lanzador3D
extends Grimorio

## LANZADOR DE HECHIZOS EN 3D (Test 3). Dueño: Juego.
##
## Sustituyó a spellcaster.gd en la maqueta 3D. Desde M4 (13/10) HEREDA de Grimorio (magia/grimorio.gd, un Node3D; spellcaster.gd era Node2D). El grimorio, el reconocedor $P, las tres páginas,
## la recarga y el aviso de fallos son los mismos, y cambia solo dos cosas:
##   1. Las REGLAS DEL LIBRO: un glifo por sector (el segundo se rechaza con aviso) y una receta por página
##      (con ratón, todos los glifos de la página se funden en un hechizo). `pilar` y `retardo` no están activos.
##   2. QUÉ SALE al lanzar: ya no hay Area2D ni Spell; la receta (`Receta3D` → `Hechizo`) se lee en CASILLAS y se
##      materializa en 3D con el modo lanzar (4.1b), la tierra y el hielo que caducan (4.1c) y la altura (4.4).
##
## CONTRATO on_spell_hit (publicado en docs/DIARIO.md, 2026-10-06):
##
##   func on_spell_hit(rune_data: RuneData, direccion: Vector3, hechizo: Hechizo = null) -> void
##
## Lo implementa cualquier nodo que quiera reaccionar a un hechizo: un Area3D en la capa CAPA_REACTIVO. Se decide por
## las etiquetas de `rune_data.tags`, nunca por `rune_type`. `direccion` es horizontal y unitaria (y = 0), o ZERO si el
## hechizo está quieto. Opcionales (si faltan se asume lo de siempre):
##   spell_reacts(rune_data, direccion, hechizo = null) -> bool     ¿cambia algo de verdad? (falta = sí)
##   (H6) `hechizo` es el Hechizo que golpea, cuando el lanzador lo tiene: sus propiedades físicas (temperatura, humedad, conductividad, empuje…) mandan sobre las etiquetas (ver `Materia`).
##   Es OPCIONAL: `_golpear` solo lo pasa a los métodos que declaran el tercer argumento (`_admite_hechizo`); los que siguen con dos no cambian.
##   spell_passes_through() -> bool                 superficie: reacciona pero no detiene
##   spell_flies_over(rune_data, cargado) -> bool   deja pasar a algunos (el agua al viento)
##   carried_element() -> RuneData                  lo que el viento puede llevarse (una llama)
##   bloquea_proyectiles(proyectil) -> bool         (zona en CAPA_BLOQUEO) ¿para a este proyectil?
##   refleja_a(proyectil) -> bool                   (zona en CAPA_BLOQUEO) ¿lo devuelve?
##   push(direccion: Vector3, fuerza: float)        viento y atracción empujan a quien lo tenga
##   nivel_altura() -> int                          niveles que ocupa. Falta = 1 (un objeto de pie). 0 = a ras (fogata, charco,
##                                                  placa, puente): reacciona a lo que pasa POR ENCIMA o lo toca, pero no lo detiene;
##                                                  lo que vuela a un nivel más alto que el objeto (levitación) lo salta.
##
## DÓNDE ESTÁ EL SUELO: no es un Area3D. Cada hechizo marca el suelo llamando a Vfx3D.lanzar(elemento, origen, destino)
## UNA vez por casilla; el impacto del Vfx3D llega a PruebaTest2._al_impactar (ESTADOS_SUELO.md). Por eso aquí NO se
## llama nunca a _al_impactar a mano: un impacto repetido aplicaría dos veces su transición de estado.

## --- Capas de física del Test 3 ---
const CAPA_REACTIVO: int = 1 << 8    ## capa 9: lo que implementa on_spell_hit
## 19/11: los hechizos de haz se lanzan con el gesto de la mano extendida, sostenido lo que dura el haz. A false, el gesto de siempre (el del proyectil).
const GESTO_HAZ: bool = true
const CAPA_BLOQUEO: int = 1 << 9     ## capa 10: zonas que paran proyectiles
const CAPA_SOLIDO: int = Terreno3D.CAPA_SOLIDO     ## capa 11: colisión REAL de las piezas del nivel .tscn (6.10); el valor vive en Terreno3D (M1)


## --- Modo lanzar (§0b) ---
const TIEMPO_LANZAR: float = 0.3           ## Engine.time_scale mientras se apunta (5.2; Pablo lo confirmó el 6/10)
const TIEMPO_LIBRO: float = 0.3             ## Engine.time_scale con el libro abierto: ya no pausa, los goblins siguen (5.2)
const RALENTIZADO: float = TIEMPO_LANZAR
const ALCANCE_ORIGEN: float = 3.0           ## casillas: radio del anillo que se dibuja al apuntar (el hechizo NO nace ahí: 5.1)
const RADIO_MIN_POSICION: float = 1.0       ## casillas libres alrededor de la jugadora al usar el glifo Posición (solo con POSICION_BAJO_PIES apagado)
## 24/12/2026 (Pablo: «Bajo los pies», variante B): con Posición la propia casilla también vale y no hay distancia mínima. false = la regla anterior.
static var POSICION_BAJO_PIES: bool = true
## 27/12/2026 (MS-1044, Pablo): con el glifo Posición la casilla apuntada puede ser una CORNISA (muro de agua o de tierra y bloque de tierra se ponen arriba: el bloque se apoya en la cornisa, `construir_tierra`), y al muro
## de agua, que no levanta terreno, Posición deja de aplicarle las reglas del bloque de tierra. false = la regla anterior.
static var POSICION_SOBRE_CORNISA: bool = true
const TOLERANCIA_ALCANCE_U: float = 0.05    ## u: holgura al comparar el origen con el borde del anillo (el origen vivo se recorta justo en el borde)
const ARRASTRE_MINIMO: float = 0.45        ## casillas: menos que esto es un clic, no un arrastre
const TIEMPO_MAX_MODO: float = 12.0         ## segundos de reloj: pasado esto se cancela solo
const PREVER_REACCIONES: bool = true         ## 28/10 · A3: pintar en el indicador lo que el hechizo haría al soltar (PrevisionReaccion3D, con PrevisionHechizo.prever_rapido)
const TIEMPO_PAGINA: float = 0.7            ## 27/10 · A1: Engine.time_scale en el lanzamiento RÁPIDO (mantener 1/2/3). Más suave que el 0,3 del libro porque aquí te mueves; Pablo lo afina en el playtest
## 6/11/2026 · C1 SOBRECARGA DE PÁGINA (PROPUESTAS_COMBATE bloque C; Hades II, Omega): mantener 1/2/3 más de `T_SOBRECARGA` s (reloj real) antes de soltar lanza el hechizo sobrecargado: `Hechizo.potencia`
## (la G de `Dano`, que `Combate3D.decidir_golpe` ya multiplica) pasa a `G_SOBRECARGA` y la tinta cuesta ×`TINTA_SOBRECARGA`. Solo en el lanzamiento RÁPIDO; el libro abierto no cambia. Sin tinta para el doble
## sale normal, con aviso. Fallo que evita: sin esto el golpe fuerte de una página no tenía ningún precio que decidir y G seguía siendo un campo que nadie ponía.
const T_SOBRECARGA: float = 0.8
const G_SOBRECARGA: float = 1.5
const TINTA_SOBRECARGA: float = 2.0
const TEMBLOR_SOBRECARGA: float = 0.05        ## Vfx3D.temblor al completarse el anillo
const AVISO_SIN_TINTA_SOBRECARGA: String = "Sin tinta para sobrecargar"
const ROTULO_SOBRECARGA: String = "¡Sobrecarga!"
## 10/12/2026 · HAZ SOSTENIDO (Pablo: «con haz podrás sostener el hechizo para extenderlo»; los números, en `Hechizo.HAZ_SOSTENIDO_*`). Lanzamiento RÁPIDO (el ámbito de la sobrecarga): el haz sale como siempre
## (mantener la tecla de la página para apuntar, soltar para lanzar). Si, MIENTRAS el haz se ve (`HAZ_DURA_S` + permanencia), se vuelve a pulsar y MANTENER esa misma tecla, el haz sigue saliendo en la misma
## dirección y se alarga hasta `HAZ_SOSTENIDO_MAX` casillas; soltar lo corta. Cuesta `HAZ_SOSTENIDO_TINTA_S` × el coste de la página por segundo, dura como mucho `HAZ_SOSTENIDO_MAX_S` s y la jugadora
## se queda quieta con la mano al frente (golpe, libro abierto o cualquier bloqueo lo cortan). Las casillas nuevas reciben el golpe del elemento UNA vez; las ya cubiertas no se repiten. La sobrecarga no cambia.
## 18/12/2026 (Pablo: «la flecha golpea, el haz calienta»): con `HAZ_SOSTENIDO_CRECE` = 0 ya no se alarga; CALIENTA durante el contacto pagado (`_calentar_tocados`).
const AVISO_HAZ_SIN_TINTA: String = "Sin tinta: el haz se corta"
const MARGEN_PASO_HAZ_S: float = 0.15          ## s extra que se ve un paso intermedio del haz sostenido por encima de `HAZ_SOSTENIDO_PASO_S` (que no parpadee entre uno y el siguiente)
const COLOR_ROTULO_SOBRECARGA: Color = Color(1.0, 0.82, 0.25)
## C4 (6/11/2026): como mucho `MAX_BARRERAS_VIVAS` barreras de la jugadora a la vez (Echoes of Wisdom, la energía de Tri): al lanzar la siguiente, la más antigua se disuelve. Fallo que evita: apilar
## barreras sin límite trivializaba el puzle y los combates (un muro por cada recarga de 3 s).
const MAX_BARRERAS_VIVAS: int = 3
const ROTULO_DISUELVE: String = "Se disuelve"
const ALTO_ROTULO_DISUELVE: float = 1.2        ## u sobre el punto donde nació la barrera
const COLOR_ROTULO_DISUELVE: Color = Color(0.8, 0.85, 0.95)

## --- Lo que sale ---
const ALCANCE_FLECHA: float = 3.0           ## casillas (6.5: bola pequeña, alcance corto)
const RADIO_BOLA: float = 0.25               ## metros (≈ media casilla de diámetro)
const FUERZA_EMPUJE: float = 2600.0         ## la del 2D; Combate3D la reduce a su escala

## --- Tierra e hielo con duración (§0b) ---
## --- Barrera-burbuja (Fase 12, 16/10; referencia: la burbuja de agua de Sidon en TotK, vídeo de Pablo 15/10) ---
## Una esfera que envuelve al jugador, le sigue, para el PRIMER impacto que la toque y revienta. Sustituye a la cúpula con escudo de vida
## (VIDA_ESCUDO y la resistencia ×1,5 por barrera repetida se retiran: repetir la barrera es una burbuja nueva, no una más dura).
const RADIO_BURBUJA: float = 1.3             ## u de mundo: radio de la esfera que para golpes, flechas y elementos
const ALTO_BURBUJA: float = 0.9              ## u: el centro de la esfera sobre los pies del jugador
## Qué le pasa al mundo cuando la burbuja `barrera` revienta con el elemento `recibido`: [nombre de la reacción, elemento de la
## AccionElemental que se aplica en el punto]. Lo que no está aquí no reacciona (la salpicadura del elemento de la burbuja sí sale
## siempre) y la TIERRA absorbe cualquier cosa sin más.
const REACCIONES_BURBUJA: Dictionary = {
	"agua": {"fuego": ["vapor", "fuego"]},       # el fuego evapora la burbuja: vapor (y se quita el agua que hubiera en el punto)
	"fuego": {"agua": ["vapor", "fuego"]},       # y al revés: el agua apaga la burbuja de fuego
	"hielo": {"fuego": ["charco", "agua"]},      # el hielo se funde: un charco donde estalla
}
## --- Barrera que protege (6.3) ---
const MULT_VIDA_BARRERA: float = 2.0        ## la barrera quieta dura el doble que antes...
const VIDA_MIN_BARRERA: float = 6.0         ## ...y como poco esto (s)
const MAX_TIERRA_APILADA: int = 1           ## bloques de tierra uno encima de otro
const MAX_NIVELES_TIERRA: int = 8           ## tope de bloques vivos a la vez (FIFO)
const DURACION_TIERRA: float = 25.0         ## segundos
## (C2, 3/11: aquí estaba `DURACION_HIELO`, el segundo reloj de 20 s del hielo. La duración es `EstadosSuelo3D.DURA["helada"]` y nadie más la cuenta; `hielo_permanente` sigue valiendo.)
const AVISO_CADUCA: float = 3.0             ## segundos finales en que parpadea


## --- El repertorio del Test 3: los seis elementos, nueve sellos (sin `pilar` ni `retardo`) ---
## LIBRO (12/11, Pablo: «el libro de los dos círculos abajo como libro oficial en todos los mapas»): TODAS las progresiones usan `LIBROS["avanzado"]`
## (spellbook.gd): el círculo mágico arriba (dos medallones de sello y una corona de 6 huecos de glifo) y DOS CÍRCULOS DE DIBUJO abajo (sellos a la izquierda,
## glifos a la derecha). Los huecos de la corona se abren por orden según `glifos_por_pagina` (los demás salen tapados, diario 463); los engarces de glifo fijan el
## total (diario 458). Dos sellos por página desde el principio: la tabla de parejas (`CombosSellos`) ya vale en el Bosque. Antes (16/10–12/11) era «bosque»
## (grimorio_bosque.png, tres huecos abajo), que sigue en `LIBROS` para las pruebas que lo piden a mano; `Repertoire.cambiar_libro` y `libro_conseguido` quedan
## para un libro futuro que dé la aventura.
## --- Progresión en 3D: qué tienes en cada nivel (vocabulario del diseño: SELLO = elemento, GLIFO = forma) ---
## `Repertoire` ya hace que el libro solo enseñe lo activo; aquí se decide QUÉ está activo, y cuántas páginas (libros) hay y
## cuántos glifos caben en una. «todo» es el banco de pruebas de siempre (Test 3). La clave se elige con el nombre del nivel
## (`mundo.nivel`); si no hay una con ese nombre vale «todo». Para probar un nivel concreto sin tocar el mundo: PROGRESION_FORZADA.
## `capacidad` = [elementos, glifos] que caben en la página derecha del libro (Repertoire.max_elementos / max_glifos); sin ella, sin límite.
## El primer libro de la historia (27/10, Pablo): 4 elementos y 6 glifos, que se van ganando jugando. Un libro posterior traerá más.
const CAPACIDAD_PRIMER_LIBRO: Array = [4, 6]
const PROGRESIONES: Dictionary = {
	"todo": {"sellos": ["fuego", "agua", "viento", "tierra", "rayo", "hielo"],
		"glifos": ["flecha", "barrera", "haz", "muro", "altura", "levitacion", "repeticion", "rebote", "pulso", "perforar", "retorno", "buscar", "retardo", "suelo"],
		"paginas": 3, "glifos_por_pagina": 6, "libro": "avanzado"},
	# Primer nivel (Pablo, 8/10): UN sello y DOS glifos, una sola página, y como mucho dos glifos en ella.
	"nivel1": {"sellos": ["fuego"], "glifos": ["flecha", "barrera"], "paginas": 1, "glifos_por_pagina": 2, "libro": "avanzado", "capacidad": CAPACIDAD_PRIMER_LIBRO},
	# Bosque 1 (Fase 9, 9.9, Pablo 10/10): se empieza con FUEGO + FLECHA y una página (un hueco de sello, dos de glifo). El
	# sello de AGUA se recoge detrás de la telaraña (Bosque3D, zona `a`) y la BARRERA se compra al guardabosques por 20 de oro.
	"bosque": {"sellos": ["fuego"], "glifos": ["flecha"], "paginas": 1, "glifos_por_pagina": 2, "libro": "avanzado", "capacidad": CAPACIDAD_PRIMER_LIBRO},
	# Kit de pruebas (11.15, Pablo 12/10): el Bosque como laboratorio, con TODO el repertorio desde el principio, hielo incluido.
	# Se elige con `mundo.kit = "pruebas"`; el Bosque3D no quita ni bloquea nada de esto (solo desbloquea, y es idempotente).
	# 8/12/2026: + ᚱ raido (el pulso de la demo; antes solo llegaba por cofre y un nivel de pruebas no podía tener a la vez repetición, perforar y pulso: láminas de fuego del bosque, puzle 20).
	"pruebas": {"sellos": ["fuego", "agua", "viento", "tierra", "rayo", "hielo"],
		"glifos": ["flecha", "barrera", "haz", "muro", "altura", "levitacion", "repeticion", "rebote", "pulso", "perforar", "retorno", "buscar", "retardo", "suelo", "raido", "posicion"],      # 26/12/2026: + posicion, que ya se dibuja (el rombo ᛜ); la barrera sigue para los laboratorios, sin trazo
		"paginas": 3, "glifos_por_pagina": 6, "libro": "avanzado"},
	# 27/10: la Gruta Batida (docs/GRUTA_BATIDA.md), el nivel de la BARRERA: tres elementos (fuego, tierra, hielo) y solo flecha, barrera y línea, para que cada puzle se lea como «¿dónde y de qué levanto la barrera?».
	# El cofre del final da ᛉ permanencia (la barrera que dura).
	"barrera": {"sellos": ["fuego", "tierra", "hielo"], "glifos": ["flecha", "barrera", "haz", "muro"],
		"paginas": 3, "glifos_por_pagina": 4, "libro": "avanzado", "capacidad": CAPACIDAD_PRIMER_LIBRO},
	# 28/10 (Pablo: «la barrera como concepto, sin más elementos que el fuego»): la Gruta Batida nueva. FUEGO + FLECHA y nada más: los tótems enseñan la barrera
	# y el cofre del santuario da ᛜ (Puzle3D, `glifo=barrera`). La versión de tres elementos queda en docs/GRUTA_PERMANENCIA.md con el kit «barrera».
	"gruta": {"sellos": ["fuego"], "glifos": ["flecha"], "paginas": 1, "glifos_por_pagina": 2, "libro": "avanzado", "capacidad": CAPACIDAD_PRIMER_LIBRO},
	# 18/11 (Pablo): kit de la demo: solo fuego, agua y tierra (sin viento, hielo, rayo ni reacciones). Es el repertorio COMPLETO de la demo (el techo), no el de arranque:
	# cuando existan los cofres que dan cada sello y glifo, el arranque será fuego + flecha, como en «bosque».
	# 30/11 (Pablo: «mete en el kit el grimorio nv 1»): `grimorio` = nivel del libro con el que arranca el kit (`Equipo3D.nivel_grimorio`: 1 verde de aprendiz, un sello por página · 2 azul · 3 rojo).
	# Los tres kits de demo llevan el 1; un kit sin la clave lleva el de partida de siempre (`GRIMORIO_POR_DEFECTO`).
	"demo": {"sellos": ["fuego", "agua", "tierra"], "glifos": ["flecha", "haz", "muro", "barrera", "altura", "raido", "suelo"],
		"paginas": 3, "glifos_por_pagina": 6, "libro": "avanzado", "capacidad": CAPACIDAD_PRIMER_LIBRO, "grimorio": 1, "libro_ui": "verde"},
	# 22/11 (docs/PLAN_HECHIZOS_2026-11-22.md §2): el ARRANQUE de la demo, el kit de todas las escenas de la ruta (Bosque 01 v01, Bosque 02, Cueva, Cueva Resonante,
	# Monte Sumicio). Lo demás se gana: cofres `glifo=` / `sello=` (flags global.glifo.* / global.sello.*, que Puzle3D._restaurar_glifos rearma en cada nivel),
	# el agua de Marimanta y las hojas de grimorio (mejora `paginas`, que suma encima de estas 2). La barrera y la segunda página son las del TUTORIAL
	# (una minimazmorra-cueva que aún no existe, Pablo 22/11): mientras no exista, este kit las da; cuando exista, salen de aquí y las dan sus cofres.
	# 28/11 (ronda 6, Pablo): kit de los niveles PROTO de Bosque 01 y 02 (`BosqueProto01/02`): es para PROBAR puzles, así que se puede resolver TODO desde que se entra: fuego y agua + flecha, línea, rebote y buscar.
	# Sin barrera ni altura (es kit de demo: `Repertoire.KITS_DE_DEMO` filtra `GLIFOS_FUERA_DE_DEMO`) y sin cofres de glifo: las recompensas van después.
	"proto_bosques": {"sellos": ["fuego", "agua"], "glifos": ["flecha", "haz", "muro", "rebote", "buscar"],
		"paginas": 3, "glifos_por_pagina": 6, "libro": "avanzado", "capacidad": CAPACIDAD_PRIMER_LIBRO, "grimorio": 1, "libro_ui": "verde"},
	# 17/12/2026 (Pablo: «plantea una sala prototipo con bosque 01 con lo que habíamos comentado»): el kit con el que se ENTRA al Bosque 01 según el kit del 17/12
	# (lo ganado en la cueva: fuego, flecha y haz, y el tercer hueco del Xigantón). El muro y el rebote los dan sus cofres legendarios dentro del nivel. Nivel: Bosque01Prototipo01.
	"bosque01": {"sellos": ["fuego"], "glifos": ["flecha", "haz"],
		"paginas": 3, "glifos_por_pagina": 3, "libro": "avanzado", "capacidad": [4, 0], "grimorio": 1, "libro_ui": "verde"},      # 22/12/2026: [4, 0] como la ruta (sin tope de glifos conocidos)
	# 19/12/2026 (prototipo del Bosque 02, docs/CONCEPTO_BOSQUE02_2026-12-18.md): se llega con lo del Bosque 01 (muro y rebote); buscar se gana en el apostadero.
	"bosque02": {"sellos": ["fuego"], "glifos": ["flecha", "haz", "muro", "rebote"],
		"paginas": 3, "glifos_por_pagina": 3, "libro": "avanzado", "capacidad": [4, 0], "grimorio": 1, "libro_ui": "verde"},
	"canouro_fuego": {"sellos": ["fuego"], "glifos": ["flecha", "haz", "muro", "rebote", "buscar"],
		"paginas": 3, "glifos_por_pagina": 6, "libro": "avanzado", "capacidad": CAPACIDAD_PRIMER_LIBRO, "grimorio": 1, "libro_ui": "verde"},
	"demo_inicio": {"sellos": ["fuego"], "glifos": ["flecha", "barrera"],
		"paginas": 2, "glifos_por_pagina": 2, "libro": "avanzado", "capacidad": CAPACIDAD_PRIMER_LIBRO, "grimorio": 1, "libro_ui": "verde"},
	# 6/12/2026 (Pablo: concepto del pasadizo de Terra Fina, «una sala con un glifo legendario que dé la barrera antes del jefe… otra recompensa será la línea legendaria»): FUEGO + FLECHA y dos páginas;
	# la LÍNEA y la BARRERA las dan sus cofres legendarios (`glifo=`). NO es un kit de demo (`Repertoire.KITS_DE_DEMO`): aquí el cofre de la barrera sí la entrega. Nivel: PasadizoTerraFina.
	"pasadizo": {"sellos": ["fuego"], "glifos": ["flecha"],
		"paginas": 2, "glifos_por_pagina": 3, "libro": "avanzado", "capacidad": CAPACIDAD_PRIMER_LIBRO, "grimorio": 1, "libro_ui": "verde"},
}
## 30/11 (Pablo: «el libro rojo en los niveles demo, debería ser el verde»): `libro_ui` = estilo del libro NUEVO (`LibroRojo`: «rojo» o «verde») que sustituye al de siempre
## (`spellbook.gd`, que sigue montado en `libro` pero ya no se abre) en los niveles con ese kit. Sin la clave, el libro de siempre. Lo fija `aplicar_progresion`;
## `construir_interfaz` lo monta. Los tres kits de demo llevan «verde» (el color del grimorio de nivel 1).
static var libro_ui_del_kit: String = ""
var libro_rojo: LibroRojo = null              ## el libro nuevo de este nivel (null = el nivel usa el de siempre)
## Nivel del libro de los kits que no dicen `grimorio`. Era 2 (el azul, de partida desde el 12/11); 10/12/2026 (Pablo: «siempre usa el libro más reciente, en este caso
## el verde»): el 1, el verde. Y el libro que se abre, el nuevo en verde (LIBRO_UI_POR_DEFECTO). Si sale un libro más nuevo, se cambia aquí.
const GRIMORIO_POR_DEFECTO: int = 1
const LIBRO_UI_POR_DEFECTO: String = "verde"
const PROGRESION_FORZADA: String = ""          ## «nivel1», «todo»…: manda sobre el nombre del nivel (para probar)
## 22/11: SOLO PARA LAS PRUEBAS. {kit de la escena: kit que se usa en su lugar}. `escenario_base.cargar` pone {"demo_inicio": "pruebas"} para que los escenarios escritos con el
## kit de pruebas sigan como estaban. En el juego está siempre vacío.
static var sustituir_kit: Dictionary = {}
const PALETA_RUNAS: bool = true               ## paleta F1 de pruebas (rune_palette.gd), como en Blockout y TestJugabilidad; arranca oculta y F1 la muestra
## 8/10 (8.1c): amplificar, retardo, atracción y espejo quedan fuera del 3D (siguen en el 2D). R3 (17/10): `tamano` y `pilar` se retiran
## (cada eje tiene su glifo) y `levitacion` (ᛏ) vale SOLO como `altura`.

## DÓNDE golpeó el último hechizo (mundo) y a qué nivel; on_spell_hit no lleva posición. Vector3.INF = ninguna.
static var ultimo_impacto: Vector3 = Vector3.INF
static var ultimo_nivel: int = 0


## Casillas cuyo hielo no caduca (el nivel lo marca): Vector2i -> true.
static var hielo_permanente: Dictionary = {}

## --- Lo que Lanzador3D necesita saber del resto (lo pone Jugador3D.montar) ---
var mundo: Node3D = null
var fx: Vfx3D = null
var jugador: Node3D = null              ## Jugador3D
var tinta: Tinta = null                  ## la tinta del jugador (15/10). null = los hechizos no cuestan nada (pruebas y laboratorios)
var desplaza_mano: Vector3 = Vector3.ZERO   ## 24/10: mientras se dispara, de la casilla de origen a la mano (x, z); el proyectil nace ahí (`_salida_de_mano`)
var camara: Camera3D = null
var altura: int = 0                     ## nivel del hechizo que pregunta a una barrera (bloquea_proyectiles lo lee)

var capa_ui: CanvasLayer = null
var pausa: MenuPausa = null             ## el menú de pausa (Escape con nada abierto; gamefeel Pa)
var menu: MenuPestanas = null          ## el menú con pestañas (I Inventario, J Misiones): en 3D lo monta el lanzador, como el libro
var mochila: BolsaUI = null             ## (heredado) la bolsa antigua: ya no se monta, queda null (la sustituye `menu`)
var diario: DiarioMisiones = null       ## (heredado) el diario suelto: ya no se monta, queda null (vive dentro de `menu`)
var libro: Control = null
var _libro_lento: bool = false
## 5/12/2026 · ATRIL DE PRÉSTAMO (objetos/atril_prestamo_3d.gd). `prestamo_indice` = la página (0-2) que es la prestada (-1 = ninguna); `prestamo_permite` = los únicos sellos que se pueden
## lanzar mientras dura (vacío = todos). Los pone y los quita el atril; `_preparar_pagina` solo los lee.
var prestamo_indice: int = -1
var prestamo_permite: PackedStringArray = PackedStringArray()
var _barrera_activa: Burbuja = null
var _ts_libro: float = 1.0
var _aviso: Label = null
var _tw_aviso: Tween = null
const AVISO_BORDE: Color = Color(0, 0, 0, 0.9)    ## contorno de siempre del aviso
const AVISO_DURA: float = 1.4                     ## s que se queda el aviso antes de apagarse
## 7/12 (gamefeel tanda 2, 3.1): colores del aviso de un rechazo. Cada motivo se lee de un vistazo; la tinta va en azul (el del frasco), distinta de la recarga.
static var COLOR_AVISO_NO: Color = Color(1.0, 0.55, 0.45)         ## ## 7/12: rechazo genérico (ahora no, construcción, combinación, atril…)
static var COLOR_AVISO_RECARGA: Color = Color(1.0, 0.78, 0.4)     ## ## 7/12: página recargando (ámbar)
static var COLOR_AVISO_TINTA: Color = Color(0.5, 0.75, 1.0)       ## ## 7/12: sin tinta suficiente (azul tinta)
static var COLOR_BORDE_TINTA: Color = Color(0.03, 0.08, 0.25, 0.95)   ## ## 7/12: contorno del aviso de tinta
var _guia: Label = null

## --- Modo lanzar ---
var modo_lanzar: bool = false
var _preparado: Dictionary = {}
var _ms_modo: int = 0
var _fijado: bool = false
var _origen_fijo: Vector3 = Vector3.ZERO
var _origen_vivo: Vector3 = Vector3.ZERO
var _punto_vivo: Vector3 = Vector3.ZERO
var _marca_origen: MeshInstance3D = null
var _marca_flecha: MeshInstance3D = null
var _marca_alcance: MeshInstance3D = null
var _marca_radio_minimo: MeshInstance3D = null
var _prev_casillas: Array = []                 ## 8.8: una caja por casilla que ocupará el hechizo (previsualización al apuntar)
var _prev_color: Color = Color.WHITE
## 26/12/2026: al apuntar un hechizo con `en_punto`, todas las casillas al alcance marcadas en el suelo, valgan o no (presentacion/casillas_posicion_3d.gd). Solo dibujo.
## false = como antes (solo el anillo y la casilla apuntada).
static var CASILLAS_POSICION: bool = true
const CASILLAS_POSICION_3D = preload("res://presentacion/casillas_posicion_3d.gd")
var _marca_casillas: Node3D = null
## Preparación por función: solo dibujo, no cambia el cast point ni la física.
const PREVISION_CASTEO = preload("res://magia/prevision_casteo_3d.gd")
static var PREVISION_CASTEO_ACTIVA: bool = true
var _prevision_casteo: Node = null
var _apuntado: Apuntado3D = null              ## 28/10: el recorrido real, las retículas y el motivo de «no se puede» del indicador (vive lo que el modo de lanzar)
var t_mantener: float = 0.0                     ## C1: s reales que lleva pulsada la tecla de la página en el lanzamiento rápido (las pruebas lo leen)
var barreras_vivas: Array = []                  ## C4: [{linaje, pos, vivo (WeakRef)}], de la más antigua a la más reciente; se limpia de las que ya murieron al lanzar
var cursor_puesto: String = ""                 ## 28/10: el cursor de apuntar que está puesto («color|cruz»; vacío = el del sistema). Se cambia solo cuando cambia
var _vista_reaccion: PrevisionReaccion3D = null   ## A3: los rótulos, anillos y cuadros de la reacción prevista (vive lo que el modo de lanzar)
var _ts_antes: float = 1.0
## Gamefeel (28/10): la tecla de página pulsada cuando aún no se puede (rodando, golpeando) se guarda este rato y entra al poder.
const BUFFER_PULSACION: float = 0.15
var _buffer_pagina: int = -1
var _buffer_t: float = 0.0
var _buffer_soltada: bool = false
## 6/12 (auditoría de gamefeel, tanda 1): una página a la que le quedan ≤ BUFFER_RECARGA s de recarga también GUARDA la pulsación y entra al acabar (en las partidas, 30
## pulsaciones negadas con 0,35 s de mediana por recargar). 0 = se niega como antes. `_buffer_t0` es la ventana con que se guardó (para anotar la espera).
static var BUFFER_RECARGA: float = 0.35
var _buffer_t0: float = BUFFER_PULSACION
var _rapido: bool = false                      ## A1: el modo de apuntar actual es el de mantener 1/2/3 (no bloquea a la jugadora, se lanza al soltar la tecla)
## 10/12 · HAZ SOSTENIDO: el haz lanzado en rápido que aún se ve. {pagina, hechizo (copia base), datos, origen, dir, vivo (el primero), ventana (s que le quedan), activo (se está sosteniendo),
## estado (lo ya golpeado y cubierto, compartido con los pasos), pedido (largo pedido en casillas), largo (el que mide de verdad), t (s sostenidos), t_paso, coste_s (tinta/s), linaje}. Vacío = no hay.
var _haz_sost: Dictionary = {}
## 28/12/2026 · HAZ MANTENIDO (`Hechizo.HAZ_MANTENIDO`): índice de la página de chorro cuya tecla sigue SUJETA (−1 = ninguna). Se pone al pulsar y se quita al soltar, cancelar, morir o si el
## lanzamiento no sale. Con ella el chorro sale solo y, si sigue puesta cuando nace, se sostiene. `_tecla_vista`: la acción se ha visto pulsada (si luego no lo está y no llegó el evento de
## soltar, se suelta aquí: la guardia o la bolsa se lo quedan).
var _tecla_sujeta: int = -1
var _tecla_vista: bool = false
const DIBUJO_FINAL_MANTENIDO_S: float = 0.3     ## s que se ve el último dibujo al soltar (ya no calienta)
var _vivo_reciente: HechizoVivo = null          ## 10/12: el último HechizoVivo que creó `lanzar_hechizo` (lo recoge `_disparar` para el haz sostenido)
var _pagina_rapida: int = -1                   ## A1: índice de la página (0–2) cuya tecla se mantiene
## A1: «lanzamiento inteligente» (ajuste del jugador): pulsar 1/2/3 lanza al instante hacia el ratón, sin indicador. Vive con las demás opciones del jugador en `Estado`
## (`asistencia`, `trazo_recto`); aún no hay pantalla de ajustes ni guardado, así que se cambia desde la paleta F1 o por código. El día que haya menú de opciones, engancharlo ahí.
var lanzamiento_inteligente: bool:
	get:
		return Estado.i().lanzamiento_inteligente
	set(v):
		Estado.i().lanzamiento_inteligente = v

## Fichas temporales de una sala de prueba. Solo las consulta el lanzamiento rápido.
var fichas_combate: Array[Dictionary] = []
## Tope opcional para el agua física de un muro quieto, en casillas cúbicas.
var limite_agua_muro: float = INF

## --- Lo vivo ---
var _bloques: Array = []                ## tierra construida: {celda, niveles, nodos, resta, v2}
var _zonas_v2: Array = []               ## zonas V2 vivas (plasma, gas, campo): ZonaV2
var zonas_cruce: Array = []             ## 6/11 (B5): zonas SIN pulso que otro hechizo reconoce al cruzarlas (el charco del agua): ZonaV2. Aparte de `_zonas_v2` a propósito: el limo y las pruebas cuentan esas como zonas de pulso
var _solideces_v2: Array = []           ## SolidezV2 vivas: lo que bloquea proyectiles y aguanta golpes (propiedad `solidez`)
var _plataformas_tierra: Array[Dictionary] = []
var _piedra_tierra: PiedraTierra = null  ## 7/12/2026 (Pablo): la piedra escudo de la tierra sola (una sola LEVITANDO a la vez)
var _piedras_cayendo: Array[PiedraTierra] = []   ## las que ya no levitan (las sustituyó otra o se les acabó el tiempo) y siguen cayendo hasta romperse
var _suelos: Array = []                 ## ᛒ suelo (18/11): lo plantado en una casilla que sigue vivo (GlifoSuelo: placa de hielo, capas de escarcha y de tierra, trampas). El más antiguo se retira al pasar de GlifoSuelo.MAX_VIVOS
## 11/12/2026 (MS-360): 0,45 → 0,52, medio nivel (ALTO_NIVEL = 1,035): ahora que a +1 no se sube saltando, el escalón de suelo + tierra hace de peldaño
## (0 → 0,52 → 1,035, cada paso por debajo de `Jugador3D.TOLERANCIA_SUELO` = 0,55).
const ALTO_PLATAFORMA_TIERRA: float = 0.52
## Ronda 5 (Pablo, probando el tramo: «están un poco altas»): lo que sobresale la losa que pone el glifo SUELO (el tramo con flecha, la losa suelta y la tapa de poza: las que pasan `emerge_s`) sobre la cota del borde.
## La plataforma de tierra sola (el escalón) y el puente antiguo de barrera siguen con `ALTO_PLATAFORMA_TIERRA`. Una cota menor solo facilita andar (`Jugador3D.TOLERANCIA_SUELO` = 0,55 de escalón sin saltar).
const ALTO_LOSA_SUELO: float = 0.20
var _columnas: Array = []               ## alturas temporales de columnas: {celda, niveles, resta, nodo}
var _hielo: Dictionary = {}             ## Vector2i -> {agua}: casillas heladas por un hechizo, para soltar el vapor al acabar (SIN contador: C2, 3/11)
var _t_hielo: float = 0.0
var manifestaciones_vivas: int = 0

signal lanzado(elemento: String, forma: String, manifestaciones: int)
## 23/11 (sesión HECHIZOS): se acaba de crear un HechizoVivo (`lanzar_hechizo`). Lo escucha el PROTOTIPO de anidación del lab del libro rojo
## (`laboratorios/prototipo_anidado.gd`) para lanzar el segundo círculo cuando toca. Nadie más lo usa.
signal hechizo_vivo_creado(vivo: HechizoVivo)
## H6 (23/11): lo que lleva el hechizo que ACABA de salir (los nombres de sus glifos, como en la página: linea_x, altura…). Lo oye `PistaGlifo` para saber que la jugadora ya usó la runa nueva.
signal glifos_lanzados(glifos: Array)
signal modo_cambiado(activo: bool)
## Una casilla pasó a ser agua (o dejó de serlo) según la simulación. Para quien dependa de «es agua» y no pregunte cada vez.
signal agua_cambio(c: Vector2i, es_agua: bool)

## --- CONJURO (Fase 14.5 · A3, 16/10, Juego): del libro a la mano, y dispara ---
## Al SOLTAR el botón ya no sale el hechizo al instante: primero se «conjura» en tres tiempos (total ~0,45 s de anticipación):
##   1. RUNA   (~0,10 s)  la runa brilla en la página (el HUD de páginas la destella).
##   2. VOLUTA (~0,25 s)  una voluta del elemento (HiloLuz3D) viaja del libro a la mano del jugador.
##   3. FORMA  (~0,10 s)  en la mano se forma la bola del elemento, que crece hasta el disparo.
##   4. DISPARO           `_disparar`: sale el hechizo, con lo mismo que salía antes (receta, tinta y recarga ya cobradas al soltar).
## Por qué el coste y la recarga se cobran AL SOLTAR y no al disparar: si no, se podría lanzar dos veces en la ventana de 0,45 s.
## PARA QUE PABLO LO AFINE: todo está aquí, en `RETARDO_CONJURO` (segundos [runa, voluta, forma] por elemento), `conjuro_escala` (un
## multiplicador de todos: 0 = sin anticipación, 1 = lo previsto, 2 = el doble) y `conjuro_activo` (apagarlo vuelve al disparo
## instantáneo de antes). PlayLog anota cada conjuro (`conjuro`) con el retardo medido, para ver si molesta.
## Qué espera el Pipeline (VFX/pose): la señal `conjuro_fase(fase, elemento, posicion)` sale al empezar cada tiempo ("runa", "voluta",
## "forma", "disparo"); `posicion` es la de la mano (la del libro en "voluta" para el arranque). Lo que se ve hoy es un sustituto
## (hilo de luz y una esfera brillante) que ellos cambiarán por el VFX de verdad sin tocar los tiempos.
## 9/12 (cast fase A, concepto del cast de la jugadora): el camino SIN cast point baja a ~0,25 s de anticipación total (antes ~0,45 s).
const RETARDO_CONJURO: Dictionary = {
	"defecto": [0.06, 0.09, 0.10],
	"fuego": [0.06, 0.09, 0.10],
	"agua": [0.06, 0.10, 0.11],
	"viento": [0.05, 0.08, 0.08],
	"rayo": [0.04, 0.06, 0.06],      ## el rayo es instantáneo por naturaleza: la anticipación más corta
	"hielo": [0.06, 0.10, 0.11],
	"tierra": [0.08, 0.12, 0.15],    ## la tierra es lenta y pesada
}
## 9/12 (cast fase A): los tres tiempos REALES [runa, voluta, forma] del conjuro en curso (con cast point no son los de `tiempos_conjuro`: se reparten el tiempo del clip hasta
## el instante). `ConjuroVfx3D` los usa si no está vacío. Se vacía al disparar.
var tiempos_fase_actual: Array = []
var conjuro_activo: bool = true
var conjuro_escala: float = 1.0
## T-CP1: el cast point del lanzamiento en curso ({} = ninguno): id, origen (CastPoints), dir, origen_mundo, elemento. Lo borra cada `lanzar_ahora`.
var _cast_point: Dictionary = {}
var sonidos_fase: Array = []             ## [{fase, pedido, suena, elemento}] de cada sonido pedido a Sfx por fase (para las pruebas; ver `_sonar_fase_v2`)
var ultimo_castpoint: Dictionary = {}    ## la última medida al disparar con cast point (ver `_medir_cast_point`)
var ultimo_disparo: Dictionary = {}       ## el último hechizo que salió: {pagina, origen, dir} (donde nace y hacia dónde; lo leen las pruebas del lanzamiento rápido, A1)
var conjurando: bool = false             ## hay un conjuro en marcha (entre soltar y disparar)
## 6/12 (auditoría de gamefeel, tanda 1; decisión de Pablo del 6/12): la VOLTERETA cancela el conjuro antes de que salga el hechizo y DEVUELVE la tinta y la recarga
## (`cancelar_conjuro`, lo llama `Jugador3D._iniciar_voltereta`). `_conjuro_serie` invalida la corrutina del conjuro en marcha; `_conjuro_pago` es lo cobrado al soltar.
static var CANCELA_CONJURO: bool = true
var _conjuro_serie: int = 0
var _conjuro_pago: Dictionary = {}
## 22/10 (Pablo: «la bola de la carga es toda roja»): true cuando `ConjuroVfx3D` dibuja la forma en la mano; entonces no se pone la esfera lisa de
## prueba (`_forma_en_mano`), que desde que el proyectil mide la mitad (21/10) envolvía la bola de fuego y la del agua y las tapaba de un solo color.
var forma_externa: bool = false
var _t_conjuro: float = 0.0              ## segundos DE JUEGO (con time_scale y pausa) desde que se soltó: es lo que se anota como retardo
var _page_hud: Control = null
## HC4: un hechizo pide un efecto visual por su NOMBRE (acción `vfx`, `estela` y `efecto_impacto`). Lo resuelve el Pipeline (VfxEstado3D / Vfx3D): mientras nadie escuche, no se ve nada.
signal vfx_hechizo(nombre: String, posicion: Vector3, elemento: String)
signal conjuro_fase(fase: String, elemento: String, posicion: Vector3)
var conjuro_actual: Dictionary = {}     ## A1: {hechizo: Hechizo, carga: float} del conjuro en curso (se rellena en `lanzar_ahora`; solo lo lee el VFX)
## Receta V2: sale UNA vez por hechizo, antes de materializarlo. Para el VFX del Pipeline: un dibujo por ESTADO escalado a (x, y, z).
## `g` = {x, y, z (semiejes en casillas), celdas: Array[Vector2i], niveles: int}; `props` = lo de `Hechizo.geo()["props"]` (viaja, solidez…).
signal hechizo_v2(estado: String, elemento: String, g: Dictionary, origen: Vector3, dir: Vector3, props: Dictionary)
## 6/11 (entrada 422): un bloque de tierra de la casilla se deshace (caducó, o lo echó el tope FIFO). Solo para el dibujo: el TierraToy que lo representa se hunde en ese momento.
signal tierra_deshecha(celda: Vector2i)
signal plataforma_tierra_lanzada


## =====================================================================================================
##  Configuración y utilidades de casilla (estáticas: las usan también Jugador3D y Combate3D)
## =====================================================================================================

static func configurar(p_mundo: Node3D) -> void:
	Terreno3D.configurar(p_mundo)
	Terreno3D.al_solidificar = soltar_presos
	ReaccionesAgua3D.efecto = _efecto_mundo
	ReaccionesSuelo3D.clasificar = _clase_de_casilla
	ReaccionesSuelo3D.prever_hierba = _prever_hierba
	ReaccionesSuelo3D.reiniciar()
	mundo_s = p_mundo                    # espejo M1
	agua_sim = null                      # espejo M1


## De qué clase es una casilla para el ESTADO del suelo (ReaccionesSuelo3D): las mismas tres ramas que `PruebaTest2._al_impactar` (agua, hierba,
## suelo no bloqueado), preguntándoselas a la maqueta para que las dos cosas decidan igual. «» = no recibe nada (bloqueada, o la maqueta está
## precalentando shaders: entonces `_al_impactar` tampoco marca el suelo). Sin esos métodos (una maqueta de mentira en una prueba) tampoco recibe nada.
static func _clase_de_casilla(c: Vector2i) -> String:
	var m: Node3D = mundo_s
	if m == null or not is_instance_valid(m) or not m.has_method("_es_agua") or not m.has_method("_es_hierba"):
		return ""
	if bool(m.get("_precalentando")):
		return ""
	if bool(m.call("_es_agua", m.call("_letra", c))):
		return "agua"
	if bool(m.call("_es_hierba", c)):
		return "hierba"
	var bl: Variant = m.get("_bloqueadas")
	if bl is Dictionary and (bl as Dictionary).has(c):
		return ""
	return "suelo"


## 28/10 · A2: lo que ese elemento le haría a la hierba de `c`, preguntándoselo a la maqueta (que es quien tiene el autómata). «» si no hay maqueta o no sabe.
static func _prever_hierba(elemento: String, c: Vector2i) -> String:
	var m: Node3D = mundo_s
	if m == null or not is_instance_valid(m) or not m.has_method("prever_hierba"):
		return ""
	return String(m.call("prever_hierba", elemento, c))


## --- Hechizos sobre el agua (Fase 11.4, 12/10) ---
## M3 (13/10): la lógica vive en ReaccionesAgua3D (mundo/), que recibe una AccionElemental. Aquí queda el reenvío y UN solo sitio
## con lo que no es del mundo (`_efecto_mundo`: vapor, avisar al render del hielo, atrapar, poner al día lo helado).
static func hechizo_sobre_agua(elemento: String, punto: Vector3) -> void:
	ReaccionesAgua3D.aplicar(AccionElemental.nueva(elemento, punto))    ## REENVÍO M3


## Lo que el mundo pide a la magia y a la presentación cuando el agua cambia. Lo recibe ReaccionesAgua3D.efecto (ver su cabecera).
static func _efecto_mundo(nombre: String, punto: Vector3, radio: float, segundos: float) -> void:
	match nombre:
		"vapor", "hielo_desde":
			# El dibujo no es del Juego: se avisa por la fachada y la maqueta (Pipeline) decide qué pintar (entrada 43 del diario).
			if Mundo3D.actual != null:
				Mundo3D.actual.avisar_impacto(punto, nombre, radio)
		"hielo_formado":
			atrapar(punto, radio, segundos)
		"hielo_cambios":
			procesar_cambios_hielo()


## Pone al día lo que depende del hielo de la simulación: `_helada` de la maqueta (la usan es_agua, y_pies, pisable, el rayo, el
## dibujo antiguo…) y lo que estaba preso. Se llama tras cada hechizo y cada fotograma (el hielo también se suelta solo al acabar
## su tiempo).
static func procesar_cambios_hielo() -> void:
	if Terreno3D.agua_sim == null or Terreno3D.mundo_s == null:
		return
	for cb in Terreno3D.agua_sim.cambios_hielo():
		_hielo_cambio(cb["c"] as Vector2i, bool(cb["helada"]))


static func _hielo_cambio(c: Vector2i, helada: bool) -> void:
	Terreno3D.poner_helada(c, helada)
	if helada:
		if Terreno3D.mundo_s.has_method("_liberar"):
			Terreno3D.mundo_s.call("_liberar", c)              # como hace la maqueta al helar: a pie se puede pisar
	else:
		if letra_de(c) == "~":
			bloquear_celda(c)                        # vuelve a ser agua: a pie no se pisa (se nada desde la orilla)
		# ajustes VFX: la placa de hielo se rompe. Se avisa por la fachada y VfxElemento3D (lo comparten la maqueta y el lab) dibuja VfxHielo.placa_rota.
		if Mundo3D.actual != null and is_instance_valid(Mundo3D.actual):
			Mundo3D.actual.avisar_impacto(Terreno3D.centro_de(c, Terreno3D.superficie_agua(c)), "hielo_roto", Terreno3D.casilla)
		# (El canal «helado» del suelo lo apaga la maqueta al oír casilla_cambio «hielo»: ya no se le llama por reflexión.)
		soltar_presos(c)


## Atrapa lo que esté dentro del hielo recién hecho: los troncos (Flotador3D se congela hasta que el hielo se suelta) y los goblins
## (su estado «congelado» durante `segundos`). «Dentro» = su posición cae sobre un trocito helado. El jugador NO queda preso:
## Jugador3D sale del nado solo y se sube a la cara del hielo.
const AVISO_HIELO: float = 0.15        ## fracción de tiempo que le queda al hielo para que la costra abra grietas
static var _presos: Array = []         ## goblins presos en hielo ahora mismo (para avisarles y soltarles la costra)


static func atrapar(punto: Vector3, radio: float, segundos: float) -> void:
	if Terreno3D.agua_sim == null:
		return
	var arbol: SceneTree = Engine.get_main_loop() as SceneTree
	if arbol == null:
		return
	for f in arbol.get_nodes_in_group("flotador"):
		if is_instance_valid(f) and _dentro_del_hielo((f as Node3D).global_position, punto, radio):
			f.call("congelar")
	for g in arbol.get_nodes_in_group("combate3d"):
		if is_instance_valid(g) and g.get("inmune_hielo") != true and _dentro_del_hielo((g as Node3D).global_position, punto, radio):   # E3: el gólem de piedra no queda preso
			g.set("congelado", maxf(float(g.get("congelado")), segundos))
			g.set_meta("preso_hielo", true)
			if not _presos.has(g):
				_presos.append(g)
			if not g.has_meta("costra_hielo"):
				# La costra (Pipeline) se pone sobre el modelo del goblin; si no tiene `pj`, sobre el propio nodo.
				var modelo: Variant = g.get("pj")
				var raiz_m: Node = modelo as Node if modelo != null else g
				var costra := CostraHielo3D.new()
				raiz_m.add_child(costra)
				g.set_meta("costra_hielo", costra)


static func _dentro_del_hielo(p: Vector3, centro: Vector3, radio: float) -> bool:
	var d := Vector2(p.x - centro.x, p.z - centro.z)
	return d.length() <= radio + 0.5 * Terreno3D.casilla and Terreno3D.agua_sim.hielo_en(p) > -INF


## El hielo de la casilla se ha soltado: los goblins que estaban presos en ella quedan libres.
static func soltar_presos(c: Vector2i) -> void:
	var arbol: SceneTree = Engine.get_main_loop() as SceneTree
	if arbol == null:
		return
	for g in arbol.get_nodes_in_group("combate3d"):
		if is_instance_valid(g) and g.has_meta("preso_hielo") and celda_de((g as Node3D).global_position) == c:
			_soltar_preso(g)


## Libera a un goblin preso: acaba su «congelado», quita la marca y la costra se deshace (derretir) en vez de desaparecer de golpe.
static func _soltar_preso(g: Node) -> void:
	g.set("congelado", 0.0)
	if g.has_meta("preso_hielo"):
		g.remove_meta("preso_hielo")
	if g.has_meta("costra_hielo"):
		var costra: Variant = g.get_meta("costra_hielo")
		if is_instance_valid(costra):
			(costra as CostraHielo3D).derretir()
		g.remove_meta("costra_hielo")
	_presos.erase(g)


## Cada fotograma: a los presos a los que les queda menos del 15 % de hielo se les abren las grietas (aviso); a los que ya no
## están sobre hielo, o cuyo «congelado» ha acabado por su cuenta, se les quita la costra.
static func vigilar_presos() -> void:
	if _presos.is_empty():
		return
	for g in _presos.duplicate():
		if not is_instance_valid(g):
			_presos.erase(g)
			continue
		var f: float = -1.0
		if Terreno3D.agua_sim != null:
			f = Terreno3D.agua_sim.fraccion_hielo_en((g as Node3D).global_position)
		if f < 0.0 or float(g.get("congelado")) <= 0.0:
			_soltar_preso(g)
			continue
		var costra: Variant = g.get_meta("costra_hielo") if g.has_meta("costra_hielo") else null
		if costra != null and is_instance_valid(costra):
			(costra as CostraHielo3D).aviso(f < AVISO_HIELO)


## Un chorro de agua es un MANANTIAL mientras dura (ver ReaccionesAgua3D.abrir_caudal).
static func abrir_caudal(c: Vector2i, caudal: float, dura: float) -> void:
	ReaccionesAgua3D.abrir_caudal(c, caudal, dura)    ## REENVÍO M3


## =====================================================================================================
##  REENVÍOS M1 (13/10): el terreno ya vive en Terreno3D (mundo/terreno_3d.gd). Estas funciones solo reenvían, para que
##  nada se rompa mientras los demás archivos pasan a llamar a Terreno3D directamente. Cuando nadie las use, se borran.
## =====================================================================================================
## Espejos: SOLO los leen (por Script.get o directamente) archivos que no son del Juego (prueba_test2.gd). El dueño real es
## Terreno3D; configurar() y montar_agua_sim() los mantienen al día. No escribir aquí desde fuera.
static var mundo_s: Node3D = null                 ## ESPEJO M1 de Terreno3D.mundo_s
static var agua_sim: AguaSim3D = null             ## ESPEJO M1 de Terreno3D.agua_sim
const LECHO_AGUA: float = Terreno3D.LECHO_AGUA    ## REENVÍO M1
const FONDO_CANAL: float = Terreno3D.FONDO_CANAL  ## REENVÍO M1

static func bloqueada(c: Vector2i) -> bool:
	return Terreno3D.bloqueada(c)    ## REENVÍO M1

static func bloquear_celda(c: Vector2i) -> void:
	Terreno3D.bloquear_celda(c)    ## REENVÍO M1

static func bloquear_celda_completa(c: Vector2i) -> void:
	Terreno3D.bloquear_celda_completa(c)    ## REENVÍO M1

static func liberar_celda(c: Vector2i) -> void:
	Terreno3D.liberar_celda(c)    ## REENVÍO M1

static func activar_fuente_nodos(p_mundo: Node3D) -> int:
	return Terreno3D.activar_fuente_nodos(p_mundo)    ## REENVÍO M1

static func activar_fuente_casillas() -> void:
	Terreno3D.activar_fuente_casillas()    ## REENVÍO M1

static func sobre_hielo(p: Vector3) -> bool:
	return Terreno3D.sobre_hielo(p)    ## REENVÍO M1

static func cubre_hielo(c: Vector2i) -> bool:
	return Terreno3D.cubre_hielo(c)    ## REENVÍO M1

static func celda_de(p: Vector3) -> Vector2i:
	return Terreno3D.celda_de(p)    ## REENVÍO M1

static func centro_de(c: Vector2i, y: float = 0.0) -> Vector3:
	return Terreno3D.centro_de(c, y)    ## REENVÍO M1

static func en_mapa(c: Vector2i) -> bool:
	return Terreno3D.en_mapa(c)    ## REENVÍO M1

static func letra_de(c: Vector2i) -> String:
	return Terreno3D.letra_de(c)    ## REENVÍO M1

static func es_agua(c: Vector2i) -> bool:
	return Terreno3D.es_agua(c)    ## REENVÍO M1

static func es_cauce_seco(c: Vector2i) -> bool:
	return Terreno3D.es_cauce_seco(c)    ## REENVÍO M1

static func es_canal_ruinas(c: Vector2i) -> bool:
	return Terreno3D.es_canal_ruinas(c)    ## REENVÍO M1

static func lados_de_canal(c: Vector2i) -> Array:
	return Terreno3D.lados_de_canal(c)    ## REENVÍO M1

static func altura_en(c: Vector2i) -> int:
	return Terreno3D.altura_en(c)    ## REENVÍO M1

static func fijar_altura(c: Vector2i, niveles: int) -> void:
	Terreno3D.fijar_altura(c, niveles)    ## REENVÍO M1

static func y_pies(c: Vector2i) -> float:
	return Terreno3D.y_pies(c)    ## REENVÍO M1

static func celda_solida(c: Vector2i, nivel: int) -> bool:
	return Terreno3D.celda_solida(c, nivel)    ## REENVÍO M1

static func calcular_huellas(p_mundo: Node3D) -> int:
	return Terreno3D.calcular_huellas(p_mundo)    ## REENVÍO M1

static func es_parcial(c: Vector2i) -> bool:
	return Terreno3D.es_parcial(c)    ## REENVÍO M1

static func choca_huella(c: Vector2i, p: Vector3) -> bool:
	return Terreno3D.choca_huella(c, p)    ## REENVÍO M1

static func pisable(c: Vector2i, nivel: int, sube: bool, max_nivel: int, nada: bool, ignora_bloqueo: bool = false) -> bool:
	return Terreno3D.pisable(c, nivel, sube, max_nivel, nada, ignora_bloqueo)    ## REENVÍO M1

static func linea_libre(a: Vector3, b: Vector3) -> bool:
	return Terreno3D.linea_libre(a, b)    ## REENVÍO M1


## 8/12/2026 (Pablo: «con posición el agua nace al otro lado de un muro bajo»): cuántas casillas BLOQUEADAS seguidas, a nivel del suelo, puede cruzar la línea de la POSICIÓN (un tabique o muro bajo de grosor 1).
## Un muro más grueso o un bloque alto (altura mayor que la de quien mira) sigue tapando el punto. 0 = como antes (cualquier casilla bloqueada tapa).
const MURO_BAJO_MAX_CAS: int = 1


## Como `Terreno3D.linea_libre`, pero el glifo Posición «lanza por encima» de un muro bajo: tolera hasta `MURO_BAJO_MAX_CAS` casillas bloqueadas seguidas a nivel del suelo. La vista de los enemigos NO cambia
## (sigue siendo `Terreno3D.linea_libre`): solo es la regla del punto señalado con posición. El resto de reglas son las de siempre: salir del mapa, una casilla más alta que quien mira o hielo la cortan.
static func linea_libre_posicion(a: Vector3, b: Vector3) -> bool:
	if Terreno3D.linea_libre(a, b):
		return true
	var d: Vector3 = b - a
	d.y = 0.0
	var largo: float = d.length()
	var paso: float = Terreno3D.casilla * 0.25
	var u: Vector3 = d / largo
	var previa: Vector2i = Terreno3D.celda_de(a)
	var nivel_vista: int = maxi(Terreno3D.altura_en(previa), Terreno3D.altura_en(Terreno3D.celda_de(b)))
	var racha: int = 0
	var rec: float = paso
	while rec < largo:
		var c: Vector2i = Terreno3D.celda_de(a + u * rec)
		if c != previa:
			if not Terreno3D.en_mapa(c) or Terreno3D.altura_en(c) > nivel_vista or Terreno3D.cubre_hielo(c):
				return false
			if Terreno3D.letra_de(c) != "~" and Terreno3D.bloqueada(c):
				racha += 1
				if racha > MURO_BAJO_MAX_CAS:
					return false
			else:
				racha = 0
			previa = c
		rec += paso
	return true


static func montar_agua_sim(sub: int = 3) -> AguaSim3D:    ## REENVÍO M1 (y refresca el espejo agua_sim)
	agua_sim = Terreno3D.montar_agua_sim(sub)
	return agua_sim

## --- Agua con física (Fase 11.3, 12/10) ---
## Si es false, todo sigue como antes (el agua es la letra «~»). Se puede apagar sin tocar nada más.
static var agua_con_fisica: bool = true
## Agua echada por un hechizo (11.4), en u³. Un impacto de agua es un charco; cada casilla marcada por un muro o un corro, otro.
## 12/10 (Pablo): un 80 % menos (1,2 → 0,24): el agua convocada debe ser sutil; ya se escalará en hechizos grandes.
const VOL_AGUA_IMPACTO: float = ReaccionesAgua3D.VOL_AGUA_IMPACTO    ## REENVÍO M3
## Lo que se evapora por un impacto de fuego (u³): un charco desaparece, un río apenas nota un bocado.
## (Un 80 % menos, como el agua que se echa: 1,5 → 0,3.)
const VOL_EVAPORA: float = ReaccionesAgua3D.VOL_EVAPORA    ## REENVÍO M3
## --- Hielo de verdad (11.13) ---
## Radio (en casillas) del círculo que hiela o funde un impacto. 0,6 casillas = una casilla casi entera, pero sigue la forma del agua.
const RADIO_HIELO: float = ReaccionesAgua3D.RADIO_HIELO    ## REENVÍO M3


## Nombre de elemento (el de Vfx3D) de una runa.
static func elemento_de(rune: RuneData) -> String:
	return Objetos.elemento_de(rune)


## =====================================================================================================
##  Arranque
## =====================================================================================================

func _ready() -> void:
	super._ready()
	process_mode = Node.PROCESS_MODE_ALWAYS      # para deshacer la pausa del libro (5.2)
	add_to_group("player")      # el libro busca ahí un nodo 2D desde el que sonar (Sfx)
	Repertoire.aim_with_mouse = true
	aplicar_progresion(progresion_de(mundo))
	cargar_paginas()      # Grimorio._ready ya las leyó, pero ANTES de la progresión: con otro libro los huecos no coincidían
	if agua_con_fisica and mundo != null:
		montar_agua_sim()
	_precalentar_apuntado.call_deferred()


## 18/12/2026 (tirón al apuntar, medir_apuntar_desglose.gd): la PRIMERA vez que se apunta en un nivel, `_crear_marcadores` costaba ~80 ms (Apuntado3D, la
## previsión de reacciones, los discos y la imagen del cursor estrenándose). Se estrenan aquí, mientras carga el nivel: se crean y se quitan en el mismo
## fotograma, sin llegar a verse ni a tocar el cursor (`_poner_cursor` no se llama). Tampoco deja nada en el registro de partida.
func _precalentar_apuntado() -> void:
	if mundo == null or not is_instance_valid(mundo) or not mundo.is_inside_tree() or modo_lanzar or not PRECALENTAR_APUNTADO:
		return
	var prep: Dictionary = _preparado
	var cursor_antes: String = cursor_puesto
	_preparado = {}
	var clave_cursor: String = "%s|%s" % [Apuntado3D.color_de("", Color.WHITE).to_html(), false]
	cursor_puesto = clave_cursor                  # que `_crear_marcadores` no cambie el cursor
	_crear_marcadores(Color.WHITE)
	if cursor_puesto != clave_cursor and cursor_antes == "" and DisplayServer.get_name() != "headless":
		Input.set_custom_mouse_cursor(null)       # (si aun así lo cambió, se devuelve el del sistema)
	cursor_puesto = cursor_antes
	Sensacion3D.toro_carga()
	CASILLAS_POSICION_3D.sombreador()
	for m in [_marca_origen, _marca_flecha, _marca_alcance, _marca_radio_minimo, _apuntado, _vista_reaccion]:
		if m != null and is_instance_valid(m):
			(m as Node3D).visible = false
			(m as Node).queue_free()
	_marca_origen = null
	_marca_flecha = null
	_marca_alcance = null
	_marca_radio_minimo = null
	_apuntado = null
	_vista_reaccion = null
	_preparado = prep

## Interruptor del precalentado (las pruebas que cuentan nodos del mundo pueden apagarlo).
static var PRECALENTAR_APUNTADO: bool = true


## Qué progresión toca (11.15): PROGRESION_FORZADA si no está vacía; si no, el `kit` del mundo (si lo tiene y no está vacío); si no,
## el nombre del nivel como hasta ahora; y «todo» si no hay mundo. El kit existe para que un mismo nivel (el Bosque) pueda
## montarse con otro repertorio sin cambiar su nombre ni su progresión de juego.
## 16/12/2026 (Pablo: «un solo lote que crezca a lo largo de la ruta»): un nivel de la ruta de la demo (`Niveles.RUTA_DEMO`) no usa el `kit` de su escena sino
## `PREFIJO_RUTA + <nivel>`, que es lo que da `Niveles.hechizos_ruta`. Las pruebas que sustituyen el kit de la escena (`sustituir_kit`) siguen mandando.
const PREFIJO_RUTA: String = "ruta_demo:"
## El primer libro admitía 6 glifos (27/10), cuando la línea era UN glifo; desde el 10/12 son dos (haz y muro) y la ruta suma 7 (flecha, haz, muro, raido, suelo,
## rebote, buscar). Con 6, `buscar` no entraba y el puzle del farol de BosqueProto02 se quedaba sin él. 17/12 (Pablo: «No hay problema entre los distintos glifos
## que hay y los huecos disponibles»): capacidad 4 sellos y 7 glifos, ya no provisional.
## 22/12/2026 (Pablo: «los glifos conocidos no tienen tope: Carga entra sin quitar otro»): 0 = sin tope de glifos conocidos (el 7 de antes echaba a Carga). Lo que sigue
## acotado es lo que lleva UN hechizo: `Hechizo.MAX_GLIFOS` (6) y los huecos de la página (`max_sigils_per_page`, que `Grimorio.add_sigil` respeta).
const CAPACIDAD_RUTA_DEMO: Array = [4, 0]
## 17/12/2026 (Pablo, kit del Bosque 01): la ruta empieza con 2 huecos de glifo por página y cada engarce abre uno más (el elemental de la cueva da el primero:
## `jefe_da` del lote de la cueva). Fuera de la ruta sigue la regla del 10/11 (los engarces fijan el total: máx(base, 1 + engarces)); ver `Mejoras._fijar_huecos`.
const HUECOS_RUTA_DEMO: int = 2

static func progresion_de(p_mundo: Node) -> String:
	if PROGRESION_FORZADA != "":
		return PROGRESION_FORZADA
	if p_mundo != null:
		var kit: Variant = p_mundo.get("kit")
		var nivel_r: Variant = p_mundo.get("nivel")
		var sustituido: bool = kit != null and sustituir_kit.has(String(kit))
		if not sustituido and nivel_r != null and Niveles.en_ruta(String(nivel_r)):
			return PREFIJO_RUTA + String(nivel_r)
		if not sustituido and nivel_r != null and Niveles.KIT_COMO_RUTA.has(String(nivel_r)):
			return PREFIJO_RUTA + String(Niveles.KIT_COMO_RUTA[String(nivel_r)])      # 17/12: la cueva prototipo se juega con el kit de la cueva de la ruta
		if kit != null and String(kit) != "":
			return String(sustituir_kit.get(String(kit), String(kit)))
		var nivel: Variant = p_mundo.get("nivel")
		if nivel != null:
			return String(nivel)
	return "todo"


## Los glifos con los que ARRANCA un kit, ya sin los que la demo no entrega (barrera y altura en los kits de demo, mientras `Repertoire.DEMO_SIN_BARRERA_NI_ALTURA`). Lo usan `aplicar_progresion` y el
## generador de mapas (para saber qué puzles se pueden resolver con ese kit). Un kit desconocido vale «todo».
static func glifos_del_kit(nombre_kit: String) -> Array:
	if nombre_kit.begins_with(PREFIJO_RUTA):
		return Repertoire.glifos_de_kit("demo", (progresion(nombre_kit)["glifos"] as Array).duplicate())
	var clave: String = nombre_kit if PROGRESIONES.has(nombre_kit) else (nombre_kit.to_lower() if PROGRESIONES.has(nombre_kit.to_lower()) else "todo")
	return Repertoire.glifos_de_kit(clave, (PROGRESIONES[clave]["glifos"] as Array).duplicate())


## La progresión de un nombre: la de la tabla, o la de un nivel de la ruta (`PREFIJO_RUTA`), que es el kit «demo» (libro verde, páginas y capacidad) con los
## sellos y glifos de `Niveles.hechizos_ruta`. Un nombre desconocido da «todo».
static func progresion(nombre: String) -> Dictionary:
	if nombre.begins_with(PREFIJO_RUTA):
		var p: Dictionary = (PROGRESIONES["demo"] as Dictionary).duplicate(true)
		var h: Dictionary = Niveles.hechizos_ruta(nombre.trim_prefix(PREFIJO_RUTA))
		if not h.is_empty():
			p["sellos"] = h["sellos"]
			p["glifos"] = h["glifos"]
		p["capacidad"] = CAPACIDAD_RUTA_DEMO
		p["glifos_por_pagina"] = HUECOS_RUTA_DEMO
		return p
	var clave: String = nombre if PROGRESIONES.has(nombre) else (nombre.to_lower() if PROGRESIONES.has(nombre.to_lower()) else "todo")
	return PROGRESIONES[clave]


## Fija el repertorio (qué sellos y glifos se enseñan y se pueden usar), cuántas páginas hay y cuántos glifos caben en una.
## Devuelve el nombre de la progresión que se aplicó. Un nombre desconocido aplica «todo».
static func aplicar_progresion(nombre: String) -> String:
	# El nombre del nivel llega como lo escribe la escena («Bosque»); las progresiones van en minúsculas.
	var ruta: bool = nombre.begins_with(PREFIJO_RUTA)
	var clave: String = nombre if ruta or PROGRESIONES.has(nombre) else (nombre.to_lower() if PROGRESIONES.has(nombre.to_lower()) else "todo")
	var p: Dictionary = progresion(clave)
	Repertoire.max_pages = int(p["paginas"])
	# El acceso directo y una partida sin el cofre del Xigantón deben poder hacer el muro triple.
	# Es un mínimo del nivel, no otra mejora. El primer engarce de la cueva cubre ese mismo hueco.
	Mejoras.minimo_huecos_ruta = 3 if ruta and nombre.trim_prefix(PREFIJO_RUTA) in ["Bosque01Prototipo01", "BosqueProto02", "BosqueCabana", "PuestoLeonardo", "CuevaCanouro", "MonteSumicio", "Ruinas_01", "GondCasas", "GondPrision", "GondTorre", "GondLadera", "GondTerrazas", "TransitoPantano"] else 0
	Repertoire.engarce_suma = ruta           # 17/12: en la ruta cada engarce suma un hueco a la base (HUECOS_RUTA_DEMO)
	# El libro avanzado se gana jugando (cofre → `Repertoire.cambiar_libro`): si ya se tiene, el nivel no lo pisa con su
	# lámina ni con sus huecos base. Sin esto, una partida cargada con el avanzado volvía al «bosque» al montar el nivel.
	if not Repertoire.libro_conseguido:
		Repertoire.max_sigils_per_page = int(p["glifos_por_pagina"])
		Repertoire.libro = String(p.get("libro", ""))
		if ruta:
			# 17/12: la base nueva (2) no debe dejar fuera los engarces ya ganados (el del elemental): se vuelven a sumar, como en `Repertoire.cambiar_libro`.
			Mejoras._libro_puesto["max_sigils_per_page"] = -1
			Mejoras._libro_sumado["max_sigils_per_page"] = 0
			Mejoras.aplicar_todas(null, false)
	var cap: Array = p.get("capacidad", [0, 0])
	Repertoire.fijar_capacidad(int(cap[0]), int(cap[1]))
	Equipo3D.nivel_grimorio = clampi(int(p.get("grimorio", GRIMORIO_POR_DEFECTO)), 1, 3)      # 30/11: el libro (el del cinto y la lámina del libro abierto) es el del kit; el modelo ya montado lo refresca `Jugador3D.montar`
	# 10/12/2026 (Pablo: «siempre usa el libro más reciente, en este caso el verde»): un kit que no dice `libro_ui` lleva el más reciente (LIBRO_UI_POR_DEFECTO).
	libro_ui_del_kit = String(p.get("libro_ui", LIBRO_UI_POR_DEFECTO))
	Repertoire.kit_de_demo = ruta or Repertoire.KITS_DE_DEMO.has(clave)         # 28/11: en los kits de demo `Repertoire.unlock_sigil` no entrega barrera ni altura (interruptor `DEMO_SIN_BARRERA_NI_ALTURA`); 16/12: la ruta también
	Repertoire.set_active(PackedStringArray(p["sellos"]), PackedStringArray(glifos_del_kit(clave)))
	return clave


## No se puede elegir una página que aún no tienes.
func select_page(indice: int) -> void:
	if indice >= Repertoire.pages_available(PAGES):
		return
	super.select_page(indice)


## El libro y las pestañas de página, en una capa propia. Lo llama Jugador3D.montar() tras poner `mundo`.
func construir_interfaz() -> void:
	capa_ui = CanvasLayer.new()
	capa_ui.layer = 10
	capa_ui.name = "InterfazLanzador"
	add_child(capa_ui)

	var paginas := Control.new()
	paginas.set_script(load("res://presentacion/ui/page_hud.gd"))
	_page_hud = paginas
	capa_ui.add_child(paginas)
	paginas.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	# La paleta de pruebas (F1 la esconde): glifos y elementos con un clic, sin dibujar. En 3D no estaba montada; la usan
	# las pruebas de la Fase 8 mientras Pablo no tenga todos los gestos grabados (8.3).
	if PALETA_RUNAS:
		var paleta := PanelContainer.new()
		paleta.set_script(load("res://presentacion/ui/rune_palette.gd"))
		paleta.visible = false      # arranca OCULTA (no tapa los niveles con el kit real); F1 la muestra
		capa_ui.add_child(paleta)

	# 24/10: el MENÚ CON PESTAÑAS (I = Inventario, J = Misiones) sustituye a la mochila-bolsa (`BolsaUI`, ya no se monta) y al diario suelto (`DiarioMisiones`,
	# del que el menú reutiliza la lista y la ficha). Pausa el árbol; el lanzador es ALWAYS. La línea de la misión seguida sigue en el HUD.
	menu = MenuPestanas.new()
	capa_ui.add_child(menu)
	# 1/11 (gamefeel Pa): el menú de pausa (Escape con nada abierto). Detrás del menú con pestañas para que, con la mochila abierta, Escape la cierre a ella.
	pausa = MenuPausa.new()
	capa_ui.add_child(pausa)
	capa_ui.add_child(MisionHud.new())
	capa_ui.add_child(MarcadorMision.new())      # tercera tanda C1: la flecha dorada al borde hacia el objetivo de la misión seguida
	capa_ui.add_child(IconoGuardado.new())      # tercera tanda A2: el círculo que gira al autoguardar

	libro = Control.new()
	libro.process_mode = Node.PROCESS_MODE_ALWAYS
	libro.mouse_filter = Control.MOUSE_FILTER_IGNORE
	libro.set_script(load("res://presentacion/ui/spellbook.gd"))
	capa_ui.add_child(libro)
	libro.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	# 30/11: en los kits con `libro_ui` (los de demo) el libro que se abre con la tecla del libro es el NUEVO (`LibroRojo`), en su propia capa por encima de todo. El de siempre
	# queda montado (`libro`: mucho código y pruebas lo usan) pero `spellbook.gd` se aparta mientras exista este (`tiene_libro_nuevo`). El lab del libro rojo lo monta él mismo (L).
	if libro_ui_del_kit != "":
		var capa_libro := CanvasLayer.new()
		capa_libro.name = "CapaLibroNuevo"
		capa_libro.layer = 20
		capa_libro.process_mode = Node.PROCESS_MODE_ALWAYS
		add_child(capa_libro)
		libro_rojo = LibroRojo.new()
		libro_rojo.name = "LibroRojo"
		libro_rojo.estilo = libro_ui_del_kit
		libro_rojo.modo_demo = Repertoire.kit_de_demo
		libro_rojo.accion_abrir = "libro"
		capa_libro.add_child(libro_rojo)

	_aviso = Label.new()
	_aviso.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_aviso.add_theme_font_size_override("font_size", 24)
	_aviso.add_theme_color_override("font_outline_color", AVISO_BORDE)
	_aviso.add_theme_constant_override("outline_size", 6)
	_aviso.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_aviso.modulate.a = 0.0
	capa_ui.add_child(_aviso)
	_aviso.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	_aviso.offset_top = 90.0
	_aviso.offset_bottom = 130.0

	_guia = Label.new()
	_guia.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_guia.add_theme_font_size_override("font_size", 18)
	_guia.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	_guia.add_theme_constant_override("outline_size", 5)
	_guia.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_guia.visible = false
	capa_ui.add_child(_guia)
	_guia.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	_guia.offset_top = -152.0                  # 22/12: por encima de los nombres de las páginas, que ocupan hasta dos líneas
	_guia.offset_bottom = -122.0
	_guia.offset_left = -420.0
	_guia.offset_right = 420.0


## Aviso en pantalla (se apaga solo). Lo usan también Jugador3D y Combate3D.
## `borde`: color del contorno del texto (el de la calidad al coger un material: AvisoObjeto). `duracion`: segundos que se queda antes de apagarse.
func avisar(texto: String, color: Color = Color(1, 0.9, 0.6), borde: Color = AVISO_BORDE, duracion: float = AVISO_DURA) -> void:
	if _aviso == null:
		return
	_aviso.text = texto
	AvisoObjeto.estilo_comun(_aviso)          # respaldo oscuro suave; el de calidad lo pone AvisoObjeto.mostrar_texto después de este aviso
	_aviso.add_theme_color_override("font_color", color)
	_aviso.add_theme_color_override("font_outline_color", borde)
	_aviso.modulate.a = 1.0
	if _tw_aviso != null and _tw_aviso.is_valid():
		_tw_aviso.kill()                      # un aviso nuevo no hereda el apagado del anterior
	_tw_aviso = _aviso.create_tween()
	_tw_aviso.tween_interval(duracion)
	_tw_aviso.tween_property(_aviso, "modulate:a", 0.0, 0.5)


## 7/12 (gamefeel tanda 2, 3.1): UN solo camino para todo «no puedes»: UN sonido de fallo (`sello_no`, el validado), el temblor de la página y el motivo escrito
## en el aviso de la demo (`avisar`) y en `_feedback` (el libro antiguo y las pruebas). `sonar` false = rechazo que solo informa (sin sonido de fallo).
func _negar(indice: int, texto: String, color: Color = COLOR_AVISO_NO, borde: Color = AVISO_BORDE, sonar: bool = true) -> void:
	if sonar:
		Sfx.play(self, "sello_no")
		Sensacion3D.no_puedes(self, indice)
	_feedback(texto)
	avisar(texto, color, borde)


## =====================================================================================================
##  Las reglas del libro (4.1)
## =====================================================================================================

## Un glifo por sector. Va aquí y no en el libro porque por esta función entran los dos caminos ($P y atajo de raya).
func add_sigil(sector: Vector2, sigil_name: String, calidad: float = 1.0) -> void:
	if Repertoire.sigil_active(Sigils.repertorio_de(sigil_name)):
		for c in current_components:
			if (c["direction"] as Vector2).is_equal_approx(sector) and not (c["sigils"] as Array).is_empty():
				Sfx.play(self, "sello_no")
				_feedback("Hueco ocupado: ya hay '%s'" % String((c["sigils"] as Array)[0]))
				avisar(feedback_text, COLOR_AVISO_NO)      # 7/12 (gamefeel tanda 2): el motivo también en el aviso de la demo
				PlayLog.event("fallo", {"tipo": "hueco_ocupado", "nuevo": sigil_name,
					"ocupado": String((c["sigils"] as Array)[0])})
				PlayLog3D.gesto("rechazado", sigil_name)
				return
	super.add_sigil(sector, sigil_name, calidad)


## La paleta de pruebas (F1) pone todos los glifos en el sector de la derecha, y la regla «un glifo por sector» rechazaría
## el segundo. Aquí cada glifo de la paleta va al PRIMER sector libre de los 8 del libro (el mismo reparto que haría
## alguien dibujando), para poder probar recetas de varios glifos (Línea + Altura…) sin grabar los gestos.
func place_sigil(sigil_name: String) -> void:
	var paso: float = TAU / 8.0
	# Láminas con huecos que se desbloquean (libro «bosque»): solo se pone en un hueco ABIERTO, igual que un trazo dibujado.
	var candidatos: Array = []
	if libro != null and libro.has_method("restringe_huecos") and bool(libro.call("restringe_huecos")):
		candidatos = libro.call("sectores_abiertos")
		if candidatos.is_empty():
			_feedback("No hay ningún hueco de glifo abierto")
			return
	else:
		for i in range(8):
			candidatos.append(Vector2(cos(paso * float(i)), sin(paso * float(i))) if i > 0 else Vector2.RIGHT)
	for sector in candidatos:
		var libre: bool = true
		for c in current_components:
			if (c["direction"] as Vector2).is_equal_approx(sector) and not (c["sigils"] as Array).is_empty():
				libre = false
				break
		if libre:
			add_sigil(sector, sigil_name, 1.0)
			return
	_feedback("Los 8 huecos de la página están ocupados")


## Cuenta cada gesto como reconocido, rechazado o confundido para la tabla de PlayLog3D (4.5).
func add_gesture(strokes: Array, sector: Vector2) -> void:
	var antes_sellos: int = sigils_used()
	var antes_elemento: Runes.Type = current_element
	var antes_aviso: int = avisos_dados          # 7/12/2026: el contador de avisos, no `feedback_until` (dos avisos en el mismo ms dejaban la misma marca)
	super.add_gesture(strokes, sector)
	var cambio: bool = sigils_used() != antes_sellos or current_element != antes_elemento
	if cambio:
		PlayLog3D.gesto("reconocido", "elemento" if sector == Vector2.ZERO else "glifo")
		Estadisticas.contar_trazo(true)          # M1 (22/11)
	elif avisos_dados != antes_aviso:
		if feedback_text.contains("se parece a"):
			PlayLog3D.gesto("confundido", feedback_text)
			Estadisticas.contar_trazo(false)
		elif not feedback_text.begins_with("Hueco ocupado"):
			PlayLog3D.gesto("rechazado", feedback_text)
			Estadisticas.contar_trazo(false)


## =====================================================================================================
##  Lanzar una página: modo lanzar (4.1b)
## =====================================================================================================

## Al cerrar el libro se lanza la página en la que estabas. El libro fijó el sitio al abrir; aquí no hace falta:
## el hechizo se apunta DESPUÉS, en el modo lanzar.
func cast_current() -> void:
	_fin_libro_lento()
	cast_page(page)


## EL LIBRO ES PARA PREPARAR, NO PARA COMBATIR (5/11, Pablo). Con enemigos persiguiendo a la jugadora (`Sensacion3D.enemigos_en_combate`) el libro no
## se abre (sonido de rechazo y un aviso en pantalla, que se ve sin el libro) y, si ya estaba abierto cuando empieza el combate, se cierra SIN lanzar
## la página. En combate se lanza con 1/2/3 (lanzamiento rápido, sin cambios). Con `LIBRO_EN_COMBATE = true` todo vuelve a ser como antes.
## 4/12/2026 (decisión de Pablo, tras probar la cámara A: «habilita el crear hechizos con la H en combate… también el juego»): el libro SÍ se abre en
## combate (true) y la H lo abre como la T (acción «libro» en project.godot). En combate sigue sin cintas: solo glifos y chuletas (LibroRojo._con_cintas).
static var LIBRO_EN_COMBATE: bool = true
const AVISO_LIBRO_EN_COMBATE: String = "En combate: lanza tus páginas con 1/2/3"


## La regla, pura (para probarla sin escena): ¿impide el combate abrir el libro, dados los enemigos que hay en combate?
static func combate_impide_libro(enemigos_en_combate: int) -> bool:
	return not LIBRO_EN_COMBATE and enemigos_en_combate > 0


## ¿Está la jugadora en combate ahora mismo, de modo que el libro no deba abrirse? Solo mira; no avisa.
func hay_combate_que_impide_libro() -> bool:
	if LIBRO_EN_COMBATE or jugador == null or not is_instance_valid(jugador):
		return false
	return combate_impide_libro(Sensacion3D.enemigos_en_combate(jugador).size())


## La pregunta que hace el libro antes de abrirse: si el combate lo impide, avisa (rechazo + texto en pantalla) y devuelve true.
func libro_bloqueado_por_combate() -> bool:
	if not hay_combate_que_impide_libro():
		return false
	_rechazar_libro_en_combate()
	return true


func _rechazar_libro_en_combate() -> void:
	Estadisticas.contar_intento_libro_en_combate()      # M1 (22/11): muchos intentos = la jugadora quiere adaptarse a mitad de pelea (DIBUJAR §2)
	Sfx.play(self, "sello_no")
	avisar(AVISO_LIBRO_EN_COMBATE)


## Lo llama el libro justo ANTES de abrirse (y de pausar el árbol). 5.2: el libro ya no pausa; el tiempo va al
## TIEMPO_LIBRO y `_process` deshace la pausa que pone spellbook.gd mientras el libro esté abierto.
func remember_aim() -> void:
	if not _libro_lento:
		_libro_lento = true
		_ts_libro = Engine.time_scale
		Engine.time_scale = TIEMPO_LIBRO


func _fin_libro_lento() -> void:
	if _libro_lento:
		_libro_lento = false
		Engine.time_scale = 1.0 if _ts_libro <= 0.0 else _ts_libro


func libro_abierto() -> bool:
	return libro != null and bool(libro.get("is_open"))


## 30/11: ¿el nivel usa el libro NUEVO? (entonces `spellbook.gd` no abre ni cierra nada con la tecla del libro) y ¿está abierto? El nuevo pausa el árbol entero, así que no
## entra en `libro_abierto()` (que hace que `_process` despause): las demás pantallas ya se apartan por `get_tree().paused`.
func tiene_libro_nuevo() -> bool:
	return libro_rojo != null and is_instance_valid(libro_rojo)


func libro_nuevo_abierto() -> bool:
	return tiene_libro_nuevo() and libro_rojo.abierto


## C4 (28/10): la escala de tiempo que pide el lanzamiento AHORA (apuntando: la del modo; con el libro abierto: TIEMPO_LIBRO; si no, 1). La usa `TiempoBruja` al acabar,
## para devolver el tiempo que tocaba y no un 1 que sacaría al apuntado de su cámara lenta.
func escala_de_tiempo() -> float:
	if modo_lanzar:
		return TIEMPO_PAGINA if _rapido else RALENTIZADO
	if _libro_lento:
		return TIEMPO_LIBRO
	return 1.0


## H7 (29/10, PLAN_SISTEMA_HECHIZOS §3): la receta de una ficha de página (`{element, element_q, components}`) montada como la monta el lanzamiento: los glifos de todos los sectores fundidos, la calidad
## (la peor de las del elemento y las de los glifos) y el `Hechizo` resultante, con el pigmento de daño si se da `tinta_`. SIN elemento (`rune` null) el hechizo se construye igual (coste, forma y recarga
## no dependen de la runa). Devuelve {receta, rune, calidad, glifos (los nombres, fundidos), hechizo (null si la runa no se puede lanzar)}. Lo usan `_preparar_pagina` y el libro (`Grimorio._actualizar_resumen`).
static func receta_de_ficha(ficha: Dictionary, rune: RuneData, tinta_: Tinta = null) -> Dictionary:
	# Libro avanzado (6/11/2026): con dos sellos la pareja se resuelve AQUÍ, antes de construir, y `Hechizo.construir` recibe un solo RuneData (el derivado).
	# `rune` llega como el sello 1 (o ya como el derivado: resolver dos veces da lo mismo). Si se anulan, `rune` queda null y la receta sale «sin elemento»:
	# quien lanza se niega antes (`_preparar_pagina`), así que esa receta solo la ve el libro para su resumen. Una pareja fuera de la tabla deja el sello 1.
	if Grimorio.es_avanzado():
		var par: Dictionary = CombosSellos.de_ficha(ficha)
		if String(par["estado"]) == CombosSellos.REACCION:
			rune = par["rune"]
		elif String(par["estado"]) == CombosSellos.SE_ANULAN:
			rune = null
	var glifos: Array = []
	var calidades: Array = []
	for c in (ficha["components"] as Array):
		glifos.append_array(c["sigils"])
		calidades.append_array(c.get("quality", []))
	var calidad: float = float(ficha.get("element_q", 1.0))
	for q in calidades:
		calidad = minf(calidad, float(q))
	var receta := Receta3D.new(Vector2.RIGHT)
	for s in glifos:
		receta.apply(s)
	# (Flecha y barrera solo orientan el eje: que la barrera nazca donde apuntas lo decide `Hechizo.en_punto`.)
	receta.calidad = calidad
	var hechizo: Hechizo = receta.hechizo(rune)
	if hechizo != null:
		hechizo.haz_de_jugadora = true              # 27/12: la página es de la jugadora (ver `Hechizo.HAZ_CORTO`)
	if hechizo != null and hechizo.en_punto and bool(ficha.get("origen_explicito", false)) and not glifos.has("posicion"):
		hechizo.con({"en_punto": false})
	if hechizo != null and tinta_ != null and rune != null:
		hechizo.dano *= tinta_.mult_dano(Objetos.elemento_de(rune))
	# 7/12/2026 (Pablo, D02): fuego o agua sin ningún glifo = TOQUE BÁSICO (casilla de delante, tinta `Dano.TINTA_TOQUE`). Se marca AQUÍ, donde se monta la página, para que el cobro, el libro y la
	# previsión lean el mismo hechizo. Las recetas montadas a mano (laboratorios, `prueba_filtro_demo`) no pasan por aquí y siguen siendo el volumen pequeño en la mano.
	# 27/12/2026 (MS-1020): y con glifos solo de apoyo (`Hechizo.es_toque_con_apoyo`, con su interruptor) sigue siendo toque.
	if hechizo != null and rune != null and (Hechizo.es_toque_de(Objetos.elemento_de(rune), glifos.size()) or Hechizo.es_toque_con_apoyo(Objetos.elemento_de(rune), hechizo.glifos)):
		hechizo.como_toque()
	return {"receta": receta, "rune": rune, "calidad": calidad, "glifos": glifos, "hechizo": hechizo}      # `rune`: la runa con que se construyó (el derivado, si lo hay)


## H7: los textos de rechazo/aviso de una página, UNA vez cada uno, para que el libro (antes de lanzar) y `_preparar_pagina` (al lanzar) no puedan decir cosas distintas. Cada uno es "" si no procede.
static func aviso_altura(hechizo: Hechizo, rune: RuneData) -> String:
	return GeometriaV2.aviso_materia(hechizo.geo(), rune)


static func aviso_sin_uso(ignorados: PackedStringArray) -> String:
	return "" if ignorados.is_empty() else "Aún sin uso: %s" % ", ".join(ignorados)


## Lo que cuesta de verdad el hechizo: `coste_tinta` con la rebaja del pigmento (E1) si hay tinta.
static func tinta_prevista(hechizo: Hechizo, rune: RuneData, tinta_: Tinta = null) -> float:
	if tinta_ == null:
		return hechizo.coste_tinta
	return tinta_.coste_efectivo(hechizo.coste_tinta, Objetos.elemento_de(rune))


static func aviso_tinta(hechizo: Hechizo, rune: RuneData, tinta_: Tinta = null) -> String:
	if tinta_ == null:
		return ""
	var coste: float = tinta_prevista(hechizo, rune, tinta_)
	if tinta_.puede_pagar(hechizo.forma, coste):
		return ""
	return "Tinta insuficiente (%d / %d)" % [int(ceil(tinta_.actual)), int(ceil(coste))]


## Los avisos de una página, en el orden en que los daría `_preparar_pagina`: altura rechazada, glifos sin uso, tinta insuficiente. La recarga no entra (depende del reloj) ni la falta de elemento o de glifos
## (eso lo dice quien mira la ficha). `tinta_` null = sin tinta (pruebas y laboratorios): no hay aviso de tinta.
static func avisos_de(hechizo: Hechizo, rune: RuneData, ignorados: PackedStringArray, tinta_: Tinta = null) -> Array[String]:
	var salida: Array[String] = []
	if hechizo == null:
		return salida
	for aviso in [aviso_altura(hechizo, rune), aviso_sin_uso(ignorados), aviso_tinta(hechizo, rune, tinta_)]:
		if String(aviso) != "":
			salida.append(String(aviso))
	return salida


## Lo que el libro cuenta como información (no es un aviso, no impide nada): de dónde nace el hechizo.
static func notas_de(hechizo: Hechizo) -> Array[String]:
	var salida: Array[String] = []
	if hechizo != null and hechizo.toque:
		salida.append("Toque: actúa en la casilla de delante")      # 7/12/2026 (Pablo, D02)
	if hechizo != null and hechizo.en_punto:
		salida.append("Nace donde apuntas")
	if hechizo != null and hechizo.suelo:
		if GlifoSuelo.es_reguero(hechizo):     # 26/12/2026: el reguero no planta la casilla de la jugadora; con Posición empieza en la apuntada
			salida.append("Empieza en la casilla apuntada" if hechizo.glifos.has("posicion") else "Empieza en la casilla de delante")
			# 27/12/2026 (MS-1018): la fila de Suelo + Muro va de través y lo dice
			salida.append(("Fila de través: %d casillas" if GlifoSuelo.es_de_traves(hechizo) else "Reguero: %d casillas hacia donde apuntas") % GlifoSuelo.largo_reguero(hechizo))
		else:
			salida.append(("Se planta donde apuntas o bajo tus pies" if POSICION_BAJO_PIES else "Se planta en el suelo donde apuntas") if hechizo.glifos.has("posicion") else "Se planta a tus pies")
		if GlifoSuelo.es_escalera(hechizo):      # 27/12/2026 (MS-1038)
			var peldanos: int = GlifoSuelo.peldanos_de(hechizo)
			var rellano: int = GlifoSuelo.largo_tramo(hechizo) - peldanos
			salida.append("Escalera: %d %s hacia donde apuntas%s" % [peldanos, "peldaño" if peldanos == 1 else "peldaños", " + %d de rellano" % rellano if rellano > 0 else ""])
		elif GlifoSuelo.es_tramo(hechizo):
			salida.append("Tiende suelo: %d casillas hacia donde apuntas" % GlifoSuelo.largo_tramo(hechizo))
	if hechizo != null:
		var largo: int = hechizo.longitud_plataforma_tierra()
		if largo > 1:
			salida.append("Puente: hasta %d casillas de suelo firme" % largo)
		if hechizo.es_piedra_tierra():
			salida.append("Piedra escudo: levita a tu lado, te sigue y para flechas y bolas; al acabar cae y golpea")      # 7/12/2026 (Pablo): antes «escalón»
	return salida


## 8.8: ¿se puede lanzar una receta con estos glifos? Devuelve "" si sí, o el aviso. Pensado para que el libro avise ANTES de
## cerrarlo (spellbook.gd es de Pablo: la llamada la pone él; mientras, `cast_page` ya se niega con este mismo aviso).
static func aviso_receta(glifos: Array, rune: RuneData = null) -> String:
	var receta := Receta3D.new(Vector2.RIGHT)
	for gl in glifos:
		receta.apply(String(gl))
	if rune != null:
		return GeometriaV2.aviso_materia(receta.geo(), rune)       # R2: depende del estado del elemento
	return ""


## El modo de siempre (libro / pruebas / mando): valida la página y entra en el modo de apuntar BLOQUEANDO a la jugadora a `RALENTIZADO`. Es lo que llaman los
## escenarios y `lanzar_pagina_ya`. Las teclas 1/2/3 con el libro cerrado NO pasan por aquí: usan `pulsar_pagina` / `soltar_pagina` (A1, lanzamiento rápido).
func cast_page(indice: int) -> void:
	if _preparar_pagina(indice):
		_entrar_modo_lanzar()


## Todas las comprobaciones de `cast_page` (recarga, tinta, altura, glifos sin uso…) y, si pasan, deja la página lista en `_preparado`. Devuelve false si se negó
## (con su aviso). No toca el tiempo ni la jugadora: de ahí cuelgan los dos modos, el de siempre (`cast_page`) y el rápido (`pulsar_pagina`).
func _preparar_pagina(indice: int, rapida: bool = false) -> bool:
	if indice < 0 or indice >= Repertoire.pages_available(PAGES):
		return false
	if modo_lanzar:
		_cancelar_modo()
	if jugador != null and not bool(jugador.call("puede_lanzar")):
		_negar(indice, "Ahora no puedes lanzar")      # 7/12 (gamefeel tanda 2): un sonido y el motivo en el aviso
		return false

	var de_combate: bool = rapida and indice < fichas_combate.size()
	var ficha: Dictionary = fichas_combate[indice] if de_combate else pages[indice]
	var element_data: RuneData = rune_database.get(ficha["element"])
	var componentes: Array = ficha["components"]
	if element_data == null:
		_negar(indice, "La página %d no tiene elemento" % (indice + 1))      # 7/12 (gamefeel tanda 2): antes mudo
		return false
	# 5/12 · ATRIL (`permite=`): un sello que la sala no permite se rechaza AQUÍ, antes de apuntar y de cobrar tinta (el cobro es en `lanzar_ahora`).
	var no_permitido: String = AtrilPrestamo3D.sello_no_permitido(self, ficha)
	if no_permitido != "":
		var aviso_atril: String = AtrilPrestamo3D.texto_permite(self)
		_negar(indice, aviso_atril, AtrilPrestamo3D.COLOR_AVISO)      # 7/12 (gamefeel tanda 2): mismo camino de rechazo
		PlayLog.event("atril_bloquea", {"pagina": indice + 1, "sello": no_permitido})
		return false
	if not Repertoire.element_active(_gesture_name_of(ficha["element"])):
		_negar(indice, "Ese elemento ya no está activo")      # 7/12 (gamefeel tanda 2): antes mudo
		return false
	# LIBRO AVANZADO (6/11/2026): la pareja de sellos se resuelve ANTES de construir el hechizo. Opuestos: no se lanza, no se cobra tinta (el cobro es al soltar,
	# `lanzar_ahora`, y de aquí no se pasa) y se avisa por el mismo canal que «Aún sin uso». Pareja fuera de la tabla: se lanza el sello 1 y se avisa «Sin reacción».
	# Con un solo sello (o en el libro de siempre) `rune_de_ficha` devuelve el de siempre y esto no hace nada.
	var pareja: Dictionary = rune_de_ficha(ficha)
	if es_avanzado() and int(ficha.get("element2", Runes.Type.NONE)) != Runes.Type.NONE \
			and not Repertoire.element_active(_gesture_name_of(ficha["element2"])):
		_negar(indice, "Ese elemento ya no está activo")      # 7/12 (gamefeel tanda 2): antes mudo
		return false
	if String(pareja["estado"]) == CombosSellos.SE_ANULAN:
		_negar(indice, "Se anulan")      # 7/12 (gamefeel tanda 2): un sonido y el motivo en el aviso
		PlayLog.event("cast_anulado", {"pagina": indice + 1, "sellos": [String(CombosSellos.de_ficha(ficha)["a"]), String(CombosSellos.de_ficha(ficha)["b"])]})
		return false
	if String(pareja["estado"]) == CombosSellos.REACCION:
		element_data = pareja["rune"]
	# 7/12/2026 (Pablo, D02): fuego o agua SIN glifos ya no se rechazan: salen como TOQUE BÁSICO (`Hechizo.como_toque`, en `receta_de_ficha`). La tierra sola tenía lo suyo (la losa); los demás elementos
	# (y una reacción de dos sellos, p. ej. magma) siguen pidiendo algún glifo, como antes.
	if componentes.is_empty() and Objetos.elemento_de(element_data) != "tierra" and not Hechizo.es_toque_de(Objetos.elemento_de(element_data), 0):
		_negar(indice, "A la página %d le falta algún glifo" % (indice + 1))      # 7/12 (gamefeel tanda 2): antes mudo
		return false
	if cooldown_left[indice] > 0.0:
		_negar(indice, "Recargando (%.1f s)" % cooldown_left[indice], COLOR_AVISO_RECARGA)      # 7/12 (gamefeel tanda 2): un sonido, motivo en ámbar
		PlayLog.event("cast_bloqueado", {"pagina": indice + 1, "queda": snappedf(cooldown_left[indice], 0.1)})
		return false

	# UNA RECETA POR PÁGINA: los glifos de todos los sectores se funden en un solo hechizo (H7: `receta_de_ficha`, la misma fusión que usa el libro para avisar antes de lanzar).
	# H1 (29/10): el `Hechizo` de la página se construye UNA vez, aquí (con el pigmento de daño del elemento, E1: único sitio donde se aplica); `en_punto`, el rechazo de construcción, la altura,
	# el coste, la recarga, la previsión y el disparo leen este (`hechizo_de` lo copia).
	var montada: Dictionary = receta_de_ficha(ficha, element_data, tinta)
	var receta: Receta3D = montada["receta"]
	var calidad: float = float(montada["calidad"])
	var glifos_pagina: Array = montada["glifos"]
	for s in glifos_pagina:
		if not Repertoire.sigil_active(Sigils.repertorio_de(s)) and not (de_combate and s == "posicion"):
			_negar(indice, "Un glifo de la página ya no está activo")      # 7/12 (gamefeel tanda 2): antes mudo
			return false
	if String(pareja["estado"]) == CombosSellos.SIN_REACCION:
		_negar(indice, "Sin reacción", COLOR_AVISO_NO, AVISO_BORDE, false)      # los dos sellos no reaccionan: sale el sello 1; si luego hay otro aviso (glifo sin uso...) pisa a este. 7/12: ahora también se ve (sin sonido de fallo: sí se lanza)
	var hechizo: Hechizo = montada["hechizo"]
	if hechizo == null:
		_negar(indice, "La página %d no se puede lanzar" % (indice + 1))      # 7/12 (gamefeel tanda 2): antes mudo
		return false
	var geo_h: Dictionary = hechizo.geo()
	# 8.6: el tope de altura combinado. Si lo supera, se avisa y NO se lanza (no se recorta en silencio).
	# R2: el tope de pisar depende del ESTADO del elemento (un sólido más alto de lo que se sube no se lanza).
	var aviso_v2: String = aviso_altura(hechizo, element_data)
	if aviso_v2 != "":
		_negar(indice, aviso_v2)      # 7/12 (gamefeel tanda 2): un sonido y el motivo en el aviso
		PlayLog.event("cast_rechazado_altura", {"pagina": indice + 1, "y_tope": int(geo_h["y_tope"]), "glifos": glifos_pagina.duplicate()})
		return false
	# R3: los glifos aparcados (retardo, atracción, espejo, amplificar) no rompen nada: se dibujan, se avisa y no hacen nada.
	var aviso_uso: String = aviso_sin_uso(receta.ignorados)
	if aviso_uso != "":
		_negar(indice, aviso_uso, COLOR_AVISO_NO, AVISO_BORDE, false)      # 7/12 (gamefeel tanda 2): informa en el aviso de la demo (se lanza igual: sin sonido de fallo)
		PlayLog.event("glifo_sin_uso", {"pagina": indice + 1, "glifos": Array(receta.ignorados)})

	# TINTA (15/10): se comprueba aquí, antes de apuntar, para no ralentizar el tiempo y luego negarte el lanzamiento. Se COBRA al soltar
	# (`lanzar_ahora`): si cancelas el apuntado no pierdes nada.
	var aviso_ink: String = aviso_tinta(hechizo, element_data, tinta)
	if aviso_ink != "":
		_negar(indice, aviso_ink, COLOR_AVISO_TINTA, COLOR_BORDE_TINTA)      # 7/12 (gamefeel tanda 2): un sonido; el motivo en azul tinta
		PlayLog.event("cast_sin_tinta", {"pagina": indice + 1, "forma": receta.forma(), "coste": snappedf(tinta_prevista(hechizo, element_data, tinta), 0.1), "hay": snappedf(tinta.actual, 0.1)})
		return false

	_preparado = {"indice": indice, "receta": receta, "rune": element_data, "calidad": calidad,
		"glifos": glifos_pagina.duplicate(),
		"elemento_nombre": String(pareja["id"]) if String(pareja["id"]) != "" else _gesture_name_of(ficha["element"]),      # el derivado («magma») si la pareja reacciona
		"hechizo": hechizo, "en_punto": hechizo.en_punto}      # 18/10: «nace donde apuntas» (cast on point); lo pide un glifo (la barrera)
	return true


## 27/10 · A1 LANZAMIENTO RÁPIDO (docs/PROPUESTA_COMBATE.md §1.1). Las teclas 1/2/3 con el libro cerrado: al PULSAR la página entra en un modo de apuntar corto (`TIEMPO_PAGINA`,
## sin bloquear a la jugadora: anda mientras apunta) con los mismos marcadores y la misma previsualización de siempre, pegados al ratón; al SOLTAR esa misma tecla (`soltar_pagina`)
## lanza hacia donde está el ratón; clic derecho o Esc cancelan sin cobrar y soltar después ya no hace nada. Un toque corto lanza igual. Mientras dura, otra página se ignora.
## Con `lanzamiento_inteligente` pulsar lanza al instante hacia el ratón, sin indicador. Si la página no se puede lanzar (recarga, tinta…) avisa y no entra en nada.
func pulsar_pagina(indice: int) -> void:
	# 20/12 (F5) · LA LOSA QUE TE LLEVA: pulsar otra vez la página del tramo recién lanzado monta a la jugadora en una losa (ver `montar_losa`).
	if not _losa_ventana.is_empty() and not modo_lanzar and indice == int(_losa_ventana["pagina"]) and montar_losa():
		return
	# 10/12 · HAZ SOSTENIDO: mientras el haz de ESTA página se ve, pulsarla otra vez no apunta: lo sostiene. Con otra página, o sosteniendo, se ignora.
	if not _haz_sost.is_empty() and not modo_lanzar:
		if bool(_haz_sost["activo"]):
			return
		if indice == int(_haz_sost["pagina"]) and _empezar_haz_sostenido():
			if Hechizo.HAZ_MANTENIDO:
				_sujetar_tecla(indice)           # 28/12: por si el evento de soltar no llega (`_vigilar_tecla_sujeta`)
			return
	if modo_lanzar and _rapido:
		return                                   # ya hay una página en la mano: la otra tecla se ignora hasta soltar o cancelar
	# Gamefeel (28/10): pulsada mientras rueda, golpea o encaja un golpe, se GUARDA `BUFFER_PULSACION` s y entra en cuanto puede (si suelta antes, lanza al entrar).
	if jugador != null and not bool(jugador.call("puede_lanzar")) and jugador.has_method("ocupada_un_momento") and bool(jugador.call("ocupada_un_momento")):
		_buffer_pagina = indice
		_buffer_t = BUFFER_PULSACION
		_buffer_t0 = BUFFER_PULSACION
		_buffer_soltada = false
		return
	# 6/12 (tanda 1): recarga a punto de acabar → se guarda hasta que acabe (más un margen) en vez de negarla.
	if indice >= 0 and indice < cooldown_left.size() and cooldown_left[indice] > 0.0 and cooldown_left[indice] <= BUFFER_RECARGA:
		_buffer_pagina = indice
		_buffer_t = cooldown_left[indice] / maxf(Engine.time_scale, 0.05) + BUFFER_PULSACION      # s reales
		_buffer_t0 = _buffer_t
		_buffer_soltada = false
		return
	if not _preparar_pagina(indice, true):
		return
	# 9/12 (cast fase A): pulsar otra página corta el cierre del lanzamiento anterior si ya se puede (el libro se cierra y esta página entra a apuntar: la pulsación no se pierde).
	if jugador != null and jugador.has_method("pulsacion_lanzar"):
		jugador.call("pulsacion_lanzar")
	_sujetar_tecla(indice if _es_pagina_de_haz(_preparado) else -1)      # 28/12: antes de apuntar (la guía lo dice)
	if lanzamiento_inteligente and indice >= fichas_combate.size():
		_lanzar_al_instante()
		return
	_entrar_modo_lanzar(true, indice)


## La pulsación guardada: en cuanto la jugadora puede, entra (y si ya la soltó, lanza); pasados BUFFER_PULSACION s, se niega como siempre.
func _atender_buffer(delta: float) -> void:
	if _buffer_pagina < 0:
		return
	var p: int = _buffer_pagina
	var recargada: bool = p >= cooldown_left.size() or cooldown_left[p] <= 0.0      # 6/12: guardada por recarga, espera también a que acabe
	if jugador != null and bool(jugador.call("puede_lanzar")) and recargada:
		var soltada: bool = _buffer_soltada
		_buffer_pagina = -1
		PlayLog.event("pulsacion_guardada", {"pagina": p + 1, "espera": snappedf(_buffer_t0 - _buffer_t, 0.01)})
		pulsar_pagina(p)
		if soltada:
			soltar_pagina(p)
		return
	_buffer_t -= delta / maxf(Engine.time_scale, 0.05)       # s reales: la ventana no se alarga en cámara lenta
	if _buffer_t <= 0.0:
		_buffer_pagina = -1
		_preparar_pagina(p)                                  # se niega con su aviso de siempre («Ahora no puedes lanzar»)


## Suelta la tecla de página: si es la que está apuntando en modo rápido, lanza. Si el modo ya se canceló (clic derecho, Esc, tinta…) o es otra página, no hace nada.
func soltar_pagina(indice: int) -> void:
	if indice == _tecla_sujeta:
		_sujetar_tecla(-1)
	if not _haz_sost.is_empty() and bool(_haz_sost["activo"]):
		if indice == int(_haz_sost["pagina"]):
			_terminar_haz_sostenido("suelta")        # 10/12 · HAZ SOSTENIDO: soltar la tecla corta el haz
		return
	if indice == _buffer_pagina:
		_buffer_soltada = true                   # se soltó mientras esperaba: al entrar, lanza en el acto (un toque corto)
		return
	if not (modo_lanzar and _rapido and indice == _pagina_rapida):
		return
	_actualizar_raton_rapido()
	_soltar()


## El lanzamiento inteligente: sin modo ni indicador, de la jugadora hacia el ratón (o del punto del ratón recortado, si el hechizo nace donde apuntas), con el conjuro de siempre.
func _lanzar_al_instante() -> void:
	_fijado = false
	_actualizar_raton_rapido()
	var origen: Vector3 = _origen_vivo
	var dir: Vector3 = _direccion_actual()
	var datos: Dictionary = _preparado
	_preparado = {}
	if Hechizo.HAZ_MANTENIDO:
		datos["haz_sostenible"] = true            # 28/12: también sin modo de apuntar, mantener la tecla sostiene
	if lanzar_ahora(datos, origen, dir, true):
		PlayLog.event("lanzamiento_inteligente", {"pagina": int(datos["indice"]) + 1})
	else:
		_sujetar_tecla(-1)


## 28/12 · HAZ MANTENIDO: apunta (o quita, con −1) la página cuya tecla sigue sujeta.
func _sujetar_tecla(indice: int) -> void:
	_tecla_sujeta = indice
	_tecla_vista = false


## ¿Lo preparado es un chorro de los que se sostienen? Solo con `Hechizo.HAZ_MANTENIDO`: con él apagado nada cambia.
func _es_pagina_de_haz(datos: Dictionary) -> bool:
	if not Hechizo.HAZ_MANTENIDO or datos.is_empty():
		return false
	var h: Hechizo = hechizo_de(datos)
	return h != null and _con_cambios(h).haz


## Cada fotograma: morir suelta la tecla, y también se suelta si la acción ya no está pulsada y el evento de soltar se lo quedó otro (guardia alzada, bolsa abierta, ventana sin foco).
func _vigilar_tecla_sujeta() -> void:
	if _tecla_sujeta < 0:
		return
	if jugador != null and bool(jugador.get("muerto")):
		_sujetar_tecla(-1)
		return
	var accion: String = "pagina_%d" % (_tecla_sujeta + 1)
	if not InputMap.has_action(accion):
		return
	if Input.is_action_pressed(accion):
		_tecla_vista = true
	elif _tecla_vista:
		soltar_pagina(_tecla_sujeta)


## Lee el ratón AHORA y recalcula origen y puntero. En el modo rápido se hace cada fotograma: la jugadora se mueve aunque el ratón esté quieto.
## 5/12 (playtest de la V8, Pablo: «el haz va al revés y encima me daña»): `puntero_externo` deja que una cámara que apunta con retícula (el modo A de
## `lab_camara_perspectiva_3d.gd`, con el ratón CAPTURADO) diga dónde está el puntero. Sin él, al soltar la tecla se leía aquí el ratón real, que capturado
## se queda donde estaba al capturarlo: el hechizo salía hacia ese punto (a veces detrás de la jugadora, o encima de ella).
var puntero_externo: Callable = Callable()      ## () -> Vector2 (px de pantalla) o null para usar el ratón


func _actualizar_raton_rapido() -> void:
	var vp: Viewport = get_viewport()
	if vp != null and jugador != null:
		var pos: Vector2 = vp.get_mouse_position()
		if puntero_externo.is_valid():
			var v: Variant = puntero_externo.call()
			if v is Vector2:
				pos = v
		_actualizar_puntero(pos)


## 15/10 (Fase 13.10, escenarios) · Lanza la página SIN el modo de apuntar: lo que hacen `cast_page` y luego soltar el botón, pero con
## el origen y la dirección dados. Existe para los escenarios de `herramientas/` (que no tienen ratón ni cámara que apunte) y para
## cualquier mando futuro que no apunte con el puntero. Devuelve false si `cast_page` se negó (recarga, sin glifos, altura de más…).
## Por qué aquí y no en la prueba: salir del modo toca estado privado (`_preparado`, el tiempo ralentizado) que no debe manejar de fuera.
## `con_conjuro` (false por defecto: los escenarios existentes esperan el hechizo al instante) pasa por la secuencia del conjuro.
func lanzar_pagina_ya(indice: int, origen: Vector3, dir: Vector3, con_conjuro: bool = false) -> bool:
	cast_page(indice)
	if not modo_lanzar:
		return false
	var datos: Dictionary = _preparado
	_salir_modo(true)
	_preparado = {}
	return lanzar_ahora(datos, origen, dir, con_conjuro)


## `rapido` (A1): el modo de las teclas 1/2/3 — tiempo a `TIEMPO_PAGINA`, la jugadora NO se bloquea (anda a paso normal) y se lanza al soltar la tecla de `pagina`.
func _entrar_modo_lanzar(rapido: bool = false, pagina: int = -1) -> void:
	modo_lanzar = true
	_rapido = rapido
	_pagina_rapida = pagina
	_fijado = false
	t_mantener = 0.0                              # C1: la sobrecarga cuenta desde que entra el modo rápido
	_ms_modo = Time.get_ticks_msec()
	_ts_antes = Engine.time_scale
	var tiempo: float = TIEMPO_PAGINA if rapido else RALENTIZADO
	Engine.time_scale = tiempo
	if TiempoBruja.activa():
		# C4: dentro del tiempo bruja manda él (0,3) y ella ya va compensada: el clip de apuntar va a su paso, sin la compensación propia del modo. Al acabar se vuelve a
		# `escala_de_tiempo()`; y al salir del modo, a 1.
		_ts_antes = 1.0
		Engine.time_scale = TiempoBruja.ESCALA
		tiempo = 1.0
	var rune: RuneData = _preparado["rune"]
	var forma: String = (_preparado["receta"] as Receta3D).forma()
	if jugador != null:
		if rapido:
			jugador.call("apuntar_en_marcha", true)
		else:
			jugador.call("bloquear", true)
		jugador.call("apuntar_lanzar", Objetos.elemento_de(rune), (_preparado["receta"] as Receta3D).forma_vfx(), tiempo,
			usa_conjuro_ual(_preparado["receta"] as Receta3D, Objetos.elemento_de(rune)), String(gesto_de(_preparado["receta"] as Receta3D, rune)["punto"]))
	_crear_marcadores(rune.color)
	Sensacion3D.carga(self, Objetos.elemento_de(rune))     # gamefeel lote 4: el aro que se cierra en la mano y el zumbido que sube
	if rapido:
		_actualizar_raton_rapido()                # ya desde el primer fotograma: un toque corto lanza hacia el ratón de ahora
		_pintar_marcadores()
	if _guia != null:
		_guia.text = ("Suelta [%d] para lanzar · clic derecho o Esc cancela" % (pagina + 1)) if rapido \
			else "Apunta con el ratón · arrastra para dirigir · suelta para lanzar · clic derecho o Esc cancela"
		if rapido and pagina == _tecla_sujeta:
			_guia.text = "Mantén [%d] para sostener el chorro · clic derecho o Esc cancela" % (pagina + 1)
		_guia.visible = true
	modo_cambiado.emit(true)
	PlayLog.event("modo_lanzar", {"pagina": int(_preparado["indice"]) + 1, "forma": forma, "rapido": rapido})


## `lanzando` true = se sale para LANZAR (el libro se queda en la mano hasta que acabe el lanzamiento, T-CP1); false = se cancela (el libro vuelve al cinto).
func _salir_modo(lanzando: bool = false) -> void:
	var era_rapido: bool = _rapido
	modo_lanzar = false
	_rapido = false
	_pagina_rapida = -1
	_fijado = false
	Sensacion3D.carga_fin(self)                   # gamefeel lote 4: el aro se abre y se apaga
	Engine.time_scale = TiempoBruja.ESCALA if TiempoBruja.activa() else (1.0 if _ts_antes <= 0.0 else _ts_antes)
	if _guia != null:
		_guia.visible = false
	for m in [_marca_origen, _marca_flecha, _marca_alcance, _marca_radio_minimo]:
		if m != null and is_instance_valid(m):
			(m as Node).queue_free()
	_quitar_casillas_posicion()
	_marca_origen = null
	_marca_flecha = null
	_marca_alcance = null
	_marca_radio_minimo = null
	if _vista_reaccion != null and is_instance_valid(_vista_reaccion):
		_vista_reaccion.queue_free()
	_vista_reaccion = null
	if _apuntado != null and is_instance_valid(_apuntado):
		_apuntado.queue_free()
	_apuntado = null
	t_mantener = 0.0
	if _page_hud != null and is_instance_valid(_page_hud) and _page_hud.has_method("sobrecarga"):
		_page_hud.call("sobrecarga", -1)          # C1: el arco de la página se apaga al soltar o cancelar
	_poner_cursor(Color.WHITE, false, false)
	for m in _prev_casillas:
		if is_instance_valid(m):
			(m as Node).queue_free()
	_prev_casillas.clear()
	if jugador != null:
		if era_rapido:
			jugador.call("apuntar_en_marcha", false)      # A1: no se la bloqueó al entrar, así que no se «desbloquea» (otra cosa pudo bloquearla entretanto)
		else:
			jugador.call("bloquear", false)
		jugador.call("terminar_apuntar", lanzando)
	modo_cambiado.emit(false)


func _cancelar_modo() -> void:
	if not modo_lanzar:
		return
	_salir_modo()
	_preparado = {}
	_sujetar_tecla(-1)                            # 28/12: cancelado, no sale nada aunque la tecla siga pulsada
	PlayLog.event("modo_lanzar_cancelado")


func _unhandled_input(ev: InputEvent) -> void:
	if not modo_lanzar:
		return
	if ev is InputEventKey and ev.pressed and not ev.echo and ev.is_action("pausa"):
		_cancelar_modo()
		get_viewport().set_input_as_handled()
	elif ev is InputEventMouseButton:
		var mb: InputEventMouseButton = ev as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_RIGHT and mb.pressed:
			_cancelar_modo()
			var gj: Variant = jugador.get("guardia") if jugador != null else null
			if gj is Guardia:
				(gj as Guardia).ignorar_pulsacion()      # 5/12: este clic derecho cancela el apuntado y NO levanta la guardia (hay que soltarlo y volver a pulsar)
			get_viewport().set_input_as_handled()
		elif mb.button_index == MOUSE_BUTTON_LEFT and not _rapido:       # A1: en el modo rápido el clic izquierdo no fija origen ni arrastra: apunta el ratón y suelta la tecla
			if mb.pressed:
				_actualizar_puntero(mb.position)
				_fijado = true
				_origen_fijo = _origen_vivo
			elif _fijado:
				_actualizar_puntero(mb.position)
				_soltar()
			get_viewport().set_input_as_handled()
	elif ev is InputEventMouseMotion and not _rapido:       # en el modo rápido el ratón se lee cada fotograma (`_actualizar_raton_rapido`)
		_actualizar_puntero((ev as InputEventMouseMotion).position)


## Rayo cámara → plano del suelo (a la altura de los pies del jugador).
func punto_en_suelo(pos_pantalla: Vector2) -> Vector3:
	if camara == null or jugador == null:
		return Vector3.ZERO
	var o: Vector3 = camara.project_ray_origin(pos_pantalla)
	var d: Vector3 = camara.project_ray_normal(pos_pantalla)
	var y: float = float(jugador.call("y_pies_actual"))
	var hechizo: Hechizo = _preparado.get("hechizo") as Hechizo
	if hechizo != null and hechizo.glifos.has("posicion"):
		y = y_pies(celda_de((jugador as Node3D).position))
	if absf(d.y) < 0.0001:
		return Vector3(o.x, y, o.z)
	var t: float = (y - o.y) / d.y
	return o + d * t


func _actualizar_puntero(pos_pantalla: Vector2) -> void:
	_punto_vivo = punto_en_suelo(pos_pantalla)
	_calcular_origen_vivo()


## De dónde nace lo que se lanza, según el punto apuntado (`_punto_vivo`). Aparte de `_actualizar_puntero` para poder probarlo sin cámara.
func _calcular_origen_vivo() -> void:
	var yo: Vector3 = (jugador as Node3D).position
	var hacia: Vector3 = _punto_vivo - yo
	hacia.y = 0.0
	# 5.1: el ratón da SOLO la dirección; todo nace en el jugador (lanzar lejos trivializaba el puzle).
	# 18/10: salvo un hechizo con `en_punto` (la barrera): nace en el punto apuntado, pero sin salir del anillo de ALCANCE_ORIGEN (no se lanza a cualquier parte).
	_origen_vivo = yo
	if bool(_preparado.get("en_punto", false)):
		var hechizo: Hechizo = _preparado.get("hechizo") as Hechizo
		if hechizo != null and hechizo.glifos.has("posicion"):
			_origen_vivo = yo if en_su_casilla(yo + hacia) else yo + hacia
			return
		var tope: float = ALCANCE_ORIGEN * Terreno3D.casilla
		if hacia.length() > tope:
			hacia = hacia.normalized() * tope
		_origen_vivo = Vector3(yo.x + hacia.x, yo.y, yo.z + hacia.z)


## Con Posición, ¿el punto `p` cae en la casilla de la jugadora y vale lanzar ahí?
func en_su_casilla(p: Vector3) -> bool:
	return POSICION_BAJO_PIES and jugador != null and celda_de(p) == celda_de((jugador as Node3D).position)


## ¿Se está apuntando un hechizo que puede nacer en la propia casilla? La cámara A lo mira para dejar bajar la retícula hasta los pies.
func apunta_a_los_pies() -> bool:
	var h: Hechizo = _preparado.get("hechizo") as Hechizo
	return POSICION_BAJO_PIES and modo_lanzar and h != null and h.glifos.has("posicion")


## Dirección con la que sale ahora: el arrastre desde el origen fijado; sin arrastre, de ti hacia el origen.
func _direccion_actual() -> Vector3:
	var yo: Vector3 = (jugador as Node3D).position
	if _fijado:
		var arr: Vector3 = _punto_vivo - _origen_fijo
		arr.y = 0.0
		if arr.length() >= ARRASTRE_MINIMO * Terreno3D.casilla:
			return arr.normalized()
	var de_ti: Vector3 = (_origen_fijo if _fijado else _origen_vivo) - yo
	de_ti.y = 0.0
	if de_ti.length() > 0.2:
		return de_ti.normalized()
	var al_puntero: Vector3 = _punto_vivo - yo         # nace en ti: sale hacia donde señala el ratón
	al_puntero.y = 0.0
	if al_puntero.length() > 0.2:
		return al_puntero.normalized()
	var m: Vector3 = jugador.call("mirada")
	return m if m.length() > 0.01 else Vector3(0, 0, 1)


## La mochila llama aquí al pulsar una poción (el nodo "player" es el lanzador; el que bebe es el jugador).
func usar_pocion() -> void:
	if jugador != null:
		jugador.call("usar_pocion")


var _periodo_imagen := 0.0

func _process(delta: float) -> void:
	if Engine.time_scale > 0.0 and delta > 0.0:
		_periodo_imagen = delta / Engine.time_scale
	if libro_abierto() and hay_combate_que_impide_libro():
		# 5/11: empezó el combate con el libro abierto: se cierra sin lanzar la página (el lanzamiento rápido sigue en 1/2/3).
		libro.call("cerrar_sin_lanzar")
		_rechazar_libro_en_combate()
	if libro_abierto():
		if get_tree().paused:
			get_tree().paused = false        # 5.2: el libro de spellbook.gd pausa; aquí solo se ralentiza
	elif _libro_lento:
		_fin_libro_lento()                   # cerrado por otro camino (sin lanzar)
	if get_tree().paused:
		return                               # pausa real (muerte, victoria): nada se mueve
	_vigilar_tecla_sujeta()
	_atender_buffer(delta)
	if Terreno3D.agua_sim != null:
		Terreno3D.agua_sim.paso(delta)                 # avanza en pasos fijos por dentro; con el libro abierto va más lento, como todo
		for cb in Terreno3D.agua_sim.cambios():
			agua_cambio.emit(cb["c"], cb["agua"])
			Terreno3D._avisar(cb["c"], "agua")       # M2: lo mismo, para quien escuche a Mundo3D
		procesar_cambios_hielo()             # 11.13: el hielo que se suelta solo al acabar su tiempo
		vigilar_presos()                     # 11.15: grietas en la costra cuando al hielo le queda poco
	ReaccionesSuelo3D.sincronizar_hierba(mundo)      # 21/10: «quemada» de la hierba que arde (y se quita si el agua la apaga)
	super._process(delta)
	if conjurando:
		_t_conjuro += delta
	_avanzar_caducidades(delta)
	_avanzar_haz_sostenido(delta)
	if modo_lanzar:
		if Time.get_ticks_msec() - _ms_modo > int(TIEMPO_MAX_MODO * 1000.0):
			avisar("Lanzamiento cancelado")
			_cancelar_modo()
			return
		if _rapido:
			_actualizar_raton_rapido()      # A1: ella se mueve aunque el ratón esté quieto: origen y previsualización se recalculan cada fotograma
			_avanzar_sobrecarga(delta)      # C1
			if not modo_lanzar:
				return                      # 28/12: el chorro ha salido solo (`HAZ_MANTENIDO`)
		_pintar_marcadores()
		if jugador != null:
			jugador.call("mirar_hacia", _direccion_actual())


## C1: ¿se puede pagar el doble de tinta de la página preparada `datos`? Sin tinta (laboratorios y pruebas sin barra) siempre.
func puede_sobrecargar(datos: Dictionary) -> bool:
	if datos.is_empty():
		return false
	if tinta == null:
		return true
	var elemento: String = Objetos.elemento_de(datos["rune"] as RuneData)
	return tinta.puede_pagar((datos["receta"] as Receta3D).forma(), _coste_de(datos) * TINTA_SOBRECARGA, elemento)


## C1: cada fotograma del lanzamiento rápido. Cuenta el tiempo REAL que lleva la tecla (el reloj del juego va a `TIEMPO_PAGINA`), pinta el anillo y el arco de la página y, al cruzar `T_SOBRECARGA`,
## marca la página como sobrecargada (`_preparado["sobrecarga"]`, que la previsión y `lanzar_ahora` leen) con su pulso y su temblor; sin tinta para el doble avisa UNA vez y no marca nada.
func _avanzar_sobrecarga(delta: float) -> void:
	if _preparado.is_empty():
		return
	var antes: float = t_mantener
	t_mantener += delta / maxf(Engine.time_scale, 0.05)
	if _tecla_sujeta >= 0 and _tecla_sujeta == _pagina_rapida:
		# 28/12 · HAZ MANTENIDO: el chorro no se sobrecarga ni pinta anillo; sale solo al cruzar el umbral (una vez: si `_soltar` se niega, no se reintenta).
		if antes < Hechizo.HAZ_MANTENIDO_SALE_S and t_mantener >= Hechizo.HAZ_MANTENIDO_SALE_S:
			_soltar()
		return
	var cruza: bool = antes < T_SOBRECARGA and t_mantener >= T_SOBRECARGA
	if cruza:
		if puede_sobrecargar(_preparado):
			_preparado["sobrecarga"] = true
			if fx != null and is_instance_valid(fx):
				fx.temblor(TEMBLOR_SOBRECARGA)
			Sfx.play(self, "logro_pista")
			PlayLog.event("sobrecarga_lista", {"pagina": int(_preparado["indice"]) + 1})
		else:
			_preparado["sobrecarga"] = false
			avisar(AVISO_SIN_TINTA_SOBRECARGA)
			_feedback(AVISO_SIN_TINTA_SOBRECARGA)
	var lista: bool = bool(_preparado.get("sobrecarga", false))
	var fraccion: float = clampf(t_mantener / T_SOBRECARGA, 0.0, 1.0)
	if _apuntado != null and is_instance_valid(_apuntado) and jugador != null and jugador.is_inside_tree():
		_apuntado.carga(fraccion, lista, jugador.global_position, lista or t_mantener < T_SOBRECARGA)
	if _page_hud != null and is_instance_valid(_page_hud) and _page_hud.has_method("sobrecarga"):
		_page_hud.call("sobrecarga", _pagina_rapida, fraccion, lista)


## 10/12 · HAZ SOSTENIDO: el haz recién lanzado en rápido abre su ventana (lo que se ve: `HAZ_DURA_S` + permanencia) durante la que volver a pulsar su tecla lo sostiene.
func _abrir_ventana_haz(datos: Dictionary, hechizo: Hechizo, origen: Vector3, dir: Vector3, vivo: HechizoVivo) -> void:
	if vivo.haz_resultado.is_empty():
		return
	var rune: RuneData = datos["rune"]
	var coste: float = tinta.coste_efectivo(_coste_de(datos), Objetos.elemento_de(rune)) if tinta != null else _coste_de(datos)      # sin sobrecarga: `_coste_de` es el de la página
	var res: Dictionary = vivo.haz_resultado
	_haz_sost = {"pagina": int(datos["indice"]), "hechizo": hechizo.copiar(), "datos": datos, "origen": origen, "dir": dir, "vivo": vivo, "ventana": Hechizo.HAZ_DURA_S + hechizo.permanencia,
		"receptores_calor": vivo.receptores_calor, "calor_s": Hechizo.HAZ_CALIENTA_S if Hechizo.HAZ_MANTENIDO else 0.0,      # 28/12: lo que se ve, calienta
		"activo": false, "estado": {"tocados": res["tocados"], "celdas": res["celdas"], "rumbos": res["rumbos"], "vida": Hechizo.HAZ_SOSTENIDO_PASO_S + MARGEN_PASO_HAZ_S}, "pedido": hechizo.alcance_haz,
		"largo": float(res.get("largo_cas", 0.0)), "t": 0.0, "t_paso": 0.0, "coste_s": coste * Hechizo.HAZ_SOSTENIDO_TINTA_S, "linaje": vivo.linaje}


## Pulsar otra vez la tecla del haz que se ve: empieza a sostenerlo. Devuelve false si no se puede (la jugadora está ocupada o herida): entonces la pulsación sigue su camino de siempre.
func _empezar_haz_sostenido() -> bool:
	if jugador != null and (String(jugador.call("motivo_corte_haz")) != "" or libro_abierto()):
		return false
	if tinta != null and tinta.actual <= 0.0 and float(_haz_sost["coste_s"]) > 0.0:
		return false
	_haz_sost["activo"] = true
	PlayLog.event("haz_sostenido_empieza", {"pagina": int(_haz_sost["pagina"]) + 1})
	return true


## Cada fotograma: la ventana de un haz que aún se ve (se cierra sola) y, si se sostiene, el cobro de tinta, el largo, el golpe de las casillas nuevas y el dibujo. Ver el bloque `AVISO_HAZ_SIN_TINTA`.
func _avanzar_haz_sostenido(delta: float) -> void:
	if _haz_sost.is_empty():
		return
	if not bool(_haz_sost["activo"]):
		# 28/12 · HAZ MANTENIDO: el chorro recién lanzado calienta sus primeros `HAZ_CALIENTA_S` s (al sostenerlo, calientan los pasos y esto ya no suma).
		var calor_s: float = float(_haz_sost.get("calor_s", 0.0))
		if calor_s > 0.0 and not (jugador != null and bool(jugador.get("muerto"))):
			var trozo: float = minf(delta, calor_s)
			_haz_sost["calor_s"] = calor_s - trozo
			_calentar_tocados(trozo)
			if _haz_sost.is_empty():
				return
		_haz_sost["ventana"] = float(_haz_sost["ventana"]) - delta
		if float(_haz_sost["ventana"]) <= 0.0 or (jugador != null and bool(jugador.get("muerto"))):
			_haz_sost = {}
		return
	var motivo: String = String(jugador.call("motivo_corte_haz")) if jugador != null else ""
	if motivo == "" and libro_abierto():
		motivo = "bloqueo"
	if motivo != "":
		_terminar_haz_sostenido(motivo)
		return
	# El coste, el gesto y la dosis comparten el intervalo efectivamente sostenido.
	var dt := minf(delta, maxf(0.0, Hechizo.HAZ_SOSTENIDO_MAX_S - float(_haz_sost["t"])))
	var coste := float(_haz_sost["coste_s"])
	var sin_tinta := tinta != null and coste > 0.0 and tinta.actual <= coste * dt
	if sin_tinta:
		dt = maxf(0.0, tinta.actual / coste)
	if tinta != null and dt > 0.0:
		tinta.actual = maxf(0.0, tinta.actual - coste * dt)
		tinta._espera = Tinta.ESPERA_TRAS_GASTAR
		tinta.cambiada.emit()
	if jugador != null and dt > 0.0:
		jugador.call("mantener_haz_sostenido", dt)
	_haz_sost["t"] = float(_haz_sost["t"]) + dt
	_haz_sost["pedido"] = minf(float(_haz_sost["pedido"]) + Hechizo.HAZ_SOSTENIDO_CRECE * dt, Hechizo.HAZ_SOSTENIDO_MAX * (_haz_sost["hechizo"] as Hechizo).factor_haz())
	# El trazo se renueva cada cuarto de segundo. Repartir el fotograma que
	# cruza un límite conserva el sobrante y evita regalar calor al pulsar.
	var pendiente := dt
	while pendiente > 0.0000001:
		if float(_haz_sost["t_paso"]) <= 0.0000001:
			_haz_sost["t_paso"] = maxf(0.001, Hechizo.HAZ_SOSTENIDO_PASO_S)
			_emitir_paso_haz(false)
			_llenar_con_haz(Hechizo.HAZ_SOSTENIDO_PASO_S)
			_empujar_con_puas()
		var tramo := minf(pendiente, float(_haz_sost["t_paso"]))
		_haz_sost["t_paso"] = float(_haz_sost["t_paso"]) - tramo
		pendiente -= tramo
		_calentar_tocados(tramo)
		if _haz_sost.is_empty():
			return
	if sin_tinta:
		_terminar_haz_sostenido("tinta")
	elif float(_haz_sost["t"]) >= Hechizo.HAZ_SOSTENIDO_MAX_S - 0.0000001:
		_terminar_haz_sostenido("tope")


## Un paso del haz: otro HechizoVivo con el largo pedido que materializa el haz desde el mismo origen y la misma dirección (golpea y marca solo lo nuevo; ver `HechizoVivo.crear`). `final`: el último, que se ve lo de siempre.
func _emitir_paso_haz(final: bool) -> void:
	var hz: Hechizo = _con_cambios((_haz_sost["hechizo"] as Hechizo).copiar())
	hz.haz_alcance_fijo = float(_haz_sost["pedido"])
	var estado: Dictionary = _haz_sost["estado"]
	var vida_final: float = DIBUJO_FINAL_MANTENIDO_S if Hechizo.HAZ_MANTENIDO else Hechizo.HAZ_DURA_S + hz.permanencia      # 28/12: el último dibujo no calienta: que no se vea mucho
	estado["vida"] = vida_final if final else (Hechizo.HAZ_SOSTENIDO_PASO_S + MARGEN_PASO_HAZ_S)
	if final and Hechizo.HAZ_MANTENIDO:
		hz.set_meta(VfxToyJuego.META_VIDA_EXACTA, true)      # si no, el dibujo lo alarga a lo que tarda en nacer
	var paso: HechizoVivo = HechizoVivo.crear(hz, _haz_sost["origen"] as Vector3, _haz_sost["dir"] as Vector3, self, _haz_sost["linaje"] as HechizoVivo.Linaje, {}, false, 0, estado)
	_haz_sost["receptores_calor"] = paso.receptores_calor
	_haz_sost["tapados"] = paso.haz_resultado.get("tapados", {})          # 27/12: detrás de un escudo (`HechizoVivo.HAZ_CORTA_EN_ESCUDO`)
	if not paso.haz_resultado.is_empty():
		_haz_sost["largo"] = float(paso.haz_resultado.get("largo_cas", _haz_sost["largo"]))
	if not final and hz.es_haz_corto():             # el último dibujo, al soltar, no es un paso pagado
		_pulsar_haz_corto(hz, paso)


## 27/12/2026 (Pablo: el haz corto hace daño sostenido; `Hechizo.HAZ_CORTO`): un pulso a cada enemigo que este paso del sostén toca y que ya había cobrado el golpe inicial
## (`HechizoVivo.enemigos_en_haz`). Es daño continuo, como los pulsos de una zona: pasa por R y no por la defensa, el escudo de frente y la absorción del limo lo paran, y no corta el ataque del enemigo.
func _pulsar_haz_corto(hz: Hechizo, paso: HechizoVivo) -> void:
	var d: Vector3 = _haz_sost["dir"] as Vector3
	d = Vector3(d.x, 0.0, d.z).normalized()
	var puntos: float = Hechizo.HAZ_DANO_SOSTENIDO_S * Hechizo.HAZ_SOSTENIDO_PASO_S * hz.mult_efecto_haz()
	var elemento: String = String(hz.elemento)
	var rumbos: Dictionary = paso.haz_resultado.get("rumbos", {})
	for id in paso.enemigos_en_haz:
		var e := instance_from_id(int(id)) as Node
		if not is_instance_valid(e) or e.is_queued_for_deletion() or bool(e.get("muerto")):
			continue
		if e.has_method("escudo_cubre") and bool(e.call("escudo_cubre", rumbos.get(id, d))):      # de cara al tramo que lo tocó (el haz puede venir de un rebote)
			continue
		if e.has_method("absorbe_pulso") and bool(e.call("absorbe_pulso", elemento, puntos)):
			continue
		var r: float = float(e.call("multiplicador", elemento)) if e.has_method("multiplicador") else 1.0
		var antes: float = float(e.get("health")) if e.get("health") != null else 0.0
		e.set("_num_elemento", elemento)
		e.set("_dano_continuo", true)               # como los tics de quemadura y veneno: `INTERRUPCION_CONTINUO`
		e.call("receive_damage", Dano.continuo(puntos, r))
		e.set("_dano_continuo", false)
		var quitado: float = maxf(0.0, antes - float(e.get("health"))) if e.get("health") != null else 0.0
		if quitado > 0.0:
			_haz_sost["dano_total"] = float(_haz_sost.get("dano_total", 0.0)) + quitado
			var dados: Dictionary = _haz_sost.get("dados", {})
			dados[id] = true
			_haz_sost["dados"] = dados


## Solo el contacto vigente aporta calor. El historial de daño sigue intacto.
func _calentar_tocados(segundos: float) -> void:
	var receptores: Dictionary = _haz_sost.get("receptores_calor", {})
	if receptores.is_empty():
		return
	var hz: Hechizo = _haz_sost["hechizo"] as Hechizo
	var calor := segundos * hz.mult_efecto_haz()
	for id in receptores:
		var obj := instance_from_id(int(id)) as Node3D
		if not is_instance_valid(obj) or not obj.is_inside_tree() or obj.is_queued_for_deletion() or HechizoVivo.fuera_de_juego(obj):
			continue
		if Terreno3D.celda_de(obj.global_position) == receptores[id]:
			obj.call("calentar", calor, hz.elemento)


## 18/12/2026 · EL HAZ DE AGUA LLENA (Pablo: «con agua, llenar de agua un sitio»; láminas «El cubo del contrapeso» y «El cofre en el foso»). En cada paso del sostén:
##   · lo que el haz ya tocó y tenga `llenar_chorro(segundos, elemento)` (el cubo con `chorro=`) recibe los segundos del paso;
##   · y echa `Hechizo.HAZ_AGUA_U3_S` u³/s en la simulación del agua, repartidos entre las casillas MÁS HONDAS de su recorrido, solo si son más bajas que el suelo de la
##     jugadora (un foso, una cuenca, un hoyo): sobre suelo llano no echa nada (moja, como siempre). Cada ᛁ de más multiplica, como el calor.
func _llenar_con_haz(segundos: float) -> void:
	var hz: Hechizo = _haz_sost["hechizo"] as Hechizo
	var elemento: String = String(hz.elemento)
	if elemento != "agua":
		return
	var mult: float = hz.mult_efecto_haz()
	var estado: Dictionary = _haz_sost.get("estado", {})
	for id in (estado.get("tocados", {}) as Dictionary).keys():
		var obj: Object = instance_from_id(int(id))
		if obj != null and is_instance_valid(obj) and obj.has_method("llenar_chorro"):
			obj.call("llenar_chorro", segundos * mult, elemento)
	if Terreno3D.agua_sim == null:
		return
	var c0: Vector2i = Terreno3D.celda_de(_haz_sost["origen"] as Vector3)
	var y0: float = Terreno3D.y_pies(c0) if Terreno3D.en_mapa(c0) else (_haz_sost["origen"] as Vector3).y
	var hondas: Array = []
	var y_min: float = y0 - HAZ_AGUA_HONDO_U
	for c in (estado.get("celdas", {}) as Dictionary).keys():
		var cc: Vector2i = c
		if cc == c0 or not Terreno3D.en_mapa(cc):
			continue
		var y: float = Terreno3D.y_pies(cc)
		if y < y_min - 0.05:
			y_min = y
			hondas = [cc]
		elif absf(y - y_min) <= 0.05:
			hondas.append(cc)
	if hondas.is_empty():
		return
	var vol: float = Hechizo.HAZ_AGUA_U3_S * segundos * mult / float(hondas.size())
	HechizoVivo.echar_en_pozo(hondas, 0.0)      # 23/12: el pozo retiene lo que le echa el haz
	for c in hondas:
		Terreno3D.agua_sim.anadir(Terreno3D.centro_de(c as Vector2i, Terreno3D.y_pies(c as Vector2i)), vol)
	vertido_haz += vol * float(hondas.size())

## 18/12/2026 · LAS PÚAS SOSTENIDAS SIGUEN EMPUJANDO (Pablo acepta la regla del haz sostenido: «tierra: cada paso vuelve a empujar lo de la línea»). En cada paso del sostén
## de un haz de tierra, los enemigos que ya tocó y siguen vivos reciben otro empujón en la dirección del haz, SIN daño (`HAZ_PUAS_EMPUJE_PASO` de su `fuerza_golpe`). Las rocas de la
## línea las vuelve a empujar el propio paso (`HechizoVivo._haz_empuja_rocas`).
func _empujar_con_puas() -> void:
	var hz: Hechizo = _haz_sost["hechizo"] as Hechizo
	if String(hz.elemento) != "tierra":
		return
	var d: Vector3 = _haz_sost["dir"] as Vector3
	d = Vector3(d.x, 0.0, d.z)
	if d.length() < 0.001:
		return
	d = d.normalized()
	var rumbos: Dictionary = (_haz_sost.get("estado", {}) as Dictionary).get("rumbos", {})
	for id in ((_haz_sost.get("estado", {}) as Dictionary).get("tocados", {}) as Dictionary).keys():
		if (_haz_sost.get("tapados", {}) as Dictionary).has(id):
			continue                                   # 27/12: las púas no le llegan: un escudo las para
		var obj: Object = instance_from_id(int(id))
		if obj != null and is_instance_valid(obj) and obj is Node and (obj as Node).is_in_group("combate3d") and not bool(obj.get("muerto")) and obj.has_method("push"):
			obj.set("_empuje_ligero", Combate3D.golpe_ligero(hz))      # 27/12 R2/R5
			obj.call("push", rumbos.get(id, d), hz.fuerza_golpe * HAZ_PUAS_EMPUJE_PASO, true)      # 26/12: hacia donde iba el tramo que lo tocó
			obj.set("_empuje_ligero", false)

const HAZ_PUAS_EMPUJE_PASO: float = 0.5   ## fracción de la `fuerza_golpe` de la tierra con que empuja cada paso de las púas sostenidas (sin daño)
const HAZ_AGUA_HONDO_U: float = 0.2     ## u: una casilla del recorrido es «honda» (recibe el agua del haz) si su suelo está al menos esto por debajo del de la jugadora
var vertido_haz: float = 0.0             ## u³ que ha echado el haz de agua sostenido en la simulación (las pruebas)


## Acaba el sostén (`motivo`: suelta | tinta | tope | golpe | bloqueo): un último dibujo con el largo final, que se ve lo de siempre, y la jugadora acaba el gesto.
func _terminar_haz_sostenido(motivo: String) -> void:
	if _haz_sost.is_empty():
		return
	var hs: Dictionary = _haz_sost
	if not (jugador != null and bool(jugador.get("muerto"))):
		_emitir_paso_haz(true)
	_haz_sost = {}
	if motivo == "tinta":
		_negar(int(hs["pagina"]), AVISO_HAZ_SIN_TINTA, COLOR_AVISO_TINTA, COLOR_BORDE_TINTA)
	if jugador != null:
		jugador.call("soltar_haz_sostenido", Hechizo.HAZ_DURA_S)
	var datos_fin: Dictionary = {"pagina": int(hs["pagina"]) + 1, "largo_cas": snappedf(float(hs["largo"]), 0.01), "s": snappedf(float(hs["t"]), 0.01), "motivo": motivo}
	if hs.has("dados"):                             # 27/12 (`HAZ_CORTO`): lo que repartieron los pulsos
		datos_fin["elemento"] = String((hs["hechizo"] as Hechizo).elemento)
		datos_fin["dano_sostenido"] = snappedf(float(hs["dano_total"]), 0.1)
		datos_fin["enemigos"] = (hs["dados"] as Dictionary).size()
	PlayLog.event("haz_sostenido_fin", datos_fin)


func _soltar() -> void:
	var origen: Vector3 = _origen_fijo if _fijado else _origen_vivo
	var dir: Vector3 = _direccion_actual()
	var datos: Dictionary = _preparado
	# Un sólido quieto que no cabe donde apuntas se avisa y se SIGUE apuntando (sin salir del modo, sin cobrar): el jugador reapunta o cancela.
	if not datos.is_empty():
		var motivo: String = rechazo_de_construccion(datos, origen, dir)
		if motivo != "":
			_avisar_sin_construir(motivo)
			if _rapido:
				_cancelar_modo()          # A1: la tecla sigue pulsada, pero no se sigue apuntando: se cancela (no cobra) y soltarla luego no hace nada
			else:
				_fijado = false
			return
	if _rapido and not datos.is_empty():
		datos["haz_sostenible"] = true            # 10/12 · HAZ SOSTENIDO: solo el lanzamiento rápido (como la sobrecarga); `_disparar` abre la ventana si lo que sale es un haz
	_salir_modo(not datos.is_empty())
	_preparado = {}
	if datos.is_empty():
		return
	if not lanzar_ahora(datos, origen, dir, true):
		_sujetar_tecla(-1)


## El aviso de «ahí no se puede construir» (también en `feedback_text`, que es lo que leen las pruebas y los escenarios).
func _avisar_sin_construir(motivo: String) -> void:
	var texto: String = "Ahí no se puede construir: %s" % motivo
	feedback_text = texto
	avisar(texto, COLOR_AVISO_NO)
	Sfx.play(self, "sello_no")      # 7/12 (gamefeel tanda 2): un solo sonido de fallo (`no_puedes` ya no suena aparte)
	Sensacion3D.no_puedes(self, int(_preparado.get("indice", _pagina_rapida)))
	PlayLog.event("cast_rechazado_construccion", {"motivo": motivo})


## CONJURO UAL (25/11, Pablo: «para la flecha + fuego (hechizos de movimiento) usa en bucle el conjunto UAL conjuro 1, 2, 3 y 4»): elementos con los que un hechizo con
## FLECHA se apunta y se lanza con las cuatro fases del conjuro de Quaternius (Pj3D.apuntar_conjuro / lanzar_conjuro) en vez de readandwrite + el clip de la forma.
## Para dárselo a otro elemento basta añadirlo aquí.
## 9/12 (Pablo): flecha + fuego pasa al gesto Empuje; el conjuro UAL queda sin uso (el código se conserva: basta volver a poner "fuego").
const CONJURO_UAL_ELEMENTOS: PackedStringArray = []


static func usa_conjuro_ual(receta: Receta3D, elemento: String) -> bool:
	return receta != null and CONJURO_UAL_ELEMENTOS.has(elemento) and int(receta.contadores.get("flecha", 0)) > 0


## Lo que pasa al soltar: animación, cobro, recarga y (tras el conjuro, si lo hay) el disparo. Público para las pruebas.
## `con_conjuro` false = el disparo sale en el mismo fotograma, como antes de la Fase 14.5.
## Devuelve false si un sólido quieto no cabe donde nace (aviso y NADA se cobra: ni tinta ni recarga); true si se lanzó.
func lanzar_ahora(datos: Dictionary, origen: Vector3, dir: Vector3, con_conjuro: bool = false) -> bool:
	var motivo_no: String = rechazo_de_construccion(datos, origen, dir)
	if motivo_no != "":
		_avisar_sin_construir(motivo_no)
		return false
	var receta: Receta3D = datos["receta"]
	var rune: RuneData = datos["rune"]
	var indice: int = int(datos["indice"])
	var elemento: String = Objetos.elemento_de(rune)
	var forma: String = receta.forma()
	_cast_point = {}
	if jugador != null:
		jugador.call("mirar_hacia", dir)
		var gesto: Dictionary = gesto_de(receta, rune)
		var punto: String = String(gesto["punto"])
		jugador.call("lanzar_clip", elemento, receta.forma_vfx(), punto, float(gesto["sostener"]), bool(gesto["conjuro"]))
		var activo: String = String(jugador.call("punto_cast")) if jugador.has_method("punto_cast") else ""
		if activo != "":
			_cast_point = {"id": activo, "origen": String(CastPoints.datos(activo)["origen"]), "dir": dir, "origen_mundo": origen, "elemento": elemento}

	# C1: la sobrecarga cuesta el doble. Se vuelve a comprobar AQUÍ (el único sitio del cobro): si entre el anillo y soltar la tinta bajó, sale normal con su aviso y se cobra lo de siempre.
	if bool(datos.get("sobrecarga", false)) and not puede_sobrecargar(datos):
		datos = datos.duplicate()
		datos["sobrecarga"] = false
		avisar(AVISO_SIN_TINTA_SOBRECARGA)
		_feedback(AVISO_SIN_TINTA_SOBRECARGA)
	var factor_tinta: float = TINTA_SOBRECARGA if bool(datos.get("sobrecarga", false)) else 1.0
	# 6/12: lo que había ANTES de cobrar, por si la voltereta cancela el conjuro (`cancelar_conjuro` lo devuelve tal cual).
	_conjuro_pago = {"indice": indice, "elemento": elemento, "cd_total": cooldown_total[indice], "cd_left": cooldown_left[indice]}
	if tinta != null:
		_conjuro_pago["tinta"] = tinta.actual
		_conjuro_pago["frascos"] = tinta.frascos
		_conjuro_pago["pigmento"] = tinta.pigmento
		tinta.gastar(forma, _coste_de(datos) * factor_tinta, elemento)       # E1: con el elemento, para la rebaja del pigmento

	# Recarga y coste al SOLTAR: durante el conjuro la página ya no se puede volver a lanzar.
	cooldown_total[indice] = _recarga_de(datos)
	cooldown_left[indice] = _recarga_de(datos)

	var tiempos: Array = tiempos_conjuro(elemento)
	# 31/10 (REV 01, ⧖ carga: «el hechizo se debe sostener en la mano durante el retraso»): con conjuro, el `retardo` se pasa con la forma creciendo en la mano y el hechizo sale ya sin esperar
	# (`_disparar` le quita el retardo). Sin conjuro (laboratorios, pruebas), lo espera `HechizoVivo` como antes.
	var carga: float = 0.0
	if con_conjuro and conjuro_activo and is_inside_tree():
		var hc: Hechizo = hechizo_de(datos)
		carga = hc.retardo if hc != null else 0.0
		conjuro_actual = {"hechizo": hc, "carga": carga}      # A1: lo que `VfxToyJuego` necesita para la carga de la mano (el Hechizo y los s de ⧖ carga)
	if carga > 0.0:
		datos = datos.duplicate()
		datos["carga_en_mano"] = carga
		tiempos = [tiempos[0], tiempos[1], float(tiempos[2]) + carga]
	if con_conjuro and conjuro_activo and is_inside_tree():
		var h_prev: Hechizo = _con_cambios(hechizo_de(datos))
		var origen_prev: Vector3 = origen
		var dir_prev: Vector3 = dir
		if h_prev != null and h_prev.toque:      # 7/12/2026 (Pablo, D02): el toque se prepara sobre su casilla
			var del_toque: Dictionary = ajustar_toque(h_prev, origen, dir)
			origen_prev = del_toque["centro"]
			dir_prev = del_toque["dir"]
		_mostrar_prevision_casteo(h_prev, origen_prev, dir_prev, true, true)
	if con_conjuro and conjuro_activo and is_inside_tree() and not _cast_point.is_empty() and conjuro_escala > 0.0:
		_conjurar_punto(datos, origen, dir)       # el clip manda: el hechizo nace en el `instante` del cast point
	elif con_conjuro and conjuro_activo and is_inside_tree() and (float(tiempos[0]) + float(tiempos[1]) + float(tiempos[2])) > 0.0:
		_conjurar(datos, origen, dir, tiempos)    # sin clip de cast point: el reloj de RETARDO_CONJURO, como antes
	else:
		_disparar(datos, origen, dir, 0.0)
	return true


## El gesto con que se lanza la receta: {punto: variación de CastPoints («» = sin cast point), sostener: s que se sostiene (un haz; −1 = el de la tabla), conjuro: el conjuro UAL}.
## Lo usan `lanzar_ahora` y, desde el 9/12, el apuntado (el casteo con el libro apunta ya con la variante del hechizo: frente, arriba o suelo).
func gesto_de(receta: Receta3D, rune: RuneData) -> Dictionary:
	var elemento: String = Objetos.elemento_de(rune)
	# T-CP1: el cast point sale del nombre DERIVADO de la receta (x_mano · alto · abajo → variación de CastPoints). Sin variación o sin clip: como siempre.
	# 7/12: si no, de la FAMILIA VFX del hechizo (bola, zona, pilar, muro, barrera, onda, haz: `CastPoints.POR_FAMILIA`), la misma figura con la que se dibuja.
	var nombre_gesto: String = String(receta.geo().get("nombre", ""))
	var h_gesto: Hechizo = receta.hechizo(rune)
	var punto: String = CastPoints.variacion_de_hechizo(h_gesto, nombre_gesto)
	# 19/11 (Pablo): un HAZ se lanza con la mano extendida (CastPoints.HAZ) y el gesto se SOSTIENE lo que dura el haz (Hechizo.HAZ_DURA_S + su permanencia).
	var sostener_gesto: float = -1.0
	var punto_haz: String = CastPoints.variacion_haz()
	var es_haz: bool = GESTO_HAZ and h_gesto != null and h_gesto.haz and punto_haz != ""
	if es_haz:
		punto = punto_haz
		sostener_gesto = Hechizo.HAZ_DURA_S + h_gesto.permanencia
	elif h_gesto != null and h_gesto.haz:
		punto = CastPoints.variacion_de(nombre_gesto)       # un haz sin su gesto propio sale con el de su nombre derivado, como antes
	# 25/11: flecha + fuego se lanza con el conjuro UAL (soltar → salir), sin cast point; un haz conserva su gesto sostenido.
	var conjuro: bool = usa_conjuro_ual(receta, elemento) and not es_haz
	if conjuro:
		punto = ""
	return {"punto": punto, "sostener": sostener_gesto, "conjuro": conjuro}


## 6/12 (tanda 1): corta el conjuro en marcha ANTES de que salga el hechizo y devuelve lo cobrado al soltar (tinta, frascos, pigmento y recarga de la página, tal como
## estaban). Devuelve si canceló algo. La fase «runa» que emite es la que ya usan ConjuroVfx3D y VfxToyJuego para retirar lo que quedara de un conjuro sin disparar.
func cancelar_conjuro() -> bool:
	if not CANCELA_CONJURO or not conjurando or _conjuro_pago.is_empty():
		return false
	var p: Dictionary = _conjuro_pago
	_conjuro_pago = {}
	_conjuro_serie += 1
	conjurando = false
	_sujetar_tecla(-1)
	conjuro_actual = {}
	var indice: int = int(p["indice"])
	if indice >= 0 and indice < cooldown_left.size():
		cooldown_total[indice] = float(p["cd_total"])
		cooldown_left[indice] = float(p["cd_left"])
	if tinta != null and p.has("tinta"):
		tinta.actual = float(p["tinta"])
		if tinta.frascos != int(p["frascos"]):
			tinta.frascos = int(p["frascos"])
			tinta._guardar_frascos()
		if tinta.pigmento != p["pigmento"]:
			tinta.pigmento = p["pigmento"]          # el pigmento de carga que este hechizo había gastado vuelve a estar cargado
			tinta._vuelo = ""                       # (y deja de estar «en vuelo»: no vale dos veces)
			tinta._t_vuelo = 0.0
		tinta.cambiada.emit()
	conjuro_fase.emit("runa", String(p["elemento"]), _pos_mano())
	avisar("Cancelado", Color(0.8, 0.85, 0.9))
	PlayLog.event("conjuro", {"pagina": indice + 1, "elemento": String(p["elemento"]), "cancelado": true, "a_los": snappedf(_t_conjuro, 0.01)})
	return true


## Los tres tiempos [runa, voluta, forma] de un elemento, ya con `conjuro_escala`.
func tiempos_conjuro(elemento: String) -> Array:
	var base: Array = RETARDO_CONJURO.get(elemento, RETARDO_CONJURO["defecto"])
	var k: float = maxf(conjuro_escala, 0.0)
	return [float(base[0]) * k, float(base[1]) * k, float(base[2]) * k]


## Segundos que pasan entre soltar y que salga el hechizo (la suma de los tres tiempos).
func retardo_total(elemento: String) -> float:
	var t: Array = tiempos_conjuro(elemento)
	return float(t[0]) + float(t[1]) + float(t[2])


## La animación libera la flecha en el primer fotograma que alcanza el instante.
## Al soltar se restaura la escala previa al apuntado. El farol sigue en marcha.
func espera_guia_buscar(h: Hechizo, receta: Receta3D) -> float:
	if not modo_lanzar or not conjuro_activo:
		return 0.0
	var t := retardo_total(h.elemento)
	if conjuro_escala > 0.0 and jugador != null and not usa_conjuro_ual(receta,h.elemento):
		var id := CastPoints.variacion_de_hechizo(h, String(receta.geo().get("nombre","")))
		var instante := float(CastPoints.datos(id).get("t_disparo",0.0))
		if instante > 0.0:
			t = instante * CastPoints.escala_tiempo(h.elemento)
	var frame := _periodo_imagen * (_ts_antes if _ts_antes > 0.0 else 1.0)
	var tick := 1.0 / Engine.physics_ticks_per_second
	if frame > tick * 1.5 and frame < 0.1:
		t = ceilf(t / frame - 0.0001) * frame
	return t


## La secuencia. Usa temporizadores que respetan la pausa y el `time_scale` (como todo lo del mundo).
func _conjurar(datos: Dictionary, origen: Vector3, dir: Vector3, tiempos: Array) -> void:
	var rune: RuneData = datos["rune"]
	var elemento: String = Objetos.elemento_de(rune)
	var indice: int = int(datos["indice"])
	var color: Color = rune.color
	_t_conjuro = 0.0
	conjurando = true
	_conjuro_serie += 1
	var serie: int = _conjuro_serie              # 6/12: si `cancelar_conjuro` la cambia, esta corrutina se retira sin disparar
	tiempos_fase_actual = [float(tiempos[0]), float(tiempos[1]), float(tiempos[2])]
	# 1. La runa brilla en la página.
	conjuro_fase.emit("runa", elemento, _pos_mano())
	_sonar_fase_v2("carga", elemento)
	if _page_hud != null and _page_hud.has_method("destello"):
		_page_hud.call("destello", indice, float(tiempos[0]) + 0.15)
	await get_tree().create_timer(float(tiempos[0]), false).timeout
	if serie != _conjuro_serie:
		return
	# 2. La voluta del libro a la mano.
	var libro_p: Vector3 = _pos_libro()
	conjuro_fase.emit("voluta", elemento, libro_p)
	if not VfxToyJuego.usa_cast_propio(elemento) and not _tinta_sustituye_voluta():
		_voluta(libro_p, color, float(tiempos[1]))
	await get_tree().create_timer(float(tiempos[1]), false).timeout
	if serie != _conjuro_serie:
		return
	# 3. La forma se crece en la mano.
	var mano: Vector3 = _pos_mano()
	conjuro_fase.emit("forma", elemento, mano)
	var esfera: MeshInstance3D = null if forma_externa else _forma_en_mano(mano, color, float(tiempos[2]))
	await get_tree().create_timer(float(tiempos[2]), false).timeout
	if is_instance_valid(esfera):
		esfera.queue_free()
	if serie != _conjuro_serie:
		return
	conjurando = false
	_conjuro_pago = {}
	# Si el jugador murió mientras conjuraba, no sale nada (la tinta ya se gastó: se anota).
	if jugador != null and bool(jugador.get("muerto")):
		PlayLog.event("conjuro", {"pagina": indice + 1, "elemento": datos["elemento_nombre"], "interrumpido": true})
		return
	_disparar(datos, origen, dir, _t_conjuro)


## T-CP1: el conjuro cuando hay cast point. Las tres anticipaciones (runa, voluta, forma) se reparten el tiempo que tarda el CLIP en llegar a su `instante`
## (CastPoints: `anticipacion`) y el disparo NO sale por reloj sino cuando el clip llega a ese instante, mirado fotograma a fotograma (el reloj solo es el
## respaldo: si el clip no avanza —pausa, sin esqueleto— sale al acabar el tiempo previsto + 0,6 s). `conjuro_fase` lleva la posición del cast point
## en «forma» (la mano libre, sobre la cabeza o a los pies), que es donde crece la forma.
func _conjurar_punto(datos: Dictionary, origen: Vector3, dir: Vector3) -> void:
	var rune: RuneData = datos["rune"]
	var elemento: String = Objetos.elemento_de(rune)
	var indice: int = int(datos["indice"])
	var color: Color = rune.color
	var id: String = String(_cast_point["id"])
	var d: Dictionary = CastPoints.datos(id)
	var anticipacion: Array = d["anticipacion"]
	var total: float = maxf(float(jugador.call("tiempo_instante_cast")), 0.05)
	var instante: float = clampf(float(d["instante"]), 0.0, 1.0)
	_t_conjuro = 0.0
	conjurando = true
	_conjuro_serie += 1
	var serie: int = _conjuro_serie              # 6/12: si `cancelar_conjuro` la cambia, esta corrutina se retira sin disparar
	var t_runa: float = total * float(anticipacion[0])
	var t_voluta: float = total * float(anticipacion[1])
	var t_forma: float = total * float(anticipacion[2])
	tiempos_fase_actual = [t_runa, t_voluta, t_forma]
	conjuro_fase.emit("runa", elemento, _pos_mano())
	_sonar_fase_v2("carga", elemento)
	var carga: float = float(datos.get("carga_en_mano", 0.0))
	if _page_hud != null and _page_hud.has_method("destello"):
		_page_hud.call("destello", indice, t_runa + 0.15)
	await get_tree().create_timer(maxf(t_runa, 0.001), false).timeout
	if serie != _conjuro_serie:
		return
	var libro_p: Vector3 = _pos_libro()
	conjuro_fase.emit("voluta", elemento, libro_p)
	if not VfxToyJuego.usa_cast_propio(elemento) and not _tinta_sustituye_voluta():
		_voluta(libro_p, color, t_voluta)
	await get_tree().create_timer(maxf(t_voluta, 0.001), false).timeout
	if serie != _conjuro_serie:
		return
	var punto: Vector3 = _pos_cast_point()
	conjuro_fase.emit("forma", elemento, punto)
	var esfera: MeshInstance3D = null if forma_externa else _forma_en_mano(punto, color, t_forma + carga)
	# Espera al instante del clip (por fotograma). El respaldo por reloj evita quedarse esperando si el clip no avanza.
	var espera: float = 0.0
	var limite: float = t_forma + 0.6
	while espera < limite:
		var f: float = float(jugador.call("fraccion_cast"))
		if f < 0.0 or f >= instante - 0.0001:
			break
		await get_tree().process_frame
		if serie != _conjuro_serie:
			break
		espera += get_process_delta_time()
	if carga > 0.0 and serie == _conjuro_serie:
		await get_tree().create_timer(carga, false).timeout       # ⧖ carga: la forma se sostiene en el cast point lo que dure el retardo
	if is_instance_valid(esfera):
		esfera.queue_free()
	if serie != _conjuro_serie:
		return
	conjurando = false
	_conjuro_pago = {}
	if jugador != null and bool(jugador.get("muerto")):
		PlayLog.event("conjuro", {"pagina": indice + 1, "elemento": datos["elemento_nombre"], "interrumpido": true})
		return
	_medir_cast_point(instante, total)
	_disparar(datos, origen, dir, _t_conjuro)


## Lo que se mide al disparar con cast point: cuánto se desvió el fotograma del clip del `instante` pedido (objetivo ≤ 1 fotograma) y a qué distancia de la
## mano libre sale (con el origen en la mano, ≤ 0,15 u). Queda en `ultimo_castpoint` (para el lab y las pruebas) y en PlayLog `castpoint`.
func _medir_cast_point(instante: float, total: float) -> void:
	var f: float = float(jugador.call("fraccion_cast"))
	var dt: float = maxf(get_process_delta_time(), 0.0001)
	var desfase_s: float = (f - instante) * (total / maxf(instante, 0.0001)) if f >= 0.0 else 0.0
	var mano: Vector3 = _pos_mano()
	var punto: Vector3 = _pos_cast_point()
	ultimo_castpoint = {"id": String(_cast_point["id"]), "origen": String(_cast_point["origen"]), "instante": snappedf(instante, 0.001), "fraccion": snappedf(f, 0.001),
		"desfase_s": snappedf(desfase_s, 0.0001), "desfase_fotogramas": snappedf(desfase_s / dt, 0.01), "dist_mano": snappedf(mano.distance_to(punto), 0.001)}
	PlayLog.event("castpoint", ultimo_castpoint)


## Dónde nace el hechizo: el punto de CastPoints de la variación en curso, más su `desplazamiento` (que afina el laboratorio). Sin jugador: la mano.
func _pos_cast_point() -> Vector3:
	var p: Vector3 = _pos_mano()
	if jugador != null and jugador.has_method("posicion_punto_cast") and not _cast_point.is_empty():
		p = jugador.call("posicion_punto_cast", String(_cast_point["origen"]), _cast_point["dir"] as Vector3) as Vector3
	if not _cast_point.is_empty() and not _con_libro():
		p += CastPoints.desplazamiento_mundo(String(_cast_point["id"]), _cast_point["dir"] as Vector3)      # (afina los clips; con el libro nace en la punta del dedo)
	return p


## 9/12: ¿la jugadora está lanzando con el libro (CasteoLibro3D)? Entonces la mano es la punta del dedo y el libro, la página.
func _con_libro() -> bool:
	var pj: Node = jugador.get("pj") if jugador != null else null
	return pj != null and pj.has_method("casteo_libro_activo") and bool(pj.call("casteo_libro_activo"))


## Para ConjuroVfx3D (148): de dónde sale el hechizo en curso y a qué punto del suelo va. `origen` es mano_libre · manos_alto · suelo_delante (sin cast point,
## mano_libre); `destino` es el punto del suelo (una casilla delante en el alto y el suelo; a tres casillas en el eje X). Se puede llamar en cualquier fase.
func origen_conjuro(_elemento: String = "") -> Dictionary:
	var o: String = String(_cast_point.get("origen", "mano_libre"))
	if not ["mano_libre", "manos_alto", "suelo_delante"].has(o):
		o = "mano_libre"
	var base: Vector3 = _cast_point.get("origen_mundo", jugador.global_position if jugador != null else Vector3.ZERO) as Vector3
	var dir: Vector3 = _cast_point.get("dir", Vector3.RIGHT) as Vector3
	dir.y = 0.0
	dir = dir.normalized() if dir.length() > 0.001 else Vector3.RIGHT
	var casillas: float = 3.0 if o == "mano_libre" else 1.0
	var destino: Vector3 = base + dir * Terreno3D.casilla * casillas
	destino.y = Terreno3D.y_pies(celda_de(destino))
	return {"origen": o, "destino": destino}


## El disparo: lo que antes hacía `lanzar_ahora` tras cobrar. `retardo` = lo que tardó el conjuro (0 si no lo hubo).
func _disparar(datos: Dictionary, origen: Vector3, dir: Vector3, retardo: float) -> void:
	var receta: Receta3D = datos["receta"]
	var rune: RuneData = datos["rune"]
	var indice: int = int(datos["indice"])
	var elemento: String = Objetos.elemento_de(rune)
	var forma: String = receta.forma()
	ultimo_disparo = {"pagina": indice + 1, "origen": origen, "dir": dir}
	conjuro_fase.emit("disparo", elemento, _pos_mano())
	tiempos_fase_actual = []
	if jugador != null and jugador.has_method("marcar_disparo"):
		jugador.call("marcar_disparo")          # 9/12 (cast fase A): desde aquí cuenta la ventana de cancelación del cierre
	# 26/11: una FLECHA (hechizo que viaja) usa «<elemento>_flecha»; los seis elementos tienen variante 1 aprobada para esta salida.
	var snd_flecha: String = "%s_flecha" % elemento
	if Sfx.CATALOGO.has(snd_flecha) and bool(receta.geo().get("viaja", false)):
		sonidos_fase.append({"fase": "disparo", "pedido": snd_flecha, "suena": snd_flecha, "elemento": elemento})
		Sfx.play_en(self, snd_flecha, _pos_mano())
	else:
		_sonar_fase_v2("disparo", elemento)
	var hechizo: Hechizo = hechizo_de(datos)
	if bool(datos.get("sobrecarga", false)):
		Combate3D.flotante(mundo, _pos_mano() + Vector3(0.0, 0.5, 0.0), ROTULO_SOBRECARGA, COLOR_ROTULO_SOBRECARGA, 1.2)      # C1: el rótulo de lo que acaba de salir
		PlayLog.event("sobrecarga", {"pagina": indice + 1, "g": G_SOBRECARGA, "tinta_x": TINTA_SOBRECARGA})
	if float(datos.get("carga_en_mano", 0.0)) > 0.0 and hechizo != null:
		hechizo.retardo = 0.0             # ⧖ carga: ya se esperó en la mano (`lanzar_ahora`)
	desplaza_mano = _salida_de_mano(hechizo, origen)
	_vivo_reciente = null
	var n: int = lanzar_hechizo(hechizo, origen, dir)
	desplaza_mano = Vector3.ZERO
	_haz_sost = {}
	_losa_ventana = {}
	if hechizo != null and n > 0 and GlifoSuelo.es_tramo(hechizo) and not GlifoSuelo.es_escalera(hechizo):      # 27/12: la escalera no se monta
		_abrir_ventana_losa(indice, hechizo, dir)       # 20/12 (F5): volver a pulsar la página monta la losa que te lleva
	if bool(datos.get("haz_sostenible", false)) and hechizo != null and hechizo.haz and _vivo_reciente != null and is_instance_valid(_vivo_reciente):
		_abrir_ventana_haz(datos, hechizo, origen, dir, _vivo_reciente)
	var n_glifos: int = maxi(1, (datos["glifos"] as Array).size()) if datos.get("glifos") is Array else 1      # tarea C1: cuántos glifos lleva la receta (la cámara retrocede más con más)
	Sensacion3D.disparo(self, elemento, dir, _pos_mano(), not bool(datos.get("en_punto", false)), n_glifos)   # gamefeel: retroceso (si sale de la mano), golpe de zoom, destello y la salida común
	var ev: Dictionary = {"pagina": indice + 1, "elemento": datos["elemento_nombre"], "glifos": datos["glifos"],
		"calidad": snappedf(float(datos["calidad"]), 0.01), "recarga": _recarga_de(datos), "forma": forma, "tinta": snappedf(tinta.actual if tinta != null else -1.0, 0.1),
		"origen": [snappedf(origen.x, 0.1), snappedf(origen.z, 0.1)], "manifestaciones": n}
	if retardo > 0.0:
		ev["retardo"] = snappedf(retardo, 0.01)
	PlayLog.event("cast", ev)
	_registrar_receta_v2(hechizo, datos, n)
	if retardo > 0.0:
		var t: Array = tiempos_conjuro(elemento)
		PlayLog.event("conjuro", {"pagina": indice + 1, "elemento": datos["elemento_nombre"], "runa": t[0], "voluta": t[1], "forma": t[2],
			"previsto": snappedf(float(t[0]) + float(t[1]) + float(t[2]), 0.01), "retardo": snappedf(retardo, 0.01), "interrumpido": false})
	PlayLog3D.manifestaciones(n, forma, elemento, datos.get("glifos", []))
	Estadisticas.contar_lanzamiento(indice + 1, String(datos.get("elemento_nombre", elemento)), datos["glifos"] if datos.get("glifos") is Array else [])      # M1 (22/11): por página y por receta
	if indice >= 0 and indice < Repertoire.paginas.size() and indice != prestamo_indice and not prestamo_en_curso:
		Repertoire.recordar(Repertoire.paginas[indice], nombre_pagina(indice))          # 22/12: el libro recuerda lo que ha lanzado
	glifos_lanzados.emit((datos["glifos"] as Array).duplicate() if datos.get("glifos") is Array else [])
	lanzado.emit(elemento, forma, n)
	# 28/12 · HAZ MANTENIDO: la tecla sigue sujeta cuando el chorro nace → entra directo en el sostén (si no puede, queda su ventana de siempre).
	if Hechizo.HAZ_MANTENIDO and _tecla_sujeta == indice and not _haz_sost.is_empty() and int(_haz_sost["pagina"]) == indice:
		_empezar_haz_sostenido()


## H1: coste en tinta (antes de la rebaja del pigmento) y recarga de una página preparada: los del `Hechizo` (la receta, si no lo trae: laboratorios y pruebas con `datos` a mano).
func _coste_de(datos: Dictionary) -> float:
	var h: Hechizo = datos.get("hechizo") as Hechizo
	return h.coste_tinta if h != null else (datos["receta"] as Receta3D).coste_tinta()


func _recarga_de(datos: Dictionary) -> float:
	var h: Hechizo = datos.get("hechizo") as Hechizo
	return h.recarga if h != null else (datos["receta"] as Receta3D).cooldown


## 28/10 · A2 / H1: el `Hechizo` que sale de una página preparada (`datos` de `_preparar_pagina`), tal cual lo lanza `_disparar`. Lo usan `_disparar`, el rechazo de construcción y la previsión
## (`PrevisionHechizo`), para que prevean EXACTAMENTE lo que sale. Devuelve el de `datos["hechizo"]` (ya con el pigmento de daño, E1) COPIADO: `lanzar_hechizo`/`_salida_de_mano` y los laboratorios
## lo tocan y la previsión lo pide cada fotograma, y copiar no construye. Solo si `datos` no lo trae (laboratorios y pruebas que lo montan a mano) se construye aquí, con el pigmento.
## Devuelve null si la runa no se lanza.
func hechizo_de(datos: Dictionary) -> Hechizo:
	var preparado: Hechizo = datos.get("hechizo") as Hechizo
	var hechizo: Hechizo = null
	if preparado != null:
		hechizo = preparado.copiar()
	else:
		var rune: RuneData = datos["rune"]
		hechizo = (datos["receta"] as Receta3D).hechizo(rune)
		if hechizo != null:
			hechizo.haz_de_jugadora = true            # 27/12: la página es de la jugadora (ver `Hechizo.HAZ_CORTO`)
		if tinta != null and hechizo != null:
			hechizo.dano *= tinta.mult_dano(Objetos.elemento_de(rune))         # E1: pigmento de daño del elemento. Se queda en el hechizo: golpe, área y escudo lo leen de ahí
	if hechizo != null and bool(datos.get("sobrecarga", false)):
		hechizo.potencia *= G_SOBRECARGA          # C1: la G de Dano (decidir_golpe ya la multiplica); aquí, y no en dano.gd, para que la previsión y el disparo vean lo mismo
	return hechizo


## 24/10 (Pablo: «que los proyectiles salgan de la mano real de la jugadora»): con un personaje con esqueleto, el proyectil nace EN LA MANO (el cast point de la
## variación en curso, o la mano que lanza si no hay) y no a `Hechizo.ALTURA_MANO_U` (0,9 u) sobre los pies, que no era la altura de ninguna mano (la de la
## jugadora está a ~0,40 u en el instante del cast). Cambia `altura_salida` (la altura de la mano sobre el suelo de su casilla: HechizoVivo suma ahí `elevacion`)
## y devuelve cuánto se aparta la mano de `origen` en el plano: `desplaza_mano`, que solo aplica el PROYECTIL al nacer (HechizoVivo._iniciar_proyectil); el
## volumen y sus casillas siguen saliendo de `origen`, para que la mano no cambie de casilla un hechizo. Sin esqueleto (laboratorios, pruebas) no cambia nada;
## y si el laboratorio sobrescribe `altura_salida` (`cambios`), manda él.
func _salida_de_mano(hechizo: Hechizo, origen: Vector3) -> Vector3:
	if hechizo == null or not hechizo.proyectil or jugador == null or not (jugador.get("pj") is Node3D):
		return Vector3.ZERO
	if hechizo.en_punto:
		return Vector3.ZERO                               # 24/10 (D-5): lo que se apunta (barrera + flecha) nace EN EL PUNTO apuntado, no en la mano ni a su altura (ESPEC §1.2)
	if String(_cast_point.get("origen", "mano_libre")) == "suelo_delante":
		return Vector3.ZERO                               # ese cast point está en el suelo: un proyectil que naciera ahí chocaría al salir; sale como siempre
	var mano: Vector3 = _pos_cast_point()
	var c: Vector2i = celda_de(mano)
	if not Terreno3D.en_mapa(c):
		return Vector3.ZERO
	# Con gravedad (la flecha de tierra, el agua en arco) sale como siempre: su alcance está pensado desde 0,9 u sobre los pies, y saliendo de la mano la
	# flecha de tierra chocaba con el borde de la casilla a 0,5 casillas en vez de caer a 0,7 (prueba_cast_points E2b, 24/10): ni con la altura de diseño
	# valía apartarla en el plano. La Cueva (enlace y muro de C2) depende de ese arco.
	if hechizo.gravedad > 0.0:
		return Vector3.ZERO
	if hechizo.rebotes > 0 or hechizo.busca > 0.0:
		# La animación de soltar puede cambiar de mano tras apuntar. Solo la imagen
		# sale del hueso. La simulación conserva el origen y altura de la guía.
		if c != celda_de(origen):
			return Vector3.ZERO
		var base := Vector3(origen.x, Terreno3D.y_pies(c) + hechizo.altura_salida * Terreno3D.casilla, origen.z)
		return mano - base
	hechizo.altura_salida = maxf(mano.y - Terreno3D.y_pies(c), 0.0) / Terreno3D.casilla
	if c != celda_de(origen):
		return Vector3.ZERO                               # la mano asoma a otra casilla (junto a un muro): solo la altura, el punto se queda en la suya
	return Vector3(mano.x - origen.x, 0.0, mano.z - origen.z)


## La mano que lanza (la derecha: la de las motas del lanzamiento). Sin esqueleto (laboratorios) se aproxima.
## 9/12 (cast fase A): con `ConjuroVfx3D` conectado (`forma_externa`) y la tinta activa, la voluta de tinta dorada sustituye al hilo de luz del elemento (también al de este lanzador).
func _tinta_sustituye_voluta() -> bool:
	return forma_externa and TintaConjuro3D.activo


## Dónde está el libro (pública para `TintaConjuro3D`: el círculo de glifos flota sobre la página).
func pos_libro() -> Vector3:
	return _pos_libro()


## Dónde está la mano que lanza (pública desde el 29/10: el aro de carga de `Sensacion3D` la sigue).
func pos_mano() -> Vector3:
	return _pos_mano()


## 22/12/2026: dónde suenan los sellos, el libro y el «no puedes». El lanzador cuelga del mundo y no se mueve (global_position = 0,0,0): sonaban a más de 40 u de
## la jugadora. Se usa el pecho de la jugadora y no sus pies (el rayo de oclusión de Sfx3D daría contra el suelo). Sin jugadora, donde esté el lanzador.
func donde_suena() -> Vector3:
	if jugador != null and is_instance_valid(jugador) and jugador.is_inside_tree():
		return jugador.global_position + Vector3(0.0, 1.1, 0.0)
	return global_position


func _pos_mano() -> Vector3:
	var pj: Node3D = jugador.get("pj") if jugador != null else null
	if pj != null and _con_libro():
		return pj.call("casteo_punta") as Vector3
	if pj != null:
		var chispas: Variant = pj.get("_chispas")
		if chispas is Node3D and is_instance_valid(chispas) and (chispas as Node3D).is_inside_tree():
			return (chispas as Node3D).global_position
		return pj.global_transform * Vector3(0.28, 0.85, 0.30)
	if jugador != null:
		return jugador.global_position + Vector3(0.0, 0.9, 0.0)
	return Vector3.ZERO


## El libro del jugador: el del cinto si se ve, o un punto en la cadera.
func _pos_libro() -> Vector3:
	var pj: Node3D = jugador.get("pj") if jugador != null else null
	if pj != null and _con_libro():
		return pj.call("casteo_pagina") as Vector3
	if pj != null:
		# T-CP1: con el libro YA en la mano (no vuelve al cinto al lanzar) la voluta sale de él.
		var en_mano: Variant = pj.get("_libro")
		if en_mano is Node3D and is_instance_valid(en_mano) and (en_mano as Node3D).is_inside_tree():
			return (en_mano as Node3D).global_position
		if pj.has_method("_libro_cinto"):
			var cinto: Variant = pj.call("_libro_cinto")
			if cinto is Node3D and is_instance_valid(cinto) and (cinto as Node3D).is_inside_tree():
				return (cinto as Node3D).global_position
		return pj.global_transform * Vector3(-0.30, 0.55, -0.05)
	if jugador != null:
		return jugador.global_position + Vector3(-0.3, 0.55, 0.0)
	return Vector3.ZERO


const ANCHO_VOLUTA: float = 0.18


## La voluta: un hilo de luz con un arco suave (sube a mitad de camino) del libro a la mano. Se borra sola al llegar.
func _voluta(desde: Vector3, color: Color, dura: float) -> void:
	var hasta: Vector3 = _pos_mano()
	var medio: Vector3 = (desde + hasta) * 0.5 + Vector3(0.0, 0.25, 0.0)
	var hilo := HiloLuz3D.new()
	var padre: Node = mundo if mundo != null else self
	padre.add_child(hilo)
	# 5/12 (playtest de la V8, Pablo: «aparece un shader rojo al lanzar hechizos»): la voluta usaba la cinta de los puzles, de 0,85 u de ancho y tumbada: del libro a la
	# mano era una losa del color del elemento que tapaba el torso (con la cámara detrás, toda la espalda). Ahora es un hilo de `ANCHO_VOLUTA`.
	hilo.preparar([desde, desde.lerp(medio, 0.6), medio, medio.lerp(hasta, 0.6), hasta], color, ANCHO_VOLUTA)
	hilo.viajar(maxf(dura, 0.05))
	get_tree().create_timer(dura + 0.8, false).timeout.connect(Lanzador3D._borrar_si_vive.bind(weakref(hilo)))   # referencia DÉBIL: una lambda que capture el hilo da error en el motor si muere antes (ver HechizoVivo._olvidar)


## La forma en la mano: una esfera emisiva que crece de 0 a su tamaño en `dura` s (sustituto del VFX del Pipeline).
func _forma_en_mano(pos: Vector3, color: Color, dura: float) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var esfera := SphereMesh.new()
	esfera.radius = RADIO_BOLA * 0.8
	esfera.height = RADIO_BOLA * 1.6
	m.mesh = esfera
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = color
	mat.emission_enabled = true
	mat.emission = color
	mat.emission_energy_multiplier = 2.0
	m.material_override = mat
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var padre: Node = mundo if mundo != null else self
	padre.add_child(m)
	m.global_position = pos
	m.scale = Vector3.ONE * 0.05
	var tw := m.create_tween()
	tw.tween_property(m, "scale", Vector3.ONE, maxf(dura, 0.05)).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	return m


## --- Marcadores del modo lanzar ---

func _crear_marcadores(color: Color) -> void:
	# 28/10 (aspecto del apuntado): los colores y materiales salen de `Apuntado3D` (más vivos que la runa y con contorno oscuro: la tierra parda no se veía sobre la tierra).
	_prev_color = Apuntado3D.color_de(Objetos.elemento_de(_preparado.get("rune") as RuneData) if _preparado.has("rune") else "", color)
	_marca_origen = Apuntado3D.disco(0.5 * Terreno3D.casilla, _prev_color, 0.09)
	mundo.add_child(_marca_origen)
	_marca_alcance = Apuntado3D.disco(2.0 * ALCANCE_ORIGEN * Terreno3D.casilla, Color(_prev_color, 0.6), 0.06, 64.0, false, false, 0.02)
	mundo.add_child(_marca_alcance)
	var hechizo: Hechizo = _preparado.get("hechizo") as Hechizo
	if hechizo != null and hechizo.glifos.has("posicion") and not POSICION_BAJO_PIES:
		_marca_radio_minimo = Apuntado3D.disco(2.0 * RADIO_MIN_POSICION * Terreno3D.casilla, Apuntado3D.COLOR_NO, 0.06, 24.0)
		mundo.add_child(_marca_radio_minimo)
	_marca_flecha = MeshInstance3D.new()          # se queda (lo miran las pruebas de A1), pero la flecha la dibuja ya `Apuntado3D` siguiendo el vuelo real
	_marca_flecha.visible = false
	mundo.add_child(_marca_flecha)
	if _apuntado == null:
		_apuntado = Apuntado3D.new()
		mundo.add_child(_apuntado)
	_poner_cursor(_prev_color, false)
	if PREVER_REACCIONES and _vista_reaccion == null:
		_vista_reaccion = PrevisionReaccion3D.new()
		mundo.add_child(_vista_reaccion)


## 28/10: el cursor del ratón mientras se apunta es una retícula del color del elemento (roja con X si no se lanzaría), la misma que la del suelo (`Apuntado3D.imagen_cursor`).
## `puesto` false = vuelve el del sistema. Solo se toca el cursor cuando cambia (crear la imagen cuesta); sin ventana (headless) se apunta el estado y no se toca nada.
func _poner_cursor(color: Color, cruz: bool, puesto: bool = true) -> void:
	var clave: String = ("%s|%s" % [color.to_html(), cruz]) if puesto else ""
	if clave == cursor_puesto:
		return
	cursor_puesto = clave
	if DisplayServer.get_name() == "headless":
		return
	if puesto:
		var c: int = Apuntado3D.TAM_CURSOR / 2
		Input.set_custom_mouse_cursor(Apuntado3D.imagen_cursor(color, cruz), Input.CURSOR_ARROW, Vector2(c, c))
	else:
		Input.set_custom_mouse_cursor(null)


func _pintar_marcadores() -> void:
	if _marca_origen == null:
		return
	var yo: Vector3 = (jugador as Node3D).position
	var o: Vector3 = _origen_fijo if _fijado else _origen_vivo
	_marca_origen.position = Vector3(o.x, y_pies(celda_de(o)) + 0.1, o.z)
	_marca_alcance.position = Vector3(yo.x, y_pies(celda_de(yo)) + 0.07, yo.z)
	if _marca_radio_minimo != null:
		_marca_radio_minimo.position = _marca_alcance.position
	var d: Vector3 = _direccion_actual()
	var largo: float = 1.1 * Terreno3D.casilla
	_marca_flecha.position = o + d * largo * 0.5 + Vector3(0, 0.1, 0)
	_pintar_previsualizacion(o, d)
	_pintar_casillas_posicion(d)


func _pintar_casillas_posicion(dir: Vector3) -> void:
	if not CASILLAS_POSICION or not bool(_preparado.get("en_punto", false)):
		_quitar_casillas_posicion()
		return
	if not is_instance_valid(_marca_casillas):
		_marca_casillas = CASILLAS_POSICION_3D.new()
		mundo.add_child(_marca_casillas)
	_marca_casillas.call("actualizar", self, _preparado, dir, _prev_color, _prev_casillas)


func _quitar_casillas_posicion() -> void:
	if is_instance_valid(_marca_casillas):
		_marca_casillas.queue_free()
	_marca_casillas = null


## 8.8 / R3: las casillas que ocupará el hechizo y su altura, calculadas con la MISMA geometría con la que se lanza (así lo que se ve es lo
## que sale). Rojo = no se lanzaría con este elemento.
## 28/10 (aspecto del apuntado): un proyectil ya no enseña la caja de su cuerpo bajo la jugadora (no es donde cae), sino su RECORRIDO real y una retícula donde se para
## (`Apuntado3D`, con el vuelo en seco de `PrevisionHechizo`); lo que no vuela (barrera, haz) enseña sus casillas como un fantasma de su alto real y una cinta recta.
## El anillo de alcance solo sale si el hechizo nace donde apuntas (es lo único a lo que limita). Un sólido que no cabe sale en rojo con su motivo, antes de soltar.
## Contorno de preparación. Se basa en propiedades finales, incluyendo cambios del lab.
func posicion_prevision_casteo() -> Vector3:
	return _pos_cast_point() if conjurando else _pos_mano()


func _mostrar_prevision_casteo(h: Hechizo, origen: Vector3, dir: Vector3, valido: bool, en_conjuro: bool = false) -> void:
	if not PREVISION_CASTEO_ACTIVA or jugador == null or h == null:
		if is_instance_valid(_prevision_casteo):
			_prevision_casteo.call("ocultar")
		return
	if not is_instance_valid(_prevision_casteo):
		_prevision_casteo = PREVISION_CASTEO.new()
		add_child(_prevision_casteo)
	_prevision_casteo.call("mostrar", h, origen, dir, jugador.global_position, _pos_mano(), valido, self, jugador, en_conjuro)


func _pintar_previsualizacion(origen: Vector3, dir: Vector3) -> void:
	var receta: Receta3D = _preparado.get("receta") as Receta3D
	if receta == null:
		return
	var hechizo: Hechizo = _preparado.get("hechizo") as Hechizo
	var g: Dictionary = hechizo.geo() if hechizo != null else receta.geo()
	var viaja: float = float((g["props"] as Dictionary).get("viaja", 0.0))
	var largo_flecha: float = viaja * Terreno3D.casilla          # lo que se desplaza lo que no vuela como proyectil (0 = nace y se queda)
	var valido: bool = GeometriaV2.aviso_materia(g, _preparado.get("rune") as RuneData) == ""
	var alto: float = Terreno3D.ALTO_NIVEL * float(GeometriaV2.niveles(g) - 1)
	var motivo: String = ""
	var plataforma: bool = hechizo != null and hechizo.es_plataforma_tierra()
	if valido and (alto > 0.0 or bool(_preparado.get("en_punto", false)) or (hechizo != null and hechizo.suelo)):
		motivo = rechazo_de_construccion(_preparado, origen, dir)
	var prevision: Array = PrevisionHechizo.prever_rapido(self, _preparado, origen, dir) if valido and motivo == "" else []
	var recorrido: Dictionary = PrevisionHechizo.ultimo_recorrido if valido and motivo == "" else {}
	var vuela: bool = not (recorrido.get("caminos", []) as Array).is_empty()
	_marca_alcance.visible = bool(_preparado.get("en_punto", false))
	var cs: Array = [] if vuela else GeometriaV2.celdas(g, Vector2(origen.x, origen.z), Vector2(dir.x, dir.z), Terreno3D.casilla)
	if plataforma:
		cs = celdas_plataforma_tierra(hechizo, origen, dir)
		if cs.is_empty():
			cs = [celda_de(origen)]
	if hechizo != null and hechizo.es_piedra_tierra() and jugador != null:
		# 7/12/2026 (Pablo): la previsión de la piedra escudo pinta la casilla donde flotará (la de delante de la jugadora, según lo apuntado)
		var lado_p := Vector3(dir.x, 0.0, dir.z)
		lado_p = lado_p.normalized() if lado_p.length() > 0.001 else Vector3.RIGHT
		cs = [celda_de((jugador as Node3D).global_position + lado_p * PiedraTierra.DISTANCIA_CAS * Terreno3D.casilla)]
	if hechizo != null and hechizo.suelo and motivo == "":
		# 28/11: el suelo se planta a tus pies (o en el punto con posición): una casilla, o las del tramo de tierra + suelo + flecha
		if GlifoSuelo.es_tramo(hechizo):
			cs = []
			for p_s in (GlifoSuelo.plan_tramo(self, hechizo, origen, dir)["pasos"] as Array):
				cs.append(p_s["c"])
		elif GlifoSuelo.es_reguero(hechizo):      # 26/12/2026: la fila de trampas del reguero
			cs = []
			for p_r in (GlifoSuelo.plan_reguero(self, hechizo, origen, dir)["pasos"] as Array):
				cs.append(p_r["c"])
		else:
			cs = [GlifoSuelo.celda_base(self, hechizo, origen, dir)]      # 6/12: tierra + suelo sin flecha va a la casilla de delante
	# 7/12/2026 (Pablo, D02): el TOQUE BÁSICO actúa en la casilla de delante: es la que se pinta (la previsión de reacciones ya sale de `HechizoVivo.prever`, que lo ajusta por dentro).
	var del_toque: Dictionary = ajustar_toque(hechizo, origen, dir)
	if hechizo != null and hechizo.toque and motivo == "":
		cs = [del_toque["celda"]]
	var no_vale: bool = not valido or motivo != ""
	var origen_prev: Vector3 = origen
	var dir_prev: Vector3 = dir
	if hechizo != null and hechizo.toque:
		origen_prev = del_toque["centro"]
		dir_prev = del_toque["dir"]
	_mostrar_prevision_casteo(_con_cambios(hechizo_de(_preparado)), origen_prev, dir_prev, not no_vale)
	while _prev_casillas.size() < cs.size():
		var mi := MeshInstance3D.new()
		var caja := BoxMesh.new()
		mi.mesh = caja
		mi.material_override = Apuntado3D.material_casilla(_prev_color)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mundo.add_child(mi)
		_prev_casillas.append(mi)
	for i in range(_prev_casillas.size()):
		var mi: MeshInstance3D = _prev_casillas[i]
		mi.visible = i < cs.size()
		if not mi.visible:
			continue
		var c: Vector2i = cs[i]
		var h: float = ALTO_PLATAFORMA_TIERRA if plataforma else 0.06 + alto
		var tam := Vector3(Terreno3D.casilla * 0.9, h, Terreno3D.casilla * 0.9)
		(mi.mesh as BoxMesh).size = tam
		mi.set_instance_shader_parameter("tam", tam)
		var mat: ShaderMaterial = mi.material_override as ShaderMaterial
		mat.set_shader_parameter("color", Apuntado3D.COLOR_NO if no_vale else _prev_color)
		mat.set_shader_parameter("invalido", no_vale)
		var base: float = y_pies(celda_de(origen)) if plataforma and motivo == "" else y_pies(c)
		mi.position = Vector3((float(c.x) + 0.5) * Terreno3D.casilla, base + h * 0.5 + 0.02, (float(c.y) + 0.5) * Terreno3D.casilla)
	Apuntado3D.pintar_disco(_marca_origen, Apuntado3D.COLOR_NO if no_vale else _prev_color)
	_poner_cursor(Apuntado3D.COLOR_NO if no_vale else _prev_color, no_vale)
	if _apuntado != null and is_instance_valid(_apuntado):
		var recorrido_dibujo: Dictionary = PREVISION_CASTEO.recorrido_visual(hechizo, recorrido, jugador.global_position) if PREVISION_CASTEO_ACTIVA else recorrido
		_apuntado.mostrar(recorrido_dibujo, origen, dir, largo_flecha, _prev_color, motivo if motivo != "" else ("" if valido else "Demasiado alto: no se podría pisar"),
			(jugador as Node3D).position if bool(_preparado.get("en_punto", false)) else Vector3.INF)
	# A3: lo que pasaría al soltar AQUÍ (el mismo origen y la misma dirección que `_soltar` pasa a `lanzar_ahora`). Un hechizo que no se lanzaría no prevé nada.
	if _vista_reaccion != null and is_instance_valid(_vista_reaccion):
		_vista_reaccion.mostrar(prevision)



## =====================================================================================================
##  Materializar la receta en 3D
## =====================================================================================================

## Devuelve cuántas manifestaciones salen en total. Desde HC2 (18/10) el Lanzador solo conjura: construye el `Hechizo` de la receta y crea el `HechizoVivo` que lo ejecuta.
func _materializar(receta: Receta3D, rune: RuneData, origen: Vector3, dir: Vector3, permitir_cinematico: bool = false) -> int:
	return lanzar_hechizo(receta.hechizo(rune, permitir_cinematico), origen, dir)


## HC2: lanza un `Hechizo` ya construido (el de `Hechizo.construir`, el del libro o el que un laboratorio haya tocado a mano). Devuelve cuántas casillas ocupa (0 = rechazado).
func lanzar_hechizo(hechizo: Hechizo, origen: Vector3, dir: Vector3) -> int:
	if hechizo == null:
		return 0                                            # p. ej. una runa cinemática sin permiso (Hechizo.construir devolvió null)
	hechizo = _con_cambios(hechizo)
	# ᛒ suelo (18/11, diseño de Pablo; 28/11: a los PIES de la jugadora, o en la apuntada solo con posición): no viaja ni nace en la mano: se PLANTA y hace lo que toque según el elemento (GlifoSuelo). Los demás glifos de forma no la cambian.
	if hechizo.suelo and hechizo.profundidad == 0:
		return GlifoSuelo.plantar(self, hechizo, origen, dir)
	# C2: ráfaga en fila (ᛇ antes de ᚠ). HechizoVivo no admite retardo entre copias, así que se lanza AQUÍ la primera sola y las demás cada `intervalo_copias` s por la misma línea (cada una un
	# HechizoVivo de una copia). Sin esto las copias saldrían todas a la vez y la fila sería un solo disparo más grueso.
	var linaje_rafaga: HechizoVivo.Linaje = null                 # 27/12 R1: las copias de una ráfaga comparten el tope de la llama
	if hechizo.rafaga and hechizo.proyectil and hechizo.copias > 1 and hechizo.profundidad == 0 and hechizo.intervalo_copias > 0.0 and is_inside_tree():
		linaje_rafaga = HechizoVivo.Linaje.new()
		var primera: Hechizo = hechizo.copiar().con({"copias": 1})
		for i in range(1, hechizo.copias):
			var tarda: float = float(i) * hechizo.intervalo_copias
			get_tree().create_timer(tarda, false).timeout.connect(_lanzar_copia_rafaga.bind(primera.copiar(), origen, dir, linaje_rafaga.llama))
		hechizo = primera
	# C4: tope de barreras vivas. Antes de crear la nueva, las que sobren (la más antigua primero) se disuelven.
	var es_barrera: bool = cuenta_para_tope_barreras(hechizo)
	if es_barrera:
		_hacer_sitio_barrera()
	var vivo: HechizoVivo = HechizoVivo.crear(hechizo, origen, dir, self, linaje_rafaga)
	_vivo_reciente = vivo
	if es_barrera and vivo.casillas > 0:
		barreras_vivas.append({"linaje": vivo.linaje, "pos": origen, "vivo": weakref(vivo)})
	hechizo_vivo_creado.emit(vivo)          # 23/11: el prototipo de anidación del lab del libro rojo escucha aquí (nadie más; no cambia nada del juego)
	return vivo.casillas


## C2: una copia que sale tarde de una ráfaga. Un temporizador atado al lanzador: si el lanzador muere antes, no llama.
func _lanzar_copia_rafaga(copia: Hechizo, origen: Vector3, dir: Vector3, llama: Dictionary = {}) -> void:
	if not is_inside_tree() or (jugador != null and bool(jugador.get("muerto"))):
		return
	var linaje: HechizoVivo.Linaje = HechizoVivo.Linaje.new()
	linaje.llama = llama
	HechizoVivo.crear(copia, origen, dir, self, linaje)


## C4: ¿sigue viva esta barrera? Su lanzamiento tiene algún HechizoVivo vivo o alguna SolidezV2 suya en el mundo.
func _barrera_viva(b: Dictionary) -> bool:
	var v: Variant = (b["vivo"] as WeakRef).get_ref()
	if v != null and is_instance_valid(v) and (v as Node).is_inside_tree() and not (v as Node).is_queued_for_deletion():
		return true
	for s in _solideces_v2:
		if is_instance_valid(s) and s.linaje == b["linaje"] and not (s as Node).is_queued_for_deletion():
			return true
	return false


## C4: ¿este hechizo cuenta para el tope de `MAX_BARRERAS_VIVAS`? (la misma regla que aplica `_materializar`; la usa también la previsión, B9b).
static func cuenta_para_tope_barreras(h: Hechizo) -> bool:
	return h != null and h.solidez > 0.0 and h.en_punto and h.profundidad == 0


## B9b (22/11, PLAN_HECHIZOS §11): la barrera que se DISOLVERÁ si ahora se lanza otra que cuenta para el tope ({linaje, pos, vivo}), o {} si aún cabe.
## Solo mira: no limpia la lista ni disuelve nada (eso lo hace `_hacer_sitio_barrera` al lanzar). Es la primera viva, la misma que quitaría `_hacer_sitio_barrera`.
func barrera_que_se_ira() -> Dictionary:
	var vivas: Array = []
	for b in barreras_vivas:
		if _barrera_viva(b):
			vivas.append(b)
	return vivas[0] if vivas.size() >= MAX_BARRERAS_VIVAS else {}


## C4: deja sitio para UNA barrera más: quita de la lista las que ya murieron y disuelve las más antiguas hasta quedar en `MAX_BARRERAS_VIVAS - 1`. Disolver = el camino de muerte de siempre:
## las SolidezV2 del lanzamiento se liberan (`queue_free`, lo mismo que cuando se agota su vida o su aguante) y su HechizoVivo también; con rótulo «Se disuelve» sobre ella.
func _hacer_sitio_barrera() -> void:
	var vivas: Array = []
	for b in barreras_vivas:
		if _barrera_viva(b):
			vivas.append(b)
	barreras_vivas = vivas
	while barreras_vivas.size() >= MAX_BARRERAS_VIVAS:
		var vieja: Dictionary = barreras_vivas.pop_front()
		for s in _solideces_v2:
			if is_instance_valid(s) and s.linaje == vieja["linaje"]:
				(s as Node).queue_free()
		var v: Variant = (vieja["vivo"] as WeakRef).get_ref()
		if v != null and is_instance_valid(v):
			(v as Node).queue_free()
		Combate3D.flotante(mundo, (vieja["pos"] as Vector3) + Vector3(0.0, ALTO_ROTULO_DISUELVE, 0.0), ROTULO_DISUELVE, COLOR_ROTULO_DISUELVE)
		PlayLog.event("barrera_disuelta", {"quedan": barreras_vivas.size()})


## HC5: sobrescrituras en vivo del laboratorio ({campo: valor}, ver Hechizo.EDITABLES). Vacío en el juego: el siguiente hechizo sale tal cual lo construyó `Hechizo.construir`.
## Si no está vacío, se aplican al hechizo ANTES de crearlo (también por el camino completo del conjuro: `_disparar` pasa por aquí).
var cambios_hechizo: Dictionary = {}

func _con_cambios(hechizo: Hechizo) -> Hechizo:
	return hechizo.con(cambios_hechizo) if not cambios_hechizo.is_empty() else hechizo


## R4 (17/10): entrada PÚBLICA para lanzar una receta ya montada sin pasar por el libro, la tinta ni la recarga. La usan los laboratorios
## (LabRecetas3D, y el de cast points cuando exista) para no llamar a un método con «_». Devuelve cuántas casillas/manifestaciones salieron
## (0 = no se lanzó: p. ej. un sólido más alto de lo que se puede pisar).
func lanzar_receta(receta: Receta3D, rune: RuneData, origen: Vector3, dir: Vector3) -> int:
	return _materializar(receta, rune, origen, dir)


## P2: el punto de activación del objeto que PARA este tramo (el último golpe, a la distancia a la que acaba el tramo, que
## reacciona al hechizo). Vector3.INF si el tramo acaba en una pared, en el alcance, o en un objeto sin punto propio.
func _activacion_al_final(tramo: Dictionary) -> Vector3:
	var largo: float = (tramo["desde"] as Vector3).distance_to(tramo["hasta"] as Vector3)
	var golpes: Array = tramo["golpes"]
	for i in range(golpes.size() - 1, -1, -1):
		var g: Dictionary = golpes[i]
		if absf(float(g["dist"]) - largo) > 0.01:
			continue
		var obj: Node = g["obj"]
		if not is_instance_valid(obj) or not obj.has_method("punto_activacion"):
			return Vector3.INF
		if not reacciona_a(obj, tramo["rune"], tramo["dir"], tramo.get("hechizo") as Hechizo):
			return Vector3.INF
		return obj.call("punto_activacion")
	return Vector3.INF



## Borra un nodo si sigue vivo. Se conecta con `.bind(weakref(nodo))`: una lambda que capture el nodo da error en el motor («Lambda capture at index 0 was freed») cuando
## muere antes que el temporizador (pruebas, cambio de escena), aunque la lambda compruebe `is_instance_valid`.
static func _borrar_si_vive(ref: WeakRef) -> void:
	var n: Variant = ref.get_ref()
	if n != null and is_instance_valid(n):
		(n as Node).queue_free()


## Una burbuja salió del árbol: cuenta una manifestación menos. Por referencia débil (ver `_borrar_si_vive`): el lanzador puede haber muerto ya.
static func _burbuja_terminada(lanzador_ref: WeakRef) -> void:
	var l: Variant = lanzador_ref.get_ref()
	if l == null:
		return
	(l as Lanzador3D).manifestaciones_vivas = maxi(0, (l as Lanzador3D).manifestaciones_vivas - 1)


func _despues(t: float, f: Callable) -> void:
	if t <= 0.001:
		f.call()
		return
	get_tree().create_timer(t, false).timeout.connect(f)


## BARRIDO: del origen en línea recta hasta `alcance`. Corta en una casilla sólida (que sea alta para este nivel),
## en una barrera o en lo primero que reacciona y detiene. Lo que atraviesa se anota como golpe. Con rebotes la
## trayectoria se parte en tramos. Devuelve {tramos: [{desde, hasta, dir, golpes, rune?, elemento?}], fin}.
func trazar(origen: Vector3, dir: Vector3, alcance: float, nivel: int, rune: RuneData, atraviesa: bool,
		rebotes: int, atrae: bool, hechizo: Hechizo = null) -> Dictionary:
	var espacio: PhysicsDirectSpaceState3D = mundo.get_world_3d().direct_space_state
	var tramos: Array = []
	var pos: Vector3 = origen
	var d: Vector3 = Vector3(dir.x, 0.0, dir.z).normalized()
	var restante: float = alcance
	var ya: Dictionary = {}
	var cargado: bool = false
	var rune_act: RuneData = rune
	var reflejado: bool = false
	altura = nivel

	while restante > 0.05:
		# 1) La primera casilla sólida del camino.
		var dist_celda: float = restante
		var normal := Vector3.ZERO
		var paso: float = Terreno3D.casilla * 0.1
		var previa: Vector2i = celda_de(pos)
		var rec: float = paso
		var choca_celda: bool = false
		var celda_sola: bool = false                     # lo que corta es una casilla sólida (no una barrera)
		var celda_choque: Vector2i = Vector2i(-99999, -99999)   # 20/12/2026: cuál
		var refleja_vol: bool = false                    # lo que corta es un volumen con solidez y rebote, sin desplazamiento (R3)
		while rec <= restante:
			var q: Vector3 = pos + d * rec
			var cq: Vector2i = celda_de(q)
			if cq != previa:
				if (celda_solida(cq, nivel) or _corte_de_terraza(pos, cq)) and not _hueco_de_trazo(cq, q, d, nivel):
					celda_choque = cq
					dist_celda = maxf(rec - paso * 0.5, 0.0)
					normal = _cara_de_entrada(pos, d, previa, cq, nivel)
					choca_celda = true
					celda_sola = true
					break
				previa = cq
			if _barrera_en(q, nivel):
				dist_celda = rec
				normal = -d
				choca_celda = true
				refleja_vol = _solidez_refleja_en(q)
				break
			rec += paso

		# 2) Las zonas y objetos que el rayo atraviesa hasta ahí (y la casilla sólida que los contiene).
		var limite: float = minf(restante, dist_celda + Terreno3D.casilla * 1.42) if choca_celda else restante
		var golpes: Array = []
		var parada: float = dist_celda
		var alcance_golpes: float = dist_celda + (Terreno3D.casilla * 1.05 if celda_sola else 0.0)   # un objeto DENTRO de la casilla sólida
		var rebota_zona: bool = false
		var hits: Array = _rayo_areas(espacio, pos, d, limite)
		var cortado: bool = choca_celda
		for h in hits:
			var obj: Node = h["obj"]
			if ya.has(obj):
				continue
			if float(h["dist"]) > alcance_golpes:
				break
			# 20/12/2026 (revisión de colisiones fantasma): pasado el borde de la casilla sólida solo recibe el golpe lo que está DENTRO de ella. Antes el área de un objeto de la casilla
			# siguiente (un brasero pegado detrás de una pared) asomaba en ese tramo de 1,05 casillas y se encendía a través del muro.
			if HechizoVivo.CHOQUE_POR_FORMA and celda_sola and float(h["dist"]) > dist_celda + 0.01 and obj is Node3D and celda_de((obj as Node3D).global_position) != celda_choque:
				continue
			ya[obj] = true
			if obj.has_method("bloquea_proyectiles") and bool(obj.call("bloquea_proyectiles", self)):
				parada = float(h["dist"])
				normal = -d
				rebota_zona = (obj.has_method("refleja_a") and bool(obj.call("refleja_a", self))) or rebotes > 0
				cortado = true
				choca_celda = false
				break
			var nv: int = int(obj.call("nivel_altura")) if obj.has_method("nivel_altura") else 1
			if nv < nivel:
				continue                                # vuela por encima (levitación más alta que el objeto)
			var a_ras: bool = nv < 1 + nivel            # objeto a ras: reacciona pero no frena
			if Materia.sopla(Materia.de(hechizo if hechizo != null else rune_act)) and not cargado and obj.has_method("carried_element"):
				var llevado: RuneData = obj.call("carried_element")
				if llevado != null:
					rune_act = llevado
					cargado = true
			golpes.append({"obj": obj, "dist": float(h["dist"]), "punto": pos + d * float(h["dist"])})
			var reacciona: bool = reacciona_a(obj, rune_act, d, hechizo if not cargado else null)
			var cruza: bool = a_ras or (obj.has_method("spell_passes_through") and bool(obj.call("spell_passes_through"))) \
				or (obj.has_method("spell_flies_over") and bool(obj.call("spell_flies_over", rune_act, cargado)))
			if reacciona and not cruza and not atraviesa:
				parada = float(h["dist"])
				cortado = true
				choca_celda = false
				break

		var fin: Vector3 = pos + d * parada
		var tramo: Dictionary = {"desde": pos, "hasta": fin, "dir": d, "golpes": golpes, "rune": rune_act,
			"elemento": Objetos.elemento_de(rune_act), "hechizo": hechizo if not cargado else null}
		if choca_celda and celda_sola:
			tramo["celda_choque"] = celda_choque
		if cortado and (choca_celda or rebota_zona):
			tramo["normal"] = normal                      # 26/12: contra qué cara se paró (el haz con rebotes sale reflejado por ella)
		tramos.append(tramo)
		restante -= parada
		if cortado and (choca_celda or rebota_zona) and (rebotes > 0 or (refleja_vol and not reflejado)) and normal != Vector3.ZERO and restante > 0.3:
			d = d.bounce(normal.normalized())
			d.y = 0.0
			d = d.normalized()
			pos = fin + d * 0.05
			if rebotes > 0:
				rebotes -= 1
				if HechizoVivo.REBOTE_RENUEVA_ALCANCE:
					restante = alcance                    # 17/12/2026 (Pablo): al rebotar «es como si volviera a lanzarse»: recupera el alcance entero
			else:
				reflejado = true                      # un volumen que refleja devuelve cada trazo UNA vez
			continue
		pos = fin
		break

	return {"tramos": tramos, "fin": pos}


## 26/12/2026: la cara de la casilla sólida `cq` por la que entra el trazo que venía de `previa`. El trazo avanza a pasos de un décimo de casilla y cerca de una esquina salta en diagonal: antes
## se tomaba siempre la cara X y el rebote salía hacia dentro de la pared. Ahora, la que cruza de verdad; en un rincón (las dos vecinas sólidas) vuelve por donde vino, como la flecha (`HechizoVivo._paso_mundo`).
func _cara_de_entrada(pos: Vector3, d: Vector3, previa: Vector2i, cq: Vector2i, nivel: int) -> Vector3:
	var por_x := Vector3(-signf(float(cq.x - previa.x)), 0.0, 0.0)
	var por_z := Vector3(0.0, 0.0, -signf(float(cq.y - previa.y)))
	if por_x == Vector3.ZERO or por_z == Vector3.ZERO:
		return por_x + por_z
	# A qué distancia cruza cada raya; entre una y otra pasa por la casilla vecina. Un brasero o una piedra en la vecina solo cuentan si el trazo toca su forma, no su casilla (`_hueco_de_trazo`).
	var borde: Vector3 = (centro_de(previa) + centro_de(cq)) * 0.5
	var t_x: float = (borde.x - pos.x) / d.x
	var t_z: float = (borde.z - pos.z) / d.z
	var c_x := Vector2i(cq.x, previa.y)
	var c_z := Vector2i(previa.x, cq.y)
	var solida_x: bool = celda_solida(c_x, nivel) and not _hueco_de_trazo(c_x, pos + d * (t_x + 0.01), d, nivel)
	var solida_z: bool = celda_solida(c_z, nivel) and not _hueco_de_trazo(c_z, pos + d * (t_z + 0.01), d, nivel)
	if solida_x and solida_z:
		return -d
	if solida_x or solida_z:
		return por_x if solida_x else por_z
	return por_x if t_x > t_z else por_z            # las dos vecinas libres: entra por la última raya que cruza


## 20/12/2026 (revisión de colisiones fantasma, `HechizoVivo.CHOQUE_POR_FORMA`): ¿cruza el trazo (haz, volumen que viaja) la casilla sólida `c` por un hueco? Sí si lo que la ocupa
## tiene forma conocida (decorado, árbol, piedra, muro de ruina, brasero), no cierra un paso de puzle y la recta desde `q` no toca esa forma antes de salir de la casilla.
## Es la misma regla que el proyectil (`HechizoVivo._seguir_tramo`): se choca con el modelo, no con la casilla.
func _hueco_de_trazo(c: Vector2i, q: Vector3, d: Vector3, nivel: int) -> bool:
	if not HechizoVivo.CHOQUE_POR_FORMA or nivel != 0 or Terreno3D.fuente == null:
		return false
	if not Terreno3D.bloqueada(c) or Terreno3D.altura_magia(c) >= 1 or Terreno3D.cubre_hielo(c) or not HechizoVivo.forma_conocida(c):
		return false
	if HechizoVivo.celda_cierra_paso(c):
		return false
	var entra: Vector2i = celda_de(q - d * 0.3)
	var s: float = 0.0
	while s < Terreno3D.casilla * 1.5:
		var pt: Vector3 = q + d * s
		if celda_de(pt) != c:
			return HechizoVivo.cruza_pared(c, entra, celda_de(pt), s)   # en la pared «#» solo se recorta una esquina
		if HechizoVivo.toca_forma(c, pt):
			return false
		s += 0.08
	return true


## ¿Hay una barrera VIVA (de las nuestras: corro, muro) en este punto, a un nivel que la salta o no?
## `excepto` (24/10): el linaje de un HechizoVivo que pregunta desde dentro (el proyectil, D-6): se salta las solideces de SU propio lanzamiento para no chocar con el muro que él mismo levanta.
## `trazar` no pasa nada: ve todas, como siempre.
func _barrera_en(p: Vector3, nivel: int, excepto: Object = null) -> bool:
	var propia: Vector2i = celda_de((jugador as Node3D).position) if jugador != null else Vector2i(-99999, -99999)
	for s in _solideces_v2:
		if is_instance_valid(s) and not (excepto != null and (s as SolidezV2).linaje == excepto) and (s as SolidezV2).bloquea_a(p, nivel, propia):
			return true
	return false


func muros_tacticos() -> Dictionary:
	var celdas: Dictionary = {}
	for muro: SolidezV2 in _solideces_v2:
		if is_instance_valid(muro) and not muro.is_queued_for_deletion() and muro.niveles > 0 and not muro.retraida():
			celdas.merge(muro.celdas)
	if jugador != null:
		celdas.erase(celda_de(jugador.position))
	return celdas


## 2/12/2026 (playtest de Pablo: se pegó al muro de agua y el veneno no se le quitó): ¿hay un muro de AGUA vivo en la casilla `c` o pegado a ella (sus 8 vecinas)?
## El muro es agua DE PIE: no moja el suelo de al lado hasta que cede, así que ni el estado `mojada` ni la simulación lo ven. Tocarlo cuenta como mojarse.
func muro_de_agua_junto_a(c: Vector2i) -> bool:
	for s in _solideces_v2:
		if not is_instance_valid(s) or (s as Node).is_queued_for_deletion() or (s as SolidezV2).elemento != "agua":
			continue
		for dz in range(-1, 2):
			for dx in range(-1, 2):
				if (s as SolidezV2).celdas.has(c + Vector2i(dx, dz)):
					return true
	return false


func muro_entre(a: Vector3, b: Vector3) -> bool:
	var celdas: Dictionary = muros_tacticos()
	if celdas.is_empty():
		return false
	var d := Vector2(b.x - a.x, b.z - a.z)
	var pasos: int = maxi(1, ceili(d.length() / (Terreno3D.casilla * 0.25)))
	var inicio: Vector2i = celda_de(a)
	for i in range(1, pasos + 1):
		var c: Vector2i = celda_de(a.lerp(b, float(i) / pasos))
		if c != inicio and celdas.has(c):
			return true
	return false


## ¿El volumen con solidez que hay en este punto devuelve los proyectiles? (rebote sin desplazamiento, R3) `excepto`: ver `_barrera_en`.
func _solidez_refleja_en(p: Vector3, excepto: Object = null) -> bool:
	for s in _solideces_v2:
		if is_instance_valid(s) and not (excepto != null and (s as SolidezV2).linaje == excepto) and (s as SolidezV2).refleja and (s as SolidezV2).contiene(p):
			return true
	return false


## Normal de un muro de viento al tocarlo una flecha física. La primera solidez tiene prioridad.
func normal_rebote_flecha(p: Vector3) -> Vector3:
	for s in _solideces_v2:
		if is_instance_valid(s) and s.contiene(p):
			return s.normal_flecha if not s.retraida() else Vector3.ZERO
	return Vector3.ZERO


## 22/12/2026 (cuestas): un haz va recto: no sube a una terraza más alta que el suelo del que sale.
static func _corte_de_terraza(desde: Vector3, c: Vector2i) -> bool:
	return not Terreno3D.terrazas_suelo.is_empty() and int(Terreno3D.terrazas_suelo.get(c, 0)) > int(Terreno3D.terrazas_suelo.get(celda_de(desde), 0))


## Algo AJENO (la flecha de un goblin) está en `p`: si un volumen con solidez lo contiene, lo para y aguanta `dano`. Devuelve true si lo ha parado.
## B2 de PLAN_COMBATE (22/11): la barrera viva (SolidezV2) que hay en `p`, o null. Sin golpearla (eso lo decide la tabla de contacto, `Contacto`).
func solidez_en(p: Vector3) -> SolidezV2:
	for s in _solideces_v2:
		if is_instance_valid(s) and not (s as Node).is_queued_for_deletion() and (s as SolidezV2).contiene(p) and not (s as SolidezV2).retraida():
			return s as SolidezV2
	return null


func solidez_para(p: Vector3, dano: float) -> bool:
	for s in _solideces_v2:
		if is_instance_valid(s) and (s as SolidezV2).contiene(p):
			(s as SolidezV2).golpe(dano)
			return true
	return false


## Lo mismo que `solidez_para` pero SOLO MIRANDO (no la golpea): para la línea de mira de los avisos de flecha (21/11), que dibuja hasta donde se parará.
func solidez_contiene(p: Vector3) -> bool:
	for s in _solideces_v2:
		if is_instance_valid(s) and (s as SolidezV2).contiene(p):
			return true
	return false


## Todo lo que el rayo cruza en las capas reactiva y de bloqueo, ordenado por distancia.
func _rayo_areas(espacio: PhysicsDirectSpaceState3D, pos: Vector3, d: Vector3, largo: float) -> Array:
	var res: Array = []
	var excluir: Array[RID] = []
	var fin: Vector3 = pos + d * largo
	for i in range(24):
		var q := PhysicsRayQueryParameters3D.create(pos, fin, CAPA_REACTIVO | CAPA_BLOQUEO)
		q.collide_with_areas = true
		q.collide_with_bodies = false
		q.hit_from_inside = true
		q.exclude = excluir
		var r: Dictionary = espacio.intersect_ray(q)
		if r.is_empty():
			break
		excluir.append(r["rid"])
		var obj: Object = r["collider"]
		if obj is Node:
			res.append({"obj": obj, "dist": pos.distance_to(r["position"] as Vector3)})
	res.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a["dist"]) < float(b["dist"]))
	return res


## Aplica un hechizo a un objeto, por el contrato: empuje, viento que se lleva, spell_reacts, on_spell_hit.
## `hechizo` (HC4): el Hechizo que golpea. Si viene y el objeto es un enemigo (`Combate3D`), el golpe usa SUS campos (veneno, daño tocado en el lab…) y no los del RuneData; el contrato
## `on_spell_hit(rune, dir)` del resto de objetos no cambia.
func _golpear(obj: Node, rune: RuneData, dir: Vector3, punto: Vector3, nivel: int, atrae: bool, desde: Vector3, hechizo: Hechizo = null) -> bool:
	if obj == null or not is_instance_valid(obj) or rune == null:
		return false
	if hechizo != null:
		ultimo_gesto = Materia.gesto(hechizo)      # 21/12: sin Hechizo (el pulso de una zona) lo ha puesto ya `HechizoVivo._golpe_de_zona`
	# 12/10 (Pablo): lo activable se activa en SU punto (el cuenco de la antorcha, la boca de la tinaja…), no donde roza la caja.
	var activable: bool = obj.has_method("punto_activacion")
	if activable:
		punto = obj.call("punto_activacion")
	var empuje: Dictionary = empuje_de_golpe(obj, rune, dir, punto, atrae, desde, hechizo)
	if not empuje.is_empty():
		obj.set("_empuje_ligero", Combate3D.golpe_ligero(hechizo))      # 27/12 R2/R5: solo lo leen los enemigos
		obj.call("push", empuje["dir"], empuje["fuerza"])
		obj.set("_empuje_ligero", false)
	var sopla: bool = Materia.sopla(Materia.de(hechizo if hechizo != null else rune))
	if not obj.has_method("on_spell_hit"):
		if sopla and not empuje.is_empty():
			VfxToyJuego.aura_viento(obj, 0.85)
		return false
	var reacciona: bool = reacciona_a(obj, rune, dir, hechizo)
	if not reacciona and empuje.is_empty():
		_contacto_sin_efecto(obj)
	if sopla and (reacciona or not empuje.is_empty()):
		VfxToyJuego.aura_viento(obj, 0.85)
	if activable and reacciona and fx != null and is_instance_valid(fx):
		fx.chispazo(punto, Objetos.elemento_de(rune))        # la chispa nace en el punto de activación
	ultimo_impacto = punto
	ultimo_nivel = nivel
	# 14/10: qué objeto recibe el golpe (el registro de partida solo decía los lanzamientos, no a quién llegaban).
	PlayLog.event("golpe_objeto", {"objeto": _nombre_de_objeto(obj), "pieza": String(obj.name), "elemento": Objetos.elemento_de(rune), "reacciona": reacciona,
		"punto": [snappedf(punto.x, 0.1), snappedf(punto.y, 0.1), snappedf(punto.z, 0.1)]})
	if hechizo != null and _admite_hechizo(obj, "on_spell_hit"):
		obj.call("on_spell_hit", rune, dir, hechizo)
	else:
		obj.call("on_spell_hit", rune, dir)
	ultimo_impacto = Vector3.INF
	ultimo_nivel = 0
	ultimo_gesto = ""
	return reacciona


## 26/12 (Fase 5): el objeto acusa un golpe que no le hace nada, con un temblor leve (el destello y el sonido del choque ya los pone `Sensacion3D.impacto_mundo`).
## Lo pide a quien tenga `contacto_sin_efecto`; con veda por objeto, para que un haz sostenido no lo tenga temblando.
const VEDA_SIN_EFECTO_MS: int = 420

func _contacto_sin_efecto(obj: Node) -> void:
	if not Sensacion3D.ACTIVA or not obj.has_method("contacto_sin_efecto"):
		return
	var ms: int = Time.get_ticks_msec()
	if ms < int(obj.get_meta(&"sin_efecto_hasta_ms", 0)):
		return
	obj.set_meta(&"sin_efecto_hasta_ms", ms + VEDA_SIN_EFECTO_MS)
	obj.call("contacto_sin_efecto")


## 21/12: la FORMA del golpe que está recibiendo un objeto (`Materia.gesto`). Con el Hechizo delante manda él (la previsión pregunta sin golpear); sin él, la del golpe en curso.
static var ultimo_gesto: String = ""

static func gesto_del_golpe(hechizo: Hechizo) -> String:
	return Materia.gesto(hechizo) if hechizo != null else ultimo_gesto


## H6: ¿declara el método `metodo` de `obj` un tercer argumento (el `hechizo`)? Se mira UNA vez por script y método (la lista de métodos es cara); un objeto sin script no lo admite.
static var _admite_hechizo_cache: Dictionary = {}

static func _admite_hechizo(obj: Node, metodo: String) -> bool:
	var sc: Script = obj.get_script() as Script
	if sc == null:
		return false
	var clave: String = "%d/%s" % [sc.get_instance_id(), metodo]
	if _admite_hechizo_cache.has(clave):
		return bool(_admite_hechizo_cache[clave])
	var admite: bool = false
	for m in obj.get_method_list():
		if String(m["name"]) == metodo:
			admite = (m["args"] as Array).size() >= 3
			break
	_admite_hechizo_cache[clave] = admite
	return admite


## H6: ¿cambia algo de verdad este hechizo en `obj`? (`spell_reacts`; sin el método, sí). Le pasa el `Hechizo` solo si el objeto declara el tercer argumento. Es la misma consulta
## para `_golpear`, el trazado de la bola, el haz y la previsión (`PrevisionHechizo`), así que no pueden discrepar.
static func reacciona_a(obj: Node, rune: RuneData, dir: Vector3, hechizo: Hechizo = null) -> bool:
	if not obj.has_method("spell_reacts"):
		return true
	if hechizo != null and _admite_hechizo(obj, "spell_reacts"):
		return bool(obj.call("spell_reacts", rune, dir, hechizo))
	return bool(obj.call("spell_reacts", rune, dir))


## 28/10 · A2 (previsión): el empuje que `_golpear` da a `obj` ANTES de su `on_spell_hit` (el viento empuja, la atracción tira), sin darlo: {dir, fuerza} o {} si no empuja. Es la decisión
## que `_golpear` ejecuta con `push`, extraída para que la previsión del indicador (`PrevisionHechizo`) y el golpe real no puedan divergir.
static func empuje_de_golpe(obj: Node, rune: RuneData, dir: Vector3, punto: Vector3, atrae: bool, desde: Vector3, hechizo: Hechizo = null) -> Dictionary:
	var es_viento: bool = Materia.sopla(Materia.de(hechizo if hechizo != null else rune))       # H6: un aire (gas que empuja), no «lleva la etiqueta viento»
	if not ((es_viento or atrae) and obj.has_method("push")):
		return {}
	if atrae:
		var hacia: Vector3 = desde - (obj as Node3D).global_position
		hacia.y = 0.0
		if hacia.length() > 0.01:
			return {"dir": hacia.normalized(), "fuerza": FUERZA_EMPUJE * (1.0 if es_viento else 0.7)}
		return {}
	var emp: Vector3 = dir
	if emp.length() < 0.01:
		emp = (obj as Node3D).global_position - punto
		emp.y = 0.0
		emp = emp.normalized()
	return {"dir": emp, "fuerza": FUERZA_EMPUJE}


## Nombre legible de un objeto golpeado para el registro: su `tipo` si lo tiene (Reactivo3D), si no su clase o su nombre.
func _nombre_de_objeto(obj: Node) -> String:
	var t: Variant = obj.get("tipo")
	if t != null and String(t) != "":
		return String(t)
	var sc: Variant = obj.get_script()
	if sc is Script and String((sc as Script).get_global_name()) != "":
		return String((sc as Script).get_global_name())
	return String(obj.name) if String(obj.name) != "" else obj.get_class()


## =====================================================================================================
##  Burbuja de la barrera (Fase 12)
## =====================================================================================================
## 13/11 (T9): aquí estaba el camino «Campo» (`_una_ola` → `_crear_campo`: muros, corros, ondas, columnas, tierra quieta…), que el juego ya no usaba desde R3 (17/10): lo que se queda lo hacen `HechizoVivo`,
## `SolidezV2` y `ZonaV2`. Solo sobrevive la burbuja (`Burbuja`), como mecanismo sin glifo que la lance.

## Cuánto vive la burbuja: la barrera quieta dura el doble de lo normal, y como poco `VIDA_MIN_BARRERA`.
func vida_burbuja(calidad: float = 1.0) -> float:
	return maxf(Sigils.BASE_LIFETIME * Sigils.quality_factor(calidad) * MULT_VIDA_BARRERA, VIDA_MIN_BARRERA)


## Levanta la burbuja de `elemento` sobre la jugadora: UNA esfera de RADIO_BURBUJA centrada en ella (+ ALTO_BURBUJA) que le sigue. No bloquea los hechizos de la propia jugadora (salen de dentro sin chocar).
## La nueva sustituye a la vieja (`_proteger_con`). Hoy no la lanza ningún glifo: la usan `prueba_barrera` y `prueba_canouro_v2` para medir el mecanismo.
func levantar_burbuja(rune: RuneData, elemento: String, calidad: float = 1.0) -> Burbuja:
	var b := Burbuja.new()
	b.lanz = self
	b.rune = rune
	b.elemento = elemento
	b.vida = vida_burbuja(calidad)
	b.name = "Burbuja_" + elemento
	b.punto = (jugador as Node3D).position + Vector3(0.0, ALTO_BURBUJA, 0.0)
	b.sigue = jugador as Node3D
	mundo.add_child(b)
	SonidoPersistencia3D.registrar(b, elemento, null, Callable(b, "centro"))
	_visual_burbuja(elemento, b)
	_proteger_con(b)
	manifestaciones_vivas += 1
	b.tree_exited.connect(Lanzador3D._burbuja_terminada.bind(weakref(self)))
	return b


## =====================================================================================================
##  MATERIA V2 (R2): el estado del elemento decide qué ES el volumen
## =====================================================================================================
##
## Aquí no hay ni un `if elemento == …`: el camino es  geometría (celdas × niveles)  →  `RuneData.estado`  →  un método por estado
## (MATERIA_V2)  →  las cifras (persiste, empuje, pisable, deja) salen del RuneData. Lo que NO se resuelve por dato queda anotado en el diario.
## Las propiedades (`viaja`, `solidez`, `copias`, `rebotes`, `crece`) las aplica el CICLO DE VIDA de abajo (R3): este bloque solo sabe qué
## hace cada estado con UNA tanda de casillas.

# =============================== CICLO DE VIDA V2 (R3) ===============================

## SONIDO POR FASE (MEJORAS_POTENCIA §1): «<elemento>_carga» al empezar el conjuro, «<elemento>_disparo» al salir y «<nombre derivado>_impacto» al
## materializarse. Si el nombre no está en `Sfx.CATALOGO`, cae en el sonido del elemento de siempre (elem_*): así suena hoy y mejora solo cuando el Pipeline dé de alta
## los nuevos. Cada fase pide su sonido UNA vez (queda anotado en `sonidos_fase` para las pruebas). `Sfx` es del Pipeline: aquí solo se llama.
func _sonar_fase_v2(fase: String, elemento: String, derivado: String = "", en: Vector3 = Vector3.ZERO, emisor: Node3D = null) -> void:
	var nombre: String = "%s_%s" % [derivado if fase == "impacto" and derivado != "" else elemento, fase]
	var real: String = nombre if Sfx.CATALOGO.has(nombre) else elemento
	# 2/11 (tarea R): si hay un impacto grabado PARA EL ELEMENTO («fuego_impacto», lentikula Basic/Druid cuando se bajen), suena ese antes que el derivado (x_mano_impacto…). Sin entradas, nada cambia.
	if fase == "impacto" and Sfx.CATALOGO.has("%s_impacto" % elemento):
		real = "%s_impacto" % elemento
	# 6/12 (revisión SFX, R01): si este impacto acierta una debilidad (marcada en el mismo fotograma por `Sensacion3D.ping_debil`), el MISMO impacto suena reforzado; sin ping aparte.
	var db_extra: float = Sensacion3D.db_impacto_debil() if fase == "impacto" else 0.0
	sonidos_fase.append({"fase": fase, "pedido": nombre, "suena": real, "elemento": elemento, "db_extra": db_extra})
	if Sfx.CATALOGO.has(real):
		Sensacion3D.play_en_reforzado(emisor if is_instance_valid(emisor) else self, real, en if fase == "impacto" else _pos_mano(), 0.85 if fase == "carga" and real == elemento else 0.0, db_extra)


## PlayLog `receta_v2`: lo que se ha lanzado, en números (dimensiones, propiedades, estado, coste), para equilibrar sin adivinar.
func _registrar_receta_v2(hechizo: Hechizo, datos: Dictionary, manifestaciones: int) -> void:
	var sx: Vector3 = hechizo.semiejes
	PlayLog.event("receta_v2", {"pagina": int(datos["indice"]) + 1, "elemento": hechizo.elemento, "estado": hechizo.estado_materia,
		"x": snappedf(sx.x, 0.01), "y": snappedf(sx.y, 0.01), "z": snappedf(sx.z, 0.01),
		"niveles": hechizo.niveles, "propiedades": hechizo.propiedades_usadas(), "nombre": hechizo.forma,
		"coste_relativo": snappedf(hechizo.coste, 0.01), "coste_tinta": snappedf(hechizo.coste_tinta, 0.1),
		"casillas": manifestaciones, "calidad": snappedf(hechizo.calidad, 0.01), "ignorados": Array(hechizo.ignorados)})


## Marca el suelo de una casilla: es EL impacto del hechizo en ella (PruebaTest2._al_impactar, ESTADOS_SUELO.md). Las
## formas de Vfx3D.lanzar_forma son solo visuales y no emiten `impacto`, así que una casilla se marca aquí, una vez.
func marcar_celda(elemento: String, c: Vector2i) -> void:
	if elemento == "rayo":
		electrificar_celda(c)       # C2 (3/11): `deja = "electrificado"`; no pasa por la maqueta ni por `aplicar_accion` (el golpe a los objetos ya lo dio la descarga)
		return
	if mundo != null and en_mapa(c) and mundo.has_method("_al_impactar"):
		if _agua_o_hielo_en_altura(elemento, c):
			return
		var punto: Vector3 = centro_de(c, y_pies(c))
		mundo.call("_al_impactar", elemento, punto)
		al_impactar(elemento, punto)     # el hielo de un muro o corro tambien caduca a los 20 s (L3)


## C2 (3/11, decisión de Pablo): un hechizo de rayo deja `electrificada` (la caducidad es la del reloj oficial, `EstadosSuelo3D.DURA`: 2 s) SOLO en una casilla MOJADA o de AGUA; el rayo sobre suelo
## seco no deja nada. Un rayo sobre una casilla ya electrificada la renueva. Devuelve si la dejó.
func electrificar_celda(c: Vector2i) -> bool:
	if not en_mapa(c) or not (Terreno3D.estados.tiene(c, EstadosSuelo3D.MOJADA) or Terreno3D.es_agua(c)):
		return false
	Terreno3D.estados.mantener(c, EstadosSuelo3D.ELECTRIFICADA)
	return true


## H4 (DISENO_FUTURO §0b): agua, hielo y charcos SOLO existen a nivel 0. Una casilla con tierra o con una columna
## encima (altura >= 1) no recibe ese estado del suelo: el hechizo golpea el bloque, no el suelo de debajo.
func _agua_o_hielo_en_altura(elemento: String, c: Vector2i) -> bool:
	if (elemento == "agua" or elemento == "hielo") and altura_en(c) >= 1:
		PlayLog.event("estado_en_altura_rechazado", {"elemento": elemento, "celda": [c.x, c.y], "nivel": altura_en(c)})
		return true
	return false


## Todo impacto de Vfx3D pasa por aqui ANTES de llegar al suelo de PruebaTest2 (Jugador3D.montar la conecta en lugar
## de PruebaTest2._al_impactar): filtra H4 y despues deja que el mundo y `al_impactar` hagan lo de siempre.
func impacto_filtrado(elemento: String, punto: Vector3, factor := 1.0) -> void:
	if not _agua_o_hielo_en_altura(elemento, celda_de(punto)):
		if mundo != null and mundo.has_method("_al_impactar"):
			mundo.call("_al_impactar", elemento, punto)
	al_impactar(elemento, punto, factor)


## El dibujo de la burbuja: la CÚPULA de Vfx3D sobre la jugadora, que le sigue y dura lo que la burbuja.
func _visual_burbuja(elemento: String, b: Burbuja) -> void:
	if fx == null or not Vfx3D.ELEMENTOS.has(elemento):
		return
	var origen: Vector3 = (jugador as Node3D).position
	var centro: Vector3 = b.punto
	var pie_o := Vector3(origen.x, y_pies(celda_de(origen)), origen.z)
	var pie_c := Vector3(centro.x, y_pies(celda_de(centro)), centro.z)
	var antes: Array = fx.get_children()
	# Burbuja: el radio REAL (RADIO_BURBUJA, el de la colisión). Vfx3D multiplica `radio` por su `escala`, de ahí la división.
	# Mientras el Pipeline no tenga la forma "burbuja" se pide la "cupula" de siempre; cuando exista se usa sola (FORMAS).
	var esc_b: float = maxf(float(fx.get("escala")), 0.01)
	var forma_b: String = "burbuja" if Vfx3D.FORMAS.has("burbuja") else "cupula"
	fx.lanzar_forma(forma_b, elemento, pie_o, pie_c, {"radio": RADIO_BURBUJA / esc_b, "dura": b.vida,
		"rompe": elemento == "tierra" or elemento == "hielo"})
	for h in fx.get_children():
		if antes.has(h) or not (h is Node3D) or h is Light3D:
			continue
		# La raíz de la cúpula nace en el centro pedido y lleva mallas (esfera de shader o, en tierra, piedras).
		var d_xz := Vector2((h as Node3D).position.x - pie_c.x, (h as Node3D).position.z - pie_c.z)
		if d_xz.length() < 0.05 and not (h as Node).find_children("*", "MeshInstance3D", true, false).is_empty():
			b.visual = h as Node3D
			b.visual_rel = (h as Node3D).position - (jugador as Node3D).position
			break


## La burbuja protege: una a la vez (la nueva sustituye a la vieja, que se va sin reventar) y el jugador se la apunta para parar golpes.
## 16/10: ya no hay escudo de vida ni «×1,5 por barrera repetida» (8.5): la burbuja para UN impacto y revienta; repetirla es una nueva.
func _proteger_con(burbuja: Burbuja) -> void:
	if _barrera_activa != null and is_instance_valid(_barrera_activa) and _barrera_activa != burbuja:
		_barrera_activa.queue_free()
	_barrera_activa = burbuja


## ¿Hay una barrera viva que pueda parar este golpe? La llama Jugador3D.recibir_dano.
## 8/10 · LA BARRERA DEVUELVE SU ELEMENTO: cuando para el golpe de un enemigo, le aplica a ESE enemigo el elemento de la barrera
## de forma estándar (el mismo efecto que un hechizo de ese elemento: fuego quema, agua moja o cura al elemental, tierra
## ralentiza, hielo congela...) pero SIN daño directo: el daño del golpe ya lo ha absorbido ella. `desde` es la posición del
## atacante (la que pasa Combate3D a recibir_dano), con la que se localiza al enemigo.
func atacante_en(desde: Vector3) -> Combate3D:
	var mejor: Combate3D = null
	var dmin: float = 1.2
	for g in get_tree().get_nodes_in_group("combate3d"):
		if not is_instance_valid(g) or (g as Combate3D).muerto:
			continue
		var d: float = Vector2((g as Node3D).position.x - desde.x, (g as Node3D).position.z - desde.z).length()
		if d < dmin:
			dmin = d
			mejor = g as Combate3D
	return mejor


func aplicar_elemento(enemigo: Combate3D, elemento: String) -> void:
	if enemigo == null or not is_instance_valid(enemigo) or enemigo.muerto or elemento == "":
		return
	for k in rune_database.keys():
		var r: RuneData = rune_database[k]
		if Objetos.elemento_de(r) == elemento:
			var sin_dano: Hechizo = Hechizo.construir(r, {})        # el elemento solo, sin daño: aplica su estado y su empuje
			sin_dano.dano = 0.0
			var dir: Vector3 = enemigo.position - jugador.position
			dir.y = 0.0
			enemigo.golpe(sin_dano, dir.normalized() if dir.length() > 0.01 else Vector3.ZERO)
			PlayLog.event("barrera_aplica_elemento", {"elemento": elemento, "a": enemigo.nombre})
			return


func absorber_golpe(cantidad: float, desde: Vector3) -> bool:
	if _barrera_activa == null or not is_instance_valid(_barrera_activa):
		_barrera_activa = null
		return false
	var absorbido: bool = _barrera_activa.absorber(cantidad, desde)
	if absorbido:
		Sfx.play_en(self, "burbuja_rota", _pos_mano())     # la protección mágica revienta; la madera queda para el escudo físico
	return absorbido


## ¿Hay una burbuja VIVA que contenga este punto? Para lo ajeno que vuela (la flecha de un goblin) y quiere saber si ya la tocó.
func burbuja_contiene(p: Vector3) -> bool:
	return _barrera_activa != null and is_instance_valid(_barrera_activa) and _barrera_activa.contiene(p)


## 5/12 (guardia): la GUARDIA de la jugadora (jugador/guardia.gd) si está LEVANTADA; null si no hay o está baja. No es una `Burbuja`: se consulta aparte.
func guardia_alzada() -> Guardia:
	if jugador == null or not is_instance_valid(jugador):
		return null
	var g: Variant = jugador.get("guardia")
	return g as Guardia if (g is Guardia and (g as Guardia).levantada) else null


## ¿Hay una guardia levantada que contenga este punto? Lo preguntan lo ajeno que vuela (flechas, bolas) igual que `burbuja_contiene`.
func guardia_contiene(p: Vector3) -> bool:
	var g: Guardia = guardia_alzada()
	return g != null and g.contiene(p)


## Algo AJENO con `elemento` ("" = golpe o flecha normal) toca la burbuja en `punto`: la burbuja revienta con él. Devuelve true si
## había una burbuja que lo ha parado. `atacante` (opcional) recibe el elemento de la burbuja, como en el golpe cuerpo a cuerpo (8/10).
func burbuja_recibe(elemento: String, punto: Vector3, atacante: Combate3D = null) -> bool:
	if _barrera_activa == null or not is_instance_valid(_barrera_activa):
		_barrera_activa = null
		return false
	var reventada: bool = _barrera_activa.reventar(elemento, punto, atacante)
	if reventada:
		Sfx.play_en(self, "burbuja_rota", punto)     # 25/11: estallido amortiguado B aprobado, separado de madera
	return reventada


## Lo que le pasa al mundo cuando una burbuja de `barrera` revienta con `recibido` en `punto` (tabla REACCIONES_BURBUJA). Estática: se
## mide sin lanzador. Devuelve el nombre de la reacción: «vapor», «charco», «absorbe» (la tierra) o «» (ninguna).
static func reaccion_burbuja(barrera: String, recibido: String, punto: Vector3) -> String:
	var r: Array = (REACCIONES_BURBUJA.get(barrera, {}) as Dictionary).get(recibido, [])
	if r.is_empty():
		return "absorbe" if barrera == "tierra" else ""
	var nombre: String = String(r[0])
	if nombre == "vapor" and Mundo3D.actual != null:
		Mundo3D.actual.avisar_impacto(punto, "vapor", RADIO_BURBUJA)       # la maqueta pinta la bocanada (ver _al_impacto_mundo)
	var accion := AccionElemental.nueva(String(r[1]), punto)
	accion.toca_suelo = false      # solo agua de la simulación: la maqueta no pinta nada en el suelo ahí, y el estado no debe saber más que la imagen
	Mundo3D.aplicar_accion(accion)     # evapora el agua del punto / echa el charco
	return nombre


## 27/11 (decisión de Pablo): la tierra puede levantarse sobre agua SOLO en las POZAS de la Coca (casilla → true). Las registra `Coca3D` (`registrar_poza`) y las olvida al salir del árbol.
var pozas_tapables: Dictionary = {}
## 28/11 (Pablo: «tiene que salir con suelo + tierra, no con línea. Línea I es un muro, la línea horizontal púas que salen»): las pozas se tapan SOLO con la losa de tierra + suelo + flecha
## (`GlifoSuelo.plan_tramo`). El muro (ᛁ vertical o barrera) ya no levanta su bloque sobre una poza: para él es agua, como cualquier otra. `true` devuelve lo del 27/11 (el bloque del muro tapa la poza).
static var POZAS_CON_MURO: bool = false


func registrar_poza(c: Vector2i) -> void:
	pozas_tapables[c] = true


func olvidar_poza(c: Vector2i) -> void:
	pozas_tapables.erase(c)


## ¿Un enemigo con `ocupa(c)` (la Coca, emergida) está en la casilla `c`? Sobre ella no se levanta tierra.
func _la_coca_ocupa(c: Vector2i) -> bool:
	for n in get_tree().get_nodes_in_group("coca"):
		if is_instance_valid(n) and n.has_method("ocupa") and bool(n.call("ocupa", c)):
			return true
	return false


## ¿Lo ÚNICO que bloquea la casilla `c` es su agua? Solo se pregunta de una poza registrada: sin barrera viva encima, el bloqueo de la letra «~» no cuenta.
func _solo_agua_bloquea(c: Vector2i) -> bool:
	if not POZAS_CON_MURO or not pozas_tapables.has(c) or letra_de(c) != "~":
		return false
	return solidez_en(centro_de(c, Terreno3D.alto_suelo + 0.8)) == null


## ¿Se puede construir un bloque (tierra, hielo) de `niveles` de alto en la casilla `c`? "" = sí; si no, el MOTIVO en una frase corta para el aviso. Es la regla que usa `construir_tierra`
## (fuera del mapa, agua o puente, bloqueada, cornisa permanente, encima de la jugadora o de un enemigo) más el tope de altura que se sube (`Jugador3D.MAX_NIVELES_SUBIBLES`), sacada aquí
## para poder preguntarla EN SECO antes de cobrar (`rechazo_de_construccion`): sin esto, un sólido que no cabía se rechazaba en silencio con la tinta y la recarga ya gastadas.
## `sobre_agua`: el hielo hiela el agua que cubre (marcar_celda) y por eso sí cabe sobre ella; la tierra no.
## 27/12/2026 (MS-1044): `sobre_cornisa` (lo pide el glifo Posición, `POSICION_SOBRE_CORNISA`): la cornisa permanente deja de ser motivo de rechazo; el bloque se apoya encima. El resto, igual.
func puede_construir_en(c: Vector2i, niveles: int = 1, sobre_agua: bool = false, sobre_cornisa: bool = false) -> String:
	if not en_mapa(c):
		return "fuera del mapa"
	if Terreno3D.es_vacio(c):
		return "no hay suelo"
	if Terreno3D.plataformas_tierra.has(c):
		return "ya hay una plataforma"
	# 27/11 (la Coca): una POZA registrada (`registrar_poza`) admite la tierra aunque sea agua: ni «es agua», ni la letra «~», ni el bloqueo que es solo del agua. El agua que no es poza, igual que siempre.
	var poza: bool = POZAS_CON_MURO and pozas_tapables.has(c)
	if poza and _la_coca_ocupa(c):
		return "está la Coca"
	# El agua de un río está «bloqueada» por sí misma: el hielo que la hiela no se rechaza por eso (hielo quieto sobre agua = helarla, como antes), la tierra sí.
	var hiela_agua: bool = sobre_agua and es_agua(c)
	if not sobre_agua:
		if es_agua(c) and not poza:
			return "es agua"
		var l: String = letra_de(c)
		if (l == "~" and not poza) or l == "b":
			return "es agua o puente"
	if bloqueada(c) and not hiela_agua and not _solo_agua_bloquea(c):
		return "la casilla está ocupada"
	if not sobre_cornisa and Terreno3D.permanentes.has(c):
		return "hay una cornisa"
	if jugador != null and bool(jugador.call("ocupa", c)):
		return "estás encima"
	for g in get_tree().get_nodes_in_group("combate3d"):
		if is_instance_valid(g) and celda_de((g as Node3D).position) == c:
			return "hay un enemigo"
	# 3/11: la altura ya no es motivo de rechazo (ver `GeometriaV2.aviso_materia`): un bloque alto se construye y no se puede pisar.
	return ""


## ¿El sólido quieto que se va a lanzar (`datos` de `cast_page`) puede construirse donde nace (`origen`)? "" = sí (o no es un sólido quieto: no hay nada que mirar); si no, el motivo.
## Se pregunta ANTES de cobrar tinta y recarga. Mira la casilla apuntada (la que el rasterizado incluye siempre) y que no esté más lejos del anillo de alcance (`ALCANCE_ORIGEN`).
func rechazo_de_construccion(datos: Dictionary, origen: Vector3, dir: Vector3 = Vector3.ZERO) -> String:
	var receta: Receta3D = datos.get("receta")
	var rune: RuneData = datos.get("rune")
	if receta == null or rune == null or jugador == null:
		return ""
	var h: Hechizo = hechizo_de(datos)      # H1: el de `_preparar_pagina` (copiado); sin él (laboratorios, pruebas), se construye
	if h == null:
		return ""
	if h.es_piedra_tierra():
		return ""           # 7/12/2026 (Pablo): la piedra escudo levita junto a la jugadora: no se construye en ninguna casilla, así que no hay nada que rechazar
	if h.suelo:
		if h.glifos.has("posicion"):
			# 28/11: con posición el suelo se planta en la casilla apuntada, con los mismos rechazos de alcance y línea libre que la posición de siempre (lo del vacío o el agua lo dice `GlifoSuelo.rechazo`)
			var motivo_s: String = _rechazo_de_posicion(h, origen)
			if motivo_s != "":
				return motivo_s
		return GlifoSuelo.rechazo(self, h, origen, dir)       # ᛒ suelo: lo que no se puede plantar ahí (agua con tierra, vacío, casilla ocupada…) se dice ANTES de cobrar
	if h.glifos.has("posicion"):
		var motivo_p: String = _rechazo_de_posicion(h, origen)
		if motivo_p != "":
			return motivo_p
		# 27/12/2026 (MS-1044): con `POSICION_SOBRE_CORNISA`, el muro que NO levanta terreno (agua: `rune.pisable` false) no pasa por las reglas del bloque (no construye nada: valía igual sin Posición),
		# y al que sí lo levanta (tierra) la cornisa deja de rechazarlo. Lo demás sigue: «estás encima» (24/12, `prueba_posicion_pies` 1c), «hay un enemigo», el agua.
		if h.solidez > 0.0 and not h.viaja and dir != Vector3.ZERO and (rune.pisable or not POSICION_SOBRE_CORNISA):
			for c in GeometriaV2.celdas(h.geo(), Vector2(origen.x, origen.z), Vector2(dir.x, dir.z), Terreno3D.casilla):
				var motivo: String = puede_construir_en(c, h.niveles, false, POSICION_SOBRE_CORNISA)
				if motivo != "":
					return motivo
	if not h.solido_quieto:
		return ""
	# Una barrera (solidez > 0) protege con su SolidezV2 aunque el bloque de tierra de debajo no quepa (el muro que nace en tu propia casilla y te cubre: escenario_bosque_01_v01 4.6): se lanza como siempre.
	# 12/11: salvo sobre una PLATAFORMA de tierra (escalón o puente): `construir_tierra` no levanta nada encima (`puede_construir_en`), así que la barrera se
	# lanzaba, cobraba tinta y recarga y no aparecía nada. Ahora se rechaza aquí, antes del cobro, si alguna casilla de su huella es una plataforma.
	if h.solidez > 0.0 and not h.es_plataforma_tierra():
		if rune.pisable and not h.viaja:
			var d2 := Vector2(dir.x, dir.z)
			if d2.length() < 0.001:
				d2 = Vector2.RIGHT
			var casillas_muro: int = 0
			var en_agua: int = 0
			for c in GeometriaV2.celdas(h.geo(), Vector2(origen.x, origen.z), d2.normalized(), Terreno3D.casilla):
				if Terreno3D.plataformas_tierra.has(c):
					return "ya hay una plataforma"
				if pozas_tapables.has(c) and _la_coca_ocupa(c):
					return "está la Coca"        # 27/11: la barrera de tierra no se levanta (ni su bloque ni su muro) sobre la poza de la que sale la Coca
				casillas_muro += 1
				if en_mapa(c) and es_agua(c):
					en_agua += 1
			# 28/11 (playtest de Pablo en el Lago de la Coca: «¿por qué aparece esto?»): un muro de tierra lanzado ENTERO sobre agua salía, cobraba y dibujaba una cúpula marrón con rocas
			# flotando, sin ningún bloque debajo (la tierra no cuaja en el agua) y con su solidez puesta. Si no tiene ni una casilla donde apoyarse, se rechaza antes de cobrar.
			if casillas_muro > 0 and en_agua == casillas_muro and h.elemento == "tierra" and not POZAS_CON_MURO:
				return TierraHundida.AVISO            # 19/12 (tierra_identidad): el mismo texto que cuando se hunde a la vista
		return ""
	if h.en_punto:
		var lejos: Vector3 = origen - (jugador as Node3D).position
		lejos.y = 0.0
		if lejos.length() > ALCANCE_ORIGEN * Terreno3D.casilla + TOLERANCIA_ALCANCE_U:
			return "queda fuera de tu alcance"
	var c: Vector2i = celda_de(origen)
	if h.es_plataforma_tierra():
		return _rechazo_anclaje_tierra(c)
	# 27/12/2026 (MS-1044): el bloque quieto con Posición se puede poner encima de una cornisa.
	return puede_construir_en(c, h.niveles, rune.deja == "helado", POSICION_SOBRE_CORNISA and h.glifos.has("posicion"))


## ¿Vale el punto señalado con el glifo Posición? "" = sí. La única copia de la regla: distancia, alcance, suelo libre y línea de visión.
## El suelo (ᛒ) no mira aquí el vacío ni lo ocupado: lo dice `GlifoSuelo.rechazo`, que sabe tender sobre una sima.
func _rechazo_de_posicion(h: Hechizo, origen: Vector3) -> String:
	var yo: Vector3 = (jugador as Node3D).position
	var destino: Vector2i = celda_de(origen)
	var distancia: float = Vector2(origen.x - yo.x, origen.z - yo.z).length()
	if not POSICION_BAJO_PIES and (distancia < RADIO_MIN_POSICION * Terreno3D.casilla or destino == celda_de(yo)):
		return "Posición: apunta al menos a una casilla de ti"
	if distancia > ALCANCE_ORIGEN * Terreno3D.casilla + TOLERANCIA_ALCANCE_U:
		return "queda fuera de tu alcance"
	if not h.suelo and (not en_mapa(destino) or Terreno3D.es_vacio(destino) or (bloqueada(destino) and not _solo_agua_bloquea(destino))):
		return "el punto necesita suelo libre"
	if not en_su_casilla(origen) and not linea_libre_posicion(yo, origen):       # 8/12: un muro bajo (grosor 1) no la tapa: la posición lanza por encima
		return "algo tapa el punto"
	return ""


## 7/12/2026 (Pablo, D02) · TOQUE BÁSICO: la casilla donde actúa. La de DELANTE de la jugadora según el eje dominante de lo apuntado (el mismo criterio que `GlifoSuelo.celda_base` y el tramo de tierra:
## `GlifoSuelo.paso_de`); si delante se sale del mapa, es vacío o hay una pared (una casilla bloqueada en la que no hay nada que reaccione), se queda en la de la jugadora (`origen`).
## Un objeto que reacciona (seto, brasero, cuerda, enemigo, hielo, agua) NO cuenta como pared aunque bloquee la casilla: el toque está hecho justo para eso.
func celda_de_toque(origen: Vector3, dir: Vector3) -> Vector2i:
	var pies: Vector2i = celda_de(origen)
	if Vector2(dir.x, dir.z).length() < 0.001:
		return pies
	var c: Vector2i = pies + GlifoSuelo.paso_de(dir)
	if not en_mapa(c) or Terreno3D.es_vacio(c):
		return pies
	if bloqueada(c) and not _hay_algo_que_reacciona_en(c):
		return pies
	return c


## ¿Hay en la casilla `c` algo con lo que el fuego o el agua hagan algo (reactivos, lo que arde, enemigos, lo que toca agua, hielo o agua)? Solo se pregunta para no tomar por pared el sitio de un objeto.
func _hay_algo_que_reacciona_en(c: Vector2i) -> bool:
	if es_agua(c) or Terreno3D.hielo_fisico(c):
		return true
	if not is_inside_tree():
		return false
	for grupo in ["reactivo3d", Reactivo3D.GRUPO_ARDE, "combate3d", HechizoVivo.GRUPO_TOCA_AGUA, HechizoVivo.GRUPO_TOCABLE]:
		for n in get_tree().get_nodes_in_group(grupo):
			if is_instance_valid(n) and n is Node3D and celda_de((n as Node3D).global_position) == c:
				return true
	return false


## 7/12/2026 (Pablo, D02) · TOQUE BÁSICO: de dónde y hacia dónde sale un hechizo `toque`. Devuelve {origen, dir, celda, centro}: `celda` es la de `celda_de_toque`, `centro` el centro de esa casilla,
## `dir` el eje de la casilla (cuatro direcciones, sin diagonales) y `origen` el punto del que hay que partir para que el volumen del toque (que se adelanta `GeometriaV2.adelanto` casillas, como todo
## volumen quieto) quede CENTRADO en la casilla: así cubre la casilla entera y no toca la de al lado. Un hechizo que no es toque sale tal cual (`celda` = la del origen). Lo llaman `HechizoVivo.crear`
## y `HechizoVivo.prever` (una sola vez cada uno: el resultado NO se vuelve a ajustar) y la previsión del indicador.
func ajustar_toque(h: Hechizo, origen: Vector3, dir: Vector3) -> Dictionary:
	if h == null or not h.toque:
		return {"origen": origen, "dir": dir, "celda": celda_de(origen), "centro": origen}
	var c: Vector2i = celda_de_toque(origen, dir)
	var eje: Vector2i = GlifoSuelo.paso_de(dir)
	var d3 := Vector3(float(eje.x), 0.0, float(eje.y))
	var centro: Vector3 = centro_de(c, origen.y)
	var adelanto_u: float = GeometriaV2.adelanto(h.geo()) * Terreno3D.casilla
	return {"origen": centro - d3 * adelanto_u, "dir": d3, "celda": c, "centro": centro}


func _rechazo_anclaje_tierra(c: Vector2i) -> String:
	if pozas_tapables.has(c):
		return "es agua"                    # la poza admite un BLOQUE, no una losa o puente: la losa quedaría flotando sobre el agua
	var motivo: String = puede_construir_en(c)
	if motivo != "":
		return motivo
	return "la plataforma necesita suelo firme" if Terreno3D.hielo_fisico(c) or Terreno3D.altura_en(c) != 0 else ""


## Se extiende por casillas contiguas de suelo firme en el eje dominante del apuntado.
## 24/11 (Pablo: «el puente se crea DESDE la tierra que existe, no de la nada»): la primera casilla tiene que ser suelo firme, y desde ahí
## el tramo SÍ se tiende sobre el VACÍO (precipicio, letra « ») a la altura de ese suelo, y sigue por suelo firme al otro lado. Sobre el agua
## no: el río es un muro natural (la losa se para en la orilla).
func celdas_plataforma_tierra(h: Hechizo, origen: Vector3, dir: Vector3) -> Array[Vector2i]:
	var c: Vector2i = celda_de(origen)
	var celdas: Array[Vector2i] = []
	var largo: int = h.longitud_plataforma_tierra()
	if largo == 0 or _rechazo_anclaje_tierra(c) != "":
		return celdas
	celdas.append(c)
	var paso := Vector2i(0, -1)
	if absf(dir.x) > absf(dir.z):
		paso = Vector2i(1 if dir.x > 0.0 else -1, 0)
	elif dir.z > 0.0:
		paso.y = 1
	var base: float = y_pies(c)
	for i in range(1, largo):
		c += paso
		if en_mapa(c) and Terreno3D.es_vacio(c) and not Terreno3D.plataformas_tierra.has(c):
			celdas.append(c)             # sobre el precipicio: la losa sigue a la altura del borde del que nace
			continue
		if _rechazo_anclaje_tierra(c) != "" or not is_equal_approx(y_pies(c), base):
			break
		celdas.append(c)
	return celdas


## `base_y` (18/11, ᛒ suelo): la cota del suelo en que se apoya la losa; sin ella (INF), la de pies de la primera casilla. Sobre el FONDO de un foso hay que pasarla (el nivel del borde), o la losa quedaría a ras del fondo.
## `emerge_s` (ronda 4, el tramo de tierra + suelo + flecha y las losas sueltas del suelo): ≥ 0 = la losa EMERGE desde abajo en `emerge_s` s y NO se pisa (no está en `Terreno3D.plataformas_tierra`) hasta que se asienta; entonces
## suelta su impacto de tierra (`GlifoSuelo.efecto_asentar`) y dura `vida` s CONTADOS DESDE QUE SE ASIENTA. Con el valor de siempre (< 0) se pisa desde el primer instante, como antes.
func levantar_plataforma_tierra(celdas: Array[Vector2i], vida: float, base_y: float = INF, emerge_s: float = -1.0) -> void:
	var base: float = y_pies(celdas[0]) if base_y == INF else base_y
	var alto: float = ALTO_LOSA_SUELO if emerge_s >= 0.0 else ALTO_PLATAFORMA_TIERRA       # ronda 5: las losas del suelo son más bajas que el escalón de tierra
	var centro: Vector3 = (centro_de(celdas[0], base) + centro_de(celdas.back(), base)) * 0.5
	var ext: Vector2i = (celdas.back() - celdas[0]).abs() + Vector2i.ONE
	var tamano := Vector3(float(ext.x) * Terreno3D.casilla, alto, float(ext.y) * Terreno3D.casilla)
	var pieza := Area3D.new()
	pieza.name = "PlataformaTierra"
	pieza.collision_layer = 1
	pieza.collision_mask = 0
	pieza.monitoring = false
	pieza.add_to_group("peso")
	var forma := BoxShape3D.new()
	forma.size = tamano
	var colision := CollisionShape3D.new()
	colision.shape = forma
	pieza.add_child(colision)
	# 18/11 (Pablo: «8 facetada»): la losa de RockForm (`TierraToy.MALLA_PLATAFORMA`), UNA POR CASILLA y cada una girada un cuarto de vuelta más que la
	# anterior, en vez de una sola losa estirada a todo el tramo (un puente de 4 casillas la deformaba ×4). No trae UV: textura de tierra en triplanar.
	var malla: Mesh = TierraToy.malla_roca(TierraToy.MALLA_PLATAFORMA)
	var material: ShaderMaterial = TierraToy.material_plataforma()
	for i in celdas.size():
		var visual := MeshInstance3D.new()
		visual.mesh = malla
		visual.material_override = material
		var en_pieza: Vector3 = centro_de(celdas[i], base) - centro
		visual.transform = TierraToy.asentar(malla, Basis(Vector3.UP, PI * 0.5 * float(i)), Terreno3D.casilla, tamano.y, Terreno3D.casilla,
			Vector3(en_pieza.x, -tamano.y * 0.5, en_pieza.z))
		pieza.add_child(visual)
	mundo.add_child(pieza)
	pieza.global_position = centro - Vector3.UP * alto * 0.5
	var emergiendo: bool = emerge_s >= 0.0
	pieza.create_tween().tween_property(pieza, "global_position:y", centro.y + alto * 0.5, emerge_s if emerge_s > 0.0 else 0.25)
	if not emergiendo:
		for c in celdas:
			Terreno3D.plataformas_tierra[c] = base + alto
	var entrada: Dictionary = {"celdas": celdas, "nodo": pieza, "alto": alto, "resta": maxf(vida, 1.0) + (maxf(emerge_s, 0.0) if emergiendo else 0.0)}
	if emergiendo:
		entrada["asienta"] = maxf(emerge_s, 0.0)
		entrada["cota"] = base + alto
		entrada["base"] = base
	_plataformas_tierra.append(entrada)


## 7/12/2026 (Pablo): tierra SOLA = PIEDRA ESCUDO que levita y sigue a la jugadora (ver `PiedraTierra`). Una sola viva: si ya había una, esa cae (y golpea en su casilla) y nace la nueva.
## `dir` = hacia donde se apunta (de ahí sale el lado en que flota al nacer); `vida_s` = `persiste` + `permanencia`.
func levantar_piedra_tierra(h: Hechizo, dir: Vector3, vida_s: float) -> PiedraTierra:
	if _piedra_tierra != null and is_instance_valid(_piedra_tierra):
		_piedra_tierra.soltar()
		_piedras_cayendo.append(_piedra_tierra)
	_piedra_tierra = PiedraTierra.crear(self, h, dir, vida_s)
	return _piedra_tierra


## Quita todas las piedras de tierra de golpe, sin que caigan ni golpeen (limpiar una sala de pruebas o un laboratorio). Devuelve cuántas quitó.
func retirar_piedras_tierra() -> int:
	var n: int = 0
	for p in [_piedra_tierra] + _piedras_cayendo:
		if p != null and is_instance_valid(p):
			(p as Node).queue_free()
			n += 1
	_piedra_tierra = null
	_piedras_cayendo.clear()
	return n


## La piedra viva (null si no hay ninguna).
func piedra_tierra() -> PiedraTierra:
	return _piedra_tierra if (_piedra_tierra != null and is_instance_valid(_piedra_tierra)) else null


## La piedra se rompió al caer: ya no es «la» piedra (la que la sustituyó, si la hay, sigue viva).
func piedra_rota(p: PiedraTierra) -> void:
	if _piedra_tierra == p:
		_piedra_tierra = null
	_piedras_cayendo.erase(p)


## ¿Hay una piedra de tierra que contenga este punto? Lo preguntan lo ajeno que vuela (flechas, bolas) igual que `burbuja_contiene` y `guardia_contiene`.
func piedra_contiene(p: Vector3) -> bool:
	var pt: PiedraTierra = piedra_tierra()
	return pt != null and pt.contiene(p)


## ¿Hay una losa levantándose (emergiendo, aún sin pisar) en `c`?
func losa_en_camino(c: Vector2i) -> bool:
	for pl in _plataformas_tierra:
		if (pl as Dictionary).has("asienta") and ((pl as Dictionary)["celdas"] as Array).has(c):
			return true
	return false


## Tramos de tierra + suelo + flecha que están CRECIENDO (ronda 4): {h, pasos, i, t, base, dura, grupo, paso, dir3, polvo, c0}. La casilla `i` sale cuando `t` llega a `i × GlifoSuelo.TRAMO_PASO_S`.
var _tramos: Array[Dictionary] = []

## 20/12/2026 · LA LOSA QUE TE LLEVA (tierra_identidad, lámina 7, F5; ver `LosaMontada`): lanzado el tramo (tierra + suelo + flecha), volver a pulsar su página antes de
## VENTANA_LOSA_S monta a la jugadora en una losa que nace bajo sus pies y cruza el vacío. El resto del tramo que aún no ha salido se cancela.
const VENTANA_LOSA_S: float = 0.8
var _losa_ventana: Dictionary = {}           ## {"pagina", "t", "h", "dir"} mientras se puede montar
var losa_montada: LosaMontada = null


func _abrir_ventana_losa(indice: int, h: Hechizo, dir: Vector3) -> void:
	_losa_ventana = {"pagina": indice, "t": VENTANA_LOSA_S, "h": h.copiar(), "dir": dir}


## Monta la losa ya (la llama `pulsar_pagina` con la ventana abierta; también las pruebas). Devuelve false si no se puede (ya hay una, la jugadora no está en suelo…).
func montar_losa() -> bool:
	if _losa_ventana.is_empty() or (losa_montada != null and is_instance_valid(losa_montada)) or jugador == null:
		return false
	var h: Hechizo = _losa_ventana["h"]
	var dir: Vector3 = _losa_ventana["dir"]
	_losa_ventana = {}
	if _tramos.size() > 0:
		var tr: Dictionary = _tramos.back()
		tr["i"] = (tr["pasos"] as Array).size()     # el resto del tramo no sale: lo sustituye la losa
	losa_montada = LosaMontada.crear(self, h, dir)
	return losa_montada != null


func losa_montada_acabada(l: LosaMontada) -> void:
	if losa_montada == l:
		losa_montada = null


func _avanzar_losa_montada(delta: float) -> void:
	if not _losa_ventana.is_empty():
		_losa_ventana["t"] = float(_losa_ventana["t"]) - delta
		if float(_losa_ventana["t"]) <= 0.0:
			_losa_ventana = {}
	if losa_montada != null and is_instance_valid(losa_montada):
		losa_montada.avanzar(delta)


func iniciar_tramo(tramo: Dictionary) -> void:
	_tramos.append(tramo)
	_avanzar_tramos(0.0)                                  # la casilla 0 sale en el mismo instante del lanzamiento


## Hace crecer los tramos con el reloj del juego (el mismo de las caducidades: determinista, lo miden las pruebas). Si una casilla ya no cabe, el resto del tramo se corta.
func _avanzar_tramos(delta: float) -> void:
	for tr in _tramos.duplicate():
		tr["t"] = float(tr["t"]) + delta
		var n: int = (tr["pasos"] as Array).size()
		while int(tr["i"]) < n and float(tr["t"]) + 0.000001 >= float(int(tr["i"])) * GlifoSuelo.TRAMO_PASO_S:
			if GlifoSuelo.paso_tramo(self, tr):
				tr["i"] = int(tr["i"]) + 1
			else:
				PlayLog.event("suelo_tramo_cortado", {"en": int(tr["i"]), "de": n})
				tr["i"] = n
		if int(tr["i"]) >= n:
			GlifoSuelo.fin_tramo(tr)
			_tramos.erase(tr)


func _avanzar_plataformas_tierra(delta: float) -> void:
	for plataforma in _plataformas_tierra.duplicate():
		if plataforma.has("asienta"):
			plataforma["asienta"] = float(plataforma["asienta"]) - delta
			if float(plataforma["asienta"]) <= 0.0:
				plataforma.erase("asienta")                     # ya subió: se pisa desde ahora y suelta su anillo y sus cascotes
				for c_a in (plataforma["celdas"] as Array):
					Terreno3D.plataformas_tierra[c_a] = float(plataforma["cota"])
					GlifoSuelo.efecto_asentar(self, c_a, float(plataforma["cota"]))
		plataforma["resta"] = float(plataforma["resta"]) - delta
		var resta: float = plataforma["resta"]
		var pieza: Area3D = plataforma["nodo"]
		pieza.visible = resta > AVISO_CADUCA or int(resta * 6.0) % 2 == 0
		if resta <= 0.0:
			_deshacer_plataforma_tierra(plataforma)


func _deshacer_plataforma_tierra(plataforma: Dictionary) -> void:
	var celdas: Array[Vector2i] = plataforma["celdas"]
	for c in celdas:
		Terreno3D.plataformas_tierra.erase(c)
	_plataformas_tierra.erase(plataforma)
	var pj: Jugador3D = jugador as Jugador3D
	if is_instance_valid(pj):
		var c: Vector2i = celda_de(pj.position)
		if celdas.has(c) and (Terreno3D.es_vacio(c) or es_agua(c) or Terreno3D.es_hueco_cauce(c)):
			pj.caer_de_plataforma(c, celdas[0])
	var pieza: Area3D = plataforma["nodo"]
	pieza.visible = true
	pieza.remove_from_group("peso")
	pieza.set_deferred("monitorable", false)
	var tw: Tween = pieza.create_tween()
	tw.tween_property(pieza, "position:y", pieza.position.y - float(plataforma.get("alto", ALTO_PLATAFORMA_TIERRA)), 0.2)       # baja lo que subió
	tw.tween_callback(pieza.queue_free)


## 6/12/2026 (Pablo, tras el playtest de «Pila y placa»: «haz que la tierra lleve peso; por tanto toda tierra que esté en esa casilla hará de peso»).
## ¿Hay TIERRA de un hechizo en la casilla `c`? Cualquiera de sus formas: la losa o el tramo de suelo ya asentado (`Terreno3D.plataformas_tierra`), el bloque
## (barrera), la capa de tierra + suelo plantada a los pies y el muro o volumen sólido de tierra (línea). Lo pregunta la placa (`Pulsador3D.peso_en_casilla`).
## La pedrada (tierra + flecha) no cuenta: pasa, no se queda en la casilla.
## 6/12/2026 (Pablo: «sí, que pese»): el haz de púas (tierra + ᛁ horizontal) no deja tierra, pero mientras las púas están fuera pesan en sus casillas.
## casilla → fotograma de física hasta el que pesa (así vale igual en las pruebas a fps fijos).
var _puas_tierra: Dictionary = {}
const PUAS_PESAN_MIN_S: float = 0.8      ## como poco esto, para que la placa (que lee cada cierto tiempo) llegue a verlas


func anotar_puas_tierra(celdas: Array, dura_s: float) -> void:
	var hasta: int = Engine.get_physics_frames() + int(ceil(maxf(dura_s, PUAS_PESAN_MIN_S) * float(Engine.physics_ticks_per_second)))
	for c in celdas:
		_puas_tierra[c as Vector2i] = hasta


func hay_tierra_en(c: Vector2i) -> bool:
	if Terreno3D.plataformas_tierra.has(c):
		return true
	if _puas_tierra.has(c):
		if int(_puas_tierra[c]) >= Engine.get_physics_frames():
			return true
		_puas_tierra.erase(c)
	for b in _bloques:
		if (b["celda"] as Vector2i) == c and int(b["niveles"]) > 0 and String(b.get("elemento", "tierra")) == "tierra":
			return true
	for s in suelos_vivos():
		if (s as GlifoSuelo).celda == c and (s as GlifoSuelo).elemento == "tierra":
			return true
	for s in _solideces_v2:
		if is_instance_valid(s) and not (s as Node).is_queued_for_deletion() and (s as SolidezV2).elemento == "tierra" and (s as SolidezV2).celdas.has(c):
			return true
	return false


## Un bloque de tierra en la casilla. Se apila hasta MAX_TIERRA_APILADA, caduca a los 25 s y hay un tope de
## MAX_NIVELES_TIERRA vivos a la vez (el más viejo se deshace antes). No se construye sobre agua, sobre algo
## sólido ni encima de alguien.
## `opc` (R2, solo lo pasa la materia V2; vacío = como siempre): resta (s que dura), color, apilar (bloques máx. en la casilla), v2 (no cuenta para
## el tope FIFO de MAX_NIVELES_TIERRA: un volumen entero no debe borrar la tierra que ya había).
## 27/12/2026 (MS-1044): sobre_cornisa (bool, lo pone la materia V2 con Posición) deja construir encima de una cornisa; la entrada guarda en `base` los niveles permanentes sobre los que se apoya.
func construir_tierra(c: Vector2i, dibujar: bool = true, opc: Dictionary = {}) -> bool:
	var sobre_cornisa: bool = bool(opc.get("sobre_cornisa", false))
	if puede_construir_en(c, 1, false, sobre_cornisa) != "":
		return false
	var base: int = int(Terreno3D.permanentes.get(c, 0)) if sobre_cornisa else 0      # 27/12/2026 (MS-1044)
	var entrada: Dictionary = {}
	for b in _bloques:
		if (b["celda"] as Vector2i) == c:
			entrada = b
	if entrada.is_empty():
		entrada = {"celda": c, "niveles": 0, "nodos": [], "resta": float(opc.get("resta", DURACION_TIERRA)), "v2": bool(opc.get("v2", false)), "elemento": String(opc.get("elemento", "tierra")), "base": base}      # 27/12/2026 (MS-1044): `base`
		_bloques.append(entrada)
	elif int(entrada["niveles"]) >= int(opc.get("apilar", MAX_TIERRA_APILADA)):
		entrada["resta"] = float(opc.get("resta", DURACION_TIERRA))
		return false
	entrada["niveles"] = int(entrada["niveles"]) + 1
	entrada["resta"] = float(opc.get("resta", DURACION_TIERRA))
	var n: int = int(entrada["niveles"])
	# 31/10 (REV 01 del checklist, Pablo: «el hielo está mezclado con tierra»): el hielo sólido usaba este mismo bloque y se vestía con las facetas de VfxTierra. Con `opc.elemento` = «hielo»
	# se llama BloqueHielo, no se viste de tierra y la caja lleva un material de hielo (translúcido, liso y brillante). La colisión, la altura y la duración no cambian.
	var es_hielo: bool = String(opc.get("elemento", "")) == "hielo"
	var bloque := Area3D.new()              # Area3D: así la placa de peso (grupo "peso") lo nota
	bloque.name = "BloqueHielo" if es_hielo else "BloqueTierra"
	bloque.collision_layer = 1
	bloque.collision_mask = 0
	bloque.monitoring = false
	bloque.add_to_group("peso")
	if es_hielo:
		bloque.add_to_group("bloque_hielo")       # su malla ya remata la arista; no lleva falda ni labio de tierra
	var cs := CollisionShape3D.new()
	var forma := BoxShape3D.new()
	forma.size = Vector3(Terreno3D.casilla * 0.8, Terreno3D.ALTO_NIVEL * 0.9, Terreno3D.casilla * 0.8)
	cs.shape = forma
	bloque.add_child(cs)
	var caja := BoxMesh.new()
	caja.size = Vector3(Terreno3D.casilla * 0.94, Terreno3D.ALTO_NIVEL, Terreno3D.casilla * 0.94) * (opc.get("escala", Vector3.ONE) as Vector3)   # 29/10: el perfil del volumen (HechizoVivo.perfil_solido); solo el dibujo
	var desplaza: Vector3 = opc.get("desplaza", Vector3.ZERO)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = opc.get("color", Color(0.5, 0.37, 0.24))
	mat.roughness = 1.0
	if es_hielo:
		mat.albedo_color = Color(0.72, 0.9, 1.0, 0.72)
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.roughness = 0.08
		mat.metallic_specular = 0.9
		mat.rim_enabled = true
		mat.rim = 0.6
	caja.material = mat
	var mi := MeshInstance3D.new()
	mi.mesh = caja
	mi.position = desplaza
	# 6/11 (entrada 422, Pablo): con el TierraToy encendido (`VfxToyJuego.usa_toy("tierra")`) el toy es la ÚNICA representación de la tierra: ni caja ni vestido (el bloque queda solo colisión). El hielo no cambia.
	var toy_tierra: bool = not es_hielo and VfxToyJuego.usa_toy("tierra")
	var facetado: bool = dibujar and VfxTierra.vestir_bloques and not es_hielo and not toy_tierra       # 21/10: GANCHO de dibujo (VFX de tierra): 4 trozos facetados que emergen en vez de la caja (no al hielo)
	mi.visible = dibujar and not facetado and not toy_tierra   # con el anillo de tierra dibujado encima, el bloque es solo colisión
	bloque.add_child(mi)
	# 27/12/2026 (MS-1044): la altura del nodo cuenta la cornisa sobre la que se apoya (`base`).
	var centro: Vector3 = centro_de(c, Terreno3D.alto_suelo + Terreno3D.ALTO_NIVEL * (float(int(entrada.get("base", 0)) + n) - 0.5))
	bloque.position = centro - Vector3(0, Terreno3D.ALTO_NIVEL * 0.6, 0)
	mundo.add_child(bloque)
	if bool(opc.get("sfx_persistencia", false)):
		SonidoPersistencia3D.registrar(bloque, String(opc.get("elemento", "tierra")), opc.get("sfx_linaje") as Object)
	if facetado:
		VfxTierra.vestir_bloque(bloque, caja.size, Vector3(centro.x, centro.y - Terreno3D.ALTO_NIVEL * 0.5, centro.z), desplaza)      # solo dibujo: la colisión de arriba no cambia
	(entrada["nodos"] as Array).append(bloque)
	var tw: Tween = bloque.create_tween()
	tw.tween_property(bloque, "position", centro, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_recalcular(c)
	_aplicar_tope_tierra()
	return true


## ᛒ suelo (18/11): apunta lo recién plantado (GlifoSuelo) y retira el más antiguo si ya hay `GlifoSuelo.MAX_VIVOS` (el suelo se mantiene legible: nunca una alfombra de trampas).
func registrar_suelo(s: GlifoSuelo) -> void:
	_suelos.append(s)
	# 28/11: las capas de un mismo TRAMO (tierra + suelo + flecha, `grupo` ≠ 0) cuentan como UN solo suelo para el tope
	while _suelos_contados() > GlifoSuelo.MAX_VIVOS:
		var viejo: GlifoSuelo = _suelos.pop_front()
		if is_instance_valid(viejo):
			var g: int = viejo.grupo
			viejo.retirar("desalojado")
			if g != 0:
				for otro in _suelos.duplicate():
					if is_instance_valid(otro) and (otro as GlifoSuelo).grupo == g:
						(otro as GlifoSuelo).retirar("desalojado")
						_suelos.erase(otro)


## Cuántos suelos cuentan para `GlifoSuelo.MAX_VIVOS`: cada suelo suelto, y cada tramo como uno.
func _suelos_contados() -> int:
	var grupos: Dictionary = {}
	var sueltos: int = 0
	for s in _suelos:
		if not is_instance_valid(s):
			continue
		var g: int = (s as GlifoSuelo).grupo
		if g == 0:
			sueltos += 1
		else:
			grupos[g] = true
	return sueltos + grupos.size()


## Lo plantado que sigue en pie (ni gastado, ni caducado, ni retirado).
func suelos_vivos() -> Array:
	var vivos: Array = []
	for s in _suelos:
		if is_instance_valid(s) and (s as GlifoSuelo).activo:
			vivos.append(s)
	return vivos


func _avanzar_suelos(delta: float) -> void:
	if _suelos.is_empty():
		return
	for s in _suelos.duplicate():
		if is_instance_valid(s) and (s as GlifoSuelo).activo:
			(s as GlifoSuelo).avanzar(delta)
	_suelos = _suelos.filter(func(s: Variant) -> bool: return is_instance_valid(s) and (s as GlifoSuelo).activo)


## ᛒ suelo, hielo sobre agua: el hielo de agua de esta casilla pasa a la lista de lo helado por un hechizo, para que al soltarse use el camino de siempre (`_derretir`: vapor, placa, agua que vuelve a bloquear).
func registrar_hielo_agua(c: Vector2i) -> void:
	if not _hielo.has(c):
		_hielo[c] = {"agua": true}


func _niveles_de_tierra() -> int:
	var n: int = 0
	for b in _bloques:
		if not bool(b.get("v2", false)):
			n += int(b["niveles"])
	return n


## El tope: si hay más de MAX_NIVELES_TIERRA bloques vivos, se deshace la entrada más antigua entera.
func _aplicar_tope_tierra() -> void:
	while _niveles_de_tierra() > MAX_NIVELES_TIERRA and _bloques.size() > 1:
		var peor: Dictionary = {}
		for b in _bloques:
			if bool(b.get("v2", false)):
				continue                            # los volúmenes V2 no entran en el FIFO (ver construir_tierra)
			if peor.is_empty() or float(b["resta"]) < float(peor["resta"]):
				peor = b
		if peor.is_empty():
			break
		_deshacer_bloque(peor)


func _deshacer_bloque(b: Dictionary) -> void:
	for n in (b["nodos"] as Array):
		if is_instance_valid(n):
			SonidoPersistencia3D.retirar(n as Node3D, true)
			var mi: Node3D = n as Node3D
			var tw: Tween = mi.create_tween()
			tw.tween_property(mi, "scale", Vector3(1.0, 0.02, 1.0), 0.2)
			tw.tween_callback(mi.queue_free)
	_bloques.erase(b)
	_recalcular(b["celda"] as Vector2i)
	tierra_deshecha.emit(b["celda"] as Vector2i)


## alturas[c] = lo más alto entre lo permanente, la tierra y las columnas de esa casilla.
## 27/12/2026 (MS-1044): cada bloque cuenta su `base` (la cornisa en la que se apoya). `alturas_temporales` guarda los niveles PROPIOS de la tierra, sin la base (así el dibujo saca la cota del suelo real).
func _recalcular(c: Vector2i) -> void:
	var n: int = int(Terreno3D.permanentes.get(c, 0))
	var n_tierra: int = 0                   # 6/11 (422): lo que debe a la tierra temporal (bloques de tierra, no de hielo, y columnas): solo lo lee el dibujo
	var tope_tierra: int = 0                # 27/12/2026 (MS-1044): la cota más alta de la tierra (con su base)
	for b in _bloques:
		if (b["celda"] as Vector2i) == c:
			var cota: int = int(b.get("base", 0)) + int(b["niveles"])
			n = maxi(n, cota)
			if String(b.get("elemento", "tierra")) != "hielo":
				n_tierra = maxi(n_tierra, int(b["niveles"]))
				tope_tierra = maxi(tope_tierra, cota)
	for k in _columnas:
		if (k["celda"] as Vector2i) == c:
			n = maxi(n, int(k["niveles"]))
			n_tierra = maxi(n_tierra, int(k["niveles"]))
			tope_tierra = maxi(tope_tierra, int(k["niveles"]))
	if n <= 0:
		Terreno3D.alturas.erase(c)
	else:
		Terreno3D.alturas[c] = n
	if n_tierra > 0 and tope_tierra >= n:
		Terreno3D.alturas_temporales[c] = n_tierra
	else:
		Terreno3D.alturas_temporales.erase(c)
	if Terreno3D.agua_sim != null:
		Terreno3D.agua_sim.refrescar_casilla(c)        # 11.4: la tierra levantada hace de presa; al caducar, el agua pasa


## =====================================================================================================
##  Lo que caduca: tierra (25 s), columnas e hielo (20 s) (4.1c)
## =====================================================================================================

func _avanzar_caducidades(delta: float) -> void:
	_avanzar_tramos(delta)
	_avanzar_losa_montada(delta)
	_avanzar_plataformas_tierra(delta)
	if _piedra_tierra != null and is_instance_valid(_piedra_tierra):
		_piedra_tierra.avanzar(delta)
		if _piedra_tierra != null and is_instance_valid(_piedra_tierra) and _piedra_tierra.estado != PiedraTierra.Estado.SIGUE:
			_piedras_cayendo.append(_piedra_tierra)             # se le acabó el tiempo: sigue cayendo, pero ya no es «la» piedra
			_piedra_tierra = null
	else:
		_piedra_tierra = null
	for p in _piedras_cayendo.duplicate():
		if is_instance_valid(p):
			(p as PiedraTierra).avanzar(delta)
		else:
			_piedras_cayendo.erase(p)
	_avanzar_suelos(delta)
	for b in _bloques.duplicate():
		b["resta"] = float(b["resta"]) - delta
		var aviso: bool = float(b["resta"]) < AVISO_CADUCA
		for n in (b["nodos"] as Array):
			if is_instance_valid(n):
				(n as Node3D).visible = not aviso or int(float(b["resta"]) * 6.0) % 2 == 0
		if float(b["resta"]) <= 0.0:
			_deshacer_bloque(b)
	for k in _columnas.duplicate():
		k["resta"] = float(k["resta"]) - delta
		if float(k["resta"]) <= 0.0:
			if is_instance_valid(k["nodo"]):
				(k["nodo"] as Node).queue_free()
			_columnas.erase(k)
			_recalcular(k["celda"] as Vector2i)
	# C2 (3/11): el Lanzador YA NO CUENTA el tiempo del hielo. El de suelo caduca en `EstadosSuelo3D` (`caducado` → `_al_caducar_estado`); el de agua, en `AguaSim3D` (`tomar_caducado`).
	_t_hielo += delta
	if _t_hielo >= 0.25:
		_t_hielo = 0.0
		for c in _hielo.keys():
			var e: Dictionary = _hielo[c]
			if not _casilla_helada(c as Vector2i):
				_hielo.erase(c)               # ya no está helada: o la fundió el fuego, o (hielo de agua) se le acabó el tiempo a la simulación
				if bool(e["agua"]) and Terreno3D.agua_sim != null and Terreno3D.agua_sim.tomar_caducado(c as Vector2i):
					_derretir(c as Vector2i, true)
				continue
			if hielo_permanente.has(c):
				# no caduca: se le quita la caducidad al estado (idempotente). El hielo de agua no la lleva (lo cuenta la simulación, que tampoco lo respeta: como siempre).
				Terreno3D.estados.poner(c as Vector2i, EstadosSuelo3D.HELADA, true, Terreno3D.estados.intensidad(c as Vector2i, EstadosSuelo3D.HELADA), 0.0)


func _casilla_helada(c: Vector2i) -> bool:
	return en_mapa(c) and Terreno3D.helada(c)      # B2: el estado oficial; la maqueta ya no tiene imagen propia


## Cada impacto de hielo o de agua puede haber helado una casilla: si es así, se apunta cuándo se deshace.
## Va DESPUÉS del manejador de PruebaTest2 (se conecta más tarde), así que el estado ya está escrito.
func al_impactar(elemento: String, punto: Vector3, factor := 1.0) -> void:
	# 11.4: el agua de la simulación Y (21/10) el estado del suelo (mojada, helada, quemada), con la misma regla que la maqueta acaba de pintar.
	# `aplicar_accion` es el único punto: ningún hechizo escribe estados por su cuenta.
	var accion := AccionElemental.nueva(elemento, punto)
	accion.factor_sintesis = factor
	if elemento=="viento" and is_instance_valid(jugador):
		accion.direccion = punto-jugador.position
	Mundo3D.aplicar_accion(accion)
	if elemento != "hielo" and elemento != "agua":
		return
	var c: Vector2i = celda_de(punto)
	if not en_mapa(c) or not _casilla_helada(c):
		return
	if _hielo.has(c):
		return                              # el hielo se aplica una vez: otro hielo encima NO renueva los 20 s (Pablo, 12/10)
	_hielo[c] = {"agua": letra_de(c) == "~"}
	if not Terreno3D.estados.caducado.is_connected(_al_caducar_estado):
		Terreno3D.estados.caducado.connect(_al_caducar_estado)
	PlayLog.event("hielo", {"celda": [c.x, c.y], "agua": letra_de(c) == "~"})


## C2 (3/11): al caducar la `helada` de una casilla de SUELO (el reloj oficial, `EstadosSuelo3D`), se sueltan el vapor y lo demás. La casilla ya quedó mojada (`AL_CADUCAR`).
## El fuego que funde el hielo NO pasa por aquí (quita la helada sin caducarla). El hielo de agua tampoco: lo cuenta la simulación (ver el bucle de `_process`).
func _al_caducar_estado(c: Vector2i, estado: String) -> void:
	if estado != EstadosSuelo3D.HELADA or not _hielo.has(c):
		return
	var e: Dictionary = _hielo[c]
	_hielo.erase(c)
	_derretir(c, bool(e["agua"]))


## El hielo se deshace: el agua vuelve a ser agua (y se vuelve a bloquear para quien camina) y el suelo
## neutro se queda mojado. Quien estuviera encima cae al agua (Jugador3D lo ve solo).
func _derretir(c: Vector2i, era_agua: bool) -> void:
	if Terreno3D.agua_sim != null:
		Terreno3D.agua_sim.helar_casilla(c, false)     # 11.4: el agua vuelve a correr
	if era_agua:
		Terreno3D.poner_helada(c, false)
		bloquear_celda(c)
	else:
		ReaccionesSuelo3D.derretir(c)      # el estado del suelo: sin escarcha y mojada (el suelo lo dibuja leyendo ese estado)
	if mundo != null and mundo.has_method("quitar_placa_hielo"):
		mundo.call("quitar_placa_hielo", c)      # 11.16: sin hielo no hay placa (antes lo hacía el canal B de la imagen de la maqueta)
	if fx != null:
		fx.vapor(centro_de(c, Terreno3D.alto_agua if era_agua else Terreno3D.alto_suelo))
	PlayLog.event("hielo_deshecho", {"celda": [c.x, c.y]})


func marcas_de_hielo() -> int:
	return _hielo.size()


func bloques_de_tierra() -> int:
	return _niveles_de_tierra()


## =====================================================================================================
##  Deshacer y vaciar: los huecos se liberan con el libro
## =====================================================================================================

func clear_sequence() -> void:
	super.clear_sequence()


## =====================================================================================================
##  RECETA V2: el volumen es un ELIPSOIDE (docs/GLIFOS_RECETA.md §2.1)
## =====================================================================================================
##
## Sin nombres de forma: lo que antes eran siete ramas escritas a mano (chorro, muro, arco, corro, columna…) aquí es SOLO el tamaño de
## tres semiejes. «Muro» es X grande, «pilar» es Y grande, «haz» es Z grande. El nombre se DERIVA al final, y solo para elegir la animación
## de lanzar, el cast point y el VFX (`nombre_derivado`).
##
## `g` es lo que devuelve `Hechizo.geo()` ({x, y, z: semiejes en casillas, props, …}). Marco local, orientado a la mirada:
## Z = hacia delante, X = de lado, Y = arriba. NACE EN LA MANO y QUIETO: el elipsoide se estira hacia delante manteniendo su
## extremo de atrás a RADIO_BASE_V2 de la mano, es decir, su centro se adelanta (z − radio base) casillas. Con los tres ejes en el radio
## base (sin glifos) es una esfera de una casilla de diámetro centrada en la mano.
const GeometriaV2 = preload("res://magia/geometria_hechizo.gd")


## =====================================================================================================
##  Receta en 3D: contadores + calidad → Hechizo
## =====================================================================================================

## 13/11 (T9): ya NO hereda de `SpellRecipe` (la receta 2D de `spellcaster.gd`). Se retiró con el camino «Campo» (`_una_ola`, `_crear_campo`) y `_sincronizar`: nadie leía ya sus campos antiguos
## (`travels`, `spread`, `blocks`, `height`, `copies`, `bounces`, `pulse`, `lifetime`…). Lo que sigue en pie es el adaptador: contadores + calidad → `Hechizo`.
class Receta3D extends RefCounted:
	## R3 (17/10): la receta V2 es la ÚNICA. Desaparecen `antigua`, el interruptor `V2`, `GLIFOS_GEO` y las siete ramas con nombre de
	## GeometriaHechizo: los contadores van directos a `Hechizo.construir` y `geo()` sale del `Hechizo`.

	## Glifos aparcados (17/10): se pueden dibujar sin romper nada, pero aún no hacen nada. La receta los apunta en `ignorados` y el
	## Lanzador avisa «Aún sin uso».
	const APARCADOS: PackedStringArray = ["atraccion", "espejo", "amplificar"]       # 30/10 (H5): «retardo» ya hace algo

	## Glifos que la v2 no conoce (los aparcados y cualquier otro): no rompen la receta, se anotan aquí.
	var ignorados: PackedStringArray = PackedStringArray()

	## Cuántas veces se dibujó cada glifo V2 (un multiconjunto: el orden de dibujo no cuenta).
	var contadores: Dictionary = {}

	## C2 (6/11/2026): el ORDEN de dibujo (un nombre V2 por glifo conocido). `contadores` sigue siendo el multiconjunto de siempre (coste, recarga, números); el orden solo lo lee
	## `Hechizo._aplicar_orden` para los pares con significado (`Hechizo.ORDEN_PARES`).
	var orden: Array[String] = []

	## Segundos de recarga de la página (el mayor de sus glifos, más `STACK_COOLDOWN` por cada repetido): `Sigils.cooldown_v2`.
	var cooldown: float = 0.0

	## Calidad del trazo, de 0 (justo aceptado) a 1 (limpio). La pone quien lanza.
	var calidad: float = 1.0

	## El parámetro (la dirección del sector de la receta 2D) se conserva porque muchos sitios escriben `Receta3D.new(Vector2.RIGHT)`; no se lee.
	func _init(_sector: Vector2 = Vector2.RIGHT) -> void:
		pass

	## Un glifo suma a su contador y la recarga sale de la tabla. `levitacion` (ᛏ) vale como `altura` (Sigils.ALIAS_V2): ya no tiene significado propio.
	func apply(sigil_name: String) -> void:
		_h = null                                          # H1: el Hechizo cacheado ya no vale
		var nombre: String = Sigils.glifo_v2(sigil_name)
		if Sigils.GLIFOS.has(nombre):
			contadores[nombre] = int(contadores.get(nombre, 0)) + 1
			orden.append(nombre)
			cooldown = Sigils.cooldown_v2(contadores)
		else:
			ignorados.append(sigil_name)

	## H1 (29/10, PLAN_SISTEMA_HECHIZOS): `Receta3D` es un ADAPTADOR «contadores + calidad → Hechizo». Guarda UN `Hechizo` (`_h`) y coste, nº de glifos, tamaño, geometría y forma salen de él: no hay
	## cálculo paralelo. Se rehace solo si cambian los contadores (`apply` lo invalida), la calidad o la runa que se pide. Sin runa pedida aún se construye `Hechizo.construir(null, ...)`;
	## en cuanto se pide `hechizo(rune)`, `geo()` y `forma()` leen el CON elemento (el `haz` y el `nombre` dependen de `estado_materia`: un sólido con ᛁ no es un haz). Coste, nº de glifos y recarga no dependen de la runa.
	var _h: Hechizo = null
	var _h_clave: String = ""
	var _h_runa: int = 0                                   ## id de instancia de la runa con la que se construyó `_h` (0 = sin elemento)

	func _clave() -> String:
		return "%s|%.4f|%s" % [str(contadores), calidad, str(orden)]      # C2: el mismo multiconjunto en otro orden puede dar otro hechizo (ráfaga, latido)

	## El `Hechizo` cacheado para ESTA runa (lo construye si no está). No lo toques: `hechizo()` devuelve una copia.
	func _cacheado(rune: RuneData, permitir_cinematico: bool = false) -> Hechizo:
		var id_runa: int = rune.get_instance_id() if rune != null else 0
		if _h != null and _h_clave == _clave() and _h_runa == id_runa:
			return _h
		var h: Hechizo = Hechizo.construir(rune, contadores, calidad, permitir_cinematico, orden)
		if h == null:
			return null                                    # runa cinemática sin permiso (ver Hechizo.construir)
		h.ignorados.append_array(ignorados)
		_h = h
		_h_clave = _clave()
		_h_runa = id_runa
		return _h

	## El cacheado que haya (con o sin elemento) mientras sirvan los contadores y la calidad; si no hay ninguno, el sin elemento.
	func _actual() -> Hechizo:
		if _h != null and _h_clave == _clave():
			return _h
		return _cacheado(null)

	## HC2: el `Hechizo` que sale de esta receta con un elemento (los glifos dibujados, la calidad del trazo y lo que la receta no conoce, anotado en `ignorados`). Es una COPIA del cacheado:
	## quien lo recibe (el lanzador, los laboratorios) puede tocarlo sin ensuciar la receta. Pedirlo dos veces con la misma runa no construye dos veces.
	func hechizo(rune: RuneData, permitir_cinematico: bool = false) -> Hechizo:
		var h: Hechizo = _cacheado(rune, permitir_cinematico)
		return h.copiar() if h != null else null

	## 29/10 (DANO_Y_TINTA): glifos de la receta que el juego conoce (los aparcados e ignorados no cuentan). De aquí sale la potencia.
	func n_glifos() -> int:
		return _actual().n_glifos

	## H3: glifos que suman al daño (sin ᛁ ni ᛏ).
	func n_glifos_dano() -> int:
		return _actual().n_glifos_dano

	## Coste en tinta ANTES de la rebaja del pigmento: el de `Hechizo.coste_tinta` (`Dano.tinta`).
	func coste_tinta() -> float:
		return _actual().coste_tinta

	## Tamaño relativo (la esfera base vale 1; ver Sigils.coste_v2). Ya NO es lo que cuesta en tinta: lo usan el laboratorio y las pruebas.
	func tamano_relativo() -> float:
		var g: Dictionary = geo()
		return Sigils.coste_v2(g, g["props"])

	## La geometría de esta receta: la del `Hechizo` (`Hechizo.geo()`: {x, y, z, props, x_glifos, z_glifos, nombre, viaja, y_tope, valida, aviso}). Devuelve una copia nueva cada vez.
	func geo() -> Dictionary:
		return _actual().geo()

	## Nombre DERIVADO de las medidas (x_mano · alto · abajo): lo único que se usa para elegir cast point y animación (LAB_CASTPOINT.md).
	## Ya no es una forma con nombre en la lógica: sale de qué eje domina y de si viaja.
	func forma() -> String:
		return String(geo()["nombre"])

	## PUENTE TEMPORAL: Vfx3D y el clip de lanzar de Pj3D (Pipeline) solo conocen las formas de siempre. Cada nombre derivado se traduce al
	## clip más parecido que ya existe hasta que el Pipeline adopte x_mano/alto/abajo (ver diario, entrada de R3):
	##   x_mano -> proyectil (mano al frente) · alto -> columna (manos arriba) · abajo -> corro (golpe al suelo).
	func forma_vfx() -> String:
		match forma():
			"alto":
				return "columna"
			"abajo":
				return "corro"
		return "proyectil"


## =====================================================================================================
##  Burbuja: la esfera de la barrera (Fase 12) que sigue a la jugadora y revienta al primer impacto
## =====================================================================================================

## 13/11 (T9): lo único que queda de la antigua clase `Campo` (muros, corros, ondas y columnas que se movían y golpeaban punto a punto): ese camino se retiró y la burbuja se quedó como MECANISMO
## sin receta que la lance (R3, 17/10: «barrera» ya es la propiedad `solidez` de un volumen, `SolidezV2`), a la espera de que Pablo decida qué glifo la devuelve. Se levanta con `Lanzador3D.levantar_burbuja`.
class Burbuja extends Node3D:
	var lanz: Lanzador3D = null
	var rune: RuneData = null
	var elemento: String = ""
	var vida: float = 1.0
	var sigue: Node3D = null         ## a quién sigue (la jugadora)
	var visual: Node3D = null        ## la cúpula de Vfx3D, que se mueve con el jugador (6.3)
	var visual_rel: Vector3 = Vector3.ZERO
	var punto: Vector3 = Vector3.ZERO    ## el centro cuando no hay nadie a quien seguir (y el último que tuvo)
	var reventada: bool = false      ## ya ha reventado (ya no para nada, y solo se va a liberar al final del fotograma)
	var reaccion: String = ""        ## qué reacción hubo al reventar («vapor», «charco», «absorbe» o «»): para las pruebas y el diario
	var _t: float = 0.0
	var _t_vigia: float = 0.0        ## s hasta volver a mirar el mundo (fuego y electricidad) alrededor de la burbuja

	## Se emite al reventar la burbuja: con qué elemento ("" = golpe/flecha normal), dónde y qué reacción hubo.
	signal revento(recibido: String, punto: Vector3, reaccion: String)

	## El centro de la esfera: el jugador + ALTO_BURBUJA (o el punto fijo si no hay jugador al que seguir).
	func centro() -> Vector3:
		if sigue != null and is_instance_valid(sigue):
			return sigue.position + Vector3(0.0, Lanzador3D.ALTO_BURBUJA, 0.0)
		return punto

	## ¿Está `p` dentro de la esfera? (solo una burbuja viva, que no haya reventado, contiene algo).
	func contiene(p: Vector3) -> bool:
		return not reventada and p.distance_to(centro()) <= Lanzador3D.RADIO_BURBUJA

	## El punto de la esfera que mira hacia `desde` (a la altura del centro): donde se dibuja y se calcula lo que impactó.
	func punto_hacia(desde: Vector3) -> Vector3:
		var c: Vector3 = centro()
		var d := Vector3(desde.x - c.x, 0.0, desde.z - c.z)
		if d.length() < 0.01:
			d = Vector3(0.0, 0.0, 1.0)
		return c + d.normalized() * Lanzador3D.RADIO_BURBUJA

	## REVIENTA al primer impacto. `recibido` es el elemento de lo que la tocó ("" = golpe o flecha normal) y `punto` dónde.
	##   · salpicadura de SU elemento por la fachada (`Mundo3D.avisar_impacto`: la maqueta decide qué pinta y suena);
	##   · la REACCIÓN entre los dos elementos (Lanzador3D.REACCIONES_BURBUJA) como una AccionElemental en el punto;
	##   · regla del 8/10 intacta: si hubo atacante, la burbuja le devuelve SU elemento (sin daño: el golpe ya lo ha parado ella).
	## Devuelve true si ha reventado ahora; false si ya había reventado (el segundo impacto no la encuentra).
	func reventar(recibido: String, impacto: Vector3, atacante: Combate3D = null) -> bool:
		if reventada:
			return false
		reventada = true
		SonidoPersistencia3D.retirar(self, true)
		if Mundo3D.actual != null:
			Mundo3D.actual.avisar_impacto(impacto, elemento, Lanzador3D.RADIO_BURBUJA)
		reaccion = Lanzador3D.reaccion_burbuja(elemento, recibido, impacto)
		if atacante != null:
			lanz.aplicar_elemento(atacante, elemento)
		Combate3D.flotante(lanz.mundo, centro() + Vector3(0.0, 1.5, 0.0), "¡Revienta!", Color(0.6, 0.9, 1.0))
		PlayLog.event("barrera_revienta", {"elemento": elemento, "recibido": recibido, "reaccion": reaccion,
			"punto": [snappedf(impacto.x, 0.1), snappedf(impacto.z, 0.1)]})
		revento.emit(recibido, impacto, reaccion)
		queue_free()
		return true

	## Lo que ya arde o lleva corriente DENTRO de la esfera (o pegado a ella) la revienta sin que nadie la golpee: fuego (los objetos
	## `flammable3d` encendidos y las barreras de fuego «B») y agua electrificada (`EmisorRayo3D.electrificada`, casillas que toca la esfera).
	## Se mira cada 0,1 s: son decenas de objetos, no hace falta en cada fotograma de física.
	func _vigilar_mundo() -> void:
		var c0: Vector3 = centro()
		var r: float = Lanzador3D.RADIO_BURBUJA
		for n in get_tree().get_nodes_in_group("emisor_rayo"):
			if not is_instance_valid(n):
				continue
			for ce in (n.get("electrificada") as Array):
				var centro_c: Vector3 = Terreno3D.centro_de(ce as Vector2i)
				var m: float = Terreno3D.casilla * 0.5
				# distancia del centro de la esfera al cuadrado de la casilla (en planta): la esfera la toca si es ≤ radio
				var dx: float = maxf(absf(c0.x - centro_c.x) - m, 0.0)
				var dz: float = maxf(absf(c0.z - centro_c.z) - m, 0.0)
				if dx * dx + dz * dz <= r * r:
					reventar("rayo", Vector3(clampf(c0.x, centro_c.x - m, centro_c.x + m), c0.y, clampf(c0.z, centro_c.z - m, centro_c.z + m)))
					return
		for n in get_tree().get_nodes_in_group("flammable3d"):
			if is_instance_valid(n) and bool(n.get("is_lit")):
				var pn: Vector3 = (n as Node3D).global_position
				if Vector2(pn.x - c0.x, pn.z - c0.z).length() <= r + 0.4:
					reventar("fuego", Vector3(pn.x, c0.y, pn.z))
					return
		for h in lanz.mundo.get_children():
			if h is Lanzador3D.BarreraFuego and not (h as Lanzador3D.BarreraFuego).apagada:
				var ph: Vector3 = (h as Node3D).global_position
				if Vector2(ph.x - c0.x, ph.z - c0.z).length() <= r + Terreno3D.casilla * 0.5:
					reventar("fuego", Vector3(ph.x, c0.y, ph.z))
					return

	## Un golpe o una flecha de un enemigo contra la burbuja (lo llama Jugador3D.recibir_dano): la burbuja revienta con él y el daño no
	## llega. Devuelve true si lo ha parado. `_cantidad`: ya no cuenta, la burbuja para UN impacto sea del tamaño que sea (antes había un escudo de 60 puntos).
	func absorber(_cantidad: float, desde: Vector3) -> bool:
		if reventada:
			return false
		return reventar("", punto_hacia(desde), lanz.atacante_en(desde))

	func _exit_tree() -> void:
		if visual != null and is_instance_valid(visual):
			visual.queue_free()               # la cúpula desaparece cuando se rompe o caduca la burbuja

	func _physics_process(delta: float) -> void:
		_t += delta
		if visual != null and is_instance_valid(visual) and sigue != null and is_instance_valid(sigue):
			visual.position = sigue.position + visual_rel
		if _t >= vida:
			SonidoPersistencia3D.retirar(self, true)
			queue_free()                    # sin tocarla, la burbuja se desvanece: NO revienta (ni salpica ni reacciona)
			return
		if reventada:
			return
		punto = centro()
		_t_vigia -= delta
		if _t_vigia <= 0.0:
			_t_vigia = 0.1
			_vigilar_mundo()


## =====================================================================================================
##  Barrera de fuego (letra B del plano): se apaga con agua o frío, como en el 2D
## =====================================================================================================

## Pone una BarreraFuego en cada casilla "B" del plano. Busca la llama (Vfx3D.fuego_fijo) y la luz que la maqueta
## puso ahí para poder apagarlas. Las llama Jugador3D.montar() una vez montado el mundo.
static func colocar_barreras(p_mundo: Node3D) -> int:
	var n: int = 0
	var fx: Node = p_mundo.get("_fx")
	var lado: int = int(p_mundo.get("_lado"))
	for y in range(lado):
		for x in range(lado):
			var c := Vector2i(x, y)
			if String(p_mundo.call("_letra", c)) != "B":
				continue
			var centro: Vector3 = centro_de(c, Terreno3D.alto_suelo)
			var b := BarreraFuego.new()
			b.mundo = p_mundo
			b.celda = c
			b.position = centro + Vector3(0.0, Terreno3D.ALTO_NIVEL, 0.0)
			var cs := CollisionShape3D.new()
			var caja := BoxShape3D.new()
			caja.size = Vector3(Terreno3D.casilla * 0.95, Terreno3D.ALTO_NIVEL * 2.0, Terreno3D.casilla * 0.95)
			cs.shape = caja
			b.add_child(cs)
			b.collision_layer = CAPA_REACTIVO
			b.collision_mask = 0
			if fx != null:
				for h in fx.get_children():
					if h is Node3D and not (h is Light3D) \
							and Vector2((h as Node3D).position.x - centro.x, (h as Node3D).position.z - centro.z).length() < 0.1 \
							and absf((h as Node3D).position.y - centro.y) < 0.05:
						b.llama = h
						break
			for l in p_mundo.find_children("*", "OmniLight3D", true, false):
				var lp: Vector3 = (l as Node3D).global_position
				if Vector2(lp.x - centro.x, lp.z - centro.z).length() < 0.1 and lp.y > centro.y + 0.3 and lp.y < centro.y + 1.3:
					b.luz = l
					break
			p_mundo.add_child(b)
			n += 1
	return n


## Franja del muro de fuego fijo. El aviso, el brote y la retirada comparten reloj con FuegoToy.
class MuroFuego:
	const AVISO := 0.34
	const BROTE := 0.36
	const FINAL := 0.8
	var centro: Vector3
	var normal: Vector3
	var largo: float
	var fondo: float
	var alto: float

	static func aplica(h: Hechizo) -> bool:
		return h.elemento == "fuego" and h.muro_geo and not h.viaja and h.solidez <= 0.0 and h.crece <= 0.0 and maxf(h.semieje_x, h.semieje_z) >= 2.0 * minf(h.semieje_x, h.semieje_z) - 0.0001

	func _init(h: Hechizo, pie: Vector3, direccion: Vector3) -> void:
		var cas := Terreno3D.casilla
		normal = Vector3(direccion.x, 0, direccion.z).normalized()
		if normal.is_zero_approx():
			normal = Vector3.RIGHT
		centro = pie + normal * maxf(GeometriaV2.adelanto(h.geo()), 0.0) * cas
		# 27/12/2026 (MS-1021): un muro en un punto va centrado en la casilla apuntada (la de sus casillas), no en el punto exacto ni adelantado
		var en_punto: bool = GeometriaV2.es_muro_en_punto(h.geo())
		if en_punto:
			centro = Terreno3D.centro_de(Terreno3D.celda_de(pie), pie.y)
		if h.semieje_z > h.semieje_x:
			normal = normal.cross(Vector3.UP)
		elif GeometriaV2.MURO_A_REJILLA and GeometriaV2.ancho_muro_casillas(h.semieje_x) % 2 == 0:
			# 20/12/2026: un muro de ancho PAR se planta entre sus dos casillas centrales (las de `_celdas_muro_rejilla`, hacia el lado más cercano), no centrado en quien lanza.
			var c0: Vector2i = Terreno3D.celda_de(pie)
			var fwd: Vector2i = Vector2i(int(signf(normal.x)), 0) if absf(normal.x) >= absf(normal.z) else Vector2i(0, int(signf(normal.z)))
			var lat: Vector2i = Vector2i(-fwd.y, fwd.x)
			var lado: int = GeometriaV2.lado_par_muro(Vector2(pie.x, pie.z) / cas, c0, lat)
			var cf: Vector2i = c0 + fwd * maxi(1, roundi(GeometriaV2.adelanto(h.geo())))
			if en_punto:
				cf = c0                                    # 27/12/2026 (MS-1021): antes lo adelantaba una casilla
			lado = GeometriaV2.lado_libre_muro(Vector2(pie.x, pie.z) / cas, c0, lat, cf, GeometriaV2.ancho_muro_casillas(h.semieje_x))      # 28/12: si ahí hay pared, hacia el lado libre
			centro = Terreno3D.centro_de(cf, pie.y) + Vector3(lat.x, 0.0, lat.y) * (0.5 * lado * cas)
			normal = Vector3(fwd.x, 0.0, fwd.y)
		largo = maxf(h.semieje_x, h.semieje_z) * cas
		fondo = minf(h.semieje_x, h.semieje_z) * cas + 0.04  # ondulación del borde de la llama
		alto = h.semieje_y * cas

	# Frente del shader fuego_lelu: la sección empieza a contar al levantar ~un tercio de su altura.
	func alcance(edad: float, restante: float) -> float:
		var abre := 1.35 * (edad - AVISO) / BROTE - 0.13
		var queda := 1.13 - 1.35 * (1.0 - restante / FINAL)
		return largo * clampf(minf(abre, queda), 0.0, 1.0)

	func toca(p: Vector3, radio: float, tramo: float, altura: float = 0.0) -> bool:
		if tramo <= 0.0 or p.y > centro.y + alto or p.y + altura < centro.y - 0.10:
			return false
		var q := p - centro
		var dx := maxf(absf(q.dot(normal.cross(Vector3.UP))) - tramo, 0.0)
		var dz := maxf(absf(q.dot(normal)) - fondo, 0.0)
		return dx * dx + dz * dz <= radio * radio


## Zona de una receta V2 con pulsos (plasma, gas, campo): vive `vida` s y cada `intervalo` llama al pulso de su estado (HechizoVivo.pulsar).
class ZonaV2 extends Node3D:
	var lanz: Lanzador3D = null
	var rune: RuneData = null
	var elemento: String = ""
	var dir: Vector3 = Vector3.FORWARD
	var origen: Vector3 = Vector3.ZERO
	var celdas: Dictionary = {}          ## Vector2i -> true
	var vida: float = 1.0
	var muro: MuroFuego
	var tramo := 0.0
	var _siguiente: Dictionary = {}
	var _marcas: Dictionary = {}

	func toca_muro(p: Vector3, radio: float = 0.0, altura: float = 0.0) -> bool:
		return muro.toca(p, radio, tramo, altura) if muro != null else celdas.has(Terreno3D.celda_de(p))

	func _actualizar_muro() -> void:
		tramo = muro.alcance(edad, vida)
		if tramo <= 0.0 or not is_instance_valid(lanz):
			return
		for c in _marcas.keys():
			var p := Terreno3D.centro_de(c, muro.centro.y)
			if toca_muro(p, Terreno3D.casilla * 0.5):
				lanz.marcar_celda(elemento, c)
				_marcas.erase(c)
		# La entrada de un cuerpo no debe esperar al siguiente pulso de daño.
		HechizoVivo.pulso_plasma(lanz, self, true)

	var metodo_pulso: String = ""
	var intervalo: float = 0.25          ## s entre pulsos (el `intervalo` del Hechizo)
	var dano_periodico: float = 0.0      ## puntos/s del pulso de plasma (el `dano_periodico` del Hechizo)
	var tocados: Dictionary = {}         ## instance_id -> true: a quién ya le llegó el golpe entero
	var llama: Dictionary = {}           ## 27/12 R1: la cuenta del tope de la llama (la de su lanzamiento, `HechizoVivo.Linaje.llama`)
	var _acum: float = 0.0
	var edad: float = 0.0                ## 6/11 (B7): s que lleva abierta (la gracia del fuego amigo cuenta desde aquí)
	var avisada_jugadora: bool = false   ## 6/11 (B7): ya salió el «¡Te quemas!» de esta zona (solo la primera vez)
	var sin_dano_propio: bool = false    ## 27/11 (experimental: muro por geometría): la zona de un muro `muro_geo` de la jugadora no la hiere a ella (sí a enemigos y objetos)
	var ajena: bool = false              ## 13/11: la dejó un lanzamiento ajeno (una trampa de pared, `Linaje.ajeno`): no es fuego amigo de la jugadora (B7)

	func pulso() -> void:
		if metodo_pulso != "" and lanz != null and is_instance_valid(lanz):
			HechizoVivo.pulsar(metodo_pulso, lanz, self)

	## Avanza `delta` s (público: las pruebas lo llaman a mano).
	func avanzar(delta: float) -> void:
		vida -= delta
		edad += delta
		if muro != null:
			_actualizar_muro()
		_acum += delta
		while _acum >= intervalo and vida > 0.0:
			_acum -= intervalo
			pulso()
		if vida <= 0.0:
			SonidoPersistencia3D.retirar(self, true)
			queue_free()

	func _physics_process(delta: float) -> void:
		avanzar(delta)


## SOLIDEZ V2 (R3): lo que la propiedad `solidez` pone ENCIMA de cualquier estado. Un grupo de casillas que bloquea proyectiles (los del
## jugador por `Lanzador3D._barrera_en`, los ajenos por `solidez_para`) y aguanta `aguante` de daño antes de romperse. Dura `vida` s.
## `refleja`: el volumen tiene rebote y no se desplaza, así que DEVUELVE los proyectiles en vez de pararlos.
class SolidezV2 extends Node3D:
	var celdas: Dictionary = {}          ## Vector2i -> true
	var niveles: int = 1
	var vida: float = 1.0
	var aguante: float = 30.0
	var refleja: bool = false
	var normal_flecha: Vector3 = Vector3.ZERO  ## cara del muro de viento que desvía flechas físicas
	var elemento: String = ""
	var linaje: Object = null            ## el lanzamiento (HechizoVivo.Linaje) que la levantó: sus propios proyectiles no chocan con ella (null = de nadie: la ven todos)

	## ¿Está este punto dentro de alguna casilla del volumen?
	func contiene(p: Vector3) -> bool:
		return celdas.has(Lanzador3D.celda_de(p))

	## ¿Para un proyectil que vuela a `n` niveles sobre el suelo? Nunca en la casilla `propia` (la de quien lanza: no se bloquea a sí mismo).
	func bloquea_a(p: Vector3, n: int, propia: Vector2i) -> bool:
		var c: Vector2i = Lanzador3D.celda_de(p)
		return c != propia and celdas.has(c) and n < niveles and not retraida()

	## C2: latido de «barrera + pulso» (`Hechizo.late`). La barrera bloquea la primera mitad de cada `periodo_late` y se retrae la segunda (empieza bloqueando: nace entera).
	var late: bool = false
	var periodo_late: float = 0.6
	var edad: float = 0.0

	func retraida() -> bool:
		return late and periodo_late > 0.0 and fmod(edad, periodo_late * 2.0) >= periodo_late

	## Recibe un golpe de `dano`. Devuelve true si lo ha aguantado; al agotarse el aguante, el volumen se deshace.
	func golpe(dano: float) -> bool:
		aguante -= dano
		if aguante <= 0.0:
			SonidoPersistencia3D.retirar(self, true)
			queue_free()
		return true

	## Avanza `delta` s (público: las pruebas lo llaman a mano).
	func avanzar(delta: float) -> void:
		vida -= delta
		edad += delta
		if vida <= 0.0:
			SonidoPersistencia3D.retirar(self, true)
			queue_free()

	func _physics_process(delta: float) -> void:
		avanzar(delta)


class BarreraFuego extends Area3D:
	var mundo: Node3D = null
	var celda: Vector2i = Vector2i.ZERO
	var llama: Node3D = null
	var luz: Node3D = null
	var apagada: bool = false

	func nivel_altura() -> int:
		return 1

	func _ready() -> void:
		add_to_group(HechizoVivo.GRUPO_TOCA_AGUA)       # 13/11: el agua de una barrera/volumen que la cubre la apaga (no es Reactivo3D: el contacto no la veía)

	func on_spell_hit(rune_data: RuneData, _direccion: Vector3 = Vector3.ZERO, hechizo: Hechizo = null) -> void:
		if apagada or rune_data == null:
			return
		var m: Dictionary = Materia.de(hechizo if hechizo != null else rune_data)
		if not (Materia.moja(m) or Materia.enfria(m)):
			return
		apagar_ahora()
		# El agua salpica: también apaga las casillas de fuego pegadas (así el hueco cabe, y no hay que acertar fila a fila).
		for h in mundo.get_children():
			if h is BarreraFuego and not (h as BarreraFuego).apagada:
				var d: Vector2i = (h as BarreraFuego).celda - celda
				if absi(d.x) + absi(d.y) == 1:
					(h as BarreraFuego).apagar_ahora()

	func apagar_ahora() -> void:
		if apagada:
			return
		apagada = true
		var fx: Variant = mundo.get("_fx")
		if fx != null:
			if llama != null:
				fx.apagar(llama)
			fx.vapor(Lanzador3D.centro_de(celda, Terreno3D.alto_suelo + 0.3))
		if luz != null and is_instance_valid(luz):
			luz.queue_free()
		Lanzador3D.liberar_celda(celda)
		collision_layer = 0
		PlayLog.event("barrera_fuego_apagada", {"celda": [celda.x, celda.y]})
		Combate3D.flotante(mundo, Lanzador3D.centro_de(celda, Terreno3D.alto_suelo + 1.2), "¡Apagada!", Color(0.5, 0.8, 1.0))
