# Revisión de SFX y cobertura · 6/12/2026

[Abrir las 11 láminas con audio A/B](REVISION_SFX_Y_COBERTURA_2026-12-06.html).

## Resultado

24 candidatos para revisión (S01–S24), con dos alternativas por caso, y 20 eventos sin señal propia o con cobertura parcial (H01–H20), también con dos propuestas. 116 muestras en dos modos de nivel: 232 WAV. Ningún catálogo, escena, ajuste del usuario ni audio original modificado. Ninguna decisión de esta propuesta está aprobada o integrada.

Escuchar primero S01 (debilidad), S02–S03 (grimorio), S04 (pulso), S05 (aviso genérico), S06 (ritual del chamán) y S17 (trinos). El ping contiene un 100 % de energía en 2–6 kHz y los trinos un 98,5–99,9 %. S06/S15 son sonidos de pack brillantes; no son los respaldos sintéticos. Pulso, compuerta y avisos musicales se incluyen por su carácter tonal o acumulación, aunque no concentren agudos. El origen sintético por sí solo no implica estridencia.

## Sustituciones propuestas

| Caso | Evento | Selección actual | Motivo / prioridad | Código |
|---|---|---|---|---|
| S01 | Acierto de debilidad | Sfx.ping_debil: ping_debil.wav (f) | Síntesis propia; P0 | presentacion/sensacion_3d.gd:460 |
| S02 | Sello correcto y esquiva perfecta | Sfx.sello_ok: sello_ok.wav (f) | Síntesis propia; P0 | magia/grimorio.gd:559; jugador/jugador_3d.gd:1485 |
| S03 | Sello incorrecto | Sfx.sello_no: sello_no.wav (f) | Síntesis propia; P0 | magia/grimorio.gd:523 |
| S04 | Pulso y resonancias | Sfx.pulso_resonante: pulso_resonante.wav (f) | Síntesis propia; P0 | objetos/pulso_3d.gd:294 |
| S05 | Aviso de ataque genérico | Sfx.aviso_ataque: aviso_ataque.wav (f) | Síntesis propia; P0 | enemigos/aviso_ataque_3d.gd:249 |
| S06 | Barrera ritual del chamán | Sfx3D.escudo_golpe: sn_escudo_golpe_0.ogg (f_sn) | Pack Sonniss · brillo espectral; P0 | enemigos/chaman_3d.gd:373 |
| S07 | Disparo del arco físico | Sfx3D.arco: arco.wav (f) | Síntesis propia; P1 | enemigos/combate_3d.gd:2853; objetos/trampa_flechas_3d.gd:317 |
| S08 | Curvas de la vagoneta | Sfx3D.vagoneta_chirrido: rueda_chirria.wav (f) | Síntesis propia; P1 | objetos/vagoneta_3d.gd:225 |
| S09 | Placa de presión | Sfx.placa_hunde: placa_hunde.wav (f) | Síntesis propia; P1 | objetos/pulsador_3d.gd:398 |
| S10 | Movimiento de compuerta | Sfx.compuerta_baja: compuerta_baja.wav (f) | Síntesis propia; P1 | objetos/compuerta_3d.gd:280 |
| S11 | Sala de combate despejada | Sfx.sala_limpia: sala_limpia.wav (f) | Síntesis propia; P1 | presentacion/sensacion_3d.gd:1015 |
| S12 | Misión completada | Sfx.mision_completada: mision_completada.wav (f) | Síntesis propia; P1 | presentacion/ui/mision_hud.gd:71 |
| S13 | Aumento de tinta máxima | Sfx.tinta_sube: logro_fanfarria.wav (f) | Síntesis propia; P1 | nucleo/tinta.gd:196 |
| S14 | Pista y pequeño progreso | Sfx.logro_pista: logro_pista.wav (f) | Síntesis propia; P1 | magia/lanzador_3d.gd:1471; presentacion/ui/mision_hud.gd:60 |
| S15 | Brillo de cofre | Sfx.logro_brillo: sn_logro_brillo_0.ogg (f_sn) | Pack Sonniss · brillo espectral; P1 | objetos/ceremonia_cofre_3d.gd:432 |
| S16 | Remate de muerte por fuego | Sfx.pira_muerte: pira.wav (f) | Síntesis propia; P1 | enemigos/combate_3d.gd:4384 |
| S17 | Pájaros del bosque | Sfx.amb_pajaros: amb_pajaros_0.wav (f) | Síntesis propia; P0 | nucleo/ambiente_zona.gd:186 |
| S18 | Llenado de recipiente | Sfx.llenado: llenado.wav (f) | Síntesis propia; P1 | nucleo/sfx.gd:593 |
| S19 | Capa común de salida de conjuro | Sfx.lanzar_salida: lanzar_salida.wav (f) | Síntesis propia; P1 | presentacion/sensacion_3d.gd:243 |
| S20 | Golpe genérico contra el mundo | Sfx.golpe_mundo: golpe_mundo.wav (f) | Síntesis propia; P1 | presentacion/sensacion_3d.gd:1170 |
| S21 | Aturdimiento genérico | Sfx.aturdido: sn_aturdido_0.ogg (f_sn) | Pack Sonniss · resonancia tonal; P1 | presentacion/reacciones_vfx_3d.gd:26 |
| S22 | Ambiente de sala | Sfx.amb_sala: amb_sala_loop.wav (f) | Síntesis propia; P1 | nucleo/ambiente_zona.gd:161 |
| S23 | Capa rítmica de combate | Sfx.combate_loop: combate_loop.wav (f) | Síntesis propia; P2 | presentacion/sensacion_3d.gd:1023 |
| S24 | Reacción de empuje | Sfx.empujado: empujado.wav (f) | Síntesis propia; P1 | presentacion/reacciones_vfx_3d.gd:26 |

