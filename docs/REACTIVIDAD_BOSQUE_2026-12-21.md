# Reactividades compatibles con el bosque

21 de diciembre de 2026 · Base para el inventario de objetos reactivos del bioma bosque.

Este listado responde a dos preguntas. Qué le hace cada sello a cada material que aparece en el bosque, y qué objetos concretos del bosque muestran esas reacciones. Parte del [inventario de noviembre](INVENTARIO_REACTIVIDAD_MUNDO.md) y lo actualiza con lo programado después: el árbol talable, el nido con tierra y fuego, la comida que se asa y la pantalla de vapor.

## 1. Criterio

Una reacción es **compatible con el bosque** si cumple las cuatro condiciones:

1. El material está en el bosque: vegetal, madera, tela, piedra, algo de metal, agua y suelo de tierra.
2. La reacción existe en la tabla de materiales ([materia.gd](../nucleo/materia.gd)), en el estado del suelo ([estados_suelo_3d.gd](../mundo/estados_suelo_3d.gd)) o en el contrato de una pieza.
3. Se lee en el bosque sin explicación: lo que arde se ve arder y lo que se moja se ve mojado.
4. El sello está en la ruta. La demo da **fuego, agua y tierra**, más barrera (ᛒ), pulso (ᚱ) y las acciones F, E y peso. Hielo, rayo y viento quedan para después.

Estados usados en las tablas:

| Estado | Significado |
|---|---|
| **Montado** | Funciona hoy en un mapa del bosque |
| **Programado** | La regla o la pieza existe, pero no está montada en el bosque o está apagada en la campaña |
| **Hueco** | La tabla de materiales da una respuesta que la pieza no muestra. Son excepciones registradas en R0 |
| **Fuera** | No encaja en el bosque |

## 2. Matriz por material

Lo que hace cada sello a cada material del bosque. «—» significa que no pasa nada, ni en la tabla ni en la pieza.

| Material | Fuego | Agua | Tierra | Hielo | Rayo | Viento |
|---|---|---|---|---|---|---|
| **Vegetal** (hierba, seto, árbol, plantas) | Prende y propaga · montado | Apaga lo que arde y protege 8 s de juego · montado en hierba. En seto la tabla dice «crece» y la pieza no hace nada · hueco | — | Congela · hueco en seto | El seto prende aunque la tabla no lo pida · hueco | Agita · hueco en seto |
| **Madera** (tronco, puerta y torre goblin, barril, puente) | Prende y se consume · montado | Apaga lo que arde · montado. En pieza sana, «moja» · hueco | Astilla · hueco | Escarcha · hueco | El tronco prende; la tabla dice «chamusca» · hueco | Aviva lo que arde · montado salvo barril |
| **Tela** (telaraña, cuerda) | Quema o corta · montado | Pesa · sin pieza que lo muestre | — | Telaraña rígida que se recoge · programado (hielo) | Por comprobar | Ondea · sin pieza que lo muestre |
| **Piedra** (cuenco, pulsador, placa, tótem, muro, roca) | Calienta; el cuenco vaporiza su agua · montado | Moja; el cuenco se llena · montado | Desprende; el muro agrietado cae · montado | Agrieta si estaba mojada | — | — |
| **Metal** (nexo, emisor) | Calienta | Oxida · sin pieza que lo muestre | — | — | Conduce · montado (después de la demo) | — |
| **Agua** (arroyo, charca, estanque) | Vapor | Más volumen, caudal | No se levanta tierra en agua de 0,25 u o más | Superficie que se pisa · montado (después de la demo) | Conduce por el agua conectada | — |
| **Suelo de tierra** | Seca lo mojado y deja vapor · montado | Mojado; una segunda agua lo deja mojado · montado | Escombro: ralentiza y para proyectiles · montado | Helada | Electrifica lo mojado | Limpia mojado, quemado y electrificado |

