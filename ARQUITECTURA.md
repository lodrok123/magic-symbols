# Magic Symbols — Arquitectura del código

Juego en Godot 4.7 (3D, Forward+, física Jolt): se dibujan runas en un libro para lanzar hechizos, un **sello**
(el elemento) más unos **glifos** (la forma y las propiedades), y el mundo reacciona a ellos.

> **La idea que sostiene el código: el comportamiento son datos.** Un elemento es un `.tres`; un glifo, una fila de
> `Sigils.GLIFOS`; una reacción, una etiqueta. Una combinación de glifos no está escrita en ninguna parte: sale de
> leer juntos unos pocos parámetros.

Este documento cuenta **cómo está hecho el código hoy** (rehecho el 27/12/2026 contra el código). No cuenta cómo se
llegó a ello ni lo que queda por hacer:

| para saber… | se mira |
|---|---|
| qué está decidido (alcance, cámara, hechizos, puzles, arte) | `docs/DECISIONES_VIGENTES.md` |
| qué hay que hacer y qué está en duda | el tablero (`tablero/`, en la carpeta principal del proyecto) |
| cuándo y por qué se cambió algo | `docs/DIARIO.md` |
| qué documento trata cada tema | `docs/LEEME.md` |
| quién toca qué archivo cuando hay varias sesiones | `docs/PROPIETARIOS.md` |

> **Vocabulario.** **Sello = elemento** (fuego, agua…). **Glifo = forma o propiedad** (flecha, haz, rebote…). En el
> código más antiguo el glifo se llama `sigil` (`Sigils`, `Repertoire.sigils`): es lo mismo.

---

## Estado

- **Escena principal:** `escenas/Arranque.tscn` (`project.godot`), que abre el menú. «Nueva partida» entra en
  `Niveles.NIVEL_INICIAL`; la ruta de la demo es `Niveles.RUTA_DEMO` (`nucleo/niveles.gd`).
- **No hay autoloads.** Los estados globales son clases con `i()` (`Estado.i()`, `Misiones.i()`, `Flags.i()`) o
  estáticos (`Terreno3D`, `Niveles`).
- **Todos los niveles son la misma maqueta** (`presentacion/prueba_test2.gd`, clase `PruebaTest2`) con otro plano y
  otras reglas: ver *Niveles*.
- **Los efectos de hechizo** de los siete elementos los dibujan los «toy» (`magic_symbols/vfx_procedural` en
  `project.godot`): ver *Efectos visuales*.

---

## Mapa del código

### Carpetas

De abajo arriba: el orden que se busca es que cada carpeta use las anteriores de la lista y no las siguientes.

| carpeta | qué hay |
|---|---|
| `nucleo/` | datos y reglas sin nodos de escena: runas, glifos, `Hechizo`, daño y tinta, estado de partida, guardado, niveles y ruta, tablas `.tsv` (`nucleo/datos/`) |
| `mundo/` | terreno y solidez (`Terreno3D`), agua (`AguaSim3D`), estados del suelo, `Mundo3D`, horneado y datos de nivel (`mundo/datos_nivel/`) |
| `magia/` | `Grimorio`, `Lanzador3D`, `HechizoVivo`, formas y previsión del hechizo |
| `objetos/` | lo que reacciona a los hechizos y lo que se recoge, empuja o activa |
| `enemigos/` | `Combate3D`, sus variantes y el jefe |
| `jugador/` | `Jugador3D` (control, daño, acciones) y `Pj3D` (el modelo animado, que también usan enemigos y NPC) |
| `presentacion/` | la maqueta, cámaras, VFX (`vfx/`), interfaz (`ui/`), acabados |
| `escenas/` | las escenas de nivel y sus reglas (`Puzle3D`, los guiones de cada nivel) |
| `laboratorios/` | bancos de prueba para mirar algo suelto; el juego no depende de ellos |
| `herramientas/` | pruebas automáticas (`prueba_*.gd`, `escenario_*.gd`), capturas y generadores |
| `tools/` | utilidades de fuera del motor (Python, PowerShell, `.cmd`) |
| `arte/` | modelos, piezas, texturas y sonido, con sus cadenas de entrada |

Dos reglas de dependencia, vigiladas por `herramientas/prueba_capas.gd` (en la batería rápida):

- **El juego no depende de `laboratorios/` ni de `herramientas/`**, ni por ruta ni por clase. Las excepciones
  (escenas de prueba y cadenas de pilotos) están en `EXCEPCIONES`, cada una con su motivo. Lo que un laboratorio
  aporta al juego se muda a su carpeta de juego con `tools/mudar_rutas.py`, que mueve el archivo y corrige las rutas
  según `tools/mudanzas_laboratorios.json`; se puede repetir tras fusionar una rama que use las rutas viejas.
- **`nucleo/` no debería nombrar clases de las carpetas de arriba.** Hoy lo hacen 20 de sus archivos, y por eso un
  solo ciclo une unos 400 guiones. La lista está en `DEUDA_NUCLEO` y **solo puede encoger**: una dependencia nueva
  hace fallar la prueba, y una ya quitada también, hasta que se borra de la lista. Para quitar una, el núcleo avisa
  con una señal, recibe el dato o un `Callable`, o el archivo se muda si no era núcleo.

### Guiones largos, en capas

Diez guiones largos (tenían entre 2.700 y 9.400 líneas) son cada uno una **cadena de herencia**: cada capa `extends` la anterior y el archivo
de siempre queda al final, con su ruta, su `class_name` y su ciclo de vida (`_ready`, `_process`…). Para quien los
usa no cambia nada. La tabla la escribe `tools/mapa_capas.py` desde los `reparto_*.json`; no se edita a mano.

<!-- mapa_capas:inicio -->
| guion (el de siempre: su ruta y su `class_name`) | capas, de la más baja a la más alta | reparto |
|---|---|---|
| `enemigos/combate_3d.gd` (`Combate3D`) | `enemigos/combate/`: `datos`, `estados`, `danio`, `movimiento`, `elemental`, `empuje`, `ia_ataques`, `visual`, `muerte` | `reparto_combate.json` |
| `enemigos/elemental_jefe.gd` (`ElementalJefe`) | `enemigos/elemental/`: `cuerpo`, `poses`, `obstaculos`, `charcas`, `despertar`, `secuencia`, `siembra`, `aliento`, `barrido`, `raices` | `reparto_elemental.json` |
| `escenas/puzle.gd` (`Puzle3D`) | `escenas/puzle/`: `datos`, `bancal`, `clases`, `lector`, `reglas`, `piezas` | `reparto_puzle.json` |
| `jugador/jugador_3d.gd` (`Jugador3D`) | `jugador/jugador/`: `datos`, `efectos`, `colisiones`, `entorno`, `dano`, `lanzar`, `acciones`, `movimiento`, `animacion` | `reparto_jugador.json` |
| `jugador/pj_3d.gd` (`Pj3D`) | `jugador/pj/`: `datos`, `clips`, `aspecto`, `cuerpo`, `equipo`, `retoques`, `goblin`, `libro`, `acciones`, `lanzar` | `reparto_pj.json` |
| `magia/hechizo_vivo.gd` (`HechizoVivo`) | `magia/hechizo_vivo/`: `datos`, `base`, `formas`, `eventos`, `zonas`, `materia`, `haz`, `volumen`, `golpes`, `choque`, `vuelo` | `reparto_hechizo_vivo.json` |
| `magia/lanzador_3d.gd` (`Lanzador3D`) | `magia/lanzador/`: `datos`, `clases`, `terreno`, `progresion`, `interfaz`, `construccion`, `trazado`, `disparo`, `haz`, `apuntado` | `reparto_lanzador.json` |
| `objetos/objetos_3d.gd` (`Reactivo3D`) | `objetos/reactivo/`: `datos`, `papeles`, `aspecto`, `reaccion`, `estados`, `arder`, `fuentes`, `mecanismos`, `tinaja` | `reparto_reactivo.json` |
| `presentacion/prueba_test2.gd` | `presentacion/maqueta/`: `datos`, `shaders`, `rejilla_suelo`, `cauce`, `orilla_hielo`, `decorado_reactivos`, `cueva_ruinas`, `letras_nivel`, `personajes_hierba`, `estado_suelo`, `camara`, `bosque_agua` | `reparto_maqueta.json` |
| `presentacion/ui/libro_rojo.gd` (`LibroRojo`) | `presentacion/ui/libro_rojo/`: `datos`, `pagina`, `geometria`, `trazos`, `tinta`, `gesto`, `esquema`, `cuaderno`, `paginas`, `mandos` | `reparto_libro_rojo.json` |
<!-- mapa_capas:fin -->

- **Dónde va lo nuevo.** Constantes, variables y `@export`, en la capa `datos`. Una función, en la capa de su tema.
  Una capa puede usar lo de las de debajo; si necesita llamar a una función de más arriba, la declara `@abstract`
  con la misma firma.
- **Leer constantes o código desde fuera.** `get_script_constant_map()` y `source_code` solo devuelven lo del último
  archivo de la cadena. Se usa `ConstantesGuion.de(script)` y `ConstantesGuion.fuente(script)`
  (`nucleo/constantes_guion.gd`), que la recorren entera.
