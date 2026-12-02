# Ruinas: 20 salas rehechas, interior de mazmorra, cámara y placeholders

2 de diciembre de 2026. Pedidos de Pablo, en orden:

1. Rehacer las salas más débiles de las 30 de ruinas (las 9 originales, las 5 con alternativas solo de forma, las 2 donde una solución domina y las que repetían «tierra sobre la placa»), con más trampas, varias soluciones reales y premio a combinaciones de glifos. Después, playtest.
2. Que el estilo ruinas del generador parezca un **interior** (mazmorra), no un bosque; revisar los **muros del sur** que tapan la vista; ver si las salas permiten una **cámara más fija**.
3. Aplicar lo que valga del análisis de placeholders (`docs/ANALISIS_PLACEHOLDERS_RUINAS_2026-12-02.html`) y apartar lo mejorable para decidir luego si se genera un asset.

## 1 · Motor: las trampas mecánicas son piezas del puzle

Pinchos, mazo pendular, prensa y roca rodante eran decorado montado a mano por el control de RuinasGlifos sobre placas falsas: no interactuaban con nada. Ahora son la pieza `mecanismo` (`escenas/puzle.gd`, `objetos/trampa_mecanica_ruinas.gd`):

`; pieza m mecanismo x y tipo=pinchos|pendulo|prensa|roca dir=n|e|s|o cada=2.4 desfase=0 largo=2 dura=0.65`

- **Se atascan** con algo que pese en lo que barren (roca, bloque, vagoneta, losa de tierra).
- **Hieren** a la jugadora y a los enemigos; los pinchos también saltan con un enemigo encima.
- **Rompen** lo explosionable de su recorrido (muro agrietado, jarrón, caja), el mazo **rasga cuerdas** y la prensa **prende barriles**.
- **La prensa, abajo, pesa 2**: pisa la placa que tenga debajo.
- Señales `golpea`, `atascada`, `libre`; condiciones `atascada|libre`, `activa|apagada`; acciones `apagar(s)` y `encender`.

**Datos del motor que han guiado el diseño** (medidos con hechizos reales):

- Dos losas de tierra **no se apilan**: una placa de **peso 2** elimina el atajo de «tierra sobre la placa».
- La tierra **no llega a 4 casillas**.
- **Buscar no dobla esquinas** (necesita ver el blanco); lo que premia Buscar es el **farol que no para**: la flecha recta llega tarde.
- La lava solo se enfría con **agua que queda en la simulación** (flecha de agua o un canal), no con una gotera ni con una línea de agua.
- Una roca empujada a un callejón sin salida **vuelve a su casilla a los 3 s** (el motor la da por atascada).

## 2 · Las 20 salas

**T** = trampas · **★** = premio a una combinación de glifos.

### Nivel original (RuinasGlifos)

| Sala | Soluciones verificadas | T | ★ |
|---|---|---|---|
| 01 El tótem prestado | **Que dispare él**: un empujón saca la roca del tiro y la deja en la placa; el tótem enciende el brasero · **Hazlo tú**: losa + fuego (dos hechizos; la única sala con losa en la placa) | tótem | — |
| 02 La pila tras el mazo | **Rebote** desde la boca del nicho · **Atascar** el mazo con una losa en la boca y disparar de cerca | mazo dentro del nicho | flecha+rebote |
| 03 El fuego que elige | **Buscar** entre dos pilares · **Bajo el mazo**: los pilares tapan el tiro recto y hay que ponerse en su barrido | mazo | **farol que no para**: solo flecha+buscar lo alcanza → cofre extra |
| 04 El pasillo prestado | **Muro** de tierra · **Mojar** el mascarón (8 s) y correr | mascarón | — |
| 05 La galería de las prensas | **Atascar** las dos prensas con losas · **Parar**: el botón las detiene 10 s | dos prensas | — |
| 06 La puerta que escucha | **A distancia**: flecha+pulso lejos del gas · **Quemar y pisar**: quemar la seta y pulso a los pies | seta venenosa | flecha+raido |
| 07 El guardián y la prensa | **Pelear** (el fuego quema el escudo) · **Trampas**: atraerlo a prensas y pinchos (playtest) | dos prensas, pinchos | — |
| 08 Las dos bocas de la cisterna | **Tapar** tras la bifurcación · **Llenar**: el riego abre la segunda boca del manantial | surtidor | — |
| 09 El patio de la roca rodante | **Liberar el carril**: un empujón saca al patio la roca que atasca la trampa y la roca rodante tira el muro (pero sigue rodando por el paso) · **A golpes**: tres tierras y la trampa queda atascada | roca rodante, pinchos | — |

