# Terra Fina entera (nivel `TerraFinaUnida`)

El valle y la Mourindade cargados a la vez en un solo nivel, unidos por una bajada que se anda. Sin pantalla de carga entre los dos.
El valle queda arriba y al norte; la Mourindade, debajo y al sur. `TerraFinaValle` y `TerraFinaPlaza` siguen existiendo aparte.

- Escena: `escenas/PrototipoTerraFinaUnida.tscn` (guion `terra_fina_unida.gd`, hereda de la plaza).
- Piezas: `terra_fina_bloque_valle.gd` (el valle como componente, también lo usa el valle suelto) y `terra_fina_bajada.gd`.
- Mapa: `mundo/datos_nivel/mapas/TerraFinaUnida.txt` (la plaza desplazada 2 columnas y 9 filas).
- El «Túnel de los custodios» está abierto y lleva a la cueva con E. La casa de Mid sigue siendo un subnivel.
- La casa-cantera del valle ya no es una puerta.

## Medidas

`mm` = metros de la maqueta de la ciudad; `mv` = del valle. El cero del valle cae en `mm = mv + (1.95, 13.08, -53.45)`.

Bajada, en el eje `x = 6` (z decrece hacia el norte):

| Tramo | z (mm) | Altura |
|---|---|---|
| Pie: rellano de abajo | -11.1 … -13.0 | 4.68 |
| Tramo B (25 peldaños) | -13.0 … -19.5 | 4.68 → 8.98 |
| Rellano medio | -19.5 … -21.3 | 8.98 |
| Tramo A (25 peldaños) | -21.3 … -27.8 | 8.98 → 13.28 |
| Rellano alto y umbral del muro | -27.8 … -29.7 | 13.28 |

Ancho libre: 3.70 en el pie (con un pilono y su farol a cada lado) y 2.42 al norte de z = -13.

## La escalera, a la vista desde la plaza

- Tramo B: muro alto escalonado al este (con sus dos faroles); al oeste, un pretil bajo abierto a la garganta del río, con una repisa de roca
  por fuera, y muro alto de -18.6 a -21.3, contra el estribo del puente de piedra.
- En z = -21.3, la boca del túnel: pared de roca desde el dintel (11.98) hasta 27.5 y una luz fría de día dentro (`montar_boca`, nodo
  `SoloCiudad`: solo en la capa de la ciudad).

## El corte de la maqueta de la ciudad (solo en este nivel)

El sombreador de la maqueta descarta lo que quedaría por encima de la escalera (`CORTES` en `terra_fina_unida.gd`):

| Qué | x | z | Se descarta |
|---|---|---|---|
| La casa del arco | 3.80 … 8.10 | -13.6 … -10.85 | por encima de 4.70 |
| El tramo, abierto a la garganta | 1.20 … 7.56 | -18.6 … -13.0 | por encima de la escalera − 0.28 |
| Lo alto del tramo y el rellano | 4.44 … 7.56 | -21.3 … -18.6 | por encima de la escalera − 0.28 |
| Dentro del túnel | 4.44 … 7.56 | -27.8 … -21.3 | de la escalera − 0.28 al dintel (11.98) |

Los ganchos están en `terra_fina_plaza.gd` (`_lleva_corte`, `_funciones_extra`, `_bloque_extra`) y en la plaza suelta no hacen nada. Los
trozos que tocan el corte llevan siempre un material con el bloque, se abran o no alrededor de Mid.

## Capas (solo se dibuja una)

| Capa | z (mm) | Se ve | Luz |
|---|---|---|---|
| Valle | ≤ -24.6 | valle y bajada | de día |
| Mourindade | > -24.6 | ciudad y bajada | de cueva |

El umbral va dentro del túnel y tan al norte porque, en la capa del valle, el borde del hueco del césped (z -22.45) tapa a Mid desde la
cámara A hasta z -25: con el umbral en -24.6 sale del negro (z -25.7) ya a la vista.

La pantalla se oscurece según la distancia al umbral (negro en él, nada a 1.1 m). No se pierde el control. En la ciudad los muros de la bajada
no se recortan, y las paredes de la cámara solo chocan con Mid en la plaza.

## Retoques a la maqueta

- Faroles: el modelo del farol del poste de la puerta (multimalla `Grupo_40_41_23`, material en el nodo) pasa a las dos jambas, a las cuatro
  ménsulas de la escalera y a los dos pilonos de su pie. Sin ventana no se leen las posiciones de las multimallas: las jambas quedan sin farol en las pruebas.
- Túnel de los custodios: quitada la escalera de madera de delante hasta z = 13.27 (con su farol; los largueros, cortados ahí). El resto del
  tramo sigue, apoyado en sus primeros postes, y sube hasta la galería del sur (z ≈ 19.3, altura ≈ 7.5).
- Los muros enterrados del foso acaban en 12.43, 0.15 por debajo del terreno del valle.

## Probar

- Jugar: `tools\probar_terrafina_unida.cmd`
- Prueba: `powershell -NoProfile -ExecutionPolicy Bypass -File tools\gd_claude.ps1 prueba_terrafina_unida -Segundos 900`
- Fotos: lo mismo con `captura_terrafina_unida -Ventana -Extra "--dir=C:/ruta/"`
