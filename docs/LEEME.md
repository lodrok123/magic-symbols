# docs/ — índice

> Puesto al día el 27/12/2026 contra el código y DECISIONES_VIGENTES.

## Qué manda

- **[Decisiones vigentes](DECISIONES_VIGENTES.md)**: lo que está decidido hoy. Si otro documento dice otra cosa, manda este.
- **Tablero de tareas** (`C:\Users\pablo\Documents\magic-symbols\tablero`): lo que hay que hacer y lo que está por decidir.
- **[Diario](DIARIO.md)**: el historial. Si tiene una decisión más nueva que DECISIONES_VIGENTES, manda el diario y hay que actualizar la página.
- **[ARQUITECTURA.md](../ARQUITECTURA.md)**: lo que hace el código.

**Ruta de la demo** (DECISIONES_VIGENTES §1, orden del storyboard del 22/12): Cueva de Terra Fina → Bosque 01 → Bosque 02 → puesto de Leonardo (Bosque 03) → Cueva del Canouro → Bosque 02, muralla → Monte Sumicio → Gondemunde (Ruinas 01) → tránsito al pantano, el final de la demo.
Ruinas 02 no existe todavía: Gondemunde lleva directamente al tránsito.

## Cómo leer las marcas

- Un documento que empieza por **«HISTÓRICO (27/12/2026)»** se conserva como origen citado por el código y **no describe el presente**. Aquí van marcados con *(histórico)*.
- Un plan o una propuesta **sin** esa marca sigue abierto.
- Los documentos con fecha son fotografías de un momento. Los nuevos van fechados `NOMBRE_AAAA-MM-DD.md` y se enlazan desde aquí.
- Aquí solo se indexan los `.md`. En `docs/` hay además láminas y revisiones en `.html`, hojas de cálculo e imágenes.

---

## La base: juego, forma de trabajar y código

- [Vecinos y mouras: lo pendiente (2/1/2027)](PENDIENTES_VECINOS_2027-01-02.md): lo hecho y lo que falta de cuerpos, cabezas, siluetas y vestuario.
- [Vecinos por piezas (1/1/2027)](SISTEMA_VECINOS_2027-01-01.md): piezas, colores, oficios y vecinos en `nucleo/datos/vecinos.json`; `Vecinos.ficha(oficio, semilla)` sortea y `Vecinos.montar` devuelve el personaje. Cinco oficios y 42 vecinos de muestra con las ocho prendas de la jugadora, teñidas. Ocho piezas pendientes, pedidas prenda a prenda en [`arte/meshy/PROMPTS_ROPA_OFICIOS.md`](../arte/meshy/PROMPTS_ROPA_OFICIOS.md).
- [Los cuerpos de los habitantes de Terra Fina (1/1/2027)](CUERPOS_HABITANTES_2027-01-01.md): el de mujer es `jugadora_intermedia`; el de varón derivado de ella no convence (Pablo: «se nota que está modificada») y queda provisional: se pide entero a Meshy (`arte/meshy/PROMPTS_HABITANTE_VARON.md`). Se quedan la varianza por semilla y el color de pelo y piel en el shader.
- [Proporciones de sumicios y mouros (1/1/2027)](PROPORCIONES_RAZAS_2027-01-01.md): 26 modelos medidos contra la figura base de su raza y tipo; el canon de los mouros es `jugadora_intermedia`. 11 no cumplen (los ocho mouros chibi entre ellos) y 6 están en el límite, con una comparativa de cada uno. También la estatura con que salen en el juego. Se repite con `tools/medir_proporciones_razas.py`.
- [DECISIONES_VIGENTES](DECISIONES_VIGENTES.md): lo decidido hoy, por tema, con la tabla «Ya no vale».
- [DIARIO](DIARIO.md): diario entre contextos; solo se añade al final.
- [CONTEXTO](CONTEXTO.md): cómo se trabaja y vocabulario.
- [PROPIETARIOS](PROPIETARIOS.md): qué contexto toca qué carpeta y los contratos entre ellos.
- [GDD](GDD.md): visión del juego en corto.
- [ARQUITECTURA_MODULAR](ARQUITECTURA_MODULAR.md): capas del código y contratos del mundo.
- [Catálogo de pruebas](pruebas/CATALOGO.md): todas las pruebas por área, con lo que comprueba cada una y su último veredicto. Lo escribe `tools/catalogo_pruebas.py`.
- [DISENO_FUTURO](DISENO_FUTURO.md): sistemas que se quieren, con prioridad P0–P3.
- [DECISIONES_CHATS](DECISIONES_CHATS.md): decisiones que solo estaban en los chats (gramática visual y gustos).
- [CREDITOS](CREDITOS.md): créditos y licencias; de él sale la pantalla de créditos.

## Ruta de la demo y entrega

- [RUTA_DEMO](RUTA_DEMO.md): la ruta, nivel a nivel.
- [PLAN_DEMO_2026-12-29](PLAN_DEMO_2026-12-29.md): plan de acción de la demo en ocho entregas, con su «hecho cuando», las decisiones que bloquean cada una y un playtest tras Monte Sumicio. Entregas de Pablo; los cambios marcados como propuesta, sin aprobar.
- [PLAN_DEMO_ENTREGA_1_2026-12-29](PLAN_DEMO_ENTREGA_1_2026-12-29.md): la Entrega I tarea a tarea, con la línea base del barrido de la ruta del 29/12 (un nivel bien de doce) y las siete preguntas para Pablo.
- [TANDA_LARGA_2026-12-31](TANDA_LARGA_2026-12-31.md): 31 tareas que Claude puede hacer seguidas sin revisión de Pablo, con su orden, su estado y lo que queda fuera.
- [PROPUESTA_TABLERO_POR_ENTREGAS_2026-12-31](PROPUESTA_TABLERO_POR_ENTREGAS_2026-12-31.md): en qué entrega (I a VIII o «Después de la demo») iría cada tarjeta viva del tablero. Propuesta: no se ha movido ninguna.
- [SALAS_SIN_SALIDA_2026-12-30](SALAS_SIN_SALIDA_2026-12-30.md): qué se puede perder, romper o gastar en cada mapa de la ruta, qué lo devuelve y qué salas se quedan sin arreglo.
- [PLAN_PULIDO_RUTA_2026-12-26](PLAN_PULIDO_RUTA_2026-12-26.md): las decisiones de Pablo del 26/12 sobre la ruta y el tercer hueco. Superado en parte: la ruta que manda es la de [RUTA_DEMO](RUTA_DEMO.md).
- [PLAN_BOSQUE03_CANOURO_2026-12-25](PLAN_BOSQUE03_CANOURO_2026-12-25.md): pulido del Bosque 03 y el Canouro (propuesta).
- [PLAN_BOSQUE03_UNION_2026-12-24](PLAN_BOSQUE03_UNION_2026-12-24.md): un solo Bosque 03 con caseta, hojas y cuestas.
- [PROCESO_DEMO](PROCESO_DEMO.md): cómo se prepara una demo jugable.
- [RECORTE_DEMO_2026-12-21](RECORTE_DEMO_2026-12-21.md): informe generado del recorte de la build.
- [PLAN_ARREGLOS](PLAN_ARREGLOS.md) *(histórico)*: el plan de octubre.

