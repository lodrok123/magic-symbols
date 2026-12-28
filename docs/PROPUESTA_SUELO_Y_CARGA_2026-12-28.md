# Salas para practicar Suelo y Carga (28/12/2026)

Propuesta de Claude. **La sala 4, «El cebo», está en la ruta** (28/12, Pablo: «Llévala a Gondemunde»); las otras tres siguen pendientes de Pablo, sin mapas ni código. Láminas en el laboratorio de conceptos: `tools\revisar_conceptos_suelo_y_carga.cmd`.

## Por qué

En los 54 puzles de la ruta, Suelo es obligatorio en uno (la cima de Gondemunde) y Carga en ninguno. Los dos se ganan en el Bosque 03, donde quedan cuatro huecos de puzle vacíos (A, B, C y D).

## Qué hacen hoy, medido

Medido sin ventana, lanzando los hechizos en `PtPosicion` junto a piezas sueltas (28/12).

| Prueba | Resultado |
|---|---|
| Fuego + Suelo al lado de un brasero y un seto, 6 s | No prende ninguno |
| Fuego + Suelo en la misma casilla que un brasero | No lo enciende |
| Un goblin pisa el fuego | Prenden el brasero y el seto de al lado; uno a 3 casillas, no |
| Lo mismo con un seto **mojado** al lado | Se seca, no arde |
| Un barril encima del fuego | Nada: solo salta con enemigos |
| Una Flecha a un seto mojado, con 0, 1 o 3 Cargas | Se seca, no arde |
| Dos Flechas a un seto mojado | Arde |
| Flecha con 0 a 3 Cargas contra tres braseros en fila | Enciende uno, siempre |
| Daño de fuego + Suelo a un goblin (50 de vida) con 0 / 1 / 2 / 3 Cargas | 14 / 41 / 97 / 147 |

De aquí salen tres cosas:

1. **El valor propio de Suelo es que el fuego ocurre después y donde tú ya no estás.** Espera 20 s. Eso no lo da ninguna otra forma.
2. **Carga hoy solo sirve para pegar.** Ningún objeto del mundo nota un golpe cargado, y el tamaño extra se ve pero no toca más casillas. Sin una regla nueva no hay puzle de Carga posible.
3. **El espantajo que aceptaste el 28/11 no funcionaría como está dibujado:** su capote está mojado y un Suelo solo lo seca.

## Las reglas que faltan

Son tres, generales, ninguna escrita para una sala.

| | Regla | La usan |
|---|---|---|
| R1 | El fuego del suelo salta con **todo lo que lo pisa moviéndose solo** (espantajo, barril que rueda), no solo con enemigos | Sala 1 |
| R2 | Un hogar está encendido **mientras tenga fuego de Suelo encima** | Sala 2 |
| R3 | Un golpe cargado **trae más calor**: con 2 Cargas vale por dos, así que seca y prende de una vez. Es la potencia que el hechizo ya lleva (×1, ×1,5, ×2,25, ×3,4) redondeada hacia abajo | Sala 3 |

R1 puede cambiar puzles ya montados donde algo ruede cerca de un fuego de Suelo: habría que repasarlos.

## Las cuatro salas

| | Sala | Sitio | Qué practica | Coste | Recomiendo |
|---|---|---|---|---|---|
| 1 | El espantajo mojado | Bosque 03, hueco A | Suelo: el fuego espera a quien pasa | medio | sí |
| 2 | El sequeiro de las castañas | Bosque 03, hueco C | Suelo: el fuego se queda cuando te vas | medio | sí |
| 3 | El fardo de la noria | Bosque 03, hueco B, tras el cofre de Carga | Carga: un golpe que vale por dos y sale tarde | alto | probar antes con piezas sencillas |
| 4 | El cebo | Prisión Moura (montada) | Suelo con un enemigo; Carga ayuda | bajo | sí |

El hueco D, pegado a la casa, lo dejaría vacío: es la calma antes del Canouro.

### 1 · El espantajo mojado

Un espantajo empapado va y viene por un raíl con un saco colgado.

- **Soluciones:** dos fuegos de Suelo seguidos en su camino; Suelo + Flecha, que deja una fila; Haz a lo largo desde la punta del raíl.
- **No basta:** una Flecha o un solo Suelo. Echa vapor, y eso dice que falta otro.
- **Queda:** el espantajo quemado y el saco en el suelo. No corta el paso, como las otras tres salas del bosque.
- **Trampa prevista:** la lluvia lo vuelve a mojar a los pocos segundos; si tarda mucho, dos Flechas sueltas lo resolverían sin Suelo.

### 2 · El sequeiro de las castañas