- **Volver a trocear.** `python -X utf8 tools/trocear_gd.py <carpeta>/reparto_<nombre>.json` rehace las capas desde
  el archivo entero y se para si aparece algo sin capa asignada. Para fusionar una rama que todavía tenga el
  guion sin partir **no basta con tomar su versión y repartirla: se pierde lo cambiado aquí**. Se abre la fusión con
  `git merge --no-commit <rama>` y se lanza `python -X utf8 tools/fusionar_repartidos.py <rama>`, que une los dos
  enteros a tres bandas y los reparte. Después, `python -X utf8 tools/mapa_capas.py` y `prueba_compila`.

### Padres comunes

| padre | hijos | qué da |
|---|---|---|
| `objetos/pieza_reactiva_3d.gd` (`Area3D`; se hereda por ruta) | 33 piezas de `objetos/` y `Reactivo3D` | el contrato de recibir un hechizo documentado en su cabecera, los valores por defecto (`nivel_altura`, `carried_element`), `_hacerse_blanco` y `_poner_caja_de_golpe` |
| `enemigos/combate_3d.gd` (`Combate3D`) | las variantes de enemigo | IA, daño, estados y muerte: ver *Enemigos* |
| `presentacion/vfx/toy/efecto_toy_figuras.gd` (← `EfectoToy`) | `tierra_toy`, `viento_toy`, `magma_toy` | ejes, vuelo, carga, suelta y fin del hechizo (`definir` / `reconstruir`) |
| `…/efecto_toy_carga_visual.gd` (← figuras) | `fuego_toy` | la carga visible en la mano |
| `…/efecto_toy_elemental.gd` (← carga visual) | `agua_toy`, `hielo_toy`, `rayo_toy` | lo común de los tres |
| `…/impacto_toy_base.gd` y `…/impacto_toy_variantes.gd` | `impacto_fuego_toy`, `impacto_capas_toy`; y los impactos de agua, hielo, magma, rayo, tierra y viento | la vida del impacto y la elección de variante |
| `…/carga_toy_base.gd` y `…/carga_gotas_toy.gd` | `carga_toy`; y las cargas de agua, hielo y rayo | el orbe de carga |
| `…/lote_toy.gd` | `agua_gotas`, `hielo_esquirlas`, `humo_toy`, `naturaleza_hojas`, `naturaleza_manchas` | el lote de instancias (`MultiMesh`) |
| `herramientas/escenario_base.gd` | los `escenario_*.gd` y las pruebas que cargan una escena | ver *Pruebas* |

Lo común se cambia en el padre, una vez. `figura` se queda en cada elemento.

### Pruebas

<!-- pruebas:inicio -->
Son guiones de `herramientas/` que se lanzan sin ventana; cada uno lleva en su cabecera el comando exacto.

**Padres de las pruebas** (27/12/2026):

```
herramientas/base_prueba.gd        contadores, _ok, _aviso, _cerrar_prueba (extends SceneTree)
├── prueba_*.gd                    una pieza suelta con un mundo falso
├── herramientas/escenario_base.gd la escena de verdad, jugada por código (cargar, avanzar_s, lanzar, mover_hacia…)
│   └── escenario_*.gd             se lanzan con --fixed-fps 30
└── herramientas/base_nivel_andado.gd  niveles que se recorren a pie de la entrada a la salida
```

| qué | dónde |
|---|---|
| prueba nueva | `extends "res://herramientas/base_prueba.gd"`, comprobar con `_ok(nombre, bien, info)` y acabar con `_cerrar_prueba()`; el molde está en la cabecera del padre |
| escenario nuevo | `extends "res://herramientas/escenario_base.gd"` y escribir `_escenario()`; el cierre lo hace el padre |
| catálogo | `docs/pruebas/CATALOGO.md`: todas las pruebas por área, con lo que vigila cada una. Lo escribe `tools/catalogo_pruebas.py` a partir de `tools/pruebas_areas.tsv` |
| una prueba | `tools\prueba_una.cmd <nombre>` |
| un área | `powershell -File tools\pruebas_paralelo.ps1 -Area hechizos` (`-SoloListar` enseña qué lanzaría) |
| batería rápida | `tools\pruebas_rapidas.cmd`, con la lista `tools/pruebas_rapidas.txt` |
| batería completa | `tools\pruebas.cmd`; en paralelo, `tools\pruebas_paralelo.ps1` (cada prueba con su carpeta de datos; `-Comparar <otra pasada>` enseña solo los fallos nuevos; `-SinCuarentena` se salta las rojas conocidas) |
| rojas conocidas | `tools/pruebas_cuarentena.txt`, ordenadas por causa (fallo del juego, duda de Pablo, hace falta ventana o argumento): no cuentan para el código de salida y cada una lleva su motivo |
| pasar pruebas al padre | `python -X utf8 tools/sanear_pruebas.py` (se puede repetir; `--comprobar` dice si queda alguna con el molde viejo, por ejemplo tras fusionar una rama) |

**Cuándo una prueba sale mal.** El corredor la da por mala si imprime una línea `FALLO …`, si hay un `SCRIPT ERROR`
o `Parse Error`, si su última línea declara fallos (`FALLOS: 3`) o si Godot sale con código de error. Una prueba que
no comprueba nada cuenta como fallo. La que provoca errores a propósito lo dice con `ERRORES ESPERADOS: n`.

**Lo que una prueba no debe hacer:** escribir en el repositorio (las fotos y los informes van a `output/`, creando la
carpeta antes), depender de la ventana sin decirlo (sin ventana se salta la foto con un `AVISO` y sigue comprobando)
ni pasar en vacío: si lo que mide no llega a existir, es un `FALLO`.
<!-- pruebas:fin -->

---

## Cómo se juega ahora mismo

Las teclas son acciones del InputMap (`project.godot [input]`), remapeables desde el menú (`nucleo/controles.gd`). De fábrica:

| tecla | acción |
|---|---|
| `WASD` / flechas | moverse |
| `Shift` · `Espacio` · `Ctrl` · `F` | correr · saltar · voltereta · golpe |
| `C` / clic derecho (mantener) | guardia; con ella alzada, `1`–`4` son las esencias del Brazal |
| `T` / `H` | abrir / cerrar el libro (pausa el juego) |
| `1` a `4` | libro cerrado: lanzar esa página; libro abierto: ir a ella (la cuarta, si se tiene) |
| `E` · `Q` · `R` · `G` | interactuar · usar consumible · cambiar consumible · lanzar objeto |
| `I` · `B` · `J` · `M` | mochila · vestuario y brazal · misiones · mapa |
| `Esc` · `F1` | pausa / cancelar · paleta de pruebas (`F1` no va en los kits de demo) |

La cámara no cambia de vista entre salas; en la cámara A, con la que arrancan los niveles de la ruta, el ratón la orienta (ver *Vista 3D*).

### El libro y lanzar

Los kits abren `LibroRojo` (`presentacion/ui/libro_rojo.gd`, estilo «verde»; `spellbook.gd` sigue montado pero entonces no se
abre). Se elige un hueco, se dibuja a la izquierda y la derecha enseña el conjuro: una página lleva uno o dos sellos y hasta 6
glifos. Qué hay en cada nivel (páginas, huecos, runas): `PROGRESIONES` (`magia/lanzador/lanzador_datos.gd`),
`aplicar_progresion` (`lanzador_progresion.gd`) y, en la ruta, `Niveles.hechizos_ruta`. Los kits dan 3 páginas como máximo; la
cuarta se gana al entregar el trabajo de campo de Marimanta (`EncargoMarimanta.tiene_pagina`).

| cómo | qué pasa | tiempo |
|---|---|---|
| pulsar `1` a `4` y soltar | apunta con el ratón sin dejar de andar; sale al soltar | 0,7 |
| mantener más de 0,8 s | sobrecarga: potencia ×1,5 por el doble de tinta | 0,7 |
| repulsar y mantener mientras se ve un haz | haz sostenido, con tinta por segundo y sin moverse | — |
| cerrar el libro con `T` | apunta la página abierta; sale al soltar el clic izquierdo | 0,3 |

Clic derecho o `Esc` cancelan sin cobrar (con el libro abierto, `Esc` lo cierra sin lanzar). Con `lanzamiento_inteligente`, pulsar
lanza al instante (`pulsar_pagina` / `soltar_pagina`, en `magia/lanzador/lanzador_apuntado.gd`). Las páginas no se gastan:
**recargan** (la mayor recarga de sus glifos, más 0,5 s por repetido: `Sigils.cooldown_v2`) y cada lanzamiento cuesta **tinta**.

---

## Vocabulario de runas

Se dibujan con **tramos rectos en ocho direcciones** (`TrazosRectos.ELEMENTOS` / `SELLOS`, en `nucleo/trazos_rectos.gd`; nombres de
runa en `GestureLibrary.BIBLIA`). En las tablas: `R` derecha, `L` izquierda, `U` arriba, `D` abajo y sus diagonales; `,` sigue el
trazo y `|` levanta la pluma.

### Sellos (el elemento, con su multiplicador de daño)

