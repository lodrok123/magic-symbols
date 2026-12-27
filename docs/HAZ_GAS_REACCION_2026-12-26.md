# Haz de gas: reactividad acotada (26/12/2026)

Pablo: «Me gusta la reacción del haz de gas y cómo se adapta a la forma, pero es muy exagerado. Salvo choques grandes me parece una reacción
muy grande. Lo que haría sería preparar una reactividad más acotada en función del objeto e intensidad».

## 1. Qué cambia

El choque del haz de gas ya no reacciona siempre igual. Cada haz lleva una **reacción** de 0 a 1, que dice cuánta masa deja el choque
(la bola de fuego contra la pared, la lámina de agua, la carga del rayo que repta por la piedra, el abanico del viento). 1 es la reacción de antes.

    reacción = peso del OBJETO golpeado × INTENSIDAD del hechizo        (nunca menos de 0,15)

**Objeto** (lo que para el haz según la lógica):

| objeto | peso | qué es |
|---|---|---|
| muro | 1,00 | pared corrida: la casilla bloqueada del choque tiene otra sólida a un lado, o es el borde del mapa |
| pilar | 0,40 → 0,60 | un objeto suelto: una roca, un árbol, un poste. Pesa según su tamaño REAL (§8): 0,60 si ocupa la casilla entera, hacia 0,40 cuanto más pequeño |
| barrera | 0,70 | la barrera ᛜ (un tope que no es una casilla) |
| escalón | 0,60 → 1,00 | casilla con altura (cornisa, tierra apilada): sube con su alto, hasta el muro con 1,5 casillas |
| bloque | 0,55 | un bloque empujable |
| enemigo | 0,45 → 1,00 | el enemigo que corta el haz (agua, rayo…): 0,45 hasta masa 1 (goblin), sube con la masa; de 3 en adelante (elemental, gólem) como un muro |
| al aire | — | sin choque: reacción 1 (la punta del haz no cambia) |

**Intensidad** (la potencia del hechizo, `Dano.nivel` por su nº de glifos):

| potencia | glifos | intensidad |
|---|---|---|
| ligera | 1 | 0,40 |
| media | 2–3 | 0,70 |
| alta | 4 o más | 1,00 |
| sobrecargado | (`Hechizo.potencia` > 1) | + 0,25 |

Así el choque grande de antes queda para lo grande: un hechizo de potencia alta (o medio y sobrecargado) contra un muro. Lo demás reacciona menos:

| | ligera | media | alta |
|---|---|---|---|
| muro | 0,40 | 0,70 | 1,00 |
| pilar (casilla entera) | 0,24 | 0,42 | 0,60 |
| pilar (roca de 1,4 m) | 0,21 | 0,37 | 0,52 |
| barrera | 0,28 | 0,49 | 0,70 |
| escalón (1 nivel) | 0,25 | 0,45 | 0,64 |
| bloque | 0,22 | 0,39 | 0,55 |
| enemigo (goblin) | 0,18 | 0,32 | 0,45 |

## 2. Qué NO cambia

- **El chorro**: largo, grosor y velocidad son los de siempre (la columna del chorro queda fuera de la reacción).
- **La adaptación a la forma**: el gas sigue rodeando los sólidos reales (casillas, bloques, enemigos). Solo cambia cuánta masa hay para rodearlos.
- **La lógica**: daño, alcance y choques son los de `HechizoVivo`. Esto es solo dibujo.
- **El coste**: mismos dominios, misma rejilla, mismos pasos. Un uniforme más en un hueco libre del UBO (`k5.y`).
- **Los haces toy** (el plan B sin GPU, tierra y magma): no se tocan.

## 3. Cómo se apaga o se afina

- `magic_symbols/vfx_haz_gas_reaccion_acotada` (en `project.godot`, `true` de serie). Con `false`, todo haz vuelve a reacción 1: lo de antes, tal cual.
- Los pesos son `static var` de `HazGasJuego` (`REACCION_OBJETO`, `REACCION_POTENCIA`, `REACCION_SOBRECARGA`, `REACCION_MIN`): se cambian en un sitio.
- En el lab del haz de gas (Mayús+F12 en el LabVfxComparativa3D), **AvPág / RePág** bajan y suben la reacción en vivo; el valor sale en la línea de estado.
  (Al principio eran Z / X, pero le quitaban al lab su Z, cambiar de elemento, y su X, limpiar.)

