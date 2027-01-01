extends "res://herramientas/escenario_base.gd"
## 27/12/2026 · EL ESCUDO AGARRADO AL BRAZO (`AgarreEscudo3D`, Escudo3D.AGARRE_NUEVO) con el goblin real, muestreando cada clip.
## Sin ventana: godot --headless --fixed-fps 30 --path . --script res://herramientas/prueba_agarre_escudo.gd
##   1. El puño queda en el mango y el antebrazo en la correa en todos los clips.
##   2. La cara del escudo mira al frente en reposo, andar y bloqueos, y en reposo no tapa los ojos.
##   3. La hoja no atraviesa cabeza, cuello ni tronco.
##   4. Sin saltos entre fotogramas, tampoco al pasar de guardia a golpe y aguante.
##   5. Con AGARRE_NUEVO = false, el sitio de antes; un goblin sin escudo no cambia.
##   6. Coste por goblin con 10.

const DT: float = 1.0 / 30.0
## Umbrales, puestos con la medida de esta misma prueba (los imprime).
const MAX_PUNO_MANGO: float = 0.045
const MAX_ANTEBRAZO_CORREA: float = 0.050
const ANGULO_FRENTE: Dictionary = {"reposo": 40.0, "andar": 40.0, "correr": 40.0, "bloqueo_golpe": 65.0, "bloqueo_aguanta": 65.0}
const MIN_HOJA_CABEZA: float = 0.09
const MIN_HOJA_CUELLO: float = 0.075
const MIN_HOJA_TRONCO: float = 0.06
const MAX_ASOMA: float = 0.006       ## u (6 mm) que se toleran por delante de la cara del disco
const MAX_SALTO_U: float = 0.085
## Entre clips el cuerpo salta (la guardia de la tapadera se agazapa de golpe): lo que se vigila es cuánto se mueve el escudo DE MÁS respecto al codo.
const MAX_TIRON_U: float = 0.06
const MAX_TIRON_GIRO: float = 45.0
const RADIO_DISCO: float = 0.285 * 0.62

var _mundo: Mundo3D = null


## Guarda las poses FINALES (dentro de la cadena de modificadores; fuera se leen las de antes de modificar).
class Espia extends SkeletonModifier3D:
	var poses: Dictionary = {}
	var todas: Array[Transform3D] = []
	var mundo: Transform3D
	func _process_modification_with_delta(_delta: float) -> void:
		var sk: Skeleton3D = get_skeleton()
		todas.resize(sk.get_bone_count())
		for i in sk.get_bone_count():
			todas[i] = sk.get_bone_global_pose(i)
		mundo = sk.global_transform
		for n in ["LeftForeArm", "LeftHand", "RightHand", "Head", "Neck", "Hips", "HeadTop_End", "LeftArm", "RightArm"]:
			poses[n] = sk.global_transform * sk.get_bone_global_pose(Equipo3D._hueso(sk, n))


func _escenario() -> void:
	var filas: PackedStringArray = []
	for _y in range(6):
		filas.append("......")
	Terreno3D.alturas.clear()
	Terreno3D.permanentes.clear()
	Terreno3D.cargar_datos(filas, {})
	Terreno3D.activar_fuente_casillas()
	_mundo = Mundo3D.new()
	root.add_child(_mundo)
	_cara_sin_saltos()
	await _clips("metal")                          # 28/12: el de la tapadera es `goblin_tapadero`
	await _clips("metal", "goblin_espadachin")     # y el espadachín, lo aprobado el 27/12, sigue igual
	await _clips("madera")
	await _transiciones()
	await _de_antes()
	await _sin_escudo()
	await _coste()
	_mundo.queue_free()
	await process_frame
	if _dichos < 40:
		_ok("la prueba ha llegado al final", false, "solo %d comprobaciones" % _dichos)


