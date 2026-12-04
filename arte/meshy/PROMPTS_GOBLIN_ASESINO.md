# Goblin asesino, rediseño con dagas (30 de noviembre de 2026)

**Estado (30/11): instalado.** Meshy sacó dos figuras en una malla; la de frente se separa con `tools/separar_goblin_asesino.py`
(→ `arte/meshy/goblin_asesino_meshy.glb`) y se rigea con `tools/autorig_goblin_asesino.py` (esqueleto de `goblin_base`, 65 huesos,
sin clips: le llegan por ClipsFamilia). Daga: `reducir_daga.py <daga de Meshy> arte/equipo/daga_goblin.glb 4000 0.5 0.84`.
Giros de las dagas medidos con `herramientas/medir_dagas_asesino.gd`; `DAGA_ESCALA` 1,3 → 0,7 (el tamaño del concepto).
`AtaqueDoble.PLEGADO_IZQUIERDO` retocado para que los brazos se crucen con los brazos más cortos. `prueba_goblin_asesino`: 0 fallos.
Capturas en `docs/capturas/goblin_asesino_meshy/`.

**1/12:** puños cerrados (`Pj3D.MANO_RELAJADA["goblin_asesino"]`). Sigilo: `enemigos/asesino_sigilo.gd` (casi invisible a oscuras; el
bulbo de luz, el fuego a ≤ 2,5 casillas o arder lo revelan; prueba `prueba_asesino_sigilo`, captura `captura_asesino_sigilo`).
Puñaladas de Mixamo probadas (`arte/meshy/asesino_mixamo_clips.glb`, roles `estocada` y `estocada_zancada`, medidas con
`medidas_estocada_asesino.gd`): ninguna es la estocada a fondo con las dos dagas de la referencia; quedan como alternativas.

**1/12, puñalada por código (decisión de Pablo: «Sí, por código»):** `jugador/punalada_doble.gd` (`PunaladaDoble`, clip
«PunaladaDoble») es ahora el `attack` del asesino. Carga con los codos atrás y las hojas junto a las costillas, zancada
con el pie de delante (el izquierdo, el que ya adelanta la guardia), cadera adelante y abajo, torso inclinado, y las dos
dagas clavan a la vez al frente en `T_CLAVA` (un solo golpe; aviso rectangular delante, como los cortes); aguanta a fondo
y vuelve. Las piernas van por cinemática inversa (el pie de atrás no se mueve). Los dos cortes cruzados (`AtaqueDoble`)
quedan como rol `ataque_cruzado`. La cadera avanza a propósito: `Pj3D.DESPLAZA_PERMITIDO`. Prueba: `prueba_goblin_asesino`
(sección «puñalada»), capturas `attack_*`, `punalada_*`, `ataque_cruzado_*` y `cortes_*`.

Sustituye al del 22 de octubre y al borrador del 27 de noviembre (el de las garras y sin dagas). El modelo actual
(`arte/modelos/goblin_asesino.glb`, 23/10) tiene la piel amarilla del aldeano (`goblin_base`), cuero oscuro realista y
dos sables negros; no encaja con los goblins enemigos (`goblin_warrior_chibi`, `goblin_archer_chibi`): piel verde
pálida, trapo y piel raídos, cuerda.

**Decisión de Pablo (30/11): las dagas vuelven.** Se descartan las garras del borrador del 27/11 y la capa de hierba.

**Concepto aprobado:** `arte/meshy/goblin_asesino_concepto_v2.webp` (frente y espalda). Piel verde pálida, pelo
castaño, gorro de fieltro remendado con la punta larga curvada hacia atrás, pañuelo que tapa boca y nariz con dos
colmillos asomando, chaleco y faldón de trapo raído con remiendos verdes, cinturón de cuerda con bolsita de cuero,
muñequeras y vendas, sandalias de tiras. Dos dagas de hoja recta en forma de hoja, con dientes en el filo y mango
de madera con guarda redonda. En el concepto está agazapado y con las dagas en la mano: **eso no va en el modelo.**

**Cómo se reparte el trabajo:**
- **El cuerpo, en A-pose y con las manos vacías.** Meshy funde lo que se sujeta con la mano y Mixamo deforma axilas y
  entrepierna si las piernas van flexionadas.
- **Las dagas, aparte** (`Equipo3D`, colgadas del hueso de cada mano, como ahora). Así se pueden mojar, soltar o
  cambiar sin tocar la malla.
- **Lo agazapado es una animación**, no la pose del modelo.
- **La punta del gorro, rígida** y por encima de los hombros.

---

## 1. Cuerpo en A-pose (imagen)

**Referencia:** `goblin_asesino_concepto_v2.webp` (es el mismo personaje; solo cambian la pose y las manos).

