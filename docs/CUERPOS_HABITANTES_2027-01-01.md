# Los cuerpos de los habitantes de Terra Fina (1 de enero de 2027)

Encargo de Pablo: *«Dos cuerpos, reutiliza jugadora_intermedia y añade cierta varianza sutil para dar
diversidad. Crea un modelo masculino como base; si lo ves irreconocible como varón creamos el modelo por
Meshy»*. Es la primera pieza del sistema modular de personajes para el pueblo (cuerpo → cabeza → prendas →
tinte → oficio → habitante).

## Veredicto

- **El cuerpo de varón sale de `jugadora_intermedia` y sirve.** Misma malla, mismo esqueleto, mismos clips y
  **toda** la ropa de la jugadora le vale sin ajustar nada.
- **La cabeza no sirve: se lee como una chica.** Hace falta una cabeza de varón de Meshy (pedido abajo).
- **La varianza funciona**, y lo que de verdad distingue a un vecino de otro al tamaño del juego es el
  **color del pelo** y, cuando la haya, la ropa. Las proporciones solo evitan el efecto de clones.

Láminas (las hace `herramientas/captura_habitantes.gd`):

| | |
|---|---|
| ![cuerpos](capturas/habitantes/cuerpos.png) | Arriba la mujer, abajo el varón: frente, tres cuartos, perfil y espalda. |
| ![cabezas](capturas/habitantes/cabezas.png) | La cabeza del varón (tres vistas) y la de la mujer: es la misma. |
| ![varianza](capturas/habitantes/varianza.png) | Ocho vecinas y ocho vecinos con las semillas 1 a 8, sin elegir. La línea marca el alto del cuerpo de partida. |
| ![juego](capturas/habitantes/juego.png) | Los dieciséis al tamaño del juego (100 px por personaje) y ampliados ×3. |
| ![poses](capturas/habitantes/poses.png) | El varón andando, corriendo, hablando y quieto, de frente y de lado. Abajo, el más ancho de hombros que puede salir, con túnica y capelina. |

## Por qué el cuerpo sí y la cabeza no

El cuerpo es forma: se puede medir y mover. `FormaVaron` ensancha la cintura y el tronco, estrecha la pelvis
y los muslos y aplana el pecho y las nalgas. Medido en la malla (alto 1,0, semiancho sin brazos):

| | mujer | varón |
|---|---|---|
| Cintura | 0,061 | 0,079 |
| Cadera | 0,110 | 0,086 |
| Cadera / cintura | 1,80 | 1,09 |

Encima van las proporciones de hueso del varón (`Complexion.CUERPOS`): hombros ×1,22, pecho ×1,05,
cadera ×0,96, cabeza ×0,97 y un 4 % más alto.

La cabeza es dibujo y peinado, y ninguno de los dos se arregla moviendo vértices:

- **La cara está pintada en la textura**: ojos grandes con pestañas, colorete y labios. Cambiar la mandíbula
  no cambia eso.
- **El pelo es una media melena de mechones sueltos de Meshy.** Se probó a recortarlo por geometría (subir lo
  que cuelga y apretarlo contra el cráneo) en dos versiones: la primera dejó mechones sueltos en la nuca y la
  segunda, peor, una maraña sobre las orejas. Se quitó del código.
- **Al tamaño del juego la cabeza lo es todo.** Un personaje mide unos 100 px y la cabeza ocupa un tercio. La
  diferencia de cintura entre los dos cuerpos son 2 px; la silueta del peinado, 25.

## Qué hay que pedir a Meshy

Un personaje de varón completo, en el estilo de la jugadora, del que se usará **solo la cabeza** (cara, pelo,
orejas y cuello), cosida al hueso `Head` del cuerpo que ya tenemos. Se pide entero porque Meshy hace mejor
una cabeza con su cuerpo que una cabeza suelta, y porque así queda la malla por si algún día se quiere un
cuerpo de varón propio.

**Referencia de estilo para el generador de imágenes:** la vista de frente de la mujer en
`docs/capturas/habitantes/cuerpos.png` (arriba a la izquierda).

**Imagen de concepto:**

