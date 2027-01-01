extends "res://escenas/lab_canouro.gd"
## La guarida conserva su presentación, los límites de vida y los estados de combate.
const P = preload("res://escenas/canouro_encuentro.gd").Paso
var fase: int:
	get: return g.fase
var modo: String:
	get: return "ladron" if action=="robo" else action
var carreras := 0
var _brasero
var rastro: Array = []
var _ultimo_tramo := Vector3.INF
var ronda := 0
var ultimo_turno := -1
var recuperacion := 0.0
var clips := {}
var fase_anterior := 1
## Lo que dura la ventana tras cortar un ataque. La ruta lo alarga (canouro_ruta_especiales.gd).
var premio := 2.5

func _reintentar():
	if changing or not is_inside_tree(): return
	get_tree().set_meta("canouro_reintento", true)
	super._reintentar()

func conectar_arena():
	if get_tree().has_meta("canouro_reintento"):
		get_tree().remove_meta("canouro_reintento")
		g.guarida.omitir = true
	f = self
	gl = self
	g.especiales = self

func configurar_variante():
	next = 5.0

## Ganchos del encuentro que solo usa la ruta (canouro_ruta_especiales.gd).
func al_levantarse() -> bool:
	return false

func al_empezar_vuelta() -> void:
	pass

func prepare_rig():
	super.prepare_rig()
	if not pose_ready: return
	# El reproductor de la guarida cuelga del propio esqueleto, no del GLB.
	var biblioteca := AnimationLibrary.new()
	for nombre in CanPoses.SCORE.keys()+["Gallop_Jump","Gallop"]:
		var fuente: String = nombre if nombre.begins_with("Gallop") else "CanVFX_"+nombre
		var anim: Animation = boss.pj._ap.get_animation(fuente).duplicate()
		for i in range(anim.get_track_count()-1,-1,-1):
			var hueso := String(anim.track_get_path(i).get_concatenated_subnames())
			if rig_node.find_bone(hueso)<0:
				anim.remove_track(i)
			else:
				anim.track_set_path(i,NodePath(".:"+hueso))
		if anim.get_track_count()>0: biblioteca.add_animation(nombre,anim)
	g.actuacion.add_animation_library("VFX",biblioteca)
	print("GUARIDA VFX ",biblioteca.get_animation_list())

func pose(nombre:String,duracion:float,_bucle:=false):
	if not pose_ready or not is_instance_valid(boss): return
	var ap: AnimationPlayer = g.actuacion
	var ruta := "VFX/"+nombre
	if not ap.has_animation(ruta): return
	var velocidad := ap.get_animation(ruta).length/duracion if duracion>0 else 1.0
	g.actuacion.actual = -1
	g.actuacion.restante = 0.0
	ap.play(ruta,0.10,velocidad)
	clips[nombre] = true
	event("animacion",{"clip":nombre})

func animar_salto():
	pose("Gallop_Jump",0.62)

func mover_salto(t,_dt):
	boss.position = origin.lerp(target,t)

func centro_anillo():
	return g._pos(g.CENTRO)

func _braseros(encendidos:bool):
	var lista := []
	for r in (g.antorchas if fase==1 else g.exteriores):
		if not g.rotas.has(r) and (not encendidos or r.is_lit): lista.append(r)
	return lista

func _fuego_peligroso(jefe):
	var celdas := Combate3D.celdas_de_fuego(get_tree(),jefe.lanz)
	for c in celdas.keys():
		if celdas[c]<Combate3D.FUEGO_PELIGRO: celdas.erase(c)
	return celdas

func _parado(jefe,p):
	jefe.moviendo=0
	g._mirar(p)

func _ir(_jefe,_cv,p,v,dt):
	return g._avanzar(g._seguro(p),v,dt)

func _entrar(_modo):
	g._cancelar()

func _soltar(_jefe,_cv):
	_brasero=null

func preparar_accion():
	if action in ["aliento","manada","cargas","aullido","sombra","escudo"]:
		g._mirar(target)

func cargar_tras_accion():
	if fase==3 and g.paso==P.DISTANCIA:
		g._apuntar()
	elif fase==1:
		g._salto_corto=0.0
		g._impulso=0.46

func poner_tramo(p):
	_ultimo_tramo=p
	var n=plane(fx,p+Vector3.UP*0.07,1.45,1.15,0)
	rastro.append({"p":p,"t":7.5,"fuego":-1.0,"nodo":n})

func estela(segmento):
	if level==0: return
	poner_tramo(boss.position)
	var tr=rastro.back()
	tr.t=2.4
	tr.carga=carreras
	tr.segmento=segmento

func prender(i):
	var tr=rastro[i]
	if tr.fuego>=0: return
	tr.fuego=1.0
	if tr.has("carga"):
		tr.segmento.activo=false
		tr.propagar=0.075
	tr.t=1.4
	var luz:=OmniLight3D.new()
	luz.light_color=Color(1,0.42,0.12)
	luz.omni_range=2.1
	tr.nodo.add_child(luz)

func _physics_process(dt):
	super._physics_process(dt)
	if get_tree().paused: return
	for i in range(rastro.size()-1,-1,-1):
		var tr=rastro[i]
		if tr.has("propagar"):
			tr.propagar-=dt
			if tr.propagar<=0:
				tr.erase("propagar")
				for j in [i-1,i+1]:
					if j>=0 and j<rastro.size() and rastro[j].get("carga",-1)==tr.carga and dist(tr.p,rastro[j].p)<u:
						prender(j)
				if not ended and is_instance_valid(boss) and g.paso==P.CORRE and dist(tr.p,boss.position)<u:
					g._exponer(1.6)
					g._estado(P.ATURDIDO,1.6)
					g.trazado.hide()
					native_event("alcanzado")
		rastro[i].t-=dt
		if rastro[i].t<=0:
			rastro[i].nodo.queue_free()
			rastro.remove_at(i)

