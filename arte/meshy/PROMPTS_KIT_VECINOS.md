# Kit de piezas para los vecinos de Terra Fina: primera tanda (1 de enero de 2027)

Pablo: *«quiero hacer un sistema modular… que nos permita crear varios personajes juntando las piezas»*. Por eso no se pide «el calderero»
como personaje: se piden **piezas**, y el calderero es una de las combinaciones que salen de ellas. El sistema está en
`docs/SISTEMA_VECINOS_2027-01-01.md`; las piezas de esta tanda ya están apuntadas en `nucleo/datos/vecinos.json` como **pendientes**.

Salen del concepto `arte/conceptos/terra_fina_ciudad/oficios.png`.

## Las ocho piezas

| Pieza | Ranura | Quién la lleva en el concepto | También les sirve a |
|---|---|---|---|
| `turbante` | tocado | El calderero | Gente de paso, mercaderes |
| `panuelo` | tocado | La vecina del fondo | Hilanderas, gente del campo |
| `sombrero_paja` | tocado | (no sale: es el del labrador) | Gente del campo |
| `chaleco_bordado` | torso | El calderero | Mercaderes, músicos |
| `corpino` | torso | La aprendiza | Hilanderas, vecinas |
| `mandil` | torso | Las vecinas de la cesta | Gente del campo, caldereros, taberneros |
| `manton` | abrigo | La hilandera vieja | Vecinas mayores |
| `falda_larga` | falda | Casi todas las mujeres | — |

Con las ocho que ya existen serán dieciséis. **No hay cabezas en esta tanda**: la del calderero (viejo, barba blanca) espera a la base de
varón (`PROMPTS_HABITANTE_VARON.md`), porque hasta tenerla no se sabe cómo se cose una cabeza al cuerpo.

## Sobre qué cuerpo se hace cada una

1/1/2027, Pablo: el modelo de varón para la ropa de ellos y el de la jugadora para los atuendos femeninos.

| Sobre la jugadora (ya se puede) | Sobre el varón (cuando llegue su modelo) | Las dos |
|---|---|---|
| `falda_larga`, `corpino`, `manton`, `panuelo` | `turbante`, `chaleco_bordado` | `mandil`, `sombrero_paja` |

Una prenda se encaja a un cuerpo. Las de «las dos» se generan una vez y se encajan dos veces, y la pieza queda con una prenda por cuerpo
(`"prenda": {"mujer": …, "varon": …}` en `vecinos.json`). Las ocho prendas que ya tiene la jugadora se le encajarán también a él.

## Las cinco reglas de una pieza (son las que la hacen combinable)

1. **Una sola tela principal, de un color liso y medio**, ni muy oscuro ni muy claro. El color de cada vecino se pone en el juego tiñendo
   esa tela: el shader la encuentra por su tono. **Ribetes, bordados, cuero y metal, en otro tono bien distinto** (dorado, crema, marrón):
   así se quedan como están al teñir. Un chaleco granate con ribete rojo no se puede teñir sin estropear el ribete.
2. **Cada pieza se queda en su ranura.** El tocado no baja de las orejas ni toca el cuello. El torso va de los hombros a la cadera, sin
   mangas largas (las mangas son de la camisa de debajo, que también se tiñe). El abrigo va por fuera de todo y holgado.
3. **Nada cuelga**: ni flecos largos, ni puntas de faja, ni cintas. Lo que cuelga pide huesos propios. Los flecos del mantón, cortos y
   pegados.
4. **Grosor a la vista.** Cada capa se ve por fuera de la de debajo: sirve para que no se atraviesen al animar.
5. **Las de los dos cuerpos, sin anatomía.** El mandil y el sombrero, sin pinzas de pecho ni cintura marcada: se generan una vez y se
   encajan a los dos.

---

## Lámina A: las piezas sueltas

Para decidir el diseño de cada pieza. **Referencia que se pasa:** `arte/meshy/jugadora_intermedia_base_descalza_v1.png` (estilo y
proporción) y `arte/conceptos/terra_fina_ciudad/oficios.png` (diseño).

