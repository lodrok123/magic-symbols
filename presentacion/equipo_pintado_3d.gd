extends RefCounted

## Acabado común de la cubierta articulada, el libro del cinto y el brazal.
## Los engarces y la piedra conservan sus propios materiales de juego.
const CODIGO := """
shader_type spatial;
render_mode cull_disabled, specular_disabled;
stencil_mode write, compare_always, 1;
uniform sampler2D pigmento : source_color, filter_linear_mipmap;
uniform sampler2D metales : filter_linear_mipmap;
uniform bool es_brazal = false;

void fragment() {
	vec3 base = texture(pigmento, UV).rgb;
	vec3 mancha = texture(pigmento, UV, 1.15).rgb;
	float metal = smoothstep(0.24,0.78,texture(metales,UV).b);
	vec3 n = normalize(mat3(INV_VIEW_MATRIX)*NORMAL);
	vec2 q = vec2(UV.x+UV.y*0.26,UV.y)*vec2(102.,264.);
	float pincel = sin(q.y+1.6*sin(q.x))*cos(q.x*0.71-0.31*q.y);
	pincel *= 1.0-smoothstep(0.75,3.0,length(fwidth(q)));
	float valor = dot(n,normalize(vec3(-0.43,0.79,0.46)))+0.07*pincel;
	float medio = smoothstep(-0.42,-0.06,valor);
	float alto = smoothstep(0.36,0.68,valor);
	vec3 tinta = mix(base,mancha,0.27)*(1.0+0.07*pincel);
	float verde = smoothstep(0.0,0.045,base.g-base.r*0.70)*(1.0-smoothstep(0.19,0.42,base.r));
	if (!es_brazal) {
		tinta *= mix(vec3(1.0),vec3(0.84,1.28,1.03),verde);
	}
	vec3 tono = mix(vec3(0.68,0.78,1.02),vec3(1.04,1.00,1.0),medio);
	tono = mix(tono,vec3(1.15,1.12,1.02),alto);
	float banda = smoothstep(0.45,0.59,valor)*(1.0-smoothstep(0.69,0.83,valor));
	float borde = 1.0-smoothstep(0.05,0.43,abs(dot(normalize(NORMAL),VIEW)));
	vec3 oro = vec3(1.0,0.65,0.24)*metal*(0.125*banda+0.052*borde);
	ALBEDO = tinta*tono*mix(0.94,0.72,metal)+oro;
	EMISSION = sqrt(max(tinta,vec3(0.0)))*mix(vec3(0.053,0.052,0.07),vec3(0.094,0.076,0.038),alto)+oro*0.38;
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
}
void light() {
	float v = dot(NORMAL,LIGHT);
	float luz = 0.23+0.40*smoothstep(-0.26,0.10,v)+0.37*smoothstep(0.32,0.73,v);
	DIFFUSE_LIGHT += LIGHT_COLOR * ATTENUATION * luz / PI;
}
"""

static func aplicar(raiz: Node3D, brazal: bool) -> void:
	for nodo in raiz.find_children("*","MeshInstance3D",true,false):
		var mi := nodo as MeshInstance3D
		if mi.mesh == null:
			continue
		for i in mi.mesh.get_surface_count():
			var base := mi.get_active_material(i) as StandardMaterial3D
			if base == null or base.albedo_texture == null or base.metallic_texture == null:
				continue
			if brazal and base.resource_name != "brazal":
				continue
			var mat := ShaderMaterial.new()
			mat.shader = MaterialPersonaje3D._shader_de(CODIGO)
			mat.set_shader_parameter("pigmento",base.albedo_texture)
			mat.set_shader_parameter("metales",base.metallic_texture)
			mat.set_shader_parameter("es_brazal",brazal)
			mi.set_surface_override_material(i,mat)
