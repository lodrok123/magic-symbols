# Magic Symbols: reglas fijas

Juego 3D de puzles y magia dibujada, en Godot 4.7. Lo hace Pablo. Todo en español: código, comentarios, commits y documentos.

Esta página se carga en todas las sesiones, así que solo lleva lo que vale siempre. Lo que cambia (ruta, balance, decisiones) está en los documentos de abajo; no lo copies aquí.

## Máquina

- **Usa PowerShell, no Bash**: Bash falla aquí a ratos con errores de fork.
- Para cambiar texto, las herramientas Edit y Write. `Get-Content | Set-Content` sin UTF-8 rompe los acentos.
- El repo es la carpeta de la sesión. En notas y documentos antiguos, `E:\magic-symbols` es el sobremesa: en el portátil es `C:\Users\pablo\Documents\magic-symbols`.
- `tablero/`, la memoria de Claude, los packs de `arte/` y `audio/sn_*` no van en git: cada PC tiene los suyos.

## Varias sesiones trabajan a la vez en esta misma copia

- Los cambios sin commit que no son tuyos son de otra sesión: no los toques, no los confirmes y no los deshagas. Nada de `git add -A`, `stash`, `checkout` ni `reset` sobre archivos ajenos.
- Lee del disco justo antes de editar y haz cambios parciales; nunca reescribas un archivo entero desde una copia de la conversación.
- Un Godot abierto puede ser de Pablo o de otra sesión: cierra solo los que hayas lanzado tú.
- No abras ramas nuevas sin necesidad: Pablo quiere dos o tres activas como mucho.

## Antes de proponer o preguntar

| Si vas a tocar… | Lee |
|---|---|
| Cualquier cosa de diseño | `docs/DECISIONES_VIGENTES.md` (por secciones; manda sobre los documentos antiguos) |
| Niveles o progresión | `docs/RUTA_DEMO.md` |
| Puzles | `docs/PRINCIPIOS_PUZLES_2026-12-16.md` |
| Código que no conoces | `ARQUITECTURA.md` y la cabecera del archivo |
| La build de la demo | `docs/PROCESO_DEMO.md` |

- Mira si Pablo ha dejado comentarios en el tablero sobre lo tuyo: `python tools\tablero.py novedades`.
- Lo que Pablo ya ha decidido no se vuelve a preguntar.
- Los puzles nuevos los valida Pablo en `laboratorios/LabRevisionConceptos.tscn` antes de montarse. Se monta solo lo aceptado.
- `docs/DIARIO.md` pesa más de 5 MB: busca en él o lee el final, nunca entero.

## Cómo se trabaja

- **Análisis, diseño, criterio visual y revisión: Opus. Escribir código: un subagente con `model: "sonnet"`**, con un encargo completo (archivos, qué es «hecho», qué prueba tiene que pasar). Un cambio de pocas líneas se hace directamente.
- Los subagentes no ven la conversación: pon en el encargo las reglas de esta página que les afecten.
- Mide antes de afirmar, y cambia solo lo pedido.
- Las pruebas no se aflojan para que pasen, y lo que no se ha jugado se dice: «sin jugar».
- Un sistema del que salgan las combinaciones, antes que una regla escrita para cada caso.
- **Un commit por tarea al terminarla**, solo con tus archivos. **Push, solo si Pablo lo pide.**

## Skills, avisos y freno

- **`probar-godot`**: antes de lanzar cualquier prueba o captura, o de interpretar un fallo.
- **`cerrar-tarea`**: al terminar cualquier trabajo que haya cambiado archivos, antes de dar el resumen final.
- **`lamina-a-resultado`**: cuando Pablo mande una lámina para construirla (modelo, animación, VFX) o pida otra pasada porque no se parece.
- **`rig-de-glb`**: para poner huesos, pesos, ropa o clips a un modelo, o si uno se deforma al moverse.
- **`puzles`**: antes de idear, cambiar o montar un puzle, una sala o un mecanismo.
- **`mirar-playtest`**: cuando Pablo haya jugado algo, pase un vídeo o cuente cómo le ha ido.

Un aviso automático recuerda la skill que toca según el mensaje (`.claude/hooks/avisos.json`; si se añade una skill, se añade ahí su línea). Un freno bloquea las pruebas de Godot lanzadas a mano y el `git commit` o `git add -A` normales: sigue lo que dice su mensaje. Prueba de los dos: `python tools\prueba_avisos.py`.
