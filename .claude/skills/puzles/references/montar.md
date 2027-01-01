# Montar y comprobar un puzle aceptado

Contenido: 1 Dónde se monta · 2 La plantilla · 3 Que tenga solución · 4 Que se vea y se entienda · 5 Que Pablo lo juegue · 6 Apuntar lo que decide · 7 Las herramientas y el ordenador

## 1. Dónde se monta

- **Repetible** (vale en varios niveles): plantilla `.txt` en `herramientas/generador_mapas/catalogo/`.
- **De un sitio concreto o con piezas nuevas:** sala de prueba propia fuera de la ruta, como `PtCebo` (escena, guion, mapa, prueba y `.cmd`). Al mapa de verdad pasa cuando Pablo la haya jugado.

La plantilla o el mapa se editan a mano. No regeneres un nivel de la ruta para meter un puzle: tienen retoques hechos a mano.

## 2. La plantilla

El formato está en la cabecera de `herramientas/generador_mapas/catalogo_puzles.gd`. Copia la más parecida; la que hay que imitar es `gotera_brasero.txt`: tres maneras de resolverlo y una sola idea. Deja `; validacion pendiente`, y escribe en comentarios por qué funciona.

La lógica se ve en el mundo: si dos cosas están unidas, algo las une a la vista (cauce, cuerda, reja). Una pieza nueva del entorno entra con el grupo `quimica3d` y `recibir_fuego`, para que conteste a cualquier hechizo y no solo al de este puzle.

## 3. Que tenga solución

Todo con el lanzador de la skill `probar-godot`, y por este orden:

1. `comprobar_plantillas`: está bien escrita y se llega a cada pieza. No demuestra que se resuelva. El lanzador dice «SIN RESULTADO» porque no acaba en `FALLOS`: lee `output/comprobacion_plantillas.md` y busca tu plantilla (el 28/12 había 4 errores de otras).
2. Líneas `; prueba solucion A:`, `B:`… y al menos un `; prueba nada:` con `nunca`, que demuestra que no se abre solo. Las juega `comprobar_puzles_agua` (sirve para todos, no solo de agua; el formato, en su cabecera) con `-Extra "<plantilla>"`.
3. **Añade `cruza` hasta el premio.** Que la reja se abra no prueba que se llegue.
4. `matriz_dominio_puzles` con `-Extra "<plantilla> +etapa=cueva|b1|b2|b3|ruinas1"`: ¿sale con un solo hechizo repetido? Prueba cientos de recetas y se corta por tiempo: empieza con `+recetas=fuego+flecha;fuego+linea_x;fuego+linea_z`. No mira empujar, llevar ni el haz mantenido (`+sostenido`). Lo que salga «sin probar» no es un no. El BIEN del lanzador solo dice que terminó: el resultado está en `output/matriz_dominio/resumen_<etapa>.md`. Que salga con una receta no condena al puzle si hay que lanzarla a cosas distintas y pensar el orden (así pasa en `gotera_brasero`: la flecha quema la cuerda y luego enciende); lo malo es repetir el mismo tiro.

**Medir antes de que Pablo acepte:** escribe la plantilla en una carpeta temporal y añade `+catalogo=<carpeta absoluta>` en `-Extra`, en los pasos 2 y 4. Se lee esa carpeta en vez del catálogo, así que no entra en el juego. Una plantilla por orden y en segundo plano: cada una tarda de uno a varios minutos.

Si aparece una solución que no habías escrito, es un acierto salvo que salte la progresión.

## 4. Que se vea y se entienda

- Captura con la cámara del juego, no de cerca. `captura_mecanismos` para mecanismos sueltos.
- De noche hace falta una luz al lado de la pieza, y quitar la hierba de su casilla.
- La pieza contesta aunque el golpe no sirva, y enseña el avance antes de ceder.
- Para obligar a un recorrido, muro de ruina recto (`; muros_ruina x0 y0 x1 y1`).
- La sala entera debe verse al entrar.

## 5. Que Pablo lo juegue

Dale una orden de una línea que lo abra suelto, y di qué mirar. Los niveles `PruebaPt*` los hace `herramientas/generar_playtest_puzles.gd` (`-- solo=<grupo>`), con el inventario en `docs/PLAYTEST_PUZLES.md`. En ellos, Intro abre el panel Aceptado / A cambiar / Rechazado.

## 6. Apuntar lo que decide

Manda la hoja maestra `docs/BD_INTERACTUABLES.xlsx`, pestaña Puzzles, fila `cat_<id>`; el `.txt` la copia.

- Lo dijo en el laboratorio o con Intro: `python tools/validacion_puzles.py importar`.
- Lo dijo en el chat: su decisión en `decision_pablo` o `nota_pablo`, y `python tools/validacion_puzles.py sincronizar`.
- Una plantilla nueva puede no tener fila: sin `cat_<id>` no hay dónde apuntar. `alta` la crea, pero repasa todas las filas.
- `sincronizar` entero repasa todo el catálogo y puede pisar plantillas cuyo estado no está en la hoja. Para una sola: `validacion_puzles.sincronizar(solo={"<id>"})` desde Python.
- **No cambies solo el `.txt`**: el siguiente `sincronizar` lo devuelve a lo que diga la hoja.
- Si acepta con una condición, va escrita con sus palabras.

Solo lo aceptado entra en un nivel de la ruta.

## 7. Las herramientas y el ordenador

En el portátil está openpyxl desde el 31/12/2026, así que `validacion_puzles.py` corre. Falta Pillow: no corren `recortar_laminas_conceptos.py` ni las `tanda_conceptos_*.py` que dibujan. Para dibujar tandas, `tools\tanda_puzles.py`, que no los necesita; para recortar láminas, `herramientas/blender/comun/recortes.py`.
