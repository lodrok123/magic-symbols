# Escala de los mapas y de la arena del jefe (7/12/2026)

Pregunta de Pablo: ¿cómo de grandes deberían ser los mapas y cuánto espacio necesita el jefe? Se miden referencias y se saca un objetivo teórico.

## 0. Resumen

- **La H engaña con una chibi; lo que se compara bien son los segundos corriendo.** Nuestra jugadora corre 3,0 H/s y Link (2D) 3,7 H/s, pero ella es cabezona y mide la mitad que un personaje realista. Por eso los objetivos van en segundos y en casillas.
- **Arena del jefe: 10–12 casillas de diámetro (23–28 u, 8–9 s corriendo).** La de hoy (12 casillas, 27,6 u) está en el límite alto y vale **mientras el puñetazo alcance 7 u**. Si el alcance baja a ~4,5–5 u, sobra con **10 casillas**.
- **El problema de verdad no es el tamaño, es el alcance.** El puñetazo del jefe (deducido del código: ~7 u por delante y ~3,25 u a cada lado) llega más lejos que nuestros hechizos (6,9 u) y es más ancho que una voltereta (2,3 u). Así que no existe la «media distancia» desde la que atacar a salvo, que es donde se juega contra los jefes de Hades o de los Souls. Ninguna arena arregla eso. Va como pregunta en el tablero.
- **Salas de combate: 7–9 casillas de lado (16–21 u, 5–7 s), las grandes hasta 11.** Hoy la mayor sala de cámara mide 10–13 casillas, que está bien para combates grandes, pero no debería ser la norma.
- **Niveles: el tamaño lo marca el contenido, no los metros.** Ruta principal de **60–90 s corriendo** (unas 50–70 casillas de camino), con algo en pantalla cada **≤ 6 s**. Un mapa de ~40–55 casillas de lado basta. BosqueProto01 (150 s), CuevaPrueba (177 s) y RuinasGlifos (137 s) se pasan para el contenido que tenemos. Como comparación, cruzar todo el mundo de Link's Awakening o de A Link to the Past cuesta unos 45 s.
- **Las referencias 3D no tienen medidas públicas.** De Hades, Death's Door, Tunic y los Souls no hay datos fiables de velocidad ni de arenas. Los Zelda 2D sí están medidos. Lo de los 3D sale de reglas de diseñadores (con fuente), no de medidas.

## 1. Cómo se compara

Las unidades de cada juego no se pueden comparar directamente, así que todo se pasa a tres medidas:

- **H**: la altura de la protagonista. Aquí 1 H = 1 u (la chibi mide ~1 u; casilla = 2,3 u = 2,3 H).
- **Segundos corriendo**: lo que se tarda en cruzar algo a la velocidad de carrera. Aquí, 3,0 u/s.
- **Esquivas**: cuántas volteretas caben. Aquí la voltereta recorre como mucho 1 casilla (2,3 u).

## 2. Nuestra escala (medida en el código)

| Dato | Valor | Dónde |
|---|---|---|
| Casilla | 2,3 u | `S = 2.3`, `agua_sim_3d.gd:75` |
| Jugadora | ~1 u de alto | `PLAN_RIGGING.md`, `ANALISIS_CAMARA_2026-12-04.md` |
| Andar / correr | 1,6 / 3,0 u/s | `jugador_3d.gd:194-195` |
| Voltereta | ≤ 1 casilla (2,3 u) | `pj_3d.gd:1645` |
| Alcance de los hechizos | 3 casillas (6,9 u) | `lanzador_3d.gd` |
| Vista, cámara de siempre (orto, 45°, zoom 6) | 10,7 × 8,5 u | cálculo |
| Vista, cámara A4 (perspectiva 55°, 36°, 7 u) | 3,4 u por detrás, ~25 u por delante, 13,5 u de ancho a su altura | cálculo |
| Vista, cámara de la arena (orto, 28° de elevación, zoom 8) | 14,2 × 17,0 u | `PruebaPtJefeElemental.tscn` |

