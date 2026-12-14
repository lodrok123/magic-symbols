# Flujo de trabajo para diseñar, probar y promover reacciones

**Prioridad tras el [censo del RomFS](ROMFS_REACTIVIDAD_TOTK_2026-12-14.md).** Seguir la secuencia de integración RF01–RF11 del [plan](PLAN_REACTIVIDAD_2026-12-14.md). En cada ficha registrar origen de los valores, canal de contacto, causa terminal, productos pendientes y propietario de la persistencia. El caso del cuenco prueba una transición temporal. La telaraña prueba una consecuencia persistente. El diagnóstico de síntesis afecta a las recompensas nuevas, sin impedir la prueba óptica.

14 de diciembre de 2026 · [Plan R0–R10](PLAN_REACTIVIDAD_2026-12-14.md) · [Expedientes E1–E8](EXPEDIENTES_REACTIVIDAD_2026-12-14.md) · [Auditoría de partida](PRUEBAS_REACTIVIDAD_2026-12-14.md)

Este es un procedimiento propuesto para el equipo. Las pruebas nuevas de la tabla son tareas pendientes salvo donde consta una ejecución. La investigación y los diagnósticos de esta revisión no activan funciones nuevas en la campaña.

## 1. Empezar por una decisión de juego

Para cada idea completar una ficha antes de programar. Si no cambia una decisión, tratarla como presentación y conservar el paso de los hechizos. Si cambia un estado, indicar el dueño y la forma de recuperación.

| Campo | Ejemplo de ficha V03 |
|---|---|
| Pregunta | ¿Puedo avanzar por detrás del vapor sin entrar en él? |
| Origen y requisito | Cuenco lleno, fuego y flecha de partida nueva. El segundo disparo sobre el recipiente vacío no crea agua |
| Receptor y unidad | Visión de un observador. Longitud de recorrido cubierta en fracciones de casilla |
| Estado antes y después | Contacto confirmado → pierde visión → recupera contacto si vuelven a cumplirse las condiciones |
| Excepción | Arquero fijo conserva puesto. Un móvil investiga el último punto visto. Conservar la excepción de la columna del jefe |
| Respuesta visible | El arquero abandona el seguimiento. La silueta de la jugadora sigue legible desde los cuatro giros |
| Control | Nube lateral, nube decorativa, pared detrás de la nube y proyectil en vuelo |
| Persistencia | Reconstruir consulta óptica a partir de fuentes restauradas. No guardar la caché |
| Coste | Consultas por paso, tramos atravesados y tiempo de IA. Comparar un observador y varios con visión compartida |
| Retirada | Desactivar la consulta intermedia por mapa manteniendo la comprobación anterior de extremos |

**Listo para construir** cuando existen ejemplo, control negativo, mapa de prueba, métrica y vía de salida. **Listo para integrar** cuando la previsión acierta, los controles se mantienen, el resultado persiste según contrato y una persona puede explicar qué cambió sin consultar el registro.

## 2. Ciclo de una entrega

| Paso | Responsable propuesto | Trabajo | Evidencia para avanzar |
|---|---|---|---|
| 1. Fijar referencia | Diseño y pruebas | Registrar revisión, cambios locales relevantes, mapa, perfil, inventario, giro, semilla si existe y tiempos | Escena reproducible con caso favorable y negativo |
| 2. Caracterizar | Juego | Observar el estado anterior, su reloj y el punto que lo modifica. Medir sin alterar el comportamiento | Registro de causa, decisión, efecto y señal. Si no se reproduce, acotar el montaje |
| 3. Resolver | Juego | Implementar el cambio mínimo en el dueño del estado. Previsión pura y aplicación única | Caso aislado, caso de dos fuentes y prueba de regresión |
| 4. Hacer legible | Arte y sonido | Probar señal de entrada, transición, duración y final. Agrupar repeticiones | Comparación con y sin sonido y con cámara en cuatro giros |
| 5. Integrar | Niveles | Colocar en un encuentro real con alternativa, retorno y reinicio local | Partida limpia y partida anterior. Confirmación del repertorio real |
| 6. Medir | Pruebas y rendimiento | Repetir estado, comparar percentiles, verificar memoria y progreso | Informe con costes, limitaciones y casos sin cubrir |
| 7. Decidir | Diseño | Conservar, ajustar o retirar. Documentar la excepción si existe | Actualizar la ficha, la prueba y el inventario en el mismo cambio |

Si lo realiza una sola persona, separar las revisiones por función. Cada entrega debe poder retirarse sin deshacer cambios de las demás. No combinar migración de guardado y cambio de reglas en el mismo experimento.

