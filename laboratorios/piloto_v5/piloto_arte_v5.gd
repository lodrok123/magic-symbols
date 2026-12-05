extends "res://laboratorios/piloto_v4/piloto_arte_v4.gd"
## V5: relieve continuo en el claro y en las terrazas. La misma retícula triangulada
## alimenta la malla, los pies, la hierba y el apoyo de las piezas. Agua y lecho quedan fuera.

const SUBDIVISIONES := 6
## Centro (casillas), radio mayor (u), altura (u). Perfiles elípticos sin meseta central.
var COLINAS: Array[Vector4] = [
	Vector4(5.5, 24.3, 6.6, 1.65), Vector4(13.4, 23.8, 5.7, 1.35), Vector4(15.5, 27.8, 6.2, 1.60),
	Vector4(7.5, 19.5, 4.5, 1.25), Vector4(18.5, 18.3, 5.8, 1.40), Vector4(24.5, 20.8, 6.8, 1.85),
	Vector4(26.0, 26.5, 7.0, 2.0), Vector4(4.3, 6.4, 6.4, 1.65), Vector4(23.3, 6.4, 5.5, 1.65),
	Vector4(25.8, 2.8, 7.5, 2.1), Vector4(6.1, 10.0, 4.6, 1.15)]

var LOMAS_TERRAZA: Array = [Vector4(11.0, 5.8, 4.3, 0.75), Vector4(19.2, 5.7, 4.0, 1.05), Vector4(18.8, 8.0, 2.6, 0.45)]      ## lomas de la terraza: x, z (casillas), radio (u), alto (u)
var AFLORA_TERRAZA: Array = [Vector4(11.5, 5.2, 4, 0.95), Vector4(19.2, 5.8, 3, 1.0), Vector4(18.9, 8.0, 2, 0.65)]      ## rocas de los hombros de la terraza: x, z, variante, alto
var _montando_v5 := true
var _rejilla := 0
var _paso_v5 := 0.0
var _alturas_bajas_v5 := PackedFloat32Array()
var _alturas_altas_v5 := PackedFloat32Array()
var _agua_dist := PackedFloat32Array()
var _niveles_originales_v5 := PackedInt32Array()
var _perfil_anterior: Callable
var _objetos_apoyados: Array[Node3D] = []
var _mallas_relieve: Array[MeshInstance3D] = []


func _ready() -> void:
	super._ready()
	_montando_v5 = false
	_rotulo_v4.text = "PILOTO DE ARTE V5 · relieve del suelo y terrazas\nCtrl+F1 comparar · Ctrl+1..7 visitar · Ins cámara · Esc cursor"
	print("V5: retícula %d × %d; dos superficies con relieve" % [_rejilla, _rejilla])


func _guardar_base() -> void:
	super._guardar_base()
	_perfil_anterior = Terreno3D.perfil_relieve


func _alto_relieve(p: Vector2) -> float:
	return 0.0 if _montando_v5 else _desplazamiento(p)


func _y_suelo(p: Vector2) -> float:
	var n := Terreno3D.altura_en(Vector2i(floori(p.x / S), floori(p.y / S)))
	return ALTO + float(n) * Terreno3D.ALTO_NIVEL + (0.0 if _montando_v5 else _desplazamiento(p))


func _dist_rect(p: Vector2, minimo: Vector2, maximo: Vector2) -> float:
	return p.distance_to(p.clamp(minimo, maximo))


func _relieve() -> void:
	_paso_v5 = S / float(SUBDIVISIONES)
	_rejilla = _lado * SUBDIVISIONES + 1
	_alturas_bajas_v5.resize(_rejilla * _rejilla)
	_alturas_altas_v5.resize(_rejilla * _rejilla)
	_agua_dist.resize(_rejilla * _rejilla)
	_niveles_originales_v5.resize(_lado * _lado)
	for z in _lado:
		for x in _lado:
			_niveles_originales_v5[z * _lado + x] = Terreno3D.altura_en(Vector2i(x, z))
	_calcular_alturas_v5()
	_registrar_monticulos(true)
	_crear_superficie(0)
	_crear_superficie(2)


