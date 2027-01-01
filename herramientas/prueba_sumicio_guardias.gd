extends SceneTree
## Tipi y Collo en la cancela de Monte Sumicio (31/12/2026, Pablo: «Tipi y Collo sustituyen al guarda»): están los dos y no hay «Guardia», se habla, la
## cancela se abre, Tipi llega a la Torre andando sin patinar y se para, y los tres estados guardados (primera vez, ya habló, ya admitida).
##   godot --headless --fixed-fps 30 --path . --script res://herramientas/prueba_sumicio_guardias.gd
## No toca las ranuras del jugador: guarda en user://prueba_sumicio_guardias/.

const ESCENA := "res://escenas/PruebaMonteSumicio.tscn"
const PLANTADO_MAX := 0.4      ## u/s: mediana de lo que resbala el dedo plantado (sin ajustar el clip resbalaba ~1 u/s)

var _fallos := 0
var _estado := 0
var _paso := 0
var _f := 0
var _toes: Array = []
var _resbalos: Array[float] = []
var _vel_cuerpo: Array[float] = []
var _antes: Vector3
var _vel_clip := 0.0


func _initialize() -> void:
	Partida.carpeta = "user://prueba_sumicio_guardias"
	_cargar()


func _ok(cond: bool, texto: String) -> void:
	print(("OK    " if cond else "FALLO ") + texto)
	if not cond:
		_fallos += 1


func _cargar() -> void:
	Flags.nuevo()
	Misiones.nuevo()
	if _estado == 1:
		Flags.i().poner(HiloDemo.F_GUARDIA_SUMICIO)
	elif _estado == 2:
		Flags.i().poner(HiloDemo.F_GUARDIA_SUMICIO)
		Flags.i().poner("montesumicio.torre.admitida")
	_paso = 0
	_f = 0
	change_scene_to_file(ESCENA)


func _visita() -> Node:
	return current_scene.get_node("Visita")


func _maq() -> Node3D:
	return current_scene.get_node("Maqueta")


func _poner(p: Vector3) -> void:
	var v := _visita()
	p.y = Terreno3D.y_pies(Terreno3D.celda_de(p))
	v._mid.position = p
	v._mid.pj.position = p


func _anim(n: Node3D) -> AnimationPlayer:
	return n.find_children("*", "AnimationPlayer", true, false)[0] as AnimationPlayer


## Los dos están a la vista, fuera del vano, mirando a quien sube y en su espera.
func _comprobar_puestos(etq: String) -> void:
	var v := _visita()
	var t := v.get_node_or_null("Tipi") as Node3D
	var c := v.get_node_or_null("Collo") as Node3D
	_ok(t != null and c != null and t.is_visible_in_tree() and c.is_visible_in_tree(), etq + " están Tipi y Collo")
	if t == null or c == null:
		return
	_ok(v.find_children("Guardia*", "", true, false).is_empty(), etq + " no queda ningún «Guardia»")
	var centro: float = _maq().guardia.global_position.x
	for n: Node3D in [t, c]:
		var lado := absf(n.global_position.x - centro)
		_ok(lado > _maq().PUERTA_ANCHO * 0.5 + 0.3 and lado < 2.6, "%s %s fuera del vano (a %.2f u del centro)" % [etq, n.name, lado])
		_ok((-n.global_basis.z).normalized().z > 0.9, "%s %s mira a quien sube" % [etq, n.name])
		_ok(absf(n.global_position.y - _maq().guardia.global_position.y) < 0.1, "%s %s en el suelo" % [etq, n.name])
	_ok(_anim(t).assigned_animation == &"Espera_Tipi" and _anim(c).assigned_animation == &"Espera_Collo", etq + " los dos en su espera")
	_ok((t.get_node("Nombre") as Label3D).text == "Tipi" and (c.get_node("Nombre") as Label3D).text == "Collo", etq + " rótulos con su nombre")


