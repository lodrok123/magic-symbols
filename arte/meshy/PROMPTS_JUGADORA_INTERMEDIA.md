# Jugadora base de proporción intermedia (2 de diciembre de 2026)

**Por qué:** el autorig y el encaje de la ropa dan guerra con el cuerpo chibi (brazos cortos y pegados al tronco). En la comparativa de
`laboratorios/LabProporcionesRazas.tscn` la proporción **intermedia** (unas 4,5 cabezas, misma altura de 1,0 u) fue la que mejor aguantó
con la cámara del juego. Aquella comparativa era una maqueta con huesos estirados; esto es para tener un **modelo de verdad** con esa
proporción y ver si el rig y la ropa mejoran.

**Qué se prueba (y qué no):** es un cuerpo base nuevo, con la ropa por piezas encima, que entra **solo en el laboratorio**, junto a la
jugadora de hoy. El juego no cambia. Los goblin se quedan como están (cada raza, su fisionomía).

**Lo que no cambia:** la cara, los ojos pequeños, el pelo y la ropa ceñida de `jugadora_base`; el esqueleto `mixamorig` con dedos; la
altura en el juego (1,0 u).

---

## 1. Imagen

**Referencias que se pasan (las dos):**

- `docs/capturas/proporciones_razas/referencia_intermedia_frente.png`: la base de hoy con los huesos estirados a la proporción que se
  busca. Manda en **proporción y pose**. Ojo: las piernas y los brazos salen finos porque solo se han alargado; el modelo nuevo tiene
  que tener el grosor que le corresponde.
- `docs/capturas/proporciones_razas/referencia_intermedia_lado.png`: lo mismo, de perfil.

> Same character as the reference image: same face, same SMALL GENTLE brown eyes, same peach-orange short wavy bob above the shoulders
> with long pointed elf ears, same outfit (cream fitted sleeveless top, dark green high-waist fitted leggings, brown leather knee
> boots with one small buckle). PROPORTIONS: stylized, about 4.5 heads tall, NOT chibi and NOT realistic: the head is still a bit
> large, the torso is short, the legs are long (about half of the total height) and the arms are long enough for the wrists to reach
> the hips. Limbs with soft natural thickness, not stick-thin: rounded shoulders, forearms and calves with some volume, small simple
> hands with five separate fingers. Narrow shoulders, clear gap between the arms and the torso. Everything skin-tight, no loose
> fabric, no cloak, no hood, no skirt, no belt pouches, no book, no props, empty hands. Full body, front view, symmetrical A-pose with
> arms 40 degrees away from the body, palms down, fingers apart, legs slightly apart, plain light grey background, soft even lighting.

**Si sale mal:**

- **Vuelve a salir chibi (3 cabezas):** *"taller and slimmer, 4.5 heads tall, longer legs, smaller head"*.
- **Sale adulta o realista (6-7 cabezas):** *"younger and cuter, bigger head, 4.5 heads tall, shorter torso"*.
- **Ojos grandes y brillantes:** *"eyes 25% smaller, no sparkles in the eyes"*.
- **Brazos pegados al cuerpo:** *"arms 40 degrees away from the body, clear gap between arms and torso"*.
- **Extremidades como palillos:** *"limbs with more volume, soft rounded forearms and calves"*.

**Cómo comprobar la proporción antes de pasar a 3D:** el alto total entre el alto de la cabeza (de la barbilla a la coronilla, sin el
volumen del pelo) tiene que dar entre 4,2 y 4,8. La de hoy da 3,3.

---

## 1b. Cambio (2/12, Pablo: «¿podemos ponerla descalza y crearle la ropa luego mejor? pantalones con botas, camisa y túnica»)

La base pasa a ser el **cuerpo descalzo con ropa interior lisa**; toda la ropa visible va en piezas. Sustituye al prompt de la sección 1.
Referencia: la imagen vestida que generó Pablo (capucha roja, 4,6 cabezas), que manda en cara, proporción y pose.

