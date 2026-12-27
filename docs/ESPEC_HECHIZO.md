# Especificación del `Hechizo` (v1.1, 19/10/2026, Juego)

> **v1.1 (19/10 09:12, decisiones de Pablo):** Permanencia = **ᛉ algiz**; la flecha conserva su velocidad de ayer
> (**4 u/s de la escala antigua ≈ 1,7 m/s**); un hechizo que viaja **desaparece al acabar el recorrido** (o al chocar)
> salvo que lleve Permanencia: la vida natural del elemento solo cuenta para lo que nace quieto. Campo nuevo
> `permanencia`, separado de `persiste`.

Fuente: tabla de Pablo (19/10 09:00) y sus respuestas (09:08), contrastadas con el código de hoy: `nucleo/hechizo.gd`,
`nucleo/sigils.gd` (`GLIFOS`), `magia/hechizo_vivo.gd` y los siete `*_rune.tres`, leídos de la copia del portátil
(diario hasta la 182). **Objetivo de esta versión: que el hechizo se CONSTRUYA bien.** El cálculo de daño, empuje y
reacciones va después; aquí solo quedan sus campos con valores por defecto.

## 0. Reglas generales

1. **Unidad: 1 casilla = 1 m** (el cubo de 1 m³ de Pablo).
   - Todos los campos de longitud van en **metros-casilla** y las velocidades en m/s.
   - La conversión a unidades del motor (`Terreno3D.casilla`, 2,3–2,4 u) se hace **solo en `HechizoVivo`**, al
     ejecutar.
   - **Hoy está mezclado:** `semiejes`, `distancia_max` y `radio_explosion` van en casillas, pero `velocidad`,
     `aceleracion` y `altura_salida` van en u. Hay que unificarlo.
2. **Nombres: los del código** (decisión de Pablo). Los campos nuevos se nombran en el mismo estilo.
3. **Una sola definición de tiempo de vida (reglas de Pablo, 19/10).** Dos tiempos distintos:
   - `persiste`: **vida natural del elemento**. Solo cuenta para lo que **nace quieto**: un muro de tierra dura 8 s,
     una zona de fuego 3 s.
   - `permanencia`: **tiempo extra que se queda en el sitio**. Solo lo dan glifos (Permanencia ᛉ, barrera). Base 0.

   **Si viaja** (`distancia_max` > 0):
   1. recorre su distancia;
   2. **se para antes si encuentra un obstáculo** (casilla sólida, barrera que bloquea o un golpe más allá de
      `perfora`);
   3. donde se para, **se queda `permanencia` s**;
   4. con `permanencia` = 0, **desaparece al llegar o al chocar**.

   La vida natural del elemento **no** cuenta: una flecha de fuego sin Permanencia no se queda ardiendo.

   **Estado en el código (28/10).** La regla de impacto (DIARIO 191) hace que un proyectil, al pararse, deje su
   materia una vez en el sitio (`HechizoVivo._aplicar_materia_en_el_sitio`). Por decisión de Pablo, **la flecha de
   tierra ya cumple esta regla**: solo golpea (pedrada y retroceso en vuelo) y **sin ᛉ ni ᛜ no levanta bloque**; con
   Permanencia o barrera (solidez) sí. Para levantar tierra en un sitio se lanza lo que nace donde apuntas (tierra + barrera).
   **Sigue abierto:** la flecha de fuego aún deja una zona de llamas de 3 s, el agua su charco y el hielo hiela
   (auditoría del 24/10, `ANALISIS_DIRECCION_24-10/05_auditoria_hechizo.md`).

   **Si no viaja:** nace y vive `persiste` + `permanencia`.

   **Cambia la regla de la entrada 182** («acaba por el alcance o por `persiste`, lo que llegue antes»). Ejemplo:
   alcance 3 m sin Permanencia = avanza 3 casillas (o menos si choca) y desaparece. Los proyectiles y los volúmenes
   que viajan usan la misma regla.
4. **Permanencia** es lo que hace que un hechizo se quede en un sitio: defensas, protecciones, piezas para puzles.
5. **Gravedad ajustable** con un modificador por estado de la materia. Los líquidos caen, pero menos. Valores
   provisionales, a ajustar en el lab.
6. **Nada escondido en constantes.** Todo lo que cambia cómo se comporta un hechizo es un campo de `Hechizo` con su
   valor por defecto. Las constantes que quedan en `HechizoVivo` son técnicas (topes de seguridad, holguras de choque).

## 1. Campos

Columnas: **campo** (nombre en el código) · **unidad** · **base** (sin elemento ni glifos) · **quién lo cambia** ·
**hoy**. En «hoy»: = igual · ≠ cambia · + nuevo · ← sale de una constante de `HechizoVivo`.

### 1.1 Geometría

| campo | unidad | base | quién lo cambia | hoy |
|---|---|---|---|---|
| `semieje_x` (ancho) | m | **0,10** (radio; 24/10, decisión de Pablo: antes 0,25 y 0,15) | ᛁ horizontal: **30/10: 1.º +0,25 y cada ᛁ siguiente un 25 % menos** (`PASO_ANCHO_V2`, `FACTOR_DECRECIENTE_EJE_V2` 0,75, op `suma_decreciente`; asíntota 1,10), tope 3,0 (ᛜ + 9 ᛁ = semieje ≥ 1,0 = muro de 3 casillas) | ≠ base 0,15 → 0,25 → 0,10 · paso 0,15 → 0,10 → 0,25 |
| `semieje_z` (fondo) | m | 0,10 | ᛁ vertical: igual que X (30/10: 0,25 y ×0,75 por glifo; `PASO_FONDO_V2`), tope 3,0 | ≠ base |
| `semieje_y` (alto) | m | 0,10 | ᛏ: **3/11: decreciente y sin tope** (§3d): 0,10 + 0,30 · (1 − 0,85^n) / 0,15; 1 ᛏ = 0,40, 3 ᛏ = 0,87 (2 niveles), 6 ᛏ = 1,35 (3 niveles); tope solo de seguridad (6,0) | ≠ base y tope 2,0 → 1,0 · paso 0,15 → 0,10 → 0,30 |
| `grosor_min` | m | 0,10 (= la base; 24/10: antes 0,15) | — | + (ningún semieje baja de aquí: un muro fino no desaparece) |
| `volumen`, `superficie`, `niveles` | m³, m², nº | derivados | — | `niveles` = ; los otros + |

