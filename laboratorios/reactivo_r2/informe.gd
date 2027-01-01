extends SceneTree
## Resume el último registro con al menos una sala del laboratorio.
func _initialize():
	var ruta="user://playtest_logs/"
	var archivos=DirAccess.get_files_at(ruta)
	archivos.sort()
	archivos.reverse()
	for nombre in archivos:
		if not nombre.ends_with(".jsonl"):continue
		var f=FileAccess.open(ruta+nombre,FileAccess.READ)
		if f==null:continue
		var visitas=[]
		var v={}
		while not f.eof_reached():
			var linea=f.get_line().strip_edges()
			if linea.is_empty():continue
			var lector=JSON.new()
			if lector.parse(linea)!=OK:continue
			var dato=lector.data
			if not dato is Dictionary:continue
			if dato.evento=="mi_sala":
				v={"sala":dato.sala,"kit":dato.kit,"lanzamientos":0,"impactos":0,"pistas":0,"inactivo":0,"resuelta":false,"salida":"sin cierre","recetas":{},"pasos":[],"antes":0,"despues":0}
				visitas.append(v)
			if v.is_empty():continue
			match dato.evento:
				"cast":
					v.lanzamientos+=1
					var receta=str(dato.elemento)+" + "+" + ".join(dato.glifos)
					v.recetas[receta]=v.recetas.get(receta,0)+1
				"mi_impacto":v.impactos+=1
				"mi_pista":v.pistas=dato.total
				"mi_inactividad":v.inactivo+=1
				"mi_resuelta":v.resuelta=true
				"mi_salida":
					v.salida=dato.motivo
					v.pasos=dato.pasos
					v.resuelta=dato.resuelta
				"cast_cancelado":
					if dato.get("desde_disparo",-1)>=0:v.despues+=1
					else:v.antes+=1
				"modo_lanzar_cancelado":v.antes+=1
		if visitas.is_empty():continue
		var salida=FileAccess.open("user://Informe_reactivo.txt",FileAccess.WRITE)
		salida.store_line("MUNDO REACTIVO   /   "+nombre+"\n")
		for x in visitas:
			salida.store_line("Sala %02d   ·   %s   ·   %s   ·   %s"%[x.sala,["Libre","Cueva","Agua y fuego"][x.kit],"Resuelta" if x.resuelta else "Sin resolución registrada",x.salida])
			salida.store_line("Lanzamientos %d   Contactos y contagios %d   Pistas %d   Pausas de 15 s o más %d"%[x.lanzamientos,x.impactos,x.pistas,x.inactivo])
			salida.store_line("Cancelaciones de apuntado o previas %d   Recuperaciones interrumpidas %d"%[x.antes,x.despues])
			for k in x.recetas:salida.store_line("  %d × %s"%[x.recetas[k],k])
			salida.store_line("Reacciones registradas al salir   "+" · ".join(x.pasos)+"\n")
		salida.close()
		print("INFORME ",visitas.size())
		quit(0)
		return
	quit(1)
