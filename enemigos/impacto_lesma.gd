extends RefCounted

## Huella visual del golpe de la lesma. El daño y el aviso pertenecen a Limo3D.
## Malla compartida con tres ondas y doce piezas radiales de sección hexagonal.
static var _malla: ArrayMesh
static var _shader: Shader
const CODIGO := """
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;
uniform float progreso;
uniform bool impacto = false;
uniform bool recogida = false;
uniform int tipo;
uniform vec4 tinta : source_color;
varying float intensidad;
varying float cara;
varying float pieza;
void vertex() {
	float t = recogida ? 1.0-progreso : progreso;
	float u = UV.x;
	float v = UV.y;
	float i = UV2.x;
	float sem = fract(i*0.618+0.27);
	float a = i*0.523599+0.15;
	float b = v*6.283185;
	float alto = 0.045;
	float radio = 0.0;
	float ancho = 0.0;
	float vuelo = 4.0*t*(1.0-t);
	float sale = 1.0-pow(1.0-t,3.0);
	float perfil = sin(3.14159*u);
	pieza = i;
	cara = 0.5+0.5*sin(floor(v*5.999)*3.1+i);
	intensidad = 1.0-smoothstep(0.42,1.0,t);
	if (i < 0.0) {
		float j = -i-1.0;
		float fase = clamp((t-j*0.115)/0.76,0.0,1.0);
		float onda = 1.0-pow(1.0-fase,2.0);
		a = u*6.283185;
		radio = (0.13+0.97*onda)*(1.0-0.09*j);
		radio += (v-0.5)*(0.15-0.10*onda);
		intensidad = (1.0-fase)*smoothstep(0.0,0.055,fase);
		if(tipo==7) {
			alto += j*0.19*vuelo+0.058*sin(a*8.0+t*9.0)*vuelo;
			radio *= 1.08;
		} else if(tipo==6) {
			a += 7.0*t;
			alto += j*0.37*vuelo+0.11*vuelo*sin(2.0*a+t*7.0);
			radio *= 1.0-j*0.13;
		} else if(tipo==2) {
			alto += 0.055*sin(7.0*a+4.0*t)*vuelo;
		} else if(j>0.1) { intensidad=0.0; }
	} else if(tipo==0 || tipo==2) {
		// Gotas de tinta o abanico de agua.
		float r = (tipo==0 ? 0.107 : 0.064)*sqrt(max(0.0,perfil))*(1.0-t*0.65);
		radio = (0.34+0.77*sale)*(0.77+0.33*sem)+r*sin(b);
		alto += vuelo*(0.24+sem*0.52)+(u-0.5)*(tipo==0 ? 0.17 : 0.41)*vuelo;
		ancho = r*cos(b);
		if(tipo==2) { radio += 0.24*u*vuelo; alto += 0.19*sem*vuelo; }
	} else if(tipo==1) {
		radio = 0.25+0.59*sale+0.23*u+0.105*sin(b)*(1.0-u);
		alto += u*vuelo*(0.56+0.68*sem);
		ancho = (0.18*cos(b)*(1.0-u)+0.13*u*sin(7.0*u+t*9.0+i))*vuelo;
	} else if(tipo==3 || tipo==4) {
		float k = tipo==3 ? 0.75 : 0.36;
		float r = (tipo==3 ? 0.19 : 0.11)*min(1.0,(1.0-u)/(1.0-k));
		float brote = smoothstep(0.0,0.18,t)*(1.0-smoothstep(0.54,1.0,t));
		radio = 0.44+0.23*sem+u*(tipo==3 ? 0.16 : 0.44)+r*sin(b);
		alto += u*brote*(0.49+0.55*sem)*(tipo==3 ? 0.72 : 1.1);
		ancho = r*cos(b);
	} else if(tipo==5) {
		float d = abs(fract(3.0*u)*2.0-1.0)-0.5;
		radio = 0.15+u*1.03*sale;
		alto += 0.12+0.087*d+0.031*cos(b)+0.32*sem*(1.0-u);
		ancho = 0.25*d*sin(i+floor(t*10.0))+0.031*sin(b);
		intensidad *= 0.64+0.36*cos(i+floor(t*12.0));
	} else if(tipo==6) {
		a += t*6.0+u*1.8;
		radio = (0.32+0.57*sale)*(1.0-0.45*u);
		alto += (u+0.07*cos(b))*vuelo*(0.54+sem*0.63);
		ancho = 0.062*sin(b)*perfil;
		if(mod(i,3.0)>0.0) intensidad = 0.0;
	} else if(tipo==7) {
		radio = 0.76*sale+0.046*sin(b);
		ancho = 0.046*cos(b);
		alto += u*vuelo*(0.46+0.27*sin(i*2.0-11.0*t));
	} else {
		a += 0.36*u;
		radio = 0.35+0.54*u*sale+0.07*sin(b)*perfil;
		alto += (0.35+sem*0.62)*vuelo*u+0.12*perfil;
		ancho = 0.18*cos(b)*perfil;
	}
	// El golpe usa las mismas tres cintas y doce volúmenes que el aviso.
	if (impacto) {
		float frente = 0.23+0.78*(1.0-pow(1.0-t,3.8));
		float onda = sin(6.283185*sem+t*12.0);
		float vida = clamp((t-0.13*sem)*1.24,0.0,1.0);
		float arco = 4.0*vida*(1.0-vida);
		intensidad = 1.0-smoothstep(0.54,0.98,t);
		if (i<0.0) {
			float j = -i-1.0;
			float fase = clamp((t-j*0.115)/0.76,0.0,1.0);
			float r = 1.0-pow(1.0-fase,3.0);
			a = u*6.283185;
			radio = 0.27+0.83*r-j*0.09+(v-0.5)*(0.16-0.09*r);
			alto = 0.06+j*0.022;
			intensidad = (1.0-smoothstep(0.35,1.0,fase))*smoothstep(0.0,0.07,fase);
			if (tipo==1) {
				radio = frente-0.1*j+(v-0.5)*0.20+0.045*sin(a*9.0+t*9.0);
				alto += (0.045+0.04*sin(11.0*a-14.0*t))*vuelo;
			} else if (tipo==2) {
				alto += (0.08+0.06*sin(9.0*a+t*7.0))*vuelo;
				radio += 0.055*cos(7.0*a+4.0*t);
			} else if (tipo==3 || tipo==4 || tipo==8) {
				radio *= 0.89+0.13*abs(cos(a*6.0+j*0.6));
				if (tipo==8) alto += vuelo*(0.1+0.09*sin(6.0*a+j*2.0));
			} else if (tipo==5) {
				radio += 0.14*sin(a*19.0+j+floor(t*13.0));
				alto += (0.13+0.09*sin(a*17.0))*vuelo;
			} else if (tipo==6) {
				alto += (0.31*j+0.25+0.22*sin(2.0*a+t*9.0+j))*vuelo;
				radio += 0.10*cos(a*3.0+t*9.0);
			} else if (tipo==7) {
				alto += (0.32*j+0.18+0.11*cos(a*10.0-t*16.0))*vuelo;
				radio += 0.06*sin(15.0*a+t*13.0);
			} else {
				alto += 0.09*vuelo*sin(5.0*a+3.0*t);
			}
		} else {
			intensidad *= smoothstep(0.0,0.09,vida)*(1.0-smoothstep(0.73,1.0,vida));
			if (tipo==1) {
				// Lenguas de fuego desfasadas, con pie ancho y puntas arrastradas.
				float llama = (0.58+0.78*sem+0.18*onda)*arco;
				float ancho_f = (1.0-u)*(0.23+0.15*sem)*arco;
				radio = frente+0.12*u+0.45*ancho_f*sin(b)+0.06*onda;
				alto = 0.05+llama*u;
				ancho = ancho_f*cos(b)+0.17*u*sin(u*7.0-t*14.0+i*2.9)+0.13*u*u;
			} else if (tipo==0 || tipo==2) {
				float gota = sqrt(max(perfil,0.0))*(0.07+0.085*sem);
				radio = (0.44+0.67*sale)*(0.80+0.19*sem)+gota*sin(b);
				alto = 0.07+arco*(0.37+sem*0.78)+(u-0.5)*gota*2.0;
				ancho = gota*cos(b);
				if (tipo==2 && mod(i,2.0)<0.5) {
					radio = frente+0.26*perfil+0.06*sin(b);
					alto = 0.05+u*arco*(0.72+sem*0.41);
					ancho = (0.29-0.21*u)*cos(b)+0.22*u;
				}
			} else if (tipo==3 || tipo==4) {
				float tierra = tipo==3 ? 1.0 : 0.0;
				float brote = smoothstep(0.0,0.24,vida)*(1.0-smoothstep(0.62,1.0,vida));
				float punta = (0.14+0.085*tierra)*min(1.0,(1.0-u)*(1.6+4.0*tierra));
				radio = 0.68+0.13*sem+u*(0.52-0.31*tierra)*brote+punta*sin(b);
				ancho = punta*cos(b);
				alto = 0.027+u*brote*(0.64+sem*0.67)*(1.0-0.36*tierra);
			} else if (tipo==5) {
				float salto = floor(t*14.0);
				radio = 0.18+u*sale;
				alto = 0.16+0.12*abs(sin(u*15.0+salto))+0.031*cos(b)+0.68*sem*(1.0-u);
				ancho = 0.16*sin(u*21.0+i+salto)+0.035*sin(b);
				intensidad *= 0.73+0.27*sin(salto+i);
			} else if (tipo==6) {
				a = i*0.523599+9.0*t+u*3.2;
				radio = frente*(0.54+0.53*u);
				alto = 0.07+(u+0.09*cos(b)*perfil)*arco*(0.69+sem*0.64);
				ancho = 0.09*sin(b)*perfil;
				if (mod(i,3.0)>0.0) intensidad = 0.0;
			} else if (tipo==7) {
				radio = frente+0.051*sin(b);
				ancho = 0.051*cos(b);
				alto = 0.06+u*arco*(0.62+0.42*sin(i*2.0-t*19.0));
			} else {
				a += u*0.54+t*0.67;
				radio = 0.46+0.65*u*sale+0.06*sin(b)*perfil;
				alto = 0.05+(0.41+0.64*sem)*arco*u+0.18*perfil;
				ancho = 0.23*cos(b)*perfil;
			}
		}
	}
	vec3 pos = vec3(cos(a)*radio-sin(a)*ancho,alto,sin(a)*radio+cos(a)*ancho);
	// Abre la corona hacia la cámara para mantener visibles a los combatientes.
	if (i>=0.0 && (impacto || tipo==1 || tipo==3 || tipo==4 || tipo==8)) {
		float delante = smoothstep(0.0,0.54,(mat3(MODELVIEW_MATRIX)*vec3(pos.x,0.0,pos.z)).z);
		pos.y *= 1.0-0.58*delante;
		intensidad *= 1.0-0.43*delante;
	}
	if (recogida) {
		float ang = progreso*(tipo==6 ? 6.28 : 1.35);
		pos.xz = mat2(vec2(cos(ang),sin(ang)),vec2(-sin(ang),cos(ang)))*pos.xz;
		pos.y *= 0.58;
		intensidad *= 0.78*(1.0-smoothstep(0.82,1.0,progreso));
	}
	VERTEX = pos;
}
void fragment() {
	if (intensidad<0.01) discard;
	vec3 c = tinta.rgb;
	float op = intensidad;
	if (pieza<0.0) {
		float centro = 1.0-abs(2.0*UV.y-1.0);
		c = mix(c,vec3(1.0),0.72*pow(centro,4.0));
		op *= smoothstep(0.0,0.42,centro);
	} else if (tipo==1) {
		c = mix(vec3(1.32,0.32,0.009),vec3(0.98,0.034,0.002),UV.x);
	} else if (tipo==3) {
		c *= 0.32+cara*0.63+0.44*step(0.72,UV.x);
	} else if(tipo==4) {
		c = mix(vec3(0.056,0.16,0.56),vec3(0.72,0.92,1.15),0.48*cara+0.52*UV.x);
	} else if (tipo==5) {
		c = mix(vec3(0.29,0.52,1.5),vec3(1.9,1.65,0.5),cara);
	} else if (tipo==8) {
		float eje = abs(cos(UV.y*6.283185));
		c = mix(vec3(0.06,0.19,0.014),vec3(0.51,0.78,0.05),UV.x*0.6+0.33*cara);
		c += vec3(0.47,0.44,0.05)*(1.0-smoothstep(0.0,0.12,eje));
	} else {
		c = mix(c,vec3(0.94,1.0,1.0),0.2*cara+0.56*smoothstep(0.62,1.0,UV.x));
	}
	if (impacto) {
		float filo = pieza<0.0 ? 1.0-abs(2.0*UV.y-1.0) : 1.0-UV.x;
		if(tipo==1) c = mix(vec3(1.26,0.043,0.004),vec3(1.72,0.91,0.094),smoothstep(0.26,1.0,filo)*(0.72+0.28*cara));
		if(tipo==2) c = mix(vec3(0.014,0.38,1.12),vec3(0.83,1.38,1.5),pieza<0.0 ? filo : 0.21*cara+0.79*smoothstep(0.40,0.98,UV.x));
		if(tipo==3 && pieza>=0.0) c += vec3(0.95,0.43,0.05)*(1.0-smoothstep(0.02,0.075,abs(UV.x-0.56-0.08*sin(UV.y*12.56))));
		if(tipo==4) c += vec3(0.22,0.60,0.85)*pow(1.0-abs(sin(UV.y*18.85)),3.0);
		if(tipo==5) c = mix(vec3(1.0,0.52,0.013),vec3(1.9,1.82,0.87),cara);
		if(tipo==6) c = mix(vec3(0.07,0.89,0.62),vec3(0.92,1.5,1.4),filo);
		if(tipo==7) c = mix(vec3(1.36,0.044,0.37),vec3(0.97,0.62,1.33),filo);
		if(tipo==0 && pieza>=0.0) c = mix(vec3(0.39,0.23,0.97),vec3(1.19,1.02,1.4),UV.x);
	}
	ALBEDO = c;
	ALPHA = op*(tipo==6 ? 0.57 : (impacto && pieza>=0.0 && (tipo==1 || tipo==2) ? 0.78 : 0.94));
}
"""