## 4. Cómo está hecho

- `presentacion/vfx/toy/haz_gas_juego.gd`: `objeto_de(tope, dir, suelo, mundo)` clasifica lo que para el haz; `intensidad_de(h)`; `reaccion_de(h, objeto)`.
  `haz()` la calcula y la pasa en `cfg["reaccion"]`; un dominio reutilizado toma la del haz nuevo (es un uniforme). `tope_de` conserva el `corte` de la lógica.
- `presentacion/vfx/haz_gas/haz_gas.gd`: `var reaccion` → `parametros_gpu` (`k5.y`).
- `presentacion/vfx/haz_gas/shaders/gas_comun.glslinc`: `REAC` y sus derivados. Con `REAC` = 1 todos valen 1 y los kernels dan lo mismo que antes.

| mando | con REAC 0 → 1 | qué acota |
|---|---|---|
| `REAC_RADIO` | 0,45 → 1 | el radio de la mancha que el chorro alimenta en la piel del sólido (fuego, agua, rayo) y lo que repta la carga del rayo |
| `REAC_GAN` | 0,30 → 1 | la fuerza de esa mancha, el combustible con el que el chorro llega al choque (fuego), el hollín, el abanico y el vórtice del viento |
| `REAC_APAGA` | 4 → 1 | lo deprisa que se apaga lo que se frena junto al sólido (fuego) y el agua fuera del chorro |
| `REAC_ALCANCE` | 1,3 → 7 (× M) | el alcance de la masa: lo que se aleja más del contacto se apaga deprisa (`reac_lejos`) |
| `REAC_PIEL` | 0,5 → 1 | el tirón que pega la masa a la piel del sólido |
| `REAC_CHISPA` | 0,45 → 1 | el recorrido de chispas, gotas y mechones del choque |
| `REAC_OBJ` | (`k5.z`, no depende de REAC) | el alcance por el TAMAÑO del objeto (§8): más allá del radio del objeto + margen, la masa se apaga. 0 = sin límite |

- `gas_fuentes.glsl` (fuego, agua, rayo) y `vel_fuentes.glsl` (piel, abanico y vórtice del viento) los aplican. `reac_columna` deja fuera la columna del chorro.

## 5. Medidas

Banco de pruebas: el gas real (mismos shaders y `HazGas`) fuera del juego, haz hacia un sólido a 3 casillas, medido a los 0,9 s que dura el haz.
Masa = celdas con gas visible a menos de 4,5 m de la cara. **Hecho con render por software (sin GPU), no en la 3070**: las formas y las medidas valen;
el coste no se ha medido (no debería cambiar: ver §2).

| caso | reacción | antes (ancho × alto, volumen) | ahora |
|---|---|---|---|
| fuego · 1 ᛁ (ligera) · muro | 0,40 | 3,6 × 3,5 m · 1,9 m³ | 2,2 × 2,2 m · 0,8 m³ |
| fuego · 3 ᛁ (media) · muro | 0,70 | 3,6 × 3,0 m · 3,7 m³ | 2,4 × 2,6 m · 2,8 m³ |
| fuego · 6 glifos (alta) · muro | 1,00 | 5,8 × 4,6 m · 9,9 m³ | igual (5,8 × 4,6 m · 9,9 m³) |
| fuego · 3 ᛁ · pilar | 0,52 | 3,9 × 2,2 m · 3,8 m³ | 3,3 × 2,1 m · 2,2 m³ |
| fuego · 3 ᛁ · bloque | 0,39 | 2,4 × 2,2 m · 7,3 m³ | 2,3 × 1,9 m · 2,6 m³ |
| fuego · 3 ᛁ · barrera | 0,49 | 4,2 × 2,8 m · 8,6 m³ | 2,6 × 2,2 m · 3,1 m³ |
| agua · 2 ᛁ · goblin que corta el haz | 0,32 | 3,6 m de ancho · 2,2 m³ | 1,4 m de ancho · 1,1 m³ |
| rayo · 3 ᛁ · pilar | 0,52 | 2,1 m de ancho | 1,3 m de ancho |

