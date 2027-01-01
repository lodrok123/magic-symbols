extends SceneTree

const Sistema = preload("res://presentacion/biomas/configuracion.gd")
const Componente = preload("res://presentacion/biomas/bioma_nivel.gd")

class Interior extends Node:
	var estilo := "cueva"
	var zona_luz := "cueva_hielo"
	var _mat_suelo: ShaderMaterial
	var _sol: DirectionalLight3D
	var _env: Environment
	var _hierba: Node
	var _agua_render: Node

func _init() -> void:
	var controlador := Sistema.new()
	var sol := DirectionalLight3D.new()
	var componente := Componente.new()
	var env := Environment.new()
	sol.light_energy = 1.53
	env.ambient_light_energy = 0.81
	var ok := true
	for clave in Sistema.PERFILES:
		var p = Sistema.PERFILES[clave]
		ok = ok and Sistema.resolver(clave)==p and LuzZona3D.ZONAS.has(p.zona_luz)
		for intento in 2:
			controlador.aplicar(p,{"sol":sol,"entorno":env})
			ok = ok and is_equal_approx(sol.light_energy,1.53*LuzZona3D.ZONAS[p.zona_luz].sol_energia)
	controlador.restaurar()
	ok = ok and is_equal_approx(sol.light_energy,1.53) and is_equal_approx(env.ambient_light_energy,0.81)
	ok = ok and Sistema.resolver("cueva","cueva_hielo")==Sistema.PERFILES.hielo
	ok = ok and Sistema.resolver("desconocido")==Sistema.PERFILES.bosque
	ok = ok and Sistema.resolver("ruinas","mazmorra_techada")==Sistema.PERFILES.ruinas
	controlador.aplicar(Sistema.PERFILES.pantano,{})
	controlador.restaurar()
	var interior := Interior.new()
	interior._sol = sol
	interior._env = env
	interior.add_child(componente)
	componente.aplicar()
	ok = ok and is_equal_approx(sol.light_energy,1.53*LuzZona3D.ZONAS.hielo.sol_energia)
	componente.aplicar(Sistema.PERFILES.pantano)
	ok = ok and is_equal_approx(sol.light_energy,1.53*LuzZona3D.ZONAS.pantano.sol_energia)
	componente.restaurar()
	ok = ok and is_equal_approx(sol.light_energy,1.53)
	interior.free()
	sol.free()
	print("V16 perfiles, valores repetidos y restauración ",ok)
	# 01/01/2027: las líneas que lee el corredor; con la de arriba sola daba SIN RESULTADO aunque pasara.
	print(("OK    " if ok else "FALLO ") + "perfiles de bioma: resolver, aplicar dos veces y restaurar")
	print("FALLOS: %d" % (0 if ok else 1))
	quit(0 if ok else 1)
