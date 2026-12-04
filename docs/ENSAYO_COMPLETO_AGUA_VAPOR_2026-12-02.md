# Ensayo completo de agua y vapor

2 de diciembre de 2026. Implementación experimental para evaluar las mejoras derivadas de la revisión de Norn.

**Entrada:** abrir `laboratorios/LabAguaVaporCompleto.tscn` en Godot y pulsar F6. [Galería de capturas](ENSAYO_COMPLETO_AGUA_VAPOR_2026-12-02.html). También se puede entrar desde la cuarta estación del laboratorio anterior, con Abrir comparación completa.

El banco incluye las siete mejoras propuestas y una vista de conjunto. Las nuevas orillas, el campo de gas y el chorro volumétrico ya se calculan a partir de datos dinámicos. La representación actual permanece a la izquierda; el ensayo, a la derecha. Son alternativas para elegir qué incorporar posteriormente al juego.

## Cobertura de la implementación

| Mejora propuesta | Implementación en el banco |
|---|---|
| Evitar la subida redundante de agua | Intercambio de las dos texturas y una sola subida por lectura modificada; sin cambios se reutilizan. Se vuelve a enlazar el lecho y se mantiene `textura_datos` para ondas |
| Reconstruir paredes por cambios | Firmas por regiones de cinco trocitos con dos de margen. Cola con presupuesto de tres regiones por lectura; las regiones que no cambian conservan sus mallas |
| Contacto suave del vapor | Shader de la hoja de 24 fotogramas con profundidad y variante del shader procedural con el mismo fundido de contacto |
| Revisar la superposición de capas | Selector entre hoja, procedural y combinación ajustada. La combinación reduce reserva/ritmo/opacidad y se puede comparar con el efecto doble actual |
| Orillas dinámicas redondeadas | Campo continuo calculado desde la cobertura de AguaSim3D, recorte de triángulos, perfil de borde, normales del perfil y shader oficial de color/flujo/hielo/refracción |
| Volumen para nubes persistentes | Concentración 3D con difusión, viento, paredes y disipación contabilizada; textura 3D de estados anterior/actual, interpolación y rayos ortogonales/perspectivos de 8/16/32 muestras |
| Superficies continuas en chorros/gotas | Partículas reproducibles compartidas por ambos lados; campo de densidad y marching tetrahedra en celdas activas, normales por gradiente y presupuesto de triángulos |

No se sustituye ningún archivo oficial de `presentacion/`, `mundo/` o del juego. La implementación vive en `laboratorios/agua_vapor_completo/`, por herencia o composición de las clases existentes. El shader del agua experimental reutiliza el código del material actual y sustituye su etapa de vértices para alimentar la nueva orilla. Los materiales modificados del humo son copias por emisor, sin modificar la caché compartida.

## Cómo comparar

Las teclas 1–5 cambian de estación. R reinicia y Espacio pausa la actualización controlada por el banco. Los botones Girar 90° y Ortogonal / perspectiva aplican la misma cámara a ambos lados. Los dos mundos tienen la misma iluminación, tamaño de viewport y geometría opaca.

### Agua dinámica

Pulsa sobre una vista para elegir punto y utiliza Añadir agua, Evaporar, Helar, Deshelar o Poner / quitar presa. Se aplican las mismas órdenes y pasos de tiempo a las dos instancias de AguaSim3D; el dibujo no altera sus cantidades.

El selector del ensayo permite tres comparaciones:

- Agua actual: referencia también a la derecha.
- Optimización / misma forma: intercambio de texturas y regiones, manteniendo la superficie original.
- Optimización + orilla dinámica: añade el contorno continuo.

El campo de cobertura consulta agua y obstáculos de la simulación. Conserva el centro de un hueco seco de una celda rodeada de agua. La superficie no ocupa las cajas bloqueadas. Cada región consulta a sus vecinos para que los bordes compartan el mismo campo. Las alturas y el perfil se resuelven en el shader usando los dos estados del agua; si solo cambia el nivel y no la cobertura, se conserva la triangulación.

La orilla tiene una pequeña extensión visual respecto al centro de los trocitos mojados. No cambia qué casillas cuentan como agua ni las colisiones. Debe evaluarse que esa diferencia de representación siga siendo legible al colocar piezas pequeñas.

### Vapor y contacto

La referencia combina los emisores reales de hoja animada y HumoRegla usados por los eventos del juego. El ensayo conserva esos sistemas y permite separar las dos capas, regular la combinación y activar o desactivar el contacto suave.

La fuente está junto a una pared para ver la intersección. El fundido se aplica contra la profundidad opaca. No ofrece una solución general al orden de varias superficies transparentes, ni hace que el gas conozca la geometría: eso lo prueba la estación siguiente.