func evento_arena(nombre):
	event(nombre)
	if nombre.begins_with("carga_"): carreras+=1
	if level==0 or not loaded: return
	if nombre in ["mota","cegado_exterior","impacto_muro","caida","rotura"]:
		flare(boss.position)
	if nombre in ["mota","cegado_exterior","acecho","furia","fin"]:
		stop(nombre)
		recuperacion=0
	if nombre=="furia":
		ripples(boss.position,3.8*u,1.25,true)
		sparks(muzzle(),18,false)

func disponibles()->Array:
	var lista: Array=[]
	if level==0: return lista
	match fase:
		1:
			if level>=2: lista.append("escudo")
			lista.append_array(["salto","cerco"])
			if level>=2: lista.append("robo")
			if level==3: lista.append("vinculos")
		2:
			if level>=2: lista.append_array(["aliento","manada"])
			if level==3: lista.append("aullido")
		3:
			if level==3: lista.append_array(["sombra","cargas","circulo"])
			if level>=2: lista.append("escudo")
	return lista

func key(k):
	if k!=KEY_F2 or not started or ended:
		super.key(k)
		return
	get_viewport().set_input_as_handled()
	var lista:=disponibles()
	if lista.is_empty():
		msg("Sin especiales en esta fase y variante")
		return
	forced=lista[(lista.find(extra.get("prueba",""))+1)%lista.size()]
	extra.prueba=forced
	wait_key=0.8
	event("practica",{"accion":forced})
	msg("Próximo ataque · "+forced)

func turno(dt:float)->bool:
	if not loaded or not started or changing or ended or level==0: return false
	if fase_anterior!=fase:
		fase_anterior=fase
		ronda=0
		ultimo_turno=-1
		forced=""
		next=elapsed+1.0
	if recuperacion>0:
		recuperacion-=dt
		g.actuacion.advance(dt)
		return true
	if action!="" and cv.expuesto():
		stop("luz")
		return false
	if action=="":
		if cv.expuesto() or boss.stun_timer>0 or wait_key>0: return false
		if fase==1 and (boss._ataque>0 or g._doble or g.actuacion.restante>0): return false
		if fase==2 and (g.paso!=P.PATRULLA or g._reloj>(1.6 if forced!="" else 1.3)): return false
		if fase==3 and (g.paso!=P.DISTANCIA or g._segunda): return false
		var numero:int=g._turno if fase==2 else g._carga
		var final_anillo:bool=toca_anillo()
		if forced=="" and not final_anillo:
			if elapsed<next or (fase!=1 and numero==ultimo_turno): return false
		var lista:=disponibles()
		if lista.is_empty(): return false
		var op:String=forced
		forced=""
		if op=="":
			op=elegir(lista)
			if op=="":
				next=elapsed+0.5
				return false
		if op in ["robo","vinculos"] and _braseros(true).size()<(2 if op=="vinculos" else 1):
			msg("Reaviva los braseros para practicar "+op)
			next=elapsed+1
			return false
		ultimo_turno=numero
		begin(op)
	if fase==3: g.t+=dt
	if action in ["aullido","robo"]:
		age+=dt
		if action=="aullido" and age>=1.6:
			g._oleada()
			for r in g.exteriores: r.apagar_llama()
			stop("rugido")
		elif action=="robo" and age>=1.9:
			_brasero.apagar_llama()
			stop("robo")
	else:
		run(dt,1.0)
	g.actuacion.advance(dt)
	return true

## El anillo de la última llama, cuando el jefe está en las últimas.
func toca_anillo()->bool:
	return level==3 and fase==3 and boss.health<=16 and not ring_done

## Qué ataque toca: por rondas. "" = ninguno ahora.
func elegir(lista:Array)->String:
	var final_anillo:=toca_anillo()
	var op:String="circulo" if final_anillo else lista[ronda%lista.size()]
	ronda+=1
	if op=="circulo" and not final_anillo: op="escudo"
	if fase==1 and int(extra.get("muros",0))>=2:
		var fuego:Dictionary=_fuego_peligroso(boss)
		if not fuego.is_empty() and boss._celdas_entre(boss.position,mid.position,fuego):
			op="salto"
	return op

func begin(op:String):
	super.begin(op)
	match op:
		"salto":
			target=g._seguro(target)
			visuals.get_child(0).position=target+Vector3.UP*0.063
		"robo":
			var luces:Array=_braseros(true)
			luces.sort_custom(func(a,b):return dist(a.position,origin)<dist(b.position,origin))
			_brasero=luces[0]
			face=xz(_brasero.position-origin).normalized()
			g._mirar(_brasero.position)
			pose("Robo",0.0,true)
			msg("Roba la luz")
		"aullido":
			visual_event("aullido")
			msg("Aullido")
		"circulo":
			pose("Gallop",0.0,true)

func reward(label:String,duration:float):
	super.reward(label,duration)
	cv._t_niebla=premio
	recuperacion=0.82
	if fase!=1:
		g._exponer(premio)
		g._estado(P.CEGADO if fase==2 else P.ATURDIDO,premio)

func dawn():
	# Dejar terminar la caída y su iluminación antes de mostrar el grimorio.
	await get_tree().create_timer(4.05,false).timeout
	if is_inside_tree() and not changing: super.dawn()

