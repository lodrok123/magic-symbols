# Gondemunde: inventario de puzles

Propuesta de Claude, 19/12/2026, para que la revise Pablo. Acompaña a `docs/Gondemunde_inventario_escenas.md`.

**Lo que fija Pablo (19/12):** las ruinas van después del Canouro y aquí se gana el **agua**. Los puzles tienen que salir **del abandono del sitio**, por ejemplo activar un mecanismo que llena un pozo. Hay dos zonas grandes, **la cárcel y la torre**; el resto son zonas pequeñas y acotadas.

**Cambio del 22/12 (Pablo):** el agua ya no se gana en la quinta celda, sino en Monte Sumicio, después del Canouro. A Gondemunde se llega con ella. Lo de abajo que habla de «sin agua hasta la quinta celda» ya no vale.

**Lo que añade Pablo (19/12, más tarde):** la **gran recompensa de la Torre da Hedra es la tierra**. Todo lo demás se resuelve con **agua y fuego**. Con el «vale» quedan aceptados: el agua en la quinta celda, la torre como depósito que se sube llenándola y el metapuzle de las tres obras.

**Con qué llega la jugadora:** fuego y los 8 glifos de la ruta (flecha, haz, muro, raido, suelo, rebote, buscar y carga). **La tierra todavía no.** Lo que hace el agua según lo decidido:
- el **haz de agua llena** un sitio (cubo, foso, tinaja, pila);
- la **flecha de agua** moja y apaga;
- el **toque** moja la casilla de delante.

---

## 1. La idea: arreglar lo que se rompió

Gondemunde no está destruido: está **parado**. Cada puzle es algo que funcionaba y dejó de hacerlo, y resolverlo es ponerlo en marcha otra vez. Así se cuenta la historia: cuando la jugadora se va, el sitio vuelve a vivir. El agua corre, la rueda gira, las antorchas arden y el árbol crece.

Hay **ocho maneras de estar abandonado**, y de cada una sale una familia de puzles:

| Cómo está | Qué se ve | Cómo se arregla |
|---|---|---|
| **Seco** | Pilas, pozos, acequias y cisternas vacías, con la marca del nivel en la piedra | Llenar con el haz de agua o devolver el cauce |
| **Atascado** | Escombro, sedimento o raíces en caños y compuertas | Quemar raíces y tapones, reventar con un barril, abrir paso al agua |
| **Desmontado** | Contrapeso caído, cesta vacía, cubo sin cuerda, rueda hundida | Reponer la pieza: agua en el cubo; al final, piedra de tierra en la cesta |
| **Apagado** | Antorchas, hornos y braseros fríos | Encender, a veces en orden |
| **Atrancado** | Puertas cerradas por dentro o por fuera | Llegar al cierre por otro lado (rebote, ventanuco) |
| **Inundado** | Sótanos y celdas bajas con el agua estancada | Abrir el desagüe y bajar el nivel |
| **Comido** | Hiedra, zarzas y raíces de Giamonios | Quemar sin quemar lo de al lado (primero mojarlo) |
| **Sellado** | Adamantio y símbolos sumicios | Combinar lo que se arregló en otros sitios (marco de cerrojos) |

**Regla de legibilidad (R4):** todo lo seco lleva la **marca del nivel del agua** en la piedra (una franja más oscura con cal). Así se lee «aquí antes había agua» y sabes qué falta sin un cartel.

## 2. Recorrido y dónde se gana el agua

```
Hub seco ─► zonas pequeñas sin agua (Z1–Z3)
        ─► CÁRCEL  (1.ª mitad sin agua · el agua en la quinta celda · 2.ª mitad con agua, y se sale por el patio)
        ─► el hub con agua: zonas pequeñas Z4–Z8, el agua va volviendo al sitio
        ─► TORRE DA HEDRA (agua y fuego; se abre con lo que se ha arreglado) ─► en la cima, el SELLO DE TIERRA
        ─► bajando, el primer uso de la tierra abre el umbral de la Mourindade = Ruinas 02
```

**El sello de tierra en la cima:** la torre prohibida guardaba la tierra. Es la gran recompensa de Ruinas 01, igual que el agua lo es de la cárcel. El primer uso de la tierra cierra el círculo: abre el umbral clausurado del claustro, que se ve desde el principio (T7).

