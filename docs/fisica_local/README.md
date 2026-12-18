# Física de Magic Symbols a partir de la copia local de TOTK

15 de diciembre de 2026 · Investigación de datos y propuestas de diseño

La [ampliación sobre química, sensores, colisiones y navegación](QUIMICA_Y_CONTACTOS.md) incluye el balance del cubo y los [ocho ensayos preparados para el segundo PC](PLAN_PC2.md).

**Primera decisión.** Probar carga desplazable en un flotador libre. Si la jugadora pone una piedra en una punta, debe ver bajar esa punta. Si lleva la piedra al centro, la inclinación desaparece y el calado medio se conserva. Si la retira, el casco recupera su posición. Es una prueba corta que pone en relación gravedad, agua, contacto y desplazamiento de carga.

## Alcance y límites

Se leyó el árbol extraído en Downloads/Games de este PC. Se usaron los archivos de configuración de Phive y Banc, los paquetes de actores, ResidentCommon, Bootup y los diccionarios de compresión de la propia instalación. No se abrió el NSP. El árbol inspeccionado contiene datos de ejecución. No se encontró allí un proyecto de código descompilado, un ejecutable main ni fuentes C/C++. No se infiere versión a partir del nombre del paquete. No se ejecutó TOTK.

Los valores leídos describen configuraciones. No revelan las unidades, la integración del movimiento, los valores predeterminados que aplica el ejecutable, la prioridad de las reglas ni los parámetros finales de una partida. Las fórmulas de diseño que siguen son propuestas para Godot. Los JSON contienen recuentos, distribuciones y ejemplos acotados, sin mallas, mapas ni código de Nintendo.

## 1. Qué existe en los paquetes

El [censo de Phive](censo.json) cubre 15.049 paquetes de actor. La lectura incluyó dos paquetes comunes y configuraciones externas. Encontró 31.317 rutas únicas de configuración, sin errores ni discrepancias de contenido entre copias de una misma ruta. Un archivo usado por mil actores cuenta una sola vez. La columna de campos directos excluye lo que solo se declara en una plantilla superior.

| Configuración | Rutas | Lectura útil para el diseño |
|---|---:|---|
| Forma de colisión | 11.781 | Geometría física separada del dibujo. Una ficha puede combinar varias formas. |
| Conjunto de controladores | 8.403 | Un actor puede reunir cuerpo, sensores, contactos y presentación. |
| Cuerpo físico | 3.579 | 2.112 declaran estático, 564 cinemático, 345 dinámico y 558 omiten el modo directamente. |
| Sensor | 1.307 | Hay formas y capas propias para detectar interacciones. |
| Cuerpo de personaje | 217 | Se distinguen masa de contacto, respuesta al agua y empuje a otros personajes u objetos. |
| Controlador de personaje | 176 | Hay campos de pendiente, escalón, borde, flotación y movimiento sobre cuerpos dinámicos. |
| Reacción de tela | 203 | Hay parámetros para variación, arrastre y transición a viento fuerte. |

8.681 paquetes contienen al menos una configuración de cuerpo y 4.282 contienen al menos una de sensor. Las categorías se solapan. Los números describen presencia de archivos, sin asegurar que se activen todos juntos.

### Agua, masa y equilibrio

En las 3.579 fichas de cuerpo, 3.096 declaran masa, 332 densidad de flotación, 188 escala del tensor de inercia, 92 modo de asignación de centro de masa, 2.652 escala de corriente y 16 escala de resistencia. Solo 14 declaran simultáneamente las dos escalas de agua. Un campo ausente no equivale a cero.

En el perfil físico de la balsa de madera A_01, la cadena de plantilla aporta masa y densidad de flotación. El perfil hijo cambia el centro de masa y declara las dos escalas de agua. El segundo modelo A_02 comparte la masa y densidad observadas sin declarar las mismas escalas en la cadena consultada. El [censo](censo.json) incluye ejemplos con los campos superiores heredados. Las listas y estructuras internas no se fusionan. El recuento de enlaces de herencia considera referencias repetidas en distintos paquetes.

En las fichas de personaje aparecen 145 declaraciones de masa para agua, 126 de altura efectiva en agua, 77 de escala de masa al empujar personajes y 60 al empujar objetos. Son buenos puntos de comparación para evitar que un cambio en el empuje de cajas altere accidentalmente la natación.

Una [segunda lectura de valores](parametros.json) reproduce las 31.317 rutas y compara solo pares declarados en la misma ficha. En las 121 fichas de personaje que contienen masa y masa para agua, ambos valores difieren. En cambio, las 56 que declaran ambas escalas de contacto al empujar personajes y objetos usan la misma cifra para las dos. Por tanto, reservar controles separados donde se observa una necesidad y compartir la escala de empuje inicialmente es una opción razonable. No se deduce una proporción universal entre masas.

