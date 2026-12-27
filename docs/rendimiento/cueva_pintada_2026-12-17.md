# Rendimiento de CUEVA_PINTADA.cmd (17/12/2026)

> **HISTÓRICO (27/12/2026).** Documento de su fecha: describe el proyecto como era entonces y puede contradecir lo de hoy. Lo que vale está en `docs/DECISIONES_VIGENTES.md` y en el código. Se conserva porque queda algo suyo sin cerrar o sin recoger en otro sitio.

Escena: `laboratorios/CuevaPintada.tscn` = `PruebaCuevaTerrafinaPrototipo01` (piloto de cueva V1–V5 sobre el mapa generado) + `laboratorios/cueva_pintada.gd`.
Medido a 1600 × 900 en la RTX 3070 con el tiempo real de GPU del viewport y el tiempo real entre fotogramas (sin sincronía ni tope).

**Ojo con las cifras absolutas.** Durante las medidas la máquina no estaba libre: con Godot cerrado la GPU seguía al 54 %, a 83 °C (Steam, Battle.net, Opera GX, el reproductor de vídeo…). La cuarta pasada salió inservible por eso: la base saltaba de 6,7 a 17 ms sin tocar nada. Me fío de lo que se repite en las pasadas con el tiempo parado y del tirón de CPU, que no depende de la GPU.

## Cómo va

- Fotograma real: **14,2 ms de mediana (≈70 fps), p95 24 ms, el peor 42 ms**. No llega a 60 fps estables.
- GPU: entre 6,6 y 7,1 ms con el tiempo parado y entre 11 y 14 ms con el tiempo corriendo (y la máquina ocupada). CPU de render: entre 2,3 y 2,8 ms. 1.200 a 1.330 llamadas de dibujo y 7,3 millones de triángulos por fotograma.
- Escena: 28.000 nodos, 5.000 mallas, 4.531 materiales distintos (2.963 son de muro), 179 luces (163 puntuales visibles, 4 con sombra) y 186 sistemas de partículas.
- **La pintura casi no cuesta**: los modos 2–4 suman entre 0,1 y 0,3 ms de GPU respecto al original.

## Dónde se puede ganar sin tocar el aspecto

| # | Qué | Dónde | Ganancia medida | Riesgo visual |
|---|---|---|---|---|
| 1 | **El repartidor de sombras busca las luces en toda la escena cada 0,3 s.** `find_children("*","Light3D")` recorre 28.000 nodos y tarda 11,6 ms. Es el tirón que sale cada 18 fotogramas; `perfil_picos` lo atribuye a `piloto_cueva_gen.gd` (12 ms por fotograma lento). Arreglo: guardar la lista de luces una vez y escribir `shadow_enabled` solo en las que cambian. | `laboratorios/piloto_cueva/piloto_cueva_v3.gd:246` | quita el pico de 12 ms cada 0,3 s (p95 de 24 a unos 16 ms) | ninguno |
| 2 | **El musgo V4 es una sola multimalla de 11.503 cojines** (196 triángulos cada uno, 2,25 M en total). Como Godot recorta una multimalla entera o nada, se dibuja todo el musgo de la cueva aunque la cámara solo vea una sala. Arreglo: partirla en trozos por zonas (por ejemplo, de 16 × 16 casillas). | `piloto_cueva_v3.gd:590` (`_v3_lote_musgo`), llamado desde V4/V5 | 0,6 a 2 ms de GPU (al ocultarla bajan 2,25 M de triángulos) | ninguno: mismas piezas en el mismo sitio |
| 3 | **Decorado: 3.353 mallas sueltas que dan sombra y 2.963 materiales de muro distintos.** Cuestan CPU de render (al ocultar el decorado, de 2,3 a 1,6 ms) y llamadas de dibujo en las sombras de las 4 antorchas (sin sombras, las llamadas bajan de 1.265 a 661). Arreglo: un material compartido por tipo de muro (lo que varíe entre muros, a parámetros por instancia) y piezas repetidas en lotes. | generador del decorado y `cueva_pintada.gd`, que ya pinta por material | hasta 1,1 ms de CPU de render y parte del coste de las sombras | ninguno si se conserva la variación por pared |

