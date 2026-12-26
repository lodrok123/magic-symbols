class_name Lanzable3D
extends Node3D

## UN LANZABLE EN EL AIRE (10/11, Juego; ver `Lanzables`): una bola del color del objeto que vuela en arco de `desde` a `hasta` y, al llegar, llama a
## `Lanzables.aplicar` y se libera. El bulbo de luz deja además una luz visible `dura` s donde cae (la regla de la oscuridad es `Mundo3D.iluminar`; esta luz
## es solo para verla). Sin modelo propio todavía: cuando el Pipeline lo dibuje, la columna `modelo` de la tabla lo dirá.

const RADIO_BOLA: float = 0.13
## 6/12 revisión SFX R15: los lanzables de `objetos.tsv` que son un RECIPIENTE CON LÍQUIDO (el tarro de baba; el odre de rocío, que aún no se puede
## lanzar: `lanzamiento_pendiente`). Solo ellos suenan a recipiente al caer; frutos, bulbos, bombas y cebos no (nota de la revisión).
const RECIPIENTES_LIQUIDO: Array = ["tarro_baba", "odre_rocio"]

signal aterrizo(resultado: Dictionary)      ## al caer, con lo que devolvió `Lanzables.aplicar` (el nodo se libera justo después)

var objeto: String = ""
var lanz: Node = null
var jugador: Node3D = null
var desde: Vector3 = Vector3.ZERO
var hasta: Vector3 = Vector3.ZERO
var resultado: Dictionary = {}       ## lo que devolvió `Lanzables.aplicar` (lo leen las pruebas)
var aterrizado: bool = false
var _t: float = 0.0
var _dura: float = 0.5
## 21/12/2026 (choques, `nucleo/choques_3d.gd`): si hay un muro o una puerta en el arco, vuela hasta tocarlo, y de ahí cae a la última casilla libre.
const Choques = preload("res://nucleo/choques_3d.gd")
const G_CAIDA: float = 22.0              ## u/s² de la caída tras el choque
var choca_en: Dictionary = {}            ## lo que devolvió `Choques.muro_en_vuelo` ({} = llega sin tocar nada)
var _vuelo: Vector3 = Vector3.INF        ## a donde iba el arco antes del choque
var _t_cae: float = -1.0
var _gota_resina: MeshInstance3D = null   ## la bola de la bomba de resina (gota con la punta hacia atrás)


## Mira el arco de `desde` a `hasta` y, si algo lo corta, cambia `hasta` por la casilla donde cae. Lo llama `Lanzables.lanzar` antes de ponerlo en el mundo.
func mirar_muros() -> void:
	if not Choques.LANZABLES or Terreno3D.fuente == null or not Terreno3D.hay_mundo():
		return
	choca_en = Choques.muro_en_vuelo(desde, hasta, Lanzables.ALTO_ARCO)
	if choca_en.is_empty():
		return
	_vuelo = hasta
	var c: Vector2i = choca_en["celda"]
	hasta = Terreno3D.centro_de(c, Terreno3D.y_pies(c))


func _ready() -> void:
	position = desde
	if _vuelo == Vector3.INF:
		_vuelo = hasta
	var plano: float = Vector2(_vuelo.x - desde.x, _vuelo.z - desde.z).length()
	_dura = maxf(0.2, plano / Lanzables.VEL)
	var esfera := SphereMesh.new()
	esfera.radius = RADIO_BOLA
	esfera.height = RADIO_BOLA * 2.0
	esfera.radial_segments = 12
	esfera.rings = 6
	if objeto == "bomba_resina":
		esfera.material = Sustancias.resina()      # 8/12 (Pablo): la resina usa el shader común de sustancia
	else:
		var m := StandardMaterial3D.new()
		var col: Color = Objetos.color(objeto)
		m.albedo_color = col
		m.emission_enabled = true
		m.emission = col
		m.emission_energy_multiplier = 0.6
		esfera.material = m
	var mi := MeshInstance3D.new()
	mi.name = "bola"
	mi.mesh = esfera
	if objeto == "bomba_resina":
		# 8/12 (Pablo, 2.ª pasada): la resina en vuelo es una gota con la punta atrás, no una esfera perfecta
		mi.mesh = Sustancias.malla_gota(RADIO_BOLA, RADIO_BOLA * 1.7)
		mi.material_override = esfera.material
		_gota_resina = mi
	add_child(mi)


