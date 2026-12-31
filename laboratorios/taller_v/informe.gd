extends SceneTree
# Un registro por visita. Conserva abandonos y agrupa las recetas reales de PlayLog.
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
			var e=lector.data
			if not e is Dictionary:continue
			if e.evento in ["mi_sala","obra_entrada"]:
				v={"sala":int(e.sala),"usos":0,"tinta":0.0,"pistas":0,"recetas":{},"acciones":{},"impactos":0,"via":"","salida":"cerrar","pausas":0,"sol":false,"movimiento":0,"resta":0.0,"recupera":0,"previa":0,"intentos":0,"salud":-1,"fin":-1,"movidas":0,"uso_final":0}
				visitas.append(v)
			if v.is_empty():continue
			match e.evento:
				"v_mover":v.movidas+=1
				"cast":
					v.usos+=1
					var receta=str(e.elemento)+" + "+" + ".join(e.glifos)
					v.recetas[receta]=v.recetas.get(receta,0)+1
				"receta_v2":v.tinta+=float(e.get("coste_tinta",0))
				"v_contacto":v.impactos+=1
				"mi_pista":v.pistas=e.total
				"obra_pista":
					if e.abierta:v.pistas+=1
				"ii_transferencia":
					var clave=e.causa+" · "+e.resultado
					v.acciones[clave]=v.acciones.get(clave,0)+1
				"ii_solucion":
					v.salud=e.get("salud",-1)
					v.via=e.via
					v.sol=true
					v.uso_final=v.usos
				"mi_salida","ii_cambio":
					v.salida=e.motivo
					v.fin=e.get("conservacion",-1)
				"obra_salida":v.sol=e.resuelta
				"mi_inactividad":v.pausas+=1
				"cast_cancelado":
					if e.get("desde_disparo",-1)>=0:
						v.recupera+=1
						v.resta+=float(e.get("t_restante",0))
						if e.get("motivo","")=="movimiento":v.movimiento+=1
					else:v.previa+=1
				"modo_lanzar_cancelado":v.previa+=1
		if visitas.is_empty():continue
		var out=FileAccess.open("user://Informe_reactivo.txt",FileAccess.WRITE)
		out.store_line("EL TALLER DEL ALQUIMISTA V    /    "+nombre+"\n")
		var mejores={}
		for x in visitas:
			out.store_line("Sala %02d   ·   %s   ·   %s"%[x.sala,"Resuelta · "+x.via if x.sol else ("Experimentación libre" if x.sala==6 else "Sin resolución registrada"),x.salida])
			out.store_line("Lanzamientos %d   Tinta de las recetas %.1f   Contactos directos %d   Pistas %d"%[x.usos,x.tinta,x.impactos,x.pistas])
			out.store_line("Apuntados cancelados %d   Recuperaciones interrumpidas %d"%[x.previa,x.recupera])
			if x.recupera:out.store_line("   Por movimiento %d · Tiempo restante medio %.2f s"%[x.movimiento,x.resta/x.recupera])
			out.store_line("Objetos recolocados %d"%x.movidas)
			for k in x.recetas:out.store_line("   %d × %s"%[x.recetas[k],k])
			for k in x.acciones:out.store_line("   %d × %s"%[x.acciones[k],k])
			if x.fin>=0:out.store_line("Conservación al salir %d %%"%x.fin)
			if x.salud>=0:out.store_line("Conservación al resolver %d %%"%x.salud)
			if x.sol:
				out.store_line("Hasta resolver   %d lanzamientos · Después %d"%[x.uso_final,x.usos-x.uso_final])
				mejores[x.sala]=mini(mejores.get(x.sala,9999),x.uso_final)
			out.store_line("")
		out.store_line("Mejores resultados de esta sesión")
		for sala in mejores:out.store_line("   Sala %02d    %d lanzamientos"%[sala,mejores[sala]])
		out.close()
		print("INFORME ",visitas.size())
		quit(0)
		return
	quit(1)

