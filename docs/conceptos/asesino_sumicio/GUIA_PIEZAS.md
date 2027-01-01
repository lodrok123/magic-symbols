# Guía para los agentes que hacen piezas

Lee antes `PLAN_AGENTES.md` (contrato de medidas y reglas) y las firmas de `herramientas/blender/asesino/taller.py`.

## Lanzar
- Usa la herramienta PowerShell (Bash falla). Blender, siempre por
  `powershell -ExecutionPolicy Bypass -File herramientas\blender\asesino\lanzar.ps1 <guion> -Argumentos "..." [-Filtro regex]`.
  El lanzador reparte turnos: nunca hay más de 3 Blender a la vez. No lo esquives.
- Las comprobaciones, rápidas: parte tu guion en trozos por argumento y lanza los independientes a la vez. Cada trozo,
  alrededor de un minuto. Itera la forma con `T.CALIDAD = 2` y pocas muestras; juzga siempre con calidad final.
- Cachea: si tocas un trozo, no vuelvas a esculpir los demás (guarda cada trozo en su .blend dentro de
  `output/asesino/partes/tmp/<parte>/`).
- Toca solo tu archivo. Nada de git. Si hay que borrar algo que no creaste tú, no lo borres: dilo.

## Trampas del taller
- En los ruidos, `escala` es frecuencia (celdas por unidad; el personaje mide ~1). `surcos` da [0,1] con 1 en la línea:
  `d + surcos*prof` talla.
- Lo lento son los `tubo_curva`: pocos puntos. El vóxel real es `voxel*CALIDAD`.
- `superficie`: `dP/du x dP/dv` tiene que mirar hacia fuera; si no, invierte `u`.
- Lana: siempre con `pelusa()` encima (tope 60.000 hebras por llamada; parte la pieza si hace falta). Su color sale algo
  cálido: base cerca de `COLORES["verde"]` #334138 mezclada con #2b3020. Puntadas y bordado sobre lana: `separacion≈0.0018`.
- Piel: `COLORES["piel_oliva"]` como base y degradados con `pintar()`; `piel_clara` sale tostada.
- Cuero: el borde gastado dorado sale flojo; refuérzalo pintando con `pintar()` los cantos.
- Pelo: muchos mechones, finos, con curva y largos distintos; pocos y anchos parecen tablas.
- Las muestras de color vienen de una pintura ya sombreada: compara el render con la lámina, no el hex.

## Preparado para el horneado y el esqueleto
- Objetos con nombre claro y pocos grupos lógicos. Nada de modificadores sin aplicar.
- Cada objeto lleva la propiedad `ob["zona"]`: el hueso o la zona a la que pertenece (`cabeza`, `tronco`, `capa`, `brazo_I`,
  `mano_I`, `cadera`, `pierna_I`, `pie_I`... `_I` = izquierda = +X, `_D` = derecha).
- Los pelos sueltos de la pelusa van en objetos aparte con `ob["pelusa"] = 1` (se hornean, no llegan al juego).

## Cuándo está hecho
Compara con el recorte ampliado de la lámina (`T.comparar`) y mira el PNG con Read, a tamaño grande, en tus vistas y en 3/4.
Haz una lista escrita de diferencias en cada vuelta, corrige las mayores y repite; espera hacer al menos 5 o 6 vueltas.
Para cuando un observador que vea los dos dibujos juntos diga «es el mismo personaje, con el mismo diseño», no antes. El
IoU de silueta es solo una ayuda: puede ser alto con una forma equivocada.

Informe final, corto: qué objetos hay, qué se parece menos a la lámina (con franqueza), rutas de las capturas y tiempo de
construcción completo.
