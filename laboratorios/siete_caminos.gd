extends "res://escenas/atajos_playtest.gd"

## Reglas experimentales de esta maqueta. Los siete mapas de campaña quedan independientes.
class Blanco extends Node3D:
	var muerto := false
	var objetivo: Node3D = null

	func on_spell_hit(runa: RuneData, dir := Vector3.ZERO, h: Hechizo = null) -> void:
		if not muerto:
			(get_parent() as Verraco3D).on_spell_hit(runa, dir, h)

	func retirar() -> void:
		muerto = true
		remove_from_group("combate3d")

var z: Puzle3D
var cubo: PesoColgante3D
var cabo: Cuerda3D
var corredor: Verraco3D
var escolta: Verraco3D
var campana: Node3D
var vuelta := 0.0
var calor := 0.0
var golpes := 0
var balsa: Balsa3D
var fase := 0.22
var espera := 0.0
var pasarela := Vector2i(-1,-1)
var regreso := false
var reserva := false
var amarre := false
var reten := 0.0
var objetivo_pozo: Label3D
var indicador_cubo: Label3D
var guia: Reactivo3D
var objetivo_agua: Node
var impacto := false
var embarcada := false
var frenada := false
var muelle: Vector2i
var indicacion: Label
var medio := false
var asc: PlataformaContrapeso3D
var roca: BloqueEmpujable3D
var en_viaje := false
var umbral := 1.0

func _process(delta: float) -> void:
	super(delta)
	if not is_instance_valid(z):
		var p := get_parent().get_node_or_null("Puzles") as Puzle3D
		if p == null or salas.size() < 7 or p.nodo("cats7_toma") == null or _jugador() == null:
			return
		z = p
		_montar()
	_puente()
	_relevo()
	_campana(delta)
	_fuga(delta)
	_ascensor()
	_navegar(delta)
	_indicar()

func _montar() -> void:
	Repertoire.unlock_sigil("posicion")
	Repertoire.unlock_sigil("permanencia")
	asc = z.nodo("cats6_asc")
	roca = z.nodo("cats6_roca")
	umbral = asc.pide
	guia = z.nodo("cats2_guia")
	cubo = z.nodo("cats5_cb")
	objetivo_agua = z.nodo("cats5_nivel")
	objetivo_pozo = _rotulo(cubo.celda + Vector2i(-3,-2), Color("9af8ff"))
	indicador_cubo = _rotulo(cubo.celda, Color("ffe6a5"))
	escolta = z.nodo("cats3_jabali")
	corredor = z.nodo("cats4_jabali")
	for v: Verraco3D in [escolta, corredor]:
		var blanco := Blanco.new()
		# Evita dos impactos de la misma descarga en la barda.
		v._cuerpo.collision_layer = 0
		v.add_child(blanco)
		blanco.add_to_group("combate3d")
		v.derrotado.connect(blanco.retirar)
	cabo = z.nodo("cats4_cabo")
	# El extremo está alto. Sólo lo alcanza el fuego transportado por la barda.
	cabo.collision_layer = 0
	cabo.remove_from_group(Reactivo3D.GRUPO_ARDE)
	cabo.position += Vector3(2 * Terreno3D.casilla, 2.1, 0)
	campana = Node3D.new()
	add_child(campana)
	campana.position = cabo.position
	_cilindro(campana, 0.24, 0.52, 0.62, 0.0, Color("d09937"))
	_cilindro(campana, 0.56, 0.56, 0.09, -0.3, Color("ffe696"))
	_cilindro(campana, 0.1, 0.13, 0.24, -0.43, Color("452f23"))
	muelle = z.nodo("cats7_toma").celda + Vector2i(3,0)
	balsa = Balsa3D.new()
	balsa.preparar([muelle + Vector2i.UP])
	add_child(balsa)
	balsa.set_physics_process(false)
	for c in [muelle, muelle + Vector2i(0,-6)]:
		var poste := Node3D.new()
		add_child(poste)
		poste.position = Terreno3D.centro_de(c, Terreno3D.y_pies(c))
		for lado in [-1,1]:
			var palo := Node3D.new()
			poste.add_child(palo)
			palo.position.x = lado * Terreno3D.casilla * 0.46
			_cilindro(palo, 0.105, 0.125, 0.8, 0.4, Color("623b24"))
			_cilindro(palo, 0.13, 0.13, 0.15, 0.76, Color("ffcd69"))
	indicacion = Label.new()
	_panel.get_parent().add_child(indicacion)
	indicacion.set_anchors_preset(Control.PRESET_CENTER_TOP)
	indicacion.grow_horizontal = Control.GROW_DIRECTION_BOTH
	indicacion.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	indicacion.position.y = 58
	indicacion.add_theme_font_size_override("font_size", 18)
	indicacion.add_theme_constant_override("outline_size",6)
	indicacion.add_theme_color_override("font_outline_color", Color("25201c"))
	indicacion.modulate = Color("fff0ca")

