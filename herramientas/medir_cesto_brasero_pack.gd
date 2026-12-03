extends SceneTree

## MEDIDA (3/12/2026) del cesto de los braseros del pack Fantasy Environment, para colocar la llama DENTRO (objetos/brasero_pack.gd).
## Corta cada pieza en franjas de altura y dice, de cada una, el centro y el radio en planta. Medidas en u de la pieza (escala 0,575 ya puesta):
## multiplicar por la escala de BraseroPack.MODELOS.   godot --headless --path . --script res://herramientas/medir_cesto_brasero_pack.gd

func _initialize() -> void:
	for id in ["fe_bigtorch_01b", "fe_torch_01a"]:
		var raiz: Node3D = (load("res://arte/fantasy_env/piezas/%s.tscn" % id) as PackedScene).instantiate() as Node3D
		var pts: PackedVector3Array = PackedVector3Array()
		for n in raiz.find_children("*", "MeshInstance3D", true, false):
			var mi: MeshInstance3D = n as MeshInstance3D
			var xf: Transform3D = Transform3D.IDENTITY
			var p: Node = mi
			while p != null and p != raiz:
				xf = (p as Node3D).transform * xf
				p = p.get_parent()
			for v in mi.mesh.get_faces():
				pts.append(xf * v)
		var y0: float = INF
		var y1: float = -INF
		for v in pts:
			y0 = minf(y0, v.y)
			y1 = maxf(y1, v.y)
		print("== %s  de y=%.3f a y=%.3f (%d vértices)" % [id, y0, y1, pts.size()])
		var franjas: int = 12
		for i in range(franjas):
			var a: float = y0 + (y1 - y0) * float(i) / float(franjas)
			var b: float = y0 + (y1 - y0) * float(i + 1) / float(franjas)
			var mn := Vector2(INF, INF)
			var mx := Vector2(-INF, -INF)
			var cuantos: int = 0
			for v in pts:
				if v.y >= a and v.y <= b:
					mn = mn.min(Vector2(v.x, v.z))
					mx = mx.max(Vector2(v.x, v.z))
					cuantos += 1
			if cuantos > 0:
				print("   y %.3f-%.3f  centro (%.3f, %.3f)  ancho x %.3f  fondo z %.3f  (%d)" % [a, b, (mn.x + mx.x) * 0.5, (mn.y + mx.y) * 0.5, mx.x - mn.x, mx.y - mn.y, cuantos])
		raiz.free()
	quit(0)
