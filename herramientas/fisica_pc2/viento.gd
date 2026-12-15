extends "res://herramientas/fisica_pc2/ensayo.gd"

const Banco = preload("res://objetos/mecanismos/banco_viento.gd")
const Canal = preload("res://laboratorios/CanalDelViento.tscn")

func avanzar(b: Banco, segundos: float) -> void:
	for paso in range(roundi(hz*segundos)):
		b.avanzar(1.0/hz)

func ejecutar() -> void:
	var sala := Canal.instantiate()
	root.add_child(sala)
	sala.set_physics_process(false)
	sala.set_process(false)
	var b: Banco = sala.get("banco")
	b.regular(0,0)
	avanzar(b,1)
	var reposo := absf(b.x)+absf(b.centro_vapor())+b.tela[-1].distance_to(Banco.ANCLA+Vector3.DOWN*Banco.TRAMOS*Banco.PASO)
	medir("V01 Calma",reposo,"m",reposo<0.001)
	sala.call("accion",8)
	var inicial := b.aire.fuerza_vela(Vector3.ZERO,Vector3.RIGHT,Vector3.ZERO,1.8).x
	b.avanzar(1.0/hz)
	medir("V02 Empuje frontal",b.fuerza,"N",b.fuerza>0 and b.fuerza<=inicial+0.001)
	b.reiniciar()
	avanzar(b,1)
	var recorrido := b.x
	var extremo := b.tela[-1]
	var centro := b.centro_vapor()
	var desvio := extremo.x-Banco.ANCLA.x
	medir("V03 Avance de la balsa",recorrido,"m",recorrido>0.1 and recorrido<Banco.LIMITE)
	var error := 0.0
	for i in range(Banco.TRAMOS):
		error = maxf(error,absf(b.tela[i].distance_to(b.tela[i+1])-Banco.PASO))
	medir("V04 Tela anclada y extendida",desvio,"m",desvio>0.2 and error<0.0001 and b.tela[0].is_equal_approx(Banco.ANCLA))
	medir("V05 Deriva del vapor",centro,"m",centro>0.4)
	var balance := absf(b.gas.total()+b.gas.perdida-b.gas.inyectado)
	medir("V06 Balance del vapor",balance,"m3",balance<0.00001)
	sala.call("accion",8)
	sala.call("accion",0)
	avanzar(b,1)
	var simetria := absf(b.x+recorrido)+absf(b.centro_vapor()+centro)
	medir("V07 Inversión",simetria,"m",simetria<0.05 and b.tela[-1].x<Banco.ANCLA.x)
	sala.call("accion",8)
	sala.call("accion",2)
	avanzar(b,1)
	var protegido := b.centro_vapor()
	medir("V08 Pantalla baja",protegido,"m",absf(protegido)<centro*0.5 and b.x>0.05 and b.x<recorrido and b.tela[-1].x>Banco.ANCLA.x+0.2)
	sala.call("accion",8)
	sala.call("accion",2)
	sala.call("accion",2)
	avanzar(b,1)
	var fuga := absf(b.x)+absf(b.centro_vapor())+absf(b.tela[-1].x-Banco.ANCLA.x)
	medir("V09 Pantalla completa",fuga,"m",fuga<0.001)
	sala.call("accion",8)
	sala.call("accion",4)
	avanzar(b,1)
	medir("V10 Vela recogida",b.x,"m",absf(b.x)<0.001 and b.centro_vapor()>0.4 and b.tela[-1].x>Banco.ANCLA.x+0.2)
	sala.call("accion",8)
	sala.call("accion",3)
	sala.call("accion",3)
	avanzar(b,1)
	medir("V11 Vela de canto",b.fuerza,"N",absf(b.fuerza)<0.001 and absf(b.x)<0.001)
	sala.call("accion",8)
	sala.call("accion",6)
	avanzar(b,1)
	sala.call("_dibujar")
	var diferencia := absf(b.x-recorrido)+absf(b.centro_vapor()-centro)+b.tela[-1].distance_to(extremo)
	medir("V12 Sin efectos gráficos",diferencia,"m",diferencia<0.00001 and not sala.get("efectos"))
	sala.free()
