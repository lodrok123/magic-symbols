# Animación de Tears of the Kingdom aplicada a Magic Symbols

Estudio del 15 de diciembre de 2026 · Propuesta para el laboratorio de animaciones

## Primera decisión

Probar con la jugadora andando y corriendo. Hoy la distancia decide cuándo suena el paso. Podemos dejar que el apoyo visible decida el instante y que el desplazamiento real confirme que procede emitirlo. Así probamos una mejora perceptible con los clips, sonidos y efectos que ya tenemos.

## Qué se pudo medir

La carpeta local Downloads/Games contiene recursos extraídos de Tears of the Kingdom. Estudié los binarios descomprimidos en memoria con el diccionario de la propia carpeta. El alcance es el inventario de tres carpetas y una lectura dirigida del jugador. No se ejecutó el juego ni se reconstruyó el código que consume estos datos. No hay recursos de Nintendo en este informe.

| Carpeta | Archivos | Lectura |
|---|---:|---|
| AS | 1.034 | Grafos ASB. En Player aparecen 12 pares de cadenas con la misma raíz y sufijos de parte superior e inferior. Incluyen identificadores genéricos. |
| AnimationEvent/AsNode | 411 | Eventos asociados a nodos. Player contiene referencias a aceptación de entrada, cancelación de salto y control de cinemática inversa (IK). |
| AnimationEvent/Animation | 508 | Eventos asociados a animaciones. Player_Animation contiene registros de contacto con una parte del cuerpo y, en algunos casos, una superficie. |

Los recuentos de archivos no equivalen a cantidades de clips. Las parejas de nombres sugieren separación corporal. No revelan las máscaras, las prioridades ni los pesos de mezcla.

### El contacto tiene duración y contexto

En Player_Animation.anim.baev.zs encontré 1.131 referencias de 64 bits al nombre de contacto. Siguiendo sus listas se leen 5.431 registros de 24 bytes. En 5.020, el segundo valor temporal supera al primero. La interpretación como intervalos es consistente con la estructura. Los dos valores no se han convertido a segundos.

| Parte del cuerpo | Sin etiqueta de superficie | Pared | Escalera | Total |
|---|---:|---:|---:|---:|
| Punta del pie | 2.465 | 173 | 29 | 2.667 |
| Tobillo | 2.398 | 20 | 2 | 2.420 |
| Muñeca | 85 | 231 | 28 | 344 |
| Total | 4.948 | 424 | 59 | 5.431 |

Los 424 contactos de pared incluyen 231 de muñeca. Esto sugiere que el mismo concepto de apoyo sirve para representar varias interacciones. Un registro de contacto por sí solo no demuestra que se reproduzca un sonido.

### Las reglas de una acción tienen su propio tiempo

En AsNode/Player.root.baev.zs aparecen 90 referencias a AcceptInput, 59 a JumpCancel, 37 a FootIK y 17 a DisableHandIK. En el primer grupo se observan pares como (0, 21) y (6, −1). El valor negativo podría indicar un límite abierto. Falta el lector del motor para afirmarlo. Tampoco se puede deducir si una entrada temprana queda en memoria o se descarta.

Para repetir la medición, contar los sufijos root.asb.zs, root.baev.zs y anim.baev.zs en cada carpeta. En los BAEV del jugador localizar el nombre terminado en cero y buscar referencias a su desplazamiento en little endian. En las referencias estudiadas, a partir de +24 aparecen dirección de lista, cantidad y tamaño de registro (8, 4 y 4 bytes). Los dos últimos campos del registro son flotantes de 32 bits. Para el contacto, seguir la tabla de parámetros del registro y leer las cadenas del primer y tercer parámetro. Es una lectura parcial específica de estos archivos. Se cuentan referencias y registros recorridos, sin afirmar unicidad de los intervalos.

## Aplicación en Godot

### 1. Apoyos en marcha

