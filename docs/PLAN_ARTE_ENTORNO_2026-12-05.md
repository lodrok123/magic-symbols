# Diagnóstico y plan de arte del entorno

> **HISTÓRICO (27/12/2026).** Documento de su fecha: describe el proyecto como era entonces y puede contradecir lo de hoy. Lo que vale está en `docs/DECISIONES_VIGENTES.md` y en el código. Se conserva porque contiene algo que no está recogido en otro sitio.

**Referencia vigente para Terrafina y Bosque 01 · 19/12/2026**

La versión C define ambos entornos y la transición entre ellos. Consultar las [fichas de dirección artística](conceptos/entornos_c/README.md) y el [atlas visual](conceptos/entornos_c/index.html).

**Antecedente del 5 de diciembre** — [bosque antiguo V2](PILOTO_BOSQUE_ANTIGUO_V2_2026-12-05.md), con [comparación frente al primer piloto](capturas/piloto_bosque_antiguo_2026-12-05/index.html). Incluye recomposición del bosque, recursos de Fantasy Forest, musgo, santuario y relieve transitable, conservando el agua.

5 de diciembre de 2026. Referencias principales acordadas con Pablo: **Tiny Glade y Kena Bridge of Spirits**. Este trabajo cubre el entorno. Los hechizos y VFX se revisarán en una segunda etapa.

El principal salto visual vendrá de dar continuidad a suelo, plantas, taludes y construcciones. La revisión de color que ya existe en el laboratorio mejora la base, pero conserva siluetas geométricas, diferencias de acabado entre recursos y un reparto de detalle que todavía se percibe como piezas superpuestas.

**El agua está protegida por decisión de Pablo.** Se conserva su aspecto actual: fondo y lecho, color, transparencia, reflejos, ondas, espuma y simulación. La intervención permitida se limita a las orillas y al encuentro de la tierra con el agua. Las pruebas de iluminación también deberán conservar la apariencia del agua; si un ajuste global la altera, se descartará o se sustituirá por un ajuste local del entorno.

## Capturas del estado actual

Se han obtenido 14 PNG nuevos de 1600 × 900 con Godot 4.7.2, Forward+ y una RTX 3070. La herramienta verifica la escritura y las dimensiones de cada imagen. La ejecución final termina con `FALLOS: 0`. Estos controles verifican las capturas, no constituyen una prueba de rendimiento.

[Abrir la galería comentada](capturas/arte_entorno_2026-12-05/index.html). [Consultar posiciones y configuración de cámara](capturas/arte_entorno_2026-12-05/capturas.json).

Las capturas ocultan el HUD y detienen los controladores de combate después de la carga. Pueden conservar efectos nacidos durante el arranque; no son propuestas de VFX. La cámara A4 usa FOV 55°, elevación 36° y distancia nominal 7 u, con las correcciones de oclusión existentes. Las fotos ORTO son controles de lectura, sin decidir todavía qué cámara llevará el juego. La animación del agua y de la vegetación avanza entre imágenes: las comparaciones de aspecto no son comparaciones exactas de píxeles.

| Capturas | Escena y alcance | Qué permiten evaluar |
|---|---|---|
| 01 a 09 | LabCamaraA, el laboratorio del vídeo, con la revisión de arte activa; 08 desactiva esa revisión y 09 usa ORTO | Claro, pinos, talud, escalera, puente, orilla y recinto |
| 10 a 12 | BosqueGen01 generado, con el laboratorio de perspectiva; revisión activa, desactivada y ORTO | Variedad real de recursos, camino y coherencia de materiales |
| 13 y 14 | RuinasCompactas interiores en A4 | Control de piedra, lectura de mecanismos y adaptación posterior a interiores |

LabCamaraA tiene `decorado_bioma` y `riqueza_suelo` desactivados por defecto. BosqueGen01 los tiene activados. Por eso el cordón de pinos repetidos del laboratorio no representa toda la variedad disponible en el bosque generado. Ambos casos tienen que figurar en la evaluación.

## Lo que ya funciona

- La protagonista conserva una silueta clara en los claros, y el acabado estilizado de piedra y vegetación ofrece una base utilizable.
- Hay mezcla de materiales del suelo, normales, variación amplia de color y máscaras bajo las copas. El trabajo siguiente consiste en coordinarlas con la geometría y la distribución de objetos.
- Existen distribución por manchas, semillas de decorado y lotes MultiMesh. Se pueden mejorar las reglas de colocación sobre estos sistemas.
- El puente y la escalera ya tienen volumen y un desgaste reconocible. Merece la pena integrar sus apoyos antes de plantear reemplazos.
- El agua es un elemento de referencia que se conserva al evaluar el resto del entorno.

## Diagnóstico de las imágenes