## Niveles y lugares

### Cueva de Terra Fina

- [CUEVA_TERRAFINA_2026-12-07](CUEVA_TERRAFINA_2026-12-07.md): la cueva rehecha, pasillo con ramales.
- [CUEVA_TERRAFINA_LUZ_2026-12-03](CUEVA_TERRAFINA_LUZ_2026-12-03.md): prueba de luz y coherencia visual.
- [CUEVA_SUELO_PRUEBAS_2026-12-04](CUEVA_SUELO_PRUEBAS_2026-12-04.md): pruebas de suelo y finalistas.
- [IDENTIDAD_CUEVA_TERRAFINA_2026-12-07](IDENTIDAD_CUEVA_TERRAFINA_2026-12-07.md): propuesta de identidad, el pasadizo enterrado.
- [CONCEPTO_PASADIZO_TERRAFINA_2026-12-06](CONCEPTO_PASADIZO_TERRAFINA_2026-12-06.md): concepto del pasadizo.
- [CONCEPTO_RECORRIDO_TERRAFINA_2026-12-10](CONCEPTO_RECORRIDO_TERRAFINA_2026-12-10.md): recorrido y cuatro cambios.
- [PROPUESTA_MURO_TERRAFINA_2026-12-20](PROPUESTA_MURO_TERRAFINA_2026-12-20.md): puzles del Muro en la cueva.
- [PUZLES_LINEA_CUEVA_2026-12-07](PUZLES_LINEA_CUEVA_2026-12-07.md): los dos puzles de línea.
- [MATERIALES_CUEVA](MATERIALES_CUEVA.md): materiales de la cueva.
- [PILOTO_CUEVA_V5_2026-12-07](PILOTO_CUEVA_V5_2026-12-07.md) *(histórico)*: piloto de arte de la cueva.
- [CUEVA_RESONANTE](CUEVA_RESONANTE.md) *(histórico)*: diseño de la Cueva como mazmorra.
- [GRUTA_BATIDA](GRUTA_BATIDA.md) *(histórico)*: mazmorra de la Barrera.

### Bosques

- [CONCEPTO_BOSQUE02_2026-12-18](CONCEPTO_BOSQUE02_2026-12-18.md): recompensas y enfoque del Bosque 02.
- [BOSQUE_PINTADO_V9](BOSQUE_PINTADO_V9.md): base visual del bosque.
- [BIOMAS_VISUALES_V16](BIOMAS_VISUALES_V16.md): perfiles visuales de bioma.
- [BORDE_NATURAL_LEGIBLE](BORDE_NATURAL_LEGIBLE.md): el borde de la masa del bosque.
- [REACTIVIDAD_BOSQUE_2026-12-21](REACTIVIDAD_BOSQUE_2026-12-21.md): reactividades compatibles con el bosque.
- [PLAN_BOSQUE_01_V01](PLAN_BOSQUE_01_V01.md) *(histórico)*: Bosque 01 abierto.
- [PLAN_BOSQUE_EOW](PLAN_BOSQUE_EOW.md) *(histórico)*: Bosque y Cueva al estilo de Echoes of Wisdom.
- [PRUEBA_CAMARA_BORDES_BOSQUE_2026-11-19](PRUEBA_CAMARA_BORDES_BOSQUE_2026-11-19.md) *(histórico)*: cámara en los bordes.

### Monte Sumicio

- [PLAN_MONTE_SUMICIO](PLAN_MONTE_SUMICIO.md): plan del nivel.
- [INVENTARIO_MONTE_SUMICIO](INVENTARIO_MONTE_SUMICIO.md): inventario de implementación.
- [DISENO_INTERIORES_SUMICIO](DISENO_INTERIORES_SUMICIO.md): pallozas y Torre Verde.
- [REVISION_MONTE_SUMICIO_2026-12-11](REVISION_MONTE_SUMICIO_2026-12-11.md): revisión del nivel.
- [REVISION_PUEBLO_SUMICIO_2026-12-12](REVISION_PUEBLO_SUMICIO_2026-12-12.md): el pueblo frente al PPTX.
- [REVISION_TORRE_INTERIOR_2026-12-11](REVISION_TORRE_INTERIOR_2026-12-11.md) *(histórico)*: interior de la Torre Verde.

### Ruinas (Gondemunde) y pantano

- [Gondemunde_inventario_escenas](Gondemunde_inventario_escenas.md): Gondemunde como hub y sus escenas.
- [Gondemunde_inventario_puzles](Gondemunde_inventario_puzles.md): inventario de puzles.
- [Gondemunde_cauces](Gondemunde_cauces.md): prototipos de cauces.
- [PROPUESTA_GONDEMUNDE_SUBNIVELES_2026-12-22](PROPUESTA_GONDEMUNDE_SUBNIVELES_2026-12-22.md): los subniveles.
- [ANALISIS_PUZLES_AGUA_GONDEMUNDE_2026-12-22](ANALISIS_PUZLES_AGUA_GONDEMUNDE_2026-12-22.md): puzles de agua que pulir.
- [PILOTO_RUINAS_V2_2026-12-07](PILOTO_RUINAS_V2_2026-12-07.md) *(histórico)*: piloto de arte de las ruinas.
- [PANTANO_OBJETOS_Y_ENCUENTROS](PANTANO_OBJETOS_Y_ENCUENTROS.md): pantano y bosque, objetos, puzles y enemigos.