Las partículas originales tienen semillas aleatorias. El banco iguala el punto y momento de emisión; las partículas individuales de vapor no son una reproducción exacta entre vistas. Para una comparación estricta del contacto se debe mantener la misma variante y alternar el botón Contacto suave, observando varios ciclos.

### Nube persistente

La izquierda usa el emisor persistente actual. La derecha tiene un inventario real de concentración de `18 × 12 × 16` celdas, de lado 0,35 u. El viento y la difusión transfieren cantidad entre seis vecinos abiertos. La disipación se contabiliza aparte. Una pared completa no permite pasar cantidad, comprobado por prueba automática.

La cantidad se sube a una textura RG8 con estados anterior y actual. Las versiones evitan volver a subir un campo que permanece igual. El shader integra la densidad durante el recorrido del rayo, corta contra la profundidad opaca y usa ruido continuo para el detalle interior. La escala de opacidad y la cuantización no cambian el inventario del campo.

Prueba Viento inverso, diferentes cantidades de muestras y ambas cámaras. La fuente del banco es continua y el dominio es cerrado, con disipación. No incluye presión, temperaturas físicas ni conexión a la zona de ceguera/veneno de la campaña. Aquí se evalúa el efecto completo de dibujar un gas con densidad y movimiento espacial; su integración de jugabilidad se decidirá después.

### Chorro y gotas

Un solo conjunto de posiciones, radios y trayectorias alimenta los dos lados. La izquierda utiliza el compositor de metaballs del juego, con un adaptador para suministrarle estas partículas CPU. La derecha construye una superficie iso tridimensional desde las mismas partículas. Así se puede girar y comprobar su volumen sin cambiar el flujo entre comparaciones.

Las gotas siguen trayectorias con gravedad y terminan al alcanzar el suelo. La extracción usa marching tetrahedra y solo recorre celdas influidas por las partículas; no es una simulación PBF ni un port de los compute shaders de Unity. El límite es 64 partículas y 18.000 triángulos; la exportación indica si se alcanza el límite geométrico.

La representación volumétrica utiliza la paleta y las funciones triplanares de agua ya existentes. No añade una colisión compleja por triángulo. Las paredes de la escena permiten comprobar la oclusión visual, no son obstáculos del movimiento de las gotas en este banco.

### Conjunto

Se muestran simultáneamente agua dinámica, chorro, vapor de evaporación y nube persistente. Cada impacto de gota añade 0,025 u³ al simulador de ambos lados. El calor retira agua real y puede aportar concentración a la nube experimental. Esta escala de concentración es de ensayo: no representa una equivalencia física de volumen entre líquido y gas.

## Medidas de la ejecución entregada

Capturas con Godot 4.7.2, Forward+/Vulkan, NVIDIA RTX 3070, ventana de 1600 × 1000 y límite de 30 fotogramas por segundo. Cada estación principal se ejecutó durante aproximadamente 2,8 segundos de simulación. Son muestras breves para localizar costes, no un benchmark de campaña.

| Estación | CPU de actualización actual ms/fotograma | CPU de actualización ensayo ms/fotograma | GPU actual ms | GPU ensayo ms |
|---|---|---|---|---|
| Agua con orilla nueva | 0,258 | 6,501 | 0,812 | 1,151 |
| Vapor combinado | 0,112 | 0,041 | 0,878 | 1,718 |
| Nube persistente | 0,012 | 2,790 | 0,896 | 2,391 |
| Chorro | 0,112 | 3,428 | 2,119 | 1,037 |
| Conjunto | 0,460 | 12,328 | 2,160 | 1,958 |
| Agua optimizada con forma original | 0,279 | 0,244 | 0,868 | 1,468 |

La lectura de CPU es el tiempo de actualización de los scripts controlados por el banco: simulación de agua, lectura visual, humos procedurales y adaptadores. En el ensayo se carga también el coste de actualizar el campo de gas y de extraer la superficie del chorro, aunque se calculen antes de recorrer los dos lados. La simulación común de trayectorias, la interfaz y el resto del motor quedan fuera de esa lectura.