| Problema observado | Evidencia | Interpretación y cambio necesario |
|---|---|---|
| El claro sigue pareciendo una alfombra | 01 frente a 08; 10 frente a 11 | La revisión reduce saturación y microdetalle, pero falta una relación más fuerte entre suelo, sombra, raíces y recorridos. Conviene introducir variación por función del lugar. |
| Hierba alta en franjas y esquinas regulares | 01 y 04 | El reparto revela la construcción por casillas. Variar anchura, densidad y altura dentro de su zona jugable; preservar la lectura y función de la hierba alta. |
| Matas demasiado claras en la ribera | 04, 05 y 06 | El problema incluye color del recurso, orientación de normales y respuesta a la luz. Hay que separar el diagnóstico del material del ajuste de exposición general. |
| Las bases de ramas y algunas plantas se perciben como placas | 02 y 07 | Se ven soportes gris liláceo y tarjetas oscuras que contrastan con el césped. Revisar materiales, opacidad, orientación y forma del soporte antes de multiplicar esas piezas. |
| El bosque termina en una fila con fondo claro visible | 02 | Falta una transición entre el borde jugable, una segunda masa de árboles y el fondo escénico. Cambiar solo el color del cielo dejaría la misma estructura. |
| Talud con pared naranja continua y raíces aisladas | 03 y 04 | Mejorar escala de textura ayuda, pero quedan aristas rectas, tapa separada y una falda uniforme. Hace falta dar forma al revestimiento visible del terreno. |
| La vegetación invade el acceso a la escalera | 04 | El vestido del entorno necesita excluir accesos, peldaños, puertas y líneas de visión importantes. La composición debe usar esas restricciones. |
| El puente no termina de pertenecer a la orilla | 05 | Los accesos muestran encuentros rectos y parches de tierra distintos. Trabajar apoyos y continuidad de suelo junto al puente, conservando el cauce y el agua. |
| La orilla forma una banda de arena demasiado uniforme | 05 y 06 | Variar el lado terrestre y sus agrupaciones de plantas y cantos. El perfil en U ya existente se conserva como base. |
| El bosque generado mezcla acabados de vegetación | 10 a 12 | Hay más variedad que en el laboratorio, pero flores de tarjeta, helechos, hierba y árboles tienen contrastes y densidades visuales diferentes. Seleccionar una familia pequeña coherente antes de añadir especies. |
| En las ruinas se pierde detalle del suelo y los objetos | 13 y 14 | El paso a perspectiva necesita una revisión propia de iluminación y composición interior. Mantener el tono oscuro, recuperando la lectura de mecanismos y recorridos. Se aborda después del bosque piloto. |

![Talud actual con corte recto, revestimiento naranja y elementos de borde](capturas/arte_entorno_2026-12-05/03_talud_actual_A4.png)

![Bosque generado actual con mezcla de recursos y camino](capturas/arte_entorno_2026-12-05/10_bosque_generado_actual_A4.png)

## Sistemas que condicionan el plan

La revisión existente está en `presentacion/arte_bosque.gd` y la invoca el laboratorio de cámara, no la escena base de todos los niveles. Reduce el contraste de la hierba a 0,45, su saturación a 0,80 y el relieve de su textura a 0,55; añade zonas frías bajo los árboles y modifica las puntas de hierba. También incluye cambios de partículas ambientales y del realce de la protagonista. Su comparación A/B agrupa esas decisiones: para la próxima iteración conviene separar controles de suelo, vegetación, iluminación y vestido del escenario.

Las sombras y el posprocesado ya existen. Aunque `Hierba3D.RECIBE_SOMBRA` nace a `false`, `ContrasteLuz3D.ACTIVO` es `true` y la maqueta aplica ese preset durante `_ready()`, activando la recepción de sombras. Por tanto, **activar sombras de hierba no es una mejora pendiente identificada**. Sí queda revisar la respuesta de las distintas familias de plantas, sus normales y los valores finales bajo el preset y el ciclo de día.

Las franjas de sendero del laboratorio dependen de la tabla `SENDEROS`, que solo contiene LabCamaraA y LabEscaleras. Para llevar esa idea al bosque generado habrá que obtener los recorridos de los datos del mapa y de las entradas a las salas. Un dibujo manual para cada mapa no sería una solución general.

La ejecución avisa de referencias sin pieza: `margarita_amarilla_suelo`, `margarita_blanca_suelo`, `seta_amarilla_fina`, `musgo_suelo`, `flor_heliconia`, `seta_amarilla_alta`, `seta_pradera` y, en ruinas, cuatro IDs `pn_*`. El aviso acredita un fallo de resolución de esas referencias; su causa concreta requiere revisar el índice y las bibliotecas. Debe resolverse antes de decidir que faltan recursos nuevos.

## Qué tomar de las referencias

