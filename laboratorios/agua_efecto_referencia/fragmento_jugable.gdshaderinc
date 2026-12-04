// Óptica del ensayo sobre la geometría y los datos reales del juego.
vec3 ref_desde_profundidad(vec2 uv, mat4 pi, mat4 vi) {
	float d=texture(prof_escena,uv).r;
	vec3 ndc=vec3(uv*2.0-1.0,d);
	#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	ndc.z=d*2.0-1.0;
	#endif
	vec4 v=pi*vec4(ndc,1.0);
	return (vi*vec4(v.xyz/v.w,1.0)).xyz;
}
void fragment() {
	// Mismo recorte exacto que la orilla oficial; nunca aparece una placa
	// rectangular en terreno seco cuando un hechizo añade o quita volumen.
	if(v_c<=-orilla_banda_fuera) { discard; }
	float pf=v_prof;
	vec2 grad=v_grad;
	float y=v_pos.y;
	float borde=1.0;
	if(v_c<orilla_banda) {
		vec3 cg=campo_orilla(v_xz);
		if(cg.x<0.0) { discard; }
		float glen=max(length(cg.yz),0.0001);
		borde=cg.x/glen;
		float t=clamp(borde/(lado_trocito*PERFIL_ANCHO),0.0,1.0);
		float perfil=sqrt(max(0.0,t*(2.0-t)));
		float der=t<1.0?min(8.0,(1.0-t)/max(0.05,perfil)/(lado_trocito*PERFIL_ANCHO)):0.0;
		pf=max(0.001,v_pf*perfil);
		grad=v_grad0+cg.yz/glen*der*v_pf;
		y=v_alt-v_pf*(1.0-perfil)+orilla_mov*v_oleaje;
	}
	vec3 pm=vec3(v_pos.x,y,v_pos.z);
	vec2 ha=hielo_activo>0.5?hielo_ab(pm.xz):vec2(0.0);
	float hielo=clamp(ha.x,0.0,1.0);
	vec2 g=grad*inversesqrt(1.0+dot(grad,grad)/0.09);
	if(ondas_fuerza>0.0) {
		vec2 uv=(pm.xz-ondas_rect.xy)/ondas_rect.z;
		if(all(greaterThan(uv,vec2(0.0)))&&all(lessThan(uv,vec2(1.0)))) {
			vec2 px=1.0/vec2(textureSize(ondas,0));
			g+=vec2(texture(ondas,uv+vec2(px.x,0)).r-texture(ondas,uv-vec2(px.x,0)).r,texture(ondas,uv+vec2(0,px.y)).r-texture(ondas,uv-vec2(0,px.y)).r)/(2.0*ondas_rect.z*px)*0.45*(1.0-hielo);
		}
	}
	vec2 na=texture(ref_micro_a,pm.xz/2.1+ref_reloj*vec2(0.009,0.006)).xy*2.0-1.0;
	vec2 nb=texture(ref_micro_b,pm.xz/(2.1*0.61)+ref_reloj*vec2(-0.007,0.011)+vec2(0.31,0.57)).xy*2.0-1.0;
	vec2 micro=(na+nb)*ref_micro*(1.0-hielo);
	vec3 nm=normalize(vec3(-g.x+micro.x,1.0,-g.y+micro.y));
	NORMAL=normalize((VIEW_MATRIX*vec4(nm,0.0)).xyz);
	vec3 vista=normalize((INV_VIEW_MATRIX*vec4(VIEW,0.0)).xyz);
	vec3 geo=ref_desde_profundidad(SCREEN_UV,INV_PROJECTION_MATRIX,INV_VIEW_MATRIX);
	float columna=max(0.0,pm.y-geo.y);
	float recorrido=min(columna/max(abs(vista.y),0.18),12.0);
	vec2 desvio=(VIEW_MATRIX*vec4(vec3(-g.x,0.0,-g.y),0.0)).xy;
	vec2 ur=clamp(SCREEN_UV+desvio*0.018*clamp(recorrido,0.0,1.0)*(1.0-hielo),vec2(0.002),vec2(0.998));
	vec3 gr=ref_desde_profundidad(ur,INV_PROJECTION_MATRIX,INV_VIEW_MATRIX);
	if(gr.y>pm.y+0.03||distance(CAMERA_POSITION_WORLD,gr)<distance(CAMERA_POSITION_WORLD,pm)) { ur=SCREEN_UV; }
	vec3 fondo=texture(pantalla,ur).rgb;
	vec3 n_geo=normalize(cross(dFdx(geo),dFdy(geo)));
	float luz=causticas_luz(geo,n_geo,columna,nm.xz,ref_reloj)*0.3*(1.0-hielo);
	float claridad=smoothstep(caus_proy_luz.x,caus_proy_luz.y,dot(fondo,vec3(0.2126,0.7152,0.0722)));
	fondo=fondo*(1.0+luz*claridad)+vec3(0.12)*luz*claridad;
	vec3 trans=exp(-ref_absorcion*recorrido*(1.0+ref_turbidez*3.0));
	vec3 filtrado=fondo*trans+ref_tinte*(vec3(1.0)-trans)*(0.65+ref_turbidez);
	float fresnel=0.0204+0.9796*pow(1.0-clamp(dot(vista,nm),0.0,1.0),5.0);
	float espuma=texture(ref_espuma,pm.xz/ref_mundo).r*0.55;
	espuma=max(espuma,estela_v(pm.xz));
	espuma=max(espuma,(1.0-smoothstep(0.01,0.08,borde))*0.05);
	espuma=clamp(espuma*(1.0-hielo),0.0,0.65);
	ALBEDO=mix(vec3(0.65,0.7,0.69)*espuma,vec3(0.36,0.56,0.65),hielo);
	EMISSION=mix(mix(filtrado*(1.0-fresnel),vec3(0.64,0.7,0.69),espuma),fondo*0.15,hielo);
	ROUGHNESS=mix(mix(ref_rugosidad,0.8,espuma),0.24,hielo);
	SPECULAR=mix(0.255,0.55,hielo);
	METALLIC=0.0;
	ALPHA=1.0;
	// La presentación nueva también avisa del peligro eléctrico del juego.
	if(electricidad_activa) {
		vec2 uv=pm.xz/electricidad_extension;
		ivec2 tam=textureSize(electricidad_mapa,0);
		ivec2 cel=clamp(ivec2(floor(uv*vec2(tam))),ivec2(0),tam-ivec2(1));
		float carga=min(texelFetch(electricidad_mapa,cel,0).b,texture(electricidad_mapa,uv).b)*(1.0-hielo);
		float pliegue=caus_ruido(pm.xz*4.3+vec2(ref_reloj*1.8,0.0));
		float veta=abs(caus_ruido(pm.xz*vec2(2.4,4.2)+vec2(pliegue,-ref_reloj*2.2))-0.5);
		float hilo=1.0-smoothstep(0.018,0.11,veta);
		EMISSION*=mix(vec3(1.0),vec3(0.52,0.57,0.84),carga);
		EMISSION+=vec3(0.34,0.45,1.0)*carga*(0.13+0.48*hilo);
	}
}
