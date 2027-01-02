# Proporciones de sumicios y mouros (1 de enero de 2027)

Medidos los 26 modelos con esqueleto de las dos razas que hay en `arte/modelos`: 17 sumicios (la familia goblin de Monte Sumicio,
`presentacion/sumiciu_3d.gd`) y 9 mouros (los «elfos» del juego). Cada uno se compara con la figura base de su raza y tipo.

**Resultado: 11 no cumplen, 6 están en el límite y 5 cumplen** (los 4 restantes son las figuras base).

| | No cumplen | En el límite |
|---|---|---|
| **Sumicios** | `goblin_warrior_chibi`, `goblin_base`, `dona_comba` | `goblin_archer_chibi`, `goblin_asesino`, `benvito`, `goblin_chaman_rig`, `marimanta`, `anciano_sumicio` |
| **Mouros** | los ocho que no son la jugadora: `elfo_base`, `alchemist_elf`, `fantasma_elfo_rig`, `pedro_chosco`, `jugadora_base`, `chibi_elf`, `woodland_wanderer_suave`, `moura_viajera` | — |

**El canon de los mouros es `jugadora_intermedia`** (decisión de Pablo, 1/1/2027): todos los mouros se miden contra ella. Es el
único modelo con esa proporción, así que los otros ocho quedan fuera: son chibis de 3,3 a 3,8 cabezas y ella mide 4,44.

En los sumicios conviven tres moldes de cuerpo: el goblin de combate de cabeza grande, el vecino del poblado y el goblin esbelto de
orejas cortas.

Láminas generales: [sumicios](capturas/proporciones_razas_2027-01-01/lamina_sumicios.png) ·
[mouros](capturas/proporciones_razas_2027-01-01/lamina_mouros.png) ·
[estatura en el juego](capturas/proporciones_razas_2027-01-01/estaturas_juego.png).

---

## 1. Qué se mide

Todo sale del GLB en reposo, con la piel aplicada y con la corrección que el juego hace al cargar (`Pj3D.PROPORCIONES`: la cabeza de
`jugadora_base` a 0,80). La unidad es **el alto del personaje sin gorro**, de modo que un gorro alto no cambia ninguna medida.

| Medida | Qué es | Tolerancia |
|---|---|---|
| **Cabezas** | alto sin gorro / alto de la cabeza (barbilla a coronilla, con su pelo) | ±10 % (±15 % si la cabeza va tapada) |
| **Piernas** | altura de la articulación de la cadera | ±12 % |
| **Tronco** | de la cadera al hombro | ±20 % |
| **Brazo** | del hombro a la muñeca | ±15 % |
| **Hombros** | distancia entre las dos articulaciones del hombro | ±20 % |
| **Orejas** | envergadura de la cabeza de punta a punta de oreja | ±25 % |

Hasta 1,25 veces la tolerancia el modelo queda «en el límite»; por encima, «no cumple». Mano, pie y ancho de cadera también se miden
(`medidas.json`), pero no deciden: dependen de mangas, botas y faldas.

La barbilla y la coronilla se leen a ojo en láminas ampliadas con regla, porque los pesos del hueso de la cabeza arrastran gorro,
pelo y barba. En los modelos marcados con **≈** la coronilla va bajo un gorro o capucha (o la barbilla bajo barba o embozo) y es una
estimación: por eso su tolerancia en cabezas es más ancha.

## 2. Figuras base

En los sumicios, una por tipo: la más cercana a la mediana de su grupo y, si se podía, sin gorro, para que su medida no sea
estimada; los ancianos se comparan con el adulto de su género. En los mouros la figura base es `jugadora_intermedia` para todos,
porque no hay varón ni anciano con su proporción.

| Raza | Tipo | Figura base | Cabezas | Piernas | Tronco | Brazo | Hombros | Orejas |
|---|---|---|---|---|---|---|---|---|
| Sumicio | varón | `grubwick_sumicio` (tejedor) | 3,28 | 0,42 | 0,21 | 0,23 | 0,25 | 0,69 |
| Sumicio | mujer | `iria_sumicio` (panadera) | 3,23 | 0,40 | 0,22 | 0,23 | 0,21 | 0,64 |
| Sumicio | aprendiz | `mosscap_sumicio` ≈ | 3,27 | 0,38 | 0,23 | 0,24 | 0,23 | 0,62 |
| Mouro | todos | `jugadora_intermedia` (Mid) | 4,44 | 0,51 | 0,18 | 0,18 | 0,18 | 0,25 |