func _process(_d: float) -> bool:
	_f += 1
	if current_scene == null or current_scene.scene_file_path != ESCENA:
		_f = 0
		return false
	var v := current_scene.get_node_or_null("Visita")
	if v == null:
		return false
	match _paso:
		0:
			if _f < 60:
				return false
			_comprobar_puestos("%d." % _estado)
			if _estado == 0:
				_ok(not _maq().porton_abierto() and _maq().cancela_cierra(), "0. la cancela empieza cerrada")
				_poner(_maq().guardia.global_position + Vector3(0.0, 0.0, 1.0))
				_paso = 1
				_f = 0
			else:
				_ok(_maq().porton_abierto() and not _maq().cancela_cierra(), "%d. la cancela está abierta y no corta el paso" % _estado)
				_ok(int(v._fase) == (v.Fase.AUDIENCIA if _estado == 1 else v.Fase.LIBRE), "%d. fase %d" % [_estado, v._fase])
				_paso = 3
		1:
			if _f < 4:
				return false
			_ok(v._objetivo.text == "Sube a la cancela y habla con Tipi y Collo.", "0. objetivo: " + v._objetivo.text)
			_ok(v._pista.text == "[E] Hablar con Tipi y Collo", "0. pista: " + v._pista.text)
			_ok(v._interactuar() and v._dialogo.text == "Tipi · La Maestre te espera. Ve detrás de mí.", "0. habla Tipi: " + v._dialogo.text)
			_antes = v._guardia.position
			var sk := v._guardia.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
			_toes = [sk, sk.find_bone("mixamorig_LeftToeBase"), sk.find_bone("mixamorig_RightToeBase"), [], -1]
			_paso = 2
			_f = 0
		2:
			# Mid va detrás de Tipi.
			_poner(v._guardia.position + Vector3(0.0, 0.0, 1.6))
			_medir(v)
			if _f == 20:
				_ok(_maq().porton_abierto() and not _maq().cancela_cierra(), "0. la cancela se abre")
				_ok(v._objetivo.text == "Sigue a Tipi hasta la Torre Verde.", "0. objetivo: " + v._objetivo.text)
			if int(v._fase) == v.Fase.ESCOLTA:
				if _f > 6000:
					_ok(false, "0. Tipi no llega a la Torre")
					_paso = 3
				return false
			_ok(int(v._fase) == v.Fase.AUDIENCIA, "0. la escolta acaba en la audiencia")
			var puerta: Vector3 = v._puerta_torre.global_position
			var lejos := Vector2(v._guardia.position.x - puerta.x, v._guardia.position.z - puerta.z).length()
			_ok(lejos < 6.0, "0. Tipi llega a la Torre (a %.1f u de la puerta) en %.0f s" % [lejos, _f / 30.0])
			_ok(v._dialogo.text.begins_with("Tipi · "), "0. se despide Tipi: " + v._dialogo.text)
			_resbalos.sort()
			_vel_cuerpo.sort()
			var r: float = _resbalos[_resbalos.size() / 2]
			_ok(r < PLANTADO_MAX, "0. no patina: el dedo plantado resbala %.2f u/s con el cuerpo a %.2f (clip a x%.2f)" % [r, _vel_cuerpo[_vel_cuerpo.size() / 2], _vel_clip])
			_antes = v._guardia.position
			_paso = 4
			_f = 0
		4:
			if _f < 30:
				return false
			_ok(v._guardia.position.is_equal_approx(_antes) and _anim(v._guardia).current_animation == "Espera_Tipi", "0. se para y vuelve a su espera")
			var c := v.get_node("Collo") as Node3D
			_ok(c.global_position.distance_to(_maq().guardia.global_position + Vector3(v.PUESTO_GUARDIAS, 0.0, v.PASO_DELANTE)) < 0.05 and _anim(c).current_animation == "Espera_Collo", "0. Collo sigue en la puerta")
			_paso = 3
		3:
			_estado += 1
			if _estado > 2:
				print("FALLOS: %d" % _fallos)
				quit(1 if _fallos > 0 else 0)
				return true
			_cargar()
	return false


## Lo que se mueve en el mundo el dedo más bajo mientras sigue siendo el mismo, y lo que avanza el cuerpo.
func _medir(v: Node) -> void:
	if _anim(v._guardia).current_animation != "Walking" or int(v._fase) != v.Fase.ESCOLTA:
		_toes[4] = -1
		return
	_vel_clip = _anim(v._guardia).get_playing_speed()
	var sk: Skeleton3D = _toes[0]
	var p := [sk.global_transform * sk.get_bone_global_pose(_toes[1]).origin, sk.global_transform * sk.get_bone_global_pose(_toes[2]).origin]
	var bajo := 0 if p[0].y - v._guardia.position.y < p[1].y - v._guardia.position.y else 1
	if _toes[4] == bajo:
		var d: Vector3 = p[bajo] - (_toes[3] as Array)[bajo]
		_resbalos.append(Vector2(d.x, d.z).length() * 30.0)
		var a: Vector3 = v._guardia.position - _antes
		_vel_cuerpo.append(Vector2(a.x, a.z).length() * 30.0)
	_antes = v._guardia.position
	_toes[3] = p
	_toes[4] = bajo
