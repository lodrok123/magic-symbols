extends "res://laboratorios/agua_vapor_completo/agua_referencia.gd"
## Conserva el shader oficial de color, flujo, hielo y refracción; cambia
## la alimentación de texturas y la geometría dentro de este banco solamente.
const Orilla = preload("res://laboratorios/agua_vapor_completo/orilla_dinamica.gd")
const REGION: int = 5
var redondear: bool = true
var presupuesto: int = 3
var firmas: Dictionary = {}
var pendientes: Array[Vector2i] = []
var parches: Dictionary = {}
var firmas_contorno: Dictionary = {}
var mallas_superficie: int = 0
var ultimos_bytes := PackedByteArray()
var cambios_detectados: int = 0
var coste_geometria_us: int = 0


func enlazar(p_sim: AguaSim3D) -> void:
	super.enlazar(p_sim)
	if redondear and _mat != null:
		var codigo: String = CODIGO
		var inicio: int = codigo.find("void vertex() {")
		var pos: int = codigo.find("{", inicio) + 1
		var nivel: int = 1
		while nivel > 0 and pos < codigo.length():
			if codigo[pos] == "{": nivel += 1
			if codigo[pos] == "}": nivel -= 1
			pos += 1
		var sh := Shader.new()
		sh.code = codigo.substr(0, inicio) + VERTICE + codigo.substr(pos)
		_mat.shader = sh
		_mat.set_shader_parameter("ruido_orilla", 0.0)
		mesh = null


func _leer(primera: bool) -> void:
	var inicio: int = Time.get_ticks_usec()
	var img: Image = sim.imagen()
	var datos: PackedByteArray = img.get_data()
	if _tex_b == null or primera or _tex_b.get_width() != img.get_width() or _tex_b.get_height() != img.get_height():
		_tex_a = ImageTexture.create_from_image(img)
		_tex_b = ImageTexture.create_from_image(img)
		subidas += 2
		bytes_subidos += datos.size() * 2
	elif datos != ultimos_bytes:
		var anterior: ImageTexture = _tex_a
		_tex_a = _tex_b
		_tex_b = anterior
		_tex_b.update(img)
		subidas += 1
		bytes_subidos += datos.size()
	else:
		# Al quedar estable no repetir la transición anterior indefinidamente.
		_mat.set_shader_parameter("datos_a", _tex_b)
		_mat.set_shader_parameter("datos_b", _tex_b)
		_finalizar_lectura(primera)
		lecturas_banco += 1
		cpu_acumulada_us += Time.get_ticks_usec() - inicio
		return
	ultimos_bytes = datos
	_img_b = img
	_mat.set_shader_parameter("datos_a", _tex_a)
	_mat.set_shader_parameter("datos_b", _tex_b)
	_mat.set_shader_parameter("mezcla", 1.0 if primera else 0.0)
	_mat.set_shader_parameter("lado_trocito", sim.l)
	# Estos consumidores guardan una referencia a la textura, no al nombre B.
	_aplicar_lecho()
	_finalizar_lectura(primera)
	lecturas_banco += 1
	cpu_acumulada_us += Time.get_ticks_usec() - inicio


func _finalizar_lectura(primera: bool) -> void:
	_leer_hielo(primera)
	_actualizar_cauce()
	_lecturas += 1
	if _lecturas % 4 == 0:
		_buscar_caidas()
	_reconstruir_paredes()
	if primera:
		while not pendientes.is_empty():
			_procesar_region(pendientes.pop_front())
	else:
		for i in range(mini(presupuesto, pendientes.size())):
			_procesar_region(pendientes.pop_front())


func _reconstruir_paredes() -> void:
	if sim == null:
		return
	if _paredes != null:
		_paredes.mesh = null
	for y in range(0, sim.h, REGION):
		for x in range(0, sim.w, REGION):
			var clave := Vector2i(x, y)
			var rect := Rect2i(x, y, mini(REGION, sim.w - x), mini(REGION, sim.h - y))
			var firma: int = _firma(rect.grow(2).intersection(Rect2i(0, 0, sim.w, sim.h)))
			if not firmas.has(clave) or int(firmas[clave]) != firma:
				firmas[clave] = firma
				cambios_detectados += 1
				if not pendientes.has(clave):
					pendientes.append(clave)


func _firma(rect: Rect2i) -> int:
	var datos := PackedFloat32Array()
	for y in range(rect.position.y, rect.end.y):
		for x in range(rect.position.x, rect.end.x):
			var i: int = y * sim.w + x
			datos.append(sim.prof[i])
			datos.append(sim.suelo[i])
			datos.append(float(sim.cerrado[i]) + float(sim.helado[i]) * 2.0)
			if _topes_cpu.size() == sim.w * sim.h:
				datos.append(_topes_cpu[i])
	return hash(datos)


func _procesar_region(clave: Vector2i) -> void:
	var inicio: int = Time.get_ticks_usec()
	var rect := Rect2i(clave.x, clave.y, mini(REGION, sim.w - clave.x), mini(REGION, sim.h - clave.y))
	if not parches.has(clave):
		var top := MeshInstance3D.new()
		var lateral := MeshInstance3D.new()
		add_child(top)
		add_child(lateral)
		top.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		lateral.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		parches[clave] = [top, lateral]
	var nodos: Array = parches[clave]
	if redondear:
		var mascara := PackedByteArray()
		var halo: Rect2i = rect.grow(2).intersection(Rect2i(0,0,sim.w,sim.h))
		for y in range(halo.position.y,halo.end.y):
			for x in range(halo.position.x,halo.end.x):
				var i: int = y*sim.w+x
				mascara.append(2 if sim.cerrado[i]!=0 else (1 if sim.prof[i]>=profundidad_minima else 0))
		var firma_contorno: int = hash(mascara)
		# Las alturas viven en las texturas interpoladas: una subida de nivel
		# que no mueve el contorno no necesita volver a triangular la orilla.
		if not firmas_contorno.has(clave) or int(firmas_contorno[clave])!=firma_contorno:
			var m: ArrayMesh = Orilla.crear(sim, rect)
			nodos[0].mesh = m if m.get_surface_count() > 0 else null
			nodos[0].material_override = _mat
			firmas_contorno[clave]=firma_contorno
			mallas_superficie+=1
	nodos[1].mesh = _pared_region(rect)
	nodos[1].material_override = _mat_pared
	reconstrucciones += 1
	coste_geometria_us += Time.get_ticks_usec() - inicio


