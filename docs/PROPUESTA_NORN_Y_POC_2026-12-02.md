# Propuesta de mecánicas y efectos a partir de Norn

2 de diciembre de 2026. Destino: Magic Symbols. Estado: propuesta con laboratorio aislado.

Se propone empezar por transportar agua como vapor, endurecer baba para bloquear un canal y elegir ataques del jefe según la situación. Las tres ideas aprovechan sistemas existentes y se pueden evaluar por separado. El laboratorio incorpora además dos ensayos visuales de mallas y shaders: un charco de contorno redondeado y un gas volumétrico adaptado a la cámara ortogonal.

**Abrir `laboratorios/LabNornPoC.tscn` en Godot y pulsar F6.** [Galería y guía visual](PROPUESTA_NORN_Y_POC_2026-12-02.html). Las escenas de campaña, el grimorio, los materiales oficiales y la IA existente conservan su implementación.

## Alcance y prioridades

El coste expresa complejidad relativa de integración, no jornadas estimadas. Los parámetros del banco son provisionales y no constituyen una propuesta de equilibrio para la campaña.

| Idea | Prioridad | Prueba incluida | Coste de integración y condición |
|---|---|---|---|
| Condensar vapor en agua | Alta | Evaporar, transportar y condensar; receptor conectado a AguaSim3D | Medio. Hace falta definir cantidad, persistencia y guardado de las nubes |
| Baba seca con residuo físico | Alta | Receta, tapón con colisión, bloqueo del agua y rotura | Medio. Elegir primero una utilidad: tapar canales |
| Selección contextual del jefe | Alta | Tres ataques puntuados por distancia, humedad, historial y recarga | Medio. Aplicar a un jefe y conservar anticipaciones y descansos |
| Gases que recorren salas y conductos | Media | Compuerta binaria en el puzle de vapor | Medio con red de conductos; alto con rejilla 3D. No hay difusión 3D en este banco |
| Líquidos diferentes y estratificación | Baja para la siguiente iteración | Revisión de código de referencia | Alto. Requiere un puzle que necesite dos sustancias y ampliar simulación y dibujo |
| Intensidad acumulada de estados | Media | Revisión de referencia | Medio–alto. Probar primero exposición al veneno, con información legible para el jugador |
| Regiones de simulación dormidas | Alta si las mediciones lo justifican | Revisión del planificador de Norn y caja activa actual | Medio. Despertar por impactos y cambios vecinos sin borrar agua ni contacto |
| Reconstrucción visual con presupuesto | Media | Revisión de referencia | Medio. Medir cambios grandes antes de distribuir trabajo entre fotogramas |
| Conversiones con balance y cancelación | Alta como base de los materiales nuevos | Inventarios conservados, capacidad del receptor y operación de secado sin duplicaciones | Medio. En integración, confirmar todos los productos antes de consumir la fuente |
| Inspector del hechizo paso a paso | Media | Revisión de referencia | Bajo–medio. Aprovechar `Hechizo.origen` y `describir`, que ya existen |

## Prueba de transporte de vapor

La poza comienza con ocho unidades de material. Cada aplicación de calor mueve hasta dos de agua a vapor. El viento mueve hasta dos por el conducto abierto. El frío condensa hasta dos en el receptor, cuya capacidad es seis.

Una unidad representa **0,1 u³ de agua al entrar en AguaSim3D**. Es una escala de ensayo, no una equivalencia física entre el volumen de agua y el volumen ocupado por el gas. El receptor del simulador es una celda cerrada de prueba; la maqueta del recipiente es un indicador ampliado, no una reproducción de sus dimensiones hidráulicas.

Secuencia manual:

1. Pulsar Calor en poza y Viento en conducto tres veces cada uno.
2. Pulsar Frío en receptor tres veces. Se recogen seis unidades y se completa el objetivo.
3. Reiniciar y cerrar el conducto: el viento no transporta el vapor.
4. Probar frío antes de producir vapor y repetir frío con el receptor lleno: no aparece agua nueva.
5. Evaporar las ocho unidades: al llenar el receptor quedan dos como vapor, sin consumirlas.