Leídas juntas, las dos razas se distinguen bien: el sumicio tiene la cabeza mucho mayor (3,3 cabezas frente a 4,4), las piernas más
cortas (0,40 frente a 0,51), los hombros más anchos (0,21 – 0,25 frente a 0,18), los brazos más largos (0,23 frente a 0,18) y las
orejas dos veces y media más largas (0,65 frente a 0,25 del alto).

---

## 3. Sumicios

![Sumicios](capturas/proporciones_razas_2027-01-01/lamina_sumicios.png)

Entre paréntesis, la desviación respecto a la figura base en %. **Negrita**: fuera de tolerancia. *Cursiva*: en el límite.

| Modelo | Tipo | Cabezas | Piernas | Tronco | Brazo | Hombros | Orejas | Veredicto |
|---|---|---|---|---|---|---|---|---|
| `grubwick_sumicio` | varón | 3,28 | 0,42 | 0,21 | 0,23 | 0,25 | 0,69 | **base** |
| `goblin_warrior_chibi` | varón | **2,65 (−19)** | 0,37 (−11) | 0,21 (−1) | 0,23 (+1) | *0,19 (−25)* | 0,66 (−3) | **no cumple** |
| `goblin_base` ≈ | varón | 3,58 (+9) | 0,46 (+10) | 0,21 (−1) | 0,23 (0) | **0,19 (−25)** | *0,49 (−28)* | **no cumple** |
| `goblin_archer_chibi` ≈ | varón | *2,76 (−16)* | 0,40 (−5) | 0,19 (−8) | 0,21 (−7) | 0,22 (−14) | 0,65 (−5) | límite |
| `goblin_asesino` ≈ | varón | *2,67 (−19)* | *0,37 (−12)* | 0,21 (−3) | *0,19 (−16)* | 0,23 (−10) | 0,61 (−11) | límite |
| `benvito` ≈ | varón | 2,95 (−10) | 0,37 (−11) | 0,21 (−3) | 0,20 (−12) | 0,23 (−9) | *0,51 (−26)* | límite |
| `goblin_chaman_rig` ≈ | anciano | 3,66 (+12) | 0,42 (−1) | 0,20 (−8) | 0,20 (−15) | 0,22 (−15) | *0,48 (−30)* | límite |
| `anciano_sumicio` | anciano | *3,65 (+11)* | 0,42 (+1) | 0,24 (+14) | 0,22 (−5) | 0,26 (+5) | 0,72 (+5) | límite |
| `iria_sumicio` | mujer | 3,23 | 0,40 | 0,22 | 0,23 | 0,21 | 0,64 | **base** |
| `dona_comba` | mujer | 3,23 (0) | 0,38 (−4) | 0,24 (+12) | 0,21 (−8) | **0,33 (+54)** | *0,46 (−28)* | **no cumple** |
| `marimanta` ≈ | anciana | 3,63 (+12) | 0,45 (+12) | 0,20 (−7) | 0,21 (−10) | *0,16 (−23)* | 0,48 (−25) | límite |
| `tendera_sumicio` | mujer | 2,99 (−7) | 0,38 (−4) | 0,22 (+2) | 0,25 (+9) | 0,20 (−6) | 0,65 (+1) | cumple |
| `mira_sumicio` ≈ | mujer | 3,25 (+1) | 0,37 (−8) | 0,20 (−6) | 0,21 (−8) | 0,23 (+7) | 0,63 (−2) | cumple |
| `wanderer_sumicio` ≈ | mujer | 3,12 (−3) | 0,35 (−12) | 0,24 (+9) | 0,24 (+4) | 0,22 (+3) | 0,63 (−2) | cumple |
| `mosscap_sumicio` ≈ | aprendiz | 3,27 | 0,38 | 0,23 | 0,24 | 0,23 | 0,62 | **base** |
| `grumbletwig_sumicio` ≈ | aprendiz | 3,19 (−2) | 0,35 (−7) | 0,27 (+18) | 0,24 (+2) | 0,24 (+2) | 0,63 (+1) | cumple |
| `forest_witch_sumicio` ≈ | aprendiz | 3,25 (−1) | 0,37 (−3) | 0,24 (+6) | 0,23 (−4) | 0,22 (−5) | 0,57 (−9) | cumple |

