# Rendimiento de la ruta de la demo (13/12/2026)

Fase 2 del plan de optimización. Objetivo decidido por Pablo el 12/12: **60 fps (16,7 ms por fotograma) a 1600 × 900** en la RTX 3070.
Medido con ventana en esta máquina (i7-12700F, RTX 3070), sin sincronía con la pantalla, en cuatro sitios de cada nivel.

## Conclusiones

1. **La tarjeta gráfica va sobrada en los seis niveles**: entre 2,7 y 6,8 ms de GPU de media (el peor sitio, 8,1 ms). Hay margen para «belleza primero».
2. **Cuatro niveles cumplen de sobra**: Terra Fina, la cueva, Monte Sumicio y el bosque de la cabaña van por debajo de 10 ms de mediana y de 16 ms en el percentil 95.
3. **Los dos bosques proto dan tirones**: la mediana es buena (9 a 16 ms), pero uno de cada cinco fotogramas tarda unos 40 ms.
4. **El tirón tiene un solo dueño**: `presentacion/elementos/agua_base_3d.gd`. Cada 5 fotogramas su `_process` gasta entre 25 y 28 ms (la lectura del agua para dibujarla). El resto de scripts juntos no llegan a 5 ms.
5. **Lo que más cuesta de GPU en los bosques** es el decorado por lotes (1,6 a 3,2 ms), el SSAO (0,9 a 1,3), la sombra del sol (0,8 a 1,2) y el MSAA (0,7 a 1,2). Nada de eso necesita recorte para llegar a 60 fps.
6. **Carga**: de 6 s (Terra Fina) a 20 s (Monte Sumicio). Los bosques, 15 a 17 s.

## Qué falta para 60 fps estables

Solo una cosa: quitar el tirón del agua en los bosques (repartir esa lectura entre fotogramas, hacerla solo cuando el agua cambia, o sacarla del hilo principal). No cambia el aspecto. Es la tarjeta «Agua: tirón de 25 ms cada 5 fotogramas en los bosques».

## Límites de la medida

- Una sola pasada por nivel, con el juego quieto en cada sitio; sin combate ni hechizos en pantalla.
- Con `--fixed-fps 60` el juego avanza a paso fijo; el tirón cae cada 5 fotogramas. Jugando de verdad no lo he medido.
- El desglose de GPU tiene un ruido de unos ±0,4 ms: las cifras pequeñas o negativas son ruido.
- La cueva se ha medido con la cámara del juego (4,5 ms de GPU). Las cifras de MS-496 (13 a 37 ms) eran con la cámara A del piloto y no se han repetido.
- No he medido el paso de la simulación de agua por separado (pedido en MS-77): el perfil señala la lectura para dibujar, no la simulación.

## Cómo repetirla

- Los seis niveles: `tools\medir_rendimiento_demo.cmd` (unos 25 minutos, abre ventanas). Tabla en `output\rendimiento\tabla_rendimiento.md`.
- Un nivel: `godot --path . --fixed-fps 60 --resolution 1600x900 -s res://herramientas/medir_rendimiento_demo.gd -- <Nivel> <carpeta>`
- De dónde sale un tirón: `godot --path . --fixed-fps 60 --resolution 1600x900 -s res://herramientas/perfil_picos.gd -- <Nivel>`

# Coste por nivel

Objetivo: 60 fps = 16,7 ms por fotograma. «Peor sitio» = el de mayor tiempo real por fotograma de los cuatro medidos.

Fotograma = tiempo real entre fotogramas sin sincronía (mediana / percentil 95 / peor de 90). Pico de proceso y de física = el peor fotograma del último segundo, según el motor.

