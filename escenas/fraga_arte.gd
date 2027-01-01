extends RefCounted
## Atrezo de la Fraga. Los puntos se colocan con la altura del terreno de cada nivel.
static func parte(p: Node3D, forma: String, pos: Vector3, tam: Vector3, color: String, brillo := 0.0) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	match forma:
		"bola":
			var s := SphereMesh.new()
			s.radial_segments = 12
			s.rings = 6
			n.mesh = s
		"cono","cilindro":
			var k := CylinderMesh.new()
			k.top_radius = 0.0 if forma=="cono" else .5
			k.radial_segments = 8
			n.mesh = k
		_:
			n.mesh = BoxMesh.new()
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(color)
	if brillo > 0.0:
		m.emission_enabled = true
		m.emission = m.albedo_color
		m.emission_energy_multiplier = brillo
	n.material_override = m
	n.position = pos
	n.scale = tam / Vector3(1, 2 if forma != "caja" else 1, 1)
	p.add_child(n)
	return n

static func luz(p: Node3D, color: String, h: float, alcance: float) -> void:
	var l := OmniLight3D.new()
	l.position.y = h
	l.light_color = Color(color)
	l.omni_range = alcance
	l.light_energy = 1.5
	p.add_child(l)

## Tipi o Collo (`tipo` en minúsculas), con su talla, su espera en bucle y su rótulo, colgado de `p`. Lo usan el portón del Bosque 02 y la
## cancela de Monte Sumicio (31/12/2026). El modelo mira a −Z.
static func guardian(p: Node, tipo: String, pos: Vector3, giro: float) -> Node3D:
	var es_tipi := tipo == "tipi"
	var escena := load("res://arte/porton_fraga/tipi.glb" if es_tipi else "res://arte/porton_fraga/collo.glb") as PackedScene
	var guardia := escena.instantiate() as Node3D
	guardia.name = tipo.capitalize()
	# La coronilla de Collo queda a la altura del pecho de Mid, bajo el gorro.
	guardia.scale = Vector3.ONE * (.76 if es_tipi else .75)
	guardia.rotation.y = giro
	guardia.position = pos
	p.add_child(guardia)
	var animador := guardia.find_children("*","AnimationPlayer",true,false)[0] as AnimationPlayer
	var espera: StringName = &"Espera_Tipi" if es_tipi else &"Espera_Collo"
	animador.get_animation(espera).loop_mode = Animation.LOOP_LINEAR
	animador.play(espera)
	var rotulo := Label3D.new()
	rotulo.name = "Nombre"
	rotulo.text = tipo.capitalize()
	rotulo.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	rotulo.pixel_size = .006 / guardia.scale.x
	rotulo.position.y = 1.61 if es_tipi else 1.26
	guardia.add_child(rotulo)
	return guardia