S06 es una discrepancia entre usos: Sfx3D.escudo_golpe del ritual del chamán sigue seleccionando Sonniss; Sfx.escudo_golpe del escudo físico ya elige madera aprobada. No debe alterarse esta última para resolver el ritual. S02 comparte nombre con la esquiva perfecta: conviene separar usos antes de integrar una elección para el libro.

## Elementos sin señal propia o con cobertura parcial

«Sin llamada directa» no equivale a «mudo»: se revisaron las señales, consumidores, herencia y las rutas de reacciones/logros. Hay 38 scripts de objetos sin llamada directa a audio; la selección de abajo identifica eventos concretos que sí se beneficiarían de una señal. Un hechizo, daño o ambiente puede sonar aunque falte la señal local. Es una auditoría estática, no una prueba de silencio de toda una partida.

| Caso | Evento | Evidencia y cobertura | Enganche propuesto | Código |
|---|---|---|---|---|
| H01 | Pinchos: aviso, salida y recogida | La máquina de fases cambia de aviso a golpe y emite golpea, sin llamada de audio ni conexión de esa señal a un reproductor en los scripts revisados. | Un clic al entrar en aviso; raspado y golpe al desplegar. Recogida suave. No emitir por frame. | objetos/trampa_mecanica_ruinas.gd:103 |
| H02 | Prensa: movimiento e impacto | La prensa añade el grupo peso y daña, pero su movimiento/contacto carecen de señal propia. El daño del receptor no cubre el golpe contra suelo vacío. | Montaje orientativo: aviso, descenso e impacto. Disparar el impacto cuando la cabeza contacta, no al empezar la fase. | objetos/trampa_mecanica_ruinas.gd:112 |
| H03 | Mazo pendular: preparación y barrido | Comparte controlador sin audio directo; el barrido cambia de sentido y golpea sin foley del arma. | Una señal de preparación por ciclo y un roce de aire por pasada. Impacto adicional solo al tocar algo. | objetos/trampa_mecanica_ruinas.gd:109 |
| H04 | Roca de trampa: rodadura y frenada | La rama roca avanza y detecta bloqueo; no inicia un bucle de fricción ni un impacto propio al pararse. | Bucle ligado a velocidad, fundido al frenar. Un golpe al choque, sin repetir por casilla ni por frame. | objetos/trampa_mecanica_ruinas.gd:119 |
| H05 | Balsa: ponerse a flote y atracar | a_flote y atraca se emiten sin respuesta propia de audio en el objeto ni conexiones sonoras en los consumidores revisados. | Ejemplo: flotación y atraque separados 1,2 s. Dos eventos; no un bucle que compita con el río. | objetos/balsa_3d.gd:158; objetos/balsa_3d.gd:179 |
| H06 | Tinaja frágil: rotura y derrame | romper oculta el recipiente, libera la casilla y vierte agua real. No emite rotura de cerámica ni salpicadura propia. Las reacciones de lo mojado pueden sonar por separado. | Una rotura y un derrame por tinaja. El primer golpe de hechizo puede sonar: evitar duplicar su impacto. No se ha encontrado una rotura de cerámica aislada en el material auditado: A usa fragmentos diseñados de vidrio como aproximación; validar timbre. | objetos/tinaja_fragil_3d.gd:124 |
| H07 | Cuerda: tensado y rotura | Arder y romper cambian el visual, emiten señales y sueltan lo sostenido. No hay foley propio de fibra que se rompe. El sonido de compuerta, si la sostiene, no explica la cuerda. | Tensión corta y corte al pasar a ROTA. El fuego se revisa aparte: no duplicar crepitar si ya lo aporta la presentación. | objetos/cuerda_3d.gd:324 |
| H08 | Molino: inicio de giro y eje | La velocidad y girando se actualizan sin bucle ni señal mecánica propia. El agua del entorno es otra capa. | Bucle suave según velocidad real y fundido al parar. La muestra contiene solo 2,5 s de eje, no agua añadida. | objetos/molino_3d.gd:210 |
| H09 | Nexo de rayo: activarse y descargarse | _poner cambia el estado y la conductividad y emite cambio, sin señal de transición propia. Puede oírse el rayo que lo activa. | Un chasquido por transición y un final distinto; no repetir sobre una conexión estable. | objetos/nexo_rayo_3d.gd:132 |
| H10 | Indicador de nivel de agua | leer cambia alcanzado y emite nivel_alcanzado, sin aviso local. El logro general de la sala puede sonar más tarde. | Un toque al cruzar el umbral estable; otro más suave al perderlo. Mantener histéresis para evitar clics continuos. | objetos/nivel_agua_3d.gd:99 |
| H11 | Lanzables: caída y activación propia | aterrizar llama a Lanzables.aplicar sin audio de caída. aplicar dispara efectos y reacciones de los receptores; esos sonidos no cubren una caída en terreno vacío. | Un contacto por aterrizaje y material. Humo/baba/cebo necesitan identidad propia; no disparar un sonido por receptor afectado. | objetos/lanzable_3d.gd:58; nucleo/lanzables.gd:84 |
| H12 | Tronco puente: caída y asentamiento | caer anima la caída y _al_caer da paso y emite caido; no hay rotura, aire ni golpe de madera propios. | Montaje de 0,9 s orientativo. Separar desprenderse y asentarse según los hitos reales de animación. | objetos/tronco_puente_3d.gd:178; objetos/tronco_puente_3d.gd:222 |
| H13 | Puente de raíces: crecimiento | La secuencia crea losas y emite losa_lista/completo sin sonido propio; el logro o la cuerda que lo activa son eventos distintos. | Una voz que recorra el puente. Agrupar brotes para que diez losas no sumen diez voces. | objetos/puente_raices_3d.gd:223 |
| H14 | Receptor de pulso: rearme | La activación ya tiene anillo y Puzle3D._logro: no está muda. Al apagar y retirar la flag no hay señal propia. | Añadir solo el rearme/agotamiento, si requiere lectura durante un puzle temporal. Conservar activación actual. | objetos/receptor_pulso_3d.gd:122 |
| H15 | Colmena: desprenderse el panal | caer_panal cambia el estado, suelta botín y emite panal_cae. Arder sí avisa a Mundo3D y puede sonar por la tabla de reacciones; no se clasifica la colmena entera como muda. | Un desprendimiento seco al caer. Evitar zumbido permanente: ya se rechazó un ambiente con insectos. | objetos/colmena_3d.gd:166 |
| H16 | Nido: sacudida y caída de plumas | sacudir produce feedback visual y botín; no hay roce local del nido. El viento del hechizo y la recogida de la pluma son otros eventos. | Una sacudida corta solo cuando hay interacción, con la misma espera que el botín. | objetos/nido_3d.gd:93 |
| H17 | Mámoa: losa que tapa o se libera | _poner cambia tapada/destapada; la grieta también tiene visual. No hay foley propio de losa en estas transiciones. El peso colocado puede aportar su impacto aparte. | Fricción y un tope corto al cambiar de estado, no un ambiente continuo ni un grito para el mouro. | objetos/mamoa_3d.gd:209 |
| H18 | Respiradero: emisión y cierre de gas | El ciclo del respiradero emite nubes y señales sin foley de válvula/emisión propio. La nube puede reaccionar al fuego por otras vías; no se declara mudo el incendio. | Un soplo al abrir, fin al cerrar, bucle acotado solo mientras sale gas. Evitar sumar una voz por nube. | objetos/respiradero_3d.gd:402 |
| H19 | Atril: préstamo y devolución de página | prestar modifica repertorio/página y muestra rótulo; recoger restaura la foto. No hay confirmación sonora propia de estas operaciones. | Una hoja al recibir y un cierre más suave al devolver; no reproducir durante carga de estado ni cambio de nivel. | objetos/atril_prestamo_3d.gd:292; objetos/atril_prestamo_3d.gd:347 |
| H20 | Salida de nivel: confirmación de uso | usar solo emite usada(destino). Hay una transición de escena o resumen por fuera: falta una señal propia inmediata de aceptación, si se quiere lectura táctil. | Un toque breve al aceptar E, una sola vez. No sumar si el resumen de nivel ya confirma en ese instante. | objetos/salida_nivel_3d.gd:123 |

