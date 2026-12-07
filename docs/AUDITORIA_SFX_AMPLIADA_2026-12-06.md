# Auditoría ampliada de SFX · 6/12/2026

[Abrir cuarta tanda: 14 casos, 4 láminas y 39 muestras](REVISION_SFX_CUARTA_TANDA_2026-12-06.html).

## Resultado

Ocho timbres activos aún no revisados, cuatro eventos sin señal propia y dos casos con audio cuya identidad conviene separar. Las selecciones de las tres tandas previas se conservan y no se vuelven a presentar como pendientes. No se ha integrado ningún cambio en el juego ni modificado originales.

El catálogo sigue igual que en la primera fotografía: 207 entradas y 0 cambios. Las decisiones son de revisión; siguen pendientes de integración. Por eso la columna «Actual» conserva la selección que ejecuta el código actual.

## Sonidos activos aún por revisar

| Caso | Evento | Evidencia | Cuándo y límites | Código |
|---|---|---|---|---|
| N01 | Encender un objeto: el instante de prender | La tabla de reacciones sigue eligiendo prender.wav, de síntesis propia. Las cargas y el crepitar persistente aceptados no sustituyen ese ataque inicial. | Probar solo el inicio de combustión genérico. Conservar los crepitares, las excepciones del elemental y las reacciones que ya usan un bucle propio. Agrupar encendidos simultáneos. | presentacion/reacciones_vfx_3d.gd:34; presentacion/reacciones_vfx_3d.gd:193 |
| N02 | Secado: decidir cuánto debe oírse | La reacción secado usa un soplo de síntesis propia. Se puede acumular con el hechizo que seca varios objetos; no es la señal de apagar fuego. | A usa un siseo grabado corto, solo en una transición relevante. B retira únicamente el sonido de secado, conservando el visual y el hechizo. No emitir una voz por casilla al secarse pasivamente. | presentacion/reacciones_vfx_3d.gd:39 |
| N03 | Deshielo: cambio a agua | La reacción derretido aún solicita derretido.wav, una mezcla de goteo/crujido sintetizados. No es el impacto ni el final del hechizo de hielo ya elegidos. | Un sonido al perder el estado congelado, acotado al evento. No sustituir hielo_impacto, hielo_fin o la rotura aprobada. Evitar voces por cada celda que se funda. | presentacion/reacciones_vfx_3d.gd:41 |
| N04 | Mecha del barril: ruido agudo repetible | El barril sí tiene sonido: pide mecha. Su generador usa ruido pasado por un filtro de paso alto a 2200 Hz y crepitaciones; candidato por brillo y repetición, pendiente de escucha. | Mantener la función de aviso y la explosión aprobada. El sonido debe detenerse al apagarse la mecha o explotar; no repetir el inicio cada frame ni convertirlo en ambiente permanente. | objetos/barril_3d.gd:294; audio/gen_sfx_puzles.py:101 |
| N05 | Trazo en el libro verde actual | LibroRojo llama a trazo tanto al empezar la escritura automática como al soltar un trazo manual. Ese trazo sigue siendo síntesis; no es el sello correcto A ni las páginas aprobadas. | Propuestas de textura de pluma. Si se elige sonido durante el gesto, ligarlo a arrastre/velocidad; no arrancar un bucle después de soltar ni sumar un roce final encima. Conservar confirmación y páginas. | presentacion/ui/libro_rojo.gd:1016; presentacion/ui/libro_rojo.gd:1018 |
| N06 | Arranque del bloque empujable | El bloque ya usa arrastre de piedra aprobado y clavar al detenerse. Al empezar también toca rodar.wav, una capa sintetizada distinta que aún no se revisó. | A retira solo rodar y conserva el arrastre aprobado. B añade un inicio muy breve de piedra. No cambiar el loop de arrastre ni los sonidos de la vagoneta o de roca-trampa elegidos. | objetos/bloque_empujable_3d.gd:363; objetos/bloque_empujable_3d.gd:361 |
| N13 | Braseros de la linde: paso intermedio | Logros3D sustituye la pista general por brasero_linde_paso si el nodo es cont_linde. Es una campana sintetizada específica, distinta de logro_pista A que ya elegiste. | Solo el progreso parcial de este puzle, no todos los logros ni cada encendido. Debe quedar por debajo de la resolución. La campana R16 sigue pendiente de uso y no se da por aceptada aquí. | presentacion/logros_3d.gd:127 |
| N14 | Braseros de la linde: resolución local | El mismo cont_linde sustituye también el puzle_resuelto general por brasero_linde_resuelto, otro remate sintetizado. La selección general de puzle y el remate de sala elegidos no cubren automáticamente esta excepción. | Resolver una vez, separado del paso intermedio. Conservar puzle_resuelto aprobado para los demás casos. No sumar esta señal, sala limpia y misión en el mismo instante. | presentacion/logros_3d.gd:129 |

