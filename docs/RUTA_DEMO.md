# La ruta de la demo

> Puesto al día el 27/12/2026 contra el código y DECISIONES_VIGENTES.

Esta es la ruta que hace el juego hoy, con dos jefes: el Xigantón y el Canouro. Hay un plan abierto con otro orden ([PLAN_PULIDO_RUTA_2026-12-26.md](PLAN_PULIDO_RUTA_2026-12-26.md)), pero su propia cabecera avisa de que se escribió sobre un `main` antiguo y de que varios apartados hay que rehacerlos: ese orden no está en el juego ni es el vigente.

Pablo (20/12): «De momento Ruinas 02 (unas ruinas con identidad por definir) y el tránsito a pantano serían el final de la demo. Agua se daría después del Canouro y tierra después de Ruinas 01 (Gondemunde).» El 22/12 fijó el alcance de la entrega actual: «vamos a montar y pulir hasta goundemounde». El 31/12 fijó hasta dónde llega la primera ronda del playtest: «quiero acabarla con la vuelta a monte sumicio». **La build acaba en Monte Sumicio**, al tomar el camino de Gondemunde con el agua ganada (`HiloDemo.FIN_DE_LA_BUILD = "MonteSumicio"`). Gondemunde sigue montado y espera a la segunda ronda: con `"Ruinas_01"` la build acabaría al cruzar la última reja de su patio. Ruinas 02 y el pantano quedan aparcados como final deseado. Lo decidido de cada zona (hechizos, enemigos, puzles) está en `docs/DECISIONES_VIGENTES.md`.

## Recorrido

La tabla de código es `Niveles.RUTA_DEMO` (`nucleo/niveles.gd`) y manda sobre esta. Orden: cueva → Bosque 01 → Bosque 02 → puesto de Leonardo → cueva del Canouro → puesto → Bosque 02 (muralla) → Monte Sumicio → Gondemunde.

| # | Nivel (`Niveles.ESCENAS`) | Escena | Sale por | Llega a |
|---|---|---|---|---|
| 1 | `Cueva_Terrafina`: Cueva de Terra Fina, **nivel inicial** («Nueva partida») | `escenas/TerrafinaC.tscn` | `a_salida_2` | `Bosque01Prototipo01:inicio` |
| 2 | `Bosque01Prototipo01`: Bosque 01 (prototipo horneado, entorno C) | `escenas/Bosque01C.tscn` | `a_salida_2` | `BosqueProto02:desde_proto01` |
| 3 | `BosqueProto02`: Bosque 02, **provisional**, con el encargo de Marimanta | `escenas/PruebaBosqueProto02.tscn` | `a_puesto`, la valla de la mano roja, tras el ritual | `PuestoLeonardo:desde_fraga` |
| 4 | `PuestoLeonardo`: **Bosque 03** (caseta, hojas y las tres salas de cuestas en un solo mapa). `BosqueCabana` queda fuera de la ruta | `escenas/PuestoLeonardo.tscn` | `a_hogar`, abierto por la escena de las vigas | `CuevaCanouro:inicio` |
| 5 | `CuevaCanouro`: Cueva del Canouro. `PtCanouroJefe` queda fuera de la ruta | `escenas/CuevaCanouro.tscn` | `a_puesto`, al dejar la carta | `PuestoLeonardo:desde_cueva` → `a_bosque` → `BosqueProto02:desde_puesto` |
| 6 | `BosqueProto02`, de vuelta: el portón de la muralla | (la de la fila 3) | `a_salida_2`, tras enseñar el grimorio a los guardias | `MonteSumicio:desde_fraga` |
| 7 | `MonteSumicio`, donde se gana el agua | `escenas/PruebaMonteSumicio.tscn` | `a_gondemunde`, solo con el agua | En esta build sale el final y no se viaja (si no, `Ruinas_01:desde_sumicio`) |
| 8 | `Ruinas_01`: **Gondemunde**, con sus subniveles `GondCasas`, `GondPrision`, `GondTorre`, `GondLadera` y `GondTerrazas` (`Niveles.SUBNIVELES`) | `escenas/PruebaRuinas01.tscn` | `a_transito`, el umbral de la Mourindade | Fuera de esta build. `TransitoPantano:desde_ruinas01`, o el final si la build acaba aquí |

