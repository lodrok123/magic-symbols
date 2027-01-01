extends RefCounted
## Fondo de la pila del puente. El relieve, la grieta de la gota y los
## restos del anillo comparten superficie. UV contiene la profundidad de ambos.
const PASOS := 144
static var _fondo: ArrayMesh

static func malla() -> ArrayMesh:
	if _fondo != null:
		return _fondo
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for fila in PASOS + 1:
		for col in PASOS + 1:
			var u := Vector2(col, fila) * (2.0 / PASOS) - Vector2.ONE
			var p := u * Vector2(sqrt(1.0 - 0.5*u.y*u.y), sqrt(1.0 - 0.5*u.x*u.x))
			var r := p.length()
			# La cara exterior se hunde en la pared interior de la pila.
			var xz := Vector2(-0.025, 0.098) + p * Vector2(0.478, 0.505)
			var q := (xz - Vector2(-0.058, 0.122)).rotated(1.182) / 0.398
			q.y *= 0.85
			var talla := _surcos(q)
			var grano := 0.00055*sin(xz.x*72.0+sin(xz.y*45.0))*cos(xz.y*62.0)
			var y := 0.069 + grano - 0.027*talla.x - 0.010*talla.y
			y += 0.021*smoothstep(0.69,0.87,r) - 0.166*smoothstep(0.83,1.0,r)
			st.set_uv(talla)
			st.add_vertex(Vector3(xz.x, y, xz.y))
			if fila > 0 and col > 0:
				var k := fila * (PASOS + 1) + col
				for d in [-PASOS-2, -PASOS-1, -1, -1, -PASOS-1, 0]:
					st.add_index(k+d)
	st.generate_normals()
	_fondo = st.commit()
	_fondo.resource_name = "Fondo de piedra tallada"
	return _fondo

static func _surcos(q: Vector2) -> Vector2:
	var p := Vector2(absf(q.x), -q.y+0.111)
	var a := Vector2(0.303, 0.17)
	var b := Vector2(0.0, 0.683)
	var proy := clampf((p-a).dot(b-a)/(b-a).length_squared(),0.0,1.0)
	var d := p.distance_to(a.lerp(b,proy)) if p.y>0.17 else absf(p.length()-0.347)
	var cincel := 0.004*sin(57.0*q.x+19.0*q.y) + 0.003*cos(33.0*q.y-12.0*q.x)
	var gota := 1.0-smoothstep(0.009,0.071+cincel,d)
	var anillo := Vector2(q.x,q.y*1.11)
	var t := anillo.angle()
	var radio := 0.736+0.018*sin(3*t)+0.009*sin(7*t+0.74)+0.005*cos(16*t)
	var uso := 0.55+0.26*sin(5*t+1.3)+0.21*sin(9*t)+0.13*cos(19*t)
	var ancho := 0.016+0.023*uso+cincel
	var arco := (1.0-smoothstep(0.002,ancho,absf(anillo.length()-radio)))*smoothstep(0.13,0.59,uso)
	return Vector2(gota,arco)
