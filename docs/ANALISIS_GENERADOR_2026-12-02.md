# Análisis del generador de mapas · 2/12/2026

Pedido de Pablo: que el generador sea una herramienta útil para crear los mapas, intuitiva, y que el ajuste fino cueste lo mínimo. Este documento describe cómo está hoy, dónde se va el trabajo, cómo lo resuelven otros juegos y herramientas, y qué cambiaría, por orden.

Método: lectura completa de `herramientas/generador_mapas/` (núcleo, interfaz, exportador, catálogo), de los scripts por lotes, de los documentos de niveles y de las entradas del diario. **No se ha ejecutado Godot ni se ha tocado código.** Lo marcado como «probable» sale de leer el código, no de verlo fallar.

## 1. Conclusión en corto

El generador ya genera bien. Lo que cuesta es **todo lo que pasa después de generar**: los retoques se pierden con facilidad, no se puede cambiar una parte sin que se mueva el resto, y los niveles que importan no se hacen desde la herramienta sino desde tablas en código que solo puede tocar un programador.

Los juegos que mezclan salas hechas a mano con generación (Dead Cells, Enter the Gungeon, Spelunky) coinciden en tres ideas que aquí faltan:

1. **El recorrido lo dibuja el diseñador** (un grafo pequeño por nivel) y el generador solo rellena los huecos.
2. **Cada sala se puede fijar o volver a tirar por separado**, sin tocar las demás.
3. **Los retoques a mano sobreviven** a regenerar, porque se anclan a una identidad estable y no a una casilla.

Mi recomendación es empezar por lo barato que ahorra trabajo cada día (fases 0 y 1) y hacer después el recorrido dibujado (fase 2), que es lo que necesita la demo para los lugares únicos.

## 2. Lo que ya está bien

- Cuatro algoritmos de plano (salas, cueva, página, bosque) con unos 60 parámetros, y regeneración inmediata al cambiar cualquiera.
- Vista 2D con leyenda, flechas de activador a puerta y validación en vivo: borde cerrado, un solo inicio, todo alcanzable, cada puerta con quien la abre.
- Cada colocación se deshace sola si rompe el mapa (foto antes, comprobación, vuelta atrás).
- El `.txt` exportado guarda parámetros y retoques, así que un mapa se puede reabrir y regenerar.
- Retoques desde la vista: pintar muro, suelo y agua, arrastrar enemigos, cofres y jarrones, añadir piezas, enlazar activadores.
- «Probar en el juego» con un botón.
- Catálogo de 103 plantillas con estado de validación y filtro «solo aceptados».

No hace falta rehacerlo ni cambiar de herramienta. Hace falta cerrarle las fugas.

## 3. Dónde se va el trabajo

### 3.1 Hay tres fuentes de verdad y la importante no es la herramienta

| Cómo se hace un nivel | Quién puede | Qué pasa con los retoques |
|---|---|---|
| Interfaz del generador | Pablo | Se guardan en el `.txt` |
| Scripts por lotes (`generar_niveles_bosque.gd`, `generar_playtest_puzles.gd`, `generar_niveles_cueva_ruinas.gd`, `generar_ruinas_glifos.gd`, `generar_ruinas_alternativas.gd`) | Programador | Volver a lanzar el script los pisa |
| `.txt` escrito a mano (`CarcelSumicia.txt`, `RuinasTrampas.txt`) | Programador | El generador no los entiende |

De los 33 niveles generados del repo, casi todos salen de los scripts. Solo `Bosque01demo` lleva retoques hechos en la interfaz (9 casillas y un enlace). Es decir: para los niveles de verdad, la herramienta se usa poco.

### 3.2 Los retoques son frágiles

- **«Otra semilla» (F5) borra todos los retoques sin preguntar.**
- Cambiar cualquiera de unos 40 parámetros «de forma» (tamaño, número de salas…) borra puzles puestos a mano, movimientos, añadidos y enlaces. El mensaje solo habla de las casillas pintadas.
- No hay deshacer.
- Un puzle puesto a mano se guarda por **número de sala**, y ese número es el orden de creación: cambia con la semilla.
- Un objeto movido se guarda por **su casilla original**. Si el contenido se recoloca, el movimiento se descarta.
- Editar el `.txt` a mano se pierde en la siguiente exportación (queda solo una copia `_copia_<fecha>`). La escena `.tscn` se reescribe sin copia.