**Decidido:** `radio`, `longitud` y `altura` de la tabla de Pablo son los tres semiejes con el radio como valor
inicial. Hay **dos** ejes horizontales (ancho X y fondo Z), así que «longitud» se parte en dos.

### 1.2 Movimiento

| campo | unidad | base | quién lo cambia | hoy |
|---|---|---|---|---|
| `velocidad` | m/s | 0 (quieto) | flecha: fija `VELOCIDAD_FLECHA` = **4 u/s de la escala antigua = 4 / `Terreno3D.casilla` ≈ 1,7 m/s** (decisión de Pablo: la misma velocidad que ayer) | ≠ solo la unidad; el valor en pantalla no cambia |
| `distancia_max` | m | 0 | flecha: 2 + 1 por glifo sucesivo, tope 6 | = (pasa a m, que es lo mismo) |
| `aceleracion` | m/s² | 0 | — (lab) | ≠ unidad |
| `gravedad` | factor | **1,0** | × estado (§2) | ≠ base 0 → 1; solo afecta a lo que se desplaza |
| `elevacion` | m | 0 | — (glifo futuro «flota») | + (hoy `altura_salida` 0,9 u solo para proyectiles) |
| `rebotes` | nº | 0 | rebote: +1, tope 3 | = |
| `retorna`, `busca`, `en_punto` | — | false / 0 / false | barrera: `en_punto`; además todo SÓLIDO QUIETO (tierra o hielo que ni es haz ni viaja) nace `en_punto` (`Hechizo.SOLIDO_QUIETO_EN_PUNTO`, 24/10): un bloque no puede nacer en la casilla de quien lo lanza (`construir_tierra` lo rechazaba en silencio), así que nace en el punto apuntado dentro del anillo de alcance, y si ahí no cabe (agua, bloqueo, cornisa, enemigo, fuera de alcance) el Lanzador avisa «Ahí no se puede construir: …» ANTES de cobrar tinta y recarga | = |

- **Un solo modelo de desplazamiento.** Hoy hay dos: el volumen que «viaja» por tandas a `VEL_VIAJA_V2` = 8
  casillas/s fijas, y el proyectil con `velocidad`. Pasan a ser uno: todo lo que tenga `distancia_max` > 0 se
  desplaza a `velocidad`.
- Si `distancia_max` > 0 y `velocidad` = 0, se usa una velocidad por defecto de **8 m/s**, la de hoy.
- Desaparecen `ALCANCE_DEFECTO_CAS` (12) y `VIDA_DEFECTO_S` (5): con la regla §0.3 ya no hacen falta, porque nada
  vuela para siempre si `distancia_max` tiene tope.
- **El choque acaba el viaje:** casilla sólida, barrera que bloquea (`solidez` > 0 de otro hechizo) o un golpe más
  allá de `perfora`. Con `rebotes` > 0, el choque contra el mundo gasta un rebote en lugar de parar.

### 1.3 Tiempo

| campo | unidad | base | quién lo cambia | hoy |
|---|---|---|---|---|
| `persiste` | s | 0 | elemento (§2) | ≠ significado: vida natural, **solo para lo que nace quieto** (§0.3) |
| `permanencia` | s | 0 | **Permanencia ᛉ**: +2 s/glifo · barrera: +1 s por glifo sucesivo (antes iba a `persiste`) | + (tiempo que se queda donde nace o donde para) |
| `retardo` | s | 0 | — (glifo retardo, aparcado) | + |
| `intervalo` | s | 0,25 | — | ← `TICK_ZONA_V2` |
| `crece` | m/s | 0 | pulso (ᚷ): **+0,6 m/s por glifo, tope 1,8** (`Sigils.CRECER_TASA_V2`; 31/10) y, además, semiejes ×**1,30** por glifo (`CRECER_TOPE_V2`) | ≠ unidad: m/s de radio (hecho). **Medido 2/11: con ᚷ×1..3 sobre el volumen base (semieje 0,10 m) el radio final es 0,13 / 0,17 / 0,22 m y NO añade ninguna casilla** (una casilla nueva exige > 0,5 m de semieje); lo que ᚷ cambia hoy es el tiempo de crecimiento (0,15 / 0,10 / 0,09 s) y el radio de acierto. Pendiente de decisión de Pablo: el ×1,30 de la REV 01 y «ᚷ×1 suma una casilla» no caben a la vez |
| `escala_nace` | factor | 0,3 | — | ← `ESCALA_NACE_V2` |

- **`duracion_persistente` no es un campo:** es la vida total, que sale de la regla §0.3 (`persiste` + `permanencia`
  si nace quieto; tiempo de viaje + `permanencia` si viaja).
- **`tiempo_expansion`**, la `velocidad_expansion` y la `expansion_maxima` de Pablo salen de `crece` y los semiejes
  (tiempo = (semieje − semieje × `escala_nace`) / `crece`). Calcularlos evita que dos números tengan que cuadrar a
  mano.

### 1.4 Física y choque

| campo | unidad | base | quién lo cambia | hoy |
|---|---|---|---|---|
| `densidad` | unidad/m³ | 1,0 | estado (§2) | + |
| `masa` | unidad | derivado = densidad × volumen | — | + |
| `solidez` | factor | 0 | barrera: 1 × 1,5ⁿ, tope 3 | = (0 = no bloquea proyectiles) |
| `resistencia` | puntos | 10 | derivado = 10 × `solidez` × … | ← `AGUANTE_SOLIDEZ_V2` (30 por ×1) |
| `pisable` | bool | false | estado sólido + elemento | = |
| `elasticidad` | 0–1 | 0,2 | — | + (velocidad que conserva al rebotar) |
| `perfora` | nº | 0 | — | = |
| `choca_con` | máscara | mundo + enemigos | — | = |
| `golpea_lanzador` | bool | false | — | = |

