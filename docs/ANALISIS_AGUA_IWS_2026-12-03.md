# Análisis del agua de Godot 4 Water test

3 de diciembre de 2026 · Paquete Godot_4_Water_TEST_Runnable_260516.7z

**Su mayor aportación a Magic Symbols es la combinación de movimiento a varias escalas, óptica y respuesta de los objetos.** El sistema, denominado IWS dentro del paquete, construye agua convincente sobre superficies predefinidas. Nuestra simulación de cantidades, cauces y reboses resuelve otra parte del problema y debe seguir siendo la autoridad de los puzles.

Hay un hallazgo especialmente útil: **en la comparación controlada, buena parte del brillo fragmentado que da vida a la superficie procede de las normales pequeñas, no del efecto adicional de destellos**. Al quitar el microdetalle, el reflejo del sol pasa de muchas manchas a un disco liso. Esto orienta mejor el siguiente ajuste que añadir más chispas.

[Abrir la galería y el comparador de capas](ANALISIS_AGUA_IWS_2026-12-03.html).

## Alcance y evidencias

Se han extraído los 198 recursos del PCK incrustado y verificado sus MD5. El motor es Godot 4.6.2 Mono, compilación oficial `71f334935`; la aplicación utiliza .NET 8. El paquete contiene un gestor C# legible de 25.235 bytes, 17 archivos C# de un solo byte que actúan como referencias de exportación, siete scripts GDScript compilados y nueve recursos de shaders compute compilados. El shader de superficie sí está en texto, con 38.418 bytes.

La DLL de la aplicación se ha reconstruido con ILSpy para examinar simulación, consultas, flotación, emisores, renderizado y gestión. Esa reconstrucción conserva la lógica compilada, pero no recupera los comentarios ni necesariamente los nombres originales de variables locales. Los compute se han inspeccionado como SPIR-V, junto a su código de despacho C#: no se presentan como fuentes GLSL originales recuperadas.

Se ha ejecutado el original y una copia de diagnóstico con el mismo motor, DLL y recursos, en Vulkan/Forward+ sobre RTX 3070. La copia añade una escena de inspección, cámaras y capturas; retira el autoload de consola que falla por recursos ausentes. Para las comparaciones de capas se inmovilizan los objetos y las actualizaciones de agua antes de variar un único uniform. Las once capturas son de 1280 × 720 y se han revisado visualmente. No se ha hecho una sesión de controles manuales: el control de ventanas disponible falló al inicializarse y se empleó instrumentación nativa del motor.

El archivo de Downloads y el ejecutable extraído original se mantienen intactos. Las copias instrumentadas están separadas dentro de `output/analisis_agua_iws_2026-12-03/` y no se integran en el juego.

| Evidencia | Ubicación |
|---|---|
| Inventario y comprobación de los 198 recursos | [inventario_pck.json](../output/analisis_agua_iws_2026-12-03/inventario_pck.json) |
| Lógica C# reconstruida | [dll_reconstruida.cs](../output/analisis_agua_iws_2026-12-03/dll_reconstruida.cs) |
| Shader de superficie original | [water_surface.gdshader](../output/analisis_agua_iws_2026-12-03/recursos/interactive_water_system/rendering/surface/water_surface.gdshader) |
| Escena y ajustes efectivos | [escena_original.tscn](../output/analisis_agua_iws_2026-12-03/escena_original.tscn) y [nodos_runtime.json](../output/analisis_agua_iws_2026-12-03/nodos_runtime.json) |
| Ejecución original | [original.log](../output/analisis_agua_iws_2026-12-03/original.log) y [original.err](../output/analisis_agua_iws_2026-12-03/original.err) |
| Capturas instrumentadas finales | [galeria_final.log](../output/analisis_agua_iws_2026-12-03/galeria_final.log) y [galeria_final.err](../output/analisis_agua_iws_2026-12-03/galeria_final.err) |
| Diferencias de las capas | [comparacion_capas.json](../output/analisis_agua_iws_2026-12-03/comparacion_capas.json) |

