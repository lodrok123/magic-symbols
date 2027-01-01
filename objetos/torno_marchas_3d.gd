class_name TornoMarchas3D
extends "res://objetos/pieza_reactiva_3d.gd"
## 16/12/2026 · Torno de dos marchas (concepto `torno_marchas` de la tanda `fisica_totk`, aceptado por Pablo el 15/12). Piezas de Meshy de la hoja
## «Rustic Gearworks» (arte/meshy/fisica: palanca, engranaje grande de 12 dientes y piñón de 6) sobre el torno de siempre (activadores/piezas/torno.glb).
##
## `; pieza <id> torno <x> <y> molino=<id> [pide=2] [ayuda=1] [lado=n|e|s|o]` y las reglas de la reja como con la cesta:
##     ; puzle abre cuando=<id>.arriba hace=reja.abrir
##     ; puzle cierra cuando=<id>.abajo hace=reja.cerrar
## La reja de esas reglas sube con el tambor (PuertaPuzle.colgada, `altura_colgada`), como la de la cesta.
##
## Cómo se mueve (todo en las unidades de `pide`, las de la cesta: la reja pesa `pide`, el molino girando tira `ayuda`):
##   · MARCHA RÁPIDA (directa, como nace): el molino tira del tambor 1:1. Con `ayuda` < `pide` no puede: la reja baja (más despacio que sin molino).
##   · MARCHA LENTA (E en la palanca): el piñón entra en el engranaje grande. Fuerza × REDUCCION (12/6 dientes = 2) y velocidad ÷ REDUCCION.
##   · Sin fuerza suficiente la reja baja sola (T_BAJAR s de arriba abajo)… salvo con la CUÑA:
##   · TIERRA al torno mete una cuña de piedra bajo el engranaje grande: hace de trinquete, deja subir y no deja bajar. El AGUA al torno la saca.
## Todos los tiempos y fuerzas son constantes de aquí arriba: ajustables.
signal arriba
signal abajo
signal marcha(lenta: bool)
signal cuna(puesta: bool)

const DIR_FISICA: String = "res://arte/meshy/fisica/"
const TORNO: String = "res://arte/meshy/activadores/piezas/torno.glb"
const REDUCCION: float = 2.0           ## 12 dientes / 6 dientes
const T_SUBIR: float = 10.0            ## s que tardaría en subir la reja entera en marcha rápida (si pudiera); en lenta, × REDUCCION. Una tanda del embudo (≈ 14 s de molino) sube un 70 %
const T_BAJAR: float = 2.5             ## s que tarda en caer entera sin nada que la sujete
const MARGEN: float = 0.05             ## basta con `pide` menos esto para subir
const ESCALA_TORNO: float = 1.3        ## torno.glb mide 1 u de largo: el tambor queda de 1,3 u
const Y_EJE: float = 0.458 * ESCALA_TORNO      ## altura del eje del tambor en torno.glb (medida en Blender) × escala
const R_TAMBOR: float = 0.2            ## radio del tambor con la cuerda enrollada (solo para el giro dibujado)
const Z_ENGRANAJE: float = 0.5 * ESCALA_TORNO + 0.24   ## el engranaje grande, en la punta del eje que mira a la cámara (sur)
const DIST_PINON: float = 0.64         ## entre ejes del grande (r 0,48) y el piñón (r 0,23), con los dientes metidos
const SALE_PINON: float = 0.45         ## lo que sale el piñón hacia la cámara en marcha rápida (desengranado)
const ANG_PALANCA: float = 0.93        ## rad entre las dos muescas del cuadrante (el mango de Meshy está a 26,6° de la vertical)
const PIVOTE_PALANCA: Vector3 = Vector3(0.0017, 0.3166, 0.0542)   ## el eje del mango sobre la base (lo da separar_engranajes_fisica.py)
const POS_PALANCA: Vector3 = Vector3(-1.15, 0.0, 1.0)   ## la palanca, al oeste del engranaje y delante (que no la tape la rueda desde la cámara)
const ALCANCE_USAR: float = 2.7
const T_ENFRIAR: float = 0.35
const SUBE_REJA: float = 1.5           ## = PesoColgante3D.SUBE_REJA (lo que sube la hoja en PuertaPuzle.altura_colgada)
const TOPE_HOJA: float = 2.14          ## u: lo más alto de la hoja de la reja en reposo
const ALTO_POLEA_REJA: float = 3.3     ## u sobre el suelo de la reja: por donde pasa la cuerda antes de bajar a la hoja
const COLOR_CUERDA: Color = Color(0.62, 0.47, 0.28)

