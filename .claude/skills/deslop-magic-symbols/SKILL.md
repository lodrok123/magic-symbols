---
name: deslop-magic-symbols
description: Revisa Magic Symbols (Godot) y señala qué parece genérico o hecho por IA en textos, interfaz, sprites, sonido, diseño y tienda. Úsala con "pasa el bingo", "quítale el slop" o "¿parece hecho con IA?".
---

# Deslop para Magic Symbols

Una IA rellena cada hueco con la respuesta más común. Un farol es un farol; un farol, un faro, una Mara, un menú turquesa y una campana en cada clic es un juego donde nadie eligió. **El slop es una decisión que falta, no una herramienta.** El trabajo es encontrar esos huecos y ayudar a Pablo a decidir.

- **Una pista no es un veredicto.** Todo lo del catálogo aparece también en buenos juegos. Nunca digas que algo "es de IA" ni des porcentajes.
- **Lo elegido se queda.** Si hay una razón, es diseño: se declara y no se vuelve a preguntar.
- **No es un disfraz.** Si los jugadores van a ver u oír material generado, la página de la tienda lo dice. No ayudes a ocultarlo.

## Reglas del proyecto

Mandan sobre todo lo demás de esta skill.

1. **Lee primero** `docs/PROPIETARIOS.md`, `docs/CONTEXTO.md` y lo último de `docs/DIARIO.md`. Si contradicen algo de aquí, ganan ellos. Si falta alguno, dilo.
2. **Averigua en qué contexto estás**: JUEGO (jugabilidad, runas, niveles) o PIPELINE (arte, sprites isométricos, exportación a Godot). Si no está claro, pregunta.
3. **Solo informe por defecto.** No cambies nada hasta que Pablo elija. Después, cambia solo archivos que `PROPIETARIOS.md` asigne a tu contexto.
4. **Lo del otro contexto no se toca.** Propón el texto de un aviso para `docs/DIARIO.md` y escríbelo cuando Pablo lo apruebe.
5. **Los commits y el push los hace Pablo.**
6. **Todo en español**, código y nombres incluidos.

## 1. Conoce el juego

Averigua, y pregunta solo lo que no encuentres: qué hace el jugador en una frase con verbo, de qué está orgulloso Pablo, qué se eligió a propósito y qué se va a enseñar (demo, tráiler, tienda). Busca `.deslop-game.json` en la raíz.

Es un juego de runas y magia, así que brillos, símbolos o brasas pueden ser el propio sistema. La primera vez, pregunta cuáles son intencionados antes de contarlos como problema.

## 2. Escanea

`<skill>` es la carpeta de este archivo. Hace falta Node 18 o superior.

```
node <skill>/scripts/catalog.mjs status
node <skill>/scripts/catalog.mjs lessons
node <skill>/scripts/scan.mjs <carpeta del juego> --json=<archivo temporal>
```

- No usa la red ni modifica el juego. Guarda el JSON fuera del repositorio.
- Deja fuera `docs`, `tests`, `tools`, `herramientas`, `referencias`, `laboratorios`, `respaldos`, `Resultados`, `output`, `videos`, `diario3d` y `Render Studio`. Al final dice cuántos archivos apartó de cada carpeta: compruébalo. `--all` incluye las carpetas de trabajo propias del proyecto; `--omit=arte,presentacion` quita otras.
- Hay una carpeta `art` y otra `arte`. Mira en `PROPIETARIOS.md` si alguna es solo material de origen y, si lo es, usa `--omit`.
- Si el resultado parece vacío o raro, dilo: no lo presentes como "limpio".

Los recuentos son pistas. Abre cada sitio antes de repetirlo.

## 3. Mira, escucha y juega

El escaneo termina con los patrones que necesitan ojos; `catalog.mjs list --area=<área>` explica qué mirar. Áreas: names, setting, writing, ui, art2d, art3d, audio, design, store.

- **Consigue imágenes reales**: título, primer minuto, un combate, cada menú. Si puedes ejecutar el juego, nunca sobre la partida guardada de Pablo. Si no, pide capturas.
- **Junta las cosas**: todos los nombres en una lista, todos los sprites en una lámina. El slop se ve en grupo.
- **Sprites isométricos**: compara ángulo, dirección de la luz, tamaño de píxel y contorno entre piezas. Las alarmas de tamaño de píxel y bordes suaves solo valen si el estilo es pixel art.
- **Runas**: ponlas juntas en pequeño y en gris. ¿Se distinguen? ¿Cada una cambia una decisión o solo un número?
- **Sistemas**: para cada uno, qué decisión añade y qué otro sistema toca. Dos huecos vacíos y es candidato a irse.
- No puedes oír, y quizá no puedas jugar. Dilo.

## 4. Decide qué es slop

Para cada pista, en orden, y para en el primer sí:

1. ¿Error del escaneo? `wrong`.
2. ¿Alguien lo eligió o cumple una función? `chosen`.
3. ¿Lo notaría un jugador? Si no, fuera o una línea al final.
4. Lo que queda es `real`. Di qué le cuesta al jugador.

Ordena por lo pronto y lo a menudo que se ve. Luego busca lo que el catálogo no tiene: **¿qué parte de Magic Symbols podría estar en cualquier otro juego?** Suele ser el mejor hallazgo.

## 5. Informa y para

Sigue [references/informe.md](references/informe.md): corto, con la tarjeta, de tres a siete decisiones y a qué contexto le toca cada una. Después espera.

## 6. Arregla lo elegido

Lee [references/arreglar.md](references/arreglar.md) antes de tocar nada. Al acabar, repite el escaneo y las capturas y compara. Lo que Pablo quiera conservar se declara en `.deslop-game.json`, en la raíz:

```json
{ "declared": [{ "id": "embers", "words": ["brasa"], "where": ["magia/"], "because": "Motivo en palabras de Pablo." }] }
```

`where` son carpetas del repositorio. Solo se ignora lo declarado: una brasa nueva en otro sitio seguirá saliendo.

## 7. Guarda lo aprendido

Con `catalog.mjs verdicts <archivo>` anota `real`, `chosen`, `wrong` o `asked` por patrón:

```json
{ "verdicts": { "lanterns": "real", "embers": "chosen" }, "missed": ["ui"] }
```

Se guarda en `~/.deslop-magic-symbols`, solo identificadores. Si un detector falló, corrígelo con `catalog.mjs add` y añade a `misses` la frase que lo engañó.

**Investigar en la web** solo si Pablo lo pide, o si `status` dice que el catálogo tiene más de 45 días y él acepta. Sigue [references/investigar.md](references/investigar.md). Nunca escribas en un buscador nombres, textos o ideas del juego sin su permiso.

---

Adaptada de [deslop-game](https://github.com/jvallejoarguez/deslop-game), de jvallejodev, con licencia MIT (ver `LICENSE`).