SHA-256 del 7z: `4D468164E11B5D8393973A3CCCECFE354D2AA51CA842BD77DF6C6B79257DED5E`. Del ejecutable original extraído: `5C14413F19EF94253B229BA4E1161C8F826B62708EEAE0FC58A9B7D036371316`.

## Cómo está construido

### Cuerpos de agua y geometría

`IWSWaterBody` agrupa zona, perfil, olas, simulador de ondas, renderer, malla y muestreador físico. El gestor registra los cuerpos, busca cuál contiene un punto y selecciona el relevante para la cámara.

La demo monta cinco cuerpos: tres piscinas de zona 7 × 7, una zona grande de 18 × 18 y otra alargada de 6,43 × 22,415 unidades. Usa mallas estáticas; una de las piscinas tiene `PlaneMesh` con 64 subdivisiones por eje. La DLL también contiene estrategias de malla por anillos alrededor de la cámara y por cinta, además de zonas de plano infinito y spline. Son capacidades presentes en el código, no recorridos ensayados en estas capturas.

La altura de referencia procede de la posición del cuerpo más `BaseWaterLevel`. Encima se añaden olas y perturbaciones. No se ha encontrado una red de caudales que transfiera cantidades entre piscinas ni una contabilidad de agua equivalente a `AguaSim3D.balance()`. Los campos de corriente pueden estar prescritos por perfil o textura; tener una velocidad de flujo no demuestra que se esté transportando volumen entre recipientes.

![Vista general de la demo](capturas/agua_iws_2026-12-03/vista_general.png)

### Movimiento a tres escalas

**Olas amplias:** `IWSGerstnerField` y el shader evalúan ondas parametrizadas por dirección, amplitud, longitud, velocidad y pendiente. La escena usa dos ondas de amplitudes 0,01 y 0,025, ambas de longitud 10. Su deformación no lineal y el desplazamiento horizontal evitan que todo parezca un plano que sólo sube y baja. La consulta CPU corrige iterativamente las coordenadas para aproximar dónde está la superficie desplazada.

**Ondas de interacción:** `IWSRippleSimMgr` ejecuta compute sobre texturas 512 × 512. Hay dos escalas de propagación y amortiguación; los nombres y operaciones del SPIR-V distinguen muestreos vecinos cercanos y más separados. Recibe pinceles de velocidad, desplazamiento y flujo superficial, con perfiles de impacto, cuenco o anillo. Los bordes de la textura pueden absorber o reflejar. Estos bordes no equivalen a voxelizar cualquier obstáculo del escenario.

**Microdetalle:** dos mapas de normales, con escalas y desplazamientos distintos, fragmentan la luz y la refracción. El shader mezcla ese detalle con las normales de las olas y de las perturbaciones, y reduce su presencia a distancia. Es una capa que modifica sobre todo cómo se ilumina la superficie, sin necesitar una malla igual de fina.

### Cadena de simulación GPU

El despacho reconstruido contiene esta secuencia, con barreras entre operaciones:

1. Propagación e inyección de perturbaciones en texturas alternas.
2. Actualización del historial de captura, si está disponible.
3. Copia para lectura completa a CPU, cuando se solicita ese modo.
4. Copia de la altura física a la entrada visual.
5. Suavizado horizontal y vertical.
6. Reconstrucción de normales y señales de actividad.
7. Actualización temporal de espuma y cambio de texturas de lectura y escritura.

Separar el dato usado para interacción del dato suavizado que se dibuja es una idea valiosa. No conviene trasladar un filtro visual al volumen de los puzles: alisar la imagen y redistribuir materia son operaciones diferentes.

### Transparencia y profundidad

La superficie lee color y profundidad de pantalla y reconstruye la geometría del fondo. La absorción por canales sigue una atenuación exponencial: al aumentar el recorrido bajo agua, se atenúan de forma distinta rojo, verde y azul. Se añaden dispersión, turbidez y respuesta según el ángulo de visión.

