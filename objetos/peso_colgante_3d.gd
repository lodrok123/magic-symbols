class_name PesoColgante3D
extends Area3D
## 7/12/2026 · PESOS COLGANDO (decisión de Pablo, DIARIO: «pon pesos colgando, busca referencias de puzles con pesos y cuerdas»). Referencias:
## Uncharted 4 (cubo que se llena de agua), Tomb Raider (contrapesos), Zelda TotK santuario Rotsumamu (balancines), Amnesia (trampilla con polea).
## La cuerda va POR EL AIRE: de una polea en lo alto de un poste junto al peso a otra polea en la pared encima de la reja, y de ahí baja a la
## hoja de la reja, que SUBE como un rastrillo mientras baja el peso (PuertaPuzle.colgada). Cuatro variantes (`tipo=`):
##   · cesta       plataforma colgada que baja cuando lo que lleva pesa `pide` o más (rocas empujables 1/2/3, bloque de tierra 1).
##   · cubo        lo mismo con un cubo que se llena de agua (`hace=<id>.llenar`, p. ej. desde una pila): lleno pesa `agua` (3) y baja con `pide` (2).
##                 Con `gotea=s` pierde agua desde que está lleno y, `s` segundos después, ya pesa menos que `pide`: sube y la reja baja (es el reloj).
##   · contrapeso  una piedra colgada en alto, sujeta por una cuerda de retención atada al pie del poste. `hace=<id>.soltar` (una placa) suelta
##                 el pestillo; quemar la cuerda de retención con fuego también la suelta. Cae, tira y la reja sube.
##   · balanza     dos platillos colgados de la misma cuerda (`en=x,y` es el otro): baja el que más pesa. La reja va atada al platillo de aquí.
## El fuego quema la cuerda (decisión de Pablo): en el contrapeso es la de retención (el peso cae y abre); en la cesta, el cubo y la balanza solo
## arde con `arde=si`, porque rota la reja ya no se puede abrir (el peso cae al suelo y la cuerda queda floja).
## Señales `tira` (ya ha bajado del todo y la reja está arriba), `suelta` (deja de tirar), `rota`; condiciones `tirando`, `floja`, `rota`.
## Primitivas (madera, hierro, piedra) hasta que haya modelos.

signal tira
signal suelta
signal rota

const Y_POLEA: float = 2.75                ## u: polea de lo alto del poste
const SUBE_REJA: float = 1.5               ## u que sube la reja (PuertaPuzle.colgada)
const ALTO_HOJA: float = 2.1               ## u: alto de la hoja de la reja (la cuerda se ata a su borde de arriba)
const H_ARRIBA: float = 0.45               ## u: altura de la plataforma en reposo (la sujeta el peso de la reja)
const H_ABAJO: float = 0.05                ## u: apoyada en el suelo
const R_POLEA: float = 0.16
const R_CUERDA: float = 0.028
const G_BAJA: float = 7.0                  ## 1/s² de la fracción de recorrido: lo que acelera al cargarla
const G_SUBE: float = 5.0                  ## al descargarla vuelve a subir (la reja pesa algo menos)
const G_CAE: float = 14.0                  ## el contrapeso suelto cae casi libre
const REBOTE: float = 0.22
const T_LLENA: float = 1.8                 ## s que tarda el cubo en llenarse
const T_ARDE: float = 1.0
const COLOR_CUERDA: Color = Color(0.62, 0.47, 0.28)
const COLOR_ARDE: Color = Color(1.0, 0.5, 0.15)

var tipo: String = "cesta"
var celda: Vector2i = Vector2i.ZERO
var otra: Vector2i = Vector2i(-9999, -9999)       ## el otro platillo (balanza)
var pide: float = 2.0
var agua_peso: float = 3.0
var gotea: float = 0.0
var arde: bool = false
var lado: Vector3 = Vector3(1, 0, 0)        ## hacia dónde está el poste desde el centro de la casilla

var bajada: float = 0.0                    ## 0 = arriba (reposo), 1 = abajo (reja arriba)
var tirando: bool = false
var rota_ya: bool = false
var suelto: bool = false                   ## contrapeso: ya no lo sujeta la retención
var nivel_agua: float = 0.0
var carga: float = 0.0                     ## lo que pesa lo que lleva ahora (pruebas)
var carga_otra: float = 0.0

