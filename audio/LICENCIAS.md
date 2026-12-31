# De dónde sale cada sonido

## Libro de hechizos: borrar un glifo y escribir la runa (29/12/2026)

Pendientes de validación auditiva (hechos en una sesión en la nube, sin oírlos).

- `borrar_0..2.wav` (`Sfx.CATALOGO.borrar`, el raspador al quitar un glifo de su hueco): derivados de `fs_pluma_pergamino.mp3` (brktkrgll, Freesound 856167, CC0; crédito más abajo). Dos granos de 130 y 100 ms invertidos, remuestreo ×0,8, paso bajo de 24 dB/octava a 2 kHz y paso alto a 180 Hz, picos redondeados. Generador: `audio/gen_sfx_borrar.py`.
- `Sfx.CATALOGO.pluma_escribe` no añade archivos: reutiliza `fs_conjuro_escritura_0..2.wav` (recortes de la misma pluma, crédito más abajo) a −17 dB.

## Reemplazos de lo estridente y lo sintético (22/12/2026)

Montajes de recortes grabados, sin síntesis: `audio/gen_sfx_reemplazos_2026_12_22.py` (ahí está cada fuente, tono y filtro).

- `kenney_reaccion_tono_0`, `kenney_aturdido_0`, `kenney_dano_0..3`, `kenney_golpe_sordo_0..2`, `kenney_compuerta_madera_0`, `kenney_reja_hierro_0`: Kenney, CC0. En git.
- `lc_empujado_0..2` y `lc_arco_0` (con un golpe de Kenney), `lc_pira_0`, `lc_secado_0`: Leonardo Calvo, CC BY 4.0. En git; el autor ya está en los créditos.
- `sn_reaccion_tono_0`, `sn_aturdido_1`, `sn_tinta_sube_0`, `sn_brasero_linde_paso_0` (CB Sounddesign, kalimba), `sn_amb_pajaros_0..1` y `sn_conversacion_voz_0` (344 Audio), `sn_aviso_ataque_0` (InMotionAudio, con aire de Calvo): Sonniss GDC 2026. Fuera de git; sin ellos suena un respaldo (de Kenney en los dos primeros; en el resto, el sintetizado de antes). En otra máquina: ejecutar el script y copiar los `sn_*` a `audio/`.

## Murmullos del portón de la Fraga (22/12/2026)

`arte/porton_fraga/peaje.wav`, `saco.wav`, `mano.wav`, `rima.wav` y `puesto.wav`: síntesis propia, sin muestras ni voces. Los generó Codex con numpy; el guion está fuera del repo (`Documents/Codex/2026-12-21/r/work/susurro.py`). Sustituyen a unas voces provisionales de Windows que no llegaron a entrar en git. Falta que Pablo los escuche.

## Resolución de sala y puzle (22/12/2026)

`resolucion_sala.ogg`, `resolucion_puzle.ogg` y `nota_caida_0..4.ogg`: melodía y síntesis propias (`audio/gen_sfx_resolucion.py`), sin muestras. Elegidas por Pablo entre tres familias.

## Prototipo de avisos naturales (1/12/2026)

Pendientes de validación auditiva en partida. `sn_aviso_goblin_respiro.wav`: recorte de `CREAHmn_Violent Humanoid Creature Exhale Short 4_SNDBTS_VB-SE.wav`, SoundBits Vox Bestiae, lote Sonniss GDC 2026. `sn_aviso_limo_compresion.wav`: `OBJTape_VelcroSqueeze01_InMotionAudio_Velcro.wav`, InMotionAudio, y textura invertida de `sn_limo_golpe_0.ogg` (Epic Stock Media, mismo lote). Ambos conservan la exclusión de publicación como recursos sueltos. `aviso_golem_roce.wav`: derivado del arrastre de piedra CC0 de kdd ya documentado. `aviso_natural_respaldo.wav`: copia del aviso sintetizado propio con −13 dB. Recortes, ajustes y mediciones en `output/prueba_avisos_naturales_2026-12-01/preparar.py` y `propuestas.json`.

## Elemental del bosque: decisiones EB (1/12/2026)

Cierre de la revisión: `elemental_aviso.wav` copia EB05 C (recorte de `madera_rotura.wav`, referencia de Pablo); `elemental_aturdido.wav` copia EB15 B (`burbuja_rotura_sutil.wav`, síntesis propia). EB18 B se separa en `lc_elemental_presentacion_raices.wav` (raíces de Leonardo Calvo, CC BY 4.0) y `elemental_presentacion_peso.wav` (dos apoyos de Kenney, CC0) para acompañar cierre y aparición. Se conservan niveles y tonos de la escucha; fuentes, pistas y posiciones en `output/elemental_sfx_cierre_2026-12-01/integrados.json`.

Derivados de las muestras de `output/revision_sfx_elemental_2026-12-01/`; fuentes, mezclas y niveles originales en su `propuestas.json`, y ajustes finales en `output/elemental_sfx_integracion_2026-12-01/integrados.json`. Conservan las licencias y procedencias de sus fuentes:

- `elemental_paso.wav`: Kenney y el golpe de madera ya preparado para el escudo; mezcla A de EB01 con +3 dB y tono relativo ×0,85.
- `sn_elemental_conjuro.wav` y `sn_elemental_furia.wav`: derivados de Sonniss (`sn_arco_carga_0.ogg` y `sn_jefe_rugido_0.ogg`); mantienen la exclusión de publicación como recursos sueltos.
- `lc_elemental_enredadera_brote.wav` y `lc_elemental_crecer.wav`: raíces de Leonardo Calvo (CC BY 4.0); crecimiento incorpora también `creak.ogg` de Kenney (CC0).
- `elemental_enredadera_fin.wav`: recorte aprobado de la referencia de madera de Pablo; conserva la procedencia original documentada para `madera_rotura.wav`.
- `elemental_beber_loop.wav`: referencia de agua de Pablo, 12 dB por debajo de EB12 B y cruce de 180 ms; no se atribuye una licencia distinta a la de la referencia.

## Agua fluyendo: referencia enlazada (29/11/2026)

`agua_flujo_referencia_loop.wav`: audio del vídeo facilitado por Pablo `20261129-1850-15.5238052.mp4`, seleccionado para sustituir el ambiente de agua que fluye. Autor y licencia originales no identificados; no se atribuye CC0. Extracción mono PCM 16 bits a 44,1 kHz, intervalo 0,25–2,80 s, cruce circular de 300 ms con compensación de correlación; duración final 2,25 s. Ganancia −17,942391 dB para igualar el RMS registrado del archivo anterior (−37,132650 dBFS), sin cambiar el tono ni la atenuación de juego. Se importa sin compresión con pérdida (`compress/mode=0`) para conservar la costura.

Generadores: `output/agua_flujo_2026-11-29/extraer.py` y `preparar_bucle.py`. Procedencia, tiempos, medidas y huella en `bucle.json`. El ambiente `Sfx3D.AMBIENTES.agua` utiliza el nuevo archivo; agua cayendo y hechizos conservan sus sonidos. `agua_flujo_escucha.wav`, en output, está amplificado solo para inspección y no se usa en el juego.

## Finales 71–76 aprobados (26/11/2026)

- `fuego_fin.wav`: recorte del fuego de AntumDeluge, OpenGameArt, CC0. `agua_fin.wav` y `viento_fin.wav`: derivados de las texturas de síntesis propia elegidas.
- `sn_hielo_fin.wav`: opción B aceptada, recorte de 0–0,40 s de `sn_hielo_carga_fisuras.wav`, procedente de Alexander Kopeikin, Sonniss GDC 2026. Conserva esa licencia y exclusión `audio/sn_*`; no se integra la opción A.
- `oga_rayo_fin.wav`: recorte de los chasquidos de faxcorp, OpenGameArt, CC0. `tierra_fin.wav`: recorte de 0,05–0,75 s de `derrumbe_piedra_muerte.wav`, referencia facilitada por Pablo, autor/licencia originales no identificados.
- Las seis copias conservan exactamente la edición y el nivel aceptados: −22/−23/−19/−25/−28/−22 dB, tono fijo. Fuentes, recortes, fundidos y huellas en `output/sfx_tanda13_validacion_2026-11-26/propuestas.json`; generación y copia con `preparar.py` y `aprobar.cjs`.
- Se reproducen una vez al terminar la última manifestación activa de cada elemento/linaje. Retirar un dueño sin final o cerrar la escena no reproduce ese cierre; no se usan para cancelación de carga ni como impacto de flecha.

## Persistencia: reutiliza carga sostenida (26/11/2026)

Por indicación de Pablo, la persistencia usa directamente `fuego_carga_bucle`, `agua_carga_bucle`, `hielo_carga_bucle`, `rayo_carga_bucle`, `viento_carga_bucle` y `tierra_carga_bucle`, con los mismos archivos, niveles y tono fijo. No se crean ni procesan nuevos audios; conservan sus licencias y exclusiones ya documentadas. `SonidoPersistencia3D` agrupa por linaje/elemento las manifestaciones activas para no duplicar un mismo bucle entre campo, barrera y materia de un hechizo.

## Vuelo de flechas 65–70 aprobado (26/11/2026)

