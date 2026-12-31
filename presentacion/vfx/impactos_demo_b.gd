extends Node3D
## Reacción B. Solo consume contactos confirmados. No consulta colisiones,
## altera el daño ni usa el generador aleatorio de la partida.
const ELEMENTOS := ["fuego", "agua", "tierra"]
const GRUPO := &"impactos_elementales_b"
enum Tipo { HAZ, SOSTENIDO, FIJO, MOVIL, REBOTE }
var element: int
var tipo: int
var clk := 0.0
var motes := []
var mats := {}
var rings := []
var rng := RandomNumberGenerator.new()
var suelo := 0.0
var salida := Vector3.ZERO

static func emitir(mundo: Node, el: String, p: Vector3, rumbo: Vector3, modo: int, reflejo: Vector3=Vector3.ZERO) -> void:
    if not el in ELEMENTOS or not is_instance_valid(mundo) or not mundo.is_inside_tree() or not p.is_finite():
        return
    if DisplayServer.get_name()=="headless" or mundo.is_queued_for_deletion():
        return
    var tree := mundo.get_tree()
    if tree.get_node_count_in_group(GRUPO)>=20 and modo!=Tipo.REBOTE:
        return
    var d := Vector3(rumbo.x,0,rumbo.z).normalized()
    if d.is_zero_approx(): d=Vector3.RIGHT
    var nodo = new()
    nodo.tipo=modo
    nodo.element=ELEMENTOS.find(el)
    mundo.add_child(nodo)
    nodo.add_to_group(GRUPO)
    nodo.global_transform=Transform3D(Basis(d,Vector3.UP,d.cross(Vector3.UP)),p)
    var c := Terreno3D.celda_de(p)
    var piso := Terreno3D.y_pies(c) if Terreno3D.en_mapa(c) else p.y
    nodo.suelo=clampf(piso-p.y,-3.0,0.0)
    nodo.salida=nodo.global_basis.inverse()*reflejo
    nodo.iniciar()

static func haz(mundo: Node, el: String, datos: Dictionary, sostenido: bool) -> void:
    if not el in ELEMENTOS:return
    var vistos: Array[Vector3]=[]
    var dir: Vector3=datos.hasta-datos.desde
    for ch in datos.get("choques",[]):
        var p: Vector3=ch.punto
        var repetido:=false
        for previo in vistos:
            if previo.distance_squared_to(p)<0.04:repetido=true
        if repetido:continue
        vistos.append(p)
        emitir(mundo,el,p,dir,Tipo.SOSTENIDO if sostenido else Tipo.HAZ)
        if vistos.size()>=5:break

func iniciar():
    rng.seed=720+element+tipo*3
    var pt=Vector3.ZERO
    if tipo==Tipo.REBOTE:
        var hot=["ffbc39","b1faff","ffc477"][element]
        var tone=["ff5314","16aace","a26035"][element]
        var core=orb(self,hot,1.9 if element==0 else 0.6)
        var lip=orb(self,tone,0.83 if element==0 else 0.14,0.80)
        core.position.x=0.071
        lip.position.x=0.032
        core.scale=Vector3(0.09,0.21,0.11)*1.14
        lip.scale=Vector3(0.065,0.36 if element!=2 else 0.13,0.21)*1.14
        var fade=create_tween().set_parallel(true)
        for obj_fx in [core,lip]:
            fade.tween_property(obj_fx,"scale",Vector3.ONE*0.001,0.095)
        if element==0:
            var glow=OmniLight3D.new()
            add_child(glow)
            glow.light_color=Color(tone)
            glow.light_energy=1.6
            glow.omni_range=1.03
            glow.position.x=0.25
            fade.tween_property(glow,"light_energy",0.0,0.095)
        scatter(pt,3 if element==2 else 4,1.0,true)
        return
    if element==2:
        if tipo!=Tipo.FIJO:
            pt.y=suelo+0.07
            fracture()
        else:
            for side in [-1,1]:
                var a=Vector3.ZERO
                for j in 4:
                    var z=a+Vector3(0,0.107*side,rng.randf_range(-0.15,0.14))
                    rod(self,a,z,0.021,"4d2e20")
                    a=z
    if element==1:
        if tipo==Tipo.FIJO:
            ring(pt,1.42,Vector3.LEFT,0.44)
        elif tipo!=Tipo.SOSTENIDO:
            ring(Vector3(0,suelo+0.038,0),1.85,Vector3.UP,0.59)
        if tipo==Tipo.HAZ or tipo==Tipo.SOSTENIDO:
            ring(pt,0.82,Vector3.LEFT,0.20)
    if tipo!=Tipo.SOSTENIDO:
        firma(pt)
    scatter(pt,6 if tipo==Tipo.SOSTENIDO else 26,-1.0 if tipo==Tipo.FIJO or element==1 else 1.0)
    var tw=create_tween()
    for i in 3:
        tw.tween_interval(0.075)
        tw.tween_callback(pulso.bind(i,pt))

