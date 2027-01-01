extends Node3D
## Sonido de las ruinas. Posiciones en las coordenadas del recinto.
const AGUA=preload("res://audio/gondemunde_molino_cauce.res")
const PASOS=[
	preload("res://audio/paso_suave_roca_0.wav"),
	preload("res://audio/paso_suave_roca_1.wav"),
	preload("res://audio/paso_suave_roca_2.wav"),
	preload("res://audio/paso_suave_roca_3.wav")]
var mid:Node3D
var azar:=RandomNumberGenerator.new()
var buses:Array[StringName]=[]
var gotas:Array[AudioStreamWAV]=[]
var canal:AudioStreamPlayer3D
var anterior:Vector3
var recorrido:=0.
var faltan:=.33
var zona:=0
var ultimo:=-1

func preparar(elfa:Node3D):
	name="AmbienteGondemunde"
	mid=elfa
	anterior=mid.position
	azar.seed=48021
	var oido:=AudioListener3D.new()
	oido.position=Vector3.UP*.99
	mid.add_child(oido)
	oido.make_current()
	Sfx3D.bus_para(self)
	buses.append(Sfx3D.BUS_MUNDO)
	_recinto("Bovedas",.81,.49,.59,31.)
	_recinto("Claustro",.61,.62,.34,47.)
	for i in 5: gotas.append(_gota(i))

func _recinto(id:String,tamano:float,absorcion:float,mezcla:float,retardo:float):
	var etiqueta:=StringName(id+str(get_instance_id()))
	AudioServer.add_bus()
	var indice:=AudioServer.bus_count-1
	AudioServer.set_bus_name(indice,etiqueta)
	AudioServer.set_bus_send(indice,Sfx3D.BUS_MUNDO)
	var eco:=AudioEffectReverb.new()
	eco.room_size=tamano
	eco.damping=absorcion
	eco.wet=mezcla
	eco.dry=.92
	eco.spread=.94
	eco.predelay_msec=retardo
	eco.predelay_feedback=.31
	AudioServer.add_bus_effect(indice,eco)
	buses.append(etiqueta)

func _exit_tree():
	for i in range(buses.size()-1,0,-1):
		var idx:=AudioServer.get_bus_index(buses[i])
		if idx>0: AudioServer.remove_bus(idx)

# Impacto corto y burbuja amortiguada. Las muestras graves caen en el pozo.
func _gota(i:int)->AudioStreamWAV:
	var sonido:=AudioStreamWAV.new()
	sonido.format=AudioStreamWAV.FORMAT_16_BITS
	sonido.mix_rate=24000
	var pcm:=PackedByteArray()
	pcm.resize(12000)
	var frecuencia:float=[1420.,2110.,1760.,765.,963.][i]
	var agua:=i>=3
	var fase:=0.
	var ruido:=0.
	for j in 6000:
		var t:=float(j)/sonido.mix_rate
		var muestra:=azar.randf_range(-1.,1.)
		ruido=lerpf(ruido,muestra,.62)
		var golpe:=(ruido*.62+muestra*.16)*exp(-t*197.)
		var u:=maxf(0.,t-.006)
		fase+=TAU*frecuencia*(1.-.39*exp(-u*67.))/sonido.mix_rate
		var burbuja:=sin(fase)+.21*sin(fase*1.83)
		var cuerpo:=burbuja*(1.-exp(-u*820.))*exp(-u*(31. if agua else 58.))
		var v:=golpe+cuerpo*(.53 if agua else .38)+ruido*.1*exp(-t*37.)
		pcm.encode_s16(j*2,int(clampf(v,-1.,1.)*29500.))
	sonido.data=pcm
	return sonido

func _emitir(clip:AudioStream,p:Vector3,db:float,tono:float,radio:float,sala:int)->AudioStreamPlayer3D:
	var voz:=AudioStreamPlayer3D.new()
	voz.stream=clip
	voz.position=p
	voz.unit_size=3.1
	voz.max_distance=radio
	voz.volume_db=db
	voz.max_db=db+1.
	voz.pitch_scale=tono
	voz.bus=buses[sala]
	add_child(voz)
	voz.finished.connect(voz.queue_free)
	voz.play(6.7 if clip==AGUA else 0.)
	return voz

func _process(dt:float):
	var p:=mid.position
	var paso:=p.distance_to(anterior)
	anterior=p
	var activo:=CalidadPresentacion.permite("sonido")
	# El punto más cercano del cauce acompaña a Mid entre el surtidor y el desagüe.
	var agua:=Vector3(2.59,.07,clampf(p.z,6.12,16.75))
	var distancia:=p.distance_to(agua)
	if activo and distancia<9. and p.z> -3.:
		if not is_instance_valid(canal): canal=_emitir(AGUA,agua,-14.,1.078,9.,0)
		canal.position=agua
		canal.volume_db=-14.-4.*smoothstep(11.,14.,p.z)
	elif is_instance_valid(canal):
		canal.queue_free()
		canal=null
	if not activo:return
	var sala:=0
	if p.z< -20.95 and absf(p.x)<6.52:sala=2
	elif p.z< -4.54 and absf(p.x)<2.78:sala=1
	if sala!=zona:
		zona=sala
		faltan=.26
		ultimo=-1
	if paso<.7: recorrido+=paso
	if recorrido>1.17:
		recorrido=0.
		_emitir(PASOS[azar.randi_range(0,3)],p,-17. if zona==0 else -15.,azar.randf_range(.9,1.08),6.,zona)
	if zona==0:return
	faltan-=dt
	if faltan>0.:return
	var lugar:Vector3
	var pozo:=false
	if zona==1:
		var lado:=-1. if ultimo==1 else 1.
		ultimo=int(lado)
		var celda:=clampi(roundi((-p.z-6.93)/3.13)+azar.randi_range(0,1),0,4)
		lugar=Vector3(lado*1.94,.09,-6.93-celda*3.13)
	else:
		var puntos:=[Vector3(0,.43,-28),Vector3(-4.3,.14,-26.4),Vector3(3.43,.15,-29.3),Vector3(-1.4,.15,-32.8)]
		var id:=0 if ultimo!=0 else azar.randi_range(1,3)
		ultimo=id
		pozo=id==0
		lugar=puntos[id]
	var clip:=gotas[azar.randi_range(3,4) if pozo else azar.randi_range(0,2)]
	_emitir(clip,lugar,-5. if pozo else -6.,azar.randf_range(.83,1.15),12.,zona)
	faltan=azar.randf_range(.72,1.59) if zona==1 else azar.randf_range(1.09,2.24)

