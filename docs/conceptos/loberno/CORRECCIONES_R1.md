# Loberno: correcciones de dirección tras la primera ronda (26/12)

Montaje juzgado: `output/loberno/capturas/todo_lado.png`, `todo_tres_cuartos_detras.png`, `todo_tres_cuartos_delante.png`,
`cabeza_frente.png`. Las proporciones generales de lado casan con la silueta. Lo que sigue, de más a menos grave.

## Para todos: el pelaje

Los mechones de la primera ronda son hojas gordas, rígidas, iguales y de un solo surco: la melena parece una alcachofa
y la cola, escamas. El taller tiene ahora herramienta nueva (mechón «pluma», siembra de tamaños mezclados, color por
mechón, `relieve_pelo` para el pelo corto): lee su receta en la cabecera de `taller.py` y en `prueba_pelo.py`, mira
`output/loberno/capturas/pelo_*.png`, y **quita tus rodeos** (sobrescribir `a`/`b`, `_NS`, pintar por número de vértices).

- Mechones largos y esbeltos, en arco, punta fina a veces partida, veta de pelo, tamaños mezclados, capas con sombra.
- Ninguna zona lisa: donde el pelo es corto, `relieve_pelo`.
- Los cambios de color, en dientes de mechón y con degradado, nunca borde recto ni mancha de borrón.

## Cabeza

1. **Cara de frente estrecha y de máscara.** La frente y las mejillas tienen que ser pelo que se funde con la corona:
   mechones cortos en la frente que suben hacia la coronilla, y mejillas rojas que se abren hacia fuera. El óvalo liso
   con un collar de pétalos alrededor tiene que desaparecer.
2. **Ojos.** Ahora son redondos, de dibujo animado, con cerco negro y pupila centrada. En la lámina: almendra rasgada
   e inclinada (lagrimal bajo y hacia el hocico), más pequeños, medio tapados por el párpado y la ceja; iris amarillo
   con un aro algo más oscuro, pupila pequeña pegada arriba; raya oscura fina que sale del lagrimal hacia el hocico.
3. **Cejas.** Gruesas, pardo-negras, en arco largo desde la sien hasta el entrecejo, con la franja ocre clara encima
   bien visible. Son mechones, no un cordón.
4. **Orejas.** Demasiado altas y estrechas (de frente y por detrás parecen pinchos). Triángulo ancho: base ≈ 0,45,
   alto ≈ 0,75 desde la corona; pabellón abierto hacia delante y afuera; el dorso, rojo abajo y negro en el tercio
   alto y el borde; dentro, un penacho crema mullido de mechones finos que llena la mitad interior.
5. **Crema de la cara.** La frontera crema-rojo es diagonal: sale del lagrimal, baja por el lado del hocico y se abre
   por la mejilla en mechones crema largos que apuntan hacia fuera y abajo. Ahora es una raya horizontal.
6. **Pechera.** Mechones crema largos que cuelgan hacia abajo y algo hacia atrás, apelmazados, no pétalos radiales.
7. **Melena.** Más volumen por arriba y por detrás de las orejas (de lado, la lámina sobresale ≈ 0,15 sobre la tuya en
   la nuca y la cruz) y mechones que barren hacia atrás y abajo, largos, hasta la paletilla.
8. **Boca.** Quita la rayita vertical de gato y el dentado; comisura corta, apenas una línea que baja.
9. **Hocico.** Algo más ancho y con más cuerpo de frente; la trufa es más pequeña y redondeada.

## Cuerpo

1. **Patas flacas y de tubo.** Es lo que más aleja el conjunto de la lámina. Antebrazo ≈ 0,42 de ancho de lado arriba
   y ≈ 0,36 en el carpo; metatarso ≈ 0,38; de frente, casi igual de gruesas. Con volumen de músculo y pelo arriba
   (brazo y muslo anchos, que continúan el tronco), no un palo que sale del vientre.
2. **Zarpas.** Más grandes, altas y bulbosas: cuatro dedos gordos bien separados por surcos hondos, cada uno con su
   garra parda corta y visible. Largo ≈ 0,60, alto ≈ 0,28.
3. **Paso del rojo al pardo.** En la lámina está a media caña (algo por debajo del codo y del corvejón), en dientes de
   mechón rojos sobre el pardo. Ahora queda alto y recto.
4. **Piel lisa.** `relieve_pelo` en todo: mullido en costado, lomo y muslo; fino en las patas.
5. **Muslo y grupa.** Más anca: muslo más ancho y redondo de lado y por detrás (borde exterior X ≈ 0,62).
6. **Manchas.** Más grandes y nítidas en paletilla, lomo y anca (las mayores ≈ 0,30 de diámetro), de borde irregular
   pero limpio, sin cacahuetes ni borrones. Que no las tapen los mechones.
7. **Vientre.** El fleco crema, mullido y desigual, no un peine; la franja crema sube algo por el costado detrás del
   codo. Quita los flecos de detrás del muslo.
8. **Paletilla.** Los mechones rojos sobre el brazo, largos y acostados hacia atrás y abajo; ahora son flecos hacia abajo.

## Cola

1. Mechones «pluma» largos y finos; muchos más y más pequeños que ahora.
2. Más volumen: radio máximo ≈ 0,58; por detrás tiene que verse tan ancha como la grupa.
3. Sin manchas granate.
4. Banda más oscura y violácea (`#30222a`); las dos fronteras, en dientes largos con degradado.
5. Punta crema más larga y aguda, con mechones que se abren.
6. Arranque fundido con la grupa: los primeros mechones, cortos, naciendo desde Y ≈ 1,0 sobre el anca.
