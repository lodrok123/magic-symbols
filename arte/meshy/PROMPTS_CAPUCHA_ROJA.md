# Capucha roja nueva (1 de diciembre de 2026)

> **Vigente: la versión 2 (abajo del todo), capa y capucha en una pieza generadas sobre la propia jugadora.** La versión 1 (capucha suelta) se
> montó el 1/12 y no convence: la capucha de Meshy está hecha para una cabeza más alta que ancha, hubo que estirarla ×1,55 de lado y quedó
> achatada, y además se apila sobre la capa de Sumicio (dos volúmenes). Está instalada en `ropa_capucha.glb`; la anterior, en
> `output/capucha_anterior_2026-12-01/`.

Diseño de Pablo: capucha de terciopelo rojo vino con ribete crema, punta caída hacia atrás y un botón de latón. Sustituye a la capucha roja actual
(`ropa_capucha`, «Capucha de Sumicio» en `arte/modelos/ropa.json`).

**Ajustes sobre el diseño, solo para que se pinte bien en el juego:**
- **Sin capelina.** La capucha va entera al hueso Head: una capelina pegada giraría y encogería con la cabeza, y pisaría la zona de la capa.
  La capucha acaba en un cuello corto que cierra bajo la barbilla. Los hombros son cosa de la capa.
- **Punta larga tipo Sumicio** (Pablo, 1/12, tras la primera versión con la punta corta: «preferiría una cola más larga tipo Sumicio»): cae hacia
  atrás y a la derecha sobre el hombro, como un gorro de dormir, rígida y horneada en la geometría (decisión del 11/11, sin muelles). Que quede
  separada de la espalda unos centímetros, sin apoyarse ni meterse en la capa: al rodar (`RollDodge`) no debe atravesarla. Que se tape a sí
  misma ya no pinta manchas violetas desde la plantilla del 11/11, pero hay que medirlo.
- **Rajas para las orejas**, como la de Sumicio: las orejas largas de la elfa salen por ellas.
- **Malla cerrada y con grosor de tela**, forro del mismo rojo un poco más oscuro, nunca negro: el material de juguete solo pinta la cara de
  delante (`cull_back`); una sola capa o una raja dejan ver el pelo a través.
- **Ribete pintado en la textura y ancho**, no un tubo fino en relieve: a escala de juego un tubo fino sale dentado y parpadea. Crema apagado,
  no blanco: el brillo de borde cálido lo aclara.
- **Botón plano y pequeño**, pintado o apenas en relieve: el material de juguete no tiene especular y el metal sale ocre plano igualmente.
- **Abertura de la cara moderada** y holgada a los lados, para que las orejas puntiagudas no la atraviesen.

---

## 1. Imagen de concepto (con la imagen de la capucha como referencia)

> The same hood as the reference image, same soft deep wine-red velvet fabric and the same muted cream trim, stylized 3D game asset, simple
> rounded shapes, toy-like. Changes: REMOVE the shoulder capelet completely: the hood ends in a short snug collar that closes under the chin,
> nothing covers the shoulders. The hood has a LONG soft pointed tip that FLOPS DOWN AND BACK toward the right shoulder like a sleeping cap,
> reaching about the height of the collar, held slightly away from the back, not touching it. Two small vertical slits at the sides of the
> hood for long pointed elf ears. The cream
> trim is a WIDE flat painted band around the face opening and the collar edge, not a thin piped tube. A small flat brass button at the collar,
> barely raised. The hood has visible fabric thickness at every edge, and the inside lining is the same red, slightly darker, NOT black. The face
> opening is medium-sized and roomy at the sides (room for pointed ears). A single closed garment, no head, no hair, no mannequin. Front view,
> 3/4 view and side view side by side, plain light background, soft even lighting, no outline strokes.

Mejor aún: usar como referencia la segunda versión (cuello y ribete buenos) y pedir solo el cambio de la punta:

