# Magic Symbols: GDD corto

Lo que el juego quiere ser, en dos páginas. Si algo no está decidido, dice «sin decidir». Puesto al día el 31/12/2026. El detalle técnico está en `ARQUITECTURA.md`.

## Qué juego es

Un juego de puzles y aventura en 3D, con una elfa maga, donde dibujas sellos y glifos en un libro para lanzar hechizos que cambian el mundo.

## Referencias

| referencia | qué se toma |
|---|---|
| *Magicka* | combinar elementos |
| *Witch Hat Atelier* | que dibujar importe |
| *Echoes of Wisdom* | el hechizo deja algo en el mundo que se usa |
| *Link's Awakening* | estética chibi y pastel |
| *Wizard of Legend* | anticipación, impacto, hitstop, residuo |
| *Kena* | efectos con silueta y color con intención |
| *Noita* | el elemento cambia el estado del suelo y se propaga |

## Pilares de diseño

1. **Datos, no código.** Un elemento, un glifo o un nivel es una fila de datos; las reglas se leen de tablas.
2. **Las combinaciones de glifos emergen.** Cada glifo aporta lo suyo y la receta terminada se interpreta. La única tabla de combinaciones es la de dos sellos.
3. **Solo entra lo que da opciones nuevas al jugador.** Un sistema que no abre jugadas no entra, aunque sea bonito.

## Bucle de juego

Se abre el libro, se dibuja un sello y glifos en una página y se cierra. Con las teclas `1`–`4` se apunta esa página y, al soltar, el hechizo sale **desde la jugadora**. Con el libro abierto el tiempo va al 30 %; apuntando, al 70 %. Mantener la tecla más de 0,8 s sobrecarga el hechizo: más potencia por más tinta.

El elemento cambia el mundo (moja, hiela, quema, electrifica) y ese cambio abre el paso o gana el combate.

## La demo

Cueva de Terra Fina → Bosque 01 → Bosque 02 → Monte Sumicio → Bosque del Guardabosques, con la cabaña → Cueva del Canouro, jefe final. Hechizos de cada nivel, salidas y final: `docs/RUTA_DEMO.md`.

## Sistema de hechizos

- **Seis elementos base**: fuego, agua, tierra, rayo, hielo y viento. **Dos sellos en una página** se combinan:

| pareja | resultado |
|---|---|
| fuego + tierra | magma |
| agua + tierra | naturaleza |
| agua + viento | hielo |
| fuego + viento | rayo |
| fuego + agua, tierra + viento | se anulan: no se lanza nada |

- **16 glifos** en `nucleo/sigils.gd`: haz, muro, altura, flecha, barrera, repetición, rebote, crecer, permanencia, pulso, perforar, retorno, buscar, carga, suelo y posición (experimental). En la demo hay siete.
- La **materia** del elemento decide cómo se ejecuta: sólido (bloque), líquido (agua simulada), plasma (zona que daña), energía (descarga) y gas (empuje).
- Una sola entrada de daño y de tinta (`nucleo/dano.gd`).
- La regla visual madre: el glifo manda la forma y el elemento manda el material y la microanimación.

## Estados del mundo

El suelo se moja, se hiela, se quema, se electrifica, se llena de escombro o de vapor; la hierba brota y arde; el agua se congela y se evapora. Cada estado tiene reloj y los personajes también se mojan, arden o se congelan. Tabla completa: `docs/ESTADOS_SUELO.md`.

## Enemigos

- **Goblins**: guerrero (a veces con escudo), arquero, asesino y chamán.
- **Criaturas**: limo, gólem, loberno, verraco, gatopedro, mouros espectro y Santa Compaña.
- **Jefes**: elemental del bosque, Coca y Canouro, el final de la demo.

Comparten `enemigos/combate_3d.gd`: vida, debilidades, estados, empuje y avisos de ataque. El elemento adecuado ayuda (débil ×1,5, resiste ×0,75) y combinar estados ayuda más: congelar y romper hace ×2.

## Progresión decidida

- **Sellos por historia** (Pablo, 24/10). Fuera de la demo, qué sello da cada zona está sin decidir.
- **Glifos** en cofres legendarios.
- **Mejoras** (vida, tinta, pigmentos) por recetas con ingredientes; la ropa sale de cofres y misiones.
- **Tinta**: se empieza con 100 y el tope es 300.
- **Libro**: el primero admite 4 elementos y 6 glifos; en la demo, 4 y 7 de forma provisional. Tres páginas y una cuarta en el Bosque del Guardabosques. Un libro nuevo llega más adelante, sin decidir cuándo.

## Sin decidir

- La inclinación de la cámara: 45° está en prueba desde el 27/11 (antes, 60°).
- Los bosques 01 y 02 de la demo son provisionales.
- Dónde habla la maga.
- Las preguntas abiertas de la demo están en la lista «Decide Pablo» del tablero; el resto de ideas, en `docs/DISENO_FUTURO.md`.