## El cálculo punto a punto de la retícula (lento en GDScript). Aparte para que una versión posterior pueda guardarlo en disco.
func _calcular_alturas_v5() -> void:
	var ruido := FastNoiseLite.new()
	ruido.seed = 512205
	ruido.frequency = 0.13
	ruido.fractal_octaves = 3
	for iz in _rejilla:
		for ix in _rejilla:
			var p := Vector2(ix, iz) * _paso_v5
			var nm := ruido.get_noise_2d(p.x, p.y)
			var nf := ruido.get_noise_2d(p.x * 3.2 + 17.0, p.y * 3.2 - 31.0)
			var agua := _dist_agua(p)
			var senda := _dist_senda(p)
			var d_escalera := _dist_rect(p, Vector2(ESC.x * S - 0.25, ESC.y * S - 0.65), Vector2((ESC.x + 2.0) * S + 0.25, (ESC.y + 2.0) * S + 0.70))
			var acceso := smoothstep(0.0, 1.65, d_escalera)
			var litoral := smoothstep(1.15, 3.6, agua)
			var h := 0.16 + nm * 0.15 + nf * 0.12
			for i in COLINAS.size():
				var c := COLINAS[i]
				var d := (p - Vector2(c.x, c.y) * S).rotated(float(i) * 0.71)
				var q := Vector2(d.x / c.z, d.y / (c.z * 0.67)).length_squared()
				h += c.w * exp(-1.8 * q) * (1.0 - smoothstep(1.0, 2.8, q))
			# El camino discurre por vaguadas suaves, manteniendo ondulación longitudinal.
			h *= lerpf(0.28, 1.0, smoothstep(0.55, 2.8, senda))
			h += 0.06 * exp(-pow((senda - 1.6) / 0.65, 2.0))
			var d_terraza := _dist_rect(p, TZ0 * S, TZ1 * S)
			if d_terraza > 0.0:
				h *= lerpf(0.20, 1.0, smoothstep(0.0, 2.0, d_terraza))
			_alturas_bajas_v5[iz * _rejilla + ix] = maxf(h, 0.0) * litoral * acceso
			# La terraza tiene su propio lomo, hombros elevados y un cuenco suave alrededor del altar.
			var ht := 0.26 + nm * 0.14 + nf * 0.14
			ht += 0.32 * (1.0 - smoothstep(TZ0.y * S, TZ1.y * S, p.y))
			for loma in LOMAS_TERRAZA:
				var d: Vector2 = (p - Vector2(loma.x, loma.y) * S) / float(loma.z)
				ht += loma.w * exp(-2.2 * d.length_squared())
			var ritual := smoothstep(1.2, 3.8, p.distance_to(ALTAR * S))
			ht = lerpf(0.26 + nf * 0.035, ht, ritual)
			_alturas_altas_v5[iz * _rejilla + ix] = maxf(ht, 0.02) * acceso
			_agua_dist[iz * _rejilla + ix] = agua


## Interpolación de los mismos dos triángulos que dibuja la retícula, no una aproximación por casillas.
func _muestra(datos: PackedFloat32Array, p: Vector2) -> float:
	if datos.is_empty():
		return 0.0
	var q := (p / _paso_v5).clamp(Vector2.ZERO, Vector2.ONE * float(_rejilla - 1) - Vector2.ONE * 0.0001)
	var x := int(floorf(q.x))
	var z := int(floorf(q.y))
	var f := q - Vector2(x, z)
	var i := z * _rejilla + x
	if f.x + f.y <= 1.0:
		return datos[i] + (datos[i + 1] - datos[i]) * f.x + (datos[i + _rejilla] - datos[i]) * f.y
	return datos[i + _rejilla + 1] + (datos[i + _rejilla] - datos[i + _rejilla + 1]) * (1.0 - f.x) + (datos[i + 1] - datos[i + _rejilla + 1]) * (1.0 - f.y)


func _desplazamiento(p: Vector2) -> float:
	var c := Vector2i(floori(p.x / S), floori(p.y / S))
	if not _en_mapa(c) or "~b".contains(_letra(c)) or _casillas_escalera().has(c):
		return 0.0
	# Los bloques temporales del juego no cambian la forma del terreno que tienen debajo.
	return _muestra(_alturas_altas_v5 if _niveles_originales_v5[c.y * _lado + c.x] >= 2 else _alturas_bajas_v5, p)


func _altura_continua(p: Vector3) -> float:
	return _desplazamiento(Vector2(p.x, p.z))


func normal_suelo(p: Vector2) -> Vector3:
	var e := 0.12
	return Vector3(_desplazamiento(p - Vector2(e, 0)) - _desplazamiento(p + Vector2(e, 0)), 2.0 * e,
		_desplazamiento(p - Vector2(0, e)) - _desplazamiento(p + Vector2(0, e))).normalized()


func _crear_superficie(nivel_terreno: int) -> void:
	# Parches independientes: la cámara y las cascadas de sombra descartan el terreno lejano.
	for cz0 in range(0, _lado, 5):
		for cx0 in range(0, _lado, 5):
			_crear_parche(nivel_terreno, cx0, cz0)


func _crear_parche(nivel_terreno: int, cx0: int, cz0: int) -> void:
	var malla := _malla_parche(nivel_terreno, cx0, cz0)
	if malla == null:
		return
	var mi := MeshInstance3D.new()
	mi.name = "SueloContinuoV5_%d_%d_%d" % [nivel_terreno, cx0, cz0]
	mi.mesh = malla
	mi.material_override = _mat_suelo
	# Recibe las sombras del bosque y los muros. Los taludes conservan su propio volumen de sombra;
	# la cubierta no duplica el terreno en las cascadas de los dos soles.
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_v4.add_child(mi)
	_mallas_relieve.append(mi)


