# La ruta de la demo (vigente desde el 16/12/2026)

Decisión de Pablo (chat, 16/12): «La demo de momento va a ser cueva terrafina, bosque 01 - 02, sumicio, bosque guardabosques - cabaña - cueva canouro». El trabajo se centra en hacer los niveles de la cueva y de los bosques de la demo para integrarlo todo. Este es el único documento de la ruta: los anteriores llevan el aviso «Superado». Lo decidido de cada zona (hechizos, enemigos, puzles) está en `docs/DECISIONES_VIGENTES.md`.

**Al día el 19/12:** el agua sale de la ruta (se gana después del Canouro), el Bosque 03 (el del Guardabosques) lleva la cabaña dentro y acaba en ella, y el Bosque 02 sube a Monte Sumicio por un camino natural. El prototipo `Bosque01Prototipo01` está entrando en la ruta en lugar de `BosqueProto01` (cambio de otra sesión, sin commit el 19/12): la tabla de código manda.

## Recorrido

| # | Nivel (`Niveles.ESCENAS`) | Escena | Sale por | Llega a |
|---|---|---|---|---|
| 1 | `Cueva_Terrafina`: Cueva de Terra Fina, **nivel inicial** («Nueva partida») | `escenas/CuevaTerraFina.tscn` | `a_salida_2` (76,8) | `BosqueProto01:desde_cueva` |
| 2 | `BosqueProto01`: Bosque 01, **provisional** | `escenas/PruebaBosqueProto01.tscn` | `a_salida_2` | `BosqueProto02:desde_proto01` |
| 3 | `BosqueProto02`: Bosque 02, **provisional**, con el encargo de Marimanta | `escenas/PruebaBosqueProto02.tscn` | `a_salida_2` | `MonteSumicio:desde_fraga` |
| 4 | `MonteSumicio` | `escenas/PruebaMonteSumicio.tscn` | `a_guardabosques` | `BosqueCabana:desde_sumicio` |
| 5 | `BosqueCabana`: Bosque 03 (del Guardabosques), con la cabaña dentro (sala 8). Diseño nuevo en `docs/CONCEPTO_BOSQUE03_2026-12-19.md`: se entra por una senda secundaria de Sumicio y el nivel acaba dentro de la cabaña | `escenas/PruebaBosqueCabana.tscn` | `a_salida_2` (15,8), al norte de la cabaña | `PtCanouroJefe:inicio` |
| 6 | `PtCanouroJefe`: Cueva del Canouro, **final** | `escenas/PruebaPtCanouroJefe.tscn` | — | Al caer el Canouro sale «Fin de la demo» y se vuelve al menú (`nucleo/fin_demo.gd`) |

- La tabla de código es `Niveles.RUTA_DEMO` (`nucleo/niveles.gd`). Hay vueltas atrás: de cada bosque al anterior, de Sumicio a Bosque 02 (`DESTINO_FRAGA`) y del Guardabosques a Sumicio.
- El nivel `TerraFina` (el tutorial del 11/12) sale de la ruta. La cueva ya no tiene salida hacia él.
- Los bosques 01 y 02 son los proto generados hasta que existan los oficiales. Para cambiarlos: las filas de `RUTA_DEMO`, la salida `a_salida_2` de la cueva, `Cartografia.NIVEL_ENCARGO` y `DESTINO_FRAGA` en `escenas/monte_sumicio_visita.gd`.

## Hechizos: un solo lote que crece

`Niveles.HECHIZOS_RUTA` dice lo que añade cada nivel. Un nivel de la ruta arranca con lo suyo más lo de los anteriores, y lo ganado en cofres se suma encima. Ninguno quita nada (`Lanzador3D.progresion_de` → `PREFIJO_RUTA`).

| Desde | Sellos | Glifos |
|---|---|---|
| Cueva de Terra Fina | fuego, tierra | flecha, haz, muro, raido, suelo |
| Bosque 01 (en el cambio en curso del 19/12, Bosque 02: el Bosque 01 da el rebote en la laxe) | (igual) | + rebote, buscar |

**Sin agua** (decisión de Pablo del 19/12): el sello de agua se gana después del Canouro y la demo acaba ahí, así que no sale en la ruta. El cofre de Marimanta en Sumicio aún lo da, a la espera de que Pablo decida qué da en su lugar (pregunta en «Decide Pablo»). La tabla sigue siendo la unión de los kits antiguos: lo que se gana y dónde según el kit del 17/12 (cueva: fuego, flecha y haz; Bosque 01: muro y rebote) aún no está aplicado aquí.

Son 7 glifos, y el primer libro admitía 6 (27/10, cuando la línea era un solo glifo; desde el 10/12 son dos: haz y muro). La ruta lleva capacidad 4 elementos y 7 glifos (`Lanzador3D.CAPACIDAD_RUTA_DEMO`), decidido por Pablo el 17/12: «No hay problema entre los distintos glifos que hay y los huecos disponibles». Barrera y altura no entran (`Repertoire.GLIFOS_FUERA_DE_DEMO`). Son la unión de los kits que tenían estos niveles, para no dejar ningún puzle sin su hechizo. Qué se gana y dónde (por ejemplo, el haz en el cofre de la cueva) se decide al hacer los bosques oficiales.

## El encargo de Marimanta

Marimanta lo da en Sumicio. Se cumple en el Bosque 02 de la ruta (`Cartografia.NIVEL_ENCARGO = "BosqueProto02"`), con el nodo `escenas/encargo_marimanta_bosque.gd` que monta la maqueta: 45 % del mapa, el helecho en (16,47) y el nido en (50,73), que se anotan con E. Desde el 19/12 se vuelve de Sumicio bajando el camino (salida `a_fraga`): al prototipo del Bosque 02 si se vino de él y, si no, a `BosqueProto02`. Ya no hay «[E] Volver a la Fraga».

## Sin depuración

En los niveles de la ruta no responden las teclas de prueba (MS-75): ni la paleta F1, ni las F de la maqueta y del piloto de cueva, ni Insert, Supr, Fin y Tab del lab de cámara. Para devolverlas: `Repertoire.DEPURACION_EN_DEMO = true`.

## Comprobar y exportar

- `herramientas/prueba_ruta_demo.gd` recorre la ruta viajando de verdad, mira los hechizos de cada nivel y el final.
- `tools\preparar_demo.cmd` comprueba, exporta para Windows con el preset «Windows (demo)» de `export_presets.cfg` (en git desde el 18/12), abre cada nivel de la ruta en la build y deja un informe. Proceso entero: `docs/PROCESO_DEMO.md`.