var _v: float = 0.0
var _arde_t: float = -1.0
var _t_agua: float = 0.0                   ## > 0: llenándose; < 0: vaciándose
var _objetivos: Array = []                 ## PuertaPuzle que levanta
var _fuentes: Array = []                   ## Node3D que lo sueltan o lo llenan
var _montado: bool = false
var _plataforma: Node3D = null
var _plataforma_b: Node3D = null
var _piedra: Node3D = null
var _agua: MeshInstance3D = null
var _chorro: MeshInstance3D = null
var _ruedas: Array = []                    ## MeshInstance3D que giran con la cuerda
var _pestillo: Node3D = null
var _cuerdas: MeshInstance3D = null        ## todas las cuerdas en una malla (se rehace al moverse)
var _mat_cuerda: StandardMaterial3D = null
var _mat_madera: StandardMaterial3D = null
var _mat_hierro: StandardMaterial3D = null
var _luz: OmniLight3D = null
var _encima: Dictionary = {}               ## nodo de peso -> su altura sobre el suelo cuando llegó (para llevarlo con la plataforma)
var _ultimo: Array = []                    ## los puntos de las cuerdas (pruebas)


func preparar(p_celda: Vector2i, p: Dictionary) -> void:
	celda = p_celda
	tipo = String(p.get("tipo", "cesta"))
	pide = float(p.get("pide", 2.0))
	agua_peso = float(p.get("agua", 3.0))
	gotea = float(p.get("gotea", 0.0))
	arde = bool(p.get("arde", tipo == "contrapeso"))
	var en: Array = p.get("en", [])
	if not en.is_empty():
		otra = en[0]
	var dirs: Dictionary = {"n": Vector3(0, 0, -1), "s": Vector3(0, 0, 1), "e": Vector3(1, 0, 0), "o": Vector3(-1, 0, 0)}
	if p.has("lado"):
		lado = dirs.get(String(p["lado"]), lado)
	position = Terreno3D.centro_de(celda, Terreno3D.y_pies(celda))


func _ready() -> void:
	add_to_group(Reactivo3D.GRUPO_ARDE)
	monitoring = false
	monitorable = true
	collision_mask = 0
	collision_layer = Lanzador3D.CAPA_REACTIVO
	var forma := CollisionShape3D.new()
	var caja := BoxShape3D.new()
	caja.size = Vector3(1.0, 2.6, 1.0)
	forma.shape = caja
	forma.position = lado * 0.75 + Vector3(0.0, 1.3, 0.0)
	add_child(forma)
	_mat_cuerda = StandardMaterial3D.new()
	_mat_cuerda.albedo_color = COLOR_CUERDA
	_mat_cuerda.roughness = 0.95
	_mat_madera = StandardMaterial3D.new()
	_mat_madera.albedo_color = Color(0.42, 0.3, 0.19)
	_mat_madera.roughness = 0.9
	_mat_hierro = StandardMaterial3D.new()
	_mat_hierro.albedo_color = Color(0.2, 0.19, 0.18)
	_mat_hierro.metallic = 0.6
	_mat_hierro.roughness = 0.5
	_cuerdas = MeshInstance3D.new()
	_cuerdas.name = "Cuerdas"
	_cuerdas.material_override = _mat_cuerda
	add_child(_cuerdas)
	_montar_horca(Vector3.ZERO, lado)
	match tipo:
		"contrapeso":
			_piedra = _caja(Vector3(0.62, 0.62, 0.62), Color(0.45, 0.43, 0.4), self)
			_piedra.name = "Contrapeso"
			_pestillo = _caja(Vector3(0.08, 0.3, 0.08), Color(0.2, 0.19, 0.18), self)
			_pestillo.name = "Pestillo"
		"cubo":
			_plataforma = _montar_cubo()
		_:
			_plataforma = _montar_plataforma()
	if tipo == "balanza" and otra.x > -9999:
		var b := Node3D.new()
		b.name = "PlatilloB"
		add_child(b)
		var o: Vector3 = Terreno3D.centro_de(otra, Terreno3D.y_pies(otra)) - global_position
		_montar_horca(o, lado)
		_plataforma_b = _montar_plataforma()
		_plataforma_b.position = o
	set_process(true)