La condición de balance es `agua_origen + vapor_origen + vapor_destino + agua_destino = 8`. La nube usa una forma analítica para representar su cantidad. El transporte es discreto entre dos puntos, sin solver de difusión, presión ni temperatura.

Integración propuesta: dar inventario a la nube de vapor, consultar capacidad del destino y añadir el agua mediante la fachada del mundo. La fase posterior deberá incluir guardado y carga, despawn y conversión cancelada. La temperatura continua queda fuera de la primera integración: los impactos con etiquetas `calor`, `viento` y `frio` son suficientes para valorar el puzle.

## Prueba de baba endurecida

La receta del banco transforma cuatro unidades de baba húmeda en tres de residuo y una de vapor. La baba húmeda permite circular al agua; el residuo crea una colisión y cierra una celda de AguaSim3D. Tierra rompe el tapón: el residuo pasa a escombro contabilizado y la celda se reabre.

La rotura con tierra es una decisión provisional de este prototipo, no una regla tomada como existente en Norn. La costra no caduca durante el ensayo. La fuente del canal mantiene un nivel fijo, por lo que su agua no pertenece al balance finito de la receta de baba.

Secuencia manual:

1. Dejar circular el canal para ver la salida mojada.
2. Calentar la baba: aparece el tapón y el caudal a través de su celda se anula. **El agua que ya cruzó permanece aguas abajo.**
3. Repetir calor: no aparecen más residuo ni vapor.
4. Romper con tierra: el agua vuelve a circular.
5. Reiniciar y aplicar frío: no se crea un sólido.

La prueba automática también comienza con el canal seco y el tapón puesto: ninguna agua llega a la salida. Comprueba con un rayo físico que la colisión aparece y desaparece al romperlo. El modelo rechaza secar un hueco ocupado; conectar la consulta real de ocupantes queda pendiente para llevarlo a un nivel con personajes.

Primera integración propuesta: un solo objeto de baba secable para un canal, con recipiente y encaje de tamaño conocidos. El bloqueo hidráulico de celda es una simplificación. Para huecos parcialmente abiertos habría que usar las paredes entre trocitos o el límite de caudal existentes. El escombro y el vapor de esta estación solo se contabilizan: no generan recogibles ni una segunda nube utilizable.

## Prueba de selección de ataques

El selector trabaja con datos de tres ataques. Cada puntuación suma peso base, ajuste de distancia y bonificación por jugadora mojada; resta dos puntos por cada uso dentro de los tres últimos ataques. Las recargas descartan opciones. Los empates conservan el orden de la tabla y, si todos están en recarga, el jefe espera.

| Ataque | Intervalo preferido | Peso base | Peso de distancia | Bonificación mojada | Recarga |
|---|---|---|---|---|---|
| Barrido | 0–3,2 u | 1 | 4 | 0 | 3 s |
| Proyectil | 5–10 u | 1 | 4 | 0 | 2,5 s |
| Descarga | 3–8 u | 0,5 | 2 | 7,5 | 4 s |

WASD mueve la figura azul. M alterna seca y mojada. Los botones permiten colocarla cerca o lejos. El panel muestra los puntos actuales y la recarga de cada opción.

Los tres ataques utilizan una marca de impacto común para probar la decisión y la posibilidad de esquiva: fijan la posición al comenzar el aviso, esperan 1,2 s y comprueban un radio de 1,4 u. No simulan un proyectil ni un arco eléctrico. Cinco impactos terminan el ensayo; R lo reinicia. La integración deberá sustituir ese ejecutor por los ataques reales, manteniendo el selector independiente.