func _goblin(material: String, con_escudo: bool = true, x: float = 3.0, otro: String = "") -> Array:
	var id: String = otro if otro != "" else ("goblin_tapadero" if material == "metal" else "goblin_warrior_chibi")
	var p := Vector3(x, 0.0, 3.0)
	var modelo := Pj3D.new()
	_mundo.add_child(modelo)
	modelo.cargar(id)
	modelo.grafo = ArbolAnimPj.GRAFO_REDUCIDO
	modelo.set_alto(0.85)
	modelo.position = p
	var g: Combate3D = Combate3D.equipar(modelo, _mundo, null, null)
	g.altura = 0.85
	g.quieto = true
	g.position = p
	g.mirada = Vector3(0, 0, 1)
	modelo.mirar(Vector3(0, 0, 1), 1.0)
	g.set_physics_process(false)
	g.set_process(false)
	if con_escudo:
		Escudo3D.equipar(g, true, material)
		g.escudo.set_physics_process(false)
	var espia := Espia.new()
	modelo._esqueleto().add_child(espia)
	return [g, espia]


## Muestra de vértices de cabeza (con pelo y orejas) y de tronco y cadera, con sus pesos: cada uno [es_cabeza, [hueso, peso, punto en el hueso]…].
var _cuerpo: Array = []

func _muestra(g: Combate3D) -> void:
	_cuerpo.clear()
	var sk: Skeleton3D = g.pj._esqueleto()
	for mi in sk.find_children("*", "MeshInstance3D", false, false):
		var skin: Skin = (mi as MeshInstance3D).skin
		if skin == null:
			continue
		for sup in (mi as MeshInstance3D).mesh.get_surface_count():
			var arr: Array = (mi as MeshInstance3D).mesh.surface_get_arrays(sup)
			var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			var bo: PackedInt32Array = arr[Mesh.ARRAY_BONES]
			var pe: PackedFloat32Array = arr[Mesh.ARRAY_WEIGHTS]
			var por: int = bo.size() / v.size()
			for k in range(0, v.size(), 9):
				var pesos: Array = []
				var mayor: float = 0.0
				var dom: String = ""
				for j in por:
					var w: float = pe[k * por + j]
					if w <= 0.001:
						continue
					var bi: int = bo[k * por + j]
					var h: int = sk.find_bone(String(skin.get_bind_name(bi))) if String(skin.get_bind_name(bi)) != "" else skin.get_bind_bone(bi)
					pesos.append([h, w, skin.get_bind_pose(bi) * v[k]])
					if w > mayor:
						mayor = w
						dom = sk.get_bone_name(h).trim_prefix("mixamorig_")
				if dom in ["Hips", "Spine", "Spine1", "Spine2", "Neck", "Head", "LeftUpLeg", "RightUpLeg"]:
					_cuerpo.append([dom == "Head", pesos])


## Cuánto asoma (u) el cuerpo y la cabeza por delante de la cara de fuera del disco: [tronco y cadera, cabeza]. El cuerpo cuenta dentro del radio; la cabeza, también
## rozando el borde (hasta `R_CABEZA`) y en cuanto pasa del plano del reborde: así se ve el borde metido en la boca.
const R_CUERPO: float = 0.27
const R_CABEZA: float = 0.295

func _asoma(g: Combate3D, espia: Espia) -> Vector2:
	var t: Transform3D = g.escudo.global_transform.affine_inverse() * espia.mundo
	var metal: bool = g.escudo.material == "metal"
	var r := Vector2.ZERO
	for vert in _cuerpo:
		var p := Vector3.ZERO
		var suma: float = 0.0
		for q in vert[1]:
			p += (espia.todas[q[0]] * (q[2] as Vector3)) * float(q[1])
			suma += float(q[1])
		var l: Vector3 = t * (p / maxf(suma, 0.001))
		var radio: float = Vector2(l.x, l.y).length()
		var cabeza: bool = vert[0]
		if radio >= (R_CABEZA if cabeza else R_CUERPO):
			continue
		var cara: float = -0.01 + 0.044 * sqrt(maxf(0.0, 1.0 - radio * radio / 0.0676)) if metal else 0.0
		var limite: float = 0.0 if cabeza else maxf(cara, 0.0)
		var d: float = (l.z - limite) * Escudo3D.ESCALA_EN_BRAZO
		if cabeza:
			r.y = maxf(r.y, d)
		else:
			r.x = maxf(r.x, d)
	return r


