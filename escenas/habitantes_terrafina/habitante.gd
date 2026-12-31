@tool
extends Node3D
const Ficha = preload("res://escenas/habitantes_terrafina/ficha.gd")
signal conversacion(id: StringName, accion: StringName)
@export var ficha: Ficha:
	set(valor):
		ficha=valor
		if is_inside_tree() and not prestado:
			reconstruir.call_deferred()
@export var identidad: StringName
@export var radio := 2.4
## Desplazamientos respecto al punto inicial en los ejes locales de este nodo.
@export var recorrido: PackedVector3Array
@export_range(0.1,3.0,0.05) var velocidad := 0.72
@export_range(0.0,30,0.1) var espera := 2.0
@export var accesorio: PackedScene
@export var anclaje := Vector3.ZERO
@export var giro_accesorio := Vector3.ZERO
var modelo: Node3D
var prestado := false
var anim: AnimationPlayer
var charlando := false
var visitas := 0
var base: Transform3D
var destino := 0
var pausa := 0.0
var reposo_y := 0.0
var estado := ""
var radio_real: float:
	get: return maxf(0.1,radio)

func _ready():
	if not prestado: reconstruir()
	if not Engine.is_editor_hint():
		base=transform
		pausa=espera
		add_to_group("habitantes_tf")

func reconstruir():
	if prestado or not is_inside_tree():return
	if is_instance_valid(modelo):
		remove_child(modelo)
		modelo.queue_free()
	modelo=null
	anim=null
	if ficha==null or ficha.modelo==null:return
	modelo=ficha.modelo.instantiate() as Node3D
	if modelo==null:return
	modelo.scale=Vector3.ONE*ficha.escala
	add_child(modelo)
	if accesorio:
		var obj:=accesorio.instantiate() as Node3D
		if obj:
			modelo.add_child(obj)
			obj.position=anclaje
			obj.rotation_degrees=giro_accesorio
	if not Engine.is_editor_hint(): preparar()

func preparar():
	reposo_y=modelo.rotation.y
	var lista:=modelo.find_children("*","AnimationPlayer",true,false)
	if not lista.is_empty():
		anim=lista[0]
	estado=""
	gesto("reposo")

func gesto(tipo:String):
	if not is_instance_valid(anim) or estado==tipo:return
	var clip:StringName=ficha.get(tipo)
	if clip==&"" or not anim.has_animation(clip):
		clip=&""
		for k in anim.get_animation_list():
			var n:=k.to_lower()
			if (tipo=="reposo" and "idle" in n) or (tipo=="hablar" and ("hablar" in n or "talk" in n)) or (tipo=="caminar" and "walk" in n):
				clip=k
				break
	if clip==&"":
		if tipo!="reposo":gesto("reposo")
		return
	estado=tipo
	anim.play(clip,0.16)
	if tipo=="reposo":
		anim.seek(float(hash(str(get_path()))%97)/97.0*anim.current_animation_length,true)

func _process(dt):
	if Engine.is_editor_hint() or not is_instance_valid(modelo):return
	if is_instance_valid(anim) and not anim.is_playing() and estado!="":
		var previo:=estado
		estado=""
		gesto(previo)
	if prestado or charlando or recorrido.is_empty():return
	if pausa>0:
		pausa-=dt
		return
	var meta:=base.origin if destino>=recorrido.size() else base*recorrido[destino]
	if position.distance_to(meta)<0.015:
		position=meta
		destino=(destino+1)%(recorrido.size()+1)
		pausa=espera
		gesto("reposo")
		return
	orientar(get_parent_node_3d().to_global(meta))
	gesto("caminar")
	position=position.move_toward(meta,velocidad*dt)

func orientar(p:Vector3):
	var v:=modelo.get_parent_node_3d().to_local(p)-modelo.position
	if v.x*v.x+v.z*v.z>0.0001:
		modelo.rotation.y=atan2(v.x,v.z)+deg_to_rad(ficha.frente_grados)

func abrir(p:Vector3)->String:
	charlando=true
	reposo_y=modelo.rotation.y
	orientar(p)
	gesto("hablar")
	visitas+=1
	return ficha.al_volver if visitas>1 and not ficha.al_volver.is_empty() else ficha.saludo

func cerrar():
	charlando=false
	if is_instance_valid(modelo):
		modelo.rotation.y=reposo_y
		gesto("reposo")