- `fuego_vuelo.wav`: derivado de la grabación de fuego de AntumDeluge (OpenGameArt, CC0), recorte 1–2,3 s con cruce circular de 120 ms. `agua_vuelo.wav`, `viento_vuelo.wav` y `tierra_vuelo.wav`: derivados de los bucles propios de carga elegidos.
- `sn_hielo_vuelo.wav`: derivado del bucle de fisuras de Alexander Kopeikin, Sonniss GDC 2026. Conserva licencia Sonniss y exclusión `audio/sn_*`; respaldo sintetizado disponible sin ese lote.
- `oga_rayo_vuelo.wav`: derivado del bucle de chasquidos de faxcorp, Electricity Game Sound Pack, OpenGameArt, CC0.
- Los seis usan el filtro circular suave de 2.600 Hz de las propuestas, sin normalizar ni amplificar. Son copias exactas de los audios aceptados. Niveles de catálogo por elemento: fuego −22, agua −23, hielo −25, rayo −25, viento −28 y tierra −24 dB, tono fijo ×1,0.
- Generación/copia: `output/sfx_tanda12_validacion_2026-11-26/preparar.py` y `aprobar.cjs`. Fuente, edición y huellas registradas en `propuestas.json`. Cada reproductor espacial es hijo de su proyectil; los sonidos de carga, salida e impacto son entradas separadas.

## Salida de flechas: variantes 1 aprobadas, casos 59–64 (26/11/2026)

Las entradas `fuego_flecha`, `agua_flecha`, `hielo_flecha`, `rayo_flecha`, `viento_flecha` y `tierra_flecha` seleccionan respectivamente `lc_fuego_0.ogg`, `lc_agua_0.ogg`, `lc_hielo_flecha_0.ogg`, `lc_rayo_0.ogg`, `lc_viento_0.ogg` y `lc_tierra_0.ogg`. Son las primeras variantes escuchadas, aprobadas por Pablo únicamente para la salida de la flecha que viaja. Conservan archivos, niveles y licencia de las fuentes del pack documentadas abajo; no se crean copias ni se añaden audios excluidos al repositorio. Las otras formas no quedan aprobadas por esta elección.

## Bucles de carga sostenida 54–58 aprobados (26/11/2026)

- `agua_carga_bucle.wav`, `viento_carga_bucle.wav` y `tierra_carga_bucle.wav`: derivados de las cargas de síntesis propia elegidas, conservando el tono de agua grave. Recorte de silencios y cruce circular de hasta 120 ms, sin normalizar. Niveles −13/−22/−12 dB respectivamente.
- `sn_hielo_carga_bucle.wav`: derivado del recorte de fisuras A de Alexander Kopeikin, Sonniss GDC 2026, elegido para la carga de hielo. Mantiene esa licencia y exclusión `audio/sn_*` del repositorio; respaldo sintetizado disponible sin Sonniss. Nivel −15 dB.
- `oga_rayo_carga_bucle.wav`: derivado de los chasquidos A, `snaploop.wav` de faxcorp, Electricity Game Sound Pack, OpenGameArt, CC0; conserva su procedencia. Nivel −13 dB.
- Generación y copia: `output/sfx_tanda10_validacion_2026-11-26/preparar.py` y `aprobar.cjs`. Fuente, recortes, cruce, niveles y huellas de las copias exactas en `propuestas.json`. Los cinco bucles se reproducen a tono fijo ×1,0; no se les aplica la subida de tono del zumbido genérico.

## Cargas de hielo y rayo: opciones A aprobadas (26/11/2026)

- `sn_hielo_carga_fisuras.wav`: copia exacta de hielo A, intervalo 0,30–1,20 s de `ice, surface cracking, fissure, fast, hard-003.wav`, Alexander Kopeikin — 100 kHz Designed Ice, Sonniss GDC 2026. Fundidos 15/90 ms, ganancia −13,283896 dB. Conserva licencia Sonniss y exclusión `audio/sn_*` del repositorio; respaldo sin Sonniss en el catálogo.
- `oga_rayo_carga_chasquidos.wav`: copia exacta de rayo A, intervalo 0–0,70 s de `oga_descarga_chasquidos.wav`, procedente de `snaploop.wav` de faxcorp, Electricity Game Sound Pack, OpenGameArt, CC0 (fuente y enlace en la tabla original). Fundidos 15/90 ms, ganancia +0,120843 dB. Sustituye el sonido previo de carga, sin prioridad de otro archivo.
- Generación y copias: `output/sfx_tanda9_validacion_2026-11-26/preparar.py` y `aprobar_a.cjs`. Huellas y decisiones en `aprobacion.json`. Las muestras elegidas no se reprocesan al integrarlas. Son inicios de carga; los bucles sostenidos se preparan por separado.

## Carga de agua más grave (26/11/2026)

`agua_carga_grave.wav`: derivado del sintetizado propio `agua_carga.wav` mediante remuestreo a velocidad ×0,92 (aproximadamente −1,44 semitonos), sin normalizar ni modificar nivel; duración ligeramente mayor. Generador: `output/sfx_tanda9_validacion_2026-11-26/preparar.py`. No incorpora grabaciones externas. Seleccionado en `Sfx.agua_carga`, conservando −9 dB.

## Magia: destinos aprobados para impacto y carga (26/11/2026)

- `fuego_carga_crepitar.wav`: copia exacta de la propuesta fuego A, recorte de 1–2 s de `oga_fuego_crepita_loop.wav` (AntumDeluge, Fire Crackling, OpenGameArt, CC0). Fundidos 40/160 ms y nivel del recorte documentados en `output/sfx_tanda8_validacion_2026-11-26/propuestas.json`. Para fuego ardiendo y carga sostenida se usa la grabación de origen `oga_fuego_crepita_loop.wav`, que ya está preparada como bucle; no se repite el recorte con fundidos. El ambiente 3D de fuego ya utilizaba esa fuente.
- `sn_viento_impacto_a.wav`: copia exacta de viento A, segundos 4–5 de `WINDDsgn_EXT, Eye Of The Storm_344 Audio_Extreme Winds Vol 1.wav`, 344 Audio, Sonniss GDC 2026. Fundidos 40/160 ms, ajuste −1,423951 dB, RMS −24 dBFS. Misma licencia Sonniss y exclusión `audio/sn_*` documentadas abajo. Regeneración con `output/sfx_tanda8_validacion_2026-11-26/preparar_propuestas.py` y copia de `viento_a.wav` a este destino.
- Las pistas existentes `lc_agua_1.ogg`, `lc_hielo_2.ogg`, `lc_rayo_0.ogg` y `lc_tierra_0.ogg` se asignan respectivamente a impactos de agua, hielo, rayo y tierra; conservan su procedencia del pack indicada en la tabla original. No se atribuyen a carga por esta aprobación.

## Pantalla de muerte: opción B aprobada (25/11/2026)

`sn_muerte_sobria.wav`: copia exacta de `muerte_b.wav`, propuesta B aceptada por Pablo. Fuente: `Transition Braam Slow Dark Creepy.wav`, Cinematic Sound Design — Ultra Transitions & Impacts, lote Sonniss GDC 2026. Inicio 0,200045 s, duración 1,40 s, fundidos 8/220 ms, ajuste +2,869017 dB (RMS −22 dBFS, pico −8,13621 dBFS). Mantiene la licencia Sonniss documentada abajo y la exclusión `audio/sn_*` del repositorio. Generación local: `output/sfx_tanda7_validacion_2026-11-25/preparar_muerte.py`, después copia de `muerte_b.wav` a este destino. `Sfx.muerte` conserva −8 dB y sin variación de tono; usa el bus Interfaz. Sustituye la pista cómica anterior; mantiene el respaldo sin Sonniss.

## Escudo de madera y burbuja aprobados (25/11/2026)

`madera_rotura.wav`: copia exacta de 26A (`madera_nueva_a.wav`), aprobado por Pablo para corte de madera o madera cayendo. Procede del vídeo facilitado `20261125-1603-17.2680289.mp4`, intervalo 0,68–1,56 s, fundidos 3/25 ms y reducción de ganancia de 3 dB. Autor y licencia originales no identificados; no se atribuye CC0. Extracción y recorte: `extraer_madera_nueva.py` y `revision_4.py` en `output/sfx_tanda5_validacion_2026-11-25/`. Seleccionado en `Sfx.escudo_roto`; burbuja conserva su señal separada.

Revisión posterior: `sn_goblin_muere_corto_0.wav`, `sn_goblin_muere_corto_1.wav` y `sn_goblin_muere_corto_2.wav` sustituyen a las variantes largas en el catálogo. Conservan su primera mitad exacta y añaden solo un fundido final de 8 ms, sin normalizar. Se generan con `output/sfx_tanda5_validacion_2026-11-25/revision_4.py` después de la extracción y montajes anteriores; comparten procedencia y licencia Sonniss y la exclusión `audio/sn_*` del repositorio.

Muerte del goblin: `sn_goblin_muere_1.wav` y `sn_goblin_muere_2.wav` son los montajes B/C aprobados de `sn_goblin_muere_0.ogg` (grabación Flutter Death de Epic Stock Media, lote Sonniss GDC 2026, tabla más abajo). Comparten su licencia y exclusión `audio/sn_*` del repositorio. Regeneración local: extraer_goblin.gd → revision_2.py → revision_3.py, en `output/sfx_tanda5_validacion_2026-11-25/`. El último script copia B/C a audio; nivel de catálogo −18 dB.

- `escudo_madera_golpe_0.wav` y `escudo_madera_golpe_1.wav`: recortes con fundidos y ajuste de nivel de `impactWood_medium_000.ogg` y `impactWood_heavy_000.ogg`, Kenney Impact Sounds, CC0. Fuentes en `audio/fuentes/kenney_impact-sounds/Audio/`.
- `burbuja_rotura_sutil.wav`: estallido de aire de síntesis propia (ruido filtrado y envolvente de 250 ms). Generador: `output/sfx_tanda5_validacion_2026-11-25/generar_escudo.py`, opción B aprobada. Separado de la rotura de madera pendiente de validar.

## Sintetizados — `tools/gen_sfx.py`

