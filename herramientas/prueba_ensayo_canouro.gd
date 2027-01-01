extends SceneTree
## Ensaya cada tramo del Canouro desde el panel de revisión de la Fraga. El menú solo monta ese panel con el perfil de revisión (`-- --fraga`):
##   powershell -NoProfile -ExecutionPolicy Bypass -File tools\gd_claude.ps1 prueba_ensayo_canouro -Extra "--fraga"
## 01/01/2027: sin `--fraga` daba un error de script (panel nulo) y se quedaba colgada hasta que la cortaba el corredor; ahora sale SALTADA con el motivo.
const T = preload("res://nucleo/tramos_fraga.gd")
var errores := 0

func _initialize() -> void:
	_prueba.call_deferred()

func _prueba() -> void:
	if not OS.get_cmdline_user_args().has("--fraga"):
		print("SALTADA: prueba_ensayo_canouro necesita el perfil de revisión de la Fraga: tools\\gd_claude.ps1 prueba_ensayo_canouro -Extra \"--fraga\"")
		quit(0)
		return
	Partida.carpeta="user://ensayo_antes/"
	change_scene_to_file(MenuPausa.RUTA_MENU_PRINCIPAL)
	await scene_changed
	for i in 12:await process_frame
	var panel := root.get_node("RevisionFraga")
	for i in T.SALAS.size():
		var s: Array=T.SALAS[i]
		if s[0]!=4:continue
		panel.call("abrir")
		panel.call("_grupo",4,i)
		panel.call("iniciar")
		while Niveles.entrando: await process_frame
		var jefe = current_scene.get_node("CanouroJefe")
		var n := int(String(s[5]).right(1))
		for paso in 160:
			await physics_frame
			if paso<12:continue
			if n==4 and jefe.desenlace!=null:break
			if n==0 and jefe.guarida.entrada:break
			if n in [1,2,3] and jefe.fase==n and jefe.jefe!=null and not jefe.guarida.entrada:break
		var ok := false
		if n==0:ok = jefe.guarida.entrada
		elif n==4:ok = jefe.desenlace!=null and jefe.jefe==null and not Flags.i().tiene(HiloDemo.F_GRIMORIO)
		else:ok = jefe.fase==n and jefe.jefe!=null and not jefe.guarida.entrada
		print("OK " if ok else "FALLO ",s[1]," fase ",jefe.fase)
		if not ok:errores+=1
		await Niveles.entrar(self,MenuPausa.RUTA_MENU_PRINCIPAL,true,false)
		for espera in 15:await process_frame
		if Partida.carpeta!="user://ensayo_antes/":errores+=1
	print("FALLOS: ",errores)
	quit(errores)

