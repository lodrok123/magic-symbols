class_name Cuerda3D
extends Area3D

## CUERDA (Fase 14.6 · laboratorio de fuego, F3 «quema la cuerda», 16/10, Juego; es la pieza 12.5 de FASE14_PRESENTACION.md). Una cuerda
## SOSTIENE algo: una compuerta levantada o un puente plegado. El fuego la quema: arde `T_ARDE` s (1 s) y se rompe. Al romperse emite
## `rota` y lo que sostenía CAE:
##   · una Compuerta3D (`cerrar`): la compuerta que estaba levantada (abierta, dejando pasar el agua) cae y cierra el paso;
##   · un PuenteReactivo3D (`tender`): el puente plegado se tiende y se puede cruzar.
## Cualquier otro nodo con `tender()` o `cerrar()` vale igual (se prefiere `tender`). Sin `sostiene`, solo emite la señal.
##
## Se comporta como lo que arde del juego: está en el grupo `flammable3d` (`can_burn`, `ignite`, `is_lit`), así que un seto o un barril
## que arde a su lado la quema por contagio, y el agua la apaga si todavía no se ha roto (el agua no arregla una cuerda rota). Habla el
## contrato de los hechizos (`on_spell_hit`, `spell_reacts`, `carried_element`, `nivel_altura`, `punto_activacion`) y vive en la capa de
## reactivos como Barril3D. No bloquea la casilla (es un poste con una cuerda; se anda por al lado y a través).
## Lo dibuja ella misma (un poste, la cuerda y la anilla de la que cuelga): entera marrón, ardiendo naranja, rota caída en el suelo.
## Los tres estados que el Pipeline sustituirá por su modelo: `estado` (ENTERA | ARDIENDO | ROTA) y los hijos «poste», «cuerda», «cabo».

signal rota
signal ardiendo_cambio(si: bool)

enum EstadoCuerda { ENTERA, ARDIENDO, ROTA }

const T_ARDE: float = 1.0
const ALTO: float = 1.9
const RADIO: float = 0.07
const COLOR_ENTERA: Color = Color(0.62, 0.45, 0.25)
const COLOR_ARDE: Color = Color(1.0, 0.5, 0.15)
const COLOR_CENIZA: Color = Color(0.2, 0.17, 0.15)
const COLOR_ESCARCHA: Color = Color(0.72, 0.9, 1.0)
## Dónde está la anilla en el modelo `cuerda_poste` (medido en su malla: el brazo sube hasta y≈1,87 y la anilla queda en x≈0,45). De ahí
## cuelga `cuerda_tensa` (1,3) y, de su nudo, `cuerda_cabo` (0,35): el conjunto llega justo al suelo. Es una estimación: hay que verlo en pantalla.
const ANILLA_MODELO: Vector3 = Vector3(0.45, 1.65, -0.28)

var celda: Vector2i = Vector2i.ZERO
var estado: EstadoCuerda = EstadoCuerda.ENTERA
var is_lit: bool = false                 ## arde (lo leen el barril, el contador y el viento)
var rota_ya: bool = false                ## ya se rompió (la condición `cuerda.rota` de Puzle3D)
@export var mojable := false
var humedad_s := 0.0
var sostiene: Node = null                ## lo que cae al romperse
var _t: float = 0.0
var _escarcha_s: float = 0.0             ## R2: s que le quedan rígida por el hielo; > 0 = no se rompe aunque arda
var _cuerda: Node3D = null
var _cabo: Node3D = null
var _caida: Node3D = null                ## el cabo caído en el suelo (modelo `cuerda_caida`); solo con modelos
var _modelo: bool = false                ## true si poste/cuerda/cabo son los modelos del Pipeline (PiezaFuego3D), no primitivas
var _capa: StandardMaterial3D = null     ## capa translúcida (material_overlay) con la que se tiñe el modelo al arder; no toca su textura
var _mat: StandardMaterial3D = null
var _luz: OmniLight3D = null
var _combustion: Node3D
var _tope_anclaje: float = -1.0         ## > 0: montada como anclaje de un levadizo (como_anclaje); alto del extremo de arriba


func preparar(p_celda: Vector2i, p_sostiene: Node = null) -> void:
	celda = p_celda
	sostiene = p_sostiene
	position = Terreno3D.centro_de(celda, Terreno3D.y_pies(celda))


