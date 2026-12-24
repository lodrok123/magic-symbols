# Un solo Bosque 03: caseta, hojas y cuestas (plan, 24/12/2026)

**Montado el 24/12; falta que lo juegue Pablo.** Las casillas buenas son las de `PuestoLeonardo.txt`; las decisiones, las de `DECISIONES_VIGENTES.md` §1. Lo de abajo es la propuesta original. Parte de lo que pidió Pablo el 23/12: «busca meterlas bosque 03 es donde vamos a poner la caseta del guardabosques. Ten en cuenta integrar las notas.»

## 1. Antes de juntar nada: hoy la ruta se corta en el Bosque 02

`PuestoLeonardo` y `CuevaCanouro` no tienen fila en `Niveles.ESCENAS`. Comprobado el 24/12 preguntándoselo al juego: `Niveles.existe` da `false` en los dos, y `Niveles.ir_a` no viaja a un nivel que no existe.

- **Qué pasa al jugar (leído en el código, sin jugarlo):** tras el ritual, la mano roja no lleva al puesto. Sin puesto no hay grimorio; sin grimorio no se abre la muralla. Una partida nueva no puede pasar a Monte Sumicio.
- **Por qué no lo vieron las pruebas:** `prueba_puesto_leonardo`, `prueba_canouro_ruta` y `prueba_biosbardo` dan de alta esos niveles ellas mismas.
- **Además:** `Niveles.RUTA_DEMO` sigue con el orden viejo. De ella salen los hechizos de cada nivel, las teclas de prueba, `pruebas_ruta` y la prueba de humo de la build. Los dos niveles nuevos se quedan fuera de todo eso.

## 2. Qué hay en cada mapa

| | `PuestoLeonardo` (40 × 42) | `BosqueCabana` (84 × 68) |
|---|---|---|
| Origen | Hecho a mano | Generado, retocado a mano |
| Caseta | Casa, piso y torre por dentro | Solo por fuera |
| Historia | Seis hojas, vigas, hogar, noche y amanecer | Un papel antiguo en el arcón de cera |
| Cuestas | – | El calzo, Lo que pesa no sube, La hondonada |
| Enemigos | Ninguno | Goblins, que ya no van en este bosque |
| Cofres de glifo | Suelo y Carga | Suelo (la misma flag que en el puesto) |
| Brazal | Lo da la Cueva del Canouro | Cofre en el patio |
| Salida | Hogar → `CuevaCanouro` | Cueva → `PtCanouroJefe`, la sala vieja |

## 3. Propuesta: ampliar el puesto hacia el este

**Se conserva `PuestoLeonardo` y se le traen las tres salas.** El mapa pasa de 40 a unas 70 columnas.

- Las salas interiores, las hojas, las vigas y el hogar están escritos con casillas fijas. Al añadir columnas solo por la derecha, ninguna se mueve.
- Las tres salas son piezas sueltas: terreno, rejas, rocas y placa. Se copian desplazadas.
- Traer la caseta a `BosqueCabana` obligaría a rehacer esas casillas y a quitar goblins, puzles retirados y la salida a la cueva vieja.

```
 N
   x 0 ............... 39 | 40 .................... 69
   +----------------------+
   |  torre  CASA  arroyo |
   |   (IV) (V, última)   |
   |  hondonada   |       |
   |  del oeste   |       |
   |              |   +-----------+  +------------+  +---------+
   |         senda|<--|LA HONDO-  |<-|LO QUE PESA |<-|EL CALZO |
   |              |   |NADA  (III)|  |NO SUBE (II)|  |   (I)   |
   |              |   +-----------+  +------------+  +---------+
   |        vuelta|                                       |
   |        al B2 v                          cofre Suelo · LLEGADA
   | (salas interiores, bajo la masa del sur)
```

| Sitio | Casillas propuestas | De dónde viene |
|---|---|---|
| Llegada desde el Bosque 02 | alrededor de (63,35) | nueva |
| El calzo | x56-66, y24-32 | `cat3_` de BosqueCabana |
| Lo que pesa no sube | x40-52, y23-32 | `cat14_` |
| La hondonada | x24-36, y25-33 | `cat15_` |
| Unión con la senda | alrededor de (20,30) | camino que ya existe |

