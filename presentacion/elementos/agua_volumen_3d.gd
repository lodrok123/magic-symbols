extends "res://presentacion/agua_metaballs_3d.gd"
## Mantiene chorro, chorro_fisico, detener y salpico. Los emisores son
## mandos compatibles; la superficie se dibuja en el mundo y recibe oclusión.
## No añade agua a la simulación: eso ya corresponde a fuentes/hechizos.
const Calidad = preload("res://nucleo/calidad_elementos.gd")
const Presupuesto = preload("res://presentacion/elementos/presupuesto_elementos.gd")
const Superficie = preload("res://presentacion/elementos/superficie_liquida.gd")
const Fondo = preload("res://presentacion/elementos/fondo_mallas.gd")
const LIQUIDO = preload("res://presentacion/elementos/liquido_volumen.gdshader")
const Recursos = preload("res://presentacion/elementos/recursos_elementales.gd")
var emisores: Dictionary = {}
var fondo = Fondo.new()
var gestor: Node
var generador := RandomNumberGenerator.new()
var particulas_visibles: int = 0
var triangulos: int = 0
var cpu_malla_us: int = 0

func _ready() -> void:
	gestor = Presupuesto.obtener(self)
	generador.seed = 73421

func _exit_tree() -> void:
	if is_instance_valid(gestor): gestor.cancelar(self)

func _emisor(origen: Vector3, direccion: Vector3, velocidad: float, abanico: float, radio_gota: float) -> GPUParticles3D:
	var e := GPUParticles3D.new()
	var pm := ParticleProcessMaterial.new()
	pm.direction = direccion.normalized()
	pm.spread = abanico
	pm.initial_velocity_min = velocidad * 0.85
	pm.initial_velocity_max = velocidad * 1.15
	pm.gravity = Vector3(0, -9.8, 0)
	e.process_material = pm
	add_child(e)
	e.global_position = origen
	var mi: MeshInstance3D = fondo.tomar(self)
	mi.top_level = true
	mi.global_transform = Transform3D.IDENTITY
	var mat: ShaderMaterial = Recursos.liquido()
	mi.material_override = mat
	emisores[e.get_instance_id()] = {"e": weakref(e), "p": [], "credito": 0.0, "primera": true, "radio": maxf(radio_gota, 0.07), "malla": mi, "superficie": Superficie.new(), "desde": 1.0}
	return e

func _process(delta: float) -> void:
	var perfil: Dictionary = Calidad.valores()
	particulas_visibles = 0
	triangulos = 0
	for id in emisores.keys():
		var s: Dictionary = emisores[id]
		var e: GPUParticles3D = s.e.get_ref()
		var vivas: Array = []
		for p in s.p:
			p.edad += delta
			if p.edad >= p.vida: continue
			p.v += p.g * delta
			p.pos += p.v * delta
			vivas.append(p)
		s.p = vivas
		if e != null and e.emitting:
			var pm := e.process_material as ParticleProcessMaterial
			var cantidad: int = 0
			if e.one_shot:
				if s.primera: cantidad = e.amount
			else:
				s.credito += delta * float(e.amount) / maxf(e.lifetime, 0.01)
				cantidad = floori(s.credito)
				s.credito -= cantidad
			s.primera = false
			cantidad = mini(cantidad, maxi(0, int(perfil.chorro_particulas) - particulas_visibles - vivas.size()))
			for k in range(cantidad):
				var desvio := Vector3(generador.randf_range(-1,1), generador.randf_range(-1,1), generador.randf_range(-1,1)) * sin(deg_to_rad(pm.spread))
				var dir: Vector3 = (pm.direction + desvio).normalized()
				s.p.append({"pos": e.global_position, "v": dir * generador.randf_range(pm.initial_velocity_min, pm.initial_velocity_max), "g": pm.gravity, "edad": 0.0, "vida": e.lifetime})
		particulas_visibles += s.p.size()
		triangulos += s.superficie.triangulos
		if e == null and s.p.is_empty():
			fondo.soltar(s.malla)
			emisores.erase(id)
			continue
		s.desde += delta
		if s.desde >= 1.0 / float(perfil.chorro_hz):
			s.desde = 0.0
			gestor.pedir(self, "chorro_%d" % id, _reconstruir.bind(id), 0.5)

func _reconstruir(id: int) -> void:
	if not emisores.has(id): return
	var s: Dictionary = emisores[id]
	var posiciones: Array[Vector3] = []
	for p in s.p: posiciones.append(p.pos)
	if posiciones.is_empty():
		s.malla.visible = false
		return
	var caja := AABB(posiciones[0], Vector3.ZERO)
	for p in posiciones: caja = caja.expand(p)
	caja = caja.grow(s.radio * 1.6)
	s.superficie.caja = caja
	var paso: float = float(s.radio) * 0.65
	s.superficie.tam = Vector3i(clampi(ceili(caja.size.x/paso)+1,4,30), clampi(ceili(caja.size.y/paso)+1,4,30), clampi(ceili(caja.size.z/paso)+1,4,30))
	fondo.poner(s.malla, s.superficie.construir(posiciones, s.radio))
	s.malla.visible = s.malla.mesh.get_surface_count() > 0
	cpu_malla_us = s.superficie.cpu_us
