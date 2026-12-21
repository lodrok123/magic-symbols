extends "res://laboratorios/ruinas_rebote.gd"
## Restos del antiguo camino. La fábrica y las plantas usan el mismo
## sistema de coordenadas. Cada paño se apoya en casillas cerradas.
var hojas := SurfaceTool.new()
var vegetacion := 0
var piedras := 0
const OSCURO := Color(.022,.067,.028)
const BROTE := Color(.229,.346,.044)
const HOJA := """
shader_type spatial;
render_mode cull_disabled;
varying float env;
void vertex(){
	vec3 p = (MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	env = .83+.17*sin(p.x*3.1+p.z*1.72+p.y);
	VERTEX.x += .018*COLOR.a*sin(1.43*TIME+dot(p.xz,vec2(.55,.41)));
}
void fragment(){
	if(!FRONT_FACING){ NORMAL = -NORMAL; }
	ALBEDO = COLOR.rgb*env;
	ROUGHNESS = .92;
	EMISSION = COLOR.rgb*.12;
}
"""
func _tri(a:Vector3,b:Vector3,c:Vector3,tono:Color) -> void:
	var n := (c-a).cross(b-a).normalized()
	for pt in [a,b,c]:
		hojas.set_normal(tr.basis*n)
		hojas.set_color(tono)
		hojas.add_vertex(tr*pt)
	vegetacion += 1

func _hoja(base:Vector3,punta:Vector3,ala:Vector3,tono:Color) -> void:
	var inf := base.lerp(punta,.36)
	var lomo := inf + Vector3(.0,.022,.018)
	_tri(base,inf+ala,lomo,tono)
	_tri(lomo,inf+ala,punta,tono)
	var sombra := tono.darkened(.24)
	_tri(base,lomo,inf-ala,sombra)
	_tri(lomo,punta,inf-ala,sombra)

func _helecho(p:Vector3,k:float) -> void:
	for rama in 9:
		var az := rama*2.4+rng.randf_range(-.23,.23)
		var d := Vector3(cos(az),0,sin(az))
		var lado := d.cross(Vector3.UP)
		var largo := k*rng.randf_range(.44,.9)
		var h := k*rng.randf_range(.31,.77)
		var ultimo := p
		for i in range(1,9):
			var t := i/8.
			var eje := p+d*largo*t+Vector3.UP*h*(2.85*t-2.37*t*t)
			var col := OSCURO.lerp(BROTE,.24+.54*t)
			_tri(ultimo-lado*.014,eje,ultimo+lado*.014,col)
			for s in [-1.,1.]:
				var w := sin(t*2.8)*largo
				_hoja(eje,eje+(lado*s*.29+d*.16+Vector3.UP*.11)*w,d*w*.075,col)
			ultimo = eje

# La hiedra nace en la junta superior y sigue la cara, ramificándose al caer.
func _guia(p:Vector3,largo:float,ancho:float) -> void:
	var fase := rng.randf()*6.
	var previo := p
	var pasos := maxi(4,ceili(largo/.095))
	for i in range(1,pasos+1):
		var t := float(i)/pasos
		var ramal := p+Vector3(.095*sin(fase+4.5*t),-largo*t,.043*t+.012*sin(9.*t))
		var k := ancho*rng.randf_range(.72,1.19)*(1.-.48*t)
		var s := 1. if i%2==0 else -1.
		_tri(previo-Vector3.RIGHT*.018,ramal,previo+Vector3.RIGHT*.018,OSCURO)
		_hoja(ramal,ramal+Vector3(s*.82,-1.08,.44)*k,Vector3(.57,s*.38,0.)*k,OSCURO.lerp(BROTE,rng.randf_range(.21,.76)-.12*t))
		previo = ramal

