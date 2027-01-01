extends SceneTree
const T = preload("res://nucleo/tramos_fraga.gd")
var errores := 0

func _initialize() -> void:
	_iniciar.call_deferred()

func _iniciar() -> void:
	Partida.carpeta = "user://puntos_fraga/"
	for grupo in [1,2,3,0,4]:
		var puntos := T.SALAS.filter(func(s):return T.mapa(s)==T.NIVELES[grupo])
		if OS.get_cmdline_user_args().size()>1 and not OS.get_cmdline_user_args().has(str(grupo)):
			continue
		var muestra: Array = puntos[-1] if grupo!=4 else puntos[2]
		if grupo==3: muestra=puntos[6]
		if grupo==2: muestra=puntos[3]
		T.preparar(muestra)
		await Niveles.entrar(self,Niveles.escena_de(T.mapa(muestra)))
		var j := Niveles._jugador(self) as Jugador3D
		if j==null:
			print("FALLO jugador ",grupo)
			errores+=1
			continue
		for e in get_nodes_in_group("combate3d"):
			e.process_mode = Node.PROCESS_MODE_DISABLED
		var esperado := ["flecha"]
		for g in T.GANADOS:
			if muestra[4]>=g[0]: esperado.append(g[1])
		print("LIBRO ",grupo," ",Repertoire.active_sigils()," ",Repertoire.max_sigils_per_page," ",Estado.i().mejoras)
		if Repertoire.active_sigils().size()!=esperado.size() or not esperado.all(func(x):return Repertoire.sigil_active(x)) or Repertoire.max_sigils_per_page!=(3 if grupo!=0 else 2):
			print("FALLO libro ",grupo," ",esperado)
			errores+=1
		for s in puntos:
			T.colocar(current_scene,s)
			for i in 5: await physics_frame
			var cel := Vector2i(s[2],s[3])
			var real := Terreno3D.celda_de(j.global_position)
			var salidas := 0
			for dir in [Vector2i.LEFT,Vector2i.RIGHT,Vector2i.UP,Vector2i.DOWN]:
				if libre(cel+dir):salidas+=1
			var local := ""
			if grupo==3: local=str(current_scene.get_node("PuestoGuardabosques").get("dentro"))
			var bien := libre(cel) and real==cel and salidas>0 and absf(j.position.y-Terreno3D.y_pies(cel))<1.6
			if not bien:errores+=1
			print("OK " if bien else "FALLO ",s[1]," ",cel," -> ",real," salidas ",salidas," ",local)
		print("FIN GRUPO ",grupo)
	print("FALLOS: ",errores)
	quit(1 if errores else 0)

func libre(c: Vector2i) -> bool:
	return Terreno3D.en_mapa(c) and Terreno3D.letra_de(c) != "#" and not Terreno3D.bloqueada(c) and not Terreno3D.es_agua(c)
