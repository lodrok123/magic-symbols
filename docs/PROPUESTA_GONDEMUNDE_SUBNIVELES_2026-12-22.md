# Gondemunde: los subniveles (22/12/2026)

Pedido de Pablo: salas pequeñas con recompensa rápida en las zonas abiertas, y dos zonas grandes, la **Prisión Moura** y la **Torre de Hedra**. Los puzles son mecanismos y lugares olvidados que el tiempo ha dejado inservibles. Los principales son de agua y cada uno usa una forma distinta. La tierra se gana en la torre.

Está montado en la rama `claude/gondemunde-subniveles`. Se juega con `tools\probar_gondemunde.cmd`.

## La idea

Gondemunde se quedó sin agua y todo lo que movía el agua se paró. **Nada está cerrado con llave: está seco, tapiado, atascado o desmontado.** La jugadora no resuelve cerraduras, repara un sitio. Cada arreglo cambia algo que se ve: el pozo del claustro sube, las tablas flotan, la hiedra reverdece.

Reglas que siguen todas las salas:

1. Se ve qué era el mecanismo y por qué no va.
2. Lo que abre la reja está unido a ella por un canal, una cuerda o un peso.
3. Hay más de una manera, con ideas distintas. Las excepciones se dicen abajo.
4. Ningún camino obligatorio pide un glifo que se pueda haber dejado atrás (rebote, suelo y buscar salen de cofres).

## Cómo se une a Gondemunde

```
barrio ── 8 puertas (E) ──► casas ──► vuelve a la misma puerta
corredor ─► quinta celda ── trampilla (E) ──► PRISIÓN MOURA ──► aljibe ──► claustro, con el pozo ya lleno
pozo + antorchas + molino ──► puerta de la TORRE DE HEDRA ──► cima (sello de tierra) ── grúa ──► calle ──► umbral
```

- Se llega con agua: se gana en Monte Sumicio, tras el Canouro (Pablo, 22/12). Por eso el molino, junto a la entrada, se puede hacer nada más llegar, y las tres obras van en cualquier orden.
- La quinta celda ya no da el agua: es la bajada a la prisión. No tiene cofre hasta que se decida el reparto de recompensas de la demo.
- Devolver el agua a la prisión **es** la obra del pozo. Antes esa obra era echar agua a un cubo en el claustro.
- Los braseros encendidos del corredor se recuerdan al entrar y salir de un subnivel.

## Las casas del barrio: una idea y un cofre

| Casa | Qué le pasa | Maneras de abrirla | Cofre |
|---|---|---|---|
| El horno comunal | atrancado: falta la manivela | quemar el cabo del contrapeso · empujar la piedra a la losa | 35 de oro y poción |
| La bodega hundida | sellada por el derrumbe | barril al muro y prenderlo · calentar la piedra y echarle agua | 40 de oro y tónico de tinta |
| El lavadoiro | la trampilla entre sus dos pilas quedó atada | quemar la soga, que reparte el agua, y añadir la que falta · llenar solo la pila vacía | 35 de oro y poción |
| El lagar | seco: ya nadie pisa la uva | romper las tres tinajas que quedaron llenas · echar agua propia · un poco de cada cosa | 45 de oro y poción |
| La casa del barquero | la barca quedó varada en el fondo, con el arcón encima | mojar la pila y que el caño llene · un haz de agua sostenido · varios muros de agua | 40 de oro y poción |
| La forja | la pila rajada pierde el agua y la reja cae a los cinco segundos | mojarla, pasar entre dos golpes del martinete y llegar a tiempo | 45 de oro y tónico de tinta |
| La carbonera | nadie la apagó: la pasarela arde y una brasa la vuelve a prender; el calor tiene la reja hinchada | apagar la brasa y luego la pasarela · apagar la pasarela, correr y apagar la brasa desde el otro lado | 40 de oro y poción |
| La casa del aljibero | el vaso de medir quedó vacío y la reja pide la medida justa | cuatro golpes pequeños de agua · pasarse y bajar con la losa del desagüe | 45 de oro y poción |

Las cuatro últimas son las casas de los lados (Pablo, 22/12: «añade al resto de casas vacías salas con puzles de temática agua»). Se llega por dos pasos abiertos en el murete de cada lado. El barquero y la forja usan puzles ya aceptados (`cofre_balsa`, `hz_foso_cofre`, `cb_reja_que_se_seca`). La carbonera y el aljibero salen de las láminas de agua 5 y 8 de Pablo, sin veredicto todavía.

