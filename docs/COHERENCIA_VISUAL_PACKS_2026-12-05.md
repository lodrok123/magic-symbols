# Coherencia visual entre packs · análisis y estilo común (5/12/2026)

Petición de Pablo: «tenemos muchos packs con estilos distintos; unifícalos para que estén homogéneos». Corresponde a MS-318.

## 1. Qué se ha medido

Lámina de 64 piezas (9 orígenes × 8 piezas) con la misma luz y la misma cámara, medida con un guion (valor, saturación, detalle fino, número de colores, triángulos, textura, mapas de normal y metal). Carpeta de revisión: `Documents\magic-symbols\revision_coherencia_packs_2026-12-05\`.

| Origen | Valor | Saturación | Cómo está hecho |
|---|---|---|---|
| Pure Nature | 0,46 | 0,57 | Color plano muy saturado, sin textura |
| Stylescape HD | 0,31 | 0,35 | PBR fotográfico, con mapa de normales, oscuro |
| Fantasy Environment | 0,32 | 0,37 | Pintado a mano, con normales |
| Lost Cave | 0,42 | 0,28 | Pintado a mano con metal al 100 % en todas las piezas |
| Stylescape (ruinas) | 0,36 | 0,24 | Color casi plano, apagado |
| Provenzal | 0,47 | 0,37 | Atlas pintado, claro |
| Meshy (IA) | 0,48 | 0,38 | Luz horneada en la textura, 16 colores, mucha malla |
| sh_assets (casa) | 0,78 | 0,27 | Pastel muy claro, 838 000 triángulos |
| Propio | — | — | Sin material: lo pone el piloto |

## 2. Diagnóstico

Hay cinco «manos» distintas y no se diferencian por el modelado, sino por cuatro cosas, en este orden de importancia:

1. **Respuesta a la luz.** Unos packs traen normales y metal (brillan y se oscurecen de otra manera) y otros son mate. Es lo que más delata la mezcla.
2. **Valor y saturación.** La misma roca va de 0,3 a 0,8 de valor según el pack; el verde va de saturación 0,2 a 0,7.
3. **Detalle de la textura.** Fotográfico y fino en Stylescape HD, plano en Pure Nature, con sombras pintadas en Meshy.
4. **Follaje.** Tarjetas con alfa (packs) frente a copas en volumen (propias).

El lenguaje de formas (proporciones, bisel, nivel de detalle de la malla) también difiere, pero eso no lo arregla un material: se resuelve eligiendo qué pack manda en cada familia.

## 3. Qué se ha hecho: el estilo común

`laboratorios/piloto_v7/estilo_comun.gd` clasifica cada superficie de una pieza de cualquier pack en una familia (copa, follaje, helecho, corteza, madera, piedra, metal, objeto) y le pone el material de esa familia. Del material original solo se conserva la textura.

- Piedra → granito dorado del piloto (`v7_piedra`), con musgo y líquenes.
- Corteza y follaje → los del piloto, con la carta de verdes.
- Todo lo demás → `v7_objeto.gdshader` (nuevo): lee la textura suavizada, pone tope a la saturación, mete el valor en el intervalo de la carta, quita brillo y metal, y da la misma sombra violácea con rebote cálido que el resto.
- No se toca lo que emite luz, lo que no recibe luz, lo translúcido, los personajes ni el agua.

### Resultado medido (lámina, por familia; ± es la dispersión entre piezas de packs distintos)

| Familia | Valor antes | Valor después | Saturación antes | Saturación después |
|---|---|---|---|---|
| Piedra (24 piezas) | 0,49 ± 0,20 | 0,66 ± 0,12 | 0,19 ± 0,14 | 0,37 ± 0,09 |
| Follaje (16) | 0,45 ± 0,22 | 0,28 ± 0,07 | 0,45 ± 0,23 | 0,68 ± 0,11 |
| Madera y corteza (9) | 0,41 ± 0,06 | 0,34 ± 0,12 | 0,44 ± 0,08 | 0,46 ± 0,07 |

La dispersión de la piedra baja un 40 % y la del follaje a un tercio. La madera no mejora: troncos (corteza, oscura) y barriles (madera trabajada, clara) caen en dos materiales distintos; es correcto, pero la medida los junta.

### En el piloto V7

Conectado a lo que seguía con el material del pack: flores, setas, juncos, hojarasca, cofre, puente rúnico, brasero, seto seco y escombros. El cambio que se ve es pequeño porque el piloto ya tenía unificados árboles, piedra, hierba y suelo: el puente pasa a ser del mismo granito que el castro y las flores cogen la sombra del bosque. Contratos: 103 correctos, 0 fallos; agua intacta ([3,9 · 5,5 · 1,8] y [6,9 · 6,6 · 2,0] sobre 255); coste 5,7–8,2 ms (antes 5,3–8,0). Para comparar: variable de entorno `V7_SIN_ESTILO=1`.

## 4. Lo que no queda resuelto

- **El salto grande está en el juego, no en el piloto.** Sumicio, las ruinas y la cueva usan los materiales de cada pack tal cual. Llevar el estilo común allí toca código compartido y cambia el aspecto de todo: es decisión de Pablo (tarjeta en «Decide Pablo»).
- **Cada bioma necesita su carta.** La actual es la del bosque de tarde dorada. Cueva y ruinas necesitan su piedra y su luz; con la carta del bosque, Lost Cave sale amarilla.
- **Follaje de Stylescape HD y Fantasy Environment:** con el material común sale oscuro (17 % de negro en SHD). Mejor sustituirlo por los árboles propios, como ya hace el piloto, que intentar salvar las tarjetas.
- **La casa de sh_assets** (pastel, 838 000 triángulos) no encaja ni con material: es de otro lenguaje de formas.
- **Clasificación por nombre:** funciona en las 64 piezas de la lámina tras tres correcciones, pero es frágil. Para el despliegue conviene una tabla por pack en vez de palabras clave.
- No se ha jugado a mano.


## 5. Bosque del juego (5/12/2026, decisión de Pablo: «Sí, bosque primero»)

**Hecho.** `presentacion/estilo_comun_3d.gd` (nuevo) inyecta el embudo de color por familia en el material común del decorado (Ocluso3D), sin sustituirlo: se conservan la transparencia ante la jugadora, el quemado, el viento y el contacto con el suelo. Cuatro enganches en `prueba_test2.gd` (preload, preparar, aplicar en `_plantilla`, tecla). Solo actúa con `estilo == "bosque"`. Interruptor en vivo: **Mayús+F12**; apagado de inicio con `-- sin-estilo-comun`.

**Resultado, sin adornos: el cambio en el juego casi no se ve.** Fotos sin/con en la carpeta de revisión (`juego_1_…`, `juego_2_…`). Motivos:

1. El decorado del bosque del juego ya pasaba por una normalización común (Albedos3D: contraste, valor y saturación; y la paleta de copas). Entre packs ya no había la dispersión que sí tiene la lámina en bruto.
2. Lo que hace que el bosque del juego se vea heterogéneo no es pack contra pack: es el suelo (verde y naranja muy saturados) contra las piezas (verdes pálidos), las copas planas y la luz. Eso es la dirección de arte del piloto V7 (suelo, árboles propios, luz de tarde), no un embudo de materiales.

**No cubierto:** piezas sueltas fuera de lotes (atrezo de mapa, Stylescape `ss_*`, reactivos como seto y tronco, Monte Sumicio). **No comprobado:** no se ha jugado a mano ni se han pasado las pruebas de quemado y disolver con el parche puesto (el shader compila sin errores y los dos niveles fotografiados cargan con 0 fallos).

**Conclusión.** El salto visible en el juego es llevar el aspecto del piloto V7 (suelo, árboles, luz) a un nivel de bosque, no afinar más este embudo.
