class_name Sigils
extends RefCounted

## QUÉ APORTA CADA SELLO.
##
## Cinco sellos son diez parejas; nueve son treinta y seis parejas y
## ochenta y cuatro tríos. Escribir a mano qué hace cada combinación
## mata el sistema: cada sello nuevo obligaría a decidir qué pasa con
## todos los anteriores.
##
## Por eso aquí NO hay combinaciones. Cada sello declara únicamente lo
## suyo, escribe su aportación en una receta común (SpellRecipe), y es
## la receta terminada la que se interpreta al final. Las combinaciones
## no se programan: SALEN.
##
## Añadir un sello es añadir una línea a esta tabla.

## Los sellos de FORMA dicen dónde, cuánto espacio y cuánto tiempo.
##
##   origin    a qué distancia nace, en píxeles (64 = una casilla)
##   travels   si recorre el camino en vez de quedarse quieto
##   reach     cuántas casillas abarca a lo largo de la dirección
##   spread    si ocupa un ÁREA en vez de un punto
##   lifetime  segundos de más que aguanta en el mundo
##   height    cuántos niveles sube
##   cooldown  segundos que tarda en poder lanzarse otra vez la PÁGINA que lo
##             lleva (con varios sellos manda el mayor, no la suma)
##   blocks    si lo que sale BLOQUEA proyectiles (flechas de arqueros, flechas
##             y rayos del jugador...). Es un dato del glifo: una excepción
##             futura (un elemento que atraviesa barreras) se escribe aquí o en
##             Spell.bloquea_a(), no repartida por el código
const FORM: Dictionary = {
	"flecha": {"travels": true, "reach": 1, "cooldown": 1.0},

	# La barrera no dice dónde: dice QUE OCUPA SITIO. Sola, el corro te
	# rodea a ti; con flecha el área se pone de través y sale un muro;
	# con levitación crece hacia arriba y sale una columna. Tres
	# lecturas del mismo sello, y ninguna está escrita.
	"barrera": {"spread": true, "cooldown": 3.0, "blocks": true},

	# Levitación es lo que faltaba para que no todo fuera disparar.
	# Aporta las dos cosas que van juntas en lo que flota: que SE QUEDA
	# (lifetime) y que está POR ENCIMA (height). De ahí salen el tornado
	# quieto, el chorro que permanece y la columna.
	"levitacion": {"lifetime": 2.0, "height": 1, "cooldown": 2.0},

	# ᛉ Permanencia (19/10): lo que sale se QUEDA un rato más. En la receta antigua es solo `lifetime`; el hechizo nuevo lo lee de GLIFOS.
	"permanencia": {"lifetime": 2.0, "cooldown": 1.5},

	# --- LENGUAJE NUEVO: cada uno es UN parámetro más de la receta ---
	#   rebote     bounces  el proyectil rebota en barreras y en lo que golpea; con
	#                       una barrera, la barrera REFLEJA en vez de absorber
	#   retardo    delay    lo que sale tarda en salir (y se ve una marca en el suelo)
	#   pulso      pulse    el área NACE en ti y se EXPANDE; sola es una onda, con
	#                       barrera es una onda que además bloquea
	#   atraccion  pull     lo que toca es TIRADO (hacia ti si viaja, hacia el centro
	#                       si se queda); con viento es un gancho, con barrera un vórtice
	#   espejo     mirror   lo que viaja o nace lejos sale TAMBIÉN hacia atrás
	"rebote": {"bounces": 2, "cooldown": 1.5},
	"retardo": {"delay": 1.5, "cooldown": 1.0},
	"pulso": {"spread": true, "pulse": true, "cooldown": 2.5},
	"atraccion": {"pull": true, "cooldown": 1.5},
	"espejo": {"mirror": true, "cooldown": 1.5},
	# OJO (21/10): esto es la receta ANTIGUA (SpellRecipe, 2D). En el juego 3D (receta V2) `linea` ya NO es un muro: es el RAYO («haz»); el muro es solo de `barrera`. Ver `Hechizo.haz`.
	"linea": {"spread": true, "blocks": true, "cooldown": 2.0},
	# Fase 8 (glifos como geometría): en 3D el significado lo pone Receta3D/GeometriaHechizo; aquí solo la recarga.
	"altura": {"cooldown": 2.0}
}

## Los sellos OPERADORES no dicen dónde, sino cuánto: transforman lo que
## haya. Por eso "repetición + pilar" y "repetición + flecha" funcionan
## los dos sin decidir nada — la repetición no sabe qué está repitiendo.
##
## 'amplificar' se llamaba 'rombo', y el nombre era un residuo: describía
## el DIBUJO del sello, no lo que hace. Cuando el trazo dejó de ser un
## rombo, el nombre pasó a mentir. Los demás sellos ya se llamaban por su
## efecto, así que este era el único que obligaba a recordar una forma
## para saber de qué se hablaba.
##
## `power` hace dos cosas de una: multiplica el daño (en SpellRecipe, que
## duplica el RuneData para no potenciar el elemento de por vida) y sube
## la INTENSIDAD del efecto (en RuneData, que cambia de hoja de
## animación). Ninguna de las dos está escrita aquí, y así debe ser: este
## sello solo declara un número.
const OPERATOR: Dictionary = {
	"repeticion": {"copies": 2, "cooldown": 1.5},
	"amplificar": {"power": 2.0, "cooldown": 2.0},
}

## --- CÓMO SE DIBUJA CADA SELLO ---
##
## El glifo con el que el grimorio anota el sello en su sector. Vive aquí
## y no en spellbook.gd por lo mismo que todo lo demás de este archivo:
## añadir un sello sigue siendo añadir UNA línea a una tabla, ahora con
## su dibujo incluido. El libro no sabe qué sellos existen; pinta lo que
## encuentre aquí.
##
## Son siluetas blancas sobre transparente, como los glifos de elemento,
## pero estos NO se tiñen: el color es del elemento, que va en el centro.
## En la corona solo importa qué sello es, así que van todos con la misma
## tinta del libro.
##
## 'pilar' no tiene entrada, y no es un olvido: se retira del repertorio
## (barrera + levitación ya dan la columna, tal como dice el comentario de
## FORM) y no vino icono para él en la lámina. Mientras siga existiendo en
## FORM, el libro lo dibuja con el trazo a mano de siempre.
const GLYPHS: Dictionary = {
	"flecha": preload("res://art/ui/glyphs/flecha.png"),
	"barrera": preload("res://art/ui/glyphs/barrera.png"),       # los laboratorios la siguen pintando (sin trazo desde el 26/12)
	"posicion": preload("res://art/ui/glyphs/barrera.png"),      # 26/12/2026 (MS-1026): ᛜ, ese PNG es el rombo, que ahora es de Posición
	"levitacion": preload("res://art/ui/glyphs/levitacion.png"),
	"repeticion": preload("res://art/ui/glyphs/repeticion.png"),
	"amplificar": preload("res://art/ui/glyphs/amplificar.png"),
	"rebote": preload("res://art/ui/glyphs/rebote.png"),
	"retardo": preload("res://art/ui/glyphs/retardo.png"),
	"pulso": preload("res://art/ui/glyphs/pulso.png"),
	"atraccion": preload("res://art/ui/glyphs/atraccion.png"),
	"espejo": preload("res://art/ui/glyphs/espejo.png"),
	# Lámina de runas de Pablo (17/10): ᛁ `linea` ya tiene su PNG (art/ui/glyphs/linea.png) pero faltaba aquí, y sin entrada el libro la
	# pintaba con el trazo a mano y la chuleta no la listaba. Los sellos nuevos de la lámina se enchufan igual: un PNG + una línea aquí.
	"linea": preload("res://art/ui/glyphs/linea.png"),
	# 18/10 (diario 156): las dos lecturas de ᛁ que guarda el componente de la página (`Spellcaster._nombre_linea`) usan el MISMO PNG: el libro
	# lo gira al pintar (`EjesRecetaUi.giro_linea`: linea_x 90°, linea_z 0°). `linea` se queda para la chuleta y la paleta (GestureLibrary.SIGILS).
	"linea_x": preload("res://art/ui/glyphs/linea.png"),
	"linea_z": preload("res://art/ui/glyphs/linea.png"),
	# 10/12/2026 (Pablo): ᛁ se parte en DOS glifos que se ganan por separado: `haz` (= linea_x, trazo horizontal) y `muro` (= linea_z, vertical). Mismo PNG; el libro gira el del haz 90° (`EjesRecetaUi.giro_linea`).
	"haz": preload("res://art/ui/glyphs/linea.png"),
	"muro": preload("res://art/ui/glyphs/linea.png"),
	# 19/10: ᛉ permanencia (el PNG ya existía en art/ui/glyphs): hace falta aquí para que el panel del laboratorio lo pinte.
	"permanencia": preload("res://art/ui/glyphs/permanencia.png"),
	# 23/10 (Pulso resonante, fase 2): ᚱ raido es el glifo «pulso» nuevo (el PNG ya existía en la lámina).
	"raido": preload("res://art/ui/glyphs/raido.png"),
	# 30/10 (H5): ᚦ perforar y ᚨ buscar tienen su PNG de la lámina (thurisaz.png, ansuz.png). ᛃ retorno (jera) NO tiene PNG todavía: sin entrada aquí el libro lo pinta con el trazo a mano (como «pilar»); pendiente del Pipeline.
	"perforar": preload("res://art/ui/glyphs/thurisaz.png"),
	"buscar": preload("res://art/ui/glyphs/ansuz.png"),
	# 18/11: ᛒ suelo (berkana.png, que estaba libre en la lámina).
	"suelo": preload("res://art/ui/glyphs/berkana.png"),
}

