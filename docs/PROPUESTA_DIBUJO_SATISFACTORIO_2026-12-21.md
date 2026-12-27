# Que dibujar hechizos dé gusto sin perder el control (21/12/2026)

> **HISTÓRICO (27/12/2026).** Documento de su fecha: describe el proyecto como era entonces y puede contradecir lo de hoy. Lo que vale está en `docs/DECISIONES_VIGENTES.md` y en el código. Se conserva porque el código lo cita como origen de sus decisiones.

> **Hecho (21/12/2026):** Pablo pidió las tres tandas y están en el juego, pendientes de jugar. Para probarlo: `E:\magic-symbols\tools\probar_dibujo.cmd`. Qué cambió exactamente: última entrada de `docs/DIARIO.md` sobre el dibujo.

Pedido de Pablo (chat, 21/12): definir qué mejorar para que dibujar y configurar hechizos, que es la identidad del juego, se sienta satisfactorio sin perder el control. **Propuesta: no se ha cambiado nada en el juego.**

**De dónde sale:** el código del libro verde (`presentacion/ui/libro_rojo.gd`), el reconocedor (`nucleo/trazos_rectos.gd`) y los registros de 79 partidas entre el 22/11 y el 21/12: 15,9 h y 438 gestos. Las partidas se separan de las pruebas automáticas con un filtro aproximado (más de 90 s y nunca dos gestos en menos de 0,75 s), así que las cifras son orientativas. No he jugado ni abierto el juego para esto.

## 1. Qué pasa hoy

| Medida | Valor |
|---|---|
| Gestos que el libro rechaza | 114 de 438 (26 %) |
| Glifos rechazados | 30 % (35 % desde el 8/12) |
| **Flechas rechazadas por un gancho corto** | **39, frente a 80 aceptadas: falla 1 de cada 3** |
| Tiempo entre el sello aceptado y el primer glifo | 4,3 s de mediana |
| Espera fija tras cada gesto | 0,75 s |

1. **La flecha falla por un detalle.** Es `gancho, palo, gancho`. Si un gancho sale corto, el libro lo toma por temblor, lee `DR,U` o `U,DR` y rechaza el gesto. Es un tercio de todos los fallos.
2. **El libro verde perdió cosas que el antiguo (`spellbook.gd`) tenía:** cerrar el gesto al soltar, enderezar el trazo mientras se dibuja, el sonido de pluma según la velocidad y la mano que escribe. El código sigue en el repo.
3. **Tu trazo desaparece.** Al aceptarlo se borra de la izquierda y una runa de imprenta se escribe sola a la derecha (0,55 s). Lo que queda en la página no es lo que dibujaste.
4. **Tras el sello hay que hacer clic en un hueco.** Entre glifos el libro ya salta solo al siguiente, pero del núcleo al primer hueco no.
5. **Un trazo algo torcido debilita el hechizo sin decirlo.** Lo que dura el hechizo baja hasta un 30 % según la calidad del peor trazo de la página (`Hechizo.construir`, `Sigils.quality_factor`). El libro no lo muestra.

## 2. Reglas para no perder el control

- La tinta sale siempre de la punta del cursor. Nada de imanes mientras se dibuja: la limpieza llega al soltar.
- Dibujar bien se celebra; dibujar regular no se castiga.
- Ninguna animación bloquea el siguiente trazo.
- Cuando el libro falla, dice en qué tramo.

## 3. Ideas

### Tanda 1 · Que obedezca

