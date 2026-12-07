# Piloto de arte de las ruinas V1 (6/12/2026)

Tercer piloto de arte, después del bosque (V7–V9) y la cueva (V1–V2). Pablo lo pidió el 6/12/2026 («Sí, ruinas V1») tras la revisión de los tres
biomas frente a las referencias. Es una **capa sobre la cárcel sumicia**: no cambia el mapa, las piezas, los puzles ni la cámara. Ctrl+F1 la quita y la pone.

- Escena: `laboratorios/piloto_ruinas/PilotoRuinasV1.tscn` (script `piloto_ruinas_v1.gd`). Lanzador: `tools\probar_piloto_ruinas.cmd`.
- Capturas: `docs/capturas/piloto_ruinas_v1_2026-12-06/` (10 vistas, base y piloto). Herramienta: `herramientas/captura_piloto_ruinas_v1.gd`.
- Galería con cortinilla: `C:\Users\pablo\Documents\magic-symbols\revision_piloto_ruinas_v1_2026-12-06\index.html` (`herramientas/galeria_piloto_ruinas_v1.py`).

## Qué fallaba en la base

Frente al pazo de granito, el pasillo de losas, Tunic, RiME y Hob: la piedra y la luz eran del mismo gris (sin temperatura), el sol que entra por los
boquetes era blanco y con el borde en escalones, y la ruina no tenía vida: ni verde donde da el sol ni nada en los muros.

## Qué hace el piloto

1. **Luz con temperatura.** El sol de los boquetes pasa a dorado (1,0 / 0,86 / 0,64, ×1,12) y la sombra se va al azul violáceo. Parte de la luz real
   de la base y la tiñe: la sombra queda con el mismo valor (no se oscurece la sala) y el ángulo del sol no cambia.
2. **Charco de sol con borde liso.** Techo de sombra propio con los mismos boquetes del mapa, fino solo en el borde (48 losetas por casilla) y con el
   contorno ondulado. El de la base (6 por casilla) deja el borde en escalones.
3. **Rebote cálido** en cada charco: una luz baja y corta, sin sombra, que calienta el pie de los muros cercanos.
4. **Verde donde da el sol.** Hierba, musgo y helechos solo dentro de los charcos de luz y en su borde; escombro suelto al pie de algunos muros.
5. **Hiedra y coronación.** Hiedra colgando de los muros que miran a las salas y matas sobre la coronación.
6. **Aire.** El polvo de los haces se dora, hay motas flotando y se van los pétalos y hojas del bosque, que bajo techo sobraban.

Todas las piezas son de packs ya integrados (Stylescape HD y Ruins), a escala uniforme. La piedra sigue gris: el calor lo pone la luz.

## Coste

Tiempo de render del viewport a 1600 × 900: base 3,5–4,1 ms, piloto 3,6–4,6 ms (la peor vista, el fondo del corredor, +1,1 ms). 139 piezas de vestido.

## Lo que no está hecho o no está comprobado

- **No está jugado a mano.** Solo capturas automáticas: falta ver si los helechos tapan glifos del suelo o estorban en combate (en la vista 6 hay dos
  junto a un glifo del corredor).
- **Los braseros no se tocan.** Su luz sale del sistema de estados; darles alcance y color es trabajo aparte.
- **El exterior** (hierba verde lisa fuera de los muros y fondo negro) sigue como en la base; se ve en las panorámicas y con la cámara girada.
- **Musgo de suelo y raíces**: `musgo_suelo` no tiene malla y las raíces de Lost Cave son colgantes; no hay pieza buena todavía.
- Es un piloto: nada de esto está en el generador ni en las demás salas de ruinas.
