# Ropa de los oficios de Terra Fina: un pedido por prenda (1 de enero de 2027)

Pablo: *«vamos a preparar algunas ropas para poner. Básate en los oficios ya establecidos»*.

Las ocho piezas que las recetas de `nucleo/datos/vecinos.json` ya nombran y aún no tienen modelo. El diseño sale de
`arte/conceptos/terra_fina_ciudad/oficios.png`; las reglas que las hacen combinables, de `PROMPTS_KIT_VECINOS.md`.

| Oficio | Ya tiene | Le falta (este pedido) |
|---|---|---|
| Hilandera | túnicas, capelina | `corpino`, `falda_larga`, `manton`, `panuelo` |
| Gente del campo | túnica corta, chaleco de cuero, capucha | `mandil`, `sombrero_paja` (y `falda_larga`, `panuelo`) |
| Calderero | chaleco de cuero | `turbante`, `chaleco_bordado` (sobre el varón) |
| Estudiante del templo | túnicas, capelina, capucha, esclavina | nada |
| Gente de paso | todo lo anterior y las capas | nada |

## Cómo se hace cada prenda (la misma cadena que la ropa de la jugadora)

1. **Puesta:** imagen del personaje vestido con la prenda encima. Sirve para decidir el diseño.
2. **Sola:** la misma prenda sin cuerpo, con el mismo encuadre. Es la que va a Meshy.
3. **Meshy**, de imagen a 3D, sin rig. El GLB, a `arte/meshy/entrada/vecinos_ropa/<pieza>.glb`, con sus dos imágenes al lado.
4. Claude la encaja al cuerpo, la instala y le quita la marca de pendiente: desde ese momento sale sola en los oficios que la nombran.

**Referencia de las «puestas» de mujer:** `arte/meshy/jugadora_intermedia_vestuario_v1/01_base_vestida.png` (ella con camisa, pantalón y
botas: lo que llevan todas debajo).

**El color:** cada prenda se pide con UNA tela lisa de color medio y vivo. Ese color es solo el de partida: en el juego se tiñe. Por eso
nada de blanco, crema ni negro en la tela principal (de ahí no se saca un granate), y los ribetes siempre de otro tono.

**Orden propuesto**, de más fácil a más difícil de encajar: `sombrero_paja`, `corpino`, `mandil`, `falda_larga`, `panuelo`, `manton`.

---

## Hilandera

### 1. `corpino` (torso)

**Puesta:**

> Same character, same outfit and exactly the same A-pose as the reference image, now also wearing a sleeveless BODICE over the shirt:
> fitted, from the shoulders down to just below the waist, ending in a straight edge; a low square neckline; closed at the front with
> a cream cord laced through six eyelets; a thin tan-brown edging along the neckline, the armholes and the hem. Plain medium blue
> cloth (not navy), no pattern. NO SLEEVES: the cream shirt sleeves and collar stay visible. No belt, no pouch, nothing hanging.
> Keep the identical face, head, hair, body proportions, pose, canvas framing, shirt, trousers and boots of the reference. Full body,
> front view, plain light grey background, soft even lighting.

**Sola** (referencia: la puesta elegida):

> The same blue bodice alone, worn by an invisible body: same size and same position as the reference image, with NO head, NO arms,
> NO legs, NO shirt, NO trousers and NO skin. The neck, the two armholes and the bottom are open and hollow, showing the inside of
> the fabric. Keep the identical canvas framing and the exact bodice shape, colour, cream lacing and tan edging; empty grey where the
> character was. No mannequin, no hanger, no stand, no text.

**Meshy:** `blue sleeveless laced bodice alone, cream cord lacing, hollow clothing without a body, game asset`

### 2. `falda_larga` (falda, va sobre el pantalón)

**Puesta:**

> Same character, same outfit and exactly the same A-pose as the reference image, now also wearing a long A-LINE SKIRT over the
> trousers: a brown leather waistband at the natural waist with the shirt tucked in, plain medium wine-red wool flaring evenly down
> to just above the ankles, the feet of the boots visible below; a cream petticoat edge showing 3 cm below the hem all around. A few
> big soft vertical folds, wide enough for a walking stride. No pattern, no apron, no pockets, nothing hanging. Keep the identical
> face, head, hair, body proportions, pose, canvas framing, shirt and boots of the reference. Full body, front view, plain light grey
> background, soft even lighting.

**Sola:**

> The same wine-red skirt alone, worn by an invisible body: same size and same position as the reference image, with NO head, NO
> torso, NO arms, NO legs, NO boots and NO skin. The waist and the bottom are open and hollow, showing the inside of the fabric and
> the cream petticoat. Keep the identical canvas framing and the exact skirt shape, length, folds and brown waistband; empty grey
> where the character was. No mannequin, no hanger, no stand, no text.