### No cumplen

**`goblin_warrior_chibi`** (vecino adulto del poblado y goblin guerrero de la Fraga). Cabeza demasiado grande: mide 2,65 cabezas de alto
frente a 3,28 (−19 %). La barbilla le cae al 62 % del alto y a Grubwick al 69,5 %. Los hombros son un 25 % más estrechos.
Es la figura «Vecino» por defecto de `sumiciu_3d.gd`, así que es el sumicio que más veces sale, y en el poblado está al lado de
Grubwick, Iria y el anciano.

![goblin_warrior_chibi](capturas/proporciones_razas_2027-01-01/comparativa_goblin_warrior_chibi.png)

**`goblin_base`** (gorro verde del gremio; esqueleto donante de la familia). Hombros un 25 % más estrechos y orejas un 28 % más
cortas (0,49 frente a 0,69). Además tiene las piernas más largas (+10 %) y la cabeza más pequeña (+9 % en cabezas, estimada bajo el
gorro), las dos dentro de tolerancia. Fuera de lo que se mide: es el único de piel ocre y con cara de facciones realistas.

![goblin_base](capturas/proporciones_razas_2027-01-01/comparativa_goblin_base.png)

**`dona_comba`** (la tendera). Hombros un 54 % más anchos que Iria (0,33 frente a 0,21). Cabeza y piernas son las de la raza. La
anchura viene del diseño («goblin regordeta», `PROMPTS_DONA_COMBA.md`), pero las orejas son un 28 % más cortas y eso no lo pide el
diseño.

![dona_comba](capturas/proporciones_razas_2027-01-01/comparativa_dona_comba.png)

### En el límite

- **`goblin_archer_chibi`** (aprendiz del poblado y arquero) y **`goblin_asesino`**. Son el mismo molde que el guerrero, de cabeza grande:
  un 16 % y un 19 % menos de cabezas de alto. Quedan en el límite y no fuera solo porque llevan capucha o gorro y la medida es estimada. El asesino tiene
  además el brazo un 16 % más corto y las piernas un 12 % más cortas.
  [Comparativa del arquero](capturas/proporciones_razas_2027-01-01/comparativa_goblin_archer_chibi.png) ·
  [del asesino](capturas/proporciones_razas_2027-01-01/comparativa_goblin_asesino.png).
- **`benvito`**. Orejas un 26 % más cortas. La cabeza está justo en el borde (2,95 cabezas, −10 %) y las manos son un 35 % más
  pequeñas. [Comparativa](capturas/proporciones_razas_2027-01-01/comparativa_benvito.png).
- **`goblin_chaman_rig`**. Orejas un 30 % más cortas; cabeza más pequeña (+12 % en cabezas), brazo −15 % y hombros −15 %, los tres en
  el borde. [Comparativa](capturas/proporciones_razas_2027-01-01/comparativa_goblin_chaman_rig.png).
- **`marimanta`**. Hombros un 23 % más estrechos, y cuatro medidas más rozando el borde en el mismo sentido: orejas −25 %, cabeza
  más pequeña (+12 %), piernas más largas (+12 %) y pies la mitad de largos. Es una figura esbelta al lado de las vecinas.
  [Comparativa](capturas/proporciones_razas_2027-01-01/comparativa_marimanta.png).
- **`anciano_sumicio`**. Solo la cabeza (+11 % en cabezas), y es porque está calvo: el cuerpo es el de Grubwick. No pide cambio.
  [Comparativa](capturas/proporciones_razas_2027-01-01/comparativa_anciano_sumicio.png).

### Los tres moldes

| Molde | Modelos | Cabezas | Orejas | Hombros |
|---|---|---|---|---|
| Goblin de combate | guerrero, arquero, asesino | 2,65 – 2,76 | 0,61 – 0,66 | 0,19 – 0,23 |
| Vecino del poblado | los ocho `*_sumicio` restantes, Benvito, Doña Comba | 2,95 – 3,28 | 0,46 – 0,69 | 0,20 – 0,33 |
| Goblin esbelto | `goblin_base`, chamán, Marimanta | 3,58 – 3,66 | 0,48 – 0,50 | 0,16 – 0,22 |

