# Pack «Fantasy Environment» (East Gate of Stratholme) — piezas `fe_*`

Proyecto de Unreal 4.27 con una escena estilizada de fantasía: frente de muralla con portón, braseros, farol, cofres, barriles, armas,
dos árboles, rocas y una seta. Son 29 piezas. **Licencia sin confirmar** (2/12/2026): no se sube nada del pack al repo público; en git
solo viaja este LEEME y todo lo demás de `arte/fantasy_env/` se regenera en cada máquina.

Inventario y fotos: `docs/INVENTARIO_PACKS_FANTASY_STYLESCAPEHD_2026-12-02.md` y `docs/capturas/packs_2026-12-02/fantasy_env/`.

## Qué lo usa

Nada todavía. Se pueden colocar en un mapa con `; atrezo fe_<pieza> x y` (la línea busca también en esta carpeta).

## Cómo regenerarlo (desde la raíz del repo)

1. Extraer `FantasyEnvironment.zip` en `E:\ue_proyectos\FantasyEnvironment` (la carpeta `Intermediate` sobra). En
   `Fantasy_Environment_4.27\EastGateOfStratholme.uproject`, activar los plugins `PythonScriptPlugin` y `EditorScriptingUtilities`
   (el mismo bloque `"Plugins"` que tiene `E:\ue_proyectos\StylescapeRuins\StylescapeRuins501.uproject`). Unreal 5.8 lo abre sin convertir nada.
2. Exportar desde Unreal sin abrir el editor (unos 45 s; deja `E:\ue_proyectos\FantasyEnvironment_export`). En cmd:

       set MS_UE_SALIDA=E:\ue_proyectos\FantasyEnvironment_export
       set MS_UE_RAICES=/Game/EastGateOfStratholme
       "E:\UE_5.8\Engine\Binaries\Win64\UnrealEditor-Cmd.exe" "E:\ue_proyectos\FantasyEnvironment\Fantasy_Environment_4.27\EastGateOfStratholme.uproject" -run=pythonscript -script="E:\magic-symbols\tools\ue_exportar_pack.py" -unattended -nop4 -nosplash -NullRHI

   Solo se exporta `/Game/EastGateOfStratholme`: `/Game/Demo` es el «Starter Content» de Epic.
3. Pasarlo al repo (FBX, texturas a 1K con las normales a OpenGL y `recetas.json`, la receta simple de cada material):

       python tools\preparar_pack_ue.py fantasy_env

4. Importar en Godot, comprimir las texturas y volver a importar:

       tools\Godot_v4.7.2-stable_win64.exe --headless --path . --import
       python tools\ajustar_import_texturas.py arte/fantasy_env/texturas
       tools\Godot_v4.7.2-stable_win64.exe --headless --path . --import

   Los errores «Can't open file … mallas/T_….png» de la importación no importan: son las texturas que cada FBX nombra por dentro;
   el material se lo pone el paso 5.
5. Crear las piezas (`arte/fantasy_env/piezas/fe_<malla>.tscn`, escala del juego 0,575 u/m, sin colisión). Tiene que acabar en `piezas=29 de 29`:

       tools\Godot_v4.7.2-stable_win64.exe --headless --path . --script res://herramientas/generar_piezas_pack_ue.gd -- fantasy_env

6. Hojas de contacto (necesita ventana) e inventario:

       tools\Godot_v4.7.2-stable_win64.exe --path . --script res://herramientas/captura_muestrario_pack_ue.gd -- fantasy_env
       python tools\inventario_packs_ue.py

## Qué hay aquí (todo fuera de git)

`mallas/` FBX · `texturas/` PNG a 1K (las `rec__*` son el color con la opacidad metida en el alfa; las `aj__*`, la piedra y la madera acercadas al tono de las ruinas del juego: ver `OBJETIVO` y `FUERZA` en `tools/preparar_pack_ue.py`) · `informe.json` lo que había en Unreal ·
`recetas.json` la receta simple de cada material · `materiales/` `.tres` · `mallas_res/` · `piezas/` · `indice.json` pieza → caja, triángulos, materiales.

Los materiales son `StandardMaterial3D` (color, relieve, rugosidad, oclusión, metal, emisión, tinte, recorte). No llevan el musgo que el
maestro del pack (`MM_Static_mesh`) pinta por vértices ni el viento de `MM_Alpha`.
