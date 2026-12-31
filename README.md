# Magic Symbols

Juego 3D de puzles y aventura de magia por dibujo de runas, hecho en **Godot 4.7** (Forward+, física Jolt).

Abres el libro, dibujas un sello (el elemento) y glifos (la forma), y lanzas el hechizo desde la jugadora. El elemento cambia el mundo de forma física: el fuego quema la hierba, el agua moja, el frío hiela, el calor funde el hielo, el rayo se conduce por el agua.

Referencias: *Magicka* (combinar elementos), *Witch Hat Atelier* (que dibujar importe), *Echoes of Wisdom*, *Link's Awakening*, *Wizard of Legend*, *Kena* y *Noita*. El resumen de diseño está en **`docs/GDD.md`**.

---

## Cómo se juega

Las teclas se pueden reasignar desde el menú de pausa; estas son las de serie (`nucleo/controles.gd`).

| tecla | acción |
|---|---|
| `WASD` / flechas | moverse |
| `Shift` · `Espacio` · `Ctrl` | correr · saltar · voltereta |
| `F` | golpe cuerpo a cuerpo |
| `C` / clic derecho (mantener) | guardia |
| `E` | interactuar (hablar, recoger, abrir) |
| `T` / `H` | abrir y cerrar el libro de hechizos |
| `1` `2` `3` | con el libro cerrado, lanzar esa página; con el libro abierto, ir a ella |
| `Q` · `R` · `G` | usar consumible · cambiar consumible · lanzar objeto |
| `I` · `B` · `J` · `M` | mochila · vestuario y brazal · misiones · mapa |
| `Esc` | pausa / cancelar |

- **Abrir el libro pausa el juego.** En la página se dibuja el **sello** (fuego, agua, tierra…) y, en los huecos, los **glifos**. Los glifos se combinan sin que nadie haya programado cada pareja: cada uno aporta lo suyo al hechizo.
- **Lanzar:** con el libro cerrado, se mantiene `1`, `2` o `3` (y `4` desde Monte Sumicio, donde llega la cuarta página), se apunta con el ratón y el hechizo sale al soltar. Las páginas no se gastan: se recargan, y cada lanzamiento cuesta tinta.
- **Cámara:** sigue a la jugadora y el ratón la orienta; no hay cambios de vista entre salas.

Qué runas hay, cómo se dibujan y qué hace cada una: `ARQUITECTURA.md`, apartado *Vocabulario de runas* (la tabla viva es `Sigils.GLIFOS`, en `nucleo/sigils.gd`).

---

## Cómo está montado

La idea que sostiene el proyecto es que **el comportamiento son datos, no código**.

- **Hechizo** (`nucleo/hechizo.gd`): elemento + glifos dan unos semiejes, una figura, si viaja y si es un haz. Los glifos están en `nucleo/sigils.gd`; el elemento decide su **materia** (sólido, líquido, plasma, energía, gas) y `magia/hechizo_vivo.gd` la ejecuta.
- **Mundo con estado** (`mundo/`): cada casilla puede estar helada, electrificada, quemada, mojada…, y las transiciones son una tabla (`mundo/estados_suelo_3d.gd`).
- **Reacciones:** el mundo habla por contratos pequeños (`on_spell_hit`, `spell_reacts`; ver la cabecera de `objetos/pieza_reactiva_3d.gd`) y por la tabla de estados, no por «¿eres fuego?».
- **Enemigos** (`enemigos/`): comparten `combate_3d.gd` (vida, debilidades, estados, empuje).
- **Gesto:** las runas se reconocen por la secuencia de tramos rectos del trazo (`nucleo/trazos_rectos.gd`). El reconocedor **$P** de Vatavu, Anthony y Wobbrock (New BSD, `nucleo/gesture_recognizer.gd`) queda como alternativa.
- **Nivel:** una sola maqueta (`presentacion/prueba_test2.gd`) con un plano de letras de `mundo/datos_nivel/mapas/` y una escena de `escenas/`; las reglas de puzle están en `escenas/puzle.gd`.
- **Guiones largos:** los diez más largos están repartidos en capas (una cadena de herencia por carpeta). Cómo se añade algo y cómo se vuelven a trocear: `ARQUITECTURA.md`, *Mapa del código*.

Documentos:

- **`docs/DECISIONES_VIGENTES.md`**: lo decidido hoy y lo que ya no vale. Es lo que manda.
- **`ARQUITECTURA.md`**: cómo está hecho el código hoy.
- **`docs/LEEME.md`**: índice de todos los documentos, por tema.
- **`docs/GDD.md`**: qué juego es.
- **`docs/CONTEXTO.md`** y **`docs/PROPIETARIOS.md`**: cómo se trabaja y quién toca qué.
- **`docs/DIARIO.md`**: qué se hizo cada día y por qué.

---

## Seguir en otro ordenador

1. Instala **Godot 4.7** y clona este repositorio (`BAJAR_DE_GITHUB.cmd` y `SUBIR_A_GITHUB.cmd` hacen la bajada y la subida sobre `main`).
2. Abre la carpeta desde el gestor de proyectos de Godot.
3. La primera apertura tarda: Godot reconstruye `.godot/` reimportando las texturas. Es normal y solo pasa una vez.
4. La escena de arranque es `escenas/Arranque.tscn`, que abre el menú principal; «Nueva partida» entra en el primer nivel de la ruta (`Niveles.NIVEL_INICIAL`, en `nucleo/niveles.gd`). Un nivel suelto se prueba con F6 sobre su escena.

### Lanzar las pruebas

Sin ventana, desde la raíz del repo (Godot se busca en `tools\godot_local.txt`):

| orden | qué hace |
|---|---|
| `tools\pruebas_rapidas.cmd` | la batería rápida (unos 10 minutos; lista en `tools\pruebas_rapidas.txt`) |
| `tools\prueba_una.cmd <nombre>` | una sola prueba o escenario, contando lo que pasa |
| `tools\pruebas.cmd` | todas las pruebas y escenarios, una detrás de otra; `tools\pruebas.cmd solo <trozo de nombre>` lanza un subconjunto |
| `powershell -File tools\pruebas_paralelo.ps1` | las mismas en paralelo; con `-Comparar <carpeta de otra pasada>` enseña solo los fallos nuevos |
| `powershell -File tools\pruebas_paralelo.ps1 -Area magia` | solo las de un área (nucleo, mundo, magia, objetos, enemigos, jugador, vfx, ui, presentacion, niveles, herramientas); con `-SinCuarentena` se salta las rojas conocidas |
| `tools\pruebas_ruta.cmd` | recorre los niveles de la ruta de la demo, uno a uno |

Qué vigila cada prueba, por áreas: [`docs/pruebas/CATALOGO.md`](docs/pruebas/CATALOGO.md). Las rojas conocidas están en `tools\pruebas_cuarentena.txt`, ordenadas por causa y cada una con su motivo. Un módulo nuevo nace con su `herramientas/prueba_<modulo>.gd`, que hereda de `herramientas/base_prueba.gd` (el molde está en su cabecera).

---

## Créditos de recursos

- **Kenney** (CC0): interfaz, runas y partículas.
- **Personajes, enemigos y piezas del juego**: modelos 3D de Meshy (`arte/modelos/`, `arte/meshy/`).
- **Sonidos**: `audio/`, con sus licencias en `audio/LICENCIAS.md`.
- Reconocedor de gestos **$P** de Vatavu, Anthony y Wobbrock (New BSD).
