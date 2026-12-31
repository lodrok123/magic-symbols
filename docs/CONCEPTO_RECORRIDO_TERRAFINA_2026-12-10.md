# Cueva de Terra Fina: recorrido nuevo y cuatro cambios (10/12/2026)

> **Superado en parte (Pablo, 29/12 y 31/12/2026):** el muro (línea vertical) se gana en la cueva, no en el Bosque 01. Ver [RUTA_DEMO.md](RUTA_DEMO.md), «Qué se gana y dónde».

Pablo (chat, 10/12): el recorrido debería ser «Entrada → puzles / recorrido normal → conseguir la barrera (guantelete), usando la sala cerrada con
la fuente y la cara → puzles que enfaticen la barrera, recorrido con puzles y combates → otro lugar único para la línea horizontal → puzles que
enfaticen la línea horizontal → Xigantón (elemental del bosque)». Y cuatro cambios: el momento flotante del guantelete, partir la línea en dos
glifos, una segunda sala única para recibir el haz y dar la línea vertical en Bosque 01.

Esto es concepto: no hay código cambiado. Lo que pide decisión está en el §7.

---

## 0. Lo que ya existe y cómo se lee

- **La «barrera» de este recorrido es la GUARDIA.** Desde el 5/12 la barrera salió del libro: es un botón propio que se gasta y se rompe, con
  guardia perfecta (DIARIO, propuesta del 5/12). El objeto que la da es el **Brazal del Resguardo** (9/12, `arte/equipo/brazal_resguardo.glb`,
  `jugador/guardia.gd`, `arte/meshy/PROMPTS_BRAZAL_RESGUARDO.md`), en el antebrazo izquierdo, el del libro. Ese es el guantelete.
- **La sala de la fuente y la cara** es la del rostro dormido de Giamonios: el rostro en la pared norte, la cascada fina que cae de la boca a
  una poza y las raíces con savia (`docs/IDENTIDAD_CUEVA_TERRAFINA_2026-12-07.md`). Hoy es el **final** de la cueva y guarda el cofre de la línea.
- **La línea ya son dos lecturas de un mismo glifo ᛁ.** En código, `linea_x` (horizontal: el haz, el rayo) y `linea_z` (vertical: el muro), las
  dos con `repertorio: "linea"` (`nucleo/sigils.gd:391-392`). La regla «rayo o muro» borra las ᛁ de una página si se mezclan
  (`Grimorio._anular_lineas`).
- **El Xigantón** es el `elemental_jefe` («Gigantón» en el rótulo; arena de 10 casillas desde el 8/12). Hoy está en `PasadizoTerraFina`.

## 1. Cuántos lugares únicos tenemos

En el generador, un **lugar único** es una plantilla `; tipo lugar` que se estampa una sola vez por nivel con su plano. Hay **uno**:
`lugar_carcel_sumicia` (la cárcel de Sumicia).

La sala de la cara **no es todavía un lugar único**. Es el nodo `linea` (tipo tesoro) de la receta `cueva_terrafina`, vestido aparte en
`Cueva_Terrafina_vestido.txt`. Para este recorrido harían falta **dos lugares nuevos**: la sala de la cara (§3) y la sala del haz (§5).

Mapas: hay 349 `.txt` en `mundo/datos_nivel/mapas/`. Unos 60 no son de prueba (`Pt*`, `RVComp*`, `Lab*`, copias), y entre ellos hay
variantes y pilotos del mismo sitio.

## 2. El recorrido

**El recorrido lo hace Pablo a mano** (10/12: «este recorrido habrá que hacerlo más a mano»). Como mucho se hace una primera pasada con el
generador (receta y lugares únicos), y sobre ella Pablo coloca y ajusta. La tabla de abajo es material de partida, no un plano cerrado.

Objetivo de tamaño (`docs/ESCALA_MAPAS_Y_ARENAS_2026-12-07.md`): **60–90 s** de ruta principal y 10–14 salas. La cueva de hoy ya da 105 s con
8 puzles. Este recorrido añade dos salas únicas y una arena, así que hay que **acortar los pasillos** (tramos de 4–8 casillas) y no añadir
puzles de relleno.

