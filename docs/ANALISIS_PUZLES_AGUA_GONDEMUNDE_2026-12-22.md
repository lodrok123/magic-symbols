# Puzles de agua para Gondemunde y Ruinas 02: qué pulir

22/12/2026. Pablo (chat): «analiza si podemos pulir más los puzzles para agua ya que los vamos a necesitar para goundemounde y ruinas 02». Es un análisis: no hay nada montado ni cambiado en el juego.

## En corto

1. **Hay margen, y está en lo que recibe el agua.** El juego ya sabe cuánta agua echa cada hechizo, pero la pila de agua, que es la pieza más usada, solo pregunta si se ha mojado. Por eso todos los hechizos valen igual.
2. **Propongo cuatro receptores de agua** que ya existen o casi: el vaso con marca, la pila rajada, el cauce ancho y la ladera. Cada uno pide un gesto distinto.
3. **Gondemunde necesita poco:** retocar cuatro salas. Las demás ya se distinguen o piden dos cosas.
4. **Ruinas 02 puede ser el sitio donde el agua baja:** un acueducto en terrazas. Junta el agua con las rampas y los pesos, y no repite Gondemunde, que va de llenar.
5. **Falta un trozo de sistema:** hoy el agua no baja de una terraza a otra.

## Lo que he medido

### Cuánta agua echa cada hechizo

Calculado con las fórmulas del juego. Una casilla con medio nivel de agua son unos 2,6 u³.

| Hechizo de agua | Agua | Tinta |
|---|---|---|
| Toque | 0,4 u³ | 8 |
| Flecha | 0,4 u³ | 10 |
| Flecha con rebote | 0,4 u³ | 22 |
| Haz, sin sostener | 2,4 u³ | 8 |
| Haz sostenido | 4 u³ más por segundo | según dure |
| Muro de una línea | 2,4 u³ | 8 |
| Muro de tres líneas | 4,4 u³ | 18 |

La flecha moja y el haz llena: seis veces más agua por menos tinta. Una pila no lo nota.

### Qué puzle se abre repitiendo un solo hechizo de agua

Con la herramienta de la otra sesión (`matriz_dominio_puzles.gd`), sobre plantillas de la rama principal:

| Puzle | Qué recibe el agua | Toque | Flecha | Haz | Muro (1 línea) | Muro (3 líneas) |
|---|---|---|---|---|---|---|
| La pila (`riega_pulsador`) | pila | sí | sí | sí | sí | sí |
| La reja que se seca | pila, 5 s | sí | sí | sí | sí | sí |
| Dos riegos | dos pilas a la vez, 0,35 s | sí, con prisa | no | sí | no | sí |
| Los aljibes gemelos | dos vasos con marca | no | no | sí, 28 tiros | sí, 5 tiros | sí, 3 tiros |
| El cubo rajado | cubo que llena un pozo | no | no | no, sin sostener | sí, 3 tiros | sí, 3 tiros |
| El cubo del contrapeso | cubo de haz sostenido | no | no | no, sin sostener | no | no |
| La balanza justa | peso exacto | no | no | no, sin sostener | no | no |

- **La pila se abre con todo.** El vaso, el cubo y la balanza distinguen: la flecha y el toque no llegan; el muro llena los vasos en pocos tiros, y el cubo del contrapeso y la balanza piden el haz sostenido.
- **Mojar dos sitios a la vez** también distingue, sin inventar nada: la flecha no llega; el haz y el muro de tres líneas, sí.
- En Gondemunde, la sesión que lo monta ha medido lo mismo: el haz abre 10 de 12 salas y la flecha, 5 (contando fuego y agua). Al quitar la flecha, la forma dominante pasa a ser el haz.

Límites de la medida: no prueba a combinar dos hechizos, ni a empujar o llevar cosas, ni cuenta el daño del camino. Sostiene el haz 1,5 s, así que el cubo y la balanza, que piden unos 2 s, salen como «no».

### Lo que hay en el catálogo

