# Cabezas de recambio del varón

1/1/2027. Pablo: «Vamos ahora a generar caras para multiplicar las posibilidades junto al color del pelo».

- `lamina_cabezas_varon_v1.png`: su lámina, doce caras (01 a 12).
- `lote_1.png`: las cuatro de arriba (01 a 04) en una imagen de 2 × 2, sin los números. Es lo que se mandó a Meshy.
- `cabezas_lote_1_meshy.glb`: lo que devolvió (30 créditos, malla densa de 1,78 M de triángulos). **Una sola cabeza**, la 03, no cuatro:
  Meshy toma varias caras parecidas por vistas del mismo personaje. `cabezas_lote_1_vistas.png` la enseña por cuatro lados.
  Con las piezas del cantero el lote funcionó (objetos distintos); con caras, no.

- `lote_a.png` y `cabezas_lote_a_meshy.glb` (segundo intento, 30 créditos, 2,66 M de triángulos): las caras 04, 07, 08 y 12 en fila sobre
  una peana común, para que Meshy las leyera como un solo objeto con cuatro bustos. **Otra vez una sola cabeza**, y mezcla de varias (la
  piel de la 04, el bigote de la 07): `cabezas_lote_a_vistas.png`. Está instalada como `cabeza_bigote_var`.

- `piezas/` (tercer intento, 30 créditos, 1,68 M de triángulos): ocho piezas sueltas recortadas de la lámina con
  `arte/meshy/recortar_pelo_lamina.py` (cuatro peinados, dos barbas, dos bigotes; `lote_piezas_1.png`). **Otra vez un solo objeto:** una
  cabeza gris sin cara con un pelo, unas cejas y un bigote (`piezas_lote_1_vistas.png`). Sin usar.

**Conclusión: todo lo que Meshy lee como partes de una cara lo funde en UNA cabeza,** sean caras enteras o pelo y barbas sueltos, y no se
elige cuál. Un lote así cuesta lo mismo que una cabeza sola (30 créditos), sin control. El lote solo funciona con objetos que no son cara
(la ropa del cantero).

La 03 está instalada como prueba del sistema (`cabeza_03_var`, `arte/modelos/ropa_var_cabeza_03.glb`):

    herramientas/rig/blender_nube.sh -b --factory-startup --python herramientas/rig/colocar_kit.py -- \
        arte/meshy/entrada/cabezas_varon/cabezas_lote_1_meshy.glb arte/modelos/habitante_varon_encaje.glb <colocada>/cabeza_03.glb \
        herramientas/rig/kit_cabezas_varon.json cabeza_03
    CUERPO=habitante_varon GODOT=<godot> herramientas/rig/instalar_prenda.sh cabeza_03 <colocada>/cabeza_03.glb \
        rigido_sobre=mixamorig_Head:1.40 material=piel_cara

Cómo funciona y qué queda: `docs/GUIA_SKILL_PERSONAJES_MODULARES.md`, encargo F.
