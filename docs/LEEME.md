# docs/ — índice de la documentación

Los documentos están sueltos en `docs/`, salvo los de las carpetas del final. **Un documento con fecha es una fotografía de ese día** y puede haberse quedado atrás; los vivos se corrigen. Los nuevos van como `NOMBRE_AAAA-MM-DD.md` y se añaden aquí, arriba del todo en su tema.

## Documentos vivos

| documento | para qué |
|---|---|
| [GDD](GDD.md) | qué juego es y qué está decidido |
| [RUTA_DEMO](RUTA_DEMO.md) | la demo: niveles, hechizos y final |
| [CONTEXTO](CONTEXTO.md) | cómo se trabaja y vocabulario |
| [PROPIETARIOS](PROPIETARIOS.md) | quién toca qué archivo |
| [ARQUITECTURA](../ARQUITECTURA.md) | lo que el código hace hoy (en la raíz) |
| [ARQUITECTURA_MODULAR](ARQUITECTURA_MODULAR.md) | capas y contratos entre módulos |
| [DISENO_FUTURO](DISENO_FUTURO.md) | lo que se quiere y lo que falta decidir |
| [DECISIONES_CHATS](DECISIONES_CHATS.md) | decisiones de Pablo que solo estaban en los chats |
| [ESTADOS_SUELO](ESTADOS_SUELO.md) | reglas de los estados del suelo y de los personajes |
| [GLIFOS_RECETA](GLIFOS_RECETA.md), [ESPEC_HECHIZO](ESPEC_HECHIZO.md), [HECHIZO_CLASE](HECHIZO_CLASE.md) | qué hace cada glifo y cómo se construye un hechizo |
| [DANO_Y_TINTA](DANO_Y_TINTA.md) | cuánto daña y cuánto cuesta |
| [VFX_HECHIZOS_VIGENTE](VFX_HECHIZOS_VIGENTE_2026-11-13.md) | cómo se dibuja un hechizo |
| [ARTE](ARTE.md), [ASSETS_PENDIENTES](ASSETS_PENDIENTES.md) | dirección de arte; clips mínimos por personaje |
| [Editar un nivel en Godot](maqueta_3d/LEEME.md) | guía paso a paso |
| [CREDITOS](CREDITOS.md) | licencias; genera la pantalla de créditos |
| [DIARIO](DIARIO.md) | lo que hizo cada sesión; solo se añade al final |

Las tareas se llevan en el tablero de Pablo, fuera de git.

## Por temas

Dentro de cada tema, lo más reciente primero; al final, los que no llevan fecha.

### Hechizos, libro y dibujo

- [Páginas del libro: de 3 a 4 en la demo, y cómo llegar a 16](PAGINAS_LIBRO_ESCALADO_2026-12-29.md) (29/12)
- [Gamefeel del libro de hechizos](GAMEFEEL_LIBRO_2026-12-29.md) (29/12)
- [Revisión de hechizos de la demo sin glifos](REVISION_HECHIZOS_DEMO_2026-12-01.md) (1/12)
- [Hechizos de la demo: tres fichas de revisión](PLANTILLAS_REVISION_HECHIZOS_DEMO_2026-12-01.html) (1/12)
- [Primer filtro de combinaciones de la demo](FILTRO_COMBINACIONES_DEMO_2026-12-01.md) · [visual](FILTRO_COMBINACIONES_DEMO_2026-12-01.html) (1/12)
- [Previsión durante el casteo](PROPUESTA_PREVISION_CASTEO_2026-11-22.md) (22/11)
- [Libro rojo: composición del conjuro y transiciones por trazado](PROPUESTA_LIBRO_ROJO_Y_TRANSICIONES_2026-11-22.md) (22/11)
- [Plan de HECHIZOS Y LIBRO](PLAN_HECHIZOS_2026-11-22.md) (22/11) — **superado**
- [Mejoras propuestas para los hechizos de Magic Symbols](MEJORAS_HECHIZOS_MYSTRALIA_2026-11-22.md) (22/11)
- [¿Dibujar funciona en el juego? Cómo responderlo](DIBUJAR_EN_GAMEPLAY_2026-11-21.md) (21/11)
- [Libro avanzado: 2 sellos + 6 glifos](LIBRO_AVANZADO_2026-11-06.md) (6/11)
- [Síntesis elemental](SINTESIS_ELEMENTAL.md)
- [Prompt resumen: especificación de los hechizos](PROMPT_RESUMEN_HECHIZOS.md)
- [Plan: mejorar el sistema de hechizos](PLAN_SISTEMA_HECHIZOS.md)
- [Plan · El Pulso resonante: la recompensa legendaria de la Cueva](PLAN_PULSO_RESONANTE.md)
- [Hechizos que se sienten poderosos: cast points + reacción de enemigos](LAB_CASTPOINT.md)
- [Cómo se genera un hechizo en Magic Symbols (con su VFX y sus reacciones)](COMO_SE_GENERA_UN_HECHIZO.md)
- [El aspecto del apuntado](APUNTADO.md)

### VFX