## Lo llama Puzle3D cuando ya están todas las piezas y las reglas: busca la reja que levanta (reglas `cuando=<yo>…`) y quién lo suelta o lo llena
## (reglas `hace=<yo>.soltar|llenar`).
func enlazar(pz: Object) -> void:
	for r in pz.call("reglas"):
		var rr: Dictionary = r
		var mio: bool = String(rr.get("cuando_id", "")) == String(name)
		for a in (rr.get("acciones", []) as Array):
			var ad: Dictionary = a
			var obj: Object = pz.call("pieza", String(ad.get("id", "")))
			if obj == null or not is_instance_valid(obj.get("nodo")):
				continue
			var nodo: Node = obj.get("nodo")
			if mio and String(obj.get("tipo")) == "puerta" and not _objetivos.has(nodo):
				_objetivos.append(nodo)
				nodo.set("colgada", true)
			if String(ad.get("id", "")) == String(name) and ["soltar", "llenar"].has(String(ad.get("accion", ""))):
				var f: Object = pz.call("pieza", String(rr.get("cuando_id", "")))
				if f != null and is_instance_valid(f.get("nodo")) and not _fuentes.has(f.get("nodo")):
					_fuentes.append(f.get("nodo"))
	_montado = true
	_dibujar()


# ---------------------------------------------------------------------------------------------------------------------------------------
#  Acciones
# ---------------------------------------------------------------------------------------------------------------------------------------

func soltar() -> void:
	if tipo != "contrapeso" or suelto:
		return
	suelto = true
	Sfx.play(self, "mecanismo_asienta")
	if _pestillo != null:
		var tw: Tween = create_tween()
		tw.tween_property(_pestillo, "rotation:z", 1.3, 0.15).set_trans(Tween.TRANS_BACK)


func llenar() -> void:
	if tipo != "cubo" or rota_ya:
		return
	_t_agua = T_LLENA


func quemar() -> void:
	arder()


# ---------------------------------------------------------------------------------------------------------------------------------------
#  Lo que arde (como Cuerda3D)
# ---------------------------------------------------------------------------------------------------------------------------------------

var is_lit: bool = false

func can_burn() -> bool:
	return arde and _arde_t < 0.0 and not rota_ya and not (tipo == "contrapeso" and suelto)


func ignite(_desde: Vector3 = Vector3.INF) -> void:
	arder()


func arder() -> void:
	if not can_burn():
		return
	_arde_t = 0.0
	is_lit = true
	_mat_cuerda.albedo_color = COLOR_ARDE
	_mat_cuerda.emission_enabled = true
	_mat_cuerda.emission = COLOR_ARDE
	_mat_cuerda.emission_energy_multiplier = 1.5
	_luz = OmniLight3D.new()
	_luz.light_color = Color(1.0, 0.6, 0.3)
	_luz.light_energy = 1.0
	_luz.omni_range = 3.0
	_luz.position = lado * 0.6 + Vector3(0.0, 1.0 if tipo == "contrapeso" else Y_POLEA - 0.4, 0.0)
	add_child(_luz)


func on_spell_hit(rune_data: RuneData, _direccion: Vector3 = Vector3.ZERO, hechizo: Hechizo = null) -> void:
	if rune_data == null:
		return
	var m: Dictionary = Materia.de(hechizo if hechizo != null else rune_data)
	if Materia.calienta(m) or Materia.conduce(m):
		arder()
	elif (Materia.riega(m) or Materia.enfria(m)) and _arde_t >= 0.0:
		_apagar()


func spell_reacts(rune_data: RuneData, _direccion: Vector3 = Vector3.ZERO, hechizo: Hechizo = null) -> bool:
	if rune_data == null:
		return false
	var m: Dictionary = Materia.de(hechizo if hechizo != null else rune_data)
	if Materia.calienta(m) or Materia.conduce(m):
		return can_burn()
	return (Materia.riega(m) or Materia.enfria(m)) and _arde_t >= 0.0


func carried_element() -> RuneData:
	return null


func nivel_altura() -> int:
	return 1


func punto_activacion() -> Vector3:
	return to_global(lado * 0.6 + Vector3(0.0, 1.2, 0.0))


func _apagar() -> void:
	_arde_t = -1.0
	is_lit = false
	_mat_cuerda.albedo_color = COLOR_CUERDA
	_mat_cuerda.emission_enabled = false
	if _luz != null:
		_luz.queue_free()
		_luz = null


