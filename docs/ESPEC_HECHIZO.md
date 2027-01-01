# Especificación del `Hechizo`

> Puesto al día el 27/12/2026 contra el código y DECISIONES_VIGENTES.

Qué campos tiene un hechizo, qué aporta cada elemento y cada glifo, y cómo se combinan. La construcción está en
`nucleo/hechizo.gd`, la tabla de glifos en `Sigils.GLIFOS` (`nucleo/sigils.gd`), la ejecución en
`magia/hechizo_vivo.gd` y `magia/hechizo_vivo/`, y los elementos en `nucleo/*_rune.tres`.

## 0. Reglas generales

1. **Las longitudes van en casillas.** `semiejes`, `distancia_max`, `altura_salida` y `velocidad` (casillas/s) se
   expresan en casillas; la conversión a unidades del motor (`Terreno3D.casilla`, 2,3 u) se hace al ejecutar.
2. **Nombres: los del código** (decisión de Pablo).
3. **Tiempo de vida.** Dos tiempos distintos:
   - `persiste`: vida natural del elemento. Solo cuenta para lo que **nace quieto**.
   - `permanencia`: tiempo extra que se queda en el sitio. Lo dan glifos. Base 0.

   **Si viaja** (`distancia_max` > 0): recorre su distancia, se para antes si encuentra un obstáculo (casilla sólida,
   algo que bloquea o un golpe más allá de `perfora`), se queda `permanencia` s donde para y, con `permanencia` = 0,
   desaparece. **Si no viaja:** vive `persiste` + `permanencia`.
4. **Permanencia** es lo que hace que un hechizo se quede en un sitio: defensas, protecciones, piezas para puzles.
5. **Los hechizos no caen** (`Hechizo.GRAVEDAD_EN_HECHIZOS = false`): la gravedad y el impulso de salida de los
   elementos no se aplican.
6. **Nada escondido en constantes.** Lo que cambia cómo se comporta un hechizo es un campo de `Hechizo` con su valor por
   defecto.

## 1. Campos

### 1.1 Geometría

| campo | base | quién lo cambia |
|---|---|---|
| `semieje_x` (ancho) | 0,10 (`Sigils.RADIO_BASE_V2`) | Haz (`linea_x`): el primero +0,50 y cada siguiente +0,25; tope 3,0 |
| `semieje_z` (fondo) | 0,10 | Muro (`linea_z`): igual que X |
| `semieje_y` (alto) | 0,10 | Altura: 0,30 y cada siguiente ×0,85 (§3d) |
| `grosor_min` | 0,10 | — |
| `volumen`, `superficie`, `niveles` | derivados | — |

### 1.2 Movimiento

| campo | base | quién lo cambia |
|---|---|---|
| `velocidad` | 0 (quieto) | flecha: 4 / `Terreno3D.casilla` (≈ 1,7 casillas/s) |
| `distancia_max` | 0 | flecha: 4, +1 por cada flecha de más, tope 8; cada rebote añade el tramo de una flecha |
| `aceleracion` | 0 | — (laboratorio) |
| `gravedad` | 1,0 | elemento; hoy no se aplica (§0.5) |
| `elevacion` | 0 | — |
| `altura_salida`, `impulso_salida` | altura de la mano, 0 | — |
| `rebotes` | 0 | rebote: +1, tope 3 |
| `elasticidad` | 0,2 | — |
| `retorna` | false | vuelve (`retorno`) |
| `busca` | 0 | buscar: +1, tope 3 |
| `en_punto` | false | posición; los sólidos quietos lo ponen solos (`SOLIDO_QUIETO_EN_PUNTO`) |
| `suelo` | false | suelo: el hechizo se planta en la casilla |

- Si algo tiene `distancia_max` > 0 y `velocidad` = 0, usa `VELOCIDAD_VIAJE_DEFECTO` = 8.
- El choque acaba el viaje; con `rebotes` > 0, el choque contra el mundo gasta un rebote.

### 1.3 Tiempo

| campo | base | quién lo cambia |
|---|---|---|
| `persiste` | 0 | elemento (§2) |
| `permanencia` | 0 | Permanencia: +2 s por glifo |
| `retardo` | 0 | carga (`retardo`): +1 s, tope 3 |
| `intervalo` | 0,25 | — |
| `crece` | 0 | crecer (`pulso`): +0,6 casillas/s por glifo, tope 1,8, y semiejes ×1,30 |
| `escala_nace` | 0,3 | — |
| `resuena` | 0 | pulso (`raido`): +4, tope 12 |

