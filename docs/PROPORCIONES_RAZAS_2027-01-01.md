# Proporciones de sumicios y mouros (1 de enero de 2027)

Medidos los 26 modelos con esqueleto de las dos razas que hay en `arte/modelos`: 17 sumicios (la familia goblin de Monte Sumicio,
`presentacion/sumiciu_3d.gd`) y 9 mouros (los «elfos» del juego). Cada uno se compara con la figura base de su raza y tipo.

**Resultado: 7 no cumplen, 6 están en el límite y 8 cumplen** (los 5 restantes son las figuras base).

| | No cumplen | En el límite |
|---|---|---|
| **Sumicios** | `goblin_warrior_chibi`, `goblin_base`, `dona_comba` | `goblin_archer_chibi`, `goblin_asesino`, `benvito`, `goblin_chaman_rig`, `marimanta`, `anciano_sumicio` |
| **Mouros** | `jugadora_intermedia`, `fantasma_elfo_rig`, `pedro_chosco`, `chibi_elf` | — |

La causa de fondo es la misma en las dos razas: conviven varios moldes de cuerpo. En los sumicios hay tres (el goblin de combate de
cabeza grande, el vecino del poblado y el goblin esbelto de orejas cortas). En los mouros hay dos: el chibi de unas 3,5 cabezas y la
jugadora nueva de 4,4.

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

Una por raza y tipo. Se ha elegido la más cercana a la mediana de su grupo y, si se podía, sin gorro, para que su medida no sea
estimada. Los ancianos no tienen figura propia: se comparan con el adulto de su género.

| Raza | Tipo | Figura base | Cabezas | Piernas | Tronco | Brazo | Hombros | Orejas |
|---|---|---|---|---|---|---|---|---|
| Sumicio | varón | `grubwick_sumicio` (tejedor) | 3,28 | 0,42 | 0,21 | 0,23 | 0,25 | 0,69 |
| Sumicio | mujer | `iria_sumicio` (panadera) | 3,23 | 0,40 | 0,22 | 0,23 | 0,21 | 0,64 |
| Sumicio | aprendiz | `mosscap_sumicio` ≈ | 3,27 | 0,38 | 0,23 | 0,24 | 0,23 | 0,62 |
| Mouro | varón | `elfo_base` | 3,64 | 0,49 | 0,20 | 0,24 | 0,18 | 0,35 |
| Mouro | mujer | `jugadora_base` | 3,64 | 0,47 | 0,18 | 0,23 | 0,15 | 0,34 |

Leídas juntas, las dos razas se distinguen bien: el sumicio tiene la cabeza algo mayor (3,3 cabezas frente a 3,6), las piernas más
cortas (0,40 frente a 0,48), los hombros más anchos y las orejas casi el doble de largas (0,65 frente a 0,35 del alto).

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

| Modelo | Tipo | Cabezas | Piernas | Tronco | Brazo | Hombros | Orejas | Veredicto |
|---|---|---|---|---|---|---|---|---|
| `elfo_base` | varón | 3,64 | 0,49 | 0,20 | 0,24 | 0,18 | 0,35 | **base** |
| `fantasma_elfo_rig` | varón | 3,53 (−3) | 0,49 (0) | 0,20 (0) | **0,36 (+47)** | 0,19 (+3) | 0,39 (+11) | **no cumple** |
| `pedro_chosco` ≈ | anciano | 3,51 (−4) | **0,38 (−24)** | **0,25 (+25)** | *0,20 (−17)* | **0,25 (+39)** | 0,37 (+5) | **no cumple** |
| `alchemist_elf` | varón | 3,48 (−4) | 0,46 (−7) | 0,20 (−3) | 0,22 (−10) | 0,18 (+1) | 0,39 (+10) | cumple |
| `jugadora_base` | mujer | 3,64 | 0,47 | 0,18 | 0,23 | 0,15 | 0,34 | **base** |
| `jugadora_intermedia` | mujer | **4,44 (+22)** | 0,51 (+9) | 0,18 (−5) | **0,18 (−21)** | *0,18 (+21)* | *0,25 (−25)* | **no cumple** |
| `chibi_elf` | mujer | 3,28 (−10) | **0,34 (−27)** | **0,30 (+62)** | 0,21 (−7) | 0,14 (−3) | 0,42 (+24) | **no cumple** |
| `moura_viajera` | mujer | 3,77 (+4) | 0,49 (+3) | 0,18 (−2) | 0,20 (−13) | 0,13 (−11) | 0,31 (−9) | cumple |
| `woodland_wanderer_suave` ≈ | mujer | 3,38 (−7) | 0,43 (−9) | 0,20 (+10) | 0,21 (−9) | 0,15 (+1) | — | cumple |

Las orejas de `woodland_wanderer_suave` van dentro de la capucha y no se miden.

### No cumplen

**`jugadora_intermedia`** (Mid, la jugadora desde el 3/12). 4,44 cabezas frente a 3,64: la cabeza es un 18 % más pequeña respecto al
cuerpo. Es la proporción que se buscó a propósito (`PROMPTS_JUGADORA_INTERMEDIA.md`, «unas 4,5 cabezas»), pero es el único mouro
que la tiene: los otros ocho están entre 3,3 y 3,8. Además el brazo es un 21 % más corto (0,18 del alto; es el más corto de las dos
razas y en reposo la muñeca le queda por encima de la cadera), los hombros un 21 % más anchos y las orejas un 25 % más cortas.

![jugadora_intermedia](capturas/proporciones_razas_2027-01-01/comparativa_jugadora_intermedia.png)

**`fantasma_elfo_rig`** (mouro espectral). Brazos un 47 % más largos que los de `elfo_base` (0,36 frente a 0,24). El resto es
suyo porque lleva su mismo esqueleto: piernas y tronco coinciden exactamente. Si los brazos largos son parte del
espectro, es el único rasgo que lo separa de «un mouro, pero difunto».

![fantasma_elfo_rig](capturas/proporciones_razas_2027-01-01/comparativa_fantasma_elfo_rig.png)

**`pedro_chosco`**. Piernas un 24 % más cortas, tronco un 25 % más largo y hombros un 39 % más anchos; el brazo, un 17 % más corto.
La cabeza sí es la de la raza (3,51). Dos avisos: la cadera es la del rig de Meshy, que bajo el hábito queda baja, y la barbilla va
bajo la barba. Aun descontando eso, la anchura de hombros es real y se ve.

![pedro_chosco](capturas/proporciones_razas_2027-01-01/comparativa_pedro_chosco.png)

**`chibi_elf`** (la elfa antigua). Piernas un 27 % más cortas y tronco un 62 % más largo: su rig tiene la cadera a la altura del bajo
del vestido. La cabeza está en el borde (3,28, −10 %). Ya no es la jugadora; solo importa si se vuelve a usar.

![chibi_elf](capturas/proporciones_razas_2027-01-01/comparativa_chibi_elf.png)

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

## 6. Decisiones que esto deja abiertas

1. **Canon de los sumicios.** Con el vecino como canon (lo tomado aquí), lo que hay que rehacer o corregir es el goblin de combate
   (cabeza) y el `goblin_base` (hombros y orejas). Con el de combate como canon, serían los diez del poblado.
2. **Canon de los mouros.** Hoy la jugadora es la excepción. Si la proporción intermedia pasa a ser la de la raza, los otros ocho
   quedan fuera: miden entre un 15 % y un 26 % menos de cabezas de alto.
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
