# Magic Symbols: GDD corto (2/11/2026)

> Puesto al día el 27/12/2026 contra el código y DECISIONES_VIGENTES.

Lo que el juego quiere ser, en dos páginas. Si algo no está decidido, dice «sin decidir». Lo decidido hoy (alcance de la demo, ruta, niveles, números) está en `docs/DECISIONES_VIGENTES.md`, que manda si hay choque; el detalle del presente, en `ARQUITECTURA.md`.

## Qué juego es

Un juego de puzles y aventura en 3D, con una elfa chibi maga, donde dibujas sellos y glifos en un libro para lanzar hechizos que cambian el mundo.

## Referencias

*Magicka* (combinar elementos), *Witch Hat Atelier* (que dibujar importe), *Echoes of Wisdom* (el hechizo deja algo en el mundo que se usa), *Link's Awakening* (estética chibi y pastel), *Wizard of Legend* (gamefeel: anticipación, impacto, hitstop, residuo), *Kena* (efectos con silueta y color con intención), *Noita* (el elemento cambia el estado del suelo y se propaga). Los cuatro pilares de VFX son Echoes of Wisdom, Wizard of Legend, Kena y Noita (`docs/PLAN_VFX_ELEMENTOS.md` §0).

La [dirección artística de Terrafina y Bosque 01](conceptos/entornos_c/README.md) toma la versión C como referencia. Las losas guían hacia los mecanismos de la cueva y se pierden bajo las raíces al salir al bosque. Los muros conservan una base visible y los huecos de tiro se distinguen de los pasos transitables.

## Pilares de diseño

1. **Datos, no código.** Un elemento, un glifo o un nivel es una fila de datos; las reglas se leen de tablas.
2. **Las combinaciones de glifos emergen.** Cada glifo aporta lo suyo y la receta terminada se interpreta. La única tabla de combinaciones es la de dos sellos (`nucleo/combos_sellos.gd`).
3. **Solo entra lo que da opciones nuevas al jugador.** Un sistema que no abre jugadas no entra, aunque sea bonito (`docs/DISENO_FUTURO.md`).

## Bucle de juego

Cámara fija, sin giros (4/11). La jugadora abre el libro, que pausa el juego, dibuja un sello en el núcleo (elemento) y glifos en los sectores (forma), cierra y lanza **desde ella**: con las teclas `1`–`4` se apunta esa página, con el tiempo al 70 %, y el hechizo sale al soltar. Mantener la tecla más de 0,8 s lo sobrecarga: más potencia por más tinta. El elemento cambia el mundo (moja, quema, electrifica, hiela, siega) y ese cambio abre el paso: puzles y mazmorras por niveles encadenados. La ruta de la demo (`Niveles.RUTA_DEMO`) va de la Cueva de Terra Fina a Gondemunde, pasando por los bosques de la Fraga, la Cueva del Canouro y Monte Sumicio (`docs/RUTA_DEMO.md`).

## Sistema de hechizos

- El código tiene fuego, agua, tierra, rayo, hielo, viento y magma. **La demo lleva fuego, agua y tierra:** fuego desde la cueva, agua en Monte Sumicio después del Canouro y tierra en la cima de la Torre da Hedra (Gondemunde).
- **Dos sellos en una página** se combinan: fuego + tierra = magma, agua + tierra = naturaleza, agua + viento = hielo, fuego + viento = rayo; fuego + agua y tierra + viento se anulan y no se lanza nada. Cualquier otra pareja lanza el primer sello.
- Los glifos son filas de `nucleo/sigils.gd` (`GLIFOS`): haz (`linea_x`), muro (`linea_z`), altura, flecha, barrera, repetición, rebote, crecer (`pulso`), permanencia, pulso (`raido`), perforar, retorno, buscar, carga (`retardo`), suelo y posición. Barrera y altura no entran en la demo (`Repertoire.GLIFOS_FUERA_DE_DEMO`).
- Un hechizo admite 6 glifos como máximo (`Hechizo.MAX_GLIFOS`); no hay tope de glifos conocidos.
- `nucleo/hechizo.gd` junta elemento y glifos en un `Hechizo`: tres semiejes X/Y/Z, una figura, `viaja` y `haz`.
- Haz y muro dan forma; los glifos de propiedad suman o multiplican un parámetro con tope.
- La **materia** del elemento decide cómo se ejecuta (`magia/hechizo_vivo/`): sólido (bloque), líquido (simulación de agua), plasma (zona que daña), energía (descarga) y gas (empuje).
- Una sola entrada de daño y de tinta (`nucleo/dano.gd`).
- La regla visual madre: el glifo manda la forma y el elemento manda el material y la microanimación.
- En el juego, fuego, agua, hielo, rayo, magma, viento y tierra se dibujan con los efectos «toy» (`presentacion/vfx/toy/`; `magic_symbols/vfx_procedural` en `project.godot`).