func _pared_region(rect: Rect2i) -> ArrayMesh:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var colores := PackedColorArray()
	var indices := PackedInt32Array()
	for y in range(rect.position.y, rect.end.y):
		for x in range(rect.position.x, rect.end.x):
			var i: int = y * sim.w + x
			if sim.prof[i] < profundidad_minima or sim.cerrado[i] != 0 or sim.helado[i] != 0:
				continue
			if _topes_cpu.size() == sim.w * sim.h and _topes_cpu[i] > 0.0:
				continue
			var cima: float = sim.suelo[i] + sim.prof[i] - bajada_para(sim.prof[i])
			for k in range(4):
				var j: int = sim.vecinos[i * 4 + k]
				if j >= 0 and sim.cerrado[j] == 0 and sim.prof[j] >= profundidad_minima:
					continue
				var base: float = maxf(sim.suelo[i], sim.suelo[j] if j >= 0 else sim.suelo[i])
				if cima - base < 0.012:
					continue
				# En charcos, la orilla redondeada ya baja al suelo; no añadir
				# otra pared cuadrada. Las caídas de terreno sí conservan faldón.
				if redondear and (j < 0 or sim.cerrado[j] == 0) and base >= sim.suelo[i] - 0.01:
					continue
				var c := Vector3((x + 0.5) * sim.l, 0, (y + 0.5) * sim.l)
				var normal: Vector3 = [Vector3.LEFT, Vector3.RIGHT, Vector3.FORWARD, Vector3.BACK][k]
				var eje := Vector3(-normal.z, 0, normal.x) * sim.l * 0.5
				var a: Vector3 = c + normal * sim.l * 0.5 - eje
				var b: Vector3 = c + normal * sim.l * 0.5 + eje
				var primero: int = v.size()
				v.append_array(PackedVector3Array([Vector3(a.x, base, a.z), Vector3(b.x, base, b.z), Vector3(b.x, cima, b.z), Vector3(a.x, cima, a.z)]))
				for z in range(4):
					n.append(normal)
					colores.append(Color(1.0 if z >= 2 else 0.0, sim.prof[i], 0))
				indices.append_array(PackedInt32Array([primero, primero + 1, primero + 2, primero, primero + 2, primero + 3]))
	var m := ArrayMesh.new()
	if v.is_empty(): return m
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = v
	arrays[Mesh.ARRAY_NORMAL] = n
	arrays[Mesh.ARRAY_COLOR] = colores
	arrays[Mesh.ARRAY_INDEX] = indices
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return m


const VERTICE: String = """
void vertex() {
	ivec2 s = textureSize(datos_a, 0);
	vec2 q = UV * vec2(s) - 0.5;
	ivec2 i = ivec2(floor(q));
	vec2 f = fract(q);
	Troc a = troc(i); Troc b = troc(i + ivec2(1, 0));
	Troc c = troc(i + ivec2(0, 1)); Troc d = troc(i + ivec2(1, 1));
	vec4 pesos = vec4((1.0-f.x)*(1.0-f.y),f.x*(1.0-f.y),(1.0-f.x)*f.y,f.x*f.y);
	pesos *= vec4(a.mojado,b.mojado,c.mojado,d.mojado);
	float suma = dot(pesos, vec4(1.0));
	pesos /= max(suma, 0.00001);
	float altura = dot(pesos,vec4(a.y,b.y,c.y,d.y));
	float prof = dot(pesos,vec4(a.prof,b.prof,c.prof,d.prof));
	float perfil = clamp(UV2.x, 0.0, 1.0);
	float hielo = dot(pesos,vec4(a.hielo,b.hielo,c.hielo,d.hielo));
	float orilla = dot(pesos,vec4(a.orilla,b.orilla,c.orilla,d.orilla));
	vec2 wp = (MODEL_MATRIX * vec4(VERTEX,1.0)).xz;
	float ola = (0.55*sin(TIME*1.698+dot(wp,vec2(1.3,0.9)))+0.45*sin(TIME*2.732+dot(wp,vec2(-0.7,1.6))))*orilla*(1.0-hielo)*perfil;
	VERTEX.y = altura - prof*(1.0-perfil) + orilla_mov*ola;
	v_prof = max(0.001, prof*perfil);
	v_corr = a.corr*pesos.x+b.corr*pesos.y+c.corr*pesos.z+d.corr*pesos.w;
	v_caida = a.caida*pesos.x+b.caida*pesos.y+c.caida*pesos.z+d.caida*pesos.w;
	v_grad = vec2((b.y+d.y)-(a.y+c.y),(c.y+d.y)-(a.y+b.y))/(2.0*lado_trocito);
	v_grad += -NORMAL.xz / max(NORMAL.y,0.05) * prof;
	v_pend = dot(pesos,vec4(a.pend,b.pend,c.pend,d.pend));
	v_oleaje = ola;
	v_pos = (MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;
}
"""
