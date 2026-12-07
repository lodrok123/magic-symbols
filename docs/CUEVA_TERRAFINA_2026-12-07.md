# Cueva de Terra Fina rehecha: pasillo con ramales (7/12/2026)

Pablo (chat, 7/12): «Vamos ahora a crear un nivel de juego. Revisa la cueva terrafina. Créala con las modificaciones que sea un pasillo con ramificaciones con al menos 6 puzzles».

He seguido la fila CUEVA_TERRAFINA del `docs/MAPA CONCEPTUAL DEMO.xlsx`, que Pablo aceptó el 28/11. Pide regenerar con el generador, solo puzles aceptados, fuego y flecha, el cofre de la línea al final, savia y página del grimorio en puzles, gatopedros y salida hacia el bosque.

- **Nivel:** `mundo/datos_nivel/mapas/Cueva_Terrafina.txt` y `escenas/PruebaCueva_Terrafina.tscn`. Es el mismo nivel de la ruta, sustituido. El anterior está en git y en `output/copias_niveles/2026-12-03/Cueva_Terrafina.txt`.
- **Cómo se hace:**
  - Receta `herramientas/generador_mapas/recetas/cueva_terrafina.json` (algoritmo «recorrido», que pone una sala por nodo).
  - Lote `herramientas/generador_mapas/lotes/cueva_terrafina.json`.
  - Script `herramientas/generar_cueva_terrafina.gd -- --exportar`; con `--buscar` prueba semillas.
  - Se puede retocar en `GENERADOR_MAPAS.cmd`.
- **Prueba:** `herramientas/prueba_cueva_terrafina.gd` (sin ventana). Comprueba que carga, que están las piezas, el suelo, las paredes y la colisión, y que se llega andando a cada sala contando lo que abre cada puzle.
- **Plano:** `docs/capturas/cueva_terrafina_2026-12-07/plano.png` (`herramientas/plano_cueva_terrafina.py`). Hoja de las salas de puzle con la cámara del juego: `Cueva_Terrafina_puzles.jpg` en la misma carpeta.

## El recorrido

Camino principal, de la boca (abajo a la izquierda) a la salida (arriba a la derecha). Cada puzle naranja cierra el paso con una puerta hasta que se resuelve.

| # | Sala | Plantilla (aceptada) | Papel |
|---|---|---|---|
| — | Boca de la cueva | — | entrada; salida de vuelta a Monte Sumicio |
| 1 | La vía de la vagoneta | `vagoneta_pista` | abre el paso |
| — | Galería de los gatopedros | — | 3 gatopedros |
| 2 | El relé de braseros | `rele_braseros` | abre el paso |
| 3 | Dos braseros que abren | `braseros_puerta` | abre el paso |
| 4 | El cristal dormido | `cristal_receptor` | abre la sala del cofre de la línea |
| — | El cofre de la línea | — | **cofre legendario con glifo línea**, y el cofre del tesoro |
| — | Sala de la salida | — | 1 gatopedro; sale a Bosque_01 (entrada `llegada_m1`, la que usa BosqueProto01) |

Ramales con premio (salas a un lado del camino, sin cerrar el paso):

| # | Ramal | Plantilla (aceptada) | Premio |
|---|---|---|---|
| 5 | La vagoneta contra el muro (desde la vía) | `vagoneta_boton` | cofre común |
| 6 | El muro que suena hueco (desde la galería) | `barril_muro` | **hoja del grimorio** (cofre legendario: el secreto del muro de la fila del Excel) |
| 7 | Tres braseros y la savia (desde el relé) | `braseros_premio` | **fragmento de savia** (cofre épico) |
| 8 | La pista de las dos piedras (desde los dos braseros) | `pista_dos_piedras` | cofre épico |

Son 8 puzles, todos aceptados en playtest. La runa del nivel es fuego y flecha.

## Comprobado

- La prueba sin ventana da 24 OK y 1 fallo, que ya existía (MS-262): las salidas apuntan a `MonteSumicio:desde_fraga` y `Bosque_01:inicio`, y esas entradas no tienen nombre en sus niveles. El viaje funciona igual: la jugadora aparece en el inicio del otro nivel.
- Se llega andando a todas las salas y a las dos salidas.

## Lo que no está hecho

1. **Sin jugar a mano.** Las plantillas ya las validó Pablo, pero no su orden ni su dificultad seguidas.
2. **Faltan los dos puzles de línea del Excel**, que están aceptados como idea pero sin diseñar: «La fila que se apaga» (`haz_fila_braseros`) justo después del cofre de la línea, y «Las raíces que rebrotan» (`muro_fuego_raices`) como cierre de la salida. Su sitio natural es la «Sala de la salida».
3. **Trampas** (`trampa_flechas`, `trampa_dragon` en 2–3 pasillos): el Excel las pide a mano; no están.
4. **Entrada por el oeste desde TerraFina:** TerraFina no está dado de alta en `Niveles.ESCENAS`. La boca sigue enlazada a Monte Sumicio, como el nivel anterior.
5. **Forma:** el algoritmo «recorrido» hace salas rectangulares con tabiques; el aspecto es de mazmorra con paredes de cueva. El arte del piloto de cueva V5 no está aplicado a este nivel: el piloto va con su propio mapa.
6. `geoda_columna`, que el Excel ponía con la savia, sigue pendiente de validar. La savia va en `braseros_premio`.
