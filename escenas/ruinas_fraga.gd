extends Node3D
## Piezas sin colisión. La jugabilidad vive en el mapa y conserva sus claves.
const RESTOS := {
	"PuestoLeonardo": [
		["Tahona","gondemunde/go_rueda",75,33,3.0,65,"suelo"],
		["Prensa","meshy/trampas/piezas/bloque_prensa",22,15,2.7,0,"retardo"],
	],
	"BosqueProto02": [
		["Dintel","gondemunde/go_dintel_caido",5,22,3.8,0,"buscar"],
		["Torno","gondemunde/go_rueda",72,65,2.2,62,"buscar"],
		["Noria","bosque03/as_noria",23,34,3.3,18,"raido"],
	],
	"Bosque01Prototipo01": [
		["Campana", "meshy/activadores/piezas/campana_portico", 25,67, 3.2, 0, "raido"],
		["Laxe", "gondemunde/go_estela", 14,23, 2.5, 12, "rebote"],
	],
}

const Arte := preload("res://escenas/fraga_arte.gd")

func _suelo(c: Vector2i) -> Vector3:
	return Terreno3D.centro_de(c, Terreno3D.y_pies(c))

func _incrustacion(tramo: Array, hierro := false) -> void:
	var paso := Terreno3D.casilla
	for i in tramo.size() - 1:
		var cel: Vector2i = tramo[i]
		var centro := _suelo(cel)
		var lado := paso * 0.81
		# Losas bajas de mica. La máscara del pulso original sigue visible en la junta.
		for esquina in [Vector3(-1,0,-1),Vector3(-1,0,1),Vector3(1,0,-1),Vector3(1,0,1)]:
			Arte.parte(self,"caja",centro+esquina*lado*0.27,Vector3(lado*.43,.12,lado*.43),"726f55")
		var hasta := _suelo(tramo[i+1])
		var arco := (hasta-centro).normalized()
		for signo in [-1,1]:
			var p: Vector3 = (hasta+centro)*.5 + Vector3.UP*.1 + arco.cross(Vector3.UP)*signo*(.49 if hierro else .15)
			var linea := Arte.parte(self,"caja",p,Vector3(.11,.075,paso),"403833" if hierro else "79cca0",0.0 if hierro else .55)
			if hierro:
				for k in [-.39,0,.39]:
					Arte.parte(self,"bola",p+arco*paso*k+Vector3.UP*.04,Vector3(.12,.07,.12),"be9561")
				Arte.parte(self,"bola",p-arco*.38,Vector3(.24,.027,.41),"e6d7ae")
			linea.rotation.y = atan2(arco.x,arco.z)