var celda: Vector2i = Vector2i.ZERO
var pide: float = 2.0
var ayuda: float = 1.0
var lenta: bool = false
var puesta_cuna: bool = false
var subida: float = 0.0                ## 0 = reja abajo, 1 = arriba
var en_lo_alto: bool = false
var tirando: bool = false              ## el molino gira y está enganchado (pruebas y pista)
var puede: bool = false                ## …y además tiene fuerza para subirla
var cambios: int = 0
var yaw: float = 0.0                   ## el torno se gira con `lado` (n: el eje va norte-sur y el engranaje mira al sur)

var _molino: Node3D = null
var _objetivos: Array = []
var _t: float = 0.0
var _giro_tambor: float = 0.0
var _giro_pinon: float = 0.0
var _tiembla: float = 0.0
var _tambor: Node3D = null            ## torno.glb (se queda quieto: el tambor va dentro del modelo; gira el engranaje)
var _grande: Node3D = null
var _pinon: Node3D = null
var _eje_pinon: MeshInstance3D = null
var _mango: Node3D = null
var _cuna: Node3D = null
var _aviso: Label3D = null
var _soga_molino: MeshInstance3D = null
var _soga_reja: Array = []             ## dos tramos: tambor → polea sobre la reja → hoja
var _mat_cuerda: StandardMaterial3D = null


func preparar(c: Vector2i, p: Dictionary) -> void:
	celda = c
	pide = float(p.get("pide", 2.0))
	ayuda = float(p.get("ayuda", 1.0))
	yaw = {"n": 0.0, "e": -PI * 0.5, "s": PI, "o": PI * 0.5}.get(String(p.get("lado", "n")), 0.0)
	position = Terreno3D.centro_de(c, Terreno3D.y_pies(c))
	rotation.y = yaw
	Terreno3D.bloquear_celda(c)


func _ready() -> void:
	add_to_group("reactivo3d")
	monitoring = false
	collision_mask = 0
	collision_layer = Lanzador3D.CAPA_REACTIVO
	_poner_caja_de_golpe(Vector3(1.4, 1.3, 2.0), Vector3(0.0, 0.65, 0.2))
	_mat_cuerda = StandardMaterial3D.new()
	_mat_cuerda.albedo_color = COLOR_CUERDA
	_mat_cuerda.roughness = 0.95
	_montar()
	_colocar_pinon(true)
	_colocar_mango(true)


func _exit_tree() -> void:
	Terreno3D.liberar_celda(celda)


static func _modelo(ruta: String) -> Node3D:
	if not ResourceLoader.exists(ruta):
		return null
	return (load(ruta) as PackedScene).instantiate() as Node3D


