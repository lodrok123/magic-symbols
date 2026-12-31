extends Node
const REGISTROS := "user://canouro_vfx/"
var ver := "D"
var level := 0
var scene
var g
var f
var gl
var boss
var mid
var cv
var u := 1.0
var hud := Label.new()
var file: FileAccess
var id := ""
var elapsed := 0.0
var boot := 0.0
var phase := 1
var total := {}
var last := {}
var exposed := 0.0
var damage := 0.0
var taken := 0.0
var ended := false
var changing := false
var started := false
var last_pos := Vector3.ZERO
var action := ""
var age := 0.0
var face := Vector3.RIGHT
var origin := Vector3.ZERO
var target := Vector3.ZERO
var cd := {}
var next := 0.0
var previous := ""
var extra := {}
var bodies := []
var fire_count := 0
var ring_done := false
var note := ""
var note_time := 0.0
var diag := false
var forced := ""
var loot
var collected := false
var visuals := Node3D.new()
var fx := Node3D.new()
var hits := {}
var tick := 0.0
var smoke_mat: StandardMaterial3D
var light_mat: StandardMaterial3D
var amber_mat: StandardMaterial3D
var loaded := false
var held := {}
var wait_key := 0.0

func _ready():
	process_mode = Node.PROCESS_MODE_ALWAYS
	scene = get_parent()
	g = scene.get_node("CanouroJefe")
	conectar_arena()
	g.fin_de_demo = false
	for arg in OS.get_cmdline_user_args():
		if arg in ["A","B","C","D"]:
			ver = arg
	if get_tree().has_meta("canouro_version"):
		ver = get_tree().get_meta("canouro_version")
		get_tree().remove_meta("canouro_version")
	level = "ABCD".find(ver)
	configurar_variante()
	for code in range(KEY_F2, KEY_F10+1):
		held[code] = Input.is_key_pressed(code) or Input.is_physical_key_pressed(code)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(REGISTROS))
	id = ver+"_"+str(int(Time.get_unix_time_from_system()))+"_"+str(OS.get_process_id())+"_"+str(Time.get_ticks_usec())
	file = FileAccess.open(REGISTROS+id+".jsonl",FileAccess.WRITE)
	if file == null:
		push_error("No se puede escribir telemetría")
	Engine.set_meta("can_lab",self)
	add_child(visuals)
	add_child(fx)
	prepare_art()
	var layer := CanvasLayer.new()
	layer.layer = 94
	add_child(layer)
	layer.add_child(hud)
	hud.set_anchors_preset(Control.PRESET_CENTER_TOP)
	hud.position = Vector2(-310,6)
	hud.custom_minimum_size.x = 620
	hud.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_theme_color_override("font_outline_color",Color.BLACK)
	hud.add_theme_constant_override("outline_size",6)
	hud.add_theme_font_size_override("font_size",16)
	smoke_mat = mat(Color(0.10,0.065,0.17,0.86))
	light_mat = mat(Color(0.49,0.86,1.0),1.8)
	amber_mat = mat(Color(1.0,0.43,0.09),2.2)
	hud.text = "CANOURO  "+ver+"    ·    Cargando la cueva…"
	event("inicio",{"motor":Engine.get_version_info().string})


func conectar_arena():
	f = scene.get_node("FasesJefe")
	gl = scene.get_node("GlifosJefe")

func configurar_variante():
	gl.dominio = level >= 2
	gl.version_completa = level == 3
	if gl.dominio: gl._t_ladron = 6.0
	if level>=2:
		f._t_ojos = 100000.0

func _input(e):
	if e is InputEventKey and e.pressed and not e.echo:
		var code = e.keycode if e.keycode!=0 else e.physical_keycode
		held[code]=true
		key(code)

func _reintentar():
	if changing or not is_inside_tree(): return
	_recargar(ver)

func _recargar(variante):
	changing = true
	get_tree().set_meta("canouro_version", variante)
	get_tree().paused = false
	get_tree().reload_current_scene.call_deferred()

func key(k):
	if changing: return
	var n := [KEY_F5,KEY_F6,KEY_F7,KEY_F8].find(k)
	if n>=0 or k==KEY_F9:
		get_viewport().set_input_as_handled()
		finish("reinicio" if n<0 or n==level else "cambio")
		_recargar("ABCD"[n] if n>=0 else ver)
	elif k==KEY_F10:
		get_viewport().set_input_as_handled()
		OS.shell_open(ProjectSettings.globalize_path(REGISTROS))
	elif k==KEY_F4:
		get_viewport().set_input_as_handled()
		event("marca")
		msg("Marca guardada")
	elif k==KEY_F3:
		get_viewport().set_input_as_handled()
		diag = not diag
	elif k==KEY_F2 and not started:
		msg("Acércate al Canouro para practicar")
	elif k==KEY_F2 and level>0 and started and not ended:
		get_viewport().set_input_as_handled()
		var list := ["salto","cerco"]
		if level>=2: list=["escudo","aliento","manada","salto","cerco"]
		if level==3: list.append_array(["sombra","cargas","vinculos","circulo","aullido"])
		var index := (list.find(extra.get("prueba",""))+1)%list.size()
		forced = list[index]
		wait_key=0.8
		extra.prueba = forced
		event("practica",{"accion":forced})
		msg("Práctica al quedar libre · "+forced)

func msg(s):
	note = s
	note_time = 1.8

func xz(v:Vector3)->Vector3:
	return Vector3(v.x,0,v.z)

func dist(a:Vector3,b:Vector3)->float:
	return xz(a-b).length()

func coords(p:Vector3)->Array:
	return [snappedf(p.x,0.01),snappedf(p.z,0.01)]

func event(tag:String,data:Dictionary={}):
	if ended: return
	if tag=="rebote" and level>0 and data.has("p"): sparks(Vector3(data.p[0],last_pos.y+0.58,data.p[1]),10)
	var rec := {"edicion":"VFX2","intento":id,"version":ver,"s":snappedf(elapsed,0.001),"fase":phase,"evento":tag,"especial":action,"datos":data}
	if is_instance_valid(mid):
		rec.mid = coords(mid.position)
		rec.vida = mid.vida
		rec.tinta = mid.tinta.actual
	if is_instance_valid(boss):
		rec.jefe = coords(boss.position)
		rec.pv = boss.health
		rec.expuesto = cv.expuesto() if cv!=null else false
	total[tag]=int(total.get(tag,0))+1
	if file == null: return
	file.store_line(JSON.stringify(rec))
	file.flush()

func finish(reason):
	if ended: return
	var row := {"resultado":reason,"segundos":snappedf(elapsed,0.01),"fase":phase,"expuesto_s":snappedf(exposed,0.01),"dano_jefe":damage,"dano_mid":taken,"eventos":total.duplicate(),"practica":extra.has("prueba")}
	event("fin",row)
	ended=true
	if file: file.close()
	var summary := FileAccess.open(REGISTROS+id+".csv",FileAccess.WRITE)
	if summary:
		summary.store_csv_line(["intento","version","resultado","practica","segundos","fase","expuesto_s","dano_jefe","dano_mid","hechizos","rebotes","espalda","propagaciones","motes"],";")
		summary.store_csv_line([id,ver,reason,str(row.practica),str(row.segundos),str(phase),str(row.expuesto_s),str(damage),str(taken),str(total.get("cast",0)),str(total.get("rebote",0)),str(total.get("espalda",0)),str(total.get("alcanzado",0)),str(total.get("mote",0))],";")
		summary.close()
	print("CANOURO FIN ",id," ",reason)
	hud.text = ver+"  ·  "+reason.to_upper()+"  ·  F9 repetir  ·  F5–F8 cambiar  ·  F10 registros"