La boca del hogar está a un lado de la casa y la puerta al otro. La puerta se abre mientras el hogar arde.

- **Solución:** plantar el fuego en el hogar y rodear la casa. Son 8 casillas: unos 16 s andando, de los 20 que dura.
- **Cambio sobre la versión del 19/12:** allí el hogar se veía desde la puerta, y una Flecha y dos pasos lo resolvían.
- **Queda:** la puerta, abierta para siempre, y humo en la chimenea. Desde dentro siempre se puede salir.

### 3 · El fardo de la noria

Una noria mete un fardo en el arroyo en cada vuelta. Del fardo cuelga una red con un cofre.

- **Con Carga:** Flecha + 2 Cargas, justo los tres huecos que hay. Se suelta antes de que asome el fardo.
- **Sin Carga:** calzar la rueda con la roca, como en «El calzo», y dos Flechas o el Haz.
- **No basta:** dos Flechas con la noria girando, porque el agua lo moja entre una y otra; ni el Haz, que necesita 1 s sobre algo que se mueve.
- **Trampa prevista:** entre el conjuro y la espera pasan unos 4 s. La vuelta de la rueda se ajusta jugando. Para probarlo vale un fardo en un raíl bajo un chorro, piezas que ya existen.

### 4 · El cebo

Un pasillo de una casilla: goblin a un lado, brasero de pared en medio y reja al otro. El brasero dura 2 s.

- **Solución:** dejar el fuego junto al brasero, correr a la reja y que el goblin lo pise.
- **Con Carga:** con 2 cae al pisarlo, y el brasero prende igual.
- **No basta:** encenderlo a mano, porque hay 6 casillas hasta la reja.
- **Trampa prevista:** si el goblin muere antes, no queda mecha. El nido no sirve para reponerlo: solo suelta plumas.

**Montada el 28/12 en la sala de prueba `PtCebo`** (`tools\probar_cebo.cmd`), fuera de la ruta y sin reglas nuevas. Sin jugar. Lo que cambió al medirla:

- El pasillo hace un recodo, con el brasero a una casilla de él. En recto, una Flecha desde la casilla 8 lo encendía y daba tiempo a pasar.
- Un vigía (`carga=si`) lanza al goblin en cuanto ella llega al brasero. El goblin anda a 1,15 casillas/s y se rinde a los 6 s: su sitio tiene que quedar a unas 6 casillas del fuego, no a 7.
- **Otra solución, sin tapar:** Flecha + Buscar desde la casilla anterior al recodo, y correr. Vale también sin goblin.
- La reja se queda abierta al abrir el cofre, no al pasar.
- **En la ruta (28/12):** Prisión Moura, escalera nueva en la galería de celdas; baja a «El calabozo hondo». Es opcional y no corta el paso. `tools\probar_gondemunde.cmd cebo`. Sin jugar.
- **Si el intento falla:** el goblin vuelve corriendo a su puesto y pica otra vez; medido, entre 12 y 16 s. Aguanta una explosión y muere a la segunda: entonces llega otro a los 4 s, sin premio y sin que ella lo vea aparecer. Con el cofre abierto no vienen más. Es el parámetro `relevo=` del vigía; `PtCebo` no lo lleva y sigue con Alt+F6.
- **Jugada por Pablo el 28/12:** abrió el cofre con dos Flechas y Rebote desde cerca de la reja, sin goblin. Es una tercera solución y se queda. Se quedaba mirando al goblin y este casi no avanzaba; ahora, al verla, se planta 5 s con su «!» (el tiempo de dejar el fuego) y después corre; arranca antes si ella se va, se acerca a 2,5 casillas o le pega. «¡Puzle resuelto!» sale al abrir el cofre, no al abrirse la reja (`resuelve=` de la puerta). Lo nuevo, sin jugar.
- **Por qué ahí:** Gondemunde tiene 22 puzles y 3 combates; en toda la ruta, las salas que mezclan las dos cosas son un 6 %.

## Orden recomendado

1. La 4, que no necesita ninguna regla nueva.
2. La 1 y la 2, con R1 y R2: dejan Suelo aprendido antes del Canouro.
3. La 3, solo si R3 gusta en una prueba con piezas sencillas.

## Encontrado de paso

El texto de Carga en el libro (`nucleo/textos_objetos.gd:153`) dice «un 20 % más grande y con un 25 % más de daño por glifo». El juego da ×1,69 de tamaño y ×1,5 de potencia. Sin corregir.

## Sin comprobar

Nada de esto se ha jugado. Quedan por medir si el Haz a lo largo del raíl llega a prender el espantajo y cada cuánto lo moja la lluvia.