### 3.3 Es todo o nada

`generar` es la única entrada y rehace el mapa entero desde la semilla. Además hay **un solo dado** para todo, usado en fila: plano, reparto de puzles, barreras, campamentos, charcas, enemigos, braseros y jarrones. Consecuencias:

- No se puede conservar el plano y volver a tirar solo los enemigos, o solo una sala.
- Subir «charcas» de 20 a 30 recoloca los enemigos y los jarrones de todo el mapa.
- Añadir una plantilla al catálogo cambia el reparto de puzles de los mapas que ya existen.

Lo que sí está bien resuelto: cambiar parámetros de contenido no cambia el plano, y los recolectables y premios de cofre ya usan dados propios.

### 3.4 No hay recorrido

El generador no tiene un grafo de progresión. Decide por reglas fijas: inicio en la sala más al sur, tesoro en la sala más lejana con una sola puerta, llave en la más lejana sin cruzar esa puerta, jefe en la más grande. No se puede decir «primero el portón, luego dos salas de puzle, luego la cárcel».

Esto choca de frente con la dirección del 2/12 (lugares únicos a mano y salas del generador entre medias, MS-186) y con MS-176 (recorrido fijo según el guion).

### 3.5 Las plantillas son rígidas

- No se giran ni se reflejan: 103 plantillas son 103 salas.
- No declaran por dónde se entra. Por convenio la fila de abajo es la antesala, así que se asume entrada por el sur.
- Se centran solas; no se elige su posición dentro de la sala.
- Los pasillos no se trazan hacia la plantilla: se estampa y después se comprueba que todo siga conectado.
- La herramienta no recarga el catálogo: **tras editar una plantilla hay que cerrar y abrir el generador**.
- Se editan en un editor de texto, contando columnas a ojo.

### 3.6 El bucle de prueba es largo

- «Probar en el juego» abre otro Godot: 10–13 s de carga en los bosques.
- Siempre se empieza en el inicio. Para probar la sala 9 hay que cruzar las ocho anteriores.
- No hay recarga en caliente: cerrar, exportar, relanzar.
- La vista es 2D. Ya ha pasado que no coincida con el juego (17/11: un muro que no se generó; 28/11: masa visual de los muros; 2/12: ruinas que parecían bosque).

### 3.7 Higiene de la herramienta

- No hay lanzador: se abre por línea de comandos.
- El menú «Abrir» mezcla los niveles reales con unos 39 mapas temporales `CatComp75868_P*` y 17 copias `_copia_*`.
- Diez parámetros reales no aparecen en la interfaz (`salas_grandes`, `muros_interiores`, `puzles_combate`, `ancho_puzle`, `recolectables`, `jarrones_zona`, `cofres_variados`, `fuentes_reactivas`, `titulo_nivel`, `tamano`). Solo se usan desde los scripts.
- **Fallo probable al abrir** un mapa que no guarda `ruinas_completas` o `ruinas_interior`: `generador_mapas_ui.gd:2060` lee `_par[k]` para todos los controles y esas dos claves no están en los parámetros de serie. Sin comprobar en ejecución.
- La letra «c» significa a la vez chamán y cofre común en la leyenda.
- Las salas de campamento, jefe y «grande» no tienen color propio en la vista.
- Dos caminos para lo mismo (puzles por pincel o por pestaña; mover enemigos por pincel o por pestaña).

## 4. Cómo lo hacen otros