func _exit_tree():
	finish("salida")
	if Engine.get_meta("can_lab", false) == self: Engine.remove_meta("can_lab")

func _physics_process(dt):
	if ended or changing or get_tree().paused: return
	if not loaded:
		boot+=dt
		if not is_instance_valid(g.jefe) or g.jefe._cv2==null:
			if boot>15.0:
				push_error("Sin Canouro o Mid. Comprueba los recursos importados.")
				finish("error de carga")
			return
		boss=g.jefe
		mid=boss.jugador
		cv=boss._cv2
		u=Terreno3D.casilla
		loaded=true
		prepare_rig()
		last={"pv":boss.health,"vida":mid.vida,"exp":false,"modo":"","luces":-1,"carreras":0}
		event("listo",{"modelo_jefe":g.con_modelo_propio,"casilla":u,"kit":Lanzador3D.progresion_de(scene)})
		print("CANOURO ABCD LISTO ",id)
	if not is_instance_valid(boss) or boss.muerto or boss.health<=0:
		damage+=maxf(0,float(last.pv))
		clear_fx()
		if level==3: dawn()
		finish("victoria")
		return
	last_pos=boss.position
	if g.despierto and not started:
		started=true
		event("despierta")
	if started: elapsed+=dt
	if phase!=f.fase:
		phase=f.fase
		if phase==2 and level>=2 and gl!=self: gl._vida_ref=boss.health
		event("fase")
		next=elapsed+2.0
		if phase==3 and action!="":
			stop("aullido")
	if last.pv!=boss.health:
		damage+=maxf(0,last.pv-boss.health)
		event("vida_jefe",{"delta":boss.health-last.pv})
		last.pv=boss.health
	if mid.vida!=last.vida:
		taken+=maxf(0,last.vida-mid.vida)
		event("vida_mid",{"delta":mid.vida-last.vida})
		last.vida=mid.vida
	if mid.muerto:
		finish("derrota")
		mid.reaparecio.connect(_reintentar, CONNECT_ONE_SHOT)
		return
	if cv.expuesto() and started: exposed+=dt
	if cv.expuesto()!=last.exp:
		last.exp=cv.expuesto()
		event("expuesto" if last.exp else "velo")
	if last.modo!=gl.modo:
		if gl.modo=="ladron" and level>0: pose("Robo",0.0,true)
		if last.modo=="ladron" and gl.modo!="ladron" and pose_ready: boss.pj.animacion_actual=""
		last.modo=gl.modo
		event("modo",{"nombre":gl.modo})
	if last.carreras!=gl.carreras:
		previous=""
		last.carreras=gl.carreras
		event("carrera")
	tick-=dt
	note_time-=dt
	if tick<=0 and action in ["aliento","sombra","manada","cargas","vinculos"] and not bodies.is_empty() and not ended:
		var burning:Dictionary=gl._fuego_peligroso(boss)
		for ob in bodies:
			if ob.active and (ob.kind!="niebla" or ob.appear) and burning.has(Terreno3D.celda_de(ob.p)):
				trace(ob.p,ob.p,false)
				break
	if tick<=0:
		tick=0.1
		var lights:int=f._braseros(true).size()
		if lights!=last.luces:
			last.luces=lights
			event("braseros",{"encendidos":lights})
		hud.text="CANOURO VFX  %s    ·    F5–F8  A/B/C/D    ·    F9  repetir    ·    F10  registros"%ver
		if note_time>0: hud.text+="\n"+note
		elif started and not diag and level>0: hud.text+="\nF2  practicar ataque    ·    F3  datos    ·    F4  marca"
		elif diag: hud.text+="\nFase %s   ·   %.1f s   ·   %s   ·   %s PV   ·   %s lanzamientos"%[phase,elapsed,action if action!="" else gl.modo,roundi(boss.health),total.get("cast",0)]
		elif not started: hud.text+="\nT / H  grimorio    ·    1–4  páginas    ·    F3  datos    ·    F4  marca"
	if level>0 and action!="" and elapsed>float(extra.get("limite",INF)): stop("timeout")

func log_haz(t,length_,reason):
	event("haz_sostenido",{"duracion":t,"alcance":length_,"fin":reason})

func native_event(tag):
	visual_event(tag)
	event(tag)
	if level>0 and tag=="alcanzado" and is_instance_valid(boss):
		boss.stun_timer=maxf(boss.stun_timer,1.2)
	if tag=="teme_muro": fire_count+=1
	if tag=="carrera": previous=""
	if tag=="ladron_cortado" or tag=="ladron": next=maxf(next,elapsed+3.0)

func cast(ev,h):
	event("cast",ev)
	if not loaded or ended or h==null or level==0 or h.elemento!="fuego": return
	if h.glifos.has("muro") or h.glifos.has("linea_z"):
		extra.muros=int(extra.get("muros",0))+1


func pulse(cells,num):
	if ended or not loaded: return
	for b in bodies:
		if b.active and b.kind=="copia":
			for cell in cells:
				if dist(b.p,Terreno3D.centro_de(cell,0))<=(num+0.45)*u:
					remove_body(b)
					break

func airborne(who)->bool:
	return who==boss and action=="salto" and age>0.8 and age<1.42

func clear_fx():
	visuals.transform=Transform3D.IDENTITY
	for n in visuals.get_children(): n.queue_free()
	bodies.clear()
	hits.clear()

func mat(color:Color,power:=0.0)->StandardMaterial3D:
	var m:=StandardMaterial3D.new()
	m.albedo_color=color
	if color.a<1: m.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	if power>0:
		m.emission_enabled=true
		m.emission=color
		m.emission_energy_multiplier=power
	return m

func dot(at:Vector3,r:float,m,parent=visuals):
	var ball:=MeshInstance3D.new()
	var shape:=SphereMesh.new()
	shape.radial_segments=10
	shape.rings=5
	ball.mesh=shape
	ball.material_override=m
	ball.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(ball)
	ball.position=at
	ball.scale=Vector3.ONE*r*2
	return ball

func flash(p:Vector3):
	flare(p)

func body(kind:String,p:Vector3,r:float,node):
	var b={"kind":kind,"p":p,"r":r,"n":node,"active":true}
	bodies.append(b)
	return b

# Sólo se conserva la imagen. Se elimina el daño y la detección en el mismo paso.
func dissolve_breath(cells:Array,local_hit:bool):
	var bands:Dictionary={}
	for cell in cells:
		if not is_instance_valid(cell.n) or cell.kind!="niebla" or not cell.n.visible or cell.n.get_parent()!=visuals: continue
		var row:=roundi(cell.length_*3.0/u)
		if not bands.has(row):
			var group:=Node3D.new()
			fx.add_child(group)
			var mist:ShaderMaterial=palette[0].duplicate()
			bands[row]=[group,mist]
			var duration:=0.22 if local_hit else 0.40+0.011*row
			var tw:=group.create_tween().set_parallel().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
			tw.tween_method(func(value): mist.set_shader_parameter("gain",value),1.0,0.0,duration)
			tw.tween_property(group,"position",face*0.14+Vector3.UP*0.085,duration)
			tw.chain().tween_callback(group.queue_free)
		cell.n.reparent(bands[row][0],true)
		cell.n.material_override=bands[row][1]