func _fuera(g: Combate3D) -> void:
	g.pj.queue_free()
	g.queue_free()
	for _i in 3:
		await process_frame


func _frames(n: int) -> void:
	for _i in n:
		await process_frame


func _poner(g: Combate3D, clip: String, t: float) -> void:
	g.pj._ap.play(clip)
	g.pj._ap.seek(t, true)
	g.pj._ap.pause()


func _manual(g: Combate3D) -> void:
	g.pj.arbol().active = false
	g.pj._ap.active = true


static func _seg(p: Vector3, a: Vector3, b: Vector3) -> float:
	var ab: Vector3 = b - a
	return p.distance_to(a + ab * clampf((p - a).dot(ab) / maxf(ab.length_squared(), 0.000001), 0.0, 1.0))


## El eje del mango de la tapadera (modelo.py, `eje_mango`), en el espacio del escudo.
static func _eje_mango(y: float) -> Vector3:
	return Vector3(-0.105 + 0.22 * (y - 0.04), y, -0.092 - 0.35 * (y - 0.04))


## Las medidas de este fotograma.
func _medir(g: Combate3D, espia: Espia) -> Dictionary:
	var P: Dictionary = espia.poses
	var e: Escudo3D = g.escudo
	var E: Vector3 = (P["LeftForeArm"] as Transform3D).origin
	var W: Vector3 = (P["LeftHand"] as Transform3D).origin
	var puno: Vector3 = (P["LeftHand"] as Transform3D) * (e.agarre.puno_izq() if e.agarre != null else AgarreEscudo3D.PUNO_IZQ)
	var t: Transform3D = e.global_transform
	# 28/12: la tapadera (metal) rehizo mango y correa a la medida de `goblin_tapadero` (tapadera/modelo.py: eje_mango y BRAZO_MEDIDO); la de madera, los de siempre.
	var metal: bool = e.material == "metal"
	var mango_bajo: Vector3 = _eje_mango(-0.07) if metal else Vector3(-0.12, -0.11, -0.073)
	var mango_alto: Vector3 = _eje_mango(0.14) if metal else Vector3(-0.12, 0.11, -0.073)
	var mango: Vector3 = t * (_eje_mango(0.04) if metal else Vector3(-0.12, 0.0, -0.073))
	var correa: Vector3 = t * (Vector3(0.065, 0.051, -0.102) if metal else Vector3(0.065, 0.0, -0.073))
	var n: Vector3 = t.basis.z.normalized()
	var r: Dictionary = {
		# El mango es un palo vertical y la correa una tira vertical: vale cualquier altura de ellos.
		"puno": _seg(puno, t * mango_bajo, t * mango_alto),
		"puno_punto": puno.distance_to(mango),
		"ante": minf(_seg(correa, E, W), _seg(correa, E, puno)),
		"frente": rad_to_deg(n.angle_to(g.pj.global_transform.basis.z.normalized())),
		"pos": t.origin - g.pj.global_position, "n": n}
	# Ojos: en el espacio de la cabeza en reposo están a 0,09 u por encima de su hueso y 0,09 delante.
	var sk: Skeleton3D = g.pj._esqueleto()
	var h: int = Equipo3D._hueso(sk, "Head")
	var reposo: Transform3D = sk.global_transform * sk.get_bone_global_rest(h)
	var tapa: int = 0
	var f: Vector3 = g.pj.global_transform.basis.z.normalized()
	for x in [-0.045, 0.045]:
		var ojo: Vector3 = (P["Head"] as Transform3D) * (reposo.affine_inverse() * (reposo.origin + Vector3(x, 0.09, 0.09)))
		var den: float = f.dot(n)
		if absf(den) > 0.05:
			var s: float = (t.origin - ojo).dot(n) / den
			if s > 0.0 and (ojo + f * s).distance_to(t.origin) < RADIO_DISCO:
				tapa += 1
	r["ojos"] = tapa
	var espada: Node3D = Equipo3D.espada_de(g.pj)
	if espada != null:
		var sm: Transform3D = (P["RightHand"] as Transform3D) * espada.transform
		var cab: float = 9.0
		var cue: float = 9.0
		var tro: float = 9.0
		for i in range(11):
			var q: Vector3 = sm * Vector3(0.0, 0.08 + 0.42 * i / 10.0, 0.0)
			var head: Vector3 = (P["Head"] as Transform3D).origin
			var top: Vector3 = (P["HeadTop_End"] as Transform3D).origin
			cab = minf(cab, _seg(q, head.lerp(top, 0.25), head.lerp(top, 0.8)))
			cue = minf(cue, _seg(q, (P["Neck"] as Transform3D).origin, head))
			tro = minf(tro, _seg(q, (P["Hips"] as Transform3D).origin, (P["Neck"] as Transform3D).origin))
		r["cabeza"] = cab
		r["cuello"] = cue
		r["tronco"] = tro
	return r