func _romper() -> void:
	_apagar()
	if tipo == "contrapeso":
		suelto = true                        # se quema la retención: el peso cae y tira
		if _pestillo != null:
			_pestillo.visible = false
		return
	rota_ya = true                           # se quema la cuerda de la que cuelga: cae al suelo y la reja baja
	_mat_cuerda.albedo_color = Color(0.2, 0.17, 0.15)
	rota.emit()
	if tirando:
		tirando = false
		suelta.emit()


# ---------------------------------------------------------------------------------------------------------------------------------------
#  Física
# ---------------------------------------------------------------------------------------------------------------------------------------

## Lo que pesa lo que hay en una casilla: lo del grupo `peso` (`peso_valor`; roca pequeña 1, mediana 2, bloque 3) y la tierra de un hechizo
## (1), como la placa de peso (Pulsador3D.peso_en_casilla).
func peso_en(c: Vector2i) -> float:
	if not is_inside_tree():
		return 0.0
	var total: float = 0.0
	var tierra: bool = false
	for n in get_tree().get_nodes_in_group("peso"):
		if n is Node3D and is_instance_valid(n) and Terreno3D.celda_de((n as Node3D).global_position) == c:
			total += float(n.get("peso_valor")) if n.get("peso_valor") != null else 1.0
			tierra = tierra or String(n.name).begins_with("PlataformaTierra") or String(n.name).begins_with("BloqueTierra")
	if not tierra:
		for grupo in ["spellcaster", "player"]:
			var lanz: Node = get_tree().get_first_node_in_group(grupo)
			if lanz != null and lanz.has_method("hay_tierra_en"):
				if bool(lanz.call("hay_tierra_en", c)):
					total += 1.0
				break
	return total


func _process(delta: float) -> void:
	if _arde_t >= 0.0:
		_arde_t += delta
		if _luz != null:
			_luz.light_energy = 0.8 + 0.4 * absf(sin(_arde_t * 18.0))
		if _arde_t >= T_ARDE:
			_romper()
	# agua del cubo
	if tipo == "cubo":
		if _t_agua > 0.0:
			nivel_agua = minf(1.0, nivel_agua + delta / T_LLENA)
			_t_agua = maxf(0.0, _t_agua - delta)
			if _t_agua <= 0.0 and gotea > 0.0:
				_t_agua = -gotea
		elif _t_agua < 0.0:
			# gotea al ritmo que hace que pase de lleno a `pide` en `gotea` s (lo que la reja está abierta) y sigue hasta vaciarse
			var ritmo: float = maxf(1.0 - pide / maxf(agua_peso, 0.01), 0.05) / gotea
			nivel_agua = maxf(0.0, nivel_agua - delta * ritmo)
			if nivel_agua <= 0.0:
				_t_agua = 0.0
	# objetivo y movimiento
	var antes: float = bajada
	var objetivo: float = bajada
	match tipo:
		"contrapeso":
			objetivo = 1.0 if suelto else 0.0
		"balanza":
			carga = peso_en(celda)
			carga_otra = peso_en(otra)
			objetivo = 1.0 if carga > carga_otra else (0.0 if carga < carga_otra else 0.5)
		_:
			carga = peso_en(celda) + (nivel_agua * agua_peso if tipo == "cubo" else 0.0)
			objetivo = 1.0 if carga >= pide - 0.001 else 0.0
	if rota_ya:
		objetivo = 1.0                       # sin cuerda, la plataforma cae al suelo
	var g: float = G_CAE if tipo == "contrapeso" else (G_BAJA if objetivo > bajada else G_SUBE)
	if absf(objetivo - bajada) > 0.001 or absf(_v) > 0.001:
		_v += signf(objetivo - bajada) * g * delta
		_v *= 0.985
		var nuevo: float = bajada + _v * delta
		if (nuevo - objetivo) * (bajada - objetivo) <= 0.0:   # ha pasado el objetivo
			nuevo = objetivo
			_v = -_v * REBOTE if absf(_v) > 0.6 and (objetivo == 0.0 or objetivo == 1.0) else 0.0
			if objetivo == 1.0 and antes < 1.0 and absf(_v) > 0.0:
				Sfx.play(self, "placa_hunde")
		bajada = clampf(nuevo, 0.0, 1.0)
	# señales
	if not rota_ya:
		if not tirando and bajada >= 0.98:
			tirando = true
			tira.emit()
		elif tirando and bajada < 0.6:
			tirando = false
			suelta.emit()
	# la reja sube con el peso
	for o in _objetivos:
		if is_instance_valid(o) and o.has_method("altura_colgada"):
			o.call("altura_colgada", 0.0 if rota_ya else bajada)
	_llevar_encima(celda, _alto_plataforma(bajada))
	if tipo == "balanza":
		_llevar_encima(otra, _alto_plataforma(1.0 - bajada))
	if absf(bajada - antes) > 0.0001 or not _montado or tipo == "cubo" or _arde_t >= 0.0 or rota_ya:
		_dibujar()
		_montado = true