Las filas de pilar, bloque, barrera y goblin son de la primera pasada: con el tamaño real (§8) quedan más acotadas (su tabla; barrera 2,6 × 2,2 m · 2,5 m³;
goblin con agua 0,8 m de ancho · 1,0 m³).

Con reacción 1 las medidas son idénticas a las del código anterior (mismo volumen celda a celda: 9,90 m³ en el muro con 6 glifos).

Y de `prueba_haz_gas_reaccion.gd` (muro, 3 ᛁ; masa = lo que se abre fuera de la columna del chorro):

| | reacción 1 | 0,7 | 0,4 | 0,15 | chorro |
|---|---|---|---|---|---|
| fuego | 1,94 m³ · 3,6 m de ancho | 1,15 · 2,4 | 0,76 · 2,0 | 0,57 · 1,8 | 100 % |
| agua | 0,18 m³ · 1,8 m | | 0,07 · 1,4 | | 100 % |
| rayo | 0,10 m³ · 2,1 m | | 0,01 · 1,1 | | 94 % |
| viento | 0,19 m³ · 1,2 m | | 0,20 · 1,3 | | — |

Hoja: `docs/capturas/vfx_en_juego/haz_gas_reaccion/HOJA_ANTES_DESPUES.jpg`.

### 5.1 Repetida por la tarde con los cuatro elementos aceptados (26/12, commit fcede7a97)

La misma `prueba_haz_gas_reaccion.gd`, ahora **con la GPU del portátil (RTX 4070)** y los valores nuevos (fuego «lanzallamas», agua «manguera», viento «vendaval»;
el gas del rayo no cambió). Tres pasadas, idénticas. Ojo: la tabla de arriba se midió con render por software, así que parte de la diferencia puede ser de eso.

| | reacción 1 | 0,7 | 0,4 | 0,15 | chorro |
|---|---|---|---|---|---|
| fuego | 1,27 m³ · 2,3 m de ancho | 0,92 · 1,9 | 0,77 · 1,7 | 0,63 · 1,8 | 98 % |
| agua | 0,13 m³ · 1,7 m | | 0,04 · 1,3 | | 100 % |
| rayo | 0,10 m³ · 2,1 m | | 0,01 · 1,1 | | 83 % |
| viento | 0,15 m³ · 1,4 m | | 0,14 · 1,6 | | — |

- **Fuego:** el choque entero es más pequeño que por la mañana (1,94 → 1,27 m³, 3,6 → 2,3 m de ancho) y el mínimo casi igual (0,57 → 0,63 m³): la escala se ha
  comprimido. De reacción 1 a 0,4 la masa baja al 61 % (antes al 39 %). Sigue en orden (1 > 0,7 > 0,4 > 0,15) y pasa sus comprobaciones.
- **Agua:** menos masa en todo (el agua se va antes) y la misma proporción (0,4 deja un tercio).
- **Rayo:** masa y ancho iguales que por la mañana. Falla la comprobación 18 porque el chorro baja al 83 % con reacción 0,4 (tope ±15 %; por la mañana, 94 %).
  El gas del rayo no se tocó hoy: sin comprobar si es la GPU frente al render por software.
- **Viento:** sigue sin dejar masa; la reacción apenas lo cambia.
- Los pesos de §1 no se han tocado.

## 6. Pruebas

- Nueva: `herramientas/prueba_haz_gas_reaccion.gd`. Sin GPU (`--headless`): el ajuste, la tabla y el UBO. Con ventana: mide la masa del choque del gas real
  contra un muro con reacción 1 / 0,7 / 0,4 / 0,15 (fuego) y 1 / 0,4 (agua, rayo), y que el chorro no cambia.
