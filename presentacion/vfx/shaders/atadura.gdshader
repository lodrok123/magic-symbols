shader_type spatial;
render_mode cull_disabled, unshaded;
uniform float edad = 0.;
uniform float fuerza = 1.;
uniform float carbon = 0.;
varying float punta;
varying float luz;

void vertex(){
	float i = float(INSTANCE_ID);
	float u = VERTEX.y+.5;
	float k = smoothstep(0.,.21,edad)*fuerza*(1.-smoothstep(.24,1.,carbon));
	float t = u*k;
	float ang = i*6.283185/7.+(1.68+.26*cos(i*4.))*t;
	float r = .55-.285*smoothstep(0.,.62,t)+.068*sin(t*8.+i)+.12*smoothstep(.78,1.,t);
	float alto = (.45+.12*cos(i*2.7))*t+.07*sin(3.14*t);
	vec2 borde = VERTEX.xz*(.167-.092*u)*k;
	VERTEX = vec3(cos(ang)*r+borde.x,alto-.025,sin(ang)*r+borde.y);
	punta = u;
	luz = .5+.5*dot(NORMAL.xz,vec2(.65,.75));
}
void fragment(){
	float veta = .5+.5*cos(UV.x*31.+punta*4.);
	vec3 madera = mix(vec3(.085,.022,.006),vec3(.55,.235,.047),luz*(.63+.37*veta));
	vec3 brote = mix(vec3(.056,.25,.014),vec3(.63,1.08,.12),luz);
	vec3 col = mix(madera,brote,smoothstep(.61,.86,punta));
	float quema = smoothstep(0.,.32,carbon+punta*.23-.22);
	ALBEDO = mix(col,vec3(.045,.018,.012),quema)+vec3(2.,.36,.018)*4.*quema*(1.-quema);
}