El índice de refracción del perfil es 1,333. El shader usa Fresnel para cambiar el peso del reflejo según el ángulo; la rugosidad de superficie parte de 0,06 en el perfil observado. El fondo se deforma con las normales, con comprobaciones para limitar artefactos de profundidad. Estas técnicas de pantalla dependen de lo que ya está visible en la imagen: no sustituyen una simulación óptica completa de toda la escena.

Los perfiles diferencian agua clara y turbia. En la escena observada la turbidez es 0,033 en la piscina clara y 0,21 en la turbia; también cambian colores y otros ajustes. La comparación entre piscinas ilustra dos perfiles completos, no el efecto aislado de un único parámetro.

![Agua clara](capturas/agua_iws_2026-12-03/agua_clara.png)

![Agua turbia](capturas/agua_iws_2026-12-03/agua_turbia.png)

### Reflejos y luz

La implementación contiene estrategias de reflejo planar y mediante sonda, además del camino normal del material. En la demo inspeccionada los cuerpos no tienen una estrategia de reflejo propia asignada; el log indica la alternativa Probe/SSR y el entorno tiene SSR activado. No debe atribuirse el resultado observado a una cámara de reflejo planar que no se está usando.

También pesa mucho el entorno: cielo físico, SDFGI, SSAO, SSIL, glow, exposición 0,42, contraste 1,23 y saturación 1,33. Parte del acabado procede de esa iluminación y posproducción. Copiar sólo el shader a nuestra luz no produciría automáticamente la misma imagen, y copiar esos ajustes globales cambiaría todo el juego.

El efecto adicional de destellos modifica rugosidad y especular según normal, sol, cámara y un patrón espacial. Por eso debe evaluarse junto a las normales y al reflejo del sol, no como una capa de puntos blancos independiente.

### Espuma con memoria

La espuma combina una textura temporal con inclinación de ola, actividad y compresión. El compute conserva espuma anterior, la transporta, la difunde y la hace decaer; el shader le añade textura de burbujas y mezcla orientaciones para disimular repetición. Puede seguir el flujo local almacenado en el campo de velocidad y una corriente prescrita.

Esta continuidad temporal aporta más que animar ruido en el mismo sitio: una marca puede quedar detrás de un impacto y desplazarse. En las capturas tranquilas su presencia es deliberadamente baja; no se ha aislado en una prueba de transporte prolongada de espuma.

### Cáusticas y visión bajo el agua

Las cáusticas de superficie se proyectan sobre geometría reconstruida desde la profundidad y usan proyección triplanar para las paredes. Se atenúan con profundidad y orientación y reciben deformación de las ondas. Es un efecto de iluminación aproximada mediante textura, no trazado de cada rayo de luz.

`WaterUnderEffect` es un `CompositorEffect` con callback `PostSky`. Cuando la cámara se acerca o entra en el agua, prepara datos de superficie y perfil, lee color y profundidad y ejecuta dos despachos compute con un búfer intermedio. El sistema incluye mezcla en la línea de agua, niebla, dispersión, distorsión, desenfoque y aberración cromática. Su frecuencia de actualización cambia según cuánto participa el efecto.

![Cámara bajo el agua](capturas/agua_iws_2026-12-03/bajo_agua.png)

### Flotación e interacción con objetos

`IWSBuoyancyBody` reparte puntos de flotación sobre el volumen aproximado del objeto. Puede usar marcadores manuales o una rejilla, eliminar puntos que caen fuera de la colisión, calcular volumen a partir de masa y densidad y ajustar el centro de masa para favorecer estabilidad. Usa empuje según inmersión, resistencia vertical y horizontal, amortiguación angular y límites para evitar fuerzas desproporcionadas.

