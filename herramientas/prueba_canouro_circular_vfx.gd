extends "res://herramientas/prueba_canouro_completo.gd"
## --headless --fixed-fps 30 --script res://herramientas/prueba_canouro_circular_vfx.gd
var lab

func _especial(op:String) -> void:
	lab.forced=op
	for i in 240:
		if lab.action==op: break
		await avanzar(1)
	_ok("Inicia "+op,lab.action==op,str([g.fase,g.paso,lab.action]))
	if lab.action!=op: return
	await avanzar_s(0.9)
	if op=="escudo":
		var frente:Vector3=lab.face
		_ok("Escudo frontal",lab.shield_limit(c.position+frente*5,-frente,6)<6)
		lab.impact(c,Hechizo.new(),frente)
	if op=="circulo" and not lab.rastro.is_empty():
		var p:Vector3=lab.rastro.back().p
		lab.trace(p,p,false)
	for i in 500:
		if lab.action=="": break
		await avanzar(1)
	_ok("Termina "+op,lab.action=="")
	await avanzar_s(0.1)

func _escenario() -> void:
	kit_de_pruebas=false
	await cargar("res://escenas/CanouroCircularVFX.tscn",false)
	g=maqueta.get_node("CanouroJefe")
	lab=g.especiales
	c=g.jefe
	j=jugador
	j.vida=500
	g.guarida.omitir=true
	await avanzar_s(0.4)
	_ok("Arena circular",maqueta.nivel=="Canouro" and g.antorchas.size()==4 and g.exteriores.size()==7)
	for op in ["escudo","cerco","robo","vinculos","salto"]:
		g._velo()
		c.position=g._pos(g.CENTRO)
		for r in g.antorchas: r.encender_llama()
		await _especial(op)
	g._exponer(2)
	c.receive_damage(9999)
	await avanzar_s(.2)
	_ok("Acecho al 70 %",g.fase==2 and c.health==112)
	_ok("Salto a la orilla",await esperar(P.PATRULLA,5))
	for op in ["aliento","manada","aullido"]:
		if c.stun_timer>0: await avanzar_s(c.stun_timer+0.1)
		g._reloj=0
		await _especial(op)
	_ok("Fija la emboscada",await esperar(P.FIJA,10))
	var r=g.exteriores[g._indice]
	colocar_jugador(Terreno3D.celda_de(g._seguro(r.global_position.lerp(g._pos(g.CENTRO),0.38))))
	await avanzar_s(0.25)
	r.encender_llama()
	_ok("El brasero detiene el salto",await esperar(P.CAIDO,4))
	c.receive_damage(9999)
	await avanzar_s(.2)
	_ok("Desesperación al 35 %",g.fase==3 and c.health==56)
	_ok("Rotura y motas",await esperar(P.DISTANCIA,20) and g.rotas.size()==11 and g.sueltos.size()==4)
	for op in ["sombra","cargas","circulo"]:
		g._alejar()
		await _especial(op)
	_ok("Nueve gestos ejecutados",lab.CanPoses.SCORE.keys().all(func(k):return lab.clips.has(k)),str(lab.clips))
	_ok("Arde el anillo",lab.total.has("interrumpe_circulo"))
	await avanzar_s(0.9)
	c.health=16
	g._alejar()
	_ok("Carga final",await esperar(P.CORRE,10))
	await avanzar_s(.32)
	_ok("Estela inflamable",lab.rastro.any(func(tr):return tr.has("carga")))
	await esperar(P.FRENA,4)
	g._exponer(2)
	c.receive_damage(9999)
	await avanzar_s(6.6)
	_ok("Caída y grimorio",g._fin and lab.ended and is_instance_valid(lab.loot))