## NOMBRE QUE VE EL JUGADOR (23/10, decisión de Pablo): el id de un glifo es el de sus muestras grabadas (`GestureLibrary`), su PNG y las tablas, y NO se renombra. Lo que se
## muestra (chuleta del libro, paleta, «se parece a…») pasa por aquí: el ᚷ de siempre (id `pulso`, parámetro `crece`) se ve como «crecer», y el ᚱ nuevo (id `raido`, parámetro
## `resuena`) se ve como «pulso». Un id que no esté aquí se muestra tal cual.
const NOMBRE_VISIBLE: Dictionary = {"pulso": "crecer", "raido": "pulso", "retardo": "carga", "linea_x": "haz", "linea_z": "muro", "posicion": "posición"}     # 10/12: las dos lecturas de ᛁ se ven como Haz y Muro      # 30/10: ⧖ retardo se ve como «carga» (más potente a cambio de esperar); el id no cambia


static func nombre_visible(id: String) -> String:
	return String(NOMBRE_VISIBLE.get(id, id))

## --- LA BARRERA QUE AVANZA (barrera + flecha) ---
##
## La flecha NO crea una flecha cuando va con una barrera: le da a la barrera su
## DIRECCIÓN y su AVANCE. Lo que sale es una barrera plana, de frente a la marcha,
## que se desplaza hacia donde apuntas, más despacio que una flecha, y que aplica
## su elemento a cada casilla que cruza. Dura poco: unas 4 casillas de camino.
##   WALL_SPEED     píxeles por segundo (una flecha va a 300)
##   WALL_LIFETIME  segundos que dura; recorre WALL_SPEED x WALL_LIFETIME = ~240 px

## --- APILAR EL MISMO GLIFO ---
##
## Repetir un glifo no crea una forma nueva: sube la INTENSIDAD de lo que ya hace,
## y lo hace por la misma regla para cualquier número, sin escribir "2 flechas" ni
## "3 barreras" en ninguna parte. Cada unidad extra aporta menos que la anterior
## (raíz cuadrada) y hay techos duros, para que el sexto glifo no sea siempre la
## respuesta ni llene la pantalla.
##   barreras  el aro crece de radio y la barrera que avanza se ensancha
##   flechas   el chorro llega más lejos y se queda más rato
##   cada glifo repetido suma STACK_COOLDOWN a la recarga: lo grande no es gratis
const STACK_COOLDOWN: float = 0.5       ## recarga extra por cada glifo repetido


## Un paso de lo que flota y te sigue: va hacia `objetivo` con suavidad (llega
## con un poco de retraso, como si flotara) y se mece arriba y abajo. Lo usan el
## hechizo y su campo con la MISMA fórmula, para que no se separen.
static func flotar(actual: Vector2, objetivo: Vector2, delta: float) -> Vector2:
	var balanceo := Vector2(0.0, sin(float(Time.get_ticks_msec()) * 0.004) * 3.0)
	return actual.lerp(objetivo, 1.0 - exp(-FOLLOW_RATE * delta)) + balanceo * delta * 6.0



## --- LA CALIDAD DEL TRAZO ---
##
## Un trazo apenas reconocido hace un hechizo más flojo: dura y llega menos.
## QUALITY_MIN es el factor con el trazo justo en el límite de ser aceptado; un
## trazo limpio da 1.0. El factor multiplica la duración de lo que se queda y el
## alcance del muro y de la flecha.
##
## 21/12/2026 (Pablo aceptó la idea 6 de PROPUESTA_DIBUJO_SATISFACTORIO): 1.0 = la calidad YA NO RESTA. Un trazo aceptado vale entero; antes (0.6) una runa algo torcida
## duraba hasta un 40 % menos sin que nada lo dijera. Lo bien dibujado se celebra con brillo y sonido en el libro, no con números. Para volver a lo de antes: 0.6.
const QUALITY_MIN: float = 1.0

## Cuánto dura un hechizo quieto normal. Levitación suma sobre esto.
const BASE_LIFETIME: float = 1.5

## Tope duro de manifestaciones por componente.
##
## Hace falta porque los parámetros se MULTIPLICAN entre sí: un corro de
## 6 con dos alturas y dos repeticiones son 6 x 3 x 4 = 72 hechizos de
## un solo trazo. Sin tope, la combinación más creativa sería también la
## que tira los fotogramas, y eso enseña justo lo contrario de lo que
## queremos: a no experimentar.
const FOLLOW_RATE: float = 7.0          ## lo rápido que te alcanza (más = más pegado)

## Un trazo recto simple sigue valiendo como atajo del sello
## equivalente: dibujas una raya y sale una flecha. El trazo es azúcar;
## el sello es el lenguaje, y solo el sello se puede combinar.
const PATTERN_AS_SIGIL: Dictionary = {
	Runes.Pattern.ARROW: "flecha",
	Runes.Pattern.BARRIER: "barrera",
}


## --- DÓNDE VALE CADA SELLO ---
##
## UNA FLECHA VUELA PLANA. Una bola de fuego no se lanza "hacia arriba",
## y hasta ahora se podía: los ocho sectores del grimorio admitían flecha,
## así que la respuesta a cualquier problema era apuntar y disparar.
##
## Prohibirla en los seis sectores que no son horizontales no es una
## limitación arbitraria: es lo que OBLIGA a que los demás sellos existan.
## Si quieres alcanzar algo que no cae en tu horizontal tienes que pensar
## — levitación para que se quede, barrera para ocupar el paso, pilar para
## que nazca lejos. El sistema ya tenía esas respuestas; lo que faltaba
## era quitar la respuesta fácil.
##
## Se declara como un dato más del sello y no como un `if` en el
## Spellcaster: el día que un sello nuevo solo tenga sentido en vertical,
## es una línea aquí y nada más.
const AXIS: Dictionary = {
	"flecha": "plano",
}

## Cuánto puede inclinarse un sector y seguir contando como horizontal.
##
## Con ocho sectores los valores posibles de `y` son 0, ±0.707 y ±1. Con
## 0.35 pasan exactamente los dos horizontales. ES EL ÚNICO MANDO: subirlo
## a 0.8 admitiría también las cuatro diagonales, por si al jugarlo la
## restricción resulta demasiado dura. Bajarlo no cambia nada.
const FLAT_TOLERANCE: float = 0.35


## De calidad del trazo (0..1) a factor de potencia (QUALITY_MIN..1).
static func quality_factor(quality: float) -> float:
	return lerpf(QUALITY_MIN, 1.0, clampf(quality, 0.0, 1.0))