func _tapete(p:Vector3,radio:float) -> void:
	for i in 16:
		var a := rng.randf()*TAU
		var d := Vector3(cos(a),0,sin(a))
		var b := p+d*rng.randf_range(.01,.65)*radio
		var w := rng.randf_range(.07,.17)
		_hoja(b,b+d*w+Vector3.UP*w*.83,d.cross(Vector3.UP)*w*.55,OSCURO.lerp(BROTE,rng.randf_range(.18,.86)))

# Raíz de sección irregular, sobre el canto del muro y con ramificaciones.
func _raiz(inicio:Vector3,fin:Vector3,r:float) -> void:
	var anterior := inicio
	var tono := Color(.134,.079,.038)
	for i in range(1,10):
		var t := i/9.
		var punto := inicio.lerp(fin,t)+Vector3(.115*sin(8.*t),.043*cos(t*8.),.039*sin(12.*t))
		var eje := (punto-anterior).normalized()
		var lado := eje.cross(Vector3.BACK).normalized()
		var arriba := eje.cross(lado)
		for j in 6:
			var a := TAU*j/6.
			var b := TAU*(j+1)/6.
			var da := (lado*cos(a)+arriba*sin(a))*r
			var db := (lado*cos(b)+arriba*sin(b))*r
			_cara(anterior+da*(1.18-t),anterior+db*(1.18-t),punto+db*(1.07-t),punto+da*(1.07-t),tono)
		anterior = punto

func _inicio(semilla:int) -> void:
	rng.seed = 12398+semilla
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	hojas.begin(Mesh.PRIMITIVE_TRIANGLES)

func _cerrar() -> void:
	for parte in [0,1]:
		var mi := MeshInstance3D.new()
		mi.mesh = st.commit() if parte==0 else hojas.commit()
		var mat := ShaderMaterial.new()
		mat.shader = Shader.new()
		mat.shader.code = MATERIAL if parte==0 else HOJA
		mi.material_override = mat
		if parte==1:
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)
	st.clear()
	hojas.clear()

# Hiladas incompletas: una unidad es un sillar, no una celda.
func banco(alturas:Array,semilla:int) -> void:
	_inicio(semilla)
	for i in alturas.size():
		var x := (i-(alturas.size()-1)*.5)*.84
		var h:float = alturas[i]*.39
		var profundo := rng.randf_range(.69,.86)
		for j in alturas[i]:
			var r := rng.randf_range(-.028,.028)
			var cara := Vector3(x+r,j*.39+.164,r)
			_bloque(cara,Vector3(.824,.393,profundo),GRIS.lerp(OSCURA,rng.randf_range(.0,.57)),r,r*.71)
			piedras += 1
		var p := Vector3(x,h,.06)
		_bloque(p,Vector3(.858,.162,profundo+.15),GRIS.lerp(CLARA,.21),.01,.036*sin(i))
		# La costra de musgo se interrumpe en los cantos expuestos.
		for k in rng.randi_range(2,5):
			var q := p+Vector3(rng.randf_range(-.32,.32),.077,rng.randf_range(-.24,.27))
			_bloque(q,Vector3(rng.randf_range(.21,.46),rng.randf_range(.052,.13),.35),Color(.071,.122,.025),rng.randf_range(-.41,.4))
			_tapete(q+Vector3.UP*.031,.21)
		if i%3==semilla%3:
			_helecho(p+Vector3.UP*.09,rng.randf_range(.65,1.04))
		if alturas[i]>=2 and rng.randf()<.82:
			for k in rng.randi_range(3,6):
				_guia(Vector3(x+rng.randf_range(-.29,.29),h+.085,profundo*.5+.14),h*rng.randf_range(.31,.92),.197)
		if i==alturas.size()/2:
			var cuello := Vector3(x,h+.1,.51)
			_raiz(cuello,Vector3(x-.73,.0,.68),.135)
			_raiz(cuello,Vector3(x+.51,.05,.57),.085)
			_helecho(Vector3(x-.31,.01,.58),.67)
		for k in 3:
			var t := rng.randf_range(.09,.27)
			_bloque(Vector3(x+rng.randf_range(-.31,.31),.03,rng.randf_range(.51,.73)),Vector3(t,.83*t,t*1.45),GRIS,rng.randf()*PI,.26)
	_cerrar()