> Same character, same face, same proportions and exactly the same A-pose as the reference image, but as a BASE BODY for a dress-up
> game: BAREFOOT, bare legs, bare arms and shoulders. She wears only plain underwear: a cream fitted sleeveless crop top and cream
> fitted shorts, both skin-tight and without seams, folds or decoration. No hood, no capelet, no tunic, no belt, no leggings, no
> boots, no socks, no jewelry. The whole head is visible: peach-orange short wavy bob above the shoulders, long pointed elf ears.
> Simple stylized feet flat on the ground with toes only suggested, simple hands with five separate fingers. Limbs with soft natural
> thickness, calves and ankles not too thin. Full body, front view, plain light grey background, soft even lighting.

- **Pies sencillos:** el esqueleto de Mixamo solo tiene un hueso para los dedos del pie; dedos modelados uno a uno no se pueden animar.
- **Pantorrilla y tobillo con volumen:** sin la bota, la pierna fina se nota más, y la bota nueva se encaja sobre ese grosor.

**Prendas (después, una a una, sobre la imagen de la base):** `pantalon_botas` (pantalón y botas en una pieza, hasta la cintura),
`camisa` (manga ceñida hasta la muñeca), `tunica` (sin mangas, con aberturas laterales) y `capucha` (capa-caperuza de una pieza). Cada
una: imagen de la base con la prenda puesta → imagen de la prenda sola → Meshy sin rig → `herramientas/rig/encajar_ropa.py`.

---

## 2. Meshy, de imagen a 3D

> stylized elf girl base body, 4.5 heads tall, tight-fitting clothes, A-pose, empty hands, separate fingers, game character, ready for rig

- **Sin rig de Meshy.** Se riggea con **Mixamo** (autorig estándar, esqueleto **con dedos**, 65 huesos), igual que `jugadora_base`:
  así valen los mismos clips y las mismas prendas.
- En Mixamo, los marcadores de codo y rodilla van en la articulación de verdad; con brazos más largos el codo ya no cae a mitad de la
  capa.
- Descargar de Mixamo en FBX, **con piel**, sin animación (T-pose/pose original).

Nombre al instalar: `jugadora_intermedia`.

---

## 3. Después (lo hace Claude)

1. Pasar el FBX a `arte/modelos/jugadora_intermedia.glb` y comprobar esqueleto y medidas (alturas de cabeza, largo de brazo y pierna
   frente a `jugadora_base`).
2. Clips: los mismos de la familia, por `ClipsFamilia`.
3. Ropa: reencajar `tunica` y `capucha` sobre el cuerpo nuevo con `herramientas/rig/encajar_ropa.py`.
4. Meterla en `LabProporcionesRazas` junto a la de hoy y a la maqueta, y pasar `prueba_ropa_capa` sobre ella para comparar los fallos
   de antebrazo (hoy, 5 aceptados).

---

## 4. Ropa del cuerpo nuevo (2/12, Pablo: «dame un prompt para la ropa pantalones botas y camisa. Y otro para la túnica verde»)

Dos generaciones. En las dos, la referencia es **la imagen de la base descalza** (misma pose y proporción) y el camino es el de siempre:
imagen de la base con la prenda puesta → imagen de la prenda sola → Meshy **sin rig** → `herramientas/rig/encajar_ropa.py`.

### 4a. Conjunto: camisa, pantalón y botas (una sola pieza)

**Paso 1, la base vestida:**

> Same character, same proportions and exactly the same A-pose as the reference image, now wearing a simple adventurer outfit over her
> body: a cream long-sleeve shirt with a small open collar, sleeves close to the arms and gathered at the wrists; dark olive-green
> fitted trousers with a high waist; brown leather knee boots with a folded cuff and one small buckle strap, the trousers tucked into
> the boots. No vest, no belt, no tunic, no cloak, no hood, no gloves, no pouches, no props. The clothes follow the body closely with
> a little thickness, no loose or hanging fabric. Bare hands, bare neck and head unchanged. Full body, front view, plain light grey
> background, soft even lighting.

**Paso 2, el conjunto solo** (con la imagen del paso 1 de referencia):