func _process(delta: float) -> void:
	if aterrizado:
		return
	_t += delta
	if _t_cae >= 0.0:
		_caer(delta)
		return
	var u: float = clampf(_t / _dura, 0.0, 1.0)
	if not choca_en.is_empty() and u >= float(choca_en["u"]):
		position = choca_en["punto"]
		_t_cae = 0.0
		Sfx.play(self, "clavar", 1.4)                       # el golpe seco contra el muro
		VfxPuzle3D.polvo(get_parent() as Node3D, position, 0.35)
		return
	var p: Vector3 = desde.lerp(_vuelo, u)
	p.y += 4.0 * Lanzables.ALTO_ARCO * u * (1.0 - u)
	if _gota_resina != null and (p - position).length() > 0.0001:
		_gota_resina.global_transform.basis = Basis(Quaternion(Vector3.UP, (position - p).normalized()))    # la punta de la lágrima queda atrás
	position = p
	if u >= 1.0:
		aterrizar()


## Tras chocar: cae acelerando mientras vuelve hacia el centro de la última casilla libre.
func _caer(delta: float) -> void:
	_t_cae += delta
	var p0: Vector3 = choca_en["punto"]
	var total: float = sqrt(maxf(2.0 * (p0.y - hasta.y), 0.05) / G_CAIDA)
	var k: float = clampf(_t_cae / total, 0.0, 1.0)
	position = Vector3(lerpf(p0.x, hasta.x, k), lerpf(p0.y, hasta.y, k * k), lerpf(p0.z, hasta.z, k))
	if k >= 1.0:
		aterrizar()


## Llega al suelo: aplica el efecto y se va (el bulbo de luz se queda como luz `dura` s).
func aterrizar() -> void:
	if aterrizado:
		return
	aterrizado = true
	position = hasta
	if RECIPIENTES_LIQUIDO.has(objeto):
		Sfx.play(self, "recipiente_cae")      # 6/12 revisión SFX R15: recipiente y líquido, uno por aterrizaje (no por receptor afectado)
	resultado = Lanzables.aplicar(get_tree(), lanz, jugador, objeto, hasta)
	aterrizo.emit(resultado)
	if String(resultado.get("efecto", "")) == "luz":
		var bola: Node3D = get_node_or_null("bola") as Node3D
		if bola != null:
			bola.position.y = RADIO_BOLA
		var luz := OmniLight3D.new()
		luz.light_color = Objetos.color(objeto)
		var ef := Objetos.efecto(objeto)
		luz.light_energy = Lanzables.LUZ_ENERGIA * float(ef.get("factor",1))
		luz.omni_range = float(ef.get("radio",Lanzables.LUZ_ALCANCE_CASILLAS)) * Terreno3D.casilla
		luz.position = Vector3(0.0, 0.6, 0.0)
		add_child(luz)
		var t: SceneTreeTimer = get_tree().create_timer(float(Objetos.efecto(objeto).get("dura", 60.0)), false)
		t.timeout.connect(queue_free)
		return
	if String(resultado.get("efecto", "")) in ["humo", "baba", "cebo"]:
		_queda(String(resultado["efecto"]))
		return
	queue_free()


## 11/11: humo, baba y cebo se quedan a la vista lo que dura su efecto (sin arte propio todavía: formas sencillas del color del objeto).
func _queda(tipo: String) -> void:
	var bola: Node3D = get_node_or_null("bola") as Node3D
	if bola != null:
		bola.visible = tipo == "cebo"
		bola.position.y = RADIO_BOLA
	var dura: float = float(Objetos.efecto(objeto).get("dura", 4.0))
	var col: Color = Objetos.color(objeto)
	var m := StandardMaterial3D.new()
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color(col.r, col.g, col.b, 0.55 if tipo == "humo" else 0.7)
	var mi := MeshInstance3D.new()
	mi.name = "efecto"
	mi.material_override = m
	if tipo == "humo":
		var esfera := SphereMesh.new()
		var r: float = float(Objetos.efecto(objeto).get("radio", 2.0)) * Terreno3D.casilla * 0.55
		esfera.radius = r
		esfera.height = r * 1.4
		mi.mesh = esfera
		mi.position.y = r * 0.5
		mi.scale = Vector3.ONE * 0.3
		var tw: Tween = create_tween()
		tw.tween_property(mi, "scale", Vector3.ONE, 0.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		tw.tween_interval(maxf(dura - 1.3, 0.1))
		tw.tween_property(m, "albedo_color:a", 0.0, 0.8)
	elif tipo == "baba":
		var disco := CylinderMesh.new()
		disco.top_radius = Terreno3D.casilla * (float(Objetos.efecto(objeto).get("radio",1)) + 0.3)
		disco.bottom_radius = disco.top_radius
		disco.height = 0.04
		mi.mesh = disco
		mi.position.y = 0.03
		var tw2: Tween = create_tween()
		tw2.tween_interval(maxf(dura - 0.8, 0.1))
		tw2.tween_property(m, "albedo_color:a", 0.0, 0.8)
	else:
		mi.visible = false                       # el cebo: basta la bola en el suelo
	add_child(mi)
	get_tree().create_timer(dura, false).timeout.connect(queue_free)
