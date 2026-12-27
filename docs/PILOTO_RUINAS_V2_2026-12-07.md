# Piloto de arte de las ruinas V2 (7/12/2026)

> **HISTÓRICO (27/12/2026).** Documento de su fecha: describe el proyecto como era entonces y puede contradecir lo de hoy. Lo que vale está en `docs/DECISIONES_VIGENTES.md` y en el código. Se conserva porque queda algo suyo sin cerrar o sin recoger en otro sitio.

Pablo, tras jugar la V1: «haría una versión más grande aprovechando todos los elementos del pack de ruinas. Quiero ver si los colores están armonizados».

- Escena: `laboratorios/piloto_ruinas/PilotoRuinasV2.tscn` (script `piloto_ruinas_v2.gd`, que hereda de la V1). Lanzador: `tools\probar_piloto_ruinas_v2.cmd`.
  Ctrl+F1 alterna base y piloto; **Ctrl+F2 alterna la paleta armonizada y la luz de la V1**.
- Mapa: `mundo/datos_nivel/mapas/PilotoRuinasV2.txt`, 38 × 26 casillas (la V1 era de 20 × 8). Lo escribe `herramientas/mapa_piloto_ruinas_v2.py`: no se edita a mano.
- Capturas: `docs/capturas/piloto_ruinas_v2_2026-12-06/` (14 vistas × base, luz de la V1 y paleta armonizada). Herramienta: `herramientas/captura_piloto_ruinas_v2.gd`.
- Galería y análisis de color: `C:\Users\pablo\Documents\magic-symbols\revision_piloto_ruinas_v2_2026-12-07\index.html` (`herramientas/analisis_color_ruinas_v2.py`).

## La ciudadela

Un trozo de la Ciudadela de Gondemunde. Se entra por el sur, al patio.

| | Sala | Qué piezas del pack enseña |
|---|---|---|
| A | Capilla | arquería de pilares y arcos a lo largo de la nave, pasillo de losas grandes (6×4), altar con escalón, ventanas ciegas, crestería sobre el muro, sillares de esquina |
| B | Corredor de la cárcel y tres celdas | muros con puerta y hojas de madera (una abierta, otra entornada, otra arrancada), cornisas, techo caído en la celda 2, cuarto de guardia con suelo de tablas en la celda 3 |
| C | Claustro | doce pilares con arcos alrededor de un jardín, barandilla de piedra entre ellos (abierta en el centro de cada lado), pila en el centro |
| D | Torre derrumbada | escalera de madera a un balcón de tablas sobre vigas y postes, techo y vigas caídos bajo el boquete grande, tabique fino caído |
| E | Patio de armas, al aire libre | lienzos sueltos con aspilleras y ventana, un arco suelto, columnas rotas, escalera de piedra con pretil, parterre con bordillo, pretil derruido, puerta de la ciudadela |

Están **las 199 piezas del pack**: 156 en las líneas `; ss` del mapa y el resto en los muros, las losas y los pilares que ya pone la base. Las que tienen cuerpo
(pilares, lienzos sueltos, escaleras, cajas: 72 casillas) llevan `bloquea=si` y el piloto bloquea su casilla. Las barandillas de la arquería también.

## ¿Están armonizados los colores?

Medido sobre las 14 vistas (`color.json`). Cada píxel se cuenta en una familia de color; abajo, el % de pantalla y el matiz y la saturación medios.

| Familia | Base | Luz de la V1 | Paleta armonizada |
|---|---|---|---|
| Piedra al sol | 34.6 % · H38 S0.16 | 33.9 % · H34 S0.29 | 33.2 % · H35 S0.20 |
| Piedra a la sombra | 57.9 % · H166 S0.03 | 55.1 % · H246 S0.13 | 58.6 % · H234 S0.09 |
| Verde oliva / musgo | 3.5 % · H63 S0.42 | 3.1 % · H64 S0.53 | 4.0 % · H62 S0.42 |
| Verde | 0.7 % · H94 S0.53 | 0.7 % · H99 S0.47 | 1.1 % · H95 S0.50 |
| Madera / naranja | 0.2 % · H32 S0.56 | 3.2 % · H37 S0.45 | 0.2 % · H33 S0.53 |

**Respuesta corta: con la paleta armonizada, la piedra sí; los verdes y la madera, todavía no del todo.**

1. **La piedra (más del 90 % de la pantalla) queda en dos polos complementarios.** Al sol, gris cálido (H35, S0,20); a la sombra, gris frío (H234, S0,09).
   En la base todo está en un solo eje cálido y la sombra es gris neutro (S0,03): plano. Con la luz de la V1 la piedra al sol se iba al ocre (S0,29 de media y
   hasta 0,44 en los charcos), tanto que el 3 % de la pantalla cae en la familia de la madera. En la rueda de matices se ve: la base es una sola raya,
   la armonizada son dos.
2. **Hay dos verdes que no son de la misma familia.** El musgo del material de piedra del pack es amarillo oliva y muy saturado (H62, S0,42). La hiedra y las
   plantas son verde (H95, S0,50). Están a 33° de distancia: se leen como análogos, no chocan, pero el musgo es lo más saturado de toda la ruina y compite con
   la capa verde de la jugadora. Propuesta: bajar la saturación del musgo del material del pack (no se ha tocado: la decisión del 2/12 es no teñir el pack).
