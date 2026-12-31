# Estados del suelo y de los personajes: contrato de reglas

Lo que cada elemento le hace al suelo, al agua, a la hierba, a los objetos y a los personajes. **Si este documento y el código difieren, manda el código y se corrige esto.** Última comprobación contra el código: 31/12/2026.

| qué | dónde vive |
|---|---|
| estados por casilla, transiciones, relojes, materiales | `mundo/estados_suelo_3d.gd` (`EstadosSuelo3D`), el **único dueño** |
| qué acción manda cada elemento y a cuántas casillas | `mundo/reacciones_suelo_3d.gd` (`ReaccionesSuelo3D`) |
| agua, hielo sobre agua y evaporación | `mundo/reacciones_agua_3d.gd` y `mundo/agua_sim_3d.gd` |
| hierba e incendio | autómata `_hf` de `presentacion/prueba_test2.gd` |
| objetos que arden | `objetos/objetos_3d.gd` (`Reactivo3D`) |
| estados de los enemigos | `enemigos/combate_3d.gd` |
| estados de la jugadora | `jugador/jugador_3d.gd` |

La entrada es siempre una `AccionElemental` por `Mundo3D.aplicar_accion`: el mundo recibe «agua en este punto», no «el hechizo de la jugadora». Los números de los apartados siguen siendo los que cita el código.

## 1. Quién reacciona a qué

### 1.1 Suelo

Las reglas son la tabla `EstadosSuelo3D.TRANSICIONES` (gana la primera fila que encaje):

| llega | la casilla está | pasa |
|---|---|---|
| agua | pegajosa | lava lo pegajoso y queda mojada |
| agua | helada | nada |
| agua | mojada | **se hiela** |
| agua | quemada | mojada + vapor (la quemada sigue hasta su reloj) |
| agua | otra | mojada |
| hielo | cualquiera | helada (quita la mojada) |
| fuego | helada | mojada + vapor |
| fuego | mojada | se seca + vapor |
| fuego | seca | nada: el suelo no arde, arde la hierba |
| viento | helada | nada |
| viento | mojada, electrificada, quemada | las limpia todas |
| tierra | cualquiera, salvo agua o casilla ocupada | escombro |
| rayo | mojada | electrificada (sigue mojada) |

Magma y naturaleza, en §4 quater. Las filas se detallan en §4 ter.

- El agua pide **dos** impactos para helar y el hielo, uno. Por eso un impacto se aplica **una sola vez** por casilla (`Lanzador3D.marcar_celda`).
- **Escarcha no es hielo.** «Helada» sobre suelo no cambia cómo se anda ni la altura. Solo el hielo **sobre agua** se pisa (`Terreno3D.hielo_fisico`).

### 1.2 Hierba

Vive en la maqueta (`Fase`: crecida, prendiendo, ardiendo, cenizas; **una casilla sin entrada es hierba fina**). En los niveles con zonas solo cuentan las casillas `v` (`ZONA_V`); el resto del verde es decorado.

| llega | a hierba | pasa |
|---|---|---|
| fuego, magma | fina o crecida | prende, si no está mojada y hay menos de 60 casillas ardiendo |
| rayo | fina, crecida o prendiendo | arde directamente |
| agua, hielo | fina | brota: crecida, y **bloquea** |
| agua, hielo | prendiendo, ardiendo o cenizas | se apaga y vuelve a fina; queda mojada 8 s y no prende |
| naturaleza | fina | brota |
| viento | ardiendo | abanica el fuego en un cono de 3,6 casillas |

Prende 1 s, arde 5 s. El frente avanza a 0,5 casillas/s por las cuatro vecinas, hasta 1,7 casillas. Topes: 60 casillas ardiendo y 24 efectos a la vez. Lo quemado se copia al estado `quemada` del suelo (`ReaccionesSuelo3D.sincronizar_hierba`).

### 1.3 Agua

