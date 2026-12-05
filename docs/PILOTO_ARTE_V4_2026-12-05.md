# Piloto de arte V4

5 de diciembre de 2026. Revisión del bosque y del santuario a partir del [diagnóstico de la V3](ANALISIS_PILOTO_ARTE_V3_2026-12-05.md). Referencias: [Tiny Glade](https://pouncelight.games/tiny-glade/), por la continuidad entre construcción y terreno, y [Kena](https://kem1995.artstation.com/projects/eaOvew), por las masas del bosque, la profundidad y la integración de las ruinas.

La V4 concentra el cambio en el peso de la piedra, el arraigo de la vegetación y la legibilidad del recorrido. Reutiliza el mapa y las rutas de la V3 para comparar el acabado desde los mismos destinos de cámara A4. La escena, los shaders y las piezas nuevas están separados de la V3.

[Galería de V3 frente a V4 con deslizador](capturas/piloto_arte_v4_2026-12-05/index.html).

## Abrir el piloto

Ejecutar `tools/probar_piloto_arte.cmd`: ahora abre la V4. Con el argumento `v3` abre la versión anterior; siguen disponibles `v2` y `v1`.

Escena: `laboratorios/piloto_v4/PilotoArteV4.tscn`.

| Tecla | Acción |
|---|---|
| Ctrl + F1 | Comparar el piloto con el laboratorio sin vestir |
| Ctrl + 1 a 7 | Visitar entrada, bifurcación, puente, escalera, santuario, casa y claro del brasero |
| Ins y Supr | Cambiar cámara y preajuste |
| Esc | Soltar el cursor |

La galería compara V3 y V4; Ctrl + F1 compara V4 y base. Son comparaciones distintas.

## Qué cambia

### Piedra y pavimentos

Las 33 piezas propias se han regenerado en Blender. Los bloques tienen planos amplios y biseles geométricos pequeños, en lugar de sombreado suave sobre una forma redondeada. Las losas tienen contornos de seis a ocho lados y 0,20 u de espesor antes de escala y enterrado.

El pavimento del santuario sigue una disposición escalonada, con espacio alrededor del altar. Una comprobación de separación durante la colocación evita solapes entre losas de distintos grupos. Se conserva tierra visible entre piedras. El interior de las ruinas tiene un suelo terroso y verdoso que las relaciona con su contexto.

La piedra pasa a una gama más neutra. El musgo aparece en manchas y juntas, con menor cobertura uniforme sobre las caras superiores. Los peldaños conservan su detalle original y comparten el tratamiento de granito del piloto.

Se amplía el umbral superior de la escalera para cerrar el hueco central. Los estribos del puente reciben zócalos de piedra bajo sus remates.

### Bosque y vegetación

El gradiente y el viento del follaje utilizan el eje vertical real de cada asset después de su rotación de importación. Los colores de helechos, hierbas y arbustos se pasan de forma coherente como `Color`, con bases más oscuras y puntas diferenciadas.

La selección combina robles, olmos y abedules de Meadows, helechos de Fantasy Forest y Stylescape, y gramíneas de Meadows. Se ha preparado un muestrario de seis helechos con el material real de V4 para contrastar sus formas.

El santuario y el borde de la terraza tienen menos plantas pequeñas. Los grupos del sotobosque mantienen plantas de varias alturas, con más espacio entre conjuntos. Las raíces propias son más cortas y bajas; las bases de los árboles se entierran más y la hojarasca aparece en manchas pequeñas descentradas. Los radios de colisión de los nuevos troncos se ajustan a su menor grosor.

La hierba dinámica conserva viento, pisado, quemado, humedad y crecimiento. Cambian su gama de color, densidad y reparto en manchas más amplias, con una orla corta junto al sendero.

### Suelo y relieve

Los montículos alcanzan hasta 1 u, con las mismas alturas registradas para render y movimiento. Los caminos tienen una transición más estrecha a la tierra y una orla menos verde. El humus se concentra más cerca de los troncos. El terreno seco de la ribera incorpora variaciones de humus; la parte sumergida queda fuera de esta mezcla artística.

### Luz y atmósfera

Se conserva la tarde dorada con un sol menos amarillo, sombras más suaves y relleno frío en los materiales del bosque. Hay cinco haces ambientales localizados, de menor intensidad. Las motas pasan de 420 a 130 y las luciérnagas del santuario de 20 a 12, conservando el acento cian del altar.

La bruma de los materiales terrestres se calcula aparte. El ambiente global utilizado por el agua conserva su configuración. La separación de los soles en el suelo se identifica por su dirección, sin depender del tinte elegido para la luz de tarde.

## Agua y hechizos

Los archivos, materiales y parámetros del agua, su lecho y su simulación no se editan. Se conserva el sol original que los ilumina. La V4 modifica el terreno seco y la arquitectura de los accesos.

El control de imagen del agua utiliza una cámara independiente fija, desactiva sombras y bruma y detiene el tiempo de simulación. Así, el cambio de altura de la jugadora al activar el relieve no cambia el encuadre comparado. El criterio sigue siendo una diferencia media inferior a 8 sobre 255 por canal en dos zonas del río.

Los VFX de hechizos mantienen sus recursos. La herramienta incluye un lanzamiento real de fuego como control de lectura del entorno.

## Comprobaciones finales

La captura de la escena real termina con **92 comprobaciones y 0 fallos**. Se comprueban materiales y parámetros del agua al alternar las 14 vistas, sol original, renderer, rampas, recorrido hasta el puente, cruce, subida a la terraza, apoyo de los pies, colisiones y teclas. El eje del follaje queda verificado en 1568 instancias. También se realiza un lanzamiento de fuego y se capturan los estados quemado, mojado y helado.

El control final del agua obtiene diferencias medias RGB de **[-2,0; 3,0; 1,6]** y **[4,9; 7,1; 5,0]** sobre 255. Ambas zonas cumplen el límite de 8 por canal. Valores y procedencia están en [capturas.json](capturas/piloto_arte_v4_2026-12-05/capturas.json).

Hay 14 parejas base/piloto y controles de agua, estados, interfaz, cámara ortográfica y lanzamiento. La galería también utiliza las capturas anteriores de V3; las animaciones de ambas versiones pertenecen a ejecuciones distintas.

Los ejecutores siguen mostrando avisos de recursos y RIDs al cerrar Godot, también presentes en el registro anterior de la V3. Los 0 fallos se refieren a los contratos de la escena; no significan que esos avisos del cierre hayan sido resueltos.

## Rendimiento medido

RTX 3070, Forward+, Vulkan, 1920 × 1080, sin VSync ni límite de fps. Las siete vistas estáticas tienen el combate detenido. Los tiempos se miden sobre 180 fotogramas por vista después del asentamiento.

| Vista | Mediana | p95 | Llamadas de dibujo |
|---|---:|---:|---:|
| Entrada | 13,39 ms | 17,80 ms | 1295 |
| Bifurcación | 14,47 ms | 17,29 ms | 1638 |
| Puente | 14,32 ms | 16,05 ms | 1644 |
| Escalera | 9,89 ms | 12,39 ms | 1483 |
| Santuario | 9,36 ms | 13,50 ms | 1191 |
| Casa de castro | 13,33 ms | 18,94 ms | 1635 |
| Claro del brasero | 11,39 ms | 14,41 ms | 1445 |

Una muestra adicional de 720 fotogramas con cinco enemigos activos y seis lanzamientos de fuego obtiene **13,41 ms de mediana y 29,42 ms de p95**. Los seis lanzamientos se completan. Es una muestra breve de esa situación, no una prueba de todos los combates.

Las medianas estáticas quedan por debajo de 16,7 ms, pero varias colas y la muestra con hechizos superan ese presupuesto. **No se garantizan 60 fps constantes.** El rendimiento no se presenta como una mejora frente a V3. La captura de combate se toma durante la muestra sin fps fijos, separada de las capturas visuales del recorrido.

Datos completos: [vistas estáticas](../output/piloto_arte_v4_2026-12-05/rendimiento.json) y [muestra con enemigos y hechizos](../output/piloto_arte_v4_2026-12-05/combate.json).

## Archivos

- `laboratorios/piloto_v4/`: escena, composición, hierba y cinco shaders propios.
- `arte/piloto_v4/`: 33 piezas GLB independientes de la V3.
- `herramientas/blender/piloto_v4_piezas.py`: generador reproducible de las piezas.
- `herramientas/captura_piloto_arte_v4.gd`: capturas y comprobaciones del recorrido, agua y controles de juego. Acepta `rapida`, `solo_agua` y `solo_fotos` como argumentos tras `--`.
- `herramientas/captura_follaje_v4.gd`: muestrario de helechos.
- `herramientas/medir_piloto_arte_v4.gd`: medición de siete vistas a 1920 × 1080, sin VSync ni combate.
- `herramientas/galeria_piloto_v4.py`: genera la comparación local de 14 destinos de V3 y V4.

La composición sigue siendo específica de este mapa. Los cambios de arte no se extienden automáticamente al generador ni al resto de niveles. Se mantiene la diferencia de la V3 entre colisión de la jugadora y bloqueo de casillas para enemigos y hechizos; los adornos bajos del escenario siguen siendo transitables.
