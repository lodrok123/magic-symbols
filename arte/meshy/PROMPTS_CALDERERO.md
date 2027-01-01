# El calderero de Terra Fina: lámina de concepto (1 de enero de 2027)

Primer oficio del sistema modular de habitantes (`docs/CUERPOS_HABITANTES_2027-01-01.md`). Sale del concepto
`arte/conceptos/terra_fina_ciudad/oficios.png`: el elfo viejo de barba blanca y turbante que bate un caldero de cobre sobre un tocón.

**Para qué es la lámina:** decidir el personaje mirando, antes de gastar en 3D. No es la imagen que va a Meshy: de ella saldrán después,
una a una, las imágenes de cada pieza (como en `jugadora_intermedia_vestuario_v1/prompts.txt`).

**Piezas que tiene que dejar claras** (son las que luego se hacen por separado):

| Pieza | Qué es | Por qué importa |
|---|---|---|
| Cabeza | Viejo, barba blanca corta y cuidada, cejas blancas pobladas, orejas largas | Es suya: no se comparte con otros vecinos |
| Turbante | Tela crema enrollada, con nudo arriba | Tapa el pelo entero: no hace falta peinado. Es lo que más se lee a 100 px |
| Chaleco | Granate, abierto, ribete dorado bordado | La mancha de color del oficio |
| Camisa | Crema, remangada por encima del codo | Antebrazos a la vista: trabaja con las manos |
| Pantalón y botas | Gris morado oscuro, botas marrones | Base común de los vecinos, con otro color |
| Herramientas | Martillo de bola, caldero de cobre a medio batir, tocón de yunque | Atrezo del puesto, no del cuerpo |

---

## 1. Lámina

**Referencias que se pasan (las dos):**

- La **base de varón** cuando exista (`arte/meshy/PROMPTS_HABITANTE_VARON.md`). Manda en estilo, proporción y pose: el calderero tiene
  que ser ese mismo cuerpo vestido. **Mientras no exista**, pasar `arte/meshy/jugadora_intermedia_base_descalza_v1.png` solo para el
  estilo y la proporción.
- `arte/conceptos/terra_fina_ciudad/oficios.png`. Manda en el diseño: es el hombre del centro, el del caldero.

> Character design sheet for a video game, landscape 16:9, plain light grey background, soft even lighting, NO TEXT, no labels, no
> numbers, no logos.
>
> STYLE: same stylized 3D render style, same 4.5-heads-tall proportions and same SMALL GENTLE EYES as the first reference image. Flat
> painted colours, soft shading, clean shapes. Not chibi, not realistic.
>
> CHARACTER (taken from the coppersmith in the second reference image): an OLD MALE ELF COPPERSMITH of a mountain village. Kind,
> weathered, tanned face with a few wrinkles, a short neat WHITE BEARD and moustache, thick white eyebrows, small warm brown eyes, long
> pointed elf ears. His head is wrapped in a CREAM CLOTH TURBAN with a small knot on top; the turban covers all his hair and leaves the
> ears and the face free. Cream linen shirt with a small open collar and the sleeves ROLLED UP above the elbows, bare forearms. Over
> the shirt, an open sleeveless DARK BURGUNDY VEST with a gold embroidered border along the front edges and the hem. A dark brown cloth
> sash tied flat at the waist, no hanging ends. Dark grey-purple loose trousers tucked into brown leather ankle boots. Sturdy but not
> fat, shoulders wider than the hips, straight legs, strong hands.
>
> LAYOUT, five groups, well separated, nothing overlapping:
> 1. LEFT, the largest: the full character from the FRONT in a symmetrical A-pose, arms 40 degrees away from the body, palms down,
>    fingers apart, legs slightly apart, EMPTY HANDS.
> 2. Next to it, same size: the same character from the BACK, same A-pose.
> 3. CENTRE TOP: two close-ups of the head at the same scale, front view and side view, showing the turban, the beard and the ears.
> 4. RIGHT: his clothes as SEPARATE HOLLOW PIECES floating, without any body inside: the turban alone, the burgundy vest alone, the
>    cream shirt alone, the trousers with the boots alone.
> 5. BOTTOM CENTRE: his tools as separate objects: a ball-peen hammer, a half-finished round COPPER CAULDRON with hammer marks resting
>    upside down on a tree-stump anvil, and a small copper jug.
>
> Exactly the same character, same colours and same proportions in every view. One character only, no other people, no scenery.

**Si sale mal:**

- **Cambia de cara o de ropa entre vistas:** *"identical character in every view, same face, same turban, same vest"*.
- **Sale con el martillo en la mano en la vista de frente:** *"empty open hands in the front and back views, tools only in the tools group"*.
- **El turbante es un gorro o deja pelo fuera:** *"cloth wrapped turban covering all the hair, no hair visible"*.
- **Barba larga de mago:** *"short trimmed beard, it does not reach the chest"*.
- **Ojos grandes y brillantes:** *"eyes 25% smaller, no sparkles in the eyes"*.
- **Sale chibi o realista:** *"4.5 heads tall, same proportions as the reference"*.
- **Pone rótulos o letras:** *"remove all text and labels"*.
- **Las piezas sueltas llevan maniquí:** *"clothes alone, hollow, no mannequin, no body, no hanger"*.

**Qué mirar al elegir:**

1. **A 100 px se sabe quién es.** Reducida la vista de frente a 100 px de alto, tienen que leerse tres manchas: turbante crema, barba
   blanca y chaleco granate. Si alguna se pierde, subirle el contraste antes de seguir.
2. **La barba no baja del cuello de la camisa.** Una barba larga cruza el hueso del cuello y el del pecho y se dobla mal al animar.
3. **Nada cuelga:** ni puntas de faja ni flecos. Lo que cuelga pide huesos propios.
4. **Las mangas remangadas no tapan el codo.**
5. **Es el mismo cuerpo que la base de varón** (hombros, cadera y largo de piernas): si no, su ropa no le valdrá a otros vecinos.

---

## 2. Después de elegir la lámina

Una imagen por pieza, siempre sobre la base de varón y con su mismo encuadre, como se hizo con la jugadora: base vestida → pieza sola →
Meshy sin rig → `herramientas/rig/encajar_ropa.py`. Orden propuesto: cabeza con turbante y barba, chaleco, camisa remangada, pantalón
con botas, y al final las herramientas (atrezo suelto, una imagen por objeto).