func remove_body(b):
	b.active=false
	if b.kind=="niebla" and b.n.visible:
		dissolve_breath([b],true)
	else:
		b.n.visible=false
	if b.kind!="niebla" or wisps.size()<18:
		flash(b.p)
	else:
		sparks(b.p,2)
	event("disipa_"+b.kind)

func segment(p:Vector3,a:Vector3,b:Vector3)->float:
	if dist(a,b)<0.001: return dist(p,a)
	return xz(p).distance_to(Geometry3D.get_closest_point_to_segment(xz(p),xz(a),xz(b)))

func shield_limit(a:Vector3,dir:Vector3,len_m:float)->float:
	if action!="escudo" or age<0.7 or ended: return len_m
	var d:=xz(dir).normalized()
	var q:=xz(a-boss.position)
	var k:=q.dot(d)
	var z:=k*k-q.length_squared()+pow(0.92*u,2)
	if z<0: return len_m
	var hit:float=-k-sqrt(z)
	if hit<0 or hit>len_m: return len_m
	if (q+d*hit).normalized().dot(face)<cos(deg_to_rad(80)): return len_m
	if not hits.has("bloqueo"):
		event("bloqueo")
		hits.bloqueo=true
	flash(a+d*hit)
	return hit

func impact(who,h,d:Vector3)->bool:
	if not loaded or ended or who!=boss or h==null: return false
	var side:=xz(d).normalized().dot(face)
	if action=="escudo" and age>=0.7:
		if side<0.18:
			event("bloqueo_golpe")
			return true
		event("espalda",{"glifos":h.glifos})
		reward("¡Por detrás!",2.0)
	event("impacto",{"elemento":h.elemento,"glifos":h.glifos,"direccion":coords(d)})
	return false

func trace(a:Vector3,b:Vector3,beam:bool):
	if level==0 or ended or not started: return
	for i in f.rastro.size():
		var tr=f.rastro[i]
		if tr.fuego<0 and segment(tr.p,a,b)<0.38*u:
			f.prender(i)
			if action=="circulo" and not hits.has("anillo") and absf(dist(tr.p,target)-2.15*u)<0.6*u:
				hits.anillo=age
				event("anillo_prendido")
	if action=="aliento" and age>=1.2:
		var length_m:float=extra.largo
		if beam and segment(origin,a,b)<0.58*u and dist(a,origin)>0.1:
			var mouth:=muzzle()
			flare(mouth)
			sparks(mouth,21,true,face*1.25)
			reward("¡Combustión!",1.6)
			return
		if beam and length_m>0.0 and segment(origin+face*length_m,a,b)<0.8*u:
			hits.pasillo=age+0.65
	for ob in bodies:
		if ob.kind=="niebla" and not ob.appear: continue
		if not ob.active or segment(ob.p,a,b)>ob.r: continue
		if ob.kind=="sombra":
			for i in 12:
				var p:Vector3=ob.p.lerp(boss.position,i/12.0)
				sparks(p,2,false,(boss.position-p)*1.9)
			reward("¡Sombra rota!",1.7)
			return
		if ob.kind=="vinculo":
			for other in bodies:
				if other.link==ob.link:
					other.active=false
					other.n.visible=false
					if wisps.size()<110: sparks(other.p,1)
			flash(ob.p)
			event("vinculo_cortado")
			if bodies.all(func(v):return not v.active):
				reward("¡Sin vínculos!",1.6)
				return
		else:
			remove_body(ob)

func free_at(p:Vector3)->bool:
	var c=Terreno3D.celda_de(p)
	return Terreno3D.en_mapa(c) and not Lanzador3D.celda_solida(c,0)

func can_do(name_:String)->bool:
	return elapsed>=float(cd.get(name_,0)) and previous!=name_

func control(dt:float,speed:float)->bool:
	if not loaded or not started or ended or level==0 or mid.muerto or not is_instance_valid(boss) or boss.muerto: return false
	if action!="":
		run(dt,speed)
		return true
	if gl.modo!="" or cv.fase!=0 or f._t_cadena>0 or g._t_entrada>0: return false
	if forced!="" and wait_key>0.0: return false
	if forced!="":
		var chosen:=forced
		forced=""
		if chosen=="aullido":
			f._aullar(boss,cv)
			return true
		if chosen=="vinculos" and f._braseros(true).size()<2:
			msg("Enciende dos braseros y repite la prueba")
			return false
		begin(chosen)
		return true
	if level==3 and boss.health<=16 and not ring_done:
		begin("circulo")
		return true
	if level>=2 and phase>=2 and gl._vida_ref-boss.health>=24 and cv.expuesto() and elapsed>=float(cd.get("escudo",0)):
		begin("retirada")
		return true
	if elapsed<next or cv.expuesto(): return false
	if elapsed>next+3.0: previous=""
	var fires:Dictionary=gl._fuego_peligroso(boss)
	if not fires.is_empty():
		var has_wall:bool=boss._celdas_entre(boss.position,mid.position,fires)
		if has_wall and int(extra.get("muros",0))>=2 and can_do("salto"):
			begin("salto")
			return true
		var ways:=0
		for i in 8:
			var p:Vector3=boss.position+Vector3.RIGHT.rotated(Vector3.UP,i*TAU/8)*u
			if free_at(p) and not fires.has(Terreno3D.celda_de(p)): ways+=1
		if (ways<=2 or (has_wall and fire_count>=2)) and can_do("cerco"):
			begin("cerco")
			return true
	if level<2 or phase<2: return false
	if gl._t_ladron<=0.3 and gl.carreras>=2 and f._braseros(true).size()>0 and not (level==3 and phase==3): return false
	var options:Array=[]
	if level==3 and phase==3:
		if f._braseros(true).size()>=2: options.append("vinculos")
		options.append_array(["sombra","cargas"])
	elif boss.health<=80:
		options.append("manada")
	if dist(mid.position,boss.position)>1.65*u: options.append("aliento")
	for op in options:
		if can_do(op):
			begin(op)
			return true
	if elapsed>next+3: previous=""
	return false

func preparar_accion():
	cv._volver_a_orbitar()

func cargar_tras_accion():
	cv._empezar_embestida()

func centro_anillo():
	return Terreno3D.centro_de(Vector2i(6,5),origin.y)