> The same shirt, trousers and boots alone, worn by an invisible body: same A-pose, same size and same position as the reference
> image, but with NO head, NO hair, NO hands and NO skin at all. The collar, the two cuffs and the waist are open and hollow, showing
> the inside of the fabric. Shirt tucked into the trousers, trousers tucked into the boots, one continuous outfit. Nothing else in the
> image. Front view, plain light grey background, soft even lighting.

**Meshy, de imagen a 3D:**

> adventurer outfit alone, cream long-sleeve shirt, olive green trousers, brown leather knee boots, hollow clothing without a body, A-pose, game asset

Nombre: `ropa_conjunto_base`.

### 4b. Túnica verde

**Paso 1** (referencia: la imagen del paso 1 de 4a, para que caiga sobre la camisa y el pantalón):

> Same character, same outfit and exactly the same A-pose as the reference image, now also wearing a forest-green sleeveless TUNIC over
> the shirt: it starts at the shoulders with a V neck, is cinched at the waist by a slim brown leather belt with a small brass buckle,
> and flares to mid-thigh with side slits up to the hip; cream trim along the neck and the hem, with a small embroidered leaf motif on
> the chest and on the front of the hem. NO SLEEVES: the cream shirt sleeves stay visible. No cloak, no hood, no pouches, no props.
> Full body, front view, plain light grey background, soft even lighting.

**Paso 2, la túnica sola:**

> The same green tunic with its belt alone, worn by an invisible body: same A-pose, same size and same position as the reference
> image, with NO head, NO arms, NO legs, NO shirt, NO trousers and NO skin. The neck, the two armholes and the bottom are open and
> hollow, showing the inside of the fabric. Nothing else in the image. Front view, plain light grey background, soft even lighting.

**Meshy, de imagen a 3D:**

> green sleeveless tunic with belt alone, side slits, cream trim, leaf embroidery, hollow clothing without a body, game asset

Nombre: `ropa_tunica_intermedia`.

### Si sale mal

- **Sale con cuerpo dentro (manos, cuello):** *"clothing only, completely empty inside, no body parts"*.
- **Mangas o perneras anchas:** *"sleeves and trousers close to the limbs, no baggy fabric"*.
- **La túnica tapa las aberturas laterales:** *"clear side slits from the hem up to the hip"*.
- **La prenda sola cambia de tamaño o de pose:** generar con la imagen del paso 1 **y** la de la base como referencias.

---

## 5. Prueba del método con la túnica antigua de mangas anchas (2/12, noche)

**Por qué (Pablo):** «vamos a tomar algo parecido a esta túnica que fue una que dio problemas en su día. Vamos a ver si el método funciona con
algo así. Y si funciona podemos reservarlo como otra skin más.» La referencia es la túnica verde oliva de la chibi: mangas anchas de campana
con dos franjas crema, capelina corta con capucha, cinturón con bolsa.

**Lo aprendido hoy que entra en el prompt:**

- Las prendas sueltas salen con el torso de una adulta (la túnica verde: 1,5 veces más largo que el del cuerpo). Las que cubren brazos y
  tronco, no. Por eso las proporciones van **escritas con medidas relativas**.
- Nada de deformar al encajar: un solo factor de escala por prenda y sin empuje. Lo que no case, se regenera.
- La capelina con capucha va **aparte** de la túnica (dos generaciones): juntas es justo la malla única que daba problemas de pesos.

### 5a. Túnica de mangas anchas (una pieza, con su cinturón)

Referencia: la imagen de la base descalza (proporción y pose) y la captura de la túnica antigua (solo estilo y colores).

**Paso 1, la base vestida:**

> Same character, same proportions and exactly the same A-pose as the first reference image, wearing ONE garment in the style and colors
> of the second reference image: an olive-green ROBE-TUNIC with very wide bell sleeves that end at the wrists, each sleeve with two
> cream bands near the cuff; open at the front below the belt showing a cream underskirt panel; cream trim along all edges; a brown
> leather belt with a small round buckle and one small pouch on her right hip. PROPORTIONS OF THE GARMENT: short bodice, the distance
> from the shoulder to the belt is about the same as the shoulder width; the belt sits exactly at the natural waist; the skirt ends at
> mid-thigh, well above the knees. No hood, no capelet, no cloak. Bare head with her hair, bare hands, the same boots and trousers as
> the reference. Full body, front view, plain light grey background, soft even lighting.

