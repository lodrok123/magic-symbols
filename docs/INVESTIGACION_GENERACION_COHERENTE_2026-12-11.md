# Generar niveles únicos y con coherencia: referencias y propuesta (11/12/2026)

Pregunta de Pablo: cómo sacar del generador niveles únicos que tengan sentido sin montarlos a mano, porque montarlos a mano cuesta demasiado tiempo y recursos.

## 1. Conclusión

Todos los juegos que lo han resuelto separan dos capas:

- **Una capa global, escrita por una persona:** el orden de la experiencia. Qué se consigue, dónde se enseña, dónde se examina, dónde se descansa, dónde están los bucles y el jefe. Es un grafo pequeño, no un nivel.
- **Una capa local, variable:** salas hechas a mano y elegidas por el generador, con su detalle.

La coherencia sale de la primera capa y la variedad, de la segunda. Nadie genera la estructura al azar y espera que tenga sentido. Motion Twin (Dead Cells) llama «soso» e «inconsistente» al procedural puro.

**Nuestro generador ya tiene la segunda capa y media de la primera.** Le falta saber **qué da cada sala** (el glifo), **qué papel cumple** cada sala (enseñar, examinar, respiro) y **cuánto debe durar** el recorrido. Hoy Pablo pone eso a mano, y es justo lo que hace caro cada nivel.

## 2. Qué han hecho otros

Las fuentes marcadas con (P) solo se verificaron en parte: existe una página de listado o un resumen, pero no se leyó el original. Moonlighter y el generador de Becky Lavender no se pudieron verificar y no se citan.

