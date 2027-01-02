# Vecinos por piezas (1 de enero de 2027)

Pablo: *«quiero hacer un sistema modular, por tanto creemos un sistema que nos permita crear varios personajes juntando las piezas»*.

Un vecino no es un modelo: es una **ficha**, una lista de piezas elegidas. Con pocas piezas salen muchos vecinos, y una pieza nueva les
sirve a todos los oficios que la admitan.

![reparto](capturas/vecinos/reparto.png)

Cada fila es un oficio con las semillas 1 a 8, sin elegir: gente del campo, hilanderas, caldereros, estudiantes del templo y gente de
paso. La última fila son los dos vecinos con nombre. Qué lleva cada uno: `docs/capturas/vecinos/fichas.txt`.

![juego](capturas/vecinos/juego.png)

Los mismos 42, al tamaño del juego (100 px) y ampliados ×3.

**Todo esto está hecho con las ocho prendas que ya tenía la jugadora**, teñidas. No hay arte nuevo. Por eso los caldereros de la tercera
fila son iguales entre sí: les faltan sus dos piezas (ver «Lo que falta»).

## Las cuatro cosas que hay

| | Qué es | Ejemplo |
|---|---|---|
| **Pieza** | Una prenda, con su **ranura** y sus **telas** (lo que se puede teñir) | `tunica_corta`: ranura torso, una tela |
| **Color** | Un tinte con nombre | `granate`, `pardo`, `azul`… (9) |
| **Oficio** | Una receta: qué piezas puede llevar en cada ranura y en qué colores, con pesos | `hilandera`: túnicas granate y moradas, a veces capelina |
| **Vecino** | Alguien con nombre: un oficio, una semilla y lo que se quiera fijar a mano | `hilandera_del_castano`: cana, de granate, sin abrigo |

Todo está en **`nucleo/datos/vecinos.json`**. En el código (`jugador/vecinos.gd`) no hay nombres de prendas ni de oficios.

**Ranuras**, de dentro afuera, una pieza en cada una: `base` (lo que tapa el cuerpo), `falda` (va sobre el pantalón), `torso`, `abrigo`
y `tocado`. Una pieza puede tapar
otra ranura: las capas con capucha tapan el tocado, y quien lleva una no lleva sombrero.

Cuerpo, estatura, proporciones, pelo y piel **no son piezas**: los pone `Complexion` con la misma semilla
(`docs/CUERPOS_HABITANTES_2027-01-01.md`).

## Cómo se usa

```gdscript
var ficha: Dictionary = Vecinos.ficha("hilandera", 7)     # la hilandera nº 7: siempre la misma
var pj: Pj3D = Vecinos.montar(ficha)                       # el personaje, vestido y teñido
add_child(pj)

var vieja: Pj3D = Vecinos.montar(Vecinos.ficha_de("hilandera_del_castano"))   # una con nombre
print(Vecinos.texto(ficha))   # hilandera 7 · mujer · base: conjunto (pardo, gris) · torso: tunica_campana (morado) · pelo negro, piel morena
```

Un vecino se guarda como **un oficio y un número**. La misma semilla da siempre la misma persona.

## Cómo se añade algo

**Un color:** una línea en `"colores"`: `"nombre": [tono, saturación, valor]`. El tono va de 0 a 1 (0 rojo, 0,33 verde, 0,6 azul); los
otros dos multiplican.

**Una pieza:**
1. El modelo, como cualquier prenda de la jugadora: su `.glb` encajado y su línea en `arte/modelos/ropa.json`.
2. En `"piezas"`: `ranura`, `prenda` (el id de `ropa.json`), `tapa` si tapa otra ranura, y sus `telas`.
3. Una **tela** es la ventana de color que se tiñe: `tono` y `ancho` (de qué color es la tela en la textura) y `valor` (entre qué claro
   y qué oscuro). Lo que cae fuera (ribetes, cuero, bordados) no se tiñe. Con `luz` se aclara una tela muy oscura al teñirla.