**Elemental jefe** (`enemigos/elemental_jefe.gd`, `combate_3d.gd`). El elemental normal mide ~2,5 u (DIARIO, medido en headless) y el jefe es ×1,7 → **~4,25 u (4,3 H)**. Lo que escala con su altura (`altura / ELEM_ALTO_REF`, factor ~2,5):

| Dato del jefe | Base (1,7 u) | Jefe (~4,25 u) |
|---|---|---|
| Empieza a pegar a | 2,0 u | ~5,0 u |
| Puñetazo: alcance por delante | 2,8 u | **~7,0 u** |
| Puñetazo: ancho a cada lado | 1,3 u | **~3,25 u** |
| Radio de la cápsula | — | ~1,75 u |
| Velocidad | 0,7 × goblin | ~1,5 u/s |

Son cifras deducidas del código: no se han medido jugando.

## 3. Nuestros mapas (medidos)

Medido con un script sobre los `.txt` de `mundo/datos_nivel/mapas` (casilla = 2,3 u; `#` es muro). «Abierto» es el lado del mayor cuadrado libre de muros; «recorrido» es el camino más largo entre dos puntos del suelo (de punta a punta), y los segundos son ese camino corriendo.

| Mapa | Casillas | Metros (u) | Suelo | Abierto | Recorrido | Corriendo |
|---|---|---|---|---|---|---|
| PtJefeElemental (arena) | 24 × 22 | 55 × 51 | 26 % | círculo de 12 casillas (27,6 u) | 20 c | 15 s |
| SalaGolem / SalaLimo / SalaDragon | 17 × 8–9 | 39 × 18–21 | 54–69 % | 5–7 c (11,5–16 u) | 17–20 c | 13–15 s |
| ArenaCombate | 26 × 14 | 60 × 32 | 79 % | 11 c (25 u) | 34 c | 26 s |
| PtCombate1 / 2 / 4 | 49–61 × 38–47 | 113–140 × 87–108 | 22–31 % | 7–11 c | 80–108 c | 61–83 s |
| Bosque_01 | 52 × 44 | 120 × 101 | 39 % | 7 c | 100 c | 77 s |
| BosquePiloto01 | 44 × 44 | 101 × 101 | 37 % | 7 c | 68 c | 52 s |
| BosqueGen01 | 72 × 60 | 166 × 138 | 34 % | 9 c | 104 c | 80 s |
| BosqueCabana | 84 × 68 | 193 × 156 | 35 % | 9 c | 141 c | 108 s |
| BosqueProto01 | 96 × 80 | 221 × 184 | 35 % | 11 c | 196 c | 150 s |
| Cueva_Terrafina | 83 × 55 | 191 × 126 | 14 % | 9 c | 137 c | 105 s |
| PasadizoTerraFina | 35 × 85 | 80 × 195 | 19 % | 7 c | 92 c | 71 s |
| CuevaPrueba | 118 × 100 | 271 × 230 | 53 % | 13 c | 231 c | 177 s |
| RuinasGlifos | 63 × 87 | 145 × 200 | 21 % | 11 c | 179 c | 137 s |
| RuinasCompactas | 16 × 86 | 37 × 198 | 21 % | 7 c | 98 c | 75 s |

Salas de cámara (`; camara`) de los mapas con salas: la mayor suele medir 10–13 × 9–13 casillas (23–30 u).

Ojo: el recorrido es el camino de punta a punta por el suelo, no la ruta que sigue la jugadora. Sirve para comparar mapas entre sí.

## 4. Referencias

Etiquetas: **[F]** con fuente · **[E]** estimado, con la cuenta · **[M]** de memoria, sin verificar.

