# Prueba controlada con recursos del juego

Abrir **E:\magic-symbols\PRUEBA_CONTROLADA_GODOT.cmd**. [Comparador visual e informe](CONTROL_RECURSOS_JUEGO_2026-12-02.html).

A utiliza la base actual. B prueba las fórmulas adaptadas con paleta y recursos del proyecto. Ninguna muestra necesita leer las texturas originales de Norn. La prueba permanece aislada del patio y de la campaña.

## Condiciones

- Nueve casos y dos cargas: una muestra y nueve copias visuales. Se conserva el inventario de una muestra; las copias no añaden materia.
- Misma geometría y transformaciones, cámara, luz, valores de materia, recurso de densidad y reloj visual 1.25 s dentro de cada comparación A/B. Un único montaje cambia materiales sin reconstruir mallas.
- Orden A–B–B–A. Pasada previa de todos los shaders; cada vuelta calienta al menos 120 fotogramas y 300 ms, y después toma 240 muestras. Interfaz oculta, VSync desactivado durante la medida.
- Se desactiva el escalado de interfaz del juego para fijar píxeles 1:1: imagen, viewport lógico y tamaño declarado de textura coinciden en 1600×1000, comprobado en las dieciocho condiciones.
- Tiempos CPU/GPU del viewport por las consultas de RenderingServer. El intervalo entre procesos se registra por separado: no es tiempo GPU. -1 significa contador no disponible.
- La tabla usa la media de las dos medianas de cada variante; no es la mediana de todos los fotogramas juntos. Los registros incluyen P95 por vuelta y los valores CPU.
- Nueve copias se muestran con una cámara más abierta: mide otra composición, no nueve veces el mismo coste de píxel. Solo comparar A con B dentro de la misma carga.

## Recursos

Se reutilizan los métodos de dibujo de objetos/material_puzle_3d.gd en una subclase del banco que omite registro de campaña, colisiones y reacciones. Caldera abollada, pila de ofrenda, frasco de aceite, sus texturas de materiales, baba y mallas greedy del juego, ruido T_Noise_Wf4/T_Noise_W5i y hoja art/fx/vapor.png. Campo de gas propio compartido por ambas variantes, sin transporte durante el muestreo. Su coste de simulación y subidas dinámicas no está medido aquí.

En B se conserva la paleta propia: no se usa el naranja de Sticky ni la hoja Epic Toon FX. El agua procedural no necesita las texturas de ruido que sí usa A; ambas variantes utilizan los mismos recipientes y la misma geometría de contenido. En la hoja se usa exactamente la misma textura y cuadro en ambas.

No se genera arte nuevo ni se modifican los assets compartidos. La auditoría enumera las rutas reales de texturas/modelos y SHA256 del código shader; las texturas de campo sin archivo se identifican como generadas. No se toca Partida.mundo ni el guardado.

## Resultado medido

Motor 4.7.2-stable (official); forward_plus; NVIDIA GeForce RTX 3070. Una ejecución exploratoria en esta máquina, no un presupuesto de una partida completa.

| Caso | Copias | GPU A ms | GPU B ms | B − A ms |
|---|---:|---:|---:|---:|
| agua_origen | 1 | 0.333 | 0.341 | 0.008 |
| agua_receptor | 1 | 0.334 | 0.345 | 0.011 |
| mezcla | 1 | 0.289 | 0.341 | 0.053 |
| aceite_separado | 1 | 0.292 | 0.341 | 0.050 |
| baba | 1 | 0.330 | 0.361 | 0.031 |
| tapon | 1 | 0.280 | 0.275 | -0.005 |
| escombro | 1 | 0.275 | 0.280 | 0.005 |
| vapor | 1 | 0.457 | 0.464 | 0.007 |
| hoja_vapor | 1 | 0.315 | 0.317 | 0.002 |
| agua_origen | 9 | 0.351 | 0.362 | 0.012 |
| agua_receptor | 9 | 0.353 | 0.363 | 0.011 |
| mezcla | 9 | 0.303 | 0.360 | 0.057 |
| aceite_separado | 9 | 0.310 | 0.361 | 0.051 |
| baba | 9 | 0.362 | 0.379 | 0.017 |
| tapon | 9 | 0.282 | 0.280 | -0.003 |
| escombro | 9 | 0.280 | 0.284 | 0.004 |
| vapor | 9 | 0.447 | 0.454 | 0.007 |
| hoja_vapor | 9 | 0.316 | 0.317 | 0.001 |

Las diferencias pequeñas deben contrastarse con el rango de las dos vueltas y el P95 de los registros. No se concluye una mejora global por sustituir shaders. La propuesta requiere decidir visualmente si el nuevo brillo/ruido aporta valor y perfilar después dentro del nivel con simulación y actores.

Las pasadas iniciales se conservaron como diagnóstico: hubo variación de arranque y se detectó una diferencia entre escalado lógico y tamaño declarado de textura. Se repitió con calentamiento mínimo y escalado desactivado; solo medicion_verificada.log / mediciones.json corresponden al protocolo final.

## Entrega y comprobación

Escena: escenas/ControlMaterialesProyecto.tscn; controlador escenas/control_materiales_proyecto.gd; materiales del banco presentacion/elementos/control_proyecto.gd. El tiempo se congela en copias locales de shaders expandidos, sin cambiar los originales.

Prueba sin ventana: herramientas/prueba_control_materiales_proyecto.gd, 47 comprobaciones sin fallos. Comprueba ida/vuelta A/B sin cambiar cámara/estado/geometría, carga x9, balance de materia, recursos propios y ausencia de cambios en el registro de campaña. Benchmark herramientas/medir_control_materiales_proyecto.gd: 18 condiciones, 17.280 muestras medidas, estado/geometría/resolución intactos y salida sin fallos. Dieciocho capturas PNG (A/B de nueve casos). Sin errores de script/shader en los registros finales.

Logs y JSON en output/control_materiales_proyecto_2026-12-02; capturas en docs/capturas/control_materiales_proyecto_2026-12-02. El botón «Medir caso A/B» escribe medicion_interactiva.json sin sobrescribir mediciones.json. Los botones y F8 alternan las variantes. No se cambia el material predeterminado del juego. Sin commit ni push.
