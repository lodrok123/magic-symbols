# El combate del Canouro con los ataques nuevos: análisis y mejoras (31/12/2026)

Pablo (chat, 31/12): «integra este combate como el combate del canouro mas actualizado. Analizalo y dime que mejoras le podriamso aplicar.»

**01/01/2027: montadas M1, M3 y M4** («Monta M1, M3 y M4. Final con el anillo, ataques que responden y más premio; el resto espera»), sin jugar. Ese mismo día, tras jugarlo Pablo, se montó la parte de M2 de la manada (acaba en salto) y la memoria de la fase II; el aliento que barre, M5, M6, M7 y M8 siguen sin montar. Lo que sigue describe el combate de antes de montarlas.

De partida solo se montó la integración: los once ataques de la versión D de `CanouroCircularVFX.tscn`, tal cual, en `CuevaCanouro.tscn`.

## De dónde salen los datos

- El código: `escenas/canouro_circular_vfx.gd`, `lab_canouro.gd` y `canouro_encuentro.gd`.
- Tres partidas de la noche del 31/12 guardadas por el lab, versión D: dos victorias (23:45 y 23:49) y una derrota en la fase I. Por los hechizos lanzados parecen jugadas a mano; el registro no dice quién jugaba.
- Son del lab, con sus tres hechizos fijos (flecha doble, haz triple, muro triple). En la ruta se pelea con el libro de quien juega, así que son indicios y no medidas de la ruta.

| | Victoria 23:45 | Victoria 23:49 | Derrota |
|---|---|---|---|
| Duración | 109 s | 80 s | 48 s |
| Fase I | 29 s, 48 de daño recibido | 22 s, 12 de daño | 48 s, 100 de daño |
| Fase II | 45 s, **0** de daño | 35 s, **0** | — |
| Fase III | 35 s, **0** de daño | 23 s, **0** | — |
| Ataques nuevos que salieron | 8 | 5 | 6 |
| Daño que hicieron los ataques nuevos | **0** | **0** | **0** |
| Ataques nuevos cortados con su respuesta | **0** | **0** | **0** |

## Qué funciona

- Las fases I, II y III piden cosas distintas (llevarlo a la luz, encender la antorcha a la que va a saltar, hacerle chocar) y las tres se entienden jugando: las dos victorias las resuelven a la primera o a la segunda.
- Cada ataque nuevo tiene una respuesta física propia (rodear el escudo, prender el aliento, cortar los vínculos, quemar la sombra). Es una buena base: varias soluciones y ninguna escrita en pantalla.
- El ritmo total, entre 80 y 110 s, es más corto que los 167 s del 25/12.

## Qué falla

1. **La dificultad va al revés.** Todo el daño recibido cae en la fase I, y siempre del zarpazo. En las fases II y III, 58 y 80 segundos seguidos sin un rasguño. El 25/12 ya apuntaba a lo mismo (48, 28 y 0).
2. **Los ataques nuevos son espectáculo.** 19 ataques en tres partidas: ni un punto de daño y ninguno cortado con su respuesta. Se esperan y ya está.
3. **«La manada» de la fase II no muerde.** Sus copias no hacen daño (solo lo hacen las de la fase III) y al acabar anuncia una carga que en esa fase no existe: `cargar_tras_accion()` solo contempla las fases I y III. Son 2,9 s sin amenaza.
4. **El mejor momento no se ve nunca.** «La última llama» (el anillo de niebla que se prende entero) solo sale con el jefe a 16 de vida o menos y fuera de una ventana de daño. Las dos victorias saltaron por encima: de 21,7 a 0 y de 44 a 0 dentro de la misma ventana.
5. **El orden es fijo**, siempre el mismo: escudo, salto, cerco, robo, vínculos. Como la fase I dura 22-29 s, robo y vínculos no salen en ninguna victoria, y repetir el combate es repetir la lista. Además «cerco» se llama «acorralado» y sale sin estar acorralado.
6. **Responder bien renta menos que lo de siempre.** Cortar un ataque deja 2,5 s de ventana; un brasero da 4 s y encender la antorcha del salto, 5 s.
7. **La entrada a la fase III son 12 s mirando** (12,2 y 12,2 medidos): rompe once antorchas de una en una y no hay nada que hacer.
8. **Una forma manda.** 24 de los 39 hechizos de las victorias son la flecha doble (62 %).
9. **Los ataques nuevos no suenan.** No hay ninguna llamada a sonido en sus dos guiones; solo el aullido se oye, porque usa el rugido que ya existía. Con la cámara fija y el jefe a menudo a 4-5 casillas, el aviso es solo visual.
10. **Dos ataques se leen mal** (fotos en la cueva, 01/01): de «la sombra» solo se distingue una espiral azul detrás del jefe, sin silueta que invite a quemarla; y el aliento es morado oscuro sobre suelo casi negro. Además el aliento llega a 6 casillas y desde el centro de la arena el jefe está a 6 o 7: muchas veces no alcanza.

