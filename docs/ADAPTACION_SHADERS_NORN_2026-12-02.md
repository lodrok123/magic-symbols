# Shaders Norn adaptados para la prueba

Pablo pidió adaptar los shaders para probarlos antes de depurarlos y crear la versión propia. La adaptación vive en `E:\magic-symbols\presentacion\elementos\norn`. La base habitual sigue siendo la opción de arranque de `MUESTRA_MATERIALES.cmd`.

## Cómo probar

1. `E:\magic-symbols\PRUEBA_NORN.cmd`: abre el patio con la adaptación seleccionada. **F8** alterna la base actual y Norn sin reiniciar ni cambiar cantidades. Fuego/Tierra para baba, Fuego/Hielo para receptor, Viento para separar aceite; F11/F12 para guardar/restaurar.
2. `E:\magic-symbols\LAB_NORN_SHADERS.cmd`: banco aislado con doce muestras, selector, giro de cámara y perspectiva/ortográfica. Ver las notas de cada muestra: algunas vistas A son controles, no equivalentes propios existentes.
3. [Galería de la adaptación](ADAPTACION_SHADERS_NORN_2026-12-02.html): capturas nuevas de Godot. [Originales de Unity](REFERENCIA_ORIGINAL_NORN_2026-12-02.html): referencia histórica separada.

El cambio de estilo refresca las superficies de las piezas; las emisiones nuevas usan el estilo seleccionado. Las emisiones ya lanzadas terminan su vida con el estilo de nacimiento. Esto evita mezclar una comparación visual con una mutación del inventario.

## Qué está adaptado

| Fuente original | Adaptación | Fidelidad y diferencias |
|---|---|---|
| ElementWater.shader / ElementWaterCore.hlsl | liquido.gdshader | Hash/value noise, gradientes analíticos triplanares, dos frecuencias y velocidades, mezcla de normales, profundidad, Fresnel, espuma y alfa. Colores y parámetros de los .mat originales. Luz PBR Godot en lugar de URP. |
| M_ElementWater_Handwritten, M_ElementSticky_Projectile, M_ElementPoison_Projectile | materiales.gd / parametros.gd | Valores extraídos de los originales. Sticky es naranja. Los valores del material son locales a cada instancia. |
| FixedSolidMaterial.shader | solido.gdshader | Colores de hielo y residuo, exponente de brillo 12–100, residuo menos especular y Fresnel de hielo. Se usa un uniforme de tipo: nuestra malla usa COLOR como color real y no como ID/255. Ambientación y sombras dependen de Godot. |
| RealGasVolume.shader | gas.gdshader | Ray marching de 16 pasos, ruido mundial, variación 0.3–1.25, perturbación 0.08 m, extinción 1.6, composición y corte por profundidad. Caja centrada, reconstrucción inversa de profundidad y soporte ortográfico/perspectiva/dentro del volumen. |
| Campos RGBA de vapor/tóxico anterior/actual | gas.gdshader / emision_vapor.gd | El shader acepta RGBA de dos especies o RG de anterior/actual escalar. El enlace de nuestro campo usa RG y un tipo explícito. No inventa una mezcla de especies que no existe en la simulación propia. Sin el halo de chunks de Unity: la caja contiene el campo local y se descarta el muestreo fuera de ella. |
| FireParcelAppearance.hlsl / ElementFireParcelSurface.shader | fuego.gdshader | Color mundial, núcleo según orientación y deformación de punta, RGB HDR originales y composición alpha. ArrayMesh de prueba en lugar del StructuredBuffer; sin solver GPU, superficies calculadas ni LOD próximo/lejano de Norn. |
| Texturas Epic Toon FX enlazadas por sus prefabs | impacto.gdshader / impacto.gd | Atlas 3×3/2×2, margen de medio texel, billboard y contacto suave. Shader equivalente de partículas unlit; no es una traducción exacta del shader externo ausente ni de todas las curvas ParticleSystem del prefab. Cada impacto inicia su propia secuencia. |

La GPU recibe las fórmulas adaptadas, no ejecuta C# ni compute de Unity. El commit de referencia es `e057f26b961dcdab327f138689d92c53608f4272`. Los originales permanecen intactos. `tools/generar_parametros_norn.cjs` verifica su SHA256 y regenera los datos de veinte materiales.

