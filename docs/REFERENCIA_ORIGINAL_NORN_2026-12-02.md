# Assets originales de Norn como referencia

Pablo pidió utilizar los assets de Norn para entenderlos antes de crear los nuestros. Se descargan los originales, se resuelven sus enlaces artísticos y se prepara [el muestrario visual](REFERENCIA_ORIGINAL_NORN_2026-12-02.html). Abrir con `E:\magic-symbols\REFERENCIA_NORN.cmd`.

## Qué incluye

- 90 archivos de origen, además de sus metadatos cuando existen: 20 materiales elementales, 8 materiales de partículas enlazados, 9 prefabs elementales, efectos de impacto, shaders, includes, compute, perfiles y scripts directamente referenciados.
- 8 texturas originales enlazadas: circle, glow1, glow2, cloud_2x2_hardshadow, bubble_soap, drop_trsp y dos atlas de salpicaduras splat02 de 3×3. Pertenecen a Epic Toon FX según las rutas del repositorio.
- 11 capturas originales de las pruebas Unity de Norn: líquido grueso/fino, baba naranja, veneno, capas, contacto, uniones, fuego y contexto jugable.
- Archivos sin modificar en `E:\magic-symbols\referencias\norn_elementales\originales`, capturas en su subcarpeta `capturas`, procedencia, enlaces y SHA256 en `manifest.json`.

Repositorio: https://github.com/uuh8/Norn-The-Lost-Spells, commit fijo `e057f26b961dcdab327f138689d92c53608f4272`, correspondiente a la referencia main solicitada. El clon de consulta continúa en `output/referencias/norn-lost-spells`. No se modifica su código.

## Qué significa para nuestras piezas

| Pieza | Recurso real de Norn | Uso de la referencia |
|---|---|---|
| Agua / baba en vuelo | MeshFilter con malla interna Unity 10207 y material específico | La esfera no es un modelo artístico de baba. Comparar color, normal y brillo. |
| Agua / baba acumulada | Campo de líquido y superficie generada | Estudiar continuidad y bordes, no buscar un FBX de charco. |
| Baba húmeda | Sticky, material naranja brillante | Su aspecto original difiere de nuestro verde provisional. |
| Residuo sólido | FixedSolidWorld, paleta ocre y selección por identificador de vértice | Separar residuo sólido de líquido; el .mat DriedSlimeProjectile conserva valores azules y no demuestra el aspecto final del residuo de mundo. |
| Vapor / gas tóxico | RealGasWorld y campo Texture3D de ejecución | La densidad y el movimiento no están contenidos en un PNG de humo. |
| Impactos | Partículas enlazadas a gotas, nube, burbuja y salpicaduras | Ver la imagen base y sus materiales por separado. |
| Recipientes de nuestro puzle | No son parte de los prefabs elementales revisados | Diseñar recipiente, cavidad y colisión aparte. |

ElementWater / ElementWaterCore calculan ruido, gradiente triplanar, profundidad, Fresnel y espuma. Sus ranuras de imagen vacías no indican una textura perdida. RealGasWorld conserva `_GasDensity` vacío porque la densidad llega durante la ejecución; los colores originales son vapor (0.78, 0.88, 0.94), gas tóxico (0.34, 0.75, 0.12), extinción 1.6.

## Límites de la referencia

Las capturas son evidencia histórica incluida en el repositorio, no una nueva ejecución del commit ni de Godot. No hay captura original de vapor o residuo en la selección; se entregan sus fuentes y parámetros sin inventar una imagen equivalente.

Los originales Unity/URP no están convertidos ni conectados al patio jugable. La carpeta tiene `.gdignore` para evitar que Godot intente importarlos. Sus futuras traducciones deben identificarse como adaptaciones y conservar una comparación con estas fuentes. Los paquetes Unity/URP y su runtime no se copian: dos GUID externos siguen sin resolver, registrados explícitamente en el manifest (script asociado a materiales y shader de partículas). Las dependencias artísticas localizables por metadatos sí se han descargado. El conjunto no constituye un proyecto Unity autónomo ni una autorización de redistribución de assets de terceros.

## Verificación

102 comprobaciones sin fallos: SHA256 de 90 copias de origen y 11 capturas, cabeceras PNG y compilación del JavaScript del HTML. Se inspeccionaron visualmente las capturas de agua, baba y fuego. La apertura automática del navegador falló al inicializar su herramienta; no se afirma una comprobación interactiva del HTML. El lanzador abre el archivo local con el navegador predeterminado.

Herramienta reproducible: `E:\magic-symbols\tools\preparar_referencia_norn.cjs`, con plantilla `referencia_norn_plantilla.html`. Requiere el clon y sus dependencias descargadas; si falta un archivo, escribe `pendientes.json` y detiene la generación. No descarga ni ejecuta binarios.
