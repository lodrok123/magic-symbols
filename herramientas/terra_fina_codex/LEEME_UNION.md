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
| Rellano de abajo y marco | -11.1 … -13.0 | 4.68 |
| Tramo B (25 peldaños) | -13.0 … -19.5 | 4.68 → 8.98 |
| Rellano medio | -19.5 … -21.3 | 8.98 |
| Tramo A (25 peldaños) | -21.3 … -27.8 | 8.98 → 13.28 |
| Rellano alto y umbral del muro | -27.8 … -29.7 | 13.28 |

Ancho libre: 1.86 en el marco y 2.42 al norte de z = -13.

## Capas (solo se dibuja una)

| Capa | z (mm) | Se ve | Luz |
|---|---|---|---|
| Valle | < -23.85 | valle y bajada | de día |
| Bajada | -23.85 … -11.9 | bajada sobre negro | de cueva |
| Mourindade | ≥ -11.9 | ciudad | de cueva |

La pantalla se oscurece según la distancia al umbral más cercano (negro en él, nada a 1.1 m). No se pierde el control.

En la capa Bajada, unas losas del color del fondo («tapas», `montar_tapas`) esconden los muros por fuera y sus muros no se recortan.

## Retoques a la maqueta

- Faroles: el modelo del farol del poste de la puerta (multimalla `Grupo_40_41_23`, material en el nodo) pasa a las dos jambas y a las cuatro
  ménsulas de la escalera. Sin ventana no se leen las posiciones de las multimallas: las jambas quedan sin farol en las pruebas.
- Túnel de los custodios: quitada la escalera de madera de delante hasta z = 13.27 (con su farol; los largueros, cortados ahí). El resto del
  tramo sigue, apoyado en sus primeros postes, y sube hasta la galería del sur (z ≈ 19.3, altura ≈ 7.5).
- Los muros enterrados del foso acaban en 12.43, 0.15 por debajo del terreno del valle.

## Probar

- Jugar: `tools\probar_terrafina_unida.cmd`
- Prueba: `powershell -NoProfile -ExecutionPolicy Bypass -File tools\gd_claude.ps1 prueba_terrafina_unida -Segundos 900`
- Fotos: lo mismo con `captura_terrafina_unida -Ventana -Extra "--dir=C:/ruta/"`
