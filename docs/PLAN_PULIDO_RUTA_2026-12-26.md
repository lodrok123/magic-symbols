# Plan de la ruta de la demo (26/12/2026, segunda versión)

> **Aviso (26/12, al unir las ramas):** este plan se escribió sobre el `main` antiguo. La ruta vigente es la del 24/12 ([RUTA_DEMO.md](RUTA_DEMO.md)): ya existen el puesto de Leonardo, la cueva del Canouro nueva, Gondemunde y el tránsito al pantano, así que §2, §4 (A7 a A11) y §9 (A4, A5 y P2) hay que rehacerlos. De §9 están en el juego A1, A2, A3, A6 y A12.

> **Superado en parte (26/12, por la tarde).** Se escribió sobre `main` (24/12) sin ver `demo/puzles-por-bioma`, donde Gondemunde ya se juega y la ruta ya sigue casi este orden. Al unir las dos ramas
> **manda la de la demo**: la ruta es la de [RUTA_DEMO.md](RUTA_DEMO.md). De lo hecho aquí (§9) queda el **tercer hueco** (la ceremonia del cofre del jefe de la cueva) y los textos de laboratorio ocultos;
> los cambios de la ruta, de los mapas y del kit de partida de este plan **no** están. Las decisiones de Pablo del §1 siguen valiendo. La grafía es **Gondemunde**.

Sustituye a la primera versión del mismo día, tras las decisiones de Pablo del 26/12. **Hechos A1 a A6 y A12** el mismo día (§9). Lo demás es plan.

## 1. Lo decidido por Pablo el 26/12

- «La demo lleva agua justo después de vencer al canouro, te lo enseña Marimanta.» Sustituye al «sin sello de agua» del 17/12.
- Sobre el agua, después: «Lo haría de vuelta a la torre, así cada elemento se adquiere en una torre (Hedra y Verde)». El agua se gana en la **Torre Verde**. Y después: «Hedra es la torre que hay en Goundemounde. Vamos a intentar dar los primeros 4 elementos rápido». Y por último: «Hedra no está implementado. Viento se dará en la **torre azul**, fuera de la demo».
- El guardabosques (Leonardo) **está muerto** en la demo.
- «El tercer hueco de glifo se obtendrá al vencer al elemental, es su recompensa; deberá aparecer un cofre legendario con una animación acorde de que aparezca el tercer glifo en el grimorio.»
- Orden: **Cueva de Terra Fina → Bosque 01 y 02 → misión del biosbardo → acceso a Bosque 03 → Leonardo y Canouro → Terra Fina → acceso a las ruinas Goundemounde → Ruinas 02 y pantano.**
- Opcional: **cementerio mouro** y **lago de la Coca**.

- «Si, el Bosque 02 sin el Elemental. Los jefes ahora mismo son el Elemental del bosque (Xigantón) y el Canouro.» La demo tiene **dos jefes**.

Cómo se ha leído lo que no estaba escrito (corregir si no es así):

- «El elemental» es el jefe de la **cueva** (decisión del 17/12: 2 huecos y el elemental da el tercero).
- «Bosque 03» es el bosque del guardabosques, hoy `BosqueCabana`.
- «Goundemounde» es Ruinas 01. El nombre no aparece en ningún archivo del proyecto: confirmar cómo se escribe.
- La tierra se gana en Hedra: cuadra con la decisión del 17/12 (la tierra, en las ruinas) y con un elemento por torre.
- La demo lleva **tres elementos: fuego, agua y tierra**, como desde el 18/11. El cuarto, el viento, llega después de la demo.

## 2. La ruta y lo que hay de cada tramo

Fuente de las fichas: `docs/MAPA CONCEPTUAL DEMO.xlsx`, hojas ZONAS y PROPUESTA NIVELES.

