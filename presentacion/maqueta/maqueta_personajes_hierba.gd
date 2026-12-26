@abstract
# Maqueta (prueba_test2), capa 9 de 12: personajes, gato, efectos, hierba en matas y adornos, siembra de riqueza del suelo.
extends "res://presentacion/maqueta/maqueta_letras_nivel.gd"

func _mat_sprite(ruta: String, aditivo: bool, frames: int = 1) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.vertex_color_use_as_albedo = true
	m.albedo_texture = _tex(ruta)
	if aditivo:
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	if frames > 1:
		m.particles_anim_h_frames = frames
		m.particles_anim_v_frames = 1
		m.particles_anim_loop = true
	return m

func _particulas(ruta: String, p: Vector3, cantidad: int, vida: float, caja: Vector3, vel: float,
		apertura: float, tam: float, aditivo: bool, frames: int = 1, gravedad: Vector3 = Vector3.ZERO,
		tam_final: float = 0.4, color: Color = Color.WHITE) -> GPUParticles3D:
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = caja
	pm.direction = Vector3.UP
	pm.spread = apertura
	pm.initial_velocity_min = vel * 0.7
	pm.initial_velocity_max = vel * 1.3
	pm.gravity = gravedad
	pm.scale_min = 0.8
	pm.scale_max = 1.2
	pm.angle_min = -20.0
	pm.angle_max = 20.0
	var curva := Curve.new()
	curva.max_value = 2.0
	curva.add_point(Vector2(0.0, 0.5))
	curva.add_point(Vector2(0.25, 1.0))
	curva.add_point(Vector2(1.0, tam_final))
	var ct := CurveTexture.new()
	ct.curve = curva
	pm.scale_curve = ct
	var grad := Gradient.new()
	grad.offsets = PackedFloat32Array([0.0, 0.15, 0.7, 1.0])
	grad.colors = PackedColorArray([Color(color, 0.0), color, color, Color(color, 0.0)])
	var gt := GradientTexture1D.new()
	gt.gradient = grad
	pm.color_ramp = gt
	if frames > 1:
		pm.anim_speed_min = 1.0
		pm.anim_speed_max = 1.0
	var quad := QuadMesh.new()
	quad.size = Vector2(tam, tam)
	quad.material = _mat_sprite(ruta, aditivo, frames)
	var gp := GPUParticles3D.new()
	gp.amount = cantidad
	gp.lifetime = vida
	gp.process_material = pm
	gp.draw_pass_1 = quad
	gp.visibility_aabb = AABB(Vector3(-6, -2, -6), Vector3(12, 10, 12))
	gp.position = p
	_efectos.add_child(gp)
	return gp

## Pétalos y hojas que caen despacio alrededor de la cámara.
func _ambiente() -> void:
	if estilo == "cueva" or estilo == "ruinas":
		# La cueva: motas de polvo que flotan despacio (no pétalos ni hojas, que caen de los árboles).
		# 7/12 (MS-188, Pablo: «1 a 6»): las ruinas también; los pétalos rosas y las hojas verdes del bosque se leían como objetos que se cogen.
		var p := _particulas(VFX + "polvo.png", Vector3.ZERO, 18, 9.0, Vector3(9, 1.2, 9), 0.08, 60.0, 0.06, false,
			1, Vector3(0.04, 0.02, 0.03), 0.5)
		p.name = "AmbienteCueva"
		return
	var a := _particulas(VFX + "petalo.png", Vector3.ZERO, 26, 7.0, Vector3(9, 0.5, 9), 0.25, 60.0, 0.22, false,
		1, Vector3(0.15, -0.25, 0.05), 1.0)
	a.name = "Ambiente1"
	var b := _particulas(VFX + "hoja.png", Vector3.ZERO, 14, 8.0, Vector3(9, 0.5, 9), 0.2, 60.0, 0.25, false,
		1, Vector3(0.2, -0.22, 0.0), 1.0)
	b.name = "Ambiente2"
	var pm1: ParticleProcessMaterial = a.process_material as ParticleProcessMaterial
	pm1.angular_velocity_min = -60.0
	pm1.angular_velocity_max = 60.0
	var pm2: ParticleProcessMaterial = b.process_material as ParticleProcessMaterial
	pm2.angular_velocity_min = -45.0
	pm2.angular_velocity_max = 45.0

