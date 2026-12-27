# El aspecto del apuntado

> Puesto al día el 27/12/2026 contra el código y DECISIONES_VIGENTES.

- **Código:** `presentacion/apuntado_3d.gd` (`Apuntado3D`), montado por el Lanzador en `magia/lanzador/lanzador_apuntado.gd`
  (`_crear_marcadores` / `_pintar_previsualizacion` / `_poner_cursor`).
- **Prueba:** `herramientas/prueba_apuntado.gd`.
- **Fotos** (del 28/10): `docs/capturas/apuntado/antes/` y `despues/`.

## Qué hace

- **El cursor.** Mientras se apunta, el ratón es una **retícula del color del elemento** (anillo, cuatro marcas y un punto,
  con contorno oscuro); en rojo y con X si no se lanzaría. Al salir vuelve el del sistema.
  - Es un cursor del sistema (`Input.set_custom_mouse_cursor`), así que va sin retraso.
  - Solo se cambia cuando cambia el color o el estado (`Lanzador3D.cursor_puesto`).
- **El recorrido real.** El vuelo en seco (`HechizoVivo.prever`, que guarda los puntos en `caminos`) se dibuja como una
  **cinta con galones que avanzan** hacia donde va. Se para donde choca, se dibuja una vez por copia y marca los rebotes.
  Los hechizos no caen (`Hechizo.GRAVEDAD_EN_HECHIZOS` = false), así que vuelan rectos.
- **La sombra punteada** en el suelo, cuando el recorrido va por el aire.
- **Una retícula** donde acaba cada recorrido. Con varias copias, más pequeñas.
- **El haz** (glifo Haz, con cualquier elemento que haga haz) dibuja su recta de la mano a la punta.
- **Las casillas que se ocuparán**, con la misma geometría con la que se lanza. Lo que nace y se queda enseña además un
  **fantasma**: una cúpula translúcida por casilla, con la textura viva de su elemento y el alto real. Sale de
  `PrevisionHechizo.ultimo_recorrido.volumenes`. No es el VFX real, es su silueta. Un proyectil o un haz no dejan fantasma.
- **El anillo de alcance** (3 casillas, `ALCANCE_ORIGEN`), de guiones que giran despacio, solo con lo que nace donde
  apuntas (sólidos quietos y Posición). No es el alcance de la flecha ni del haz, que miden 4 casillas. Con un sólido,
  si se apunta más lejos el origen se queda en el borde.
- **Posición** (ᛜ) también permite apuntar a los pies (`Lanzador3D.POSICION_BAJO_PIES`, encendido; se prueba con
  `tools/probar_posicion_pies.cmd`).
- **«No se puede»** (un sólido que no cabe, o fuera de alcance): todo en rojo rayado, una retícula con X y el motivo
  escrito encima, **antes** de soltar.
- Colores propios del indicador (`Apuntado3D.COLORES`), más vivos que los de las runas, y contorno oscuro en todo. Todo
  late suavemente. Los nodos se reutilizan: pintar cada fotograma no crea nada.

El indicador no añade reglas: el recorrido es el mismo vuelo que luego ocurre.

## Para el playtest

- La velocidad de los galones (`CODIGO_CINTA`, `TIME * 1.4`) y el pulso (`sin(TIME * 4.0)`): si cansan, se bajan.
- El grosor de la cinta (`ANCHO_CINTA`, 0,26 u) y de la retícula con la cámara de juego.
- Con varias copias en el mismo sitio las retículas se solapan aunque sean pequeñas.
- El cursor, a tamaño real (`TAM_CURSOR`, 48 px): si se ve pequeño, se sube.
- La fuerza del fantasma (`CODIGO_FANTASMA`: alfa 0,06 + 0,5 × textura + 0,55 × borde). El agua y el viento son los que
  menos textura enseñan.
