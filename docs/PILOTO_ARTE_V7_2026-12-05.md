# Piloto de arte V7 · fases A a D (5/12/2026)

Ejecución de las fases A–D de `PLAN_PILOTO_ARTE_V7_2026-12-05.md`. La fase E (extender, galería final, entrega completa) no se ha hecho: no se pidió.

## Dónde verlo

- Jugar: `tools\probar_piloto_arte.cmd` (abre la V7; `probar_piloto_arte.cmd v6` abre la V6 para comparar).
- Capturas: `docs/capturas/piloto_arte_v7_2026-12-05/` (14 vistas, base y piloto, y controles de agua, combate, HUD y ortográfica).
- Copia para revisar con comparación V6 | V7 lado a lado: `C:\Users\pablo\Documents\magic-symbols\revision_piloto_arte_v7_2026-12-05\` (subcarpeta `v6_v7`).
- Escena: `laboratorios/piloto_v7/PilotoArteV7.tscn` (guion `piloto_arte_v7.gd`, hereda de la V6).

## Qué cambia respecto a la V6

**A · Preparación.** Herramienta de medida de imagen (`herramientas/medir_imagen_arte.py`: percentiles de luminancia, rango, sombra, familias de verde, cálido). Carpeta `piloto_v7` de la otra sesión absorbida (su guion queda como `piloto_arte_v7_otra_sesion.gd.txt`; `composicion.gdshaderinc` sigue ahí sin usar). El recorte de coste salió de sustituir las copas de cartas con transparencia por copas opacas en volumen.

**B · Luz, valor y paleta.** Sol de tarde más bajo y cálido; sombra real del dosel con masas que solo proyectan sombra (capa propia, excluida del sol del agua) fuera de nueve claros; sombra del suelo fría que resta ambiente; bruma fría al fondo; carta de verdes por familia (prado, helecho, copa, hiedra, ocre de otoño); granito dorado en vez de gris.

**C · Suelo, árboles y piedra.** Prado de carta con tierra cálida y sendero más estrecho; ruido símplex sin costura (se va la trama «de tejido»); árboles propios de Blender por script (`herramientas/blender/piloto_v7_arboles.py` → `arte/piloto_v7/*.glb`: robles, olmos, abedules, matas y un roble hito de 15,5 u junto al puente) con copa en volumen (`v7_copa.gdshader`); piedra con shader propio y hiedra que cuelga desde la coronación de muros y talud.

**D · Sotobosque, cebos y atmósfera.** Flores en masa por zona (lavanda en la entrada, margaritas en la ribera, lupinos en la subida y la terraza); corros y grupos dirigidos hacia el camino; petroglifos que brillan, cofre al otro lado de la poza, setas con lucecita, columna de motas sobre el altar, rayos de luz por claro, hojas que caen.

## Contratos

`herramientas/captura_piloto_arte_v7.gd`: 103 OK, 0 fallos. Agua: diferencia media RGB [3,9 · 5,5 · 1,8] y [6,8 · 6,6 · 2,0] sobre 255 (contrato < 8). No se han tocado los archivos del agua ni `_sol`.

## Coste (1080p, RTX 3070, `medir_piloto_arte_v7.gd`)

| Vista | Mediana | p95 | V6 |
|---|---|---|---|
| Entrada | 6,2 ms | 9,5 ms | 17,6–19,8 ms |
| Puente | 6,8 ms | 10,1 ms | |
| Santuario | 4,8 ms | 8,9 ms | |

Cabe en 16,6 ms con margen, aunque Pablo decidió que la V7 no tiene tope («belleza primero»).

## Medidas de imagen (media de las 14 vistas)

| | V6 | V7 | Objetivo del plan |
|---|---|---|---|
| p10 de luminancia | 78 | 69 | más bajo |
| Rango p90 − p10 | 81 | 93 | el doble |
| Masas en sombra | 18 % | 19 % | 30–45 % |
| Familias de verde | 3,7 | 5,8 | 5 o más |
| Ancho de tono de los verdes | 36° | 55° | |
| Piedra y tierra cálidas | 70 % | 86 % | |

**No cumplido:** la sombra. Antes de aclarar el santuario (quitar el árbol de la terraza y subir la piedra en sombra) estaba en 24 % con rango 98; al dejarlo legible bajó a 19 % y 93. El rango mejora un 15 %, no el doble. Paleta y calidez sí cumplen.

## Defectos conocidos

- La piedra al sol queda lisa y beige: poca textura en bloques grandes (puente, altar, losas).
- Margaritas demasiado densas y uniformes en la ribera del puente.
- Hierba rala a distancia; peldaños más grises que los muros.
- Tramado visible en un tronco cercano de la poza; restos de hielo y humo del precalentado en la entrada.
- Petroglifo de la bifurcación algo brillante.
- El cofre es decorado, no se abre.
- **No está jugado a mano:** las comprobaciones son automáticas (contratos y capturas). Combate, hechizos y ratón sin probar por una persona.

## Fase E (6/12/2026)

Pablo: «sigue con la fase E, me gusta la dirección». Antes, el mismo día: las briznas parecían metidas en el suelo; medidas, no estaban hundidas sino cortas (14 cm de mediana) y se alargaron al doble con el pie oscuro.

**Extendido al resto del mapa**

- Casa de castro, claro del brasero, bosque del norte y orilla de la poza: grupos de helecho y musgo, setas con lucecita, flores en masa (lupinos en el norte, lavanda junto al brasero, margaritas en la poza), petroglifos que brillan en el castro y en el norte, y un rayo de luz por claro. Un claro nuevo en el paso entre el castro y el brasero.
- Brasero encendido: brasa que alumbra el corro de sillares y chispas que suben.
- Regla de colocación: un árbol con el sendero o un sitio de parada justo al norte se queda en mata (2 árboles afectados).

**Defectos de A–D corregidos**

- Piedra al sol con manchas medias, grano y vetas de escorrentía; a contraluz recibe un rebote cálido y se lee violeta, no negra (casa de castro y anillo del santuario).
- Hiedra con huecos de hoja y borde más roto.
- Matas sin rayas (racimos más pequeños).
- Margaritas del puente a poco más de la mitad y más repartidas; petroglifo de la bifurcación menos brillante.
- Sombra: más masas de dosel, sombra del suelo más honda y la hierba recibe menos luz de ambiente (copia propia del shader, el de `Hierba3D` no se toca).

**Contratos y coste**

103 OK, 0 fallos. Agua [3,9 · 5,5 · 1,8] y [6,9 · 6,6 · 2,0] sobre 255.

| Vista (1080p, RTX 3070) | Mediana | p95 |
|---|---|---|
| Entrada | 7,4 ms | 12,3 ms |
| Sendero | 7,7 ms | 13,4 ms |
| Puente | 7,5 ms | 11,2 ms |
| Escalera | 5,5 ms | 10,0 ms |
| Santuario | 5,6 ms | 10,3 ms |
| Casa de castro | 6,9 ms | 10,9 ms |
| Brasero | 7,2 ms | 10,7 ms |
| Combate (5 enemigos, 6 lanzamientos) | 8,0 ms | 15,8 ms |

**Medidas de imagen (media de 14 vistas)**

| | V6 | V7 tras A–D | V7 tras E | Objetivo |
|---|---|---|---|---|
| p10 de luminancia | 78 | 69 | 58 | más bajo |
| Rango p90 − p10 | 81 | 93 | 101 | el doble (162) |
| Masas en sombra | 18 % | 19 % | 24 % | 30–45 % |
| Familias de verde | 3,7 | 5,8 | 5,6 | 5 o más |
| Piedra y tierra cálidas | 70 % | 86 % | 83 % | más cálido |

**Galería:** `C:\Users\pablo\Documents\magic-symbols\revision_piloto_arte_v7_2026-12-05\galeria\index.html` (cortinilla V6 / V7 en las 14 vistas).

**Sin hacer o sin cumplir**

- Sombra en 24 % y rango +25 %: por debajo del objetivo del plan.
- Lámina compuesta frente a las referencias: no se montó; la galería enlaza el tablero de referencias.
- En la sombra la hierba queda más oscura que el suelo que tiene debajo.
- La hiedra del muro de la terraza aún se lee en paños; tronco tramado en primer plano en la poza; restos del precalentado en la entrada; el cofre es decorado.
- Sin jugar a mano.

## Lo que quedaba tras la fase E (6/12/2026)

Pablo: «sigue con lo que queda».

- **Cofre:** se abre al llegar a él (a menos de 1,5 u), con el cofre del juego (`Cofre3D`): anticipación, tapa, ráfaga dorada; su luz se apaga después. No da botín. Probado por script: cerrado → abriendo → abierto.
- **Poza:** fuera el tronco tramado del primer plano; la regla de cámara baja ahora 7 árboles a mata (antes 2).
- **Hiedra:** la cortina tapa las juntas de los sillares y varía más de largo. Mejora, pero en el muro de la terraza aún se adivinan los paños.
- **Sombra:** suelo más hondo en sombra y pie de la hierba algo más claro, para que hierba y suelo no se separen tanto.
- **Lámina frente a las referencias:** `revision_piloto_arte_v7_2026-12-05\lamina_referencias_v7.jpg` (miniaturas del tablero de Tiny Glade, Hob, Trine 4 y Ori junto a cuatro vistas de la V7). La genera, con la galería, `herramientas/galeria_piloto_arte_v7.py`.

Contratos: 103 OK, 0 fallos; agua [4,0 · 5,5 · 1,9] y [6,9 · 6,6 · 2,0]. Coste: 5,3–8,0 ms de mediana en las siete vistas; 8,6 ms con combate (p95 18,1).

Medidas (media de 14 vistas): p10 60, rango 100, sombra 25 %, familias de verde 6,2, cálido 78 %.

**Lectura de la lámina.** Frente a las referencias, la V7 sigue siendo más clara y más plana: en Tiny Glade, Hob y Ori la mitad del cuadro está en sombra y las copas ocupan buena parte del encuadre; aquí la sombra es un cuarto y desde A4 se ven sobre todo prado y troncos. Las briznas se leen grandes y puntiagudas frente al césped de masa suave de Hob.

**Sigue pendiente**

- Sombra en 25 % (objetivo 30–45 %): ir más lejos es una decisión de gusto y de lectura del combate (tarjeta en «Decide Pablo»).
- Restos del precalentado en la entrada: los deja el precalentado de efectos de la maqueta del juego (`prueba_test2.gd`), no el piloto; no se ha tocado.
- Sin jugar a mano.
