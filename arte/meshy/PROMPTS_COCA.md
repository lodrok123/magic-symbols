# La Coca de Redondela (27 de noviembre de 2026)

Jefe de la Cueva del Lago Termal (DC-04 de `docs/INVENTARIO_MONTE_SUMICIO.md`). Serpiente de agua. Para la historia es la
**amiga de la Moura viajera**, encantada en forma de serpiente: no muere, se calma.

**Elementos disponibles en esa parte: fuego, agua y tierra.** Ni rayo ni hielo.

## 0. Diseño

**Aspecto (Pablo, 27/11: «es un monstruo, tiene que aparecer aterradora y es un jefe»; lámina nueva del 28/11):**
`arte/meshy/referencias/coca_concepto_v4.webp` (alas plegadas, boca cerrada, escudo craneal) y
`coca_concepto_v4_alas_abiertas.webp` (alas abiertas y boca abierta). Sustituyen a la turquesa `coca_concepto_v1.webp`, que
se fundía con el agua. Serpiente de agua **alada** (la Coca gallega es un dragón con alas), de escamas verde oliva grandes
como hojas y placas beige facetadas, como de piedra, en el vientre, los cuernos, las púas del lomo y los huesos de las alas;
ceño marcado y ojo ámbar de pupila vertical. Durante el combate no hay nada amable en ella. Las únicas pistas de quién es son
**la anilla dorada en el cuerno izquierdo**, igual que las del pelo de la Moura, y la runa. El cambio llega solo al final:
en `calma` pliega las alas y la pupila se redondea.

**La runa: ᛃ Jera, en el escudo craneal.** Una única escama enorme en la coronilla, del mismo beige facetado que el vientre:
forma de cometa (ancha entre los ojos, estrecha hacia la nuca), sin borde, con los cuernos naciendo de su contorno. Es
anatomía, no una incrustación (el medallón redondo con aro se descartó: parecía un plato pegado). Desde la cámara del juego
es lo que más se ve, y varada mira hacia arriba. La jugadora ya conoce la runa como «Vuelve» (el glifo de retorno); en el
futhark es el ciclo, lo que regresa. Dos mitades que giran una sobre otra sin tocarse: serpiente y persona. Apagada mientras
está en el agua; se enciende cuando queda en seco (grietas ámbar en la piedra), y es su único punto débil. Al vencerla la
runa da media vuelta y ella se calma.
(Interpretación de «compatible con la transformación»: sirve para el momento en que vuelve a su forma. Alternativa si el
encantamiento es una maldición: ᛈ Perthro.)

**Combate:**
- **En el agua es invulnerable.** El agua le resbala y el fuego se hace vapor en las escamas mojadas (golpe sordo, C20).
- **Emerge por pozas** del lago, de una en una; entre ataques se hunde y cambia de poza.
- **Ataques, con aviso:** chorro a presión que empuja en línea, y coletazo que barre la orilla.
- **La ventana: dejarla en seco.** Varada, la runa se enciende unos 4 s y recibe daño de todo.
- **Evita la condición:** escupe agua sobre los bloques de tierra para deshacerlos (tierra + agua = barro), así que hay que
  tapar mientras ataca.
- **Tres soluciones, con fuego, agua y tierra:**
  1. **Tierra:** tapar las pozas hasta que emerja por la única que queda, que es un bajío: sale medio cuerpo fuera y queda
     varada. Se tapan con **tierra + suelo + flecha** desde la orilla (una losa sobre la poza; Pablo, 28/11), no con el muro
     de la línea vertical ni con las púas de la horizontal.
  2. **Fuego:** las pozas pequeñas se secan con fuego sostenido (vapor, la reacción que ya existe). No la daña, pero una
     poza seca no la puede deshacer con barro. Si asoma por una poza que se está secando, queda varada.
  3. **Agua:** devolverle el chorro con la protección de agua (el reflejo de X10): el empuje la saca a la orilla. Si X10 no
     está hecho, esta tercera pasa a ser una compuerta de la sala que baja el nivel del lago un rato.
- **Fases:** con cada tercio de vida inunda una pasarela (agua honda) y hay una poza menos en seco.

**Qué reutiliza:** la mámoa del mouro (fuente que se tapa), agua honda, estados del suelo, el chorro de la trampa dragón,
avisos de ataque y presentación de jefe.

---

## 1. Imagen de concepto

**Ya hay lámina de estilo:** `arte/meshy/referencias/coca_concepto_v4.webp` (Pablo, 28/11). Vale para la cara, el escudo
craneal, las escamas, las púas, la cola y la paleta. **No vale para generar el 3D:** enroscada, las vueltas se funden en un
bloque. De ella se sacan cuatro imágenes, una por pieza, con la lámina como referencia:

> Same creature, same style, same colours and same fierce face as the reference. ONLY the head and neck, NO wings. The
> neck is perfectly STRAIGHT and VERTICAL like a column rising from the ground, side view, mouth closed. On the crown of
> the skull the large beige kite-shaped head shield scale, plain and empty, with the beige horns growing from its edge; one
> thin gold ring on the left horn. The olive-green scales on the neck lie FLAT against the body (not raised), beige belly
> plates on the front. The neck ends in a flat cut at the bottom. Plain light background, soft even lighting.

> Same creature and style as the reference. ONLY one segment of the body, shaped as a single ARCH like a bridge, side
> view, big raised leaf-like olive-green scales on top with a row of beige spikes along the ridge, beige belly plates
> underneath, both ends cut flat at ground level. Plain light background.

> Same creature and style as the reference. ONLY the tail, straight and vertical, tapering to a hooked tip, olive-green
> scales with a row of beige spikes, base cut flat. Plain light background.

> Same creature and style as the reference. ONLY one wing, fully OPEN and FLAT, seen straight from the front like a fan:
> thick beige stone-like bones with a round shoulder joint, olive-green membrane between them. Nothing else, no body.
> Plain light background.

**Si sale mal:**
- **Cuello curvado o en S:** *"neck perfectly straight, a vertical column"* (se dobla por código; si viene doblado, el rig sale mal).
- **Escamas del cuello levantadas:** *"neck scales flat and smooth"* (levantadas se clavan unas en otras al doblar).
- **Dibuja una runa en el escudo:** *"head shield plain and empty, smooth stone"* (la runa se pone en Godot).
- **El escudo vuelve a ser un disco con aro:** *"an organic scale, irregular kite shape, not a disc, no outline"*.
- **Alas en la pieza de cabeza, o patas:** *"head and neck only, no wings, no limbs"*.
- **Ala plegada o en perspectiva:** *"wing fully spread, flat, front view"* (se duplica en espejo y se pliega por código).
- **Cara simpática:** *"heavier brow, angrier eye, longer fangs visible over the lower lip"*.

## 2. Meshy, de imagen a 3D

Emerge del agua por tramos, así que **no hace falta el cuerpo entero riggeado**. Cuatro piezas:

> stylized fierce water serpent head and neck, straight vertical column, olive-green scales flat on the neck, beige
> faceted stone-like belly plates, large beige head shield scale on the crown, beige horns, one gold ring on a horn, amber
> slit eyes, closed mouth, game boss creature

> stylized water serpent body segment shaped as an arch, raised leaf-like olive-green scales on top, beige spikes along
> the ridge, beige belly plates, both ends cut flat, single object

> stylized water serpent tail, straight, olive-green scales, beige spikes, hooked tip, base cut flat, single object

> stylized dragon wing, fully open and flat, thick beige stone-like bones, olive-green membrane, single object

- Nombres: `coca_cabeza` (con rig de cuello: 5 o 6 huesos en cadena, para el chorro y el coletazo), `coca_arco`, `coca_cola`
  y `coca_ala` (una sola, rígida; se duplica en espejo y gira por código en una bisagra en el hombro, sin esqueleto).
- Alto de la cabeza fuera del agua: unas 2,5 casillas. Las alas abiertas ocupan unas 2 casillas a cada lado: son solo
  lectura, no golpean.
- **La runa ᛃ** es una pieza emisiva aparte (`runa_coca`), plana, pegada al escudo craneal: se enciende, se apaga y gira.

## 3. Animaciones (cabeza)

| Rol | Qué |
|---|---|
| `emerge` / `hunde` | sale y entra en el agua en vertical |
| `idle` | balanceo lento del cuello |
| `chorro` | echa el cuello atrás (aviso) y lo lanza al frente con la boca abierta |
| `coletazo` | lo hace `coca_cola`: sale, barre la orilla y se hunde |
| `varada` | cabeza y cuello tendidos en la orilla, respirando; la runa encendida |
| `calma` | levanta la cabeza despacio y la inclina; pliega las alas y la pupila se redondea: el final del combate |

Se mueve por código, no con clips: cada fila es una pose de la curva del cuello (cadena de unos 8 huesos más mandíbula).
Las alas acompañan cada pose con su ángulo de bisagra: plegadas al emerger y en `idle`, abiertas en el aviso del `chorro`,
caídas sobre la orilla en `varada`, recogidas en `calma`. Para `calma` hace falta además la pupila como pieza o material aparte.