De las plantillas que piden agua hay 16 aceptadas, 9 con ajustes, 82 sin validar y 2 rechazadas. En 34 plantillas, lo único que hace el agua es mojar una pila.

## Los cuatro receptores

| Receptor | Qué pide | Forma que sale natural | Estado |
|---|---|---|---|
| **Vaso con marca** (`cuenca` + `nivel`, o cubo con `chorro`) | cantidad | haz sostenido; o muchos toques, o tierra que sube el agua | existe |
| **Pila rajada** (guarda el agua 1–2 s, y se ve perderla) | a la vez | muro ancho, o dos hechizos bien medidos | existe (`rearme`); falta que se vea la grieta y el goteo |
| **Cauce ancho** (varias casillas que deben estar mojadas juntas: un bancal, una rueda de palas anchas) | extensión | muro; muro que avanza | falta: unas piezas `pulsador` unidas por `logica` lo imitan |
| **Ladera** (el agua que echas arriba baja sola) | sitio | la que llegue arriba: flecha, rebote o posición | falta, ver «El agua y los desniveles» |

La pila de siempre se queda para presentar el agua: una vez, la primera sala.

Regla para no caer en «solo acepta X»: el receptor pide una **cantidad, un ancho, un tiempo o un sitio**, nunca una forma. Si alguien lo cumple de otra manera, vale.

## Gondemunde, sala por sala

Lo lleva la sesión «Subniveles de Goundemounde»; esto es una propuesta para ella. No he tocado su copia.

| Sala | Hoy | Propuesta |
|---|---|---|
| **El pozo de la escalera** (torre 1) | se abre con todo, y es la única con una sola idea | Dejar el embudo, que presenta la torre, y darle una segunda vía sin hechizo: apartar la piedra que tapa la toma del caño |
| **La hiedra** (torre 4) | se abre con todo | Raíces en **tres casillas** de bancal, que hay que mojar juntas; o romper encima el cántaro |
| **La acequia** (prisión) | haz por la pared rota, o rebote | Mover la pila a un rincón que no se alcance en línea recta desde la pared rota. Quedan rebote, buscar o quemar las raíces |
| **Las bocas de fuego** (prisión) | la herramienta la abre con todo, pero no cuenta las quemaduras del cruce | Jugarla antes de tocarla. Si sobra tiempo, bajar de 8 s a 4 s lo que tardan en volver a arder |
| Lagar, tres pilas, balanza, dos tomas | ya cambiadas o ya piden cantidad o ancho | dejarlas |
| Bodega, tapón de cal, horno, guardia, cañería | piden dos cosas distintas | dejarlas |

**La tolva** (de los cinco puzles de rampas, en PtCuestasRuinas) encaja en la bodega: la reja cuelga de un cubo seco y el barril baja rodando al muro. El cubo se llena con tres hechizos de agua o con el haz sostenido, y hay una segunda vía sin pólvora.

## Ruinas 02: el agua que baja

Gondemunde se quedó seco y hay que **llenarlo**. Para Ruinas 02 propongo lo contrario: un acueducto en terrazas roto, donde el agua no falta, pero **se pierde por el camino**. Acaba en agua estancada, que es la entrada al pantano.

Hay una tarjeta abierta para proponer su identidad; esta es una candidata, no una decisión.