Todo lo elemental y lo mágico. Se generan con código, igual que los
sprites de `gen_fx.py`, y por el mismo motivo: **no existe una grabación
de "hielo cristalizando" ni de "el tiempo yendo hacia atrás"**, así que
da igual buscarla. Además salen de la misma familia — el crepitar de una
bola de fuego y el de un árbol ardiendo son el mismo generador— y
cambiar cómo suena el hielo es tocar un número y relanzar.

```
elem_fuego  elem_agua  elem_hielo  elem_rayo
elem_viento elem_tierra elem_tiempo
prender  congelar  chispa  derrumbe  rodar  arco  pira
dano  muerte
trazo  sello_ok  sello_no
```

`trazo`, `sello_ok` y `sello_no` están aquí a propósito aunque haya
packs de interfaz: el trazo es tiza (ningún pack la trae) y los dos
avisos son **música**, no foley — dos notas que suben y una que baja,
para que se lean como "sí" y "no" sin explicárselo a nadie.

## Grabados — Kenney, CC0 (dominio público)

El foley. Aquí la síntesis pierde siempre: el oído conoce estos sonidos
de memoria y detecta el fraude al instante. Seis pisadas reales distintas
valen más que cualquier algoritmo.

| archivo del juego | origen |
|---|---|
| `paso_0..5.ogg` | RPG Audio · `footstep00..05` |
| `puerta_abre_0..1.ogg` | RPG Audio · `doorOpen_1`, `doorOpen_2` |
| `puerta_cierra_0..1.ogg` | RPG Audio · `doorClose_1`, `doorClose_3` |
| `libro_abre.ogg` | RPG Audio · `bookOpen` |
| `libro_cierra.ogg` | RPG Audio · `bookClose` |
| `pagina_0..2.ogg` | RPG Audio · `bookFlip1..3` |
| `clavar.ogg` | RPG Audio · `chop` |
| `creak.ogg` | RPG Audio · `creak1` |

Paquetes: **Kenney RPG Audio** y **Kenney UI Audio**, ambos CC0 — uso
libre, también comercial, sin atribución obligatoria. Los .zip originales
están en `Assets/`.

**Grabados el 2/11 (tarea R; copiados desde `audio/fuentes/`)**, todos CC0. Cada entrada sustituida del catálogo guarda además el sintetizado de antes (`f_sint`;
con `Sfx.GRABADOS = false` suena ése).

| archivo del juego | original | autor · pack |
|---|---|---|
| `kenney_monedas_0..1.ogg` | `handleCoins`, `handleCoins2` | Kenney · RPG Audio |
| `kenney_recoger_0..3.ogg` | `cloth1..4` | Kenney · RPG Audio |
| `kenney_equipar_0..1.ogg` | `beltHandle1..2` | Kenney · RPG Audio |
| `kenney_bolsa_0.ogg`, `kenney_bolsa_1.ogg` | `handleSmallLeather2`, `cloth3` | Kenney · RPG Audio |
| `kenney_bolsa_tela.ogg` | `cloth2` | Kenney · RPG Audio |
| `kenney_comprar_0.ogg`, `kenney_comprar_1.ogg` | `handleCoins` (RPG Audio), `confirmation_001` (Interface Sounds) | Kenney |
| `kenney_clic_0..4.ogg` | `click_001..005` | Kenney · Interface Sounds |
| `kenney_error_0..3.ogg` | `error_001`, `error_002`, `error_004`, `error_005` | Kenney · Interface Sounds |
| `kenney_cofre_tapa_0..2.ogg` | `impactWood_medium_000..002` | Kenney · Impact Sounds |
| `kenney_golpe_piedra_0..2.ogg` | `impactMining_000..002` | Kenney · Impact Sounds |
| `kenney_golpe_carne_0..2.ogg` | `impactPunch_medium_000..002` | Kenney · Impact Sounds |
| `kenney_riel_0..2.ogg` | `impactMetal_light_000..002` (24/11: la junta de raíl de la vagoneta) | Kenney · Impact Sounds |
| `kenney_vagoneta_choque_0.ogg`, `kenney_vagoneta_choque_1.ogg` | `impactMetal_heavy_000`, `impactMetal_heavy_002` (24/11: la vagoneta que choca) | Kenney · Impact Sounds |
| `kenney_clavar_0.ogg`, `kenney_clavar_1.ogg` | `impactPunch_heavy_000`, `impactWood_heavy_000` | Kenney · Impact Sounds |
| `kenney_paso_golem_0..3.ogg` | `footstep_concrete_000..003` (tono ×0,6 en el juego) | Kenney · Impact Sounds |
| `kenney_paso_goblin_0..3.ogg` | `footstep_grass_000..002`, `footstep_wood_000` (tono ×1,2 en el juego) | Kenney · Impact Sounds |
| `oga_gato_maullido_0.wav`, `oga_gato_maullido_1.wav`, `oga_gato_maullido_2.ogg` | `cat_mewpurr.wav`, `cat_softmew.wav`, `Meow.ogg` | «cat purr meow» y «meow» · https://opengameart.org/content/cat-purr-meow · https://opengameart.org/content/meow |
| `oga_gato_ronroneo_loop.wav` | `cat_purractive_loop.wav` | «cat purr meow» · https://opengameart.org/content/cat-purr-meow |
| `fs_pluma_pergamino.mp3` | `pluma_pergamino_brktkrgll.mp3` (Freesound 856167, previsualización HQ) | brktkrgll · https://freesound.org/people/brktkrgll/sounds/856167/ |
| `fs_paginas_bucle.mp3` | `paginas_P_Chester.mp3` (Freesound 465260, previsualización HQ) | P_Chester · https://freesound.org/people/P_Chester/sounds/465260/ |

### Recortes elegidos en la validación SFX del 25/11/2026

`fs_pagina_corta_0..2.wav`: recortes de 380 ms, exclusivamente dentro de los segundos 50–55 de `fs_paginas_bucle.mp3` (P_Chester, crédito anterior).
`fs_paginas_50_55_loop.wav`: ese tramo con cruce de 40 ms, periodo final 4,96 s, disponible para hojeo sostenido. Un cambio de página utiliza un solo recorte corto.
`fs_conjuro_escritura_0..2.wav`: recortes de 650 ms de `fs_pluma_pergamino.mp3` (brktkrgll, crédito anterior), mezclados en el juego con la carga del elemento.
Ganancias, fundidos e intervalos exactos en `output/sfx_validacion_2026-11-25/recortes.json`; procesamiento en `tools/procesa_sfx_validados.py`.
`arrastre_piedra_loop.wav`: propuesta de piedra aprobada el 25/11, integrada con nivel sutil (−23 dB en catálogo). Granulación de grava y piedra de kdd (OpenGameArt CC0, mismos créditos que las pisadas existentes). Copia exacta de `output/sfx_validacion_2026-11-25/piedra_candidata.wav`.

### Desmoronamiento por tierra — referencia facilitada por Pablo (25/11/2026)

`derrumbe_piedra_muerte.wav`: audio extraído del vídeo adjunto `20261125-1045-37.4288775.mp4`, segundos 0,45–2,45; fundidos de 30 ms y ganancia de +8 dB. Sustitución del caso 12 autorizada por Pablo. Autor y licencia de la grabación original no identificados; no se atribuye CC0. Procedencia y recortes conservados en `output/sfx_tanda2_validacion_2026-11-25/`.

### Rechazo sutil de interfaz — síntesis propia (25/11/2026)

`ui_rechazo_sutil.wav`: opción C aprobada por Pablo para el caso 19. Toque grave de 90 ms, ruido filtrado a 850 Hz con ataque de 2 ms, caída de 18 ms y fundidos de 4 ms. Copia exacta de `output/sfx_tanda4_validacion_2026-11-25/rechazo_c.wav`; generador `generar_rechazos.py` de esa carpeta. Síntesis propia con semilla fija, sin muestras externas ni atribución requerida.

## Sintetizado — `tools/gen_vagoneta_rueda.py` (25/11/2026)

`vagoneta_rueda_loop.wav`: traqueteo seco de ruedas/ejes y roce continuo de fondo, en bucle periódico de 6 s.
`vagoneta_junta_0..2.wav`: tres golpes cortos y secos de junta de raíl (0,14 s). Sustituyen en esa función los impactos Kenney de cola más larga.
Síntesis por ruido filtrado y envolventes cortas, sin grabaciones ni audio extraído de YouTube: no hay licencia de muestras que atribuir.
Semilla fija; requiere numpy, sin scipy. La versión del 24/11 usaba parciales resonantes y un chirrido tonal.

## Sintetizados — `tools/gen_sonidos_ambiente.py`

Ambiente y criaturas, también por código (sin muestras: no hay licencias
que atribuir). Semilla fija: relanzar da los mismos archivos.

```
fuego_loop  agua_loop  agua_cae_loop  conversacion_murmullo_loop      (bucles; agua_cae_loop = el chorro de la tinaja, 15/10)
goblin_grito_0..2  gato_maullido_0..1  conversacion_voz_0..2
paso_hierba_0..3  paso_roca_0..3
```

Los `_loop` llevan la costura ya cruzada, pero Godot necesita que el
`.ogg` esté marcado como bucle al importarlo (`Loop` en la pestaña Import).
`paso_hierba` y `paso_roca` son por superficie; `paso_0..5` (Kenney) quedan
como paso genérico.

**Pisadas suaves (27/10):** `paso_suave_hierba_0..5`, `paso_suave_tierra_0..5` y
`paso_suave_roca_0..5` (.wav) las genera `tools/gen_pasos_suaves.py`, también
sintetizadas y sin licencia. Son las que suenan ahora al andar (`Sfx3D.CATALOGO`);
las de antes siguen aquí para comparar.

