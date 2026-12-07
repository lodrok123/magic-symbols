# Revisión de animaciones

Abre `REVISION_ANIMACIONES.cmd` desde la raíz, o esta escena con F6 en Godot: `RevisionAnimaciones.tscn`.

Ámbito: los 30 humanoides del catálogo de medidas del 6/12. Se carga cada personaje mediante Pj3D, con los clips y correcciones del juego. No incluye cuadrúpedos, desplazamiento de la IA, efectos de hechizos ni transiciones entre estados.

Los selectores muestran únicamente animaciones con avisos sin aceptar y personajes que tengan al menos una. Las aceptadas quedan ocultas; sus comentarios y decisiones se conservan en el archivo de respuestas. Al marcar Validada y pulsar Guardar valoración y actualizar lista, el clip desaparece de la lista. Si no queda ninguno se indica en pantalla.

Selecciona personaje y clip. Pulsa un aviso para detenerte en su instante; revisa desde varios ángulos, a 0.25× y fotograma a fotograma. La inclinación alterna entre 60° (juego) y 10° (inspección lateral); gira en pasos de 45°.

Para girar libremente, mantén pulsado el botón derecho sobre la escena y arrastra el ratón: horizontal para rodear al personaje y vertical para cambiar la inclinación. Al soltar recuperas el cursor. Los controles del panel conservan su uso normal; al cambiar de ventana se libera el ratón.

Valora apoyos, peso, silueta, articulaciones y continuidad del bucle. Escribe la observación y qué cambiarías, y elige Pendiente, Validada, Necesita cambios o Descartada. Guardar conserva instante y ángulo; cambiar de clip también guarda. Las valoraciones viven en `user://revision_animaciones.json` (el botón muestra la ruta absoluta).

Segunda pasada: diez clips de la jugadora incorporan correcciones aplicadas también al cargarla en el juego. Aparecen como Pendiente con una indicación de segunda pasada y los comentarios originales; la decisión anterior queda archivada en `historial`. Sus avisos siguen siendo los de la medición inicial, para contrastar el defecto observado con el movimiento corregido. La cámara recupera el ángulo guardado. En CastOneHandFront/Up/Ground puede verse el libro en la mano izquierda con la casilla Mostrar libro.

Tercera pasada: tras aceptar otros siete casos, quedan cuatro clips de jugadora_intermedia: agacharse, cargar_idle, CastOneHandFront y CastOneHandGround. Se han vuelto a ajustar las muñecas y la separación de brazos según los nuevos comentarios. Estos cuatro pasan una sola vez a Pendiente y archivan la segunda decisión sin perder la primera. Los seis clips corregidos y aceptados mantienen su versión anterior.

Goblin guerrero, segunda pasada: Idle002 incorpora el agarre de porra girado 90° según la referencia; LeftSlash reduce la torsión de muñeca y el hundimiento de pies; ManoQuemada se reconstruye desde Idle002 con una sacudida más lenta y retorno al reposo. Estos tres casos vuelven a Pendiente con el comentario original archivado. Las aceptadas y las descartadas quedan ocultas en ambos modos. Los clips corregidos siguen visibles aunque no estuvieran en el catálogo a ojo. Walk002 se usa al acercarse a la jugadora con avance de marcha ajustado a su zancada, sin alterar sus curvas aceptadas.

Los avisos son candidatos automáticos, no defectos confirmados. Un giro relativo al reposo no equivale a un límite anatómico; las proporciones chibi y los gestos expresivos necesitan juicio visual. La segunda pasada requiere tu validación: las pruebas numéricas no deciden si el gesto ya queda natural.

Revisión a ojo (6/12, noche): 65 clips sospechosos y usados por el juego se capturaron en tiras (3/4 de frente y de lado, con esqueleto azul = izquierda, rojo = derecha) y se miraron uno a uno. Quedan 32 a mejorar: 10 mal y 22 mejorables. Lo que ya validaste o descartaste aquí no entra. La casilla «Solo revisadas a ojo», encendida de serie, deja en la lista solo esos 32 (las «mal» primero) y el panel dice qué pasa, el peor instante y cómo arreglarlo. Si la apagas, vuelve la lista de todos los avisos automáticos. Catálogo: `docs/revision_animaciones_2026-12-06/CATALOGO.md`; lámina: `LAMINA_REVISION_ANIMACIONES.png` en esa misma carpeta. Para rehacerlo: `herramientas/revision_animaciones_medir.gd` (sin ventana) → `revision_animaciones/elegir_candidatos.py` → `revision_animaciones_capturar.gd` (con ventana) → `montar_tiras.py` → revisión a ojo en `veredictos_*.json` → `montar_catalogo.py` y `montar_lamina.py`.

Arreglos (6/12, noche): de las 10 «mal», 6 están arregladas y salen las PRIMERAS, en verde, con «Qué pasaba» y «Qué se ha hecho»: goblin_base · hablar (y con él benvito, elfo_base y los NPC de Sumicio), chamán · clavar y ManoQuemada, gólem · hit y levantarse, grandmaster · charged_spell_cast_001. Tres de la Santa Compaña se reclasifican: Running se ve bien en marcha (la cruz no tenía tiempo de seguir a la mano en las fotos sueltas), RollDodge no se usa en el juego y CollectObject pasa a mejorable. La décima, la mano quemada del goblin guerrero, la lleva su pasada propia. Lo que se cambió está en `docs/revision_animaciones_2026-12-06/arreglos.json`; fotos de después con `revision_animaciones_capturar.gd -- id:clip,...` (van a `fotos_despues/`) y `montar_tiras.py despues`. La lámina enseña ANTES | DESPUÉS de cada arreglada.

Quemándose del arquero (7/12): ManoQuemada quedó descartada («faltaría una animación de quemándose»). En goblin_archer_chibi salen dos propuestas como Pendiente: QuemandoseSacudida (A, ElectrocutionReaction con manotazos al pecho) y QuemandoseFuego (B, hit_fire del elemental). Solo se construyen en el lab (`correcciones_revision_arquero.gd`, `propuestas`); el juego las usará cuando `QUEMANDOSE_CLIP` diga cuál.

Prueba: `herramientas/prueba_revision_animaciones_lab.gd` guarda tus valoraciones al empezar y las devuelve al acabar (antes las pisaba: validaba el primer clip con «Observación de prueba»).