## La malla de un parche (lenta de construir vértice a vértice). Aparte para que una versión posterior pueda guardarla en disco. null = parche vacío.
func _malla_parche(nivel_terreno: int, cx0: int, cz0: int) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var vertices_emitidos := 0
	var datos := _alturas_altas_v5 if nivel_terreno == 2 else _alturas_bajas_v5
	for cz in range(cz0, mini(cz0 + 5, _lado)):
		for cx in range(cx0, mini(cx0 + 5, _lado)):
			var c := Vector2i(cx, cz)
			if Terreno3D.altura_en(c) != nivel_terreno or "~b".contains(_letra(c)) or _casillas_escalera().has(c):
				continue
			for dz in SUBDIVISIONES:
				for dx in SUBDIVISIONES:
					var ix := cx * SUBDIVISIONES + dx
					var iz := cz * SUBDIVISIONES + dz
					if minf(_agua_dist[iz * _rejilla + ix], _agua_dist[(iz + 1) * _rejilla + ix + 1]) < 1.15:
						continue
					for off in [Vector2i(0,0), Vector2i(1,0), Vector2i(0,1), Vector2i(1,0), Vector2i(1,1), Vector2i(0,1)]:
						var x: int = ix + off.x
						var z: int = iz + off.y
						var p := Vector2(x, z) * _paso_v5
						var h := datos[z * _rejilla + x]
						var xm := maxi(x - 1, 0)
						var xp := mini(x + 1, _rejilla - 1)
						var zm := maxi(z - 1, 0)
						var zp := mini(z + 1, _rejilla - 1)
						var normal := Vector3(datos[z * _rejilla + xm] - datos[z * _rejilla + xp], 2.0 * _paso_v5,
							datos[zm * _rejilla + x] - datos[zp * _rejilla + x]).normalized()
						st.set_normal(normal)
						st.set_uv(p / S)
						st.set_color(Color.WHITE)
						st.add_vertex(Vector3(p.x, ALTO + nivel_terreno * Terreno3D.ALTO_NIVEL + h + 0.004, p.y))
						vertices_emitidos += 1
	if vertices_emitidos == 0:
		return null
	st.index()
	st.generate_tangents()
	return st.commit()


func _registrar_monticulos(activos: bool) -> void:
	Terreno3D.realces = _realces_base.duplicate(true)
	Terreno3D.perfil_relieve = Callable(self, "_altura_continua") if activos else _perfil_anterior
	if not activos:
		return
	for r in _realces_extra:
		var centro := Vector2i(floori(r.x / S), floori(r.y / S))
		for dz in range(-1, 2):
			for dx in range(-1, 2):
				var c := centro + Vector2i(dx, dz)
				if not Terreno3D.realces.has(c):
					Terreno3D.realces[c] = []
				(Terreno3D.realces[c] as Array).append(r)


func _v4_pieza(ruta: String, p: Vector3, tam: float, tipo: String, ancho: bool = false) -> Node3D:
	p.y += _desplazamiento(Vector2(p.x, p.z))
	var n := super._v4_pieza(ruta, p, tam, tipo, ancho)
	if n != null and tipo in ["madera", "hojas"]:
		n.set_meta("apoyo_v5", true)
		_objetos_apoyados.append(n)
	return n


func _modelo(nombre: String, p: Vector3, giro: float, escala: float = 1.0, tipo: String = "castro") -> Node3D:
	var centro := Vector2(p.x, p.z)
	if tipo != "talud":
		p.y += _desplazamiento(centro)
	var n := super._modelo(nombre, p, giro, escala, tipo)
	if n == null:
		return null
	if tipo == "talud" or tipo == "raiz" or nombre.begins_with("castro_muro_") or nombre.begins_with("castro_casa_"):
		_deformar_pieza(n, centro, tipo == "talud")
	elif nombre.begins_with("losa_"):
		n.basis = Basis(Quaternion(Vector3.UP, normal_suelo(centro))) * n.basis
	return n


