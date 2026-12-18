# Canouro, Señor de la Niebla: el modelo del jefe (12 de diciembre de 2026)

Diseño de Pablo (lámina «Canouro, Señor de la Niebla»): cánido grande de pelaje morado oscuro en mechones angulosos, espirales azul pálido en
hombro, costado y muslo, ojos blancos que brillan, hocico y garras color hueso, orejas largas en punta y cola de plumas. Sustituye como jefe al
`arte/modelos/canouro.glb` de hoy; los canouros pequeños del bosque siguen con su modelo.

**Qué se genera:** SOLO EL CUERPO, sin humo. La base es la vista «Expuesto al fuego» de la lámina. La melena de niebla de la lámina se hace en
Godot (`presentacion/niebla_canouro_3d.gd`, que cuelga el humo de los huesos): así, cuando la luz le quita el velo, se apaga un efecto y debajo
queda este modelo.

**Lo que más riesgo tiene:**
- El humo. Si la imagen de concepto trae volutas, Meshy las vuelve bultos sólidos pegados al lomo. La imagen debe salir sin ninguna.
- La cola de plumas. Si toca las patas traseras, el rig le da peso de pata. Tiene que salir recta hacia atrás, separada.
- Las patas. Las cuatro separadas y visibles (pose de pie, no la de acecho de la lámina): con las patas cruzadas los pesos se mezclan.
- Las espirales. Tienen que ser un azul pálido plano y limpio sobre el morado: de ahí se saca la máscara de emisión (en la cueva oscura, ojos y
  espirales son lo único que se verá de él con el velo puesto).

**Cambios sobre la lámina, solo por el rig y la cámara:**
- De pie y en reposo, de perfil, boca cerrada, cabeza al frente a la altura del lomo.
- Mechones del pelaje cortos y pegados al cuerpo (los largos del cuello de la lámina se quedan en un collar corto): nada colgando.
- Orejas, cola y garras algo exageradas: es lo que se lee desde la cámara alta del juego.

**Rig:** el esqueleto Wolf ajustado a sus proporciones con `herramientas/rig/rigar_jabali.py` (Blender 5.2, cambiar el GLB de entrada), no el
autorig de Meshy. Hereda los clips del canouro y del loberno. Clips propios que faltarían: aullido, salto largo y encogerse ante la luz.

**Tamaño en el juego:** 2,2 veces el canouro normal (≈ 1,2 u de alto), probado en la sala `PtCanouroJefe`.

---

## 1. Imagen de concepto limpia

**Referencia:** la lámina de Pablo (recortar la vista «Expuesto al fuego») y, para el estilo 3D, una captura de perfil de `arte/modelos/canouro.glb`.

> Same stylized 3D game creature style as the reference. A single creature: a large menacing wolf-like beast, lean and long-legged, with dark
> purple fur made of short angular leaf-shaped tufts lying close to the body, a short spiky ruff around the neck, long pointed upright ears, a
> narrow snout with a bone-colored muzzle and a black nose, small glowing white eyes, big curved bone-colored claws on all four paws, and a long
> bushy tail made of layered feather-like purple tufts. Flat pale blue spiral markings, clean and sharp-edged, on the shoulder, the flank and the
> thigh. Standing calmly on all four legs, strict side view, the four legs clearly SEPARATED and all visible, mouth closed, head level looking
> forward, the tail held straight back and horizontal, NOT touching the hind legs. NO smoke, NO mist, NO fog, NO aura, NO particles, no ground, no
> plants. Plain mid-grey background, soft even lighting, no cast shadow.

Si sale con humo: *"solid body only, absolutely no smoke or wisps around the creature"*. Si la cola cae sobre las patas: *"tail raised, straight
back, clear gap between tail and hind legs"*. Si sale agazapado: *"neutral standing pose, legs straight, back level"*. Si las espirales salen con
degradado o brillo: *"flat matte pale blue markings, no glow"*.

## 2. Meshy, de imagen a 3D

> large wolf-like beast, dark purple angular fur tufts, pale blue spiral markings, bone-colored claws and muzzle, long pointed ears, feathered
> tail held straight back, neutral standing pose, four legs separated, mouth closed, game creature, ready for rig, no smoke, no base

- Con textura. Sin autorig de Meshy.
- Simetría activada.
- Nombre al instalar: `canouro_jefe`.

## 3. Después, en Godot

- Máscara de emisión de las espirales y los ojos a partir de la textura (el azul pálido).
- `NieblaCanouro3D` sobre el esqueleto nuevo: los nombres de hueso son los del rig Wolf, así que vale tal cual.
- Cambiar en `escenas/pt_canouro_jefe.gd` el id `canouro` por `canouro_jefe` y quitar `ESCALA` si el modelo ya viene a su tamaño.
