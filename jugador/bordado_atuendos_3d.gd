extends RefCounted

## Coordenadas en reposo para que los bordados sigan la piel y los muelles.
## Los GLB y los materiales del resto de prendas se mantienen compartidos.
const ZONAS := {"ropa":1, "teja_cruzada":2, "panuelo":3, "pliegue":3, "lino_marfil":4, "teja_sombra":5}
const BORDADO := """
uniform int patron_tela = 0;

float hilo(float d, float ancho) {
	float aa = max(fwidth(d)*0.55,0.0004);
	return 1.0-smoothstep(ancho-aa,ancho+aa,abs(d));
}

vec3 bordar(vec3 base, vec3 p) {
	vec3 oro = vec3(0.94,0.56,0.16);
	vec3 carmesi = vec3(0.51,0.043,0.025);
	float x = abs(p.x);
	if (patron_tela == 6) {
		// El atlas comparte ribete, luces y sombras. Conservar su modelado.
		float valor = clamp(base.r,0.0,1.0);
		vec3 lana = mix(vec3(0.105,0.009,0.022),vec3(0.62,0.037,0.041),valor);
		lana *= 0.79+0.21*smoothstep(0.48,1.19,p.y);
		float bajo = p.y-0.517-0.52*x*x;
		float adorno = max(hilo(bajo,0.008),hilo(bajo-0.025,0.0025));
		// Sol de ocho puntas y rombo central en la esclavina.
		vec2 q = vec2(x,(p.y-1.10)*1.45);
		float r = length(q);
		float cruz = min(q.x,abs(q.y));
		float diagonal = abs(q.x-abs(q.y))*0.707;
		float rayos = max(hilo(cruz,0.009)*(1.0-smoothstep(0.086,0.126,r)),
			hilo(diagonal,0.006)*(1.0-smoothstep(0.068,0.094,r)));
		float sello = max(hilo(r-0.064,0.003),rayos*smoothstep(0.029,0.045,r));
		sello = max(sello,hilo(q.x+abs(q.y)-0.034,0.006));
		sello = max(sello,hilo(r,0.012));
		adorno = max(adorno,sello*(1.0-smoothstep(-0.25,-0.19,p.z)));
		return mix(lana,oro,adorno*0.93);
	}
	if (patron_tela == 1) {
		float luz = clamp(base.r,0.0,1.0);
		vec3 pano = mix(vec3(0.016,0.034,0.076),vec3(0.077,0.18,0.31),luz);
		float orla = hilo(p.y-0.726,0.005);
		float hilo_oro = max(orla,smoothstep(0.19,0.53,base.g));
		// Cabeza de loberno en el faldón trasero. Las dos mitades comparten el eje.
		vec2 l = vec2(abs(p.x+0.052),p.y-0.819);
		float oreja = max(hilo(l.x-0.052-0.18*l.y,0.005),hilo(l.x-0.016-0.79*l.y,0.005));
		oreja *= smoothstep(-0.006,0.006,l.y)*(1.0-smoothstep(0.05,0.061,l.y));
		float cara = hilo(l.x-0.052-0.81*l.y,0.005)*(1.0-smoothstep(0.0,0.008,l.y));
		float ojo = hilo(l.y-0.53*l.x+0.024,0.005)*hilo(l.x-0.021,0.011);
		float frente = hilo(l.y-0.014+0.8*l.x,0.005)*hilo(l.x,0.023);
		float lobo = max(max(oreja,cara),max(ojo,frente));
		return mix(pano,oro,max(hilo_oro,lobo*(1.0-smoothstep(-0.08,-0.05,p.z))));
	}
	if (patron_tela == 2) {
		float banda = p.x-0.88*(p.y-1.101);
		float borde = abs(banda);
		vec3 faja = mix(carmesi,oro,hilo(borde-0.049,0.003));
		vec3 chaleco = mix(vec3(0.033,0.085,0.17),vec3(0.086,0.193,0.32),smoothstep(0.96,1.24,p.y));
		vec3 tela = mix(chaleco,faja,1.0-smoothstep(0.054,0.058,borde));
		vec2 b = vec2(p.x-0.034,p.y-1.14);
		float radio = length(b);
		float joya = max(hilo(radio-0.027,0.0045),hilo(abs(b.x)+abs(b.y),0.015));
		if (p.z>0.06) {
			tela = mix(tela,vec3(0.025,0.039,0.062),1.0-smoothstep(0.03,0.033,radio));
			tela = mix(tela,oro,joya);
		}
		return tela;
	}
	if (patron_tela == 3) { return carmesi; }
	if (patron_tela == 4) { return vec3(0.18,0.29,0.37); }
	return vec3(0.022,0.049,0.098);
}
"""

static func cortar(mi: MeshInstance3D, larga: bool) -> void:
	var m := ArrayMesh.new()
	for i in mi.mesh.get_surface_count():
		var zona: String = mi.mesh.surface_get_name(i)
		var a := mi.mesh.surface_get_arrays(i)
		var vertices: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var uv := PackedVector2Array()
		var color := PackedColorArray()
		if ZONAS.has(zona):
			for j in vertices.size():
				var p := vertices[j]
				uv.append(Vector2(p.x,p.y))
				color.append(Color(1,1,p.z+0.5))
				if not larga and zona == "ropa":
					var vuelo := 1.0-smoothstep(0.70,0.96,p.y)
					var punta := 1.0-smoothstep(0.0,0.235,absf(p.x+0.075))
					vertices[j].y -= vuelo*(0.012+0.104*punta)
					vertices[j].x *= 1.0+0.09*vuelo
					vertices[j].z += (p.z-0.023)*0.12*vuelo
			a[Mesh.ARRAY_TEX_UV2] = uv
			a[Mesh.ARRAY_COLOR] = color
			a[Mesh.ARRAY_VERTEX] = vertices
		var flags: int = mi.mesh.surface_get_format(i) & Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a,[],{},flags)
		m.surface_set_name(i,zona)
		m.surface_set_material(i,mi.mesh.surface_get_material(i))
	mi.mesh = m

static func vestir(mi: MeshInstance3D, larga: bool) -> void:
	for i in mi.mesh.get_surface_count():
		var zona: String = mi.mesh.surface_get_name(i)
		var mat := mi.get_active_material(i) as ShaderMaterial
		if mat == null or not ZONAS.has(zona):
			continue
		var codigo := mat.shader.code.replace("void fragment() {",BORDADO+"\nvoid fragment() {")
		codigo = codigo.replace("vec3 sin_sombra = col;", "col = bordar(col,vec3(UV2,COLOR.b-0.5));\n vec3 sin_sombra = col;")
		var parametros := {}
		for u in mat.shader.get_shader_uniform_list():
			var valor: Variant = mat.get_shader_parameter(u.name)
			if valor != null:
				parametros[u.name] = valor
		mat.shader = MaterialPersonaje3D._shader_de(codigo)
		for clave in parametros:
			mat.set_shader_parameter(clave,parametros[clave])
		mat.set_shader_parameter("patron_tela",6 if larga else ZONAS[zona])
		mat.set_shader_parameter("matcap_intensidad",0.028)
		mat.set_shader_parameter("tela_canesu",true)