func _ready() -> void:
	add_to_group(Reactivo3D.GRUPO_ARDE)
	monitoring = false
	monitorable = true
	collision_mask = 0
	collision_layer = Lanzador3D.CAPA_REACTIVO
	var forma := CollisionShape3D.new()
	var caja := BoxShape3D.new()
	caja.size = Vector3(0.7, ALTO, 0.7)
	forma.shape = caja
	forma.position = Vector3(0.0, ALTO * 0.5, 0.0)
	add_child(forma)
	_mat = StandardMaterial3D.new()
	_mat.albedo_color = COLOR_ENTERA
	# Con los modelos del Pipeline (ARTE §14) se usan los tres; si falta alguno, las primitivas de siempre (el comportamiento no cambia).
	if _montar_modelos():
		_montar_combustion()
		set_process(false)
		return
	var poste := MeshInstance3D.new()
	poste.name = "poste"
	var pm := CylinderMesh.new()
	pm.top_radius = 0.1
	pm.bottom_radius = 0.14
	pm.height = ALTO
	poste.mesh = pm
	poste.position = Vector3(0.0, ALTO * 0.5, 0.0)
	var mp := StandardMaterial3D.new()
	mp.albedo_color = Color(0.4, 0.3, 0.2)
	poste.material_override = mp
	add_child(poste)
	_cuerda = MeshInstance3D.new()
	_cuerda.name = "cuerda"
	var cm := CylinderMesh.new()
	cm.top_radius = RADIO
	cm.bottom_radius = RADIO
	cm.height = ALTO * 0.7
	_cuerda.mesh = cm
	_cuerda.position = Vector3(0.28, ALTO * 0.62, 0.0)
	_cuerda.material_override = _mat
	add_child(_cuerda)
	_cabo = MeshInstance3D.new()
	_cabo.name = "cabo"
	var bm := SphereMesh.new()
	bm.radius = 0.16
	bm.height = 0.32
	_cabo.mesh = bm
	_cabo.position = Vector3(0.28, ALTO * 0.22, 0.0)
	_cabo.material_override = _mat
	add_child(_cabo)
	_montar_combustion()
	set_process(false)

func _montar_combustion() -> void:
	var fibras := Node3D.new()
	fibras.name = "fibras"
	add_child(fibras)
	_cuerda.reparent(fibras,true)
	_cabo.reparent(fibras,true)
	_combustion = preload("res://presentacion/combustion_objeto_3d.gd").new()
	add_child(_combustion)
	_combustion.escala_llamas = 0.45
	_combustion.cantidad_focos = 4
	_combustion.copiar_materiales = true
	_combustion.solo_fibra = true
	_combustion.montar(fibras,false)


## Monta poste, cuerda tensa y cabo con `PiezaFuego3D`. Devuelve false (sin añadir nada) si falta cualquiera de los cuatro modelos.
func _montar_modelos() -> bool:
	for id in ["cuerda_poste", "cuerda_tensa", "cuerda_cabo", "cuerda_caida"]:
		if not PiezaFuego3D.usar_modelos or not PiezaFuego3D.hay_modelo(id):
			return false
	if Pulsador3D.modelo_por_defecto == "ruinas" and _montar_torno():
		return true
	var poste: PiezaFuego3D = PiezaFuego3D.crear("cuerda_poste")
	poste.name = "poste"
	add_child(poste)
	_cuerda = PiezaFuego3D.crear("cuerda_tensa")
	_cuerda.name = "cuerda"
	_cuerda.position = ANILLA_MODELO
	add_child(_cuerda)
	_cabo = PiezaFuego3D.crear("cuerda_cabo")
	_cabo.name = "cabo"
	_cabo.position = ANILLA_MODELO + Vector3(0.0, -1.3, 0.0)
	add_child(_cabo)
	_caida = PiezaFuego3D.crear("cuerda_caida")
	_caida.name = "cuerda_caida"
	_caida.position = Vector3(ANILLA_MODELO.x, 0.0, ANILLA_MODELO.z)
	_caida.visible = false
	add_child(_caida)
	_modelo = true
	return true