El anciano (3,65 cabezas por la calva) es del molde del vecino. Se ha tomado el vecino como canon porque es el que comparten más
modelos (10 de 17). Si el canon fuera el guerrero, la lista se invertiría: quedarían fuera los del poblado, que miden entre un
11 % y un 24 % más de cabezas de alto.

---

## 4. Mouros

![Mouros](capturas/proporciones_razas_2027-01-01/lamina_mouros.png)

Figura base de todos: `jugadora_intermedia`. «Cabeza ×» es la escala de cabeza que igualaría las 4,44 cabezas (orientativa, ver abajo).

| Modelo | Tipo | Cabezas | Piernas | Tronco | Brazo | Hombros | Orejas | Cabeza × | Veredicto |
|---|---|---|---|---|---|---|---|---|---|
| `jugadora_intermedia` | mujer | 4,44 | 0,51 | 0,18 | 0,18 | 0,18 | 0,25 | — | **base** |
| `jugadora_base` | mujer | **3,64 (−18)** | 0,47 (−8) | 0,18 (+5) | **0,23 (+27)** | 0,15 (−18) | **0,34 (+34)** | ×0,77 | **no cumple** |
| `moura_viajera` | mujer | **3,77 (−15)** | 0,49 (−5) | 0,18 (+3) | 0,20 (+10) | **0,13 (−27)** | 0,31 (+22) | ×0,81 | **no cumple** |
| `woodland_wanderer_suave` ≈ | mujer | **3,38 (−24)** | **0,43 (−16)** | 0,20 (+16) | *0,21 (+16)* | 0,15 (−17) | — | ×0,69 | **no cumple** |
| `chibi_elf` | mujer | **3,28 (−26)** | **0,34 (−33)** | **0,30 (+70)** | *0,21 (+18)* | *0,14 (−20)* | **0,42 (+66)** | ×0,66 | **no cumple** |
| `elfo_base` | varón | **3,64 (−18)** | 0,49 (−3) | 0,20 (+16) | **0,24 (+34)** | 0,18 (−1) | **0,35 (+39)** | ×0,77 | **no cumple** |
| `alchemist_elf` | varón | **3,48 (−22)** | 0,46 (−10) | 0,20 (+13) | **0,22 (+21)** | 0,18 (0) | **0,39 (+53)** | ×0,72 | **no cumple** |
| `fantasma_elfo_rig` | varón | **3,53 (−20)** | 0,49 (−3) | 0,20 (+16) | **0,36 (+96)** | 0,19 (+2) | **0,39 (+55)** | ×0,74 | **no cumple** |
| `pedro_chosco` ≈ | anciano | **3,51 (−21)** | **0,38 (−26)** | **0,25 (+45)** | 0,20 (+11) | **0,25 (+38)** | **0,37 (+46)** | ×0,73 | **no cumple** |

Las orejas de `woodland_wanderer_suave` van dentro de la capucha y no se miden.

### Lo que falla en los ocho

- **La cabeza.** Todos miden entre un 15 % y un 26 % menos de cabezas de alto: la cabeza es entre 1,2 y 1,35 veces la que toca.
  Es la diferencia que se ve a la distancia del juego y la única que comparten los ocho.
- **Las orejas** salen entre un 22 % y un 66 % más largas, pero casi todo es arrastre de la cabeza: medidas en cabezas son
  1,1 en Mid y entre 1,2 y 1,4 en los demás. Al corregir la cabeza se corrigen.
- **El brazo.** Mid lo tiene corto, 0,18 del alto: colgando, la muñeca llega justo a la cadera, que es lo que pedía su prompt.
  Los chibis lo tienen entre 0,20 y 0,24 (el fantasma, 0,36), y la muñeca les queda por debajo de la cadera.
- **Las piernas están bien** en los que las enseñan (`elfo_base`, `jugadora_base`, la Moura, el alquimista, el fantasma: de −3 % a
  −10 %). Solo fallan donde el rig tiene la cadera baja bajo ropa larga.

### Uno a uno

**`jugadora_base`** (la jugadora chibi anterior). 3,64 cabezas (−18 %) y brazo un 27 % más largo. Hombros un 18 % más estrechos,
dentro de tolerancia.