func _cilindro(p: Node3D, a: float, b: float, alto: float, y: float, color: Color) -> void:
	var m := CylinderMesh.new()
	m.top_radius = a
	m.bottom_radius = b
	m.height = alto
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	m.material = mat
	var item := MeshInstance3D.new()
	item.mesh = m
	item.position.y = y
	p.add_child(item)

func _rotulo(c: Vector2i, color: Color) -> Label3D:
	var l := Label3D.new()
	add_child(l)
	l.position = Terreno3D.centro_de(c, Terreno3D.y_pies(c) + 2.8)
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.modulate = color
	l.font_size = 34
	l.outline_size = 9
	l.pixel_size = 0.014
	return l

func _relevo() -> void:
	if not guia.is_lit:
		var lanz := get_tree().get_first_node_in_group("spellcaster") as Lanzador3D
		if lanz != null:
			for llama: Lanzador3D.ZonaV2 in lanz._zonas_v2:
				if is_instance_valid(llama) and llama.vida > 0.0 and llama.elemento == "fuego" and llama.has_meta("muro_geo") and llama.toca_muro(guia.global_position,0.25):
					guia.encender_llama()
					break
		if not guia.is_lit:
			return
	for id in ["cats2_izq","cats2_der"]:
		var destino := z.nodo(id) as Reactivo3D
		if not destino.is_lit and destino.global_position.distance_to(guia.global_position) < 1.15 * Terreno3D.casilla:
			destino.encender_llama()

func _physics_process(_dt: float) -> void:
	if not is_instance_valid(escolta) or escolta.fase != Verraco3D.Fase.EMBISTE:
		impacto = false
		return
	if impacto:
		return
	for enemigo in z.nodo("cats3_vg").vistos:
		if not is_instance_valid(enemigo) or enemigo.muerto or not enemigo.arquero:
			continue
		var d: Vector3 = enemigo.global_position - escolta.global_position
		if d.dot(escolta.dir) < 0 or d.length() > Verraco3D.RADIO_CUERPO + 0.85:
			continue
		impacto = true
		enemigo.recibir_golpe_cuerpo(escolta.dir, enemigo.vida_max * 1.25, 9.0)
		escolta._chocar("arquero", escolta.global_position)
		break

func _puente() -> void:
	if medio:
		return
	var a: bool = z.nodo("cats1_ca").rota_ya
	var b: bool = z.nodo("cats1_cb").rota_ya
	if a or b:
		medio = true
		var puente = z.nodo("cats1_puente")
		if a != b and puente.get("_tablero") != null:
			puente._tablero.rotation.x *= 0.73

