# Jugadora: tercera pasada

Las respuestas de la segunda pasada dejan 28 clips con avisos aceptados y cuatro que requieren cambios. Mixamo_CastArea1 ya está aceptada. Las cuatro revisiones nuevas se guardan en la versión 2 de correcciones_revision_jugadora.gd; las seis correcciones aceptadas mantienen la versión 1. Los otros clips conservan sus curvas.

| Clip | Cambio a partir del comentario nuevo |
|---|---|
| agacharse | Gira progresivamente las palmas en sentidos opuestos sobre el eje de los dedos durante el gesto de levantar una tapa, con retorno al finalizar. |
| cargar_idle | Separa las manos 14 cm hacia fuera como objetivo de la cadena de brazos, manteniendo su altura, para dejar más espacio a la cabeza. |
| CastOneHandFront | Suaviza el movimiento de brazo y mano derechos con ventana de 467 ms, reduce la torsión axial del antebrazo, neutraliza más la muñeca derecha y separa ambos brazos con objetivos de 12 cm hacia fuera. |
| CastOneHandGround | Separa el brazo izquierdo con un objetivo de 12 cm hacia fuera, conservando las correcciones anteriores de muñecas y brazo derecho. |

La cadena de dos huesos limita el alcance a la longitud del brazo; los objetivos de desplazamiento no garantizan esa distancia exacta si el brazo ya está extendido. Las duraciones y marcas de acciones se conservan. Se conserva el plano previo del codo al separar los brazos de los conjuros, para reducir cambios de orientación del libro.

La prueba de regresión compara todas las pistas contra una copia congelada de la versión 1 en herramientas/datos_pruebas/correcciones_jugadora_v1.gd: solo cambian los cuatro clips señalados. Las pruebas del laboratorio usan una copia aislada de las respuestas reales y comprueban cuatro casos pendientes, dos decisiones previas archivadas y ocultación al aceptar. Pruebas numéricas y de laboratorio: cero fallos. Comparativas renderizadas en output/revision_jugadora_r3.

Al abrir de nuevo el laboratorio, los cuatro casos aparecen como Pendiente y tercera pasada. Se conservan comentarios, ángulos de cámara y las dos decisiones anteriores. Los avisos visibles siguen siendo los de la medición inicial; el usuario debe confirmar si las nuevas curvas resuelven la naturalidad del movimiento.

Cierre de la revisión: Pablo ha aceptado los cuatro casos de la tercera pasada. Las 32 animaciones de jugadora_intermedia con avisos iniciales tienen estado Validada (1); ninguna queda pendiente en el laboratorio. Las notas que aún aparecen en cargar_idle y CastOneHandGround se conservan como comentarios de la revisión y no reabren su estado aceptado. Copia de las respuestas finales en output/revision_jugadora_r3/respuestas_finales.json. No se modifican curvas tras esta aceptación.