## Los corros de adornos: datos, no números sueltos. El ruido es `_vruido` (el del suelo y las matas), así que sale igual en cada partida y en cada horneado.
const ADORNOS: Dictionary = {
	"tam_corro": 5.5,        ## casillas: tamaño de las manchas del ruido que decide dónde hay corros de adornos (una mancha ≈ 1,5 × esto)
	"umbral": 0.52,          ## por debajo de este valor del ruido no hay adornos: zona vacía
	"suave": 0.18,           ## el corro entra de 0 a `prob_max` entre `umbral` y `umbral + suave`
	"prob_max": 0.45,        ## probabilidad por casilla de llevar un grupo en el corazón de un corro (antes: 0,22 pareja en todo el mapa)
	"max_total": 160,        ## tope de adornos en el mapa; con 19 mapas de cientos de piezas, cada uno es un lote más
	# 2.ª pasada (Pablo: «grupos marcados de 3-5 con una o dos piedras grandes, pocos y bien separados; nada de piedras sueltas»)
	"n_min": 3,              ## piedras por grupo…
	"n_max": 5,              ## …(ambos inclusive); si no caben al menos `n_min` (piezas cerca, camino), el grupo entero se deshace: no quedan piedras sueltas
	"grandes": 2,            ## las primeras `grandes` piedras del grupo salen grandes (escala `escala_grande`); el resto, pequeñas (`escala_pequena`)
	"escala_grande": Vector2(1.15, 1.5),   ## (las piedras `piedra_est_1..4` son pisables y sin cuerpo: más grandes y la chibi las atravesaría a la vista)
	"escala_pequena": Vector2(0.55, 0.9),
	"radio_grupo": 0.75,     ## u: las piedras pequeñas se reparten a esta distancia como mucho de la grande
	"separacion": 3,         ## casillas entre centros de grupos (Chebyshev): grupos pocos y bien separados
	# flores y matas bajas en el BORDE de los corros de hierba (piezas que ya existen en arte/piezas; sin colisión, van a los lotes)
	# 26/11 (Pablo): + flores del pack para decorar el suelo (17c, 18a), la heliconia como flor de ambiente (21b) y el musgo como hierba corta (26b)
	# (la lista de piezas, `borde_ids`, vive ahora en la tabla: `tabla_decorado_bioma.gd`, papel `adorno_borde`)
	"borde_mata": Vector2(0.12, 0.88),   ## valor del campo de matas en que un punto cuenta como borde de corro (la banda del smoothstep de las matas es estrecha)
	"borde_prob": 0.30,      ## probabilidad por casilla de llevar una pieza de borde (la mayoría se descarta por no estar en la banda o por tener algo cerca)
	"borde_escala": Vector2(0.7, 1.05),
	"borde_max": 60,         ## tope de piezas de borde en el mapa
}

var _adornos_borde: int = 0

var _adornos_borde_pos: Array[Vector3] = []

const MATA_MAX_ADORNO: float = 0.08     ## en una casilla de hierba (`,` o `v`) solo hay adornos donde la mata es menor que esto (claro de verdad); en `.` (sin briznas) en cualquier sitio

const PROB_GRUPO_ADORNO: float = 0.22  ## probabilidad de que una casilla libre de claro lleve un grupito

const PROB_SETAS_ADORNO: float = 0.45   ## de los grupitos, los que son de setas (el resto, de piedrecitas)

const RADIO_LIBRE_ADORNO: float = 1.15  ## distancia mínima (unidades) a cualquier pieza, marcador o pieza de puzle

## 26/11: + las setas nuevas del pack Pure Nature que eligió Pablo (TablaVariantes; sin el pack en la máquina no salen: _plantilla vacía)
const ADORNO_SETAS: Array = ["setas", "setas_amarillas", "setas_marrones", "seta_pradera", "seta_amarilla_alta", "seta_amarilla_fina"]

const ADORNO_ESCALA_SETAS: Dictionary = {"setas": Vector2(0.75, 1.1), "setas_amarillas": Vector2(0.75, 1.1), "setas_marrones": Vector2(0.5, 0.7),
	"seta_pradera": Vector2(0.75, 1.1), "seta_amarilla_alta": Vector2(0.75, 1.1), "seta_amarilla_fina": Vector2(0.75, 1.1)}

var _n_adornos: int = 0

var _adornos_setas: int = 0

var _adornos_piedras: int = 0

var _adornos_pos: Array[Vector3] = []     ## donde quedaron (para las pruebas)

