---
name: lamina-a-resultado
description: Cómo convertir una lámina de Pablo (concepto, hoja de personaje, storyboard, referencia) en un modelo de Blender, una animación o un VFX que coincida de verdad con el dibujo, iterando con hojas comparadas y un crítico sin contexto. Úsala SIEMPRE que Pablo mande una imagen o lámina para construirla, pida rehacer o crear un modelo, personaje, enemigo, arma, cofre o pieza por script de Blender, o pida otra pasada («no se parece», «no cuadra la silueta», «mira la cara», «itera hasta que sea exacto», «con varios agentes»), aunque no nombre Blender. No es para puzles dibujados, que van al laboratorio de conceptos.
---

# De la lámina al resultado

La lámina es el diseño, no una inspiración. Pablo: «No dejes de iterar hasta que las referencias sean exactas». Lo que más ha costado rondas no ha sido esculpir, sino tres cosas: medir de memoria en vez de mirar el dibujo, juzgar en miniatura y dar por bueno un número. Este método las evita.

Dos hábitos valen en todo momento:

- **Mira antes de corregir.** Una indicación dada de memoria va contra la lámina casi siempre (en el loberno: orejas, patas y cola, tres rondas perdidas). Abre el recorte ampliado, lee los píxeles en la rejilla y corrige con cifras.
- **Mira tus imágenes de una en una y a tamaño grande.** En una hoja de seis viñetas reducida todo parece correcto.

## 1. Entender la lámina (antes de programar nada)

1. Comprueba si ya hay algo hecho: `docs/conceptos/`, `herramientas/blender/`, la memoria y el tablero. Si Pablo pide «otra pasada», continúa esa cadena con sus herramientas; no la pases al taller común.
2. Decide qué sale de ella: modelo → `references/modelo.md`; animación, storyboard o VFX → `references/movimiento.md`. Muchas láminas piden los dos.
3. Crea la carpeta de trabajo:

```powershell
python herramientas\blender\comun\nuevo.py <tema> <ruta de la lámina>
```

4. En `docs/conceptos/<tema>/ficha.json`, una vista por viñeta (caja en píxeles, cámara y escala). Saca los recortes y ábrelos:

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File herramientas\blender\comun\lanzar.ps1 herramientas\blender\comun\recortes.py -Argumentos "<tema>"
```

   Para ver un detalle pequeño: `-Argumentos "<tema> --caja x0,y0,x1,y1 --zoom 9"`.

   Antes de poner `elevacion: 0`, mira hacia dónde se arquean los aros, bordes y bocas: si se curvan hacia arriba, el objeto está dibujado desde abajo (la daga de ensayo, unos 14°). Acertar la cámara evita torcer piezas para que encajen.
5. Rellena en `PLAN.md` **qué manda cuando la lámina se contradice**. Pasa siempre: la cara de frente está girada, el cuerpo mide distinto en cada postura, el cierre cambia entre viñetas. Escríbelo antes de esculpir, o cada agente resolverá la contradicción a su manera. Suelen mandar las vistas rectas (lado, frente, planta) para las medidas y la vista grande para el carácter.

Pregunta a Pablo solo lo que el dibujo no dice y cambia el juego (dónde sale, a quién sustituye, qué hace). Las medidas y los colores se sacan de la lámina.

## 2. Iterar por capas, de lo que más se nota a lo que menos

| Capa | Se cierra cuando |
|---|---|
| 1. Silueta y proporción, en gris | El contorno rojo de la lámina cae sobre el modelo en todas las vistas, y el reparto de masas es el del dibujo |
| 2. Cara, o el rasgo que lo identifica | Ojos, boca y contorno de la cara coinciden ampliados, no solo de lejos |
| 3. Formas medianas y número de piezas | Hay las mismas correas, dientes, mechones y remaches, y en su sitio |
| 4. Color y material | Los tonos salen de la lámina, el relieve está en la malla o en las normales, y no hay brillos pintados |
| 5. En el juego | Se reconoce a tamaño real de pantalla, en un nivel de verdad |

No pases de capa con la anterior abierta: pintar sobre una silueta mala obliga a pintar dos veces. La cara va la segunda porque es lo que Pablo ha devuelto más veces.

Cada ronda termina con su hoja comparada:

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File herramientas\blender\comun\lanzar.ps1 herramientas\blender\comun\hoja.py -Argumentos "<tema> <archivo .blend o .glb> --salida r1"
```

