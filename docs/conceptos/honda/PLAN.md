# Honda y goblin hondero

Ficha: `ficha.json`. Lámina: `lamina.png` (honda y tres piedras, 28/12/2026). `goblin_hondero_referencia.webp` es la primera lámina del goblin; el modelo que manda es el que hizo Pablo después en Meshy.

## Qué es y dónde se usa

La honda del goblin hondero, con sus piedras. Va dentro del esqueleto del goblin (`arte/modelos/goblin_hondero.glb`, id `goblin_hondero`): huesos `honda_*` colgados de la mano derecha, así un solo clip mueve cuerpo, cuerda y piedra. Aún no hay comportamiento de combate ni sala.

## Qué manda si la lámina se contradice

- La vista única de la lámina manda en todo: medidas, curva de la cuerda, posición de las puntadas y colores.
- Lo que no enseña (la espalda de la bolsa, el nudo por detrás) sigue la forma de delante.
- La sombra del suelo ensucia el contorno por abajo: ahí no se mide.

## Medidas

414 px de lámina = 1 unidad de la escultura. En la mano va a 0,68 en los tres ejes, para que doblada no arrastre por el suelo.

## Partes y quién las hace

| Archivo (`herramientas/blender/honda/`) | Qué hace |
|---|---|
| `honda.py` | La escultura, paramétrica: con `det` menor que 1 da la malla ligera |
| `hornear.py` | Malla de juego (15 400 triángulos), atlas de 1024 con color, normales y ORM; `honda.glb` y tres `piedra_honda_N.glb` en `output/honda/juego/` |
| `hondero.py` | Mete la honda en el esqueleto de Pablo y hornea Idle, Walking, Running y DisparoHonda. La honda es una cuerda simulada; el cuerpo, claves con cinemática inversa |

## Rondas

1. r1: fallo en los polos de las piedras. Corregido.
2. r2 y r3: colores a la lámina, nudo lleno, vetas finas. El crítico sin contexto da un 7: trenza de mechones, piedra de la bolsa en cúpula y puntadas rectas que rompen el contorno.
3. r4: retocar los seis cabos no arregla la trenza.
4. r5: cambio de método, trenza de rombos tallada en un tubo. Piedra con contorno propio, puntadas inclinadas y metidas, interior más oscuro, lazo más grueso.
5. r6 y r7: nudo sin muñón, bolsa sin rendija bajo el borde, malla ligera de 28 600 a 15 400 triángulos.

Parecido de silueta de la malla de juego: bolsa 0,91, nudo 0,91, lazo 0,89 (el lazo pierde por la sombra del suelo). La cuerda, 0,94 en la escultura.

## Diferencias que se quedan y por qué

- El interior de la bolsa es 1,34 veces más claro que en la lámina: ahí la oscuridad es sombra pintada, y en el juego la pone la luz.
- Los rombos de la trenza salen más regulares que los pintados.
- El nudo tiene los lóbulos algo más sueltos que en el dibujo.

## El disparo (storyboard de Pablo, 28/12/2026)

Lámina: `disparo_storyboard.webp`. Hoja: `disparo_comparada.png`, con `herramientas/blender/honda/comparar_disparo.py`. Sustituye al primer disparo, que se hizo sin lámina (honda cargada en reposo y giro al lado de la cabeza).

| Viñeta | Segundo | Qué manda |
|---|---|---|
| 01 Saca la piedra | 0,50 | La derecha en el zurrón; la honda, vacía, cuelga de la izquierda |
| 02 Carga | 0,94 | Bolsa abierta en la palma izquierda, la derecha pone la piedra |
| 03 Tensa | 1,32 | Zancada, la derecha atrás con los dos cabos |
| 04 Gira | 1,36 a 2,35 | 2,75 vueltas por encima del pelo |
| 05 Suelta | 2,35 (pose a 2,44) | Brazo estirado al frente, un cabo libre |
| 06 Recupera | 2,81 | Agachado, honda extendida en el suelo |

El clip dura 3,30 s. En reposo, andando y corriendo la honda va vacía.

Rondas: r1 y r2, poses y honda que cuelga; r3, la bolsa se pliega con dos huesos (`honda_ala1` y `honda_ala2`); r4 y r5, mano en el zurrón, piedra visible y lazo ceñido; r6, tras el crítico sin contexto (un 6): brazo estirado en 05, giro por encima del pelo en 04 y honda extendida en 06.

Diferencias que se quedan:

- **04, la mano queda más baja:** en la lámina llega a la coronilla y aquí a unos 15 cm por debajo. El brazo del modelo mide 0,33 hasta el puño y el dibujado, 0,43. Alargarlo sería deformarlo.
- **03, la honda es más corta:** del puño a la bolsa hay menos distancia que en el dibujo, que la pinta de distinto largo en cada viñeta. Manda la lámina de la honda.
- **02, la cuerda cuelga en V y hasta la espinilla,** no en U hasta el suelo, por lo mismo.
- **05, la bolsa sube más que la cuerda dibujada:** es el latigazo de la simulación; a los 2,52 s ya va horizontal.
- La estela del giro y los puntos de la trayectoria no están: van con el comportamiento de combate, que no está hecho.

## Las piedras, de principio a fin (28/12/2026, Pablo: «integra las piedras para todo el recorrido»)

- `piedras.py` junta las tres de la lámina en `arte/equipo/piedras_honda.glb` (42 KB, sin textura propia: usan el atlas de la honda).
- `jugador/piedras_hondero_3d.gd`: asoman las tres en el zurrón, como en la lámina del goblin; la que coge falta de él y es la que va en la mano y en la honda. Una distinta por tiro.
- `objetos/piedra_honda_3d.gd`: vuelo en arco, choque con muros, bote, rueda, espera 1,2 s y se hunde. Sin daño.
- En vuelo crece ×1,7 (uniforme) para que se lea con la cámara del juego.
- Queda: la bola gris del modelo de Meshy sigue en el fondo del zurrón y asoma cuando falta una piedra. La estela es blanca azulada, no amarilla como en la viñeta 05 (regla de Pablo).