- Hay vueltas atrás: de cada bosque al anterior, de Sumicio a Bosque 02 y de Gondemunde a Sumicio (`a_sumicio`).
- El nivel `TerraFina` (el tutorial del 11/12) está fuera de la ruta. La cueva no tiene salida hacia él.
- **Tutorial de entrada en Terra Fina** (01/01/2027, MS-1144): casa de Mid y plaza (`escenas/TutorialTerraFinaCasa.tscn` y `TutorialTerraFinaPlaza.tscn`), que acaban en `Cueva_Terrafina:inicio`. **Fuera de la ruta**: «Nueva partida» sigue empezando en la cueva hasta que Pablo lo revise. Se abre con `tools\probar_tutorial_terrafina.cmd`.
- **Terra Fina entera** (01/01/2027): `escenas/PrototipoTerraFinaUnida.tscn`, el valle y la Mourindade en un solo nivel andable, con el Túnel de los custodios hacia `Cueva_Terrafina:inicio` (solo de ida). **Fuera de la ruta** y sin enlazar con el tutorial, que sigue sobre la plaza suelta. Se abre con `tools\probar_terrafina_unida.cmd`.
- El Bosque 02 es el proto generado hasta que exista el oficial. Para cambiar un bosque: las filas de `RUTA_DEMO`, la salida del nivel anterior, `Cartografia.NIVEL_ENCARGO` y `DESTINO_FRAGA` en `escenas/monte_sumicio_maqueta.gd`.
- En Gondemunde, tres obras (molino, pozo, antorchas) abren la puerta de la Torre de Hedra; en la cima se gana la **tierra**, y la tierra sobre la placa del patio abre el umbral. La lógica está en `escenas/gondemunde_obras.gd`; las salas las escribe `herramientas/montar_gondemunde.py` (ver `docs/PROPUESTA_GONDEMUNDE_SUBNIVELES_2026-12-22.md`).

## Lo aparcado y lo que falta

- **Ruinas 02**: identidad **por definir**; da posición y permanencia. No existe. Irá entre Gondemunde y el tránsito.
- **Tránsito al pantano** (`TransitoPantano`): montado (`escenas/PruebaTransitoPantano.tscn`, `escenas/transito_pantano.gd`, mapa escrito por `herramientas/generar_transito_pantano.py`), pero aparcado. Solo se llega si `FIN_DE_LA_BUILD` pasa a `"TransitoPantano"`; entonces el «Fin de la demo» sale en el borde de la ciénaga. El pantano en sí queda fuera.
- La ruta está montada; el playtest de Pablo de la ruta entera sigue pendiente.

## Hechizos: un solo lote que crece

`Niveles.HECHIZOS_RUTA` dice lo que añade cada nivel. Un nivel de la ruta arranca con lo suyo más lo de los anteriores, y lo ganado en cofres se suma encima. Ninguno quita nada (`Lanzador3D.progresion_de` → `PREFIJO_RUTA`).

