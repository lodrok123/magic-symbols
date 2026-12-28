# La ruta de la demo (vigente desde el 24/12/2026)

> **26/12/2026: Pablo ha decidido un orden nuevo, más largo, que todavía NO está en el juego.** Cueva de Terra Fina → Bosque 01 y 02 → misión del biosbardo → Bosque 03 (Leonardo y Canouro) → Torre Verde (el agua) → Terra Fina → ruinas Goundemounde → Ruinas 02 y pantano. Está en [PLAN_PULIDO_RUTA_2026-12-26.md](PLAN_PULIDO_RUTA_2026-12-26.md). Lo de abajo es lo que hace el juego hoy, con dos jefes: el Xigantón y el Canouro.

Decisión de Pablo (chat, 20/12): «De momento Ruinas 02 (unas ruinas con identidad por definir) y el tránsito a pantano serían el final de la demo. Agua se daría después del Canouro y tierra después de Ruinas 01 (Gondemunde).» Amplía la del 16/12 («cueva terrafina, bosque 01 - 02, sumicio, bosque guardabosques - cabaña - cueva canouro»): el Canouro deja de ser el final. Este es el único documento de la ruta; lo decidido de cada zona (hechizos, enemigos, puzles) está en `docs/DECISIONES_VIGENTES.md`.

## Recorrido

La ruta decidida tiene nueve tramos. Desde el 22/12 se juegan ocho de principio a fin (de la cueva de Terra Fina al tránsito al pantano) y falta Ruinas 02, que irá entre Ruinas 01 y el tránsito (ver «Lo que falta»). La tabla de código es `Niveles.RUTA_DEMO` (`nucleo/niveles.gd`) y manda sobre esta.

| # | Nivel (`Niveles.ESCENAS`) | Escena | Sale por | Llega a | Estado |
|---|---|---|---|---|---|
| 1 | `Cueva_Terrafina`: Cueva de Terra Fina, **nivel inicial** («Nueva partida») | `escenas/TerrafinaC.tscn` | `a_salida_2` | `Bosque01Prototipo01:inicio` | se juega |
| 2 | `Bosque01Prototipo01`: Bosque 01 (prototipo horneado, entorno C) | `escenas/Bosque01C.tscn` | `a_salida_2` | `BosqueProto02:desde_proto01` | se juega |
| 3 | `BosqueProto02`: Bosque 02, **provisional**, con el encargo de Marimanta | `escenas/PruebaBosqueProto02.tscn` | `a_puesto`, la valla de la mano roja, tras el ritual | `PuestoLeonardo:desde_fraga` | se juega |
| 4 | `PuestoLeonardo`: **Bosque 03** (24/12: caseta, hojas y las tres salas de cuestas en un solo mapa). `BosqueCabana` queda fuera de la ruta | `escenas/PuestoLeonardo.tscn` | `a_hogar`, abierto por la escena de las vigas | `CuevaCanouro:inicio` | montado, sin jugar |
| 5 | `CuevaCanouro`: Cueva del Canouro. `PtCanouroJefe` queda fuera de la ruta | `escenas/CuevaCanouro.tscn` | `a_puesto`, al dejar la carta | `PuestoLeonardo:desde_cueva` → `a_bosque` → `BosqueProto02:desde_puesto` → el portón de la muralla | se juega |
| 6 | `MonteSumicio`, donde se gana el agua | `escenas/PruebaMonteSumicio.tscn` | `a_gondemunde`, solo con el agua | `Ruinas_01:desde_sumicio` | se juega |
| 7 | `Ruinas_01`: Ruinas 01, **Gondemunde**; se llega con el agua de Monte Sumicio (22/12) y se gana la tierra en la cima de la Torre da Hedra | `escenas/PruebaRuinas01.tscn` (el estudio dentro del juego, `escenas/ruinas01_mundo.gd`) | `a_transito` (hoy; cuando exista Ruinas 02, `a_ruinas02`, en el patio y más adelante el umbral de la Mourindade, que abre el primer uso de la tierra) | `TransitoPantano:desde_ruinas01` | se juega (22/12; `tools\probar_ruinas01.cmd` la abre suelta). Quinta celda: los dos braseros de la puerta abren la reja y dentro está la trampilla que baja a la Prisión Moura (22/12: sin cofre de agua). Tres obras (molino, pozo, antorchas), cada una con su cambio a la vista y su cerrojo en la puerta de la torre. Tres subniveles cuelgan de él (`Niveles.SUBNIVELES`): `GondCasas`, `GondPrision` y `GondTorre`, con la **tierra** en la cima; los escribe `herramientas/montar_gondemunde.py`. La tierra sobre la placa del patio abre el umbral de la Mourindade, que es la salida `a_transito`. Lógica en `escenas/gondemunde_obras.gd` |
| 8 | Ruinas 02, identidad **por definir**; da posición y permanencia | — | — | tránsito al pantano | **no existe** (irá entre Ruinas 01 y el tránsito) |
| 9 | `TransitoPantano`: tránsito al pantano, **final de la demo** | `escenas/PruebaTransitoPantano.tscn` + `escenas/transito_pantano.gd` (mapa `TransitoPantano.txt`, lo escribe `herramientas/generar_transito_pantano.py`) | el borde de la ciénaga (casillas 7..11, 4..6) | «Fin de la demo» (`nucleo/fin_demo.gd`) | se juega (21/12): ~33 casillas casi rectas (unos 70 s a 1,12 u/s), de las ruinas (losas, muros caídos) al barro, la ciénaga con un canal con pasarela y la bruma que va a más; dos grupos de dos goblins; sin puzles. `tools\probar_final_ruta.cmd` arranca en la cueva del Canouro |

