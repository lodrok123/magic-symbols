# docs/ — cómo está organizado

- **[La ruta de la demo, vigente (16/12/2026)](RUTA_DEMO.md)**: cueva de Terra Fina → Bosque 01 → Bosque 02 → Monte Sumicio → Guardabosques y cabaña → Cueva del Canouro. Incluye los hechizos de cada nivel, el final, el encargo de Marimanta y la exportación. Los documentos de rutas y kits anteriores llevan el aviso «Superado».

- [Vecinos por piezas (1/1/2027)](SISTEMA_VECINOS_2027-01-01.md): piezas, colores, oficios y vecinos en `nucleo/datos/vecinos.json`; `Vecinos.ficha(oficio, semilla)` sortea y `Vecinos.montar` devuelve el personaje. Cinco oficios y 42 vecinos de muestra con las ocho prendas de la jugadora, teñidas. Ocho piezas pendientes, pedidas prenda a prenda en [`arte/meshy/PROMPTS_ROPA_OFICIOS.md`](../arte/meshy/PROMPTS_ROPA_OFICIOS.md).

- [Los cuerpos de los habitantes de Terra Fina (1/1/2027)](CUERPOS_HABITANTES_2027-01-01.md): el de mujer es `jugadora_intermedia`; el de varón derivado de ella no convence (Pablo: «se nota que está modificada») y queda provisional: se pide entero a Meshy (`arte/meshy/PROMPTS_HABITANTE_VARON.md`). Se quedan la varianza por semilla y el color de pelo y piel en el shader.

- [Gamefeel del libro de hechizos (29/12/2026)](GAMEFEEL_LIBRO_2026-12-29.md): tinta en el trazo, pluma al escribir, relleno automático sello → glifos, raspador al borrar y color del elemento en los sellos; interruptores, capturas y lo que falta por oír. [Páginas: 4 en la demo y cómo llegar a 16](PAGINAS_LIBRO_ESCALADO_2026-12-29.md): capítulos de 4 ya hechos y cinco alternativas comparadas.

- [Mecanismos y conjuntos con lógica física (8/12/2026)](REVISION_MECANISMOS_2026-12-08.md): contrapeso/reja, depósito/canal/cubo y balanza; [integrados con los assets existentes](INTEGRACION_ASSETS_MECANISMOS_2026-12-08.md), banco F6, 49 comprobaciones y 13 capturas nuevas. Revisión de los montajes antiguos y límites de integración.

- [Cuarta tanda de SFX · decisiones registradas (6/12/2026)](REVISION_SFX_CUARTA_TANDA_2026-12-06.html): 14 respuestas guardadas; N02/N05/N06/N08 conservan actual, N13 sigue pendiente y N12 A queda elegido con nivel mucho más suave. [Registro y muestras elegidas](DECISIONES_CUARTA_REVISION_SFX_2026-12-06.md) · [Comparar solo el nivel de curación](REVISION_SFX_CURACION_SUAVE_2026-12-06.html) · [Auditoría y cobertura](AUDITORIA_SFX_AMPLIADA_2026-12-06.md). Sin integrar al juego.

- [Tercera tanda de SFX · cerrada (6/12/2026)](REVISION_SFX_TERCERA_TANDA_2026-12-06.html): elegidas T01 B (cuerdas suaves ×0,84), T02 A (agua −3 dB) y T03 C (punteo mágico corto). [Registro y muestras elegidas](DECISIONES_TERCERA_REVISION_SFX_2026-12-06.md) · [Historial de segunda tanda](DECISIONES_SEGUNDA_REVISION_SFX_2026-12-06.md). R06, R11 y R16 se mantienen pendientes; sin integrar al juego.

- [Segunda tanda de SFX (6/12/2026)](REVISION_SFX_SEGUNDA_TANDA_2026-12-06.html): 16 fichas y 48 muestras tras las notas de Pablo; impactos elementales reforzados, esquiva de viento, avisos por amenaza, referencias de arco, progreso, agua recuperada y ajustes por material. [44 decisiones y reglas de uso](DECISIONES_SFX_2026-12-06.md). Sin integrar al juego.

