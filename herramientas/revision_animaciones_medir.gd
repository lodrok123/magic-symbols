extends SceneTree
## REVISIÓN DE ANIMACIONES: MEDIDAS (6/12, Pablo: «revisa las animaciones, revisa los ángulos y busca movimientos naturales»).
## Monta cada personaje humanoide por la MISMA ruta que el juego (Pj3D.cargar: clips de ClipsFamilia, postura, zancada) y recorre TODOS sus clips a 30 fps midiendo
## las articulaciones en el esqueleto: codos y rodillas con signo (doblados al revés o de lado), muñecas, tobillos, cuello, columna, muslos, brazos por detrás,
## manos dentro del torso, pies bajo el suelo o flotando, saltos de un fotograma (tirones), costura del bucle y temblor de las manos.
## No decide nada: escribe los avisos con el instante del peor fotograma en docs/revision_animaciones_2026-12-06/medidas.json. El veredicto se pone mirando las tiras
## (herramientas/revision_animaciones_capturar.gd). No modifica ningún archivo del juego. Sin ventana:
##   godot --headless --path . --script res://herramientas/revision_animaciones_medir.gd [-- id1,id2,...]

const SALIDA: String = "res://docs/revision_animaciones_2026-12-06"
const FPS: float = 30.0
## Los humanoides (esqueleto mixamorig) que carga el juego. Fuera: los modelos antiguos de la jugadora (chibi_elf, woodland_wanderer, jugadora_base), sustituidos
## por jugadora_intermedia, y los cuadrúpedos (loberno, lince, gato, canouro, jabalí), que necesitan otros criterios.
const IDS: PackedStringArray = ["jugadora_intermedia", "goblin_warrior_chibi", "goblin_archer_chibi", "goblin_asesino", "goblin_chaman", "golem_piedra", "elemental_bosque",
	"marimanta", "goblin_base", "benvito", "elfo_base", "alchemist_elf", "bookseller_chibi", "ranger_human", "grandmaster", "pedro_chosco", "moura_viajera", "inquisidor",
	"santa_compana_cruz", "santa_compana_vela", "tendera_sumicio", "dona_comba", "anciano_sumicio", "wanderer_sumicio", "mira_sumicio", "iria_sumicio", "mosscap_sumicio",
	"grubwick_sumicio", "grumbletwig_sumicio", "forest_witch_sumicio"]
const HUESOS: PackedStringArray = ["hips", "spine", "spine1", "spine2", "neck", "head",
	"leftshoulder", "leftarm", "leftforearm", "lefthand", "rightshoulder", "rightarm", "rightforearm", "righthand",
	"leftupleg", "leftleg", "leftfoot", "lefttoebase", "rightupleg", "rightleg", "rightfoot", "righttoebase"]
## [nombre, hueso de arriba, hueso de la articulación, hueso del extremo]
const BISAGRAS: Array = [["codo izquierdo", "leftarm", "leftforearm", "lefthand"], ["codo derecho", "rightarm", "rightforearm", "righthand"],
	["rodilla izquierda", "leftupleg", "leftleg", "leftfoot"], ["rodilla derecha", "rightupleg", "rightleg", "rightfoot"]]
## Roles que el juego reproduce en bucle: se les mide la costura (último fotograma contra el primero).
const EN_BUCLE: PackedStringArray = ["idle", "walk", "walk02", "walk_back", "run", "swim", "talk", "cargar_idle", "cargar_andar", "empujar", "trazar", "guardia", "paso_lado",
	"talar", "cavar", "pensar", "cast_conjuro_mantener"]
## Roles en los que el cuerpo va al suelo o al agua a propósito: no se les mide «pies bajo el suelo» ni «flota».
const SIN_SUELO: PackedStringArray = ["death", "swim", "roll", "drown", "empujado", "levantarse", "resbalar", "expuesto", "cast_surgir"]

var _refs: Dictionary = {}       ## bisagra -> eje medio de flexión en el marco del hueso de arriba (del personaje en curso)


func _initialize() -> void:
	_correr()


func _correr() -> void:
	Pj3D.validar_al_cargar = false
	var ids: PackedStringArray = IDS
	var a: PackedStringArray = OS.get_cmdline_user_args()
	if a.size() > 0:
		ids = a[0].split(",")
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(SALIDA))
	var todo: Array = []
	for id in ids:
		var r: Dictionary = await _personaje(String(id))
		if not r.is_empty():
			todo.append(r)
	var f := FileAccess.open(SALIDA.path_join("medidas.json"), FileAccess.WRITE)
	f.store_string(JSON.stringify({"fecha": "2026-12-06", "personajes": todo}, "\t"))
	f.close()
	print("ESCRITO ", SALIDA.path_join("medidas.json"))
	quit()


