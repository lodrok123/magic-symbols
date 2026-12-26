extends SceneTree
func _initialize():
    await process_frame
    var errores=0
    var recorridos=0
    for eje in [Vector3.FORWARD, Vector3.RIGHT, Vector3.BACK, Vector3.LEFT]:
        var puente=PuenteRaices3D.new()
        puente.zarcillos=true
        root.add_child(puente)
        puente.preparar([Vector2i.ZERO,Vector2i.ONE,Vector2i(2,2)],[eje*1.15,eje*3.45,eje*5.75],1.115,1.,null,Color.GREEN)
        puente.tender_ya()
        var t=puente._tejido
        var lat=t.global_transform.basis.x.normalized()
        for sentido in [-1,1]:
            for x in [-.58,-.34,0.,.36,.58]:
                for ds in [.018,.0373,.09,.18]:
                    var p=eje*(-1.05 if sentido==1 else 2.45)+lat*x
                    var ok=true
                    for k in int(6./ds):
                        var v=t.ajustar_paso(p,eje*ds*sentido)
                        p+=v
                        var a=t._local(p)
                        if v.length()>ds+.00025: ok=false
                        if a.y>=0.0:
                            var l=t.limites(a.y)
                            if a.x<l.x-.001 or a.x>l.y+.001: ok=false
                        if (sentido==1 and a.y>2.32) or (sentido==-1 and a.y<-.1): break
                    if p.dot(eje*sentido)<(.1 if sentido==-1 else 2.3): ok=false
                    recorridos+=1
                    if not ok:
                        errores+=1
                        if errores<9: print("ERROR ",eje," ",x," ",sentido," ",ds," ",t._local(p))
        puente.free()
    print("RUTAS ",recorridos," FALLOS ",errores)
    quit(1 if errores else 0)