**Paso 2, la túnica sola:**

> The same olive-green robe-tunic with its belt and pouch alone, worn by an invisible body: same A-pose, same size and same position as
> the reference image, with NO head, NO hands, NO legs and NO skin. The neck, the two wide sleeve openings and the bottom are open and
> hollow, showing the inside of the fabric. Nothing else in the image. Front view, plain light grey background, soft even lighting.

**Meshy:**

> olive green robe tunic with wide bell sleeves, cream bands, brown belt with pouch, hollow clothing without a body, A-pose, game asset

Nombre: `ropa_tunica_campana`.

### 5b. Capelina corta con capucha (aparte)

**Paso 1** (referencia: la imagen del paso 1 de 5a):

> Same character, same outfit and exactly the same A-pose as the reference image, now also wearing a short olive-green hooded CAPELET
> over the shoulders: it covers only the shoulders and ends above the elbows, cream trim along the edge, closed at the chest with a
> round wooden toggle and two short cream ribbons; the hood is UP, about the size of her head with her hair (not oversized), with a
> wide cream band around the face opening, her fringe and the side locks visible inside. Full body, front view, plain light grey
> background, soft even lighting.

**Paso 2, la capelina sola:**

> The same hooded capelet alone, worn by an invisible body: same size and same position as the reference image, hood up and hollow,
> with NO head, NO hair, NO body and NO skin. Nothing else in the image. Front view, plain light grey background, soft even lighting.

**Meshy:**

> short olive green hooded capelet with cream trim and wooden toggle, hood up, hollow clothing without a body, game asset

Nombre: `ropa_capelina_campana`.

### Cómo se comprueba (lo hace Claude al recibir los .glb)

1. Medir el ancho del tronco por alturas de la túnica contra el cuerpo y el conjunto (como el 2/12): hombro → cinturón entre 1,7 y 2,1 veces el
   semiancho de la cintura (el cuerpo: 1,9). Si sale por encima de 2,4, la proporción ha vuelto a derivar: se dice y se regenera.
2. Encajar con un solo factor de escala, sin empuje, con las mangas centradas en el eje del brazo (`desplaza_brazos`).
3. Hojas de detalle en el lab (tecla 3) en reposo, andando, corriendo y lanzando, de frente, tres cuartos, lado y espalda, ampliadas.

---

## 6. Portar las demás skins al cuerpo nuevo (3/12, Pablo: «hay que portear el resto de skins al nuevo modelo. Primero la capucha roja y después la túnica de loberno»)

Las prendas de esas skins están hechas para la jugadora anterior (chibi) y no se pueden reencajar: probado el 2/12 con la capa roja, a escala uniforme
queda con la capucha enorme y la capelina hasta la cadera. Se **regeneran** con el método que funcionó con la túnica de campana (§5): prenda suelta,
proporciones escritas, imagen vestida → imagen de la prenda sola → Meshy sin rig, con muchos polígonos.

En las dos, la primera referencia es **la imagen de la jugadora vestida con la túnica de campana SIN capelina** (o la de la base con el conjunto):
manda en proporción y pose. La segunda referencia es la de estilo.

### 6a. Capa-caperuza roja del uniforme de Monte Sumicio

Referencia de estilo: el concept de Pablo del 1/12 (capucha roja con ribete crema) o `arte/iconos/atuendo_sumicio.png`.

**Paso 1, la jugadora con la capa puesta:**

> Same character, same proportions, same clothes and exactly the same A-pose as the first reference image, now also wearing a deep wine-red
> velvet hooded CAPELET in the style of the second reference image: a short cape that covers only the shoulders and ends just above the
> elbows, closed at the chest with one small flat brass button; the hood is UP and SNUG, only a little bigger than her head with her hair
> (not oversized, not deep), with a soft pointed tip that flops down and back like a sleeping cap, reaching the nape. A WIDE flat cream band
> around the face opening and along the edge of the capelet. The inside lining is the same red, slightly darker, NOT black. Her fringe and
> the side locks are visible inside the hood; her face is fully visible from the front and from the side. Full body, front view, plain light
> grey background, soft even lighting.

