extends Node3D
## Tejido vivo del puente de zarcillos. Las guías y las hojas usan el eje
## local -Z. La longitud de diseño corresponde a tres casillas.
const LONGITUD := 6.9
const INICIO := -1.66
const FIN := LONGITUD + 1.10
var guias: Array[MeshInstance3D] = []
var secciones: int
var lateral: float
var paso: float
var abanico: float

func preparar(tramos: Array, ancho: float, altura: float, signo: float) -> void:
    secciones = tramos.size()
    lateral = signo
    paso = ancho
    abanico = minf(paso, LONGITUD / secciones)
    var d: Vector3 = tramos[0].dir
    var origen: Vector3 = tramos[0].centro - d * ancho * 0.5
    origen.y = altura
    var eje := Vector3(-d.z, 0.0, d.x)
    transform = Transform3D(Basis(eje * signo, Vector3.UP, -d * (secciones * paso / LONGITUD)), origen)
    materiales()
    for i in secciones:
        tejido(tramos[i].cuerpo, i)
    for j in 7:
        var g := MeshInstance3D.new()
        g.name = "guia_%d" % j
        g.visible = false
        g.material_override = nuevo
        add_child(g)
        guias.append(g)
    crear_brotes(self, 0.0)
    abrir(0.0)

func avanzar(av: float) -> void:
    fibras.set_shader_parameter("frente", av)
    for j in guias.size():
        rama(j, av, 0.0)

func brotar(animar: bool) -> void:
    if animar:
        create_tween().tween_method(abrir, 0.0, 83.0, 1.55)
    else:
        abrir(83.0)

# Las puntas comparten el perfil de las fibras fijas en la zona de unión.
func rama(j,av,y):
    var g=guias[j]
    var lado=[-.69,-.5,-.25,0.,.25,.5,.69][j]
    var largo=minf(6.91,av+[1.33,.91,1.58,.74,1.22,1.06,1.65][j])
    var start=maxf(0.,av-.27)
    g.visible=largo>start+.04
    if not g.visible: return
    var pts=PackedVector3Array()
    for k in 34:
        var s=lerpf(start,largo,k/33.)
        var w=smoothstep(av-.38,av+.9,s)*smoothstep(0.,.8,s)*(1.-smoothstep(6.1,6.91,s))
        var phi=s*3.35+j*2.4
        var h=w*(.29+.17*sin(phi)+.23*smoothstep(largo-.48,largo,s))
        var x=lerpf(.8+.06*(j-3),lado,1.-pow(maxf(0.,1.-s/abanico),1.8))+w*(.16*cos(phi)+.14*lado)
        var wbase=smoothstep(.55,1.98,s)*(1.-smoothstep(6.3,6.9,s))
        var lat=wbase*(.081*sin(s*3.6+1.6*j)+.045*sin(5.41*s+j*3.5))
        var hy=wbase*(.056*sin(8.9*s+j*2.35)+.022*cos(4.25*s-j))
        if j in [0,6]:
            lat*=.38
            hy*=.34
        var px=lerpf(.8+.06*(j-3),lado,1.-pow(maxf(0.,1.-s/abanico),1.8))
        pts.append(Vector3(px+lat,y+hy,-s).lerp(Vector3(x,y+h,-s),smoothstep(av-.04,av+.65,s)))
    var fase=[.48,3.8,1.96,5.51,2.7,.12,4.39][j]
    var flex=sin(av*[1.49,.94,1.76,1.03,1.28,1.91,1.11][j]+fase)
    var apertura=smoothstep(.24,1.16+.31*sin(fase),largo)*(1.-smoothstep(5.78+.29*cos(fase),6.88,largo))
    var radio=[.19,.13,.159,.124,.134,.119,.205][j]*apertura*(1.+.085*flex)
    if radio>.005:
        var eje=(pts[-1]-pts[-3]).normalized()
        var normal=Vector3.UP
        normal=(normal-normal.dot(eje)*eje).normalized()
        var giro=[-.37,1.24,.23,-1.7,-.92,.87,.39][j]+.34*flex
        var tope=([4.32,2.04,5.17,1.55,3.49,2.9,4.58][j]+.82*flex+.36*cos(av*2.52-fase))*apertura
        for n in range(1,29):
            var u=(n-.5)/28.
            var a=tope*u*(.66+.34*u)+.14*sin(PI*u)*flex*apertura
            var plano=normal.rotated(eje,giro+.43*sin(fase+2.7*u)*u)
            var paso=radio*(1.-.63*u)*tope/28.
            pts.append(pts[-1]+(cos(a)*eje+sin(a)*plano)*paso)
    var tray=[]
    var radio_base=[.109,.061,.071,.047,.063,.058,.108][j]
    for k in pts.size():
        var s=-pts[k].z
        var wbase=smoothstep(.55,1.98,s)*(1.-smoothstep(6.3,6.9,s))
        var r=lerpf(.046,radio_base*(1.+wbase*(.145*sin(s*5.12+j*4.)+.08*cos(13.*s+j))),smoothstep(.0,1.2,s))
        var v=k/float(pts.size()-1)

        tray.append([pts[k],lerpf(r,.011,pow(v,1.68)),v,.26+.26*(j%3)])
    st=SurfaceTool.new()
    st.begin(Mesh.PRIMITIVE_TRIANGLES)
    total=0
    fibra(tray)
    g.mesh=st.commit()


