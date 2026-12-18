# Pasos del río · plataforma móvil y puentes

**Estado de la entrega.** Preparado para ejecutar en el segundo PC. El primer PC ha generado los archivos sin abrir Godot. Las cifras de esta guía son condiciones de aceptación, no resultados medidos.

## Operación manual

Abrir LAB_PUENTES.cmd o pulsar P en INICIAR.cmd. La ficha azul empieza a bordo. La roja busca el destino dorado en la orilla este. Los cuadrados dorados muestran la ruta guardada, que puede incluir el tramo recién recorrido. Las teclas 1 y 2 alternan los puentes norte y sur. La tecla 3 alterna el giro y 4 la elevación. La tecla 5 devuelve solo el enemigo al inicio y R restablece la sala.

1. Dejar las manos fuera del teclado durante un trayecto. La ficha azul debe mantener su sitio. Caminar con WASD hasta un extremo y pulsar Espacio durante el giro. Comparar el salto desde el centro. Probar también en ascenso y al bajar. Al caer al agua la ficha vuelve a la plataforma y aumenta el contador.
2. Sin puentes, observar la espera del enemigo. Bajar el sur con 2. La ruta debe aparecer al asentarse el tablero. Pulsar 2 de nuevo cuando la ficha roja esté a mitad de camino. La indicación de ocupado debe mantenerse hasta que salga.
3. Reiniciar, abrir ambos pasos y levantar el norte antes de que el enemigo lo pise. La ruta debe desviarse al sur. Repetir cerrando ambos. Si no queda camino, el enemigo debe esperar sin avanzar sobre agua.
4. Cruzar andando con la ficha azul, pedir que el tablero suba y salir por cualquiera de los extremos. Verificar que se levanta al quedar libre. Si hay una discrepancia entre dibujo y paso, anotar puente, dirección y estado. Adjuntar captura o vídeo breve.

## Implementación

El [controlador de apoyo](../../jugador/apoyo_movil.gd) guarda el pie en coordenadas locales de una superficie horizontal con giro alrededor de Y. Calcula el desplazamiento de ese mismo punto entre transformaciones sucesivas. El recorrido del soporte se aplica una sola vez. La velocidad horizontal de despegue continúa durante el vuelo y se descarta al aterrizar. La componente vertical se añade al salto sin duplicar la subida del fotograma. Al perder una referencia liberada se deja de depender del nodo.

El [puente](../../objetos/mecanismos/puente_navegable.gd) controla una bisagra cinemática con velocidad y aceleración limitadas. La transición a paso disponible exige ángulo y velocidad nulos, 0,25 s de asiento, una casilla de anchura y menos de 0,10 unidades de diferencia con cada extremo. Se mantiene tendido si hay un ocupante en su huella ampliada 0,24 unidades. Al retirarse, se quita la ruta antes de levantar el tablero.

El laboratorio usa tres casillas de río por puente. Publica el cambio de agua a puente y la cota al nivel de las orillas mediante Terreno3D. [Caminos3D](../../mundo/caminos_3d.gd) refresca solo las casillas afectadas. Una modificación de transitabilidad por letra, hielo o agua cambia la revisión de la red. [Combate3D](../../enemigos/combate_3d.gd) consulta esa revisión al seguir una ruta. La revisión se comparte entre enemigos, así que un cambio puede provocar una consulta adicional en enemigos que se encuentren lejos. Vigilar el coste en mapas grandes.

La [sala](../../laboratorios/pasos_del_rio.gd) utiliza las variables y constantes de Jugador3D con entrada propia de laboratorio y las funciones de ruta, movimiento y ajuste al suelo de Combate3D con una meta fija. La plataforma central está reservada a la ficha azul. El enemigo solo usa las orillas y puentes estables. El ejemplo emplea fichas geométricas y no activa combate, percepción, natación ni animación de campaña. El controlador de apoyo todavía no está conectado al movimiento normal de campaña. Antes de usar el puente en otros mapas, adaptar la restauración del terreno de origen si difiere del río de esta sala.

## Batería del segundo PC

PROBAR_PUENTES.cmd o N ejecuta primero [prueba_caminos.gd](../../herramientas/prueba_caminos.gd) y luego [P01–P16](../../herramientas/fisica_pc2/puentes.gd) a 30, 60 y 120 Hz. El control previo comprueba rutas con muros, alturas, hielo y ausencia de ruta, huella de caminos y tiempos de cálculo. Si falla solo el control de coste, conservar las líneas con mediana y percentil 99 para analizarlo por separado. El lanzador conserva el resultado original de esa prueba.

| Casos | Criterio |
|---|---|
| P01–P02 | Error de seguimiento del centro y del borde inferior a 0,002 m. Sin caídas involuntarias. |
| P03–P05 | Desplazamiento horizontal sin doble impulso. Salto con componente vertical heredada. Tras despegar, mover la plataforma no arrastra a la ficha. |
| P06–P08 | Inercia nula al aterrizar, caída al liberar el soporte y velocidad tangencial coherente en un salto desde el borde. |
| P09–P11 | El enemigo espera. La ruta sigue cerrada durante el giro y al tocar el tope. Al asentarse hay tres refrescos y ninguna reconstrucción global. |
| P12–P14 | Invalidar una ruta con temporizador aún vigente. Desviar al sur en la consulta siguiente. Completar el recorrido antes de 20 s sin pisar agua ni levantar el puente bajo el enemigo. |
| P15–P16 | Retener con una posición de ocupante simulada. Al liberar, cerrar sin ruta residual. Veinte aperturas y cierres deben generar 120 refrescos. |

El modo parcial puentes produce cuatro filas en resumen.csv y 48 en medidas.csv. El modo completo_puentes produce 36 y 173. Devolver Resultados/Fisica-*.zip, indicando si la revisión manual se realizó. Comparar las tres frecuencias sin confundirlas con la tasa de dibujo.