func begin(op:String):
	clear_fx()
	action=op
	age=0.0
	origin=boss.position
	target=mid.position
	target.y=origin.y
	face=xz(target-origin).normalized()
	if face.length()<0.1: face=Vector3.RIGHT
	gl._entrar("lab")
	preparar_accion()
	extra.limite=elapsed+8.0
	event("inicia_"+op)
	match op:
		"retirada":
			var c:=Vector2i(2 if boss.position.x<Terreno3D.centro_de(Vector2i(6,5),0).x else 10,6)
			target=Terreno3D.centro_de(c,origin.y)
			gl._vida_ref=boss.health
			msg("El Canouro busca refugio")
		"escudo":
			if gl!=self: gl._vida_ref=boss.health
			shield()
			pose("Guardia",4.7)
			msg("Escudo de niebla")
		"cerco":
			fire_count=0
			msg("¡Acorralado!")
			pose("Impulso",0.78)
		"salto":
			extra.muros=0
			target=origin+face*minf(3.0*u,dist(origin,target))
			plane(visuals,target+Vector3.UP*0.063,1.35*u,1.35*u,5)
			msg("Se agazapa…")
			pose("Impulso",0.78)
		"aliento":
			extra.largo=0.0
			pose("Exhalar",4.2)
			msg("Inhala…")
			for i in 18:
				var p:=origin+face*(i+1)*u/3.0
				if not free_at(p): break
				for j in range(-4,5):
					var loc:Vector3=p+face.cross(Vector3.UP)*j*(0.09+i*0.024)*u
					if not free_at(loc): continue
					var n=plane(visuals,loc,1.03*u,0.94*u,0)
					n.rotation.y=i*0.47+j*0.83
					n.visible=false
					var b=body("niebla",loc,0.31*u,n)
					b.length_=(i+1)*u/3.0
					b.appear=false
		"manada","cargas":
			pose("Desdoblar",2.85)
			for i in 2:
				var p:Vector3=target-face.rotated(Vector3.UP,(-1 if i==0 else 1)*0.82)*minf(3.0*u,dist(origin,target))
				if not free_at(p): p=origin.lerp(target,0.3+i*0.23)
				var n=ghost(p)
				var b=body("copia",p,0.54*u,n)
				b.start=p
				b.delay=1.15+i*0.76
				b.dir=xz(target-p).normalized()
			msg("La manada")
		"sombra":
			pose("Sombra",3.0)
			var back:Vector3=origin-face*1.35*u
			if not free_at(back): back=origin-face*0.8*u
			var n=ghost(back)
			n.scale.y*=0.045
			n.position.y+=0.06
			body("sombra",back,0.61*u,n)
			spiral(back)
			msg("La sombra se separa")
		"vinculos":
			pose("Vinculos",4.0)
			var lamps:Array=f._braseros(true)
			lamps.sort_custom(func(a,b):return dist(a.position,origin)<dist(b.position,origin))
			for lamp in lamps.slice(0,3):
				var cable=Node3D.new()
				visuals.add_child(cable)
				strand(origin+Vector3.UP*0.55,lamp.position+Vector3.UP*0.48,cable)
				var count:=maxi(4,ceili(dist(origin,lamp.position)/(0.20*u)))
				for j in range(1,count+1):
					var p:Vector3=origin.lerp(lamp.position,float(j)/count)
					p.y=origin.y+0.48+0.13*sin(j*0.6)
					var b=body("vinculo",p,0.24*u,cable)
					b.link=lamp
			msg("Absorbe la luz")
		"circulo":
			ring_done=true
			target=centro_anillo()
			extra.radial=xz(origin-target).normalized()
			if extra.radial.length()<0.1: extra.radial=Vector3.RIGHT
			extra.angle=0.0
			extra.last_ring=Vector3.INF
			msg("La última llama")
			f._ultimo_tramo=Vector3.INF

func ghost(p:Vector3):
	var n=ghost_mesh.instantiate()
	visuals.add_child(n)
	n.scale=boss.pj.scale
	var low:=INF
	var high:=-INF
	for mesh in n.find_children("*","MeshInstance3D",true,false):
		mesh.material_override=palette[4 if action=="sombra" else 8]
		mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var box:AABB=mesh.global_transform*mesh.get_aabb()
		low=minf(low,box.position.y)
		high=maxf(high,box.end.y)
	if high>low:
		n.scale*=1.05/(high-low)
	n.position=p
	if dist(p,target)>0.01: n.look_at(target,Vector3.UP,true)
	for ap in n.find_children("*","AnimationPlayer",true,false):
		var clip="Idle_2_HeadLow" if action=="sombra" else "Gallop"
		if ap.has_animation(clip):
			var lib=ap.get_animation_library("")
			if not lib.has_animation("EcoLab"):
				var echo_clip=ap.get_animation(clip).duplicate()
				echo_clip.loop_mode=Animation.LOOP_LINEAR
				lib.add_animation("EcoLab",echo_clip)
			ap.play("EcoLab")
			ap.speed_scale=0.0 if action!="sombra" else 0.6
	return n

func spiral(p):
	for j in 36:
		var q:Vector3=p+Vector3.UP*0.115+Vector3.RIGHT.rotated(Vector3.UP,j*0.275)*u*(0.04+j*0.008)
		dot(q,0.043*u,light_mat)

func reward(label:String,duration:float):
	event("interrumpe_"+action)
	msg(label)
	flash(boss.position)
	stop("interrumpido")
	pose("Rotura",0.82)
	cv.disipar()
	cv._t_niebla=2.5
	boss.stun_timer=maxf(boss.stun_timer,duration)

func stop(why:String):
	if action=="": return
	event("fin_"+action,{"motivo":why})
	cd[action]=elapsed+float({"escudo":18,"aliento":16,"salto":12,"cerco":9,"manada":14,"sombra":13,"vinculos":16,"cargas":14}.get(action,10))
	if action=="aliento": dissolve_breath(bodies,false)
	previous=action
	next=elapsed+4.0
	action=""
	clear_fx()
	if is_instance_valid(boss):
		if pose_ready and why!="aullido":
			boss._t_anim=0.0
			boss.pj.animacion_actual=""
		boss._salto_y=0.0
		gl._soltar(boss,cv)

func mover_salto(t,dt):
	boss._mover_paso(xz(origin.lerp(target,t)-boss.position).limit_length(dt*6*u))

func animar_salto():
	if pose_ready: g._clip("Gallop_Jump",0.61,1.48)
	else: g._clip("Gallop_Jump",0.55)

