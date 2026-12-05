# Piloto de arte de la cueva · V1 (6/12/2026)

Petición de Pablo: «vamos a hacer lo mismo que hicimos en las revisiones de arte en bosque pero en la cueva. Revisa qué se hizo y prepara
un piloto de arte para el bioma; acuérdate de que aquí las referencias son distintas».

## Cómo verlo

- **Galería base / piloto con cortinilla (10 vistas):** `C:\Users\pablo\Documents\magic-symbols\revision_piloto_cueva_v1_2026-12-06\index.html`
- **Jugarlo:** `E:\magic-symbols\tools\probar_piloto_cueva.cmd`
  - **Ctrl+F1:** alterna el piloto y la base.
  - **Ctrl+1 … 7:** salta de sala (boca, galería, charca de cristales, mina, santuario, oeste, este).
  - **Ins / Supr:** cámara. Arranca en la A4, la misma del piloto del bosque.
- **Afinar:** todo son constantes al principio de `laboratorios/piloto_cueva/piloto_cueva_v1.gd`.

## Qué se hizo en el bosque y qué se repite aquí

| En el bosque | En la cueva (esta V1) |
|---|---|
| Escena propia de laboratorio que se alterna con la base (Ctrl+F1) | Igual: `laboratorios/piloto_cueva/PilotoCuevaV1.tscn` |
| Se compone para la cámara A4 | Igual |
| Referencias fijadas antes de tocar (Tiny Glade, Hob, Trine 4, Ori) | Las de la cueva: captura estilo Fae Farm y la cueva de Free Taro de Kena |
| Primero luz, valor y paleta; después suelo, piezas y composición (plan V7) | Esta V1 es solo luz, valor y paleta |
| Capturas base / piloto, medidas de imagen y de coste, galería con cortinilla | Igual |
| No se toca el juego ni el agua | No se toca ningún archivo de la cueva de prueba ni del agua |

La base no parte de cero. Es la cueva de prueba de Terra Fina (`PruebaCuevaTerrafinaLuz`) con lo ya aceptado: el suelo de la prueba 59 y
la luz de antorchas. Se respeta lo que salió de las 40 pruebas de suelo: suelo más claro que los muros, nada de azul-violeta dominante,
musgo como geometría y fuego naranja.

## Diagnóstico de la base frente a las referencias

Con la cámara A4 la base se ve así:

1. **El suelo manda y es plano.** Entre el 60 y el 80 % de la imagen es un llano gris oscuro sin variación.
2. **La oscuridad no tiene color.** Todo es gris neutro; la saturación media es 0,11.
3. **Los muros son siluetas negras**, sin volumen ni tono.
4. **Las antorchas casi no llegan al suelo.** Están clavadas entre rocas y su luz se queda en el muro.
5. **El agua brilla pero no alumbra:** la orilla no recibe nada de su color.
6. **Lo lejano no se hunde.** En perspectiva se ve un llano gris hasta el fondo: parece una explanada de noche, no una cueva.
7. **No hay aire:** ni polvo, ni bruma, ni haces de luz.

## Qué hace la V1

| # | Cambio | Dónde se afina |
|---|---|---|
| 1 | **Oscuridad con color:** ambiente verde azulado apagado y niebla de profundidad que hunde lo lejano | `LUZ_PILOTO` |
| 2 | **Charcos de luz cálida:** antorchas y braseros alumbran más, y cada antorcha de pared lleva una luz de rebote delante del muro | `FUEGO_*`, `REBOTE_*` |
| 3 | **El agua alumbra:** 17 luces turquesa a ras de agua, solo cerca de las orillas | `AGUA_*` |
| 4 | **Brillo natural:** cristales con más energía y alcance, y 37 luces pequeñas en plantas luminosas, cristales menudos y setas | `FRIO_*`, `BRILLOS` |
| 5 | **Los muros se leen:** luz de contorno fría que solo da a las rocas de muro; fuera el tinte que las oscurecía | `CONTORNO_*` |
| 6 | **Pozos de luz:** tres claraboyas con su haz (boca, charca de cristales y santuario) | `POZOS`, `POZO_*` |
| 7 | **Aire:** bruma baja sobre el agua y motas de polvo | `BRUMA_*`, `MOTAS` |
| 8 | **Suelo:** un punto más claro y casi neutro (gris claro, ni pardo ni azul) | `SUELO_*` |

Regla de color: **lo cálido es solo fuego; lo frío (turquesa) es agua, cristal y planta luminosa.**

## Medidas

Imagen (`herramientas/medir_imagen_arte.py`, media de las vistas):

