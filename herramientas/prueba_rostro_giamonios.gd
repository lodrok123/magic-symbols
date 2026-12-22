extends "res://herramientas/escenario_base.gd"
## EL ROSTRO DE GIAMONIOS Y LA SALA DEL ROSTRO (10/12/2026): la pieza `rostro` de Puzle3D (objetos/rostro_giamonios_3d.gd) y el mapa SalaCaraGiamonios. Headless:
##   godot --headless --fixed-fps 30 --path . --script res://herramientas/prueba_rostro_giamonios.gd
## 1 · La escena escenas/PruebaSalaCaraGiamonios.tscn monta sin avisos de Puzle3D y la pieza `rostro` existe, con el modelo de la cara de hijo.
## 2 · Pila, cascada y cuerpos sólidos (rostro y pila); el rostro y la pila quedan donde dice la casilla (pared norte de la sala, pila 2,45 u por delante).
## 3 · Los dos cofres de la sala (el legendario, vacío a propósito, y el pequeño) y el brasero están; la jugadora empieza en la puerta del oeste.
## 4 · `agua=no`: sin cascada ni agua en la pila (se monta aparte, sin tocar la escena).

const RUTA: String = "res://escenas/PruebaSalaCaraGiamonios.tscn"

var _z: Puzle3D = null


func _escenario() -> void:
	Flags.nuevo()
	await cargar(RUTA, false)
	if maqueta == null or jugador == null:
		return
	await avanzar(20)
	_z = maqueta.get_node_or_null("Puzles") as Puzle3D
	_ok("1 Puzle3D está y no avisa de nada", _z != null and _z.avisos.is_empty(), str(_z.avisos) if _z != null else "sin Puzle3D")
	if _z == null:
		return
	var ro: RostroGiamonios3D = _z.nodo("rostro") as RostroGiamonios3D
	_ok("1 la pieza `rostro` existe y es un RostroGiamonios3D", ro != null)
	if ro == null:
		return
	_ok("1 está en el grupo rostro_giamonios", get_nodes_in_group("rostro_giamonios").has(ro))
	_ok("1 el modelo de la cara cuelga de la pieza y tiene mallas", ro.rostro != null and ro.rostro.get_parent() == ro and ro.rostro.find_children("*", "MeshInstance3D", true, false).size() > 0,
		"mallas %d" % (ro.rostro.find_children("*", "MeshInstance3D", true, false).size() if ro.rostro != null else -1))
	_ok("1 la cara lleva las vetas de savia en la barba (material_overlay)", ro.rostro != null and (ro.rostro.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D).material_overlay is ShaderMaterial)

	# 2 · Dónde queda: la casilla (5,2) del mapa es la de suelo bajo el rostro; `dx=0.5` lo centra en la arista entre las casillas 5 y 6.
	var s: float = Terreno3D.casilla
	_ok("2 la pieza está en la casilla (5,2), y pegada a la pared de su norte", ro.celda == Vector2i(5, 2) and is_equal_approx(ro.position.z, 2.0 * s), "celda %s z %.2f" % [str(ro.celda), ro.position.z])
	_ok("2 centrada en la arista entre las casillas 5 y 6 (dx=0.5)", is_equal_approx(ro.position.x, 6.0 * s), "x %.2f (esperado %.2f)" % [ro.position.x, 6.0 * s])
	_ok("2 la pila está en el mapa, 2,45 u por delante de la pared", ro.get_node_or_null("PilaAro") != null and is_equal_approx((ro.get_node("PilaAro") as Node3D).position.z, RostroGiamonios3D.PILA_FUERA))
	_ok("2 hay cascada, agua en la pila y gotas", ro.get_node_or_null("Cascada") != null and ro.get_node_or_null("PilaAgua") != null and ro.get_node_or_null("GotasCascada") != null, str(ro.cuenta))
	_ok("2 el rostro y la pila son sólidos, y no hay más cuerpos", ro.find_children("*", "StaticBody3D", true, false).size() == 2)
	var caja: BoxShape3D = ((ro.get_node("CuerpoRostro").get_child(0) as CollisionShape3D).shape) as BoxShape3D
	_ok("2 el bloque del rostro sale de la pared hacia la sala (su cara de delante pasa de la pared) y no la atraviesa entera", caja != null and ro.get_node("CuerpoRostro").position.z + caja.size.z * 0.5 > 0.5
		and ro.get_node("CuerpoRostro").position.z - caja.size.z * 0.5 > -RostroGiamonios3D.ROSTRO_DENTRO - 1.0)

	# 3 · Lo demás de la sala
	var cofre_l: Node = _z.nodo("cofre_legendario")
	var cofre_p: Node = _z.nodo("cofre_pequeno")
	_ok("3 están el cofre legendario, el pequeño y el brasero", cofre_l != null and cofre_p != null and _z.nodo("brasero_sala") != null)
	# El premio ya está puesto en el mapa (SalaCaraGiamonios y la cueva de la ruta): el brazal de resguardo.
	_ok("3 el legendario da el brazal de resguardo", cofre_l != null and str(cofre_l.get("da")).contains("brazal_resguardo"), str(cofre_l.get("da")) if cofre_l != null else "")
	_ok("3 el pequeño sí da su oro y su poción", cofre_p != null and not (cofre_p.get("da") as Array).is_empty())
	var c: Vector2i = celda_jugador()
	_ok("3 la jugadora empieza en la puerta del oeste (1,4)", c == Vector2i(1, 4), str(c))
	_ok("3 la puerta norte (2,1) es suelo andable y el suelo del rostro (5,2) no está bloqueado por la cuadrícula", not Terreno3D.bloqueada(Vector2i(2, 1)) and not Terreno3D.bloqueada(Vector2i(5, 2)))

	# 4 · Sin agua
	var seco := RostroGiamonios3D.new()
	seco.preparar(Vector2i(5, 2), "n", 1.0, false, 0.5)
	maqueta.add_child(seco)
	await avanzar(3)
	_ok("4 `agua=no`: sin cascada, sin agua en la pila, pero con rostro y pila", seco.get_node_or_null("Cascada") == null and seco.get_node_or_null("PilaAgua") == null and seco.get_node_or_null("PilaAro") != null and seco.rostro != null, str(seco.cuenta))
	seco.queue_free()