| # | Tramo | Qué hay | De dónde sale |
|---|---|---|---|
| 1 | **Entrada** | Boca desde Monte Sumicio, pasillo corto | `boca`, `pas1` de la receta de hoy |
| 2 | **Recorrido normal** | La vía de la vagoneta (+ ramal: la vagoneta contra el muro); galería de los gatopedros (combate); relé de braseros (+ ramal: tres braseros y la savia) | `vagoneta_pista`, `vagoneta_boton`, `galeria`, `rele_braseros`, `braseros_premio`: aceptados |
| 3 | **Sala de la cara: el Brazal** | Lugar único cerrado. Momento del brazal (§3) y primera prueba de la guardia dentro de la misma sala | **Nuevo**: lugar único con el plano y el vestido de la sala de hoy |
| 4 | **Énfasis de la guardia** | 2–3 salas, puzles y combates en los que cubrirse es la solución o la ayuda | `arqueros_a_cubierto` y `guardia_del_cofre` (aceptados); `carga_y_tirador` (con ajustes); combate con arqueros. **Hay que diseñar 1–2 puzles de guardia de verdad** (§4) |
| 5 | **Sala del haz** | Segundo lugar único: se recibe la línea horizontal (§5) | **Nuevo** |
| 6 | **Énfasis del haz** | 2 puzles de haz | `haz_fila_braseros` («la fila que se apaga», pendiente de validar; la nota de Pablo ya pedía ponerlo justo después de conseguir la línea); `cristal_receptor` o uno de los de `linea_x` del catálogo |
| 7 | **Xigantón** | Arena de 10–12 casillas. El haz de lejos es el arma natural contra un puñetazo de ~7 u de alcance | `elemental_jefe`; el nodo de jefe pide 10 × 10 (generador, 10/12) |
| 8 | Salida | A Bosque 01 | `salida` de la receta de hoy |

Salen de la cueva: el cristal dormido, el muro que suena hueco, los dos braseros que abren y la pista de las dos piedras pueden quedarse como
ramales si sobra tiempo, o pasar a otro nivel. `muro_fuego_raices` (línea vertical) se va a Bosque 01 (§6).

**Ojo con las salas de la cueva.** Las salas generadas de cueva miden ≤ 7 × 7, así que la arena tiene que ir como nodo con `tam` fijo en la
receta (como la galería, `[12, 9]`). Con un nodo normal, el generador avisa «No cabe la sala del jefe».

## 3. Cambio 1: el momento flotante del Brazal

### Cómo lo hace Zelda

[M] = de memoria, sin verificar con vídeo.

- **Objeto normal** [M]: Link levanta el objeto por encima de la cabeza con las dos manos, suena la fanfarria, sale el cartel con el nombre y
  una línea de qué hace. El juego se para hasta cerrar el cartel.
- **Objeto clave en cofre grande** (Ocarina, A Link Between Worlds) [M]: cámara de cerca, el cofre se abre despacio, la luz sale por la
  rendija, Link mete la mano y lo saca, y luego el mismo gesto de levantarlo con la fanfarria grande.
- **Objeto clave en pedestal o del aire** (Breath of the Wild / Tears of the Kingdom) [M]: el objeto **flota** sobre su sitio, girando
  despacio dentro de un halo, baja hasta la mano de Link y él lo levanta. Si es equipo que se lleva puesto, se ve puesto en el mismo plano.

Lo que importa de los tres: **una pausa en la que el objeto es lo único que se mueve**, **el objeto en alto y legible desde la cámara**,
**el nombre en pantalla** y **la primera vez que se usa, justo después y en un sitio seguro**.

### Propuesta

Sobre la `CeremoniaCofre3D` de hoy (`objetos/ceremonia_cofre_3d.gd`), que ya tiene hundimiento, temblor, apertura lenta, estallido y un vuelo
(el del libro):

1. La poza de la cara se queda quieta y la cascada se para.
2. El cofre o la pila del rostro se abre con la apertura lenta de siempre.
3. **El brazal sale flotando** y sube por encima del cofre girando despacio, con la piedra apagada (blanco lechoso) y un halo. Se queda
   quieto en alto 1–1,5 s: es el momento flotante.
