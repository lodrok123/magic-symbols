class_name Sustancias
extends RefCounted
## Fábrica de materiales y mallas de «sustancia» (8/12/2026, decisión de Pablo): un único shader (`sustancia.gdshader`) con los valores de cada materia.
## Hoy solo la RESINA; baba, aceite, barro y escombro seguirán el mismo patrón: una función estática que llama a `_material` con sus colores.
## Las mallas se generan en código, de una sola pieza, sin juntas: `malla_colgante` (unión al eje + cuello curvado + gota descentrada), `malla_gota` (lágrima),
## `malla_charco` (disco con menisco y contorno irregular) y `malla_pelicula` (resina pegada a la boca de un jarrón con chorretones).
## Datos por vértice para el shader: COLOR = pesos de la deformación del colgante; UV.x = grosor local aproximado (radio del perfil o altura del charco), UV.y = 0..1 de arriba a abajo.
const SHADER = preload("res://presentacion/elementos/sustancia.gdshader")
const SHADER_BARRO = preload("res://presentacion/elementos/barro.gdshader")        ## opaco y mate: el barro (puente del puzle 12); la resina no lo usa

static var _cache: Dictionary = {}


## Material de la resina: miel/ámbar dorado con burbujas interiores y reflejos crema. `fundido` (0..1) se anima con `poner_fundido`.
static func resina() -> ShaderMaterial:
	return _material({
		"color_base": Color(0.851, 0.467, 0.169),     # #D9772B, el de objetos.tsv (zonas gruesas)
		"color_miel": Color(0.97, 0.54, 0.08),
		"color_borde": Color(1.0, 0.72, 0.24),
		"color_tostado": Color(0.74, 0.30, 0.04),
		"color_burbuja": Color(1.0, 0.84, 0.52),
		"color_crema": Color(1.0, 0.93, 0.74),
		"color_emision": Color(1.0, 0.45, 0.08),
	})


## Material del BARRO (opaco, mate, procedural): `estado` 0 = crudo (húmedo, oscuro, con grumos y charquitos), 1 = moldeado (más claro y liso, con estrías en la dirección `dir_paso`,
## algo húmedo), 2 = cocido (terracota mate con grietas de secado). Entre medias se mezcla. `calor` hace brillar las grietas al rojo (cocción). Ver `barro.gdshader`.
static func barro(dir_paso: Vector2 = Vector2(0.0, 1.0)) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = SHADER_BARRO
	m.set_shader_parameter("dir_paso", dir_paso)
	return m

## Sube o baja el fundido (0 sólida, 1 fundida) de un material de sustancia.
static func poner_fundido(m: Material, k: float) -> void:
	if m is ShaderMaterial:
		(m as ShaderMaterial).set_shader_parameter("fundido", clampf(k, 0.0, 1.0))


static func _material(valores: Dictionary) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = SHADER
	for nombre in valores:
		m.set_shader_parameter(nombre, valores[nombre])
	return m