**Dónde se gana el agua:** en la quinta celda de la cárcel, la de la cerradura atascada del PPTX. La propuesta narrativa (mía, sin decidir): los sumicios encerraron allí a quien guardaba el manantial, y desde entonces el agua dejó de correr en Gondemunde. Las pintadas de las otras cuatro celdas lo van contando. Es el objeto de la mazmorra: con él, la segunda mitad de la cárcel y todo el hub se vuelven a abrir.

---

## 3. Inventario

**Leyenda.** **Reutiliza**: plantilla del catálogo y su estado de validación. **Nuevo**: hay que diseñarlo. **Pieza nueva**: falta el objeto. Ninguno se monta sin pasar antes por el laboratorio de conceptos.

### Hub (Gondemunde)

| # | Puzle | Por qué está así | Se resuelve | Elementos | Cambia en el hub | Reutiliza / falta |
|---|---|---|---|---|---|---|
| H1 | **La cuña del portón** | Al huir, alguien acuñó el portón de adamantio con una viga de roble; las hojas quedaron entornadas | Quemar la cuña; las hojas ceden por su peso | fuego | Portón abierto para siempre | **Nuevo**, con la misma pieza quemable que la tranca de C5 |
| H2 | **El caño de la pila** | Las raíces taponan el caño del manantial; la pila tiene la marca del nivel | Quemar las raíces; sale un hilo de agua (el manantial alto sigue cegado, Z4) | fuego | Gotea: anuncia lo que falta | `muro_fuego_raices` (ajustes) |
| H3 | **Las tres obras** (metapuzle) | La puerta de la Torre da Hedra tiene un marco con tres cerrojos sumicios | Cada cerrojo cae cuando vuelve una obra: el agua del pozo (Z6), la rueda del molino (Z5) y las antorchas de la cárcel encendidas | todos | Se abre la torre | Marco de cerrojos (Y, decidido el 7/12); pieza `logica` de la fase 1 |
| H4 | **Regar el árbol de Giamonios** | El árbol joven del claustro está seco; sus raíces rompieron las losas | Llevar el agua a sus raíces (haz o acequia del claustro); crece y sus raíces tienden un paso | agua | Atajo cárcel ↔ claustro; el árbol florece | **Pieza nueva**: sensor «mojado» (fase 2 de los principios) |

### Zonas pequeñas sin agua (antes de la cárcel)

| # | Zona y puzle | Por qué está así | Se resuelve | Elementos | Recompensa | Reutiliza / falta |
|---|---|---|---|---|---|---|
| Z1 | **El horno comunal** | El horno del pueblo se apagó con la huida; la masa sigue en la artesa y el tiro tiene una trampilla de hierro | Encender el horno y avivarlo con el haz; con el calor, la trampilla del tiro se abre y deja ver un paso (la cuerda de cera que la sujetaba se funde) | fuego | Cofre común y pintada | `cb_cuerda_prensa` (ajustes, la cuerda que se quema); pieza: horno |
| Z2 | **El galpón: paja y barril** | La paja que trajo el viento tapa una trampilla y junto a ella hay un barril de aceite | Quemar la paja para que el fuego llegue al barril; la voladura abre el muro de la bodega | fuego | Bodega con lore | `barril_muro` / `arena_reactiva` (aceptados) |
| Z3 | **Las terrazas secas** (víboras) | Bancales abandonados donde anidan las víboras entre piedras calientes | Combate y exploración; las zarzas de los bancales se queman para abrir la subida | fuego | Vista de la torre y un atajo a la fachada de la cárcel | `b1_vereda_zarzas` (aceptado); **27/12: hecho, `GondTerrazas`, sin jugar.** Se añade el riego del tercer bancal (ayuda, no las vence). El atajo a la fachada se abre desde arriba |

### CÁRCEL (zona grande)

**Primera mitad, sin agua**