| # | Tramo | Se gana | Qué hay hoy | Qué falta |
|---|---|---|---|---|
| 1 | Cueva de Terra Fina | haz, **tercer hueco** | En la ruta (`CuevaTerrafinaPrototipo01`), con el cofre del hueco | Playtest con la máquina |
| 2 | Bosque 01 | muro, rebote | En la ruta (`Bosque01Prototipo01`), jugado y horneado | — |
| 3 | Bosque 02 + biosbardo | paso a Bosque 03 | Acortado el 26/12: quedan los tres lobernos del foxo. El apostadero, la nota y el portón funcionan | Que la misión se cuente (A8) |
| 4 | Bosque 03, Leonardo | grimorio de Leonardo, suelo | Nivel y cabaña hechos, con una guardabosques **viva** | Cambiarla por su historia (A9) |
| 5 | Canouro | — | Jefe con fases, hecho | Rótulos (A3), playtest |
| 6 | Torre Verde, Marimanta | **agua** | Sumicio, Torre, audiencia y cofre de agua hechos | Cambiar cuándo pasa (A10) |
| 7 | Terra Fina | acceso a las ruinas | Dos mapas: el tutorial (`TerraFina`) y un prototipo de ciudad (`TerraFinaCiudad`). | Elegir uno, quién te da el acceso, la puerta |
| 8 | Ruinas Goundemounde (01), torre de Hedra | tierra | Ningún nivel, ni la torre. 121 plantillas de puzle de ruinas, **11 aceptadas**. El gólem existe como enemigo | El nivel (12 puzles en la ficha) y el gólem como jefe (decisión del 3/12) |
| 9 | Ruinas 02 | posición, permanencia | Ningún nivel | El nivel |
| 10 | Pantano | **final de la demo** | Un mapa de muestra sin puzles; 2 plantillas aceptadas | Todo, incluido cómo acaba. La ficha dice «por definir» |
| Op. | Cementerio mouro | perforar | Ningún nivel. La Santa Compaña y el mouro existen como enemigos | El nivel |
| Op. | Lago de la Coca | vida | Tres salas de prueba y el combate montado | Enlazarlo y la viajera mouro |

**Recomendación: dos actos.** El acto 1 (tramos 1 a 6) está casi todo construido y tiene final propio: vences al Canouro, Marimanta te enseña el agua, fin. El acto 2 (7 a 10) es **más trabajo que todo lo que queda del acto 1**: dos niveles de ruinas y un pantano que no existen. Conviene cerrar el acto 1 como demo jugable antes de abrir el 2.

### 2.1 Los elementos, rápido

| Elemento | Dónde | Cuándo |
|---|---|---|
| Fuego | Terra Fina, por historia | Desde el principio |
| Agua | Torre Verde | Al volver del Canouro |
| Tierra | Torre de Hedra, **sin hacer** | Propuesta: al llegar a Goundemounde, no al final como decía la ficha |
| Viento | Torre azul | **Fuera de la demo** |

**El tramo lento es fuego → agua:** cueva, dos bosques, Bosque 03 y un jefe con un solo elemento. Propuesta para acortarlo sin cambiar el orden, sin confirmar:

- **Bosque 02 corto: hecho** (26/12). Biosbardo, notas y portón, sin campamento ni segundo Elemental. Un sendero directo sustituye al lazo que pasaba por ellos.
- **Bosque 03 corto**: notas, cabaña y Canouro. Sus puzles de agua y tierra salen o quedan para la vuelta.

## 3. Lo que este orden arregla solo

- **El grimorio.** Hoy Mid llega a Sumicio con el Grimorio del Guardabosques sin haberlo encontrado. Ahora sale de la cabaña de Leonardo.
- **La audiencia de Marimanta ya está escrita para este momento.** Habla de la muerte de Leonardo, del Canouro y de la prueba del Biosbardo, tres cosas que ahora Mid ya habrá vivido.
- **Los puzles de agua de Bosque 02 no estorban.** Se ven a la ida y se resuelven a la vuelta, como decía la ficha del 28/11. Comprobado: Bosque 02 y el Guardabosques se cruzan enteros sin abrir nada que pida agua o tierra (§7).

