extends "res://presentacion/camara_perspectiva_3d.gd"
## 31/12/2026 · REVISIÓN: el Bosque 01 rehecho en la nube (commit dabcd8cbb), jugable aquí sin tocar el de la ruta. Comparación: docs/conceptos/bosque01_versiones/index.html.
## Trae la hierba en FOCOS de aquel commit (`; focos_hierba x,y,radio …` del mapa), pero solo las briznas y su tinte del suelo: las flores y el sotobosque siguen como en el juego.
## Se borra, con su mapa, su escena y su .cmd, cuando Pablo elija versión.

const ORILLA: Vector2 = Vector2(0.55, 1.2)       ## el foco va de lleno a nada entre estas fracciones de su radio
const RUIDO: float = 0.55                        ## y el ruido fino mueve el contorno, para que no sea un círculo


func _enter_tree() -> void:
	Partida.AUTOGUARDADO = false                 # una revisión no escribe en la partida de Pablo
	Niveles.registrar("RevBosque01Rehecho", "res://escenas/PruebaRevBosque01Rehecho.tscn")     # sus dos salidas vuelven al principio


func _preparar_rejilla_mata() -> void:
	super._preparar_rejilla_mata()
	var focos: Array[Vector3] = []
	for linea in FileAccess.get_file_as_string(HorneadorNivel.ruta_mapa(nivel)).split("\n"):
		if linea.begins_with("; focos_hierba"):
			for t in linea.strip_edges().split(" ", false).slice(2):
				var v: PackedFloat64Array = t.split_floats(",")
				focos.append(Vector3(v[0], v[1], v[2]))
	for j in range(_lado_mata):
		for i in range(_lado_mata):
			var c := Vector2(float(i), float(j)) / float(RES_MATA)
			var fino: float = (_vruido(c / TAM_MATA_FINA, 12) - 0.5) * RUIDO
			var mejor: float = 0.0
			for f in focos:
				mejor = maxf(mejor, 1.0 - smoothstep(ORILLA.x, ORILLA.y, c.distance_to(Vector2(f.x, f.y)) / f.z + fino))
			_rejilla_mata[j * _lado_mata + i] = lerpf(UMBRAL_MATA - SUAVE_MATA_ABAJO, UMBRAL_MATA + SUAVE_MATA_ARRIBA, mejor)