| | Base | Piloto |
|---|---|---|
| Saturación media | 0,18 | 0,26 |
| Valor más oscuro (p10, de 0 a 255) | 18 | 30 |
| Valor más claro (p90) | 68 | 84 |
| Separación luz / sombra (p90 − p10) | 50 | 54 |

- En la **charca** el salto se nota de verdad: orilla teñida de turquesa, muros con volumen, antorcha al fondo.
- En las **galerías abiertas** (vistas 2, 5, 6 y 10) la separación de valor **no mejora** (de 34–41 baja a 28–35). Gana color, pero el
  suelo sigue siendo un llano uniforme. Es el límite de esta V1.

Coste de GPU a 1600 × 900 (tiempo de render del viewport, RTX 3070):

| Vista | Base | Piloto |
|---|---|---|
| Galería con antorcha | 13,6 ms | 17,8 ms |
| Charca de cristales | 25,9 ms | 26,9 ms |
| Mina | 18,3 ms | 26,1 ms |
| Panorámica de la charca (A1) | 37,6 ms | 49,8 ms |

**La base ya no llega a 60 fps con la cámara A en tres de las cuatro vistas**, antes de añadir nada. El piloto suma entre 1 y 12 ms.
No se ha optimizado nada (belleza primero, como en el bosque), pero aquí el problema de coste es de la escena de prueba, no solo del piloto.

## Lo que la V1 no resuelve

1. **Composición del suelo.** Sigue siendo el protagonista en las galerías. Hace falta lo que hizo la V8 en el bosque: cosas que tapen,
   afloramientos, relieve, masas de planta y zonas de paso frente a rincones.
2. **Muros bajos.** En perspectiva los muros parecen rocas sueltas sobre un llano. Faltan masa al fondo y algo que cierre por arriba.
3. **Muros más claros que el suelo** en algunas salas sin fuego (oeste). La regla es la contraria.
4. **Vegetación.** Helechos verde vivo sueltos y setas repartidas una a una; sin recolorear ni agrupar.
5. **Piedrecitas rojizas** repartidas como confeti.
6. **Orilla.** El canto del agua sigue siendo un escalón; las rampas de la prueba 59 se ven poco desde A4.
7. **Pozos de luz.** El haz se nota poco y el de la charca aclara toda la sala; necesitan un boquete con forma y algo debajo (raíces, un árbol).
8. **Coste.**

## No comprobado

- No está jugado a mano: solo capturas automáticas (0 fallos al cargar y alternar base y piloto).
- Combate y hechizos dentro del piloto: sin probar. Las luces nuevas no dan sombra, así que no deberían tapar avisos, pero no lo he visto.
- El titileo de las luces va apagado en las capturas; en el juego las luces de fuego titilan y las de rebote no.
- No hay lámina frente a las referencias: no tengo en disco las dos imágenes de Pablo (Fae Farm y Free Taro).

## Archivos

| Archivo | Qué es |
|---|---|
| `laboratorios/piloto_cueva/PilotoCuevaV1.tscn` | La escena |
| `laboratorios/piloto_cueva/piloto_cueva_v1.gd` | El piloto (hereda del laboratorio de cámara) |
| `laboratorios/piloto_cueva/rayo_cueva.gdshader`, `bruma_cueva.gdshader` | Haz de los pozos y bruma del agua |
| `herramientas/captura_piloto_cueva_v1.gd` | Capturas base / piloto y coste (`-- medir`) |
| `herramientas/galeria_piloto_cueva_v1.py` | Galería con cortinilla |
| `tools/probar_piloto_cueva.cmd` | Lanzador |
| `docs/capturas/piloto_cueva_v1_2026-12-06/` | Capturas originales (sin commit) |

Para repetir las capturas:

```
C:\Users\pablo\Downloads\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64_console.exe --path E:\magic-symbols --fixed-fps 60 --resolution 1600x900 -s res://herramientas/captura_piloto_cueva_v1.gd -- medir
python E:\magic-symbols\herramientas\galeria_piloto_cueva_v1.py C:\Users\pablo\Documents\magic-symbols\revision_piloto_cueva_v1_2026-12-06
```

## Propuesta para la V2

Como en el bosque (V7 → V8): cuando la luz convenza, el siguiente salto es la composición. Dos caminos, a decidir por Pablo (tarjeta en
«Decide Pablo»):

- **A · Mapa propio pequeño** a partir del plano de cueva de la V8 (lago como ventana, gran cristal, pozo de luz con árbol, fogón del
  campamento). Permite componer suelo, muros altos y hitos para la cámara A4. **Recomendada.**
- **B · Seguir sobre Terra Fina**, vistiendo el suelo y los muros sala a sala.
