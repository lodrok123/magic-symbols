shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, fog_disabled;
uniform float fase;
uniform float frio = 0.0;
uniform float limite=0.0;
uniform vec2 desvio;
uniform float demora;
varying vec2 planta;
uniform int tipo = 0;
uniform float fuerza = 1.0;
uniform float final_fuego = 0.0;
uniform bool suelo = false;
uniform sampler2D ruido : repeat_enable, filter_linear_mipmap;
void vertex(){
    planta=(MODEL_MATRIX*vec4(VERTEX,1.0)).xz-MODEL_MATRIX[3].xz+desvio;
    if(!suelo){
        vec3 esc = vec3(length(MODEL_MATRIX[0].xyz),length(MODEL_MATRIX[1].xyz),1.0);
        VERTEX.y = (VERTEX.y+0.5)*(1.0-0.64*final_fuego)-0.5;
        if(limite>0.0){
            vec3 derecha=normalize(vec3(INV_VIEW_MATRIX[0].x,0.0,INV_VIEW_MATRIX[0].z));
            mat4 vertical=mat4(vec4(derecha*esc.x,0.0),vec4(0.0,esc.y,0.0,0.0),vec4(cross(derecha,vec3(0,1,0)),0.0),MODEL_MATRIX[3]);
            planta=(vertical*vec4(VERTEX,1.0)).xz-MODEL_MATRIX[3].xz+desvio;
            MODELVIEW_MATRIX=VIEW_MATRIX*vertical;
        }else MODELVIEW_MATRIX = VIEW_MATRIX*mat4(vec4(INV_VIEW_MATRIX[0].xyz*esc.x,0.0),vec4(INV_VIEW_MATRIX[1].xyz*esc.y,0.0),vec4(INV_VIEW_MATRIX[2].xyz,0.0),MODEL_MATRIX[3]);
    }
}
float punta(float x,float y,float a,float ancho,float alto,float curva,float t){
    float h = clamp(y/alto,0.0,1.0);
    float centro = a*(1.0+0.38*h)+h*(curva*sin(5.1*h-t)+0.085*sin(9.0*h-1.6*t));
    float r = ancho*pow(max(0.0,1.0-h),0.81)*(0.71+0.43*sin(4.0*h+0.38*sin(t)));
    return (r-abs(x-centro))/ancho-2.0*max(0.0,y-alto);
}
void fragment(){
    float t = TIME*(tipo==1 ? 5.85 : (tipo==2 ? 2.45 : 3.35))+fase;
    vec2 p = UV*2.0-1.0;
    float y = 1.0-UV.y;
    float a;
    vec3 col;
    if(suelo){
        float gr = texture(ruido,p*1.4+fase).r;
        float fin = texture(ruido,p*6.0+fase).r;
        float d = length(p)+0.38*(gr-0.5)+0.16*(fin-0.5);
        float linea = 1.0-smoothstep(0.012,0.059,abs(gr+0.17*fin-0.59));
        float vivo = linea*smoothstep(0.32,0.67,fin)*(0.76+0.24*sin(t+11.0*gr+5.0*p.x));
        col=mix(vec3(0.075,0.016,0.008),vec3(0.46,0.059,0.003),1.0-smoothstep(0.13,0.76,d));
        col+=vec3(1.48,0.36,0.02)*vivo;
                float rescoldo=1.0-smoothstep(0.04,0.98,frio+(0.5-gr)*0.46+(0.5-fin)*0.38+d*0.12);
        float puntos=smoothstep(0.52,0.69,fin+gr*0.13);
        col+=vec3(1.58,0.46,0.035)*puntos*(0.66+0.29*sin(7.0*gr+t));
        col=mix(vec3(0.034,0.019,0.016),col*vec3(1.0,0.32+0.68*rescoldo,0.1+0.9*rescoldo),rescoldo);
        a=0.99*(1.0-smoothstep(0.66,0.99,d))*(1.0-final_fuego);
    }else{
        vec2 st = vec2(p.x*0.68+fase, y*0.92-TIME*0.75);
        float n=texture(ruido,st).r-0.5;
        float f=texture(ruido,st*2.6+n*0.23).r-0.5;
        float x=p.x+(0.21*n+0.108*f)*(0.45+y);
        float h=y+(n*0.19+f*0.10)*y;
        float m=punta(x,h,0.0,0.43,0.78+0.105*sin(t),0.22,t);
        m=max(m,punta(x,h,-0.32,0.23,0.46+0.105*sin(t*1.23+1.6),0.12,t+2.6));
        m=max(m,punta(x,h,0.28,0.24,0.55+0.12*sin(t*0.87+3.1),0.14,t-1.75));
        if(tipo==1){
            float eje = x-0.18*h*h*sin(0.7*t);
            m=max(punta(eje,h,0.0,0.48,0.81+0.10*sin(t),0.28,t),punta(eje,h,-0.27,0.24,0.39+0.13*sin(t+0.8),0.21,t+1.6));
        }else if(tipo==2){
            m=punta(x,h,0.0,0.59,0.79+0.044*sin(t),0.105,t);
            m=max(m,punta(x,h,0.31,0.28,0.48+0.069*sin(t+1.7),0.10,t-1.6));
            m=max(m,punta(x,h,-0.34,0.26,0.42+0.06*sin(t-0.9),0.08,t+1.3));
        }
        m+=0.21*n+0.14*f;
        float calor = clamp(0.26+0.84*m-0.42*y+0.32*n+0.25*f,0.0,1.0);
        col=mix(vec3(0.73,0.048,0.004),vec3(1.42,0.30,0.012),smoothstep(0.02,0.51,calor));
        col=mix(col,vec3(1.66,1.02,0.24),smoothstep(0.51,0.96,calor));
        a=smoothstep(-0.09,0.095,m)*smoothstep(0.0,0.14,y+n*0.08)*(1.0-smoothstep(0.82,0.99,y));
        a*=1.0-smoothstep(0.0,1.0,final_fuego+0.32*n*final_fuego);
    }
    ALBEDO=col;
    if(limite>0.0){
        float r=length(planta)/limite;
        a*=1.0-smoothstep(0.79,1.0,r);
    }
    ALPHA=a*fuerza;
}
