extends Node
## DISEÑO DEL COMBATE DEL CANOURO JEFE, primer prototipo (13/12/2026, diseño de Pablo pegado en el chat). Solo en la sala `PtCanouroJefe`.
## Va junto al guion de la sala (`pt_canouro_jefe.gd`, nodo hermano «CanouroJefe»): aquel crea al jefe, la luz y los clips; este pone las FASES.
##   FASE 1 (100-70 %) «Aprende a iluminar»: rodea y embiste desde lo oscuro. Rodeando EVITA las antorchas encendidas; embistiendo se compromete
##           y, si cruza la luz, pierde el velo. Los motes sirven de trampa de luz.
##   FASE 2 (70-35 %) «Defiende la luz»: SOFOCA antorchas con la niebla (avisa antes), hace FINTAS (embestidas falsas), aparecen OJOS FALSOS en la
##           oscuridad y embiste antes si estás en la luz.
##   FASE 3 (35-0 %) «La última llama»: AÚLLA y apaga todas las antorchas (unos segundos sin rescoldos), ENCADENA ataques y queda EXHAUSTO tras cada cadena.
##   MECÁNICA ESTRELLA, en todas las fases: con velo deja un RASTRO de niebla. Si el fuego toca el rastro, ARDE y la combustión lo recorre hacia él
##           mientras los tramos sigan unidos; cada tramo ardiendo da luz unos segundos (le quita el velo) y, si llega hasta él, además le hace daño.
## Todo lo ajustable está en las constantes. Lo leen las pruebas: `fase`, `rastro`, `ojos_falsos`, `cuenta`.

const Guion: GDScript = preload("res://escenas/pt_canouro_jefe.gd")

const UMBRAL_FASE_2: float = 0.70
const UMBRAL_FASE_3: float = 0.35
const NOMBRES_FASE: Array[String] = ["", "Aprende a iluminar", "Defiende la luz", "La última llama"]
# --- fase 1: evita las antorchas ---
const MARGEN_EVITA: float = 1.2             ## u más allá de la luz de la antorcha a las que da la vuelta mientras rodea
const T_EVITA: float = 1.5                  ## s entre dos medias vueltas por las antorchas
# --- rastro de niebla ---
const PASO_RASTRO: float = 1.2              ## u que anda entre dos tramos
const T_RASTRO: float = 8.0                 ## s que dura un tramo sin arder
const CONEXION: float = 2.0                 ## u: dos tramos seguidos más separados ya no se pasan el fuego
const T_PROPAGA: float = 0.12               ## s que tarda el fuego en saltar al tramo siguiente (~10 u/s)
const T_LLAMA: float = 2.5                  ## s que arde (y alumbra) cada tramo
const RADIO_LLAMA: float = 1.6              ## u de luz de un tramo ardiendo
const ALCANCE_FINAL: float = 2.4            ## u del último tramo al animal para que la combustión lo alcance
const POTENCIA_COMBUSTION: float = 1.0      ## potencia del golpe de fuego que recibe si lo alcanza
const COLOR_RASTRO: Color = Color(0.30, 0.14, 0.44, 0.55)
const COLOR_LLAMA: Color = Color(1.0, 0.45, 0.12, 0.9)
const TAM_RASTRO: float = 1.9
# --- fase 2 ---
const T_SOFOCA_CADA: float = 7.0            ## s entre dos antorchas sofocadas
const T_AVISO_SOFOCA: float = 1.8           ## s de aviso (humo y texto sobre la antorcha) antes de apagarla
const PROB_FINTA: float = 0.4               ## probabilidad de que una embestida sea falsa
const D_FINTA: float = 3.3                  ## u de la jugadora a los que la finta se da la vuelta
const T_TRAS_FINTA: float = 0.7             ## s hasta la embestida de verdad tras una finta
const T_OJOS_CADA: float = 5.0              ## s entre apariciones de ojos falsos
const N_OJOS_FALSOS: int = 2                ## pares por aparición
const T_OJOS: float = 2.5                   ## s que duran
const R_OJOS: Vector2 = Vector2(4.0, 6.0)   ## u de la jugadora a los que aparecen
const ALTO_OJOS: float = 0.8
const PRISA_EN_LUZ: float = 2.0             ## × a lo que corre el reloj de la embestida si la jugadora está en la luz
# --- fase 3 ---
const T_AULLIDO: float = 1.6                ## s parado aullando al entrar en la fase
const CLIP_AULLIDO: String = "Idle_2"       ## el modelo NO trae aullido: de momento este (pendiente de un clip propio)
const T_NEGRO: float = 6.0                  ## s sin rescoldos tras el aullido: solo sus ojos y la luz de la jugadora
const CADENA: int = 2
const T_ENTRE_CADENA: float = 0.45          ## s entre dos ataques de la cadena
const T_EXHAUSTO: float = 2.0
const T_DERRAPE: float = 1.2
const PRISA_FASE_3: float = 1.6             ## × el reloj de la embestida

