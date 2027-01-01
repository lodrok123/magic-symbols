# Cuerpo base de varón para los habitantes (1 de enero de 2027)

**Por qué:** el cuerpo de varón sacado por deformación de `jugadora_intermedia` (`jugador/forma_varon.gd`) no convence. Pablo, al ver la
lámina: *«no me convence la silueta. Se nota que está modificada»*. Lo que lo delata no se arregla moviendo vértices: las piernas siguen
siendo las de ella (muslo curvo, rodillas hacia dentro, pies separados), los hombros son los suyos estirados y el tronco es un tubo
ensanchado. Lo acordado era: *«si lo ves irreconocible como varón creamos el modelo por Meshy»*. Se pide el **cuerpo entero**, con su
cabeza.

**Qué es:** el segundo cuerpo base del pueblo, hermano de `jugadora_intermedia`: descalzo, con ropa interior lisa, y toda la ropa visible
en piezas aparte. Mismo esqueleto `mixamorig` con dedos (65 huesos + `headfront`), así le valen los mismos clips.

**Lo que tiene que coincidir con ella** (si no, se nota que son de dos juegos):

- **Proporción:** unas 4,5 cabezas, misma altura (1,0 u en el juego). Ni chibi ni realista.
- **Pose y encuadre:** la misma A-pose, brazos a 40°, palmas abajo, dedos separados.
- **Estilo de render y de cara:** el mismo pintado plano, ojos pequeños y amables.
- **Colores de partida:** pelirrojo (el naranja de ella) y su mismo tono de piel, ropa interior crema. No es por gusto: el color de pelo
  y el tono de piel de cada vecino se cambian en el shader midiendo el color de la textura (`MaterialPersonaje3D`, RECOLOR). Con otros
  colores de partida hay que volver a medir los umbrales.

---

## 1. Imagen

**Referencia que se pasa:** `arte/meshy/jugadora_intermedia_base_descalza_v1.png`. Manda en estilo, proporción, pose y encuadre.

> Same 3D render style, same 4.5-heads-tall stylized proportions, same height, same A-pose, same framing, same skin tone and same
> peach-orange hair colour as the reference image, but a DIFFERENT character: a young adult MALE elf, as a BASE BODY for a dress-up
> game. MALE BODY: shoulders clearly wider than the hips, straight waist with no curve, narrow hips, flat chest, a slightly thicker
> neck, STRAIGHT PARALLEL LEGS with knees pointing forward and feet under the hips, slightly bigger hands and feet. Slim and soft, not
> muscular, no muscle definition. MALE HEAD: SHORT hair cropped close at the sides and back, ears and the whole neck fully visible, a
> short tousled fringe that does not cover the eyebrows; thicker straight eyebrows, small gentle brown eyes with NO eyelashes and no
> eyeliner, no blush on the cheeks, no lipstick, a slightly wider jaw and chin, calm friendly expression, no beard, long pointed elf
> ears. BAREFOOT, bare legs, bare arms and shoulders. He wears only plain underwear: a cream fitted sleeveless tank top and cream
> fitted mid-thigh shorts, both skin-tight and without seams, folds or decoration. No boots, no socks, no belt, no jewelry, no props,
> empty hands. Simple stylized feet flat on the ground with toes only suggested, simple hands with five separate fingers. Limbs with
> soft natural thickness, calves and ankles not too thin. Full body, front view, symmetrical A-pose with arms 40 degrees away from the
> body, palms down, fingers apart, plain light grey background, soft even lighting.
>
> Production constraints: neutral nonsexual game-character modeling reference. Opaque simple athletic tank top and fitted mid-thigh
> shorts, modest coverage, no anatomy detail under the fabric. Preserve the reference's proportions, pose, framing and render style;
> change only the body shape and the head as described. One single character, no panels, no text, no props.

**Vistas de lado y de espalda** (para pasarle a Meshy las tres; se piden DESPUÉS de elegir el frente, con el frente elegido como
referencia, una imagen por vista):

> The exact same character, same body, same underwear, same A-pose, same height and same framing as the reference image, seen from
> the BACK. Plain light grey background, soft even lighting, no text.

> The exact same character, same body, same underwear, same height and same framing as the reference image, seen from his LEFT SIDE
> in strict profile, arms slightly away from the body so the torso outline is visible. Plain light grey background, no text.

**Si sale mal:**

- **Sigue pareciendo ella con el pelo corto:** *"more masculine body: wider shoulders, straighter waist, narrower hips, straight legs"*.
- **Piernas en X o muslos curvos:** *"straight parallel legs, knees pointing forward, no thigh curve"*.
- **Pestañas o colorete:** *"remove eyelashes, remove blush, plain skin on the cheeks"*.
- **El pelo tapa orejas o nuca:** *"hair much shorter, ears and nape fully uncovered"*.
- **Sale musculoso o adulto realista:** *"slimmer and softer, no muscle definition, 4.5 heads tall, bigger head"*.
- **Cambia la altura o la pose:** *"same height, same A-pose and same framing as the reference"*.

