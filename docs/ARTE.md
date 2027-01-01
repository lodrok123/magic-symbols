# Dirección de arte

> Puesto al día el 27/12/2026 contra el código y DECISIONES_VIGENTES.

**Diorama 3D de fantasía, chibi y pastel**, con estética de cuento que contrasta con las partes oscuras de la historia. Modelos de Meshy (`.glb`)
colocados en casillas de 2,3 u como piezas `.tscn`. La dirección vigente la manda `docs/DECISIONES_VIGENTES.md` §6; si algo de aquí choca, manda aquella.

**Cámara.** Lo que se juega arranca en la **cámara A** (perspectiva de persecución elevada, `presentacion/camara_perspectiva_3d.gd`; el ratón gira la
vista). La maqueta conserva debajo su cámara ortogonal, inclinada 45° (`INCLINACION`, `presentacion/maqueta/maqueta_datos.gd`; definitivos desde el 31/12, ya no son una prueba). No hay giros en pasos de
90° ni cambios de vista como mecánica (DECISIONES §1).

**Vigente (DECISIONES §6):**
- **Bosques:** copas, sombras y suelo según el concepto de la Fraga, en todos los bosques y en la cabaña. Las ruinas se quedan como estaban. Árboles por
  distancia en modo Rápido.
- **Borde de la masa del bosque:** seto continuo de poco detalle y orla de matas y helechos, con el frente donde para la jugadora; nada de rocas grises
  claras para cerrar (en prueba).
- **Ruina moura abandonada:** por sala, un resto grande, una luz y maleza; como mucho, un resto doméstico.
- **Assets sin deformar y sin decimar.**
- **Libro verde** (el más reciente) por defecto en todo.

**Gramática visual de los hechizos (regla madre):** el sello/glifo decide la macroforma y el comportamiento (silueta, dimensiones, orientación,
trayectoria, persistencia); el elemento decide la microanimación y el material (color, textura, partículas, luz). Así un elemento nuevo vale con todos
los glifos sin un VFX por combinación (`docs/DECISIONES_CHATS.md` §1).

**Referencias:** Link's Awakening (estética general y fuego), Echoes of Wisdom (diorama, desenfoque, agua), Little Goody Two Shoes (luz y saturación),
Genshin, Tears of the Kingdom (marco del inventario).

**Personajes y vegetación:**
- Personajes **chibi**. La protagonista es `jugadora_intermedia` (`PJ_JUGADOR` en `maqueta_datos.gd`). El tamaño de referencia es el del personaje
  **corriendo**, no en reposo.
- Goblins de piel verde oscuro, todos con la altura del guerrero. Excepción: el goblin asesino lleva los colores de su lámina, sin el repintado común.
- Árboles sin rojo («se ve de pegote»): verdes y amarillos en degradado; se admiten variantes otoñales.
- Sin contorno por bloque y sin biseles a 45°.
- Medidas de triángulos y rendimiento: `arte/meshy/PRESUPUESTO.md`.

**Índice.** §1 colores de elemento · §2 paletas de bioma · §9 piezas de puzle · §10 paleta cerrada y presentación · §11 arte 2D de interfaz ·
§12–§15 y §17–§18 láminas de Meshy separadas en piezas · §13 conjuro · §16 lámina «bosque» del grimorio · §19 mano 3D · §21 rejilla guía · §22 glifos ·
§23 recortador de láminas. La numeración no es correlativa: se conserva porque el código cita estos números.

---

## 1. El color de cada elemento

El color que identifica al elemento va en `RuneData.color` (`nucleo/*_rune.tres`), y de ahí salen el tinte del hechizo y el glifo del libro. La luz que
emite tira siempre hacia el blanco: una antorcha con el color del cuerpo pinta la piedra de naranja plano; con un tono claro la pinta de cálido.