La lectura GPU procede del temporizador del viewport y, en la referencia de gotas, suma la subvista de densidad. Se empieza a acumular después de los dos primeros segundos; si no hay muestras positivas se muestra Sin muestra válida. Las diferencias entre vistas concurrentes, el breve muestreo y las frecuencias de la GPU impiden trasladar estas cifras directamente a FPS del juego. [Documentación de los temporizadores de RenderingServer](https://docs.godotengine.org/en/stable/classes/class_renderingserver.html#class-renderingserver-method-viewport-set-measure-render-time).

En la captura de agua se registran **58 subidas en la referencia frente a 30 en el ensayo**, con dos subidas iniciales en ambos casos. El contador de geometría no usa la misma unidad: la referencia reconstruye una malla completa y el ensayo contabiliza regiones. No debe interpretarse un número mayor de regiones como un número mayor de reconstrucciones completas.

La extracción de la superficie del chorro costó 13,811 ms en su última actualización aislada, con 1.617 triángulos. Se ejecuta a un máximo de 10 Hz; su coste entra amortizado en la media por fotograma. Ese coste de CPU es material aunque la GPU dibuje menos pasadas.

Datos completos: `output/agua_vapor_completo_2026-12-02/medidas_capturas.json`. Exportar medidas escribe otro archivo, `medidas_manuales.json`, con la configuración activa y hasta 240 lecturas recientes. No sobrescribe la captura entregada.

## Qué merece pasar a la siguiente evaluación

La reducción de subidas de textura se comprueba por operación y mantiene el resultado con la geometría original. Es el cambio más acotado para una futura integración, acompañado del reenlace de consumidores.

El contacto suave y la elección de capas pueden mejorar la integración visual del vapor. Deben elegirse viendo ciclos completos, porque la comparación de una sola imagen depende de la edad de las bocanadas.

La orilla continua cambia de forma visible la silueta, pero su generación en GDScript cuesta más CPU en esta escena. El campo de gas y la superficie del chorro añaden volumen y comportamiento espacial que la referencia no calcula; tampoco son mejoras gratuitas. El banco permite decidir su valor visual y funcional con el coste a la vista. No se recomienda activar el conjunto en campaña como una optimización general.

## Verificación y límites

- `herramientas/prueba_agua_vapor_completo.gd`: 25 comprobaciones, 0 fallos. Cobertura de orillas, huecos, obstáculos, reutilización de geometría, subidas de textura, reenlace del lecho, conservación de gas, paredes, disipación, versiones y superficie líquida finita.
- `herramientas/prueba_agua_vapor_completo_escena.gd`: 16 comprobaciones, 0 fallos. Dos mundos, cámaras iguales, órdenes y volúmenes de agua equivalentes, variantes de vapor, gas dinámico, chorro y conjunto.
- Captura con renderizador real: cinco estaciones, optimización con forma original, tres variantes de vapor, hielo y gas en perspectiva. Log final de Forward+ sin errores de script o compilación de shader.
- Regresión del banco anterior: 29 comprobaciones de reglas y 20 de laboratorio, 0 fallos. Total de las cuatro pruebas: 90 comprobaciones, 0 fallos y procesos con salida 0.
- Las once capturas también se ejecutaron en OpenGL Compatibility, con log sin errores y salida 0. Esas imágenes y medidas quedan en `output/agua_vapor_completo_2026-12-02/opengl/` y `medidas_opengl.json`; la galería usa las de Forward+.
- Pruebas y logs bajo `output/agua_vapor_completo_2026-12-02/`; imágenes bajo `docs/capturas/agua_vapor_completo_2026-12-02/`.

El banco no cambia el grimorio, los niveles, el daño, el guardado o los efectos oficiales. La extracción de malla está en CPU, con presupuesto y métricas; no pretende reproducir las prestaciones de una implementación compute de Norn. La pausa detiene las actualizaciones controladas, pero las partículas GPU y los shaders oficiales que usan su reloj propio pueden seguir animándose.

## Código entregado

La entrada es `laboratorios/LabAguaVaporCompleto.tscn`. Los módulos nuevos están en `laboratorios/agua_vapor_completo/`: `agua_referencia.gd`, `agua_experimental.gd`, `orilla_dinamica.gd`, `contacto.gdshaderinc`, `vapor_suave.gdshader`, `vapor_experimental.gd`, `humo_experimental.gd`, `campo_gas.gd`, `gas_visual.gd`, `gas_campo.gdshader`, `particulas_liquidas.gd`, `superficie_liquida.gd`, `liquido_volumen.gdshader`, `metaballs_referencia.gd` y `laboratorio.gd`.

La referencia conceptual sigue siendo Norn `main`, commit `e057f26`: [orillas](https://github.com/uuh8/Norn-The-Lost-Spells/blob/e057f26b961dcdab327f138689d92c53608f4272/Assets/_Project/Scripts/Rendering/ElementField/LiquidPuddleShape.cs), [shader de gas](https://github.com/uuh8/Norn-The-Lost-Spells/blob/e057f26b961dcdab327f138689d92c53608f4272/Assets/_Project/Art/Shaders/RealGasVolume.shader) y [reconstrucción con presupuesto](https://github.com/uuh8/Norn-The-Lost-Spells/blob/e057f26b961dcdab327f138689d92c53608f4272/Assets/_Project/Scripts/Rendering/ElementField/WaterChunkRebuildScheduler.cs). El código del ensayo es una implementación para Godot; no importa recursos de Unity.