### Generador y escala de mapas

- [ANALISIS_GENERADOR_2026-12-02](ANALISIS_GENERADOR_2026-12-02.md): análisis del generador de mapas.
- [ANALISIS_GENERADOR_USABILIDAD_2026-12-03](ANALISIS_GENERADOR_USABILIDAD_2026-12-03.md) *(histórico)*: claridad y escala del generador.
- [INVESTIGACION_GENERACION_COHERENTE_2026-12-11](INVESTIGACION_GENERACION_COHERENTE_2026-12-11.md): niveles únicos y coherentes.
- [ESCALA_MAPAS_Y_ARENAS_2026-12-07](ESCALA_MAPAS_Y_ARENAS_2026-12-07.md): escala de mapas y de la arena del jefe.
- [CONCEPTO_ALTURAS_2026-12-08](CONCEPTO_ALTURAS_2026-12-08.md): alturas y texturas de pared.

## Puzles, reactividad, química y física

- [PRINCIPIOS_PUZLES_2026-12-16](PRINCIPIOS_PUZLES_2026-12-16.md): principios R1–R5 y plan.
- [REVISION_PUZLES_2026-12-21](REVISION_PUZLES_2026-12-21.md): criba de los puzles.
- [PLAYTEST_PUZLES](PLAYTEST_PUZLES.md): playtest generado de los puzles del catálogo.
- [PROPUESTA_RUTA_REESCRIBIR_2026-12-22](PROPUESTA_RUTA_REESCRIBIR_2026-12-22.md): dónde la ruta pide reescribir.
- [QUIMICA_ENTORNO_2026-12-21](QUIMICA_ENTORNO_2026-12-21.md): la química del entorno.
- [QUIMICA_FISICA_APLICADA_2026-12-15](QUIMICA_FISICA_APLICADA_2026-12-15.md): química y física, sala de pruebas.
- [PROPUESTA_FISICA_2026-12-21](PROPUESTA_FISICA_2026-12-21.md): revisión y propuesta de la física.
- [MATRIZ_REACTIVOS](MATRIZ_REACTIVOS.md): matriz generada de pieza por estímulo.
- [TRANSFORMACIONES_FISICAS](TRANSFORMACIONES_FISICAS.md): tabla generada de transformaciones.
- [SINTESIS_ELEMENTAL](SINTESIS_ELEMENTAL.md): síntesis elemental, generada del código.
- [ESTADOS_SUELO](ESTADOS_SUELO.md): reglas de estados del suelo y personajes.
- [EMPUJAR_BLOQUES](EMPUJAR_BLOQUES.md): empujar bloques.
- [ROCAS_EMPUJABLES_2026-11-05](ROCAS_EMPUJABLES_2026-11-05.md): rocas y placas de peso.
- [BARRIL_EXPLOSION_2026-11-04](BARRIL_EXPLOSION_2026-11-04.md): barril de pólvora.
- [TRAMPAS_PARED_2026-11-05](TRAMPAS_PARED_2026-11-05.md): trampas que lanzan hechizos.
- [PLAN_ROMPIBLES_Y_BASES](PLAN_ROMPIBLES_Y_BASES.md): romper con plantillas y fundir bases.
- [PLAN_REACTIVIDAD_2026-12-14](PLAN_REACTIVIDAD_2026-12-14.md): plan de reactividad.
- [EXPEDIENTES_REACTIVIDAD_2026-12-14](EXPEDIENTES_REACTIVIDAD_2026-12-14.md): ocho expedientes de reactividad.
- [FLUJO_REACTIVIDAD_2026-12-14](FLUJO_REACTIVIDAD_2026-12-14.md): cómo diseñar, probar y promover reacciones.
- [REACCIONES_ENTORNO_PROPUESTA_PABLO_2026-11-06](REACCIONES_ENTORNO_PROPUESTA_PABLO_2026-11-06.md): diseño de Pablo de reacciones elementales.
- [REACCIONES_ENTORNO_2026-11-06](REACCIONES_ENTORNO_2026-11-06.md) *(histórico)*: cobertura e integración.
- [PLAN_REACTIVOS_2026-12-12](PLAN_REACTIVOS_2026-12-12.md) *(histórico)*: elementos reactivos.
- [PRUEBAS_REACTIVIDAD_2026-12-14](PRUEBAS_REACTIVIDAD_2026-12-14.md) *(histórico)*: auditoría de un día.
- [INVENTARIO_REACTIVIDAD_MUNDO](INVENTARIO_REACTIVIDAD_MUNDO.md) *(histórico)*: inventario de reactividad.
- [PLAN_PUZLES_2026-11-22](PLAN_PUZLES_2026-11-22.md) *(histórico)*: plan de puzles.
- [PUZLES_LOGICA_Y_ASSETS](PUZLES_LOGICA_Y_ASSETS.md) *(histórico)*: propuestas de puzles.
- [CONCEPTO_TEMPORIZADOR_2026-11-21](CONCEPTO_TEMPORIZADOR_2026-11-21.md) *(histórico)*: el temporizador.
- [ANALISIS_DIRECCION_24-10/04](ANALISIS_DIRECCION_24-10/04_autotest_resolubilidad.md) *(histórico)*: diseño de autotests de resolubilidad.

## Hechizos, glifos y libro