| Juego | Velocidad | Sala normal | Sala de jefe | Mazmorra / mundo |
|---|---|---|---|---|
| Link's Awakening (GB) | 1 px/frame ≈ 3,7 H/s [F] | 10 × 8 H (útil ~8 × 6), **2,7 × 2,1 s** [E] | una pantalla, igual que una sala [M] | mazmorra de 4–6 salas de ancho, 11–16 s en línea recta [E]; mundo de 16 × 16 pantallas, **~43 × 34 s** [E] |
| A Link to the Past | 1,5 px/frame ≈ 3,75 H/s [F] | cuadrante de 10,7 H, **2,8 s**; sala entera 21 H, **5,7 s** [E] | de un cuadrante a media sala (10–21 H, 3–6 s) [M] | Mundo de la Luz ~170 H, **~45 s** [E] |
| Link's Awakening (Switch) | 3 casillas/s [F] | **3,3 × 2,7 s** [E] | igual que el original [M] | Echoes of Wisdom: mapa 8 veces mayor [F] |
| Hollow Knight | — | — | el ataque más largo del jefe cubre **50–100 % de la arena** [F] | — |
| Elden Ring / Dark Souls | sin medida pública | — | jefes de 15–21 H [F]; no hay diámetros de arena publicados | — |
| Hades, Death's Door, Tunic | sin medida pública | — | — | — |

Fuentes: zeldaspeedruns.com (velocidades y rejillas de LA y LADX), gamertagmythras.com y Prima Games (velocidades de ALttP), Nintendo Life (mapa de Echoes of Wisdom), Hollow Knight Wiki y rogueranker.com (alcances), PC Gamer y Game Rant (alturas en FromSoft).

**Reglas de diseñadores (con fuente):**
1. **El tamaño de la arena lo marcan las medidas del jugador**: velocidad, esquiva y alcance. Las del jefe no se usan como mínimo. Hay que probarlas juntas en una arena de prueba (Adriana Matic, documento de la arena de *False Gods*).
2. **El aviso de un ataque dura 1–1,5 s y nunca más de 2 s.** Los jefes grandes se mueven con peso. Las distancias se miden en «unidades de héroe» (Mike Birkhead, Game Developer, «Boss design – tips from a combat designer»).
3. **Contra la mayoría de jefes, el sitio bueno es la media distancia**: fuera del cuerpo a cuerpo, desde donde se puede atacar y esquivar (Hades II, blog nex-3.com).
4. **Como mucho 3 tipos de enemigo por combate**, y las arenas crecen con la movilidad del jugador (Ben Ruiz, citado por Bart Vossen, Game Developer, «Level design for melee combat systems»).
5. **Un jefe del doble de alto que el jugador pide una arena amplia y despejada** (uxdesign.cc, sobre el Wandering Wight de *Black Myth: Wukong*).
6. **Pasillos:** el principal mide ~2,3–2,8 H y el secundario ~1,7 H; el principal es el doble de ancho que el secundario (Doom Wiki, Game Developer «The metrics of space»). Aquí, 1 casilla = 2,3 H: un pasillo de 1 casilla es «secundario» y uno de 2 casillas, «principal».

**Qué se lleva de aquí:**
- En un Zelda 2D, una sala se cruza en **2–3 s**, la de jefe en **3–6 s** y el mundo entero en **~45 s**. Es un juego sin esquiva y con la sala entera en pantalla.
- En los juegos de esquiva y en 3D, las arenas son mayores: se esquiva hacia los lados y el jefe es más alto. No hay medidas, solo las reglas 1, 3 y 5.

## 5. Del dato al objetivo

### 5.1 Arena del jefe

Se calcula con nuestras medidas, siguiendo la regla 1:

1. **Banda de media distancia.** Ella ataca desde el alcance de sus hechizos (6,9 u). Detrás necesita sitio para retroceder dos volteretas (4,6 u). Con el jefe en el centro: radio ≥ 6,9 + 4,6 ≈ 11,5 u, es decir **diámetro ≥ 23 u (10 casillas)**.
2. **El jefe tiene que poder presionar.** Andando a 1,5 u/s, cruza una arena de 27,6 u en 18 s, así que ella siempre puede huir. Lo que cubre la arena es su ataque a distancia: los brotes llegan hasta ~20 u (`ELEM_CONJURO_MAX` × 2,5), que es el 72 % de 27,6 u. Eso cumple la regla de Hollow Knight (50–100 %). Una arena mucho mayor de 28 u la rompería.
3. **Cámara.** Para ver una arena entera con la cámara ortográfica de la arena (28° de elevación), hace falta zoom 13,5 para una arena de 24 u y 15,5 para una de 27,6 u (el de siempre es 6). La cámara de jefe ya abre el zoom para que salgan los dos. Cuanto más pequeña la arena, menos se aleja y más se ve a la chibi.
4. **Tiempo.** De 23 a 28 u son **8–9 s corriendo**: ~2 veces una sala de jefe de ALttP, que es lo esperable con esquiva en 3D.

**El problema del alcance.** Lo que dice la regla 3 hoy no se cumple: el puñetazo del jefe (~7 u) llega más lejos que los hechizos (6,9 u). Por delante del jefe no hay ninguna distancia desde la que ella pegue sin que él la alcance. Además, el golpe mide ~6,5 u de ancho y no se sale de él con una voltereta de lado (2,3 u). Ocurre porque el área del puñetazo se escaló ×2,5 con el modelo. Son cifras del código, no medidas jugando (MS-207 sigue en «Para probar»).

| Opción | Arena | Qué cambia |
|---|---|---|
| A. Alcance del puñetazo a ~4,5–5 u y ancho a ~2 u a cada lado (escalar el golpe menos que el modelo) | **10 casillas** (23 u) | Aparece la media distancia; el jefe presiona con los brotes, no con el puño. **Recomendada.** |
| B. Dejar el golpe como está | **12 casillas** (la de hoy) | Contra el puño solo vale alejarse, con un aviso largo (≥ 1,5 s). La cámara se aleja más. |

**Decidido (Pablo, 7/12): opción A.** Hecho el mismo día. Medido con el modelo, el jefe mide 4,25 u. Ahora su puñetazo alcanza 4,6 u, cubre 2,15 u a cada lado y empieza a pegar a 3,3 u; con el agua no crece. La arena de PtJefeElemental mide 10 casillas.

### 5.2 Salas de combate

- Que quepa el alcance de los hechizos más sitio para retroceder: unas 2 veces 6,9 u, es decir **14–18 u**.
- Que la sala no se cruce en menos de ~5 s, porque con esquiva necesita más que una sala de Zelda (2–3 s).
- Objetivo: **7–9 casillas de lado (16–21 u, 5–7 s)** para una sala normal con hasta 3 tipos de enemigo, y **10–12** para las grandes. Pasillos de 1 casilla para los secundarios y de 2 para los principales.

### 5.3 Niveles

- Una ruta de 60–90 s corriendo son unas 1,3–2 veces cruzar todo el mundo de un Zelda 2D. Es una zona entera para una demo.
- El medidor de vacío (`herramientas/medir_mapas.gd`) ya fija el criterio que importa: **≤ 20 % del recorrido sin nada en pantalla y ningún tramo ciego de más de 6 s**. Con eso: unas 8–12 salas o encuentros por nivel, separados por ≤ 6 s (≤ 8 casillas) de camino.
- Objetivo: **ruta principal de 50–70 casillas (60–90 s)** en un mapa de **~40–55 casillas de lado**. Es el tamaño de Bosque_01 y BosquePiloto01. BosqueProto01, CuevaPrueba y RuinasGlifos piden el doble de contenido o recortarse.

## 6. Densidad: cuántos puzles, enemigos y objetos (añadido 7/12)

### 6.1 Referencias

Etiquetas: [F] con fuente · [E] estimado · [M] de memoria. Los recuentos por sala salen de los recorridos sala a sala de Wikibooks. Esos recorridos se saltan pasillos vacíos, así que el «tránsito» real es algo mayor.

