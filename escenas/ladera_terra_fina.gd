extends RefCounted
## Relieve continuo en coordenadas de mapa. La misma diagonal divide cada par de triángulos
## para el dibujo y para el apoyo de los pies.
const DIV := 8
const W := 19 * DIV + 1
const H := 18 * DIV + 1
var alturas := PackedFloat32Array()
var sendas := PackedFloat32Array()
var lado: float
var repisas: Dictionary = {}


func preparar(s: float, mapa: PackedStringArray, subidas: Dictionary) -> void:
	lado = s
	alturas.resize(W * H)
	sendas.resize(W * H)
	# Repisas de roca, con su cota y su giro hacia el valle.
	var cotas := [1.32, 2.15, 0.64, 1.72, 1.98, 0.84, 1.24, 1.72, 1.3, 0.67]
	for y in range(1, 18):
		var x := 1
		while x < 18:
			if mapa[y].substr(x, 2) == "HH":
				var c := Vector2i(x, y)
				var giro := (0.13 + 0.21 * absf(sin(x * 13.1 + y))) * signf(9.5 - x)
				repisas[c] = Vector2(cotas[repisas.size() % cotas.size()], giro)
				x += 1
			x += 1
	for iz in H:
		for ix in W:
			var p := Vector2(ix, iz) / DIV
			var h := 0.48 + 0.26 * sin(p.x * 1.51 + p.y) + 0.21 * cos(p.y * 1.94 - p.x * 0.58)
			h += smoothstep(4.0, 9.0, absf(p.x - 9.5)) * (1.3 + sin(p.y * 1.65))
			h *= smoothstep(0.55, 2.35, absf(p.x - 9.5))
			for c: Vector2i in repisas:
				var d := p - (Vector2(c) + Vector2(1, 0.62))
				var r := Vector2(d.x * 0.83, d.y).length()
				h = lerpf(h, repisas[c].x, 1.0 - smoothstep(0.95, 2.55, r))
			# Las escaleras conservan los descansillos a nivel en todo su ancho.
			for fila: int in subidas:
				for tramo in subidas[fila]:
					var q := Vector2(clampf(p.x, tramo[0], tramo[0] + tramo[1]), clampf(p.y, fila, fila + 1.85))
					h *= smoothstep(0.03, 1.48, p.distance_to(q))
			h *= smoothstep(0.0, 1.0, p.y) * smoothstep(0.0, 1.25, 18.0 - p.y)
			h *= smoothstep(0.0, 2.4, p.distance_to(Vector2(17.9, 4.5)))
			h *= smoothstep(0.9, 2.4, p.distance_to(Vector2(9.5, 1.0)))
			alturas[iz * W + ix] = h


func altura(pos: Vector3) -> float:
	var p := Vector2(pos.x, pos.z) * (DIV / lado)
	if p.x < 0 or p.y < 0 or p.x >= W - 1 or p.y >= H - 1:
		return 0.0
	var i := floori(p.y) * W + floori(p.x)
	var u := p.x - floorf(p.x)
	var v := p.y - floorf(p.y)
	var h := alturas[i] * (1.0 - maxf(u, v)) + alturas[i + W + 1] * minf(u, v)
	return h + absf(u - v) * (alturas[i + 1] if u > v else alturas[i + W])


## Pintar la huella sobre la propia triangulación evita que un camino corte la ladera.
func senda(puntos: PackedVector2Array, radio: float) -> void:
	var curva := Curve2D.new()
	for i in puntos.size():
		var tangente := (puntos[mini(i+1, puntos.size()-1)] - puntos[maxi(i-1, 0)]) * 0.17
		curva.add_point(puntos[i], -tangente, tangente)
	curva.bake_interval = 0.07
	for p in curva.get_baked_points():
		var centro := Vector2i(p * DIV)
		var k := ceili((radio + 0.2) * DIV)
		for y in range(maxi(0, centro.y-k), mini(H, centro.y+k+1)):
			for x in range(maxi(0, centro.x-k), mini(W, centro.x+k+1)):
				var d := p.distance_to(Vector2(x,y) / DIV)
				var borde := radio + 0.045 * sin(x * 2.3 + y * 0.83)
				sendas[y*W+x] = maxf(sendas[y*W+x], 1.0 - smoothstep(borde - 0.1, borde + 0.18, d))


func en_margen(pie: Vector3) -> bool:
	var x := roundi(pie.x * DIV / lado)
	var z := roundi(pie.z * DIV / lado)
	var cercano := false
	for dz in range(-5, 6):
		for dx in range(-5, 6):
			var i := (z + dz) * W + x + dx
			if i < 0 or i >= sendas.size() or sendas[i] < 0.4:
				continue
			if dx*dx + dz*dz <= 9:
				return false
			cercano = true
	return cercano