- [COMO_SE_GENERA_UN_HECHIZO](COMO_SE_GENERA_UN_HECHIZO.md): del dibujo al efecto, con VFX y reacciones.
- [ESPEC_HECHIZO](ESPEC_HECHIZO.md): especificación del `Hechizo`.
- [HECHIZO_CLASE](HECHIZO_CLASE.md): la clase `Hechizo`.
- [GLIFOS_RECETA](GLIFOS_RECETA.md): receta de geometría por ejes y propiedades.
- [APUNTADO](APUNTADO.md): aspecto del apuntado.
- [DANO_Y_TINTA](DANO_Y_TINTA.md): daño y tinta por potencia.
- [PROPUESTA_SUELO_Y_CARGA_2026-12-28](PROPUESTA_SUELO_Y_CARGA_2026-12-28.md): qué hacen hoy Suelo y Carga (medido), tres reglas que faltan y cuatro salas en el laboratorio de conceptos (`tools\revisar_conceptos_suelo_y_carga.cmd`). Pendiente de Pablo.
- [CANOURO_ACCIONES_GLIFOS](CANOURO_ACCIONES_GLIFOS.md): el combate de fuego del Canouro.
- [PLAN_INTERACCIONES_POR_FORMA_2026-12-21](PLAN_INTERACCIONES_POR_FORMA_2026-12-21.md): que la forma cambie lo que pasa.
- [GAMEFEEL_LIBRO_2026-12-29](GAMEFEEL_LIBRO_2026-12-29.md): relleno sello → glifos, tinta del elemento, pluma, raspador al borrar; interruptores y lo que falta por oír.
- [PAGINAS_LIBRO_ESCALADO_2026-12-29](PAGINAS_LIBRO_ESCALADO_2026-12-29.md): la cuarta página de la demo, los capítulos de 4 y cómo llegar a 16.
- [PROPUESTA_DIBUJO_IDENTIDAD_2026-12-22](PROPUESTA_DIBUJO_IDENTIDAD_2026-12-22.md): el dibujo como identidad.
- [REVISION_DIBUJO_LIBRO_2026-12-22](REVISION_DIBUJO_LIBRO_2026-12-22.md): cómo se siente dibujar.
- [CONCEPTO_CASTEO_LIBRO_2026-12-08](CONCEPTO_CASTEO_LIBRO_2026-12-08.md): casteo con el libro.
- [CONCEPTO_NOTAS_CUADERNO_2026-11-20](CONCEPTO_NOTAS_CUADERNO_2026-11-20.md): notas manuscritas y cuaderno.
- [PROPUESTA_LIBRO_ROJO_Y_TRANSICIONES_2026-11-22](PROPUESTA_LIBRO_ROJO_Y_TRANSICIONES_2026-11-22.md): libro rojo y transiciones.
- [LIBRO_AVANZADO_2026-11-06](LIBRO_AVANZADO_2026-11-06.md): libro de 2 sellos y 6 glifos.
- [MEJORAS_HECHIZOS_MYSTRALIA_2026-11-22](MEJORAS_HECHIZOS_MYSTRALIA_2026-11-22.md): mejoras propuestas a los hechizos.
- [MONTAJE_TIERRA_2026-12-19](MONTAJE_TIERRA_2026-12-19.md): identidad de la tierra.
- [LAB_CASTPOINT](LAB_CASTPOINT.md) *(histórico)*: cast points y reacción de enemigos.
- [DIBUJAR_EN_GAMEPLAY_2026-11-21](DIBUJAR_EN_GAMEPLAY_2026-11-21.md) *(histórico)*: cómo probar si dibujar funciona.
- [PROPUESTA_DIBUJO_SATISFACTORIO_2026-12-21](PROPUESTA_DIBUJO_SATISFACTORIO_2026-12-21.md) *(histórico)*: que dibujar dé gusto.
- [PROPUESTA_USOS_FORMAS_2026-12-18](PROPUESTA_USOS_FORMAS_2026-12-18.md) *(histórico)*: para qué sirve cada forma.
- [PLAN_SISTEMA_HECHIZOS](PLAN_SISTEMA_HECHIZOS.md) *(histórico)*: mejora del sistema de hechizos.
- [PLAN_PULSO_RESONANTE](PLAN_PULSO_RESONANTE.md) *(histórico)*: el Pulso resonante.
- [ANALISIS_DIRECCION_24-10/05](ANALISIS_DIRECCION_24-10/05_auditoria_hechizo.md) *(histórico)*: auditoría de la clase `Hechizo`.

## VFX, gas y agua

