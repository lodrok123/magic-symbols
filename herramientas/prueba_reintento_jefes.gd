extends "res://herramientas/escenario_base.gd"
## 22/12/2026 · Reintento tras morir ante un jefe, sin ventana, con la escena de verdad (PruebaPtCanouroJefe):
##   godot --headless --fixed-fps 30 --path . --script res://herramientas/prueba_reintento_jefes.gd
## 1. Canouro: con la vida baja está en fase 3; al morir ella y reaparecer, vuelve a fase 1 con la vida llena y sin rastro, y sigue despierto (no se le duerme).
## 2. VigiaPuzle: con un enemigo ya liberado entre los vistos, `_comprobar_sale` y `_comprobar_carga` (las dos ramas) no fallan y el otro enemigo sigue contado.
## 3. Los shaders del Xigantón son uno solo (dos avisos seguidos comparten Shader) y el calentador los incluye.
## Acaba con «FALLOS: n».


func _escenario() -> void:
	kit_de_pruebas = false
	Flags.nuevo()
	Estado.nuevo()
	await cargar("res://escenas/PruebaPtCanouroJefe.tscn", true)
	lanzador = get_first_node_in_group("spellcaster") as Lanzador3D
	jugador = lanzador.jugador if lanzador != null else null
	var g: Node = maqueta.get_node_or_null("CanouroJefe")
	var f: Node = null
	for n in maqueta.find_children("*", "Node", true, false):
		if n.get_script() != null and (n.get_script() as Script).resource_path.ends_with("pt_canouro_jefe_fases.gd"):
			f = n
	_ok("0 la sala trae al Canouro y su guion de fases", g != null and f != null and jugador != null)
	if g == null or f == null or jugador == null:
		return
	var jg: Jugador3D = jugador as Jugador3D
	jg.vida = 1.0e9
	colocar_jugador(Vector2i(6, 4))
	await avanzar_s(6.0)
	var j: Combate3D = g.get("jefe") as Combate3D
	_ok("1 el Canouro está despierto", j != null and bool(g.get("despierto")))
	if j == null:
		return
	j.health = j.vida_max * 0.2
	await avanzar_s(2.0)
	_ok("1 con el 20 % de vida está en fase 3", int(f.get("fase")) == 3, str(f.get("fase")))
	# El guion de los glifos, a medias: escondido en su refugio, herido y sin velo.
	var gl: Node = maqueta.get_node_or_null("GlifosJefe")
	_ok("1 la sala trae el guion de los glifos", gl != null)
	if gl == null:
		return
	j._cv2.disipar()
	gl.set("_vida_ref", j.health)
	gl.set("carreras", 5)
	gl.set("modo", "refugio")
	g.set("sin_deslumbrar", true)
	jg.set("_t_inv", 0.0)
	jg.vida = 1.0
	jg.recibir_dano(100000)
	# Se mira en el mismo instante en que reaparece (la escucha de la prueba va detrás de la del jefe): después, el jefe ya vuelve a pelear.
	var al_volver: Dictionary = {}
	jg.reaparecio.connect(func() -> void:
		al_volver["modo"] = String(gl.get("modo"))
		al_volver["vida_ref"] = float(gl.get("_vida_ref"))
		al_volver["carreras"] = int(gl.get("carreras"))
		al_volver["deslumbra"] = not bool(g.get("sin_deslumbrar"))
		al_volver["orbita"] = j._cv2.fase == CanouroV2.Fase.ORBITA, CONNECT_ONE_SHOT)
	var esperado: float = 0.0
	while jg.muerto and esperado < 12.0:
		await avanzar_s(0.5)
		esperado += 0.5
	_ok("1 ella reaparece", not jg.muerto, "esperó %.1f s" % esperado)
	jg.vida = 1.0e9
	await avanzar_s(1.0)
	_ok("1 el segundo intento empieza en fase 1", int(f.get("fase")) == 1, str(f.get("fase")))
	_ok("1 con la vida llena", j.health >= j.vida_max - 0.5, "%.1f/%.1f" % [j.health, j.vida_max])
	_ok("1 y sin el aullido de la fase 3 en curso (rescoldos visibles)", float(g.get("t_sin_rescoldos")) <= 0.0)
	_ok("1 sigue despierto: no se le vuelve a dormir", bool(g.get("despierto")))
	_ok("1 el refugio y el ladrón de luz empiezan de cero", al_volver.get("modo", "?") == "" and int(al_volver.get("carreras", -1)) == 0 and bool(al_volver.get("deslumbra", false)) and bool(al_volver.get("orbita", false)), str(al_volver))
	_ok("1 y para volver a refugiarse cuenta desde la vida llena", is_equal_approx(float(al_volver.get("vida_ref", -1.0)), j.vida_max), str(al_volver.get("vida_ref")))
	await avanzar_s(1.5)
	_ok("1 recupera el velo", not j._cv2.expuesto(), str(j._cv2.niebla_estado))
	# 2 · VigiaPuzle con un enemigo liberado entre los vistos.
	var v: Puzle3D.VigiaPuzle = Puzle3D.VigiaPuzle.new()
	maqueta.add_child(v)
	var fantasma := Combate3D.new()
	fantasma.free()                                   # un objeto ya liberado: lo que `vistos` guarda de un enemigo borrado
	v.vistos = [fantasma, j]
	v.de = [Terreno3D.celda_de(jg.position)]
	v.set_process(false)
	var quieto_antes: bool = j.quieto
	j.quieto = true                                   # que `_comprobar_sale` no lo mande a ningún sitio
	var sale_antes: int = eventos("vigia_sale").size()
	v.call("_comprobar_sale")
	_ok("2 `_comprobar_sale` llega al final con un enemigo liberado entre los vistos", eventos("vigia_sale").size() == sale_antes + 1)
	j.quieto = quieto_antes
	var carga_antes: int = eventos("vigia_carga").size()
	v.call("_comprobar_carga")
	_ok("2 `_comprobar_carga` (primera vez) llega al final", eventos("vigia_carga").size() == carga_antes + 1)
	# La renovación (`_cargado` ya puesto) es el otro bucle: el arquero que acosa, detrás del enemigo liberado en la lista, tiene que recibir la orden de ir a por ella.
	var antes_j: Array = [j.arquero, j.acosa, j.estado, j.objetivo]
	j.arquero = true
	j.acosa = true
	j.estado = "patrulla"
	v.call("_comprobar_carga")
	_ok("2 `_comprobar_carga` (renovación) llega al enemigo que va detrás del liberado", j.estado == "busca", j.estado)
	j.arquero = antes_j[0]
	j.acosa = antes_j[1]
	j.estado = antes_j[2]
	j.objetivo = antes_j[3]
	v.queue_free()
	# 3 · Shaders compartidos.
	var s1: Shader = RaicesElemental3D.shader_garra()
	var s2: Shader = RaicesElemental3D.shader_garra()
	_ok("3 las raíces del jefe comparten el Shader", s1 != null and s1 == s2)
	var pr1: RaicesElemental3D = RaicesElemental3D.avisar(maqueta, jg.position, 1.5, 0.3, true)
	var pr2: RaicesElemental3D = RaicesElemental3D.avisar(maqueta, jg.position, 1.5, 0.3, true)
	var m1: ShaderMaterial = ((pr1.get_child(1) as Node3D).get_child(0) as MeshInstance3D).material_override as ShaderMaterial
	var m2: ShaderMaterial = ((pr2.get_child(1) as Node3D).get_child(0) as MeshInstance3D).material_override as ShaderMaterial
	_ok("3 dos avisos seguidos comparten Shader pero cada uno lleva su material", m1 != null and m2 != null and m1.shader == m2.shader and m1 != m2)
	var va: Array[Shader] = ElementalJefe.shaders_de_codigo()
	_ok("3 el calentador de shaders incluye los cuatro del Xigantón", va.size() == 4 and CalentadorShaders.shaders_de_codigo().has(va[0]) and CalentadorShaders.shaders_de_codigo().has(va[3]))
	pr1.queue_free()
	pr2.queue_free()
	await avanzar(3)
