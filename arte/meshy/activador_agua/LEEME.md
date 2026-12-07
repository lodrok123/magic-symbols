# Activador de agua y conexiones (Meshy, 7/12/2026)

Pablo los generó en Meshy con los prompts de `../PROMPTS_ACTIVADOR_AGUA.md` y `../PROMPTS_CONEXIONES.md` y pidió: «mídelos para que el
agua se comporte de forma realista». `originales/` guarda lo que salió de Meshy (FBX con su color y su normal), sin tocar. Pesa unos 75 MB y
**no va en git**. Se rehace desde los cinco zip de Meshy del 7/12 (`Ancient_Stone_Aqueduct_Pieces`, `Ancient_Stone_Mechanisms`,
`Ancient_Workshop_Mechanisms`, `Weathered_Pulley_Wheel` con textura): cada FBX como `acueducto|mecanismos|taller|polea.fbx`, su PNG de
color como `<nombre>_color.png` y el normal como `<nombre>_normal.png`.

| Pieza (`piezas/`) | De | Qué se cambió | En el juego |
|---|---|---|---|
| `embudo` | `taller` | Nada. | Pulsador `modo=agua` (todos los biomas). Gira y se corre de lado para que la boca del caño quede en la línea del surco. |
| `columna` (+ nodo `engranaje`) | `taller` | El engranaje va aparte, con el origen en su eje (X), para que gire. | Columna junto a la reja (la del agua de un embudo). |
| `flotador` | `taller` | Nada. | Dentro de la columna. |
| `surco_recto` | `acueducto` | Venía girado 47° en planta: enderezado a lo largo de X. | Tramos del surco. |
| `surco_codo` | `acueducto` | El brazo largo venía torcido 7,7°: enderezado desde la curva. | Giros del surco, cuando caben sus brazos. |
| `surco_t`, `surco_puente` | `acueducto`, `mecanismos` | Nada. | Aún no los usa nada (no hay surcos que se bifurquen o se crucen). |
| `cerrojo` (+ nodo `pestillo`) | `mecanismos` | El pestillo va aparte, para deslizarlo. | Cerrojo de cada condición en el marco de la reja. Del lado izquierdo se refleja (el modelo no es simétrico). |
| `cuenco_fuego` | `mecanismos` | Nada. | Boca del cerrojo de FUEGO: aceite dentro, que arde cuando llega el fuego. |
| `polea` (+ nodo `rueda`) | `polea` | La rueda va aparte, con el origen en su eje (X). | Boca del cerrojo de CADENA: la rueda gira lo que corre la cadena. |

## Medidas (`piezas/medidas.json`)

`scripts/preparar.py` mide cada malla con rayos (unidades del GLB, ejes de Godot) y el juego dibuja el agua con esas medidas
(`objetos/acueducto_meshy.gd`):

- **Embudo y cuenco**: por cada ángulo (cada 10°), el perfil del fondo desde el centro hasta la cresta del borde. La boca del embudo está
  inclinada hacia la cámara: el borde va de 0,288 a 0,326, así que rebosa por delante. El agua es una lámina horizontal que en cada ángulo
  llega hasta donde el fondo alcanza su nivel: sigue la pared. Se llena en 0,12 s y se vacía por el fondo en 0,9 s, lento al principio
  (arriba la boca es ancha) y rápido al final. El aceite del cuenco queda a 3/4 del pico (por donde rebosaría).
- **Caño**: la boca de salida (abajo, en +X). El surco empieza ahí.
- **Surco**: fondo, borde y ancho interior de cada pieza. Las piezas se hunden hasta que el fondo del canal queda a ras del suelo (no se
  deforman). El agua corre a un 45 % de su hondo, con el ancho del canal. El codo se escala para que su canal mida lo mismo que el del
  recto.
- **Columna**: la ranura (x −0,024 a 0,023; alto 0,05 a 0,34), la cara de delante, el fondo del pozo y la entrada de abajo (allí acaba el
  surco, entrando de frente). El agua sube desde el suelo del pozo, detrás de la ranura. El flotador flota con un calado del 40 % de su
  alto, descansa en el fondo sin agua y no sube tanto que la cremallera salga por la tapa. El engranaje gira lo que sube la cremallera
  dividido por su radio (piñón y cremallera).
- **Cerrojo**: el recorrido del pestillo (hasta quedar dentro de la placa) y el punto de abajo, donde cuelga la boca de su elemento.

**El agua es la aprobada** (Pablo, 7/12): `AcueductoMeshy.material_agua()` es `RecursosElementales.liquido()`, el líquido oficial de
los recipientes del juego (paleta del agua del mundo, cáusticas que se mueven, Fresnel, espuma de contacto), con el contacto afinado a
lo poco hondo de cada pieza (`somera` en el surco). Con F8 (Norn), el líquido de Norn. El surco lleva una sola lámina: una caja fina
ponía dos capas y el agua salía blanca.

Escala en el juego: boca del embudo 0,95 u de diámetro; columna 2,2 u de alto; surco 0,3 u de ancho; cerrojo 0,55 u de alto; cuenco
0,4 u; polea 0,36 u. Sin estos GLB (o con `AcueductoMeshy.usar = false`), vuelven las piezas simples.

## Repetirlo

Blender 5.2, sin interfaz:

    blender --background --factory-startup --python scripts/preparar.py -- [<carpeta de renders>]

`scripts/listar_islas.py` lista las islas de cada pieza (para saber qué va aparte).
