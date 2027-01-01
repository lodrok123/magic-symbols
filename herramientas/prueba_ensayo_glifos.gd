extends "res://herramientas/prueba_glifos_ganados.gd"
## Ensaya cada cofre de glifo desde el panel de revisión de la Fraga. El menú solo monta ese panel con el perfil de revisión (`-- --fraga`):
##   powershell -NoProfile -ExecutionPolicy Bypass -File tools\gd_claude.ps1 prueba_ensayo_glifos -Extra "--fraga"
## 01/01/2027: sin `--fraga` daba un error de script (panel nulo) y salía en rojo en cualquier batería; ahora sale SALTADA con el motivo.
const TR = preload("res://nucleo/tramos_fraga.gd")
func _escenario() -> void:
	if not OS.get_cmdline_user_args().has("--fraga"):
		_saltar_prueba("prueba_ensayo_glifos necesita el perfil de revisión de la Fraga: tools\\gd_claude.ps1 prueba_ensayo_glifos -Extra \"--fraga\"")
		return
	kit_de_pruebas = false
	reloj = Reloj.new()
	root.add_child(reloj)
	Partida.carpeta = "user://fraga_menu_"+str(Time.get_ticks_usec())+"/"
	Partida.ruta_flags_v1 = Partida.carpeta+"flags.json"
	Partida.ruta_misiones_v1 = Partida.carpeta+"misiones.json"
	Partida.nueva()
	var hogar := Partida.carpeta
	change_scene_to_file(MenuPausa.RUTA_MENU_PRINCIPAL)
	await scene_changed
	await avanzar(20)
	var revision := root.get_node("RevisionFraga")
	for i in TR.SALAS.size():
		var s: Array = TR.SALAS[i]
		var nombre := String(s[1]).get_slice("cofre de ",1).to_lower()
		if not nombre in ["pulso","rebote","buscar","suelo","carga"]: continue
		var caso: Dictionary = CASOS.filter(func(c):return c.nombre==nombre)[0]
		print("ENSAYO ",nombre)
		revision.call("abrir")
		revision.call("_grupo",s[0],i)
		revision.call("iniciar")
		while Niveles.entrando: await process_frame
		maqueta = current_scene
		lanzador = get_first_node_in_group("spellcaster") as Lanzador3D
		jugador = Niveles._jugador(self)
		await avanzar(20)
		_ok("antes del cofre "+nombre,not _en_libro(caso) and not Flags.i().tiene(_flag(caso)) and celda_jugador()==Vector2i(s[2],s[3]))
		_ok("ceremonia "+nombre,await _coger_cofre(caso))
		_ok("aprendido "+nombre,_ganado(caso))
		await Niveles.entrar(self,MenuPausa.RUTA_MENU_PRINCIPAL,true,false)
		for espera in 15:await process_frame
		maqueta = null
		_ok("restaurar perfil "+nombre,Partida.carpeta==hogar)

