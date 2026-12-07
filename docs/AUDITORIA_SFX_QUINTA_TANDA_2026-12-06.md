# Auditoría SFX · Quinta tanda · 6/12/2026

[Abrir las cuatro láminas de escucha](REVISION_SFX_QUINTA_TANDA_2026-12-06.html).

13 casos nuevos: cuatro eventos sin señal propia, cinco identidades por uso y cuatro timbres activos sin revisar. 39 muestras en dos modos de nivel (78 WAV), tres silencios intencionales. Las respuestas anteriores permanecen intactas. Sin cambios en código del juego, catálogos, escenas u originales; sin integración ni commit.

## Casos y evidencia

| Caso | Evento | Tipo | Qué hace hoy | Cuándo y límites | Código |
|---|---|---|---|---|---|
| P01 | Guardia mágica: levantar y retirar | Falta señal propia | subir y bajar crean o retiran la cúpula y registran el cambio, sin señal de apertura/cierre. No es el escudo de madera de un enemigo. | Montaje: abrir al inicio y retirar a 0,85 s; tiempos orientativos. Solo al cambiar realmente de estado, nunca cada frame. La rotura tiene su ficha P04. Sin hum permanente. | jugador/guardia.gd:346; jugador/guardia.gd:357 |
| P02 | Guardia: impacto bloqueado en la cúpula | Identidad por uso | La parada normal llama a escudo_golpe de Sfx: los dos impactos de madera aprobados para el escudo físico. golpe_bloqueado aporta visual y texto, sin otro audio. | Comparar solo el contacto en la guardia mágica de la jugadora. Mantener intactos el escudo de madera enemigo y su aprobación. Un contacto por golpe; no un bucle. | jugador/guardia.gd:453; presentacion/sensacion_3d.gd:579 |
| P03 | Guardia perfecta: confirmación propia | Identidad por uso | La guardia perfecta suma sello_ok y escudo_golpe de madera. No es una acción muda: comparte señales con dibujar un sello y con un escudo físico. | Una única confirmación de parada perfecta que sustituiría esas dos capas en este uso. Conservar sello correcto A y esquiva perfecta R02 A. La devolución de flecha ya tiene flecha_clava al llegar. | jugador/guardia.gd:461; jugador/guardia.gd:513 |
| P04 | Guardia rota: colapso de magia | Identidad por uso | romper reproduce escudo_roto y aturdido a la vez: rotura de madera más la señal genérica. La cúpula no tiene material de madera. | Montaje alternativo para colapsar SOLO esta guardia. No cambia madera_rotura del enemigo ni el aturdimiento por material de S21. Si se integra, decidir si sustituye ambas capas para no sumar un tercer remate. | jugador/guardia.gd:368; jugador/guardia.gd:380; jugador/guardia.gd:381 |
| P05 | Fin natural de la infusión de guardia | Falta señal propia | Al agotarse t_infusion se llama a _quitar_infusion("fin"): se retira el elemento y se actualiza el visual sin confirmación sonora propia. Infundir sí usa sello_ok. | Solo al caducar una infusión activa en juego. Silencio al morir, reiniciar, apagar o cambiar escena. No sustituir los finales de hechizo aprobados ni repetir el elemento cada frame. B permite dejarlo solo visual. | jugador/guardia.gd:274; jugador/guardia.gd:126 |
| P06 | Veneno en la jugadora: primer estado | Falta señal propia | envenenar y envenenar_pila actualizan duración, pilas y texto, sin un sonido propio de entrada al estado. El ataque, el impacto y el charco pueden sonar por otras rutas. | Solo transición de sin veneno a envenenada; no cada tick de daño de 0,5 s ni cada pila. No sustituye charco ni salida de flecha N11 B. Propuestas de estado, no una voz humana de dolor. | jugador/jugador_3d.gd:507; jugador/jugador_3d.gd:517 |
| P07 | Agua que elimina el veneno | Falta señal propia | lavar_veneno devuelve false si no había veneno; al limpiarlo borra pilas, muestra texto/HUD y registra el lavado. No tiene confirmación sonora propia. | Una vez cuando la limpieza devuelve true. No al entrar en agua estando sana ni por cada paso o tic. El río y el chapoteo siguen sus rutas. No reabre el llenado T02 A ni el ritual N12 A. | jugador/jugador_3d.gd:539 |
| P08 | Objetivo intermedio de una misión | Timbre sin revisar | MisionHud._on_objetivo llama a objetivo_cumplido. La llamada de misión completa es otra función y otro sonido. El primero sigue usando el jingle GameEntry del lote Sonniss. | Un objetivo, un toque más corto y discreto que completar la misión. Mantener R08 B para la misión completa y S14 A para pista. Agrupar si una acción cumple varios objetivos. | presentacion/ui/mision_hud.gd:64; presentacion/ui/mision_hud.gd:65 |
| P09 | Nivel completado: fanfarria y segunda capa | Timbre sin revisar | La fila nivel_completado de Logros3D combina logro_fanfarria y logro_acierto. Hay emisiones reales desde las escenas; no se trata de un nombre huérfano del catálogo. | Comparar el remate de nivel, no el clic inmediato de usar la salida H20. Las alternativas sustituyen el montaje completo; no reabren sala T01 B ni misión R08 B. Coordinar con transición/resumen para que no se acumulen tres jingles. | presentacion/logros_3d.gd:58; escenas/bosque_02_3d.gd:664 |
| P10 | Inicio de conversación: voz sintetizada | Timbre sin revisar | Varias escenas reproducen conversacion_voz al comenzar a hablar. Sus tres variantes son balbuceos de síntesis propia; la caja de diálogo no está completamente muda. | Solo el inicio de conversación existente. A conserva un contacto físico de bienvenida sin fingir una grabación humana; B deja texto/visual sin voz. No añadir sonido por letra ni sustituir voces de criaturas. | escenas/bosque_02_3d.gd:766; tools/gen_sonidos_ambiente.py:160 |
| P11 | Nuevo aviso: ataque que solo se esquiva | Identidad por uso | marcar_imparable añade una nota provisional golpe_sordo. Esa misma clave se usa en contactos ineficaces y resistencias, por lo que su significado no es exclusivo del nuevo símbolo. | Aviso al aparecer la amenaza no parable, no impacto ni confirmación de daño. Conservar los avisos de arma R03 y naturaleza/rayo R05; esta es una capa de regla defensiva. A/B se proponen como alternativas, sin tocar el código de avisos del otro chat. | enemigos/aviso_ataque_3d.gd:66; enemigos/aviso_ataque_3d.gd:533 |
| P12 | Nuevo aviso: se abre la ventana de esquiva | Identidad por uso | El borde del aviso se cierra, se vuelve blanco y reproduce provisionalmente ui_tick. Es el inicio de la ventana de esquiva, no el golpe ni la esquiva perfecta. | Un toque breve y uniforme al abrirse la ventana. No por frame, no por cada pieza del dibujo. Conservar la señal de esquiva perfecta R02 A después del acierto; A/B deben probarse en combate antes de ajustar nivel definitivo. | enemigos/aviso_ataque_3d.gd:65; enemigos/aviso_ataque_3d.gd:710 |
| P13 | Capa común de reacción grande | Timbre sin revisar | Sensacion3D.reaccion_grande solicita sn_reaccion_grande para rótulos como vapor, descarga, congelado o hundido. Es un refuerzo genérico distinto del impacto elemental y del acierto de debilidad R01. | A conserva una capa común más corta y filtrada. B elimina solo este refuerzo, con el coste de perder señal sonora propia en reacciones que no tengan otro contacto audible. Comprobar esas rutas al integrar; mantener texto, hitstop y cada impacto elemental elegido. | presentacion/sensacion_3d.gd:826; presentacion/sensacion_3d.gd:833; enemigos/combate_3d.gd:1673 |

