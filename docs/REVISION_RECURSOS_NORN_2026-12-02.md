# Shaders, texturas y mallas del laboratorio: revisión con Norn

2 de diciembre de 2026. Revisión e integración solicitadas por Pablo. [Galería y texturas](REVISION_RECURSOS_NORN_2026-12-02.html).

Referencia examinada: copia local de Norn `main`, commit `e057f26b961dcdab327f138689d92c53608f4272`, en `output/referencias/norn-lost-spells`. Se han leído los shaders y constructores de geometría de esa revisión. Las técnicas se adaptan a Godot y a la paleta del juego; no se importan materiales de Unity ni se copian sus recursos de arte.

## Resultado de la revisión

La conexión anterior sí utilizaba el shader del chorro, pero **su material de juego no asignaba las texturas de cáusticas y flujo que sí asignaba la comparación**. Ahora ambos usan el mismo constructor de materiales completos, `presentacion/elementos/recursos_elementales.gd`. También se corrigen el interruptor de contacto del vapor, el reloj del componente independiente y el filtrado entre fotogramas de su atlas.

| Referencia de Norn | Qué aporta | Aplicación en nuestra base |
|---|---|---|
| `ElementWater.shader` y `ElementWaterCore.hlsl` | Coordenadas mundiales para mantener fase entre piezas; proyección triplanar, ruido procedural, Fresnel y espuma por profundidad | El chorro usa posición/normal mundial y espuma de contacto, conservando las cáusticas y los tonos existentes. Botón «Espuma contacto sí / no» para comparar |
| `ElementLiquidSurfaceLighting.hlsl` | Funciones visuales compartidas entre variantes de geometría; parámetros de paleta aislados por material | Constructor común para el material del laboratorio y el de los emisores reales. Texturas compartidas, parámetros independientes |
| `WorldWaterVolumeMeshBuilder.cs` | Cruces/vértices compartidos y geometría indexada en su extracción Surface Nets | Se indexa nuestro marching tetrahedra por arista del campo. Conserva todos sus triángulos y normales; no se sustituye el algoritmo por Surface Nets |
| `WorldWaterVisualDensityFilter.cs` | Filtrado visual separado de cantidades físicas; distinto tratamiento para agua apoyada y aérea | Se mantiene la separación existente: orilla 2D desde `AguaSim3D`, superficie 3D para gotas; la revisión no modifica cantidades ni colisiones |
| `RealGasVolume.shader` | Densidad 3D, mezcla temporal, raymarch con recorte contra profundidad, ruido mundial | La nube del laboratorio y el vapor material ya aplican esa estructura. Conservamos la adaptación ortográfica/perspectiva y OpenGL/Vulkan |
| `FixedSolidMaterial.shader` | Diferencia hielo/residuo por identidad de material, brillo y Fresnel, sin alterar geometría | Catalogado para una futura presentación de sólidos de campaña. El taller conserva materiales de demostración y su malla fusionada |
| `ElementFireParcelSurface.shader`, `ElementFireParcelSplat.shader`, `FireParcelAppearance.hlsl` | Apariencia mundial común entre malla cercana y billboard distante; mezcla alfa para controlar la acumulación de energía | Referencia para una siguiente integración de fuego. No se reemplaza el fuego de campaña: las once estaciones actuales no prueban ese nuevo renderer |

