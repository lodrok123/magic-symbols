extends Node3D

## MODO «CHAMÁN Y DRUIDA» del laboratorio de VFX (27/12/2026). No es un laboratorio: es un modo de LabVfxComparativa3D (Ctrl+B lo pone y lo quita), como la galería de «bloques».
## Con el modo puesto:
##   1 seta: brotar · 2 hinchar y exhalar · 3 arder · 4 mojar (otra vez: secar) · 5 marchitar
##   6 dardo · 7 impacto de la bola (con la nube) · 8 polvo de pasos · 9 llama del bastón (sí / no)
##   0 cura sobre un goblin · Q sello y onda de hojas · R sello roto · T escudo de hojas de hoy (golpe, roto) · Y escudo de burbuja (variante) · U aviso de anillos
##   C cámara y X limpiar son las del laboratorio. H oculta el panel.
## Capturas: herramientas/captura_vfx_chaman_druida.gd.

const NOMBRE: String = "ModoChamanDruida"

var _lab: Node3D = null
var _seta: SetaVenenoVfx = null
var _t_hincha: float = -1.0
var _goblin: Node3D = null
var _llama: Node3D = null
var _dardo: DardoVeneno = null
var _t_dardo: float = 0.0
var _runa: RunaSuelo3D = null
var _t_runa: float = -1.0
var _runa_rota: bool = false
var _barrera: NaturalezaBarreraToy = null
var _burbuja: EscudoBurbujaVfx = null
var _corre: float = -1.0
var _t_paso: float = 0.0


static func alternar(lab: Node3D) -> Node:
	var m: Node = lab.get_node_or_null(NOMBRE)
	if m != null:
		m.call("quitar")
		return null
	m = (load("res://laboratorios/lab_chaman_druida.gd") as GDScript).new()
	m.name = NOMBRE
	m.set("_lab", lab)
	lab.add_child(m)
	return m


static func de(lab: Node3D) -> Node:
	var m: Node = lab.get_node_or_null(NOMBRE)
	return null if m == null or m.is_queued_for_deletion() else m


static func texto(lab: Node3D) -> String:
	var s: String = "\nCtrl+B modo CHAMÁN Y DRUIDA"
	if de(lab) != null:
		s += " (PUESTO): 1 brotar · 2 hinchar+exhalar · 3 arder · 4 mojar/secar · 5 marchitar · 6 dardo · 7 impacto · 8 polvo · 9 llama del bastón · 0 cura · Q sello y hojas · R sello roto · T escudo de hoy · Y burbuja · U aviso de anillos"
	return s


func quitar() -> void:
	_lab.call("limpiar")
	queue_free()


func _frente(d: float = 2.0) -> Vector3:
	var pj: Node3D = _lab.get("_pj")
	var dir: Vector3 = _lab.get("_dir")
	return pj.global_position + Vector3(dir.x, 0, dir.z).normalized() * d


func _efectos() -> Node3D:
	return _lab.get("_efectos")


func _mirar(n: Node3D) -> void:
	_lab.set("ultimo_efecto", n)


## El goblin de muestra (para la cura y los escudos): se crea una vez en los efectos del lab (X lo quita).
func _muneco() -> Node3D:
	if _goblin != null and is_instance_valid(_goblin) and not _goblin.is_queued_for_deletion():
		return _goblin
	var p := Pj3D.new()
	p.name = "GoblinMuestra"
	_efectos().add_child(p)
	p.position = _frente(2.0) + Vector3(1.1, 0, 0)
	if p.cargar("goblin_warrior_chibi"):
		p.set_alto(0.95)
		if p._arbol != null:
			p._arbol.active = false
		if p._ap != null:
			p._ap.active = true
			var c: String = p.clip_de("idle")
			if c != "":
				p._ap.play(c)
	_goblin = p
	return p


func _la_seta() -> SetaVenenoVfx:
	if _seta == null or not is_instance_valid(_seta) or _seta.is_queued_for_deletion() or _seta.estado_actual in ["desmoronando", "marchita"]:
		_seta = SetaVenenoVfx.new()
		_efectos().add_child(_seta)
		_seta.position = _frente(2.0)
		_seta.montar(0.9)
	_mirar(_seta)
	return _seta


func _sello() -> RunaSuelo3D:
	var c: Vector3 = _frente(2.2)
	var r: RunaSuelo3D = RunaSuelo3D.crear(_efectos(), c, 0.0, 0.95, 0.55)
	for k in 41:
		var a: float = float(k) / 40.0 * TAU
		r.punta_mundo(c + Vector3(cos(a), 0, sin(a)) * 0.55, true)
	r.punta_mundo(c, false)
	var v: Array = [Vector3(0, 0, 0.4), Vector3(0.4, 0, 0), Vector3(0, 0, -0.4), Vector3(-0.4, 0, 0), Vector3(0, 0, 0.4)]
	for k in 4:
		for j in 9:
			r.punta_mundo(c + (v[k] as Vector3).lerp(v[k + 1], float(j) / 8.0), true)
	_mirar(r)
	return r