func _lista(g: Combate3D, material: String) -> Dictionary:
	var pj: Pj3D = g.pj
	return {"reposo": pj.clip_de("idle"), "andar": pj.clip_de("walk"), "andar2": pj.clip_de("walk02"), "correr": pj.clip_de("run"), "ataque": pj.clip_de("attack"),
		"golpe": pj.clip_de("hit"), "bloqueo_golpe": String(Escudo3D.ANIM_GOLPE[material]), "bloqueo_aguanta": String(Escudo3D.ANIM_AGUANTA[material]),
		"bloqueo_golpe_otro": "", "respingo": Escudo3D.CLIP_QUEMA, "sacudirse": pj.clip_de("mano_quemada"), "recoger": Escudo3D.CLIP_RECOGE, "brazo_ardiendo": Escudo3D.ANIM_BRAZO_ARDIENDO}


func _clips(material: String, otro: String = "") -> void:
	var a: Array = _goblin(material, true, 3.0, otro)
	var g: Combate3D = a[0]
	_manual(g)
	_muestra(g)
	await _frames(3)
	var lista: Dictionary = _lista(g, material)
	for nombre in lista:
		var clip: String = String(lista[nombre])
		if clip == "" or not g.pj._ap.has_animation(clip):
			continue
		var an: Animation = g.pj._ap.get_animation(clip)
		_poner(g, clip, 0.0)
		await _frames(8)
		var peor: Dictionary = {"puno": 0.0, "puno_punto": 0.0, "ante": 0.0, "frente": 0.0, "ojos": 0, "cabeza": 9.0, "cuello": 9.0, "tronco": 9.0, "salto": 0.0}
		var antes: Vector3 = Vector3.INF
		var mira_cuerpo: bool = nombre in ["reposo", "andar", "andar2", "correr", "golpe", "bloqueo_golpe", "bloqueo_aguanta"]
		var asoma := Vector2.ZERO
		var empuje_max: float = 0.0
		var n: int = mini(int(an.length / DT), 90)
		for i in range(n):
			_poner(g, clip, an.length * float(i) / float(n))
			await process_frame
			var m: Dictionary = _medir(g, a[1])
			if mira_cuerpo:
				asoma = asoma.max(_asoma(g, a[1]))
				empuje_max = maxf(empuje_max, g.escudo.agarre.empuje)
			for k in ["puno", "puno_punto", "ante", "frente", "ojos"]:
				peor[k] = maxf(peor[k], m[k])
			for k in ["cabeza", "cuello", "tronco"]:
				if m.has(k):
					peor[k] = minf(peor[k], m[k])
			if antes != Vector3.INF and an.length / n < DT * 1.5:
				peor["salto"] = maxf(peor["salto"], antes.distance_to(m["pos"]))
			antes = m["pos"]
		var id: String = "%s %s%s" % [material, nombre, "" if otro == "" else " (%s)" % otro]
		print("  MEDIDA %-24s puño-mango %.3f (punto %.3f) antebrazo-correa %.3f frente %.0f° ojos %d hoja cab %.3f cue %.3f tro %.3f salto %.3f" % [id, peor.puno, peor.puno_punto, peor.ante, peor.frente, peor.ojos, peor.cabeza, peor.cuello, peor.tronco, peor.salto])
		if mira_cuerpo:
			print("  MEDIDA %-24s asoma tronco %.3f cabeza %.3f (hombro adelantado %.3f, %d sondas)" % [id, asoma.x, asoma.y, empuje_max, g.escudo.agarre._sondas.reduce(func(acc: int, x: Array) -> int: return acc + (x[2] as PackedVector3Array).size(), 0)])
			_ok(id + ": nada del cuerpo asoma por el disco", asoma.x <= MAX_ASOMA and asoma.y <= MAX_ASOMA, "tronco %.3f cabeza %.3f" % [asoma.x, asoma.y])
		_ok(id + ": puño en el mango", peor.puno <= MAX_PUNO_MANGO, "%.3f" % peor.puno)
		_ok(id + ": antebrazo en la correa", peor.ante <= MAX_ANTEBRAZO_CORREA, "%.3f" % peor.ante)
		if ANGULO_FRENTE.has(nombre):
			_ok(id + ": cara al frente", peor.frente <= float(ANGULO_FRENTE[nombre]), "%.0f°" % peor.frente)
		if nombre == "reposo":
			_ok(id + ": no tapa los ojos", peor.ojos == 0, "%d" % peor.ojos)
		if material == "metal" and nombre != "brazo_ardiendo":      # el metal no arde: la tapadera nunca pone ese clip
			_ok(id + ": la hoja fuera de cabeza, cuello y tronco", peor.cabeza >= MIN_HOJA_CABEZA and peor.cuello >= MIN_HOJA_CUELLO and peor.tronco >= MIN_HOJA_TRONCO,
				"%.3f %.3f %.3f" % [peor.cabeza, peor.cuello, peor.tronco])
		if nombre in ["reposo", "andar", "correr", "bloqueo_aguanta"]:
			_ok(id + ": sin saltos", peor.salto <= MAX_SALTO_U, "%.3f" % peor.salto)
	await _fuera(g)


