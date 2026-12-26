extends "res://objetos/compuerta_3d.gd"

## EL TABLAZÓN (25/12/2026): `; pieza <id> compuerta <x> <y> modelo=tablas [aguante=1.0] [presion=0.55]`
## Una compuerta de tablas que nace cerrada y no se abre con `abre_con`: se VENCE. `desgaste` va de 0 a 1 sumando golpes de agua, fuego (mucho si están
## secas, poco si están mojadas) y la presión (la diferencia de profundidad entre los dos lados). Al llegar a 1 saltan y queda abierta para siempre.
## Sin `class_name` (lo carga `puzle_piezas.gd` con preload).

const Gotas = preload("res://objetos/lengua_cerrojo_3d.gd")
const MODELO_TABLAS: String = "res://arte/gondemunde/go_tablazon.glb"

const D_GOLPE: float = 0.16              ## una flecha o un toque de agua
const D_GOLPE_FUERTE: float = 0.24       ## un haz o un muro
const D_HAZ_S: float = 0.20              ## por segundo de haz sostenido
const D_FUEGO_SECO: float = 0.40
const D_FUEGO_MOJADO: float = 0.26
const D_PESADO: float = 0.30             ## 26/12 (Fase 7): un golpe de tierra (sólido y denso), igual que en el muro agrietado; cuatro la parten sin ayuda del agua
const AGUA_MOJA_U: float = 0.30          ## con esta profundidad en algún lado, las tablas están mojadas
const T_MOJADA: float = 4.0
const D_PRESION_S: float = 0.30          ## daño por segundo…
const PRESION_PASO_U: float = 0.30       ## …por cada tanto de diferencia por encima de `presion`
const CRUJE_EN: Array = [0.25, 0.5, 0.75]
const REZUMA_DESDE: float = 0.5
const T_SALTO: float = 1.8

var aguante: float = 1.0
var presion: float = 0.55
var desgaste: float = 0.0
var crujiendo: bool = false
var rota: bool = false

var _vis: Node3D = null
var _piezas_t: Array = []                ## {nodo, pos, rot, az, mats: [[material, color]]}
var _crujidos: int = 0
var _mojada: float = 0.0
var _t_gota: float = 0.0
var _mat_gota: StandardMaterial3D = null


func _ready() -> void:
	super._ready()
	collision_layer = 0 if rota else Lanzador3D.CAPA_REACTIVO
	if not rota:
		add_to_group(HechizoVivo.GRUPO_TOCABLE)


func _dibujar() -> void:
	if ResourceLoader.exists(MODELO_TABLAS):
		_vis = (load(MODELO_TABLAS) as PackedScene).instantiate() as Node3D
	if _vis == null:
		_vis = _respaldo()
	_vis.name = "Tablazon"
	if not vertical:
		_vis.rotation.y = PI * 0.5       # el modelo tiene el agua corriendo en X
	add_child(_vis)
	var azar := RandomNumberGenerator.new()
	azar.seed = hash(celda)
	var nombres: Array = ["travesano"]
	for i in range(6):
		nombres.append("tabla_%d" % i)
	for nombre in nombres:
		var n: Node3D = _vis.find_child(String(nombre), true, false) as Node3D
		if n == null:
			continue
		var mats: Array = []
		var mallas: Array = n.find_children("*", "MeshInstance3D", true, false)
		if n is MeshInstance3D:
			mallas.append(n)
		for x in mallas:
			var mi: MeshInstance3D = x as MeshInstance3D
			if mi.mesh == null:
				continue
			for j in range(mi.mesh.get_surface_count()):
				var mat: BaseMaterial3D = mi.get_active_material(j) as BaseMaterial3D
				if mat == null:
					continue
				var copia: BaseMaterial3D = mat.duplicate() as BaseMaterial3D
				mi.set_surface_override_material(j, copia)
				mats.append([copia, copia.albedo_color])
		_piezas_t.append({"nodo": n, "pos": n.position, "rot": n.rotation, "az": Vector3(azar.randf_range(-1.0, 1.0), azar.randf_range(-1.0, 1.0), azar.randf_range(-1.0, 1.0)), "mats": mats})
	_mat_gota = StandardMaterial3D.new()
	_mat_gota.albedo_color = Color(0.45, 0.68, 0.9, 0.85)
	_mat_gota.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_mat_gota.roughness = 0.2