### Alas (10–30)

Se rehacen 11 de 21; las otras 10 (11, 12, 13, 14, 15, 18, 22, 23, 26, 29) ya tenían alternativas reales.

| Sala | Antes | Ahora (verificado) |
|---|---|---|
| 10 El mazo que corta la amarra | losa o muro sobre la isla | **liberar el mazo** atascado para que rasgue la cuerda del puente · **quemar** la cuerda |
| 16 La prensa que abre la reja | roca o tierra en la placa | placa de peso 2 bajo una prensa: **roca mediana** · **ventana**: disparar mientras la prensa la pisa. La losa la empeora (atasca la prensa) |
| 17 Un chorro o la gotera | línea o dos flechas | **línea** a los dos riegos · **gotera**: moja el segundo cada pocos segundos; solo hay que regar el primero a tiempo |
| 19 La roca que abre el tiro | dos golpes de tierra, flecha o línea | **roca rodante** liberada tira el muro (lenta y segura) · **a golpes** desde el tiro del dragón (rápida y peligrosa) |
| 20 Una ayudante de piedra o de hierro | roca o tierra en la placa | placa de peso 2: **roca mediana** · **vagoneta** lanzada con el botón. La losa no basta |
| 21 Escuchar tras el mazo | pulso a los pies o con flecha | **a distancia** bajo el mazo (★ flecha+raido) · **atascar** el mazo y pulso a los pies |
| 24 El ariete y el farol | ariete o seis tierras (dominada) | el brasero del ariete es un **farol que no para**: **flecha+buscar** (★) · **tres tierras** al muro |
| 25 El canal que enfría la lava | enfriar o tierra en la placa | roca mediana y placa de peso 2: **flecha a la lava** (22 s, hay que empujar deprisa) · **regar la pila** que abre el canal viejo (fría sin prisa) |
| 27 Quemar o rodear | quemar el seto o tierra en la placa | roca mediana, placa de peso 2: **quemar** y empujar recto · **rodear** empujando sobre los pinchos (la roca los atasca) |
| 28 La cadena bajo la gotera | una flecha o dos (dominada) | la gotera corta el relé: **taparla** con tierra · **saltarse el eslabón** encendiendo el tercero |
| 30 Calor de dragón | fuego+agua con flechas o líneas | **fuego y agua** tú · **esperar** a que el dragón la ponga al rojo y solo echar agua |

**Solo en playtest** (dependen de reflejos o de la IA): cruzar al ritmo del mazo y de las prensas (02, 05), aguantar el veneno (06), atraer al guardián a las trampas (07), dar al farol sin Buscar con buena puntería (03, 24).

## 3 · Ruinas de interior (mazmorra)

Antes el estilo ruinas era «el bosque con muros del pack»: árboles en toda la masa de muro, hierba asomando entre las losas, flores, setas y riqueza de bosque. Ahora, con `ruinas_interior` (de serie en el estilo ruinas del generador; casilla en su interfaz):

- todo el suelo de salas y pasillos es **losa** (sin hierba, flores ni setas);
- fuera de las salas **no hay bosque sino oscuridad**: suelo oscuro bajo la masa de muro y fondo casi negro;
- luz nueva **«mazmorra»** (alta, neutra-cálida, sin el verde del bosque);
- es aspecto: colisión y rejilla no cambian. Las ruinas al aire libre siguen existiendo (casilla apagada).

## 4 · Muros del sur

Con la cámara del juego (45° sobre el suelo), un muro de 3 m tapa más de una casilla detrás de él y el muro bajo de 1,5 m (el que ya se ponía al sur de las salas cerradas) tapa la fila donde se pisa junto a la pared. Solución elegida: **cortarlos**. En interior, todo tramo horizontal con suelo al norte va cortado a un 35 % del muro bajo (~0,5 m: se ve el canto, no la cara), como en las mazmorras vistas desde arriba. Ajustable: `ESCALA_SUR_INTERIOR` en `presentacion/paredes_stylescape.gd`. La transparencia alrededor de la jugadora (Ocluso3D) sigue igual para lo demás.

