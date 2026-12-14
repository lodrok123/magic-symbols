# R−1 · Alcance real de la copia local de TOTK y contraste de componentes

**Actualización posterior.** Ya está disponible el [análisis del RomFS extraído](ROMFS_REACTIVIDAD_TOTK_2026-12-14.md). Este documento conserva la inspección previa del NSP y la comparación pública. Para la copia local prevalecen las 59 claves medidas en el nuevo análisis sobre las 60 de la muestra pública. El ejecutable permanece fuera del estudio.

14 de diciembre de 2026 · [Plan maestro](PLAN_REACTIVIDAD_2026-12-14.md) · [Expedientes](EXPEDIENTES_REACTIVIDAD_2026-12-14.md) · [Flujo](FLUJO_REACTIVIDAD_2026-12-14.md)

**Resultado parcial.** Inspección local completada en lectura. Cero funciones descompiladas. La tabla exterior del paquete es accesible. Las cabeceras internas de contenido no son legibles en claro y no se localizó un ejecutable independiente. La comparación de perfiles de la segunda sección procede de fichas públicas. No asignar estos datos a la versión exacta de la copia.

## 1. Qué se comprobó directamente en Descargas

Archivo con identificador de nombre 0100F2C0115B6000 y sufijo v0. El nombre sugiere el paquete base. No se pudo confirmar internamente la revisión del programa. Tamaño de 17.150.681.024 bytes. Se leyó la tabla PFS0 de seis entradas, se comprobaron rangos ordenados sin solapamiento, tabla de nombres de 240 bytes, relleno inicial de 32.368 bytes a cero y coincidencia del último límite con el fin del archivo. Las dos primeras entradas corresponden a ticket y certificado. No se extrajeron ni se publican sus contenidos.

| Entrada | Desplazamiento en bytes | Longitud en bytes | Comprobación local |
|---|---:|---:|---|
| 2 · nombre terminado en .cnmt.nca | 35.264 | 3.584 | Coincide |
| 3 · contenido mayor | 38.848 | 17.148.870.656 | Coincide |
| 4 · contenido | 17.148.909.504 | 1.540.096 | Coincide |
| 5 · contenido | 17.150.449.600 | 231.424 | Coincide |

Se leyó completo cada NCA para calcular SHA-256 y se compararon los primeros 32 caracteres hexadecimales con el identificador de su nombre. Los cuatro coinciden. Es una comprobación de coherencia interna, no una autenticación con una referencia externa. La función de cada contenido no se dedujo por tamaño.