func _campana(delta: float) -> void:
	if cabo.is_lit or cabo.rota_ya:
		campana.rotation.z = sin(Time.get_ticks_msec() * 0.011) * (0.55 if cabo.is_lit else 0.0)
		return
	if corredor.golpes_debilidad > golpes:
		calor = 1.4
	golpes = corredor.golpes_debilidad
	calor = maxf(calor - delta, 0)
	var d := corredor.global_position - campana.position
	if (calor > 0 or corredor.quemado_t > 0) and Vector2(d.x,d.z).length() < Terreno3D.casilla * 1.12:
		cabo.add_to_group(Reactivo3D.GRUPO_ARDE)
		cabo.arder()
	if corredor.fase == Verraco3D.Fase.ATURDIDO or corredor.sin_armadura:
		vuelta += delta
		if vuelta > 0.8:
			corredor.reiniciar()
			vuelta = 0
			calor = 0
			golpes = 0

func _fuga(delta: float) -> void:
	# La grieta está al 18 %. El caudal de un haz no la vence.
	if cubo.nivel_agua <= 0.18 or cubo.tirando:
		return
	var pierde := minf(cubo.nivel_agua - 0.18, delta * (1.0 + Hechizo.HAZ_CALOR_POR_GLIFO * 0.22) / cubo.chorro)
	cubo.nivel_agua -= pierde
	cubo.agua_goteada += pierde

# El trinquete retiene la tabla mientras se lleva la roca hasta el plato.
# Al pisar la cabina se libera. En el balcón se puede llamar de vuelta.
func _ascensor() -> void:
	var c := Terreno3D.celda_de(_jugador().position)
	if roca.celda == asc.plato and not roca.moviendo:
		roca.atado = true
		roca.set_process(false)
	if c == asc.celda:
		en_viaje = true
	elif c.y > asc.celda.y:
		en_viaje = false
	asc.pide = umbral if en_viaje else INF

func _orilla() -> Vector2i:
	return muelle + Vector2i(0,-6) if regreso else muelle

func _en_muelle() -> bool:
	return Terreno3D.celda_de(_jugador().position) == _orilla()

func _retirar_pasarela() -> void:
	if pasarela.x >= 0:
		Terreno3D.plataformas_tierra.erase(pasarela)
		pasarela = Vector2i(-1,-1)

func _embarcar() -> bool:
	if embarcada or pasarela.x < 0 or (not _en_muelle() and Terreno3D.celda_de(_jugador().position) != pasarela):
		return false
	_retirar_pasarela()
	reserva = false
	amarre = false
	reten = 0
	espera = 0
	embarcada = true
	_jugador().set_process(false)
	return true

func ir_a(n: int) -> bool:
	reserva = false
	_retirar_pasarela()
	espera = 0
	if embarcada:
		embarcada = false
		_jugador().set_process(true)
	return super(n)

func _input(ev: InputEvent) -> void:
	super(ev)
	if ev is InputEventKey and ev.pressed and not ev.echo and ev.keycode == KEY_B and is_instance_valid(asc):
		var j := _jugador()
		var c := Terreno3D.celda_de(j.position)
		if c == asc.celda + Vector2i.UP:
			var pie := asc.celda + Vector2i.DOWN
			j.position = Terreno3D.centro_de(pie, Terreno3D.y_pies(pie))
			j.pj.position = j.position
			get_viewport().set_input_as_handled()
			return
	if ev is InputEventKey and ev.pressed and not ev.echo and ev.keycode == KEY_B and is_instance_valid(balsa) and not embarcada and Terreno3D.celda_de(_jugador().position) in [muelle, muelle + Vector2i(0,-6)]:
		if not _embarcar():
			reserva = not reserva
		get_viewport().set_input_as_handled()