### Hecho el 17/12 (arreglos 1 y 2)

| | Antes | Después |
|---|---|---|
| Fotograma real (mediana / p95 / peor, `perfil_picos`, 600 fotogramas) | 14,2 / 24,1 / 42,5 ms | **9,4 / 11,6 / 12,9 ms** |
| Fotogramas de más de 25 ms | 27 (uno cada 18) | 0 |
| Triángulos por fotograma (frente / raíz / inicio) | 6,14 / 6,35 / 7,25 M | 3,56 / 3,98 / 4,95 M |
| GPU con el tiempo parado (frente / raíz / inicio) | 6,8 / 7,0 / 7,0 ms | 5,7 / 6,0 / 5,8 ms |

- Capturas antes y después (`comprobar_cueva_pintada.gd` + `comparar_capturas.py`): la diferencia está dentro del ruido entre dos pasadas sin cambios (≤ 0,16 % de píxeles; solo la pose de la jugadora, las motas y el parpadeo de las antorchas).
- También vale para la cueva de la demo (`escenas/cueva_terra_fina.gd` hereda del mismo piloto).
- `prueba_cueva_gen` y `prueba_cueva_terra_fina_escena` dan los mismos fallos que con el archivo original (el `.txt` del generador, `cats3_lanzador` y las salidas): no son de este cambio.

**El arreglo 3 no se ha hecho.** Cada muro lleva su copia del material común (`ocluso_3d.gd`, `convertir_nodo`) porque en ella guarda su estado: quemado, disuelto, calor del hechizo de fuego y viento. Compartir el material exige pasar esos parámetros a `instance uniform` en el shader común de todo el juego. Además, lo que se gana es el cambio de material, no llamadas de dibujo: el 1,1 ms era ocultar el decorado entero.

## Lo que gana más pero cambia algo (decide Pablo)

| Qué | Ganancia | Qué cambia |
|---|---|---|
| Sombras de las 4 antorchas en paraboloide doble en vez de cubo | 1,35 ms de GPU | costuras en la sombra |
| Que las piezas pequeñas (piedras del pie, fragmentos) no den sombra a las antorchas | parte de los 1,1–1,35 ms de las sombras | sombras de piezas pequeñas |
| Menos luces puntuales (163: 25 antorchas, 25 haces, 23 rebotes de fuego, 17 llamas de radio 13…) | 1,7 a 3,5 ms quitándolas todas | la luz de la cueva |
| Quitar el SMAA (ya hay MSAA 4×) | 0,18 ms | casi nada |
| Agua (0,6–0,8 ms con solo 5.800 triángulos: es el shader) | por investigar | — |

## Lo que no merece la pena

- Atlas de sombras de 2048: no gana nada.
- SSAO a media resolución: ya lo está.
- La niebla volumétrica tiene densidad 0 y ningún volumen visible: apagarla no cambia nada medible.
- La pintura: entre 0,1 y 0,3 ms.

## CPU fuera del render

En un fotograma normal, los scripts suman unos 4 ms. El que más gasta es `enemigos/gatopedro_3d.gd` (1,07 ms de física por fotograma). Ni pausar la física ni parar los `_process` cambia el fotograma: lo que manda es la GPU y el pico del punto 1.

## Cómo repetirlo (con la máquina libre)

```
C:\Users\pablo\Downloads\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64_console.exe --path E:\magic-symbols --script res://herramientas/medir_cueva_pintada.gd --fixed-fps 30
… --script res://herramientas/medir_cueva_pintada_detalle.gd --fixed-fps 30
… --fixed-fps 60 --resolution 1600x900 -s res://herramientas/medir_cueva_pintada_cpu.gd
… --fixed-fps 60 --resolution 1600x900 -s res://herramientas/perfil_picos.gd -- res://laboratorios/CuevaPintada.tscn 600
```

Resultados en `output/cueva_pintada_rendimiento/` (`desglose.json`, `detalle.json`, `cpu.json`, `vestido.json`).
