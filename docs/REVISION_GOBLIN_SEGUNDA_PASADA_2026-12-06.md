# Goblin guerrero: segunda pasada

Respuestas recibidas: seis clips aceptados (Die, Levantarse, Mixamo_GritoGuerra, Running, SwordParryBackward001 y Walk002), dos descartados por no usarse en el guerrero (Mixamo_Disparar y Mixamo_TensarArco), tres con cambios (Idle002, LeftSlash y ManoQuemada) y dos aún pendientes (Drowning y Empujado). El catálogo visual añadido por otra sesión también contiene SlapReaction: se conserva para revisar.

Cambios aplicados exclusivamente a goblin_warrior_chibi:

- Agarre de porra: giro adicional de −90° alrededor de Y de la mano, misma posición del mango. Elegido comparando seis orientaciones renderizadas con la marca roja enviada por Pablo; apunta hacia delante/lado bajo en lugar de quedar sobre el hombro. Está en Equipo3D y afecta al arma en todos los clips del guerrero; los otros personajes conservan su agarre.
- LeftSlash: muñeca derecha limitada a 60° respecto al reposo (aviso inicial 178,87°), antebrazo acercado un 20% al reposo y elevación de la cadera necesaria para evitar el hundimiento del apoyo respecto a Idle. Se conservan duración, marcas del golpe y movimientos del resto de clips.
- ManoQuemada: nueva sacudida a 3 Hz desde la pose inicial de Idle002, con movimiento moderado del brazo, antebrazo, muñeca izquierdos y torso. Conserva los 1,2 s y regresa a la misma pose inicial. Sustituye la sacudida de 9 Hz y giro grande de muñeca anteriores, solo en este personaje.
- Acercamiento: la IA reproduce Walk002 durante persigue. El avance físico pasa de carrera a marcha, calculado para el clip nuevo (aproximadamente 0,312 u/s a ritmo 1,1 sin modificadores). Mantener la velocidad anterior de carrera con ese paso habría causado deslizamiento o una reproducción demasiado acelerada. Patrulla, búsqueda, retorno y otros personajes conservan su comportamiento.

La zancada de Walk002 es 0,378 u/ciclo en la escala de la tabla del juego: medida por la velocidad del pie durante apoyo, normalizada respecto a Walking (0,820 / 1,014 × 0,467). El script de medida guarda los resultados en output/revision_goblin_r2/paso.log.

Las bibliotecas de animación se duplican antes de sustituir los dos clips para no afectar al espadachín, que comparte modelo. Los tres casos corregidos pasan una vez a Pendiente con historial, comentarios y ángulos conservados. Las descartadas quedan ocultas, sin borrar recursos ni decisiones. El modo de revisión visual conserva las incorporaciones de otra sesión e incluye los casos corregidos aunque no estuvieran en su catálogo original.

Prueba de correcciones: recursos de los otros 17 clips conservados, duración de los dos clips cambiados intacta, muñeca a 60°, hundimiento residual máximo medido de 0,38 mm, retorno exacto de ManoQuemada a Idle002, giro de arma y selección de Walk002 en el grafo reducido con reproducción a ritmo físico. Comparativas de Idle002, LeftSlash y ManoQuemada renderizadas e inspeccionadas. Prueba del laboratorio con copia aislada de las respuestas reales: tres casos corregidos visibles con historial y estados aceptados/descartados ocultos. Cero fallos en ambas.

Evidencias y copia de respuestas previas en output/revision_goblin_r2. Las correcciones requieren una nueva validación visual; los avisos del laboratorio y el catálogo a ojo describen la versión anterior hasta que se vuelva a revisar.

Regresiones adicionales: prueba_estados_anim y prueba_escudo_goblin terminan con FALLOS: 0. La prueba existente del escudo avisa al cerrar de 7 objetos y 2 recursos aún en uso; no ocurre en las dos pruebas nuevas de revisión y se deja reflejado en su registro.