- Segunda pasada (§8): la misma prueba mide una roca con colisión real (T1–T9: tamaño, peso, alcance, hueco, tronco, casilla llena), `k5.z` (12b), y con ventana
  la roca contra la columna (19), el alcance con reacción 1 (20), las primitivas (21) y `HazGasJuego.haz()` entero contra la roca y contra la casilla sin medir (22, 23).
- `prueba_haz_gas_juego.gd`, `prueba_haz_gas_agua.gd`, `prueba_haz_gas_viento_rayo.gd` y `prueba_haz_tamano.gd` miden el choque ENTERO: apagan el ajuste
  al empezar (una línea cada una) y siguen comprobando lo de siempre.

## 7. Pendiente

- Verlo en el juego con la 3070 y afinar los pesos de §1 a ojo (están pensados para tocarse).
- El viento apenas deja masa: su reacción solo afloja el abanico y el vórtice. Si se quiere más diferencia, es cosa de las cintas del dibujo.
- Las colisiones de las piezas se cortan a 1,6 m de alto (`ColisionPieza`): de una peña de más de 1,35 m no se sabe el alto real y el gas la sube como la
  columna (con su planta). Si se ve fuego trepando por encima de una roca alta, haría falta guardar el alto del modelo al hornear la pieza.
- Una fila de rocas o de troncos (el borde del bosque) ya no es una pared lisa para el gas: cada pieza es su caja y el fuego pasa por los huecos.
  Si queda raro en algún borde, `LLENA_CASILLA` (0,85) decide desde qué tamaño una pieza cuenta como muro.
- Un haz que entra en la casilla de una roca pero pasa a su lado se para ahí (así lo decide la lógica, por casillas) sin nada delante: el gas sigue un poco y se apaga.

## 8. Coherencia del choque entre objetos (26/12, tarde)

Pablo: «revisa también que el impacto sobre los materiales y distintos objetos sea consistente».

Barrido: `herramientas/captura_haz_gas_objetos.gd` (con ventana). Hechizo real de 2 ᛁ, reacción encendida, los cuatro elementos contra muro de tierra, cornisa,
roca, bloque, goblin y barrera. Hoja: `docs/capturas/vfx_en_juego/haz_gas_identidad/HOJA_OBJETOS.jpg`.

**Corregido**

- **Roca y bloque empujables:** el cierre del dominio era una pared sin fin delante del objeto; el fuego se cortaba en un plano recto y no lo envolvía
  (pasa la cara 0 %, frente al 73-91 % de muro, barrera y cornisa). Ahora el cierre mide lo que el objeto (`HazGasJuego.primitivas_estaticas`): pasa la cara
  83 % (roca) y 85 % (bloque) con reacción 1. El tronco y lo demás del contacto del bosque siguen con el cierre de antes.
- **`prueba_haz_gas_juego.gd`:** sujetaba el chorro con el reloj real también en los haces que llevan el reloj de la escena (`simulado`); se quedaban vivos,
  llenaban el tope de instancias y los cinco casos siguientes salían «sin gas». Eran fallos de la prueba, no del juego.

**Tabla (reacción encendida, 2 ᛁ)**

| objeto | lo que ve la reacción | reacción | fuego | agua | viento | rayo |
|---|---|---|---|---|---|---|
| muro de tierra | escalón | 0,45 | pasa 83 % | 10 % | 86 % | 25 % |
| cornisa | escalón | 0,45 | 83 % | 10 % | 86 % | 25 % |
| roca | bloque | 0,39 | 45 % | 19 % | 76 % | 1 % |
| bloque | bloque | 0,39 | 48 % | 20 % | 76 % | 2 % |
| barrera | barrera | 0,49 | 44 % | 0 % | 36 % | 17 % |
| goblin | fuego y viento: aire (1,00) · agua y rayo: enemigo (0,32) | | atraviesa | 51 % | atraviesa | 0 % |

(«pasa» = parte de la masa que queda más allá del plano de la cara; pensado para el fuego, en los demás es orientativo.)

**Sin tocar, para decidir**