## El antebrazo barre de un lado a otro PASANDO por apuntar al frente (y algo por encima y por debajo): la cara no salta ni deja de ser perpendicular.
func _cara_sin_saltos() -> void:
	var peor: float = 0.0
	var fuera_de_perp: float = 0.0
	for alto in [-0.3, -0.05, 0.0, 0.05, 0.3]:
		var n := Vector3.ZERO
		for i in range(121):
			var a: float = lerpf(-PI * 0.6, PI * 0.6, i / 120.0)
			var eje: Vector3 = Vector3(sin(a), alto, cos(a)).normalized()
			var m: Vector3 = AgarreEscudo3D.cara(eje, Vector3.BACK, Vector3.RIGHT, Vector3.RIGHT if n == Vector3.ZERO else n, 0.0 if n == Vector3.ZERO else DT)
			if n != Vector3.ZERO:
				peor = maxf(peor, rad_to_deg(n.angle_to(m)))
			fuera_de_perp = maxf(fuera_de_perp, absf(m.dot(eje)))
			n = m
	_ok("la cara no salta cuando el antebrazo apunta al frente", peor <= 28.0 and fuera_de_perp < 0.001, "%.1f° por paso como mucho, %.4f" % [peor, fuera_de_perp])


## Con el árbol de verdad: guardia → golpe → aguante → reposo, y soltar la guardia al perder el escudo.
func _transiciones() -> void:
	var a: Array = _goblin("metal")
	var g: Combate3D = a[0]
	g.pj.jugar("idle")
	await _frames(12)
	var antes: Vector3 = _medir(g, a[1]).pos
	var peor: float = 0.0
	var peor_n: float = 0.0
	var antes_n: Vector3 = _medir(g, a[1]).n
	var codo_a: Vector3 = (a[1] as Espia).poses["LeftForeArm"].origin
	var arbol: ArbolAnimPj = g.pj.arbol()
	var guion: Dictionary = {0: ["lanzar_bloqueo", String(Escudo3D.ANIM_GOLPE["metal"]), 0.04], 12: ["lanzar_bloqueo_aguanta", String(Escudo3D.ANIM_AGUANTA["metal"]), 0.12]}
	for i in range(60):
		if guion.has(i):
			arbol.pedir(guion[i][0], guion[i][1], {"bucle": Animation.LOOP_LINEAR, "mezcla": guion[i][2]})
		if i == 36:
			g.pj.animacion_actual = ""
			g.pj.jugar("idle")
		await process_frame
		var m: Dictionary = _medir(g, a[1])
		var codo: Vector3 = (a[1] as Espia).poses["LeftForeArm"].origin
		peor = maxf(peor, antes.distance_to(m.pos) - codo_a.distance_to(codo))
		codo_a = codo
		peor_n = maxf(peor_n, rad_to_deg(antes_n.angle_to(m.n)))
		antes = m.pos
		antes_n = m.n
	print("  MEDIDA transiciones: el escudo se mueve como mucho %.3f u más que el codo y gira %.0f° en un fotograma (30 fps)" % [peor, peor_n])
	_ok("guardia → golpe → aguante → reposo sin tirones", peor <= MAX_TIRON_U and peor_n <= MAX_TIRON_GIRO, "%.3f u, %.0f°" % [peor, peor_n])
	var ag: AgarreEscudo3D = g.escudo.agarre
	_ok("de vuelta al reposo la guardia está puesta", ag.peso_izq > 0.99 and ag.peso_guardia > 0.99, "%.2f %.2f" % [ag.peso_izq, ag.peso_guardia])
	g.escudo.estado = "suelto"
	await _frames(12)
	_ok("con la tapadera en el suelo no hay guardia", ag.peso_izq == 0.0 and ag.peso_guardia == 0.0)
	g.escudo.estado = "entero"
	await process_frame
	_ok("al recuperarla vuelve suave", ag.peso_izq > 0.0 and ag.peso_izq < 0.6, "%.2f" % ag.peso_izq)
	var codo_q: Vector3 = (a[1] as Espia).poses["LeftForeArm"].origin
	_manual(g)
	_poner(g, g.pj.clip_de("idle"), 1.5)
	await _frames(40)
	codo_q = (a[1] as Espia).poses["LeftForeArm"].origin
	await _frames(40)
	_ok("el hombro adelantado no se acumula de un fotograma a otro", codo_q.distance_to((a[1] as Espia).poses["LeftForeArm"].origin) < 0.001,
		"%.4f" % codo_q.distance_to((a[1] as Espia).poses["LeftForeArm"].origin))
	_ok("la caja de choque sigue al escudo", g.escudo._choque.global_position.distance_to(g.escudo.global_position) < 0.001)
	await _fuera(g)


