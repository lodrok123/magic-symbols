# Prompts de las trampas y mecanismos de ruinas (3 de diciembre de 2026)

**Láminas de máximo tres elementos:** [ver las tres láminas](../../docs/CONCEPTOS_RUINAS_TRAMPAS_PIEZAS_2026-12-03.html#laminas). [Mazo: soporte, brazo y cabeza](../conceptos/ruinas_trampas_piezas_2026-12-03/laminas/lamina_01_mazo_v1.png) · [Prensa: pilar, bloque y poste de nivel](../conceptos/ruinas_trampas_piezas_2026-12-03/laminas/lamina_02_prensa_nivel_v1.png) · [Pinchos: losa, punta y balsa](../conceptos/ruinas_trampas_piezas_2026-12-03/laminas/lamina_03_pinchos_balsa_v1.png). Sin rótulos; originales individuales conservados.

**Conceptos por pieza generados (3/12/2026):** [galería de los nueve PNG](../../docs/CONCEPTOS_RUINAS_TRAMPAS_PIEZAS_2026-12-03.html). Archivos finales y prompts completos en [`../conceptos/ruinas_trampas_piezas_2026-12-03/manifest.json`](../conceptos/ruinas_trampas_piezas_2026-12-03/manifest.json). Siguen las correcciones de este documento: losa plana, punta sin aro, prensa sin dintel, soporte de mazo de un pilar, brazo y cabeza separados, balsa vacía y poste sin banda ni testigo. Los recortes anteriores citados debajo se conservan como referencia histórica; para las piezas nuevas usar los conceptos separados de la galería. Son imágenes 2D: dimensiones exactas y pivotes se comprueban en el GLB.

Para pasar a 3D los cinco conceptos del 3/12 (`docs/conceptos_ruinas_2026-12-03/`, análisis en
`docs/ANALISIS_PLACEHOLDERS_RUINAS_2026-12-02.html`) y sustituir las cajas y conos de `objetos/trampa_mecanica_ruinas.gd`,
`nivel_agua_3d.gd` y `balsa_3d.gd`. Pablo dio el visto bueno el 3/12 (MS-21).

Método de siempre: **una pieza por generación**. Pega el bloque [ESTILO RUINAS] **al final** de cada prompt y refina con el
*target poly count* del título. Las imágenes de entrada están recortadas de los conceptos, sin rótulos ni vistas extra, en
`arte/meshy/referencias/ruinas_trampas/`. Al bajar: `meshy\entrada\<id>.glb` → `INTEGRAR_PIEZAS.cmd` → `CatalogoAssets` tecla H.

```
[ESTILO RUINAS] Stylized hand-painted game asset, chunky rounded readable shapes, clean silhouette that reads from a high
top-down camera. Cool desaturated pale grey stone with a faint lavender undertone, small patches of dull dark olive moss only
on lower edges, near-black charcoal forged iron with soft grey highlights, aged grey-brown wood, muted grey-tan rope.
Matte, no baked shadows, no glow, no text, no symbols, no runes. Single object, centered, no base, no ground plane,
no water, no background, no outline.
```

## Reglas para estas piezas

1. **Fijo y móvil, por separado.** Cada parte que se mueve es un GLB propio, en su posición de reposo, con el origen donde
   indica su título (el pivote del mazo, el centro de la base en lo demás). Frente hacia **+Z**.
2. **Medidas del código** (casilla = 2,3 u; un nivel de altura = 1,04 u). Están en cada título. **Escala siempre uniforme**: si
   Meshy cambia las proporciones, se regenera; no se estira para que encaje.
3. **Lo que se ve desde la cámara alta es la cara de arriba.** Nada por encima de la parte peligrosa: ni dinteles que tapen el
   bloque de la prensa ni pilares delante del mazo.
4. **Sin brillo pintado.** El aviso (grietas, polvo y luz que se intensifica) y el testigo del nivel los pone el motor.
5. **Piedra unificada.** Si la piedra de Meshy sale moteada o con otro tono, se le pone en Godot el material de `reja_marco`
   o el de las ruinas. Lo que importa de Meshy es la forma.
6. **Dónde salen** (catálogo del generador): el péndulo en `rg_fuego_elige`, `rg_pila_esquina`, `rv10_mazo_amarra` y
   `rv21_eco_mazo`; la prensa en `rg_galeria_partida` (×2), `rg_perseguidor_losa` (×2) y `rv16_prensa_placa`; los pinchos en
   `rg_perseguidor_losa`, `rg_patio_oficios` y `rv27_seto_rodeo`. Son más que en el análisis del 2/12: hay que probarlos en todas.

## Prioridad
1) pinchos (losa + punta), 2) prensa (bloque + pilar-guía), 3) mazo (soporte + brazo + cabeza), 4) balsa, 5) poste de nivel.