De 2.652 ajustes explícitos de corriente, 2.631 valen uno, nueve valen cero y doce tienen otros valores. De 2.640 escalas de flotación, 2.625 valen uno. Entre las 385 declaraciones de método de flotación hay 328 por densidad y 57 desactivadas. Las distribuciones mezclan cuerpos estáticos, cinemáticos y dinámicos, por lo que su mediana no debe usarse como ajuste de una balsa. En seis perfiles hay un campo de punto de aplicación de fuerza. En 188 se declara una escala de inercia. Para jugar con el viento conviene probar un empuje descentrado en un cuerpo libre y comprobar el giro que produce.

## 2. Uniones colocadas en el mundo

En [uniones.json](uniones.json) se cuentan registros de propietario de ConstraintLink, sin sumar de nuevo su referencia inversa. Se leyeron 1.294 archivos de 647 grupos por ruta de escenario, con 570.837 entradas de actor, incluidas cuevas, cielo y subsuelo. Los archivos estático y dinámico de una misma ruta forman un grupo. No se deduplican instancias de diferentes mapas. El total pasó de 8.574 en 668 archivos principales a 9.643 al añadir los secundarios. Las celdas Merged se estudian aparte.

| Unión | Registros | Grupos con uso | Aplicación propuesta |
|---|---:|---:|---|
| Rótula | 6.966 | 123 | Objetos suspendidos que oscilan y se desprenden. |
| Fija | 2.217 | 185 | Elementos solidarios que se pueden soltar por una reacción. |
| Bisagra | 227 | 29 | Compuertas, puentes basculantes y tapas. |
| Guía libre | 133 | 4 | Piezas con recorrido guiado. Validar los grados de libertad antes de elegir una equivalencia. |
| Guía lineal | 80 | 26 | Ascensores y portones con topes. |
| Engranaje | 12 | 7 | Transmisión entre ejes de distintos radios. |
| Polea | 8 | 2 | Cambio de ventaja mecánica entre dos cargas. |

El [cruce de extremos](cadenas.json) cambia la prioridad. En 7.363 registros uno de los identificadores es cero. Se excluyeron del grafo para no unir objetos que solo comparten ese valor. Los otros 2.280 tienen una referencia inversa comprobada por tipo e identificadores dentro de su escenario. Forman 725 conjuntos conectados. El significado exacto del cero depende del motor.

- **Rótulas.** 6.957 tienen un extremo cero. De ellas, 3.606 pertenecen a los cinco prefijos explícitos de frutos elementales y 3.349 al prefijo genérico Item. Solo nueve conectan dos identificadores no nulos. Un buen ensayo propio sería un fruto colgante que oscila con el viento, se suelta y activa una placa. La reacción al viento es una propuesta.
- **Bisagras.** De 155 uniones con dos extremos identificados, 153 forman 22 cadenas simples y dos son parejas aisladas. El conjunto mayor alcanza 18 nodos. Una vez estable la bisagra individual, ensayar tres tablones y luego un puente articulado. En el total de 227 bisagras hay 191 límites angulares activados, 16 muelles y un motor explícito. Las opciones pueden coincidir. En las 227 está activo DisableContact. En una adaptación habría que conservar la colisión contra el resto de la sala.
- **Transmisión.** Los engranajes declaran radios, ejes y pivotes. Las ocho poleas forman ocho parejas y declaran puntos de apoyo y una relación aplicada al segundo cuerpo. Las 80 guías lineales y las 133 libres tienen un extremo cero. No hay evidencia en ese subconjunto para atribuirles un segundo actor móvil.

El examen complementario de [136.150 archivos agrupados](merged.json) cubrió 387 de SmallDungeon, 18 de LargeDungeon, 75.941 de MainField y 59.804 de MinusField. Se descomprimieron y se buscaron las claves ConstraintLink, RopeHeadLink, RopeTailLink y Rails terminadas en cero en los datos BYML. No aparecieron esas claves ni errores de lectura. Esto descarta un recuento adicional por esas claves en este conjunto. Las celdas pueden contener otras propiedades físicas. Sumando ambos métodos se inspeccionaron 137.444 archivos de colocación de Banc.

## 3. Cambios propuestos por orden de utilidad

### A. Flotador con carga y corriente

