shader_type spatial;
uniform vec3 tela : source_color = vec3(0.055,0.28,0.29);
uniform vec3 oro : source_color = vec3(0.85,0.63,0.30);
uniform vec2 lado = vec2(5.4,2.8);
float hilo(float x,float w){return 1.0-smoothstep(w,w+max(fwidth(x),0.003),abs(x));}
void fragment(){
 vec2 p=(UV-0.5)*lado;
 vec2 margen=lado*0.5-abs(p);
 float d=min(margen.x,margen.y);
 float r=length(p);
 float ang=atan(p.y,p.x);
 float a=hilo(d-0.055,0.012)+hilo(d-0.16,0.009);
 float t=margen.x<margen.y?p.y:p.x;
 a+=hilo(abs(fract(t*4.0)-0.5)*0.09+abs(d-0.107)-0.035,0.004);
 float s=min(lado.x,lado.y)*0.34;
 float u=r/s;
 a+=hilo(u-1.0,0.009)+hilo(u-0.91,0.006)+hilo(u-0.31,0.015);
 a+=hilo(u*(1.0+2.5*abs(sin(ang*4.0)))-0.86,0.025);
 a+=hilo(u-0.755,0.028)*smoothstep(0.92,0.98,cos(ang*16.0));
 a+=hilo(abs(abs(p.x)-lado.x*0.34)+abs(p.y)-0.11,0.012)*step(2.0,lado.x);
 float grano=fract(sin(dot(floor(p*170.0),vec2(32.7,14.9)))*4375.0);
 ALBEDO=mix(tela,oro,clamp(a,0.0,1.0))*(0.83+0.24*grano);
 ROUGHNESS=0.94;
}