## Comprobado en la cueva de la ruta (01/01/2026, automático, sin jugar)

- Los once ataques empiezan y terminan. Contestados con flecha o haz de verdad: el escudo para la flecha de frente y se rompe por detrás; la flecha corta un vínculo, abre el aliento y deshace una copia; el haz a la boca corta el aliento; la sombra y el anillo se queman y lo dejan expuesto. Robo, cerco, salto y aullido solo se han visto empezar y acabar.
- Mismo gesto, dos premios: si cae sobre fuego en el salto nuevo de la fase I solo se aturde; en la emboscada de la fase II, además, se queda 3,5 s sin velo.

## Mejoras propuestas, por orden

| | Qué | Por qué | Tamaño |
|---|---|---|---|
| **M1** | **La última llama es siempre el final.** Un suelo de vida al 10 %, como los que ya separan las fases: ahí se corta la ventana, hace el anillo, y prenderlo lo remata. Si no se prende, repite la carga y vuelve a intentarlo. | Punto 4. Es el cierre con más identidad: gana el fuego que ella dibuja, no el último flechazo. | Pequeño |
| **M2** | **Fases II y III con peligro.** La manada de la fase II acaba en un salto de verdad desde la posición de una de las copias; el aliento barre despacio hacia ella en vez de quedarse quieto, y llega al centro de la arena. | Puntos 1, 2, 3 y 10. | Medio |
| **M3** | **El ataque responde a lo que haces**, en vez de ir por lista: escudo si le disparas de frente dos veces, cerco si lo rodeas de fuego, robo si hay tres braseros encendidos, salto si le cierras el paso con muros, vínculos si no queda ninguna de esas. | Puntos 5 y 8. Frena la flecha repetida sin prohibir nada, y sale un sistema en vez de una lista. | Medio |
| **M4** | **Cortar un ataque renta más que esperar**: 5 s de ventana en vez de 2,5. | Punto 6. | Un número |
| **M5** | **Un sonido de aviso y otro de respuesta por ataque**, sacados de las fuentes ya aprobadas. | Punto 9. | Medio |
| **M6** | **Entrada a la fase III de 12 s a unos 5**: rompe las antorchas en tres pasadas en vez de una a una, y las motas caen mientras tanto. | Punto 7. | Pequeño |
| **M7** | **Primer zarpazo más leíble**: no pega hasta acabar el título y la primera serie avisa 0,9 s. Es la P6 del 27/12 (MS-1078), aún sin contestar. | Punto 1: primer golpe a los 7,6, 6,7 y 3,2 s. | Pequeño |
| **M8** | **La sombra y el aliento, más claros**: silueta del animal tumbada en el suelo detrás de él, y borde claro en la niebla del aliento. | Punto 10. | Pequeño |

**Recomendación:** M1, M3 y M4 juntas y volver a jugar. Con eso se ve si los ataques nuevos importan; M2 se ajusta después, porque subir el peligro antes de que la respuesta rente solo haría el combate más largo.

Cómo medirlo: en la ruta, cada partida anota ahora qué ataque sale, si se corta y cuánto daño hace (`canouro_especial` en el registro normal del juego).
