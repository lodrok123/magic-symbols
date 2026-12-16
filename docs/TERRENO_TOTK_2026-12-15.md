# Terreno y mapa de Tears of the Kingdom aplicados a Magic Symbols

## Evidencia local

Inspección de solo lectura de Downloads/Games. La copia contiene recursos extraídos. No he visto el código que selecciona el detalle en ejecución ni el shader de mezcla decodificado. Las propuestas de Godot son hipótesis para probar.

En TerrainArc/MainField leí los 9.183 paquetes con Node 24, descompresión Zstandard y lectura del índice SFAT y nombres SFNT de cada SARC. Agrupé los nombres internos por el identificador anterior al primer punto. Por ejemplo, el paquete de materiales 100000000 contiene cuatro entradas distintas. Contar archivos del disco subestimaría el número de piezas.

| Capa | Paquetes | Identificadores internos únicos |
|---|---:|---:|
| Altura hght | 2.978 | 9.301 |
| Material mate | 2.978 | 9.301 |
| Hierba grass | 1.693 | 4.752 |
| Agua water | 1.103 | 2.519 |
| Bake | 431 | 1.624 |

Cada identificador de material tiene altura y viceversa. Todas las entradas de las tres capas opcionales tienen una altura correspondiente. Esto permite asociar varias representaciones de una misma pieza. Las cifras no equivalen a porcentajes de superficie cubierta. Desconozco qué almacena exactamente bake.

Los prefijos 0 a 8 del paquete de materiales agrupan respectivamente 1, 4, 16, 36, 144, 331, 1.203, 3.689 y 3.877 entradas. Es compatible con una jerarquía de detalle de cobertura variable. Los datos no determinan las distancias de cambio. MainField.tscb, MinusField.tscb y StartIsland.tscb nombran altura, normales, material, hierba y agua. En StartIsland hay 39 paquetes de altura, 39 de material, 39 de hierba y solo uno de agua. En MinusField hay 438, 438, 118 y 118 respectivamente, además de uno de bake.

## Cómo se organiza el escenario

En Banc/MainField las coordenadas A–J y 1–8 identifican sectores con ficheros Static y Dynamic. Hay también un par DistanceView. Cull/MainField subdivide los sectores con sufijos X0Z0 a X1Z1, con 320 archivos y una carpeta de mazmorra. GrassStats/MainField tiene 1.292 entradas con otra nomenclatura espacial. Forest/MainField separa grupos Tree y variantes RitoSnow y RitoNotSnow. Phive separa StaticCompoundBody, NavMesh y StitchedNavMesh. Hay recursos de paletas de entorno y horarios en Pack.

La lectura útil es que el escenario admite distintas escalas de trabajo. Una silueta lejana puede orientar al jugador, mientras que las matas cercanas necesitan mucha más precisión espacial. No pude decodificar el contenido de E-4_Static por requerir diccionario. La clasificación de los sectores se basa en los nombres. No deduzco de ellos qué objetos se cargan ni cuándo.

## Dónde intervenir en Magic Symbols

1. **Camino a pradera.** En presentacion/prueba_test2.gd, mh usa dos muestras del campo para el tono. En presentacion/riqueza_suelo_3d.gd, la densidad usa otro ruido por casilla y hay un margen de 0,30 unidades. Los dos dibujos pueden divergir. Hornear una máscara continua de cobertura a partir de la distancia al camino y una variación suave. Leer los mismos valores desde CPU al colocar matas y desde el shader al teñir el suelo. Empezar con 8 muestras por casilla y una transición de media casilla hacia la hierba. Conservar las exclusiones actuales. En una curva, la tierra debería asomar donde escasean las matas y desaparecer progresivamente donde se agrupan.
2. **Pradera a río.** presentacion/orilla_natural_3d.gd ya genera el perfil irregular, el talud y los cantos. Usar la distancia a ese perfil para extender el tono húmedo hacia tierra y reducir la hierba seca. Medir desde el contorno final evita que reaparezca una cuadrícula detrás de la curva. En cauces variables actualizar solo el tramo afectado y su franja vecina. Distinguir humedad decorativa del estado mojado que reacciona a magia. Evitar el brillo que indique una reacción inexistente.
3. **Desniveles.** Usar la orientación y el pie de los bordes de presentacion/borde_piedras_3d.gd para concentrar tierra y pequeñas piedras al pie, con una coronación más clara. Interrumpir la acumulación en rampas y accesos. Mantener el canto legible en los saltos y evitar una línea oscura uniforme alrededor de cada casilla.
4. **Lectura del recorrido.** En la entrada de un claro, elegir un hito visible en la salida, reservar una franja despejada entre ambos y agrupar el detalle en los laterales. Si el encuadre no muestra fondo lejano, usar la silueta del propio borde superior del claro. Reservar el mayor contraste para lo interactivo. Mantener el hito aunque se reduzca el decorado por rendimiento.

## Prueba propuesta

Usar Bosque 01 con semilla, luz y cámara fijas. Guardar una referencia del camino, una curva de río y un acceso al puzle. Comparar primero solo la máscara compartida, después añadir humedad y finalmente ajustar la silueta. Ver también en movimiento y con la imagen reducida a un cuarto. Si el camino pierde anchura aparente, bajar el contraste de la transición antes de aumentar la densidad.

Comprobar que no aparecen matas en el camino, señales de humedad en suelo mágicamente seco, saltos de color al cambiar el agua ni adornos que tapen el puzle. Comparar tiempo de cuadro y llamadas de dibujo en el mismo recorrido. Mantener Terreno3D, navegación, colisiones y simulación intactos. Conservar AcabadoSuelo como punto de ajuste y activar la prueba solo en el bosque. No trasladaría la jerarquía de mundo abierto sin medir primero un problema de distancia o memoria.
