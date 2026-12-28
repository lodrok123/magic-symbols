extends SceneTree
## 26/12/2026 · Los oficios de Monte Sumicio se entienden (escenas/faenas_pallozas.gd, escriba_sumicio.gd, mazo_sumicio.gd):
##   el bucle cierra sin salto · a mitad tampoco hay saltos · las manos recorren sitio de verdad · la muñeca llega a donde está la herramienta · nadie se mueve a la vez.
## godot --headless --fixed-fps 30 --path . --script herramientas/prueba_faenas_pallozas.gd
const PASO := 1.0/30.0
var fallos := 0

func comprobar(ok: bool, que: String) -> void:
	if not ok: fallos+=1
	print(("OK " if ok else "FALLO ")+que)

## La pose solo existe mientras el esqueleto se actualiza (después Godot devuelve los huesos al clip): se lee en su señal.
func _muneca(pose, donde: Array) -> void:
	var sk: Skeleton3D=pose.get_skeleton()
	for h in 2: donde[h]=pose.actor.to_local(sk.to_global(sk.get_bone_global_pose(pose.brazos[h].z).origin))/pose.actor.estatura

## Recorre un ciclo entero y mide. `mover` avanza un paso; `sitio` dice dónde están las piezas que se siguen.
func _medir(nombre: String, pose, ciclo: float, mover: Callable, recorrido: float, saltos_ok:=0) -> void:
	var antes:=[]
	var caja:=[AABB(),AABB()]
	var salto:=0.
	var saltos:=0
	var lejos:=0
	var vistos:=0
	var manos:=[Vector3.ZERO,Vector3.ZERO]
	var oye:=_muneca.bind(pose,manos)
	pose.get_skeleton().skeleton_updated.connect(oye)
	var peor:=0.
	var primera:=[]
	var pasos:=int(round(ciclo/PASO))
	for i in pasos+1:
		mover.call()
		var ahora:=[pose.derecha,pose.izquierda,pose.torso,pose.cadera]
		if i==0:
			primera=ahora
			caja=[AABB(ahora[0],Vector3.ZERO),AABB(ahora[1],Vector3.ZERO)]
		for h in 2:
			if ahora[h]!=Vector3.ZERO: caja[h]=caja[h].expand(ahora[h]) if caja[h].position!=Vector3.ZERO else AABB(ahora[h],Vector3.ZERO)
		if i>0:
			for j in 4:
				if j<2 and (ahora[j]==Vector3.ZERO or antes[j]==Vector3.ZERO): continue
				var d: float=(ahora[j]-antes[j]).length()
				salto=maxf(salto,d)
				if d>.20: saltos+=1
		antes=ahora
		if i%7==3:
			await process_frame
			if pose.influence>.99:
				for h in 2:
					if ahora[h]==Vector3.ZERO: continue
					vistos+=1
					peor=maxf(peor,manos[h].distance_to(ahora[h]))
					if manos[h].distance_to(ahora[h])>.10: lejos+=1
	comprobar(saltos<=saltos_ok,"%s: sin saltos (mayor paso %.3f)"%[nombre,salto])
	pose.get_skeleton().skeleton_updated.disconnect(oye)
	var cierre:=0.
	for j in 4: cierre=maxf(cierre,(antes[j]-primera[j]).length())
	comprobar(cierre<.20,"%s: el bucle cierra (%.3f)"%[nombre,cierre])
	var largo: float=maxf(caja[0].size.length(),caja[1].size.length())
	comprobar(largo>recorrido,"%s: las manos recorren %.2f estaturas"%[nombre,largo])
	comprobar(vistos>0 and lejos<=vistos*.12,"%s: la mano llega a la herramienta (%d lejos de %d; peor %.2f)"%[nombre,lejos,vistos,peor])

func _initialize() -> void:
	Engine.set_meta("lab_sin_raton",true)
	await process_frame
	Flags.nuevo()
	Misiones.nuevo()
	var m=load("res://escenas/PruebaMonteSumicio.tscn").instantiate()
	root.add_child(m)
	current_scene=m
	for i in 40: await process_frame
	var v=m.get_node("Visita")
	Flags.i().poner(v.ADMISION)
	Flags.i().poner(v.COFRE_UNIFORME)
	v._fase=v.Fase.LIBRE
	for puerta in m.get_node("Maqueta").casas():
		v._entrar(puerta,true)
		v.set_physics_process(false)
		var c=v._interior.get_node("RutinasCasa")
		comprobar(c.faenas!=null,"%s: faenas nuevas puestas"%puerta.name)
		v._mid.position=v._interior.to_global(Vector3(0,0,4.5))
		var arranque:={}
		for r in c.vecinos: arranque[snappedf(r.tiempo/r.periodo,.01)]=true
		comprobar(arranque.size()==c.vecinos.size(),"%s: cada uno empieza por un punto distinto"%puerta.name)
		for i in 20: c.avanzar(PASO)
		for r in c.vecinos:
			await _medir("%s · %s"%[puerta.name,r.oficio],r.pose,r.periodo,func(): c.avanzar(PASO),.22)
		v.set_physics_process(true)
		v._salir()
	# La escriba de la sala de estudio.
	var e=v._clase.escriba
	comprobar(e!=null,"Escriba: puesta en su pupitre")
	if e!=null:
		v._entrar(m.get_node("Maqueta").torre if "torre" in m.get_node("Maqueta") else null,true)
		v._sala_torre.ir_a_planta(1)
		v.set_physics_process(false)
		for i in 3: await process_frame
		await _medir("Escriba",e.pose,e.PERIODO,func(): e.avanzar(PASO),.22)
		v.set_physics_process(true)
		v._salir()
	# El guarda y su mazo.
	var oficios: Node=null
	for n in m.find_children("*","Node3D",true,false):
		if "turnos" in n and "aprendices" in n: oficios=n
	oficios.set_physics_process(false)
	for t in oficios.turnos:
		if not t.has("mazo"): continue
		var reloj:=[0.]
		for i in 15: t.mazo.avanzar(PASO,0.)
		await _medir("Guarda",t.mazo.pose,5.,func():
			reloj[0]=fmod(reloj[0]+PASO,5.)
			t.mazo.avanzar(PASO,reloj[0]),.22)
		t.mazo.avanzar(1.,-1.)
		comprobar(t.mazo.pose.influence==0.,"Guarda: de ronda no manda la pose")
	print("FALLOS ",fallos)
	quit(1 if fallos else 0)
