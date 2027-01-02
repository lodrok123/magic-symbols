# Cabezas de recambio de las vecinas

`lamina_cabezas_mujer_v1.png`: la lámina de Pablo (1/1/2027), doce caras de mujer en rejilla de 4 × 3, de frente, con el cuello entero.
Por filas: jóvenes (01 a 04), adultas (05 a 08) y mayores de pelo cano (09 a 12). Gruesas: 02, 07 y 10.

`lote_12/doce_cabezas_mujer_meshy.glb`: las doce en un solo modelo, generado por la API con `meshy-t3` (topología inteligente, 25 000
caras cuadradas; 20 créditos): `python3 herramientas/rig/meshy_generar.py <salida.glb> lamina_cabezas_mujer_v1.png --inteligente 25000`.
Salen separadas y con volumen (24 cm de fondo), como las del varón que Pablo generó en la web.
`lote_12/descartado_t25_relieve_plano.png`: lo que dio antes `meshy-t2.5` (15 créditos): separadas pero PLANAS, un relieve de 4 cm. No vale.

## Cómo están instaladas

1. `arte/meshy/partir_rejilla.py -- lote_12/doce_cabezas_mujer_meshy.glb <carpeta> 4 3` → `c01.glb` … `c12.glb`.
2. `herramientas/rig/colocar_kit.py -- <cNN.glb> arte/modelos/jugadora_intermedia_encaje.glb <colocada.glb>
   herramientas/rig/kit_cabezas_mujer.json cabeza_NN` (modo `cabeza`, con `melena`).
3. `GODOT=… herramientas/rig/instalar_prenda.sh cabeza_NN <colocada.glb> rigido_sobre=mixamorig_Head:1.36 material=piel_cara`
   (sin `CUERPO`: sobre jugadora_intermedia) → `arte/modelos/ropa_int_cabeza_NN.glb`.
4. `arte/modelos/ropa.json`: `cabeza_NN_int`, que apaga `piel_cabeza` y las quince zonas `pelo_fuera_…` del cuerpo.
5. `nucleo/datos/vecinos.json`: `cabeza_m01` … `cabeza_m12`, `"cuerpo": "mujer"`.

El cuerpo de ella no traía la cabeza aparte: la parte `jugador/cabeza_aparte.gd` al cargar una vecina (anillo del cuello a 1,27 m; en el
cuerpo de encaje, que mide 1,70, a 1,321).

## Lo que hubo que resolver (y sirve para el siguiente lote)

- **El cuello entre melenas.** Trenzas y melenas cuelgan pegadas al cuello: el ancho de la malla mide el pelo. En el kit, `melena`,
  `barbilla` (fracción de la altura de la pieza) y `cara_x` se leen en una vista de frente con regla; el corte va 4,5 cm bajo la barbilla,
  el cuello se mide por delante con rayos y solo él se cierra hacia el anillo. Donde las trenzas tocan el cuello (01, 08, 12), `cuello_ancho` a mano.
  Buscar la barbilla sola no funcionó (trenzas por delante, barbillas en punta).
- **El pelo largo se corta a la altura del hombro.** El cuello de ella mide 2 cm: el anillo está en la línea de los hombros, y lo que
  cuelgue por debajo atravesaría el cuerpo y la ropa. La 03 y la 12 quedan en media melena; la 01 y la 08, con la trenza cortada.
- **Rizos de la vecina.** Al partir por rejilla, a las piezas 05, 06, 07, 09 y 12 les cae un mechón suelto de otra cabeza: `colocar_kit` tira los
  grupos de vértices que no tocan la cabeza.
- **La parte de atrás, a oscuras.** De una lámina de frente, Meshy pinta la nuca casi negra, con un corte seco de perfil: lo oscuro de
  detrás de las orejas y de la coronilla se sube a la luz del resto del pelo.
- **Pelo cobrizo claro** (01): tiene la misma luz que la piel; `pelo_por_saturacion`. Las pecas vuelven a ser piel dentro del óvalo de la cara.
- **La cara a manchas con piel morena**: `saturacion_piel` [0,40, 0,60] lleva toda la piel pintada al tramo que el shader tiñe entero.

## Lo que queda a la vista

- Las cabezas son más pequeñas que la de la jugadora (cabezona, de muñeca): mismas proporciones que las del varón (`escala` 1,65).
- Teñido de oscuro, el pelo de la 01 (por detrás), la 04, la 06 y la 08 conserva mechas de color carne (brillos que salieron piel).
- Los adornos dorados (peinetas, flores) se tiñen con el pelo o con la piel: no hay una tercera clase.
- Las canas (09 a 12) no cambian de color de pelo con la vecina.
- Las gruesas (02, 07, 10) piden el cuerpo grueso de ella (`"personaje": "habitante_mujer_gruesa"`; `nucleo/datos/siluetas.json`).
- Con sombrero o capucha no hay cabeza de recambio (como en el varón).