| # | Puzle | Por qué está así | Se resuelve | Elementos | Reutiliza / falta |
|---|---|---|---|---|---|
| C1 | **Las antorchas de guardia** | El rastrillo de la entrada solo se alzaba con las dos antorchas encendidas (PPTX) | Encender las dos; el rastrillo sube | fuego | `braseros_puerta` (aceptado) |
| C2 | **El corredor de raíces** | Las raíces levantaron las losas y cierran el corredor; rebrotan | Quemar y pasar antes de que rebroten | fuego | `muro_fuego_raices` (ajustes) |
| C3 | **Las cuatro celdas** (micro, una por celda) | Cada preso dejó algo: grilletes con cadena, paja, un ventanuco, una pintada | 1) quemar la cuerda que sujeta la cadena de los grilletes: cae sobre la placa; 2) quemar la paja; 3) rebote por el ventanuco; 4) leer la pintada que da la pista del orden de C4 | fuego, rebote | `pista_dos_piedras`, `pared_hueca_nicho` (aceptados), nuevos pequeños |
| C4 | **La escribanía: el símbolo invertido** | La puerta limpia del archivo se abre encendiendo los faroles en el orden del registro | Secuencia de braseros con muescas; la pista está en las pintadas y el registro | fuego | `b1_tres_braseros` / `rele_braseros` (aceptados) |
| C5 | **La quinta celda, atrancada por dentro** | La cerradura está atascada **y además** hay una tranca de madera por dentro: alguien se encerró | Flecha de fuego con **rebote** por el tragaluz para quemar la tranca | fuego + rebote | **Nuevo**; pieza nueva: tranca quemable (como el seto) |
| ★ | **Sello de agua** | — | Se gana dentro de la quinta celda | — | — |

**Segunda mitad, con agua**

| # | Puzle | Por qué está así | Se resuelve | Elementos | Reutiliza / falta |
|---|---|---|---|---|---|
| C6 | **Salir de la celda: el cubo** | La reja de la celda se alzaba llenando el cubo del contrapeso desde dentro | Haz de agua al cubo: enseña que el haz llena | agua | `hz_cubo_contrapeso` (aceptado) |
| C7 | **Las brasas del cuerpo de guardia** | El hogar de los guardias se quedó en brasas que cierran el paso | Apagar con agua y pisar | agua | `brasa_y_agua` / `cb_fuego_y_agua` (aceptados) |
| C8 | **El calabozo inundado** | El sótano se inundó cuando se cegó el desagüe; la placa de la reja quedó bajo el agua | Quemar el tapón de madera podrida del desagüe para bajar el nivel; o llenar para que floten las tablas y cruzar | agua + fuego | `dique_pozo_placa`, `placa_isla` (pendientes) |
| C9 | **La lavandería de la cárcel** | La pila de lavar alimentaba un aliviadero que movía una compuerta | Llenar la pila; el aliviadero baja una pasarela | agua | `puente_aliviadero` (ajustes: hacer visible lo que pasará) |
| C10 | **Salida al patio: la cisterna** | La cisterna bajo el claustro tiene dos bocas, y una está cegada | Elegir la boca y llenar; sube el pozo del claustro → abre H4 | agua | `rg_cisterna` (pendiente) |

### Zonas pequeñas con agua (el hub vuelve a vivir)

| # | Zona y puzle | Por qué está así | Se resuelve | Elementos | Cambia en el hub | Reutiliza / falta |
|---|---|---|---|---|---|---|
| Z4 | **El manantial alto** | Un derrumbe ciega el nacimiento y el agua se embalsa detrás | Romper la presa de escombro (barril o flecha) y conducir el agua al cauce | fuego + agua | La pila del hub (H2) rebosa; la acequia corre | `presa_barril` (aceptado), `desvia_arroyo` (pendiente) |
| Z5 | **El molino** | La rueda se hundió y la acequia está tapada | Subir la rueda con el torno y quemar las zarzas que tapan la acequia; con el caudal suficiente, la rueda gira | agua + fuego | La rueda gira → **cerrojo 1** de la torre | `lugar_muino_ribera`, `molino_paso_bajo`, torno de dos marchas |
| Z6 | **El pozo del claustro** (el ejemplo de Pablo) | El pozo se secó cuando dejó de llegar el agua de la cisterna | Torno del pozo: abrir la compuerta de la cisterna (ya llena en C10) para que el pozo suba; el cubo sale lleno | agua | Pozo lleno → **cerrojo 2** de la torre; regar el árbol (H4) | **Nuevo**; pieza nueva: torno de pozo con cubo (variante de `torno`) |
| Z7 | **El lavadoiro** | El lavadero del pueblo está vacío y la colada sigue tendida | Llenarlo; la tabla de lavar flota y trae el cofre | agua | La colada se mueve con el aire | `cofre_balsa` (aceptado) |
| Z9 | **El lagar: la cuba que pesa** | La vendimia quedó a medias; la viga de la prensa está alzada sin nada que la cargue | Llenar con el haz la cuba que cuelga de la viga; su peso baja la prensa, el mosto viejo corre y abre el desagüe del paso | agua | Cofre común | `hz_cubo_contrapeso` (aceptado), `cb_cuerda_prensa` (ajustes) |
| Z8 | **Riego de las terrazas** | Los bancales se regaban en cascada, con un surco y una compuerta por bancal | Abrir las compuertas en orden para que el agua baje hasta la pila de abajo sin perderse | agua | Las viñas reverdecen; las víboras se retiran del bancal mojado | `lm_ni_una_gota` (pendiente), `dos_riegos` (ajustes) |

