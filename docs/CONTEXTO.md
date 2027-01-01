# Magic Symbols: contexto del proyecto

> Puesto al día el 27/12/2026 contra el código y DECISIONES_VIGENTES.

**Cómo se trabaja en el proyecto y su vocabulario.** Lo decidido hoy está en `docs/DECISIONES_VIGENTES.md`, y **manda sobre cualquier otro documento**, este incluido. Las tareas viven en el tablero (`C:\Users\pablo\Documents\magic-symbols\tablero`). Lo que el código hace hoy, en `ARQUITECTURA.md`.

| documento | cuenta |
|---|---|
| `docs/DECISIONES_VIGENTES.md` | lo decidido hoy, con la tabla «Ya no vale» |
| el tablero | tareas y dudas (lista «Decide Pablo») |
| `docs/DIARIO.md` | historial: lo que cada sesión hizo y lo que necesita otro contexto |
| `ARQUITECTURA.md` | lo que el código hace hoy, con el porqué |
| `docs/GDD.md` | visión del juego (del 2/11: vale para la visión, no para los números) |
| `docs/RUTA_DEMO.md` | la ruta de la demo, qué hay y qué falta |
| `docs/PROPIETARIOS.md` | qué contexto toca qué archivo |
| `docs/LEEME.md` | índice de `docs/` |

---

## Qué es

Juego 3D de puzles y aventura hecho en **Godot 4.7 (Forward+)**. Se dibujan símbolos con el ratón para lanzar hechizos: un **sello** (el elemento) en el núcleo del libro y uno o más **glifos** (la forma) en los sectores. **Con el libro abierto el juego está en pausa** (`LibroRojo.abrir`); al cerrarlo con `T` se apunta con el tiempo al 30 % y, con las teclas `1`–`4`, al 70 %. El hechizo sale de la jugadora. El libro se queda abierto y el gatillo es el dedo.

Los niveles que se juegan arrancan en la **cámara A** (perspectiva elevada que sigue a la jugadora, `presentacion/camara_perspectiva_3d.gd`; el ratón la orienta). No hay cambios de vista entre salas.

El juego arranca en `escenas/Arranque.tscn`, que pasa al menú; «Nueva partida» entra en `Niveles.NIVEL_INICIAL` (`Cueva_Terrafina`, escena `escenas/TerrafinaC.tscn`; ver `nucleo/niveles.gd`).

**Elementos en la demo:** fuego desde la cueva, agua en Monte Sumicio (después del Canouro) y tierra al acabar Ruinas 01. El código conoce más elementos (`nucleo/*_rune.tres`), pero no entran en la demo.

Inspiración: Magicka, Witch Hat Atelier, Echoes of Wisdom, Link's Awakening, Wizard of Legend, Kena y Noita.

Lo escribe una sola persona que está aprendiendo. **El objetivo no es terminar el juego: es entender lo que se construye.**

## Vocabulario

| palabra | qué es | ejemplos |
|---|---|---|
| **sello** | el ELEMENTO, se dibuja en el núcleo | fuego, agua, tierra |
| **glifo** | la FORMA, se dibuja en un sector | flecha, haz, muro, suelo, posición, rebote, buscar, carga, crecer, pulso, permanencia, perforar, copias, vuelve |
| **materia** | cómo se ejecuta un elemento | sólido, líquido, plasma, energía, gas |
| **página** | un hechizo preparado en el libro: uno o dos sellos y sus glifos | se lanza con `1`–`4` |
| libro, núcleo, sector, hechizo | como siempre | |

La tabla viva de glifos es `Sigils.GLIFOS` (`nucleo/sigils.gd`). Algunos ids no coinciden con lo que ve el jugador: `linea_x` se ve como «haz», `linea_z` como «muro», `pulso` como «crecer», `raido` como «pulso» y `retardo` como «carga» (`Sigils.nombre_visible`). La barrera y la altura están fuera de la demo (`Repertoire.GLIFOS_FUERA_DE_DEMO`). El código antiguo (`repertoire.gd`, `sigils.gd`, `spellbook.gd`) llama `sigil` a la forma; no se ha renombrado a propósito (cambio grande sin ganancia de juego).

**Regla del libro (4/10/2026): un glifo por sector.** Una vez dibujado un glifo, dibujar encima no hace nada y el clic derecho lo borra.

**Huecos y repertorio** (DECISIONES §2): el primer libro admite 4 elementos; la cueva empieza con 2 huecos de glifo por página y el Xigantón da el tercero; un hechizo lleva 6 glifos como máximo; los glifos que se pueden aprender no tienen tope.

## Cómo trabajar en esto