## Fuentes existentes y dirección de sonido

Se han usado 52 fuentes distintas de los packs ya instalados. No se han descargado ni sintetizado nuevos sonidos. Se recortan y combinan grabaciones, efectos diseñados y percusión del pack; una procedencia de pack no garantiza que el origen sea acústico. Los ejemplos de vidrio de H06 son una aproximación a fragmentos: no se ha localizado cerámica aislada adecuada en el material auditado.

- Kenney RPG Audio e Impact Sounds: tela, cuero, papel, cierres, madera, piedra y metal (CC0, según licencias locales).
- Leonardo Calvo, Magic Spell Full Pack: raíces, agua y efectos elementales (CC BY 4.0, según audio/LICENCIAS.md). El coste de usar más efectos mágicos diseñados es mantener algo de carácter artificial; se contrasta con foley en A/B.
- Sonniss GDC 2026: inventario de 347 WAV originales en la máquina. Se incorporan propuestas de Kalimba/Organic UI de CB Sounddesign, mecanismos y juego de mesa de Epic Stock Media, tela de InMotionAudio y armas/mosquetón de 344 Audio, entre otras. Sus derivados van a muestras_privadas/, excluida de Git con un .gitignore local.
- OpenGameArt: fuego y agua CC0; grava/hojas de kdd (procedencias en audio/LICENCIAS.md).

