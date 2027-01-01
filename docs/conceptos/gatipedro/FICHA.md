# Gatipedro · ficha de trabajo (27/12/2026)

Origen: paquete `Gatipedro_Terra_Fina.zip` de Pablo (bestiario V1.0, 27/12/2026). Aquí están las nueve láminas (`laminas/`), las dos vistas del
modelo de partida (`modelo/`) y las 54 poses con sus fotogramas (`Eventos_30fps.csv`). Esta página junta las reglas de la ficha, lo que Pablo
decidió el 27/12 y cómo se reparte el trabajo. Los valores de juego son **propuestas de prueba**: todos van en constantes para afinarlos.

## 1. Decidido por Pablo el 27/12/2026

- **Solo captura.** El Gatipedro no muere. El fuego lo asusta (sube su miedo) y no le quita vida. Se le coge dormido, acorralado o
  llevándolo a una jaula, y eso da el premio. (Antes: 45 de vida, caía con dos fuegos medios y era el blanco del tutorial.)
- **La sal es del nivel.** Losas con un montón de sal (`forma=cuenco`) y rayas (`forma=ranura`) ya colocadas en el mapa; Mid no la lleva. El estornudo del gato la disuelve y el fuego la vuelve a secar.
- **Dónde se juega:** una sala de prueba propia (`PtGatipedro`) y además la galería de `CuevaTerrafinaPrototipo01` (sus cinco gatos).
- **Revisión:** todo seguido (animaciones y lógica) y lo revisa al final.

Dado por hecho por Claude (avisado en el chat, sin objeción): el nombre visible es **Gatipedro** y el identificador interno sigue siendo
`gatopedro` (clase `Gatopedro3D`, pieza `gatopedro` de los mapas); cuerno de azabache como en las láminas; goteo y lengüetazo contra Mid
activos en la sala de prueba y en la galería, con interruptor para apagarlos.

## 2. Personalidad

Gato travieso de la leyenda (Cunqueiro): entra donde alguien duerme, gotea agua desde el cuerno para provocar el sueño, se alimenta de la
pesadilla, **camina sobre la lengua** para probar el suelo y la sal lo espanta. No hace daño. Es curioso, glotón, asustadizo y tramposo:
prefiere engañar o huir antes que plantar cara. Saciado, ronronea y se duerme de pie: ese es el momento de cogerlo.

Dirección artística: marfil moteado de crema, ojos ámbar, orejas móviles, cola rizada, lengua ancha y **un único cuerno rígido de azabache**.
Al apuntar inclina el cuello. Con hambre, vientre fino y mirada aguda; saciado, cuerpo redondo y marcha lenta.

## 3. Modelo y clips (contrato entre Blender y el juego)

Modelo nuevo `arte/modelos/gatipedro.glb`, hecho por script desde `arte/modelos/lince.glb` (misma malla, esqueleto Wolf de 51 huesos, 12 clips).
`lince.glb` no se toca: lo sigue usando la mascota del guardabosques.

Añadidos al modelo:

| Parte | Huesos | Para qué |
|---|---|---|
| Mandíbula e interior de la boca | `Jaw` | bufido, bostezo, estornudo, lengüetazo |
| Lengua ancha extensible | `Lengua1`…`Lengua8` | quinto apoyo, lametón, lengüetazo, dormir apoyado |
| Párpados | `Parpado.L`, `Parpado.R` (escala 0 = abierto, 1 = cerrado) | sueño, ronroneo, goteo |
| Ojos de susto | `OjoSusto.L`, `OjoSusto.R` (escala 0/1) | sobresalto, salto |
| Vientre | `Barriga` (escala) | saciado redondo, respiración |
| Pelo erizado | `Erizo` (escala) | falsa pesadilla, susto |
| Cuerno | sin hueso | repintado en azabache |

Clips nuevos (30 fps; los fotogramas son inclusivos desde 1, como en el CSV). Los 12 del lince se conservan con su nombre.

