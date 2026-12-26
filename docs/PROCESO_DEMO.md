# Cómo se prepara una demo jugable

18/12/2026 (MS-76). Este es el proceso para sacar una build de Windows que se pueda dar a jugar. Una sola orden hace la parte mecánica:

```
tools\preparar_demo.cmd            comprueba, exporta, prueba de humo e informe
tools\preparar_demo.cmd --comprobar solo dice si hoy se podría exportar
tools\preparar_demo.cmd --zip      además deja el .zip para entregar
tools\preparar_demo.cmd --ligera   build ligera: sin lo que la ruta no usa (ver §5)
tools\preparar_demo.cmd --revisar CARPETA             no exporta: mira por dentro una build ya hecha y repite su prueba de humo
tools\preparar_demo.cmd --revisar CARPETA --sin-humo  solo la mirada por dentro (unos segundos)
tools\preparar_demo.cmd --publica --zip               para repartir fuera: más exigente (ver §3)
```

Para saber de un vistazo si la ruta está sana antes de exportar: `tools\pruebas_ruta.cmd` (una prueba rápida por nivel de la ruta; tabla en `output\pruebas_ruta\<fecha>.md`).

La build sale en `E:\magic-symbols-builds\MagicSymbols_demo_<AAAAMMDD>_<commit>\`, con `MagicSymbols.exe`, `MagicSymbols.pck`, `LEEME.txt` (para quien juega), `CREDITOS.txt`, `informe.txt` y `humo\` (un registro por nivel).

## 1. Antes: cuándo hay demo (lo decide Pablo)

La herramienta no decide si la demo está lista. Estas puertas van antes y las cierra Pablo:

1. **La ruta se juega entera sin atascos** (MS-78). Antes pasan en verde `prueba_ruta_demo` y `prueba_camino_transitable` en cada nivel de la ruta.
2. **Licencias resueltas.** Con `--comprobar` sale cada punto de «Licencia sin documentar» de `nucleo/datos/creditos.txt`. Los que van dentro de la demo se deciden antes de repartirla, en especial:
   - el pack SH assets (Monte Sumicio lo usa);
   - los audios de referencia con autor desconocido;
   - el plan de Meshy (si fue gratuito, hay que atribuir).

   Para jugar en casa o con amigos de confianza no hace falta. Para publicar o repartir fuera, sí.
3. **Créditos al día** (MS-73). Leonardo Calvo (CC BY 4.0) es obligatorio, y la herramienta se niega a exportar sin él.
4. **Todo confirmado en git.** La build lleva el commit en el nombre. Con cambios sin confirmar avisa, porque luego no se podrá repetir.

## 2. La máquina

- Godot 4.7.2 (se busca en `GODOT_EXE`, en `tools\godot_local.txt` y en `tools\Godot_v4.7.2-stable_win64.exe`, como en `pruebas_ruta.py`) y sus **plantillas de exportación 4.7.2**. Se instalan una vez en el editor: *Editor > Gestionar plantillas de exportación > Descargar e instalar*.
- **Los packs que no van en git**: Lost Cave, Pure Nature, Stylescape, Stylescape HD, Fantasy Environment, SH assets, texturas del curso y el foley de Sonniss (`audio/sn_*`). Sin ellos la build sale sin esas piezas, sin avisar. La herramienta lo comprueba carpeta a carpeta. Cada carpeta tiene su LEEME con cómo regenerarla.
- Unos 40 GB libres en `E:`.
- **El repo quieto mientras exporta** (unos 20 min). Ninguna otra sesión puede estar cambiando archivos del juego. El 18/12 la primera build salió rota: otra sesión cambió `fuego_toy.gd` y creó los scripts que usa en mitad de la exportación, y el `.pck` se llevó lo uno sin lo otro. Ahora la herramienta lo detecta y da BLOQUEO.

## 3. Qué hace `preparar_demo`

1. **Comprueba** todo lo anterior. Si hay un BLOQUEO no exporta; los AVISOS se apuntan en el informe.
2. **Exporta** en modo release con el preset «Windows (demo)» de `export_presets.cfg`. Desde el 18/12 ese archivo está en git.
   - El preset incluye los `.txt`, `.tsv` y `.json` que el juego lee (los mapas) y deja fuera `output/`, `docs/`, `tools/`, `Resultados/` y demás.
   - Marca la build con la característica `demo`: en ella no responde ninguna tecla de prueba en ningún nivel (`Repertoire.teclas_de_prueba`).
3. **Mira dentro del `.pck`** (26/12/2026, de la Fase 9). Lo abre desde un proyecto vacío, para que nada del repo tape un hueco. Comprueba que estén el arranque, los niveles, los créditos y todo lo de `usados.txt`, y sigue las dependencias de escenas y recursos.
   - Si falta algo que pide otra pieza, es BLOQUEO, dice quién lo pide y no pierde tiempo abriendo niveles. La lista de lo que lleva queda en `contenido.txt`.
   - No ve lo que un guion carga con un nombre compuesto y la medición de la ruta no pilló. Para eso sigue la prueba de humo.
4. **Prueba de humo.** Abre el menú y cada nivel de la ruta (leída de `Niveles.RUTA_DEMO`) en la build ya exportada, 40 s cada uno, y busca errores en su registro. Solo dice que carga; no dice que se juegue bien.
   - El menú se abre con `MagicSymbols.exe`. Los niveles, con el Godot del repo y el mismo `.pck` (`--main-pack`), porque el `.exe` release no deja elegir escena por la línea de comandos.
   - Un script que no compila o que falta en el `.pck` es BLOQUEO, no aviso.
   - En la cueva de Terra Fina (22/12) se exigen las líneas de que el suelo, el piloto y el pasadizo se han montado; si faltan, es BLOQUEO. Los demás `WARNING` salen como aviso.
   - Se abre con un perfil vacío (`humo\perfil`): no toca las partidas de Pablo.
   - Del menú solo se leen los errores (`menu_errores.log`): el `.exe` no escribe lo demás hasta que se cierra.
5. **Empaqueta** `LEEME.txt`, `CREDITOS.txt` y `GODOT-LICENCIAS.txt` y, con `--zip`, el .zip para entregar, con `manifiesto.json` dentro y un `.zip.sha256` al lado. Si hay algún BLOQUEO, no hace el zip.

**Interna o pública.** Sin nada más, la build es interna: los cambios sin confirmar, las licencias sin documentar y los errores al exportar son AVISO. Con `--publica` son BLOQUEO. En ningún caso se sube ni se publica nada.

## 4. Después: la ronda de playtest

1. Jugar la build exportada una vez en esta máquina, de principio a fin, antes de darla. El juego exportado no es el del editor: lee de un .pck y compila los shaders al vuelo.
2. Probar el .zip en otro ordenador: copiar allí el .zip, su `.sha256` y `tools\verificar_entrega.ps1`, y ejecutar `powershell -ExecutionPolicy Bypass -File verificar_entrega.ps1 -Zip NOMBRE.zip -Abrir`. No necesita Godot ni Python: comprueba que nada se ha estropeado al copiar y abre el juego un minuto con un perfil vacío.
3. Entregar el .zip y pedir de vuelta la carpeta `%APPDATA%\Godot\app_userdata\Magic_Symbols\playtest_logs` (el LEEME lo explica) y, si se puede, un vídeo.
4. Con lo que vuelva, el flujo de siempre: «mira el playtest» y `python herramientas/metricas_partida.py`.
5. En el tablero, una tarjeta por ronda con el commit de la build, quién la jugó y lo que salió.

## 5. Lo que queda abierto

- **Tamaño (medido el 18/12).** El preset exporta *todos* los recursos del proyecto, también laboratorios, pilotos y packs enteros que la ruta no usa. Con `--export-pack` (que no necesita plantillas) el .pck salió de **4,98 GB** y tardó unos 25 minutos. Lo que más pesa:

  | Carpeta | Peso |
  |---|---|
  | `arte/pure_nature` (los siete packs) | 2,0 GB |
  | `arte/meshy` | 1,2 GB |
  | `arte/modelos` | 0,4 GB |
  | Lost Cave | 0,3 GB |
  | Stylescape HD | 0,3 GB |

  **Build ligera (21/12/2026; exportada el 26/12: `.pck` de 3,02 GB en unos 4 minutos, menú y doce niveles abren; sin jugar entera).** `python herramientas/recursos_ruta.py` mide qué usa de verdad la ruta (dependencias de las escenas, lo que queda cargado al montar cada nivel y lanzar sus hechizos, y rutas y carpetas escritas en los scripts) y escribe `docs/RECORTE_DEMO_2026-12-21.md`, `docs/recorte_demo/usados.txt` y `docs/recorte_demo/exclusiones.txt`. `tools\preparar_demo.cmd --ligera` exporta con una COPIA del preset que suma lo firme de esa lista al filtro de exclusión (`--con-dudosas` suma también lo dudoso) y se niega a exportar si algo de `usados.txt` cae en lo excluido. Antes de repartir una ligera hay que jugar la ruta en ella: nadie lo ha hecho todavía.

  Ya están fuera `arte/comparativa_bosque` y `arte/conceptos` (unos 0,3 GB), porque solo los usan un laboratorio y una herramienta. Para bajar más, habría que quitar los packs de Pure Nature que la ruta no pisa. El juego carga muchas piezas por nombre, así que no vale exportar «solo las escenas de la ruta»: se recorta por carpetas y se repite la prueba de humo.
- **Aviso al exportar sin pantalla:** `SHADER ERROR: El uniform global 'oc_jugador' no existe`. Sale con el renderizador vacío de `--headless`. Hay que comprobar en la prueba de humo que en la build no sale.
- **Icono y versión del ejecutable** (22/12): `art/ui/icono_juego.ico`, provisional, sacado de `arte/meshy/referencias/grimorio_1_concepto.png`; versión 0.1.0.0. `config/name` de `project.godot` no se cambia: de él sale la carpeta de partidas y registros.
- **La prueba de humo no juega.** Un recorrido automático dentro de la build (como `prueba_ruta_demo`, pero en el exportado) sería el siguiente paso si la de humo se queda corta.