| elemento | tono | cuerpo (`RuneData.color`) | hex |
|---|---|---|---|
| Fuego | 14° | `Color(0.95, 0.33, 0.12)` | `#F2551E` |
| Agua | 207° | `Color(0.16, 0.62, 0.98)` | `#2A9DFB` |
| Hielo | 194° | `Color(0.37, 0.81, 0.96)` | `#5ECFF5` |
| Tierra | 24° | `Color(0.78, 0.53, 0.35)` | `#C8875A` |
| Viento | 95° | `Color(0.56, 0.83, 0.42)` | `#8FD46A` |
| Rayo | 44° | `Color(0.95, 0.78, 0.24)` | `#F2C63C` |
| Tiempo | 265° | `Color(0.72, 0.58, 0.98)` | `#B894FA` |

El viento es verde y no casi blanco: sobre ambiente oscuro un blanco grisáceo desaparece y se confunde con el hielo y el agua. La demo usa fuego, agua y
tierra (DECISIONES §1).

---

## 2. Las paletas de los biomas

| bioma | paleta |
|---|---|
| Bosque | `#57783F` `#84973C` `#C19053` `#60543E` `#272733` |
| Ciudad | `#4E739E` `#DEB690` `#9F7D7A` `#5C5774` `#2E2E4D` |
| Cueva | `#465E86` `#6583B5` `#5F78AB` `#232A44` |
| Pantano | `#346A60` `#8CAF80` `#887F69` `#55434F` `#2B253C` |
| Cueva volcánica | `#141F2B` `#F9851E` `#90403D` `#55202B` |
| Desierto | `#D29850` `#DBA256` `#D59958` `#AC7748` `#7A5537` |

Salieron de las tiras de color de `docs/guia_arte.png`. La luz por zona la pone `presentacion/luz_zona_3d.gd` (`ZONAS`) y el Bosque usa la paleta cerrada
de §10. El ambiente no es decoración: **decide qué elemento importa**.

---

## 9. Las piezas de puzle (`PiezaPuzle3D`)

El modelo, los estados, los efectos y el sonido de cada pieza de `objetos/`, **sin tocar su lógica**. El juego instancia una por pieza, la cuelga de su
nodo y le dice en qué estado está:

```gdscript
var v: PiezaPuzle3D = PiezaPuzle3D.crear("pulsador", {"tinte": "agua"})
add_child(v)                    # origen = centro de la base; sin suelo ni colisión (la colisión es la del juego; `v.caja()` da el tamaño)
v.poner_estado("hundido")       # anima, suena y lanza el efecto; `poner_estado("hundido", false)` salta directo (sin animar ni sonar)
```

`poner_estado` devuelve `false` con un id que la familia no conoce (se ignora). Señal `estado_cambiado(id)`. Con `sonido = false` no suenan ni salen
efectos (las pruebas sin ventana). Se dibujan con los modelos de Meshy de §12; si falta un GLB o una pieza, caen a primitivas facetadas con los mismos
ids de estado y los mismos nodos.

