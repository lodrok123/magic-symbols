# GPU en el bosque: qué cuesta el suelo (26/12/2026)

RTX 4070 portátil, 1600 × 900, enchufado, jugadora quieta al inicio de `Bosque01C`. Había otros programas usando la gráfica: valen las diferencias (A/B alternado en la misma partida), no los totales.

## Dónde está el límite

| Nivel | Fotograma | GPU | Scripts y árbol |
|---|---|---|---|
| Bosque01C | 18,1 ms | 17,2 ms | 2,8–3,0 ms |
| TerrafinaC | 9,8 ms | 5,4 ms | ~3 ms |

El objetivo son 16,7 ms (60 fps). En el bosque limita la **gráfica**, no el código. La cueva va sobrada.

## El suelo

- Con el suelo oculto la GPU baja unos 6 ms; con el mismo suelo y un material liso, unos 7 ms. Lo caro es su **shader por píxel** (1.251 líneas, 124 lecturas de textura en el bosque).
- **Probado y descartado:** repartir el suelo en bloques de 8 × 8 casillas para no dibujar los de fuera de cuadro. 0,0 ms. Quitar la subdivisión de las losas tampoco baja nada. Los triángulos no son el problema.
- **Hecho** (`presentacion/maqueta/maqueta_shaders.gd`): hierba, arena y tierra se calculan una vez por píxel (la tierra se pedía once), y los ruidos de quemado, mojado, helado, escombro y baba se leen solo donde ese estado puede verse. **Ahorra 1,5–1,6 ms** en el bosque. En la cueva y en ruinas, nada que se distinga del ruido (allí el shader es más corto).
- **La imagen no cambia:** en el bosque, con 70 casillas en cinco estados, difieren 128 píxeles sueltos de 1,4 millones, repartidos también por flores y motas. En la cueva, 0. En ruinas (`PruebaGondPrision`), 0,014 % y como mucho 18/255.
- **Probado y no incluido:** saltarse transiciones, normales y losas donde no pesan. Otros 0,3 ms como mucho, a cambio de más condiciones en el shader.

## Lo que queda, por si hace falta

- **MSAA de 4x a 2x:** unos 2 ms. Cambia los bordes de la hierba: lo decide Pablo.
- Arbustos (`bush3`) 1,6 ms y hierba de pradera 1,3 ms.

## Ojo al medir

`Performance.TIME_PROCESS` da el **peor** fotograma de cada segundo, no la media: en el bosque marca 18–41 ms cuando el árbol tarda 2,8. Las cifras de «proceso» de notas anteriores son medias de picos.

Ocultar algo quita sus triángulos y también sus píxeles: para saber cuál de los dos cuesta hay que cambiar solo el material.

## Herramientas

`herramientas/medir_reparto_fotograma.gd` (en qué se va un fotograma), `medir_gpu_desglose.gd` (qué efecto gasta), `medir_gpu_multimallas.gd` (qué grupo de mallas) y `medir_gpu_suelo.gd` (el shader del suelo: `volcar`, `probar` otro y comparar la imagen).