---

## 1. Pinchos retráctiles

Ahora el código **aplasta** los conos (`cabeza.scale.y = 0.04`). Con modelo, las puntas **bajan** dentro de sus agujeros: la
losa necesita fondo y las puntas se mueven en Y, sin cambiar de escala.

### `pinchos_losa` (600–1 200 tris, 1024) · *Image to 3D* con `pinchos_losa.png`
> A square stone floor slab for a retractable spike trap, **its top surface completely flush with the floor**: no raised
> rim, no step, only a thin carved seam marking the border and a few hairline cracks. Nine round holes in an exact 3 by 3
> grid, spaced 0.6 units apart, each hole lined with a short dark iron sleeve set flush in the stone and **open and deep
> (0.9 units)**, dark inside. 1.9 units wide, 1.9 deep, 0.2 thick above the floor line. No spikes, no button, no emblem.
> Origin at the center of the top face.

Si sale con el reborde levantado del concepto, se hunde la losa en el suelo hasta que el reborde quede a ras (nada de aplastarla).

### `pinchos_punta` (200–500 tris, 512) · *Image to 3D* con `pinchos_punta.png`
> A single chunky forged iron spike for a floor trap: a broad round base that tapers to a blunt point, slightly faceted
> hammered faces, **no ring or sleeve at the base** (the sleeve belongs to the slab). Base diameter 0.3 units, height
> 0.85 units. Origin at the center of the base.

**Montaje:** una losa y 9 puntas (`x, z` en −0,6 / 0 / 0,6, no los ±0,42 de ahora). En reposo, la punta asoma 0,05 u; en el
golpe sube a 0,8 u. Los 9 agujeros oscuros quedan a la vista: son el aviso.

## 2. Prensa vertical

El placeholder tiene un bloque de 1,5 × 0,65 × 1,5 que baja de 2,9 a 0,45 y dos barras en x = ±1,0. **El dintel del concepto
se quita**: desde la cámara taparía el bloque cuando está arriba, y con él la prensa se confundiría con el mazo. La silueta de
la prensa son **dos pilares con su guía de hierro**, sin nada encima.

### `prensa_bloque` (600–1 200 tris, 1024) · *Text to 3D*; `prensa_bloque.png` solo como referencia de material
> A heavy square crushing block of pale grey dressed stone for a press trap, **square in plan**: 1.5 units wide, 1.5 deep,
> 0.65 tall. Perfectly flat bottom face, a top face with a shallow carved frame so it reads from above, two dark iron
> straps with big rivets wrapping over the top, and on the left and right sides a short iron lug that slides in a vertical
> rail (each lug sticks out 0.18 units). Chipped corners, a little moss on the top edges. Origin at the center of the bottom.

El bloque del concepto mide el doble de ancho que de fondo. Si se usa la imagen, Meshy copia esa proporción: por eso va con *Text to 3D*.

### `prensa_pilar` (500–1 000 tris, 1024) · *Text to 3D*; `prensa_bloque.png` como referencia de material
> A slim square stone pier for a press trap, built from three or four stacked dressed stone blocks with a wider foot
> block and a simple flat capstone (**no lintel, no arch, nothing reaching sideways**). A dark riveted iron rail runs
> the full height of one face (the +X face), recessed into the stone, with a groove where a lug slides. 0.36 units wide,
> 0.36 deep, 3.7 tall. A little moss at the foot. Origin at the center of the base.

**Montaje:** dos pilares en x = ±1,13 con la guía hacia dentro (el de la izquierda girado 180°). No se salen de la casilla
(1,15). Polvo con `VfxPuzle3D.polvo` en el golpe.

## 3. Mazo pendular

El código **gira toda la trampa** según `dir` y balancea el brazo en su plano X (`brazo.rotation.z`, hasta ±72°: la cabeza
barre 2,7 u a cada lado). El eje va **en Z local**, perpendicular al dintel del concepto. Con el pórtico de dos pilares, con
`dir=e` uno de ellos quedaría delante de la cabeza y la taparía. Por eso el soporte es **un solo pilar con un brazo en
voladizo (una horca)**. Se pone uno detrás del plano de barrido y, si `dir` es n o s, dos (uno a cada lado).

