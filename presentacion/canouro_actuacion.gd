extends AnimationPlayer
## Las animaciones y los dientes comparten el esqueleto del jefe.
const CUERPO = preload("res://presentacion/canouro_v2.res")
const LIB = preload("res://presentacion/canouro_acciones.res")
var actual := -1
var usados := {}
var nombres := {}
var restante := 0.0
var previo := ""
var espera_herida:=0.
var vida := 0.0
var garra := 0
var mordiendo := false                  ## el último ataque de cerca es un mordisco (sin marcas ni arcos de garra)
var arbol: AnimationTree
## 26/12/2026 · PULIDO de la animación (presentacion/canouro_pulido.gd) y deformación del tiempo de dos gestos.
const Pulido = preload("res://presentacion/canouro_pulido.gd")
## clip → puntos (fracción del tiempo del gesto, fracción del clip). El impacto del zarpazo NO se mueve: (0,53 → 0,53).
const RITMOS := {
	3: [Vector2(0.0, 0.0), Vector2(0.17, 0.30), Vector2(0.43, 0.37), Vector2(0.53, 0.53), Vector2(0.72, 0.60), Vector2(1.0, 1.0)],
	4: [Vector2(0.0, 0.0), Vector2(0.17, 0.30), Vector2(0.43, 0.37), Vector2(0.53, 0.53), Vector2(0.72, 0.60), Vector2(1.0, 1.0)],
	15: [Vector2(0.0, 0.0), Vector2(0.07, 0.22), Vector2(0.45, 0.33), Vector2(1.0, 1.0)],
}
const SUAVIZADO_RITMO := 0.25           ## 0 = tramos rectos; 1 = cada tramo entra y sale suave
const TEMBLOR_ZARPAZO := 0.4            ## parte del temblor de cuerpo grande al clavar el zarpazo
const POLVO_ZARPAZO := 0.45             ## radio del polvo bajo la garra
var pulido := Pulido.new()
var tau := 0.0                          ## progreso lineal (0…1) del gesto que suena
var dur_gesto := 1.0
var _alimentado := false
var _padre_fx: Node3D
var _jefe: Combate3D


static func ritmo_fraccion(id: int, x: float) -> float:
	var puntos: Array = RITMOS[id]
	for i in range(1, puntos.size()):
		var b: Vector2 = puntos[i]
		if x <= b.x:
			var a: Vector2 = puntos[i - 1]
			var u := (x - a.x) / (b.x - a.x)
			return lerpf(a.y, b.y, lerpf(u, smoothstep(0.0, 1.0, u), SUAVIZADO_RITMO))
	return 1.0

func montar(c: Combate3D) -> void:
	var sk := c.pj._esqueleto()
	var mandibula := sk.add_bone("Jaw")
	sk.set_bone_parent(mandibula,sk.find_bone("Head"))
	sk.set_bone_rest(mandibula,CUERPO.get_meta("articulacion"))
	sk.reset_bone_pose(mandibula)
	for pieza in c._niebla.cuerpo:
		if pieza.material_overlay==null: continue
		var base: Material = pieza.get_active_material(0)
		pieza.mesh=CUERPO
		pieza.skin=CUERPO.get_meta("enlace")
		pieza.set_surface_override_material(0,base)
		var boca:=MeshInstance3D.new()
		boca.name="Denticion"
		boca.mesh=CUERPO.get_meta("denticion")
		boca.skin=CUERPO.get_meta("dental")
		var esmalte:=boca.mesh.surface_get_material(1).duplicate() as StandardMaterial3D
		if esmalte:
			esmalte.albedo_color=Color("dfd0ad")
			esmalte.emission_energy_multiplier*=.28
			boca.set_surface_override_material(1,esmalte)
		pieza.add_child(boca)
		boca.skeleton=boca.get_path_to(sk)
		break
	sk.add_child(self)
	root_node = NodePath("..")
	callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	add_animation_library("",LIB)
	for clip in LIB.get_animation_list():
		nombres[int(clip.substr(1,2))] = clip
	arbol = c.pj.arbol()
	arbol.active = false
	c.pj._ap.stop()
	if c._marcha!=null:
		c._marcha.active = false
	vida = c.health
	_jefe = c
	pulido.montar(sk, c.pj, LIB)

