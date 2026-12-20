extends RefCounted
## Efectos de la puerta negra. Fuentes Kenney RPG Audio (metalClick, metalLatch)
## e Impact Sounds (heavy 001, medium 002, light 000), CC0, junto con
## rev_mecanismo_asienta, hielo_quiebra y arrastre_piedra_loop del proyecto.
const EFECTOS = [
	preload("res://audio/gondemunde_diente.res"),
	preload("res://audio/gondemunde_pestillo.res"),
	preload("res://audio/gondemunde_fractura.res"),
	preload("res://audio/gondemunde_arrastre.res")
]
# Apertura, muestra, tono, volumen adicional en dB, X e Y desde el umbral.
# El corte del segundo 3 corresponde al 33,86 % de la apertura en el vídeo.
# La fractura sube durante 145 ms hasta el destello de la fase 0,415.
const CORTE:=.338645
const PASOS = [
	[0.091,1,1.14,-5,0,2.4],
	[0.135,3,1.12,-6,0,2.4],
	[0.19049,0,0.93,-2,-1.52,2.43],
	[0.23526,0,1.07,-3,1.52,2.43],
	[0.27222,0,1,-4,-1.52,2.43],
	[0.3093,0,0.96,-3,1.52,2.43],
	[CORTE,2,1.,0.,0.,2.43]
]
var siguiente:=0
var metal:Array[AudioStreamPlayer3D]=[]

func seguir(escena:Node3D,apertura:float,centro:Vector3):
	if apertura>=CORTE-.018 or apertura<=0.:
		var peso:=smoothstep(CORTE-.018,CORTE,apertura)
		for voz_metal in metal:
			if not is_instance_valid(voz_metal):continue
			if apertura>=CORTE or apertura<=0.: voz_metal.queue_free()
			else: voz_metal.volume_db=lerpf(float(voz_metal.get_meta("base_db")),-46.,peso)
		if apertura>=CORTE or apertura<=0.: metal.clear()
	if apertura<=0.:
		siguiente=0
		return
	while siguiente<PASOS.size() and apertura>=PASOS[siguiente][0]:
		var paso:Array=PASOS[siguiente]
		siguiente+=1
		if apertura>=CORTE and paso[1]!=2:continue
		if not CalidadPresentacion.permite("sonido"):continue
		var voz:=AudioStreamPlayer3D.new()
		voz.name="Encaje"+str(siguiente)
		voz.stream=EFECTOS[paso[1]]
		voz.pitch_scale=paso[2]
		voz.volume_db=paso[3]
		voz.max_distance=24.
		voz.unit_size=8.
		voz.position=centro+Vector3(paso[4],paso[5],0)
		escena.add_child(voz)
		voz.bus=Sfx3D.bus_para(voz)
		voz.finished.connect(voz.queue_free)
		if paso[1]!=2:
			voz.set_meta("base_db",voz.volume_db)
			metal.append(voz)
		voz.play()

