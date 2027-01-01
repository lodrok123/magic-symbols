# Gondemunde: los subniveles (22/12/2026)

> Puesto al día el 27/12/2026 contra el código y DECISIONES_VIGENTES.

Pedido de Pablo: salas pequeñas con recompensa rápida en las zonas abiertas, y dos zonas grandes, la **Prisión Moura** y la **Torre de Hedra**. Los puzles son mecanismos y lugares olvidados que el tiempo ha dejado inservibles. Los principales son de agua y cada uno usa una forma distinta. La tierra se gana en la torre.

Está montado y en la ruta. Se juega con `tools\probar_gondemunde.cmd`.

## La idea

Gondemunde se quedó sin agua y todo lo que movía el agua se paró. **Nada está cerrado con llave: está seco, tapiado, atascado o desmontado.** La jugadora no resuelve cerraduras, repara un sitio. Cada arreglo cambia algo que se ve: el pozo del claustro sube, las tablas flotan, la hiedra reverdece.

Reglas que siguen todas las salas:

1. Se ve qué era el mecanismo y por qué no va.
2. Lo que abre la reja está unido a ella por un canal, una cuerda o un peso.
3. Hay más de una manera, con ideas distintas. Las excepciones se dicen abajo.
4. Ningún camino obligatorio pide un glifo que se pueda haber dejado atrás (rebote, suelo y buscar salen de cofres).

Criterio de Pablo (22/12): varias soluciones sin forzar ninguna, y ninguna forma que lo resuelva todo. Para lograrlo, en vez de rehacer una sala se puede cambiar el punto de contacto, con un reactivo que pida un contacto más extendido o sostenido.

## Cómo se une a Gondemunde

```
barrio ── 8 puertas (E) ──► casas ──► vuelve a la misma puerta
corredor ─► quinta celda ── trampilla (E) ──► PRISIÓN MOURA ──► aljibe ──► claustro, con el pozo ya lleno
pozo + antorchas + molino ──► puerta de la TORRE DE HEDRA ──► cima (sello de tierra) ── grúa ──► calle ──► umbral
```

- Se llega con agua: se gana en Monte Sumicio, tras el Canouro (Pablo, 22/12). Por eso el molino, junto a la entrada, se puede hacer nada más llegar, y las tres obras van en cualquier orden.
- La quinta celda es la bajada a la prisión. No tiene cofre hasta que se decida el reparto de recompensas de la demo.
- Devolver el agua a la prisión **es** la obra del pozo.
- Los braseros encendidos del corredor se recuerdan al entrar y salir de un subnivel.
- En esta build, cruzar el umbral del patio es el final de la demo.

## Las casas del barrio: una idea y un cofre

| Casa | Qué le pasa | Maneras de abrirla | Cofre |
|---|---|---|---|
| El horno comunal | atrancado: falta la manivela | quemar el cabo del contrapeso · empujar la piedra a la losa | 35 de oro y poción |
| La bodega hundida | sellada por el derrumbe | barril al muro y prenderlo · calentar la piedra y echarle agua | 40 de oro y tónico de tinta |
| El lavadoiro | la trampilla entre sus dos pilas quedó atada | quemar la soga, que reparte el agua, y añadir la que falta · llenar solo la pila vacía | 35 de oro y poción |
| El lagar | seco: ya nadie pisa la uva | volcar las dos cubas llenas del borde · echar agua propia · un poco de cada cosa | 45 de oro y poción |
| La casa del barquero | la barca quedó varada en el fondo, con el arcón encima | mojar la pila y que el caño llene · un haz de agua sostenido · varios muros de agua | 40 de oro y poción |
| La forja | la pila rajada pierde el agua y la reja cae a los cinco segundos | mojarla, pasar entre dos golpes del martinete y llegar a tiempo | 45 de oro y tónico de tinta |
| La carbonera | nadie la apagó: la pasarela arde y una brasa la vuelve a prender; el calor tiene la reja hinchada | apagar la brasa y luego la pasarela · apagar la pasarela, correr y apagar la brasa desde el otro lado | 40 de oro y poción |
| La casa del aljibero | el cubo que levantaba la reja con su peso quedó vacío y colgando | llenar el cubo con un haz sostenido · llenarlo con cuatro golpes sueltos | 45 de oro y poción |

Las cuatro últimas son las casas de los lados (Pablo, 22/12: «añade al resto de casas vacías salas con puzles de temática agua»). Se llega por dos pasos abiertos en el murete de cada lado. El barquero, la forja y el aljibero usan puzles ya aceptados (`cofre_balsa`, `hz_foso_cofre`, `cb_reja_que_se_seca`, `hz_cubo_contrapeso`). La carbonera está sin validar.

El horno, la bodega y el lagar no obligan a echar agua propia; el horno es la casa del fuego.