4. La jugadora alza el **antebrazo izquierdo**, el del libro. El brazal baja, se cierra en el brazo y **la piedra se enciende** en blanco
   azulado. La cúpula de la guardia sale una vez entera y se recoge.
5. Rótulo: «**Brazal del Resguardo** · [botón de la guardia] para cubrirte».
6. La cascada vuelve a correr, y la primera prueba de la guardia es en la misma sala (§4).

**La manga.** El brazal asoma bajo la manga de campana, que acaba en la muñeca, y desde la cámara se lee sobre todo la piedra. De momento se
queda así. Más adelante, una túnica sin mangas lo dejaría a la vista y esta túnica se guarda para luego (Pablo, 10/12: no es prioridad).

## 4. La sala cerrada y la guardia

Pablo pide usar el espacio de la sala cerrada de la fuente y la cara. Propuesta: **la sala se cierra al entrar** (cerrojo en la boca) y solo
se abre **cubriéndose**:

- Al ponerse el brazal, el rostro despierta a medias: de la boca, en vez de agua, salen **gotas de piedra (o chorros de savia) en rachas**
  hacia la jugadora, con un aviso de 1–1,5 s (las reglas de jefes del documento de escala).
- **Aguantar 3 rachas con la guardia** (o pararlas con guardia perfecta) rompe el sello de la boca y la cascada vuelve a ser agua.
- Sin guardia no se puede salir: así la sala enseña el botón sin cartel, como Zelda enseña el objeto en su propia sala.

Puzles de énfasis después (tramo 4): pasillo de **trampas de flechas** que solo se cruza cubriéndose (`trampa_flechas`, pieza existente);
**`guardia_del_cofre`** y **`arqueros_a_cubierto`** (aceptados); y un combate con un goblin arquero y uno cuerpo a cuerpo, en el que la guardia
perfecta abre el hueco para golpear.

## 5. Cambio 3: la segunda sala única, para el haz

**10/12: sustituido por `docs/CONCEPTOS_SALA_HAZ_2026-12-10.md`** (cinco conceptos revisados contra el PPTX de Terra Fina; se recomienda la
galería de las tablillas). Lo de abajo es la primera idea, que queda como el concepto 4 de ese documento.

Tres opciones. Las tres caben en la historia de la cueva (los mouros excavaron y la cueva y Giamonios se lo tragaron):

| Opción | La sala | El momento | Con qué se hace |
|---|---|---|---|
| **A · El rayo de la bóveda** (recomendada) | Bóveda de ladrillo de los mouros, muy oscura, con **un solo rayo de sol** que entra por una grieta alta y cruza la sala en horizontal hasta un atril de piedra | Al leer el atril, el rayo **se dobla hacia la jugadora** y se escribe en el libro como ᛁ horizontal. El glifo *es* el rayo: se entiende qué hace antes de usarlo | Rayo de sol de los puzles (4af2a41c) y bóveda de Lost Cave; nicho del atril nuevo |
| B · La galería de los nichos | Pasillo largo y recto con nichos de velas a los dos lados, todas apagadas, y el cofre al fondo | Al cogerlo, un haz recorre la galería y enciende todas las velas de una pasada. Enseña el haz y anuncia la fila que se apaga | Antorchas de pared en cueva (`PARED_CUEVA`, 7/12) |
| C · El ojo del mouro | Un mouro de piedra sentado, con un ojo de cristal | Del ojo sale un haz que cruza la sala y abre el nicho del glifo | Pieza nueva (estatua) |

Recomiendo **A**. Es la que mejor se lee desde la cámara, no repite la mecánica del cofre del brazal y su rayo de luz recto es justo lo que
hace el glifo. La B queda como primer puzle del tramo 6: es casi `haz_fila_braseros`.

## 6. Cambios 2 y 4: dos glifos de línea, y la vertical en Bosque 01

### Qué se parte

Hoy ᛁ es un solo glifo del libro (`repertorio: "linea"`) con dos lecturas según cómo se dibuja. Pasaría a ser **dos glifos que se ganan por
separado**, cada uno con su nombre y su casilla en la página:

| | Horizontal | Vertical |
|---|---|---|
| Código de hoy | `linea_x` | `linea_z` |
| Qué hace | Haz, rayo: el hechizo sale recto hacia delante | Muro: el hechizo se abre de lado delante de la jugadora |
| Nombre (propuesta) | **Haz** | **Muro** (o «Cortina», si «muro» confunde con la barrera de antes) |
| Dibujo | Trazo horizontal | Trazo vertical |
| Dónde se gana | Cueva de Terra Fina, sala del haz (§5) | Bosque 01 |

**Lo más barato y seguro:** mantener `linea_x` y `linea_z` por dentro y cambiar solo el repertorio (`"haz"` y `"muro"` en vez de `"linea"`),
los nombres, la lámina y lo que se gana. Así el hechizo y sus pruebas no cambian.

### Qué toca (inventario rápido)

- `nucleo/sigils.gd`: el `repertorio` de `linea_x` / `linea_z` y la entrada de la lámina (hoy los dos usan `art/ui/glyphs/linea.png` girado).
- `Repertoire` y el libro: ganar uno no da el otro. La capacidad del primer libro es de **6 glifos** y la línea pasa a ocupar dos casillas.
- **Regla «rayo o muro»** (`LINEAS_SIN_MEZCLA`): con dos glifos ya no hace falta como regla del libro. Decide Pablo (§7).
- Premios: el cofre del lote `cueva_terrafina` da `glifo:linea` → `glifo:haz`. Bosque 01 da `glifo:muro`.
- **Catálogo:** 40 plantillas usan `linea_x`, 31 usan `linea_z`, y muchas piden `; necesita …+linea` sin decir cuál. Hay que cambiar cada
  `necesita` a `haz` o `muro`. Se puede hacer con un script que mire la solución de cada plantilla, y la prueba `prueba_generados_al_dia` lo
  comprobaría.
- Kits de demo y progresiones (`Lanzador3D.PROGRESIONES`): sustituir `linea` por los dos.
- Unos 15 archivos de juego y 25 líneas de `magia/` y `nucleo/` nombran `"linea"`. Hay que revisarlos uno a uno.

### La vertical en Bosque 01

Bosque 01 está hecho a mano. Haría falta un sitio para ganar el muro (un cofre legendario o un hito) y, después, un puzle que lo pida:
**`muro_fuego_raices`** («las raíces que rebrotan»: fuego + línea vertical ×3), que se diseñó para la cueva y Pablo pidió cambiar en el playtest
del 8/12. En un bosque las raíces se leen todavía mejor.

## 7. Decide Pablo

1. **Sala de la cara:** ¿la prueba de la guardia va dentro, con la sala cerrada hasta aguantar las rachas (§4)? ¿Cofre o pila bajo el rostro?
2. **Sala del haz:** A, B o C (recomiendo A).
3. **Nombres de los dos glifos** (Haz / Muro) y si siguen siendo el mismo trazo girado o dos dibujos distintos.
4. **Regla «rayo o muro»:** ¿se quita (se pueden mezclar en una página) o se queda?
5. **Xigantón:** ¿al final de `Cueva_Terrafina`, o se queda en `PasadizoTerraFina` como nivel aparte después de la cueva?
6. **Lo que sale de la cueva** (cristal dormido, muro hueco, dos braseros, pista de las dos piedras): ¿ramales cortos o fuera?

## 8. Orden de trabajo propuesto

1. Partir la línea en dos glifos (código + catálogo + kits + pruebas). Es la base de todo lo demás y se puede probar sola.
2. Momento del Brazal sobre `CeremoniaCofre3D` (en un nivel de prueba, sin tocar la cueva).
3. Los dos lugares únicos como plantillas `; tipo lugar`, para que el generador los pueda poner. El recorrido de la cueva lo monta Pablo a
   mano; si lo pide, antes se hace una primera pasada con el generador para que tenga de dónde partir. El vestido
   (`tools/vestido_cueva_terra_fina.py`) se rehace cuando el plano esté cerrado, porque va por coordenadas.
4. Bosque 01: sitio del muro y `muro_fuego_raices`.
