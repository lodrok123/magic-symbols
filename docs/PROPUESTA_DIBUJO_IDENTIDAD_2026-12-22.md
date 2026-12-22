# El dibujo como identidad: que se entienda y que salga del libro (22/12/2026)

Pedido de Pablo (chat, 22/12): qué mejoras añadir para ganar claridad y reforzar la identidad del juego, el dibujo. **Estado (22/12, más tarde):** Pablo eligió el nombre del hechizo en las tres páginas y dijo que sí a reforzar la identidad. Hecho para jugar con `tools/probar_identidad_dibujo.cmd`; la ruta que pide reescribir va aparte, en `PROPUESTA_RUTA_REESCRIBIR_2026-12-22.md`. Lo demás de claridad no está aprobado. Lo que sigue es la propuesta original. Sigue a `PROPUESTA_DIBUJO_SATISFACTORIO_2026-12-21.md`, ya montada y sin jugar.

## 1. Lo que pasa hoy

La tanda anterior arregló el momento de dibujar. El problema que queda es que **el dibujo solo existe dentro del libro**:

- **Las tres páginas de abajo enseñan solo el sello** (`page_hud.gd:141-145`). Hasta el Canouro solo hay fuego, así que las tres salen iguales aunque lleven hechizos distintos. Solo la página activa dice su nombre.
- **Al lanzar sale un círculo dorado con 12 marcas genéricas** (`tinta_conjuro_3d.gd`, `marcas = 12`). No son tus runas.
- **Una runa nueva la escribe el juego por ti.** El cofre legendario la deja puesta en una página (`Grimorio.equipar_glifo_nuevo`).
- **La misma runa tiene dos nombres.** En la lista del libro es «Viaja» y en el nombre del hechizo es «Flecha».
- **Se dibuja poco después del principio.** De 47 partidas de más de 4 minutos, en 24 no se vuelve a dibujar pasados 2 minutos del primer trazo. La receta más usada se lleva el 62 % de los lanzamientos (mediana).

Las cifras salen de 79 registros entre el 22/11 y el 21/12, 15,8 h, 438 trazos y 1.359 lanzamientos. Son orientativas: el filtro que quita las pruebas automáticas es aproximado, y muchas partidas son niveles de prueba de una sola mecánica.

## 2. Ideas

| # | Idea | Qué se ve | Gana | Coste |
|---|---|---|---|---|
| 1 | **Las páginas de abajo enseñan tu hechizo** | Cada página lleva tu sello en el centro y tus glifos alrededor, con tu letra | Claridad | Bajo |
| 2 | **Un solo nombre por runa** | «Flecha» en la lista, en los avisos y en el nombre del hechizo. Con las categorías ya decididas (MS-530) | Claridad | Bajo |
| 3 | **Lanzas lo que has escrito** | El círculo sobre el libro lleva tus runas en vez de las marcas genéricas, igual de tenue que ahora | Identidad | Bajo-medio |
| 4 | **La runa nueva la dibujas tú** | Al abrir el cofre, la runa aparece en punteado y la repasas para aprenderla. No se puede fallar. La primera, en la cueva, hace de tutorial (MS-74) | Las dos | Medio |
| 5 | **La runa aparece donde actúa** | Ya pasa con Rebote. Ampliarlo a Buscar cuando tuerce el vuelo y a Muro cuando se planta | Claridad | Medio |
| 6 | **El mundo está escrito con las mismas runas** | Trazos gastados en ruinas, cofres y piedras. La magia de los enemigos, con otra tinta | Identidad | Medio-alto |
| 7 | **El libro recuerda tus hechizos** | Cada receta que lanzas por primera vez queda anotada con tu letra. Sirve de guía para volver a dibujarla, no de botón | Identidad | Medio |
| 8 | **La ruta pide reescribir** | Cada nivel tiene al menos un sitio donde lo que llevas no es lo mejor y se ve antes de llegar | Identidad | Medio, en niveles |

## 3. Orden

1. **Ideas 1, 2 y 3.** Usan lo que ya hay (la letra de la jugadora se guarda desde el 21/12) y se ven en cada lanzamiento.
2. **Idea 4.** Es el mejor momento del juego para que dibujar importe. Toca la ceremonia del cofre, que Pablo dio por buena el 6/12 con idea de pasarla más adelante al libro de verdad (MS-333).
3. **Idea 8, con una partida de la ruta entera delante.** Es la que más pesa: si no hace falta reescribir, el dibujo es solo una pantalla bonita. Las recetas posibles tienen que caber en los glifos y huecos de ese punto.
4. **Ideas 5, 6 y 7**, después.

## 4. Riesgos

- **Idea 1:** el círculo mide 12 px de radio. Con sello y tres glifos hay que agrandarlo o no se lee.
- **Idea 3:** Pablo pidió el destello dorado «mucho más sutil» (9/12). Se cambia el dibujo, no la intensidad.
- **Idea 5:** demasiadas runas en pantalla ensucian el combate. Solo una y un instante, como Rebote.
- **Idea 6:** el criterio de puzles (21/12) deja fuera los objetos mágicos que no se intuyen. Las runas del mundo ambientan o recuerdan un trazo; no son la solución de un puzle.

## 5. Lo que no haría

Sigue valiendo lo del 21/12: sin imán, sin nota por dibujar bien, sin límite de tiempo y sin elegir recetas de una lista. Tampoco haría obligatorio dibujar en mitad del combate: el libro ya se puede abrir ahí (4/12) y se usa poco (32 de 438 trazos, contados por los avisos de inicio y fin de combate).
