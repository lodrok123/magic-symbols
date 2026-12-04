# Laboratorio del efecto de agua de referencia · 3/12/2026

Implementación aislada para acercarnos al acabado observado en [Godot 4 Water test](ANALISIS_AGUA_IWS_2026-12-03.md): reflejo solar fragmentado por normales finas, fondo legible, filtrado por profundidad, ondas pequeñas y objetos flotantes. El código y las normales del ensayo son propios; no carga recursos ni DLL del ejecutable analizado.

## Nivel jugable añadido

Pablo ha elegido este acabado para probarlo jugando. Abrir **[tools/probar_agua_jugable.cmd](../tools/probar_agua_jugable.cmd)**, o F6 en [PruebaAguaReferencia.tscn](../escenas/PruebaAguaReferencia.tscn). Usa la protagonista, la cámara, el grimorio, los hechizos y la simulación del juego. Empieza en B, con agua ya puesta; no hay que esperar al llenado.

| Prueba | Cómo hacerla |
|---|---|
| Vadear | Entrar en la piscina izquierda: 0,20 u de profundidad; se baja al fondo y se sale trepando |
| Flotación y transparencia | Mirar la derecha: 0,80 u; caja y tronco flotantes, piedra hundida |
| Hechizos | Mantener y soltar 1 agua, 2 hielo o 3 viento; apuntar con el ratón. T abre el grimorio, F1 muestra la paleta |
| Comparación | Alt+V o «Comparar A/B»: cambia el shader, conserva agua y objetos |
| Material | Azul / Clara / Turbia y Microdetalle |
| Iluminación | «Luz bosque / ensayo» alterna la luz original y otra orientada hacia el reflejo. A y B usan la misma luz |
| Hielo de superficie | «Helar / fundir» aplica las acciones reales de frío/calor en el centro de la piscina honda |
| Objetos | «Reponer objetos» recupera caja, tronco y piedra |
| Movimiento | WASD, Mayús correr, Espacio saltar; +/− zoom |

La flecha de hielo dibuja su cuerpo sólido, pero en las pruebas no dejó congelación persistente de la lámina. Esa lógica general no se ha corregido en este encargo: el botón de frío/calor permite examinar el agua congelada mediante las acciones reales del mundo. No hay un nivel fijo que reponga agua: los hechizos cambian el volumen real. La piscina honda conserva las restricciones de movimiento del juego; la izquierda permite probar el vadeo.

El material nuevo se monta sobre **la geometría por regiones y las orillas dinámicas oficiales**, con las mismas lecturas interpoladas de AguaSim3D. La variante reutiliza el vértice del shader oficial en disco y cambia su fragmento; la prueba comprueba las marcas de adaptación para detectar cambios incompatibles. Conserva la textura de ondas, la estela del juego, el hielo y el aviso eléctrico; suma las normales y espuma del ensayo. Los flotadores leen las ondas del mismo modelo. No se ha modificado la fábrica global de agua ni el material de los otros niveles.

El sol del ensayo apunta a −55°/165° para que el reflejo entre en la cámara ortogonal actual de 45°. La rugosidad de **este** suelo húmedo es 0,82 para limitar su reflejo blanco con esa luz. Son ajustes de esta escena, compartidos por A/B. El HUD técnico y la paleta empiezan ocultos para despejar la vista.

![Agua nueva en el nivel jugable](capturas/agua_jugable_2026-12-03/01_nivel_agua_nueva.png)

Archivos nuevos: [nivel_jugable.gd](../laboratorios/agua_efecto_referencia/nivel_jugable.gd), [agua_jugable.gd](../laboratorios/agua_efecto_referencia/agua_jugable.gd), [fragmento_jugable.gdshaderinc](../laboratorios/agua_efecto_referencia/fragmento_jugable.gdshaderinc), [olas_jugable.gdshaderinc](../laboratorios/agua_efecto_referencia/olas_jugable.gdshaderinc) y [PtAguaReferencia.txt](../mundo/datos_nivel/mapas/PtAguaReferencia.txt).