func _personaje(id: String) -> Dictionary:
	var pj := Pj3D.new()
	root.add_child(pj)
	if not pj.cargar(id) or pj._ap == null:
		print("FALTA ", id)
		pj.queue_free()
		return {}
	pj.set_alto(1.0)
	await process_frame
	await process_frame
	pj.set_process(false)
	if pj._arbol != null:
		pj._arbol.active = false
	pj._ap.active = true
	var sk: Skeleton3D = pj.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	var mapa: Dictionary = {}
	for i in range(sk.get_bone_count()):
		var k: String = sk.get_bone_name(i).replace("mixamorig", "").lstrip("_:").to_lower()
		if not mapa.has(k):
			mapa[k] = i
	var idx: Dictionary = {}
	for h in HUESOS:
		idx[h] = int(mapa.get(h, -1))
	if int(idx["hips"]) < 0 or int(idx["head"]) < 0 or int(idx["leftleg"]) < 0 or int(idx["leftforearm"]) < 0:
		print("NO HUMANOIDE ", id, " (", sk.get_bone_count(), " huesos)")
		pj.queue_free()
		return {}
	# Tronco alto: el último hueso de columna que exista.
	var alto_col: String = "spine2" if int(idx["spine2"]) >= 0 else ("spine1" if int(idx["spine1"]) >= 0 else "spine")
	# Roles del juego que resuelven a cada clip.
	var roles_de: Dictionary = {}
	var roles: Array = Pj3D.SINONIMOS.keys()
	for r in (Pj3D.CLIPS_DE.get(id, {}) as Dictionary).keys():
		if not roles.has(r):
			roles.append(r)
	for r in roles:
		var c: String = pj.clip_de(String(r))
		if c != "":
			if not roles_de.has(c):
				roles_de[c] = []
			(roles_de[c] as Array).append(String(r))
	# Reposo: alto del esqueleto y giros relativos de referencia.
	var rest: Dictionary = {}
	for h in HUESOS:
		if int(idx[h]) >= 0:
			rest[h] = sk.get_bone_global_rest(int(idx[h]))
	var pies: Array = []
	for h in ["leftfoot", "lefttoebase", "rightfoot", "righttoebase"]:
		if int(idx[h]) >= 0:
			pies.append(h)
	var y_min: float = 1e9
	for h in pies:
		y_min = minf(y_min, (rest[h] as Transform3D).origin.y)
	var alto: float = maxf((rest["head"] as Transform3D).origin.y - y_min, 0.001)
	# 1) Muestreo de todos los clips.
	var ap: AnimationPlayer = pj._ap
	var muestras: Dictionary = {}
	var lista: PackedStringArray = ap.get_animation_list()
	for clip in lista:
		if String(clip) == "RESET":
			continue
		var an: Animation = ap.get_animation(clip)
		var n: int = maxi(int(ceil(an.length * FPS)), 1)
		var fr: Array = []
		ap.play(clip)
		for k in range(n + 1):
			var t: float = minf(float(k) / FPS, maxf(an.length - 0.001, 0.0))
			ap.seek(t, true)
			sk.force_update_all_bone_transforms()
			var g: Dictionary = {}
			var l: Dictionary = {}
			for h in HUESOS:
				var b: int = int(idx[h])
				if b >= 0:
					g[h] = sk.get_bone_global_pose(b)
					l[h] = sk.get_bone_pose_rotation(b)
			fr.append({"t": t, "g": g, "l": l})
		muestras[String(clip)] = fr
	# 2) Eje de flexión de cada bisagra: la media de todos los fotogramas claramente doblados de todos los clips.
	_refs = {}
	for bis in BISAGRAS:
		var suma := Vector3.ZERO
		if int(idx[bis[1]]) < 0 or int(idx[bis[2]]) < 0 or int(idx[bis[3]]) < 0:
			continue
		for clip in muestras:
			for m in (muestras[clip] as Array):
				var d: Array = _bisagra(m["g"], bis)
				if float(d[0]) > 30.0 and float(d[0]) < 120.0:
					suma += d[1] as Vector3
		if suma.length() > 0.001:
			_refs[String(bis[0])] = suma.normalized()
	# 3) Suelo: lo más bajo que llegan los pies en el clip de reposo.
	var suelo: float = y_min
	var clip_idle: String = pj.clip_de("idle")
	if clip_idle != "" and muestras.has(clip_idle):
		suelo = 1e9
		for m in (muestras[clip_idle] as Array):
			for h in pies:
				suelo = minf(suelo, ((m["g"] as Dictionary)[h] as Transform3D).origin.y)
	# 4) Avisos por clip.
	var clips: Array = []
	for clip in muestras:
		var rs: Array = roles_de.get(clip, [])
		var av: Array = _avisos(muestras[clip], rs, rest, alto, suelo, alto_col, pies)
		clips.append({"clip": clip, "roles": rs, "dur": snappedf(ap.get_animation(clip).length, 0.01), "avisos": av})
	clips.sort_custom(func(x: Dictionary, y: Dictionary) -> bool: return String(x["clip"]).naturalnocasecmp_to(String(y["clip"])) < 0)
	var n_av: int = 0
	for c in clips:
		n_av += (c["avisos"] as Array).size()
	print("%s: %d clips, %d avisos" % [id, clips.size(), n_av])
	pj.queue_free()
	await process_frame
	return {"id": id, "alto_esqueleto": alto, "clips": clips}