var fase: int = 1
var rastro: Array = []                      ## [{p, t, fuego (s que le quedan ardiendo, <0 = no arde), prop, nodo, luz}] del más viejo al más nuevo
var ojos_falsos: Array = []                 ## [{nodo, t}]
var cuenta: Dictionary = {}                 ## lo ocurrido: evita, sofoca, finta, ojos, aullido, cadena, exhausto, prendido, alcanzado
var sofoca_con_niebla: bool = false         ## 13/12: false = las antorchas las apaga escarbando (el «ladrón de luz» de `pt_canouro_jefe_glifos.gd`); true = además las sofoca a distancia con la niebla
var forzar_finta: bool = false              ## solo pruebas: toda embestida es finta (sin esto depende del azar)
var _g: Node = null
var _gl: Node = null                        ## «GlifosJefe»: mientras manda él (huye, roba la luz, se refugia), aquí no se decide nada
var _m: Node3D = null
var _t_evita: float = 0.0
var _t_sofoca: float = T_SOFOCA_CADA * 0.5
var _sofocando: Dictionary = {}             ## {brasero, t, humo}
var _t_ojos: float = 2.0
var _finta: bool = false
var _fase_cv2: int = -1
var _en_cadena: int = 0
var _corria: bool = false
var _t_cadena: float = 0.0
var _ultimo_tramo := Vector3.INF
var _t_fuego: float = 0.0
var _mat_rastro: StandardMaterial3D = null
var _mat_llama: StandardMaterial3D = null
var _jug_reintento: Jugador3D = null        ## la jugadora a cuya señal `reaparecio` estamos enganchados


## 22/12/2026: ella murió y reaparece. El jefe recupera la vida (`olvidar_pelea`) pero la fase solo subía: el segundo intento empezaba en fase 3. Vuelve a fase 1 con su estado limpio.
## No se le vuelve a dormir: seguiría el rótulo doble y despertaría al instante si ella reaparece cerca (`despierto` se queda como está).
func _al_reaparecer() -> void:
	fase = 1
	_fase_cv2 = -1
	_en_cadena = 0
	_t_cadena = 0.0
	_finta = false
	_corria = false
	_ultimo_tramo = Vector3.INF
	_t_evita = 0.0
	_t_sofoca = T_SOFOCA_CADA * 0.5
	_t_ojos = 2.0
	_t_fuego = 0.0
	for tr in rastro:
		if is_instance_valid(tr["nodo"]):
			(tr["nodo"] as Node).queue_free()
	rastro.clear()
	for o in ojos_falsos:
		if is_instance_valid(o["nodo"]):
			(o["nodo"] as Node).queue_free()
	ojos_falsos.clear()
	if not _sofocando.is_empty() and is_instance_valid(_sofocando["humo"]):
		(_sofocando["humo"] as Node).queue_free()
	_sofocando = {}
	if _g != null:
		_g.set("t_sin_rescoldos", 0.0)
		_g.set("texto_extra", "")
	if _gl != null:
		_gl.call("reiniciar")                     # el refugio, el ladrón de luz y el velo
	PlayLog.event("canouro_jefe", {"que": "reintento", "fase": fase})


