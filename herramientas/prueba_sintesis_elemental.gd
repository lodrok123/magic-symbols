extends SceneTree

const UI = preload("res://presentacion/ui/sintesis_ui.gd")
const Pieza = preload("res://nucleo/materiales/estado_material.gd")

class Receptor extends Node3D:
	var pieza := Pieza.new("madera")
	var reaccion := ""
	var suelo := ""
	func impacto_filtrado(tipo: String, _p: Vector3) -> void:
		suelo = tipo
	func on_spell_hit(runa: RuneData, _dir: Vector3) -> void:
		reaccion = pieza.aplicar(runa)

func _initialize() -> void:
	await process_frame
	var receptor := Receptor.new()
	root.add_child(receptor)
	Estado.nuevo()
	var e := Estado.i()
	e.capacidad = 40
	for caso in [
		[{}, "fuego", "prende"],
		[{"piedra":2}, "magma", "prende_fuerte"],
		[{"pluma":2}, "rayo", "chamusca"],
		[{"flor_rocio":3}, "agua", "moja"],
		[{"flor_rocio":3,"piedra":2}, "naturaleza", "moja"],
		[{"flor_rocio":3,"pluma":2}, "hielo", "escarcha"],
		[{"flor_rocio":2,"pluma":1}, "viento", ""],
		[{"flor_rocio":2,"piedra":1}, "tierra", "astilla"],
		[{"flor_rocio":2}, "fuego", "prende"]
	]:
		var mezcla := {"resina":2}
		mezcla.merge(caso[0])
		for id in mezcla:
			e.agregar(id,mezcla[id])
		var producto := Sintesis.resultado("bomba_resina",mezcla).get_slice(":",0)
		var antes := e.cuenta(producto)
		var hecho := Sintesis.hacer("bomba_resina",mezcla,"hoguera")
		if not hecho or e.cuenta(producto) != antes+1 or Lanzables.motivo_no(producto) != "":
			print("FALLO fabricación ",producto)
			print("FALLOS: 1")
			quit(1)
			return
		receptor.pieza = Pieza.new("madera")
		receptor.suelo = ""
		receptor.reaccion = "sin impacto"
		var impacto := Lanzables.aplicar(self,receptor,null,producto,Vector3.ZERO)
		if receptor.suelo != caso[1] or receptor.reaccion != caso[2] or impacto.objetos != 1:
			print("FALLO impacto ",caso,impacto,receptor.reaccion)
			print("FALLOS: 1")
			quit(1)
			return
		print("OK ",producto," ",receptor.reaccion)
	Estado.nuevo()
	print("FALLOS: 0")          # 01/01/2027: la línea que lee el corredor; sin ella daba SIN RESULTADO aunque pasara
	quit()