func _navegar(delta: float) -> void:
	var tapada: bool = z.nodo("cats7_toma").peso_en_casilla() > 0
	var j := _jugador()
	var c := Terreno3D.celda_de(j.position)
	if not embarcada:
		if c == pasarela and pasarela.x >= 0:
			_embarcar()
		elif c != muelle and c != muelle + Vector2i(0,-6):
			reserva = false
	if tapada and not embarcada:
		amarre = true
	reten = maxf(0.0, reten - delta)
	var anterior := fase
	frenada = not embarcada and (tapada or reten > 0) and fase == 0.0
	if not frenada and espera <= 0:
		fase = fposmod(fase + delta / 10.0, 1.0)
	else:
		espera = maxf(0.0, espera - delta)
	var norte := anterior < 0.5 and fase >= 0.5
	var sur := fase < anterior
	var base := Terreno3D.centro_de(muelle, Terreno3D.y_pies(muelle))
	if norte or sur:
		fase = 0.5 if norte else 0.0
		regreso = norte
		espera = 2.0
		if sur and amarre:
			amarre = false
			reten = 6.0
		if embarcada:
			embarcada = false
			j.set_process(true)
			j.position = Terreno3D.centro_de(_orilla(), base.y)
			j.pj.position = j.position
	if not embarcada and (espera > 0 or frenada) and (fase == 0 or fase == 0.5):
		var acceso := _orilla() + (Vector2i.DOWN if regreso else Vector2i.UP)
		if not Terreno3D.plataformas_tierra.has(acceso):
			pasarela = acceso
			Terreno3D.plataformas_tierra[acceso] = base.y + 0.18
		if reserva and _en_muelle():
			_embarcar()
	else:
		_retirar_pasarela()
	var angulo := TAU * fase
	balsa.position = base + Vector3(3.0 * sin(angulo),0,-3.0 + 2.0 * cos(angulo)) * Terreno3D.casilla
	balsa.rotation.y = atan2(3.0*cos(angulo), -2.0*sin(angulo))
	if embarcada:
		j.position = balsa.position + Vector3.UP * 0.28
		j.pj.position = j.position

func _pintar() -> void:
	super()
	if _hud != null and not Input.is_key_pressed(KEY_ALT):
		var sala := sala_actual()
		_hud.text = "Alt  ·  Ver salas     Intro  ·  Revisar"
		if not sala.is_empty():
			_hud.text = "%d / 7   %s\n%s" % [sala.n, sala.titulo, _hud.text]
		_panel.reset_size()
		_panel.position.x = get_viewport().get_visible_rect().size.x - _panel.size.x - 16

func _indicar() -> void:
	var texto := ""
	match int(sala_actual().get("n",0)):
		1: texto = "Suelta las dos amarras del puente"
		2: texto = "Enciende los dos braseros fijos   ·   El farol transporta la llama"
		3: texto = "Derriba al arquero protegido"
		4: texto = "Haz que la barda arda bajo la campana" if not cabo.rota_ya else "La campana ha sonado"
		5:
			var pct := clampi(roundi(100 * objetivo_agua.profundidad / objetivo_agua.objetivo),0,100)
			objetivo_pozo.text = "POZO   %d %%" % pct
			indicador_cubo.text = "CUBO   %d %%" % roundi(cubo.nivel_agua * 100)
			texto = "Llena el pozo con agua o haz que el cubo baje para abrir el manantial"
			if objetivo_agua.alcanzado:
				texto = "Pozo lleno   ·   Cofre a la izquierda"
			elif cubo.tirando:
				texto = "Manantial abierto   ·   El pozo se está llenando"
			elif cubo.nivel_agua >= 0.17:
				texto = "El cubo pierde agua   ·   Aumenta el caudal o apunta directamente al pozo"
		6:
			texto = "Sube al balcón   ·   Peso en el plato %d" % int(asc.carga)
			if Terreno3D.celda_de(_jugador().position) == asc.celda + Vector2i.UP:
				texto = "B  ·  Bajar al pie del ascensor"
			elif asc.carga > 0 and not en_viaje:
				texto = "Plato cargado   ·   Pisa la cabina"
		7:
			texto = "Espera entre los postes dorados   ·   B para subir al llegar"
			if embarcada:
				texto = "Rumbo a la otra orilla"
			elif _en_muelle() and pasarela.x >= 0:
				texto = "Barca atracada   ·   Camina sobre la cubierta o pulsa B"
			elif amarre and not reserva:
				texto = "Toma cerrada   ·   La barca se detendrá en el muelle"
			elif reserva:
				texto = "Embarque automático al llegar   ·   B para cancelar"
	indicacion.text = texto