La [prueba del nivel](../herramientas/prueba_agua_referencia_jugable.gd) recorre la orilla y el vaso con entrada WASD, comprueba el hechizo de agua, las acciones de frío/calor, los flotadores, el balance y la comparación. Capturas: [actual](capturas/agua_jugable_2026-12-03/02_nivel_agua_actual.png), [vadeo](capturas/agua_jugable_2026-12-03/03_vadeando.png), [agua añadida](capturas/agua_jugable_2026-12-03/04_tras_hechizo_agua.png) y [hielo](capturas/agua_jugable_2026-12-03/05_hielo.png). Verificación y registros de cierre en `output/agua_jugable_2026-12-03/`.

Resultado final: **23 comprobaciones, 0 fallos**, tanto sin ventana como con render Forward+/Vulkan en RTX 3070. Cinco capturas a 1600×1000 y revisión de vadeo/hielo. Sin errores de script ni compilación de shader en la ejecución revisada. Registros finales: `validacion_headless.log` y `validacion_render.log`; el estado de las capturas registra `fallos: 0` y descuadre de masa cercano a cero.

El cierre del motor registra recursos retenidos: en comprobación sin ventana, el nivel existente PruebaPiscina reproduce exactamente los mismos conteos (34 mallas, 3 materiales, 1 shader, 6 texturas y 17 instancias), comprobado con `comprobar_cierre_base.gd`. Se distingue de los errores de script/shader de ejecución. No se ha medido rendimiento ni validado cascadas, ríos grandes o la campaña completa. La variante necesita el modo de orilla GPU; en el modo CPU queda la presentación oficial. El laboratorio original de abajo sigue siendo independiente.

## Abrir y comparar

Doble clic en [tools/probar_agua_referencia.cmd](../tools/probar_agua_referencia.cmd), o abrir [LabAguaReferencia.tscn](../laboratorios/LabAguaReferencia.tscn) en Godot y pulsar **F6**. Arranca en **B · Efecto**, con el perfil azul y el agua en movimiento.

**TAB** alterna entre **A · Agua actual** (el material oficial mediante `BaseElementos.crear_agua`, con el mapa normal de Ruinas cuando está disponible) y **B · Efecto** (el material de este ensayo). Comparten piscina, AguaSim3D, objetos, cámara y luces: cambiar de modo no reinicia ni duplica el agua. La superficie A conserva su propia representación de olas; la B usa las pequeñas ondas del modelo del laboratorio.

Para juzgar el reflejo, pulsar **Espacio** y alternar **M**: al quitar el microdetalle el brillo se vuelve continuo. Probar también **Cámara juego** y **Otra luz**, porque la misma agua cambia mucho con el ángulo del sol. La segunda luz es una condición de ensayo, no una copia exacta de un bioma de campaña.

| Control | Acción |
|---|---|
| TAB / botones A y B | Comparar presentaciones sin reiniciar el estado |
| Clic sobre la piscina / Onda | Impulso de onda y espuma local |
| Arrastrar con botón derecho | Girar la cámara |
| Rueda | Acercar o alejar la cámara en perspectiva |
| Espacio / Pausa | Congelar reloj, ondas, espuma y objetos |
| M / Microdetalle | Activar las normales finas del ensayo |
| O / Olas | Activar las ondas analíticas y su lectura por los flotadores |
| Azul / Clara / Turbia | Cambiar absorción, tinte, turbidez y rugosidad de B |
| Reflejo solar / Cáusticas / Espuma | Separar las aportaciones del material B |
| Rugosidad / Microdetalle | Ajustar el material B en directo |
| Soltar caja | Añadir una caja; máximo 16 objetos |
| R / Reponer objetos | Recuperar caja, tronco y piedra iniciales |
| Cámara juego | Alternar perspectiva y ortogonal inclinada 60° |
| Otra luz | Alternar dirección, energía y resplandor de la iluminación |
| Esc | Cerrar |

## Resultado y decisiones

![Ensayo azul con microdetalle](capturas/lab_agua_referencia_2026-12-03/02_efecto.png)