**Paso 2, la capa sola:**

> The same wine-red hooded capelet from the reference image alone, with its cream band, brass button and flopping pointed tip, worn by an
> invisible body: same size and same position as the reference, hood up and hollow. NO head, NO hair, NO ears, NO face, NO body, NO clothes
> and NO skin. The face opening and the bottom of the capelet are open, showing the red inside of the fabric. Nothing else in the image.
> Front view, plain light grey background, soft even lighting.

**Meshy:**

> wine red velvet hooded capelet with cream trim and brass button, hood up with soft pointed tip flopping back, hollow clothing without a body, game asset

Nombre: `ropa_capa_roja_intermedia`. En el juego será el atuendo `atuendo_sumicio` del cuerpo nuevo (`prendas_jugadora_intermedia=`), sobre una túnica:
de momento la de campana; si Pablo quiere la túnica verde sin mangas del uniforme, es una tercera prenda (ver 6c).

**Lo que hay que vigilar** (las dos capuchas del 2/12 salieron grandes): que en la imagen de la prenda sola la capucha no crezca al quedarse sin
cabeza y que la capelina no gane vuelo. Al recibir el .glb se mide el ancho de la capucha contra el de la capelina y contra la imagen vestida.

### 6b. Túnica del loberno

Referencia de estilo: `arte/iconos/atuendo_lobo.png` (chaleco azul cruzado, banda roja con greca dorada y broche redondo de loberno, fajín dorado y
faldón rojo hasta la rodilla).

**Paso 1, la jugadora con la túnica puesta:**

> Same character, same proportions and exactly the same A-pose as the first reference image, wearing ONE garment over her shirt in the style
> and colors of the second reference image: a deep blue sleeveless crossed VEST-TUNIC with a wide red sash that crosses the chest from her
> left shoulder to her right hip, the sash and the skirt edged with a golden meander border; a round brass wolf-head brooch where the sash
> meets the shoulder; a wide golden fabric belt tied at the natural waist; below the belt a red front panel and a blue skirt that end just
> above the knees, with side slits up to the hip. PROPORTIONS OF THE GARMENT: short bodice, the distance from the shoulder to the belt is
> about the same as the shoulder width; the belt sits exactly at the natural waist. NO SLEEVES: the cream shirt sleeves stay visible. No
> hood, no cape. Bare head with her hair, bare hands, the same trousers and boots as the reference. Full body, front view, plain light
> grey background, soft even lighting.

**Paso 2, la túnica sola:**

> The same blue and red vest-tunic with its sash, brooch and golden belt alone, worn by an invisible body: same A-pose, same size and same
> position as the reference image, with NO head, NO arms, NO legs, NO shirt, NO trousers and NO skin. The neck, the two armholes and the
> bottom are open and hollow, showing the inside of the fabric (same colors, NOT black). Nothing else in the image. Front view, plain light
> grey background, soft even lighting.

**Meshy:**

> blue sleeveless crossed vest tunic with red sash, golden meander trim, brass wolf brooch, golden belt, hollow clothing without a body, game asset

Nombre: `ropa_tunica_lobo_intermedia`.

**Lo que hay que vigilar:** es una prenda SIN mangas, como el vestido verde del 2/12, que salió con el talle 1,5 veces más largo; por eso las
proporciones van escritas. Y dos cosas de aquel día: que las sisas no vengan tapadas por dentro con una cazoleta negra («NOT black»), y que el
forro no sea negro.

**Decidido (Pablo, 3/12):** «de momento la de loberno no va a integrar botas distintas, es una capa por encima». Va sobre el pantalón oliva y las
botas de siempre (el conjunto fijo); no se generan mallas ni zapatos propios.

### 6c. (Opcional) Túnica verde sin mangas del uniforme

Solo si Pablo quiere el uniforme de Sumicio con su túnica verde y no con la de campana: el prompt 4b, añadiéndole la frase de proporciones de 6b
(«PROPORTIONS OF THE GARMENT…») y «ends at mid-thigh».