- [VFX_HECHIZOS_VIGENTE_2026-11-13](VFX_HECHIZOS_VIGENTE_2026-11-13.md): cómo se dibuja un hechizo.
- [VFX_MATRIZ_COBERTURA_2026-11-13](VFX_MATRIZ_COBERTURA_2026-11-13.md): qué dibuja cada elemento en cada figura.
- [HAZ_GAS_PORT_2026-11-09](HAZ_GAS_PORT_2026-11-09.md): port del haz de gas (atribución MIT).
- [GAS_VIENTO_RAYO_2026-11-11](GAS_VIENTO_RAYO_2026-11-11.md): viento y rayo con gas volumétrico.
- [HAZ_GAS_IDENTIDAD_2026-12-26](HAZ_GAS_IDENTIDAD_2026-12-26.md): identidad del haz por elemento.
- [HAZ_GAS_REACCION_2026-12-26](HAZ_GAS_REACCION_2026-12-26.md): reactividad acotada del haz.
- [HUMO_TOON_2026-11-06](HUMO_TOON_2026-11-06.md): referencia del humo.
- [IMPACTOS_EFFEKSEER_2026-11-25](IMPACTOS_EFFEKSEER_2026-11-25.md): impactos traducidos de Effekseer.
- [VFX_FLECHA_AGUA_LAB_2026-11-19](VFX_FLECHA_AGUA_LAB_2026-11-19.md): flecha de agua en laboratorio.
- [ANALISIS_AGUA_IWS_2026-12-03](ANALISIS_AGUA_IWS_2026-12-03.md): análisis de una demo de agua externa.
- [ANALISIS_REFERENCIAS_AGUA_2026-12-03](ANALISIS_REFERENCIAS_AGUA_2026-12-03.md): referencias de juegos para el agua.
- [COMPARATIVA_AGUA_INDUSTRIA_2026-12-03](COMPARATIVA_AGUA_INDUSTRIA_2026-12-03.md): nuestra agua frente a otras.
- [ENSAYO_COMPLETO_AGUA_VAPOR_2026-12-02](ENSAYO_COMPLETO_AGUA_VAPOR_2026-12-02.md): laboratorio de agua y vapor.
- [LAB_AGUA_REFERENCIA_2026-12-03](LAB_AGUA_REFERENCIA_2026-12-03.md): laboratorio y nivel del agua de referencia.
- [PLAN_VFX_ELEMENTOS](PLAN_VFX_ELEMENTOS.md) *(histórico)*: VFX y estado del mundo.
- [HAZ_FUEGO_VS_DEMO_2026-11-09](HAZ_FUEGO_VS_DEMO_2026-11-09.md) *(histórico)*: haz de fuego contra la demo.
- [TECNICAS_REPO_GAS_OTROS_ELEMENTOS_2026-11-10](TECNICAS_REPO_GAS_OTROS_ELEMENTOS_2026-11-10.md) *(histórico)*: técnicas para otros elementos.
- [VFX_RAYO_HIELO](VFX_RAYO_HIELO.md) *(histórico)*: diagnóstico de rayo y hielo.
- [VFX_REVISION_LAB_2026-11-19](VFX_REVISION_LAB_2026-11-19.md) *(histórico)*: rondas de revisión en laboratorio.
- [VFX_SECUENCIA_MEJORAS_2026-11-19](VFX_SECUENCIA_MEJORAS_2026-11-19.md) *(histórico)*: secuencia de mejoras.
- [Fuego toy, prueba 3](capturas/comparativa_vfx/godot_toy/NOTAS.md) *(histórico)*: notas por efecto; las exige `prueba_vfx_toy`.
- [Hielo y rayo toy](capturas/comparativa_vfx/godot_toy/hielo_rayo/NOTAS.md) *(histórico)*: notas de su lámina.
- [Fuego toy paramétrico](capturas/comparativa_vfx/godot_toy/parametrico/NOTAS.md) *(histórico)*: notas de FuegoToy.

## Norn y materiales

- [PROPUESTA_NORN_Y_POC_2026-12-02](PROPUESTA_NORN_Y_POC_2026-12-02.md): mecánicas y efectos a partir de Norn.
- [ADAPTACION_SHADERS_NORN_2026-12-02](ADAPTACION_SHADERS_NORN_2026-12-02.md): shaders adaptados para la prueba.
- [REFERENCIA_ORIGINAL_NORN_2026-12-02](REFERENCIA_ORIGINAL_NORN_2026-12-02.md): assets originales usados de referencia.
- [BASE_ELEMENTAL_Y_LABORATORIO_2026-12-02](BASE_ELEMENTAL_Y_LABORATORIO_2026-12-02.md): base elemental y laboratorio.
- [MUESTRA_JUGABLE_MATERIALES_2026-12-02](MUESTRA_JUGABLE_MATERIALES_2026-12-02.md): patio jugable de materiales.
- [CONTROL_RECURSOS_JUEGO_2026-12-02](CONTROL_RECURSOS_JUEGO_2026-12-02.md): prueba controlada con recursos propios.

## Combate y enemigos

- [PROPUESTA_COMBATE](PROPUESTA_COMBATE.md): apuntado, objetos y enemigos.
- [PLAN_COMBATE_2026-11-22](PLAN_COMBATE_2026-11-22.md): plan de combate.
- [PROPUESTA_JEFES_ELEMENTAL_GOLEM_2026-12-01](PROPUESTA_JEFES_ELEMENTAL_GOLEM_2026-12-01.md): jefes Elemental y Gólem.
- [ENEMIGOS_MITOLOGIA_2026-11-22](ENEMIGOS_MITOLOGIA_2026-11-22.md): enemigos de mitología celta e íbera.
- [PRUEBA_AVISOS_NATURALES_2026-12-01](PRUEBA_AVISOS_NATURALES_2026-12-01.md): prueba de tres avisos de ataque.
- [Canouro: referencias](conceptos/canouro_combate/REFERENCIAS.md): pulido de su animación de combate.
- [ANALISIS_COMBATE_2026-12-27](ANALISIS_COMBATE_2026-12-27.md): análisis del combate y propuestas de balance.
- [ANALISIS_CANOURO_2026-12-31](ANALISIS_CANOURO_2026-12-31.md): el combate del Canouro con los once ataques nuevos: qué falla y ocho mejoras, sin montar.
- [REPASO_ENEMIGOS_Y_DANO_2026-12-27](REPASO_ENEMIGOS_Y_DANO_2026-12-27.md): repaso de enemigos y daño.
- [REPARTO_ENEMIGOS_RUTA_2026-12-28](REPARTO_ENEMIGOS_RUTA_2026-12-28.md): propuesta sin montar. Qué pregunta hace cada enemigo, en qué sala va y cuántos, frente a lo que hay hoy en los mapas.
- [PROPUESTAS_COMBATE_2026-11-06](PROPUESTAS_COMBATE_2026-11-06.md) *(histórico)*: mejoras del combate.

## Animación y rigs