## Descartes y decisiones conservadas

| Elemento | Resultado |
|---|---|
| Flecha devuelta por guardia perfecta | _vuelta_llega ya reproduce flecha_clava al llegar al tirador. No se cuenta como impacto mudo. |
| Impacto de flecha-trampa y bola de veneno | La flecha-trampa llama a flecha_clava al acabar; la bola tiene veneno_charco. No se añaden impactos duplicados. |
| Escudo físico del enemigo | Sus golpes y rotura de madera aprobados se conservan. P02–P04 revisan solo su reutilización en la cúpula de la jugadora. |
| Objetivos y nivel frente a misión/sala | P08 y P09 son claves activas distintas. R08 B y T01 B siguen elegidas; no se reabren. H20 era el uso inmediato de la salida, no la fanfarria posterior de nivel. |
| Conversación | Se corrige el alcance del descarte anterior: la caja no tiene voz propia, pero las escenas sí disparan tres balbuceos al iniciar conversación. P10 revisa esa ruta existente. |
| Avisos por familia | R03 B para arma y R05 por naturaleza/rayo siguen vigentes. P11/P12 corresponden a dos señales provisionales incorporadas hoy en el nuevo aviso de tinta. |

R06, R11, R16 y N13 siguen pendientes; N12 A conserva su timbre y el nivel muy suave pendiente de escoger. R09 sigue condicionado a animación. P07 no reabre el llenado T02 A. P02–P04 no alteran las aprobaciones de madera del enemigo ni el aturdimiento S21 por material. La última entrada del diario identifica SONIDO_AHORA y SONIDO_IMPARABLE como provisionales, a decidir en esta revisión SFX.

