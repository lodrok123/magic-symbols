# Pack «Stylescape HD» (Fab) — piezas `shd_*`

Proyecto de Unreal 5.6 del pack «Stylescape HD» (naturaleza estilizada: Forest, Grassland, Alpine, Alpine_Snow, Desert, Tropical, más un
camino empedrado, un muro de piedra seca y un globo). Son 224 piezas. Licencia de Fab: se puede usar en Godot, pero **no se sube suelto
a un repo público**. En git solo viaja este LEEME; todo lo demás de `arte/stylescape_hd/` se regenera en cada máquina.

No es el mismo pack que `arte/stylescape/` («Stylescape: Ruins», piezas `ss_*`).

Inventario y fotos: `docs/INVENTARIO_PACKS_FANTASY_STYLESCAPEHD_2026-12-02.md` y `docs/capturas/packs_2026-12-02/stylescape_hd/`.

## Qué lo usa

Nada todavía. Se pueden colocar en un mapa con `; atrezo shd_<pieza> x y` (la línea busca también en esta carpeta).

## Cómo regenerarlo (desde la raíz del repo)

1. Extraer `StylescapeNwiro.zip` (7 GB) en `E:\ue_proyectos\StylescapeNwiro`. En `StylescapeHD_56.uproject`, **quitar el plugin `Nwiro`**
   (no está instalado y sin él Unreal no arranca en modo desatendido) y activar `PythonScriptPlugin` y `EditorScriptingUtilities`
   (el mismo bloque `"Plugins"` que tiene `E:\ue_proyectos\StylescapeRuins\StylescapeRuins501.uproject`).
2. Exportar desde Unreal sin abrir el editor (unos 6 min; deja `E:\ue_proyectos\StylescapeNwiro_export`). En cmd:

       set MS_UE_SALIDA=E:\ue_proyectos\StylescapeNwiro_export
       set MS_UE_RAICES=/Game/StylescapeHD
       "E:\UE_5.8\Engine\Binaries\Win64\UnrealEditor-Cmd.exe" "E:\ue_proyectos\StylescapeNwiro\StylescapeHD_56.uproject" -run=pythonscript -script="E:\magic-symbols\tools\ue_exportar_pack.py" -unattended -nop4 -nosplash -NullRHI

   Acaba con 73 «errores» en `informe.json`: 72 son las texturas de los impostores (los carteles con que Unreal pinta los árboles de
   lejos) y 1 el cielo HDR. No se usan.
3. Pasarlo al repo (FBX, texturas a 1K con las normales a OpenGL y `recetas.json`, la receta simple de cada material):

       python tools\preparar_pack_ue.py stylescape_hd

4. Importar en Godot, comprimir las texturas y volver a importar:

       tools\Godot_v4.7.2-stable_win64.exe --headless --path . --import
       python tools\ajustar_import_texturas.py arte/stylescape_hd/texturas
       tools\Godot_v4.7.2-stable_win64.exe --headless --path . --import

5. Crear las piezas (`arte/stylescape_hd/piezas/shd_<malla>.tscn`, escala del juego 0,575 u/m, sin colisión). Tiene que acabar en
   `piezas=224 de 224 · sin color=2` (el logo y el cielo del escaparate):

       tools\Godot_v4.7.2-stable_win64.exe --headless --path . --script res://herramientas/generar_piezas_pack_ue.gd -- stylescape_hd

6. Hojas de contacto (necesita ventana) e inventario:

       tools\Godot_v4.7.2-stable_win64.exe --path . --script res://herramientas/captura_muestrario_pack_ue.gd -- stylescape_hd
       python tools\inventario_packs_ue.py

## Qué hay aquí (todo fuera de git, unos 300 MB)

`mallas/` FBX · `texturas/` PNG a 1K (las `rec__*` son el color con la opacidad metida en el alfa; las `aj__*`, la piedra y la madera acercadas al tono de las ruinas del juego: ver `OBJETIVO` y `FUERZA` en `tools/preparar_pack_ue.py`) · `informe.json` lo que había en Unreal ·
`recetas.json` la receta simple de cada material · `materiales/` `.tres` · `mallas_res/` · `piezas/` · `indice.json` pieza → carpeta del pack,
caja, triángulos, materiales.

Los materiales son `StandardMaterial3D` (color, relieve, rugosidad, oclusión, recorte). No llevan el grafo de los maestros del pack
(`M_AssetMaster_Foliage`, `_General`, `_Rocks`, `_Grass`, `_Cliffs`): sin viento, sin translucidez de hoja y sin la capa de musgo y
tierra de las rocas. Portarlos es trabajo aparte, como se hizo con `M_RuinsMaster`.

Sin traer: el sonido (pasos por superficie, naturaleza y música), las texturas de terreno y el agua.