| familia (`crear`) | medida de `CAJA` (ancho × alto × fondo, u) | estados (`poner_estado`) | opciones de `crear` / otras llamadas | efecto · sonido al cambiar |
|---|---|---|---|---|
| `pulsador` | 0,9 × 0,9 × 0,9 | `arriba` · `hundido` | `{"tinte": "magia"\|"agua"\|"presencia"}` (rojo · azul · ocre); `poner_tinte(modo)` | `boton_clic` al hundirse; el aro y el botón brillan |
| `placa` | 1,8 × 0,1 × 1,8 | `arriba` · `hundida` (la runa se enciende sola; `runa_luce = false` en las de presencia) | `poner_runa(bool)` | `placa_hunde` |
| `compuerta` | 2,2 × 1,5 × 0,42 | `cerrada` · `abierta` (la hoja baja 0,9 u en 0,6 s) | `{"material": "madera"\|"hierro"}`; `orientar(vertical)` | `compuerta_madera` + polvo |
| `compuerta_hielo` | 2,2 × 1,5 × 0,42 | `entera` · `derritiendose` (3,2 s) · `nada` | `orientar(vertical)` | `hielo_quiebra` + vapor |
| `roca` | 2,2 × 1,3 × 2,2 | `entera` · `rota` (4 cascotes que caen y quedan) | nodos `cascote_0..3` | `derrumbe` + polvo |
| `barril` | 0,9 × 0,95 × 0,9 | `entero` · `mecha` (arde `T_MECHA` = 1,2 s) · `explosion` (el barril desaparece) | `{"mecha": s, "radio": u}` | `mecha` · `explosion` + fogonazo |
| `molino` | 2,0 × 1,65 × 1,5 | `quieto` (un solo estado) | **`v.rueda`** (la gira el juego con `rueda.rotate_x(w * dt)`); eje y postes quietos; `orientar(vertical)` | — |
| `pila` | 1,1 × 0,5 × 1,1 | `seca` · `mojada` · `electrificada` | — | `agua` + salpicadura · `zumbido_electrico` + chispas; al secarse, vapor |
| `poste_nivel` | 0,3 × 2,0 × 0,3 | `apagado` · `encendido` (farolillo + luz) | `{"marca": altura}`; `poner_marca(altura)` | `prender` |
| `reja` | 2,2 × 2,4 × 0,42 | `cerrada` · `abriendose` (al acabar pasa sola a `abierta`) · `abierta` | `orientar(vertical)` | `reja_hierro` + polvo |
| `tapon_hielo` | 0,9 × 0,4 × 0,9 | `entero` · `derritiendose` · `nada` | — | `hielo_quiebra` + vapor |
| **tinaja** (el modelo `tinaja_ruina`) | el del modelo | `llena` · `vacia` | `PiezaPuzle3D.poner_estado_tinaja(pieza, "vacia")` (estática); hoy ningún código del juego la llama | `vacia`: velo pardo + vapor + `creak` |

- **La compuerta y la reja llevan el ancho en X.** Para una losa que cruza la casilla de norte a sur, `v.orientar(true)`.
- **Estados y `Pieza3D.cambiar_visual`:** estas piezas cambian de estado por dentro (movimiento + efecto + sonido); no hace falta cambiar de modelo.
  `cambiar_visual` es para lo que SÍ es otro modelo.

### 9.1 Efectos (`VfxPuzle3D`, `presentacion/vfx_puzle_3d.gd`)

Funciones estáticas, sin estado; cuelgan sus nodos de `padre` y se limpian solas. Las usa `PiezaPuzle3D` y también se llaman sueltas
(`VfxPuzle3D.polvo(self, punto)`).

| función | qué es |
|---|---|
| `salpicadura(padre, pos, esc)` | gotas que saltan y un anillo |
| `chispas(padre, pos, continuo, esc)` | chispas eléctricas; `continuo` devuelve el emisor |
| `vapor(padre, pos, esc, continuo)` | bocanadas blancas que suben |
| `fogonazo(padre, pos, radio)` | bola de luz, brasas, humo, polvo |
| `polvo(padre, pos, radio)` | nube parda a ras de suelo, piedrecitas y un aro |
| `burbujas(padre, pos, radio, continuo)` | burbujas que suben |
| `caida_chorro(padre, pos, esc, continuo)` · `anillo_caida(padre, pos, radio)` | niebla que rebota y anillo de agua |

### 9.2 Sonidos

Qué archivo y a qué volumen suena cada nombre lo dice el `CATALOGO` de `nucleo/sfx.gd`. Se llaman con `Sfx.play(nodo, "explosion")`; el tercer parámetro
opcional `tono` fija el tono (0 = aleatorio). `Sfx.llenado(nodo, nivel)` mantiene el bucle de agua mientras se llena un pozo o cuenca (ya no sube de tono
con el nivel).

## 10. La paleta cerrada y la presentación del escenario

Contraparte en código: `presentacion/paleta_3d.gd` (`Paleta3D`). Si cambia una, cambia la otra (la prueba `herramientas/prueba_presentacion.gd` comprueba
que cada color de `Paleta3D` está escrito aquí).

**Por qué una paleta cerrada.** Lo que da aspecto de diorama no es el detalle sino que todo viva en pocos verdes, dos marrones y un azul bajo la misma luz.