### `mazo_soporte` (800–1 600 tris, 1024) · *Text to 3D*
> A ruined stone gallows support for a swinging hammer trap: one square stone pier made of stacked dressed blocks with a
> wide foot, 0.5 units wide and 3.8 tall, and from its top a short thick stone beam reaching forward 0.9 units (toward +Z)
> that ends in a dark iron bearing block holding a short iron axle stub pointing along Z. Iron straps and rivets where
> beam and pier meet. Moss at the foot. Nothing hanging from it. Origin at the center of the pier base.

### `mazo_brazo` (300–600 tris, 512) · *Image to 3D* con `mazo_brazo.png` (solo el brazo)
> A long straight wooden hammer shaft of aged grey-brown wood, 0.16 units thick and 2.6 long, with a dark iron hub at
> the top pierced by a short iron axle (the axle runs along Z), and a plain iron collar at the bottom end. **No hammer
> head.** Origin at the center of the axle.

### `mazo_cabeza` (500–1 000 tris, 1024) · *Image to 3D* con `mazo_brazo.png` (solo la cabeza)
> A compact stone hammer head for a swinging trap, a chunky block of pale grey dressed stone 1.0 units wide, 0.65 tall
> and 0.85 deep, with rounded worn edges, **wrapped by two wide dark iron bands with big rivets** and an iron socket on
> top for a wooden shaft. Darker and heavier looking than plain stone. No shaft. Origin at the center of the socket.

**Montaje:** eje en `brazo` (y = 3,4); el brazo cuelga 2,8 u y la cabeza va en y = −2,85, como ahora. Brazo y cabeza son
GLB distintos porque en el concepto el brazo es corto: con escala uniforme no llega a 2,8. Se pide largo y aparte.

## 4. Balsa del tesoro

Ahora son tablones de caja de 1,7 × 1,7 (`LADO`) y 0,14 de alto. Se pide **sin cofre** (el cofre es `Cofre3D`, ya modelado)
y sin agua. Es una sola pieza: solo cabecea.

### `balsa_tesoro` (1 200–2 500 tris, 1024) · *Image to 3D* con `balsa.png`
> A small square log raft seen slightly from above: five thick weathered grey-brown planks side by side, resting on two
> crossbeams underneath, lashed at the four corners with muted grey-tan rope wraps. **Low and flat**, with the center of the
> deck clear and level for a chest to sit on, no railings, no mast, nothing on the deck. 1.7 units wide, 1.7 deep, 0.3
> tall. A little dull olive moss on the plank ends. Origin at the center of the bottom.

## 5. Indicador de nivel de agua

El poste mide hoy 1,6 u más el lecho y está en la esquina de la casilla. **La banda se coloca por código** en `objetivo`
(0,3 sobre el lecho), así que no va en el modelo. La banda y el testigo no necesitan Meshy: un toro de bronce viejo y un disco
con emisión que solo se enciende al cumplirse la condición.

### `nivel_poste` (300–700 tris, 512) · *Image to 3D* con `nivel_poste.png`
> A tall weathered wooden gauge post, aged grey-brown wood, round section 0.2 units in diameter and 1.9 tall, with four
> short dark iron tally marks set into its upper half like a measuring staff, and a dark riveted iron cap on top with a
> **shallow empty round recess** (no glass, no light). **No metal band around the middle**, no base stones. Origin at the
> center of the base.

Si Meshy copia la banda de bronce del recorte, se tapa con la textura o se regenera: si la banda va pegada al modelo, el
objetivo no se puede mover.

---

## Después de bajar los GLB (trabajo de integración, no de Meshy)

- `trampa_mecanica_ruinas.gd`: pinchos que suben y bajan en Y (sin `scale`) y a 0,6 de separación; prensa con dos pilares; mazo
  con brazo y cabeza separados y el soporte detrás del barrido según `dir`. Quitar el rótulo fuera del modo depuración y
  convertir el rectángulo naranja de aviso en una calca de grietas o polvo con el mismo alcance y los mismos tiempos.
- `nivel_agua_3d.gd`: poste del modelo, banda de bronce en `objetivo` y testigo apagado hasta que se cumpla la condición.
- `balsa_3d.gd`: modelo en lugar de los tablones y cofre anclado en el centro de la cubierta.
- Mirarlo en sala y con la cámara del juego, en todas las plantillas de la regla 6.