static func is_known(sigil_name: String) -> bool:
	return FORM.has(sigil_name) or OPERATOR.has(sigil_name) or GLIFOS.has(sigil_name) or ALIAS_V2.has(sigil_name)


## ¿Puede este sello usarse hacia ahí? Lo que no aparece en AXIS vale en
## cualquier sector, que es el caso de casi todos: la restricción es la
## excepción y se declara; lo normal no se declara.
static func allowed_on(sigil_name: String, sector: Vector2) -> bool:
	if AXIS.get(sigil_name, "") != "plano":
		return true
	return absf(sector.y) <= FLAT_TOLERANCE


## =====================================================================================================
##  RECETA V2 (17/10, Pablo; docs/GLIFOS_RECETA.md): volumen por ejes + propiedades aditivas
## =====================================================================================================
##
## Sin glifos, un hechizo es una ESFERA de radio RADIO_BASE_V2 (0,10 m). Cada glifo de EJE agranda un semieje del elipsoide (ancho PASO_ANCHO_V2, fondo PASO_FONDO_V2, altura PASO_ALTURA_V2);
## cada glifo de PROPIEDAD suma (o multiplica) UN número, con tope. La tabla `GLIFOS` (más abajo) es lo ÚNICO que sabe qué hace cada glifo: `Hechizo.construir`
## no pregunta por ninguno por su nombre, solo recorre la tabla. Añadir un glifo es añadir una línea. FORM / OPERATOR solo sirven ya a la receta 2D (`SpellRecipe`, `spellcaster.gd`).
## 13/11 (T9): las columnas de abajo describían la tabla `GLIFOS_V2`, ya retirada; la tabla viva (`GLIFOS`) usa modificadores sobre campos de `Hechizo` (ver su cabecera). Los números (inicio, paso, tope) siguen siendo estas constantes.
##
##   tipo       "eje" (escribe en x|y|z) o "prop" (escribe en props[param])
##   eje/param  a qué número va
##   inicio     valor con el que arranca (el radio base en los ejes; 1 en las copias y en la solidez; 0 en el resto)
##   por_glifo  cuánto aporta CADA glifo: se SUMA, o se MULTIPLICA si modo == "multiplica"
##   tope       el valor no pasa de aquí (en casillas de SEMIEJE para los ejes)
##   repertorio nombre del glifo en el Repertoire/libro (10/12/2026: linea_x = `haz`, linea_z = `muro`: dos glifos que se ganan por separado; `linea` queda como alias de los dos)
##   cooldown   recarga de la página, la MISMA que le da hoy `FORM` (V2 no toca la recarga)
const RADIO_BASE_V2: float = 0.10         ## semieje base en metros-casilla (24/10, decisión de Pablo «base 0,10 y cada glifo suma 0,10»: antes 0,25 desde el 19/10 y 0,15 antes; la esfera base mide 0,2 m de ancho)
const TOPE_EJE_HORIZONTAL_V2: float = 3.0  ## semieje máximo en X y Z (§1.9: 6 m de ancho o fondo total)
const TOPE_EJE_ALTURA_V2: float = 6.0      ## semieje máximo en Y · 3/11/2026 (Pablo: «vamos a no capear la altura, solo que tenga un rendimiento decreciente»): tope de SEGURIDAD solo para no romper nada; ᛏ decreciente ya no llega a 2,1 (30/10 era 2,0 = 4 niveles)
## Paso POR EJE (24/10, Pablo: «deja la base en 0,10 pero ajusta el paso de altura y ancho para que con pocos glifos se llegue a 2 niveles y a un muro de 3 casillas»).
const GLIFOS_ALTURA_DOS_NIVELES_V2: int = 3   ## cuántos ᛏ llevan la altura a 2 niveles (RADIO_BASE_V2 + 3 · PASO_ALTURA_V2 = 1,0 → round(2 · 1,0)); con 6 ᛏ (1,90) son 4 niveles, el límite físico
const GLIFOS_ALTURA_CUATRO_NIVELES_V2: int = 11   ## cuántos ᛏ hacen 4 niveles (3/11: con el rendimiento decreciente ya no caben en una página; antes 6)
## 3/11/2026 (Pablo: «vamos a no capear la altura, solo que tenga un rendimiento decreciente»): ᛏ pasa a SUMA DECRECIENTE (como ᛁ) y sin tope práctico. El 1.º ᛏ suma PASO_ALTURA_V2 (0,30: lo de hoy) y cada siguiente
## FACTOR_DECRECIENTE_ALTURA_V2 (×0,85) veces el anterior: semieje Y = base + 0,30 · (1 − 0,85^n) / 0,15 (asíntota 2,10 m). Semieje y niveles (round(2·y)) con 1..6 ᛏ:
##   1 → 0,400 (1) · 2 → 0,655 (1) · 3 → 0,872 (2) · 4 → 1,056 (2) · 5 → 1,213 (2) · 6 → 1,346 (3)      (antes, lineal: 0,40 · 0,70 · 1,00 · 1,30 · 1,60 · 1,90 = 1, 1, 2, 3, 3, 4 niveles)
const FACTOR_DECRECIENTE_ALTURA_V2: float = 0.85
const PASO_ALTURA_V2: float = 0.30         ## m que suma el 1.er ᛏ al semieje Y (los siguientes, ×FACTOR_DECRECIENTE_ALTURA_V2 cada uno)
## 30/10 (playtest de Pablo, «reducir un 50 % el parámetro inicial y reducir un 25 % cada suma de glifo»; INTERPRETACIÓN pendiente de confirmar): el 1.er ᛁ suma 0,25 m (la mitad de 0,5) y cada
## ᛁ siguiente suma un 25 % MENOS que el anterior: 0,25 · 0,1875 · 0,1406 …, o sea semieje = base + PASO · (1 − f^n) / (1 − f). Nunca pasa de base + PASO / (1 − f) = 1,10 (el tope de 3,0 no se alcanza).
## 3/11/2026 (Pablo: «aumenta la distancia de una línea a 1 casilla. Sucesivas líneas 0,5 casillas»): la 1.ª ᛁ alarga el volumen 1 casilla (semieje +0,50) y cada siguiente 0,5 casillas (semieje +0,25), en ancho (linea_x) o en
## fondo (linea_z): semieje = base + 0,50 + 0,25 · (n − 1) (ya NO decreciente geométrico: FACTOR_DECRECIENTE_EJE_V2 queda sin uso). Ancho total (m = casillas) y casillas que ocupa un muro (ᛜ + ᛁ; entran las de lado cuyo centro cae dentro) con 1..6 ᛁ:
##   1 → 1,20 (1 casilla) · 2 → 1,70 (1) · 3 → 2,20 (3) · 4 → 2,70 (3) · 5 → 3,20 (3) · 6 → 3,70 (3)   [semieje 0,60 · 0,85 · 1,10 · 1,35 · 1,60 · 1,85]. ᛜ + 5 ᛁ = muro de 3 casillas con los 6 glifos de una página (con 3 ᛁ ya).
const PASO_ANCHO_V2: float = 0.50          ## m que suma el 1.er ᛁ horizontal al semieje X
const PASO_FONDO_V2: float = 0.50          ## igual, para el fondo (semieje Z). Con el haz no importa (alcance por nº de ᛁ, `Hechizo.HAZ_*`)
const PASO_LUEGO_V2: float = 0.25          ## m que suma cada ᛁ SIGUIENTE al primero (X o Z)
const APORTE_DESPRECIABLE_V2: float = 0.01   ## m: por debajo de esto un ᛁ más ya no se nota (solo sirve para decir «tope en N glifos» en el laboratorio)
## Suma de la serie 1 + f + … + f^(n−1) (lo que multiplica al primer aporte de `suma_decreciente`).
static func serie_decreciente(f: float, n: int) -> float:
	if not EJE_DECRECIENTE_ACTIVO or f >= 0.9999:
		return float(maxi(n, 0))
	return (1.0 - pow(f, float(maxi(n, 0)))) / (1.0 - f)
