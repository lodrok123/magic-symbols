# Cómo se comporta cada forma y cada objeto

Contenido: 1 Formas · 2 Qué no va junto · 3 Objetos que reciben · 4 Aprobado y sin montar · 5 Sin confirmar

Leído en el código el 28/12/2026, **sin jugar**. Las cifras cambian: si una decide tu puzle, vuelve a mirarla en el archivo que se nombra. Cuando no coincidan un documento o la nota de una plantilla con el código, manda el código.

## 1. Formas

Casilla = 2,3 u. Cifras de los glifos en `nucleo/sigils.gd`; el haz, en `nucleo/hechizo.gd`; el vuelo, en `magia/hechizo_vivo.gd`.

| Forma | Hasta dónde | Repetirla | Qué la para o cruza | Para el puzle |
|---|---|---|---|---|
| **Toque** (sello solo) | la casilla de delante, en cruz | no se repite | no viaja | Un golpe. Tierra sola no toca: es una piedra que escuda |
| **Flecha** | 4 casillas | +1 por flecha, tope 8 | La paran pared, seto, bloque, puerta, barril y el primer objeto o enemigo. Cruza murete bajo, agua y vapor. La de fuego cruza el agua del mapa y **solo se apaga en el agua que ha dejado un hechizo** (medido el 01/01/2027; `CRUCES` en `hechizo_vivo_datos.gd`) | Un golpe. No gira |
| **Haz** (`linea_x`) | 2 casillas, fijas (29/12; antes 4) | más fuerte (×1 · ×1,5 · ×2), no más largo | Pared y primer objeto que reaccione. El de fuego cruza matas, setos y enemigos | Un golpe al salir. **Mantenido** (repetir la tecla, hasta 3 s) acumula calor o agua y hiere a quien siga dentro: casi lo único que «dura». Lo que esté a más de 2 casillas de donde cabe la jugadora pide otra forma, o Haz + Rebote |
| **Muro** (`linea_z`) | nace una casilla delante | una casilla más de ancho por raya; con dos o cuatro, la de más sale hacia el lado más cercano, o hacia el libre si ahí hay pared (28/12) | El de agua y el de tierra paran proyectiles; el de fuego no | Fuego 9 s, agua 6, tierra 14, pero da **un solo golpe** a cada objeto: no acumula. Con Flecha, viaja |
| **Pulso** (`raido`) | 4 casillas por glifo, tope 12 | más lejos | Solo viaja por algo que conduzca (agua, vetas) | Sin conductor, solo las casillas vecinas. El de fuego enciende braseros |
| **Rebote** | cada rebote renueva el alcance | hasta 3 rebotes | rebota en lo sólido | Con Flecha y con Haz (hereda los glifos, 26/12). **La manera de doblar una esquina.** Ante un cubo o un brasero en casilla sólida también rebota; el haz, además, lo golpea una vez (medido el 29/12) |
| **Buscar** | ve a 6 casillas | cono de ±60°, ±90°, ±120° | **No mira si hay pared en medio**: gira hacia lo tapado y choca | Solo persigue enemigos y braseros **apagados**, el más cercano. No busca cuerdas, cera ni barriles. No alarga el vuelo. Con Flecha y con Haz: el haz no se curva, sale entero hacia el blanco, y cada tramo tras un rebote vuelve a buscar |
| **Suelo** | a tus pies; con Posición, donde apuntes | con Flecha, fila de 2 + 1 por raya, tope 5 | se corta en agua, vacío o pared | Fuego y agua esperan 20 s a que los pise un enemigo. **No enciende un brasero por estar al lado**; sí cuando un enemigo lo hace saltar. Tierra: escalón, o losa sobre el vacío |
| **Carga** | igual | 1 s de espera más y más potencia, hasta 3 | | Ningún objeto nota la potencia, salvo que el toque de agua echa más |
| **Posición** | 3 casillas, y bajo los pies | | pasa sobre un muro bajo | Pide suelo libre |