func _montar() -> void:
	# El torno de siempre, con el eje del tambor norte-sur (el modelo lo tiene este-oeste) para que el engranaje mire a la cámara.
	_tambor = _modelo(TORNO)
	if _tambor != null:
		_tambor.scale = Vector3.ONE * ESCALA_TORNO
		_tambor.rotation.y = PI * 0.5
		add_child(_tambor)
	_grande = Node3D.new()
	_grande.name = "EngranajeGrande"
	_grande.position = Vector3(0.0, Y_EJE, Z_ENGRANAJE)
	add_child(_grande)
	var g: Node3D = _modelo(DIR_FISICA + "engranaje_grande.gltf")
	if g != null:
		_grande.add_child(g)
	# El eje del tambor asoma hasta el engranaje: una barra de hierro.
	_barra(Vector3(0.0, Y_EJE, 0.5 * ESCALA_TORNO - 0.05), Vector3(0.0, Y_EJE, Z_ENGRANAJE + 0.12), 0.06, self)
	_pinon = Node3D.new()
	_pinon.name = "Pinon"
	add_child(_pinon)
	var pn: Node3D = _modelo(DIR_FISICA + "engranaje_chico.gltf")
	if pn != null:
		_pinon.add_child(pn)
	# El eje del piñón: de un soporte de piedra (detrás, junto al torno) hasta el piñón. Se alarga y encoge con el piñón.
	_eje_pinon = MeshInstance3D.new()
	var cil := CylinderMesh.new()
	cil.top_radius = 0.045
	cil.bottom_radius = 0.045
	cil.height = 1.0
	_eje_pinon.mesh = cil
	_eje_pinon.material_override = _mat_hierro()
	add_child(_eje_pinon)
	var soporte := MeshInstance3D.new()
	var cs := BoxMesh.new()
	cs.size = Vector3(0.3, Y_EJE + 0.15, 0.3)
	soporte.mesh = cs
	soporte.material_override = Geo.comun("piedra")
	soporte.position = Vector3(DIST_PINON, (Y_EJE + 0.15) * 0.5, Z_ENGRANAJE - 0.55)
	add_child(soporte)
	# La palanca de dos marchas.
	var base: Node3D = _modelo(DIR_FISICA + "palanca_base.gltf")
	var nodo_palanca := Node3D.new()
	nodo_palanca.name = "Palanca"
	nodo_palanca.position = POS_PALANCA
	add_child(nodo_palanca)
	if base != null:
		nodo_palanca.add_child(base)
	_mango = Node3D.new()
	_mango.position = PIVOTE_PALANCA
	nodo_palanca.add_child(_mango)
	var m: Node3D = _modelo(DIR_FISICA + "palanca_mango.gltf")
	if m != null:
		_mango.add_child(m)
	# Las cuerdas (se rehacen cada fotograma: son pocas).
	_soga_molino = _soga()
	for i in range(2):
		_soga_reja.append(_soga())


const Geo = preload("res://objetos/mecanismos/geometria_mecanismos.gd")


func _mat_hierro() -> Material:
	return Geo.comun("hierro")


func _barra(a: Vector3, b: Vector3, r: float, padre: Node3D) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cil := CylinderMesh.new()
	cil.top_radius = r
	cil.bottom_radius = r
	cil.height = a.distance_to(b)
	mi.mesh = cil
	mi.material_override = _mat_hierro()
	padre.add_child(mi)
	mi.position = (a + b) * 0.5
	mi.basis = _basis_hacia(b - a)
	return mi


static func _basis_hacia(d: Vector3) -> Basis:
	var y: Vector3 = d.normalized()
	var x: Vector3 = y.cross(Vector3.FORWARD if absf(y.dot(Vector3.FORWARD)) < 0.95 else Vector3.RIGHT).normalized()
	return Basis(x, y, x.cross(y).normalized()).orthonormalized()


func _soga() -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cil := CylinderMesh.new()
	cil.top_radius = 0.03
	cil.bottom_radius = 0.03
	cil.height = 1.0
	cil.radial_segments = 6
	mi.mesh = cil
	mi.material_override = _mat_cuerda
	mi.top_level = true
	add_child(mi)
	return mi


func _tender(mi: MeshInstance3D, a: Vector3, b: Vector3) -> void:
	var largo: float = a.distance_to(b)
	mi.visible = largo > 0.01
	if not mi.visible:
		return
	mi.global_transform = Transform3D(_basis_hacia(b - a) * Basis.from_scale(Vector3(1.0, largo, 1.0)), (a + b) * 0.5)


