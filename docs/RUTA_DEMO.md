# La ruta de la demo (vigente desde el 16/12/2026)

Decisión de Pablo (chat, 16/12): «La demo de momento va a ser cueva terrafina, bosque 01 - 02, sumicio, bosque guardabosques - cabaña - cueva canouro». El trabajo se centra en hacer los niveles de la cueva y de los bosques de la demo para integrarlo todo. Este es el único documento de la ruta: los anteriores llevan el aviso «Superado».

## Recorrido

| # | Nivel (`Niveles.ESCENAS`) | Escena | Sale por | Llega a |
|---|---|---|---|---|
| 1 | `Cueva_Terrafina`: Cueva de Terra Fina, **nivel inicial** («Nueva partida») | `escenas/CuevaTerraFina.tscn` | `a_salida_2` (76,8) | `BosqueProto01:desde_cueva` |
| 2 | `BosqueProto01`: Bosque 01, **provisional** | `escenas/PruebaBosqueProto01.tscn` | `a_salida_2` | `BosqueProto02:desde_proto01` |
| 3 | `BosqueProto02`: Bosque 02, **provisional**, con el encargo de Marimanta | `escenas/PruebaBosqueProto02.tscn` | `a_salida_2` | `MonteSumicio:desde_fraga` |
| 4 | `MonteSumicio` | `escenas/PruebaMonteSumicio.tscn` | `a_guardabosques` | `BosqueCabana:desde_sumicio` |
| 5 | `BosqueCabana`: Bosque del Guardabosques, con la cabaña dentro (sala 8) | `escenas/PruebaBosqueCabana.tscn` | `a_salida_2` (15,8), al norte de la cabaña | `PtCanouroJefe:inicio` |
| 6 | `PtCanouroJefe`: Cueva del Canouro, **final** | `escenas/PruebaPtCanouroJefe.tscn` | — | Al caer el Canouro sale «Fin de la demo» y se vuelve al menú (`nucleo/fin_demo.gd`) |

- La tabla de código es `Niveles.RUTA_DEMO` (`nucleo/niveles.gd`). Hay vueltas atrás: de cada bosque al anterior, de Sumicio a Bosque 02 (`DESTINO_FRAGA`) y del Guardabosques a Sumicio.
- El nivel `TerraFina` (el tutorial del 11/12) sale de la ruta. La cueva ya no tiene salida hacia él.
- Los bosques 01 y 02 son los proto generados hasta que existan los oficiales. Para cambiarlos: las filas de `RUTA_DEMO`, la salida `a_salida_2` de la cueva, `Cartografia.NIVEL_ENCARGO` y `DESTINO_FRAGA` en `escenas/monte_sumicio_visita.gd`.

## Hechizos: un solo lote que crece

`Niveles.HECHIZOS_RUTA` dice lo que añade cada nivel. Un nivel de la ruta arranca con lo suyo más lo de los anteriores, y lo ganado en cofres se suma encima. Ninguno quita nada (`Lanzador3D.progresion_de` → `PREFIJO_RUTA`).

| Desde | Sellos | Glifos | Páginas |
|---|---|---|---|
| Cueva de Terra Fina | fuego, agua, tierra | flecha, haz, muro, raido, suelo | 3 |
| Bosque 01 | (igual) | + rebote, buscar | 3 |
| Bosque del Guardabosques | (igual) | (igual) | **4** (29/12/2026) |

La cuarta página (tecla `4`) llega en el penúltimo nivel y sigue en la Cueva del Canouro: clave `paginas` de `Niveles.HECHIZOS_RUTA`. En la ruta, una hoja de grimorio no la adelanta (`Repertoire.tope_paginas`). Detalle y alternativas para más páginas: [PAGINAS_LIBRO_ESCALADO_2026-12-29.md](PAGINAS_LIBRO_ESCALADO_2026-12-29.md).

Son 7 glifos, y el primer libro admitía 6 (27/10, cuando la línea era un solo glifo; desde el 10/12 son dos: haz y muro). Provisionalmente, la ruta lleva capacidad 4 elementos y 7 glifos (`Lanzador3D.CAPACIDAD_RUTA_DEMO`). La pregunta está en «Decide Pablo». Barrera y altura no entran (`Repertoire.GLIFOS_FUERA_DE_DEMO`). Son la unión de los kits que tenían estos niveles, para no dejar ningún puzle sin su hechizo. La tabla es el arranque de cada nivel si se entra directo a él.

### Qué se gana y dónde (Pablo, 29/12 y 31/12/2026)

| Nivel | Se gana |
|---|---|
| Cueva de Terra Fina | el **haz** («La vena recta»), el **muro** («La sala del rostro») y el tercer hueco de glifo (Xigantón) |
| Bosque 01 | el **rebote**, a mitad del nivel, con un puzle sencillo para practicarlo; después, dos puzles de rebote más difíciles con un épico de **vida** y otro de **tinta** |

El muro **no** se da en el Bosque 01: eso era el kit del 17/12, superado. El nivel que lo monta es `Bosque01Prototipo01`, que todavía no ha sustituido a `BosqueProto01` en la ruta.

## El encargo de Marimanta

Marimanta lo da en Sumicio. Se cumple en el Bosque 02 de la ruta (`Cartografia.NIVEL_ENCARGO = "BosqueProto02"`), con el nodo `escenas/encargo_marimanta_bosque.gd` que monta la maqueta: 45 % del mapa, el helecho en (16,47) y el nido en (50,73), que se anotan con E. La vuelta de Sumicio lleva a ese bosque.

## Sin depuración

En los niveles de la ruta no responden las teclas de prueba (MS-75): ni la paleta F1, ni las F de la maqueta y del piloto de cueva, ni Insert, Supr, Fin y Tab del lab de cámara. Para devolverlas: `Repertoire.DEPURACION_EN_DEMO = true`.

## Comprobar y exportar

- `herramientas/prueba_ruta_demo.gd` recorre la ruta viajando de verdad, mira los hechizos de cada nivel y el final.
- `tools\exportar_demo.cmd` exporta para Windows con el preset «Windows (demo)» de `export_presets.cfg`. Hacen falta las plantillas de exportación de Godot 4.7.2. `export_presets.cfg` está en `.gitignore`.
