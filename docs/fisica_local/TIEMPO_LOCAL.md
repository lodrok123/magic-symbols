# Investigación local · Registro de movimiento y pausa

15 de diciembre de 2026. La fuente es la extracción RomFS disponible en este equipo. El estudio anterior describe su [alcance](README.md). El árbol ofrece configuraciones y datos compilados. No hemos localizado fuentes C/C++ del algoritmo en ese árbol. No se ejecutó el juego de referencia. Los [recuentos](tiempo_local.json) se pueden consultar en el otro PC sin transferir los recursos del juego de referencia.

## Qué se pudo comprobar

El lector de solo lectura buscó la secuencia exacta ReverseRecord en los paquetes descomprimidos. Entre los 15.049 paquetes de actores inspeccionados, 604 contenían la secuencia. Se identificaron 192 rutas internas distintas con coincidencias en su contenido. No hubo errores de lectura registrados. Una coincidencia de texto en un paquete puede venir de una referencia compartida. Esta cifra no mide cuántos objetos admiten rebobinado durante una partida.

| Observación local | Interpretación y límite |
|---|---|
| 16 rutas en Component/SpecialPowerReceiverParam. Diez campos AcceptReverseRecorder explícitos con valores de texto, siete True y tres False. | Hay decisiones de aceptación por configuración. Las rutas que carecen de campo explícito podrían heredar valores. |
| Seis configuraciones de ActorPositionCalculatorParam declaran ReverseRecorderPosition con X, Y y Z. | Existe una referencia espacial configurable. Los datos no especifican si se usa para selección, visualización o simulación. |
| 71 rutas de AI y 66 de Game/BSA. El nombre ReverseRecordReaction aparece en 66 rutas. También hay consultas de estado de rebobinado. | Conviene diferenciar entre observar, reaccionar y registrar. Un nombre en un grafo no prueba que una rama se ejecute. |
| En los parámetros del jugador, ClearReverseRecordBufferOnThrow figura como falso. Hay referencias a búferes adicionales, enteros y decimales. | El historial puede tratar por separado transformaciones y datos auxiliares. No se deduce qué variables químicas registra el original. |
| En la configuración de sistema del arranque hay 82 celdas en la columna ReverseRecorderPause. IsPause aparece explícitamente en 34 como verdadero y 20 como falso. Falta en 28. | Custom_PhysicsUpdateWorld y Blackboard declaran verdadero. Actor, Camera, UI y Effect declaran falso. Los valores ausentes quedan sin clasificar. |
| La columna de efectos ReverseRecorder contiene seis celdas. Tres declaran IsCalc verdadero y cinco IsDraw verdadero. El perfil gráfico distingue foco, contorno, paso y suavidad del recorrido. | La presentación y la actualización tienen parámetros separados. No se ha deducido la frecuencia de muestreo de la física a partir de la presentación. |

## Decisiones para Magic Symbols

El [historial temporal](../../magia/cronica_temporal.gd) es una implementación propia. Usamos siete relojes independientes, historial circular por objeto, estados químicos explícitos y una previsualización de posiciones pasadas. La selección permanece disponible durante la suspensión. La energía obtenida al resolver el puzle pertenece a la misión y se conserva al rebobinar la esfera. El reloj global y el sistema TiempoBruja permanecen intactos.

La ventana máxima de 480 muestras, los pasos de 60 Hz, el rebobinado doble, los límites de impulso y el retorno automático del puente son parámetros elegidos para el Santuario. Los cuatro segundos de suspensión proceden de la [runa de tiempo de Magic Symbols](../../nucleo/time_rune.tres). La auditoría no demuestra esos valores en el título de referencia.

## Reproducción y siguiente investigación

En el equipo de investigación, ejecutar Python con herramientas/auditoria_tiempo_local.py y la configuración local de auditoria_romfs.py. El lector recorre Pack/Actor y el paquete de arranque. Cuenta cada ruta interna una vez, con la primera variante encontrada. El apartado arranque del JSON cuenta nombres distintos encontrados en los datos brutos. El apartado pausas usa las celdas estructuradas de la columna correspondiente. Son métricas diferentes.

Queda por contrastar la herencia de los receptores y las variantes de una misma ruta entre paquetes. Para Magic Symbols interesa medir memoria por objeto activo, coste de las copias y comportamiento al separar una pieza de un conjunto durante una futura integración con el taller. El protocolo actual está en la [guía del Santuario](SANTUARIO_PC2.md).