**Una pieza con un modelo para cada cuerpo:** una prenda está encajada a un cuerpo, así que la misma pieza puede ser un `.glb` para
ella y otro para él. Entonces `prenda` es una tabla: `"prenda": {"mujer": "chaleco_rojo_int", "varon": "chaleco_rojo_var"}`. A quien no
tiene la suya, esa pieza no le sale. Las recetas de los oficios no cambian.

**Un oficio:** una entrada en `"oficios"` con `cuerpos`, `piezas` por ranura y `colores` por `pieza.tela`. Los números son pesos: `3`
sale el triple que `1`. La pieza `""` es «nada en esa ranura». Una tela sin colores en la receta va en su color de origen.

**Un vecino con nombre:** una entrada en `"vecinos"` con `oficio` y `semilla`. Lo que se escriba en `piezas`, `colores`, `pelo` o `piel`
manda sobre el sorteo; lo demás sale de la semilla.

Después de tocar el json: `godot --headless --path . --script res://herramientas/prueba_vecinos.gd`. Un nombre mal escrito no da error
al jugar, solo un vecino al que le falta una prenda; la prueba lo dice.

## Las piezas pendientes: el json es también la lista de arte

Una pieza con `"pendiente": true` está pedida pero aún no tiene modelo. Las recetas ya la nombran y el sorteo la salta. El día que llega
el modelo se le quita la marca y **empieza a salir sola** en todos los oficios que la tenían en su receta.

| Oficio | Atuendos distintos hoy | Le falta |
|---|---|---|
| Gente del campo | 4 104 | nada |
| Hilandera | 6 900 | nada |
| Calderero | 12 | `chaleco_bordado`, `turbante` |
| Estudiante del templo | 48 | nada |
| Gente de paso | 384 | nada |

(«Atuendos» son piezas × colores, sin contar el cuerpo, el pelo ni la piel.)

**1/1/2027, tarde:** llegaron seis de las ocho (falda larga, corpiño, mandil, mantón, pañuelo y sombrero de paja), generadas en Meshy por su API
desde la lámina de Pablo, encajadas a `jugadora_intermedia` e instaladas. La gente del campo pasó de 252 atuendos a 4 104 y las hilanderas de 144 a
6 900. Quedan el chaleco bordado y el turbante del calderero, que no estaban en la lámina. Cómo se hizo: `docs/GUIA_SKILL_PERSONAJES_MODULARES.md`.

El pedido de las ocho piezas, prenda a prenda: **`arte/meshy/PROMPTS_ROPA_OFICIOS.md`**. Las reglas que hacen que una pieza sea
combinable: `arte/meshy/PROMPTS_KIT_VECINOS.md`.

## Cómo está hecho

| Archivo | Qué es |
|---|---|
| `nucleo/datos/vecinos.json` | Ranuras, colores, piezas, oficios y vecinos. |
| `jugador/vecinos.gd` (`Vecinos`) | Sortea la ficha, monta el personaje, lista lo pendiente y comprueba el json. |
| `jugador/pj_3d.gd` | `tenir_prenda(prenda, telas)`. |
| `presentacion/material_personaje_3d.gd` | El shader de juguete aprende a teñir una tela. Apagado por defecto. |
| `herramientas/prueba_vecinos.gd` | 36 comprobaciones sin ventana. |
| `herramientas/captura_vecinos.gd` | Las dos láminas de arriba y `fichas.txt` (necesita ventana). |

Decisiones y su porqué:

- **El color se tiñe, no se repinta.** Una túnica en cinco colores con cinco texturas son cinco archivos que mantener. Se tiñe en el
  shader. Girar el tono de toda la prenda cambiaría también los ribetes dorados y el cuero, así que se tiñe una **ventana**: los puntos
  de la textura cuyo tono y valor son los de la tela. Medido en cada prenda: la capelina oliva es tono 0,21–0,29 y valor menor de 0,06;
  su ribete dorado, tono 0,04–0,12 y valor mayor de 0,35.
- **Dos telas por prenda.** El conjunto lleva camisa y pantalón en la misma textura, y se tiñen por separado.
- **Cada ranura gasta su tirada aunque no lleve nada.** Así añadir una pieza a una ranura no cambia lo que les sale a los vecinos que
  ya existen en las demás. Y el orden en que están escritas las opciones en el json no cambia el resultado.