func _de_antes() -> void:
	Escudo3D.AGARRE_NUEVO = false
	var a: Array = _goblin("metal")
	var g: Combate3D = a[0]
	await _frames(3)
	var e: Escudo3D = g.escudo
	_ok("con AGARRE_NUEVO = false no hay modificador", e.agarre == null and g.pj._esqueleto().get_node_or_null("AgarreEscudo") == null)
	var hueso: Transform3D = g.pj.hueso_ahora(Escudo3D.HUESO_ESCUDO)
	var b: Basis = hueso.basis.orthonormalized()
	var sitio: Vector3 = hueso.origin + b * Escudo3D.POS_EN_BRAZO + Vector3(0, 0, 1) * Escudo3D.ADELANTE_EN_BRAZO + Vector3(0.0, -Escudo3D.BAJADA_EN_BRAZO, 0.0)
	e._colocar()
	_ok("con AGARRE_NUEVO = false, el sitio de antes", e.global_position.distance_to(sitio) < 0.001, "%.4f" % e.global_position.distance_to(sitio))
	await _fuera(g)
	# Para comparar (no comprueba nada): el hueco de antes y el de ahora, del plano del disco al puño y al codo, en el peor fotograma de reposo, andar, correr, ataque y golpe.
	for nuevo in [false, true]:
		Escudo3D.AGARRE_NUEVO = nuevo
		var c: Array = _goblin("metal")
		var g2: Combate3D = c[0]
		_manual(g2)
		var peor_mano: float = 0.0
		var peor_codo: float = 0.0
		for rol in ["idle", "walk", "run", "attack", "hit"]:
			var clip: String = g2.pj.clip_de(rol)
			var largo: float = g2.pj._ap.get_animation(clip).length
			_poner(g2, clip, 0.0)
			await _frames(8)
			for i in range(24):
				_poner(g2, clip, largo * i / 24.0)
				await process_frame
				g2.escudo._colocar()
				var t: Transform3D = g2.escudo.global_transform
				var n: Vector3 = t.basis.z.normalized()
				var puno: Vector3 = (c[1] as Espia).poses["LeftHand"] * (g2.escudo.agarre.puno_izq() if g2.escudo.agarre != null else AgarreEscudo3D.PUNO_IZQ)
				var codo: Vector3 = (c[1] as Espia).poses["LeftForeArm"].origin
				peor_mano = maxf(peor_mano, (t.origin - puno).dot(n))
				peor_codo = maxf(peor_codo, (t.origin - codo).dot(n))
		print("  MEDIDA hueco %s: del puño al plano del disco %.3f u, del codo %.3f u (peor fotograma)" % ["AHORA" if nuevo else "ANTES", peor_mano, peor_codo])
		await _fuera(g2)
	Escudo3D.AGARRE_NUEVO = true


