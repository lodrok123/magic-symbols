shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;

uniform float fuerza = 1.0;
uniform float trazo = 1.0;
uniform float giro = 0.0;
uniform float pulso = 0.0;

float linea(float d, float ancho, float aa) {
	return 1.0-smoothstep(ancho-aa*0.45, ancho+aa*0.65, abs(d));
}

void fragment() {
	vec2 p = UV*2.0-1.0;
	float r = length(p);
	float a = atan(p.x,-p.y+0.00001);
	float aa = max(fwidth(r),0.006);
	float barrido = abs(a)/PI;
	float arco = smoothstep(barrido-0.09,barrido,trazo);
	float filo = linea(r-0.825,0.021,aa)*arco;
	float tramo = cos(6.0*(a+giro));
	float corona = linea(r-0.94,0.012,aa)*smoothstep(-0.4,-0.1,tramo);
	float runas = linea(abs(r-0.82)+0.32*acos(clamp(tramo,-1.0,1.0))-0.12,0.025,aa);
	// Tres hojas anudadas en torno a la semilla.
	float hoja = abs(mod(a+PI/3.0,TAU/3.0)-PI/3.0);
	vec2 q = vec2(sin(hoja),cos(hoja))*r;
	float nudo = linea(length(vec2(q.x+0.23,q.y-0.35))-0.385,0.024,aa);
	float semilla = linea(abs(p.x)*1.48+abs(p.y)-0.205,0.03,aa);
	float centro = max(semilla,nudo)*smoothstep(0.25,0.91,trazo);
	float tinta = max(centro,max(filo,max(corona,runas)*arco));
	float chispa = exp(-24.0*abs(barrido-trazo)-13.0*abs(r-0.825))*(1.0-trazo);
	float aura = exp(-10.0*abs(r-0.825))*arco + pulso*exp(-4.0*r);
	vec3 luz = mix(vec3(0.53,1.28,0.075),vec3(1.46,1.32,0.47),max(centro,runas));
	ALBEDO = vec3(0.008,0.044,0.024)+luz*tinta*(1.0+pulso)+vec3(0.52,1.0,0.025)*(0.32*aura+2.0*chispa);
	ALPHA = fuerza*clamp(0.49*trazo*(1.0-smoothstep(0.67,0.92,r))+tinta+0.52*aura+chispa,0.0,1.0);
}