## 3. Orden ejecutable de trabajo

| Id y prioridad | Depende de | Trabajo y salida verificable |
|---|---|---|
| A00 · P0 | Referencia | Diagnóstico completado. El rodeo funciona en unos 41 s con fuego persistente. Separar la prueba geométrica del objetivo de ritmo de 12 s y contrastar el ritmo en partida antes de modificarlo |
| Q00 · P0 | Referencia | Corregir la inicialización de prueba de TrampaPared3D señalada en la primera auditoría. Exigir resumen y registro sin errores de script |
| F01 · P0 | Referencia | Anotar reloj de pared, tiempo del juego y protección restante en hierba, suelo y seto mojable. Pausar diez segundos y repetir con libro, carga y control sin pausa |
| M01 · P0 | Referencia | Conservar la matriz de 36 combinaciones y sus 13 excepciones. Añadir seto mojable con agua, calor, segundo calor, nueva agua y magma |
| V01–V10 · P0 | A00 para el móvil | Ejecutar la tabla de R1. Puede medirse óptica y arquero fijo aunque A00 siga abierto |
| C01 · P1 | M01 | Diferenciar piedra y contenido en el cuenco. Tocar ambas partes con un área no duplica consumo. Conservar objetos sin partes |
| Q01 · P1 | F01 | Consultar zona en el mismo paso que el contacto. Comparar giro de cámara, frontera de viento y humedad sin líquido |
| S01 · P1 | F01, C01 | Cargar partida anterior, nube en movimiento, atajo y cofre. Comparar masa antes y después por depósito y política |
| P01 · P1 | V03 | Comparar reposo y saturación de observadores. Medir edad del dato, cola, CPU y GPU. La calidad visual no modifica el estado |
| F02 · P1 | M01, F01 | Dos frentes para una celda. Dos contactos en el mismo paso. Comparar el orden inverso y el caso de separación física |
| F03 · P1 | S01 | Un emisor y un hechizo con tiempos superpuestos. Caracterizar 16/17 nodos adicionales y 29/30/31 estados. Verificar la fuente que queda al extinguirse la primera |
| K01 · P1 | C01, S01 | Comparar Q9 y variante con carga. Una sola autoridad de movimiento. Sin impulso perpetuo ni volumen duplicado |
| A02 · P2 | A00, V05 | Ruido de caída, móvil, arquero y origen oculto. Probar sin sonido. Último avistamiento y pista de oído separados |
| T01 · P2 | R6 | Trasladar una regla a Terra Fina, después añadir un uso alternativo y una consecuencia visible al volver |
| T02 · P2 | T01 | Validar datos de autoría, material desconocido, vínculos rotos, identificadores duplicados y requisitos inaccesibles |

**Trabajo inicial recomendado.** Conservar el control largo de A00 y medir si el ritmo comunica amenaza en partida. Abrir F01 y Q00 como diagnósticos separados. Crear en paralelo la prueba V03 sobre un montaje mínimo sin movimiento. Mantener los cambios de navegación fuera de la consulta óptica. Cuando M01 esté fijado, habilitar la nueva previsión únicamente en el piloto.

## 4. Reglas de composición y datos

### Reparto de responsabilidades

| Dato | Autoridad de partida | Observadores | Evitar |
|---|---|---|---|
| Propiedades de entrada | Materia y receta ya resuelta | Objeto, previsión | Interpretar etiquetas de manera distinta en ambos caminos |
| Masa de agua y vapor | Simulación, depósito o campo propietario | Superficie, activador, cobertura | Contar gotas visuales o condensación acumulada como reserva nueva |
| Contacto y transición | Receptor con papel activo | IA, señales y presentación | Que aplicar un efecto visual vuelva a disparar el contacto |
| Estado temporal de suelo | EstadosSuelo3D y fuente que lo mantiene | Ruta, peligro y material | Que apagar un emisor retire la contribución de otro |
| Visión y conocimiento | Cada observador | Orientación y conducta | Seguir al objetivo oculto por consultar directamente su posición |
| Resultado irreversible | Bandera estable del nivel | Puerta, diálogo, premio | Volver a otorgar botín al reconstruir una escena |

### Ensayos de concurrencia antes de imponer un orden nuevo