| Familia | Nombre en `Paleta3D` | Hex | De dónde se midió |
|---|---|---|---|
| Hierba ×3 | `HIERBA_SOMBRA` / `HIERBA` / `HIERBA_LUZ` | `8BC77E` / `9FD180` / `B2D983` | k-means (3 grupos) de `hierba_arriba` |
| Tierra ×2 | `TIERRA` / `TIERRA_FLANCO` | `835832` / `DB8F59` | `tierra_arriba` y `cuerpo` (flanco de los bloques) |
| Piedra ×2 | `PIEDRA` / `PIEDRA_OSCURA` | `B8ADB8` / `7D747C` | `losas_piedra` |
| Agua ×2 | `AGUA_SOMERA` / `AGUA_HONDA` | `70CCE8` / `3385CC` | colores estilizados de `AguaRender3D` |
| Madera | `MADERA` | `8C5C33` | piezas de puzle contrastadas con el atlas de `cofre.glb` |
| Metal | `METAL` | `5C616E` | ídem |
| Fuera de la lista | `CAMINO_ARENA` | `FDD495` | `path_arriba`: lo pinta el shader del suelo; no se usa en piezas |

**Ajuste de color.** El `adjustment` de cada `WorldEnvironment` se pone con `Paleta3D.aplicar_ajuste(env)`: brillo 1,0 · contraste 1,0 · saturación 1,1.

**Piezas de Meshy teñidas** (`Paleta3D.PIEZAS`; el tinte MULTIPLICA el albedo y conserva el dibujo pintado; acotado a 0,6–1,35 por canal):
`helecho` y `canas` → `HIERBA` 0,6 · `flores_blancas` y `hierba_alta` → `HIERBA` 0,5 · `hojas_caidas` → `TIERRA_FLANCO` 0,5 · `arbol_manglar` → verde
pantano `#5E9A6A` 0,85. NO se tiñen la tinaja ni los canales: ya son la «piedra oscura» y teñidos hacia la clara se fundían con las losas.

**Valor y contraste de los albedos.** `presentacion/albedos_3d.gd` (`Albedos3D`, export `albedos_eow` de la maqueta) los ajusta en los shaders; el suelo
se oscurece además con `OSCURECER_SUELO` = 0,78.

**Geometría blanda.** `presentacion/borde_piedras_3d.gd`: falda de 0,3 u con normales suavizadas en cada salto de altura y orilla de agua. El anillo de
cantos está apagado de serie (`con_piedras = false`). El agua del río deja ver el lecho (`prof_rio` 1,4). Sombra de contacto de decorado y piezas:
`presentacion/sombra_contacto_3d.gd`.

**Profundidad de campo (diorama).** En la maqueta, desenfoque lejano atado a la distancia al jugador (`diorama`, `diorama_fuerza`, `diorama_nitidez`; F7 lo
conmuta; no existe en Compatibilidad). Con la cámara A ese desenfoque se apaga. El acabado del bosque tiene su propio diorama de lente y color
(`presentacion/acabado_bosque/diorama.gd`).

## 11. Arte 2D de interfaz, mano y rastrojo

El arte sale de scripts de Python (Pillow) que viven junto a los PNG, en `presentacion/ui/laminas/`: `mano.py`, `iconos.py`, `bolsa.py`, `diario.py`
(+ `lib.py`). `python <script>.py <carpeta>` regenera sus PNG. Estilo: plano, contorno marrón `#6B3A2A`, brillo blanco. Un PNG pintado a mano sustituye al
generado.

| Pieza | Archivos | Notas |
|---|---|---|
| Iconos de objeto | `objeto_<id>.png` (128 × 128) | Se cargan con `BolsaUI.tex("objeto_" + id)` |
| Iconos de misión | `diario_icono_principal/secundaria.png` | Los usa `presentacion/ui/diario_misiones.gd` |
| Mano 2D con pluma | `mano_*.png`, `sombra_*.png` (560 × 560, punta en el mismo píxel en todas las capas) | `ManoPluma2D`, respaldo de la 3D (§19) |

**Fuente.** No hay ningún `.ttf` ni `.otf` en el repo. `presentacion/ui/tema_interfaz.gd` busca una fuente del sistema y, si no hay, usa la de Godot.