## Interruptor de PRUEBAS (como `HAZ_ACTIVO`): con false, cada ᛁ aporta lo mismo (el 1.º, `PASO_*_V2`) y se puede construir un volumen grande con glifos de eje sin que la serie decreciente lo impida. El juego lo deja en true.
static var EJE_DECRECIENTE_ACTIVO: bool = true
## Semieje de un eje horizontal con `n` ᛁ: base + paso · (1 − f^n) / (1 − f). Lo usan las pruebas y el laboratorio para calcular lo que dan N glifos.
## 3/11: el 1.º aporta `paso` y cada siguiente PASO_LUEGO_V2. Con EJE_DECRECIENTE_ACTIVO = false (pruebas) cada ᛁ aporta `paso`.
static func serie_primero_luego(primero: float, luego: float, n: int) -> float:
	if n <= 0:
		return 0.0
	if not EJE_DECRECIENTE_ACTIVO:
		return primero * float(n)
	return primero + luego * float(n - 1)
static func semieje_horizontal_v2(n: int, paso: float = PASO_ANCHO_V2) -> float:
	return RADIO_BASE_V2 + serie_primero_luego(paso, PASO_LUEGO_V2, n)
## Cuántos ᛁ horizontales hacen un muro (ᛜ + ᛁ) de 3 casillas (semieje ≥ 1,0: el centro de la casilla vecina cae dentro). Con 0,25 y ×0,75: 0,10 + 0,25 · (1 − 0,75^9) / 0,25 = 1,02 con 9 ᛁ (con 8: 0,9999).
## OJO: pasa de MAX_GLIFOS (6): con el decrecimiento un muro de 3 casillas ya no cabe en una página (anotado en el diario para Pablo).
const GLIFOS_ANCHO_MURO_3_V2: int = 3     # 3/11: con 0,50 + 0,25 · (n − 1), 3 ᛁ ya dan semieje 1,10 (antes 9)
## 30/10: cada ᚷ multiplica los tres semiejes por esto (el volumen nace pequeño y crece hasta el tamaño mayor; los topes globales siguen valiendo).
## 31/10 (REV 01 del checklist, Pablo: «el crecimiento final un 30 % más grande en su punto máximo; ajusta el crecimiento en consecuencia»): 1,25 → 1,30, y la tasa (`crece`) sube en la misma proporción
## que lo que crece de más (0,30 / 0,25 = ×1,2: 0,5 → CRECER_TASA_V2 = 0,6 m/s por glifo, tope 1,8), así tarda lo mismo en llegar a un tamaño mayor.
const CRECER_TOPE_V2: float = 1.30
const CRECER_TASA_V2: float = 0.6          ## m/s de radio que suma cada ᚷ a `crece`
const CRECER_TASA_TOPE_V2: float = 1.8
## ⧖ «carga» (31/10, REV 01, Pablo): «se sostiene en la mano durante el retraso; una vez lanzado aumenta significativamente el daño (puede valer por 2) y sus valores como crecer pero ×2.
## Sucesivos glifos aumentan el retraso y añaden daño y tamaño; alcanzado el rango 3 solo aumenta el daño en un valor fijo». Cada glifo hasta CARGA_RANGO_V2: +1 s, semiejes ×CRECER_TOPE_V2² y
## potencia ×CARGA_POTENCIA_V2; a partir de ahí solo el recuento de daño (CARGA_PESO_DANO por glifo, que sube el nivel de daño, un salto fijo de la tabla de `Dano`).
const CARGA_RANGO_V2: int = 3
const CARGA_POTENCIA_V2: float = 1.5
const CARGA_PESO_DANO: int = 2
const RADIO_BARRERA_U: float = 1.3        ## u: radio de la circunferencia que rodea al jugador con barrera (= Lanzador3D.RADIO_BURBUJA; la prueba comprueba que coinciden)
## 23/11/2026 (Pablo, PLAN_COMBATE: «pon al glifo de valores base los de un tamaño base»; «tiene que ser procedural»): MEDIDAS MÍNIMAS DE LA FORMA «MURO DELANTE» (`Hechizo.es_muro`:
## solidez, nace en la mano y no viaja; se deduce por propiedades, no por elemento). Un muro mide como mínimo 1 casilla de ancho (semieje X 0,5) y 2 niveles de alto (semieje Y 1,0,
## ~2,1 u: tapa a la jugadora de pies a cabeza); son mínimos (los «suelos» del paso 4 de `Hechizo.construir`): con Línea o Altura por encima, mandan los glifos, y el coste no cambia
## (cuenta `semiejes_glifos`). Lo que nace donde apuntas (un sólido quieto) no es un muro: es su bloque. Antes la barrera sola salía como la esfera base de 0,10 (una bolita).
const MURO_ANCHO_MIN_V2: float = 0.50
const MURO_ALTO_MIN_V2: float = 1.00
## Duración base de TODA barrera (s de `permanencia`, dato de `GLIFOS["barrera"]`): la 1.ª ᛜ da esto y cada ᛜ siguiente +1 s (antes: la 1.ª nada; la solidez, mínimo 2 s).
## Aguanta un ataque largo entero (el barrido del dragón, 2,6 s) y algo más.
const BARRERA_DURA_BASE_S: float = 6.0
const VELOCIDAD_FLECHA_ESCALA_ANTIGUA_U: float = 4.0   ## u/s: la velocidad de la flecha de ayer (decisión de Pablo, 19/10: la misma). En metros sale de dividirla por la casilla: `velocidad_flecha()`
## m/s de una flecha = 4 u/s / casilla (≈ 1,7 con casilla 2,3). Es una función y no una const porque depende de `Terreno3D.casilla`; la tabla `GLIFOS` la pide con «@velocidad_flecha».
static func velocidad_flecha() -> float:
	return VELOCIDAD_FLECHA_ESCALA_ANTIGUA_U / maxf(Terreno3D.casilla, 0.001)


const COSTE_PROP_V2: float = 0.25       ## cada propiedad distinta encarece un 25 %
## m/s hacia arriba que suma cada glifo de flecha SUCESIVO (salta 1) a `impulso_salida` (24/10, decisión de Pablo). Por qué: cada flecha suma +1 m de alcance pero el arco no
## crecía, y tierra/hielo con 2-3 flechas y agua con 3 caían antes del 80 % del alcance. Con 0,7 el impulso pasa el mínimo medido (tierra/hielo 3,2 y 3,9; agua 2,3 y 3,0).
## Solo actúa con gravedad > 0 (HechizoVivo ignora el impulso si no hay gravedad: fuego no cambia).
const IMPULSO_POR_FLECHA_V2: float = 0.7
const PASO_RESUENA_V2: float = 4.0      ## casillas de alcance del pulso que suma cada ᚱ (PLAN_PULSO_RESONANTE §2)
const TOPE_RESUENA_V2: float = 12.0      ## alcance máximo del pulso del jugador = `Pulso3D.ALCANCE_DEFECTO`

