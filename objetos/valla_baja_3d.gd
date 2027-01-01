extends Node3D
## VALLA BAJA que se salta (01/01/2027, tutorial de Terra Fina). Frena a la jugadora con los pies por debajo de `ALTO` y la deja pasar en el aire
## (`Terreno3D.jambas_bajas`): el salto sube unas 1,6 u. No para hechizos ni a los enemigos. Se ve con `arte/piezas/valla.tscn` repetida y escalada
## igual en los tres ejes (nunca estirada): lo que sobra se solapa.
## Uso: `add_child(v); v.montar(extremo_a, extremo_b)` con los dos extremos en el mundo, a ras del suelo que pisa la jugadora.

const PIEZA := "res://arte/piezas/valla.tscn"
const ALTO: float = 0.6
const GROSOR: float = 0.1

var _circulos: Array[Dictionary] = []      ## {celda, v}: lo que se quita al salir


func montar(a: Vector3, b: Vector3) -> void:
	var pasos := maxi(1, ceili(a.distance_to(b) / 0.2))
	var alcance := GROSOR + Terreno3D.MARGEN_HUELLA
	for i in range(pasos + 1):
		var p := a.lerp(b, float(i) / float(pasos))
		var circulo := Vector4(p.x, p.z, GROSOR, p.y + ALTO)
		var vistas: Dictionary = {}
		for dx: float in [-alcance, alcance]:
			for dz: float in [-alcance, alcance]:
				var c := Terreno3D.celda_de(p + Vector3(dx, 0.0, dz))
				if vistas.has(c):
					continue
				vistas[c] = true
				if not Terreno3D.jambas_bajas.has(c):
					Terreno3D.jambas_bajas[c] = []
				(Terreno3D.jambas_bajas[c] as Array).append(circulo)
				_circulos.append({"celda": c, "v": circulo})
	_vestir(a, b)


func _vestir(a: Vector3, b: Vector3) -> void:
	var paquete := load(PIEZA) as PackedScene
	var muestra := paquete.instantiate() as Node3D
	var caja := caja_de(muestra, Transform3D.IDENTITY)
	muestra.free()
	var k := ALTO / caja.size.y
	var ancho := caja.size.x * k
	var largo := a.distance_to(b)
	var n := maxi(1, ceili(largo / ancho))
	var eje := (b - a).normalized()
	for i in range(n):
		var t := largo * 0.5 if n == 1 else lerpf(ancho * 0.5, largo - ancho * 0.5, float(i) / float(n - 1))
		var trozo := paquete.instantiate() as Node3D
		quitar_choques(trozo)
		trozo.scale = Vector3.ONE * k
		trozo.rotation.y = atan2(-eje.z, eje.x)
		add_child(trozo)
		trozo.global_position = a + eje * t - Vector3(0.0, caja.position.y * k, 0.0)


func _exit_tree() -> void:
	for d in _circulos:
		var c: Vector2i = d["celda"]
		if not Terreno3D.jambas_bajas.has(c):
			continue
		(Terreno3D.jambas_bajas[c] as Array).erase(d["v"])
		if (Terreno3D.jambas_bajas[c] as Array).is_empty():
			Terreno3D.jambas_bajas.erase(c)
	_circulos.clear()


## Caja de las mallas de `nodo` en sus coordenadas.
static func caja_de(nodo: Node, hasta: Transform3D) -> AABB:
	var caja := AABB()
	if nodo is MeshInstance3D and (nodo as MeshInstance3D).mesh != null:
		caja = hasta * (nodo as MeshInstance3D).mesh.get_aabb()
	for hijo in nodo.get_children():
		if hijo is Node3D:
			var otra := caja_de(hijo, hasta * (hijo as Node3D).transform)
			if otra.size != Vector3.ZERO:
				caja = otra if caja.size == Vector3.ZERO else caja.merge(otra)
	return caja


static func quitar_choques(nodo: Node) -> void:
	for c in nodo.find_children("*", "CollisionObject3D", true, false):
		c.get_parent().remove_child(c)
		c.free()
