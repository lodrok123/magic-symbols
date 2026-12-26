shader_type spatial;
render_mode cull_disabled,unshaded,fog_disabled;
uniform float relevo=1.0;
uniform float primavera=0.0;
float demora(vec2 p){
    vec2 v=p*vec2(2.42,2.77);
    float manchas=sin(v.x+0.74*sin(v.y))+0.66*cos(v.y-0.64*v.x)+0.47*sin(v.x*1.76+v.y*1.4);
    float detalle=sin(p.x*11.4+p.y*5.7)*cos(p.y*9.1-0.4*p.x);
    return clamp(0.33+0.12*manchas+0.07*detalle,0.03,0.62);
}
varying vec3 tono;
void vertex(){
    vec2 p=MODEL_MATRIX[3].xz;
    float azar=INSTANCE_CUSTOM.x;
    float h=1.0-UV.y;
    float inicio=clamp(demora(p)+0.13*(azar-0.5)+INSTANCE_CUSTOM.w,0.01,0.71);
    float crece=smoothstep(inicio,inicio+0.22+0.065*INSTANCE_CUSTOM.y,primavera);
    crece *= relevo; float size=INSTANCE_CUSTOM.z*0.68;
    float brisa=sin(1.43*TIME+2.6*p.x+1.93*p.y);
    float lado=UV.x-0.5;
    vec2 derecha=normalize(vec2(INV_VIEW_MATRIX[0].x,INV_VIEW_MATRIX[0].z));
    vec3 origen=MODEL_MATRIX[3].xyz;
    float ancho=(0.037+0.043*azar)*(1.0-h*h*0.98)*sqrt(crece);
    vec2 dir=vec2(cos(6.283*INSTANCE_CUSTOM.y),sin(6.283*INSTANCE_CUSTOM.y));
    origen.xz+=derecha*lado*ancho+crece*h*h*(dir*size*0.45+vec2(0.023*brisa,0.0));
    origen.y+=h*size*crece+0.011*crece;
    POSITION=PROJECTION_MATRIX*VIEW_MATRIX*vec4(origen,1.0);
    float region=0.5+0.27*sin(2.45*p.x+0.91*p.y)+0.18*cos(p.y*4.31);
    vec3 verde=mix(vec3(0.054,0.104,0.018),vec3(0.23,0.30,0.053),region);
    vec3 punta=verde*(1.13+0.48*azar)+vec3(0.046,0.038,0.006);
    tono=mix(vec3(0.038,0.044,0.011),punta,0.16+0.84*h);
    tono*=0.69+0.31*crece;
}
void fragment(){ALBEDO=tono;}
