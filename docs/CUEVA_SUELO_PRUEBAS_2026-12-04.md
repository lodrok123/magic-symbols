# Cueva de Terra Fina: 40 pruebas de suelo y 5 finalistas (4/12/2026)

Pablo, con una captura de referencia (cueva estilo Fae Farm) y la cueva de Free Taro de Kena: «No me convence. Diseña y ejecuta las siguientes
pruebas, analízalas y presenta láminas coherentes con los mejores resultados». Buscamos una cueva oscura con brillo natural: el de las
antorchas y el de los propios assets (cristales, raíces…).

## Cómo verlo

```
E:\magic-symbols\tools\Godot_v4.7.2-stable_win64.exe --path E:\magic-symbols res://escenas/PruebaCuevaTerrafinaLuz.tscn
```

Teclas:
- **Alt+→ / Alt+←:** pasa de prueba. El rótulo dice cuál es.
- **0:** el suelo de antes.
- **1–40:** las pruebas.
- **41–45:** las finalistas.
- **Ctrl+1…7:** salta a cada sala.

Láminas en `C:\Users\pablo\Documents\magic-symbols\revision_cueva_suelo_2026-12-04\`:
- **Lámina final:** `finalistas\lamina_FINAL.png`. Cada fila es una finalista; a la izquierda, la charca de cristales, y a la derecha, la galería con antorcha.
- **Una lámina por tanda y sala:** `lamina_<A-G>_<charca|galeria>.png`. La primera imagen de cada lámina es siempre el suelo de antes.
- **Fotos sueltas:** `prueba_NN_<sala>.png`.

Para repetirlas:
```
E:\magic-symbols\tools\Godot_v4.7.2-stable_win64.exe --path E:\magic-symbols --script res://herramientas/captura_cueva_suelo_lab.gd -- C:\Users\pablo\Documents\magic-symbols\revision_cueva_suelo_2026-12-04
```

## Montaje

- **`escenas/suelo_lab_cueva.gdshader`:** un material de suelo con un mando por prueba. Controla:
  - textura, contraste, relieve, color, escala;
  - quitar el naranja, las grietas grandes, el posterizado;
  - máscaras por distancia a la pared y al agua (tierra, grava, arena, musgo, humedad);
  - ondulación.
- **`escenas/cueva_suelo_lab.gd`:** contiene las pruebas, en la tabla `PRUEBAS`. Tapa el suelo de la maqueta solo en esta escena y monta los
  extras: sombras de contacto, piedrecitas, rocas hundidas, lajas, centro despejado, tinte de muros, menos plantas, cristales y cámara.
- **`tools/texturas_suelo_lab_cueva.py`:** genera las texturas de lajas, roca continua, roca erosionada, grava y ruido, todas sin costura.
- **Pruebas 1–32 y 35:** usan la luz tenue de ahora. La 33 usa luz neutra y la 34, ambiente frío apagado con antorchas cálidas.

## Lo que dicen las 40 pruebas

| # | Prueba | Resultado |
|---|---|---|
| 1 | Un solo color, sin textura | Casi igual que el actual. **El disgusto no viene principalmente de la textura**: con esta luz el detalle apenas llega a la cámara. |
| 2–3 | Contraste a la mitad / casi nada | Algo más limpio, sin cambiar la sensación de fondo. |
| 4–5 | Sin relieve / color uniforme | Diferencias mínimas: el relieve de normales no es lo que ensucia. |
| 6 | Solo roca, sin tierra | **Peor**: la roca del pack, vista sola y grande, sale con un arrugado menudo que se lee como suciedad. |
| 7–9 | Escala ×2, ×4, ×½ | ×2 y ×4 calman el suelo. ×½ se vuelve grano y no molesta, pero tampoco aporta. |
| 10 | Grandes lajas | Se lee de lejos, pero con juntas oscuras parece barro cuarteado. |
| 11 | Roca casi continua | **Tranquila y aún de piedra**. Es la mejor base. |
| 12 | Piedra erosionada | Suave y amable, aunque algo de «pavimento». Segunda mejor base. |
| 13–15 | Sin naranja / desaturado / gris cálido | Ayudan poco por separado: el color lo domina la luz azul. |
| 16 | Tierra parda | Funciona: más cálida y de cuento. |
| 17 | Suelo más claro | **Lo que más mejora la lectura**: separa suelo y muro. |
| 18 | Solo grietas grandes | Estructura sin ensuciar. Útil en poca cantidad. |
| 19–20 | Tierra junto a paredes / afloramientos | Correctos, pero sin impacto a esta luz. |
| 21 | Paso más liso | Imperceptible: no merece la pena. |
| 22 | Grava al pie | Conecta suelo y pared. Con el color de la textura salía como una banda clara y ruidosa; corregido en las finalistas (grava del mismo tono). |
| 23 | Musgo en islas pintadas | **Mal**: se lee como manchas de suciedad. El musgo tiene que ser geometría (matas) y no textura. |
| 24 | Humedad junto al agua y goteos | Los parches brillan con chispas naranjas de las antorchas. Solo junto al agua y sin goteos. |
| 25 | Sombras de contacto (SSAO) | Mejora suave y gratis: queda. |
| 26–27 | Piedrecitas al pie y rocas hundidas | Asientan las rocas. Quedan. |
| 28 | Lajas con volumen | No se ven a esta altura de cámara: descartada. |
| 29 | Ondulación del terreno | Abre rendijas entre casillas del suelo: descartada tal como está. |
| 30 | Centro despejado | Da descanso. Útil en salas de paso. |
| 31–32 | Mate / mate con parches húmedos | El mate es mejor. Los parches, igual que en la 24. |
| 33 | **Luz neutra** | **Destapa el problema**: con luz neutra la roca y la tierra se ven bien. Lo que «ensucia» es la luz azul-violeta sobre un suelo oscuro. |
| 34 | Antorchas cálidas, ambiente frío apagado | **Mejor que la tenue actual**: menos violeta y las antorchas destacan. Es la base de las finalistas. |
| 35 | Cámara más cerca | El suelo gana detalle, pero no cambia el juicio. |
| 36 | Roca suave (Fae Farm) | Buena dirección, estropeada por el musgo pintado. |
| 37 | Tierra de cuento | Muy oscura con la luz tenue. |
| 38 | Cueva mineral | Las lajas negras dominan. |
| 39 | Cueva húmeda | Demasiado verde y sucia. |
| 40 | Pintada simplificada | El posterizado sale como ruido. **Descartada**. |

### Conclusión

1. El problema principal es **el valor y el tono, no la textura**. El suelo era tan oscuro como los muros y la luz lo teñía de azul-violeta.
   En la referencia el suelo es claro, los muros más oscuros y el color lo ponen el agua, las plantas y las antorchas.
2. **Base tranquila:** roca continua, erosionada o tierra a escala ×2, con poco contraste y sin las manchas naranjas.
3. **Lo que asienta:** sombras de contacto, piedrecitas al pie y rocas un poco hundidas.
4. **El musgo y la humedad no se pintan:** el musgo va en matas de verdad junto a las plantas, y el agua con su orilla mojada.

## Las 5 finalistas (lámina final)

Todas tienen en común:
- el suelo más claro que los muros, con los muros algo oscurecidos;
- el ambiente frío poco saturado con antorchas cálidas de la prueba 34;
- sombras de contacto, piedrecitas al pie y rocas hundidas.

| # | Finalista | Para qué |
|---|---|---|
| 41 | **Roca suave clara** (roca continua gris cálida, arena suave junto a las paredes, orilla mojada) | La más cercana a la referencia de Fae Farm. **Mi recomendación.** |
| 42 | **Piedra erosionada fría** | Más estructura y más «antigua». Puede parecer pavimento. |
| 43 | **Tierra de cuento clara** (tierra del pack desaturada, ×2) | Lo más «Terra Fina» y lo más cálido. **Segunda opción.** |
| 44 | **Roca del pack, limpia** (sin naranja, contraste a la mitad, ×2, grava al pie) | La que mejor casa con las rocas de Lost Cave de los muros. |
| 45 | **Mineral: brillan los cristales** (con la luz tenue, sin plantas, racimos de cristales) | La alternativa oscura de verdad, para una sala especial. |

## Sobre la 43 (4/12): pruebas 46–51

Pablo: «vamos a probar con 43, desde la 43 integra», seis cosas en este orden. Cada prueba lleva la anterior más lo suyo, así que la lámina
enseña cómo se va sumando. La escena **arranca en la 51**; con Alt+← se vuelve atrás paso a paso.

| # | Qué se añade | Cómo |
|---|---|---|
| 46 | **Pie de las paredes** | Tierra más oscura y cálida, con grano de grava, en una franja de ancho irregular: más ancha en rincones y entre rocas (según la densidad de pared alrededor) y estrecha en lo abierto. Además, 339 fragmentos (piedrecitas y cantos), muchos más en los rincones. |
| 47 | **Objetos asentados** | Sombra de contacto suave (una calca oscura y difusa) bajo cada pieza de atrezo y de puzle (599), y sombras de contacto de pantalla (SSAO) más marcadas. Las rocas grandes se hunden un 22 % de su alto. |
| 48 | **Zonas amplias con causa** | El paso (lejos de las paredes) queda algo más claro y liso, los rincones junto al agua más oscuros, y hay pocos depósitos grandes de tierra más cálida. |
| 49 | **Orilla del agua** | Franja húmeda estrecha e irregular, más oscura y algo brillante, y 26 piedras medio metidas en el agua. Sustituye a la humedad ancha de la 43. |
| 50 | **Plantas con suelo** | Bajo cada planta, una mancha irregular de tierra húmeda con musgo en el centro. La primera versión (discos de 1–1,6 u) salía como lunares verdes alrededor de plantas diminutas: ahora son más pequeñas, más rotas y más suaves. |
| 51 | **Lajas semienterradas** | Hasta 8 grupos junto a paredes (nunca la sur): una laja grande (`lost_flatstone_a`) o mediana (`lost_stair_d`), hundida hasta que asoma 0,3 u, y 2–3 pequeñas (`laja_piedra`, `cuenco_piedra`). Dos grupos van fijos dentro de las vistas de la lámina. |

Láminas en `C:\Users\pablo\Documents\magic-symbols\revision_cueva_suelo_2026-12-04\sobre_43\`:
- `lamina_FINAL.png`: la 43 frente a la 51 en la charca, la galería y de cerca.
- `lamina_I_<charca|galeria|cerca>.png`: el paso a paso.

**Lo visto en las fotos:**
- A la distancia de juego los cambios son suaves, como se pedía. Lo que más se nota es la orilla oscura con sus piedras y las lajas junto a
  la pared.
- El pie de pared se lee como una sombra cálida al pie de los muros. Con los muros tan oscuros, la tierra acumulada apenas se distingue de la
  roca.
- Las zonas amplias apenas se aprecian con la luz de las antorchas dominando. Si se quieren más visibles, se suben `zona_*` en la prueba 48.

### Láminas rehechas y capas corregidas (4/12, tras «no entiendo las láminas»)

- **Qué fallaba:**
  - La primera foto del paso a paso era el suelo antiguo, no la 43.
  - Midiendo la diferencia entre fotos, los pasos 1, 3 y 5 no cambiaban casi nada. Las capas sí se aplicaban (comprobado con una prueba en
    rojo y verde), pero, tras el aclarado y la desaturación de la 43, su color quedaba igual que el del suelo.
- **Ahora:**
  - pie de pared casi negro-pardo y más ancho, con los fragmentos arrimados a la cara del muro (antes quedaban dentro de la roca);
  - paso central claramente más claro;
  - depósitos cálidos más grandes;
  - suelo bajo las plantas más oscuro y con musgo.
  Cada paso cambia de verdad la imagen: el paso 3 cambia alrededor del 40 % de la imagen y los demás, entre el 1 y el 15 %.
- **Láminas nuevas** en `C:\Users\pablo\Documents\magic-symbols\revision_cueva_suelo_2026-12-04\sobre_43_v2\`, hechas con
  `tools/laminas_suelo_marcadas.py`:
  - `01_partida_43.png`;
  - `02`–`07_paso_N.png`: cada paso con lo nuevo rodeado en amarillo, comparado con el anterior;
  - `08_todo_integrado_51.png`;
  - `09_todo_frente_a_partida.png`.
- **Qué no se marca:** el agua, la jugadora y las llamas, porque se mueven solas. Las capturas se hacen en modo `limpio` (sin rótulo y sin
  titileo de las luces).

## Tercera ronda (4/12): comparaciones 52–55

Pablo, sobre las láminas marcadas: el pie de pared se leía como hollín; algunas sombras de contacto quedaban como puntos; las zonas amplias
salían nebulosas; la orilla sumaba un borde oscuro a otro ya marcado; las manchas verdes bajo las plantas parecían peanas; y unas lajas
parecían plataformas superpuestas. Pidió tres comparaciones; se hicieron, cada una sobre la anterior, más la orilla aparte:

| # | Comparación | Cómo |
|---|---|---|
| 52 | 43 + contactos corregidos + lajas más enterradas | La sombra va **solo en la base**: tiene la forma y el giro del apoyo del objeto, cae rápido y no sube por él. Nada en lo diminuto (apoyo de menos de 0,5 u). Las sombras de contacto de pantalla tienen el radio corto (0,45). Hay hasta 6 grupos de lajas de tamaños distintos (dos grandes, una mediana, pequeñas), **inclinadas 5–12°** y hundidas hasta que solo asoman 0,08–0,2 u. Dentro de cada grupo no se pisan. |
| 53 | + acumulaciones pardas estrechas | La mitad de ancho y un **pardo cercano al suelo**, no casi negro. Va **solo en la mitad de los tramos de muro** (manchas grandes de ruido) y los fragmentos solo en esos tramos, pegados a la roca. |
| 54 | + humedad y musgo en 3 lugares concretos | Tres lugares: el rincón de la charca contra el muro, la orilla de la charca y una grieta junto al pozo de la galería. Cada uno lleva tierra húmeda más oscura y algo brillante, **musgo a parches con tierra a la vista** y 6–9 plantas que nacen dentro. Ya no hay manchas bajo cada planta. |
| 55 | + orilla interrumpida y rocas en el canto (extra) | La franja húmeda de la orilla cambia de ancho y **se corta en la mitad de su recorrido**. Además hay **rocas medio metidas en el agua** sobre el canto, que rompen el borde azul vertical. Primero salió una roca verde lima (`pn_meadows_stone2`) y se quitó. |

Láminas en `C:\Users\pablo\Documents\magic-symbols\revision_cueva_suelo_2026-12-04\sobre_43_v3\`:
- `01_partida_43.png`;
- `02`–`05_comparacion_N.png`: cada una con lo nuevo marcado frente a la anterior;
- `06_todo_integrado_55.png`;
- `07_todo_frente_a_partida.png`.

La escena arranca en la 55.

**Lo visto en las fotos:**
- La 54 es la que más aporta: las tres zonas húmedas tienen una causa que se reconoce y las plantas salen de ellas.
- La 52 y la 53 son sutiles a distancia de juego, como se pedía.
- El canto azul vertical del agua sigue ahí donde no hay roca. Quitarlo del todo es trabajo del agua (`AguaRender3D`), no del suelo.

## Cuarta ronda (4/12): la orilla, pruebas 56–58

Pablo, sobre la 55:
- manchas redondas casi negras junto al agua;
- piedras del borde de canto y demasiado altas;
- un canto azul vertical demasiado limpio. Propuso probar un tramo con pendiente o con escalón.

- **De dónde salían las manchas:** la orilla «a tramos» de la 55 se cortaba con ruido y dejaba islas. Además, su brillo de mojado reflejaba
  el entorno oscuro y salía casi negro.
- **Qué es el canto azul:** el agua está a solo 0,04 u bajo el suelo (medido). El canto es la pared de tierra vertical de la charca, vista a
  través del agua. Por eso el escalón y la rampa tienen que ir bajo el agua.

| # | Prueba | Cómo |
|---|---|---|
| 56 | Orilla continua y suave + piedras tumbadas | Oscurecimiento continuo desde el agua, de ancho variable y sin cortes. Es moderado (−30 % como mucho; la textura se sigue viendo), con una caída suave y poco brillo (rugosidad 0,45). Las piedras del borde van tumbadas 55–80° hacia el agua y más hundidas, con parte del volumen bajo el agua, y a veces un canto pequeño al lado. Sustituye a la orilla y a las rocas de la 55. |
| 57 | Opción A: escalón de roca en un tramo | Dos losas (`lost_stair_d`) bajo el agua, a 0,2 y 0,45 u de la superficie, en el borde entre la casilla de suelo (27, 21) y el agua. Se leen como una repisa rocosa somera que tapa la pared en ese tramo. |
| 58 | Opción B: rampa de roca en el mismo tramo | Una laja grande (`lost_flatstone_a`) que arranca a ras del agua en el borde y baja inclinada 11° hacia el fondo. |

Láminas en `C:\Users\pablo\Documents\magic-symbols\revision_cueva_suelo_2026-12-04\sobre_55\`:
- `01_partida_55.png`;
- `02_prueba_56.png`;
- `03_prueba_57.png` y `04_prueba_58.png`: en estas dos el marcado incluye algo de oleaje, porque lo nuevo está dentro del agua;
- `05_canto_comparado.png`: el tramo de cerca, sin marcas: borde actual, escalón y rampa.

La escena arranca en la 56; Alt+→ pasa a la 57 y otra vez a la 58.

**Opinión de Claude:**
- La 56 resuelve las manchas.
- La rampa (58) es la transición más natural: el canto desaparece y se lee como una orilla que baja.
- El escalón (57) queda más geométrico, como losas bajo el agua.
- Para usarlo en toda la cueva, lo bueno sería que el propio terreno tuviera orillas en rampa (el borde de la charca inclinado), no piezas
  puestas: es trabajo del agua y del terreno (`AguaRender3D` / `Terreno3D`), no del suelo de laboratorio.

### Decisión y prueba 59 (4/12)

Pablo elige la **rampa (58)**. Prueba **59** = la 56 con rampas en varios tramos de la orilla:
- **Dónde:** cada ~3–4 casillas al azar y siempre el tramo de la 58. Hay 12 en toda la cueva.
- **Qué pieza:** la laja grande (11°) donde el agua tiene 3 casillas o más de ancho, y una más corta (`lost_stair_d`, 15°) donde tiene 2.
  Así no asoma por la orilla de enfrente.
- **Ajustes:** `RAMPA_PROB` y `RAMPA_SEPARACION` en `escenas/cueva_suelo_lab.gd`.

La escena arranca en la 59. Láminas en `C:\Users\pablo\Documents\magic-symbols\revision_cueva_suelo_2026-12-04\rampas\`:
- `01_partida_56.png`;
- `02_rampas_marcadas.png`;
- `03_resultado_59.png`.

## Pendiente

- Llevar la elegida al suelo de verdad. Hoy solo existe en esta escena de prueba.
- Si se elige la 41 o la 42, sus texturas son generadas: pasarlas a algo pintado (Meshy o a mano).
- Si se elige la 43 o la 44, ya son del pack Lost Cave.
- El musgo y las orillas como geometría, no como textura.
- Las paredes siguen muy oscuras con la luz de la prueba 34. Si se quieren como en la referencia (gris azulado con detalle), hay que darles
  algo de luz de relleno propia.