func run(dt:float,speed:float):
	age+=dt
	gl._parado(boss,boss.position+face)
	match action:
		"retirada":
			cv._t_niebla=maxf(1,cv._t_niebla)
			if dist(target,boss.position)<0.38*u or age>=2.2:
				begin("escudo")
			else:
				gl._ir(boss,cv,target,3.3*speed,dt)
		"escudo":
			if cv.expuesto(): cv._t_niebla=maxf(cv._t_niebla,0.5)
			boss.mirada=face
			visuals.position=boss.position-origin
			visuals.scale.y=clampf(age/0.7,0.05,1)
			visuals.position.y+=origin.y*(1.0-visuals.scale.y)
			if age>4.7:
				if not g.hay_luz_en(boss.position): cv._t_niebla=0.0
				stop("recuperacion")
		"cerco":
			if age>0.85:
				stop("rompe_cerco")
				cargar_tras_accion()
		"salto":
			if age>=0.8:
				if not hits.has("salta"):
					animar_salto()
					hits.salta=true
				var t:=clampf((age-0.8)/0.62,0.0,1.0)
				boss._salto_y=sin(t*PI)*1.25
				mover_salto(t,dt)
				if t>=1:
					ripples(boss.position,0.83*u,0.36)
					sparks(boss.position,10)
					if gl._fuego_peligroso(boss).has(Terreno3D.celda_de(boss.position)):
						reward("¡Aterriza en el fuego!",1.6)
					else:
						if dist(mid.position,boss.position)<0.75*u: mid.recibir_dano(9,origin)
						stop("aterrizaje")
						boss.stun_timer=0.65
		"aliento":
			extra.largo=clampf((age-1.2)*2.8,0.0,6.0)*u
			for b in bodies:
				if not b.active or b.length_>extra.largo: continue
				b.appear=true
				b.n.visible=true
				if dist(b.p,mid.position)<0.37*u and age>=float(hits.get("daño",0)) and age>float(hits.get("pasillo",0)):
					mid.recibir_dano(6,origin)
					hits["daño"]=age+0.85
			if age>4.2:
				stop("fin_aliento")
				boss.stun_timer=1.5
		"manada","cargas":
			for b in bodies:
				if not b.active: continue
				if age>=b.delay and not b.has("corre"):
					b.corre=true
					for ap in b.n.find_children("*","AnimationPlayer",true,false): ap.speed_scale=1.15
				var progress:=clampf((age-b.delay)/0.8,0,1)
				b.p=b.start.lerp(target+b.dir*0.55*u,progress)
				b.n.position=b.p
				if action=="cargas" and dist(b.p,mid.position)<0.48*u:
					mid.recibir_dano(5,b.start)
					remove_body(b)
				elif progress>=1: b.n.visible=false
			if age>=2.85:
				stop("carga_real")
				cargar_tras_accion()
		"sombra":
			if age>3.0:
				stop("carga")
				cargar_tras_accion()
		"vinculos":
			if age>=4.0:
				var lamps:=[]
				for b in bodies:
					if b.active and not lamps.has(b.link) and is_instance_valid(b.link):
						lamps.append(b.link)
						b.link.apagar_llama()
				if lamps.size()>0: cv._t_niebla=0.0
				event("absorbidos",{"n":lamps.size()})
				stop("absorcion")
		"circulo":
			var pos:Vector3=target+extra.radial.rotated(Vector3.UP,extra.angle)*u*2.15
			if dist(pos,boss.position)<0.34*u: extra.angle+=dt*1.58
			gl._ir(boss,cv,pos,5.4*u*speed,dt)
			if extra.last_ring==Vector3.INF or dist(extra.last_ring,boss.position)>0.45*u:
				f.poner_tramo(boss.position)
				extra.last_ring=boss.position
			if not hits.has("anillo"):
				for tr in f.rastro:
					if tr.fuego>0 and absf(dist(tr.p,target)-2.15*u)<0.6*u:
						hits.anillo=age
						event("anillo_prendido")
						break
			if hits.has("anillo"):
				if not hits.has("punto"):
					hits.punto=extra.radial
					for tr in f.rastro:
						if tr.fuego>0 and absf(dist(tr.p,target)-2.15*u)<0.6*u:
							hits.punto=xz(tr.p-target).normalized()
							break
				var wave:=clampf((age-float(hits.anillo))/0.78,0,1)
				for i in f.rastro.size():
					var arm:=xz(f.rastro[i].p-target)
					if absf(arm.length()-2.15*u)<0.6*u and arm.angle_to(hits.punto)<=PI*wave:
						f.prender(i)
				if wave>=1.0: reward("¡La última llama!",2.3)
			elif age>=7.0 or extra.angle>TAU+0.3:
				stop("vuelta")

func dawn():
	sunlight()
	if is_instance_valid(lamp_fx): lamp_fx.queue_free()
	var sun:=DirectionalLight3D.new()
	fx.add_child(sun)
	sun.rotation_degrees=Vector3(-56,-38,0)
	sun.light_color=Color(1,0.73,0.43)
	sun.light_energy=0.0
	var tween=create_tween()
	tween.tween_property(sun,"light_energy",1.65,2.4)
	var book=GrimorioArticulado3D.new()
	fx.add_child(book)
	book.preparar(Equipo3D.nivel_grimorio)
	book.position=last_pos+Vector3.UP*0.23
	book.scale=Vector3.ONE*0.55/GrimorioArticulado3D.ANCHO_ABIERTO
	book.rotation_degrees.y=35
	book.visible=false
	var reveal=create_tween()
	reveal.tween_interval(1.82)
	reveal.tween_callback(func():
		book.visible=true
		loot=book
		spiral_loot(last_pos))

func spiral_loot(p):
	var n=plane(fx,p+Vector3.UP*0.075,u,u,5)
	n.name="MarcaLibro"

func _process(_dt):
	art_update(_dt)
	for code in [KEY_F2,KEY_F3,KEY_F4,KEY_F5,KEY_F6,KEY_F7,KEY_F8,KEY_F9,KEY_F10]:
		var down=Input.is_key_pressed(code) or Input.is_physical_key_pressed(code)
		if down and not held.get(code,false):
			key(code)
		held[code]=down
	wait_key=maxf(0.0,wait_key-_dt)
	if ended and is_instance_valid(loot) and is_instance_valid(mid) and not collected:
		if dist(loot.position,mid.position)<1.15*u:
			hud.text="Amanecer    ·    E recoger el grimorio    ·    F9 repetir"
			if Input.is_key_pressed(KEY_E):
				collected=true
				loot.queue_free()
				fx.get_node("MarcaLibro").queue_free()
				hud.text="Grimorio recuperado    ·    F9 repetir    ·    F5–F8 cambiar"

