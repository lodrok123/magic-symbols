# Cabezas para los vecinos (1 de enero de 2027)

**Por qué:** todos los varones del pueblo llevan la misma cara y el mismo corte de pelo, y todas las mujeres también; solo cambian el
color del pelo, la piel y las medidas. Pablo, al ver al cantero: *«Integraría distintas caras para dar diversidad»*.

**Qué es:** la cabeza como una pieza más del sistema de vecinos (`nucleo/datos/vecinos.json`, ranura nueva `cabeza`). Cada cabeza es un
modelo de Meshy con su cara, sus orejas y su pelo; se monta sobre el cuello del cuerpo y apaga la cabeza que el cuerpo trae. Sin hacer:
este archivo es el pedido de arte, no el sistema.

**Medido antes de pedir nada:**

- El **varón** (`arte/modelos/habitante_varon.glb`) tiene el cuello limpio a 0,80 de su altura: una sección casi redonda de 11 cm de
  ancho sin pelo ni ropa alrededor. Ahí se cose una cabeza.
- La **mujer** (`jugadora_intermedia.glb`) no: la melena cae por detrás del cuello y se mete en el corte. Sus cabezas nuevas tienen que
  traer el pelo con ellas, y una melena larga irá rígida con la cabeza (se meterá en el hombro y en las capas al girar). Mejor pelo
  recogido o por encima de los hombros.
- A tamaño de juego una cabeza son unos 20 px. Lo que se distingue ahí es la **silueta**: el corte y el volumen del pelo, una barba, un
  moño, unas trenzas, la forma de las orejas. Los rasgos de la cara (nariz, cejas, boca) apenas se leen. Conviene que las cabezas se
  diferencien primero por silueta.

## Reglas de la imagen

1. Cuadrada, de 1024 px o más. Varias en una lámina valen (así se hicieron las doce del varón), con aire entre ellas.
2. **Busto corto:** cabeza, cuello entero y el arranque de los hombros. Cuello y hombros **desnudos**: sin cuello de camisa, sin
   pañuelo, sin collar. El cuello es por donde se cose; todo lo que lleve, Meshy lo modela.
3. **De frente, cabeza recta**, mirada al frente, boca cerrada, expresión tranquila. Si hay perfil y espalda de la misma cabeza, mejor:
   el pelo por detrás sale mucho más fiel con tres vistas.
4. **Mismo tono de piel y mismo pelo naranja** que los cuerpos base. No es por gusto: el color de pelo y de piel de cada vecino se
   cambia en el juego midiendo esos dos colores de la textura. Con otros de partida no se pueden recolorear. La variedad de color la
   pone el juego; la lámina pone la forma.
5. **Mismo estilo de render** que los cuerpos base (pintado plano, ojos pequeños y amables, orejas largas de elfo).
6. **Sin accesorios fundidos:** sin sombrero, sin diadema, sin pendientes, sin adornos en el pelo. Los adornos van como pieza aparte
   (ranura `tocado`), para que cualquier cabeza pueda llevarlos o no.
7. **Las barbas sí van con la cabeza** (son silueta), en el mismo naranja que el pelo.
8. Fondo liso gris claro, luz suave y pareja, sin sombras duras.

## Texto para la imagen

**Referencia que se pasa:** la vista de frente del cuerpo base (`arte/meshy/entrada/habitante_varon/frente.png` para ellos,
`arte/meshy/jugadora_intermedia_base_descalza_v1.png` para ellas). Manda en estilo, tono de piel y color de pelo.

> Same 3D render style, same skin tone and same peach-orange hair colour as the reference image, but a DIFFERENT face and a DIFFERENT
> haircut: a HEAD BUST of a stylized elf villager, as a swappable head for a dress-up game. Head, full bare neck and only the very top
> of bare shoulders; the bust ends in a clean horizontal cut below the collarbones. Front view, head perfectly straight, eyes looking
> forward, mouth closed, calm friendly expression, long pointed elf ears fully visible. [HEAD]. No clothes, no collar, no scarf, no
> necklace, no earrings, no hat, no hair ornaments. Plain light grey background, soft even lighting, no cast shadows. Square image,
> the head centred and filling most of the frame.

`[HEAD]` se sustituye por una de estas (o las que Pablo quiera; lo que importa es que se distingan en silueta):

**Ellos**

- `ADULT MALE, curly voluminous hair covering the top of the ears, round cheeks, soft jaw, thick eyebrows` (la del cantero)
- `ADULT MALE, very short cropped hair, square jaw, a short full beard, heavy brow`
- `OLDER MALE, bald on top with hair only at the sides and back, a long moustache, thin face, deep-set eyes`
- `YOUNG MALE, straight hair in a low short ponytail, narrow face, sharp chin, thin eyebrows`

**Ellas**

- `ADULT FEMALE, hair in a high round bun, oval face, small nose`
- `ADULT FEMALE, two thick braids pinned up in a crown around the head, round face, freckles`
- `OLDER FEMALE, short wavy hair above the ears, thin face, soft wrinkles at the eyes`
- `YOUNG FEMALE, chin-length bob with a straight fringe, wide cheeks, big round eyes`

Para el perfil y la espalda de la misma cabeza: el mismo texto cambiando `Front view` por `Left side view (profile)` y por
`Back view`, pasando como referencia la imagen de frente ya hecha.

## Qué pasa después (lo hace Claude cuando lleguen las imágenes)

1. Meshy. Las doce del varón las generó Pablo de una vez desde la web (topología inteligente, 25 000 caras) y salieron separadas y
   bien: `arte/meshy/entrada/cabezas_varon/LEEME.md`. Por la API con malla densa, un lote de caras se funde en una sola cabeza.
2. Cortar por el cuello, llevar su anillo al del cuerpo (0,80 de la altura en el varón) y coserla: rígida con el hueso de la cabeza,
   repartida con el cuello en el anillo.
3. Igualar el tono de piel de la textura al del cuerpo (se mide en las dos y se corrige una vez, al instalar).
4. Partir el cuerpo para que su cabeza sea una zona que se apaga, y calcular para cada cabeza el pelo que sobresale de cada capucha,
   como ya se hace con la cabeza del cuerpo (`tools/autorig_habitante_varon.py`).
5. Alta en `vecinos.json` como ranura `cabeza`, con los cuerpos a los que vale.

**Riesgos, sin probar todavía:** que la costura del cuello se note al girar la cabeza o con la luz de lado; que el tono de piel no
case del todo aunque se corrija; que el recolor de pelo no coja bien un pelo con otro sombreado. La primera cabeza se hace sola, como
prueba, antes de pedir las demás.

## Resultado de la primera prueba (1/1/2027, noche)

- La lámina de doce caras de Pablo está en `arte/meshy/entrada/cabezas_varon/`. **Cuatro caras en una imagen dan una sola cabeza**: una por imagen.
- La costura del cuello y el tono de piel, que eran los riesgos sin probar, salen bien con la 03: el programa corta el busto, cierra el cuello
  al del cuerpo y repinta pelo y piel con los colores de partida. No hace falta que la lámina traiga el pelo naranja ni el tono de piel base.
- Sigue valiendo: busto corto con el cuello a la vista, sin accesorios fundidos, fondo liso.