func _alto_plataforma(b: float) -> float:
	if rota_ya:
		return 0.0
	return lerpf(H_ARRIBA, H_ABAJO, b)


## Las rocas y la tierra que hay en la casilla suben y bajan con la plataforma (mientras no se estén moviendo).
func _llevar_encima(c: Vector2i, h: float) -> void:
	if tipo == "contrapeso" or not is_inside_tree():
		return
	var suelo: float = Terreno3D.y_pies(c)
	for n in get_tree().get_nodes_in_group("peso"):
		if not (n is Node3D) or not is_instance_valid(n):
			continue
		var n3: Node3D = n
		var en_celda: bool = Terreno3D.celda_de(n3.global_position) == c
		if not en_celda:
			continue
		if bool(n3.get("moviendo")) if n3.get("moviendo") != null else false:
			continue
		if not _encima.has(n3):
			_encima[n3] = clampf(n3.global_position.y - suelo, 0.0, 0.5)
		n3.global_position.y = suelo + h + float(_encima[n3])
	for k in _encima.keys():
		if not is_instance_valid(k):
			_encima.erase(k)


# ---------------------------------------------------------------------------------------------------------------------------------------
#  Dibujo
# ---------------------------------------------------------------------------------------------------------------------------------------

func _caja(tam: Vector3, color: Color, padre: Node) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = tam
	m.mesh = b
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 0.9
	m.material_override = mat
	padre.add_child(m)
	return m


## Poste de madera junto a la casilla con un brazo que llega encima del centro y una polea de hierro.
func _montar_horca(o: Vector3, l: Vector3) -> void:
	var base: Vector3 = o + l * (Terreno3D.casilla * 0.42)
	var poste := _caja(Vector3(0.2, Y_POLEA + 0.25, 0.2), Color(0.42, 0.3, 0.19), self)
	poste.position = base + Vector3(0.0, (Y_POLEA + 0.25) * 0.5, 0.0)
	var largo: float = Terreno3D.casilla * 0.42 + 0.1
	var brazo := _caja(Vector3(0.16, 0.16, 0.16) + l.abs() * (largo - 0.16), Color(0.42, 0.3, 0.19), self)
	brazo.position = base - l * (largo * 0.5 - 0.05) + Vector3(0.0, Y_POLEA + 0.2, 0.0)
	var tornapunta := _caja(Vector3(0.1, 0.1, 0.1) + l.abs() * 0.5, Color(0.38, 0.27, 0.17), self)
	tornapunta.position = base - l * 0.25 + Vector3(0.0, Y_POLEA - 0.1, 0.0)
	_poner_polea(o + Vector3(0.0, Y_POLEA, 0.0), l)
	# pie del poste
	var pie := _caja(Vector3(0.42, 0.12, 0.42), Color(0.35, 0.33, 0.31), self)
	pie.position = base + Vector3(0.0, 0.06, 0.0)


func _poner_polea(p: Vector3, eje_hacia: Vector3) -> MeshInstance3D:
	var r := MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.top_radius = R_POLEA
	c.bottom_radius = R_POLEA
	c.height = 0.07
	c.radial_segments = 14
	r.mesh = c
	r.material_override = _mat_hierro
	add_child(r)
	r.position = p
	# el eje de la rueda va perpendicular a la cuerda: la cuerda corre en el plano vertical que contiene `eje_hacia`
	var eje: Vector3 = Vector3.UP.cross(eje_hacia).normalized() if eje_hacia.length() > 0.01 else Vector3.RIGHT
	r.basis = _basis_eje(eje)
	r.set_meta("eje", eje)
	_ruedas.append(r)
	return r


