extends AnimationPlayer
## Las animaciones y los dientes comparten el esqueleto del jefe.
const CUERPO = preload("res://presentacion/canouro_mandibula.res")
const LIB = preload("res://presentacion/canouro_acciones.res")
var actual := -1
var usados := {}
var nombres := {}
var restante := 0.0
var previo := ""
var espera_herida:=0.
var vida := 0.0
var garra := 0
var arbol: AnimationTree

func montar(c: Combate3D) -> void:
	var sk := c.pj._esqueleto()
	var mandibula := sk.add_bone("Jaw")
	sk.set_bone_parent(mandibula,sk.find_bone("Head"))
	sk.set_bone_rest(mandibula,CUERPO.get_meta("articulacion"))
	sk.reset_bone_pose(mandibula)
	for pieza in c._niebla.cuerpo:
		if pieza.material_overlay==null: continue
		var base: Material = pieza.get_active_material(0)
		pieza.mesh=CUERPO
		pieza.skin=CUERPO.get_meta("enlace")
		pieza.set_surface_override_material(0,base)
		var boca:=MeshInstance3D.new()
		boca.name="Denticion"
		boca.mesh=CUERPO.get_meta("denticion")
		boca.skin=CUERPO.get_meta("dental")
		pieza.add_child(boca)
		boca.skeleton=boca.get_path_to(sk)
		break
	sk.add_child(self)
	root_node = NodePath("..")
	callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	add_animation_library("",LIB)
	for clip in LIB.get_animation_list():
		nombres[int(clip.substr(1,2))] = clip
	arbol = c.pj.arbol()
	arbol.active = false
	c.pj._ap.stop()
	if c._marcha!=null:
		c._marcha.active = false
	vida = c.health

func tocar(id: int, dur := 0., fundido := 0.105, reinicio := false) -> void:
	if id==actual and not reinicio:
		return
	var clip: StringName = nombres[id]
	var largo := get_animation(clip).length
	var velocidad := largo/dur if dur>0.0 else 1.0
	if actual==id:
		stop(true)
	play(clip,fundido,velocidad)
	actual = id
	usados[id] = int(usados.get(id,0))+1

func gesto(id: int, dur: float) -> void:
	restante=dur
	tocar(id,dur,0.055,true)

func mover(dt: float) -> void:
	if arbol.active:
		arbol.active=false
	advance(dt)

func combatir(g, estado: String, destino: String, dt: float) -> void:
	var c: Combate3D = g.jefe
	var nuevo := estado!=previo
	previo=estado
	restante=maxf(0.,restante-dt)
	var tiempo: float=g.t
	var dur: float=g.duracion
	espera_herida=maxf(0.,espera_herida-dt)
	if c.health<vida and espera_herida<=0. and restante<=0. and (estado!="CAIDO" or dur-tiempo>=1.17) and estado in ["INICIO","CAIDO","CEGADO"] and c._cv2.expuesto():
		gesto(8,0.40)
		espera_herida=.95
	vida=c.health
	if nuevo and estado not in ["INICIO","FRENA"]:
		restante=0.
	if restante>0. and estado in ["INICIO","FRENA","CAIDO","CEGADO","BARRIDO","ROTURA"]:
		mover(dt)
		return
	match estado:
		"INICIO":
			if c._cv2.expuesto():
				tocar(7)
			elif g._impulso>0.:
				tocar(14,0.46)
			else:
				tocar(2 if c.moviendo>0 else 1)
		"RETIRADA","FURIA": tocar(12,dur)
		"RESUELLO": tocar(7)
		"SALTO": tocar(16 if destino=="CAIDO" else (14 if destino=="GARRA" else 9),dur,0.065)
		"PATRULLA": tocar(10)
		"AMAGO": tocar(11,dur)
		"RUGIDO": tocar(12,dur)
		"FIJA": tocar(13,dur)
		"CEGADO": tocar(6 if dur-tiempo<0.6 else 7)
		"GARRA": tocar(15,dur,0.035)
		"CAIDO": tocar(17 if dur-tiempo<1.17 else 7)
		"BARRIDO","ROTURA": tocar(21)
		"DISTANCIA": tocar(10)
		"APUNTA": tocar(23 if g._segunda else 19,dur)
		"FIJA_CARGA": tocar(20,dur)
		"CORRE": tocar(21,0.50,0.045)
		"FRENA": tocar(7 if g._garra_final else 22,dur)
		"DERRAPE": tocar(25,dur,0.035)
		"ATURDIDO":
			if g._quemado_por_muro:
				if tiempo>1.76667: tocar(26,0.,0.035)
				else: tocar(27,1.76667,0.045)
			else:
				tocar(24 if dur-tiempo<0.69 else 7)
		"TAMBALEO": tocar(28,dur)
	mover(dt)