func tocar(id: int, dur := 0., fundido := 0.105, reinicio := false) -> void:
	if id==actual and not reinicio:
		return
	var clip: StringName = nombres[id]
	var largo := get_animation(clip).length
	var velocidad := largo/dur if dur>0.0 else 1.0
	if actual==id:
		stop(true)
	play(clip,fundido,velocidad)
	tau = 0.0
	dur_gesto = dur if dur > 0.0 else largo
	actual = id
	usados[id] = int(usados.get(id,0))+1

func gesto(id: int, dur: float) -> void:
	restante=dur
	tocar(id,dur,0.055,true)

## El siguiente ataque de cerca: zarpazo I, zarpazo D y mordisco, por turnos. `remate` (el final de la carga, con la mano herida) es siempre mordisco.
## Sin el mordisco (interruptores del pulido apagados) se alternan los dos zarpazos, como antes.
func atacar_cerca(dur: float, remate: bool) -> void:
	garra += 1
	var con_mordisco := Pulido.ACTIVO and Pulido.MORDISCO
	mordiendo = con_mordisco and (remate or garra % 3 == 0)
	if mordiendo:
		gesto(34, dur)
	else:
		gesto(3 if (garra % 3 == 1 if con_mordisco else garra % 2 == 1) else 4, dur)


static func cojea() -> bool:
	return Pulido.ACTIVO and Pulido.COJERA


func mover(dt: float) -> void:
	if arbol.active:
		arbol.active=false
	var antes := tau
	tau = minf(tau + dt / maxf(dur_gesto, 0.001), 1.0)
	if actual == 34 and is_playing():
		# El mordisco lleva su ritmo dentro: el clip va clavado al tiempo del gesto para que se cierre justo en el impacto.
		var total := current_animation_length
		advance(maxf(tau * total - current_animation_position, 0.0) * dur_gesto / total)
	elif Pulido.ACTIVO and Pulido.RITMO and RITMOS.has(actual) and is_playing():
		# Se va a la fracción que toca desde donde esté el clip: así el primer fotograma tras `play` (que no avanza) no retrasa el impacto.
		var largo := current_animation_length
		var falta := ritmo_fraccion(actual, tau) * largo - current_animation_position
		advance(maxf(falta, 0.0) * dur_gesto / largo)
	else:
		advance(dt)
	# Quien mueve sin pasar por `combatir` (la guarida, la derrota) deja el pulido en neutro.
	if not _alimentado:
		pulido.neutro()
	_alimentado = false
	pulido.avanzar(dt)
	if antes < 0.53 and tau >= 0.53 and (actual == 3 or actual == 4) and pulido.estado == "ZARPAZO":
		_zarpazo_al_suelo()


## Le dice al pulido qué está pasando (antes de mover).
func _alimentar(g, estado: String, destino: String) -> void:
	_alimentado = true
	var c: Combate3D = g.jefe
	var sub := _subestado(g, estado)
	var entra: bool = sub != pulido.estado
	var jug: Node3D = g._jug
	var punto: Vector3 = jug.global_position + Vector3.UP * 0.8
	if sub == "FIJA":
		punto = g._hasta + Vector3.UP * 0.3
	var k := tau
	if restante <= 0.0 and g.duracion > 0.0:
		k = clampf(1.0 - g.t / g.duracion, 0.0, 1.0)
	pulido.fijar(sub, {"clip": actual, "k": k, "resta": g.t, "t_estado": g.duracion - g.t, "destino": destino, "fase": g.fase,
		"punto": punto, "distancia": c.global_position.distance_to(jug.global_position)})
	if entra and Pulido.ACTIVO and Pulido.TEMBLOR and (sub == "GARRA" or sub == "DERRAPE"):      # el golpe de suelo y el choque con el muro
		_padre_fx = g._m
		Sensacion3D.temblor_cuerpo_grande(c)


func _subestado(g, estado: String) -> String:
	if restante > 0.0:                                   # un gesto suelto manda sobre el estado
		match actual:
			3, 4: return "ZARPAZO"
			34: return "MORDISCO"
			5: return "ABSORBER"
			6: return "DESLUMBRADO"
			8: return "HERIDA"
			18: return "BARRIDO"
	match estado:
		"INICIO":
			match actual:
				7: return "EXPUESTO"
				14: return "SALTO"
				2: return "AVANCE"
				_: return "GUARDIA"
		"RETIRADA", "FURIA": return "RUGIDO"
		"RESUELLO": return "EXPUESTO"
		"CEGADO": return "DESLUMBRADO" if actual == 6 else "EXPUESTO"
		"CAIDO": return "EXPUESTO"
		"ROTURA": return "BARRIDO"
		"DISTANCIA": return "PATRULLA"
		"ATURDIDO":
			if actual == 26 or actual == 27:
				return "PASOS"
			return "MOTA" if actual == 24 else "EXPUESTO"
	return estado