static func _preparar() -> void:
	if _malla != null:
		return
	var puntos := PackedVector3Array()
	var uv := PackedVector2Array()
	var ids := PackedVector2Array()
	var caras := PackedInt32Array()
	for i in range(-3,12):
		var largo := 72 if i<0 else 12
		var lados := 1 if i<0 else 6
		for j in largo+1:
			for k in lados+1:
				var p := puntos.size()
				puntos.append(Vector3.ZERO)
				uv.append(Vector2(float(j)/largo,float(k)/lados))
				ids.append(Vector2(i,0))
				if j<largo and k<lados:
					var q := p+lados+1
					caras.append_array(PackedInt32Array([p,p+1,q,q,p+1,q+1]))
	var datos := []
	datos.resize(Mesh.ARRAY_MAX)
	datos[Mesh.ARRAY_VERTEX] = puntos
	datos[Mesh.ARRAY_TEX_UV] = uv
	datos[Mesh.ARRAY_TEX_UV2] = ids
	datos[Mesh.ARRAY_INDEX] = caras
	_malla = ArrayMesh.new()
	_malla.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,datos)
	_malla.custom_aabb = AABB(Vector3(-1.6,-0.3,-1.6),Vector3(3.2,2.1,3.2))
	_shader = Shader.new()
	_shader.code = CODIGO