## Masa colgante de una sola pieza: casquete redondeado alrededor del eje (y = 0, radio `r_tope`), cuello estrecho (`r_cuello`) y una gota pesada
## (`r_gota`) en el extremo, a `alto` bajo el eje. Con `semilla` != 0 cada pegote es distinto: el eje se curva a un lado, la gota queda algo descentrada
## y los radios varían un poco. COLOR de cada vértice para el shader: r = peso del cuello, g = peso de la gota, b = 0 arriba..1 punta, a = peso de la unión.
## Metadatos de la malla: «r_gota» (el radio final de la gota) y «desvio_gota» (Vector3 con el desvío lateral del centro de la gota).
static func malla_colgante(alto: float, r_tope: float, r_cuello: float, r_gota: float, semilla: int = 0) -> ArrayMesh:
	var clave: String = "col_%.3f_%.3f_%.3f_%.3f_%d" % [alto, r_tope, r_cuello, r_gota, semilla]
	if _cache.has(clave):
		return _cache[clave]
	var rng := RandomNumberGenerator.new()
	rng.seed = semilla * 7919 + 17
	var esc: float = alto / 0.73
	var curva: float = 0.0
	var arrastre: float = 0.0
	var ang: float = 0.0
	if semilla != 0:
		r_gota *= rng.randf_range(0.9, 1.18)
		r_cuello *= rng.randf_range(0.85, 1.25)
		curva = rng.randf_range(0.03, 0.065) * esc          # cuánto se curva el cuello hacia un lado
		arrastre = rng.randf_range(0.02, 0.05) * esc        # cuánto se descentra la gota
		ang = rng.randf() * TAU
	var lado := Vector2(cos(ang), sin(ang))
	var y_gc: float = -alto + r_gota     # centro de la gota
	var h_tope: float = r_tope * 0.9
	var ys: Array = []
	var rs: Array = []
	var cs: Array = []
	var ts: Array = []
	# casquete de arriba (elipsoide)
	for i in 13:
		var a: float = (PI * 0.5) * float(i) / 12.0
		ys.append(h_tope * cos(a))
		rs.append(r_tope * sin(a))
		cs.append(Color(0.0, 0.0, 0.0, 1.0))
		ts.append(0.0)
	# tramo central: de la unión al cuello y a la gota
	var n_med: int = 52
	for i in range(1, n_med):
		var t: float = float(i) / float(n_med)
		var r: float = r_cuello + (r_tope - r_cuello) * (1.0 - smoothstep(0.0, 0.5, t)) + (r_gota - r_cuello) * smoothstep(0.72, 1.0, t)
		var wb: float = smoothstep(0.65, 0.95, t)
		var wn: float = smoothstep(0.0, 0.25, t) * (1.0 - wb)
		var wt: float = 1.0 - smoothstep(0.0, 0.4, t)
		ys.append(y_gc * t)
		rs.append(r)
		cs.append(Color(wn, wb, clampf(-y_gc * t / alto, 0.0, 1.0), wt))
		ts.append(t)
	# casquete de abajo (la gota)
	for i in 17:
		var a: float = (PI * 0.5) * float(i) / 16.0
		var y: float = y_gc - r_gota * sin(a)
		ys.append(y)
		rs.append(r_gota * cos(a))
		cs.append(Color(0.0, 1.0, clampf(-y / alto, 0.0, 1.0), 0.0))
		ts.append(1.0)
	var filas: Array = []
	var colores: Array = []
	var uvs: Array = []
	for i in ys.size():
		var t: float = float(ts[i])
		# eje curvado: el cuello se va a un lado y la gota queda descentrada
		var d: float = curva * sin(PI * clampf(t, 0.0, 1.0) * 0.85) + arrastre * smoothstep(0.55, 1.0, t)
		var fila := PackedVector3Array()
		for j in 41:
			var an: float = TAU * float(j) / 40.0
			fila.append(Vector3(lado.x * d + float(rs[i]) * cos(an), float(ys[i]), lado.y * d + float(rs[i]) * sin(an)))
		filas.append(fila)
		colores.append(cs[i])
		uvs.append(Vector2(float(rs[i]), clampf(-float(ys[i]) / alto, 0.0, 1.0)))
	var malla := _rejilla(filas, colores, uvs, Vector3.UP, Vector3.DOWN)
	malla.custom_aabb = AABB(Vector3(-r_tope * 2.5, -alto - r_gota, -r_tope * 2.5), Vector3(r_tope * 5.0, alto + r_tope * 2.0 + r_gota, r_tope * 5.0))
	malla.set_meta("r_gota", r_gota)
	var tg: float = 1.0
	malla.set_meta("desvio_gota", Vector3(lado.x, 0.0, lado.y) * (curva * sin(PI * 0.85) + arrastre * tg))
	_cache[clave] = malla
	return malla


## Lágrima con la punta hacia arriba (y = +) y el centro de la parte redonda en el origen; `radio` = el de la parte redonda, `punta` = lo que sube la punta.
static func malla_gota(radio: float, punta: float) -> ArrayMesh:
	var clave: String = "gota_%.3f_%.3f" % [radio, punta]
	if _cache.has(clave):
		return _cache[clave]
	var ys: Array = []
	var rs: Array = []
	for i in 13:    # de la punta al ecuador
		var s: float = 1.0 - float(i) / 12.0
		ys.append(punta * s)
		rs.append(radio * pow(maxf(1.0 - s * s, 0.0), 0.9))
	for i in range(1, 11):    # del ecuador al polo de abajo
		var a: float = (PI * 0.5) * float(i) / 10.0
		ys.append(-radio * sin(a))
		rs.append(radio * cos(a))
	var filas: Array = []
	var colores: Array = []
	var uvs: Array = []
	for i in ys.size():
		var fila := PackedVector3Array()
		for j in 17:
			var an: float = TAU * float(j) / 16.0
			fila.append(Vector3(float(rs[i]) * cos(an), float(ys[i]), float(rs[i]) * sin(an)))
		filas.append(fila)
		colores.append(Color(0, 0, 0, 0))
		uvs.append(Vector2(float(rs[i]), 0.5))
	var malla := _rejilla(filas, colores, uvs, Vector3.UP, Vector3.DOWN)
	_cache[clave] = malla
	return malla