## 4. Fase A · Acto 1, sin máquina

Por orden. Tamaño: P = pequeño, M = medio, G = grande.

| # | Qué | Detalle | Listo cuando | Tam. |
|---|---|---|---|---|
| A1 ✔ | Textos de laboratorio en la cueva | «MODO A persecución · fov 55°…» y «LUZ 1…» encima de la vida y la tinta ([foto](capturas/plan_pulido_ruta_2026-12-26/01_cueva_textos_de_laboratorio.jpg)). `lab_camara_perspectiva_3d.gd`, `cueva_terrafina_luz.gd` | No sale ninguno en la ruta | P |
| A2 ✔ | Teclas de prueba vivas | En la cueva, Ctrl+1…7 teletransporta y Alt+número cambia la luz: no miran `Repertoire.teclas_de_prueba()` | Calladas, y comprobado en `prueba_teclas_demo` | P |
| A3 ✔ | Rótulos del Canouro | Se presenta como «PtCanouroJefe», con un texto de prueba en la esquina ([foto](capturas/plan_pulido_ruta_2026-12-26/02_canouro_nombre_de_archivo.jpg)) | «La cueva del Canouro» y sin texto de esquina | P |
| A4 ✔ | Los dos prototipos, en la ruta | Ensayado en una copia: `prueba_ruta_demo` 48 OK. `Niveles` (`NIVEL_INICIAL`, `RUTA_DEMO`, `KIT_COMO_RUTA`), las salidas de la cueva y de Bosque 02, las dos recetas y `RUTA_DEMO.md`. La escena horneada de Bosque 01 no se toca | La ruta pasa por ellos, ida y vuelta | M |
| A5 ✔ | Hechizos y rótulos | `HECHIZOS_RUTA` da de salida fuego, agua y tierra con cinco glifos: debe empezar con fuego y flecha. Los rótulos dicen «(prototipo 16/12)» o cuentan la solución del puzle | Cada hechizo se gana donde dice §2 | P |
| A6 ✔ | **El tercer hueco** | Ver §5 | Se sale de la cueva con 3 huecos justos y se ve entrar en el grimorio | M |
| A7 | El orden nuevo | El camino ya existe: Bosque 02 sale ante la empalizada de Sumicio, y la salida a Bosque 03 está fuera, a unas 4 casillas. Propuesta: a la ida la cancela no se abre (comprobar que la Torre Verde se vea desde fuera); con el grimorio de Leonardo, sí. Falta esa condición en la cancela, que el Canouro deje de cerrar la demo (`FinDemo`) y una salida de su cueva de vuelta a Sumicio. El fin provisional va tras el agua | `prueba_ruta_demo` recorre el orden nuevo | M |
| A8 | **La misión del biosbardo** | Hoy: enciendes un farol, sale un cofre con 15 de oro y el portón se abre. No hay guardia, ni texto, ni misión en el diario. La ficha: los guardias se ríen de ti y te mandan a buscar un biosbardo, que es una broma suya; las notas de Bosque 02 te abren el paso | Se entiende qué buscas, por qué y quién se ríe | M |
| A9 | **Leonardo** | Fuera la guardabosques viva. Notas por Bosque 02 y 03; la última, con su cuerpo, la llave de la cabaña y su grimorio. Hay que preparar ahí al Canouro: hoy la cabaña no lo menciona. Concepto de notas ya hecho: `CONCEPTO_NOTAS_CUADERNO_2026-11-20.md` | Quien juega sabe quién era y a qué se enfrenta | M |
| A10 | **Marimanta y el agua** | El agua se da en la audiencia, no tras el encargo del mapa, el helecho y el nido. El encargo se queda sin premio: pasa a opcional con otro, o sale | Vencer al Canouro lleva al agua sin rodeos | M |
| A11 | Puzles que pasan a la vuelta | De agua: `lugar_muino_ribera`, `riega_pulsador` y `dos_riegos` en Bosque 02, `braseros_orden` en Bosque 03. De tierra: `escondite_muro` y `estatuas_sellos`. Que se vea que aún no toca. | Ninguno parece roto a la ida | P |
| A12 ✔ | La prueba de la ruta | `prueba_ruta_demo` da 48 OK aunque pasen A1, A3 y A6 | Falla con texto de laboratorio, nombres de archivo o huecos que no cuadran | P |

