shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, fog_disabled;
uniform sampler2D ruido : repeat_enable, filter_linear_mipmap;
uniform float transcurrido=0.0;
varying vec2 reloj_marca;

uniform vec3 contacto;
uniform float retirada=0.0;
uniform float primavera=0.0;
float demora(vec2 p){
    vec2 v=p*vec2(2.42,2.77);
    float manchas=sin(v.x+0.74*sin(v.y))+0.66*cos(v.y-0.64*v.x)+0.47*sin(v.x*1.76+v.y*1.4);
    float detalle=sin(p.x*11.4+p.y*5.7)*cos(p.y*9.1-0.4*p.x);
    return clamp(0.33+0.12*manchas+0.07*detalle,0.03,0.62);
}
varying vec2 plano;
void vertex(){
    reloj_marca=INSTANCE_CUSTOM.xy;
    plano=(MODEL_MATRIX*vec4(VERTEX,1.0)).xz;
}
void fragment(){
    float edad=clamp((transcurrido-reloj_marca.x)/max(0.01,reloj_marca.y),0.0,1.0);
    float secado=0.5-0.5*cos(PI*clamp((transcurrido-1.7)/8.0,0.0,1.0));
    vec2 p=UV*2.0-1.0;
    vec2 q=plano*0.68;
    float gr=texture(ruido,q).r;
    float fin=texture(ruido,q*4.9).r;
    float costra=texture(ruido,q*2.15+0.34*gr).r;
    float d=length(p)+0.58*(gr-0.5)+0.30*(fin-0.5);
    float linea=1.0-smoothstep(0.006,0.038,abs(costra+0.13*fin-0.584));
    float puntos=smoothstep(0.615,0.694,fin+0.23*(gr-0.48));
    float tiempo=edad+0.37*(0.5-gr)+0.55*(0.5-fin);
    float calor=1.0-smoothstep(0.0,0.76,tiempo);
    float brillo=max(linea*smoothstep(0.39,0.71,gr)*0.82,puntos);
    vec3 carbon=mix(vec3(0.038,0.026,0.019),vec3(0.078,0.019,0.007),calor);
    // Las manchas comparten coordenadas de mundo entre casillas.
    float frio=smoothstep(0.06,0.84,edad);
    float humedo=smoothstep(0.06,0.44,edad);
    vec2 s=plano*vec2(2.75,4.4);
    s+=vec2(0.54*sin(s.y*1.27)+0.4*cos(s.x*2.35),0.72*sin(s.x+0.7*cos(s.y)));
    float relieve=0.43+0.13*sin(s.x+sin(0.58*s.y))+0.115*cos(s.y+0.6*s.x)
        +0.082*sin(1.57*s.y-1.14*s.x)+0.18*(gr-0.25)+0.08*(costra-0.3);
    float borde=0.535+0.042*sin(plano.x*3.1+plano.y*1.6);
    // Una sola superficie de agua para las marcas solapadas.
    float distancia=length(plano-contacto.xz);
    float drenaje=clamp(0.13*sin(plano.x*1.6+plano.y)+0.085*(distancia-2.0),-0.17,0.17);
    float avance=clamp(secado+drenaje*4.0*secado*(1.0-secado),0.0,1.0);
    float orilla=borde+0.20*avance+0.15*avance*avance;
    float agua=smoothstep(orilla-0.052,orilla+0.037,relieve);
    float pelicula=smoothstep(orilla-0.21,orilla-0.01,relieve)*(1.0-smoothstep(0.64,1.0,avance));
    humedo*=1.0-smoothstep(0.52,0.97,avance);
    float ceniza=smoothstep(0.18,0.79,fin*0.65+costra*0.35);
    vec3 mate=mix(vec3(0.038,0.026,0.019),vec3(0.114,0.081,0.053),ceniza);
    mate*=0.75+0.38*gr;
    vec2 reflejo_uv=plano*vec2(0.35,1.52)+vec2(0.019*TIME,0.025*sin(TIME*1.4+plano.x));
    float cielo=clamp(0.35+0.27*sin(plano.y*13.0+1.6*sin(plano.x*3.0)+0.7*sin(TIME*1.5))+0.34*texture(ruido,reflejo_uv+0.08*costra).r,0.0,1.0);
    float filo=(1.0-smoothstep(0.002,0.023,abs(relieve-orilla)))*smoothstep(0.44,0.63,cielo);
    float luz=smoothstep(0.55,0.74,cielo+0.062*(fin-0.5));
    float dist=length(plano-contacto.xz);
    float ondas=sin(28.0*dist-edad*31.0)*exp(-4.2*edad);
    vec3 charco=mix(vec3(0.026,0.043,0.052),vec3(0.085,0.157,0.195),cielo);
    charco+=vec3(0.15,0.21,0.23)*(luz+0.16*ondas);
    // Las cenizas se aclaran al secarse. El carbón permanece.
    mate*=mix(0.87,1.24,smoothstep(0.13,0.97,avance));
    mate=mix(mate,vec3(0.030,0.036,0.036),0.48*pelicula);
    charco=mix(charco,mate,0.41*avance);
    carbon=mix(carbon,mate,frio);
    carbon=mix(carbon,charco,agua*humedo*0.80)+vec3(0.085,0.126,0.155)*filo*humedo;
    ALBEDO=carbon+vec3(2.45,0.065+0.77*calor,0.024)*brillo*calor*(0.91+0.09*sin(8.0*TIME+gr*22.0));
    float inicio=clamp(0.05+0.58*demora(plano)+0.19*(1.0-smoothstep(0.25,1.05,d))+0.12*(0.5-gr)+0.065*(0.5-fin),0.04,0.52);
    float musgo=smoothstep(inicio-0.07,inicio+0.37,primavera)*smoothstep(0.0,0.12,primavera);
    float sano=smoothstep(inicio+0.12,inicio+0.48,primavera);
    vec3 tierra=mix(vec3(0.077,0.042,0.020),vec3(0.18,0.106,0.042),costra);
    vec3 prado=mix(vec3(0.055,0.087,0.019),vec3(0.18,0.23,0.045),clamp(gr+0.4*fin,0.0,1.0));
    ALBEDO=mix(mix(ALBEDO,tierra,musgo),prado,sano);
    ALPHA=(1.0-retirada)*0.82*(1.0-smoothstep(0.36,0.99,d))*(1.0-0.95*sano);
}
