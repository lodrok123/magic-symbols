# Tanda larga sin revisión (31/12/2026)

> Pablo, 31/12: «Prepara una tanda larga sin revisión.»
> Es la lista de trabajo que Claude puede hacer seguida, sin parar a preguntar. Sale de «Por hacer», de `tools/pruebas_cuarentena.txt` y de la Entrega I. **Hecha el 31/12, salvo el bloque D.** Pablo: «Lánzala entera / Hago los bloques A, B y C seguidos; las medidas, solo con la máquina libre».
> El estado de cada tarea se apunta en la columna «Estado» al cerrarla.

## 1. Qué entra y qué no

Entra una tarea si cumple las cuatro:

1. Tiene **una sola respuesta correcta**, y una prueba o una medida la confirma.
2. No cambia una regla, un número de combate, un puzle, un mapa retocado a mano ni el aspecto de nada.
3. Se deshace con un `git revert` de su commit.
4. No toca archivos que otra sesión tenga a medias.

## 2. Cómo se trabaja

- **Un commit por tarea**, solo con sus archivos (`tools\commit_mio.py`). **Sin push.**
- El código lo escribe un subagente Sonnet con encargo completo; el diagnóstico y la revisión, Opus.
- Antes de cada tarea, `git status` de sus archivos. Si otra sesión los tiene cambiados, la tarea **se salta** y se apunta; no se espera ni se mezcla.
- Cada arreglo lleva una prueba que falla sin él. Al quitar una prueba de la cuarentena, tiene que pasar dos veces seguidas.
- `prueba_compila` tras cada tarea con código; `tools\pruebas_rapidas.cmd` al cerrar los bloques A y B; `tools\pruebas_ruta.cmd` al final.
- **Una tarea se deja, sin insistir, si:** dos intentos no la arreglan, la causa resulta ser otra, o aparece una elección de gusto o de regla. En ese caso va a «Decide Pablo» con opciones y recomendación, y se pasa a la siguiente.
- Las pruebas no se aflojan. Nada se da por jugado.

## 3. La tanda

### Bloque A. Fallos del juego con causa conocida

| N.º | Tarjeta | Qué se hace | Hecho cuando | Estado |
|---|---|---|---|---|
| A1 | MS-1106 | `presentacion/realce_3d.gd`: `_quitar_todo` pasa a `_quitar` objetos ya borrados y da SCRIPT ERROR. Mirar antes si siguen vivos | Borrar un objeto resaltado no da errores | Hecho · `9b3d73e62` |
| A2 | MS-1133 | Torre de Hedra: la marca `gondtorre.gs_pozo.lleno` se guarda y nadie la lee. Al continuar, el pozo se monta lleno | Guardar arriba y continuar deja el pozo lleno y la reja abierta | Hecho · `836dd27d3`. Sin jugar |
| A3 | MS-824 | Los sonidos de los sellos y del libro nacen en (0,0,0) (`magia/grimorio.gd`, once llamadas; el libro y `reacciones_vfx_3d.gd`, por comprobar). Que suenen donde está la jugadora. No se toca el volumen | Medido: la fuente queda junto a la jugadora en la cueva y en un bosque | Ya estaba arreglado desde el 22/12; prueba nueva y un caso suelto · `aa418a133`. Sin escuchar |
| A4 | MS-823 | La Cueva de Terra Fina suena a bosque con pájaros: `piloto_cueva_gen.gd` deja la luz vacía y `AmbienteZona` cae en «bosque». Que use la zona de la maqueta, sin cambiar la luz | El tipo de ambiente en `TerrafinaC` es «cueva»; la luz, idéntica | Ya estaba arreglado desde el 22/12; lo vigila la misma prueba · `aa418a133` |
| A5 | MS-1094 | El texto de Carga dice +20 % y +25 %; el juego da ×1,69 y ×1,5. Corregir el texto con las constantes de `nucleo/sigils.gd` y que `prueba_textos_objetos` lo vigile | La prueba falla si texto y constante se separan | Hecho · `76bd2635a` |
| A6 | MS-1065 | Una flecha sola con Rebote se llama «larga» (`nucleo/nombre_hechizo.gd`) | `prueba_nombre_hechizo` fuera de la cuarentena | Hecho · `93ca9b46c` |
| A7 | MS-1065 | El toque de fuego enseña costes distintos según dónde se mire. Mandar en todos el que se cobra en partida | `prueba_construccion_unica` fuera de la cuarentena | Hecho · `fc79b39b7` |
| A8 | MS-1069 | `String(null)` cuando el nivel no tiene estilo: `brasero_pack.gd:62`, `runas_gastadas_3d.gd:55` y `puzle_piezas.gd:1657`. La de `cuestas_3d.gd:407` espera: el archivo está ocupado | Montar las tres piezas sin estilo no da errores | Hecho · `2cd0cdfef` y `9d02918fd` |
| A9 | MS-1067 | La pantalla de muerte vuelve a reaparecer a la jugadora sin mirar si ya está viva | Prueba nueva: si ya vive, no la mueve | Hecho · `b2d8a63f7` |
| A10 | MS-1067 | Pallozas de Sumicio: `_ajustar_mango` mide a veces un nodo que aún no está en el árbol | `prueba_encargo_marimanta`, cinco pasadas sin errores | Hecho · `c288cb553`, con otro fallo de la misma familia al salir del nivel |
| A11 | MS-1065 | La losa de tierra viaja y deja atrás a la jugadora: el retroceso de lanzar la saca de la casilla (`magia/losa_montada.gd`) | `prueba_tierra_losa` fuera de la cuarentena | Hecho · `dc6e98b67`. Sin jugar |
| A12 | MS-841 | Mecha del barril pequeño: 2,3 s con «sensación» encendida y 4,4 s apagada. Primero la causa. Un ajuste de aspecto no puede cambiar una regla | La mecha dura 4,4 s en los dos casos, o queda la causa escrita | El juego estaba bien (4,40 s en los dos casos): fallaba la prueba, arreglada el 22/12 |