A1, A2 y A3 valen pase lo que pase con el resto.

## 5. A6 en detalle: el tercer hueco

**Lo que había** (arreglado el 26/12). El cofre legendario del jefe de la cueva existe y ya lleva el engarce. Falla en tres cosas:

1. **El hueco llega antes que el cofre, y llegan demasiados.** La tabla de botín del Elemental (`botin_tablas.tsv`) también da un engarce, siempre. Calculado con el código del juego: 2 al empezar, 3 al recoger el botín del cuerpo, **4 al abrir el cofre**. Y como Bosque 02 repite el mismo jefe, **5** al vencerlo.
2. **El cofre presenta otra cosa.** La ceremonia enseña lo primero de la lista, que es el fragmento de savia. El engarce sale en una línea de texto, y no tiene icono.
3. **El libro no se abre.** `ceremonia_cofre_3d.gd` solo saca el grimorio cuando el cofre da un glifo.

**Lo que hace ahora**, con la ceremonia aprobada del cofre legendario como base (`COFRE_LEGENDARIO_GUION_B2.md`):

1. Cae el Elemental y aparece el cofre. Su cuerpo ya no da engarce.
2. Tiembla, estalla la luz y sube el **engarce dorado**.
3. El grimorio se abre por el círculo del conjuro: dos huecos encendidos y el sitio del tercero vacío.
4. El tercer hueco se dibuja a trazo en la página y el engarce vuela hasta encajar en él, con destello.
5. «Tercer hueco de glifo» y Continuar. La primera vez que se abre el libro después, ese hueco late una vez.

El libro 3D ya sabe escribir trazos (`GrimorioArticulado3D`), así que no hace falta otro sistema. La savia se queda en el cofre y se anuncia después: el 17/12 pediste que se viera ella y no el oro.

El engarce no tiene arte propio: se dibuja por código (`presentacion/hueco_grimorio.gd`). Falta la máquina para afinar luz y ritmo.

## 6. Preguntas abiertas

| # | Pregunta | Recomiendo |
|---|---|---|
| P4 | ¿Cómo se vuelve de Sumicio a Terra Fina? Son dos bosques y la cueva andando | Volver por Bosque 02, por sus puzles de agua, y de ahí un atajo |
| P5 | ¿Cómo acaba la demo en el pantano? | Decidirlo con el acto 1 jugado |

Ninguna frena el acto 1.

Cerradas el 26/12: Bosque 02 va sin el Elemental, y con él salen `buscar` y su puzle (P2 y P3); el agua se enseña en la Torre Verde, a la vuelta del Canouro; Hedra está en Goundemounde; el viento se da en la torre azul, fuera de la demo.

## 7. Fase B · El día que llegue la máquina

**B0 · Montarla.** Sin esto la ruta se ve incompleta: packs de `arte/` (`lostcave`, `pure_nature`, `stylescape`, `stylescape_hd`, `fantasy_env`, `sh_assets`, `vfx_curso`), sonidos `audio/sn_*`, `export_presets.cfg`, las plantillas de exportación de Godot 4.7.2, `tools/godot_local.txt` y el tablero. **Asegurar ya dónde está la copia.** No se pueden subir a este repositorio: `CONTEXTO.md` lo da como privado, pero GitHub lo muestra **público**.