| Conflicto en el mismo paso | Invariante | Experimento |
|---|---|---|
| Agua y calor | Una entrada no se consume dos veces | Comparar una receta mixta con dos impactos separados. Documentar si se decide ordenarlos por tiempo de contacto |
| Deshielo y evaporación | El mismo impacto que funde no evapora en la ruta actual | Misma celda helada, parcialmente helada y líquida. Contabilizar hielo una vez |
| Viento y condensación | Agua devuelta + vapor restante + pérdidas no exceden lo disponible | Invertir orden, probar destino saturado y restauración en mitad de la transferencia |
| Dos llamas y una cuerda | Una transición de rotura y una sola consecuencia | Permutar orden de instancias y repetir al cargar |
| Reja al cerrar sobre una carga | Ningún cuerpo debe quedar dentro de una colisión imposible | Ensayar retención, retirada y recuperación de movimiento |
| Cambio de zona con trabajo pendiente | No conservar punteros a la escena anterior | Salir antes y después del paso de confirmación, regresar y comparar banderas |

### Traza mínima propuesta

Una fila por decisión con revisión, mapa, identificador estable de pieza y parte, paso físico, tiempo simulado, origen, causa raíz, padre, material, papel, estado anterior, cambio, resultado, motivo de rechazo, unidades transferidas y coste. Guardar identificadores de instancia solo como ayuda local. Desactivar la captura detallada en mediciones finales y comprobar el coste del propio registro.

Ejemplo ficticio de una sola causa y tres efectos, sin implicar que el registro ya exista.

| Paso | Causa | Receptor | Entrada | Resultado |
|---|---|---|---|---|
| 810 | 42 | cuenco_camp/contenido | calor, lleno | vacío, emisión temporal iniciada |
| 811 | 42 | visión del arquero | tramo cubierto | pierde blanco, mantiene puesto |
| 811 | 42 | visión del móvil | tramo cubierto | investiga el último punto visto |

Para probar determinismo comparar secuencias por identificadores estables y transiciones. Excluir tiempo de CPU, fotograma gráfico y posición de partículas. Comparar flotantes con la precisión del formato guardado. Guardar la primera divergencia, junto con el estado anterior.

## 5. Banco de pruebas y decisión de entrada

- **Reglas.** Ejecutar propiedades, reactivos 1–3, contacto de fuego y entorno. Verificar ausencia de mutación al apuntar y comprobar el segundo receptor tras una pieza que deja pasar.
- **Sistemas.** Ejecutar [agua y vapor](../herramientas/prueba_agua_vapor_completo.gd), [mecanismos](../herramientas/prueba_conjuntos_mecanicos.gd), [molino](../herramientas/escenario_molino_giro.gd) y [guardado completo](../herramientas/prueba_partida_entera.gd). El laboratorio experimental de vapor no acredita automáticamente la versión integrada.
- **Encuentro.** Ejecutar [IA con obstáculos](../herramientas/prueba_ia_fuego_obstaculos.gd), [previsión](../herramientas/prueba_prevision_reaccion.gd) y [puente](../herramientas/prueba_tronco_puente.gd). Verificar qué escena carga cada script. Hacer una segunda pasada por menú con Bosque 02 sin sustitución de kit.
- **Coste gráfico.** [medir_rendimiento.gd](../herramientas/medir_rendimiento.gd) requiere ventana y mide una escena quieta. Reutilizar su referencia y añadir una ruta de estrés con el mismo punto de vista. Comparar cinco pasadas emparejadas con el protocolo de R6.
- **Promoción.** Una prueba que falla impide promover la conducta que cubre. Una función experimental aislada puede continuar si no depende de ese resultado. No ajustar el umbral para convertir el fallo en éxito. Si el diseño cambia, documentar la razón y conservar la medición histórica.

Usar [la receta de ejecución en PowerShell](PRUEBAS_REACTIVIDAD_2026-12-14.md) con perfil aislado. Para la serie avanzada se usaron 30 fps fijos y límite de 5400 fotogramas. Buscar tanto FALLOS como TOTAL DE FALLOS, incluso en medio de una línea. Exigir código de salida, resumen terminal y revisión de SCRIPT ERROR, ERROR y avisos. Para la traza de IA activar `TRAZA_IA=1` solo en el proceso de prueba. Comparar con la ejecución ordinaria porque la traza vuelve a consultar caminos.

## 6. Qué se conserva al cerrar cada iteración

Una ficha de reacción con su control negativo, mapa y política de retorno. Una prueba que falle al retirar la mejora. Un registro antes y después con el mismo escenario. Una captura de la señal que usa el jugador para tomar la decisión. Una medición de coste y una respuesta clara a «¿qué posibilidad nueva descubre el jugador?». Si el equipo no puede contestar, conservar el conocimiento en laboratorio y aplazar la expansión.
