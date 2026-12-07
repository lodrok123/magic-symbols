# Decisiones de la segunda revisión SFX · 6/12/2026

[Abrir tercera tanda: sala, agua y cofre](REVISION_SFX_TERCERA_TANDA_2026-12-06.html) · [Segunda tanda con respuestas registradas](REVISION_SFX_SEGUNDA_TANDA_2026-12-06.html).

## Registro de respuestas

Se conservan las 15 respuestas recibidas en output/revision_sfx_2026-12-06/revision2/decisiones_usuario.json. R06 no figuraba en el resumen porque no tenía selector; continúa pendiente, junto con R11 y R16. No hay integración de audio en el juego por este registro.

| Caso | Respuesta de Pablo | Comentario | Estado y alcance |
|---|---|---|---|
| R01 | Por material / familia | Aceptados. | Aceptado por elemento: El mismo impacto elemental, +3 dB para debilidad; una voz reforzada, sin sumar el ping separado. |
| R02 | A · Aire corto |  | Aceptado A: Aire corto para esquiva perfecta. Sello correcto conserva A de primera tanda y clave separada. |
| R16 | Pendiente |  | Pendiente: Campana de nacimiento en tierra: se mantiene pendiente; no asignar nuevo uso ni cerrar la elección por inferencia. |
| R03 | Por material / familia | B para un golpe de un arma. | Aprobación parcial por amenaza: B para preparación de un golpe de arma. No aprobar A para cualquier golpe corporal por suposición. |
| R04 | B · Tensado seco y corto |  | Aceptado B: Tensado seco y corto antes del disparo. No resuelve aún la salida de la flecha de R06. |
| R05 | Por material / familia | Aceptados para naturaleza y rayo. | Aceptados por familia: A naturaleza; B rayo. No extender a los demás elementos ni al aviso propio del elemental. |
| R07 | B · Resolución de cuerdas pulsadas | Puede ser un punto interesante busquemos este sonido pero menos agudo ya que puede sonar estridente. | B elegido; timbre pendiente de ajuste: Resolución de cuerdas pulsadas para sala despejada; comparar versiones menos agudas en T01. |
| R08 | B · Remate de cuerdas y aire | Puede ser interesante para cuando se complete una mision. | B elegido para misión: Remate de cuerdas y aire al completar misión. Se conserva la nota favorable de Pablo; revisar su contexto y convivencia con sala limpia antes de integrar. |
| R09 | B · Brillo cristalino amortiguado | Esto acompañado de una animación puede funcionar. | B elegido condicionado a animación: Brillo cristalino amortiguado para aumento de tinta máxima, junto a una animación. No declarar cerrada la validación audiovisual ni crear una animación en esta revisión de sonido. |
| R10 | A · Tu agua de referencia | Este sonido pero más sutil. | A elegido; nivel pendiente: Agua de referencia para llenado, más sutil. Comparar −3 y −6 dB en T02 sin normalizar la bajada. |
| R11 | Pendiente |  | Pendiente: Empuje por materiales. No inferir aceptación de piedra/madera/orgánico a partir de otras elecciones. |
| R12 | B · Asienta a los 0,35 s | Aceptado. | Aceptado B: Pestillo elegido más asentamiento posterior a 0,35 s en el montaje; sincronizar el hito con el mecanismo al integrar. |
| R13 | Revisar | Esta "bien" pero vamos a buscar un sonido alternativo. no me convence del todo. | Revisar: nueva fuente: La propuesta de tono anterior no está aceptada. Comparar alternativas de cristal, metal leve y punteo en T03. |
| R14 | B ajustada · 8 dB más sutil | Aceptado. | Aceptado: B ajustada: Vagoneta B, 8 dB más sutil respecto de la muestra de primera tanda. Solo entrada a curva; conservar rueda y juntas. |
| R15 | Por material / familia | Aceptados. | Aceptados por uso: B para recipiente líquido al caer; A para registrar bolsa como acción separada. No añadir una interacción inexistente ni cambiar la mochila aprobada. |

## Procedencia de las elecciones

output/revision_sfx_2026-12-06/revision2/estado_decisiones.json enlaza cada elección con su muestra, huella y pistas de origen. R01 conserva los seis impactos enfatizados escuchados (+3 dB), R12 el montaje con asentamiento a 0,35 s y R14 la B con −8 dB. R03 B solo se acepta para preparar un golpe de arma; R05 A/B solo para naturaleza/rayo. La elección de R09 conserva la condición de una animación: no se considera validación audiovisual cerrada ni se crea una animación en esta tarea.

## Tercera tanda acotada

- T01 / R07: misma resolución de cuerdas pulsadas elegida. Dos tratamientos relativos al WAV de B: tono ×0,90 con paso bajo 2600 Hz y tono ×0,84 con paso bajo 2000 Hz. Mismo RMS para comparar timbre, con la duración que resulta al bajar la velocidad. No se altera R08.
- T02 / R10: misma agua de referencia, tono e intervalo. −3 dB y −6 dB sin normalización posterior, para valorar la sutileza. No se aplica esa bajada al ambiente de agua existente.
- T03 / R13: fuente nueva para brillo de cofre: Interface Accept Glassy Snap, Ting Coins y un recorte corto de Interface Plucks Happy, de los packs Sonniss instalados. No sustituir apertura/revelación o ceremonia aprobadas. El control es la propuesta anterior ×0,8, que no está aceptada.

Los tres controles son copias byte a byte de los WAV ya escuchados de la segunda tanda. Las 10 muestras, pistas, filtros, niveles, duraciones, métricas y huellas constan en output/revision_sfx_2026-12-06/revision3/propuestas.json. Todos los nuevos derivados quedan en muestras_privadas, excluida de Git. No se descargan sonidos ni se modifican originales.

Las aprobaciones se registran para su uso concreto. R08 se guarda para misión, R09 con animación, y R15 conserva recipiente líquido al caer/registrar bolsa como acciones distintas; no se añaden mecánicas nuevas. R11 y R16 siguen pendientes. R06 sigue pendiente de elegir una salida real de arco a partir de las referencias ya localizadas.

Verificación de tercera tanda: 10 reproductores cargan y reproducen, una muestra a la vez; persistencia, exportación y 320 px sin errores. Los controles coinciden byte a byte con la segunda tanda. Se comprueba el centroide menor de las cuerdas con RMS igual, las bajadas de agua de −3/−6 dB sin normalización y las huellas de las fuentes. Evidencia: output/revision_sfx_2026-12-06/revision3/validacion.json. Sin escucha humana ni recorrido de mezcla espacial.

Actualización posterior: la tercera revisión cierra R07 con T01 B, R10 con T02 A y R13 con T03 C. [Registro de cierre](DECISIONES_TERCERA_REVISION_SFX_2026-12-06.md). Las valoraciones de segunda tanda anteriores se conservan como historial.