- **Las ranuras son de los vecinos, no de la jugadora.** Las prendas son las mismas, pero la ranura de una prenda de la jugadora sale de
  `objetos.tsv` (lo que ocupa en su equipo y el efecto que da). Un vecino no tiene equipo.

## El varón (1/1/2027, tarde)

Ya no es el cuerpo de ella deformado. Es un cuerpo de Meshy hecho desde la lámina de Pablo (frente, perfil y espalda), riggeado con los mismos 65
huesos (`tools/autorig_habitante_varon.py`) y cargado como **malla propia** (`Pj3D.MALLA_DE`): toma de `jugadora_intermedia` todas las tablas de
animación y postura, y pone su malla, sus clips traducidos a sus medidas y su ropa. Anda, corre y gesticula con los clips de ella.

Su ropa no se encajó a mano: `herramientas/rig/pasar_armario.sh` pasa cada prenda de ella a su cuerpo (`<pieza>_var`) y la deja a la misma
distancia de su piel. Tiene diez: conjunto, chaleco, túnica de campana, túnica corta, capelina, capucha, las dos capas, mandil y sombrero de paja.
En `vecinos.json` cada pieza dice qué prenda es para cada cuerpo; la túnica corta, la falda, el corpiño, el mantón y el pañuelo son solo de ella.
El sorteo ya elige varones (`CUERPOS_EN_ESPERA` está vacío).

**Defectos que se ven y no se han arreglado:** el mandil de él deja asomar un trozo de pantalón en una esquina del bajo; el cuello de la camisa
le sube un poco hacia la barbilla; en el chaleco asoma algo de camisa en el hombro. Son de la pasada automática, no del cuerpo.

## Kits por oficio (1/1/2027, noche): el cantero

El cantero no lleva el conjunto base ni ninguna prenda heredada de la jugadora: trae su bombacho, sus botas, su túnica, sus brazales y su cinturón
con correa y martillo, en ranuras propias (`piernas`, `pies`, `brazos`, `cinto`, añadidas al final de la lista). Salieron los seis de una sola lámina
y una sola generación de Meshy. Solo hay versión de varón. La túnica y el bombacho se tiñen (la tela, no el bordado); el cuero no.
Cómo se hace un kit así: `docs/GUIA_SKILL_PERSONAJES_MODULARES.md`, encargo E. Lámina: `docs/capturas/vecinos/cantero.png`.

## Cabezas de recambio (1/1/2027, noche)

Además del color de pelo y de piel, un vecino puede llevar otra cabeza: `cabezas` en `vecinos.json`, id -> {nombre, cuerpo, prenda, peso}.
`cabeza_base` es el peso de quedarse con la del cuerpo. Se sortea aparte de la ropa (`Vecinos._sortear_cabeza`, con su propio dado) y queda
en la ficha como `cabeza`; un vecino con nombre la fija con `"cabeza": "<id>"` (o `""`). Quien lleva sombrero o capucha se queda con la del
cuerpo. Hay doce, las de la lámina de Pablo (`cabeza_01` a `cabeza_12`), solo para el varón: ocho castañas, que cambian de color de pelo
con el vecino, y cuatro canas, que no. Todas pesan lo mismo que la del cuerpo, así que a uno de cada trece le queda la suya.
Cómo se hacen: `docs/GUIA_SKILL_PERSONAJES_MODULARES.md`, encargo F. Lámina: `docs/capturas/vecinos/cabezas.png` (las doce en el juego,
de frente y de tres cuartos, en su color de partida).

## El cuerpo grueso (1/1/2027, noche)

Las cabezas 02, 05, 07 y 10 (las caras gruesas) llevan `"personaje": "habitante_grueso"`: el vecino al que le tocan se monta con el
cuerpo grueso, que es el del varón engordado al cargar (`jugador/silueta.gd`, silueta «grueso»), con su misma ropa. En la ficha sigue siendo
`varon`; `Vecinos.texto` lo marca como `varon (grueso)`. Lámina: `docs/capturas/vecinos/grueso.png` (varón y grueso sin ropa; cantero
flaco y grueso; calderero y hombre de mandil gruesos; de pie y andando). Cómo está hecho: guía, encargo G.

