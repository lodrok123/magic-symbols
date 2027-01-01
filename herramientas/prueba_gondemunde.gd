extends SceneTree
## Ejecutar con --headless --fixed-fps 60 --script res://herramientas/prueba_gondemunde.gd
## El personaje usa las mismas colisiones y puertas de la escena, sin recolocarlo.
func _initialize():
	await process_frame
	var g=load("res://escenas/PruebaRuinasGondemunde.tscn").instantiate()
	root.add_child(g)
	current_scene=g
	g.manual=false
	await physics_frame
	var ruta=[Vector2(0,12),Vector2(-8.97,12),Vector2(-8.97,4),Vector2(0,4),Vector2(0,12),Vector2(8.97,12),Vector2(8.97,4),Vector2(0,4),Vector2(0,-25),Vector2(-2,-25),Vector2(-2,-31.6),Vector2(4.05,-31.6),Vector2(4.05,-25),Vector2(0,-25),Vector2(0,30)]
	var n:=0
	for destino in ruta:
		var pasos:=0
		while true:
			await physics_frame
			var pos:Vector3=g.mid.position
			var d:Vector2=destino-Vector2(pos.x,pos.z)
			if d.length()<.098:break
			g.paso(Vector3(d.x,0,d.y),1./60.)
			if pasos>1180:
				push_error("Bloqueo en %s hacia %s" % [pos,destino])
				print("FALLO el personaje se queda bloqueado en %s yendo a %s (tramo %d)" % [pos,destino,n])
				print("FALLOS: 1")      # la línea que lee el corredor: sin ella no daba veredicto
				quit(1)
				return
			pasos+=1
		print("TRAMO ",n," ",g.mid.position)
		n+=1
	print("FIN RUTA ",n)
	print("OK    el personaje recorre los %d tramos de la ruta sin quedarse bloqueado" % n)
	print("FALLOS: 0")
	quit()