### Bloque B. Pruebas y herramientas

| N.º | Tarjeta | Qué se hace | Hecho cuando | Estado |
|---|---|---|---|---|
| B1 | MS-1069 | `pruebas.cmd` y `prueba_una.cmd` no entienden «ERRORES ESPERADOS», y `prueba_una.cmd` no mira el código de salida | `prueba_guardado_cierre` sale bien en los dos | Hecho · `d5f97aa5d` |
| B2 | MS-1069 | `prueba_afinidades` reescribe `docs/SINTESIS_ELEMENTAL.md` al pasar. Que compare; escribir, solo si se le pide | Pasarla no cambia ningún archivo | Hecho · `2a71610cd`. Sigue en rojo por el ámbar, el huevo y el huevo asado (MS-1066) |
| B3 | MS-1069 | El comprobador de puzles de agua confunde una pieza llamada «trampa» con la orden «trampa» | `rg_pasillo_prestado` se lee bien; lo que quede de `prueba_soluciones_ruinas`, con su causa | Hecho · `6131c81f3`. De `prueba_soluciones_ruinas` quedan tres casos de sala, con su causa en la cuarentena |
| B4 | MS-1096 | `prueba_bloque_c` cuenta como nuevas las flechas de la ráfaga anterior | 0 fallos, contando solo las nuevas | Ya estaba arreglada desde el 27/12 |
| B5 | MS-1115 | Tres plantillas mal escritas: `gs_horno`, `gs_lagar` y `tierra_rocas_sima`. En `gm_molino` y `gs_cebo` hay piezas sobre un muro: solo diagnóstico | `comprobar_plantillas` baja de 5 errores a 2 o menos | Hecho · `9d5897353`. Bajan de 5 a 2 |
| B6 | MS-1136 | `prueba_cast_fase_a`: al apuntar no entra en `modo_lanzar`. Buscar desde qué commit | Arreglada, o causa y commit apuntados | Hecho · `53c2f117a`. El juego estaba bien |
| B7 | MS-1108 | `prueba_marcha_animales`: loberno, canouro y goblin no patrullan. Primera sospecha, sin comprobar: el dormido de enemigos lejanos | Arreglada, o causa apuntada | Ya estaba arreglada desde el 27/12 |
| B8 | MS-1121 | El banco de pruebas no quema la pasarela de raíces y el juego sí. Arreglar el banco | `comprobar_puzles_agua -- gt_vigas` coincide con lo que Pablo vio | Hecho · `2aa88b76b` |
| B9 | MS-1070 | Poner al día las seis pruebas que miden reglas ya cambiadas (`escenario_coca_lago`, `escenario_matriz_reactivos`, `escenario_puzles_fuego_tanda2`, `prueba_bloque_b5_c3`, `prueba_generador_ui`, `prueba_rendimiento_rutas`). Un commit cada una | Cada una mide la regla de hoy y sale de la cuarentena | Hechas las seis: `9859cf8f5`, `aef468acb`, `674082316`, `9a0be0696`, `f0c9a99f4` y `b2ea06ee7`. La del fuego destapó un fallo del juego, arreglado: un muro no paraba al dragón con un seto detrás |
| B10 | MS-855 | `prueba_nivel_ruta` ya mira que se llega a cada salida. Falta que **no** se llegue antes de tiempo (muralla, tronco del puesto, umbral de Gondemunde) | Abrir una de esas puertas a propósito hace fallar la prueba | Hecho · `3b075926d`: nueve salidas de seis niveles |
| B11 | MS-858 | Registro de partida: apuntar qué rompió un muro agrietado y el uso de palancas con E | Los dos eventos salen en el registro y en `metricas_partida.py` | Hecho · `fe837dc9b` |
| B12 | MS-1024 | La medición de combinaciones de hechizos vive en una carpeta temporal. Pasarla a `herramientas/` con su comando | Se repite con una orden. Si el guion temporal ya no está, se dice y se rehace solo la primera versión | Hecho · `3acd7c078`. Probado con una muestra; la medición entera, sin lanzar |

