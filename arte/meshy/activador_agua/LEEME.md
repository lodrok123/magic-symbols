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
| `surco_t`, `surco_puente` | `acueducto`, `mecanismos` | Nada. | T: un activador que abre dos cosas. Puente: dos conexiones que se cruzan (7/12). |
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

## Bosque y cueva (7/12/2026)

Pablo: «haz las versiones de bosque y cueva». No salen de Meshy: `scripts/piezas_bioma.py` las modela en Blender con la MISMA forma útil
que las de ruinas (boca, caño, canal, ranura, entrada) y otros materiales, y las mide con las mismas funciones (`scripts/medir_aa.py`,
que también usa `preparar.py`). Las texturas teñidas van a `originales/bioma/` (fuera de git, se rehacen con el script).

| Pieza | Bosque (también pantano) | Cueva |
|---|---|---|
| `embudo_*` | Cubeta de duelas de madera con aros de cuerda y caño de tronco vaciado. | Cuenco de basalto tallado con caño de piedra. |
| `surco_recto_*`, `surco_codo_*` | Canal de tronco vaciado. | Canal de basalto. |
| `columna_*` (+ `engranaje`) | Columna de madera con ranura. | Columna hexagonal de basalto (girada 30° para que la ranura dé a una cara). |
| `flotador_*` | El de ruinas. | El de ruinas recoloreado (piedra pómez). |

El cerrojo, el cuenco de fuego, la polea, el surco en T y el puente son los de ruinas en todos los biomas. `AcueductoMeshy.bioma` (lo pone
`presentacion/prueba_test2.gd` con el estilo del mapa) elige `<pieza>_bosque` o `<pieza>_cueva` si existe en `medidas.json`; si no, la
de ruinas.

    blender --background --factory-startup --python scripts/piezas_bioma.py -- [<carpeta de renders>]

**Que no dependa de un nivel**: `herramientas/prueba_conexiones_combinaciones.gd` monta 12 plantillas del catálogo (con `v: 2`, que
puede reflejarlas) en ruinas, bosque y cueva y comprueba en cada conexión: surco a escuadra (en llano o en bajada; vertical solo la
subida por el marco), sin pisar paredes, piezas de su bioma, embudo con la boca del caño al principio del surco y mirando por él,
columna con su entrada al final, codos en los giros y rectos sobre el camino; y que al activar la fuente se cumple la condición en 4 s.

    godot --headless --path . --script res://herramientas/prueba_conexiones_combinaciones.gd [-- <plantilla> <bioma>]

## El agua dentro del molde (7/12/2026)

Pablo: «haz pruebas combinando geometrías para testear que el agua se comporta dentro del molde del asset». El agua del surco ya no es
una tira recta del ancho del canal (rozaba las paredes del recto de ruinas, que serpentean ±3 mm, y en los codos curvos asomaba la
esquina). Cada recto y cada codo lleva SU lámina, sacada del fondo real de su canal:

- `scripts/medir_agua.py` (Blender, sobre los GLB de `piezas/`) mide y guarda en `medidas.json`:
  - `rejilla`: el fondo del canal en una rejilla (9 = fuera).
  - `rebose`: el nivel más alto al que el agua no se sale más que por las bocas.
  - `paso_agua`: el nivel al que el agua de una boca llega a la otra. El codo de ruinas tiene un escalón al 30 % del hondo y, por
    debajo, la punta del brazo +X quedaba seca.
  - En los rectos, `agua_z` y `agua_ancho`: el canal útil.
  - En los codos, `entra_x` y `entra_z`: lo que le falta al agua del codo para llegar a la punta de cada brazo.
- `AcueductoMeshy.nivel_agua` pone el agua entre `paso_agua` (+10 % del hondo) y `rebose` (−4 %). `lamina_rejilla` hace la lámina a
  ese nivel (marching squares), recortada a la pieza.