## --- MOMENTO DE EJECUCIÓN de las propiedades (23/10, Pulso resonante fase 2; PLAN_PULSO_RESONANTE §10 bis, GLIFOS_RECETA §2.4 bis) ---
## Cada glifo declara CUÁNDO actúa en la vida del hechizo. Es un DATO del glifo (no lo elige el jugador ni depende del orden de dibujo):
##   momento     "inicio" (al nacer el volumen, una vez) · "continuo" (mientras vive, cada `PERIODO_MIN_CONTINUO_S` como mínimo) · "final" (al chocar o acabarse, una vez)
##               H2 (29/10): «final» se parte en tres valores finos: "impacto" (solo si el proyectil se para por golpe: `al_impactar`) · "detencion" (se para sin golpear: muro, suelo, alcance,
##               frenado…: `al_detenerse`) · "extincion" (acaba la vida de lo que nace quieto: `al_expirar`). «final» actúa en los tres (así ᚱ no cambia); `Hechizo.acciones_en_fin(causa)` los resuelve.
##   momento_si  (opcional) lista de reglas {cuando, es}: la primera cuyo `cuando` se cumple cambia el momento a `es`. `cuando` es uno de `Hechizo.CONDICIONES_MOMENTO`
##               («viaja»: el hechizo es un proyectil; «persistente»: el volumen se queda, o sea barrera, sólido o permanencia). Si ninguna casa, vale `momento`.
##   paso        el paso de GLIFOS_RECETA §2.4 al que pertenece (1 volumen · 2 copias · 3 vida · 4 materia · 5 daño y efectos): ordena los glifos DENTRO de un mismo momento
##   accion      (opcional) lo que el glifo HACE en su momento: una del catálogo cerrado `Hechizo.ACCIONES` (el mismo de los eventos; hoy `emitir_pulso`). Sin `accion` el glifo no dispara nada en su momento (su efecto ya
##               va dentro del ciclo de vida, como siempre): el `momento` de flecha, barrera, repetición, rebote, crecer y permanencia es la descripción de lo que ya hacen, sin cambiarlo.
## SIN REENTRADAS: un efecto que nace en un momento no vuelve a disparar ese mismo momento del hechizo que lo creó (el pulso «al final» no provoca otro final).
const MOMENTO_INICIO: String = "inicio"
const MOMENTO_CONTINUO: String = "continuo"
const MOMENTO_FINAL: String = "final"
const MOMENTOS: PackedStringArray = ["inicio", "continuo", "final", "impacto", "detencion", "extincion"]     ## los tres últimos son los finos de «final» (H2)
const MOMENTO_DEFECTO: String = "inicio"        ## un glifo sin `momento` (los de eje) actúa al nacer
const PASO_DEFECTO: int = 1
## Periodo MÍNIMO entre dos disparos de un efecto «continuo» (s): un muro que late 8 s con pulso de rayo no puede multiplicar efectos (PLAN §10 bis, «Riesgo»). Mayor que lo que tarda
## en apagarse un pulso (`Pulso3D.T_COLA`) para que dos no se pisen.
const PERIODO_MIN_CONTINUO_S: float = 1.5
## Tope de disparos continuos de un mismo hechizo (aunque viva 25 s).
const MAX_DISPAROS_CONTINUOS: int = 8
## Lo que encarece un efecto continuo (PLAN §2.5: «más propiedades activas = más caro»): se suma a `COSTE_PROP_V2` por cada glifo con `accion` cuyo momento resuelto sea continuo.
const COSTE_CONTINUO_V2: float = 0.25
## RAYO (21/10): con false, ᛁ `linea` vuelve a ser SOLO un eje del volumen (sin haz). Es un interruptor de PRUEBAS y de diseño (las pruebas del volumen genérico —`prueba_materia_v2`, que mide el
## sólido, el líquido, el plasma… sobre elipsoides estirados— lo apagan); el juego lo deja en true.
static var HAZ_ACTIVO: bool = true


