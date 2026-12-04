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

## Pendiente

- Llevar la elegida al suelo de verdad. Hoy solo existe en esta escena de prueba.
- Si se elige la 41 o la 42, sus texturas son generadas: pasarlas a algo pintado (Meshy o a mano).
- Si se elige la 43 o la 44, ya son del pack Lost Cave.
- El musgo y las orillas como geometría, no como textura.
- Las paredes siguen muy oscuras con la luz de la prueba 34. Si se quieren como en la referencia (gris azulado con detalle), hay que darles
  algo de luz de relleno propia.
