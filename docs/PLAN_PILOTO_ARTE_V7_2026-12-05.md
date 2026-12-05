# Plan de trabajo · Piloto de arte V7 (bosque)

5 de diciembre de 2026. Plan para una V7 que sea un salto claro sobre la [V6](PILOTO_ARTE_V6_2026-12-05.md), midiéndola contra el tablero de referencias (`C:\Users\pablo\Documents\magic-symbols\referencias_arte\tablero_referencias.html`, sección Bosque y parte de Ruinas). Es un plan: no hay nada implementado.

## Resumen

La V6 tiene buena base técnica (relieve continuo, orilla suave, piezas propias, agua protegida), pero frente a las referencias falla en lo que más pesa: **luz y valor**, **color** y **formas grandes**. Las versiones V4 a V6 mejoraron piezas y terreno y, por el camino, se perdió la tarde dorada de la V3: hoy la escena es un verde medio uniforme con piedra gris azulada.

El orden propuesto es el contrario al de las últimas versiones. Primero un **rincón patrón** (el puente con el roble) llevado al nivel de las referencias en luz, paleta y formas; solo cuando ese rincón convenza se extiende al resto del mapa. Así no se vuelve a repartir detalle fino sobre una base que no funciona.

## Qué piden las referencias y dónde está la V6

Lo que el tablero pide mirar: luz como cebo, ver antes de llegar, hitos con silueta, color reservado; y para el bosque, «verdes variados, claros con luz cálida y sombra fría, árboles con silueta propia».

| Principio | Referencia que mejor lo enseña | V6 hoy | Distancia |
|---|---|---|---|
| Valor: masas oscuras y charcos de luz | Tiny Glade vista alta, Hob, Ori claro dorado | Todo en valor medio; las sombras apenas oscurecen y no tienen color | Muy grande |
| Luz cálida, sombra fría | Trine 4 luz dorada, Tiny Glade muros de tarde | Luz casi neutra; se perdieron sol bajo, bruma cálida y rayos de la V3 | Muy grande |
| Verdes variados | Ni no Kuni, Hob, Kena camino | Un verde de hierba y otro de copa, muy cercanos | Grande |
| Piedra clara o cálida, nunca gris neutro | Tiny Glade, RiME, Hob puentes | Gris azulado oscuro; losas del sendero casi negras | Grande |
| Árboles con silueta propia | Hob copas redondas, Trine 4 árbol hito | Copas de tarjetas por encima de la cámara: se ven troncos y manchas | Grande |
| Suelo que se lee y está vivo | Tiny Glade (hierba, flores en masa, sombra de árbol) | Plano pintado con briznas sueltas; las flores no forman masa | Grande |
| Forma antes que detalle | RiME arco, Tiny Glade muros | Sillares con bisel pequeño y trama fina repetida | Media |
| Ruina tragada por la vegetación | Kena ruina, Tiny Glade | Musgo en manchas; nada trepa ni cuelga | Media |
| Luz como cebo | Ori, Trine 4, Kena plaza circular | Solo el cian del altar, que no se ve hasta llegar | Media |
| Ver antes de llegar / hitos | Trine 4, Tunic | La piedra fita no se ve desde abajo; no hay recompensa a la vista | Media |
| Color reservado a lo mágico | Ori, Trine | El cian del altar funciona; no se repite en el recorrido | Pequeña |

Coste de partida: la V6 mide 17,6–19,8 ms de mediana a 1080p en la 3070 (no llega a 60 fps). La V7 no puede sumar encima sin recortar antes.

## Objetivo y criterios de aceptación

Una captura de la V7 desde la cámara A4 puesta junto a la vista alta de Tiny Glade y la de Hob debe leerse como de la misma familia. Para no depender solo del ojo, cada entrega se mide:

- **Valor:** en las vistas de control, el 10 % más oscuro y el 10 % más claro de la imagen separados al menos el doble que en V6; entre el 30 % y el 45 % de la pantalla en sombra.
- **Color:** al menos cinco familias de verde distinguibles en la panorámica; la piedra al sol con tono cálido (rojo ≥ azul); un solo color reservado a lo mágico.
- **Composición:** desde la entrada se ve un hito iluminado del siguiente tramo; desde el puente, la piedra fita de la terraza.
- **Lectura de juego:** la jugadora, los goblins y los estados del suelo se distinguen en todas las vistas de control (misma herramienta que V6).
- **Agua:** mismo contrato que hasta ahora (menos de 8 de 255 por canal sin sombras).
- **Coste:** mediana ≤ 16,6 ms a 1080p en la 3070 en las siete vistas.

