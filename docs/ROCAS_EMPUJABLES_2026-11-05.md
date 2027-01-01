# Rocas empujables y placas de peso

> Puesto al día el 27/12/2026 contra el código y DECISIONES_VIGENTES.

## 1. Tamaños de roca (criterio numérico)

Se mide sobre el modelo ya a escala (alto = `Pieza3D.MEDIDA`; huella = lado mayor de la planta). Lo decide `RocasEstilizadas.tamano_de(id)`; las constantes están al principio de `mundo/rocas_estilizadas.gd`.

| Tamaño | Regla | Rocas (alto × huella, u) | Qué es |
|---|---|---|---|
| grande | alto ≥ 1,4 **o** huella ≥ 1,4 | `roca_est_0` 1,40 × 1,43 · `roca_est_4` 1,50 × 0,84 | muro fijo |
| mediana | 0,75 ≤ alto < 1,4 | `roca_est_1` 1,30 × 1,16 · `roca_est_2` 1,30 × 1,14 · `roca_est_3` 0,90 × 1,38 | **se empuja**, pesa 2 |
| pequeña | 0,45 < alto < 0,75 | `piedra_est_0` 0,50 × 0,51 | **se empuja**, pesa 1 |
| pisable | alto ≤ 0,45 (`ColisionPieza.ALTO_MIN_SOLIDO`) | `piedra_est_1..4` 0,40 … 0,26 | sin cuerpo: se pisa, no se empuja |

Las variantes `musgo` y `magma` miden igual que la neutra. La pequeña empujable **tiene colisión** (hay que chocar con ella para empujarla).

## 2. Mecánica

Es el mismo `BloqueEmpujable3D` de `EMPUJAR_BLOQUES.md` con un tercer material, `roca`: mismo clip `empujar`, mismo arranque (0,35 s apretando), misma velocidad (1 u/s), una casilla por empujón, encadena si se sostiene y se deshace a los 3 s si queda atascada. No tiende los huecos de las vetas (eso es solo del bloque de piedra).

Qué más la mueve:

- **Viento** y las **púas de tierra** (empujan toda la fila).
- **Golpes** (un cuerpo lanzado contra ella, la explosión de un barril): la pequeña con poco, la mediana solo con un golpe muy fuerte (`Choques.FUERZA_ROCA`). Un barril grande aparta las dos; el pequeño, solo la pequeña.
- Empujada contra el **agua**, se hunde y vuelve a su casilla del mapa. Contra una **sima**, la rellena para siempre.
- **Rampas y desniveles:** todas bajan y caen por un borde; solo la pequeña sube empujando.
- Un jarrón o una caja no la paran: los rompe.

Peso (`peso_valor`): roca pequeña 1 · roca mediana 2 · bloque de piedra 3 · hielo 1 · cualquier otro «peso» sin valor 1.

## 3. Placas de peso

`pulsador modo=presencia peso=<n>`: se pisa cuando lo que hay en SU casilla (grupo `peso`) suma `n` o más. Barriles, enemigos y jabalí pesan; la jugadora no. Si hay algo encima pero pesa menos, sale el rótulo «POCO PESO». Sin `peso=` la placa es la de siempre (cualquier cosa del grupo `peso`, o la jugadora).

## 4. Formato en el mapa

```
; pieza <id> roca_empujable <x> <y> [tam=mediana|pequena] [variante=musgo|neutra|magma] [forma=<n>]
```
- `tam` por defecto `mediana`. `tam=grande` se rechaza con aviso (las grandes son muro).
- `variante` por defecto la del bioma (`RocasEstilizadas.variante_actual()`).
- `forma` = índice del modelo (`roca_est_<n>` para la mediana, `piedra_est_<n>` para la pequeña); si no es del tamaño pedido se usa el de por defecto (mediana 1, pequeña 0).
- Otras claves: `atado=si`, `aspecto=carro`, `atascado=si` (no se mueve nunca), `vuelve_plato=si` (si cayó a un plato o una placa de más abajo, vuelve a su sitio cuando ella se aleja; 31/12, el montacargas de La ladera).
- Mismas señales y condiciones que `bloque` (`movido`, `reaparece`; `quieto`, `en_marcha`).

Las rocas de decorado (`; decorado roca_est_musgo_N x y`) siguen siendo fijas: están horneadas en el nivel. Para hacer empujable una concreta, sustituirla por una `pieza … roca_empujable` en su casilla.

Hay ejemplos en `BosqueProto02.txt` (el Bosque 02 de la ruta). Prueba: `herramientas/prueba_rocas_empujables.gd`.