## Packs, método y límites

Se revisan originales ya instalados: Magic Spell Full Pack de Leonardo Calvo (CC BY 4.0), familias Holy, Dark, Acid y Wind; Kenney CC0; agua de OpenGameArt CC0; Kalimba y fuentes activas de Sonniss GDC 2026. Atribución y procedencia por pista, edición y SHA-256 en revision5/propuestas.json. Los nombres de familias no certifican un resultado auditivo: los candidatos requieren tu escucha. No se descarga audio nuevo.

Cada montaje conserva versión a nivel nominal/propuesto y versión igualada a RMS −30 dBFS con techo de pico −6 dBFS. El modo nominal no incluye buses (Interfaz resta otros 6 dB), oclusión o distancia. Los montajes actuales de parada perfecta, guardia rota y fin de nivel incluyen las capas que el código solicita simultáneamente. Se conservan las variantes actuales, con tono fijo de referencia; no se simula el azar del motor.

El barrido actualizado indexa 575 scripts y 207 entradas; 0 cambios de catálogo desde la primera tanda. El catálogo no se ha sobrescrito. Huellas del código y de siete registros de decisiones previas en revision5/auditoria_codigo.json. Una ruta sin audio propio puede compartir impacto, entorno o señal de un receptor; no equivale a silencio completo.

No hay escucha humana realizada por el agente ni recorrido jugable completo. P13 B puede perder legibilidad en reacciones sin otro contacto sonoro y se explica ese coste. Los cierres de infusión propuestos solo son para caducidad natural. Veneno y lavado se plantean como transiciones, nunca como tics repetidos.

Los derivados se guardan solo en revision5/muestras_privadas, excluida de Git. Se conserva la licencia Sonniss, que no permite distribuir los sonidos como muestras sueltas. La procedencia original de madera_rotura.wav permanece no identificada, según el registro existente.

## Verificación

Resultados automáticos en revision5/validacion.json: carga de ambos modos, inicio y avance de audio, voz única, silencios explícitos, cambio de nivel, persistencia, resumen/exportación y ancho de 320 px; fuentes/muestras por SHA-256 y decisiones previas intactas. Capturas de las cuatro láminas junto al registro. La comprobación de recursos Godot se conserva separada en revision5/seleccion_godot.json.

## Decisiones recibidas

Pablo cerró doce casos. P02 y P13 conservan actual; P10 pide una variante de la voz actual sin síntesis y continúa en revisión. [Registro completo](DECISIONES_QUINTA_REVISION_SFX_2026-12-06.md). La auditoría anterior se conserva como fotografía de la propuesta inicial.
