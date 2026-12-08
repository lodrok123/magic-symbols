# Concepto de alturas y revisión de sus texturas (8/12/2026)

Petición de Pablo (chat, 8/12): «Quiero que revises y hagas un concepto de alturas. Vamos a establecer al menos altura desde 0 (la normal) hasta −1 un pozo o caída y +1 y +2 como alturas operables. Quiero que revises que las texturas se comportan bien y no quedan como papel pintado.»

Este documento tiene tres partes: lo que ya hay en el juego, la revisión de cómo se ven hoy las paredes de cada altura (con capturas) y la propuesta de concepto. Las decisiones que son de Pablo están al final y en el tablero.

Capturas: `C:\Users\pablo\Documents\magic-symbols\revision_alturas_2026-12-08\` (lámina `lamina_alturas_actual.png` y las 12 vistas sueltas en `actual\`).
Se repiten con:

```
C:\Users\pablo\Downloads\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64_console.exe --path E:\magic-symbols --resolution 1600x900 --script res://herramientas/captura_alturas.gd -- C:\Users\pablo\Documents\magic-symbols\revision_alturas_2026-12-08\actual
```

El mapa de prueba es `mundo/datos_nivel/mapas/LabAlturas.txt`: un foso seco (−1), una poza (−1 con agua), el suelo (0), una terraza de +1 y otra de +2. Al oeste se sube 0 → +1 → +2; al este el suelo da directamente a la pared de +2. Se monta con la maqueta de cada estilo (bosque, cueva, ruinas) y las terrazas se dibujan con el código de Terra Fina (`TerraFina3D._montar_terrazas`), con los materiales de la maqueta. La cámara es la del juego.

---

## 1. Lo que ya existe

| Altura | Qué hay hoy | Dónde |
|---|---|---|
| **1 nivel** | 1,035 u (0,45 de casilla). Es la unidad de todo: terrazas, escalón de tierra, foso. | `prueba_test2.gd` `ALTO`, `Terreno3D.ALTO_NIVEL` |
| **−1 foso** | Cauce seco `c` con `cauce_hondo` (de serie): fondo a 0,94 u. Se entra cayendo, se sale trepando el borde. Lleno de agua es una poza. | `Terreno3D.cauce_hondo`, `PROF_CAUCE` |
| **−1 caída (vacío)** | Casilla sin suelo: la jugadora cae y vuelve a la casilla segura más cercana. Sin daño. Hoy solo lo usan las losas del puente de tierra. | `Jugador3D.caer_de_plataforma`, `_volver_a_suelo_seguro` |
| **0** | El suelo. | |
| **+1** | `Terreno3D.fijar_altura(c, 1)`. Se sube SALTANDO; se baja dejándose caer, sin daño. Los goblins suben +1 (no +2). | `Jugador3D.MAX_NIVELES_SUBIBLES = 1` |
| **+2** | Solo en Terra Fina (y en labs): hace falta `Jugador3D.tope_niveles_nivel = 2`. Se llega desde +1 o por escalera (`lost_stair_b` a escala 1,2: 2 × 2 casillas, sube 2 niveles; LabEscaleras). | `escenas/terra_fina_3d.gd`, `laboratorios/lab_camara_perspectiva_3d.gd` |
| **Escalón por hechizo** | Suelo + tierra sobre suelo firme = escalón pisable de +1 (decisión del 7/12). | `magia/` |

Límites que hay que saber:

- **Solo Terra Fina dibuja terrazas.** La maqueta (`prueba_test2.gd`) no pinta alturas fijas; las líneas `; altura x0 y0 x1 y1 n` del mapa solo las lee `TerraFina3D`. El generador de mapas no tiene alturas («el juego no tiene desniveles», DIARIO 7/12).
- **Una altura por casilla.** No se puede pasar por debajo de un suelo pisable (MS-281).
- El glifo **altura** (levitar bloques) sigue fuera de la demo (27/11). Esto es otra cosa: el relieve del mapa.

---

## 2. Revisión: ¿se ven como papel pintado?

**Sí, en el bosque y en la cueva. En las ruinas, a medias.** La lámina lo enseña: la altura solo se lee por una franja de color; el borde de arriba y el pie son rectos y vivos, y la tapa alta es idéntica al suelo de abajo.

### Medidas del material de los costados

| Estilo | Textura del costado | Repetición | Mapa de normales | Una pared de 1 nivel enseña |
|---|---|---|---|---|
| Bosque | `arte/suelo_meshy/cuerpo.png` (1024²) | cada 4,6 u en los dos ejes | **no** | el 23 % del alto de la textura: una franja |
| Cueva | `arte/suelo_meshy/pared_foso_cueva.png` (1024 × 512) | 4,6 u × 2,3 u | **no** | el 45 %; la de 2 niveles, el 90 % (se corta la última fila de piedras) |
| Ruinas | ladrillo del pack Stylescape (`ruinas_ladrillo`) | cada 2,3 u | sí | el 45 % (unas 4 hiladas) |

### Lo que se ve, superficie a superficie

1. **Pared de +1 y +2, bosque** (`bosque_pared_2.png`). Una banda naranja lisa con grietas dibujadas. La luz está pintada en la textura y no hay relieve, así que el sol no la modela. El motivo de grieta se repite cuatro veces a lo ancho de la pantalla. La de 2 niveles es la misma banda, más alta. Corte recto arriba y abajo, sin labio ni pie: parece un cartel pegado.
2. **Pared, cueva** (`cueva_pared_2.png`). Las piedras de la textura sí parecen muro, pero la franja de abajo (los goterones claros) brilla más que el suelo y dibuja una línea azul de neón al pie. La textura tiene la luz por debajo y queda invertida. En la de 2 niveles se cortan las piedras de arriba: la repetición (2,3 u) no casa con el alto (2,07 u).
3. **Pared, ruinas** (`ruinas_escalon_1_2.png`). Es la mejor: ladrillo menudo con mapa de normales y escala correcta. Le falta lo mismo que a las otras: albardilla o coronación, pie y variación (todas las hiladas son iguales de punta a punta).
4. **Tapas.** Llevan el mismo shader que el suelo, leído por posición (bien: los estados del suelo y la hierba siguen). Pero el +2 y el 0 tienen el mismo valor y el mismo color: sin la franja no sabrías qué está arriba. No hay sombra de contacto ni oscurecimiento al pie.
5. **Foso −1, bosque** (`bosque_foso.png`). El fondo es un dibujo de cantos de colores muy saturado y repetido: la superficie con más contraste de la pantalla, y plana. La pared interior es pizarra azul (la de la cueva) en mitad del bosque. Alrededor del borde queda una mancha lila de losas (`CauceLabio`) que no pertenece al bosque.
6. **Foso −1, cueva** (`cueva_foso.png`). **El peor caso:** fondo gris claro liso con puntos negros y paredes grises sin textura. Es literalmente una caja gris.
7. **Foso −1, ruinas.** Pared de ladrillo oscuro y fondo de pizarra: se lee como foso. Correcto.
8. **Poza −1 con agua.** Bien en los tres: la orilla natural y el agua aprobada tapan el problema.

### Por qué parece papel pintado (causas)

1. **Plano perfecto con aristas vivas de 90°.** Ni la coronación ni el pie tienen forma: no hay labio que vuele, ni tierra caída, ni esquinas rotas.
2. **Textura con la luz pintada y sin mapa de normales** (bosque y cueva). La pared no reacciona al sol ni a las antorchas.
3. **Escala y repetición.** La textura del bosque está pensada para 4,6 u y la pared mide 1 o 2 u: se ve una tira de la textura y su motivo repetido.
4. **La repetición no casa con el alto del nivel** (cueva): fila de piedras cortada arriba.
5. **No hay contraste de valor entre arriba y abajo.** Falta oclusión al pie, borde claro en la coronación y sombra de contacto en el suelo bajo.
6. **Materiales del foso prestados de otro bioma** (pizarra de cueva en el bosque) **o sin terminar** (la cueva gris).

Ya se arregló algo parecido en el lab de cámara (5/12, «la textura de tierra parece estirada»): textura el doble de menuda, un 15 % más oscura, y labio, falda y raíces de Lost Cave en los bordes de los pisos. Eso vive solo en `lab_camara_perspectiva_3d.gd`. El piloto de arte V3 resolvió la terraza con sillares modelados (`talud_a..d`, `talud_esquina`) y plantas que cuelgan, y a Pablo le gustó la dirección. **Nada de eso ha llegado al juego.**

---

## 3. Propuesta de concepto

### 3.1 Las cuatro alturas

| Altura | Cota de los pies | Qué es para el juego | Cómo se entra | Cómo se sale |
|---|---|---|---|---|
| **−1 foso** | −0,94 u | Hueco con fondo: zanja, pozo seco, cauce, estanque vacío. Recibe agua y la guarda. | Cayendo, sin daño | Trepando un borde que dé a 0 (como hoy) o por rampa o escalera |
| **−1 sima** | sin fondo | Caída: corta el paso. | Cayendo | Vuelves al último suelo seguro (como hoy, sin daño; ver la pregunta 3) |
| **0 suelo** | 0 | Lo normal. | | |
| **+1 escalón** | +1,035 u | Escalón, tarima, pretil, terraza baja. Corta el paso a pie solo si no se salta; para proyectiles de nivel 0 es pared. | Saltando (hoy) o por rampa o escalera | Dejándose caer, sin daño |
| **+2 terraza** | +2,07 u | Terraza alta, muralla, mirador. **No se sube de un salto desde 0.** Ventaja de tiro y cobertura. | Desde +1, por escalera de 2 × 2 o con un escalón de suelo + tierra | Dejándose caer, sin daño |

Reglas que se derivan:

- **Subir de 1 en 1, bajar de golpe.** Ningún paso de 0 a +2 sin un +1 en medio (escalón, escalera o hechizo). Bajar de +2 a 0 se puede siempre. Así el +2 es un sitio que se gana y desde el que se cae.
- **Enemigos:** goblins y bestias suben +1, no +2 (ya es así). Los arqueros en +2 solo bajan por escalera: buen puesto de guardia.
- **Hechizos:** un hechizo que vuela a nivel 0 choca con la pared de +1 y +2. Desde +1 o +2 se dispara por encima de lo bajo. Fuego y agua «sin glifos» actúan en la casilla de delante a la altura de los pies.
- **Agua:** baja de +2 a +1, a 0 y a −1. Al bajar más de `UMBRAL_CAIDA` hace cascada (ya existe). Un −1 se llena; un +1 la contiene como un dique.
- **Tope de niveles:** en cualquier mapa con alturas, `Jugador3D.tope_niveles_nivel = 2`. Hoy solo lo hace Terra Fina.

### 3.2 Reglas de composición con la cámara fija (mira al norte)

- **Las caras que miran al sur son las únicas que se ven de frente.** El acabado se invierte ahí. Las de este y oeste se ven de canto y las del norte no se ven. En un foso se ve la pared interior del lado norte.
- **No poner +2 al sur de una zona jugable.** Con la cámara a 45°, una pared de 2,07 u tapa unos 2 u de suelo detrás (casi una casilla). La oclusión (círculo de la V5) es un parche, no un recurso.
- **+2 al fondo de las salas:** de fondo y de mirador. Los fosos y las simas, en medio o al sur, donde se ve su interior.
- **Esquinas redondeadas o rotas**, como ya se decidió en la orilla del agua (MS-273).

### 3.3 Cómo debe verse cada pared (para quitar el papel pintado)

Cada borde de altura (terraza, foso, sima, borde del mapa) se monta con **cuatro capas**. Las tres primeras son de sistema y valen para cualquier mapa; la cuarta es de vestido.

1. **Material de pared por bioma, no prestado.** Un shader de pared propio con:
   - textura de roca o tierra **con mapa de normales** (bosque: tierra con raíces y piedra de los packs Pure Nature o Lost Cave; cueva: roca de Lost Cave; ruinas: el ladrillo del pack que ya va bien);
   - repetición vertical **anclada al nivel** (1 nivel = media repetición exacta), para que una pared de 1 o 2 niveles nunca corte una fila;
   - **degradado vertical**: pie a ~60 % del valor y coronación algo más clara;
   - macrovariación por ruido, para que la misma pared no se repita idéntica en 10 casillas.
2. **Silueta quebrada.** La malla de la pared se subdivide y se empuja hacia dentro y hacia fuera ±0,10–0,15 u con ruido (es la malla propia del terreno: ninguna pieza de los packs se estira ni se aplasta). La coronación lleva un **labio** que vuela 0,1–0,2 u, con hierba o musgo que cuelga, y el pie una **falda** de tierra caída en talud corto. Ya existen `BordePiedras3D` (labio y falda) y la falda del lab de cámara: hay que llevarlos a todos los bordes y darles cuerpo.
3. **Lectura de la altura.** Sombra de contacto en el suelo bajo (franja oscura de ~0,5 u pegada a la pared) y un ligero aclarado del borde de la tapa alta. Con eso se lee qué está arriba aunque la pared quede de canto.
4. **Piezas de vestido** cada 2–4 casillas: sillares o taludes (los `talud_*` del piloto V3), raíces de Lost Cave colgando, rocas al pie, matas en el labio. En ruinas, albardilla o cornisa del pack y algún sillar caído.

Fosos: fondo del mismo material que el suelo de su bioma, oscurecido y desaturado (no un dibujo de cantos ni un gris liso). Paredes con el material de pared de su bioma.

### 3.4 Qué hace falta en código (cuando Pablo decida)

1. **Llevar las terrazas a la maqueta.** `PruebaTest2` lee `; altura x0 y0 x1 y1 n` de cualquier mapa y dibuja las terrazas (hoy es código de Terra Fina). Terra Fina pasa a usarlo.
2. **Pared de altura común** (capas 1–3) para terrazas, fosos y bordes del mapa, con un interruptor para comparar antes y después.
3. **Generador de mapas:** una capa de alturas (pintar +1, +2, −1 y escalera), con las reglas de 3.1 y 3.2 comprobadas (nada de 0 → +2 sin paso, nada de +2 al sur de una sala jugable).
4. **Lab propio** `LabAlturas` (el mapa ya existe) con las cuatro alturas en los tres biomas y tecla de antes / después.

---

## 4. Decisiones que son de Pablo

Están en el tablero, en «Decide Pablo», con mi recomendación:

1. **Subir a +1:** ¿saltando (como hoy) o solo por rampa, escalera o hechizo? Recomiendo **saltando**: ya funciona y no pide piezas en cada borde. El +2 sí exige paso.
2. **Acabado de las paredes:** (A) solo shader (capas 1–3); (B) solo piezas modeladas tipo V3; (C) shader de sistema más piezas cada pocas casillas. Recomiendo **C**: lo de sistema arregla todos los mapas de golpe y las piezas dan la calidad del piloto V3 donde se ve.
3. **Caer a una sima:** ¿sin daño, como hoy, o con un daño pequeño? Recomiendo **daño pequeño**: sin coste, la sima no cuenta como peligro.