- `tender_surco` mete los rectos 1/4 de canal dentro del brazo del codo, porque las puntas de Meshy son irregulares. A tope quedaban
  2 cm sin piedra. El agua del recto llega justo hasta donde empieza la del codo.
- El agua de cada pieza se ve cuando el agua que corre la alcanza.
- El agua del pozo de la columna queda un 8 % del hondo detrás de la cara: la grieta de la de cueva se abre arriba.

Las pruebas lanzan rayos contra las mallas de verdad (`herramientas/molde_agua.gd`):

- `herramientas/prueba_agua_en_molde.gd`: 48 surcos sueltos × 3 biomas (144 casos).
  - Los surcos: rectos cortos y largos, L, U, S, zigzag, bajadas antes y después de un giro y 30 al azar.
  - Comprueba que bajo el agua hay fondo, que el agua no está dentro de la piedra, que el camino está mojado entero y que no hay dos
    capas.
  - Las juntas de menos de 2 cm (las puntas de Meshy no son cortes limpios) se cuentan aparte, sin fallar.
- `prueba_conexiones_combinaciones.gd` lo pasa además en cada puzle del catálogo, con el agua corriendo:
  - el surco;
  - el embudo, a 4 niveles;
  - la columna, a 3 niveles;
  - y que en reposo no se vea agua.

    blender --background --factory-startup --python scripts/medir_agua.py
    godot --headless --fixed-fps 30 --path . --script res://herramientas/prueba_agua_en_molde.gd [-- <bioma> <caso>]

## Cuerda con poleas (7/12/2026)

Las conexiones de placa y botón («cadena») llevan una cuerda de verdad: `objetos/cuerda_polea_3d.gd`. Sustituye a los eslabones cuando hay piezas Meshy, polea y cerrojo.
- La cuerda va por el fondo del surco y sigue el fondo medido de cada pieza (`rejilla` de `medir_agua.py`), porque el suelo de las piezas no es plano.
- En cada giro del suelo hay una rueda de `polea.glb`, tumbada en la esquina de dentro, con su perno de hierro.
- Al pie del marco va la polea entera, de pie y hundida en el suelo. La cuerda pasa por debajo y sube al cerrojo.
- El último recto se recorta con un plano (`AcueductoMeshy.recortar`) para que no pase de la polea. No se deforma nada.
- Floja, culebrea en el surco y hace barriga en la subida. Al cumplirse la condición, se tensa desde el activador, corre 0.3 hacia él y las ruedas giran lo que corre. Al soltar, la holgura vuelve desde el activador.
- El sombreador hace tres cabos trenzados, con fibra.
- Pruebas:
  - `molde_agua.cuerda` comprueba que la cuerda no flota, no se hunde ni atraviesa la piedra.
  - `prueba_conexiones_combinaciones.gd` lo comprueba en las 12 plantillas × 3 biomas, junto con las ruedas, la holgura y que tensa va recta.
- Capturas: `docs/capturas/cuerda_polea_{ruinas,bosque,cueva}_2026-12-07/`.

    godot --path . --script res://herramientas/captura_cuerda_polea.gd -- res://docs/capturas/<carpeta> <bioma>

## Trasvase, T y puente (7/12/2026)