Las casillas son de partida; se ajustan al montar. Hoy esos huecos son masa de bosque.

### Recorrido

1. **Se llega por el este.** El cofre de Suelo pasa a la llegada, para tener el glifo en las tres salas.
2. **El camino pasa por delante de las tres salas.** Ninguna corta el paso; el puzle abre su cofre.
3. **Las hojas I, II y III van junto al camino, una por sala y en orden.** Sus textos no cambian: la III habla de una figura «entre dos piedras», y La hondonada tiene dos rocas. IV, V y la última se quedan en la torre, el piso y la casa.
4. **La vuelta es corta.** La salida de hoy (18,35) queda cerrada con un tronco y se abre al vencer al Canouro. Hasta entonces se puede volver al Bosque 02 por la llegada.

| Trayecto | Casillas | Andando |
|---|---|---|
| Hoy: entrada → casa | 23 (medido) | unos 47 s |
| Propuesta: llegada → casa | unas 71 (estimado) | unos 2 min 25 s |
| Vuelta: casa → Bosque 02 | unas 23 | unos 47 s |

Cálculo con casillas de 2,3 u y 1,12 u/s, sin contar puzles ni lectura.

### Lo que no se trae

- `BosqueCabana` sale de la ruta, pero no se borra.
- El arcón de cera y su papel 4: las seis hojas sustituyen a aquellos papeles.
- Las cuatro antorchas, la balsa, el peso de la piedra y los goblins.
- **Ojo:** el cofre de las cuatro antorchas da un **fragmento de savia**. Propongo ponerlo en La hondonada, la sala más difícil, para no perderlo.

## 4. Pasos

Cada paso se comprueba y se guarda por separado.

1. **Reparar la ruta.** Filas de los dos niveles en `ESCENAS` y `RUTA_DEMO` con el orden de `HiloDemo`: Bosque 02 → puesto → cueva → puesto → Bosque 02 → Monte Sumicio → Gondemunde. El Bosque 02 y el puesto salen dos veces: hay que revisar los scripts que leen la tabla y suponen que cada nivel sale una. Vale por sí solo, sin esperar a la unión.
2. **Ampliar el mapa** con la llegada, el camino y las tres salas, conservando los nombres de sus flags para que las partidas guardadas recuerden lo abierto.
3. **Hojas, cofre de Suelo y vuelta corta.**
4. **Poner al día lo que apunta al mapa viejo:** `prueba_puesto_leonardo`, `prueba_cuestas_bosques`, `prueba_cuestas_ruta`, las capturas, `atajos_puzles_fisica`, `PruebaCuestasBosque03`, `RUTA_DEMO.md` y `DECISIONES_VIGENTES.md`.
5. **Playtest de Pablo**, desde la mano roja hasta volver con el grimorio.

## 5. Qué hay que comprobar

- Una partida nueva cruza la mano roja, baja al Canouro, vuelve y abre la muralla **sin que la prueba dé de alta ningún nivel**.
- Las tres salas se resuelven por sus dos soluciones y su reja sigue abierta al volver.
- Se ven bien de noche: se diseñaron de día, y el puesto es nocturno.
- Se ven bien con la cámara del puesto. En `BosqueCabana` iban con cámara por sala; aquí está apagada.
- Se puede guardar y cargar dentro de la casa, como ahora.
- El coste en ms del nivel ampliado.

En el portátil, Godot avisa de que faltan modelos por importar (`caldera_abollada`, `pocion_alq_0`). Hay que importar antes de pasar las pruebas aquí.

## 6. Lo que decide Pablo

1. **¿Hay enemigos?** Lo vigente para el Bosque 03 son jabalíes y limos, pero el puesto se hizo sin enemigos.
   Recomiendo **ninguno en la primera visita**: noche, lluvia, hojas y el susto de las vigas.
2. **¿Las hojas I a III están a la vista o detrás de los puzles?**
   Recomiendo **a la vista**: quien se salte un puzle no pierde la historia.
3. **¿El fragmento de savia pasa a La hondonada?**
   Recomiendo **que sí**.