## 5 · Cámara más fija

Medido: con el zoom de serie se ven ~4,6 × 3,7 casillas y las salas de puzle de las ruinas miden 11–15 casillas. Encuadrar la sala entera con la cámara quieta exigiría alejar la cámara entre 3 y 4,5 veces: no cabe. Lo más fijo que cabe es una **zona muerta**: mientras la jugadora se mueve por el centro de la pantalla (2 × 1,4 casillas) la cámara no se mueve, y al salir la arrastra lo justo (sin el adelanto del gamefeel). Ángulo y giro intactos. Se pone en las ruinas de interior (`ZONA_MUERTA_RUINAS` en `exportador_mapa.gd`); para valorarla en el playtest.

## 6 · Placeholders

Aplicado (con piezas que ya existían; solo aspecto, la lógica no cambia):

- **Placas**: de peso → `placa_peso` (redonda, borde de piedra); de presencia → la losa de la Cueva (`placa_presion_cueva`).
- **Receptores de agua** → `pila_ofrenda` con una lámina de agua que se enciende al mojarla.
- **Pulsadores de magia** → pedestal y botón hundible de `puzle_dungeon.glb` con un aro que brilla al activarse.
- **Roca rodante** → `roca_est_0` con el pivote en su centro.

Apartado (para decidir si merece un asset nuevo):

| Placeholder | Por qué se aparta |
|---|---|
| Mazo pendular, prensa, pinchos | el propio análisis dice que no hay pieza: hay que crear conjunto articulado/guiado y punta retráctil |
| Rejas | `reja_hoja` trae una cerradura visible que sugiere buscar llave: hay que quitarla del modelo |
| Balsa | los amarres tensos necesitan geometría propia; el rollo de cuerda no sirve |
| Indicador de nivel | pide marcas nuevas (banda de bronce a la cota objetivo) |
| Cierres de hielo | la hoja existe, pero falta el deshielo progresivo y encajarla sin invadir la cuenca: lo dejo para cuando se toque la compuerta |
| «Reponer guardián» | ya no existe: la sala 07 se rehízo con un vigía |

## Resultados de las pruebas

Godot 4.7.2, sin ventana salvo las capturas (OpenGL). Registros en `output/ruinas_rehechas_2026-12-02/`.

| Prueba | Qué comprueba | Resultado |
|---|---|---|
| `prueba_trampas_mecanicas_ruinas.gd` | los cuatro mecanismos: aviso, golpe, atasco, apagar, orientación, prensa que pesa, golpe que rompe | FALLOS: 0 |
| `prueba_soluciones_ruinas.gd` (las 30 salas) | cada solución con hechizos, empujones y pasos de verdad, y los casos que NO deben resolver | 98 pruebas, FALLOS: 0 |
| `generar_ruinas_glifos.gd` y `generar_ruinas_alternativas.gd` | los cuatro niveles se regeneran (semillas 9, 3, 3, 2) y montan sin avisos | FALLOS: 0 |
| `prueba_ruinas_glifos.gd` | nivel original: reproducible, cuatro mecanismos montados, repertorio, selector | FALLOS: 0 |
| `prueba_prototipo_30_ruinas.gd`, `prueba_reinicio_ruinas.gd` | las tres alas y el reinicio por ala | FALLOS: 0 |

Lo que no prueba el banco: la dificultad y la legibilidad (para eso es el playtest) y lo que depende de reflejos o de la IA (lista de arriba). Los procesos de Godot siguen dejando avisos de recursos al salir: no se presentan como ejecuciones limpias del motor.

Durante el diseño, el banco encontró cinco fallos de diseño que se corrigieron antes de darlo por bueno: una roca atascadora que tapaba el tiro del dragón (19), un mazo encima de la vía de la vagoneta (24), un Buscar que no podía doblar una esquina (24), un enfriamiento de lava con gotera y línea que el motor no admite (25) y un hueco sin salida que devolvía la roca a su sitio (09).