Mecha tiene un paso alto a 2200 Hz en su generador. Secado, deshielo, prender y trazo siguen en sus generadores propios. El carácter sintético y la concentración de agudos son criterios para proponer escucha, no una prueba automática de molestia. Las campanas de la linde se eligen por una excepción local de cont_linde; no están cubiertas por el logro general ni por la resolución de sala ya aceptados.

## Huecos e identidades distintas

| Caso | Tipo | Evento | Evidencia | Regla y cobertura ya existente | Código |
|---|---|---|---|---|---|
| N07 | Falta señal propia | Coger y apoyar un objeto del escenario | CargarObjeto3D tiene agarre y apoyo animados y emite cogido/soltado. No reproduce audio en esos hitos; los golpes y roturas de un lanzamiento sí tienen otras rutas. | Esto es levantar/dejar objetos físicos, no recoger botín en la mochila ni registrar bolsas de H11/R15. Montaje ilustrativo: agarre y apoyo separados 0,7 s. A y B pueden coexistir por material; sincronizar con manos/contacto. Los cogibles actuales son caja, jarrón y barril pequeño; la piedra solo tiene una fila de reserva. B es un apoyo rígido aproximado para jarrón, no una grabación identificada de cerámica. | jugador/cargar_objeto_3d.gd:702; jugador/cargar_objeto_3d.gd:729; jugador/cargar_objeto_3d.gd:622; objetos/rompible_3d.gd:220; objetos/barril_3d.gd:418 |
| N08 | Identidad por contacto | Golpe F al aire: hoy suena a impacto | Se descartó la sospecha de silencio: GolpeCuerpo.impactar SIEMPRE reproduce clavar, incluso sin tocar nada. Solo el daño adicional depende de acertar. La duda es el timbre de un fallo, no falta de audio. | Comparar aire/ropa solo para el golpe sin blanco o durante el barrido. Conservar impactos físicos al conectar; no añadir otro daño. No confundir este gesto de la jugadora con el aviso de arma de enemigos aceptado en R03. | jugador/golpe_cuerpo.gd:130; jugador/jugador_3d.gd:2015 |
| N09 | Falta señal propia | Puente de losas: subir y asentarse | PuenteReactivo3D mueve losas, dibuja salpicadura/polvo y emite losa_lista. Los consumidores revisados vuelven la celda andable; la salpicadura de Vfx3D es visual y no reproduce audio. | Es puente de PIEDRA, distinto del puente de raíces y del tronco al agua ya elegidos. Una voz que acompaña el avance y un asentamiento final; agrupar losas para no sumar una voz por pieza. Sin sonido al cargar tendido_ya. | objetos/puente_reactivo_3d.gd:105; objetos/puente_reactivo_3d.gd:89; escenas/puzle.gd:3806; presentacion/vfx_3d.gd:1815 |
| N10 | Falta señal propia | Objeto flotante al entrar en el agua | Flotador3D produce onda/estela y ráfaga visual al entrar al agua, sin audio propio. No es solo un prototipo: CuevaTerrafinaLuz crea estos flotadores. El río de fondo no señala el contacto. | Una salpicadura en el paso de seco a mojado, ligada a velocidad/tamaño; no al balanceo ni en cada estela. No reemplazar el chapoteo aprobado de la jugadora ni el atraque de balsa. | objetos/flotador_3d.gd:186; escenas/cueva_terrafina_luz.gd:223 |
| N11 | Falta señal propia | Flecha de veneno: salida del bastón | El chamán reproduce veneno_bola en la bola de área. La ruta _soltar_flecha_veneno crea el proyectil y emite la señal, sin sonido propio de salida; el círculo de aviso sí puede sonar. | Solo salida, no repetir la anticipación de magia elegida ni el impacto/daño al llegar. Es un proyectil mágico líquido: no cierra la referencia pendiente de salida de arco físico R06. | enemigos/chaman_3d.gd:539; enemigos/chaman_3d.gd:526 |
| N12 | Identidad por resultado | Ritual de curación: distinguirlo del escudo | La activación del ritual usa la misma escudo_golpe tanto al escudar como al curar. La rama de curar sube vida y muestra +n sin distinguir el resultado por sonido. No es un ritual completamente mudo. | Se conserva la elección de barrera del chamán de S06. Aquí se propone una clave propia para CURAR, una vez al activar o al primer aliado curado, nunca por frame ni una voz por cada aliado de la onda. No es aviso de naturaleza/rayo R05. | enemigos/chaman_3d.gd:372; enemigos/chaman_3d.gd:395; enemigos/chaman_3d.gd:406 |

N08 corrige una sospecha descartada durante el examen: GolpeCuerpo sí reproduce clavar aunque falle. No se informa como hueco; se compara un timbre de aire para un golpe sin contacto. N12 tampoco es un silencio: curar y escudar comparten la misma activación. La elección de barrera S06 se conserva; el nuevo uso es confirmar curación.

Los cuatro huecos concretos son N07 (agarrar/apoyar), N09 (puente de losas), N10 (entrada al agua de flotadores) y N11 (salida de flecha de veneno). «Falta señal propia» no afirma que el entorno o el receptor estén mudos. Se revisaron llamadas, señales/consumidores, callbacks y VFX asociados. No hay un recorrido jugable completo de cada situación.

