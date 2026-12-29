---
name: mirar-playtest
description: Cómo analizar una partida que Pablo ha jugado o grabado en Magic Symbols cruzando el vídeo con el registro que escribe el juego, para sacar qué pasó, dónde se atascó y qué tocar. Úsala SIEMPRE que Pablo diga «mira el playtest», «mira el vídeo», «lo he jugado», «he probado el nivel», «acabo de jugar», pase un .mp4 o una grabación de pantalla, cuente lo que le ha pasado jugando («no supe qué hacer», «me mataron», «el haz no llegaba», «iba lento») o pregunte cómo fue una partida; también para opiniones de otra persona que haya probado la demo. No es para lanzar pruebas automáticas.
---

# Mirar un playtest

Hay dos fuentes y cada una calla lo que la otra dice. El vídeo enseña lo que Pablo vio; el registro dice qué hechizo salió, qué lo golpeó y cuánto tardó. En una partida, el vídeo solo decía «va rápido» y el registro enseñó que había lanzado tierra + suelo ocho veces junto a un hueco sin taparlo, porque le faltaba la flecha. No lo comentó.

## 1. Encontrar la partida

```powershell
python tools\playtest.py lista
```

Casi todos los registros son de pruebas automáticas; `lista` enseña solo los de Pablo, con el vídeo que coincide en hora. Elige por el nivel y la hora de los que habla, y di cuál has cogido. `ultima` vale en vez de `<run>` solo si es esa: muchas veces ha jugado otra cosa después. Hay partidas suyas que salen como dudosas; si no está, `--todas`.

Si Pablo ha escrito comentarios, sepáralos en puntos antes de mirar nada: cada uno tiene que acabar con respuesta.

## 2. Leer el registro

```powershell
python tools\playtest.py resumen <run>
```

Da niveles y tiempos, línea de tiempo, hechizos por receta, trazos fallidos, daño por fuente y sitios donde se atasca. Para una ventana concreta, `momento <run> <t>`; para seguir una cosa de principio a fin (la sal, una reja), `eventos <run> --de sal`.

**Comprueba que llevaba lo que dice.** Si habla del haz y el registro solo tiene toques, el comentario va de otra cosa, y eso ya es un hallazgo. «Atasco» es solo tiempo sin logro: en una sala de combate o de práctica puede ser normal. «Dio a algo» es fiable con golpes sueltos; con haces mantenidos o fuego que sigue ardiendo, confírmalo con `momento`.

## 3. Mirar el vídeo

```powershell
python tools\playtest.py hojas <run> --desde 40 --hasta 90 --cada 1
```

`--desde` y `--hasta` son segundos **del vídeo**; con `--reloj registro`, los del registro, que son los que da `resumen`. Cada fotograma lleva los dos relojes, `V` el del vídeo y `T` el del registro; en `resumen` sale en qué `T` empieza cada vídeo, y muchas veces solo cubren un trozo de la partida. Lee las hojas con Read. Primero una pasada gruesa de toda la partida; después, de cerca, los momentos que señalan los comentarios y los atascos del registro. Un vídeo entero a un fotograma por segundo gasta mucho y casi todo es andar.

Si el vídeo no cubre un momento, dilo y no rellenes el hueco. Al final de la grabación suele salir el escritorio o un chat: corta con `--hasta`, y no lo leas ni lo cites.

Un fotograma suelto no enseña ritmo, sonido ni sensación al mando. Si el comentario va de eso, usa los tiempos del registro y di que el resto no lo puedes juzgar.

## 4. Cruzar y buscar la causa

Por cada comentario y cada atasco:

1. **Qué intentó** (registro), **qué vio** (vídeo) y **qué esperaba**.
2. **La causa en el código o el mapa**, comprobada. Hay tres distintas y se arreglan de forma distinta: el juego falla, el juego funciona pero no se entiende, o el diseño no gusta.
3. **¿Está ya hecho o apuntado?** Mira el tablero (`python tools\tablero.py buscar …` y `ver MS-…`, que trae los comentarios), `docs/DECISIONES_VIGENTES.md` y si el cambio entró después de esa partida: `git log --date=format:"%d/%m %H:%M" --format="%h %ad %s" -- <archivos>`. Si ya se rehízo, lo que toca es que lo vuelva a jugar. Si contradice algo que dio por bueno, díselo.

Busca también lo que no ha comentado: hechizos repetidos sin efecto, vueltas por la misma zona, trazos que el libro confunde, daño que no vio venir.

Una partida es una muestra de uno. Pablo conoce las soluciones: que él no se atasque no prueba que se entienda.

## 5. Contarlo

Una tabla corta, de más a menos importante: **qué pasó · minuto · causa · propuesta**. Después, lo que funcionó y no hay que tocar, y lo que no has podido saber. Distingue lo que se ve en los datos de lo que supones.

- No propongas subir la dificultad de las misiones: ya se decidió que no.
- Los fps del registro son solo de los últimos 5 segundos y no enseñan los tirones: si se queja de que va lento, hay que medirlo aparte (skill `probar-godot`, «Rendimiento»).
- Arregla solo lo que Pablo haya pedido. Lo demás, tarjeta en el tablero (skill `cerrar-tarea`).
- Si acepta o rechaza un puzle al jugarlo, se apunta: skill `puzles`, `references/montar.md`.
- Los vídeos y registros son suyos: no se copian al repo ni se mandan fuera.