## Cómo cambiar uno

Copiar el archivo nuevo en `audio/` y tocar su línea en `CATALOGO`
(`sfx.gd`). Nada más: ningún sitio que llame a `Sfx.play()` sabe qué
archivo hay detrás ni en qué formato.

## Fases del conjuro (18/10, Pipeline)

`fuego|agua|hielo|rayo|viento|tierra|tiempo` + `_carga` y `x_mano_impacto`, `alto_impacto`, `abajo_impacto`: **sintetizados** con
`audio/gen_sfx_hechizos.py` (numpy, sin dependencias; semilla fija, así que se regeneran idénticos). Sin licencia externa.

## Grabados de OpenGameArt, CC0 (27/10)

Todos con licencia **CC0** (dominio público: sin obligación de citar; se cita igual por orden). Se descargaron
el 27/10/2026 y se renombraron con el prefijo `oga_`. Los usan `Sfx.CATALOGO` y `Sfx3D` (comprobado en
`herramientas/prueba_sonidos_grabados.gd`).

| archivo en audio/ | original | autor · página |
|---|---|---|
| `oga_agua_corriendo_loop.ogg` | `water_flowing.ogg` de `sfx_loops.zip` | rubberduck · https://opengameart.org/content/30-cc0-sfx-loops |
| `oga_paso_hojas_0..1.ogg`, `oga_paso_barro_0.ogg`, `oga_paso_grava_0.ogg`, `oga_paso_piedra_0.ogg`, `oga_paso_madera_0..2.ogg` | `leaves01..02`, `mud02`, `gravel`, `stone01`, `wood01..03` (.ogg) | kdd · https://opengameart.org/content/different-steps-on-wood-stone-leaves-gravel-and-mud |
| `oga_fuego_crepita_loop.wav` | `fire-1.wav` | AntumDeluge · https://opengameart.org/content/fire-crackling |
| `oga_conjuro_arcano_0..6.ogg` | `magical_1..7.ogg` | JaggedStone · https://opengameart.org/content/magic-spell-sfx |
| `oga_relampago_0.wav`, `oga_relampago_1.wav`, `oga_descarga_chasquidos.wav` | `hit.wav`, `groundhit.wav`, `snaploop.wav` | faxcorp · https://opengameart.org/node/150369 (Electricity Game Sound Pack) |
| `oga_congelar_0.wav`, `oga_congelar_1.wav` | `coldsnap.wav`, `ice.wav` de `icespells.zip` | bart · https://opengameart.org/content/ice-spells |

Los sintetizados a los que sustituyen (`agua_loop`, `fuego_loop`, `elem_hielo`, `elem_rayo`, `congelar`, `arde_bucle`
y las pisadas `paso_*`) siguen en esta carpeta por si se quiere volver atrás: basta con cambiar el nombre en el catálogo.

## Magic Spell Full Pack de Leonardo Calvo — `audio/lc_*.ogg` (13/11) · SÍ están en el repositorio