- [Base elemental integrada y laboratorio visual](BASE_ELEMENTAL_Y_LABORATORIO_2026-12-02.md) · [visual](BASE_ELEMENTAL_Y_LABORATORIO_2026-12-02.html) (2/12)
- [VFX revisados con las referencias de Pablo](VFX_REFERENCIAS_LANZABLES_2026-11-30.html) (30/11)
- [VFX de los doce lanzables: muestras animadas](VFX_LANZABLES_2026-11-30.html) (30/11)
- [Lanzables 01–04: muestras desde Blender](VFX_BLENDER_LANZABLES_01_04_2026-11-30.html) (30/11)
- [Impactos de Effekseer traducidos a nuestras piezas](IMPACTOS_EFFEKSEER_2026-11-25.md) (25/11)
- [El haz de fuego y de agua revisado con Laser01 / Laser02 de Effekseer](HAZ_EFFEKSEER_2026-11-25.md) (25/11)
- [Formas de fuego, agua y tierra revisadas con el repositorio de Effekseer](FORMAS_EFFEKSEER_2026-11-25.md) (25/11)
- [Cómo monta Mages of Mystralia los VFX de los hechizos](MYSTRALIA_VFX_HECHIZOS_CODIGO_2026-11-24.md) (24/11)
- [Secuencia de mejoras para los VFX de hechizos](VFX_SECUENCIA_MEJORAS_2026-11-19.md) (19/11)
- [Revisión de VFX en laboratorio](VFX_REVISION_LAB_2026-11-19.md) (19/11)
- [Flecha de agua: prueba de nacimiento e impacto](VFX_FLECHA_AGUA_LAB_2026-11-19.md) (19/11)
- [Revisiones pendientes — VFX de los elementos](REVISIONES_PENDIENTES_2026-11-18.md) (18/11)
- [VFX de hechizos: matriz de cobertura](VFX_MATRIZ_COBERTURA_2026-11-13.md) (13/11)
- [Viento y rayo con el gas volumétrico (y dónde queda el agua)](GAS_VIENTO_RAYO_2026-11-11.md) (11/11)
- [Técnicas del repo de gas para los OTROS elementos](TECNICAS_REPO_GAS_OTROS_ELEMENTOS_2026-11-10.md) (10/11)
- [Haz de gas: port fiel a Godot 4.7 de la demo de gas 3D de three.js](HAZ_GAS_PORT_2026-11-09.md) (9/11)
- [Haz de fuego: nuestro haz contra la demo de gas de three.js](HAZ_FUEGO_VS_DEMO_2026-11-09.md) (9/11)
- [Humo toon (referencia de Pablo)](HUMO_TOON_2026-11-06.md) (6/11)
- [Propuesta: agua «toy»](PROPUESTA_AGUA_TOY_2026-11-02.md) (2/11)
- [Enganche de FuegoToy y AguaToy al juego (A1)](ENGANCHE_VFX_TOY_2026-11-02.md) (2/11)
- [Prueba 3 de VFX: cinco efectos de fuego estilo Link's Awakening / Echoes of Wisdom, por tres caminos](PRUEBA3_VFX_TOY_2026-11-01.md) (1/11)
- [Prueba 2 de VFX: fuego toon con referencia, método libre, Godot y Unreal](PRUEBA2_VFX_TOON_2026-11-01.md) (1/11)
- [Comparativa de VFX: Godot (a la manera de Unreal) frente a una POC en Unreal](COMPARATIVA_VFX_GODOT_UNREAL_2026-11-01.md) (1/11)
- [VFX de rayo y hielo: diagnóstico y propuesta](VFX_RAYO_HIELO.md)
- [Plan · VFX de los elementos y estado del mundo](PLAN_VFX_ELEMENTOS.md)

### Agua, física y reactividad

- [Química y física aplicadas a Magic Symbols](QUIMICA_FISICA_APLICADA_2026-12-15.md) (15/12)
- [R−1 · Alcance real de la copia local de TOTK y contraste de componentes](R_MENOS_1_TOTK_2026-12-14.md) (14/12)
- [Química y reacciones de TOTK · Lectura del RomFS local](ROMFS_REACTIVIDAD_TOTK_2026-12-14.md) (14/12)
- [Auditoría de reactividad · 14 de diciembre de 2026](PRUEBAS_REACTIVIDAD_2026-12-14.md) (14/12)
- [Plan de reactividad de Magic Symbols](PLAN_REACTIVIDAD_2026-12-14.md) (14/12)
- [Qué hace creíble un mundo reactivo](INVESTIGACION_BOTW_TOTK_2026-12-14.md) (14/12)
- [Flujo de trabajo para diseñar, probar y promover reacciones](FLUJO_REACTIVIDAD_2026-12-14.md) (14/12)
- [Ocho expedientes de reactividad · Magic Symbols](EXPEDIENTES_REACTIVIDAD_2026-12-14.md) (14/12)
- [Elementos reactivos: qué requiere revisión y plan de mejora](PLAN_REACTIVOS_2026-12-12.md) (12/12)
- [Revisión del nivel «agua jugable»: A (actual), B (referencia) y Echoes of Wisdom](REVISION_AGUA_JUGABLE_2026-12-03.md) (3/12)
- [Laboratorio del efecto de agua de referencia](LAB_AGUA_REFERENCIA_2026-12-03.md) (3/12)
- [El agua de Magic Symbols frente a las mejores aguas de la industria](COMPARATIVA_AGUA_INDUSTRIA_2026-12-03.md) (3/12)
- [Referencias de juegos para mejorar el agua de Magic Symbols](ANALISIS_REFERENCIAS_AGUA_2026-12-03.md) (3/12)
- [Análisis del agua de Godot 4 Water test](ANALISIS_AGUA_IWS_2026-12-03.md) · [visual](ANALISIS_AGUA_IWS_2026-12-03.html) (3/12)
- [Ensayo completo de agua y vapor](ENSAYO_COMPLETO_AGUA_VAPOR_2026-12-02.md) · [visual](ENSAYO_COMPLETO_AGUA_VAPOR_2026-12-02.html) (2/12)
- [Prueba integrada en Bosque02](REVISION_ZONA_BLENDER_2026-11-25.html) (25/11)
- [Interacciones por código: siete lotes](INTERACCIONES_CODIGO_2026-11-25.html) (25/11)
- [Variantes conectadas al juego](CONEXION_BLENDER_2026-11-25.html) (25/11)
- [Tanda de Blender: 12 variantes](BLENDER_INTERACCIONES_2026-11-25.html) (25/11)
- [Revisión de interacciones](REVISION_INTERACCIONES_2026-11-24.html) (24/11)
- [Reacciones de setas](REACCIONES_SETAS_2026-11-24.html) (24/11)
- [Combustión de objetos](COMBUSTION_OBJETOS_2026-11-24.html) (24/11)
- [Colmena y cuerda: revisión aplicada](COLMENA_CUERDA_2026-11-24.html) (24/11)
- [Magic Symbols — Sistema de reacciones elementales con el entorno](REACCIONES_ENTORNO_PROPUESTA_PABLO_2026-11-06.md) (6/11)
- [Reacciones con el entorno: cobertura actual e integración](REACCIONES_ENTORNO_2026-11-06.md) (6/11)
- [Rocas empujables y placas de peso](ROCAS_EMPUJABLES_2026-11-05.md) (5/11)
- [Barril de pólvora: explosión y área de efecto](BARRIL_EXPLOSION_2026-11-04.md) (4/11)
- [Transformaciones físicas](TRANSFORMACIONES_FISICAS.md)
- [Matriz de reactivos: qué hace cada pieza con cada estímulo](MATRIZ_REACTIVOS.md)
- [Eco · percepción y lógica de sala](LAB_ECO.md)
- [Inventario de reactividad del mundo](INVENTARIO_REACTIVIDAD_MUNDO.md)
- [Hierba 3D — por qué bloquea y cómo no cargar todo el mapa (5 de octubre de 2026)](HIERBA_OPTIMIZACION.md)
- [Empujar bloques](EMPUJAR_BLOQUES.md)
- [Agua: problemas de la mecánica de fluidos, pruebas con objetos reales y puzles para el testeo](AGUA_PUZLES.md)

### Combate y enemigos

- [Propuesta: rediseño de los avisos de ataque](PROPUESTA_AVISOS_ENEMIGOS_2026-12-06.html) (6/12)
- [24 salas de combate para los glifos demo](SALAS_COMBATE_GLIFOS_DEMO_2026-12-05.html) (5/12)
- [Avisos de ataque de enemigos · revisión SFX](REVISION_AVISOS_ENEMIGOS_2026-12-01.html) (1/12)
- [Prueba de tres avisos naturales](PRUEBA_AVISOS_NATURALES_2026-12-01.md) · [visual](PRUEBA_AVISOS_NATURALES_2026-12-01.html) (1/12)
- [Propuesta: jefes Elemental del bosque y Gólem](PROPUESTA_JEFES_ELEMENTAL_GOLEM_2026-12-01.md) (1/12)
- [Plan de combate](PLAN_COMBATE_2026-11-22.md) (22/11)
- [Enemigos de mitología celta e íbera](ENEMIGOS_MITOLOGIA_2026-11-22.md) (22/11)
- [Puntos débiles de los cuatro elementos y propuestas](DEBILIDADES_ELEMENTOS_2026-11-21.md) (21/11)
- [Propuestas de mejora del combate](PROPUESTAS_COMBATE_2026-11-06.md) (6/11)
- [Trampas de pared que lanzan hechizos](TRAMPAS_PARED_2026-11-05.md) (5/11)
- [Propuesta de combate: apuntado, objetos y enemigos](PROPUESTA_COMBATE.md)
- [Canouro · Último combate de fuego](CANOURO_ACCIONES_GLIFOS.md)

### Puzles y generador de mapas

- [Principios de diseño de puzles y plan de desarrollo](PRINCIPIOS_PUZLES_2026-12-16.md) (16/12)
- [Fase 0: los 44 puzles aceptados frente a R1–R5](FASE0_REVISION_PUZLES_R1_R5_2026-12-16.md) (16/12)
- [Generar niveles únicos y con coherencia: referencias y propuesta](INVESTIGACION_GENERACION_COHERENTE_2026-12-11.md) (11/12)
- [La sala única del haz: conceptos](CONCEPTOS_SALA_HAZ_2026-12-10.md) (10/12)
- [Los dos puzles de línea de la cueva](PUZLES_LINEA_CUEVA_2026-12-07.md) (7/12)
- [Ruinas: diez puzzles con los assets nuevos y el kit demo](PROPUESTA_PUZLES_RUINAS_ASSETS_2026-12-06.html) (6/12)
- [Contrapropuesta de salas combinadas, tanda 3](CONTRAPROPUESTA_PUZLES_COMBINADOS_T3_2026-12-06.html) (6/12)
- [Contrapropuesta de salas combinadas, tanda 2](CONTRAPROPUESTA_PUZLES_COMBINADOS_T2_2026-12-06.html) (6/12)
- [Contrapropuesta de salas combinadas, tanda 1](CONTRAPROPUESTA_PUZLES_COMBINADOS_2026-12-06.html) (6/12)
- [Un mapa por concepto de puzzle](MAPAS_CONCEPTOS_PUZLES_2026-12-05.html) (5/12)
- [Puzles + combate en otros juegos: números para el generador](REFERENCIAS_PUZLE_COMBATE_2026-12-04.md) (4/12)
- [Generador de mapas: claridad y escala](ANALISIS_GENERADOR_USABILIDAD_2026-12-03.md) (3/12)
- [Ruinas: 20 salas rehechas, interior de mazmorra, cámara y placeholders](PROPUESTA_RUINAS_REHECHAS_2026-12-02.md) (2/12)
- [Análisis del generador de mapas](ANALISIS_GENERADOR_2026-12-02.md) (2/12)
- [Catálogo de puzles del generador: ruinas (pulsadores y trampas) y cueva (agua y tierra)](CATALOGO_PUZLES_2026-11-27.md) (27/11)
- [Catálogo de puzles del generador: revisión y ampliación](CATALOGO_PUZLES_2026-11-26.md) (26/11)
- [Puzles para Lost Cave](PUZLES_LOSTCAVE_2026-11-24.md) (24/11)
- [Plan de puzles](PLAN_PUZLES_2026-11-22.md) (22/11)
- [Puzles para la demo de tres sellos: inventario y diseño](PUZLES_DEMO_TRES_SELLOS_2026-11-20.md) (20/11)
- [Puzles de la demo, en el orden de la ruta](PUZLES_DEMO_RUTA_2026-11-20.md) (20/11) — **superado**
- [Salas irregulares · 05–09](salas_05_09.html)
- [Magic Symbols · 20 puzles](salas_01_20.html)
- [Magic Symbols · 15 puzles](salas_01_15.html)
- [Puzles de Magic Symbols](PUZLES_LOGICA_Y_ASSETS.md)
- [Playtest de los puzles del catálogo](PLAYTEST_PUZLES.md)

### Niveles

- [Revisión del pueblo de Monte Sumicio frente al PPTX](REVISION_PUEBLO_SUMICIO_2026-12-12.md) (12/12)
- [Revisión del interior de la Torre Verde](REVISION_TORRE_INTERIOR_2026-12-11.md) (11/12)
- [Revisión de Monte Sumicio](REVISION_MONTE_SUMICIO_2026-12-11.md) (11/12)
- [Cueva de Terra Fina: recorrido nuevo y cuatro cambios](CONCEPTO_RECORRIDO_TERRAFINA_2026-12-10.md) (10/12)
- [Cueva de Terra Fina: ¿podemos montar una escena con todo?](ESCENA_TERRAFINA_INVENTARIO_2026-12-09.md) (9/12)
- [Concepto de alturas y revisión de sus texturas](CONCEPTO_ALTURAS_2026-12-08.md) (8/12)
- [Identidad de la Cueva de Terra Fina: el pasadizo enterrado (propuesta)](IDENTIDAD_CUEVA_TERRAFINA_2026-12-07.md) (7/12)
- [Escala de los mapas y de la arena del jefe](ESCALA_MAPAS_Y_ARENAS_2026-12-07.md) (7/12)
- [Cueva de Terra Fina rehecha: pasillo con ramales](CUEVA_TERRAFINA_2026-12-07.md) (7/12)
- [Concepto · El pasadizo de Terra Fina](CONCEPTO_PASADIZO_TERRAFINA_2026-12-06.md) (6/12)
- [Cueva de Terra Fina: 40 pruebas de suelo y 5 finalistas](CUEVA_SUELO_PRUEBAS_2026-12-04.md) (4/12)
- [Análisis de cámara: ¿mejora el juego si la cambiamos?](ANALISIS_CAMARA_2026-12-04.md) (4/12)
- [Cueva de Terra Fina: prueba de luz y coherencia visual](CUEVA_TERRAFINA_LUZ_2026-12-03.md) (3/12)
- [Niveles de bosque de la sección jugable: BosqueGen01 → BosqueGen02 → BosqueCabana](NIVELES_BOSQUE_2026-11-26.md) (26/11) — **superado**
- [Bosque 01 mejorado: puzles y campamento goblin](BOSQUE_01_MEJORADO_PROPUESTA_2026-11-21.md) (21/11)
- [Cámara confinada en las cuevas reales](PRUEBA_CAMARA_CUEVAS_2026-11-19.md) (19/11)
- [Prueba de cámara en bordes de bosque y cueva](PRUEBA_CAMARA_BORDES_BOSQUE_2026-11-19.md) (19/11)
- [Plan de nivel · Monte Sumicio](PLAN_MONTE_SUMICIO.md)
- [Plan · El Bosque y la Cueva al estilo de Echoes of Wisdom](PLAN_BOSQUE_EOW.md)
- [Plan · Bosque v02 «El corazón del Bosque» — lo que hay construido](PLAN_BOSQUE_02.md) — **superado**
- [Plan · «Bosque 01 v01»: el Bosque 01 con la forma abierta de Echoes of Wisdom](PLAN_BOSQUE_01_V01.md)
- [Pantano y Bosque · Objetos, puzles y enemigos](PANTANO_OBJETOS_Y_ENCUENTROS.md)
- [Monte Sumicio · Inventario de implementación](INVENTARIO_MONTE_SUMICIO.md)
- [La Gruta de la Permanencia — la barrera ya aprendida (idea guardada)](GRUTA_PERMANENCIA.md)
- [La Gruta Batida — la mazmorra que enseña ᛜ antes de darlo](GRUTA_BATIDA.md)
- [Interiores de Monte Sumicio: pallozas y Torre Verde](DISENO_INTERIORES_SUMICIO.md)
- [La Cueva Resonante — la Cueva como mazmorra de EoW](CUEVA_RESONANTE.md)

### Objetos, cofres y síntesis

- [Revisión de mecanismos y conjuntos con lógica física](REVISION_MECANISMOS_2026-12-08.md) (8/12)
- [Conjuntos mecánicos con los assets existentes](INTEGRACION_ASSETS_MECANISMOS_2026-12-08.md) (8/12)
- [Interactuables: qué podemos reutilizar para que algo se recoja o se use](REUTILIZAR_INTERACTUABLES_2026-12-07.md) (7/12)
- [Rediseño de objetos poco claros: propuesta inicial](PROPUESTA_REDISENO_OBJETOS_POCO_CLAROS_2026-12-07.md) (7/12)
- [Mecanismos de ruinas, bosque y cueva: conceptos](CONCEPTOS_MECANISMOS_BIOMAS_2026-12-03.html) (3/12)
- [Variantes 3D de setas desde la textura base](VARIANTES_SETAS_3D_2026-12-01.html) (1/12)
- [Packs recientes: fuentes 3D y resultados 2D](REVISION_PACKS_INGREDIENTES_2026-12-01.html) (1/12)
- [Loot de bosque/ruinas y prototipo de síntesis](PROTOTIPO_LOOT_SINTESIS_2026-12-01.html) (1/12)
- [Láminas de ingredientes con acabado 3D brillante](LAMINAS_INGREDIENTES_2D_GLOSSY_3D_2026-12-01.html) (1/12)
- [Láminas 2D de ingredientes](LAMINAS_INGREDIENTES_2D_2026-12-01.html) (1/12)
- [Comparación 3D / 2D nuevo / 2D actual de los 55 ingredientes](INVENTARIO_VISUAL_INGREDIENTES_2026-12-01.html) (1/12)
- [Inventario de objetos y lógica para recompensas](INVENTARIO_OBJETOS_2026-11-30.html) (30/11)
- [Concepto: el temporizador](CONCEPTO_TEMPORIZADOR_2026-11-21.md) (21/11)
- [Concepto: notas manuscritas y el cuaderno del grimorio](CONCEPTO_NOTAS_CUADERNO_2026-11-20.md) · [visual](CONCEPTO_NOTAS_CUADERNO_2026-11-20.html) (20/11)
- [Inventario y acciones: cofres con estrellas y ceremonia del libro](PLAN_IMPLEMENTACION_COFRES_2026-11-19.md) (19/11)
- [Concepto: apertura de cofres épicos y legendarios](CONCEPTO_APERTURA_COFRES_2026-11-19.md) (19/11)
- [Cofres: implementación y prueba](COFRES_IMPLEMENTACION_Y_PRUEBA_2026-11-19.md) (19/11)
- [Iconos de inventario de la lámina de Pablo](ICONOS_INVENTARIO_2026-11-05.md) (5/11)
- [Recoger cosas del suelo y lanzarlas](RECOGER_LANZAR_2026-11-04.md) (4/11)
- [Revisión del sistema de objetos y síntesis](REVISION_OBJETOS_SINTESIS.md)
- [Base de datos de recogibles (propuesta para la síntesis)](RECOGIBLES_DB.md)
- [Propuesta de consumibles](PROPUESTA_CONSUMIBLES.md)
- [Plan · Romper con plantillas y fundir la base de las piezas](PLAN_ROMPIBLES_Y_BASES.md)
- [Plan · Base de datos del juego: objetos, botín, síntesis, guardado y estados del mundo](PLAN_BASE_DATOS.md)
- [Materiales de la Cueva](MATERIALES_CUEVA.md)
- [Cofre legendario · Alternativa B2](COFRE_LEGENDARIO_GUION_B2.md)

### Animación y personajes

- [Grimorio, carga y apuntado en marcha](RESULTADOS_GRIMORIO_MS_2026-12-15.md) (15/12)
- [Pisadas y continuidad de zancada · A0, A1 y A2](RESULTADOS_APOYOS_MS_2026-12-15.md) (15/12)
- [Plan de ejecución de animación para Magic Symbols](PLAN_ANIMACION_MS_2026-12-15.md) (15/12)
- [Lista de animaciones para generar con Kimodo](KIMODO_LISTA_ANIMACIONES_2026-12-15.md) (15/12)
- [Cómo organiza Tears of the Kingdom la animación del jugador](ESTUDIO_ANIMACION_TOTK_2026-12-15.md) (15/12)
- [Animación de Tears of the Kingdom aplicada a Magic Symbols](ANIMACION_TOTK_2026-12-15.md) (15/12)
- [Animaciones: qué falta y qué se puede mejorar](ANIMACIONES_PENDIENTES_2026-12-15.md) (15/12)
- [Lámina de concepto · cast de la jugadora](LAMINA_CAST_JUGADORA_2026-12-09.html) (9/12)
- [Concepto: el cast de la jugadora, «de la página a la mano»](CONCEPTO_CAST_JUGADORA_2026-12-09.md) (9/12)
- [Concepto: animación de casteo con el libro](CONCEPTO_CASTEO_LIBRO_2026-12-08.md) (8/12)
- [Fuentes externas de animaciones](FUENTES_ANIMACIONES_2026-12-07.md) (7/12)
- [Catálogo de animaciones](CATALOGO_ANIMACIONES_2026-12-07.md) (7/12)
- [Jugadora: tercera pasada](REVISION_JUGADORA_TERCERA_PASADA_2026-12-06.md) (6/12)
- [Jugadora: segunda pasada de animaciones](REVISION_JUGADORA_SEGUNDA_PASADA_2026-12-06.md) (6/12)
- [Goblin guerrero: segunda pasada](REVISION_GOBLIN_SEGUNDA_PASADA_2026-12-06.md) (6/12)
- [Santa Compaña: inventario de animaciones](SANTA_COMPANA_CLIPS_2026-11-21.md) (21/11)
- [Animales de cuatro patas: movimiento del CANOURO (hiena) y del LOBERNO (lobo)](ANIMALES_MOVIMIENTO_2026-11-04.md) (4/11)
- [Plan de rigging común · rigs propios sin depender del autorig](PLAN_RIGGING.md)
- [Continuar la revisión de animaciones en otro PC](CONTINUAR_ANIMACIONES.md)
- [Clips de Mixamo que podríamos incluir](CLIPS_MIXAMO_CANDIDATOS.md)

### Arte, packs y rendimiento

- [Estilo «pintado»: cómo acercar el juego a la lámina del molino](ESTILO_PINTADO_2026-12-17.md) (17/12)
- [Terreno y mapa de Tears of the Kingdom aplicados a Magic Symbols](TERRENO_TOTK_2026-12-15.md) (15/12)
- [Assets provisionales o hechos con código](REVISION_ASSETS_PROVISIONALES_2026-12-08.md) (8/12)
- [Piloto de arte de las ruinas V2](PILOTO_RUINAS_V2_2026-12-07.md) (7/12)
- [Piloto de arte de la cueva V5](PILOTO_CUEVA_V5_2026-12-07.md) (7/12)
- [Piloto de arte de la cueva V4](PILOTO_CUEVA_V4_2026-12-07.md) (7/12)
- [Piloto de arte de la cueva V3](PILOTO_CUEVA_V3_2026-12-07.md) (7/12)
- [Piloto de arte de las ruinas V1](PILOTO_RUINAS_V1_2026-12-06.md) (6/12)
- [Piloto de arte de la cueva · V2](PILOTO_CUEVA_V2_2026-12-06.md) (6/12)
- [Piloto de arte de la cueva · V1](PILOTO_CUEVA_V1_2026-12-06.md) (6/12)
- [Prueba de arte V9 frente a V8](PILOTO_ARTE_V9_2026-12-06.html) (6/12)
- [Revisión de arte V8 · 5 diciembre 2026](REVISION_ARTE_V8_2026-12-05.html) (5/12)
- [Piloto de arte V8 · análisis frente a las referencias y plan](PLAN_PILOTO_ARTE_V8_2026-12-05.md) (5/12)
- [Plan de trabajo · Piloto de arte V7 (bosque)](PLAN_PILOTO_ARTE_V7_2026-12-05.md) (5/12)
- [Diagnóstico y plan de arte del entorno](PLAN_ARTE_ENTORNO_2026-12-05.md) (5/12)
- [Bosque antiguo · Piloto de arte V2](PILOTO_BOSQUE_ANTIGUO_V2_2026-12-05.md) (5/12)
- [Piloto de arte V7 · fases A a D](PILOTO_ARTE_V7_2026-12-05.md) (5/12)
- [Piloto de arte V6 y revisión de mejoras](PILOTO_ARTE_V6_2026-12-05.md) (5/12)
- [Piloto de arte V5 con relieve continuo](PILOTO_ARTE_V5_2026-12-05.md) (5/12)
- [Piloto de arte V4](PILOTO_ARTE_V4_2026-12-05.md) (5/12)
- [Piloto de arte V3 · bosque de tarde dorada con santuario castreño](PILOTO_ARTE_V3_2026-12-05.md) (5/12)
- [Piloto de arte del entorno](PILOTO_ARTE_ENTORNO_2026-12-05.md) (5/12)
- [Optimización del piloto V7 · desglose y carga](OPTIMIZACION_PILOTO_V7_2026-12-05.md) (5/12)
- [Coherencia visual entre packs · análisis y estilo común](COHERENCIA_VISUAL_PACKS_2026-12-05.md) (5/12)
- [Análisis visual del piloto de arte V3](ANALISIS_PILOTO_ARTE_V3_2026-12-05.md) (5/12)
- [Nueve conceptos por pieza para trampas de ruinas](CONCEPTOS_RUINAS_TRAMPAS_PIEZAS_2026-12-03.html) (3/12)
- [Shaders, texturas y mallas del laboratorio: revisión con Norn](REVISION_RECURSOS_NORN_2026-12-02.md) · [visual](REVISION_RECURSOS_NORN_2026-12-02.html) (2/12)
- [Assets originales de Norn como referencia](REFERENCIA_ORIGINAL_NORN_2026-12-02.md) · [visual](REFERENCIA_ORIGINAL_NORN_2026-12-02.html) (2/12)
- [Recipientes para la prueba jugable](RECIPIENTES_PRUEBA_2026-12-02.md) · [visual](RECIPIENTES_PRUEBA_2026-12-02.html) (2/12)
- [Propuesta de mecánicas y efectos a partir de Norn](PROPUESTA_NORN_Y_POC_2026-12-02.md) · [visual](PROPUESTA_NORN_Y_POC_2026-12-02.html) (2/12)
- [Materiales integrados y patio jugable](MUESTRA_JUGABLE_MATERIALES_2026-12-02.md) · [visual](MUESTRA_JUGABLE_MATERIALES_2026-12-02.html) (2/12)
- [Inventario de los packs «Fantasy Environment» y «Stylescape HD»](INVENTARIO_PACKS_FANTASY_STYLESCAPEHD_2026-12-02.md) (2/12)
- [Elegir assets para materiales](ELEGIR_ASSETS_MATERIALES_2026-12-02.html) (2/12)
- [Prueba controlada con recursos del juego](CONTROL_RECURSOS_JUEGO_2026-12-02.md) · [visual](CONTROL_RECURSOS_JUEGO_2026-12-02.html) (2/12)
- [Placeholders de las 30 salas de ruinas: propuesta de assets](ANALISIS_PLACEHOLDERS_RUINAS_2026-12-02.html) (2/12)
- [Shaders Norn adaptados para la prueba](ADAPTACION_SHADERS_NORN_2026-12-02.md) · [visual](ADAPTACION_SHADERS_NORN_2026-12-02.html) (2/12)
- [Revisión de assets de las ruinas y la cueva](REVISION_ASSETS_CUEVA_RUINAS_2026-11-27.md) (27/11)
- [Inventario de assets traídos de Unreal](INVENTARIO_ASSETS_UNREAL_2026-11-26.md) (26/11)
- [Sustituciones: lote 3](SUSTITUCIONES_ASSETS_2026-11-24.html) (24/11)
- [Revisión visual de assets](REVISION_ASSETS_2026-11-24.html) (24/11)
- [Reprocesado de assets](REPROCESADO_ASSETS_2026-11-24.html) (24/11)
- [Paleta natural: lote 2](PALETA_NATURALES_2026-11-24.html) (24/11)
- [Propuesta · assets de los biomas prototipo y sus packs GLB](PROPUESTA_BIOMAS.md)
- [Inventario para construir niveles: atrezo del pack «SH assets»](INVENTARIO_ATREZO_SH.md)
- [V16 · Perfiles visuales de bioma](BIOMAS_VISUALES_V16.md)

### Gamefeel y referencias

- [Auditoría de gamefeel](AUDITORIA_GAMEFEEL_2026-12-06.md) (6/12)
- [Plan de gamefeel](PLAN_GAMEFEEL_2026-11-22.md) (22/11)
- [Catálogo de lo que YA HAY: gamefeel, hechizos y combate](CATALOGO_EXISTENTE_2026-11-22.md) (22/11)
- [Inventario de referencias: gamefeel, hechizos y combate](REFERENCIAS_JUEGOS_2026-11-21.md) (21/11)
- [Propuestas de la sesión de referencias](PROPUESTAS_SESION_MYSTRALIA_2026-11-21.md) (21/11) — **superado**
- [Mages of Mystralia: análisis a fondo y qué aprovechar](MAGES_OF_MYSTRALIA_2026-11-21.md) (21/11)
- [Echoes of Mystralia: análisis y qué aprovechar](ECHOES_OF_MYSTRALIA_2026-11-21.md) (21/11)
- [Revisión de gamefeel  y tareas de programación](REVISION_GAMEFEEL_30-10.md)
- [Prompt resumen: el gamefeel del juego](PROMPT_RESUMEN_GAMEFEEL.md)
- [Plan EoW (2.ª parte) · aspecto visual y nivel de pruebas](PLAN_EOW_VISUAL.md)
- [Plan de acción · lo aprendido de *Echoes of Wisdom*](PLAN_EOW.md)
- [Mejoras: sonido, VFX, suelo, assets, reactividad y glifos](MEJORAS_POTENCIA.md)
- [Ficha de estudio: Mages of Mystralia (para rellenar jugando)](FICHA_ESTUDIO_MYSTRALIA.md)
- [Análisis de *Echoes of Wisdom*: qué aprender para Magic Symbols](ANALISIS_EOW.md)

### Sonido

- [Revisión de SFX y cobertura](REVISION_SFX_Y_COBERTURA_2026-12-06.md) · [visual](REVISION_SFX_Y_COBERTURA_2026-12-06.html) (6/12)
- [SFX: voz grabada para el caso P10](REVISION_SFX_VOZ_GRABADA_2026-12-06.html) (6/12)
- [Tercera tanda de SFX · cerrada](REVISION_SFX_TERCERA_TANDA_2026-12-06.html) (6/12)
- [Segunda tanda de SFX](REVISION_SFX_SEGUNDA_TANDA_2026-12-06.html) (6/12)
- [Quinta revisión SFX: 13 casos nuevos](REVISION_SFX_QUINTA_TANDA_2026-12-06.html) (6/12)
- [SFX: comparar el nivel de la curación](REVISION_SFX_CURACION_SUAVE_2026-12-06.html) (6/12)
- [Cuarta tanda de SFX · decisiones registradas](REVISION_SFX_CUARTA_TANDA_2026-12-06.html) (6/12)
- [Elecciones de la tercera revisión SFX](DECISIONES_TERCERA_REVISION_SFX_2026-12-06.md) (6/12)
- [Decisiones de SFX](DECISIONES_SFX_2026-12-06.md) (6/12)
- [Decisiones de la segunda revisión SFX](DECISIONES_SEGUNDA_REVISION_SFX_2026-12-06.md) (6/12)
- [Decisiones de la quinta revisión SFX](DECISIONES_QUINTA_REVISION_SFX_2026-12-06.md) (6/12)
- [Decisiones de la cuarta revisión SFX](DECISIONES_CUARTA_REVISION_SFX_2026-12-06.md) (6/12)
- [Auditoría SFX · Quinta tanda](AUDITORIA_SFX_QUINTA_TANDA_2026-12-06.md) (6/12)
- [Auditoría ampliada de SFX](AUDITORIA_SFX_AMPLIADA_2026-12-06.md) (6/12)
- [SFX del elemental — decisiones e integración](SFX_ELEMENTAL_INTEGRACION_2026-12-01.md) (1/12)
- [Elemental · elecciones finales EB05, EB15 y EB18](REVISION_SFX_ELEMENTAL_REVISION2_2026-12-01.html) (1/12)
- [Revisión SFX del elemental del bosque](REVISION_SFX_ELEMENTAL_2026-12-01.html) (1/12)
- [Integración de los SFX aprobados](REVISION_INTEGRACION_SFX_2026-11-30.md) (30/11)
- [Escucha SFX · tanda 15 (83–88)](ESCUCHA_SFX_TANDA15_2026-11-30.html) (30/11)
- [Escucha SFX · tanda 14 (77–82)](ESCUCHA_SFX_TANDA14_2026-11-30.html) (30/11)
- [Agua fluyendo: referencia enlazada](AGUA_FLUJO_2026-11-29.html) (29/11)
- [Novena tanda revisada](VALIDACION_SFX_TANDA9_2026-11-26.html) (26/11)
- [Octava tanda revisada](VALIDACION_SFX_TANDA8_2026-11-26.html) (26/11)
- [Salidas de flecha aceptadas](VALIDACION_SFX_TANDA11_2026-11-26.html) (26/11)
- [Novena escucha de SFX](ESCUCHA_SFX_TANDA9_2026-11-26.html) (26/11)
- [Octava escucha de SFX](ESCUCHA_SFX_TANDA8_2026-11-26.html) (26/11)
- [Finalización de efectos: tanda 13](ESCUCHA_SFX_TANDA13_2026-11-26.html) (26/11)
- [Vuelo de flechas: tanda 12](ESCUCHA_SFX_TANDA12_2026-11-26.html) (26/11)
- [Salida de hechizos: tanda 11](ESCUCHA_SFX_TANDA11_2026-11-26.html) (26/11)
- [Décima escucha de SFX](ESCUCHA_SFX_TANDA10_2026-11-26.html) (26/11)
- [Séptima tanda revisada](VALIDACION_SFX_TANDA7_2026-11-25.html) (25/11)
- [Sexta tanda aceptada](VALIDACION_SFX_TANDA6_2026-11-25.html) (25/11)
- [Rotura de madera y variedad del goblin](VALIDACION_SFX_TANDA5_REVISION2_2026-11-25.html) (25/11)
- [Quinta tanda revisada](VALIDACION_SFX_TANDA5_2026-11-25.html) (25/11)
- [Cuarta tanda aplicada](VALIDACION_SFX_TANDA4_2026-11-25.html) (25/11)
- [Tercera tanda aplicada](VALIDACION_SFX_TANDA3_2026-11-25.html) (25/11)
- [Segunda tanda aplicada](VALIDACION_SFX_TANDA2_2026-11-25.html) (25/11)
- [Nueva madera y goblin corto](VALIDACION_SFX_MADERA_GOBLIN_CORTO_2026-11-25.html) (25/11)
- [Referencia de madera y goblin aprobado](VALIDACION_SFX_MADERA_GOBLIN_2026-11-25.html) (25/11)
- [Cambios tras validar los SFX](VALIDACION_SFX_2026-11-25.html) (25/11)
- [Séptima escucha de SFX](ESCUCHA_SFX_TANDA7_2026-11-25.html) (25/11)
- [Sexta escucha de SFX](ESCUCHA_SFX_TANDA6_2026-11-25.html) (25/11)
- [Quinta escucha de SFX](ESCUCHA_SFX_TANDA5_2026-11-25.html) (25/11)
- [Cuarta escucha de SFX](ESCUCHA_SFX_TANDA4_2026-11-25.html) (25/11)
- [Tercera escucha de SFX](ESCUCHA_SFX_TANDA3_2026-11-25.html) (25/11)
- [Segunda escucha de SFX](ESCUCHA_SFX_TANDA2_2026-11-25.html) (25/11)
- [Primera escucha de SFX](ESCUCHA_SFX_2026-11-25.html) (25/11)
- [Revisión de SFX del juego](REVISION_SFX_2026-11-24.md) · [visual](REVISION_SFX_2026-11-24.html) (24/11)
- [Inventario de SFX](INVENTARIO_SFX_2026-11-13.md) (13/11)
- [Escucha Sonniss](escucha_sonniss.html)
- [Ambiente de bosque: escucha](escucha_amb_bosque.html)

### Proyecto: análisis, historial y registros cerrados

- [Revisión ambiciosa y plan de implantación de capacidades](PLAN_CAPACIDADES_2026-12-17.md) (17/12)
- [Auditoría de capacidades: Godot 4.7 + Magic Symbols](AUDITORIA_CAPACIDADES_2026-12-17.md) (17/12)
- [Asesoramiento de dirección: dónde está el proyecto y por dónde seguir](DIRECCION_2026-11-02.md) (2/11) — **superado**
- [Migración a Unreal: coste y tiempo, con datos medidos](MIGRACION_UNREAL_COSTE_2026-11-01.md) (1/11)
- [Limpieza del 30/10 — qué se ha quitado, qué queda por decidir](LIMPIEZA_2026-10-30.md) (30/10)
- [Estructura del código: arquitectura de módulos](ESTRUCTURA_CODIGO_2026-10-30.md) (30/10)
- [Plan: laboratorio de hechizos + animación, VFX y agua](PLAN_TRES_FRENTES.md)
- [Plan de arreglos — octubre 2026](PLAN_ARREGLOS.md) — **superado**
- [Pendientes abiertos](PENDIENTES.md) — **superado**
- [Fase 14 · Presentación, HUD, escritura de runas, animación y laboratorio de fuego](FASE14_PRESENTACION.md)

## Carpetas

| carpeta | qué hay |
|---|---|
| [`ANALISIS_DIRECCION_24-10/`](ANALISIS_DIRECCION_24-10/00_INFORME_DIRECCION.md) | auditoría del 24/10 en siete partes |
| `Estructura del codigo/` | documento de estructura de Pablo (Word) |
| `Playtests/` | conclusiones de cada sesión de juego |
| `estudios/` | estudios de otros juegos y de arte |
| `fisica_local/` | la batería de física del segundo PC ([PLAN_PC2](fisica_local/PLAN_PC2.md)) |
| `rendimiento/` | mediciones de diciembre |
| `esquemas/`, `esqueletos/`, `laminas_puzles/`, `laminas_sala_haz/` | planos y láminas de niveles |
| `conceptos/`, `conceptos_ruinas_2026-12-03/`, `diseno_grimorios/`, `libro_rojo/`, `propuesta_interfaz_2026-12-02/` | conceptos y propuestas visuales |
| `capturas/`, `qa/`, `pruebas/` | imágenes y medidas de las pruebas |
| el resto, con fecha en el nombre | imágenes y datos del documento del mismo nombre |