## 26/11: la capa de riqueza del suelo de hierba (matas de hierba corta, flores en corros, rocas pequeñas, ramas, restos de ruina): ver `riqueza_suelo_3d.gd`.
## Solo con `riqueza_suelo` y por lotes (`decorado_por_lotes`). Las cuentas quedan en `riqueza_cuentas` (para las pruebas y las capturas).
const RiquezaSuelo = preload("res://presentacion/riqueza_suelo_3d.gd")

var riqueza_cuentas: Dictionary = {}

func _sembrar_riqueza_suelo() -> void:
	riqueza_cuentas = {}
	if not riqueza_suelo or not decorado_por_lotes or estilo == "cueva" or _interior():
		return
	var t0: int = Time.get_ticks_msec()
	riqueza_cuentas = RiquezaSuelo.new().sembrar(self, S, ALTO - HUNDIR, estilo, semilla_decorado, decorado_bioma)
	print("Riqueza del suelo: ", riqueza_cuentas, " en ", Time.get_ticks_msec() - t0, " ms")

## Pone los grupitos de adornos en los claros (antes de `_construir_lotes`: van a los mismos lotes que el resto del decorado, sin colisión).
## Sin azar de verdad: cada grupo sale de la casilla, así que es igual en cada partida.
func _sembrar_adornos() -> void:
	_n_adornos = 0
	_adornos_setas = 0
	_adornos_piedras = 0
	_adornos_pos.clear()
	if not adornos_en_claros or not _solo_zona_v() or not decorado_por_lotes or _interior():
		return
	var variante: String = RocasEstilizadas.variante_de(estilo, nivel, String(get_meta("bioma", "")))
	if variante != RocasEstilizadas.MUSGO:
		return
	var ocupado: Dictionary = _ocupacion_adornos()
	var centros: Array[Vector2i] = []
	_adornos_borde = 0
	_adornos_borde_pos.clear()
	for cz in range(_lado):
		for cx in range(_lado):
			var c := Vector2i(cx, cz)
			var l: String = _letra(c)
			if not (l == "." or l == "," or l == "v") or _bloqueadas.has(c) or _sin_hierba.has(c) or _celdas_pieza.has(c):
				continue
			if detalle_en_bloques and _hash(cx, cz, 94) % 1000 < int(float(ADORNOS["borde_prob"]) * 1000.0) and _adornos_borde < int(ADORNOS["borde_max"]):
				_adorno_borde(c, ocupado)
			if _hash(cx, cz, 91) % 1000 >= int(_prob_adorno(c) * 1000.0):
				continue
			if detalle_en_bloques:
				if _n_adornos + int(ADORNOS["n_max"]) > int(ADORNOS["max_total"]):
					break            # tope del mapa
				var lejos: bool = true
				for o in centros:
					if maxi(absi(o.x - c.x), absi(o.y - c.y)) < int(ADORNOS["separacion"]):
						lejos = false
						break
				if not lejos:
					continue
			var antes: int = _n_adornos
			_grupo_adornos(c, ocupado)
			if _n_adornos > antes:
				centros.append(c)
	print("Adornos de claro: ", _n_adornos, " (", _adornos_setas, " setas, ", _adornos_piedras, " piedrecitas) + ", _adornos_borde, " de borde de corro")

## 2.ª pasada: una flor o mata baja (ADORNOS.borde_ids) en una casilla del BORDE de un corro de hierba (campo de matas entre `borde_mata`). Sin colisión; determinista por casilla.
func _adorno_borde(c: Vector2i, ocupado: Dictionary) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = _hash(c.x, c.y, 95)
	var p := _centro_celda(c, ALTO) + Vector3(rng.randf_range(-0.3, 0.3) * S, 0.0, rng.randf_range(-0.3, 0.3) * S)
	var m: float = _mata_hierba(p.x, p.z)
	var rango: Vector2 = ADORNOS["borde_mata"]
	if m < rango.x or m > rango.y:
		return
	if not _lejos_de_no_hierba(p, c) or _cerca_de_algo(p, ocupado):
		return
	var real: String = _id_real(_del_papel_en("adorno_borde", rng.randi(), c))      # 26/11: la lista de flores y matas bajas sale de la tabla (papel `adorno_borde`)
	if real == "" or not _tiene_plantilla(real):
		return
	var esc_r: Vector2 = ADORNOS["borde_escala"]
	var esc: float = rng.randf_range(esc_r.x, esc_r.y)
	if not _lotes.has(real):
		_lotes[real] = []
	(_lotes[real] as Array).append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * esc), Vector3(p.x, ALTO - HUNDIR, p.z)))
	if not ocupado.has(c):
		ocupado[c] = []
	(ocupado[c] as Array).append(Vector2(p.x, p.z))
	_adornos_borde_pos.append(p)
	_adornos_borde += 1