| runa | elemento | trazo | daño × |
|---|---|---|---|
| ᚲ | fuego | `DL,DR` | 1,10 |
| ᛚ | agua | `U,DR` | 0,80 |
| ᛖ | tierra | `U,DR,UR,D` | 1,15 |
| ᛊ | rayo | `DR,UR,DR` | 1,00 |
| ᚾ | hielo | `D\|DR` | 0,90 |
| ᚢ | viento | `U,DR,D` | 0,80 |

Lo demás de cada elemento está en su `.tres` (`nucleo/*_rune.tres`). Dos sellos en una página se resuelven en `CombosSellos.TABLA`
(`nucleo/combos_sellos.gd`), sin que importe el orden: fuego + tierra = magma, agua + tierra = naturaleza, agua + viento = hielo y
fuego + viento = rayo; fuego + agua y tierra + viento se anulan (no sale nada ni se cobra tinta). Una pareja que no está en la tabla
lanza el primer sello. La runa de tiempo no se dibuja.

### Glifos (la forma y las propiedades)

Un glifo nunca decide el elemento. La tabla viva es `Sigils.GLIFOS` (`nucleo/sigils.gd`).

| id (se ve como) | runa y trazo | qué hace |
|---|---|---|
| `linea_x` (haz) | ᛁ raya horizontal | haz (sin flecha); el semieje X suma 0,50 el primero y 0,25 cada siguiente |
| `linea_z` (muro) | ᛁ raya vertical | muro |
| `altura` | ᛏ `D\|UR,DR` | sube el semieje Y, con rendimiento decreciente |
| `pulso` (crecer) | ᚷ `DR\|DL` | crece mientras vive; semiejes ×1,3 |
| `flecha` | ᛇ `UL,D,UL` | proyectil; 4 casillas, +1 por cada flecha más, tope 8 |
| `rebote` | ᛞ `D,UR,D,UL` | +1 rebote (tope 3) y +1 casilla de vuelo |
| `buscar` | ᚨ `D\|DR\|DR` | gira hacia el enemigo cercano (tope 3) |
| `retorno` (vuelve) | ᛃ `DL,DR\|DR,DL` | el proyectil vuelve; sin flecha y con copias, orbitan |
| `perforar` | ᚦ `D\|DR,DL` | atraviesa +1 (tope 3) |
| `permanencia` | ᛉ `D\|DR,UR` | se queda 2 s más (tope 25) |
| `retardo` (carga) | ⧖ `R,DL,R` | sale 1 s más tarde, más grande y potente (tope 3) |
| `repeticion` | ᚠ `D\|UR\|UR` | +1 copia (tope 4) |
| `raido` (pulso) | ᚱ `U,DR,DL,DR` | suelta un pulso de 4 casillas por glifo (tope 12) |
| `suelo` | ᛒ `D\|DR,DL,DR,DL` | se planta en una casilla (`magia/glifo_suelo.gd`) |
| `posicion` | ᛜ `DL,DR,UR,UL` | nace donde apuntas |

- `barrera` sigue en la tabla para laboratorios, sin trazo; los kits de demo no entregan barrera ni altura
  (`Repertoire.GLIFOS_FUERA_DE_DEMO`).
- `atraccion`, `espejo` y `amplificar` avisan «Aún sin uso» (`Receta3D.APARCADOS`). `levitacion` es un alias de `altura`.
- Qué glifos de forma no conviven en una página: `Sigils.formas_chocan` (DECISIONES_VIGENTES §2).

---

## El lenguaje de glifos: `Hechizo.construir`

**No hay combinaciones escritas a mano una a una**: sello y glifos modifican los mismos campos de `Hechizo`
(`nucleo/hechizo.gd`), así que un glifo nuevo no obliga a decidir qué hace con todos los anteriores. Ver `docs/HECHIZO_CLASE.md`
y `docs/GLIFOS_RECETA.md`.

Cada glifo es una entrada de `Sigils.GLIFOS` (modificadores, recarga, tinta y momento en que actúa); cada elemento aporta los campos
de su `.tres` y sus `RuneData.modificadores`. Un modificador es `{campo, op, valor, tope, desde, salta, hasta}`, con `op` = `fija`,
`suma`, `suma_primero`, `suma_decreciente`, `multiplica`, `minimo` o `anade` (eventos).

El orden de `Hechizo.construir(elemento, contadores, calidad, permitir_cinematico, orden)`:

1. si el orden de dibujo tiene un disparador, se parte en padre e hijo;
2. defectos y modificadores del elemento (sin gravedad: `GRAVEDAD_EN_HECHIZOS = false`);
3. modificadores de los glifos, en el orden de la tabla: fijar y sumar, multiplicar, topes y mínimos;
4. rebote suma vuelo y el muro intercambia ejes; después daño, límites globales (`_limitar`), derivados y pares con orden.

`contadores` es un multiconjunto; la calidad del trazo no resta nada (`Sigils.QUALITY_MIN = 1.0`). El orden de dibujo solo cuenta aquí:

| dibujo | efecto |
|---|---|
| flecha antes de repetición | ráfaga: las copias salen en fila (`ORDEN_PARES`) |
| barrera antes de crecer | late en vez de crecer (`ORDEN_PARES`) |
| carga entre flecha y otra forma | lo de después nace donde se para el proyectil (`DISPARADOR`) |

### Lo que emerge

Qué es por dentro lo decide el elemento (el estado de la materia de su `.tres`):

| página | resultado |
|---|---|
| fuego o agua sin glifos | toque en la casilla de delante (`como_toque`) |
| tierra sin glifos | piedra que levita y te sigue (`es_piedra_tierra`) |
| haz (ᛁ horizontal) | rayo instantáneo de 2 casillas (`Hechizo.HAZ_CORTO`, 29/12); más ᛁ no lo alargan, calientan más al sostenerlo |
| muro (ᛁ vertical) | muro delante; el elemento decide si bloquea (`muro_geo`) |
| flecha · muro + flecha | proyectil · el muro nace delante y avanza |
| líquido que crece, quieto y redondo | estalla al acabar (`estalla`) |

### Lo que cuesta, lo que daña y sus topes

- **Tinta** (`nucleo/dano.gd`): base 8, 18 o 34 (0–1, 2–3, 4 o más glifos), más el aporte `tinta` de cada glifo y los recargos
  (copias, hijos, efecto continuo). El toque cuesta 4.
- **Daño**: 12, 24 o 40 según los glifos ofensivos (0–2, 3–4, 5 o más; `Sigils.peso_dano`), por el multiplicador del elemento.
- **Por glifo**, en su línea de la tabla. **Globales**: semieje 3 m en horizontal y 6 m en alto, distancia 8 m, vida 25 s, 8 copias. Los 6
  glifos por página (`MAX_GLIFOS`) los aplica el libro (`Grimorio.limite_glifos`), no `construir`.
- **Por lanzamiento**: 32 hechizos vivos (`MAX_VIVOS`) y 2 niveles de hijos (`MAX_PROFUNDIDAD`). Los hijos salen de `EVENTOS`,
  que solo admiten las acciones de `ACCIONES`.

---

## Reconocimiento de gestos

| archivo | qué hace |
|---|---|
| `presentacion/ui/libro_rojo/libro_rojo_trazos.gd` | rectifica el trazo (`nucleo/gesture_rectify.gd`) y decide cuándo cerrar el gesto |
| `presentacion/ui/libro_rojo/libro_rojo_gesto.gd` | entrega el gesto al lanzador, explica los rechazos y graba muestras |
| `magia/grimorio.gd` | `add_gesture`: reconoce y coloca el sello o glifo |
| `nucleo/trazos_rectos.gd` | el reconocedor en uso (`Grimorio.METODO_TRAZO = "rectos"`) |

### Trazos rectos

Se lee la **secuencia de direcciones** de cada trazo, no el parecido de la forma; no hay nada que grabar.
- Cada tramo admite ±45° (`TOLERANCIA`); los tramos cortos se descartan y un garabato queda ilegible.
- Vale en cualquier sentido y orden de trazos; algunas runas admiten otra forma (`OTRAS_FORMAS_*`).
- Un empate o nada dentro de la tolerancia se **rechaza**, diciendo a qué se parece: fallar es gratis, equivocarse de runa no.
- Sellos y glifos solo compiten dentro de su familia, y las direcciones se leen respecto a la página, no al hueco.
- Una raya sola se resuelve antes (`Grimorio._is_straight`): horizontal es haz y vertical, muro. Vigila la tabla `herramientas/prueba_trazos_rectos.gd`.

### El reconocedor $P

`nucleo/gesture_recognizer.gd` ($P, nube de puntos; Vatavu, Anthony y Wobbrock, licencia New BSD) compara con las muestras de
`nucleo/gesture_library.tres`. Es la alternativa (`METODO_TRAZO = "plantillas"`) y el respaldo de los glifos sin trazo. Rechaza por
**margen** entre los dos primeros candidatos (`MIN_MARGIN`), porque el parecido no separa aciertos de garabatos.

