extends RefCounted
## Para medir y probar otro GLB del goblin asesino SIN sustituir arte/modelos/goblin_asesino.glb: con el argumento de usuario
##   -- --modelo-asesino=res://output/asesino/juego/asesino.glb
## ese archivo (puede estar en una carpeta con .gdignore: se lee con GLTFDocument) ocupa en memoria la ruta del modelo del juego, así que
## `Pj3D.cargar("goblin_asesino")` lo carga sin cambiar nada más. Sin el argumento no hace nada. Se usa: `preload(...).poner()` al empezar.

const ARGUMENTO: String = "--modelo-asesino="
const RUTA_JUEGO: String = "res://arte/modelos/goblin_asesino.glb"

static var _escena: PackedScene = null      ## hay que conservarla: si se libera, `load` vuelve a leer la del disco


static func poner() -> void:
	for a in OS.get_cmdline_user_args():
		if not a.begins_with(ARGUMENTO):
			continue
		var ruta: String = a.trim_prefix(ARGUMENTO)
		var doc := GLTFDocument.new()
		var estado := GLTFState.new()
		if doc.append_from_file(ProjectSettings.globalize_path(ruta), estado) != OK:
			push_error("modelo_asesino_prueba: no se puede leer " + ruta)
			return
		var raiz: Node = doc.generate_scene(estado)
		for n in raiz.find_children("*", "", true, false):
			n.owner = raiz
		_escena = PackedScene.new()
		_escena.pack(raiz)
		raiz.free()
		_escena.take_over_path(RUTA_JUEGO)
		print("INFO  goblin_asesino: modelo de prueba %s" % ruta)
