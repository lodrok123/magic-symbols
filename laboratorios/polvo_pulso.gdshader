shader_type spatial;
render_mode unshaded, cull_disabled;
uniform float segundos = -1.0;

void vertex(){
	// CUSTOM contiene el instante de salida, duración, deriva y velocidad vertical.
	float edad = segundos - INSTANCE_CUSTOM.x;
	float t = clamp(edad / INSTANCE_CUSTOM.y,0.0,1.0);
	float semilla = float(INSTANCE_ID);
	float fino = fract(semilla*0.618034);
	vec3 v = vec3(INSTANCE_CUSTOM.z, INSTANCE_CUSTOM.w,0.18*sin(semilla*7.1));
	vec3 viaje = t*v;
	viaje.y -= (0.28 + 0.38*fino)*t*t;
	viaje.x += 0.26*t*t + 0.042*sin(semilla+7.0*t)*t;
	float radio = (0.004+0.010*fino*fino)*(1.0-smoothstep(0.32,1.0,t))*step(0.0,edad);
	VERTEX = VERTEX*radio + viaje;
}
void fragment(){
	float d = length(UV-vec2(0.5));
	ALBEDO = COLOR.rgb * 0.84;
	ALPHA = 0.87*(1.0-smoothstep(0.16,0.50,d));
}