- [Revisión de SFX y cobertura (6/12/2026)](REVISION_SFX_Y_COBERTURA_2026-12-06.html): 11 láminas con 24 candidatos de sustitución y 20 eventos sin señal propia o con cobertura parcial; comparaciones actual/A/B, nivel igualado y exportación de decisiones. Propuestas con los packs existentes, sin integrar cambios. [Informe](REVISION_SFX_Y_COBERTURA_2026-12-06.md) · [PDF](../output/revision_sfx_2026-12-06/laminas/revision_sfx_2026-12-06.pdf).

- [Prueba de arte V9 frente a V8 (6/12/2026)](PILOTO_ARTE_V9_2026-12-06.html): diez comparaciones con cortinilla y cámaras iguales; matorral propio, hierba curva y ribera terrestre. Escena independiente sobre el mapa V8, con controles de relieve, bloqueos y agua. [Abrir V9](../tools/probar_piloto_arte_v9.cmd).

- [24 salas de combate para los glifos demo (5/12/2026)](SALAS_COMBATE_GLIFOS_DEMO_2026-12-05.html): revisión de enemigos, atlas con filtros y coordenadas, 48 colocaciones con sus reflejos y 48 apoyos opcionales añadidos al escenario. Geodas, coberturas, braseros, hierba y la nueva tinaja de agua rompible amplían las opciones sin imponer una solución. Plantillas `gd01–gd24` y niveles `PtGlifos01–24`, pendientes de playtest. [Seis planos prioritarios](SALAS_COMBATE_GLIFOS_DEMO_2026-12-05.svg).

- [Mecanismos de ruinas, bosque y cueva: conceptos (3/12/2026)](CONCEPTOS_MECANISMOS_BIOMAS_2026-12-03.html): ocho tipos solicitados, diez PNG contando las variantes de brasero de una, dos y tres muescas; cuatro láminas de máximo tres elementos. Receptores de agua vacíos, braseros sin llama, fuente y prompts en `arte/conceptos/mecanismos_biomas_2026-12-03/`; sin generar GLB ni integrar en juego.

- [Nueve conceptos por pieza para trampas de ruinas (3/12/2026)](CONCEPTOS_RUINAS_TRAMPAS_PIEZAS_2026-12-03.html): PNG independientes con transparencia siguiendo `arte/meshy/PROMPTS_RUINAS_TRAMPAS.md`; piezas fijas y móviles separadas, prensa sin dintel y mazo de un pilar. Imágenes y prompts en `arte/conceptos/ruinas_trampas_piezas_2026-12-03/`; sin generar GLB ni integrar en juego.

