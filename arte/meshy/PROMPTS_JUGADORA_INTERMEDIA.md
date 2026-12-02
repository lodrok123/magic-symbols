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
