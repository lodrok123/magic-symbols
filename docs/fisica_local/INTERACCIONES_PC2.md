# Interacciones · Magia, terreno y enemigos

Abre LAB_INTERACCIONES.cmd o pulsa **J** en INICIAR.cmd. La sala es un tablero de diagnóstico independiente. El punto blanco representa al enemigo y el recuadro verde marca la meta. El marco dorado indica la casilla seleccionada. Haz clic para cambiar de casilla. Bajo las teclas se muestran el resultado y los segundos restantes de cada capa.

## Prueba jugable

Cada secuencia empieza con **R**. Pulsa las teclas de una en una. **P** detiene el reloj para preparar varias casillas. **Espacio** inicia o detiene la marcha. **G** selecciona la casilla del enemigo.

| Teclas | Qué observar |
|---|---|
| 1, 6, Espacio | La casilla central se electrifica. El enemigo busca un desvío hasta la meta. Repite con I antes de lanzar para activar inmunidad al rayo. |
| G, 1, 6 | La descarga bajo el enemigo lo aturde al entrar en contacto. Permanecer sobre la misma superficie no renueva el aturdimiento continuamente. |
| 2, 1, 7, Espacio | El barro se cubre de zarzas y reduce la velocidad al 45 %. El viento con 5 retira las zarzas. |
| 1, 2, 3, 1 | La tierra húmeda forma barro. El calor lo endurece en arcilla y el agua vuelve a ablandarla. |
| 2, 3, flecha arriba, 5 | La casilla con ascuas queda quemada y una brasa llega a la vecina superior. Una pared impide el traslado. |
| 2, 3, 1, 4 | El agua enfría las ascuas y aparece vapor. El frío condensa la nube. |
| 4, 5, Espacio | El hielo sostiene una ventisca breve. El frío reduce la velocidad y la nube tapa la visión en los extremos. |
| Clic dos casillas por encima del punto, 1, F, Espacio | El enemigo ardiendo busca agua, se apaga y deja vapor. Repite electrificando el charco antes de pulsar F. |

Las teclas 1 a 7 corresponden a agua, tierra, fuego, hielo, viento, rayo y naturaleza. Las flechas eligen la dirección del viento en la sala. El [lanzador de campaña](../../magia/lanzador_3d.gd) usa el vector entre el jugador y el impacto.

## Funcionamiento

La [tabla de terreno](../../mundo/estados_suelo_3d.gd) selecciona la primera transición compatible con la acción, las capas y el sustrato. La [resolución de impactos](../../mundo/reacciones_suelo_3d.gd) y la previsión usan la misma fila. La función encadenar interpreta runas mediante Materia y registra cada paso. El viento traslada como máximo una brasa desde el centro del impacto. La previsión muestra la reacción del origen. El destino depende de la dirección.

| Capa | Duración | Máximo de casillas | Efecto |
|---|---:|---:|---|
| Barro | 10 s | 24 | Velocidad ×0,55 en tierra o arena. El charco admite electricidad. |
| Arcilla | 14 s | 24 | Paso a velocidad normal y bloqueo de proyectiles. |
| Ascuas | 5 s | 16 | El enemigo sensible las evita y puede prender al pisarlas. |
| Ventisca | 3 s | 16 | Velocidad ×0,65 y visión obstruida en la casilla del observador o del objetivo. |
| Zarzas | 8 s | 16 | Velocidad ×0,45 salvo inmunidad a raíces. |

Las capas se serializan con el reloj existente y se admiten como [condiciones de puzle](../../escenas/puzle.gd). La campaña reutiliza las texturas existentes. El tablero 2D usa colores y abreviaturas propios. La arcilla no eleva el suelo. Se mantienen los tratamientos específicos de agua profunda, hierba y golpes en altura.

La [IA de combate](../../enemigos/combate_3d.gd) incorpora electricidad y ascuas en sus obstáculos temporales. Los empujes pueden atravesarlos. La descarga aturde 0,65 s por entrada. El deslizamiento respeta las restricciones de masa y estado. Un enemigo móvil que teme el fuego y está ardiendo revisa hasta tres charcos cercanos cada 0,45 s en un radio de cuatro casillas. Descarta los peligrosos y compara caminos de hasta cinco pasos. Si no encuentra refugio, continúa su comportamiento habitual.

El [tablero](../../laboratorios/interacciones.gd) llama a las funciones de reacción, movimiento y rutas de Combate3D sobre un mapa aislado. Simplifica el reloj de combate y representa al enemigo con un punto. Queda por comprobar en campaña la presentación de los efectos, los tiempos de combate y las rutas de enemigos especializados. El Valle de los Elementos corresponde a la fase siguiente.

## Entrega de resultados

Ejecuta PROBAR_INTERACCIONES.cmd o pulsa **S**. El [ensayo](../../herramientas/fisica_pc2/interacciones.gd) repite J01–J36 a 30, 60 y 120 Hz.

| Casos | Cobertura |
|---|---|
| J01–J07 | Previsión sin efectos, orden de las runas, barro, arcilla y zarzas. |
| J08–J17 | Calor, viento, vapor, hielo, condensación, sustrato y conducción. |
| J18–J22 | Guardado, expiración, límite de casillas, impactos aéreos y doble agua. |
| J23–J30 | Velocidad, inmunidades, patinaje, desvío y aturdimiento por entrada. |
| J31–J36 | Ignición, extinción, selección del refugio y recorrido completo hasta la meta. |

El modo interacciones espera tres procesos y 108 filas. En completo_interacciones son los procesos 46 a 48 de un total de 48 con 503 mediciones. Devuelve el ZIP de Resultados y las observaciones manuales con la secuencia de teclas. Pruebas pendientes de ejecución en el segundo PC.