| Juego o trabajo | Técnica | Qué le da coherencia | Coste de autor | Fuente |
|---|---|---|---|---|
| **Dead Cells** | Mapa de biomas fijo; dentro de cada bioma, un **«concept graph»** (entrada, salida, salas especiales, longitud, laberinto) que se rellena con salas hechas a mano | La estructura la decide el diseñador; el generador solo rellena | Un grafo por bioma y un catálogo de salas por bioma | [deepnight.net](https://deepnight.net/tutorial/the-level-design-of-dead-cells-a-hybrid-approach/) |
| **Enter the Gungeon** | De 4 a 8 **«flows»** por piso: grafos de salas escritos a mano, cada uno con un rasgo propio (bucle grande, bifurcación); salas inyectadas con probabilidad | El ritmo está escrito en el flow: respiro, cofre tras un bucle de un solo sentido, jefe a buena distancia | Pocos flows y muchas salas | [boristhebrave.com](https://www.boristhebrave.com/2019/07/28/dungeon-generation-in-enter-the-gungeon) |
| **Spelunky** | Rejilla de 4×4 salas; primero un **camino de solución** y después una plantilla por **papel en el camino** (paso, caída, aterrizaje, fuera del camino) | El camino garantiza que se puede jugar; las plantillas son trozos buenos | De 8 a 16 plantillas por tipo | [tinysubversions.com](https://tinysubversions.com/spelunkyGen/) |
| **Unexplored** (Dormans) | **Generación cíclica:** un gran bucle entre la entrada y la meta, con 24 tipos de ciclo (llave y puerta, válvula, hub, lago); llaves y cerraduras como nodos abstractos | Bucles con atajos y vistas en vez de callejones; cada tipo de ciclo es un arco dramático | Muy alto: unas 5.000 reglas | [boristhebrave.com](https://www.boristhebrave.com/2021/04/10/dungeon-generation-in-unexplored/) |
| **Dormans y Bakkes** | Gramática de **misión** (orden de tareas, llaves, objeto, jefe) separada de la gramática de **espacio** | Enseñar el objeto antes de exigirlo está garantizado por construcción | Alto al principio y reutilizable | [pcgworkshop.com](https://pcgworkshop.com/archive/dormans2010adventures.pdf) |
| **Mark Brown, «Boss Keys»** (Zelda) | La mazmorra como grafo de llaves y cerraduras | El objeto se consigue a mitad, se enseña sin presión y después se examina; una mazmorra empeora cuando es lineal o el objeto apenas se usa | Análisis, no código | [boristhebrave.com](https://www.boristhebrave.com/2021/02/27/lock-and-key-dungeons) · (P) [kotaku.com](https://kotaku.com/a-look-at-how-zelda-dungeons-are-designed-1787085981) |
| **Hades** | Salas a mano; tamaño creciente dentro del bioma; los encuentros escalan | La variedad viene de los encuentros y las recompensas, no de la forma | Muchas salas por bioma | [kotaku.com](https://kotaku.com/hades-level-design-is-less-random-than-it-seems-1845254545) |
| **Brogue** | **«Machines»:** puzles como unidades con dependencias (bóveda, sala que guarda la llave, vestíbulo) estampadas en el mapa | La llave y su cerradura van ligadas | Un catálogo de máquinas | (P) [anderoonies.github.io](https://anderoonies.github.io/2020/03/17/brogue-generation.html) |
| **Diablo 1** | Set-pieces fijos y una comprobación de **bloqueo** que regenera el nivel | Nunca sale un nivel imposible | Bajo | (P) [boristhebrave.com](https://boristhebrave.com/2019/07/14/dungeon-generation-in-diablo-1) |
| **Caves of Qud, Bad North, Townscaper** | **WFC** y reglas de vecindad para el relleno | Solo coherencia **local** (muros, bordes, atrezo); la estructura viene de antes | Un juego de piezas con reglas de borde | [github.com/mxgmn](https://github.com/mxgmn/WaveFunctionCollapse) |
| **Left 4 Dead** (AI Director) y **Sonancia** | **Curva de intensidad:** subida, pico, respiro, subida | Ritmo en vez de una intensidad plana | Un número por sala y una curva objetivo | [Valve, GDC 2009](https://cdn.fastly.steamstatic.com/apps/valve/2009/ai_systems_of_l4d_mike_booth.pdf) |
| **Smith y Whitehead**, **Sentient Sketchbook** | **Generar muchos y filtrar** por métricas; histogramas de «rango expresivo» sobre miles de niveles | Se ve si salen clones o niveles rotos sin jugarlos | Solo código | [pcgworkshop.com](https://www.pcgworkshop.com/archive/smith2010analyzing.pdf) · [um.edu.mt](https://um.edu.mt/library/oar/bitstream/123456789/29607/1/Sentient_sketchbook_computer-assisted_game_level_authoring_2013.pdf) |
| **Metazelda**, **Gutierrez y Schrum** | Llaves y objetos resolubles por construcción; grafo para la lógica | La lógica la da el grafo. En Gutierrez y Schrum las salas por GAN son lo que peor sale; las de autor funcionan mejor | Bajo | [github.com/tcoxon](https://github.com/tcoxon/metazelda) · [arxiv.org](https://arxiv.org/pdf/2001.05065v2) |

Dead Cells y Enter the Gungeon son lo más parecido a nuestro generador, que estampa plantillas siguiendo una receta, y los dos demuestran que funciona a escala comercial. De Zelda («Boss Keys») sale la regla que más nos importa: **el objeto o glifo de la mazmorra se consigue a mitad, se enseña sin presión y después se examina.**

## 3. Qué tiene ya nuestro generador

**Ya lo tiene.** Archivo: `herramientas/generador_mapas/generador_mazmorra.gd`.

- **Receta como grafo** de nodos (inicio, lugar, puzle, combate, tesoro, jefe, pasillo…) y uniones con cierres (llave, barrera, cerrojo, precipicio). Es el equivalente a los flows de Gungeon y al concept graph de Dead Cells. Formato en las líneas 7341-7358.
- **Se puede completar:** ningún cierre queda detrás de sí mismo, porque `analizar_receta` simula abrirlos en orden (`_rec_alcance`, línea 7565).
- **Catálogo de salas de autor** con filtros (runas, bioma, dificultad, aceptadas), sin repetirse en un mismo nivel y con reparto por peso (`_plantillas_por_puntuacion`, línea 7034).
- **Lugares únicos** (sala del rostro, vena recta). Son los set-pieces de Diablo y Dead Cells.
- **Tema por sala** en cueva (`_tema_cueva` y `_vestir_cueva`): boca, mina, santuario, obra… con su paleta y su atrezo.
- **Comprobador de cada plantilla** (`comprobar_puzles_agua`), **medidor de mapas** (porcentaje de salas por clase, bucles, tramo ciego de 6 s como máximo) y **lámina automática** de cada puzle.

**Le falta.** Es lo que hoy se hace a mano:

1. **Glifos a lo largo del nivel.**
   - Las runas son globales por mapa. El generador no sabe que el tintero de `lugar_sala_haz` da el Haz.
   - Nada impide poner un puzle de Haz antes de la sala del Haz, ni obliga a que los de después lo usen.
   - Prueba de ello: el lote `cueva_terrafina_recorrido` declara `runas: fuego,flecha` y la receta pone `dos_riegos` y `haz_fila_braseros`, que piden Haz, sin que salte ningún aviso. Las plantillas fijas de la receta no se comprueban contra las runas.
2. **Papel de cada sala.** No existen «enseña», «practica», «examina», «respiro» ni «camino principal frente a ramal». El tema obra/roca del recorrido de Terra Fina sale de poner `"tema": "obra"` a mano en cada nodo. La prueba usa una lista fija del camino.
3. **Duración.** El tamaño del mapa se pide en superficie, no en segundos. `CuevaTerrafinaRecorrido01` mide unos 165 s cuando el objetivo es 60-90 s, y la prueba no lo marca como fallo.
4. **Ritmo.** No hay rampa de dificultad, ni alternancia entre combate, puzle y descanso. Las reglas del ritmo solo están escritas en `ESCALA_MAPAS_Y_ARENAS_2026-12-07.md`.
5. **Resolubilidad del nivel entero con los glifos que se tienen en cada punto.** Hoy se comprueba plantilla a plantilla.
6. **Bucles a propósito.** La receta los admite, pero nada la empuja a tener uno.

## 4. Propuesta para nuestro generador

Ordenada por lo que ahorra frente a lo que cuesta. Las dos primeras eliminan casi todo el trabajo a mano del recorrido de Terra Fina.

### Paso 1 · El glifo viaja por la receta (coste bajo)
- Un nodo o lugar declara lo que da: `"da": "haz"`. La plantilla también puede declararlo (`; da haz`), como el tintero.
- El generador calcula, a lo largo del orden de la receta, qué runas se tienen **en cada sala**. Solo elige plantillas que se resuelvan con esas runas, y avisa si una plantilla fija pide algo que todavía no se tiene.
- La comprobación del nivel entero pasa a mirar lo mismo: cada puzle, con lo conseguido hasta ese punto. Es el «lockout» de Diablo y el recorrido de Metazelda.

### Paso 2 · El papel de cada sala (coste: etiquetar el catálogo)
- Etiqueta nueva en la plantilla: `; papel ensena|practica|combina|examen|respiro`, referida a un glifo cuando lo tenga.
- Etiqueta nueva en el nodo de la receta: `"papel"` y `"camino": "principal"|"ramal"`.
- **Regla de Zelda:** después de un nodo que da X van, en este orden, una sala que **enseña** X (segura, sin enemigos), una o dos que la **practican**, una que la **combina** con otro glifo y, si la hay, una prueba de combate o el jefe con X. El generador rellena cada hueco con una plantilla de ese papel.
- Con `camino` explícito, el tema obra/roca, las medidas y las pruebas se calculan solos, sin listas fijas.
- Hace falta tener, **por glifo**, entre 2 y 3 plantillas de cada papel. Con las láminas automáticas eso se revisa de un vistazo.

### Paso 3 · Recetas-molde por bioma en vez de recetas por nivel (coste: de 4 a 6 moldes)
- Como los flows de Gungeon: un molde es una receta con **huecos por papel**, no por plantilla. Por ejemplo, «llegada → 2 salas de exploración → glifo → enseña → practica → bucle con atajo → combina → combate → jefe».
- Cada molde tiene un rasgo propio: bucle grande, hub central o bifurcación con dos ramales.
- Un nivel nuevo es **molde + semilla + uno o dos lugares únicos**. Pablo solo escribe los lugares únicos (lo identitario) y elige el molde.

### Paso 4 · Presupuesto de tiempo y ritmo (coste bajo)
- Parámetro `ruta_s` (por ejemplo, 75). El generador ajusta la longitud de los pasillos y el número de salas del camino hasta acercarse. La prueba falla por encima de 90 s.
- Intensidad de 0 a 3 por plantilla y una curva objetivo por molde: nunca dos salas de intensidad alta seguidas sin respiro, y un respiro después de conseguir el glifo. Es el AI Director de Left 4 Dead aplicado al generar, no en partida.

### Paso 5 · Generar muchos, quedarse con el mejor (coste: solo código)
- Para un molde y una semilla base, generar de 20 a 50 candidatos y puntuarlos sobre el grafo, sin simular:
  - duración frente a `ruta_s`;
  - salas entre «da X» y su primer examen;
  - porcentaje de salas que usan el glifo nuevo;
  - repetición;
  - número de bucles;
  - distancia a la curva de intensidad.
- El generador se queda con el mejor. Una vez por lote, histogramas de esas métricas para ver si salen niveles clónicos (el «rango expresivo» de Smith y Whitehead).
- El medidor de mapas ya calcula parte de esto; hay que pasarlo de informe posterior a criterio al generar.

### Paso 6 · Fijar y regenerar (coste moderado, en la herramienta)
- En el editor de recorrido: marcar salas como fijas (un lugar, un puzle concreto, una posición) y regenerar el resto. El retoque a mano pasa a ser el 10 % que no gusta, sin rehacer el nivel. Es el enfoque de Tanagra y Sentient Sketchbook.

**Qué NO recomendamos:**
- Generar la estructura con WFC o con redes neuronales. Sirve para el detalle local (atrezo, bordes), que ya hace `_vestir_cueva`, no para el orden de la experiencia.
- Una gramática completa estilo Unexplored. Necesita miles de reglas; los moldes del paso 3 dan casi lo mismo por una fracción del coste.

## 5. Decisiones para Pablo

1. **Papeles.** ¿Valen `ensena / practica / combina / examen / respiro`, o prefieres otros nombres o más papeles, por ejemplo «secreto» o «recompensa»?
2. **Orden.** Propongo empezar por los pasos 1 y 2 sobre el recorrido de Terra Fina. Se puede comprobar comparando lo que genera con lo que habrías hecho a mano.
3. **Duración.** ¿El objetivo por defecto es `ruta_s` 75 (dentro de 60-90), con ramales aparte?
4. **Moldes.** ¿Quieres escribirlos tú (son cortos, como una receta con huecos) o que te proponga los primeros 4 a partir de los niveles que ya te gustan?

## 6. Paso previo: el esqueleto del nivel (decisión de Pablo, 11/12)

Pablo: «Antes de dibujar un mapa, un diagrama de bloques muy básico de los ítems obligatorios que debe tener; el resto se rellena con puzles en base a eso.»

### Qué escribe Pablo

Un archivo corto por nivel, `herramientas/generador_mapas/esqueletos/<nivel>.txt`. Lleva **solo lo obligatorio**: lo que trae Mid, los hitos en orden (salas únicas, glifos u objetos que se consiguen y el jefe) y cuánto dura cada tramo entre hitos, en segundos corriendo (la medida del objetivo de 60-90 s; resolver los puzles va aparte). En el ejemplo, 20 + 25 + 30 = 75 s.

```
; esqueleto CuevaTerrafina
; estilo cueva
; trae fuego+flecha                    ; lo que Mid tiene al entrar
inicio  "Boca de la cueva"
tramo   20                             ; segundos CORRIENDO por el camino principal hasta el hito siguiente
lugar   lugar_sala_cara  da=guardia    ; el Brazal del Resguardo
tramo   25  guardia: ensena practica examen
lugar   lugar_sala_haz   da=haz        ; la vena recta
tramo   30  haz: ensena practica combina examen
jefe    jefe_elemental
salida  "Salida al bosque"
ramales 4                              ; tesoros y respiros fuera del camino, repartidos por los tramos
```

### Qué ve Pablo antes de generar nada: el diagrama de bloques

Una fila de bloques de izquierda a derecha, uno por línea del esqueleto:

```
[Boca] ─ ┄20 s┄ ─ [Sala del rostro · da Guardia] ─ ┄25 s: enseña·practica·examen┄ ─ [Vena recta · da Haz] ─ ┄30 s: enseña·practica·combina·examen┄ ─ [Elemental del bosque] ─ [Salida]
   lleva: fuego, flecha          + guardia                                              + haz
```

- Los **hitos** son bloques llenos. Los **tramos** son bloques discontinuos con sus segundos y los papeles que deben salir.
- Debajo de cada bloque, lo que **se lleva** a esa altura: fuego y flecha al principio, más guardia después del rostro, más haz después de la vena.
- **Avisos en el propio diagrama:**
  - un tramo pide un papel de un glifo que no tiene plantillas suficientes en el catálogo (por ejemplo, «guardia: 0 plantillas con papel ensena»);
  - un hito pide algo que todavía no se lleva;
  - la suma de tramos se aleja de la ruta objetivo.
- Se ve en el generador, en la vista de recorrido, que ya dibuja cajas. Además se puede sacar como PNG para revisarlo de un vistazo, como las láminas.

### Qué hace el generador con él

1. **Traduce el esqueleto en receta** (`recetas/<nivel>_esqueleto.json`, que se puede abrir y retocar como cualquier receta):
   - cada hito pasa a ser un nodo con `camino: principal` y su `da`;
   - cada tramo, una cadena de nodos principales: uno por papel pedido, más relleno (puzles o combates resolubles con lo que se lleva) hasta cubrir sus segundos;
   - cada puzle del camino cierra la unión siguiente con una barrera que él mismo abre, como en la receta de hoy;
   - los ramales cuelgan de nodos del tramo, con un puzle que cierra y un tesoro o respiro detrás.
2. **Genera el mapa** desde esa receta, con lo de los pasos 1 y 2: elige plantillas por papel y con los glifos que se llevan en cada punto.
3. **La semilla cambia lo de relleno** y el esqueleto no cambia. Otra semilla da otra versión del mismo nivel; otro esqueleto da otro nivel.

### Huecos que se ven ya

- **La guardia no es una runa.** Hoy ninguna plantilla declara que la necesita: `guardia_del_cofre` pide `fuego+flecha`. Para que el tramo «guardia: enseña, practica, examen» se rellene solo, las plantillas de guardia tienen que llevar `; papel … guardia`, y `lugar_sala_cara` tiene que llevar `; da guardia`.
- **Segundos por sala.** Para cubrir los segundos de un tramo, el generador necesita una estimación de cuánto dura cada plantilla. De partida se sacan de su tamaño y del tipo de sala; después se afinan con el medidor de mapas.