static func _basis_eje(eje: Vector3) -> Basis:
	# CylinderMesh tiene el eje en Y: se gira Y -> eje
	var y: Vector3 = eje.normalized()
	var x: Vector3 = Vector3.UP.cross(y)
	if x.length() < 0.01:
		x = Vector3.RIGHT
	x = x.normalized()
	var z: Vector3 = x.cross(y).normalized()
	return Basis(x, y, z)


func _montar_plataforma() -> Node3D:
	var p := Node3D.new()
	p.name = "Plataforma"
	add_child(p)
	var ancho: float = Terreno3D.casilla * 0.62
	for i in range(5):
		var tabla := _caja(Vector3(ancho / 5.0 - 0.03, 0.08, ancho), Color(0.48, 0.34, 0.2).darkened(0.08 * float(i % 2)), p)
		tabla.position = Vector3(-ancho * 0.5 + ancho * (float(i) + 0.5) / 5.0, 0.0, 0.0)
	for z in [-ancho * 0.42, ancho * 0.42]:
		var trav := _caja(Vector3(ancho, 0.07, 0.1), Color(0.36, 0.25, 0.15), p)
		trav.position = Vector3(0.0, -0.075, z)
	var anilla := MeshInstance3D.new()
	var t := TorusMesh.new()
	t.inner_radius = 0.05
	t.outer_radius = 0.09
	anilla.mesh = t
	anilla.material_override = _mat_hierro
	anilla.position = Vector3(0.0, 1.0, 0.0)
	anilla.rotation.x = PI * 0.5
	p.add_child(anilla)
	return p


func _montar_cubo() -> Node3D:
	var p := Node3D.new()
	p.name = "Cubo"
	add_child(p)
	var r: float = 0.55
	var alto: float = 0.75
	# duelas de madera alrededor (un cubo abierto), dos aros de hierro y el fondo
	var n: int = 14
	for i in range(n):
		var a: float = TAU * float(i) / float(n)
		var d := _caja(Vector3(2.0 * PI * r / float(n) - 0.015, alto, 0.06), Color(0.46, 0.32, 0.19).darkened(0.06 * float(i % 2)), p)
		d.position = Vector3(cos(a) * r, alto * 0.5, sin(a) * r)
		d.rotation.y = -a + PI * 0.5
	var fondo := _caja(Vector3(r * 1.9, 0.06, r * 1.9), Color(0.3, 0.21, 0.13), p)
	fondo.position = Vector3(0.0, 0.03, 0.0)
	for y in [0.15, alto - 0.12]:
		var aro := MeshInstance3D.new()
		var t := TorusMesh.new()
		t.inner_radius = r + 0.01
		t.outer_radius = r + 0.06
		aro.mesh = t
		aro.material_override = _mat_hierro
		aro.position = Vector3(0.0, y, 0.0)
		p.add_child(aro)
	_agua = MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.top_radius = r - 0.03
	c.bottom_radius = r - 0.03
	c.height = 1.0
	_agua.mesh = c
	var liq: Material = AcueductoMeshy.material_agua()          # el agua aprobada (decisión de Pablo: nunca un azul propio)
	_agua.material_override = liq
	_agua.visible = false
	p.add_child(_agua)
	var asa := MeshInstance3D.new()
	var ta := TorusMesh.new()
	ta.inner_radius = r - 0.02
	ta.outer_radius = r + 0.02
	asa.mesh = ta
	asa.material_override = _mat_hierro
	asa.rotation.z = PI * 0.5
	asa.position = Vector3(0.0, alto, 0.0)
	asa.scale = Vector3(1.0, 1.0, 1.0)
	p.add_child(asa)
	_chorro = MeshInstance3D.new()
	var cc := CylinderMesh.new()
	cc.top_radius = 0.05
	cc.bottom_radius = 0.07
	cc.height = 1.0
	_chorro.mesh = cc
	_chorro.material_override = liq
	_chorro.visible = false
	add_child(_chorro)
	return p