> Costume kit sheet for a video game, landscape 16:9, plain light grey background, soft even lighting, NO TEXT, no labels, no numbers.
>
> STYLE: same stylized 3D render style as the first reference image, flat painted colours, soft shading, clean simple shapes. Rural
> mountain-village clothes inspired by the second reference image.
>
> EIGHT SEPARATE GARMENT PIECES, each one alone, HOLLOW, with no body, no mannequin and no hanger inside, all at the same scale as if
> worn by the character of the first reference image, arranged in two rows of four, well separated, nothing overlapping:
>
> Row 1, headwear and outer layer:
> 1. A CLOTH TURBAN, wrapped, with a small knot on top, plain cream cloth.
> 2. A HEADSCARF tied under the nape, covering the hair, plain dark blue cloth with a thin cream border.
> 3. A STRAW HAT with a wide flat brim and a brown ribbon.
> 4. A SHAWL worn over both shoulders and crossed on the chest, plain dark red wool with a thin cream stripe grid and very short fringes.
>
> Row 2, body:
> 5. An open SLEEVELESS VEST down to the hip, plain dark red cloth, with a GOLD embroidered border along the front edges and the hem.
> 6. A fitted SLEEVELESS BODICE laced at the front with a cream cord, plain dark blue cloth.
> 7. A WORK APRON with a bib and a strap around the neck, down to the knees, plain brown cloth with one front pocket.
> 8. A LONG SKIRT down to the ankles with a brown waistband, plain dark red-brown wool, a cream petticoat showing 3 cm below the hem.
>
> Every piece has ONE plain main cloth colour with no pattern, and its trims (borders, cords, ribbons) in a clearly different colour:
> gold, cream or brown. Thick simple cloth, a few big soft folds, nothing hanging loose, no long fringes, no tassels.

**Si sale mal:**

- **Pone maniquí o cuerpo:** *"clothes alone, hollow, no mannequin, no body, no hanger"*.
- **Estampados o cuadros grandes:** *"plain single-colour cloth, no pattern"*.
- **Flecos o cintas largas:** *"very short fringes, nothing hanging loose"*.
- **Piezas a escalas distintas:** *"all pieces at the same scale, sized for the same character"*.
- **Pone rótulos:** *"remove all text and labels"*.

## Lámina B: tres vecinos montados con esas piezas

Para comprobar que el kit **se lee** antes de hacerlo en 3D. **Referencias:** las mismas, más la lámina A elegida.

> Character line-up for a video game, landscape 16:9, plain light grey background, soft even lighting, NO TEXT, no labels.
>
> STYLE: same stylized 3D render style, same 4.5-heads-tall proportions and same SMALL GENTLE EYES as the first reference image.
>
> THREE ELF VILLAGERS standing side by side, full body, front view, symmetrical A-pose, arms 40 degrees away from the body, palms down,
> EMPTY HANDS, all the same height. All three wear the same base: a cream long-sleeve shirt and brown leather boots. Over it, ONLY
> pieces taken from the costume kit sheet, unchanged:
>
> 1. COPPERSMITH: an old male elf, short neat white beard, thick white eyebrows. The cream TURBAN, the dark red VEST with gold border
>    worn open over the shirt, shirt sleeves rolled up above the elbows, dark grey-purple trousers.
> 2. SPINNER: an old female elf, grey hair. The dark blue HEADSCARF, the dark blue BODICE, the dark red SHAWL over the shoulders, the
>    LONG SKIRT.
> 3. FARMER: a young adult elf. The STRAW HAT, the brown WORK APRON over the shirt, olive green trousers.
>
> The same piece looks identical wherever it appears. No other clothes, no props, no scenery.

**Qué mirar al elegir (las dos láminas):**

1. **A 100 px se sabe quién es.** Reducido cada vecino de la lámina B a 100 px de alto, tienen que leerse el tocado y la mancha del torso.
   En el juego eso es lo que separa un oficio de otro; el resto no se ve.
2. **Cada pieza es de un color.** Si al entornar los ojos una pieza tiene dos colores del mismo peso, no se podrá teñir.
3. **Las piezas de la lámina B son las de la A.** Si el generador las ha rediseñado al ponerlas, manda la A.
4. **Ningún tocado toca el cuello** y ningún torso tapa las mangas.

---

## Los pedidos prenda a prenda

Están escritos en **`PROMPTS_ROPA_OFICIOS.md`**: imagen puesta, imagen sola y texto de Meshy de cada una de las ocho. Las dos láminas de
arriba son para decidir el diseño de conjunto; se pueden saltar e ir directamente a las prendas.

## Después de elegir

Una imagen por pieza, sobre la base y con su mismo encuadre, como se hizo con la ropa de la jugadora
(`jugadora_intermedia_vestuario_v1/prompts.txt`): base con la pieza puesta → pieza sola → Meshy sin rig →
`herramientas/rig/encajar_ropa.py`. Al instalar cada una: su línea en `arte/modelos/ropa.json`, y en `nucleo/datos/vecinos.json` se le
quita `"pendiente"` y se le ponen `"prenda"` y sus `"telas"` (el tono de la tela se mide en la textura). Las recetas de los oficios ya la
nombran: en cuanto tiene modelo, empieza a salir.

Orden propuesto, por lo que más cambia la silueta a 100 px: `turbante`, `sombrero_paja`, `panuelo`, `falda_larga`, `manton`, `mandil`,
`chaleco_bordado`, `corpino`.