## =====================================================================================================
##  GLIFOS: la misma tabla, en el idioma de MODIFICADORES de `Hechizo` (HC1, 18/10; docs HECHIZO_CLASE.md §2.1)
## =====================================================================================================
## Cada glifo es una lista de modificadores `{campo, op, valor, tope, desde}` sobre campos de `Hechizo`:
##   campo   nombre de un campo de Hechizo; un componente de un Vector3 se escribe con punto («semiejes.x»)
##   op      "suma" (v + valor·n) · "suma_decreciente" (30/10: v + valor · (1 − factor^n) / (1 − factor); el 1.º aporta `valor` y cada siguiente `factor` veces el anterior; va en el rango de las sumas) · "multiplica" (v · valor^n) · "fija" (v = valor) · "minimo" (v = max(v, valor), después de los topes)
##   valor   número; o un símbolo que depende de la casilla del terreno y por eso no puede ser una constante: «@radio_barrera» = Sigils.radio_barrera_casillas(), «@velocidad_flecha» = Sigils.velocidad_flecha()
##   tope    el campo no pasa de aquí (opcional)
##   salta   (opcional) los k primeros glifos no cuentan: n = max(n − k, 0), y con n = 0 el modificador no se aplica («persiste +1 por cada glifo SUCESIVO»: salta 1)
##   desde   valor de partida si ningún otro glifo ha tocado ya ese campo (opcional; p. ej. la solidez parte de 1 con el primer glifo y vale 0 sin ninguno)
## `cuenta_dano` (H3, opcional, por defecto true): ¿suma este glifo al recuento OFENSIVO que fija el daño (`Hechizo.n_glifos_dano`)? Los de geometría (ᛁ linea_x, ᛁ linea_z, ᛏ altura) no: cuestan tinta pero no dan daño (PLAN_SISTEMA_HECHIZOS §4.1).
##   22/11 (B9a de docs/PLAN_HECHIZOS_2026-11-22.md, P9 decidida por Pablo; H14 §10): tampoco los de FORMA o TRANSPORTE: ᛇ flecha, ᚷ crecer (`pulso`), ᛉ permanencia, ᚨ buscar, ᚢ rebote y ᚠ repetición
##   (su beneficio es el alcance, el tamaño, la duración o las copias, y siguen costando tinta). Siguen contando los de POTENCIA: ᛜ barrera, ᚱ pulso (`raido`), ᚦ perforar, ⧖ carga (×2) y ᛒ suelo. ᛃ retorno no se decidió: sigue contando.
## `tinta` (H4, opcional): {por_glifo, tope} = lo que suma este glifo a la tinta BASE (`Dano.desglose_tinta`: min(por_glifo × n, tope)); sin la clave, 0. 6/11 (bloque A3): valores de partida APLICADOS (Pablo los afinará): flecha 2 · barrera 4 · repetición 3 · rebote 2 · pulso (crecer) 2 · permanencia 3 · raido 4 · ejes, altura, perforar, retorno, buscar y retardo 0.
##   Los topes escritos (3-4 glifos de cada uno) son los de la propuesta de DANO_Y_TINTA §2 y no se han tocado.
## Más `repertorio` (nombre en el libro) y `cooldown` (recarga de la página). **Un glifo nuevo es solo datos aquí.**
## 13/11 (T9): es la ÚNICA tabla de glifos de la receta V2. Se retiró `GLIFOS_V2` (la misma tabla en el idioma antiguo de ejes y propiedades) y `aplicar_v2` (su intérprete), que solo leía el camino «Campo».
const GLIFOS: Dictionary = {
	"linea_x": {"cuenta_dano": false, "repertorio": "haz", "cooldown": 2.0, "tinta": {"por_glifo": 0.0, "tope": 0.0}, "momento": "inicio", "paso": 1, "modificadores": [{"campo": "semiejes.x", "op": "suma_primero", "valor": PASO_ANCHO_V2, "luego": PASO_LUEGO_V2, "tope": TOPE_EJE_HORIZONTAL_V2}]},
	"linea_z": {"cuenta_dano": false, "repertorio": "muro", "cooldown": 2.0, "tinta": {"por_glifo": 0.0, "tope": 0.0}, "momento": "inicio", "paso": 1, "modificadores": [{"campo": "semiejes.z", "op": "suma_primero", "valor": PASO_FONDO_V2, "luego": PASO_LUEGO_V2, "tope": TOPE_EJE_HORIZONTAL_V2}]},
	"altura": {"cuenta_dano": false, "repertorio": "altura", "cooldown": 2.0, "tinta": {"por_glifo": 0.0, "tope": 0.0}, "momento": "inicio", "paso": 1, "modificadores": [{"campo": "semiejes.y", "op": "suma_decreciente", "valor": PASO_ALTURA_V2, "factor": FACTOR_DECRECIENTE_ALTURA_V2, "tope": TOPE_EJE_ALTURA_V2}]},
	# La flecha (18/10, diseño de Pablo): el 1.er glifo la pone en marcha (velocidad 4 u/s) y da 2 casillas de alcance; cada glifo SUCESIVO suma 1 casilla (solo alcance, la velocidad no cambia).
	"flecha": {"cuenta_dano": false, "repertorio": "flecha", "cooldown": 1.0, "tinta": {"por_glifo": 2.0, "tope": 8.0}, "momento": "continuo", "paso": 3, "modificadores": [
		{"campo": "velocidad", "op": "fija", "valor": "@velocidad_flecha"},
		{"campo": "distancia_max", "op": "suma", "valor": 1.0, "tope": 8.0, "desde": 3.0},      # 18/12/2026 (Pablo: «haz que flecha llegue a distancia 4»; +1 por flecha, tope 8): una flecha = 4 casillas. Antes desde 1 (= 2) y tope 6.
			{"campo": "impulso_salida", "op": "suma", "valor": IMPULSO_POR_FLECHA_V2, "salta": 1}]},
	# La barrera (18/10): solidez 1 · 1,5^n (tope 3). 30/10 (playtest de Pablo, «mejor que no sea apuntable, más intuitivo»): YA NO nace donde apuntas (sin `en_punto`): nace en el lanzador y lo rodea, como antes del 18/10;
	# los sólidos quietos (tierra, hielo) siguen naciendo donde apuntas por `Hechizo.SOLIDO_QUIETO_EN_PUNTO` (un bloque no puede nacer bajo la jugadora). Cada glifo sucesivo suma 1 s de PERMANENCIA (salta 1; antes iba a `persiste`, ESPEC_HECHIZO §0.3). Ya NO hay radio mínimo: el tamaño lo ponen solo los ejes X/Y/Z. 23/11 (Pablo): ya no rodea; la barrera que nace en la mano es un MURO DELANTE (`MURO_*_MIN_V2`) y toda barrera dura `BARRERA_DURA_BASE_S`.
	"barrera": {"repertorio": "barrera", "cooldown": 3.0, "tinta": {"por_glifo": 4.0, "tope": 12.0}, "momento": "continuo", "paso": 4, "modificadores": [
		{"campo": "solidez", "op": "multiplica", "valor": 1.5, "tope": 3.0, "desde": 1.0},
		{"campo": "permanencia", "op": "suma", "valor": BARRERA_DURA_BASE_S, "hasta": 1},      # 23/11 (Pablo): la 1.ª da la duración base…
		{"campo": "permanencia", "op": "suma", "valor": 1.0, "salta": 1}]},                    # …y cada ᛜ siguiente +1 s
	"repeticion": {"cuenta_dano": false, "repertorio": "repeticion", "cooldown": 1.5, "tinta": {"por_glifo": 3.0, "tope": 9.0}, "momento": "inicio", "paso": 2, "modificadores": [{"campo": "copias", "op": "suma", "valor": 1.0, "tope": 4.0, "desde": 1.0}]},
	"rebote": {"cuenta_dano": false, "repertorio": "rebote", "cooldown": 1.5, "tinta": {"por_glifo": 2.0, "tope": 6.0}, "momento": "final", "paso": 3, "modificadores": [{"campo": "rebotes", "op": "suma", "valor": 1.0, "tope": 3.0}]},
	# ᚷ «crecer» (hasta el 23/10 se llamaba «pulso»; el id, el parámetro `crece` y el efecto no cambian: ver NOMBRE_VISIBLE). Crece mientras vive.
	# 30/10 (playtest de Pablo, «más glifos, mayor tope geométrico y mayor tasa»): además de `crece` +0,5 m/s, cada ᚷ MULTIPLICA los tres semiejes por CRECER_TOPE_V2 (el volumen nace pequeño y crece hasta ese tamaño mayor).
	"pulso": {"cuenta_dano": false, "repertorio": "pulso", "cooldown": 2.5, "tinta": {"por_glifo": 2.0, "tope": 6.0}, "momento": "continuo", "paso": 3, "modificadores": [{"campo": "crece", "op": "suma", "valor": CRECER_TASA_V2, "tope": CRECER_TASA_TOPE_V2},
		{"campo": "semiejes.x", "op": "multiplica", "valor": CRECER_TOPE_V2}, {"campo": "semiejes.y", "op": "multiplica", "valor": CRECER_TOPE_V2}, {"campo": "semiejes.z", "op": "multiplica", "valor": CRECER_TOPE_V2}]},
	# ᛉ Permanencia (19/10, ESPEC_HECHIZO §3): lo que hace que un hechizo SE QUEDE (defensas, piezas de puzle). +2 s por glifo; `Hechizo._limitar` recorta persiste + permanencia a 25 s.
	"permanencia": {"cuenta_dano": false, "repertorio": "permanencia", "cooldown": 1.5, "tinta": {"por_glifo": 3.0, "tope": 9.0}, "momento": "final", "paso": 3, "modificadores": [{"campo": "permanencia", "op": "suma", "valor": 2.0, "tope": 25.0}]},
	# ᚱ «pulso» (23/10, Pulso resonante fase 2; PLAN_PULSO_RESONANTE §2 y §10 bis): el volumen suelta un `Pulso3D` de `resuena` casillas con el elemento de la receta.
	# Cuándo: al FINAL si el hechizo viaja (flecha + pulso = pulso donde choca, sin caso especial); CONTINUO si el volumen se queda (barrera, sólido, permanencia); al INICIO en el resto.
	"raido": {"repertorio": "raido", "cooldown": 2.0, "tinta": {"por_glifo": 4.0, "tope": 12.0}, "momento": "inicio", "paso": 5, "accion": "emitir_pulso",
		"momento_si": [{"cuando": "viaja", "es": "final"}, {"cuando": "persistente", "es": "continuo"}],
		"modificadores": [{"campo": "resuena", "op": "suma", "valor": PASO_RESUENA_V2, "tope": TOPE_RESUENA_V2}]},
	# --- H5 (30/10, decisión de Pablo; PLAN_SISTEMA_HECHIZOS §3 H5): se activan los campos que HechizoVivo ya ejecutaba (HC4) y el retardo del proyectil. Tinta a 0 y `cuenta_dano` por defecto (cuentan para el daño):
	# decisión provisional anotada en el diario para que Pablo la confirme.
	# ᚦ perforar: +1 enemigo atravesado por glifo (tope 3) antes de pararse. 30/10 (playtest de Pablo, «tiene que tener efecto en el punto de impacto»; interpretación): sin flecha, el haz atraviesa hasta `perfora` casillas sólidas o barreras (`HechizoVivo._materializar_haz`).
	"perforar": {"repertorio": "perforar", "cooldown": 1.5, "tinta": {"por_glifo": 0.0, "tope": 0.0}, "momento": "continuo", "paso": 3, "modificadores": [{"campo": "perfora", "op": "suma", "valor": 1, "tope": 3}]},
	# ᛃ retorno (30/10: sin flecha no hace nada; pregunta abierta a Pablo en PENDIENTES): al acabar la ida el proyectil vuelve y golpea de nuevo. Es un booleano: un segundo ᛃ no hace nada más (y sí cuenta para daño, tinta y recarga).
	"retorno": {"repertorio": "retorno", "cooldown": 2.0, "tinta": {"por_glifo": 0.0, "tope": 0.0}, "momento": "final", "paso": 3, "modificadores": [{"campo": "retorna", "op": "fija", "valor": true}]},
	# ᚨ buscar: el proyectil se imanta al enemigo vivo más cercano de su cono. 30/10 (playtest de Pablo, «más aplicaciones, más imán»): +1 de `busca` por glifo (tope 3); el cono se abre con `busca` (`HechizoVivo._buscar`).
	"buscar": {"cuenta_dano": false, "repertorio": "buscar", "cooldown": 1.5, "tinta": {"por_glifo": 0.0, "tope": 0.0}, "momento": "continuo", "paso": 3, "modificadores": [{"campo": "busca", "op": "suma", "valor": 1.0, "tope": 3.0}]},
	# ⧖ retardo, que el jugador ve como «carga» (30/10, playtest de Pablo: «cambiarlo por carga que aumente todos sus parámetros a cambio de un delay»): lo que sale tarda `retardo` s en salir (+1 s por glifo, tope 3)
	# y a cambio sale más grande (semiejes ×1,2 por glifo) y con más daño (`potencia` ×1,25 por glifo = la G de `Combate3D.decidir_golpe`). El volumen quieto nace tarde y el proyectil espera quieto en la mano.
	# El alcance (`distancia_max` ×1,2) NO se multiplica: un campo tocado cuenta como «propiedad usada» (`viaja`) y una carga sin flecha encarecería y quitaría el haz; anotado en el diario.
	# 31/10 (REV 01): en el juego la espera se pasa con la forma en la mano (`Lanzador3D`); semiejes ×CRECER_TOPE_V2² y potencia ×CARGA_POTENCIA_V2 hasta el rango 3 (`hasta`), y cuenta POR 2 para el daño.
	"retardo": {"cuenta_dano": CARGA_PESO_DANO, "repertorio": "retardo", "cooldown": 1.0, "tinta": {"por_glifo": 0.0, "tope": 0.0}, "momento": "inicio", "paso": 3, "modificadores": [{"campo": "retardo", "op": "suma", "valor": 1.0, "tope": 3.0},
		{"campo": "semiejes.x", "op": "multiplica", "valor": CRECER_TOPE_V2 * CRECER_TOPE_V2, "hasta": CARGA_RANGO_V2}, {"campo": "semiejes.y", "op": "multiplica", "valor": CRECER_TOPE_V2 * CRECER_TOPE_V2, "hasta": CARGA_RANGO_V2},
		{"campo": "semiejes.z", "op": "multiplica", "valor": CRECER_TOPE_V2 * CRECER_TOPE_V2, "hasta": CARGA_RANGO_V2}, {"campo": "potencia", "op": "multiplica", "valor": CARGA_POTENCIA_V2, "hasta": CARGA_RANGO_V2}]},
	# ᛒ suelo (18/11, diseño de Pablo; 28/11: a los PIES de la jugadora, o donde apuntas SOLO con `posicion`): el hechizo NO viaja ni nace en la mano: se PLANTA en una casilla y hace lo que toque según su ELEMENTO y lo que haya en ella
	# (`GlifoSuelo`: hielo sobre agua = plataforma; hielo en suelo = escarcha que hace patinar; tierra sobre vacío = plataforma; tierra sobre agua = nada; tierra en suelo = capa que ralentiza;
	# el resto = trampa de un solo uso que explota con el color del elemento). El campo que fija: `suelo` (tierra + suelo + flecha tiende un tramo en una dirección). Cuenta para el daño (la trampa pega con el daño del hechizo).
	"suelo": {"repertorio": "suelo", "cooldown": 2.0, "tinta": {"por_glifo": 3.0, "tope": 3.0}, "momento": "inicio", "paso": 3, "modificadores": [
		{"campo": "suelo", "op": "fija", "valor": true}]},       # 28/11 (Pablo): ya NO fija `en_punto`: el suelo se planta a los pies de la jugadora; con `posicion` (que sí lo fija), en la casilla apuntada
	# Experimental. La Sala del Chamán lo añade desde su página de combate.
	"posicion": {"cuenta_dano": false, "repertorio": "posicion", "cooldown": 0.0, "tinta": {"por_glifo": 4.0, "tope": 4.0}, "momento": "inicio", "paso": 1,
		"modificadores": [{"campo": "en_punto", "op": "fija", "valor": true}]},
}