- [PLAN_PULIDO_ANIMACIONES_2026-12-26](PLAN_PULIDO_ANIMACIONES_2026-12-26.md): plan de pulido.
- [PLAN_ANIMACION_MS_2026-12-15](PLAN_ANIMACION_MS_2026-12-15.md): plan de ejecución de animación.
- [RESULTADOS_APOYOS_MS_2026-12-15](RESULTADOS_APOYOS_MS_2026-12-15.md): pisadas y zancada.
- [RESULTADOS_GRIMORIO_MS_2026-12-15](RESULTADOS_GRIMORIO_MS_2026-12-15.md): grimorio, carga y apuntado en marcha.
- [CONTINUAR_ANIMACIONES](CONTINUAR_ANIMACIONES.md): seguir la revisión en otro PC.
- [ANIMACIONES_PENDIENTES_2026-12-15](ANIMACIONES_PENDIENTES_2026-12-15.md): qué falta.
- [CATALOGO_ANIMACIONES_2026-12-07](CATALOGO_ANIMACIONES_2026-12-07.md): catálogo generado.
- [FUENTES_ANIMACIONES_2026-12-07](FUENTES_ANIMACIONES_2026-12-07.md): fuentes externas y licencias.
- [CLIPS_MIXAMO_CANDIDATOS](CLIPS_MIXAMO_CANDIDATOS.md): clips de Mixamo candidatos.
- [KIMODO_LISTA_ANIMACIONES_2026-12-15](KIMODO_LISTA_ANIMACIONES_2026-12-15.md): lista para Kimodo.
- [CONCEPTO_CAST_JUGADORA_2026-12-09](CONCEPTO_CAST_JUGADORA_2026-12-09.md): el cast, de la página a la mano.
- [SANTA_COMPANA_CLIPS_2026-11-21](SANTA_COMPANA_CLIPS_2026-11-21.md): animaciones de la Santa Compaña.
- [PLAN_RIGGING](PLAN_RIGGING.md): rigging común.
- [Víbora: ficha](conceptos/vibora/FICHA_VIBORA.md): concepto de la víbora hocicuda.
- [ANIMALES_MOVIMIENTO_2026-11-04](ANIMALES_MOVIMIENTO_2026-11-04.md) *(histórico)*: movimiento de cuadrúpedos.
- [Catálogo de animaciones a mejorar](revision_animaciones_2026-12-06/CATALOGO.md) *(histórico)*.

## Arte, assets y rendimiento

- [ARTE](ARTE.md): dirección de arte.
- [COHERENCIA_VISUAL_PACKS_2026-12-05](COHERENCIA_VISUAL_PACKS_2026-12-05.md): estilo común entre packs.
- [INVENTARIO_ASSETS_UNREAL_2026-11-26](INVENTARIO_ASSETS_UNREAL_2026-11-26.md): assets traídos de Unreal (generado).
- [INVENTARIO_PACKS_FANTASY_STYLESCAPEHD_2026-12-02](INVENTARIO_PACKS_FANTASY_STYLESCAPEHD_2026-12-02.md): dos packs (generado).
- [INVENTARIO_ATREZO_SH](INVENTARIO_ATREZO_SH.md): atrezo del pack SH.
- [ICONOS_INVENTARIO_2026-11-05](ICONOS_INVENTARIO_2026-11-05.md): iconos de inventario.
- [REVISION_ASSETS_PROVISIONALES_2026-12-08](REVISION_ASSETS_PROVISIONALES_2026-12-08.md): assets provisionales o hechos con código.
- [Texturas del curso en los VFX](capturas/vfx_curso_2026-12-10/analisis/ANALISIS.md): dónde mejoran.
- [TERRENO_TOTK_2026-12-15](TERRENO_TOTK_2026-12-15.md): propuesta de terreno y mapa.
- [AUDITORIA_CAPACIDADES_2026-12-17](AUDITORIA_CAPACIDADES_2026-12-17.md): capacidades de Godot y del proyecto.
- [PLAN_CAPACIDADES_2026-12-17](PLAN_CAPACIDADES_2026-12-17.md): plan de implantación.
- [AUDITORIA_GAMEFEEL_2026-12-06](AUDITORIA_GAMEFEEL_2026-12-06.md): auditoría de gamefeel.
- [Rendimiento 13/12](rendimiento/rendimiento_2026-12-13.md): medida de la ruta.
- [Optimización 20/12](rendimiento/propuesta_optimizacion_2026-12-20.md): propuesta sin tocar el aspecto.
- [GPU del suelo 26/12](rendimiento/gpu_suelo_bosque_2026-12-26.md): qué cuesta el suelo del bosque.
- [Rendimiento de la cueva pintada](rendimiento/cueva_pintada_2026-12-17.md) *(histórico)*.
- [PLAN_ARTE_ENTORNO_2026-12-05](PLAN_ARTE_ENTORNO_2026-12-05.md) *(histórico)*: plan de arte del entorno.
- [ASSETS_PENDIENTES](ASSETS_PENDIENTES.md) *(histórico)*: assets pendientes.
- [PLAN_EOW_VISUAL](PLAN_EOW_VISUAL.md) *(histórico)*: aspecto visual.
- [REVISION_GAMEFEEL_30-10](REVISION_GAMEFEEL_30-10.md) *(histórico)*: tareas de gamefeel.
- [PROPUESTA_BIOMAS](PROPUESTA_BIOMAS.md) *(histórico)*: assets de biomas.
- [V8: deshacer](capturas/v8/DESHACER.md) *(histórico)*.
- [Andar y alturas, Sumicio](capturas/andar_alturas_2026-12-11/resumen_sumicio.md) *(histórico)*.
- [Albedos: medidas](capturas/albedos/MEDIDAS.md): justifica las constantes de los albedos.
- [ANALISIS_DIRECCION_24-10/01](ANALISIS_DIRECCION_24-10/01_codigo_muerto_y_duplicado.md) *(histórico)*: código muerto y duplicado.

## Sonido

- [REVISION_SFX_2027-01-02](REVISION_SFX_2027-01-02.html): repaso de los 315 sonidos con escucha; 32 puntos por mejorar (S01…S32), el fin de sala el primero.
- [DECISIONES_SFX_2026-12-06](DECISIONES_SFX_2026-12-06.md): decisiones de SFX del 6/12.
- [Segunda revisión](DECISIONES_SEGUNDA_REVISION_SFX_2026-12-06.md): sus decisiones.
- [Tercera revisión](DECISIONES_TERCERA_REVISION_SFX_2026-12-06.md): sus elecciones.
- [Cuarta revisión](DECISIONES_CUARTA_REVISION_SFX_2026-12-06.md): sus decisiones.
- [Quinta revisión](DECISIONES_QUINTA_REVISION_SFX_2026-12-06.md): sus decisiones.
- [INVENTARIO_SFX_2026-11-13](INVENTARIO_SFX_2026-11-13.md) *(histórico)*: inventario de SFX.

## Objetos, cofres y sistemas

