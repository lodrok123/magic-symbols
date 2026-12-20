shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, fog_disabled;
uniform sampler2D ruido : repeat_enable, filter_linear_mipmap;
uniform float edad=0.0;
uniform float fase;
void vertex(){
    vec3 o=MODEL_MATRIX[3].xyz;
    o.y+=0.08+edad*(0.69+0.14*cos(fase));
    o.x+=edad*(0.19*sin(fase)+0.085*sin(5.0*edad+fase));
    float escala=length(MODEL_MATRIX[0].xyz)*(0.41+0.79*edad);
    VERTEX.xy*=escala*vec2(1.0,1.26);
    MODELVIEW_MATRIX=VIEW_MATRIX*mat4(INV_VIEW_MATRIX[0],INV_VIEW_MATRIX[1],INV_VIEW_MATRIX[2],vec4(o,1.0));
}
void fragment(){
    vec2 p=UV*2.0-1.0;
    vec2 uv=UV+vec2(fase,edad*0.52);
    float n=texture(ruido,uv*1.35).r;
    float f=texture(ruido,uv*3.1+n*0.34).r;
    p.x+=0.17*sin(p.y*4.2+fase+edad*4.0);
    float d=length(p)+0.52*(0.5-n)+0.32*(0.5-f);
    ALBEDO=mix(vec3(0.62,0.75,0.79),vec3(1.12,1.11,1.01),n);
    ALPHA=0.46*(1.0-smoothstep(0.14,0.94,d))*smoothstep(0.0,0.095,edad)*(1.0-smoothstep(0.23,1.0,edad));
}