Para seguir las ondas GPU, cada objeto solicita muestras en sus puntos. `IWSWaterQuerySampler` agrupa hasta 256 solicitudes por cuerpo y utiliza un anillo de tres ranuras. Lee pequeños resultados de altura, velocidad y espuma, en vez de descargar obligatoriamente toda la textura. Esa arquitectura reduce el tamaño de lectura, pero tiene latencia y puede omitir solicitudes si se llena una ranura.

En la prueba se dejaron caer caja, tronco, pato, esfera y yunque. Se confirmó la recepción de muestras GPU no nulas y el acoplamiento con flotación. Tras el asentamiento, el centro de la esfera quedó aproximadamente en Y=2,81 y el del yunque en Y=0,98, frente al nivel base Y=2,74. Las posiciones de los centros no son por sí solas una medida del porcentaje sumergido; las formas y sus centros locales son distintos.

![Prueba con cinco objetos](capturas/agua_iws_2026-12-03/flotacion.png)

## Qué aporta cada capa en la comparación

Se capturó el mismo encuadre con el estado del agua y los objetos inmovilizados. Se anuló cada parámetro por separado y se restauró antes de pasar al siguiente. La comparación usa una región fija de 405 × 295 píxeles que contiene la piscina.

| Capa anulada | Diferencia media RGB en escala 0–255 | Lectura de esta toma |
|---|---|---|
| Destellos adicionales | 0,151 | Aportación pequeña desde este ángulo y con esta luz |
| Microdetalle de normales | 4,396 | Cambia claramente la fragmentación del reflejo y el aspecto de la superficie |
| Cáusticas de superficie | 0,032 | Aportación muy tenue en este perfil y encuadre |

Son diferencias de píxeles, no porcentajes de calidad ni de rendimiento. Tampoco implican que las cáusticas o los destellos tengan poca utilidad desde todos los ángulos. El resultado sí demuestra que en esta toma **el microdetalle explica una parte sustancial del efecto que podría confundirse con destellos**.

![Superficie completa](capturas/agua_iws_2026-12-03/detalle_completo.png)

![Misma toma sin microdetalle](capturas/agua_iws_2026-12-03/detalle_sin_microdetalle.png)

## Gestión y coste

El gestor limita a 64 los impulsos compilados por paso, reserva inicialmente hasta cuatro por cuerpo activo y distribuye el presupuesto restante. Clasifica los cuerpos por distancia y visibilidad, con revisión cada 0,5 s: reduce frecuencia o suspende la simulación de perturbaciones fuera de la vista. Las distancias por defecto son 40 y 120 unidades; la suspensión profunda empieza a 40 fuera del campo de visión.

Ese ahorro es razonable para ondas decorativas. En Magic Symbols, detener una reserva o un cauce porque la cámara gira cambiaría la solución del puzle. Sólo la presentación y las perturbaciones prescindibles deberían depender de la cámara.

Hay un error relevante en el contador informativo de memoria: imprime aproximadamente 4,5 MiB por cuerpo a 512 × 512, pero no cuenta todos los recursos que crea. A partir de formatos y asignaciones de la DLL:

| Recursos por cuerpo a 512 × 512 | Tamaño calculado de sus datos |
|---|---|
| Ocho texturas R16F | 4 MiB |
| Dos texturas RGBA16F | 4 MiB |
| Seis búferes de staging de float32 | 6 MiB |
| Cuatro cachés CPU de float32 | 4 MiB de RAM |

Son al menos unos **14 MiB de datos de recursos GPU y 4 MiB de cachés CPU por cuerpo**, antes de alineación, texturas compartidas, búferes pequeños, geometría, reflejos y posproceso. Los cinco cuerpos de esta escena elevan ese subtotal a unos 70 MiB y 20 MiB, respectivamente. Los staging se crean aunque el modo de lectura completa esté desactivado. Es un cálculo de asignaciones, no una medición de memoria residente del controlador ni una predicción de FPS.

## Problemas observados en el paquete