**Meshy:** `long wine-red A-line skirt alone, brown waistband, cream petticoat hem, hollow clothing without a body, game asset`

### 3. `manton` (abrigo)

**Puesta:**

> Same character, same outfit and exactly the same A-pose as the reference image, now also wearing a wool SHAWL over both shoulders:
> it covers the shoulders and the upper arms down to the elbows, crosses over the chest, and its two ends are tucked flat into each
> other at the waist, held by a small round brass brooch on the chest; at the back it falls in a triangle down to the waist. Plain
> medium wine-red wool with two thin cream stripes along the edge and a very short fringe (1 cm) on the edge. Thick cloth, a few big
> folds. NO hood, nothing hanging loose, no long fringe. Forearms, hands, neck and head stay visible. Keep the identical face, head,
> hair, body proportions, pose, canvas framing and clothes of the reference. Full body, front view, plain light grey background.

**Sola:**

> The same wine-red shawl alone, worn by an invisible body: same size and same position as the reference image, with NO head, NO
> arms, NO body, NO other clothes and NO skin. The neck opening and the bottom are open and hollow, showing the inside of the wool.
> Keep the identical canvas framing and the exact shawl shape, cream stripes, short fringe and brass brooch; empty grey where the
> character was. No mannequin, no hanger, no stand, no text.

**Meshy:** `wine-red wool shawl alone, crossed on the chest, short fringe, brass brooch, hollow clothing without a body, game asset`

### 4. `panuelo` (tocado)

**Puesta:**

> Same character, same outfit and exactly the same A-pose as the reference image, now also wearing a HEADSCARF: a square cloth folded
> into a triangle, covering the top and the back of the head with ALL the hair behind the ears gathered inside it, tied in a small
> flat knot at the nape. The fringe over the forehead, the face and the long pointed ears stay visible. Plain medium blue cloth with
> a thin cream border. Snug to the head, short ends, no tails hanging down the back, it does not touch the shoulders. Keep the
> identical face, body proportions, pose, canvas framing and clothes of the reference. Full body, front view, plain light grey
> background, soft even lighting.

**Sola:**

> The same blue headscarf alone, worn by an invisible head: same size and same position as the reference image, with NO head, NO
> hair, NO face, NO ears and NO body. The front opening is hollow, showing the inside of the cloth. Keep the identical canvas framing
> and the exact headscarf shape, cream border and nape knot; empty grey everywhere else. No mannequin, no stand, no text.

**Meshy:** `blue headscarf alone tied at the nape, cream border, hollow without a head, game asset`

---

## Gente del campo

### 5. `mandil` (torso; se encaja a los dos cuerpos)

**Puesta:**

> Same character, same outfit and exactly the same A-pose as the reference image, now also wearing a WORK APRON over the shirt: a
> bib covering the chest, one strap around the neck, a waist tie knotted flat at the back, and a lower part down to the knees that
> covers the front and the sides of the thighs; one large patch pocket on the front, empty. Plain medium ochre-brown linen; the neck
> strap and the waist tie in dark brown leather. Straight loose cut with no waist shaping. No tools, nothing hanging. The shirt
> sleeves, the trousers below the knees and the boots stay visible. Keep the identical face, head, hair, body proportions, pose,
> canvas framing and clothes of the reference. Full body, front view, plain light grey background, soft even lighting.

**Sola:**

> The same ochre apron alone, worn by an invisible body: same size and same position as the reference image, with NO head, NO arms,
> NO legs, NO shirt, NO trousers and NO skin. The neck strap forms an empty loop. Keep the identical canvas framing and the exact
> apron shape, pocket and dark leather strap and tie; empty grey where the character was. No mannequin, no hanger, no stand, no text.

**Meshy:** `ochre linen work apron alone with bib and neck strap, front pocket, hollow clothing without a body, game asset`

### 6. `sombrero_paja` (tocado; se encaja a los dos cuerpos)

**Puesta:**

> Same character, same outfit and exactly the same A-pose as the reference image, now also wearing a STRAW HAT: a low round crown
> and a wide flat brim a little wider than her hair, golden woven straw, with a plain medium red cloth band around the crown, flat,
> with no bow and no tails. It sits on top of the hair, tilted slightly back, so the face, the fringe and the pointed ears stay
> visible. Thick simple brim with a clean edge, no loose straws, no chin strap. Keep the identical face, hair, body proportions,
> pose, canvas framing and clothes of the reference. Full body, front view, plain light grey background, soft even lighting.

**Sola:**