1. **Medir antes de tocar** (`tools\medir_rendimiento_demo.cmd`). Primer candidato: el tirón del agua en Bosque 02, 40 ms cada 5 fotogramas el 13/12; no he visto un arreglo en git.
2. **Jugar el acto 1 de una vez.** No consta que la ruta entera se haya jugado nunca.
3. **Elegir una sola cámara.** Hoy alternan: cueva y Canouro en perspectiva, bosques en ortográfica. Antes de retocar decorado.
4. **Pulir por nivel:** cueva (es la primera impresión), Canouro (no consta ningún playtest suyo), Bosque 02 (12 de sus 14 plantillas de puzle no están aceptadas), Bosque 03, Sumicio y Bosque 01.
5. **Entre niveles:** cargas de 15 a 20 s medidas el 13/12, y saltos de luz, sonido y cámara.
6. **Exportar y probar el `.exe`** fuera del editor.

**Qué no pulir todavía:** `Cueva_Terrafina` y `BosqueProto01`, que salen de la ruta; el decorado de Bosque 02 y 03 antes de elegir cámara; más VFX o física, parados desde el 16/12.

## 8. Qué se ha comprobado y cómo

Godot 4.7.2 en la nube, sin gráfica y **sin los packs**, en una copia temporal.

| Prueba | Resultado |
|---|---|
| Bosque 02 y Guardabosques, andados sin abrir nada que pida agua o tierra (variante temporal de `prueba_camino_transitable`) | Se llega a todas las salidas, cofres y claros. También sin resolver **ningún** puzle, salvo el portón: hoy ninguno corta el paso |
| Huecos que dan el cuerpo del Elemental y el cofre (guion temporal, con las tablas del juego) | 2 → 3 → 4, y 5 con el de Bosque 02. No se ha jugado el combate |
| `prueba_ruta_demo`, ruta actual y ensayo de A4 | 48 OK, 0 fallos, las dos veces. Solo viaja por las salidas |
| `prueba_partida_menu` · `prueba_encargo_marimanta` · `prueba_canouro_jefe_fases` · `prueba_huecos_ruta` | 125, 28, 23 y 9 OK, 0 fallos |
| `prueba_bosque01_prototipo` | 31 OK, **2 fallos** por piezas sin montar; lo atribuyo a los packs que faltan |

El rendimiento no se ha medido. El orden nuevo (A7) no se ha ensayado.

## 9. Hecho el 26/12, tras el sí de Pablo

| # | Qué cambió |
|---|---|
| A1, A2 | La cueva ya no enseña los textos de cámara y luz ni responde a Ctrl+número, Alt+número o Alt+flechas. Vuelven con `Repertoire.DEPURACION_EN_DEMO = true` |
| A3 | «La cueva del Canouro», sin texto de esquina |
| A4 | La ruta pasa por los dos prototipos, ida y vuelta. La boca inicial de la cueva, que llevaba a Sumicio, queda cerrada |
| A5 | Se empieza con fuego y flecha. Los rótulos ya no llevan nombres de archivo ni la solución de los puzles; los dos bosques son «La Fraga de Cailiag» |
| A6 | El tercer hueco sale solo del cofre del Xigantón, con su ceremonia (§5, [fotos](capturas/plan_pulido_ruta_2026-12-26/03_tercer_hueco.jpg), sin escenario) |
| P2 | Bosque 02 sin Elemental, sin campamento y sin el puzle de `buscar`. Ese lazo era el único paso a pie a Sumicio: lo sustituye un sendero de unas 30 casillas |
| A12 | `prueba_ruta_demo` falla con textos de laboratorio, nombres de archivo o huecos que no cuadran. Nueva `prueba_tercer_hueco`. `prueba_proto_bosques` anda el Bosque 02 hasta Sumicio |

Falta verlo con gráfica y packs: la luz y el ritmo de la ceremonia, y el sendero nuevo, que no lleva decorado propio.