- **Agua**: un impacto añade 0,24 u³; con duración es un manantial.
- **Fuego**: funde el hielo del círculo; si no había, evapora 0,3 u³ y suelta vapor.
- **Hielo**: hiela el agua del círculo (0,6 casillas de radio) durante 20 s. Una casilla cuenta como helada con 5 de sus 9 trocitos.
- **Nadar está desactivado** (`Jugador3D.nado_permitido = false`): el agua es una pared. Solo se nada si el hielo se derrite bajo los pies.

### 1.4 Tierra creada

Un bloque dura 25 s y avisa los 3 últimos. Se apila **uno** y hay 8 vivos como mucho: al superar el tope desaparece el más antiguo. No se construye sobre agua, puentes, casillas ocupadas ni personajes.

### 1.6 Objetos que arden

`Reactivo3D` declara papeles (`inflamable`, `propaga_llama`, `apaga`, `mojable`, `pesado`…) en vez de preguntar por el tipo. Tiempo de combustión: telaraña 1,6 s, seto 3,5 s, tronco 4 s, puerta goblin 5 s, torre goblin 7 s. El fuego pasa a los vecinos a 1,7 casillas cada 0,8 s; con viento, a 3,6 en cono. Como el contagio es más rápido que la combustión, un incendio solo se frena quitándole combustible o mojándolo.

## 2. Estados en los personajes

**Enemigos** (`Combate3D.decidir_golpe`). Las duraciones base salen de los campos del `Hechizo`.

| estado | dura | efecto |
|---|---|---|
| mojado | 6 s | velocidad ×0,75; el rayo hace ×1,5 y salta a otro a 4,5 u; el hielo hace ×1,5 y congela 2,5 s |
| quemando | 3 s (elemental 5 s) | daño periódico; prende lo inflamable que toca |
| congelado | 1,5 s | quieto |
| lento | según hechizo, ×2 si está mojado | velocidad ×0,6 |
| enraizado | 1,5 s, ×2 si está mojado | sujeto al suelo |
| cegado | 2 s | agua sobre quien arde |
| costra | 3 s | fuego sobre quien está ralentizado |
| sofocado | 0,5 s | tierra sobre quien arde: lo apaga y aturde |
| magma | 2 s | lento; derrite sin romper |

- **Roto (×2)**: congelado o con costra + tierra o golpe `F`; congelado + viento o rayo. Suelta metralla a 2,5 u.
- **Llamarada**: viento sobre quien arde prende al vecino que esté a 2,5 u, en un arco de ±45°.
- El elemental del bosque se cura con agua.
- Debilidad ×1,5 y resistencia ×0,75 (`nucleo/dano.gd`).

**La jugadora también tiene estados**: mojada ×0,8 de velocidad, helada ×0,5, electrocutada ×0,3 y aturdida 0,6 s. Quemada pierde 2 de vida cada 0,5 s. Pisar una casilla electrificada quita 2 cada segundo. El agua apaga la quemadura y lava el veneno.

## 4. La imagen de estado

`EstadosSuelo3D` publica una textura de un píxel por casilla que leen los shaders de suelo, agua y hierba: **R** quemada, **G** mojada, **B** helada, **A** segada. Una segunda textura lleva R escombro, G costra y A baba. El vapor y lo electrificado los dibujan sus efectos. Es solo dibujo: ninguna regla lee la imagen.

### 4.4 La hierba crecida

Es un estado del **objeto** hierba, no del suelo: la dibuja `Hierba3D` y no ocupa ningún canal.

## 4 bis. Relojes (`EstadosSuelo3D.DURA`)

| estado | dura | notas |
|---|---|---|
| helada | 20 s | al caducar deja la casilla mojada |
| mojada | 20 s | en arena, la mitad |
| electrificada | 6 s | un `EmisorRayo3D` la renueva mientras descarga |
| quemada | 8 s | |
| segada | no caduca | |
| escombro | 6 s | velocidad ×0,7 y para proyectiles |
| vapor | 4 s | tapa la vista de los enemigos |
| pegajosa | 6 s | velocidad ×0,4 |