- **Fuera de esta versión:** `friccion` (no hay nada que ruede).
- **`bloquea_movimiento`** = `pisable` o sólido con `solidez` > 0, así que no es un campo aparte.
- **`es_solido`** = `estado_materia == "solido"`.
- **`protector`** = barrera centrada en el jugador.

### 1.5 Potencia y elemento

| campo | unidad | base | quién lo cambia | hoy |
|---|---|---|---|---|
| `dano` | puntos | **1** | elemento | ≠ base 0 → 1 |
| `dano_periodico` | puntos/s | 0 | elemento (plasma) | ← `FRAC_DANO_ZONA_V2` (20 % del daño por pulso) |
| `potencia` | factor | 1 | — (amplificar, aparcado) | + |
| `intensidad_estado` | factor | 1 | — | + (× todas las duraciones de estado) |
| `temperatura` | −1…+1 | 0 | elemento | + |
| `humedad` | 0…1 | 0 | elemento | + |
| `conductividad` | 0…1 | 0 | elemento | + |
| `quema`, `moja`, `congela`, `congela_mojado`, `aturde`, `ralentiza`, `ralentiza_fuerza`, `interrumpe`, `veneno`, `veneno_dps` | s / factor | 0 | elemento (`.tres`) | = |
| `empuje`, `fuerza_golpe` | 0–1 / fuerza | 0 / 400 | elemento | = (en la fase de cálculo pasarán a salir de `masa` × `velocidad`) |
| `deja`, `estado_materia`, `etiquetas`, `color` | — | — | elemento | = |

`deja` (estado de suelo que deja el elemento): `quemado` (fuego), `mojado` (agua), `helado` (hielo) y, desde el 3/11 (C2, decisión de Pablo), **`electrificado` (rayo)**. El rayo lo deja
**solo en una casilla mojada o de agua** (`Lanzador3D.electrificar_celda`, vía `marcar_celda("rayo", c)`; sobre suelo seco no deja nada) y la descarga (`HechizoVivo._descarga`) electrifica además
el agua y los conductores que recorre. La caducidad es la del reloj oficial, `EstadosSuelo3D.DURA["electrificada"]` = **6 s** (6/11, bloque A5 por decisión de Pablo; era 2 s desde el 3/11) (la renueva otro rayo o el `EmisorRayo3D` mientras dura su descarga).
A diferencia de los otros tres, `electrificado` **no pasa por la maqueta** (`_al_impactar`): un rayo marcando casillas no debe quemar la hierba del recorrido.

- **Temperatura, humedad y conductividad** solo se rellenan en esta versión. En la fase de cálculo, las reacciones
  (vapor, congelar mojado, electrocutar mojado) saldrán de ellas en lugar de estar escritas en `Combate3D`.
- **`efectos [ ]`** de Pablo = los campos de estado de esta tabla + `eventos` (ya existen).

### 1.6 Propagación y copias

| campo | unidad | base | quién lo cambia | hoy |
|---|---|---|---|---|
| `copias` | nº | 1 | repetición: +1, tope 4 | = |
| `separacion` | m | 0,5 | — | + (hoy, el ancho de cada copia) |
| `dispersion` | grados | 15 | — | + (hoy no hay abanico) |

### 1.7 Estados de activación (derivados, nunca se fijan a mano)

| estado | se cumple si | glifo que lo activa |
|---|---|---|
| `viaja` | `distancia_max` > 0 | flecha |
| `flota` | `elevacion` > 0 | (futuro) |
| `anclado` | `permanencia` > 0 | Permanencia ᛉ / barrera |
| `protege` | `solidez` > 0 | barrera |
| `se_expande` | `crece` > 0 | pulso |
| `se_repite` | `copias` > 1 | repetición |
| `rebota` | `rebotes` > 0 | rebote |

### 1.8 Derivados del lanzamiento (ya existen)

`forma` (x_mano / alto / abajo) · `cast_point` · `niveles` · `coste` / `coste_tinta` · `recarga` · `calidad`.

### 1.9 Límites globales de seguridad

En `Hechizo`, aplicados al final de `construir()` y también a lo que se toque en el lab:

| límite | valor | nota |
|---|---|---|
| semieje x / z máximo | 3,0 m | ancho o fondo total de 6 m |
| semieje y máximo | 2,0 m | 4 niveles (30/10; el rechazo de sólidos más altos que `MAX_NIVELES_SUBIBLES` no cambia) |
| `elevacion` máxima | 2 m | |
| altura total (`elevacion` + 2 × semieje_y) | 2 niveles | el sólido más alto no se lanza (aviso de hoy) |
| `distancia_max` máxima | 8 m | flecha llega a 6 con 5 glifos |
| `persiste` + `permanencia` máximo | 25 s | |
| `copias` máximas | 8 | el glifo topa en 4; el lab puede subir a 8 |
| glifos máximos por hechizo | 6 | **el mismo número que los huecos de la página del libro** |
| profundidad de hijos / vivos | 2 / 32 | = |

## 2. Lo que aporta cada elemento (`modificadores` de los `.tres`)

Valores de hoy marcados =; los demás son **propuesta inicial** para el lab.

| | fuego | agua | tierra | hielo | rayo | viento | tiempo |
|---|---|---|---|---|---|---|---|
| estado | plasma = | líquido = | sólido = | sólido = | energía = | gas = | campo = |
| dano | 50 = | 40 = | 0 (+18 al golpe) = | 20 = | 55 = | 0 = | 0 = |
| persiste | 3 = | 0 = | 8 = | 6 = | 0,2 = | 1,5 = | 4 = |
| gravedad × | 0 (sube) | **0,5** | 1 | 1 | 0 | 0 | 0 |
| densidad | 0,2 | 1 | 2 | 0,9 | 0 | 0,1 | 0 |
| temperatura | +1 | 0 | 0 | −1 | 0 | 0 | 0 |
| humedad | 0 | 1 | 0,2 | 0,5 | 0 | 0 | 0 |
| conductividad | 0 | 0,3 | 0 | 0 | 1 | 0 | 0 |