- Hay vueltas atrás: de cada bosque al anterior, y de Sumicio a Bosque 02 (`DESTINO_FRAGA`).
- El nivel `TerraFina` (el tutorial del 11/12) sale de la ruta. La cueva ya no tiene salida hacia él.
- El Bosque 02 es el proto generado hasta que exista el oficial. Para cambiar un bosque: las filas de `RUTA_DEMO`, la salida del nivel anterior, `Cartografia.NIVEL_ENCARGO` y `DESTINO_FRAGA` en `escenas/monte_sumicio_visita.gd`.

## Lo que falta para jugar hasta el pantano

Por orden; cada paso es una tarjeta del tablero.

1. **Gondemunde dentro del juego**: hecho el 20/12 para la parte baja. `Ruinas_01` monta el estudio (`escenas/gondemunde.gd` con `incrustado`) sobre un mapa plano (`mundo/datos_nivel/mapas/Ruinas_01.txt`) con la jugadora, el libro y la cámara del juego; los topes del estudio son la colisión (capa de lo sólido). Entrada `desde_canouro`, salida `a_ruinas02`. Lo comprueba `herramientas/prueba_ruinas01.gd`. Desde el 22/12 tiene los puzles de la ruta y la torre por dentro (las plantas son salas aparte y la escalera es un fundido; la rampa de 10,7 m sigue cerrada). Falta: la luz (hoy la zona «ruinas» del juego, no la tarde del estudio) y los puzles nuevos del inventario, que pasan antes por el laboratorio de conceptos.
2. **Del Canouro a Gondemunde**: hecho el 21/12 (portón del norte, flag de victoria, vuelta). El «Fin de la demo» ya no sale al caer el Canouro sino en el tránsito al pantano.
3. **El agua y la tierra**: la tierra, hecha el 22/12 (cofre de la cima, en `GondTorre`). El agua ya no se gana en la cárcel sino en Monte Sumicio, después del Canouro (Pablo, 22/12); esa entrega está sin montar y, mientras, `Niveles.HECHIZOS_RUTA` la da al entrar en Ruinas 01. Lo recorre andando `herramientas/prueba_ruinas01_recorrido.gd` (A y B: las obras en distinto orden, con guardado y carga; C: la vuelta al Canouro).
4. **Ruinas 02**: primero su identidad (tarjeta «Ruinas 02: proponer su identidad»), luego el nivel.
5. **El tránsito al pantano**: hecho el 21/12 (`TransitoPantano`, ver la tabla). El pantano en sí queda fuera. Pendiente de Pablo: si el tramo largo (~70 s) y los dos grupos de goblins le van; los modelos de pantano que aún son postes (`; hueco` de `Pantano.txt`) no se usan aquí.
6. `herramientas/prueba_ruta_demo.gd` sigue la tabla: mira que se llega a cada nivel, que la salida del Canouro solo se usa tras vencerlo, que el «Fin de la demo» sale al llegar al borde de la ciénaga, la vuelta a la cueva con el jefe vencido y que guardar y cargar en el tránsito, Ruinas 01 y la cueva dejan a la jugadora donde toca. Cuando exista Ruinas 02, ponerla entre las dos últimas filas de `RUTA_DEMO`.

## Hechizos: un solo lote que crece

`Niveles.HECHIZOS_RUTA` dice lo que añade cada nivel. Un nivel de la ruta arranca con lo suyo más lo de los anteriores, y lo ganado en cofres se suma encima. Ninguno quita nada (`Lanzador3D.progresion_de` → `PREFIJO_RUTA`).

| Desde | Sellos | Glifos de partida (`HECHIZOS_RUTA`) | Se gana en un cofre (`glifo=`) |
|---|---|---|---|
| Cueva de Terra Fina | fuego | flecha | **haz**: tintero de la sala «La vena recta» (`haz_tintero`, 36,31); **muro**: cofre legendario de la sala «Las raíces de dos» (`cofre_m1`, 64,10), justo antes del Xigantón. Las dos son paso obligado (28/12) |
| Bosque 01 | (igual) | haz, muro, raido (los dos primeros, por si se abre el nivel suelto; el pulso no tiene cofre decidido) | **rebote**: cofre legendario de la laxe del laberinto (`cats10_cofre`). Opcional (26/12): Las tres antorchas de la esquina (`cats22`), bajo «El paso al segundo bosque»; se resuelve con fuego + haz + rebote |
| Bosque 02 | (igual) | (igual) | **buscar**: cofre legendario del claro de la entrada (`b2_cofre_buscar`, casilla 5,26) |
| Bosque 03 | (igual) | (igual) | **suelo**: cofre legendario de la llegada (`b3_cofre_suelo`, 70,35 de `PuestoLeonardo`); **Carga**: cofre legendario junto a la puerta de la casa (20,11). El **Brazal del Resguardo** se da en la Cueva del Canouro |