### TORRE DA HEDRA (zona grande, final)

Era el depósito de agua de la ciudadela, y por eso se prohibió (lo que guarda, sin decidir). Se sube **llenándola**: el agua alza un flotador de planta en planta.

| # | Puzle | Por qué está así | Se resuelve | Elementos | Reutiliza / falta |
|---|---|---|---|---|---|
| T1 | **La puerta de los tres cerrojos** | El sello de la torre | H3: molino, pozo y antorchas | — | Marco de cerrojos |
| T2 | **El ascensor de flotador** | El pozo interior de la torre está seco y la plataforma, en el fondo | Llenar el pozo interior con haz o caños para subir de planta | agua | **Pieza nueva**: ascensor flotante (MS-522, fase 3) |
| T3 | **La hiedra de las ventanas** | La hiedra tapa los ventanales; el suelo es de tablas | Mojar primero las tablas y luego quemar la hiedra; entra la luz | agua + fuego | `contrafuego` (aceptado), sensor de luz o receptor |
| T4 | **Las compuertas de la caldera** | Un brasero bajo la caldera daba vapor a un molinillo | Llenar la caldera y encender el brasero; el vapor mueve el molinillo | agua + fuego | `lf_molinillo_vapor` (pendiente) |
| T5 | **El reparto** | Tres caños bajan a tres pilas y una compuerta reparte el agua | Repartir el agua para que dos pilas lleguen a la vez (Y) | agua | `rv_pila_dos_rejas` (pendiente) |
| T6 | **La cima: el sello de tierra** | La torre prohibida guardaba la tierra | Prueba final o jefe con agua y fuego (sin decidir); premio: **el sello de tierra**, la gran recompensa | agua + fuego | — |
| T7 | **El umbral de la Mourindade** (primer uso de la tierra) | El umbral clausurado del claustro se abría con un contrapeso cuya cesta está vacía; se ve desde el principio | Echar una piedra de tierra en la cesta: enseña la tierra y abre el paso a Ruinas 02 | tierra | `cb_contrapeso_mazo` / `hz_cubo_contrapeso` (aceptados) |

---

## 4. Resumen

- **30 puzles:** 4 del hub, 3 + 6 de zonas pequeñas, 10 de la cárcel y 7 de la torre (T6 es la cima, su prueba está sin decidir).
- **Sobre plantillas aceptadas:** 12. **Sobre plantillas pendientes o con ajustes:** 10. **Nuevos o con pieza nueva:** 7 (H1, H3, H4, C5, Z6, T1 y T2).
- **Piezas nuevas:** madera quemable (cuña del portón y tranca), horno, torno de pozo con cubo, sensor «mojado» (fase 2), ascensor flotante (fase 3, MS-522), marco de cerrojos como pieza `logica` y la marca del nivel del agua en la piedra seca.
- **Elementos:** 10 puzles solo con fuego (los de antes de la quinta celda), 17 con agua (todos después de la quinta celda) y 2 que combinan los demás (H3 y T1). **La tierra solo sale en T7**, después de ganarla en la cima.

## 5. Propuesta de primera tanda para el laboratorio

Ocho láminas en `docs/conceptos/gondemunde/`, las que definen la zona:

1. **C5 + C6**: la quinta celda y el cubo (dónde se gana el agua y cómo se enseña).
2. **Z6**: el pozo del claustro (el ejemplo de Pablo).
3. **H3**: las tres obras (metapuzle del hub).
4. **H4**: regar el árbol de Giamonios.
5. **C8**: el calabozo inundado.
6. **Z5**: el molino.
7. **T2**: el ascensor de flotador.
8. **T6 + T7**: la cima con el sello de tierra y su primer uso en el umbral.

(T3, la hiedra de las ventanas, pasa a la segunda tanda.)

## 6. Decidido y abierto

- **Decidido (19/12):** el agua en la quinta celda; la torre como depósito que se sube llenándola; las tres obras para abrirla; la tierra, gran recompensa de la cima; el resto con agua y fuego.
- **Abierto:** qué prueba hay en la cima (jefe o prueba grande) y qué guardaba la torre en la historia, además de la tierra.
