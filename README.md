# Magic Symbols

Juego 3D de puzles y aventura de magia por dibujo de runas, hecho en **Godot 4.7** (Forward+). La protagonista es una elfa chibi; la cámara es ortogonal, fija e inclinada 45°.

Abres el libro, dibujas un sello (el elemento) y glifos (la forma), y lanzas el hechizo desde la jugadora. El elemento cambia el mundo de forma física: el fuego quema la hierba, el hielo congela el agua, el calor funde el hielo y el rayo se conduce por el agua.

Referencias: *Magicka* (combinar elementos), *Witch Hat Atelier* (que dibujar importe), *Echoes of Wisdom*, *Link's Awakening*, *Wizard of Legend*, *Kena* y *Noita*. El resumen de diseño está en [`docs/GDD.md`](docs/GDD.md).

---

## Cómo se juega

Las teclas se pueden reasignar desde el menú de pausa; estas son las de serie (`nucleo/controles.gd`).

| tecla | acción |
|---|---|
| `WASD` / flechas | moverse |
| `Shift` | correr |
| `Espacio` | saltar |
| `Ctrl` | voltereta |
| `F` | golpe cuerpo a cuerpo |
| `C` o clic derecho (mantener) | guardia |
| `E` | interactuar (hablar, recoger, abrir) |
| `T` / `H` | abrir y cerrar el libro de hechizos |
| `1` a `4` | con el libro cerrado, mantener para apuntar y soltar para lanzar esa página; con el libro abierto, cambiar de página |
| `Q` / `R` | usar consumible / cambiar consumible |
| `G` | lanzar el objeto elegido |
| `I` / `J` / `M` | mochila / misiones / mapa |
| `Esc` | pausa |

**Con el libro abierto el tiempo va al 30 %**: tienes tiempo para dibujar, pero el mundo sigue vivo. El hechizo siempre sale de la jugadora.

Con el libro abierto:

- Dibuja en el **círculo de la izquierda** para elegir el **sello**, es decir, el elemento. Caben dos por página y algunas parejas reaccionan: fuego y tierra dan magma.
- Dibuja en el **círculo de la derecha** para añadir un **glifo**, hasta seis. Los glifos se combinan: nadie ha programado «barrera + flecha», sale de que cada uno aporte lo suyo al hechizo.
- Al cerrar el libro con `T` pasas a apuntar la página abierta: el hechizo sale al soltar el clic izquierdo, y el derecho lo cancela.

Las páginas no se gastan, se recargan. En la demo hay tres, y cuatro desde la cabaña del guardabosques. Los hechizos cuestan tinta: se empieza con 100 y el tope es 300. Mantener la tecla de la página más de 0,8 s sobrecarga el hechizo: pega más y cuesta el doble.

Los dibujos de cada runa están en [`docs/runas.png`](docs/runas.png).

### Modo de grabación

Dentro del libro, `G` entra y sale del modo de grabación, donde dibujar **no lanza nada**: guarda el trazo como muestra del gesto seleccionado. Graba **varias muestras por gesto** (cuatro o cinco): el mismo trazo sale distinto rápido que despacio, grande que pequeño. Las muestras viven en `nucleo/gesture_library.tres`.

---

## Cómo está montado

La idea que sostiene el proyecto es que **el comportamiento son datos, no código**.

- **Hechizo** (`nucleo/hechizo.gd`): elemento + glifos dan tres semiejes X/Y/Z, una figura y si viaja. Los glifos están en `nucleo/sigils.gd`; el elemento decide su **materia** (sólido, líquido, plasma, energía, gas) y `magia/hechizo_vivo.gd` la ejecuta.
- **Mundo con estado** (`mundo/`): cada casilla puede estar mojada, helada, electrificada, quemada o segada, entre otros estados, y las transiciones son una tabla (`mundo/estados_suelo_3d.gd`).
- **Enemigos** (`enemigos/`): comparten `combate_3d.gd` (vida, debilidades, estados, empuje por masa).
- **Gesto** (`nucleo/gesture_*`): el reconocedor es **$P (Point-Cloud Recognizer)** de Vatavu, Anthony y Wobbrock (ICMI 2012), licencia New BSD.
- **Nivel**: un plano de letras en `mundo/datos_nivel/mapas/` más una escena en `escenas/`; las reglas de puzle están en `escenas/puzle.gd`.
- **Reacciones**: el mundo habla por contratos pequeños (`on_spell_hit`, `spell_reacts`) y por la tabla de estados, no por «¿eres fuego?».