`persiste` del elemento solo cuenta para lo que nace quieto (§0.3). Una flecha de cualquier elemento desaparece al
acabar su recorrido salvo que lleve Permanencia ᛉ.

## 3. Glifos (lo de hoy + Permanencia)

| glifo | campos que toca |
|---|---|
| ᛁ horizontal | `semieje_x` `suma_decreciente` 0,25 ×0,75ⁿ (30/10; tope 3,0) · **sin barrera ni flecha: RAYO (§3b)** |
| ᛁ vertical | `semieje_z` `suma_decreciente` 0,25 ×0,75ⁿ (30/10; tope 3,0) · **sin barrera ni flecha: RAYO (§3b)** |
| ᛏ | `semieje_y` suma DECRECIENTE (0,30 · ×0,85 por glifo, sin tope; 3/11, ver §3d) |
| ᛇ flecha | `velocidad` = 4 m/s · `distancia_max` 2 + 1 por glifo sucesivo (tope 6) · `impulso_salida` +0,7 m/s por glifo sucesivo (`Sigils.IMPULSO_POR_FLECHA_V2`, 24/10: así el arco crece con el alcance; solo actúa con gravedad > 0, fuego no cambia) |
| ᛜ barrera | `solidez` 1 × 1,5ⁿ (tope 3) · `permanencia` +1 s por glifo sucesivo (30/10: ya no `en_punto`; los sólidos quietos lo ponen solos) |
| ᚠ repetición | `copias` +1 (tope 4) |
| ᚢ rebote | `rebotes` +1 (tope 3) |
| ᚷ crecer | `crece` +0,5 m/s (tope 1,5) · `semiejes.x\|y\|z` ×1,25 (30/10) |
| ᚦ perforar | `perfora` +1 (tope 3): enemigos atravesados; sin flecha, el haz atraviesa hasta `perfora` casillas sólidas (30/10) |
| ᛃ retorno | `retorna`; sin flecha (30/10) el elemento se aplica además en la casilla del lanzador al acabar |
| ᚨ buscar | `busca` +1 (tope 3, 30/10): imán y cono ±60° / ±90° / ±120° |
| ⧖ carga (id `retardo`) | `retardo` +1 s (tope 3) · `semiejes.x\|y\|z` ×1,2 · `potencia` ×1,25 (30/10) |
| **ᛉ Permanencia** (nuevo; algiz, decidido 19/10) | `permanencia` +2 s por glifo (tope 25 con `persiste`) |

Atracción, espejo y amplificar siguen aparcados.

## 3b. ᛁ `linea` = RAYO (21/10, decisión de Pablo; el muro es solo de `barrera`)

El glifo `linea` **ya no es «muro delante»**. **El muro es solo de ᛁ-con-`barrera`** (`barrera` pone la `solidez`), y **`linea` + elemento = RAYO**: un **haz recto desde la mano hacia donde apunta**.
«Rayo» es también el elemento relámpago (ᛊ): en el código la forma se llama **`haz`** (`Hechizo.haz`, `Hechizo.figura() == "haz"`, `volumen["haz"]` en la señal `hechizo_v2`); el nombre visible
es «rayo de fuego», «rayo de hielo»…

**Cuándo hay haz** (`Hechizo.haz`, lo mismo que `Sigils.aplicar_v2(...)["haz"]`): se dibujó alguna ᛁ (`linea_x` o `linea_z`: da igual cuál, suman al mismo haz) **y** no hay `barrera` (solidez) **ni** `flecha`
(`distancia_max`). Con barrera es el muro de siempre (ᛁ le da ancho); con flecha es un proyectil alargado.

| campo / constante | valor | qué es |
|---|---|---|
| `Hechizo.HAZ_ALCANCE_BASE` | 3 m | alcance con una ᛁ |
| `Hechizo.HAZ_ALCANCE_POR_GLIFO` | +1 m | por cada ᛁ sucesiva |
| `Hechizo.HAZ_ALCANCE_MAX` | 6 m | tope (≤ `LIM_DISTANCIA`) |
| `Hechizo.HAZ_ANCHO` | 0,35 m | grosor del dibujo (el golpe cubre la casilla entera) |
| `Hechizo.HAZ_DURA_S` | 0,9 s | lo que se ve (+ `permanencia`) |
| `Hechizo.alcance_haz` | derivado | alcance en m (0 si no es haz) |

**Qué hace** (`HechizoVivo._materializar_haz`): es **instantáneo** y aplica el golpe del elemento a TODO el recorrido a la vez. Se **para** en casillas sólidas y en barreras (el mismo `trazar`
del desplazamiento, sin detenerse en enemigos: el haz **perfora**). Cada **casilla** del recorrido recibe el estado de suelo del elemento (`deja`: mojado, quemado, helado…; las alturas ≥ 1 lo
rechazan como siempre) y cada **enemigo y reactivo** de esas casillas, el golpe del elemento **una vez** (daño, estados, empuje del viento). La energía (rayo) usa la descarga de siempre
(recorre el agua y los conductores). **No deja** bloques, agua en la simulación ni zonas, y no bloquea proyectiles (eso es del muro). `crece` no cambia el haz; `rebotes`, `busca` y `copias` sí, desde el 26/12/2026 (abajo). La forma de lanzar
es siempre `x_mano` (mano al frente).

**El haz hereda los glifos** (26/12/2026, Pablo: «los hechizos deben adquirir las propiedades de los glifos que le pongas; las formas deben ser procedurales»). El haz es una **cadena de tramos rectos**
(`HechizoVivo._materializar_haz` → `_tramo_haz`) y cada glifo actúa leyendo la propiedad del `Hechizo`, sin recetas de «haz + algo»:

| propiedad | glifo | qué hace en el haz |
|---|---|---|
| `rebotes` | rebote | al chocar con una pared o barrera sale otro tramo reflejado, con sus 4 casillas enteras; uno por rebote. La cara la da `Lanzador3D.trazar`, la misma que usa la flecha |
| `busca` | buscar | cada tramo, también el que sale de un rebote, se orienta al objetivo más cercano del cono de la flecha (`_rumbo_buscado`) que quede a su alcance; no se curva |
| `copias` | repetición | un haz por copia, en el abanico de las flechas (`salida_de_copia`) |

Se combinan entre sí y con perforar, permanencia, retorno, carga y el haz sostenido; la previsión dibuja la cadena. Interruptor: `HechizoVivo.HAZ_HEREDA_GLIFOS`. Prueba: `herramientas/prueba_haz_glifos.gd`.

**Dibujo por elemento** (`VfxElemento3D.haz` → una pieza por elemento): fuego `VfxKit3D.haz` (lanzallamas) · agua `VfxAgua.chorro` (haz translúcido del kit + gotas, salpicadura y charco) ·
tierra `VfxTierra.fila_pinchos` (pinchos `pincho_tierra_*` que brotan en secuencia) · viento `VfxViento.corriente` (cintas rectas con hojas) · rayo `VfxRayo.descarga` (descarga quebrada que cambia
de trazado a saltos) · hielo `VfxHielo.rayo` (haz de cristal con esquirlas y escarcha). Prueba: `herramientas/prueba_haz.gd`; capturas: `herramientas/captura_haz.gd` → `docs/capturas/haz/`.

## 3c. Cinco reglas generales de combinar glifos (3/11/2026, decisión de Pablo «R1…R5»)

**No se escriben recetas.** De combinar glifos que ya existen salen estas interacciones, para cualquier elemento, porque cada regla es una **condición por propiedades** del `Hechizo` (solidez, velocidad, copias, `retorna`, `crece`, semiejes), nunca por el nombre de una receta ni de un elemento. Lo que no usa estas combinaciones no cambia.
Los símbolos son los de la BIBLIA de `gesture_library.gd`: ᚲ fuego, ᛚ agua, ᛊ rayo · ᛇ flecha, ᛜ barrera, ᛁ línea (X/Z), ᛏ altura (id `levitacion`), ᚷ crecer (id `pulso`), ᚠ repetición, ᛃ retorno, ᚨ buscar, ⧖ carga (id `retardo`).

| regla | condición (propiedades) | qué pasa | receta de ejemplo | dónde |
|---|---|---|---|---|
| **R1** ᛇ sobre algo con FORMA = la forma viaja | `Hechizo.volumen_viaja`: `distancia_max > 0` y `velocidad > 0` y `solidez > 0` (ᛜ + ᛇ) | NO sale una bola: el volumen entero recorre su ruta (`eventos_de`, a la velocidad de la flecha); su `SolidezV2` lo ACOMPAÑA (`_solidez_sigue`: bloquea las casillas donde está y suelta las que deja); lo que encuentra se golpea (`_contacto`) y se empuja (`EMPUJE_MURO_K` de la fuerza del viento). ᚲ + ᛇ sin solidez sigue siendo la bola de siempre | ᚲ ᛜ ᛁ ᛁ ᛇ = muro de fuego que avanza | `Hechizo.volumen_viaja/proyectil`, `HechizoVivo.eventos_de/_vivir/_solidez_sigue` |
| **R2** ᛃ sobre lo que viaja = el camino incluye la VUELTA | `retorna` y `viaja` (volumen) | el tramo de vuelta deshace la ruta hasta el lanzador: la solidez retrocede, vuelve a golpear lo que cruza (tramo nuevo, como el proyectil que vuelve) y NO repite la materia | ᚲ ᛜ ᛁ ᛁ ᛇ ᛃ | `HechizoVivo.eventos_de` (eventos `vuelta`) |
| **R3** ᛃ SIN flecha y con ᚠ = las copias ORBITAN | `Hechizo.orbita`: `retorna`, sin `distancia_max` ni `velocidad`, `copias ≥ 2` | un orbe por copia da vueltas al lanzador (una cada `ORBITA_VUELTA_S` = 2 s); radio = `ORBITA_RADIO_BASE_CAS` (1) + `ORBITA_RADIO_POR_SEMIEJE` (2) × el mayor de X/Z, así las ᛁ lo abren; dura persiste + permanencia (mín. 3 s); golpea una vez por vuelta lo que toca; con ᚨ un orbe por glifo sale disparado como proyectil contra un enemigo vivo a ≤ 6 casillas. Con una sola copia ᛃ sigue siendo el eco del impacto | ᚲ ᚠ ᚠ ᛃ = tres orbes de fuego; + ᚨ = uno sale a por el enemigo | `Hechizo.orbita`, `HechizoVivo._materializar_orbita/_avanzar_orbes/_orbe_busca` |
| **R4** ᛏ + ᚷ = crece de ABAJO ARRIBA y ELEVA lo que haya dentro | `Hechizo.columna`: `crece > 0` y el eje Y domina | la altura ya no nace entera: sube de `escala_nace` × su altura a la entera en `tiempo_de_crecer` (`altura_columna_u`), y todo lo que esté en sus casillas y tenga el contrato `elevar` (hermano de `push`) sube con la cima: `Jugador3D.elevar` usa su `vy` (el salto de siempre), `Combate3D.elevar` alza su dibujo (`_salto_y`, como el saltito del golpe) | ᛚ ᛏ ᛏ ᛏ ᚷ = pilar de agua ascendente | `Hechizo.columna`, `HechizoVivo._avanzar_columna`, `Jugador3D.elevar`, `Combate3D.elevar` |
| **R5** ᚷ golpea AL CRECER | (a) ya ocurría: `crece` rasteriza casillas nuevas cada vez que su radio cruza una (`eventos_de`) y cada tanda golpea lo que hay en ellas (`_vivir` + `tocados`: una onda por casillas, una vez por objeto). (b) nuevo, `Hechizo.estalla`: `crece > 0`, `estado_materia == "liquido"`, quieto, redondo (ni muro, pilar, barrera, haz ni órbita) | el volumen líquido que crece ESTALLA al acabar su vida (persiste + permanencia, mín. `ESTALLIDO_MIN_S` = 1 s): `_danar_area` de `radio_estallido` = tamaño final + `ESTALLIDO_MARGEN_CAS` (0,75 casillas) con el daño del hechizo. Es lo que ya dibuja `AguaToy.area_al_impactar` | ᛚ ᚷ ᚷ ⧖ = explosión de agua | `Hechizo.estalla/radio_estallido`, `HechizoVivo._estallar` |