| Caso | Idea central | Qué nos sirve |
|---|---|---|
| **Dead Cells** | Cada bioma tiene un grafo dibujado a mano (entrada, salas especiales, salas de combate entre medias). Las salas son plantillas con metadatos. Los enemigos se reparten después, en una pasada aparte. | Grafo por nivel + contenido como pasada separada. |
| **Enter the Gungeon** | Entre 4 y 8 «flujos» por piso: grafos de tipos de sala con ramas opcionales. Las salas salen de bolsas. | Unos pocos recorridos escritos dan variedad casi gratis. |
| **Spelunky** | Primero se traza el camino garantizado y después se rellena. Las plantillas llevan casillas con probabilidad. | Camino crítico primero; variación dentro de la plantilla. |
| **Unexplored** (Dormans) | El nivel nace como un grafo con símbolos abstractos («obstáculo», «llave/cerradura») que se concretan tarde. | Separar «qué pasa aquí» de «con qué plantilla». |
| **Diablo 1** | Las piezas fijas se estampan en zonas reservadas que las pasadas siguientes no pueden tocar. | Sitio reservado para los lugares únicos. |
| **Edgar** (Unity, también Godot) | Grafo del nivel editado como nodos; cada nodo puede limitar qué plantillas admite. | El «fijar plantilla por nodo» es la forma más barata de control. |
| **Evolutionary Dungeon Designer** (investigación) | El diseñador bloquea casillas o salas; el generador propone alternativas para lo demás; lo inalcanzable se pinta en rojo. | Candado por sala + «dame alternativas para esta». |
| **PCG de Unreal 5.8** | Los retoques se guardan como diferencias sobre lo generado y se vuelven a aplicar. El problema reconocido: sin identidad estable, al cambiar la semilla quedan huérfanos. | Identidad estable para salas y piezas; avisar de huérfanos. |
| **Houdini** | «Hornear» es de un solo sentido y explícito. | Un estado «cerrada a mano» por sala que no se regenera nunca. |
| **LDtk / Tiled** | El diseñador edita una rejilla de significado (muro, agua); el aspecto se deriva por reglas. | Ya lo hacemos: el `.txt` es esa rejilla. Conviene mantenerlo así. |
| **Refraction 2, metazelda** | Resolubilidad por construcción (niveles de llave) o con un resolvedor por puzle. | Ampliar `; prueba` más allá del agua. |

Fuentes principales: artículo de Sébastien Bénard sobre el diseño de niveles de Dead Cells (deepnight.net), los análisis de Boris the Brave sobre Gungeon, Unexplored y Diablo, la documentación de Edgar y de LDtk, y el artículo de Evolutionary Dungeon Designer (arXiv 1906.05175). No se encontró documentación sobre cómo validan sus niveles Baba Is You o Stephen's Sausage Roll.

## 5. Propuesta, por fases

Cada fase se puede entregar y probar sola. El esfuerzo es una estimación gruesa en sesiones de trabajo.

### Fase 0 · Higiene (1 sesión)

Nada de esto cambia los mapas que ya existen.

1. `abrir_generador.cmd` en la raíz del repo.
2. **Deshacer y rehacer** (Ctrl+Z, Ctrl+Y) para todos los retoques.
3. **Confirmación antes de perder retoques**: F5 y los parámetros de forma preguntan, diciendo cuántos retoques se van a perder.
4. Botón «Recargar catálogo».
5. Menú «Abrir» sin temporales ni copias, y borrar los `CatComp75868_P*`.
6. Arreglar el fallo probable de «Abrir» y la letra «c» repetida.
7. Pestaña «Avanzado» con los diez parámetros ocultos.
8. Color propio para campamento, jefe y sala grande.

### Fase 1 · Que retocar sea barato (2–3 sesiones)

Es donde más trabajo diario se ahorra.

1. **Candado del plano.** Al cerrarlo, la rejilla se guarda tal cual en el `.txt` y deja de recalcularse desde la semilla. A partir de ahí, cambiar contenido no puede mover un muro, y actualizar el código del generador tampoco.
2. **Un dado por etapa**: plano, puzles, barreras, enemigos, decorado. Cada uno con su botón «otra tirada». Subir las charcas ya no recoloca a los goblins.
3. **Volver a tirar una sola sala**: clic derecho en la sala → «otro puzle», «otros enemigos», «dejarla vacía», «fijarla».
4. **Tres estados por sala**, visibles en la vista: libre (el generador decide), fijada (plantilla y tirada congeladas), cerrada a mano (no se toca nunca).
5. **Identidad estable**: las salas se identifican por su posición en el plano congelado, y los retoques por sala + pieza, no por casilla original. Un retoque que deje de encajar no se descarta en silencio: aparece en una lista de «huérfanos» para recolocarlo.
6. **«Jugar desde esta sala»**: clic derecho → lanza el juego con la jugadora en la puerta de esa sala y el kit de runas elegido.
7. Mover puertas, puentes y piezas sueltas de puzle con el pincel «mover» (hoy no se puede).