> Same 3D chibi character style, same body proportions, same head size, same skin tone and same painted
> face style as the reference character. New character: a young adult MALE elf villager with long pointed
> ears. SHORT hair, cropped close at the sides and back, the ears and the whole neck fully visible, a short
> tousled fringe that does not cover the eyebrows, ginger orange hair. Masculine face: thicker straight
> eyebrows, smaller narrower eyes with NO eyelashes and no eyeliner, no blush on the cheeks, no lipstick,
> a slightly wider jaw and chin, calm friendly expression, no beard. Plain cream linen shirt with a small
> collar, plain olive green trousers, brown leather boots. EMPTY HANDS, no props, no hat, no scarf, nothing
> around the neck. Full body, front view, symmetrical A-pose with arms 35 degrees away from the body, palms
> down, fingers apart, legs slightly apart, plain light background, soft even lighting.

Si sale con pestañas o colorete: *"remove eyelashes, remove blush, plain skin on the cheeks"*. Si el pelo
tapa las orejas o la nuca: *"hair much shorter, ears and nape fully uncovered"*.

**Meshy, de imagen a 3D** (con vistas de lado y espalda si las genera):

> chibi male elf villager, short hair, A-pose, empty hands, game character, ready for rig, no props

Nombre al instalar: `habitante_varon_meshy`. Lo que importa al revisarlo:

1. **Pelo corto y pegado**, sin mechones sueltos: tiene que seguir leyéndose con un gorro o un turbante
   encima, y sin pelo bajo el cuello no hay que esconder zonas con cada prenda.
2. **Pelirrojo y piel clara como la jugadora**: el color de pelo y el tono de piel se cambian en el shader
   midiendo el color de la textura (ver abajo); con otros colores de partida hay que volver a medir.
3. **Cuello a la vista**: por ahí se corta.

Con esa cabeza se decide, mirando otra lámina, si hace falta además una **segunda cabeza de mujer** (otro
peinado): ahora todas las vecinas llevan la melena de la jugadora.

## Cómo está hecho

| Archivo | Qué es |
|---|---|
| `jugador/forma_varon.gd` (`FormaVaron`) | La forma del varón: una función del espacio que se aplica igual al cuerpo y a cada prenda. Por eso la ropa no se cuela: lo que mueve a la piel mueve a la tela. |
| `jugador/complexion.gd` (`Complexion`) | Los dos cuerpos, los rangos de varianza, los colores y el sorteo por semilla. `Complexion.crear("varon", 7)` devuelve el `Pj3D` listo. |
| `jugador/pj_3d.gd` | `CUERPO_DE` (qué cuerpo lleva cada habitante), `FORMA_DE` (qué forma), `personaje` (quién es) frente a `id` (qué cuerpo lleva) y `colorear(pelo, piel)`. |
| `presentacion/material_personaje_3d.gd` | El shader de juguete aprende a cambiar el color del pelo y el tono de la piel. Apagado por defecto. |
| `herramientas/prueba_habitantes.gd` | 43 comprobaciones sin ventana. |
| `herramientas/captura_habitantes.gd` | Las cinco láminas de arriba (necesita ventana). |

Decisiones y su porqué:

- **`personaje` y `id` se separan.** Un habitante lleva el cuerpo de la jugadora (`id`), así hereda sin copiar
  nada sus clips, su postura, su zancada y sus manos. Pero lo que es de *ella* se mira por `personaje`: el
  grimorio a la cadera, el atuendo de viaje, el conjunto que no se puede quitar y el rol de jugadora. Un
  habitante nace con camisa, pantalón y botas (`conjunto_int`) y se le pueden quitar.
- **La forma se calcula al cargar, no se guarda en archivos.** Cualquier prenda nueva de la jugadora le vale
  al varón el mismo día, sin pasar por ninguna herramienta. Cuesta una vez por malla y sesión (se guarda en
  memoria). Medido sin ventana: cargar un habitante, 147 ms; el **primer** varón, 444 ms (297 ms de dar forma
  al cuerpo y a su conjunto); los siguientes, 147 ms. Una prenda nueva sobre un varón: 126 ms la túnica y
  86 ms la capelina la primera vez, 3 ms después. Si un día pesa, se puede hornear a `.res` sin tocar a
  quien lo usa.