var plantas=[]
func crear_brotes(m,y):
    var hoja=SurfaceTool.new()
    hoja.begin(Mesh.PRIMITIVE_TRIANGLES)
    for k in 9:
        for lado in [-1,1]:
            for uv in [[0,0],[1,0],[1,1],[0,0],[1,1],[0,1]]:
                var t=(k+uv[0])/9.
                var ancho=pow(maxf(0.,sin(t*PI)),.78)
                var color=Color("244b20").lerp(Color("62944a"),t)
                if uv[1]==0: color=color.lightened(.065)
                elif lado<0: color=color.darkened(.13)
                hoja.set_color(color)
                hoja.add_vertex(Vector3(.11*lado*uv[1]*ancho,.36*t,.08*ancho-.045*uv[1]*ancho-.034*t))
    hoja.generate_normals()
    var mesh=hoja.commit()
    var mat=StandardMaterial3D.new()
    mat.cull_mode=BaseMaterial3D.CULL_DISABLED
    mat.vertex_color_use_as_albedo=true
    mat.roughness=.84
    mat.backlight_enabled=true
    mat.backlight=Color("37562c")
    mesh.surface_set_material(0,mat)
    var tallomat=StandardMaterial3D.new()
    tallomat.albedo_color=Color("628d48")
    for j in 10:
        var lado=1. if j%2==0 else -1.
        var s=[1.43,2.03,2.59,3.54,3.95,4.27,5.25,5.79,6.32,6.65][j]
        var base=Node3D.new()
        m.add_child(base)
        base.position=Vector3(lerpf(.8+.18*lado,.69*lado,1.-pow(maxf(0.,1.-s/abanico),1.8)),y+.052,-s)
        base.rotation.y=1.1*lado+.57*sin(j*4.)
        var stem=MeshInstance3D.new()
        base.add_child(stem)
        var zm=ZarcilloMalla.new()
        zm.tubo(PackedVector3Array([Vector3.ZERO,Vector3(0,.09,.04),Vector3(.02,.19,.055)]),.024,.012,7,true)
        stem.mesh=zm.malla()
        stem.material_override=tallomat
        var pares=[]
        for k in 3:
            var h=MeshInstance3D.new()
            base.add_child(h)
            h.mesh=mesh
            h.position=Vector3(.012,.13+k*.026,.048)
            h.rotation.y=k*2.25
            pares.append(h)
        plantas.append([base,pares,.63+.34*(.5+.5*cos(j*2.7)),j*4+int(4*sin(j*4.))])
func abrir(i):
    for p in plantas:
        var t=float(i-p[3])
        p[0].visible=t>0.
        if t<=0.: continue
        p[0].scale=Vector3.ONE*p[2]*smoothstep(0.,24.,t)
        for k in 3:
            var h=p[1][k]
            var u=smoothstep(3.+k*3.,30.+k*4.,t)
            h.rotation.x=.1+u*(1.17-.23*k)+.16*sin(u*PI)+.028*sin(t*.12+k)
            h.scale=Vector3(.28+.72*u,.52+.48*u,1.)*(1.-k*.12)

var fibras=ShaderMaterial.new()
var st=SurfaceTool.new()
func materiales():
    fibras.shader=Shader.new()
    fibras.shader.code="""
shader_type spatial;
render_mode cull_disabled;
uniform float frente=-2.;
uniform bool punta=false;
void fragment(){
    float distancia=frente-UV2.x;
    if(!punta && distancia<0.) discard;
    float t=UV.x;
    float a=UV.y*6.2831853;
    float veta=a+0.22*sin(4.5*t+sin(a*2.))+0.09*sin(11.*t+a*3.)+.32*t;
    float n=.5+.24*sin(veta*3.+t)+.16*sin(veta*7.+sin(t*5.))+.1*cos(veta*12.+t*4.);
    float fibra=smoothstep(.22,.68,n);
    float musgo=clamp(UV2.y+.12*sin(5.*t+a)+.23*fibra,0.,1.);
    vec3 base=mix(vec3(.103,.051,.021),vec3(.195,.32,.052),musgo);
    base*=.69+.38*fibra+.19*smoothstep(.65,.84,n);
    base+=vec3(.061,.053,.019)*smoothstep(.76,.87,n);
    float b=punta ? 1. : 1.-smoothstep(.0,1.08,distancia);
    ALBEDO=mix(base,vec3(.205,.31,.053)*(.84+.21*fibra),.46*b);
    EMISSION=vec3(.009,.017,.001)*b;
    if(punta){
        float brote=smoothstep(.11,.88,UV2.x+.057*(n-.5));
        ALBEDO=mix(ALBEDO,vec3(.285,.43,.073)*(.91+.14*fibra),brote);
        EMISSION+=vec3(.013,.023,.002)*brote;
    }
    ROUGHNESS=punta ? .84 : .89;
    SPECULAR=.26;
}
"""
    nuevo.shader = fibras.shader
    nuevo.set_shader_parameter("punta", true)