# Recubre una cornisa ya existente. Los huecos se dejan sin follaje.
func cornisa(h:float,largo:float,frente:float,semilla:int) -> void:
	_inicio(semilla)
	for i in ceili(largo/.37):
		var x := -.5*largo+.18+i*.37
		var p := Vector3(x,h,0.)
		_bloque(p,Vector3(.41,.14,frente*2.+.14),Color(.079,.118,.028),.045,.066*sin(i))
		_tapete(p+Vector3.UP*.053,.29)
		if i%4==0:
			_helecho(p,.71)
		if sin(float(semilla+i)*.76)>.0:
			for k in 3:
				_guia(p+Vector3(k*.118-.11,.058,frente+.08),rng.randf_range(.31,.81)*minf(h,1.65),.18)
	_cerrar()

# Nudos secos de una trenza. El seto original conserva el fuego.
func zarzal(indice:int,total:int) -> void:
	_inicio(751+indice+71*total)
	var medio := Terreno3D.casilla*.5
	for rama in 6:
		var fase := rama*TAU/6.
		var radio := .09+.055*sin(fase)+.038
		var corteza := Color(.106,.042,.018).lerp(Color(.43,.205,.048),rng.randf_range(.04,.77))
		var seccion := []
		for i in 25:
			var u := i/24.
			var a := u*TAU+fase
			var x := lerpf(-medio,medio,u)
			var nudo := pow(sin(PI*u),2.)
			var eje := Vector3(x,.28+.58*nudo+.31*sin(a*2.)+.07*cos(a)+.18*nudo*sin(.9+2.7*indice),.25*cos(a*2.)+.23*sin(a))
			if (indice==0 or total==2) and u<.28:
				eje.y *= u/.28
			if (indice==total-1 or total==2) and u>.72:
				eje.y *= (1.-u)/.28
			var aro := []
			for j in 7:
				var b := j*TAU/7.
				aro.append(eje+Vector3(0,cos(b),sin(b))*radio*(1.+.21*sin(a*3.)))
			if i>0:
				for j in 7:
					var k := (j+1)%7
					_cara(seccion[j],seccion[k],aro[k],aro[j],corteza)
			seccion = aro
			if i%6==3 and i>4 and i<20:
				var punta := eje+Vector3(rng.randf_range(-.39,.38),rng.randf_range(.23,.54),.22)
				_raiz(eje,punta,.071)
				for k in 4:
					var p := punta.lerp(eje,k*.17)
					var lado := 1. if k%2==0 else -1.
					_hoja(p,p+Vector3(lado*.19,.16,.12),Vector3(-lado*.055,.064,.03),Color(.78,.32,.045).lerp(Color(.45,.13,.017),rng.randf()))
	if total==2:
		# La segunda raíz se alza por detrás de la primera.
		for lado in [-1,1]:
			var hombro := Vector3(.06,.68,.0)
			var pie := Vector3(-.25 if indice==0 else .25,.08,lado*1.18)
			_raiz(hombro,pie,.25)
			_raiz(Vector3(-.25,.84,.0),pie+Vector3(-.49,0,0),.146)
			for j in 6:
				var p := hombro.lerp(pie,.11*j)
				_hoja(p,p+Vector3(.14,.26,.18*lado),Vector3(-.11,.04,.04),Color(.61,.26,.035))
	for i in 12:
		var az := i*2.39
		var p := Vector3(.115*cos(az),.97+.19*sin(az),.48)
		var d := Vector3(cos(az)*.34,sin(az)*.42,.22)
		_hoja(p,p+d,Vector3(-sin(az),cos(az),0)*.115,Color(.98,.61,.104).lerp(Color(.69,.31,.028),rng.randf()))
	for lado in [-1,1]:
		_raiz(Vector3(0,.66,.14),Vector3(lado*.83,.0,.58),.16)
	_cerrar()
	var sh := Shader.new()
	sh.code = CORTEZA
	for i in 2:
		var mat := ShaderMaterial.new()
		mat.shader = sh
		mat.set_shader_parameter("hoja",float(i))
		get_child(i).material_override = mat
		calor.append(mat)
	resplandor = OmniLight3D.new()
	add_child(resplandor)
	resplandor.position = Vector3(0,1.42,.56)
	resplandor.omni_range = 2.13
	resplandor.light_color = Color("ff913b")
	resplandor.light_specular = .0
	resplandor.visible = false

