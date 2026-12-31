# Magic Symbols: contexto del proyecto

**Fuente de verdad de cómo se trabaja.** Última revisión: 31 de diciembre de 2026.

| documento | cuenta |
|---|---|
| `docs/GDD.md` | qué juego es, pilares, qué está decidido y qué no |
| `docs/RUTA_DEMO.md` | la demo: niveles, hechizos y final |
| `docs/CONTEXTO.md` (este) | cómo se trabaja, vocabulario |
| `ARQUITECTURA.md` | lo que el código hace hoy, con el porqué |
| `docs/ARQUITECTURA_MODULAR.md` | capas y contratos entre módulos |
| `docs/DISENO_FUTURO.md` | lo que se quiere que haga y las decisiones pendientes |
| `docs/DECISIONES_CHATS.md` | decisiones de Pablo que solo estaban en los chats |
| `docs/PROPIETARIOS.md` | qué contexto toca qué archivo |
| `docs/LEEME.md` | índice de todo lo demás, por temas |

Si dos documentos se contradicen, manda el código. Entre documentos, `ARQUITECTURA.md` para el presente y `DISENO_FUTURO.md` para el futuro; el otro se corrige. **Un documento fechado (`NOMBRE_AAAA-MM-DD.md`) es una fotografía de ese día**: puede haberse quedado atrás.

---

## Qué es

Juego 3D de puzles y aventura hecho en **Godot 4.7 (Forward+)**. La cámara es ortogonal, inclinada 45° y fija mirando al norte. La protagonista es una elfa maga. Se dibujan símbolos con el ratón para lanzar hechizos: un **sello** (el elemento) y uno o más **glifos** (la forma). Con el libro abierto el tiempo va al 30 %, y el hechizo sale siempre de la jugadora.

Arranca en `escenas/Arranque.tscn`, que lleva al menú principal. «Nueva partida» entra en la Cueva de Terra Fina, el primer nivel de la demo.

Lo escribe una sola persona que está aprendiendo. **El objetivo no es terminar el juego: es entender lo que se construye.**

## Vocabulario

| palabra | qué es | ejemplos |
|---|---|---|
| **sello** | el ELEMENTO | fuego, agua, viento, rayo, tierra, hielo; magma y naturaleza salen de combinar dos |
| **glifo** | la FORMA o una propiedad | flecha, haz, muro, rebote, crecer, pulso… |
| **materia** | cómo se ejecuta un elemento | sólido, líquido, plasma, energía, gas |
| **página** | un hechizo preparado en el libro, en las teclas `1`–`4` | |

Algunos ids del código no coinciden con lo que se ve en el juego (`Sigils.nombre_visible`):

| id | se ve como |
|---|---|
| `linea_x` | haz |
| `linea_z` | muro |
| `pulso` | crecer |
| `raido` | pulso |
| `retardo` | carga |

El código antiguo llama `sigil` a la forma; no se ha renombrado a propósito (cambio grande sin ganancia de juego).

## Cómo trabajar en esto

- **Todo en español**, código y comentarios incluidos.
- **Explicar el porqué, no solo el qué.** Qué se descartó y por qué.
- **Medir antes de afirmar.** Estimar a ojo produjo errores todas las veces que se intentó.
- **Verificar antes de dar algo por hecho.** Cada módulo nace con su prueba sin ventana en `herramientas/prueba_<modulo>.gd` y se da por buena con `TOTAL DE FALLOS: 0`. Para ver el aspecto hace falta abrir el juego.
  - `tools\pruebas_rapidas.cmd`: menos de 10 minutos, antes de cada commit.
  - `tools\pruebas.cmd solo <trozo de nombre>`: un subconjunto.
  - `tools\pruebas.cmd`: todas (horas).
- **Elegir mirando, no adivinando.** Se renderizan opciones y se decide sobre la imagen.
- **Cambios mínimos.** No tocar lo que no se ha pedido.
- **Decir lo que cuesta cada decisión**, no solo lo que gana.
- **Los commits de git los hace Pablo**, salvo que un encargo diga lo contrario; entonces, solo los ficheros propios (`git add` por nombre, nunca `-A`).
- **Subir archivos con Godot cerrado**, y abrirlo después para que reimporte el arte nuevo.
- Decir siempre **dónde** queda cada archivo entregado.
- **Un dueño por archivo** (`docs/PROPIETARIOS.md`). Varias conversaciones tocan el proyecto a la vez: antes de escribir, comparar con la versión del disco, y nunca reescribir un archivo desde una copia de la conversación.
- **El diario** (`docs/DIARIO.md`) se lee al empezar y se escribe al terminar, siempre al final.
- **Las tareas** se llevan en el tablero de Pablo (`tablero/`, solo en su ordenador; tarjetas `MS-nnn`).
- **Documentos nuevos**: fechados y enlazados desde `docs/LEEME.md` (regla 7 de `docs/PROPIETARIOS.md`).

## Dónde vive

Repositorio `lodrok123/magic-symbols` (privado). Copias de trabajo conocidas: `E:\magic-symbols`, `C:\Users\pablo\Documents\magic-symbols` (escritorio) y `C:\Users\paranda\Documents\magic-symbols` (portátil). Viaja por **git + GitHub** (`BAJAR_DE_GITHUB.cmd` al empezar, `SUBIR_A_GITHUB.cmd` al terminar). Antes de tocar nada, comprobar qué carpeta está conectada y si está al día.

Los packs comprados (Fab, Cosmos) no están en git: cada uno tiene su `LEEME.md` en `arte/`.

## Cómo está escrito el código

**Datos antes que condicionales.** Añadir un glifo es una entrada en `Sigils`; un nivel es un plano de letras más una escena; las reglas del suelo son una tabla (`EstadosSuelo3D.TRANSICIONES`).

**Las combinaciones de glifos no se programan: salen.** Cada glifo escribe solo lo suyo y se interpreta el `Hechizo` terminado. *Resistir la tentación de escribir la regla de una combinación es la decisión de diseño más importante del proyecto.*

**El mundo habla por duck typing:** `on_spell_hit`, `spell_reacts`, `receive_damage`, `push`. Un objeto nuevo reacciona sin que el hechizo sepa que existe.

**Los comentarios cuentan el fallo que evitaron.** Mantener ese estilo.

## La subtarea de escritura

La voz del personaje: primera persona, frases cortas, humor seco; se nota que piensa en voz alta. Un texto existe por un motivo mecánico: un árbol que se traga una bola de fuego sin decir nada parece un bug; el mismo árbol con una frase encima es una decisión del personaje. La prueba que debe pasar cualquier texto nuevo: *¿está haciendo un trabajo, o está de adorno?*

**Lo que no hay que hacer:** tutorializar en boca del personaje, explicar la mecánica ni chistes de relleno. Dónde habla la maga en 3D está sin decidir (`docs/DISENO_FUTURO.md` §8).

## Qué adjuntar como conocimiento del proyecto

Los documentos de la tabla del principio, más `docs/ESTADOS_SUELO.md`, `docs/ESPEC_HECHIZO.md`, `docs/ARTE.md` y `docs/VFX_HECHIZOS_VIGENTE_2026-11-13.md`. `docs/DIARIO.md` no se sube: se lee del disco, porque cambia cada sesión.
