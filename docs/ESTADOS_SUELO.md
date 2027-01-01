# Estados del suelo: contrato de reglas

> Puesto al día el 27/12/2026 contra el código y DECISIONES_VIGENTES.

**Fuente de verdad: `mundo/estados_suelo_3d.gd` (`EstadosSuelo3D`).** Si este documento y el código difieren, manda el
código. La hierba que arde la lleva la maqueta (`presentacion/maqueta/maqueta_estado_suelo.gd`); los objetos que
reaccionan, `objetos/reactivo/`.

Cada casilla puede tener varios estados a la vez. Quien dibuja no guarda su copia: pregunta a `EstadosSuelo3D` o escucha
`Mundo3D.casilla_cambio`.

## 1. Lo que no es un estado de casilla

### 1.2 Hierba

La maqueta lleva una fase por casilla de hierba (sin entrada = hierba fina).

| llega | hierba fina | crecida | prendiendo | ardiendo | cenizas |
|---|---|---|---|---|---|
| fuego, magma | prende | prende | — | — | — |
| rayo | arde | arde | arde | — | — |
| agua, hielo | brota (crece) | — | se apaga | se apaga | rebrota |
| naturaleza | brota | — | — | — | — |
| viento | — | — | — | aviva: prende en cono | — |

- Prendiendo dura 1 s (`T_PRENDIENDO`); ardiendo, 9 s (`T_ARDIENDO`), con el quemado creciendo en el suelo.
- El contagio salta a las 4 vecinas (sin diagonales), tras 3,15 s (`T_SALTO`). Tope de 60 casillas ardiendo
  (`MAX_ARDIENDO`) y 2 nuevas por tick (`PROPAGA_POR_TICK`). La madera arde pero no pasa el fuego.
- El agua y el hielo apagan en un cuadrado de 5 × 5 (`RADIO_APAGAR` 2) y dejan la hierba mojada 8 s; la mojada no
  prende.

### 1.3 Agua

El agua con volumen la lleva la simulación (`mundo/agua_sim_3d.gd`); lo que le hace cada elemento,
`mundo/reacciones_agua_3d.gd`.

- **Agua**: un impacto añade 0,24 u³ (`VOL_AGUA_IMPACTO`); con duración es un manantial.
- **Fuego**: funde el hielo del círculo; si no había, evapora 0,3 u³ (`VOL_EVAPORA`) y suelta vapor.
- **Hielo**: hiela el agua del círculo (0,6 casillas de radio, `RADIO_HIELO`) durante 20 s. Una casilla cuenta como
  helada con 5 de sus 9 trocitos.
- **Nadar está desactivado** (`Jugador3D.nado_permitido = false`): el agua es una pared. Solo se nada si el hielo se
  derrite bajo los pies.

### 1.6 Objetos que arden

No son suelo. Arden `COMBUSTIBLES[tipo]` segundos (seto 3,5 · tronco 4 · telaraña 1,6 · puerta goblin 5 · torre
goblin 7). Qué hace cada uno lo dicen sus **papeles** (`objetos/reactivo/reactivo_papeles.gd`): `se_consume`
desaparece; sin él se apaga y queda chamuscado; `apaga` deja que el agua o el frío lo apaguen.

El fuego pasa a los objetos vecinos a 1,7 casillas cada 0,8 s (`CONTAGIO`); con viento llega a 3,6, en cono. Como el
contagio es más rápido que la combustión, un incendio solo se frena quitándole combustible o mojándolo.

## 2. Estados en los personajes

**Enemigos** (`Combate3D.decidir_golpe`, `enemigos/combate/combate_danio.gd`). Las duraciones base salen de los campos del
`Hechizo`.

| estado | dura | efecto |
|---|---|---|
| mojado | 6 s | velocidad ×0,75; el rayo hace ×1,5 y salta a otro a 4,5 u; el hielo hace ×1,5 y congela 2,5 s |
| quemando | 3 s (elemental 5 s) | daño periódico; prende lo inflamable que toca |
| congelado | 1,5 s | quieto |
| lento | según el hechizo, ×2 si está mojado | velocidad ×0,6 |
| enraizado | 1,5 s, ×2 si está mojado | sujeto al suelo, pero ataca a quien tenga al alcance |
| cegado | 2 s | agua sobre quien arde |
| costra | 3 s | fuego sobre quien está ralentizado |
| sofocado | 0,5 s | tierra sobre quien arde: lo apaga y lo aturde |
| magma | 2 s | arde y va lento; derrite el hielo sin romperlo |

- **Roto (×2, `Dano.X_ROTO`)**: congelado + tierra, viento, rayo o golpe `F`; con costra, + tierra o golpe `F`. El rayo
  sobre un congelado suelta además metralla a 2,5 u.
- **Llamarada**: el viento sobre quien arde prende al vecino que esté a 2,5 u, en un cono de ±45°.
- El elemental del bosque se cura con agua.
- Debilidad ×1,5 y resistencia ×0,75 (`nucleo/dano.gd`).

**La jugadora también tiene estados** (`jugador/jugador/`): mojada va a ×0,8 de velocidad, helada a ×0,5 y electrocutada a
×0,3, aturdida 0,6 s. Quemada pierde 2 de vida cada 0,5 s. El agua apaga la quemadura y lava el veneno.

## 4. Las transiciones (`EstadosSuelo3D.TRANSICIONES`)