Por separado se comprobó la marca de cabecera de los cuatro NCA y se muestrearon 775 comienzos de sector de 512 bytes distribuidos por los contenidos. Ninguna muestra expuso las marcas buscadas de ejecutable o sistema de archivos. Ese muestreo no equivale a analizar cada desplazamiento. La estructura concuerda con la documentación de [NCA](https://www.switchbrew.org/wiki/NCA). Un [NSO](https://switchbrew.org/w/index.php?mobileaction=toggle_view_desktop&title=NSO0) legible permitiría identificar las secciones de programa. No se halló uno directamente utilizable en el índice ni en la búsqueda de archivos relacionados en Descargas. El dossier local de superficies naturales trata principalmente de representación.

**Qué queda pendiente.** Para analizar funciones de esta copia hace falta un ejecutable legible de la misma versión o un proyecto de análisis ya generado. Para estudiar configuración bastarían exportaciones legibles de actores y sus recursos químicos. No hacen falta credenciales ni datos de cuenta. Separar siempre versión del archivo, versión de la fuente comparativa y evidencia de cada función. No sustituir el desconocimiento del algoritmo por una interpretación de los nombres de los campos.

## 2. Contraste independiente de ocho fichas públicas de TOTK

Se comparó el primer objeto del perfil `ChemicalParam → SimpleStone → Object` en los datos publicados por Kiranico. Para cada ficha se comprobó el número de campos directos y se compararon las claves y los valores, incluidos los valores anidados, con el hidrante. MaxLife se tomó por separado de la ficha. No se presume una unidad de tiempo.

| Objeto y fuente | Comparación del perfil | MaxLife publicado |
|---|---:|---:|
| [Hidrante](https://zelda.kiranico.com/totk/data/zonai_devices/SpObj_WaterPump_A_01) | Referencia de 60 campos | 54.000 |
| [Ventilador](https://zelda.kiranico.com/totk/data/zonai_devices/SpObj_WindGenerator_A_01) | 60 de 60 iguales | 54.000 |
| [Globo](https://zelda.kiranico.com/totk/data/zonai_devices/SpObj_BalloonEnvelope_A_01) | 60 de 60 iguales | 3.600 |
| [Estabilizador](https://zelda.kiranico.com/totk/data/zonai_devices/SpObj_TiltingDoll_A_01) | 60 de 60 iguales | 54.000 |
| [Carro](https://zelda.kiranico.com/totk/data/zonai_devices/SpObj_Cart_A_01) | 60 de 60 iguales | 54.000 |
| [Rueda pequeña](https://zelda.kiranico.com/totk/data/zonai_devices/SpObj_FastWheel_A_01) | 60 de 60 iguales | 54.000 |
| [Batería](https://zelda.kiranico.com/totk/data/zonai_devices/SpObj_EnergyBank_A_01) | 60 de 60 iguales | 4.500 |
| [Bloque flotante](https://zelda.kiranico.com/es/totk/data/zonai_devices/SpObj_FloatingStone_A_01) | 60 de 60 iguales | 54.000 |

**Observación.** En esta muestra homogénea, el mismo perfil químico aparece junto a funciones distintas y tres valores de vida máxima. Se distinguen campos de material, estado inicial, referencia a masa y volumen físicos, tratamiento ambiental y peticiones ante determinadas transiciones. Que un campo exista no prueba su utilización efectiva. La muestra no permite deducir prioridades, fórmulas, frecuencia, coste, ni que todas las piezas compartan la misma instancia en memoria. Tampoco representa todas las familias de objetos del juego.

**Aplicación propia.** No usar el nombre del material para escoger qué hace el aparato. Tampoco inferir del estado inicial que un objeto posea una capacidad. Separar valores compartidos, papeles configurados por el diseñador, estado de cada instancia y efectos de progresión. El caso de control será un mismo material con papeles distintos y, después, dos piezas con papeles parecidos que producen resultados distintos.

## 3. Decisiones para Magic Symbols

[Reactivo3D](../objetos/objetos_3d.gd) ya asigna piedra al cuenco, placa, pulsador y tótem. Cuenco y surtidor comparten los papeles de recibir agua y producir vapor. La fila específica de vapor del cuenco modifica su respuesta. La [auditoría inicial](PRUEBAS_REACTIVIDAD_2026-12-14.md) registra unos 9 s para el cuenco frente a 7 s del surtidor. Conservar este comportamiento como referencia antes de generalizar.

| Capa | Autoridad propuesta | Dato que debe quedar fuera |
|---|---|---|
| Perfil de material | Catálogo de Materia. Propiedades y respuestas candidatas | Recompensas, identificadores de misión y humedad actual |
| Papel y parte receptora | Configuración del objeto. Qué acepta y si intercepta | Temporizadores de otras instancias |
| Estado local | Receptor o simulación propietaria. Contenido, tiempo y versión | Copias mutables del catálogo y efectos visuales como fuente de masa |
| Resultado del nivel | Regla y bandera estable al confirmar una transición | Cambios de estado provocados desde partículas o interfaz |

### Matriz de aceptación propuesta para R0 y R2

| Caso | Montaje y control | Condición de aceptación |
|---|---|---|
| RM01 | Cuenco lleno y placa de piedra reciben el mismo calor | Solo el recipiente con contenido genera la nube. El material por sí solo no activa la placa |
| RM02 | Dos cuencos con el mismo perfil, uno vacío | Modificar, vaciar y recargar uno no altera el otro ni el perfil |
| RM03 | Cuenco y surtidor con los dos papeles comunes | Mantener sus duraciones y señales particulares. Verificar estado antes de medir efectos |
| RM04 | Seto por defecto y seto con papel mojable | La vista previa respeta la configuración. Solo la variante mojable recibe agua en sano por ese papel |
| RM05 | Mismo impacto solapa recipiente y contenido | Un solo consumo y una sola emisión. Una señal decorativa no intercepta un segundo blanco |
| RM06 | Cargar dos instancias en orden inverso | Estado ligado al marcador estable, sin intercambio de contenidos ni reactivación de premios |
| RM07 | Cambiar solo el aspecto o la calidad de partículas | Igual estado final, duración lógica y detección enemiga. Medir aparte la legibilidad |

**Orden.** Capturar RM01–04 con las piezas existentes. Probar RM05 únicamente al introducir partes. Repetir RM06–07 antes de integrar la variante en campaña. Si los papeles existentes resuelven los casos, conservarlos y limitar el cambio a pruebas y trazabilidad. Evitar migrar el catálogo entero antes de disponer de un segundo uso real.

## 4. Condición para reabrir el análisis de funciones

Si aparece un artefacto legible, verificar versión y huella. Priorizar el lector de parámetros y el consumidor real de esos datos. Después estudiar qué evento inicia una transición, quién la confirma, si hay una ruta de actualización diferida y quién restaura el estado. Exigir por función una referencia verificable, entradas, salidas, una hipótesis alternativa y un control negativo. Una etiqueta de depuración o un campo aislado solo acredita estructura. El avance de R0 no depende de este análisis pendiente.