func _sin_escudo() -> void:
	for id in ["metal", "madera"]:
		var poses: Array = []
		for nuevo in [false, true]:
			Escudo3D.AGARRE_NUEVO = nuevo
			var a: Array = _goblin(id, false)
			var g: Combate3D = a[0]
			_manual(g)
			_poner(g, g.pj.clip_de("walk"), 0.3)
			await _frames(6)
			poses.append([(a[1] as Espia).poses.duplicate(), g.pj._esqueleto().get_node_or_null("AgarreEscudo")])
			await _fuera(g)
		var igual: bool = poses[1][1] == null and not (poses[0][0] as Dictionary).is_empty()
		for k in (poses[0][0] as Dictionary):
			igual = igual and (poses[0][0][k] as Transform3D).is_equal_approx(poses[1][0][k])
		_ok("un goblin %s sin escudo no cambia en nada" % id, igual)
	Escudo3D.AGARRE_NUEVO = true


func _coste() -> void:
	var gs: Array = []
	for i in range(10):
		var a: Array = _goblin("metal" if i % 2 == 0 else "madera", true, 0.5 + 0.5 * i)
		gs.append(a[0])
		(a[0] as Combate3D).pj.jugar("walk")
	await _frames(10)
	var suma: float = 0.0
	var n: int = 0
	for _i in range(60):
		await process_frame
		for g in gs:
			suma += (g as Combate3D).escudo.agarre.coste_us
			n += 1
	var medio: float = suma / maxf(n, 1.0)
	print("  MEDIDA coste: %.1f µs por goblin y fotograma (10 goblins: %.2f ms)" % [medio, medio * 10.0 / 1000.0])
	_ok("el coste por goblin es pequeño", medio < 250.0, "%.1f µs" % medio)
	for g in gs:
		await _fuera(g)