Hay salas con interruptores propios (haz mantenido en la Tapadera): lo que veas ahí no vale en la ruta.

## 2. Qué no va junto

Haz y Muro, nunca. En la ruta, dos Formas distintas tampoco (haz, muro, crecer, altura). Máximo, los huecos de esa etapa.

Ojo con los nombres: en el código `pulso` es **Crecer** y `raido` es **Pulso**.

## 3. Objetos que reciben

| Objeto | Lo cambia | No lo cambia | Dura · contagia |
|---|---|---|---|
| **Brasero, farol** | cualquier golpe de fuego; el agua lo apaga | otro brasero, la explosión | hasta que lo apaguen · no prende cuerdas ni cajas; sí seca lo mojado a 1,6 casillas |
| **Brasero de mecha** (`por_hierba`) | hierba o seto ardiendo, explosión, gas | con `solo_mecha`, ni flecha ni pulso | siempre · prende un barril cercano |
| **Cuerda** | un golpe de fuego, o un seto o tronco ardiendo al lado | un farol encendido | mojada, el primer golpe solo la seca |
| **Cera** | **solo haz de fuego mantenido**; el agua la cuaja | flecha, toque, muro | el calor se escapa en cuanto paras; fundida, siempre |
| **Leña o algo mojado** | dos golpes de fuego, o haz mantenido | un golpe solo | mojado 12 s |
| **Seto, tronco** | fuego | sano: agua, tierra, viento | arde unos 4 s y **contagia** a cuerda, mecha, hierba y vecinos |
| **Barril** | fuego, explosión, algo ardiendo | mojado; un brasero normal | mecha de 1 a 4 s; explota a algo más de una casilla |
| **Caja, jarrón** | un golpe los rompe; el toque llena o vacía el jarrón | | la caja ardiendo contagia |
| **Pila, embudo** | cualquier golpe de agua | fuego, tierra | una vez, salvo `rearme` |
| **Cuenco de cerrojo** | suma agua; pierde poco a poco | | con flechas hacen falta 5 seguidas |
| **Cubo** | según `dosis=` o `chorro=`; de serie el agua no lo llena | | el fuego le quema la cuerda |
| **Vaso con marca** | la profundidad del agua en su casilla | el hechizo en sí | mientras se cumpla |
| **Placa de peso** | tierra, barril, caja, jarrón lleno (1); enemigos (1 a 3) | la jugadora y los hechizos que pasan por encima | mientras pese |
| **Muro agrietado** | golpe de tierra, explosión, o fuego y después agua | fuego solo | al rojo 8 s; roto, siempre |
| **Bloque de hielo** | solo el viento lo mueve | fuego, agua, tierra | |
| **Roca pequeña** | empujarla, viento, haz de tierra, explosión, una cuesta | flecha, toque o muro | |

## 4. Aprobado y sin montar

De las reglas del 22/12 (`DECISIONES_VIGENTES.md`, apartado 2), solo está el peso de caja y jarrón. Faltan **la cera con cualquier fuego que dure** y **que una llama prenda lo que toca**. Un puzle que las necesite lo dice en `falta`; hasta entonces, la cera obliga a usar el haz.

**Medido el 01/01/2027, al idear puzles de los bosques:** Flecha + Buscar gira tan deprisa que casi va recta: no sirve para dar un rodeo. Haz + Rebote + Buscar estropea lo que Haz + Rebote ya resuelve. Dos lanzamientos de Pulso no suman alcance. Un contrapeso quemado se mira con `cp.tira`, no con `cp.rota`. Una gotera sobre la leña apaga el haz según el momento: no vale para leña «siempre mojada».

## 5. Sin confirmar

Mídelo si tu puzle depende de ello: si el muro o el toque alcanzan algo detrás de una pared; cuánta agua echa un haz sin mantener; si el fuego derrite el suelo helado.