## El radio de la circunferencia de la barrera (RADIO_BARRERA_U, en u) expresado en casillas de semieje.
static func radio_barrera_casillas() -> float:
	return RADIO_BARRERA_U / maxf(Terreno3D.casilla, 0.001)


## Glifos del libro que en la receta V2 valen lo mismo que otro (R3, 17/10): ᛏ (`levitacion`) ya no da permanencia ni altura aparte, es SOLO `altura`.
const ALIAS_V2: Dictionary = {"levitacion": "altura"}


## ¿Suma este glifo al recuento ofensivo del daño? (`cuenta_dano` de GLIFOS, true por defecto; un nombre que no está en la tabla cuenta.)
static func cuenta_dano(glifo: String) -> bool:
	return peso_dano(glifo) > 0


## 31/10: cuántos glifos ofensivos vale UNO de este (`cuenta_dano`: true = 1, false = 0, o un número; ⧖ carga vale 2).
static func peso_dano(glifo: String) -> int:
	var v: Variant = (GLIFOS.get(glifo, {}) as Dictionary).get("cuenta_dano", true)
	if v is bool:
		return 1 if v else 0
	return maxi(int(v), 0)


## El nombre con el que cuenta un glifo en la receta V2 (resuelve ALIAS_V2; lo que no tenga alias se devuelve igual).
static func glifo_v2(sigil_name: String) -> String:
	return String(ALIAS_V2.get(sigil_name, sigil_name))


## 1/12/2026 (Pablo: «puedes poner 2 líneas pero no línea + muro»; «que sea una regla del mundo, con un rechazo sutil en el propio libro borrando los dos»):
## REGLA DEL MUNDO «rayo o muro». En una página no conviven las dos orientaciones de ᛁ: la horizontal (`linea_x`, rayo) y la vertical (`linea_z`, muro).
## Repetir la misma sí (más largo o más ancho). Si se escribe la contraria, el libro BORRA todas las ᛁ de la página y la nueva no entra (`Grimorio._anular_lineas`).
## 22/12/2026: ahora la regla lee la tabla de categorías (`formas_chocan`): vale para dos glifos de Forma distintos, no solo haz y muro.
## false = como antes (se mezclan y en empate gana el muro, `Hechizo.muro_geo`). Solo lo aplica el libro: `Hechizo.construir` y los laboratorios no lo miran.
static var LINEAS_SIN_MEZCLA: bool = true
## 10/12/2026 (Pablo: Haz y Muro son dos glifos y solo vale una geometría por página): lo que dice el libro al borrar las líneas de la página, y al trazar la orientación de un glifo que aún no se tiene.
const AVISO_LINEAS_SIN_MEZCLA: String = "Haz o Muro: no caben los dos en una página"


## «Aún no conoces el Muro» / «el Haz»: el aviso del libro cuando se traza la orientación de ᛁ de un glifo que no se tiene. "" si `sigil_name` no es una línea.
static func aviso_linea_desconocida(sigil_name: String) -> String:
	match glifo_v2(sigil_name):
		"linea_x":
			return "Aún no conoces el Haz"
		"linea_z":
			return "Aún no conoces el Muro"
	return ""


## 22/12/2026 (Pablo: «una sola forma por hechizo»): LAS CATEGORÍAS DE GLIFO. Una tabla única, en el orden en que el libro las enseña (notas, catálogo y cuaderno): Forma ·
## Lugar · Viaje · Tiempo · Eco. Las claves son los ids del libro/Repertoire (`repertorio_de`: haz = linea_x, muro = linea_z; `pulso` es «crecer», `raido` es «pulso» y `retardo`
## es «carga»: el nombre visible no cambia, `nombre_visible`). Un glifo que no esté aquí (barrera) no tiene categoría: el libro lo enseña al final, bajo «Otros».
const CATEGORIAS: Array = [
	{"id": "forma", "titulo": "Forma", "glifos": ["haz", "muro", "pulso", "altura"]},
	{"id": "lugar", "titulo": "Lugar", "glifos": ["suelo", "posicion"]},
	{"id": "viaje", "titulo": "Viaje", "glifos": ["flecha", "rebote", "buscar", "retorno", "perforar"]},
	{"id": "tiempo", "titulo": "Tiempo", "glifos": ["permanencia", "retardo"]},
	{"id": "eco", "titulo": "Eco", "glifos": ["repeticion", "raido"]},
]
## La forma que choca solo con otra forma distinta de las LÍNEAS (haz/muro) vale en cualquier sitio; crecer y altura están fuera de la demo y los laboratorios los combinan con haz o
## muro, así que su choque solo se aplica en los niveles de la ruta (`Repertoire.en_ruta`).
const FORMAS_LINEA: PackedStringArray = ["haz", "muro"]


## La categoría ("forma", "lugar"…) de un glifo, por su id del libro o por su nombre de receta (linea_x, levitacion…); "" si no tiene.
static func categoria_de(sigil_name: String) -> String:
	var id: String = repertorio_de(glifo_v2(sigil_name))
	for c in CATEGORIAS:
		if (c["glifos"] as Array).has(id):
			return String(c["id"])
	return ""