# Cada tramo conserva su malla, nombre y tamaño para la carga y los eventos de suelo.
func tejido(m: Node3D, tramo: int) -> void:
    var desde := LONGITUD * tramo / secciones
    var hasta := LONGITUD * (tramo+1) / secciones
    var alt := 0.09
    st = SurfaceTool.new()
    total = 0
    st.begin(Mesh.PRIMITIVE_TRIANGLES)
    for j in 7:
        var pts=[]
        for k in MUESTRAS + 1:
            var s=lerpf(desde,hasta,float(k)/MUESTRAS)
            var x=lerpf(.8+.06*(j-3),[-.69,-.5,-.25,0.,.25,.5,.69][j],1.-pow(maxf(0.,1.-s/abanico),1.8))
            var w=smoothstep(.55,1.98,s)*(1.-smoothstep(6.3,6.9,s))
            var lat=w*(.081*sin(s*3.6+1.6*j)+.045*sin(5.41*s+j*3.5))
            var h=w*(.056*sin(8.9*s+j*2.35)+.022*cos(4.25*s-j))
            var r=[.109,.061,.071,.047,.063,.058,.108][j]
            if j in [0,6]:
                lat*=.38
                h*=.34
            r*=1.+w*(.145*sin(s*5.12+j*4.)+.08*cos(13.*s+j))
            pts.append([Vector3(x+lat,alt+h,-s),lerpf(.046,r,smoothstep(.0,1.2,s)),s-.12*sin(j*2.6+s*2.4),.26+.26*(j%3)])
            if j == 0 or j == 6:
                _registrar_borde(tramo, k, j, pts[-1][0], pts[-1][1])
        fibra(pts, tramo)
    for j in 17:
        var s=[1.29,1.66,1.96,2.38,2.69,2.98,3.39,3.62,4.05,4.42,4.69,5.08,5.35,5.72,6.04,6.35,6.71][j]
        if s<desde or s>=hasta: continue
        var lado=1. if j%2==0 else -1.
        var pts=[]
        for k in 49:
            var u=k/48.
            var a=1.-pow(maxf(0.,1.-s/abanico),1.8)
            var x=lerpf(.8,.0,a)+(.68-.51*(1.-a))*lado*(1.-2.*u)
            var d=s+sin(u*PI)*(.204*sin(5.6*j+u*3.8)+.052*sin(u*8.+j))+.125*lado*(u-.5)
            var h=.056*sin(u*PI*5.+j*2.78)*sin(PI*u)+.022*sin(PI*u*7.)
            pts.append([Vector3(x,alt+h,-d),(.048+.012*sin(2.4*j))*(1.16-.37*u),s+.14+u*.58,.32+.33*cos(j*2.65)])
        fibra(pts, tramo)
        if j in [2,5,7,10,13,15]:
            var cola=[]
            for k in 30:
                var u=k/29.
                var p=pts[18][0].lerp(pts[48][0]+Vector3(0,0,-.31),u)
                p.y+=.075*sin(u*TAU)
                p.z-=.09*sin(PI*u)
                cola.append([p,.034-.015*u,s+.43+.62*u,.67])
            fibra(cola, tramo)
    var g=MeshInstance3D.new()
    g.mesh=st.commit()
    g.name="arranque" if tramo==0 else "tejido"
    g.material_override=fibras
    m.add_child(g)
var total=0
func fibra(pts, tramo: int = -1):
    var first=total
    total+=13*pts.size()
    var largo=0.
    for k in pts.size():
        var p=pts[k][0]
        if k>0: largo+=p.distance_to(pts[k-1][0])
        var dir=(pts[mini(k+1,pts.size()-1)][0]-pts[maxi(0,k-1)][0]).normalized()
        var lat=dir.cross(Vector3.UP).normalized()
        var up=lat.cross(dir)
        for a in 13:
            var f=TAU*a/12.
            var n=lat*cos(f)+up*sin(f)
            var pos=p+n*pts[k][1]*(1.+.055*sin(4.*f+2.7*largo))
            if tramo>=0:
                pos=Vector3(clampf(-pos.z*secciones*paso/LONGITUD-(tramo+.5)*paso,-paso*.5,paso*.5),pos.y,pos.x*lateral)
                n=Vector3(-n.z,n.y,n.x*lateral)
            st.set_normal(n)
            st.set_uv(Vector2(largo,a/12.))
            st.set_uv2(Vector2(pts[k][2],pts[k][3]))
            st.add_vertex(pos)
            if k>0 and a>0:
                var idx=first+k*13+a
                for d in [-14,-13,-1,-1,-13,0]: st.add_index(idx+d)