## Estados del mundo

`mundo/estados_suelo_3d.gd` guarda estados por casilla; las transiciones son una tabla (`TRANSICIONES`). Las principales:

| llega | si la casilla | pasa |
|---|---|---|
| agua | helada | nada |
| agua | pegajosa | se lava y queda mojada |
| agua | otra | se moja |
| frío | cualquiera | se hiela (quita mojada) |
| calor | helada | pasa a mojada |
| calor | mojada | se seca (vapor) |
| viento | mojada, electrificada o quemada | las limpia |

Cada estado lleva su reloj en `EstadosSuelo3D.DURA`: mojada 20 s, **helada 20 s** (y deja la casilla mojada), electrificada 6 s (un emisor de rayo activo la renueva), quemada 8 s; segada no caduca. Una zona de calor acorta el hielo y una de frío casi lo detiene. Hay además escombro, vapor, pegajosa, barro, arcilla, ascuas, ventisca y zarzas. Reacciones más ricas en `mundo/reacciones_*_3d.gd` y en la química del entorno (`docs/QUIMICA_ENTORNO_2026-12-21.md`).

Los personajes también se mojan, arden o se congelan: la tabla está en `docs/ESTADOS_SUELO.md` §2.

## Enemigos

En `enemigos/`: goblin guerrero (con escudo), arquero, asesino y chamán (escudo de naturaleza a los aliados), limo elemental, jabalí de madera, gólem, gatopedro y más. Comparten `combate_3d.gd` (vida, debilidades, estados, empuje por masa, avisos de ataque). El elemento adecuado ayuda (débil ×1,5, resiste ×0,75) y combinar estados ayuda más: congelar y romper hace ×2 (`nucleo/dano.gd`). Los jefes de la demo son dos: el **Xigantón** (cueva de Terra Fina) y el **Canouro**. El combate del gólem está por definir.

## Progresión decidida

- **Elementos por historia**: fuego en la cueva, agua en Monte Sumicio (cofre legendario de Marimanta), tierra en la Torre da Hedra.
- **Glifos** en la ruta: la cueva da flecha, haz y muro (y raido, sin sitio decidido); rebote en Bosque 01, buscar en Bosque 02, suelo y Carga en Bosque 03 (`Niveles.HECHIZOS_RUTA` y los cofres de cada mapa).
- **Huecos por página**: se empieza con 2; el tercero lo da el cofre del Xigantón.
- **Mejoras** (vida, tinta, pigmentos) por recetas con ingredientes; la ropa sale de cofres y misiones.
- **Tinta**: se empieza con 100 y el tope es 300 (`nucleo/tinta.gd`).
- **Primer libro**: capacidad para 4 elementos; un libro nuevo llega más adelante, sin decidir cuándo ni con qué elementos.

## Documentos que mandan

**Primero `docs/DECISIONES_VIGENTES.md`** (lo decidido hoy) y `docs/RUTA_DEMO.md` (la ruta de la demo). Además: `ARQUITECTURA.md` (el presente), `docs/DISENO_FUTURO.md` (lo que se quiere), `docs/PLAN_VFX_ELEMENTOS.md` (VFX y estado del mundo), `docs/PROPIETARIOS.md` (quién toca qué), `docs/CONTEXTO.md` (cómo se trabaja).