## Charco con volumen: un disco de radio 1 con el borde redondeado (perfil de menisco, no un cilindro) y el contorno irregular (el radio varía con el ángulo
## según `semilla`). Su altura en el centro es `ALTO_CHARCO` (se escala entero). UV.x = grosor (más en el centro): el shader lo pinta más naranja allí y miel fina en el borde.
const ALTO_CHARCO: float = 0.12
## Cuánto se estrecha hacia abajo la pared del jarrón por cada unidad que baja (el cilindro de las capturas: 0,08 de radio en 0,5 de alto). Medida de relleno: no hay
## modelo importado del jarrón para medir; si el real es más recto o más panzudo, ajustar aquí.
const INCLINACION_PARED: float = 0.16

static func malla_charco(semilla: int = 0) -> ArrayMesh:
	var clave: String = "charco_%d" % semilla
	if _cache.has(clave):
		return _cache[clave]
	var rng := RandomNumberGenerator.new()
	rng.seed = semilla * 6007 + 3
	var f1: float = rng.randf() * TAU
	var f2: float = rng.randf() * TAU
	var f3: float = rng.randf() * TAU
	var filas: Array = []
	var colores: Array = []
	var uvs: Array = []
	var uvs2: Array = []
	# filas por radio relativo s (0 centro .. 1 borde): densas en el centro (donde sube el filete del pegote) y cerca del borde (menisco redondeado)
	var ss: Array = []
	for i in 41:
		ss.append(0.7 * float(i) / 40.0)
	for i in range(1, 25):
		ss.append(0.7 + 0.3 * (1.0 - pow(1.0 - float(i) / 24.0, 2.0)))
	var cols: int = 96
	for s in ss:
		var fila := PackedVector3Array()
		var uv_fila := PackedVector2Array()
		var uv2_fila := PackedVector2Array()
		for j in cols + 1:
			var an: float = TAU * float(j) / float(cols)
			# posición de reposo (cúpula de radio 1): el shader la recalcula entera con los uniformes del charco; esto fija el tamaño y el orden de la malla
			var h0: float = ALTO_CHARCO * pow(clampf(1.0 - pow(float(s), 2.6), 0.0, 1.0), 0.42)
			fila.append(Vector3(float(s) * cos(an), h0, float(s) * sin(an)))
			uv_fila.append(Vector2(h0 * 1.5, float(s)))
			uv2_fila.append(Vector2(float(s), an))
		filas.append(fila)
		colores.append(Color(0, 0, 0, 0))
		uvs.append(uv_fila)
		uvs2.append(uv2_fila)
	var malla := _rejilla(filas, colores, uvs, Vector3.UP, Vector3.ZERO, uvs2)
	malla.custom_aabb = AABB(Vector3(-3.0, -1.0, -3.0), Vector3(6.0, 3.0, 6.0))
	malla.set_meta("fases", Vector3(f1, f2, f3))
	_cache[clave] = malla
	return malla


## Resina pegada a la boca de un jarrón (una sola superficie continua): cúpula en la boca, menisco hasta el borde, borde redondeado y una película que baja por
## fuera acabando en dos chorretones gruesos (cada `semilla`, en otro sitio). `radio_boca` = radio del aro; el origen está en el centro del borde, a nivel del aro.
static func malla_pelicula(radio_boca: float, semilla: int = 0) -> ArrayMesh:
	var clave: String = "pelicula_%.3f_%d" % [radio_boca, semilla]
	if _cache.has(clave):
		return _cache[clave]
	var rng := RandomNumberGenerator.new()
	rng.seed = semilla * 4391 + 11
	var a1: float = rng.randf() * TAU
	var a2: float = a1 + rng.randf_range(1.6, 2.6)
	var R: float = radio_boca
	var rl: float = 0.05            # radio del borde redondeado
	var rd: float = R * 0.62        # radio de la cúpula de la boca
	var filas: Array = []
	var colores: Array = []
	var uvs: Array = []
	var lados: int = 160     # columnas suficientes para que cada lengua tenga sección redondeada y no un panel
	for i in 43:
		var fila := PackedVector3Array()
		var uv_fila := PackedVector2Array()
		var grosor: float = 0.05
		for j in lados + 1:
			var an: float = TAU * float(j) / float(lados)
			var d1: float = absf(wrapf(an - a1, -PI, PI))
			var d2: float = absf(wrapf(an - a2, -PI, PI))
			# chorretones con la punta redondeada (semielipse en el ángulo), no en V
			var g1: float = sqrt(clampf(1.0 - pow(d1 / 0.3, 2.0), 0.0, 1.0))
			var g2: float = sqrt(clampf(1.0 - pow(d2 / 0.23, 2.0), 0.0, 1.0))
			var chorro: float = maxf(g1, g2)
			var largo: float = 0.07 + 0.2 * g1 + 0.12 * g2     # cuánto baja la película en este ángulo (lenguas redondeadas, sin pliegues)
			var r: float
			var y: float
			if i <= 8:                      # cúpula de la boca
				var f: float = (PI * 0.46) * float(i) / 8.0
				r = rd * sin(f)
				y = 0.04 + 0.09 * cos(f)
				grosor = 0.05 + 0.1 * cos(f)
			elif i <= 12:                   # menisco hasta el borde
				var k: float = float(i - 8) / 4.0
				r = lerpf(rd * sin(PI * 0.46), R, smoothstep(0.0, 1.0, k))
				y = lerpf(0.04 + 0.09 * cos(PI * 0.46), rl, smoothstep(0.0, 1.0, k))
				grosor = 0.06
			elif i <= 18:                   # borde redondeado (rodillo)
				var al: float = (PI * 0.55) * float(i - 12) / 6.0
				r = R + rl * sin(al)
				y = rl * cos(al)
				grosor = 0.06
			else:                           # película por fuera con el chorretón
				var w: float = float(i - 18) / 24.0
				var base_r: float = R + rl * 0.9
				# lenguas gruesas y redondeadas pegadas a la pared (que se estrecha hacia abajo: INCLINACION_PARED), rematadas en una gota
				var cierre: float = 1.0 - smoothstep(0.9, 1.0, w)
				var cuerpo: float = chorro * chorro * (0.03 + 0.05 * smoothstep(0.55, 0.85, w)) * smoothstep(0.0, 0.2, w) * cierre     # sección redondeada: se afina hacia los lados
				r = base_r - INCLINACION_PARED * w * largo + 0.012 * (1.0 - w) + 0.02 * cierre + cuerpo
				y = rl * cos(PI * 0.55) - w * largo
				grosor = 0.02 + 0.1 * chorro * cierre
			fila.append(Vector3(r * cos(an), y, r * sin(an)))
			uv_fila.append(Vector2(grosor, float(i) / 42.0))
		filas.append(fila)
		colores.append(Color(0, 0, 0, 0))
		uvs.append(uv_fila)
	var malla := _rejilla(filas, colores, uvs, Vector3.UP, Vector3.ZERO)
	_cache[clave] = malla
	return malla