**Dos aguas ya no hielan (21/12).** Antes, dos aguas seguidas helaban la casilla de suelo. Como en la demo no hay hielo, la jugadora veía aparecer hielo con un sello de agua. Se quitó la fila de [estados_suelo_3d.gd](../mundo/estados_suelo_3d.gd): la segunda agua deja la casilla mojada y refresca la humedad. El hielo del suelo solo sale del frío.

## 3. Inventario de objetos reactivos del bosque

Cuentas de [Bosque 02](../mundo/datos_nivel/mapas/Bosque_02.txt): líneas `; pieza` más las letras del plano. «Bosque 01» y «Cabaña» son [Bosque_01](../mundo/datos_nivel/mapas/Bosque_01.txt) y [BosqueCabana](../mundo/datos_nivel/mapas/BosqueCabana.txt).

### Vegetación y recolección

| Objeto | Material | Reacciones (sello → resultado) | Producto | Estado | Dónde |
|---|---|---|---|---|---|
| Hierba alta | vegetal | Fuego → arde y propaga, deja quemado · Agua → apaga y protege 8 s · Agua sobre quemado → vapor · Viento o golpe → siega y rebrota a los 60 s | `tabla:hierba_segada` (bayas, flor silvestre) | Fuego y agua montados. La siega figura como «nuevo» en la tabla de reactivos y está por verificar | Bosque 02: 81 casillas |
| Seto seco | vegetal | Fuego → arde y se consume | `tabla:seto_quemado` (carbón) | Montado. Agua, hielo, rayo y viento son huecos | Bosque 02: 2 |
| Árbol sacudible | vegetal | F → sacude | `tabla:tronco_golpe` (resina, corteza) | Programado. No hay ninguno en Bosque 02; los árboles de decorado no responden | Cabaña: 3 |
| Árbol talable | vegetal → madera | Tierra ×3 → cae: queda el tocón y un tronco suelto que arde · Agua en el tocón sin tronco → rebrota | El tronco (madera que arde y deja carbón) | Programado (RF09). Solo en el muestrario | [MuestrarioReactivos](../mundo/datos_nivel/mapas/MuestrarioReactivos.txt) |
| Colmena | vegetal | Viento → cae el panal · Tierra al tronco → cae el panal y sale un enjambre · Fuego → nube de veneno, sin panal | `panal:1-2` | Montada. Con tierra es accesible en la demo | Bosque 02: 1 · Cabaña: 2 |
| Nido | vegetal | Viento → pluma · Tierra al tronco → huevos · Fuego → huevos asados | `pluma:1`, `huevo:1-2`, `huevo_asado:1-2` | Montado. Tierra y fuego, accesibles en la demo | Bosque 02: 1 |
| Seta | vegetal | Fuego → asada · Agua → húmeda · Hielo → helada · Rayo → electrificada · Viento → esporas · Pulso → resonante | La variante | Montada | Bosque 02: 3 piezas y 6 letras |
| Flor de luna | vegetal | Fuego → ardiente · Agua → rocío · Rayo → chispa · Hielo → escarcha · Viento → pétalos | La variante | Montada | Bosque 02: 2 piezas y 1 letra |
| Raíz | vegetal | Fuego → cenizas · Agua → hinchada · Rayo → magnética · Tierra → cristal de tierra | La variante | Montada. Es la planta que más responde a los tres sellos de la demo | Bosque 02: 2 piezas y 1 letra |
| Alga | vegetal | Hielo → se recoge (condición del mapa) · Fuego → seca | `alga_cueva`, `alga_seca` | Montada. Con la demo solo da la seca | Bosque 02: 1 |
| Lavanda, helecho, bayas, flor silvestre | vegetal | E → se recoge | La planta | Montadas. No reaccionan a sellos | Bosque 02: 2, 2, 3 y 1 |
| Comida suelta en el suelo (seta, huevo) | — | Fuego → se asa | `seta_asada`, `huevo_asado` | Programado el 15/12 | Donde caiga |