- **El color va por texel, no por superficie.** El primer intento teñía las superficies `pelo_*` y `piel*`, y
  salían flequillos naranjas sobre melenas castañas y orejas grises: en este modelo las superficies no
  separan pelo de piel, sino «lo que tapa cada capucha» (llevan las orejas), y el flequillo va en la
  superficie de la cara. Se separan por el color de la textura, medido: pelo, saturación 0,88–0,90; piel,
  0,40–0,60; blanco del ojo, menos de 0,2. Entre pelo y piel solo hay un 0,7 % de texels (colorete y labios).
  De paso el pelo puede ser más claro que el original: hay rubio y cano.
- **La varianza va atada.** Cada medida mezcla tres tiradas (estatura, corpulencia y una propia). Con tiradas
  sueltas salían hombros muy anchos con cadera muy estrecha, que se leen como un fallo y no como una persona.

Rangos (±): alto 4,5 %, cabeza 3 %, piernas 2,5 %, torso 2 %, hombros 6 %, pecho 3,5 %, cadera 4 %.
Ocho colores de pelo y cinco tonos de piel, con pesos (`Complexion.PELOS`, `PIELES`).

## Qué se ha comprobado y qué no

- `prueba_habitantes`: 43 de 43. Entre ellas: la jugadora sigue con su rol, su equipo y su conjunto fijo; el
  varón tiene los mismos vértices, superficies y esqueleto; la camisa conserva su holgura sobre la piel; la
  misma semilla da la misma persona; en 400 sorteos por cuerpo nadie se sale de su rango y la media se queda
  en la del cuerpo; el color no llega a la ropa ni a la jugadora, y sigue puesto después de vestir y desvestir.
- **La jugadora se ve igual que antes** con el shader nuevo: mismo color medio (208,2 · 147,7 · 116,8) en una
  lámina de ocho vistas hecha antes y después del cambio.
- **Poses** (lámina): andando, corriendo y hablando no se ve piel que asome ni brazos metidos en el tronco, ni
  con lo puesto ni con túnica y capelina. Son ocho poses quietas, no el movimiento entero.
- **Pruebas que ya existían** (16, sin ventana, en la sesión en la nube):
  - Diez pasan sin fallos con el código nuevo: `vestuario`, `jugadora_base`, `jugadora_intermedia`,
    `marimanta`, `rig_golem`, `rigging_postura`, `rigs_autorig`, `arquero_equipo`, `mixamo_clips` y
    `colisiones_proporcion`.
  - Cinco fallan, y fallan **igual con el código de antes** (se pasaron las dos versiones y se compararon
    línea a línea): `ropa_capa` (6), `rig_chaman` (5), `lab_jugadora` (5), `movimiento_jugadora` (4) y
    `partida` (1).
  - `tercera_pasada_jugadora` se para al escribir su informe en una carpeta que aquí no existe, igual antes
    que después (88 bien y 0 mal hasta ese punto). `correcciones_revision_jugadora` se para por lo mismo;
    esa solo se pasó con el código nuevo (107 bien y 0 mal hasta ese punto).

**Sin comprobar o sin hacer:**

- **No hay ningún habitante colocado en un nivel.** Esto es el cuerpo; falta la capa de oficio (qué prendas y
  qué herramienta lleva cada uno) y la de habitante (nombre, sitio, diálogo).
- **No se ha visto en movimiento ni dentro del juego**, solo en láminas con poses quietas.
- **Solo se ha probado con tres prendas** (`conjunto_int`, `tunica_campana_int`, `capelina_campana_int`). Las
  demás usan el mismo camino, pero no se han mirado una a una.
- **Las pruebas con fallos de antes no se han investigado**: no son de este encargo, pero tampoco se sabe si
  fallan también en el equipo de Pablo o solo en la nube (donde faltan los packs de arte).
- El color solo llega a los personajes con el material de juguete (todos los de `Pj3D`).