## [ángulo de flexión en grados (0 = recto), eje de flexión en el marco del hueso de arriba]
func _bisagra(g: Dictionary, bis: Array) -> Array:
	var a: Transform3D = g[bis[1]]
	var m: Vector3 = (g[bis[2]] as Transform3D).origin
	var e: Vector3 = (g[bis[3]] as Transform3D).origin
	var u: Vector3 = (m - a.origin).normalized()
	var f: Vector3 = (e - m).normalized()
	var eje: Vector3 = u.cross(f)
	if eje.length() < 0.0001:
		return [0.0, Vector3.ZERO]
	return [rad_to_deg(u.angle_to(f)), a.basis.orthonormalized().inverse() * eje.normalized()]


static func _ang(q: Quaternion) -> float:
	return rad_to_deg(2.0 * acos(clampf(absf(q.normalized().w), 0.0, 1.0)))


## Grados que el hueso `hijo` se ha girado respecto a `padre`, contando desde su postura de reposo.
static func _giro_rel(g: Dictionary, rest: Dictionary, padre: String, hijo: String) -> float:
	if not g.has(padre) or not g.has(hijo):
		return 0.0
	var ahora: Quaternion = ((g[padre] as Transform3D).basis.orthonormalized().inverse() * (g[hijo] as Transform3D).basis.orthonormalized()).get_rotation_quaternion()
	var antes: Quaternion = ((rest[padre] as Transform3D).basis.orthonormalized().inverse() * (rest[hijo] as Transform3D).basis.orthonormalized()).get_rotation_quaternion()
	return _ang(antes.inverse() * ahora)


## Guarda el peor valor de un aviso y su instante.
static func _peor(d: Dictionary, codigo: String, valor: float, t: float) -> void:
	if not d.has(codigo) or valor > float((d[codigo] as Array)[0]):
		d[codigo] = [valor, t]