425 sonidos de hechizos en nueve elementos (fuego, agua, viento, tierra, hielo, rayo, ácido, oscuro y sagrado). Autor: **Leonardo Calvo**
(www.leonardocalvocomposer.com). **Licencia CC BY 4.0** (https://creativecommons.org/licenses/by/4.0/; el pack trae `License CC BY 4.0 Deed.pdf`):
uso libre y comercial, se puede modificar y redistribuir **citando al autor**. Por eso estos archivos viajan en git, y **hay que nombrarlo en los créditos del juego**:
«Magic Spell Full Pack, de Leonardo Calvo (CC BY 4.0); sonidos recortados y pasados a mono».

Clave «f_lc» de `Sfx.CATALOGO` y `Sfx3D.CATALOGO`: manda sobre «f_sn» y «f»; `Sfx.PACK_MAGIA = false` la apaga para comparar.
**Cómo regenerarlos:** extraer del pack los ogg de 48 kHz (en la máquina `pablo`: `C:\Users\pablo\Downloads\magic_spell_pack_48k`) y
`python audio/procesa_magic_spell.py <esa carpeta> audio`. El recorte es automático (arranque en la primera señal, corte donde la envolvente cae 26 dB
bajo el pico, tope de duración por sonido) y el volumen se iguala al del archivo que sustituye. **Elegidos por el nombre de la pista, sin escucharlos.**

| archivo en audio/ | entrada del catálogo | pista original |
|---|---|---|
| `lc_aviso_solo_rodar.wav` (6/12, revisión SFX P11 A, escuchado por Pablo) | Sfx `aviso_solo_rodar` | `Dark Spell Pack/dark_spell_cast_energy_riser_01.ogg` (tono ×0,7, 0,38 s, −27 dB, mono) |
| `lc_aviso_ventana.wav` (6/12, revisión SFX P12 B, escuchado por Pablo) | Sfx `aviso_ventana` | `Wind Spell Pack/wind_spell_cast_air_short_whoosh_01.ogg` (tono ×1,12, 0,14 s, −29 dB, mono) |
| `lc_fuego_0.ogg` | Sfx `fuego` | `fire_spell_fireball_burst_warm_01.ogg` |
| `lc_fuego_1.ogg` | Sfx `fuego` | `fire_spell_fireball_burst_warm_02.ogg` |
| `lc_fuego_2.ogg` | Sfx `fuego` | `fire_spell_fireball_burst_warm_03.ogg` |
| `lc_fuego_3.ogg` | Sfx `fuego` | `fire_spell_fireball_burst_warm_04.ogg` |
| `lc_magma_0.ogg` | Sfx `magma` | `fire_spell_fireball_burst_dark_01.ogg` |
| `lc_magma_1.ogg` | Sfx `magma` | `fire_spell_fireball_burst_dark_02.ogg` |
| `lc_magma_2.ogg` | Sfx `magma` | `fire_spell_fireball_burst_dark_03.ogg` |
| `lc_agua_0.ogg` | Sfx `agua` | `water_spell_cast_fast_ball_power_02.ogg` |
| `lc_agua_1.ogg` | Sfx `agua` | `water_spell_cast_fast_ball_power_03.ogg` |
| `lc_agua_2.ogg` | Sfx `agua` | `water_spell_cast_fast_ball_power_04.ogg` |
| `lc_salpicadura_0.ogg` | Sfx `salpicadura` | `water_spell_cast_thick_splash_01.ogg` |
| `lc_salpicadura_1.ogg` | Sfx `salpicadura` | `water_spell_cast_thick_splash_02.ogg` |
| `lc_salpicadura_2.ogg` | Sfx `salpicadura` | `water_spell_cast_thick_splash_03.ogg` |
| `lc_viento_0.ogg` | Sfx `viento` | `wind_spell_cast_air_sharp_shoot_01.ogg` |
| `lc_viento_1.ogg` | Sfx `viento` | `wind_spell_cast_air_sharp_shoot_02.ogg` |
| `lc_viento_2.ogg` | Sfx `viento` | `wind_spell_cast_air_sharp_shoot_03.ogg` |
| `lc_viento_3.ogg` | Sfx `viento` | `wind_spell_cast_air_sharp_shoot_04.ogg` |
| `lc_tierra_0.ogg` | Sfx `tierra` | `earth_spell_cast_throw_rock_fast_whoosh_impact_01.ogg` |
| `lc_tierra_1.ogg` | Sfx `tierra` | `earth_spell_cast_throw_rock_fast_whoosh_impact_02.ogg` |
| `lc_tierra_2.ogg` | Sfx `tierra` | `earth_spell_cast_throw_rock_fast_whoosh_impact_03.ogg` |
| `lc_tierra_3.ogg` | Sfx `tierra` | `earth_spell_cast_throw_rock_fast_whoosh_impact_04.ogg` |
| `lc_rayo_0.ogg` | Sfx `rayo` | `lighting_spell_electric_zap_blast_sparkle_bright_01.ogg` |
| `lc_rayo_1.ogg` | Sfx `rayo` | `lighting_spell_electric_zap_blast_sparkle_bright_02.ogg` |
| `lc_rayo_2.ogg` | Sfx `rayo` | `lighting_spell_electric_zap_blast_sparkle_bright_03.ogg` |
| `lc_rayo_3.ogg` | Sfx `rayo` | `lighting_spell_electric_zap_blast_sparkle_bright_04.ogg` |
| `lc_chispazo_0.ogg` | Sfx `chispazo` | `lighting_spell_electric_zap_blast_sparkle_dark_01.ogg` |
| `lc_chispazo_1.ogg` | Sfx `chispazo` | `lighting_spell_electric_zap_blast_sparkle_dark_02.ogg` |
| `lc_chispazo_2.ogg` | Sfx `chispazo` | `lighting_spell_electric_zap_blast_sparkle_dark_03.ogg` |
| `lc_trueno_0.ogg` | Sfx `trueno` | `lighting_spell_electric_impact_thunder_dark_dry_01.ogg` |
| `lc_trueno_1.ogg` | Sfx `trueno` | `lighting_spell_electric_impact_thunder_dark_dry_02.ogg` |
| `lc_trueno_2.ogg` | Sfx `trueno` | `lighting_spell_electric_impact_thunder_dark_dry_03.ogg` |
| `lc_hielo_0.ogg` | Sfx `hielo` | `Ice_Spell_cast_and_impact_01.ogg` |
| `lc_hielo_1.ogg` | Sfx `hielo` | `Ice_Spell_cast_and_impact_02.ogg` |
| `lc_hielo_2.ogg` | Sfx `hielo` | `Ice_Spell_cast_and_impact_03.ogg` |
| `lc_hielo_3.ogg` | Sfx `hielo` | `Ice_Spell_cast_and_impact_04.ogg` |
| `lc_hielo_flecha_0.ogg` | Sfx `hielo_flecha` | `Ice_Spell_fast_impact_01.ogg` |
| `lc_hielo_flecha_1.ogg` | Sfx `hielo_flecha` | `Ice_Spell_fast_impact_02.ogg` |
| `lc_hielo_flecha_2.ogg` | Sfx `hielo_flecha` | `Ice_Spell_fast_impact_03.ogg` |
| `lc_hielo_flecha_3.ogg` | Sfx `hielo_flecha` | `Ice_Spell_fast_impact_04.ogg` |
| `lc_reaparecer_0.ogg` | Sfx `reaparecer` | `Holy_spell_revive_cast_01.ogg` |
| `lc_veneno_bola_0.ogg` | Sfx3D `veneno_bola` | `acid_spell_cast_squish_ball_01.ogg` |
| `lc_veneno_bola_1.ogg` | Sfx3D `veneno_bola` | `acid_spell_cast_squish_ball_02.ogg` |
| `lc_veneno_bola_2.ogg` | Sfx3D `veneno_bola` | `acid_spell_cast_squish_ball_03.ogg` |
| `lc_veneno_charco_0.ogg` | Sfx3D `veneno_charco` | `acid_spell_cast_squish_ball_impact_01.ogg` |
| `lc_veneno_charco_1.ogg` | Sfx3D `veneno_charco` | `acid_spell_cast_squish_ball_impact_02.ogg` |
| `lc_veneno_charco_2.ogg` | Sfx3D `veneno_charco` | `acid_spell_cast_squish_ball_impact_03.ogg` |
| `lc_raices_brotan_0.ogg` | Sfx3D `raices_brotan` | `earth_spell_cast_rise_ground_01.ogg` |
| `lc_raices_brotan_1.ogg` | Sfx3D `raices_brotan` | `earth_spell_cast_rise_ground_02.ogg` |
| `lc_raices_brotan_2.ogg` | Sfx3D `raices_brotan` | `earth_spell_cast_rise_ground_03.ogg` |

## Lote GDC 2026 de Sonniss — `audio/sn_*.ogg` (10/11) · NO están en el repositorio

Foley profesional del muestrario gratuito «GDC 2026 Game Audio Bundle» (https://gdc.sonniss.com/, 347 pistas de 17 librerías, 8 GB).
**Licencia** (https://sonniss.com/gdc-bundle-license/): uso libre y comercial en juegos, sin atribución, proyectos ilimitados; **prohibido
distribuir los sonidos como sonidos** (ni editados) y prohibido entrenar IA con ellos. El juego terminado sí puede llevarlos.
Como este repositorio es público, los `audio/sn_*` van en `.gitignore`: cada máquina los genera. Sin ellos el juego suena con lo de antes
(`Sfx.archivos_de`: la clave «f_sn» solo cuenta si el archivo existe; `Sfx.SONNISS = false` o la fila S:SONNISS del panel F3 los apaga para comparar).

**Cómo regenerarlos:** bajar los cinco zip de https://gdc.sonniss.com/ y extraerlos en una carpeta FUERA del proyecto (hay nombres de más de 260
caracteres: extraer con rutas largas). En esta máquina están en `C:\Users\paranda\Documents\magic-symbols-sonidos-fuente\sonniss_gdc2026`. Después
`python audio/procesa_sonniss.py <esa carpeta> audio` (pide numpy, scipy y soundfile) y `godot --headless --import --path .`.
El script recorta la toma, pasa a mono 44,1 kHz, funde, iguala el pico a −3 dB y, en las voces de goblin, sube el tono (de orco a goblin).

| archivo en audio/ | entrada del catálogo | pista original | librería |
|---|---|---|---|
| `sn_golpe_carne_0.ogg` | Sfx3D `golpe_carne` | `FGHTImpt_4 x Punch, Body 02_344 Audio_Cinematic Fight Vol 1.wav` | 344 Audio - Cinematic Fight Vol. 1 |
| `sn_golpe_carne_1.ogg` | Sfx3D `golpe_carne` | `FGHTImpt_4 x Punch, Body 02_344 Audio_Cinematic Fight Vol 1.wav` | 344 Audio - Cinematic Fight Vol. 1 |
| `sn_golpe_carne_2.ogg` | Sfx3D `golpe_carne` | `FGHTImpt_4 x Punch, Body 02_344 Audio_Cinematic Fight Vol 1.wav` | 344 Audio - Cinematic Fight Vol. 1 |
| `sn_golpe_carne_3.ogg` | Sfx3D `golpe_carne` | `FGHTImpt_4 x Punch, Body 02_344 Audio_Cinematic Fight Vol 1.wav` | 344 Audio - Cinematic Fight Vol. 1 |
| `sn_dano_jugadora_0.ogg` | Sfx `dano_jugadora` | `VOXReac_British Detective Pain Vocal Female Dying High Grunt Breath_ESM_AAAGCBFD.wav` | Epic Stock Media - AAA Game Character British Female Detective |
| `sn_goblin_grito_0.ogg` | Sfx3D `goblin_grito` | `HMNBrth_Construction Kit Male Screeching Breath Inhale Weak Squeal 05_ESM_HC4.wav` | Epic Stock Media - Humanoid Creatures Vol 4 - Monstrous and Undead Creature Vocalization Sound Sets |
| `sn_goblin_grito_1.ogg` | Sfx3D `goblin_grito` | `CREAHmn_Designed Orc Male Attack Long Heavy Hit Charged Up 03_ESM_HC4.wav` | Epic Stock Media - Humanoid Creatures Vol 4 - Monstrous and Undead Creature Vocalization Sound Sets |
| `sn_goblin_grito_2.ogg` | Sfx3D `goblin_grito` | `CREAHmn_Violent Humanoid Creature Exhale Short 4_SNDBTS_VB-SE.wav` | SoundBits - Vox Bestiae - Source Elements |
| `sn_goblin_muere_0.ogg` | Sfx3D `goblin_muere` | `VOXReac_Construction Kit Male Flutter Death Vocal Stuttered Long 05_ESM_HC4.wav` | Epic Stock Media - Humanoid Creatures Vol 4 - Monstrous and Undead Creature Vocalization Sound Sets |
| `sn_hielo_quiebra_0.ogg` | Sfx `hielo_quiebra` | `ice, crack, ice block snapping-001.wav` | Alexander Kopeikin - 100 kHz Designed Ice |
| `sn_hielo_quiebra_1.ogg` | Sfx `hielo_quiebra` | `ice, surface cracking, fissure, fast, hard-003.wav` | Alexander Kopeikin - 100 kHz Designed Ice |
| `sn_hielo_quiebra_2.ogg` | Sfx `hielo_quiebra` | `ice, block of ice crushed, heavy-015.wav` | Alexander Kopeikin - 100 kHz Designed Ice |
| `sn_derrumbe_0.ogg` | Sfx `derrumbe` | `Woosh Debris.wav` | Cinematic Sound Design - Colossal Impacts |
| `sn_explosion_0.ogg` | Sfx `explosion` | `EXPLDsgn_Explosion Small Blast Enemy Death Crunchy Boom Cartoon Noisy Crash Impact Delay 03_ESM_AG.wav` | Epic Stock Media - Anime Game |
| `sn_hundido_burbujas_0.ogg` | Sfx `hundido_burbujas` | `WATRImpt_Impact Water Deep Submerge Bubble Drown Ship Hit 05_ESM_EMWI.wav` | Epic Stock Media - Elemental Mutation Whooshes and Impacts |
| `sn_limo_golpe_0.ogg` | Sfx3D `limo_golpe` | `WOODImpt_Hit Blood Spill Splat Wood Impact Light Hit Squelch Small Thump 03_ESM_TDG.wav` | Epic Stock Media - Tower Defense Game |
| `sn_limo_muere_0.ogg` | Sfx3D `limo_muere` | `GORESplt_Gore Designed Transient Heavy Impact Smash 01_ESM_HALG.wav` | Epic Stock Media - Halloween Game - Haunted House and Horror Audio Scare Kit |
| `sn_voltereta_0.ogg` | Sfx `voltereta` | `FOLYClth_ClothMovement24_InMotionAudio_FoleyT-Shirt.wav` | InMotionAudio - Foley T-Shirt |
| `sn_voltereta_1.ogg` | Sfx `voltereta` | `FOLYClth_ClothMovement24_InMotionAudio_FoleyT-Shirt.wav` | InMotionAudio - Foley T-Shirt |
| `sn_voltereta_2.ogg` | Sfx `voltereta` | `FOLYClth_ClothMovement29_InMotionAudio_FoleyT-Shirt.wav` | InMotionAudio - Foley T-Shirt |
| `sn_siseo_apagado_0.ogg` | Sfx `siseo_apagado` | `42 Campfire, Putting Out Fire, Water from Bottle, Variation, Close.wav` | Ivo Vicic - Campfire - Bonfire FX |
| `sn_chispazo_0.ogg` | Sfx `chispazo` | `ELECArc_ArcDesign15_InMotionAudio_Arc.wav` | InMotionAudio - Arc |
| `sn_rayo_carga_0.ogg` | Sfx `rayo_carga` | `ELECArc_ArcPowerUpDesign04_InMotionAudio_Arc.wav` | InMotionAudio - Arc |
| `sn_zumbido_electrico_0.ogg` | Sfx `zumbido_electrico` | `ELECBuzz_Buzz27_InMotionAudio_Arc.wav` | InMotionAudio - Arc |
| `sn_viento_0.ogg` | Sfx `viento` | `WINDDsgn_Wind, Rush, Whoosh, Long x5 01_344 Audio_Elemental Palette Designed Vol 1.wav` | 344 Audio - Elemental Palette Designed Vol. 1 |
| `sn_magma_0.ogg` | Sfx `magma` | `FIREWhsh_Whoosh Fire Deep Growl Monster Saturated Crisp 03_ESM_EMWI.wav` | Epic Stock Media - Elemental Mutation Whooshes and Impacts |
| `sn_salpicadura_0.ogg` | Sfx `salpicadura` | `WATRMisc_Water, Liquid Impact, Bubble, Sci Fi, Hit 04_344 Audio_Elemental Palette Designed Vol 1.wav` | 344 Audio - Elemental Palette Designed Vol. 1 |
| `sn_hielo_rompe_0.ogg` | Sfx `hielo_rompe` | `ICEBrk_Skill Freeze Whoosh Break Impact Layered Movement Shatter 03_ESM_TDG.wav` | Epic Stock Media - Tower Defense Game |
| `sn_escudo_roto_0.ogg` | Sfx `escudo_roto` | `GLASMvmt_Whoosh Glass Crystal Fragments Sharp Shards Dry 05_ESM_EMWI.wav` | Epic Stock Media - Elemental Mutation Whooshes and Impacts |
| `sn_escudo_golpe_0.ogg` | Sfx y Sfx3D `escudo_golpe` | `METLImpt_Metal Old File Impact Tap Against Tire Iron Metallic Hit 01_ESM_HDGM.wav` | Epic Stock Media - HD Game Materials |
| `sn_dano_0.ogg` | Sfx `dano` | `FGHTImpt_Combat Punch Impact Light Hit Delay Crunchy Vintage Quick Smack 05_ESM_AG.wav` | Epic Stock Media - Anime Game |
| `sn_no_puedes_0.ogg` | Sfx `no_puedes` | `Deny Muted.wav` | Cinematic Sound Design - UI Interaction Elements |
| `sn_moneda_0.ogg` | Sfx `moneda` | `Ting Coins.wav` | Cinematic Sound Design - UI Interaction Elements |
| `sn_moneda_1.ogg` | Sfx `moneda` | `Foley Coin Flip Single Fast.wav` | Cinematic Sound Design - Hybrid Game & UI Elements |
| `sn_logro_acierto_0.ogg` | Sfx `logro_acierto` | `Interface Plucks Happy.wav` | Cinematic Sound Design - User Interface |
| `sn_objetivo_cumplido_0.ogg` | Sfx `objetivo_cumplido` | `Game Entry Happy Short.wav` | Cinematic Sound Design - Hybrid Game & UI Elements |
| `sn_logro_brillo_0.ogg` | Sfx `logro_brillo` | `Button Arp Twinkle.wav` | Cinematic Sound Design - User Interface |
| `sn_cofre_revelado_0.ogg` | Sfx `cofre_revelado` | `GAMEMisc_Magic Creation 23_CB Sounddesign_APPlicable Sounds.wav` | CB_Sounddesign - Applicable Sounds - Organic UI and Building Games SFX |
| `sn_bolsa_0.ogg` | Sfx `bolsa` | `CLOTHFlp_Action Inventory Open Flip Cloth Canvas Bag Slide Light 02_ESM_FG2.wav` | Epic Stock Media - Fantasy Game 2 - Sound Kit for Enchanted Realms |
| `sn_aturdido_0.ogg` | Sfx `aturdido` | `Cartoon Confused Dizzy.wav` | Cinematic Sound Design - Cartoon Bloopers |
| `sn_reaccion_grande_0.ogg` | Sfx `reaccion_grande` | `Impact Cut Sweep.wav` | Cinematic Sound Design - Colossal Impacts |
| `sn_barrido_0.ogg` | Sfx `barrido` | `OBJMisc_ScratchCard_SurfaceWipe_04_InMotionAudio_ScratchCard.wav` | InMotionAudio - Scratch Card |
| `sn_recarga_lista_0.ogg` | Sfx `recarga_lista` | `MECHClik_USALightSwitch_On05_InMotionAudio_USAHotel.wav` | InMotionAudio - USA Hotel |
| `sn_muerte_0.ogg` | Sfx `muerte` | `Cartoon Transition Bass Down.wav` | Cinematic Sound Design - Cartoon & Animation Vol 2 |
| `sn_tiempo_tic_0.ogg` | Sfx `tiempo_tic` | `CLOCKTick_Crooked Antique Clock_344 Audio_Antique Clocks.wav` | 344 Audio - Antique Clocks |
| `sn_boton_clic_0.ogg` | Sfx `boton_clic` | `MECHLtch_Click Deep Mechanism Latch Button Nearfield Thunk 02_ESM_HDLM.wav` | Epic Stock Media - HD Lock And Mechanism Sound Design Kit |
| `sn_amb_bosque_0.ogg` | (ya no se usa desde el 25/11: sonaba a moscas) | `AMBSwmp_Meadow Pipits calling many Insects humming Wind blowing through Grass_JSE_HoN_Stereo.wav` | Just Sound Effects - Highlands of Norway |
| `sn_amb_bosque_1.ogg` | Sfx `amb_bosque` | `AMBPark_Berlin City Humboldthain Park Strong Wind On Trees Foliage Traffic Wash 03_ESM_CPS.wav` (6-28 s, paso alto a 180 Hz) | Epic Stock Media - Public Spaces - Storms Lakes Parks and Rural Nature Exteriors |
| `sn_amb_grillos_0.ogg` | Sfx `amb_grillos` | `AMBSubn_Ambience, Forest Crickets, Birds, Connecticut 02_344 Audio_East Coast America.wav` | 344 Audio - East Coast America Vol. 1 |
| `sn_amb_cueva_0.ogg` | Sfx `amb_cueva` | `WINDInt_ChimneyWind05_InMotionAudio_ChimneyWind.wav` | InMotionAudio - Chimney Wind |
| `sn_sintetizar_0.ogg` | Sfx `sintetizar` | `MAGAngl_Magic Light Spell Enchantment Potion Effect Tonal Bright 03_ESM_FG2.wav` | Epic Stock Media - Fantasy Game 2 - Sound Kit for Enchanted Realms |
| `sn_flecha_clava_0.ogg` | Sfx `flecha_clava` | `Arrow Hit Rattle.wav` | Cinematic Sound Design - Cartoon Bloopers |
| `sn_aterrizar_0.ogg` | Sfx `aterrizar` | `FOLYClth_SinglePats04_InMotionAudio_FoleyT-Shirt.wav` | InMotionAudio - Foley T-Shirt |
| `sn_salto_0.ogg` | Sfx `salto` | `Woosh Sweep Slide Infographics Basic.wav` | Cinematic Sound Design - Ultra Transitions & Impacts |
| `sn_golem_rugido_0.ogg` | Sfx3D `golem_rugido` | `ANMLRept_Large Herbivore Roar 01_344 Audio_Dinosaurs Vol 2.wav` | 344 Audio - Dinosaurs Vol. 2 |
| `sn_jefe_rugido_0.ogg` | Sfx3D `jefe_rugido` | `ANMLRept_T Rex_344 Audio_Dinosaurs.wav` | 344 Audio - Dinosaurs Vol. 1 |
| `sn_limo_divide_0.ogg` | Sfx3D `limo_divide` | `Cartoon Bubbles Short.wav` | Cinematic Sound Design - Cartoon & Animation Vol 2 |
| `sn_trueno_0.ogg` | Sfx `trueno` | `THUN_Interior Thunder Rumble_JF_INT Storm_01.wav` | Jake Fielding - Interior Wind Rain and Storms |
| `sn_puzle_resuelto_0.ogg` | Sfx `puzle_resuelto` | `Accept Boing Crunch.wav` | Cinematic Sound Design - UI Interaction Elements |
| `sn_loberno_ladrido_0.ogg` | Sfx3D `loberno_ladrido` | `ANMLDog_Dog Barks, Multiple, Indoors, Perspective,_344 Audio_Dog Vocalisations_02.wav` | 344 Audio - Dog Vocalisations Vol. 1 |
| `sn_loberno_ladrido_1.ogg` | Sfx3D `loberno_ladrido` | `ANMLDog_Dog Barks, Multiple, Indoors, Perspective,_344 Audio_Dog Vocalisations_02.wav` | 344 Audio - Dog Vocalisations Vol. 1 |
| `sn_loberno_ladrido_2.ogg` | Sfx3D `loberno_ladrido` | `ANMLDog_Dog Barks, Multiple, Indoors, Perspective,_344 Audio_Dog Vocalisations_02.wav` | 344 Audio - Dog Vocalisations Vol. 1 |
| `sn_loberno_muere_0.ogg` | Sfx3D `loberno_muere` | `ANMLDog_Dog Shuffle, Grunt, Movement, Lying Down_344 Audio_Dog Vocalisations.wav` | 344 Audio - Dog Vocalisations Vol. 1 |
| `sn_impacto_suelo_0.ogg` | Sfx3D `impacto_suelo` | `SWSH_SWING IMPACTS Quick Heavy Weapon Swing To Thud Impact Var 01_DDUMAIS_MWP2.wav` | David Dumais Audio - Melee Weapons Sound Effects Pack 2 |
| `sn_impacto_suelo_1.ogg` | Sfx3D `impacto_suelo` | `SWSH_SWING IMPACTS Quick Heavy Weapon Swing To Thud Impact Var 01_DDUMAIS_MWP2.wav` | David Dumais Audio - Melee Weapons Sound Effects Pack 2 |
| `sn_impacto_suelo_2.ogg` | Sfx3D `impacto_suelo` | `SWSH_SWING IMPACTS Quick Heavy Weapon Swing To Thud Impact Var 01_DDUMAIS_MWP2.wav` | David Dumais Audio - Melee Weapons Sound Effects Pack 2 |
| `sn_impacto_suelo_3.ogg` | Sfx3D `impacto_suelo` | `SWSH_SWING IMPACTS Quick Heavy Weapon Swing To Thud Impact Var 01_DDUMAIS_MWP2.wav` | David Dumais Audio - Melee Weapons Sound Effects Pack 2 |
| `sn_libro_abre_0.ogg` | Sfx `libro_abre` | `PAPRMisc_Pile Of Antique Books Falling Over 8_344 Audio_Antiques - Books.wav` | 344 Audio - Antique Books |
| `sn_pagina_0.ogg` | Sfx `pagina` | `PAPRMisc_Antique Books Flicking Through Pages 11_344 Audio_Antiques - Books.wav` | 344 Audio - Antique Books |
| `sn_carga_bucle_0.ogg` | Sfx `carga_bucle` | `PAPRMisc_Antique Books Slow Page Turns 6_344 Audio_Antiques - Books.wav` | 344 Audio - Antique Books |
| `sn_naturaleza_0.ogg` | Sfx `naturaleza` | `WOODFric_Wood Shaker Microphone Head Roll Table Alternate Grainy 05_ESM_HDGM.wav` | Epic Stock Media - HD Game Materials |
| `sn_arco_carga_0.ogg` | Sfx3D `arco_carga` | `WOODFric_Wood Shaker Microphone Head Roll Table Alternate Grainy 05_ESM_HDGM.wav` | Epic Stock Media - HD Game Materials |
| `sn_maza_impacto_0.ogg` | Sfx3D `maza_impacto` | `Impact Cut Sweep.wav` | Cinematic Sound Design - Colossal Impacts |
| `sn_explosion_barril_0.ogg` | Sfx `explosion_barril` | `13 Fireworks_powerful explosions_multiples in a row_near.wav` | Ivo Vicic - Fireworks FX |
| `sn_explosion_barril_1.ogg` | Sfx `explosion_barril` | `13 Fireworks_powerful explosions_multiples in a row_near.wav` | Ivo Vicic - Fireworks FX |
| `sn_arde_bucle_0.ogg` | Sfx `arde_bucle` | `24 Campfire, Dropping Fresh Pine Branches in Fire, Crackling, Sizzling Strong, Close 02.wav` | Ivo Vicic - Campfire - Bonfire FX |

**Segunda tanda (13/11, 39 archivos, las filas desde `sn_siseo_apagado_0`):** 27 sustituyen a un sonido sintetizado o de Kenney y 12 son de acciones que no sonaban
(inventario completo en `docs/INVENTARIO_SFX_2026-11-13.md`). En esta tanda el script iguala además el RMS al del archivo que sustituye (opción «como») y
hace bucle sin costura en los tres ambientes (opción «bucle»). En la máquina `pablo` el lote está en `C:\Users\pablo\Downloads\sonniss_gdc2026`.

**Tercera tanda (13/11, 18 archivos, desde `sn_puzle_resuelto_0`):** pistas que eligió Pablo de oído, con su destino. Sale `sn_silbido_arma_0` (lo sustituye `sn_maza_impacto_0`).

Elegidos por el nombre de la pista y medidos (duración, pico y RMS parecidos a lo que sustituyen), **sin escucharlos**: valida Pablo de oído
con `docs/escucha_sonniss.html` (antes y después de cada uno).
Del lote también servirían, sin usar aún: murmullo de gente en español (Sonik, «Spanish Wallas»), hoguera (Ivo Vicic), golpes de lanza en madera y
espada (344 Audio, «Historical Weapons»), 21 golpes de arma con zumbido (David Dumais), pasar páginas de libro antiguo (344 Audio) y arco eléctrico (InMotionAudio).

## Fuentes descargadas sin usar todavía — `audio/fuentes/` (2/11)

Packs completos bajados el 2/11/2026 para sustituir sintetizados por grabaciones. **Nada de esto está en el catálogo aún**:
cuando un sonido pase al juego se copia a `audio/` con prefijo (`kenney_`, `oga_`, `fs_`, `lk_`), se da de alta en `CATALOGO`
y se anota aquí en la tabla de arriba. Los packs enteros no se cargan en Godot (la carpeta lleva un `.gdignore`).

| carpeta | pack | licencia | contenido |
|---|---|---|---|
| `kenney_rpg-audio/` | Kenney RPG Audio · https://kenney.nl/assets/rpg-audio | CC0 | 50: monedas, tela, cinturón, libro, puertas, pasos, armas |
| `kenney_impact-sounds/` | Kenney Impact Sounds · https://kenney.nl/assets/impact-sounds | CC0 | 130: pasos por material e impactos (madera, metal, piedra, cristal, tela) |
| `kenney_interface-sounds/` | Kenney Interface Sounds · https://kenney.nl/assets/interface-sounds | CC0 | 100: clics, confirmar, volver, error, deslizar |
| `kenney_ui-audio/` | Kenney UI Audio · https://kenney.nl/assets/ui-audio | CC0 | 50: clics, rollover, interruptores |
| `oga_gato/` | «cat purr meow» (`cat_*.wav`) y «meow» (`Meow*.ogg`) · https://opengameart.org/content/cat-purr-meow · https://opengameart.org/content/meow | CC0 | ronroneo en bucle, maullidos |
| `freesound/` | seis clips CC0 de Freesound (previsualización HQ en mp3, el wav original pide cuenta): `pluma_papel_duro_marcoman89` (194905), `pluma_pergamino_brktkrgll` (856167), `pluma_pergamino_Nickh69` (507864), `pagina_eZZin` (641757), `paginas_P_Chester` (465260), `paginas_lento_rapido_jephwallace` (318615) · https://freesound.org/people/<autor>/sounds/<id>/ | CC0 | pluma escribiendo (bucle para `trazo`), hojas pasando (bucle para la animación de páginas) |
| `lentikula/` | **pendiente de bajar a mano** (itch.io «name your own price» a 0): «Basic Spell Impacts» (20: rayo, fuego, hielo, agua) · https://lentikula.itch.io/freecc0-basic-spell-impacts-sfx y «Druid Spell Impacts» (15: tierra, planta, viento) · https://lentikula.itch.io/druid-spell-impacts | CC0 | impactos por elemento, 48 kHz 24 bit |

Vistos y NO bajados (CC-BY 4.0, exigen acreditar; decide Pablo): «Magic Spell SFX» de The Soundrack (425, nueve elementos,
carga/lanzar/vuelo; 1,5 GB), «Reading & Writing Sound Pack» de The Soundrack (266: libros, páginas, lápiz), «Free Monster Sounds»
de Coucassi (8 criaturas con aparecer/ataque/daño/muerte/pasos; trae limo y orco). De pago: «Monster Vocalizations» de Morphonaut
(CC0, 2 $, el único con goblin, gólem y goo). Los bundles GDC de Sonniss anteriores (2015–2024, 9–48 GB cada uno; gratis, sin atribución, sin redistribuir) siguen sin bajar; el de 2026 sí (arriba).


## Revisión SFX del 6/12/2026: sonidos elegidos por Pablo, integrados (`rev_*`, `lc_rev_*`, `sn_rev_*`)

Renderizados con `audio/integrar_revision_sfx_2026_12_06.py` (Blender) a partir de las recetas exactas de la revisión
(output/revision_sfx_2026-12-06/**: recorte, tono, filtro y nivel); huellas y fuentes completas en `audio/integracion_revision_sfx_2026-12-06.json`.
Licencia según la fuente: **`sn_rev_*` = Sonniss GDC (no se pueden distribuir sueltos: fuera de git por `.gitignore`)**, cada uno con un
`rev_*_respaldo.wav` sin Sonniss; **`lc_rev_*` = Magic Spell Full Pack de Leonardo Calvo (CC BY 4.0, citar en créditos)**;
`rev_*` = Kenney (CC0), OpenGameArt (CC0: `oga_*`), recortes Kenney ya documentados (`escudo_madera_golpe_*`, `arrastre_piedra_loop.wav`),
síntesis propia (`burbuja_rotura_sutil.wav` y los anteriores de cada clave en los respaldos). **Ojo:** `rev_llenado.wav` sale de
`agua_flujo_referencia_loop.wav` (vídeo de Pablo, autor y licencia sin identificar, ver arriba): antes de publicar el juego hay que aclararlo o cambiarlo.
Para regenerarlos en otra máquina hacen falta los packs en `C:\Users\pablo\Downloads\sonniss_gdc2026` y `...\magic_spell_pack_48k`.

| archivo | clave (caso) | fuentes |
|---|---|---|
| `rev_sello_ok.wav` | sello_ok (S02) | bookPlace1.ogg |
| `rev_sello_no.wav` | sello_no (S03) | bookFlip2.ogg |
| `rev_logro_pista.wav` | logro_pista (S14) | bookPlace1.ogg |
| `rev_pira_muerte.wav` | pira_muerte (S16) | oga_fuego_crepita_loop.wav |
| `rev_golpe_mundo.wav` | golpe_mundo (S20) | escudo_madera_golpe_0.wav |
| `sn_rev_sala_limpia.wav` | sala_limpia (T01) | R07_03.wav |
| `rev_sala_limpia_respaldo.wav` | respaldo de sala_limpia | sala_limpia.wav |
| `sn_rev_mision_completada.wav` | mision_completada (R08) | Cofetti Whoosh Pluck Spill.wav |
| `rev_mision_completada_respaldo.wav` | respaldo de mision_completada | mision_completada.wav |
| `rev_llenado.wav` | llenado (T02) | R10_02.wav |
| `sn_rev_logro_brillo.wav` | logro_brillo (T03) | Interface Plucks Happy.wav |
| `rev_logro_brillo_respaldo.wav` | respaldo de logro_brillo | logro_brillo.wav |
| `rev_vagoneta_chirrido.wav` | vagoneta_chirrido (R14) | creak3.ogg |
| `rev_prender.wav` | prender (N01) | oga_fuego_crepita_loop.wav |
| `rev_derretido.wav` | derretido (N03) | oga_agua_corriendo_loop.ogg |
| `rev_mecha.wav` | mecha (N04) | oga_fuego_crepita_loop.wav |
| `rev_brasero_linde_resuelto.wav` | brasero_linde_resuelto (N14) | bookPlace2.ogg, metalLatch.ogg |
| `rev_objetivo_cumplido.wav` | objetivo_cumplido (P08) | bookPlace1.ogg |
| `sn_rev_placa_hunde.wav` | placa_hunde (R12) | MECHLtch_Click Deep Mechanism Latch Button Nearfield Thunk 02_ESM_HDLM.wav |
| `rev_placa_hunde_respaldo.wav` | respaldo de placa_hunde | placa_hunde.wav |
| `rev_compuerta_baja.wav` | compuerta_baja (S10) | arrastre_piedra_loop.wav |
| `rev_mecanismo_asienta.wav` | mecanismo_asienta (R12) | bookPlace2.ogg |
| `rev_compuerta_tope.wav` | compuerta_tope (S10) | kenney_golpe_piedra_0.ogg |
| `sn_rev_aviso_arma.wav` | aviso_arma (R03) | WOODFric_Wood Shaker Microphone Head Roll Table Alternate Grainy 05_ESM_HDGM.wav |
| `rev_aviso_arma_respaldo.wav` | respaldo de aviso_arma | aviso_ataque.wav |
| `sn_rev_aviso_arco.wav` | aviso_arco (R04) | sn_arco_carga_0.ogg |
| `rev_aviso_arco_respaldo.wav` | respaldo de aviso_arco | arco.wav |
| `lc_rev_aviso_naturaleza.wav` | aviso_naturaleza (R05) | lc_raices_brotan_1.ogg |
| `rev_aviso_rayo.wav` | aviso_rayo (R05) | oga_descarga_chasquidos.wav |
| `lc_rev_esquiva_perfecta.wav` | esquiva_perfecta (R02) | wind_spell_cast_air_short_whoosh_01.ogg |
| `lc_rev_chaman_barrera.wav` | chaman_barrera (S06) | lc_raices_brotan_1.ogg |
| `sn_rev_veneno_flecha_sale.wav` | veneno_flecha_sale (N11) | lc_viento_0.ogg, sn_limo_golpe_0.ogg |
| `rev_veneno_flecha_sale_respaldo.wav` | respaldo de veneno_flecha_sale | lc_viento_0.ogg |
| `sn_rev_chaman_cura.wav` | chaman_cura (N12) | sn_sintetizar_0.ogg |
| `rev_chaman_cura_respaldo.wav` | respaldo de chaman_cura | escudo_golpe.wav |
| `lc_rev_guardia_sube.wav` | guardia_sube (P01) | dark_spell_cast_force_energy_field_01.ogg |
| `lc_rev_guardia_baja.wav` | guardia_baja (P01) | dark_spell_cast_energy_wave_03.ogg |
| `lc_rev_guardia_perfecta.wav` | guardia_perfecta (P03) | dark_spell_cast_force_energy_field_02.ogg, wind_spell_cast_air_short_whoosh_01.ogg |
| `lc_rev_guardia_rota.wav` | guardia_rota (P04) | burbuja_rotura_sutil.wav, wind_spell_cast_air_short_whoosh_01.ogg |
| `lc_rev_infusion_fin.wav` | infusion_fin (P05) | Holy_spell_heal_dust_cast_evolving_01.ogg |
| `sn_rev_veneno_entra.wav` | veneno_entra (P06) | sn_hundido_burbujas_0.ogg |
| `rev_veneno_entra_respaldo.wav` | respaldo de veneno_entra | hundido_burbujas.wav |
| `rev_veneno_lavado.wav` | veneno_lavado (P07) | oga_agua_corriendo_loop.ogg |
| `sn_rev_nivel_completado.wav` | nivel_completado (P09) | UIMisc_Kalimba 3 Up_CB Sounddesign_APPlicable Sounds.wav, bookPlace3.ogg |
| `rev_nivel_completado_respaldo.wav` | respaldo de nivel_completado | bookPlace3.ogg, logro_fanfarria.wav |
| `rev_coger_agarre.wav` | coger_agarre (N07) | clothBelt.ogg |
| `rev_coger_apoyo.wav` | coger_apoyo (N07) | escudo_madera_golpe_0.wav |
| `rev_losas_suben.wav` | losas_suben (N09) | arrastre_piedra_loop.wav |
| `rev_losas_asientan.wav` | losas_asientan (N09) | kenney_golpe_piedra_1.ogg |
| `lc_rev_flotador_entra.wav` | flotador_entra (N10) | lc_salpicadura_1.ogg |
| `rev_pinchos_aviso.wav` | pinchos_aviso (H01) | metalLatch.ogg |
| `rev_pinchos_salida.wav` | pinchos_salida (H01) | knifeSlice.ogg |
| `rev_prensa_baja.wav` | prensa_baja (H02) | arrastre_piedra_loop.wav |
| `rev_prensa_golpe.wav` | prensa_golpe (H02) | kenney_golpe_piedra_1.ogg |
| `sn_rev_mazo_inicia.wav` | mazo_inicia (H03) | METLMisc_Metal, Slow Whoosh, Rattle, Pass By x4 01_344 Audio_Elemental Palette Designed Vol 1.wav |
| `rev_mazo_inicia_respaldo.wav` | respaldo de mazo_inicia | knifeSlice2.ogg |
| `rev_roca_rueda.wav` | roca_rueda (H04) | arrastre_piedra_loop.wav |
| `rev_roca_choca.wav` | roca_choca (H04) | kenney_golpe_piedra_0.ogg |
| `lc_rev_balsa_flota.wav` | balsa_flota (H05) | lc_salpicadura_1.ogg |
| `rev_balsa_atraca.wav` | balsa_atraca (H05) | escudo_madera_golpe_0.wav |
| `sn_rev_tinaja_rompe.wav` | tinaja_rompe (H06) | GLASMvmt_Whoosh Glass Crystal Fragments Sharp Shards Dry 05_ESM_EMWI.wav, lc_salpicadura_1.ogg |
| `rev_tinaja_rompe_respaldo.wav` | respaldo de tinaja_rompe | lc_salpicadura_1.ogg |
| `rev_cuerda_rompe.wav` | cuerda_rompe (H07) | cloth4.ogg, creak1.ogg |
| `sn_rev_molino_eje.wav` | molino_eje (H08) | WOODFric_Wood Shaker Microphone Head Roll Table Alternate Grainy 05_ESM_HDGM.wav |
| `rev_molino_eje_respaldo.wav` | respaldo de molino_eje | arrastre_piedra_loop.wav |
| `rev_nexo_cambia.wav` | nexo_cambia (H09) | oga_descarga_chasquidos.wav |
| `rev_nivel_agua_toca.wav` | nivel_agua_toca (H10) | metalLatch.ogg |
| `rev_tronco_cruje.wav` | tronco_cruje (H12) | creak3.ogg |
| `lc_rev_tronco_agua.wav` | tronco_agua (H12) | lc_salpicadura_1.ogg |
| `lc_rev_puente_raices_crece.wav` | puente_raices_crece (H13) | lc_raices_brotan_1.ogg |
| `rev_receptor_rearme.wav` | receptor_rearme (H14) | bookPlace2.ogg |
| `rev_panal_cae.wav` | panal_cae (H15) | clothBelt.ogg, dropLeather.ogg |
| `rev_nido_sacude.wav` | nido_sacude (H16) | cloth1.ogg, oga_paso_hojas_0.ogg |
| `rev_mamoa_losa.wav` | mamoa_losa (H17) | kenney_golpe_piedra_1.ogg |
| `sn_rev_respiradero_sopla.wav` | respiradero_sopla (H18) | sn_viento_impacto_a.wav |
| `rev_respiradero_sopla_respaldo.wav` | respaldo de respiradero_sopla | elem_viento.wav |
| `rev_atril_presta.wav` | atril_presta (H19) | bookFlip2.ogg |
| `lc_rev_recipiente_cae.wav` | recipiente_cae (R15) | lc_salpicadura_1.ogg, metalPot1.ogg |
| `sn_rev_bolsa_registrar.wav` | bolsa_registrar (R15) | CLOTHFlp_Action Inventory Open Flip Cloth Canvas Bag Slide Light 02_ESM_FG2.wav |
| `rev_bolsa_registrar_respaldo.wav` | respaldo de bolsa_registrar | kenney_bolsa_tela.ogg |
| `sn_rev_amb_cueva_espaciado.wav` | amb_cueva_espaciado (S22) | sn_amb_cueva_0.ogg |
| `rev_amb_cueva_espaciado_respaldo.wav` | respaldo de amb_cueva_espaciado | amb_cueva_loop.wav |

## Tapadera del goblin (27/12/2026)

- `tapadera_golpe_0..1`, `tapadera_bote_0`, `tapadera_tic_0..2`, `tapadera_para_0..1` y `tapadera_coge`: recortes filtrados (≤3,6 kHz) de `metalPot1`, `impactPlate_medium_001/002`, `impactTin_medium_000/002/004` e `impactPlate_light_000`, Kenney, CC0 (en `audio/fuentes`). Guion: `herramientas/gen_sfx_tapadera.gd`. En git. Falta que Pablo los escuche.