Todos los intervalos, tonos, ganancias, filtros, entradas de capas, duración, RMS, picos y huellas SHA-256 de originales y muestras constan en [propuestas.json](../output/revision_sfx_2026-12-06/propuestas.json). Las propuestas no reutilizan los audios de procedencia no identificada facilitados en vídeo en revisiones anteriores.

## Criterio y lectura de las láminas

- «Comparar timbre» está activo al abrir: igualación por RMS del recorte completo a −30 dBFS, limitada por pico a −6 dBFS. No es normalización LUFS ni una medida perceptual validada.
- Desactivarlo permite escuchar niveles nominales/propuestos. Actual: muestra seca, tono base y sin variación aleatoria; sin buses, distancia ni oclusión. Interfaz aplica −6 dB adicionales en el juego. Vagoneta incluye los −6 dB extra de su llamada. Pulso incluye ejemplos de nacimiento en tierra y llegada de rayo.
- Los extractos tienen fundidos de borde de 8/40 ms. Las formas de onda están escaladas por su propio pico; sirven para ver ataque y cola, no para comparar volumen.
- En eventos con varias fases, los tiempos del montaje son orientativos. Antes de integrar hay que engancharlos a hitos reales y revisar la versión espacial.
- Silencio significa retirar solo esa capa o no añadir señal propia. No silencia el entorno ni otros eventos. Para pájaros no se reintroduce el ambiente con insectos rechazado el 25/11; se propone retirar trinos y conservar los árboles existentes.
- Los bucles y fricciones de las propuestas son extractos de timbre. No se han construido ni aprobado costuras definitivas de loop; antes de integrar se necesita cruce y comprobación de continuidad.

