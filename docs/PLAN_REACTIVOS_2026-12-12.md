# Elementos reactivos: qué requiere revisión y plan de mejora

> **HISTÓRICO (27/12/2026).** Documento de su fecha: describe el proyecto como era entonces y puede contradecir lo de hoy. Lo que vale está en `docs/DECISIONES_VIGENTES.md` y en el código. Se conserva porque el código lo cita como origen de sus decisiones.

12/12/2026 · Pedido por Pablo (chat): «dime todos los elementos reactivos que requieren revisión, después prepara un plan de trabajo para mejorarlo».

Fuentes: hoja `Interactuables` y `reactivos_mapa` de `docs/BD_INTERACTUABLES.xlsx`, `nucleo/datos/reactivos_mapa.tsv`, los scripts de `objetos/`, `docs/REUTILIZAR_INTERACTUABLES_2026-12-07.md`, `docs/REVISION_ASSETS_PROVISIONALES_2026-12-08.md`, `docs/conceptos/montados/revision.json` y el tablero. **Es lectura de datos y de código: no se ha abierto Godot ni se ha cambiado nada del juego.**

## 1. Qué requiere revisión

### A. La hoja maestra no vale hoy como estado (113 filas)

- Las 113 filas dicen «En juego», `verificado = No (deducido)` y no tienen ninguna decisión de Pablo.
- 4 filas marcadas «cambio» desde el 3/11: `puerta` (leer la llave de la bolsa), `hierba` (desfasada: la tabla al segar ya está hecha), `alquimista`, `zona`.
- 28 filas vacías (sin familia, reacciones ni papeles), detectadas el 21/11. Reactivos de verdad: `balsa_3d`, `cofre_magico`, `lanzable_3d`, `mamoa_3d`, `respiradero_3d`, `trampa_dragon_3d`, `trampa_flechas_3d`, `trampa_pared_3d`, `flecha_trampa_3d`, `mineral_pulso`, `pulso_3d`, `animal_vivo`, `secuencia_cofre_legendario_3d`, `ceremonia_cofre_3d`. El resto son auxiliares o enemigos (`vfx_calidad_3d`, `brillo_pulso_3d`, `aviso_ataque_3d`, `limo_visual_3d`, `botin_goblin`…) y sobran en esta hoja.
- Desfasadas: `colmena` y `nido` dicen «primitivas» y ya tienen modelo.

### B. Reactivos que existen en el juego y no están en la hoja (unos 20)

`aguja_3d`, `atril_prestamo_3d`, `brasero_pack`, `columna_jefe_3d`, `cuerda_polea_3d`, `peso_colgante_3d`, `dragon_jefe_3d`, `jarron_cargado`, `tinaja_fragil_3d`, `puente_arde_3d`, `puente_barro_3d`, `puente_raices_3d`, `reactor_elemental_3d`, `secuencia_braseros_3d`, `mural_puzle_3d`, `sombra_pista_3d`, `tintero_savia_3d`, `vena_savia_3d`, `trampa_mecanica_ruinas`, `vagoneta_3d`, `rostro_giamonios_3d`, `acueducto_meshy`. Más las piezas nuevas de plantilla (`mecanismo`, embudo, surco, decantador, `arena_reactiva`).

### C. Reacciones declaradas y sin cerrar (`reactivos_mapa`: 9 «nuevo», 5 «cambio»)

| Pieza | Reacción | Problema |
|---|---|---|
| colmena, nido | viento | el viento no está en la demo |
| telaraña | hielo → seda | el hielo no está en la demo |
| lava | hielo → obsidiana | ídem |
| cristal resonante | rayo → cristal cargado | ídem |
| árbol | golpe (sacudir), fuego (chamuscado) | «nuevo»; el golpe F no lo usa nadie |
| seto, tronco, puerta y torre goblin | al arder, tirar tabla | «cambio» |
| geoda | deja polvo al explotar | «cambio» |
| jarrón, caja | botín por tabla de zona | «cambio» |
| cofre, puerta con llave | `tener.llave` y gastar la llave | «cambio» / «nuevo» |
| brasero, fogata | E = hoguera | «nuevo» (comprobar si ya está) |
| hierba | segar | hecho; falta anotarlo |

### D. Aspecto provisional

- De primitivas: atril de préstamo, lanzables en vuelo, marcas del jarrón cargado y del rompible, tinaja frágil, puente de raíces (zarcillos y hojas), mural de barro, dragón jefe (MS-473).
- Con modelo pero algo provisional: texturas de la losa del puente rúnico, disco del molino (MS-430).
- Deformaciones que chocan con «assets sin deformar»: tronco-puente, tronco del estanque, columna que cae, recolectable que rebrota (MS-482).
- El estilo común de packs no cubre los reactivos y no se han pasado las pruebas de quemado (MS-499).

### E. Esperan a Pablo

- MS-446: lista de reutilización (vías de la demo, atrezo rompible).
- MS-384: cinco recogibles nuevos.
- Playtest con piezas reactivas nuevas: MS-381, MS-289, MS-410, MS-413, MS-430; MS-476 (`arena_reactiva`).
- Laboratorio de conceptos, tanda `montados`: 62 puzles de concepto y 26 «en el juego» sin veredicto.

## 2. Plan de trabajo

| Fase | Qué | Necesita a Pablo |
|---|---|---|
| 1. Hoja al día | Fila para cada reactivo de B, rellenar las 14 vacías que son reactivos y sacar las auxiliares, corregir desfasadas. Comprobar cada fila contra su script y poner `verificado = Sí (código)`. Columna nueva `en_demo` y `via_demo` (fuego / agua / tierra / E / pulso). | No |
| 2. Matriz medida | Sala-muestrario con todos los reactivos y una prueba que lance fuego, agua, tierra, E y pulso a cada uno y anote qué pasa (cambia, da botín, no hace nada, da error). Sale la matriz real para la hoja `Interacciones` y la lista de reactivos mudos o rotos. Se reutiliza `muestrario_piezas_3d` y el contrato de `LabCombustionObjetos`. | No |
| 3. Revisión de Pablo en una sentada | Tanda `docs/conceptos/reactivos` en `LabRevisionConceptos`: una ficha por reactivo con su foto y lo que hace con cada elemento. Pablo marca Aceptado / A cambiar / Rechazado. Sustituye a repasar la hoja fila a fila (MS-27). | Sí |
| 4. Vías de la demo | Lo que salga aceptado de MS-446: colmena, nido y árbol con tierra, telaraña con agua, obsidiana con tierra. Cerrar las filas «cambio» de C (llave, geoda, tablas). | Veredicto de MS-446 |
| 5. Aspecto | Modelos de MS-473 por orden de lo que más se ve (lanzables y marcas, atril, tinaja, zarcillos, mural), quitar las deformaciones (MS-482) y pasar las pruebas de quemado con el estilo común (MS-499). | Revisar modelos |
| 6. Cierre | Prueba de regresión de la matriz (fase 2) en la batería, para que un reactivo nuevo sin fila o sin reacción haga fallar la prueba. | No |

Orden recomendado: 1 → 2 → 3, y después 4 y 5 según los veredictos. Las fases 1 y 2 no tocan el juego.