## 3/12/2026 (activadores legibles, arte/meshy/PROMPTS_ACTIVADORES.md): en las RUINAS la cuerda que mueve una trampa sale de un TORNO
## (`torno`, arte/meshy/activadores/piezas) y SUBE hacia el mecanismo: la cuerda tensa cuelga de arriba hasta el tambor y no hay cabo.
## Quemada, cae al suelo junto al torno como siempre. Sin el GLB, el poste de antes.
const ANCHO_TORNO: float = 0.95
const TORNO_TAMBOR: float = 0.62        ## alto del tambor (u, ya encajado): donde acaba la cuerda tensa
func _montar_torno() -> bool:
	var torno: Node3D = Pulsador3D.activador("torno")
	if torno == null:
		return false
	torno.name = "poste"
	add_child(torno)
	Pulsador3D.encajar(torno, ANCHO_TORNO)
	_cuerda = PiezaFuego3D.crear("cuerda_tensa")
	_cuerda.name = "cuerda"
	_cuerda.position = Vector3(0.0, TORNO_TAMBOR + 1.3, 0.0)
	add_child(_cuerda)
	_cabo = Node3D.new()                 # (sin cabo: la cuerda acaba enrollada en el tambor)
	_cabo.name = "cabo"
	add_child(_cabo)
	_caida = PiezaFuego3D.crear("cuerda_caida")
	_caida.name = "cuerda_caida"
	_caida.position = Vector3(0.35, 0.0, 0.25)
	_caida.visible = false
	add_child(_caida)
	_modelo = true
	return true


## Tiñe la cuerda: `c` = null la deja como es; con color, una capa translúcida con brillo (modelo) o el material propio (primitivas).
func _tenir(c: Variant, emision: float = 0.0) -> void:
	if not _modelo:
		if _combustion != null:
			for mat in _combustion.materiales:
				Ocluso3D.poner_color(mat,COLOR_ENTERA if c == null else c)
		if c == null:
			_mat.albedo_color = COLOR_ENTERA
			_mat.emission_enabled = false
		else:
			_mat.albedo_color = c
			_mat.emission_enabled = emision > 0.0
			_mat.emission = c
			_mat.emission_energy_multiplier = emision
		return
	if c == null:
		_capa = null
	else:
		_capa = StandardMaterial3D.new()
		_capa.albedo_color = Color((c as Color).r, (c as Color).g, (c as Color).b, 0.55)
		_capa.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_capa.emission_enabled = emision > 0.0
		_capa.emission = c
		_capa.emission_energy_multiplier = emision
	for n in [_cuerda, _cabo]:
		for m in (n as Node).find_children("*", "MeshInstance3D", true, false):
			(m as GeometryInstance3D).material_overlay = _capa


## --- Contrato con los hechizos ---

func on_spell_hit(rune_data: RuneData, _direccion: Vector3 = Vector3.ZERO, hechizo: Hechizo = null) -> void:
	if rune_data == null:
		return
	var m: Dictionary = Materia.de(hechizo if hechizo != null else rune_data)
	if mojable and estado != EstadoCuerda.ROTA:
		if Materia.riega(m):
			_apagar()
			humedad_s = 5.0
			set_process(true)
			return
		if humedad_s > 0.0 and (Materia.calienta(m) or Materia.conduce(m)):
			humedad_s = 0.0
			return
	if Materia.calienta(m) or Materia.conduce(m):
		arder()
	elif (Materia.riega(m) or Materia.enfria(m)) and estado == EstadoCuerda.ARDIENDO:
		_apagar()
	elif estado == EstadoCuerda.ENTERA and Materia.reaccion(m, "tela", {}) == "rigida":
		_escarchar()


func spell_reacts(rune_data: RuneData, _direccion: Vector3 = Vector3.ZERO, hechizo: Hechizo = null) -> bool:
	if rune_data == null:
		return false
	var m: Dictionary = Materia.de(hechizo if hechizo != null else rune_data)
	if mojable and Materia.riega(m):
		return estado != EstadoCuerda.ROTA
	if Materia.calienta(m) or Materia.conduce(m):
		return estado == EstadoCuerda.ENTERA
	if (Materia.riega(m) or Materia.enfria(m)) and estado == EstadoCuerda.ARDIENDO:
		return true
	return estado == EstadoCuerda.ENTERA and Materia.reaccion(m, "tela", {}) == "rigida"


func carried_element() -> RuneData:
	return null


func nivel_altura() -> int:
	return 1


func punto_activacion() -> Vector3:
	return to_global(Vector3(0.0, ALTO * 0.5, 0.0))