### Madera y tela

| Objeto | Material | Reacciones | Producto | Estado | Dónde |
|---|---|---|---|---|---|
| Tronco | madera | Fuego → arde y se consume | Carbón | Montado. Agua, hielo, tierra y rayo son huecos | Bosque 02: 1 |
| Tronco-puente | madera | Fuego → cae sobre su soporte y hace de puente | — | Montado | Bosque 02: 1 |
| Puerta y torre goblin | madera | Fuego → arden y se consumen; cambian el campamento | Carbón | Montadas | Bosque 02: 1 y 2 |
| Barril | madera | Fuego o rayo → explota (25 de daño en 1,5 casillas, rompe lo cercano) · Agua → lo apaga antes de explotar | — | Montado. Agua, hielo y tierra sobre barril sano son huecos | Bosque 02: 2 · Bosque 01: 1 |
| Jarrón y caja | — | Cualquier golpe → se rompe | `tabla:jarron_<zona>` | Montados | Bosque 02: 10 jarrones |
| Telaraña | tela | Fuego → se quema · Hielo → se vuelve rígida y se recoge con E | `seda:1` | Fuego montado. Seda, después de la demo | Bosque 02: 6 |
| Cuerda | tela | Calor → se rompe y su señal suelta un puente o mueve una compuerta | — | Montada | Bosque 02: 2 · Bosque 01: 1 |

### Piedra, agua y mecanismos

| Objeto | Material | Reacciones | Producto | Estado | Dónde |
|---|---|---|---|---|---|
| Cuenco de agua | piedra | Agua → se llena · Calor → vaporiza; la nube corta la visión del enemigo (R1) | Vapor | Montado. La cobertura de R1 está tras una opción apagada | Bosque 02: 1 (campamento) |
| Brasero y fogata | piedra | Fuego o pulso de fuego → se encienden · E con llama → síntesis de campo y guardado | — | Montados | Bosque 02: 7 braseros y 1 fogata · Bosque 01: 8 braseros |
| Muro agrietado | piedra | Tierra × golpes → cae | — | Montado | Bosque 02: 1 |
| Roca empujable y bloque | piedra | Empuje → se desplazan · Peso → accionan placas | — | Montados | Bosque 02: 3 y 1 |
| Pulsador y placa | piedra | Modos magia, agua y presencia · La placa pide masa | — | Montados | Bosque 02: 4 pulsadores y 1 placa |
| Tótems de fuego, agua y rayo | piedra | Su elemento → se activa | — | Montados. El de rayo, después de la demo | Bosque 02: 1 de cada |
| Tinaja, cuenca, manantial, compuerta, molino | piedra y madera | Agua → caudal, nivel y apertura | — | Montados | Bosque 02: 1, 5, 1, 3 y 1 |
| Emisor y nexo | metal | El emisor descarga; el nexo mojado conduce | — | Montados (rayo, después de la demo) | Bosque 02: 2 y 1 |
| Cofre con enredadera | vegetal | Fuego → quema la enredadera | Botín del cofre | Programado | — |

### Suelo

| Estado del suelo | Cómo nace | Qué hace | Estado |
|---|---|---|---|
| Mojado | Agua | Impide prender durante 8 s de juego | Montado |
| Quemado | Fuego sobre hierba | Marca lo ya ardido | Montado. Hay que confirmar que lo quemado no vuelve a arder (la decisión F13 depende de ello) |
| Vapor | Agua sobre quemado, calor sobre mojado | Nube temporal; con R1 encendido corta la visión | Montado |
| Escombro | Tierra | Ralentiza al 70 % y para proyectiles | Montado |
| Helada | Hielo | En suelo es un estado para reglas e imagen; solo resbala el hielo sobre agua | Montado (después de la demo) |
| Electrificada | Rayo sobre mojado | Daña | Montado (después de la demo) |
| Ascuas | Fuego sobre escombro; agua las apaga con vapor y tierra las tapa | Quien teme el fuego las rodea | Programado y **apagado** (`ascuas_demo`). Solo usa los tres sellos de la demo |
| Barro, arcilla, zarzas | Agua con tierra, calor sobre barro, naturaleza sobre barro | Ralentizan | Programado y **apagado**. El barro se descartó el 6/11 |

