# Cofre raro (entre común y épico): plan

27/12/2026. Láminas de Pablo: `lamina_vistas.webp` (cinco vistas) y `lamina_apertura.webp` (seis viñetas). 

**Estado (27/12/2026): fases 1, 2 y 3 hechas; sin jugar. Fase 4 sin empezar.** Comparación: `comparada_juego.png` (lámina | juego). Tamaño elegido: 0,95.

Lo que cambió respecto a este plan al medir la lámina:
- El pestillo no sube girando del todo: salta hacia delante (60°) y, con la tapa abierta, cae y descansa sobre el canto.
- En la viñeta 04 la tapa está a unos 42-45°, no a 50.
- El brillo se pinta sobre las paredes del hueco, sin luz: la luz cian volvía amarilla la madera.

Diferencias que se quedan:
- La tapa abierta de la lámina tiene una esquina cortada que no está en sus vistas cerradas; el modelo sigue las cerradas.
- Las vistas de tres cuartos son más altas y hondas que las rectas; el modelo sigue las rectas.
- El marco del pestillo es casi cuadrado al levantarse y alargado al cerrarse; en el modelo es siempre alargado.
- Sin el contorno oscuro del dibujo, y con vetas más suaves.

## Lo que hay hoy

| Cofre | Ancho × alto × fondo cerrado, en el juego | Apertura |
|---|---|---|
| Común | 0,61 × 0,72 × 0,60 | rápida (`Cofre3D`: 0,4 s de anticipación + clip de 0,53 s) |
| Épico | 0,97 × 0,69 × 0,74 (caja del modelo, que viene girado 12°) | ceremonia con cámara |
| Legendario | medida pedida: 1,6 de ancho | ceremonia larga con runa y libro |

- El contrato de `presentacion/cofre_3d.gd` pide dos nodos hermanos, `cofre_cuerpo` y `cofre_tapa`, con el origen de la tapa en la bisagra y el frente hacia +Z.
- La calidad «raro» no existe en `Objetos.CALIDADES`. `Cofre3D` lee ese diccionario sin respaldo al soltar las motas, así que hay que añadirla.
- El material común del juego (`Ocluso3D`) conserva la emisión: la gema puede brillar.

## Medidas de la lámina

- Alto = 0,60 del ancho. Fondo = 0,52 del ancho.
- Alero de la tapa 462 px, cumbrera 378, borde del cuerpo 430, base del cuerpo 365, patín 415.
- Colores de partida (con la luz del dibujo): azul `5372ad`, celeste `8dd8f9`, madera `d58c3b`, patín `9e633a`, correa `eaa563`, metal `564744`, gema `47a3e7`.

**Tamaño.** Es un cofre bajo: a 0,85 de ancho mide 0,51 de alto y se vería menor que el común (0,72). Se parte de 0,95 (0,57 × 0,49) y se decide con 0,85 / 0,95 / 1,05 junto al común y al épico, desde la cámara del juego.

## Fase 1 · Modelo

Por script de Blender en `herramientas/blender/cofre_raro/`, reutilizando `bosque03/taller.py` (tablas con bisel, filo gastado y color horneado en una textura).

1. **Cuerpo** (`cofre_cuerpo`): cuatro paredes inclinadas y huecas de verdad, listones de esquina, marco del borde, fondo, dos patines curvados con cuatro tacos, placa con la gema, mitad fija de las bisagras.
2. **Tapa** (`cofre_tapa`, origen en la bisagra): tejado a cuatro aguas azul con cumbrera celeste, dos correas con remaches, interior de madera con dos travesaños, chapa del cierre.
3. **Pestillo** (`cofre_pestillo`, hijo de la tapa, origen en su propio eje): el marco metálico con el hueco.
4. Añadir al taller: tonos `azul`, `celeste`, `miel` y `correa`, una raíz vacía con cuerpo y tapa como hermanos, y el pestillo colgado de la tapa. El taller mira a +Y de Blender (-Z en Godot): este cofre se modela mirando a -Y.
5. La gema lleva material propio con emisión, para encenderla sin tocar el resto.

