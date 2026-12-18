extends SceneTree

var fallos := 0

class JugadorPrueba extends Node:
	var muerto := false
	var vida := 1.0

func comprobar(ok: bool, mensaje: String) -> void:
	if not ok:
		fallos += 1
		print("FALLO ",mensaje)

func _initialize() -> void:
	await process_frame
	Estado.nuevo()
	var e := Estado.i()
	e.capacidad = 100
	Terreno3D.cargar_datos([".......",".......",".......",".......",".......",".......","......."],{})
	var c := Vector2i(3,3)
	var punto := Terreno3D.centro_de(c)
	for i in 3:
		var factor: float = [1.0,1.25,1.5][i]
		var sufijo: String = ["","_ii","_iii"][i]
		var n: int = [2,3,5][i]
		e.agregar("resina",n)
		comprobar(Sintesis.hacer("bomba_resina",{"resina":n},"hoguera"),"fabricar")
		comprobar(e.cuenta("bomba_resina"+sufijo)==1,"pila independiente")
		comprobar(Objetos.efecto("bomba_resina"+sufijo).dano == 10*factor,"daño")
		comprobar(Mejoras.cura_de("pocion"+sufijo) == 40*factor,"cura")
		comprobar(Objetos.efecto("antidoto"+sufijo).dura == 90*factor,"protección")
		Terreno3D.estados = EstadosSuelo3D.new()
		var res := Lanzables.aplicar(self,null,null,"orbe_agua"+sufijo,punto)
		var total := 0
		for x in 7:
			for y in 7:
				var celda := Vector2i(x,y)
				if Terreno3D.estados.tiene(celda,"mojada"):
					total += 1
					comprobar(Terreno3D.estados.queda(celda,"mojada") == 20*factor,"reloj")
		print("Grado ",i+1," casillas ",total," segundos ",Terreno3D.estados.queda(c,"mojada"))
		comprobar(total == [1,5,13][i] and total == res.casillas,"disco")
		var baba := Lanzables.aplicar(self,null,null,"tarro_baba"+sufijo,punto)
		comprobar(baba.casillas == [5,13,29][i],"radio baba")
		comprobar(Terreno3D.estados.cuantas("pegajosa") == baba.casillas,"disco completo")
		comprobar(Terreno3D.estados.queda(c,"pegajosa") == 6*factor,"duración baba")
		Lanzables.aplicar(self,null,null,"bulbo_luz"+sufijo,punto)
		comprobar(Mundo3D.iluminada(c+Vector2i(3+i,0)),"luz")
		Mundo3D.avanzar_iluminadas(60*factor+0.1)
		comprobar(not Mundo3D.iluminada(c),"fin de luz")
	comprobar(Sintesis.resultado("pocion",{"seta_humeda":5})=="pocion_iii:1","poción concentrada")
	comprobar(Sintesis.resultado("pocion",{"seta_humeda":5,"seta_asada":5})=="pocion:1","opuestos")
	comprobar(Sintesis.resultado("bomba_humo",{"esporas":3})=="bomba_humo_ii:1","humo")
	comprobar(Sintesis.resultado("tonico_tinta",{"resina":8})=="tonico_tinta:1","tónico fijo")
	var consumibles := Consumibles.new()
	consumibles.jugador = JugadorPrueba.new()
	e.agregar("balsamo_protector_iii")
	comprobar(consumibles.usar("balsamo_protector_iii") and consumibles.escudo_t == 30,"bálsamo III")
	e.agregar("infusion_brezo_ii")
	comprobar(consumibles.usar("infusion_brezo_ii") and consumibles.regen_t == 15 and consumibles.regen_tasa == 3.75,"infusión II")
	consumibles.jugador.free()
	for id in Sintesis.Grados.BASES:
		for sufijo in ["_ii","_iii"]:
			var variante: String = id+sufijo
			comprobar(Objetos.efecto(variante).get("base") == id, variante)
			comprobar(Objetos.es_lanzable(variante) or Objetos.es_consumible(variante),variante)
	Terreno3D.olvidar_datos()
	Estado.nuevo()
	print("FALLOS: ",fallos)
	quit(1 if fallos else 0)
