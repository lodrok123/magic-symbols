# Guerrero de la tapadera

Ficha: `ficha.json`. Lámina: `3.webp` (tres cuartos, frente y espalda). Pablo, 28/12/2026: «Te paso la lamina de concepto para el guerrero con el escudo de metal para diferenciarlo».

## Qué es y dónde se usa

El goblin espadachín que lleva la tapadera de cobre. Hoy usa el mismo cuerpo que el guerrero normal (`goblin_warrior_chibi`) y no se distinguen. La tapadera ya está hecha y aprobada (`arte/meshy/piezas/goblin_tapadera.glb`): **no se rehace**. Nuevo: el cuerpo entero y la espada mellada.

## Qué lo hace ser este y no el guerrero de siempre

- Más **ancho y robusto**: torso de tonel, brazos y piernas gruesos, cuello corto.
- Cabeza **rapada** con una cresta corta de ocho o nueve mechones gordos peinados hacia su izquierda; el rapado es marrón claro, con degradado al verde en las sienes y la nuca.
- **Chaleco azul petróleo cruzado**, con cantos gastados más claros, solapas, un botón de latón, parches y puntadas; cinturón de cuerda trenzada.
- Orejas enormes casi horizontales, rosas por dentro. Cejas gordas en V. Dos colmillos que suben desde el labio de abajo.

## Qué manda si la lámina se contradice

- **Medidas:** frente y espalda. El tres cuartos solo para el carácter, el grosor de las cosas, la espada y el pelo por arriba.
- **Cámara:** mira unos 5° desde arriba (los dedos de los pies caen más bajos que los talones). Ya está en la ficha y en `F()`.
- **Boca:** la del frente (cerrada, casi recta, comisuras un poco hacia arriba). La sonrisa torcida del tres cuartos es un gesto.
- **Manos y antebrazos:** de frente caen a 262 px del centro y de espalda a 243. Manda la media (unos 253).
- **Asimetrías que son de verdad:** cruce del chaleco, botón, nudo de la cuerda y parches. La espalda enseña los mismos parches del pantalón (ocre a su derecha, verde a su izquierda) dando la vuelta al costado. Cara, orejas, brazos, piernas y pies, simétricos.
- **Profundidad:** la lámina no enseña el perfil. Manda `bulto.py`, y para nariz, frente, oreja y pie el perfil del guerrero actual (`arte/modelos/goblin_warrior_chibi.glb`, misma familia y mismo dibujante).

## Medidas

Z arriba, pies en z = 0, mira a **-Y**, su izquierda es **+X** (a la derecha de la imagen de frente). Alto total 1,70, el mismo del guerrero actual. 414 px por unidad.
`from bulto import F, u, ART` : `F(px, py, y)` pasa un píxel de la vista de **frente** más su profundidad a 3D; `u(px)` pasa un largo; `ART` son las articulaciones. Para la espalda, `px_frente = 921 - (px_espalda - 1472)`.
Las formas de `bulto.py` (`cabeza`, `torso`, `brazo`…) son el punto de partida y la frontera; el detalle y el contorno fino los pone cada parte.

## Partes y quién las hace

| Parte | Archivo | Qué lleva | Frontera |
|---|---|---|---|
| cabeza | `cabeza.py` | cráneo, cara, ojos, cejas, nariz, boca, colmillos, orejas, rapado, pelo y cuello | El cuello baja hasta py 345 y se abre un poco: el chaleco y la camisa lo tapan desde py 300 |
| torso | `torso.py` | chaleco con solapas y faldón, camisa con sus dos mangas rotas, botón, parches, puntadas, cuerda con nudo y borlas, escote de piel | Las mangas de la camisa son suyas y tapan la raíz del brazo. El faldón acaba en picos entre py 515 y 552, separado del pantalón |
| brazos | `brazos.py` | brazos, vendas, cuero, manos (**tres dedos y pulgar**: contado ampliado en las cuatro manos y en el puño) y, aparte, `espada.py` con la espada | El brazo entra en la manga hasta el hombro (`ART["hombro"]`), redondeado |
| piernas | `piernas.py` | pantalón con parches y bajo roto, piernas, vendas, tiras de cuero, sandalia y pies | La cintura del pantalón sube hasta py 455, metida bajo el faldón y la cuerda |

Reglas de todas: dedos separados entre sí y del muslo; nada estirado en un solo eje; cada pieza de ropa con grosor de verdad en los cantos; estilo de cuento, formas grandes que se lean a tamaño de juego; colores por nombre de la ficha.

La postura es la A de la lámina, que es la del guerrero actual: así sirven sus huesos y sus clips.

## Rondas

- Bulto r1: silueta 0,90 de frente y 0,87 de espalda. Hombros del chaleco estrechos, brazos gordos arriba, manos anchas de espalda.

- Partes r1 (montadas): silueta 0,95 de frente y 0,93 de espalda. Colores mal cogidos en la ficha (canto del chaleco sobre la borla, pantalón en sombra): corregidos. A corregir: trenza y nudo, canto gastado con medio tono, azul algo gris, tiras de cuero del pie fundidas.