## 16/12 (Pablo, playtest del puente de Terra Fina: «¿por qué no usas el asset de cuerda aquí?», con su lámina de un levadizo): la cuerda de un puente
## levadizo no cuelga de un poste propio, SUBE desde una anilla clavada en el suelo hacia la polea del bastidor. Sin poste ni cabo: la cuerda tensa
## (el modelo de siempre) de pie sobre la anilla; su extremo de arriba es donde sigue el tiro (`extremo_superior`). Solo con modelos.
const ALTO_ANCLAJE: float = 0.22
func como_anclaje() -> void:
	if not _modelo:
		return
	var poste: Node = get_node_or_null("poste")
	if poste != null:
		(poste as Node3D).visible = false
	_cabo.visible = false
	var caja: AABB = _caja_local(_cuerda)
	if caja.size.y < 0.1:
		caja = AABB(Vector3(0.0, -1.3, 0.0), Vector3(0.1, 1.3, 0.1))     # el modelo cuelga 1,3 desde su origen
	_cuerda.position = Vector3(0.0, ALTO_ANCLAJE - caja.position.y, 0.0)
	_tope_anclaje = ALTO_ANCLAJE + caja.size.y
	_caida.position = Vector3(0.25, 0.0, 0.15)
	var hierro := StandardMaterial3D.new()
	hierro.albedo_color = Color(0.22, 0.21, 0.22)
	hierro.metallic = 0.7
	hierro.roughness = 0.45
	var estaca := MeshInstance3D.new()
	estaca.name = "anclaje"
	var em := CylinderMesh.new()
	em.top_radius = 0.07
	em.bottom_radius = 0.1
	em.height = 0.16
	estaca.mesh = em
	estaca.position = Vector3(0.0, 0.08, 0.0)
	estaca.material_override = hierro
	add_child(estaca)
	var anilla := MeshInstance3D.new()
	anilla.name = "anilla"
	var tm := TorusMesh.new()
	tm.inner_radius = 0.07
	tm.outer_radius = 0.12
	anilla.mesh = tm
	anilla.rotation_degrees = Vector3(90.0, 0.0, 0.0)
	anilla.position = Vector3(0.0, ALTO_ANCLAJE - 0.02, 0.0)
	anilla.material_override = hierro
	add_child(anilla)


## Caja de las mallas de `n` en el espacio de `n` (sin su propia transformación).
static func _caja_local(n: Node3D) -> AABB:
	var res := AABB()
	var hay := false
	for vi in n.find_children("*", "VisualInstance3D", true, false):
		var t: Transform3D = n.global_transform.affine_inverse() * (vi as VisualInstance3D).global_transform if n.is_inside_tree() else Transform3D.IDENTITY
		var a: AABB = t * (vi as VisualInstance3D).get_aabb()
		res = a if not hay else res.merge(a)
		hay = true
	return res


## Extremo del tramo inflamable, donde continúa el tiro de un puente levadizo.
func extremo_superior() -> Vector3:
	if _tope_anclaje > 0.0:
		return to_global(Vector3(0.0, _tope_anclaje, 0.0))
	if _modelo:
		return _cuerda.global_position
	return _cuerda.to_global(Vector3.UP * ALTO * 0.35)


func restaurar_rota() -> void:
	_romper(false)


## --- Lo que arde (el mismo trato que un seto) ---

func can_burn() -> bool:
	return estado == EstadoCuerda.ENTERA and humedad_s <= 0.0


func ignite(_desde: Vector3 = Vector3.INF) -> void:
	arder()


## --- La cuerda ---

func arder() -> void:
	if not can_burn():
		return
	# R2: con escarcha `_t` arranca igual; `_process` no la rompe hasta que se acabe (no se pausa el reloj de ardiendo: la cuerda ya está al rojo bajo el hielo)
	estado = EstadoCuerda.ARDIENDO
	is_lit = true
	_t = 0.0
	_tenir(null)
	if _combustion != null: _combustion.prender()
	_luz = OmniLight3D.new()
	_luz.light_color = Color(1.0, 0.6, 0.3)
	_luz.light_energy = 0.9
	_luz.omni_range = 3.0
	_luz.position = (_cuerda.position + Vector3(0.0, -0.7, 0.0)) if _modelo else Vector3(0.28, ALTO * 0.5, 0.0)
	add_child(_luz)
	LuzTitila3D.aplicar(_luz)
	set_process(true)
	ardiendo_cambio.emit(true)