- [Conceptos para los placeholders de ruinas · color actualizado (3/12/2026)](ANALISIS_PLACEHOLDERS_RUINAS_2026-12-02.html#conceptos-nuevos): cinco imágenes nuevas de pinchos, mazo, prensa, indicador de nivel y balsa. Corregidas con la captura actual de Pablo: gris con matiz violáceo, musgo oliva e hierro casi negro. Imágenes, referencia y prompts en `conceptos_ruinas_2026-12-03/`; sin integrar en juego.

- [Laboratorio y nivel jugable del agua de referencia (3/12/2026)](LAB_AGUA_REFERENCIA_2026-12-03.md): ensayo A/B y nivel con protagonista, grimorio, vadeo, dos piscinas y flotadores. Nivel F6: `escenas/PruebaAguaReferencia.tscn`; lanzador: `tools/probar_agua_jugable.cmd`. Conserva también el laboratorio de material original y sus capturas.

- [Revisión del nivel de agua jugable: A, B y Echoes (3/12/2026)](REVISION_AGUA_JUGABLE_2026-12-03.md): con la luz del juego B pierde el centelleo y A tiene manchas lechosas (su especular); el agua somera no se ve en ninguna. Propuesta: modo C con brillo de sol virtual, agua somera visible y lecho teñido.

- [El agua frente a la industria (3/12/2026)](COMPARATIVA_AGUA_INDUSTRIA_2026-12-03.md): Echoes of Wisdom, Link's Awakening, Ocarina of Time 2026, Wind Waker, Sea of Thieves, Croakwood…; qué nos separa (centelleo, color de diorama) y siete pasos para acercarnos.

- [Análisis del ejecutable Godot 4 Water test (3/12/2026)](ANALISIS_AGUA_IWS_2026-12-03.html): extracción verificada de 198 recursos, DLL y shaders, once capturas y comparador de capas; normales, óptica, espuma, flotación, costes y comparación con el agua actual. [Informe técnico](ANALISIS_AGUA_IWS_2026-12-03.md).

- [Referencias de juegos para mejorar el agua (3/12/2026)](ANALISIS_REFERENCIAS_AGUA_2026-12-03.md): ocho referencias con fuentes primarias, comparación con la simulación y presentación actuales, prioridades y seis propuestas de salas de volumen, corriente y cambios de estado.

- [Ensayo completo de agua y vapor (2/12/2026)](ENSAYO_COMPLETO_AGUA_VAPOR_2026-12-02.html): comparación simultánea actual/ensayo, orillas dinámicas, texturas/regiones, vapor suave y tres variantes, gas con densidad 3D y chorros volumétricos; capturas y costes medidos. F6: `laboratorios/LabAguaVaporCompleto.tscn`. [Informe técnico](ENSAYO_COMPLETO_AGUA_VAPOR_2026-12-02.md).

- [Propuesta de Norn y laboratorio de mecánicas y efectos (2/12/2026)](PROPUESTA_NORN_Y_POC_2026-12-02.html): condensación, baba sólida y selección contextual de ataques; comparación de mallas/shaders actuales con ensayos de agua y gas. Entrada F6: `laboratorios/LabNornPoC.tscn`. [Propuesta técnica y fuentes](PROPUESTA_NORN_Y_POC_2026-12-02.md).

- [Placeholders de las 30 salas de ruinas: propuesta de assets (2/12/2026)](ANALISIS_PLACEHOLDERS_RUINAS_2026-12-02.html): 33 piezas provisionales en 11 familias, 26 candidatos capturados en Godot, variantes y mapa de sustituciones por sala. Distingue modelos reutilizables de trampas que necesitan composición o piezas nuevas; sin integrar cambios de juego.

- [Variantes 3D de setas desde la textura base (1/12/2026)](VARIANTES_SETAS_3D_2026-12-01.html): 10 estados capturados en Godot frente a los iconos glossy; siete mapas UV editados con image_gen, materiales por variante y feedback de esporas. Escenas nuevas en `arte/variantes_ingredientes_2026-12-01/setas/`; originales conservados y sin conectar al juego.

- [Packs recientes: fuentes 3D y resultados 2D (1/12/2026)](REVISION_PACKS_INGREDIENTES_2026-12-01.html): 28 candidatos capturados de Pure Nature, Stylescape, SH, Lost Cave y Provencal, con revisión visual, usos concretos, descartes y enlaces a ingredientes. Plan de producción: 13 fuentes recolectables, 22 resultados reactivos, 9 materiales de fuentes reactivas y 11 de botín compartido; sin exigir malla exclusiva de cada resultado. Integrado como notas y enlaces en la comparación.

- [Láminas de ingredientes con acabado 3D brillante (1/12/2026)](LAMINAS_INGREDIENTES_2D_GLOSSY_3D_2026-12-01.html): conjunto de 40 propuestas, con las setas corregidas como referencia y tres láminas nuevas de flores, algas/raíces y minerales/criaturas. Transparencia, nombres e IDs; conserva la alternativa pintada y no sustituye iconos del juego.

- [Láminas 2D de ingredientes (1/12/2026)](LAMINAS_INGREDIENTES_2D_2026-12-01.html): cuatro PNG transparentes con 40 propuestas para ingredientes sin icono propio. Galería con nombres/IDs, fondo claro/oscuro y mapa de posiciones. Assets y prompts en `arte/laminas/ingredientes_2d_2026-12-01/`; sin sustituir iconos del juego.

- [Comparación 3D / 2D nuevo / 2D actual de los 55 ingredientes (1/12/2026)](INVENTARIO_VISUAL_INGREDIENTES_2026-12-01.html): actualizada con las 40 propuestas glossy y las setas corregidas. Cada ingrediente enlaza a su lámina/celda, imagen 2D actual, captura y archivo 3D disponible. Conserva los 15 PNG propios y distingue candidatos sin integrar. Filtros, propiedades y obtención; datos en `docs/inventario_visual_ingredientes_2026-12-01/`.

- [Primer filtro de combinaciones de hechizos de la demo](FILTRO_COMBINACIONES_DEMO_2026-12-01.html): 5.148 recetas, buscador y 11 dudas para Pablo con pasos de comprobación. [Informe técnico y límites](FILTRO_COMBINACIONES_DEMO_2026-12-01.md).

- [Prueba de avisos naturales (1/12/2026)](PRUEBA_AVISOS_NATURALES_2026-12-01.html): comparación anterior/prueba para goblin, gólem y limo. [Integración provisional](PRUEBA_AVISOS_NATURALES_2026-12-01.md).

- [Loot de bosque/ruinas y prototipo de síntesis (1/12/2026)](PROTOTIPO_LOOT_SINTESIS_2026-12-01.html): inventario de 111 objetos y 40 recetas; cuatro listas de loot (enemigos/suelo por bioma), simulación por semilla y mesa de mezclas. Épicos y legendarios fijos. Fuente editable: `nucleo/datos/loot_biomas_prototipo.tsv`. Exportaciones en `docs/loot_sintesis_2026-12-01/`. Prototipo aislado, sin cambiar el loot activo.

- [Avisos de ataque de enemigos · revisión SFX (1/12/2026)](REVISION_AVISOS_ENEMIGOS_2026-12-01.html): 10 familias, 31 muestras actuales y alternativas; decisiones por familia o aviso común.

- [Hechizos de la demo sin glifos · revisión automatizada](REVISION_HECHIZOS_DEMO_2026-12-01.md) y [tres fichas de revisión](PLANTILLAS_REVISION_HECHIZOS_DEMO_2026-12-01.html): fuego/agua se rechazan sin glifos; tierra se permite. Resultados, límites y comprobaciones manuales pendientes.

- [Elemental · elecciones finales EB05, EB15 y EB18](REVISION_SFX_ELEMENTAL_REVISION2_2026-12-01.html): C, B y B aceptadas e integradas. [Integración de los 18 eventos](SFX_ELEMENTAL_INTEGRACION_2026-12-01.md).

- [Revisión SFX del elemental del bosque (1/12/2026)](REVISION_SFX_ELEMENTAL_2026-12-01.html): 18 eventos y 33 muestras actuales o propuestas; decisiones y resumen para el chat.

- [Escucha SFX · tanda 15 (83–88)](ESCUCHA_SFX_TANDA15_2026-11-30.html): gólem, loberno, división del limo y raíces; elecciones aceptadas e integradas.

- [Escucha SFX · tanda 14 (77–82)](ESCUCHA_SFX_TANDA14_2026-11-30.html): propuestas pendientes de validación, con 14 muestras y notas de decisión.

- [Integración de los SFX aprobados (30/11/2026)](REVISION_INTEGRACION_SFX_2026-11-30.md): sustituciones, rutas corregidas y pruebas de los sonidos autorizados.

**Empieza por aquí (2/11/2026):**

- [`GDD.md`](GDD.md): qué juego es, pilares, bucle, qué está decidido y qué no (dos páginas).
- [`DIRECCION_2026-11-02.md`](DIRECCION_2026-11-02.md): dónde está el proyecto y por dónde seguir.
- [`CONTEXTO.md`](CONTEXTO.md) y [`PROPIETARIOS.md`](PROPIETARIOS.md): cómo se trabaja y quién toca qué.

**VFX de hechizos (13/11/2026):**

- [`VFX_HECHIZOS_VIGENTE_2026-11-13.md`](VFX_HECHIZOS_VIGENTE_2026-11-13.md): cómo se dibuja hoy un hechizo (enganche, toys, capas, ajustes y topes).
- [`VFX_MATRIZ_COBERTURA_2026-11-13.md`](VFX_MATRIZ_COBERTURA_2026-11-13.md): qué dibuja cada elemento en cada figura y en cada tiempo, y los huecos.

Los documentos nuevos van fechados `NOMBRE_AAAA-MM-DD.md` y se enlazan desde este archivo.

> Aviso: la tabla de carpetas de abajo (`proyecto/`, `arte/`, `sistemas/`) es de la reorganización del 5/10 y **no refleja la disposición actual**: hoy los documentos están sueltos en `docs/`, con `qa/`, `Playtests/`, `capturas/` y `maqueta_3d/` como subcarpetas. Sin reescribir por no estar en el encargo; las rutas de abajo (`proyecto/PROPIETARIOS.md`, `poc_25d/LEEME.md`) ya no existen.

Cuatro carpetas por tema. Un documento vive en una sola; si no sabes dónde
va, es que no hace falta crearlo (regla 7 de `proyecto/PROPIETARIOS.md`).

| carpeta | qué hay | dueño |
|---|---|---|
| `proyecto/` | reglas y estado: `CONTEXTO.md`, `PROPIETARIOS.md`, `PLAN_ARREGLOS.md` (el único plan), `DIARIO.md`, `DISENO_FUTURO.md` | Pablo (el diario lo escriben los dos contextos) |
| `arte/` | dirección de arte y assets: `ARTE.md`, `ASSETS_PENDIENTES.md`, `PERSONAJE.md`, `ANIMACION.md`, las referencias PNG, y los borradores de hoy sobre estilo | Pipeline |
| `sistemas/` | contratos y guías de sistemas de juego: `NUEVOS_SISTEMAS.md`, `ESTADOS_SUELO.md`, `runas.png`, y los borradores de técnicas para la maqueta 3D | Juego (lo que es contrato lo lee el Pipeline) |
| `qa/` | lo medido: `QA_ARTE.md`, `TEST2_CONCLUSIONES.md`, `playtests/` (un archivo por sesión de juego) | Juego; los playtests, Pablo |

Fuera de `docs/`, en la raíz: `ARQUITECTURA.md` (lo que el código hace hoy) y
`README.md`. El contrato del pipeline con Godot está en
`export_godot/CONTRATO_GODOT.md`, y el estado de la maqueta 3D en
`poc_25d/LEEME.md`.

**Borradores.** Los documentos creados el 5/10 que no aparecen en la tabla
de `proyecto/PROPIETARIOS.md` §7 están en su carpeta de tema pero son
borradores: su dueño los integra en los vivos y los borra.

- [Previsión durante el casteo](PROPUESTA_PREVISION_CASTEO_2026-11-22.md): siluetas funcionales durante la preparación y verificación.
- [Revisión de SFX](REVISION_SFX_2026-11-24.md): 156 entradas clasificadas y argumentadas, mediciones de 352 archivos y catálogo con reproductores; evaluación técnica provisional, pendiente de escucha.
- [Revisión visual de assets](REVISION_ASSETS_2026-11-24.html): inventario técnico de 1.017 archivos 3D y 2.538 imágenes; 500 entradas renderizadas, 28 acciones prioritarias y 11 mejoras opcionales, con capturas y CSV en output/revision_assets/.
- [Reprocesado de assets](REPROCESADO_ASSETS_2026-11-24.html): 30 variantes LeLu y la estalagmita corregidas por código; causas, pruebas y comparación antes/después.
- [Paleta natural: lote 2](PALETA_NATURALES_2026-11-24.html): seis assets ajustados por código, lámina antes/después y comparación dentro del Bosque 01 y Lost Cave.
- [Sustituciones: lote 3](SUSTITUCIONES_ASSETS_2026-11-24.html): opción A aplicada a setas, cajas y barril decorativo; comparación previa y barril de pólvora conservado.
- [Combustión de objetos](COMBUSTION_OBJETOS_2026-11-24.html): telaraña y barril de madera, frente desde el impacto, llamas de superficie, apagado y restos; laboratorio y lámina de seis fases.
- [Revisión de interacciones](REVISION_INTERACCIONES_2026-11-24.html): 251 comprobaciones, nueve capturas y prioridades; colmena vacía, cuerda ardiendo y discrepancia de la seta resonante.
- [Colmena y cuerda: revisión aplicada](COLMENA_CUERDA_2026-11-24.html): panal y soporte separados por código, estado vacío consistente al recargar y cuerda con combustión progresiva; ocho capturas.
- [Reacciones de setas](REACCIONES_SETAS_2026-11-24.html): esporas con viento, escarcha con hielo, gotas y humedad con agua; pulso seguido de viento/hielo, ingredientes y lámina de seis estados.
- [Interacciones por código: siete lotes](INTERACCIONES_CODIGO_2026-11-25.html): inventario de 28 actuaciones, componentes reutilizables, laboratorio con 18 muestras, pruebas y tanda posterior de Blender.
- [Tanda de Blender: 12 variantes](BLENDER_INTERACCIONES_2026-11-25.html): fragmentos, frutos separados, deformaciones, agotados y tapa articulada; editables y comparativas.
- [Variantes conectadas al juego](CONEXION_BLENDER_2026-11-25.html): agotamiento del cristal, restos quemados persistentes, roca destructible, caldera dañable y barril abrible; laboratorio y lámina.
- [Prueba integrada en Bosque02](REVISION_ZONA_BLENDER_2026-11-25.html): doce capturas y recarga real del nivel, con lámina, corrección de prioridad de E y carbonización parcial persistente.
- [Primera escucha de SFX](ESCUCHA_SFX_2026-11-25.html): barrido técnico actualizado de 160 entradas y seis candidatos con reproductores, variantes y notas para validar con Pablo.
- [Cambios tras validar los SFX](VALIDACION_SFX_2026-11-25.html): recortes de papel, escritura con el elemento, variantes de interfaz elegidas y piedra aprobada con nivel sutil.
- [Segunda escucha de SFX](ESCUCHA_SFX_TANDA2_2026-11-25.html): casos 7–12, pasos de madera y goblin, impacto de veneno, congelación, voltereta y muerte por tierra; variantes y notas para validar.
- [Segunda tanda aplicada](VALIDACION_SFX_TANDA2_2026-11-25.html): variantes 7–11 fijadas; veneno más grave y voltereta más discreta. Desmoronamiento del caso 12 sustituido por el recorte corto aprobado.
- [Tercera escucha de SFX](ESCUCHA_SFX_TANDA3_2026-11-25.html): casos 13–18, pasos en hierba/tierra/roca, cierre de puerta, maullidos y equipamiento; lista, variantes y notas para validar.
- [Tercera tanda aplicada](VALIDACION_SFX_TANDA3_2026-11-25.html): seis variantes aceptadas, cierre de puerta 3 dB más bajo y preescucha de las selecciones.
- [Cuarta escucha de SFX](ESCUCHA_SFX_TANDA4_2026-11-25.html): casos 19–24, rechazo de interfaz, alerta del goblin, salida de veneno, apertura de puerta, cierre de libro y daño de la jugadora.
- [Cuarta tanda aplicada](VALIDACION_SFX_TANDA4_2026-11-25.html): goblin, impacto de veneno y daño más bajos, apertura elegida, libro conservado y rechazo sutil C aprobado e integrado.
- [Quinta escucha de SFX](ESCUCHA_SFX_TANDA5_2026-11-25.html): casos 25–30, golpe y rotura de escudo, recarga lista, rechazo en el mundo y muertes de goblin y limo.
- [Quinta tanda revisada](VALIDACION_SFX_TANDA5_2026-11-25.html): ajustes 27–30 aplicados y propuestas de madera y rotura para validar los casos 25–26.
- [Rotura de madera y variedad del goblin](VALIDACION_SFX_TANDA5_REVISION2_2026-11-25.html): golpes de madera y burbuja aprobados integrados; nuevas fracturas C/D y variantes de montaje para la muerte del goblin, otros 5 dB más baja.
- [Referencia de madera y goblin aprobado](VALIDACION_SFX_MADERA_GOBLIN_2026-11-25.html): recorte de 0,9 s del vídeo de referencia para validar; tres muertes del goblin integradas a −18 dB.
- [Nueva madera y goblin corto](VALIDACION_SFX_MADERA_GOBLIN_CORTO_2026-11-25.html): 26A aceptado e integrado para madera; tres muertes del goblin cortas aceptadas, a −18 dB.
- [Sexta escucha de SFX](ESCUCHA_SFX_TANDA6_2026-11-25.html): casos 31–36, impactos de carne, piedra y limo, fractura de hielo, explosión de puzle y golpe de maza; trece muestras para validar.
- [Sexta tanda aceptada](VALIDACION_SFX_TANDA6_2026-11-25.html): seis casos aprobados; piedra con variantes 1 y 2, hielo con variante 1 y resto conservado.
- [Séptima escucha de SFX](ESCUCHA_SFX_TANDA7_2026-11-25.html): casos 37–42, apertura de libro, inventario, beber poción, recompensa de cofre, puzle resuelto y pantalla de muerte.
- [Séptima tanda revisada](VALIDACION_SFX_TANDA7_2026-11-25.html): 37–41 aceptados; opción B aceptada e integrada para la pantalla de muerte.
- [Octava escucha de SFX](ESCUCHA_SFX_TANDA8_2026-11-26.html): casos 43–48, señales generales de fuego, agua, hielo, rayo, viento y tierra; 23 variantes para validar.
- [Octava tanda revisada](VALIDACION_SFX_TANDA8_2026-11-26.html): impactos de agua 2 sutil, hielo 3, rayo 1, viento A y tierra 1; fuego A para carga y bucles de fuego ardiendo.
- [Novena escucha de SFX](ESCUCHA_SFX_TANDA9_2026-11-26.html): casos 49–53, inicio de carga de agua, hielo, rayo, viento y tierra. Fuego ya aprobado; continuación sostenida y salidas pendientes de revisión separada.
- [Novena tanda revisada](VALIDACION_SFX_TANDA9_2026-11-26.html): cinco inicios de carga aceptados: agua más grave, hielo A, rayo A, viento 10 dB más sutil y tierra conservada.
- [Décima escucha de SFX](ESCUCHA_SFX_TANDA10_2026-11-26.html): bucles de carga sostenida 54–58 aceptados e integrados para agua, hielo, rayo, viento y tierra; reutilizados también para persistencia por indicación de Pablo.
- [Salida de hechizos: tanda 11](ESCUCHA_SFX_TANDA11_2026-11-26.html): casos 59–64, salida de fuego, agua, hielo, rayo, viento y tierra. Hielo distingue flecha y otras formas; 27 muestras actuales para validar este uso.
- [Salidas de flecha aceptadas](VALIDACION_SFX_TANDA11_2026-11-26.html): casos 59–64 integrados con variante 1 de los seis elementos, únicamente para flechas que viajan.
- [Vuelo de flechas: tanda 12](ESCUCHA_SFX_TANDA12_2026-11-26.html): seis vuelos 65–70 aceptados e integrados; siguen al proyectil y se cortan al terminar. Escucha de tres segundos.
- [Finalización de efectos: tanda 13](ESCUCHA_SFX_TANDA13_2026-11-26.html): seis finales 71–76 aceptados e integrados, con B para hielo; una vez al terminar la última manifestación del hechizo.
- [Agua fluyendo: referencia enlazada](AGUA_FLUJO_2026-11-29.html): nuevo ambiente extraído del vídeo de Pablo, bucle de 2,25 s con cruce de 300 ms y comparativa con el anterior.

- [Inventario de objetos y lógica para recompensas](INVENTARIO_OBJETOS_2026-11-30.html): 106 objetos cruzados con fuentes, recetas, mejoras y representación; registro de 3.341 archivos 3D y 309 escenas propias, filtros y TSV. Asignaciones futuras pendientes de diseño.

- [VFX de los doce lanzables: muestras animadas](VFX_LANZABLES_2026-11-30.html): galería con doce GIF, lámina y laboratorio Godot. Propuestas visuales sin conexión a jugabilidad.

- [VFX revisados con las referencias de Pablo](VFX_REFERENCIAS_LANZABLES_2026-11-30.html): humo reutilizado del vapor, proyectil/impacto de veneno, alternativa radial para el chamán y raíces animadas en Blender. Cuatro muestras sin cambios de jugabilidad.

- [Lanzables 01–04: muestras desde Blender](VFX_BLENDER_LANZABLES_01_04_2026-11-30.html): cuatro editables y GLB animados; luz fija con halo, resina con gravedad e impacto pequeño, hielo con audio del juego y chispa suave. Vídeos individuales con audio y GIF.

- [Base elemental integrada y laboratorio visual](BASE_ELEMENTAL_Y_LABORATORIO_2026-12-02.html): once estaciones, agua/vapor/chorros conectados al juego, perfiles y reutilización, vapor recuperable guardable y taller de materiales, sólidos y selección contextual. [Detalle técnico](BASE_ELEMENTAL_Y_LABORATORIO_2026-12-02.md).

- [Shaders, texturas y mallas con referencia Norn](REVISION_RECURSOS_NORN_2026-12-02.html): inventario visual de recursos, material completo compartido entre laboratorio y juego, espuma de contacto, vapor corregido y geometría indexada. [Auditoría técnica y fuentes](REVISION_RECURSOS_NORN_2026-12-02.md).

- [Patio de materiales: nivel jugable](MUESTRA_JUGABLE_MATERIALES_2026-12-02.html): babas, condensador y líquidos integrados al catálogo, hechizos y guardado; anexo accesible desde Bosque 02, seis capturas y lanzador MUESTRA_MATERIALES.cmd. [Detalle y gramática](MUESTRA_JUGABLE_MATERIALES_2026-12-02.md).

- [Elegir assets para materiales](ELEGIR_ASSETS_MATERIALES_2026-12-02.html): 14 muestras propias numeradas para elegir baba, tapón, recipientes y escombro; selección local copiable para responder en el chat. No modifica la muestra jugable.

- [Originales de Norn: referencia visual](REFERENCIA_ORIGINAL_NORN_2026-12-02.html): 28 materiales, 9 prefabs elementales, 8 texturas enlazadas y 11 capturas originales de Unity; archivos con procedencia y SHA256, separados de la campaña. Abrir con REFERENCIA_NORN.cmd. [Alcance y límites](REFERENCIA_ORIGINAL_NORN_2026-12-02.md).

- [Recipientes en la prueba jugable](RECIPIENTES_PRUEBA_2026-12-02.html): caldera, pila receptora y frascos conectados al contenido del patio; abrir MUESTRA_MATERIALES.cmd. [Detalle](RECIPIENTES_PRUEBA_2026-12-02.md).

- [Shaders Norn adaptados: prueba A/B](ADAPTACION_SHADERS_NORN_2026-12-02.html): doce muestras aisladas y comparación en el patio con F8. PRUEBA_NORN.cmd / LAB_NORN_SHADERS.cmd. [Fuentes, alcance y validación](ADAPTACION_SHADERS_NORN_2026-12-02.md).

- [Prueba controlada con recursos del juego](CONTROL_RECURSOS_JUEGO_2026-12-02.html): nueve casos A/B con paleta y texturas propias, reloj fijo, carga visual 1/9, comparador deslizante y medición CPU/GPU. PRUEBA_CONTROLADA_GODOT.cmd. [Protocolo y límites](CONTROL_RECURSOS_JUEGO_2026-12-02.md).

- [Un mapa por concepto de puzzle](MAPAS_CONCEPTOS_PUZLES_2026-12-05.html): atlas de 20 prototipos independientes con el kit demo, planos, pistas y favoritos. Abrir con `tools\probar_puzles_concepto.cmd` y elegir 1–20; R reinicia, RePág/AvPág cambian de mapa y F1 muestra la pista. Pendientes de playtest.

- [Ruinas: diez puzzles con los assets nuevos y el kit demo](PROPUESTA_PUZLES_RUINAS_ASSETS_2026-12-06.html): seis salas 3x3 y cuatro instalaciones opcionales, planos, soluciones, atajos y favoritos. Diez plantillas nativas, dos recetas y dos recorridos exportados. Abrir `tools/probar_ruinas_assets_demo.cmd`; Alt + número cambia de sala. Pendientes de playtest.

- [Quinta revisión SFX: 13 casos nuevos](REVISION_SFX_QUINTA_TANDA_2026-12-06.html): guardia mágica, veneno/lavado, objetivo intermedio, fin de nivel, conversación y los nuevos avisos provisionales de combate. Cuatro láminas y 39 muestras; [evidencia y límites](AUDITORIA_SFX_QUINTA_TANDA_2026-12-06.md). Propuestas sin integrar; decisiones anteriores conservadas.

- [Decisiones de la quinta revisión SFX](DECISIONES_QUINTA_REVISION_SFX_2026-12-06.md): doce casos cerrados y P10 para revisar. [Voz grabada para P10](REVISION_SFX_VOZ_GRABADA_2026-12-06.html): fragmento humano continuo y seis sílabas montadas de una grabación instalada, tono natural; comparación con las tres voces actuales. Sin integración.

- [Jugadora: segunda pasada de animaciones](REVISION_JUGADORA_SEGUNDA_PASADA_2026-12-06.md): diez clips corregidos, 21 aceptados ocultos y una animación pendiente. Historial conservado; volver a validar en REVISION_ANIMACIONES.cmd.

- [Jugadora: tercera pasada](REVISION_JUGADORA_TERCERA_PASADA_2026-12-06.md): 28 aceptadas y cuatro casos ajustados de nuevo; comentarios e historial conservados.

- [Goblin guerrero: segunda pasada](REVISION_GOBLIN_SEGUNDA_PASADA_2026-12-06.md): porra orientada según la referencia, golpe y sacudida al fuego corregidos, Walk002 en la aproximación. Tres casos para volver a validar y respuestas conservadas.