En el libro, solo desde el editor, `G` graba muestras: `← →` eligen gesto, `Retroceso` borra la última y `Supr` dos veces, todas.
`tools/podar_gestos.py` limpia la biblioteca.

---

## Las piezas del sistema

Cadena: trazo → `Grimorio` (página) → `Lanzador3D` (conjurar) → `HechizoVivo` (en el mundo) → `on_spell_hit` del objeto o enemigo. El diseño de los hechizos está en `docs/DECISIONES_VIGENTES.md` §2.

### Datos: runas, elementos y `Hechizo`

- `nucleo/runes.gd` (`Runes`): `enum Type` y `enum Pattern`. El orden no se cambia (los `.tres` guardan números): lo nuevo va al final.
- `nucleo/rune_data.gd` (`RuneData`): `rune_type`, `display_name`, `color`, `glyph`, `damage`, `tags`, `cinematico`, `estado` (solido, liquido, plasma, energia, gas, campo), `persiste`, `empuje`, `pisable`, `deja` y `modificadores` (`{campo_de_Hechizo: {op, valor, tope}}`). Un elemento nuevo se registra en `rune_database` de `magia/grimorio.gd`.

| `.tres` de `nucleo/` | tags | estado |
|---|---|---|
| fire | fuego, calor | plasma |
| water | agua | liquido |
| wind | viento | gas |
| earth | tierra | solido |
| lightning | rayo, electrico | energia |
| ice | hielo, frio | solido |
| time | tiempo, disipar, cinematico | campo |
| magma | fuego, calor, tierra, magma | plasma |
| naturaleza | agua, tierra, naturaleza | liquido |

`magma` y `naturaleza` no se dibujan: salen de parejas de sellos (`nucleo/combos_sellos.gd`).

- `nucleo/hechizo.gd` (`Hechizo`): solo datos. Se crea con `Hechizo.construir(elemento, contadores, calidad_trazo, permitir_cinematico, orden)`: valores por defecto → modificadores del elemento → de los glifos (`nucleo/sigils.gd`) → topes → derivados. Devuelve `null` para una runa cinemática sin permiso. Longitudes en casillas y velocidades en casillas/s; `HechizoVivo` las pasa a unidades con `Terreno3D.casilla`.

### `Lanzador3D`: del libro al disparo

`magia/grimorio.gd` (`Grimorio`, grupo `spellcaster`) guarda las páginas y reconoce el trazo. `magia/lanzador_3d.gd` (`Lanzador3D`) hereda de él a través de las capas de `magia/lanzador/`:

| Capa | Qué hay |
|---|---|
| `lanzador_datos`, `lanzador_clases` | constantes y estado; `Receta3D`, `ZonaV2`, `SolidezV2`, `BarreraFuego` |
| `lanzador_interfaz`, `lanzador_apuntado` | `cast_page`, `receta_de_ficha`, `pulsar_pagina`, `_preparar_pagina` |
| `lanzador_disparo`, `lanzador_haz` | `lanzar_ahora`, conjuro, `lanzar_hechizo`; haz sostenido |
| `lanzador_trazado` | `trazar`, `_rayo_areas`, `_golpear` |
| `lanzador_construccion` | tierra, losas, suelos y `al_impactar` |

1. **Componer.** Cada trazo entra en la página con `add_gesture`: el sector 0 es el elemento, el resto glifos.
2. **Lanzar.** Desde el libro, `cast_page` (con el jugador parado y el tiempo al 0,3); con las teclas 1/2/3 y el libro cerrado, `pulsar_pagina`/`soltar_pagina` (tiempo al 0,7, se puede andar, clic derecho o Esc cancela).
3. **Comprobar** (`_preparar_pagina`): elemento, restricciones, glifos, recarga, altura y tinta. Los glifos de todos los sectores se funden en un solo `Hechizo`.
4. **Apuntar.** El ratón da la dirección y el hechizo nace en la jugadora. Los de `en_punto` nacen donde se apunta, recortado a `ALCANCE_ORIGEN` (3 casillas); con el glifo `posicion`, en el punto señalado.
5. **Disparar** (`lanzar_ahora`): tinta y recarga se cobran al soltar (`cancelar_conjuro` devuelve). El disparo sale en el `instante` del clip (`magia/cast_points.gd`; temporizador si no hay clip). La señal `conjuro_fase` avisa a los efectos.

### `HechizoVivo`

`magia/hechizo_vivo.gd` es hijo del Lanzador, sin escena ni área propias. `HechizoVivo.crear` asigna los datos antes de `add_child` y lanza el proyectil o materializa el volumen. Lo que deja en el mundo (zonas, solidez, tierra, agua) vive por su cuenta.

| Capa de `magia/hechizo_vivo/` | Qué hace |
|---|---|
| `_datos`, `_base` | constantes (`MATERIA_V2`, `CRUCES`), retrasos, golpear y marcar |
| `_vuelo`, `_choque`, `_golpes` | proyectil: avance, rebote, muros, golpes por distancia |
| `_volumen`, `_haz` | hechizo quieto u órbita; haz instantáneo |
| `_materia`, `_zonas` | qué hace al llegar según el estado; zonas que pulsan |
| `_formas`, `_eventos` | forma y eventos |

### El contrato `on_spell_hit`

Documentado en la cabecera de `magia/lanzador_3d.gd` y de `objetos/pieza_reactiva_3d.gd`. Cualquier `Area3D` en `CAPA_REACTIVO` (capa 9) con:

```
func on_spell_hit(rune_data: RuneData, direccion: Vector3, hechizo: Hechizo = null) -> void
```

- `direccion` es horizontal y unitaria, o cero. El objeto decide por `rune_data.tags` (o `nucleo/materia.gd`), nunca por `rune_type`.
- El tercer argumento solo se pasa a quien lo declara.
- Opcionales: `spell_reacts`, `spell_passes_through`, `spell_flies_over`, `carried_element`, `bloquea_proyectiles`/`refleja_a` (capa 10), `acepta_proyectil`, `bebe_materia`, `push`, `calentar(segundos, elemento)`, `apagar_fuego`, `recibir_explosion` (grupo `explosionable`), `contacto_sin_efecto`, `nivel_altura`, `punto_activacion`.
- Todo golpe pasa por `Lanzador3D._golpear`: aplica `punto_activacion`, empuje y `spell_reacts`, anota el `PlayLog` y llama a `on_spell_hit`.
- `objetos/pieza_reactiva_3d.gd` es la base común (se hereda por ruta): valores por defecto y caja de golpe.

### Cómo encuentra un hechizo lo que toca

- **Proyectil.** Cada paso mira las casillas sólidas (con la forma del modelo, `CHOQUE_POR_FORMA`), las áreas por rayo (`Lanzador3D._rayo_areas`, capas 9 y 10) y, por distancia, los grupos `combate3d` y `reactivo3d`. Cada objeto se golpea una vez; más allá de `perfora` se acaba.
- **Haz.** Instantáneo. Los de `HAZ_ATRAVIESA_ENEMIGOS` (fuego, viento, magma, tierra) siguen; el resto se corta en el primer enemigo.
- **Zonas.** Se cruzan entre sí según `CRUCES` (fuego en agua: vapor; viento en fuego: llamarada; rayo en agua: descarga). `escudo_cubre` protege de sus pulsos.

### Qué hace al llegar: el estado de la materia

`MATERIA_V2` elige por `estado_materia`:

| Estado | Efecto |
|---|---|
| solido | construye tierra o hielo |
| liquido | echa volumen de agua en `AguaSim3D` |
| plasma, gas, campo | abren una `ZonaV2` que pulsa: daña, empuja o frena |
| energia | descarga por lo conductor |

La materia dura `persiste` + `permanencia` segundos; con `permanencia`, además, el cuerpo del proyectil se queda ese tiempo. Con `solidez` se crea una `SolidezV2` que aguanta golpes y, con rebote, refleja.

### Lecciones de Godot

- Lo que se difiere con temporizadores usa funciones `static` o `weakref` (`_tras_espera`, `HechizoVivo._olvidar`, `Lanzador3D._borrar_si_vive`): el objeto puede haber muerto.
- `create_timer(t, false)` respeta la pausa.

---

## El mundo: objetos que reaccionan

La magia entra en el mundo por dos puertas: `on_spell_hit` (objetos y enemigos) y `Lanzador3D.al_impactar(elemento, punto, factor)` (suelo, agua y hierba), que construye una `AccionElemental` y llama a `Mundo3D.aplicar_accion` → `ReaccionesAgua3D` y `ReaccionesSuelo3D`.

`mundo/mundo_3d.gd` (`Mundo3D`) es además el reloj del suelo y de la química (§4) y emite `casilla_cambio`, `impacto`, `reaccion` (catálogo `REACCIONES`) y `logro` (catálogo `LOGROS`). `mundo/` no depende de la magia: lo que necesita de ella entra por `Callable` (`ReaccionesAgua3D.efecto`, `ReaccionesSuelo3D.clasificar`).

### El suelo