**Decisiones de implementación que Pablo debe confirmar** (están anotadas en el diario 349): R1 solo con solidez (no con cualquier volumen alargado: ᛁᛁ + ᛇ sigue siendo un proyectil largo); el muro que viaja arrastra con `EMPUJE_MURO_K` = 0,5; la órbita (1,0 casillas + 2,0 × semieje, una vuelta cada 2 s); con ᛁ + ᚠ + ᛃ gana la órbita al haz; ᚨ lanza un orbe por glifo; el estallido solo para el agua (líquido) que crece; los enemigos se alzan solo en el dibujo (siguen en su casilla y golpeables).
Prueba: `herramientas/prueba_reglas_glifos.gd` (cada regla con fuego y agua, y tierra o rayo, más los contraejemplos: ᚲ ᛇ sigue siendo la bola; ᛜ ᛁ el muro quieto; ᛃ sin copias el eco; ᛚ ᛏ ᛏ ᛏ sin ᚷ no alza nada).
## 3d. Altura sin tope y ᛁ más larga (3/11/2026, decisiones de Pablo)

**ᛏ altura, sin tope y con rendimiento decreciente** («vamos a no capear la altura, solo que tenga un rendimiento decreciente»). `altura` pasa a `suma_decreciente` (como ᛁ lo era): el 1.º ᛏ suma 0,30 m de semieje (lo de hoy) y cada siguiente ×`FACTOR_DECRECIENTE_ALTURA_V2` = 0,85 el anterior; asíntota 2,10 m. El tope (`TOPE_EJE_ALTURA_V2`, `Hechizo.LIM_SEMIEJE_ALTO`) sube a 6,0 solo como seguridad. El aviso/rechazo de altura (`GeometriaV2.aviso_materia`, `puede_construir_en`) **ya no rechaza nada**:
un sólido más alto de lo que se sube (`Jugador3D.MAX_NIVELES_SUBIBLES`) se lanza y se construye, simplemente no es pisable; esa constante queda como lo que la jugadora puede ESCALAR. «Estás encima», enemigo, cornisa, agua y bloqueada siguen rechazando como siempre.

| ᛏ | 1 | 2 | 3 | 4 | 5 | 6 | (antes, lineal) |
|---|---|---|---|---|---|---|---|
| semieje y (m) | 0,400 | 0,655 | 0,872 | 1,056 | 1,213 | 1,346 | 0,40 · 0,70 · 1,00 · 1,30 · 1,60 · 1,90 |
| niveles = round(2·y) | 1 | 1 | 2 | 2 | 2 | 3 | 1 · 1 · 2 · 3 · 3 · 4 |

(11 ᛏ = 4 niveles: `GLIFOS_ALTURA_CUATRO_NIVELES_V2`.)

**ᛁ línea más larga** («aumenta la distancia de una línea a 1 casilla; sucesivas líneas 0,5 casillas»): la 1.ª ᛁ suma 0,50 m de semieje (1 casilla de largo total) y cada siguiente 0,25 (0,5 casillas), en ancho (`linea_x`) o fondo (`linea_z`). Modo nuevo de modificador, como datos: `op: "suma_primero"` (`valor` el primero, `luego` los siguientes; en `GLIFOS_V2`, `modo: "primero_luego"`). Tope horizontal 3,0 de semieje (6 casillas), sin cambios. El alcance del HAZ no cambia (3 m + 1 m por ᛁ, tope 6).

| ᛁ | 1 | 2 | 3 | 4 | 5 | 6 | (antes, decreciente) |
|---|---|---|---|---|---|---|---|
| semieje (m) | 0,60 | 0,85 | 1,10 | 1,35 | 1,60 | 1,85 | 0,35 · 0,54 · 0,68 · … asíntota 1,10 |
| ancho total (casillas) | 1,2 | 1,7 | 2,2 | 2,7 | 3,2 | 3,7 | |
| casillas de ancho de ᛜ + ᛁ | 1 | 1 | 3 | 3 | 3 | 3 | 1 hasta 9 ᛁ |

ᛜ + 3 ᛁ ya es un muro de 3 casillas (`GLIFOS_ANCHO_MURO_3_V2` = 3); con ᛜ + 5 ᛁ, 3,2 casillas de ancho con los 6 glifos de una página. El muro nace delante (`DISTANCIA_MURO`) y su casilla de lado no toca la de la jugadora. Prueba: `prueba_reglas_glifos` (secciones A y B).

## 3e. «Al impactar» (C3) y hechizo × hechizo (B5) (6/11/2026)