**Rastrojo.** `presentacion/rastrojo_3d.gd` (`Rastrojo3D`): tres matas de tallos de 4–14 cm y una mancha por casilla, en dos MultiMesh. Cortado = tallos
pajizos y mancha verde pardo suave; quemado = tallos de carbón y mancha oscura.

## 12. Las piezas de puzle con modelos de Meshy

Tres láminas de Meshy (cada una es UNA malla con tres texturas de 2048²): **Fantasy Dungeon Props**, **Forgotten Fantasy Pro** y **Fantasy Terrain Asset**,
separadas en piezas, orientadas, escaladas y colgadas de `PiezaPuzle3D` (§9).

**Dónde.** `arte/meshy/puzle/puzle_dungeon.glb`, `puzle_forgotten.glb` y `puzle_terrain.glb`. Un nodo por pieza, con el id como nombre. Cada pieza sale
**orientada**, **a escala de `CAJA`** y con el **origen en el centro de la base**; las de una familia vienen **ensambladas** en el origen.

| Familia | Piezas (archivo) | Nodos con nombre | Medida con modelo (u) |
|---|---|---|---|
| pulsador | `pulsador_base`, `pulsador_boton` (dungeon) | `base`, `boton` (arriba = 0, hundido = −0,15), `aro` | Ø0,90 × 0,48 (el botón sobresale 0,10) |
| placa | `placa_marco`, `placa_tapa` (dungeon) | `marco`, `tapa` (0 / −0,04), `runa` | 1,8 × 0,13 × 1,8 |
| compuerta | `compuerta_marco`, `compuerta_hoja_madera` / `_hierro` (dungeon) | `marco`, `hoja` (0 / −0,9) | 2,2 × 1,5 × 0,5 |
| compuerta_hielo | `compuerta_marco` + `compuerta_hoja_hielo` (terrain) | `marco`, `hoja` | 2,2 × 1,5 × 0,5 |
| roca | `roca_entera`, `roca_cascote_0..3` (terrain) | `entera`, `cascote_0..3` (escondidos hasta `rota`) | 2,1 × 1,3 × 1,6 |
| barril | `barril` (terrain) | `cuerpo`, `mecha`, `luz` | Ø0,95 × 0,95 |
| molino | `molino_rueda`, `molino_soporte` (×2, el segundo girado 180°), `molino_eje` (terrain) | `rueda` (gira sobre X), `eje` | rueda Ø1,08, eje a 0,54 |
| pila | `pila_piedra`, `pila_borne` (terrain; `pila_borne_piedra` sin usar) | `pie`, `borne` ×2 (a ±0,72), `agua` | cuenco Ø1,1 × 0,38 |
| poste_nivel | `poste_vara`, `poste_farolillo` (forgotten) | `vara`, `marca`, `farol`, `luz` | 0,36 × 2,25 |
| reja | `reja_marco`, `reja_hoja` (forgotten) | `marco`, `hoja` (0 / −2,2) | 2,2 × 2,4 × 0,5 |
| tapon_hielo | `tapon_hielo` (forgotten) | `hoja` | Ø0,9 × 0,5 |
| tinaja | `tinaja_ruina_vacia` (forgotten) | — (no la monta `PiezaPuzle3D`) | 1,75 × 1,5 |

**Cómo se separa una lámina.** (1) Soldar los vértices por posición y sacar los componentes conexos. (2) Juntar los que se tocan a menos de ~1 cm (la caja
envolvente no sirve). (3) Identificar cada grupo por triángulos y sitio en la lámina, y mirarlo en una captura. (4) Orientar (las piezas inclinadas se
enderezan con la normal dominante llevada a +Y). (5) Escala y origen: las que se montan juntas comparten factor; compuertas y rejas se ensanchan hasta 2,2.

`pulsador` y `placa` salen en blanco para que el tinte los coloree (la base y el marco se quedan de piedra). `PiezaPuzle3D.usar_modelos = false` (global) o
`crear(familia, {"modelos": false})` vuelven a las primitivas. Prueba: `herramientas/prueba_piezas_puzle_modelos.gd`.

## 13. Conjuro y piezas de fuego