**Solo en los laboratorios.** `barro` (10 s, ×0,55), `arcilla` (14 s, para proyectiles), `ascuas` (5 s), `ventisca` (3 s, ×0,65) y `zarzas` (8 s, ×0,45) existen en la tabla, pero sus reglas están apagadas en la campaña (`interacciones`, `ascuas_demo` y `busca_charco` a `false`). Se prueban en `laboratorios/Interacciones.tscn` y en la batería de `herramientas/fisica_pc2/`.

---

## 4 ter. Bloque B del suelo (6/11): rayo, tierra y viento escriben; el material decide (`docs/PROPUESTAS_COMBATE_2026-11-06.md` §2 B3-B4, §6.3)

**Estados nuevos** (sin canal en la imagen de estado: no se pintan en el suelo): `escombro` y `vapor`. `EstadosSuelo3D.factor_velocidad(celda)` (0,7 con escombro), `bloquea_proyectil(celda)` y `hay_vapor(celda)` son las preguntas, y ya las hacen (DIARIO 408): el escombro frena ×0,7 a la jugadora (`Jugador3D.mult_velocidad_estado`) y a los enemigos (`Combate3D.vel_mult`) y para al proyectil que entra en su casilla (`HechizoVivo._avanzar`); el vapor en la casilla del enemigo o en la de ella le impide verla (`Combate3D._ve`). Además, **pisar una casilla electrificada** descarga a la jugadora cada 1 s (`Jugador3D._suelo_electrico`): 2 de daño ambiental + aturdida 0,6 s, sin matarla.

**Filas nuevas de `TRANSICIONES`** (columnas opcionales `con_algun`, `mantiene`, `rotulo`):

| Llega ↓ / casilla → | seca | mojada | helada | electrificada | quemada |
|---|---|---|---|---|---|
| **viento** («sopla») | nada | **seca** | nada (el hielo pesa) | **limpia** | **limpia** |
| **tierra** («escombro») | **escombro 6 s** | escombro | escombro | escombro | escombro |
| **rayo** («descarga») | nada | **electrifica 6 s** (no acorta una permanente) | nada | renueva | nada |
| **fuego** («calor») | nada | seca + **vapor 4 s** | charco + **vapor 4 s** | — | — |
| **agua** | moja | hiela | nada | — | moja + **vapor 4 s** (la quemada se queda para su reloj) |

El viento quita todo lo que pueda de una pasada (mojada, electrificada y quemada a la vez) salvo que la casilla esté helada. La tierra también cae sobre la hierba (es solo un estado), nunca sobre agua ni sobre una casilla ya sólida o con bloque encima. Rótulos de la previsión: Seca, Limpia, Escombro, Vapor, Electrifica.

**Material por casilla (B4).** Vive en `EstadosSuelo3D` (no en `Terreno3D`): es el mismo tipo de dato que los estados y quien pregunta «¿arde? ¿se seca?» ya le pregunta a esta clase; `Terreno3D` solo aporta las letras. `material_de(celda)` resuelve en este orden: lo fijado (pieza `; material <x> <y> <mat>` o `; material <x0>,<y0>..<x1>,<y1> <mat>`, que lee `EstadoZona3D.leer_texto`, o `poner_material`) > la hierba que reconoce la maqueta (`hierba_en`, conectado a `_es_hierba`: mira también el tipo de suelo, no solo la letra `v`) > `MATERIAL_DE_LETRA` (`v` hierba, `~` agua, `#` roca, `b` madera) > `tierra`. Materiales: hierba, roca, tierra, madera, agua, arena. `limpiar()` (que corre al cargar partida) no los borra; `Terreno3D.configurar` (cambio de nivel) sí.

**`REACCION_MATERIAL` (elemento × material).** Claves `prende`, `propaga`, `actua`, `seca_x`, `hiela`. `fuego × hierba` prende y propaga; `fuego × madera` prende sin propagarse; `fuego × roca/tierra/arena/agua` no prende (el calor sigue deshelando y secando charcos en cualquier suelo); `agua × arena` seca el doble de rápido (la mojada dura DURA/2 = 10 s); `tierra × agua` no hace escombro; `hielo × agua` hiela (lo ejecuta la simulación del agua). La maqueta pregunta `EstadosSuelo3D.puede_prender(celda)` desde `_puede_prender`; la propagación sigue siendo el autómata `_hf` (`propaga_fuego(celda)` es lo que debería consultar cuando haya más materiales que la hierba).