> The same straw hat alone: same size and same position as the reference image, with NO head, NO hair, NO face and NO body. The
> underside of the hat is hollow. Keep the identical canvas framing and the exact hat shape, straw colour and red band; empty grey
> everywhere else. No mannequin, no stand, no text.

**Meshy:** `wide-brim straw hat alone with a red cloth band, hollow underside, game asset`

---

## Calderero (sobre el varón: esperan a su imagen base)

### 0. El varón vestido (solo imagen: es la referencia de sus «puestas»)

**Referencia:** la imagen base del varón elegida (`PROMPTS_HABITANTE_VARON.md`). No se lleva a 3D: su camisa, pantalón y botas se
encajan desde el modelo de los de ella.

> Same character, same proportions and exactly the same A-pose as the reference image, now wearing a simple outfit over his body: a
> cream long-sleeve shirt with a small open collar, sleeves close to the arms and gathered at the wrists; dark olive-green straight
> trousers; brown leather knee boots with a folded cuff, the trousers tucked into the boots. No vest, no belt, no cloak, no hat, no
> gloves, no props. The clothes follow the body closely with a little thickness. Bare hands, head unchanged. Full body, front view,
> plain light grey background, soft even lighting.

### 7. `turbante` (tocado)

**Puesta** (referencia: el varón vestido):

> Same character, same outfit and exactly the same A-pose as the reference image, now also wearing a cloth TURBAN: wrapped around
> the head in four or five broad overlapping bands, covering the top of the head and all the hair, with a small flat knot at the top
> front. The forehead, the long pointed ears and the nape stay visible. Plain medium ochre-yellow cloth, with one thin dark red
> stripe along the edge of the bands. Compact and snug, no loose end, no tail hanging. Keep the identical face, body proportions,
> pose, canvas framing and clothes of the reference. Full body, front view, plain light grey background, soft even lighting.

**Sola:**

> The same ochre turban alone, worn by an invisible head: same size and same position as the reference image, with NO head, NO hair,
> NO face, NO ears and NO body. The underside is open and hollow. Keep the identical canvas framing and the exact turban shape,
> bands and knot; empty grey everywhere else. No mannequin, no stand, no text.

**Meshy:** `ochre cloth turban alone, wrapped bands with a small knot, hollow without a head, game asset`

### 8. `chaleco_bordado` (torso)

**Puesta:**

> Same character, same outfit and exactly the same A-pose as the reference image, now also wearing an OPEN SLEEVELESS VEST over the
> shirt: straight cut from the shoulders down to the hip, worn open at the front with a hand-wide gap showing the shirt. Plain
> medium wine-red cloth; a 2 cm GOLD embroidered border with a simple knot pattern along the two front edges, the neck and the hem.
> NO SLEEVES: the cream shirt sleeves stay visible. No belt, no sash, no pockets, no buttons, nothing hanging. Keep the identical
> face, head, hair, body proportions, pose, canvas framing, shirt, trousers and boots of the reference. Full body, front view, plain
> light grey background, soft even lighting.

**Sola:**

> The same wine-red vest alone, worn by an invisible body: same size and same position as the reference image, with NO head, NO
> arms, NO legs, NO shirt, NO trousers and NO skin. The neck, the two armholes, the open front and the bottom are hollow, showing
> the inside of the fabric. Keep the identical canvas framing and the exact vest shape, colour and gold border; empty grey where the
> character was. No mannequin, no hanger, no stand, no text.

**Meshy:** `open sleeveless wine-red vest alone with gold embroidered border, hollow clothing without a body, game asset`

---

## Si sale mal (vale para todas)

- **La «sola» conserva cuerpo, piel o la camisa:** *"remove everything except the garment; hollow openings showing the inside of the fabric"*.
- **Cambia de tamaño o de sitio respecto a la puesta:** *"identical canvas framing, exact same garment size and position"*.
- **Tela con estampado, cuadros o degradado:** *"one plain flat colour, no pattern"*.
- **Ribete del mismo color que la tela:** *"trim in a clearly different colour: cream / gold / brown"*.
- **Cintas, flecos o puntas colgando:** *"nothing hanging loose, short ends tucked in"*.
- **La prenda invade otra zona** (el pañuelo baja a los hombros, el chaleco saca mangas): repetir la frase de lo que debe quedar a la vista.

## Qué mirar antes de pasar a 3D

1. **Una tela, un color.** Entornando los ojos, la prenda es una mancha de un color con un filo de otro.
2. **La «sola» encaja sobre la «puesta»** al superponerlas: mismo tamaño y mismo sitio. Es lo que ahorra trabajo al encajar.
3. **A 100 px se reconoce.** Reducida la «puesta» a 100 px de alto, la prenda se distingue de la camisa y del pantalón.
