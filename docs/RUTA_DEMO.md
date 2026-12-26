# La ruta de la demo (vigente desde el 16/12/2026)

> **26/12/2026: Pablo ha decidido un orden nuevo, más largo, que todavía NO está en el juego.** Cueva de Terra Fina → Bosque 01 y 02 → misión del biosbardo → Bosque 03 (Leonardo y Canouro) → Torre Verde (el agua) → Terra Fina → ruinas Goundemounde → Ruinas 02 y pantano. Está en [PLAN_PULIDO_RUTA_2026-12-26.md](PLAN_PULIDO_RUTA_2026-12-26.md). Lo de abajo es lo que hace el juego hoy: ya con la cueva y el Bosque 01 jugados el 17/12, el Bosque 02 corto y dos jefes, el Xigantón y el Canouro.

Decisión de Pablo (chat, 16/12): «La demo de momento va a ser cueva terrafina, bosque 01 - 02, sumicio, bosque guardabosques - cabaña - cueva canouro». El trabajo se centra en hacer los niveles de la cueva y de los bosques de la demo para integrarlo todo. Este es el único documento de la ruta: los anteriores llevan el aviso «Superado».

## Recorrido

| # | Nivel (`Niveles.ESCENAS`) | Escena | Sale por | Llega a |
|---|---|---|---|---|
| 1 | `CuevaTerrafinaPrototipo01`: Cueva de Terra Fina, **nivel inicial** («Nueva partida»), jefe Xigantón | `escenas/PruebaCuevaTerrafinaPrototipo01.tscn` | `a_salida_1` (50,29) | `Bosque01Prototipo01:inicio` |
| 2 | `Bosque01Prototipo01`: Bosque 01 | `escenas/PruebaBosque01Prototipo01.tscn` | `a_salida_2` | `BosqueProto02:desde_proto01` |
| 3 | `BosqueProto02`: Bosque 02, sin jefe (solo los tres lobernos del foxo), con el encargo de Marimanta | `escenas/PruebaBosqueProto02.tscn` | `a_salida_2` | `MonteSumicio:desde_fraga` |
| 4 | `MonteSumicio` | `escenas/PruebaMonteSumicio.tscn` | `a_guardabosques` | `BosqueCabana:desde_sumicio` |
| 5 | `BosqueCabana`: Bosque del Guardabosques, con la cabaña dentro (sala 8) | `escenas/PruebaBosqueCabana.tscn` | `a_salida_2` (15,8), al norte de la cabaña | `PtCanouroJefe:inicio` |
| 6 | `PtCanouroJefe`: Cueva del Canouro, **final** | `escenas/PruebaPtCanouroJefe.tscn` | — | Al caer el Canouro sale «Fin de la demo» y se vuelve al menú (`nucleo/fin_demo.gd`) |

- La tabla de código es `Niveles.RUTA_DEMO` (`nucleo/niveles.gd`). Hay vueltas atrás: de cada bosque al anterior, de Sumicio a Bosque 02 (`DESTINO_FRAGA`) y del Guardabosques a Sumicio.
- El nivel `TerraFina` (el tutorial del 11/12) sale de la ruta. La cueva ya no tiene salida hacia él, y su boca de entrada está cerrada hasta que exista la vuelta a Terra Fina.
- `Cueva_Terrafina` y `BosqueProto01` salieron de la ruta el 26/12; se abren con sus lanzadores. El Bosque 01 está horneado y lo ajusta Pablo en el editor. El mapa del Bosque 02 está **hecho a mano** desde el 26/12: el generador no lo pisa.
- Los dos bosques se rotulan «La Fraga de Cailiag», el nombre que ya usaba Marimanta.
- Para cambiar un bosque: las filas de `RUTA_DEMO`, las salidas de los mapas vecinos, `Cartografia.NIVEL_ENCARGO` y `DESTINO_FRAGA` en `escenas/monte_sumicio_visita.gd`.

## Hechizos: un solo lote que crece

`Niveles.HECHIZOS_RUTA` dice lo que añade cada nivel. Un nivel de la ruta arranca con lo suyo más lo de los anteriores, y lo ganado en cofres se suma encima. Ninguno quita nada (`Lanzador3D.progresion_de` → `PREFIJO_RUTA`).

| Desde | Sellos | Glifos |
|---|---|---|
| Cueva de Terra Fina | fuego | flecha |
| Bosque 01 | (igual) | + haz |
| Bosque 02 | (igual) | + muro, rebote |

El haz se gana en el tintero de la cueva; el muro y el rebote, en los cofres del Bosque 01. La tabla los repite un nivel después por si alguien se los deja. El agua la da Marimanta (hoy, tras su encargo). Raído y suelo los daba la tabla vieja: ya no los da nadie en la ruta, y **suelo** volverá con el grimorio de Leonardo. Barrera y altura no entran (`Repertoire.GLIFOS_FUERA_DE_DEMO`).

**Huecos de glifo:** se empieza con 2 y el tercero lo da el cofre legendario del Xigantón, con su ceremonia: el hueco se dibuja en el grimorio y el engarce encaja en él. Es el único engarce de la ruta.

## El encargo de Marimanta

Marimanta lo da en Sumicio. Se cumple en el Bosque 02 de la ruta (`Cartografia.NIVEL_ENCARGO = "BosqueProto02"`), con el nodo `escenas/encargo_marimanta_bosque.gd` que monta la maqueta: 45 % del mapa, el helecho en (16,47) y el nido en (50,73), que se anotan con E. La vuelta de Sumicio lleva a ese bosque.

## Sin depuración

En los niveles de la ruta no responden las teclas de prueba (MS-75): ni la paleta F1, ni las F de la maqueta y del piloto de cueva, ni Insert, Supr, Fin y Tab del lab de cámara. Para devolverlas: `Repertoire.DEPURACION_EN_DEMO = true`.

## Comprobar y exportar

- `herramientas/prueba_ruta_demo.gd` recorre la ruta viajando de verdad, mira los hechizos y los huecos de cada nivel y el final, y falla si sale un texto de laboratorio o un rótulo con nombre de archivo.
- `herramientas/prueba_tercer_hueco.gd` abre el cofre del Xigantón y sigue la ceremonia entera.
- `tools\exportar_demo.cmd` exporta para Windows con el preset «Windows (demo)» de `export_presets.cfg`. Hacen falta las plantillas de exportación de Godot 4.7.2. `export_presets.cfg` está en `.gitignore`.