- **Goblin:** fuego y viento lo atraviesan sin choque (la lógica no corta esos haces en un enemigo); agua y rayo se paran en él. Es de la lógica, no del dibujo.
- **Muro de tierra de las pruebas:** con `apilar` 1 y 2 sale lo mismo (escalón 0,45) y no se ve en las capturas. Un muro de verdad (casilla bloqueada) y un
  pilar (árbol, roca fija) no entran en este barrido; su clasificación sí la cubre `prueba_haz_gas_reaccion.gd` sin ventana.
- **Agua contra la barrera:** se abre en lámina plana delante y no pasa nada al otro lado (0 %).
- **Dragón** (`prueba_haz_gas_juego`): dos fallos (el dominio no se reutiliza entre relanzamientos; sin píxeles de fuego en la captura). Sin investigar.
### 8.1 Goblin: intento de dar choque al fuego y al viento (26/12, retirado)

Por qué lo atraviesan: la lógica no corta esos haces en un enemigo (dañan a toda la fila), así que el haz acaba «al aire». El goblin SÍ está en el campo de
sólidos del gas, pero el chorro es analítico (se repone en todo su eje a cada paso) y se vuelve a encender justo detrás.

Probado solo en el gas, sin tocar la lógica, y **retirado porque no se lee**:

1. Sombra: el chorro no se repone a sotavento de un sólido (hasta ~2,3 M).
2. Además, llamarada en la piel que mira al chorro y empuje que abre el flujo hacia fuera del eje.

En las capturas de antes y después (cámara del juego, básico y máximo) la diferencia es casi nula. Causas probables, sin medir: el cuerpo es pequeño frente al
chorro (cápsula de 0,32 m de radio), el chorro pasa a la altura de la mano (roza la cabeza, no el pecho) y la cámara lo ve desde arriba, con el haz tapando al
goblin. Los shaders quedan como en el commit 9a792793a.

Lo que sí queda: `captura_gif_haz_gas.gd` admite un goblin como objetivo (5.º argumento) y usa el reloj de la escena en los haces simulados.

Caminos posibles (decisión de Pablo):

- **Lógica:** que el fuego (y el viento) se paren en el primer enemigo, como el agua y el rayo. Cambia el daño en fila: es diseño de combate, no VFX.
- **Dibujo sobre el cuerpo:** pasarle al dibujo el cuerpo golpeado (como ya hace el rayo con sus ramas y el viento con sus lazos) y pintar ahí un golpe toon
  (llamarada, chispas, abanico) por encima del gas. No depende de que el gas lo «note».
- **Dejarlo:** el enemigo ya reacciona por su lado (se quema, retrocede).
### 8.2 Goblin: golpe dibujado (27/12, ACEPTADO por Pablo: «Me vale»)

Camino elegido por Pablo: pintar el golpe en el DIBUJO, sin tocar la lógica ni el gas.

- `HazGasJuego._rayo_al_lanzar` pasa también al fuego los enemigos que cruza (choques «enemigo» con `cuerpo_id`, hasta 2), como ya hacía con rayo y viento.
- **Fuego** (`raymarch_toon.glsl`, `golpe_cuerpo`): llamarada que envuelve el cuerpo, más ancha que el chorro, alargada a sotavento y hacia arriba, con lenguas
  que giran. Se suma al campo de la llama, así que lleva su mismo borde, ruido y colores.
- **Viento** (`raymarch_toon_viento.glsl`): arcos FINOS (grosor de las líneas de corriente × 1,5) alrededor del cuerpo. Los lazos gruesos del choque siguen
  apagados (`anillos` 0), como los dejó Pablo.
- Fuerza: `HazGas.golpe_dibujado` (1; 0 = el dibujo de antes). Llega al dibujo en `V.ident.y`.

Gifs de antes y después: `docs/capturas/vfx_en_juego/haz_gas_identidad/GOBLIN_GOLPE_FUEGO.gif` y `GOBLIN_GOLPE_VIENTO.gif`.