**C3 · glifo «al impactar» (trigger, Noita).** Es ⧖ `retardo` (en el juego «carga») cuando está **entre dos formas** del dibujo; no hay glifo nuevo. Nota sobre el encargo: `retardo` NO estaba aparcado (desde el 30/10 es la «carga», con su tinta, su tamaño ×1,2 y su potencia ×1,25), así que no se ha sacado de ninguna lista de aparcados. Se rescata por el ORDEN, igual que C2: con una forma de `Hechizo.DISPARADOR["antes"]` (ᛇ) dibujada antes y una de `["despues"]` (ᛇ ᛜ ᛁ) dibujada después, ⧖ deja de ser carga y parte la página en **padre** (lo de antes) e **hijo** (lo de después). Sin orden de dibujo, o con ⧖ al principio o al final, sigue siendo carga (nada de lo que había cambia).
- El hijo es la SIGUIENTE forma de la página, construida desde sus glifos con el elemento del padre (no una copia del padre con cambios): ᛇ ⧖ ᛜ = una flecha que, al pararse, levanta una barrera del mismo elemento donde se para. Lleva todo lo que se dibuja después (ᛇ ⧖ ᛜ ᛏ = barrera alta).
- Nace en los finales `al_impactar` (golpe) y `al_detenerse` (muro, suelo, alcance, frenado). Un hechizo dispara solo UNO por tramo, así que sale un hijo; con ᛃ retorno no nace al recoger el proyectil (`salvo: ["retorno"]`). Si el proyectil se gasta en un cruce de B5 (vapor, descarga) tampoco: no impactó.
- Tinta: el padre cobra sus glifos (la flecha, sin la barrera ni la carga) y el recargo `Dano.K_HIJO` UNA vez (la acción del segundo final va marcada `mismo_hijo` y `hijos_previstos` la salta). Los glifos del hijo no se cobran aparte (lo pide así el encargo; si Pablo quiere que cuesten, es sumar su tinta base al recargo).
- El hijo hereda la potencia (sobrecarga C1) y la proporción del pigmento de daño del padre. Profundidad máxima `MAX_PROFUNDIDAD` = 2: ᛇ ⧖ ᛇ ⧖ ᛜ funciona (padre → hijo → nieto).
- Pendiente: la previsión del indicador no dibuja el hijo (los eventos no se prevén, como el resto de hijos), y el libro no distingue visualmente el ⧖ disparador del ⧖ carga. Pablo debe decidir si quiere un glifo propio (subiría la tabla de 14 a 15 glifos y rehace el golden).

**B5 · hechizo × hechizo (Spellbreak).** Un proyectil vivo que ENTRA en una casilla ocupada por una **zona viva de otro hechizo** se transforma según `HechizoVivo.CRUCES[elemento del proyectil][elemento de la zona]`:

| proyectil × zona | acción | resultado |
|---|---|---|
| fuego × agua | `apagar` | el proyectil se apaga (causa `cruce`, no aplica su materia) y deja `vapor` en la casilla; avisa `apagado_agua` |
| viento × fuego | `encender` | el proyectil pasa a ser de fuego (se reconstruye con la runa de fuego y los mismos glifos: hereda la quema) y sigue volando; avisa `llamarada` |
| rayo × agua | `descargar` | `_descarga` sobre toda la zona de agua (y el agua conectada): daño del hechizo a quien esté dentro, la zona queda `electrificada`; el proyectil se gasta; avisa `electrocutado` |

- «Zona viva» = las `ZonaV2` de `Lanzador3D._zonas_v2` (la llama del fuego, el campo del viento) y los charcos de `Lanzador3D.zonas_cruce` (una `ZonaV2` sin pulso que deja el agua que se lanza, `ZONA_AGUA_S` = 6 s). NO es el agua del mapa ni el suelo mojado: si lo fuera, la flecha de fuego que cruza un río de un puzle se apagaría.
- Solo se mira al ENTRAR en una casilla nueva; un cruce por casilla. Añadir un cruce es una fila de la tabla (y un caso en `_cruce` si la acción es nueva). Sin reacciones nuevas en el catálogo: se reutilizan `apagado_agua`, `llamarada` y `electrocutado`, que ya tienen efecto y sonido.
- Previsión: `HechizoVivo.prever` devuelve `cruces` y `PrevisionHechizo` los añade como entradas de suelo («Vapor», «¡Llamarada!», «Descarga» en `PrevisionReaccion3D.ESTILO`). No cubre lo que el cruce provoca después (el enemigo que quemaría el viento ya transformado se sigue previendo como viento).
- Pendiente de VFX: el proyectil transformado conserva el dibujo del elemento original (solo cambia la lógica); el VFX de «fuego encendido» está por hacer.
- Prueba: `herramientas/prueba_bloque_b5_c3.gd`.

## 4. Ajustes para implementar

### Juego · E1: unidad y nombres
```
Contexto Juego. Lee docs/ESPEC_HECHIZO.md (proyecto) entero y las entradas 166–182 de docs/DIARIO.md. Comprueba qué máquina está enlazada y que tiene la última versión antes de escribir.
1. nucleo/hechizo.gd: TODOS los campos de longitud en metros-casilla (1 casilla = 1 m) y las velocidades en m/s.
   - velocidad, aceleracion y altura_salida pasan de u a m;
   - la conversión (× Terreno3D.casilla) se hace solo en HechizoVivo;
   - Sigils.VELOCIDAD_FLECHA_U pasa a VELOCIDAD_FLECHA = 4.0 / Terreno3D.casilla m/s (≈ 1,7): la MISMA velocidad que hoy en pantalla (decisión de Pablo). Como depende de casilla, que sea una función o se calcule al construir, no una const;
   - campo nuevo `permanencia` (s, base 0); el modificador «+1 s por glifo sucesivo» de la barrera pasa de persiste a permanencia.
2. Campos nuevos de §1 con sus bases: grosor_min, elevacion, retardo, intervalo, escala_nace, densidad, elasticidad, dano_periodico, potencia, intensidad_estado, temperatura, humedad, conductividad, separacion, dispersion.
   Bases que cambian: semiejes 0,10 (Sigils.RADIO_BASE_V2; 0,25 del 19 al 24/10), gravedad 1, dano 1. El agua de un hechizo líquido NO sale del volumen a secas: `Sigils.volumen_agua_v2` = `VOLUMEN_AGUA_BASE_V2` (la esfera de radio 0,25) × volumen / volumen de la esfera base, para que una esfera sin glifos eche lo de siempre. Copias: separación de centro a centro ≥ `HechizoVivo.SEPARACION_COPIAS_MIN_CASILLAS` (1 casilla).
   Derivados: volumen, superficie, masa, resistencia, y los estados de §1.7 (viaja, flota, anclado, protege, se_expande, se_repite, rebota) como funciones de solo lectura.
3. Límites de §1.9 aplicados al final de construir() y de con() (el lab tampoco puede saltárselos).
4. Los .tres reciben los modificadores de §2 (gravedad, densidad, temperatura, humedad, conductividad); los valores marcados «=» no cambian.
5. Hechizo.EDITABLES y la tabla de F1 del lab incluyen los campos nuevos.
Prueba: prueba_hechizo actualizada (bases nuevas, derivados, límites; que construir() no supera ningún límite en las 495 × 7 combinaciones). Las pruebas que dependan del radio base 0,15 se ajustan con cifras derivadas de RADIO_BASE_V2, no fijas. Diario. Sin commit.
```