| Nivel | Sellos | Glifos de partida (`HECHIZOS_RUTA`) | Se gana allí |
|---|---|---|---|
| Cueva de Terra Fina | fuego | flecha | **haz**: tintero de la sala «La vena recta» (`haz_tintero`, 36,31); **muro**: cofre legendario de la sala «Las raíces de dos» (`cofre_m1`, 64,10), justo antes del Xigantón. Las dos son paso obligado (28/12). Tercer hueco: lo suelta el Xigantón al caer (28/12) |
| Bosque 01 | (igual) | haz, muro (por si se abre el nivel suelto) | **pulso** (`raido`): cofre legendario de «La campana bajo el carballo» (`fr_pulso`, 24,68). **rebote**: cofre legendario de la laxe del laberinto (`cats10_cofre`). Opcional (26/12): Las antorchas de la esquina (`cats22`; dos desde el 29/12), bajo «El paso al segundo bosque»; se resuelve con fuego + haz + rebote |
| Bosque 02 | (igual) | (igual) | **buscar**: cofre legendario del claro de la entrada (`b2_cofre_buscar`, casilla 5,26) |
| Bosque 03 | (igual) | (igual) | **suelo**: cofre legendario de la llegada (`b3_cofre_suelo`, 70,35 de `PuestoLeonardo`); **Carga**: cofre legendario junto a la puerta de la casa (20,11) |
| Cueva del Canouro | (igual) | (igual) | El **Brazal del Resguardo**, tras vencer al Canouro (`escenas/canouro_desenlace.gd`) |
| Monte Sumicio | (igual) | (igual) | **agua**: cofre legendario de Marimanta, tras recoger el uniforme |
| Gondemunde | agua (también en `HECHIZOS_RUTA`, para que no se pueda pisar sin ella) | (igual) | **tierra**: cofre de la cima de la Torre da Hedra |

(20/12: `suelo`, `rebote` y `buscar` dejaron de venir de la cueva y de `HECHIZOS_RUTA`.) El pulso (`raido`) se gana en el Bosque 01, en el cofre `fr_pulso`; no está en la cueva ni en `HECHIZOS_RUTA`. Lo ganado en un cofre se guarda en `global.glifo.*` / `global.sello.*` y vuelve a desbloquearse en los niveles siguientes. En la ruta, la guardia no sube sin el Brazal en la mochila (`Guardia.REQUIERE_BRAZAL_EN_RUTA`).

**Solo fuego hasta el Canouro.** El primer libro tiene capacidad para 4 elementos y ningún tope de glifos conocidos (`Lanzador3D.CAPACIDAD_RUTA_DEMO = [4, 0]`); un hechizo admite 6 glifos como máximo. Barrera y altura no entran (`Repertoire.GLIFOS_FUERA_DE_DEMO`).

**Páginas del libro:** 3 hasta Monte Sumicio, donde llega la cuarta (tecla `4`) y ya se queda: clave `paginas` de `Niveles.HECHIZOS_RUTA`. Pablo pidió «4 en la demo cerca del final» (29/12); el nivel lo eligió Claude y se cambia moviendo esa clave. Una hoja de grimorio no la adelanta (`Repertoire.tope_paginas`), y una cuarta página ya escrita no se pierde al volver atrás. Más en [PAGINAS_LIBRO_ESCALADO_2026-12-29.md](PAGINAS_LIBRO_ESCALADO_2026-12-29.md).

**Huecos de glifo:** se empieza con 2 por página y el tercero lo suelta el Xigantón al caer (28/12; antes, su cofre). Desde el Bosque 01 hay 3 como poco aunque no se haya recogido (`Mejoras.minimo_huecos_ruta`).

Los puzles que se resuelven antes del Canouro tienen que salir con fuego; lo comprueba `herramientas/prueba_ruta_solo_fuego.gd` con el kit real de la ruta.

## Premios: qué hay en cada nivel

Contado en los mapas el 30/12/2026 y repasado el 01/01/2027: **65 cofres** (26 comunes, 16 raros, 16 épicos y 7 legendarios). Lo comprueba `herramientas/prueba_reparto_cofres.gd`; si cambia un cofre, cambian la prueba y esta tabla. El criterio de cada calidad está en `DECISIONES_VIGENTES.md` («Recompensas de la ruta»).