- [PLAN_BASE_DATOS](PLAN_BASE_DATOS.md): objetos, botín, síntesis, guardado y estados del mundo.
- [PROPUESTA_CONSUMIBLES](PROPUESTA_CONSUMIBLES.md): consumibles.
- [RECOGER_LANZAR_2026-11-04](RECOGER_LANZAR_2026-11-04.md): recoger y lanzar.
- [REUTILIZAR_INTERACTUABLES_2026-12-07](REUTILIZAR_INTERACTUABLES_2026-12-07.md): qué reutilizar para recoger o usar.
- [COFRE_LEGENDARIO_GUION_B2](COFRE_LEGENDARIO_GUION_B2.md): ceremonia del cofre legendario.
- [PROPUESTA_REPARTO_COFRES_2026-12-27](PROPUESTA_REPARTO_COFRES_2026-12-27.md): reparto de premios de los cofres de la ruta, aprobado y montado.
- [LAB_ECO](LAB_ECO.md): percepción y lógica de sala.
- [PROPUESTA_REDISENO_OBJETOS_POCO_CLAROS_2026-12-07](PROPUESTA_REDISENO_OBJETOS_POCO_CLAROS_2026-12-07.md) *(histórico)*: rediseño de objetos poco claros.
- [REVISION_OBJETOS_SINTESIS](REVISION_OBJETOS_SINTESIS.md) *(histórico)*: objetos y síntesis.
- [INTEGRACION_ASSETS_MECANISMOS_2026-12-08](INTEGRACION_ASSETS_MECANISMOS_2026-12-08.md) *(histórico)*: conjuntos mecánicos.

## Kits y herramientas de montaje

- [Kit del pueblo de Terra Fina](conceptos/terra_fina_pueblo/KIT_PUEBLO.md)
- [Cómo montar Terra Fina](conceptos/terra_fina_pueblo/MONTAJE_MODULAR.md): sintaxis del mapa.
- [Conceptos de entorno](conceptos/entornos_c/README.md): referencia visual, versión C.
- [Asesino: guía de piezas](conceptos/asesino_sumicio/GUIA_PIEZAS.md)
- [Asesino: plan de agentes y contrato](conceptos/asesino_sumicio/PLAN_AGENTES.md)
- [Prompts de grimorios](diseno_grimorios/prompts.md)
- [Prompts de grimorios toon](diseno_grimorios/toon/prompts.md)

## Física local (segundo PC)

- [README](fisica_local/README.md): la carpeta.
- [PLAN_PC2](fisica_local/PLAN_PC2.md): plan de investigación y validación.
- [QUIMICA_Y_CONTACTOS](fisica_local/QUIMICA_Y_CONTACTOS.md): conectar química y física.
- [VARIEDAD_LOCAL](fisica_local/VARIEDAD_LOCAL.md): posibilidades nuevas.
- [TIEMPO_LOCAL](fisica_local/TIEMPO_LOCAL.md): registro de movimiento y pausa.
- Guías de laboratorio: [cámaras](fisica_local/CAMARAS_PC2.md), [cargas](fisica_local/CARGAS_PC2.md), [fundición](fisica_local/FUNDICION_PC2.md), [interacciones](fisica_local/INTERACCIONES_PC2.md), [molino](fisica_local/MOLINO_PC2.md), [montaña](fisica_local/MONTANA_PC2.md), [puentes](fisica_local/PUENTES_PC2.md), [rebobinado](fisica_local/REBOBINADO_PC2.md), [santuario](fisica_local/SANTUARIO_PC2.md), [taller](fisica_local/TALLER_PC2.md), [valle](fisica_local/VALLE_PC2.md), [viaducto](fisica_local/VIADUCTO_PC2.md), [viento](fisica_local/VIENTO_PC2.md).

## Estudios y referencias externas

- [ANALISIS_EOW](ANALISIS_EOW.md): qué aprender de Echoes of Wisdom.
- EoW en detalle: [tablas](estudios/eow/EOW_1_TABLAS.md), [niveles](estudios/eow/EOW_2_NIVELES.md), [actores](estudios/eow/EOW_3_ACTORES.md), [assets](estudios/eow/EOW_4_ASSETS.md).
- [PLAN_EOW](PLAN_EOW.md) *(histórico)*: plan de lo aprendido de EoW.
- [Genshin: dirección de arte](estudios/GENSHIN_DIRECCION_ARTE_2026-11-07.md): qué copiar.
- [MAGES_OF_MYSTRALIA_2026-11-21](MAGES_OF_MYSTRALIA_2026-11-21.md): análisis del juego.
- [ECHOES_OF_MYSTRALIA_2026-11-21](ECHOES_OF_MYSTRALIA_2026-11-21.md): qué aprovechar.
- [MYSTRALIA_VFX_HECHIZOS_CODIGO_2026-11-24](MYSTRALIA_VFX_HECHIZOS_CODIGO_2026-11-24.md): cómo monta sus VFX.
- [FICHA_ESTUDIO_MYSTRALIA](FICHA_ESTUDIO_MYSTRALIA.md): plantilla para rellenar jugando.
- [INVESTIGACION_BOTW_TOTK_2026-12-14](INVESTIGACION_BOTW_TOTK_2026-12-14.md): qué hace creíble un mundo reactivo.
- [ROMFS_REACTIVIDAD_TOTK_2026-12-14](ROMFS_REACTIVIDAD_TOTK_2026-12-14.md): química y reacciones de TOTK.
- [ESTUDIO_ANIMACION_TOTK_2026-12-15](ESTUDIO_ANIMACION_TOTK_2026-12-15.md): animación del jugador en TOTK.
- [REFERENCIAS_JUEGOS_2026-11-21](REFERENCIAS_JUEGOS_2026-11-21.md): gamefeel, hechizos y combate.
- [REFERENCIAS_PUZLE_COMBATE_2026-12-04](REFERENCIAS_PUZLE_COMBATE_2026-12-04.md): cifras para el generador.
- [Capturas de referencia (prueba 2)](capturas/comparativa_vfx/referencia/LEEME.md): su origen.
- [Capturas de referencia (prueba 3)](capturas/comparativa_vfx/referencia_toy/LEEME.md): su origen.
- [Tierra: referencias de Pablo](capturas/referencias/tierra_pack/LEEME.md)
- [Tierra: vídeo de referencia](capturas/referencias/tierra_video_godot/LEEME.md)
- [MEDICIONES_RUTA_2027-01-01](MEDICIONES_RUTA_2027-01-01.md): enemigos, puzles, cofres y uso de hechizos por nivel de la ruta (lo reescribe `python herramientas\mediciones_ruta.py`).