| Nivel | Carga (s) | Fotograma (ms) | p95 | Peor | fps | GPU (ms) | Pico de proceso (ms) | Pico de física (ms) | CPU de render (ms) | Llamadas | Triángulos | VRAM (MB) |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| TerraFina | 6,3 | 4,7 | 7,0 | 9,1 | 211 | 4,0 | 505,9 | 0,1 | 0,9 | 335 | 876.398 | 1267 |
| Cueva_Terrafina | 18,6 | 6,3 | 11,9 | 13,9 | 159 | 5,4 | 22,6 | 0,8 | 2,1 | 1053 | 4.768.635 | 1488 |
| BosqueProto01 | 17,2 | 16,3 | 41,5 | 46,3 | 61 | 3,9 | 43,6 | 7,5 | 1,9 | 323 | 1.120.760 | 1879 |
| BosqueProto02 | 14,9 | 10,6 | 40,4 | 44,2 | 95 | 7,9 | 41,4 | 32,9 | 2,0 | 446 | 2.142.115 | 2000 |
| MonteSumicio | 20,5 | 3,9 | 5,5 | 6,3 | 258 | 3,3 | 11,3 | 0,4 | 0,6 | 172 | 315.163 | 1113 |
| BosqueCabana | 15,0 | 9,4 | 14,7 | 16,0 | 107 | 8,1 | 28,4 | 7,7 | 1,6 | 264 | 1.420.186 | 2108 |

# Qué ahorra quitar cada categoría (ms de GPU, media de los sitios medidos)

| Nivel | GPU con todo | sombra_sol | sombras_puntuales | luces_puntuales | decorado_lotes | agua | hierba | particulas | personajes | ssao | glow | niebla | msaa | escala_075 |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| TerraFina | 3,40 | 0,53 | 0,24 | 0,13 | 0,41 | 0,31 | 0,26 | 0,08 | 0,27 | 0,86 | 0,38 | 0,03 | 0,58 | 1,08 |
| Cueva_Terrafina | 4,46 | -0,01 | 0,03 | 0,55 | -0,15 | 0,43 | -0,12 | -0,27 | -0,21 | 0,42 | 0,30 | 0,12 | 0,49 | 0,89 |
| BosqueProto01 | 5,41 | 0,78 | -0,24 | -0,07 | 1,59 | 0,46 | -0,26 | -0,33 | -0,09 | 0,92 | 0,07 | -0,28 | 0,68 | 0,96 |
| BosqueProto02 | 6,79 | 1,16 | -0,10 | -0,07 | 3,15 | 0,55 | -0,06 | 0,01 | -0,14 | 1,34 | 0,05 | -0,12 | 1,19 | 1,85 |
| MonteSumicio | 2,67 | 0,08 | 0,18 | 0,19 | 0,02 | 0,09 | 0,03 | 0,08 | 0,14 | 0,43 | 0,36 | 0,02 | 0,54 | 0,87 |
| BosqueCabana | 6,44 | 1,07 | 0,17 | -0,02 | 3,02 | 0,48 | 0,03 | -0,01 | -0,07 | 1,34 | 0,16 | -0,10 | 0,83 | 1,75 |

# Qué hay en cada nivel

| Nivel | Nodos | Mallas sueltas | Lotes | Copias en lotes | Luces puntuales | Con sombra | Partículas | Enemigos |
|---|---|---|---|---|---|---|---|---|
| TerraFina | 1048 | 286 | 171 | 2117 | 2 | 0 | 31 | 2 |
| Cueva_Terrafina | 15893 | 2598 | 48 | 319208 | 60 | 4 | 202 | 4 |
| BosqueProto01 | 6209 | 1454 | 2747 | 25646 | 22 | 0 | 72 | 11 |
| BosqueProto02 | 5719 | 1716 | 2700 | 23243 | 3 | 0 | 44 | 6 |
| MonteSumicio | 5416 | 2402 | 1 | 3311 | 53 | 0 | 61 | 0 |
| BosqueCabana | 4612 | 1338 | 2037 | 17986 | 10 | 0 | 60 | 5 |

# De dónde salen los fotogramas lentos

### BosqueProto01