## Rehace la posición de la plataforma o la piedra, las cuerdas, las ruedas y la reja.
func _dibujar() -> void:
	var lineas: Array = []                   # cada una: Array de Vector3 locales
	var polea: Vector3 = Vector3(0.0, Y_POLEA, 0.0)
	var h: float = _alto_plataforma(bajada)
	var gancho: Vector3
	match tipo:
		"contrapeso":
			var y_piedra: float = lerpf(1.95, 0.36, bajada)
			_piedra.position = Vector3(0.0, y_piedra, 0.0)
			gancho = Vector3(0.0, y_piedra + 0.31, 0.0)
			lineas.append([polea + Vector3(0.0, -R_POLEA, 0.0), gancho])
			# retención: de debajo de la piedra al pestillo del pie del poste
			var pie: Vector3 = lado * (Terreno3D.casilla * 0.42 - 0.14) + Vector3(0.0, 0.45, 0.0)
			if _pestillo != null:
				_pestillo.position = pie
			if not suelto:
				lineas.append([Vector3(0.0, y_piedra - 0.31, 0.0), pie + Vector3(0.0, 0.1, 0.0)])
			else:
				# el cabo quemado o suelto cuelga de la piedra
				lineas.append([Vector3(0.0, y_piedra - 0.31, 0.0), Vector3(0.05, maxf(y_piedra - 0.75, 0.05), 0.04)])
		"cubo":
			_plataforma.position = Vector3(0.0, h, 0.0)
			gancho = Vector3(0.0, h + 0.75, 0.0)
			if not rota_ya:
				lineas.append([polea + Vector3(0.0, -R_POLEA, 0.0), gancho])
			if _agua != null:
				_agua.visible = nivel_agua > 0.01
				_agua.scale = Vector3(1.0, maxf(nivel_agua * 0.62, 0.001), 1.0)
				_agua.position = Vector3(0.0, 0.06 + nivel_agua * 0.31, 0.0)
			_poner_chorro_cubo(h)
		_:
			_plataforma.position = Vector3(0.0, h, 0.0)
			var ancho: float = Terreno3D.casilla * 0.62 * 0.5 - 0.06
			gancho = Vector3(0.0, h + 1.0, 0.0)
			for e in [Vector3(-ancho, 0.04, -ancho), Vector3(ancho, 0.04, -ancho), Vector3(ancho, 0.04, ancho), Vector3(-ancho, 0.04, ancho)]:
				lineas.append([Vector3(0.0, h, 0.0) + e, gancho])
			if not rota_ya:
				lineas.append([polea + Vector3(0.0, -R_POLEA, 0.0), gancho + Vector3(0.0, 0.09, 0.0)])
			if tipo == "balanza" and _plataforma_b != null:
				var hb: float = _alto_plataforma(1.0 - bajada)
				var ob: Vector3 = _plataforma_b.position
				ob.y = hb
				_plataforma_b.position = ob
				var gb: Vector3 = ob + Vector3(0.0, 1.0, 0.0)
				for e in [Vector3(-ancho, 0.04, -ancho), Vector3(ancho, 0.04, -ancho), Vector3(ancho, 0.04, ancho), Vector3(-ancho, 0.04, ancho)]:
					lineas.append([ob + e, gb])
				var pb: Vector3 = Vector3(ob.x, Y_POLEA, ob.z)
				lineas.append([pb + Vector3(0.0, -R_POLEA, 0.0), gb + Vector3(0.0, 0.09, 0.0)])
				lineas.append([polea + Vector3(0.0, R_POLEA, 0.0), pb + Vector3(0.0, R_POLEA, 0.0)])     # por encima, de polea a polea
	# a cada reja: de la polea de aquí a una polea en la pared encima de la reja, y baja a la hoja
	if not rota_ya:
		for o in _objetivos:
			if not is_instance_valid(o):
				continue
			var pr: Vector3 = to_local((o as Node3D).global_position) + Vector3(0.0, ALTO_HOJA + SUBE_REJA + 0.45, 0.0)
			var hoja: Vector3 = to_local((o as Node3D).global_position) + Vector3(0.0, ALTO_HOJA + SUBE_REJA * bajada, 0.0)
			lineas.append([polea + Vector3(0.0, R_POLEA, 0.0), pr + Vector3(0.0, R_POLEA, 0.0)])
			lineas.append([pr + Vector3(0.0, -R_POLEA, 0.0), hoja])
			_polea_pared(o as Node3D, pr)
	# a quien lo suelta (una placa): una cuerda por el aire del pestillo a un poste junto a la placa
	if tipo == "contrapeso":
		for f in _fuentes:
			if not is_instance_valid(f):
				continue
			var pf: Vector3 = to_local((f as Node3D).global_position)
			var hacia: Vector3 = Vector3(-pf.x, 0.0, -pf.z).normalized()       # de la placa hacia el contrapeso
			var arriba_f: Vector3 = pf + hacia * (Terreno3D.casilla * 0.45) + Vector3(0.0, 1.5, 0.0)   # poste en el borde de la placa
			var arriba_p: Vector3 = lado * (Terreno3D.casilla * 0.42) + Vector3(0.0, 1.5, 0.0)
			lineas.append([pf + hacia * 0.35 + Vector3(0.0, 0.18, 0.0), arriba_f])
			lineas.append([arriba_f, arriba_p])
			lineas.append([arriba_p, lado * (Terreno3D.casilla * 0.42 - 0.14) + Vector3(0.0, 0.6, 0.0)])
			_poste_fuente(f as Node3D, arriba_f)
	_ultimo = lineas
	_cuerdas.mesh = _tubos(lineas)
	# las ruedas giran lo que corre la cuerda
	for r in _ruedas:
		(r as MeshInstance3D).basis = _basis_eje(r.get_meta("eje")) * Basis(Vector3.UP, bajada * SUBE_REJA / R_POLEA)