La vida total no es un campo: sale de la regla §0.3.

### 1.4 Física y choque

| campo | base | quién lo cambia |
|---|---|---|
| `densidad` | 1,0 | elemento |
| `masa` | densidad × volumen | derivado |
| `solidez` | 0 | un muro de agua o tierra (1,5) |
| `resistencia` | derivado: 30 × `solidez` (`RESISTENCIA_POR_SOLIDEZ`) | — |
| `pisable` | false | elemento sólido |
| `perfora` | 0 | perforar: +1, tope 3 |
| `choca_con` | mundo + enemigos | — |
| `golpea_lanzador` | false | — |

### 1.5 Potencia y elemento

| campo | base | quién lo cambia |
|---|---|---|
| `dano` | 1 | se calcula con la tabla de `Dano` (`docs/DANO_Y_TINTA.md`) |
| `dano_periodico` | 0 | elemento (fuego) |
| `potencia` | 1 | carga (`retardo`) y sobrecarga de página |
| `intensidad_estado` | 1 | — |
| `temperatura`, `humedad`, `conductividad` | 0 | elemento |
| `quema`, `moja`, `congela`, `congela_mojado`, `aturde`, `ralentiza`, `ralentiza_fuerza`, `interrumpe`, `veneno` | 0 | elemento |
| `empuje`, `fuerza_golpe` | 0 / 400 | elemento |
| `deja`, `estado_materia`, `etiquetas`, `color` | — | elemento |

`deja` es el estado de suelo del elemento: `quemado` (fuego), `mojado` (agua), `helado` (hielo) y `electrificado`
(rayo). El rayo solo electrifica una casilla mojada o de agua. Las duraciones son las de `EstadosSuelo3D.DURA`.

### 1.6 Propagación y copias

| campo | base | quién lo cambia |
|---|---|---|
| `copias` | 1 | repetición: +1, tope 4 |
| `separacion` | 0,5 | — |
| `dispersion` | 15° | — |

### 1.7 Estados derivados (nunca se fijan a mano)

| estado | se cumple si |
|---|---|
| `viaja` | `distancia_max` > 0 |
| `flota` | `elevacion` > 0 |
| `anclado` | `permanencia` > 0 |
| `protege` | `solidez` > 0 |
| `se_expande` | `crece` > 0 |
| `se_repite` | `copias` > 1 |
| `rebota` | `rebotes` > 0 |

`haz`, `muro_geo`, `volumen_viaja`, `proyectil`, `orbita`, `columna`, `estalla`, `solido_quieto` y `persistente`
también son derivados (§3b y §3c).

### 1.8 Derivados del lanzamiento

`forma` (x_mano / alto / abajo) · `cast_point` · `niveles` · `coste` / `coste_tinta` · `recarga` · `calidad`.

### 1.9 Límites globales

Se aplican al final de `construir()` y también a lo que se toque en el laboratorio.

| límite | valor |
|---|---|
| semieje x / z | 3,0 |
| semieje y | 6,0 (solo seguridad) |
| `elevacion` | 2 |
| `distancia_max` | 8 |
| `persiste` + `permanencia` | 25 s |
| `copias` | 8 (el glifo topa en 4) |
| glifos por hechizo | 6 (`MAX_GLIFOS`) |
| profundidad de hijos / vivos | 2 / 32 |

## 2. Lo que aporta cada elemento (`modificadores` de los `.tres`)

| | fuego | agua | tierra | hielo | rayo | viento | tiempo |
|---|---|---|---|---|---|---|---|
| estado | plasma | líquido | sólido | sólido | energía | gas | campo |
| persiste | 3 | 0 | 8 | 6 | 0,2 | 1,5 | 4 |
| densidad | 0,2 | 1 | 2 | 0,9 | 0 | 0,1 | 0 |
| temperatura | +1 | 0 | 0 | −1 | 0 | 0 | 0 |
| humedad | 0 | 1 | 0,2 | 0,5 | 0 | 0 | 0 |
| conductividad | 0 | 0,3 | 0 | 0 | 1 | 0 | 0 |

`magma` y `naturaleza` tienen también su runa (`nucleo/magma_rune.tres`, `naturaleza_rune.tres`).