- **Todo en español**, código y comentarios incluidos.
- **Explicar el porqué, no sólo el qué.** Qué se descartó y por qué.
- **Medir antes de afirmar.** Estimar a ojo produjo errores todas las veces que se intentó.
- **Verificar antes de escribir en el proyecto.** Cada módulo nuevo nace con su prueba sin ventana en `herramientas/prueba_<modulo>.gd`. Se lanzan con `tools\pruebas_rapidas.cmd` (la batería corta, unos 10 minutos), `tools\pruebas.cmd` (todas) o `tools\pruebas.cmd solo <trozo de nombre>` (un subconjunto), y se dan por buenas con `TOTAL DE FALLOS REALES: 0`, sin pruebas en MAL ni SIN RESULTADO. Para ver el aspecto hace falta abrir el juego.
- **Elegir mirando, no adivinando.** Barrido de opciones renderizado y se decide sobre la imagen.
- **Cambios mínimos.** No tocar lo que no se ha pedido.
- **Decir lo que cuesta cada decisión**, no sólo lo que gana.
- **Un commit por tarea al terminarla**, solo con los ficheros propios (`git add` por nombre, nunca `-A`). **Push, solo si Pablo lo pide.** El paso a paso está en la skill `cerrar-tarea` (`.claude/skills/`) y las reglas fijas, en `CLAUDE.md`.
- **Subir archivos con Godot cerrado**, y abrir Godot después para que reimporte el arte nuevo.
- Siempre decir **dónde** queda cada archivo entregado.
- Varias conversaciones tocan el proyecto a la vez, a veces en worktrees aparte: **antes de escribir un archivo, comparar con la versión del disco** (no pisar cambios ajenos).
- **Un dueño por archivo.** El reparto está en `docs/PROPIETARIOS.md`; lo que un contexto necesita del otro se apunta en `docs/DIARIO.md` (leerlo al empezar, escribirlo al terminar). Los cambios son parciales: nunca reescribir un archivo entero desde una copia de la conversación.
- **Documentos nuevos**: van fechados `docs/NOMBRE_AAAA-MM-DD.md` y se enlazan desde `docs/LEEME.md`. Un documento fechado es una fotografía de ese día: puede contradecir lo de hoy.
- **Una decisión nueva** se anota en `docs/DIARIO.md` y se lleva también a `docs/DECISIONES_VIGENTES.md`.

## Dónde vive

Repositorio `lodrok123/magic-symbols`. Dos ordenadores: el sobremesa (`E:\magic-symbols`) y el portátil (`C:\Users\pablo\Documents\magic-symbols`). Entre ellos viaja por **git + GitHub**: `BAJAR_DE_GITHUB.cmd` al empezar y `SUBIR_A_GITHUB.cmd` al terminar trabajan siempre sobre `main`; en otra rama se usa `git pull` y `git push`. El tablero no va en git, y los packs de arte comprados tampoco (se copian aparte; cada carpeta de `arte/` que depende de uno lo dice en su `LEEME.md`). Antes de tocar nada, comprobar la carpeta conectada, la rama y si la copia está al día.

## Cómo está escrito el código

**Datos antes que condicionales.** Añadir un glifo es una entrada en `Sigils.GLIFOS`; un nivel es un plano de letras (`mundo/datos_nivel/mapas/`) más una escena; las reglas del suelo son una tabla (`EstadosSuelo3D.TRANSICIONES`).

**Las combinaciones no se programan: salen.** Cada glifo escribe sólo lo suyo y el hechizo terminado (`Hechizo`) es lo que se interpreta. *Resistir la tentación de escribir la regla de una combinación es la decisión de diseño más importante del proyecto.*

**El mundo habla por duck typing:** `on_spell_hit`, `spell_reacts`, `receive_damage`, `push`. Un objeto nuevo reacciona sin que el hechizo sepa que existe.

**Los comentarios cuentan el fallo que evitaron.** Mantener ese estilo.

---

## La subtarea de escritura

La voz del personaje: primera persona, frases cortas, humor seco, se le nota que piensa en voz alta. Un texto existe por un motivo mecánico, no decorativo: un árbol que se traga una bola de fuego sin decir nada parece un bug; el mismo árbol con una frase encima es una decisión del personaje. La prueba que debe pasar cualquier texto nuevo: *¿está haciendo un trabajo, o está de adorno?*

**Lo que no hay que hacer:** tutorializar en boca del personaje, explicar la mecánica, ni chistes de relleno. El libro enseña sólo lo que ya has escrito, no el catálogo de lo posible.

De momento no hay voces habladas: texto en cuadros y un murmullo sutil (DECISIONES §6).

## Qué adjuntar como conocimiento del proyecto

| archivo | qué cuenta |
|---|---|
| `docs/DECISIONES_VIGENTES.md` | lo decidido hoy |
| `docs/CONTEXTO.md` | este: reglas y vocabulario |
| `docs/PROPIETARIOS.md` | quién toca qué archivo; contratos entre contextos |
| `ARQUITECTURA.md` | lo que el código hace hoy |
| `docs/GDD.md` | la visión en dos páginas |
| `docs/RUTA_DEMO.md` | la ruta de la demo |
| `docs/ESTADOS_SUELO.md` | reglas del suelo |
| `docs/ARTE.md` | dirección de arte |
| `docs/VFX_HECHIZOS_VIGENTE_2026-11-13.md` | cómo se dibuja un hechizo |

`docs/DIARIO.md` no se sube: se lee del disco, porque cambia cada sesión.
