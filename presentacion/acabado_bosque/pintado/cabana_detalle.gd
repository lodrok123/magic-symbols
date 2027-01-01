extends RefCounted
## Segunda pasada local. Los trazos siguen la superficie incluso con viento o giro de cámara.
const PINCEL := """
uniform sampler2D pincel_casa : repeat_enable, filter_linear_mipmap;
vec2 manchas_casa(vec2 p) {
	float base = texture(pincel_casa,p*vec2(.045,.075)).r;
	float trazo = texture(pincel_casa,p*vec2(.15,.55)+base*.033).r;
	return vec2(base,smoothstep(.48,.57,trazo*.75+base*.25));
}
"""
const BOSQUE := """
	vec2 hoja_c = manchas_casa(vec2(po.x-po.z,po.y+.38*po.x+.59*po.z));
	float altura_c = clamp((vy-caja_y.x)/max(.01,caja_y.y),0.,1.);
	float luz_c = smoothstep(.50,.62,hoja_c.x*.48+altura_c*.55+.07*hoja_c.y);
	float verde_c = smoothstep(.01,.10,a.g-a.b)*smoothstep(.15,.48,altura_c);
	vec3 hoja_t = mix(vec3(.20,.54,.91),vec3(.63,.86,.93),luz_c);
	a.rgb *= mix(vec3(.74,.78,.87),hoja_t*(.80+.35*hoja_c.y),verde_c);
"""
const CASTANO := """
	vec2 hoja_c = manchas_casa(vec2(po.x-po.z,po.y+.35*po.x+.53*po.z));
	float altura_c = clamp((vy-caja_y.x)/max(.01,caja_y.y),0.,1.);
	float luz_c = smoothstep(.63,.74,hoja_c.x*.46+altura_c*.5+hoja_c.y*.055-.04*po.x);
	vec3 masa_c = mix(vec3(.047,.132,.055),vec3(.39,.397,.036),luz_c);
	a.rgb = mix(a.rgb,masa_c,.58)*(.85+.28*hoja_c.y);
	brillo_extra += vec3(.092,.06,.006)*luz_c*hoja_c.y;
"""
# Cambiar la silueta por grupos de ramas sin separar los vértices de las costuras.
const RAMAS := """
	float peso_rama = smoothstep(.39,.8,(vy-caja_y.x)/max(.01,caja_y.y));
	float abanico = sin(po.x*2.7+po.z*.9)*cos(po.z*2.1-po.y*1.3);
	VERTEX.xz *= 1.+peso_rama*(.085+.115*abanico);
	VERTEX.y += peso_rama*caja_y.y*.048*abanico;
"""
const CASA := """
	vec3 pc = combustion_pos;
	vec2 yeso = manchas_casa(vec2(pc.x+.64*pc.z,pc.y+.18*pc.z));
	float junta_c = smoothstep(.29,.42,yeso.x+.1*yeso.y);
	a.rgb *= mix(vec3(.59,.62,.75),vec3(1.19,1.04,.91),junta_c)*(.84+.25*yeso.y);
	a.rgb *= mix(vec3(.52,.59,.63),vec3(1.),smoothstep(1.03,1.69,pc.y+.15*yeso.x));
"""
const TEJADO := """
	vec3 pc = combustion_pos;
	vec2 laja = manchas_casa(vec2(pc.x+.14*pc.y,pc.z-.71*pc.y));
	float reflejo_c = smoothstep(.54,.68,laja.x+.06*laja.y);
	float pizarra_c = smoothstep(-.04,.06,a.b-a.r);
	vec3 sol_c = mix(vec3(.74,.87,1.01),vec3(1.42,1.16,.94),reflejo_c);
	a.rgb *= mix(vec3(1.19,.88,.67),sol_c,pizarra_c)*(.91+.19*laja.y);
	brillo_extra += vec3(.036,.019,.008)*pizarra_c*reflejo_c;
"""
const MADERA := """
	vec2 fibra_c = manchas_casa(vec2(po.y,po.x+.44*po.z+.04*sin(po.y*5.)));
	a.rgb *= mix(vec3(.61,.55,.57),vec3(1.36,1.03,.79),fibra_c.x*.7+fibra_c.y*.3);
"""
const PIEDRA := """
	vec2 p_c = vec2(mundo.x+.56*mundo.z,mundo.y-.71*mundo.z+.19*mundo.x);
	vec2 veta_c = manchas_casa(p_c);
	float plano_c = dot(normalize(n_mundo),vec3(-.69,.55,.23))+.32*(veta_c.x-.5)+.058*veta_c.y;
	float alto_c = smoothstep(.12,.38,mundo.y-suelo_y);
	vec3 granito_c = mix(vec3(.064,.082,.107),vec3(.174,.159,.151),smoothstep(.09,.17,plano_c));
	granito_c = mix(granito_c,vec3(.32,.23,.145),smoothstep(.61,.71,plano_c));
	granito_c *= .81+.25*veta_c.y+.22*(n3.g-.5);
	float m_c = smoothstep(.71,.81,n_mundo.y*.42+veta_c.x*.66+n3.r*.16);
	granito_c = mix(granito_c,mix(vec3(.054,.084,.013),vec3(.24,.235,.034),veta_c.y),m_c);
	granito_c += vec3(.16,.18,.13)*smoothstep(.70,.77,n4.r*.55+n3.g*.45);
	vec3 losa_c = col*(.87+.09*veta_c.y+.14*veta_c.x);
	col = mix(losa_c,granito_c,alto_c*.91);
"""

