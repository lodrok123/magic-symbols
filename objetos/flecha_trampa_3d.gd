class_name FlechaTrampa3D
extends Node3D

## FLECHA NORMAL DE LA TRAMPA DE FLECHAS (5/11/2026; `elemento=ninguno`): un palo que vuela recto desde la ranura del mascarón. No es un hechizo (no tiene elemento): hace lo que la flecha de un goblin
## (`Combate3D.DANO_FLECHA` a la jugadora por `recibir_dano`, con su invulnerabilidad) y a los enemigos les llega por `receive_damage`. Vuela a `VEL_U` u/s, recto y a la altura de la ranura, y se para en:
## una casilla sólida (muro, árbol, bloque empujable, torre de tierra), el volumen con solidez de un hechizo (una barrera, que aguanta el golpe), la burbuja de la jugadora (que revienta), la jugadora o un enemigo.
## Se libera sola al pararse o al llegar a su alcance (los nodos no se acumulan).

signal fin(causa: String)                  ## «muro» | «jugadora» | «enemigo» | «barrera» | «burbuja» | «alcance»

const VEL_U: float = 8.0                   ## u/s (la del goblin, 9, algo más lenta: el aviso del mascarón da tiempo)
const LARGO_U: float = 0.6
const RADIO_U: float = 0.6                 ## radio con el que acierta (horizontal)
const ALTO_ACIERTO_U: float = 1.7
const COLOR: Color = Color(0.8, 0.62, 0.4)             ## madera clara (antes 0,62·0,45·0,25: se perdía en la hierba)

var dir: Vector3 = Vector3.RIGHT
var alcance_u: float = 18.4
var lanz: Lanzador3D = null
var dueno: Node = null
var recorrido: float = 0.0
var causa_fin: String = ""
var vivo: bool = true
var _desviada: bool = false


## Dispara una flecha desde `origen` hacia `d`. Devuelve el nodo, colgado del padre de `dueno`.
static func disparar(dueno_: Node, origen: Vector3, d: Vector3, alcance: float, lanzador_: Lanzador3D) -> FlechaTrampa3D:
	var f := FlechaTrampa3D.new()
	f.name = "FlechaTrampa"
	f.dir = d.normalized()
	f.alcance_u = alcance
	f.lanz = lanzador_
	f.dueno = dueno_
	var padre: Node = dueno_.get_parent() if dueno_ != null and dueno_.get_parent() != null else dueno_
	padre.add_child(f)
	f.global_position = origen
	f.look_at(origen + f.dir, Vector3.UP)
	return f


## 21/11: más legible (Pablo: «quiero que las flechas sean visibles»): asta más gruesa y clara, punta de acero mayor, plumas rojas en el culatín y una estela corta detrás (`EstelaFlecha3D`).
## Solo dibujo: el largo, la velocidad y los radios de acierto no cambian.
const ASTA_U: float = 0.075
const PUNTA_U: float = 0.17
const COLOR_PLUMAS: Color = Color(0.92, 0.24, 0.18)