func montar(nivel: String) -> void:
	if nivel == "Bosque01Prototipo01":
		_incrustacion([Vector2i(27,70),Vector2i(27,69),Vector2i(28,69),Vector2i(29,69)])
		_incrustacion([Vector2i(25,68),Vector2i(25,69)])
		for i in [-1,1]:
			var final := _suelo(Vector2i(25,69))+Vector3(i*.15,.12,0)
			Arte.parte(self,"caja",final,Vector3(.17,.14,.13),"c09261").rotation.y = i*.55
		var cara := _suelo(Vector2i(7,24)) + Vector3(-Terreno3D.casilla*.43,.87,0)
		Arte.parte(self,"caja",cara,Vector3(.11,.18,2.1),"ead6a4",.35)
		for dz in [-.84,.84]:
			Arte.parte(self,"bola",cara+Vector3(.08,0,dz),Vector3.ONE*.2,"bc8049",.25)
	if nivel == "PuestoLeonardo":
		_incrustacion([Vector2i(73,35),Vector2i(74,35),Vector2i(75,35)],true)
		var fuente := _suelo(Vector2i(22,16)) + Vector3.UP*2.35
		var canal := modelo("meshy/activador_agua/piezas/surco_recto_bosque",2.5)
		canal.rotation_degrees.y = 90
		canal.position = fuente+Vector3(0,-.12,-1)
		add_child(canal)
		for dz in [-2.0,-.24]:
			var poste := modelo("meshy/trampas/piezas/poste_muescas",2.28)
			poste.position = fuente+Vector3(0,-2.35,dz)
			add_child(poste)
		var agua := Node3D.new()
		agua.position = fuente+Vector3(0,-.02,.23)
		agua.name = "Riego"
		add_child(agua)
		Arte.parte(agua,"cilindro",Vector3.DOWN*1.12,Vector3(.084,2.24,.084),"76d0df",.36)
		for i in 4:
			var dir := Vector3.RIGHT.rotated(Vector3.UP,PI*.5*i)
			var gota := Arte.parte(agua,"bola",dir*.09,Vector3(.083,.16,.083),"c1f3ff",.45)
			var t := gota.create_tween().set_loops()
			t.tween_property(gota,"position",dir*.12+Vector3.DOWN*2.18,.49+i*.043).from(dir*.05).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
			t.tween_property(gota,"position",dir*.28+Vector3.DOWN*2.05,.08)
			t.tween_property(gota,"position",dir*.4+Vector3.DOWN*2.25,.1)
		var saco := modelo("porton_fraga/saco",.85)
		saco.name = "Lino"
		saco.position = fuente + Vector3(.43,-2.34,.57)
		add_child(saco)
	if nivel == "BosqueProto02":
		# La silueta queda más allá de la salida, sin suelos ni colisiones.
		var umbral := _suelo(Vector2i(82,2))
		for lado in [-1,1]:
			var tejado := modelo("meshy/piezas/palloza_brais_meshy",8.0)
			if tejado != null:
				tejado.position = umbral + Vector3(lado*6.4,1.3,-4.0)
				tejado.rotation_degrees.y = lado*23.0
				add_child(tejado)
		var torre := modelo("meshy/piezas/coleccion_torre_estudio",13.5)
		if torre != null:
			torre.position = umbral + Vector3(1,1.6,-11)
			add_child(torre)
		var cara := _suelo(Vector2i(68,61)) + Vector3(0,.84,-Terreno3D.casilla*.43)
		Arte.parte(self,"caja",cara,Vector3(2.2,.18,.11),"ead6a4",.35)
		for dx in [-.84,.84]:
			Arte.parte(self,"bola",cara+Vector3(dx,0,.08),Vector3.ONE*.2,"bc8049",.25)
		for c in [Vector2i(4,23),Vector2i(71,64)]:
			var p := _suelo(c) + Vector3.RIGHT * Terreno3D.casilla * 0.5
			for lado in [-1,1]:
				Arte.parte(self,"caja",p+Vector3(0,.14,lado*.52),Vector3(3.9,.15,.13),"be8c53",.3)
		_incrustacion([Vector2i(22,35),Vector2i(22,34),Vector2i(22,33),Vector2i(22,32)])
	for d in RESTOS.get(nivel, []):
		var c := Vector2i(d[2],d[3])
		var base := Terreno3D.centro_de(c, Terreno3D.y_pies(c))
		var pieza := _rueda(d[4]) if d[1] == "gondemunde/go_rueda" else modelo(d[1], d[4])
		if pieza == null:
			continue
		pieza.name = d[0]
		pieza.position = base
		pieza.rotation_degrees.y = d[5]
		add_child(pieza)
		var luz := OmniLight3D.new()
		luz.position = base + Vector3(0,1.35,0.9)
		luz.omni_range = 4.1
		luz.light_color = Color("ffc97a")
		luz.light_energy = 0.3 if Flags.i().tiene("global.glifo." + d[6]) else 1.15
		add_child(luz)
		_luces[luz] = "global.glifo." + d[6]

var _luces := {}
var _espera := 0.0
func _process(delta: float) -> void:
	_espera -= delta
	if _espera > 0.0:
		return
	_espera = 0.3
	for luz in _luces.keys():
		if Flags.i().tiene(_luces[luz]):
			_luces.erase(luz)
			if luz.light_energy > 0.4:
				var t := create_tween()
				t.tween_property(luz,"light_energy",2.4,0.25)
				t.tween_property(luz,"light_energy",0.3,1.15)
	if _luces.is_empty():
		set_process(false)

static func modelo(ruta: String, ancho: float) -> Node3D:
	var recurso := load("res://arte/" + ruta + ".glb") as PackedScene
	if recurso == null:
		return null
	var ancla := Node3D.new()
	var raiz := recurso.instantiate() as Node3D
	ancla.add_child(raiz)
	var caja := AABB()
	for nodo in ancla.find_children("*","MeshInstance3D",true,false):
		var m := nodo as MeshInstance3D
		if m.mesh == null:
			continue
		var tr := m.transform
		var padre := m.get_parent() as Node3D
		while padre != null and padre != ancla:
			tr = padre.transform * tr
			padre = padre.get_parent() as Node3D
		var b := tr * m.get_aabb()
		caja = caja.merge(b) if caja.has_surface() else b
	if caja.has_surface():
		var k := ancho / caja.size[caja.size.max_axis_index()]
		raiz.scale *= k
		raiz.position = (raiz.position - Vector3(caja.get_center().x,caja.position.y,caja.get_center().z)) * k
	return ancla
static func _rueda(ancho: float) -> Node3D:
	var eje := Node3D.new()
	eje.scale = Vector3.ONE * (ancho/2.2848)
	eje.add_child(preload("res://arte/gondemunde/go_rueda_soporte.glb").instantiate())
	var rueda := preload("res://arte/gondemunde/go_rueda.glb").instantiate() as Node3D
	rueda.position.y = 1.30
	eje.add_child(rueda)
	return eje