## Los puntos que se pueden pedir por código (el botón del laboratorio: `quemar`).
func quemar() -> void:
	arder()


func _apagar() -> void:
	if estado != EstadoCuerda.ARDIENDO:
		return
	estado = EstadoCuerda.ENTERA
	is_lit = false
	_t = 0.0
	_tenir(null)
	_quitar_luz()
	if _combustion != null: _combustion.apagar()
	set_process(false)
	ardiendo_cambio.emit(false)


func _process(delta: float) -> void:
	humedad_s = maxf(humedad_s - delta, 0.0)
	if _escarcha_s > 0.0:
		_escarcha_s = maxf(0.0, _escarcha_s - delta)
		if _escarcha_s <= 0.0 and estado == EstadoCuerda.ENTERA:
			_tenir(null)                                # se acabó la escarcha y no ardía: vuelve a ser la cuerda de siempre
	if estado != EstadoCuerda.ARDIENDO:
		if _escarcha_s <= 0.0 and humedad_s <= 0.0:
			set_process(false)
		return
	_t += delta
	if _combustion != null:
		# El hielo sigue sosteniendo la cuerda: no dibujar una fibra totalmente
		# consumida mientras su contrato mecánico obliga a mantenerla tensa.
		_combustion.actualizar(minf(_t/T_ARDE,0.85 if _escarcha_s>0.0 else 1.0))
	if _luz != null:
		_luz.light_energy = 0.7 + 0.4 * absf(sin(_t * 18.0))
	# R2: con escarcha la cuerda está RÍGIDA: arde pero no cede; en cuanto se acaba la escarcha, si sigue ardiendo, se rompe.
	if _t >= T_ARDE and _escarcha_s <= 0.0:
		_romper()


## R2: el hielo sobre la cuerda (tela) la deja rígida `Reactivo3D.ESCARCHA_S` s: aunque arda no cae mientras dure (ver `_process`).
func _escarchar() -> void:
	_escarcha_s = Reactivo3D.ESCARCHA_S
	_tenir(COLOR_ESCARCHA, 0.0)
	set_process(true)


func _romper(en_vivo: bool = true) -> void:
	if estado == EstadoCuerda.ROTA:
		return
	estado = EstadoCuerda.ROTA
	rota_ya = true
	if en_vivo:
		Sfx.play(self, "cuerda_rompe")
	is_lit = false
	_quitar_luz()
	if en_vivo and _combustion != null: _combustion.consumir()
	remove_from_group(Reactivo3D.GRUPO_ARDE)
	collision_layer = 0
	_tenir(COLOR_CENIZA if not _modelo else null, 0.0)
	set_process(false)
	if _modelo:
		# Con modelos: la cuerda tensa y el cabo desaparecen y aparece el cabo caído en el suelo (la anilla se queda en el poste).
		_cuerda.visible = false
		_cabo.visible = false
		_caida.visible = true
		var ceniza := preload("res://presentacion/combustion_objeto_3d.gd").new()
		add_child(ceniza)
		ceniza.solo_fibra = true
		ceniza.copiar_materiales = true
		ceniza.montar(_caida,false)
		ceniza.carbonizar()
	# La cuerda cae al suelo hecha un cabo; la anilla se queda donde estaba.
	elif en_vivo and is_inside_tree():
		var tw: Tween = create_tween()
		tw.set_parallel(true)
		tw.tween_property(_cuerda, "position", Vector3(0.28, 0.1, 0.0), 0.35).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw.tween_property(_cuerda, "scale", Vector3(1.0, 0.15, 1.0), 0.35)
	else:
		_cuerda.visible = false
		_cabo.visible = false
	if en_vivo:
		ardiendo_cambio.emit(false)
		rota.emit()
		_soltar()


## Lo sostenido cae: un puente se tiende, una compuerta levantada baja y cierra.
func _soltar() -> void:
	if sostiene == null or not is_instance_valid(sostiene):
		return
	if sostiene.has_method("tender"):
		sostiene.call("tender")
	elif sostiene.has_method("cerrar"):
		sostiene.call("cerrar")


func _quitar_luz() -> void:
	if _luz != null and is_instance_valid(_luz):
		_luz.queue_free()
	_luz = null
