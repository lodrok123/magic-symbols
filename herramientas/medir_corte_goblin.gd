extends "res://herramientas/escenario_base.gd"
## 28/12/2026 · POR DÓNDE PASA EL ARMA en el golpe de un goblin, para que el área de daño sea la del corte. Coloca el clip de ataque fotograma a fotograma en la ArenaCombate y
## escribe, en el espacio del goblin (delante = su mirada; lado + = su izquierda), la base y la punta del arma: distancia en el suelo, ángulo y altura, en u del mundo.
##   powershell -NoProfile -ExecutionPolicy Bypass -File tools\gd_claude.ps1 medir_corte_goblin

const DESDE: float = 0.17
const HASTA: float = 0.29
const PASOS: int = 32


## Mide solo «goblin_tapadero», o el id que se pase tras `--` (gd_claude: -Extra "goblin_espadachin"). En la ArenaCombate, que carga deprisa.
func _escenario() -> void:
	Flags.nuevo()
	Estado.nuevo()
	await cargar("res://escenas/PruebaArenaCombate.tscn", true)
	if maqueta == null or lanzador == null:
		return
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var id: String = args[0] if not args.is_empty() else "goblin_tapadero"
	var c := Vector2i(11, 10)
	var r: Dictionary = {"clase": "combate", "id": id, "casa": Terreno3D.centro_de(c, Terreno3D.y_pies(c)), "nombre_nodo": "Medido", "nombre": id, "debil": "", "resiste": "",
		"fijo": false, "quieto": true, "premia_tinta": false, "suelta_recogibles": false, "puestos_disparo": [], "puesto_cubierto": Vector3.ZERO, "escudo": false, "coraza": ""}
	var g: Combate3D = Combate3D.recrear(r, maqueta as Node3D, jugador as Jugador3D, lanzador)
	await avanzar_s(0.5)
	_ok("se mide %s" % id, g != null)
	if g != null:
		await _medir(g)


func _medir(g: Combate3D) -> void:
	g.quieto = true
	g.mirada = Vector3(0.0, 0.0, 1.0)
	g.pj.mirar(g.mirada, 1.0)
	g.set_physics_process(false)
	g.set_process(false)
	if g.escudo != null:
		g.escudo.set_physics_process(false)
	var arma: Node3D = Equipo3D.espada_de(g.pj)
	if arma == null:
		arma = g.pj.pieza_equipo("garrote")
	if arma == null:
		print("SIN ARMA ", g.pj.id)
		return
	var extremos: Array = _extremos(arma)
	var ap: AnimationPlayer = g.pj._ap
	g.pj.arbol().active = false
	ap.active = true
	var clip: String = g.pj.clip_de("attack")
	var dur: float = ap.get_animation(clip).length
	print("ARMA %s · %s · clip %s %.2f s · escala %.3f · momento %.2f" % [g.pj.id, arma.name, clip, dur, g.pj.global_basis.get_scale().x, g._momento_arma()])
	for i in PASOS + 1:
		var f: float = lerpf(DESDE, HASTA, float(i) / PASOS)
		ap.play(clip)
		ap.seek(dur * f, true)
		ap.pause()
		for _j in 2:
			await process_frame
		var txt: String = "%.3f" % f
		for p in extremos:
			var q: Vector3 = arma.global_transform * (p as Vector3) - g.pj.global_position
			txt += "  | dist %.2f ang %6.1f alto %.2f" % [Vector2(q.x, q.z).length(), rad_to_deg(atan2(q.x, q.z)), q.y]
		print("CORTE ", g.pj.id, " ", txt)


## [base, punta] del arma en su espacio: los dos extremos de su eje más largo; la punta, el más lejano al origen (que está en el puño).
func _extremos(arma: Node3D) -> Array:
	var caja := AABB()
	var primero: bool = true
	for m in arma.find_children("*", "MeshInstance3D", true, false):
		var mi := m as MeshInstance3D
		var c: AABB = (arma.global_transform.affine_inverse() * mi.global_transform) * mi.get_aabb()
		caja = c if primero else caja.merge(c)
		primero = false
	var eje: int = caja.get_longest_axis_index()
	var a: Vector3 = caja.get_center()
	var b: Vector3 = a
	a[eje] = caja.position[eje]
	b[eje] = caja.end[eje]
	return [a, b] if a.length() < b.length() else [b, a]