- **VFX del conjuro** (`presentacion/conjuro_vfx_3d.gd`): voluta del libro a la mano y forma en el punto de lanzamiento, un aspecto por elemento, en los
  tiempos que da el Lanzador (señal `conjuro_fase`). Colores = los de §1. Núcleo translúcido con corazón claro, halo blando y cola de motas; la forma
  lleva una luz.
- **Piezas de fuego** (`presentacion/pieza_fuego_3d.gd`): modelos de §14, o primitivas si faltan. Reglas de arte: **nada de llama, brasa ni brillo
  pintado** (los pone el motor), el hierro de la caldera es gris neutro para poder ponerlo rojo con emisión, y lo que se quema tiene dos mallas (entera y
  quemada) con el mismo tamaño y origen. Prompts: `arte/meshy/PROMPTS_LAB_FUEGO.md`. API y estados: cabecera del script.

## 14. Las láminas de campamento: 17 piezas de fuego con modelo

Dos láminas de Meshy (**Medieval Camp Props** y **Rustic Camp Toolkit**), separadas con el método de §12, en `arte/meshy/fuego/fuego_medieval.glb` y
`fuego_rustic.glb`, un nodo por pieza con su id (`PiezaFuego3D.malla_modelo(id)`).

| Lámina | Piezas (id · tris) |
|---|---|
| `fuego_medieval` | `caldera_hogar` 4243 · `caldera_cuerpo` 3208 · `goblin_escudo_quemado` 1636 · `goblin_escudo_entero` 1514 · `antorcha_pared` 1315 · `antorcha_pie` 1258 · `caldera_medidor` 391 · `baldosa_falsa` 370 · `caldera_indice` 204 |
| `fuego_rustic` | `fogata_apagada` 4952 · `cuerda_poste` 2274 · `contador_placa` 2125 · `cuerda_caida` 1757 · `fogata_lenos` 1635 · `cuerda_tensa` 956 · `cuerda_cabo` 839 · `leno` 695 |

- **Orientación y origen:** frente a +Z; origen en el centro de la base, salvo `cuerda_tensa` y `cuerda_cabo` (cuelgan de su nudo, hacia −Y) y
  `goblin_escudo_*` (centro del disco; el quemado y el entero comparten factor de escala). Escala por el lado que dice `PiezaFuego3D.MEDIDA`.
- **Estados con modelo:** la emisión usa la textura y se sube menos que con primitivas, o el hierro y la madera se lavan a rosa. Gemas del contador, punta
  de las antorchas y ranura del medidor: a mano sobre el modelo (`PUNTA_MODELO`, `HUECOS_MODELO`, `RANURA_MODELO`).

## 15. La lámina «Verdant Timber Ruins»: tronco-puente, enredaderas y restos quemados

`res://arte/meshy/bosque/bosque_ruinas.glb`: un nodo por pieza, orientada, a escala y con el origen puesto. Cargador `presentacion/pieza_bosque_3d.gd`
(`PiezaBosque3D.malla_modelo(id)` / `crear(id)`; null si falta la lámina). Prueba: `herramientas/prueba_piezas_bosque.gd`.

| id | tris | medida X × Y × Z | origen |
|---|---|---|---|
| `tronco_puente_pie` | 4316 | 1,43 × 2,6 × 1,58 | centro de la base |
| `tronco_puente_caido` | 636 | 2,6 × 0,56 × 0,5 | el pie del tronco, tumbado hacia +X |
| `bloqueo_enredaderas` | 3784 | 2,2 × 1,08 × 1,09 | centro de la base |
| `bloqueo_enredaderas_quemado` | 2623 | 1,83 × 0,66 × 1,02 | centro de la base |
| `enredadera_quemada_a` / `_b` | 798 / 534 | 0,6 × 0,22 × 0,62 / 0,5 × 0,3 × 0,56 | centro de la base |
| `ceniza_enredadera` | 128 | 0,9 × 0,1 × 1,03 | centro de la base |

La base del tronco en pie lleva piedras y vainas, así que su huella real (≈ 1,4 × 1,6) es mayor que el tronco.