static func crear(mundo: Node3D, punto: Vector3, radio: float, tipo: int, color: Color, duracion: float = 0.0, recogida: bool = false, impacto: bool = false) -> MeshInstance3D:
	_preparar()
	var m := MeshInstance3D.new()
	m.name = "ImpactoLesma"
	m.mesh = _malla
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat := ShaderMaterial.new()
	mat.shader = _shader
	mat.render_priority = 3
	mat.set_shader_parameter("tinta",color)
	mat.set_shader_parameter("recogida",recogida)
	mat.set_shader_parameter("impacto",impacto)
	mat.set_shader_parameter("tipo",tipo)
	mat.set_shader_parameter("progreso",0.0)
	m.material_override = mat
	m.position = punto
	m.scale = Vector3.ONE*radio
	mundo.add_child(m)
	var anim := m.create_tween()
	anim.tween_property(mat,"shader_parameter/progreso",1.0,duracion if duracion>0.0 else (0.51 if tipo==5 else 0.69))
	anim.tween_callback(m.queue_free)
	return m

## Se reutiliza la malla de la corona. Los doce segmentos se colocan sobre las
## posiciones reales del cuerpo en el mundo, incluso en los giros y frenadas.
static var _shader_estela: Shader
const ESTELA := """
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;
uniform vec3 muestras[13];
uniform int tipo;
uniform float tam;
uniform vec4 tinta : source_color;
varying float op;
varying float luz;
varying float indice;
void vertex(){
	float k = UV2.x;
	int j = int(clamp(k,0.0,11.0));
	float u = UV.x;
	float a = UV.y*6.283185;
	float edad = (float(j)+u)/12.0;
	vec3 p = muestras[j];
	vec3 q = muestras[j+1];
	vec3 d = q-p;
	vec3 eje = normalize(d+vec3(0.0001,0.0,0.0001));
	vec3 lado = normalize(cross(eje,vec3(0,1,0)));
	vec3 arriba = cross(lado,eje);
	vec3 centro = mix(p,q,u);
	float sem = fract(k*0.618+0.43);
	float onda = sin(edad*9.42+TIME*6.0);
	float perfil = max(0.0,sin(u*3.141593));
	float r = (1.0-edad)*tam;
	vec3 offset = vec3(0.0);
	op = smoothstep(0.0,0.021,length(d))*(1.0-edad);
	luz = 0.5+0.5*cos(a);
	indice = edad;
	if (tipo==1) {
		// Lengua de brasa continua, con pliegues que corren a la punta.
		float calor = 0.17+0.05*sin(18.0*edad-TIME*12.0+2.0*a);
		offset = (lado*cos(a)+arriba*sin(a))*calor*r+vec3(0.0,edad*0.32*tam,0.0);
	} else if (tipo==5) {
		float zig = (abs(fract(edad*7.0)*2.0-1.0)-0.5)*0.32;
		offset = lado*zig*tam + (lado*cos(a)+arriba*sin(a))*0.048*r;
	} else if (tipo==6 || tipo==2) {
		float curva = edad*8.0+TIME*4.0;
		offset = lado*(0.23*cos(a)+0.12*sin(curva))*r+arriba*(0.061*sin(a)+0.12*cos(curva))*r;
		luz = pow(abs(cos(a)),6.0);
	} else if (tipo==7) {
		centro = (p+q)*0.5;
		float fase = u*6.283185;
		offset = (lado*cos(fase)+arriba*sin(fase))*tam*(0.17+0.33*edad+0.023*cos(a))+eje*0.023*sin(a)*tam;
		op *= 1.0-step(0.5,mod(k,3.0));
	} else {
		centro = mix(p,q,0.5);
		float ancho = sqrt(perfil)*0.077;
		float largo = 0.133;
		if(tipo==4) {
			ancho = 0.091*(1.0-abs(2.0*u-1.0));
			largo = 0.36;
		} else if(tipo==3) {
			ancho = min(0.085,perfil*0.17);
			largo = 0.16;
		} else if(tipo==8) {
			ancho = 0.11*perfil;
			largo = 0.33;
		}
		vec3 cruz = lado*cos(a)+arriba*sin(a)*(tipo==8 ? 0.32 : 1.0);
		offset = (eje*(u-0.5)*largo+cruz*ancho)*r + tam*(lado*(sem-0.5)*0.63+arriba*0.105*sin(k*7.0));
		offset.y -= tam*edad*edad*(tipo==3 ? 0.35 : 0.17);
	}
	VERTEX = k<0.0 ? muestras[0] : centro+offset;
}
void fragment(){
	if(op<0.01) discard;
	vec3 color = mix(tinta.rgb,vec3(1.0),0.38*luz);
	if(tipo==1) color=mix(vec3(1.30,0.32,0.016),vec3(0.99,0.041,0.0),indice);
	if(tipo==2) color=mix(vec3(0.014,0.46,0.51),vec3(0.76,1.0,1.0),luz);
	if(tipo==3) color=tinta.rgb*(0.36+0.72*luz);
	if(tipo==4) color=mix(vec3(0.085,0.22,0.64),vec3(0.90,1.0,1.0),luz);
	if(tipo==5) color=mix(vec3(0.14,0.49,1.35),vec3(1.65,1.29,0.24),luz);
	if(tipo==6) color=mix(vec3(0.06,0.64,0.58),vec3(0.91,1.0,0.98),luz);
	if(tipo==8) color=mix(vec3(0.044,0.19,0.008),vec3(0.64,0.86,0.09),luz);
	ALBEDO=color;
	ALPHA=op*0.93;
}
"""

static func estela(padre: Node3D) -> MeshInstance3D:
	_preparar()
	if _shader_estela == null:
		_shader_estela = Shader.new()
		_shader_estela.code = ESTELA
	var m := MeshInstance3D.new()
	m.name = "EstelaLesma"
	m.top_level = true
	m.mesh = _malla
	m.extra_cull_margin = 6.0
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat := ShaderMaterial.new()
	mat.shader = _shader_estela
	mat.render_priority = -3
	m.material_override = mat
	m.hide()
	padre.add_child(m)
	return m