(20/12: `suelo`, `rebote` y `buscar` dejaron de venir de la cueva y de `HECHIZOS_RUTA`. Lo ganado en un cofre se guarda en `global.glifo.*` y vuelve a desbloquearse en los niveles siguientes. `raido` no tiene sitio decidido: desde el 28/12 llega con el Bosque 01, no en la cueva. En la ruta, la guardia no sube sin el Brazal en la mochila: `Guardia.REQUIERE_BRAZAL_EN_RUTA`.)

**Solo fuego hasta el Canouro** (decisión de Pablo del 20/12): el agua se gana en Monte Sumicio después del Canouro (Pablo, 22/12; antes, en la cárcel de Gondemunde) y la tierra en la cima de la Torre da Hedra. Desde el 20/12 el cofre de Marimanta en Sumicio da un **tintero** (+20 de tinta máxima, la mejora `tinta_tintero`) en vez del sello de agua.

Puzles del tramo jugable que pedían un elemento que no se tiene (20/12, por las líneas `; necesita` del catálogo), ya sustituidos a mano en los mapas (sin regenerar; `herramientas/prueba_ruta_solo_fuego.gd` los resuelve con el kit real de la ruta): `vagoneta_boton` en la cueva se resuelve también con fuego. Bosque 02: `riega_pulsador` → tres braseros y un cofre (`braseros_premio`, cat9); `dos_riegos` → barril contra el muro (`barril_muro`, cat10); `lugar_muino_ribera` sin compuerta, rueda ni puente: vado de piedras al cofre (cat2); `cofre_balsa` admite fuego y se queda. Bosque 03: `estatuas_sellos` → las cuatro antorchas del tronco (`b1_antorchas_tronco`, haz, sin flecha); `braseros_orden` → el peso de la piedra (`piedra_premio`, sin hechizos); `escondite_muro`: se quitó el muro agrietado y el cofre queda al alcance. Esos niveles siguen siendo provisionales: al hacer los oficiales, puzles de fuego desde el principio.

**Huecos de glifo (26/12):** se empieza con 2 y el tercero lo da el cofre legendario del Xigantón, con su ceremonia: el hueco se dibuja en el grimorio y el engarce encaja en él. El cuerpo del jefe ya no da otro engarce. Desde el Bosque 01 hay 3 como poco aunque no se abra el cofre (`Mejoras.minimo_huecos_ruta`).

Son 7 glifos con capacidad de 4 elementos y 7 glifos (`Lanzador3D.CAPACIDAD_RUTA_DEMO`), decidido por Pablo el 17/12: «No hay problema entre los distintos glifos que hay y los huecos disponibles». Barrera y altura no entran (`Repertoire.GLIFOS_FUERA_DE_DEMO`). Qué glifo se gana en cada sitio está en `docs/DECISIONES_VIGENTES.md` §2 («Glifos que se ganan en la ruta»); la tabla de arriba aún es la unión de los kits antiguos.

## El encargo de Marimanta

Marimanta lo da en Sumicio. Se cumple en el Bosque 02 de la ruta (`Cartografia.NIVEL_ENCARGO = "BosqueProto02"`), con el nodo `escenas/encargo_marimanta_bosque.gd` que monta la maqueta: 45 % del mapa, el helecho en (16,47) y el nido en (50,73), que se anotan con E. Desde el 19/12 se vuelve de Sumicio bajando el camino (salida `a_fraga`): al prototipo del Bosque 02 si se vino de él y, si no, a `BosqueProto02`. Ya no hay «[E] Volver a la Fraga».

## Sin depuración

En los niveles de la ruta no responden las teclas de prueba (MS-75): ni la paleta F1, ni las F de la maqueta y del piloto de cueva, ni Insert, Supr, Fin y Tab del lab de cámara. Para devolverlas: `Repertoire.DEPURACION_EN_DEMO = true`.

## Comprobar y exportar

- `tools\pruebas_ruta.cmd` pasa una prueba rápida por nivel de la tabla, de uno en uno, y deja una tabla en `output/pruebas_ruta/`.
- `herramientas/prueba_ruta_demo.gd` recorre la ruta viajando de verdad, mira los hechizos y los huecos de cada nivel y el final, y falla si sale un texto de laboratorio o un rótulo con nombre de archivo.
- `herramientas/prueba_tercer_hueco.gd` abre el cofre del Xigantón y sigue la ceremonia entera.
- `tools\preparar_demo.cmd` comprueba, exporta para Windows con el preset «Windows (demo)» de `export_presets.cfg` (en git desde el 18/12), abre cada nivel de la ruta en la build y deja un informe. Proceso entero: `docs/PROCESO_DEMO.md`.
