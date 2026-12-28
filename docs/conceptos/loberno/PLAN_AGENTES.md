# Loberno de la Fraga de Cailiag: cadena de agentes y contrato

Lámina: `docs/conceptos/loberno/lamina.webp` (1536 × 1024). Recortes ampliados: `output/loberno/ref/*_x3.png`
(se rehacen con `herramientas/blender/loberno/recortes.py`). Método: el del asesino
(`docs/conceptos/asesino_sumicio/PLAN_AGENTES.md`), escultura por código en Blender 5.2 y horneado a malla de juego.

Sustituye a `arte/modelos/emberheart.glb` (id `loberno` en `Pj3D.MODELO_DE`). Conserva su esqueleto «Wolf» de 51 huesos
y sus 17 clips, para que no cambie nada del combate, la marcha ni el salto.

## 1. La cadena

| # | Agente | Entrega | Necesita |
|---|--------|---------|----------|
| 1 | **Taller y medidas** (Sonnet) | `taller.py`, `recortes.py`, `lanzar.ps1`; articulaciones del Wolf en reposo; foto del loberno actual; propuesta de contrato | lámina |
| 2 | **Cabeza y melena** | `cabeza.py`: cráneo, hocico, orejas, ojos, cejas, mejillas, melena del cuello y pechera | 1 |
| 3 | **Cuerpo y patas** | `cuerpo.py`: tronco, cuatro patas, garras, pelaje del lomo, costado y grupa, manchas | 1 |
| 4 | **Cola** | `cola.py`: cola en cinco huesos, mechones, banda oscura y punta crema | 1 |
| 5 | **Dirección** (sesión principal) | `montar.py`: junta, compara con la lámina, manda correcciones | 2-4 |
| 6 | **Crítico sin contexto** | lista de diferencias de más a menos grave; vuelve a 2-4 hasta que no haya graves | 5 |
| 7 | **Horneado** | `hornear.py`: malla de juego, UV, texturas; ojos en material aparte | 6 |
| 8 | **Esqueleto** (Sonnet) | `rig.py`: huesos Wolf recolocados, pesos propios, 17 clips, GLB | 7 |
| 9 | **Godot** (Sonnet) | modelo puesto, pruebas y capturas en un nivel real con `Combate3D` | 8 |
| 10 | **Crítico final** | compara las capturas del juego con la lámina y la viñeta del cementerio | 9 |

2, 3 y 4 van a la vez; el resto, en fila.

## 2. Vistas de la lámina (píxeles x0, y0, x1, y1)

| Vista | Zona | Para qué manda |
|---|---|---|
| Lado (mira a la izquierda, de pie) | 985, 5, 1510, 268 | proporciones, patas, cola, reparto de color. **Es la postura de modelado** |
| Tres cuartos por detrás | 1125, 262, 1510, 585 | anchura, grupa, nacimiento de la cola, melena vista desde atrás |
| Acecho (grande) | 55, 55, 1115, 615 | forma del pelaje, garras, carácter; **no** es la postura de modelado |
| Cabeza «Acecho» | 20, 612, 350, 985 | cara de frente, orejas, melena |
| Cabeza «Mirada paralizante» | 360, 612, 695, 985 | la misma cara con los ojos encendidos |
| Paleta | 700, 865, 930, 915 | cinco colores |
| Viñeta de juego | 935, 620, 1530, 1010 | cómo se lee desde la cámara del juego |

## 3. Qué es el loberno (lo que tiene que reconocerse)

Mezcla de lobo y zorro, de pelo espeso en mechones anchos y planos, como hojas o plumas solapadas, con la punta
redondeada-aguda y un surco central. No es pelo fino: cada mechón es una forma grande y legible.

- **Silueta de lado.** Cabeza baja, a la altura de la cruz. Cuello enterrado en la melena. Pecho hondo, vientre recogido.
  Patas largas y secas con zarpas gruesas. Cola enorme: tan larga como el tronco, tan gruesa como el pecho, cae en arco
  hasta rozar el suelo.
- **Cabeza.** Cuña de zorro: hocico corto y afilado, trufa oscura pequeña, frente ancha. Orejas grandes, triangulares,
  erguidas y algo abiertas, borde y punta casi negros, interior crema con mechones. Ojos amarillos rasgados bajo cejas
  oscuras muy marcadas que bajan hacia el hocico (ceño). Mejillas en abanico de mechones hacia fuera y abajo.
- **Melena.** Corona de mechones rojos alrededor de la cabeza y el cuello, en tres o cuatro capas, que sigue por la cruz
  y la paletilla. Bajo la barbilla, pechera crema de mechones largos que cuelgan.