Es una tabla: cada fila dice «con esta acción, si la casilla está así, quita esto y pon esto», y gana la primera que
encaja. Lo principal:

| acción ↓ / casilla → | seca | mojada | helada | electrificada | quemada |
|---|---|---|---|---|---|
| agua | moja | sigue mojada | nada | moja | moja + vapor |
| frío (hielo) | hiela | hiela | — | hiela | hiela |
| calor (fuego) | nada | seca + vapor | charco + vapor | — | — |
| viento (`sopla`) | nada | seca | nada (el hielo pesa) | limpia | limpia |
| tierra (`escombro`) | escombro | escombro | escombro | escombro | escombro |
| rayo (`descarga`) | nada | electrifica | nada | renueva | nada |

- El agua sobre baba (`pegajosa`) la lava y deja la casilla mojada.
- Dos aguas no hielan (21/12).
- El viento quita mojada, electrificada y quemada de una pasada, salvo en casilla helada.
- La tierra nunca deja escombro sobre agua.
- Las filas marcadas `pc2` (barro, arcilla, ascuas, ventisca, zarzas…) solo actúan con
  `EstadosSuelo3D.interacciones` (o `ascuas_demo`), apagados en la campaña.

**Magma y naturaleza** (fuera de la demo):

| Elemento | Casilla | Resultado |
|---|---|---|
| Magma | agua o suelo mojado | escombro (costra) + vapor |
| Magma | suelo helado | funde: mojada + vapor |
| Magma | hierba / madera | prende como el fuego |
| Naturaleza | hierba | brota |
| Naturaleza | tierra o arena mojada | germina (pasa a hierba) |

**Topes (principio legible, 6/11).**
- `ReaccionesSuelo3D.MAX_CASILLAS_POR_IMPACTO`: agua 9, hielo 9, viento 9, fuego 4, magma 4, rayo 4, tierra 4,
  naturaleza 6.
- `EstadosSuelo3D.MAX_CASILLAS_VIVAS`: mojada 60, helada 40, electrificada 30, escombro 20, vapor 20 (y los de los demás
  estados). Al superarlo se retira antes la que menos reloj le queda; lo que no caduca no se desaloja.

### 4.1 La imagen de estado

`EstadosSuelo3D.textura()` publica un píxel por casilla que leen los shaders: **R** quemada, **G** mojada, **B** helada,
**A** segada. Una segunda (`textura_extra()`) lleva **R** escombro, **G** costra, **B** electrificada y **A** pegajosa
(baba). Los estados de laboratorio reutilizan esos canales. Es solo dibujo: ninguna regla lee la imagen.

### 4.4 Lo que no va en el suelo

Si la hierba está crecida es un estado del **objeto hierba** de la casilla, no del suelo: lo dibuja `Hierba3D`. El
electrificado y el hervor del agua son VFX.

## 4 bis. Relojes (`EstadosSuelo3D.DURA`)

El reloj oficial es un único diccionario, que mueve `Mundo3D._process`.

| Estado | Dura | Notas |
|---|---|---|
| helada | 20 s | al caducar deja la casilla mojada (`AL_CADUCAR`) |
| mojada | 20 s | en arena, la mitad (`seca_x` 2) |
| electrificada | 6 s | el `EmisorRayo3D` la renueva mientras dura su descarga |
| quemada | 8 s | |
| segada | no caduca | |
| escombro | 6 s | frena (×0,7) y bloquea proyectiles |
| vapor | 4 s | ciega: con vapor en su casilla o en la de la jugadora, el enemigo no la ve |
| pegajosa | 6 s | frena (×0,4) |

Pisar una casilla electrificada descarga a la jugadora (2 de daño ambiental y aturdida).

## 4 ter. Material por casilla

Vive en `EstadosSuelo3D`. `material_de(celda)` resuelve en este orden: lo fijado (pieza
`; material <x> <y> <mat>`, o `poner_material`) > la hierba que reconoce la maqueta > `MATERIAL_DE_LETRA` (`v` hierba,
`~` agua, `#` roca, `b` madera) > `tierra`. Materiales: hierba, roca, tierra, madera, agua, arena.

`REACCION_MATERIAL` (elemento × material) decide: el fuego prende hierba (y la propaga) y madera (sin propagar), nunca
roca, tierra, arena ni agua (el calor sigue deshelando y secando en cualquier suelo); el rayo no actúa sobre roca.

## 4 quater. Lo que caduca y la altura

**Tierra** (`magia/lanzador/lanzador_datos.gd`): un bloque dura 25 s (`DURACION_TIERRA`) y parpadea los últimos 3; un
solo nivel por casilla (`MAX_TIERRA_APILADA` 1) y 8 vivos a la vez (`MAX_NIVELES_TIERRA`; si se pasa, cae el más
viejo). La jugadora escala un nivel (`Jugador3D.MAX_NIVELES_SUBIBLES` 1).

**Hielo:** dura 20 s, salvo en las casillas de `Lanzador3D.hielo_permanente`. El hielo sobre agua se puede pisar; el
fuego sobre agua helada hierve pero no la derrite en la maqueta. Quien esté encima cuando vuelve a ser agua cae al
agua y nada.

Pruebas: `herramientas/prueba_estados_suelo.gd`, `herramientas/prueba_reacciones_entorno_suelo.gd`.
