# Piloto de arte de la cueva · V2 (6/12/2026)

Decisión de Pablo (chat, 6/12/2026): **«Seguir en Terra Fina»**. La V2 se hace sobre la misma cueva de prueba, sin mapa propio.
La V1 (`docs/PILOTO_CUEVA_V1_2026-12-06.md`) arregló la luz; esta V2 empieza con la composición.

## Cómo verlo

- **Galería V1 / V2 con cortinilla (10 vistas):** `C:\Users\pablo\Documents\magic-symbols\revision_piloto_cueva_v2_2026-12-06\index.html`
- **Jugarlo:** `E:\magic-symbols\tools\probar_piloto_cueva_v2.cmd`
  - **Ctrl+F1:** alterna el piloto V2 y la base. **Ctrl+1 … 7:** salta de sala. **Ins / Supr:** cámara (arranca en A4).
- La V1 sigue intacta para comparar: `tools\probar_piloto_cueva.cmd`.
- **Afinar:** constantes al principio de `laboratorios/piloto_cueva/piloto_cueva_v2.gd` (hereda de la V1).

## Qué hace la V2

| # | Cambio | Dónde se afina |
|---|---|---|
| 1 | **Muros con altura:** detrás de la pared norte de cada sala, dos gradas más de la misma roca (336 rocas, a escala 1, sin deformar), cada una más alta y más oscura. Solo al norte, para no tapar la cámara | `GRADAS`, `GRADA_SUBE`, `GRADA_TINTE` |
| 2 | **Masas de cubierta baja:** 3.295 piezas (trébol, hoja redonda, cubierta menuda) en manchas arrimadas a los muros y en islas dentro de lo abierto. Decorado sin cuerpo; no se siembra en el agua ni junto a las piezas de los puzles | `CUBIERTA`, `MASA_*` |
| 3 | **Muros más oscuros que el suelo:** vuelve un tinte suave sobre la roca de muro | `MUROS_TINTE` |
| 4 | **Vegetación en la paleta:** veladura verde azulada sobre helechos, matas y la cubierta nueva (183 mallas de lo que ya estaba) | `VERDES`, `VERDE_TINTE`, `MASA_TINTE` |
| 5 | **Fuera el confeti:** 28 piedrecitas sueltas en suelo abierto, escondidas (las del pie de los muros se quedan) | `CONFETI`, `CONFETI_LEJOS` |

No se ha tocado ningún archivo de la cueva de prueba, del suelo, de los muros ni del agua. El «pie de pared» pintado no se reabre.

## Medidas

Imagen (`herramientas/medir_imagen_arte.py`, media de las 10 vistas, piloto V1 frente a piloto V2):

| | V1 | V2 |
|---|---|---|
| Saturación media | 0,26 | 0,29 |
| Valor más oscuro (p10, de 0 a 255) | 30 | 25 |
| Valor más claro (p90) | 84 | 83 |
| Separación luz / sombra (p90 − p10) | 54 | 58 |

Galerías abiertas (vistas 2, 5, 6 y 10), que era donde fallaba la V1: la separación pasa de 28–35 a 33–38. **Mejora poco.**

Coste de GPU a 1600 × 900 (tiempo de render del viewport, RTX 3070; base y V2 medidos en la misma pasada):

| Vista | Base | Piloto V2 |
|---|---|---|
| Galería con antorcha | 11,4 ms | 16,9 ms |
| Charca de cristales | 21,6 ms | 25,2 ms |
| Mina | 15,3 ms | 25,2 ms |
| Panorámica de la charca (A1) | 30,7 ms | 40,9 ms |

La pasada de la V1 dio 17,8 / 26,9 / 26,1 / 49,8 ms para el piloto, con una base también más cara ese día (13,6–37,6): entre pasadas hay
un 15–20 % de variación. Lo que se puede decir es que **la V2 no añade un coste que se distinga del ruido** sobre la V1 (gradas y cubierta
van en lotes). El problema de coste de la escena con la cámara A sigue igual.

## Lo que se ve y lo que no resuelve

- **Sala del oeste (vista 7):** donde más se nota. El muro norte gana altura y queda más oscuro que el suelo; las masas cierran los rincones.
- **Galería y mina (vistas 2, 5 y 10):** el suelo sigue mandando. Las manchas de trébol rompen el llano, pero el centro de las salas anchas
  sigue vacío: ahí solo cabe decorado que se pise, y con plantas bajas no basta. Hace falta relieve, afloramientos u objetos con cuerpo, y
  eso ya toca el mapa (el generador de `tools/mapa_cueva_terrafina_luz.py`).
- **Gradas:** solo al norte. Los muros del este, oeste y sur siguen a una altura.
- **Trébol:** es reconocible como trébol y su hoja es grande; de cerca canta (abajo a la derecha en la vista 10). Dudo de que sea la pieza
  adecuada para «musgo de cueva».
- **Plantas del agua** (juncos y helechos de la orilla, vista 9): no son piezas sueltas del mapa y siguen en verde vivo.
- **Sin tocar:** orilla, pozos de luz con forma, setas agrupadas, lámina frente a las referencias (faltan en disco las dos imágenes).

## No comprobado

- No está jugado a mano: solo capturas automáticas (0 fallos al cargar y capturar).
- Que la cubierta no tape avisos de combate ni el suelo de los puzles: no visto en juego. Se excluyen las casillas con pieza y sus vecinas.
- La veladura es un material transparente encima de cada planta: no he comprobado cómo se ordena con el agua o con efectos de hechizos.

## Archivos

| Archivo | Qué es |
|---|---|
| `laboratorios/piloto_cueva/PilotoCuevaV2.tscn`, `piloto_cueva_v2.gd` | La escena y el guion (hereda de `piloto_cueva_v1.gd`) |
| `herramientas/captura_piloto_cueva_v2.gd` | Capturas y coste (`-- solo_piloto medir`) |
| `herramientas/galeria_piloto_cueva_v2.py` | Galería V1 / V2 con cortinilla |
| `tools/probar_piloto_cueva_v2.cmd` | Lanzador |
| `docs/capturas/piloto_cueva_v2_2026-12-06/` | Capturas originales (sin commit) |
