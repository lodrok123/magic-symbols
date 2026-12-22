# Plan: que la FORMA del hechizo cambie lo que pasa (21/12/2026)

**Encargo de Pablo (21/12).** Un mundo reactivo que invite a probar. Funciona si el jugador se pregunta «¿qué pasa si hago…?». No basta con que algo reaccione: tiene que responder distinto según la forma del hechizo. Los cuatro elementos principales, con énfasis en los de la demo.

**Estado.** F1 y F2 están montadas y se prueban en el muestrario:

```
E:\magic-symbols\tools\probar_muestrario_reactivos.cmd formas
```

## 1. Qué había (medido en el motor)

`herramientas/escenario_matriz_formas.gd` lanza cada forma contra cada pieza, por el mismo camino que el juego, y apunta qué cambia. Con fuego, antes de tocar nada:

| Pieza | toque | flecha | haz | haz sostenido | muro quieto |
|---|---|---|---|---|---|
| Brasero apagado | enciende | enciende | enciende | igual que haz | enciende |
| Brasero encendido | nada | nada | nada | nada | nada |
| Seto, tronco | arde | arde | arde | igual que haz | arde |
| Barril | **nada** | explota | explota | igual que haz | **nada** |
| Jarrón | **nada** | se rompe | se rompe | igual que haz | **nada** |
| Caja | **nada** | arde | arde | igual que haz | **nada** |
| Seta | **nada** | se asa | se asa | igual que haz | **nada** |
| Colmena | **nada** | se quema | se quema | igual que haz | **nada** |
| Nido, ramas | **nada** | se queman | se queman | igual que haz | **nada** |
| Árbol | nada | nada | nada | nada | nada |

Tres problemas:

1. **Ninguna de las 17 piezas distinguía la forma.** Cambiaban décimas de segundo, no el resultado. Probar otra forma no enseñaba nada nuevo.
2. **El toque y el muro quieto no hacían nada en siete piezas.** El primer hechizo que tiene la jugadora (fuego sin glifos) fallaba en silencio contra jarrones, barriles y cajas. Eso enseña a no probar.
3. **«El haz calienta» (18/12) solo se cumplía en la cera.** Sostenerlo sobre todo lo demás era perder tinta.

Los otros elementos:

- **Agua:** apaga con cualquier forma. Jarrón y caja se rompen con flecha, haz o muro que avanza. Al barril encendido no lo apagaban ni el toque ni el muro quieto.
- **Tierra:** rompe jarrón y caja, tira el panal y sacude el nido. No distingue forma.
- **Viento:** lo mismo que la tierra, más las esporas de la seta. No distingue forma.
- El 21/12 otra sesión está pasando seto, tronco y barril a la tabla de materiales (moja, astilla, escarcha). Eso añade respuestas **por elemento**. Este plan añade las respuestas **por forma**, y se montan una encima de la otra.

## 2. La regla

Una sola frase por forma, la misma en todas las piezas. Si se aprende con el jarrón, sirve para la colmena.

| Forma | Qué significa | Cuándo se tiene |
|---|---|---|
| **Toque** (sello sin glifos) | **Con cuidado**: carga, llena, ahúma, prende despacio | Desde el primer minuto |
| **Flecha** | **Golpe**: rompe, prende, explota | Desde el primer minuto |
| **Haz sostenido** | **Calor que se acumula**: acelera, seca, aviva, se pasa | En la cueva |
| **Muro** | **Zona**: alcanza todo lo que pilla | En la cueva |
| **Pulso** (raido) | **A todo alrededor**, flojo | Más tarde |

Amplía lo ya decidido el 18/12 («la flecha golpea, el haz calienta») y la propuesta de usos de formas; no lo cambia.

## 3. Lo montado

### F1 · Ninguna forma falla en silencio
El toque y el muro quieto ya llegan a jarrón, caja, barril, seta, ramas, colmena y nido.

### F2 · Ocho piezas con respuesta por forma