Pruebas (27/12): con ventana, `prueba_haz_gas_juego` (muro, roca, bloque, goblin, barrera, cornisa) con los 2 fallos del dragón de antes; `prueba_haz_gas_viento_rayo`
con los 3 del rayo de antes; `prueba_haz_gas_agua` 0. Sin ventana, `prueba_haz_gas_reaccion`, `prueba_lab_vfx_toys` y `prueba_gas_haz` 0.
No comprobado: dos enemigos en fila, enemigos grandes (elemental, Canouro) y el coste en GPU.
Tras la aceptación (27/12), probado con el grabador (`captura_gif_haz_gas.gd`, 5.º argumento «goblins2» y «grande»):

- **Dos goblins en fila:** fuego, las dos llamaradas se funden en una masa larga; bien. Viento, los arcos solo rodean al PRIMERO (su dibujo lee un cuerpo).
- **Cuerpo grande** (un goblin a escala 2,2, no el elemental ni el Canouro de verdad): la llamarada lo tapaba entero. Ahora el radio se acota a
  `HazGas.GOLPE_RADIO_MAX` (0,42 m) y se pega a la cara que mira al chorro. El viento lo rodea con arcos más grandes; bien.
- Sin probar: el elemental y el Canouro reales, y el coste en GPU.

## 9. El tamaño real del objeto (segunda pasada, 26/12)

Pablo, tras verlo: «no tiene sentido que en una roca la reacción sea exagerada. Busca referencias parecidas».

**Por qué era exagerado.** No era la potencia. Para el gas, una casilla bloqueada era siempre una columna de la casilla entera y 1,5 casillas de alto
(2,3 × 3,45 m), midiera lo que midiera la roca. El fuego se abría y trepaba por una columna invisible mucho mayor que el modelo. Medido sobre los niveles:
en el Bosque 01 (`PruebaBosque01_v01`), 643 de las 1581 casillas bloqueadas son piezas con colisión propia de 0,5 a 2,5 m de ancho, y casi la mitad no
llega a 1,35 m de alto; en `PruebaBosque01Prototipo01`, 685 de 5556.

**Referencias** (de los resúmenes de la búsqueda; los trabajos no se han leído enteros).