## 16. La lámina «bosque» del grimorio (`grimorio_bosque.png`)

**No es el libro que se abre en el juego:** el de la demo es el libro verde (`presentacion/ui/libro_rojo/`, estilo «verde»). `art/ui/grimorio_bosque.png`
(1470 × 1070) sigue en `LIBROS["bosque"]` de `spellbook.gd` para las pruebas que lo piden a mano. Los huecos de glifo no vienen impresos: son el sprite
`art/ui/grimorio_hueco_glifo.png` (140 × 140, radio 58,1), que se pinta en cada hueco abierto.

| Pieza (px de lámina) | Centro | Radio |
|---|---|---|
| Círculo exterior | (431,9; 482,4) | 232,8 |
| Sello (núcleo), desplazado hacia arriba | (433,7; 383,1) | 119,6 |
| Hueco de glifo abajo-izquierda (sector 3) | (305,4; 578,7) | 58,1 |
| Hueco de glifo abajo (sector 2) | (431,4; 628,1) | 59,8 |
| Hueco de glifo abajo-derecha (sector 1) | (557,3; 578,7) | 58,1 |
| 6 círculos de sello (derecha), y = 276,8 | x = 838,3 · 913,8 · 989,9 · 1065,9 · 1141,4 · 1216,9 | 30,2 |
| 3 × 3 óvalos de glifo (derecha) | x = 871,4 · 1028,8 · 1184,9; y = 415,6 · 551,4 · 683,8 | 140,5 × 101,0 de caja |

## 17. Pluma y mano de escritura con modelo

GLB de Meshy en `arte/meshy/escritura/` (`pluma.glb`, `mano.glb`, `mano_agarre.glb`), un nodo por pieza. Cargador `presentacion/pieza_escritura_3d.gd`
(`PiezaEscritura3D.crear(id)`; null si falta el GLB) y prueba `herramientas/prueba_pieza_escritura.gd`.

| id | tris | medida X × Y × Z | origen |
|---|---|---|---|
| `pluma` | 15 963 | 0,21 × 0,7 × 0,045 | la punta del plumín, de pie (cara plana a +Z) |
| `mano_apuntando` | 8 275 | 0,39 × 0,5 × 0,54 | la punta del índice (apunta hacia −Y) |
| `manga_mano` | 8 172 | 0,49 × 0,53 × 0,58 | el mismo que la mano |
| `mano_agarre` | 6 456 | 0,27 × 0,23 × 0,5 | el centro del pellizco |
| `manga_agarre` | 9 565 | 0,29 × 0,29 × 0,26 | el mismo que `mano_agarre` (la muñeca queda hacia −Z) |

La mano que sujeta la pluma es `mano_agarre` (dedos hacia +Z, palma a −Y); su posición en la mano la da `PiezaEscritura3D.pluma_en_agarre()`.
`mano_apuntando` sirve para señalar.

## 18. Orilla del estanque y sendero

`arte/meshy/bosque/bosque_orilla.glb` y `bosque_sendero.glb`, un nodo por pieza; los lee `PiezaBosque3D` (§15). Prompts:
`arte/meshy/PROMPTS_BOSQUE_LAMINAS.md`. Origen: centro de la base, salvo `tronco_estanque` (centro del eje). Se quitó la capa plana de hierba que Meshy
pegaba bajo cada pieza, salvo en las piezas planas de por sí (nenúfares, hojas).

