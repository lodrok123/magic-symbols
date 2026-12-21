extends RefCounted
## V14 Huellas y V15 Elementos (laboratorio de Bosque 01, commit 72fbd2ca). Marcas que duran
## 12 s: una textura pequeña guarda posición, dirección, tipo e instante de cada contacto en
## coordenadas de mundo, y el suelo, la hierba y el río las leen.
## En el juego las ponen los pasos de la jugadora (`pisar`) y los impactos de los hechizos
## (`impacto`); en el laboratorio, el ratón (`caminar`, `poner`).
const TIPOS := ["Pisadas","Agua","Fuego","Hielo","Naturaleza","Rayo","Tierra","Viento"]
## Elemento de un impacto del juego (Vfx3D.impacto) → tipo de marca. Los derivados no dejan marca.
const DE_ELEMENTO := {"agua": 1, "fuego": 2, "hielo": 3, "naturaleza": 4, "rayo": 5, "tierra": 6, "viento": 7}
const MAXIMO := 32
const DURA := 12.0
var datos := Image.create_empty(MAXIMO,2,false,Image.FORMAT_RGBAF)
var textura := ImageTexture.create_from_image(datos)
var tiempo := 20.0
var cuenta := 0
var siguiente := 0
var ultimo := Vector2.INF
var paso := 0
var tipo := 1
var editado := false
var materiales: Array[ShaderMaterial] = []
var ultimo_contacto := -100.0
var limites := Rect2()
var _sucio := false
var _dir_paso := Vector2.RIGHT
var _ultimo_paso := Vector2.INF

func limpiar() -> void:
	datos.fill(Color(0,0,0,0))
	cuenta = 0
	siguiente = 0
	paso = 0
	ultimo = Vector2.INF
	_ultimo_paso = Vector2.INF
	textura.update(datos)

func poner(p: Vector2,modo: int,dir := Vector2.RIGHT,edad := 0.0) -> void:
	if tiempo-ultimo_contacto>DURA and cuenta>0:
		limpiar()
	ultimo_contacto = tiempo
	datos.set_pixel(siguiente,0,Color(p.x,p.y,tiempo-edad,float(modo)))
	datos.set_pixel(siguiente,1,Color(dir.x,dir.y,float(paso%2),0))
	siguiente = (siguiente+1)%MAXIMO
	cuenta = mini(cuenta+1,MAXIMO)
	_sucio = true

func caminar(p: Vector2) -> void:
	if not ultimo.is_finite():
		ultimo = p
		poner(p,0)
		return
	var dir := ultimo.direction_to(p)
	while ultimo.distance_to(p) >= 0.5:
		paso += 1
		ultimo += dir*0.5
		poner(ultimo+dir.orthogonal()*(0.105 if paso%2 else -0.105),0,dir)

## Un paso de la jugadora (Jugador3D.pisada). `lado` 0 = el punto es el centro del cuerpo
## y la huella se aparta a un lado y a otro; −1/1 = ya es el pie.
func pisar(p: Vector2, lado: int) -> void:
	var d := p.distance_to(_ultimo_paso) if _ultimo_paso.is_finite() else INF
	if d > 0.05 and d < 3.0:
		_dir_paso = _ultimo_paso.direction_to(p)
	_ultimo_paso = p
	paso += 1
	var pie := p
	if lado == 0:
		pie += _dir_paso.orthogonal()*(0.105 if paso%2 else -0.105)
	poner(pie,0,_dir_paso)

## Un hechizo que golpea (Vfx3D.impacto). Devuelve false si el elemento no deja marca.
func impacto(p: Vector2, elemento: String, edad_inicial: float = 0.0) -> bool:
	if not DE_ELEMENTO.has(elemento):
		return false
	var modo: int = DE_ELEMENTO[elemento]
	# El mismo sitio y el mismo elemento hace menos de 3 s (un hechizo que sigue marcando su
	# casilla): no se repite, para no gastar las 32 marcas en una.
	for i in cuenta:
		var marca := datos.get_pixel(i,0)
		if int(marca.a) == modo and tiempo-marca.b < 3.0 and Vector2(marca.r,marca.g).distance_to(p) < 0.4:
			return false
	poner(p,modo,Vector2.RIGHT,edad_inicial)
	return true