| Puzle | Qué se ve | Maneras de resolverlo | Qué usa |
|---|---|---|---|
| **1. El caño que cae** | Un canal roto en la terraza vierte por el ramal equivocado. En el otro cuelga el cubo del contrapeso, vacío | Tapar el ramal roto con un muro de tierra: el agua llega al cubo · llenar el cubo con el haz desde abajo | canal alto + cubo |
| **2. El barril en la corriente** | Un barril en lo alto de una rampa, junto a un canal que pasa por el muro agrietado | Soltarlo rampa abajo para que caiga al canal y la corriente lo lleve · cortar el agua y llevarlo por el cauce seco | rampa + barril que flota (**nuevo**) |
| **3. La rueda perezosa** | Tres salidas de agua y una rueda abajo que gira demasiado despacio | Tapar dos salidas con tierra o con piedras: toda el agua va a la rueda · empujar la rueda con agua lanzada | caudal + pesos |
| **4. El estanque del vecino** | Dos vasos a distinta altura; la tabla para cruzar solo flota en uno | Pasar agua de uno a otro · subir el nivel echando tierra · vaciarlo y bajar andando | `tierra_sube_agua` (aceptado) |
| **5. El cuenco tras el muro** | Una pila detrás de un muro sin ventana | Posición: el agua nace al otro lado · subir a la terraza y echarla desde arriba · partir el muro con fuego y agua | glifo Posición, `lm_cuenco_tras_muro` |
| **6. La presa que no aguanta** | Un muro de tierra corta el agua, pero se deshace a los 14 s | Permanencia: el muro se queda · una piedra pesada detrás · darse prisa | glifo Permanencia, `retener_cuenca` |

Los dos glifos que se ganan aquí tienen su sitio (5 y 6), y siempre hay otra manera de pasar.

## El agua y los desniveles

- **Una terraza es una pared para el agua.** La retiene, pero no la deja subir ni bajar. Las rampas cuentan como suelo llano.
- Lo único que cae de alto es el canal elevado de la Cueva (`manantial … terraza=`), con su cascada. Funciona, pero lleva el aspecto de la cueva y no se une a las terrazas nuevas.
- **Lo que haría falta** para los puzles 1 a 3:
  1. Que el canal de ruinas pueda ir sobre una terraza `; desnivel` y verter en la casilla de abajo.
  2. Que un cubo bajo el chorro se llene. El cubo ya sabe recibir agua por partes.
  3. Que un barril en el agua flote y siga la corriente, como ya hace la balsa.
  4. Que una piedra empujada corte el agua. Hoy solo la cortan la tierra y las compuertas.
- **No propongo** que el agua corra por cualquier terraza y rampa. Obliga a rehacer la simulación y no hace falta para estos puzles.

## Lo que no conviene hacer

- Más pilas que solo hay que mojar. Ya hay 34 plantillas así.
- Más contactos de haz. En Gondemunde ya es la forma que más abre.
- Volver a dejar nadar. Se quitó porque trivializaba los puzles.
- Puentes de tierra sobre el agua. La tierra se hunde: es una regla decidida.
- Validar las 82 pendientes una a una. Unas cuantas repiten la misma idea; mejor quedarse con las que tengan un receptor distinto y archivar el resto.

## Orden que propongo

| Paso | Qué | Tamaño |
|---|---|---|
| 1 | Las cuatro salas de Gondemunde (pozo, bocas, hiedra, acequia) | pequeño: plantillas |
| 2 | Que se vea la pila rajada: grieta, goteo y nivel que baja | pequeño |
| 3 | Canal de ruinas sobre terraza que vierte, y cubo que se llena debajo | mediano |
| 4 | Barril que flota y va con la corriente; piedra que corta el agua | mediano |
| 5 | Láminas de los seis puzles de Ruinas 02 en el laboratorio de conceptos | pequeño |
| 6 | Montar los que Pablo acepte, en un nivel de prueba | mediano |

Los pasos 1 y 2 sirven ya para la entrega de Gondemunde. Del 3 en adelante depende de que guste la idea de Ruinas 02.

## Sin comprobar

- Las propuestas de Gondemunde y los seis puzles de Ruinas 02 están pensados sobre el código y las plantillas; ninguno se ha montado.
- El tiempo de llenado de un vaso con toques o flechas es una cuenta, no una medida.
- La herramienta de medida se ha usado desde una copia temporal; vive en la rama `playtest/demo-01`.
- La medición se cortó antes de acabar: `gm_molino` y `gm_calabozo_inundado` quedaron sin medir.
- Seis plantillas fallan su propia prueba desde el 7/12 (MS-488). Habría que arreglarlas antes de reutilizarlas; solo una, `rg_pila_esquina`, trata de mojar una pila.
