extends "res://herramientas/fisica_pc2/ensayo.gd"

const Sala = preload("res://laboratorios/interacciones.gd")
const Escena = preload("res://laboratorios/Interacciones.tscn")
const C := Vector2i(5,5)
var sala: Sala
var e: EstadosSuelo3D

func cadena(teclas: Array) -> void:
	for tecla in teclas:
		sala.lanzar(tecla-1)

func ejecutar() -> void:
	EstadosSuelo3D.interacciones = true        # 15/12: en la campaña está apagado
	sala = Escena.instantiate()
	root.add_child(sala)
	sala.set_physics_process(false)
	e = sala.suelo
	cadena([2])
	var aviso := ReaccionesSuelo3D.prever("agua",C)
	medir("J01 Prevision",e.cuantas("barro"),"celdas",aviso.get("reaccion")=="barro" and not e.tiene(C,"barro"))
	cadena([1])
	medir("J02 Tierra agua",e.factor_velocidad(C),"factor",e.tiene(C,"barro") and not e.bloquea_proyectil(C) and is_equal_approx(e.factor_velocidad(C),0.55))
	e.limpiar()
	cadena([1,2])
	medir("J03 Agua tierra",e.queda(C,"barro"),"s",e.tiene(C,"mojada") and e.tiene(C,"barro"))
	cadena([3])
	medir("J04 Arcilla",e.factor_velocidad(C),"factor",e.bloquea_proyectil(C) and e.tiene(C,"arcilla") and e.factor_velocidad(C)==1 and not e.tiene(C,"mojada"))
	cadena([1])
	medir("J05 Rehidratar",e.queda(C,"barro"),"s",e.tiene(C,"barro") and not e.tiene(C,"arcilla"))
	cadena([7])
	medir("J06 Zarzas",e.factor_velocidad(C),"factor",e.tiene(C,"zarzas") and is_equal_approx(e.factor_velocidad(C),0.45))
	cadena([5])
	medir("J07 Desbrozar",e.factor_velocidad(C),"factor",not e.tiene(C,"zarzas") and e.factor_velocidad(C)==1)
	e.limpiar()
	cadena([2,3])
	medir("J08 Ascuas",e.queda(C,"ascuas"),"s",e.tiene(C,"ascuas") and not e.tiene(C,"escombro"))
	cadena([5])
	medir("J09 Viento dirigido",e.cuantas("ascuas"),"celdas",e.tiene(C+Vector2i.RIGHT,"ascuas") and not e.tiene(C+2*Vector2i.RIGHT,"ascuas") and not e.tiene(C,"ascuas"))
	e.limpiar()
	cadena([2,3,1])
	medir("J10 Vapor",e.queda(C,"vapor"),"s",e.hay_vapor(C) and not e.tiene(C,"ascuas"))
	cadena([4])
	medir("J11 Condensacion",e.queda(C,"mojada"),"s",e.tiene(C,"mojada") and not e.hay_vapor(C) and not e.tiene(C,"helada"))
	cadena([4,5])
	medir("J12 Ventisca",e.factor_velocidad(C),"factor",e.oculta_vision(C) and e.tiene(C,"helada") and e.tiene(C,"ventisca"))
	cadena([3])
	medir("J13 Deshielo",e.cuantas("ventisca"),"celdas",not e.tiene(C,"ventisca") and e.tiene(C,"mojada"))
	e.limpiar()
	cadena([2,3,4])
	medir("J14 Enfriar",e.queda(C,"escombro"),"s",e.tiene(C,"escombro") and not e.tiene(C,"ascuas"))
	e.limpiar()
	e.poner_material(C,"roca")
	cadena([2,1])
	medir("J15 Sustrato",e.cuantas("barro"),"celdas",not e.tiene(C,"barro"))
	e.olvidar_materiales()
	e.limpiar()
	cadena([1,2,6])
	medir("J16 Barro conductor",e.queda(C,"electrificada"),"s",e.tiene(C,"electrificada"))
	cadena([3])
	medir("J17 Secado aislante",e.cuantas("electrificada"),"celdas",e.tiene(C,"arcilla") and not e.tiene(C,"electrificada"))
	var copia := EstadosSuelo3D.new()
	copia.desde_dic(e.a_dic())
	medir("J18 Guardado",copia.queda(C,"arcilla"),"s",copia.bloquea_proyectil(C) and is_equal_approx(copia.queda(C,"arcilla"),14))
	for i in range(15*hz):
		copia.avanzar(1.0/hz)
	medir("J19 Caducidad",copia.cuantas("arcilla"),"celdas",not copia.bloquea_proyectil(C))
	for i in range(30):
		copia.mantener(Vector2i(i,0),"ascuas")
	medir("J20 Limite",copia.cuantas("ascuas"),"celdas",copia.cuantas("ascuas")==16)
	e.limpiar()
	var accion := AccionElemental.nueva("agua",Terreno3D.centro_de(C))
	accion.toca_suelo = false
	ReaccionesSuelo3D.aplicar(accion)
	medir("J21 Impacto aereo",e.cuantas("mojada"),"celdas",e.cuantas("mojada")==0)
	cadena([1,1])
	medir("J22 Doble agua",e.queda(C,"helada"),"s",e.tiene(C,"helada"))
	e.limpiar()
	cadena([1,2,7])
	var g := sala.enemigo
	g.position = Terreno3D.centro_de(C)
	medir("J23 Enemigo frenado",g.vel_mult(),"factor",is_equal_approx(g.vel_mult(),0.45))
	g.inmune_estados.append("raices")
	medir("J24 Afinidad vegetal",g.vel_mult(),"factor",g.vel_mult()==1)
	e.limpiar()
	cadena([4,5])
	g.moviendo = 1
	g._reaccion_suelo()
	medir("J25 Resbalon",g.patina,"s",g.patina>0)
	g.inmune_estados.append("frio")
	medir("J26 Afinidad fria",g.vel_mult(),"factor",g.vel_mult()==1)
	sala.reiniciar()
	g = sala.enemigo
	cadena([1,6])
	var meta := Terreno3D.centro_de(Sala.META)
	var evitar := g._obstaculos_ruta(meta)
	var ruta := Caminos3D.camino(Sala.INICIO,Sala.META,evitar)
	medir("J27 Desvio",ruta.size(),"celdas",evitar.has(C) and not ruta.is_empty() and not ruta.has(C))
	g.inmune_estados.append("rayo")
	medir("J28 Afinidad electrica",g._obstaculos_ruta(meta).size(),"celdas",not g._obstaculos_ruta(meta).has(C))
	g.inmune_estados.clear()
	g.position = Terreno3D.centro_de(C)
	g._reaccion_suelo()
	medir("J29 Entrada electrica",g.stun_timer,"s",is_equal_approx(g.stun_timer,0.65))
	g.stun_timer = 0
	g._reaccion_suelo()
	medir("J30 Sin bloqueo perpetuo",g.stun_timer,"s",g.stun_timer==0)
	e.limpiar()
	cadena([2,3])
	g._reaccion_suelo()
	medir("J31 Contacto caliente",g.quemando,"s",g.quemando>0)
	e.limpiar()
	cadena([1])
	g._reaccion_suelo()
	medir("J32 Apagado",g.mojado,"s",g.quemando==0 and g.mojado>0 and e.hay_vapor(C))
	sala.reiniciar()
	g = sala.enemigo
	sala.seleccion = Vector2i(2,5)
	cadena([1,6])
	medir("J33 Refugio peligroso",e.queda(sala.seleccion,"electrificada"),"s",not g._charco_seguro(sala.seleccion))
	sala.seleccion = Vector2i(1,3)
	cadena([1])
	g.quemando = 6
	sala.marcha = true
	sala._physics_process(1.0/hz)
	medir("J34 Busca agua",g._charco_refugio.y,"fila",g._charco_refugio==sala.seleccion)
	for i in range(3*hz):
		sala._physics_process(1.0/hz)
	medir("J35 Extincion en ruta",e.cuantas("vapor"),"celdas",g.quemando==0 and e.hay_vapor(sala.seleccion))
	sala.reiniciar()
	cadena([1,6])
	sala.marcha = true
	var seguro := true
	for i in range(7*hz):
		sala._physics_process(1.0/hz)
		if e.tiene(C,"electrificada") and Terreno3D.celda_de(sala.enemigo.position)==C:
			seguro = false
	medir("J36 Recorrido completo",sala.enemigo.position.x,"m",seguro and Terreno3D.celda_de(sala.enemigo.position)==Sala.META)
	sala.free()