**Cómo comprobarlo antes de pasar a 3D** (poniéndola al lado de la imagen de ella, a la misma escala):

1. **Silueta en negro.** Rellenadas de negro las dos, tiene que verse quién es quién sin mirar la cabeza: en él los hombros sobresalen
   de la cadera; en ella, al revés.
2. **Proporción:** alto total entre alto de la cabeza (barbilla a coronilla, sin pelo), entre 4,2 y 4,8.
3. **Articulaciones a la misma altura:** hombros, codos, muñecas, cadera, rodillas y tobillos caen a la misma altura que los de ella
   (±2 % del alto). Es lo que permite pasarle su ropa.
4. **Pelo corto y pegado**, sin mechones sueltos: tiene que seguir leyéndose con un gorro o un turbante encima.

---

## 2. Meshy, de imagen a 3D

> stylized male elf base body, 4.5 heads tall, short hair, tight-fitting underwear, A-pose, empty hands, separate fingers, game character, ready for rig

- **Sin rig de Meshy.** Entra por la misma cadena que ella: `herramientas/rig/decimar_por_zonas.py` y un autorig como
  `tools/autorig_jugadora_intermedia.py`, con las articulaciones medidas en la malla nueva y los pesos copiados de
  `jugadora_intermedia`.
- Con vistas de lado y espalda si las genera.

Nombre al instalar: `habitante_varon` (el GLB, `arte/modelos/habitante_varon.glb`).

---

## 3. Cómo se entrega

1/1/2027, Pablo: *«lo que te quiero dar es un modelo varón y creamos distintos modelos modificando levemente sus propiedades»*.

- **Dónde:** el GLB de Meshy, tal cual, en `arte/meshy/entrada/habitante_varon/`, subido al repositorio. En el chat: «hay nuevos».
- **Con texturas y sin rig.** El esqueleto se lo pone Claude (el de ella, para que compartan animaciones).
- **En pose A o en T**, brazos separados del cuerpo y dedos separados.
- **En ropa interior y descalzo.** Es lo único que no se puede arreglar después: la ropa va ENCIMA del cuerpo y apaga lo que tapa. Un
  modelo que llega vestido no se puede desvestir; serviría como un personaje, no como base para piezas.
- Vale un modelo que no salga de este pedido. Si el pelo o la piel son de otro color, se ajustan los umbrales del shader al instalarlo.

**Un solo modelo.** Los distintos varones salen de él en el juego, como las mujeres de la jugadora: `Complexion` le cambia a cada uno
estatura, hombros, pecho, cadera, largo de pierna y tamaño de cabeza (unos pocos puntos por ciento), y el pelo y la piel.

---

## 4. Qué pasa después (lo hace Claude cuando llegue el GLB)

> **Hecho el 1/1/2027.** El cuerpo se generó en Meshy por su API desde la lámina de Pablo y está instalado en `arte/modelos/habitante_varon.glb`.
> Cómo se hizo, paso a paso: `docs/GUIA_SKILL_PERSONAJES_MODULARES.md`. Lo que sigue es el plan que se escribió antes.

Blender ya funciona en la sesión de la nube (`herramientas/rig/blender_nube.sh`), así que todo esto se hace sin pasar por el ordenador de
Pablo. Comprobado rehaciendo el cuerpo de la jugadora y uno de sus chalecos.

1. **Rig** con el esqueleto de ella: `decimar_por_zonas.py` y un `tools/autorig_habitante_varon.py` con las articulaciones medidas en su
   malla. Láminas de prueba en poses (brazos arriba, codos y rodillas a 90°, puño).
2. **Cambio en el juego:** `Pj3D.CUERPO_DE["habitante_varon"]` pasa de `jugadora_intermedia` a `habitante_varon`, se quita su entrada de
   `FORMA_DE`, las proporciones de partida del varón en `Complexion.CUERPOS` vuelven a 1,0 y sale de `Vecinos.CUERPOS_EN_ESPERA`.
3. **Su ropa.** Cada prenda se vuelve a encajar a su cuerpo desde el mismo GLB de Meshy que la de ella (`encajar_ropa.py`, una config
   por prenda y cuerpo) y se instala con otro id (`conjunto_var`, `chaleco_rojo_var`…). En `nucleo/datos/vecinos.json` la pieza pasa a
   tener una prenda por cuerpo: `"prenda": {"mujer": "chaleco_rojo_int", "varon": "chaleco_rojo_var"}`. Primero el `conjunto` (camisa,
   pantalón y botas), que es lo que le tapa el cuerpo; después las demás, por orden de uso.
4. **Lámina** con `herramientas/captura_habitantes.gd` y `captura_vecinos.gd` para decidir mirando.