> The same hood as the reference image, keep everything identical (collar, trim, button, color, face opening), except the tip: make it a LONG
> soft pointed tip that flops down and back toward the right shoulder like a sleeping cap, reaching about the height of the collar, held slightly
> away from the back. Add two small vertical slits at the sides for long pointed elf ears. Front, 3/4 and side views, plain light background.

Si sale otra vez con capelina: añadir *"no cape, no capelet, no shoulder piece, the garment ends at the neck"*.
Si la punta se levanta: *"the hood tip hangs down behind the head, soft and limp, not standing up"* (lo mismo que pasó con Sumicio).

## 2. Meshy, de imagen a 3D

> stylized red velvet hood garment, short collar closed under the chin, no capelet, long floppy pointed tip hanging back like a sleeping cap,
> ear slits, thick fabric edges,
> watertight closed mesh, double-sided thickness, simple rounded shapes, game asset, no head, no props

- 3 000–5 000 tris, textura 2048. Sin rig: se encaja y se pesa entera a Head con `herramientas/rig/encajar_ropa.py` y `herramientas/montar_ropa_glb.gd`.
- Antes de montarla: `tools/auditar_malla_prenda.py` y, si cuenta agujeros, `tools/tapar_agujeros_prenda.py` (con `doble_cara` si el forro es de una capa).
- Después: `herramientas/medidas_manchas_color.gd` (la referencia sin capucha es 0 píxeles en reposo) y mirar orejas y ribete en `laboratorios/LabJugadora3D.tscn`.
- Nombre al instalar: `ropa_capucha` (sustituye a la actual; guardar la anterior antes).

---

# Versión 2: capa y capucha en una pieza, sobre la jugadora (1/12)

Concepto de Pablo (1/12): capelina-caperuza de fieltro rojo vino en UNA pieza (la capucha baja y se convierte en la capelina sin costura), ribete crema
fino, botón de latón en el pecho, capucha alta y blanda que se ciñe a los lados de la cara y cae hacia atrás como un gorro de dormir, orejas fuera.
Sustituye a la vez a `capa` y `capucha` (el uniforme de Sumicio), como se hizo el 11/11.

**Por qué sobre la jugadora** (Pablo: «¿puede ser que sea porque el modelo de la cabeza sea muy cabezón?»): sí. La cabeza de `jugadora_base` con
el pelo mide ~0,62 de ancho (0,68 con orejas) por ~0,55 de alto, y a 0,80 es 2,3 veces el ancho de los hombros. Una capucha generada para una
cabeza normal no le entra sin deformarla. Si la prenda nace dibujada sobre ESTA cabeza, Meshy la hace con su forma.

**Referencias** (capturas del 1/12, cabeza a 0,80 como en el juego, sin ropa de fuera):
- `arte/meshy/referencias/jugadora_base_frente_20261201.png`
- `arte/meshy/referencias/jugadora_base_tres_cuartos_20261201.png`
- `arte/meshy/referencias/jugadora_base_lado_20261201.png`
- y la imagen del concepto (la de las tres vistas con pantalón verde y botas).

**Lo que se pide distinto del concepto, solo por el juego:**
- **Proporciones de la captura, no las del concepto.** La cabeza grande y ancha y el pelo corto y voluminoso se quedan; la capucha los envuelve.
- **La capucha cubre el pelo entero** por los lados y la nuca (la zona `pelo` se apaga con ella): si el pelo asoma por el borde, se ve a través.
- **Capelina hasta el codo y algo separada de los brazos**, como la de Sumicio: más larga choca con la manga; pegada, el rig le da peso de brazo.
- **Punta larga, caída atrás y a la derecha**, rígida (decisión del 11/11). Sin dos lóbulos en la espalda (la primera de Sumicio se descartó por eso).
- **Orejas por rajas** a los lados de la capucha.
- **Ribete pintado y no muy fino**, crema apagado; **botón pequeño y plano**; forro rojo oscuro, nunca negro.
- **Sin el libro** de la cadera ni otros objetos.

