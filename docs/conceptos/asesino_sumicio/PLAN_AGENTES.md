# Asesino de Monte Sumicio: cadena de agentes y contrato

Lámina: `docs/conceptos/asesino_sumicio/lamina.webp`. Recortes ampliados: `output/asesino/ref/*_x3.png`
(se rehacen con `herramientas/blender/asesino/recortes.py`).

## 1. La cadena

| # | Agente | Entrega | Necesita |
|---|--------|---------|----------|
| 1 | **Taller** (Sonnet) | `taller.py`: esculpir por distancias, tubos, mechones, materiales, cámaras y comparador | recortes |
| 2 | **Dagas** | `dagas.py`: daga curva y daga recta | 1 |
| 3 | **Cabeza** | `cabeza.py`: cráneo, cara, orejas, ojos, dientes, cejas, perilla, cuello | 1 |
| 4 | **Torso y brazos** | `torso.py`: camisa, capa, faja, brazales, manos | 1 |
| 5 | **Cadera y piernas** | `piernas.py`: pantalón, faldón, cinturones, fundas, vendas, zapatos | 1 |
| 6 | **Gorro y pelo** | `gorro.py` | 3 |
| 7 | **Dirección** (sesión principal) | `montar.py`: junta todo, compara con la lámina, manda correcciones | 2-6 |
| 8 | **Crítico sin contexto** | lista de diferencias, de más a menos grave; vuelve a 2-6 hasta que no haya graves | 7 |
| 9 | **Horneado** | `hornear.py`: malla de juego, UV y texturas | 8 |
| 10 | **Esqueleto** (Sonnet) | `rig.py`: 65 huesos `mixamorig`, pesos, GLB | 9 |
| 11 | **Godot** (Sonnet) | modelo y dagas puestos, pruebas y capturas | 10 |

2, 3, 4 y 5 no dependen entre sí y van a la vez; el resto, en fila.

## 2. Contrato de medidas

Blender, Z arriba, pies en `z = 0`, el personaje mira a **-Y**, su izquierda es **+X**. Alto total ≈ 0,985.
`K = 0.00125` unidades por píxel de la lámina.

- Frente: `X = (px - 294) * K`, `Z = (860 - py) * K`
- Lado (se le ve el costado izquierdo, cámara en +X): `Y = (px - 712) * K`, `Z = (860 - py) * K`
- Espalda: `X = -(px - 1137) * K`, `Z = (860 - py) * K`

Articulaciones (lado izquierdo, +X; el derecho es el reflejo):

| Punto | X | Y | Z |
|---|---|---|---|
| Cadera (centro) | 0 | 0 | 0,400 |
| Cintura (nudo de la faja) | 0 | -0,075 | 0,500 |
| Base del cuello | 0 | -0,010 | 0,690 |
| Nuca / giro de cabeza | 0 | -0,020 | 0,725 |
| Barbilla | 0 | -0,100 | 0,734 |
| Centro del cráneo | 0 | -0,030 | 0,835 |
| Hombro | 0,094 | 0,000 | 0,656 |
| Codo | 0,148 | 0,005 | 0,544 |
| Muñeca | 0,205 | 0,000 | 0,431 |
| Punta de los dedos | 0,200 | -0,015 | 0,298 |
| Muslo | 0,055 | 0,000 | 0,375 |
| Rodilla | 0,083 | 0,008 | 0,234 |
| Tobillo | 0,122 | 0,016 | 0,075 |
| Punta del zapato | 0,150 | -0,136 | 0,012 |

## 3. Dónde la lámina se contradice, y qué manda

- **Cara.** La de frente está algo girada. Manda el perfil para la nariz, la frente y la barbilla; de frente, simétrica.
- **Punta del gorro.** De frente cae a la derecha del personaje, por detrás cae centrada. Se hace caer hacia atrás como en
  el perfil, y la borla queda desplazada a su derecha (`X ≈ -0,11`), para que se vea también de frente.
- **Capa.** Corta por delante y en pico por detrás (pico en `Z ≈ 0,45`, según la espalda).
- **Dagas de la cadera.** En el juego las lleva en las manos: los mangos de las fundas son un objeto aparte
  (`Mangos_funda`) que se puede esconder. Las fundas se quedan.

## 4. Reglas de las piezas

- Cada agente toca solo su archivo y guarda `output/asesino/partes/<parte>.blend`. No se toca `taller.py` ni otra parte.
- Escultura de alta resolución: el detalle va en la malla o en el relieve del material, porque luego se hornea.
  Triángulos libres (hasta ~1,5 millones por parte).
- Estilo: cuento ilustrado, como la lámina. Formas grandes y claras, detalle grueso que se lea a tamaño de juego.
- Los dedos, separados entre sí y del muslo; brazos separados del torso; piernas separadas.
- Ninguna pieza se estira en un solo eje para que encaje: se vuelve a modelar.
- No se da nada por bueno desde una miniatura: comparar siempre con el recorte ampliado, en las tres vistas y en 3/4.
