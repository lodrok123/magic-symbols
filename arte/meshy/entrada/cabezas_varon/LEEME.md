# Cabezas de recambio del varón

1/1/2027. Pablo: «Vamos ahora a generar caras para multiplicar las posibilidades junto al color del pelo».

- `lamina_cabezas_varon_v1.png`: su lámina, doce caras (01 a 12).
- `lote_1.png`: las cuatro de arriba (01 a 04) en una imagen de 2 × 2, sin los números. Es lo que se mandó a Meshy.
- `cabezas_lote_1_meshy.glb`: lo que devolvió (30 créditos, malla densa de 1,78 M de triángulos). **Una sola cabeza**, la 03, no cuatro:
  Meshy toma varias caras parecidas por vistas del mismo personaje. `cabezas_lote_1_vistas.png` la enseña por cuatro lados.
  Con las piezas del cantero el lote funcionó (objetos distintos); con caras, no.

- `lote_a.png` y `cabezas_lote_a_meshy.glb` (segundo intento, 30 créditos, 2,66 M de triángulos): las caras 04, 07, 08 y 12 en fila sobre
  una peana común, para que Meshy las leyera como un solo objeto con cuatro bustos. **Otra vez una sola cabeza**, y mezcla de varias (la
  piel de la 04, el bigote de la 07): `cabezas_lote_a_vistas.png`. Estuvo instalada como `cabeza_bigote_var`; ya no.

- `piezas/` (tercer intento, 30 créditos, 1,68 M de triángulos): ocho piezas sueltas recortadas de la lámina con
  `arte/meshy/recortar_pelo_lamina.py` (cuatro peinados, dos barbas, dos bigotes; `lote_piezas_1.png`). **Otra vez un solo objeto:** una
  cabeza gris sin cara con un pelo, unas cejas y un bigote (`piezas_lote_1_vistas.png`). Sin usar.

**Lo que sí funcionó: `lote_12/`.** Pablo generó las doce de una vez desde la web de Meshy, con topología inteligente a 25 000 caras
(«por smart topology y 25k me permite hacer los 12»): un modelo con las doce cabezas separadas, enteras (con nuca y cuello) y fieles a la
lámina. `doce_cabezas_meshy.fbx` (53 224 triángulos, 68 trozos) y su textura de 2048 px, común a las doce. La imagen que mandó no consta.

**Mi conclusión de antes era falsa.** Escribí que Meshy funde en una sola cabeza todo lo que lee como caras. Eso pasó en mis tres intentos
por la API, no en el suyo. La diferencia está en el MODELO (investigado el 1/1/2027, sin gastar): «Smart Topology» no es un ajuste de la
malla sino otro modelo de generación (`meshy-t2.5`, de 100 a 30 000 caras; la documentación dice de su hermano `meshy-t2` que «mantiene
separadas las partes del modelo»). Mis tres lotes fueron con el modelo denso (`latest`, comprobado en el historial de tareas). Por la API se
pide igual que en la web: `herramientas/rig/meshy_generar.py <salida.glb> <lámina.png> --inteligente 25000`, 15 créditos con textura.
La API acepta la petición (comprobado con una imagen vacía, que no genera ni cobra); una generación real por esa vía está SIN PROBAR.

Las doce están instaladas (`cabeza_01_var` a `cabeza_12_var`) y repartidas por el sorteo. De 3 000 a 5 800 triángulos cada una y unos
590 px de textura; en el juego, con su luz plana, no se distinguen en calidad de la 03 densa de 14 000 triángulos que había de prueba.
Rehacerlas:

    herramientas/rig/blender_nube.sh -b --factory-startup --python arte/meshy/partir_rejilla.py -- \
        arte/meshy/entrada/cabezas_varon/lote_12/doce_cabezas_meshy.fbx <partidas> 4 3          # c01.glb ... c12.glb
    herramientas/rig/blender_nube.sh -b --factory-startup --python herramientas/rig/colocar_kit.py -- \
        <partidas>/cNN.glb arte/modelos/habitante_varon_encaje.glb <colocada>/cabeza_NN.glb herramientas/rig/kit_cabezas_varon.json cabeza_NN
    CUERPO=habitante_varon GODOT=<godot> herramientas/rig/instalar_prenda.sh cabeza_NN <colocada>/cabeza_NN.glb \
        rigido_sobre=mixamorig_Head:1.40 material=piel_cara

Los dos modelos de los lotes 1 y A se quedan aquí como registro, sin usar: la 03 densa y la del bigote se quitaron del juego al entrar
las doce (la segunda era una mezcla de varias caras).

Cómo funciona y qué queda: `docs/GUIA_SKILL_PERSONAJES_MODULARES.md`, encargo F.