func muestra(centro: Vector2, vista: int) -> void:
	limpiar()
	editado = false
	var inicio := centro + Vector2(-4.3,0.42)
	if vista >= 2:
		inicio = centro + Vector2(1.41,-1.34)
	for i in (16 if vista < 2 else 6):
		var dir := Vector2(1.0,cos(i*0.38)*0.26).normalized() if vista<2 else Vector2(0.1,1.0).normalized()
		var p := inicio + dir.orthogonal()*(0.105 if i%2 else -0.105)
		poner(p,0,dir,3.8-i*0.19)
		inicio += dir*0.51
	if vista<2:
		poner(centro+Vector2(-3.1,-1.15),1,Vector2.RIGHT,2.4)
		poner(centro+Vector2(-1.0,-1.25),3,Vector2.RIGHT,1.6)
		poner(centro+Vector2(1.27,-1.14),2,Vector2.RIGHT,1.25)
		poner(centro+Vector2(3.35,-1.13),4,Vector2.RIGHT,0.95)
	else:
		poner(centro+Vector2(1.74,0.18),1,Vector2.RIGHT,1.5)
		poner(centro+Vector2(0,0.42),3,Vector2.RIGHT,0.65)

func enlazar(mat: ShaderMaterial) -> void:
	mat.set_shader_parameter("rastros_lab",textura)
	materiales.append(mat)

func actualizar(v: int) -> void:
	if _sucio:
		textura.update(datos)
		_sucio = false
	# La caja de las marcas vivas (el laboratorio la agrandaba sin fin: en el juego, la jugadora
	# recorre el mapa y el suelo de todo el mapa acabaría leyendo las 32 marcas).
	var hay := false
	for i in cuenta:
		var marca := datos.get_pixel(i,0)
		if tiempo-marca.b > DURA:
			continue
		var p := Vector2(marca.r,marca.g)
		limites = Rect2(p,Vector2.ZERO) if not hay else limites.expand(p)
		hay = true
	var caja := limites.grow(1.5)
	var vivas := cuenta if v>=14 and hay and tiempo-ultimo_contacto<DURA else 0
	for mat in materiales:
		mat.set_shader_parameter("etapa_lab",v)
		mat.set_shader_parameter("ahora_lab",tiempo)
		mat.set_shader_parameter("zona_lab",Vector4(caja.position.x,caja.position.y,caja.end.x,caja.end.y))
		mat.set_shader_parameter("primero_lab",siguiente if cuenta==MAXIMO else 0)
		mat.set_shader_parameter("cantidad_lab",vivas)