## La punta de la mano delantera. La mano va pegada a «FrontLowerLeg» (los huesos «FF» son de la IK y apenas la siguen): es el punto que en reposo
## está donde «FF», arrastrado por la pata.
static func punta_garra(sk: Skeleton3D, derecha: bool) -> Vector3:
	var lado := "R" if derecha else "L"
	var pata := sk.find_bone("FrontLowerLeg." + lado)
	var pie := sk.get_bone_global_rest(sk.find_bone("FF." + lado)).origin
	return sk.to_global(sk.get_bone_global_pose(pata) * sk.get_bone_global_rest(pata).affine_inverse() * pie)


## El zarpazo llega al suelo: temblor flojo y polvo bajo la punta de la garra que barre (3 = mano izquierda, 4 = derecha).
func _zarpazo_al_suelo() -> void:
	if not (Pulido.ACTIVO and Pulido.TEMBLOR) or not is_instance_valid(_jefe) or not is_instance_valid(_padre_fx):
		return
	var sk := get_parent() as Skeleton3D
	var p := punta_garra(sk, actual == 4)
	if Pulido.EMPUJE:
		p += _jefe.pj.global_basis.z.normalized() * 0.38
	p.y = _jefe.global_position.y
	VfxPuzle3D.polvo(_padre_fx, p, POLVO_ZARPAZO)
	Sensacion3D.temblor_cuerpo_grande(_jefe, Sensacion3D.TEMBLOR_CUERPO_GRANDE * TEMBLOR_ZARPAZO)

func combatir(g, estado: String, destino: String, dt: float) -> void:
	var c: Combate3D = g.jefe
	var nuevo := estado!=previo
	previo=estado
	restante=maxf(0.,restante-dt)
	var tiempo: float=g.t
	var dur: float=g.duracion
	espera_herida=maxf(0.,espera_herida-dt)
	if c.health<vida and espera_herida<=0. and restante<=0. and (estado!="CAIDO" or dur-tiempo>=1.17) and estado in ["INICIO","CAIDO","CEGADO"] and c._cv2.expuesto():
		gesto(8,0.40)
		espera_herida=.95
	vida=c.health
	if nuevo and estado not in ["INICIO","FRENA"]:
		restante=0.
	_padre_fx = g._m
	if restante>0. and estado in ["INICIO","FRENA","CAIDO","CEGADO","BARRIDO","ROTURA"]:
		_alimentar(g, estado, destino)
		mover(dt)
		return
	match estado:
		"INICIO":
			if c._cv2.expuesto():
				tocar(7)
			elif g._impulso>0.:
				tocar(14,0.46)
			else:
				tocar(2 if c.moviendo>0 else 1)
		"RETIRADA","FURIA": tocar(12,dur)
		"RESUELLO": tocar(7)
		"SALTO": tocar(16 if destino=="CAIDO" else (14 if destino=="GARRA" else 9),dur,0.065)
		"PATRULLA": tocar(10)
		"AMAGO": tocar(11,dur)
		"RUGIDO": tocar(12,dur)
		"FIJA": tocar(13,dur)
		"CEGADO": tocar(6 if dur-tiempo<0.6 else 7)
		"GARRA": tocar(15,dur,0.035)
		"CAIDO": tocar(17 if dur-tiempo<1.17 else 7)
		"BARRIDO","ROTURA": tocar(21)
		"DISTANCIA": tocar(35 if cojea() else 10)
		"APUNTA": tocar(23 if g._segunda else (36 if cojea() else 19),dur)
		"FIJA_CARGA": tocar(20,dur)
		"CORRE": tocar(21,0.50,0.045)
		"FRENA": tocar(7 if g._garra_final else 22,dur)
		"DERRAPE": tocar(25,dur,0.035)
		"ATURDIDO":
			if g._quemado_por_muro:
				if tiempo>1.76667: tocar(26,0.,0.035)
				else: tocar(27,1.76667,0.045)
			else:
				tocar(24 if dur-tiempo<0.69 else 7)
		"TAMBALEO": tocar(28,dur)
	_alimentar(g, estado, destino)
	mover(dt)