Primera integración propuesta: tres ataques del mismo jefe, un contexto leído al empezar la decisión y penalización de repetición. Las fases, línea de visión, terreno peligroso y teletransporte se incorporarían solo si abren una respuesta útil al jugador. La selección no debe leer entradas futuras ni seguir la posición durante una anticipación ya fijada.

## Revisión de mallas y shaders

La rama examinada es `main` de Norn, commit [`e057f26b961dcdab327f138689d92c53608f4272`](https://github.com/uuh8/Norn-The-Lost-Spells/tree/e057f26b961dcdab327f138689d92c53608f4272). La revisión se centra en sus mallas procedurales y shaders elementales; no es una auditoría de todos sus modelos o paquetes artísticos.

| Técnica observada en Norn | Comparación con Magic Symbols | Recomendación |
|---|---|---|
| Orillas por un campo continuo y triangulación del contorno | El agua actual ya sigue profundidad y corriente, con espuma y menisco; parte de una rejilla | Ensayar contorno más redondeado en charcos pequeños. El parche incluido demuestra la silueta, no la reconstrucción de una orilla dinámica |
| Onda en coordenadas mundiales y normal obtenida de sus derivadas | AguaRender3D ya usa pendientes y normales suaves; no es una carencia general del juego | Conservar el criterio en efectos nuevos. El shader del ensayo permite activar y desactivar la corrección |
| Un mismo núcleo de iluminación para agua activa y estable | El proyecto ya centraliza la paleta de agua, pero el mundo y los hechizos tienen familias distintas | Compartir color y criterios de borde cuando haya una discrepancia visual concreta; conservar el estilo aprobado |
| Muestreo triplanar para superficies cerradas | Puede evitar estiramiento en laterales y gotas, a cambio de varias muestras | Candidato para una comparación posterior de gotas grandes; no sustituir automáticamente los shaders toy |
| Gas volumétrico con 16 muestras y corte por profundidad opaca | La nube actual usa bocanadas MultiMesh, borde de suelo, burbujas y versiones ligeras | Ensayo incluido. Puede mejorar la lectura de espesor; medir solapamiento antes de reemplazar las bocanadas |
| Rayo construido desde posición de cámara en el gas original | La cámara de Norn usa perspectiva; nuestra cámara es ortogonal | El ensayo usa rayos paralelos y reconstrucción de profundidad por inversa de proyección. No trasladar sin esa adaptación |
| Interpolación de dos estados de densidad de gas y carga por versiones | Útil si se introduce un campo con actualización de baja frecuencia | Posponer hasta disponer de una densidad real; la nube analítica no necesita textura 3D |
| Marching Cubes y Surface Nets para líquidos y fuego | Nuestro agua usa altura por rejilla y los hechizos, mallas/efectos parametrizados | Reservar para chorros o volúmenes cuya silueta lo exija. No reemplazar el solver 2,5D por PBF para mejorar solo el aspecto |
| Eliminación de caras internas y unión de caras coplanares en sólidos | Útil para muchas piezas sólidas adyacentes; una roca aislada no demuestra ese beneficio | Candidato de optimización para grupos de tierra/hielo, preservando geometría de colisión y límites entre materiales |
| Fuego con cuerpo alfa y núcleo, funciones comunes y control de profundidad | FuegoToy ya tiene varias figuras, capas y código compartido | Aprovechar una pasada de profundidad solo si aparece un fallo de orden en una envolvente cerrada. Puede ocultar detalles internos y añadir trabajo |
| Reutilización de buffers y reconstrucción por regiones/versiones | Ya hay MultiMesh, recursos compartidos y actualización limitada en varios efectos | Medir creación de mallas y subidas de textura antes de incorporar otra caché |

### Qué permite comprobar la estación visual

La izquierda usa las clases reales `AguaRender3D` y `NubeVenenoVfx`. La derecha usa un parche procedural con faldón y un shader de gas original para Godot. El parche contiene 960 vértices y 1.600 triángulos; es una muestra estática, no una optimización frente al agua actual. La nube derecha integra densidad analítica en 16 muestras por píxel y no contiene una textura 3D de simulación.

La pared atraviesa ambas nubes para observar su oclusión. En el ensayo se puede ver la normal y desactivar su corrección sobre la misma malla. Pausa detiene el reloj del modelo y los shaders nuevos; los shaders existentes que usan `TIME` pueden seguir animándose.

Las geometrías y el sombreado son distintos en la comparación general. Por eso las capturas sirven para elegir una dirección visual; no demuestran reducción de coste ni superioridad frente a los efectos actuales. Para aceptar una sustitución habría que igualar volumen, cobertura de pantalla, número de instancias y cámara, y medir CPU/GPU en una escena representativa.

### Fuentes de las técnicas

- [Conversión de materiales](https://github.com/uuh8/Norn-The-Lost-Spells/blob/e057f26b961dcdab327f138689d92c53608f4272/Assets/_Project/Scripts/ElementField/Transitions/MaterialConversionProfile.cs) y [confirmación/cancelación](https://github.com/uuh8/Norn-The-Lost-Spells/blob/e057f26b961dcdab327f138689d92c53608f4272/Assets/_Project/Scripts/ElementField/Transitions/MaterialConversionTransaction.cs).
- [Selección de ataques](https://github.com/uuh8/Norn-The-Lost-Spells/blob/e057f26b961dcdab327f138689d92c53608f4272/Assets/_Project/Scripts/Character/Enemy/Boss/Core/BossSpellUtilityEvaluator.cs).
- [Orillas de líquidos estables](https://github.com/uuh8/Norn-The-Lost-Spells/blob/e057f26b961dcdab327f138689d92c53608f4272/Assets/_Project/Scripts/Rendering/ElementField/StableLiquidShoreMesher.cs), [malla Surface Nets](https://github.com/uuh8/Norn-The-Lost-Spells/blob/e057f26b961dcdab327f138689d92c53608f4272/Assets/_Project/Scripts/Rendering/ElementField/WorldWaterVolumeMeshBuilder.cs) y [Marching Cubes en GPU](https://github.com/uuh8/Norn-The-Lost-Spells/blob/e057f26b961dcdab327f138689d92c53608f4272/Assets/_Project/Art/Elemental/Compute/FluidMarchingCubes.compute).
- [Iluminación y normales del líquido](https://github.com/uuh8/Norn-The-Lost-Spells/blob/e057f26b961dcdab327f138689d92c53608f4272/Assets/_Project/Art/Elemental/Shaders/ElementLiquidSurfaceLighting.hlsl).
- [Shader volumétrico de gas](https://github.com/uuh8/Norn-The-Lost-Spells/blob/e057f26b961dcdab327f138689d92c53608f4272/Assets/_Project/Art/Shaders/RealGasVolume.shader) y [carga de densidad por regiones](https://github.com/uuh8/Norn-The-Lost-Spells/blob/e057f26b961dcdab327f138689d92c53608f4272/Assets/_Project/Scripts/Rendering/ElementField/GasFieldVolumeRenderer.cs).
- [Malla de sólidos](https://github.com/uuh8/Norn-The-Lost-Spells/blob/e057f26b961dcdab327f138689d92c53608f4272/Assets/_Project/Scripts/ElementField/Solids/FixedSolidSurfaceBuilder.cs) y [superficie de fuego](https://github.com/uuh8/Norn-The-Lost-Spells/blob/e057f26b961dcdab327f138689d92c53608f4272/Assets/_Project/Art/Elemental/Shaders/ElementFireParcelSurface.shader).

El prototipo está escrito para este proyecto: no importa scripts, modelos, texturas ni shaders de Unity. La copia de consulta permanece bajo `output/referencias/norn-lost-spells/.gdignore`.

## Archivos y ejecución

| Archivo | Función |
|---|---|
| `laboratorios/LabNornPoC.tscn` | Entrada manual con F6 |
| `laboratorios/norn_poc/laboratorio.gd` | Escena, controles y representación del banco |
| `laboratorios/norn_poc/ciclo_vapor.gd` | Inventario y capacidad del puzle de vapor |
| `laboratorios/norn_poc/baba_secable.gd` | Secado, bloqueo y rotura |
| `laboratorios/norn_poc/selector_jefe.gd` | Puntuación y recargas |
| `laboratorios/norn_poc/reactivo.gd` | Adaptador a RuneData y on_spell_hit |
| `laboratorios/norn_poc/malla_charco.gd` | Parche redondeado con faldón |
| `laboratorios/norn_poc/agua_superficie.gdshader` | Onda y normal del ensayo |
| `laboratorios/norn_poc/gas_volumen.gdshader` | Volumen analítico con oclusión |
| `herramientas/prueba_norn_poc.gd` | Reglas puras y casos negativos |
| `herramientas/prueba_norn_laboratorio.gd` | Integración, flujo, colisión y esquiva |
| `herramientas/captura_norn_poc.gd` | Cuatro capturas con renderizador real |

Comandos desde la raíz, usando el Godot local:

```powershell
& .\tools\Godot_v4.7.2-stable_win64.exe --path . res://laboratorios/LabNornPoC.tscn
& .\tools\Godot_v4.7.2-stable_win64.exe --headless --path . --script res://herramientas/prueba_norn_poc.gd
& .\tools\Godot_v4.7.2-stable_win64.exe --headless --path . --script res://herramientas/prueba_norn_laboratorio.gd
```

También se pueden ejecutar las pruebas con `tools/prueba_una.cmd prueba_norn_poc` y `tools/prueba_una.cmd prueba_norn_laboratorio`. En PowerShell el ejecutable gráfico puede devolver el control antes de terminar: las verificaciones de esta entrega esperan su proceso y leen sus logs.

## Validación y siguiente integración

Las reglas puras cubren conservación, capacidad, entradas repetidas, conducto cerrado, secado con ocupante, rotura, contexto inválido, recargas e historial limitado. La prueba de laboratorio comprueba el volumen añadido a AguaSim3D, el flujo abierto/cerrado/reabierto, la colisión del tapón, la malla finita sin triángulos degenerados y el impacto/esquiva del jefe.

Resultados y capturas se registran en `output/norn_poc_2026-12-02/` y `docs/capturas/norn_poc_2026-12-02/`. El acta final de verificación figura al final de este documento.

La promoción a campaña sería gradual: primero un puzle de condensación y otro de tapón en una escena nueva; después un jefe de prueba con su ejecutor real. Juego incorporaría inventario, guardado y reglas; Pipeline/Godot adaptarían los efectos mediante cantidades y eventos leídos del modelo. Los shaders y mallas del banco se elegirían por comparación visual y mediciones antes de modificar las familias oficiales.

### Acta de verificación

Godot 4.7.2, 2 de diciembre de 2026:

- Reglas: 29 comprobaciones, `TOTAL DE FALLOS: 0`, proceso con salida 0.
- Laboratorio: 20 comprobaciones, `TOTAL DE FALLOS: 0`, proceso con salida 0.
- Capturas: cuatro estaciones en OpenGL Compatibility y cuatro en Vulkan Forward+, sin errores de script ni compilación de shader en los logs finales, salida 0 en ambos casos. Las imágenes entregadas son las de Forward+ sobre una NVIDIA RTX 3070.
- Inspección visual de las cuatro estaciones; el panel largo se desplaza para evitar que el texto quede oculto. Enlaces locales e imágenes de la galería comprobados.

No se ha medido rendimiento CPU/GPU ni validado en campaña, guardado/carga, mando o equipos distintos. La compilación correcta y las capturas verifican que el ensayo se puede ejecutar; no convierten sus alternativas visuales en sustituciones aprobadas.