| Clip | Lámina | Fotogramas | Bucle | Notas |
|---|---|---|---|---|
| `Marcha5` | 00 | ciclo (por ajustar al avance) | todo | la punta de la lengua no desliza durante la carga; exporta su curva de avance |
| `Dormido` | 01 | 90 | 61–90 | |
| `Sal` | 02 | 48 | no | si el contacto ya ocurrió, se entra en el 13 |
| `Ronroneo` | 03 | 72 | 37–72 | vientre redondo |
| `Susto` | 04 | 36 | no | salto vertical en 13–23 |
| `Goteo` | 05 | 60 | 31–60 | una gota por vuelta |
| `Lenguetazo` | 06 | 18 | no | contacto en 11–12, alcance 2 m |
| `Estornudo` | 07 | 45 | no | emite en 24–32 |
| `Pesadilla` | 08 | 54 | no | la copia se separa en 35–42 |
| `Alerta` | — | 60 | todo | reposo alerta: orejas arriba, cola quieta, mira |
| `Despertar` | — | 20 | no | despertar brusco desde `Dormido` |
| `Giro180` | — | 18 | no | media vuelta en el sitio |
| `Capturado` | — | 30 | no | forcejeo corto y se encoge |

Carrera: el `Gallop` del lince (lengua recogida, cuatro apoyos). Paseo a cuatro patas: `Walk`.

Cada clip se comprueba con una **hoja comparada**: sus seis poses (fotograma central de cada tramo) junto a la lámina, y otra vez desde la cámara
del juego. Hojas en `hojas/`.

## 4. Conducta (reglas de la ficha de Pablo)

**Cinco valores de 0 a 100.** Hambre (dirige la búsqueda), somnolencia (favorece el descanso), miedo (decide la defensa), reserva de agua
(alimenta el cuerno) y reserva onírica (viene de las pesadillas y paga la copia).

| Miedo | Decisión |
|---|---|
| 0–20 | Curiosidad y exploración |
| 21–40 | Alerta y retroceso |
| 41–65 | Defensa si se cumplen los requisitos de la habilidad |
| 66–85 | Engaño si hay energía y salidas; si no, huida |
| 86–100 | Pánico y carrera hacia un refugio |

**Sumas de miedo, cada una una sola vez por estímulo:** detectar a Mid +10 · Mid se acerca deprisa +15 · Mid inicia un glifo +10 · llama pequeña +30 ·
sal +35 · muro de fuego +60 · impacto directo +90 · acorralado +20. **Baja** 5 por segundo a salvo o 12 por segundo escondido (no se suman).

**Huida (27/12/2026).** Huye de Mid; cuando ya está lejos o la pierde de vista, **se para y vigila** hacia donde la vio; cuando el miedo baja a
curiosidad, vuelve andando. Solo vuelve a huir por algo nuevo (verla cerca con miedo de huida, fuego, impacto o sal). En un callejón sin salida, con
Mid aún lejos, no corre en el sitio: se planta y la mira.

**Orden de interrupción** (gana el número mayor): 100 captura válida · 95 impacto de fuego · 90 sal en la lengua · 85 susto · 80 falsa pesadilla ·
75 huida · 65 estornudo · 60 lengüetazo · 50 goteo · 30 alimentación · 20 ronroneo · 10 sueño. Primero se evalúan las condiciones. Durante el salto
se aplaza la decisión hasta aterrizar. Al salir de una acción se cancelan sus colisiones y emisiones pendientes.

| Secuencia | Cuándo | Efecto y cifras |
|---|---|---|
| 00 Marcha con cinco apoyos | exploración lenta y acecho | en carrera recoge la lengua y vuelve a cuatro apoyos |
| 01 Dormido de pie | somnolencia > 70, miedo < 20, terreno apto, sin amenaza | ruido leve mueve una oreja; ruido intenso lo despierta; Mid puede acercarse en silencio y capturarlo |
| 02 El sabor de la sal | la lengua toca sal (andando o dormido) | +35 de miedo una vez; vulnerable 1 s; recuerda el sitio y busca un rodeo. La sal seca le cierra el paso, ande o corra (ver «La sal es una pared») |
| 03 Ronroneo satisfecho | hambre < 15 tras comer y zona segura | sube la somnolencia, baja la vigilancia; el sonido lo delata; repite hasta dormir o detectar peligro |
| 04 Susto ante el fuego | llama pequeña y repentina = salto; lejana = retroceso; fuego intenso o impacto = huida | tras aterrizar revisa salidas |
| 05 Goteo soporífero | radio 2,5 m | 1 s de preparación y 1 s por gota; máximo 6 s; recarga 8 s; cada gota cuesta 8 de agua y suma 20 de somnolencia a Mid si sigue dentro al caer |
| 06 Lengüetazo | Mid prepara un hechizo a 2 m o menos con línea de visión | sin daño; corta el hechizo 0,4 s; recarga 4 s; se esquiva de lado; el primer obstáculo lo corta |
| 07 Estornudo acuático | tras el susto, solo ante llama pequeña, miedo < 65, agua ≥ 30, sin impacto reciente | alcance 3 m, cono 35°, cuesta 30 de agua, recarga 6 s; apaga, humedece y disuelve sal |
| 08 Falsa pesadilla | miedo > 65, dos rutas válidas, 50 de reserva onírica | una copia 4 s, sin daño, recarga 15 s; en pánico prima correr. Solo el real deja huellas, da sombra, mueve la vegetación, reacciona a la sal (la copia **cruza** la sal seca: es una pista) y suena al pisar |