Fuentes directas de la revisión: [agua](https://github.com/uuh8/Norn-The-Lost-Spells/blob/e057f26b961dcdab327f138689d92c53608f4272/Assets/_Project/Art/Elemental/Shaders/ElementWater.shader), [núcleo de agua](https://github.com/uuh8/Norn-The-Lost-Spells/blob/e057f26b961dcdab327f138689d92c53608f4272/Assets/_Project/Art/Elemental/Shaders/ElementWaterCore.hlsl), [iluminación compartida](https://github.com/uuh8/Norn-The-Lost-Spells/blob/e057f26b961dcdab327f138689d92c53608f4272/Assets/_Project/Art/Elemental/Shaders/ElementLiquidSurfaceLighting.hlsl), [geometría](https://github.com/uuh8/Norn-The-Lost-Spells/blob/e057f26b961dcdab327f138689d92c53608f4272/Assets/_Project/Scripts/Rendering/ElementField/WorldWaterVolumeMeshBuilder.cs), [gas](https://github.com/uuh8/Norn-The-Lost-Spells/blob/e057f26b961dcdab327f138689d92c53608f4272/Assets/_Project/Art/Shaders/RealGasVolume.shader), [sólidos](https://github.com/uuh8/Norn-The-Lost-Spells/blob/e057f26b961dcdab327f138689d92c53608f4272/Assets/_Project/Art/Shaders/FixedSolidMaterial.shader).

## Inventario real del laboratorio

| Elemento | Shader/material | Texturas | Malla |
|---|---|---|---|
| Agua apoyada | `agua_base.gdshader`, `agua_redonda.gdshader`, declaraciones/fragmento compartidos | Datos A/B e hielo generados por simulación; flujo y topes del mapa; máscara R8 de regiones; profundidad/pantalla del motor; normal de detalle si el mapa la configura | Malla inicial de respaldo y `ArrayMesh` por regiones, con UV/UV2 para cobertura y perfil; normales analíticas |
| Chorro/gotas | `liquido_volumen.gdshader`, funciones de `agua_toy.gdshaderinc` y contacto propio | `assets/vfx/lelu_noise/T_Noise_Wf4.png` → `causticas`; `T_Noise_W5i.png` → `flujo`; profundidad del motor | Campo 3D y marching tetrahedra, normales de gradiente e índices por arista; los nodos/ArrayMesh se reutilizan |
| Vapor de hoja | `vapor_suave.gdshader` | `art/fx/vapor.png`, atlas 768×512, 6×4 fotogramas de 128; profundidad del motor | `QuadMesh` del emisor `GPUParticles3D`, mirando a cámara |
| Vapor procedural | `humo_contacto.gdshader`, material local a partir de `HumoRegla.material_de` | `assets/vfx/lelu_noise/T_CloudNoise_Tiled.png`; profundidad del motor | Quads en `MultiMesh` de `HumoRegla` |
| Nube persistente | `gas_campo.gdshader` | `ImageTexture3D` RG8 generada: densidad anterior/actual; profundidad del motor. El detalle es procedural, sin imagen de nube adicional | Caja que delimita el campo; no es la superficie de cada bocanada |
| Baba, líquido en capas y sólidos | Materiales estándar de demostración, colores de tipo o de vértice | Sin texturas de imagen específicas | Primitivas para leer cantidades; sólidos fusionados con normales/colores y colisión de las mismas caras |

Las tres imágenes del material compartido se precargan desde rutas explícitas. No se duplican al crear cada emisor. Los mapas de simulación son datos, no imágenes de color, y no deben importarse como sRGB. Las imágenes de ruido existentes tienen mipmaps desactivados en su importación; esta revisión conserva esa decisión global y no modifica las importaciones compartidas con otros efectos. El atlas mantiene filtrado dentro del fotograma con medio texel de margen, evitando muestrear el vecino.

## Correcciones integradas

1. Material completo de líquido: las dos texturas y los siete parámetros de paleta se asignan igual en laboratorio y juego. Las instancias pueden ajustar parámetros sin cambiar los otros emisores.
2. Espuma del chorro por contacto y detalle en coordenadas mundiales, siguiendo las referencias de Norn. La lectura de profundidad usa el helper que distingue Vulkan y OpenGL.
3. Geometría indexada por arista: reduce la duplicación sin soldar mediante tolerancias ni mover posiciones. El fondo conserva los índices al reutilizar mallas.
4. El vapor de hoja siempre recibe el valor del interruptor de contacto, incluido cero. Antes, al desactivarlo quedaba el shader suave instalado por el emisor original.
5. El componente `vapor_compuesto_3d.gd` avanza por sí solo al colocarlo fuera del banco. Los relojes del laboratorio y del taller lo desactivan y avanzan manualmente una única vez.
6. El agua acepta `enlazar(null)` sin acceder a un material inexistente y sincroniza la prioridad de dibujo de sus parches con la del material base.

## Medición y validación

Caso controlado de dos gotas: **516 triángulos**. Antes: 1.548 vértices sin índices, 37.152 bytes de posiciones/normales. Después: **260 vértices y 1.548 índices**, **12.432 bytes** incluidos índices: 66,5 % menos datos de geometría. Es el tamaño de esos arrays, no la memoria total de Godot. La prueba reconstruye los triángulos por sus índices y comprueba posiciones y normales contra la versión anterior.

No se afirma una reducción general de CPU: la extracción sigue en GDScript y el diccionario de aristas también cuesta trabajo. En las capturas la última extracción del chorro real puede superar 20 ms; depende de las gotas y la resolución. La mejora comprobada aquí es compartir datos de vértice y mantener un material completo y consistente.

`prueba_recursos_elementales`: **22 comprobaciones**, salida 0, `TOTAL DE FALLOS: 0`. Incluye texturas efectivamente asignadas al emisor real, paleta, atlas, independencia de materiales, ambos estados del contacto, reloj independiente, igualdad de geometría y enlace vacío. Regresiones `prueba_base_elementos` (36), `prueba_laboratorio_elementos_integrados` (21) y `prueba_agua_vapor_completo_escena` (16): salida 0 y sin errores de script/shader.

Once capturas nuevas con Forward+/Vulkan en `docs/capturas/revision_recursos_norn_2026-12-02/`, y otras once con Compatibility/OpenGL en `output/revision_recursos_norn_2026-12-02/opengl/`. Logs de esta revisión en esa carpeta de salida. No hay commit ni push.

## Verlo

```bat
cd /d E:\magic-symbols
LAB_ELEMENTOS.cmd
```

En la primera pestaña: «4 · Chorro y gotas» para ver el material completo y alternar espuma; «2 · Vapor y contacto» para probar el interruptor. En la segunda: «Chorro instalado» muestra el componente que usa el juego. La galería enlazada al principio muestra también las imágenes fuente de cáusticas, flujo y vapor.
