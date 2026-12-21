shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;
uniform float hoja;
uniform float apertura;
uniform float tiempo;
uniform float edad = 1.0;
uniform vec3 golpe;
uniform vec3 tono : source_color;
uniform float fuerza;
uniform int elemento;
uniform float rotura;
uniform float carga = 2.0;
uniform float sentido;
uniform vec3 energia : source_color;
varying vec3 esfera;
varying float fase;
varying float arco;

// Ruido en el espacio del escudo, continuo entre hojas y en los polos.
float azar3(vec3 p){
	p=fract(p*vec3(0.1031,0.1030,0.0973));
	p+=dot(p,p.yzx+33.33);
	return fract((p.x+p.y)*p.z);
}
float ruido3(vec3 p){
	vec3 i=floor(p);
	vec3 f=fract(p);
	f=f*f*(3.-2.*f);
	vec3 a=vec3(1.,0.,0.);
	vec3 b=a.zxy;
	vec3 c=a.yzx;
	return mix(mix(mix(azar3(i),azar3(i+a),f.x),mix(azar3(i+b),azar3(i+a+b),f.x),f.y),
	           mix(mix(azar3(i+c),azar3(i+a+c),f.x),mix(azar3(i+b+c),azar3(i+a+b+c),f.x),f.y),f.z);
}
float turbulencia(vec3 p){
	return 0.53*ruido3(p)+0.27*ruido3(p.yzx*2.08+5.4)+0.14*ruido3(p.zxy*4.3)+0.06*ruido3(p*8.95);
}
varying vec3 radial;
void vertex(){
	// La primera onda dibuja el círculo. Las hojas se levantan en parejas.
	float h = hoja - 3.0;
	arco = smoothstep(0.0,0.36,apertura);
	fase = smoothstep(0.18 + abs(h)*0.085, 0.74 + abs(h)*0.085, apertura);
	float a = (h + UV.x - 0.5) * (TAU/7.0);
	float lat = UV.y * (0.055 + (PI*0.5-0.055)*fase);
	float fundir = elemento!=0 ? smoothstep(0.05,0.27,carga)*fase : 0.;
	lat -= 0.82*(1.-UV.y)*fundir;
	esfera = vec3(sin(a)*cos(lat),sin(lat),cos(a)*cos(lat));
	float pulso = exp(-edad*12.0)*sin(edad*32.0)*sin(PI*UV.x)*sin(PI*UV.y);
	VERTEX = esfera * (1.0 - 0.06*pulso);
	// El relieve se desvanece antes del centro, donde están las grietas.
	float ola=a*7.;
	float orilla=(1.-smoothstep(0.03,0.65,esfera.y))*fase;
	float relieve=0.;
	float t=tiempo;
	VERTEX.y+=fundir*(0.19-0.19*esfera.y);
	float impacto=fuerza*exp(-edad*5.)*exp(-distance(esfera,golpe)*3.);
	if(elemento==1){
		vec3 p=esfera*7.-vec3(0.,2.8*t,0.);
		float ascua=ruido3(p)*0.68+ruido3(2.2*p)*0.32;
		float lengua=smoothstep(0.54,0.86,ascua);
		float k=fundir*smoothstep(0.,0.17,UV.y);

		VERTEX+=k*esfera*(0.094*lengua+0.007*(ascua-0.5)+0.08*impacto);
		VERTEX.y+=k*lengua*lengua*0.116;
	}else if(elemento==2){
		relieve=0.024*sin(ola+2.6*t+esfera.y*5.)+impacto*0.13*sin(edad*23.);
	}else if(elemento==3){
		relieve=0.030*sin(4.*a+4.3*t+12.*esfera.y);
	}else if(elemento==4){
		float frente_agua=distance(esfera,golpe)-edad*1.72;
		VERTEX+=esfera*fundir*(0.022*sin(4.*a+2.7*t+esfera.y*8.)+0.098*fuerza*exp(-edad*3.-abs(frente_agua)*5.)*sin(29.*frente_agua));
	}
	orilla*=smoothstep(0.,0.15,UV.y);
	radial=normalize(MODELVIEW_NORMAL_MATRIX*vec3(esfera.x,esfera.y*(1.+0.235*fundir),esfera.z));
	VERTEX.xz*=1.+orilla*relieve;
	VERTEX = mix(VERTEX,vec3(0.,0.17,0.),0.69*rotura*rotura);
}
float semilla(vec2 p){
	return fract(sin(dot(p,vec2(42.15,78.23)))*4571.75);
}
float petalo(vec2 p){
	return 1.0-smoothstep(0.72,1.0,length(p*vec2(135.,48.)));
}
// El reloj de cada hoja empieza cuando la alcanza el frente del abanico.
// Coordenadas de arco para mantener el tamaño al subir por la cúpula.
vec4 estela_elemental(vec2 uv, float segundos, float lado, float panel, int tipo, float px) {
	float u = uv.x-0.5;
	float lat = uv.y*PI*0.5;
	float avance = lado==0.0 ? abs(u)*2.0 : 0.5+lado*u;
	float t = segundos-0.145*avance;
	float vida = smoothstep(0.0,0.07,t)*(1.0-smoothstep(0.86,1.42,t));
	float ancho = max(0.36,cos(lat))*TAU/7.0;
	float sentido_giro = lado==0.0 ? 1.0 : lado;
	vec3 color = vec3(0.0);
	float opacidad = 0.0;
	if(tipo==1 || tipo==2) {
		// El instante de desprendimiento depende de la posición de cada partícula.
		float calor = 0.0;
		float centro = 0.0;
		float brillo = 0.0;
		float piel = 0.0;
		for(int j=0;j<9;j++) {
			vec2 clave = vec2(panel+1.0,float(j)+1.0);
			float a = semilla(clave);
			float b = semilla(clave+13.8);
			float c = semilla(clave+41.2);
			float x0 = (float(j)+0.25+0.5*a)/9.0-0.5;
			float nace = lado==0.0 ? abs(x0)*2.0 : 0.5+lado*x0;
			float edad_local = segundos-0.145*nace-0.30*b;
			float f = clamp(edad_local/(0.56+0.53*c),0.0,1.0);
			float subir = 0.12+0.17*a+f*(0.39+0.49*b);
			float vaiven = sin(f*8.0+TAU*c);
			vec2 q = vec2((u-x0)*ancho,lat-subir);
			if(tipo==1) {
				// Ascua arrastrada por aire caliente, con núcleo y cola afilada.
				q.x -= 0.042*vaiven*f+sentido_giro*0.045*f;
				q.x -= q.y*0.34*cos(8.0*f+TAU*c);
				q.y *= 0.34+0.3*c;
				float radio = (0.008+0.014*a)*(1.0-0.52*f);
				float d = length(q);
				float pulso = (0.78+0.22*sin(29.0*f+TAU*a))*smoothstep(0.0,0.06,f)*(1.0-smoothstep(0.58,1.0,f));
				centro += pulso*(1.0-smoothstep(radio*0.45,radio+px,d));
				calor += pulso*exp(-d*25.0);
			} else {
				// La película se estira, sube, estalla y deja un cerco fino.
				q.x += 0.023*vaiven;
				q.y *= 0.94+0.10*sin(f*9.0+c*TAU);
				float radio = (0.029+0.057*a)*smoothstep(0.0,0.23,f)*(1.0+0.55*smoothstep(0.78,1.0,f));
				float d = length(q);
				float pulso = smoothstep(0.0,0.12,f)*(1.0-smoothstep(0.82,1.0,f));
				float borde = 1.0-smoothstep(0.002,0.009+px,abs(d-radio));
				float reflejo = 1.0-smoothstep(0.003,0.016+px,length(q-vec2(-0.37,0.48)*radio));
				piel += pulso*(1.0-smoothstep(0.0,radio+px,d));
				centro += pulso*borde;
				brillo += pulso*reflejo;
			}
		}
		float margen = 1.0-smoothstep(0.44,0.5,abs(u));
		if(tipo==1) {
			color = vec3(3.2,0.39,0.015)*calor+vec3(2.8,1.8,0.36)*centro;
			opacidad = calor*0.54+centro;
		} else {
			color = vec3(0.52,1.2,0.055)*centro+vec3(0.07,0.44,0.01)*piel+vec3(1.7,2.1,1.1)*brillo;
			opacidad = 0.75*centro+0.23*piel+brillo;
		}
		vida *= margen;
	} else if(tipo==3) {
		// Dos hebras de humo se enroscan en sentidos opuestos alrededor del abanico.
		vec2 q = vec2((u-0.06*sin(4.0*t+panel))*ancho,lat-0.37-0.29*t);
		float r = length(q);
		float giro = atan(q.y,q.x+0.00001)*sentido_giro+19.0*r-6.7*t;
		float volumen = (1.0-smoothstep(0.11,0.405,r))*smoothstep(0.005,0.054,r);
		float nube = 0.5+0.5*cos(2.0*giro+0.65*sin(17.0*q.y+3.0*t));
		float hebra = pow(nube,4.0)*volumen;
		color = vec3(0.58,0.19,1.05)*volumen*nube+vec3(0.68,0.53,0.91)*hebra;
		opacidad = 0.45*volumen*nube+0.46*hebra;
		vida *= 1.0-smoothstep(0.38,0.5,abs(u));
	} else if(tipo==4) {
		// Tres ondas concéntricas nacen en cada hoja, con cresta y valle.
		float d = length(vec2(u*ancho,lat-0.31));
		float espuma = 0.0;
		float agua = 0.0;
		for(int i=0;i<3;i++) {
			float radio = (segundos-0.085-0.185*float(i))*0.92;
			float peso = smoothstep(0.0,0.06,radio)*(1.0-smoothstep(0.36,0.85,radio));
			float delta = d-radio+0.009*sin(u*15.0+7.0*t);
			espuma += peso*(1.0-smoothstep(0.002,0.014+px,abs(delta)));
			agua += peso*exp(-abs(delta+0.035)*26.0);
		}
		color = vec3(0.53,1.4,1.6)*espuma+vec3(0.0,0.24,0.65)*agua;
		opacidad = 0.85*espuma+0.39*agua;
		vida *= 1.0-smoothstep(0.40,0.5,abs(u));
	}
	return vec4(color,opacidad)*vida;
}