## Enlace al patio y al banco

En el patio: agua dentro de caldera/pila, baba húmeda, tapón/residuo, mezcla con identidades propias, vapor emitido al calentar e impacto de salpicadura. Agua/aceite/salmuera conservan sus colores e identidades: no se convierten en veneno por usar el shader nuevo. Las colisiones, sólidos y reglas de los puzles no dependen de estos shaders.

El campo de vapor del efecto es **visual** y usa nuestro transporte con semilla de concentración y vida de tres segundos; no añade masa al inventario. Máximo cuatro campos simultáneos por emisor. El vapor recuperable de juego continúa usando su inventario/solver propio. `gas_visual_3d.gd` puede seleccionar el shader adaptado al enlazar su campo en el proceso experimental.

El banco incluye agua, baba, veneno, hielo, residuo, vapor, tóxico, fuego, salpicadura, nube de partículas, gota y burbuja. A/B comparten cámara, luz y geometría. El gas comparte semilla y campo estático, con detalle animado. Las posiciones mundiales distintas producen fases distintas del ruido. Para fuego, sólidos y partículas se rotula cuando A es solo un control. En los atlas se usa nuestra hoja de vapor como referencia visual de tamaño, no como equivalente de impacto.

No se sustituyen todavía el shader del estanque/agua de terreno, los proyectiles generales, ni el sistema de fuego de campaña. Estos conservan sus contratos complejos de hielo, corriente, refracción, geometría y reacciones; lo que se prueba ahora es la adaptación de aspecto en el patio y las muestras aisladas. Los casos de fuego, hielo y veneno adicionales se revisan en el banco.

Las cuatro texturas originales de partículas se leen directamente del paquete local de referencia ignorado por Godot. Esta prueba requiere ese paquete y no está preparada como exportación autónoma. Antes de integrar arte propio, sustituir esas referencias por los recursos elegidos para el proyecto.

## Validación y coste

- `prueba_adaptacion_norn.gd`: **15 comprobaciones**, salida 0: valores originales críticos, materiales independientes, acceso al atlas, reloj por impacto, enlace del campo, balance de cantidad y cambio de estilo sin mutar estado.
- `prueba_materiales_nivel.gd`: **19 comprobaciones**, salida 0.
- `captura_patio_norn.gd`: **33 comprobaciones**, salida 0, sin errores de script/shader: libro y proyectiles reales, puertas, paso andando, extracción, guardado/restauración y F8 de ida/vuelta conservando las cuatro piezas. Nueve capturas del patio.
- `captura_adaptacion_norn.gd`: doce muestras más dos cámaras de vapor, catorce PNG. Compilación/render de las cinco familias de shader en Forward+/Vulkan, salida 0 y sin errores de script/shader. Selector, cambio de proyección y ambos botones de giro comprobados mediante sus señales, sin fallos. Inspección visual de agua, baba, sólidos, gases, fuego, salpicadura y recipientes.
- Regresiones: base elemental **36**, laboratorio integrado **21**, todas sin fallos.

La primera captura del patio intentó comparar después de que el escenario liberara su escena; se corrigió el punto de comparación antes de la descarga y se repitió. Se corrigió el orden de los triángulos de la malla de fuego y se fijó un fotograma de atlas para las capturas estáticas; el banco interactivo mantiene su animación.

No se afirma mejora de rendimiento: falta medir bajo carga. El líquido procedural sustituye lecturas de imágenes por ruido y gradientes; el gas añade 16 muestras por píxel cubierto y transporte/actualización de textura para las nubes visuales. Capar emisiones no sustituye un perfil de CPU/GPU. El objetivo actual es decidir visualmente qué conservar.

Logs definitivos: `output/adaptacion_norn_2026-12-02/prueba_final.log`, `nivel.log`, `patio_final.log`, `capturas_verificadas.log` y las dos regresiones. Capturas nuevas en `docs/capturas/adaptacion_norn_2026-12-02` y `docs/capturas/patio_norn_2026-12-02`. Sin commit ni push.
