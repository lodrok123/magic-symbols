# Revisión del interior de la Torre Verde · 11/12/2026

> **HISTÓRICO (27/12/2026).** Documento de su fecha: describe el proyecto como era entonces y puede contradecir lo de hoy. Lo que vale está en `docs/DECISIONES_VIGENTES.md` y en el código. Se conserva porque queda algo suyo sin cerrar o sin recoger en otro sitio.

Revisión hecha sin cambiar nada del juego. Revisé `escenas/interior_torre.gd`, las cinco plantas (`escenas/interiores_sumicio/Torre_0..4_*.tscn`, que Pablo montó a mano el 15/11 en el commit `af4ad838`), la visita y fotos nuevas con la cámara del interior. Las fotos están en `docs/capturas/revision_torre_2026-12-11/` y se rehacen con `herramientas/captura_torre_plantas.gd`, que necesita ventana. Son de una partida con la admisión y el uniforme recogido.

## Lo que funciona

- Cinco plantas que se cambian andando por la escalera, con un fundido. `prueba_torre_plantas` da 0 fallos.
- Marimanta y los cofres solo se ven en su planta. El umbral de la puerta solo existe abajo.
- Cada planta se distingue por sus muebles: pupitres, atril, anaqueles, camas y el escritorio.

## A. Juego y código (arreglos pequeños)

| # | Qué pasa | Dónde |
|---|---|---|
| A1 | **Hay dos Marimantas y la del aula no habla.** Cuando se recoge el uniforme aparece `MarimantaEnAula` en la planta baja (foto p0), pero la que da el encargo y la recompensa está en el despacho de la planta 4. Si sales del despacho sin hablar con ella, el objetivo dice «Habla con Marimanta en la Torre Verde», la ves en el aula y con E no pasa nada. | `monte_sumicio_visita.gd:410-412`, `_interactuar` |
| A2 | **Rótulos flotantes de edición en las cinco plantas.** Son textos 3D sobre la pared: «Planta baja · sala de lectura», «Salida», «Archivo de mapas · cerrado», «Celda de Mid»… En el despacho hay dos encimados y no se leen (foto p4). El HUD ya dice en qué planta estás. | nodo `Rotulos` de cada `Torre_*.tscn` |
| A3 | **Los pétalos y las hojas del exterior flotan dentro de la torre**, sobre el cielo (fotos p2 a p4). | partículas del mundo, no las apaga `_entrar` |
| A4 | **El objetivo dice «en la Torre Verde» cuando ya estás dentro**, y no dice a qué planta subir. | `_objetivo_libre()` |
| A5 | **Nada de la torre se usa, salvo Marimanta y los cofres.** La celda de Mid es decorado: dormir o guardar quedó sin conectar el 14/11. El archivo de mapas «cerrado» no reacciona a la E. Los aprendices no dicen nada y los libros y el atril no se pueden leer. Son justo los «motivos para volver» que pide el plan. | — |

**A1 a A5 hechos (12/12, Pablo: «haz los arreglos A1–A5 de la torre»):**

- A1: la Marimanta del aula habla y te manda al despacho; su frase cambia con el encargo (`_hablar_con_maestre_en_aula`).
- A2: los rótulos se esconden al jugar (`interior_torre.gd`, `_preparar_planta`); en el editor se siguen viendo.
- A3: los pétalos y las hojas del exterior se apagan al entrar en la torre y vuelven al salir (`_ambiente_exterior`).
- A4: dentro, el objetivo dice «Sube al despacho, arriba del todo, y…» hasta que estás en la planta 4.
- A5: catorce cosas se usan con E (`USOS` en `interior_torre.gd`): los aprendices hablan, el atril y dos anaqueles se leen, el archivo de mapas contesta que está cerrado, el escritorio se mira y la cama de Mid (celdas, la del suroeste) llena vida y tinta y guarda la partida.
- Fotos de los diálogos: `usos_a1_maestre_aula.png`, `usos_a5_cama.png`, `usos_a5_archivo.png`.

## B. Lo que se ve (es tu distribución: decides tú)

1. **Por dentro es una caja cuadrada de tablones, y por fuera, un torreón redondo de granito.** El suelo y las paredes tienen la misma madera y el mismo tono, así que no hay contraste (todas las fotos). El plan del 14/11 decía muro de granito con musgo.
   - **Madera hecha (11/12, Pablo: «usa una madera que sea correspondiente con la fachada del edificio»).** Las tablas del suelo y de los paños llevan ahora el castaño oscuro de las galerías, y las barandillas, los pilares, la ventana y la escalera, el naranja de las barandillas de fuera. Los colores están medidos en la textura de la fachada. Comparación: `lamina_madera_fachada.png`. Siguen abiertas la forma cuadrada y la piedra.
   - **Color por planta hecho (12/12, Pablo: «mejora los interiores para hacerlos más variados, ahora mismo cromáticamente solo hay marrón y satura»).** Los muros son ahora un zócalo de granito (el gris de la fachada) con encalado de un color por planta: crema en el aula, verde salvia en el estudio, azul pizarra en la biblioteca, cal blanca gastada en las celdas y verde botella en el despacho. El aula tiene suelo de losas de granito. Cada planta tiene alfombras de lana (terracota, añil, vino, ocre y verde azulado, carmesí) y su propia luz: fría de ventana abajo y en la biblioteca, de vela en el estudio y las celdas, cálida en el despacho. Comparación: `lamina_color_plantas.jpg`. Se rehace con `python herramientas/color_plantas_torre.py`; los colores se cambian en `arte/suelo_meshy/muro_torre_*.tres` y `alfombra_torre_*.tres`, y las alfombras y luces se mueven en el editor (nodos `Alfombras` y `Luces` de cada planta).
   - **Densidad mágica (12/12, decisión de Pablo MS-363: «también puedes añadir más densidad ya que tenemos más assets (del tipo mágico)»).** Cristales rojos y azules en los rincones (con su brillo de color), plantas que brillan, frascos, velas y una linterna sobre mesas y anaqueles: de 5 a 8 piezas por planta, del pack Lost Cave. Son marcadores en el nodo `Magia` de cada planta (metadata/pieza): se mueven en el editor y `interior_torre.gd` carga la pieza al montar. El pack está fuera de git: en una máquina sin él la torre sale sin ellas. Su emisión se baja y se tiñe solo aquí (la cueva no cambia).