void fragment(){
	float u = UV.x - 0.5;
	float y = esfera.y;
	float x = hoja+u;
	float inicio = abs(x-3.0)/3.5;
	float visible = smoothstep(inicio-0.05,inicio+0.005,arco);
	float fresnel = 1.0-abs(dot(normalize((mat3(VIEW_MATRIX * MODEL_MATRIX)*esfera)),VIEW));
	float filo = pow(clamp(fresnel,0.,1.),7.);
	float pixel = max(fwidth(y),0.0025);
	float aro = 1.0-smoothstep(0.,max(0.012,pixel*1.65),abs(y-0.012));
	aro += 0.54*(1.0-smoothstep(0.,max(0.006,pixel),abs(y-0.041)));
	vec2 flor = vec2(abs(u)*0.89,y-0.052);
	float hojas = petalo(flor-vec2(0.,0.027)) + petalo(mat2(vec2(0.65,0.76),vec2(-0.76,0.65))*(flor-vec2(0.022,0.013)));
	float borde = 1.0-smoothstep(0.,max(fwidth(u)*1.5,0.008),0.5-abs(u));
	float frente = (1.0-smoothstep(0.,0.018,1.0-UV.y))*(1.0-smoothstep(0.86,1.,fase));
	float d = distance(esfera,golpe);
	float onda = exp(-4.0*abs(d-edad*1.85))*pow(max(0.,cos(52.0*(d-edad*1.85))),5.);
	float pulso = fuerza*exp(-edad*6.);
	float brillo = pulso*(0.24+2.6*onda+4.*exp(-14.*d));

	vec2 celda = vec2(x*13.,y*15.-tiempo*1.5);
	float azar = semilla(floor(celda));
	vec2 q = fract(celda)-0.5;
	float mota = smoothstep(0.82,1.,azar)*(1.-smoothstep(0.,0.105,length(q)))*(0.65+0.35*sin(tiempo*4.+azar*119.));
	// Los motivos conservan su escala aparente en la cámara cenital.
	float mascara=1.-smoothstep(0.58,0.91,y);
	float t=tiempo;
	float golpe_local=fuerza*exp(-edad*4.5)*exp(-d*2.7);
	if(elemento!=0) hojas=0.;
	float linea = aro+hojas+filo*1.15+frente+0.24*exp(-max(0.,y)*8.)+borde*(0.04+0.68*(1.-fase)+pulso);
	float luz = linea + brillo + mota;
	ALBEDO = tono*(0.9+1.6*luz)+vec3(0.42*linea+brillo+0.64*mota);
	float alpha = 0.035+0.24*pow(fresnel,2.)+luz;
	if(elemento==1){
		// Corrientes en espiral con velocidades diferentes para llama y rescoldo.
		vec3 n=normalize(esfera);
		float ang=0.82*t+1.48*n.y;
		vec3 p=vec3(n.x*cos(ang)-n.z*sin(ang),n.y,n.x*sin(ang)+n.z*cos(ang));
		p=p*3.85-vec3(0.,1.43*t,0.);
		float nube=turbulencia(p);
		float pliegue=turbulencia(p*1.76+vec3(nube*3.5,nube*1.9-t*0.73,nube*4.8));
		float rugosidad=ruido3(p*9.-vec3(0.,t*3.,0.));
		float calor=0.57*nube+0.43*pliegue+0.065*(rugosidad-0.5);
		float llama=smoothstep(0.536,0.69,calor);
		float vena=1.-smoothstep(0.002,0.042,abs(pliegue-0.57));
		float fuego=llama*(0.55+0.68*vena)+0.32*vena*smoothstep(0.46,0.61,nube);
		float cara=abs(dot(normalize(radial),VIEW));
		float orbe=1.-smoothstep(0.04,0.30+0.32*(pliegue-0.5),cara);
		float halo=exp(-5.4*cara);
		float corona=orbe*(0.51+0.93*llama+0.36*rugosidad);
		float anillo=1.-smoothstep(0.004,0.014+fwidth(UV.y),UV.y);
		float pie=exp(-UV.y*45.);
		float chispa=2.2*exp(-abs(d-edad*1.6)*19.)*pulso*(0.2+llama)+golpe_local*(1.1+2.6*fuego)+pulso*onda*1.45;
		float intensidad=corona+1.23*anillo+chispa;
		ALBEDO=vec3(1.,0.146,0.006)*(0.64+fuego*1.38+halo*0.9+pie);
		ALBEDO+=vec3(2.62,1.06,0.18)*intensidad+vec3(0.96,0.47,0.048)*fuego*fuego;
		float desgarro=smoothstep(0.25,0.57,calor+0.28*cara);
		alpha=0.016+0.65*fuego+0.61*halo+0.86*intensidad+0.37*pie+frente;
		alpha*=mix(0.17+0.83*desgarro,1.,smoothstep(0.05,0.26,cara)+anillo);
	}
	if(elemento==5){
		float halo=pow(fresnel,3.);
		float polvo=ruido3(esfera*17.+vec3(0.,-tiempo*0.49,0.));
		float fractura=1.-smoothstep(0.004,0.048,abs(polvo-0.58));
		ALBEDO=vec3(0.44,0.23,0.095)+vec3(1.48,0.86,0.24)*(halo+aro+golpe_local*(1.+fractura));
		alpha=0.018+0.37*halo+0.4*aro+golpe_local*(0.34+fractura)+0.085*fractura;
	}
	if(elemento>=2 && elemento<=4){
		// El limbo y el círculo inferior comparten perfil con la resina.
		vec3 n=normalize(esfera);
		float cara=abs(dot(normalize(radial),VIEW));
		float halo=exp(-5.4*cara);
		float pie=exp(-UV.y*45.);
		float anillo=1.-smoothstep(0.004,0.014+fwidth(UV.y),UV.y);
		float margen=1.-smoothstep(0.04,0.30,cara);
		float brillo_borde=margen+1.23*anillo;
		float interior=0.;
		float golpe_fx=golpe_local;
		vec3 profundo;
		vec3 vivo;
		vec3 reflejo=vec3(0.);
		float ang=atan(n.x,n.z+0.00001);
		if(elemento==2){
			// Una película de gel con bolsas de aire que ascienden, se estiran y revientan.
			float viscosa=turbulencia(n*4.-vec3(0.,0.92*t,0.));
			float gel=smoothstep(0.57,0.73,viscosa);
			float pompas=0.;
			float punto=0.;
			for(int j=0;j<2;j++){
				float capa=float(j);
				vec2 uv=vec2(x*(1.+capa),UV.y*(6.+4.*capa)-t*(0.62+0.22*capa));
				uv.x+=0.092*sin(3.*ang+t*1.6+y*6.);
				float sem=semilla(floor(uv)+capa*9.3);
				vec2 q=fract(uv)-0.5;
				q.y*=1.02+0.11*sin(t*4.+sem*22.);
				float radio=0.11+0.23*sem;
				float k=smoothstep(0.26,0.65,sem)*mascara*smoothstep(0.0,0.09,UV.y);
				pompas+=k*(1.-smoothstep(0.003,0.041+0.017*capa,abs(length(q)-radio)));
				punto+=k*(1.-smoothstep(0.019,0.092,length(q-radio*vec2(-0.45,0.53))));
			}
			profundo=vec3(0.10,0.64,0.018);
			vivo=vec3(1.02,2.16,0.12);
			interior=0.36*gel+0.46*pompas+0.76*punto;
			reflejo=vec3(0.69,0.96,0.16)*pompas+vec3(1.3,1.4,0.71)*punto;
			brillo_borde*=0.69+0.63*viscosa;
			golpe_fx*=0.87+2.6*pompas+gel;
		}else if(elemento==3){
			// Corrientes de humo enroscadas, con huecos transparentes entre ellas.
			float a=1.07*t+2.9*y;
			vec3 p=vec3(n.x*cos(a)-n.z*sin(a),n.y,n.x*sin(a)+n.z*cos(a));
			float nube=turbulencia(p*3.1-vec3(0.,0.44*t,0.));
			float velo=turbulencia(5.5*p+vec3(2.*nube,-0.75*t+3.*nube,nube));
			float giro=sin(4.*ang+12.*y+4.3*t+5.*nube+2.*velo);
			float seda=smoothstep(0.16,1.,giro)*mascara;
			float humo=smoothstep(0.39,0.69,0.62*nube+0.38*velo);
			profundo=vec3(0.105,0.019,0.26);
			vivo=vec3(1.24,0.42,2.45);
			interior=0.54*humo+0.37*seda;
			reflejo=vec3(0.59,0.28,1.15)*seda*(0.23+1.32*velo);
			brillo_borde*=0.55+0.74*humo+0.24*seda;
			golpe_fx*=0.3+2.4*pow(max(0.,cos(22.*d+giro-edad*13.)),3.);
		}else{
			// Cáusticas y frentes concéntricos que recorren la superficie del agua.
			float deriva=turbulencia(n*4.8+vec3(0.,t*0.88,t*0.48));
			float nivel=UV.y+0.026*sin(ang*4.+t*2.7)+0.085*(deriva-0.5);
			float ola=pow(0.5+0.5*cos(31.416*nivel-2.8*t),18.)*mascara;
			float rizo=pow(0.5+0.5*cos(39.*nivel+3.1*t),26.)*mascara;
			float luz_agua=1.-smoothstep(0.004,0.048,abs(deriva-0.56));
			profundo=vec3(0.008,0.36,0.76);
			vivo=vec3(0.26,1.58,2.15);
			interior=0.36*ola+0.17*rizo+0.14*luz_agua;
			reflejo=vec3(0.36,0.82,1.)*(ola+0.48*rizo+0.56*luz_agua);
			brillo_borde*=0.80+0.36*luz_agua;
			golpe_fx=0.22*golpe_local+1.9*fuerza*exp(-edad*2.7-abs(d-edad*1.72)*3.)*pow(max(0.,cos(32.*(d-edad*1.72))),5.);
		}
		ALBEDO=profundo*(0.73+interior+halo+pie)+vivo*(brillo_borde+golpe_fx)+reflejo;
		alpha=0.024+interior+0.59*halo+0.82*(brillo_borde+golpe_fx)+0.38*pie+frente;
	}

	if (carga >= 0.0 && carga < 0.52) {
		// El primer panel abre dos frentes que recorren la esfera por ambos lados.
		float paso = sentido==0.0 ? abs(u)*2.0 : 0.5+sentido*u;
		float t = carga-paso*0.145;
		float retraso = abs(UV.y-0.18)*0.135;
		float dt = t-retraso;
		float estela = smoothstep(-0.02,0.025,dt)*(1.-smoothstep(0.025,0.20,dt));
		float onda_luz = exp(-abs(dt)*54.0);
		float junta = (1.-smoothstep(0.004,0.035,0.5-abs(u)))*(1.-smoothstep(0.12,0.41,carga));
		float arco_luz = exp(-abs(t)*32.)*exp(-abs(y-0.28)*9.);
		float borde_luz = junta+arco_luz+aro*estela;
		float velo = (0.32*estela+0.76*onda_luz)*(1.-0.65*smoothstep(0.72,1.,y));
		ALBEDO += energia*(1.55*velo+1.04*borde_luz)+vec3(0.27*onda_luz+0.42*borde_luz);
		alpha += 0.39*velo+0.64*borde_luz;
	}
	if (elemento!=0 && elemento!=5 && carga>=0.055 && carga<1.57) {
		vec4 rastro = estela_elemental(UV,carga,sentido,hoja,elemento,clamp(pixel,0.003,0.013));
		ALBEDO += rastro.rgb;
		alpha += rastro.a;
	}
	ALPHA = clamp(alpha,0.,1.)*visible*(1.-smoothstep(0.,0.91,rotura));
}