![jugadora_base](capturas/proporciones_razas_2027-01-01/comparativa_jugadora_base.png)

**`elfo_base`** (esqueleto donante de la familia y NPC de Bosque 01). 3,64 cabezas (−18 %) y brazo un 34 % más largo. Piernas y
hombros coinciden con los de Mid. Es la referencia que citan los prompts de Pedro Chosco y del mouro espectral: mientras no cambie,
lo que se genere a partir de él volverá a salir chibi.

![elfo_base](capturas/proporciones_razas_2027-01-01/comparativa_elfo_base.png)

**`moura_viajera`**. La más cercana al canon en cabeza (3,77, −15 %) y, con Pedro Chosco, la única con el brazo dentro de tolerancia. Hombros un 27 %
más estrechos (0,13 frente a 0,18).

![moura_viajera](capturas/proporciones_razas_2027-01-01/comparativa_moura_viajera.png)

**`pedro_chosco`**. 3,51 cabezas (−21 %), piernas un 26 % más cortas, tronco un 45 % más largo y hombros un 38 % más anchos. La
cadera es la del rig de Meshy, que bajo el hábito queda baja, y la barbilla va bajo la barba; la cabeza y la anchura de hombros sí
se ven.

![pedro_chosco](capturas/proporciones_razas_2027-01-01/comparativa_pedro_chosco.png)

**`fantasma_elfo_rig`** (mouro espectral). 3,53 cabezas (−20 %) y brazos el doble de largos que los de Mid (0,36 frente a 0,18).
Lleva el esqueleto de `elfo_base` con los brazos estirados un 47 %.

![fantasma_elfo_rig](capturas/proporciones_razas_2027-01-01/comparativa_fantasma_elfo_rig.png)

**`alchemist_elf`**. 3,48 cabezas (−22 %) y brazo un 21 % más largo.

![alchemist_elf](capturas/proporciones_razas_2027-01-01/comparativa_alchemist_elf.png)

**`woodland_wanderer_suave`** (elfa jugadora anterior). 3,38 cabezas (−24 %, estimada bajo la capucha) y piernas un 16 % más cortas.

![woodland_wanderer_suave](capturas/proporciones_razas_2027-01-01/comparativa_woodland_wanderer_suave.png)

**`chibi_elf`** (la elfa antigua). La más lejana: 3,28 cabezas (−26 %), piernas un 33 % más cortas y tronco un 70 % más largo,
porque su rig tiene la cadera a la altura del bajo del vestido.

![chibi_elf](capturas/proporciones_razas_2027-01-01/comparativa_chibi_elf.png)

### Cómo llevarlos al canon

- **Rehacer el modelo con Mid como referencia.** Es lo único que arregla cabeza, brazo y grosor a la vez. La imagen de referencia
  de los prompts de mouros tiene que pasar a ser una captura de `jugadora_intermedia`; hoy citan `elfo_base` o `jugadora_base`.
- **Encoger la cabeza en el juego** (`Pj3D.PROPORCIONES`, como ya se hace con `jugadora_base` a 0,80). La columna «Cabeza ×» da el
  valor de partida. Es aproximada: supone que la cabeza encoge hacia la barbilla, y al reescalar el personaje a su altura el cuerpo
  crece. Hay que volver a medir después. No arregla el brazo ni las manos, y el pelo y las orejas encogen con la cabeza.
- **Orden sugerido**, por lo que se ve junto a Mid: `elfo_base` (además es la referencia de los demás), el mouro espectral, Pedro
  Chosco y la Moura. `jugadora_base`, `chibi_elf`, `woodland_wanderer_suave` y `alchemist_elf` solo si van a seguir en el juego.

---

## 5. Estatura en el juego

![Estaturas](capturas/proporciones_razas_2027-01-01/estaturas_juego.png)

La altura que se le pide al juego incluye el gorro, así que un gorro alto encoge al personaje. Sin gorro:

| Figura | Modelo | Alto pedido | Sin gorro | De dónde sale |
|---|---|---|---|---|
| Mid | `jugadora_intermedia` | 1,00 | 1,00 | `ALTO_PJ` |
| Elfo base | `elfo_base` | 1,00 | 1,00 | `ALTO_PJ` |
| Mouro espectral | `fantasma_elfo_rig` | 0,90 | 0,90 | `MouroEspectro3D.ALTO` |
| Goblin guerrero (Fraga) | `goblin_warrior_chibi` | 0,85 | 0,83 | `ALTO_PJ` |
| Vecino (poblado) | `goblin_warrior_chibi` | 0,93 – 1,13 | 0,91 – 1,11 | pallozas; 1,06 por defecto |
| Guardia (poblado) | `goblin_warrior_chibi` | 1,16 | 1,14 | `monte_sumicio_visita.gd` |
| Peque (poblado) | `goblin_warrior_chibi` | 0,67 – 0,71 | 0,66 – 0,70 | pallozas |
| Aprendiz (torre) | `goblin_archer_chibi` | 0,91 – 1,04 | 0,87 – 1,00 | torre |
| Gorro verde (gremio) | `goblin_base` | 0,95 – 1,10 | 0,83 – 0,96 | `Gremio.tscn` |
| Escriba Mira | `mira_sumicio` | 1,16 | 1,06 | `Torre_1_Estudio.tscn` |
| Panadera Iria | `iria_sumicio` | 1,06 | 1,06 | valor por defecto |
| Marimanta | `marimanta` | 1,05 | 1,00 | `monte_sumicio_visita.gd` |

- **El mismo goblin mide 0,83 en la Fraga y 1,04 en el poblado** (con la estatura por defecto), un 25 % más. En el poblado los
  sumicios son tan altos como Mid, y el guardia y Mira son más altos que ella.
- **Los peques son el adulto encogido**: mismas 2,65 cabezas, a 0,68 u. No tienen proporción de niño.
- **Los gorros descuadran la fila**: Mira y el guardia se piden a 1,16, pero ella queda 0,08 u más baja porque su gorro cuenta.

---

## 6. Decisiones

**Tomada (1/1/2027):** el canon de los mouros es `jugadora_intermedia`.

**Abiertas:**

1. **Canon de los sumicios.** Con el vecino como canon (lo tomado aquí), lo que hay que rehacer o corregir es el goblin de combate
   (cabeza) y el `goblin_base` (hombros y orejas). Con el de combate como canon, serían los diez del poblado.
2. **Varón y anciano mouros.** Hoy se comparan con Mid porque no hay otra figura. Cuando exista un varón con su proporción
   (lo natural es el `elfo_base` rehecho), pasa a ser la figura base de su tipo en `ROSTER`.
3. **Estatura.** Fijar una altura de raza sin gorro (y si el goblin del bosque y el vecino deben medir lo mismo), y pedirla así en
   `sumiciu_3d.gd` y `ALTO_PJ`.

## 7. Límites de la medida

- Barbilla y coronilla se leen a ojo con una regla de 0,01 del alto: el error es de unas ±0,1 cabezas, y de ±0,2 en los modelos ≈.
- La cadera es la articulación del rig. En los modelos de ropa larga (Pedro Chosco, `chibi_elf`, Marimanta, Doña Comba, la Moura)
  no se ve dónde está la de verdad.
- «Orejas» es la envergadura de todo lo que cuelga del hueso de la cabeza; si el pelo o el ala del gorro sobresalen más que las
  orejas, se mide eso. En los sumicios las orejas siempre sobresalen.
- Se mide el reposo del GLB, no las animaciones ni la ropa por piezas de la jugadora.
- No es comparable con `herramientas/medidas_cabezas.gd`: aquel cuenta gorro, pelo y barba como cabeza (Marimanta le sale a 1,48).
- Fuera del estudio: la Santa Compaña, la librera, el gran maestre, el guardabosques humano y el Inquisidor (no son de estas razas),
  y los aprendices Artai, Breixo, Catuxa y Tegra, que aún no tienen modelo.

## 8. Repetirlo

```
python tools/medir_proporciones_razas.py                 # tabla y veredictos por pantalla
cd tools/laminas_proporciones_razas
npm install three playwright                             # una vez
python generar.py                                        # láminas, comparativas y medidas.json
```

La lista de modelos, su raza, tipo y figura base, y la barbilla y coronilla de cada uno están en `ROSTER`, al principio de
`tools/medir_proporciones_razas.py`. Las tolerancias, en `TOLERANCIA`. Al añadir un modelo hay que leerle barbilla y coronilla.