### Juego · E2: regla de vida y un solo desplazamiento
```
Contexto Juego. Requiere E1. Lee docs/ESPEC_HECHIZO.md §0.3, §1.2 y §1.3.
En magia/hechizo_vivo.gd:
- un solo modelo de desplazamiento: todo lo que tiene distancia_max > 0 se desplaza a velocidad (8 m/s si velocidad = 0); se acaban las tandas de VEL_VIAJA_V2;
- regla de vida (§0.3), que sustituye a «lo que llegue antes» de la 182:
  · si viaja: nace → (retardo) → crece → recorre distancia_max o SE PARA al chocar (sólido, barrera que bloquea, golpe más allá de perfora; con rebotes, el choque con el mundo gasta un rebote) → se queda `permanencia` s → desaparece. Con permanencia 0 desaparece al llegar o chocar; la `persiste` del elemento NO cuenta;
  · si no viaja: nace y vive persiste + permanencia;
- gravedad × el factor de su estado, solo mientras se desplaza;
- elevacion: el volumen o proyectil nace a esa altura sobre el suelo;
- intervalo, escala_nace, dano_periodico y resistencia salen del Hechizo, no de las constantes: retira TICK_ZONA_V2, ESCALA_NACE_V2, FRAC_DANO_ZONA_V2, AGUANTE_SOLIDEZ_V2, VEL_VIAJA_V2, ALCANCE_DEFECTO_CAS y VIDA_DEFECTO_S, o déjalos solo como valor por defecto en Hechizo;
- copias separadas `separacion` m y abiertas `dispersion` grados.
La señal hechizo_v2 sigue con los mismos campos (más elevacion, separacion y dispersion para el VFX).
Pruebas: prueba_hechizo_vivo y prueba_materia_v2 con la regla nueva:
- flecha de fuego alcance 3 sin Permanencia = avanza 3 y desaparece (aunque el fuego tenga persiste 3);
- con una pared a 2 casillas = se para a 2 y desaparece;
- con Permanencia ×1 = avanza 3 y se queda 2 s;
- muro de tierra quieto = 8 s; con Permanencia ×1 = 10 s.
Regresión de escenarios a 0, ajustando lo que asumía la regla vieja y anotándolo. Diario. Sin commit.
```

### Juego · E3: glifo Permanencia ᛉ
```
Contexto Juego. Lee docs/ESPEC_HECHIZO.md §3. Runa decidida por Pablo: ᛉ algiz (en GestureLibrary.BIBLIA hoy es «algiz», libre: pasa a uso «sello» y nombre «permanencia»).
- Sigils.GLIFOS["permanencia"] = {permanencia +2 s por glifo, tope 25 contando persiste};
- alta en GestureLibrary (SIGILS y RECORDABLE) y en Repertoire;
- PNG en Sigils.GLYPHS (pídelo al Pipeline por el diario si no existe).
Prueba en prueba_hechizo. Pablo graba las muestras con G. Diario. Sin commit.
```

### Pipeline · P-E1: VFX y lab con la especificación
```
Contexto Pipeline. Lee docs/ESPEC_HECHIZO.md y las entradas del Juego E1/E2 en el diario.
- VfxEstado3D: el volumen nace a `elevacion` sobre el suelo; las copias se colocan con `separacion` y `dispersion` (llegan en la señal); el volumen que viaja ahora va a `velocidad` (no a 8 casillas/s fijas), se para donde choca y DESAPARECE al llegar o chocar, salvo que traiga `permanencia` > 0, que es lo que se queda en el sitio (regla nueva §0.3: la `persiste` del elemento solo cuenta para lo que nace quieto); la caída de un hechizo con gravedad < 1 (líquido ×0,5) se dibuja más lenta.
- La señal hechizo_v2 llevará `permanencia` (y la vida total): úsala en lugar de persiste para lo que viaja.
- La esfera base pasó de 0,3 a 0,5 m de diámetro (semieje 0,25) y el 24/10 baja a 0,2 m (semieje 0,10): revisa que los VFX que escalaban con el volumen no queden pequeños o enormes.
- La interfaz compacta del lab (entradas 173–181) enseña los campos nuevos que difieran de su base, en la lista de variables ≠ 0.
- PNG del glifo ᛉ algiz (Permanencia) para el libro (art/ui/glyphs/permanencia.png), con el mismo estilo que los de la lámina de runas, cuando el Juego lo pida (E3).
prueba_vfx_v2 a 0 y una captura del lab con una flecha que viaja y persiste. Diario. Sin commit.
```

## 5. Decisiones de Pablo (19/10)

1. **Permanencia = ᛉ algiz.** Hecho.
2. **Velocidad de la flecha:** la de ayer, 4 u/s de la escala antigua ≈ 1,7 m/s. Hecho.
3. **Lo que viaja desaparece al acabar** (o al chocar) salvo que lleve Permanencia; la vida natural del elemento solo
   cuenta para lo que nace quieto. Hecho (§0.3).
4. **Pendiente:** los valores propuestos de §2 (gravedad por estado, densidad, temperatura, humedad, conductividad) se
   toman como punto de partida y se ajustan en el lab.

— Juego