## Devuelve true si la tecla es del modo.
func tecla(ev: InputEventKey) -> bool:
	match ev.keycode:
		KEY_1: _la_seta().brotar()
		KEY_2:
			_la_seta()
			_t_hincha = 0.0
		KEY_3: _la_seta().arder(3.0)
		KEY_4:
			var s: SetaVenenoVfx = _la_seta()
			if s.estado_actual == "mojada":
				s.secar()
			else:
				s.mojar(8.0)
		KEY_5: _la_seta().marchitar()
		KEY_6:
			_dardo = DardoVeneno.crear(_efectos())
			_dardo.global_position = _frente(0.8) + Vector3(0, 0.65, 0)
			_dardo.apuntar(_frente(2.0) - _frente(1.0))
			_t_dardo = 0.0
		KEY_7:
			var p: Vector3 = _frente(2.5)
			ImpactoVeneno.crear(_efectos(), p, 1.0)
			var n := NubeVenenoVfx.new()
			_efectos().add_child(n)
			n.global_position = p
			n.montar(1.3)
			n.set_meta("t_lab", 0.0)
		KEY_8:
			_corre = 0.0
			_t_paso = 1.0
		KEY_9:
			if _llama != null and is_instance_valid(_llama):
				_llama.queue_free()
				_llama = null
			else:
				_llama = LlamaOrbeDruida.crear(_efectos())
				_llama.global_position = _frente(1.6) + Vector3(0, 0.85, 0)
				_mirar(_llama)
		KEY_0: _mirar(CuraVfx.crear(_efectos(), _muneco(), 0.95))
		KEY_Q:
			_runa = _sello()
			_runa_rota = false
			_t_runa = 0.0
		KEY_R:
			_runa = _sello()
			_runa_rota = true
			_t_runa = 0.0
		KEY_T:
			var m: Node3D = _muneco()
			if _barrera == null or not is_instance_valid(_barrera) or _barrera.estado != "activo":
				_barrera = NaturalezaBarreraToy.new()
				_efectos().add_child(_barrera)
				_barrera.global_position = m.global_position
				_barrera.montar(0.95)
			elif _barrera.golpes_recibidos() == 0:
				_barrera.golpe()
				_barrera.poner_vida(0.5)
			else:
				_barrera.romper("golpes")
			_mirar(_barrera)
		KEY_Y:
			var m2: Node3D = _muneco()
			if _burbuja == null or not is_instance_valid(_burbuja) or _burbuja.estado != "activo":
				_burbuja = EscudoBurbujaVfx.new()
				_efectos().add_child(_burbuja)
				_burbuja.global_position = m2.global_position
				_burbuja.montar(0.95)
			elif _burbuja.golpes_recibidos() == 0:
				_burbuja.golpe()
				_burbuja.poner_vida(0.5)
			else:
				_burbuja.romper("fuego")
			_mirar(_burbuja)
		KEY_U: _mirar(AvisoAnillosVeneno.crear(_efectos(), _frente(2.2), 0.9, 1.2))
		_:
			return false
	return true


func _process(delta: float) -> void:
	if _t_hincha >= 0.0 and _seta != null and is_instance_valid(_seta):
		_t_hincha += delta
		if _t_hincha < 1.0:
			_seta.hinchar(_t_hincha / 0.8)
		else:
			_seta.exhalar()
			_t_hincha = -1.0
	if _dardo != null and is_instance_valid(_dardo) and _dardo.viva:
		_t_dardo += delta
		var dir: Vector3 = -_dardo.global_basis.z
		_dardo.global_position += dir * 7.0 * delta
		if _t_dardo > 0.6:
			_dardo.impactar(_dardo.global_position)
	if _t_runa >= 0.0 and _runa != null and is_instance_valid(_runa):
		_t_runa += delta
		if _t_runa > 0.6:
			_t_runa = -1.0
			if _runa_rota:
				_runa.cancelar(_runa.global_position + Vector3(0.2, 0.7, 0.1))
			else:
				_runa.activar()
	if _corre >= 0.0:
		_corre += delta
		_t_paso += delta
		if _t_paso >= 0.22:
			_t_paso = 0.0
			var p: Vector3 = _frente(2.0) + Vector3(-1.2 + _corre * 1.8, 0, 0)
			PolvoPasos.soltar(_efectos(), p, Vector3.RIGHT)
		if _corre > 1.2:
			_corre = -1.0
	for n in _efectos().get_children():
		if n is NubeVenenoVfx and n.has_meta("t_lab"):
			var t: float = float(n.get_meta("t_lab")) + delta
			n.set_meta("t_lab", t)
			(n as NubeVenenoVfx).avanzar(delta, (n as Node3D).global_position, t, 6.0 - t, 6.0, false, false)
			if t >= 6.0:
				n.queue_free()