### Bloque C. Papeles

| N.º | Tarjeta | Qué se hace | Hecho cuando | Estado |
|---|---|---|---|---|
| C1 | MS-1071 | `tools\probar_final_ruta.cmd` arranca en una sala vieja y `tools\probar_ruta_demo.cmd` en el tutorial. Que arranquen donde dice `RUTA_DEMO.md` | Cada uno abre su nivel | Hecho · `159eefbee`. Sin abrir |
| C2 | MS-1071 | Comentarios de código y `PROMPTS_*.md` que citan documentos retirados. Solo comentarios; `niveles.gd` espera, está ocupado | Ninguna cita a un documento que no existe en los archivos tocados | Hecho · `27bbed6d9` y `80e2ab268` |
| C3 | MS-1098 | Notas de `b2_farol_ruina` y `buscar_farol_movil` que dan la flecha a 3 casillas (son 4), y la recomendación «probar» de la noria, que el laboratorio no entiende | Notas corregidas. Que el farol se encienda sin Buscar es un fallo de puzle: a «Decide Pablo» | Hecho · `c2edc8753` |
| C4 | I-9 | Propuesta de reparto del tablero por entregas (I a VIII o «Después de la demo») en un documento. **No se mueve ninguna tarjeta** | Toda tarjeta de «Para probar», «Para revisar» y «Por hacer» tiene propuesta | Hecho · `d841ac093`: [propuesta](PROPUESTA_TABLERO_POR_ENTREGAS_2026-12-31.md) |

### Bloque D. Medidas, solo con la máquina libre

Se hace el último y **solo si no hay otro Godot abierto ni otra sesión trabajando**; si no, se salta entero, porque la medida del 20/12 ya salió contaminada por eso. Abre ventanas en la pantalla. Mide y apunta: no optimiza nada.

| N.º | Tarjeta | Qué se mide | Estado |
|---|---|---|---|
| D1 | MS-856 | Tirones de la ruta andando, nivel a nivel | Saltada: había otra sesión con Godot abierto |
| D2 | MS-843, MS-845 | Primer haz de la partida y el fotograma lento de cada hechizo | Saltada, por lo mismo |
| D3 | MS-818, MS-849 | GPU de las salas de cuestas y de los tres subniveles de Gondemunde | Saltada, por lo mismo |

## 4. Orden

A1 a A10, B1 a B8, A11 y A12, B9 a B12, C y D. Primero lo corto y seguro. Las dos con más incógnita del bloque A van después de tener las herramientas arregladas.

## 5. Lo que se queda fuera, y por qué

| Qué | Por qué |
|---|---|
| Gatipedros de Terra Fina (MS-1127) | Los monta ahora mismo la sesión «Plan de acción de la demo» |
| Cueva de Terra Fina, mapa incluido (MS-822, la palanca de la vagoneta) | Pablo la está ajustando |
| Bosque 01: enganches y muros invisibles (MS-826, MS-827, MS-1004) | Horneado para el ajuste fino de Pablo, y su mapa tiene cambios sin confirmar |
| Canouro, puesto de Leonardo y `fraga_cailiag.gd` (MS-1089, MS-833, MS-820, MS-988) | Archivos a medias de otra sesión |
| Tope de espera al viajar (MS-873), inspector de seto y agua (MS-1066), glifo «flecha» del hechizo vivo (MS-1065) | `niveles.gd`, `reactivo_reaccion.gd` y `hechizo_vivo_materia.gd` están ocupados. Entran cuando se confirmen |
| Prendas bordadas, ámbar en la síntesis, iconos y textos que faltan (MS-1066) | Piden criterio: encaje de la ropa, efecto del ámbar, arte y redacción |
| Foto de recetas del muro (MS-1100) | El commit que cambió la geometría se declara «a medias»; regrabarla daría por bueno lo que falta |
| `output/.gdignore` y la capucha (MS-854) | Hay que reimportar sin ninguna otra sesión abierta |
| Todo «Decide Pablo», los puzles nuevos y el balance | Son decisiones suyas |

## 6. Qué recibe Pablo al acabar

- Un resumen corto: hecho, saltado y dejado, con el commit de cada tarea.
- Lo que se nota jugando, que es poco: los sonidos del libro y de los sellos se oyen, la cueva deja de sonar a bosque, el pozo sigue lleno al continuar, la losa la lleva encima y algunos textos y nombres cambian. Todo irá como **sin jugar**, en una sola tarjeta de «Para probar».
- Las dudas que hayan salido, juntas en «Decide Pablo».