## 3. Glifos

| glifo (id) | campos que toca |
|---|---|
| Haz (`linea_x`) | `semieje_x`; sin flecha, haz (§3b) |
| Muro (`linea_z`) | `semieje_z`; muro delante (§3b) |
| Altura (`altura`) | `semieje_y` (§3d) |
| Flecha | `velocidad`, `distancia_max` 4 + 1 (tope 8), `impulso_salida` |
| Repetición | `copias` +1 (tope 4) |
| Rebote | `rebotes` +1 (tope 3) |
| Crecer (`pulso`) | `crece`, `semiejes` ×1,30 |
| Permanencia | `permanencia` +2 s |
| Pulso (`raido`) | `resuena`: suelta un pulso elemental (al final si viaja, continuo si se queda, al inicio en el resto) |
| Perforar | `perfora` +1 (tope 3) |
| Vuelve (`retorno`) | `retorna` |
| Buscar | `busca` +1 (tope 3) |
| Carga (`retardo`) | `retardo` +1 s (tope 3), `semiejes` ×1,69 y `potencia` ×1,5 |
| Suelo | `suelo` |
| Posición (`posicion`) | `en_punto` |
| `barrera` | retirado del juego (8/12); sigue en la tabla |

Hay una sola forma por página: Haz y Muro no caben juntos. Atracción, espejo y amplificar siguen aparcados.

## 3b. Haz y Muro: dos glifos

**Haz** (`linea_x`, la raya horizontal) y **Muro** (`linea_z`, la vertical) son dos glifos distintos (10/12).

**Cuándo hay haz** (`Hechizo.haz`): hay glifos de línea, no hay solidez, ni flecha, ni órbita, ni muro, y el elemento no
es sólido (salvo los de `SOLIDOS_CON_HAZ`: la tierra). En el código `Hechizo.figura()` devuelve `"haz"`.

| constante de `Hechizo` | valor | qué es |
|---|---|---|
| `HAZ_ALCANCE_BASE` / `_POR_GLIFO` / `_MAX` | 4 / 0 / 4 casillas | el haz mide siempre 4 |
| `HAZ_CALOR_POR_GLIFO` | 1,0 | más trazos, más efecto (×1, ×2, ×3) |
| `HAZ_AGUA_U3_S` | 4,0 | agua que echa |
| `HAZ_ANCHO` | 0,35 | grosor del dibujo |
| `HAZ_DURA_S` | 0,9 s | lo que dura |
| `HAZ_SOSTENIDO_TINTA_S` / `_MAX_S` / `_PASO_S` | 0,5 / 3,0 / 0,25 | sostenerlo: coste por segundo (fracción del de la página), tope y paso |

**Qué hace** (`HechizoVivo._materializar_haz`): un chorro continuo desde la mano, recto, que **acumula** sobre toda la
línea; sostenerlo deja quieta a la jugadora y no lo alarga. Se para en casillas sólidas y en lo que bloquea (con
perforar atraviesa). El fuego calienta, el agua llena y la tierra es un haz de púas que empuja la fila. No deja bloques
ni bloquea proyectiles.

**El haz hereda los glifos** (26/12/2026, Pablo: «los hechizos deben adquirir las propiedades de los glifos que le pongas; las formas deben ser procedurales»). El haz es una **cadena de tramos rectos**
(`HechizoVivo._materializar_haz` → `_tramo_haz`) y cada glifo actúa leyendo la propiedad del `Hechizo`, sin recetas de «haz + algo»:

| propiedad | glifo | qué hace en el haz |
|---|---|---|
| `rebotes` | rebote | al chocar con una pared o barrera sale otro tramo reflejado, con sus 4 casillas enteras; uno por rebote. La cara la da `Lanzador3D.trazar`, la misma que usa la flecha |
| `busca` | buscar | cada tramo, también el que sale de un rebote, se orienta al objetivo más cercano del cono de la flecha (`_rumbo_buscado`) que quede a su alcance; no se curva |
| `copias` | repetición | un haz por copia, en el abanico de las flechas (`salida_de_copia`) |

Se combinan entre sí y con perforar, permanencia, retorno, carga y el haz sostenido; la previsión dibuja la cadena. Interruptor: `HechizoVivo.HAZ_HEREDA_GLIFOS`. Prueba: `herramientas/prueba_haz_glifos.gd`.

