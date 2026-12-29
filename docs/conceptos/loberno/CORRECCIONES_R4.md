# Loberno: correcciones tras la cuarta ronda (26/12)

Montaje juzgado: `todo_lado.png`, `todo_tres_cuartos_detras.png`, `todo_juego.png`, `cabeza_frente.png`.

**Bien, no tocar:** constitución robusta del cuerpo y grosor de patas; manchas (tamaño, opacidad, reparto); cara
(ojos, cejas, franja bajo el ojo, trufa, hocico, anchura del cráneo); calcetines; línea del lomo.

**Lo que falló:** al quitar el estriado, los mechones quedaron pétalos lisos (melena = flor, cola = piña, vientre =
granos). El taller tiene ahora el **mechón blando** (`**T.BLANDO`, con `garfio`, `despegue`, `flecos`, `raiz_ancha`,
`arco_por_lado`, `T.a_mano`) y `T.material` dibuja el pelo fino a resolución de píxel. Mira
`output/loberno/capturas/pelo_melena.png`, `pelo_mejilla.png`, `pelo_cola.png`, `pelo_vientre.png` y las recetas de
`prueba_pelo.py`: ese es el lenguaje aprobado. **Todos los mechones pasan a ese estilo con su receta.**
El crema es `"crema"` de `T.COLORES` (`#dcbc96`); fuera los `#e6cda0` literales.

## Cabeza

1. **Melena** con la receta de melena (largo ≈ 0,95, ancho 0,25, garfio y arco por lado): guadañas largas que barren
   hacia atrás y abajo, en hileras, hasta la cruz. De frente no puede leerse como flor ni salirse del contorno a media
   altura; falta masa arriba entre las orejas (tupé de tres mechones blandos, más alto).
2. **Mejilla** con la receta (seis por lado en abanico, `a_mano` de frente) y **pechera** con la suya, continuas
   entre sí: sin piel lisa bajo la barbilla ni bultos blancos.
3. **Orejas.** Se pasaron de abiertas: cierra la apertura a la mitad, súbelas a la altura del contorno de la
   lámina, y tapa la base con dos o tres mechones de la melena (sin tallo). Mechón crema interior con el estilo
   blando, sin mota que atraviese el dorso. De perfil, más anchas.
4. **Ceja** algo más gruesa (× 1,5), sin terminar en raya fina. Franja tostada de encima, tostado claro (no rosa).
5. **Rojo de la melena** igual al del cuerpo (ahora más saturado).

## Cuerpo

1. **Zarpas.** Cuatro dedos redondos separados de verdad (volúmenes propios con surco hondo entre ellos), garras
   cortas visibles; por detrás, la zarpa no más ancha que 1,25 × la caña.
2. **Vientre.** Fleco con la receta, pero **menos mechones y más grandes** (lee como cordón): 10–12 mechones blandos
   grandes por costado que nacen en la franja crema y barren hacia atrás y abajo. Sin cuña roja entre pechera y franja.
3. **Flecos de patas** con `a_mano` de lado: 3–4 mechones blandos por pata, escalonados (no en fila), pegados a la
   pata, con garfio hacia atrás.
4. **Dientes del calcetín** con la receta, de alturas desiguales para que la frontera no sea horizontal.
5. **Manchas que se funden** en la malla final (trío de la paletilla, dos del lomo, anca): sepáralas; alguna
   poligonal.
6. **Patas traseras por detrás:** marca rodilla y corvejón (el metatarso no es un tubo).
7. **Arranque de la cola:** una hilera de 6–8 mechones blandos rojos cortos sobre la grupa, que monten sobre la raíz
   de la cola y quiten la costura.

## Cola

La de la cuarta ronda se pasó: gorda, corta y en forma de huso. **Vuelve al eje y al largo de la tercera ronda**
(los de `T.artic`: cola_0…cola_4 del contrato, punta en Y ≈ 3,95) y a su perfil, con el radio máximo en 0,64
(sección redonda, algo más ancha que alta como mucho). Se afina poco a poco hacia la punta, como en la vista de lado.

1. Mechones con la receta de cola (0,80 / 0,36 / 0,15, blandos): menos y más grandes que las plumas de la R3.
2. Banda oscura ≈ 25 % del largo, borde deshilachado por color de mechón con azar; unos pocos dientes rojos largos.
3. Penacho: cinco o seis `pluma_curva` blandas grandes que cierran en punta larga (no bola), más los mechones crema
   de alrededor.
4. Raíz: mechones cortos desde Y ≈ 1,0, sin bulto sobre la línea del lomo ni faldón más ancho que la grupa.