- Montaje r1 (cuerpo entero): silueta 0,950 de frente, 0,935 de espalda y 0,976 en la cara. Piernas, brazos y espada, cerrados. A corregir: pelo por arriba y costados (gajos con pico, un solo flujo), rosa de la oreja, canto gastado que parece pelo, verde de la piel algo amarillo.

- Torso t3, cerrado: el canto gastado se rehizo por umbral (filo liso, tono medio, desconchón nítido) y dejó de parecer pelo; aguada en solapas y franja.

- Montaje r2 + crítico sin contexto: 7,5 (frente 8,5, cara 8, espalda 8, ángulos libres 6,5, desde arriba 7, espada 7,5). Se le hace caso en: parche lateral del pantalón, puntas del pelo, boca de una línea, nariz, talón de la sandalia, ondas del bajo (las rajas las pedí yo por error), guarda maciza de la espada, vendas de los brazos, nuca, grano en las sombras y costura de la espalda.

- Brazos, espada y piernas, cerrados tras la crítica. El punteado de las sombras era ruido de EEVEE con pocas muestras (se quita con `muestras=256`), no de la malla.

- Montaje r3, escultura cerrada: 0,950 de frente, 0,934 de espalda y 0,974 en la cara. Pelo con mechones de punta suelta, boca de una línea, cuello sin escalón, costura de la espalda y mangas rotas de verdad. Borrador del esqueleto: se corrige el pantalón al agacharse, el pulgar en la guarda, las vendas y el brillo de la tela.

- En el juego, primera vuelta: salía amarillo por el tinte cálido de serie de los goblins (Combate3D); con gris 0,87 cae sobre la lámina. Crítico sin contexto sobre las capturas: 7 (cara, silueta y pelo 8,5; color 6; volumen 5,5; brazo del escudo 4,5). Se corrige: sombra y contraste pintados en la textura (el juego usa luz plana), correa y hebilla de la tapadera a la medida de su antebrazo, y mano izquierda cerrada al recogerla.

- En el juego, segunda vuelta: sombra pintada en la textura, colores de tela y cuero medidos contra la lámina, mancha de la axila quitada, espada gris acero, y correa, hebilla y mango de la tapadera a la medida del brazo. Crítico nuevo sin contexto: 8 (cara y orejas 9; silueta, pelo 8,5; ropa y tamaño de juego 8; color 7,5; mano y espada 7-7,5; volumen 6,5; uniones 6), «pasa para la cámara del juego, nada imprescindible». De lo suyo se corrige el tono de la piel (medido: igual de clara, pero 7° más verde) y el fondo pardo de la manga.

- Al cambiar una textura: Godot no reescribe las que ya sacó del GLB. Hay que borrar las sacadas **y** `.godot/imported/<nombre>.glb-*` antes de importar; si el GLB no ha cambiado, borrar solo las texturas deja la pieza sin cargar (la espada desapareció una tanda).

## Diferencias que se quedan y por qué

- Nudo de la cuerda: los lóbulos de arriba son bolas alargadas y no vueltas de cordón que se abrazan (dos rondas; límite del método).
- Tiras del empeine: la de debajo acaba más gruesa por fuera; las vendas se cruzan de forma más regular.
- Manos: la lámina las dibuja más abiertas de frente que de espalda; se usa la media.
- Parche ocre del costado: de frente y de espalda asoma 5-7 px en vez de 4; de perfil tiene que ser un parche y no una tira, y la lámina no enseña el perfil.
- Espada: entre el acero y el ribete de la guarda queda un labio gris.
- Pelo por detrás: la lámina tiene cinco gajos largos; aquí hay otra fila de puntas cortas encima, que es la que da los picos de perfil y desde arriba.
- Hombro de la manga: sube unos 6 px más antes de caer; bajarlo obliga a mover el hombro del brazo. Su punta es simple y en la lámina es doble.
- Sombra bajo la barbilla, más suave a propósito: se suma a la luz del juego.
- Venda alta del brazo del escudo: con el codo doblado su boca se separa de la piel y se ve que es un tubo. Es malla y pesos; solo se ve de cerca y por detrás.
- Sisa del mismo brazo: con el brazo adelantado queda un desgarro triangular por el que asoma el chaleco. Igual: solo de cerca.
- Garabato oscuro en el costado del faldón, donde dos paños casi se tocan.
- Hoja: las muescas y el óxido son algo más finos que en la lámina.
- Los parches del pantalón se estiran en rombo cuando levanta el muslo.
- Al recoger la tapadera, sube un instante separada de la mano, igual que la de madera; al acabar el golpe, la mano cruza la cara.
- La mueca torcida de la vista de tres cuartos no está: la boca es la de la vista de frente, y la cara no cambia de gesto.
- Dedos: tres y pulgar, los de la lámina, no los seis de los otros goblins.