El horno, la bodega y el lagar se pueden abrir solo con fuego. El lavadoiro necesita agua. El horno es la única sin agua: es la casa del fuego.

## La Prisión Moura: tres ramales hacia un aljibe

Los tres ramales que llenaban el aljibe están cortados. Cada uno llena un tercio y se hacen en cualquier orden. El aljibe tiene tres marcas con flotador, una por ramal: el agua sube hasta la siguiente y su remate se enciende. Con la tercera, las tablas quedan a ras, un surco lleva el agua a la reja, se cruza y se sale al claustro.

| Ramal | Sala | Qué le pasa | Forma de agua | Otra manera |
|---|---|---|---|---|
| Norte | Las tres pilas de la guardia | agrietadas: se secan en 1,5 s | **muro** de tres casillas | un haz desde el costado |
| Norte | La cañería enterrada | toma tras barrotes soldados | **pulso** por debajo | barril al tabique y regar la pila |
| Oeste | El paso inundado | taparon el desagüe: hay agua de más para vadear y de menos para que floten las tablas | **llenar** hasta que floten (haz o muro) | **vaciar** volando el tapiado con el barril |
| Oeste | La acequia tapiada | la taparon con las celdas | **rebote** por la pared rota | quemar a la vez las raíces del paso |
| Este | El último guardia | goblin que arde desde el incendio | **suelo**: trampa de vapor | apagarlo con una flecha y pelear |
| Este | Las bocas de fuego | lo único que aún funciona | **flecha** para apagarlas 8 s y cruzar | tapar una con la piedra |

## La Torre de Hedra: el depósito de la ciudadela, en cinco plantas

| Planta | Qué le pasa | Cómo se sube |
|---|---|---|
| 1 · El pozo de la escalera | la escalera flotaba y el pozo está seco | llenar el pozo por el embudo: las tablas suben |
| 2 · El tapón de cal | la cal cegó la puerta | calentarla y enfriarla: con el caño tapado, con agua propia o con el cántaro |
| 3 · Las dos tomas | se abrían entre dos personas | ponerse a un lado y atravesar las dos con un **haz**, o un muro ancho |
| 4 · La hiedra de la escalera | la escalera cayó y la hiedra está seca | regar las raíces (**toque**, flecha o cántaro): la hiedra tiende el paso |
| 5 · La cima | la grúa de los constructores, al otro lado de un hueco | **aquí se gana la tierra**; con ella se tiende la pasarela a la grúa y a un cofre épico |

La cima es a cielo abierto, con luz de atardecer: es el único sitio con sol de los tres.

## Lo que conviene mirar al jugar

- **El pozo de la escalera** tiene una sola idea (agua al embudo), pero vale casi cualquier forma de agua. Lo dejé sencillo porque presenta la torre.
- **La cima**: quien no cogió el glifo «suelo» en el Bosque 03 consigue la tierra, pero no cruza a la grúa ni al cofre épico; baja por la escalera.
- **Las tres pilas**: el muro pide tres huecos de glifo. En la ruta se llega con tres (el del elemental de la cueva); si no, vale el haz de lado.
- Los números fáciles de tocar: 1,5 s de las pilas, 8 s de las bocas de fuego, y las marcas del lavadoiro y del aljibe.

## Cambios tras el playtest de Pablo (22/12)

- **Se podía saltar salas:** junto a cada reja quedaba medio metro libre a cada lado, y en algunas salas una repisa entre el muro y el agua. Ahora el muro llega hasta la reja y las repisas tienen pilastra. `prueba_gondemunde_cierres.gd` inunda cada sala con el cuerpo de la jugadora y da 0 huecos en las quince.
- **Lavadoiro:** rehecho. El segundo estanque se llena, sin embudo, y la reja la abren dos sensores de nivel.
- **Lagar:** rehecho. La cuerda que unía la cuba con la reja pasaba por encima de la pantalla y no se veía la relación. Ahora es una pila seca con su marca, tres tinajas llenas en el borde y un surco hasta la reja, todo a la vista. Sin manchas de tierra en el suelo de los tres niveles.
- **Sensor de nivel nuevo:** pilar con marca de bronce y flotador de madera que sube con el agua.
- **Balanza descartada.** Su sitio lo ocupa «El paso inundado», sin validar todavía.
- **Más salas:** seis láminas en `docs/conceptos/gondemunde_salas2`. No hay nada montado.