var variantes := {}
var originales := {}
var nuevos := {}
var familias := {}
var textura: Texture2D

func preparar(lugar, cambios: Array, ruido: Texture2D) -> void:
	textura = ruido
	for c in cambios:
		if c[1].resource_path.ends_with("v7_piedra.gdshader"):
			_registrar(c[0],c[2],PIEDRA,"granito","ALBEDO = col;")
	for m in lugar._arboles_mat.values():
		if m is ShaderMaterial:
			_registrar(m,m.shader,BOSQUE,"bosque")
	for nombre in ["cab_castano","cab_casa","cab_lenera","cab_cancela"]:
		var raiz: Node = lugar.find_child(nombre,true,false)
		if not raiz:
			continue
		for mi in raiz.find_children("*","MeshInstance3D",true,false):
			var ruta := String(raiz.get_path_to(mi)).to_lower()
			for i in mi.mesh.get_surface_count():
				var m = mi.get_active_material(i)
				if not m is ShaderMaterial:
					continue
				var origen = mi.mesh.surface_get_material(i)
				if nombre=="cab_castano" and origen and "hojas" in origen.resource_name:
					_registrar(m,m.shader,CASTANO,"castaño")
				elif "tejado" in ruta or "cumbrera" in ruta or nombre=="cab_lenera":
					_registrar(m,m.shader,TEJADO,"tejado")
				elif nombre=="cab_casa" and not "porche" in ruta:
					_registrar(m,m.shader,CASA,"fachada")
				else:
					_registrar(m,m.shader,MADERA,"madera")
	print("Pintura V2 ",familias)

func _registrar(mat: ShaderMaterial, base: Shader, bloque: String, tipo: String, marca := "ALBEDO = a.rgb;") -> void:
	if originales.has(mat) or not base.code.contains(marca):
		return
	var clave := str(base.get_instance_id())+tipo
	if not variantes.has(clave):
		var sh := Shader.new()
		var codigo := base.code
		if tipo in ["castaño","bosque"]:
			codigo = codigo.replace("vy = VERTEX.y;","vy = VERTEX.y;"+RAMAS)
		sh.code = codigo.replace("void fragment()",PINCEL+"void fragment()").replace(marca,bloque+"\n"+marca)
		variantes[clave] = sh
	originales[mat] = base
	nuevos[mat] = variantes[clave]
	familias[tipo] = familias.get(tipo,0)+1

func aplicar(si: bool) -> void:
	for mat in originales:
		mat.shader = nuevos[mat] if si else originales[mat]
		if si:
			mat.set_shader_parameter("pincel_casa",textura)