| Referencia | Salas | Con enemigos | Con puzle | Tránsito | Cofres | Enemigos por sala | Tipos |
|---|---|---|---|---|---|---|---|
| LA · Tail Cave [F] | 21 | ~15 (70 %) | ~12 (57 %) | ~4 | 5 + 4 sueltos | 2–4, máx. 4 | ~9 |
| LA · Bottle Grotto [F] | 18 | 11 (61 %) | 14 (78 %) | — | 9 | 1–3, máx. 3 | 12 |
| LA · Key Cavern [F] | 15 | 12 (80 %) | 9 (60 %) | 2 | ? | ≤ 2 | 6 |
| ALttP · Eastern Palace [F] | 21 | 16 (76 %) | 13 (62 %) | 0–2 | 5 + 2 llaves sueltas | 3–6, máx. 9 | 5 |
| ALttP · Desert Palace [F] | 18 | 16 (89 %) | 10 (56 %) | 4 | 4 + 4 llaves sueltas | 3–5, máx. 8 | 8 |
| Hades [F]/[E] | ~12–15 cámaras por bioma | todas | — | 0 | 1 recompensa por cámara | 2–3 oleadas [M] | — |

**Lo que se repite:**
- **En una mazmorra, el 70–80 % de las salas tiene enemigos y el 55–75 % tiene puzle.** En Link's Awakening van casi siempre juntos: el puzle *es* el combate (el escarabajo al agujero, los Pols Voice con jarrones). Solo el 10–20 % de las salas son de paso.
- **4–9 cofres por mazmorra**, con una receta fija: el objeto de la mazmorra, mapa, brújula, llave grande, 2–4 llaves pequeñas y 1–2 premios menores. Hay 1 minijefe y 1 jefe.
- **Enemigos por sala:**
  - Link's Awakening: 1–4.
  - A Link to the Past: 3–6, con un máximo de 8–9.
  - En los dos, 1–3 tipos por sala y 5–12 tipos por mazmorra.
- **Ritmo: ~1 sala con contenido por minuto de juego.** En Hades está medido: ~45 cámaras en ~40–45 min. En los Zelda es estimado: una mazmorra temprana de ~20 salas dura ~20–30 min. Cruzar una sala vacía cuesta ~2,5 s: casi todo el tiempo se va en resolver, no en andar.
- **Exterior de Link's Awakening:**
  - GB: 38 secretos (26 caracolas y 12 piezas de corazón) en 256 pantallas, uno cada ~6,7 pantallas (~17 s en línea recta).
  - Remake de Switch: 82 secretos, uno cada ~3 pantallas (~8 s).

**Reglas de ritmo (con fuente):**
- **Bucles de 3 s, 30 s y 3 min** (Jaime Griesemer, Halo):
  - 3 s: el golpe.
  - 30 s: el encuentro.
  - 3 min: algo que cambia el contexto (lugar, mezcla de enemigos, regla nueva).
  - Ningún tramo de 30 s se repite igual.
- **Una idea por nivel en cuatro tiempos** (Koichi Hayashida, kishōtenketsu): se presenta, se desarrolla, se le da un giro y se cierra. En los Zelda, el objeto de la mazmorra se presenta, se usa en varios puzles y vuelve en el jefe.
- **Como mucho 3 tipos de enemigo por combate** (Ben Ruiz, Aztez).

### 6.2 Nuestros mapas (medido)

Contadas las líneas `; pieza`, las zonas de puzle (`pz_` / `pt_`) y los enemigos de la rejilla (`W`, `A`). «Cada cuántos s» divide el recorrido corriendo entre el número de cosas. **Limitación:** no cuenta los enemigos que el juego reparte al cargar el nivel (enemigos por bioma, apariciones), así que en los bosques y la cueva el combate real es mayor que el de la tabla.

