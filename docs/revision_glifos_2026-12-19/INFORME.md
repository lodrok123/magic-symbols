# Revisión de glifos: choques de trazo y chuleta (19/12/2026)

Pablo (chat, 19/12): «Revisa todos los glifos simulalos para ver que no haya posiciones conflictivas. Tambien revisa que la chuleta se corresponde con los trazos reales.»

## 1. Choques entre trazos (plantillas)

- `herramientas/prueba_trazos_rectos.gd` pasa entera: ni en los elementos ni en los sellos hay dos plantillas dentro de la tolerancia la una de la otra. La separación mínima es de 3 pasos en los elementos y de 4 en los sellos.
- **Carga (⧖ retardo) no tiene trazo**: hoy no se puede dibujar. Probé tres candidatos contra los sellos:

| Trazo de Carga | Choques | Simulación (giro ≤ 8°) |
|---|---|---|
| `R,DL,R,UL` (el reloj de arena de un trazo, como el PNG) | **choca con el Pulso (ᚱ raido)**: al ser cerrado se prueba desde cada esquina y una cae a 1 paso por tramo de la R | — |
| `R,DL,R` (una Z: barra, diagonal, barra) | ninguno, separación 4 | 45/54 bien |
| `R|R|DR|DL` (dos barras y la X, como el PNG) | ninguno, separación 4 | 33/54 bien (cuatro trazos, lento en combate) |

## 2. Simulación con la forma de la runa (no con la tabla)

`sim_glifos.gd` (scratchpad): cada runa con las proporciones de su PNG, girada (−15° a 15°), estirada, con temblor suave, esquinas redondeadas y trazos en cualquier orden y sentido; 90 dibujos por glifo.

- **Pocas confusiones** (se acepta otro glifo): casi todas con el giro de 15°.
  - Elementos: tierra ↔ viento ↔ agua (tierra 10 de 90, viento 7, agua 4) y fuego → rayo (2).
  - Sellos: pulso ᚷ → suelo o perforar (4), flecha → barrera (1).
- **Lo que peor se lee es el Pulso (ᚱ raido)**: 27 de 54 con giro pequeño. El ojo de la R tiene diagonales de unos 34°, cerca del límite entre «R» y «DR» (22,5°), y se lee como horizontal. Es el glifo de la cueva opcional.
- Los rechazos (no se acepta nada y sale «se parece a…») vienen sobre todo del temblor; no son choques.

## 3. La chuleta frente a los trazos reales

Los PNG de las runas (`art/ui/glyphs`) coinciden todos con su trazo de `TrazosRectos`. **Lo que no coincide es el dibujo de la chuleta** (notas del personaje, `LibroRojo._dibujar_notas`, y la chuleta mínima de la zona de trazado), que pinta la guía con `TrazosRectos.guia_polilineas`. Ver `guias.png`: runa a la izquierda, chuleta a la derecha.

- **Glifos de varios trazos**: cada trazo se centra en su propia caja y se cruzan en el centro.
  - **Buscar (ᚨ)** sale igual que **hielo** (las dos ramas se pintan una encima de la otra).
  - **Copias (ᚠ)**: también una sola rama, cruzando el palo.
  - **Suelo (ᛒ)**: los picos atraviesan el palo; no se reconoce la B.
  - **Perforar (ᚦ)**: el pico cruza el palo.
  - **Altura (ᛏ) y permanencia (ᛉ)**: el tejado o la V caen a media altura, no arriba.
- **Diagonales demasiado cortas**: cada tramo mide 1, también los diagonales. Así **rebote (ᛞ)** no cierra y sale deformado, y el brazo del **agua** es tan largo como el palo.
- El libro antiguo (`spellbook.gd`) ya no pintaba la guía de los de varios trazos por esto; las notas del libro nuevo sí lo hacen.

**Arreglo propuesto**: que la guía se dibuje con la geometría de la runa (una tabla de polilíneas por glifo, con el punto de inicio y la flecha), o al menos que los diagonales avancen un paso en x y otro en y y que las ramas salgan del palo.

## 4. Otras cosas vistas

- **Vuelve (ᛃ retorno)** no tiene PNG y su trazo provisional (`DL,DR`) es el del fuego. No chocan porque elementos y sellos se leen aparte, pero en la chuleta se ven iguales.
- **Posición** no tiene runa ni trazo (tarjeta en «Por hacer»).

## 5. Arreglado (19/12, Pablo: «Sí, arréglala»)

- `TrazosRectos.GUIA_RUNAS`: la geometría de cada runa, copiada de su PNG, en el orden y el sentido de su trazo; la clave es el texto del trazo. Si un trazo cambia, vuelve a la guía genérica, que ahora avanza los diagonales en rejilla para que las figuras cerradas cierren.
- La punta de la flecha no pasa de un tercio del trazo, para que no tape las ramas cortas.
- Lo usan todos los sitios que pintan la guía: notas del libro, cuaderno de runas, chuleta mínima, práctica y ceremonia del cofre legendario.
- Comparación en `chuleta_antes_ahora.png`.
- Pruebas: `prueba_trazos_rectos` 70/70, con tres comprobaciones nuevas (cada runa se lee como su trazo, todas tienen runa, ningún trazo se pinta encima de otro); `prueba_libro_rojo` 81/81; `prueba_lanzamiento_rapido` 68/68. `prueba_asistencia` tiene 3 fallos de los trazos parciales del reconocedor antiguo ($P), que no usa la guía.