## Probabilidad de que la casilla `c` lleve un grupito de adornos: en corros por ruido (`ADORNOS`), 0 fuera de ellos; con `detalle_en_bloques` false, la pareja de antes.
func _prob_adorno(c: Vector2i) -> float:
	if not detalle_en_bloques:
		return PROB_GRUPO_ADORNO
	var n: float = _vruido(Vector2(float(c.x) + 0.5, float(c.y) + 0.5) / float(ADORNOS["tam_corro"]), 93)
	return float(ADORNOS["prob_max"]) * smoothstep(float(ADORNOS["umbral"]), float(ADORNOS["umbral"]) + float(ADORNOS["suave"]), n)

## Un grupito (2-4) alrededor de un punto de la casilla `c`, de setas o de piedrecitas pisables.
func _grupo_adornos(c: Vector2i, ocupado: Dictionary) -> void:
	var h: int = _hash(c.x, c.y, 92)
	var rng := RandomNumberGenerator.new()
	rng.seed = h
	var centro := _centro_celda(c, ALTO) + Vector3(rng.randf_range(-0.25, 0.25) * S, 0.0, rng.randf_range(-0.25, 0.25) * S)
	var n: int = 2 + rng.randi() % 3
	var de_setas: bool = rng.randf() < PROB_SETAS_ADORNO
	var variante: String = RocasEstilizadas.variante_de(estilo, nivel, String(get_meta("bioma", "")))
	var id_seta: String = ADORNO_SETAS[rng.randi() % ADORNO_SETAS.size()]
	# 2.ª pasada: grupos de piedras de n_min..n_max con `grandes` piedras grandes y el resto pequeñas alrededor; si no caben n_min, se deshace el grupo entero
	var marcado: bool = detalle_en_bloques and not de_setas
	if marcado:
		n = int(ADORNOS["n_min"]) + rng.randi() % (int(ADORNOS["n_max"]) - int(ADORNOS["n_min"]) + 1)
	var puestos: int = 0
	var tam_lotes: Dictionary = {}
	for id0 in _lotes:
		tam_lotes[id0] = (_lotes[id0] as Array).size()
	var n_pos0: int = _adornos_pos.size()
	var setas_antes := _adornos_setas
	var piedras_antes := _adornos_piedras
	for i in range(n):
		var ang: float = rng.randf() * TAU
		var d: float = rng.randf_range(0.0, 0.5) if i > 0 else 0.0
		if marcado:
			d = rng.randf_range(0.35, float(ADORNOS["radio_grupo"])) if i >= int(ADORNOS["grandes"]) else rng.randf_range(0.0, 0.3) * float(i)
		var p := Vector3(centro.x + cos(ang) * d, ALTO, centro.z + sin(ang) * d)
		var cc: Vector2i = _celda_de(p)
		# La dispersión de una piedra puede llevarla fuera de la casilla del grupo.
		if not _en_mapa(cc) or _bloqueadas.has(cc) or _sin_hierba.has(cc) or _celdas_pieza.has(cc):
			continue
		if _letra(cc) == "v" or _letra(cc) == ",":
			if _mata_hierba(p.x, p.z) > MATA_MAX_ADORNO:
				continue
		if not _lejos_de_no_hierba(p, cc) or _cerca_de_algo(p, ocupado):
			continue
		var giro: float = rng.randf() * TAU
		var id: String
		var esc: float
		if de_setas:
			id = id_seta
			var r: Vector2 = ADORNO_ESCALA_SETAS[id]
			esc = rng.randf_range(r.x, r.y)
			if i > 0 and rng.randf() < 0.4:      # alguna piedrecita entre las setas
				id = RocasEstilizadas.id_de("piedra_est_%d" % (1 + rng.randi() % 4), variante)
				esc = rng.randf_range(0.7, 1.0)
		else:
			id = RocasEstilizadas.id_de("piedra_est_%d" % (1 + rng.randi() % 4), variante)
			if marcado:
				var er: Vector2 = ADORNOS["escala_grande"] if i < int(ADORNOS["grandes"]) else ADORNOS["escala_pequena"]
				esc = rng.randf_range(er.x, er.y)
			else:
				esc = rng.randf_range(0.65, 1.15) if i == 0 else rng.randf_range(0.5, 0.85)
		var real: String = _id_real(id)
		if not _tiene_plantilla(real):
			continue
		if not _lotes.has(real):
			_lotes[real] = []
		(_lotes[real] as Array).append(Transform3D(Basis(Vector3.UP, giro).scaled(Vector3.ONE * esc), Vector3(p.x, ALTO - HUNDIR, p.z)))
		_adornos_pos.append(p)
		_n_adornos += 1
		puestos += 1
		if id.begins_with("setas"):
			_adornos_setas += 1
		else:
			_adornos_piedras += 1
	if detalle_en_bloques and puestos < (int(ADORNOS["n_min"]) if marcado else 2):
		# no cabe el grupo (ni dos setas juntas): fuera lo puesto (nada de piedras ni setas sueltas a medio camino)
		for id1 in _lotes:
			var arr: Array = _lotes[id1]
			while arr.size() > int(tam_lotes.get(id1, 0)):
				arr.pop_back()
		while _adornos_pos.size() > n_pos0:
			_adornos_pos.pop_back()
		_n_adornos -= puestos
		_adornos_piedras = piedras_antes
		_adornos_setas = setas_antes

