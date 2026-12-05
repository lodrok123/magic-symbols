# Análisis visual del piloto de arte V3

5 de diciembre de 2026. Revisión del vídeo `20261205-1016-28.3309642.mp4`, de 71,37 segundos y 1154 × 652 píxeles. Los tiempos de este análisis corresponden a ese vídeo. Se han contrastado los detalles con las capturas de la V3 que ya estaban en el repositorio y con su implementación. Las capturas anteriores se identifican como tales; no son una nueva ejecución del juego.

La V3 tiene una intención reconocible: bosque de tarde, recorrido junto al río y santuario castreño. La distancia visual pendiente está sobre todo en la coherencia de las formas, el contacto entre superficies y la jerarquía del detalle. Las losas, los helechos claros y los encuentros de piedra con terreno son los defectos que más hacen bajar la calidad percibida desde la cámara de juego.

Esta revisión es un diagnóstico. El plan de mejoras queda para el siguiente paso. El agua, su fondo y los VFX de hechizos conservan el alcance acordado: el agua queda protegida y los hechizos pertenecen a una fase posterior. Aquí sí se evalúan las orillas terrestres y la legibilidad del entorno durante el combate.

## Criterio de las referencias

De **Tiny Glade** interesa la coherencia entre formas sencillas y la continuidad entre construcción, hierba y terreno. De **Kena** interesa la profundidad del bosque, la relación entre masas grandes y detalle, y la integración de raíces, ruinas y vegetación. Esta es la lectura artística empleada para comparar el piloto, no una exigencia de reproducir sus escenas o su nivel de producción.