var _poleas_pared: Dictionary = {}
var _postes_fuente: Dictionary = {}


func _polea_pared(o: Node3D, p: Vector3) -> void:
	if _poleas_pared.has(o):
		return
	var hacia: Vector3 = (Vector3(p.x, 0.0, p.z)).normalized()
	var r := _poner_polea(p, hacia)
	_poleas_pared[o] = r
	var soporte := _caja(Vector3(0.12, 0.5, 0.12), Color(0.2, 0.19, 0.18), self)
	soporte.position = p + Vector3(0.0, 0.3, 0.0)


func _poste_fuente(f: Node3D, p: Vector3) -> void:
	if _postes_fuente.has(f):
		return
	var poste := _caja(Vector3(0.12, p.y + 0.1, 0.12), Color(0.42, 0.3, 0.19), self)
	poste.position = Vector3(p.x, (p.y + 0.1) * 0.5, p.z)
	_postes_fuente[f] = poste
	_poner_polea(p, Vector3(p.x, 0.0, p.z).normalized() * -1.0)


func _poner_chorro_cubo(h: float) -> void:
	if _chorro == null:
		return
	var llenando: bool = _t_agua > 0.0 and not _fuentes.is_empty() and is_instance_valid(_fuentes[0])
	_chorro.visible = llenando
	if not llenando:
		return
	var desde: Vector3 = to_local((_fuentes[0] as Node3D).global_position) + Vector3(0.0, 0.9, 0.0)
	desde = desde.lerp(Vector3(0.0, desde.y, 0.0), 0.55)
	var hasta: Vector3 = Vector3(0.0, h + 0.1 + nivel_agua * 0.6, 0.0)
	var d: Vector3 = hasta - desde
	_chorro.position = (desde + hasta) * 0.5
	_chorro.basis = _basis_eje(d) * Basis.from_scale(Vector3(1.0, d.length(), 1.0))


## Todas las cuerdas en una sola malla: tubos de 8 lados por cada tramo recto (las cuerdas con peso van tensas: rectas).
func _tubos(lineas: Array) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var lados: int = 8
	for l in lineas:
		var a: Vector3 = l[0]
		var b: Vector3 = l[1]
		var d: Vector3 = b - a
		if d.length() < 0.01:
			continue
		var y: Vector3 = d.normalized()
		var x: Vector3 = y.cross(Vector3.UP)
		if x.length() < 0.01:
			x = y.cross(Vector3.RIGHT)
		x = x.normalized()
		var z: Vector3 = x.cross(y).normalized()
		for i in range(lados):
			var a0: float = TAU * float(i) / float(lados)
			var a1: float = TAU * float(i + 1) / float(lados)
			var n0: Vector3 = x * cos(a0) + z * sin(a0)
			var n1: Vector3 = x * cos(a1) + z * sin(a1)
			for v in [[a, n0], [b, n0], [b, n1], [a, n0], [b, n1], [a, n1]]:
				st.set_normal(v[1])
				st.add_vertex((v[0] as Vector3) + (v[1] as Vector3) * R_CUERDA)
	var m: ArrayMesh = st.commit()
	return m


## Las cuerdas de ahora (para las pruebas): pares [a, b] en coordenadas globales.
func cuerdas_globales() -> Array:
	var r: Array = []
	for l in _ultimo:
		r.append([to_global(l[0]), to_global(l[1])])
	return r