**Muro** (`Hechizo.muro_geo`): una fila delante de la jugadora, ancha como el número de trazos. Con elemento líquido o
sólido tiene solidez; el fuego y el viento llevan su estado sin ella. Con flecha avanza hasta el final del recorrido y
se queda allí.

El dibujo de cada elemento está en `VFX_HECHIZOS_VIGENTE_2026-11-13.md`. Prueba: `herramientas/prueba_haz.gd`.

## 3c. Cinco reglas generales de combinar glifos (3/11)

**No se escriben recetas.** Cada regla es una condición por **propiedades** del `Hechizo`, nunca por el nombre de una
receta ni de un elemento.

| regla | condición | qué pasa |
|---|---|---|
| **R1** flecha sobre algo con forma = la forma viaja | `volumen_viaja`: `distancia_max` y `velocidad` > 0, y solidez o muro | no sale una bola: el volumen entero recorre su ruta; lo que encuentra se golpea y se empuja (`EMPUJE_MURO_K` 0,5) |
| **R2** vuelve sobre lo que viaja = incluye la vuelta | `retorna` y volumen que viaja | deshace la ruta hasta quien lo lanzó y vuelve a golpear lo que cruza |
| **R3** vuelve sin flecha y con repetición = las copias orbitan | `orbita`: `retorna`, sin alcance ni velocidad, `copias` ≥ 2 | un orbe por copia da vueltas (cada 2 s); radio 1 casilla + 2 × el mayor semieje horizontal; con buscar salen disparados contra enemigos |
| **R4** altura + crecer = crece de abajo arriba y eleva | `columna`: `crece` > 0 y domina el eje Y | sube con el tiempo y alza a lo que esté dentro (`elevar`) |
| **R5** crecer golpea al crecer; el líquido estalla | `estalla`: `crece` > 0, líquido, quieto y redondo | cada casilla nueva golpea; al acabar, daño en área (tamaño final + 0,75 casillas) |

El orden de dibujo enciende además la **ráfaga** (flecha antes que repetición: las copias salen en fila, cada 0,12 s).
Prueba: `herramientas/prueba_reglas_glifos.gd`.

## 3d. Altura y largo de las rayas (3/11)

**Altura sin tope y con rendimiento decreciente:** el primer glifo suma 0,30 de semieje y cada siguiente ×0,85
(asíntota 2,10). Un sólido más alto de lo que se sube (`Jugador3D.MAX_NIVELES_SUBIBLES`) se construye, pero no es
pisable.

| glifos de altura | 1 | 2 | 3 | 4 | 5 | 6 |
|---|---|---|---|---|---|---|
| semieje y | 0,400 | 0,655 | 0,872 | 1,056 | 1,213 | 1,346 |
| niveles = round(2·y) | 1 | 1 | 2 | 2 | 2 | 3 |

**Rayas:** la primera suma 0,50 de semieje (una casilla de largo total) y cada siguiente 0,25, en ancho (`linea_x`) o en
fondo (`linea_z`), con tope 3,0. El alcance del haz no cambia.

## 3e. «Al impactar» y hechizo × hechizo (6/11)

**Disparador.** La carga (`retardo`) dibujada **entre dos formas** deja de ser carga y parte la página en padre (lo de
antes) e hijo (lo de después). Las formas están en `Hechizo.DISPARADOR`: antes, flecha; después, flecha, barrera, haz o
muro. Sin orden de dibujo, o con la carga al principio o al final, es carga.

- El hijo se construye con el elemento del padre y todo lo dibujado después; nace al golpear o detenerse.
- El padre paga sus glifos y el recargo `Dano.K_HIJO` una vez.
- El hijo hereda la potencia y el pigmento de daño del padre. Profundidad máxima 2.
- Con vuelve (`retorno`) no nace.

**Hechizo × hechizo.** Un proyectil que entra en una casilla con una zona viva de otro hechizo se transforma según
`HechizoVivo.CRUCES`:

| proyectil × zona | resultado |
|---|---|
| fuego × agua | se apaga y deja vapor |
| viento × fuego | pasa a ser de fuego y sigue volando |
| rayo × agua | descarga sobre toda la zona de agua, que queda electrificada |

La zona es la de otro hechizo (incluido el charco que deja el agua lanzada, `ZONA_AGUA_S` = 6 s), no el agua del mapa.
Prueba: `herramientas/prueba_bloque_b5_c3.gd`.