## Descartes y cobertura indirecta

| Elemento | Resultado |
|---|---|
| Aguja de vagoneta | Ya usa boton_clic al cambiar (objetos/aguja_3d.gd). La antigua llamada inexistente a boton se corrigió el 30/11; no se presenta de nuevo como muda. |
| Mineral y veta | MineralPulso delega la recogida a AvisoObjeto; sumar aquí recoger duplicaría una señal ya elegida. |
| Cristal emisor de pulso | Pulso3D.emitir aporta su audio aunque CristalPulso3D no llame directamente a Sfx. No se clasifica como mudo. |
| Trampa de dragón | El aviso ya solicita fuego_carga al entrar en AVISO. No se declara muda toda la trampa ni se repite la carga de fuego aprobada. |
| Reactores de condensación y baba | Sin señal propia, pero su uso localizado está en laboratorios/elementos_integrados/taller.gd. Se separa como prototipo; no se cuenta como hueco de las escenas jugables auditadas. |
| Diálogos | La caja no emite voz/clic por sí misma. Sin una regla de avance y ritmo acordada, se deja como decisión de diseño; no se inventa un sonido por letra. |
| Tiempo y fases antiguas | No se cuentan claves sin llamador actual como nuevas faltas de cobertura del kit demo. El inventario antiguo no sustituye al código actual. |
| Casos ya elegidos | No se repiten balsa, tinaja, cuerda, molino, puente de raíces, tronco, sonido de debilidad, esquiva, sala, misión, tinta, cofre ni los silencios del elemental. Sus decisiones permanecen intactas. |

Los callbacks de los cogibles actuales (caja/jarrón en Rompible3D y barril pequeño) se comprobaron: al coger/soltar actualizan colisión, ocupación y postura sin audio de agarre/apoyo. La piedra de CargarObjeto3D.COGIBLES es una reserva; no se presenta como un nuevo objeto suelto del juego. La B de N07 usa una resonancia de recipiente rígido como aproximación; no se atribuye una grabación de cerámica real.

## Recursos y trazabilidad

- 576 scripts de juego indexados. Los scripts de prueba y referencias externas de output no se cuentan.
- Selector real de Godot 4.7.2: 207 entradas, todas con recursos importados disponibles. Selección cotejada con catalogo_actual.json; evidencia en revision4/seleccion_godot.json y recursos.log.
- auditoria_codigo.json conserva el catálogo comparado, huellas de código y huellas de decisiones previas; el inventario de las primeras tandas no se sobrescribe. «Sin llamada directa» no se traduce automáticamente en ausencia de sonido.
- 39 muestras en dos modos (78 WAV): timbre a RMS −30 dBFS con pico máximo −6 dBFS y nivel nominal/propuesto. Dos variantes son silencio intencional. Los montajes tienen hitos orientativos y los bucles son extractos de timbre, pendientes de costura si se integran.
- Procedencias existentes: Kenney CC0, OpenGameArt CC0, pluma de Freesound, Magic Spell Full Pack de Leonardo Calvo y Sonniss GDC 2026, según audio/LICENCIAS.md. Todos los nuevos derivados quedan en revision4/muestras_privadas, excluida de Git. No se descarga audio nuevo.
- Archivo de datos: output/revision_sfx_2026-12-06/revision4/propuestas.json, con fuentes, recortes, ganancias, tonos, filtros, RMS/picos y SHA-256. No hay escucha humana realizada por el agente; las propuestas requieren tu valoración por oído y posterior mezcla espacial.

## Pendientes anteriores

R06, R11 y R16 se conservan separados: salida de arco físico, empuje por material y campana. R09 mantiene su condición de animación, y R03 B su alcance de aviso de golpe de arma. La salida de flecha de veneno no cierra el arco físico; los toques de la linde no cierran automáticamente la campana. No se abre otra elección sobre T01 B, T02 A o T03 C.

## Verificación de las láminas

39 reproductores (dos de silencio intencional), 78 WAV en los dos modos de nivel, reproducción iniciada y reloj de audio avanzando, una sola muestra a la vez, opción de silencio explícita, persistencia, resumen de 14 casos, exportación JSON y 320 px sin errores. Se cotejan fuentes y muestras por SHA-256, líneas de evidencia vigentes y decisiones previas sin cambios. Capturadas y revisadas las láminas de reacciones y chamán. Evidencia: output/revision_sfx_2026-12-06/revision4/validacion.json. Sin escucha humana ni recorrido completo del juego.

## Decisiones recibidas después de la auditoría

La cuarta tanda ya tiene 14 respuestas. N02/N05/N06/N08 conservan actual; N13 continúa pendiente; N12 A queda elegido con un nivel mucho más suave por ajustar. [Registro completo](DECISIONES_CUARTA_REVISION_SFX_2026-12-06.md). La auditoría anterior se conserva como fotografía del estado previo a esta escucha.
