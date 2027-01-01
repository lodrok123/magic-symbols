# Generador de mapas: claridad y escala · 3/12/2026

> **HISTÓRICO (27/12/2026).** Documento de su fecha: describe el proyecto como era entonces y puede contradecir lo de hoy. Lo que vale está en `docs/DECISIONES_VIGENTES.md` y en el código. Se conserva porque el código lo cita como origen de sus decisiones.

Pedido de Pablo: mejorar el generador sin perder versatilidad, que sea accesible, con distinciones claras y sin duplicidades, sin listas largas (o filtrables para cuando haya muchos puzles). No tiene que ser rígido: un mapa puede necesitar ajustes menores, y mejor si se hacen desde el propio generador.

Base: inventario de la herramienta tal como quedó el 3/12 (después de las fases 0-4). Solo análisis: no se ha cambiado código.

## Diagnóstico en una frase

La herramienta ya hace casi todo, pero cada fase añadió su propia puerta: hoy hay **ocho caminos para poner un puzle**, **cinco listas distintas del mismo catálogo** (una de 117 elementos sin filtro) y una **leyenda de 59 entradas** siempre a la vista. Además, cuando hay receta, siete controles de la pestaña Mapa dejan de contar sin avisar.

## Los números que importan

| Qué | Hoy |
|---|---|
| Campos visibles en la pestaña Mapa | 39-50 según el algoritmo, más 14 botones de dados |
| Listas del catálogo | pincel (117), «Añadir un puzle» (108), caja de la receta (106), «Otro puzle», «Más…» |
| Caminos para poner un puzle / quitarlo | 8 / 4 (y no hacen exactamente lo mismo) |
| Plantillas con `; dificultad`, `; peso` o `; espejo` | 0 de 106 |
| Plantillas con `; bioma` | 50 de 106 |

El último dato es clave: **ningún filtro escala si las plantillas no traen los datos por los que filtrar.**

## Cinco principios

1. **Seleccionar y luego actuar.** Un solo panel a la derecha, el *inspector*, enseña lo que está seleccionado: nada → el nivel; una sala → la sala; un objeto → ese objeto. Todas las acciones sobre algo están ahí y en su clic derecho (el mismo menú), en ningún sitio más. Así desaparecen las pestañas Enemigos, Cofres y Salidas, que hoy repiten lo que se puede hacer sobre el mapa.

2. **Una sola biblioteca con filtros.** Todo lo que se puede poner (puzles, lugares, enemigos, cofres, salidas) sale de una única biblioteca con buscador y filtros por facetas: tipo, familia, bioma, elementos que pide, validación, dificultad, tamaño. Cada filtro enseña cuántos quedan («Fuego · 23»). Sustituye a las cinco listas del catálogo y a la de enemigos. Con una sala seleccionada se abre ya filtrada por «cabe aquí», y las «tres alternativas» son simplemente los tres primeros de esa vista. Así, con 500 puzles se ven los mismos tres primero y el resto está a dos clics de filtro, no al final de un desplegable.

3. **Cada decisión tiene un dueño, y se ve cuál.** Hay cuatro capas, de menos a más fuerza: *nivel* (parámetros), *receta*, *sala* y *retoque a mano*. El inspector dice de dónde viene cada cosa («automático», «de la receta», «a mano») con un botón «volver a automático». Lo que una capa superior anula se oculta o se apaga con su motivo; nunca queda un control activo que no hace nada (hoy pasa con tesoro, llave, barreras y salidas cuando hay receta).

4. **Un nombre para cada cosa, y solo uno.** Propuesta de vocabulario:
   - **Sala** (en el bosque también, aunque se dibuje como claro).
   - **Puzle** en el mapa, *plantilla* solo dentro del editor de plantillas.
   - **Lugar** para los únicos.
   - **Dado** para volver a tirar, siempre con el mismo icono y su alcance: todo, una etapa o una sala.
   - **Fijar** solo para salas.
   - El candado del plano pasa a llamarse **Forma bloqueada**.
   - **Libre** desaparece: hoy significa tres cosas.