---

## 4 quater (6/11): magma y naturaleza en el suelo (R1 de `docs/REACCIONES_ENTORNO_2026-11-06.md`)

Misma mecánica que §4 ter: cada elemento es una acción (`ReaccionesSuelo3D.ACCION_DE`) con filas en `EstadosSuelo3D.TRANSICIONES`, y el material de la casilla (`REACCION_MATERIAL`) decide si actúa.

| Elemento (acción) | Casilla | Resultado | Rótulo de la previsión |
|---|---|---|---|
| Magma (`magma`) | agua (material agua) | escombro 6 s (costra: bloquea proyectiles, frena) + vapor 4 s | Costra |
| Magma | suelo MOJADO | quita la mojada; escombro + vapor | Costra |
| Magma | suelo helado | funde como el fuego: quita la helada, deja mojada + vapor | Derrite |
| Magma | hierba / madera | prende como el fuego (`puede_prender(c, "magma")`; la hierba la prende el autómata de la maqueta, `prever_hierba`) | Prende |
| Magma | roca, tierra seca, arena seca | nada (el calor no deja estado) | — |
| Naturaleza (`brota`) | hierba | brota como la hierba fina regada (`prever_hierba`) | Brota |
| Naturaleza | tierra o arena MOJADA | germina: `poner_material(c, "hierba")`; la casilla sigue mojada | Germina |
| Naturaleza | tierra o arena seca, roca, agua | nada | — |
| Rayo | roca (seca o mojada) | nada: la roca no conduce (`REACCION_MATERIAL["rayo"]["roca"].actua = false`) | — |
| Hielo | agua | hiela (ya existía) | Hiela |

Las filas nuevas usan dos columnas opcionales: `clave_material` (la fila solo encaja si la tabla de materiales admite esa clave para el material de la casilla: `costra` en agua, `germina` en tierra/arena) y `material` (el material que deja `aplicar`).

**Topes (principio LEGIBLE y rendimiento, Pablo 6/11).** Un hechizo no moja ni quema todo el escenario, y los estados viejos se van retirando poco a poco:
- `ReaccionesSuelo3D.MAX_CASILLAS_POR_IMPACTO` (casillas que marca UN impacto, las más cercanas al punto primero; sin radio, una): agua 9, hielo 9, viento 9, fuego 4, magma 4, rayo 4, tierra 4, naturaleza = `MAX_BROTES_HECHIZO` = 6. La lista la da `casillas_de_impacto(elemento, punto, radio)`; `aplicar` y la previsión deben usar esa misma.
- `EstadosSuelo3D.MAX_CASILLAS_VIVAS` (casillas con cada estado a la vez): mojada 60, helada 40, electrificada 30, pegajosa 29, barro 24, arcilla 24, escombro 20, vapor 20, ascuas, ventisca y zarzas 16. Al superarlo, `poner` retira antes la casilla con MENOS reloj (la más vieja); lo que no caduca no se desaloja. `avanzar` desaloja además hasta `DESALOJO_POR_TICK` = 1 casilla por estado y tick si sobran, para que sea gradual.
- Propagación del autómata de la maqueta: nunca más de `PROPAGA_POR_TICK` = 2 casillas nuevas por tick (la que no pudo reintenta en el siguiente) y siempre dentro de `MAX_ARDIENDO`. Antes de contagiar pregunta `propaga_fuego(c)`: la hierba contagia; la madera arde pero no pasa el fuego.
- `Puzle3D.ESTADOS_CASILLA` acepta `escombro` y `vapor`: `si=casilla(x,y).escombro`.

Prueba: `herramientas/prueba_reacciones_entorno_suelo.gd`.