`mundo/estados_suelo_3d.gd` (`EstadosSuelo3D`, instancia `Terreno3D.estados`) es el único dueño del estado de cada casilla. Duraciones (`DURA`): helada 20 s, electrificada 6, quemada 8, mojada 20, escombro 6, vapor 4, pegajosa 6, segada permanente. La helada, al caducar, deja mojada. Barro, arcilla, ascuas, ventisca y zarzas son de `interacciones`, apagadas en campaña.

| Llega (`TRANSICIONES`) | Efecto |
|---|---|
| agua | mojada; sobre quemada, además vapor; no afecta a la helada |
| frío | helada |
| calor | helada → mojada y vapor; mojada → se seca con vapor |
| viento | quita mojada, electrificada y quemada |
| tierra | escombro: frena y para proyectiles |
| rayo | mojada → electrificada |

- Qué prende lo decide `REACCION_MATERIAL` (hierba, roca, tierra, madera, agua, arena). `MAX_CASILLAS_VIVAS` limita las casillas de cada estado.
- El shader lee `textura()` y `textura_extra()`. La señal `cambio` solo salta si algo cambia; `a_dic`/`desde_dic` van a la partida guardada.
- La helada es escarcha: solo se pisa el hielo sobre agua. Agua y frío no actúan en casillas elevadas.

### El agua

- `mundo/agua_sim_3d.gd` (`AguaSim3D`): tuberías virtuales en sub-casillas (3 por casilla), a paso fijo de 1/30 s. Guarda profundidad, flujo, hielo, fuentes y niveles fijos; conserva el volumen salvo lo que el suelo se bebe de las láminas finas. `UMBRAL_AGUA` 0,25 y `UMBRAL_NADO` 0,55.
- `mundo/reacciones_agua_3d.gd`: el agua añade volumen; el fuego derrite hielo o evapora; el hielo congela (la casilla cuenta con 5 de sus 9 sub-casillas) y atrapa.
- Dónde se queda el agua: `DECISIONES_VIGENTES.md` §3.

### Electricidad

`objetos/emisor_rayo_3d.gd` (`EmisorRayo3D`, letra `e`) suelta cada 4 s una descarga de 1,6 s. `ola` recorre en 4 direcciones lo que `Terreno3D.conduce` (agua, bajo puente, conductores) más los cables; el hielo corta. Deja `electrificada`, activa los tótems de rayo vecinos y daña a jugadora y enemigos.

### La tierra del jugador

`construir_tierra` y `puede_construir_en` (`magia/lanzador/lanzador_construccion.gd`): 1 bloque apilado, 8 a la vez (se deshace el más viejo), 25 s con parpadeo los 3 últimos. No sobre agua, puentes, casillas bloqueadas ni encima de jugador o enemigo. El bloque cuenta como peso (grupo `peso`) y su solidez la lleva `Terreno3D`.

### Hierba e incendio

Autómata por casilla en `presentacion/maqueta/maqueta_estado_suelo.gd` (constantes en `maqueta_datos.gd`). Sin entrada, hierba fina; `Fase`: `CRECIDA` (bloquea), `PRENDIENDO` (1 s), `ARDIENDO` (9 s), `CENIZAS`.

| Llega | Hierba |
|---|---|
| fuego, magma | prende |
| rayo | arde directamente |
| agua, hielo, naturaleza | brota la corta |
| agua, hielo sobre fuego | apaga (cuadrado de 5×5) y deja mojado 8 s |
| viento | aviva la que arde |

El incendio salta a las 4 vecinas tras una espera, con tope de 60 casillas encendidas, y prende los objetos inflamables que toca. Lo quemado se copia al suelo (`ReaccionesSuelo3D.sincronizar_hierba`).

### `Reactivo3D` y las piezas de `objetos/`

`objetos/objetos_3d.gd` (`Reactivo3D`, capas en `objetos/reactivo/`) cubre seto, tronco, telaraña, tótem (fuego, agua, rayo), fogata, brasero, puente, placa, emisor de rayo, puerta y torre goblin, tinaja y cuenco (letra `C`). Lo que hace cada tipo sale de `PAPELES_POR_TIPO` más el export `papeles` (`+x`/`-x`). El fuego pasa entre vecinos inflamables, con cono si sopla viento. Grupos: `reactivo3d`, `flammable3d`, `brasero3d`, `sacudible3d`, `peso`. Materiales: `DECISIONES_VIGENTES.md` §4.

| Pieza | Qué hace |
|---|---|
| `Barril3D` | fuego o rayo prenden la mecha y explota en cadena; el agua lo apaga; rueda |
| `Compuerta3D` | cierra o abre una casilla de cauce; puede ser roca que abre una explosión |
| `Cuerda3D` | arde y suelta lo que sujeta |
| `Enredadera3D` | brota, se quema, se deshace |
| `Flotador3D` | cuerpo que flota y sigue la corriente |
| `Molino3D` | gira con la corriente; un hechizo de agua le da impulso |
| `NexoRayo3D` | pila que conduce mientras está mojada |
| `NivelAgua3D` | detector de nivel (`nivel_alcanzado`) |
| `PuenteReactivo3D` | losas que emergen sobre el agua (letra `P`) |
| `Pulsador3D` | activación por magia, agua, presencia o palanca |
| `Surtidor3D` | con agua llena un cauce seco |
| `TroncoEstanque3D`, `TroncoPuente3D` | puente al subir el agua; o al quemarse |
| `ContadorReactivos3D` | cuenta los encendidos |
| `MuroAgrietado3D` | cae con golpes de tierra, explosión o choque térmico |
| `Lava3D` | prende lo cercano; agua o hielo la vuelven roca pisable |

Muro y lava se colocan desde los mapas como piezas de puzle (claves en `escenas/puzle/puzle_datos.gd`).

### Enemigos

`enemigos/combate_3d.gd` (`Combate3D`) es un hijo del modelo (`Combate3D.equipar`), en los grupos `combate3d` y `goblins`. Capas en `enemigos/combate/`: datos, estados, daño, movimiento, elemental, empuje, IA y ataques, visual y muerte.

- **IA:** patrulla, persigue, busca y vuelve. Detecta a 5,75 u, suelta a 10 u y olvida tras 3,5 s sin ver.
- **Cifras** (`combate_datos.gd`): vida 50; golpe 20 tras 0,6 s de preparación, a 1,2 u. El arquero dispara a 6,5 u (20 si es de puesto) apuntando con adelanto y retrocede a menos de 2,4.
- **Daño** (`nucleo/dano.gd`): débil ×1,5, resiste ×0,75, defensa plana. Los goblins no traen debilidad de serie: se pone con `debil=`/`resiste=`.
- **Estados** (`combate_danio.gd`): quema, mojado, congelado, aturdido, ralentizado. Fuego sobre mojado hace vapor y seca; rayo o hielo sobre mojado pegan ×1,5 (el rayo salta a otro); hay además costra, sofocado y enraizado.
- **Muerte:** botín por tabla y zona (`nucleo/botin.gd`); quien cae en agua honda se ahoga sin botín. Avisa con `Estado.i().enemigo_muerto`.
- Las constantes `static var` se pueden ajustar en vivo desde un laboratorio.

Heredan de `Combate3D`, entre otros, `AnimaCompana`, `Chaman`, `Gatopedro3D` (huye), `Golem3D`, `Limo3D` y `MouroEspectro`. El jefe es clase aparte: `enemigos/elemental_jefe.gd` (`ElementalJefe`, capas en `enemigos/elemental/`; en el juego, Xigantón).

**Escudo** (`enemigos/escudo_3d.gd`, `Escudo3D.equipar`): para lo que llega en un cono frontal de 120°; el fuego lo prende y se consume en 4 s, mientras el goblin sigue avanzando tras él. Los guerreros que crea el nivel desde su mapa nacen con él (`GUERREROS_SIEMPRE`, 30/12); el resto, solo si se le equipa. Es el patrón para componentes: nodo hijo y una consulta.

---

## Vista 3D

### La casilla y las alturas

Una casilla mide `S` = 2,3 u (`presentacion/maqueta/maqueta_datos.gd`; `Terreno3D.casilla`). Un nivel de altura es `S × 0,45` (`Terreno3D.ALTO_NIVEL`). El agua queda 0,04 u bajo el suelo (`ALTO_AGUA`).

### La cámara

Criterio: `DECISIONES_VIGENTES.md` §1.

| Cámara | Dónde | Cómo |
|---|---|---|
| Maqueta (ortográfica) | `presentacion/prueba_test2.gd`, `maqueta/maqueta_camara.gd` | `INCLINACION` 45° desde la vertical, sigue a la jugadora, zoom con + y − |
| A (perspectiva) | `presentacion/camara_perspectiva_3d.gd`, con `modo_inicial = 1` | sigue por detrás; el ratón capturado gira la vista y acerca o aleja el punto apuntado |

- La cámara A hereda de la maqueta y es con la que arrancan las escenas de la ruta.
- En la cámara A, `Z` y `C` mantenidas también giran la vista (`GIRO_TECLAS`); `C` es además la guardia de fábrica.
- En la ortográfica, el giro con Z/C solo existe si la escena activa `camara_gira`.
- Cada escena puede fijar `inclinacion_camara` y `zoom_camara`. Las salas de cámara salen de las líneas `; camara` del mapa (`presentacion/camara_salas.gd`).