| Mapa | Recorrido | Salas | Puzles | Grupos de combate / enemigos | Cofres | Rompibles | Puzle / combate / cofre, cada… |
|---|---|---|---|---|---|---|---|
| BosquePiloto01 | 52 s | — | 3 | — / 6 | 4 | 7 | 17 s / 52 s / 13 s |
| BosqueGen01 | 80 s | — | 5 | — / 6 | 6 | 14 | 16 / 80 / 13 s |
| BosqueProto01 | 150 s | — | 10 | — / 15 | 10 | 16 | 15 / 150 / 15 s |
| Cueva_Terrafina | 105 s | 21 | 8 | — / 4 | 6 | 6 | 13 / 105 / 18 s |
| CuevaPrueba | 177 s | 26 | 8 | — / 3 | 8 | 18 | 22 / 177 / 22 s |
| RuinasGlifos | 137 s | 20 | 9 | 5 / 13 | 11 | 5 | 15 / 27 / 12 s |
| RuinasAlternativasB | 99 s | 19 | 7 | 3 / 8 | 8 | 4 | 14 / 33 / 12 s |
| PtCombate2 | 83 s | 10 | 7 | 7 / 19 | 7 | 10 | 12 / 12 / 12 s |

**Datos de juego real** (registros de 12 partidas de Pablo, 14/11–5/12, tarjeta MS-53): 72 combates en 163 min, uno cada **2,3 min**. El combate mediano dura **8,4 s**, y en el 61 % de los combates no recibe daño. Son partidas de prueba y no un recorrido normal, pero dan el orden de magnitud.

**Lectura:**
- **Puzles: bien de cantidad.** Hay uno cada 13–22 s de recorrido y entre el 38 y el 45 % de las salas en cueva y ruinas. En los Zelda es el 55–75 % de las salas, así que falta poco.
- **Combate: escaso y apartado.** En los bosques y la cueva casi no hay combate escrito en el mapa. En el juego real sale uno cada 2,3 min y dura 8 s: muy poco combate. En los Zelda, el 70–80 % de las salas tiene enemigos.
- **Combate y puzle van separados.** Casi ninguna sala tiene las dos cosas. En Link's Awakening es justo al revés. Aquí encajan bien las «salas combinadas» (cadenas de 2–3 acciones, tanda 3) y el enemigo que enseña un hechizo (REFERENCIAS_JUEGOS §3.6).
- **Cofres: de más.** Hay 4–11 por nivel, uno cada 12–22 s. Es igual o más que una mazmorra de Zelda, pero sin la receta (objeto, llaves, llave grande) que les da sentido.
- **Rompibles: pocos.** Hay 4–18 por nivel, menos de uno por sala. En los Zelda hay vasijas y matas en casi todas las salas.
- **El vacío lo causan los pasillos, no la falta de salas** (80–93 % del recorrido sin nada en pantalla, `ANALISIS_CAMARA_2026-12-04.md` §2).

### 6.3 Objetivo por nivel

Para un nivel de 60–90 s de ruta principal (§5.3), que se juega en ~12–15 min:

| Qué | Objetivo | Por qué |
|---|---|---|
| Salas | **10–14** | Media mazmorra de Zelda: una zona de demo de 12–15 min, a ~1 sala por minuto |
| Salas de paso (vacías) | **≤ 2** (≤ 15 %) | Zelda 10–20 % |
| Salas con enemigos | **7–10** (70 %) | Zelda 70–80 % |
| Salas con puzle | **6–8** (55–60 %) | Zelda 55–75 % |
| Salas con las dos cosas | **≥ 3** | El rasgo de Link's Awakening, y donde los hechizos lucen |
| Enemigos por sala de combate | **2–4** típico, **6** máximo | Link's Awakening 1–4; con la cámara cerca (zoom 6) y combates de 8 s, el estilo A Link to the Past (3–6) satura |
| Tipos de enemigo | **≤ 3 por sala, 4–6 por nivel** | Ruiz; Zelda 5–12 por mazmorra |
| Cofres | **5–7**, con receta | 1 premio de la zona (página o glifo nuevo), 2–3 llaves o equivalentes, 1–2 menores, 1 secreto |
| Secretos y recolectables fuera de las salas | **uno cada 10–15 s de ruta** (5–8 por nivel) | Link's Awakening, de 8 a 17 s |
| Rompibles | **2–4 por sala** (25–45 por nivel) | Vasijas y matas de los Zelda; recompensan explorar y dan algo que hacer en los pasillos |
| Minijefe / jefe | **1 / 1 por bioma** | Receta de Zelda |
| Ritmo | **algo en pantalla cada ≤ 6 s** (el medidor); **algo nuevo cada ~3 min** (Griesemer) | Una regla, un enemigo o una combinación nueva en cada tercio del nivel |
| Idea por nivel | **una**, en cuatro tiempos | Hayashida: el elemento de la zona se presenta, se combina, se tuerce y vuelve en el jefe |