La ejecución original termina con código 0, pero su salida de errores contiene 27 errores de script vinculados a la consola y sus dependencias ausentes, cinco errores de textura no válida en binding 3 y cinco intentos de usar un uniform set nulo. Al cerrar también informa de recursos gráficos sin liberar.

La copia de diagnóstico, sin el autoload de consola, elimina esos errores de script; conserva los cinco errores de textura y de uniform set. Esto permite separar el fallo de empaquetado de consola de los mensajes gráficos que también aparecen en el original. Las fugas al cerrar aparecen en ambas ejecuciones. No se ha asignado una causa definitiva al binding 3 ni se ha reparado la referencia.

Los pipelines de ondas, normales, espuma y muestreo se inicializan, y la prueba de objetos recibe resultados no nulos. Los mensajes gráficos no impiden observar la demo, pero su salida 0 no debe confundirse con una ejecución sin errores.

## Comparación con Magic Symbols al cierre de esta revisión

El proyecto cambió durante el análisis. Se ha vuelto a leer el estado del disco: destellos, flotación con densidad, estelas, reducción de repetición y cáusticas proyectadas ya están incorporados. El diario recoge además la decisión de Pablo de rehacer las cáusticas como luz, aplicada en `682eb2af`. No se proponen esas integraciones como trabajo nuevo.

| Aspecto | IWS | Magic Symbols actual | Mejora útil |
|---|---|---|---|
| Cantidad de agua | Nivel base y superficie perturbada | Cantidades por trocito, caudales, absorción, rebose y balance | Mantener `AguaSim3D` para las reglas |
| Silueta | Superficies definidas por zonas y mallas | Contorno dinámico de la cantidad real, con orilla GPU | Evaluar continuidad del contorno sin sustituirlo por planos fijos |
| Movimiento | Gerstner, perturbaciones GPU y microtexturas | Olas estilizadas, `AguaOndas3D` y rizado con dos escalas | Afinar cómo se mezclan normales, refracción y luz |
| Brillo | Normales y material de baja rugosidad, más glints | Destellos propios y rizado; rugosidad base 0,18 en el fragmento leído | Comparar el material completo antes de aumentar destellos |
| Profundidad | Absorción, dispersión, turbidez y Fresnel por perfil | Filtro de Beer, refracción y parámetros existentes | Reunir parámetros coherentes por bioma y profundidad |
| Cáusticas | Proyección de textura sobre geometría visible | Proyección propia rehecha como luz, con halo y manchas | Afinar intensidad y dependencia de luz en contexto; ya están implementadas |
| Flotación | Puntos volumétricos, densidad física, resistencia y lectura GPU | Cuatro sondas, densidad relativa, amortiguación, arrastre y eco CPU de ondas | Más puntos sólo para formas que las cuatro sondas no representen bien |
| Espuma | Campo temporal transportado, difundido y disipado | Ruido, eventos y estelas; no se identifica un campo temporal equivalente | Ensayar memoria local de espuma en cascadas y mecanismos |
| Cámara bajo agua | Posproceso específico | No se ha identificado un equivalente completo en esta revisión | Baja prioridad con cámara ortogonal y nado desactivado en la demo |
| Optimización | Presupuesto de impulsos, LOD, suspensión y gather | Regiones, texturas reutilizadas, cola de geometría y perfiles | Presupuestar perturbaciones sin alterar volumen ni disparadores |

Código local de comparación: [render del agua](../presentacion/agua_render_3d.gd), [fragmento integrado](../presentacion/elementos/agua_fragmento.gdshaderinc), [destellos](../presentacion/elementos/agua_destellos.gdshaderinc), [cáusticas](../presentacion/elementos/agua_causticas.gdshaderinc), [flotador](../objetos/flotador_3d.gd), [ondas](../presentacion/agua_ondas_3d.gd) y [simulación](../mundo/agua_sim_3d.gd).

## Qué haría a continuación

### Ajustar normales y respuesta del material

