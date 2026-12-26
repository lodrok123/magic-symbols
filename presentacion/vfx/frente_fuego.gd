extends Node3D
## Solo dibujo. Las fases y los vecinos encendidos pertenecen a la maqueta.
const ASC := preload("res://presentacion/vfx/shaders/ascuas_hierba.gdshader")
const RUIDO := preload("res://assets/vfx/lelu_noise/T_PerlinNoise_Tiled.png")
const Huella := preload("res://presentacion/vfx/rebrote_fuego.gd")
const DIRECCIONES := [Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT, Vector2i.UP]
var uniones := {}
var origenes := {}
var huellas := {}
var pendientes := {}
var tiempo := 0.0
var ceniza_visible := false

func encender(c: Vector2i, raiz: Node3D) -> void:
	if huellas.has(c):
		if is_instance_valid(huellas[c]):
			huellas[c].queue_free()
		huellas.erase(c)
	pendientes.erase(c)
	if not origenes.has(c):
		origenes[c] = {"inicio": tiempo, "desvio": Vector3.ZERO}
	if origenes[c].has("bola"):
		origenes[c]["promovida"] = true
	origenes[c]["raiz"] = raiz
	for hijo in raiz.get_children():
		if hijo is MeshInstance3D:
			hijo.set_meta("pie", hijo.position)

## La misma entrada de origen sobrevive al cambio de prendiendo a ardiendo.
func inicio_bola(c: Vector2i) -> void:
	if origenes.has(c):
		origenes[c]["bola"] = tiempo
		origenes[c].raiz.scale = Vector3.ONE * 0.52


func enfriar(c: Vector2i) -> void:
	if not origenes.has(c):
		return
	var nodo: Node3D = origenes[c].raiz
	if not is_instance_valid(nodo):
		return
	var marcas := []
	for m in nodo.get_children():
		if m is MeshInstance3D and not m.mesh is QuadMesh and m.mesh is PlaneMesh:
			marcas.append([m.global_position, m.mesh.size.x * 1.26])
	for paso: Vector2i in DIRECCIONES:
		var id := _clave(c, c + paso)
		if not uniones.has(id):
			continue
		var grupo: Node3D = uniones[id]
		uniones.erase(id)
		for m in grupo.get_children():
			var mat: ShaderMaterial = m.material_override
			if not m.mesh is QuadMesh:
				marcas.append([m.global_position, 1.72])
			m.create_tween().tween_property(mat, "shader_parameter/agua", 1.0, 0.17)
		grupo.create_tween().tween_interval(0.20).finished.connect(grupo.queue_free)
	if not marcas.is_empty():
		pendientes[c] = marcas
	origenes.erase(c)

func _clave(a: Vector2i, b: Vector2i) -> Vector4i:
	return Vector4i(mini(a.x,b.x),mini(a.y,b.y),maxi(a.x,b.x),maxi(a.y,b.y))

func _unir(a: Vector3, b: Vector3) -> Node3D:
	var g := Node3D.new()
	add_child(g)
	g.global_position = a
	g.set_meta("inicio", tiempo)
	var sem := fposmod(a.x * 4.32 + b.z * 3.18, TAU)
	for i in 5:
		var alto := 1.16 + 0.38 * sin(sem + 2.35*i) + 0.13*cos(sem*3.4+i)
		for j in (2 if i == 1 or i == 3 else 1):
			var m := MeshInstance3D.new()
			var mat := ShaderMaterial.new()
			mat.shader = ASC
			mat.set_shader_parameter("ruido", RUIDO)
			mat.set_shader_parameter("fase", sem + 1.87*i)
			mat.set_shader_parameter("suelo", j == 1)
			mat.set_shader_parameter("agua", 0.0)
			mat.render_priority = 0 if j == 1 else 2
			m.material_override = mat
			m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			if j == 0:
				m.mesh = QuadMesh.new()
				m.scale = Vector3(1.29,alto,1.0)
				m.position.y = alto * 0.41
			else:
				var plano := PlaneMesh.new()
				plano.size = Vector2(1.60,1.45)
				m.mesh = plano
				m.position.y = 0.034
			m.set_meta("alto_base", m.scale.y)
			m.set_meta("indice",i)
			g.add_child(m)
	return g

func _curvar(g: Node3D, a: Vector2i, b: Vector2i, fin: float) -> void:
	var p: Vector3 = origenes[a].raiz.global_position
	var q: Vector3 = origenes[b].raiz.global_position
	var d := q - p
	var normal := Vector3(d.z,0,-d.x).normalized()
	var sem := sin(p.x*2.7 + p.z*3.3 + q.x)
	var edad := tiempo - float(g.get_meta("inicio"))
	for m in g.get_children():
		var i := int(m.get_meta("indice"))
		var u := (i + 1.0)/6.0
		var deriva := sin(PI*u)*(0.34*sem + 0.15*sin(4.5*u+sem*4.1+tiempo*1.6)+0.09*cos((i+1)*4.3+sem))
		var pos: Vector3 = d*u + origenes[a].desvio*pow(1.0-u,2.0) + origenes[b].desvio*u*u + normal*deriva
		m.position.x = pos.x
		m.position.z = pos.z
		var fuerza := smoothstep(0.0,0.38,edad-0.19*i)
		if origenes[a].has("bola") or origenes[b].has("bola"):
			var avance := smoothstep(0.0, 2.25, edad - 0.19*i)
			fuerza *= lerpf(0.38, 1.0, avance)
			if m.mesh is QuadMesh:
				var alto := float(m.get_meta("alto_base")) * lerpf(0.32, 1.0, avance)
				m.scale.y = alto
				m.position.y = alto * 0.41
		m.material_override.set_shader_parameter("fuerza", fuerza)
		m.material_override.set_shader_parameter("final_fuego",maxf(fin,1.0-smoothstep(0.0,0.53,edad-0.19*i)))