## El id del libro de un glifo de FORMA (haz, muro, pulso, altura); "" si no es de Forma.
static func forma_de(sigil_name: String) -> String:
	return repertorio_de(glifo_v2(sigil_name)) if categoria_de(sigil_name) == "forma" else ""


## ¿Chocan dos glifos por la regla «una sola forma por hechizo»? Dos de Forma DISTINTOS sí; repetir el mismo no. Solo lo aplica el libro (`Hechizo.construir` y los laboratorios no lo miran).
static func formas_chocan(a: String, b: String) -> bool:
	if not LINEAS_SIN_MEZCLA:
		return false
	var fa: String = forma_de(a)
	var fb: String = forma_de(b)
	if fa == "" or fb == "" or fa == fb:
		return false
	return (FORMAS_LINEA.has(fa) and FORMAS_LINEA.has(fb)) or Repertoire.en_ruta()


## Volumen del elipsoide en casillas cúbicas. Lo usa el coste y `Lanzador3D.GeometriaV2.volumen`.
static func volumen_v2(g: Dictionary) -> float:
	return 4.0 / 3.0 * PI * float(g["x"]) * float(g["y"]) * float(g["z"])


## Agua de un hechizo líquido, en casillas cúbicas, para la esfera sin glifos: el volumen de la esfera de radio 0,25 (la base de hasta el 24/10). Al bajar la base a 0,10 el volumen del
## elipsoide cayó ×15,6 y el agua de un hechizo dejaba de formar charco (la simulación de agua no recoge cantidades tan pequeñas), así que el agua NO sale del volumen a secas:
## es la del hechizo sin glifos más lo que crece el elipsoide en proporción (`volumen_agua_v2`). Una esfera sin glifos echa lo mismo de siempre.
const VOLUMEN_AGUA_BASE_V2: float = 4.0 / 3.0 * PI * 0.25 * 0.25 * 0.25


## Agua (casillas³) que echa un hechizo líquido de geometría `g`: VOLUMEN_AGUA_BASE_V2 × (volumen del elipsoide / volumen de la esfera base).
## 23/11: en un MURO (`g["muro"]`) cuenta lo dibujado (`*_glifos`), como el coste: los mínimos de la forma (`MURO_*_MIN_V2`) le dan cuerpo al escudo, no crean agua
## (con el muro de 1 casilla × 2 niveles una barrera de agua echaba ~50 veces el agua de la esfera base y encharcaba media sala).
static func volumen_agua_v2(g: Dictionary) -> float:
	var gv: Dictionary = g
	if bool(g.get("muro", false)):
		gv = {"x": g.get("x_glifos", g["x"]), "y": g.get("y_glifos", g["y"]), "z": g.get("z_glifos", g["z"])}
	return VOLUMEN_AGUA_BASE_V2 * volumen_v2(gv) / volumen_v2({"x": RADIO_BASE_V2, "y": RADIO_BASE_V2, "z": RADIO_BASE_V2})


## Tamaño RELATIVO del hechizo (la esfera base sin propiedades vale 1): crece con el volumen y con el nº de propiedades distintas, ∝ volumen × (1 + COSTE_PROP_V2 × nº).
## 29/10 (DANO_Y_TINTA): YA NO es lo que cuesta en tinta (eso es `Dano.tinta`, por potencia); queda como medida de tamaño para el laboratorio y las pruebas. La RECARGA no cambia: `cooldown_v2`.
static func coste_v2(g: Dictionary, props: Dictionary) -> float:
	var base: float = volumen_v2({"x": RADIO_BASE_V2, "y": RADIO_BASE_V2, "z": RADIO_BASE_V2})
	# Con barrera el volumen sube al de la circunferencia del jugador, pero eso NO encarece el hechizo: se cuenta lo que dieron los glifos.
	var gc: Dictionary = {"x": g.get("x_glifos", g["x"]), "y": g.get("y_glifos", g["y"]), "z": g.get("z_glifos", g["z"])}       # 23/11: también la Y (el alto base del escudo no encarece)
	return volumen_v2(gc) / base * (1.0 + COSTE_PROP_V2 * float(props.size())) * recargo_continuo(props)


## Recargo de tinta por tener un efecto CONTINUO (PLAN_PULSO_RESONANTE §10 bis y GLIFOS_RECETA §2.5): ×(1 + COSTE_CONTINUO_V2) si la receta lleva ᚱ (`resuena`) y su volumen se queda
## sin viajar (barrera o permanencia). Se decide SOLO con las propiedades de la receta (es lo único que ve el coste en tinta, que no sabe el elemento); el momento de ejecución
## real (`Hechizo.momento_de`) además cuenta como «se queda» a un elemento sólido: ahí el pulso también late, pero sin recargo (pendiente anotado en GLIFOS_RECETA).
static func recargo_continuo(props: Dictionary) -> float:
	var continuo: bool = props.has("resuena") and not props.has("viaja") and (props.has("solidez") or props.has("permanencia"))
	return 1.0 + (COSTE_CONTINUO_V2 if continuo else 0.0)


## Recarga de una página V2: la mayor de sus glifos (+ STACK_COOLDOWN por glifo repetido), igual que hace hoy SpellRecipe.apply.
static func cooldown_v2(contadores: Dictionary) -> float:
	var c: float = 0.0
	for nombre in GLIFOS:
		var n: int = maxi(int(contadores.get(nombre, 0)), 0)
		if n > 0:
			c = maxf(c, float(GLIFOS[nombre]["cooldown"]) + STACK_COOLDOWN * float(n - 1))
	return c


## Cuántos glifos de este tipo hacen falta para llegar al tope de su propiedad o eje (más no cambia nada), leído de los modificadores de `GLIFOS`: el que lleva `tope`; parte de su `desde`, o del radio base si
## es un semieje, o de 0.
static func glifos_hasta_tope(nombre: String) -> int:
	for m in (GLIFOS.get(nombre, {}).get("modificadores", []) as Array):
		if not m.has("tope"):
			continue
		var campo: String = String(m["campo"])
		var inicio: float = float(m.get("desde", RADIO_BASE_V2 if campo.begins_with("semiejes.") else 0.0))
		var tope: float = float(m["tope"])
		var por: float = float(m["valor"])
		if String(m["op"]) == "suma_decreciente":
			# Una serie decreciente puede no llegar nunca al tope (ᛁ: 1,10 < 3,0): entonces «tope» es el glifo que ya aporta menos de `APORTE_DESPRECIABLE_V2` m.
			var f: float = float(m["factor"])
			if inicio + por / (1.0 - f) < tope:
				return maxi(1, ceili(1.0 + log(APORTE_DESPRECIABLE_V2 / por) / log(f)))
			return maxi(1, ceili(log(1.0 - (tope - inicio) * (1.0 - f) / por) / log(f) - 0.000001))
		if String(m["op"]) == "multiplica":
			return maxi(1, ceili(log(tope / inicio) / log(por) - 0.000001))
		return maxi(1, ceili((tope - inicio) / por - 0.000001))
	return 1


## Nombre del glifo en el Repertoire/libro: linea_x -> `haz`, linea_z -> `muro` (10/12/2026; antes los dos eran `linea`). Lo que no esté en GLIFOS se devuelve igual.
static func repertorio_de(sigil_name: String) -> String:
	return String(GLIFOS[sigil_name]["repertorio"]) if GLIFOS.has(sigil_name) else sigil_name


## Orientación de la raya sola (ᛁ) respecto a la PÁGINA: más horizontal que vertical -> "linea_x"; más vertical -> "linea_z".
## La diagonal exacta cuenta como X (docs/GLIFOS_RECETA.md §2.1). Las ocho direcciones del rectificador salen con un error de
## coma flotante (cos 45° y sin 45° no son idénticos), por eso la comparación lleva un margen del 0,1 %.
static func orientacion_linea(a: Vector2, b: Vector2) -> String:
	var d: Vector2 = b - a
	return "linea_x" if absf(d.x) >= absf(d.y) * 0.999 else "linea_z"