# Shared, seamless noise and analytic profiles. World space continuity across the hit cells.
const MIST_SHADER="""
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
uniform sampler2D drift : repeat_enable,filter_linear;
uniform int effect=0;
uniform float gain=1.0;
varying vec3 wp;
void vertex(){
	wp=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;
	if(effect==1){
		VERTEX.y+=0.12*UV.y*(sin(TIME*4.0+UV.x*23.0)+0.4*sin(TIME*7.0-UV.x*41.0));
	}
}
void fragment(){
	vec2 p=UV*2.0-1.0;
	float t=TIME;
	vec2 q=(wp.xz+wp.y*vec2(0.35,0.82))*0.31;
	float a=texture(drift,q+vec2(-t*0.069,t*0.042)).r;
	float b=texture(drift,q*1.94+vec2(t*0.055,-t*0.125)+a*0.23).r;
	float n=a*0.61+b*0.39;
	float rad=length(p);
	float mask=1.0-smoothstep(0.24,1.0,rad+0.48*(n-0.5));
	vec3 dark=mix(vec3(0.0015,0.001,0.006),vec3(0.086,0.060,0.15),smoothstep(0.35,0.86,n));
	vec3 col=dark;
	float alpha=mask*smoothstep(0.07,0.55,n);
	if(effect==1){
		float h=UV.y;
		float w=0.52+0.50*n-0.16*p.x*p.x;
		float fringe=smoothstep(w-0.22,w,h);
		col=dark+vec3(0.19,0.15,0.32)*fringe;
		alpha=(1.0-smoothstep(w-0.14,w+0.08,h))*(1.0-smoothstep(0.78,1.0,abs(p.x)))*smoothstep(0.0,0.10,h);
		alpha*=mix(0.84,0.42,smoothstep(0.18,0.72,h))*(0.76+0.24*n);
	}else if(effect==2){
		float flame=mask*(0.45+1.25*b);
		col=mix(vec3(1.7,0.115,0.006),vec3(3.6,1.75,0.24),smoothstep(0.64,1.35,flame));
		alpha=smoothstep(0.08,0.91,flame);
	}else if(effect==3){
		float wave=abs(p.y+0.24*sin(UV.x*13.0-t*4.0)+0.30*(n-0.5));
		float stream=pow(0.5+0.5*sin(UV.x*14.0+t*6.0),5.0);
		col=dark+vec3(0.42,0.23,0.68)*stream*(1.0-smoothstep(0.01,0.22,wave));
		alpha=1.0-smoothstep(0.095,0.47+0.44*b,wave);
	}else if(effect==4){
		float edge=pow(1.0-abs(dot(normalize(NORMAL),normalize(VIEW))),3.5);
		col=dark+edge*vec3(0.19,0.14,0.34);
		alpha=0.52+0.4*n;
	}else if(effect==8){
		// El contorno separa las copias de la roca sin teñir el modelo original.
		float rim=pow(clamp(1.0-abs(dot(normalize(NORMAL),normalize(VIEW))),0.0,1.0),1.65);
		float pulse=0.5+0.5*sin(t*4.2-wp.y*5.0+2.0*a);
		col=mix(vec3(0.068,0.043,0.155),vec3(0.26,0.19,0.46),n);
		col+=vec3(0.61,0.53,0.98)*rim*(0.78+0.22*pulse);
		alpha=0.72+0.21*rim;
	}else if(effect==5){
		float ring=abs(rad-0.81);
		float theta=atan(p.y,p.x);
		float stroke=abs(rad-0.61)*1.3;
		col=vec3(2.4,0.56,0.078);
		alpha=0.95*(1.0-smoothstep(0.008,0.045,ring))+0.55*(1.0-smoothstep(0.01,0.06,stroke))*smoothstep(-0.2,0.3,sin(theta*3.0+t*4.0))+0.13*mask;
	}else if(effect==6){
		col=vec3(1.9,1.16,0.49);
		alpha=(1.0-smoothstep(0.1,1.0,abs(p.x)))*smoothstep(0.0,0.15,UV.y)*(1.0-smoothstep(0.7,1.0,UV.y))*(0.095+0.18*n);
	}else if(effect==7){
		float h=1.0-UV.y;
		float width=(1.0-h)*0.63+0.19*b;
		float plume=1.0-smoothstep(width*0.34,width+0.08,abs(p.x+0.72*(n-0.5)));
		col=mix(vec3(3.1,1.28,0.1),vec3(1.45,0.064,0.002),min(1.0,h*1.4));
		alpha=plume*(1.0-smoothstep(0.15+0.43*n,0.35+0.65*n,h))*smoothstep(0.0,0.1,h);
	}
	ALBEDO=col;
	ALPHA=clamp(alpha*gain,0.0,1.0);
}
"""
var palette: Array[ShaderMaterial]=[]
var pose_ready:=false
var rig_node:Skeleton3D
var muzzle_idx:=-1
var mist_clock:=0.0
var ember_clock:=0.0
var step_pos:=Vector3.INF
var left_step:=false
var wisps := []
var ember_geo:BoxMesh
var ghost_mesh
var lamp_fx

func prepare_art():
	if level==0: return
	var noise:=FastNoiseLite.new()
	noise.frequency=0.022
	noise.fractal_octaves=4
	noise.seed=807
	var tex:=NoiseTexture2D.new()
	tex.width=256
	tex.height=256
	tex.seamless=true
	tex.noise=noise
	var sh:=Shader.new()
	sh.code=MIST_SHADER
	for i in 9:
		var sm:=ShaderMaterial.new()
		sm.shader=sh
		sm.set_shader_parameter("effect",i)
		sm.set_shader_parameter("drift",tex)
		palette.append(sm)
	ember_geo=BoxMesh.new()
	ember_geo.size=Vector3(0.021,0.068,0.021)

func prepare_rig():
	if level==0: return
	var pj=boss.pj
	var skeletons=pj.find_children("*","Skeleton3D",true,false)
	if not skeletons.is_empty():
		rig_node=skeletons[0]
		muzzle_idx=rig_node.find_bone("Head")
	var ap=pj.get("_ap")
	if ap is AnimationPlayer:
		var baked=CanPoses.build(ap)
		pose_ready=ap.has_animation("CanVFX_Aullido")
		event("rig",{"clips":baked,"huesos":rig_node.get_bone_count() if rig_node else 0})
		print("CANOURO VFX ",baked," clips | ",muzzle_idx," head")
	if not pose_ready: push_warning("Canouro: rig sin la biblioteca Wolf, se usan los clips disponibles.")
	if level>=2: ghost_mesh=load("res://arte/modelos/canouro_jefe.glb")

func pose(key_:String,duration:float,loop:=false):
	if not pose_ready or not is_instance_valid(boss): return
	var clip:="CanVFX_"+key_
	if g._clip(clip,duration,1.0,loop):
		g._como_idle()
		event("animacion",{"clip":key_})

func muzzle()->Vector3:
	if is_instance_valid(rig_node) and muzzle_idx>=0:
		return rig_node.global_transform*(rig_node.get_bone_global_pose(muzzle_idx)*Vector3(0,0.155,0))
	return boss.position+face*0.74+Vector3.UP*0.62

func plane(host,pos:Vector3,w:float,h:float,style:int,flat:=true):
	var q:=QuadMesh.new()
	q.size=Vector2(w,h)
	var node:=MeshInstance3D.new()
	node.mesh=q
	node.material_override=palette[style]
	node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	host.add_child(node)
	node.position=pos
	if flat: node.rotation.x=-PI/2
	return node

func ribbon(host,points:Array,across:Vector3,style:int):
	var mesh:=ImmediateMesh.new()
	var n:=MeshInstance3D.new()
	n.mesh=mesh
	n.material_override=palette[style]
	n.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	host.add_child(n)
	mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for i in points.size():
		var v:=float(i)/(points.size()-1)
		for j in 2:
			mesh.surface_set_uv(Vector2(v,j))
			mesh.surface_add_vertex(points[i]+across*(j-0.5))
	mesh.surface_end()
	return n

func shield():
	for band in 2:
		var points:=[]
		for i in 49:
			var a:=deg_to_rad(-83+166*i/48.0)
			var radius:float=u*(0.92+0.09*band)
			points.append(origin+face.rotated(Vector3.UP,a)*radius+Vector3.UP*(0.72-0.18*band))
		var wall=ribbon(visuals,points,Vector3.UP*(1.66-0.42*band),1)
		var veil:ShaderMaterial=palette[1].duplicate()
		veil.set_shader_parameter("gain",1.0 if band==0 else 0.53)
		wall.material_override=veil
		var base_mist:ShaderMaterial=palette[0].duplicate()
		base_mist.set_shader_parameter("gain",0.67 if band==0 else 0.38)
		for i in range(0,49,6):
			plane(visuals,points[i]-Vector3.UP*(0.66-0.18*band),0.88*u,0.80*u,0).material_override=base_mist
	spiral(origin-face*0.64*u)