- **Lomo y costado.** Rojo teja. Manchas granate oscuro, redondeadas e irregulares, de tamaños distintos: grandes en la
  cruz y el lomo, medianas en el costado y el muslo. Ninguna en la cabeza, el vientre ni las patas.
- **Vientre.** Franja crema estrecha con flecos, del pecho a la ingle, y flecos crema detrás del codo y del muslo.
- **Patas.** Del codo y el corvejón hacia abajo, pardo muy oscuro casi negro, con paso gradual al rojo. Zarpas anchas de
  cuatro dedos con garras cortas pardas.
- **Cola.** Rojo con manchas en el arranque, banda ancha pardo-negra en el último tercio y punta crema grande, todo en
  mechones largos.
- **Ojos.** Material aparte (`Ojos`) para que el juego pueda encenderlos en la Mirada paralizante: iris amarillo
  `#e6c81e`, pupila oscura pequeña.

Paleta (se mide de la lámina; estos son orientativos): granate `#5a1c1c`, teja `#b8432a`, ocre `#c8902e`,
crema `#e6c9a0`, pardo-negro `#3a2a2c`.

## 4. Contrato de medidas

Blender, Z arriba, zarpas en `z = 0`. El eje, el frente y la escala son **los del `emberheart.glb` importado**: el modelo
nuevo ocupa el mismo sitio, mira al mismo lado y mide lo mismo de cruz que el actual. Las cifras las fija el agente 1
(`output/loberno/contrato.json`) y dirección las copia aquí.

Fijado el 26/12 (agente 1; cifras completas en `output/loberno/contrato.json`, dibujo en
`output/loberno/capturas/contrato_lado.png`):

- Mira a **-Y**, su izquierda es **+X** (el costado que se ve en «lado»).
- Vista lado: `Y = (px - 1217) * 0.013`, `Z = (254 - py) * 0.013`.
- Cabeza de frente: `X = (px - 188) * 0.00421`, `Z = 2.07 + (889 - py) * 0.00421`.
- Cruz con melena a 2,756 (el Wolf actual: 2,746). Largo total de Y -2,92 (hocico) a 3,95 (punta de la cola).
- Semianchos en X: melena 0,75; tronco 0,55; hombro 0,42; cadera 0,40; zarpas 0,34; radio máximo de la cola 0,5.
- Esqueleto simétrico: cada par de patas va en el promedio de las dos dibujadas (en la lámina van desfasadas).
- Recuadros corregidos: lado (978, 5, 1527, 262); tres cuartos (1110, 260, 1530, 585); cabezas desde y = 614.

Reparto del cuerpo entre partes:

| Parte | Abarca | Frontera |
|---|---|---|
| `cabeza` | cráneo, cara, orejas, toda la melena del cuello y la pechera crema | todo lo que nace por delante de la cruz (Y < -1,0) |
| `cuerpo` | tronco con muñón de cuello (queda tapado), patas, zarpas, pelaje de la cruz hacia atrás, manchas, flecos del vientre | de Y -1,2 a la grupa |
| `cola` | cola desde `cola_0`, con la raíz metida 0,25 en la grupa | Y > 1,1 |

El hueso que más cambia es la cola: el doble de larga que la del Wolf y caída hasta el suelo.

## 5. Dónde la lámina se contradice, y qué manda

- **Postura.** Se modela de pie como en la vista de lado, con las patas rectas y separadas, la cola caída. El acecho es
  cosa de la animación.
- **Cola.** En el lado cae y roza el suelo; en el acecho va tendida. Manda el lado.
- **Manchas.** No coinciden entre vistas. Manda el lado para el costado izquierdo; el derecho es parecido, no reflejado.
- **Melena.** En el acecho es mucho más voluminosa que de lado. Punto medio, tirando al acecho: es el rasgo de la bestia.

## 6. Reglas de las piezas

- Cada agente toca solo su archivo y guarda `output/loberno/partes/<parte>.blend`. No se toca `taller.py` ni otra parte.
- Nada fuera de `herramientas/blender/loberno/`, `output/loberno/` y `docs/conceptos/loberno/`. Sin git: ni add ni commit.
- Escultura de alta resolución; el detalle va en la malla. Triángulos libres en la escultura.
- Los mechones son parte de la escultura, fundidos por la raíz y sueltos por la punta. Las patas, separadas entre sí
  y del vientre; la cola, separada de las patas traseras; las orejas, despegadas de la melena.
- Ninguna pieza se estira en un solo eje para que encaje: se vuelve a modelar.
- No se da nada por bueno desde una miniatura ni por un número de parecido de silueta: comparar con el recorte ampliado,
  en lado, tres cuartos, frente y desde la cámara del juego.
- Blender se lanza siempre con `herramientas\blender\loberno\lanzar.ps1` (turno de tres a la vez).
