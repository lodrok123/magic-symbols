# Salas sin salida: qué se puede perder en cada mapa y qué lo devuelve (30/12/2026)

> Tarea I-5 de [PLAN_DEMO_ENTREGA_1_2026-12-29](PLAN_DEMO_ENTREGA_1_2026-12-29.md). La lista sale de `herramientas/prueba_sin_salida.gd`, que la imprime nivel a nivel (líneas `PIEZA`) y luego pierde cada pieza en el motor. Un tipo de pieza sin regla de vuelta es un fallo de la prueba, así que esta tabla no se puede quedar corta sin que se note. **Sin jugar.**

## Qué devuelve cada cosa

| Qué se pierde | Cómo | Qué lo devuelve |
|---|---|---|
| Barril de puzle | Explota, rueda o se queda tirado | 12 s tras explotar, 3 s si cae al agua o al vacío, 8 s si se abandona. Si el puzle ya está resuelto, no vuelve |
| Barril de pelea | Explota | No vuelve hasta recargar. Ninguna sala lo necesita |
| Roca y bloque | Arrinconados, en agua o en lava | 3 s si ya no se pueden mover y no pisan una placa; 1,2 s desde el agua o la lava |
| Roca caída a un nivel más bajo | Se tira por un borde o una rampa | Solo cuando ella se aleja más de 7 casillas: tirarla también es una forma de resolver. Si ha caído en un plato o una placa, no vuelve, salvo que la pieza lleve `vuelve_plato=si` (el montacargas de La ladera) |
| Vagoneta | Al final de la vía | Como la roca, si no se puede mover. Rota contra su muro es la solución |
| Soga de cesta, cubo o balanza | Se quema | 6 s |
| Tablas de la pasarela | Arden | 6 s |
| Cuerda, seto, muro, columna, árbol, puente | Se queman, se rompen o caen | Nada: gastarlos es lo que pide la sala |
| Jarrón y tinaja | Se rompen una vez | Nada: lo que llevan dentro se puede echar con un hechizo |
| Agua de una pila o un foso | Se vacía | Se vuelve a echar con un hechizo o abriendo el caño |
| Goblin de «El cebo» | Muere antes de encender el brasero | Llega otro a los 4 s, cuando ella no ve el sitio, hasta que se abre el cofre |

Todo lo que no está resuelto vuelve además a su sitio al salir y entrar en el nivel.

## Por mapa

| Mapa | Vuelve solo | Se gasta y no hace falta más |
|---|---|---|
| Cueva de Terra Fina | Barril `cats8`; bloques `cats10_ba` y `cats10_bb`; vagonetas `cats2` y `cats3` | 2 muros, 3 columnas del jefe, 4 raíces, 5 jarrones |
| Bosque 01 | Barriles `cats9` y `cats21` | 2 barriles de pelea, puente torcido y sus 2 cuerdas, 5 setos, 1 muro, 4 jarrones |
| Bosque 02 (`BosqueProto02`) | Barriles `cat5`, `cat10`, `cat13` y `cat20`; rocas `cat5`, `cat6`, `cat8`, `cat13`, `cat21` y `e`; vagoneta `cat12` | 3 barriles de pelea, cuerda `cat11`, puente `e`, árbol `fte_1`, 3 muros, 2 setos, 11 jarrones |
| Bosque 03 (`PuestoLeonardo`) | Rocas `cat3`, `cat14` (tres) y `cat15` (dos); carro del taller | 1 seto, el lino |
| Cueva del Canouro | — | — |
| Monte Sumicio | — | — |
| Gondemunde, patio | — | 2 zarzas |
| Casas | Barril `cat2`; roca `cat1`; contrapeso `cat1` y cubo `cat8` | Soga `cat3`, muro `cat2`, puente `cat7`, 2 tinajas |
| Prisión Moura | Barriles `cat2` y `cat3`; roca `cat6`; goblin de «El cebo» | Tabique `cat2`, 2 raíces, 5 vasijas |
| Torre de Hedra | Pasarela `cat7`; roca `cat2` | Muro `cat2`, trama `cat4`, 2 jarrones |
| La ladera | Barriles `cats2` y `cats4`; rocas `cats1`, `cats2`, `cats3` (dos) y `cats5` (dos); cubo `cats4` | 1 barril de pelea, 2 muros |
| Las terrazas secas | — | — |

## Resultado de la prueba

Pasada del 31/12/2026, sobre la copia de trabajo de ese momento (con cambios de otras sesiones):

| Nivel | Fallos | Nota |
|---|---|---|
| Cueva de Terra Fina, Bosque 01, Bosque 02, Cueva del Canouro, Monte Sumicio | 0 | — |
| Gondemunde: patio, casas, Prisión Moura, Torre de Hedra y terrazas secas | 0 | — |
| Bosque 03 | 0 | Dos salas sin veredicto (abajo) |
| La ladera | 0 | Daba 1, el montacargas; arreglado (abajo) |

Ninguna pieza se queda sin regla de vuelta, y de todas las zonas que se cierran se sale después de guardar dentro y continuar.

### El montacargas de La ladera, arreglado (MS-1135)

Era el único fallo de la primera pasada. Si lo primero que se hacía era empujar la piedra grande, bajaba la rampa, caía en el plato y la plataforma subía vacía. Ya no se podía mover ni volvía sola, y la sala quedaba sin arreglo hasta salir del nivel.

Pablo, el 31/12: «sí, que la piedra vuelva arriba». Ahora vuelve cuando ella se aleja más de 7 casillas, como las demás piedras caídas, y solo en esta sala. Con ella cerca se queda en el plato, así que no la deja caer de la torre del cofre. `prueba_cuestas_ruinas` lo comprueba (5.51 y 5.52), y las dos soluciones siguen valiendo.
En la misma sala, la piedra pequeña se puede sacar al pasillo y desde allí no se devuelve empujando. No es un fallo: queda la solución del muro de tierra, hecha en el motor con la pequeña fuera. La sala pide tierra, que se gana después, en la Torre de Hedra.

### Sin veredicto: dos salas del Bosque 03

En `cat14` y `cat15` hay tantas posiciones de piedras que la búsqueda no se acaba ni con una hora para cada una. Entre las miradas (unas 200.000 y 170.000) ninguna deja la sala sin arreglo, pero no están todas.

### Fuera de la prueba

- Al continuar la partida, el pozo de la Torre de Hedra vuelve seco. Se sale echando agua otra vez (MS-1133).

## Qué no mira la prueba

- Los enemigos: se quitan de la sala, aunque empujan y pesan. «El cebo» tiene su propia prueba (`prueba_gond_cebo.gd`).
- Los jarrones, cajas y barriles como estorbo o como peso mientras se empujan rocas.
- La explosión que aparta una roca pequeña y el haz que empuja una fila entera.
- El tránsito al pantano.

## Cómo se lanza

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File tools\gd_claude.ps1 prueba_sin_salida -ALaVez 1 -Segundos 5400 -Extra "GondCasas"
```

De uno a seis minutos por nivel; la Ladera y los Bosques 02 y 03 tardan de 12 a 30. `explorar=3600` da una hora a cada búsqueda en vez de diez minutos (el Bosque 03 tardó así más de tres horas). Con `romper=barril`, `romper=roca`, `romper=flag`, `romper=empujon` o `romper=muro` se estropea a propósito y tiene que dar fallo.