Referencias: [Tiny Glade, Pounce Light](https://pouncelight.games/tiny-glade/) y [Kena, Path to Village Intro, trabajo de entorno de Kem Yaralioglu](https://kem1995.artstation.com/projects/eaOvew).

## Lo que conviene conservar

- La tarde dorada da una identidad más clara al lugar.
- El recorrido tiene hitos comprensibles: bifurcación, puente, escalera y santuario. Los cambios de dirección y el río articulan mejor el espacio.
- El santuario castreño y los petroglifos aportan una identidad propia aprovechable.
- El cian del altar funciona como acento frente a la gama natural del bosque.
- Hay variedad de alturas y vegetación suficiente para construir un bosque rico. La calidad pendiente está en cómo se relacionan estos elementos en pantalla.

## Hallazgos por impacto visual

### Losas y pavimento

**Impacto muy alto. Vídeo 0:12–0:24.** Las losas se leen como rectángulos planos superpuestos: esquinas de 90 grados, cortes rectos, tamaños y giros que no construyen un pavimento comprensible. En el santuario algunas intersecciones parecen recortes que atraviesan el terreno. Delante de la escalera, varias placas tienen poco espesor visible y un contacto poco convincente con la tierra.

El problema observado es de lectura de volumen y apoyo. Una imagen aislada no permite afirmar que todas estén físicamente flotando. Sí permite ver que su silueta y sus encuentros no comunican el peso de una piedra enterrada o un suelo antiguo roto. Es especialmente visible porque están junto a la jugadora y en el centro del recorrido.

![Fotograma original del vídeo a los 16 segundos](../output/revision_piloto_v3_2026-12-05/video_16s.png)

### Coherencia de la piedra y de la arquitectura

**Impacto muy alto. Vídeo 0:16–0:24; captura previa de la escalera.** La escalera tiene aristas, fracturas y una textura marcada. El muro contiguo tiene piezas muy redondeadas, con superficies suaves y juntas bastante regulares. Los menhires tienen otra escala de detalle y grandes caras casi lisas. Compartir una gama de color no elimina estas diferencias de lenguaje geométrico.

Los bloques nuevos tienen aspecto blando. La acumulación de redondeos y el musgo oscuro sobre sus caras superiores debilitan la sensación de granito. En las rocas grandes, el musgo también forma mantos amplios y bastante uniformes, mientras la transición a la piedra resulta poco variada.

En la captura previa de la escalera se aprecia además una franja oscura entre su coronación y el terreno superior. Ese encuentro refuerza la sensación de piezas colocadas por separado. La línea recta de un muro de contención es coherente con su función; lo que falla es su relación de formas, escala y contacto con el resto.

### Helechos y arbustos con poco volumen

**Impacto muy alto. Vídeo 0:00, 0:22 y 1:08.** Muchos helechos se ven como siluetas claras, casi estampadas. Las hojas conservan un brillo y un valor muy parecidos dentro de cada mata, con poca diferenciación entre base, interior y puntas. Algunos arbustos, en cambio, forman manchas muy oscuras. El contraste entre ambos tratamientos hace más visibles las familias de assets.

Las hojas individuales y las tarjetas se reconocen antes que el volumen de la planta. Las matas claras junto a muros y troncos llaman demasiado la atención y ocultan juntas o contactos que deberían ayudar a entender el volumen. Aquí la referencia de Kena pide una lectura de masas más sólida; la de Tiny Glade pide una simplificación más coherente.

### Suelo y reparto de la vegetación

**Impacto alto. Vídeo 0:00–0:12 y 1:08.** Persisten zonas de césped muy uniforme junto a otras cubiertas de briznas y helechos pequeños. El cambio entre ambas puede parecer una máscara de densidad. Los senderos tienen una orla verde algo borrosa; en ciertos puntos se lee como verde pintado encima del camino. La arena del río forma una banda amplia y bastante continua.

Hay mucho detalle pequeño y poco desarrollo intermedio entre el terreno liso y las plantas completas. La distribución todavía comunica poco desgaste por paso, acumulación de materia bajo árboles o adaptación alrededor de piedras. El suelo del bosque necesita contar de forma más clara por qué cambia de una zona a otra.

La altura del terreno ayuda al recorrido, pero desde esta cámara su volumen todavía queda subordinado a la textura de hierba y al detalle menudo.

### Bases de árboles y raíces

**Impacto alto. Vídeo 0:42 y 1:08; captura previa del bosque norte.** Varias raíces salen como brazos estrechos por encima del suelo, con puntas que se leen suspendidas. La repetición de ese patrón en muchos troncos resulta más evidente que la adaptación al terreno. Los corros de hojas marrones alrededor de las bases también se reconocen como un recurso repetido.

El tronco, sus raíces, la hojarasca y el sotobosque aún no forman una base continua. Es una diferencia importante frente al bosque de Kena: el pie del árbol debería comunicar arraigo y peso incluso cuando está rodeado de vegetación.

![Fotograma original del vídeo a los 68 segundos](../output/revision_piloto_v3_2026-12-05/video_68s.png)

### Luz y rayos ambientales

**Impacto alto. Vídeo 0:22 y 0:42–0:52.** El tono de tarde funciona, pero los haces amarillos ocupan mucha superficie y en ciertos ángulos se convierten en un velo luminoso. Atraviesan personajes y zonas de atención, reducen contraste y compiten con el santuario. La atmósfera aporta presencia, pero su intensidad resulta poco selectiva.

La separación entre luz cálida, sombra y fondo aún es débil en algunos planos. En el bosque predominan verdes y amarillos próximos; en los claros los rayos aclaran todavía más superficies ya luminosas. El resultado tiene menos profundidad de la que sugieren los árboles y la composición del mapa.

Los haces forman parte de la iluminación ambiental de esta revisión. Los VFX de hechizos se mantienen fuera del rediseño.

![Fotograma original del vídeo a los 42 segundos](../output/revision_piloto_v3_2026-12-05/video_42s.png)

### Jerarquía del santuario y densidad de detalle

**Impacto alto. Vídeo 0:20–0:24.** El altar cian es reconocible y el recinto circular da identidad al lugar. A su alrededor, losas, helechos claros, remates de musgo, piedras verticales, motas y rayos se disputan la atención. La silueta arquitectónica queda parcialmente diluida entre detalles de peso visual parecido.

Faltan zonas de descanso que permitan apreciar la forma principal y dirigir la vista. Esto afecta especialmente a la cámara A4, donde la escala en pantalla comprime mucho del detalle fino. La ruina debería sostener su interés por sus volúmenes y su composición, además de por el símbolo luminoso.

La captura previa de la casa de castro muestra una situación similar: la ruina circular es comprensible, pero la vegetación ocupa buena parte de sus huecos y los bloques redondeados dominan la lectura material.

### Lectura durante el combate

**Impacto alto para el uso real. Vídeo 0:40–0:56.** Los rayos, el suelo iluminado, el fuego y los tonos cálidos de los enemigos coinciden en varias zonas. El círculo y los indicadores ayudan a localizar la acción, pero el escenario deja poco margen de contraste cuando aparecen los efectos.

Esta es una debilidad del fondo jugable que se puede diagnosticar con los VFX existentes. La prueba importante es que se distingan cuerpos, movimiento y zonas de acción sobre el entorno iluminado, incluso con vegetación cerca de los pies.

### Orilla terrestre y apoyos del puente

**Impacto medio alto. Vídeo 0:12–0:16.** La franja de arena tiene una anchura y una continuidad que la hacen parecer una playa uniforme. Los accesos al puente acumulan cambios de material y losas poco integradas. Bajo sus laterales se siguen reconociendo volúmenes rectangulares anaranjados que contrastan con los nuevos sillares.

La continuidad a resolver está en la tierra seca, los accesos y la arquitectura. No implica cambiar la lámina de agua, sus efectos, su color ni el fondo, que quedan protegidos.

## Comprobaciones técnicas que ayudan a interpretar las imágenes

### Gradiente de altura del follaje

El shader calcula su altura relativa a partir de `local.y` en [v3_follaje.gdshader](../laboratorios/piloto_v3/v3_follaje.gdshader). La preparación del material utiliza asimismo `a_malla.size.y` en [piloto_arte_v3.gd](../laboratorios/piloto_v3/piloto_arte_v3.gd), alrededor de las líneas 913–919. Sin embargo, al menos el roble [pn_meadows_oak3.tscn](../arte/pure_nature/juego/pn_meadows_oak3.tscn) tiene una rotación de importación que lleva el eje Y local al plano horizontal. El agrupado conserva esa transformación en las instancias.

Esto deja una inconsistencia concreta entre el eje que el shader interpreta como altura y el eje vertical de ese asset en escena. Puede afectar al reparto del color y al sesgo de las normales. Su efecto exacto sobre la imagen necesita una comparación controlada; no demuestra por sí solo la causa de todos los helechos pálidos ni de toda la iluminación del bosque. La distinción entre espacio local y mundial está documentada en la [referencia oficial de shaders espaciales de Godot](https://docs.godotengine.org/en/stable/tutorials/shaders/shader_reference/spatial_shader.html#vertex-built-ins).

### Tratamiento existente del follaje

La V3 ya incluye normales de copa, contraluz, iluminación de cielo propia y ocultación del follaje cercano a cámara y delante de la jugadora. El diagnóstico es sobre el resultado visible de esos recursos. No corresponde tratarlos como funciones ausentes. El tramado del tronco cercano se aprecia en el fotograma de 1:08; su transición en movimiento necesita una revisión específica para juzgarla.

### Rayos ambientales

La atmósfera usa láminas cruzadas con mezcla aditiva, documentadas en [v3_rayo.gdshader](../laboratorios/piloto_v3/v3_rayo.gdshader) y creadas por `_atmosfera()` en el script del piloto. Esto es consistente con los haces anchos y luminosos visibles. No se ha hecho una prueba A/B para atribuir a los rayos toda la pérdida de contraste.

### Colores de depuración

Las superficies moradas, rojas y verdes de 1:00 corresponden al visor de colisiones F10 de [playlog_3d.gd](../nucleo/playlog_3d.gd), no a un fallo de materiales del piloto. Quedan excluidas de los problemas artísticos.

### Rendimiento observado

El contador del vídeo muestra 40 fps cerca del puente a 0:12 y valores de unos 48–53 fps en parte del combate, además de tramos a 60. Son lecturas puntuales durante una grabación; no son una medición de coste atribuible exclusivamente al arte ni una prueba de tirones.

La [medición anterior de la V3](PILOTO_ARTE_V3_2026-12-05.md) recoge vistas estáticas sin combate por debajo de 16,7 ms. Ese resultado no asegura el mismo margen durante el recorrido y la acción del vídeo. El coste sigue siendo un condicionante para las siguientes decisiones, aunque la prioridad acordada sea la calidad visual.

## Capturas para preparar el siguiente paso

Se han guardado 13 fotogramas PNG del vídeo sin retoque. El [manifiesto](../output/revision_piloto_v3_2026-12-05/fotogramas.json) conserva tiempos y procedencia.

| Momento | Evidencia principal |
|---|---|
| [0:00](../output/revision_piloto_v3_2026-12-05/video_00s.png) | Camino, reparto de hierba y helechos claros |
| [0:12](../output/revision_piloto_v3_2026-12-05/video_12s.png) | Puente, apoyos y franja de arena |
| [0:16](../output/revision_piloto_v3_2026-12-05/video_16s.png) | Escalera, losas y mezcla de lenguajes de piedra |
| [0:22](../output/revision_piloto_v3_2026-12-05/video_22s.png) | Santuario, densidad y jerarquía |
| [0:42](../output/revision_piloto_v3_2026-12-05/video_42s.png) | Rayos ambientales y contraste durante el combate |
| [1:00](../output/revision_piloto_v3_2026-12-05/video_60s.png) | Visor de colisiones, excluido del diagnóstico artístico |
| [1:08](../output/revision_piloto_v3_2026-12-05/video_68s.png) | Raíces, roca, sotobosque y contacto con terreno |

Las capturas de mayor resolución ya existentes están en [la galería anterior de la V3](capturas/piloto_arte_v3_2026-12-05/index.html). En particular, escalera, casa de castro y bosque norte ayudan a comprobar que parte de los defectos de volumen y material persiste fuera de la compresión del vídeo.