| Nivel | Cofres | C | R | É | L | Lo que se queda para siempre | Recetas |
|---|---|---|---|---|---|---|---|
| Cueva de Terra Fina | 7 | 2 | 1 | 3 | 1 | muro; 2 fragmentos de savia; frasco vacío. Aparte: haz (tintero) y tercer hueco (Xigantón) | Bulbo de luz |
| Bosque 01 | 12 | 5 | 3 | 2 | 2 | pulso (campana); rebote; 1 de savia; 1 de tintero | Bomba de resina, Bomba de humo |
| Bosque 02 | 18 | 8 | 5 | 4 | 1 | buscar; 1 de savia; 1 de tintero; atuendo de lobo; núcleo de eco | Cebo de miel, Poción grande |
| Bosque 03 | 5 | 1 | 1 | 1 | 2 | suelo; Carga; 1 de savia | Bálsamo protector |
| Gondemunde · Casas | 8 | 6 | 2 | 0 | 0 | | |
| Gondemunde · Prisión Moura | 5 | 0 | 3 | 2 | 0 | gema de rocío; gema de resina | Tarro de baba |
| Gondemunde · Torre de Hedra | 2 | 0 | 0 | 1 | 1 | tierra; 1 de savia | |
| Gondemunde · Ladera | 6 | 3 | 1 | 2 | 0 | gema de baba; 1 de tintero | |
| Gondemunde · Terrazas | 2 | 1 | 0 | 1 | 0 | | |
| **Total** | **65** | **26** | **16** | **16** | **7** | 6 de savia (+40 de vida), 3 de tintero (+20 de tinta), 3 gemas | 7 |

Fuera de esa cuenta, porque no están en un mapa sino en un guion:

- **Cueva del Canouro** (`escenas/canouro_desenlace.gd`): el Brazal del Resguardo y el grimorio.
- **Monte Sumicio** (`escenas/monte_sumicio_visita.gd`): el sello del agua (cofre legendario), el uniforme (cofre épico) y un ingrediente en el cofre de cada una de las tres pallozas con vecino: baya, seta asada y resina. Marimanta da además un tintero entero (+20 de tinta) por su encargo. Con el agua ganada, su **lección** (encendida el 01/01/2027, MS-1145): apagar tres lumbres, llenar el abrevadero del corral y partir con fuego y agua la peña que cierra el camino de Gondemunde. Solo la peña es obligatoria.

El épico de las terrazas (`cofre_b3`) da solo oro y una poción, y la regla dice que un épico nunca da solo eso: lo decide Pablo.

## El encargo de Marimanta

Es **opcional**. Marimanta lo da en Sumicio y se cumple en el Bosque 02 de la ruta (`Cartografia.NIVEL_ENCARGO = "BosqueProto02"`), con el nodo `escenas/encargo_marimanta_bosque.gd`: cartografiar el 45 % del mapa y anotar con E el helecho en (16,47) y el nido en (50,73). Al entregarlo, Marimanta da un **tintero** (+20 de tinta máxima). El **sello de agua** no depende del encargo: lo da su cofre legendario (`nucleo/encargo_marimanta.gd`), y sin él no se abre el camino de Gondemunde. Desde Sumicio se vuelve bajando el camino (salida `a_fraga`): al prototipo del Bosque 02 si se vino de él y, si no, a `BosqueProto02`.

## Sin depuración

En los niveles de la ruta no responden las teclas de prueba (MS-75): ni la paleta F1, ni las F de la maqueta y del piloto de cueva, ni Insert, Supr, Fin y Tab del lab de cámara. Para devolverlas: `Repertoire.DEPURACION_EN_DEMO = true`.

## Comprobar y exportar

- `tools\pruebas_ruta.cmd` pasa una prueba rápida por nivel de la tabla, de uno en uno, y deja una tabla en `output/pruebas_ruta/`.
- `herramientas/prueba_ruta_demo.gd` recorre la ruta viajando de verdad y mira los hechizos y los huecos de cada nivel. Fuerza el final en el pantano (`HiloDemo.fin_de_prueba`) para recorrerla entera; el final de esta build, en Monte Sumicio, lo prueba `herramientas/prueba_sumicio_agua.gd`, y el de Gondemunde, `herramientas/prueba_final_gondemunde.gd`.
- `herramientas/prueba_tercer_hueco.gd` abre el cofre del Xigantón y sigue la ceremonia entera.
- `tools\preparar_demo.cmd` comprueba, exporta para Windows con el preset «Windows (demo)» de `export_presets.cfg`, abre cada nivel de la ruta en la build y deja un informe. Proceso entero: `docs/PROCESO_DEMO.md`.