[Jugador3D._sonar_pasos](../jugador/jugador_3d.gd#L1439) acumula recorrido y activa sonido y [Caminar3D.paso](../presentacion/caminar_3d.gd#L289). Este último ya resuelve humedad, agua y polvo. Hay que conservar esas decisiones. El posible desfase entre imagen y pisada es una hipótesis que se debe medir.

1. En [Revisión de animaciones](../laboratorios/revision_animaciones/RevisionAnimaciones.tscn) marcar a mano comienzo y fin del apoyo izquierdo y derecho de nuestros dos clips. Usar fracción del ciclo efectivo tras el recorte. Empezar por el pie completo.
2. Leer el tiempo de [ArbolAnimPj](../jugador/arbol_anim_pj.gd#L110) cuando el estado esté listo. Al cambiar de clip inicializar el apoyo actual sin disparar eventos retroactivos. Al cruzar el final del bucle recorrer ambos tramos. En pausa o retención la fase permanece fija.
3. Emitir una pisada al entrar en apoyo con desplazamiento real y en suelo. Pasar lado y posición a sonido, huella y partículas. Si se añaden punta y tobillo, combinar sus intervalos por pie antes de detectar la entrada. Un pie apoyado sigue disponible para IK hasta la salida.
4. Mantener el cálculo por distancia para clips sin marcas. Elegir una sola fuente por actualización. Conservar las exclusiones de nado, aire y voltereta. Durante una mezcla solo el estado entrante puede emitir.

**Prueba A/B propuesta.** Grabar la misma ruta con los dos sistemas a 30 y 60 fps. Incluir salida, frenada, giro, transición andar/correr, puente, orilla y empuje contra pared. Anotar fotograma de apoyo visible, emisión, lado y superficie. Comparar mediana y percentil 95 del desfase absoluto, duplicados y omisiones. Aprobar si mejora el percentil 95 sin aumentar omisiones ni producir duplicados o pasos contra la pared. Revisar a cámara lenta que la huella queda bajo el pie correcto.

### 2. Ventanas del grimorio

[CasteoLibro3D](../jugador/casteo_libro_3d.gd#L17) ya comunica carga, nacimiento, guardado y final. [Jugador3D](../jugador/jugador_3d.gd#L97) ya distingue cuándo acepta cada interrupción. El primer cambio útil sería mostrar estas ventanas en el laboratorio junto a la pose, sin cambiar la respuesta del control.

| Momento propio | Regla que preservar | Fallo que buscar |
|---|---|---|
| Preparación | Mantener las restricciones previas al disparo | Emitir magia al salir de una pose |
| Disparo confirmado | Permitir guardia y voltereta de inmediato en lanzamiento normal | Esperar a que acabe el clip |
| Cola | Permitir marcha y otra página tras los 0,10 s actuales de juego | Consumir la ventana durante la pausa de impacto |
| Haz sostenido | Mantener su excepción | Cerrar el libro antes de terminar el haz |

Registrar por separado la señal visual de nacimiento y la confirmación de disparo. La segunda conserva la autoridad de juego. Simular una entrada justo antes, en y después de cada frontera. Verificar un solo disparo y un solo cierre por lanzamiento completado o interrumpido tras disparar.

### 3. Apuntar caminando

[Pj3D.apuntar](../jugador/pj_3d.gd#L1571) pide una pose corporal y coordina el libro. El casteo ya gradúa la influencia de manos y dedo. Probar primero una variante de apuntado en marcha con pelvis y piernas gobernadas por locomoción, un filtro desde la columna para el gesto y los objetivos actuales de manos sobre la pose resultante. Mantener una única autoridad en ArbolAnimPj. Voltereta y otras acciones de cuerpo entero deben retirar la capa y liberar los objetivos.

Comparar avance, retroceso y desplazamiento lateral con la vista dirigida a un punto fijo. Medir deslizamiento del pie durante el apoyo, separación entre mano y página, y desviación entre dedo y dirección del hechizo. Descartar la capa si mejora las piernas a costa de perder el contacto con el libro. Antes de ampliar el sistema, revisar si faltan clips direccionales.

## Orden de trabajo

Primero medir los apoyos. Después instrumentar las ventanas que ya existen. Reservar la mezcla corporal para cuando haya una referencia grabada del apuntado en marcha. Ninguno de estos ensayos requiere importar animaciones, adoptar tiempos de otro juego ni sustituir el árbol actual.