**Se cierra cuando** las cinco vistas, puestas junto a la lámina con la misma cámara, coinciden en silueta, proporción, color y número de piezas, y se lee bien desde la cámara del juego.

## Fase 2 · Apertura

| Viñeta | Qué pasa | Tiempo de partida |
|---|---|---|
| 01 | Cerrado, gema en reposo | — |
| 02 | El pestillo salta hacia arriba y la gema da un destello | 0,00–0,25 s |
| 03 | La tapa sube unos 8° y sale luz cian por la rendija | 0,25–0,45 s |
| 04 | Tapa a unos 50°, resplandor cian en el fondo | 0,45–0,70 s |
| 05 | Tapa abierta (unos 100°, con un pequeño rebote), motas cian | 0,70–0,95 s; ahí cae el botín |
| 06 | El brillo se apaga; interior de madera, vacío | 0,95–1,60 s |

- Clips en el GLB: `cerrado`, `pestillo` y `abrir` (este último con el pestillo ya levantado, para que un cofre cargado como abierto quede bien).
- En `Cofre3D`: si hay `cofre_pestillo`, la anticipación lo levanta en lugar de hacer temblar la tapa dos veces, que en la lámina no pasa. Los demás cofres no cambian.
- El brillo sale del fondo del cofre. La cubierta plana que hoy tapa el hueco no se usa: este cofre sí tiene interior.
- La jugadora hace el gesto corto que ya tiene (`abrir_cofre_pequeno`); se ajusta para que la mano llegue cuando salta el pestillo. Se reutilizan los sonidos `creak` y `cofre_tapa`.

**Se cierra cuando** las seis viñetas coinciden, cada una con su captura al lado.

## Fase 3 · Ponerlo en el juego

- `nucleo/objetos.gd`: calidad `raro` entre `comun` y `epico` (el orden cuenta al elegir el color del aviso), en azul.
- `presentacion/ui/marco_calidad.gd`: marco azul. `prueba_tema_interfaz` exige uno por calidad.
- `presentacion/cofre_3d.gd`: reconocer `raro` por el id.
- `escenas/puzle/puzle_datos.gd`: `modelo=raro` y su escena. **Otra sesión lo tiene modificado sin guardar en git**: cambio mínimo y sin arrastrar lo suyo.
- `escenas/puzle/puzle_clases.gd`: sin columna de luz para el raro (saldría sola al existir la calidad).
- `mundo/pieza_3d.gd` y `herramientas/generador_piezas.gd`: medida, colisión y controlador. Generar solo esta pieza; regenerar todas pisaría retoques.
- Botón «Raro» en `LabCofresCeremonia3D` (`tools\probar_cofres.cmd`).

**Pruebas:** ampliar `prueba_cofres_ceremonia` y `prueba_cofre_estados` con el raro (cerrado, abrir, cargar abierto, aparecer, abrir dos veces) y pasar `prueba_tema_interfaz`, `prueba_bd` y `prueba_puzle`.

## Fase 4 · Reparto (después de verlo)

Añadirlo al generador de mapas con su lista de premios y cambiar algunos cofres comunes. Los mapas tienen 1047 cofres sin modelo, 73 épicos y 44 legendarios. No se toca ningún mapa hasta que Pablo dé por bueno el cofre.

## Quién hace qué

Opus: comparación con la lámina, color, forma y ritmo. Sonnet: scripts, integración y pruebas. Las fases 1 y 2 van seguidas; la 3 puede empezar cuando el GLB tenga los tres nodos, aunque falte pulir.

## Dudas de la lámina y qué se hará si Pablo no dice otra cosa

1. **El cierre cambia entre viñetas.** En la 01 hay una chapa con dos remaches; de la 02 en adelante solo se ve el marco con el hueco. Se hará con la chapa fija en la tapa y el marco girando hacia arriba hasta taparla.
2. **Nombre y alcance.** «Raro», azul, como calidad completa; de momento ningún objeto pasa a ser raro.
3. **Apertura rápida**, sin cámara de ceremonia: la lámina no enseña ninguna y así queda por debajo del épico.
4. **Premios:** mejores que el común y sin quitarle los suyos al épico. Lista por decidir en la fase 4.