## 2a. La jugadora vestida (referencias: la captura de frente + el concepto)

> The same chibi elf girl as the FIRST reference image, keeping EXACTLY her proportions: the same very large, wide head, the same short fluffy
> peach-orange hair, the same face and small body, the same A-pose. She now wears the hooded capelet from the SECOND reference image: a deep
> wine-red soft felt garment made as ONE piece, the hood flowing into the capelet with no seam. The hood is up, snug at the sides of her face,
> framing it from the forehead to the cheeks, and it covers ALL of her hair at the sides and the back of the head; its soft tall crown slouches
> back and flops down toward her right shoulder like a sleeping cap, ending in a long limp pointed tip behind the head. Her long pointed elf
> ears come out through two small slits at the sides of the hood. The capelet covers the shoulders and ends at the elbows, standing slightly
> away from the arms. A muted cream trim along the face opening and the bottom edge, and a small flat brass button at the chest. Under it, her
> same white top, green leggings and brown boots. No book, no bag, no props. Front view, plain light background, soft even lighting, chunky
> rounded toy-like shapes, no outline strokes.

Repetir con la captura de **lado** (y si se puede de **tres cuartos**) como primera referencia y la imagen de frente ya vestida como segunda,
cambiando el final por *"side view"* / *"three-quarter view"*: Meshy acierta mucho más la punta y la nuca con vistas de lado.

## 2b. La prenda sola (referencia: la imagen vestida de 2a)

> The same wine-red hooded capelet alone, exactly the same shape, size and position as in the reference image, worn by an invisible body:
> the hood keeps the shape of the large head inside it, the face opening is empty, the capelet keeps the shape of the shoulders. Nothing else:
> no girl, no hair, no ears, no clothes. Front view, plain light background.

(Y la de lado, igual, desde la imagen de lado de 2a.)

**Meshy, de imagen a 3D** (de varias vistas si deja: frente + lado):

> chibi game character hooded capelet, one piece, hood and capelet joined, long floppy hood tip hanging back, ear slits, capelet to the elbows,
> single garment, no body, A-pose, thick fabric edges, closed mesh

- Con textura. 8 000–10 000 tris (se deja en ~8 000 al encajar, como la de Sumicio).
- **Si sale mal:**
  - Rojo chillón: *"muted wine red, desaturated felt, no bright red"*.
  - La capucha no tapa el pelo a los lados: *"the hood covers all the hair, no hair visible at the sides or the back"*.
  - Punta levantada: *"the hood tip hangs down behind the head, soft and limp, not standing up"*.
  - Capelina larga: *"the capelet ends at the elbows"*.
  - La cabeza vuelve a salir pequeña (proporciones del concepto): poner la captura SOLA como primera referencia y el concepto como segunda,
    y empezar con *"keep the exact head size and body proportions of the first image"*.

## 2c. Montaje (lo hace Claude)

Mismo camino que el uniforme de Sumicio (`herramientas/rig/ropa_sumicio_capa.json`): `encajar_ropa.py` con una config nueva copiada de esa
(`perfil` por alturas, corte en `capucha` con `banda`, `punta` a Head, `quitar_forro`), luego `montar_ropa_glb.gd` para `capa` (con `muelles`) y
`capucha`. Antes de instalar: copia de `ropa_capa*` y `ropa_capucha*` en `output/`, y **borrar las texturas extraídas y su caché**
(`arte/modelos/ropa_capa_ropa_albedo.jpg`, `ropa_capucha_ropa_albedo.jpg`, sus `.import` y sus `.godot/imported/*`): el 1/12 Godot siguió pintando la
textura vieja sobre las UV nuevas y la capucha salía a parches. Pruebas: `prueba_ropa_capa` (13 fallos de la capa ya había con la de Sumicio) y
`prueba_jugadora_base` (5 de antes), y capturas con `captura_jugadora_base.gd ... atuendo_sumicio`.