## Las cabezas de las vecinas (1/1/2027, noche)

`cabeza_m01` a `cabeza_m12` (`"cuerpo": "mujer"`, prendas `cabeza_NN_int`): las doce de la lámina de Pablo, generadas por la API de Meshy
(`meshy-t3`) e instaladas sobre el cuerpo de ella. La vecina carga con la cabeza en una superficie aparte (`jugador/cabeza_aparte.gd`);
la jugadora, que lleva el mismo .glb, no. Lámina: `docs/capturas/vecinos/cabezas_mujer.png`. Guía, encargo H.

## Las siluetas de ella y los tonos de piel (1/1/2027, noche)

Cinco cuerpos más sacados del de la vecina, deformando al cargar (`jugador/silueta.gd`, números en `nucleo/datos/siluetas.json`):
voluptuosa, rellena, gruesa, robusta y delgada. Llevan todo el armario de ella, y el que venga. En `vecinos.json`, `siluetas` reparte
cuatro de ellas por sorteo (con su propio dado: la ropa, los colores y la cabeza de nadie cambian); la gruesa le toca a quien lleva
una cara gruesa (`cabeza_m02`, `m07`, `m10`). Una vecina con nombre puede fijar `"silueta": "habitante_mujer_robusta"`.
`Vecinos.texto` lo marca como `mujer (voluptuosa)`. Lámina: `docs/capturas/vecinos/siluetas.png`.

La piel pasa de cinco a diez tonos (`Complexion.PIELES`), seis medidos en las láminas de caras y tres más oscuros que ellas.
Lámina: `docs/capturas/vecinos/pieles.png`. Guía, encargo I.

## Qué se ha comprobado y qué no

- (1/1/2027, tarde: `prueba_vecinos` 37 de 37 y `prueba_habitantes` 41 de 41, ya con el varón de malla propia y las seis prendas nuevas.)
- `prueba_vecinos`: 36 de 36. Entre ellas: en 300 vecinos por oficio nadie lleva una pieza o un color que su receta no admita, ni una
  pieza sin modelo, ni un tocado bajo una capucha; la misma semilla da la misma ficha; el personaje montado lleva las prendas de su
  ficha y solo esas, teñidas las que tocan; la jugadora no lleva tinte; un nombre mal escrito en el json se detecta; con una prenda por cuerpo,
  cada uno lleva la suya (probado prestando prendas en memoria: aún no hay ropa encajada al varón).
- **La jugadora se ve igual que antes**: con la pose fija, su lámina es idéntica píxel a píxel con el shader de antes y con el nuevo.
- **Las combinaciones de torso y abrigo** se miraron una a una (4 × 6, de frente y de espalda, andando). Se quedó fuera la caperuza de
  prueba (`capucha_int`), que no encaja con nada.
- Pruebas de antes, vueltas a pasar sin fallos: `prueba_habitantes`, `vestuario`, `jugadora_base`, `marimanta`, `mixamo_clips`,
  `rigging_postura` y `arquero_equipo`.

**Sin hacer:**

- **No hay ningún vecino colocado en un nivel**, ni manera de colocarlo desde el editor de mapas. Esto es la fábrica, no el pueblo.
- **No hay cabezas como pieza.** Todos llevan la cabeza y la melena de la jugadora. Es lo que más limita hoy: a 100 px la cabeza es un
  tercio del personaje. Espera a la base de varón, que dirá cómo se cose una cabeza al cuerpo.
- ~~Solo salen mujeres.~~ Hecho el 1/1/2027: ver «El varón».
- **Todos los varones tienen la misma cara y el mismo corte de pelo** (cambian el color del pelo, la piel y las medidas). Como en ellas.
- **No hay herramientas en la mano** (martillo, huso, cesta). `Equipo3D` sabe colgar piezas de un hueso, pero cada una lleva su ajuste
  a mano; no está metido en las fichas.
- **No se ha visto en movimiento ni dentro del juego**: solo en láminas quietas.
- **No se ha medido qué cuesta tener cuarenta en pantalla.** Cada vecino son unos 30 materiales propios (17 del cuerpo, 12 del conjunto y los de cada prenda).
