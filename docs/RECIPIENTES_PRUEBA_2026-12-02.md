# Recipientes para la prueba jugable

Abrir `E:\magic-symbols\MUESTRA_MATERIALES.cmd`. Se usan los assets propios más próximos por función y silueta, como pidió Pablo. [Capturas del nivel](RECIPIENTES_PRUEBA_2026-12-02.html).

| Función | Asset elegido |
|---|---|
| Origen de agua del condensador | `arte/meshy/blender_interacciones/caldera_abollada.glb` |
| Receptor de agua condensada | `arte/piezas/pila_ofrenda.tscn` |
| Mezcla del decantador | La misma caldera, algo mayor |
| Aceite separado | `arte/piezas/pocion_alq_3.tscn` |
| Agua / salmuera recogidas | `arte/piezas/pocion_alq_0.tscn`, con etiqueta explícita |

Se eligió la pila en vez del cuenco de piedra porque tiene una cavidad visible; el cuenco del catálogo parece prácticamente cerrado por arriba. La caldera también tiene una boca abierta adecuada para ver el contenido.

Los modelos se normalizan por sus límites reales y apoyan en el suelo. Los assets compartidos permanecen intactos. Se sustituyen los bloques de los recipientes en `objetos/material_puzle_3d.gd`, con contenido circular dentro de las cavidades. El receptor vacío no dibuja agua. Las cantidades gobiernan la altura del agua y de las capas; los frascos aparecen cuando existe recogida y muestran identidad y cantidad.

La cerámica/metal oculta las capas inferiores: se ve el líquido superior y al retirarlo aparece el siguiente. Las capas usan material opaco para distinguir su color sin superponer transparencias. El agua mantiene nuestro shader líquido, con fundido de contacto de 0.025 m adaptado a la cavidad. La textura de los frascos es fija y no representa un llenado dinámico: sus etiquetas indican el contenido real.

Esto prueba la integración de recipientes con la base elemental actual. Los originales Unity de Norn siguen en su paquete de referencia; sus shaders no se presentan como ya convertidos.

Las reacciones, recepción de proyectiles, solidez de la baba, cantidades y formato de guardado mantienen su contrato. No se añaden colisiones de los modelos decorativos.

Validación: `prueba_materiales_nivel.gd`, 19 comprobaciones sin fallos. `captura_recipientes_materiales.gd` reutiliza el escenario jugable con libro, proyectiles, apertura de puertas, paso andando, extracción y guardado/restauración; añade cinco primeros planos antes/después. La ejecución final Forward+/Vulkan termina con salida 0 y FALLOS: 0, sin errores de script/shader. Se revisaron las capturas del origen, receptor vacío/lleno y mezcla antes/después de extraer aceite. Se corrigió el tipo de un array en la primera herramienta de captura y la mezcla visual de transparencias de las capas; los registros iniciales quedan como diagnóstico, el válido es `output/recipientes_materiales_2026-12-02/render_final.log`. Capturas en `docs/capturas/recipientes_materiales_2026-12-02`.