func caminos() -> void:
	# Senderos de media ladera: el eje de cada ramal atraviesa los descansillos de las puertas.
	for ruta in [
		[Vector2(1.7,3.8), Vector2(4,3.6), Vector2(6.6,2.4), Vector2(9.5,2.8), Vector2(12,2.25), Vector2(15.7,3.6), Vector2(17.8,4.5)],
		[Vector2(8,6), Vector2(8.7,4.3), Vector2(9.5,2.8), Vector2(9.5,1)],
		[Vector2(1.8,11.8), Vector2(3.9,11.4), Vector2(5.7,10.6), Vector2(7.7,11.4), Vector2(9.6,11.1), Vector2(12.8,11.8), Vector2(14.5,11.6), Vector2(17,10.6)],
		[Vector2(3.5,14), Vector2(4.1,12.7), Vector2(3.9,11.4)],
		[Vector2(15.5,14), Vector2(15,12.5), Vector2(14.5,11.6)],
		[Vector2(9.5,10.85), Vector2(9.8,11.8), Vector2(11,13), Vector2(11,14)],
		[Vector2(3.5,15.85), Vector2(4,16.9), Vector2(5.8,16.65), Vector2(8.6,17.2), Vector2(10.3,16.5), Vector2(12.5,16.9), Vector2(14.3,17.45), Vector2(15.5,15.85)],
		[Vector2(9.5,18), Vector2(9.65,16.95), Vector2(11,15.85)],
		[Vector2(8,7.85), Vector2(8.75,8.35), Vector2(9.5,9)]
	]:
		senda(PackedVector2Array(ruta), 0.265)
	# Completar el último tramo desde cada umbral hasta el sendero de su propia cota.
	for c: Vector2i in repisas:
		var puerta := Vector2(c) + Vector2(1, 0.62)
		var lado_puerta := -0.5 if posmod(c.x + c.y, 3) == 2 else 0.0
		puerta += Vector2(lado_puerta, 0.13).rotated(-repisas[c].y)
		var fin := puerta
		var mejor := 3.0
		for y in range((c.y + 1) * DIV, mini(H, (c.y + 3) * DIV)):
			for x in range(maxi(0, (c.x-1)*DIV), mini(W, (c.x+3)*DIV)):
				if sendas[y * W + x] < 0.92:
					continue
				var q := Vector2(x, y) / DIV
				if Terreno3D.altura_en(Vector2i(q)) == Terreno3D.altura_en(c) and puerta.distance_to(q) < mejor:
					fin = q
					mejor = puerta.distance_to(q)
		senda(PackedVector2Array([puerta, fin]), 0.21)


func pintar(tapa: ArrayMesh, padre: Node3D) -> void:
	var arr := tapa.surface_get_arrays(0)
	var vs: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for t in range(0, vs.size(), 3):
		var colores := PackedColorArray()
		var visible := false
		for i in range(t, t+3):
			var p := vs[i]
			var x := roundi(p.x * DIV / lado)
			var z := roundi(p.z * DIV / lado)
			var a := sendas[z * W + x]
			visible = visible or a > 0
			var col := Color("bd8856").darkened(0.07 + 0.06 * sin(x * 5.2 + z))
			col.a = a
			colores.append(col)
		if visible:
			for i in 3:
				st.set_color(colores[i])
				st.set_normal(arr[Mesh.ARRAY_NORMAL][t+i])
				st.add_vertex(vs[t+i] + Vector3.UP * 0.018)
	var camino := MeshInstance3D.new()
	camino.name = "Senderos"
	camino.mesh = st.commit()
	var mat := ShaderMaterial.new()
	mat.shader = Shader.new()
	mat.shader.code = """
shader_type spatial;
render_mode depth_draw_never, shadows_disabled;
varying vec2 p;
void vertex() { p = VERTEX.xz; }
float hash(vec2 q) { return fract(sin(dot(q, vec2(41.7, 73.3))) * 18634.13); }
float ruido(vec2 q) {
	vec2 i = floor(q), f = smoothstep(vec2(0.), vec2(1.), fract(q));
	return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+1.),f.x),f.y);
}
void fragment() {
	float grano = ruido(p*18.);
	float borde = ruido(p*4.) * 0.32 + grano * 0.24;
	float t = clamp(COLOR.a + borde - 0.32,0.,1.);
	ALBEDO = mix(vec3(0.095,0.044,0.016),vec3(0.31,0.156,0.068),0.38*ruido(p*1.6)+0.4*grano+0.20*t);
	ROUGHNESS = 1.;
	ALPHA = smoothstep(0.04,0.8,t) * smoothstep(0.,0.26,COLOR.a);
}
"""
	camino.material_override = mat
	padre.add_child(camino)