5. **La etiqueta, al pasar el ratón; la leyenda, prescindible.** (Añadido por Pablo, 3/12.) Al pasar el ratón por encima de cualquier cosa del mapa sale junto al cursor una ficha corta:
   - **Qué es:** «Limo de agua», «Puzle: Dos braseros que abren», «Puerta con llave».
   - **De qué sala es.**
   - **Quién lo puso:** automático, receta o a mano.
   - **Lo que la une a otra cosa**, si la hay: «la abre: contador de la sala 4» o «aparece al vencer a: 3 goblins».

   Encima de una sala, la ficha dice su papel, su puzle, si está fijada o vacía y cuántos enemigos tiene. La leyenda deja de estar siempre a la vista: queda detrás de un botón «?» y, al abrirla, enseña solo lo que hay en el mapa, agrupado.

   Los iconos se distinguen por forma según la familia y por color según el elemento. Así siete limos dejan de ser el mismo icono, y desaparecen los choques de color (gólem y placa) y de letra (`g` gólem / camino).

   Hoy ya hay algo parecido, pero escondido: la línea de estado de abajo dice la casilla, el terreno, la sala y el objeto. La propuesta lo lleva al cursor y le añade el origen y las relaciones.

## Ajustes menores desde el generador

El sistema de retoques ya está preparado: se guardan aparte, sobreviven a regenerar y lo que no encaja va a «Retoques sin sitio». Falta extenderlo a lo que hoy obliga a abrir el texto o a hornear:

| Ajuste | Hoy | Propuesta |
|---|---|---|
| Mover una pieza de un puzle o cambiar una de sus claves | editar el texto | inspector de la pieza con sus claves (la tabla de `escenas/puzle.gd` ya dice qué admite cada una), guardado como retoque de esa pieza |
| Quitar un enemigo que puso el generador | no se puede | «Quitar» en el inspector, como retoque |
| Premio del tesoro, de la llave o de un cofre repartido | fijo o sorteado | el mismo selector de premio que ya tienen los cofres añadidos |
| Pintar hierba, camino o losa | no se puede | tres pinceles más, en la misma barra |
| Rótulo o nombre de una sala | texto `id=Título` en un campo | campo «Nombre» en el inspector de la sala |

El atrezo se queda fuera: su sitio es el horneado y Godot.

## Datos de las plantillas, o los filtros no sirven

Tres facetas se pueden **deducir solas** de cada plantilla: tamaño, elementos que pide y familia de piezas (braseros, agua, vagonetas, empuje…). Las otras dos son **decisión tuya** y van en la hoja maestra, como la validación: dificultad y bioma. Se pueden ir rellenando poco a poco. Mientras una plantilla no tenga un dato, cuenta como «sin indicar» y no desaparece de los filtros.

## Orden propuesto

| Paso | Qué | Quita |
|---|---|---|
| 1 | Vocabulario, y controles que la receta anula apagados con su motivo | confusión de nombres y controles que no hacen nada |
| 1b | Ficha al pasar el ratón sobre cualquier cosa del mapa (qué es, sala, quién la puso, con qué se enlaza); leyenda detrás de «?» y solo con lo presente; iconos por familia y elemento | consultar la leyenda; 59 entradas fijas |
| 2 | Biblioteca única con facetas y familia deducida | 5 listas del catálogo y la de enemigos |
| 3 | Inspector de selección con un solo menú contextual | pestañas Enemigos, Cofres y Salidas; 6 de los 8 caminos del puzle |
| 4 | Retoques de pieza, quitar, premio, terreno y nombre de sala | la mayoría de ediciones a mano del texto |
| 5 | Dificultad y bioma en la hoja maestra | facetas vacías |

Los pasos 1, 1b y 2 son los que más se notan y no cambian ningún mapa. El 3 cambia la forma de trabajar: conviene que lo pruebes tras el 2.

## Lo que no haría

- **Asistentes paso a paso.** Quitan versatilidad.
- **Un modo «básico» y otro «avanzado».** Duplicaría la interfaz; los filtros y el inspector ya esconden lo que no toca.
- **Quitar el automático.** Lo que hay que hacer es enseñar quién manda, no elegir entre automático y manual.