func _ready() -> void:
	_m = get_parent() as Node3D
	_g = _m.get_node_or_null("CanouroJefe")
	_gl = _m.get_node_or_null("GlifosJefe")
	_mat_rastro = _material(COLOR_RASTRO)
	_mat_llama = _material(COLOR_LLAMA)


func _material(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = c
	m.albedo_texture = VfxKit3D.mancha()
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m


func _sumar(que: String) -> void:
	cuenta[que] = int(cuenta.get(que, 0)) + 1
	if Engine.has_meta("can_lab"): Engine.get_meta("can_lab").native_event(que)
	PlayLog.event("canouro_jefe", {"que": que, "fase": fase})


func _physics_process(delta: float) -> void:
	if _g == null:
		return
	_rastro_tick(delta)
	_ojos_tick(delta)
	var jefe: Combate3D = _g.get("jefe") as Combate3D
	if jefe == null or not is_instance_valid(jefe) or jefe.muerto or not bool(_g.get("despierto")):
		_g.set("texto_extra", "")
		return
	var cv2: CanouroV2 = jefe._cv2
	var jug: Jugador3D = jefe.jugador
	if cv2 == null or jug == null:
		return
	if _jug_reintento != jug:
		_jug_reintento = jug
		if not jug.reaparecio.is_connected(_al_reaparecer):
			jug.reaparecio.connect(_al_reaparecer)
	var fr: float = jefe.health / Guion.VIDA
	var nueva: int = 1 if fr > UMBRAL_FASE_2 else (2 if fr > UMBRAL_FASE_3 else 3)
	if nueva > fase:
		fase = nueva
		jefe.texto("Fase %d: %s" % [fase, NOMBRES_FASE[fase]], Color(0.8, 0.7, 1.0), 0.6)
		_sumar("fase_%d" % fase)
		if fase == 3:
			_aullar(jefe, cv2)
	_g.set("texto_extra", "Fase %d · %s" % [fase, NOMBRES_FASE[fase]])
	var paso_fase: bool = int(cv2.fase) != _fase_cv2
	var fase_antes: int = _fase_cv2
	_fase_cv2 = int(cv2.fase)
	if not Engine.has_meta("can_lab") or Engine.get_meta("can_lab").action != "circulo":
		_dejar_rastro(jefe, cv2)
	if _gl != null and String(_gl.get("modo")) != "":
		_corria = false
		_finta = false
		_en_cadena = 0
		_t_cadena = 0.0
		return
	_evitar_antorchas(delta, jefe, cv2)
	if fase >= 2:
		if sofoca_con_niebla or not _sofocando.is_empty():
			_sofocar(delta, jefe)
		_fintas(jefe, cv2, jug, paso_fase)
		_t_ojos -= delta
		if _t_ojos <= 0.0 and not cv2.expuesto():
			_t_ojos = T_OJOS_CADA
			_poner_ojos(jug)
		if cv2.fase == CanouroV2.Fase.ORBITA and bool(_g.call("hay_luz_en", jug.position)):
			cv2._t_espera -= delta * (PRISA_EN_LUZ - 1.0)       # te quiere fuera de la luz: embiste antes
	var fallo := _corria and cv2.fase == CanouroV2.Fase.ORBITA
	if fallo and _gl != null:
		_gl.call("_sumar", "esquivada")
	_corria = cv2.fase == CanouroV2.Fase.EMBESTIDA and cv2.corriendo_recto
	if fase >= 3:
		_cadenas(delta, jefe, cv2, paso_fase, fase_antes, fallo)
	elif fallo and not cv2.expuesto():
		Sensacion3D.polvo(_m, jefe.position, 0.6)
		jefe.stun_timer = maxf(jefe.stun_timer, T_DERRAPE)
		_sumar("derrape")


# ---------------------------------------------------------------------------------------------------------------- fase 1
func _braseros(encendidos: bool) -> Array:
	var res: Array = []
	for r in (_m.get("_reactivos") as Array):
		if is_instance_valid(r) and r.tipo == "brasero" and bool(r.is_lit) == encendidos:
			res.append(r)
	return res


## Rodeando (no embistiendo) y con velo: si se acerca a la luz de una antorcha, da media vuelta.
func _evitar_antorchas(delta: float, jefe: Combate3D, cv2: CanouroV2) -> void:
	_t_evita -= delta
	if _t_evita > 0.0 or cv2.fase != CanouroV2.Fase.ORBITA or cv2.expuesto():
		return
	for b in _braseros(true):
		if Guion._plano(jefe.position, (b as Node3D).global_position) <= Guion.RADIO_ANTORCHA + MARGEN_EVITA:
			cv2._sentido = -cv2._sentido
			cv2._t_sentido = CanouroV2.T_SENTIDO_MAX
			_t_evita = T_EVITA
			_sumar("evita")
			return


# ---------------------------------------------------------------------------------------------------------------- rastro
func _dejar_rastro(jefe: Combate3D, cv2: CanouroV2) -> void:
	if cv2.expuesto():
		_ultimo_tramo = Vector3.INF           # sin velo no deja niebla: el rastro se corta
		return
	if _ultimo_tramo != Vector3.INF and Guion._plano(jefe.position, _ultimo_tramo) < PASO_RASTRO:
		return
	_ultimo_tramo = jefe.position
	poner_tramo(jefe.position)


## Añade un tramo de rastro en `p` (también lo usan las pruebas).
func poner_tramo(p: Vector3) -> void:
	var mi := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2.ONE * TAM_RASTRO
	mi.mesh = q
	mi.material_override = _mat_rastro
	mi.rotation.x = -PI * 0.5
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_m.add_child(mi)
	mi.global_position = Vector3(p.x, p.y + 0.07, p.z)
	rastro.append({"p": p, "t": T_RASTRO, "fuego": -1.0, "prop": 0.0, "nodo": mi, "luz": null})


## Prende el tramo `i` (el fuego lo tocó, o se lo pasó el vecino). Devuelve false si ya ardía.
func prender(i: int) -> bool:
	if i < 0 or i >= rastro.size() or float(rastro[i]["fuego"]) >= 0.0:
		return false
	var tr: Dictionary = rastro[i]
	tr["fuego"] = T_LLAMA
	tr["prop"] = T_PROPAGA
	tr["t"] = T_LLAMA
	(tr["nodo"] as MeshInstance3D).material_override = _mat_llama
	var luz := OmniLight3D.new()
	luz.light_color = Color(1.0, 0.55, 0.2)
	luz.light_energy = 1.6
	luz.omni_range = RADIO_LLAMA * 1.6
	luz.shadow_enabled = false
	luz.position = Vector3(0.0, 0.0, 0.5)
	(tr["nodo"] as Node3D).add_child(luz)
	(_g.get("motes") as Array).append({"p": tr["p"], "t": T_LLAMA, "r": RADIO_LLAMA})      # cuenta como luz para el velo
	_sumar("prendido")
	return true


func _rastro_tick(delta: float) -> void:
	# ¿Qué casillas tienen fuego? (zonas de fuego de la jugadora, objetos ardiendo y suelo quemado; no los braseros). Diez veces por segundo.
	_t_fuego -= delta
	if _t_fuego <= 0.0 and not rastro.is_empty():
		_t_fuego = 0.1
		var lanz: Lanzador3D = get_tree().get_first_node_in_group("spellcaster") as Lanzador3D
		var fuego: Dictionary = Combate3D.celdas_de_fuego(get_tree(), lanz)
		var de_brasero: Dictionary = {}
		for b in _braseros(true):
			de_brasero[b.celda] = true
		for i in rastro.size():
			var c: Vector2i = Terreno3D.celda_de(rastro[i]["p"])
			if fuego.has(c) and not de_brasero.has(c):
				prender(i)
	var jefe: Combate3D = _g.get("jefe") as Combate3D
	for i in rastro.size():
		var tr: Dictionary = rastro[i]
		tr["t"] = float(tr["t"]) - delta
		if float(tr["fuego"]) < 0.0:
			continue
		tr["fuego"] = float(tr["fuego"]) - delta
		if float(tr["prop"]) > 0.0:
			tr["prop"] = float(tr["prop"]) - delta
			if float(tr["prop"]) <= 0.0:
				for k in [i - 1, i + 1]:
					if k >= 0 and k < rastro.size() and Guion._plano(tr["p"], rastro[k]["p"]) <= CONEXION:
						prender(k)
				# El tramo más nuevo: si el animal sigue cerca de él (unido), la combustión lo alcanza.
				if i == rastro.size() - 1 and jefe != null and is_instance_valid(jefe) and not jefe.muerto \
						and Guion._plano(tr["p"], jefe.position) <= ALCANCE_FINAL:
					_alcanzar(jefe)
	for i in range(rastro.size() - 1, -1, -1):
		if float(rastro[i]["t"]) <= 0.0:
			if is_instance_valid(rastro[i]["nodo"]):
				(rastro[i]["nodo"] as Node).queue_free()
			rastro.remove_at(i)


func _alcanzar(jefe: Combate3D) -> void:
	_sumar("alcanzado")
	(_g.get("motes") as Array).append({"p": jefe.position, "t": T_LLAMA, "r": RADIO_LLAMA})    # la luz de la combustión, encima de él
	if jefe._cv2 != null and not jefe._cv2.expuesto():
		jefe._cv2.disipar()                   # el golpe lo encuentra ya sin velo
	var h: Hechizo = Hechizo.construir(load("res://nucleo/fire_rune.tres") as RuneData, {"flecha": 1}, POTENCIA_COMBUSTION)
	jefe.golpe(h, Vector3.ZERO)
	jefe.texto("¡La niebla arde!", Color(1.0, 0.6, 0.2), 0.4)
	_ultimo_tramo = Vector3.INF


# ---------------------------------------------------------------------------------------------------------------- fase 2
func _sofocar(delta: float, jefe: Combate3D) -> void:
	if not _sofocando.is_empty():
		_sofocando["t"] = float(_sofocando["t"]) - delta
		var b: Variant = _sofocando["brasero"]
		if float(_sofocando["t"]) <= 0.0 or not is_instance_valid(b) or not bool(b.is_lit):
			if is_instance_valid(b) and bool(b.is_lit) and float(_sofocando["t"]) <= 0.0:
				b.apagar_llama()
				_sumar("sofoca")
			if is_instance_valid(_sofocando["humo"]):
				(_sofocando["humo"] as Node).queue_free()
			_sofocando = {}
		return
	_t_sofoca -= delta
	if _t_sofoca > 0.0:
		return
	var mejor: Reactivo3D = null
	for b in _braseros(true):
		if mejor == null or Guion._plano(jefe.position, (b as Node3D).global_position) < Guion._plano(jefe.position, mejor.global_position):
			mejor = b
	if mejor == null:
		return
	_t_sofoca = T_SOFOCA_CADA
	var humo := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2.ONE * 2.6
	humo.mesh = q
	humo.material_override = _mat_rastro
	humo.rotation.x = -PI * 0.5
	_m.add_child(humo)
	humo.global_position = mejor.global_position + Vector3(0.0, 1.5, 0.0)
	_sofocando = {"brasero": mejor, "t": T_AVISO_SOFOCA, "humo": humo}
	Combate3D.flotante(_m, mejor.global_position + Vector3(0.0, 2.0, 0.0), "La niebla la ahoga…", Color(0.75, 0.6, 1.0))
	_sumar("aviso_sofoca")


func _fintas(_jefe: Combate3D, cv2: CanouroV2, jug: Jugador3D, paso_fase: bool) -> void:
	if paso_fase and cv2.fase == CanouroV2.Fase.EMBESTIDA:
		_finta = fase == 2 and (forzar_finta or randf() < PROB_FINTA)
		_sumar("embestida")
	if _finta and cv2.fase == CanouroV2.Fase.EMBESTIDA and Guion._plano(_jefe.position, jug.position) <= D_FINTA:
		_finta = false
		_corria = false
		cv2._volver_a_orbitar()
		cv2._sentido = -cv2._sentido
		cv2._t_espera = T_TRAS_FINTA
		_fase_cv2 = int(cv2.fase)
		_sumar("finta")


func _poner_ojos(jug: Jugador3D) -> void:
	for n in N_OJOS_FALSOS:
		var a: float = randf() * TAU
		var p: Vector3 = jug.position + Vector3(cos(a), 0.0, sin(a)) * randf_range(R_OJOS.x, R_OJOS.y)
		if bool(_g.call("hay_luz_en", p)):
			continue                          # en la luz no engañan a nadie
		var par := Node3D.new()
		_m.add_child(par)
		par.global_position = p + Vector3(0.0, ALTO_OJOS, 0.0)
		par.look_at(Vector3(jug.position.x, par.global_position.y, jug.position.z))
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.albedo_color = NieblaCanouro3D.OJO_COLOR
		for x in [-0.085, 0.085]:
			var mi := MeshInstance3D.new()
			var s := SphereMesh.new()
			s.radius = 0.028
			s.height = 0.056
			mi.mesh = s
			mi.material_override = mat
			mi.position = Vector3(x, 0.0, 0.0)
			par.add_child(mi)
		ojos_falsos.append({"nodo": par, "t": T_OJOS})
	_sumar("ojos")


func _ojos_tick(delta: float) -> void:
	for i in range(ojos_falsos.size() - 1, -1, -1):
		ojos_falsos[i]["t"] = float(ojos_falsos[i]["t"]) - delta
		var n: Node3D = ojos_falsos[i]["nodo"]
		if float(ojos_falsos[i]["t"]) <= 0.0 or not is_instance_valid(n) or bool(_g.call("hay_luz_en", n.global_position)):
			if is_instance_valid(n):
				n.queue_free()
			ojos_falsos.remove_at(i)


# ---------------------------------------------------------------------------------------------------------------- fase 3
func _aullar(jefe: Combate3D, cv2: CanouroV2) -> void:
	for b in _braseros(true):
		b.apagar_llama()
	_g.set("t_sin_rescoldos", T_NEGRO)
	jefe.stun_timer = maxf(jefe.stun_timer, T_AULLIDO)
	if bool(_g.call("_clip", CLIP_AULLIDO, T_AULLIDO)):
		_g.call("_como_idle")
	if cv2.expuesto():
		cv2._t_niebla = 0.0                   # el velo le vuelve ya
	Combate3D.flotante(_m, jefe.position + Vector3(0.0, jefe.altura + 0.9, 0.0), "¡AUUUUUH!", Color(0.85, 0.75, 1.0), 1.6)
	_sumar("aullido")


## Una esquiva también cuenta. La luz corta el regreso incluso durante la pausa.
func _cadenas(delta: float, jefe: Combate3D, cv2: CanouroV2, paso_fase: bool, fase_antes: int, fallo: bool) -> void:
	if cv2.expuesto() or jefe.stun_timer > 0.0:
		_en_cadena = 0
		_t_cadena = 0.0
		return
	if cv2.fase == CanouroV2.Fase.ORBITA:
		cv2._t_espera -= delta * (PRISA_FASE_3 - 1.0)
	if fallo or (paso_fase and fase_antes == int(CanouroV2.Fase.MORDER)):
		_en_cadena += 1
		if _en_cadena >= CADENA:
			_en_cadena = 0
			_t_cadena = 0.0
			jefe.stun_timer = maxf(jefe.stun_timer, T_EXHAUSTO)
			if bool(_g.call("_clip", Guion.CLIP_ATURDIDO, T_EXHAUSTO)):
				_g.call("_como_idle")
			cv2._volver_a_orbitar()
			_fase_cv2 = int(cv2.fase)
			jefe.texto("Exhausto", Color(0.7, 0.9, 1.0), 0.4)
			_sumar("exhausto")
		else:
			_t_cadena = T_ENTRE_CADENA
			if fallo:
				_sumar("regreso_tras_esquiva")
			_sumar("cadena")
	if _t_cadena > 0.0:
		_t_cadena -= delta
		if _t_cadena <= 0.0 and jefe.stun_timer <= 0.0 and cv2.fase != CanouroV2.Fase.MORDER and cv2.fase != CanouroV2.Fase.EMBESTIDA:
			cv2._empezar_embestida()
			_fase_cv2 = int(cv2.fase)