Los umbrales numéricos se fijan en el bloque 0, midiendo V6 y las referencias con la misma herramienta.

## Bloques de trabajo

### Bloque 0 · Preparación y línea base

1. Escena `PilotoArteV7.tscn` que hereda de V6, mismo mapa y mismas vistas, para comparar V6 y V7 con cortinilla. Se monta sobre la carpeta `laboratorios/piloto_v7` que ya existe (decisión de Pablo, 5/12: «Absórbela en el plan»): se conservan el roble del puente, las aperturas de dosel de `composicion.gdshaderinc`, el relieve compuesto y los corros de una especie dominante; se escriben los cuatro shaders `v7_*` que le faltan para arrancar, y su luz y su paleta se rehacen en los bloques 1 y 2.
2. Lámina de objetivo: cuatro capturas del tablero elegidas para el bosque (Tiny Glade vista alta, Hob vista alta, Trine 4 luz dorada, Ori claro dorado) junto a las cuatro vistas de control de V6.
3. Herramienta de medida de imagen: histograma de valor, fracción en sombra, familias de tono, temperatura de la piedra. Se pasa a V6 y a las referencias y se fijan los umbrales.
4. Recorte de coste antes de añadir nada: descarte por distancia de la cubierta baja y la hierba, lotes más grandes, sombras solo de lo que las da con forma. Objetivo: V6 a ≤ 13 ms para tener margen.

### Bloque 1 · Luz y valor (el rincón patrón)

Se trabaja solo el tramo bifurcación → puente → pie de la escalera.

1. Recuperar la tarde de la V3 con más intención: sol bajo y cálido, sombra con color (azul violeta, no gris), y que las sombras de copa oscurezcan de verdad.
2. Charcos de luz compuestos: dónde entra el sol lo decide la colocación de las copas, no una máscara pintada. Tres claros: bifurcación, acceso al puente, pie de la escalera.
3. Oclusión de contacto en pies de árbol, roca y muro, para que nada flote.
4. Rayos de sol y motas, menos y mejor colocados: uno por claro, apuntando al siguiente hito.
5. Bruma de profundidad fría al fondo y cálida en los claros (planos fríos y cálidos, como Trine 4).

Punto de control con Pablo: tres capturas del rincón patrón frente a la lámina de objetivo, antes de tocar nada más.

### Bloque 2 · Paleta

1. Carta de color del bosque escrita y aplicada desde un solo sitio: cinco verdes (musgo frío de sombra, hierba de prado, helecho, copa clara al sol, copa ocre), tierra, piedra, corteza, acentos.
2. Piedra: granito dorado claro al sol y sombra violácea. Las losas del sendero dejan de ser manchas negras.
3. Un acento floral por zona, en masa: violeta en la entrada, blanco en la ribera, rosa en la terraza.
4. Color reservado: el verde azulado del altar solo en lo mágico, y repetido a pequeña escala a lo largo del camino (ver bloque 7).

### Bloque 3 · Suelo vivo

1. Hierba que cubre: el doble de densidad cerca de la cámara con briznas más anchas y cortas, coloreadas por el suelo que tienen debajo, de modo que el plano pintado deje de verse como tal.
2. Quitar el grano fino tipo tejido de la textura base (ya diagnosticado en V6) y dejar manchas de tamaño medio de tierra, musgo y hierba seca.
3. Flores y tréboles en masas de una especie, con huecos; lupinos y margaritas de Pure Nature como dominantes.
4. Sendero hundido un palmo con hombros de hierba que lo invaden; losas agrupadas en tramos de calzada, no en fila.

### Bloque 4 · Árboles con silueta

1. Tres o cuatro árboles propios en Blender por script: tronco con carácter y copa en volúmenes redondos (no tarjetas), pensados para verse desde arriba y de tres cuartos.
2. El roble del puente como árbol único del nivel: más grande, tronco retorcido, raíces que bajan a la orilla, copa clara al sol.
3. Árboles del fondo y del norte más bajos y escalonados para que desde A4 se vean copas completas, no solo troncos.
4. Sustituir el tramado de troncos y hojas cercanos por una regla de colocación (nada alto en el cono entre cámara y sendero) y dejar la ocultación solo para los casos que queden.

### Bloque 5 · Piedra y ruinas

