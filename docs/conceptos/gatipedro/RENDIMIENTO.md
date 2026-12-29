# Gatipedro · coste medido (27/12/2026)

Herramienta: `herramientas/medir_gatipedro.gd` (sala PtGatipedro real, con ventana, 1600×900, un paso de física por fotograma). RTX 4070 portátil.
La GPU no estaba libre (55–99 % de uso, otros Godot abiertos): los milisegundos de fotograma sirven para comparar fases, no como fps de Pablo.

Script de los gatos por fotograma, en ms (media / p95 / máximo). «Antes» = antes de arreglar la huida y la sal.

| Fase | Antes | Después | Objetivo |
|---|---|---|---|
| Sin gatos | 0 | 0 | — |
| 4 gatos en reposo | 1,18 / 1,52 / 1,9 | 1,2–1,4 / 1,6–1,8 / 2,3 | < 1: **no se cumple** |
| Uno huyendo, perseguido | 4,20 / 20,6 / 37 | 1,43 / 1,97 / 26 (una vez) | < 2: se cumple |
| Pesadilla con copia | 5,49 / 5,0 / **728** | 1,27 / 1,71 / 2,7 | sin picos > 5: se cumple |
| Tras una captura | 3,92 / 6,6 / 15 (423 errores) | 1,51 / 2,02 / 3,0 | — |
| Coste del instante de capturar | no medido (116 con la sala ya arreglada) | 12 | < 5: **no se cumple** |

Render (ms, GPU): sin gatos 8,9 → 9,2; con 4 gatos 9,0; con la copia 8,8. Los modelos a ×4 no pesan de forma apreciable (+0,1 ms y +100 llamadas
de dibujo). Las luces de estación cuestan alrededor de 1 ms en la línea base.

## Qué pesaba

- **El tirón de la pesadilla (728 ms):** crear la copia (instanciar el GLB y sus sombreadores) en el momento. Ahora el cuerpo se prepara al cargar y se reutiliza.
- **La huida:** buscaba camino (BFS, ~6 ms) cada fotograma y alternaba «huye»↔«vuelve». Ahora la ruta se guarda 0,5 s, la percepción de «acorralado»
  y la jaula también, y el estado no oscila.
- **Tras capturar:** el error de la referencia liberada, repetido cada fotograma.
- **Capturar:** montar la moneda, la gota de tinta y leer las piezas del premio la primera vez. Se cargan al entrar en la sala (116 → 12 ms).

## Lo que queda

- En reposo, un gato cuesta 0,2 ms en bucle aislado (`_ia` 0,14: percibir 0,04 y decidir 0,08); en partida 0,3. Bajar de 1 ms con cuatro pide
  escalonar la percepción y la decisión a 0,1 s, que cambia la respuesta del gato: no se ha hecho.
- Pico de ~26 ms la primera vez que un enemigo arde (efectos de quemado de `Combate3D`, común a todos los enemigos).

## El bajón de fps de la partida de Pablo: causa encontrada

**Un gato en pánico buscaba jaula y casa recorriendo casillas hasta cuatro veces en cada paso de física** (`_jaula_refugio` y `_siguiente_hacia`
de la versión `8157b8d1c`). La búsqueda costaba más que los 16,7 ms que dura un paso, así que Godot metía 8 pasos por fotograma para ponerse al
día (su tope), cada uno igual de caro.

- En los registros: 60 fps en todos los lanzamientos con los gatos tranquilos o recién asustados; 7, 8 y 13 fps entre 3 y 10 s después de darle
  con fuego a uno. El de 7 son 133 ms por fotograma: 8 pasos de 1/60 s justos.
- Reproducido a tiempo real con `herramientas/medir_gatipedro_fps.gd`, un gato en pánico: con la búsqueda de antes, **4,3 fps** (26 ms por paso,
  8 pasos por fotograma); con el código de hoy, **71 fps**, igual que con los gatos tranquilos (72).
- Arreglado en `97eb1aaf5`: la ruta se guarda 0,5 s o hasta cambiar de casilla, y usa el buscador de caminos de los goblins.
- Comprobado por Pablo el 28/12 («ahora está bien»): 17 lanzamientos en casi 5 minutos, todos a 60 fps.
- `medir_gatipedro.gd` no lo veía porque va con `--fixed-fps 60`: un solo paso de física por fotograma.
