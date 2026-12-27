# Decisiones que solo estaban en los chats

> Puesto al día el 27/12/2026 contra el código y DECISIONES_VIGENTES.

Recogidas el 21/10/2026 de los chats de claude.ai. Aquí queda lo que sigue valiendo y no está en
`docs/DECISIONES_VIGENTES.md`, que manda sobre este documento.

## 1. Gramática visual de los hechizos (29/09): regla madre

> El sello controla la macroforma y el comportamiento; el elemento controla la microanimación y el material.

| lo decide el ELEMENTO | lo decide el SELLO/GLIFO |
|---|---|
| color, textura, partículas, luz, microanimación | silueta, dimensiones, orientación, trayectoria, persistencia, distribución |

**Por qué:** así un elemento nuevo funciona con todos los glifos sin hacer un VFX por combinación. Es la misma idea de
«el comportamiento son datos» que sigue el código.

## 2. De 2D a 3D (octubre de 2026)

El juego es 3D (Godot, modelos `.glb`, piezas `.tscn`). El flujo de sprites renderizados en 8 direcciones se abandonó
porque los personajes no casaban con el terreno y sus animaciones eran inviables de mantener.

## 3. Diseño de juego

**Penalizar los hechizos poderosos lanzados sin preparación** (playtest del 29/09): «cualquiera podría parar el juego,
convocar un meteorito y seguir». La tinta y la recarga lo cubren en parte, pero el principio no está escrito como regla
en otro sitio.

## 4. Estilo y arte

**Referencias:** Little Goody Two Shoes (luz y saturación) · Genshin · Link's Awakening (estética general y fuego) ·
Tears of the Kingdom (marco del inventario) · Echoes of Wisdom (diorama, desenfoque, agua).

- **Árboles:** sin rojo («se ve de pegote»); verdes y amarillos en degradado; se admiten variantes otoñales.
- **Goblins:** piel verde oscuro, todos con la altura del guerrero.
- **Escala:** el tamaño de referencia es el del personaje **corriendo**, no en reposo.
- **Contornos y bordes:** sin contorno por bloque y sin biseles a 45°.
