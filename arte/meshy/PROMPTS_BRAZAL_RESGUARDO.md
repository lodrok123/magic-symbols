# Brazal del Resguardo: concepto y prompts del render (9 de diciembre de 2026)

Objeto que da la guardia (tarjeta «¿Qué objeto da el bloqueo (la guardia)?», en Decide Pablo). Parte de la lámina de Pablo del 9/12
(`tablero\imagenes\guardia_brazal_del_resguardo.webp`). Lo encuentra la jugadora en los cofres legendarios que daban la barrera.

## 1. Concepto

**Qué es.** Un brazal corto de cuero y bronce viejo con una piedra lechosa engastada en el dorso de la muñeca. De la piedra nace la cúpula de
la guardia. Con la guardia alzada, la piedra «bebe» el objeto que se le da con G y se tiñe de su color mientras dura la infusión.

**En qué brazo.** En el **antebrazo izquierdo**, el del libro. Así queda una regla que se entiende sin explicarla: la mano derecha ataca (el dedo
es el gatillo del hechizo) y la izquierda defiende. Al alzar la guardia, el libro se cierra y esa mano sale con la palma abierta.

**Forma y medidas (relativas al cuerpo de la jugadora).**
- Largo: un tercio del antebrazo, desde la muñeca hacia el codo. Asoma por debajo del puño de la manga de campana, que acaba en la muñeca.
- Cuerpo: banda de cuero marrón medio, gruesa y redondeada (aspecto de juguete, nada de correas finas), con dos ribetes de bronce.
- Cierre: dos hebillas pequeñas de bronce en la cara interna, que no se ven desde la cámara.
- La piedra: **grande**, casi tan ancha como la muñeca, cabujón ovalado y abombado. Es lo único que se va a leer desde la cámara del juego.
- El engaste: anillo de bronce con una espiral castreña grabada (como el santuario del piloto V3). **Sin runas**: las runas son del libro, y la
  guardia está fuera del libro.
- Detrás de la piedra, dos placas de piedra gris de Terra Fina, una a cada lado, como si el bronce sujetara un trozo del lugar donde se
  encontró. Es el guiño a su origen y no añade color.

**Color.**
| Estado | Piedra | Cúpula |
|---|---|---|
| Reposo | blanco azulado lechoso, sin brillo | — |
| Guardia alzada | se enciende, blanco azulado | blanco azulado (`COLOR_CUPULA_*` de `jugador/guardia.gd`) |
| Poco aguante | el borde tira a coral | borde coral (`COLOR_CUPULA_BAJA`) |
| Infusión de resina | naranja (1,0 · 0,55 · 0,22) | se tiñe igual |
| Infusión de baba | verde musgo (0,5 · 0,78 · 0,3) | se tiñe igual |
| Infusión de humo | gris (0,62 · 0,62 · 0,6) | se tiñe igual |
| Infusión de rocío | azul agua (0,35 · 0,65 · 1,0); al hacer el VFX, del agua del mundo | se tiñe igual |

Los colores de infusión son los de la tabla `INFUSIONES` de `jugador/guardia.gd`: la piedra y la cúpula leen el mismo dato, así que no hace
falta un color nuevo.

**Lo que no lleva.** Ni pinchos, ni metal brillante pulido, ni amarillo chillón. Tampoco gemas en los dedos ni cadenas. Es un objeto de
viajera, gastado, no una joya.

## 2. Render de la lámina (concepto, para la revisión)

Referencias: la lámina de Pablo (estilo y composición) y una captura de la jugadora del juego con la túnica de campana (proporciones).

> Character concept sheet in a soft stylized 3D render style, warm parchment background with thin gold ornamental frame lines, title at the
> top "BRAZAL DEL RESGUARDO". The character from the reference image: a young girl apprentice mage with an olive-green robe-tunic with very
> wide bell sleeves and two cream bands near each cuff, a short olive-green hooded capelet with the hood up, brown belt with a pouch, green
> trousers and tall brown boots, a blue leather spellbook with silver corners hanging at her right hip.
> On her LEFT forearm only, just below the bell sleeve, she wears a short chunky brown leather bracer with two worn bronze rims, covering one
> third of the forearm. On the back of the wrist, a LARGE oval milky blue-white moonstone cabochon, almost as wide as the wrist, set in a
> bronze ring engraved with a simple spiral pattern, flanked by two small rough grey stone plates. No runes, no spikes, no chains.
> Panels: (1) "EN REPOSO": full body, relaxed standing pose, front three-quarter view, the stone dull. (2) "EN GUARDIA": full body, wide stance,
> LEFT palm pushed forward, a transparent soap-bubble-like dome of pale blue-white light around her whole body coming out of the glowing
> stone, faint ring on the floor. (3) "DETALLE": close-up of the bracer on the forearm, side view, showing the leather, bronze rims and stone.
> (4) "INFUSIÓN": a row of four small close-ups of the same stone tinted orange, moss green, smoke grey and water blue, each with a matching
> faint glow. Soft even lighting, warm and friendly, toy-like rounded shapes, worn materials, no yellow glare.

Si sale la piedra pequeña, añadir: «the stone is the most visible element of the bracer, readable from far away».

## 3. Imagen del objeto solo (para Meshy)

> The same bracer alone, floating, no arm inside: short chunky brown leather bracer, open tube shape, two worn bronze rims, a large oval
> milky blue-white moonstone cabochon on top set in a bronze ring engraved with a spiral, flanked by two small rough grey stone plates,
> two small bronze buckles on the inner side. Three-quarter view from above, plain light grey background, soft even lighting, no glow,
> no shadows on the background.

**Meshy:**

> short chunky leather bracer with bronze rims and a large oval moonstone cabochon on top, stylized, game asset, hollow tube

Nombre: `equipo_brazal_resguardo`. La piedra conviene que sea una pieza o un material aparte, para poder encenderla y teñirla en el juego.

## 4. Después (lo hace Claude)

1. Medir el brazal contra el antebrazo de `jugadora_intermedia` y encajarlo con un solo factor de escala, sin deformar.
2. Pegarlo al hueso `LeftForeArm`, comprobar que la manga de campana no lo tape del todo y que no atraviese la mano.
3. Enlazar la piedra con `guardia.gd` (`color_infusion()` y el aguante) y sacar capturas desde la cámara del juego para la revisión.
