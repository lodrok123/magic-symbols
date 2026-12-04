shader_type spatial;
// FixedSolidMaterial.shader: el ID original era COLOR.r*255 >= 5.5.
// Nuestra malla usa COLOR como color real: el enlace envía el tipo explícito.
uniform bool residuo = false;
uniform vec3 hielo : source_color = vec3(.35,.8,.95);
uniform vec3 seco : source_color = vec3(.62,.52,.18);
uniform float suavidad = .8;
void fragment(){
 ALBEDO=residuo?seco:hielo;
 ROUGHNESS=1.0-(residuo?.22:suavidad);
 float fres=pow(1.0-clamp(dot(normalize(NORMAL),VIEW),0.0,1.0),3.0);
 EMISSION=residuo?vec3(0):hielo*fres*.12;
}
void light(){
 float difuso=clamp(dot(NORMAL,LIGHT),0.0,1.0);
 float brillo=residuo?.22:suavidad;
 float reflejo=pow(clamp(dot(NORMAL,normalize(VIEW+LIGHT)),0.0,1.0),mix(12.0,100.0,brillo));
 DIFFUSE_LIGHT+=ALBEDO*LIGHT_COLOR*(.25+.75*difuso)*ATTENUATION/3.14159265;
 SPECULAR_LIGHT+=LIGHT_COLOR*reflejo*(residuo?.12:.75)*ATTENUATION/3.14159265;
}