> Same character as the reference, same design, colours and proportions: chibi goblin, about 3 heads tall, pale green
> skin, big pointed ears with pink inner ear, brown messy hair, angry narrow brown eyes, two small fangs over a ragged
> brown cloth scarf covering mouth and nose. Patched brown FELT cap with a rolled straw-coloured brim and a LONG pointed
> tip that curves backwards in a stiff arc and stays above the shoulders. Torn brown cloth vest and skirt with moss-green
> patches, rope belt with a small leather pouch on the right hip, ragged short trousers, cloth wristbands, bandaged
> shins, strap sandals. NEW POSE: standing straight, upright, symmetrical A-pose, arms straight and 35 degrees away from
> the body, palms facing down, hands OPEN and EMPTY with fingers slightly apart, legs straight and slightly apart, feet
> flat and pointing forward. NO daggers, no weapons, no sheaths, no props in the hands. Full body, two views side by
> side: front view and back view, orthographic, plain light background, soft even lighting, no shadows on the body.

**Si sale mal:**
- **Sigue agachado o con las rodillas dobladas:** *"legs fully straight, standing tall, no crouch"*.
- **Puños cerrados o algo en las manos:** *"open flat hands, empty, fingers spread"*.
- **Los brazos pegados al cuerpo:** *"arms clearly separated from the torso, visible gap under the armpits"*.
- **El faldón tapa el hueco entre las piernas:** *"short skirt, visible gap between the legs"*.
- **La punta del gorro cae sobre la espalda:** *"stiff cap tip, curving backwards above the shoulders"*.
- **Cambia de cara o de colores:** *"exactly the same character as the reference"*.

## 2. Daga (imagen, una sola)

Una daga; la izquierda se saca reflejando la misma pieza (escala X negativa, como ahora).

> Single stylized chibi game prop: a goblin dagger, same style and colours as the reference character's daggers. Straight
> leaf-shaped steel blade, grey with a slightly darker edge, small notches along both edges, sharp point. Short round
> wooden handle, dark brown, with a round wooden guard and a small round pommel. Blade about 1.2 times the length of the
> handle. Isolated object, side view, lying flat and horizontal, point to the left, centred, orthographic, plain light
> background, soft even lighting, no hand, no shadow, no other objects.

**Si sale mal:**
- **Hoja curva o de cimitarra:** *"straight symmetric blade"*.
- **Demasiado realista o metálica:** *"stylized, soft shapes, hand-painted look"*.
- **Sale una mano o varias dagas:** *"one dagger only, no hand"*.

## 3. Meshy, de imagen a 3D

**Cuerpo** (imagen a 3D con varias vistas: frente y espalda del paso 1):

> chibi goblin assassin, pale green skin, brown hair, felt cap with long stiff curved tip, cloth scarf over mouth,
> ragged brown cloth vest and skirt, rope belt with pouch, strap sandals, A-pose, empty open hands, game character, ready
> for rig, no weapons

Nombre al instalar: `goblin_asesino` (sustituye al actual). Altura en el juego: 0,85, como la familia goblin.
Rig con Mixamo (`mixamorig:*`), para que sigan valiendo los clips que ya tiene.

**Daga:**

> stylized goblin dagger, straight leaf-shaped notched steel blade, round wooden handle and guard, game prop, low poly
> friendly, single object

Se reduce con `arte/meshy/reducir_daga.py entrada.glb arte/equipo/daga_goblin.glb 3000 0.5` (sustituye a la actual).
**Ojo:** el script gira la pieza suponiendo la daga de Tripo (punta hacia −X, filo curvo hacia −Y). Si la nueva sale
con otra orientación, ajustar el giro del script antes. Debe quedar como ahora: centro de la empuñadura en el origen,
hoja hacia +Y, 0,5 de largo.

## 4. Al instalarlo (código)

- `Equipo3D` sigue colgando `daga_goblin` en `RightHand` y `LeftHand` (la izquierda reflejada). Con el modelo nuevo
  cambian los huesos, así que hay que volver a medir `DAGA_POS_*`, `DAGA_GIRO_*` y `DAGA_ESCALA`
  (`jugador/equipo_3d.gd`). En el concepto la empuñadura asoma por arriba del puño y la hoja sale por abajo.
- Mantener `herramientas/prueba_goblin_asesino.gd` y `captura_goblin_asesino.gd`. Revisar el pendiente de los dedos
  abiertos que asomaban junto al mango.
- `attack`: revisar `Pj3D.MOMENTOS_CORTE["goblin_asesino"]` con el clip.
- El alcance (`ANCHO_CORTE_ASESINO`, `RANGO_ATAQUE + 0.5`) se midió con los sables. Si la hoja nueva es más corta,
  ajustarlo.

## 5. Animaciones

Las mismas de la versión anterior (`idle`, `walk` y `run` agazapados, `attack` doble, `hit`, `death`, `empujado`,
`levantarse`). La pose agazapada del concepto es la referencia del `idle`.