---

## Retirados el 27/12/2026

Se borraron 95 documentos ya ejecutados o superados. Se recuperan con `git show bc1d70238:docs/<nombre>.md`.

**En `docs/`:** AGUA_PUZLES, ANALISIS_CAMARA_2026-12-04, ANIMACION, ANIMACION_TOTK_2026-12-15, AUDITORIA_SFX_AMPLIADA_2026-12-06, AUDITORIA_SFX_QUINTA_TANDA_2026-12-06, BOSQUE_01_MEJORADO_PROPUESTA_2026-11-21, CATALOGO_EXISTENTE_2026-11-22, CATALOGO_PUZLES_2026-11-26, CATALOGO_PUZLES_2026-11-27, COFRES_IMPLEMENTACION_Y_PRUEBA_2026-11-19, COMPARATIVA_VFX_GODOT_UNREAL_2026-11-01, CONCEPTOS_SALA_HAZ_2026-12-10, CONCEPTO_APERTURA_COFRES_2026-11-19, CONCEPTO_BOSQUE03_2026-12-19, DEBILIDADES_ELEMENTOS_2026-11-21, ENGANCHE_VFX_TOY_2026-11-02, ESCENA_TERRAFINA_INVENTARIO_2026-12-09, ESTILO_PINTADO_2026-12-17, ESTRUCTURA_CODIGO_2026-10-30, FASE0_REVISION_PUZLES_R1_R5_2026-12-16, FASE14_PRESENTACION, FILTRO_COMBINACIONES_DEMO_2026-12-01, FORMAS_EFFEKSEER_2026-11-25, Gondemunde, HAZ_EFFEKSEER_2026-11-25, HIERBA_OPTIMIZACION, IMPLEMENTAR_TECNICAS, MEJORAS_POTENCIA, NUEVOS_SISTEMAS, OPTIMIZACION_PILOTO_V7_2026-12-05, PENDIENTES, PERSONAJE, PILOTO_ARTE_ENTORNO_2026-12-05, PILOTO_ARTE_V7_2026-12-05, PILOTO_CUEVA_V3_2026-12-07, PILOTO_RUINAS_V1_2026-12-06, PLAN_ACCION_TEST2, PLAN_GAMEFEEL_2026-11-22, PLAN_IMPLEMENTACION_COFRES_2026-11-19, PLAN_PILOTO_ARTE_V7_2026-12-05, PLAN_PILOTO_ARTE_V8_2026-12-05, PLAN_POSICION_BAJO_PIES_2026-12-24, PLAN_TRES_FRENTES, PROMPT_RESUMEN_GAMEFEEL, PROMPT_RESUMEN_HECHIZOS, PROPUESTA_AGUA_TOY_2026-11-02, PROPUESTA_PREVISION_CASTEO_2026-11-22, PROPUESTA_RUINAS_REHECHAS_2026-12-02, PRUEBA2_VFX_TOON_2026-11-01, PRUEBA3_VFX_TOY_2026-11-01, PRUEBA_CAMARA_CUEVAS_2026-11-19, PUZLES_DEMO_TRES_SELLOS_2026-11-20, PUZLES_LOSTCAVE_2026-11-24, RECIPIENTES_PRUEBA_2026-12-02, RECOGIBLES_DB, REVISION_AGUA_JUGABLE_2026-12-03, REVISION_ASSETS_CUEVA_RUINAS_2026-11-27, REVISION_GOBLIN_SEGUNDA_PASADA_2026-12-06, REVISION_HECHIZOS_DEMO_2026-12-01, REVISION_INTEGRACION_SFX_2026-11-30, REVISION_JUGADORA_SEGUNDA_PASADA_2026-12-06, REVISION_JUGADORA_TERCERA_PASADA_2026-12-06, REVISION_MECANISMOS_2026-12-08, REVISION_RECURSOS_NORN_2026-12-02, REVISION_SFX_2026-11-24, REVISION_SFX_Y_COBERTURA_2026-12-06, R_MENOS_1_TOTK_2026-12-14, SFX_ELEMENTAL_INTEGRACION_2026-12-01, SISTEMAS_PULIDO_2026-12-21, TECNICAS_APLICABLES, TEST2_CONCLUSIONES, propuesta_arquitectura_arte.

**En subcarpetas:** ANALISIS_DIRECCION_24-10/00_INFORME_DIRECCION, ANALISIS_DIRECCION_24-10/02_estados_vs_eow, ANALISIS_DIRECCION_24-10/03_patron_hechizo_en_otros_sitios, ANALISIS_DIRECCION_24-10/06_presentacion, Playtests/PLAYTEST_301026, Playtests/PLAYTEST_CUATRO_ELEMENTOS, Playtests/PLAYTEST_MIGRACION, Playtests/REVISION_PLAYTEST_CUATRO_ELEMENTOS_2026-11-09, capturas/albedos/frames, capturas/andar_alturas_2026-12-11/resumen, capturas/andar_alturas_2026-12-11/resumen_alturas, capturas/andar_alturas_2026-12-11/resumen_escaleras, capturas/comparativa_vfx/CANDIDATOS_FAB_2026-11-01, capturas/comparativa_vfx/godot_toon/NOTAS, capturas/comparativa_vfx/godot_toy/NOTAS, capturas/comparativa_vfx/unreal/NOTAS, capturas/comparativa_vfx/unreal_toon/NOTAS, capturas/v8/DECIDIR, estudios/BLOQUE_AMBIENTE_COMPARACION_2026-11-07, estudios/VFX_DIAGNOSTICO_2026-11-07, maqueta_3d/LEEME, revision_glifos_2026-12-19/INFORME.