func pulso(i,pt):
    if element==0:
        for lado in [-1,1]:
            scatter(pt+Vector3(0,rng.randf_range(-0.12,0.12),0.27*lado),3,1.0,true)
    elif element==1:
        if tipo==Tipo.FIJO:
            ring(pt,1.42,Vector3.LEFT,0.44)
            scatter(pt,4,-1.7,true)
        elif tipo==Tipo.MOVIL:
            for lado in [-1,1]:scatter(pt+Vector3(0,0,lado*(0.2+i*0.18)),6,0.66)
        else:scatter(pt,5,-0.75,true)
    elif tipo==Tipo.SOSTENIDO:scatter(pt,3,0.5,true)

func _process(dt):
    clk+=dt
    if clk> (0.32 if tipo==Tipo.REBOTE else 1.18):
        queue_free()
        return
    drift(dt)
    for j in range(rings.size()-1,-1,-1):
        var a=rings[j]
        var f=(clk-a[1])/a[2]
        if f>=1:
            a[0].queue_free()
            rings.remove_at(j)
        else:
            var r=a[3]*(0.12+0.88*f)
            a[0].scale=Vector3(r,0.5,r)
            a[0].transparency=smoothstep(0.4,1.0,f)

func mat(hex,glow=0.0,opacity=1.0):
    var id=str(hex,glow,opacity)
    if not mats.has(id):
        var m=StandardMaterial3D.new()
        m.albedo_color=Color(hex,opacity)
        m.roughness=0.86
        if glow>0:
            m.emission_enabled=true
            m.emission=Color(hex)
            m.emission_energy_multiplier=glow
        if opacity<1:
            m.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
            m.cull_mode=BaseMaterial3D.CULL_DISABLED
        mats[id]=m
    return mats[id]

func obj(p,mesh,hue,glow=0.0,alpha=1.0):
    var n=MeshInstance3D.new()
    p.add_child(n)
    n.mesh=mesh
    n.material_override=mat(hue,glow,alpha)
    if glow>0 or alpha<1:n.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    return n

func rod(p,a,z,r,hue,glow=0.0):
    var m=CylinderMesh.new()
    m.radial_segments=6
    m.height=a.distance_to(z)
    m.top_radius=r
    m.bottom_radius=r
    var u=obj(p,m,hue,glow)
    u.position=(a+z)*0.5
    u.quaternion=Quaternion(Vector3.UP,(z-a).normalized())
    return u

func orb(p,hue,glow=0.0,alpha=1.0):
    var m=SphereMesh.new()
    m.radial_segments=10
    m.rings=5
    return obj(p,m,hue,glow,alpha)

func stone(p,spike=false):
    var m=CylinderMesh.new()
    m.radial_segments=5
    m.rings=0
    m.height=1.0
    m.top_radius=0.025 if spike else 0.43
    m.bottom_radius=0.53
    var q=obj(p,m,"b67d50")
    if not mats.has("stone"):mats["stone"]=TierraToy.material_roca()
    q.material_override=mats["stone"]
    q.rotation.y=rng.randf_range(-0.2,0.2)
    return q

func ring(at,r,normal,ttl):
    var mesh=TorusMesh.new()
    mesh.inner_radius=0.47 if normal==Vector3.UP else 0.455
    mesh.outer_radius=0.50
    mesh.rings=32
    mesh.ring_segments=5
    var u=obj(self,mesh,"92e8fa",0.45,0.68)
    if tipo==Tipo.FIJO:
        u.material_override=u.material_override.duplicate()
        u.material_override.render_priority=15
        u.material_override.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
    u.position=at
    u.quaternion=Quaternion(Vector3.UP,normal)
    u.scale=Vector3.ONE*0.02
    rings.append([u,clk,ttl,r])

func fracture():
    var root_crack=Node3D.new()
    self.add_child(root_crack)
    root_crack.position=Vector3(0,suelo+0.029,0)
    for i in 6:
        var p=Vector3.ZERO
        var angle=i*TAU/6+rng.randf_range(-0.2,0.2)
        for j in 4:
            var v=Vector3(cos(angle),0,sin(angle))
            var end=p+v*rng.randf_range(0.13,0.22)
            rod(root_crack,p,end,0.036-j*0.007,"472619")
            if j==2:rod(root_crack,p,p+v.rotated(Vector3.UP,0.74)*0.19,0.012,"512a17")
            p=end
            angle+=rng.randf_range(-0.63,0.63)
    root_crack.scale=Vector3.ONE*0.1
    var tw=create_tween()
    tw.tween_property(root_crack,"scale",Vector3.ONE,0.085)
    tw.tween_interval(0.20 if tipo==Tipo.SOSTENIDO else 0.53)
    tw.tween_property(root_crack,"scale",Vector3.ONE*0.01,0.21)
    tw.tween_callback(root_crack.queue_free)

