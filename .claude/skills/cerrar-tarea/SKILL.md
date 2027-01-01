---
name: cerrar-tarea
description: Pasos para cerrar un trabajo en Magic Symbols - diario, decisiones, commit solo de lo propio, tarjeta del tablero y comando para verlo. Úsala SIEMPRE al terminar una tarea que haya cambiado archivos del repo, antes del resumen final; también cuando Pablo diga «commit», «push», «súbelo», «ciérralo», «apúntalo», «guarda todo», decida algo que haya que anotar, o pida crear, mover o mirar tarjetas del tablero. No hace falta para una pregunta sin cambios.
---

# Cerrar una tarea

Una tarea está cerrada cuando otra sesión puede seguir sin esta conversación y Pablo sabe qué mirar y cómo. Sigue el orden: el diario y las decisiones van dentro del commit.

## 1. Comprobado

Las pruebas de lo que has tocado están pasadas (skill `probar-godot`), con `prueba_compila` si has cambiado algún `.gd`. Se pasan sobre la copia de trabajo, que puede llevar cambios a medias de otra sesión en los mismos archivos: si es así, dilo. Si algo queda sin comprobar, se dice; no se da por bueno.

## 2. Diario

Escribe la entrada en un archivo del scratchpad (`entrada.md`, UTF-8); el paso 4 la añade al **final** de `docs/DIARIO.md` y la mete en el commit. Al diario solo se añade: ya se perdieron 34 entradas por reescribirlo.

```markdown
## 28/12/2026 · Título de lo hecho

Pablo: «sus palabras exactas, si pidió o decidió algo».

- **Qué cambia:** …
- **Por qué así:** … y qué se descartó.
- **Pruebas:** 0 fallos en `prueba_x`. Ajenos: `prueba_y` da 1 (`archivo.gd`).
- **SIN JUGAR.** Se ve en `tools\probar_x.cmd`. Lo flojo: …
```

Corto: lo que otra sesión no podría deducir del código.

## 3. Decisiones

Solo si **Pablo** ha decidido algo; una propuesta tuya no es una decisión. Cambia el punto en `docs/DECISIONES_VIGENTES.md` con la fecha y su frase. Si sustituye a otra decisión, pasa la antigua a «Ya no vale», al final del documento.

Un documento nuevo se llama `docs/NOMBRE_AAAA-MM-DD.md` y se enlaza desde `docs/LEEME.md`.

## 4. Commit

Uno por tarea y solo con lo tuyo. Todas las sesiones comparten el mismo índice de git, así que un `git add` + `git commit` normal puede llevarse lo de otra, o ella lo tuyo. `tools\commit_mio.py` lo evita: monta el commit aparte y, si otra sesión se adelanta, repite sobre su commit en vez de deshacerlo.

1. Mira qué hay tuyo: `git status --short` y `git diff -- <tus archivos>`. Fíjate en si el diff trae algo que no has hecho tú.
2. Escribe el mensaje en un archivo del scratchpad: en español, qué cambia y «sin jugar» si toca, con las líneas de atribución de la sesión.
3. Primero con `--ensayo`, que enseña lo que entraría. Si es lo tuyo y nada más, repite sin él:

```powershell
python tools\commit_mio.py --mensaje "<scratchpad>\msg.txt" --archivo ruta\nueva.gd --archivo ruta\cambiada.gd --al-final docs/DIARIO.md "<scratchpad>\entrada.md" --ensayo
```

- `--archivo` mete el archivo entero: úsalo si todos sus cambios son tuyos.
- `--al-final` añade un texto a un documento y deja fuera los cambios ajenos que tenga. Es lo normal para el diario.
- `--parche` es para un archivo con cambios tuyos y ajenos mezclados: lee antes [references/commit-parcial.md](references/commit-parcial.md).

**Push: solo si Pablo lo pide.** Si lo rechaza porque la rama ha divergido, no fuerces ni fusiones en esta copia: lee [references/subir.md](references/subir.md).

## 5. Tablero

Usa `python tools\tablero.py` (con `-h` salen las órdenes); no edites `tablero.json` a mano. Antes de crear, busca si ya hay tarjeta: `buscar <texto>`. Si sale como «MS-?», `numerar` le pone número. Un texto con comillas dobles llega roto desde PowerShell: usa «» o `--nota-archivo`.

| Qué tienes | A dónde va |
|---|---|
| Algo que Pablo tiene que **jugar** | «Para probar (playtest)» |
| Algo que Pablo tiene que **mirar** (capturas, documento, propuesta) | «Para revisar» |
| Un retoque de algo ya entregado que Pablo aún no ha visto | A su misma tarjeta: `comentar`, y `mover` con `--mirar` nuevo si cambia lo que tiene que mirar. No crees otra |
| Pendiente, o sin comprobar | «Por hacer» |
| Una duda para Pablo | «Decide Pablo», con las opciones y tu recomendación |
| Una idea que no se hace ahora | «Ideas y aparcado» |
| Solo técnico (commit, prueba arreglada, optimización medida) | A ninguna: no le des a revisar lo que no necesita verle los ojos |

Una entrega lleva siempre el formato corto que pidió Pablo (11/12/2026), porque es lo único que lee para cribar:

```powershell
python tools\tablero.py mover 1059 --lista "Para probar" --mirar "¿La suelta a tiempo?" --mirar "¿Se entiende el rojo?" --ver "tools\probar_tapadera.cmd" --decide "¿Se queda así?"
```

- `--mirar`: como mucho tres puntos de una línea, sobre lo que se juzga con los ojos.
- `--ver`: un solo comando o ruta. Si hacen falta más pasos, prepara un `tools\probar_*.cmd`.
- `--decide`: una pregunta de sí o no.

A «Hecho» solo pasa Pablo las cosas. La excepción es una versión que la tuya sustituye: `mover <n> --superada-por <m>`.

Cuando Pablo responde a una duda, se anota en el diario citando el MS-n, después se borra la tarjeta (`borrar`) y, si da trabajo, se crea otra en «Por hacer».

Si `tablero\` no existe en esta máquina, dilo y no lo crees. Si Pablo lo tiene abierto, que pulse «Recargar».

## 6. Resumen a Pablo

Su queja más repetida es «no aprecio cambios». El mensaje final lleva:

- **Qué ha cambiado**, en lenguaje de juego, y si falta algo de lo que pidió.
- **Cómo verlo**: el comando completo en un bloque `powershell` de una línea, con la ruta de **este** PC, y qué tecla pulsar o en qué fijarse. Comprueba antes que el archivo existe.
- **Qué está sin jugar** o quedó flojo.
- El MS-n de las tarjetas y de las dudas.

```powershell
& "C:\Users\pablo\Documents\magic-symbols\tools\probar_tapadera.cmd"
```