## Casilla (Vector2i) -> Array[Vector2] (x, z) de todo lo que ya hay puesto: decorado de lotes, el registro de `_poner`, marcadores del editor, las casillas de las
## piezas de puzle del .txt (cofres, setas recogibles, jarrones…: se leen de sus líneas `; pieza`, porque Puzle3D las crea después) y los reactivos.
func _ocupacion_adornos() -> Dictionary:
	var oc: Dictionary = {}
	var anotar := func(x: float, z: float) -> void:
		var k := Vector2i(floori(x / S), floori(z / S))
		if not oc.has(k):
			oc[k] = []
		(oc[k] as Array).append(Vector2(x, z))
	for id in _lotes:
		for t in (_lotes[id] as Array):
			anotar.call((t as Transform3D).origin.x, (t as Transform3D).origin.z)
	for r in _registro:
		var o: Vector3 = ((r as Array)[2] as Transform3D).origin
		anotar.call(o.x, o.z)
	for c in _marca_tf:
		var o2: Vector3 = (_marca_tf[c] as Transform3D).origin
		anotar.call(o2.x, o2.z)
	for rc in _reactivos:
		if is_instance_valid(rc):
			anotar.call((rc as Node3D).position.x, (rc as Node3D).position.z)
	for q in _celdas_puzle_del_mapa():
		var cen := _centro_celda(q, 0.0)
		anotar.call(cen.x, cen.z)
	return oc

## ¿El punto está a MARGEN_ADORNO o más de cualquier casilla vecina que no sea hierba (camino, agua, piedra, marcadores…)? Los árboles # no cuentan. Así el adorno nunca cae donde el suelo se mezcla con el camino.
const MARGEN_ADORNO: float = 0.8

func _lejos_de_no_hierba(p: Vector3, c: Vector2i) -> bool:
	for dz in range(-1, 2):
		for dx in range(-1, 2):
			var q := c + Vector2i(dx, dz)
			var l: String = _letra(q)
			if l == "." or l == "," or l == "v" or l == "#":
				continue
			var ex: float = maxf(maxf(float(q.x) * S - p.x, p.x - float(q.x + 1) * S), 0.0)
			var ez: float = maxf(maxf(float(q.y) * S - p.z, p.z - float(q.y + 1) * S), 0.0)
			if sqrt(ex * ex + ez * ez) < MARGEN_ADORNO:
				return false
	return true

func _cerca_de_algo(p: Vector3, oc: Dictionary) -> bool:
	var k := Vector2i(floori(p.x / S), floori(p.z / S))
	var q := Vector2(p.x, p.z)
	for dz in range(-1, 2):
		for dx in range(-1, 2):
			var lista: Variant = oc.get(k + Vector2i(dx, dz))
			if lista == null:
				continue
			for o in (lista as Array):
				if (o as Vector2).distance_to(q) < RADIO_LIBRE_ADORNO:
					return true
	return false