## 4. Huecos con solución dentro de la demo

Son reacciones que la jugadora puede probar con fuego, agua y tierra y que hoy no tienen respuesta en el bosque. Están ordenadas por lo que enseñan con menos piezas nuevas. Son propuestas: no hay ninguna decidida.

| Orden | Propuesta | Por qué |
|---|---|---|
| 1 | **Seto y tronco mojados no prenden durante 8 s de juego**, igual que la hierba | Cierra los huecos seto/agua y tronco/agua con una regla que la jugadora ya conoce. El papel `mojable` ya existe (12 s); falta encenderlo en el bosque e igualar el tiempo (ver §6) |
| 2 | **Árboles talables en el bosque** (tierra ×3 → tronco que arde) | Da a la tierra un uso de recolección y de fuego en cadena. Ya funciona en el muestrario |
| 3 | **Árboles sacudibles visibles** en Bosque 02, de tres a cinco por zona | Hoy ninguno responde a F. Es el hueco más visible del bosque |
| 4 | **Más cuencos y charcos de vapor** fuera del campamento | Es la transferencia que pide R6 para dar por buena la pantalla de vapor |
| 5 | **Comprobar la tierra como cortafuegos** en el prado | Sería la tercera solución del prado. Queda por medir si el escombro corta la propagación |
| 6 | **Decidir las ascuas** | Ya están programadas y solo usan los tres sellos de la demo. Falta probarlas a fondo, como se pidió el 15/12 |
| 7 | **Tronco con tierra → astilla con corteza** | Cerraría el hueco tronco/tierra con una recolección. Es lo menos urgente |

Los huecos de hielo, rayo y viento sobre seto, tronco y barril (congela, escarcha, chamusca, agita) quedan para cuando esos sellos estén en la ruta.

## 5. Fuera del bosque

| Reacción | Motivo |
|---|---|
| Lava → basalto u obsidiana, cristal, veta, geoda, estalagmita, prisma | Son de la cueva |
| Respiradero de gas | Es del pantano. El veneno del bosque es el de la colmena |
| Barro como estado jugable | Descartado el 6/11 |
| Viento como masa que empuja | Regla del proyecto: el viento es ráfaga, nunca masa |

## 6. Tabla de materiales para validar

Respuesta genérica de la tabla de materiales, volcada del código el 21/12 con `Materia.reaccion` para cada runa y tres estados de la pieza. Cada casilla da la respuesta y debajo la pieza del bosque que la enseña. **✗** marca una respuesta que existe en la tabla y que ninguna pieza del bosque muestra todavía: son los candidatos a añadir. «—» significa que la tabla no da respuesta.

Propiedades de las runas tal como las lee la tabla: fuego temperatura +1; agua humedad 1; tierra densidad 2 y sólida; hielo temperatura −1 y humedad 0,5; rayo conductividad 1 **sin calor**; viento empuje 1 y gas.

### Madera · densidad 0,70 · arde · absorbe 0,35

Piezas: tronco, tronco-puente, puerta y torre goblin, barril, puente, tronco del árbol talable.

| Estado | Fuego | Agua | Tierra | Hielo | Rayo | Viento |
|---|---|---|---|---|---|---|
| Sana | prende · tronco, puerta, torre | moja · ✗ | astilla · ✗ | escarcha · ✗ | chamusca · ✗ (el tronco prende en su lugar) | — |
| Mojada | — (no prende) · por comprobar en las piezas | moja | astilla · ✗ | escarcha | — | — |
| Ardiendo | — | apaga · tronco, barril | — | apaga | — | aviva · tronco |