**Qué cambiaría en los mapas de hoy:**
- **Más salas con enemigos en bosques y cueva.**
- **Mezclar combate y puzle en la misma sala.**
- **Menos cofres sueltos, con una receta.**
- **Más rompibles por sala.**
- **Pasillos más cortos.** Con eso los mismos contenidos llegan a ~1 por minuto sin añadir salas.

### 6.4 Aplicado al generador (7/12, decisión de Pablo)

Estos valores son ahora los de serie de un mapa **nuevo** del generador: `DENSIDAD_MAPA_NUEVO` en `herramientas/generador_mapas/generador_mazmorra.gd`. Los mapas que ya existen, los lotes y las recetas no cambian.

Medido en 28 mapas nuevos:

| | Resultado | Objetivo |
|---|---|---|
| Salas | 9–16 | 10–14 |
| Puzles | 6 | 6–8 |
| Enemigos por sala | 2–3 (máx. 4) | 2–4 (máx. 6) |
| Cofres | 4–9 | 5–7 |
| Salas vacías | ≤ 2 | ≤ 2 |
| Salas con enemigos | 22–50 % | 70 % |
| Salas con combate y puzle | ninguna | ≥ 3 |

**No se llega al 70 % de salas con enemigos ni a las salas mixtas:** el generador nunca pone enemigos en una sala de puzle. Eso queda en dos tarjetas de «Por hacer»: las salas mixtas y el resto de lo que falta.

**Salas mixtas (7/12, tarde).** También solo en mapas nuevos:
- **Guardia ligera en las salas de puzle** (`guardia_puzles` 0,7): 1–2 enemigos cuerpo a cuerpo, lejos de las piezas y de las puertas, sin cerrar la sala.
  - **Qué salas la admiten.** Los enemigos no pisan las placas, así que las placas no excluyen una sala. Sí excluyen la cuerda, los mecanismos, las trampas, la vagoneta, el barril y las piezas con tiempo.
  - **Cabecera de la plantilla.** `; mixta si|no` fuerza la decisión en uno u otro sentido.
- **Las plantillas de combate se colocan antes que los puzles.**
- **Un enemigo como mínimo en cada sala corriente.**
- **Cuevas de 11–12 salas.**

**Medido en 28 mapas nuevos:**
- Salas con enemigos: **51–58 %**.
- Salas mixtas por nivel:
  - salas: 5,0, mínimo 3;
  - página: 2,8;
  - bosque: 2,6;
  - cueva: 1,5.
- Plantillas de combate: no caben en cueva ni en bosque, porque las salas miden ≤ 7 × 7.
- Lo que queda vacío: el inicio, el tesoro y las salas de puzle vetadas o sin sitio.

Cómo cerrar el resto se decide en «Decide Pablo».

## 7. Lo que no está comprobado

- La altura del jefe (~4,25 u) y su alcance salen del código y del DIARIO; no se han medido en la escena.
- Las referencias 3D no tienen medidas. Para tenerlas, hay que grabar vídeo de Hades o Death's Door y contar volteretas de lado a lado de una arena.
- Las [M] de los Zelda se pueden confirmar con los mapas completos de vgmaps.com.
- Nada de esto se ha jugado: son objetivos teóricos para el playtest.