En [Flotador3D](../../objetos/flotador_3d.gd#L122) la rigidez de las cuatro sondas se calcula a partir de la masa del cuerpo. En reposo, con todas las sondas activas, la masa se cancela al equilibrar el peso y el empuje. Si se aumenta únicamente la propiedad mass, se mantiene el calado de equilibrio. La fuerza horizontal actual depende de la diferencia entre corriente y velocidad del objeto. Se aplica en el centro, de modo que una corriente diferente en cada extremo no aporta par horizontal por esa vía.

- Guardar masa de casco y capacidad de desplazamiento separadas de la carga. Para conservar el ajuste actual, calcular la rigidez con la masa original del casco. Aplicar cada carga una sola vez. Si una caja ya transmite su peso por contacto, no volver a agregar su masa.
- Para una carga integrada, calcular el centro de masa ponderado y corregir el momento de las fuerzas. Para una carga libre, comprobar el apoyo y el deslizamiento en el solver.
- Calcular el arrastre en cada sonda con la velocidad local del punto. Separar cuánto aporta la corriente y cuánto frena el agua. Con escalas unitarias y corriente uniforme debe reproducirse el avance anterior.
- En [Balsa3D](../../objetos/balsa_3d.gd) mantener el itinerario y el atraque garantizado para la campaña. Una opción de laboratorio puede usar el calado calculado para decidir si el siguiente tramo permite avanzar.

**Ensayo.** Medir calado, escora y velocidad con casco vacío, carga centrada, lateral, retirada y sobrecarga. Repetir con corriente uniforme y con corriente únicamente en una punta. Las cargas simétricas deben dejar la balsa nivelada. Cambiar la carga de lado debe invertir la escora.

### B. Bisagra con topes y guía lineal

Construir primero una pasarela con bisagra y un portón guiado. En ambos casos definir anclajes locales, eje, recorrido mínimo y máximo, rozamiento, amortiguación y reacción al atasco. La magia puede soltar el cierre o congelar la articulación. Evitar que una animación y el solver escriban a la vez la misma transformación.

**Ensayo.** Soltar desde ambos extremos, bloquear a mitad de camino, descongelar bajo carga y reiniciar veinte veces. Verificar que la hoja choca con el entorno, no vibra en su marco y no atraviesa a la jugadora. Probar a 30, 60 y 120 fotogramas por segundo con el mismo paso físico.

### C. Transmisión desde el molino

[Molino3D](../../objetos/molino_3d.gd#L668) calcula una velocidad objetivo con el flujo, los hechizos y el vapor. [SistemaPoleas](../../objetos/mecanismos/sistema_poleas.gd#L23) ya incorpora masas, relaciones de transmisión, inercia y rozamiento. El siguiente paso es hacer que la carga del torno afecte al giro del molino. Para una pareja de engranajes externos, usar velocidades de signo contrario en proporción inversa a sus radios. Limitar el par disponible y reflejar la carga sobre el eje de entrada.

**Ensayo.** Un molino sin carga acelera. Con carga ligera abre el portón más despacio. Con exceso de peso se cala. Si se desacopla la carga, recupera velocidad. Comprobar que variar el radio cambia recorrido y ventaja mecánica sin crear energía.

### D. Personaje sobre plataformas móviles

En [Jugador3D](../../jugador/jugador_3d.gd) revisar la transición entre apoyo, salto y caída. Guardar el punto de apoyo local, reconstruir su desplazamiento al cambiar la transformación de la plataforma y decidir una sola vez cuánta velocidad retener al saltar. Separar ese desplazamiento de la entrada de movimiento.

**Ensayo.** Permanecer en el borde de una plataforma que gira, cruzar a otra, saltar en marcha y recibir un empujón. Medir deriva, doble aplicación de velocidad y penetración al desembarcar. Si la plataforma deja de existir, invalidar el apoyo ese mismo paso.

### E. Contactos, carga y reacción química

Distinguir el volumen que recibe magia, la geometría que detiene el paso y el contacto que transmite carga. Usar una señal de entrada y otra de salida con umbrales distintos para evitar activaciones repetidas. Caso propuesto: un recipiente recoge agua, pesa más, baja una polea y abre una reja. El calor evapora el agua, la reja vuelve y el vapor corta la visión. El nivel de líquido debe ser la única fuente de la masa añadida.

**Ensayo.** El recipiente vacío no activa la placa. El lleno sí. Un sensor solapado no duplica el peso. Helar conserva masa. Evaporar reduce el contenido una sola vez. Reiniciar en mitad del proceso restablece los estados y las señales.

## 4. Cómo repetir la lectura en este PC

Ejecutar los siguientes scripts desde la raíz con Python 3. Reutilizan [auditoria_romfs.py](../../herramientas/auditoria_romfs.py), que lee la carpeta local y usa la biblioteca Zstandard de Git para Windows. Las variables TOTK_ROMFS y ZSTD_DLL permiten indicar otras rutas. El directorio de resultados es docs/fisica_local. Ninguna lectura necesita acceso a internet.

| Script | Resultado |
|---|---|
| [auditoria_fisica_local.py](../../herramientas/auditoria_fisica_local.py) | [Censo por ruta, herencia y familias de componentes](censo.json) |
| [auditoria_parametros_local.py](../../herramientas/auditoria_parametros_local.py) | [Distribuciones, opciones y pares comparables](parametros.json) |
| [auditoria_uniones_local.py](../../herramientas/auditoria_uniones_local.py) | [Uniones por zona y opciones declaradas](uniones.json) |
| [auditoria_cadenas_local.py](../../herramientas/auditoria_cadenas_local.py) | [Reciprocidad y topología de los conjuntos](cadenas.json) |
| [auditoria_merged_local.py](../../herramientas/auditoria_merged_local.py) | [Búsqueda de enlaces en celdas agrupadas](merged.json) |

Se inventariaron también 7.519 archivos en Phive/Shape y 3.034 en Phive/StaticCompoundBody. En muestras descomprimidas se verificaron cabeceras Phive y nombres de tipos de malla y navegación. No se han reconstruido vértices, formas de colisión, navegación ni el algoritmo del solver. Tampoco se ha establecido qué uniones se crean dinámicamente durante el juego. Estas son las principales diferencias entre la configuración en disco y una traza de ejecución.
