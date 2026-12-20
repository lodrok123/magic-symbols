extends AnimationPlayer
## Reproduce las acciones locales de Blender en el esqueleto original, sin segunda malla.
const LIB = preload("res://presentacion/canouro_acciones.res")
var actual := -1
var usados := {}
var nombres := {}
var restante := 0.0
var previo := ""
var vida := 0.0
var garra := 0
var arbol: AnimationTree

func montar(c: Combate3D) -> void:
	var sk := c.pj._esqueleto()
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
	if c.health<vida and estado in ["INICIO","CAIDO","CEGADO"] and c._cv2.expuesto():
		gesto(8,0.40)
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
		"RETIRADA": tocar(12,dur)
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
		"FRENA": tocar(22,dur)
		"DERRAPE": tocar(25,dur,0.035)
		"ATURDIDO":
			if g._derribado:
				if tiempo>1.76667: tocar(26,0.,0.035)
				else: tocar(27,1.76667,0.045)
			else:
				tocar(24 if dur-tiempo<0.69 else 7)
		"TAMBALEO": tocar(28,dur)
	mover(dt)