### Oclusión, colisión y coste

- `presentacion/ocluso_3d.gd` (`Ocluso3D`): descarte con trama alrededor de la jugadora y viento de copas. En la ortográfica el decorado se ve entero y la jugadora con contorno; en la cámara A se abre un claro (`RADIO_HUECO`).
- Física: Jolt. La colisión de una pieza se mide sobre su modelo (`mundo/colision_pieza.gd`, `ColisionPieza`), en la capa 11 (`Terreno3D.CAPA_SOLIDO`); criterio en §6.
- `presentacion/malla_reducida_3d.gd` (`MallaReducida3D`): árboles y paredes de cueva proyectan sombra con una copia reducida (export `sombra_reducida`).

---

## Niveles: una maqueta y sus reglas

No hay un motor padre del que hereden los niveles. Hay **una sola maqueta**, `PruebaTest2` (`presentacion/prueba_test2.gd`, con sus capas en
`presentacion/maqueta/`). La escena de cada nivel la configura con unos `@export` (`maqueta_datos.gd`) y le cuelga sus reglas.

| export | qué elige |
|---|---|
| `nivel` | qué plano carga (de serie `test2`) |
| `reglas` | reglas por nombre: `""`, `"jugabilidad"` o `"bosque"` |
| `kit` | repertorio de arranque; en los niveles de la ruta lo decide `Niveles` (`Lanzador3D.progresion_de`) |
| `estilo`, `zona_luz` y el resto | bioma, luz, agua, cámara y acabado |

El juego arranca en `escenas/Arranque.tscn`, que carga el menú principal; «Nueva partida» entra en `Niveles.NIVEL_INICIAL` (`Cueva_Terrafina`).
`nucleo/niveles.gd` tiene la tabla nombre → escena (`ESCENAS`), la ruta (`RUTA_DEMO`), sus subniveles (`SUBNIVELES`) y los hechizos que añade
cada nivel (`HECHIZOS_RUTA`). El diseño de la ruta está en `docs/DECISIONES_VIGENTES.md` §1.

### De dónde sale el plano

Por dentro, un nivel **es un plano de letras**, que la maqueta toma de:

1. **Una constante en código**, para `jugabilidad` (`Jugabilidad3D.MAPA`) y `pruebas` (`NivelPruebas.MAPA`).
2. **Un nivel editable** `mundo/datos_nivel/Nivel_<Nombre>.tscn`, si existe y `usar_escena` está puesto: `GridMap` *Suelo*, *Piezas* y *Borde*
   (instancias de escenas de pieza) y *Marcadores* (`Marcador3D`).
3. **Un mapa en texto** `mundo/datos_nivel/mapas/<nivel>.txt` (`HorneadorNivel.leer_mapa`).

Si no hay ninguno, carga `DatosTest2.MAPA_TEST2` (`mundo/datos_nivel/datos_test2.gd`).

| líneas del `.txt` | quién las lee |
|---|---|
| `; azar_suelo`, `; giro x y grados` | `HorneadorNivel.leer_mapa` |
| `; nombre`, `; marcador`, `; decorado` | `HorneadorNivel.leer_extras` |
| `; pieza`, `; puzle` | `Puzle3D` (la gramática está en la cabecera de `escenas/puzle.gd`) |
| `; zona x0,y0..x1,y1 <luz> [clave=valor…]` | `Zonas3D` (vale aunque el plano salga de un `.tscn`) |
| `; desnivel`, `; rampa` | las cuestas (`mundo/cuestas_3d.gd`) |

**La leyenda** está en `Marcador3D.LETRAS` (`mundo/marcador_3d.gd`: grupo, tipo y pieza). Qué monta cada letra lo decide `_colocar_letras`
(`maqueta_letras_nivel.gd`): de ahí salen la jugadora (`S`), los enemigos (`W`, `A`, `G`), los NPC (`n`, `Q`, `M`, `m`) y los reactivos.

**Hornear** (F9, `mundo/hornear_nivel.gd`) pasa lo que se ve a un `Nivel_<Nombre>.tscn` editable. Si ya existe, lo aparta como `_copia_<hora>`.
`HorneadorNivel.existe_nivel` compara el nombre exacto porque en Windows `ResourceLoader.exists` no distingue mayúsculas.

### Qué monta la maqueta

`PruebaTest2._ready`, en este orden:

1. `Mundo3D` (el primero: es dueño del estado del suelo), el plano y `Terreno3D.cargar_datos`.
2. Entorno, sol, luz de zona y posproceso.
3. Los nodos *Decorado* y *Efectos*, `Vfx3D`, y `ReaccionesVfx3D` y `Logros3D` enganchados a las señales del mundo.
4. Suelo, letras, canal, agua simulada, extras, el `.tscn` del nivel, lotes `MultiMesh`, hierba y ambiente.
5. Cámara, precalentado de VFX tras un velo y `Jugador3D.montar(self)`.
6. Los VFX de conjuro y proyectil, `Realce3D`, `Zonas3D`, ciclo de día, ambiente sonoro, `Capacidades3D` y la solidez por colisión real.
7. La partida guardada, si se continúa, y `reglas.iniciar(self)`.
8. El acabado de bosque y los árboles por distancia, donde toca.

**Zonas.** Cada rectángulo lleva una fila de `LuzZona3D.ZONAS` y, si se quiere, zoom, tilt-shift, tiempo de mezcla, nombre, botín y rótulo de
entrada. Si dos se pisan, manda la última; fuera de todas, la `zona_luz` de la escena. La sintaxis está en la cabecera de
`presentacion/zonas_3d.gd`.

Las **reglas** se enganchan de dos maneras:

- **Por nombre** (`reglas`), con un contrato sin tipo: `registrar_losa` y `registrar_npc` al colocar letras, `colocar(mundo)` antes de agrupar
  los lotes e `iniciar(mundo)` al final. Así van `Jugabilidad3D` y `Bosque3D`.
- **Como nodo hijo** que difiere un `iniciar(get_parent())`: `Puzle3D` (`escenas/puzle/`) y las reglas propias de un nivel
  (`escenas/bosque_01_3d.gd`…).

Las tiendas son `Tiendas` (`nucleo/tiendas.gd`, con sus datos en `nucleo/datos/tiendas.tsv`) y `TiendaUI`; la caja de diálogo común es
`CajaDialogo`.

> **Las constantes de la maqueta son contrato:** `Jugador3D.montar`, entre otros, lee las de la maqueta con `ConstantesGuion.de`, que recorre
> todas las capas (`get_script_constant_map` solo ve las de la última).

### Viajar entre niveles

Las piezas `salida` y `entrada` (`objetos/salida_nivel_3d.gd`) piden el viaje a `Niveles.ir_a`, que autoguarda, funde a negro y carga el nivel
de destino **desde cero**. `Estado`, `Flags`, `Misiones` y el repertorio persisten solos; la vida pasa por `Niveles.vida_pendiente`.

Por eso **lo resuelto tiene que estar en flags** y leerse al montar: rompibles (`<nivel>.rompible.<id>`), `abierto=` en puertas y cofres,
`flag=` en vigías (una sala limpia no se repuebla). Una regla `cuando=flag.…` salta también una vez al montar si la flag ya está puesta. Lo
que viva solo en variables de un guion de nivel se pierde. Lo vigilan `herramientas/prueba_mapa_abierto.gd` y
`herramientas/prueba_ruta_demo.gd`.

### Lo que cuesta

La maqueta suma cerca de 10.000 líneas y mezcla cargador, dibujo, shaders, hierba y una API para el juego. La partición en cargador y maqueta
que propone `docs/ARQUITECTURA_MODULAR.md` no está hecha (las capas son una sola cadena de herencia):

- **Lee constantes de los niveles** y tiene casos por nombre (`nivel == "Bosque"`).
- **Las reglas tocan privados de la maqueta** (`_jugador`, `_bloqueadas`, `_props`…). El bloqueo en juego pasa siempre por
  `_bloquear` / `_liberar` o por `Terreno3D`.

Lecciones que siguen mandando:

- **Los estáticos sobreviven a la escena:** `_exit_tree` limpia `Terreno3D` y el hitstop de `Logros3D`.
- **El `.tscn` del nivel se instancia fuera del árbol** para leerlo y hay que liberarlo a mano.
- **El motor de física no ve los cuerpos nuevos** hasta que pasa algún fotograma de física: la solidez por nodos tiene que esperarlos.

---

## Test 2: el mapa de los elementos

`PruebaTest2.tscn`, sin configurar nada, carga Test 2 (`Nivel_Test2.tscn` sobre `DatosTest2`): un mapa de cámaras rotuladas por elemento
(`DatosTest2.ROTULOS`), con los mecanismos que dan sus letras. **No tiene lógica de prueba superada** y arranca con el repertorio `todo`.
No está en la ruta.

El papel de laboratorio lo cubre `laboratorios/`: `LabRecetas3D`, `LabHechizos3D`, los de puzles (`LabPuzlesFuego3D`, `LabPuzlesAgua3D`,
`LabPuzlesTierra3D`) y `LabPlaytestEoW`.

---

## Animación