## Coberturas que se conservan

El inventario antiguo del 13/11 ya no describe varios casos: hoy hay impactos por elemento, carga, vuelo, finales, salto/aterrizaje y recogidas aprobados. Las decisiones EB del elemental están cerradas; EB02 y EB14 son silencios elegidos. El receptor de pulso sí tiene anillo y logro en activación; H14 propone únicamente rearme. La colmena sí avisa la reacción de fuego; H15 trata solo caída del panal. Se evita clasificar como mudos estos usos cubiertos por otras capas.

Control de conservación: no se proponen cambios al latido de vida baja, pasos, rechazo sutil aprobado, voz de muerte, páginas, recogidas, escudos físicos ni al conjunto elemental aceptado. Tampoco se confunden x_mano_impacto, alto_impacto y abajo_impacto (sin llamadas literales actuales) con fallos de cobertura: los impactos por elemento los sustituyen en el flujo vigente. Los tonos de tiempo quedan en el inventario, sin proponer integración para el kit demo de seis elementos.

## Verificación y límites

- Inventario: 207 entradas (Sfx, Sfx3D y ambientes), 106 marcadas como validadas; 576 scripts de juego examinados para referencias y rutas.
- Selector real en Godot 4.7.2, sin ventana: 207 entradas, cero diferencias con la selección del inventario y cero recursos seleccionados ausentes. Evidencia: [seleccion_godot.json](../output/revision_sfx_2026-12-06/seleccion_godot.json) y recursos.log.
- Análisis de 238 archivos actuales: energía en banda 2–6 kHz, energía sobre 6 kHz, centroide y concentración de las diez bandas de mayor energía. Ventanas Hann de 2048 muestras, salto 1024, 44,1 kHz; ventanas por debajo de −30 dB de la energía máxima descartadas. Concentración tonal es una heurística, no identifica por sí sola el origen sintético ni mide molestia. [Métricas](../output/revision_sfx_2026-12-06/metricas.json).
- No se ha hecho escucha humana de las muestras ni recorrido jugable completo. «Estridente» se trata como candidato a validar por oído, apoyado por datos y uso del evento. Las mezclas espaciales, inteligibilidad del peligro y repetición se deben valorar después de elegir timbre.
- La propuesta es local. Los derivados de Sonniss no deben añadirse al repositorio como sonidos sueltos; se mantiene la práctica documentada en audio/LICENCIAS.md. Las láminas avisarán si se abren sin sus muestras.

## Archivos

Verificación de las láminas: 116 reproductores cargan sus WAV sin errores; 232 archivos de audio comprobados; guardado de decisiones, resumen de 44 casos, exportación JSON y cambio de nivel operativos; sin errores JavaScript ni desbordamiento a 320 px. PDF de 11 páginas con cuatro casos por página y 44 identificadores únicos. Fuentes originales cotejadas por SHA-256. Resultados en [validacion.json](../output/revision_sfx_2026-12-06/validacion.json). Las 11 páginas se han renderizado con Poppler y revisado visualmente como conjunto, además de ampliar las páginas de grimorio y trampas.

- docs/REVISION_SFX_Y_COBERTURA_2026-12-06.html: las 11 láminas, comparador de nivel, decisiones persistentes y exportación JSON.
- output/revision_sfx_2026-12-06/laminas/: versiones PNG de cada lámina y PDF conjunto.
- output/revision_sfx_2026-12-06/: scripts reproducibles, inventario, métricas, selección real y manifiesto. muestras/ y muestras_privadas/ contienen los extractos. No se han editado catálogos ni audios originales.