Documentos:

- [`docs/LEEME.md`](docs/LEEME.md): índice de toda la documentación.
- [`docs/GDD.md`](docs/GDD.md): qué juego es y qué está decidido.
- [`docs/RUTA_DEMO.md`](docs/RUTA_DEMO.md): los niveles de la demo y qué se lleva en cada uno.
- [`ARQUITECTURA.md`](ARQUITECTURA.md): lo que el código hace hoy, con el porqué.
- [`docs/DISENO_FUTURO.md`](docs/DISENO_FUTURO.md): lo que se quiere hacer.
- [`docs/CONTEXTO.md`](docs/CONTEXTO.md) y [`docs/PROPIETARIOS.md`](docs/PROPIETARIOS.md): cómo se trabaja y quién toca qué.

---

## Seguir en otro ordenador

1. Instala **Godot 4.7** y clona este repositorio (`BAJAR_DE_GITHUB.cmd` y `SUBIR_A_GITHUB.cmd` hacen la bajada y la subida).
2. Copia aparte los packs comprados: no están en git. Cada uno tiene un `LEEME.md` en su carpeta de `arte/` que dice de dónde sale y cómo se instala.
3. Abre la carpeta desde el gestor de proyectos de Godot. La primera apertura tarda, porque reconstruye `.godot/` reimportando las texturas.
4. Pulsa F5: se abre el menú, y «Nueva partida» empieza en la Cueva de Terra Fina. Cada nivel se puede probar suelto con F6 sobre su escena de `escenas/`.

El ejecutable de Godot, los vídeos y los zips tampoco se suben: están en `.gitignore`, porque GitHub rechaza archivos de más de 100 MB.

### Lanzar las pruebas

Sin ventana, desde la raíz del repo. La ruta a Godot se escribe en `tools\godot_local.txt`.

- `tools\pruebas_rapidas.cmd`: la batería corta, menos de 10 minutos, para antes de cada commit.
- `tools\pruebas.cmd`: todas las pruebas `herramientas/prueba_*.gd` y los escenarios.
- `tools\pruebas.cmd solo <trozo de nombre>`: un subconjunto. `tools\prueba_una.cmd` lanza una sola.

Un módulo nuevo nace con su `herramientas/prueba_<modulo>.gd` y se da por bueno con `TOTAL DE FALLOS: 0`.

---

## Créditos de recursos

La lista completa, con licencias y atribuciones obligatorias, está en [`docs/CREDITOS.md`](docs/CREDITOS.md). De ella sale la pantalla de créditos del juego: si la cambias, ejecuta `python tools/generar_creditos.py`. Las licencias de sonido están en `audio/LICENCIAS.md`.

---

## Herramientas (`tools/`)

| herramienta | qué hace |
|---|---|
| `pruebas_rapidas.cmd`, `pruebas.cmd`, `prueba_una.cmd` | pruebas sin ventana |
| `probar_ruta_demo.cmd` | juega la demo desde el principio o desde un nivel |
| `probar_*.cmd` | abren un nivel o una prueba concreta |
| `exportar_demo.cmd` | exporta la demo para Windows (lleva escritas las rutas del PC de Pablo) |
| `medir_rendimiento_demo.cmd` | mide el rendimiento de la demo |
| `grabar_laboratorio.bat` | graba un laboratorio con el modo Movie Maker de Godot |
| `generar_creditos.py` | genera los créditos del juego |
| `podar_gestos.py` | quita muestras dispersas y nombres muertos de `gesture_library.tres` |
| `grafo.py` | grafo de dependencias entre scripts |
| `autorig_*.py`, `separar_*.py` | utilidades de modelos |
| `preparar_*.py`, `ue_*.py` | importan los packs comprados |

En la raíz, los `LAB_*.cmd` abren cada laboratorio y los `REVISAR_*.cmd`, las herramientas de revisión.