Cada personaje es **un modelo 3D vivo** animado por un `AnimationPlayer`. Lo monta `Pj3D` (`jugador/pj_3d.gd`, capas en `jugador/pj/`) para la
jugadora, los goblins, las bestias y los NPC.

| qué | dónde |
|---|---|
| Carga: `cargar(id)` abre `arte/modelos/<id>.glb`, lo apoya, prepara materiales, correcciones, equipo y sombra, y arranca en `idle`; sin GLB avisa y devuelve `false` | `pj_3d.gd` |
| Variantes que comparten modelo (`MODELO_DE`) | `pj/pj_datos.gd` |
| Clips por rol, no por nombre (`SINONIMOS`), con excepciones por personaje (`CLIPS_DE`) | `pj/pj_datos.gd` |
| Clips prestados de otro esqueleto (retarget) | `jugador/clips_familia.gd` |
| Un clip de lanzar por forma (`ANIM_CAST`: proyectil, corro, columna y muro); sin él, `leer` | `pj/pj_datos.gd` |
| Máquina de estados, lo único que reproduce clips; los enemigos usan `GRAFO_REDUCIDO` | `jugador/arbol_anim_pj.gd` (`ArbolAnimPj`) |
| Proporciones y postura sin volver a exportar: se aplican después de la animación | `jugador/proporcion_chibi.gd`, `POSTURAS` en `pj/pj_cuerpo.gd` |

- **El personaje gira libremente** hacia donde se mueve (`mirar()`).
- **El movimiento de raíz se anula donde estorba** (`_anular_raiz`, `RAIZ_ANULADA`): quien mueve al personaje es el Juego, y si el clip
  desplaza la cadera el modelo salta al cambiar de clip.
- **La pisada va por distancia** (`DIST_PASO_ANDAR` 0,85 u, `DIST_PASO_CORRER` 1,1 u), no por fotogramas.

### La jugadora

La maqueta prueba los modelos de `PJ_JUGADOR` en orden; el primero es **`jugadora_intermedia`** y el primer respaldo, `jugadora_base`.

- **Ropa por piezas** (`Ropa3D`, `arte/modelos/ropa.json`): `ROPA_FIJA` (`conjunto_int`) no se quita nunca; encima va el atuendo,
  `ROPA_POR_DEFECTO` al empezar (`pj/pj_equipo.gd`).
- **Clips:** su entrada de `ClipsFamilia.FUENTES`, sobre el mismo esqueleto que `jugadora_base`. Sus retoques están en
  `jugador/correcciones_revision_jugadora.gd`.
- **El grimorio:** colgado por `Equipo3D.EQUIPO`; en las manos, `pj/pj_libro.gd` (`libro_mano`, `POSE_LIBRO_BRAZO`) y
  `jugador/brazo_libro_3d.gd`.
- **El proyectil nace en la mano** (`_salida_de_mano`, `magia/lanzador/lanzador_disparo.gd`). `Hechizo.ALTURA_MANO_U` queda para cuando no hay
  esqueleto.

---

## Efectos visuales

**El juego no decide partículas.** La lógica avisa (una señal de `Mundo3D`, una fase del conjuro, un hechizo que nace) y la presentación decide
cómo se ve. Todo está en `presentacion/`.

| pieza | qué dibuja | quién la dispara |
|---|---|---|
| `Vfx3D` (`vfx_3d.gd`) | llamas, fuego fijo y de pared, vapor, ceniza, chispazo, salpicadura, temblor | reactivos, maqueta y Lanzador |
| `VfxToyJuego` (`vfx_toy_juego.gd`) y `vfx/toy/` | los hechizos de fuego, agua, hielo, rayo, magma, viento y tierra: carga, vuelo, volumen e impacto | `conjuro_fase`, `hechizo_v2` y cada `HechizoVivo` |
| `HazGasJuego` (`vfx/toy/haz_gas_juego.gd`, sobre `vfx/haz_gas/`) | el haz como gas, contra los sólidos del nivel | lo que ya calculó `HechizoVivo` |
| `VfxElemento3D`, `ConjuroVfx3D`, `VfxKit3D`, `vfx_elementos/` | proyectil, forma en la mano y piezas comunes de lo que no dibuja el toy | las mismas señales |
| `GlifoComunVfx`, `GlifoSueloVfx` (`vfx/`) | efectos comunes de glifo y el glifo de Suelo | Lanzador |
| `VfxEstado3D` | el volumen según el estado de la materia; apagado de serie, F8 lo enciende | `hechizo_v2` |
| `ReaccionesVfx3D` + `VfxReaccion3D` | una reacción con nombre → efecto y sonido | `Mundo3D.reaccion` |
| `Logros3D` | la respuesta a un logro: sonido, partículas, rótulo, hitstop, zoom y pulso | `Mundo3D.logro` |
| `PulsoPantalla3D` | desenfoque radial desde el punto del suceso | `Logros3D`, barril, geoda |
| `LuzTitila3D` | la luz de un fuego que titila | cada fuego que dura |
| `Realce3D` | borde de luz en lo que reaccionaría al hechizo preparado (`spell_reacts`) | libro abierto o apuntando |
| `NieblaFoso3D` | bruma en cauces secos hondos (no se monta si la orilla general ya dibuja el fondo) | la maqueta |

- **El selector del toy** es `magic_symbols/vfx_procedural` en `project.godot` (encendido), con la lista de elementos en
  `vfx_procedural_elementos`. Un solo renderizador por hechizo (`VfxToyJuego.usa_toy`).
- **Los estallidos cuelgan de `Vfx3D`, no del objeto**, porque el objeto suele desaparecer y un hijo se va con él: la ceniza se pide antes del
  `queue_free`. Las llamas de un cuerpo o de una flecha sí cuelgan de él para seguirlo.
- **Se precalienta** al cargar, tras el velo «Preparando efectos...» (`presentacion/calentador_shaders.gd`), para que no haya tirón la primera
  vez.
- **Presupuesto:** `Vfx3D`, 10 llamas completas, 3 luces de llama y 40 restos; `VfxEstado3D`, 2 luces y 400 partículas; toys, 12 vivos y como
  mucho una luz por hechizo.
- **Los giros van en `_process`, no en un tween en bucle**, para que mueran con su padre.

---

## Bloqueo físico vs. detección de hechizos

Son dos cosas distintas, y van por capas de física (`magia/lanzador/lanzador_datos.gd`):

| capa | constante | qué hay |
|---|---|---|
| 9 | `CAPA_REACTIVO` | `Area3D` con `on_spell_hit`: lo que recibe un hechizo |
| 10 | `CAPA_BLOQUEO` | zonas que paran o devuelven proyectiles |
| 11 | `CAPA_SOLIDO` (= `Terreno3D.CAPA_SOLIDO`) | la colisión real de las piezas: lo que choca |

**Recibir un hechizo.** El contrato (`on_spell_hit`, `spell_reacts`, `nivel_altura`…) está en la cabecera de `objetos/pieza_reactiva_3d.gd`. Un
objeto deja de reaccionar con `collision_layer = 0`. Los `Reactivo3D` de la maqueta nacen con capa 0 y `Jugador3D.montar` les añade
`CAPA_REACTIVO`.

**Andar.** La jugadora no es un cuerpo físico: es un `Node3D` que pregunta a `Terreno3D` (`pisable`, `choca_huella`). La solidez sale de una
**fuente intercambiable** (`mundo/terreno_3d.gd`):

- `FuenteCasillas`: por casillas, para los mapas de letras.
- `FuenteNodos`: por la colisión real de las piezas. La jugadora roza la forma con una esfera de 0,25 u (`RADIO_CUERPO`); para lo demás, la
  casilla cuenta como bloqueada entera cuando la forma toca su 50 % central (`FRACCION_CENTRO`), porque con casi toda la casilla se cerraban
  pasillos.

Lo que se crea jugando se bloquea con `Terreno3D.bloquear_celda` / `liberar_celda`, que avisan con `casilla_cambio("bloqueo")`. Las formas de
las piezas las mide `ColisionPieza` sobre el modelo, por trozos: un solo casco o una caja levantan muros invisibles.

**Chocar un hechizo.** Además de las casillas, el vuelo mira la forma de lo que hay dentro (`HechizoVivo.CHOQUE_POR_FORMA`,
`magia/hechizo_vivo/hechizo_vivo_choque.gd` y `magia/formas_hechizo.gd`), y el decorado más bajo que `ALTO_BAJO_U` (0,75 u) no lo para. La
regla de diseño está en `docs/DECISIONES_VIGENTES.md` §2 y §6.

---

## Interfaz y estados de partida