---

## 7. La skin roja pasa al concepto nuevo de Pablo (3/12): chaleco con zurrón y capa roja con esclavina

**Sustituye a 6a.** Pablo (3/12): «voy a modificar la túnica roja a este concepto» (imagen de la jugadora con capa roja larga con esclavina y capucha,
chaleco de cuero con correa, cinturón y zurrón). Y, sobre las piernas: «vamos a dejar los pantalones como están ya»: el conjunto fijo (camisa
ceñida, pantalón oliva y botas) NO cambia; del concepto solo salen el **chaleco** y la **capa**. Fuera el bombacho, las vendas, las botas de
cordones, la camisa abullonada y las muñequeras.

**Paso 1, la jugadora con la skin puesta.** Primera referencia: la jugadora con el conjunto de siempre (manda en proporción, pose y ropa de
debajo). Segunda: el concepto (solo estilo, colores y detalles del chaleco y la capa).

> Same character, same proportions and exactly the same A-pose as the first reference image, keeping HER OWN base outfit unchanged: the cream
> fitted long-sleeve shirt, the olive-green fitted trousers and the brown knee boots. Over it she wears two garments in the style and colors
> of the second reference image. 1) A dark brown laced leather VEST with a diagonal chest strap with a brass buckle, a wide brown belt with a
> brass buckle exactly at the natural waist, and a leather satchel hanging on her left hip; short vest: the distance from the shoulder to
> the belt is about the same as the shoulder width, and it ends just below the belt. 2) A dark red woven hooded CLOAK with cream
> running-stitch trim and a round brass clasp at the chest: a short shoulder capelet that ends above the elbows and, under it, an open-front
> cloak that hangs behind the body and ends at the KNEES. The hood is UP and SNUG, only a little bigger than her head with her hair, not
> deep; her fringe and the side locks are visible inside. The lining of the cloak and the hood is the same red, slightly darker, NOT black.
> No leg wraps, no baggy trousers, no lace-up boots, no wristbands, no puffed sleeves. Full body, front view, plain light grey background,
> soft even lighting.

**Paso 2a, el chaleco solo** (referencia: la imagen del paso 1):

> The same dark brown laced leather vest from the reference image alone, with its diagonal chest strap with buckle, the wide belt with
> brass buckle and the leather satchel on the left hip, worn by an invisible body: same size and same position as the reference. NO head,
> NO arms, NO shirt, NO trousers, NO cloak and NO skin. The neck, the two armholes and the bottom are open and hollow, showing the inside
> of the leather (brown, NOT black). Nothing else in the image. Front view, plain light grey background, soft even lighting.

**Paso 2b, la capa sola** (referencia: la imagen del paso 1):

> The same dark red hooded cloak from the reference image alone, with its cream running-stitch trim and the round brass clasp, worn by an
> invisible body: same size and same position as the reference. The short shoulder capelet ends above the elbows; under it the open-front
> cloak hangs behind the body and ends at the knees. The hood is up, snug and hollow. NO head, NO hair, NO ears, NO face, NO body, NO
> clothes and NO skin. The face opening and the front of the cloak are open, showing the red inside. Nothing else in the image. Front
> view, plain light grey background, soft even lighting.

**Meshy** (sin rig, muchos polígonos, cada una por separado):

> dark brown laced leather vest with chest strap, belt and satchel, hollow clothing without a body, game asset

> dark red hooded cloak with shoulder capelet, cream stitch trim and brass clasp, knee length, open front, hollow clothing without a body, game asset

Nombres: `ropa_chaleco_rojo_intermedia` y `ropa_capa_roja_intermedia`. En el juego, `atuendo_sumicio` del cuerpo nuevo.

**Largo de la capa (sin decidir por Pablo; se ha escrito «a la rodilla»):** hasta el tobillo, como en el concepto, las piernas la atravesarán por
detrás al correr y en la voltereta con pesos fijos. Para pedirla larga, cambiar `ends at the KNEES` / `ends at the knees` por `ends at the ankles`.