## Sin el .glb: seis tablas verticales en el plano Z y un travesaño.
func _respaldo() -> Node3D:
	var raiz := Node3D.new()
	var madera := StandardMaterial3D.new()
	madera.albedo_color = C_ESCLUSA_MADERA
	madera.roughness = 0.9
	var liston := StandardMaterial3D.new()
	liston.albedo_color = C_ESCLUSA_LISTON
	liston.roughness = 0.9
	var ancho: float = Terreno3D.casilla * 0.96
	var alto: float = ALTO + Terreno3D.LECHO_AGUA
	for i in range(6):
		var t := MeshInstance3D.new()
		var b := BoxMesh.new()
		b.size = Vector3(0.16, alto, ancho / 6.0 - 0.03)
		b.material = madera
		t.mesh = b
		t.name = "tabla_%d" % i
		t.position = Vector3(0.0, ALTO - alto * 0.5, -ancho * 0.5 + ancho / 6.0 * (float(i) + 0.5))
		raiz.add_child(t)
	var tr := MeshInstance3D.new()
	var bt := BoxMesh.new()
	bt.size = Vector3(0.26, 0.16, ancho)
	bt.material = liston
	tr.mesh = bt
	tr.name = "travesano"
	tr.position = Vector3(0.0, ALTO * 0.6, 0.0)
	raiz.add_child(tr)
	return raiz


func hoja_de_piedra() -> bool:
	return false


func hoja_de_madera() -> bool:
	return false


func _aplicar(animar: bool) -> void:
	super._aplicar(animar)
	if abierta and not rota:
		_saltar(animar)


func cerrar() -> void:
	if not rota:
		super.cerrar()


## Las tablas saltan: astillas, caen y se van.
func _saltar(animar: bool) -> void:
	rota = true
	desgaste = 1.0
	crujiendo = true
	collision_layer = 0
	if is_in_group(HechizoVivo.GRUPO_TOCABLE):
		remove_from_group(HechizoVivo.GRUPO_TOCABLE)
	if not animar or not is_inside_tree():
		_ocultar_restos()
		return
	Sfx.play(self, "escudo_roto")              # madera rota
	var astilla := StandardMaterial3D.new()
	astilla.albedo_color = C_ESCLUSA_MADERA
	for i in range(10):
		Gotas.gota(self, Vector3(randf_range(-0.5, 0.5), randf_range(0.5, 1.2), randf_range(-0.8, 0.8)), -Terreno3D.LECHO_AGUA, astilla, 0.07)
	var tw: Tween = create_tween().set_parallel(true)
	for d in _piezas_t:
		var n: Node3D = d["nodo"]
		var az: Vector3 = d["az"]
		tw.tween_property(n, "position", (d["pos"] as Vector3) + Vector3(az.x * 1.1, -1.4, az.y * 0.4), T_SALTO).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
		tw.tween_property(n, "rotation", (d["rot"] as Vector3) + Vector3(az.z * 1.3, az.y * 0.8, az.x * 1.5), T_SALTO)
	tw.chain().tween_callback(_ocultar_restos)


func _ocultar_restos() -> void:
	if _vis != null:
		_vis.visible = false


func _danar(cuanto: float) -> void:
	if rota:
		return
	desgaste = minf(1.0, desgaste + cuanto / maxf(aguante, 0.05))
	if desgaste >= 0.999:
		abrir()
		return
	crujiendo = desgaste >= 0.5
	while _crujidos < CRUJE_EN.size() and desgaste >= float(CRUJE_EN[_crujidos]):
		_crujidos += 1
		Sfx.play(self, "tronco_cruje")
	_pintar()


func _pintar() -> void:
	for d in _piezas_t:
		var n: Node3D = d["nodo"]
		var az: Vector3 = d["az"]
		n.position = (d["pos"] as Vector3) + Vector3(0.14 * desgaste * az.x, 0.0, 0.0)
		n.rotation = (d["rot"] as Vector3) + Vector3(0.09 * desgaste * az.y, 0.05 * desgaste * az.z, 0.0)
		for par in d["mats"]:
			var c: Color = par[1]
			(par[0] as BaseMaterial3D).albedo_color = Color(c.r * (1.0 - 0.55 * desgaste), c.g * (1.0 - 0.6 * desgaste), c.b * (1.0 - 0.6 * desgaste), c.a)


## El eje por el que empuja el agua.
func _eje() -> Vector2i:
	return Vector2i(1, 0) if vertical else Vector2i(0, 1)