| Pieza | tris | medida X × Y × Z |
|---|---|---|
| `tronco_estanque` | 3 842 | 2,6 × 0,65 × 0,79 |
| `juncos_a` / `juncos_b` | 1 793 / 1 575 | 0,8 × 0,55 × 0,82 / 0,8 × 0,44 × 0,58 |
| `tocon_musgo` | 1 272 | 0,9 × 0,45 × 0,67 |
| `setas_grupo` | 886 | 0,5 × 0,3 × 0,31 |
| `roca_musgo_g` / `_m` / `_p` | 332 / 406 / 216 | 1,2 × 0,8 × 0,94 / 0,7 × 0,44 × 0,83 / 0,35 × 0,16 × 0,35 |
| `nenufar_a` (con capullo) / `nenufar_b` | 470 / 336 | 0,56 × 0,26 × 0,7 / 0,46 × 0,1 × 0,5 |
| `arbusto_hojas` / `arbusto_frutos` | 2 755 / 2 104 | 1,2 × 0,68 × 1,16 / 1,4 × 0,86 × 1,31 |
| `raiz_grande` | 1 298 | 1,4 × 0,72 × 1,45 |
| `hojas_monton` | 1 344 | 0,7 × 0,19 × 0,9 |
| `tronco_hueco` | 1 244 | 0,89 × 1,1 × 1,0 |
| `valla_tramo` | 1 175 | 2,0 × 0,93 × 1,55 |
| `troncos_apilados` | 861 | 1,0 × 0,54 × 1,0 |
| `cartel_bosque` (tablilla en blanco) | 826 | 0,93 × 1,6 × 1,15 |
| `hojas_suelo_a` / `_b` / `_c` | 638 / 437 / 430 | ≈ 0,55 × 0,05 × 0,7 |

## 19. La mano 3D que escribe (`ManoPluma3D`)

`presentacion/ui/mano_pluma_3d.gd`, con el modelo de agarre de §17. Hereda de `ManoPluma2D` (misma interfaz: `apuntar()`, `punta()`, `mostrar()`,
`ocultar()`, `pose`); sin los GLB no pinta y queda la 2D. Solo la monta `spellbook.gd`, el libro anterior, que no se abre en los niveles con el libro
verde (§16). Se ve en un `SubViewport` transparente con cámara ortogonal inclinada 28°, mostrado como `Sprite2D`; el plumín es el origen del modelo y cae
en `punta()`. Prueba: `herramientas/prueba_mano_pluma_3d.gd` (necesita renderizador, no vale `--headless`).

## 21. Rejilla guía del trazo (`CuadriculaGuia`)

`presentacion/ui/cuadricula_guia.gd`: cuadrícula muy tenue dibujada por código para construir la runa bien. Solo tiene geometría para la lámina «bosque»
(§16), así que **no se ve en el libro verde**. Tinta marrón del trazo, líneas al 9 % y nodos al 23 %; `CuadriculaGuia.activa = false` la apaga.

## 22. Glifos de las runas

- Los PNG están en `art/ui/glyphs/` (96 × 96, blanco sobre transparente). Qué PNG usa cada id lo dice `nucleo/sigils.gd` (por ejemplo, Posición usa
  `barrera.png`, que es el rombo ᛜ).
- La lámina de referencia es `docs/runas_lista_definitiva.png`. Qué runa es cada glifo: `docs/DECISIONES_VIGENTES.md` §2 (las de la jugadora, de tramos
  rectos).
- El trazo que reconoce el libro es la runa que se ve (`nucleo/trazos_rectos.gd`): si cambia un icono, cambia su trazo, y al revés.

## 23. Recortador de láminas con dos puertas (`arte/herramientas/recortar_assets.py`)

- **Para qué:** cortar una lámina con muchos assets en un PNG por pieza, sin que nada llegue a su sitio final sin que Pablo lo vea. Uso: cabecera del script.
- **Puerta 1, aprobación:** `cortar` deja las piezas en `arte/aprobacion/<lote>/` (con `.gdignore`: Godot no la importa), con id `<lote>-001…`, una
  `hoja_contacto.png` y un `lote.json` con el estado de cada pieza. Se aprueba o rechaza con `marcar`.
- **Puerta 2, procesar:** solo lo aprobado y con destino (`asignar`) se copia a su sitio (`procesar`), sin pisar nada sin `--sobrescribir`.
- **Personajes:** pasan antes por el laboratorio (`laboratorio` los copia a `arte/laboratorio/humanoides` o `enemigos`; `procesar` los rechaza hasta que
  estén `revisado`).
- **Detección:** fondo = mediana del borde de la lámina (o `alfa`, o un color); descarta las sombras del suelo (`--con-sombras` las conserva); las partes
  sueltas se agrupan con `--une`. Dependencias: Python con Pillow, NumPy y SciPy.