static func brasas(padre: Node3D, pie: Vector3) -> void:
	VfxPuzle3D._emisor(padre, pie + Vector3.UP * 0.07, "brasa", 9, 0.78, 0.062, 0.77,
		{"color": Color(1.0,0.51,0.10,1.0), "aditivo": true, "hdr": 2.1, "gravedad": -0.34, "abanico": 48.0, "radio_emision": 0.18})


func _combustion(c: Vector2i, fase: Dictionary, dt: float) -> void:
	var edad: float = fase.get("edad_fuego", 0.0)
	var plena := smoothstep(2.35, 4.85, edad)
	var latente := (0.48 + 0.13 * smoothstep(1.0, 2.55, edad)) * (1.0 - plena) * smoothstep(0.64, 1.35, edad)
	var fin := smoothstep(6.3, 9.0, float(fase.t))
	var raiz: Node3D = origenes[c].raiz
	for hijo in raiz.get_children():
		if hijo is MeshInstance3D and hijo.material_override is ShaderMaterial:
			hijo.material_override.set_shader_parameter("latente", latente)
			hijo.material_override.set_shader_parameter("final_fuego", fin)
		elif hijo is OmniLight3D:
			hijo.light_energy = (0.18 + 0.52 * plena) * (1.0 - fin)
	if origenes[c].has("bola"):
		for pulso: float in [1.23,1.73,2.37,2.93,7.7,8.23,8.77,9.27]:
			if edad >= pulso and edad - dt < pulso:
				brasas(self, raiz.global_position + Vector3.UP * 0.15)
				break



func actualizar(dt: float, fases: Dictionary) -> void:
	tiempo += dt
	for c in pendientes:
		var marca := Huella.new()
		add_child(marca)
		huellas[c] = marca
		marca.montar(pendientes[c])
		marca.tree_exiting.connect(_olvidar.bind(c,marca))
	pendientes.clear()
	for c in origenes.keys():
		if not fases.has(c) or not is_instance_valid(origenes[c].raiz) or fases[c].get("fx") != origenes[c].raiz:
			origenes.erase(c)
	var vivos := {}
	for c: Vector2i in origenes:
		_combustion(c, fases[c], dt)
		if origenes[c].has("bola"):
			var edad := tiempo - float(origenes[c].bola)
			# Al cambiar de fase la malla duplica su altura. Compensar el salto.
			var esc := lerpf(0.52, 0.93, smoothstep(0.0, 1.0, edad))
			if origenes[c].get("promovida", false):
				esc = lerpf(0.50, 1.0, smoothstep(0.0, 3.6, float(fases[c].t)))
			origenes[c].raiz.scale = Vector3.ONE * esc
		var p: Vector3 = origenes[c].raiz.global_position
		var suma := Vector3.ZERO
		var n := 0
		for paso: Vector2i in DIRECCIONES:
			if origenes.has(c+paso):
				suma += Vector3(paso.x,0,paso.y)
				n += 1
		var destino := Vector3(0.18*sin(p.z*3.1+p.x),0.0,0.22*sin(p.x*3.48-p.z))
		if n > 1:
			destino += suma * (0.53 if n == 2 else 0.34)
		var anterior: Vector3 = origenes[c].desvio
		origenes[c].desvio = anterior.lerp(destino,1.0-exp(-4.18*dt))
		for m in origenes[c].raiz.get_children():
			if m.has_meta("pie"):
				m.position = m.get_meta("pie") + origenes[c].desvio
	for c: Vector2i in origenes:
		for paso: Vector2i in [Vector2i.RIGHT, Vector2i.DOWN]:
			var q := c + paso
			if not origenes.has(q):
				continue
			var id := _clave(c,q)
			var a := c if origenes[c].inicio <= origenes[q].inicio else q
			var b := q if a == c else c
			if not uniones.has(id):
				if uniones.size() >= (6 if CalidadPresentacion.nivel == CalidadPresentacion.BAJA else 24):
					continue
				uniones[id] = _unir(origenes[a].raiz.global_position,origenes[b].raiz.global_position)
			vivos[id] = true
			_curvar(uniones[id],a,b,smoothstep(7.83,8.98,maxf(fases[c].t,fases[q].t)))
	for id in uniones.keys():
		if not vivos.has(id):
			uniones[id].queue_free()
			uniones.erase(id)

func _olvidar(c: Vector2i, marca: Node3D) -> void:
	if huellas.get(c) == marca:
		huellas.erase(c)

func actualizar_hierba(hierba: Hierba3D) -> void:
	if not ceniza_visible and huellas.is_empty() and origenes.is_empty():
		return
	var sitios := PackedVector4Array()
	for c in origenes:
		var raiz: Node3D = origenes[c].raiz
		if not is_instance_valid(raiz):
			continue
		var edad := tiempo - float(origenes[c].inicio)
		for m in raiz.get_children():
			if m is MeshInstance3D and m.mesh is PlaneMesh and not m.mesh is QuadMesh:
				sitios.append(Vector4(m.global_position.x, m.global_position.z, m.mesh.size.x * 1.26, -1.0 - edad))
	for marca in huellas.values():
		if not is_instance_valid(marca):
			continue
		for zona in marca.zonas:
			sitios.append(Vector4(zona[0].x, zona[0].z, zona[1], marca.edad))
	ceniza_visible = not sitios.is_empty()
	hierba.actualizar_ceniza(sitios)
