extends SceneTree
const Tinaja = preload("res://objetos/tinaja_fragil_3d.gd")
var fallos: int = 0
var comprobaciones: int = 0

class Blanco extends Node3D:
	var impactos: int = 0
	var recibido: Hechizo
	func on_spell_hit(_runa: RuneData, _dir: Vector3, h: Hechizo) -> void:
		impactos += 1
		recibido = h


func _initialize() -> void:
	call_deferred("_probar")


func _ok(nombre: String, condicion: bool) -> void:
	comprobaciones += 1
	if not condicion:
		fallos += 1
		print("FALLO: ", nombre)


func _probar() -> void:
	Terreno3D.casilla = 1.0
	Terreno3D.fuente = Terreno3D.FuenteCasillas.new()
	Terreno3D.cargar_datos(PackedStringArray(["#######", "#.....#", "#.....#", "#.....#", "#.....#", "#.....#", "#######"]), {})
	Terreno3D.estados = EstadosSuelo3D.new()
	var c := Vector2i(3, 3)
	var h: Hechizo = Tinaja.agua_sin_dano()
	var g := Combate3D.new()
	var efecto: Dictionary = g.decidir_golpe(h)
	_ok("el agua moja sin daño ni empuje", h.elemento == "agua" and float(efecto["dano"]) == 0.0 and float(efecto["mojado"]) > 0.0 and h.fuerza_golpe == 0.0)
	g.free()
	var barro := CorazaElemento3D.new()
	barro.material = "barro"
	var brasa := CorazaElemento3D.new()
	brasa.material = "brasa"
	brasa.golpes = 1
	_ok("el contrato existente ablanda barro y rompe brasa", barro.reaccion_a(h) == "ablanda" and brasa.reaccion_a(h) == "rompe")
	barro.free()
	brasa.free()
	_ok("derrame limitado a nueve celdas", Tinaja.celdas_del_derrame(c).size() == 9)
	Terreno3D.poner_letra(Vector2i(4, 3), "#")
	_ok("el muro no recibe agua", not Tinaja.celdas_del_derrame(c).has(Vector2i(4, 3)))
	Terreno3D.poner_letra(Vector2i(4, 3), ".")
	Terreno3D.alturas[Vector2i(3, 2)] = 1
	_ok("el derrame no sube de piso", not Tinaja.celdas_del_derrame(c).has(Vector2i(3, 2)))
	Terreno3D.alturas.clear()
	# Dos grupos sobre un receptor no duplican el agua ni la reacción de su coraza.
	var cerca := Blanco.new()
	cerca.position = Terreno3D.centro_de(Vector2i(4, 3), Terreno3D.y_pies(c))
	root.add_child(cerca)
	cerca.add_to_group("combate3d")
	cerca.add_to_group("reactivo3d")
	var lejos := Blanco.new()
	lejos.position = Terreno3D.centro_de(Vector2i(5, 3), Terreno3D.y_pies(c))
	root.add_child(lejos)
	lejos.add_to_group("combate3d")
	var arriba := Blanco.new()
	arriba.position = cerca.position + Vector3.UP * Terreno3D.ALTO_NIVEL
	root.add_child(arriba)
	arriba.add_to_group("combate3d")
	var tinaja := Tinaja.new()
	tinaja.preparar(c)
	root.add_child(tinaja)
	_ok("la tinaja tapa su casilla mientras está entera", Terreno3D.bloqueada(c))
	tinaja.on_spell_hit(preload("res://nucleo/fire_rune.tres"))
	_ok("cualquier sello rompe y libera la casilla", tinaja.rota and not Terreno3D.bloqueada(c))
	_ok("el receptor cercano recibe agua una vez", cerca.impactos == 1 and cerca.recibido.elemento == "agua")
	_ok("fuera de radio y en otro piso no recibe", lejos.impactos == 0 and arriba.impactos == 0)
	_ok("el suelo queda mojado por el contrato del mundo", Terreno3D.estados.tiene(c, EstadosSuelo3D.MOJADA))
	tinaja.recibir_explosion(Vector3.ZERO)
	_ok("un segundo impacto no repite el derrame", cerca.impactos == 1)
	var parseado: Dictionary = Puzle3D.parsear("; pieza apoyo tinaja_fragil 3 3")
	_ok("pieza válida en el lector del nivel", (parseado["avisos"] as Array).is_empty() and (parseado["piezas"] as Array).size() == 1)
	tinaja.free()
	cerca.free()
	lejos.free()
	arriba.free()
	print("COMPROBACIONES: ", comprobaciones)
	print("TOTAL DE FALLOS: ", fallos)
	quit(0 if fallos == 0 else 1)
