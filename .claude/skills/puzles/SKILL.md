---
name: puzles
description: Cómo idear, revisar y montar puzles, salas, acertijos, mecanismos y trampas de Magic Symbols con el criterio de Pablo y pasarlos por el laboratorio de conceptos antes de construirlos. Úsala SIEMPRE que Pablo pida puzles o salas nuevas, ideas para practicar un glifo o un elemento, cambiar o arreglar un puzle, revisar si uno se entiende o tiene varias soluciones, o mande láminas de puzles dibujados; también antes de tocar plantillas del catálogo, reactivos, placas, rejas, braseros o puzles de agua, y cuando diga «aceptado», «a cambiar» o «ya lo he revisado» sobre una tanda. No es para el aspecto de un modelo suelto.
---

# Puzles

Pablo ha rechazado o mandado cambiar más puzles de los que ha aceptado, casi siempre por lo mismo: no se entiende a simple vista, lo resuelve todo la flecha, o el objeto no se comporta como en el mundo. Montar cuesta mucho más que dibujar, así que primero se decide sobre un esquema.

## Antes de idear

1. `docs/DECISIONES_VIGENTES.md`, apartados 2 (hechizos), 3 (el nivel que toque) y 4 (puzles). Ahí está lo que manda hoy, con la lista de los que quedaron **fuera de la ruta**.
2. Qué se tiene en ese punto de la ruta. Los glifos y los huecos por página cambian; no los cites de memoria:

   ```powershell
   python tools\tanda_puzles.py etapas
   ```

3. Lo que ya se ha propuesto y qué dijo Pablo: `python tools\tanda_puzles.py parecidos buscar farol` (por glifo, objeto o palabra). Un puzle parecido a uno rechazado sale rechazado, y hay muchos pendientes que quizá ya sean lo que pide.
4. **Cómo se comporta cada forma y cada objeto hoy**: `references/fichas.md`. Se han caído ideas enteras por suponer que Buscar rodea una esquina.
5. Los huecos reales del nivel: el mapa que nombra `etapas`, en `mundo/datos_nivel/mapas/`. Un puzle se diseña para un sitio, no en el aire.

## Qué hace bueno a un puzle

- **Tres soluciones de verdad distintas**, hechas con lo que se tiene allí. Cambiar el número de glifos no es otra solución. Que aparezca una que no habías pensado es un acierto; solo se tapa si salta la progresión o deja sin salida.
- **Ninguna forma manda.** Si sale repitiendo el mismo tiro sin pensar, no hay puzle; un solo hechizo que hay que diseñar o soltar en su momento sí lo es. Buscar y Rebote viajan con Flecha: ahí «no solo flecha» quiere decir que la flecha recta no baste. Se arregla cambiando el punto de contacto por uno que pida contacto ancho o sostenido (cera, leña mojada, cubo; mira en las fichas qué los cambia hoy) o con algo físico que se vea (muro bajo, ventana, agua). Nunca con «solo acepta X». Ojo: al quitar la flecha, el haz pasa a dominar.
- **Se entiende mirando.** Lo que se empuja es redondo y encaja en un hueco redondo; lo que pesa cuelga de un marco; el agua es agua. Nada de rótulos, placas de color ni piezas que hagan surgir un puente de la nada.
- **El hechizo no habla con el puzle.** Cambia el mundo (arde, moja, pesa) y el puzle lee ese estado (`docs/PRINCIPIOS_PUZLES_2026-12-16.md`, R1 a R5).
- **Fallar enseña algo.** Escribe qué ve quien falla y qué deduce.
- **Actitud activa.** Pablo rechaza esperar a que un enemigo haga algo como única vía, y que el puzle le quite la recompensa.
- **No se repite.** Una idea que ya está cinco salas antes no entra, aunque sea buena; si se retoma, con un giro. La riqueza crece con la ruta: la cueva puede ser sencilla.
- **Agua:** pide cantidad, ancho, tiempo o sitio. La pila la abre cualquier hechizo de agua.
- **Señales:** surco solo para el agua, cuerda solo para el peso, el fuego sin línea.

Una debilidad o un elemento solo cuenta si hay entre qué elegir.

## La tanda

Los que pida Pablo; si no dice cuántos, de tres a cinco, que se revisan de una sentada. En cada uno, una idea.

1. `python tools\tanda_puzles.py nueva <tanda> "<título>"` y rellena `docs/conceptos/<tanda>/tanda.json` (el formato, en la cabecera del `.py`).
2. **Mide en el motor lo que afirmes.** «Un fuego de Suelo enciende un brasero» era falso. Lo que no exista va en `falta`, no se da por hecho; una regla aprobada en DECISIONES puede estar sin montar. Para medir una idea sin meterla en el juego: `references/montar.md`, apartado 3. Busca las piezas en `objetos/` y en el catálogo `herramientas/generador_mapas/catalogo/`.
3. `python tools\tanda_puzles.py comprobar <tanda>`: caza glifos que aún no se tienen, soluciones que son la misma y formas que dominan. Un aviso puede ser aceptable; di por qué. «0 errores» no quiere decir que el puzle cumpla el encargo: no sabe de alcances ni de atajos. Si hacen falta dos hechizos, van como `pasos` de una solución.
4. `python tools\tanda_puzles.py generar <tanda>` y **mira cada lámina** con Read antes de enseñarla.
5. Tu recomendación va en `analisis`, con el riesgo dicho claro. Recomendar aceptarlo todo no le sirve.
6. Dale a Pablo la orden de una línea, `tools\revisar_conceptos_<tanda>.cmd`, y para: **no se monta nada hasta que exista su `revision.json`**.

Si las láminas las manda Pablo ya dibujadas, no se redibujan: se recorta una fila por puzle con `herramientas/recortar_laminas_conceptos.py` y tú pones el análisis.

## Después de su revisión

Lee `revision.json`. Se monta lo aceptado, y lo «a cambiar» con su comentario aplicado; lo rechazado, no. El montaje, el estado en la hoja maestra y las comprobaciones están en `references/montar.md`.

## Lo que no se toca

- ᛉ ᚦ ᛃ ᚨ ᚱ no se consiguen porque les falta su mazmorra: no es un fallo que arreglar.
- Un puzle resuelto deja la puerta abierta para siempre.
- Llenar algo a mano es una solución, no una trampa.
- Los reactivos se revisan jugando (`tools\probar_muestrario_reactivos.cmd`), no con fotos.

## Contarlo

Por cada puzle: la idea en una frase, las soluciones, qué falta por construir y tu recomendación. Separa lo medido de lo supuesto, y di «sin jugar» mientras Pablo no lo haya jugado.