2. **La sala flota en el cielo.** Hecho en parte (12/12): la cámara de la torre tiene el fondo en penumbra en vez del cielo. Por encima de las paredes se ve el azul del fondo, con los pétalos. Con un fondo en penumbra, o una pared más alta al norte, se leería como un interior.
3. **El primer plano tapa la sala.** La cámara mira desde el sur, así que los muebles de la mitad sur se ven de espaldas, desenfocados y cortados:
   - en la biblioteca, los anaqueles del sur son un bloque naranja (foto p2);
   - en el despacho, el escritorio y el sillón de Marimanta están en primer plano y ella, en la otra punta, de pie junto a la ventana (foto p4);
   - en las celdas, las camas del sur salen cortadas (foto p3).
4. **El «hueco central» es una barandilla sobre suelo.** No hay hueco ni se ven las plantas de abajo, y la barandilla tiene un lado abierto por el que se entra. Tal como está, parece un corral en mitad de la sala.
5. **Mid se ve muy pequeña.** La cámara fija abarca la sala entera, de 7 × 7 casillas, y la mitad está vacía.
6. **Las cinco plantas comparten el mismo cascarón**: ventana, escalera, barandilla y luz. Solo cambian los muebles. Una luz propia por planta ayudaría a distinguirlas: velas en las celdas, luz de ventana en la biblioteca, cálida en el despacho.

**B3 a B5 hechos (12/12, Pablo: «haz también B3 a B5 de la torre y añade elementos de los packs dentro con sentido»):**

- **B3, el sur despejado.** Ya no queda nada alto entre la cámara y la sala:
  - en la biblioteca, los tres armarios de mapas pasan a la pared este; ese es ahora el archivo, y el ayudante está delante;
  - en el estudio, el tercer puesto de pupitres sube al este, junto al cuarto;
  - en el despacho, Marimanta da un paso al frente (`PUNTOS`, casilla (0,−1)). Detrás de ella quedan su escritorio y el sillón bajo la ventana, con los dos cofres a los lados. La estantería pasa a la pared oeste y el velador al rincón del noreste;
  - en las celdas, las camas del sur se quedan: son bajas y, con la cámara nueva, ya no salen cortadas.
- **B4, el ojo de la torre.** El hueco central es ahora un hueco de verdad. Es un pozo cuadrado de granito con barandilla por los cuatro lados, sin entrada, y el suelo está recortado alrededor. Por él sube un haz de luz verde que nace en una piedra rúnica con un cristal, en el centro del aula, y en el despacho acaba en un cristal que flota y gira. En cada planta se mira con E. Las piezas son `arte/piezas/sumicio/ojo_torre.tscn` y `ojo_torre_base.tscn`, y el haz usa `arte/suelo_meshy/haz_torre_sumicio.gdshader`.
- **B5, Mid más grande.** La cámara de la torre está más cerca y es más cerrada: FOV de 58 a 40, a 9,6 m de Mid. A la altura de Mid sigue cabiendo el ancho de la sala, así que no se mueve de lado. Solo acompaña a Mid de norte a sur y frena en los bordes. El ángulo no cambia. Mid sale el doble de alta.
- **Piezas de los packs, cada una donde tiene sentido:**
  - aula: el estandarte del trisquel junto a la ventana y un banco de espera junto a la puerta;
  - estudio, que es Herboristería: la mesa de síntesis, hierbas secándose en la pared oeste, cestos de recolección y una planta de muestra;
  - biblioteca: un cesto de pergaminos junto al archivo, una pila de libros por colocar y el estandarte;
  - celdas: una jarra de agua en cada arcón, el taburete de Mid con su libro y las mochilas (Lost Cave);
  - despacho: el estandarte detrás del cofre del uniforme, un banco para la audiencia y libros y cartas en el escritorio.
- **Para retocarlo:** las piezas están en los nodos `Vestido` y `Atrezo` de cada planta y se mueven en el editor. Atrezo son marcadores de Lost Cave, como Magia. Se rehace con `python herramientas/distribuir_torre.py`; después, `python herramientas/color_plantas_torre.py`, que ya no borra el Vestido.
- **Fotos:** `lamina_b3b5_plantas.jpg` (antes y ahora), `b3_audiencia_despacho.png` y `b3_archivo_mapas.png`.

## Orden recomendado

1. **A1 a A4 (los hago yo, en una sesión corta):**
   - La Marimanta del aula te manda arriba: «Te espero en mi despacho».
   - El objetivo dice «Sube al despacho (planta 4)».
   - Los rótulos se esconden al jugar y se siguen viendo en el editor.
   - Las partículas del exterior se apagan al entrar.
2. **A5, la celda de Mid:** que con E se pueda descansar o guardar, y una frase para cada aprendiz.
3. **B, cuando lo decidas** (pregunta en el tablero). Propuesta:
   - muebles altos solo al norte y a los lados, y la mitad sur libre o con piezas bajas de cara a la cámara;
   - el escritorio de Marimanta detrás de ella;
   - muro de piedra y suelo de losas o tablas más oscuras;
   - fondo en penumbra;
   - un hueco central de verdad, o quitar la barandilla.