1. Regenerar las piezas propias con formas grandes y limpias: menos bisel, caras amplias, alguna arista rota; sin trama fina repetida.
2. Vegetación encima: hiedra y musgo colgante en el muro de la terraza y los muros del castro, helechos que nacen de las juntas, raíces que abrazan sillares.
3. Santuario como plaza circular donde el suelo cuenta el lugar: enlosado concéntrico alrededor del altar, anillo de piedras menores, una sola piedra fita dominante.
4. Puente y estribos de la misma familia de piedra y a la misma escala de detalle.

### Bloque 6 · Sotobosque en masas

1. Cada grupo con una especie dominante, un acompañamiento bajo y espacio vacío alrededor; menos instancias sueltas.
2. Escala de cuento junto al agua: hojas grandes (Trine 2) en dos o tres puntos de la ribera.
3. Puntos de brillo dentro del verde: setas y flores que recogen luz en las zonas de sombra.

### Bloque 7 · Descubrimiento

1. Hito visible desde la entrada: la copa del roble del puente iluminada al fondo del sendero.
2. Desde el puente, la piedra fita recortada contra un claro de luz en lo alto de la escalera.
3. Recompensa a la vista tras un obstáculo: un cofre o un brillo al otro lado de la poza, que se ve antes de saber cómo llegar.
4. Rastro del color reservado: petroglifos pequeños que brillan apenas en la entrada, la bifurcación y el pie de la escalera, creciendo hacia el altar.

### Bloque 8 · Atmósfera y vida

Viento visible en hierba y copas, hojas que caen en los claros, mariposas o pájaros en dos puntos, polvo en los rayos. Todo subordinado a la lectura del combate (menos partículas con enemigos cerca, como ya hace la revisión de arte del bosque).

### Bloque 9 · Extender, validar y entregar

1. Llevar el rincón patrón al resto del mapa: entrada, poza, recodo, terraza, casa de castro, claro del brasero, bosque del norte.
2. Herramienta de capturas y contratos de V7 (la de V6 más las medidas de imagen), galería V6 frente a V7 y lámina frente a las referencias.
3. Medición de coste en las siete vistas y con combate.
4. Documento de la V7, diario y tarjetas del tablero («Para revisar» y «Para probar»).

## Orden y puntos de control

| Fase | Bloques | Qué ve Pablo al acabar |
|---|---|---|
| A | 0 | Lámina de objetivo, medidas de V6 y V6 más ligera |
| B | 1 y 2 en el rincón patrón | Tres capturas del puente frente a las referencias. **Aquí se decide si la dirección vale** |
| C | 3, 4 y 5 en el rincón patrón | El mismo rincón con suelo, roble y piedra nuevos |
| D | 6, 7 y 8 | El recorrido entrada → altar con hitos y cebos |
| E | 9 | V7 completa, galería, medidas y entrega |

Las fases A y B son las que deciden. Si en B el rincón no se acerca a las referencias, se corrige ahí y no se sigue.

## Riesgos

- **Lectura de juego.** Sombras más oscuras y más color compiten con la jugadora, los enemigos y los estados del suelo. Se comprueba en cada fase con las vistas de control y con el combate encendido.
- **Coste.** Hierba densa y árboles en volumen son caros. Por eso el recorte va antes (bloque 0) y hay tope por vista.
- **Agua.** Se mantiene protegida y con su sol; la pregunta de las sombras sobre el agua sigue abierta en «Decide Pablo».
- **Piezas propias.** Los árboles por script pueden no alcanzar la calidad buscada. Si en la fase C no convencen, alternativa: árboles de Stylescape HD con copa rehecha, o pedir a Pablo un árbol hito en Meshy.
- **Alcance.** Es mucho trabajo. El rincón patrón limita el daño: lo que no dé tiempo a extender queda al menos resuelto en un sitio.

## Dudas para Pablo

1. **Referencias para el bosque.** La tarjeta «Referencias de arte… elegir cuáles se adoptan» sigue sin respuesta. El plan toma como objetivo Tiny Glade (vista alta), Hob, Trine 4 y Ori.

2. **Tope de coste.** Para la V3 dijiste «belleza primero». Este plan propone volver a un tope de 16,6 ms, porque la V6 ya está por encima y la V7 añade hierba y árboles. Si prefieres seguir sin tope, sobra el recorte del bloque 0.

Se da por vigente lo decidido el 5/12 para la V3: tarde dorada, agua igual, packs más piezas propias de Blender, cámara A4, jugable.