const PARAM := """
uniform sampler2D rastros_lab : filter_nearest, repeat_disable;
uniform int etapa_lab = 0;
uniform int cantidad_lab = 0;
uniform int primero_lab = 0;
uniform vec4 zona_lab;
uniform float ahora_lab;
struct ContactoLab {
	float pisada;
	float agua;
	float carbon;
	float hielo;
	float brote;
	float chispa;
	float roca;
	vec2 soplo;
};
ContactoLab contacto_lab(vec2 pos){
	ContactoLab f = ContactoLab(0.,0.,0.,0.,0.,0.,0.,vec2(0.));
	if(any(lessThan(pos,zona_lab.xy)) || any(greaterThan(pos,zona_lab.zw))) return f;
	for(int j=0;j<cantidad_lab;j++){
		int i = (primero_lab+j)%32;
		vec4 marca = texelFetch(rastros_lab,ivec2(i,0),0);
		float edad = ahora_lab-marca.z;
		vec2 d = pos-marca.xy;
		if(edad>12.0 || dot(d,d)>2.25) continue;
		float duracion = 1.0-smoothstep(5.5,12.0,edad);
		if(marca.w<0.5){
			if(dot(d,d)>0.073) continue;
			vec2 eje = texelFetch(rastros_lab,ivec2(i,1),0).xy;
			vec2 q = vec2(dot(d,eje),dot(d,vec2(-eje.y,eje.x)));
			float suela = min(length((q-vec2(0.060,0.))*vec2(8.7,11.0)),length((q+vec2(0.103,0.))*vec2(14.,14.)));
			f.pisada = max(f.pisada,(1.0-smoothstep(0.61,1.22,suela))*duracion);
			continue;
		}
		if(etapa_lab<15) continue;
		float r = length(d);
		float n = textureLod(ramas_lab,pos*0.31,0.0).r;
		float borde = r+0.38*(n-0.5);
		float radio = 0.82*smoothstep(0.0,0.58,edad);
		float k = duracion*(1.0-smoothstep(radio-0.22,radio+0.04,borde));
		int tipo = int(marca.w);
		if(tipo==1){ f.agua=max(f.agua,k); f.carbon *= 1.0-k; }
		if(tipo==2){ f.carbon=max(f.carbon,k); f.agua*=1.0-k; f.hielo*=1.0-k; f.brote*=1.0-k; }
		if(tipo==3){ f.hielo=max(f.hielo,k); f.carbon*=1.0-k; }
		if(tipo==4){ f.brote=max(f.brote,k); f.carbon*=1.0-k; }
		if(tipo==5) f.chispa=max(f.chispa,k*(1.0-smoothstep(0.3,2.0,edad)));
		if(tipo==6) f.roca=max(f.roca,k);
		if(tipo==7) f.soplo+=d/max(0.05,r)*(1.0-smoothstep(0.0,0.38,abs(r-edad*1.7)));
	}
	return f;
}
"""
const SUELO := """
	if(etapa_lab>=12){
		float grano12=texture(ramas_lab,pm_real*0.23).r;
		float abrigo12=max(base_lab.g, max(lab.b*0.78,copa_lab*0.72));
		float musgo12=smoothstep(0.48,0.76,grano12+abrigo12*0.36)*abrigo12;
		col=mix(col,vec3(0.105,0.205,0.038)*(0.65+grano12),musgo12*0.68*(1.0-w.b));
		float desgaste12=smoothstep(0.24,0.92,lab.g)*(1.0-w.a);
		col*=mix(vec3(1.),vec3(1.13,1.08,0.96),desgaste12*grano12);
		col*=1.0-0.21*desgaste12*smoothstep(0.55,0.82,grano12);
	}
	ContactoLab f15 = contacto_lab(pm_real);
	col *= 1.0-f15.pisada*0.44;
	if(etapa_lab>=15){
		float veta15=texture(ramas_lab,pm_real*0.62).r;
		float mojado15=max(f15.agua,e.g);
		float quemado15=max(f15.carbon,e.r);
		float hielo15=max(f15.hielo,e.b);
		col *= mix(vec3(1.),vec3(0.38,0.50,0.62),mojado15);
		col = mix(col,vec3(0.055,0.037,0.029)*(0.4+veta15),quemado15);
		float ascuas15 = quemado15*(1.0-quemado15)*smoothstep(0.44,0.70,veta15);
		EMISSION += vec3(2.4,0.42,0.04)*ascuas15;
		col = mix(col,vec3(0.26,0.56,0.76)+0.12*smoothstep(0.47,0.52,veta15),hielo15*0.82);
		col = mix(col,vec3(0.075,0.36,0.036)*(0.52+veta15),f15.brote);
		col = mix(col,mt(t,m)*(0.56+veta15),f15.roca);
		col *= 1.0-0.48*f15.roca*(1.0-smoothstep(0.0,0.04,abs(veta15-0.47)));
		EMISSION += vec3(0.44,0.67,1.)*f15.chispa*(1.0-smoothstep(0.0,0.067,abs(veta15-0.5)))*1.8;
		col += vec3(0.12,0.095,0.046)*length(f15.soplo);
	}
"""
const HIERBA := """
	ContactoLab pie15 = contacto_lab(origen.xz);
	VERTEX.y *= 1.0-0.76*pie15.pisada;
	VERTEX *= (1.0-0.89*pie15.carbon)*(1.0+0.56*pie15.brote);
	VERTEX.xz += pie15.soplo*0.25*max(VERTEX.y,0.);
	tinte *= mix(vec3(1.),vec3(0.54,0.74,0.82),pie15.agua);
	tinte = mix(tinte,vec3(0.69,1.35,1.84),pie15.hielo);
"""
const AGUA := """
	if(etapa_lab>=15){
		ContactoLab rio15 = contacto_lab(pm.xz);
		float cristal15 = rio15.hielo*agua_v5;
		float cristal_n = texture(ramas_lab,pm.xz*0.22).r;
		float fractura = 1.0-smoothstep(0.0,0.028,abs(cristal_n-0.50));
		vec3 escarcha = vec3(0.23,0.49,0.68)*(0.65+0.50*cristal_n)+0.21*fractura;
		EMISSION = mix(EMISSION,escarcha,cristal15*0.84);
		ALBEDO *= 1.0-cristal15*0.63;
		EMISSION += vec3(0.38,0.62,1.0)*rio15.chispa*smoothstep(0.55,0.74,remolino_v5);
		EMISSION += vec3(0.26)*length(rio15.soplo);
		v_spec *= 1.0-cristal15;
	}
"""