### Vegetal · densidad 0,55 · arde · absorbe 0,55

Piezas: hierba, seto, árbol, plantas recolectables, colmena y nido (estos dos con contrato propio).

| Estado | Fuego | Agua | Tierra | Hielo | Rayo | Viento |
|---|---|---|---|---|---|---|
| Sano | prende · hierba, seto | crece · ✗ en seto; el brote regable sí crece | — (la colmena, el nido y el árbol talable sí responden, por contrato propio) | congela · ✗ | — (el seto prende igualmente) | agita · ✗ |
| Mojado | — (no prende) · hierba 8 s | crece | — | congela | — | agita |
| Ardiendo | — | apaga · hierba, seto | — | apaga | — | aviva · hierba |

### Tela · densidad 0,40 · arde · absorbe 1,20

Piezas: telaraña, cuerda.

| Estado | Fuego | Agua | Tierra | Hielo | Rayo | Viento |
|---|---|---|---|---|---|---|
| Sana | prende · telaraña, cuerda | pesa · ✗ | — | rígida · telaraña (seda) | — | ondea · ✗ |
| Mojada | — (no prende) · por comprobar en las piezas | pesa | — | rígida | — | ondea |
| Ardiendo | — | apaga | — | apaga | — | aviva |

### Piedra · densidad 2,60 · no arde

Piezas: cuenco, pulsador, placa, tótem, muro agrietado, roca empujable, mazo colgado.

| Estado | Fuego | Agua | Tierra | Hielo | Rayo | Viento |
|---|---|---|---|---|---|---|
| Seca | calienta · cuenco (vaporiza) | moja · cuenco (se llena) | desprende · muro agrietado | — | — | — |
| Mojada | calienta | moja | desprende | agrieta · ✗ | — | — |

### Metal · densidad 7,80 · conduce

Piezas: nexo, emisor.

| Fuego | Agua | Tierra | Hielo | Rayo | Viento |
|---|---|---|---|---|---|
| calienta · ✗ | oxida · ✗ | — | — | conduce · nexo | — |

Cristal y hielo están en el catálogo pero no en el bosque.

### Qué hay que validar

1. **Mojado no prende.** La tabla ya dice que madera, vegetal y tela mojadas no prenden. La hierba lo cumple durante 8 s de juego. Las piezas tienen el mecanismo, pero apagado: el papel `mojable` hace que el agua moje la pieza sana y que no prenda durante 12 s (`T_MOJADO`). Si una pieza mojada recibe calor, el primero la seca y el segundo la prende. Nadie lo tiene por defecto, y ningún seto de Bosque 02 lleva `mojable=si`. La propuesta 1 de la §4 se reduce, por tanto, a encender ese papel en el bosque e igualar los 12 s de las piezas con los 8 s de la hierba.
2. **El rayo no calienta.** La runa de rayo no tiene temperatura, así que la tabla dice «chamusca» en madera y nada en vegetal. Las piezas seto y tronco prenden con rayo. Una de las dos cosas sobra. Para la demo no importa, porque el rayo no está en la ruta.
3. **Piezas del bosque sin material asignado.** El catálogo asigna material a 15 tipos. No tienen material colmena, nido, jarrón, caja, cofre, brasero, fogata, muro agrietado, roca empujable, bloque, tronco-puente, compuerta, molino y tinaja. Hoy no pasa nada, porque cada una responde por su contrato. Pero la previsión de reacción y cualquier regla genérica nueva no sabrán qué son. Conviene darles material (madera para el tronco-puente y la caja; piedra para el muro, la roca, el bloque, el brasero y la tinaja; vegetal para la colmena y el nido) o dejar escrito que son de contrato propio.
4. **Las cinco celdas ✗ con sellos de la demo:** agua sobre madera sana, tierra sobre madera, agua sobre seto, agua sobre tela, y fuego y agua sobre metal. Son las que la jugadora puede probar en la demo sin ver respuesta.