La tabla de abajo es anterior a estos cambios: no vale para el lagar, el lavadoiro ni la balanza.

## Reparto de formas, medido

Criterio de Pablo (22/12): varias soluciones sin forzar ninguna, y ninguna forma que lo resuelva todo. Sobre estas salas: «No es necesario rehacer la sala puedes probar a cambiar el punto de contacto por ejemplo con un reactivo que necesite un contacto mas extendido para haz por ejemplo».

Tres salas han cambiado de reactivo. El plano es el mismo, salvo el paso de servicio de la acequia, que ahora mide dos casillas:

- **Lagar:** la cuba tiene las duelas abiertas y pierde agua siempre: llena, se vacía en 3,5 s. Cuenta el ritmo, no la forma: vale el haz sostenido, o dos golpes de agua casi seguidos desde páginas distintas. La piedra también vale.
- **Tres pilas:** están agrietadas y guardan el agua 1,5 s, en vez de 8. Hay que mojarlas casi a la vez: muro ancho, o haz desde el costado.
- **Acequia:** la verja con su cabo es ahora un paso de dos raíces que rebrotan si no arden juntas: muro de fuego. El agua entra también con rebote, con buscar o con el haz por la pared rota.

Qué abre cada sala **lanzando un solo hechizo, repetido** (`matriz_dominio_puzles.gd`, de la rama `playtest/demo-01`, 22/12):

| Sala | Toque | Flecha | Haz | Muro | Flecha+pulso | Flecha+rebote | Flecha+buscar |
|---|---|---|---|---|---|---|---|
| Horno | fuego | fuego | fuego | – | fuego | fuego | – |
| Bodega | – | – | – | – | – | – | – |
| Lagar, antes | – | agua | agua | – | agua | agua | agua |
| **Lagar, ahora** | – | – | agua | – | – | agua | – |
| Tres pilas, antes | agua | agua | agua | agua | agua | agua | agua |
| **Tres pilas, ahora** | agua | – | agua | agua | – | – | – |
| Balanza | – | – | agua (1,75 a 2 s) | – | – | – | – |
| Acequia, antes | – | – | agua | – | – | agua | agua |
| **Acequia, ahora** | – | – | agua | – | – | agua | agua |
| Último guardia | fuego | fuego | fuego | – | fuego | fuego agua | agua |
| Bocas de fuego | agua | agua | agua | agua | agua | agua | agua |
| Pozo | agua | agua | agua | agua | agua | agua | agua |
| Tapón de cal | – | – | fuego | – | fuego | – | – |
| Dos tomas | agua | – | agua | agua | – | – | – |
| Hiedra | agua | agua | agua | agua | agua | agua | agua |

Lectura:

- La flecha sola abría 7 de las 12 salas medidas y ahora abre 5. Contando fuego y agua por turnos, pasa de 11 a 8 de las 14 (bodega, cal y lavadoiro caen así).
- **El haz domina más que la flecha:** abre 11 de las 12, igual que antes del cambio. El siguiente paso no puede ser poner más contactos de haz.
- Las pilas de agua aceptan casi cualquier contacto de agua; por eso el pozo, las bocas de fuego y la hiedra salen con todo.

Límites: no mide empujar ni llevar cosas, ni dos hechizos distintos o de dos páginas seguidas. Por eso no salen en el lagar la piedra ni los dos golpes seguidos (dos flechas a medio segundo, probadas aparte). Su flecha+rebote sale tras 23 lanzamientos: es casualidad más que solución. Por eso la bodega sale vacía. La balanza pide medir el haz: sale sosteniéndolo 1,75 o 2 s, y no con 1,5, 2,25 ni 2,5 s. El lavadoiro y la cañería no se pueden medir con ella. El toque abre las tres pilas repitiéndolo deprisa; no sé si una persona llega a ese ritmo.

## Dónde está cada cosa

- `herramientas/montar_gondemunde.py`: la única fuente de las quince salas y los tres niveles (planos, piezas, pruebas y vestido). Los mapas `Gond*.txt` no se editan a mano.
- `herramientas/prueba_gondemunde_salas.gd`: prueba las soluciones y los casos que no deben funcionar, en su nivel.
- `herramientas/prueba_ruinas01_recorrido.gd`: Gondemunde entera a pie, viajando entre los niveles.
- `docs/conceptos/gondemunde_subniveles/`: la tanda del laboratorio, con plano y fotos de cada sala.