func _colocar_pinon(de_golpe: bool = false) -> void:
	var destino := Vector3(DIST_PINON, Y_EJE, Z_ENGRANAJE + (0.0 if lenta else SALE_PINON))
	if de_golpe or not is_inside_tree():
		_pinon.position = destino
	else:
		var tw: Tween = create_tween()
		tw.tween_property(_pinon, "position", destino, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _colocar_mango(de_golpe: bool = false) -> void:
	# Lenta: el mango hacia los engranajes (este, como sale de Meshy). Rápida: a la otra muesca.
	var ang: float = 0.0 if lenta else ANG_PALANCA
	if de_golpe or not is_inside_tree():
		_mango.rotation.z = ang
	else:
		var tw: Tween = create_tween()
		tw.tween_property(_mango, "rotation:z", ang, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## Lo llama Puzle3D con todas las piezas montadas: las rejas de las reglas `cuando=<yo>…` cuelgan del tambor.
func enlazar(pz: Object) -> void:
	for r in pz.call("reglas"):
		var rr: Dictionary = r
		if String(rr.get("cuando_id", "")) != String(name):
			continue
		for a in (rr.get("acciones", []) as Array):
			var obj: Object = pz.call("pieza", String((a as Dictionary).get("id", "")))
			if obj == null or not is_instance_valid(obj.get("nodo")):
				continue
			var nodo: Node = obj.get("nodo")
			if String(obj.get("tipo")) == "puerta" and not _objetivos.has(nodo):
				_objetivos.append(nodo)
				nodo.set("colgada", true)


func enlazar_molino(molino: Node3D) -> void:
	_molino = molino


func cambiar_marcha(de_jugadora: bool = false) -> void:
	if _t > 0.0:
		return
	_t = T_ENFRIAR
	lenta = not lenta
	cambios += 1
	PlayLog.event("palanca_usada", {"celda": [celda.x, celda.y], "id": "" if str(name).begins_with("@") else str(name),
		"tipo": "torno", "estado": "lenta" if lenta else "rapida", "jugadora": de_jugadora})
	_colocar_pinon()
	_colocar_mango()
	Sfx.play(self, "boton_clic")
	Sfx.play(self, "mecanismo_asienta")
	marcha.emit(lenta)


func poner_cuna(si: bool) -> void:
	if si == puesta_cuna:
		return
	puesta_cuna = si
	if si:
		_cuna = MeshInstance3D.new()
		var pr := PrismMesh.new()
		pr.size = Vector3(0.34, 0.3, 0.32)
		(_cuna as MeshInstance3D).mesh = pr
		(_cuna as MeshInstance3D).material_override = Geo.comun("piedra")
		# Encajada entre los dientes de abajo del engranaje grande, del lado por el que bajaría la reja.
		_cuna.position = Vector3(0.16, Y_EJE - 0.46, Z_ENGRANAJE)
		_cuna.rotation.z = PI
		add_child(_cuna)
		_cuna.scale = Vector3.ONE * 0.2
		var tw: Tween = create_tween()
		tw.tween_property(_cuna, "scale", Vector3.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		Sfx.play(self, "tierra_impacto")
	else:
		if is_instance_valid(_cuna):
			var c: Node3D = _cuna
			var tw2: Tween = create_tween()
			tw2.tween_property(c, "position:y", c.position.y - 0.4, 0.3)
			tw2.parallel().tween_property(c, "scale", Vector3.ONE * 0.1, 0.3)
			tw2.tween_callback(c.queue_free)
		_cuna = null
	cuna.emit(si)


# --- hechizos: TIERRA mete la cuña, AGUA la saca -----------------------------------------------------------------------------------------

func spell_reacts(runa: RuneData, _direccion: Vector3 = Vector3.ZERO, hechizo: Hechizo = null) -> bool:
	if runa == null:
		return false
	var m: Dictionary = Materia.de(hechizo if hechizo != null else runa)
	return (Materia.golpea(m) and not puesta_cuna) or (Materia.moja(m) and puesta_cuna)


func on_spell_hit(runa: RuneData, _direccion: Vector3 = Vector3.ZERO, hechizo: Hechizo = null) -> void:
	if runa == null:
		return
	var m: Dictionary = Materia.de(hechizo if hechizo != null else runa)
	if Materia.golpea(m):
		poner_cuna(true)
	elif Materia.moja(m):
		poner_cuna(false)


func nivel_altura() -> int:
	return 0


# --- E junto a la palanca ----------------------------------------------------------------------------------------------------------------

func _unhandled_input(ev: InputEvent) -> void:
	if not ev.is_action_pressed("interactuar", false):
		return
	if _cerca_palanca():
		cambiar_marcha(true)
		get_viewport().set_input_as_handled()


func _cerca_palanca() -> bool:
	if not is_inside_tree():
		return false
	var j: Node3D = Puzle3D.jugador_nodo(get_tree(), null)
	if j == null:
		return false
	var d: Vector3 = j.global_position - to_global(POS_PALANCA)
	d.y = 0.0
	return d.length() <= ALCANCE_USAR


# --- la física ---------------------------------------------------------------------------------------------------------------------------

## Lo que tira el molino ahora, ya multiplicado por la marcha (unidades de `pide`).
func fuerza() -> float:
	if _molino == null or not is_instance_valid(_molino) or not bool(_molino.get("activo")):
		return 0.0
	return ayuda * (REDUCCION if lenta else 1.0)


func avanzar(delta: float) -> void:
	_t = maxf(_t - delta, 0.0)
	var f: float = fuerza()
	tirando = f > 0.0
	puede = f >= pide - MARGEN
	var antes: float = subida
	if puede:
		subida += delta / (T_SUBIR * (REDUCCION if lenta else 1.0))
	elif not puesta_cuna:
		# Baja más despacio si el molino ayuda algo (rápida con poca fuerza): (pide − f) / pide de la caída libre.
		subida -= delta / T_BAJAR * clampf((pide - f) / pide, 0.0, 1.0)
	subida = clampf(subida, 0.0, 1.0)
	var ds: float = subida - antes
	# Giros dibujados: el tambor (y el engranaje grande) por lo que corre la cuerda; el piñón × REDUCCION en sentido contrario si está engranado.
	_giro_tambor += ds * SUBE_REJA / R_TAMBOR
	if lenta:
		_giro_pinon -= ds * SUBE_REJA / R_TAMBOR * REDUCCION
	# En rápida el molino tira y no puede: el tambor tiembla (esfuerzo).
	_tiembla = (0.03 * sin(Time.get_ticks_msec() * 0.06)) if (tirando and not puede) else 0.0
	if not en_lo_alto and subida >= 1.0:
		en_lo_alto = true
		arriba.emit()
	elif en_lo_alto and subida < 0.95:
		en_lo_alto = false
		abajo.emit()


func _physics_process(delta: float) -> void:
	avanzar(delta)


func _process(_delta: float) -> void:
	if _grande != null:
		_grande.rotation.z = _giro_tambor + _tiembla
	if _pinon != null:
		_pinon.rotation.z = _giro_pinon
	if _eje_pinon != null and _pinon != null:
		var a := Vector3(DIST_PINON, Y_EJE, Z_ENGRANAJE - 0.55)
		var b: Vector3 = _pinon.position + Vector3(0.0, 0.0, 0.1)
		_eje_pinon.position = (a + b) * 0.5
		_eje_pinon.basis = _basis_hacia(b - a) * Basis.from_scale(Vector3(1.0, a.distance_to(b), 1.0))
	for o in _objetivos:
		if is_instance_valid(o) and o.has_method("altura_colgada"):
			o.call("altura_colgada", subida)
	_dibujar_sogas()
	_pintar_aviso()


func _dibujar_sogas() -> void:
	# Molino → cubo del piñón (la soga que lo mueve).
	if _molino != null and is_instance_valid(_molino):
		_tender(_soga_molino, _molino.global_position + Vector3(0.0, 0.75, 0.0), to_global(_pinon.position + Vector3(0.0, 0.0, 0.12)))
	else:
		_soga_molino.visible = false
	# Tambor → por encima de la reja → la hoja (sube con ella).
	if _objetivos.is_empty() or not is_instance_valid(_objetivos[0]):
		for s in _soga_reja:
			(s as MeshInstance3D).visible = false
		return
	var reja: Node3D = _objetivos[0]
	var cima_tambor: Vector3 = to_global(Vector3(0.0, Y_EJE + R_TAMBOR, 0.0))
	var polea: Vector3 = reja.global_position + Vector3(0.0, ALTO_POLEA_REJA, 0.0)
	var hoja: Vector3 = reja.global_position + Vector3(0.0, TOPE_HOJA + SUBE_REJA * subida, 0.0)
	_tender(_soga_reja[0], cima_tambor, polea)
	_tender(_soga_reja[1], polea, hoja)


func _pintar_aviso() -> void:
	if _aviso == null:
		_aviso = Label3D.new()
		_aviso.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		_aviso.no_depth_test = true
		_aviso.font_size = 40
		_aviso.pixel_size = 0.006
		_aviso.outline_size = 10
		_aviso.modulate = Color(1.0, 0.92, 0.6)
		_aviso.position = POS_PALANCA + Vector3(0.0, 1.6, 0.0)
		add_child(_aviso)
	_aviso.text = "E · marcha %s" % ("rápida" if lenta else "lenta")
	_aviso.visible = _cerca_palanca()