func scatter(pos,count,side=1.0,small=false):
    for i in count:
        var q
        var size=rng.randf_range(0.032,0.085)*(0.65 if small else 1.0)
        var v=Vector3(rng.randf_range(0.36,2.1)*side,rng.randf_range(0.6,2.4),rng.randf_range(-2.2,2.2))
        if element==2:
            q=stone(self)
            size*=2.45
        elif element==0:
            q=orb(self,["ffb128","ff5705"][rng.randi_range(0,1)],1.4)
            size*=0.95
        else:q=orb(self,["79d7ff","c0faff"][rng.randi_range(0,1)],0.42,0.89)
        if element==1 and tipo>=Tipo.FIJO:
            q.material_override.render_priority=12
            if tipo==Tipo.FIJO:v.x-=1.15
        if element==0:
            v.y+=0.7
            v.z*=1.32
        if tipo==Tipo.REBOTE:
            v=Vector3(1.48,rng.randf_range(-0.15,1.1),rng.randf_range(1.1,2.4)*(-1 if salida.z<0 else 1))
            size=rng.randf_range(0.78,1.17)*[0.031,0.052,0.123][element]*1.14
        q.position=pos
        q.scale=Vector3.ONE*size
        motes.append([q,v,size,clk,0.24 if tipo==Tipo.REBOTE else rng.randf_range(0.42,0.86)])

func drift(dt):
    for i in range(motes.size()-1,-1,-1):
        var a=motes[i]
        var age=clk-a[3]
        var q=a[0]
        if age>a[4]:
            q.queue_free()
            motes.remove_at(i)
            continue
        a[1].y-=dt*(1.9 if element==0 else 10.1)
        q.position+=a[1]*dt
        if q.position.y<(suelo+0.043):
            q.position.y=(suelo+0.043)
            a[1]*=Vector3(0.73,-0.23,0.73)
        else:q.rotation.z+=dt*6.0
        if element==0:q.quaternion=Quaternion(Vector3.UP,a[1].normalized())
        q.scale=Vector3(1,[2.65,1.52,1.0][element],1)*a[2]*(1.0-smoothstep(a[4]*0.6,a[4],age))
# Siluetas de contacto. Reutiliza el material y no altera el azar de los fragmentos.
func firma(pt):
    var espera=create_tween().set_parallel(true)
    var semilla=rng.state
    for i in (3 if element!=1 else 6):
        var eje=Vector3.RIGHT.rotated(Vector3.UP,i*TAU/(6.0 if element==1 else 3.0))
        var pieza
        var escala
        var fin
        if element==0:
            var punta=CylinderMesh.new()
            punta.radial_segments=6
            punta.top_radius=0.0
            punta.bottom_radius=0.5
            punta.height=1.0
            pieza=obj(self,punta,"ff8b21" if i else "ffda63",1.3)
            escala=Vector3(.28,.92 if i==0 else .60,.27)
            fin=pt+eje*.24+Vector3.UP*(.60 if i==0 else .41)
        elif element==1:
            pieza=orb(self,"bcf7ff",.42,.84)
            escala=Vector3(.13,.36,.13)
            fin=pt+eje*.59+Vector3.UP*.36
        else:
            pieza=stone(self)
            pieza.mesh.top_radius=[.17,.29,.12][i]
            pieza.mesh.radial_segments=4+i
            escala=Vector3([.67,.51,.73][i],.44 if i else .63,[.46,.69,.52][i])
            fin=pt+eje*.32+Vector3.UP*.17
        pieza.position=pt+eje*.09
        pieza.rotation=Vector3(eje.z,0,-eje.x)*(.75 if element==1 else .27)
        if element==2:
            pieza.rotate_y(.39+i*1.1)
            pieza.rotate_z([-.34,.48,-.17][i])
        pieza.scale=Vector3.ONE*.015
        espera.tween_property(pieza,"position",fin,.14).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
        espera.tween_property(pieza,"scale",escala,.10)
        espera.tween_property(pieza,"scale",Vector3.ONE*.001,.21).set_delay(.14)
        if element!=0:
            espera.tween_property(pieza,"position",fin+eje*.16+Vector3.DOWN*.39,.20).set_delay(.14)
    rng.state=semilla
