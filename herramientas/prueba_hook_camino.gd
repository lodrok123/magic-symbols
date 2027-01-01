extends "res://herramientas/base_prueba.gd"
## 17/12/2026: comprueba el enganche del horneado (`Lotes.comprobar_camino`): lanza prueba_camino_transitable en otro Godot y lee su resultado.
##   godot --headless --path . --script res://herramientas/prueba_hook_camino.gd [-- <Nivel>]
## 01/01/2027: antes imprimía «FALLOS: 1» sin ninguna línea FALLO y salía siempre con 0, y no distinguía «el enganche no funciona» de «el nivel no
## se anda». Ahora mira las dos cosas por separado:
##   1-2 · el enganche arranca el otro Godot, lee su cuenta de fallos y su «ok» dice lo mismo que la cuenta;
##   3   · muerde: con un nivel que no existe dice que no (si dijera que sí, el horneado daría por bueno cualquier cosa);
##   4   · el nivel pedido (de serie, Bosque01Prototipo01) se anda de principio a fin.
const Lotes = preload("res://herramientas/generador_mapas/lotes.gd")
const NIVEL_FALSO: String = "NivelQueNoExisteHookCamino"


func _initialize() -> void:
	await process_frame
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var nivel: String = args[0] if not args.is_empty() else "Bosque01Prototipo01"
	var r: Dictionary = Lotes.comprobar_camino(nivel)
	print("resultado: ", r)
	_ok("1 el enganche lanza la prueba del camino y lee su cuenta de fallos", int(r["fallos"]) >= 0, String(r["texto"]).left(200))
	_ok("2 su «ok» dice lo mismo que la cuenta", bool(r["ok"]) == (int(r["fallos"]) == 0), "ok=%s fallos=%d" % [str(r["ok"]), int(r["fallos"])])
	var falso: Dictionary = Lotes.comprobar_camino(NIVEL_FALSO)
	_ok("3 con un nivel que no existe dice que no", not bool(falso["ok"]) and int(falso["fallos"]) >= 1, "ok=%s fallos=%d" % [str(falso["ok"]), int(falso["fallos"])])
	_ok("4 el camino de %s se anda de principio a fin" % nivel, bool(r["ok"]) and int(r["fallos"]) == 0, String(r["texto"]).left(400))
	_cerrar_prueba()