Prepararía una comparación de nuestra piscina con la cámara del juego, conservando el rizado ya existente (`fuerza=0,35`, `tam=2,6`) y variando su combinación con la normal de ola y la rugosidad. IWS combina normales mediante una función específica; nuestro detalle actual suma dos campos y además aporta claroscuro al color. Esa diferencia merece un ensayo antes de cambiar texturas.

El objetivo sería que el reflejo se rompa en formas pequeñas y móviles sin blanquear toda la lámina ni esconder losas. Mantendría destellos y cáusticas regulables de forma independiente para identificar qué capa aporta cada efecto. Coste bajo o medio de implementación; requiere comparación visual bajo nuestra luz.

### Crear perfiles ópticos coherentes

Agruparía claridad, absorción, refracción, rugosidad, rizado y fuerza de cáusticas para agua de bosque, cueva y pantano, partiendo de los parámetros actuales. La cámara y el arte deben seguir leyendo la profundidad y el objetivo del puzle. No trasladaría los valores 0,06 de rugosidad ni el glow del ejemplo sin compararlos en campaña. Coste medio; el beneficio es afinar el conjunto sin perseguir decenas de ajustes aislados.

### Dar memoria a la espuma donde explique una acción

Probaría un campo local pequeño alrededor de un desagüe o una caída, alimentado por eventos y corriente física. La espuma debería aparecer, desplazarse y desaparecer sin añadir materia al balance. Compararía esa alternativa con las estelas existentes; no necesita una textura 512 × 512 para cada charco. Coste medio, con control de memoria y tiempo de actualización.

### Ampliar la flotación sólo con una necesidad de contenido

Las cuatro sondas actuales son una base apropiada para troncos y cajas sencillos. Si una balsa con forma irregular o carga lateral se comporta mal, añadiría sondas configurables y una aproximación de inmersión que represente esa forma. Antes de portar una lectura GPU con latencia, conservaría la consulta CPU a nuestra agua. Coste medio para sondas configurables; bastante mayor para replicar todo el sistema físico de IWS.

### Presupuestar presentación y mantener la física independiente

Centralizaría los impactos y estelas en un presupuesto de perturbaciones, con prioridad para jugadora y mecanismos visibles. Las regiones lejanas pueden omitir rizado y partículas; la cantidad, el tiempo de vaciado, las compuertas y los detectores deben seguir avanzando igual. Esta idea encaja con nuestros perfiles y cola existentes. Coste medio.

El primer ensayo que recomiendo es **normales más material bajo la luz de PruebaPiscina**, con un flotador y una losa sumergida como referencias. Es el cambio más directamente respaldado por la comparación de capas y aprovecha las mejoras ya integradas.

## Límites de reutilización y validación pendiente

El paquete no identifica de forma suficiente al autor ni una licencia específica de IWS. El código y los recursos extraídos se conservan para análisis local; una incorporación literal necesita resolver su procedencia y condiciones. Las propuestas anteriores pueden desarrollarse con código propio y recursos del proyecto.

Queda por medir el coste aislado de cada subsistema en una partida comparable de Magic Symbols, recorrer manualmente los controles y probar las estrategias de río, plano infinito y reflejo planar que aparecen en la DLL. Tampoco se ha hecho una prueba prolongada de estrés de los 256 puntos de muestreo o de transiciones de LOD. No se atribuye al agua una tasa de FPS a partir de estas capturas.

La investigación no cambia código de producción. La extracción e instrumentación usaron el formato PCK y el formato de ajustes documentados en el [lector de paquetes de Godot 4.6](https://github.com/godotengine/godot/blob/4.6/core/io/file_access_pack.cpp) y en [ProjectSettings](https://github.com/godotengine/godot/blob/4.6/core/config/project_settings.cpp), y la biblioteca [ICSharpCode.Decompiler 9.1](https://www.nuget.org/packages/ICSharpCode.Decompiler/9.1.0.7988) para leer la DLL.