| # | Idea | Cómo | Coste |
|---|---|---|---|
| 1 | La flecha vale con un gancho corto | `OTRAS_FORMAS_SELLOS["flecha"] = ["DR,U", "U,DR"]`. Simulado fuera de Godot sobre los registros: los rechazos de glifos bajan del 30 % al 14 % y ningún glifo aceptado cambia. Solo se acerca a retorno, que no está en la demo | Bajo |
| 2 | Fuego redondeado | Añadir `DL,D,DR` a las formas del fuego: 6 de los 32 sellos rechazados, sin choques con los demás elementos | Bajo |
| 3 | Cerrar al soltar | Reconocer al levantar el ratón si ningún glifo **conocido** puede seguir desde ahí. Unos 8 de cada 10 gestos aceptados se ahorran los 0,75 s; las rayas esperan solo cuando ya se tienen glifos de varios trazos | Bajo |
| 4 | Del sello al primer hueco, solo | Al aceptar el sello, el destino pasa al primer hueco libre, como ya ocurre entre glifos | Bajo |
| 5 | Toda la página izquierda vale para dibujar | Hoy un trazo que empieza fuera del círculo se ignora sin aviso | Bajo |
| 6 | La calidad deja de restar duración | Factor 1 siempre. La limpieza del trazo pasa a verse y oírse (idea 9) | Bajo |

### Tanda 2 · Que dé gusto

| # | Idea | Cómo | Coste |
|---|---|---|---|
| 7 | Tinta viva | Grosor según la velocidad, tinta húmeda que se seca y sonido de pluma mientras se arrastra (`pluma_bucle` ya existe). La mano con la pluma, opcional | Medio |
| 8 | **Tu trazo se convierte en la runa** | Al soltar, tu trazo se endereza (0,12 s) y vuela a su hueco (0,25 s). Se puede empezar el siguiente sin esperar | Medio |
| 9 | El conjuro despierta | Cada glifo añade una nota al acorde del elemento y enciende su parte de la rueda. Un trazo limpio deja un brillo extra, sin ventaja de juego | Medio |
| 10 | El fallo enseña | Encima de tu trazo sale la runa a la que se parecía, con el tramo que falló en rojo: «al segundo gancho le falta largo» | Medio |
| 11 | Tu letra se queda | La página guarda tu trazo enderezado en vez de la runa de imprenta: tu libro es distinto al de otra persona | Medio |

### Tanda 3 · Que configurar se entienda

| # | Idea | Cómo | Coste |
|---|---|---|---|
| 12 | Ver el hechizo antes de lanzarlo | Una cuadrícula pequeña bajo la rueda con las casillas que alcanza. Al añadir un glifo, lo nuevo parpadea y sale una línea: «flecha: +1 casilla, +2 de tinta». Los datos salen del mismo `Hechizo` que se lanza (amplía MS-197) | Medio-alto |
| 13 | Probar antes de escribir | Con el ratón sobre un glifo de las notas, la cuadrícula enseña cómo quedaría | Medio, tras la 12 |
| 14 | De la página a la mano | Al cerrar con T, la runa encendida pasa al libro 3D de la jugadora y de ahí al dedo, que es el gatillo (decidido el 9/12) | Medio |

## 4. Lo que no haría

- **Imán o autocompletado mientras dibujas:** quita la sensación de que lo has hecho tú.
- **Nota o daño según lo bien que dibujes:** castiga a quien tiene peor pulso y premia ir lento.
- **Límite de tiempo al dibujar:** la pausa del libro es la mitad del control.
- **Elegir recetas de una lista:** resuelve el coste quitando la identidad.

## 5. Por dónde empezar

Tanda 1 entera y las ideas 7 (solo el sonido) y 8. Con eso cambia lo que más se repite: cuesta menos, responde al momento y lo que dibujas es lo que queda. Después, una partida tuya y volver a medir:

| Medida | Hoy | Objetivo |
|---|---|---|
| Glifos rechazados | 30 % | menos del 10 % |
| Del sello al primer glifo | 4,3 s | menos de 2,5 s |

## 6. Riesgos y sin comprobar

- Las formas nuevas de flecha y fuego están simuladas con las secuencias guardadas, no con el reconocedor de Godot. Falta pasar `prueba_trazos_rectos` y dibujarlas a mano.
- Permanencia (Ruinas 02) tiene un segundo trazo parecido a la flecha corta. Con ese glifo ya conocido, el cierre al soltar tiene que esperar en ese caso.
- La idea 6 cambia una regla de hechizos: la decide Pablo.
- El ojo de la ᚱ (Pulso) se lee mal por otra causa y ya tiene su tarjeta.