func _avisos(fr: Array, roles: Array, rest: Dictionary, alto: float, suelo: float, alto_col: String, pies: Array) -> Array:
	var p: Dictionary = {}          # código -> [peor valor, t]
	var en_suelo: bool = true
	for r in roles:
		if SIN_SUELO.has(String(r)):
			en_suelo = false
	var pie_min_clip: float = 1e9
	var temblor: Dictionary = {"lefthand": 0, "righthand": 0, "head": 0}
	var rango: float = 0.0
	for k in range(fr.size()):
		var m: Dictionary = fr[k]
		var g: Dictionary = m["g"]
		var t: float = float(m["t"])
		# Codos y rodillas.
		for bis in BISAGRAS:
			var nombre: String = String(bis[0])
			if not g.has(bis[1]) or not g.has(bis[2]) or not g.has(bis[3]):
				continue
			var d: Array = _bisagra(g, bis)
			var ang: float = float(d[0])
			var es_rodilla: bool = nombre.begins_with("rodilla")
			if ang > (160.0 if es_rodilla else 150.0):
				_peor(p, "%s cerrado del todo|°" % nombre, ang, t)
			if _refs.has(nombre) and ang > (10.0 if es_rodilla else 15.0):
				var c: float = (d[1] as Vector3).dot(_refs[nombre] as Vector3)
				if c < -0.5:
					_peor(p, "%s doblado al revés|°" % nombre, ang, t)
				elif absf(c) <= 0.5 and ang > 25.0:
					_peor(p, "%s doblado de lado|°" % nombre, ang, t)
		# Muñecas, tobillos, cuello y columna (giro desde el reposo).
		for par in [["leftforearm", "lefthand", "muñeca izquierda", 90.0], ["rightforearm", "righthand", "muñeca derecha", 90.0],
				["leftleg", "leftfoot", "tobillo izquierdo", 60.0], ["rightleg", "rightfoot", "tobillo derecho", 60.0],
				[alto_col, "head", "cuello", 70.0], ["hips", alto_col, "columna", 60.0]]:
			var gr: float = _giro_rel(g, rest, String(par[0]), String(par[1]))
			if gr > float(par[3]):
				_peor(p, "%s girado|°" % String(par[2]), gr, t)
		# Marco del torso y de la pelvis.
		var cad: Vector3 = (g["hips"] as Transform3D).origin
		var cuello: Vector3 = (g["neck"] as Transform3D).origin if g.has("neck") else (g["head"] as Transform3D).origin
		if g.has("leftarm") and g.has("rightarm"):
			var arriba: Vector3 = (cuello - cad).normalized()
			var lr: Vector3 = (g["rightarm"] as Transform3D).origin - (g["leftarm"] as Transform3D).origin
			var frente: Vector3 = arriba.cross(lr).normalized()
			var medio: float = lr.length() * 0.5
			for lado in ["left", "right"]:
				var u: Vector3 = ((g[lado + "forearm"] as Transform3D).origin - (g[lado + "arm"] as Transform3D).origin).normalized()
				if u.dot(frente) < -0.8:
					_peor(p, "brazo %s muy por detrás de la espalda|°" % ("izquierdo" if lado == "left" else "derecho"), rad_to_deg(asin(clampf(-u.dot(frente), 0.0, 1.0))), t)
				# Mano y codo dentro del torso: distancia al eje cadera–cuello.
				for hz in [[lado + "hand", "mano", 0.5], [lado + "forearm", "codo", 0.4]]:
					var q: Vector3 = (g[hz[0]] as Transform3D).origin
					var eje: Vector3 = cuello - cad
					var s: float = (q - cad).dot(eje) / maxf(eje.length_squared(), 0.000001)
					if s > 0.1 and s < 0.9:
						var dist: float = (q - (cad + eje * s)).length() / maxf(medio, 0.0001)
						if dist < float(hz[2]):
							_peor(p, "%s %s dentro del torso|× medio ancho de hombros (menos = más dentro)" % [String(hz[1]), "izquierdo" if lado == "left" else "derecho"], 1.0 - dist, t)
		if g.has("leftupleg") and g.has("rightupleg") and g.has("spine"):
			var arriba_p: Vector3 = ((g["spine"] as Transform3D).origin - cad).normalized()
			var lr_p: Vector3 = ((g["rightupleg"] as Transform3D).origin - (g["leftupleg"] as Transform3D).origin).normalized()
			var frente_p: Vector3 = arriba_p.cross(lr_p).normalized()
			for lado in ["left", "right"]:
				var mu: Vector3 = ((g[lado + "leg"] as Transform3D).origin - (g[lado + "upleg"] as Transform3D).origin).normalized()
				var atras: float = rad_to_deg(atan2(-mu.dot(frente_p), -mu.dot(arriba_p)))
				if atras > 45.0 and atras < 170.0:
					_peor(p, "muslo %s muy hacia atrás|°" % ("izquierdo" if lado == "left" else "derecho"), atras, t)
				var cruza: float = mu.dot(lr_p) * (1.0 if lado == "left" else -1.0)
				if cruza > 0.42 and mu.dot(arriba_p) < 0.0:
					_peor(p, "pierna %s cruzada por delante de la otra|°" % ("izquierda" if lado == "left" else "derecha"), rad_to_deg(asin(clampf(cruza, 0.0, 1.0))), t)
		# Pies y suelo.
		var pie_min: float = 1e9
		for h in pies:
			pie_min = minf(pie_min, (g[h] as Transform3D).origin.y)
		pie_min_clip = minf(pie_min_clip, pie_min)
		if en_suelo and suelo - pie_min > 0.04 * alto:
			_peor(p, "pie bajo el suelo|alturas", (suelo - pie_min) / alto, t)
		# Tirones: giro local de un fotograma al siguiente.
		if k > 0:
			var l0: Dictionary = (fr[k - 1] as Dictionary)["l"]
			var l1: Dictionary = m["l"]
			for h in l1:
				var dg: float = _ang((l0[h] as Quaternion).inverse() * (l1[h] as Quaternion))
				var tope: float = 35.0 if ["hips", "spine", "spine1", "spine2", "neck", "head"].has(h) else 60.0
				if dg > tope:
					_peor(p, "tirón de %s en un fotograma|°" % String(h), dg, t)
			var g0: Dictionary = (fr[k - 1] as Dictionary)["g"]
			var salto: float = ((g["hips"] as Transform3D).origin - (g0["hips"] as Transform3D).origin).length() / alto
			if salto > 0.08:
				_peor(p, "salto de la cadera en un fotograma|alturas", salto, t)
			for h in l1:
				rango = maxf(rango, _ang((((fr[0] as Dictionary)["l"] as Dictionary)[h] as Quaternion).inverse() * (l1[h] as Quaternion)))
		# Temblor: la velocidad de manos y cabeza se da la vuelta de un fotograma al siguiente.
		if k > 1:
			for h in temblor:
				if not g.has(h):
					continue
				var a0: Vector3 = (((fr[k - 2] as Dictionary)["g"] as Dictionary)[h] as Transform3D).origin
				var a1: Vector3 = (((fr[k - 1] as Dictionary)["g"] as Dictionary)[h] as Transform3D).origin
				var a2: Vector3 = (g[h] as Transform3D).origin
				var v1: Vector3 = (a1 - a0) * FPS / alto
				var v2: Vector3 = (a2 - a1) * FPS / alto
				if v1.length() > 0.5 and v2.length() > 0.5 and v1.angle_to(v2) > deg_to_rad(120.0):
					temblor[h] = int(temblor[h]) + 1
	var dur: float = maxf(float((fr[fr.size() - 1] as Dictionary)["t"]), 0.1)
	for h in temblor:
		if float(temblor[h]) / dur > 3.0:
			_peor(p, "tiembla %s|vuelcos por segundo" % String(h), float(temblor[h]) / dur, 0.0)
	if en_suelo and pie_min_clip - suelo > 0.06 * alto:
		_peor(p, "flota (ningún pie toca el suelo en todo el clip)|alturas", (pie_min_clip - suelo) / alto, 0.0)
	if rango < 1.0 and fr.size() > 2:
		_peor(p, "sin movimiento (todo el clip es una pose)|° de recorrido", rango, 0.0)
	# Costura del bucle.
	var bucle: bool = false
	for r in roles:
		if EN_BUCLE.has(String(r)):
			bucle = true
	if bucle and fr.size() > 3:
		var ult: Dictionary = fr[fr.size() - 1]
		var pen: Dictionary = fr[fr.size() - 2]
		var pri: Dictionary = fr[0]
		var cost: float = 0.0
		var paso: float = 0.0
		for h in (pri["l"] as Dictionary):
			cost = maxf(cost, _ang(((ult["l"] as Dictionary)[h] as Quaternion).inverse() * ((pri["l"] as Dictionary)[h] as Quaternion)))
			paso = maxf(paso, _ang(((pen["l"] as Dictionary)[h] as Quaternion).inverse() * ((ult["l"] as Dictionary)[h] as Quaternion)))
		if cost > 3.0 * paso + 12.0:
			_peor(p, "el bucle salta al repetirse|°", cost, float(ult["t"]))
		var dy: float = absf(((ult["g"] as Dictionary)["hips"] as Transform3D).origin.y - ((pri["g"] as Dictionary)["hips"] as Transform3D).origin.y) / alto
		if dy > 0.04:
			_peor(p, "la cadera salta de altura al repetirse el bucle|alturas", dy, float(ult["t"]))
	var av: Array = []
	for codigo in p:
		var partes: PackedStringArray = String(codigo).split("|")
		av.append({"aviso": partes[0], "unidad": partes[1], "valor": snappedf(float((p[codigo] as Array)[0]), 0.01), "t": snappedf(float((p[codigo] as Array)[1]), 0.01)})
	av.sort_custom(func(x: Dictionary, y: Dictionary) -> bool: return String(x["aviso"]) < String(y["aviso"]))
	return av