- Chorro contra una pared plana (el caso del muro): el flujo tiene tres zonas, chorro libre, zona de estancamiento y chorro de pared, que corre pegado a la
  superficie. En una simulación directa de chorros turbulentos, la velocidad radial es máxima a r/D ≈ 0,8 del punto de impacto, decae desde ahí, y a partir de
  r/D ≈ 2,5 el impacto ya no manda ([Wilke y Sesterhenn, «Statistics of fully turbulent impinging jets»](https://arxiv.org/pdf/1606.09167)). Con nuestro chorro
  (0,6–0,7 m de grosor con 3 ᛁ) eso son unos 1,5–1,8 m de radio: la masa de 3,6 m de ancho contra un muro con reacción 1 está en lo que toca. El muro no era el problema.
- Chorro contra un objeto FINITO: el régimen depende de la razón entre el radio del chorro y el del disco
  ([NASA, chorros contra discos de borde vivo](https://ntrs.nasa.gov/api/citations/19770023469/downloads/19770023469.pdf)); contra un cilindro convexo los
  anillos de vórtice solo lo envuelven en parte (resumen de la búsqueda sobre chorros contra cilindros; no se abrió el trabajo original).
  El chorro de pared no puede abrirse más allá del borde del objeto: ahí se separa y sigue. La masa del choque tiene que escalar con el objeto, no con la casilla.
- Práctica en VFX de juegos: los impactos se hacen a escala real respecto a un personaje de 2 m, se orientan a la normal del golpe y la escala es lo primero que
  se cuida ([80.lv, lanzallamas en UE4 + Houdini](https://80.lv/articles/creating-a-flamethrower-visual-effect-in-unreal-engine-4-houdini);
  [Mythforge, Fire Magic VFX](https://forums.unrealengine.com/t/mythforge-games-fire-magic-vfx/2855802)). Un juego que usa una simulación de fluidos en tiempo real para
  el fuego: [Ignitement (Unity)](https://unity.com/blog/real-time-fluid-simulation-fire-vfx-ignitement-breakdown) (no se pudo leer desde aquí: queda como pista).
- Y el origen del efecto: es un port de una demo de fuego contra un ESCUDO de campo de fuerza (lejrimostfa/force-field-vfx-threejs): está hecha para envolver
  una esfera de 2 m de radio. Es el caso «choque grande» por diseño.

**Qué se ha hecho.**

1. `HazGasJuego.solido_real(casilla)` mide lo que de verdad hay: la colisión real de las piezas que tocan la casilla (capa `Terreno3D.CAPA_SOLIDO`), recortada
   a la casilla; si no hay, el contorno del modelo del objeto que la ocupa. Esa caja es el sólido del gas (`primitivas_estaticas`), no la columna. Un bloque
   empujable es solo su caja. Si no se puede medir, o llena la casilla, la columna de siempre (un muro). Lo medido se guarda 1,5 s por casilla.
2. La masa del choque tiene un **alcance** alrededor del punto de contacto: el radio del objeto + 0,25 m (`alcance_de` → `HazGas.alcance_objeto` → `k5.z`,
   `REAC_OBJ` en los shaders). Lo que pasa de ahí se apaga, valga lo que valga la reacción. Un muro o un escalón no tienen alcance.
   Bloque: su caja. Enemigo: el radio de su cápsula. Barrera: 0,6 casillas.
3. El peso del pilar baja con su tamaño (0,40 → 0,60) y ya no llega a 0,75: ni con potencia alta una roca da el choque grande.
4. Como la lógica para el haz en la cara de la casilla y la roca empieza más adentro, el chorro del gas se alarga ese hueco (`hueco_de`, como mucho una casilla)
   y la caja de lo golpeado llega al menos 0,3 m por encima de la mano: el chorro toca la roca.

Todo va con el mismo ajuste: con `vfx_haz_gas_reaccion_acotada` = false, la columna y el choque de antes.

5. En el shader, la columna del chorro (la parte que la reacción no toca) acaba en el contacto: lo que sigue por el eje por encima de una roca baja ya es
   masa del choque y se acota como el resto (`reac_columna`).

**Medidas** (banco fuera del juego, gas real dibujado por software; roca de 1,4 m de lado y 1,3 m de alto; masa del choque a los 0,9 s, ancho × alto).
«Antes» es el código anterior a la reactividad acotada (columna de casilla entera, reacción 1).

| caso | antes | ahora |
|---|---|---|
| fuego, 1 línea (ligera) | 3,5 × 2,9 m · 1,7 m³ | 1,5 × 1,6 m · 0,4 m³ (reacción 0,21) |
| fuego, 3 líneas (media) | 3,9 × 2,2 m · 3,8 m³ | 2,0 × 2,0 m · 1,9 m³ (reacción 0,37) |
| fuego, 6 glifos (alta) | 4,7 × 3,1 m · 10,0 m³ | 2,3 × 2,1 m · 3,7 m³ (reacción 0,52) |
| agua, 3 líneas | 2,0 m de ancho | 1,2 m de ancho |
| rayo, 3 líneas | 2,1 m de ancho | 1,1 m de ancho |
| fuego, 3 líneas, bloque empujable | 7,3 m³ | 1,9 m³ |

El muro no cambia respecto a §5 (6 glifos contra un muro con reacción 1: 9,90 m³, igual que antes).
Hoja: `docs/capturas/vfx_en_juego/haz_gas_reaccion/HOJA_ROCA_ANTES_AHORA.jpg`.

**Coste.** Medir una casilla es una consulta física (0,2–0,8 ms en el Bosque 01, sin GPU) y se guarda 1,5 s; un haz mide las casillas bloqueadas de su dominio
una vez al crearse. En GPU, un uniforme más (`k5.z`) y dos `smoothstep`. No medido en la 3070.

**Sin verificar.** No se ha visto en el juego ni en la 3070: las medidas son del banco, con una caja gris por roca. Las pruebas con GPU de
`prueba_haz_gas_juego`, `_agua` y `_viento_rayo` no se han vuelto a pasar (apagan el ajuste, así que miden el camino de antes).