- Trasvase (Pablo: «es demasiado instantáneo»): el embudo se vacía por el caño en lo que tarda el agua en recorrer el surco. Del caño cae un chorro, el frente de agua avanza dentro de cada pieza (`AcueductoMeshy.lamina_entre`, cortada por la distancia a lo largo del surco) y la columna sube en 1 s cuando llega. Agua a 2 casillas/s (`VEL_AGUA`).
- T: si un activador abre dos cosas, la segunda conexión sigue la de la primera hasta un punto J y sale en perpendicular por `surco_t`. Los rectos de los lados se recortan con planos; el agua se corta recta en los brazos. Con cuerda, la rama sale de una argolla en J.
- Puente: si dos conexiones se cruzan en ángulo recto, la de arriba pasa por `surco_puente` (el agua va por encima y la de abajo pasa por debajo). `cruces_sin_puente` cuenta los cruces sin sitio para el puente; las pruebas piden 0.
- `medir_agua.py` mide también la T (tres bocas) y el puente (`sigue_fondo`); la cuerda los usa con prioridad para no hundirse ni flotar.
- Niveles de revisión: `PtRevisionAgua` (una pila dos rejas, el agua pasa por encima del fuego, la reja que se seca) y `PtRevisionPeso` (cuerda larga, dos placas, una placa dos rejas, cuerdas que se cruzan), con `herramientas/generar_revision_meshy.gd -- --exportar`.
- Capturas: `docs/capturas/revision_{agua,peso}_2026-12-07/hoja.jpg`.

    godot --path . --script res://herramientas/captura_revision_meshy.gd -- <agua|peso> res://docs/capturas/<carpeta> [<bioma>]

## Repetirlo

Blender 5.2, sin interfaz:

    blender --background --factory-startup --python scripts/preparar.py -- [<carpeta de renders>]

`scripts/listar_islas.py` lista las islas de cada pieza (para saber qué va aparte).

## Pasador y clepsidra de la lógica (16/12/2026)

Pablo los generó con los prompts de `../PROMPTS_CONEXIONES.md` §8 (zip «Key_to_Lost_Time»; en `originales/` como `logica.fbx`,
`logica_color.png`, `logica_normal.png`). `scripts/preparar_logica.py` los separa, los mide y AÑADE `pasador` y `clepsidra` a
`piezas/medidas.json` sin tocar lo demás (si se vuelve a ejecutar `preparar.py`, ejecutar esto después):

| Pieza | Qué se cambió | En el juego |
|---|---|---|
| `pasador` | Origen en el centro de su caja; la anilla mira a la cámara. | Memoria: encima del cerrojo, 0,42 u; cae 0,3 u con el «clac». |
| `clepsidra` (+ nodo `vidrio`) | Girada 90° para que la placa del soporte quede detrás; origen en la cara trasera de la placa, a la altura del centro del vidrio. Medidos el vidrio (centro, alto, radio) y el cuello. | Reloj de una entrada que no es agua: 0,6 u, junto al cerrojo. El vidrio es transparente y la arena la dibuja el juego dentro (dos conos del radio del vidrio). |

Sin estos GLB vuelven las piezas simples. Se ven en `tools\probar_logica_demo.cmd` (salas 3 y 4).

    blender --background --factory-startup --python scripts/preparar_logica.py -- [<carpeta de renders>]

El mismo día llegaron versiones nuevas del cerrojo, el cuenco, la polea y los surcos (`mecanismos_v2`, `acueducto_v2` en `originales/`).
Pablo (16/12): «Solo el puente». `scripts/preparar_puente_v2.py` saca el puente de `acueducto_v2`, le quita el canal de abajo (por
debajo pasan los rectos de la otra conexión, como con el del 7/12), lo endereza, lo mide igual que `preparar.py` y sustituye
`piezas/surco_puente.glb` y su entrada de `medidas.json`; después se ejecuta `medir_agua.py` para su rejilla. El nuevo es tan ancho como
el surco y, escalado a su canal, quedaba en un bulto: `aumento` 1,6 en `medidas.json` (lo aplica `AcueductoMeshy.k_puente`, escala
uniforme) lo deja del tamaño del de antes, con el canal algo más ancho que el recto. Antes y después:
`docs/capturas/puente_v2_2026-12-16/antes_despues.jpg`. El cerrojo, el cuenco, la polea y los demás surcos siguen siendo los del 7/12.

    blender --background --factory-startup --python scripts/preparar_puente_v2.py -- [<carpeta de renders>]
    blender --background --factory-startup --python scripts/medir_agua.py