```
BASE 600 fotogramas: mediana 18.5 ms · p95 47.0 · peor 80.8 · lentos (>25 ms): 147 · cada cuántos fotogramas caen: [1, 4, 5, 5, 5, 3, 2, 5, 1, 4, 5, 5, 5]
CRONOMETRADO 600 fotogramas: mediana 13.4 ms · p95 37.7 · peor 47.5 · lentos (>25 ms): 121 · cada cuántos fotogramas caen: [5, 5, 5, 5, 5, 5, 5, 5, 5, 5, 5, 5, 5]
LENTOS 121 fotogramas de más de 25 ms; media 36.6 ms. Reparto medio de un fotograma lento:
L    24.58 ms | presentacion/elementos/agua_base_3d.gd
L     1.91 ms | enemigos/combate_3d.gd (física)
L     1.16 ms | magia/lanzador_3d.gd
L     0.82 ms | mundo/nube_veneno_3d.gd
L     0.30 ms | jugador/jugador_3d.gd
L     0.27 ms | mundo/mundo_3d.gd
L     0.21 ms | jugador/pj_3d.gd
L     0.15 ms | laboratorios/haz_gas/haz_gas.gd
L     0.14 ms | presentacion/prueba_test2.gd
L     0.13 ms | objetos/trampa_dragon_3d.gd (física)
L     0.09 ms | 
L     0.08 ms | presentacion/ui/pista_proximidad.gd
L     5.82 ms | (sin explicar: motor, render, nodos nacidos después)
NORMAL reparto medio de TODOS los fotogramas:
N     4.97 ms | presentacion/elementos/agua_base_3d.gd
N     1.97 ms | enemigos/combate_3d.gd (física)
N     1.00 ms | magia/lanzador_3d.gd
N     0.76 ms | mundo/nube_veneno_3d.gd
N     0.29 ms | jugador/jugador_3d.gd
N     0.19 ms | jugador/pj_3d.gd
N     0.16 ms | laboratorios/haz_gas/haz_gas.gd
N     0.16 ms | objetos/trampa_dragon_3d.gd (física)
N     0.15 ms | presentacion/prueba_test2.gd
N     0.10 ms | mundo/mundo_3d.gd
FIN
```

### BosqueProto02

```
BASE 600 fotogramas: mediana 11.0 ms · p95 42.8 · peor 684.6 · lentos (>25 ms): 124 · cada cuántos fotogramas caen: [5, 5, 5, 5, 5, 5, 5, 5, 5, 1, 4, 5, 5]
CRONOMETRADO 600 fotogramas: mediana 11.4 ms · p95 39.2 · peor 486.3 · lentos (>25 ms): 123 · cada cuántos fotogramas caen: [5, 5, 5, 5, 5, 5, 5, 5, 5, 5, 5, 5, 5]
LENTOS 123 fotogramas de más de 25 ms; media 40.7 ms. Reparto medio de un fotograma lento:
L    27.62 ms | presentacion/elementos/agua_base_3d.gd
L     4.08 ms | objetos/trampa_dragon_3d.gd (física)
L     2.22 ms | magia/lanzador_3d.gd
L     1.00 ms | enemigos/combate_3d.gd (física)
L     0.28 ms | jugador/jugador_3d.gd
L     0.26 ms | mundo/mundo_3d.gd
L     0.20 ms | presentacion/prueba_test2.gd
L     0.13 ms | 
L     0.11 ms | jugador/pj_3d.gd
L     0.07 ms | presentacion/ciclo_dia_3d.gd
L     0.06 ms | presentacion/ui/pista_proximidad.gd
L     0.06 ms | presentacion/vfx/toy/haz_gas_juego.gd
L     4.22 ms | (sin explicar: motor, render, nodos nacidos después)
NORMAL reparto medio de TODOS los fotogramas:
N     5.67 ms | presentacion/elementos/agua_base_3d.gd
N     2.23 ms | magia/lanzador_3d.gd
N     1.06 ms | enemigos/combate_3d.gd (física)
N     0.86 ms | objetos/trampa_dragon_3d.gd (física)
N     0.28 ms | jugador/jugador_3d.gd
N     0.20 ms | presentacion/prueba_test2.gd
N     0.12 ms | 
N     0.10 ms | jugador/pj_3d.gd
N     0.09 ms | mundo/mundo_3d.gd
N     0.07 ms | presentacion/ciclo_dia_3d.gd
FIN
```