## La Prisión Moura: tres ramales hacia un aljibe

Los tres ramales que llenaban el aljibe están cortados. Cada uno llena un tercio y se hacen en cualquier orden. El aljibe tiene tres marcas con flotador, una por ramal: el agua sube hasta la siguiente y su remate se enciende. Con la tercera, las tablas quedan a ras, un surco lleva el agua a la reja, se cruza y se sale al claustro. Al poner cada ramal se abre además su atajo de vuelta al aljibe.

| Ramal | Sala | Qué le pasa | Forma de agua | Otra manera |
|---|---|---|---|---|
| Norte | Las tres pilas de la guardia | agrietadas: se secan en 1,5 s | **muro** de tres casillas | un haz desde el costado |
| Norte | La cañería enterrada | toma tras barrotes soldados | **pulso** por debajo | barril al tabique y regar la pila |
| Oeste | El paso inundado | taparon el desagüe: hay agua de más para vadear y de menos para que floten las tablas | **llenar** hasta que floten (haz o muro) | **vaciar** volando el tapiado con el barril |
| Oeste | La acequia tapiada | la taparon con las celdas | **rebote** por la pared rota | quemar a la vez las raíces del paso |
| Este | El último guardia | goblin que arde desde el incendio, y un limo de fuego salido de sus brasas | **suelo**: trampa de vapor | apagarlo con una flecha y pelear |
| Este | Las bocas de fuego | lo único que aún funciona | **flecha** para apagarlas 8 s y cruzar | tapar una con la piedra |

Aparte (25/12, sin jugar), **Las cocinas**, al sur de la galería: las brasas siguen encendidas y un limo de fuego las aviva; se apagan a franjas con haz o muro de agua, o casilla a casilla.

En la nave del aljibe hay una pelea con dos guerreros y un arquero; se puede huir de ella.

## La Torre de Hedra: el depósito de la ciudadela

Siete salas, de abajo arriba:

| Sala | Qué le pasa | Cómo se sube |
|---|---|---|
| 1 · El pozo de la escalera | la escalera flotaba y el pozo está seco | llenar el pozo por el embudo: las tablas suben |
| 2 · El tapón de cal | la cal cegó la puerta | calentarla y enfriarla: con el caño tapado, con agua propia o con el cántaro |
| 3 · La cámara de la caldera (25/12, sin jugar) | la rueda de vapor que subía la reja está parada | agua en la caldera y fuego en el horno · mojar el suelo junto a la rueda y echarle fuego |
| 4 · Las dos tomas | se abrían entre dos personas | ponerse a un lado y atravesar las dos con un **haz**, o un muro ancho |
| 5 · La pasarela de raíces (25/12, sin jugar) | raíces secas tapan la puerta, al otro lado de unas tablas que arden | mojar las tablas y quemar las raíces · quemar las raíces y apagar las tablas antes de que caigan |
| 6 · La hiedra de la escalera | la escalera cayó y la hiedra está seca | regar las raíces (**toque**, flecha o cántaro): la hiedra tiende el paso |
| 7 · La cima | la grúa de los constructores, al otro lado de un hueco | **aquí se gana la tierra**; con ella se tiende la pasarela a la grúa y a un cofre épico |

La cima es a cielo abierto, con luz de atardecer.

## Lo que conviene mirar al jugar

- **El pozo de la escalera** tiene una sola idea (agua al embudo), pero vale casi cualquier forma de agua. Se dejó sencillo porque presenta la torre.
- **La cima**: quien no cogió el glifo «suelo» en el Bosque 03 consigue la tierra, pero no cruza a la grúa ni al cofre épico; baja por la escalera.
- **Las tres pilas**: el muro pide tres huecos de glifo. En la ruta se llega con tres (desde el Bosque 01); si no, vale el haz de lado.
- Los números fáciles de tocar: 1,5 s de las pilas, 8 s de las bocas de fuego, y las marcas del lavadoiro y del aljibe.

## Dónde está cada cosa

- `herramientas/montar_gondemunde.py`: la fuente de las salas (8 casas, 7 de la prisión, 7 de la torre) y de sus tres niveles (planos, piezas, pruebas y vestido). Los mapas `Gond*.txt` no se editan a mano.
- `herramientas/prueba_gondemunde_salas.gd`: prueba las soluciones y los casos que no deben funcionar, en su nivel.
- `herramientas/prueba_gondemunde_cierres.gd`: comprueba que ninguna sala se pueda cruzar sin resolverla.
- `herramientas/prueba_ruinas01_recorrido.gd`: Gondemunde entera a pie, viajando entre los niveles.
- `herramientas/matriz_dominio_puzles.gd`: qué abre cada sala lanzando un solo hechizo repetido.
- `docs/conceptos/gondemunde_subniveles/`: la tanda del laboratorio, con plano y fotos de cada sala.