func strand(a:Vector3,b:Vector3,host,thickness:=0.64):
	var axis:Vector3=(b-a).normalized().cross(Vector3.UP)
	if axis.length_squared()<0.01: axis=Vector3.RIGHT
	var points:=[]
	for i in 33:
		var k:=i/32.0
		points.append(a.lerp(b,k)+(axis*0.10*sin(14*k)+Vector3.UP*0.19)*sin(PI*k))
	ribbon(host,points,axis*thickness,3)
	ribbon(host,points,Vector3.UP*thickness*0.78,3)

func sparks(p:Vector3,count:int,hot:=true,wind:=Vector3.ZERO):
	if level==0 or wisps.size()>175: return
	for i in count:
		var q:=MeshInstance3D.new()
		q.mesh=ember_geo
		q.material_override=amber_mat if hot else light_mat
		q.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		fx.add_child(q)
		q.position=p
		var a:=i*2.39996+elapsed*2.4
		var v:=Vector3(cos(a),0,sin(a))*(0.25+0.16*(i%6))+wind+Vector3.UP*(0.55+0.39*(i%5))
		wisps.append({"n":q,"v":v,"t":0.0,"life":0.32+0.076*(i%6)})

func ripples(p:Vector3,r:float,duration:float,cold:=false):
	var n=plane(fx,p+Vector3.UP*0.07,r*2.2,r*2.2,5)
	var m:ShaderMaterial=palette[5].duplicate()
	m.set_shader_parameter("gain",0.6 if cold else 1.0)
	n.material_override=m
	n.scale=Vector3.ONE*0.12
	var tw=create_tween().set_parallel()
	tw.tween_property(n,"scale",Vector3.ONE,duration).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(m,"shader_parameter/gain",0.0,duration)
	tw.chain().tween_callback(n.queue_free)

func flare(p:Vector3):
	sparks(p+Vector3.UP*0.20,9)
	var lamp:=OmniLight3D.new()
	lamp.light_color=Color(1.0,0.36,0.08)
	lamp.light_energy=2.1
	lamp.omni_range=1.8
	fx.add_child(lamp)
	lamp.position=p+Vector3.UP*0.48
	var tw=create_tween()
	tw.tween_property(lamp,"light_energy",0,0.32)
	tw.tween_callback(lamp.queue_free)

func style_tracks():
	for tr in f.rastro:
		if not tr.has("nodo") or not is_instance_valid(tr.nodo): continue
		var n=tr.nodo
		var burning:bool=tr.fuego>0
		if not tr.has("vfx"):
			n.material_override=palette[0]
			tr.vfx=true
			var w=plane(n,Vector3(0,0,0.018),1.6,1.14,0,false)
			w.rotation.z=tr.p.x+tr.p.z
		if burning and not tr.has("lit"):
			tr.lit=true
			n.material_override=palette[2]
			for child in n.get_children():
				if child is OmniLight3D: child.light_energy=0.72
				elif child is MeshInstance3D: child.visible=false
			for i in 2:
				var fire=plane(n,Vector3(0,0,0.30),1.3,0.84,7,false)
				fire.rotation=Vector3(PI*0.5,i*PI/2,0)
			sparks(tr.p,4)
		n.scale=Vector3.ONE*clampf(tr.t*2.6,0.01,1.0)

func visual_event(tag):
	if level==0 or not loaded or not is_instance_valid(boss): return
	match tag:
		"aullido":
			pose("Aullido",1.58)
			ripples(boss.position,3.8*u,1.25,true)
			sparks(muzzle(),18,false)
		"alcanzado","cruza_fuego":
			flare(boss.position)
			if tag=="alcanzado" and action=="": pose("Rotura",0.79)
		"rebote":
			pass

func art_update(dt:float):
	if level==0 or get_tree().paused: return
	for i in range(wisps.size()-1,-1,-1):
		var s=wisps[i]
		s.t+=dt
		if s.t>=s.life:
			s.n.queue_free()
			wisps.remove_at(i)
		else:
			s.v.y-=dt*2.7
			s.n.position+=s.v*dt
			s.n.scale=Vector3.ONE*(1.0-s.t/s.life)
			s.n.rotation.z=s.t*4.0
	if not loaded or ended or not is_instance_valid(boss): return
	mist_clock-=dt
	ember_clock-=dt
	if mist_clock<=0:
		mist_clock=0.05
		style_tracks()
	if action in ["manada","cargas"] or gl.modo in ["zigzag","ladron_ir"] or action=="circulo":
		if step_pos==Vector3.INF or dist(step_pos,boss.position)>0.42*u:
			step_pos=boss.position
			left_step=not left_step
			var heading:Vector3=boss.get("mirada") if boss.get("mirada") is Vector3 else face
			var spot:=step_pos+Vector3.UP*0.058+heading.cross(Vector3.UP)*(0.128 if left_step else -0.128)
			var mark=plane(fx,spot,0.32,0.42,0)
			mark.rotation.y=atan2(heading.x,heading.z)
			var fade=create_tween()
			fade.tween_interval(0.65)
			fade.tween_property(mark,"scale",Vector3.ONE*0.02,0.42)
			fade.tween_callback(mark.queue_free)
	if is_instance_valid(lamp_fx) and gl.modo!="ladron":
		lamp_fx.queue_free()
		lamp_fx=null
	if gl.modo=="ladron" and not is_instance_valid(lamp_fx) and is_instance_valid(gl._brasero):
		lamp_fx=Node3D.new()
		fx.add_child(lamp_fx)
		strand(boss.position+Vector3.UP*0.51,gl._brasero.position+Vector3.UP*0.49,lamp_fx)
	if ember_clock<=0:
		ember_clock=0.10
		if gl.modo=="ladron": sparks(muzzle(),3,true,-boss.mirada*0.6)
		if action=="aliento":
			var p:=muzzle()
			if age<1.2:
				sparks(p+face*0.45,3,false,-face*1.6-Vector3.UP*0.8)
			else:
				var n=plane(fx,p,0.86,0.76,0,false)
				n.rotation.y=atan2(face.x,face.z)
				var tw=create_tween().set_parallel()
				tw.tween_property(n,"position",origin+face*1.1*u+Vector3.UP*0.16,0.28)
				tw.tween_property(n,"scale",Vector3.ONE*0.01,0.3)
				tw.chain().tween_callback(n.queue_free)
		if action=="circulo" or action=="retirada":
			sparks(boss.position+Vector3.UP*0.1,2,false)
		if action in ["manada","cargas"]:
			for ob in bodies:
				if ob.active and ob.n.visible:
					var mist=plane(fx,ob.p+Vector3.UP*0.09,1.32,1.05,0)
					var tw=create_tween()
					tw.tween_property(mist,"scale",Vector3.ONE*0.01,0.5)
					tw.tween_callback(mist.queue_free)