O esculpir y sacar la hoja en una sola orden: `comun\ronda.ps1 <parte.py> <tema> -Salida r3` (`-Borrador`, `-Vistas a,b` y `-Libre`, que añade cuatro ángulos que la lámina no enseña: ahí se ven los huecos).

Da la fila [lámina | modelo | contorno] por vista y las diferencias de caja y color. Para juzgar abre las filas sueltas, `output/<tema>/hojas/r1_<vista>.png`, que salen más grandes; la hoja entera es para enseñar. El color se compara por zonas (las que tenga `colores` en la ficha), no con el número único. Los números sirven para saber hacia dónde mover, no para aprobar: una postura equivocada dio 0,90 de parecido de silueta. Apunta la ronda en `PLAN.md` en una línea: qué estaba mal, qué se cambió, qué queda.

**Al cerrar las capas 1 y 2, enséñale la hoja a Pablo** (SendUserFile) y sigue trabajando. Es el momento barato para que corrija: después ya hay textura y esqueleto encima.

## 3. El crítico sin contexto

Quien ha esculpido deja de ver los fallos. Antes de cerrar la capa 3 y otra vez con el resultado dentro del juego, lanza el agente `critico-lamina` dándole **solo** las rutas de la lámina, de los recortes y de las capturas, y qué no cuenta (por ejemplo, «está en postura neutra»). No le cuentes el proceso, ni lo que costó, ni qué sospechas: contestaría lo que esperas.

Contrasta cada punto suyo con el recorte antes de obedecer. Entre pasadas pide cosas opuestas (patas más gruesas y luego más finas); si se contradice, manda la lámina medida y ese punto se cierra.

## 4. Cuándo se para

Se para cuando no quedan diferencias graves y una ronda entera ya no mejora ninguna vista. Si dos rondas seguidas no arreglan lo mismo, no repitas la tercera: cambia de método (otra forma de construir la pieza, otra vista que mande) o apúntalo como límite.

«Se parece bastante» no es cerrar. Lo que quede distinto va en `PLAN.md` y en el resumen a Pablo, **con nombre y causa**: contradicción de la lámina, límite del esqueleto con su medida, o regla del juego (fuego rojo-naranja, transparencias). Una diferencia que él descubre solo cuesta más que tres dichas.

## 5. Repartir el trabajo

- **Una pieza u objeto pequeño:** una sola mano (tú o un `escultor-lamina`, que hace también ficha y plan). El crítico y enseñarle la hoja a Pablo son siempre cosa de la sesión principal.
- **Un personaje:** de dos a cuatro escultores a la vez (agente `escultor-lamina`), cada uno con su parte y su archivo; tú diriges, montas y corriges. El reparto y el contrato de medidas están en `references/modelo.md`.
- Taller, horneado, esqueleto e integración en Godot son programación: `model: "sonnet"`. Esculpir y criticar son mirar: sin fijar modelo (heredan el tuyo).
- Los agentes `escultor-lamina` y `critico-lamina` están en `.claude/agents/`. Si no te salen en la lista, usa `general-purpose` y pega el cuerpo de ese archivo en el encargo.

## 6. Entregar

Hoja final en `docs/conceptos/<tema>/comparada.png`, `PLAN.md` al día, y la skill `cerrar-tarea`. En el resumen: la hoja, las diferencias que quedan, dónde verlo en el juego con un comando de una línea, y «sin jugar» si no se ha jugado.
