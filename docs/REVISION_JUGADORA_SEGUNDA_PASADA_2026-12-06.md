# Jugadora: segunda pasada de animaciones

Las respuestas guardadas del 6/12 aceptan 21 clips, solicitan cambios en diez y dejan Mixamo_CastArea1 pendiente. El laboratorio oculta los aceptados. Sus respuestas siguen en el archivo del usuario; copia de seguridad previa en `output/revision_jugadora_r2/respuestas_antes.json`.

Las correcciones se aplican al cargar jugadora_intermedia mediante Pj3D, tanto en el juego como en el laboratorio. Se duplican los clips afectados: los GLB y los clips compartidos originales se conservan. Implementación en `jugador/correcciones_revision_jugadora.gd`; no altera duraciones ni marcas de agarre, suelta o impacto.

| Clip | Segunda pasada |
|---|---|
| agacharse | Reduce el giro de las muñecas hacia el reposo, con tope de 40°. |
| cargar_idle | Invierte el giro relativo al reposo de ambas muñecas, con tope de 55°. |
| CastOneHandFront | Suaviza el salto de brazos/manos con una ventana centrada de 200 ms y reduce el giro del brazo derecho; limita las muñecas. |
| CastOneHandGround | Reduce el giro del brazo/antebrazo derecho y limita las muñecas. |
| CastOneHandUp | Separa 12 cm el objetivo de la mano izquierda del cuerpo mediante una cadena de dos huesos y limita las muñecas. El laboratorio permite inspeccionar el libro. |
| ChargedGroundSlam | Limita el giro de ambas muñecas a 65°. |
| coger_lanzar | Reduce la torsión de columna un 12% y la profundidad de sentadilla un 10%, con subida máxima de 3,5 cm; compensa las piernas para conservar los pies. |
| dejar_objeto | Reduce los giros de muñecas a un máximo de 55°. |
| lanzar_objeto | Abre y alza los brazos durante la anticipación; devuelve gradualmente la trayectoria original entre 0,35 y 0,85 s, manteniendo la marca de suelta de 0,41 s. |
| Mixamo_CastDosManos | Reduce los giros de ambas muñecas a un máximo de 55°. |

Las diez decisiones «Necesita cambios» pasan a Pendiente una sola vez por versión de corrección, conservando el comentario y la decisión anterior en historial. Los avisos visibles son los de la medición inicial, no una medición nueva ni un veredicto de la versión corregida. MageSoellCast001 sigue aceptada, con la observación original sobre el libro conservada.

Verificación: pruebas de correcciones y de laboratorio con cero fallos. El salto máximo del antebrazo derecho pasa de 136,14° a 28,71° por fotograma a 30 fps. La diferencia máxima de posición de los pies al suavizar la sentadilla es de 2,86 mm, muestreada en 121 instantes. Se comprueba que los otros 45 clips mantienen los mismos recursos, las rotaciones son finitas y normalizadas y las duraciones se conservan. La prueba del laboratorio usa una copia aislada de las respuestas reales y comprueba 11 casos, historial, reproducción, cámara y ocultación al aceptar.

Comparativas antes/después en `output/revision_jugadora_r2/`, además de `medidas_correccion.json` y los registros de pruebas. Los cambios requieren otra valoración visual de Pablo: un límite de giro relativo al reposo no representa por sí solo un límite anatómico, y las posturas deben revisarse en movimiento y con los objetos correspondientes.