## Malla a partir de una rejilla de vértices: `filas[i][j]` (la columna última repite la primera: la rejilla se cierra en ángulo), un color y un UV por fila.
## Las normales salen de la propia superficie (producto de las tangentes), sin costura; en un polo (fila de un solo punto) se usa `normal_ini` / `normal_fin`.
static func _rejilla(filas: Array, colores: Array, uvs: Array, normal_ini: Vector3, normal_fin: Vector3, uvs2: Array = []) -> ArrayMesh:
	var n: int = filas.size()
	var m: int = (filas[0] as PackedVector3Array).size()
	var lados: int = m - 1
	var v := PackedVector3Array()
	var nm := PackedVector3Array()
	var co := PackedColorArray()
	var uv := PackedVector2Array()
	var uv2 := PackedVector2Array()
	var idx := PackedInt32Array()
	for i in n:
		var fila: PackedVector3Array = filas[i]
		var i0: int = maxi(i - 1, 0)
		var i1: int = mini(i + 1, n - 1)
		for j in m:
			var jm: int = (j - 1 + lados) % lados
			var jp: int = (j + 1) % lados
			var tj: Vector3 = fila[jp] - fila[jm]
			var ti: Vector3 = (filas[i1] as PackedVector3Array)[j] - (filas[i0] as PackedVector3Array)[j]
			var nn: Vector3 = tj.cross(ti)
			if tj.length() < 0.00001 or nn.length() < 0.0000001:
				nn = normal_ini if i == 0 else (normal_fin if i == n - 1 else Vector3.UP)
				if nn == Vector3.ZERO:
					nn = Vector3.UP
			v.append(fila[j])
			nm.append(nn.normalized())
			co.append(colores[i])
			if uvs[i] is PackedVector2Array:
				uv.append((uvs[i] as PackedVector2Array)[j])    # un UV por vértice
			else:
				uv.append(uvs[i] as Vector2)                    # uno por fila
			if not uvs2.is_empty():
				uv2.append((uvs2[i] as PackedVector2Array)[j])
	for i in n - 1:
		for j in lados:
			var a: int = i * m + j
			var b: int = a + m
			idx.append_array([a, b, a + 1, a + 1, b, b + 1])    # sentido horario visto desde fuera (cara frontal de Godot)
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = v
	arrays[Mesh.ARRAY_NORMAL] = nm
	arrays[Mesh.ARRAY_COLOR] = co
	arrays[Mesh.ARRAY_TEX_UV] = uv
	if not uv2.is_empty():
		arrays[Mesh.ARRAY_TEX_UV2] = uv2
	arrays[Mesh.ARRAY_INDEX] = idx
	var malla := ArrayMesh.new()
	malla.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return malla