3. **La madera es naranja** (H33, S0,53): ocupa poco en pantalla, pero en la torre (escaleras, postes, balcón) es la única mancha cálida saturada. Propuesta:
   una madera más oscura y menos saturada, hacia H25 S0,35, gastada.
4. **El verde del exterior choca.** La hierba lisa de fuera de los muros es verde lima brillante y se ve por los boquetes del patio y en las panorámicas.
   Es el peor contraste de la escena. No es del piloto: sale del exterior de las ruinas de la base.
5. **El patio al aire libre es demasiado claro.** Con todo al sol, la losa sale casi blanca (V0,75). La luz es la de la «mazmorra techada», pensada para
   interior: un patio necesitaría su propia zona de luz.

## Qué cambia la paleta armonizada (Ctrl+F2) frente a la luz de la V1

- Sol más blanco y flojo: (1,0 · 0,92 · 0,80) × 0,85 de la base, en vez de (1,0 · 0,86 · 0,64) × 1,12.
- Rebote y polvo de los charcos casi neutros: el calor del charco lo pone el sol, no tres capas doradas encima.
- La sombra se tiñe de frío de verdad. **Error de la V1, corregido:** el piloto guardaba el cielo de la escena al empezar, pero la luz de zona crea uno
  nuevo, así que el tinte azul de la sombra **no se aplicaba nunca** (en la V1 la sombra era gris neutro aunque el documento decía azul violáceo).
  Ahora se tiñe el cielo que haya en cada momento. El tinte es muy sensible: con el valor que tenía la V1 la sombra salía azul saturado (S0,49);
  se ha bajado en las dos versiones.

## Coste

Tiempo de render del viewport a 1600 × 900: base 4,7–5,1 ms, piloto 3,6–5,4 ms (+0,4 a +0,7 ms; la vista del jardín sale más barata, sin explicación
clara). 1028 piezas de vestido del piloto, además de las 273 del mapa.

## Lo que no está hecho o no está comprobado

- **No está jugado a mano.** Solo capturas automáticas. Sin comprobar: que las 72 casillas bloqueadas bloqueen de verdad al andar, que no se pueda
  atravesar ningún pilar ni quedarse encerrado, y que la escalera y el balcón de la torre se lean bien en movimiento.
- **El jardín del claustro no es un jardín.** La base enlosa también la hierba `,`. Levantar las losas no sirve: debajo hay un enlosado pintado de otro estilo,
  no hierba. Para un jardín de verdad, las ruinas completas no deberían enlosar la `,` (cambio en la base).
- Los puntos 2 y 3 (musgo y madera) están hechos: ver «Opción A» abajo. El punto 4 (verde del exterior) sigue siendo una propuesta.
- La pila del jardín (un pilar bajo con cuatro esquinas de barandilla) no queda bien.
- Algunas piezas sueltas del patio (cresterías y cornisas tiradas en el suelo) se leen como planchas flotando.
- La puerta de la ciudadela, en el muro sur, casi no se ve con la cámara.

## Opción A: musgo y madera en el material del pack (7/12/2026)

Pablo: «Sí, opción A». Cambiado en el material del pack, así que vale para todo lo que use las piezas `ss_*` (las ruinas del juego también), no solo para el piloto.
La piedra no cambia.

- **Musgo** (la capa T_RockyMoss_D de todos los materiales de piedra): `capa_desaturacion` 0,4 y `capa_tinte` (0,92 · 1 · 0,92), un poco hacia el verde.
- **Madera** (MI_Wall_Wood): uniform nuevo `desaturacion` 0,5 en `presentacion/piedra_stylescape.gdshader` (quita color a la base antes del tinte; por defecto 0,
  no cambia nada más), `tinte` (0,86 · 0,78 · 0,74) y **menos musgo encima** (`capa_opacidad` 0,55): con la madera más oscura, el musgo tapaba los peldaños
  y la escalera de la torre se leía verde.
- Los valores están en `herramientas/generar_piezas_stylescape.gd` (MUSGO_*, MADERA_*), y aplicados ya a mano en `arte/stylescape/materiales/*.tres` (sin regenerar las piezas).

Medido sobre los mismos píxeles, con la paleta armonizada (`herramientas/comparar_musgo_madera_ruinas.py`, 14 vistas):

| | Antes | Ahora |
|---|---|---|
| Musgo | H60 S0,41 V0,42 | H60 S0,32 V0,41 |
| Madera | H33 S0,52 V0,47 | H30 S0,45 V0,43 |

La medida de la madera se queda corta frente a lo que se ve: muchos de esos píxeles son bordes y musgo; en la escalera y los postes la madera pasa de naranja a
marrón oscuro gastado. Antes y después, mitad y mitad: `revision_piloto_ruinas_v2_2026-12-07\musgo_madera.html`.

Sin hacer: las capturas «base» y «luz de la V1» de la galería son del material viejo. No mirado en el juego (ruinas de la demo) ni en el piloto V7, que tiñe la
madera por su cuenta (`laboratorios/piloto_v7/estilo_comun.gd`). Las plantas sueltas no salen iguales en dos capturas seguidas (no es del material).
