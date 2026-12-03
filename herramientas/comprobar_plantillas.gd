extends SceneTree
## COMPROBADOR ESTÁTICO DE LAS PLANTILLAS DEL CATÁLOGO (3/12/2026, fase 3 de docs/ANALISIS_GENERADOR_2026-12-02.md). Sin ventana y rápido: no genera mapas ni
## carga escenas.
##   godot --headless --path . --script res://herramientas/comprobar_plantillas.gd
## OJO: esto NO es un resolvedor. No demuestra que un puzle tenga solución (eso lo hacen el playtest de Pablo y, para las familias que tienen `; prueba`,
## herramientas/comprobar_puzles_agua.gd). Solo mira que la plantilla esté bien escrita y que no tenga nada imposible a simple vista.
## Por plantilla:
##   · todo lo de `Catalogo.analizar_texto` (símbolos, filas, directivas y sus valores, runas de `; necesita`, piezas fuera del plano o sobre pared, y cada
##     línea `; pieza` / `; puzle` pasada por el lector del propio juego, `Puzle3D.parsear`);
##   · ALCANCE: desde la fila de entrada (la de abajo; o los bordes de sus `; entrada`) se anda por el suelo hasta cada casilla con pieza o con letra (una pieza
##     que bloquea vale si se llega a una vecina). Lo que no se alcanza se CLASIFICA, no se da por error: se vuelve a probar dejando cruzar el agua, el cauce,
##     las puertas y lo que la plantilla sabe abrir o mover (muro, roca, bloque, barril, seto, lava, puente, columna…) y se dice qué hace falta cruzar (NOTA);
##     si ni así se llega, AVISO (puede ser a propósito: un brasero al que se dispara desde lejos);
##   · `; cofre_salida` en suelo libre (sin pieza encima);
##   · una plantilla `tipo salida` o `barrera si` tiene un activador reconocible (`; activa <pieza>.<señal>` con una pieza que existe y una señal que el juego
##     le conoce, `Puzle3D.SENALES`).
## Salida: una línea por hallazgo («GRAVEDAD plantilla:línea texto»; ERROR / AVISO / NOTA), un resumen y el informe completo en output/comprobacion_plantillas.md.
## Código de salida 1 solo si hay algún ERROR.
## 3/12: la lógica vive en generador_mapas/comprobador_plantillas.gd, la misma que usa el botón «Comprobar plantillas» de la herramienta visual.

const Comprobador = preload("res://herramientas/generador_mapas/comprobador_plantillas.gd")
const INFORME: String = "res://output/comprobacion_plantillas.md"


func _initialize() -> void:
	var t0: int = Time.get_ticks_msec()
	var r: Dictionary = Comprobador.new().comprobar_catalogo()
	var cuenta: Dictionary = r["cuenta"]
	var clases: Dictionary = r["clases"]
	for h in r["hallazgos"]:
		print("%s %s:%d %s" % [h["gravedad"], h["plantilla"], int(h["linea"]), h["texto"]])
	print("--- %d plantillas, %d ERROR, %d AVISO, %d NOTA (%d ms) ---" % [int(r["n"]), cuenta["ERROR"], cuenta["AVISO"], cuenta["NOTA"], Time.get_ticks_msec() - t0])
	var claves: Array = clases.keys()
	claves.sort()
	for k in claves:
		print("  %4d  %s" % [int(clases[k]), k])
	var no_refl: PackedStringArray = r["espejo_txt"]
	print("--- espejo: %d de %d se pueden reflejar; no: %d ---" % [int(r["espejo_n"]), int(r["n"]), no_refl.size()])
	for t in no_refl:
		print("  NO REFLEJA " + t)
	_escribir_informe(r)
	quit(1 if int(cuenta["ERROR"]) > 0 else 0)


func _escribir_informe(r: Dictionary) -> void:
	var cuenta: Dictionary = r["cuenta"]
	var clases: Dictionary = r["clases"]
	var t: PackedStringArray = PackedStringArray()
	t.append("# Comprobación estática de las plantillas del catálogo")
	t.append("")
	t.append("Generado por `herramientas/comprobar_plantillas.gd` el %s. **No es un resolvedor**: no demuestra que los puzles tengan solución." % Time.get_datetime_string_from_system(false, true))
	t.append("")
	t.append("%d plantillas · %d ERROR · %d AVISO · %d NOTA" % [int(r["n"]), cuenta["ERROR"], cuenta["AVISO"], cuenta["NOTA"]])
	t.append("")
	t.append("## Resumen por tipo")
	t.append("")
	t.append("| Gravedad · tipo | Cuántos |")
	t.append("|---|---|")
	var claves: Array = clases.keys()
	claves.sort()
	for k in claves:
		t.append("| %s | %d |" % [k, int(clases[k])])
	t.append("")
	t.append("## Espejo este-oeste (`; espejo auto`)")
	t.append("")
	t.append("%d plantillas se pueden reflejar solas; %d no:" % [int(r["espejo_n"]), (r["espejo_txt"] as PackedStringArray).size()])
	t.append("")
	for x in r["espejo_txt"]:
		t.append("- " + x)
	t.append("")
	t.append("## Hallazgos")
	t.append("")
	for grav in ["ERROR", "AVISO", "NOTA"]:
		t.append("### %s" % grav)
		t.append("")
		for h in r["hallazgos"]:
			if h["gravedad"] == grav:
				t.append("- `%s`%s: %s" % [h["plantilla"], (" línea %d" % int(h["linea"])) if int(h["linea"]) > 0 else "", String(h["texto"]).replace("|", "\\|")])
		t.append("")
	DirAccess.make_dir_recursive_absolute("res://output")
	var f: FileAccess = FileAccess.open(INFORME, FileAccess.WRITE)
	if f != null:
		f.store_string("\n".join(t) + "\n")
		f.close()
		print("Informe: %s" % INFORME)