func _material_plano(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m


## 13/12 (Pablo, revisión de reactivos: «Revisar asset de flecha»): la flecha era un palo de cajas con un prisma. Ahora es la FLECHA DE VERDAD, la del arquero
## goblin (`arte/equipo/flecha.glb`: asta de madera, punta de piedra y plumas; punta hacia +Y), tumbada para que la punta salga por −Z (hacia donde vuela) y
## escalada a LARGO_MODELO_U para que se vea desde la cámara (el goblin la lleva a 0,6). Solo dibujo: velocidad y radios de acierto, los de siempre. Con su estela.
const LARGO_MODELO_U: float = 1.3


func _poner_modelo() -> bool:
	var pieza: Node3D = Equipo3D.pieza("flecha")
	if pieza == null:
		return false
	var largo: float = 0.0
	for m in pieza.find_children("*", "MeshInstance3D", true, false) + ([pieza] if pieza is MeshInstance3D else []):
		var mi: MeshInstance3D = m as MeshInstance3D
		if mi.mesh != null:
			largo = maxf(largo, mi.mesh.get_aabb().size.y)
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var k: float = LARGO_MODELO_U / largo if largo > 0.001 else 1.0
	pieza.transform = Transform3D(Basis.from_euler(Vector3(-PI * 0.5, 0.0, 0.0)).scaled(Vector3.ONE * k), Vector3.ZERO)
	pieza.name = "modelo_flecha"
	add_child(pieza)
	add_child(EstelaFlecha3D.crear(LARGO_MODELO_U * 0.5))
	return true


func _ready() -> void:
	if _poner_modelo():
		return
	var mi := MeshInstance3D.new()
	var caja := BoxMesh.new()
	caja.size = Vector3(ASTA_U, ASTA_U, LARGO_U)
	mi.mesh = caja
	mi.material_override = _material_plano(COLOR)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	var punta := MeshInstance3D.new()
	var pm := PrismMesh.new()
	pm.size = Vector3(PUNTA_U, PUNTA_U, 0.22)
	punta.mesh = pm
	punta.rotation.x = -PI * 0.5
	punta.position = Vector3(0.0, 0.0, -LARGO_U * 0.5 - 0.08)
	punta.material_override = _material_plano(Color(0.86, 0.89, 0.94))
	punta.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(punta)
	var plumas: StandardMaterial3D = _material_plano(COLOR_PLUMAS)
	for giro in [0.0, PI * 0.5]:
		var pl := MeshInstance3D.new()
		var q := BoxMesh.new()
		q.size = Vector3(0.22, 0.012, 0.16)
		pl.mesh = q
		pl.rotation.z = giro
		pl.position = Vector3(0.0, 0.0, LARGO_U * 0.5 - 0.08)
		pl.material_override = plumas
		pl.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(pl)
	add_child(EstelaFlecha3D.crear(LARGO_U * 0.5))


func _physics_process(delta: float) -> void:
	if not vivo:
		return
	var paso: float = VEL_U * delta
	var nuevo: Vector3 = global_position + dir * paso
	if lanz != null and is_instance_valid(lanz):
		# B2 de PLAN_COMBATE (22/11, C19): la burbuja y las barreras resuelven el contacto con la tabla (`Contacto`), como la flecha del arquero.
		var acc: String = Contacto.flecha_en(lanz, self, nuevo, global_position, Combate3D.DANO_FLECHA, get_parent())
		if has_meta("parada"):
			vivo = false
			causa_fin = "contacto_" + acc
			fin.emit(causa_fin)                     # el final (quemarse, caer, rebotar) lo anima `Contacto` y libera el nodo
			return
		if not _desviada:
			var normal: Vector3 = lanz.normal_rebote_flecha(nuevo)
			if normal != Vector3.ZERO:
				_desviada = true
				dir = dir.bounce(normal).normalized()
				look_at(global_position + dir, Vector3.UP)
				if VientoToy.prueba_corrientes and VfxToyJuego.usa_toy("viento"):
					var cara: Vector3 = normal if dir.dot(normal) >= 0.0 else -normal
					var soplo := ImpactoVientoToy.crear(ImpactoVientoToy.Variante.REBOTE, cara, 0.26)
					soplo.name = "SoploReboteMuroViento"
					soplo.paleta_verde = true
					get_parent().add_child(soplo, true)
					soplo.global_position = nuevo
				return
	if Lanzador3D.celda_solida(Terreno3D.celda_de(nuevo), 0):
		_acabar("muro")
		return
	# La jugadora.
	var j: Node3D = lanz.jugador if lanz != null and is_instance_valid(lanz) else null
	if j != null and is_instance_valid(j) and not bool(j.get("muerto")):
		var d: Vector3 = nuevo - j.position
		if Vector2(d.x, d.z).length() <= RADIO_U and d.y >= -0.1 and d.y <= ALTO_ACIERTO_U:
			j.call("recibir_dano", Combate3D.DANO_FLECHA, global_position)
			_acabar("jugadora")
			return
	# Los enemigos.
	for g in get_tree().get_nodes_in_group("combate3d"):
		if not is_instance_valid(g) or not (g is Node3D):
			continue
		var c: Vector3 = (g as Node3D).global_position + Vector3(0.0, HechizoVivo.CENTRO_ENEMIGO_U, 0.0)
		var q: Vector3 = c - nuevo
		if Vector2(q.x, q.z).length() <= RADIO_U and absf(q.y) <= 1.0 and g.has_method("receive_damage"):
			g.call("receive_damage", Combate3D.DANO_FLECHA)
			_acabar("enemigo")
			return
	recorrido += paso
	global_position = nuevo
	if recorrido >= alcance_u:
		_acabar("alcance")


func _acabar(causa: String) -> void:
	vivo = false
	causa_fin = causa
	if causa != "alcance" and causa != "burbuja":
		Sfx.play(self, "flecha_clava")     # 13/11 (inventario SFX): antes no sonaba
	fin.emit(causa)
	queue_free()
