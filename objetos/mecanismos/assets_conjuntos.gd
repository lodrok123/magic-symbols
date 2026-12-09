extends RefCounted
## Monta modelos existentes sin cambiar los GLB. Las medidas y puntos de agua
## pertenecen al modelo; la simulación sigue perteneciendo al conjunto.

const CARPETA: String = "res://arte/meshy/trampas/piezas/"


static func pieza(padre: Node3D, id: String, medida: float, eje: int = 0) -> Node3D:
	var ruta: String = CARPETA + id + ".glb"
	if not ResourceLoader.exists(ruta):
		return null
	var m: Node3D = (load(ruta) as PackedScene).instantiate()
	var caja: AABB = Pulsador3D.aabb_de(m)
	var k: float = medida / maxf(caja.size[eje], 0.001)
	m.scale = Vector3.ONE * k
	m.position = -Vector3(caja.get_center().x, caja.position.y, caja.get_center().z) * k
	var apoyo := Node3D.new()
	apoyo.name = id
	apoyo.set_meta("asset", ruta)
	padre.add_child(apoyo)
	apoyo.add_child(m)
	apoyo.set_meta("caja", AABB(Vector3(-caja.size.x, 0, -caja.size.z) * k * 0.5, caja.size * k))
	return apoyo


## 8/12 · Un embudo con patas, colgado de una cuerda, parecía una mesa colgando. Sin tocar el GLB, se descartan en la malla CARGADA los triángulos de las
## patas: los de la superficie `superficie` (en `embudo_bosque` es la del soporte de madera, la 1) que quedan por debajo de `y_corte` (espacio del modelo)
## y fuera del pasillo del caño de salida (`salida`: z ± `ancho_pasillo`, desde x = salida.x - `largo_pasillo`). Devuelve cuántos triángulos quitó.
static func quitar_patas(modelo: Node3D, superficie: int, y_corte: float, salida: Vector3, ancho_pasillo: float, largo_pasillo: float) -> int:
	var quitados: int = 0
	for mi in modelo.find_children("*", "MeshInstance3D", true, false):
		var inst: MeshInstance3D = mi
		if inst.mesh == null:
			continue
		var nueva := ArrayMesh.new()
		for si in range(inst.mesh.get_surface_count()):
			var arr: Array = inst.mesh.surface_get_arrays(si)
			var vs: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX] if arr[Mesh.ARRAY_INDEX] != null else PackedInt32Array()
			if idx.is_empty():
				idx.resize(vs.size())
				for i in range(vs.size()):
					idx[i] = i
			var queda := PackedInt32Array()
			for t in range(0, idx.size() - 2, 3):
				var c: Vector3 = (inst.transform * vs[idx[t]] + inst.transform * vs[idx[t + 1]] + inst.transform * vs[idx[t + 2]]) / 3.0
				var en_pasillo: bool = absf(c.z - salida.z) < ancho_pasillo and c.x > salida.x - largo_pasillo
				if si == superficie and c.y < y_corte and not en_pasillo:
					quitados += 1
				else:
					queda.append(idx[t])
					queda.append(idx[t + 1])
					queda.append(idx[t + 2])
			arr[Mesh.ARRAY_INDEX] = queda
			nueva.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
			nueva.surface_set_material(nueva.get_surface_count() - 1, inst.mesh.surface_get_material(si))
		inst.mesh = nueva
	return quitados


class Recipiente extends RefCounted:
	var modelo: Node3D
	var agua: MeshInstance3D
	var medidas: Dictionary
	var escala: float
	var minimo: float
	var maximo: float
	var capacidad: float
	var _niveles: PackedFloat64Array = PackedFloat64Array()
	var _volumenes: PackedFloat64Array = PackedFloat64Array()
	var _ultimo_nivel: float = -INF


	func montar(padre: Node3D, id: String, k: float) -> void:
		medidas = AcueductoMeshy.medidas()[id]
		escala = k
		modelo = (load(AcueductoMeshy.CARPETA + String(medidas.glb)) as PackedScene).instantiate()
		modelo.name = "Recipiente_" + id
		modelo.set_meta("asset", modelo.scene_file_path)
		padre.add_child(modelo)
		modelo.scale = Vector3.ONE * escala
		minimo = float(medidas.fondo_alto)
		maximo = lerpf(minimo, float(medidas.rebosa_alto), 0.95)
		# Integración de los 36 perfiles radiales medidos, en lugar de tratar
		# como cilindro un cuenco que se estrecha mucho por el fondo.
		for i in range(129):
			var nivel: float = lerpf(minimo, maximo, float(i) / 128.0)
			_niveles.append(nivel)
			_volumenes.append(_volumen(nivel))
		capacidad = _volumenes[-1]
		agua = MeshInstance3D.new()
		agua.name = "AguaDentroDelModelo"
		agua.material_override = AcueductoMeshy.material_agua()
		modelo.add_child(agua)


	func _volumen(nivel: float) -> float:
		var volumen: float = 0.0
		var perfiles: Array = medidas.perfil
		for perfil in perfiles:
			for i in range(1, perfil.size()):
				var r0: float = perfil[i - 1][0]
				var r1: float = perfil[i][0]
				var fondo: float = (float(perfil[i - 1][1]) + float(perfil[i][1])) * 0.5
				var area: float = PI * (r1 * r1 - r0 * r0) / float(perfiles.size())
				volumen += area * maxf(nivel - fondo, 0.0)
		return volumen * escala * escala * escala


	func nivel_para(volumen: float) -> float:
		var v: float = clampf(volumen, 0.0, capacidad)
		var lo: int = 0
		var hi: int = _volumenes.size() - 1
		while hi - lo > 1:
			var medio: int = (lo + hi) / 2
			if _volumenes[medio] < v:
				lo = medio
			else:
				hi = medio
		var f: float = (v - _volumenes[lo]) / maxf(_volumenes[hi] - _volumenes[lo], 0.000000001)
		return lerpf(_niveles[lo], _niveles[hi], f)


	func altura_para(volumen: float) -> float:
		return modelo.position.y + nivel_para(volumen) * escala


	func poner_volumen(volumen: float) -> void:
		agua.visible = volumen > 0.000001
		if not agua.visible:
			return
		var nivel: float = nivel_para(volumen)
		if absf(nivel - _ultimo_nivel) > 0.0003:
			agua.mesh = AcueductoMeshy.lamina(medidas, nivel)
			_ultimo_nivel = nivel


	func salida() -> Vector3:
		return modelo.position + AcueductoMeshy.v3(medidas.cano_salida) * escala


	func centro_agua(volumen: float) -> Vector3:
		var boca: Vector3 = AcueductoMeshy.v3(medidas.boca_centro)
		boca.y = nivel_para(volumen)
		return modelo.position + boca * escala