static func montar(p: Node3D, tipo: String) -> void:
	var madera := "68462e"
	var piedra := "827e67"
	match tipo:
		"raposa":
			parte(p,"bola",Vector3(0,.71,0),Vector3(.74,1.15,.85),"c36429",.72)
			parte(p,"bola",Vector3(0,1.37,.1),Vector3(.93,.8,.82),"ed8737",.72)
			parte(p,"bola",Vector3(0,1.24,.43),Vector3(.51,.34,.43),"ffdfa1",.9)
			parte(p,"bola",Vector3(0,1.28,.65),Vector3.ONE*.15,"251c19")
			for i in [-1,1]:
				parte(p,"cono",Vector3(.29*i,1.82,.12),Vector3(.39,.66,.42),"cc5f23",.9).rotation.z = -.25*i
				parte(p,"bola",Vector3(.2*i,1.46,.46),Vector3.ONE*.11,"fff5c1",3)
			parte(p,"bola",Vector3(.57,.48,-.04),Vector3(.5,1.46,.48),"ed8737",.8).rotation.z = -.91
			parte(p,"bola",Vector3(1.05,.89,-.04),Vector3(.34,.62,.34),"ffedc8",1.3).rotation.z = -.69
			luz(p,"ffad54",1.85,5)
		"lapida":
			parte(p,"caja",Vector3(0,.12,0),Vector3(1.45,.24,.8),piedra)
			parte(p,"caja",Vector3(0,.82,0),Vector3(1,1.25,.42),piedra)
			parte(p,"bola",Vector3(0,1.4,0),Vector3(1,.82,.41),piedra)
			parte(p,"caja",Vector3(0,1,.22),Vector3(.1,.66,.06),"464638")
			parte(p,"caja",Vector3(0,1.13,.22),Vector3(.5,.1,.06),"464638")
		"caixa":
			var raro := preload("res://arte/piezas/cofre_raro.tscn").instantiate() as Node3D
			raro.name = "Raro"
			# La interacción y la entrega siguen a cargo de la marca de provisiones.
			raro.get_node("cuerpo").free()
			p.add_child(raro)
		"horno":
			parte(p,"caja",Vector3(0,.9,0),Vector3(2.4,1.8,1.8),piedra)
			parte(p,"bola",Vector3(0,1.68,0),Vector3(2.39,1.55,1.8),piedra)
			parte(p,"caja",Vector3(-.5,2.4,-.23),Vector3(.7,1.6,.7),"625748")
			parte(p,"caja",Vector3(0,.84,.93),Vector3(1.55,1.17,.12),"302419")
			for i in range(-2,3):
				parte(p,"cono",Vector3(i*.21,.65,1.07),Vector3(.41,.84-.2*abs(i),.3),"ff8b38",2.4)
			luz(p,"ffab53",1.8,7)
		"mano":
			parte(p,"caja",Vector3(0,1.85,0),Vector3(3.1,3.7,.3),madera)
			for i in range(-2,3):
				parte(p,"caja",Vector3(i*.57,1.86,.19),Vector3(.53,3.7,.14),"966642")
			for h in [.38,3.32]:
				parte(p,"caja",Vector3(0,h,.28),Vector3(3.12,.18,.13),"533e2a")
				for dx in [-1.23,-.68,.68,1.23]:
					parte(p,"bola",Vector3(dx,h,.35),Vector3.ONE*.115,"bd9455")
			var palma := CSGPolygon3D.new()
			palma.polygon = PackedVector2Array([Vector2(-.37,.91),Vector2(-.6,1.5),Vector2(-1.07,1.94),Vector2(-1.03,2.06),Vector2(-.93,2.08),Vector2(-.51,1.81),Vector2(-.69,2.74),Vector2(-.6,2.83),Vector2(-.49,2.8),Vector2(-.26,2.12),Vector2(-.26,3.01),Vector2(-.14,3.09),Vector2(-.05,3.02),Vector2(.04,2.13),Vector2(.19,2.91),Vector2(.3,2.97),Vector2(.38,2.87),Vector2(.31,2.06),Vector2(.6,2.55),Vector2(.71,2.54),Vector2(.76,2.44),Vector2(.54,1.52),Vector2(.31,1.17),Vector2(.32,.91)])
			palma.depth = .038
			palma.position.z = .307
			var pigmento := StandardMaterial3D.new()
			pigmento.albedo_color = Color("b82e18")
			palma.material = pigmento
			p.add_child(palma)
			for dx in [-.25,.11,.26]:
				parte(p,"bola",Vector3(dx,.9,.29),Vector3(.063,.43+dx,.033),"b82e18")
		"tipi","collo":
			var es_tipi := tipo == "tipi"
			# Ambos flanquean el camino sin desplazar el punto de interacción del peaje.
			guardian(p, tipo, Vector3(-.84,0,1.08) if es_tipi else Vector3(-1.46,0,-1.22), PI + (.18 if es_tipi else -.04))
		"viajero":
			parte(p,"cono",Vector3(0,.79,0),Vector3(1.02,1.65,.91),"425f55")
			parte(p,"bola",Vector3(0,1.55,.04),Vector3(.68,.75,.66),"d39e71")
			parte(p,"cono",Vector3(0,2.06,0),Vector3(.94,.91,.94),"9e7943").rotation.z = .19
			for i in [-1,1]:
				parte(p,"bola",Vector3(.14*i,1.58,.34),Vector3.ONE*.09,"302419")
			parte(p,"caja",Vector3(.63,1,0),Vector3(.08,2,.08),madera)
			parte(p,"bola",Vector3(.63,2,0),Vector3.ONE*.23,"f9cf76",1.4)
		"raiz":
			for i in range(4):
				parte(p,"bola",Vector3(0,.22,i*.54-1.1),Vector3(2.4,.51,.63),madera).rotation.y = .3*i
			parte(p,"caja",Vector3(0,.78,0),Vector3(.68,1.4,.66),piedra)
			for i in [-1,1]:
				parte(p,"caja",Vector3(.1,.98+.16*i,.35),Vector3(.48,.068,.07),"ffc473",1.6).rotation.z = .68*i
			luz(p,"ffa854",1.65,4)
		"cantarela","poliporo","amanita","menta","sabugueiro","anemona":
			var colores := {"cantarela":"ffb638","poliporo":"ef811f","amanita":"e24230","menta":"81dc95","sabugueiro":"a580d8","anemona":"fff1d1"}
			for i in range(5):
				var lado := Vector3(sin(i*2.4),0,cos(i*2.4))*.35
				var h := .33+.11*(i%3)
				parte(p,"caja",lado+Vector3.UP*h*.5,Vector3(.08,h,.08),"739153")
				parte(p,"bola",lado+Vector3.UP*h,Vector3(.45,.22,.45),colores[tipo],.45)
		"rastro":
			for i in range(6):
				parte(p,"bola",Vector3(.29*(1 if i%2 else -1),.035,.52*i-1.4),Vector3(.38,.09,.55),"473723")
		_:
			parte(p,"caja",Vector3(0,.75,0),Vector3(.17,1.5,.17),madera)
			parte(p,"caja",Vector3(0,1.27,0),Vector3(1.3,.57,.16),"b0834c")