## Profundidad a un lado (−eje) y al otro (+eje).
func profundidades_lados() -> Vector2:
	var sim: AguaSim3D = Terreno3D.agua_sim
	if sim == null:
		return Vector2.ZERO
	return Vector2(sim.profundidad_casilla(celda - _eje()), sim.profundidad_casilla(celda + _eje()))


## Las tablas se arriman a la boca de la casilla por el lado del agua: en el centro quedaba media casilla seca delante de ellas.
var _arrimada: bool = false
func _arrimar(h: Vector2) -> void:
	if _arrimada or _vis == null or absf(h.x - h.y) < 0.1:
		return
	_arrimada = true
	var e: Vector2i = _eje()
	_vis.position = Vector3(float(e.x), 0.0, float(e.y)) * (-1.0 if h.x > h.y else 1.0) * (Terreno3D.casilla * 0.5 - 0.16)


func _physics_process(delta: float) -> void:
	if rota:
		return
	_mojada = maxf(0.0, _mojada - delta)
	var h: Vector2 = profundidades_lados()
	_arrimar(h)
	var sobra: float = absf(h.x - h.y) - presion
	if sobra > 0.0:
		_danar(D_PRESION_S * sobra / PRESION_PASO_U * delta)
	if rota or desgaste <= REZUMA_DESDE:
		return
	_t_gota -= delta
	if _t_gota > 0.0:
		return
	_t_gota = lerpf(0.3, 0.06, (desgaste - REZUMA_DESDE) / (1.0 - REZUMA_DESDE))
	var e: Vector2i = _eje()
	var seco: float = -1.0 if h.x < h.y else 1.0          # el lado con menos agua
	var junta: float = float(randi_range(-2, 2)) * Terreno3D.casilla * 0.16
	var desde := Vector3(float(e.x), 0.0, float(e.y)) * seco * 0.2 + Vector3(float(e.y), 0.0, float(e.x)) * junta
	desde.y = randf_range(-0.4, 0.3)
	desde += _vis.position
	Gotas.gota(self, desde, -Terreno3D.LECHO_AGUA * 0.6, _mat_gota)


## --- Contrato con los hechizos ---

## 26/12: el golpe que no la daña (aire, hielo). Mucho menos que uno que sí: no debe parecer que cede.
func contacto_sin_efecto() -> void:
	if not rota and is_instance_valid(_vis) and _vis.is_inside_tree():
		preload("res://presentacion/feedback_objeto_3d.gd").sacudir(_vis, 0.012)


func on_spell_hit(rune_data: RuneData, _direccion: Vector3 = Vector3.ZERO, hechizo: Hechizo = null) -> void:
	if rune_data == null or rota:
		return
	var m: Dictionary = Materia.de(hechizo if hechizo != null else rune_data)
	if Materia.calienta(m):
		var h: Vector2 = profundidades_lados()
		if maxf(h.x, h.y) > AGUA_MOJA_U or _mojada > 0.0:
			if get_parent() is Node3D:
				VfxReaccion3D.vapor(get_parent() as Node3D, punto_activacion(), 1.0)
			Sfx.play(self, "siseo_apagado")
			_danar(D_FUEGO_MOJADO)
		else:
			Sfx.play(self, "fuego_impacto")
			_danar(D_FUEGO_SECO)
	elif Materia.riega(m):
		_mojada = T_MOJADA
		var fuerte: bool = hechizo != null and (hechizo.haz or hechizo.es_muro or hechizo.muro_geo or hechizo.volumen_viaja)
		_danar(D_GOLPE_FUERTE if fuerte else D_GOLPE)
	elif Materia.golpea(m):
		if is_instance_valid(_vis) and _vis.is_inside_tree():
			preload("res://presentacion/feedback_objeto_3d.gd").sacudir(_vis, 0.035)
		_danar(D_PESADO)


func spell_reacts(rune_data: RuneData, _direccion: Vector3 = Vector3.ZERO, hechizo: Hechizo = null) -> bool:
	if rune_data == null or rota:
		return false
	var m: Dictionary = Materia.de(hechizo if hechizo != null else rune_data)
	return Materia.calienta(m) or Materia.riega(m) or Materia.golpea(m)


func llenar_chorro(segundos: float, elemento: String) -> void:
	if elemento != "agua" or rota:
		return
	_mojada = T_MOJADA
	_danar(D_HAZ_S * segundos)