var calor := []
var resplandor:OmniLight3D
var prendido := false
var edad := 0.
const CORTEZA := """
shader_type spatial;
render_mode cull_disabled;
uniform float hoja;
uniform float arde;
varying vec3 local;
void vertex(){
	local = VERTEX;
	VERTEX.x += .014*hoja*sin(TIME*1.6+VERTEX.y*6.);
}
void fragment(){
	if(!FRONT_FACING){ NORMAL = -NORMAL; }
	float fibra = .5+.5*sin(local.y*23.+local.x*9.+sin(local.z*17.)*2.);
	float centro = 1.-smoothstep(.14,.86,abs(local.x));
	float pulso = .87+.13*sin(TIME*14.+local.x*8.);
	float rescoldo = arde*(.13+.87*centro)*pulso;
	ALBEDO = COLOR.rgb*mix(.72+.18*fibra,1.09,hoja)*(1.-arde*.78);
	ROUGHNESS = .91;
	EMISSION = COLOR.rgb*hoja*centro*.24*(1.-arde)+vec3(1.,.205,.009)*rescoldo*(1.15+fibra+hoja*1.28);
}
"""

func reaccion(llama:bool,alto:float,dt:float) -> void:
	if prendido!=llama:
		prendido = llama
		edad = 0.
		for mat in calor:
			mat.set_shader_parameter("arde",1. if llama else 0.)
		resplandor.visible = llama
	edad += dt
	# Mientras haya colisión se conserva la silueta. Se retira con el seto.
	var k := .96-.29*smoothstep(.19,1.45,edad) if llama else 1.
	scale.y = lerpf(scale.y,alto*k,1.-exp(-10.*dt))
	if llama:
		resplandor.light_energy = 2.1+1.6*exp(-edad*4.)+.24*sin(edad*17.)

# Restos semienterrados en el contacto entre suelo, sillería y raíces.
func ribera(semilla:int,largo:float) -> void:
	_inicio(semilla)
	for i in 7:
		var p := Vector3(rng.randf_range(-largo,largo),-.054,rng.randf_range(-.24,.19))
		var k := rng.randf_range(.15,.43)
		_bloque(p,Vector3(k*1.76,.17,k),GRIS.lerp(OSCURA,rng.randf()),rng.randf_range(-.8,.8),.07)
		if i%2==0:
			_tapete(p+Vector3.UP*.096,k*.78)
	for i in 36:
		var a := rng.randf_range(.0,TAU)
		var d := Vector3(cos(a),0,sin(a))
		var p := Vector3(rng.randf_range(-largo,largo),.031,rng.randf_range(.08,.84))
		_hoja(p,p+d*rng.randf_range(.11,.28)+Vector3.UP*.026,d.cross(Vector3.UP)*.061,Color(.39,.185,.032).lerp(Color(.49,.39,.086),rng.randf()))
	_raiz(Vector3(-largo*.7,.11,-.19),Vector3(largo*.52,.015,.42),.095)
	_helecho(Vector3(-largo*.68,.03,-.21),.55)
	_cerrar()