Dos mapas normales periódicos de 256², generados con semilla y mipmaps, recorren la superficie a escalas y velocidades distintas. Inclinan la normal que recibe la luz real: el brillo fragmentado sale del material. Se redujo su intensidad tras revisar las capturas para conservar la lectura del fondo.

La refracción usa las ondas grandes y los impulsos, dejando el microdetalle para el reflejo. Aplicar también esas normales finas a la refracción deformaba demasiado las losas. La profundidad reconstruida de la escena controla la absorción exponencial por canal; los perfiles claro y turbio permiten comprobar su efecto. Las cáusticas aclaran suavemente el fondo.

La espuma tiene memoria en dos texturas de 128² que se alternan a 30 Hz: recibe impactos, deriva y desaparece progresivamente. Es una capa visual y no crea ni consume volumen. El desplazamiento de las tres ondas analíticas se comparte con las sondas de flotación; las ondas de interacción reutilizan `AguaOndas3D` y su eco aproximado en CPU.

![Mismo estado sin microdetalle](capturas/lab_agua_referencia_2026-12-03/03_sin_microdetalle.png)

## Archivos

| Archivo | Responsabilidad |
|---|---|
| [laboratorio.gd](../laboratorios/agua_efecto_referencia/laboratorio.gd) | Piscina, comparación, iluminación, cámara, objetos y controles |
| [modelo.gd](../laboratorios/agua_efecto_referencia/modelo.gd) | Ondas, perfiles ópticos y normales procedurales |
| [superficie.gdshader](../laboratorios/agua_efecto_referencia/superficie.gdshader) | Reflejo, refracción, filtrado, ondas y composición |
| [espuma.gd](../laboratorios/agua_efecto_referencia/espuma.gd) | Memoria local de espuma |
| [flotador.gd](../laboratorios/agua_efecto_referencia/flotador.gd) | Adaptación de las sondas del flotador existente al modelo del ensayo |
| [prueba_agua_referencia.gd](../herramientas/prueba_agua_referencia.gd) | Pruebas sin ventana |
| [captura_agua_referencia.gd](../herramientas/captura_agua_referencia.gd) | Capturas reproducibles mediante Godot |

## Verificación y límites

**20 comprobaciones, 0 fallos**, con Godot 4.7.2: derivadas de las ondas, normales reproducibles, montaje, comparación sin cambio de masa ni objetos, pausa, impactos, perfiles, material, entrada TAB pasando por la interfaz, iluminación y límite de objetos. Arranque directo de la escena y render Forward+/Vulkan en RTX 3070 sin errores de script ni shader en los registros revisados. No se ha medido el rendimiento de este laboratorio.

Capturas finales: seis a 1600×1000 y una a 1280×800 para revisar el encuadre y los controles. [Agua actual](capturas/lab_agua_referencia_2026-12-03/01_actual.png), [turbia](capturas/lab_agua_referencia_2026-12-03/04_turbia.png), [clara](capturas/lab_agua_referencia_2026-12-03/05_clara.png), [cámara de juego](capturas/lab_agua_referencia_2026-12-03/06_camara_juego.png) y [ventana pequeña](capturas/lab_agua_referencia_2026-12-03/07_ventana_pequena.png). El [estado registrado](capturas/lab_agua_referencia_2026-12-03/estado.json) conserva **65,536 u³**, con descuadre de balance **0**. Registros en `output/lab_agua_referencia_2026-12-03/`: `prueba_ui.log`, `escena.log` y `entrega.log`, con sus archivos de errores vacíos.

Es una piscina rectangular de nivel medio uniforme. La superficie B todavía necesita adaptación a las orillas dinámicas, cascadas y variaciones espaciales de altura del juego. Su eco de impactos en CPU aproxima la onda GPU; no promete coincidencia exacta de ambos campos. La advección de espuma es una deriva de ensayo y no lee corrientes físicas. El resultado permite revisar el acabado y sus parámetros; no demuestra igualdad visual con todas las condiciones del ejecutable de referencia.

Los cambios de esta implementación están en archivos nuevos del laboratorio y sus herramientas, más documentación. No sustituye el agua de campaña ni modifica sus shaders, simulación o flotadores compartidos. Sin commit ni push.