| pieza (`presentacion/ui/`) | quién la monta | capa |
|---|---|---|
| vida, tinta y consumible (`hud_eow.gd`) | `Jugador3D._construir_hud` (`jugador/jugador/jugador_efectos.gd`) | 9 |
| páginas (`page_hud.gd`), avisos, línea de misión y marcador (`mision_hud.gd`, `marcador_mision.gd`), icono de guardado | `Lanzador3D.construir_interfaz` (`magia/lanzador/lanzador_interfaz.gd`), «InterfazLanzador» | 10 |
| paleta de runas de pruebas (`rune_palette.gd`, F1; arranca oculta) | la misma función | 10 |
| libro de hechizos (`libro_rojo.gd`, `LibroRojo`; aspecto según `libro_ui` del kit, «verde» de serie) | la misma función | 20 |
| menú de la bolsa, equipo, misiones y mapa (`menu_pestanas.gd`, `MenuPestanas`) | la misma función | 30 |
| pausa (`menu_pausa.gd`) | la misma función | 31 |
| pantalla de muerte (`pantalla_muerte.gd`) | `Jugador3D.montar` | 40 |

- `spellbook.gd` sigue montado (hay código y pruebas que lo usan), pero con `LibroRojo` presente no responde a la tecla del libro.
- El HUD de páginas y los libros encuentran al Lanzador por el grupo `"spellcaster"`.
- Las teclas son acciones del InputMap, remapeables (`nucleo/controles.gd`): `I` bolsa, `B` equipo, `J` misiones, `M` mapa, `T`/`H` libro.

**Estado y guardado.**

- `Estado.i()` (`nucleo/estado.gd`, no es autoload): oro, mochila (12 huecos, hasta 24), bolsillo, rueda de lanzables, mejoras y vida máxima.
- `Misiones.i()` y `Flags.i()`: misiones y banderas del mundo.
- `Partida` (`nucleo/partida.gd`) lo reúne todo en `user://partidas/ranura_<n>.json`. Los puntos de guardado escriben en `ranura_actual` (1 de fábrica). La ranura 0 es el autoguardado: al cambiar de nivel, al completar una misión, al poner una bandera de progreso y al salir. En headless no se autoguarda.
- Lo que vive en el nivel (posición, vida, ropa) llega a `Partida.guardar` en `extra`; la `Tinta` viva se registra en `Partida.tinta`.
- Un archivo ilegible o de versión desconocida solo avisa: no toca la partida en curso.

**Morir.** `recibir_dano` (`jugador/jugador/jugador_dano.gd`) ignora golpes con la jugadora muerta o invulnerable (0,6 s). Al llegar a 0, `_morir` llama a `PantallaMuerte` (no pausa el árbol; reaparece sola) y `reaparecer` la deja en `puntos_inicio` con vida, aguante y tinta llenos. `puntos_inicio` lo mueven las reglas de cada nivel.

**Fin de nivel.** Las reglas emiten el logro `nivel_completado`; al viajar puede salir `ResumenNivel`. El final de la demo es `nucleo/fin_demo.gd`.

**Pausa.**

- El menú de pestañas, la pausa y `LibroRojo` pausan el árbol; una interfaz que deba seguir viva usa `PROCESS_MODE_ALWAYS`.
- Quien pausa, despausa también en `_exit_tree` (`MenuPestanas`): cambiar de escena no puede dejar el mundo congelado.
- El libro no se abre en combate (`libro_bloqueado_por_combate`).

---

## Arte

La dirección de arte está en `docs/ARTE.md`. Aquí solo va **cómo llega al juego**.

| qué | dónde queda | quién lo lee |
|---|---|---|
| Personajes y enemigos (GLB con esqueleto y clips) | `arte/modelos/<id>.glb` | `Pj3D` (ver *Animación*) |
| Equipo (armas, libros, brazal) | `arte/equipo/` | `Equipo3D` |
| Piezas de escenario de Meshy | `arte/meshy/piezas/<id>.glb` | `Pieza3D` (`mundo/pieza_3d.gd`) |
| Piezas listas para el nivel | `arte/piezas/<id>.tscn` (`herramientas/generador_piezas*.gd`, `generar_piezas_*.gd`) | el editor y los niveles |
| Niveles | mapa `mundo/datos_nivel/mapas/<nivel>.txt` → `mundo/datos_nivel/Nivel_<Nombre>.tscn` | la maqueta (`PruebaTest2`) |
| Efectos | partículas y mallas en código: `presentacion/vfx_*.gd`, `presentacion/vfx/` | hechizos y piezas |

### El camino de una pieza: Meshy → GLB → `.tscn`

1. Meshy entrega láminas (un mesh con muchos objetos). `arte/meshy/recibir_assets.py` (`ver` → `lote` → `instalar`) las parte y reduce; los borradores quedan en `arte/meshy/aprobacion3d/` hasta que Pablo los aprueba.
2. `Pieza3D` da a cada id su medida en la casilla y su origen (centro de la base).
3. `GeneradorPiezas` escribe `arte/piezas/<id>.tscn`: modelo, `StaticBody3D` en la capa «MUNDO» y los metadatos `bloquea`, `reactivo` e `inflamable`. **Regenera todas**: una pieza retocada a mano hay que renombrarla antes.
4. La colisión sale del modelo (`mundo/colision_pieza.gd`): cascos en la franja de 0,12 a 1,6 u, para no rellenar arcos ni puertas. Modos `contorno`, `tronco`/`tronco_bajo` (bajo la copa se pasa) y `ninguna`.
5. El nivel se hornea desde el mapa de letras con F9 (`mundo/hornear_nivel.gd`) y se retoca en el editor. Un horneado anterior no se pisa: se aparta como copia.

### Coste de dibujo

Árboles y paredes de cueva proyectan su sombra con una copia reducida (`MallaReducida3D`; lista `SOMBRA_REDUCIDA` en `presentacion/maqueta/maqueta_datos.gd`). Los árboles lejanos se resuelven en `presentacion/acabado_bosque/arboles_por_distancia.gd`. Criterios: `docs/DECISIONES_VIGENTES.md` §6.

### Carpetas que Godot no debe importar

**Godot importa todo lo que haya dentro del proyecto, lo use el juego o no**, y una imagen enorme sin usar puede tumbar el arranque. Las carpetas de trabajo llevan `.gdignore` (p. ej. `arte/meshy/entrada/`, `docs/capturas/`).

---

## Decisiones de diseño

Las decisiones de diseño (alcance, cámara, hechizos, puzles, combate, arte) viven en `docs/DECISIONES_VIGENTES.md`. Las de organización del código:

- **Las reacciones de una pieza viven en la pieza.** El hechizo llama a `on_spell_hit`; la respuesta la escribe quien la recibe (contrato en la cabecera de `objetos/pieza_reactiva_3d.gd`).
- **El hechizo son datos; ejecutarlo es otra pieza.** `Hechizo` (`nucleo/hechizo.gd`, sin nodos) sale de `Hechizo.construir`; `HechizoVivo` (`magia/hechizo_vivo.gd`) lo ejecuta.
- **Un nivel es un plano y unas reglas** enganchadas a `PruebaTest2`. Ver *Niveles*.
- **Un dato, un dueño.** Estado del suelo: `EstadosSuelo3D`; agua: `AguaSim3D`; solidez: `Terreno3D`. Los demás preguntan o mandan acciones, sin leer privados con `get("_x")` (`docs/ARQUITECTURA_MODULAR.md`).
- **Contratos, no ganchos,** entre zonas con distinto dueño (`docs/PROPIETARIOS.md`).

---

## Errores que costaron caros

| regla | por qué |
|---|---|
| Pon los datos a un nodo **antes** de `add_child()` | `_ready()` corre al instante: un hechizo sin dirección todavía no se ve |
| No reordenes `Runes.Type` ni otro enum guardado; añade al final | `.tres` y escenas guardan el número, no el nombre |
| Antes de borrar un archivo, busca sus `preload` | es un error de compilación: el juego no arranca |
| El reconocedor rechaza si no hay un segundo candidato | con una sola plantilla cualquier garabato era esa runa (`nucleo/gesture_recognizer.gd`) |
| El alcance se mide por lo recorrido desde que nace, no por la distancia al origen de la escena | en mapas grandes los hechizos morían al nacer (`recorrido` en `hechizo_vivo_vuelo.gd`) |
| En un temporizador o callback diferido, pasa `weakref` a un método estático, no una lambda con `self` | da error del motor si el nodo muere antes (`hechizo_vivo_base.gd`) |
| El estado del suelo tiene un solo dueño | con dos que se contradecían, «casilla mojada» no se cumplía nunca |
| El daño que no pasa por `on_spell_hit` consulta `escudo_cubre` | los pulsos de zona van a `receive_damage` y atravesaban el escudo (`hechizo_vivo_zonas.gd`) |
| La propagación del fuego tiene tope (`MAX_ARDIENDO`, 60 casillas) | medio mapa en llamas congela una GPU integrada |
| Una casilla se bloquea entera solo si la forma cubre su parte central (`FRACCION_CENTRO`, `mundo/terreno_3d.gd`) | al bastar un roce, los pinos cerraban pasillos por los que se cabe |
| El motor no aplica las constantes de un nivel a los demás | desaparecía decorado en mapas que no eran ese |
| Lee del disco antes de editar y haz cambios parciales (`docs/PROPIETARIOS.md` §5) | reescribir un guion desde una copia vieja rompió otros niveles |

---

## Pendiente / próximos pasos naturales

Las tareas y las dudas abiertas viven en el tablero (`tablero/`, en la carpeta principal del proyecto), no en este documento.
