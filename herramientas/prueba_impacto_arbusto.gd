extends "res://herramientas/escenario_base.gd"
## Dispara en el bosque sobre las hojas y después sobre la tierra que hay delante.
func _escenario():
    Flags.nuevo()
    Estado.nuevo()
    kit_de_pruebas=false
    await cargar("res://laboratorios/Bosque01Pintado.tscn",true)
    await avanzar(80)
    for cl in root.find_children("*","CanvasLayer",true,false): cl.visible=false
    colocar_jugador(Vector2i(8,5))
    jugador.position+=Vector3(.84,0,1.14)
    jugador.pj.position=jugador.position
    maqueta._camara_salto=true
    await avanzar(55)
    lanzador.tinta=null
    var celda=Vector2i(8,4)
    var piso=maqueta._centro_celda(celda,maqueta.ALTO)+Vector3.UP*.018
    seed(307)
    var arb=maqueta._pieza("arbusto",false)
    if arb==null: arb=load("res://arte/piezas/arbusto.tscn").instantiate()
    maqueta.add_child(arb)
    arb.global_position=piso-Vector3.UP*.04
    arb.scale*=1.32
    Terreno3D.bloquear_celda(celda,arb)
    await avanzar(5)
    var suelo=[]
    var finales=[]
    maqueta.impacto_suelo.connect(func(el,pt):
        if el in ["agua","fuego"]: suelo.append([el,Terreno3D.celda_de(pt)])
    )
    lanzador.child_entered_tree.connect(func(n):
        if n is HechizoVivo:
            n.terminado.connect(func(causa,p,normal,material):
                finales.append([causa,p])
            )
    )
    var c=Vector2i(8,5)
    var muestra=piso+Vector3.UP*.6
    _ok("No confundir con un muro vecino",maqueta.contacto_arbusto(muestra,[c]).is_empty())
    _ok("La base no es copa",maqueta.contacto_arbusto(piso,[celda]).is_empty())
    for alto in [true,false]:
        for el in ["fuego","agua"]:
            var d=(piso-jugador.position).normalized()
            d.y=-.026 if alto else -.68
            jugador.mirar_hacia(d)
            suelo.clear()
            finales.clear()
            lanzador.select_page(0)
            lanzador.clear_sequence()
            lanzador.place_element(el)
            lanzador.place_sigil("flecha")
            lanzador.cooldown_left[0]=0.
            _ok("Lanzamiento "+el,lanzador.lanzar_pagina_ya(0,jugador.position,d.normalized(),true))
            # El líquido se mide en la simulación, también si se absorbe antes del final.
            var sim=Terreno3D.agua_sim
            var altura=sim.profundidad_casilla(c)
            var aporte=0.0
            for k in 85:
                await process_frame
                aporte=maxf(aporte,sim.profundidad_casilla(c)-altura)
            var tipo="muro" if alto else "suelo"
            _ok("Contacto "+el+" "+tipo,finales.size()==1 and finales[0][0]==tipo,str(finales))
            if alto:
                _ok("La casilla libre no recibe "+el,suelo.is_empty(),str(suelo))
                _ok("Sin aporte de agua delante",aporte<.00001,str(aporte))
                _ok("Sin quemadura ni agua delante",not Terreno3D.estados.tiene(c,"quemada") and not Terreno3D.estados.tiene(c,EstadosSuelo3D.MOJADA))
            elif el=="agua":
                _ok("Agua directa en el suelo",aporte>.00001,str(aporte))
            else:
                _ok("Impacto directo en suelo "+el,suelo.has(["fuego",c]),str(suelo))