**Somnolencia de Mid:** 0–24 nada · 25 bosteza · 50 anda más despacio · 75 párpados pesados · 100 duerme 2 s. Fuera del área decae.
La precisión del dibujo no se toca.

**La sal es una pared (decidido por Pablo el 27/12/2026).**

1. Una casilla con sal **seca** no la pisa el gato en ningún movimiento (paseo, vuelta, acecho, comida, retroceso, huida, pánico hacia un refugio,
   aterrizaje del salto). Diluida (casilla mojada) se cruza. Si se seca con el gato encima, puede salir. No bloquea a Mid ni a los hechizos.
2. Para saber si está acorralado y por dónde huir, la sal seca cuenta como pared: sal + Mid sin otra salida = se le puede atrapar.
3. Primer contacto con cada pieza: la secuencia «El sabor de la sal» entera (+35 una vez por sitio, 1 s vulnerable, lo recuerda). Huyendo, frena en
   seco ante ella y la prueba. Paseando no se acerca a probar sal que no conoce si no ve a Mid ni la tiene a menos de 7 u (para que no la gaste a solas).
4. A la que ya conoce, huyendo: frenazo corto y mueca, sin miedo de más, y otro camino. Nunca la cruza ni empuja contra ella.
5. Acorralado por la sal y con agua para un estornudo (30, recarga 6 s), estornuda sobre ella, la diluye y escapa. Contra esto: gastarle el agua o
   volver a secarla con fuego (una bola o flecha de fuego que pase por encima basta). Mientras estornuda acorralado se le puede atrapar.
6. La copia de la falsa pesadilla no reacciona a la sal: la cruza.

**Materiales:** Evita lo caliente. El agua le recarga la reserva y deja huellas al salir de un charco.

## 5. Lo que añade Claude para cerrar el bucle (a validar jugando)

- **Por qué se acerca.** Con hambre busca a Mid: la acecha con la marcha de cinco apoyos hasta tenerla a 2,5 m y gotea. Si Mid llega a dormirse,
  el gato se alimenta a su lado (sin daño), llena la reserva onírica, ronronea y acaba dormido de pie: una de las formas de capturarlo es dejarse hacer.
- **Captura** (tecla de interactuar, a un paso): dormido sin haberlo despertado · durante el segundo de vulnerabilidad de la sal · acorralado sin
  salida (la sal seca cuenta como pared). Y la **jaula**: pieza abierta del nivel que el gato toma por refugio cuando huye en pánico; al entrar se cierra.
- **Ruido:** andar cerca de un gato dormido es ruido leve (mueve una oreja); correr o lanzar un hechizo es ruido intenso (despertar brusco).
- **Rastro:** dos huellas por ciclo de marcha (alternando izquierda y derecha) y la marca húmeda de la lengua en el centro al andar despacio; al salir de una casilla mojada, huellas mojadas.

## 6. Pendiente fuera de esta tanda

Retroceso defensivo, acecho agazapado, alimentación onírica con clip propio, esconderse bajo objetos, asearse el cuerno, jugar con las gotas y fingir
sueño. Los tres puzles de la ficha (la despensa, el farol del dormitorio y las dos sombras) y el viento que dispersa ilusiones.