| Pieza | Toque de fuego | Flecha de fuego | Haz de fuego sostenido |
|---|---|---|---|
| **Jarrón** | Se llena de **brasas**: alumbra, se coge y, al romperse, prende la casilla | Se rompe | Se rompe |
| **Barril** | **Mecha larga**: 3,2 s | 1,6 s | 0,4 s |
| **Barril pequeño** | 4,4 s: da tiempo a cogerlo y lanzarlo | 2,9 s | 0,8 s |
| **Colmena** | La **ahúma**: cae el panal, sin enjambre ni veneno | Arde: veneno y sin panal | Arde |
| **Brasero** | Se enciende | Se enciende | Se **aviva**: alumbra de 3,0 a 5,1 u durante 20 s |
| **Seto y tronco** | Arden | Arden (3,9 s) | Se consumen en la mitad (1,8 y 2,0 s) |
| **Seto mojado** | Solo lo seca | Solo lo seca | Lo seca **y** lo prende de una vez |
| **Caja** | Arde | Arde (3,0 s) | 1,1 s |
| **Seta** | Asada | Asada | Asada y, si sigues, **carbón** |

Con agua: el toque **llena de agua** el jarrón; en uno de brasas las apaga, y el fuego sobre uno de agua la evapora. El toque apaga también la mecha del barril.

La previsión del hechizo nombra cada caso antes de lanzar (llena, mecha larga, ahúma), así que se puede descubrir apuntando.

**Preguntas que abre en la demo solo con fuego:** ¿puedo llevar fuego en un jarrón hasta donde no llega la flecha?, ¿me da tiempo a lanzar el barril?, ¿puedo sacar la miel sin que me piquen?, ¿y si dejo el haz un poco más?

### Qué no cambia
- Lo que hacían la flecha y el haz sin sostener. Las variantes son del toque y del haz sostenido.
- La tabla de materiales y los contenidos de jarrón de los mapas (resina, agua, baba, humo).
- Ningún mapa ni plantilla de puzle.

## 4. Siguientes fases (sin montar)

| Fase | Qué | Depende de |
|---|---|---|
| **F3** | **Que se vea que hay algo que probar.** Un ejemplo sin texto por nivel: un jarrón de brasas ya puesto junto a un seto, una colmena humeando sobre una hoguera | Que Pablo dé por buena F2 |
| **F4** | **Hierba por forma.** Hoy, según el código, prende y se propaga igual con cualquier forma (no lo he medido). Propuesta: el toque quema solo su casilla (cortafuegos); la flecha propaga. Es la pieza más abundante de la ruta: unas 840 casillas en Bosque 02 y 770 en la cabaña | Respuesta de Pablo |
| **F5** | **Agua y tierra por forma**, para después del Canouro. Agua: toque llena, flecha empuja, haz sostenido inunda. Tierra: flecha golpea, muro tapa, suelo sostiene. Árbol: la flecha lo sacude y cae algo | Tabla de materiales terminada |
| **F6** | **Recordar lo descubierto.** El libro verde apunta cada variante la primera vez que sale | F2 aceptada |
| **F7** | **Viento por forma** | Cuando el viento entre en la ruta |

Los puzles que usen estas variantes pasan antes por el laboratorio de conceptos, como siempre.

## 5. Riesgos

- **Atajos en puzles.** Un jarrón de brasas lleva fuego a sitios que antes pedían rebote o antorcha. Coincide con el criterio del 21/12 (varias soluciones), pero puede saltarse alguna lección. Hay que mirarlo en los niveles con jarrón y seto cerca. Si molesta en un sitio, se quita ese jarrón, no la regla.
- **El toque ahora golpea más cosas.** Un barril pegado a un brasero se puede prender sin querer. La mecha larga da margen para apartarse.
- **Tinta.** El haz sostenido gasta más: acelerar tiene precio, y así debe ser.

## 6. Cómo saber si funciona

Cada variante escribe `variante_forma` (objeto, gesto, efecto) en el registro de la partida. Tras un playtest se mira:

- cuántas variantes distintas descubre cada persona sin que se las digan (objetivo: 3 en la cueva);
- si repite una pieza con otra forma **después** de ver la primera respuesta. Esa es la señal de que se ha hecho la pregunta;
- qué variantes no descubre nadie: esas necesitan F3.

## 7. Comprobación

- `herramientas/prueba_formas_interaccion.gd`: todo lo de la sección 3, lanzado por el camino real.
- `herramientas/escenario_matriz_formas.gd -- <elemento>`: la matriz. Antes y después en `output/matriz_formas/`.
- Capturas: `docs/capturas/formas_2026-12-21/`.
- Para quien programe: `Materia.gesto(h)` dice la forma; `HechizoVivo.GRUPO_TOCABLE` mete una pieza en el alcance del toque y del muro; `calentar(segundos, elemento)` recibe el haz sostenido.