### Fase 2 · El recorrido lo dibuja Pablo (3–4 sesiones)

Es lo que necesita la demo y resuelve MS-186.

1. **Receta del nivel**: un archivo corto por nivel con el recorrido como lista de nodos y uniones. Tipos de nodo: inicio, lugar único (plantilla concreta), puzle (con filtro: elemento, dificultad, o una plantilla concreta), combate, tesoro, jefe, salida. Las uniones pueden llevar cerradura y decir qué nodo la abre.
2. **Editor de la receta dentro de la herramienta**: nodos arrastrables y líneas entre ellos. El generador coloca las salas respetando ese grafo y rellena lo que no esté fijado.
3. **Lugares únicos como plantillas de tipo «lugar»**: llevan sus líneas `; atrezo` y `; ss`, no se reparten solas, no se repiten y reservan su sitio antes de generar lo demás. Primer caso: la cárcel con dos o tres salas alrededor.
4. **Vista de dependencias**: el mismo grafo coloreado por llaves y cerraduras, con aviso si una llave queda detrás de su propia puerta.
5. Las reglas de hoy (inicio al sur, tesoro lejos) quedan como comportamiento cuando no hay receta, para no romper los mapas existentes.

### Fase 3 · Plantillas que rinden más (2–3 sesiones)

1. **Entradas declaradas** en la plantilla (`; entrada s`, `; entrada o`…), y pasillos trazados hacia ellas.
2. **Espejo este-oeste** automático donde la plantilla lo permita. El giro no lo propongo de serie: con cámara fija y pared sur recortada, una sala girada no se lee igual.
3. Metadatos de reparto: dificultad, peso y «no repetir en este nivel».
4. **«Tres alternativas para esta sala»**: la herramienta enseña tres plantillas que caben y cumplen el filtro; se elige con un clic.
5. Editor de plantilla dentro de la herramienta (la misma vista y los mismos pinceles sobre una sola sala), con «probar esta plantilla» directo.
6. Ampliar el comprobador `; prueba` a más familias que el agua.

### Fase 4 · Una sola fuente de verdad (1–2 sesiones)

1. Los scripts por lotes dejan de llevar tablas en código: leen las recetas y los `.txt`.
2. Botón «Regenerar todos» en la herramienta, con informe de qué cambió y qué retoques quedaron huérfanos.
3. La escena `.tscn` exportada conserva los nodos añadidos a mano o, como mínimo, hace copia antes de reescribir.

## 6. Lo que no haría

- **Pasar a LDtk o Tiled.** Nuestro formato lleva piezas con parámetros, reglas de puzle y enlaces. Habría que escribir exportador e importador y se perdería la validación en vivo. La idea útil de LDtk (editar el significado, derivar el aspecto) ya la tenemos.
- **Adoptar Edgar para Godot.** Necesita .NET o una extensión nativa y no sabe nada de nuestras plantillas de puzle.
- **Reescribir el generador.** Los cuatro algoritmos de plano funcionan. Los cambios propuestos van alrededor.
- **Vista 3D en la herramienta.** Es cara y «Jugar desde esta sala» cubre la misma necesidad.
- **Gramáticas de grafos al estilo Unexplored.** Dormans cuenta unas 5.000 reglas; es otra escala.

## 7. Riesgos

- `generador_mazmorra.gd` tiene casi 5.000 líneas, con `_poblar` de unas 350 y el orden de las etapas explicado solo en comentarios. Separar los dados por etapa (fase 1) obliga a tocar ese orden; conviene hacerlo con `prueba_generador_mapas` en verde antes y después.
- Separar los dados **cambia el contenido de los mapas que ya existen** si se regeneran. El candado del plano y un número de versión en la línea `; generador` evitan sorpresas: los mapas antiguos siguen con el reparto antiguo hasta que se decida pasarlos.
- Las líneas de texto de salida se usan también como base de datos interna (se vuelven a trocear y a parchear). Para mover piezas sueltas de un puzle habría que dejar de hacerlo, al menos para esas piezas.

## 8. Qué decide Pablo

- Por dónde empezar. Recomiendo fases 0 y 1, y después la 2.
- Si el recorrido de un nivel lo quiere dibujar él en la herramienta (fase 2.2) o le basta con dictarlo y que se escriba la receta.
