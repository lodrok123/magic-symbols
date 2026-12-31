# Páginas del libro: de 3 a 4 en la demo, y cómo llegar a 16 (29/12/2026)

Pablo: «aumentar las páginas disponibles a 4 en la demo cerca del final. Buscar alternativas para escalar en un futuro el concepto, ya que posiblemente necesitemos escalarlo a al menos 16».

## Qué queda hecho

- **El libro admite 16 páginas.** `Grimorio.PAGES` pasa de 3 a 16 y es el tope del libro. Las que se usan las sigue diciendo `Repertoire.pages_available()`: sin progresión, 3.
- **Hay tecla 4.** Acción `pagina_4` (`project.godot` y `Controles.ACCIONES`). Con 3 páginas no hace nada.
- **La demo da la cuarta página en Monte Sumicio** y la mantiene en Gondemunde y el tránsito al pantano. Está en `Niveles.HECHIZOS_RUTA["MonteSumicio"] = {"paginas": 4}`; para moverla a otro nivel se cambia de clave. En la nube iba en el Guardabosques, que ya no está en la ruta. **El nivel lo eligió Claude el 31/12**: es donde llega el agua, y con un segundo elemento es cuando faltan páginas.
- **Al volver atrás no se pierde nada:** si la cuarta ya tiene algo escrito, sigue ahí en los niveles anteriores.
- **En la ruta, una hoja de grimorio no adelanta la cuarta página** (`Repertoire.tope_paginas`). El cofre de la Cueva de Terra Fina da `hoja_grimorio:1`; hasta hoy tampoco hacía nada, porque el libro acababa en 3.
- **La partida no guarda las páginas vacías del final** (con un mínimo de 3), en lugar de 16 huecos.
- **Con más de 4 páginas el libro se parte en capítulos de 4** (alternativa A, abajo). Es la base que ya funciona. Con 4 o menos no se nota.

## El problema al crecer

Hay cuatro teclas de página (1-4) y cuatro pestañas en el HUD. Con 16 páginas hay que decidir tres cosas:

1. Cómo se **lanza** en combate una página que no tiene tecla.
2. Cómo se **encuentra** una página entre 16 dentro del libro.
3. Qué enseña el **HUD** sin tapar la pantalla.

## Alternativas

| | Idea | Lanzar en combate | Encontrar en el libro | Coste | Riesgo |
|---|---|---|---|---|---|
| **A** | **Capítulos de 4** (hecho) | 1-4 lanzan las del capítulo de la página abierta | Pestaña con 4 números y dos flechas; Q / E pasan página | Hecho | Cambiar de capítulo en combate obliga a abrir el libro |
| **B** | **Biblioteca y cinto** | 1-4 lanzan 4 páginas «marcadas»; las otras 12 son archivo | Índice a doble página con las 16 en miniatura | Medio | Hay que enseñar a marcar |
| **C** | **Rueda** | Mantener una tecla abre una rueda con todas y el tiempo al 30 % | La misma rueda | Medio | 16 sectores son pequeños; con mando va mejor que con ratón |
| **D** | **Más teclas** | 1-8, o Mayús + 1-4 | Pestañas por filas | Bajo | La mano izquierda ya lleva WASD, Q, E, R, F, G, C |
| **E** | **Tomos** | Cada tomo tiene sus 4 páginas; se cambia de tomo fuera de combate | Un tomo por zona o por elemento | Alto | Es contenido, no solo interfaz |

## Recomendación

**B sobre A.** Las 16 páginas son la biblioteca y 4 de ellas van al cinto. Motivos:

- En combate solo hay que recordar cuatro teclas, las de hoy.
- Los puzles piden muchos hechizos preparados, y el combate pide pocos y a mano. B separa las dos cosas.
- A ya da el recorrido del libro (Q / E, pestaña, capítulos); B solo añade «marcar esta página para la tecla N» y un índice.

Lo que faltaría para B, por orden:

1. Un campo `cinto` en la partida: cuatro índices de página. `Grimorio.pagina_de_tecla()` lo leería en lugar del capítulo; es el único sitio que hay que cambiar.
2. En el libro, un gesto para marcar: pulsar 1-4 **manteniendo** una tecla, o un botón en la cabecera de la página.
3. El índice a doble página: las 16 con su nombre y el color de su sello.

C puede añadirse después para mando sin tocar lo anterior. D y E no los recomiendo: D gasta teclas que la mano no alcanza y E es una decisión de diseño de niveles.

## Qué mirar

- Captura con 10 páginas (se regenera, no va en git): `docs/capturas/libro_gamefeel_2026-12-29/14_diez_paginas_capitulo_2_y_notas_de_sellos.png` (pestaña con flechas) y `17_hud_capitulo_2.png` (HUD con los puntos de capítulo).
- Para probar 16 en el juego: `Repertoire.max_pages = 16` fuera de la ruta de la demo.
- Prueba: `herramientas/prueba_libro_gamefeel.gd`, casos P1-P7.

## Decisiones que tocan a Pablo

1. **¿La cuarta página llega con el nivel o con un cofre?** Hoy llega al entrar en Monte Sumicio, sin aviso. La otra opción es que sea la recompensa de un cofre (la hoja de grimorio) colocado en ese nivel.
2. **¿Un aviso al recibirla?** No hay ninguno: la pestaña 4 aparece en el HUD y en el libro.
3. **¿A o B para el juego completo?**