Estas aplicaciones son una propuesta de dirección para Magic Symbols, a partir de las imágenes revisadas.

| Referencia revisada | Rasgo que interesa | Traducción al juego |
|---|---|---|
| [Tiny Glade, capturas oficiales](https://drive.google.com/drive/folders/1NI6doU8CQUtB8a6ls0Bu4G794aLxae8l), especialmente `tiny_glade_screnshot_fullgame_4.jpg` | El camino conduce a un lugar; árboles y plantas forman márgenes; el contacto con cercas y edificios tiene detalle | Dar función a los bordes, continuidad a los accesos y un centro despejado a cada recorrido |
| Tiny Glade, `tiny_glade_screnshot_fullgame_5.jpg` y [portada oficial](https://pouncelight.games/tiny-glade/) | Materiales estilizados que responden juntos a la luz, contacto entre piedra, roca y plantas y diferencia entre planos cálidos y fríos | Fijar unas pocas familias de materiales bajo una iluminación común y revisar cada recurso dentro de la escena |
| [Kena, Path to Village Intro, Kem Yaralioglu](https://kem1995.artstation.com/projects/eaOvew?album_id=739354), imágenes 1 y 2 | Raíces, roca, suelo y vegetación forman conjuntos; el camino deja huecos legibles; la iluminación destaca un destino | Componer pequeños grupos alrededor de un santuario, una escalera o una piedra y darles una dirección de recorrido |
| [Kena, Hunter's Path, Kem Yaralioglu](https://kem1995.artstation.com/projects/aGN2LJ) | El artista describe una arena de bosque organizada alrededor de una estatua santuario | Mantener el espacio de juego abierto y concentrar la identidad del lugar en un hito y sus márgenes |

El objetivo es un bosque atlántico estilizado y luminoso, con zonas de sombra fresca y materiales mates. De Kena interesa la relación entre los elementos y la profundidad; la selección de plantas, arquitectura y símbolos seguirá la identidad gallega del proyecto. Las imágenes de Tiny Glade sirven para composición y acabado: el desenfoque de sus fotografías no será un requisito del juego.

## Escena piloto

Propuesta: un recorrido corto que una **claro, borde de bosque, puente, orilla y acceso a un talud con escalera**. LabCamaraA reúne esos casos y permite comparar con el vídeo; BosqueGen01 será el segundo control para verificar que el acabado funciona con el generador y los packs.

El piloto necesita tres puntos focales: la salida del claro, el acceso al puente y la escalera. Los centros de movimiento permanecen despejados; los bordes concentran raíces, hojas, piedra y vegetación. Una vista amplia debe reconocer los tres destinos, y las vistas cercanas deben mostrar encuentros convincentes con el suelo.

## Plan de acción por orden de ejecución

| Paso | Trabajo concreto | Archivos o sistemas principales | Entrega y criterio para avanzar | Esfuerzo relativo |
|---|---|---|---|---|
| 0 | Auditar los IDs sin pieza y seleccionar un grupo coherente de árboles, arbustos, helechos, hierba, flores, roca y ramas. Separar las opciones de la revisión experimental | `tabla_decorado_bioma.gd`, `pieza_3d.gd`, `arte_bosque.gd` y bibliotecas de piezas | Catálogo pequeño fotografiado bajo la misma luz; cada referencia resuelve a su pieza y las bases no muestran soportes discordantes | Bajo a medio |
| 1 | Fijar el acabado de suelo, piedra, madera y vegetación. Probar respuesta de las plantas a sombra, normales y contraste local. Usar el preset existente como punto de partida | `paleta_3d.gd`, `hierba_terreno.gd`, `hierba_3d.gd`, `contraste_luz_3d.gd`, `luz_zona_3d.gd`, materiales de piezas | Dos alternativas acotadas en el mismo claro; puntas y hojas conservan volumen y la protagonista se lee. El agua conserva el aspecto actual | Medio |
| 2 | Integrar el suelo con su uso: humus bajo copas, tierra en apoyos, desgaste en accesos y variación amplia. Vincular las máscaras de recorrido al mapa | Shader de suelo en `prueba_test2.gd`, `arte_bosque.gd`, datos del generador | Se entiende por dónde se transita y por qué cambia el suelo. La textura fina acompaña al volumen sin parecer pelo ni ruido uniforme | Medio |
| 3 | Reorganizar plantas en tres alturas y grupos con huecos. Reducir las bandas regulares y establecer exclusiones en escaleras, puertas, puzles y pasos | `riqueza_suelo_3d.gd`, `tabla_decorado_bioma.gd`, `hierba_3d.gd`, `arte_bosque.gd` | El acceso de la captura 04 queda claro; el borde del bosque tiene profundidad y la hierba alta mantiene su función jugable | Medio |
| 4 | Dar forma al revestimiento visual de taludes: segmentos irregulares, piedras parcialmente enterradas, continuidad entre tapa y costado y raíces agrupadas en puntos de apoyo | Bordes de terraza y suelo, `lab_camara_perspectiva_3d.gd` para el piloto y las piezas elegidas | La captura 03 deja de leerse como una caja revestida; las nuevas formas respetan las superficies transitables y las colisiones | Alto |
| 5 | Integrar construcciones: pie de escalera, umbrales, apoyos del puente, musgo y restos situados según desgaste | Colocación de piezas, acabado de suelo y máscaras de contacto | Se puede seguir el recorrido con la vista, los apoyos tienen continuidad y el decorado no invade el paso | Medio |
| 6 | Mejorar solo la ribera terrestre: variación del margen seco, agrupaciones de plantas y cantos, unión a los accesos del puente y control del brillo de arena | `orilla_natural_3d.gd`, material terrestre y decoración de borde | Comparativas 05 y 06 con mejor contacto tierra agua. Se conserva el perfil en U existente y todo el lecho, material del agua y simulación | Medio |
| 7 | Componer el fondo escénico con una segunda masa de árboles, huecos y variación de alturas. Revisar el recorrido desde varios giros | Vestido del borde, lotes de árboles y fondo de escena | La captura 02 gana profundidad y desaparece la fila única recortada contra un fondo plano, manteniendo libres los accesos | Medio |
| 8 | Validar y trasladar las reglas al bosque generado. Después preparar el equivalente de piedra e iluminación para ruinas y cueva | Exportador y decorado del generador; ajustes específicos por bioma | El acabado funciona en el piloto y en dos disposiciones generadas, en A4 y ORTO, con lectura de combate y coste medido | Medio a alto |

El primer lote de implementación debería abarcar los pasos **0 y 1**, seguido del suelo del paso 2. La selección de recursos y su respuesta a la luz fijan el objetivo de las siguientes decisiones. La geometría del talud es el cambio de mayor esfuerzo y debe basarse en ese acabado ya visible.

## Validación de cada iteración

- Repetir las posiciones de las 14 capturas, con la misma resolución y configuración de cámara. Añadir las variantes de día que afecten al acabado.
- Comparar cada cambio de forma aislada y conservar el mismo juego de piezas antes de combinar mejoras.
- Hacer un recorrido real de claro a puente y escalera, con un giro completo donde sea posible. Revisar sombras, apariciones de vegetación, oclusiones y estabilidad de las transparencias en movimiento.
- Comprobar que los peldaños, puertas y mecanismos siguen accesibles y que se leen los estados jugables del suelo y de la hierba. Los VFX existentes se usan como prueba de legibilidad sin rediseñarlos.
- Mantener una captura de control del agua. Revisar color, fondo visible, reflejos, transparencia y animación, además de verificar que sus archivos y parámetros no cambian. Las modificaciones de orilla no deben estrechar el paso del puente ni cambiar el cauce lógico.
- Medir tiempo de fotograma, llamadas de dibujo y carga de vegetación a igual recorrido. Las capturas con `--fixed-fps 60` no sirven para afirmar que se mantienen 60 FPS reales.
- Extender el acabado tras resolver los casos del piloto. Para interiores, conservar la atmósfera propia y mejorar la lectura local de los mecanismos de las capturas 13 y 14.

## Reproducir la captura

Herramienta: `herramientas/captura_arte_entorno_2026_12_05.gd`. Ejecutar desde el proyecto con el binario de consola de Godot 4.7.2, ventana de 1600 × 900 y `--fixed-fps 60`. Puede recibir `-- grupo=lab`, `-- grupo=bosque` o `-- grupo=ruinas`; sin filtro captura las tres escenas.

Para aislar cachés y registros de partida, la ejecución usada dirige `APPDATA` a `output/arte_entorno_2026-12-05/appdata`. El manifiesto registra cámara, posición, nivel, revisión de arte, renderer y GPU. La ejecución verificada está en `output/arte_entorno_2026-12-05/captura_verificada.log`.

El diagnóstico original queda conservado en estas capturas. Tras la autorización de Pablo se ha preparado un [piloto jugable de arte del entorno](PILOTO_ARTE_ENTORNO_2026-12-05.md), con [comparación visual de base y piloto](capturas/piloto_arte_entorno_2026-12-05/index.html). Incluye suelo, hierba, bosque, talud, piedra y vestido terrestre de la ribera, manteniendo el agua. El traslado de sus reglas al generador sigue pendiente de evaluar este piloto. `docs/PLAN_HOMOGENEIZAR_ARTE.md` trata el pipeline 2D anterior; este plan se refiere al entorno 3D actual y a las referencias acordadas en esta conversación.