func release_veil():
	if not is_instance_valid(boss) or not is_instance_valid(boss.pj): return
	var shade:ShaderMaterial=palette[4].duplicate()
	shade.set_shader_parameter("gain",0.9)
	for geom in boss.pj.find_children("*","MeshInstance3D",true,false):
		if geom.skin!=null: geom.material_override=shade
	var t=create_tween()
	t.tween_property(shade,"shader_parameter/gain",0.0,1.26).set_delay(0.13)
	for i in 12:
		var w=plane(fx,last_pos+Vector3.UP*(0.2+i*0.026),0.93,0.84,0,false)
		w.rotation.y=0.46*i
		var anim=create_tween().set_parallel()
		anim.tween_property(w,"position",w.position+Vector3(0.42+i*0.12,1.2+0.55*sin(i),cos(i)*0.63),1.2+i*0.067)
		anim.tween_property(w,"scale",Vector3.ONE*0.018,1.2+i*0.067)
		anim.chain().tween_callback(w.queue_free)

func sunlight():
	release_veil()
	for i in 5:
		var start:Vector3=last_pos+Vector3(0.48*(i-2),-0.16,0.22*sin(i))
		var end:Vector3=start+Vector3(3.7,6,-2.5)
		var beam=ribbon(fx,[start,end],Vector3(0.0,0,1.3+i*0.21),6)
		var material:ShaderMaterial=palette[6].duplicate()
		beam.material_override=material
		material.set_shader_parameter("gain",0.0)
		create_tween().tween_property(material,"shader_parameter/gain",0.58,2.7).set_delay(i*0.14)
	for i in 5:
		var at:Vector3=last_pos+Vector3.UP*0.4+Vector3.RIGHT.rotated(Vector3.UP,1.257*i)*0.35
		sparks(at,12,true,Vector3(0.48,1.1,0))

class CanPoses:
	extends RefCounted
	# Seconds, cumulative elevation in degrees, glance, swept ears, tail, scrape.
	const SCORE={
		"Aullido":[[0,0,0,0,0,0],[.23,-15,-4,14,-5,0],[.5,50,1,26,12,0],[.72,56,2,31,16,0],[1.08,51,0,26,9,0],[1.24,54,-3,23,11,0],[1.6,0,0,0,0,0]],
		"Exhalar":[[0,0,0,0,0,0],[.26,-9,3,7,-4,0],[.98,24,-2,18,14,0],[1.16,22,0,22,9,0],[1.33,-12,0,32,-14,0],[1.6,-7,0,24,-9,0],[3.86,-9,0,24,-10,0],[4.2,0,0,0,0,0]],
		"Guardia":[[0,0,0,0,0,0],[.22,-16,10,19,4,0],[.66,-10,0,28,-17,0],[1.3,-13,-5,22,-11,0],[2.25,-11,6,25,-14,0],[3.4,-12,0,24,-13,0],[4.48,-9,-5,22,-9,0],[4.7,0,0,0,0,0]],
		"Impulso":[[0,0,0,0,0,0],[.25,8,2,8,4,0],[.64,-14,0,26,12,0],[.8,2,0,12,0,0]],
		"Robo":[[0,0,0,0,0,0],[.16,-5,3,14,6,1],[.32,-8,0,7,9,-.35],[.48,0,0,0,0,0]],
		"Desdoblar":[[0,0,0,0,0,0],[.32,-12,-23,14,8,0],[.67,9,19,28,-8,0],[.95,6,-6,8,2,0],[1.2,-8,0,22,11,0],[2.6,-11,0,18,12,0],[2.85,0,0,0,0,0]],
		"Vinculos":[[0,0,0,0,0,0],[.32,-14,6,19,-7,0],[.74,33,1,24,12,0],[1.4,26,-5,16,9,0],[3.55,36,3,21,18,0],[3.8,44,0,22,21,0],[4,0,0,0,0,0]],
		"Sombra":[[0,0,0,0,0,0],[.42,5,32,12,-7,0],[.74,-11,12,22,7,0],[1.2,-15,0,15,12,0],[2.76,-9,-2,24,10,0],[3,0,0,0,0,0]],
		"Rotura":[[0,0,0,0,0,0],[.12,23,-25,30,19,0],[.34,-15,11,24,-18,0],[.57,-13,3,12,-6,0],[.84,0,0,0,0,0]]
	}

	static func values(keys:Array,t:float)->Array:
		var i:=1
		while i<keys.size()-1 and t>keys[i][0]: i+=1
		var w:=smoothstep(keys[i-1][0],keys[i][0],t)
		var v:=[]
		for j in range(1,6): v.append(lerpf(keys[i-1][j],keys[i][j],w))
		return v

	static func build(ap:AnimationPlayer)->int:
		if not ap.has_animation("Idle") or not ap.has_animation_library(""): return 0
		var lib:=ap.get_animation_library("")
		var count:=0
		for title in SCORE:
			var name_:String="CanVFX_"+title
			if lib.has_animation(name_): continue
			var src:=ap.get_animation("Eating" if title=="Robo" and ap.has_animation("Eating") else "Idle")
			var out:=Animation.new()
			var keys:Array=SCORE[title]
			out.length=keys.back()[0]
			var frames:=ceili(out.length*24)
			var channels:=[]
			for i in src.get_track_count():
				var kind:=src.track_get_type(i)
				if kind not in [Animation.TYPE_ROTATION_3D,Animation.TYPE_POSITION_3D,Animation.TYPE_SCALE_3D]: continue
				var path:=src.track_get_path(i)
				var track:=out.add_track(kind)
				out.track_set_path(track,path)
				channels.append([i,track,kind,String(path.get_concatenated_subnames())])
			for k in frames+1:
				var t:=out.length*k/frames
				var v:=values(keys,t)
				var roll:float=sin(t*12)*v[2]*0.09
				var time:=minf(src.length,t*0.52)
				if title=="Robo": time=src.length*0.48
				for c in channels:
					var bone:String=c[3]
					if c[2]==Animation.TYPE_POSITION_3D:
						out.position_track_insert_key(c[1],t,src.position_track_interpolate(c[0],time))
					elif c[2]==Animation.TYPE_SCALE_3D:
						out.scale_track_insert_key(c[1],t,src.scale_track_interpolate(c[0],time))
					else:
						var q:=src.rotation_track_interpolate(c[0],time)
						var pitch:=0.0
						var yaw:=0.0
						var tilt:=0.0
						if bone.begins_with("Neck") or bone=="Head":
							var portion:=0.31 if bone=="Head" else 0.23
							pitch=v[0]*portion
							yaw=v[1]*portion
							tilt=roll*portion
						elif bone.begins_with("Ear"):
							pitch=-v[2]*0.24
							tilt=v[2]*(0.1 if bone.ends_with("L") else -0.1)
						elif bone.begins_with("Tail"):
							var ix:=int(bone.substr(4))
							pitch=v[3]*0.21
							yaw=sin(t*5-ix*0.55)*minf(4.0,absf(v[3])*0.35)
						elif bone=="FrontUpperLeg.L": pitch=-26*v[4]
						elif bone=="FrontLowerLeg.L": pitch=-34*v[4]
						elif bone=="FrontUpperLeg.R": pitch=4*v[4]
						q=q*Quaternion(Vector3.RIGHT,deg_to_rad(pitch))*Quaternion(Vector3.BACK,deg_to_rad(yaw))*Quaternion(Vector3.UP,deg_to_rad(tilt))
						out.rotation_track_insert_key(c[1],t,q.normalized())
			if title=="Robo": out.loop_mode=Animation.LOOP_LINEAR
			if lib.add_animation(name_,out)==OK: count+=1
		return count