func _deformar_pieza(n: Node3D, centro: Vector2, talud: bool) -> void:
	for obj in n.find_children("*", "MeshInstance3D", true, false):
		var mi := obj as MeshInstance3D
		var nueva := ArrayMesh.new()
		var tf := mi.global_transform
		for s in mi.mesh.get_surface_count():
			var a := mi.mesh.surface_get_arrays(s)
			var vs: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
			for i in vs.size():
				var w := tf * vs[i]
				var q := Vector2(w.x, w.z)
				if talud:
					var dentro := q.clamp(TZ0 * S + Vector2.ONE * 0.08, TZ1 * S - Vector2.ONE * 0.08)
					var t := clampf((w.y - ALTO) / (2.0 * Terreno3D.ALTO_NIVEL), 0.0, 1.0)
					w.y += lerpf(_muestra(_alturas_bajas_v5, q), _muestra(_alturas_altas_v5, dentro), t)
				else:
					w.y += _desplazamiento(q) - _desplazamiento(centro)
				vs[i] = tf.affine_inverse() * w
			a[Mesh.ARRAY_VERTEX] = vs
			nueva.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
			nueva.surface_set_material(s, mi.get_active_material(s))
		mi.mesh = nueva


func _cilindro_solido(p: Vector3, radio: float, alto_cuerpo: float) -> void:
	p.y += _desplazamiento(Vector2(p.x, p.z))
	super._cilindro_solido(p, radio, alto_cuerpo)


func _agrupar() -> void:
	for n in _objetos_apoyados:
		if is_instance_valid(n):
			var q := Vector2(n.position.x, n.position.z)
			n.basis = Basis(Quaternion(Vector3.UP, normal_suelo(q))) * n.basis
	super._agrupar()


func _componer() -> void:
	super._componer()
	# Afloramientos parcialmente enterrados en los hombros elevados, fuera del acceso y del recinto.
	for d in AFLORA_TERRAZA:
		_roca(Vector2(d.x, d.y), int(d.z), d.w, true)


func _suelo_v4() -> void:
	super._suelo_v4()
	var ancla := "vec4 e = texture(estado_juego, uvm);"
	var pintura := """// V5: la pendiente real matiza las laderas; los estados jugables se aplican después.
	vec3 v5_n = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	float v5_ladera = smoothstep(0.015, 0.12, 1.0 - abs(v5_n.y)) * v4_f;
	col = mix(col, col * vec3(0.83, 0.88, 0.77), v5_ladera * 0.45);
	float v5_talud = smoothstep(0.045, 0.18, 1.0 - abs(v5_n.y)) * v4_f * w.r;
	col = mix(col, mix(v4_humus, vec3(0.19, 0.17, 0.12), 0.45), v5_talud * 0.30);
	vec4 e = texture(estado_juego, uvm);"""
	assert(_shader_v4.code.contains(ancla))
	_shader_v4.code = _shader_v4.code.replace(ancla, pintura)


func _v4_hierba() -> void:
	_registrar_monticulos(true)
	_hierba_v4 = load("res://laboratorios/piloto_v5/v5_hierba.gd").new()
	_hierba_v4.name = "HierbaV5"
	_hierba_v4.brillo = 0.92
	_hierba_v4.albedos_eow = false
	_hierba_v4.color_base = Color(0.25, 0.36, 0.19)
	_hierba_v4.color_punta = Color(0.43, 0.53, 0.27)
	_hierba_v4.atlas_tarjetas = ""
	_hierba_v4.densidad = 24.0
	_hierba_v4.flores_por_unidad = 0.03
	_hierba_v4.semilla = 512203
	_hierba_v4.casilla = S
	add_child(_hierba_v4)
	_hierba_v4.sembrar(Rect2(0, 0, _lado * S, _lado * S), ALTO, _peso_hierba_v4, true, _alto_hierba_v4)
	_hierba_v4.set_estado(Mundo3D.textura_estados(), _tex_pisado, S, float(_lado))
	_hierba_v4.poner_recibe_sombra(true)
	_hierba_v4.set_radio(4)
	_hierba_v4.actualizar(_jugador.position, true)


func _peso_hierba_v4(x: float, z: float) -> float:
	var c := Vector2i(floori(x / S), floori(z / S))
	if Terreno3D.altura_en(c) == 0:
		return super._peso_hierba_v4(x, z)
	if Terreno3D.altura_en(c) != 2 or _casillas_escalera().has(c):
		return 0.0
	var p := Vector2(x, z)
	var distancia_altar := p.distance_to(ALTAR * S)
	return lerpf(0.15, 0.65, _vruido(p / 2.6, 852)) * smoothstep(2.9, 4.4, distancia_altar) * smoothstep(0.65, 1.8, _dist_senda(p))


func poner_piloto(si: bool) -> void:
	super.poner_piloto(si)
	if _rotulo_v4 != null:
		_rotulo_v4.text = ("PILOTO DE ARTE V5 · relieve del suelo y terrazas" if si else "BASE · laboratorio sin vestir") + "\nCtrl+F1 comparar · Ctrl+1..7 visitar · Ins cámara · Esc cursor"


func _exit_tree() -> void:
	if Terreno3D.perfil_relieve == Callable(self, "_altura_continua"):
		Terreno3D.perfil_relieve = _perfil_anterior
	super._exit_tree()

