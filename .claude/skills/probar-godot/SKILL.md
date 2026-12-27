---
name: probar-godot
description: Cómo lanzar y leer las pruebas de Godot de Magic Symbols sin fallos falsos. Úsala SIEMPRE antes de ejecutar Godot en este repo (prueba_*.gd, escenario_*.gd, captura_*.gd, medir_*.gd, --headless, --import), cuando haya que comprobar que un cambio en .gd, .tscn o mapas funciona, al escribir una prueba nueva, y cuando una prueba falle, se cuelgue o dé un resultado raro, aunque Pablo solo diga «compruébalo», «pasa las pruebas» o «¿funciona?».
---

# Probar en Godot

Cada sesión reinventaba la orden de Godot, y muchos «fallos» eran de la orden y no del juego. Hay un lanzador que ya elige bien: úsalo en vez de escribir la orden a mano.

## Lanzar

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File tools\gd_claude.ps1 prueba_haz prueba_cofre_raro
```

Los nombres son exactos (sin `.gd`) y se lanzan varias a la vez, así que pásalas todas en una sola orden.

| Opción | Cuándo |
|---|---|
| `-Importar` | Hay un `class_name`, modelo, textura o sonido nuevo. Sin importar, la clase «no existe». Puede reescribir archivos `.import`: mira `git status` después |
| `-Extra "…"` | La prueba admite argumentos tras `--` (lo dice su cabecera) |
| `-Ventana` | La prueba sale como «PIDE VENTANA». Abre una ventana en la pantalla de Pablo |
| `-ALaVez 1` | Mapas grandes de ruinas (llegan a 8-9 GB de RAM) y medidas de tiempo |
| `-Segundos N` | La prueba es larga. Si pasa de 2 minutos, lánzala en segundo plano |

El lanzador lee la cabecera de cada prueba para saber si va con `--fixed-fps`. Importa mucho: unas pruebas miden con el reloj real y con fotogramas fijos dan fallos falsos; a otras les pasa justo lo contrario.

## Qué pruebas pasar

1. `prueba_compila`, siempre que hayas tocado un `.gd`: un script roto rompe a todos los que lo nombran.
2. Las del sistema que has tocado. Búscalas por la clase o el archivo: `Grep` de su nombre en `herramientas/prueba_*.gd`.
3. Si tocas algo muy compartido (`nucleo/`, `magia/`, `enemigos/combate*`), también `tools\pruebas_rapidas.cmd`, unos 9 minutos, en segundo plano.

La batería completa dura casi 9 horas: solo si Pablo la pide.

Un cambio que se ve necesita además una captura: que la prueba pase no dice cómo queda. Busca una `herramientas/captura_*.gd` parecida antes de escribir otra. Las capturas necesitan ventana y suelen escribir en `docs/capturas/`, que va en git: si solo regeneras imágenes que nadie ha pedido, no las confirmes.

## Leer el resultado

| Veredicto | Qué significa |
|---|---|
| BIEN | Vale |
| MAL | Falla de verdad o hay errores de script. Sigue abajo |
| SIN RESULTADO | Se colgó o no compiló. **No es un aprobado** |
| CONOCIDA | Falla por algo ya apuntado (`tools/pruebas_cuarentena.txt`). No es tuya |
| SALTADA | No puede correr aquí |

**Si sale MAL, antes de tocar nada averigua de quién es el fallo:**

1. **¿El error está en un archivo que no has tocado?** Mira `git status`. Si tiene cambios sin commit, otra sesión lo tiene a medias: espera un minuto y repite. No lo arregles. Si está limpio y el error es de una firma o una clase, la causa suele estar en el padre o en quien lo llama: mira el `git diff` de esos.
2. **¿Ha cambiado algo mientras corrían?** Otra sesión puede editar a mitad. Compara `git status` antes y después; si se ha movido algo del mismo sistema, repite.
3. **¿Fallan cosas distintas cada vez?** Hay demasiados Godot a la vez o es intermitente. Repite esa prueba sola.
4. **¿Fallaba ya antes de tu cambio?** Busca el nombre de la prueba al final de `docs/DIARIO.md`, donde se apuntan los fallos ajenos. No uses `git stash` para comprobarlo: te llevarías el trabajo de otras sesiones.
5. Si es tuyo, arregla el juego. No aflojes el margen de la prueba: Pablo pide que no se tapen fallos.

Si es de otro, no basta con decir «ajeno»: comprueba que tenga tarjeta en el tablero (`python tools\tablero.py buscar …`) y, si no, créala en «Por hacer» con la causa.

Un `FALLOS: 0` con líneas `SCRIPT ERROR` no vale: las clases que no compilan cambian lo que devuelve el juego.

## Rendimiento

Los fps se miden a tiempo real, nunca con `--fixed-fps`, que esconde los atascos. La ventana está topada a unos 145 fps: para el coste de gráfica usa `RenderingServer.viewport_get_measured_render_time_gpu`. Mira antes si la CPU o la GPU están ocupadas por otra cosa.

## Escribir una prueba nueva

- `herramientas/prueba_<modulo>.gd`, con su orden exacta en la cabecera; el lanzador la lee. Pon `--fixed-fps 30` solo si mide tiempos del juego por fotogramas.
- Una línea `OK …` o `FALLO …` por comprobación, `FALLOS: N` al final y `quit(1)` si hay fallos.
- Si guarda partida, con carpeta propia: ya hubo una prueba que pisaba el autoguardado de Pablo.
- Comprueba que falla cuando debe: rompe a propósito lo que mide y mira que lo detecta.

## Contarlo

Di qué pruebas has pasado, con sus fallos y de quién son. Separa siempre lo medido de lo que está sin jugar.