var nuevo=ShaderMaterial.new()



# Perfil local del tablero. Cada muestra usa los mismos centros y radios
# que la malla, antes del reflejo lateral y del escalado longitudinal.
const MUESTRAS := 80
const MARGEN_PIE := 0.105
var perfil: Array[Vector3] = []

func _registrar_borde(tramo: int, k: int, j: int, punto: Vector3, radio: float) -> void:
    var i := tramo * MUESTRAS + k
    if j == 0:
        if i == perfil.size():
            perfil.append(Vector3(punto.x - radio, 0.0, punto.y + radio))
    elif j == 6:
        perfil[i].y = punto.x + radio
        perfil[i].z = maxf(perfil[i].z, punto.y + radio)

func limites(s: float) -> Vector3:
    var t := clampf(s / paso * MUESTRAS, 0.0, perfil.size()-1.0)
    var i := mini(floori(t), perfil.size()-2)
    var par := perfil[i].lerp(perfil[i+1], t-i)
    par.x += MARGEN_PIE
    par.y -= MARGEN_PIE
    return par

func _local(p: Vector3) -> Vector2:
    var b := global_transform.basis
    var d := p - global_position
    return Vector2(d.dot(b.x.normalized()), -d.dot(b.z.normalized()))

func _franja(s: float) -> Vector2:
    var par := limites(s)
    if s < 0.0:
        # El margen se abre sobre la orilla para encarar el nudo antes del agua.
        par.x += s * 1.48
        par.y -= s * 0.63
    return Vector2(par.x, par.y)

func ajustar_paso(p: Vector3, intento: Vector3) -> Vector3:
    var a := _local(p)
    var b := _local(p + intento)
    var largo := paso * secciones
    var radio := paso * 0.5
    if b.y < -radio or b.y >= largo or absf(a.x) > radio + 0.001:
        return intento
    if b.y < 0.0 and b.y <= a.y:
        return intento
    if a.y < 0.0 and absf(b.x) > radio:
        return intento
    var rango := _franja(b.y)
    var x := clampf(b.x, rango.x, rango.y)
    var giro := b.y - a.y
    # Sigue el cambio del eje al abrirse las raíces, sin arrastrar a quien se detiene.
    if a.y >= 0.0 and a.y < paso and b.y >= 0.0 and absf(giro) > 0.00001:
        var anterior := _franja(a.y)
        var curva := (rango.x+rango.y-anterior.x-anterior.y)*0.5
        x = clampf(b.x+curva, rango.x, rango.y)
    if is_equal_approx(x,b.x):
        return intento
    var avance := Vector2(x-a.x, giro)
    var maximo := a.distance_to(b)
    if avance.length() > maximo:
        # Si la trayectoria llega de lado, deslizar hacia la boca sin saltar
        # al punto de apoyo ni ganar velocidad en diagonal.
        var borde := _franja(a.y)
        var fuera := a.x < borde.x-0.0001 or a.x > borde.y+0.0001
        if fuera and a.y < 0.0:
            avance = Vector2(signf(avance.x)*maximo, 0.0)
        else:
            avance = avance.limit_length(maximo)
    var fin := a + avance
    if fin.y >= 0.0 and fin.y < largo:
        var valido := _franja(fin.y)
        fin.x = clampf(fin.x, valido.x, valido.y)
        if fin.distance_to(a) > maximo + 0.0002:
            # Una posición anterior fuera del perfil solo puede corregirse poco a poco.
            fin = a + Vector2(signf(fin.x-a.x)*maximo, 0.0)
    var ejes := global_transform.basis
    var salida := ejes.x.normalized()*(fin.x-a.x)-ejes.z.normalized()*(fin.y-a.y)
    salida.y = intento.y
    return salida

func altura_apoyo(p: Vector3, suelo: float) -> float:
    var a := _local(p)
    if a.y < 0.0 or a.y >= paso or absf(a.x)>paso*0.5:
        return suelo
    var apoyo := limites(a.y)
    if a.x < apoyo.x-0.002 or a.x > apoyo.y+0.002:
        return suelo
    var y := global_position.y - 0.09 + apoyo.z
    return lerpf(y, suelo, smoothstep(0.1, paso*0.74, a.y))
