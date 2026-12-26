shader_type spatial;
render_mode blend_mix, unshaded, cull_disabled, depth_draw_never, shadows_disabled;
uniform float ribete = 0.0;
uniform float densidad = 1.;
uniform float fuego = 0.;
uniform vec3 impacto;
varying vec3 centro;

void vertex(){
	centro = MODEL_MATRIX[3].xyz;
	vec3 escala = vec3(length(MODEL_MATRIX[0].xyz),length(MODEL_MATRIX[1].xyz),length(MODEL_MATRIX[2].xyz));
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
	VERTEX *= escala;
}
float hash(vec2 p){
	vec3 a=fract(vec3(p.xyx)*vec3(0.1031,0.1030,0.0973));
	a+=dot(a,a.yzx+33.33);
	return fract((a.x+a.y)*a.z);
}
float ruido(vec2 p){
	vec2 i=floor(p);
	vec2 f=fract(p); f=f*f*(3.-2.*f);
	return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+vec2(1,1)),f.x),f.y);
}
void fragment(){
	vec2 uv = UV - 0.5;
	vec2 p = uv*5.+centro.xz*1.43+vec2(0.,TIME*0.85);
	float nube = ruido(p)*0.7+ruido(p*2.7+TIME*0.27)*0.3;
	float a = 1.-smoothstep(0.03,0.47,length(uv)+(0.5-nube)*0.26);
	float calor = fuego*exp(-1.45*distance(centro,impacto))*smoothstep(0.32,0.76,nube);
	ALBEDO = vec3(0.00065,0.00078,0.00115)+vec3(0.009,0.011,0.018)*nube*nube + vec3(1.38,0.18,0.009)*calor;
	ALBEDO += vec3(0.18,0.23,0.35)*ribete*(1.-a)*nube;
	ALPHA = a*COLOR.a*densidad*0.83;
}