## 7. Reacciones programadas que faltaban en el inventario

Piezas que existen en el código y encajan en el bosque, pero que no estaban en la §3. Ninguna está montada en Bosque 02. El estado dice dónde se pueden ver hoy.

| Pieza | Reacción | Sellos de la demo | Dónde está hoy |
|---|---|---|---|
| **Brote regable** (R8) | Agua, o suelo mojado → crece y madura en un arbusto de bayas que se coge con E | Sí | Muestrario, DemoNovedades |
| **Bancal** | Agua → germina (decidido el 23/11) y abre su regla, por ejemplo el puente de raíces | Sí | Muestrario (4) |
| **Puente de raíces** | Lo tiende el bancal germinado; crece casilla a casilla | Sí (agua) | Programado |
| **Puente de barro** | Tierra moldea el paso y fuego lo cuece para endurecerlo | Sí | PtFuegoBosque2, Muestrario |
| **Puente en llamas** | Ya arde; quema a quien lo cruza y prende enemigos | Sí | Muestrario |
| **Puente de tablas** | El agua del foso lo levanta hasta hacer rampa | Sí | Programado |
| **Molde de sombras** | Un brasero encendido proyecta figuras y la solución sale de las sombras | Sí (fuego) | PtFuegoBosque2 |
| **Tinaja frágil** | Cualquier hechizo o explosión la rompe y derrama agua de verdad una vez | Sí | Muestrario, DemoNovedades |
| **Mazo colgado** | Tierra lo balancea y golpea la casilla vecina como un impacto de tierra | Sí | DemoNovedades |
| **Peso colgante y contrapeso** | El peso y el agua de un cubo mueven plataformas | Sí | Muestrario (5), DemoNovedades (1) |
| **Tronco del estanque** | Sube con el agua hasta hacer de paso | Sí | Bosque 01 |
| **Flotador** | Troncos, cajas y empujables flotan en el agua | Sí | Global |
| **Sello de cera** | El calor sostenido lo funde; un impacto suelto no basta | Sí (fuego) | Programado |
| **Trampa de flechas** | Dispara flechas de fuego; agua o hielo la apagan y la barrera intercepta | Sí | Laboratorio de fuego |
| **Enredadera** | Fuego la quema (la usa el elemental del bosque) | Sí | Santuario de Bosque 02, en el combate |
| **Recogibles sin reacción**: tronco de resina, ramas, bejín, rebusca | Solo E | — | Muestrario, DemoNovedades |

**Huecos de recolección que estas piezas sugieren.** El bejín real es un hongo que suelta una nube de esporas al pisarlo; en el juego hoy solo se coge con E. Darle golpe o tierra → nube de esporas, y fuego → se quema, sería coherente con la colmena y no pide sellos nuevos. El tronco de resina podría soltar resina con fuego, como el árbol sacudible con F. Son propuestas, no hay nada decidido.

## 8. Fuentes

[Materia](../nucleo/materia.gd), [catálogo de materiales](../nucleo/materiales/catalogo.gd), [estados del suelo](../mundo/estados_suelo_3d.gd), [reacciones del suelo](../mundo/reacciones_suelo_3d.gd), [tabla de reactivos](../nucleo/datos/reactivos_mapa.tsv), [excepciones R0](../herramientas/prueba_materia_reactivos_2.gd), [colmena](../objetos/colmena_3d.gd), [nido](../objetos/nido_3d.gd), [árbol talable](../objetos/arbol_talable_3d.gd), [botín suelto](../objetos/botin_objeto_3d.gd), [letras del plano](../mundo/marcador_3d.gd), [cobertura de vapor](../mundo/cobertura_vapor.gd) y [plan de reactividad](PLAN_REACTIVIDAD_2026-12-14.md).
